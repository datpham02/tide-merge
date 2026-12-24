extends TestCase
## E4 Plankton bloom (m5-design.md 3, 5.1, 5.2, 11 M5-AC-14 to 19 and 31;
## SOU-184): the grid and the 2.0 s glow, the 10.0 s effect on the level
## clock, the scheduler hold of the glow only, the boon never cancelled, the
## merge points ×2 by the frame-start rule, what does not double, Pause, the
## opening and the end window, and levels with no bloom left alone. The
## sound (8.3, M5-AC-53) and the world visuals (the glow and motes, the gold
## "×2" pop, the golden pop) are checked at the end; the chip is not built
## here. Every wait is bounded.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const MAX_FRAMES: int = 600
## Float slack on level-time comparisons.
const EPS: float = 0.001
## Creature sizes: two shrimps make a crab (normal merge points 3, M5-AC-15).
const SHRIMP: int = 2
const CRAB: int = 3

var _progress_path: String = "user://test_bloom_progress_%d.cfg" % OS.get_process_id()
var _log_path: String = "user://test_bloom_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_bloom_best_%d.cfg" % OS.get_process_id()
var _real_economy: Economy = null


# --- Helpers -----------------------------------------------------------------

func _tick() -> float:
	return 1.0 / float(physics_hz())


func _near(actual: float, expected: float, slack: float) -> bool:
	return actual >= expected - EPS and actual <= expected + slack + EPS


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


## A test economy: no coins, no items, every book entry unlocked.
func _economy() -> Economy:
	_remove_files()
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
	store.starter_granted = true
	for kind: String in ProgressStore.POWER_UPS:
		store.power_ups[kind] = 0
	for index: int in store.size_count():
		store.book_dates[index] = "2026-12-01"
		store.book_seen[index] = true
	store.save()
	return Economy.new(store, balance)


func _boot() -> Node2D:
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	tree().root.add_child(game)
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	_real_economy = game.power_ups.economy
	game.power_ups.economy = _economy()
	await step_physics(1)
	return game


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


func _tap(game: Node2D, x_units: float) -> void:
	var layout: PoolLayout = game.layout
	game.pointer_pressed(Vector2(layout.units_to_x(x_units), layout.floor_y - 1.0), 0)
	game.pointer_released(0)


func _clear_pool(game: Node2D) -> void:
	for piece: Piece in game._pool_pieces():
		game._remove_piece(piece)


## The opening pieces dropped with real taps, each removed at once.
func _drop_opening(game: Node2D) -> void:
	for _index: int in game.balance.get_int_array("opening_sequence").size():
		await _wait_until(func() -> bool: return game._held != null, 120)
		_tap(game, 50.0)
		_clear_pool(game)
		game._cooldown = 0.0
	await _wait_until(func() -> bool: return game._held != null, 120)


## A creature of `size` resting on the floor at x (pool units).
func _place(game: Node2D, size: int, x_units: float) -> Piece:
	var radius: float = game.balance.radius_units(size)
	var at: Vector2 = Vector2(game.layout.units_to_x(x_units), game.layout.height_to_y(radius))
	return game._create_pool_piece(size, at, Vector2.ZERO)


## Two shrimps merged into a crab now (the game's own merge path); returns
## the score it added. The crab is removed at once, so no later physics
## merge adds points.
func _merge_two_shrimps(game: Node2D, x_units: float) -> int:
	var before: int = game.score.score
	var a: Piece = _place(game, SHRIMP, x_units)
	var b: Piece = _place(game, SHRIMP, x_units + 12.0)
	game._complete_merge(a, b, CRAB)
	_clear_pool(game)
	return game.score.score - before


func _bloom(data: Variant) -> BloomEvent:
	var bloom: BloomEvent = BloomEvent.new(Balance.load_default())
	bloom.configure(data)
	return bloom


## The scheduler and the bloom stepped together as the game does, from level
## time 0 to `until`; telegraphs may start from `may_start_from`. Returns the
## level times of [glows, effect starts, effect ends].
func _run(bloom: BloomEvent, scheduler: EventScheduler, until: float, may_start_from: float = 0.0) -> Array:
	var glows: Array[float] = []
	var starts: Array[float] = []
	var ends: Array[float] = []
	var now: Array[float] = [0.0]
	bloom.bloom_warning.connect(func(_s: float) -> void: glows.append(now[0]))
	bloom.bloom_started.connect(func(_s: float) -> void: starts.append(now[0]))
	bloom.bloom_ended.connect(func() -> void: ends.append(now[0]))
	var dt: float = 1.0 / 60.0
	for index: int in int(until / dt):
		now[0] = float(index + 1) * dt
		bloom.step(dt)
		var started: Dictionary = scheduler.step(now[0], now[0] >= may_start_from)
		if started.get("kind", "") == BloomEvent.KIND:
			bloom.start_warning()
	return [glows, starts, ends]


# --- Event and scheduler (no scene) ------------------------------------------

