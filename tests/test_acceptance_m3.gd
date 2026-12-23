extends TestCase
## M3 acceptance checks that no other test covers (SOU-170, M3-15; the report
## is `docs/qa/m3-acceptance.md`): every one of the 30 levels loads, starts
## and applies the rules of its row in `data/levels.json` (read here straight
## from the file, so the check does not trust the loader it is checking), a
## scripted player can win or fail each level the way its goal says, and a
## greedy bot plays the first tier with real taps. Every save, best score and
## log file is a per-process test file; every wait is bounded.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const LEVELS_PATH: String = "res://data/levels.json"
const MAX_FRAMES: int = 600
## Float slack on level-time comparisons (two ticks).
const EPS: float = 0.04
## Levels the bot plays with real taps (a Make, a Score and the gift level).
const BOT_LEVELS: Array[String] = ["1-1", "1-2", "2-2"]

var _progress_path: String = "user://test_acceptance_m3_progress_%d.cfg" % OS.get_process_id()
var _log_path: String = "user://test_acceptance_m3_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_acceptance_m3_best_%d.cfg" % OS.get_process_id()
var _real_economy: Economy = null


## Long physics runs that step ticks and read the game's state (SOU-253; see
## TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [
		"test_every_level_can_be_won_and_fails_out_of_drops",
		"test_a_greedy_scripted_player_plays_three_levels_with_real_taps",
	]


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


## The rows of `data/levels.json`, read without `LevelBook`.
func _rows() -> Array:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LEVELS_PATH))
	if parsed is Dictionary and (parsed as Dictionary).get("levels") is Array:
		return (parsed as Dictionary)["levels"]
	return []


## An economy on the test file: no coins, no item, every book entry unlocked.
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


func _saved() -> ProgressStore:
	return ProgressStore.load_from(Balance.load_default(), _progress_path)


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


func _held_code(game: Node2D) -> int:
	var held: Piece = game._held
	if held == null:
		return 0
	return held.special if held.is_special() else held.size


func _tap(game: Node2D, x_units: float) -> void:
	var layout: PoolLayout = game.layout
	game.pointer_pressed(Vector2(layout.units_to_x(x_units), layout.floor_y - 1.0), 0)
	game.pointer_released(0)


func _clear_pool(game: Node2D) -> void:
	for piece: Piece in game._pool_pieces():
		game._remove_piece(piece)


## Drops `count` pieces with real taps, each into an empty pool (the dropped
## piece is removed at once). Returns how many were dropped.
func _drop_into_empty_pool(game: Node2D, count: int) -> int:
	var made: int = 0
	for _index: int in count:
		await _wait_until(func() -> bool: return game._held != null or game.state != game.State.PLAYING, 120)
		if game._held == null:
			break
		_tap(game, 50.0)
		_clear_pool(game)
		game._cooldown = 0.0
		made += 1
	return made


func _on_floor(game: Node2D, code: int, x_units: float) -> Piece:
	var radius: float = SpecialPieces.radius_units(code, game.balance) if SpecialPieces.is_special(code) else game.balance.radius_units(code)
	var at: Vector2 = Vector2(game.layout.units_to_x(x_units), game.layout.height_to_y(radius))
	return game._create_pool_piece(code, at, Vector2.ZERO)


func _merge_into(game: Node2D, size: int) -> void:
	var a: Piece = _on_floor(game, size - 1, 15.0)
	var b: Piece = _on_floor(game, size - 1, 85.0)
	game._complete_merge(a, b, size)


## The first `count` pieces to enter a fresh queue of the level (the n-th
## piece to enter is the n-th taken), as queue codes.
func _first_pieces(game: Node2D, count: int) -> Array[int]:
	var queue: PieceQueue = PieceQueue.new(game.balance)
	game.level_runner.configure_queue(queue)
	var codes: Array[int] = []
	for _index: int in count:
		codes.append(queue.take())
	return codes


