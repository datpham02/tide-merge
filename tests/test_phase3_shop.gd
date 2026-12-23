extends TestCase
## SOU-236: the Phase 3 Shop (docs/design/phase3-revamp/phase3-design.md part 6 and 8,
## R12 to R17, R27, R29, R31; the Board's notes on the Task win over the spec: the name,
## effect and owned line have floors of 52, 36 and 30 px, every Buy state shows its
## caption on the button, the strip only while the chest can be claimed). The layout at
## the four sizes with and without insets, the parts of every card, the Buy states before
## a tap, the owned pips, the chest strip's slot, the motion and the motion stopping while
## the screen is hidden, the old art gone and the render tool. Rectangles are the real
## `get_global_rect()` of the nodes after the screen opened and settled. Every save is a
## per-process test file.

const SHOP_SCENE: String = "res://scenes/ui/shop/shop.tscn"
const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]
const INSETS: Array[Vector2] = [Vector2.ZERO, Vector2(120.0, 60.0)]
const DAY: String = "2026-12-07"
const PLAY_ART: String = "res://assets/ui/art/home/home_play.png"
const HATCHED_ART: String = "res://assets/ui/art/phase2/card_plate_locked.png"
const CREAM_ART: String = "res://assets/ui/art/phase2/panel_cream.png"
const OWNED_ART: String = "res://assets/ui/art/phase2/state_owned.png"
const COIN_ART: String = "res://assets/ui/icons/m2/coin_small.svg"

var _progress_path: String = TestCase.unique_user_path("test_phase3_shop_progress.cfg")
var _settings_path: String = TestCase.unique_user_path("test_phase3_shop_settings.cfg")
var _shop: ShopScreen = null
var _ui: UiRoot = null
var _economy: Economy = null
var _stub: AdServiceDebugStub = null
var _original_size: Vector2i = Vector2i.ZERO


## These sample tweens over process frames (see TestCase.real_time_tests).
func real_time_tests() -> Array[String]:
	return [
		"test_r27_a_purchase_bounces_the_card_and_pops_the_new_pip",
		"test_r16_the_strip_is_drawn_in_its_slot_and_the_cards_never_move",
		"test_sou238_the_watch_button_reads_unarmed_and_armed_and_keeps_its_rules",
		"test_sou244_the_whole_strip_takes_the_tap_only_when_armed_and_shows_the_press",
	]


# --- Helpers -----------------------------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_settings_path))


func _make_economy(coins: int, balance: Balance = null) -> Economy:
	_remove_files()
	var tunables: Balance = balance if balance != null else Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(tunables, _progress_path)
	store.coins = coins
	store.save()
	var economy: Economy = Economy.new(store, tunables)
	economy.grant_start_inventory()
	return economy


## The ad stub on `mode` and the shared offers on `economy` (the chest strip reads them).
func _ads(economy: Economy, mode: AdServiceDebugStub.Mode) -> AdServiceDebugStub:
	var stub: AdServiceDebugStub = AdServiceDebugStub.new()
	stub.countdown_s = 0.3
	stub.set_mode(mode)
	AdService.set_shared(stub)
	var offers: AdOffers = AdOffers.new(stub, economy, economy.balance)
	offers.today_override = DAY
	AdOffers.set_shared(offers)
	return stub


## The Shop scene on its own with `coins`, no ad (no strip) unless a test switches the stub.
func _start(coins: int) -> ShopScreen:
	_economy = _make_economy(coins)
	_stub = _ads(_economy, AdServiceDebugStub.Mode.UNAVAILABLE)
	_original_size = tree().root.size
	_shop = (load(SHOP_SCENE) as PackedScene).instantiate() as ShopScreen
	tree().root.add_child(_shop)
	await tree().process_frame
	_shop.setup(_economy)
	return _shop


func _stop() -> bool:
	tree().root.size = _original_size
	if _shop != null:
		_shop.close()
		tree().root.remove_child(_shop)
		_shop.free()
		_shop = null
	if _ui != null:
		tree().root.remove_child(_ui)
		_ui.free()
		_ui = null
	AdService.set_shared(null)
	AdOffers.set_shared(null)
	_remove_files()
	return true


## The Shop at `size` with `insets`, opened (or kept open) and settled (the pop is over).
func _open_at(size: Vector2i, insets: Vector2) -> ShopScreen:
	tree().root.size = size
	await step_physics(4)
	_shop.set_insets(insets.x, insets.y)
	if not _shop.is_open():
		_shop.open()
	await tree().create_timer(UiMotion.POP_TIME + 0.16).timeout
	await tree().process_frame
	await tree().process_frame
	return _shop


func _tag(size: Vector2i, insets: Vector2) -> String:
	return "%dx%d T%d/B%d" % [size.x, size.y, int(insets.x), int(insets.y)]


func _near(actual: float, expected: float, tolerance: float = 2.0) -> bool:
	return absf(actual - expected) <= tolerance


## The control's rectangle at rest (a press or a bounce scales it about its pivot).
func _rect(control: Control) -> Rect2:
	var origin: Vector2 = control.get_global_transform().origin - control.pivot_offset * (Vector2.ONE - control.scale)
	return Rect2(origin, control.size)


## A card's part in the card's own coordinates (the card at rest).
func _local(card: Control, part: Control) -> Rect2:
	var rect: Rect2 = part.get_global_rect()
	return Rect2(rect.position - _rect(card).position, rect.size)


func _font(label: Label) -> int:
	return label.get_theme_font_size("font_size")


## The width of the label's text at its font size.
func _text_width(label: Label) -> float:
	return label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _font(label)).x


# --- R12, R13: the layout ------------------------------------------------------------------------

