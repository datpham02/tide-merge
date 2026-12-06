class_name ShopCard
extends PanelContainer
## One power-up in the Shop (m2-design.md 8.3): icon, name, a one-line effect,
## "Owned n/3" and the Buy button. It shows what it is given and reports a tap
## on Buy as `buy_pressed`; the Shop does the buying.

signal buy_pressed(power_up: String)

@onready var _icon: TextureRect = %Icon
@onready var _name: Label = %Name
@onready var _effect: Label = %Effect
@onready var _owned: Label = %Owned
@onready var _buy: BuyButton = %Buy
@onready var _buy_holder: Control = %BuyHolder

var power_up: String = ""
var _tween: Tween = null


func _ready() -> void:
	_buy.pressed.connect(func() -> void: buy_pressed.emit(power_up))
	custom_minimum_size = Vector2(0.0, float(UiTokens.SHOP_CARD_HEIGHT))
	_icon.custom_minimum_size = Vector2.ONE * UiTokens.SHOP_ICON
	_buy_holder.custom_minimum_size = UiTokens.SHOP_BUY


## Fixed content of the card.
func setup(id: String, display_name: String, effect: String, icon_texture: Texture2D) -> void:
	power_up = id
	_name.text = display_name
	_effect.text = effect
	_icon.texture = icon_texture


## Shows the owned count, the price and the Buy look for `result`.
func show_state(owned: int, max_held: int, price: int, result: Economy.BuyResult) -> void:
	_owned.text = "Owned %d/%d" % [owned, max_held]
	_buy.show_state(result, price)


func buy_button() -> BuyButton:
	return _buy


func name_text() -> String:
	return _name.text


func effect_text() -> String:
	return _effect.text


func owned_text() -> String:
	return _owned.text


## A purchase: the card scales to 1.06 and back in 0.15 s (9.1).
func bounce() -> void:
	_stop()
	pivot_offset = size * 0.5
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE * UiTokens.SHOP_BOUNCE_PEAK, UiTokens.SHOP_BOUNCE_S * 0.5).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE, UiTokens.SHOP_BOUNCE_S * 0.5).set_ease(Tween.EASE_IN)


## A refused tap (not enough coins, full): the Buy button shakes for 0.15 s.
func shake_buy() -> void:
	_stop()
	var step: float = UiTokens.SHOP_SHAKE_S / 4.0
	_tween = create_tween()
	_tween.tween_property(_buy, "position:x", UiTokens.SHOP_SHAKE_PX, step)
	_tween.tween_property(_buy, "position:x", -UiTokens.SHOP_SHAKE_PX, step * 2.0)
	_tween.tween_property(_buy, "position:x", 0.0, step)


func is_animating() -> bool:
	return _tween != null and _tween.is_valid()


func _stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	_buy.position.x = 0.0
	scale = Vector2.ONE
