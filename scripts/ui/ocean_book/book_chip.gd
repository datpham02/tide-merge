class_name BookChip
extends Control
## The `book_chip` pill with one word on it (phase2-design.md 5.1, 5.2; art README): the
## group chip of a list card (tinted in the group's colour, white text in the titles'
## bold weight with a 4 px navy outline, at least 6 px from each end; Board 2026-12-17)
## and the size chip of a page (tinted cream, navy text). The
## chip file is white and drawn at its own 48 px height as a nine-patch (24 / 20 / 24 /
## 26), then scaled to the chip's height, so its round caps keep their shape at 36 px.
## The word is placed again after its font size changed. It ignores the mouse.

const ART: Texture2D = preload("res://assets/ui/art/phase2/book_chip.png")

var _plate: Panel = null
var _style: StyleBoxTexture = null
var _word: Label = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate = Panel.new()
	_plate.name = "Plate"
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style = StyleBoxTexture.new()
	_style.texture = ART
	_style.texture_margin_left = BookTokens.CHIP_MARGINS.x
	_style.texture_margin_top = BookTokens.CHIP_MARGINS.y
	_style.texture_margin_right = BookTokens.CHIP_MARGINS.z
	_style.texture_margin_bottom = BookTokens.CHIP_MARGINS.w
	_plate.add_theme_stylebox_override("panel", _style)
	add_child(_plate)
	_word = Label.new()
	_word.name = "Word"
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_word)


## The word uses the titles' bold weight (the theme's `TitleLabel` font); its size,
## colours and outline stay the chip's own.
func use_title_weight() -> void:
	_word.theme_type_variation = &"TitleLabel"


## Shows `word` on a chip of `chip_size` tinted `tint`; the text is `font_size` px in
## `colour`, with a navy outline of `outline` px (0: none). The word, its outline
## included, shrinks in steps of 2 down to `font_min` to keep CHIP_WORD_MARGIN to each
## end of the chip.
func show_word(word: String, chip_size: Vector2, tint: Color, colour: Color, outline: int, font_size: int, font_min: int) -> void:
	size = chip_size
	custom_minimum_size = chip_size
	var factor: float = chip_size.y / BookTokens.CHIP_FILE.y
	_plate.scale = Vector2.ONE * factor
	_plate.position = Vector2.ZERO
	_plate.size = chip_size / factor
	_style.modulate_color = tint
	_word.text = word
	_word.add_theme_color_override("font_color", colour)
	_word.add_theme_color_override("font_outline_color", UiTokens.NAVY)
	_word.add_theme_constant_override("outline_size", outline)
	_word.add_theme_constant_override("shadow_offset_y", 0)
	_word.add_theme_constant_override("shadow_offset_x", 0)
	_word.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.0))
	var room: float = chip_size.x - BookTokens.CHIP_WORD_MARGIN * 2.0
	var fitted: int = font_size
	while fitted > font_min and word_width(word, fitted, outline) > room:
		fitted -= 2
	_word.add_theme_font_size_override("font_size", fitted)
	_place_word()


## The word's width at `font_size` with `outline` px of outline at each end (the card
## sizes its chip with it).
func word_width(word: String, font_size: int, outline: int) -> float:
	return _word.get_theme_font("font").get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x + float(outline) * 2.0


## The word centred on the chip's body (the file's body is y 4..40 of 48: centre y 22).
func _place_word() -> void:
	_word.reset_size()
	var words: Vector2 = _word.get_combined_minimum_size()
	_word.size = words
	var body_centre: float = size.y * 22.0 / BookTokens.CHIP_FILE.y
	_word.position = Vector2((size.x - words.x) * 0.5, body_centre - words.y * 0.5)


func word() -> String:
	return _word.text


func word_label() -> Label:
	return _word


func tint() -> Color:
	return _style.modulate_color