func _goal_of(row: Dictionary) -> Dictionary:
	return row["goal"] as Dictionary


# --- Tests -------------------------------------------------------------------

## M3-AC-1, 11, 20 to 25, 43 (data side), for all 40 levels: each starts, and
## the game applies exactly the rules of its row (read from the file here):
## goal, drop budget, seed, mix, tide preset (starting at high tide, inside
## 100 to 130), Tilt, drop timer, Current and shark settings, the effective
## variant, gifts at their piece numbers, the hazard cap of its tier. Then the
## events of the row really start on the grid: the Current's first arrow 2.0 s
## before `first_s` with the row's direction and strength, and the shark's
## first visit with a 3.0 s warning from the left; a Timer level's ring
## starts on the fourth piece with the level's seconds.
func test_every_level_loads_starts_and_applies_its_rules() -> bool:
	var rows: Array = _rows()
	# SOU-185 (m5 2.1): was `assert_eq(rows.size(), 30, "the file has 30 levels")`.
	assert_eq(rows.size(), LevelBook.load_default().level_count(), "the file has level_count() levels")
	assert_eq(rows.size(), 40, "40 levels with the M5 data")
	var game: Node2D = await _boot()
	var balance: Balance = game.balance
	var mixes: Dictionary = balance.values["mixes"]
	var presets: Dictionary = balance.values["tide_presets"]
	var strengths: Array = balance.values["current_strength_g"]
	var caps: Array = balance.values["tier_hazard_cap"]
	var opening: int = balance.get_int_array("opening_sequence").size()
	var tiers: Dictionary = {}
	for raw: Variant in rows:
		var row: Dictionary = raw
		var id: String = row["id"]
		tiers[int(row["tier"])] = int(tiers.get(int(row["tier"]), 0)) + 1
		var started: bool = await _start_level(game, id)
		assert_true(started, "%s starts" % id)
		if not started:
			continue
		var runner: LevelRunner = game.level_runner
		var goal: Dictionary = _goal_of(row)
		assert_true(game.in_level_mode() and game.state == game.State.PLAYING, "%s is playing in level mode" % id)
		# Goal and budget.
		assert_eq(runner.goal_type, str(goal["type"]), "%s goal type" % id)
		var goal_number: int = int(goal.get("score", goal.get("size", goal.get("drops", -1))))
		assert_eq(runner.goal_value, goal_number, "%s goal number" % id)
		assert_eq(runner.drops_max, int(row["drops_max"]), "%s drop budget" % id)
		assert_true(runner.drops_max <= 120, "%s budget is at most 120" % id)
		if str(goal["type"]) == "survive":
			assert_eq(int(goal["drops"]), int(row["drops_max"]), "%s Survive: goal drops equal the budget" % id)
		# Seed and mix.
		assert_true(game.queue.is_level_stream(), "%s has a seeded queue" % id)
		var mix: Array = mixes[str(row["mix"])]
		var want_weights: PackedFloat32Array = PackedFloat32Array()
		for weight: Variant in mix:
			want_weights.append(float(weight))
		assert_eq(game.queue.weights(), want_weights, "%s mix %s" % [id, row["mix"]])
		assert_eq(_first_pieces(game, 3), [1, 1, 2] as Array[int], "%s opens 1, 1, 2" % id)
		assert_eq(_first_pieces(game, 30), _first_pieces(game, 30), "%s: the same seed gives the same 30 pieces" % id)
		# Gifts: the n-th piece to enter the queue, never in the opening.
		var pieces: Array[int] = _first_pieces(game, int(row["drops_max"]))
		for gift: Variant in (row["gifts"] as Array):
			var at: int = int((gift as Dictionary)["at"])
			var want_code: int = SpecialPieces.PEARL if str((gift as Dictionary)["piece"]) == "pearl" else SpecialPieces.BUOY
			assert_true(at > opening, "%s gift is after the opening" % id)
			assert_eq(pieces[at - 1], want_code, "%s piece %d is the %s gift" % [id, at, (gift as Dictionary)["piece"]])
		# Tide.
		assert_eq(game._tide_enabled, row["tide"] != null, "%s tide on/off" % id)
		if row["tide"] != null:
			var preset: Dictionary = presets[str(row["tide"])]
			assert_eq(game.tide.low, float(preset["tide_low"]), "%s tide_low" % id)
			assert_eq(game.tide.high, float(preset["tide_high"]), "%s tide_high" % id)
			assert_eq(game.tide.period, float(preset["tide_period_s"]), "%s tide_period_s" % id)
			assert_true(game.tide.low >= 100.0 and game.tide.high <= 130.0, "%s tide stays inside 100 to 130" % id)
			assert_true(absf(game.line_height - game.tide.high) < 0.01, "%s starts at high tide" % id)
			for step_index: int in 24:
				var height: float = game.tide.height_at(float(step_index) * game.tide.period / 24.0)
				assert_true(height >= 100.0 - 0.001 and height <= 130.0 + 0.001, "%s the line never leaves 100 to 130" % id)
		# Tilt.
		assert_eq(game._tilt_enabled, row["tilt"] == true, "%s tilt on/off" % id)
		# Timer.
		var timer_s: float = float(row["drop_timer_s"])
		assert_eq(game.drop_timer.enabled, timer_s > 0.0, "%s timer on/off" % id)
		if timer_s > 0.0:
			assert_eq(game.drop_timer.total, timer_s, "%s timer seconds" % id)
		# Current and shark settings.
		var current: Variant = row["current"]
		assert_eq(game.current.enabled, current != null, "%s current on/off" % id)
		if current != null:
			var data: Dictionary = current
			assert_eq(game.current.strength, int(data["strength"]), "%s current strength" % id)
			assert_true(is_equal_approx(game.current.strength_g, float(strengths[int(data["strength"]) - 1])), "%s current g" % id)
			assert_true(game.current.strength_g <= 0.35, "%s current is no stronger than full tilt" % id)
			assert_eq(game.current.interval_s, float(data["interval_s"]), "%s current interval" % id)
			assert_eq(game.current.first_s, float(data["first_s"]), "%s current first_s" % id)
			assert_eq(game.current.pattern, [1, -1] as Array[int], "%s current pattern" % id)
		var shark: Variant = row["shark"]
		assert_eq(game.shark.enabled, shark != null, "%s shark on/off" % id)
		if shark != null:
			assert_eq(game.shark.interval_s, float((shark as Dictionary)["interval_s"]), "%s shark interval" % id)
			assert_eq(game.shark.first_s, float((shark as Dictionary)["first_s"]), "%s shark first_s" % id)
		# The hazard cap of the tier.
		var hazards: int = int(row["tide"] != null) + int(current != null) + int(shark != null) + int(timer_s > 0.0)
		assert_true(hazards <= int(caps[int(row["tier"]) - 1]), "%s has %d hazards, cap %d" % [id, hazards, int(caps[int(row["tier"]) - 1])])
		# The effective variant.
		var want_variant: String = SettingsStore.VARIANT_NONE
		if row["tide"] != null and row["tilt"] == true:
			want_variant = SettingsStore.VARIANT_BOTH
		elif row["tilt"] == true:
			want_variant = SettingsStore.VARIANT_TILT
		elif row["tide"] != null:
			want_variant = SettingsStore.VARIANT_TIDE
		assert_eq(game.level_variant(), want_variant, "%s effective variant" % id)
		# Opening: three drops, then the timer ring on the fourth piece.
		assert_eq(await _drop_into_empty_pool(game, opening), opening, "%s: the opening drops" % id)
		await _wait_until(func() -> bool: return game._held != null, 120)
		assert_true(game._held != null, "%s: a fourth waiting piece" % id)
		if game._held != null and not game._held.is_special():
			assert_eq(game.drop_timer.is_running(), timer_s > 0.0, "%s: the ring runs on the fourth piece only in a Timer level" % id)
		# The Current's first arrow: 2.0 s before `first_s`, the row's way and strength.
		if current != null:
			var seen: Dictionary = {}
			var on_warning: Callable = func(direction: int, strength: int, seconds: float) -> void:
				if not seen.has("at"):
					seen["at"] = game.level_time
					seen["direction"] = direction
					seen["strength"] = strength
					seen["seconds"] = seconds
			game.current_warning.connect(on_warning)
			var first_s: float = float((current as Dictionary)["first_s"])
			game.level_time = first_s - 2.0 - 0.1
			await _wait_until(func() -> bool: return seen.has("at"), 40)
			game.current_warning.disconnect(on_warning)
			assert_true(seen.has("at"), "%s: the first arrow appears" % id)
			if seen.has("at"):
				assert_true(absf(float(seen["at"]) - (first_s - 2.0)) < EPS, "%s: the first arrow is 2.0 s before %s s (%.3f)" % [id, first_s, seen["at"]])
				assert_eq(int(seen["direction"]), 1, "%s: the first gust pushes right" % id)
				assert_eq(int(seen["strength"]), int((current as Dictionary)["strength"]), "%s: arrow strength" % id)
				assert_eq(float(seen["seconds"]), 2.0, "%s: a 2.0 s arrow" % id)
		# The shark's first visit, from the left, with a 3.0 s warning on a
		# plankton. A level with a Current is restarted first so the Current's
		# slot does not share the clock.
		if shark != null:
			if current != null:
				game.retry_level()
				await step_physics(1)
				await _drop_into_empty_pool(game, opening)
				await _wait_until(func() -> bool: return game._held != null, 120)
			# SOU-184 (m5 5.1): a bloom glow due before the visit holds the
			# scheduler (M5-AC-31), so it is left off the clock here, as the
			# Current is above; test_bloom_event.gd covers that deferral.
			if row.get("bloom") is Dictionary:
				game.events.clear()
				game.shark.schedule_on(game.events)
			_clear_pool(game)
			var plankton: Piece = _on_floor(game, 1, 20.0)
			await _wait_until(func() -> bool: return plankton.has_landed, 120)
			var visit: Dictionary = {}
			var on_visit: Callable = func(target: Piece, side: int, seconds: float) -> void:
				if not visit.has("at"):
					visit["at"] = game.level_time
					visit["target"] = target
					visit["side"] = side
					visit["seconds"] = seconds
			game.shark_warning.connect(on_visit)
			var shark_first: float = float((shark as Dictionary)["first_s"])
			game.level_time = shark_first - 0.1
			await _wait_until(func() -> bool: return visit.has("at"), 40)
			game.shark_warning.disconnect(on_visit)
			assert_true(visit.has("at"), "%s: the first shark visit starts" % id)
			if visit.has("at"):
				assert_true(absf(float(visit["at"]) - shark_first) < EPS, "%s: the visit starts at %s s (%.3f)" % [id, shark_first, visit["at"]])
				assert_eq(int(visit["side"]), SharkEvent.SIDE_LEFT, "%s: the first visit is from the left" % id)
				assert_eq(float(visit["seconds"]), 3.0, "%s: a 3.0 s warning" % id)
				assert_eq(visit["target"], plankton, "%s: the plankton is marked" % id)
		_clear_pool(game)
	# SOU-185 (m5 2.1): was `assert_eq(tiers, {1: 5, ... 6: 5}, "6 tiers of 5")`.
	assert_eq(tiers, {1: 5, 2: 5, 3: 5, 4: 5, 5: 5, 6: 5, 7: 5, 8: 5}, "8 tiers of 5")
	await _shut_down(game)
	return true


