class_name SkinsScreen
extends UiScreen
## The Skins screen (m6-design.md 3.3, 6): the header with the title and the coin
## pill, the preview panel, one round chip per category with content, the strip
## of cards, and the bottom bar (Back and the one action button). It is a screen
## like My Aquarium: no game, no clock, no log line; it paints its own ocean so it
## covers the menu beneath it. `UiRoot` opens it from the menu only (3.1) and
## returns to the menu when `back_pressed` is emitted.
##
## The rules are `Skins` (own, buy, equip, the earned skins); the picture is
## `SkinPreview`; a card is `SkinCard`; the action is `SkinActionButton`. This
## script wires them: **a tap on a card only selects it** and shows it in the
## preview (6.1, AC-6); buying and equipping are the action button's, with no
## confirm and no refund (6.2). A purchase equips (the coins, `own_<id>` and the
## equip are one write in `Skins.buy`), counts the coin pill down in 0.3 s, plays
## `coin` at pitch 1.25 and pops the preview. A tap on a greyed Buy shows the
## message toast "Not enough coins" and shakes the coin pill; nothing is spent.

signal back_pressed
## A card was selected (the preview shows it); nothing was bought or equipped.
signal skin_selected(skin_id: String)
## The action button was pressed for `skin_id`; `result` is what `Skins` did.
signal action_done(skin_id: String, result: Skins.Result)

const CUE_COIN: String = SoundStub.CUE_COIN
const CUE_TAP: String = SoundStub.CUE_UI_TAP
const PITCH_PURCHASE: float = 1.25
const PITCH_EQUIP: float = 1.0
const MESSAGE_SHORT: String = "Not enough coins"
const ICON_BUTTON_SCENE: String = "res://scenes/ui/components/icon_button.tscn"
const CHIP_ICONS: Dictionary = {
	SkinCatalog.CATEGORY_CREATURE_SET: "res://assets/ui/art/m6/chip_creatures.svg",
	SkinCatalog.CATEGORY_POOL_THEME: "res://assets/ui/art/m6/chip_pools.svg",
	SkinCatalog.CATEGORY_MERGE_EFFECT: "res://assets/ui/art/m6/chip_effects.svg",
}
## The chips are icon only (3.3): the name is the tooltip and the accessible label.
const CHIP_NAMES: Dictionary = {
	SkinCatalog.CATEGORY_CREATURE_SET: "Creatures",
	SkinCatalog.CATEGORY_POOL_THEME: "Pools",
	SkinCatalog.CATEGORY_MERGE_EFFECT: "Effects",
}

@onready var _pill: CoinPill = %CoinPill
@onready var _pill_holder: Control = %PillHolder
@onready var _preview: SkinPreview = %Preview
@onready var _chips: HBoxContainer = %Chips
@onready var _strip: ScrollContainer = %Strip
@onready var _cards: HBoxContainer = %Cards
@onready var _back_button: Button = %BackButton
@onready var _action: SkinActionButton = %Action
@onready var _toast_layer: Control = %ToastLayer

var _economy: Economy = null
var _skins: Skins = null
var _settings: SettingsStore = null
var _sound: SoundStub = null
var _category: String = ""
var _selected: String = ""
## Earned skins unlocked since the screen was last opened: their "New" mark stays
## until the card is selected once (6.1).
var _fresh: Array[String] = []
var _chip_buttons: Array[Button] = []
var _chip_categories: Array[String] = []
var _card_nodes: Array[SkinCard] = []
var _pill_tween: Tween = null
var _last_message: String = ""
var _drag: DragScroll = null


func _ready() -> void:
	_back_button.pressed.connect(func() -> void: back_pressed.emit())
	_action.pressed.connect(_on_action_pressed)
	# The purchase has its own cue (`coin`), an equip its own tap: no second ui_tap.
	_action.set_meta("silent_tap", true)
	_strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	# A finger moves a pixel or two during a tap: a swipe starts only past 40 px, so a
	# short tap on a card is never taken for the start of a swipe.
	_strip.scroll_deadzone = UiTokens.AQUA_SWIPE_DEADZONE
	# The cards are buttons: they let the drag through (`SkinCard`) and the strip
	# scrolls it itself, 1:1 with a glide (SOU-218).
	_drag = DragScroll.attach(_strip)


