class_name AquariumCoinPill
extends HomeCoinPill
## The Aquarium's coin pill (phase2-design.md 2.1 row 2): Home's `home_coin_pill` plate
## and the `CoinPill` behaviour (`show_balance`, `count_to` 0.3 s on a purchase) with
## **no "+"**. Board note on the mock: the number is centred between the coin and the
## plate's right end (x 100..376 of the 400 x 96 plate), 52 px, shrinking in steps of 2
## to 36 so "9 999 999" stays inside. Display only.


func _ready() -> void:
	super()
	var plate: StyleBoxTexture = get_theme_stylebox("panel") as StyleBoxTexture
	if plate != null:
		plate = plate.duplicate() as StyleBoxTexture
		plate.content_margin_left = AquariumTokens.PILL_NUMBER_LEFT
		plate.content_margin_right = AquariumTokens.PILL_SIZE.x - AquariumTokens.PILL_NUMBER_RIGHT
		add_theme_stylebox_override("panel", plate)
	custom_minimum_size = AquariumTokens.PILL_SIZE
	_show(balance_value())


## The room of the number: between the coin and the right end.
func number_room() -> Vector2:
	return Vector2(AquariumTokens.PILL_NUMBER_LEFT, AquariumTokens.PILL_NUMBER_RIGHT)


func _fit() -> void:
	var font: Font = _label.get_theme_font("font")
	var room: float = AquariumTokens.PILL_NUMBER_RIGHT - AquariumTokens.PILL_NUMBER_LEFT
	var font_size: int = UiTokens.HOME_COIN_FONT
	while font_size > UiTokens.HOME_COIN_FONT_MIN and font.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
		font_size -= 2
	_label.add_theme_font_size_override("font_size", font_size)
