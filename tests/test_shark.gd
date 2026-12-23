extends TestCase
## The hungry shark (m3-design.md 5.2, 5.4, 6.1, 13 M3-AC-35 to 42; SOU-164):
## the scheduler's retry and its sharing with the Ocean Current; in the game
## scene, the target rule and the immune pieces, the 3.0 / 0.35 / 0.6 s
## timings, the bite that gives nothing, the denied visit (merge, Pop), no
## target and the retry, the opening rule, Pause, the blue whale cancel, a
## visit that never locks input, the endless game, and the cues. The view is
## checked in `test_shark_view.gd`. Every wait is bounded.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const MAX_FRAMES: int = 600
## Float slack on level-time comparisons.
const EPS: float = 0.001
## A level with a shark and nothing else (every 30 s from 20 s).
const SHARK_LEVEL: String = "2-3"

var _progress_path: String = "user://test_shark_progress_%d.cfg" % OS.get_process_id()
var _log_path: String = "user://test_shark_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_shark_best_%d.cfg" % OS.get_process_id()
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


## Waits until every piece of `pieces` has made its first contact.
func _wait_landed(pieces: Array[Piece]) -> void:
	await _wait_until(func() -> bool:
		for piece: Variant in pieces:
			if is_instance_valid(piece) and not (piece as Piece).has_landed:
				return false
		return true, 120)


## A level with a shark, its opening dropped and the pool empty.
func _shark_game(level_id: String = SHARK_LEVEL) -> Node2D:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, level_id), "%s starts" % level_id)
	await _drop_opening(game)
	_clear_pool(game)
	await step_physics(1)
	return game


func _near(actual: float, expected: float, slack: float) -> bool:
	return actual >= expected - EPS and actual <= expected + slack + EPS


func _shark_logic() -> SharkEvent:
	var shark: SharkEvent = SharkEvent.new(Balance.load_default())
	shark.configure({"interval_s": 30, "first_s": 20})
	return shark


# --- Scheduler (no scene) ----------------------------------------------------

## 5.2 "No eligible piece": the slot is taken back with no gap and the same
## kind tries again 6.0 s later with the same index; the next grid slot
## replaces a pending retry (never doubled).
func test_scheduler_retry() -> bool:
	var scheduler: EventScheduler = EventScheduler.new(Balance.load_default())
	scheduler.add(SharkEvent.KIND, 0.0, 8.0, 3.95)
	var starts: Array = []
	var fail_left: Array[int] = [2]
	var dt: float = 1.0 / 60.0
	for index: int in int(20.0 / dt):
		var now: float = float(index + 1) * dt
		var started: Dictionary = scheduler.step(now)
		if started.is_empty():
			continue
		starts.append([now, int(started["index"])])
		if fail_left[0] > 0:
			fail_left[0] -= 1
			scheduler.retry_active(now, 6.0)
			assert_true(not scheduler.is_busy(), "a retried slot frees the scheduler at once")
	assert_eq(starts.size(), 4, "grid 0, retry at 6, grid 8 (the retry at 12 replaced), grid 16")
	if starts.size() == 4:
		assert_true(_near(starts[0][0], 0.0, dt), "the first slot at 0 s")
		assert_true(_near(starts[1][0], starts[0][0] + 6.0, dt), "retried 6.0 s later")
		assert_eq(starts[1][1], 0, "a retry keeps its slot's index")
		assert_true(_near(starts[2][0], 8.0, dt), "the next grid slot on time")
		assert_eq(starts[2][1], 1, "grid index 1")
		assert_true(_near(starts[3][0], 16.0, dt), "no doubled visit: the retry was dropped")
		assert_eq(starts[3][1], 2, "grid index 2")
	return true


