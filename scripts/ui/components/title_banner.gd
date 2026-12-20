class_name TitleBanner
extends Control
## The banner over a modal panel's top edge (phase4-screens.md 1.1; SOU-245): a
## 720 x 160 picture (`banner_blue` for Game Over and the level start card,
## `banner_gold` for the level clears, `banner_wood` for Not this time and Paused)
## with the title set by code over it: 72 white with a 6 px navy outline, shrinking in
## steps of 2 to 52 to fit the middle 560 x 96 on one line. The ribbon's tails cannot
## survive a nine-patch stretch, so the art is fitted whole (aspect kept, centred).
## Game Over's three gold stars and the gold burst are part of the art: nothing here
## animates, so nothing runs while it is hidden (the drawn plank, ribbon, twinkle and
## star burst of before are retired).

enum Kind { WOOD, BLUE, GOLD }

const ART: Dictionary = {
	Kind.WOOD: preload("res://assets/ui/art/phase4/banner_wood.png"),
	Kind.BLUE: preload("res://assets/ui/art/phase4/banner_blue.png"),
	Kind.GOLD: preload("res://assets/ui/art/phase4/banner_gold.png"),
}

@export var kind: Kind = Kind.WOOD:
	set(value):
		kind = value
		_apply()
@export var title: String = "":
	set(value):
		title = value
		_apply()

var _art: TextureRect = null
var _label: Label = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = UiTokens.BANNER_BOX
	_art = TextureRect.new()
	_art.name = "Art"
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_art)
	_label = Label.new()
	_label.name = "Title"
	_label.theme_type_variation = &"TitleLabel"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_color_override("font_color", UiTokens.WHITE)
	_label.add_theme_color_override("font_outline_color", UiTokens.NAVY)
	_label.add_theme_constant_override("outline_size", UiTokens.BANNER_OUTLINE)
	_label.add_theme_constant_override("shadow_offset_y", 0)
	_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.0))
	add_child(_label)
	resized.connect(_place_label)
	_apply()


## The banner's picture now (tests).
func art() -> Texture2D:
	return _art.texture if _art != null else null


func title_label() -> Label:
	return _label


## The title's font size after the fit (72 down to 52).
func font_size() -> int:
	return _label.get_theme_font_size("font_size") if _label != null else 0


## The middle 560 x 96 of the banner, in the banner's coordinates.
func text_box() -> Rect2:
	return Rect2((size - UiTokens.BANNER_TEXT_BOX) * 0.5, UiTokens.BANNER_TEXT_BOX)


func _apply() -> void:
	if _label == null:
		return
	_art.texture = ART.get(kind, ART[Kind.WOOD]) as Texture2D
	_label.text = title
	var font: Font = _label.get_theme_font("font")
	var fitted: int = UiTokens.BANNER_FONT
	while fitted > UiTokens.BANNER_FONT_MIN and _text_width(font, fitted) > UiTokens.BANNER_TEXT_BOX.x:
		fitted -= UiTokens.BANNER_FONT_STEP
	_label.add_theme_font_size_override("font_size", fitted)
	# The label is placed again after its font size changed.
	_place_label()


func _text_width(font: Font, font_size_px: int) -> float:
	return font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size_px).x + float(UiTokens.BANNER_OUTLINE)


## The label fills the text box; a line taller than the box stays centred on it.
func _place_label() -> void:
	if _label == null:
		return
	var box: Rect2 = text_box()
	_label.size = Vector2(box.size.x, 0.0)
	var height: float = maxf(box.size.y, _label.get_combined_minimum_size().y)
	_label.size = Vector2(box.size.x, height)
	_label.position = Vector2(box.position.x, box.get_center().y - height * 0.5)
