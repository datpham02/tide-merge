extends TestCase
## M1 acceptance check (QA, SOU-113): the core rules of m1-design.md section
## 13, items 2 to 10, 13 and the playtest log (11, 31, 41), run on the live
## game scene under real physics. The numbers asserted here are typed in from
## the design document, not read from the data file, so a drifting data file
## or a code path that ignores it is caught. The report is
## docs/qa/m1-acceptance.md; each test names the items it covers. Every wait
## is a bounded number of physics ticks; the playtest log and the best score
## go to test files, never to the player's.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const MAX_FRAMES: int = 400
## The headless loop runs in real time and run_tests.gd has a 300 s watchdog for
## the whole suite, so every wait in this file is kept as short as the check
## allows: the drop timer's long idles use a shortened `drop_timer_s` (the timer
## reads it on every start), and the one check at the file's 5.0 s runs once.
const SHORT_TIMER_S: float = 1.0
const SHORT_WARN_S: float = 0.4

## Section 3 of the design: size, radius (units), score on creation, drop weight.
const DESIGN_CHAIN: Array[Array] = [
	[1, 4.5, 0, 30.0], [2, 5.8, 1, 28.0], [3, 7.4, 3, 20.0], [4, 9.3, 6, 14.0],
	[5, 11.5, 10, 8.0], [6, 13.8, 15, 0.0], [7, 16.2, 21, 0.0], [8, 18.8, 28, 0.0],
	[9, 21.5, 36, 0.0], [10, 24.3, 45, 0.0], [11, 27.5, 55, 0.0],
]

## Per-process test files (SOU-145): every checkout shares one `user://`
## folder, so with fixed names another checkout's suite running this file at
## the same time could append its own game line to this run's log.
var _log_path: String = "user://test_acceptance_core_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_acceptance_core_best_%d.cfg" % OS.get_process_id()


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for path: String in [_log_path, _best_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _ticks(seconds: float) -> int:
	return int(ceil(seconds * Engine.physics_ticks_per_second))


func _wait_until(condition: Callable) -> int:
	var frames: int = 0
	while frames < MAX_FRAMES and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


## The standalone game scene in a given twist variant, with the log and the
## best score redirected to test files. With `timer_on` the game is started
## through the mode override of section 4.1 (`drop_timer_enabled` true, the
## QA setting); otherwise it runs on the shipped data (timer off).
func _boot(variant: String, timer_on: bool = false) -> Node2D:
	_remove_files()
	SettingsStore.shared().set_variant(variant)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	tree().root.add_child(game)
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	game.prepare_game({"drop_timer_enabled": true} if timer_on else {})
	game.begin_play()
	await step_physics(2)
	return game


func _shut_down(game: Node2D) -> void:
	await step_physics(2)
	Input.action_release("tilt_left")
	Input.action_release("tilt_right")
	Input.set_accelerometer(Vector3.ZERO)
	tree().root.remove_child(game)
	game.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


func _tap(game: Node2D, x: float) -> void:
	game.pointer_pressed(Vector2(x, game.layout.drop_y))
	game.pointer_released()


## A piece in the pool that stays where it is put (a frozen body is "settled"
## for the loss rule: speed 0). `height` is the centre height above the floor in units.
func _pinned_piece(game: Node2D, size: int, x: float, height: float) -> Piece:
	var piece: Piece = game._create_pool_piece(size, Vector2(x, game.layout.height_to_y(height)), Vector2.ZERO)
	piece.freeze = true
	return piece


# --- Items 2, 13: the numbers of the design are the numbers of the file ------

func test_design_chain_and_tunables_match_the_data_file() -> bool:
	var balance: Balance = Balance.load_default()
	assert_eq(balance.max_size(), 11, "eleven creatures")
	for row: Array in DESIGN_CHAIN:
		var size: int = row[0]
		assert_true(is_equal_approx(balance.radius_units(size), row[1]), "size %d radius is %s" % [size, row[1]])
		assert_eq(balance.score_for(size), row[2], "size %d scores %d on creation" % [size, row[2]])
		assert_true(is_equal_approx(balance.drop_weight(size), row[3]), "size %d drop weight is %s" % [size, row[3]])
		assert_eq(balance.can_drop(size), size <= 5, "only sizes 1 to 5 can drop (size %d)" % size)
	var expected: Dictionary = {
		"limit_line_height": 115.0, "drop_height": 160.0, "pool_wall_height": 150.0,
		"loss_grace_seconds": 2.0, "loss_warning_seconds": 0.5, "settle_speed": 10.0,
		"drop_exempt_time": 1.0, "tide_period_s": 45.0, "tide_high": 130.0, "tide_low": 100.0,
		"tilt_deadzone_deg": 4.0, "tilt_full_deg": 20.0, "tilt_max_lateral_g": 0.35,
		"drop_cooldown_max": 0.6, "drop_wall_margin": 1.0, "drop_timer_s": 5.0,
		"drop_timer_warn_s": 1.5, "whale_clear_duration": 1.2, "whale_clear_bonus": 500.0,
		"whale_clear_per_piece": 10.0, "game_over_sink_time": 0.4,
		"auto_drop_tap_guard_s": 0.3, "auto_drop_resume_min_s": 1.0,
	}
	for key: String in expected:
		assert_true(is_equal_approx(balance.get_float(key), expected[key] as float), "%s is %s in the file" % [key, expected[key]])
	assert_eq(balance.get_bool("drop_timer_enabled"), false, "the drop timer is off in the shipped data (revision 6, item 51)")
	assert_eq(balance.get_bool("guide_line_enabled"), false, "no guide line")
	assert_eq(balance.get_bool("drop_buffer_release"), true, "a tap in the cooldown is kept")
	assert_eq(balance.get_int_array("opening_sequence"), PackedInt32Array([1, 1, 2]), "opening sequence 1, 1, 2")
	assert_eq(balance.get_string("tide_curve"), "sine", "tide curve is a sine")
	assert_eq(balance.get_string("tide_start_phase"), "high", "the tide starts high")
	return true


func test_a_changed_value_in_the_file_changes_the_live_game() -> bool:
	# Item 13 on the live scene: two values, two behaviours, no code change.
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE)
	assert_true(is_equal_approx(game.line_height, 115.0), "the line starts at 115 units")
	game.balance.values["limit_line_height"] = 90.0
	game.balance.values["drop_cooldown_max"] = 0.2
	game.restart()
	await step_physics(2)
	assert_true(is_equal_approx(game.line_height, 90.0), "limit_line_height 90 moves the live line to 90")
	_tap(game, game.layout.centre_x)
	assert_eq(game._held, null, "dropped")
	await step_physics(_ticks(0.2) + 4)
	assert_not_null(game._held, "drop_cooldown_max 0.2: the next piece is up after 0.2 s")
	await _shut_down(game)
	game = await _boot(SettingsStore.VARIANT_NONE)
	_tap(game, game.layout.centre_x)
	await step_physics(_ticks(0.2) + 4)
	assert_eq(game._held, null, "with the default 0.6 s cooldown the next piece is not up after 0.3 s")
	await _shut_down(game)
	return true


