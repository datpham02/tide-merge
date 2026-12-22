extends TestCase
## Level mode in the game scene (m3-design.md 2, 3.1, 4.3, 7.7; SOU-160): a
## level starts from its id, the game feeds its `LevelRunner` (drops, merges,
## score, warnings, power-ups, the end window), a win beats a loss in a frame,
## a level is won and failed out of drops from a script, Try again gives the
## same pieces, tier 3, 5 and 6 levels apply their tide, timer and tilt and
## the endless values come back after, the level clock freezes, the assist
## Pop spends nothing, a level never touches the endless best, and the flow
## owner starts only open levels. Every save, best score, log and settings
## file is a per-process test file; every wait is bounded.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const MAX_FRAMES: int = 600

var _progress_path: String = "user://test_level_mode_progress_%d.cfg" % OS.get_process_id()
var _log_path: String = "user://test_level_mode_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_level_mode_best_%d.cfg" % OS.get_process_id()
## The shared power-ups' own economy, put back after each game test.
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


## An economy on the test file: 0 coins, no item, every book entry already
## unlocked (so no book coin mixes into a level coin check), `fails` failed
## attempts in a row on `1-1`.
func _economy(fails: int = 0) -> Economy:
	_remove_files()
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
	store.starter_granted = true
	for kind: String in ProgressStore.POWER_UPS:
		store.power_ups[kind] = 0
	for index: int in store.size_count():
		store.book_dates[index] = "2026-12-01"
		store.book_seen[index] = true
	if fails > 0:
		store.level_fails["1-1"] = fails
	store.save()
	return Economy.new(store, balance)


func _saved() -> ProgressStore:
	return ProgressStore.load_from(Balance.load_default(), _progress_path)


## The game scene on its own, on the menu, on `economy` and test files.
func _boot(economy: Economy) -> Node2D:
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	tree().root.add_child(game)
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	_real_economy = game.power_ups.economy
	game.power_ups.economy = economy
	await step_physics(1)
	return game


## Starts level `id` in `game` and waits for its first waiting piece.
func _start_level(game: Node2D, id: String) -> bool:
	if not game.prepare_level(id):
		return false
	game.begin_play()
	await step_physics(1)
	return true


func _shut_down(game: Node2D) -> void:
	await step_physics(2)
	tree().paused = false
	game._set_lateral(0.0)
	if game.get_parent() != null:
		game.get_parent().remove_child(game)
	game.power_ups.new_game()
	game.power_ups.economy = _real_economy
	game.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


## The queue code of the waiting piece (a size, or a special's negative code).
static func _held_code(game: Node2D) -> int:
	var held: Piece = game._held
	if held == null:
		return 0
	return held.special if held.is_special() else held.size


## A tap in the play area at pool x `x_units` (one finger down and up).
func _tap(game: Node2D, x_units: float) -> void:
	var layout: PoolLayout = game.layout
	game.pointer_pressed(Vector2(layout.units_to_x(x_units), layout.floor_y - 1.0), 0)
	game.pointer_released(0)


## Drops `count` pieces with real taps, each into an empty pool (the dropped
## piece is removed at once, so nothing merges and nothing piles up), and
## returns the queue codes of the dropped pieces in order.
func _drop_into_empty_pool(game: Node2D, count: int) -> Array[int]:
	var codes: Array[int] = []
	for _index: int in count:
		await _wait_until(func() -> bool: return game._held != null or game.state != game.State.PLAYING, 120)
		if game._held == null:
			break
		codes.append(_held_code(game))
		_tap(game, 50.0)
		_clear_pool(game)
		game._cooldown = 0.0
	return codes


func _clear_pool(game: Node2D) -> void:
	for piece: Piece in game._pool_pieces():
		game._remove_piece(piece)


## A creature or special of `code` resting on the floor at pool x `x_units`.
func _on_floor(game: Node2D, code: int, x_units: float) -> Piece:
	var radius: float = SpecialPieces.radius_units(code, game.balance) if SpecialPieces.is_special(code) else game.balance.radius_units(code)
	var at: Vector2 = Vector2(game.layout.units_to_x(x_units), game.layout.height_to_y(radius))
	return game._create_pool_piece(code, at, Vector2.ZERO)


