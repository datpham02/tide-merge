extends TestCase
## The drop timer's auto-drop on the live game scene (m1-design.md section 4
## and 4.1, revision 6): item 51 with the shipped data (no timer in any
## variant, on a plankton and on a puffer), and with the flag on (the mode
## override of section 4.1, which is also QA's flag): the tap and the loss
## that win over an expiry in the same frame (29, 50), the auto-drop's
## feedback (30), the tap guard and its tunable (32, 34), an armed power-up
## and a sweep (48), and a level's override that does not leak into the next
## normal game. Items 21 to 28, 31 and 33 are in test_acceptance_core.gd.
## Every wait is a bounded number of physics ticks; the timer is shortened
## through `balance.values` (the timer reads it on every start). The log, the
## best score and the power-up save go to test files.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const MAX_FRAMES: int = 600
const TIMER_ON: Dictionary = {"drop_timer_enabled": true}
## Short timer: 1.0 s with a 0.4 s warning.
const SHORT_TIMER_S: float = 1.0
const SHORT_WARN_S: float = 0.4
const VARIANTS: Array[String] = [
	SettingsStore.VARIANT_NONE, SettingsStore.VARIANT_TILT,
	SettingsStore.VARIANT_TIDE, SettingsStore.VARIANT_BOTH,
]

## Per-run test files (SOU-168): every checkout shares one `user://` folder.
var LOG_PATH: String = unique_user_path("test_auto_drop_log.csv")
var BEST_PATH: String = unique_user_path("test_auto_drop_best.cfg")
var PROGRESS_PATH: String = unique_user_path("test_auto_drop_progress.cfg")

var _real_economy: Economy = null


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for path: String in [LOG_PATH, BEST_PATH, PROGRESS_PATH, PROGRESS_PATH + ".bak", PROGRESS_PATH + ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _ticks(seconds: float) -> int:
	return int(ceil(seconds * physics_hz()))


func _wait_until(condition: Callable) -> int:
	var frames: int = 0
	while frames < MAX_FRAMES and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


## The standalone game scene in `variant`, started through `prepare_game`
## with `overrides` (empty: the shipped data, timer off).
func _boot(variant: String, overrides: Dictionary) -> Node2D:
	_remove_files()
	SettingsStore.shared().set_variant(variant)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	tree().root.add_child(game)
	game.playtest_log = PlaytestLog.new(LOG_PATH)
	game.score.path = BEST_PATH
	game.score.load_best()
	_real_economy = game.power_ups.economy
	# The live queue's random special roll is off for this game and its
	# restarts (this game's own balance copy, not the data file). A waiting
	# special has no drop timer, so a random one past the forced pieces never
	# auto-dropped, and the tap guard test failed now and then.
	game.balance.values["specials_enabled"] = false
	game.prepare_game(overrides)
	game.begin_play()
	await step_physics(2)
	return game


func _shut_down(game: Node2D) -> void:
	await step_physics(2)
	tree().paused = false
	Input.action_release(HudScreen.ACTION_TILT_LEFT)
	Input.action_release(HudScreen.ACTION_TILT_RIGHT)
	game._set_lateral(0.0)
	tree().root.remove_child(game)
	game.power_ups.new_game()
	game.power_ups.economy = _real_economy
	game.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


func _shorten_timer(game: Node2D) -> void:
	game.balance.values["drop_timer_s"] = SHORT_TIMER_S
	game.balance.values["drop_timer_warn_s"] = SHORT_WARN_S


func _tap(game: Node2D, x: float) -> void:
	game.pointer_pressed(Vector2(x, game.layout.drop_y))
	game.pointer_released()


func _x_units(game: Node2D, piece: Piece) -> float:
	return game.layout.x_to_units(piece.position.x)


## Drops the three opening pieces and waits for the fourth waiting piece,
## forced to `fourth` with `next` as the preview.
func _past_opening(game: Node2D, fourth: int, next: int) -> void:
	for _drop: int in 3:
		await _wait_until(func() -> bool: return game._held != null)
		_tap(game, game.layout.centre_x)
		await step_physics(1)
	game.queue._queue[0] = fourth
	game.queue._queue[1] = next
	await _wait_until(func() -> bool: return game._held != null)


## Removes every piece in the pool, so a long test never builds a pile.
func _clear_pool(game: Node2D) -> void:
	for piece: Piece in game._pool_pieces():
		game._remove_piece(piece)


## An economy on the test file holding `count` of every power-up.
func _economy(count: int) -> Economy:
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, PROGRESS_PATH)
	store.starter_granted = true
	for kind: String in [PowerUps.POP, PowerUps.SHRINK, PowerUps.WAVE]:
		store.power_ups[kind] = count
	store.save()
	return Economy.new(store, balance)