## M5-AC-14: the tunables of 9.1; `7-1`'s bloom (15 / 30): glows at 13, 43,
## 73 for 2.0 s, effects at 15, 45, 75 lasting 10.0 s.
func test_grid_glow_and_effect_length() -> bool:
	var balance: Balance = Balance.load_default()
	assert_eq(balance.get_float("bloom_warn_s"), 2.0, "glow 2.0 s")
	assert_eq(balance.get_float("bloom_duration_s"), 10.0, "effect 10.0 s")
	assert_eq(balance.get_int("bloom_score_mult"), 2, "merges ×2")
	assert_eq(balance.get_float("bloom_end_warn_s"), 1.0, "end blink 1.0 s")
	var bloom: BloomEvent = _bloom({"first_s": 15, "interval_s": 30})
	assert_true(bloom.enabled, "a bloom row turns it on")
	var scheduler: EventScheduler = EventScheduler.new(balance)
	bloom.schedule_on(scheduler)
	var result: Array = _run(bloom, scheduler, 90.0)
	var glows: Array[float] = result[0]
	var starts: Array[float] = result[1]
	var ends: Array[float] = result[2]
	var tick: float = 1.0 / 60.0
	assert_eq(glows.size(), 3, "three glows in 90 s")
	assert_eq(starts.size(), 3, "three effects")
	assert_eq(ends.size(), 3, "three effect ends")
	for k: int in mini(glows.size(), 3):
		assert_true(_near(glows[k], 13.0 + 30.0 * k, tick), "glow %d at %.0f s (%.3f)" % [k, 13.0 + 30.0 * k, glows[k]])
	for k: int in mini(starts.size(), 3):
		assert_true(_near(starts[k] - glows[k], 2.0, tick), "effect %d 2.0 s after its glow" % k)
		assert_true(_near(starts[k], 15.0 + 30.0 * k, 2.0 * tick), "effect %d at %.0f s" % [k, 15.0 + 30.0 * k])
	for k: int in mini(ends.size(), mini(starts.size(), 3)):
		assert_true(absf(ends[k] - starts[k] - 10.0) <= tick + EPS, "effect %d lasts 10.0 s, to the tick (%.3f)" % [k, ends[k] - starts[k]])
	assert_eq(bloom.blooms, 3, "three blooms counted")
	assert_true(not _bloom(null).enabled, "null: no bloom")
	assert_true(not _bloom({}).enabled, "no interval: no bloom")
	return true


## M5-AC-14, 3.3: no glow before the opening; a late opening delays it within
## 6.0 s, a later one skips it and the next comes on the grid.
func test_opening_delays_then_skips() -> bool:
	var bloom: BloomEvent = _bloom({"first_s": 15, "interval_s": 30})
	var scheduler: EventScheduler = EventScheduler.new(Balance.load_default())
	bloom.schedule_on(scheduler)
	var glows: Array[float] = _run(bloom, scheduler, 30.0, 14.0)[0]
	assert_eq(glows.size(), 1, "one glow")
	if glows.size() == 1:
		assert_true(_near(glows[0], 14.0, 1.0 / 60.0), "the glow waits for the opening (14 s)")
	bloom = _bloom({"first_s": 15, "interval_s": 30})
	scheduler = EventScheduler.new(Balance.load_default())
	bloom.schedule_on(scheduler)
	glows = _run(bloom, scheduler, 50.0, 19.5)[0]
	assert_eq(scheduler.skipped.get(BloomEvent.KIND, 0), 1, "the glow due at 13 s is skipped past 19 s")
	assert_eq(glows.size(), 1, "only the 43 s glow: never late, never doubled")
	if glows.size() == 1:
		assert_true(_near(glows[0], 43.0, 1.0 / 60.0), "the next glow on the grid")
	return true


## M5-AC-31, 5.1: the glow holds the scheduler for 2.0 s, the effect does not.
## A gust due during the glow waits for its end plus 1.0 s; a gust due during
## the effect starts on time (a doubled merge during a gust is a decision).
func test_glow_holds_2s_effect_does_not() -> bool:
	var balance: Balance = Balance.load_default()
	var scheduler: EventScheduler = EventScheduler.new(balance)
	var bloom: BloomEvent = _bloom({"first_s": 15, "interval_s": 100})
	bloom.schedule_on(scheduler)
	# Gust telegraphs due at 14 s (in the glow) and 22 s (in the effect).
	scheduler.add(CurrentField.KIND, 14.0, 8.0, 4.0)
	var starts: Array = []
	var now: float = 0.0
	for index: int in 3000:
		now = float(index + 1) / 100.0
		bloom.step(0.01)
		var started: Dictionary = scheduler.step(now)
		if started.is_empty():
			continue
		starts.append([started["kind"], now])
		if started["kind"] == BloomEvent.KIND:
			bloom.start_warning()
			assert_true(_near(scheduler.active_until - now, 2.0, 0.0), "the glow holds 2.0 s")
	assert_true(starts.size() >= 3, "the glow, then gusts")
	if starts.size() >= 3:
		assert_eq(starts[0][0], BloomEvent.KIND, "the glow first (due 13 s)")
		assert_true(_near(float(starts[0][1]), 13.0, 0.01), "at 13 s")
		assert_eq(starts[1][0], CurrentField.KIND, "then the gust due at 14 s")
		assert_true(_near(float(starts[1][1]), 16.0, 0.01), "delayed to the glow's end + 1.0 s (%.2f)" % float(starts[1][1]))
		assert_eq(starts[2][0], CurrentField.KIND, "the next gust")
		assert_true(_near(float(starts[2][1]), 22.0, 0.01), "on time at 22 s while the effect runs (%.2f)" % float(starts[2][1]))
	return true


## M5-AC-18, 5.2: `cancel_active` (the blue whale, a Revive) never ends a
## glow; it still ends a hazard.
func test_cancel_never_ends_a_glow() -> bool:
	var scheduler: EventScheduler = EventScheduler.new(Balance.load_default())
	_bloom({"first_s": 15, "interval_s": 30}).schedule_on(scheduler)
	var started: Dictionary = scheduler.step(13.0)
	assert_eq(started.get("kind", ""), BloomEvent.KIND, "the glow starts")
	scheduler.cancel_active(13.5)
	assert_true(scheduler.is_busy(), "the glow is not cancelled")
	assert_eq(scheduler.active_kind, BloomEvent.KIND, "still the glow")
	scheduler.step(15.0)
	assert_true(not scheduler.is_busy(), "it ends by itself after 2.0 s")
	var hazards: EventScheduler = EventScheduler.new(Balance.load_default())
	hazards.add(CurrentField.KIND, 10.0, 20.0, 4.0)
	hazards.step(10.0)
	hazards.cancel_active(11.0)
	assert_true(not hazards.is_busy(), "a gust is still cancelled")
	return true


