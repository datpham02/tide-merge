extends TestCase
## M2-10 (SOU-146, m2-design.md 8.1, 8.3, 8.5, 8.6, 9.1; AC-21, AC-22, AC-48, AC-56):
## the menu row and the coin pill, the Shop and its Buy states, Back routing, and
## the Game Over coin row, book row and button order. `UiRoot` runs on its own with
## a temporary progress file, so nothing touches the player's `user://progress.cfg`.

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]

## Per-run test files (SOU-168): every checkout shares one `user://` folder.
var SETTINGS_PATH: String = unique_user_path("test_shop_m2_settings.cfg")
var PROGRESS_PATH: String = unique_user_path("test_shop_m2_progress.cfg")

var _ui: UiRoot = null
var _economy: Economy = null
var _original_size: Vector2i = Vector2i.ZERO


## Both sample the menu entry over process frames (see
## TestCase.real_time_tests).
func real_time_tests() -> Array[String]:
	return [
		"test_the_menu_lock_applies_to_the_shop_and_book_buttons",
		"test_the_entry_is_still_four_steps_of_0_43_s_with_the_best_score_in_step_two",
	]


func _remove_files() -> void:
	for path: String in [SETTINGS_PATH, PROGRESS_PATH, PROGRESS_PATH + ".bak", PROGRESS_PATH + ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## A UiRoot with a fresh progress file holding `coins` and the start inventory.
func _start(coins: int) -> UiRoot:
	_remove_files()
	var balance: Balance = Balance.load_default()
	_economy = Economy.new(ProgressStore.load_from(balance, PROGRESS_PATH), balance)
	_economy.grant_start_inventory()
	_economy.store.coins = coins
	_economy.store.save()
	_ui = (load(UI_SCENE) as PackedScene).instantiate() as UiRoot
	_ui.setup(SettingsStore.load_from(SETTINGS_PATH), null, _economy)
	_original_size = tree().root.size
	tree().root.add_child(_ui)
	await tree().process_frame
	return _ui


func _stop() -> void:
	tree().root.size = _original_size
	if _ui != null:
		tree().root.remove_child(_ui)
		_ui.free()
		_ui = null
	_remove_files()


func _resize(size: Vector2i) -> void:
	tree().root.size = size
	# Long enough for a screen's 0.24 s pop to end: a rectangle read mid-pop is scaled.
	await step_physics(24)
	await tree().process_frame
	await tree().process_frame


func _open_menu() -> void:
	_ui.show_menu(0, false)
	for _frame: int in range(60):
		if _ui.menu_accepts_input():
			break
		await step_physics(1)
	await tree().process_frame


func _open_game_over() -> void:
	_ui.game_over_screen.show_result(120, 120, 4, false)
	await tree().process_frame


func _tap_button(button: Button) -> void:
	button.pressed.emit()


## True when `node` and everything under it ignores touches.
func _ignores_touch(node: Node) -> bool:
	if node is Control and (node as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
		return false
	for child: Node in node.get_children():
		if not _ignores_touch(child):
			return false
	return true


# --- Menu (8.1, AC-48) -----------------------------------------------------------

## Home revamp 9 (SOU-228, m2 2.4 and 8.1 rows): the pill is back (Board 2026-12-17), so
## this test now asks for exactly one CoinPill and its accessors (was: none, no accessors);
## the row is 176 px tall and hangs from S_bot, Play hangs 636 px above S_bot (was the row
## centre at 82 % and Play at 70 %); the title is the logo block (was `%Ribbon`).
func test_menu_has_one_coin_pill_and_the_row_in_order_at_the_three_sizes() -> bool:
	await _start(1240)
	await _open_menu()
	var menu: MainMenuScreen = _ui.menu_screen
	assert_eq(menu.find_children("*", "CoinPill", true, false).size(), 1, "the menu has exactly one coin pill (Board 2026-12-17)")
	assert_true(menu.has_method("coin_pill") and menu.has_method("coin_text"), "the menu has the coin accessors")
	assert_eq(menu.coin_text(), "1 240", "the pill shows the balance")
	for size: Vector2i in SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		var screen: Vector2 = Vector2(1080.0, float(size.y))
		var ribbon: Rect2 = (menu.get_node("Safe/Layout/LogoHolder") as Control).get_global_rect()
		var best: Rect2 = (menu.get_node("%BestLabel") as Control).get_global_rect()
		var play_button: Button = menu.play_button()
		var play: Rect2 = Rect2(play_button.global_position - play_button.pivot_offset * (Vector2.ONE - play_button.scale), play_button.size)
		var shop: Rect2 = menu.shop_button().get_global_rect()
		var book: Rect2 = menu.book_button().get_global_rect()
		var aquarium: Rect2 = menu.aquarium_button().get_global_rect()
		var skins: Rect2 = menu.skins_button().get_global_rect()
		var settings: Rect2 = menu.settings_button().get_global_rect()
		assert_true(best.position.y < play.position.y and ribbon.position.y < best.position.y, "%s: title, best score, Play from top to bottom" % tag)
		# SOU-179 (m4 3.2, AC-1): was a row of three at 296 x 140 with 32 px gaps (this
		# file, lines 113 to 126 and 129 before the edit); it is now Shop, Book, Aquarium,
		# Settings at 220 x 140 with 24 px gaps.
		# SOU-210 (m6 3.2, AC-1): the row is now five buttons, Shop, Book, Aquarium, Skins,
		# Settings, 168 x 140 with 28 px gaps (was four at 220 x 140 with 24 px gaps).
		assert_true(shop.end.x <= book.position.x and book.end.x <= aquarium.position.x and aquarium.end.x <= skins.position.x and skins.end.x <= settings.position.x, "%s: Shop, Book, Aquarium, Skins, Settings from left to right" % tag)
		assert_true(is_equal_approx(shop.position.y, book.position.y) and is_equal_approx(book.position.y, settings.position.y) and is_equal_approx(aquarium.position.y, settings.position.y) and is_equal_approx(skins.position.y, settings.position.y), "%s: the five buttons share one line" % tag)
		assert_true(shop.position.y >= play.end.y, "%s: the row is below Play" % tag)
		for rect: Rect2 in [shop, book, aquarium, skins, settings]:
			# Home revamp 2.1: 176 px tall (was at least 136).
			assert_true(rect.size.y >= 176.0 - 0.5, "%s: a row button is at least 176 px tall (%.0f)" % [tag, rect.size.y])
			assert_true(absf(rect.size.x - 168.0) <= 4.0, "%s: a row button is about 168 px wide (%.0f)" % [tag, rect.size.x])
			assert_true(rect.position.y + rect.size.y * 0.5 > screen.y * 0.5, "%s: the row is in the lower half" % tag)
			assert_true(Rect2(Vector2.ZERO, screen).encloses(rect), "%s: the row is on screen" % tag)
			assert_true(screen.y - rect.end.y >= 32.0, "%s: the row keeps clear of the bottom edge" % tag)
		var s_bot: float = screen.y - float(UiTokens.MENU_BOTTOM_GAP)
		assert_true(absf(shop.position.y - (s_bot - 176.0)) <= 0.5, "%s: the row's top is S_bot - 176 (%.0f)" % [tag, shop.position.y])
		assert_true(absf(play.position.y - (s_bot - 636.0)) <= 0.5, "%s: Play's top is S_bot - 636 (%.0f)" % [tag, play.position.y])
		var play_share: float = play.get_center().y / screen.y * 100.0
		assert_true(play_share >= 67.0 and play_share <= 79.0, "%s: Play's centre is at 67 to 79%% of H (%.1f)" % [tag, play_share])
		assert_true(absf((book.position.x - shop.end.x) - 28.0) <= 2.0 and absf((aquarium.position.x - book.end.x) - 28.0) <= 2.0 and absf((skins.position.x - aquarium.end.x) - 28.0) <= 2.0, "%s: the gaps are 28 px" % tag)
		assert_true(absf((shop.position.x - 64.0)) <= 2.0 and absf((settings.end.x - 1016.0)) <= 2.0, "%s: the row spans the 952 px content width" % tag)
		assert_true(play.size.y >= 200.0 - 0.5 and play.size.x >= screen.x * 2.0 / 3.0 - 0.5, "%s: Play is unchanged in size" % tag)
		# The row's label fits its button.
		for button: Button in menu.row_buttons():
			var font: Font = button.get_theme_font("font")
			var wide: float = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, button.get_theme_font_size("font_size")).x
			assert_true(wide <= button.size.x - 24.0, "%s: the label %s fits (%.0f of %.0f px)" % [tag, button.text, wide, button.size.x])
	await _stop_after_menu()
	return true


func _stop_after_menu() -> void:
	await tree().process_frame
	_stop()


func test_menu_buttons_are_the_four_in_focus_order_and_nothing_else() -> bool:
	await _start(0)
	await _open_menu()
	var menu: MainMenuScreen = _ui.menu_screen
	var names: Array[String] = []
	for button: Button in menu.buttons():
		names.append(button.text)
	assert_eq(names[0], "Play", "Play first")
	assert_eq(names[1], "Shop", "then Shop")
	assert_true(names[2] == "Ocean Book" or names[2] == "Book", "then the Book")
	# SOU-179 (m4 3.2): the Aquarium button joins the row (this file, lines 152 to 159
	# before the edit: names[3] was Settings and the visible count was 5).
	assert_true(names[3] == "Aquarium" or names[3] == "Tank", "then the Aquarium")
	# SOU-210 (m6 3.2): Skins joins the row (names[4] was Settings, the visible count was 7).
	assert_eq(names[4], "Skins", "then Skins")
	assert_eq(names[5], "Settings", "then Settings")
	var visible_buttons: int = 0
	var all: Array[Node] = menu.find_children("*", "BaseButton", true, false)
	for node: Node in all:
		if (node as BaseButton).is_visible_in_tree():
			visible_buttons += 1
	# M3 7.1: the Levels button is the sixth button and comes first in the focus order.
	# SOU-181 (m4 5.4): the round leaderboard button joins them while the service is
	# available and the switch is on (a debug run has the stub). Before the edit this
	# line was: assert_eq(visible_buttons, 6, "no other button on the menu than Levels
	# and the five: no daily chest, no ad, no Continue")
	# Home revamp 9 (SOU-228): the coin pill's "+" is the ninth (was 8).
	assert_eq(visible_buttons, 9, "no other button on the menu than Levels, Play, the row of five, the leaderboard and the coin pill's +: no daily chest, no ad, no Continue")
	var buttons: Array[Button] = menu.focus_order()
	# Home revamp 8: Play, Levels, Shop, Book, Tank, Skins, Settings (was Levels first).
	var order: Array[String] = []
	for button: Button in buttons:
		order.append(button.text)
	assert_eq(order, ["Play", "Levels", "Shop", "Book", "Tank", "Skins", "Settings"] as Array[String], "the focus order of Home revamp 8")
	for index: int in range(buttons.size()):
		assert_eq(buttons[index].get_node(buttons[index].focus_next), buttons[(index + 1) % buttons.size()], "focus goes %d -> next" % index)
	# Home revamp 9: no chest band (the node and its check go).
	assert_eq(menu.get_node_or_null("%ChestBand"), null, "no chest band")
	await _stop_after_menu()
	return true


func test_the_book_dot_hook_and_the_book_button_opens_nothing() -> bool:
	await _start(0)
	await _open_menu()
	var menu: MainMenuScreen = _ui.menu_screen
	assert_true(not menu.book_new_visible(), "no dot by default")
	menu.set_book_new(true)
	assert_true(menu.book_new_visible(), "the hook lights the gold dot")
	menu.set_book_new(false)
	assert_true(not menu.book_new_visible(), "and clears it")
	var seen: Array[int] = [0]
	_ui.menu_book_pressed.connect(func() -> void: seen[0] += 1)
	_tap_button(menu.book_button())
	assert_eq(seen[0], 1, "the Book button is re-emitted as menu_book_pressed")
	assert_true(not _ui.shop_open() and not _ui.settings_screen.is_open(), "it opens nothing yet (M2-11 connects the signal)")
	await _stop_after_menu()
	return true


func test_the_menu_lock_applies_to_the_shop_and_book_buttons() -> bool:
	await _start(0)
	_ui.show_menu(0, false)
	await step_physics(2)
	assert_true(not _ui.menu_accepts_input(), "the entry is running")
	var seen: Array[int] = [0]
	_ui.menu_book_pressed.connect(func() -> void: seen[0] += 1)
	_tap_button(_ui.menu_screen.shop_button())
	_tap_button(_ui.menu_screen.book_button())
	assert_true(not _ui.shop_open() and seen[0] == 0, "a press during the entry is lost, not queued")
	await _open_menu()
	assert_true(_ui.menu_accepts_input(), "the lock ends with the entry")
	_tap_button(_ui.menu_screen.shop_button())
	assert_true(_ui.shop_open(), "now the Shop opens")
	assert_true(not _ui.menu_accepts_input(), "the menu ignores input under the Shop")
	await _stop_after_menu()
	return true


func test_the_entry_is_still_four_steps_of_0_43_s_with_the_best_score_in_step_two() -> bool:
	assert_true(is_equal_approx(UiMotion.MENU_ENTRY_TOTAL_S, 0.43), "the entry total is 0.43 s")
	await _start(5)
	_ui.show_menu(0, false)
	var menu: MainMenuScreen = _ui.menu_screen
	await step_physics(1)
	var best: Control = menu.get_node("Safe/Layout/BestCenter") as Control
	assert_true(best.modulate.a < 1.0, "the best score is still entering on the first frame")
	await _open_menu()
	assert_true(absf(best.modulate.a - 1.0) < 0.001, "the best score ends fully shown")
	await _stop_after_menu()
	return true


## Home revamp 9 (SOU-228, m2 2.4 row): rewritten, not deleted. It said "no coin pill at
## launch or after a game" (Board 2026-12-06); the pill is back (Board 2026-12-17): it
## shows the balance on launch and counts to the new one after a game (H15).
func test_the_menu_shows_the_balance_on_launch_and_the_new_one_after_a_game() -> bool:
	await _start(100)
	await _open_menu()
	assert_eq(_ui.menu_screen.coin_text(), "100", "launch: the pill shows the saved balance")
	assert_true(not _ui.menu_screen.coin_pill().is_counting(), "launch: at once, no count")
	_economy.grant_coins(50)
	_ui.show_menu(0, true)
	await step_physics(2)
	assert_eq(_ui.menu_screen.coin_text(), "100", "the return from a game: the old balance during the cross-fade")
	await step_physics(60)
	assert_eq(_ui.menu_screen.coin_text(), "150", "then it ends on the new balance")
	await _stop_after_menu()
	return true


# --- Shop (8.3, 3.6, AC-21, AC-22) -------------------------------------------------

func test_the_shop_has_three_cards_in_order_with_the_design_text() -> bool:
	await _start(100)
	await _open_menu()
	_ui.open_shop_from_menu()
	await step_physics(24)
	var cards: Array[ShopCard] = _ui.shop_screen.cards()
	assert_eq(cards.size(), 3, "three cards")
	assert_eq(cards[0].name_text(), "Pop", "Pop first")
	assert_eq(cards[1].name_text(), "Shrink", "Shrink second")
	assert_eq(cards[2].name_text(), "Wave now", "Wave now third")
	assert_eq(cards[0].effect_text(), "Remove one piece.", "Pop's line")
	assert_eq(cards[1].effect_text(), "Make one piece smaller.", "Shrink's line")
	assert_eq(cards[2].effect_text(), "Sweep the small ones away.", "Wave's line")
	# Phase 3 (SOU-236, phase3-design.md 9, the row for line 284): was "Owned 1/3"; the
	# word "Owned" is its own label now and the count reads "1 / 3", with the pips.
	assert_eq(cards[0].owned_text(), "1 / 3", "a new install owns one of each")
	assert_eq(cards[0].pips_on(), 1, "one pip on")
	assert_eq(cards[0].buy_button().text, "90", "Pop's price comes from the data file (90)")
	assert_eq(cards[1].buy_button().text, "60", "Shrink 60")
	assert_eq(cards[2].buy_button().text, "45", "Wave 45")
	assert_eq(_ui.shop_screen.coin_pill().text(), "100", "the pill shows the balance")
	for card: ShopCard in cards:
		var buy: Rect2 = card.buy_button().get_global_rect()
		assert_true(buy.size.x >= 260.0 - 0.5 and buy.size.y >= 136.0 - 0.5, "a Buy button is at least 260 x 136 (%s)" % buy.size)
	await _stop_after_menu()
	return true


## Phase 3 (SOU-236, phase3-design.md 9, the row for lines 296 to 330): was "cards >= 270 at
## three sizes; close button 132 and clear of the pill; `Panel/Banner` below the top row";
## now the rectangles of 6.2 (+/- 2) at the 8 sizes (the four sizes, without and with
## insets T 120 / B 60), no close button (`close_button()` is gone), the ribbon at S_top;
## the Buy centre below 0.30 H is kept.
func test_the_shop_layout_at_the_eight_sizes() -> bool:
	await _start(100)
	await _open_menu()
	_ui.open_shop_from_menu()
	var shop: ShopScreen = _ui.shop_screen
	for size: Vector2i in [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]:
		for insets: Vector2 in [Vector2.ZERO, Vector2(120.0, 60.0)]:
			shop.set_insets(insets.x, insets.y)
			await _resize(size)
			var tag: String = "%dx%d T%d" % [size.x, size.y, int(insets.x)]
			var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(float(size.x), float(size.y)))
			var cx: float = float(size.x) * 0.5
			var s_top: float = insets.x + 24.0
			var s_bot: float = float(size.y) - insets.y - 56.0
			var tops: Array[float] = [s_bot - 1108.0, s_bot - 784.0, s_bot - 460.0]
			for index: int in range(3):
				var card: ShopCard = shop.cards()[index]
				var rect: Rect2 = card.get_global_rect()
				assert_true(absf(rect.position.x - (cx - 476.0)) <= 2.0 and absf(rect.position.y - tops[index]) <= 2.0, "%s: card %d at S_bot - %d (%s)" % [tag, index + 1, int(s_bot - tops[index]), rect.position])
				assert_true(absf(rect.size.x - 952.0) <= 2.0 and absf(rect.size.y - 300.0) <= 2.0, "%s: a card is 952 x 300 (%s)" % [tag, rect.size])
				var buy: Rect2 = card.buy_button().get_global_rect()
				assert_true(buy.get_center().y >= screen.size.y * 0.30, "%s: a Buy button is in the lower 70%% of the screen" % tag)
				assert_true(screen.encloses(buy), "%s: a Buy button is on screen" % tag)
				assert_true(rect.encloses(buy), "%s: the Buy button sits inside its card" % tag)
			var strip: Rect2 = shop.chest_strip().get_global_rect()
			assert_true(absf(strip.position.y - (s_bot - 1282.0)) <= 2.0 and absf(strip.size.y - 150.0) <= 2.0, "%s: the strip slot at S_bot - 1282 (%s)" % [tag, strip])
			var back: Rect2 = shop.back_button().get_global_rect()
			assert_true(absf(back.position.y - (s_bot - 136.0)) <= 2.0 and absf(back.size.y - 136.0) <= 2.0 and absf(back.size.x - 952.0) <= 2.0, "%s: Back 952 x 136 ends at S_bot (%s)" % [tag, back])
			var pill: Rect2 = shop.coin_pill().get_global_rect()
			assert_true(absf(pill.end.x - (cx + 500.0)) <= 2.0 and absf(pill.get_center().y - (s_top + 60.0)) <= 2.0, "%s: the pill is top right (%s)" % [tag, pill])
			var ribbon: Rect2 = shop.title_ribbon().get_global_rect()
			assert_true(absf(ribbon.position.x - (cx - 500.0)) <= 2.0 and ribbon.position.y >= s_top - 2.0 and ribbon.end.y <= s_top + 122.0, "%s: the ribbon at cx - 500, S_top (%s)" % [tag, ribbon])
			assert_eq(shop.title_label().text, "Shop", "%s: the ribbon reads Shop" % tag)
			assert_true(not ribbon.intersects(pill), "%s: the ribbon and the pill do not overlap" % tag)
	assert_true(not shop.has_method("close_button"), "no close button")
	shop.set_insets(0.0, 0.0)
	await _stop_after_menu()
	return true


