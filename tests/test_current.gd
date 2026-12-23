extends TestCase
## The Ocean Current (m3-design.md 4, 5.4, 13 M3-AC-25 to 32; SOU-163): the
## event scheduler's grid, deferral, skip and cancel rules; the gust's shape,
## strengths and pattern; the loss-timer freeze and grace; and, in the game
## scene, the timing of `4-1`, the opening rule, the push on free pool pieces
## and the immune ones, the loss freeze, the sum with Tilt, Pause, the blue
## whale cancel and the endless game left alone. No visuals are checked here
## (the arrow and the stream are M3-12). Every wait is bounded.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const MAX_FRAMES: int = 600
## Float slack on level-time comparisons.
const EPS: float = 0.001

var _progress_path: String = "user://test_current_progress_%d.cfg" % OS.get_process_id()
var _log_path: String = "user://test_current_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_current_best_%d.cfg" % OS.get_process_id()
var _real_economy: Economy = null


# --- Helpers -----------------------------------------------------------------

func _tick() -> float:
	return 1.0 / float(physics_hz())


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


## A piece of `code` with its centre `height` units above the floor at x.
func _place(game: Node2D, code: int, x_units: float, height: float = -1.0) -> Piece:
	var radius: float = SpecialPieces.radius_units(code, game.balance) if SpecialPieces.is_special(code) else game.balance.radius_units(code)
	var at: Vector2 = Vector2(game.layout.units_to_x(x_units), game.layout.height_to_y(radius if height < 0.0 else height))
	return game._create_pool_piece(code, at, Vector2.ZERO)


func _x_units(game: Node2D, piece: Piece) -> float:
	return game.layout.x_to_units(piece.position.x)


## Starts a gust now in the game, without the scheduler: `data` is a level
## `current`; the warning is cut to one tick.
func _force_gust(game: Node2D, data: Dictionary) -> void:
	game.current.configure(data)
	game.current.start_warning(0)
	game.current.warning_left = 0.0001


## The scheduler and the field stepped together as the game does, from level
## time 0 to `until`; telegraphs may start from `may_start_from`. Returns the
## level times of each signal: [warnings, gust starts, gust ends].
func _run(field: CurrentField, scheduler: EventScheduler, until: float, may_start_from: float = 0.0) -> Array:
	var warnings: Array = []
	var starts: Array[float] = []
	var ends: Array[float] = []
	var now: Array[float] = [0.0]
	field.current_warning.connect(func(d: int, s: int, sec: float) -> void: warnings.append([now[0], d, s, sec]))
	field.current_gust_started.connect(func(_d: int, _s: int) -> void: starts.append(now[0]))
	field.current_gust_ended.connect(func() -> void: ends.append(now[0]))
	var dt: float = 1.0 / 60.0
	var ticks: int = int(until / dt)
	for index: int in ticks:
		now[0] = float(index + 1) * dt
		field.step(dt)
		var started: Dictionary = scheduler.step(now[0], now[0] >= may_start_from)
		if started.get("kind", "") == CurrentField.KIND:
			field.start_warning(int(started["index"]))
	return [warnings, starts, ends]


func _field(data: Variant) -> CurrentField:
	var field: CurrentField = CurrentField.new(Balance.load_default())
	field.configure(data)
	return field


func _near(actual: float, expected: float, slack: float) -> bool:
	return actual >= expected - EPS and actual <= expected + slack + EPS


# --- Scheduler and field (no scene) ------------------------------------------

