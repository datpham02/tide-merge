class_name BookRibbon
extends TextureRect
## The purple title ribbon of the Ocean Book's list and page (phase2-design.md 5.1, 5.2):
## `title_ribbon` fitted by aspect into a 640 x 130 box, centred, with the title on the
## arch between the two stars (at least 14 px to each, the Board's rule from SOU-231),
## 46 px white with a 6 px navy outline, shrinking in steps of 2 to fit. The label is as
## wide as its words and is placed again after its font size changed. It ignores the mouse.

const ART: Texture2D = preload("res://assets/ui/art/phase2/title_ribbon.png")

var _text: Label = null
var _box: Rect2 = Rect2()


func _init() -> void:
	texture = ART
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	_text = Label.new()
	_text.name = "TitleText"
	_text.theme_type_variation = &"TitleLabel"
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.add_theme_constant_override("shadow_offset_y", 0)
	add_child(_text)


## Shows `title` and places the ribbon in `box` (the layout's coordinates).
func show_title(title: String, box: Rect2 = Rect2()) -> void:
	_text.text = title
	if box.size.x > 0.0:
		_box = box
	if _box.size.x > 0.0:
		_place()


func _place() -> void:
	var file: Vector2 = BookTokens.RIBBON_FILE
	var factor: float = minf(_box.size.x / file.x, _box.size.y / file.y)
	var drawn: Vector2 = file * factor
	position = _box.position + (_box.size - drawn) * 0.5
	size = drawn
	var left: float = BookTokens.RIBBON_STAR_LEFT_END * factor + BookTokens.TITLE_STAR_GAP
	var right: float = BookTokens.RIBBON_STAR_RIGHT_START * factor - BookTokens.TITLE_STAR_GAP
	var outline: float = float(BookTokens.TITLE_OUTLINE)
	var band: float = right - left - outline
	var font: Font = _text.get_theme_font("font")
	var font_size: int = BookTokens.TITLE_FONT
	while font_size > BookTokens.TITLE_FONT_MIN and font.get_string_size(_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x > band:
		font_size -= 2
	_text.add_theme_font_size_override("font_size", font_size)
	_text.add_theme_constant_override("outline_size", BookTokens.TITLE_OUTLINE)
	_text.reset_size()
	var words: Vector2 = _text.get_combined_minimum_size()
	var width: float = font.get_string_size(_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x + outline
	_text.size = Vector2(maxf(width, words.x), words.y)
	_text.position = Vector2((left + right - _text.size.x) * 0.5, BookTokens.RIBBON_TEXT_Y * factor - words.y * 0.5)


func title() -> String:
	return _text.text


func title_label() -> Label:
	return _text
