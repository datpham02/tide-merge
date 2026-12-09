extends TestCase
## Event Maps played end to end (m5-design.md 6, 7.2, 10.1; AC-34 to AC-48 that
## need no device; SOU-189). The runner's event mode (start, win, fail, quit,
## the first-clear coins through the `[events]` API, the assist, no stars), the
## map start card, the Event win overlay, the log's `mode` = `event` and the M5
## columns, and the flow from the Events tab with the real buttons: E-01 ->
## Start -> win (+40 once) -> Levels returns to the Events tab ("1 / 12", a
## check) -> replay (+0) -> a fail -> Try again. Every save and log is a
## per-process test file; every wait is bounded.

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const MAX_FRAMES: int = 300
## The win celebration and the fail sink in the flow tests (seconds).
const FAST_END_S: float = 0.15

var _progress_path: String = unique_user_path("test_event_maps_progress.cfg")
var _log_path: String = unique_user_path("test_event_maps_log.csv")
var _best_path: String = unique_user_path("test_event_maps_best.cfg")
var _real_economy: Economy = null


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	for path: String in [_log_path, _best_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _wait_until(condition: Callable, limit: int = MAX_FRAMES) -> int:
	var frames: int = 0
	while frames < limit and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


## An economy on the test file with 0 coins, no item, every book entry already
## unlocked (no book coin mixes in), and `unlocked` as given (16 opens Events).
func _economy(unlocked: int = 16) -> Economy:
	_remove_files()
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
	store.starter_granted = true
	for kind: String in ProgressStore.POWER_UPS:
		store.power_ups[kind] = 0
	for index: int in store.size_count():
		store.book_dates[index] = "2026-12-01"
		store.book_seen[index] = true
	store.unlocked = unlocked
	store.save()
	return Economy.new(store, balance)


func _saved() -> ProgressStore:
	return ProgressStore.load_from(Balance.load_default(), _progress_path)


func _runner(economy: Economy, id: String) -> LevelRunner:
	return LevelRunner.new(LevelBook.load_default(economy.balance), id, economy.store, economy, economy.balance)


func _boot_main(economy: Economy) -> Node:
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	await tree().process_frame
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	main.quits_app = false
	tree().root.add_child(main)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	game.balance.values["level_win_celebration_s"] = FAST_END_S
	game.balance.values["game_over_sink_time"] = FAST_END_S
	_real_economy = game.power_ups.economy
	game.power_ups.economy = economy
	ui.set_economy(economy)
	ui.show_menu(game.best_score(), false)
	await _wait_until(func() -> bool: return ui.menu_accepts_input() and not main.transitioning())
	return main


func _shut_down_main(main: Node) -> void:
	await step_physics(2)
	tree().paused = false
	var game: Node2D = main.get_node("Game") as Node2D
	tree().root.remove_child(main)
	game.power_ups.new_game()
	game.power_ups.economy = _real_economy
	main.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


## The Levels screen is open on the Events tab: the node of `map_id`, then the
## card's Start; waits for the first waiting piece.
func _start_from_events(main: Node, map_id: String) -> bool:
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	var game: Node2D = main.get_node("Game") as Node2D
	if not ui.levels_open():
		ui.menu_screen.levels_button().pressed.emit()
	if ui.level_map_screen.current_tab() != LevelMapScreen.Tab.EVENTS:
		ui.level_map_screen.events_tab_button().pressed.emit()
	var node: LevelNode = ui.level_map_screen.events_panel().node_for(map_id)
	if node == null:
		return false
	node.pressed.emit()
	if not ui.level_card_open() or ui.level_start_screen.level_id() != map_id:
		return false
	ui.level_start_screen.start_button().pressed.emit()
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and not main.transitioning() and game._held != null)
	return game.in_level_mode() and game.state == game.State.PLAYING


func _drop_one(game: Node2D) -> void:
	await _wait_until(func() -> bool: return game._held != null or game.state != game.State.PLAYING, 120)
	if game._held == null:
		return
	var layout: PoolLayout = game.layout
	game.pointer_pressed(Vector2(layout.units_to_x(50.0), layout.floor_y - 1.0), 0)
	game.pointer_released(0)
	for piece: Piece in game._pool_pieces():
		game._remove_piece(piece)
	game._cooldown = 0.0