## M5-AC-15, 3.2: the multiple, the counters, and nothing for 0 points.
func test_merge_points() -> bool:
	var bloom: BloomEvent = _bloom({"first_s": 15, "interval_s": 30})
	assert_eq(bloom.merge_points(3, false), 3, "not in a bloom: 3")
	assert_eq(bloom.bloom_merges, 0, "not counted")
	assert_eq(bloom.merge_points(3, true), 6, "in a bloom: 6")
	assert_eq(bloom.merge_points(10, true), 20, "10 -> 20")
	assert_eq(bloom.bloom_merges, 2, "two bloom merges")
	assert_eq(bloom.bloom_bonus, 13, "3 + 10 extra points")
	assert_eq(bloom.merge_points(0, true), 0, "0 points stay 0")
	assert_eq(bloom.bloom_merges, 2, "a 0-point merge is not a bloom merge")
	bloom.reset()
	assert_eq([bloom.blooms, bloom.bloom_merges, bloom.bloom_bonus], [0, 0, 0], "reset clears the counters")
	return true


## 3.2 End: `bloom_ending` at the last 1.0 s; the multiple holds to the end.
func test_end_blink_and_hold() -> bool:
	var bloom: BloomEvent = _bloom({"first_s": 15, "interval_s": 30})
	var ending: Array[float] = []
	bloom.bloom_ending.connect(func(s: float) -> void: ending.append(s))
	bloom.start_warning()
	bloom.step(2.0)
	assert_true(bloom.is_active(), "the effect runs after the glow")
	bloom.step(8.9)
	assert_true(ending.is_empty(), "no blink before the last second")
	bloom.step(0.2)
	assert_eq(ending.size(), 1, "the blink starts in the last second")
	assert_true(bloom.is_active(), "still doubling in the last second")
	bloom.step(0.95)
	assert_true(not bloom.is_active(), "over after 10.0 s")
	return true


# --- In the game scene ---------------------------------------------------------

## M5-AC-14, M5-AC-31: `7-1` in the game: no glow before the 3 opening
## pieces. Its gust (arrow at 10 s, gust to 14 s) holds the scheduler, so the
## first glow (due 13 s) waits for 14 + 1.0 s: glow at 15 s, effect at 17 s
## (m3 5.4 deferral; M5-AC-14's "13 s" does not count the gust). The second
## glow is on the grid: 43 s, effect at 45 s, for 10.0 s of level time.
func test_level_7_1_timing() -> bool:
	var game: Node2D = await _boot()
	var glows: Array[float] = []
	var starts: Array[float] = []
	var ends: Array[float] = []
	game.bloom_warning.connect(func(_s: float) -> void: glows.append(game.level_time))
	game.bloom_started.connect(func(_s: float) -> void: starts.append(game.level_time))
	game.bloom_ended.connect(func() -> void: ends.append(game.level_time))
	assert_true(await _start_level(game, "7-1"), "7-1 starts")
	assert_true(game.bloom.enabled, "7-1 has a bloom")
	assert_true(not game.slack.enabled, "and no slack")
	# Before the opening: nothing, even past the grid time.
	game.level_time = 12.9
	await step_physics(20)
	assert_eq(glows.size(), 0, "no glow before the opening pieces")
	assert_true(await _start_level(game, "7-1"), "7-1 again")
	await _drop_opening(game)
	var arrows: Array[float] = []
	game.current_warning.connect(func(_d: int, _s: int, _sec: float) -> void: arrows.append(game.level_time))
	game.level_time = 9.8
	await _wait_until(func() -> bool: return not glows.is_empty(), 480)
	var tick: float = _tick()
	assert_true(not arrows.is_empty() and _near(arrows[0], 10.0, tick), "the gust's arrow first, at 10 s")
	assert_eq(glows.size(), 1, "the glow")
	if glows.size() == 1:
		assert_true(_near(glows[0], 15.0, tick), "deferred to the gust's end + 1.0 s: 15 s (%.3f)" % glows[0])
	await _wait_until(func() -> bool: return not starts.is_empty(), 200)
	assert_eq(starts.size(), 1, "the effect")
	if starts.size() == 1:
		assert_true(_near(starts[0], 17.0, 2.0 * tick), "2.0 s after the glow (%.3f)" % starts[0])
	# Skip most of the effect on the bloom's own clock, then measure its end.
	game.bloom.effect_left = 0.5
	var at: float = game.level_time
	await _wait_until(func() -> bool: return not ends.is_empty(), 120)
	assert_eq(ends.size(), 1, "the effect ends")
	if ends.size() == 1:
		assert_true(_near(ends[0] - at, 0.5, 2.0 * tick), "on the level clock (%.3f)" % (ends[0] - at))
	# The second slot: the gust of 30 s is over by 35 s, so the glow is on time.
	game.level_time = 42.8
	await _wait_until(func() -> bool: return glows.size() >= 2, 60)
	assert_eq(glows.size(), 2, "the second glow")
	if glows.size() == 2:
		assert_true(_near(glows[1], 43.0, tick), "on the grid at 43 s (%.3f)" % glows[1])
	await _shut_down(game)
	return true


## M5-AC-15, 3.2: two shrimps make a crab: 3 points, 6 in a bloom; the HUD
## score and the goal pill count the doubled points; a merge in the frame the
## effect starts is not doubled, one in the frame it ends is.
func test_merge_doubles_by_frame_start() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "7-1"), "7-1 starts")
	await _drop_opening(game)
	assert_eq(game.merge_rules.score_for(CRAB), 3, "a crab is 3 points")
	var goal: Array[int] = [-1]
	game.level_goal_progress.connect(func(_t: String, value: int, _target: int) -> void: goal[0] = value)
	assert_eq(_merge_two_shrimps(game, 30.0), 3, "no bloom: 3")
	# The effect starts in this frame (after its start): not doubled.
	game.bloom.phase = BloomEvent.Phase.EFFECT
	game.bloom.effect_left = 5.0
	assert_eq(_merge_two_shrimps(game, 50.0), 3, "in the frame the effect starts: 3")
	await step_physics(1)
	var before: int = game.score.score
	assert_eq(_merge_two_shrimps(game, 70.0), 6, "while the effect runs: 6")
	assert_eq(game.level_goal_value(), game.score.score, "the goal counts the doubled points")
	assert_eq(goal[0], game.score.score, "the goal pill too")
	assert_eq(game.score.score, before + 6, "the HUD score too")
	# The effect ends in this frame (after its start): still doubled.
	game.bloom.phase = BloomEvent.Phase.IDLE
	game.bloom.effect_left = 0.0
	assert_eq(_merge_two_shrimps(game, 30.0), 6, "in the frame it ends: 6")
	await step_physics(1)
	assert_eq(_merge_two_shrimps(game, 50.0), 3, "after it: 3")
	assert_eq(game.bloom.bloom_merges, 2, "two bloom merges")
	assert_eq(game.bloom.bloom_bonus, 6, "6 extra points")
	assert_eq(game.m5_log_values()["bloom_merges"], 2, "logged")
	assert_eq(game.m5_log_values()["bloom_bonus"], 6, "logged bonus")
	_clear_pool(game)
	await _shut_down(game)
	return true


