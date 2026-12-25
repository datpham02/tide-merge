class_name SkinCard
extends Button
## One card of the Skins screen's strip (phase3-design.md 4; m6-design.md 3.3, 6.1),
## 232 x 280 px on the Phase 2 card plates, the Aquarium's hierarchy: the picture in a
## 176 x 132 box, the name on one line, the state line (icon 44 + text), every text and
## icon 8 px or more inside the plate's inner face (SOU-275, `SkinsTokens.CARD_FACE`;
## the picture was 148 tall and the state line lay on the rim). It shows what
## `Skins` says (`show_skin`) and reports a tap as `pressed`; **a tap on a card never
## buys** (6.1): the screen only selects it, buying is the action button.
##
## States (4.1), each told by more than colour:
## - Equipped: `card_plate`, the `badge_equipped` seal at the top right, the state line
##   `badge_equipped` + "Equipped".
## - Owned: `card_plate`, no seal, `badge_owned` + "Owned".
## - For sale: `card_plate`, the coin + the price in navy.
## - Can't afford: the hatched `card_plate_locked`, the picture at 0.78 alpha, the coin
##   + the price in `COIN_SHORT`.
## - Earned, locked: `card_plate_locked`, a navy silhouette, the lock on its light plate,
##   the `book_chip` progress "7 / 11" and the condition (26 px, two lines at most).
## - New (earned, owned, unseen): as Owned with the `badge_new` corner ribbon until the
##   card is selected once.
## Selected (exactly one card, the stage's): `card_plate_selected`, or a 6 px gold
## outline over `card_plate_locked`.

const PLATE: Texture2D = preload("res://assets/ui/art/phase2/card_plate.png")
const PLATE_SELECTED: Texture2D = preload("res://assets/ui/art/phase2/card_plate_selected.png")
const PLATE_LOCKED: Texture2D = preload("res://assets/ui/art/phase2/card_plate_locked.png")
const CHIP_ART: Texture2D = preload("res://assets/ui/art/phase2/book_chip.png")
const LOCK_ART: Texture2D = preload("res://assets/ui/art/phase2/state_lock.png")
const EQUIPPED_ART: Texture2D = preload("res://assets/ui/art/phase3/badge_equipped.png")
const OWNED_ART: Texture2D = preload("res://assets/ui/art/phase3/badge_owned.png")
const NEW_ART: Texture2D = preload("res://assets/ui/art/phase3/badge_new.png")
const COIN_ICON: Texture2D = preload("res://assets/ui/icons/m2/coin_small.svg")
## The creature a creature-set card draws (the whale, size 10: big flat areas, so the
## sets differ at a glance).
const SET_CARD_SIZE: int = SkinsTokens.SET_CARD_SIZE
## SOU-260: a pool theme card shows its painted scene picture.
const POOL_CARD_FILE: String = PoolBackground.PICTURE
const CLASSIC_POOL_ART: String = "res://assets/pool_bg/standard/"
const EFFECT_DOTS: int = SkinsTokens.EFFECT_DOTS
const PRESSED_BRIGHTNESS: float = 0.92

var skin_id: String = ""
var state: Skins.Action = Skins.Action.UNKNOWN
var is_selected: bool = false
var shows_new: bool = false
var is_locked: bool = false

var _plate: Texture2D = PLATE
var _content: Control = null
var _picture: Panel = null
var _outline: Panel = null
var _seal: TextureRect = null
var _new_mark: TextureRect = null
var _chip: PanelContainer = null
var _progress: Label = null
var _lock: PanelContainer = null
var _name: Label = null
var _line: HBoxContainer = null
var _line_icon: TextureRect = null
var _line_label: Label = null
var _condition: Label = null
var _set_layers: Node2D = null
var _tween: Tween = null
var _scale_tween: Tween = null
var _bounce: Tween = null
var _seal_tween: Tween = null