# --- Items 3 and 4: sizes, shares, the opening -------------------------------

func test_drop_sizes_shares_and_the_opening_sequence() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE)
	# m2-design header: item 3 holds for the normal pieces, so it is measured with
	# specials off (the Restarts below read this before the live item 3 part).
	game.balance.values["specials_enabled"] = false
	# Item 4, live: the first three pieces of a game, in a fresh game and after Restart.
	for game_number: int in 2:
		var seen: Array[int] = []
		for _piece: int in 3:
			await _wait_until(func() -> bool: return game._held != null)
			seen.append(game._held.size)
			_tap(game, game.layout.centre_x + game.layout.px(float(_piece) * 30.0 - 30.0))
			await step_physics(1)
		assert_eq(seen, [1, 1, 2] as Array[int], "game %d opens with plankton, plankton, shrimp" % (game_number + 1))
		game.restart()
		await step_physics(2)
	# Item 3, live: the waiting piece and the Next preview are always sizes 1 to 5.
	var previews: Array[int] = []
	var on_next: Callable = func(size: int) -> void: previews.append(size)
	GameEvents.next_changed.connect(on_next)
	var held_sizes: Array[int] = []
	for drop_number: int in 8:
		await _wait_until(func() -> bool: return game._held != null)
		if game._held == null:
			break
		held_sizes.append(game._held.size)
		_tap(game, game.layout.left_x + game.layout.px(8.0 + float(drop_number % 5) * 20.0))
		await step_physics(1)
	GameEvents.next_changed.disconnect(on_next)
	assert_true(held_sizes.size() >= 6, "six or more pieces were dropped live (%d)" % held_sizes.size())
	for size: int in held_sizes + previews:
		assert_true(size >= 1 and size <= 5, "a waiting or preview piece of size %d is outside 1 to 5" % size)
	await _shut_down(game)
	# Item 3, statistics: 5000 queue draws after the opening, each share within 5 points.
	var queue: PieceQueue = PieceQueue.new(Balance.load_default())
	var counts: Dictionary = {}
	var draws: int = 5000
	for _draw: int in draws:
		var size: int = queue.take()
		counts[size] = int(counts.get(size, 0)) + 1
	var weights: Dictionary = {1: 30.0, 2: 28.0, 3: 20.0, 4: 14.0, 5: 8.0}
	for size: int in weights:
		var share: float = float(counts.get(size, 0)) / float(draws) * 100.0
		assert_true(absf(share - weights[size] as float) <= 5.0, "size %d appears %.1f%% of the time, weight %s" % [size, share, weights[size]])
	assert_eq(counts.size(), 5, "no size outside 1 to 5 was ever drawn")
	return true


