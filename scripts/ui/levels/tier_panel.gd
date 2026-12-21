class_name TierPanel
extends PanelContainer
## One tier on the level map (m3-design.md 7.2): a 952 px panel with the tier's header,
## a row of the rule icons the tier uses (Tide, Current, Tilt, Timer, hungry shark), and
## its five level nodes in two rows (3 + 2) of 136 px round buttons 32 px apart, the
## stars of a cleared node under it. A tier the player has not reached shows its header
## and a lock band instead of the nodes.
##
## Phase 4 (phase4-screens.md 7.2; SOU-249): the `tier_panel` nine-patch (596 open, 292
## locked) with a 12 px inset; the header band `tier_band_light` (tiers 1 to 5) or
## `tier_band_dark` (6 to 8) 916 x 148 with the tier's emblem `tier_emblem_n` 120 at the
## right, the name 56 (navy on light, white with a navy outline 6 on dark) and the rule
## discs `rule_plate` 56 holding the m3 icons 44; then the nodes, rows 240 apart, so node 5's
## finale ring (with its dots, at the pulse's peak) keeps 16 px from the star row above it
## and from its own sockets (Board, SOU-249 render). No `map_dot` path (Board, same review):
## the rows are 32 apart and the 3 to 4 diagonal crosses node 2's sockets, so a path could
## only show stray single dots. A locked tier: `lock_band` 916 x 96 with `state_lock` 44 +
## "Locked". Every part is a node with its texture; nothing draws.
##
## The map owns the data: `build` and `add_node` only draw what they are given.

const PANEL_ART: Texture2D = preload("res://assets/ui/art/phase4/tier_panel.png")
const BAND_LIGHT: Texture2D = preload("res://assets/ui/art/phase4/tier_band_light.png")
const BAND_DARK: Texture2D = preload("res://assets/ui/art/phase4/tier_band_dark.png")
const EMBLEMS: Array[Texture2D] = [
	preload("res://assets/ui/art/phase4/tier_emblem_1.png"),
	preload("res://assets/ui/art/phase4/tier_emblem_2.png"),
	preload("res://assets/ui/art/phase4/tier_emblem_3.png"),
	preload("res://assets/ui/art/phase4/tier_emblem_4.png"),
	preload("res://assets/ui/art/phase4/tier_emblem_5.png"),
	preload("res://assets/ui/art/phase4/tier_emblem_6.png"),
	preload("res://assets/ui/art/phase4/tier_emblem_7.png"),
	preload("res://assets/ui/art/phase4/tier_emblem_8.png"),
]
const RULE_PLATE_ART: Texture2D = preload("res://assets/ui/art/phase4/rule_plate.png")
const LOCK_BAND_ART: Texture2D = preload("res://assets/ui/art/phase4/lock_band.png")
const LOCK_ICON: Texture2D = preload("res://assets/ui/art/phase2/state_lock.png")
## The five rule icons of a panel, by `ProgressStore` rule id. A gift is not a rule of
## the panel (it has no icon there).
const RULE_ICONS: Dictionary = {
	"tide": preload("res://assets/ui/art/levels/rule_tide.svg"),
	"current": preload("res://assets/ui/art/levels/rule_current.svg"),
	"tilt": preload("res://assets/ui/art/levels/rule_tilt.svg"),
	"timer": preload("res://assets/ui/art/levels/rule_timer.svg"),
	"shark": preload("res://assets/ui/art/levels/rule_shark.svg"),
}
const NODE_SCENE: PackedScene = preload("res://scenes/ui/levels/level_node.tscn")
## Inside the panel's border, around the header and the rows.
const PAD: int = 12
## Tiers from this one on have the dark header band: the name is white with the navy outline.
const DARK_HEADER_TIER: int = 6
## Nodes per row (rows of 3 and 2).
const ROW_COUNTS: Array[int] = [3, 2]

var tier: int = 0
var tier_locked: bool = false

var _body: Control = null
var _band: NinePatchRect = null
var _emblem: TextureRect = null
var _name_label: Label = null
var _rule_box: HBoxContainer = null
var _lock_band: NinePatchRect = null
var _nodes: Array[LevelNode] = []
var _stars: Dictionary = {}


func _init() -> void:
	custom_minimum_size.x = float(UiTokens.LEVEL_PANEL_WIDTH)
	mouse_filter = Control.MOUSE_FILTER_PASS
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = PANEL_ART
	style.texture_margin_left = UiTokens.TIER_PANEL_MARGINS.x
	style.texture_margin_top = UiTokens.TIER_PANEL_MARGINS.y
	style.texture_margin_right = UiTokens.TIER_PANEL_MARGINS.z
	style.texture_margin_bottom = UiTokens.TIER_PANEL_MARGINS.w
	style.set_content_margin_all(0.0)
	add_theme_stylebox_override("panel", style)
	_body = Control.new()
	_body.name = "Body"
	_body.mouse_filter = Control.MOUSE_FILTER_PASS
	_body.custom_minimum_size = Vector2(float(UiTokens.LEVEL_PANEL_WIDTH), UiTokens.TIER_PANEL_LOCKED)
	add_child(_body)


