class_name TierPanel
extends PanelContainer
## One tier on the level map (m3-design.md 7.2): a 952 px panel with the tier's
## header art and name, a row of the rule icons the tier uses (Tide, Current, Tilt,
## Timer, hungry shark), and its five level nodes in two rows (3 + 2) of 136 px round
## buttons 32 px apart, the stars of a cleared node under it. A tier the player has
## not reached shows its name, its rules and a lock instead of the nodes.
##
## The map owns the data: `build` and `add_node` only draw what they are given.

const HEADERS: Array[Texture2D] = [
	preload("res://assets/ui/art/levels/tier_header_1_shallows.svg"),
	preload("res://assets/ui/art/levels/tier_header_2_sandbar.svg"),
	preload("res://assets/ui/art/levels/tier_header_3_tide_pools.svg"),
	preload("res://assets/ui/art/levels/tier_header_4_open_water.svg"),
	preload("res://assets/ui/art/levels/tier_header_5_kelp_reef.svg"),
	preload("res://assets/ui/art/levels/tier_header_6_the_deep.svg"),
]
## The five rule icons of a panel, by `ProgressStore` rule id. A gift is not a rule of
## the panel (it has no icon there).
const RULE_ICONS: Dictionary = {
	"tide": preload("res://assets/ui/art/levels/rule_tide.svg"),
	"current": preload("res://assets/ui/art/levels/rule_current.svg"),
	"tilt": preload("res://assets/ui/art/levels/rule_tilt.svg"),
	"timer": preload("res://assets/ui/art/levels/rule_timer.svg"),
	"shark": preload("res://assets/ui/art/levels/rule_shark.svg"),
}
const LOCK_ICON: Texture2D = preload("res://assets/ui/icons/m2/lock.svg")
const NODE_SCENE: PackedScene = preload("res://scenes/ui/levels/level_node.tscn")
## Inside the panel's border, around the header and the rows.
const PAD: int = 12
## The deepest tier has a dark header: its name is white with the navy outline.
const DARK_HEADER_TIER: int = 6

var tier: int = 0
var tier_locked: bool = false

var _header: Control = null
var _name_label: Label = null
var _rule_box: HBoxContainer = null
var _rows: Array[HBoxContainer] = []
var _nodes: Array[LevelNode] = []
var _stars: Dictionary = {}
var _body: VBoxContainer = null


func _init() -> void:
	custom_minimum_size.x = float(UiTokens.LEVEL_PANEL_WIDTH)
	mouse_filter = Control.MOUSE_FILTER_PASS
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = UiTokens.SKY_LIGHT
	style.set_border_width_all(UiTokens.BORDER)
	style.border_color = UiTokens.NAVY
	style.set_corner_radius_all(UiTokens.RADIUS_M)
	style.shadow_color = UiTokens.SHADOW
	style.shadow_size = UiTokens.SHADOW_SOFT_SIZE
	style.shadow_offset = Vector2(0.0, float(UiTokens.SHADOW_OFFSET_Y))
	add_theme_stylebox_override("panel", style)
	var margin: MarginContainer = MarginContainer.new()
	margin.name = "Margin"
	margin.mouse_filter = Control.MOUSE_FILTER_PASS
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, PAD)
	add_child(margin)
	_body = VBoxContainer.new()
	_body.name = "Body"
	_body.mouse_filter = Control.MOUSE_FILTER_PASS
	_body.add_theme_constant_override("separation", PAD)
	margin.add_child(_body)


## Draws the header: `tier` 1 to 6, its `tier_name`, the rule ids it uses and whether
## the tier is locked (a lock band replaces the nodes).
func build(tier_number: int, tier_name: String, rule_ids: Array[String], locked: bool) -> void:
	tier = tier_number
	tier_locked = locked
	_header = Control.new()
	_header.name = "Header"
	_header.custom_minimum_size = Vector2(0.0, float(UiTokens.LEVEL_HEADER_HEIGHT - PAD))
	_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(_header)
	var art: TextureRect = TextureRect.new()
	art.name = "Art"
	art.texture = HEADERS[clampi(tier_number - 1, 0, HEADERS.size() - 1)]
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_child(art)
	_name_label = Label.new()
	_name_label.name = "TierName"
	_name_label.text = tier_name
	_name_label.theme_type_variation = &"SectionLabel"
	_name_label.add_theme_font_size_override("font_size", UiTokens.LEVEL_NAME_FONT)
	_name_label.position = Vector2(40.0, 10.0)
	_name_label.size = Vector2(600.0, 76.0)
	_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tier_number >= DARK_HEADER_TIER:
		_name_label.add_theme_color_override("font_color", UiTokens.WHITE)
		_name_label.add_theme_color_override("font_outline_color", UiTokens.NAVY)
		_name_label.add_theme_constant_override("outline_size", UiTokens.OUTLINE_TEXT)
	else:
		_name_label.add_theme_color_override("font_color", UiTokens.NAVY)
	_header.add_child(_name_label)
	_rule_box = HBoxContainer.new()
	_rule_box.name = "Rules"
	_rule_box.position = Vector2(40.0, 88.0)
	_rule_box.add_theme_constant_override("separation", UiTokens.SPACE_2)
	_rule_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_child(_rule_box)
	for rule: String in rule_ids:
		if RULE_ICONS.has(rule):
			_rule_box.add_child(_rule_plate(rule))
	if locked:
		_body.add_child(_locked_band())
		return
	for row_nodes: int in [3, 2]:
		var row: HBoxContainer = HBoxContainer.new()
		row.name = "Row%d" % (_rows.size() + 1)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", UiTokens.LEVEL_NODE_GAP)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		_body.add_child(row)
		_rows.append(row)
		row.set_meta("count", row_nodes)