# --- Item 5: the blue whale -------------------------------------------------

func test_creating_a_blue_whale_clears_the_pool_and_scores_500_plus_10_per_piece() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE)
	var layout: PoolLayout = game.layout
	var whale_radius: float = 24.3
	# Two whales that overlap a little merge into a blue whale; three plankton
	# wait in the pool as the pieces to clear (the blue whale makes the fourth).
	game._create_pool_piece(10, Vector2(layout.centre_x - layout.px(23.5), layout.floor_y - layout.px(whale_radius)), Vector2.ZERO)
	game._create_pool_piece(10, Vector2(layout.centre_x + layout.px(23.5), layout.floor_y - layout.px(whale_radius)), Vector2.ZERO)
	for index: int in 3:
		game._create_pool_piece(1, Vector2(layout.left_x + layout.px(20.0 + float(index) * 30.0), layout.drop_y), Vector2.ZERO)
	await _wait_until(func() -> bool: return game.state == game.State.CELEBRATING)
	assert_eq(game.state, game.State.CELEBRATING, "the blue whale starts the celebration")
	assert_eq(game.whale_clears, 1, "one clear counted")
	assert_eq(game.score.score, 55 + 500 + 10 * 4, "55 for the blue whale, 500 bonus, 10 for each of the 4 pieces in the pool")
	_tap(game, layout.centre_x)
	assert_eq(game.drops, 0, "input is locked during the celebration")
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING)
	assert_eq(game.state, game.State.PLAYING, "play resumes after the 1.2 s celebration")
	assert_eq(game._pool_pieces().size(), 0, "every piece, the blue whale included, is gone from the pool")
	await _shut_down(game)
	return true


# --- Item 6: the loss rule ---------------------------------------------------

func test_settled_piece_over_the_line_ends_the_game_after_2_seconds_and_warns_from_half_a_second() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE)
	var warnings: Array[bool] = []
	var on_warning: Callable = func(active: bool) -> void: warnings.append(active)
	GameEvents.warning_changed.connect(on_warning)
	_pinned_piece(game, 1, game.layout.centre_x, 120.0)
	await step_physics(_ticks(0.4))
	assert_true(not game.loss.warning_active, "no warning at 0.4 s")
	await step_physics(_ticks(0.2))
	assert_true(game.loss.warning_active, "the line flashes from 0.5 s on the timer (checked at 0.6 s)")
	assert_true(warnings.has(true), "warning_changed(true) was emitted")
	await step_physics(_ticks(1.2))
	assert_eq(game.state, game.State.PLAYING, "still playing at 1.8 s")
	await step_physics(_ticks(0.4))
	assert_true(game.state == game.State.SINKING or game.state == game.State.GAME_OVER, "the game ends once the timer passes 2.0 s")
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)
	assert_eq(game.state, game.State.GAME_OVER, "the sink (0.4 s) ends in Game Over")
	assert_eq(game.playtest_log.read_lines().size(), 2, "the lost game is logged once")
	GameEvents.warning_changed.disconnect(on_warning)
	await _shut_down(game)
	return true


func test_a_piece_passing_the_line_while_falling_does_not_end_the_game() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE)
	# The opening sequence is plankton, plankton, shrimp: drop three and wait for a bigger fall.
	_tap(game, game.layout.centre_x)
	var highest_timer: float = 0.0
	var landed: bool = false
	for _tick: int in MAX_FRAMES:
		await step_physics(1)
		highest_timer = maxf(highest_timer, game.loss.timer)
		var pieces: Array[Piece] = game._pool_pieces()
		if pieces.size() > 0 and pieces[0].has_landed:
			landed = true
			break
	assert_true(landed, "the dropped piece reached the floor")
	assert_eq(highest_timer, 0.0, "the loss timer never ran while the piece fell through the line height")
	assert_eq(game.state, game.State.PLAYING, "still playing")
	await _shut_down(game)
	return true


# --- Item 7: Tilt ------------------------------------------------------------

func _rest_piece_x_after(game: Node2D, ticks: int) -> float:
	var piece: Piece = game._create_pool_piece(2, Vector2(game.layout.centre_x, game.layout.floor_y - game.layout.px(5.8)), Vector2.ZERO)
	await step_physics(10)
	var start: float = piece.position.x
	await step_physics(ticks)
	var moved: float = piece.position.x - start
	game._pieces.remove_child(piece)
	piece.free()
	return moved


