class_name DecorCard
extends Button
## One card of the aquarium's strip (phase2-design.md 4.3, m4-design.md 4.3): the
## `card_plate` nine-patch, the item's picture in a 176 x 148 box, its name on one
## line (on a tab of long names: up to two lines over a 176 x 118 box, SOU-273) and a
## state line (icon and text as one centred group). It is used for decor, backdrops and
## trophies. It shows what `Aquarium` says (`show_item`) and reports a
## tap as `pressed`; the screen does the buying, placing and shaking. 232 x 280 px.
##
## States (4.3): buyable (coin and price), can't afford (the grey hatched plate, the
## picture dimmed, the price in the "short" colour), in storage ("Place"), all copies
## owned ("Owned"), tank full (as buyable or in storage; the screen shakes the tank),
## backdrop active (the gold plate, "In use"), backdrop owned ("Owned"), locked
## trophy (the hatched plate, a navy silhouette, the lock and the tier name), trophy
## placed ("Placed"). The "n/max" count chip shows on decor that can be owned more
## than once, inside the picture box's lower right; the in-tank mark shows in the
## card's top right corner while a copy is placed.

const PLATE: Texture2D = preload("res://assets/ui/art/phase2/card_plate.png")
const PLATE_SELECTED: Texture2D = preload("res://assets/ui/art/phase2/card_plate_selected.png")
const PLATE_LOCKED: Texture2D = preload("res://assets/ui/art/phase2/card_plate_locked.png")
const CHIP: Texture2D = preload("res://assets/ui/art/phase2/book_chip.png")
const COIN_ICON: Texture2D = preload("res://assets/ui/icons/m2/coin_small.svg")
const OWNED_ICON: Texture2D = preload("res://assets/ui/art/phase2/state_owned.png")
const PLACE_ICON: Texture2D = preload("res://assets/ui/art/phase2/state_place.png")
const IN_TANK_ICON: Texture2D = preload("res://assets/ui/art/phase2/state_in_tank.png")
const LOCK_ICON: Texture2D = preload("res://assets/ui/art/phase2/state_lock.png")
## Brightness of the pressed plate.
const PRESSED_BRIGHTNESS: float = 0.92

var item_id: String = ""
var state: Aquarium.CardState = Aquarium.CardState.BUYABLE
## Lines the name may take on this card's tab (1, or 2 on a tab of long names; SOU-273).
var name_lines: int = 1

var _plate: Texture2D = PLATE
var _content: Control = null
var _picture: Panel = null
var _disc: Panel = null
var _art: TextureRect = null
var _name: Label = null
var _chip: PanelContainer = null
var _count: Label = null
var _in_tank: TextureRect = null
var _line: HBoxContainer = null
var _line_icon: TextureRect = null
var _line_label: Label = null
var _tween: Tween = null


