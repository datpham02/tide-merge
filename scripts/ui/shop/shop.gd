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
##
## M4 daily chest (m4-design.md 6.7; SOU-180): a 952 × 150 strip under the top
## row, above the panel, in the band that is otherwise empty, so the three
## cards never move. It shows the chest, "Daily chest" and "Watch: +40 coins",
## and is drawn only while the Watch button is (the chest unclaimed today, an ad
## loaded, the global cap not reached). A granted chest's coins are already
## saved by `AdOffers` with the claim; the pill counts up with the `coin` steps
## of M2 9.1, the chest bounces once and the strip goes until the next day.

signal back_pressed
## The daily chest was granted (its coins are saved).
signal chest_claimed(coins: int)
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
@onready var _chest_strip: Control = %ChestStrip
@onready var _chest_icon: TextureRect = %ChestIcon
@onready var _chest_button: WatchButton = %ChestButton

var _economy: Economy = null
var _chest_tween: Tween = null
var _chest_cue_tween: Tween = null


func _ready() -> void:
	_chest_strip.visible = false
	_chest_button.offer_settled.connect(func(drawn: bool) -> void: _chest_strip.visible = drawn)
	_chest_button.rewarded.connect(_on_chest_rewarded)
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
	var was_open: bool = visible
	super.open()
	if not was_open:
		_kill_chest_tweens()
		_chest_strip.visible = false
		_chest_strip.modulate.a = 1.0
		_chest_button.begin()


func close() -> void:
	_kill_chest_tweens()
	if _chest_button != null:
		_chest_button.end()
		_chest_strip.visible = false
	super.close()


# --- Daily chest (m4 6.7) ------------------------------------------------------

func chest_strip() -> Control:
	return _chest_strip


func chest_button() -> WatchButton:
	return _chest_button


## True while the chest strip is on screen.
func chest_visible() -> bool:
	return _chest_strip.visible and _chest_strip.is_visible_in_tree()


func _on_chest_rewarded(_placement: String) -> void:
	var coins: int = _economy.balance.get_int("chest_coins") if _economy != null else 0
	_chest_button.end()
	_refresh_cards()
	var seconds: float = GameOverScreen.countup_seconds(coins, _economy.balance if _economy != null else Balance.load_default())
	if _economy != null:
		_pill.count_to(_economy.coins(), seconds)
	_play_countup_cues(coins, seconds)
	_kill_chest_tween()
	_chest_icon.pivot_offset = _chest_icon.size * 0.5
	_chest_tween = create_tween()
	_chest_tween.tween_property(_chest_icon, "scale", Vector2.ONE * UiTokens.COIN_ICON_BOUNCE, UiTokens.COIN_ICON_BOUNCE_S * 0.5)
	_chest_tween.tween_property(_chest_icon, "scale", Vector2.ONE, UiTokens.COIN_ICON_BOUNCE_S * 0.5)
	_chest_tween.tween_property(_chest_strip, "modulate:a", 0.0, UiTokens.COIN_ICON_BOUNCE_S)
	_chest_tween.tween_callback(func() -> void:
		_chest_strip.visible = false
		_chest_strip.modulate.a = 1.0)
	chest_claimed.emit(coins)


## The `coin` steps of the M2 9.1 count-up: up to `coin_countup_steps`, pitch
## 1.0 rising to 1.5, spread over the count-up.
func _play_countup_cues(coins: int, seconds: float) -> void:
	var tunables: Balance = _economy.balance if _economy != null else Balance.load_default()
	var steps: int = mini(coins, tunables.get_int("coin_countup_steps"))
	if steps <= 0:
		return
	var audio: AudioDirector = get_node_or_null("/root/Audio") as AudioDirector
	if _chest_cue_tween != null and _chest_cue_tween.is_valid():
		_chest_cue_tween.kill()
	_chest_cue_tween = create_tween()
	for index: int in steps:
		_chest_cue_tween.tween_interval(seconds / float(steps))
		var pitch: float = GameOverScreen.COIN_PITCH_FROM
		if steps > 1:
			pitch = lerpf(GameOverScreen.COIN_PITCH_FROM, GameOverScreen.COIN_PITCH_TO, float(index) / float(steps - 1))
		_chest_cue_tween.tween_callback(func() -> void:
			if audio != null:
				audio.play_cue(AudioDirector.CUE_COIN, pitch))


func _kill_chest_tween() -> void:
	if _chest_tween != null and _chest_tween.is_valid():
		_chest_tween.kill()
	_chest_tween = null


func _kill_chest_tweens() -> void:
	_kill_chest_tween()
	if _chest_cue_tween != null and _chest_cue_tween.is_valid():
		_chest_cue_tween.kill()
	_chest_cue_tween = null
	if _chest_icon != null:
		_chest_icon.scale = Vector2.ONE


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