## M3-AC-41: one telegraph at a time with the current (as in 5-3: arrows due
## at 10 + 14k, visits at 20 + 30k): the later one waits for the first's end
## plus 1.0 s, at most 6.0 s; the two never overlap.
func test_scheduler_shares_with_the_current() -> bool:
	var balance: Balance = Balance.load_default()
	var scheduler: EventScheduler = EventScheduler.new(balance)
	var field: CurrentField = CurrentField.new(balance)
	field.configure({"strength": 2, "interval_s": 14, "first_s": 12})
	field.schedule_on(scheduler)
	var shark: SharkEvent = _shark_logic()
	shark.schedule_on(scheduler)
	var starts: Array = []
	var dt: float = 1.0 / 60.0
	for index: int in int(70.0 / dt):
		var now: float = float(index + 1) * dt
		var started: Dictionary = scheduler.step(now)
		if not started.is_empty():
			starts.append([now, String(started["kind"])])
	var length: Dictionary = {CurrentField.KIND: 4.0, SharkEvent.KIND: shark.visit_length()}
	for i: int in range(1, starts.size()):
		var previous_end: float = float(starts[i - 1][0]) + float(length[starts[i - 1][1]])
		assert_true(float(starts[i][0]) >= previous_end + 1.0 - dt, "start %d waits for the end plus the gap" % i)
	var shark_starts: Array[float] = []
	var current_starts: Array[float] = []
	for entry: Array in starts:
		if entry[1] == SharkEvent.KIND:
			shark_starts.append(float(entry[0]))
		else:
			current_starts.append(float(entry[0]))
	assert_true(shark_starts.size() >= 2 and _near(shark_starts[0], 20.0, dt), "the first visit at 20 s")
	assert_true(current_starts.size() >= 2 and _near(current_starts[1], 24.0 + 0.95, dt * 2.0), "the arrow due at 24 s waits until 24.95 s")
	return true


# --- Target rule (game scene) ------------------------------------------------

## M3-AC-36: a plankton, a crab and a puffer nearer the left wall: from the
## left the plankton, from the right the crab, never the puffer. A special,
## a size 5, the waiting piece and a falling piece are never chosen.
func test_target_rule_and_immunities() -> bool:
	var game: Node2D = await _shark_game()
	var puffer: Piece = _place(game, 5, 12.0)
	var plankton: Piece = _place(game, 1, 30.0)
	var crab: Piece = _place(game, 3, 60.0)
	await _wait_landed([puffer, plankton, crab])
	var shark: SharkEvent = game.shark
	assert_eq(shark.pick_target(game._pool_pieces(), SharkEvent.SIDE_LEFT), plankton, "from the left: the plankton")
	assert_eq(shark.pick_target(game._pool_pieces(), SharkEvent.SIDE_RIGHT), crab, "from the right: the crab")
	assert_true(not shark.is_eligible(puffer), "a puffer (size 5) is immune")
	assert_true(not shark.is_eligible(game._held), "the waiting piece is immune")
	var pearl: Piece = _place(game, SpecialPieces.PEARL, 3.0)
	var jelly: Piece = _place(game, SpecialPieces.JELLYFISH, 95.0)
	var falling: Piece = _place(game, 1, 6.0, 60.0)
	await step_physics(1)
	assert_true(not shark.is_eligible(pearl), "a Pearl is immune")
	assert_true(not shark.is_eligible(jelly), "a Jellyfish is immune")
	assert_true(not falling.has_landed and not shark.is_eligible(falling), "a falling piece is immune")
	assert_eq(shark.pick_target(game._all_pieces(), SharkEvent.SIDE_LEFT), plankton, "still the plankton from the left")
	plankton.is_lifted = true
	assert_true(not shark.is_eligible(plankton), "a lifted piece is immune")
	plankton.is_lifted = false
	assert_true(game.merge_rules.try_merge(plankton.get_instance_id(), 1, -1, 1), "a merge claim")
	assert_true(not shark.is_eligible(plankton), "a piece claimed by a merge is immune")
	game.merge_rules.release(plankton.get_instance_id())
	game.merge_rules.release(-1)
	assert_true(shark.is_eligible(plankton), "eligible again")
	await _shut_down(game)
	return true