func _init() -> void:
	custom_minimum_size = AquariumTokens.CARD
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	focus_mode = Control.FOCUS_ALL
	# The press and the drag go on to the strip (a STOP button kept the strip from
	# ever seeing a swipe, SOU-219); `DragScroll` drops the press when a swipe starts.
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_text = true
	text = ""
	_set_plate(PLATE)
	add_theme_stylebox_override("focus", _focus_style())
	_content = Control.new()
	_content.name = "Content"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_content)
	var box: Rect2 = AquariumTokens.CARD_PICTURE
	_disc = Panel.new()
	_disc.name = "WaterDisc"
	_disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var disc_style: StyleBoxFlat = StyleBoxFlat.new()
	disc_style.bg_color = UiTokens.AQUA_WATER_DISC
	disc_style.set_corner_radius_all(UiTokens.RADIUS_PILL)
	disc_style.anti_aliasing = true
	_disc.add_theme_stylebox_override("panel", disc_style)
	var disc_side: float = minf(box.size.x, box.size.y)
	_disc.size = Vector2.ONE * disc_side
	_disc.position = box.position + (box.size - _disc.size) * 0.5
	_disc.visible = false
	_content.add_child(_disc)
	# The picture box: a rounded mask (radius 12) so a backdrop's cover-fit stays inside.
	_picture = Panel.new()
	_picture.name = "Picture"
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	var mask: StyleBoxFlat = StyleBoxFlat.new()
	mask.bg_color = Color.WHITE
	mask.set_corner_radius_all(AquariumTokens.BACKDROP_PICTURE_RADIUS)
	mask.anti_aliasing = true
	_picture.add_theme_stylebox_override("panel", mask)
	_picture.position = box.position
	_picture.size = box.size
	_content.add_child(_picture)
	_art = TextureRect.new()
	_art.name = "Art"
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.size = box.size
	_picture.add_child(_art)
	var cream: Rect2 = AquariumTokens.CARD_CREAM
	_name = Label.new()
	_name.name = "Name"
	_name.theme_type_variation = &"CaptionLabel"
	_name.add_theme_color_override("font_color", UiTokens.NAVY)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.clip_text = true
	_name.position = Vector2(cream.position.x, AquariumTokens.CARD_NAME_Y)
	_name.size = Vector2(cream.size.x, AquariumTokens.CARD_NAME_HEIGHT)
	_content.add_child(_name)
	_line = HBoxContainer.new()
	_line.name = "StateLine"
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.alignment = BoxContainer.ALIGNMENT_CENTER
	_line.add_theme_constant_override("separation", AquariumTokens.CARD_STATE_GAP)
	_content.add_child(_line)
	_line_icon = TextureRect.new()
	_line_icon.name = "Icon"
	_line_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line_icon.custom_minimum_size = Vector2.ONE * AquariumTokens.CARD_STATE_ICON
	_line_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_line_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_line_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_line.add_child(_line_icon)
	_line_label = Label.new()
	_line_label.name = "Price"
	_line_label.theme_type_variation = &"SectionLabel"
	_line_label.add_theme_color_override("font_color", UiTokens.NAVY)
	_line_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_line_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_line_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.add_child(_line_label)
	_chip = PanelContainer.new()
	_chip.name = "CountChip"
	_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chip_style: StyleBoxTexture = StyleBoxTexture.new()
	chip_style.texture = CHIP
	chip_style.texture_margin_left = AquariumTokens.CHIP_MARGINS.x
	chip_style.texture_margin_top = AquariumTokens.CHIP_MARGINS.y
	chip_style.texture_margin_right = AquariumTokens.CHIP_MARGINS.z
	chip_style.texture_margin_bottom = AquariumTokens.CHIP_MARGINS.w
	chip_style.content_margin_left = 0.0
	chip_style.content_margin_right = 0.0
	chip_style.content_margin_top = 0.0
	chip_style.content_margin_bottom = 0.0
	# The chip file is white; the count chip is tinted cream (art README).
	chip_style.modulate_color = UiTokens.CREAM
	_chip.add_theme_stylebox_override("panel", chip_style)
	_chip.size = AquariumTokens.CHIP_SIZE
	_chip.custom_minimum_size = AquariumTokens.CHIP_SIZE
	_chip.position = box.end - AquariumTokens.CHIP_SIZE
	_content.add_child(_chip)
	_count = Label.new()
	_count.name = "Count"
	_count.theme_type_variation = &"CaptionLabel"
	_count.add_theme_color_override("font_color", UiTokens.NAVY)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chip.add_child(_count)
	_in_tank = TextureRect.new()
	_in_tank.name = "InTankMark"
	_in_tank.texture = IN_TANK_ICON
	_in_tank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_in_tank.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_in_tank.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_in_tank.size = Vector2.ONE * AquariumTokens.IN_TANK
	_in_tank.position = Vector2(AquariumTokens.CARD.x - AquariumTokens.IN_TANK_INSET - AquariumTokens.IN_TANK, AquariumTokens.IN_TANK_INSET)
	_content.add_child(_in_tank)
	_in_tank.visible = false
	_chip.visible = false


## The plate of the state (4.3): every style of the button draws it; the pressed one
## a little darker.
func _set_plate(texture: Texture2D) -> void:
	_plate = texture
	for style_name: String in ["normal", "hover", "disabled"]:
		add_theme_stylebox_override(style_name, _plate_style(texture, 1.0))
	for style_name: String in ["pressed", "hover_pressed"]:
		add_theme_stylebox_override(style_name, _plate_style(texture, PRESSED_BRIGHTNESS))