## M3-AC-25, M3-AC-30: `4-1` (strength 1, every 20 s from 12 s, right then
## left): arrows at 10, 30, 50 for 2.0 s, gusts at 12, 32, 52 lasting 2.0 s.
func test_grid_telegraph_lead_and_pattern() -> bool:
	var field: CurrentField = _field({"strength": 1, "interval_s": 20, "first_s": 12, "pattern": [1, -1]})
	var scheduler: EventScheduler = EventScheduler.new(Balance.load_default())
	field.schedule_on(scheduler)
	var result: Array = _run(field, scheduler, 60.0)
	var warnings: Array = result[0]
	var starts: Array[float] = result[1]
	var ends: Array[float] = result[2]
	assert_eq(warnings.size(), 3, "three arrows in 60 s")
	assert_eq(starts.size(), 3, "three gusts")
	assert_eq(ends.size(), 3, "three gust ends")
	var tick: float = 1.0 / 60.0
	for k: int in mini(warnings.size(), 3):
		var w: Array = warnings[k]
		assert_true(_near(float(w[0]), 10.0 + 20.0 * k, tick), "arrow %d at %.2f s" % [k, 10.0 + 20.0 * k])
		assert_eq(int(w[1]), 1 if k % 2 == 0 else -1, "arrow %d direction" % k)
		assert_eq(int(w[2]), 1, "strength 1 chevron")
		assert_eq(float(w[3]), 2.0, "the arrow announces 2.0 s")
		if k < starts.size():
			assert_true(_near(starts[k] - float(w[0]), 2.0, tick), "gust %d starts 2.0 s after its arrow (%.3f)" % [k, starts[k] - float(w[0])])
			assert_true(_near(starts[k], 12.0 + 20.0 * k, 2.0 * tick), "gust %d at %.1f s" % [k, 12.0 + 20.0 * k])
		if k < ends.size() and k < starts.size():
			assert_true(_near(ends[k] - starts[k], 2.0, tick), "gust %d lasts 2.0 s" % k)
	return true


## M3-AC-25, 5.4: no telegraph before the opening pieces are dropped; a late
## opening delays it (within the 6.0 s limit), a later one skips the slot and
## the next comes on the grid; never doubled.
func test_opening_delays_then_skips() -> bool:
	var data: Dictionary = {"strength": 2, "interval_s": 20, "first_s": 12}
	var field: CurrentField = _field(data)
	var scheduler: EventScheduler = EventScheduler.new(Balance.load_default())
	field.schedule_on(scheduler)
	var warnings: Array = _run(field, scheduler, 25.0, 13.0)[0]
	assert_eq(warnings.size(), 1, "one arrow")
	if warnings.size() == 1:
		assert_true(_near(float(warnings[0][0]), 13.0, 1.0 / 60.0), "the arrow waits for the opening (13 s)")
	field = _field(data)
	scheduler = EventScheduler.new(Balance.load_default())
	field.schedule_on(scheduler)
	warnings = _run(field, scheduler, 45.0, 16.5)[0]
	assert_eq(scheduler.skipped.get(CurrentField.KIND, 0), 1, "the slot due at 10 s is skipped past 16 s")
	assert_eq(warnings.size(), 1, "in 45 s only the 30 s arrow: the skipped one is never shown late or doubled")
	if warnings.size() >= 1:
		assert_true(_near(float(warnings[0][0]), 30.0, 1.0 / 60.0), "the next arrow is on the grid at 30 s")
		assert_eq(int(warnings[0][1]), -1, "grid gust 1 goes left (pattern by grid slot)")
	return true


## 5.4 one telegraph at a time: a later event waits for the first to end plus
## `event_gap_s`, at most `event_defer_max_s`, else it is skipped.
func test_one_telegraph_at_a_time() -> bool:
	var balance: Balance = Balance.load_default()
	assert_eq(balance.get_float("event_gap_s"), 1.0, "gap 1.0 s")
	assert_eq(balance.get_float("event_defer_max_s"), 6.0, "defer max 6.0 s")
	var scheduler: EventScheduler = EventScheduler.new(balance)
	scheduler.add("a", 10.0, 100.0, 4.0)
	scheduler.add("b", 11.0, 100.0, 3.0)
	var starts: Array = []
	for index: int in 2400:
		var now: float = float(index + 1) / 100.0
		var started: Dictionary = scheduler.step(now)
		if not started.is_empty():
			starts.append([started["kind"], now])
	assert_eq(starts.size(), 2, "both start")
	if starts.size() == 2:
		assert_eq(starts[0][0], "a", "a first")
		assert_true(_near(float(starts[0][1]), 10.0, 0.01), "a at 10 s")
		assert_eq(starts[1][0], "b", "then b")
		assert_true(_near(float(starts[1][1]), 15.0, 0.01), "b at 10 + 4 + 1 = 15 s (%.2f)" % float(starts[1][1]))
	# A first event of 7 s keeps b (due 11 s) blocked past 17 s: skipped.
	scheduler = EventScheduler.new(balance)
	scheduler.add("a", 10.0, 100.0, 7.0)
	scheduler.add("b", 11.0, 100.0, 3.0)
	var kinds: Array[String] = []
	for index: int in 2400:
		var started: Dictionary = scheduler.step(float(index + 1) / 100.0)
		if not started.is_empty():
			kinds.append(started["kind"])
	assert_eq(kinds, ["a"] as Array[String], "b is skipped, never shown late")
	assert_eq(scheduler.skipped.get("b", 0), 1, "b counted as skipped")
	return true