## M3-AC-2, 3, 4, 5, 8, 12: every level can be won, the way its goal says, and
## every Make or Score level fails "Out of drops" when the budget is spent
## with the goal unmet. A scripted player: Make: two pieces of size - 1 are
## merged through the game's own merge path; Score: the score is raised by
## the goal through the game's score keeper; Survive: every drop is made
## with a real tap and the end window runs out. The win is saved (three stars,
## the next level open). A Survive level also fails "Pile too high" when the
## loss rule fires inside the end window.
func test_every_level_can_be_won_and_fails_out_of_drops() -> bool:
	var rows: Array = _rows()
	var game: Node2D = await _boot()
	var failed: Array = []
	game.level_failed.connect(func(id: String, reason: String) -> void: failed.append([id, reason]))
	var index: int = 0
	for raw: Variant in rows:
		var row: Dictionary = raw
		var id: String = row["id"]
		index += 1
		var goal: Dictionary = _goal_of(row)
		var kind: String = str(goal["type"])
		var budget: int = int(row["drops_max"])
		assert_true(await _start_level(game, id), "%s starts" % id)
		if kind == "make":
			_merge_into(game, int(goal["size"]))
		elif kind == "score":
			game.score.add(int(goal["score"]))
		else:
			assert_eq(await _drop_into_empty_pool(game, budget), budget, "%s: all %d drops are made" % [id, budget])
			assert_eq(game.level_runner.drops_left(), 0, "%s: the budget is spent" % id)
			assert_true(game._held == null, "%s: no waiting piece after the last drop" % id)
		await _wait_until(func() -> bool: return game.state == game.State.LEVEL_CLEAR, 400)
		assert_eq(game.state, game.State.LEVEL_CLEAR, "%s is won" % id)
		assert_eq(game.level_runner.outcome, LevelRunner.Outcome.WON, "%s outcome won" % id)
		var saved: ProgressStore = _saved()
		assert_eq(saved.stars_mask(id), ProgressStore.STARS_MASK_MAX, "%s three stars saved" % id)
		# SOU-185 (m5 7.2): was `mini(index + 1, 30)`; the cap is level_count().
		assert_eq(saved.unlocked, mini(index + 1, rows.size()), "%s opens the next level" % id)
		await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER, 200)
		assert_true(game.level_over(), "%s waits on its overlay" % id)
		# Out of drops (Make, Score) or a pile loss in the window (Survive).
		failed.clear()
		game.retry_level()
		await step_physics(1)
		assert_eq(game.state, game.State.PLAYING, "%s: Try again plays at once" % id)
		assert_eq(await _drop_into_empty_pool(game, budget), budget, "%s: all %d drops are made again" % [id, budget])
		if kind == "survive":
			game._level_pile_lost = true
			await step_physics(2)
			await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER, 200)
			assert_eq(failed, [[id, game.FAIL_PILE]], "%s: a pile loss in the end window fails" % id)
		else:
			await _wait_until(func() -> bool: return game.level_runner.end_window_running() or game.state != game.State.PLAYING, 60)
			assert_true(game.level_runner.end_window_running() or game.state != game.State.PLAYING, "%s: the end window runs" % id)
			await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER, 600)
			assert_eq(failed, [[id, game.FAIL_OUT_OF_DROPS]], "%s: out of drops fails" % id)
	await _shut_down(game)
	return true