func test_buy_with_enough_coins_charges_adds_one_saves_and_asks_no_confirm() -> bool:
	await _start(100)
	await _open_menu()
	_ui.open_shop_from_menu()
	var shop: ShopScreen = _ui.shop_screen
	var bought: Array = []
	shop.purchased.connect(func(id: String, price: int) -> void: bought.append([id, price]))
	var pop: ShopCard = shop.card_for(ProgressStore.POWER_UP_POP)
	_tap_button(pop.buy_button())
	assert_eq(_economy.coins(), 10, "one tap: 100 - 90 = 10 coins")
	assert_eq(_economy.owned("pop"), 2, "Pop x2")
	assert_eq(bought, [["pop", 90]], "purchased was emitted once with the id and the price")
	# Phase 3 (SOU-236, phase3-design.md 9, the row for line 344): was "Owned 2/3".
	assert_eq(pop.owned_text(), "2 / 3", "the card shows the new count")
	assert_eq(pop.pips_on(), 2, "two pips on")
	assert_true(pop.is_animating(), "the card bounces")
	assert_eq(shop.coin_pill().balance_value(), 10, "the pill goes to 10")
	assert_true(shop.coin_pill().is_counting(), "and counts down (0.3 s)")
	var saved: ProgressStore = ProgressStore.load_from(Balance.load_default(), PROGRESS_PATH)
	assert_eq(saved.coins, 10, "the file has the new balance at once")
	assert_eq(saved.power_up_count("pop"), 2, "and the new count")
	await step_physics(30)
	assert_eq(shop.coin_pill().text(), "10", "the pill shows 10 after the count")
	assert_true(pop.get_global_transform().get_scale().x < 1.001, "the bounce ended")
	# The other cards follow the new balance: 10 coins buys nothing now.
	assert_eq(shop.card_for("shrink").buy_button().state, Economy.BuyResult.NOT_ENOUGH_COINS, "Shrink is out of reach now")
	await _stop_after_menu()
	return true