## 5.2 ties: the same distance to the wall goes to the lower piece, then to
## the lower id.
func test_target_ties() -> bool:
	var balance: Balance = Balance.load_default()
	var layout: PoolLayout = PoolLayout.new(balance, Vector2(1080.0, 1920.0))
	var textures: CreatureTextures = CreatureTextures.new()
	var a: Piece = Piece.create_from_code(1, balance, layout, textures)
	var b: Piece = Piece.create_from_code(2, balance, layout, textures)
	a.position = Vector2(300.0, 1500.0)
	b.position = Vector2(300.0, 1400.0)
	assert_true(SharkEvent._before(a, b, SharkEvent.SIDE_LEFT), "same x: the lower piece first")
	assert_true(not SharkEvent._before(b, a, SharkEvent.SIDE_LEFT), "the higher one after")
	b.position = Vector2(300.0, 1500.0)
	var lower_id: Piece = a if a.get_instance_id() < b.get_instance_id() else b
	var higher_id: Piece = b if lower_id == a else a
	assert_true(SharkEvent._before(lower_id, higher_id, SharkEvent.SIDE_RIGHT), "same place: the lower id first")
	b.position = Vector2(200.0, 1500.0)
	assert_true(SharkEvent._before(b, a, SharkEvent.SIDE_LEFT), "nearer the left wall first")
	assert_true(SharkEvent._before(a, b, SharkEvent.SIDE_RIGHT), "nearer the right wall first")
	a.free()
	b.free()
	return true


# --- A visit in the game -----------------------------------------------------

## M3-AC-35, M3-AC-37: the warning starts at 20 s with `shark_warn` on the
## nearest small piece from the left; at 3.0 s it is removed with
## `shark_gulp`; no score, no coins, no combo, no meter, no book count;
## nothing else is touched; the visit ends 0.6 s after the 0.35 s bite.
func test_visit_timing_and_bite() -> bool:
	var game: Node2D = await _shark_game()
	var plankton: Piece = _place(game, 1, 20.0)
	var crab: Piece = _place(game, 3, 70.0)
	await _wait_landed([plankton, crab])
	var times: Dictionary = {}
	game.shark_warning.connect(func(_t: Piece, side: int, seconds: float) -> void:
		times["warn"] = game.level_time
		times["side"] = side
		times["seconds"] = seconds)
	game.shark_bit.connect(func(_at: Vector2) -> void: times["bite"] = game.level_time)
	game.shark_left.connect(func() -> void: times["left"] = game.level_time)
	game.sound.reset_counts()
	var score: int = game.score.score
	var coins: int = game.economy().coins()
	var meter: int = game.wave.value
	var combo: int = game.wave.combo
	var merges: int = game.merges
	var book: PackedInt32Array = game.economy().store.book_counts.duplicate()
	var goal: int = game.level_goal_value()
	game.level_time = 19.9
	await _wait_until(func() -> bool: return times.has("warn"), 30)
	assert_true(times.has("warn") and _near(float(times["warn"]), 20.0, _tick()), "the warning at 20 s")
	assert_eq(times.get("side", 0), SharkEvent.SIDE_LEFT, "the first visit from the left")
	assert_eq(times.get("seconds", 0.0), 3.0, "a 3.0 s warning")
	assert_eq(game.shark.target(), plankton, "the plankton is marked")
	assert_eq(game.sound.count(SoundStub.CUE_SHARK_WARN), 1, "shark_warn once")
	await _wait_until(func() -> bool: return times.has("bite"), 240)
	assert_true(times.has("bite"), "the bite came")
	if times.has("bite"):
		assert_true(_near(float(times["bite"]) - float(times["warn"]), 3.0, _tick()), "the bite 3.0 s after the warning")
	assert_true(not is_instance_valid(plankton) or plankton.is_queued_for_deletion() or plankton.get_parent() == null, "the plankton is gone")
	assert_true(is_instance_valid(crab) and crab.get_parent() != null, "nothing else is touched")
	assert_eq(game.sound.count(SoundStub.CUE_SHARK_GULP), 1, "shark_gulp once")
	assert_eq(game.sound.count(SoundStub.CUE_MERGE), 0, "no merge sound")
	assert_eq(game.sound.count(SoundStub.CUE_COIN), 0, "no coin sound")
	assert_eq(game.score.score, score, "no score")
	assert_eq(game.economy().coins(), coins, "no coins")
	assert_eq(game.wave.value, meter, "no meter change")
	assert_eq(game.wave.combo, combo, "no combo step")
	assert_eq(game.merges, merges, "no merge")
	assert_eq(game.economy().store.book_counts, book, "no book count")
	assert_eq(game.level_goal_value(), goal, "no goal progress")
	assert_eq(game.shark.bites, 1, "one bite counted")
	await _wait_until(func() -> bool: return times.has("left"), 120)
	assert_true(times.has("left"), "the shark left")
	if times.has("left") and times.has("bite"):
		assert_true(_near(float(times["left"]) - float(times["bite"]), 0.95, _tick() * 2.0), "0.35 s bite then 0.6 s leave")
	assert_true(not game.events.is_busy(), "the scheduler is free")
	await _shut_down(game)
	return true