func _init() -> void:
	custom_minimum_size = SkinsTokens.CARD
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pivot_offset = SkinsTokens.CARD * 0.5
	focus_mode = Control.FOCUS_ALL
	# The press and the drag go on to the strip (a STOP button kept the strip from ever
	# seeing a swipe, SOU-218); a swipe drops the press (`_notification`).
	mouse_filter = Control.MOUSE_FILTER_PASS
	toggle_mode = false
	clip_text = true
	text = ""
	_set_plate(PLATE)
	add_theme_stylebox_override("focus", _focus_style())
	_content = Control.new()
	_content.name = "Content"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_content)
	var box: Rect2 = SkinsTokens.CARD_PICTURE
	# The picture box: a rounded mask (radius 12) so a pool crop stays inside.
	_picture = Panel.new()
	_picture.name = "Picture"
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	var mask: StyleBoxFlat = StyleBoxFlat.new()
	mask.bg_color = Color.WHITE
	mask.set_corner_radius_all(SkinsTokens.CARD_PICTURE_RADIUS)
	mask.anti_aliasing = true
	_picture.add_theme_stylebox_override("panel", mask)
	_picture.position = box.position
	_picture.size = box.size
	_content.add_child(_picture)
	_name = Label.new()
	_name.name = "Name"
	_name.theme_type_variation = &"CaptionLabel"
	_name.add_theme_color_override("font_color", UiTokens.NAVY)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.clip_text = true
	_content.add_child(_name)
	_line = HBoxContainer.new()
	_line.name = "StateLine"
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.alignment = BoxContainer.ALIGNMENT_CENTER
	_line.add_theme_constant_override("separation", SkinsTokens.CARD_STATE_GAP)
	_content.add_child(_line)
	_line_icon = TextureRect.new()
	_line_icon.name = "Icon"
	_line_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line_icon.custom_minimum_size = Vector2.ONE * SkinsTokens.CARD_STATE_ICON
	_line_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_line_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_line_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_line.add_child(_line_icon)
	_line_label = Label.new()
	_line_label.name = "State"
	_line_label.theme_type_variation = &"SectionLabel"
	_line_label.add_theme_color_override("font_color", UiTokens.NAVY)
	_line_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_line_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_line_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.add_child(_line_label)
	# The locked card's condition: two short lines in the state line's place (y 189 to
	# 245, on the plate's inner face, SOU-275), broken by `_fit_condition` (never by the
	# label's own wrap, which can make a third line spill under the card).
	_condition = Label.new()
	_condition.name = "Condition"
	_condition.theme_type_variation = &"CaptionLabel"
	_condition.add_theme_font_size_override("font_size", SkinsTokens.CARD_CONDITION_FONT)
	_condition.add_theme_color_override("font_color", UiTokens.NAVY)
	_condition.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_condition.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_condition.autowrap_mode = TextServer.AUTOWRAP_OFF
	_condition.max_lines_visible = SkinsTokens.CARD_CONDITION_LINES
	_condition.clip_text = true
	_condition.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_condition.position = Vector2(SkinsTokens.CARD_TEXT_LEFT, SkinsTokens.CARD_CONDITION_Y)
	_condition.size = Vector2(SkinsTokens.CARD_TEXT_ROOM, SkinsTokens.CARD_CONDITION_HEIGHT)
	_content.add_child(_condition)
	_chip = _make_chip()
	_content.add_child(_chip)
	_lock = _make_lock_plate()
	_content.add_child(_lock)
	_new_mark = _mark("NewMark", NEW_ART, SkinsTokens.NEW_BOX, Vector2.ONE * SkinsTokens.NEW_INSET)
	_seal = _mark("Seal", EQUIPPED_ART, Vector2.ONE * SkinsTokens.SEAL,
			Vector2(SkinsTokens.CARD.x - SkinsTokens.SEAL_INSET - SkinsTokens.SEAL, SkinsTokens.SEAL_INSET))
	_outline = Panel.new()
	_outline.name = "SelectOutline"
	_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring: StyleBoxFlat = StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = UiTokens.GOLD_DARK
	ring.set_border_width_all(SkinsTokens.SELECT_OUTLINE)
	ring.set_corner_radius_all(UiTokens.RADIUS_M)
	ring.anti_aliasing = true
	_outline.add_theme_stylebox_override("panel", ring)
	_outline.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content.add_child(_outline)
	_seal.visible = false
	_new_mark.visible = false
	_chip.visible = false
	_lock.visible = false
	_condition.visible = false
	_outline.visible = false
	button_down.connect(_press.bind(true))
	button_up.connect(_press.bind(false))


func _mark(node_name: String, texture: Texture2D, box: Vector2, at: Vector2) -> TextureRect:
	var mark: TextureRect = TextureRect.new()
	mark.name = node_name
	mark.texture = texture
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.position = at
	mark.size = box
	mark.pivot_offset = box * 0.5
	_content.add_child(mark)
	return mark