## Binds the screen to the economy that owns the coins and the save. `settings`
## gates the sounds (the Sound switch); it defaults to the shared one.
func setup(economy: Economy, settings: SettingsStore = null) -> void:
	_economy = economy
	_settings = settings if settings != null else SettingsStore.shared()
	_sound = SoundStub.new(_settings)
	_skins = Skins.new(economy.store)


## The rules this screen shows (the `Skins` of its economy's progress).
func rules() -> Skins:
	return _skins


func sound() -> SoundStub:
	return _sound


## Opens the screen (3.2): the earned skins unlocked since it was last opened are
## marked seen (the menu's gold dot goes out) and keep their "New" mark here; the
## first chip is selected, showing the equipped card of its category.
func open() -> void:
	if _skins == null:
		return
	_fresh = _skins.open_screen()
	_pill.show_balance(_economy.coins())
	super.open()
	_preview.setup(_skins)
	_build_chips()
	select_category(_chip_categories[0] if not _chip_categories.is_empty() else "")


## Leaving the screen changes nothing (6.2 step 1): a skin selected but not
## equipped is simply forgotten. The preview frees its pool.
func close() -> void:
	_preview.release()
	_selected = ""
	if _drag != null:
		_drag.stop()
	super.close()


# --- Chips and cards ------------------------------------------------------------------

func _build_chips() -> void:
	for button: Button in _chip_buttons:
		_chips.remove_child(button)
		button.queue_free()
	_chip_buttons.clear()
	_chip_categories = _skins.categories()
	var scene: PackedScene = load(ICON_BUTTON_SCENE) as PackedScene
	var group: ButtonGroup = ButtonGroup.new()
	for index: int in range(_chip_categories.size()):
		var category: String = _chip_categories[index]
		var button: Button = scene.instantiate() as Button
		button.name = "Chip%d" % index
		button.custom_minimum_size = Vector2.ONE * float(UiTokens.SKIN_CHIP)
		button.toggle_mode = true
		button.button_group = group
		button.add_theme_constant_override("icon_max_width", UiTokens.SKIN_CHIP_ICON)
		var icon_path: String = str(CHIP_ICONS.get(category, ""))
		if not icon_path.is_empty():
			button.icon = load(icon_path) as Texture2D
		button.tooltip_text = str(CHIP_NAMES.get(category, category))
		button.focus_mode = Control.FOCUS_ALL
		button.pressed.connect(_on_chip_pressed.bind(category))
		_chips.add_child(button)
		UiMotion.wire_button(button)
		_chip_buttons.append(button)


func _on_chip_pressed(category: String) -> void:
	select_category(category)
	_cue(CUE_TAP)


## Shows the cards of `category` and selects the one equipped now (its preview
## shows at once). The chip is remembered while the screen is open.
func select_category(category: String) -> void:
	if _skins == null or not _chip_categories.has(category):
		return
	_category = category
	for position: int in range(_chip_buttons.size()):
		_chip_buttons[position].set_pressed_no_signal(_chip_categories[position] == category)
	for card: SkinCard in _card_nodes:
		_cards.remove_child(card)
		card.queue_free()
	_card_nodes.clear()
	for skin_id: String in _skins.cards(category):
		var card: SkinCard = SkinCard.new()
		card.name = "Card_%s" % skin_id
		card.skin_id = skin_id
		card.pressed.connect(_on_card_pressed.bind(skin_id))
		_cards.add_child(card)
		_card_nodes.append(card)
	_drag.stop()
	_strip.scroll_horizontal = 0
	select_skin(_skins.equipped(category))


func current_category() -> String:
	return _category


## A tap on a card (6.1): selects it and shows it in the preview. **Never buys and
## never equips** (AC-6).
func _on_card_pressed(skin_id: String) -> void:
	select_skin(skin_id)
	_cue(CUE_TAP)