func test_tilt_buttons_slide_pieces_and_motion_obeys_the_deadzone_and_full_angle() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_TILT)
	assert_true(game._tilt_enabled, "the Tilt variant enables tilt")
	# Buttons mode: holding the right button applies the full lateral force without tilting the phone.
	game._tilt_control = SettingsStore.TILT_BUTTONS
	Input.action_press("tilt_right")
	var moved: float = await _rest_piece_x_after(game, _ticks(1.0))
	assert_true(moved > game.layout.px(3.0), "a held right button slides a resting piece to the right (moved %.1f px)" % moved)
	var gravity: Vector2 = PhysicsServer2D.area_get_param(game.get_world_2d().space, PhysicsServer2D.AREA_PARAM_GRAVITY_VECTOR)
	var expected_x: float = Vector2(0.35, 1.0).normalized().x
	assert_true(absf(gravity.x - expected_x) < 0.01, "the lateral component is 0.35 g (gravity vector x %.3f, expected %.3f)" % [gravity.x, expected_x])
	Input.action_release("tilt_right")
	await _shut_down(game)
	# Motion mode: 3 degrees is inside the 4 degree deadzone, 25 degrees is past the 20 degree full angle.
	game = await _boot(SettingsStore.VARIANT_TILT)
	game._tilt_control = SettingsStore.TILT_MOTION
	game.tilt.calibrate(0.0)
	var small: float = deg_to_rad(3.0)
	Input.set_accelerometer(Vector3(sin(small), cos(small), 0.0) * 9.8)
	await step_physics(_ticks(0.5))
	var still: float = await _rest_piece_x_after(game, _ticks(1.0))
	assert_true(absf(still) < 0.5, "under 4 degrees nothing moves (moved %.2f px)" % still)
	var big: float = deg_to_rad(25.0)
	Input.set_accelerometer(Vector3(sin(big), cos(big), 0.0) * 9.8)
	await step_physics(_ticks(1.0))
	assert_true(absf(game.tilt.value - 1.0) < 0.01, "25 degrees gives the full force once the 0.15 s smoothing has settled (value %.3f)" % game.tilt.value)
	var slid: float = await _rest_piece_x_after(game, _ticks(1.0))
	assert_true(slid > game.layout.px(3.0), "a 25 degree tilt slides the pieces (moved %.1f px)" % slid)
	await _shut_down(game)
	return true


# --- Items 8 and 9: Tide and None -------------------------------------------

func test_variant_none_has_a_static_line_at_115_and_no_tilt_effect() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE)
	assert_true(not game._tide_enabled and not game._tilt_enabled, "neither twist is on")
	assert_true(not game._limit_line._show_indicator, "no tide indicator in variant None")
	Input.action_press("tilt_right")
	var moved: float = await _rest_piece_x_after(game, _ticks(1.0))
	Input.action_release("tilt_right")
	assert_true(absf(moved) < 0.5, "a held tilt button does nothing in variant None (moved %.2f px)" % moved)
	for _second: int in 3:
		await step_physics(_ticks(1.0))
		assert_true(is_equal_approx(game.line_height, 115.0), "the line stays at 115 units")
	assert_eq(game.tide_time, 0.0, "the tide does not run")
	await _shut_down(game)
	return true


func test_tide_line_follows_the_45_second_sine_from_high_tide_and_the_loss_rule_follows_it() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_TIDE)
	assert_true(game._tide_enabled, "the Tide variant enables the tide")
	assert_true(game._limit_line._show_indicator, "the tide indicator is switched on for the line")
	assert_true(is_equal_approx(game.line_height, 130.0), "a game starts at high tide (130)")
	# A piece pinned at 126 units: safe at the start (the line is at 130), over the line once the
	# line drops below 126 (sine: 115 + 15 cos(2 pi t / 45) = 126 at 5.36 s), so the game must end
	# 2 s later, at about 7.36 s. Every tick the live line is compared with that sine, which is
	# the 45 s period of the design (the full period and its 100 and 130 extremes are in test_tide.gd).
	_pinned_piece(game, 1, game.layout.centre_x, 126.0)
	var worst_error: float = 0.0
	var lost_at: float = -1.0
	for _tick: int in _ticks(10.0):
		await step_physics(1)
		var expected: float = 115.0 + 15.0 * cos(TAU * game.tide_time / 45.0)
		worst_error = maxf(worst_error, absf(game.line_height - expected))
		if game.state != game.State.PLAYING:
			lost_at = game.tide_time
			break
	assert_true(worst_error < 0.05, "the live line follows 115 + 15 cos(2 pi t / 45) (worst error %.3f units)" % worst_error)
	assert_true(lost_at > 7.2 and lost_at < 7.6, "the game ended at tide time %.2f s, expected about 7.36 s (5.36 s crossing + 2 s grace)" % lost_at)
	assert_true(game.line_height < 126.0, "the line is below the piece when the game ends: the rule follows the moving line")
	await _shut_down(game)
	return true