## 5.4: the whale cancels the event in progress; the next may start after the
## gap from the cancel.
func test_scheduler_cancel() -> bool:
	var scheduler: EventScheduler = EventScheduler.new(Balance.load_default())
	scheduler.add("a", 10.0, 100.0, 4.0)
	scheduler.add("b", 11.5, 100.0, 3.0)
	var starts: Array = []
	for index: int in 2000:
		var now: float = float(index + 1) / 100.0
		if is_equal_approx(now, 11.0):
			scheduler.cancel_active(now)
			assert_true(not scheduler.is_busy(), "nothing active after the cancel")
		var started: Dictionary = scheduler.step(now)
		if not started.is_empty():
			starts.append([started["kind"], now])
	assert_eq(starts.size(), 2, "a then b")
	if starts.size() == 2:
		assert_true(_near(float(starts[1][1]), 12.0, 0.01), "b starts 1.0 s after the cancel (%.2f)" % float(starts[1][1]))
	return true


## M3-AC-26, M3-AC-32: 0.3 s ramps, the full strength in between, nothing
## after; strengths 0.10 < 0.18 < 0.28, all within Tilt's 0.35.
func test_gust_shape_and_strengths() -> bool:
	var balance: Balance = Balance.load_default()
	var expected: Array[float] = [0.10, 0.18, 0.28]
	var tilt_max: float = balance.get_float("tilt_max_lateral_g")
	for strength: int in [1, 2, 3]:
		var field: CurrentField = _field({"strength": strength, "interval_s": 20})
		var full: float = expected[strength - 1]
		assert_true(is_equal_approx(field.strength_g, full), "strength %d is %.2f g" % [strength, full])
		assert_true(field.strength_g <= tilt_max, "strength %d within Tilt's maximum" % strength)
		field.start_warning(0)
		assert_eq(field.acceleration_g(), 0.0, "no push during the arrow")
		field.step(2.0)
		assert_true(field.is_gusting(), "the gust starts after 2.0 s")
		field.step(0.15)
		assert_true(is_equal_approx(field.acceleration_g(), full * 0.5), "half way up the ramp")
		field.step(0.85)
		assert_true(is_equal_approx(field.acceleration_g(), full), "full in the hold")
		field.step(0.85)
		assert_true(is_equal_approx(field.acceleration_g(), full * 0.5), "half way down the ramp")
		field.step(0.2)
		assert_true(not field.is_gusting(), "over after 2.0 s")
		assert_eq(field.acceleration_g(), 0.0, "no push after the gust (no pull back)")
	var left: CurrentField = _field({"strength": 2, "interval_s": 20, "pattern": [1, -1]})
	left.start_warning(1)
	left.step(3.0)
	assert_true(left.acceleration_g() < 0.0, "grid gust 1 pushes left")
	return true


## M3-AC-29: the loss timer is frozen (not reset) during a gust and 1.5 s
## after; the arrow alone does not freeze it.
func test_loss_freeze_and_grace() -> bool:
	var balance: Balance = Balance.load_default()
	assert_eq(balance.get_float("current_settle_grace_s"), 1.5, "grace 1.5 s")
	var field: CurrentField = _field({"strength": 1, "interval_s": 20})
	field.start_warning(0)
	assert_true(not field.freezes_loss(), "the arrow does not freeze the timer")
	field.step(2.0)
	assert_true(field.freezes_loss(), "the gust freezes it")
	field.step(2.0)
	assert_true(not field.is_gusting() and field.freezes_loss(), "the grace after the gust freezes it")
	field.step(1.4)
	assert_true(field.freezes_loss(), "still frozen at 1.4 s of grace")
	field.step(0.11)
	assert_true(not field.freezes_loss(), "free after 1.5 s of grace")
	var loss: LossTracker = LossTracker.new(balance)
	loss.step(0.5, true)
	assert_true(is_equal_approx(loss.timer, 0.5), "timer 0.5")
	assert_true(not loss.step(5.0, true, true), "no loss while frozen")
	assert_true(is_equal_approx(loss.timer, 0.5), "frozen: does not advance")
	loss.step(0.5, false, true)
	assert_true(is_equal_approx(loss.timer, 0.5), "frozen: not reset either")
	loss.step(0.25, true)
	assert_true(is_equal_approx(loss.timer, 0.75), "resumes from its value")
	return true


