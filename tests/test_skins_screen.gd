extends TestCase
## M6-10 (SOU-210, m6-design.md 3, 6, 7; AC-1 to AC-4, AC-6 to AC-11, AC-16, AC-18, AC-28):
## the menu row of five and the Skins button's dot, the Skins screen at 1080 x 1920, 2400
## and 2640, the cards and their states, the three previews, the one action button (buy,
## equip, can't afford, locked), the message toast, the sounds (the `SoundStub` cue
## counter) and the equipped creature set the other screens draw. `UiRoot` runs on its own
## with temporary progress and settings files.

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]
## Phase 3 revamp 1 "Sizes": the four sizes, each without and with insets (T 120 / B 60).
const SIZES_8: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]
const INSETS: Array[Vector2] = [Vector2.ZERO, Vector2(120.0, 60.0)]
const CANDY: String = "cs_candy_shore"
const NEON: String = "cs_neon_reef"
const TWILIGHT: String = "pt_twilight_reef"
const PEARL: String = "fx_pearl_shimmer"
const RIBBONS: String = "fx_tide_ribbons"

var SETTINGS_PATH: String = unique_user_path("test_skins_screen_settings.cfg")
var PROGRESS_PATH: String = unique_user_path("test_skins_screen_progress.cfg")

var _ui: UiRoot = null
var _economy: Economy = null
var _settings: SettingsStore = null
var _original_size: Vector2i = Vector2i.ZERO


## These sample the entry or a tween over process frames (see TestCase.real_time_tests).
func real_time_tests() -> Array[String]:
	return [
		"test_the_menu_button_opens_skins_after_the_entry_and_back_returns",
		"test_the_coin_pill_counts_down_and_the_toast_shows",
		"test_the_effect_preview_merges_by_itself_and_replays_every_period",
		"test_the_effect_replay_stops_when_the_tab_or_the_screen_closes",
		"test_under_reduce_motion_the_effect_plays_once_and_on_a_tap",
	]


