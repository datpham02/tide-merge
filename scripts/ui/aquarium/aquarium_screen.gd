class_name AquariumScreen
extends UiScreen
## My Aquarium (m4-design.md 4): the header with the title and the coin pill, the
## tank, six tab chips, the strip of cards and the bottom bar (Back, or Put away and
## Done while an item is selected). It is a screen like the Shop: no game, no clock,
## no log line; it paints its own ocean so it covers the menu beneath it. `UiRoot`
## opens it from the menu and returns to the menu when `back_pressed` is emitted.
##
## The rules are `Aquarium`; the tank is `AquariumTank`; a card is `DecorCard`. This
## script wires them: a tap on a card does what `Aquarium.tap_card` says and the
## screen shows it (pop-in, coin count-down, shake, toast) and plays the cues of
## docs/audio/m4-audio-spec.md through the `SoundStub` (`decor_place` on a place, a
## buy and, at pitch 0.9, after a drag; `drop_swap` at 1.1 on a put away; `ui_tap`
## on a backdrop and on a resident; `coin` at 1.25 on a purchase).

signal back_pressed
## A tap on a card bought, placed or took away something (the cards are refreshed).
signal card_tapped(item_id: String, tap: Aquarium.Tap)

const CUE_DECOR_PLACE: String = "decor_place"
const CUE_PUT_AWAY: String = SoundStub.CUE_DROP_SWAP
const CUE_COIN: String = SoundStub.CUE_COIN
const CUE_TAP: String = SoundStub.CUE_UI_TAP
const PITCH_PLACE: float = 1.0
const PITCH_DROP: float = 0.9
const PITCH_PUT_AWAY: float = 1.1
const PITCH_PURCHASE: float = 1.25
const PITCH_RESIDENT_BASE: float = 1.0
const PITCH_RESIDENT_PER_SIZE: float = 0.04
const TAB_ICONS: Dictionary = {
	"plants": "res://assets/ui/art/m4/tab_plants.png",
	"coral": "res://assets/ui/art/m4/tab_coral.png",
	"shells_rocks": "res://assets/ui/art/m4/tab_shells.png",
	"fun": "res://assets/ui/art/m4/tab_fun.png",
	"backdrops": "res://assets/ui/art/m4/tab_backdrops.png",
	"trophies": "res://assets/ui/art/m4/tab_trophies.png",
}
const MESSAGE_FULL: String = "Tank is full"
const ICON_BUTTON_SCENE: String = "res://scenes/ui/components/icon_button.tscn"

@onready var _pill: CoinPill = %CoinPill
@onready var _tank: AquariumTank = %Tank
@onready var _tabs: HBoxContainer = %Tabs
@onready var _strip: ScrollContainer = %Strip
@onready var _cards: HBoxContainer = %Cards
@onready var _back_button: Button = %BackButton
@onready var _put_away_button: Button = %PutAwayButton
@onready var _done_button: Button = %DoneButton
@onready var _toast_layer: Control = %ToastLayer

var _economy: Economy = null
var _rules: Aquarium = null
var _settings: SettingsStore = null
var _sound: SoundStub = null
var _tab_buttons: Array[Button] = []
var _tab: int = 0
var _card_nodes: Array[DecorCard] = []
var _drag: DragScroll = null


func _ready() -> void:
	_back_button.pressed.connect(func() -> void: back_pressed.emit())
	_done_button.pressed.connect(_on_done_pressed)
	_put_away_button.pressed.connect(_on_put_away_pressed)
	_put_away_button.set_meta("silent_tap", true)
	_strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	# A finger always moves a pixel or two during a tap. With a dead zone of 0 the strip
	# took that jitter for the start of a swipe and cancelled the card's press (a short
	# tap on a decor card did nothing on a phone). A swipe still starts past 40 px.
	_strip.scroll_deadzone = UiTokens.AQUA_SWIPE_DEADZONE
	# Finger drag scrolling (SOU-219): the cards pass the drag to the strip, the
	# content follows the finger 1:1 and glides per drawn frame.
	_drag = DragScroll.attach(_strip)
	_tank.selection_changed.connect(_on_selection_changed)
	_tank.item_dropped.connect(_on_item_dropped)
	_tank.resident_tapped.connect(_on_resident_tapped)
	_show_bar()