# --- Item 10: Pause ---------------------------------------------------------

func test_pause_freezes_physics_loss_timer_and_tide_and_resume_changes_nothing() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_TIDE)
	_pinned_piece(game, 1, game.layout.centre_x, 140.0)
	var faller: Piece = game._create_pool_piece(3, Vector2(game.layout.centre_x + game.layout.px(30.0), game.layout.drop_y), Vector2.ZERO)
	await step_physics(_ticks(0.8))
	assert_true(game.loss.timer > 0.0, "the loss timer is running before Pause")
	var timer_at_pause: float = game.loss.timer
	var tide_at_pause: float = game.tide_time
	var line_at_pause: float = game.line_height
	var play_time: float = game.play_time
	var y_at_pause: float = faller.position.y
	game._set_paused(true)
	assert_true(tree().paused, "the tree is paused")
	await step_physics(_ticks(3.0))
	assert_eq(game.loss.timer, timer_at_pause, "the loss timer is frozen")
	assert_eq(game.tide_time, tide_at_pause, "the tide is frozen")
	assert_eq(game.line_height, line_at_pause, "the line height is frozen")
	assert_eq(game.play_time, play_time, "the playtest clock is frozen")
	assert_eq(faller.position.y, y_at_pause, "physics is frozen: the falling piece did not move")
	assert_eq(game.state, game.State.PLAYING, "no game over while paused")
	game._set_paused(false)
	assert_eq(game.loss.timer, timer_at_pause, "Resume changes no state")
	assert_eq(game.tide_time, tide_at_pause, "Resume changes no tide")
	await step_physics(_ticks(0.3))
	assert_true(game.loss.timer > timer_at_pause, "the loss timer continues from where it was")
	assert_true(game.tide_time > tide_at_pause, "the tide continues from where it was")
	assert_true(faller.position.y > y_at_pause, "the piece falls on")
	await _shut_down(game)
	return true


# --- Item 11, 31 and 41: the playtest log ------------------------------------

func test_a_lost_game_appends_one_correct_line_to_the_playtest_log() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_TIDE)
	assert_eq(game.playtest_log.read_lines().size(), 0, "no line before a game ends")
	# Drops 1 and 2 merge into a shrimp (score 1); then the loss ends the game.
	_tap(game, game.layout.centre_x)
	await _wait_until(func() -> bool: return game._held != null)
	_tap(game, game.layout.centre_x + game.layout.px(2.0))
	await _wait_until(func() -> bool: return game.merges == 1)
	assert_eq(game.merges, 1, "the two plankton merged")
	var play_time: float = game.play_time
	game._start_game_over()
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)
	var lines: PackedStringArray = game.playtest_log.read_lines()
	assert_eq(lines.size(), 2, "a header and exactly one game line")
	if lines.size() == 2:
		var fields: PackedStringArray = lines[1].split(",")
		var header: PackedStringArray = lines[0].split(",")
		assert_eq(header[0], "date_time", "first column is the date and time")
		assert_eq(fields[1], "tide", "variant")
		assert_eq(fields[2], "off", "tilt control reads off when the variant has no tilt (Tide)")
		assert_true(absf(fields[3].to_float() - play_time) < 1.0, "duration %s is the play time %.1f" % [fields[3], play_time])
		assert_eq(fields[4], "1", "score")
		assert_eq(fields[5], "shrimp", "largest creature reached")
		assert_eq(fields[6], "1", "merges")
		assert_eq(fields[7], "2", "drops")
		assert_true(fields[1] != "" and fields[0].length() >= 19, "the date and time is a full timestamp")
		assert_eq(fields[PlaytestLog.COLUMNS.find("ended")], "loss", "ended as a loss")
	await _shut_down(game)
	return true


# --- Items 21 to 28, 33: the drop timer on the real clock (flag on) ----------

