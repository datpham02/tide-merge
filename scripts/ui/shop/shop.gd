class_name ShopScreen
extends UiScreen
## The Shop (m2-design.md 3.6 and 8.3): three cards (Pop, Shrink, Wave now), the
## coin pill at the top right, Back and a close button. One tap on Buy buys
## through `Economy.buy`, with no confirm: the pill counts down in 0.3 s, the
## card bounces, the owned count rises. A tap that cannot buy (not enough
## coins, inventory full) shakes the button and changes nothing. It paints its
## own ocean, so it covers the menu or Game Over beneath it. It never starts a
## game or a clock. `UiRoot` opens it and returns to the screen that opened it
## when `back_pressed` is emitted (Back, the close button, Android Back).

signal back_pressed
## A purchase went through (the pill and the card are already updated).
signal purchased(power_up: String, price: int)
## A tap on Buy that bought nothing (`Economy.BuyResult` other than OK).
signal buy_refused(power_up: String, result: Economy.BuyResult)

const POWER_UP_INFO: Array[Dictionary] = [
	{"id": ProgressStore.POWER_UP_POP, "name": "Pop", "effect": "Remove one piece.",
		"icon": "res://assets/ui/icons/powerups/powerup_pop.svg"},
	{"id": ProgressStore.POWER_UP_SHRINK, "name": "Shrink", "effect": "Make one piece smaller.",
		"icon": "res://assets/ui/icons/powerups/powerup_shrink.svg"},
	{"id": ProgressStore.POWER_UP_WAVE, "name": "Wave now", "effect": "Sweep the small ones away.",
		"icon": "res://assets/ui/icons/powerups/powerup_wave.svg"},
]

@onready var _pill: CoinPill = %CoinPill
@onready var _back_button: Button = %BackButton
@onready var _close_button: Button = %CloseButton
@onready var _cards: Array[ShopCard] = [%PopCard, %ShrinkCard, %WaveCard]

var _economy: Economy = null


func _ready() -> void:
	for index: int in range(_cards.size()):
		var info: Dictionary = POWER_UP_INFO[index]
		_cards[index].setup(String(info["id"]), String(info["name"]), String(info["effect"]), load(String(info["icon"])) as Texture2D)
		_cards[index].buy_pressed.connect(_on_buy_pressed)
	_back_button.pressed.connect(func() -> void: back_pressed.emit())
	_close_button.pressed.connect(func() -> void: back_pressed.emit())
	_refresh_cards()


## Binds the Shop to the economy that owns the balance and the inventory.
func setup(economy: Economy) -> void:
	_economy = economy
	_refresh_cards()
	if is_node_ready():
		_pill.show_balance(_economy.coins())


## Shows the Shop with the current balance and counts (no count-up on opening).
func open() -> void:
	_refresh_cards()
	if _economy != null:
		_pill.show_balance(_economy.coins())
	super.open()


## Re-reads the economy: the cards' counts and Buy looks, and the pill.
func refresh() -> void:
	_refresh_cards()
	if _economy != null:
		_pill.show_balance(_economy.coins())


func _refresh_cards() -> void:
	if _economy == null or _cards.is_empty():
		return
	for card: ShopCard in _cards:
		card.show_state(_economy.owned(card.power_up), _economy.max_held(), _economy.price(card.power_up), _economy.can_buy(card.power_up))


func _on_buy_pressed(power_up: String) -> void:
	if _economy == null:
		return
	var card: ShopCard = card_for(power_up)
	var price: int = _economy.price(power_up)
	var result: Economy.BuyResult = _economy.buy(power_up)
	if result != Economy.BuyResult.OK:
		if card != null:
			card.shake_buy()
		buy_refused.emit(power_up, result)
		return
	_refresh_cards()
	_pill.count_to(_economy.coins(), UiTokens.COIN_PURCHASE_COUNT_S)
	if card != null:
		card.bounce()
	_play_purchase_cue()
	purchased.emit(power_up, price)


## The `coin` cue at pitch 1.25 (9.1). The cue file arrives with M2-13; until then
## the director has no such cue and plays nothing.
func _play_purchase_cue() -> void:
	var audio: AudioDirector = get_node_or_null("/root/Audio") as AudioDirector
	if audio != null and AudioDirector.CUES.has("coin"):
		audio.play_cue("coin", 1.25)


func card_for(power_up: String) -> ShopCard:
	for card: ShopCard in _cards:
		if card.power_up == power_up:
			return card
	return null


## The cards in on-screen order (Pop, Shrink, Wave now).
func cards() -> Array[ShopCard]:
	return _cards


func coin_pill() -> CoinPill:
	return _pill


func back_button() -> Button:
	return _back_button


func close_button() -> Button:
	return _close_button