## M3-AC-38 (Pop) and 6.1: a Pop on the marked piece denies the shark: it
## arrives, finds nothing, leaves in 0.6 s with `ui_tap` at 1.4; nothing is
## removed, no `shark_gulp`; `shark_denied` rises.
func test_pop_denies() -> bool:
	var game: Node2D = await _shark_game()
	var plankton: Piece = _place(game, 1, 20.0)
	var crab: Piece = _place(game, 3, 70.0)
	await _wait_landed([plankton, crab])
	var heard: Dictionary = {}
	game.shark_denied.connect(func(_at: Vector2) -> void:
		heard["cue"] = game.sound.last_cue
		heard["pitch"] = game.sound.last_pitch
		heard["at"] = game.level_time)
	game.shark_left.connect(func() -> void: heard["left"] = game.level_time)
	game.level_time = 19.9
	await _wait_until(func() -> bool: return game.shark.is_warning(), 30)
	assert_eq(game.shark.target(), plankton, "the plankton is marked")
	assert_true(game.is_power_up_target(PowerUps.POP, plankton), "a marked piece is a valid Pop target")
	game.sound.reset_counts()
	game._pop_piece_by_power_up(plankton)
	await step_physics(1)
	assert_eq(game.shark.target(), null, "the marker has nothing to mark")
	await _wait_until(func() -> bool: return heard.has("at"), 240)
	assert_true(heard.has("at"), "denied")
	assert_eq(heard.get("cue", ""), SoundStub.CUE_UI_TAP, "ui_tap")
	assert_true(absf(float(heard.get("pitch", 0.0)) - 1.4) < 0.014, "at pitch 1.4")
	assert_eq(game.sound.count(SoundStub.CUE_SHARK_GULP), 0, "no shark_gulp")
	assert_eq(game.shark.denied, 1, "shark_denied rises")
	assert_eq(game.shark.bites, 0, "no bite")
	assert_true(is_instance_valid(crab) and crab.get_parent() != null, "nothing is removed")
	await _wait_until(func() -> bool: return heard.has("left"), 120)
	if heard.has("left"):
		assert_true(_near(float(heard["left"]) - float(heard["at"]), 0.95, _tick() * 2.0), "it leaves after the arrival and 0.6 s")
	await _shut_down(game)
	return true


## M3-AC-38 (merge): merging the marked piece denies the shark; the new piece
## (a shrimp) is not taken.
func test_merge_denies() -> bool:
	var game: Node2D = await _shark_game()
	var plankton: Piece = _place(game, 1, 20.0)
	await _wait_landed([plankton])
	var denied: Array[int] = [0]
	game.shark_denied.connect(func(_at: Vector2) -> void: denied[0] += 1)
	game.level_time = 19.9
	await _wait_until(func() -> bool: return game.shark.is_warning(), 30)
	assert_eq(game.shark.target(), plankton, "the plankton is marked")
	var partner: Piece = _place(game, 1, game.layout.x_to_units(plankton.position.x), 20.0)
	# Held untyped: the lambda must not capture a freed typed piece.
	var watched: Array = [plankton]
	await _wait_until(func() -> bool: return not is_instance_valid(watched[0]) or (watched[0] as Piece).get_parent() == null, 120)
	assert_true(not is_instance_valid(plankton) or plankton.get_parent() == null, "the pair merged")
	assert_eq(game.merges, 1, "one merge")
	var shrimp: Array[Piece] = []
	for piece: Piece in game._pool_pieces():
		if piece.size == 2:
			shrimp.append(piece)
	await _wait_until(func() -> bool: return denied[0] > 0, 240)
	assert_eq(denied[0], 1, "denied")
	assert_eq(game.shark.bites, 0, "no bite")
	assert_true(not shrimp.is_empty(), "a shrimp was made")
	for piece: Piece in shrimp:
		assert_true(is_instance_valid(piece) and piece.get_parent() != null, "the merged shrimp stays")
	assert_true(not is_instance_valid(partner) or partner.get_parent() == null, "the partner merged too")
	await _shut_down(game)
	return true


