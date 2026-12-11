class_name SkinCard
extends Button
## One card of the Skins screen's strip (m6-design.md 3.3, 6.1), built like the
## aquarium's `DecorCard` (232 x 280 px): the skin's small picture, its name on
## one line, and its state. It shows what `Skins` says (`show_skin`) and reports
## a tap as `pressed`; **a tap on a card never buys** (6.1): the screen only
## selects it, buying is the action button.
##
## States (6.1): Equipped (gold ring and a check), Owned (the word "Owned"),
## For sale (the coin and the price), For sale but short of coins (greyed, the
## price in the "short" colour), Earned and locked (the silhouette, a lock, the
## unlock condition in at most 24 characters and the progress "7 / 11"), New
## (earned, unseen: a small gold "New" mark until the card is selected once).
## A selected card has a navy-and-gold outline so the preview and the card
## agree; the equipped ring is the gold one.

const COIN_ICON: Texture2D = preload("res://assets/ui/icons/m2/coin_small.svg")
const LOCK_ICON: Texture2D = preload("res://assets/ui/icons/m2/lock.svg")
const RING_ART: Texture2D = preload("res://assets/ui/art/m6/card_equipped_ring.svg")
const CHECK_ART: Texture2D = preload("res://assets/ui/art/m6/card_equipped_check.svg")
## The creature a creature-set card draws (the whale, size 10: big flat areas, so the
## sets differ at a glance) and its bubble radius on the card.
const SET_CARD_SIZE: int = 10
const SET_CARD_RADIUS_PX: float = 66.0
const WATER_CARD_FILE: String = "water.svg"
const MID_CARD_FILE: String = "mid.svg"
const CLASSIC_POOL_ART: String = "res://assets/pool_bg/standard/"
const EFFECT_DOTS: int = 7

var skin_id: String = ""
var state: Skins.Action = Skins.Action.UNKNOWN
var is_selected: bool = false
var shows_new: bool = false
var is_locked: bool = false

var _content: Control = null
var _picture: Control = null
var _lock: PanelContainer = null
var _ring: TextureRect = null
var _check: TextureRect = null
var _name: Label = null
var _progress: Label = null
var _new_mark: Label = null
var _bottom: HBoxContainer = null
var _bottom_icon: TextureRect = null
var _bottom_label: Label = null
var _condition: Label = null
var _tween: Tween = null


func _init() -> void:
	custom_minimum_size = UiTokens.SKIN_CARD
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	focus_mode = Control.FOCUS_ALL
	# The press and the drag go on to the strip (a STOP button kept the strip from
	# ever seeing a swipe, SOU-218); a swipe drops the press (`_notification`).
	mouse_filter = Control.MOUSE_FILTER_PASS
	toggle_mode = false
	clip_text = true
	text = ""
	_set_styles(UiTokens.NAVY, false)
	_content = Control.new()
	_content.name = "Content"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_content)
	var box: float = float(UiTokens.SKIN_CARD_PICTURE)
	_picture = Control.new()
	_picture.name = "Picture"
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.position = Vector2((UiTokens.SKIN_CARD.x - box) * 0.5, 14.0)
	_picture.clip_contents = false
	_picture.size = Vector2.ONE * box
	_content.add_child(_picture)
	_name = Label.new()
	_name.name = "Name"
	_name.theme_type_variation = &"CaptionLabel"
	_name.add_theme_color_override("font_color", UiTokens.NAVY)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.position = Vector2(8.0, 160.0)
	_name.size = Vector2(UiTokens.SKIN_CARD.x - 16.0, 40.0)
	_content.add_child(_name)
	_bottom = HBoxContainer.new()
	_bottom.name = "Bottom"
	_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	_bottom.add_theme_constant_override("separation", 8)
	_bottom.position = Vector2(8.0, 202.0)
	_bottom.size = Vector2(UiTokens.SKIN_CARD.x - 16.0, 48.0)
	_content.add_child(_bottom)
	_bottom_icon = TextureRect.new()
	_bottom_icon.name = "Icon"
	_bottom_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_icon.custom_minimum_size = Vector2.ONE * float(UiTokens.SKIN_CARD_BADGE)
	_bottom_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bottom_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bottom_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bottom.add_child(_bottom_icon)
	_bottom_label = Label.new()
	_bottom_label.name = "State"
	_bottom_label.theme_type_variation = &"SectionLabel"
	_bottom_label.add_theme_font_size_override("font_size", UiTokens.SKIN_CARD_STATE_FONT)
	_bottom_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bottom_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.add_child(_bottom_label)
	# The locked card's condition: two short lines in the state's place.
	_condition = Label.new()
	_condition.name = "Condition"
	_condition.theme_type_variation = &"CaptionLabel"
	_condition.add_theme_font_size_override("font_size", UiTokens.SKIN_CARD_CONDITION_FONT)
	_condition.add_theme_color_override("font_color", UiTokens.NAVY)
	_condition.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_condition.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_condition.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_condition.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_condition.position = Vector2(8.0, 200.0)
	_condition.size = Vector2(UiTokens.SKIN_CARD.x - 16.0, 56.0)
	_content.add_child(_condition)
	_progress = _make_pill("Progress", UiTokens.SKY_LIGHT, UiTokens.NAVY)
	_progress.position = Vector2(12.0, 10.0)
	_content.add_child(_progress)
	_new_mark = _make_pill("NewMark", UiTokens.GOLD, UiTokens.NAVY)
	_new_mark.text = "New"
	_new_mark.position = Vector2(12.0, 10.0)
	_content.add_child(_new_mark)
	_lock = _make_lock_plate()
	_content.add_child(_lock)
	_ring = TextureRect.new()
	_ring.name = "EquippedRing"
	_ring.texture = RING_ART
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ring.stretch_mode = TextureRect.STRETCH_SCALE
	_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content.add_child(_ring)
	_check = TextureRect.new()
	_check.name = "EquippedCheck"
	_check.texture = CHECK_ART
	_check.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_check.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_check.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_check.position = Vector2(UiTokens.SKIN_CARD.x - 56.0, 10.0)
	_check.size = Vector2.ONE * 44.0
	_content.add_child(_check)
	_ring.visible = false
	_check.visible = false
	_lock.visible = false
	_progress.visible = false
	_new_mark.visible = false
	_condition.visible = false