## M5-AC-16, M5-AC-17: a Pearl merge doubles; a wave pop and the wave meter
## amount of a merge do not.
func test_pearl_doubles_wave_does_not() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "7-1"), "7-1 starts")
	await _drop_opening(game)
	game.bloom.phase = BloomEvent.Phase.EFFECT
	game.bloom.effect_left = 8.0
	await step_physics(1)
	# A Pearl merge goes through the same merge path (`_pearl_merge`).
	var pearl: Piece = game._create_pool_piece(SpecialPieces.PEARL, Vector2(game.layout.units_to_x(30.0), game.layout.height_to_y(10.0)), Vector2.ZERO)
	var shrimp: Piece = _place(game, SHRIMP, 60.0)
	var before: int = game.score.score
	game._pearl_merge(pearl, shrimp)
	assert_eq(game.score.score - before, 6, "a Pearl merge of a shrimp: 3 × 2")
	# A wave pop pays its normal points.
	var piece: Piece = _place(game, CRAB, 40.0)
	before = game.score.score
	game._wave_pop(piece)
	assert_eq(game.score.score - before, game.balance.get_int("wave_score_per_piece"), "a wave pop is not doubled")
	# The wave meter gets the same from a merge in or out of a bloom.
	game.wave.reset()
	_merge_two_shrimps(game, 30.0)
	var in_bloom: int = game.wave.value
	await step_physics(1)
	game.bloom.phase = BloomEvent.Phase.IDLE
	await step_physics(1)
	game.wave.reset()
	_merge_two_shrimps(game, 30.0)
	assert_true(in_bloom > 0, "a merge fills the meter")
	assert_eq(game.wave.value, in_bloom, "the meter amount is not doubled")
	_clear_pool(game)
	await _shut_down(game)
	return true


## M5-AC-18: Pause freezes the glow and the effect; the blue whale's cancel
## and a celebration do not end them.
func test_pause_and_whale_do_not_cancel() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "7-1"), "7-1 starts")
	await _drop_opening(game)
	# The 43 s slot, clear of any gust (the 30 s one ends at 34 s).
	game.level_time = 42.9
	await _wait_until(func() -> bool: return game.bloom.is_warning(), 60)
	assert_true(game.bloom.is_warning(), "the glow runs")
	game._set_paused(true)
	var left: float = game.bloom.warning_left
	var clock: float = game.level_time
	await step_physics(30)
	assert_eq(game.bloom.warning_left, left, "Pause freezes the glow")
	assert_eq(game.level_time, clock, "and the level clock")
	game._set_paused(false)
	game._cancel_events()
	assert_true(game.bloom.is_warning(), "the whale's cancel leaves the glow")
	assert_eq(game.events.active_kind, BloomEvent.KIND, "and its hold")
	await _wait_until(func() -> bool: return game.bloom.is_active(), 200)
	assert_true(game.bloom.is_active(), "the effect starts")
	game._cancel_events()
	assert_true(game.bloom.is_active(), "the whale's cancel leaves the effect")
	game.state = game.State.CELEBRATING
	left = game.bloom.effect_left
	await step_physics(30)
	assert_eq(game.bloom.effect_left, left, "a celebration freezes the effect")
	game.state = game.State.PLAYING
	await step_physics(2)
	assert_true(game.bloom.effect_left < left, "it goes on after")
	await _shut_down(game)
	return true


## M5-AC-19: after the last drop no new glow starts; an effect already
## running goes on.
func test_end_window() -> bool:
	var game: Node2D = await _boot()
	var glows: Array[float] = []
	game.bloom_warning.connect(func(_s: float) -> void: glows.append(game.level_time))
	assert_true(await _start_level(game, "7-1"), "7-1 starts")
	await _drop_opening(game)
	game.bloom.phase = BloomEvent.Phase.EFFECT
	game.bloom.effect_left = 5.0
	game.level_runner.drops = game.level_runner.drops_max
	game.level_time = 42.9
	var left: float = game.bloom.effect_left
	await step_physics(20)
	assert_eq(glows.size(), 0, "no glow after the last drop")
	assert_true(game.bloom.effect_left < left, "the running effect goes on")
	await _shut_down(game)
	return true


## M5-AC-33: a level and the endless game with no bloom: none is scheduled
## and merges score as before.
func test_no_bloom_left_alone() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "4-1"), "4-1 starts")
	assert_true(not game.bloom.enabled, "4-1 has no bloom")
	assert_true(not game.events.has_kind(BloomEvent.KIND), "none scheduled")
	assert_true(game.events.has_kind(CurrentField.KIND), "its current is")
	await _drop_opening(game)
	assert_eq(_merge_two_shrimps(game, 30.0), 3, "a crab is 3 points")
	assert_eq(game.m5_log_values(), {"blooms": 0, "bloom_merges": 0, "bloom_bonus": 0, "slacks": 0, "events_skipped": game.events.skipped_total()}, "nothing counted")
	_clear_pool(game)
	game.prepare_game()
	game.begin_play()
	await step_physics(1)
	assert_true(not game.bloom.enabled and not game.events.has_kind(BloomEvent.KIND), "the endless game has none")
	assert_true(not str(game.m3_log_values().get("rules", "")).contains("bloom"), "no bloom rule logged")
	await _shut_down(game)
	return true


