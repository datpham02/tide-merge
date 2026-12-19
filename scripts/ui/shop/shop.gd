class_name ShopScreen
extends UiScreen
## The Shop (docs/design/phase3-revamp/phase3-design.md part 6 and 8; m2-design.md 3.6
## and 8.3): the title ribbon and the coin pill, the daily chest strip in its own slot,
## three cards (Pop, Shrink, Wave now) and Back, over Home's deep water
## (`DeepBackdrop`). One tap on Buy buys through `Economy.buy`, with no confirm: the
## pill counts down in 0.3 s, the card bounces, the pip that turns on pops, the Buy
## button shows its new state at once. A tap that cannot buy (not enough coins,
## inventory full) shakes the button and changes nothing. Its backdrop covers the menu
## or Game Over beneath it. It never starts a game or a clock. `UiRoot` opens it and
## returns to the screen that opened it when `back_pressed` is emitted (Back, Android
## Back). There is no close button (phase3 README 4.2).
##
## Layout (6.1, 6.2): everything is placed from S_top = T + 24 and S_bot = H - B - 56,
## centred on cx with a 952 px content column. The stack (strip slot, three cards,
## Back: 1282 px) hangs from S_bot; the water above it is the backdrop. Sizes are
## `ShopTokens`.
##
## M4 daily chest (m4-design.md 6.7; SOU-180): the strip (`chest_strip`, the chest
## painted in its left cap, "Daily chest" and "Watch: +40 coins") sits in its slot
## directly above the cards, so the cards never move, and is drawn only while the Watch
## button is (the chest unclaimed today, an ad loaded, the global cap not reached). A
## granted chest's coins are already saved by `AdOffers` with the claim; the pill counts
## up with the `coin` steps of M2 9.1, the chest bounces once and the strip goes until
## the next day.
##
## Board on SOU-238: the strip is one piece. Its Watch button (`ShopChestButton`) is one
## gold `home_play` button with the play icon, "+40" and the coin, sitting straight on
## the strip's cream plate (no plate of its own under it); during the arm delay it is at
## 0.6 alpha as a whole and a shine crosses it when it arms. Its rules are WatchButton's.

signal back_pressed
## The daily chest was granted (its coins are saved).
signal chest_claimed(coins: int)
## A purchase went through (the pill and the card are already updated).
signal purchased(power_up: String, price: int)
## A tap on Buy that bought nothing (`Economy.BuyResult` other than OK).
signal buy_refused(power_up: String, result: Economy.BuyResult)

## The texts are as before; the icons are the Phase 3 card icons (the HUD keeps its own).
const POWER_UP_INFO: Array[Dictionary] = [
	{"id": ProgressStore.POWER_UP_POP, "name": "Pop", "effect": "Remove one piece.",
		"icon": "res://assets/ui/art/phase3/shop_icon_pop.png"},
	{"id": ProgressStore.POWER_UP_SHRINK, "name": "Shrink", "effect": "Make one piece smaller.",
		"icon": "res://assets/ui/art/phase3/shop_icon_shrink.png"},
	{"id": ProgressStore.POWER_UP_WAVE, "name": "Wave now", "effect": "Sweep the small ones away.",
		"icon": "res://assets/ui/art/phase3/shop_icon_wave.png"},
]
const STRIP_ART: Texture2D = preload("res://assets/ui/art/phase3/chest_strip.png")

@onready var _backdrop: DeepBackdrop = %Backdrop
@onready var _layout: Control = %Layout
@onready var _title: TextureRect = %Title
@onready var _title_text: Label = %TitleText
@onready var _pill: CoinPill = %CoinPill
@onready var _back_button: Button = %BackButton
@onready var _panel: Control = %Panel
@onready var _cards: Array[ShopCard] = [%PopCard, %ShrinkCard, %WaveCard]
@onready var _chest_strip: Control = %ChestStrip
@onready var _chest_plate: NinePatchRect = %Plate
@onready var _chest_icon: TextureRect = %ChestIcon
@onready var _chest_title: Label = %ChestTitle
@onready var _chest_button: ShopChestButton = %ChestButton

var _economy: Economy = null
var _chest_tween: Tween = null
var _chest_cue_tween: Tween = null
var _reduce_motion: bool = false


func _ready() -> void:
	edge_top = ShopTokens.EDGE_TOP
	edge_bottom = ShopTokens.EDGE_BOTTOM
	_layout.resized.connect(_apply_layout)
	# The bounce copies the chest painted in the strip's left cap (one chest on screen).
	var chest: AtlasTexture = AtlasTexture.new()
	chest.atlas = STRIP_ART
	chest.region = ShopTokens.STRIP_CHEST
	_chest_icon.texture = chest
	_chest_strip.visible = false
	_chest_button.offer_settled.connect(func(drawn: bool) -> void: _chest_strip.visible = drawn)
	_chest_button.rewarded.connect(_on_chest_rewarded)
	for index: int in range(_cards.size()):
		var info: Dictionary = POWER_UP_INFO[index]
		_cards[index].setup(String(info["id"]), String(info["name"]), String(info["effect"]), load(String(info["icon"])) as Texture2D)
		_cards[index].buy_pressed.connect(_on_buy_pressed)
	_back_button.pressed.connect(func() -> void: back_pressed.emit())
	_refresh_cards()
	_apply_layout()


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
		_reduce_motion = CurrentView.system_reduce_motion()
		_kill_chest_tweens()
		_chest_strip.visible = false
		_chest_strip.modulate.a = 1.0
		_chest_button.reduce_motion = _reduce_motion
		_chest_button.begin()
	_apply_layout()
	_backdrop.set_reduce_motion(_reduce_motion)