func test_r12_r13_every_rectangle_of_6_2_holds_at_the_eight_sizes_and_nothing_overlaps() -> bool:
	await _start(100)
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var shop: ShopScreen = await _open_at(size, insets)
			var tag: String = _tag(size, insets)
			var cx: float = float(size.x) * 0.5
			var s_top: float = insets.x + 24.0
			var s_bot: float = float(size.y) - insets.y - 56.0
			var title: Rect2 = _rect(shop.title_ribbon())
			var pill: Rect2 = _rect(shop.coin_pill())
			var strip: Rect2 = _rect(shop.chest_strip())
			var back: Rect2 = _rect(shop.back_button())
			assert_true(_near(title.position.x, cx - 500.0) and title.position.y >= s_top - 2.0 and title.end.y <= s_top + 122.0, "%s: the ribbon is in its box at cx - 500, S_top (%s)" % [tag, title])
			assert_true(_near(pill.end.x, cx + 500.0) and _near(pill.get_center().y, s_top + 60.0) and _near(pill.size.x, 400.0) and _near(pill.size.y, 96.0), "%s: the pill is 400 x 96 at cx + 500, centred on S_top + 60 (%s)" % [tag, pill])
			assert_true(_near(strip.position.x, cx - 476.0) and _near(strip.position.y, s_bot - 1282.0) and _near(strip.size.x, 952.0) and _near(strip.size.y, 150.0), "%s: the strip slot is 952 x 150 at S_bot - 1282 (%s)" % [tag, strip])
			var tops: Array[float] = [s_bot - 1108.0, s_bot - 784.0, s_bot - 460.0]
			var cards: Array[Rect2] = []
			for index: int in range(3):
				var card: Rect2 = _rect(shop.cards()[index])
				cards.append(card)
				assert_true(_near(card.position.x, cx - 476.0) and _near(card.position.y, tops[index]) and _near(card.size.x, 952.0) and _near(card.size.y, 300.0), "%s: card %d is 952 x 300 at S_bot - %d (%s)" % [tag, index + 1, int(s_bot - tops[index]), card])
			assert_true(_near(back.position.x, cx - 476.0) and _near(back.position.y, s_bot - 136.0) and _near(back.size.x, 952.0) and _near(back.size.y, 136.0), "%s: Back is 952 x 136 at S_bot - 136 (%s)" % [tag, back])
			assert_true(_near(back.end.y - strip.position.y, 1282.0), "%s: the stack is 1282 tall and ends at S_bot" % tag)
			var boxes: Array[Rect2] = [title, pill, strip, cards[0], cards[1], cards[2], back]
			var names: Array[String] = ["ribbon", "pill", "strip", "card 1", "card 2", "card 3", "Back"]
			for a: int in range(boxes.size()):
				for b: int in range(a + 1, boxes.size()):
					assert_true(not boxes[a].grow(-0.5).intersects(boxes[b].grow(-0.5)), "%s: %s and %s do not overlap" % [tag, names[a], names[b]])
			for index: int in range(3):
				var buy: Rect2 = _rect(shop.cards()[index].buy_button())
				assert_true(buy.get_center().y > float(size.y) * 0.30, "%s: card %d's Buy centre is below 0.30 H" % [tag, index + 1])
				assert_true(back.position.y >= buy.end.y, "%s: Back is the lowest control" % tag)
			assert_true(shop.find_children("*", "IconButton", true, false).is_empty() and not shop.has_method("close_button"), "%s: no close button" % tag)
	return _stop()


func test_r13_r14_the_parts_of_every_card_sit_in_their_boxes_at_the_eight_sizes() -> bool:
	await _start(100)
	_economy.store.power_ups["wave"] = 3
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var shop: ShopScreen = await _open_at(size, insets)
			shop.refresh()
			await tree().process_frame
			var tag: String = _tag(size, insets)
			for card: ShopCard in shop.cards():
				var label: String = "%s %s" % [tag, card.name_text()]
				var whole: Rect2 = Rect2(Vector2.ZERO, Vector2(952.0, 300.0))
				var icon: Rect2 = _local(card, card.icon())
				var name_box: Rect2 = _local(card, card.name_label())
				var effect: Rect2 = _local(card, card.effect_label())
				var word: Rect2 = _local(card, card.owned_word_label())
				var count: Rect2 = _local(card, card.count_label())
				var pips: Rect2 = _local(card, card.pips_box())
				var buy: Rect2 = _local(card, card.buy_button())
				assert_true(_near(icon.size.x, 160.0) and _near(icon.size.y, 160.0), "%s: the icon is 160 x 160 (%s)" % [label, icon])
				# The icon sits in the plate's round well (centre (108, 118) of the 240 tall file).
				assert_true(_near(icon.get_center().x, 135.0) and _near(icon.get_center().y, 147.5), "%s: the icon is centred on the well (%s)" % [label, icon.get_center()])
				assert_true(_near(buy.size.x, 260.0) and _near(buy.size.y, 136.0) and _near(buy.end.x, 920.0) and _near(buy.get_center().y, 150.0), "%s: Buy is 260 x 136, right 32, centred (%s)" % [label, buy])
				var parts: Array[Rect2] = [icon, name_box, effect, word, count, pips, buy]
				var part_names: Array[String] = ["icon", "name", "effect", "Owned", "count", "pips", "Buy"]
				for a: int in range(parts.size()):
					assert_true(whole.encloses(parts[a]), "%s: the %s lies inside the card (%s)" % [label, part_names[a], parts[a]])
					for b: int in range(a + 1, parts.size()):
						assert_true(not parts[a].grow(-0.5).intersects(parts[b].grow(-0.5)), "%s: the %s and the %s do not overlap" % [label, part_names[a], part_names[b]])
				# The text column: right of the well (x 235) and left of Buy.
				for text_part: Rect2 in [name_box, effect, word, count, pips]:
					assert_true(text_part.position.x >= 235.0 and text_part.end.x <= buy.position.x - 8.0, "%s: a text part stays in the column (%s)" % [label, text_part])
				# Labels are placed again after their size changed: the text fits its rect.
				assert_true(_text_width(card.name_label()) <= name_box.size.x + 0.5, "%s: the name fits its rect" % label)
				assert_true(card.effect_label().get_line_count() <= 2 and card.effect_label().get_visible_line_count() == card.effect_label().get_line_count(), "%s: the effect is shown whole on at most two lines" % label)
				assert_true(_text_width(card.count_label()) <= count.size.x + 0.5 and _text_width(card.owned_word_label()) <= word.size.x + 0.5, "%s: the owned line fits" % label)
				assert_true(_near(pips.get_center().y, count.get_center().y, 1.0), "%s: the pips are centred on the count" % label)
				# The Buy button's caption and row lie inside it.
				var button: ShopBuyButton = card.buy_button()
				var caption: Rect2 = _local(card, button.caption_label())
				var row: Rect2 = _local(card, button.number_label())
				var row_icon: Rect2 = _local(card, button.icon_rect())
				for inner: Rect2 in [caption, row, row_icon]:
					assert_true(buy.encloses(inner), "%s: the caption and the row lie inside Buy (%s)" % [label, inner])
				assert_true(caption.end.y <= row.position.y + 4.0 and caption.end.y <= row_icon.position.y + 4.0, "%s: the caption is above the row" % label)
				assert_true(_text_width(button.caption_label()) <= caption.size.x + 0.5, "%s: the caption fits" % label)
	return _stop()


