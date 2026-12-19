class_name ShopCard
extends Control
## One power-up in the Shop (phase3-design.md 6.4; m2-design.md 8.3): 952 x 300 on the
## `shop_card` plate. Reading order: **the item** (the icon in the plate's round well and
## the name), **what it does** (the effect line), **what you have** ("Owned", the count
## "n / cap" and cap pips with n on), **the price** (the Buy button at the right). It
## shows what it is given and reports a tap on Buy as `buy_pressed`; the Shop does the
## buying. The card itself is not a button.
##
## Every part is a node with its texture or text, placed by `_place` (again after a font
## size or a text changed); nothing is drawn per frame.

signal buy_pressed(power_up: String)

const PLATE_ART: Texture2D = preload("res://assets/ui/art/phase3/shop_card.png")
const PIP_ON: Texture2D = preload("res://assets/ui/art/phase3/pip_on.png")
const PIP_OFF: Texture2D = preload("res://assets/ui/art/phase3/pip_off.png")
const OWNED_WORD: String = "Owned"

var power_up: String = ""
var _plate: NinePatchRect = null
var _icon: TextureRect = null
var _name: Label = null
var _effect: Label = null
var _owned_word: Label = null
var _count: Label = null
var _pips_box: Control = null
var _pips: Array[TextureRect] = []
var _buy_holder: Control = null
var _buy: ShopBuyButton = null
var _owned: int = 0
var _cap: int = 0
var _tween: Tween = null
var _pip_tween: Tween = null


func _init() -> void:
	custom_minimum_size = ShopTokens.CARD_SIZE
	size = ShopTokens.CARD_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate = NinePatchRect.new()
	_plate.name = "Plate"
	_plate.texture = PLATE_ART
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.patch_margin_left = int(ShopTokens.CARD_MARGINS.x)
	_plate.patch_margin_top = int(ShopTokens.CARD_MARGINS.y)
	_plate.patch_margin_right = int(ShopTokens.CARD_MARGINS.z)
	_plate.patch_margin_bottom = int(ShopTokens.CARD_MARGINS.w)
	add_child(_plate)
	_icon = TextureRect.new()
	_icon.name = "Icon"
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_icon)
	_name = _label("Name", &"SectionLabel", ShopTokens.NAME_FONT)
	_effect = _label("Effect", &"", ShopTokens.EFFECT_FONT)
	_effect.max_lines_visible = ShopTokens.EFFECT_LINES
	_owned_word = _label("OwnedWord", &"", ShopTokens.OWNED_FONT)
	_owned_word.text = OWNED_WORD
	_count = _label("Count", &"SectionLabel", ShopTokens.COUNT_FONT)
	_pips_box = Control.new()
	_pips_box.name = "Pips"
	_pips_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pips_box)
	_buy_holder = Control.new()
	_buy_holder.name = "BuyHolder"
	_buy_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_buy_holder)
	_buy = ShopBuyButton.new()
	_buy_holder.add_child(_buy)
	_buy.pressed.connect(func() -> void: buy_pressed.emit(power_up))
	resized.connect(_place)


func _label(label_name: String, variation: StringName, font_size: int) -> Label:
	var label: Label = Label.new()
	label.name = label_name
	if not variation.is_empty():
		label.theme_type_variation = variation
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", UiTokens.NAVY)
	add_child(label)
	return label


func _ready() -> void:
	_place()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and _plate != null:
		_place()


## Fixed content of the card.
func setup(id: String, display_name: String, effect: String, icon_texture: Texture2D) -> void:
	power_up = id
	_name.text = display_name
	_effect.text = effect
	_icon.texture = icon_texture
	_place()


## Shows the owned count with its pips, the price and the Buy state for `result`.
func show_state(owned: int, max_held: int, price: int, result: Economy.BuyResult) -> void:
	_owned = owned
	_cap = max_held
	_count.text = "%d / %d" % [owned, max_held]
	_build_pips()
	_buy.set_count(owned, max_held)
	_buy.show_state(result, price)
	_place()