## Every tween of the screen ends; the rays stand.
func close() -> void:
	_kill_chest_tweens()
	if _chest_button != null:
		_chest_button.end()
		_chest_strip.visible = false
	for card: ShopCard in _cards:
		card.stop_motion()
	super.close()
	if _backdrop != null:
		_backdrop.stop_motion()


## Reduce Motion for this screen (the rays and the pip pop): the screen reads the
## system setting on opening; a check may set it after.
func set_reduce_motion(on: bool) -> void:
	_reduce_motion = on
	_backdrop.set_reduce_motion(on)
	_chest_button.reduce_motion = on


func reduce_motion() -> bool:
	return _reduce_motion


# --- Layout (6.1, 6.2) ---------------------------------------------------------------------

## The rectangles of 6.1 in the layout's coordinates (y 0 is S_top, the layout's height
## is S_bot - S_top), for a layout of `width` x `height`. By name: title, pill, strip,
## card0, card1, card2, back.
static func layout_rects(width: float, height: float) -> Dictionary:
	var cx: float = width * 0.5
	var left: float = cx - ShopTokens.CONTENT_WIDTH * 0.5
	var pill: Vector2 = ShopTokens.PILL_SIZE
	var rects: Dictionary = {
		"title": Rect2(cx - ShopTokens.TITLE_LEFT_FROM_CX, 0.0, ShopTokens.TITLE_BOX.x, ShopTokens.TITLE_BOX.y),
		"pill": Rect2(cx + ShopTokens.PILL_RIGHT_FROM_CX - pill.x, ShopTokens.PILL_CENTRE_Y - pill.y * 0.5, pill.x, pill.y),
		"strip": Rect2(Vector2(left, height - ShopTokens.STRIP_TOP_FROM_SBOT), ShopTokens.STRIP_SIZE),
		"back": Rect2(Vector2(left, height - ShopTokens.BACK_SIZE.y), ShopTokens.BACK_SIZE),
	}
	for index: int in range(ShopTokens.CARD_TOPS_FROM_SBOT.size()):
		rects["card%d" % index] = Rect2(Vector2(left, height - ShopTokens.CARD_TOPS_FROM_SBOT[index]), ShopTokens.CARD_SIZE)
	return rects


func _apply_layout() -> void:
	if _layout == null or _layout.size.x < 1.0:
		return
	var rects: Dictionary = layout_rects(_layout.size.x, _layout.size.y)
	_place_title(rects["title"] as Rect2)
	_put(_pill, rects["pill"] as Rect2)
	_put(_chest_strip, rects["strip"] as Rect2)
	_place_strip()
	var first: Rect2 = rects["card0"] as Rect2
	var last: Rect2 = rects["card%d" % (_cards.size() - 1)] as Rect2
	_put(_panel, Rect2(first.position, Vector2(first.size.x, last.end.y - first.position.y)))
	for index: int in range(_cards.size()):
		var card: Rect2 = rects["card%d" % index] as Rect2
		_put(_cards[index], Rect2(card.position - first.position, card.size))
	_put(_back_button, rects["back"] as Rect2)