## Drops the three opening pieces (each idles `idle_s` first when it is above
## 0), forces the fourth waiting piece to `fourth` with `next` as the preview,
## and waits for it.
func _to_fourth_piece(game: Node2D, fourth: int, next: int, idle_s: float) -> void:
	for index: int in 3:
		await _wait_until(func() -> bool: return game._held != null)
		var piece: Piece = game._held
		var size: int = piece.size
		if idle_s > 0.0:
			assert_true(not game.drop_timer.is_running(), "opening piece %d has no timer" % (index + 1))
			assert_true(not game._timer_ring.is_shown(), "opening piece %d shows no ring" % (index + 1))
			await step_physics(_ticks(idle_s))
			assert_eq(game._held, piece, "opening piece %d is still the same piece after %.1f s" % [index + 1, idle_s])
			assert_eq(piece.size, size, "opening piece %d did not change size" % (index + 1))
			assert_eq(game.auto_drops, 0, "no auto-drop in the opening")
		_tap(game, game.layout.centre_x + game.layout.px(float(index) * 30.0 - 30.0))
		await step_physics(1)
	# The file's own timer values for the fourth piece (the timer reads them when it starts).
	game.balance.values["drop_timer_s"] = 5.0
	game.balance.values["drop_timer_warn_s"] = 1.5
	game.queue._queue[0] = fourth
	game.queue._queue[1] = next
	await _wait_until(func() -> bool: return game._held != null)


func test_drop_timer_on_the_real_clock_ring_warning_and_auto_drop_at_the_centre() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE, true)
	# Item 26: the first three pieces are never auto-dropped, however long they
	# wait. Each waits 5.5 s with the file's 5.0 s timer (an auto-drop would have
	# come at 5.0 s); the design's 20 s wait is not run to keep the suite short.
	await _to_fourth_piece(game, 1, 3, 5.5)
	assert_eq(game.drops, 3, "three opening pieces were dropped")
	var held: Piece = game._held
	assert_not_null(held, "a fourth waiting piece")
	assert_eq(held.size, 1, "the fourth piece is the forced plankton")
	# Item 21: the ring appears on the fourth piece, full.
	assert_true(game.drop_timer.is_running(), "the timer runs on the fourth waiting piece")
	assert_true(game._timer_ring.is_shown(), "the ring is shown on the fourth piece")
	assert_true(game.drop_timer.fraction() > 0.97, "and it is full when the piece appears (%.3f)" % game.drop_timer.fraction())
	# Items 22, 23, 24, 30: one full timer, tick by tick.
	var next_before: int = game.queue.next()
	var drops_before: int = game.drops
	game.sound.reset_counts()
	var started: float = game.play_time
	var previous_fraction: float = 1.0
	var warning_at: float = -1.0
	var worst_error: float = 0.0
	var dropped_at: float = -1.0
	var x_at_release: float = 0.0
	for _tick: int in 400:
		await step_physics(1)
		var elapsed: float = game.play_time - started
		if game.auto_drops > 0:
			dropped_at = elapsed
			x_at_release = held.position.x
			break
		var fraction: float = game.drop_timer.fraction()
		worst_error = maxf(worst_error, absf(fraction - (5.0 - elapsed) / 5.0))
		assert_true(fraction <= previous_fraction + 0.0001, "the ring only empties")
		previous_fraction = fraction
		if warning_at < 0.0 and game.drop_timer.is_warning():
			warning_at = elapsed
	assert_true(worst_error < 0.02, "the ring's share equals the remaining time over 5.0 s on every tick (worst error %.4f)" % worst_error)
	assert_true(absf(warning_at - 3.5) < 0.05, "the warning starts at 1.5 s remaining, i.e. 3.5 s in (%.3f)" % warning_at)
	assert_true(absf(dropped_at - 5.0) < 0.05, "the auto-drop happens at 5.0 s (%.3f)" % dropped_at)
	assert_eq(game.sound.count(SoundStub.CUE_TIMER_TICK), 3, "three timer_tick cues (at 1.5, 1.0 and 0.5 s remaining)")
	assert_eq(game.sound.count(SoundStub.CUE_DROP), 1, "one drop cue, as for a tap")
	assert_eq(game.sound.count(SoundStub.CUE_DROP_SWAP), 0, "no drop_swap cue")
	assert_true(not held.is_held, "the waiting piece itself was dropped, not replaced")
	assert_eq(held.size, 1, "and not changed")
	assert_true(absf(game.layout.x_to_units(x_at_release) - 50.0) < 0.01, "released at the pool centre, 50 units (%.3f)" % game.layout.x_to_units(x_at_release))
	assert_eq(game.drops, drops_before + 1, "an auto-drop is a drop")
	assert_eq(game.auto_drops, 1, "auto_drops rose by one")
	assert_eq(game._held, null, "the cooldown runs: no waiting piece yet")
	assert_true(game._timer_ring.is_flashing(), "the ring flashes white")
	await step_physics(_ticks(0.15))
	assert_true(not game._timer_ring.is_flashing() and not game._timer_ring.is_shown(), "then the ring is hidden")
	await _wait_until(func() -> bool: return game._held != null)
	assert_eq(game._held.size, next_before, "the piece that was Next waits now")
	# Item 28: an idle player gets a piece dropped at the centre every 5.0 s plus the cooldown.
	var last_drop_time: float = game.play_time
	var auto_before: int = game.auto_drops
	for _tick: int in 400:
		await step_physics(1)
		if game.auto_drops != auto_before:
			break
	assert_eq(game.auto_drops, auto_before + 1, "the next idle piece was auto-dropped")
	assert_true(absf((game.play_time - last_drop_time) - 5.0) < 0.05, "5.0 s after it appeared (%.3f)" % (game.play_time - last_drop_time))
	await _shut_down(game)
	return true


