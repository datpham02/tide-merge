class_name ShopBuyButton
extends Button
## The Shop's Buy button (phase3-design.md 6.5; m2-design.md 3.6): 260 x 136, three
## states told **before a tap**, each with its caption on the button itself (Board on
## SOU-236):
## - OK: the gold `home_play`, "Buy" navy, the coin 44 and the price 48 navy.
## - NOT_ENOUGH_COINS: the hatched `card_plate_locked`, "Can't afford" and the coin and
##   price in `COIN_SHORT`. Still pressable on purpose: a tap shakes it and buys nothing.
## - INVENTORY_FULL: the cream `panel_cream`, "Full" navy, `state_owned` 44 and "n / cap"
##   36 navy (the row still says why).
## It holds no purchase logic; the Shop reads the press and calls `Economy.buy`. `text`
## stays the price (`UiFormat.score`, "" when full, as before) for focus, tests and
## screen readers; the caption and the row are child labels, and the button's own label
## is not drawn. A purchase has its own cue (`coin`) and a refused tap is silent, so the
## button carries the `silent_tap` meta (no `ui_tap`).

const PLAY_ART: Texture2D = preload("res://assets/ui/art/home/home_play.png")
const PLAY_PRESSED_ART: Texture2D = preload("res://assets/ui/art/home/home_play_pressed.png")
const CREAM_ART: Texture2D = preload("res://assets/ui/art/phase2/panel_cream.png")
const HATCHED_ART: Texture2D = preload("res://assets/ui/art/phase2/card_plate_locked.png")
const COIN_ICON: Texture2D = preload("res://assets/ui/icons/m2/coin_small.svg")
const FULL_ICON: Texture2D = preload("res://assets/ui/art/phase2/state_owned.png")
const CAPTION_OK: String = "Buy"
const CAPTION_SHORT: String = "Can't afford"
const CAPTION_FULL: String = "Full"
const OWN_TEXT_COLOURS: Array[String] = [
	"font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color",
	"font_focus_color", "font_disabled_color", "font_outline_color",
]

var state: Economy.BuyResult = Economy.BuyResult.OK
var price: int = 0
## The owned count and the cap, shown in the row when full.
var owned: int = 0
var cap: int = 0
var _plate: NinePatchRect = null
var _caption: Label = null
var _row: HBoxContainer = null
var _icon_art: TextureRect = null
var _number: Label = null
var _held: bool = false


func _init() -> void:
	name = "Buy"
	custom_minimum_size = ShopTokens.BUY_SIZE
	size = ShopTokens.BUY_SIZE
	focus_mode = Control.FOCUS_ALL
	set_meta("silent_tap", true)
	var empty: StyleBoxEmpty = StyleBoxEmpty.new()
	for style_name: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(style_name, empty)
	for colour: String in OWN_TEXT_COLOURS:
		add_theme_color_override(colour, Color(0.0, 0.0, 0.0, 0.0))
	_plate = NinePatchRect.new()
	_plate.name = "Plate"
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.show_behind_parent = true
	add_child(_plate)
	_caption = _label("Caption", ShopTokens.CAPTION_FONT)
	add_child(_caption)
	_row = HBoxContainer.new()
	_row.name = "Row"
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", ShopTokens.BUY_ICON_GAP)
	add_child(_row)
	_icon_art = TextureRect.new()
	_icon_art.name = "Icon"
	_icon_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_art.custom_minimum_size = Vector2.ONE * ShopTokens.BUY_ICON
	_icon_art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_row.add_child(_icon_art)
	_number = _label("Number", ShopTokens.PRICE_FONT)
	_number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_row.add_child(_number)
	button_down.connect(_show_held.bind(true))
	button_up.connect(_show_held.bind(false))
	resized.connect(_place)
	show_state(state, price)


func _ready() -> void:
	_place()


## The labels' font comes from the theme once in the tree: place them again then.
func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and _caption != null:
		_place()