# --- Item 51: the shipped data has no timer ----------------------------------

func test_shipped_data_has_no_timer_in_any_variant_on_a_plankton_and_a_puffer() -> bool:
	# Item 51. The design waits 60 s; here the timer length is cut to 0.5 s and
	# each piece waits 2.0 s, four timer lengths: if the flag were ignored, the
	# piece would have been auto-dropped. The flag itself stays as shipped.
	assert_eq(Balance.load_default().get_bool("drop_timer_enabled"), false, "the shipped data has the timer off")
	for variant: String in VARIANTS:
		var game: Node2D = await _boot(variant, {})
		game.balance.values["drop_timer_s"] = 0.5
		game.balance.values["drop_timer_warn_s"] = 0.2
		await _past_opening(game, 1, 5)
		for size: int in [1, 5]:
			var piece: Piece = game._held
			assert_eq(piece.size, size, "%s: a size %d waits" % [variant, size])
			game.sound.reset_counts()
			var drops_before: int = game.drops
			var shaken: bool = false
			var ring_seen: bool = false
			for _tick: int in _ticks(2.0):
				await step_physics(1)
				shaken = shaken or not is_zero_approx(piece.visual.shake_offset())
				ring_seen = ring_seen or game._timer_ring.is_shown() or game._timer_ring.is_flashing()
			assert_eq(game._held, piece, "%s size %d: still waiting after 2.0 s" % [variant, size])
			assert_true(not game.drop_timer.is_running(), "%s size %d: no timer" % [variant, size])
			assert_true(not ring_seen, "%s size %d: no ring drawn" % [variant, size])
			assert_true(not shaken, "%s size %d: no warning shake" % [variant, size])
			assert_eq(game.sound.count(SoundStub.CUE_TIMER_TICK), 0, "%s size %d: no timer_tick" % [variant, size])
			assert_eq(game.drops, drops_before, "%s size %d: nothing dropped by itself" % [variant, size])
			assert_eq(game.auto_drops, 0, "%s size %d: no auto-drop" % [variant, size])
			_tap(game, game.layout.centre_x)
			assert_eq(game.drops, drops_before + 1, "%s size %d: a tap drops it" % [variant, size])
			_clear_pool(game)
			await _wait_until(func() -> bool: return game._held != null)
		game.restart()
		var lines: PackedStringArray = game.playtest_log.read_lines()
		assert_eq(lines.size(), 2, "%s: one logged game" % variant)
		if lines.size() == 2:
			var fields: PackedStringArray = lines[1].split(",")
			assert_eq(fields[PlaytestLog.COLUMNS.find("auto_drops")], "0", "%s: auto_drops is 0 in the log" % variant)
		for column: String in PlaytestLog.COLUMNS:
			assert_true(column == "auto_drops" or not (column.contains("timer") or column.contains("swap") or column.contains("auto")), "%s: no other timer value in the log (%s)" % [variant, column])
		await _shut_down(game)
	return true


func test_a_level_override_turns_the_timer_on_for_that_game_only() -> bool:
	# Item 51 and section 4.1: the override is the one hook M3 uses
	# (`prepare_game({"drop_timer_enabled": true, "drop_timer_s": ...})`);
	# Restart keeps it, and the next normal game has no timer again.
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE, {"drop_timer_enabled": true, "drop_timer_s": 4.0})
	await _past_opening(game, 2, 2)
	assert_true(game.drop_timer.is_running(), "the level's timer runs on the fourth piece")
	assert_eq(game.drop_timer.total, 4.0, "with the level's drop_timer_s")
	game.restart()
	await _past_opening(game, 2, 2)
	assert_true(game.drop_timer.is_running(), "Restart keeps the level's timer")
	assert_eq(game.drop_timer.total, 4.0, "and its length")
	# The next normal game: the flow owner calls prepare_game() with no override.
	game.prepare_game()
	game.begin_play()
	await _past_opening(game, 2, 2)
	assert_true(not game.drop_timer.is_running(), "the next normal game has no timer")
	assert_true(not game._timer_ring.is_shown(), "and no ring")
	await _shut_down(game)
	return true


# --- Items 29 and 50: the order in one frame ---------------------------------

func test_a_tap_in_the_frame_of_expiry_wins_over_the_auto_drop() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE, TIMER_ON)
	_shorten_timer(game)
	await _past_opening(game, 1, 1)
	var piece: Piece = game._held
	var tick: float = 1.0 / float(physics_hz())
	await _wait_until(func() -> bool: return game.drop_timer.remaining <= tick * 1.01)
	assert_true(game.drop_timer.remaining > 0.0, "the timer reaches zero in the next tick")
	_tap(game, game.layout.units_to_x(20.0))
	await step_physics(2)
	assert_true(not piece.is_held, "the tap dropped the piece")
	assert_true(absf(_x_units(game, piece) - 20.0) < 0.5, "at the tap's x, not the centre (%.2f)" % _x_units(game, piece))
	assert_eq(game.drops, 4, "exactly one drop")
	assert_eq(game.auto_drops, 0, "no auto-drop")
	await _shut_down(game)
	return true


