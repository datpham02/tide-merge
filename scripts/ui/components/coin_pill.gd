class_name CoinPill
extends PanelContainer
## The coin balance as a pill: coin icon and the number in the full form with
## the thin grouping (`UiFormat.score`, "1 240"). Display only: it and its
## children ignore touches (m2-design.md 2.4, 8.1). The number can move to a new
## value over a time (`count_to`: the Shop's purchase counts down in 0.3 s, the
## menu's return from an abandoned game counts up in 0.6 s).

@onready var _label: Label = %Amount
@onready var _icon: TextureRect = %Icon

var _value: int = 0
var _tween: Tween = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0.0, UiTokens.COIN_PILL_MAX.y)
	_icon.custom_minimum_size = Vector2.ONE * UiTokens.COIN_PILL_ICON
	_show(_value)


## Shows `balance` at once (stops a running count).
func show_balance(balance: int) -> void:
	_stop()
	_value = balance
	_show(balance)


## Moves the shown number to `balance` over `seconds`; at once when it is 0 or
## the pill is not on screen. `balance_value` is the target even while it runs.
func count_to(balance: int, seconds: float) -> void:
	if seconds <= 0.0 or balance == _value or not is_visible_in_tree():
		show_balance(balance)
		return
	_stop()
	var from_value: int = _value
	_value = balance
	_tween = create_tween()
	_tween.tween_method(_show_step.bind(from_value, balance), 0.0, 1.0, seconds)
	_tween.tween_callback(_show.bind(balance))


## The balance the pill shows or is counting to.
func balance_value() -> int:
	return _value


## The text on the pill right now.
func text() -> String:
	return _label.text


func is_counting() -> bool:
	return _tween != null and _tween.is_valid()


func _stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


func _show_step(progress: float, from_value: int, to_value: int) -> void:
	_show(roundi(lerpf(float(from_value), float(to_value), progress)))


func _show(amount: int) -> void:
	_label.text = UiFormat.score(amount)
	_fit()


## The number never runs past the pill: the font shrinks for a long value.
func _fit() -> void:
	var font: Font = _label.get_theme_font("font")
	var room: float = UiTokens.COIN_PILL_MAX.x - float(UiTokens.COIN_PILL_ICON) - 56.0
	var size: int = UiTokens.COIN_PILL_FONT
	while size > 28 and font.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		size -= 2
	_label.add_theme_font_size_override("font_size", size)