## Selects `skin_id` (a card of the current chip): the preview shows it, its "New"
## mark clears and the action button reads its state.
func select_skin(skin_id: String) -> void:
	if _skins == null or not _skins.cards(_category).has(skin_id):
		return
	_selected = skin_id
	_fresh.erase(skin_id)
	_preview.show_skin(skin_id)
	_refresh()
	skin_selected.emit(skin_id)


func selected_skin() -> String:
	return _selected


## Both the cards and the action button follow what `Skins` says now.
func _refresh() -> void:
	for card: SkinCard in _card_nodes:
		card.show_skin(_skins, card.skin_id, card.skin_id == _selected, _fresh.has(card.skin_id))
	_update_action()


func _update_action() -> void:
	if _selected.is_empty():
		return
	_action.show_action(_skins.action_for(_selected), _skins.price(_selected), _skins.catalog.unlock_text(_selected))


# --- The action button (6.2) -----------------------------------------------------------

func _on_action_pressed() -> void:
	if _selected.is_empty():
		return
	if _skins.action_for(_selected) == Skins.Action.CANT_AFFORD:
		# 6.2 step 3: the toast and the pill shake; nothing is spent.
		show_message(MESSAGE_SHORT)
		_shake_pill()
		return
	var coins_before: int = _economy.coins()
	var result: Skins.Result = _skins.press_action(_selected)
	match result:
		Skins.Result.BOUGHT:
			_pay(coins_before)
			_cue(CUE_COIN, PITCH_PURCHASE)
			UiMotion.pop(_preview)
		Skins.Result.EQUIPPED:
			_cue(CUE_TAP, PITCH_EQUIP)
	_refresh()
	action_done.emit(_selected, result)


## The coin pill counts down to the new balance in 0.3 s (AC-16).
func _pay(coins_before: int) -> void:
	if _economy.coins() != coins_before:
		_pill.count_to(_economy.coins(), UiTokens.COIN_PURCHASE_COUNT_S)


## The one-line message toast of 4.4, reused ("Not enough coins").
func show_message(text: String) -> void:
	_last_message = text
	var toast: MessageToast = MessageToast.new()
	toast.setup(text)
	toast.play(_toast_layer, CurrentView.system_reduce_motion())


func last_message() -> String:
	return _last_message


func _shake_pill() -> void:
	if _pill_tween != null and _pill_tween.is_valid():
		_pill_tween.kill()
	_pill.position.x = 0.0
	var step: float = UiTokens.SHOP_SHAKE_S / 4.0
	_pill_tween = create_tween()
	_pill_tween.tween_property(_pill, "position:x", UiTokens.SHOP_SHAKE_PX, step)
	_pill_tween.tween_property(_pill, "position:x", -UiTokens.SHOP_SHAKE_PX, step * 2.0)
	_pill_tween.tween_property(_pill, "position:x", 0.0, step)


func is_pill_shaking() -> bool:
	return _pill_tween != null and _pill_tween.is_valid()


## Android Back (and Esc): one press, one step, back to the menu (3.3).
func step_back() -> bool:
	back_pressed.emit()
	return true


func _cue(cue: String, pitch: float = 1.0) -> void:
	if _sound != null:
		_sound.play(cue, pitch)


# --- Read-outs ---------------------------------------------------------------------------

func coin_pill() -> CoinPill:
	return _pill


func back_button() -> Button:
	return _back_button


func action_button() -> SkinActionButton:
	return _action


func preview() -> SkinPreview:
	return _preview


func strip() -> ScrollContainer:
	return _strip


func strip_drag() -> DragScroll:
	return _drag


func chips_row() -> HBoxContainer:
	return _chips


func chip_buttons() -> Array[Button]:
	return _chip_buttons


func cards() -> Array[SkinCard]:
	return _card_nodes


func card_for(skin_id: String) -> SkinCard:
	for card: SkinCard in _card_nodes:
		if card.skin_id == skin_id:
			return card
	return null


func pill_holder() -> Control:
	return _pill_holder
