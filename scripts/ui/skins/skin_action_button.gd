class_name SkinActionButton
extends UiGlossButton
## The one action button of the Skins screen (m6-design.md 3.3, 6.2): five
## states, one component. It holds no rule: the screen reads its press and asks
## `Skins.press_action`.
##
## - EQUIP: gold primary, "Equip".
## - EQUIPPED: grey plate, a check and "Equipped", disabled.
## - BUY: gold primary, the coin icon and the price ("Buy" and the price).
## - CANT_AFFORD: grey plate, the coin icon and the price in the "short" colour.
##   Still pressable on purpose: a tap shows "Not enough coins" and shakes the
##   coin pill (6.2 step 3); nothing is spent.
## - LOCKED: grey plate, disabled, the unlock condition in one line (at most 24
##   characters) that shrinks to fit.

const COIN_ICON: Texture2D = preload("res://assets/ui/icons/m2/coin_small.svg")
const CHECK_ICON: Texture2D = preload("res://assets/ui/icons/powerups/check.svg")
const LOCK_ICON: Texture2D = preload("res://assets/ui/icons/m2/lock.svg")
const STYLE_STATES: Array[String] = ["normal", "hover", "pressed", "hover_pressed", "disabled"]
const FONT_STATES: Array[String] = [
	"font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color",
	"font_focus_color", "font_disabled_color",
]
const FONT_MIN: int = 26

var action: Skins.Action = Skins.Action.UNKNOWN
var price: int = 0
var _plate: StyleBoxFlat = null


func _init() -> void:
	theme_type_variation = &"PrimaryButton"
	# At least as wide as Back, so an empty label never makes a thin sliver of a button.
	custom_minimum_size = Vector2(float(UiTokens.SKIN_ACTION_MIN_WIDTH), float(UiTokens.SKIN_BAR_HEIGHT))
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	focus_mode = Control.FOCUS_ALL
	clip_text = true
	expand_icon = false
	add_theme_constant_override("icon_max_width", UiTokens.SKIN_ACTION_ICON)
	add_theme_constant_override("h_separation", UiTokens.SPACE_2)
	_plate = StyleBoxFlat.new()
	_plate.bg_color = UiTokens.BUY_GREY
	_plate.border_color = UiTokens.BUY_GREY_DARK
	_plate.set_border_width_all(UiTokens.BORDER)
	_plate.set_corner_radius_all(UiTokens.RADIUS_M)
	_plate.content_margin_left = float(UiTokens.SPACE_3)
	_plate.content_margin_right = float(UiTokens.SPACE_3)
	_plate.content_margin_top = float(UiTokens.SPACE_1)
	_plate.content_margin_bottom = float(UiTokens.SPACE_1)


func _ready() -> void:
	super._ready()
	resized.connect(_fit_font)
	show_action(action, price, "")


## Shows `new_action` for the selected card. `price_coins` is the coin price (BUY,
## CANT_AFFORD); `condition` the unlock line of a locked card.
func show_action(new_action: Skins.Action, price_coins: int, condition: String) -> void:
	action = new_action
	price = price_coins
	var grey: bool = action != Skins.Action.EQUIP and action != Skins.Action.BUY
	for style_state: String in STYLE_STATES:
		if grey:
			add_theme_stylebox_override(style_state, _plate)
		else:
			remove_theme_stylebox_override(style_state)
	var text_color: Color = UiTokens.NAVY
	if action == Skins.Action.CANT_AFFORD:
		text_color = UiTokens.COIN_SHORT
	for color_name: String in FONT_STATES:
		if grey:
			add_theme_color_override(color_name, text_color)
		else:
			remove_theme_color_override(color_name)
	disabled = action == Skins.Action.EQUIPPED or action == Skins.Action.LOCKED or action == Skins.Action.UNKNOWN
	icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	match action:
		Skins.Action.EQUIP:
			text = "Equip"
			icon = null
		Skins.Action.EQUIPPED:
			text = "Equipped"
			icon = CHECK_ICON
		Skins.Action.BUY:
			text = "Buy  %s" % UiFormat.score(price)
			icon = COIN_ICON
		Skins.Action.CANT_AFFORD:
			text = UiFormat.score(price)
			icon = COIN_ICON
		Skins.Action.LOCKED:
			text = condition.left(UiTokens.AQUA_TOAST_MAX_CHARS)
			icon = LOCK_ICON
		_:
			text = ""
			icon = null
	_fit_font()
	queue_redraw()


## The label keeps one line: the font shrinks from SKIN_ACTION_FONT to FONT_MIN.
func _fit_font() -> void:
	var font: Font = get_theme_font("font")
	var fitted: int = UiTokens.SKIN_ACTION_FONT
	var style: StyleBox = get_theme_stylebox("normal")
	var margins: float = style.get_margin(SIDE_LEFT) + style.get_margin(SIDE_RIGHT) if style != null else 48.0
	var icon_room: float = float(UiTokens.SKIN_ACTION_ICON + UiTokens.SPACE_2) if icon != null else 0.0
	var room: float = size.x - margins - icon_room
	if room <= 0.0:
		room = custom_minimum_size.x
	while fitted > FONT_MIN and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > room:
		fitted -= 2
	add_theme_font_size_override("font_size", fitted)


## True while the button would act (equip or buy): the gold look.
func is_gold() -> bool:
	return action == Skins.Action.EQUIP or action == Skins.Action.BUY


## True for the grey "can't afford" plate that is still pressable.
func is_cant_afford() -> bool:
	return action == Skins.Action.CANT_AFFORD


func price_colour() -> Color:
	return get_theme_color("font_color")


func _draw() -> void:
	if is_gold():
		super._draw()