func test_buy_states_not_enough_coins_and_full() -> bool:
	await _start(59)
	await _open_menu()
	_ui.open_shop_from_menu()
	var shop: ShopScreen = _ui.shop_screen
	var refused: Array = []
	shop.buy_refused.connect(func(id: String, result: Economy.BuyResult) -> void: refused.append([id, result]))
	var shrink: ShopCard = shop.card_for("shrink")
	var wave: ShopCard = shop.card_for("wave")
	assert_eq(wave.buy_button().state, Economy.BuyResult.OK, "Wave (45) is affordable with 59")
	assert_eq(shrink.buy_button().state, Economy.BuyResult.NOT_ENOUGH_COINS, "Shrink (60) is not with 59")
	assert_true(not shrink.buy_button().can_buy(), "greyed")
	# Phase 3 (SOU-236, phase3-design.md 6.5): the price is drawn by the row's own label
	# under the caption, so the colour is read there (was the button's `font_color`); the
	# value COIN_SHORT is kept.
	var short_colour: Color = shrink.buy_button().price_colour()
	assert_eq(short_colour, UiTokens.COIN_SHORT, "the price is in the short colour")
	assert_eq(shrink.buy_button().text, "60", "the price still shows")
	assert_true(not shrink.buy_button().disabled, "the button takes the tap on purpose (it shakes)")
	_tap_button(shrink.buy_button())
	assert_eq(_economy.coins(), 59, "a tap changes no coins")
	assert_eq(_economy.owned("shrink"), 1, "and no count")
	assert_eq(refused, [["shrink", Economy.BuyResult.NOT_ENOUGH_COINS]], "buy_refused reports why")
	assert_true(shrink.is_animating(), "the button shakes")
	await step_physics(20)
	assert_true(not shrink.is_animating() and is_zero_approx(shrink.buy_button().position.x), "the shake ends where the button started")
	# Full: owned 3/3.
	_economy.store.power_ups["wave"] = 3
	_economy.store.coins = 500
	shop.refresh()
	assert_eq(wave.buy_button().state, Economy.BuyResult.INVENTORY_FULL, "3/3 owned: full, even with 500 coins")
	assert_eq(wave.buy_button().text, "", "no price when full")
	# Phase 3 (SOU-236, phase3-design.md 9, the row for lines 388, 389 and 390): was the check
	# icon `BuyButton.CHECK_ICON` and "Owned 3/3"; now the caption "Full", `state_owned` and the
	# count "3 / 3".
	assert_eq(wave.buy_button().caption_text(), "Full", "the caption Full")
	assert_true(wave.buy_button().icon_texture() == ShopBuyButton.FULL_ICON, "the state_owned icon")
	assert_true(not wave.buy_button().can_buy(), "can_buy() is false")
	assert_eq(wave.owned_text(), "3 / 3", "the count says 3 / 3")
	assert_eq(wave.pips_on(), 3, "three pips on")
	_tap_button(wave.buy_button())
	assert_eq(_economy.owned("wave"), 3, "a tap on Full keeps 3")
	assert_eq(_economy.coins(), 500, "and keeps the coins")
	assert_eq(refused[1], ["wave", Economy.BuyResult.INVENTORY_FULL], "buy_refused says full")
	# Normal again after a refresh with space.
	_economy.store.power_ups["wave"] = 2
	shop.refresh()
	assert_true(wave.buy_button().can_buy(), "back to the gold button")
	assert_eq(wave.buy_button().text, "45", "with the price")
	await _stop_after_menu()
	return true