func test_board_floors_name_52_effect_36_owned_30_and_the_spec_sizes() -> bool:
	await _start(59)
	_economy.store.power_ups["pop"] = 3
	var shop: ShopScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	shop.refresh()
	await tree().process_frame
	for card: ShopCard in shop.cards():
		assert_true(_font(card.name_label()) >= 52 and _font(card.name_label()) <= 56, "%s: the name at 52 to 56 (%d)" % [card.name_text(), _font(card.name_label())])
		assert_eq(_font(card.effect_label()), 36, "%s: the effect at 36 (Board floor; it wraps rather than shrinks)" % card.name_text())
		assert_true(_font(card.owned_word_label()) >= 30, "%s: Owned at least 30" % card.name_text())
		assert_eq(_font(card.count_label()), 40, "%s: the count at 40" % card.name_text())
		assert_eq(_font(card.buy_button().caption_label()), 32, "%s: the caption at 32" % card.name_text())
		var number: int = _font(card.buy_button().number_label())
		assert_true(number == 48 or (card.buy_button().state == Economy.BuyResult.INVENTORY_FULL and number == 36), "%s: the price 48 (the full count 36)" % card.name_text())
		assert_eq(card.name_label().get_theme_color("font_color"), UiTokens.NAVY, "%s: the name is navy" % card.name_text())
	# "Sweep the small ones away." is wider than the column at 36: two lines, never smaller.
	assert_eq(shop.card_for("wave").effect_label().get_line_count(), 2, "Wave's effect wraps to a second line at 36")
	assert_eq(shop.card_for("pop").effect_label().get_line_count(), 1, "Pop's effect is one line")
	for node: Node in shop.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label.is_visible_in_tree() and not label.text.is_empty():
			assert_true(_font(label) >= 28, "%s (%s) is at least 28 px" % [label.name, label.text])
	return _stop()


# --- R14: the owned line -------------------------------------------------------------------------

func test_r14_the_owned_line_shows_n_of_cap_with_cap_pips() -> bool:
	await _start(1000)
	var shop: ShopScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	var card: ShopCard = shop.card_for("shrink")
	for owned: int in range(4):
		_economy.store.power_ups["shrink"] = owned
		shop.refresh()
		assert_eq(card.owned_text(), "%d / 3" % owned, "n = %d: the count" % owned)
		assert_eq(card.owned_word_label().text, "Owned", "the word Owned")
		assert_eq(card.pips().size(), 3, "n = %d: three pips (the cap)" % owned)
		assert_eq(card.pips_on(), owned, "n = %d: n pips on" % owned)
		assert_true(card.owned_word_label().is_visible_in_tree() and card.count_label().is_visible_in_tree(), "the line is shown")
	var _stopped: bool = _stop()
	# The cap is read from `powerup_max_held` (a test copy with 5).
	var balance: Balance = Balance.load_default()
	balance.values["powerup_max_held"] = 5
	_economy = _make_economy(1000, balance)
	_stub = _ads(_economy, AdServiceDebugStub.Mode.UNAVAILABLE)
	_original_size = tree().root.size
	_shop = (load(SHOP_SCENE) as PackedScene).instantiate() as ShopScreen
	tree().root.add_child(_shop)
	await tree().process_frame
	_shop.setup(_economy)
	_economy.store.power_ups["pop"] = 4
	_shop = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	var pop: ShopCard = _shop.card_for("pop")
	assert_eq(pop.pips().size(), 5, "cap 5: five pips")
	assert_eq(pop.pips_on(), 4, "four on")
	assert_eq(pop.owned_text(), "4 / 5", "4 / 5")
	var pips: Rect2 = _local(pop, pop.pips_box())
	assert_true(pips.end.x <= _local(pop, pop.buy_button()).position.x - 8.0, "five pips still fit the column (%s)" % pips)
	return _stop()


# --- R15: the Buy button's states before a tap ----------------------------------------------