## A greedy scripted player with real taps on 1-1, 1-2 and the gift level 2-2:
## it drops each piece on the lowest resting piece of the same size, otherwise
## beside the pile on its own side (small pieces left, large right). The
## result is not a promise of clearability (a human plays better and worse);
## it shows the levels can be reached with taps and the goal is met in the
## real physics. The result lines are printed for the report.
func test_a_greedy_scripted_player_plays_three_levels_with_real_taps() -> bool:
	var game: Node2D = await _boot()
	var cleared: int = 0
	for id: String in BOT_LEVELS:
		assert_true(await _start_level(game, id), "%s starts" % id)
		var budget: int = game.level_runner.drops_max
		var ticks: int = 0
		var waited: int = 0
		var limit: int = (budget + 6) * 150
		while game.state == game.State.PLAYING and ticks < limit:
			# The bot waits for the pile to settle (or 1.5 s) before it aims.
			if game._held != null and (_settled(game) or waited >= 90):
				_tap(game, _bot_x(game))
				waited = 0
			elif game._held != null:
				waited += 1
			await step_physics(1)
			ticks += 1
		var won: bool = game.level_runner.outcome == LevelRunner.Outcome.WON
		if won:
			cleared += 1
		print("BOT %s: %s, %d of %d drops, score %d, largest made %d, %.0f s of play" % [id, "won" if won else "not won (outcome %d)" % game.level_runner.outcome, game.level_runner.drops, budget, game.level_runner.score, game.level_runner.largest_made, float(ticks) / float(physics_hz())])
		assert_true(game.state != game.State.PLAYING, "%s: the bot's attempt ended (win or fail), no hang" % id)
	print("BOT cleared %d of %d levels" % [cleared, BOT_LEVELS.size()])
	await _shut_down(game)
	return true