## Adds the next node to the first row that has room. `mask` is the level's stars
## mask: a cleared node shows its three slots, an open or locked one keeps the room.
func add_node(id: String, number: int, finale: bool, node_state: LevelNode.State, next: bool, mask: int) -> LevelNode:
	if tier_locked:
		return null
	var row: HBoxContainer = _rows[0] if _rows[0].get_child_count() < int(_rows[0].get_meta("count")) else _rows[1]
	var cell: VBoxContainer = VBoxContainer.new()
	cell.name = "Cell%d" % number
	cell.mouse_filter = Control.MOUSE_FILTER_PASS
	cell.add_theme_constant_override("separation", UiTokens.LEVEL_NODE_STARS_TOP)
	row.add_child(cell)
	var node: LevelNode = NODE_SCENE.instantiate() as LevelNode
	node.name = "Node%d" % number
	cell.add_child(node)
	node.setup(id, number, finale, node_state, next)
	var stars: LevelStars = LevelStars.new(UiTokens.LEVEL_NODE_STAR)
	stars.name = "Stars"
	stars.custom_minimum_size.y = float(UiTokens.LEVEL_NODE_STAR)
	stars.show_mask(mask)
	stars.modulate.a = 1.0 if node_state == LevelNode.State.CLEARED else 0.0
	cell.add_child(stars)
	_nodes.append(node)
	_stars[id] = stars
	return node


func nodes() -> Array[LevelNode]:
	return _nodes


func stars_of(id: String) -> LevelStars:
	return _stars.get(id) as LevelStars


func name_text() -> String:
	return _name_label.text


## The rule ids drawn in the header, in order.
func rule_ids() -> Array[String]:
	var ids: Array[String] = []
	for plate: Node in _rule_box.get_children():
		ids.append(str(plate.get_meta("rule")))
	return ids


func has_lock_band() -> bool:
	return _body.has_node("LockBand")


## A cream disc with a navy border and the one-colour rule icon inside it.
func _rule_plate(rule: String) -> Control:
	var plate: PanelContainer = PanelContainer.new()
	plate.name = "Rule_%s" % rule
	plate.set_meta("rule", rule)
	plate.custom_minimum_size = Vector2.ONE * float(UiTokens.LEVEL_RULE_PLATE)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = UiTokens.CREAM
	style.set_border_width_all(UiTokens.BORDER_THIN)
	style.border_color = UiTokens.NAVY
	style.set_corner_radius_all(UiTokens.RADIUS_PILL)
	plate.add_theme_stylebox_override("panel", style)
	var icon: TextureRect = TextureRect.new()
	icon.texture = RULE_ICONS[rule]
	icon.custom_minimum_size = Vector2.ONE * float(UiTokens.LEVEL_RULE_ICON)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(icon)
	return plate


## Locked tier: the M2 lock and one word, in the room the nodes would take.
func _locked_band() -> Control:
	var band: HBoxContainer = HBoxContainer.new()
	band.name = "LockBand"
	band.custom_minimum_size = Vector2(0.0, float(UiTokens.LEVEL_LOCKED_BAND))
	band.alignment = BoxContainer.ALIGNMENT_CENTER
	band.add_theme_constant_override("separation", UiTokens.SPACE_2)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lock: TextureRect = TextureRect.new()
	lock.texture = LOCK_ICON
	lock.custom_minimum_size = Vector2.ONE * float(UiTokens.ICON_M)
	lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(lock)
	var word: Label = Label.new()
	word.text = "Locked"
	word.theme_type_variation = &"CaptionLabel"
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(word)
	return band