## Two pieces of `size - 1` merge into `size` through the game's own merge path.
func _merge_into(game: Node2D, size: int) -> void:
	var a: Piece = _on_floor(game, size - 1, 15.0)
	var b: Piece = _on_floor(game, size - 1, 85.0)
	game._complete_merge(a, b, size)


# --- Tests -------------------------------------------------------------------

## Start `1-1` from a script and play it to a win: drops counted, the Make
## goal met by a merge, the celebration, `level_won` with all three stars and
## 15 + 5 + 5 first-time coins, saved with the next level open; the endless
## best is untouched.
func test_level_1_1_played_to_a_win() -> bool:
	var economy: Economy = _economy()
	var game: Node2D = await _boot(economy)
	var started: Array[String] = []
	var drops: Array[int] = []
	var progress: Array[int] = []
	var won: Array = []
	game.level_started.connect(func(id: String) -> void: started.append(id))
	game.level_drops_changed.connect(func(left: int, _warn: bool) -> void: drops.append(left))
	game.level_goal_progress.connect(func(_kind: String, value: int, _target: int) -> void: progress.append(value))
	game.level_won.connect(func(id: String, stars: int, new_stars: int, coins: int) -> void: won.append([id, stars, new_stars, coins]))
	assert_true(await _start_level(game, "1-1"), "1-1 starts")
	assert_eq(started, ["1-1"], "level_started")
	assert_true(game.in_level_mode(), "in level mode")
	assert_eq(game.state, game.State.PLAYING, "playing")
	assert_eq(_saved().attempts("1-1"), 1, "the start write counts the attempt")
	await _drop_into_empty_pool(game, 3)
	assert_eq(game.level_runner.drops, 3, "three tap drops counted")
	assert_eq(drops.back(), 12, "drops chip: 15 - 3")
	_merge_into(game, 4)
	assert_true(progress.has(4), "goal progress reports the clownfish")
	await step_physics(1)
	assert_eq(game.state, game.State.LEVEL_CLEAR, "the win celebration starts")
	# The win is saved at the start of the celebration (M3-AC-14).
	var saved: ProgressStore = _saved()
	assert_eq(saved.stars_mask("1-1"), ProgressStore.STARS_MASK_MAX, "three stars saved")
	assert_eq(saved.unlocked, 2, "1-2 opens")
	assert_eq(saved.coins, 25, "15 for the clear, 5 + 5 for the two bonus stars")
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER, 200)
	assert_eq(won.size(), 1, "level_won once")
	if won.size() == 1:
		assert_eq(won[0], ["1-1", ProgressStore.STARS_MASK_MAX, ProgressStore.STARS_MASK_MAX, 25], "level_won payload")
	assert_true(game.level_over(), "the attempt waits for its overlay")
	assert_eq(game._all_pieces().size(), 0, "the celebration popped every piece")
	game.abandon_game()
	assert_true(not game.in_level_mode(), "the menu leaves level mode")
	assert_eq(game.best_score(), 0, "a level never changes the endless best")
	assert_eq(_saved().coins, 25, "no M2 formula coin on leaving")
	await _shut_down(game)
	return true


