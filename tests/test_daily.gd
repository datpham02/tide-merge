extends TestCase
## The daily challenge (m3-design.md 12.1, 13 M3-AC-63 and the daily part of
## M3-AC-56; SOU-172): hidden until `3-2` is cleared; the day's level is chosen
## by the injected date from the `daily` ids whose index is at most `unlocked`
## (never an unreached level, never an empty list); its seed is the date; the
## first clear of the day adds `daily_clear_coins` once, a second clear the
## same day adds 0, the next date pays again; no stars, no fail streak; a daily
## log line has `mode` = `daily`; `[daily] last_cleared` survives a restart and
## the resets clear it. Then the screens: the Today card on the map and the
## gold dot on the menu Levels button (at 1080 x 1920, 2400 and 2640), Play on
## the card plays the daily, its win overlay shows "Daily +40" (grey "+0" on a
## replay) with the `coin` cue and no Next level. Every save, best score and log
## is a per-process test file; the date is injected; every wait is bounded.

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const MAP_SCENE: String = "res://scenes/ui/levels/level_map.tscn"
const MAX_FRAMES: int = 300
const FAST_END_S: float = 0.15
const PHONE_SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]
const DAY: String = "2026-12-07"
const NEXT_DAY: String = "2026-12-08"

var _progress_path: String = "user://test_daily_progress_%d.cfg" % OS.get_process_id()
var _log_path: String = "user://test_daily_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_daily_best_%d.cfg" % OS.get_process_id()
var _real_economy: Economy = null


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	for path: String in [_log_path, _best_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _reset_daily() -> void:
	Daily.date_override = ""
	Daily.end()


func _wait_until(condition: Callable, limit: int = MAX_FRAMES) -> int:
	var frames: int = 0
	while frames < limit and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


func _frames(count: int) -> void:
	for _index: int in count:
		await tree().process_frame


## A store on the test file: 0 coins, every book entry unlocked; every level
## up to index `cleared_to` cleared (stars mask 1) and `unlocked` one above it.
func _store(cleared_to: int, unlocked: int = -1) -> ProgressStore:
	_remove_files()
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
	store.starter_granted = true
	for kind: String in ProgressStore.POWER_UPS:
		store.power_ups[kind] = 0
	for index: int in store.size_count():
		store.book_dates[index] = "2026-12-01"
		store.book_seen[index] = true
	var ids: Array[String] = store.level_ids()
	for index: int in range(cleared_to):
		store.level_stars[ids[index]] = ProgressStore.STAR_CLEAR
	store.unlocked = clampi(unlocked if unlocked > 0 else cleared_to + 1, 1, store.level_count())
	store.save()
	return store


func _saved() -> ProgressStore:
	return ProgressStore.load_from(Balance.load_default(), _progress_path)


## A daily runner of today's level on `date`, started, its session begun.
func _daily_runner(book: LevelBook, store: ProgressStore, date: String) -> LevelRunner:
	var id: String = Daily.level_for(book, store, date)
	Daily.begin(id, date)
	var runner: LevelRunner = LevelRunner.new(book, id, store)
	runner.start()
	return runner


func _win_runner(runner: LevelRunner) -> void:
	runner.goal_met = true
	runner.step(0.016)


## The last line of the test log, split into columns.
func _last_log_line() -> PackedStringArray:
	var text: String = FileAccess.get_file_as_string(_log_path).strip_edges()
	var lines: PackedStringArray = text.split("\n")
	return lines[lines.size() - 1].split(",") if lines.size() > 1 else PackedStringArray()


func _mode_column() -> int:
	return PlaytestLog.COLUMNS.find("mode")


# --- Rules (M3-AC-63) ----------------------------------------------------------

## Hidden until 3-2 is cleared: no level, no dot. With 3-2 just cleared
## (`unlocked` 13) 3-2 is the only eligible id and every date offers it.
func test_hidden_until_3_2_then_3_2_every_day() -> bool:
	var book: LevelBook = LevelBook.load_default()
	assert_eq(book.daily[0], "3-2", "the daily list opens at 3-2")
	var store: ProgressStore = _store(11, 12)
	assert_true(not Daily.is_open(book, store), "closed while 3-2 is not cleared")
	assert_eq(Daily.level_for(book, store, DAY), "", "no level while closed")
	assert_true(not Daily.dot_visible(book, store, DAY), "no dot while closed")
	store = _store(12)
	assert_eq(store.unlocked, 13, "clearing 3-2 opens 3-3")
	assert_true(Daily.is_open(book, store), "open once 3-2 is cleared")
	assert_eq(Daily.eligible(book, store), ["3-2"] as Array[String], "only 3-2 is eligible")
	for offset: int in range(0, 400, 7):
		var date: String = _date_after("2026-01-01", offset)
		assert_eq(Daily.level_for(book, store, date), "3-2", "%s offers 3-2" % date)
	assert_true(Daily.dot_visible(book, store, DAY), "the dot while today's is unplayed")
	_remove_files()
	return true


## Eligible ids follow `unlocked`; the day's id is eligible[days mod count] in
## daily order; never an unreached level; at 30 all 12 ids rotate.
func test_rotation_by_date_and_unlocked() -> bool:
	var book: LevelBook = LevelBook.load_default()
	var store: ProgressStore = _store(20, 21)
	var eligible: Array[String] = Daily.eligible(book, store)
	assert_eq(eligible, ["3-2", "3-5", "4-1", "4-3", "4-5", "5-1"] as Array[String], "the daily ids up to index 21 (5-1)")
	for offset: int in range(0, 60):
		var date: String = _date_after("2026-01-01", offset)
		var id: String = Daily.level_for(book, store, date)
		assert_eq(id, eligible[offset % eligible.size()], "%s is eligible[%d mod %d]" % [date, offset, eligible.size()])
		assert_true(book.level_index(id) <= store.unlocked, "%s: %s is reached" % [date, id])
	store = _store(29, 30)
	assert_eq(Daily.eligible(book, store).size(), 12, "at unlocked 30 all 12 are eligible")
	assert_eq(Daily.level_for(book, store, "2026-01-01"), "3-2", "day 0 is the first id")
	assert_eq(Daily.level_for(book, store, "2026-01-12"), "6-5", "day 11 is the last id")
	assert_eq(Daily.level_for(book, store, "2026-01-13"), "3-2", "day 12 wraps to the first")
	assert_eq(Daily.days_since_epoch("2026-12-07"), 340, "2026-12-07 is day 340")
	assert_eq(Daily.level_for(book, store, DAY), book.daily[340 % 12], "today's id")
	assert_true(Daily.level_for(book, store, DAY) != Daily.level_for(book, store, NEXT_DAY), "the next date offers another level")
	assert_eq(Daily.days_since_epoch("2027-03-01"), 424, "across a year end")
	_remove_files()
	return true


## The seed is the date; a replay of the day gets the same pieces, another day
## other pieces; a level started from its card keeps the level's seed.
func test_seed_is_the_date() -> bool:
	var book: LevelBook = LevelBook.load_default()
	var store: ProgressStore = _store(29, 30)
	assert_eq(Daily.seed_for(DAY), 20261207, "YYYYMMDD")
	var id: String = Daily.level_for(book, store, DAY)
	var balance: Balance = Balance.load_default()
	Daily.begin(id, DAY)
	var runner: LevelRunner = LevelRunner.new(book, id, store, null, balance)
	assert_true(runner.is_daily(), "a runner of the session's level is the daily")
	assert_eq(runner.queue_seed(), 20261207, "the daily's seed is the date")
	var first: Array[int] = _pieces(runner, balance)
	var again: Array[int] = _pieces(LevelRunner.new(book, id, store, null, balance), balance)
	assert_eq(again, first, "a replay of the day gets the same pieces")
	Daily.begin(id, NEXT_DAY)
	var other: Array[int] = _pieces(LevelRunner.new(book, id, store, null, balance), balance)
	assert_true(other != first, "another date gets other pieces")
	Daily.end()
	var plain: LevelRunner = LevelRunner.new(book, id, store, null, balance)
	assert_true(not plain.is_daily(), "without the session it is the level")
	assert_eq(plain.queue_seed(), int(book.level(id)["seed"]), "the level keeps its own seed")
	_reset_daily()
	_remove_files()
	return true


func _pieces(runner: LevelRunner, balance: Balance) -> Array[int]:
	var queue: PieceQueue = PieceQueue.new(balance)
	runner.configure_queue(queue)
	var result: Array[int] = []
	for _index: int in 40:
		result.append(queue.take())
	return result


## The first clear of the day adds 40 once and saves the date; a second clear
## the same day adds 0; the next date pays again. No stars, no level coins, no
## unlock, no attempt count, no fail streak, no assist.
func test_reward_once_a_day() -> bool:
	Daily.date_override = DAY
	var book: LevelBook = LevelBook.load_default()
	var store: ProgressStore = _store(29, 30)
	var coins: int = Balance.load_default().get_int("daily_clear_coins")
	assert_eq(coins, 40, "daily_clear_coins")
	var runner: LevelRunner = _daily_runner(book, store, DAY)
	var id: String = runner.level_id
	var stars_before: int = store.stars_mask(id)
	var attempts_before: int = store.attempts(id)
	assert_eq(runner.mode(), PlaytestLog.MODE_DAILY, "mode daily")
	assert_true(not runner.assist_available(), "no assist in a daily")
	_win_runner(runner)
	assert_eq(runner.outcome, LevelRunner.Outcome.WON, "won")
	assert_eq(runner.coins_earned, coins, "the first clear of the day pays 40")
	assert_eq(runner.stars_earned, 0, "no stars")
	var saved: ProgressStore = _saved()
	assert_eq(saved.coins, coins, "40 coins saved")
	assert_eq(saved.daily_last_cleared, DAY, "the date saved")
	assert_eq(saved.stars_mask(id), stars_before, "the level's stars unchanged")
	assert_eq(saved.attempts(id), attempts_before, "the level's attempts unchanged")
	assert_eq(saved.unlocked, 30, "no unlock")
	assert_true(not Daily.dot_visible(book, saved, DAY), "no dot once cleared")
	# A second clear the same day: 0.
	var again: LevelRunner = LevelRunner.new(book, id, store)
	again.start()
	_win_runner(again)
	assert_eq(again.coins_earned, 0, "a second clear the same day adds 0")
	assert_eq(_saved().coins, coins, "still 40")
	# A daily fail writes no fail streak.
	var fail: LevelRunner = LevelRunner.new(book, id, store)
	fail.start()
	fail.step(0.016, true)
	assert_eq(fail.outcome, LevelRunner.Outcome.FAILED_PILE, "failed")
	assert_eq(_saved().fails_in_a_row(id), 0, "no penalty: f_ unchanged")
	# The next date: a level again, paid again.
	Daily.date_override = NEXT_DAY
	assert_true(Daily.dot_visible(book, store, NEXT_DAY), "the dot comes back the next day")
	var next: LevelRunner = _daily_runner(book, store, NEXT_DAY)
	assert_true(next.level_id != "", "the next date offers a level")
	_win_runner(next)
	assert_eq(next.coins_earned, coins, "the next day pays 40 again")
	assert_eq(_saved().coins, 2 * coins, "80 in all")
	assert_eq(_saved().daily_last_cleared, NEXT_DAY, "the new date saved")
	_reset_daily()
	_remove_files()
	return true


## A level line of the session's level is written with mode daily; a plain
## level line stays `level`.
func test_log_mode_daily() -> bool:
	_remove_files()
	var log: PlaytestLog = PlaytestLog.new(_log_path)
	Daily.begin("3-2", DAY)
	log.append_game("t", "None", "off", 1.0, 10, "none", 0, 1, 0, 0.0, 0, PlaytestLog.END_CLEAR, {"mode": PlaytestLog.MODE_LEVEL, "level_id": "3-2"})
	assert_eq(_last_log_line()[_mode_column()], PlaytestLog.MODE_DAILY, "the daily line")
	log.append_game("t", "None", "off", 1.0, 10, "none", 0, 1, 0, 0.0, 0, PlaytestLog.END_CLEAR, {"mode": PlaytestLog.MODE_LEVEL, "level_id": "3-3"})
	assert_eq(_last_log_line()[_mode_column()], PlaytestLog.MODE_LEVEL, "another level is not the daily")
	Daily.end()
	log.append_game("t", "None", "off", 1.0, 10, "none", 0, 1, 0, 0.0, 0, PlaytestLog.END_CLEAR, {"mode": PlaytestLog.MODE_LEVEL, "level_id": "3-2"})
	assert_eq(_last_log_line()[_mode_column()], PlaytestLog.MODE_LEVEL, "no session: level")
	_reset_daily()
	_remove_files()
	return true


# --- Save (M3-AC-56, daily part) -------------------------------------------------

func test_daily_date_survives_restart_and_resets_clear_it() -> bool:
	var store: ProgressStore = _store(12)
	store.daily_last_cleared = DAY
	store.save()
	assert_eq(_saved().daily_last_cleared, DAY, "survives a restart")
	var cleared: ProgressStore = _saved()
	cleared.clear_level_progress()
	cleared.save()
	assert_eq(_saved().daily_last_cleared, "", "Clear level progress clears it")
	store = _saved()
	store.daily_last_cleared = DAY
	store.save()
	store.delete_files()
	assert_eq(store.daily_last_cleared, "", "Reset progress clears it in memory")
	assert_eq(_saved().daily_last_cleared, "", "and on disk")
	_remove_files()
	return true


# --- Screens ---------------------------------------------------------------------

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
	main.refresh_daily_dot()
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
	_reset_daily()
	_remove_files()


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


func _play_today(main: Node) -> bool:
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	var game: Node2D = main.get_node("Game") as Node2D
	if not ui.levels_open():
		ui.menu_screen.levels_button().pressed.emit()
	var card: TodayCard = ui.level_map_screen.today_card()
	if card == null:
		return false
	card.play_button().pressed.emit()
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and not main.transitioning() and game._held != null)
	return game.in_level_mode() and game.state == game.State.PLAYING


