class_name HomeCoinPill
extends CoinPill
## The Home coin pill (home-design.md 5): the shared `CoinPill` (`show_balance`,
## `count_to`, `is_counting`) at the Home size. The `home_coin_pill` plate already
## holds the coin, so the number sits in x 100..300 of the 400 x 96 plate, 52 px,
## shrinking in steps of 2 to 36 so "9 999 999" stays inside. Display only.

const PLATE: Texture2D = preload("res://assets/ui/art/home/home_coin_pill.png")
## art_src/home/README.md: nine-patch 100 / 36 / 56 / 36.
const MARGINS: Vector4 = Vector4(100.0, 36.0, 56.0, 36.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate: StyleBoxTexture = StyleBoxTexture.new()
	plate.texture = PLATE
	plate.texture_margin_left = MARGINS.x
	plate.texture_margin_top = MARGINS.y
	plate.texture_margin_right = MARGINS.z
	plate.texture_margin_bottom = MARGINS.w
	plate.content_margin_left = float(UiTokens.HOME_COIN_NUMBER_LEFT)
	plate.content_margin_right = UiTokens.HOME_COIN_PILL.x - float(UiTokens.HOME_COIN_NUMBER_RIGHT)
	plate.content_margin_top = 0.0
	plate.content_margin_bottom = 0.0
	add_theme_stylebox_override("panel", plate)
	custom_minimum_size = UiTokens.HOME_COIN_PILL
	_show(balance_value())


## The number's font size now (52, or smaller for a long balance).
func number_font_size() -> int:
	return _label.get_theme_font_size("font_size")


## The number label (for its rectangle).
func number_label() -> Label:
	return _label


func _fit() -> void:
	var font: Font = _label.get_theme_font("font")
	var room: float = float(UiTokens.HOME_COIN_NUMBER_RIGHT - UiTokens.HOME_COIN_NUMBER_LEFT)
	var font_size: int = UiTokens.HOME_COIN_FONT
	while font_size > UiTokens.HOME_COIN_FONT_MIN and font.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
		font_size -= 2
	_label.add_theme_font_size_override("font_size", font_size)