func test_prices_follow_the_data_file() -> bool:
	await _start(1000)
	await _open_menu()
	_ui.open_shop_from_menu()
	var balance: Balance = _economy.balance
	for card: ShopCard in _ui.shop_screen.cards():
		assert_eq(card.buy_button().text, UiFormat.score(balance.get_int("powerup_%s_price" % card.power_up)), "%s shows its data price" % card.power_up)
		assert_eq(_economy.price(card.power_up), balance.get_int("powerup_%s_price" % card.power_up), "and is charged it")
	await _stop_after_menu()
	return true


## Phase 3 (SOU-236, phase3-design.md 9, the row for lines 427 to 429): the close button's
## check ("the close button is Back") is removed with the button; Back and Android Back are
## kept.
func test_shop_back_and_android_back_return_to_the_menu() -> bool:
	await _start(100)
	await _open_menu()
	_tap_button(_ui.menu_screen.shop_button())
	assert_true(_ui.shop_open() and _ui.shop_origin() == UiRoot.ShopOrigin.MENU, "opened from the menu")
	assert_true(_ui.menu_open(), "the menu is still the screen beneath")
	_tap_button(_ui.shop_screen.card_for("pop").buy_button())
	_tap_button(_ui.shop_screen.back_button())
	assert_true(not _ui.shop_open() and _ui.menu_open(), "Back returns to the menu")
	assert_eq(_economy.coins(), 10, "the purchase is kept, and the menu shows no balance")
	assert_true(_ui.menu_accepts_input(), "the menu answers at once")
	assert_true(not _ui.shop_screen.has_method("close_button"), "there is no close button")
	_ui.open_shop_from_menu()
	assert_true(_ui.handle_back(), "Android Back closes the Shop")
	assert_true(not _ui.shop_open() and _ui.menu_open(), "and shows the menu")
	assert_true(not _ui.handle_back(), "a Back with no Shop open is not taken")
	assert_true(not _ui.shop_screen.visible, "the Shop is hidden")
	await _stop_after_menu()
	return true