func _build_pips() -> void:
	while _pips.size() > maxi(_cap, 0):
		var extra: TextureRect = _pips.pop_back() as TextureRect
		_pips_box.remove_child(extra)
		extra.queue_free()
	while _pips.size() < _cap:
		var pip: TextureRect = TextureRect.new()
		pip.name = "Pip%d" % _pips.size()
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pip.size = Vector2.ONE * ShopTokens.PIP
		pip.pivot_offset = pip.size * 0.5
		_pips_box.add_child(pip)
		_pips.append(pip)
	for index: int in range(_pips.size()):
		_pips[index].texture = PIP_ON if index < _owned else PIP_OFF


# --- Layout (6.4) ---------------------------------------------------------------------------

## The plate's scale: drawn at the file's height and scaled to the card's.
static func plate_factor() -> float:
	return ShopTokens.CARD_SIZE.y / ShopTokens.CARD_FILE_HEIGHT


## The icon's box: 160 x 160 centred on the plate's well.
static func icon_rect() -> Rect2:
	var centre: Vector2 = ShopTokens.WELL_CENTRE * plate_factor()
	return Rect2(centre - Vector2.ONE * ShopTokens.ICON * 0.5, Vector2.ONE * ShopTokens.ICON)


## The Buy button's box: right 32, centred vertically.
static func buy_rect() -> Rect2:
	var buy: Vector2 = ShopTokens.BUY_SIZE
	var card: Vector2 = ShopTokens.CARD_SIZE
	return Rect2(card.x - ShopTokens.BUY_RIGHT_INSET - buy.x, (card.y - buy.y) * 0.5, buy.x, buy.y)


## The text column's left and right x: 16 px right of the well, 16 px left of Buy.
static func text_column() -> Vector2:
	var factor: float = plate_factor()
	var left: float = (ShopTokens.WELL_CENTRE.x + ShopTokens.WELL_RADIUS) * factor + ShopTokens.TEXT_GAP
	return Vector2(left, buy_rect().position.x - ShopTokens.TEXT_GAP)


## The name (56, shrinking in steps of 2 to the Board's 52 if it were wider than the
## column), the effect (36, a second line when wider than the column, never smaller:
## Board), the owned row ("Owned" 30, the count 40, the pips 28 centred on the count).
## The block is centred on the cream area's middle.
func _place() -> void:
	if _plate == null:
		return
	var factor: float = plate_factor()
	_plate.scale = Vector2.ONE * factor
	_plate.position = Vector2.ZERO
	_plate.size = Vector2(size.x / factor, ShopTokens.CARD_FILE_HEIGHT)
	_icon.position = icon_rect().position
	_icon.size = icon_rect().size
	var buy: Rect2 = buy_rect()
	_buy_holder.position = buy.position
	_buy_holder.size = buy.size
	_buy.size = buy.size
	var column: Vector2 = text_column()
	var room: float = column.y - column.x
	var name_font: Font = _name.get_theme_font("font")
	var name_size: int = ShopTokens.NAME_FONT
	while name_size > ShopTokens.NAME_FONT_MIN and name_font.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, name_size).x > room:
		name_size -= 2
	_name.add_theme_font_size_override("font_size", name_size)
	var name_height: float = name_font.get_height(name_size)
	var effect_font: Font = _effect.get_theme_font("font")
	var effect_wide: float = effect_font.get_string_size(_effect.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, ShopTokens.EFFECT_FONT).x
	var lines: int = 1 if effect_wide <= room else ShopTokens.EFFECT_LINES
	_effect.autowrap_mode = TextServer.AUTOWRAP_OFF if lines == 1 else TextServer.AUTOWRAP_WORD_SMART
	var effect_height: float = effect_font.get_height(ShopTokens.EFFECT_FONT) * float(lines)
	var count_font: Font = _count.get_theme_font("font")
	var row_height: float = maxf(count_font.get_height(ShopTokens.COUNT_FONT), ShopTokens.PIP)
	var block: float = name_height + ShopTokens.NAME_GAP + effect_height + ShopTokens.EFFECT_GAP + row_height
	var cream_middle: float = (ShopTokens.CARD_CREAM_TOP + ShopTokens.CARD_CREAM_BOTTOM) * 0.5 * factor
	var top: float = cream_middle - block * 0.5
	_name.position = Vector2(column.x, top)
	_name.size = Vector2(room, name_height)
	_effect.position = Vector2(column.x, top + name_height + ShopTokens.NAME_GAP)
	_effect.size = Vector2(room, effect_height)
	var row_top: float = _effect.position.y + effect_height + ShopTokens.EFFECT_GAP
	var row_centre: float = row_top + row_height * 0.5
	_owned_word.reset_size()
	var word: Vector2 = _owned_word.get_combined_minimum_size()
	_owned_word.size = word
	_owned_word.position = Vector2(column.x, row_centre - word.y * 0.5)
	_count.reset_size()
	var count: Vector2 = _count.get_combined_minimum_size()
	_count.size = count
	_count.position = Vector2(_owned_word.position.x + word.x + ShopTokens.OWNED_GAP, row_centre - count.y * 0.5)
	var pips_width: float = ShopTokens.PIP * float(_pips.size()) + ShopTokens.PIP_GAP * float(maxi(_pips.size() - 1, 0))
	_pips_box.position = Vector2(_count.position.x + count.x + ShopTokens.OWNED_GAP, row_centre - ShopTokens.PIP * 0.5)
	_pips_box.size = Vector2(pips_width, ShopTokens.PIP)
	for index: int in range(_pips.size()):
		var pip: TextureRect = _pips[index]
		pip.size = Vector2.ONE * ShopTokens.PIP
		pip.pivot_offset = pip.size * 0.5
		pip.position = Vector2(float(index) * (ShopTokens.PIP + ShopTokens.PIP_GAP), 0.0)


