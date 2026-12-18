class_name SkinActionButton
extends Button
## The one action button of the Skins screen (phase3-design.md 5; m6-design.md 3.3,
## 6.2): 628 x 136, five states in Home's and Phase 2's nine-patches. It holds no rule:
## the screen reads its press and asks `Skins.press_action`.
##
## - EQUIP: gold `home_play`, "Equip".
## - BUY: gold `home_play`, the coin and "Buy  1 600".
## - EQUIPPED: the cream `panel_cream`, `badge_equipped` and "Equipped", disabled but
##   drawn at full alpha (a done state, not a greyed one).
## - CANT_AFFORD: the hatched `card_plate_locked`, the coin and the price in the
##   "short" colour. Still pressable on purpose: a tap shows "Not enough coins" and
##   shakes the coin pill (6.2 step 3); nothing is spent.
## - LOCKED: `card_plate_locked`, `state_lock` and the unlock condition (at most 24
##   characters), disabled.
## The icon (56) and the label (56, shrinking in steps of 2 to 26 to stay on one line)
## are one group centred on the plate; `text` keeps the label for focus, tests and
## screen readers. Equip and Buy are the only gold controls of the screen.

const PLAY_ART: Texture2D = preload("res://assets/ui/art/home/home_play.png")
const PLAY_PRESSED_ART: Texture2D = preload("res://assets/ui/art/home/home_play_pressed.png")
const CREAM_ART: Texture2D = preload("res://assets/ui/art/phase2/panel_cream.png")
const HATCHED_ART: Texture2D = preload("res://assets/ui/art/phase2/card_plate_locked.png")
const COIN_ICON: Texture2D = preload("res://assets/ui/icons/m2/coin_small.svg")
const EQUIPPED_ICON: Texture2D = preload("res://assets/ui/art/phase3/badge_equipped.png")
const LOCK_ICON: Texture2D = preload("res://assets/ui/art/phase2/state_lock.png")
const FONT_STATES: Array[String] = [
	"font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color",
	"font_focus_color", "font_disabled_color", "font_outline_color",
]
const FONT_MIN: int = SkinsTokens.ACTION_FONT_MIN

var action: Skins.Action = Skins.Action.UNKNOWN
var price: int = 0
var _plate: NinePatchRect = null
var _group: HBoxContainer = null
var _icon_art: TextureRect = null
var _word: Label = null
var _held: bool = false


func _init() -> void:
	custom_minimum_size = Vector2(SkinsTokens.ACTION_WIDTH, SkinsTokens.BAR_HEIGHT)
	focus_mode = Control.FOCUS_ALL
	clip_text = true
	var empty: StyleBoxEmpty = StyleBoxEmpty.new()
	for style_name: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(style_name, empty)
	# The button's own label is not drawn: the group below draws it.
	for colour: String in FONT_STATES:
		add_theme_color_override(colour, Color(0.0, 0.0, 0.0, 0.0))
	_plate = NinePatchRect.new()
	_plate.name = "Plate"
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.show_behind_parent = true
	add_child(_plate)
	_group = HBoxContainer.new()
	_group.name = "Group"
	_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_group.add_theme_constant_override("separation", SkinsTokens.ACTION_ICON_GAP)
	add_child(_group)
	_icon_art = TextureRect.new()
	_icon_art.name = "Icon"
	_icon_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_art.custom_minimum_size = Vector2.ONE * SkinsTokens.ACTION_ICON
	_icon_art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_group.add_child(_icon_art)
	_word = Label.new()
	_word.name = "Word"
	_word.theme_type_variation = &"SectionLabel"
	_word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_group.add_child(_word)
	button_down.connect(_show_held.bind(true))
	button_up.connect(_show_held.bind(false))
	resized.connect(_place)


func _ready() -> void:
	show_action(action, price, "")


