class_name BookArrowButton
extends Button
## The previous / next page button of the Ocean Book (phase2-design.md 5.2): Home's blue
## `button_arrow` (the pressed art while held) fitted by aspect into a 136 x 136 box,
## mirrored for "previous" (`direction` -1). A disabled arrow (the first and last page)
## is dimmed. The 0.95 press scale comes from `UiMotion.wire_buttons` like every button;
## the theme's focus ring is replaced by the gold ring of the other Book buttons.

const ART: Texture2D = preload("res://assets/ui/art/phase2/button_arrow.png")
const ART_PRESSED: Texture2D = preload("res://assets/ui/art/phase2/button_arrow_pressed.png")

var direction: int = 1

var _art: TextureRect = null


func _init(point: int = 1) -> void:
	direction = point
	text = ""
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2.ONE * BookTokens.ARROW
	var empty: StyleBoxEmpty = StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, empty)
	add_theme_stylebox_override("focus", HomeArtButton._gold_ring())
	_art = TextureRect.new()
	_art.name = "Art"
	_art.texture = ART
	_art.flip_h = point < 0
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_art)
	button_down.connect(_show_art.bind(true))
	button_up.connect(_show_art.bind(false))


func _show_art(held: bool) -> void:
	_art.texture = ART_PRESSED if held else ART


## Enables or dims the arrow (the page's ends).
func set_enabled(on: bool) -> void:
	disabled = not on
	_art.modulate.a = 1.0 if on else BookTokens.ARROW_DISABLED_ALPHA


func art() -> TextureRect:
	return _art