func _label(label_name: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.name = label_name
	label.theme_type_variation = &"SectionLabel"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	return label


## The owned count and the cap the Full row shows; call before `show_state`.
func set_count(owned_count: int, max_held: int) -> void:
	owned = owned_count
	cap = max_held


## Sets the look for `result` and the price.
func show_state(result: Economy.BuyResult, new_price: int) -> void:
	state = result
	price = new_price
	var colour: Color = UiTokens.COIN_SHORT if result == Economy.BuyResult.NOT_ENOUGH_COINS else UiTokens.NAVY
	match result:
		Economy.BuyResult.OK:
			_caption.text = CAPTION_OK
		Economy.BuyResult.NOT_ENOUGH_COINS:
			_caption.text = CAPTION_SHORT
		_:
			_caption.text = CAPTION_FULL
	if result == Economy.BuyResult.INVENTORY_FULL:
		text = ""
		_icon_art.texture = FULL_ICON
		_number.text = "%d / %d" % [owned, cap]
		_number.add_theme_font_size_override("font_size", ShopTokens.FULL_COUNT_FONT)
	else:
		text = UiFormat.score(new_price)
		_icon_art.texture = COIN_ICON
		_number.text = text
		_number.add_theme_font_size_override("font_size", ShopTokens.PRICE_FONT)
	_caption.add_theme_color_override("font_color", colour)
	_number.add_theme_color_override("font_color", colour)
	_held = false
	_show_plate()
	_place()


## The plate of the state: gold `home_play` for OK, the hatched grey for not enough
## coins, the cream plate for full.
func plate_texture() -> Texture2D:
	match state:
		Economy.BuyResult.OK:
			return PLAY_PRESSED_ART if _held else PLAY_ART
		Economy.BuyResult.NOT_ENOUGH_COINS:
			return HATCHED_ART
	return CREAM_ART


func _show_plate() -> void:
	_plate.texture = plate_texture()
	var margins: Vector4 = ShopTokens.CREAM_MARGINS
	if state == Economy.BuyResult.OK:
		margins = ShopTokens.PLAY_MARGINS
	elif state == Economy.BuyResult.NOT_ENOUGH_COINS:
		margins = ShopTokens.HATCHED_MARGINS
	_plate.patch_margin_left = int(margins.x)
	_plate.patch_margin_top = int(margins.y)
	_plate.patch_margin_right = int(margins.z)
	_plate.patch_margin_bottom = int(margins.w)
	var brightness: float = ShopTokens.PRESSED_BRIGHTNESS if _held else 1.0
	_plate.modulate = Color(brightness, brightness, brightness, 1.0)


func _show_held(on: bool) -> void:
	_held = on and not disabled
	_show_plate()


## The plate fills the button (the gold file's caps are taller than 136, so the whole
## plate is drawn at the file's height and scaled, as Skins' action); the caption and the
## row are centred across and on their lines, placed again after their font size changed.
func _place() -> void:
	var height: float = size.y if size.y > 0.0 else ShopTokens.BUY_SIZE.y
	var width: float = size.x if size.x > 0.0 else ShopTokens.BUY_SIZE.x
	if state == Economy.BuyResult.OK:
		var factor: float = height / ShopTokens.PLAY_FILE_HEIGHT
		_plate.scale = Vector2.ONE * factor
		_plate.position = Vector2.ZERO
		_plate.size = Vector2(width / factor, ShopTokens.PLAY_FILE_HEIGHT)
	else:
		_plate.scale = Vector2.ONE
		_plate.position = Vector2.ZERO
		_plate.size = Vector2(width, height)
	_caption.reset_size()
	var caption_size: Vector2 = _caption.get_combined_minimum_size()
	_caption.size = caption_size
	_caption.position = Vector2((width - caption_size.x) * 0.5, ShopTokens.CAPTION_CENTRE_Y - caption_size.y * 0.5)
	_number.reset_size()
	_row.reset_size()
	var row_size: Vector2 = _row.get_combined_minimum_size()
	_row.size = row_size
	_row.position = Vector2((width - row_size.x) * 0.5, ShopTokens.ROW_CENTRE_Y - row_size.y * 0.5)


## True while the button would buy (the gold look).
func can_buy() -> bool:
	return state == Economy.BuyResult.OK


## The caption's text ("Buy", "Can't afford", "Full").
func caption_text() -> String:
	return _caption.text


## The row's number (the price, or "n / cap" when full).
func number_text() -> String:
	return _number.text


## The colour of the caption and the row (navy, or `COIN_SHORT` for not enough coins).
func price_colour() -> Color:
	return _number.get_theme_color("font_color")


func icon_texture() -> Texture2D:
	return _icon_art.texture


func plate() -> NinePatchRect:
	return _plate


func caption_label() -> Label:
	return _caption


func number_label() -> Label:
	return _number


func icon_rect() -> TextureRect:
	return _icon_art