## M3-AC-39: with no eligible piece no visit starts and the schedule retries
## after 6.0 s; a piece placed meanwhile is then marked.
func test_no_target_retries() -> bool:
	var game: Node2D = await _shark_game()
	var puffer: Piece = _place(game, 5, 50.0)
	await _wait_landed([puffer])
	var warnings: Array[float] = []
	game.shark_warning.connect(func(_t: Piece, _s: int, _sec: float) -> void: warnings.append(game.level_time))
	game.sound.reset_counts()
	game.level_time = 19.9
	await step_physics(30)
	assert_true(warnings.is_empty(), "no visit without an eligible piece")
	assert_eq(game.shark.no_target, 1, "one empty slot")
	assert_eq(game.shark.visits, 0, "no visit counted")
	assert_eq(game.sound.count(SoundStub.CUE_SHARK_WARN), 0, "no shark_warn")
	assert_true(not game.events.is_busy(), "the scheduler is free")
	assert_true(_near(game.events.next_due(SharkEvent.KIND), 26.0, _tick() * 2.0), "retry at 26 s")
	var plankton: Piece = _place(game, 1, 20.0)
	await _wait_landed([plankton])
	game.level_time = 25.9
	await _wait_until(func() -> bool: return not warnings.is_empty(), 30)
	assert_eq(warnings.size(), 1, "the retry starts a visit")
	if warnings.size() == 1:
		assert_true(_near(warnings[0], 26.0, _tick() * 2.0), "at 26 s")
	assert_eq(game.shark.target(), plankton, "the new plankton is marked")
	await _shut_down(game)
	return true


## 5.4: no telegraph before the opening pieces are dropped.
func test_opening_blocks_the_visit() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, SHARK_LEVEL), "the level starts")
	var plankton: Piece = _place(game, 1, 20.0)
	await _wait_landed([plankton])
	game.level_time = 19.9
	await step_physics(30)
	assert_true(game.drops < 3, "the opening is not dropped")
	assert_true(not game.shark.is_visiting(), "no visit in the opening")
	# The clock is held back while the opening is dropped (that takes real
	# time), so the slot due at 20 s is still within its deferral limit.
	game.level_time = 10.0
	await _drop_opening(game)
	var again: Piece = _place(game, 1, 20.0)
	await _wait_landed([again])
	game.level_time = 21.0
	await _wait_until(func() -> bool: return game.shark.is_visiting(), 120)
	assert_true(game.shark.is_visiting(), "the visit starts once the opening is dropped")
	await _shut_down(game)
	return true


## M3-AC-35: visits alternate the entry wall: left, right, left.
func test_entry_walls_alternate() -> bool:
	var game: Node2D = await _shark_game()
	var left: Piece = _place(game, 1, 15.0)
	var right: Piece = _place(game, 3, 85.0)
	await _wait_landed([left, right])
	var shark: SharkEvent = game.shark
	var sides: Array[int] = []
	var targets: Array = []
	for _visit: int in 3:
		assert_true(shark.start_visit(game._pool_pieces()), "a visit starts")
		sides.append(shark.side)
		targets.append(shark.target())
		shark.cancel()
	assert_eq(sides, [SharkEvent.SIDE_LEFT, SharkEvent.SIDE_RIGHT, SharkEvent.SIDE_LEFT], "left, right, left")
	assert_eq(targets, [left, right, left], "nearest to each entry wall")
	await _shut_down(game)
	return true