## The progress chip: `book_chip` (white, tinted cream), 112 x 36, text 24 navy.
func _make_chip() -> PanelContainer:
	var chip: PanelContainer = PanelContainer.new()
	chip.name = "ProgressChip"
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = CHIP_ART
	style.texture_margin_left = SkinsTokens.CHIP_MARGINS.x
	style.texture_margin_top = SkinsTokens.CHIP_MARGINS.y
	style.texture_margin_right = SkinsTokens.CHIP_MARGINS.z
	style.texture_margin_bottom = SkinsTokens.CHIP_MARGINS.w
	style.content_margin_left = 0.0
	style.content_margin_right = 0.0
	style.content_margin_top = 0.0
	style.content_margin_bottom = 0.0
	style.modulate_color = UiTokens.CREAM
	chip.add_theme_stylebox_override("panel", style)
	chip.position = SkinsTokens.CHIP_POSITION
	chip.size = SkinsTokens.CHIP_SIZE
	chip.custom_minimum_size = SkinsTokens.CHIP_SIZE
	_progress = Label.new()
	_progress.name = "Progress"
	_progress.theme_type_variation = &"CaptionLabel"
	_progress.add_theme_font_size_override("font_size", SkinsTokens.CHIP_FONT)
	_progress.add_theme_color_override("font_color", UiTokens.NAVY)
	_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_progress.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(_progress)
	return chip


## The lock: `state_lock` 44 on the Book's light plate (68) at the picture's lower right.
func _make_lock_plate() -> PanelContainer:
	var plate: PanelContainer = PanelContainer.new()
	plate.name = "LockPlate"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = UiTokens.SKY_LIGHT
	style.set_corner_radius_all(UiTokens.RADIUS_PILL)
	style.set_border_width_all(UiTokens.BORDER_THIN)
	style.border_color = UiTokens.NAVY
	style.anti_aliasing = true
	plate.add_theme_stylebox_override("panel", style)
	plate.position = Vector2(SkinsTokens.CARD.x - SkinsTokens.LOCK_FROM_RIGHT, SkinsTokens.LOCK_Y)
	plate.size = Vector2.ONE * SkinsTokens.LOCK_PLATE
	plate.custom_minimum_size = Vector2.ONE * SkinsTokens.LOCK_PLATE
	var icon: TextureRect = TextureRect.new()
	icon.name = "Lock"
	icon.texture = LOCK_ART
	icon.custom_minimum_size = Vector2.ONE * SkinsTokens.LOCK_ICON
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(icon)
	return plate


## The strip started to scroll under the finger: the press is dropped, so the lift does
## not select this card (a swipe is not a tap) and the card does not stay drawn pressed.
## Briefly disabling a button is how Godot ends a press.
func _notification(what: int) -> void:
	if what == NOTIFICATION_SCROLL_BEGIN and not disabled:
		disabled = true
		disabled = false


## The plate of the state: every style of the button draws it; the pressed one a little
## darker.
func _set_plate(texture: Texture2D) -> void:
	_plate = texture
	for style_name: String in ["normal", "hover", "disabled"]:
		add_theme_stylebox_override(style_name, _plate_style(texture, 1.0))
	for style_name: String in ["pressed", "hover_pressed"]:
		add_theme_stylebox_override(style_name, _plate_style(texture, PRESSED_BRIGHTNESS))


func _plate_style(texture: Texture2D, brightness: float) -> StyleBoxTexture:
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = texture
	style.texture_margin_left = SkinsTokens.CARD_MARGINS.x
	style.texture_margin_top = SkinsTokens.CARD_MARGINS.y
	style.texture_margin_right = SkinsTokens.CARD_MARGINS.z
	style.texture_margin_bottom = SkinsTokens.CARD_MARGINS.w
	style.modulate_color = Color(brightness, brightness, brightness, 1.0)
	return style


func _focus_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	style.draw_center = false
	style.border_color = UiTokens.GOLD
	style.set_border_width_all(UiTokens.BORDER + 4)
	style.set_corner_radius_all(UiTokens.RADIUS_M)
	style.anti_aliasing = true
	return style


## Shows `id` as `skins` sees it now. `selected`: the card of the stage. `is_fresh`: an
## earned skin unlocked since the screen was last opened (its "New" ribbon stays until
## the card is selected once, 6.1).
func show_skin(skins: Skins, id: String, selected: bool, is_fresh: bool) -> void:
	skin_id = id
	state = skins.action_for(id)
	is_selected = selected
	var catalog: SkinCatalog = skins.catalog
	_name.text = catalog.name_of(id)
	_fit_name()
	is_locked = state == Skins.Action.LOCKED
	var short: bool = state == Skins.Action.CANT_AFFORD
	shows_new = is_fresh and skins.is_owned(id) and catalog.is_earned(id) and state != Skins.Action.EQUIPPED
	_build_picture(skins, id)
	_picture.modulate.a = SkinsTokens.CANT_AFFORD_PICTURE if short else 1.0
	_lock.visible = is_locked
	_chip.visible = is_locked and catalog.earn_rule(id) != ""
	if _chip.visible:
		var done: Vector2i = skins.earn_progress(id)
		_progress.text = "%d / %d" % [done.x, done.y]
	_new_mark.visible = shows_new
	_show_seal(state == Skins.Action.EQUIPPED)
	if is_locked or short:
		_set_plate(PLATE_LOCKED)
	else:
		_set_plate(PLATE_SELECTED if selected else PLATE)
	_outline.visible = selected and _plate == PLATE_LOCKED
	_show_line(skins, id)