## The strip started to scroll under the finger: the press is dropped, so the
## lift does not select this card (a swipe is not a tap) and the card does not
## stay drawn pressed. Briefly disabling a button is how Godot ends a press.
func _notification(what: int) -> void:
	if what == NOTIFICATION_SCROLL_BEGIN and not disabled:
		disabled = true
		disabled = false


func _make_pill(pill_name: String, fill: Color, ink: Color) -> Label:
	var pill: Label = Label.new()
	pill.name = pill_name
	pill.theme_type_variation = &"CaptionLabel"
	pill.add_theme_font_size_override("font_size", UiTokens.SKIN_NEW_MARK_FONT)
	pill.add_theme_color_override("font_color", ink)
	pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = UiTokens.NAVY
	style.set_border_width_all(UiTokens.BORDER_THIN)
	style.set_corner_radius_all(UiTokens.RADIUS_PILL)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 2.0
	style.content_margin_bottom = 2.0
	pill.add_theme_stylebox_override("normal", style)
	return pill


func _make_lock_plate() -> PanelContainer:
	var plate: PanelContainer = PanelContainer.new()
	plate.name = "LockPlate"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = UiTokens.SKY_LIGHT
	style.set_corner_radius_all(UiTokens.RADIUS_PILL)
	style.set_border_width_all(UiTokens.BORDER_THIN)
	style.border_color = UiTokens.NAVY
	plate.add_theme_stylebox_override("panel", style)
	var plate_size: float = float(UiTokens.BOOK_LOCK_PLATE)
	plate.position = Vector2(UiTokens.SKIN_CARD.x - plate_size - 18.0, 98.0)
	plate.size = Vector2.ONE * plate_size
	var icon: TextureRect = TextureRect.new()
	icon.name = "Lock"
	icon.texture = LOCK_ICON
	icon.custom_minimum_size = Vector2.ONE * float(UiTokens.BOOK_LOCK_ICON)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(icon)
	return plate


## Cream card with a navy border; the selected card gets a thicker gold border
## (the equipped one has the ring art on top, so both can show together).
func _set_styles(border: Color, selected: bool) -> void:
	add_theme_stylebox_override("normal", _style(UiTokens.CREAM, border, selected))
	add_theme_stylebox_override("hover", _style(UiTokens.CREAM, border, selected))
	add_theme_stylebox_override("pressed", _style(UiTokens.CREAM_SHADE, border, selected))
	add_theme_stylebox_override("disabled", _style(UiTokens.CREAM, border, selected))
	add_theme_stylebox_override("focus", _focus_style())