## Shows `new_action` for the selected card. `price_coins` is the coin price (BUY,
## CANT_AFFORD); `condition` the unlock line of a locked card.
func show_action(new_action: Skins.Action, price_coins: int, condition: String) -> void:
	action = new_action
	price = price_coins
	disabled = action == Skins.Action.EQUIPPED or action == Skins.Action.LOCKED or action == Skins.Action.UNKNOWN
	var colour: Color = UiTokens.COIN_SHORT if action == Skins.Action.CANT_AFFORD else UiTokens.NAVY
	var art: Texture2D = null
	match action:
		Skins.Action.EQUIP:
			text = "Equip"
			art = null
		Skins.Action.EQUIPPED:
			text = "Equipped"
			art = EQUIPPED_ICON
		Skins.Action.BUY:
			text = "Buy  %s" % UiFormat.score(price)
			art = COIN_ICON
		Skins.Action.CANT_AFFORD:
			text = UiFormat.score(price)
			art = COIN_ICON
		Skins.Action.LOCKED:
			text = condition.left(UiTokens.AQUA_TOAST_MAX_CHARS)
			art = LOCK_ICON
		_:
			text = ""
	_icon_art.texture = art
	_icon_art.visible = art != null
	_word.text = text
	_word.add_theme_color_override("font_color", colour)
	_held = false
	_show_plate()
	_place()


## The plate of the state (5): gold `home_play` for Equip and Buy, cream for Equipped,
## the hatched grey for Can't afford and Locked.
func plate_texture() -> Texture2D:
	if is_gold():
		return PLAY_PRESSED_ART if _held else PLAY_ART
	if action == Skins.Action.EQUIPPED:
		return CREAM_ART
	return HATCHED_ART


func _show_plate() -> void:
	_plate.texture = plate_texture()
	var margins: Vector4 = SkinsTokens.CARD_MARGINS
	if is_gold():
		margins = SkinsTokens.PLAY_MARGINS
	elif action == Skins.Action.EQUIPPED:
		margins = SkinsTokens.CREAM_MARGINS
	_plate.patch_margin_left = int(margins.x)
	_plate.patch_margin_top = int(margins.y)
	_plate.patch_margin_right = int(margins.z)
	_plate.patch_margin_bottom = int(margins.w)
	var brightness: float = SkinsTokens.PRESSED_BRIGHTNESS if _held else 1.0
	_plate.modulate = Color(brightness, brightness, brightness, 1.0)


func _show_held(on: bool) -> void:
	_held = on and not disabled
	_show_plate()


## The plate fills the button (the gold file's caps are taller than 136, so the whole
## plate is drawn at the file's height and scaled down, as Done); the label shrinks in
## steps of 2 from 56 to 26 to stay on one line; the group is centred and placed again
## after its font size changed.
func _place() -> void:
	var height: float = size.y if size.y > 0.0 else SkinsTokens.BAR_HEIGHT
	var width: float = size.x if size.x > 0.0 else custom_minimum_size.x
	if is_gold():
		var factor: float = height / SkinsTokens.PLAY_FILE_HEIGHT
		_plate.scale = Vector2.ONE * factor
		_plate.position = Vector2.ZERO
		_plate.size = Vector2(width / factor, SkinsTokens.PLAY_FILE_HEIGHT)
	else:
		_plate.scale = Vector2.ONE
		_plate.position = Vector2.ZERO
		_plate.size = Vector2(width, height)
	var font: Font = _word.get_theme_font("font")
	var icon_room: float = (SkinsTokens.ACTION_ICON + float(SkinsTokens.ACTION_ICON_GAP)) if _icon_art.visible else 0.0
	var room: float = width - SkinsTokens.ACTION_CONTENT_SIDE * 2.0 - icon_room
	var fitted: int = SkinsTokens.ACTION_FONT
	while fitted > FONT_MIN and font.get_string_size(_word.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > room:
		fitted -= 2
	_word.add_theme_font_size_override("font_size", fitted)
	_word.visible = not _word.text.is_empty()
	_group.reset_size()
	var group_size: Vector2 = _group.get_combined_minimum_size()
	_group.size = group_size
	_group.position = (Vector2(width, height) - group_size) * 0.5


## True while the button would act (equip or buy): the gold look.
func is_gold() -> bool:
	return action == Skins.Action.EQUIP or action == Skins.Action.BUY


## True for the hatched "can't afford" plate that is still pressable.
func is_cant_afford() -> bool:
	return action == Skins.Action.CANT_AFFORD


## The label's colour (navy, or `COIN_SHORT` for Can't afford).
func price_colour() -> Color:
	return _word.get_theme_color("font_color")


func label_font_size() -> int:
	return _word.get_theme_font_size("font_size")


func icon_texture() -> Texture2D:
	return _icon_art.texture if _icon_art.visible else null


func plate() -> NinePatchRect:
	return _plate


func word_label() -> Label:
	return _word


func icon_rect() -> TextureRect:
	return _icon_art