func _show_seal(on: bool) -> void:
	if _seal_tween != null and _seal_tween.is_valid():
		_seal_tween.kill()
	_seal_tween = null
	_seal.visible = on
	_seal.scale = Vector2.ONE
	_seal.modulate.a = 1.0


func _show_line(skins: Skins, id: String) -> void:
	_line.visible = true
	_condition.visible = false
	var tab_size: int = tab_state_font_size(_line_label.get_theme_font("font"), skins, skins.catalog.category_of(id))
	match state:
		Skins.Action.BUY:
			_set_line(COIN_ICON, UiFormat.score(skins.price(id)), UiTokens.NAVY, tab_size)
		Skins.Action.CANT_AFFORD:
			_set_line(COIN_ICON, UiFormat.score(skins.price(id)), UiTokens.COIN_SHORT, tab_size)
		Skins.Action.EQUIP:
			_set_line(OWNED_ART, "Owned", UiTokens.NAVY, tab_size)
		Skins.Action.EQUIPPED:
			_set_line(EQUIPPED_ART, "Equipped", UiTokens.NAVY, tab_size)
		Skins.Action.LOCKED:
			_line.visible = false
			_condition.visible = true
			_fit_condition(skins.catalog.unlock_text(id))
		_:
			_set_line(null, "", UiTokens.NAVY, tab_size)


## The state line (4, fit rule, with the Board's 12 px on SOU-235): the icon stays 44;
## the text is drawn at `tab_size` (SOU-275: one size on every card of a tab, the
## largest at which every state word of the tab fits) and shrinks on in steps of 2 only
## if the group still does not fit on one line between 12 px inside each side of the
## cream area (x 27 to 205). The group is centred in its row (y 196 to 244, on the
## plate's inner face, SOU-275) and placed again after its font size changed, from the
## label's real size.
func _set_line(icon: Texture2D, label: String, colour: Color, tab_size: int) -> void:
	_line_icon.texture = icon
	_line_icon.visible = icon != null
	_line_label.text = label
	_line_label.visible = not label.is_empty()
	_line_label.add_theme_color_override("font_color", colour)
	var font: Font = _line_label.get_theme_font("font")
	var fitted: int = mini(state_font_size(font, label, icon != null), tab_size)
	_line_label.add_theme_font_size_override("font_size", fitted)
	# The label's real width can be a little wider than the string (its style's margins):
	# shrink on until the whole group fits.
	_line.reset_size()
	var group: Vector2 = _line.get_combined_minimum_size()
	while group.x > SkinsTokens.CARD_TEXT_ROOM and fitted > SkinsTokens.CARD_STATE_FONT_MIN:
		fitted -= 2
		_line_label.add_theme_font_size_override("font_size", fitted)
		_line.reset_size()
		group = _line.get_combined_minimum_size()
	_line.size = group
	_line.position = Vector2(SkinsTokens.CARD_TEXT_LEFT + (SkinsTokens.CARD_TEXT_ROOM - group.x) * 0.5,
			SkinsTokens.CARD_STATE_Y + (SkinsTokens.CARD_STATE_HEIGHT - group.y) * 0.5)


## The font size of the fit rule for `label` (with the 44 px icon when `with_icon`):
## the largest of 40, 38, ... 24 at which icon + 8 + text fit the 178 px between the cream
## area's sides less 12 px each.
static func state_font_size(font: Font, label: String, with_icon: bool) -> int:
	var icon_room: float = (SkinsTokens.CARD_STATE_ICON + float(SkinsTokens.CARD_STATE_GAP)) if with_icon else 0.0
	var fitted: int = SkinsTokens.CARD_STATE_FONT
	while fitted > SkinsTokens.CARD_STATE_FONT_MIN and icon_room + font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > SkinsTokens.CARD_TEXT_ROOM:
		fitted -= 2
	return fitted


## SOU-275: the one state-text size of a tab (Board 2026-12-25: one common look across
## the cards of a tab): the smallest fit-rule size of every state word a card of
## `category` can show ("Owned", "Equipped" and the price of each coin skin with a card),
## each with its icon.
static func tab_state_font_size(font: Font, skins: Skins, category: String) -> int:
	var words: Array[String] = ["Owned", "Equipped"]
	for skin_id: String in skins.cards(category):
		if skins.catalog.is_coin(skin_id):
			words.append(UiFormat.score(skins.price(skin_id)))
	var smallest: int = SkinsTokens.CARD_STATE_FONT
	for word: String in words:
		smallest = mini(smallest, state_font_size(font, word, true))
	return smallest