# --- Read-outs ------------------------------------------------------------------------------

func buy_button() -> ShopBuyButton:
	return _buy


func name_text() -> String:
	return _name.text


func effect_text() -> String:
	return _effect.text


## The count "n / cap" (the word "Owned" is its own label, 6.4).
func owned_text() -> String:
	return _count.text


## How many pips are on, and how many there are (the cap).
func pips_on() -> int:
	var on: int = 0
	for pip: TextureRect in _pips:
		if pip.texture == PIP_ON:
			on += 1
	return on


func pips() -> Array[TextureRect]:
	return _pips


func icon() -> TextureRect:
	return _icon


func plate() -> NinePatchRect:
	return _plate


func name_label() -> Label:
	return _name


func effect_label() -> Label:
	return _effect


func owned_word_label() -> Label:
	return _owned_word


func count_label() -> Label:
	return _count


func pips_box() -> Control:
	return _pips_box


# --- Motion (8) ------------------------------------------------------------------------------

## A purchase: the card scales to 1.06 and back in 0.15 s (unchanged).
func bounce() -> void:
	_stop()
	pivot_offset = size * 0.5
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE * ShopTokens.BOUNCE_PEAK, ShopTokens.BOUNCE_S * 0.5).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE, ShopTokens.BOUNCE_S * 0.5).set_ease(Tween.EASE_IN)


## The pip that just turned on scales 0 to 1.2 to 1.0 in 0.2 s (8).
func pop_pip(index: int) -> void:
	_stop_pip()
	if index < 0 or index >= _pips.size():
		return
	var pip: TextureRect = _pips[index]
	pip.scale = Vector2.ZERO
	_pip_tween = create_tween()
	_pip_tween.tween_property(pip, "scale", Vector2.ONE * ShopTokens.PIP_POP_PEAK, ShopTokens.PIP_POP_S * 0.6).set_ease(Tween.EASE_OUT)
	_pip_tween.tween_property(pip, "scale", Vector2.ONE, ShopTokens.PIP_POP_S * 0.4).set_ease(Tween.EASE_IN)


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


func is_pip_popping() -> bool:
	return _pip_tween != null and _pip_tween.is_valid()


## The card's tweens (the bounce or shake, the pip pop), for the hidden-screen checks.
func tweens() -> Array[Tween]:
	var list: Array[Tween] = []
	for tween: Tween in [_tween, _pip_tween]:
		if tween != null:
			list.append(tween)
	return list


## Ends every motion of the card at its rest state.
func stop_motion() -> void:
	_stop()
	_stop_pip()


func _stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	_buy.position.x = 0.0
	scale = Vector2.ONE


func _stop_pip() -> void:
	if _pip_tween != null and _pip_tween.is_valid():
		_pip_tween.kill()
	_pip_tween = null
	for pip: TextureRect in _pips:
		pip.scale = Vector2.ONE