func _win(main: Node) -> void:
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	await _drop_one(game)
	game.level_runner.goal_met = true
	await _wait_until(func() -> bool: return game.state == game.State.LEVEL_CLEAR, 30)
	await _wait_until(func() -> bool: return ui.level_win_screen.is_open(), 200)


func _fail(main: Node) -> void:
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	await _drop_one(game)
	game._level_pile_lost = true
	await _wait_until(func() -> bool: return game.state == game.State.SINKING, 30)
	await _wait_until(func() -> bool: return ui.level_fail_screen.is_open(), 200)


func _log_lines() -> PackedStringArray:
	return PlaytestLog.new(_log_path).read_lines()


func _field(fields: PackedStringArray, column: String) -> String:
	var at: int = PlaytestLog.COLUMNS.find(column)
	return fields[at] if at >= 0 and at < fields.size() else "<missing>"


# --- The runner's event mode (m5 6.5, 7.2) ------------------------------------------

func test_a_map_runner_reads_the_map_row_and_its_seed() -> bool:
	var economy: Economy = _economy()
	var runner: LevelRunner = _runner(economy, "E-01")
	assert_true(runner.is_valid() and runner.is_event, "E-01 is a valid map attempt")
	assert_eq(runner.map_number, 1, "map 1")
	assert_eq(runner.band, 1, "band 1")
	assert_eq(runner.queue_seed(), 9010, "seed 9000 + 10 x 1 (AC-39)")
	assert_eq(runner.goal_type, LevelBook.GOAL_SCORE, "a Score goal")
	assert_eq(runner.goal_value, 665, "Score 665")
	assert_eq(runner.drops_max, 50, "50 drops")
	assert_eq(runner.mode(), PlaytestLog.MODE_EVENT, "the log mode is event")
	assert_eq(_runner(economy, "E-12").queue_seed(), 9120, "E-12's seed")
	assert_true(not _runner(economy, "E-13").is_valid(), "E-13 does not exist")
	assert_true(not _runner(economy, "1-1").is_event, "a climb level is not a map")
	_remove_files()
	return true


func test_a_map_is_open_only_once_the_events_tab_is() -> bool:
	var economy: Economy = _economy(15)
	var book: LevelBook = LevelBook.load_default(economy.balance)
	assert_true(not LevelRunner.is_level_open(book, economy.store, "E-01"), "locked before 3-5 is cleared (AC-34)")
	economy.store.unlocked = 16
	for id: String in book.map_ids():
		assert_true(LevelRunner.is_level_open(book, economy.store, id), "%s is open with the tab (all 12 at once)" % id)
	assert_true(not LevelRunner.is_level_open(book, economy.store, "E-99"), "an unknown map is not")
	_remove_files()
	return true


func test_the_first_clear_pays_once_and_touches_no_climb_value() -> bool:
	var economy: Economy = _economy()
	var store: ProgressStore = economy.store
	store.tiers_paid = 3
	store.save()
	var before_stars: int = store.total_stars()
	var runner: LevelRunner = _runner(economy, "E-01")
	runner.start()
	assert_eq(_saved().event_attempts_of("E-01"), 1, "the start write: t_E_01 = 1 (7.2)")
	assert_eq(runner.attempt_no, 1, "attempt 1")
	runner.report_score(700)
	assert_eq(runner.step(0.016), LevelRunner.Outcome.WON, "Score 665 met")
	assert_eq(runner.coins_earned, 40, "E-01 pays 40 (AC-41)")
	assert_eq(runner.stars_earned, 0, "no star")
	var saved: ProgressStore = _saved()
	assert_true(saved.is_event_cleared("E-01"), "c_E_01 is saved at the win")
	assert_eq(saved.coins, 40, "the coins are in the same save")
	assert_eq(saved.total_stars(), before_stars, "no climb star (AC-42)")
	assert_eq(saved.unlocked, 16, "no change to unlocked")
	assert_eq(saved.tiers_paid, 3, "no tiers_paid bit")
	# A replay pays 0.
	var replay: LevelRunner = _runner(economy, "E-01")
	replay.start()
	replay.report_score(700)
	replay.step(0.016)
	assert_eq(replay.coins_earned, 0, "a replay pays 0")
	assert_eq(_saved().coins, 40, "the balance is unchanged")
	assert_eq(_saved().event_attempts_of("E-01"), 2, "two attempts")
	_remove_files()
	return true