## M3-AC-40: a visit never locks input: a tap during the warning drops.
func test_visit_never_locks_input() -> bool:
	var game: Node2D = await _shark_game()
	var plankton: Piece = _place(game, 1, 20.0)
	await _wait_landed([plankton])
	game.level_time = 19.9
	await _wait_until(func() -> bool: return game.shark.is_warning(), 30)
	await _wait_until(func() -> bool: return game._held != null, 120)
	var drops: int = game.drops
	_tap(game, 80.0)
	assert_eq(game.drops, drops + 1, "a tap drops during the warning")
	assert_true(game.shark.is_warning(), "the visit goes on")
	await _shut_down(game)
	return true


## M3-AC-40: a loss in the frame of the bite ends the game before the bite
## (events come after the loss check).
func test_loss_before_the_bite() -> bool:
	var game: Node2D = await _shark_game()
	var plankton: Piece = _place(game, 1, 20.0)
	await _wait_landed([plankton])
	game.level_time = 19.9
	await _wait_until(func() -> bool: return game.shark.is_warning(), 30)
	# A still piece over the line with the loss timer one tick from the end,
	# and the bite due in the same tick.
	var high: Piece = _place(game, 3, 70.0, game.line_height + 20.0)
	high.freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	high.freeze = true
	game.loss.timer = game.loss._grace - 0.0001
	game.shark.phase_time = game.shark.warn_s - 0.0001
	var bites: Array[int] = [0]
	game.shark_bit.connect(func(_at: Vector2) -> void: bites[0] += 1)
	await step_physics(1)
	assert_eq(game.state, game.State.SINKING, "the loss ends the attempt")
	await step_physics(2)
	assert_eq(bites[0], 0, "no bite after the loss")
	assert_true(not game.shark.is_visiting(), "the visit is cut")
	assert_true(is_instance_valid(plankton), "the target was not eaten")
	await _shut_down(game)
	return true


## M3-AC-42: Pause freezes the warning; Resume continues with the full 3.0 s
## of level time behind the bite.
func test_pause_freezes_the_warning() -> bool:
	var game: Node2D = await _shark_game()
	var plankton: Piece = _place(game, 1, 20.0)
	await _wait_landed([plankton])
	var times: Dictionary = {}
	game.shark_warning.connect(func(_t: Piece, _s: int, _sec: float) -> void: times["warn"] = game.level_time)
	game.shark_bit.connect(func(_at: Vector2) -> void: times["bite"] = game.level_time)
	game.level_time = 19.9
	await _wait_until(func() -> bool: return times.has("warn"), 30)
	await step_physics(30)
	game._set_paused(true)
	var into: float = game.shark.phase_time
	await step_physics(240)
	assert_eq(game.shark.phase_time, into, "the warning is frozen in Pause")
	assert_true(not times.has("bite"), "no bite in Pause")
	assert_true(is_instance_valid(plankton) and plankton.get_parent() != null, "the target is still there")
	game._set_paused(false)
	await _wait_until(func() -> bool: return times.has("bite"), 240)
	if times.has("bite"):
		assert_true(_near(float(times["bite"]) - float(times["warn"]), 3.0, _tick()), "the full 3.0 s of warning")
	await _shut_down(game)
	return true


## M3-AC-42, 5.4: the blue whale celebration cancels a visit (its view and a
## sounding `shark_warn`); the target stays; the schedule goes on after.
func test_whale_cancels_the_visit() -> bool:
	var game: Node2D = await _shark_game()
	var plankton: Piece = _place(game, 1, 20.0)
	await _wait_landed([plankton])
	var cancelled: Array[int] = [0]
	var warnings: Array[float] = []
	game.shark_cancelled.connect(func() -> void: cancelled[0] += 1)
	game.shark_warning.connect(func(_t: Piece, _s: int, _sec: float) -> void: warnings.append(game.level_time))
	game.level_time = 19.9
	await _wait_until(func() -> bool: return game.shark.is_warning(), 30)
	game.sound.reset_counts()
	game._start_whale_clear()
	assert_eq(cancelled[0], 1, "shark_cancelled once")
	assert_true(not game.shark.is_visiting(), "the visit is cut")
	assert_true(game.sound.stop_count(SoundStub.CUE_SHARK_WARN) >= 1, "shark_warn is stopped")
	assert_true(not game.events.is_busy(), "the scheduler is free")
	assert_eq(game.shark.bites, 0, "no bite")
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING, 200)
	assert_eq(game.state, game.State.PLAYING, "back in play")
	var again: Piece = _place(game, 1, 20.0)
	await _wait_landed([again])
	game.level_time = 49.9
	await _wait_until(func() -> bool: return warnings.size() >= 2, 30)
	assert_eq(warnings.size(), 2, "the schedule goes on")
	if warnings.size() == 2:
		assert_true(_near(warnings[1], 50.0, _tick()), "on the grid at 50 s")
	await _shut_down(game)
	return true