func test_r15_each_buy_state_shows_its_plate_caption_and_row_before_a_tap() -> bool:
	await _start(59)
	_economy.store.power_ups["pop"] = 3
	var shop: ShopScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	shop.refresh()
	var refused: Array = []
	shop.buy_refused.connect(func(id: String, result: Economy.BuyResult) -> void: refused.append([id, result]))
	var wave: ShopBuyButton = shop.card_for("wave").buy_button()
	var shrink: ShopBuyButton = shop.card_for("shrink").buy_button()
	var pop: ShopBuyButton = shop.card_for("pop").buy_button()
	# OK.
	assert_eq(wave.state, Economy.BuyResult.OK, "Wave (45) with 59 coins: OK")
	assert_eq(wave.plate().texture.resource_path, PLAY_ART, "OK: the gold home_play")
	assert_eq(wave.caption_text(), "Buy", "OK: the caption Buy")
	assert_eq(wave.icon_texture().resource_path, COIN_ART, "OK: the coin")
	assert_eq(wave.text, "45", "OK: text is the price")
	assert_eq(wave.number_text(), "45", "OK: the row's price")
	assert_eq(wave.price_colour(), UiTokens.NAVY, "OK: navy")
	assert_true(wave.can_buy() and not wave.disabled, "OK: pressable")
	# NOT_ENOUGH_COINS.
	assert_eq(shrink.state, Economy.BuyResult.NOT_ENOUGH_COINS, "Shrink (60) with 59: not enough")
	assert_eq(shrink.plate().texture.resource_path, HATCHED_ART, "short: the hatched plate")
	assert_eq(shrink.caption_text(), "Can't afford", "short: the caption Can't afford")
	assert_eq(shrink.icon_texture().resource_path, COIN_ART, "short: the coin")
	assert_eq(shrink.text, "60", "short: text is the price")
	assert_eq(shrink.price_colour(), UiTokens.COIN_SHORT, "short: the price in COIN_SHORT")
	assert_eq(shrink.caption_label().get_theme_color("font_color"), UiTokens.COIN_SHORT, "short: the caption in COIN_SHORT")
	assert_true(not shrink.can_buy() and not shrink.disabled, "short: still pressable (it shakes)")
	# INVENTORY_FULL.
	assert_eq(pop.state, Economy.BuyResult.INVENTORY_FULL, "Pop 3 / 3: full")
	assert_eq(pop.plate().texture.resource_path, CREAM_ART, "full: the cream plate")
	assert_eq(pop.caption_text(), "Full", "full: the caption Full")
	assert_eq(pop.icon_texture().resource_path, OWNED_ART, "full: state_owned")
	assert_eq(pop.number_text(), "3 / 3", "full: the row says n / cap")
	assert_eq(pop.price_colour(), UiTokens.NAVY, "full: navy")
	assert_true(not pop.can_buy(), "full: can_buy() false")
	# A tap on each does what it did.
	shrink.pressed.emit()
	assert_eq(_economy.coins(), 59, "short: nothing spent")
	assert_true(shop.card_for("shrink").is_animating(), "short: the shake")
	pop.pressed.emit()
	assert_eq(_economy.owned("pop"), 3, "full: still 3")
	assert_eq(refused, [["shrink", Economy.BuyResult.NOT_ENOUGH_COINS], ["pop", Economy.BuyResult.INVENTORY_FULL]], "buy_refused twice with the reasons")
	wave.pressed.emit()
	assert_eq(_economy.coins(), 14, "OK: 59 - 45 = 14")
	assert_eq(_economy.owned("wave"), 2, "OK: Wave x2")
	# The new states show at once after the purchase, before another tap.
	assert_eq(wave.state, Economy.BuyResult.NOT_ENOUGH_COINS, "14 coins: Wave is out of reach now")
	assert_eq(wave.caption_text(), "Can't afford", "with its caption at once")
	return _stop()


# --- R16: the chest strip ---------------------------------------------------------------------

func test_r16_the_strip_is_drawn_in_its_slot_and_the_cards_never_move() -> bool:
	await _start(100)
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var tag: String = _tag(size, insets)
			_stub.set_mode(AdServiceDebugStub.Mode.UNAVAILABLE)
			var shop: ShopScreen = await _open_at(size, insets)
			assert_true(not shop.chest_visible(), "%s: no ad, no strip" % tag)
			var cards: Array[Rect2] = []
			for card: ShopCard in shop.cards():
				cards.append(_rect(card))
			shop.close()
			_stub.set_mode(AdServiceDebugStub.Mode.AVAILABLE)
			shop = await _open_at(size, insets)
			assert_true(shop.chest_visible(), "%s: an unclaimed chest and an ad: the strip" % tag)
			var s_bot: float = float(size.y) - insets.y - 56.0
			var strip: Rect2 = _rect(shop.chest_strip())
			assert_true(_near(strip.position.y, s_bot - 1282.0) and _near(strip.size.x, 952.0) and _near(strip.size.y, 150.0), "%s: the strip in its slot (%s)" % [tag, strip])
			for index: int in range(cards.size()):
				assert_true(_rect(shop.cards()[index]).is_equal_approx(cards[index]), "%s: card %d keeps its place" % [tag, index + 1])
			# SOU-244: the strip is the button.
			var button: Rect2 = _rect(shop.chest_button())
			assert_true(button.is_equal_approx(strip), "%s: the Watch button is the whole strip (%s)" % [tag, button])
			var title: Rect2 = shop.chest_title().get_global_rect()
			var row: Rect2 = shop.chest_button().row().get_global_rect()
			var chest: Rect2 = shop.chest_button().chest_art().get_global_rect()
			assert_eq(shop.chest_title().text, "Daily chest", "%s: Daily chest" % tag)
			assert_true(_text_width(shop.chest_title()) <= title.size.x + 0.5 and title.end.x <= row.position.x - 12.0, "%s: the title fits left of the reward (%s, %s)" % [tag, title, row])
			assert_true(_font(shop.chest_title()) >= 40, "%s: the title at least 40" % tag)
			assert_true(title.position.x >= chest.end.x and chest.position.x >= strip.position.x, "%s: the chest at the left, the title right of it" % tag)
			assert_eq(shop.chest_plate().texture.resource_path, PLAY_ART, "%s: the one gold home_play plate" % tag)
			assert_true(shop.chest_button().chest_art().visible and not shop.chest_icon().visible, "%s: one chest at rest (the bounce copy is hidden)" % tag)
			assert_eq(shop.chest_button().text, "Watch: +40 coins", "%s: the text is as before" % tag)
			shop.close()
	# The claim: the count-up, the chest bounce and the fade, then gone.
	_stub.countdown_s = 0.2
	var shop: ShopScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	var started: int = Time.get_ticks_msec()
	while not shop.chest_button().is_tappable() and Time.get_ticks_msec() - started < 5000:
		await tree().process_frame
	var claimed: Array[int] = []
	shop.chest_claimed.connect(func(coins: int) -> void: claimed.append(coins))
	shop.chest_button().pressed.emit()
	var bounced: bool = false
	started = Time.get_ticks_msec()
	while claimed.is_empty() and Time.get_ticks_msec() - started < 5000:
		await tree().process_frame
	bounced = shop.is_chest_bouncing() and shop.chest_icon().visible
	assert_eq(claimed, [40] as Array[int], "40 coins")
	assert_true(bounced, "the chest bounces over the strip's one")
	assert_true(shop.chest_button().is_visible_in_tree() and not shop.chest_button().chest_art().visible, "the strip stays drawn while its chest bounces (one chest)")
	assert_true(not shop.chest_button().is_tappable(), "a claimed strip takes no tap")
	assert_true(shop.coin_pill().is_counting(), "the pill counts up")
	started = Time.get_ticks_msec()
	while shop.chest_visible() and Time.get_ticks_msec() - started < 3000:
		await tree().process_frame
	assert_true(not shop.chest_visible() and not shop.chest_icon().visible, "the strip fades and goes")
	return _stop()