func test_a_loss_in_the_frame_of_expiry_ends_the_game_with_no_auto_drop() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE, TIMER_ON)
	_shorten_timer(game)
	await _past_opening(game, 1, 1)
	var drops_before: int = game.drops
	# A settled piece over the line; its loss timer and the drop timer both
	# run out in the same tick.
	var over: Piece = game._create_pool_piece(3, Vector2(game.layout.units_to_x(20.0), game.layout.height_to_y(game.line_height + 5.0)), Vector2.ZERO)
	over.freeze = true
	await _wait_until(func() -> bool: return game.loss.timer > 0.0)
	var tick: float = 1.0 / float(physics_hz())
	game.loss.timer = game.balance.get_float("loss_grace_seconds") - tick * 0.5
	game.drop_timer.remaining = tick * 0.5
	await step_physics(1)
	assert_eq(game.state, game.State.SINKING, "the loss ended the game")
	assert_eq(game.auto_drops, 0, "no auto-drop after the loss in that frame")
	assert_eq(game.drops, drops_before, "drops does not include it")
	# The game is logged when the sink ends. The sink runs on a process-time
	# timer, not on physics ticks, so wait for its end (GAME_OVER), bounded,
	# instead of a fixed tick count that a loaded machine could outrun (SOU-168).
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)
	assert_eq(game.state, game.State.GAME_OVER, "the sink ended")
	var lines: PackedStringArray = game.playtest_log.read_lines()
	if lines.size() == 2:
		var fields: PackedStringArray = lines[1].split(",")
		assert_eq(fields[PlaytestLog.COLUMNS.find("auto_drops")], "0", "the logged game has no auto-drop")
		assert_eq(fields[PlaytestLog.COLUMNS.find("drops")], str(drops_before), "nor the drop")
	else:
		assert_eq(lines.size(), 2, "the lost game is logged")
	await _shut_down(game)
	return true


# --- Item 30: feedback --------------------------------------------------------

func test_the_auto_drop_plays_drop_flashes_the_ring_and_nothing_else() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE, TIMER_ON)
	# The file's 1.5 s warning (three ticks) on a 2.0 s timer.
	game.balance.values["drop_timer_s"] = 2.0
	await _past_opening(game, 2, 1)
	var piece: Piece = game._held
	# An empty pool: no merge can score while the timer runs.
	_clear_pool(game)
	var score_before: int = game.score.score
	game.sound.reset_counts()
	var last_cue: String = ""
	var last_pitch: float = 0.0
	for _tick: int in _ticks(2.0) + 10:
		await step_physics(1)
		if game.auto_drops > 0:
			last_cue = game.sound.last_cue
			last_pitch = game.sound.last_pitch
			break
	assert_eq(game.auto_drops, 1, "the piece was auto-dropped")
	assert_eq(game.sound.count(SoundStub.CUE_TIMER_TICK), 3, "three timer_tick cues before it, once each")
	assert_eq(game.sound.count(SoundStub.CUE_DROP), 1, "the drop cue once")
	assert_eq(last_cue, SoundStub.CUE_DROP, "the auto-drop's cue is drop")
	assert_eq(last_pitch, 1.0, "at the same pitch as a tap drop")
	assert_eq(game.sound.count(SoundStub.CUE_DROP_SWAP), 0, "no drop_swap")
	assert_eq(game.score.score, score_before, "no score")
	assert_eq(piece.visual.shake_offset(), 0.0, "the shake stopped")
	assert_true(game._timer_ring.is_flashing(), "the ring flashes white")
	assert_true(game._timer_ring.global_position.is_equal_approx(Vector2(game.layout.centre_x, game.layout.drop_y)), "where the piece waited")
	await step_physics(_ticks(0.15))
	assert_true(not game._timer_ring.is_flashing(), "the flash lasts 0.1 s")
	assert_true(not game._timer_ring.is_shown(), "then there is no ring")
	await _shut_down(game)
	return true


# --- Items 32 and 34: the tap guard -------------------------------------------

## Waits for the waiting piece's auto-drop with an empty pool.
func _auto_drop_next(game: Node2D) -> void:
	await _wait_until(func() -> bool: return game._held != null)
	_clear_pool(game)
	var before: int = game.auto_drops
	await _wait_until(func() -> bool: return game.auto_drops != before)


