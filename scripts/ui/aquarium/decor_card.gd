class_name DecorCard
extends Button
## One card of the aquarium's strip (m4-design.md 4.1, 4.3): the item's picture,
## its name on one line, and the price or a state. It is used for decor, backdrops
## and trophies. It shows what `Aquarium` says (`show_item`) and reports a tap as
## `pressed`; the screen does the buying, placing and shaking. 232 x 280 px.
##
## States (4.3): buyable (coin and price), can't afford (greyed, price in the
## "short" colour), in storage (the "place" badge), all copies owned (a check),
## tank full (as buyable or in storage; the screen shakes the tank), backdrop
## active (gold ring), locked trophy (navy silhouette, lock, tier name), owned
## trophy. A small "n/max" count shows on decor that can be owned more than once
## and the cyan "in tank" dot while a copy is placed.

const COIN_ICON: Texture2D = preload("res://assets/ui/icons/m2/coin_small.svg")
const CHECK_ICON: Texture2D = preload("res://assets/ui/icons/powerups/check.svg")
const LOCK_ICON: Texture2D = preload("res://assets/ui/icons/m2/lock.svg")
const PLACE_BADGE: Texture2D = preload("res://assets/ui/art/m4/place_badge.png")
const IN_TANK_DOT: Texture2D = preload("res://assets/ui/art/m4/in_tank_dot.png")

var item_id: String = ""
var state: Aquarium.CardState = Aquarium.CardState.BUYABLE

var _content: Control = null
var _disc: Panel = null
var _art: TextureRect = null
var _name: Label = null
var _count: Label = null
var _dot: TextureRect = null
var _lock: PanelContainer = null
var _bottom: HBoxContainer = null
var _bottom_icon: TextureRect = null
var _bottom_label: Label = null
var _tween: Tween = null


func _init() -> void:
	custom_minimum_size = UiTokens.AQUA_CARD
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	focus_mode = Control.FOCUS_ALL
	# The press and the drag go on to the strip (a STOP button kept the strip from
	# ever seeing a swipe, SOU-219); `DragScroll` drops the press when a swipe starts.
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_text = true
	text = ""
	_set_styles(UiTokens.NAVY)
	_content = Control.new()
	_content.name = "Content"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_content)
	var box: float = float(UiTokens.AQUA_CARD_PICTURE)
	var box_left: float = (UiTokens.AQUA_CARD.x - box) * 0.5
	_disc = Panel.new()
	_disc.name = "WaterDisc"
	_disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var disc_style: StyleBoxFlat = StyleBoxFlat.new()
	disc_style.bg_color = UiTokens.AQUA_WATER_DISC
	disc_style.set_corner_radius_all(UiTokens.RADIUS_PILL)
	_disc.add_theme_stylebox_override("panel", disc_style)
	_disc.position = Vector2(box_left, 12.0)
	_disc.size = Vector2.ONE * box
	_content.add_child(_disc)
	_art = TextureRect.new()
	_art.name = "Art"
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.position = Vector2(box_left + 12.0, 24.0)
	_art.size = Vector2.ONE * (box - 24.0)
	_content.add_child(_art)
	_name = Label.new()
	_name.name = "Name"
	_name.theme_type_variation = &"CaptionLabel"
	_name.add_theme_color_override("font_color", UiTokens.NAVY)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.position = Vector2(8.0, 184.0)
	_name.size = Vector2(UiTokens.AQUA_CARD.x - 16.0, 40.0)
	_content.add_child(_name)
	_bottom = HBoxContainer.new()
	_bottom.name = "Bottom"
	_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	_bottom.add_theme_constant_override("separation", 8)
	_bottom.position = Vector2(8.0, 226.0)
	_bottom.size = Vector2(UiTokens.AQUA_CARD.x - 16.0, 48.0)
	_content.add_child(_bottom)
	_bottom_icon = TextureRect.new()
	_bottom_icon.name = "Icon"
	_bottom_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_icon.custom_minimum_size = Vector2.ONE * float(UiTokens.AQUA_CARD_BADGE)
	_bottom_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bottom_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bottom_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bottom.add_child(_bottom_icon)
	_bottom_label = Label.new()
	_bottom_label.name = "Price"
	_bottom_label.theme_type_variation = &"SectionLabel"
	_bottom_label.add_theme_font_size_override("font_size", UiTokens.AQUA_CARD_PRICE_FONT)
	_bottom_label.add_theme_color_override("font_color", UiTokens.NAVY)
	_bottom_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bottom_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.add_child(_bottom_label)
	_count = Label.new()
	_count.name = "Count"
	_count.theme_type_variation = &"CaptionLabel"
	_count.add_theme_font_size_override("font_size", UiTokens.AQUA_CARD_COUNT_FONT)
	_count.add_theme_color_override("font_color", UiTokens.NAVY)
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count.position = Vector2(14.0, 8.0)
	_count.size = Vector2(80.0, 36.0)
	_content.add_child(_count)
	_dot = TextureRect.new()
	_dot.name = "InTankDot"
	_dot.texture = IN_TANK_DOT
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dot.position = Vector2(UiTokens.AQUA_CARD.x - 52.0, 10.0)
	_dot.size = Vector2.ONE * 40.0
	_content.add_child(_dot)
	_lock = _make_lock_plate()
	_content.add_child(_lock)
	_dot.visible = false
	_lock.visible = false
	_disc.visible = false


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
	plate.position = Vector2(UiTokens.AQUA_CARD.x - plate_size - 20.0, 130.0)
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