## `1-1` played out of drops: 15 drops, then no waiting piece, Next empty, a
## tap drops nothing and is not kept, the 3.0 s end window, then the fail
## fade and `level_failed` "out_of_drops"; the fail is saved, no coin.
func test_level_1_1_out_of_drops() -> bool:
	var economy: Economy = _economy()
	var game: Node2D = await _boot(economy)
	var nexts: Array[int] = []
	var windows: Array[float] = []
	var failed: Array = []
	var on_next: Callable = func(code: int) -> void: nexts.append(code)
	GameEvents.next_changed.connect(on_next)
	game.level_end_window_changed.connect(func(left: float, _total: float) -> void: windows.append(left))
	game.level_failed.connect(func(id: String, reason: String) -> void: failed.append([id, reason]))
	assert_true(await _start_level(game, "1-1"), "1-1 starts")
	var codes: Array[int] = await _drop_into_empty_pool(game, 15)
	assert_eq(codes.size(), 15, "15 pieces dropped")
	assert_eq(game.level_runner.drops_left(), 0, "budget spent")
	assert_eq(nexts.back(), SpecialPieces.NONE, "Next is empty with the last piece")
	await step_physics(3)
	assert_eq(game._held, null, "no new waiting piece after the last drop")
	_tap(game, 30.0)
	assert_eq(game.level_runner.drops, 15, "a tap drops nothing")
	assert_true(not game._drop_queued, "and is not kept")
	assert_true(game.level_runner.end_window_running(), "the end window runs")
	await _wait_until(func() -> bool: return game.state != game.State.PLAYING, 300)
	assert_eq(game.state, game.State.SINKING, "the fail fade")
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER, 100)
	assert_eq(failed, [["1-1", game.FAIL_OUT_OF_DROPS]], "level_failed out of drops")
	assert_true(windows.size() > 10 and windows[0] > 2.5 and windows.back() == 0.0, "the window drains from 3.0 to 0")
	var saved: ProgressStore = _saved()
	assert_eq(saved.fails_in_a_row("1-1"), 1, "the fail is saved")
	assert_eq(saved.stars_mask("1-1"), 0, "no star")
	assert_eq(saved.coins, 0, "a fail pays nothing")
	GameEvents.next_changed.disconnect(on_next)
	await _shut_down(game)
	return true


## Try again gives the same pieces in the same order, and counts an attempt.
func test_retry_gives_the_same_pieces() -> bool:
	var economy: Economy = _economy()
	var game: Node2D = await _boot(economy)
	assert_true(await _start_level(game, "1-1"), "1-1 starts")
	var first: Array[int] = await _drop_into_empty_pool(game, 12)
	game.retry_level()
	assert_eq(game.state, game.State.PLAYING, "Try again starts at once")
	assert_eq(game.level_runner.drops, 0, "a fresh attempt")
	var second: Array[int] = await _drop_into_empty_pool(game, 12)
	assert_eq(first.size(), 12, "twelve pieces")
	assert_eq(second, first, "the same pieces in the same order")
	var saved: ProgressStore = _saved()
	assert_eq(saved.attempts("1-1"), 2, "the retry counts an attempt")
	assert_eq(saved.fails_in_a_row("1-1"), 0, "an abandoned attempt is no fail")
	# Restart from Pause does the same.
	GameEvents.request_restart()
	assert_eq(_saved().attempts("1-1"), 3, "Restart counts an attempt")
	assert_eq(await _drop_into_empty_pool(game, 12), first, "Restart gives the same pieces")
	await _shut_down(game)
	return true