# --- In the game scene ---------------------------------------------------------

## M3-AC-25, M3-AC-27, M3-AC-30: `4-1` in the game: the arrow at 10 s of level
## time (after the opening), the gust at 12 s for 2.0 s, the next arrow at 30 s
## pointing left; the waiting piece never moves in a gust.
func test_level_4_1_timing() -> bool:
	var game: Node2D = await _boot()
	var warnings: Array = []
	var starts: Array[float] = []
	var ends: Array[float] = []
	game.current_warning.connect(func(d: int, s: int, sec: float) -> void: warnings.append([game.level_time, d, s, sec]))
	game.current_gust_started.connect(func(_d: int, _s: int) -> void: starts.append(game.level_time))
	game.current_gust_ended.connect(func() -> void: ends.append(game.level_time))
	assert_true(await _start_level(game, "4-1"), "4-1 starts")
	assert_true(game.current.enabled, "4-1 has a current")
	await _drop_opening(game)
	game.level_time = 9.8
	await _wait_until(func() -> bool: return not warnings.is_empty(), 60)
	var tick: float = _tick()
	assert_eq(warnings.size(), 1, "one arrow")
	if warnings.size() == 1:
		assert_true(_near(float(warnings[0][0]), 10.0, tick), "the arrow at 10 s (%.3f)" % float(warnings[0][0]))
		assert_eq(warnings[0].slice(1), [1, 1, 2.0], "right, strength 1, 2.0 s")
	await _wait_until(func() -> bool: return not starts.is_empty(), 200)
	var held: Piece = game._held
	var held_at: Vector2 = held.position if held != null else Vector2.ZERO
	assert_eq(starts.size(), 1, "the gust starts")
	if starts.size() == 1:
		assert_true(_near(starts[0], 12.0, 2.0 * tick), "the gust at 12 s (%.3f)" % starts[0])
	await _wait_until(func() -> bool: return not ends.is_empty(), 200)
	if starts.size() == 1 and ends.size() == 1:
		assert_true(_near(ends[0] - starts[0], 2.0, tick), "the gust lasts 2.0 s")
	if held != null and is_instance_valid(held) and held == game._held:
		assert_eq(held.position, held_at, "the waiting piece never moves")
		assert_eq(held.constant_force, Vector2.ZERO, "no push on the waiting piece")
	game.level_time = 29.8
	await _wait_until(func() -> bool: return warnings.size() >= 2, 60)
	assert_eq(warnings.size(), 2, "the second arrow")
	if warnings.size() == 2:
		assert_true(_near(float(warnings[1][0]), 30.0, tick), "every 20 s")
		assert_eq(int(warnings[1][1]), -1, "then left")
	await _shut_down(game)
	return true


## M3-AC-25, 5.4: no arrow before the 3 opening pieces are dropped, none
## after the last drop of the budget.
func test_opening_and_out_of_drops_block() -> bool:
	var game: Node2D = await _boot()
	var warnings: Array[float] = []
	game.current_warning.connect(func(_d: int, _s: int, _sec: float) -> void: warnings.append(game.level_time))
	assert_true(await _start_level(game, "4-1"), "4-1 starts")
	game.level_time = 9.9
	await step_physics(30)
	assert_eq(warnings.size(), 0, "no arrow before the opening pieces")
	await _drop_opening(game)
	await _wait_until(func() -> bool: return not warnings.is_empty(), 60)
	assert_eq(warnings.size(), 1, "the arrow once the opening is dropped")
	if warnings.size() == 1:
		assert_true(warnings[0] > 10.0 and warnings[0] < 16.0, "late, within the deferral limit (%.2f)" % warnings[0])
	assert_true(await _start_level(game, "4-1"), "4-1 again")
	await _drop_opening(game)
	warnings.clear()
	game.level_runner.drops = game.level_runner.drops_max
	game.level_time = 9.9
	await step_physics(30)
	assert_eq(warnings.size(), 0, "no arrow after the last drop")
	await _shut_down(game)
	return true