## The whole daily from the menu: the dot, the Today card, Play, the daily
## attempt (date seed, mode daily), the win overlay "Daily +40" with the coin
## cue and no Next level; back on the map "Cleared today +40", no dot on the
## menu; a replay wins "+0" in grey; Try again keeps the daily.
func test_today_card_play_and_daily_win() -> bool:
	Daily.date_override = DAY
	var store: ProgressStore = _store(29, 30)
	var economy: Economy = Economy.new(store, Balance.load_default())
	var main: Node = await _boot_main(economy)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	var today: String = Daily.level_for(game.levels(), store, DAY)
	assert_true(ui.menu_screen.daily_dot_visible(), "the gold dot while today's daily is unplayed")
	ui.menu_screen.levels_button().pressed.emit()
	assert_true(ui.levels_open(), "the map")
	var card: TodayCard = ui.level_map_screen.today_card()
	assert_not_null(card, "the Today card")
	if card == null:
		await _shut_down_main(main)
		return true
	assert_eq(card.level_id, today, "today's level")
	assert_eq(card.status_text(), "Level %s" % today, "its id")
	assert_true(card.play_button().visible and card.play_button().text == TodayCard.PLAY_WORD, "Play")
	assert_eq(card.reward_text(), "", "no reward before the clear")
	var expected_rules: Array[String] = []
	for rule: String in LevelBook.rules(game.levels().level(today)):
		expected_rules.append(rule)
	if expected_rules.is_empty():
		expected_rules.append("none")
	assert_eq(card.chip_rules(), expected_rules, "one chip per rule")
	assert_true(await _play_today(main), "Play starts the daily")
	assert_true(game.level_runner.is_daily(), "a daily attempt")
	assert_eq(game.level_runner.level_id, today, "of today's level")
	assert_eq(game.level_runner.queue_seed(), 20261207, "with the date seed")
	ui.level_win_screen.follow_system_motion = false
	await _win(main)
	assert_true(ui.level_win_screen.is_open(), "the win overlay")
	assert_true(ui.level_win_screen.is_daily(), "the daily win")
	assert_eq(ui.level_win_screen.ribbon_text(), LevelWinScreen.TITLE_DAILY, "Daily clear")
	assert_true(not ui.level_win_screen.stars_row_visible(), "no stars")
	assert_true(not ui.level_win_screen.next_button().visible, "no Next level")
	assert_true(ui.level_win_screen.is_animating(), "the reward counts up")
	await _wait_until(func() -> bool: return not ui.level_win_screen.is_animating(), 200)
	assert_eq(ui.level_win_screen.daily_text(), "Daily +40", "Daily +40")
	assert_true(not ui.level_win_screen.coin_is_grey(), "in gold")
	assert_eq(economy.coins(), 40, "paid")
	var lines: PackedStringArray = _last_log_line()
	assert_eq(lines[_mode_column()], PlaytestLog.MODE_DAILY, "the log line has mode daily")
	assert_eq(lines[PlaytestLog.COLUMNS.find("ended")], PlaytestLog.END_CLEAR, "a clear")
	# Levels: the map, the card cleared with its reward.
	ui.level_win_screen.levels_button().pressed.emit()
	assert_true(ui.levels_open(), "back to the map")
	assert_true(not Daily.is_active(), "leaving ends the daily")
	card = ui.level_map_screen.today_card()
	assert_eq(card.status_text(), TodayCard.CLEARED_WORDS, "Cleared today")
	assert_eq(card.reward_text(), "+40", "the reward shown")
	assert_eq(card.play_button().text, TodayCard.REPLAY_WORD, "Replay")
	assert_true(not ui.menu_screen.daily_dot_visible(), "no dot once cleared")
	await _wait_until(func() -> bool: return not main.transitioning())
	# A replay: "+0" in grey, nothing paid.
	assert_true(await _play_today(main), "Replay starts the daily again")
	await _win(main)
	ui.level_win_screen.skip()
	assert_eq(ui.level_win_screen.daily_text(), "Daily +0", "+0 on a replay")
	assert_true(ui.level_win_screen.coin_is_grey(), "in grey")
	assert_eq(economy.coins(), 40, "nothing more")
	# Try again keeps the daily (same date seed).
	ui.level_win_screen.try_again_button().pressed.emit()
	assert_true(game.in_level_mode() and game.level_runner.is_daily(), "Try again is the daily")
	assert_eq(game.level_runner.queue_seed(), 20261207, "same seed")
	# Home: the menu, no dot; a normal level from its card is not the daily.
	await _win(main)
	ui.level_win_screen.home_button().pressed.emit()
	await _wait_until(func() -> bool: return ui.menu_accepts_input() and not main.transitioning())
	assert_true(not ui.menu_screen.daily_dot_visible(), "no dot after Home")
	assert_true(main.start_level(today), "today's level from its start card")
	assert_true(not game.level_runner.is_daily(), "is a normal attempt")
	await _shut_down_main(main)
	return true