## The locked condition in the 178 x 56 row at y 189 (SOU-275; was 60 at y 212, over the
## rim): one line if it fits, else the two lines of the word break that makes the longer
## one shortest. The font starts at 26 and shrinks in steps of 2 to 22 until every line
## fits 178 px and the label's real height (its lines with the theme's spacing) fits 56.
func _fit_condition(text: String) -> void:
	var font: Font = _condition.get_theme_font("font")
	var fitted: int = SkinsTokens.CARD_CONDITION_FONT
	while true:
		var lines: PackedStringArray = condition_lines(font, text, fitted)
		_condition.add_theme_font_size_override("font_size", fitted)
		_condition.text = "\n".join(lines)
		var widest: float = 0.0
		for line: String in lines:
			widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x)
		var fits: bool = widest <= SkinsTokens.CARD_TEXT_ROOM and _condition.get_minimum_size().y <= SkinsTokens.CARD_CONDITION_HEIGHT
		if fits or fitted <= SkinsTokens.CARD_CONDITION_FONT_MIN:
			break
		fitted -= 2
	# Placed again after the font size changed: the row's box, whatever the text needs.
	_condition.position = Vector2(SkinsTokens.CARD_TEXT_LEFT, SkinsTokens.CARD_CONDITION_Y)
	_condition.size = Vector2(SkinsTokens.CARD_TEXT_ROOM, SkinsTokens.CARD_CONDITION_HEIGHT)