# --- SOU-238, SOU-244: the strip is the Watch button (Board feedback) ---------------------------

## Every plate drawn under `area` in `node`'s subtree (a nine-patch, a panel, or a button's
## non-empty stylebox), skipping `skip` and its children.
func _plates_under(node: Node, area: Rect2, skip: Node, found: Array[Node]) -> void:
	if node == skip:
		return
	var item: Control = node as Control
	if item != null and item.is_visible_in_tree():
		var drawn: bool = item is NinePatchRect or item is Panel or item is PanelContainer
		if item is Button:
			var button: Button = item as Button
			for style_name: String in ["normal", "disabled"]:
				var box: StyleBox = button.get_theme_stylebox(style_name)
				if box != null and not (box is StyleBoxEmpty):
					drawn = true
		if drawn and item.get_global_rect().intersects(area):
			found.append(item)
	for child: Node in node.get_children():
		_plates_under(child, area, skip, found)


## The button's own words are not drawn (every text colour of the Button is clear); the
## words on it are the row's navy label.
func _caption_reads(button: ShopChestButton, tag: String) -> void:
	for colour: String in ["font_color", "font_disabled_color", "font_pressed_color", "font_hover_color"]:
		assert_true(is_equal_approx(button.get_theme_color(colour).a, 0.0), "%s: the button's own %s is not drawn (no grey words)" % [tag, colour])
	var amount: Label = button.amount_label()
	assert_eq(amount.text, "+40", "%s: +40 on the button" % tag)
	assert_true(amount.is_visible_in_tree(), "%s: the amount is drawn" % tag)
	assert_true(amount.get_theme_color("font_color").is_equal_approx(UiTokens.NAVY), "%s: the amount is navy, not the dim grey" % tag)
	assert_true(is_equal_approx(amount.modulate.a, 1.0) and is_equal_approx(button.row().modulate.a, 1.0), "%s: the words are not faded on their own" % tag)
	assert_eq(button.plate().texture.resource_path, PLAY_ART, "%s: the words sit on the gold plate" % tag)


