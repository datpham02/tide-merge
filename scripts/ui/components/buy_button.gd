class_name BuyButton
extends UiGlossButton
## The Shop's Buy button (m2-design.md 3.6, 8.3). Three looks:
## - OK: the gold primary button, the coin icon and the price.
## - NOT_ENOUGH_COINS: a grey plate with the price in the "short" colour. It is
##   still pressable on purpose: a tap shakes it and buys nothing.
## - INVENTORY_FULL: a grey plate with a check mark in place of the price.
## It holds no purchase logic; the Shop reads the press and calls `Economy.buy`.

const COIN_ICON: Texture2D = preload("res://assets/ui/icons/m2/coin_small.svg")
const CHECK_ICON: Texture2D = preload("res://assets/ui/icons/powerups/check.svg")
const STYLE_STATES: Array[String] = ["normal", "hover", "pressed", "hover_pressed"]
const FONT_STATES: Array[String] = [
	"font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color",
]

var state: Economy.BuyResult = Economy.BuyResult.OK
var price: int = 0
var _plate: StyleBoxFlat = null


func _ready() -> void:
	super._ready()
	custom_minimum_size = UiTokens.SHOP_BUY
	add_theme_font_size_override("font_size", UiTokens.SHOP_BUY_FONT)
	add_theme_constant_override("icon_max_width", UiTokens.SHOP_BUY_ICON)
	add_theme_constant_override("h_separation", UiTokens.SPACE_2)
	expand_icon = false
	_plate = StyleBoxFlat.new()
	_plate.bg_color = UiTokens.BUY_GREY
	_plate.border_color = UiTokens.BUY_GREY_DARK
	_plate.set_border_width_all(UiTokens.BORDER)
	_plate.set_corner_radius_all(UiTokens.RADIUS_M)
	_plate.content_margin_left = float(UiTokens.SPACE_3)
	_plate.content_margin_right = float(UiTokens.SPACE_3)
	_plate.content_margin_top = float(UiTokens.SPACE_2)
	_plate.content_margin_bottom = float(UiTokens.SPACE_2)
	show_state(state, price)


## Sets the look for `result` and the price text.
func show_state(result: Economy.BuyResult, new_price: int) -> void:
	state = result
	price = new_price
	if _plate == null:
		return
	for style_state: String in STYLE_STATES:
		if result == Economy.BuyResult.OK:
			remove_theme_stylebox_override(style_state)
		else:
			add_theme_stylebox_override(style_state, _plate)
	var text_color: Color = UiTokens.NAVY
	if result == Economy.BuyResult.NOT_ENOUGH_COINS:
		text_color = UiTokens.COIN_SHORT
	for color_name: String in FONT_STATES:
		if result == Economy.BuyResult.OK:
			remove_theme_color_override(color_name)
		else:
			add_theme_color_override(color_name, text_color)
	# A centred icon draws over the text, so only the price-less check is centred.
	if result == Economy.BuyResult.INVENTORY_FULL:
		text = ""
		icon = CHECK_ICON
		icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		text = UiFormat.score(new_price)
		icon = COIN_ICON
		icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	queue_redraw()


## True while the button would buy (the gold look).
func can_buy() -> bool:
	return state == Economy.BuyResult.OK


func _draw() -> void:
	if state == Economy.BuyResult.OK:
		super._draw()