func test_auto_drop_lands_at_the_centre_for_every_size_and_after_any_tap() -> bool:
	# Item 25 (shortened: 2 auto-drops per size instead of 50, with a 0.5 s
	# timer; the place is fixed, so more draws add no information): once after
	# a tap at the far right, once after an auto-drop. Item 33 (the puffer
	# auto-drops) and item 24 (largest creature, drop_exempt_time).
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE, true)
	await _to_fourth_piece(game, 1, 1, 0.0)
	game.balance.values["drop_timer_s"] = 0.5
	game.balance.values["drop_timer_warn_s"] = 0.2
	_tap(game, game.layout.units_to_x(5.0))
	for size: int in [1, 2, 3, 4, 5]:
		for after_tap: bool in [true, false]:
			if after_tap:
				await _wait_until(func() -> bool: return game._held != null)
				_tap(game, game.layout.units_to_x(95.0))
			# The cooldown runs: the next waiting piece is forced to `size`.
			game.queue._queue[0] = size
			await _wait_until(func() -> bool: return game._held != null)
			var piece: Piece = game._held
			assert_eq(piece.size, size, "the waiting piece is size %d" % size)
			var auto_before: int = game.auto_drops
			var frames: int = await _wait_until(func() -> bool: return game.auto_drops != auto_before)
			var label: String = "size %d after %s" % [size, "a tap at 95 units" if after_tap else "an auto-drop"]
			assert_eq(game.auto_drops, auto_before + 1, "%s: auto-dropped (%d ticks)" % [label, frames])
			assert_true(absf(game.layout.x_to_units(piece.position.x) - 50.0) < 0.01, "%s: released at the centre (%.4f)" % [label, game.layout.x_to_units(piece.position.x)])
			assert_true(piece.seconds_since_drop(game.play_time) < 0.1, "%s: drop_exempt_time starts at the auto-drop" % label)
			assert_true(game.score.largest_size >= size, "%s: the largest-creature statistic counts it" % label)
			# Clear the pool so the pile never reaches the line.
			for pool_piece: Piece in game._pool_pieces():
				game._remove_piece(pool_piece)
	await _shut_down(game)
	return true


func test_drop_timer_is_frozen_in_pause_background_celebration_and_game_over_with_the_resume_minimum() -> bool:
	# Item 27 and 49.
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE, true)
	await _to_fourth_piece(game, 1, 1, 0.0)
	for _tick: int in 400:
		await step_physics(1)
		if game.drop_timer.remaining <= 2.0:
			break
	var remaining: float = game.drop_timer.remaining
	assert_true(remaining <= 2.0 and remaining > 1.95, "2.0 s remain (%.3f)" % remaining)
	var held: Piece = game._held
	game._set_paused(true)
	await step_physics(_ticks(4.0))
	game._set_paused(false)
	assert_eq(game.drop_timer.remaining, remaining, "Pause for 4 s, twice the 2.0 s left (the design says 10 s): the same time remains")
	assert_eq(game.auto_drops, 0, "and no auto-drop happened")
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_true(tree().paused, "the app background pauses the game")
	await step_physics(_ticks(4.0))
	game._set_paused(false)
	assert_eq(game.drop_timer.remaining, remaining, "App background for 4 s: the same time remains")
	var layout: PoolLayout = game.layout
	game._create_pool_piece(10, Vector2(layout.centre_x - layout.px(23.5), layout.floor_y - layout.px(24.3)), Vector2.ZERO)
	game._create_pool_piece(10, Vector2(layout.centre_x + layout.px(23.5), layout.floor_y - layout.px(24.3)), Vector2.ZERO)
	await _wait_until(func() -> bool: return game.state == game.State.CELEBRATING)
	assert_eq(game.state, game.State.CELEBRATING, "the celebration runs")
	var during_start: float = game.drop_timer.remaining
	await step_physics(_ticks(1.0))
	assert_eq(game.drop_timer.remaining, during_start, "the celebration freezes the timer")
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING)
	assert_true(absf(game.drop_timer.remaining - remaining) < 0.1, "the celebration cost the timer nothing (%.3f vs %.3f)" % [game.drop_timer.remaining, remaining])
	assert_eq(game._held, held, "the waiting piece is the same piece")
	assert_eq(game.auto_drops, 0, "no auto-drop in the celebration")
	# 0.1 s left, Pause, Resume: exactly 1.0 s left.
	await _wait_until(func() -> bool: return game.drop_timer.remaining <= 0.1)
	game._set_paused(true)
	await step_physics(_ticks(0.5))
	game._set_paused(false)
	assert_true(absf(game.drop_timer.remaining - 1.0) < 0.0001, "a resume with 0.1 s left gives auto_drop_resume_min_s = 1.0 s (%.3f)" % game.drop_timer.remaining)
	var resumed_at: float = game.play_time
	await _wait_until(func() -> bool: return game.auto_drops > 0)
	assert_true(absf((game.play_time - resumed_at) - 1.0) < 0.05, "the piece fell about 1.0 s after the resume (%.3f)" % (game.play_time - resumed_at))
	game._start_game_over()
	await step_physics(_ticks(1.0))
	assert_true(not game.drop_timer.is_running(), "the timer does not run in the sink or on Game Over")
	assert_eq(game.auto_drops, 1, "no auto-drop after Game Over")
	game.restart()
	await step_physics(2)
	assert_true(not game.drop_timer.is_running(), "after Restart the first piece has no timer")
	assert_eq(game.auto_drops, 0, "auto_drops reset")
	assert_eq(game.drop_timer.get_overrides(), {"drop_timer_enabled": true}, "Restart keeps the mode's timer")
	await _shut_down(game)
	return true