func _remove_files() -> void:
	for path: String in [SETTINGS_PATH, PROGRESS_PATH, PROGRESS_PATH + ".bak", PROGRESS_PATH + ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _start(coins: int) -> UiRoot:
	_remove_files()
	var balance: Balance = Balance.load_default()
	_economy = Economy.new(ProgressStore.load_from(balance, PROGRESS_PATH), balance)
	_economy.grant_start_inventory()
	_economy.store.coins = coins
	_economy.store.save()
	_settings = SettingsStore.load_from(SETTINGS_PATH)
	_ui = (load(UI_SCENE) as PackedScene).instantiate() as UiRoot
	_ui.setup(_settings, null, _economy)
	_original_size = tree().root.size
	tree().root.add_child(_ui)
	await tree().process_frame
	return _ui


func _stop() -> bool:
	tree().root.size = _original_size
	if _ui != null:
		tree().root.remove_child(_ui)
		_ui.free()
		_ui = null
	_remove_files()
	return true


func _resize(size: Vector2i) -> void:
	tree().root.size = size
	await step_physics(24)
	await tree().process_frame
	await tree().process_frame


## Opens Skins straight over a hidden menu (no entry to wait for).
func _open() -> SkinsScreen:
	_ui.open_skins()
	await step_physics(24)
	await tree().process_frame
	return _ui.skins_screen


func _near(actual: float, expected: float, tolerance: float = 2.0) -> bool:
	return absf(actual - expected) <= tolerance


func _saved() -> ProgressStore:
	return ProgressStore.load_from(Balance.load_default(), PROGRESS_PATH)


func _select(screen: SkinsScreen, category: String, skin_id: String) -> void:
	screen.select_category(category)
	screen.card_for(skin_id).pressed.emit()


## Opens the menu and waits for it to be ready for the row checks.
func _open_menu() -> void:
	_ui.show_menu(0, false)
	for _frame: int in range(80):
		if _ui.menu_accepts_input():
			break
		await step_physics(1)
	await step_physics(8)
	await tree().process_frame


# --- AC-1: the menu row of five -----------------------------------------------------------

func test_the_menu_row_is_shop_book_aquarium_skins_settings_of_168_by_176() -> bool:
	await _start(0)
	for size: Vector2i in SIZES:
		await _resize(size)
		await _open_menu()
		var menu: MainMenuScreen = _ui.menu_screen
		var row: Array[Button] = menu.row_buttons()
		assert_eq(row.size(), 5, "five buttons in the row at %s" % size)
		assert_true(row[0] == menu.shop_button() and row[1] == menu.book_button() and row[2] == menu.aquarium_button()
				and row[3] == menu.skins_button() and row[4] == menu.settings_button(), "Shop, Book, Aquarium, Skins, Settings")
		assert_eq(menu.skins_button().text, "Skins", "the label is Skins")
		for index: int in range(row.size()):
			var rect: Rect2 = row[index].get_global_rect()
			assert_true(is_equal_approx(rect.size.x, UiTokens.MENU_ROW5_BUTTON.x), "%s is 168 px wide (%s)" % [row[index].name, rect.size.x])
			# Home revamp 9, m6 3.2 row (SOU-228): MENU_ROW5_BUTTON is 168 x 176 (was 140).
			assert_true(rect.size.y >= float(UiTokens.TOUCH_MIN) and rect.size.y <= UiTokens.MENU_ROW5_BUTTON.y + 8.0, "%s is about 176 px tall and at least 132 (%s)" % [row[index].name, rect.size.y])
			if index > 0:
				var gap: float = rect.position.x - row[index - 1].get_global_rect().end.x
				assert_true(is_equal_approx(gap, float(UiTokens.MENU_ROW5_GAP)), "28 px between buttons (%s)" % gap)
		var screen_size: Vector2 = Vector2(tree().root.size)
		# Home revamp 9, m6 3.2 row: the row hangs from S_bot, 56 px above the bottom edge
		# (was centred at 82 % of the height).
		var bottom: float = row[0].get_global_rect().end.y
		assert_true(absf(bottom - (screen_size.y - float(UiTokens.MENU_BOTTOM_GAP))) <= 0.5, "the row ends on S_bot (%s)" % bottom)
		assert_true(row[0].get_global_rect().position.x >= 0.0 and row[4].get_global_rect().end.x <= screen_size.x, "inside the screen")
		assert_true(row[0].get_global_rect().end.y <= screen_size.y, "nothing under the bottom edge")
		# Every label sits on one line in its button and shares one size.
		var font_size: int = row[0].get_theme_font_size("font_size")
		for button: Button in row:
			assert_eq(button.get_theme_font_size("font_size"), font_size, "one label size across the row")
			var font: Font = button.get_theme_font("font")
			var wide: float = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
			assert_true(wide <= button.size.x, "%s fits its button" % button.text)
	return _stop()


func test_the_focus_order_has_skins_between_aquarium_and_settings() -> bool:
	await _start(0)
	var menu: MainMenuScreen = _ui.menu_screen
	var order: Array[Button] = menu.focus_order()
	assert_eq(order.size(), 7, "seven buttons")
	var names: Array[String] = []
	for button: Button in order:
		names.append(button.name)
	# Home revamp 8 (SOU-228): Play first, then Levels (was Levels, Play).
	assert_eq(names, ["PlayButton", "LevelsButton", "ShopButton", "BookButton", "AquariumButton", "SkinsButton", "SettingsButton"], "Play, Levels, Shop, Book, Aquarium, Skins, Settings")
	for index: int in range(order.size()):
		assert_eq(order[index].focus_next, order[(index + 1) % order.size()].get_path(), "focus_next of %s" % order[index].name)
		assert_eq(order[index].focus_previous, order[(index + order.size() - 1) % order.size()].get_path(), "focus_previous of %s" % order[index].name)
	assert_true(menu.buttons().has(menu.skins_button()), "Skins is one of the menu buttons")
	assert_eq(menu.entry_total_s(), UiMotion.MENU_ELEMENT_S + UiMotion.MENU_STAGGER_S * 4.0, "the entry is still five steps, 0.49 s")
	return _stop()


# --- AC-1, AC-2: the dot, opening and the way back ---------------------------------------

func test_the_skins_dot_lights_only_for_an_unseen_earned_skin() -> bool:
	await _start(0)
	_ui.show_menu(0, false)
	assert_true(not _ui.menu_screen.skins_new_visible(), "no dot on a new install")
	# A skin becoming affordable gives none (pillar 4).
	_economy.store.coins = 99999
	_ui.show_menu(0, false)
	assert_true(not _ui.menu_screen.skins_new_visible(), "affordable is no reason for a dot")
	_economy.store.unlock_all_earned_skins()
	_economy.store.save()
	_ui.show_menu(0, false)
	assert_true(_ui.menu_screen.skins_new_visible(), "an unlocked earned skin lights the dot")
	var screen: SkinsScreen = await _open()
	assert_true(not _ui.menu_screen.skins_new_visible(), "opening the screen puts it out")
	_ui.close_skins()
	assert_true(not _ui.menu_screen.skins_new_visible(), "and it stays out after the screen closes")
	assert_true(_saved().is_skin_seen(PEARL), "the seen mark is saved")
	assert_true(screen != null, "the screen exists")
	return _stop()


func test_the_menu_button_opens_skins_after_the_entry_and_back_returns() -> bool:
	await _start(0)
	_ui.show_menu(0, false)
	await step_physics(2)
	assert_true(not _ui.menu_accepts_input(), "the entry is running")
	_ui.menu_screen.skins_button().pressed.emit()
	assert_true(not _ui.skins_open(), "a press during the entry is lost, not queued")
	for _frame: int in range(80):
		if _ui.menu_accepts_input():
			break
		await step_physics(1)
	await tree().process_frame
	var seen: Array[int] = [0]
	_ui.menu_skins_pressed.connect(func() -> void: seen[0] += 1)
	_ui.menu_screen.skins_button().pressed.emit()
	assert_eq(seen[0], 1, "the button is re-emitted once the menu accepts input")
	assert_true(_ui.skins_open(), "Skins opens over the menu")
	assert_true(not _ui.menu_accepts_input(), "the menu ignores input under it")
	assert_true(not _ui.hud.visible or not _ui.hud.is_visible_in_tree(), "no game is on screen")
	assert_true(not _ui.overlay_open(), "it is not an overlay of a game")
	assert_true(_ui.handle_back(), "Android Back is taken")
	assert_true(not _ui.skins_open(), "one press leaves")
	assert_true(_ui.menu_open(), "the menu is still there")
	# The Back button does the same.
	_ui.open_skins()
	_ui.skins_screen.back_button().pressed.emit()
	assert_true(not _ui.skins_open(), "the Back button leaves too")
	await tree().process_frame
	return _stop()


func test_skins_is_not_reachable_from_pause_game_over_the_map_or_the_shop() -> bool:
	await _start(0)
	var open_calls: Array[Callable] = [_ui.open_shop_from_menu, _ui.open_levels, _ui.open_settings]
	for call: Callable in open_calls:
		call.call()
		assert_true(not _ui.skins_open(), "no way into Skins from there")
		_ui._close_overlays()
	for node: Node in _ui.find_children("*", "Button", true, false):
		if node == _ui.menu_screen.skins_button():
			continue
		assert_true(not (node as Button).pressed.get_connections().any(func(link: Dictionary) -> bool: return str(link["callable"]).contains("open_skins")), "no other button opens Skins")
	return _stop()


# --- AC-3, AC-4: the layout ------------------------------------------------------------------

## Phase 3 revamp 9 row "test_skins_screen.gd 229 to 257" (SOU-235): the rectangles of
## 2.2 (+/- 2) at the 8 sizes (adds 1440 x 1920 and the insets) and the bar ending on
## S_bot replace "stacked without overlap at three sizes, preview >= 520, chips >= 0.64 H,
## strip and bar >= 0.70 H, bar above H - 32"; the rest is kept.
func test_the_screen_layout_at_three_sizes() -> bool:
	await _start(1000)
	for size: Vector2i in SIZES_8:
		for insets: Vector2 in INSETS:
			tree().root.size = size
			await step_physics(4)
			_ui.skins_screen.set_insets(insets.x, insets.y)
			var screen: SkinsScreen = await _open()
			# The 0.24 s pop scales the content: measure after it ended.
			await step_physics(8)
			await tree().process_frame
			var height: float = float(size.y)
			var tag: String = "%s T%d/B%d" % [size, int(insets.x), int(insets.y)]
			var cx: float = float(size.x) * 0.5
			var s_top: float = insets.x + 24.0
			var s_bot: float = height - insets.y - 56.0
			var preview: Rect2 = screen.preview().get_global_rect()
			var chips: Rect2 = screen.chips_row().get_global_rect()
			var strip: Rect2 = screen.strip().get_global_rect()
			var back: Rect2 = screen.back_button().get_global_rect()
			var action: Rect2 = screen.action_button().get_global_rect()
			var pill: Rect2 = screen.coin_pill().get_global_rect()
			for rect: Rect2 in [preview, chips, strip, back, action, pill]:
				assert_true(rect.position.x >= 0.0 and rect.end.x <= float(size.x) and rect.position.y >= 0.0 and rect.end.y <= height, "on screen at %s (%s)" % [tag, rect])
			assert_true(preview.end.y <= chips.position.y and chips.end.y <= strip.position.y and strip.end.y <= back.position.y, "header, preview, chips, strip, bar stack without overlap at %s" % tag)
			assert_true(pill.end.y <= preview.position.y, "the coin pill is in the header, above the preview (%s, %s)" % [pill, preview])
			assert_true(_near(preview.position.x, cx - 476.0) and _near(preview.size.x, 952.0) and _near(preview.position.y, s_top + 144.0) and _near(preview.end.y, s_bot - 620.0), "%s: the stage is 952 wide, S_top + 144 to S_bot - 620 (%s)" % [tag, preview])
			assert_true(_near(chips.position.y, s_bot - 596.0) and _near(chips.size.x, 448.0) and _near(chips.position.x, cx - 224.0), "%s: the tabs are 448 x 136 at cx - 224, S_bot - 596 (%s)" % [tag, chips])
			assert_true(_near(strip.position.x, cx - 476.0) and _near(strip.position.y, s_bot - 440.0) and _near(strip.size.x, 952.0) and _near(strip.size.y, 280.0), "%s: the strip is 952 x 280 at S_bot - 440 (%s)" % [tag, strip])
			assert_true(_near(back.position.x, cx - 476.0) and _near(back.position.y, s_bot - 136.0) and _near(back.size.x, 300.0), "%s: Back is 300 x 136 at the bar's left (%s)" % [tag, back])
			assert_true(_near(action.end.x, cx + 476.0) and _near(action.size.x, 628.0) and _near(action.position.x - back.end.x, 24.0), "%s: the action is 628 x 136, 24 right of Back (%s)" % [tag, action])
			assert_true(_near(back.end.y, s_bot), "%s: the bar ends on S_bot" % tag)
			for chip: Button in screen.chip_buttons():
				assert_true(chip.size.x >= 96.0 and chip.size.y >= 96.0 and chip.size.x >= float(UiTokens.TOUCH_MIN), "a chip is at least 96 px (%s)" % chip.size)
			assert_true(back.size.y >= float(UiTokens.TOUCH_MIN) and action.size.y >= float(UiTokens.TOUCH_MIN), "the bar buttons are at least 136 px tall")
			assert_true(back.size.x >= 48.0 * 2.75 and action.size.x >= 48.0 * 2.75, "and at least 48 dp wide")
			for card: SkinCard in screen.cards():
				assert_true(card.size.x >= 200.0 and card.size.y >= 200.0, "a card is a big target")
				assert_true(card.get_global_rect().position.y >= strip.position.y - 0.5 and card.get_global_rect().end.y <= strip.end.y + 0.5, "the card sits inside the strip")
			_ui.close_skins()
	_ui.skins_screen.set_insets(0.0, 0.0)
	return _stop()


## Phase 3 revamp 9 row "same, 260 to 268": the stage grows by exactly 480 and 720 (2.2)
## replaces "the preview grows by > 400 then > 200".
func test_the_extra_height_of_a_taller_screen_goes_to_the_preview() -> bool:
	await _start(0)
	var heights: Array[float] = []
	for size: Vector2i in SIZES:
		await _resize(size)
		var screen: SkinsScreen = await _open()
		heights.append(screen.preview().size.y)
		_ui.close_skins()
	assert_true(_near(heights[0], 1076.0) and _near(heights[1] - heights[0], 480.0) and _near(heights[2] - heights[0], 720.0), "the stage is 1076 and grows by 480 and 720: %s" % [heights])
	return _stop()


func test_the_chips_show_only_categories_with_content() -> bool:
	await _start(0)
	var screen: SkinsScreen = await _open()
	assert_eq(screen.rules().categories(), [SkinCatalog.CATEGORY_CREATURE_SET, SkinCatalog.CATEGORY_POOL_THEME, SkinCatalog.CATEGORY_MERGE_EFFECT], "three categories in wave 1")
	assert_eq(screen.chip_buttons().size(), 3, "three chips")
	assert_eq(screen.current_category(), SkinCatalog.CATEGORY_CREATURE_SET, "the first chip is selected on opening")
	screen.chip_buttons()[1].pressed.emit()
	assert_eq(screen.current_category(), SkinCatalog.CATEGORY_POOL_THEME, "a chip opens its cards")
	_ui.close_skins()
	await _open()
	assert_eq(_ui.skins_screen.current_category(), SkinCatalog.CATEGORY_CREATURE_SET, "the screen opens on the first chip again")
	for chip: Button in _ui.skins_screen.chip_buttons():
		assert_true(chip.tooltip_text != "" and chip.text == "", "a chip is icon only with a name as its tooltip")
	return _stop()


# --- AC-6, AC-8 to AC-11: cards, selecting, buying, equipping ----------------------------------

func test_the_default_is_the_first_card_and_is_equipped_on_a_new_install() -> bool:
	await _start(0)
	var screen: SkinsScreen = await _open()
	for category: String in screen.rules().categories():
		screen.select_category(category)
		var cards: Array[SkinCard] = screen.cards()
		assert_true(cards.size() >= 1, "%s has cards" % category)
		assert_eq(cards[0].skin_id, screen.rules().catalog.default_of(category), "the default (Classic) is the first card of %s" % category)
		assert_eq(cards[0].state, Skins.Action.EQUIPPED, "and is equipped on a new install")
		# Phase 3 revamp 9 row "same, 299, 344": the `badge_equipped` seal and the state
		# line's `badge_equipped` icon replace the gold ring and the check.
		assert_true(cards[0].seal_visible() and cards[0].state_icon_texture() == SkinCard.EQUIPPED_ART, "the seal and the equipped mark show")
		assert_eq(screen.selected_skin(), cards[0].skin_id, "the equipped card is selected on opening a chip")
	assert_true(screen.action_button().disabled and screen.action_button().action == Skins.Action.EQUIPPED, "the action reads Equipped, disabled")
	assert_eq(screen.action_button().text, "Equipped", "Equipped")
	return _stop()


func test_a_tap_on_a_card_only_selects_it() -> bool:
	await _start(800)
	var screen: SkinsScreen = await _open()
	var before: String = screen.rules().equipped(SkinCatalog.CATEGORY_CREATURE_SET)
	_select(screen, SkinCatalog.CATEGORY_CREATURE_SET, CANDY)
	assert_eq(screen.selected_skin(), CANDY, "the card is selected")
	assert_eq(screen.preview().shown_id(), CANDY, "the preview shows it")
	assert_eq(_economy.coins(), 800, "no coins are spent")
	assert_true(not screen.rules().is_owned(CANDY), "it is not owned")
	assert_eq(screen.rules().equipped(SkinCatalog.CATEGORY_CREATURE_SET), before, "the equipped set is unchanged")
	assert_eq(screen.action_button().action, Skins.Action.BUY, "the action reads Buy")
	assert_eq(screen.action_button().text, "Buy  800", "Buy and the price")
	assert_true(screen.action_button().is_gold() and not screen.action_button().disabled, "gold and pressable")
	assert_eq(screen.card_for(CANDY).state_text(), "800", "the card shows the price")
	assert_true(screen.card_for(CANDY).coin_visible(), "and the coin")
	assert_eq(_saved().coins, 800, "nothing was saved")
	# Leaving with a skin selected but not equipped changes nothing (6.2 step 1).
	_ui.close_skins()
	assert_eq(_saved().equipped_skin(SkinCatalog.CATEGORY_CREATURE_SET), before, "the saved equip is unchanged")
	assert_eq(_saved().coins, 800, "the saved coins are unchanged")
	return _stop()


func test_buying_candy_shore_spends_800_and_equips_it_in_one_write() -> bool:
	await _start(800)
	var screen: SkinsScreen = await _open()
	_select(screen, SkinCatalog.CATEGORY_CREATURE_SET, CANDY)
	var sound: SoundStub = screen.sound()
	var coins_cues: int = sound.count("coin")
	screen.action_button().pressed.emit()
	assert_eq(_economy.coins(), 0, "the balance is 0")
	var saved: ProgressStore = _saved()
	assert_eq(saved.coins, 0, "the file shows the balance")
	assert_true(saved.is_skin_owned(CANDY), "and the own flag")
	assert_eq(saved.equipped_skin(SkinCatalog.CATEGORY_CREATURE_SET), CANDY, "and eq_cs, in the same write")
	assert_eq(sound.count("coin"), coins_cues + 1, "the coin cue plays once")
	assert_true(is_equal_approx(sound.last_pitch, 1.25), "at pitch 1.25")
	assert_eq(screen.card_for(CANDY).state, Skins.Action.EQUIPPED, "the card shows Equipped")
	# Phase 3 revamp 9 row "same, 299, 344": the seal replaces the ring.
	assert_true(screen.card_for(CANDY).seal_visible(), "with the seal")
	assert_eq(screen.card_for("cs_classic").state, Skins.Action.EQUIP, "Classic is now an owned card to equip")
	assert_eq(screen.action_button().action, Skins.Action.EQUIPPED, "the button reads Equipped")
	assert_eq(screen.action_button().text, "Equipped", "Equipped text")
	assert_true(screen.action_button().disabled, "and is disabled")
	assert_eq(screen.rules().price(CANDY), 800, "the price comes from the data")
	assert_true(not _ui.find_children("*", "ConfirmationDialog", true, false).size() > 0, "no confirm dialog")
	return _stop()


func test_with_799_coins_the_button_is_greyed_and_a_tap_buys_nothing() -> bool:
	await _start(799)
	var screen: SkinsScreen = await _open()
	_select(screen, SkinCatalog.CATEGORY_CREATURE_SET, CANDY)
	var button: SkinActionButton = screen.action_button()
	assert_eq(button.action, Skins.Action.CANT_AFFORD, "short by one coin")
	assert_true(button.is_cant_afford() and not button.is_gold(), "greyed")
	assert_true(not button.disabled, "still pressable: a tap explains")
	assert_eq(button.price_colour(), UiTokens.COIN_SHORT, "the price is in the short colour")
	assert_eq(screen.card_for(CANDY).price_colour(), UiTokens.COIN_SHORT, "and so is the card's")
	# Phase 3 revamp 9 row "same, 360 to 364": the hatched plate and the picture at 0.78
	# alpha replace the greyed `modulate`.
	assert_true(screen.card_for(CANDY).plate() == SkinCard.PLATE_LOCKED, "the card is on the hatched plate")
	assert_true(is_equal_approx(screen.card_for(CANDY).picture_alpha(), 0.78), "its picture is at 0.78 alpha")
	assert_eq(screen.preview().shown_id(), CANDY, "the preview still works")
	button.pressed.emit()
	assert_eq(screen.last_message(), "Not enough coins", "the toast reads Not enough coins")
	assert_true(screen.is_pill_shaking(), "the coin pill shakes")
	assert_eq(_economy.coins(), 799, "nothing is spent")
	assert_true(not screen.rules().is_owned(CANDY), "nothing is owned")
	assert_eq(screen.rules().equipped(SkinCatalog.CATEGORY_CREATURE_SET), "cs_classic", "nothing is equipped")
	assert_true("Not enough coins".length() <= UiTokens.AQUA_TOAST_MAX_CHARS, "at most 24 characters")
	return _stop()


func test_equipping_an_owned_skin_is_one_tap_and_classic_is_the_unequip() -> bool:
	await _start(0)
	_economy.store.own_all_skins()
	_economy.store.save()
	var screen: SkinsScreen = await _open()
	_select(screen, SkinCatalog.CATEGORY_CREATURE_SET, NEON)
	assert_eq(screen.action_button().action, Skins.Action.EQUIP, "Equip")
	assert_eq(screen.action_button().text, "Equip", "reads Equip")
	assert_eq(screen.card_for(NEON).state_text(), "Owned", "the card reads Owned")
	screen.action_button().pressed.emit()
	assert_eq(_saved().equipped_skin(SkinCatalog.CATEGORY_CREATURE_SET), NEON, "equipped and saved at once")
	assert_eq(_economy.coins(), 0, "no coins moved")
	_select(screen, SkinCatalog.CATEGORY_CREATURE_SET, "cs_classic")
	assert_eq(screen.action_button().text, "Equip", "Classic can be equipped")
	screen.action_button().pressed.emit()
	assert_eq(_saved().equipped_skin(SkinCatalog.CATEGORY_CREATURE_SET), "cs_classic", "equipping Classic is the unequip")
	for node: Node in _ui.skins_screen.find_children("*", "Button", true, false):
		var label: String = (node as Button).text.to_lower()
		assert_true(not label.contains("sell") and not label.contains("refund") and not label.contains("unequip"), "no refund, sell-back or unequip button (%s)" % label)
	return _stop()


func test_an_earned_skin_is_locked_with_its_condition_and_progress() -> bool:
	await _start(99999)
	var screen: SkinsScreen = await _open()
	screen.select_category(SkinCatalog.CATEGORY_MERGE_EFFECT)
	var card: SkinCard = screen.card_for(PEARL)
	if card == null:
		# The effect art is not in this build (SOU-209): an earned effect has no card yet.
		assert_true(not screen.rules().catalog.has_art(PEARL), "its card is missing only because its art is")
		return _stop()
	card.pressed.emit()
	assert_eq(screen.selected_skin(), PEARL, "a locked skin may be previewed")
	assert_eq(screen.preview().shown_id(), PEARL, "the preview shows the prize")
	assert_true(card.lock_visible() and card.is_silhouette(), "the silhouette and the lock")
	assert_eq(card.condition_text(), "Finish the Ocean Book", "the condition")
	assert_true(card.condition_text().length() <= 24, "at most 24 characters")
	assert_eq(card.progress_text(), "0 / 11", "and the progress")
	var button: SkinActionButton = screen.action_button()
	assert_eq(button.action, Skins.Action.LOCKED, "the action is the locked state")
	assert_true(button.disabled, "disabled")
	assert_eq(button.text, "Finish the Ocean Book", "it reads the condition")
	assert_eq(_economy.coins(), 99999, "no coins can buy it")
	return _stop()


func test_meeting_the_condition_makes_the_skin_owned_with_a_new_mark() -> bool:
	await _start(0)
	_economy.store.unlock_all_earned_skins()
	_economy.store.save()
	var screen: SkinsScreen = await _open()
	screen.select_category(SkinCatalog.CATEGORY_MERGE_EFFECT)
	var card: SkinCard = screen.card_for(PEARL)
	if card == null:
		assert_true(not screen.rules().catalog.has_art(PEARL), "its card is missing only because its art is")
		return _stop()
	assert_eq(card.state, Skins.Action.EQUIP, "an earned skin whose condition holds is Owned")
	assert_true(card.new_mark_visible(), "with the New mark")
	card.pressed.emit()
	assert_true(not card.new_mark_visible(), "the mark clears when it is selected once")
	assert_eq(screen.action_button().text, "Equip", "Equip")
	return _stop()


# --- AC-7: the three previews ---------------------------------------------------------------------

func test_the_creature_set_preview_is_a_same_size_4_4_3_grid() -> bool:
	await _start(0)
	await _resize(Vector2i(1080, 1920))
	var screen: SkinsScreen = await _open()
	var preview: SkinPreview = screen.preview()
	_select(screen, SkinCatalog.CATEGORY_CREATURE_SET, CANDY)
	assert_eq(preview.kind(), SkinPreview.KIND_LADDER, "the creature grid")
	var views: Array[PieceVisual] = preview.ladder_views()
	assert_eq(views.size(), 11, "all 11 creatures")
	var balance: Balance = Balance.load_default()
	for index: int in range(views.size()):
		assert_eq(views[index].creature_id, balance.creature_id(index + 1), "creature %d, plankton to blue whale" % (index + 1))
	# Phase 3 revamp 9 row "same, 442 to 470" (3.1) with the Board's change on SOU-235:
	# no bubble, every body filling 70 % of its cell (155 of 222), the rows spread over the
	# water above the sand (y 850 of the stage picture), the enlarged one stays in its
	# cell; these replace the 128 px bubble and "enlarged stays in the panel" (and the
	# first build's 136 box and rows of 277 or 300). Still positions for the checks: no bob.
	preview.set_reduce_motion(true)
	for index: int in range(views.size()):
		var view: PieceVisual = views[index]
		assert_true(not (view.get_node("Squash/BubbleBack") as CanvasItem).visible and not (view.get_node("Squash/BubbleFront") as CanvasItem).visible, "%s has no bubble" % view.creature_id)
		var body: Rect2 = preview.body_rect(index + 1)
		var side: float = maxf(body.size.x, body.size.y)
		assert_true(_near(side, 222.0 * 0.7, 1.0), "%s's body fills 70 %% of its 222 px cell (%s)" % [view.creature_id, body.size])
	# The 1076 stage draws the 1000 px picture 1.076 times: the sand starts at 914.6.
	var sand: float = preview.size.y - 150.0 * maxf(1.0, preview.size.y / 1000.0)
	var cell_h: float = (sand - 64.0) / 3.0
	assert_true(_near(preview.size.y, 1076.0, 1.0) and _near(cell_h, 283.5, 1.0), "1076 stage: rows of 283.5 over the water (%s)" % cell_h)
	# Rows of 4, 4 and 3, each in size order left to right, the 3 centred.
	var rows: Array = [[0, 1, 2, 3], [4, 5, 6, 7], [8, 9, 10]]
	for row: Array in rows:
		for index: int in row:
			assert_true(_near(preview.body_rect(index + 1).get_center().y, preview.body_rect(row[0] + 1).get_center().y, 0.5), "creature %d is on its row" % (index + 1))
		for at: int in range(1, row.size()):
			assert_true(preview.body_rect(row[at] + 1).position.x > preview.body_rect(row[at - 1] + 1).end.x, "row grows to the right without overlap")
	assert_true(views[0].position.y < views[4].position.y and views[4].position.y < views[8].position.y, "three rows, top to bottom")
	assert_true(absf((preview.cell_rect(9).position.x + preview.cell_rect(11).end.x) * 0.5 - preview.size.x * 0.5) < 0.5, "the row of 3 is centred")
	for size: int in range(1, 12):
		var cell: Rect2 = preview.cell_rect(size)
		assert_true(_near(cell.size.x, 222.0, 0.5) and _near(cell.size.y, cell_h, 0.5), "a cell is 222 x %s (%s)" % [cell_h, cell.size])
		assert_true(_near(preview.body_rect(size).get_center().x, cell.get_center().x, 0.5) and _near(preview.body_rect(size).get_center().y, cell.get_center().y, 0.5), "creature %d sits at its cell's centre" % size)
		var body: Rect2 = preview.body_rect(size)
		var grown: Rect2 = Rect2(body.get_center() - body.size * SkinPreview.GRID_ENLARGE * 0.5, body.size * SkinPreview.GRID_ENLARGE)
		assert_true(cell.grow(0.5).encloses(grown), "even enlarged, creature %d stays in its cell (%s in %s)" % [size, grown, cell])
	# The preview is the same twice (no random number).
	var first: Array[Vector2] = []
	for view: PieceVisual in views:
		first.append(view.position)
	preview.show_skin("cs_classic")
	preview.show_skin(CANDY)
	for index: int in range(views.size()):
		assert_eq(preview.ladder_views()[index].position, first[index], "the same picture twice")
	# A tap on a creature squashes it.
	var tapped: Array[int] = [0]
	preview.creature_tapped.connect(func(creature_size: int) -> void: tapped[0] = creature_size)
	preview.tap_at(preview.body_rect(6).get_center())
	assert_eq(tapped[0], 6, "a tap on the turtle reports size 6")
	# The optional tap to enlarge: one creature at a time, a second tap sets it back.
	assert_eq(preview.enlarged_size(), 6, "the tapped creature is enlarged")
	preview.tap_at(preview.body_rect(1).get_center())
	assert_eq(preview.enlarged_size(), 1, "a tap on another creature moves the enlargement")
	preview.tap_at(preview.body_rect(1).get_center())
	assert_eq(preview.enlarged_size(), 0, "a second tap sets it back")
	preview.show_skin(NEON)
	assert_eq(preview.enlarged_size(), 0, "a new set starts with none enlarged")
	preview.set_reduce_motion(false)
	return _stop()


func test_the_pool_theme_preview_is_the_pool_with_pieces_and_specials() -> bool:
	await _start(0)
	var screen: SkinsScreen = await _open()
	var preview: SkinPreview = screen.preview()
	_select(screen, SkinCatalog.CATEGORY_POOL_THEME, TWILIGHT)
	assert_eq(preview.kind(), SkinPreview.KIND_POOL, "the pool tableau")
	assert_true(preview.pool_background().is_theme(), "the theme's own scene is drawn")
	assert_eq(preview.pool_background().scene_id(), TWILIGHT, "Twilight Reef")
	var pieces: Array[PieceVisual] = preview.pool_pieces()
	assert_eq(pieces.size(), 10, "seven pieces and the three specials")
	var specials: Array[String] = []
	for piece: PieceVisual in pieces:
		if piece.special != SpecialPieces.NONE:
			specials.append(piece.creature_id)
	assert_eq(specials, ["buoy", "pearl", "jellyfish"], "one Buoy, one Pearl and one Jellyfish")
	assert_true(preview.get_node_or_null("Clip/Content/Frame/LimitLine") != null, "the limit line is drawn")
	assert_true(preview.get_node_or_null("Clip/Content/Frame/PoolView") != null, "under Classic's glass frame")
	# The standard scene for Classic.
	_select(screen, SkinCatalog.CATEGORY_POOL_THEME, "pt_classic")
	assert_true(not preview.pool_background().is_theme(), "Classic draws the standard scene")
	return _stop()


## Shows the Effects tab with Reduce Motion set to `reduce_motion` (headless runs
## may read the system's setting as on), the equipped card selected afresh.
func _show_effects(screen: SkinsScreen, reduce_motion: bool) -> SkinPreview:
	var preview: SkinPreview = screen.preview()
	preview.reduce_motion = reduce_motion
	screen.select_category(SkinCatalog.CATEGORY_MERGE_EFFECT)
	return preview


## SOU-223 (7.1, AC-21b): the Effects preview is a close-up zoomed
## `skin_preview_zoom` times on the merge point: centred across, and centred down
## as far as the frame allows (the window never leaves the drawn frame). The
## Pools tab keeps the whole-width pool.
func test_the_effect_preview_is_a_close_up_on_the_merge_point() -> bool:
	await _start(0)
	var screen: SkinsScreen = await _open()
	var balance: Balance = Balance.load_default()
	var zoom: float = balance.get_float("skin_preview_zoom")
	assert_true(is_equal_approx(zoom, 2.0), "the zoom is 2x from the data")
	for size: Vector2i in SIZES:
		await _resize(size)
		var preview: SkinPreview = _show_effects(screen, false)
		await tree().process_frame
		# Phase 3 revamp 3.3 and R5: the lens (952 x min(stage, 1100), centred) is the
		# close-up's window; the rules below are unchanged with it as the panel.
		var window: Rect2 = preview.window_rect()
		var panel: Vector2 = window.size
		assert_true(_near(panel.x, preview.size.x, 0.5) and _near(panel.y, minf(preview.size.y, 1100.0), 0.5) and _near(window.get_center().y, preview.size.y * 0.5, 0.5), "the lens is 952 x min(stage, 1100), centred, at %s (%s)" % [size, window])
		var frame: Node2D = preview.frame()
		var k: float = panel.x / UiTokens.SKIN_FRAME_SIZE.x
		assert_true(is_equal_approx(preview.zoom(), zoom), "the preview reads the zoom at %s" % size)
		assert_true(is_equal_approx(frame.scale.x, k * zoom), "the frame is drawn %sx the panel's width at %s" % [zoom, size])
		var point: Vector2 = preview.merge_point() - window.position
		assert_true(absf(point.x - panel.x * 0.5) < 0.5, "the merge point is centred across at %s (%s of %s)" % [size, point.x, panel.x])
		# The window shown, in frame pixels.
		var top_left: Vector2 = -frame.position / frame.scale.x
		var bottom_right: Vector2 = top_left + panel / frame.scale.x
		assert_true(top_left.x >= -0.5 and bottom_right.x <= UiTokens.SKIN_FRAME_SIZE.x + 0.5, "the window stays inside the frame across at %s" % size)
		assert_true(top_left.y >= -0.5 and bottom_right.y <= SkinPreview.FRAME_BOTTOM + 0.5, "and down at %s" % size)
		assert_true(is_equal_approx(bottom_right.x - top_left.x, UiTokens.SKIN_FRAME_SIZE.x / zoom), "half the frame's width at %s" % size)
		var centred_down: bool = absf(point.y - panel.y * 0.5) < 0.5
		var at_floor: bool = absf(bottom_right.y - SkinPreview.FRAME_BOTTOM) < 0.5
		assert_true(centred_down or at_floor, "centred down, or shifted only to the frame's bottom at %s" % size)
		assert_true(point.y > 0.0 and point.y < panel.y, "the merge point is in the panel at %s" % size)
		# The Pools tab is unchanged: the pool at the panel's width.
		screen.select_category(SkinCatalog.CATEGORY_POOL_THEME)
		assert_true(is_equal_approx(preview.frame().scale.x, k), "the pool tableau is not zoomed at %s" % size)
	return _stop()


## SOU-223 (7.1, 12.1): the crabs merge by themselves, then the merge replays
## every `skin_preview_replay_reset_s` with no cue; a tap replays it at once
## with the cue.
func test_the_effect_preview_merges_by_itself_and_replays_every_period() -> bool:
	await _start(0)
	var screen: SkinsScreen = await _open()
	var preview: SkinPreview = _show_effects(screen, false)
	var cues: Array = []
	preview.merged.connect(func(with_cue: bool) -> void: cues.append(with_cue))
	assert_eq(preview.kind(), SkinPreview.KIND_EFFECT, "the effect replay")
	assert_eq(preview.crabs().size(), 2, "two crabs rest")
	assert_eq(preview.crabs()[0].creature_id, "crab", "crabs")
	assert_true(not preview.result_piece().visible, "the clownfish is not there yet")
	assert_eq(preview.pool_background().scene_id(), "standard", "the equipped (Classic) pool")
	assert_true(preview.is_replaying(), "the replay is running")
	var period: float = Balance.load_default().get_float("skin_preview_replay_reset_s")
	# SOU-220 review decision: 2.0 s, so the 1.2 s Pearl Shimmer has a gap
	# before the replay.
	assert_true(is_equal_approx(period, 2.0), "the period is 2.0 s from the data")
	assert_true(is_equal_approx(preview.replay_period_s(), period), "the preview reads it")
	var hold: float = minf(SkinPreview.REPLAY_HOLD_S, period * 0.5)
	# t = hold + 0.15: the first merge, by itself, with the cue.
	await get_tree_wait(hold + 0.15)
	assert_eq(cues, [true], "the crabs merge by themselves, the first time with the cue")
	assert_true(not preview.crabs()[0].visible and preview.result_piece().visible, "into a clownfish")
	assert_eq(preview.result_piece().creature_id, "clownfish", "a clownfish")
	assert_true(preview.effects().get_child_count() > 0, "the splash is drawn")
	# t = period + 0.1: the crabs are back, resting before the next merge.
	await get_tree_wait(period - hold - 0.05)
	assert_eq(cues.size(), 1, "no second merge before the period ends")
	assert_true(preview.crabs()[0].visible and not preview.result_piece().visible, "the crabs are back")
	# t = period + hold + 0.15: the automatic replay, with no cue.
	await get_tree_wait(hold + 0.05)
	assert_eq(cues, [true, false], "the merge replays one period later, with no cue")
	assert_true(preview.result_piece().visible, "the clownfish again")
	# A tap replays it at once, with the cue, even mid-replay.
	preview.tap_at(Vector2(10.0, 10.0))
	assert_eq(cues, [true, false, true], "a tap anywhere replays at once, with the cue")
	assert_true(not preview.crabs()[0].visible and preview.result_piece().visible, "into a clownfish")
	assert_eq(preview.merge_count(), 3, "three merges")
	assert_true(preview.is_replaying(), "and the cycle goes on from the tap")
	return _stop()


## SOU-223 (7.1): changing the chip or leaving the screen stops the replay;
## selecting another effect restarts it with that card.
func test_the_effect_replay_stops_when_the_tab_or_the_screen_closes() -> bool:
	await _start(0)
	_economy.store.own_all_skins()
	_economy.store.save()
	var screen: SkinsScreen = await _open()
	var preview: SkinPreview = _show_effects(screen, false)
	var merges: Array[int] = [0]
	preview.merged.connect(func(_with_cue: bool) -> void: merges[0] += 1)
	assert_true(preview.is_replaying(), "the replay runs on the Effects tab")
	var cards: Array[SkinCard] = screen.cards()
	if cards.size() > 1:
		cards[1].pressed.emit()
		assert_eq(preview.shown_id(), cards[1].skin_id, "another card shows its own effect")
		assert_eq(preview.effects().merge_effect_id(), cards[1].skin_id, "with that effect")
		assert_true(preview.is_replaying(), "and restarts the replay")
	screen.select_category(SkinCatalog.CATEGORY_POOL_THEME)
	assert_true(not preview.is_replaying(), "another tab stops the replay")
	await get_tree_wait(preview.replay_period_s() + 0.3)
	assert_eq(merges[0], 0, "no merge after the tab closed")
	preview = _show_effects(screen, false)
	assert_true(preview.is_replaying(), "back on the Effects tab it runs again")
	screen.close()
	assert_true(not preview.is_replaying(), "leaving the screen stops it")
	assert_eq(preview.kind(), "", "and frees the picture")
	await get_tree_wait(preview.replay_period_s() + 0.3)
	assert_eq(merges[0], 0, "no merge after the screen closed")
	return _stop()


## SOU-223 (7.1, 12.1): under Reduce Motion the fade plays once on selecting the
## card and on a tap, never by itself after that.
func test_under_reduce_motion_the_effect_plays_once_and_on_a_tap() -> bool:
	await _start(0)
	var screen: SkinsScreen = await _open()
	var preview: SkinPreview = _show_effects(screen, true)
	var cues: Array = []
	preview.merged.connect(func(with_cue: bool) -> void: cues.append(with_cue))
	assert_true(preview.effects().reduce_motion, "the effects play the Reduce Motion fade")
	var period: float = preview.replay_period_s()
	await get_tree_wait(minf(SkinPreview.REPLAY_HOLD_S, period * 0.5) + 0.15)
	assert_eq(cues, [true], "it plays once on selecting the card")
	await get_tree_wait(period * 2.0)
	assert_eq(cues, [true], "and does not repeat by itself")
	assert_true(preview.crabs()[0].visible and not preview.result_piece().visible, "the crabs rest again")
	assert_true(not preview.is_replaying(), "nothing is scheduled")
	preview.tap_at(Vector2(10.0, 10.0))
	assert_eq(cues, [true, true], "a tap plays it")
	return _stop()


func get_tree_wait(seconds: float) -> Signal:
	return tree().create_timer(seconds).timeout


func test_the_preview_of_a_selected_skin_never_changes_the_equipped_one() -> bool:
	await _start(0)
	_economy.store.own_all_skins()
	_economy.store.save()
	var screen: SkinsScreen = await _open()
	screen.select_category(SkinCatalog.CATEGORY_POOL_THEME)
	for card: SkinCard in screen.cards():
		card.pressed.emit()
		assert_eq(screen.rules().equipped(SkinCatalog.CATEGORY_POOL_THEME), "pt_classic", "selecting %s equips nothing" % card.skin_id)
	assert_eq(_saved().equipped_skin(SkinCatalog.CATEGORY_POOL_THEME), "pt_classic", "nothing was saved")
	return _stop()


# --- AC-16: the coin pill ------------------------------------------------------------------------

func test_the_coin_pill_counts_down_and_the_toast_shows() -> bool:
	await _start(1000)
	var screen: SkinsScreen = await _open()
	assert_eq(screen.coin_pill().balance_value(), 1000, "the pill shows the balance")
	_select(screen, SkinCatalog.CATEGORY_CREATURE_SET, CANDY)
	screen.action_button().pressed.emit()
	assert_true(screen.coin_pill().is_counting(), "the pill counts down")
	await get_tree_wait(UiTokens.COIN_PURCHASE_COUNT_S + 0.2)
	assert_eq(screen.coin_pill().balance_value(), 200, "to the new balance in 0.3 s")
	assert_true(_economy.coins() >= 0 and _economy.coins() <= 99999, "the balance stays within 0 and 99,999")
	return _stop()


# --- AC-18: where the equipped set shows ---------------------------------------------------------------

func test_the_equipped_creature_set_is_what_the_screens_read() -> bool:
	await _start(0)
	_economy.store.own_all_skins()
	assert_true(SkinTextures.equipped(_economy.store).is_classic(), "Classic is drawn on a new install")
	_economy.store.equip_skin(CANDY)
	_economy.store.save()
	var textures: CreatureTextures = SkinTextures.equipped(_economy.store)
	assert_eq(textures.set_id, CANDY, "Candy Shore is read")
	assert_true(textures.uses_set_file("clownfish"), "the base layer comes from the set")
	# SOU-258: the set's eyes come with its base.
	assert_true(textures.get_layer("clownfish", CreatureTextures.LAYER_EYES_OPEN) != CreatureTextures.new().get_layer("clownfish", CreatureTextures.LAYER_EYES_OPEN), "the eyes are the set's own")
	assert_eq(textures.get_layer("clownfish", CreatureTextures.LAYER_EYES_OPEN).resource_path, "res://assets/skins/%s/clownfish_eyes_open.png" % CANDY, "from the set's folder")
	assert_true(textures.get_special("buoy") == CreatureTextures.new().get_special("buoy"), "the specials are Classic's")
	# The book and the aquarium read it when they open.
	_ui.open_book()
	assert_true(_ui.book_open(), "the book opens")
	_ui.close_book()
	_ui.open_aquarium()
	assert_true(_ui.aquarium_open(), "the aquarium opens with the set")
	_ui.close_aquarium()
	return _stop()


func test_no_ad_no_money_and_only_the_allowed_words_on_the_screen() -> bool:
	await _start(1000)
	var screen: SkinsScreen = await _open()
	for node: Node in screen.find_children("*", "Control", true, false):
		var lower: String = str(node.get("text")).to_lower() if node.get("text") != null else ""
		for word: String in ["ad ", "watch", "$", "usd", "eur", "real money", "gem"]:
			assert_true(not lower.contains(word), "no '%s' on the Skins screen (%s)" % [word, node.name])
	for node: Node in screen.find_children("*", "WatchButton", true, false):
		assert_true(false, "no ad button on Skins")
	return _stop()


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