## `text` as at most two lines at `font_size`: itself when it fits the room, else split at
## the space that makes the longer line shortest.
static func condition_lines(font: Font, text: String, font_size: int) -> PackedStringArray:
	var room: float = SkinsTokens.CARD_TEXT_ROOM
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x <= room:
		return PackedStringArray([text])
	var words: PackedStringArray = text.split(" ", false)
	var best: PackedStringArray = PackedStringArray([text])
	var best_width: float = INF
	for cut: int in range(1, words.size()):
		var first: String = " ".join(words.slice(0, cut))
		var second: String = " ".join(words.slice(cut))
		var width: float = maxf(font.get_string_size(first, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x,
				font.get_string_size(second, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x)
		if width < best_width:
			best_width = width
			best = PackedStringArray([first, second])
	return best


## The name stays on one line with 10 px to each side of the cream area: the font
## shrinks for a long one. The label is placed again after its font size changed.
func _fit_name() -> void:
	var font: Font = _name.get_theme_font("font")
	var room: float = SkinsTokens.CARD_NAME_ROOM
	var fitted: int = SkinsTokens.CARD_NAME_FONT
	while fitted > SkinsTokens.CARD_NAME_FONT_MIN and font.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > room:
		fitted -= 2
	_name.add_theme_font_size_override("font_size", fitted)
	# The label is as tall as its font's line (43 px at 34): its box is centred on the
	# name row's middle (y 170, SOU-275; was 190), between the picture and the state line.
	_name.reset_size()
	var tall: float = maxf(_name.get_combined_minimum_size().y, SkinsTokens.CARD_NAME_HEIGHT)
	_name.size = Vector2(SkinsTokens.CARD_INNER_WIDTH, tall)
	_name.position = Vector2(SkinsTokens.CARD_INSET, SkinsTokens.CARD_NAME_Y + (SkinsTokens.CARD_NAME_HEIGHT - tall) * 0.5)


# --- The picture ------------------------------------------------------------------------

func _build_picture(skins: Skins, id: String) -> void:
	for child: Node in _picture.get_children():
		_picture.remove_child(child)
		child.queue_free()
	_set_layers = null
	match skins.catalog.category_of(id):
		SkinCatalog.CATEGORY_CREATURE_SET:
			_picture_set(skins, id, is_locked)
		SkinCatalog.CATEGORY_POOL_THEME:
			_picture_pool(skins.catalog, id)
		SkinCatalog.CATEGORY_MERGE_EFFECT:
			_picture_effect(skins.catalog, id, is_locked)


## The whale of the set **without its bubble** (4.1), its visible body fitted to the
## 176 x 132 box; a navy silhouette with no eyes when the set is a locked earned skin.
func _picture_set(skins: Skins, id: String, silhouette: bool) -> void:
	var balance: Balance = Balance.load_default()
	var textures: CreatureTextures = CreatureTextures.for_set(id, skins.catalog)
	var creature_id: String = balance.creature_id(SET_CARD_SIZE)
	var base: Texture2D = textures.get_layer(creature_id, CreatureTextures.LAYER_BASE)
	var box: Vector2 = SkinsTokens.CARD_PICTURE.size
	_set_layers = Node2D.new()
	_set_layers.name = "SetPicture"
	_picture.add_child(_set_layers)
	if base == null:
		return
	var used: Rect2 = MenuOceanLife.opaque_rect(base)
	var body: Rect2 = Rect2(used.position - base.get_size() * 0.5, used.size)
	var factor: float = minf(box.x / maxf(body.size.x, 1.0), box.y / maxf(body.size.y, 1.0))
	_set_layers.position = box * 0.5 - body.get_center() * factor
	var sprite: Sprite2D = _sprite("Base", base, factor)
	if silhouette:
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = BookPicture._shader()
		material.set_shader_parameter("tint", UiTokens.NAVY)
		sprite.material = material
	else:
		_sprite("Eyes", textures.get_layer(creature_id, CreatureTextures.LAYER_EYES_OPEN), factor)


func _sprite(node_name: String, texture: Texture2D, factor: float) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = node_name
	sprite.texture = texture
	sprite.scale = Vector2.ONE * factor
	sprite.visible = texture != null
	_set_layers.add_child(sprite)
	return sprite


## A rounded crop of the bottom of the theme's painted picture (the Classic
## pool's for the default), filling the box: the colour, the corals and the sand
## tell the themes apart.
func _picture_pool(catalog: SkinCatalog, id: String) -> void:
	var folder: String = catalog.art_path(id)
	if folder.is_empty():
		folder = CLASSIC_POOL_ART
	if not folder.ends_with("/"):
		folder += "/"
	var box: Vector2 = SkinsTokens.CARD_PICTURE.size
	for file_name: String in [POOL_CARD_FILE]:
		var texture: Texture2D = CreatureTextures._load(folder + file_name)
		if texture == null:
			continue
		var crop: AtlasTexture = AtlasTexture.new()
		crop.atlas = texture
		var wide: float = float(texture.get_width())
		var high: float = float(texture.get_height())
		var tall: float = minf(high, wide * box.y / box.x)
		crop.region = Rect2(0.0, high - tall, wide, tall)
		var rect: TextureRect = TextureRect.new()
		rect.name = file_name.get_basename().capitalize()
		rect.texture = crop
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		rect.size = box
		_picture.add_child(rect)


## The splash: a ring of 7 of the effect's particle (or the Classic bubble) in its tints
## on a deep-ocean disc of radius 66. A locked earned effect is its silhouette: the same
## ring flat navy on a light disc.
func _picture_effect(catalog: SkinCatalog, id: String, silhouette: bool) -> void:
	var box: Vector2 = SkinsTokens.CARD_PICTURE.size
	var radius: float = SkinsTokens.EFFECT_DISC_RADIUS
	var disc: Panel = Panel.new()
	disc.name = "Disc"
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = UiTokens.SKY_LIGHT if silhouette else UiTokens.DEEP_OCEAN
	style.border_color = UiTokens.NAVY
	style.set_border_width_all(UiTokens.BORDER_THIN)
	style.set_corner_radius_all(UiTokens.RADIUS_PILL)
	style.anti_aliasing = true
	disc.add_theme_stylebox_override("panel", style)
	disc.size = Vector2.ONE * radius * 2.0
	disc.position = box * 0.5 - disc.size * 0.5
	_picture.add_child(disc)
	var tints: Array[Color] = []
	for hex: String in catalog.tints(id):
		if Color.html_is_valid(hex):
			tints.append(UiTokens.NAVY if silhouette else Color.html(hex))
	if tints.is_empty():
		# Classic: fx_bubble.png at white 1.0, as the game draws it (SOU-264).
		tints.append(UiTokens.NAVY if silhouette else Color.WHITE)
	var texture: Texture2D = _effect_texture(catalog, id)
	var centre: Vector2 = box * 0.5
	for index: int in range(EFFECT_DOTS):
		var angle: float = TAU * float(index) / float(EFFECT_DOTS)
		var dot: Control = _effect_dot(texture, tints[index % tints.size()])
		dot.position = centre + Vector2.from_angle(angle) * radius * SkinsTokens.EFFECT_RING - dot.size * 0.5
		_picture.add_child(dot)


func _effect_dot(texture: Texture2D, tint: Color) -> Control:
	var side: float = SkinsTokens.EFFECT_DOT
	if texture != null:
		var rect: TextureRect = TextureRect.new()
		rect.texture = texture
		rect.modulate = tint
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.size = Vector2.ONE * side
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return rect
	var dot: Panel = Panel.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(tint, 0.9)
	style.border_color = Color.WHITE
	style.set_border_width_all(3)
	style.set_corner_radius_all(UiTokens.RADIUS_PILL)
	style.anti_aliasing = true
	dot.add_theme_stylebox_override("panel", style)
	dot.size = Vector2.ONE * side
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return dot


## The first particle PNG of an effect's folder (file-name order); for Classic the bubble
## the game draws, `fx_bubble.png` (SOU-264; was a drawn dot); null when an effect's art
## is not in the build (a dot is drawn instead).
static func _effect_texture(catalog: SkinCatalog, id: String) -> Texture2D:
	if catalog.is_default(id):
		return Effects.classic_bubble_texture()
	var folder: String = catalog.art_path(id)
	if folder.is_empty() or not DirAccess.dir_exists_absolute(folder):
		return null
	if not folder.ends_with("/"):
		folder += "/"
	var listed: PackedStringArray = ResourceLoader.list_directory(folder) if folder.begins_with("res://") else DirAccess.get_files_at(folder)
	var names: Array[String] = []
	for file_name: String in listed:
		if file_name.get_extension().to_lower() == "png":
			names.append(file_name)
	names.sort()
	if names.is_empty():
		return null
	return CreatureTextures._load(folder + names[0])


# --- Motion (part 8) ------------------------------------------------------------------

## Pressed: 0.95 in 0.06 s; back to 1.0 on release (unless the select bounce took over).
func _press(down: bool) -> void:
	if not down and _bounce != null and _bounce.is_valid():
		return
	if _scale_tween != null and _scale_tween.is_valid():
		_scale_tween.kill()
	if not is_inside_tree():
		return
	_scale_tween = create_tween()
	_scale_tween.tween_property(self, "scale", Vector2.ONE * (UiMotion.PRESS_SCALE if down else 1.0), UiMotion.PRESS_TIME)


## The longest step a held tween takes in one frame (one 30 fps frame).
const HELD_MAX_STEP_S: float = 1.0 / 30.0

## Tweens started by a tap that may load pictures in the same frame (a skin's 33 textures
## take 50 to 80 ms headless, more on a phone). Such a frame's long delta would be spent on
## the tween before it is drawn (Board 2026-12-24, SOU-264: the select bounce was mostly
## over). A held tween is paused and stepped by `_process`: not in the frame of the tap nor
## the next one (whose delta holds the load), then by each frame's delta, at most
## HELD_MAX_STEP_S, so every part of it is seen however long a frame takes.
var _held: Array[Tween] = []
var _held_from_frame: int = 0


## Holds `tween` (see `_held`) and returns it.
func _hold(tween: Tween) -> Tween:
	tween.pause()
	_held.append(tween)
	_held_from_frame = Engine.get_process_frames() + 2
	set_process(true)
	return tween


func _process(delta: float) -> void:
	if Engine.get_process_frames() < _held_from_frame:
		return
	for tween: Tween in _held.duplicate():
		if tween == null or not tween.is_valid():
			_held.erase(tween)
			continue
		tween.custom_step(minf(delta, HELD_MAX_STEP_S))
		if not tween.is_valid():
			_held.erase(tween)
	if _held.is_empty():
		set_process(false)


## The card was selected: it scales 1.0 to 1.06 to 1.0 in 0.15 s, held (see `_held`).
func bounce() -> void:
	if _scale_tween != null and _scale_tween.is_valid():
		_scale_tween.kill()
	if _bounce != null and _bounce.is_valid():
		_bounce.kill()
	if not is_inside_tree():
		return
	scale = Vector2.ONE
	var half: float = SkinsTokens.SELECT_S * 0.5
	_bounce = create_tween()
	_bounce.tween_property(self, "scale", Vector2.ONE * SkinsTokens.SELECT_PEAK, half).set_ease(Tween.EASE_OUT)
	_bounce.tween_property(self, "scale", Vector2.ONE, half).set_ease(Tween.EASE_IN)
	_hold(_bounce)


func is_bouncing() -> bool:
	return _bounce != null and _bounce.is_valid()


## The card was just equipped: its seal scales 0 to 1.15 to 1.0 in 0.25 s.
func pop_seal() -> void:
	if not _seal.visible or not is_inside_tree():
		return
	_show_seal(true)
	_seal.scale = Vector2.ZERO
	_seal_tween = create_tween()
	_seal_tween.tween_property(_seal, "scale", Vector2.ONE * SkinsTokens.SEAL_POP_PEAK, SkinsTokens.SEAL_POP_S * 0.6).set_ease(Tween.EASE_OUT)
	_seal_tween.tween_property(_seal, "scale", Vector2.ONE, SkinsTokens.SEAL_POP_S * 0.4).set_ease(Tween.EASE_IN_OUT)
	_hold(_seal_tween)


## This card is no longer equipped: its seal fades out in 0.15 s.
func fade_seal() -> void:
	if not is_inside_tree():
		return
	_show_seal(true)
	_seal_tween = create_tween()
	_seal_tween.tween_property(_seal, "modulate:a", 0.0, SkinsTokens.SEAL_FADE_S)
	_seal_tween.tween_callback(_show_seal.bind(false))
	_hold(_seal_tween)


func is_seal_moving() -> bool:
	return _seal_tween != null and _seal_tween.is_valid()


## A refused tap on the action button's card: it shakes 0.15 s.
func shake() -> void:
	_stop_shake()
	var step: float = UiTokens.SHOP_SHAKE_S / 4.0
	_tween = create_tween()
	_tween.tween_property(_content, "position:x", UiTokens.SHOP_SHAKE_PX, step)
	_tween.tween_property(_content, "position:x", -UiTokens.SHOP_SHAKE_PX, step * 2.0)
	_tween.tween_property(_content, "position:x", 0.0, step)


func _stop_shake() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	_content.position.x = 0.0


## Every tween of the card ends now (the screen closed): the card at rest.
func stop_motion() -> void:
	_stop_shake()
	for tween: Tween in [_scale_tween, _bounce]:
		if tween != null and tween.is_valid():
			tween.kill()
	_scale_tween = null
	_bounce = null
	scale = Vector2.ONE
	_show_seal(_seal.visible and state == Skins.Action.EQUIPPED)


## The card's running tweens (for the hidden-screen checks).
func tweens() -> Array[Tween]:
	var running: Array[Tween] = []
	for tween: Tween in [_tween, _scale_tween, _bounce, _seal_tween]:
		if tween != null:
			running.append(tween)
	return running


# --- Read-outs ---------------------------------------------------------------------

func name_text() -> String:
	return _name.text


## The state line as read: "Owned", "Equipped", "800", "" for a locked card.
func state_text() -> String:
	return _line_label.text if _line.visible else ""


## The condition as read (its two lines joined again), "" when not shown.
func condition_text() -> String:
	return _condition.text.replace("\n", " ") if _condition.visible else ""


## The condition's lines as drawn.
func condition_lines_shown() -> PackedStringArray:
	return _condition.text.split("\n") if _condition.visible else PackedStringArray()


## The `book_chip` progress ("7 / 11"), "" when the chip is not drawn.
func progress_text() -> String:
	return _progress.text if _chip.visible else ""


func price_colour() -> Color:
	return _line_label.get_theme_color("font_color")


func coin_visible() -> bool:
	return state_icon_texture() == COIN_ICON


## The icon of the state line now, null when none shows.
func state_icon_texture() -> Texture2D:
	return _line_icon.texture if _line.visible and _line_icon.visible else null


func lock_visible() -> bool:
	return _lock.visible


## The `badge_equipped` seal at the top right.
func seal_visible() -> bool:
	return _seal.visible


## The `badge_new` corner ribbon at the top left.
func new_mark_visible() -> bool:
	return _new_mark.visible


func is_silhouette() -> bool:
	return is_locked


## The plate drawn now (`card_plate`, `_selected` or `_locked`).
func plate() -> Texture2D:
	return _plate


## The 6 px gold outline of a selected `card_plate_locked` card.
func selection_outline_visible() -> bool:
	return _outline.visible


## True when the card shows the selected look (the gold plate or the gold outline).
func shows_selected() -> bool:
	return _plate == PLATE_SELECTED or _outline.visible


func picture_alpha() -> float:
	return _picture.modulate.a


## The nodes whose real rectangles the layout checks read.
func picture_box() -> Control:
	return _picture


func name_label() -> Label:
	return _name


func state_line() -> HBoxContainer:
	return _line


func state_icon() -> TextureRect:
	return _line_icon


func state_label() -> Label:
	return _line_label


func condition_label() -> Label:
	return _condition


func seal() -> TextureRect:
	return _seal


func new_mark() -> TextureRect:
	return _new_mark


func progress_chip() -> PanelContainer:
	return _chip


func lock_plate() -> PanelContainer:
	return _lock


## The silhouette's tint on a locked creature-set card (transparent otherwise).
func silhouette_material() -> ShaderMaterial:
	if _set_layers == null:
		return null
	var base: Sprite2D = _set_layers.get_node_or_null("Base") as Sprite2D
	return base.material as ShaderMaterial if base != null else null