## Binds the screen to the economy that owns the coins and the save. `settings`
## gates the sounds (the Sound switch); it defaults to the shared one.
func setup(economy: Economy, settings: SettingsStore = null) -> void:
	_economy = economy
	_settings = settings if settings != null else SettingsStore.shared()
	_sound = SoundStub.new(_settings)
	_rules = Aquarium.new(economy)


## The rules this screen shows (the `Aquarium` of its economy).
func rules() -> Aquarium:
	return _rules


func sound() -> SoundStub:
	return _sound


func tank() -> AquariumTank:
	return _tank


## Opens the screen: an earned trophy that was never placed goes on the sand now
## (2.5, no cue), the tab is the first, the balance shows without a count-up.
func open() -> void:
	if _rules == null:
		return
	_rules.place_new_trophies()
	_tank.reduce_motion = CurrentView.system_reduce_motion()
	_pill.show_balance(_economy.coins())
	super.open()
	_tank.setup(_rules)
	_build_tabs()
	select_tab(0)
	_show_bar()


## Leaving the screen is a write (8.1): the tab and everything placed are saved.
func close() -> void:
	if _rules != null and visible:
		_tank.deselect()
		_economy.store.aquarium_tab = _tab
		_economy.store.save()
	super.close()


# --- Tabs and cards ----------------------------------------------------------------------

func _build_tabs() -> void:
	for button: Button in _tab_buttons:
		_tabs.remove_child(button)
		button.queue_free()
	_tab_buttons.clear()
	var scene: PackedScene = load(ICON_BUTTON_SCENE) as PackedScene
	var group: ButtonGroup = ButtonGroup.new()
	var tabs: Array[Dictionary] = _rules.groups()
	for index: int in range(tabs.size()):
		var button: Button = scene.instantiate() as Button
		button.name = "Tab%d" % index
		button.custom_minimum_size = Vector2.ONE * float(UiTokens.AQUA_TAB)
		button.toggle_mode = true
		button.button_group = group
		button.add_theme_constant_override("icon_max_width", UiTokens.AQUA_TAB_ICON)
		var icon_path: String = String(TAB_ICONS.get(String(tabs[index]["id"]), ""))
		if not icon_path.is_empty():
			button.icon = load(icon_path) as Texture2D
		button.tooltip_text = String(tabs[index]["name"])
		button.focus_mode = Control.FOCUS_ALL
		button.pressed.connect(_on_tab_pressed.bind(index))
		_tabs.add_child(button)
		UiMotion.wire_button(button)
		_tab_buttons.append(button)


func _on_tab_pressed(index: int) -> void:
	select_tab(index)
	_cue(CUE_TAP)


## Shows the cards of tab `index` (0 to 5) and remembers it while the screen is open.
func select_tab(index: int) -> void:
	var tabs: Array[Dictionary] = _rules.groups()
	if tabs.is_empty():
		return
	_tab = clampi(index, 0, tabs.size() - 1)
	_economy.store.aquarium_tab = _tab
	for position: int in range(_tab_buttons.size()):
		_tab_buttons[position].set_pressed_no_signal(position == _tab)
	for card: DecorCard in _card_nodes:
		_cards.remove_child(card)
		card.queue_free()
	_card_nodes.clear()
	for item_id: String in _rules.cards_in_group(String(tabs[_tab]["id"])):
		var card: DecorCard = DecorCard.new()
		card.name = "Card_%s" % item_id
		card.pressed.connect(_on_card_pressed.bind(item_id))
		_cards.add_child(card)
		card.show_item(_rules, item_id)
		_card_nodes.append(card)
	_drag.stop()
	_strip.scroll_horizontal = 0


func current_tab() -> int:
	return _tab


func _refresh_cards() -> void:
	for card: DecorCard in _card_nodes:
		card.show_item(_rules, card.item_id)


func card_for(item_id: String) -> DecorCard:
	for card: DecorCard in _card_nodes:
		if card.item_id == item_id:
			return card
	return null


func cards() -> Array[DecorCard]:
	return _card_nodes


func tab_buttons() -> Array[Button]:
	return _tab_buttons


# --- A tap on a card (2.6, 4.2, 4.3) --------------------------------------------------------

