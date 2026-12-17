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

## Children that sink with the pressed plate (the tile's icon and label, Levels' pill).
var _sinking: Array[Control] = []
var _sunk: bool = false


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