## Cream card with a navy border; the active backdrop gets the gold ring.
func _set_styles(border: Color) -> void:
	add_theme_stylebox_override("normal", _style(UiTokens.CREAM, border))
	add_theme_stylebox_override("hover", _style(UiTokens.CREAM, border))
	add_theme_stylebox_override("pressed", _style(UiTokens.CREAM_SHADE, border))
	add_theme_stylebox_override("disabled", _style(UiTokens.CREAM, border))
	add_theme_stylebox_override("focus", _focus_style())


func _style(fill: Color, border: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(UiTokens.BORDER if border == UiTokens.NAVY else UiTokens.BORDER + 4)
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


## Shows `id` as `aquarium` sees it now.
func show_item(aquarium: Aquarium, id: String) -> void:
	item_id = id
	state = aquarium.card_state(id)
	_name.text = aquarium.item_name(id)
	_fit_name()
	var texture: Texture2D = aquarium.texture(id)
	_art.texture = DecorArt.cropped(texture)
	var locked: bool = state == Aquarium.CardState.LOCKED_TROPHY
	_art.material = _silhouette() if locked else null
	_disc.visible = aquarium.item_kind(id) == Aquarium.KIND_WATER
	_art.position = Vector2((UiTokens.AQUA_CARD.x - float(UiTokens.AQUA_CARD_PICTURE)) * 0.5 + 12.0, 24.0)
	_art.size = Vector2.ONE * (float(UiTokens.AQUA_CARD_PICTURE) - 24.0)
	if aquarium.is_backdrop(id):
		# A backdrop is a wide picture: it fills the box.
		_art.texture = texture
		_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_art.size = Vector2(float(UiTokens.AQUA_CARD_PICTURE) - 24.0, float(UiTokens.AQUA_CARD_PICTURE) - 24.0)
		_art.clip_contents = true
	else:
		_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_lock.visible = locked
	_dot.visible = aquarium.placed_count(id) > 0 and not aquarium.is_backdrop(id)
	var decor: bool = aquarium.is_decor(id)
	_count.visible = decor and aquarium.max_owned(id) > 1
	_count.text = "%d/%d" % [aquarium.owned(id), aquarium.max_owned(id)]
	_set_styles(UiTokens.GOLD if state == Aquarium.CardState.BACKDROP_ACTIVE else UiTokens.NAVY)
	_show_bottom(aquarium, id)
	modulate = Color(0.78, 0.78, 0.84, 1.0) if state == Aquarium.CardState.CANT_AFFORD else Color.WHITE


func _show_bottom(aquarium: Aquarium, id: String) -> void:
	var price_colour: Color = UiTokens.NAVY
	_bottom_icon.visible = true
	_bottom_label.add_theme_font_size_override("font_size", UiTokens.AQUA_CARD_PRICE_FONT)
	match state:
		Aquarium.CardState.BUYABLE:
			_set_bottom(COIN_ICON, str(aquarium.price(id)), price_colour)
		Aquarium.CardState.CANT_AFFORD:
			_set_bottom(COIN_ICON, str(aquarium.price(id)), UiTokens.COIN_SHORT)
		Aquarium.CardState.IN_STORAGE, Aquarium.CardState.TROPHY_STORAGE:
			_set_bottom(PLACE_BADGE, "Place", price_colour)
		Aquarium.CardState.TANK_FULL:
			# The state of the copy: a storage copy shows the badge, a buyable one its price.
			if aquarium.in_storage(id) > 0:
				_set_bottom(PLACE_BADGE, "Place", price_colour)
			else:
				_set_bottom(COIN_ICON, str(aquarium.price(id)), price_colour)
		Aquarium.CardState.ALL_OWNED:
			_set_bottom(CHECK_ICON, "", price_colour)
		Aquarium.CardState.BACKDROP_ACTIVE:
			_set_bottom(CHECK_ICON, "In use", price_colour)
		Aquarium.CardState.BACKDROP_OWNED:
			_set_bottom(null, "Owned", price_colour)
		Aquarium.CardState.LOCKED_TROPHY:
			_name.text = "Tier %d" % aquarium.trophy_tier(id)
			_set_bottom(null, aquarium.tier_name(id), price_colour)
			_bottom_label.add_theme_font_size_override("font_size", UiTokens.AQUA_CARD_NAME_FONT)
		Aquarium.CardState.TROPHY_PLACED:
			_set_bottom(CHECK_ICON, "Placed", price_colour)
		_:
			_set_bottom(null, "", price_colour)


func _set_bottom(icon: Texture2D, label: String, colour: Color) -> void:
	_bottom_icon.texture = icon
	_bottom_icon.visible = icon != null
	_bottom_label.text = label
	_bottom_label.visible = not label.is_empty()
	_bottom_label.add_theme_color_override("font_color", colour)


## The locked trophy is the picture as a flat navy shape (style sheet 22.4: the
## §20.6 shader), so the player sees what the tier earns.
func _silhouette() -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	var shader: Shader = Shader.new()
	shader.code = BookPicture.SILHOUETTE_CODE
	material.shader = shader
	material.set_shader_parameter("tint", UiTokens.NAVY)
	return material


## The name stays on one line of the card: the font shrinks for a long one.
func _fit_name() -> void:
	var font: Font = _name.get_theme_font("font")
	var room: float = UiTokens.AQUA_CARD.x - 20.0
	var fitted: int = UiTokens.AQUA_CARD_NAME_FONT
	while fitted > UiTokens.AQUA_CARD_NAME_FONT_MIN and font.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > room:
		fitted -= 2
	_name.add_theme_font_size_override("font_size", fitted)


## A refused tap: the card shakes 0.15 s (4.3).
func shake() -> void:
	_stop()
	var step: float = UiTokens.SHOP_SHAKE_S / 4.0
	_tween = create_tween()
	_tween.tween_property(_content, "position:x", UiTokens.SHOP_SHAKE_PX, step)
	_tween.tween_property(_content, "position:x", -UiTokens.SHOP_SHAKE_PX, step * 2.0)
	_tween.tween_property(_content, "position:x", 0.0, step)


func is_shaking() -> bool:
	return _tween != null and _tween.is_valid()


func _stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	_content.position.x = 0.0


# --- Read-outs ---------------------------------------------------------------------

func name_text() -> String:
	return _name.text


## The price line as read: "30", "Place", "In use", ... ("" when only an icon shows).
func bottom_text() -> String:
	return _bottom_label.text if _bottom_label.visible else ""


func price_colour() -> Color:
	return _bottom_label.get_theme_color("font_color")


func count_text() -> String:
	return _count.text if _count.visible else ""


func check_visible() -> bool:
	return _bottom_icon.visible and _bottom_icon.texture == CHECK_ICON


func coin_visible() -> bool:
	return _bottom_icon.visible and _bottom_icon.texture == COIN_ICON


func place_badge_visible() -> bool:
	return _bottom_icon.visible and _bottom_icon.texture == PLACE_BADGE


func dot_visible() -> bool:
	return _dot.visible


func lock_visible() -> bool:
	return _lock.visible


func is_greyed() -> bool:
	return modulate != Color.WHITE


func has_gold_ring() -> bool:
	var normal: StyleBoxFlat = get_theme_stylebox("normal") as StyleBoxFlat
	return normal != null and normal.border_color == UiTokens.GOLD


func silhouette_shown() -> bool:
	return _art.material != null