## M3-AC-41 in the game (5-3, current and shark): a visit and an arrow never
## show together, and neither starts while the other runs.
func test_no_frame_with_arrow_and_marker() -> bool:
	var game: Node2D = await _shark_game("5-3")
	var plankton: Piece = _place(game, 1, 50.0)
	await _wait_landed([plankton])
	game.level_time = 19.9
	var both: Array[int] = [0]
	var shark_seen: Array[int] = [0]
	for _frame: int in 400:
		await step_physics(1)
		if game.state != game.State.PLAYING:
			break
		if game.shark.is_visiting():
			shark_seen[0] += 1
		if game.current_view.is_arrow_visible() and game.shark_view.is_marker_visible():
			both[0] += 1
		if game.current.is_warning() or game.current.is_gusting():
			assert_true(not game.shark.is_visiting(), "no visit during an arrow or a gust")
	assert_true(shark_seen[0] > 0, "the visit ran")
	assert_eq(both[0], 0, "never an arrow and a marker in the same frame")
	await _shut_down(game)
	return true


## 7 and 2.9: the endless game has no shark, also right after a level with one.
func test_endless_has_no_shark() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, SHARK_LEVEL), "the level starts")
	assert_true(game.shark.enabled, "the level has a shark")
	game.prepare_game()
	game.begin_play()
	await step_physics(1)
	assert_true(not game.shark.enabled, "no shark in the endless game")
	assert_true(not game.events.has_kind(SharkEvent.KIND), "nothing scheduled")
	await _drop_opening(game)
	var plankton: Piece = _place(game, 1, 20.0)
	game.level_time = 25.0
	await step_physics(60)
	assert_true(not game.shark.is_visiting(), "no visit")
	assert_true(is_instance_valid(plankton) and plankton.get_parent() != null, "nothing eaten")
	await _shut_down(game)
	return true


## The two cues: registered with 1 voice, loaded from their files, ordinary
## game effects (not taken first, never-taken, ducking or UI cues).
func test_cues_registered() -> bool:
	for cue: String in [SoundStub.CUE_SHARK_WARN, SoundStub.CUE_SHARK_GULP]:
		assert_true(AudioDirector.SHARK_CUES.has(cue), "%s is a shark cue" % cue)
		assert_eq(int(AudioDirector.VOICE_LIMITS.get(cue, 0)), 1, "%s: 1 voice" % cue)
		assert_true(ResourceLoader.exists(AudioDirector.SFX_DIR + cue + ".ogg"), "%s.ogg exists" % cue)
		for list: Array[String] in [AudioDirector.TAKEN_FIRST, AudioDirector.NEVER_TAKEN, AudioDirector.DUCK_CUES, AudioDirector.UI_CUES]:
			assert_true(not list.has(cue), "%s is an ordinary game effect" % cue)
	var director: AudioDirector = tree().root.get_node_or_null("Audio") as AudioDirector
	if director != null:
		assert_not_null(director.stream_for(SoundStub.CUE_SHARK_WARN), "shark_warn is loaded")
		assert_not_null(director.stream_for(SoundStub.CUE_SHARK_GULP), "shark_gulp is loaded")
	assert_eq(SoundStub.SHARK_DENIED_PITCH, 1.4, "denied: ui_tap at 1.4")
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