## m5 10.1: a bloom level logs the word `bloom` in `rules`, and the attempt's
## counters are ready for the M5 columns (`m5_log_values`).
func test_rules_word_and_log_values() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "7-1"), "7-1 starts")
	var rules: String = str(game.m3_log_values().get("rules", ""))
	assert_true(rules.split("+").has("bloom"), "rules lists bloom (%s)" % rules)
	assert_true(not rules.split("+").has("slack"), "and not slack")
	await _drop_opening(game)
	game.bloom.phase = BloomEvent.Phase.EFFECT
	game.bloom.effect_left = 8.0
	game.bloom.blooms = 1
	await step_physics(1)
	assert_eq(_merge_two_shrimps(game, 30.0), 6, "a bloom merge")
	var values: Dictionary = game.m5_log_values()
	assert_eq([values["blooms"], values["bloom_merges"], values["bloom_bonus"], values["slacks"]], [1, 1, 3, 0], "blooms, bloom_merges, bloom_bonus, slacks")
	game.restart()
	await step_physics(1)
	var lines: PackedStringArray = game.playtest_log.read_lines()
	assert_true(lines.size() >= 2, "the attempt is logged")
	if lines.size() >= 2:
		var fields: PackedStringArray = lines[lines.size() - 1].split(",")
		assert_eq(fields.size(), PlaytestLog.COLUMNS.size(), "one field per column")
		if fields.size() == PlaytestLog.COLUMNS.size():
			assert_true(fields[PlaytestLog.COLUMNS.find("rules")].split("+").has("bloom"), "the logged rules have bloom")
	assert_eq(game.m5_log_values()["bloom_merges"], 0, "a new attempt starts at 0")
	await _shut_down(game)
	return true


# --- Sound and world visuals (8.1 to 8.3, M5-AC-53) ----------------------------

## 8.3: the three cues are ordinary game effects (1 voice, not a UI cue, not
## taken first, no duck), each with the reuse fallback of 8.3, and the Board's
## files load (not the fallbacks).
func test_m5_cue_table_and_files() -> bool:
	for cue: String in AudioDirector.M5_CUES:
		assert_eq(int(AudioDirector.VOICE_LIMITS.get(cue, 0)), 1, "%s: 1 voice" % cue)
		assert_true(not AudioDirector.UI_CUES.has(cue) and not AudioDirector.M4_UI_CUES.has(cue), "%s is a game effect, cut by leaving" % cue)
		assert_true(not AudioDirector.TAKEN_FIRST.has(cue) and not AudioDirector.DUCK_CUES.has(cue) and not AudioDirector.NEVER_TAKEN.has(cue), "%s: not taken first, no duck" % cue)
		assert_true(ResourceLoader.exists(AudioDirector.SFX_DIR + cue + ".ogg"), "%s.ogg is in the project" % cue)
	assert_eq(AudioDirector.FALLBACKS[AudioDirector.CUE_BLOOM_WARN], [AudioDirector.CUE_BOOK_UNLOCK, 1.2, -4.0], "bloom_warn falls back to book_unlock 1.2, -4 dB")
	assert_eq(AudioDirector.FALLBACKS[AudioDirector.CUE_BLOOM_MERGE], [AudioDirector.CUE_COIN, 1.5, -6.0], "bloom_merge falls back to coin 1.5, -6 dB")
	assert_eq(AudioDirector.FALLBACKS[AudioDirector.CUE_SLACK_WARN], [AudioDirector.CUE_TIDE_TURN, 0.9, -3.0], "slack_warn falls back to tide_turn 0.9, -3 dB")
	var audio: AudioDirector = tree().root.get_node_or_null("Audio") as AudioDirector
	if audio != null:
		for cue: String in AudioDirector.M5_CUES:
			assert_true(audio.stream_for(cue) != null and not audio.uses_fallback(cue), "the player has the real %s file" % cue)
	return true


## M5-AC-14, M5-AC-53: the glow plays `bloom_warn` once; with Sound off no
## M5 cue plays and the glow still shows.
func test_bloom_warn_cue_and_sound_off() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "7-1"), "7-1 starts")
	await _drop_opening(game)
	game.sound.reset_counts()
	game.bloom.start_warning()
	assert_eq(game.sound.count(SoundStub.CUE_BLOOM_WARN), 1, "bloom_warn with the glow")
	var settings: SettingsStore = SettingsStore.shared()
	var was_on: bool = settings.sound
	settings.sound = false
	game.sound.reset_counts()
	game.bloom.reset()
	game.bloom.start_warning()
	await step_physics(3)
	assert_eq(game.sound.count(SoundStub.CUE_BLOOM_WARN), 0, "Sound off: no bloom_warn")
	assert_true(game.bloom_view.presence() > 0.0, "Sound off: the glow still shows")
	settings.sound = was_on
	await _shut_down(game)
	return true


## 8.2, 8.3: a bloom merge plays `bloom_merge` with the merge cue, at most once
## per 0.1 s of level time; a merge outside a bloom plays none.
func test_bloom_merge_cue_once_per_tenth() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "7-1"), "7-1 starts")
	await _drop_opening(game)
	game.sound.reset_counts()
	_merge_two_shrimps(game, 30.0)
	assert_eq(game.sound.count(SoundStub.CUE_BLOOM_MERGE), 0, "no bloom: no bloom_merge")
	game.bloom.phase = BloomEvent.Phase.EFFECT
	game.bloom.effect_left = 8.0
	await step_physics(1)
	game.sound.reset_counts()
	_merge_two_shrimps(game, 30.0)
	_merge_two_shrimps(game, 60.0)
	assert_eq(game.sound.count(SoundStub.CUE_MERGE), 2, "both merges play the merge cue")
	assert_eq(game.sound.count(SoundStub.CUE_BLOOM_MERGE), 1, "two bloom merges in one frame: one bloom_merge")
	await _wait_until(func() -> bool: return game.level_time - game._bloom_merge_cue_at >= SoundStub.BLOOM_MERGE_MIN_GAP_S, 30)
	_merge_two_shrimps(game, 30.0)
	assert_eq(game.sound.count(SoundStub.CUE_BLOOM_MERGE), 2, "0.1 s later: another")
	await _shut_down(game)
	return true


