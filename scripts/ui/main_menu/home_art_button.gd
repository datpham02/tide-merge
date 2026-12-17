class_name HomeArtButton
extends Button
## A Home button drawn from the art Task's nine-patch plates (home-design.md 6.3, 6.4;
## art_src/home/README.md): the normal and pressed plates stretch with the README's
## margins, the pressed plate is darkened and its content sinks with the art's body.
## The 0.95 press scale comes from `UiMotion.wire_buttons` like every button.

@export var normal_art: Texture2D
@export var pressed_art: Texture2D
## Nine-patch margins of the art: left, top, right, bottom.
@export var art_margins: Vector4 = Vector4.ZERO
## Content margins of the label and icon: left, top, right, bottom.
@export var content_margins: Vector4 = Vector4.ZERO
## Brightness of the pressed plate (0.88 for Play, 0.9 for the others).
@export var pressed_brightness: float = UiTokens.HOME_PRESSED
## How far the art's body (and the content) sits lower when pressed.
@export var sink_px: int = UiTokens.HOME_SINK
## The gold 6 px focus ring of 6.4 (a StyleBoxFlat has one border, so the 3 px navy
## outer line is not drawn); Play keeps the theme's ring.
@export var gold_focus: bool = true
## Draw the icon and the word as one group centred in the content area (Play, 6.3 and
## the mock). A Button puts its icon at the content's left edge and centres only the
## word, so the group is two child nodes and the button's own icon and text are not drawn
## (`text` keeps the word for focus, tests and screen readers).
@export var centred_group: bool = false

## Children that sink with the pressed plate (the tile's icon and label, Levels' pill).
var _sinking: Array[Control] = []
var _sunk: bool = false
var _group: HBoxContainer = null


func _ready() -> void:
	var normal: StyleBoxTexture = _plate(normal_art, 0.0, 1.0)
	var pressed: StyleBoxTexture = _plate(pressed_art if pressed_art != null else normal_art, float(sink_px), pressed_brightness)
	for state: String in ["normal", "hover", "disabled"]:
		add_theme_stylebox_override(state, normal)
	for state: String in ["pressed", "hover_pressed"]:
		add_theme_stylebox_override(state, pressed)
	if gold_focus:
		add_theme_stylebox_override("focus", _gold_ring())
	button_down.connect(_set_sunk.bind(true))
	button_up.connect(_set_sunk.bind(false))
	if centred_group:
		_build_group()


## The centred icon and word (only with `centred_group`): an HBoxContainer of a
## TextureRect "Icon" and a Label "Word".
func group() -> HBoxContainer:
	return _group


## The button keeps its `text`; it is drawn by a child instead.
func hide_own_text() -> void:
	for colour: String in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color", "font_outline_color"]:
		add_theme_color_override(colour, Color(0.0, 0.0, 0.0, 0.0))


func _build_group() -> void:
	var side: float = float(get_theme_constant("icon_max_width"))
	var art: TextureRect = TextureRect.new()
	art.name = "Icon"
	art.texture = icon
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = Vector2(side, side)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var word: Label = Label.new()
	word.name = "Word"
	word.text = text
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	word.add_theme_font_override("font", get_theme_font("font"))
	word.add_theme_font_size_override("font_size", get_theme_font_size("font_size"))
	word.add_theme_color_override("font_color", get_theme_color("font_color"))
	word.add_theme_color_override("font_outline_color", get_theme_color("font_outline_color"))
	word.add_theme_constant_override("outline_size", get_theme_constant("outline_size"))
	_group = HBoxContainer.new()
	_group.name = "Group"
	_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_group.add_theme_constant_override("separation", get_theme_constant("h_separation"))
	_group.add_child(art)
	_group.add_child(word)
	add_child(_group)
	move_child(_group, 0)
	sink_with_plate(_group)
	icon = null
	hide_own_text()
	resized.connect(_place_group)
	_place_group()


## The group at its own size, centred in the content area (lower by the sink while held).
func _place_group() -> void:
	var area: Vector2 = size - Vector2(content_margins.x + content_margins.z, content_margins.y + content_margins.w)
	var group_size: Vector2 = _group.get_combined_minimum_size()
	_group.size = group_size
	var shift: float = float(sink_px) if _sunk else 0.0
	_group.position = Vector2(content_margins.x, content_margins.y + shift) + (area - group_size) * 0.5


## `control` moves down with the art's body while the button is held.
func sink_with_plate(control: Control) -> void:
	_sinking.append(control)


func _set_sunk(on: bool) -> void:
	if on == _sunk:
		return
	_sunk = on
	var step: float = float(sink_px) if on else -float(sink_px)
	for control: Control in _sinking:
		control.position.y += step


func _plate(art: Texture2D, sink: float, brightness: float) -> StyleBoxTexture:
	var box: StyleBoxTexture = StyleBoxTexture.new()
	box.texture = art
	box.texture_margin_left = art_margins.x
	box.texture_margin_top = art_margins.y
	box.texture_margin_right = art_margins.z
	box.texture_margin_bottom = art_margins.w
	box.content_margin_left = content_margins.x
	box.content_margin_top = content_margins.y + sink
	box.content_margin_right = content_margins.z
	box.content_margin_bottom = maxf(0.0, content_margins.w - sink)
	box.modulate_color = Color(brightness, brightness, brightness, 1.0)
	return box


static func _gold_ring() -> StyleBoxFlat:
	var ring: StyleBoxFlat = StyleBoxFlat.new()
	ring.draw_center = false
	ring.set_border_width_all(6)
	ring.border_color = UiTokens.GOLD
	ring.set_corner_radius_all(UiTokens.RADIUS_M)
	ring.set_expand_margin_all(6.0)
	ring.anti_aliasing = true
	return ring