## Draws the header: `tier` 1 to 8, its `tier_name`, the rule ids it uses and whether
## the tier is locked (a lock band replaces the nodes).
func build(tier_number: int, tier_name: String, rule_ids: Array[String], locked: bool) -> void:
	tier = tier_number
	tier_locked = locked
	_body.custom_minimum_size.y = UiTokens.TIER_PANEL_LOCKED if locked else UiTokens.TIER_PANEL_OPEN
	var dark: bool = tier_number >= DARK_HEADER_TIER
	_band = _nine_patch("Band", BAND_DARK if dark else BAND_LIGHT, UiTokens.TIER_BAND_MARGINS)
	_band.position = Vector2(band_left(), float(PAD))
	_band.size = UiTokens.TIER_BAND
	_body.add_child(_band)
	_emblem = ResultKit.make_icon("Emblem", EMBLEMS[clampi(tier_number - 1, 0, EMBLEMS.size() - 1)], UiTokens.TIER_EMBLEM)
	_emblem.position = Vector2(UiTokens.TIER_BAND.x - UiTokens.TIER_EMBLEM_RIGHT - UiTokens.TIER_EMBLEM, (UiTokens.TIER_BAND_FACE - UiTokens.TIER_EMBLEM) * 0.5)
	_band.add_child(_emblem)
	_name_label = ResultKit.make_label("TierName", tier_name, UiTokens.TIER_NAME_FONT, UiTokens.WHITE if dark else UiTokens.NAVY)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if dark:
		_name_label.add_theme_color_override("font_outline_color", UiTokens.NAVY)
		_name_label.add_theme_constant_override("outline_size", UiTokens.TIER_NAME_OUTLINE)
	_band.add_child(_name_label)
	_rule_box = HBoxContainer.new()
	_rule_box.name = "Rules"
	_rule_box.add_theme_constant_override("separation", UiTokens.TIER_RULE_GAP)
	_rule_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rule_box.position = Vector2(UiTokens.TIER_NAME_X, UiTokens.TIER_RULE_Y)
	_band.add_child(_rule_box)
	for rule: String in rule_ids:
		if RULE_ICONS.has(rule):
			_rule_box.add_child(_rule_plate(rule))
	_place_name()
	if locked:
		_body.add_child(_locked_band())


## The band's left edge in the panel (the 916 band centred in the 952 panel).
static func band_left() -> float:
	return (float(UiTokens.LEVEL_PANEL_WIDTH) - UiTokens.TIER_BAND.x) * 0.5


## The name: 56, shrinking by 2 to 44 to keep 16 px from the emblem; above the rule discs
## (centred on 8 to 76) or, when the tier has no rule, centred on the band's face.
func _place_name() -> void:
	var room: float = _emblem.position.x - UiTokens.TIER_EMBLEM_RIGHT - UiTokens.TIER_NAME_X
	var outline: float = float(_name_label.get_theme_constant("outline_size"))
	var font_size: int = ResultKit.fit_font(_name_label, _name_label.text, UiTokens.TIER_NAME_FONT, UiTokens.TIER_NAME_FONT_MIN, room - outline)
	_name_label.add_theme_font_size_override("font_size", font_size)
	var box: Rect2 = Rect2(UiTokens.TIER_NAME_X, UiTokens.TIER_NAME_BOX.x, room, UiTokens.TIER_NAME_BOX.y - UiTokens.TIER_NAME_BOX.x)
	if _rule_box.get_child_count() == 0:
		box = Rect2(UiTokens.TIER_NAME_X, 0.0, room, UiTokens.TIER_BAND_FACE)
	# Placed again after its font size changed.
	ResultKit.place_label(_name_label, box)


## The rectangle of node `number` (1 to 5) in the panel: rows of 3 and 2, centred, 32 apart.
static func node_rect(number: int) -> Rect2:
	var row: int = 0 if number <= ROW_COUNTS[0] else 1
	var index: int = number - 1 - (0 if row == 0 else ROW_COUNTS[0])
	var count: int = ROW_COUNTS[row]
	var node: float = float(UiTokens.LEVEL_NODE)
	var width: float = node * count + float(UiTokens.LEVEL_NODE_GAP) * (count - 1)
	var left: float = (float(UiTokens.LEVEL_PANEL_WIDTH) - width) * 0.5 + (node + float(UiTokens.LEVEL_NODE_GAP)) * index
	return Rect2(left, UiTokens.TIER_ROWS_TOP + UiTokens.TIER_ROW_STEP * row, node, node)


## The star sockets' row of node `number` (44 tall, centred on it): 14 under a row-1 node,
## 34 under a row-2 node (clear of the finale ring's bottom; one line for the whole row).
static func stars_rect(number: int) -> Rect2:
	var node: Rect2 = node_rect(number)
	var width: float = float(UiTokens.LEVEL_NODE_STAR) * 3.0
	var gap: int = UiTokens.LEVEL_NODE_STARS_TOP if number <= ROW_COUNTS[0] else UiTokens.TIER_ROW_2_STARS_TOP
	return Rect2(node.get_center().x - width * 0.5, node.end.y + float(gap), width, float(UiTokens.LEVEL_NODE_STAR))