func _plate_style(texture: Texture2D, brightness: float) -> StyleBoxTexture:
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = texture
	style.texture_margin_left = AquariumTokens.CARD_MARGINS.x
	style.texture_margin_top = AquariumTokens.CARD_MARGINS.y
	style.texture_margin_right = AquariumTokens.CARD_MARGINS.z
	style.texture_margin_bottom = AquariumTokens.CARD_MARGINS.w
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


## Shows `id` as `aquarium` sees it now.
func show_item(aquarium: Aquarium, id: String) -> void:
	item_id = id
	state = aquarium.card_state(id)
	_name.text = aquarium.item_name(id)
	var texture: Texture2D = aquarium.texture(id)
	var locked: bool = state == Aquarium.CardState.LOCKED_TROPHY
	_art.material = _silhouette() if locked else null
	_disc.visible = aquarium.item_kind(id) == Aquarium.KIND_WATER
	if aquarium.is_backdrop(id):
		# A backdrop is a tall picture whose top is plain water: the box shows its bottom
		# (the sand, plants and rocks, Board on SOU-231), full width, clipped to its 12 px
		# corners.
		_art.texture = backdrop_crop(texture)
		_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	else:
		_art.texture = DecorArt.cropped(texture)
		_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var dim: float = AquariumTokens.CANT_AFFORD_PICTURE if state == Aquarium.CardState.CANT_AFFORD else 1.0
	_art.modulate = Color(dim, dim, dim, 1.0)
	_in_tank.visible = aquarium.placed_count(id) > 0 and not aquarium.is_backdrop(id)
	var decor: bool = aquarium.is_decor(id)
	_chip.visible = decor and aquarium.max_owned(id) > 1
	_count.text = "%d/%d" % [aquarium.owned(id), aquarium.max_owned(id)]
	_fit_count()
	match state:
		Aquarium.CardState.BACKDROP_ACTIVE:
			_set_plate(PLATE_SELECTED)
		Aquarium.CardState.CANT_AFFORD, Aquarium.CardState.LOCKED_TROPHY:
			_set_plate(PLATE_LOCKED)
		_:
			_set_plate(PLATE)
	_show_line(aquarium, id)
	_fit_name(aquarium)


## The lower part of a backdrop picture with the picture box's aspect: the whole width,
## anchored to the bottom (where the sand, plants and rocks are). Null stays null.
static func backdrop_crop(texture: Texture2D) -> Texture2D:
	if texture == null:
		return null
	var box: Vector2 = AquariumTokens.CARD_PICTURE.size
	var full: Vector2 = texture.get_size()
	var height: float = minf(full.y, full.x * box.y / box.x)
	var crop: AtlasTexture = AtlasTexture.new()
	crop.atlas = texture
	crop.region = Rect2(0.0, full.y - height, full.x, height)
	return crop


## The picture drawn in the card's box (tests).
func picture_texture() -> Texture2D:
	return _art.texture


func _show_line(aquarium: Aquarium, id: String) -> void:
	var navy: Color = UiTokens.NAVY
	match state:
		Aquarium.CardState.BUYABLE:
			_set_line(COIN_ICON, str(aquarium.price(id)), navy, AquariumTokens.CARD_PRICE_FONT)
		Aquarium.CardState.CANT_AFFORD:
			_set_line(COIN_ICON, str(aquarium.price(id)), UiTokens.COIN_SHORT, AquariumTokens.CARD_PRICE_FONT)
		Aquarium.CardState.IN_STORAGE, Aquarium.CardState.TROPHY_STORAGE:
			_set_line(PLACE_ICON, "Place", navy, AquariumTokens.CARD_STATE_FONT)
		Aquarium.CardState.TANK_FULL:
			# The state of the copy: a storage copy offers "Place", a buyable one its price.
			if aquarium.in_storage(id) > 0:
				_set_line(PLACE_ICON, "Place", navy, AquariumTokens.CARD_STATE_FONT)
			else:
				_set_line(COIN_ICON, str(aquarium.price(id)), navy, AquariumTokens.CARD_PRICE_FONT)
		Aquarium.CardState.ALL_OWNED, Aquarium.CardState.BACKDROP_OWNED:
			_set_line(OWNED_ICON, "Owned", navy, AquariumTokens.CARD_STATE_FONT)
		Aquarium.CardState.BACKDROP_ACTIVE:
			_set_line(IN_TANK_ICON, "In use", navy, AquariumTokens.CARD_STATE_FONT)
		Aquarium.CardState.LOCKED_TROPHY:
			_name.text = "Tier %d" % aquarium.trophy_tier(id)
			_set_line(LOCK_ICON, aquarium.tier_name(id), navy, AquariumTokens.CARD_STATE_FONT)
		Aquarium.CardState.TROPHY_PLACED:
			_set_line(IN_TANK_ICON, "Placed", navy, AquariumTokens.CARD_STATE_FONT)
		_:
			_set_line(null, "", navy, AquariumTokens.CARD_STATE_FONT)