func test_each_band_pays_its_coins() -> bool:
	var economy: Economy = _economy()
	for pair: Array in [["E-04", 40], ["E-05", 60], ["E-08", 60], ["E-09", 80], ["E-12", 80]]:
		var runner: LevelRunner = _runner(economy, str(pair[0]))
		runner.start()
		runner.goal_met = true
		runner.step(0.016)
		assert_eq(runner.coins_earned, int(pair[1]), "%s pays %d" % [pair[0], pair[1]])
	assert_eq(_saved().coins, 320, "40 + 60 + 60 + 80 + 80, and no bonus")
	_remove_files()
	return true


func test_a_fail_counts_and_a_quit_writes_nothing_and_the_assist_follows() -> bool:
	var economy: Economy = _economy()
	var after_fails: int = economy.balance.get_int("level_assist_after_fails")
	assert_true(after_fails > 0, "the assist is on in the data")
	for attempt: int in range(after_fails):
		var runner: LevelRunner = _runner(economy, "E-02")
		runner.start()
		assert_true(not runner.assist_active, "attempt %d: no assist yet" % (attempt + 1))
		runner.step(0.016, true)
		assert_eq(runner.outcome, LevelRunner.Outcome.FAILED_PILE, "a pile fail")
		assert_eq(runner.coins_earned, 0, "a fail pays 0")
	assert_eq(_saved().event_fails_in_a_row("E-02"), after_fails, "f_E_02 counts the fails")
	var quitter: LevelRunner = _runner(economy, "E-02")
	quitter.start()
	quitter.quit()
	assert_eq(_saved().event_fails_in_a_row("E-02"), after_fails, "a quit does not raise f_E_02")
	var assisted: LevelRunner = _runner(economy, "E-02")
	assisted.start()
	assert_true(assisted.assist_active and assisted.assist_available(), "after %d fails the free Pop (AC-44)" % after_fails)
	assisted.goal_met = true
	assisted.step(0.016)
	assert_eq(_saved().event_fails_in_a_row("E-02"), 0, "a clear resets f_E_02")
	assert_eq(_saved().level_fails.get("E-02", 0), 0, "no climb key is written")
	_remove_files()
	return true


func test_ad_help_on_a_map_pays_only_the_first_clear() -> bool:
	var economy: Economy = _economy()
	var runner: LevelRunner = _runner(economy, "E-03")
	runner.start()
	runner.step(0.016, true)
	assert_true(runner.revive(), "a Revive on Pile too high (AC-46)")
	runner.goal_met = true
	runner.step(0.016)
	assert_eq(runner.coins_earned, 40, "the first-time coins only")
	assert_eq(_saved().event_fails_in_a_row("E-03"), 0, "cleared")
	_remove_files()
	return true


# --- The map start card (m5 6.3, AC-40) ----------------------------------------------