## 3.2, 8.1: a bloom merge's score pop is gold with "×2" over the doubled
## number, plus one golden pop; a normal merge's pop is unchanged; Reduce
## Motion keeps the "×2" pop and cuts the golden pop.
func test_doubled_score_pop_and_golden_pop() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "7-1"), "7-1 starts")
	await _drop_opening(game)
	# The system's Reduce Motion may read on in a headless run: set it here.
	game.bloom_view.reduce_motion = false
	var effects: Effects = game._effects
	_merge_two_shrimps(game, 30.0)
	var plain: Label = _last_pop(effects, false)
	assert_true(plain != null and plain.text == "+3", "a normal pop: +3")
	game.bloom.phase = BloomEvent.Phase.EFFECT
	game.bloom.effect_left = 8.0
	await step_physics(1)
	var golds_before: int = _count_golden(effects)
	_merge_two_shrimps(game, 30.0)
	var doubled: Label = _last_pop(effects, true)
	assert_true(doubled != null, "a bloom pop")
	if doubled != null:
		assert_eq(doubled.text, "+6 ×2", "the doubled number with ×2")
		assert_eq(doubled.get_theme_color("font_color"), Effects.BLOOM_GOLD, "in gold")
	# SOU-262 (phase4-effects.md 8.2, B20): was `merge_particles` gold bubbles; now 8 gold sparkles.
	assert_eq(_count_golden(effects) - golds_before, Effects.GOLDEN_SPARKLES, "one golden pop of 8 sparkles")
	game.bloom_view.reduce_motion = true
	golds_before = _count_golden(effects)
	var pops_before: int = _count_pops(effects, true)
	_merge_two_shrimps(game, 60.0)
	assert_eq(_count_golden(effects), golds_before, "Reduce Motion: no golden pop")
	assert_eq(_count_pops(effects, true), pops_before + 1, "Reduce Motion: the ×2 pop stays")
	await _shut_down(game)
	return true


## 8.1: the glow fades in over the 2.0 s glow, holds at most 25% opacity with
## `bloom_mote_max` motes, fades over the last 1.0 s, sits under the pieces,
## freezes in Pause and is gone after Restart. Reduce Motion: no motes.
func test_glow_view_follows_the_bloom() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "7-1"), "7-1 starts")
	var view: BloomView = game.bloom_view
	assert_true(view != null, "the glow view exists")
	assert_true(view.get_index() < game._pieces.get_index(), "under the pieces")
	view.reduce_motion = false
	await _drop_opening(game)
	await step_physics(1)
	assert_eq(view.presence(), 0.0, "hidden with no bloom")
	game.bloom.start_warning()
	await step_physics(1)
	var early: float = view.presence()
	assert_true(early > 0.0 and early < 0.2, "fading in at the glow's start (%.3f)" % early)
	game.bloom.warning_left = 0.0
	game.bloom.phase = BloomEvent.Phase.EFFECT
	game.bloom.effect_left = 8.0
	await step_physics(2)
	assert_eq(view.presence(), 1.0, "full in the effect")
	assert_true(view.floor_alpha() <= BloomView.MAX_ALPHA + EPS and BloomView.MAX_ALPHA <= 0.25, "at most 25% opacity")
	assert_eq(view.mote_count(), game.balance.get_int("bloom_mote_max"), "bloom_mote_max motes")
	view.reduce_motion = true
	assert_eq(view.mote_count(), 0, "Reduce Motion: no motes")
	view.reduce_motion = false
	game.bloom.effect_left = 0.5
	await step_physics(1)
	assert_true(view.presence() < 0.55, "fading over the last second (%.3f)" % view.presence())
	var held: float = view.presence()
	GameEvents.pause_requested.emit()
	await step_physics(10)
	assert_eq(view.presence(), held, "frozen in Pause")
	GameEvents.resume_requested.emit()
	await step_physics(1)
	game.restart()
	await step_physics(2)
	assert_eq(view.presence(), 0.0, "gone after Restart")
	await _shut_down(game)
	return true


## Golden pop bubbles alive under `parent` (the effects layer).
func _count_golden(parent: Node) -> int:
	var count: int = 0
	for child: Node in parent.get_children():
		if child.has_meta(Effects.META_GOLDEN_POP) and not child.is_queued_for_deletion():
			count += 1
	return count


func _is_pop(child: Node, bloom_pop: bool) -> bool:
	return child.has_meta(Effects.META_BLOOM_POP) and bool(child.get_meta(Effects.META_BLOOM_POP)) == bloom_pop and not child.is_queued_for_deletion()


## Score pops alive under `parent`: the bloom ones or the normal ones.
func _count_pops(parent: Node, bloom_pop: bool) -> int:
	var count: int = 0
	for child: Node in parent.get_children():
		if _is_pop(child, bloom_pop):
			count += 1
	return count


func _last_pop(parent: Node, bloom_pop: bool) -> Label:
	var found: Label = null
	for child: Node in parent.get_children():
		if _is_pop(child, bloom_pop):
			found = child as Label
	return found


# --- HUD chips and start-card chips (m5 5.3, 8.1, 6.4; SOU-184) ----------------

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const PHONE_SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]
## Colours a chip must never use (m5 5.3, style sheet 23.2): white, the limit
## red, the timer gold, the warning orange and the shark marker magenta.
const BANNED_COLOURS: Array[String] = ["#FFFFFF", "#FF5C5C", "#FFC531", "#FF7A00", "#D03FF0"]