func test_shop_opened_from_pause_does_not_exist_and_the_hud_shows_no_coins() -> bool:
	await _start(100)
	# AC-6, AC-21: no Shop button in Pause; the HUD has no coin number.
	var pause_texts: Array[String] = []
	for node: Node in _ui.pause_screen.find_children("*", "Button", true, false):
		pause_texts.append((node as Button).text)
	assert_true(not pause_texts.has("Shop"), "Pause has no Shop button")
	assert_true(_ui.hud.find_children("*", "CoinPill", true, false).is_empty(), "the HUD has no coin pill")
	await _stop_after_menu()
	return true


# --- Game Over (8.6, AC-5, AC-56) --------------------------------------------------

func test_game_over_order_play_again_home_shop_in_one_column() -> bool:
	await _start(100)
	await _open_game_over()
	var over: GameOverScreen = _ui.game_over_screen
	assert_eq(over.buttons()[0], over.play_again_button(), "Play again first")
	assert_eq(over.buttons()[1], over.home_button(), "Home second")
	assert_eq(over.buttons()[2], over.shop_button(), "Shop third")
	# Phase 4 (SOU-245, phase4-screens.md 2.2 and part 10): the rectangles of 2.2 (+/- 2)
	# at the eight sizes (the tablet and the insets added); gaps exactly 16; Shop's bottom
	# on S_bot - 48 (S_bot = H - B - 56).
	var sizes: Array[Vector2i] = SIZES + ([Vector2i(1440, 1920)] as Array[Vector2i])
	for size: Vector2i in sizes:
		for insets: Vector2 in [Vector2.ZERO, Vector2(120.0, 60.0)]:
			await _resize(size)
			# After the resize: UiRoot pushes the device's (desktop: zero) insets on it.
			over.set_insets(insets.x, insets.y)
			await tree().process_frame
			await tree().process_frame
			var tag: String = "%dx%d T%d" % [size.x, size.y, int(insets.x)]
			var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(float(size.x), float(size.y)))
			var cx: float = float(size.x) * 0.5
			var s_bot: float = float(size.y) - insets.y - 56.0
			var p: float = s_bot - 1560.0
			var again: Rect2 = over.play_again_button().get_global_rect()
			var home: Rect2 = over.home_button().get_global_rect()
			var shop: Rect2 = over.shop_button().get_global_rect()
			assert_true(_rect_near(again, Rect2(cx - 428.0, p + 1024.0, 856.0, 184.0)), "%s: Play again at 2.2's rectangle (%s)" % [tag, again])
			assert_true(_rect_near(home, Rect2(cx - 428.0, p + 1224.0, 856.0, 136.0)), "%s: Home at 2.2's rectangle (%s)" % [tag, home])
			assert_true(_rect_near(shop, Rect2(cx - 428.0, p + 1376.0, 856.0, 136.0)), "%s: Shop at 2.2's rectangle (%s)" % [tag, shop])
			assert_true(absf(home.position.y - again.end.y - 16.0) <= 1.0, "%s: Home is 16 below Play again (gap %.0f)" % [tag, home.position.y - again.end.y])
			assert_true(absf(shop.position.y - home.end.y - 16.0) <= 1.0, "%s: Shop is 16 below Home (gap %.0f)" % [tag, shop.position.y - home.end.y])
			assert_true(absf(again.get_center().x - home.get_center().x) < 1.0 and absf(home.get_center().x - shop.get_center().x) < 1.0, "%s: one column, nothing beside Play again" % tag)
			assert_true(again.size.y > home.size.y and again.size.x * again.size.y > home.size.x * home.size.y, "%s: Play again is the largest" % tag)
			assert_true(shop.size.x <= home.size.x + 0.5 and shop.size.y <= home.size.y + 0.5, "%s: Shop is no larger than Home" % tag)
			assert_true(home.size.y >= 136.0 - 0.5 and shop.size.y >= 136.0 - 0.5, "%s: Home and Shop are at least 136 px tall" % tag)
			assert_true(home.get_center().y > screen.size.y * 0.5 and shop.get_center().y > screen.size.y * 0.5, "%s: Home and Shop are in the lower half" % tag)
			assert_true(screen.encloses(again) and screen.encloses(shop), "%s: the buttons are on screen" % tag)
			assert_true(absf(shop.end.y - (s_bot - 48.0)) <= 1.0, "%s: Shop ends at S_bot - 48 (%.0f)" % [tag, shop.end.y])
			var panel: Rect2 = (over.get_node("Safe/Layout/Panel") as Control).get_global_rect()
			var banner: Rect2 = (over.get_node("Safe/Layout/Panel/Banner") as Control).get_global_rect()
			assert_true(banner.position.y >= 0.0 and panel.position.y >= 0.0, "%s: the title is not pushed off the top (banner top %.0f)" % [tag, banner.position.y])
	over.set_insets(0.0, 0.0)
	await _stop_after_menu()
	return true


