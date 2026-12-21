class_name ScaledPlateButton
extends HomeArtButton
## A button whose plate's caps are taller than the button (the Today card's Play and Replay,
## 248 x 120: `home_play` is 240 tall with caps of 100 + 110, `button_back` 140 with 56 + 74):
## the whole plate is drawn at the file's height and scaled down to the button's, as
## Aquarium's Done does, and swapped for the pressed file while held. The icon and the word
## are the button's centred group (`centred_group`); the press scale is `UiMotion`'s.

## The plate file's height in px.
@export var file_height: float = UiTokens.PLAY_PLATE_FILE_HEIGHT

var _art: NinePatchRect = null


func _ready() -> void:
	super()
	var empty: StyleBoxEmpty = StyleBoxEmpty.new()
	empty.content_margin_left = content_margins.x
	empty.content_margin_right = content_margins.z
	empty.content_margin_top = content_margins.y
	empty.content_margin_bottom = content_margins.w
	for state: String in ["normal", "hover", "disabled", "pressed", "hover_pressed"]:
		add_theme_stylebox_override(state, empty)
	_art = NinePatchRect.new()
	_art.name = "Plate"
	_art.texture = normal_art
	_art.patch_margin_left = int(art_margins.x)
	_art.patch_margin_top = int(art_margins.y)
	_art.patch_margin_right = int(art_margins.z)
	_art.patch_margin_bottom = int(art_margins.w)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.show_behind_parent = true
	add_child(_art)
	move_child(_art, 0)
	button_down.connect(_show_pressed.bind(true))
	button_up.connect(_show_pressed.bind(false))
	resized.connect(_place_art)
	_place_art()


func _place_art() -> void:
	var height: float = size.y if size.y > 0.0 else custom_minimum_size.y
	var factor: float = height / file_height if file_height > 0.0 else 1.0
	if factor <= 0.0:
		return
	_art.scale = Vector2.ONE * factor
	_art.position = Vector2.ZERO
	_art.size = Vector2(size.x / factor, file_height)


func _show_pressed(on: bool) -> void:
	_art.texture = (pressed_art if pressed_art != null else normal_art) if on else normal_art
	var brightness: float = pressed_brightness if on else 1.0
	_art.modulate = Color(brightness, brightness, brightness, 1.0)


## The plate node (tests): its texture is the normal art at rest.
func plate() -> NinePatchRect:
	return _art