func _put(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


## The ribbon as on the Skins screen: aspect kept in its 560 x 120 box, left-aligned; the
## title between the two stars with 14 px to each, 46 shrinking in steps of 2 (the
## Aquarium's Board rule), placed again after its font size changed.
func _place_title(box: Rect2) -> void:
	var file: Vector2 = AquariumTokens.RIBBON_FILE
	var factor: float = minf(box.size.x / file.x, box.size.y / file.y)
	var drawn: Vector2 = file * factor
	_title.stretch_mode = TextureRect.STRETCH_SCALE
	_title.position = Vector2(box.position.x, box.position.y + (box.size.y - drawn.y) * 0.5)
	_title.size = drawn
	var left: float = AquariumTokens.RIBBON_STAR_LEFT_END * factor + AquariumTokens.TITLE_STAR_GAP
	var right: float = AquariumTokens.RIBBON_STAR_RIGHT_START * factor - AquariumTokens.TITLE_STAR_GAP
	var outline: float = float(AquariumTokens.TITLE_OUTLINE)
	var band: float = right - left - outline
	var font: Font = _title_text.get_theme_font("font")
	var font_size: int = AquariumTokens.TITLE_FONT
	while font_size > AquariumTokens.TITLE_FONT_MIN and font.get_string_size(_title_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x > band:
		font_size -= 2
	_title_text.add_theme_font_size_override("font_size", font_size)
	_title_text.add_theme_constant_override("outline_size", AquariumTokens.TITLE_OUTLINE)
	_title_text.reset_size()
	var words: Vector2 = _title_text.get_combined_minimum_size()
	var width: float = font.get_string_size(_title_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x + outline
	_title_text.size = Vector2(maxf(width, words.x), words.y)
	_title_text.position = Vector2((left + right - _title_text.size.x) * 0.5, AquariumTokens.RIBBON_TEXT_Y * factor - words.y * 0.5)


## 6.3 inside the strip: the plate drawn at the file's height and scaled to 150 (the
## chest painted in its left cap keeps its shape); the Watch button 520 x 136, right at
## 952 - 8, centred; "Daily chest" 44 navy from the cream plate's left + 16, shrinking in
## steps of 2 to 36 to keep 12 px to the button, placed again after its size changed.
func _place_strip() -> void:
	var strip: Vector2 = ShopTokens.STRIP_SIZE
	var factor: float = strip.y / ShopTokens.STRIP_FILE_HEIGHT
	_chest_plate.scale = Vector2.ONE * factor
	_chest_plate.position = Vector2.ZERO
	_chest_plate.size = Vector2(strip.x / factor, ShopTokens.STRIP_FILE_HEIGHT)
	var chest: Rect2 = ShopTokens.STRIP_CHEST
	_chest_icon.position = chest.position * factor
	_chest_icon.size = chest.size * factor
	_chest_icon.pivot_offset = _chest_icon.size * 0.5
	var watch: Vector2 = ShopTokens.WATCH_SIZE
	_chest_button.custom_minimum_size = watch
	_chest_button.position = Vector2(strip.x - ShopTokens.WATCH_RIGHT_INSET - watch.x, (strip.y - watch.y) * 0.5)
	_chest_button.size = watch
	var left: float = ShopTokens.STRIP_CREAM_LEFT * factor + ShopTokens.STRIP_TEXT_PAD
	var room: float = _chest_button.position.x - ShopTokens.STRIP_TITLE_GAP - left
	var font: Font = _chest_title.get_theme_font("font")
	var font_size: int = ShopTokens.STRIP_TITLE_FONT
	while font_size > ShopTokens.STRIP_TITLE_FONT_MIN and font.get_string_size(_chest_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x > room:
		font_size -= 2
	_chest_title.add_theme_font_size_override("font_size", font_size)
	_chest_title.reset_size()
	var title: Vector2 = _chest_title.get_combined_minimum_size()
	_chest_title.size = title
	_chest_title.position = Vector2(left, (strip.y - title.y) * 0.5)


## S_top and S_bot in this screen's coordinates.
func s_top() -> float:
	return _layout.position.y + (_safe as Control).position.y


func s_bot() -> float:
	return s_top() + _layout.size.y


# --- Daily chest (m4 6.7) ------------------------------------------------------

func chest_strip() -> Control:
	return _chest_strip


## The strip's Watch button: one gold button in Home's style (`ShopChestButton`, SOU-238).
func chest_button() -> ShopChestButton:
	return _chest_button


func chest_title() -> Label:
	return _chest_title


func chest_plate() -> NinePatchRect:
	return _chest_plate


## The chest's bounce copy (shown only while it bounces, over the painted chest).
func chest_icon() -> TextureRect:
	return _chest_icon


## True while the chest strip is on screen.
func chest_visible() -> bool:
	return _chest_strip.visible and _chest_strip.is_visible_in_tree()


func is_chest_bouncing() -> bool:
	return _chest_tween != null and _chest_tween.is_valid()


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
	_chest_icon.visible = true
	_chest_tween = create_tween()
	_chest_tween.tween_property(_chest_icon, "scale", Vector2.ONE * UiTokens.COIN_ICON_BOUNCE, UiTokens.COIN_ICON_BOUNCE_S * 0.5)
	_chest_tween.tween_property(_chest_icon, "scale", Vector2.ONE, UiTokens.COIN_ICON_BOUNCE_S * 0.5)
	_chest_tween.tween_callback(func() -> void: _chest_icon.visible = false)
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
		_chest_icon.visible = false


# --- Cards and buying (6.4, 6.5) ---------------------------------------------------------------

## Re-reads the economy: the cards' counts and Buy states, and the pill.
func refresh() -> void:
	_refresh_cards()
	if _economy != null:
		_pill.show_balance(_economy.coins())


## The states are shown on opening and after every purchase, before any tap (6.5).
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
	var owned_before: int = _economy.owned(power_up)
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
		if not _reduce_motion:
			card.pop_pip(owned_before)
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


## The box of the three cards (card 1's top to card 3's bottom).
func cards_panel() -> Control:
	return _panel


func title_ribbon() -> TextureRect:
	return _title


func title_label() -> Label:
	return _title_text


func backdrop() -> DeepBackdrop:
	return _backdrop


## Every looping tween of the screen (the rays), for the hidden-screen checks.
func looping_tweens() -> Array[Tween]:
	return _backdrop.looping_tweens()