func _rect_near(actual: Rect2, expected: Rect2, tolerance: float = 2.0) -> bool:
	return absf(actual.position.x - expected.position.x) <= tolerance and absf(actual.position.y - expected.position.y) <= tolerance \
			and absf(actual.size.x - expected.size.x) <= tolerance and absf(actual.size.y - expected.size.y) <= tolerance


func test_game_over_with_the_coin_and_book_rows_still_fits_the_screen() -> bool:
	await _start(100)
	await _open_game_over()
	var over: GameOverScreen = _ui.game_over_screen
	over.show_coins(167, 1407, false)
	var sizes: Array[int] = [3, 4, 5, 6, 7, 8, 9]
	over.show_book_unlocks(sizes, 30)
	for size: Vector2i in SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(1080.0, float(size.y)))
		var banner: Rect2 = (over.get_node("Safe/Layout/Panel/Banner") as Control).get_global_rect()
		var coin: Rect2 = (over.get_node("%CoinBox") as Control).get_global_rect()
		var creature: Rect2 = (over.get_node("%CreatureBox") as Control).get_global_rect()
		var book: Rect2 = (over.get_node("%BookRow") as Control).get_global_rect()
		var revive_slot: Rect2 = over.ad_slot().get_global_rect()
		var again: Rect2 = over.play_again_button().get_global_rect()
		assert_true(banner.position.y >= 0.0, "%s: the banner is on screen (top %.0f)" % [tag, banner.position.y])
		# Phase 4 (SOU-245, phase4-screens.md 2.1, part 10): the two cells side by side
		# (the creature left of the coins, same y), the book row under both and above the
		# Revive slot.
		assert_true(creature.end.x <= coin.position.x and absf(creature.position.y - coin.position.y) <= 0.5, "%s: the creature cell is left of the coins cell, at the same y" % tag)
		assert_true(book.position.y >= maxf(coin.end.y, creature.end.y) - 0.5 and book.end.y <= revive_slot.position.y and revive_slot.end.y <= again.position.y, "%s: the book row is under both cells and above the Revive slot" % tag)
		assert_true(screen.encloses(coin) and screen.encloses(book), "%s: both rows are on screen" % tag)
	await _stop_after_menu()
	return true