func test_the_map_start_card() -> bool:
	var economy: Economy = _economy()
	var card: LevelStartCard = (load("res://scenes/ui/levels/level_start_card.tscn") as PackedScene).instantiate() as LevelStartCard
	tree().root.add_child(card)
	var book: LevelBook = LevelBook.load_default(economy.balance)
	card.setup(economy.store, book, economy.balance)
	card.show_map("E-01")
	assert_true(card.is_open() and card.is_map(), "the card shows E-01")
	assert_eq(card.level_text(), "Map 1", "Map 1")
	assert_eq(card.tier_text(), "Event · Bloom Party", "Event · name")
	assert_true(not card.stars().visible, "no stars row")
	assert_true(card.first_clear_visible(), "the reward chip")
	assert_eq(card.first_clear_words(), "First clear +40", "First clear +40")
	assert_eq(card.goal_texts(), ["665", "50"] as Array[String], "the goal and the drops")
	assert_true(card.chip_words().has("Bloom"), "the Bloom chip")
	card.close()
	economy.store.record_event_clear("E-01")
	card.show_map("E-01")
	assert_eq(card.first_clear_words(), "Cleared", "Cleared once done")
	card.close()
	card.show_map("E-05")
	assert_eq(card.first_clear_words(), "First clear +60", "band 2 pays 60")
	card.close()
	# A level card afterwards is the M3 card again.
	card.show_level("1-1")
	assert_true(card.is_open() and not card.is_map(), "1-1's card")
	assert_true(card.stars().visible and not card.first_clear_visible(), "the stars row, no reward chip")
	card.close()
	# Locked tab: no card.
	economy.store.unlocked = 15
	card.show_map("E-02")
	assert_true(not card.is_open(), "no map card while the Events tab is locked")
	tree().root.remove_child(card)
	card.free()
	_remove_files()
	return true


# --- The flow from the Events tab (AC-35, 36, 41 to 45, 52) ------------------------------

func test_events_tab_to_a_won_map_and_back() -> bool:
	var economy: Economy = _economy()
	var main: Node = await _boot_main(economy)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	var store: ProgressStore = economy.store
	var leaderboard_wins: Array[String] = []
	var on_won: Callable = func(level_id: String, _stars: int, _new: int) -> void: leaderboard_wins.append(level_id)
	GameEvents.level_won.connect(on_won)
	assert_true(await _start_from_events(main, "E-01"), "Events -> E-01 -> Start plays E-01")
	assert_true(game.level_runner.is_event, "an Event Map attempt")
	assert_eq(game.level_runner.level_id, "E-01", "E-01")
	assert_true(game.bloom.enabled and not game.slack.enabled, "E-01's rules: bloom only")
	assert_true(ui.hud.in_level_mode() and ui.hud.goal_pill_visible(), "the level HUD")
	assert_eq(ui.hud.drops_text(), "50", "the map's drop budget")
	await _win(main)
	assert_true(ui.level_win_screen.is_open() and ui.level_win_screen.is_event(), "the Event win overlay")
	ui.level_win_screen.skip()
	assert_eq(ui.level_win_screen.ribbon_text(), LevelWinScreen.TITLE_EVENT, "Event clear")
	assert_true(not ui.level_win_screen.stars_row_visible(), "no star slots")
	assert_true(not ui.level_win_screen.next_button().visible, "no Next")
	assert_eq(ui.level_win_screen.buttons().size(), 3, "Try again, Levels, Home")
	assert_eq(ui.level_win_screen.coin_text(), "+40", "+40")
	assert_eq(ui.level_win_screen.event_word(), "", "no Cleared word on the first clear")
	assert_eq(economy.coins(), 40, "paid once")
	assert_eq(store.total_stars(), 0, "no star")
	assert_eq(store.unlocked, 16, "no unlock")
	assert_true(leaderboard_wins.is_empty(), "no leaderboard event (AC-42)")
	var lines: PackedStringArray = _log_lines()
	var fields: PackedStringArray = lines[lines.size() - 1].split(",")
	assert_eq(fields.size(), PlaytestLog.COLUMNS.size(), "one field per column (43)")
	assert_eq(_field(fields, "mode"), PlaytestLog.MODE_EVENT, "mode event (AC-52)")
	assert_eq(_field(fields, "level_id"), "E-01", "level_id E-01")
	assert_eq(_field(fields, "stars"), "0", "stars 0")
	assert_eq(_field(fields, "ended"), PlaytestLog.END_CLEAR, "a clear")
	assert_true(_field(fields, "rules").split("+").has("bloom"), "the rules list bloom")
	for column: String in PlaytestLog.M5_COLUMNS:
		assert_true(_field(fields, column).is_valid_int(), "%s is an integer" % column)
	# Levels returns to the Events tab, which shows the clear.
	ui.level_win_screen.levels_button().pressed.emit()
	assert_true(game.on_menu() and not game.in_level_mode(), "Levels leaves the attempt")
	assert_true(ui.levels_open(), "the Levels screen")
	assert_eq(ui.level_map_screen.current_tab(), LevelMapScreen.Tab.EVENTS, "on the Events tab (AC-35)")
	assert_eq(ui.level_map_screen.star_total_text(), "1 / 12", "the header counts the clear")
	assert_eq(ui.level_map_screen.events_panel().node_for("E-01").state, LevelNode.State.CLEARED, "E-01 shows its check")
	await _wait_until(func() -> bool: return not main.transitioning())
	# A replay pays 0.
	assert_true(await _start_from_events(main, "E-01"), "E-01 again")
	await _win(main)
	ui.level_win_screen.skip()
	assert_eq(ui.level_win_screen.coin_text(), "+0", "a replay pays nothing")
	assert_true(ui.level_win_screen.coin_is_grey(), "in grey")
	assert_eq(ui.level_win_screen.event_word(), LevelWinScreen.EVENT_REPLAY_WORD, "Cleared")
	assert_eq(economy.coins(), 40, "still 40")
	assert_eq(_saved().event_attempts_of("E-01"), 2, "two attempts saved")
	# Android Back on the overlay: the Events tab.
	main._on_back()
	assert_true(ui.levels_open() and ui.level_map_screen.current_tab() == LevelMapScreen.Tab.EVENTS, "Back goes to the Events tab (AC-45)")
	GameEvents.level_won.disconnect(on_won)
	await _shut_down_main(main)
	return true