## Tier 3, 5 and 6 levels apply their tide, timer, tilt and mix; the Settings
## variant has no effect in a level; an endless game afterwards has the data
## file's values again.
func test_level_overrides_and_endless_restore() -> bool:
	var economy: Economy = _economy()
	var game: Node2D = await _boot(economy)
	var balance: Balance = game.balance
	var book: LevelBook = game.levels()
	var presets: Dictionary = balance.values["tide_presets"]
	var cases: Dictionary = {
		"3-1": {"tide": "gentle", "tilt": false, "timer": 0.0, "variant": SettingsStore.VARIANT_TIDE},
		"5-4": {"tide": "", "tilt": true, "timer": 8.0, "variant": SettingsStore.VARIANT_TILT},
		"6-1": {"tide": "standard", "tilt": true, "timer": 7.0, "variant": SettingsStore.VARIANT_BOTH},
	}
	for id: String in cases:
		var want: Dictionary = cases[id]
		assert_true(await _start_level(game, id), "%s starts" % id)
		var tide: Tide = game.tide
		var timer: DropTimer = game.drop_timer
		var tide_name: String = want["tide"]
		assert_eq(game._tide_enabled, not tide_name.is_empty(), "%s tide on/off" % id)
		if not tide_name.is_empty():
			var preset: Dictionary = presets[tide_name]
			assert_eq(tide.low, float(preset["tide_low"]), "%s tide_low" % id)
			assert_eq(tide.high, float(preset["tide_high"]), "%s tide_high" % id)
			assert_eq(tide.period, float(preset["tide_period_s"]), "%s tide_period_s" % id)
			assert_true(absf(game.line_height - float(preset["tide_high"])) < 0.01, "%s starts at high tide (%.4f)" % [id, game.line_height])
		assert_eq(game._tilt_enabled, want["tilt"], "%s tilt on/off" % id)
		assert_eq(timer.enabled, float(want["timer"]) > 0.0, "%s timer on/off" % id)
		if float(want["timer"]) > 0.0:
			assert_eq(timer.total, float(want["timer"]), "%s timer seconds" % id)
		assert_eq(game.queue.weights(), book.mix_weights(str(game.level_runner.row["mix"])), "%s mix" % id)
		assert_eq(game.level_variant(), want["variant"], "%s effective variant" % id)
	# The Settings variant does nothing in a level (M3-AC-19): no restart.
	var attempts: int = _saved().attempts("6-1")
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_TIDE)
	assert_eq(_saved().attempts("6-1"), attempts, "the variant switch starts no attempt")
	assert_true(game._tilt_enabled and game._tide_enabled, "and changes no level rule")
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	# The endless game: every value of the data file again (2.9).
	game.prepare_game()
	game.begin_play()
	await step_physics(1)
	var endless_tide: Tide = Tide.new(balance)
	assert_true(not game.in_level_mode(), "endless is not level mode")
	assert_eq(game.tide.low, endless_tide.low, "endless tide_low")
	assert_eq(game.tide.high, endless_tide.high, "endless tide_high")
	assert_eq(game.tide.period, endless_tide.period, "endless tide_period_s")
	assert_eq(game.tide.start_phase, endless_tide.start_phase, "endless tide start phase")
	assert_eq(game.drop_timer.enabled, balance.get_bool("drop_timer_enabled"), "endless timer from the data file")
	assert_eq(game.drop_timer.get_overrides(), {}, "endless has no timer override")
	assert_true(not game._tilt_enabled and not game._tide_enabled, "endless variant None")
	assert_true(not game.queue.is_level_stream(), "endless queue is not seeded")
	assert_eq(game.queue.weights(), PieceQueue.new(balance).weights(), "endless weights")
	await _shut_down(game)
	return true


## The level clock runs in play only: frozen in Pause and in the win
## celebration; an endless game has none.
func test_level_clock_freezes() -> bool:
	var economy: Economy = _economy()
	var game: Node2D = await _boot(economy)
	assert_true(await _start_level(game, "1-1"), "1-1 starts")
	await step_physics(30)
	var running: float = game.level_time
	assert_true(running > 0.4, "the clock runs in play (%.3f)" % running)
	game._set_paused(true)
	await step_physics(30)
	assert_eq(game.level_time, running, "frozen in Pause")
	game._set_paused(false)
	await step_physics(10)
	assert_true(game.level_time > running, "runs again after Resume")
	_merge_into(game, 4)
	await step_physics(1)
	assert_eq(game.state, game.State.LEVEL_CLEAR, "celebration")
	var at_win: float = game.level_time
	await step_physics(20)
	assert_eq(game.level_time, at_win, "frozen in the win celebration")
	game.abandon_game()
	game.prepare_game()
	game.begin_play()
	await step_physics(20)
	assert_eq(game.level_time, 0.0, "no level clock in the endless game")
	await _shut_down(game)
	return true


## A win and a loss in the same frame is a win (2.2); a loss alone fails the
## level "Pile too high" with the sink and pays nothing.
func test_win_beats_loss_and_pile_fail() -> bool:
	var economy: Economy = _economy()
	var game: Node2D = await _boot(economy)
	var failed: Array = []
	game.level_failed.connect(func(id: String, reason: String) -> void: failed.append([id, reason]))
	assert_true(await _start_level(game, "1-1"), "1-1 starts")
	game._level_pile_lost = true
	_merge_into(game, 4)
	await step_physics(1)
	assert_eq(game.state, game.State.LEVEL_CLEAR, "the win wins")
	assert_eq(game.level_runner.outcome, LevelRunner.Outcome.WON, "outcome won")
	game.retry_level()
	assert_eq(game.state, game.State.PLAYING, "Try again after a win")
	game._level_pile_lost = true
	await step_physics(1)
	assert_eq(game.state, game.State.SINKING, "the pile fail sinks")
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER, 100)
	assert_eq(failed, [["1-1", game.FAIL_PILE]], "level_failed pile")
	assert_eq(_saved().fails_in_a_row("1-1"), 1, "the fail is saved")
	assert_eq(_saved().coins, 25, "only the first win paid")
	await _shut_down(game)
	return true