func test_the_coin_countup_method_counts_bounces_and_skips() -> bool:
	await _start(1240)
	await _open_game_over()
	var over: GameOverScreen = _ui.game_over_screen
	var tunables: Balance = Balance.load_default()
	# The duration is clamp(0.02 x N, 0.4, 1.2) s (9.1, AC-5).
	assert_true(is_equal_approx(GameOverScreen.countup_seconds(38, tunables), 0.76), "38 coins: 0.76 s")
	assert_true(is_equal_approx(GameOverScreen.countup_seconds(5, tunables), 0.4), "5 coins: the 0.4 s floor")
	assert_true(is_equal_approx(GameOverScreen.countup_seconds(500, tunables), 1.2), "500 coins: the 1.2 s cap")
	assert_true(not over.coin_row_visible(), "the coin row is hidden until the wiring Task calls show_coins")
	var steps: Array = []
	over.coin_stepped.connect(func(index: int, count: int, pitch: float) -> void: steps.append([index, count, pitch]))
	var finished: Array[int] = [0]
	over.coin_countup_finished.connect(func() -> void: finished[0] += 1)
	over.show_coins(38, 1240)
	assert_true(over.coin_row_visible() and over.is_coin_counting(), "the row shows and counts")
	assert_eq(over.coin_text(), "+0", "from 0")
	assert_eq(over.total_text(), "1 202", "the total waits at the balance before the game")
	await step_physics(10)
	assert_true(over.is_coin_counting(), "still counting after 0.17 s")
	var mid: int = int(over.coin_text().substr(1))
	assert_true(mid > 0 and mid < 38, "a number in between (+%d)" % mid)
	await step_physics(60)
	assert_true(not over.is_coin_counting(), "done in under 1.2 s")
	assert_eq(over.coin_text(), "+38", "ends at +38")
	assert_eq(over.total_text(), "1 240", "then the total updates to 1 240")
	assert_eq(steps.size(), 8, "eight coin steps for 38 coins")
	assert_eq(finished[0], 1, "finished once")
	assert_true(is_equal_approx(float(steps[0][2]), 1.0) and is_equal_approx(float(steps[7][2]), 1.5), "the pitch climbs from 1.0 to 1.5")
	for index: int in range(1, steps.size()):
		assert_true(float(steps[index][2]) > float(steps[index - 1][2]), "the pitch rises at step %d" % index)
	assert_eq(_economy.coins(), 1240, "the count-up wrote nothing: the balance is as saved")
	# A few coins give a few steps.
	steps.clear()
	over.show_coins(3, 1243)
	await step_physics(40)
	assert_eq(steps.size(), 3, "3 coins: 3 steps (never more than the coins)")
	assert_eq(over.coin_text(), "+3", "+3")
	# A tap on the panel (not a button) skips to the end.
	steps.clear()
	over.show_coins(120, 1360)
	await step_physics(5)
	assert_true(over.is_coin_counting(), "a long count is running")
	var tap: InputEventMouseButton = InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	over.get_node("Safe/Layout/Panel/Card").gui_input.emit(tap)
	assert_true(not over.is_coin_counting(), "a tap on the panel skips the count")
	assert_eq(over.coin_text(), "+120", "to +120")
	assert_eq(over.total_text(), "1 360", "and the total")
	assert_eq(_economy.coins(), 1240, "the saved balance does not change at the skip")
	# Zero coins: the number just shows, no steps.
	steps.clear()
	over.show_coins(0, 1240)
	assert_eq(over.coin_text(), "+0", "+0")
	assert_true(steps.is_empty() and not over.is_coin_counting(), "nothing to count")
	# Not animated (Reduce Motion): the end state at once.
	over.show_coins(38, 1240, false)
	assert_eq(over.coin_text(), "+38", "no animation: +38 at once")
	await _stop_after_menu()
	return true