## M3-AC-26, M3-AC-27, M3-AC-28: in a gust a free plankton on the floor and a
## Pearl are pushed the arrow's way; a falling piece keeps the tapped x until
## its first contact; a Jellyfish and a lifted piece are not pushed; after the
## gust nothing pulls the plankton back.
func test_push_and_immune_pieces() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "4-1"), "4-1 starts")
	await _drop_opening(game)
	game.level_time = 0.0
	# A tap during a gust, in an empty pool: the piece falls straight at the
	# tapped x until its first contact.
	_force_gust(game, {"strength": 3, "interval_s": 20, "pattern": [1]})
	await step_physics(20)
	assert_true(game.current.is_gusting(), "gusting")
	await _wait_until(func() -> bool: return game._held != null, 60)
	var falling: Piece = game._held
	_tap(game, 30.0)
	var tapped_x: float = _x_units(game, falling) if falling != null else 30.0
	var straight: bool = true
	var free_frames: int = 0
	while falling != null and is_instance_valid(falling) and not falling.has_landed and free_frames < 120:
		if absf(_x_units(game, falling) - tapped_x) > 0.01 or falling.constant_force != Vector2.ZERO:
			straight = false
		await step_physics(1)
		free_frames += 1
	assert_true(free_frames > 0, "the dropped piece fell for some frames")
	assert_true(straight, "a falling piece is not pushed before its first contact")
	game._cancel_events()
	_clear_pool(game)
	# The pieces spread so none reaches another in one gust of strength 1.
	var plankton: Piece = _place(game, 1, 10.0)
	var pearl: Piece = _place(game, SpecialPieces.PEARL, 50.0)
	var jelly: Piece = _place(game, SpecialPieces.JELLYFISH, 92.0)
	var lifted: Piece = _place(game, 2, 30.0, 60.0)
	await step_physics(20)
	jelly.stick()
	lifted.lift()
	var plankton_x: float = _x_units(game, plankton)
	var jelly_at: Vector2 = jelly.position
	var lifted_x: float = lifted.position.x
	_force_gust(game, {"strength": 1, "interval_s": 20, "pattern": [1]})
	await step_physics(30)
	var gravity: float = float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)) * game.balance.get_float("gravity_scale")
	if game.current.is_gusting() and is_equal_approx(game.current.ramp(), 1.0):
		assert_true(is_equal_approx(plankton.constant_force.x / plankton.mass, 0.10 * gravity), "plankton pushed at 0.10 g")
	assert_true(plankton.constant_force.x > 0.0 or not game.current.is_gusting(), "plankton pushed right")
	assert_true(pearl.constant_force.x > 0.0 or not game.current.is_gusting(), "Pearl pushed right")
	assert_eq(jelly.constant_force, Vector2.ZERO, "no push on the Jellyfish")
	assert_eq(lifted.constant_force, Vector2.ZERO, "no push on a lifted piece")
	if game._held != null:
		assert_eq(game._held.constant_force, Vector2.ZERO, "no push on the waiting piece")
	await _wait_until(func() -> bool: return not game.current.is_gusting(), 200)
	await step_physics(1)
	var end_x: float = _x_units(game, plankton)
	assert_true(end_x > plankton_x + 0.5, "the plankton moved right (%.2f -> %.2f)" % [plankton_x, end_x])
	assert_eq(plankton.constant_force, Vector2.ZERO, "the push ends with the gust")
	assert_eq(jelly.position, jelly_at, "the Jellyfish did not move")
	assert_true(is_equal_approx(lifted.position.x, lifted_x), "the lifted piece rose straight")
	await step_physics(30)
	assert_true(_x_units(game, plankton) >= end_x - 0.05, "not pulled back after the gust")
	await _shut_down(game)
	return true