## The next date lights the dot again on the menu.
func test_dot_follows_the_date() -> bool:
	Daily.date_override = DAY
	var store: ProgressStore = _store(12)
	store.daily_last_cleared = DAY
	store.save()
	var economy: Economy = Economy.new(store, Balance.load_default())
	var main: Node = await _boot_main(economy)
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	assert_true(not ui.menu_screen.daily_dot_visible(), "cleared today: no dot")
	Daily.date_override = NEXT_DAY
	main.refresh_daily_dot()
	assert_true(ui.menu_screen.daily_dot_visible(), "the next day: the dot")
	store.clear_level_progress()
	main.refresh_daily_dot()
	assert_true(not ui.menu_screen.daily_dot_visible(), "closed again: no dot")
	await _shut_down_main(main)
	return true


## The Today card and the dot are on screen and inside their limits at 1080 x
## 1920, 2400 and 2640: the card 952 wide, pinned under the header (it stays put
## while the tier list scrolls, and the list starts under it), its Play inside it;
## the dot inside the Levels button. Hidden while closed, the list then starting
## under the header.
func test_card_and_dot_layout_on_phone_sizes() -> bool:
	Daily.date_override = DAY
	var original: Vector2i = tree().root.size
	var store: ProgressStore = _store(29, 30)
	var economy: Economy = Economy.new(store, Balance.load_default())
	var main: Node = await _boot_main(economy)
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	for size: Vector2i in PHONE_SIZES:
		tree().root.size = size
		await _frames(4)
		var tag: String = "%dx%d" % [size.x, size.y]
		var screen: Rect2 = ui.get_viewport().get_visible_rect()
		var levels: Rect2 = ui.menu_screen.levels_button().get_global_rect()
		var dot: Control = ui.menu_screen.get_node("%DailyDot") as Control
		assert_true(dot.is_visible_in_tree(), "%s: the dot shows" % tag)
		# Home revamp 6.5 (SOU-228): the red "!" badge is centred 12 px inside the button's
		# top right corner and reaches at most 12 px outside it (was a dot inside the button).
		assert_true(levels.grow(12.0 + 24.0 * (dot.scale.x - 1.0) + 1.0).encloses(dot.get_global_rect()), "%s: the dot %s is on the Levels button %s" % [tag, dot.get_global_rect(), levels])
		assert_true(screen.encloses(levels), "%s: the Levels button is on screen" % tag)
		ui.menu_screen.levels_button().pressed.emit()
		# Past the open animation and the scroll settle: the list as the player first sees it.
		var map_screen: LevelMapScreen = ui.level_map_screen
		var safe: Control = map_screen.get_node("%Safe") as Control
		await _wait_until(func() -> bool: return safe.scale.is_equal_approx(Vector2.ONE))
		await _frames(8)
		var card: TodayCard = map_screen.today_card()
		assert_true(card != null and card.is_visible_in_tree(), "%s: the Today card shows" % tag)
		if card == null:
			break
		var rect: Rect2 = card.get_global_rect()
		var scroller: ScrollContainer = map_screen.scroll()
		var list: Rect2 = scroller.get_global_rect()
		var head: Rect2 = map_screen.header().get_global_rect()
		# Pinned (Board 2026-12-07): outside the scrolling list, under the header, and the
		# list starts under it.
		assert_true(not scroller.is_ancestor_of(card), "%s: the card is not in the scrolling list" % tag)
		assert_true(rect.position.y >= head.end.y and rect.position.y - head.end.y <= float(UiTokens.SPACE_3) + 1.0, "%s: the card %s is right under the header %s" % [tag, rect, head])
		assert_true(list.position.y >= rect.end.y and list.position.y - rect.end.y <= float(UiTokens.SPACE_3) + 1.0, "%s: the list %s starts right under the card %s" % [tag, list, rect])
		# Scrolled to the bottom (tier 1) and to the top: the card stays where it is.
		var bar: VScrollBar = scroller.get_v_scroll_bar()
		assert_true(bar.max_value - bar.page > 1.0, "%s: the tier list does scroll" % tag)
		for target: int in [int(bar.max_value), 0]:
			scroller.scroll_vertical = target
			await _frames(2)
			assert_true(card.get_global_rect().is_equal_approx(rect), "%s: scrolled to %d, the card stays at %s" % [tag, scroller.scroll_vertical, card.get_global_rect()])
			assert_true(card.is_visible_in_tree(), "%s: scrolled to %d, the card still shows" % [tag, scroller.scroll_vertical])
		var tiers: Array[TierPanel] = ui.level_map_screen.panels()
		assert_true(is_equal_approx(card.size.x, float(UiTokens.LEVEL_PANEL_WIDTH)), "%s: 952 wide (%s)" % [tag, card.size.x])
		assert_true(is_equal_approx(card.size.x, tiers[0].size.x), "%s: as wide as a tier panel" % tag)
		assert_true(card.size.y >= float(TodayCard.HEIGHT) and card.size.y <= float(TodayCard.HEIGHT) + 30.0, "%s: about 150 tall (%s)" % [tag, card.size.y])
		assert_true(screen.encloses(rect), "%s: on screen" % tag)
		var play: Rect2 = card.play_button().get_global_rect()
		assert_true(rect.encloses(play) and card.play_button().size.y >= 96.0, "%s: Play %s is inside the card, a thumb target" % [tag, play])
		assert_true(tiers[0].get_global_rect().position.y >= rect.end.y, "%s: the tiers are under the card" % tag)
		ui.close_levels()
		await _frames(2)
	tree().root.size = original
	await _frames(3)
	await _shut_down_main(main)
	# Closed: no card on the map.
	var closed: ProgressStore = _store(11, 12)
	var map: LevelMapScreen = (load(MAP_SCENE) as PackedScene).instantiate() as LevelMapScreen
	tree().root.add_child(map)
	map.setup(closed, LevelBook.load_default())
	map.open()
	var map_safe: Control = map.get_node("%Safe") as Control
	await _wait_until(func() -> bool: return map_safe.scale.is_equal_approx(Vector2.ONE))
	await _frames(2)
	assert_true(map.today_card() == null, "no Today card before 3-2 is cleared")
	var header_end: float = map.header().get_global_rect().end.y
	var list_top: float = map.scroll().get_global_rect().position.y
	assert_true(list_top >= header_end and list_top - header_end <= float(UiTokens.SPACE_3) + 1.0, "no card: the list %s starts right under the header %s" % [list_top, header_end])
	tree().root.remove_child(map)
	map.free()
	_reset_daily()
	_remove_files()
	return true


static func _date_after(date: String, days: int) -> String:
	var parts: PackedStringArray = date.split("-")
	var unix: int = Time.get_unix_time_from_datetime_dict({"year": parts[0].to_int(), "month": parts[1].to_int(), "day": parts[2].to_int(), "hour": 0, "minute": 0, "second": 0})
	var result: Dictionary = Time.get_date_dict_from_unix_time(unix + days * 86400)
	return "%04d-%02d-%02d" % [int(result["year"]), int(result["month"]), int(result["day"])]