func _touch(viewport: Viewport, at: Vector2, pressed: bool) -> void:
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.position = viewport.get_final_transform() * at
	touch.index = 0
	touch.pressed = pressed
	Input.parse_input_event(touch)
	await tree().process_frame
	await tree().process_frame


## The main scene with an endless game running (the menu's Play tapped).
func _boot_main() -> Node:
	_remove_files()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	main.quits_app = false
	tree().root.add_child(main)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	ui.show_menu(game.best_score(), false)
	await step_physics(2)
	await _wait_until(func() -> bool: return ui.menu_accepts_input() and not main.transitioning(), 500)
	await _touch(game.get_viewport(), ui.menu_screen.play_button().get_global_rect().get_center(), true)
	await _touch(game.get_viewport(), ui.menu_screen.play_button().get_global_rect().get_center(), false)
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and game._held != null, 500)
	return main


func _shut_down_main(main: Node, root_size: Vector2i) -> void:
	await step_physics(2)
	tree().paused = false
	# Later files expect the headless window as it was.
	tree().root.size = root_size
	await step_physics(2)
	tree().root.remove_child(main)
	main.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


## The outer rectangle of the waiting piece's timer ring at its pulse peak
## (as test_hud_ring_clearance), the largest of the droppable sizes.
func _ring_outer_rect(game: Node2D) -> Rect2:
	var ring: DropTimerRing = game._timer_ring
	var layout: PoolLayout = game.layout
	var outer: float = 0.0
	for piece_size: int in [1, 2, 3, 4, 5]:
		var units: float = game.balance.radius_units(piece_size)
		var peak_width: float = ring.width_for(units) * (1.0 + UiTokens.RING_PULSE_GROW)
		var outline: float = float(UiTokens.RING_OUTLINE) * ring._px_scale
		var centre_radius: float = layout.px(units) + ring.gap_for(units) + peak_width * 0.5
		outer = maxf(outer, centre_radius + (peak_width + 2.0 * outline) * 0.5)
	return Rect2(layout.centre_x - outer, layout.drop_y - outer, outer * 2.0, outer * 2.0)


## The score's drawn digits at the peak of their bump (as test_hud_ring_clearance).
func _score_peak_box(label: ScoreDisplay) -> Rect2:
	var rect: Rect2 = label.get_global_rect()
	var font: Font = label.get_theme_font("font")
	var font_size: int = label.get_theme_font_size("font_size")
	var outline: float = float(label.get_theme_constant("outline_size"))
	var line_top: float = rect.get_center().y - font.get_height(font_size) * 0.5
	var baseline: float = line_top + font.get_ascent(font_size)
	var width: float = label.visual_width()
	var height: float = 0.75 * float(font_size) + outline
	var box: Rect2 = Rect2(rect.get_center().x - width * 0.5, baseline - height + outline * 0.5, width, height)
	var pivot: Vector2 = rect.get_center()
	return Rect2(pivot + (box.position - pivot) * UiMotion.BUMP_PEAK, box.size * UiMotion.BUMP_PEAK)