func test_a_touch_just_after_an_auto_drop_is_ignored_and_later_ones_are_kept() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE, TIMER_ON)
	_shorten_timer(game)
	await _past_opening(game, 1, 1)
	# 0.1 s after an auto-drop: nothing drops and nothing is kept.
	await _auto_drop_next(game)
	var drops: int = game.drops
	await step_physics(_ticks(0.1))
	_tap(game, game.layout.units_to_x(20.0))
	assert_true(not game._drop_queued, "0.1 s after an auto-drop the touch is not kept")
	assert_eq(game.drops, drops, "and drops nothing")
	await _wait_until(func() -> bool: return game._held != null)
	assert_true(is_equal_approx(game._held.position.x, game.layout.centre_x), "the next piece waits at the top centre")
	assert_true(game._held.is_held and game.drop_timer.is_running(), "and its timer starts")
	# 0.4 s after an auto-drop (inside the cooldown, after the guard): kept.
	await _auto_drop_next(game)
	drops = game.drops
	await step_physics(_ticks(0.4))
	assert_eq(game._held, null, "still in the cooldown")
	_tap(game, game.layout.units_to_x(20.0))
	assert_true(game._drop_queued, "0.4 s after an auto-drop the touch is kept")
	await _wait_until(func() -> bool: return game.drops > drops)
	assert_eq(game.drops, drops + 1, "the kept tap dropped the next piece")
	assert_eq(game._held, null, "in the frame it appeared")
	# 0.1 s after a tap drop: kept as usual (the guard follows auto-drops only).
	await _wait_until(func() -> bool: return game._held != null)
	_tap(game, game.layout.units_to_x(80.0))
	await step_physics(_ticks(0.1))
	_tap(game, game.layout.units_to_x(20.0))
	assert_true(game._drop_queued, "0.1 s after a tap drop the touch is kept")
	# auto_drop_tap_guard_s = 0: a touch right after an auto-drop is kept (item 32).
	game.balance.values["auto_drop_tap_guard_s"] = 0.0
	game._drop_queued = false
	await _auto_drop_next(game)
	await step_physics(1)
	_tap(game, game.layout.units_to_x(20.0))
	assert_true(game._drop_queued, "with the guard at 0 the touch is kept")
	await _shut_down(game)
	return true


# --- Item 48: power-ups and the sweep ----------------------------------------

func test_an_armed_slot_and_a_sweep_do_not_stop_the_timer_or_the_auto_drop() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE, TIMER_ON)
	game.power_ups.economy = _economy(2)
	game.power_ups.refresh_counts()
	_shorten_timer(game)
	await _past_opening(game, 1, 1)
	# A target for Pop, so the slot arms and stays armed.
	var crab: Piece = game._create_pool_piece(3, Vector2(game.layout.units_to_x(20.0), game.layout.floor_y - game.layout.px(7.4)), Vector2.ZERO)
	await step_physics(2)
	game.power_ups.tap_slot(PowerUps.POP)
	assert_true(game.power_ups.is_armed(), "Pop is armed")
	var remaining: float = game.drop_timer.remaining
	var armed_before: float = game.power_ups.armed_time
	var played_before: float = game.play_time
	await _wait_until(func() -> bool: return game.auto_drops > 0)
	assert_eq(game.auto_drops, 1, "the timer ran out while armed: auto-dropped")
	assert_true(absf((game.play_time - played_before) - remaining) < 0.05, "the armed state did not stop the timer")
	assert_true(game.power_ups.is_armed(), "the slot is still armed")
	assert_true(absf((game.power_ups.armed_time - armed_before) - (game.play_time - played_before)) < 0.05, "its timeout ran on, unchanged")
	game.power_ups.cancel(PowerUps.CancelReason.WATER)
	if is_instance_valid(crab):
		game._remove_piece(crab)
	# A sweep in progress does not stop or reset the timer; an auto-drop in it is a normal drop.
	await _wait_until(func() -> bool: return game._held != null)
	game._create_pool_piece(1, Vector2(game.layout.units_to_x(80.0), game.layout.floor_y - game.layout.px(4.5)), Vector2.ZERO)
	await step_physics(2)
	var left: float = game.drop_timer.remaining
	game.start_wave_now()
	assert_true(game.is_sweeping(), "a sweep runs")
	await step_physics(6)
	assert_true(game.drop_timer.remaining < left - 0.05, "the timer runs during the sweep")
	game.drop_timer.remaining = 0.05
	var drops: int = game.drops
	await _wait_until(func() -> bool: return game.auto_drops > 1)
	assert_true(game.is_sweeping(), "still in the sweep")
	assert_eq(game.auto_drops, 2, "auto-dropped during the sweep")
	assert_eq(game.drops, drops + 1, "as a normal drop")
	await _shut_down(game)
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