func _style(fill: Color, border: Color, selected: bool) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = UiTokens.GOLD_DARK if selected else border
	style.set_border_width_all(UiTokens.BORDER + 6 if selected else UiTokens.BORDER)
	style.set_corner_radius_all(UiTokens.RADIUS_M)
	style.shadow_color = UiTokens.SHADOW
	style.shadow_offset = Vector2(0.0, float(UiTokens.SHADOW_OFFSET_Y))
	style.shadow_size = 4
	return style


func _focus_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	style.border_color = UiTokens.GOLD
	style.set_border_width_all(UiTokens.BORDER + 4)
	style.set_corner_radius_all(UiTokens.RADIUS_M)
	return style


## Shows `id` as `skins` sees it now. `selected`: the card of the preview.
## `is_fresh`: an earned skin that was unlocked since the screen was last opened
## (its "New" mark stays until the card is selected once, 6.1).
func show_skin(skins: Skins, id: String, selected: bool, is_fresh: bool) -> void:
	skin_id = id
	state = skins.action_for(id)
	is_selected = selected
	var catalog: SkinCatalog = skins.catalog
	_name.text = catalog.name_of(id)
	_fit_name()
	is_locked = state == Skins.Action.LOCKED
	shows_new = is_fresh and skins.is_owned(id) and catalog.is_earned(id)
	_build_picture(skins, id)
	_lock.visible = is_locked
	_progress.visible = is_locked and catalog.earn_rule(id) != ""
	if _progress.visible:
		var done: Vector2i = skins.earn_progress(id)
		_progress.text = "%d / %d" % [done.x, done.y]
	_new_mark.visible = shows_new
	_ring.visible = state == Skins.Action.EQUIPPED
	_check.visible = state == Skins.Action.EQUIPPED
	_set_styles(UiTokens.NAVY, selected)
	_show_bottom(skins, id)
	var short: bool = state == Skins.Action.CANT_AFFORD
	modulate = Color(0.78, 0.78, 0.84, 1.0) if short else Color.WHITE


func _show_bottom(skins: Skins, id: String) -> void:
	_bottom.visible = true
	_condition.visible = false
	_bottom_icon.visible = false
	_bottom_label.text = ""
	_bottom_label.add_theme_color_override("font_color", UiTokens.NAVY)
	match state:
		Skins.Action.BUY:
			_set_bottom(COIN_ICON, UiFormat.score(skins.price(id)), UiTokens.NAVY)
		Skins.Action.CANT_AFFORD:
			_set_bottom(COIN_ICON, UiFormat.score(skins.price(id)), UiTokens.COIN_SHORT)
		Skins.Action.EQUIP:
			_set_bottom(null, "Owned", UiTokens.NAVY)
		Skins.Action.EQUIPPED:
			_set_bottom(null, "Equipped", UiTokens.NAVY)
		Skins.Action.LOCKED:
			_bottom.visible = false
			_condition.visible = true
			_condition.text = skins.catalog.unlock_text(id)


func _set_bottom(icon: Texture2D, label: String, colour: Color) -> void:
	_bottom_icon.texture = icon
	_bottom_icon.visible = icon != null
	_bottom_label.text = label
	_bottom_label.add_theme_color_override("font_color", colour)


# --- The small picture -------------------------------------------------------------

func _build_picture(skins: Skins, id: String) -> void:
	for child: Node in _picture.get_children():
		_picture.remove_child(child)
		child.queue_free()
	_picture.material = null
	match skins.catalog.category_of(id):
		SkinCatalog.CATEGORY_CREATURE_SET:
			_picture_set(skins, id)
		SkinCatalog.CATEGORY_POOL_THEME:
			_picture_pool(skins.catalog, id)
		SkinCatalog.CATEGORY_MERGE_EFFECT:
			_picture_effect(skins.catalog, id, is_locked)


func _picture_set(skins: Skins, id: String) -> void:
	var picture: BookPicture = BookPicture.new()
	picture.name = "SetPicture"
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture.add_child(picture)
	var textures: CreatureTextures = CreatureTextures.for_set(id, skins.catalog)
	picture.show_creature(SET_CARD_SIZE, Balance.load_default(), textures, SET_CARD_RADIUS_PX)


## A rounded crop of the theme's water and mid layers (the Classic pool's for the
## default): the colour and the plants tell the themes apart at a glance.
func _picture_pool(catalog: SkinCatalog, id: String) -> void:
	var holder: Panel = _rounded_holder(UiTokens.DEEP_OCEAN)
	_picture.add_child(holder)
	var folder: String = catalog.art_path(id)
	if folder.is_empty():
		folder = CLASSIC_POOL_ART
	if not folder.ends_with("/"):
		folder += "/"
	for file_name: String in [WATER_CARD_FILE, MID_CARD_FILE]:
		var texture: Texture2D = CreatureTextures._load(folder + file_name)
		if texture == null:
			continue
		var crop: AtlasTexture = AtlasTexture.new()
		crop.atlas = texture
		var wide: float = float(texture.get_width())
		var high: float = float(texture.get_height())
		var side: float = minf(wide, high)
		crop.region = Rect2(0.0, high - side, wide, side)
		var rect: TextureRect = TextureRect.new()
		rect.name = file_name.get_basename().capitalize()
		rect.texture = crop
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		holder.add_child(rect)