## SOU-244: the strip is the button. In the strip's rectangle exactly one plate is drawn
## (the gold `home_play`, filling the 952 x 150 strip); the chest, "Daily chest" and the
## reward are on one row on its gold face, every text at least 16 px from the plate's ends.
func test_sou244_the_strip_is_one_gold_plate_with_the_chest_the_title_and_the_reward() -> bool:
	await _start(100)
	_stub.set_mode(AdServiceDebugStub.Mode.AVAILABLE)
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var tag: String = _tag(size, insets)
			var shop: ShopScreen = await _open_at(size, insets)
			assert_true(shop.chest_visible(), "%s: the strip" % tag)
			var button: ShopChestButton = shop.chest_button()
			var area: Rect2 = _rect(shop.chest_strip())
			var found: Array[Node] = []
			_plates_under(shop.chest_strip(), area, null, found)
			assert_eq(found, [button.plate()] as Array[Node], "%s: exactly one plate in the strip's rectangle (the gold one)" % tag)
			for style_name: String in ShopChestButton.STYLE_NAMES:
				assert_true(button.get_theme_stylebox(style_name) is StyleBoxEmpty, "%s: no %s plate of the button's own" % [tag, style_name])
			assert_true(button.icon == null and not (button.get_node("RewardIcon") as CanvasItem).visible, "%s: no ad icon, no reward picture" % tag)
			assert_true(shop.find_children("*", "NinePatchRect", true, false).filter(func(node: Node) -> bool: return (node as NinePatchRect).texture != null and (node as NinePatchRect).texture.resource_path.ends_with("chest_strip.png")).is_empty(), "%s: no chest_strip plate (no cream slot)" % tag)
			var gold: NinePatchRect = button.plate()
			assert_eq(gold.texture.resource_path, PLAY_ART, "%s: Home's gold home_play plate" % tag)
			var plate: Rect2 = gold.get_global_rect()
			assert_true(plate.is_equal_approx(area), "%s: the gold plate is the strip, 952 x 150 (%s)" % [tag, plate])
			# One row on the gold face: the chest, the title, the reward, left to right.
			var chest: Rect2 = button.chest_art().get_global_rect()
			var title: Rect2 = button.title_label().get_global_rect()
			var row: Rect2 = button.row().get_global_rect()
			assert_eq(button.chest_art().texture.resource_path, "res://assets/ui/art/m4/chest.png", "%s: the chest picture" % tag)
			assert_true(chest.end.x <= title.position.x and title.end.x <= row.position.x, "%s: chest, title, reward from left to right (%s %s %s)" % [tag, chest, title, row])
			assert_true(title.position.x >= plate.position.x + 16.0 and row.end.x <= plate.end.x - 16.0, "%s: the texts keep 16 px to the plate's ends (%s, %s)" % [tag, title, row])
			assert_true(plate.encloses(chest) and plate.encloses(title) and plate.encloses(row), "%s: everything inside the plate" % tag)
			var face_bottom: float = plate.position.y + 128.0 + 0.5
			for part: Rect2 in [chest, title, row]:
				assert_true(_near(part.get_center().y, plate.position.y + ShopTokens.STRIP_FACE_CENTRE_Y, 3.0) and part.end.y <= face_bottom, "%s: on one row on the gold face, above the lip (%s)" % [tag, part])
			assert_true(button.title_label().get_theme_color("font_color").is_equal_approx(UiTokens.NAVY), "%s: Daily chest in navy" % tag)
			assert_eq(button.play_icon().texture.resource_path, "res://assets/icons/play.svg", "%s: the play icon" % tag)
			assert_eq(button.coin_icon().texture.resource_path, COIN_ART, "%s: the coin" % tag)
			assert_eq(button.amount_label().text, "+40", "%s: +40" % tag)
			# Every part inside lets the tap through to the strip.
			for part: Control in [gold, button.chest_art(), button.title_label(), button.row(), button.amount_label(), button.play_icon(), button.coin_icon()]:
				assert_eq(part.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s: %s takes no tap of its own" % [tag, part.name])
			assert_eq(button.text, "Watch: +40 coins", "%s: the text is as before" % tag)
			shop.close()
	return _stop()


## A mouse press (and release, unless `hold`) at `point` (canvas px) through the real input.
func _tap_at(point: Vector2, hold: bool = false) -> void:
	var window_point: Vector2 = _shop.get_viewport().get_final_transform() * point
	var down: InputEventMouseButton = InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = window_point
	down.global_position = window_point
	Input.parse_input_event(down)
	await tree().process_frame
	await tree().process_frame
	if hold:
		return
	await _release_at(point)


func _release_at(point: Vector2) -> void:
	var window_point: Vector2 = _shop.get_viewport().get_final_transform() * point
	var up: InputEventMouseButton = InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = window_point
	up.global_position = window_point
	Input.parse_input_event(up)
	await tree().process_frame
	await tree().process_frame


## SOU-244: the strip itself takes the tap. Unarmed a tap on it starts nothing; armed a tap
## on "Daily chest" claims, and so does a tap on the chest; held it shows 0.95 and the
## darker pressed plate.
func test_sou244_the_whole_strip_takes_the_tap_only_when_armed_and_shows_the_press() -> bool:
	await _start(100)
	_stub.countdown_s = 0.2
	_stub.set_mode(AdServiceDebugStub.Mode.AVAILABLE)
	var shop: ShopScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	var button: ShopChestButton = shop.chest_button()
	# Unarmed: stepped by hand so it stays within the arm delay.
	shop.close()
	shop.open()
	button.set_process(false)
	await tree().process_frame
	await tree().process_frame
	assert_true(button.is_drawn() and not button.is_armed(), "within the arm delay")
	await _tap_at(button.chest_art().get_global_rect().get_center())
	await _tap_at(button.title_label().get_global_rect().get_center())
	assert_true(_stub.show_calls == 0 and not AdOffers.shared().is_watching(), "unarmed: a tap on the chest or the title starts nothing")
	assert_true(not button.is_held() and _near(button.scale.x, 1.0, 0.001), "unarmed: no pressed state")
	# Armed: a tap on "Daily chest" claims.
	button._process(UiMotion.POP_TIME + 0.9)
	button.set_process(true)
	await tree().create_timer(0.3).timeout
	assert_true(button.is_tappable(), "armed")
	var claimed: Array[int] = []
	shop.chest_claimed.connect(func(coins: int) -> void: claimed.append(coins))
	# Held: 0.95 about the centre, the darker pressed plate.
	var title_point: Vector2 = button.title_label().get_global_rect().get_center()
	await _tap_at(title_point, true)
	await tree().create_timer(UiMotion.PRESS_TIME + 0.05).timeout
	assert_true(button.is_held(), "held: the strip shows the press")
	assert_true(_near(button.scale.x, ShopTokens.STRIP_PRESS_SCALE, 0.001) and button.pivot_offset.is_equal_approx(button.size * 0.5), "held: 0.95 about its centre (%.3f)" % button.scale.x)
	assert_eq(button.plate().texture.resource_path, "res://assets/ui/art/home/home_play_pressed.png", "held: the pressed plate")
	assert_true(button.plate().self_modulate.r < 1.0, "held: darker")
	await _release_at(title_point)
	assert_eq(_stub.show_calls, 1, "armed: a tap on Daily chest starts the ad")
	var started: int = Time.get_ticks_msec()
	while claimed.is_empty() and Time.get_ticks_msec() - started < 5000:
		await tree().process_frame
	assert_eq(claimed, [40] as Array[int], "the tap on the title claimed the chest")
	assert_true(not button.is_held() and _near(button.scale.x, 1.0, 0.001), "released: back to 1.0")
	shop.close()
	_stop()
	# A fresh day's chest: a tap on the chest picture claims too.
	await _start(100)
	_stub.countdown_s = 0.2
	_stub.set_mode(AdServiceDebugStub.Mode.AVAILABLE)
	shop = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	button = shop.chest_button()
	started = Time.get_ticks_msec()
	while not button.is_tappable() and Time.get_ticks_msec() - started < 5000:
		await tree().process_frame
	var by_chest: Array[int] = []
	shop.chest_claimed.connect(func(coins: int) -> void: by_chest.append(coins))
	await _tap_at(button.chest_art().get_global_rect().get_center())
	started = Time.get_ticks_msec()
	while by_chest.is_empty() and Time.get_ticks_msec() - started < 5000:
		await tree().process_frame
	assert_eq(by_chest, [40] as Array[int], "a tap on the chest claimed the chest")
	return _stop()


func test_sou238_the_watch_button_reads_unarmed_and_armed_and_keeps_its_rules() -> bool:
	await _start(100)
	_stub.countdown_s = 0.2
	_stub.set_mode(AdServiceDebugStub.Mode.AVAILABLE)
	tree().root.size = Vector2i(1080, 1920)
	await step_physics(4)
	_shop.open()
	_shop.set_reduce_motion(false)
	var button: ShopChestButton = _shop.chest_button()
	# Time is stepped by hand from here.
	button.set_process(false)
	await tree().process_frame
	await tree().process_frame
	assert_true(_shop.chest_visible() and button.is_drawn(), "an ad and an unclaimed chest: drawn")
	# Unarmed.
	assert_true(not button.is_armed() and not button.is_tappable() and button.disabled, "within the arm delay: not tappable")
	assert_true(is_equal_approx(button.modulate.a, ShopTokens.WATCH_UNARMED_ALPHA), "unarmed: the whole button at 0.6 (%.2f)" % button.modulate.a)
	assert_true(is_equal_approx(button.plate().self_modulate.a, 1.0) and button.plate().visible, "unarmed: the gold plate keeps its shape and colours")
	_caption_reads(button, "unarmed")
	button.pressed.emit()
	assert_true(not AdOffers.shared().is_watching() and _stub.show_calls == 0, "a tap within the arm delay starts nothing")
	button._process(0.1)
	assert_true(not button.is_armed() and is_equal_approx(button.modulate.a, ShopTokens.WATCH_UNARMED_ALPHA), "still unarmed at 0.6")
	# Armed: the brighten and the shine.
	button._process(UiMotion.POP_TIME + 0.8)
	assert_true(button.is_armed() and button.is_tappable(), "armed after the delay")
	assert_true(button.is_shining(), "a shine crosses it when it arms")
	await tree().create_timer(ShopTokens.WATCH_SHINE_S + 0.1).timeout
	button._process(0.02)
	assert_true(is_equal_approx(button.modulate.a, 1.0), "armed: full alpha (%.2f)" % button.modulate.a)
	assert_true(not button.is_shining(), "the shine runs once")
	_caption_reads(button, "armed")
	# While the ad runs: dimmed and disabled (the rule of 6.3 as before).
	button.pressed.emit()
	assert_eq(_stub.show_calls, 1, "an armed tap starts the ad")
	button._process(0.02)
	assert_true(button.disabled and is_equal_approx(button.modulate.a, WatchButton.DIM_ALPHA), "an ad running: dimmed and disabled")
	assert_true(button.amount_label().get_theme_color("font_color").is_equal_approx(UiTokens.NAVY), "the words stay navy")
	var claimed: Array[int] = []
	_shop.chest_claimed.connect(func(coins: int) -> void: claimed.append(coins))
	var started: int = Time.get_ticks_msec()
	while claimed.is_empty() and Time.get_ticks_msec() - started < 5000:
		await tree().process_frame
	assert_eq(claimed, [40] as Array[int], "the reward is granted once")
	_shop.close()
	# Claimed today: the chest's cap, no button on the next opening.
	button.set_process(true)
	var shop: ShopScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	assert_true(not shop.chest_visible() and not button.is_drawn(), "claimed today: no strip, no button")
	shop.close()
	_stop()
	# The global cap reached: no button.
	await _start(100)
	for _index: int in range(_economy.store.ads_cap()):
		_economy.store.record_ad_reward(AdService.PLACEMENT_REVIVE, DAY)
	_stub.set_mode(AdServiceDebugStub.Mode.AVAILABLE)
	shop = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	assert_true(not shop.chest_visible() and not shop.chest_button().is_drawn(), "the daily cap reached: no strip, no button")
	shop.close()
	# Reduce Motion: no shine, the arming still brightens.
	_economy.store.reset_ad_counters()
	shop.open()
	shop.set_reduce_motion(true)
	shop.chest_button().set_process(false)
	await tree().process_frame
	shop.chest_button()._process(UiMotion.POP_TIME + 0.9)
	assert_true(shop.chest_button().is_armed() and not shop.chest_button().is_shining(), "Reduce Motion: it arms without the shine")
	shop.chest_button().set_process(true)
	return _stop()


# --- R17: Back --------------------------------------------------------------------------------

func test_r17_back_and_android_back_return_to_the_opener_with_the_balance_kept() -> bool:
	_economy = _make_economy(100)
	_original_size = tree().root.size
	_ui = (load(UI_SCENE) as PackedScene).instantiate() as UiRoot
	_ui.setup(SettingsStore.load_from(_settings_path), null, _economy)
	tree().root.add_child(_ui)
	await tree().process_frame
	_ui.show_menu(0, false)
	await step_physics(40)
	_ui.open_shop_from_menu()
	assert_true(_ui.shop_open(), "opened from the menu")
	_ui.shop_screen.card_for("wave").buy_button().pressed.emit()
	_ui.shop_screen.back_button().pressed.emit()
	assert_true(not _ui.shop_open() and _ui.menu_open(), "Back returns to the menu")
	assert_eq(_economy.coins(), 55, "the purchase is kept")
	_ui.game_over_screen.show_result(120, 120, 4, false)
	await tree().process_frame
	_ui.open_shop_from_game_over()
	assert_true(_ui.handle_back(), "Android Back closes the Shop")
	assert_true(not _ui.shop_open() and _ui.game_over_screen.is_open(), "and shows Game Over")
	# The Shop's own backdrop covers the screen.
	_ui.open_shop_from_game_over()
	var backdrop: Control = _ui.shop_screen.backdrop()
	assert_true(backdrop.mouse_filter == Control.MOUSE_FILTER_IGNORE and backdrop.size.is_equal_approx(_ui.shop_screen.size), "the deep water covers the whole screen")
	assert_true(_ui.shop_screen.find_children("*", "OceanBackground", true, false).is_empty(), "no OceanBackground")
	return _stop()


# --- R27: motion --------------------------------------------------------------------------------

func test_r27_a_purchase_bounces_the_card_and_pops_the_new_pip() -> bool:
	await _start(500)
	var shop: ShopScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	shop.set_reduce_motion(false)
	var card: ShopCard = shop.card_for("pop")
	card.buy_button().pressed.emit()
	assert_true(card.is_animating(), "the card bounces")
	assert_true(card.is_pip_popping(), "the new pip pops")
	var pip: TextureRect = card.pips()[1]
	assert_true(pip.scale.x < 0.5, "the second pip (the one that turned on) pops from 0")
	assert_true(_near(card.pips()[0].scale.x, 1.0, 0.001), "the pip that was on stays")
	var peak: float = 0.0
	var started: int = Time.get_ticks_msec()
	while card.is_pip_popping() and Time.get_ticks_msec() - started < 1000:
		await tree().process_frame
		peak = maxf(peak, pip.scale.x)
	var took: float = float(Time.get_ticks_msec() - started) / 1000.0
	assert_true(peak > 1.05 and peak <= 1.2001, "it overshoots to 1.2 (%s)" % peak)
	assert_true(took <= 0.2 + 0.1 and _near(pip.scale.x, 1.0, 0.001), "and settles at 1.0 within 0.2 s (%s s)" % took)
	assert_true(not card.is_animating() and _near(card.scale.x, 1.0, 0.001), "the bounce ended")
	# Reduce Motion: no pip pop (the card's bounce is unchanged, as before).
	shop.set_reduce_motion(true)
	card.buy_button().pressed.emit()
	assert_true(not card.is_pip_popping() and _near(card.pips()[2].scale.x, 1.0, 0.001), "Reduce Motion: no pip pop")
	shop.set_reduce_motion(false)
	return _stop()


# --- R29: nothing moves while the screen is hidden ------------------------------------------------

func test_r29_after_close_no_tween_of_the_screen_runs() -> bool:
	await _start(500)
	var shop: ShopScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	shop.set_reduce_motion(false)
	await tree().process_frame
	assert_true(shop.backdrop().is_moving(), "open: the rays drift")
	var loops: Array[Tween] = shop.looping_tweens()
	assert_true(loops.size() >= 2, "the rays' loops")
	var card: ShopCard = shop.card_for("shrink")
	card.buy_button().pressed.emit()
	var card_tweens: Array[Tween] = card.tweens()
	assert_true(card_tweens.size() >= 2, "the bounce and the pip pop")
	shop.close()
	await tree().process_frame
	for tween: Tween in loops + card_tweens:
		assert_true(not tween.is_valid(), "after close no tween of the screen is valid")
	assert_true(not shop.backdrop().is_moving() and _near(card.scale.x, 1.0, 0.001), "the rays stand, the card is at rest")
	shop.open()
	shop.set_reduce_motion(false)
	await tree().process_frame
	assert_true(shop.backdrop().is_moving(), "after open the rays run again")
	shop.set_reduce_motion(true)
	assert_true(not shop.backdrop().is_moving(), "Reduce Motion: the rays stand")
	shop.set_reduce_motion(false)
	return _stop()


# --- R31: art -----------------------------------------------------------------------------------

func test_r31_the_shop_uses_the_phase_art_and_none_of_the_old() -> bool:
	for path: String in ["res://scripts/ui/shop/shop.gd", "res://scripts/ui/shop/shop_card.gd", "res://scripts/ui/shop/shop_buy_button.gd", "res://scenes/ui/shop/shop.tscn", "res://scenes/ui/shop/shop_card.tscn"]:
		var source: String = FileAccess.get_file_as_string(path)
		assert_true(not source.is_empty(), "%s is there" % path.get_file())
		for old: String in ["icons/close.svg", "icon_button", "IconButton", "OceanBackground", "ocean_background", "modal_panel", "powerups/powerup_", "HudPanel", "secondary_button"]:
			assert_true(not source.contains(old), "%s no longer uses %s" % [path.get_file(), old])
	var shop: String = FileAccess.get_file_as_string("res://scripts/ui/shop/shop.gd")
	for icon: String in ["shop_icon_pop", "shop_icon_shrink", "shop_icon_wave"]:
		assert_true(shop.contains("phase3/%s.png" % icon), "the card icon %s" % icon)
	return true


# --- The render tool -----------------------------------------------------------------------------

## The render tool's Shop cases build and check headless (no picture is read or written); its
## code names no screen class (a `--script` main script is compiled before the autoloads).
func test_the_render_tool_builds_and_checks_the_shop_cases() -> bool:
	var path: String = "res://tools/render_phase3.gd"
	var source: String = FileAccess.get_file_as_string(path)
	var code: String = ""
	for line: String in source.split("\n"):
		var cut: int = line.find("#")
		code += (line if cut < 0 else line.substr(0, cut)) + "\n"
	for name: String in ["UiRoot", "ShopScreen", "ShopCard", "ShopBuyButton", "SkinsScreen"]:
		assert_true(not code.contains(name), "the tool's code does not name %s" % name)
	assert_true(source.contains("--audio-driver Dummy"), "the run command is muted")
	var script: GDScript = load(path) as GDScript
	assert_true(script != null and script.can_instantiate(), "the tool's script loads")
	var renderer_script: GDScript = script.get_script_constant_map().get("Renderer") as GDScript if script != null else null
	assert_true(renderer_script != null, "the tool has its Renderer")
	if renderer_script == null:
		return true
	var all_cases: Array = renderer_script.get_script_constant_map().get("SHOP_CASES", []) as Array
	for case_name: String in ["shop_open", "shop_strip", "shop_strip_unarmed", "shop_strip_pressed", "shop_short_full", "shop_empty"]:
		assert_true(all_cases.has(case_name), "the tool renders %s" % case_name)
	var renderer: Object = renderer_script.new()
	renderer.set("capture", false)
	var only: Array[Vector2i] = [Vector2i(1080, 1920)]
	renderer.set("sizes", only)
	# SOU-238, SOU-244: the strip armed, within the arm delay and held (the tool checks which).
	var cases: Array[String] = ["shop_strip", "shop_strip_unarmed", "shop_strip_pressed", "shop_short_full"]
	renderer.set("cases", cases)
	await renderer.call("render_all", tree().root)
	assert_eq(int(renderer.get("failures")), 0, "the tool's checks pass headless")
	var written: Array = renderer.get("written") as Array
	assert_eq(written.size(), 8, "four cases at one size, without and with insets")
	assert_true(written.filter(func(path: Variant) -> bool: return str(path).contains("/SOU-244/")).size() == 6, "the three strip cases go to art_src/review/SOU-244/")
	AdService.set_shared(null)
	AdOffers.set_shared(null)
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