## The finale ring of node 5 (176 with its dots) in the panel, scaled by `scale` about the
## node's centre (the pulse's peak is `LEVEL_PULSE_PEAK`).
static func finale_ring_rect(factor: float = 1.0) -> Rect2:
	var node: Rect2 = node_rect(ROW_COUNTS[0] + ROW_COUNTS[1])
	var ring: Rect2 = Rect2(node.position + UiTokens.LEVEL_FINALE_OFFSET, Vector2.ONE * float(UiTokens.LEVEL_FINALE_RING))
	var centre: Vector2 = node.get_center()
	return Rect2(centre + (ring.position - centre) * factor, ring.size * factor)


## Adds the next node. `mask` is the level's stars mask: a cleared node shows its three
## sockets, an open or locked one keeps the room (the row stays hidden).
func add_node(id: String, number: int, finale: bool, node_state: LevelNode.State, next: bool, mask: int) -> LevelNode:
	if tier_locked:
		return null
	var node: LevelNode = NODE_SCENE.instantiate() as LevelNode
	node.name = "Node%d" % number
	_body.add_child(node)
	node.setup(id, number, finale, node_state, next)
	var rect: Rect2 = node_rect(number)
	node.position = rect.position
	node.size = rect.size
	var stars: LevelStars = LevelStars.new(UiTokens.LEVEL_NODE_STAR)
	stars.name = "Stars%d" % number
	_body.add_child(stars)
	var star_rect: Rect2 = stars_rect(number)
	stars.position = star_rect.position
	stars.size = star_rect.size
	stars.show_mask(mask)
	stars.modulate.a = 1.0 if node_state == LevelNode.State.CLEARED else 0.0
	_nodes.append(node)
	_stars[id] = stars
	return node


func nodes() -> Array[LevelNode]:
	return _nodes


func stars_of(id: String) -> LevelStars:
	return _stars.get(id) as LevelStars


func name_text() -> String:
	return _name_label.text


func name_label() -> Label:
	return _name_label


func band() -> NinePatchRect:
	return _band


func emblem() -> TextureRect:
	return _emblem


## The rule ids drawn in the header, in order.
func rule_ids() -> Array[String]:
	var ids: Array[String] = []
	for plate: Node in _rule_box.get_children():
		ids.append(str(plate.get_meta("rule")))
	return ids


func rule_plates() -> Array[Node]:
	return _rule_box.get_children()


func has_lock_band() -> bool:
	return _lock_band != null


func lock_band() -> NinePatchRect:
	return _lock_band


func _nine_patch(node_name: String, texture: Texture2D, margins: Vector4) -> NinePatchRect:
	var patch: NinePatchRect = NinePatchRect.new()
	patch.name = node_name
	patch.texture = texture
	patch.patch_margin_left = int(margins.x)
	patch.patch_margin_top = int(margins.y)
	patch.patch_margin_right = int(margins.z)
	patch.patch_margin_bottom = int(margins.w)
	patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return patch


## A `rule_plate` disc with the one-colour rule icon centred in it.
func _rule_plate(rule: String) -> Control:
	var plate: TextureRect = ResultKit.make_icon("Rule_%s" % rule, RULE_PLATE_ART, UiTokens.TIER_RULE_PLATE)
	plate.set_meta("rule", rule)
	var icon: TextureRect = ResultKit.make_icon("Icon", RULE_ICONS[rule], UiTokens.TIER_RULE_ICON)
	icon.position = Vector2.ONE * (UiTokens.TIER_RULE_PLATE - UiTokens.TIER_RULE_ICON) * 0.5
	plate.add_child(icon)
	return plate


## Locked tier: `lock_band` centred in the room under the header band, `state_lock` and
## "Locked" as one group centred on its face.
func _locked_band() -> Control:
	_lock_band = _nine_patch("LockBand", LOCK_BAND_ART, UiTokens.TIER_LOCK_BAND_MARGINS)
	var below: float = float(PAD) + UiTokens.TIER_BAND.y
	var height: float = float(UiTokens.LEVEL_LOCKED_BAND)
	_lock_band.position = Vector2(band_left(), below + (UiTokens.TIER_PANEL_LOCKED - below - height) * 0.5)
	_lock_band.size = Vector2(UiTokens.TIER_BAND.x, height)
	var group: HBoxContainer = ResultKit.make_group("Group", UiTokens.SPACE_2)
	group.add_child(ResultKit.make_icon("Lock", LOCK_ICON, float(UiTokens.TIER_LOCK_ICON)))
	group.add_child(ResultKit.make_label("Word", "Locked", UiTokens.TIER_LOCK_FONT))
	_lock_band.add_child(group)
	ResultKit.refresh_group(group, Rect2(0.0, 0.0, UiTokens.TIER_BAND.x, UiTokens.TIER_LOCK_FACE))
	return _lock_band