## M3-AC-26: a plankton at rest on the floor goes further at strength 3 than
## 2 than 1.
func test_stronger_pushes_further() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "4-1"), "4-1 starts")
	await _drop_opening(game)
	var moved: Array[float] = []
	for strength: int in [1, 2, 3]:
		game.level_time = 0.0
		_clear_pool(game)
		var plankton: Piece = _place(game, 1, 10.0)
		await step_physics(15)
		var from: float = _x_units(game, plankton)
		_force_gust(game, {"strength": strength, "interval_s": 20, "pattern": [1]})
		await _wait_until(func() -> bool: return not game.current.is_gusting() and not game.current.is_warning(), 200)
		moved.append(_x_units(game, plankton) - from)
	assert_true(moved[0] > 0.0, "strength 1 moves it right (%.2f)" % moved[0])
	assert_true(moved[1] > moved[0], "2 further than 1 (%.2f > %.2f)" % [moved[1], moved[0]])
	assert_true(moved[2] > moved[1], "3 further than 2 (%.2f > %.2f)" % [moved[2], moved[1]])
	await _shut_down(game)
	return true


## M3-AC-29 in the game: with a settled piece over the line the loss timer
## stops at the gust's start, holds through the gust and 1.5 s after, is not
## reset, then resumes from its value.
func test_loss_timer_frozen_in_game() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "4-1"), "4-1 starts")
	await _drop_opening(game)
	game.level_time = 0.0
	# A stuck Jellyfish above the line: still, counted, not pushed.
	var jelly: Piece = _place(game, SpecialPieces.JELLYFISH, 50.0, game.line_height + 10.0)
	jelly.stick()
	await step_physics(12)
	assert_true(game.loss.timer > 0.1, "the timer runs with a piece over the line")
	_force_gust(game, {"strength": 2, "interval_s": 20})
	await step_physics(2)
	var held_value: float = game.loss.timer
	await step_physics(60)
	assert_true(game.current.is_gusting(), "still gusting")
	assert_eq(game.loss.timer, held_value, "frozen in the gust")
	await _wait_until(func() -> bool: return not game.current.is_gusting(), 120)
	await step_physics(60)
	assert_eq(game.loss.timer, held_value, "frozen in the grace (not reset)")
	await _wait_until(func() -> bool: return not game.current.freezes_loss(), 60)
	await step_physics(6)
	assert_true(game.loss.timer > held_value, "resumes after the grace")
	assert_true(game.loss.timer < held_value + 0.2, "from its value")
	await _shut_down(game)
	return true


## The sideways velocity a free piece gains in 12 ticks in the air during
## the hold of a gust of `data` (or with no gust when `data` is empty).
func _air_vx(game: Node2D, data: Dictionary) -> float:
	_clear_pool(game)
	game.level_time = 0.0
	if not data.is_empty():
		_force_gust(game, data)
		await step_physics(24)
	var piece: Piece = _place(game, 1, 50.0, 80.0)
	piece.has_landed = true
	await step_physics(12)
	var vx: float = game.layout.units(piece.linear_velocity.x)
	game._cancel_events()
	_clear_pool(game)
	return vx


## M3-AC-32: Tilt at full (0.35 g) against strength 3 (0.28 g) leaves 0.07 g;
## the same way the two add.
func test_tilt_sum() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "4-1"), "4-1 starts")
	await _drop_opening(game)
	var tilt_max: float = game.balance.get_float("tilt_max_lateral_g")
	game._set_lateral(tilt_max)
	var tilt_only: float = await _air_vx(game, {})
	var against: float = await _air_vx(game, {"strength": 3, "interval_s": 20, "pattern": [-1]})
	var along: float = await _air_vx(game, {"strength": 3, "interval_s": 20, "pattern": [1]})
	game._set_lateral(0.0)
	assert_true(tilt_only > 0.0, "the tilt pushes right")
	var ratio_against: float = against / tilt_only
	var ratio_along: float = along / tilt_only
	assert_true(absf(ratio_against - (tilt_max - 0.28) / tilt_max) < 0.05, "against: net 0.07 g (ratio %.3f)" % ratio_against)
	assert_true(absf(ratio_along - (tilt_max + 0.28) / tilt_max) < 0.05, "along: 0.63 g (ratio %.3f)" % ratio_along)
	await _shut_down(game)
	return true