## The splash: a ring of the effect's particle (or the Classic bubble) in its tints.
## A locked earned effect is its silhouette (6.1): the same ring flat navy on a
## light plate.
func _picture_effect(catalog: SkinCatalog, id: String, silhouette: bool) -> void:
	var holder: Panel = _rounded_holder(UiTokens.SKY_LIGHT if silhouette else UiTokens.DEEP_OCEAN)
	_picture.add_child(holder)
	var tints: Array[Color] = []
	for hex: String in catalog.tints(id):
		if Color.html_is_valid(hex):
			tints.append(UiTokens.NAVY if silhouette else Color.html(hex))
	if tints.is_empty():
		tints.append(Effects.BUBBLE_COLOUR)
	var texture: Texture2D = _effect_texture(catalog, id)
	var box: float = float(UiTokens.SKIN_CARD_PICTURE)
	var centre: Vector2 = Vector2.ONE * box * 0.5
	for index: int in range(EFFECT_DOTS):
		var angle: float = TAU * float(index) / float(EFFECT_DOTS)
		var dot: Control = _effect_dot(texture, tints[index % tints.size()])
		dot.position = centre + Vector2.from_angle(angle) * box * 0.28 - dot.size * 0.5
		holder.add_child(dot)


func _effect_dot(texture: Texture2D, tint: Color) -> Control:
	var side: float = 40.0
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
	dot.add_theme_stylebox_override("panel", style)
	dot.size = Vector2.ONE * side
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return dot


## The first particle PNG of an effect's folder (file-name order), null for
## Classic or when the art is not in the build (a dot is drawn instead).
static func _effect_texture(catalog: SkinCatalog, id: String) -> Texture2D:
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


func _rounded_holder(fill: Color) -> Panel:
	var holder: Panel = Panel.new()
	holder.name = "Holder"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = UiTokens.NAVY
	style.set_border_width_all(UiTokens.BORDER_THIN)
	style.set_corner_radius_all(UiTokens.RADIUS_S)
	holder.add_theme_stylebox_override("panel", style)
	return holder


## The name stays on one line of the card: the font shrinks for a long one.
func _fit_name() -> void:
	var font: Font = _name.get_theme_font("font")
	var room: float = UiTokens.SKIN_CARD.x - 20.0
	var fitted: int = UiTokens.SKIN_CARD_NAME_FONT
	while fitted > UiTokens.SKIN_CARD_NAME_FONT_MIN and font.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > room:
		fitted -= 2
	_name.add_theme_font_size_override("font_size", fitted)


## A refused tap on the action button's card: it shakes 0.15 s.
func shake() -> void:
	_stop()
	var step: float = UiTokens.SHOP_SHAKE_S / 4.0
	_tween = create_tween()
	_tween.tween_property(_content, "position:x", UiTokens.SHOP_SHAKE_PX, step)
	_tween.tween_property(_content, "position:x", -UiTokens.SHOP_SHAKE_PX, step * 2.0)
	_tween.tween_property(_content, "position:x", 0.0, step)


func _stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	_content.position.x = 0.0


# --- Read-outs ---------------------------------------------------------------------

func name_text() -> String:
	return _name.text


## The state line as read: "Owned", "Equipped", "800", "" for a locked card.
func state_text() -> String:
	return _bottom_label.text if _bottom.visible else ""


func condition_text() -> String:
	return _condition.text if _condition.visible else ""


func progress_text() -> String:
	return _progress.text if _progress.visible else ""


func price_colour() -> Color:
	return _bottom_label.get_theme_color("font_color")


func coin_visible() -> bool:
	return _bottom.visible and _bottom_icon.visible and _bottom_icon.texture == COIN_ICON


func lock_visible() -> bool:
	return _lock.visible


func ring_visible() -> bool:
	return _ring.visible


func check_visible() -> bool:
	return _check.visible


func new_mark_visible() -> bool:
	return _new_mark.visible


func is_greyed() -> bool:
	return modulate != Color.WHITE


func is_silhouette() -> bool:
	return is_locked