func _on_card_pressed(item_id: String) -> void:
	var before: int = _economy.coins()
	var result: Dictionary = _rules.tap_card(item_id)
	var tap: Aquarium.Tap = int(result["tap"]) as Aquarium.Tap
	var index: int = int(result["index"])
	var card: DecorCard = card_for(item_id)
	match tap:
		Aquarium.Tap.BOUGHT_AND_PLACED:
			_tank.refresh()
			_tank.select(index)
			_tank.pop(index)
			_pay(before)
			_cue(CUE_DECOR_PLACE, PITCH_PLACE)
			_cue(CUE_COIN, PITCH_PURCHASE)
		Aquarium.Tap.PLACED, Aquarium.Tap.TROPHY_PLACED:
			_tank.refresh()
			_tank.select(index)
			_tank.pop(index)
			_cue(CUE_DECOR_PLACE, PITCH_PLACE)
		Aquarium.Tap.TROPHY_PUT_AWAY:
			_tank.deselect()
			_tank.refresh()
			_cue(CUE_PUT_AWAY, PITCH_PUT_AWAY)
		Aquarium.Tap.BACKDROP_BOUGHT:
			_tank.deselect()
			_tank.set_backdrop(item_id)
			_pay(before)
			_cue(CUE_TAP, PITCH_PLACE)
			_cue(CUE_COIN, PITCH_PURCHASE)
		Aquarium.Tap.BACKDROP_SET:
			_tank.deselect()
			_tank.set_backdrop(item_id)
			_cue(CUE_TAP, PITCH_PLACE)
		Aquarium.Tap.TOO_POOR, Aquarium.Tap.LOCKED:
			if card != null:
				card.shake()
		Aquarium.Tap.TANK_IS_FULL:
			_tank.shake()
			show_message(MESSAGE_FULL)
	_refresh_cards()
	card_tapped.emit(item_id, tap)


## The coin pill counts down to the new balance in 0.3 s (11.1).
func _pay(coins_before: int) -> void:
	if _economy.coins() != coins_before:
		_pill.count_to(_economy.coins(), UiTokens.COIN_PURCHASE_COUNT_S)


## The one-line message toast (4.4): the book toast's place and motion.
func show_message(text: String) -> void:
	var toast: MessageToast = MessageToast.new()
	toast.setup(text)
	toast.play(_toast_layer, CurrentView.system_reduce_motion())


# --- Tank events ------------------------------------------------------------------------------

func _on_item_dropped(_index: int) -> void:
	_cue(CUE_DECOR_PLACE, PITCH_DROP)


func _on_resident_tapped(creature_size: int) -> void:
	_cue(CUE_TAP, PITCH_RESIDENT_BASE + float(creature_size) * PITCH_RESIDENT_PER_SIZE)


func _on_selection_changed(_index: int) -> void:
	_show_bar()


## Back shows while nothing is selected; Put away and Done replace it while an item is.
func _show_bar() -> void:
	var selected: bool = _tank != null and _tank.selected_index() >= 0
	_back_button.visible = not selected
	_put_away_button.visible = selected
	_done_button.visible = selected


func _on_done_pressed() -> void:
	_tank.deselect()


func _on_put_away_pressed() -> void:
	if _tank.put_away_selected():
		_cue(CUE_PUT_AWAY, PITCH_PUT_AWAY)
		_refresh_cards()


## Android Back (and Esc): an item selected deselects (one step); otherwise the
## screen asks to close (4.5). Returns true: the press was taken.
func step_back() -> bool:
	if _tank.selected_index() >= 0:
		_tank.deselect()
		return true
	back_pressed.emit()
	return true


func _cue(cue: String, pitch: float = 1.0) -> void:
	if _sound != null:
		_sound.play(cue, pitch)


# --- Read-outs --------------------------------------------------------------------------------

func coin_pill() -> CoinPill:
	return _pill


func back_button() -> Button:
	return _back_button


func put_away_button() -> Button:
	return _put_away_button


func done_button() -> Button:
	return _done_button


func strip() -> ScrollContainer:
	return _strip


func strip_drag() -> DragScroll:
	return _drag


func tabs_row() -> HBoxContainer:
	return _tabs