## M3-AC-30: Pause freezes the level clock and the arrow's countdown; after
## Resume the gust starts with its full 2.0 s of arrow behind it.
func test_pause_freezes_the_arrow() -> bool:
	var game: Node2D = await _boot()
	var warn_at: Array[float] = []
	var gust_at: Array[float] = []
	game.current_warning.connect(func(_d: int, _s: int, _sec: float) -> void: warn_at.append(game.level_time))
	game.current_gust_started.connect(func(_d: int, _s: int) -> void: gust_at.append(game.level_time))
	assert_true(await _start_level(game, "4-1"), "4-1 starts")
	await _drop_opening(game)
	game.level_time = 9.9
	await _wait_until(func() -> bool: return not warn_at.is_empty(), 60)
	await step_physics(30)
	game._set_paused(true)
	var left: float = game.current.warning_left
	var clock: float = game.level_time
	await step_physics(90)
	assert_eq(game.current.warning_left, left, "the arrow's countdown is frozen")
	assert_eq(game.level_time, clock, "the level clock is frozen")
	assert_true(gust_at.is_empty(), "no gust in Pause")
	game._set_paused(false)
	await _wait_until(func() -> bool: return not gust_at.is_empty(), 200)
	if warn_at.size() == 1 and gust_at.size() == 1:
		assert_true(_near(gust_at[0] - warn_at[0], 2.0, _tick()), "the full 2.0 s of arrow in level time")
	await _shut_down(game)
	return true


## M3-AC-31: the blue whale celebration cancels an active gust (its push
## too); the schedule goes on after it on the level clock.
func test_whale_cancels_the_gust() -> bool:
	var game: Node2D = await _boot()
	var cancelled: Array[int] = [0]
	var warnings: Array[float] = []
	game.current_cancelled.connect(func() -> void: cancelled[0] += 1)
	game.current_warning.connect(func(_d: int, _s: int, _sec: float) -> void: warnings.append(game.level_time))
	assert_true(await _start_level(game, "4-1"), "4-1 starts")
	await _drop_opening(game)
	var plankton: Piece = _place(game, 1, 20.0)
	game.level_time = 9.9
	await _wait_until(func() -> bool: return game.current.is_gusting(), 200)
	await step_physics(5)
	assert_true(plankton.constant_force.x > 0.0, "pushed in the gust")
	game._start_whale_clear()
	assert_eq(cancelled[0], 1, "current_cancelled once")
	assert_true(not game.current.is_gusting() and not game.current.is_warning(), "the gust is cut")
	assert_true(not game.current.freezes_loss(), "no grace after a cut gust")
	if is_instance_valid(plankton):
		assert_eq(plankton.constant_force, Vector2.ZERO, "its push is gone")
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING, 200)
	assert_eq(game.state, game.State.PLAYING, "back in play")
	game.level_time = 29.9
	await _wait_until(func() -> bool: return warnings.size() >= 2, 60)
	assert_eq(warnings.size(), 2, "the schedule goes on")
	if warnings.size() == 2:
		assert_true(_near(warnings[1], 30.0, _tick()), "on the grid at 30 s")
	await _shut_down(game)
	return true


## The endless game has no current: nothing scheduled, no signal, no push,
## also right after a level with one.
func test_endless_untouched() -> bool:
	var game: Node2D = await _boot()
	var signals: Array[int] = [0]
	game.current_warning.connect(func(_d: int, _s: int, _sec: float) -> void: signals[0] += 1)
	game.current_gust_started.connect(func(_d: int, _s: int) -> void: signals[0] += 1)
	assert_true(await _start_level(game, "4-1"), "4-1 starts")
	game.prepare_game()
	game.begin_play()
	await step_physics(1)
	assert_true(not game.in_level_mode(), "endless")
	assert_true(not game.current.enabled, "no current in the endless game")
	assert_true(not game.events.has_kind(CurrentField.KIND), "nothing scheduled")
	await _drop_opening(game)
	var plankton: Piece = _place(game, 1, 20.0)
	game.level_time = 20.0
	await step_physics(60)
	assert_eq(signals[0], 0, "no current signal")
	assert_eq(plankton.constant_force, Vector2.ZERO, "no push")
	assert_true(not game.current.freezes_loss(), "the loss rule is unchanged")
	await _shut_down(game)
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