## M3-AC-33 and M3-AC-60 (power-up part): in `4-1`, with a gust running, a
## Pop, a Shrink and a Wave now each work and spend one item; each costs
## ★ No power-ups; the gust goes on and the sweep starts.
func test_pop_shrink_and_wave_now_work_during_a_gust() -> bool:
	var game: Node2D = await _boot()
	var store: ProgressStore = game.economy().store
	for kind: String in PowerUps.KINDS:
		store.power_ups[kind] = 2
	assert_true(await _start_level(game, "4-1"), "4-1 starts")
	game.power_ups.refresh_counts()
	await _drop_into_empty_pool(game, 3)
	await _wait_until(func() -> bool: return game._held != null, 120)
	_clear_pool(game)
	game.level_time = 9.9
	await _wait_until(func() -> bool: return game.current.is_gusting(), 400)
	assert_true(game.current.is_gusting(), "a gust is running")
	var crab: Piece = _on_floor(game, 3, 30.0)
	var shrimp: Piece = _on_floor(game, 2, 70.0)
	game.power_ups.tap_slot(PowerUps.POP)
	assert_true(game.power_ups.is_targeting(), "Pop arms in the gust")
	game._power_up_tap(shrimp.position)
	assert_eq(game.economy().owned(PowerUps.POP), 1, "a Pop spends one item")
	assert_true(game.current.is_gusting(), "the gust goes on after the Pop")
	game.power_ups.tap_slot(PowerUps.SHRINK)
	assert_true(game.power_ups.is_targeting(), "Shrink arms in the gust")
	game._power_up_tap(crab.position)
	assert_eq(game.economy().owned(PowerUps.SHRINK), 1, "a Shrink spends one item")
	assert_eq(crab.size, 2, "the crab shrank to a shrimp")
	game.power_ups.tap_slot(PowerUps.WAVE)
	game.power_ups.tap_slot(PowerUps.WAVE)
	assert_true(game.is_sweeping(), "Wave now sweeps in the gust")
	assert_eq(game.economy().owned(PowerUps.WAVE), 1, "a Wave now spends one item")
	assert_true(game.level_runner.power_up_used, "the three cost ★ No power-ups")
	await _shut_down(game)
	return true


## True when every pool piece has landed and moves slowly.
func _settled(game: Node2D) -> bool:
	for piece: Piece in game._pool_pieces():
		if not piece.has_landed or piece.speed_units(game.layout) > 3.0:
			return false
	return true


## Where the bot drops the waiting piece, in pool units.
func _bot_x(game: Node2D) -> float:
	var held: Piece = game._held
	if held.is_special():
		return 50.0
	var best: Piece = null
	for piece: Piece in game._pool_pieces():
		if piece.is_special() or piece.size != held.size or not piece.has_landed:
			continue
		if best == null or piece.position.y > best.position.y:
			best = piece
	if best != null:
		return game.layout.x_to_units(best.position.x)
	return 15.0 if held.size < 3 else 85.0