## The state line: the icon and the text as one group, centred in the cream area with
## at least 14 px to its edges (Board); the text shrinks in steps of 2 until it fits.
## The group is placed again after the font size changed.
func _set_line(icon: Texture2D, label: String, colour: Color, font_size: int) -> void:
	_line_icon.texture = icon
	_line_icon.visible = icon != null
	_line_label.text = label
	_line_label.visible = not label.is_empty()
	_line_label.add_theme_color_override("font_color", colour)
	var cream: Rect2 = AquariumTokens.CARD_CREAM
	var room: float = cream.size.x - 2.0 * AquariumTokens.CARD_STATE_PAD
	var font: Font = _line_label.get_theme_font("font")
	var icon_room: float = (AquariumTokens.CARD_STATE_ICON + float(AquariumTokens.CARD_STATE_GAP)) if icon != null else 0.0
	var fitted: int = font_size
	while fitted > AquariumTokens.CARD_STATE_FONT_MIN and icon_room + font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > room:
		fitted -= 2
	_line_label.add_theme_font_size_override("font_size", fitted)
	_place_line()


func _place_line() -> void:
	_line.reset_size()
	var group: Vector2 = _line.get_combined_minimum_size()
	_line.size = group
	var cream: Rect2 = AquariumTokens.CARD_CREAM
	_line.position = Vector2(cream.position.x + (cream.size.x - group.x) * 0.5,
			AquariumTokens.CARD_STATE_Y + (AquariumTokens.CARD_STATE_HEIGHT - group.y) * 0.5)


## The locked trophy is the picture as a flat navy shape (style sheet 22.4: the
## §20.6 shader), so the player sees what the tier earns.
func _silhouette() -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	var shader: Shader = Shader.new()
	shader.code = BookPicture.SILHOUETTE_CODE
	material.shader = shader
	material.set_shader_parameter("tint", UiTokens.NAVY)
	return material


## The name keeps 10 px to each side of the cream area, drawn the same way on every card
## of the item's tab (SOU-273, AquariumTokens.CARD_NAME_ONE_LINE_MIN): one line at the
## tab's size, or up to two lines over a shorter picture box.
func _fit_name(aquarium: Aquarium) -> void:
	var group: String = aquarium.item_group(item_id)
	var names: Array[String] = []
	for id: String in aquarium.item_ids():
		if aquarium.item_group(id) == group:
			names.append(aquarium.item_name(id))
	var style: Vector2i = name_style(names, _name.get_theme_font("font"))
	name_lines = style.y
	_name.add_theme_font_size_override("font_size", style.x)
	var cream: Rect2 = AquariumTokens.CARD_CREAM
	var room: float = AquariumTokens.CARD_NAME_ROOM
	var side: float = cream.position.x + (cream.size.x - room) * 0.5
	if name_lines == 1:
		_name.autowrap_mode = TextServer.AUTOWRAP_OFF
		_name.remove_theme_constant_override("line_spacing")
		_name.position = Vector2(side, AquariumTokens.CARD_NAME_Y)
		_name.size = Vector2(room, AquariumTokens.CARD_NAME_HEIGHT)
		_apply_picture_box(AquariumTokens.CARD_PICTURE)
	else:
		_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_name.add_theme_constant_override("line_spacing", AquariumTokens.CARD_NAME_TWO_LINE_SPACING)
		_name.position = Vector2(side, AquariumTokens.CARD_NAME_TWO_LINE_Y)
		_name.size = Vector2(room, AquariumTokens.CARD_NAME_TWO_LINE_HEIGHT)
		_apply_picture_box(AquariumTokens.CARD_PICTURE_SHORT)