## M5-AC-50: in a level with a bloom glow and a slack effect at once, both chips
## show side by side, at most 96 px tall with one fixed width, catch no touch,
## sit above the arrow band (y 380 to 550 at 1920) and clear the score, Pause,
## the goal pill, the hint pill, Next, the power button and the waiting piece's
## timer ring at 1080 x 1920, 2400 and 2640. The ring fills in the telegraph
## and drains in the effect; the chips hide with the events and in the endless
## game.
func test_hud_chips_place_and_state() -> bool:
	var root_size: Vector2i = tree().root.size
	var main: Node = await _boot_main()
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	var hud: HudScreen = ui.hud
	var bloom_chip: EventChip = hud.bloom_chip()
	var slack_chip: EventChip = hud.slack_chip()
	assert_true(bloom_chip != null and slack_chip != null, "the HUD has both chips")
	await tree().process_frame
	assert_true(not bloom_chip.visible and not slack_chip.visible, "no chip in the endless game")
	assert_true(game.prepare_level("8-5"), "8-5 starts")
	game.begin_play()
	await step_physics(2)
	await tree().process_frame
	assert_true(not bloom_chip.visible and not slack_chip.visible, "no chip before an event")
	# Board 2026-12-09: the Slack chip carries a short calm label, readable.
	assert_eq(slack_chip.text, "Calm", "the Slack chip says Calm")
	assert_eq(bloom_chip.text, "×2", "the Bloom chip says ×2")
	for chip: EventChip in [bloom_chip, slack_chip]:
		assert_true(chip.text_fits(), "%s text fits beside the glyph" % chip.name)
		assert_true(chip.text_font_size() >= 36, "%s text is at least 36 px (%d)" % [chip.name, chip.text_font_size()])
	for chip: EventChip in [bloom_chip, slack_chip]:
		assert_eq(chip.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s catches no touch" % chip.name)
		for banned: String in BANNED_COLOURS:
			assert_true(not chip.ring_color.is_equal_approx(Color(banned)), "%s ring is not %s" % [chip.name, banned])
	for phone: Vector2i in PHONE_SIZES:
		tree().root.size = phone
		await step_physics(4)
		# A bloom glow and a slack effect at once (m5 4.4: allowed).
		game.bloom.phase = BloomEvent.Phase.WARNING
		game.bloom.warning_left = 1.5
		game.slack.phase = SlackEvent.Phase.EFFECT
		game.slack.effect_left = 7.5
		await tree().process_frame
		await tree().process_frame
		assert_true(bloom_chip.visible and slack_chip.visible, "%s: both chips show" % phone)
		var band_top: float = game.layout.drop_y + 120.0
		var others: Dictionary = {
			"score": _score_peak_box(hud.get_node("%ScoreLabel") as ScoreDisplay),
			"Pause": (hud.get_node("%PauseButton") as Control).get_global_rect(),
			"goal pill": (hud.get_node("%GoalPanel") as Control).get_global_rect(),
			"hint pill": (hud.get_node("%HintPill") as Control).get_global_rect(),
			"Next": (hud.get_node("%NextHolder") as Control).get_global_rect(),
			"power button": (hud.get_node("%PowerButton") as Control).get_global_rect(),
			"timer ring": _ring_outer_rect(game),
		}
		var rects: Array[Rect2] = [bloom_chip.get_global_rect(), slack_chip.get_global_rect()]
		assert_true(not rects[0].intersects(rects[1]), "%s: the chips do not overlap" % phone)
		for index: int in 2:
			var rect: Rect2 = rects[index]
			var label: String = "%s %s" % [phone, ["Bloom", "Slack"][index]]
			assert_true(rect.size.y <= 96.0 + EPS, "%s chip at most 96 px tall (%.0f)" % [label, rect.size.y])
			assert_eq(rect.size.x, [EventChip.BLOOM_WIDTH, EventChip.SLACK_WIDTH][index], "%s chip has its fixed width" % label)
			assert_true(rect.end.y <= band_top + EPS, "%s chip above the arrow band (%.0f <= %.0f)" % [label, rect.end.y, band_top])
			assert_true(rect.position.x >= 0.0 and rect.end.x <= float(phone.x), "%s chip on screen" % label)
			for other: String in others:
				assert_true(not rect.intersects(others[other]), "%s chip clears the %s (%s vs %s)" % [label, other, rect, others[other]])
	tree().root.size = PHONE_SIZES[0]
	await step_physics(2)
	# The ring: fills during the telegraph, drains during the effect.
	game.bloom.phase = BloomEvent.Phase.WARNING
	game.bloom.warning_left = 1.5
	game.slack.phase = SlackEvent.Phase.EFFECT
	game.slack.effect_left = 7.5
	await tree().process_frame
	assert_true(absf(bloom_chip.fraction - 0.25) < 0.05, "the glow's ring is a quarter full (%.2f)" % bloom_chip.fraction)
	assert_true(absf(slack_chip.fraction - 0.75) < 0.05, "the slack's ring has drained a quarter (%.2f)" % slack_chip.fraction)
	game.bloom.phase = BloomEvent.Phase.IDLE
	game.slack.phase = SlackEvent.Phase.IDLE
	await tree().process_frame
	assert_true(not bloom_chip.visible and not slack_chip.visible, "both hide after the events")
	await _shut_down_main(main, root_size)
	return true


## m5 8.1: the chip blinks at 2 Hz in the last 1.0 s of the effect and not before.
func test_chip_blinks_in_the_last_second() -> bool:
	var chip: EventChip = EventChip.new()
	tree().root.add_child(chip)
	chip.show_state(true, true, 1.0, 2.0, 10.0, 1.0)
	assert_true(chip.visible and not chip.is_blinking(), "no blink in the telegraph")
	chip.show_state(true, false, 5.0, 2.0, 10.0, 1.0)
	assert_true(not chip.is_blinking(), "no blink mid-effect")
	var dims: int = 0
	for index: int in 20:
		chip.show_state(true, false, 1.0 - 0.05 * float(index), 2.0, 10.0, 1.0)
		dims += int(chip.is_blinking())
	assert_true(dims >= 8 and dims <= 12, "about half the last second is dim, at 2 Hz (%d of 20)" % dims)
	chip.show_state(false, false, 0.0, 2.0, 10.0, 1.0)
	assert_true(not chip.visible, "hidden at rest")
	# Reduce Motion (Board 2026-12-09): no blink, the chip stays steady.
	chip.reduce_motion = true
	dims = 0
	for index: int in 20:
		chip.show_state(true, false, 1.0 - 0.05 * float(index), 2.0, 10.0, 1.0)
		dims += int(chip.is_blinking())
	assert_eq(dims, 0, "Reduce Motion: no blink in the last second")
	chip.free()
	return true


## m5 8.1, M5-AC-49, M5-AC-51: the start card of a bloom level has a calm Bloom
## chip after its hazards; its first-time line shows once; a level with both
## boons shows both chips and the newest rule's line; an old level has none.
func test_start_card_bloom_chip_and_line() -> bool:
	var path: String = "user://test_bloom_card_%d.cfg" % OS.get_process_id()
	var balance: Balance = Balance.load_default()
	var book: LevelBook = LevelBook.load_default(balance)
	var store: ProgressStore = ProgressStore.load_from(balance, path)
	store.unlocked = store.level_count()
	for rule: String in ProgressStore.RULES:
		store.rules_seen[rule] = true
	var card: LevelStartCard = (load("res://scenes/ui/levels/level_start_card.tscn") as PackedScene).instantiate() as LevelStartCard
	tree().root.add_child(card)
	card.setup(store, book, balance)
	card.show_level("7-1")
	await step_physics(2)
	var words: Array[String] = card.chip_words()
	assert_eq(words[words.size() - 1], "Bloom", "7-1: the Bloom chip comes last (%s)" % str(words))
	assert_true(not words.has("Slack"), "7-1: no Slack chip")
	assert_eq(card.explainer_text(), "Bloom! Merges score double while it glows.", "the first-time line")
	assert_eq(card.explainer_rule(), "bloom", "for the bloom")
	card.show_level("7-1")
	await step_physics(2)
	assert_eq(card.explainer_text(), "", "said once")
	card.show_level("8-5")
	await step_physics(2)
	words = card.chip_words()
	assert_true(words.has("Bloom") and words.has("Slack"), "8-5: both chips (%s)" % str(words))
	assert_eq(card.explainer_rule(), "slack", "8-5: the newest unseen rule's line")
	assert_eq(card.explainer_text(), "Slack water: the tide holds, nothing new starts.", "the slack line")
	card.show_level("6-5")
	await step_physics(2)
	assert_true(not card.chip_words().has("Bloom") and not card.chip_words().has("Slack"), "6-5: no boon chip")
	tree().root.remove_child(card)
	card.free()
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