# --- Known defect D4 ---------------------------------------------------------

func test_drop_timer_warning_colour_is_not_the_limit_line_red() -> bool:
	# Item 23 and section 10 (was defect D4, fixed by SOU-126): the drop timer's
	# warning colour must be told apart from the limit line's red: at least 0.3
	# apart in Euclidean RGB.
	var ring: Color = UiTokens.RING_WARNING
	var line: Color = LimitLineView.LINE_COLOUR
	var distance: float = Vector3(ring.r - line.r, ring.g - line.g, ring.b - line.b).length()
	assert_true(distance >= 0.3, "D4: the ring warning and the limit line are %.3f apart (need 0.3 or more)" % distance)
	return true


func test_playtest_log_has_the_auto_drops_column_after_drops_and_an_auto_drop_is_a_drop() -> bool:
	# Items 31 and 41, section 8 (revision 6): 12 columns, `auto_drops` right
	# after `drops` (where `drop_timer_swaps` was), an auto-drop counts in both.
	assert_eq(PlaytestLog.COLUMNS.size(), 22, "the log has 22 columns (section 12 layout)")
	var drops_at: int = PlaytestLog.COLUMNS.find("drops")
	assert_true(drops_at >= 0, "there is a drops column")
	assert_eq(PlaytestLog.COLUMNS.find("auto_drops"), drops_at + 1, "auto_drops is right after drops")
	assert_eq(PlaytestLog.COLUMNS.find("drop_timer_swaps"), -1, "drop_timer_swaps is gone")
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE, true)
	await _to_fourth_piece(game, 1, 1, 0.0)
	game.balance.values["drop_timer_s"] = SHORT_TIMER_S
	game.balance.values["drop_timer_warn_s"] = SHORT_WARN_S
	var drops_before: int = game.drops
	game._auto_drop_held()
	assert_eq(game.auto_drops, 1, "an auto-drop adds one to auto_drops")
	assert_eq(game.drops, drops_before + 1, "and one to drops")
	game.restart()
	var lines: PackedStringArray = game.playtest_log.read_lines()
	assert_eq(lines.size(), 2, "the header and one game line (%s)" % [lines])
	if lines.size() == 2:
		var fields: PackedStringArray = lines[1].split(",")
		assert_eq(fields[drops_at], str(drops_before + 1), "drops includes the auto-drop")
		assert_eq(fields[drops_at + 1], "1", "auto_drops is the number of auto-drops")
	await _shut_down(game)
	return true


func test_shipped_game_logs_auto_drops_zero() -> bool:
	# Items 31 and 51: with the timer off a logged game has auto_drops 0.
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE)
	await _to_fourth_piece(game, 1, 1, 0.0)
	game.restart()
	var lines: PackedStringArray = game.playtest_log.read_lines()
	assert_eq(lines.size(), 2, "the header and one game line")
	if lines.size() == 2:
		assert_eq(lines[1].split(",")[PlaytestLog.COLUMNS.find("auto_drops")], "0", "auto_drops is 0 with the timer off")
	await _shut_down(game)
	return true