## The assist (2.5): after 3 fails in a row the attempt has one free Pop that
## spends no item and costs ★ No power-ups; an inventory Pop costs it too.
func test_assist_pop_and_power_up_star() -> bool:
	var economy: Economy = _economy(3)
	var game: Node2D = await _boot(economy)
	var assist: Array[bool] = []
	game.level_assist_changed.connect(func(on: bool) -> void: assist.append(on))
	assert_true(await _start_level(game, "1-1"), "1-1 starts")
	assert_eq(assist, [true], "the assist is announced")
	assert_true(game.assist_pop_available(), "assist available")
	var piece: Piece = _on_floor(game, 2, 30.0)
	assert_true(game.use_assist_pop(piece), "the assist Pop works")
	assert_eq(economy.owned(PowerUps.POP), 0, "it spends no item")
	assert_true(game.level_runner.power_up_used, "it costs ★ No power-ups")
	assert_true(not game.use_assist_pop(_on_floor(game, 2, 70.0)), "only one")
	assert_eq(assist.back(), false, "the assist is gone")
	# An inventory Pop in a fresh attempt.
	_clear_pool(game)
	economy.store.power_ups[PowerUps.POP] = 1
	game.retry_level()
	await step_physics(1)
	assert_true(not game.level_runner.power_up_used, "a fresh attempt")
	var target: Piece = _on_floor(game, 2, 30.0)
	game.power_ups.tap_slot(PowerUps.POP)
	assert_true(game.power_ups.use_on(target), "an inventory Pop")
	assert_true(game.level_runner.power_up_used, "an inventory Pop costs ★ No power-ups")
	await _shut_down(game)
	return true


## The flow owner: only an open level starts, through the Play cross-fade;
## Back after a finished attempt and `leave_level` go to the menu; Play then
## starts the endless game.
func test_main_starts_open_levels_only() -> bool:
	var economy: Economy = _economy()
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
	_real_economy = game.power_ups.economy
	game.power_ups.economy = economy
	ui.set_economy(economy)
	ui.show_menu(game.best_score(), false)
	await _wait_until(func() -> bool: return ui.menu_accepts_input() and not main.transitioning())
	assert_true(not main.start_level("2-1"), "a locked level does not start")
	assert_true(not main.start_level("9-9"), "an unknown level does not start")
	assert_true(game.on_menu(), "still on the menu")
	assert_true(main.start_level("1-1"), "1-1 starts")
	assert_true(not main.start_level("1-1"), "a second press during the fade does nothing")
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and not main.transitioning())
	assert_true(game.in_level_mode() and game._held != null, "the level is in play after the fade")
	# Win, then Back on the finished attempt goes to the menu (7.7).
	_merge_into(game, 4)
	await _wait_until(func() -> bool: return game.level_over(), 200)
	main._on_back()
	await _wait_until(func() -> bool: return ui.menu_accepts_input() and not main.transitioning())
	assert_true(game.on_menu() and not game.in_level_mode(), "Back leaves the level")
	# Levels from Pause (leave_level) on a running attempt.
	assert_true(main.start_level("1-2"), "1-2 is open now")
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and not main.transitioning())
	main.leave_level()
	await _wait_until(func() -> bool: return ui.menu_accepts_input() and not main.transitioning())
	assert_true(game.on_menu() and not game.in_level_mode(), "leave_level goes to the menu")
	assert_eq(_saved().fails_in_a_row("1-2"), 0, "leaving is no fail")
	# Play is the endless game.
	main._on_play_pressed()
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and not main.transitioning())
	assert_true(not game.in_level_mode(), "Play starts the endless game")
	assert_true(not game.queue.is_level_stream(), "unseeded")
	await step_physics(2)
	tree().paused = false
	tree().root.remove_child(main)
	game.power_ups.new_game()
	game.power_ups.economy = _real_economy
	main.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