func test_the_ui_root_helper_reads_the_total_from_the_economy() -> bool:
	await _start(400)
	await _open_game_over()
	_ui.show_game_over_coins(38, false)
	assert_eq(_ui.game_over_screen.coin_text(), "+38", "the earned coins")
	assert_eq(_ui.game_over_screen.total_text(), "400", "the total is the saved balance")
	await _stop_after_menu()
	return true


func test_the_book_row_shows_five_pictures_then_plus_n_and_hides_when_empty() -> bool:
	await _start(0)
	await _open_game_over()
	var over: GameOverScreen = _ui.game_over_screen
	assert_true(not over.book_row_visible(), "no row when the game unlocked nothing")
	var three: Array[int] = [2, 3, 4]
	over.show_book_unlocks(three, 8)
	assert_true(over.book_row_visible(), "the row shows")
	assert_eq(over.book_picture_count(), 3, "three pictures")
	assert_eq(over.book_more_text(), "", "no +n")
	assert_eq(over.book_coins_text(), "+8", "the book coins")
	var seven: Array[int] = [2, 3, 4, 5, 6, 7, 8]
	over.show_book_unlocks(seven, 40)
	await tree().process_frame
	assert_eq(over.book_picture_count(), 5, "at most five pictures")
	assert_eq(over.book_more_text(), "+2", "then +2")
	var none: Array[int] = []
	over.show_book_unlocks(none, 0)
	assert_true(not over.book_row_visible(), "an empty list hides the row")
	await _stop_after_menu()
	return true


func test_the_book_row_never_counts_into_the_coin_row() -> bool:
	await _start(0)
	await _open_game_over()
	var over: GameOverScreen = _ui.game_over_screen
	over.show_coins(38, 100, false)
	var one: Array[int] = [3]
	over.show_book_unlocks(one, 5)
	assert_eq(over.coin_text(), "+38", "the coin row counts only the game's formula")
	assert_eq(over.book_coins_text(), "+5", "the book row shows its own +N")
	assert_eq(over.total_text(), "100", "the total is the balance after both")
	await _stop_after_menu()
	return true


# --- Shop from Game Over, Back routing (8.5, AC-21) --------------------------------

func test_shop_from_game_over_returns_to_game_over_without_a_replay() -> bool:
	await _start(300)
	await _open_game_over()
	var over: GameOverScreen = _ui.game_over_screen
	over.show_coins(120, 300)
	await step_physics(90)
	assert_true(not over.is_coin_counting(), "the count-up finished")
	var finished: Array[int] = [0]
	over.coin_countup_finished.connect(func() -> void: finished[0] += 1)
	var steps: Array[int] = [0]
	over.coin_stepped.connect(func(_i: int, _n: int, _p: float) -> void: steps[0] += 1)
	_tap_button(over.shop_button())
	assert_true(_ui.shop_open() and _ui.shop_origin() == UiRoot.ShopOrigin.GAME_OVER, "the Shop opens over Game Over")
	assert_true(not over.is_open(), "Game Over is hidden beneath it, so a Back in the same frame finds no Game Over to leave")
	_tap_button(_ui.shop_screen.card_for("wave").buy_button())
	assert_eq(_economy.coins(), 255, "Wave bought for 45")
	_tap_button(_ui.shop_screen.back_button())
	assert_true(not _ui.shop_open() and over.is_open(), "Back returns to Game Over")
	assert_true(not over.is_coin_counting() and steps[0] == 0 and finished[0] == 0, "the count-up is not replayed")
	assert_eq(over.coin_text(), "+120", "the +N is as it was")
	assert_eq(over.total_text(), "255", "the total follows the balance after the purchase")
	# Android Back, as well.
	_ui.open_shop_from_game_over()
	assert_true(_ui.handle_back(), "Android Back closes the Shop")
	assert_true(over.is_open() and not _ui.shop_open(), "and shows Game Over")
	# The Shop cannot open without Game Over (Pause has none).
	over.close()
	_ui.open_shop_from_game_over()
	assert_true(not _ui.shop_open(), "no Shop from a closed Game Over")
	await _stop_after_menu()
	return true


func test_a_new_game_or_home_closes_the_shop_state() -> bool:
	await _start(300)
	await _open_game_over()
	_ui.open_shop_from_game_over()
	assert_true(_ui.shop_open(), "open")
	_ui.show_menu(300, false)
	assert_true(not _ui.shop_open() and _ui.shop_origin() == UiRoot.ShopOrigin.NONE, "showing the menu closes the Shop")
	await _stop_after_menu()
	return true


func test_the_shop_sells_for_coins_only_with_no_ad_or_money_price() -> bool:
	await _start(300)
	await _open_menu()
	_ui.open_shop_from_menu()
	var texts: Array[String] = []
	for node: Node in _ui.shop_screen.find_children("*", "Label", true, false):
		texts.append((node as Label).text.to_lower())
	for node: Node in _ui.shop_screen.find_children("*", "Button", true, false):
		texts.append((node as Button).text.to_lower())
	for text: String in texts:
		for banned: String in ["ad", "watch", "$", "€", "usd", "buy coins", "free"]:
			assert_true(text != banned and not text.contains(banned + " ") and not text.begins_with(banned + " "), "no %s text in the Shop (%s)" % [banned, text])
	await _stop_after_menu()
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