## How a tab with these `names` draws them: (font size, lines). The largest size from
## CARD_NAME_FONT down to CARD_NAME_ONE_LINE_MIN at which every name fits one line in
## CARD_NAME_ROOM; else the largest from CARD_NAME_TWO_LINE_FONT down to CARD_NAME_FONT_MIN
## at which every name wraps (at spaces) into two lines that fit.
static func name_style(names: Array[String], font: Font) -> Vector2i:
	var room: float = AquariumTokens.CARD_NAME_ROOM
	for size: int in range(AquariumTokens.CARD_NAME_FONT, AquariumTokens.CARD_NAME_ONE_LINE_MIN - 1, -2):
		var fits: bool = true
		for words: String in names:
			fits = fits and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x <= room
		if fits:
			return Vector2i(size, 1)
	for size: int in range(AquariumTokens.CARD_NAME_TWO_LINE_FONT, AquariumTokens.CARD_NAME_FONT_MIN - 1, -2):
		var fits: bool = true
		for words: String in names:
			fits = fits and _wrapped_lines(words, font, size, room) <= 2
		if fits:
			return Vector2i(size, 2)
	return Vector2i(AquariumTokens.CARD_NAME_FONT_MIN, 2)


## Lines `text` takes when wrapped at spaces into `room` (a word wider than the room
## counts as too many).
static func _wrapped_lines(text: String, font: Font, size: int, room: float) -> int:
	var lines: int = 0
	var current: String = ""
	for word: String in text.split(" ", false):
		if font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x > room:
			return 99
		if current.is_empty():
			current = word
		elif font.get_string_size(current + " " + word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x <= room:
			current += " " + word
		else:
			lines += 1
			current = word
	return lines + (1 if not current.is_empty() else 0)


## The picture box (and the water disc, the art and the count chip that follow it).
func _apply_picture_box(box: Rect2) -> void:
	var disc_side: float = minf(box.size.x, box.size.y)
	_disc.size = Vector2.ONE * disc_side
	_disc.position = box.position + (box.size - _disc.size) * 0.5
	_picture.position = box.position
	_picture.size = box.size
	_art.size = box.size
	_chip.position = box.end - AquariumTokens.CHIP_SIZE


## The count stays inside its 72 x 36 chip.
func _fit_count() -> void:
	var font: Font = _count.get_theme_font("font")
	var room: float = AquariumTokens.CHIP_SIZE.x - 12.0
	var fitted: int = AquariumTokens.CHIP_FONT
	while fitted > AquariumTokens.CHIP_FONT_MIN and font.get_string_size(_count.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > room:
		fitted -= 2
	_count.add_theme_font_size_override("font_size", fitted)
	_chip.size = AquariumTokens.CHIP_SIZE
	_chip.position = AquariumTokens.CARD_PICTURE.end - AquariumTokens.CHIP_SIZE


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


## The state line's text as read: "30", "Place", "In use", ... ("" when only an icon shows).
func bottom_text() -> String:
	return _line_label.text if _line_label.visible else ""


func price_colour() -> Color:
	return _line_label.get_theme_color("font_color")


func count_text() -> String:
	return _count.text if _chip.visible else ""


## The state line shows `state_owned` (all copies owned, a backdrop owned).
func check_visible() -> bool:
	return line_icon() == OWNED_ICON


func coin_visible() -> bool:
	return line_icon() == COIN_ICON


## The state line shows `state_place` ("Place").
func place_badge_visible() -> bool:
	return line_icon() == PLACE_ICON


## The in-tank mark (`state_in_tank`, the card's corner) shows: a copy is placed.
func dot_visible() -> bool:
	return _in_tank.visible


## The state line shows `state_lock` (a locked trophy).
func lock_visible() -> bool:
	return line_icon() == LOCK_ICON


## The icon of the state line now, null when none shows.
func line_icon() -> Texture2D:
	return _line_icon.texture if _line_icon.visible else null


## The plate drawn now (`card_plate`, `_selected` or `_locked`).
func plate() -> Texture2D:
	return _plate


func is_greyed() -> bool:
	return _plate == PLATE_LOCKED


func has_gold_ring() -> bool:
	return _plate == PLATE_SELECTED


func silhouette_shown() -> bool:
	return _art.material != null


func picture_modulate() -> Color:
	return _art.modulate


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


func count_chip() -> Control:
	return _chip


func in_tank_mark() -> TextureRect:
	return _in_tank