func test_a_failed_map_try_again_and_home() -> bool:
	var economy: Economy = _economy()
	var main: Node = await _boot_main(economy)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	assert_true(await _start_from_events(main, "E-02"), "E-02 starts")
	await _fail(main)
	assert_true(ui.level_fail_screen.is_open() and not ui.level_win_screen.is_open(), "the fail overlay")
	assert_true(ui.level_fail_screen.try_again_button().visible and ui.level_fail_screen.shop_button().visible, "Try again and Shop")
	assert_eq(_saved().event_fails_in_a_row("E-02"), 1, "f_E_02 = 1")
	assert_eq(economy.coins(), 0, "a fail pays nothing")
	var lines: PackedStringArray = _log_lines()
	assert_eq(_field(lines[lines.size() - 1].split(","), "mode"), PlaytestLog.MODE_EVENT, "the fail is logged as event")
	ui.level_fail_screen.try_again_button().pressed.emit()
	assert_eq(game.state, game.State.PLAYING, "Try again plays at once")
	assert_true(game.in_level_mode() and game.level_runner.is_event and game.level_runner.level_id == "E-02", "the same map")
	assert_eq(game.level_runner.queue_seed(), 9020, "the same seed")
	assert_eq(_saved().event_attempts_of("E-02"), 2, "the attempt counter rose")
	await _fail(main)
	ui.level_fail_screen.levels_button().pressed.emit()
	assert_true(ui.levels_open() and ui.level_map_screen.current_tab() == LevelMapScreen.Tab.EVENTS, "Levels on the fail overlay: the Events tab")
	await _wait_until(func() -> bool: return not main.transitioning())
	assert_true(await _start_from_events(main, "E-02"), "E-02 once more")
	await _fail(main)
	ui.level_fail_screen.home_button().pressed.emit()
	assert_true(game.on_menu() and not game.in_level_mode(), "Home leaves the attempt")
	await _wait_until(func() -> bool: return ui.menu_accepts_input() and not main.transitioning())
	assert_true(ui.menu_open() and not ui.levels_open(), "the menu, no Levels screen")
	# A climb level afterwards opens the Levels screen on Climb again.
	ui.menu_screen.levels_button().pressed.emit()
	assert_eq(ui.level_map_screen.current_tab(), LevelMapScreen.Tab.CLIMB, "the Levels button opens on Climb")
	await _shut_down_main(main)
	return true
