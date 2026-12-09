extends TestCase
## E5 Slack water (m5-design.md 4, 5.1, 5.2, 11 M5-AC-23 to 28, 31 to 33;
## SOU-184): the grid and the 2.0 s telegraph, the 10.0 s effect on the level
## clock, the 12.0 s quiet window that skips (never defers) gust and visit
## slots, the hazard in progress finished first, the gap after the window,
## a bloom glow inside a slack, the tide held with no jump, Pause and the
## whale, and levels with no slack left alone. No visuals are checked here
## (the chip and the flat surface are M5-11). Every wait is bounded.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const MAX_FRAMES: int = 600
## Float slack on level-time comparisons.
const EPS: float = 0.001

var _progress_path: String = "user://test_slack_progress_%d.cfg" % OS.get_process_id()
var _log_path: String = "user://test_slack_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_slack_best_%d.cfg" % OS.get_process_id()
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


func _slack(data: Variant) -> SlackEvent:
	var slack: SlackEvent = SlackEvent.new(Balance.load_default())
	slack.configure(data)
	return slack


## Steps `scheduler` from level time 0 to `until` at 60 Hz with the slack (and
## an optional bloom) as the game does; every other kind is treated as a
## telegraph that happened. Returns every start as [kind, level time], plus
## the slack effect starts and ends as ["slack_effect" / "slack_end", time].
func _run(scheduler: EventScheduler, slack: SlackEvent, until: float, bloom: BloomEvent = null) -> Array:
	var record: Array = []
	var now: Array[float] = [0.0]
	slack.slack_started.connect(func(_s: float) -> void: record.append(["slack_effect", now[0]]))
	slack.slack_ended.connect(func() -> void: record.append(["slack_end", now[0]]))
	var dt: float = 1.0 / 60.0
	for index: int in int(until / dt):
		now[0] = float(index + 1) * dt
		slack.step(dt)
		if bloom != null:
			bloom.step(dt)
		var started: Dictionary = scheduler.step(now[0])
		if started.is_empty():
			continue
		record.append([started["kind"], now[0]])
		if started["kind"] == SlackEvent.KIND:
			slack.start_warning()
		elif started["kind"] == BloomEvent.KIND and bloom != null:
			bloom.start_warning()
	return record


static func _times(record: Array, kind: String) -> Array[float]:
	var result: Array[float] = []
	for item: Array in record:
		if item[0] == kind:
			result.append(float(item[1]))
	return result


# --- Event and scheduler (no scene) ------------------------------------------

## M5-AC-23: the tunables of 9.1; `8-1`'s slack (24 / 45): telegraphs at 22,
## 67, 112, effects at 24, 69, 114 lasting 10.0 s; the scheduler holds a
## 12.0 s quiet window from each telegraph.
func test_grid_telegraph_and_effect() -> bool:
	var balance: Balance = Balance.load_default()
	assert_eq(balance.get_float("slack_warn_s"), 2.0, "telegraph 2.0 s")
	assert_eq(balance.get_float("slack_duration_s"), 10.0, "effect 10.0 s")
	assert_eq(balance.get_float("slack_end_warn_s"), 1.0, "end blink 1.0 s")
	var slack: SlackEvent = _slack({"first_s": 24, "interval_s": 45})
	assert_true(slack.enabled, "a slack row turns it on")
	var scheduler: EventScheduler = EventScheduler.new(balance)
	slack.schedule_on(scheduler)
	var record: Array = _run(scheduler, slack, 125.0)
	var tick: float = 1.0 / 60.0
	var telegraphs: Array[float] = _times(record,SlackEvent.KIND)
	var effects: Array[float] = _times(record,"slack_effect")
	var ends: Array[float] = _times(record,"slack_end")
	assert_eq(telegraphs.size(), 3, "three telegraphs in 125 s")
	assert_eq(effects.size(), 3, "three effects")
	for k: int in mini(telegraphs.size(), 3):
		assert_true(_near(telegraphs[k], 22.0 + 45.0 * k, tick), "telegraph %d at %.0f s (%.3f)" % [k, 22.0 + 45.0 * k, telegraphs[k]])
	for k: int in mini(effects.size(), 3):
		assert_true(_near(effects[k], 24.0 + 45.0 * k, 2.0 * tick), "effect %d at %.0f s" % [k, 24.0 + 45.0 * k])
	for k: int in mini(ends.size(), effects.size()):
		assert_true(absf(ends[k] - effects[k] - 10.0) <= tick + EPS, "effect %d lasts 10.0 s, to the tick (%.3f)" % [k, ends[k] - effects[k]])
	assert_true(_near(scheduler.quiet_until - scheduler.quiet_from, 12.0, 0.0), "the quiet window is 12.0 s")
	assert_true(not scheduler.is_busy(), "the slack does not take the single slot")
	assert_eq(slack.slacks, 3, "three slacks counted")
	assert_true(not _slack(null).enabled, "null: no slack")
	return true


## M5-AC-25, 5.2: `8-1`'s gust (every 18 s from 12 s, arrows at 10, 28, 46)
## and slack (window 22 to 34): the arrow due at 28 is skipped and counted,
## never shown after; the next comes on the grid at 46.
func test_hazard_slots_inside_are_skipped() -> bool:
	var balance: Balance = Balance.load_default()
	var scheduler: EventScheduler = EventScheduler.new(balance)
	var field: CurrentField = CurrentField.new(balance)
	field.configure({"strength": 2, "interval_s": 18, "first_s": 12})
	field.schedule_on(scheduler)
	var slack: SlackEvent = _slack({"first_s": 24, "interval_s": 45})
	slack.schedule_on(scheduler)
	var record: Array = _run(scheduler, slack, 50.0)
	var tick: float = 1.0 / 60.0
	var arrows: Array[float] = _times(record,CurrentField.KIND)
	assert_eq(arrows.size(), 2, "two arrows: 10 s and 46 s")
	if arrows.size() == 2:
		assert_true(_near(arrows[0], 10.0, tick), "the first at 10 s")
		assert_true(_near(arrows[1], 46.0, tick), "the next on the grid at 46 s (%.3f)" % arrows[1])
	for at: float in arrows:
		assert_true(at < 22.0 or at >= 35.0, "no arrow in the slack or its gap (%.2f)" % at)
	assert_eq(scheduler.skipped.get(CurrentField.KIND, 0), 1, "the 28 s slot is skipped")
	assert_eq(scheduler.skipped_total(), 1, "events_skipped counts it")
	return true


## M5-AC-25: a hazard in progress when the slack is due finishes first; the
## slack starts when the scheduler is free plus 1.0 s; a hazard due just
## after the window waits the gap; a retry inside the window is dropped.
func test_hazard_in_progress_and_gap() -> bool:
	var balance: Balance = Balance.load_default()
	var scheduler: EventScheduler = EventScheduler.new(balance)
	scheduler.add(CurrentField.KIND, 20.0, 100.0, 4.0)
	var slack: SlackEvent = _slack({"first_s": 24, "interval_s": 45})
	slack.schedule_on(scheduler)
	var record: Array = _run(scheduler, slack, 30.0)
	var telegraphs: Array[float] = _times(record,SlackEvent.KIND)
	assert_eq(telegraphs.size(), 1, "the slack starts")
	if telegraphs.size() == 1:
		assert_true(_near(telegraphs[0], 25.0, 1.0 / 60.0), "after the gust (20 + 4) + 1.0 s (%.3f)" % telegraphs[0])
	# A hazard due 0.5 s after the window starts 1.0 s after it.
	scheduler = EventScheduler.new(balance)
	slack = _slack({"first_s": 22, "interval_s": 100})
	slack.schedule_on(scheduler)
	scheduler.add(SharkEvent.KIND, 32.5, 100.0, 3.95)
	record = _run(scheduler, slack, 40.0)
	var visits: Array[float] = _times(record,SharkEvent.KIND)
	assert_eq(visits.size(), 1, "the visit due after the window starts")
	if visits.size() == 1:
		assert_true(_near(visits[0], 33.0, 1.0 / 60.0), "at the window's end (32) + 1.0 s (%.3f)" % visits[0])
	assert_eq(scheduler.skipped_total(), 0, "nothing skipped")
	# A shark retry that falls inside the window is dropped, not deferred.
	scheduler = EventScheduler.new(balance)
	scheduler.add(SharkEvent.KIND, 18.0, 100.0, 3.95)
	scheduler.add(SlackEvent.KIND, 20.0, 100.0, 12.0, EventScheduler.Role.QUIET)
	assert_eq(scheduler.step(18.0).get("kind", ""), SharkEvent.KIND, "a visit starts")
	scheduler.retry_active(18.0, 6.0)
	assert_eq(scheduler.step(20.0).get("kind", ""), SlackEvent.KIND, "the slack starts (no gap after a retry)")
	scheduler.step(24.0)
	assert_eq(scheduler.next_due(SharkEvent.KIND), 118.0, "the retry at 24 s is dropped")
	assert_eq(scheduler.skipped.get(SharkEvent.KIND, 0), 1, "and counted")
	for now: float in [24.5, 30.0, 33.0, 40.0]:
		assert_true(scheduler.step(now).is_empty(), "no visit after the slack at %.1f s" % now)
	return true


## M5-AC-27, 5.2: `cancel_active` (the whale, a Revive) never ends a slack.
func test_cancel_never_ends_a_slack() -> bool:
	var scheduler: EventScheduler = EventScheduler.new(Balance.load_default())
	_slack({"first_s": 24, "interval_s": 45}).schedule_on(scheduler)
	scheduler.add(CurrentField.KIND, 26.0, 100.0, 4.0)
	assert_eq(scheduler.step(22.0).get("kind", ""), SlackEvent.KIND, "the slack starts")
	scheduler.cancel_active(23.0)
	assert_true(scheduler.is_quiet(23.0), "still quiet after a cancel")
	assert_true(scheduler.step(26.0).is_empty(), "the gust due at 26 s does not start")
	assert_eq(scheduler.skipped.get(CurrentField.KIND, 0), 1, "it is skipped")
	return true


## M5-AC-28, M5-AC-31, 5.2: `8-5`'s whole grid (gusts every 12 s, visits
## every 25 s, bloom 24 / 40, slack 38 / 48) for 200 s: no gust or visit
## starts inside a slack or its 1.0 s gap; every bloom slot due inside a
## slack starts (a slack never skips or defers a bloom); the bloom due at
## 142 s starts on time inside the slack; nothing doubled.
func test_level_8_5_bloom_inside_slack() -> bool:
	var balance: Balance = Balance.load_default()
	var book: LevelBook = LevelBook.load_default(balance)
	var row: Dictionary = book.level("8-5")
	var scheduler: EventScheduler = EventScheduler.new(balance)
	var field: CurrentField = CurrentField.new(balance)
	field.configure(row.get("current"))
	var shark: SharkEvent = SharkEvent.new(balance)
	shark.configure(row.get("shark"))
	var bloom: BloomEvent = BloomEvent.new(balance)
	bloom.configure(row.get("bloom"))
	var slack: SlackEvent = SlackEvent.new(balance)
	slack.configure(row.get("slack"))
	# The game's order.
	field.schedule_on(scheduler)
	shark.schedule_on(scheduler)
	bloom.schedule_on(scheduler)
	slack.schedule_on(scheduler)
	var record: Array = _run(scheduler, slack, 200.0, bloom)
	var tick: float = 1.0 / 60.0
	var windows: Array = []
	for at: float in _times(record,SlackEvent.KIND):
		windows.append([at, at + 12.0])
	assert_true(windows.size() >= 3, "slacks in 200 s (%d)" % windows.size())
	for item: Array in record:
		if item[0] != CurrentField.KIND and item[0] != SharkEvent.KIND:
			continue
		for window: Array in windows:
			assert_true(float(item[1]) < float(window[0]) or float(item[1]) >= float(window[1]) + 1.0 - EPS, "%s at %.2f is outside the slack %.2f to %.2f and its gap" % [item[0], float(item[1]), float(window[0]), float(window[1])])
	var glows: Array[float] = _times(record,BloomEvent.KIND)
	var inside: int = 0
	for window: Array in windows:
		for k: int in 6:
			var due: float = 22.0 + 40.0 * k
			if due < float(window[0]) or due >= float(window[1]):
				continue
			inside += 1
			var started: bool = false
			for at: float in glows:
				if at >= due - EPS and at <= due + balance.get_float("event_defer_max_s"):
					started = true
			assert_true(started, "the bloom due at %.0f s inside the slack %.2f starts" % [due, float(window[0])])
	assert_true(inside >= 1, "a bloom slot falls inside a slack (%d)" % inside)
	var on_time: bool = false
	for at: float in glows:
		if _near(at, 142.0, tick):
			on_time = true
	assert_true(on_time, "the bloom due at 142 s starts on time (%s)" % str(glows))
	for at: float in glows:
		assert_eq(glows.count(at), 1, "no glow doubled")
	return true


# --- In the game scene ---------------------------------------------------------

## M5-AC-23, M5-AC-24: `8-1` in the game: the telegraph at 22 s (the tide
## still moves), the effect at 24 s; during it the limit line and the tide
## clock hold exactly; after it the tide resumes from the same phase with no
## jump.
func test_level_8_1_tide_holds() -> bool:
	var game: Node2D = await _boot()
	var warnings: Array[float] = []
	var starts: Array[float] = []
	var ends: Array[float] = []
	game.slack_warning.connect(func(_s: float) -> void: warnings.append(game.level_time))
	game.slack_started.connect(func(_s: float) -> void: starts.append(game.level_time))
	game.slack_ended.connect(func() -> void: ends.append(game.level_time))
	assert_true(await _start_level(game, "8-1"), "8-1 starts")
	assert_true(game.slack.enabled and not game.bloom.enabled, "8-1 has a slack and no bloom")
	assert_true(game._tide_enabled, "8-1 has a tide")
	await _drop_opening(game)
	game.level_time = 21.8
	await _wait_until(func() -> bool: return not warnings.is_empty(), 60)
	var tick: float = _tick()
	assert_eq(warnings.size(), 1, "the telegraph")
	if warnings.size() == 1:
		assert_true(_near(warnings[0], 22.0, tick), "at 22 s (%.3f)" % warnings[0])
	var tide_at: float = game.tide_time
	await step_physics(10)
	assert_true(game.tide_time > tide_at, "the tide still moves in the telegraph")
	await _wait_until(func() -> bool: return not starts.is_empty(), 200)
	assert_eq(starts.size(), 1, "the effect")
	if starts.size() == 1:
		assert_true(_near(starts[0], 24.0, 2.0 * tick), "at 24 s (%.3f)" % starts[0])
	await step_physics(1)
	var held_time: float = game.tide_time
	var held_height: float = game.line_height
	await step_physics(60)
	assert_eq(game.tide_time, held_time, "the tide clock is frozen")
	assert_true(absf(game.line_height - held_height) <= 0.01, "the limit line holds (%.4f to %.4f)" % [held_height, game.line_height])
	# Skip to the effect's end on its own clock.
	game.slack.effect_left = 0.05
	await _wait_until(func() -> bool: return not ends.is_empty(), 60)
	assert_eq(ends.size(), 1, "the effect ends")
	await step_physics(2)
	assert_true(game.tide_time > held_time and game.tide_time <= held_time + 3.0 * tick + EPS, "the tide resumes from the held phase (%.4f after %.4f)" % [game.tide_time, held_time])
	var speed: float = absf(game.tide.height_at(held_time + tick) - game.tide.height_at(held_time)) / tick
	assert_true(absf(game.line_height - held_height) <= speed * 3.0 * tick + 0.01, "no jump in the line")
	assert_eq(game.m5_log_values()["slacks"], 1, "one slack logged")
	await _shut_down(game)
	return true


## M5-AC-25, M5-AC-26: in `8-1` no gust arrow starts in the slack (its slot is
## skipped and counted), the next comes on the grid; the drop timer and the
## loss rule are not touched by the slack.
func test_level_8_1_no_gust_in_slack() -> bool:
	var game: Node2D = await _boot()
	var arrows: Array[float] = []
	game.current_warning.connect(func(_d: int, _s: int, _sec: float) -> void: arrows.append(game.level_time))
	assert_true(await _start_level(game, "8-1"), "8-1 starts")
	await _drop_opening(game)
	game.level_time = 21.8
	await _wait_until(func() -> bool: return game.slack.is_warning(), 60)
	assert_true(game.events.is_quiet(game.level_time), "the quiet window holds")
	var skipped_before: int = game.events.skipped.get(CurrentField.KIND, 0)
	arrows.clear()
	game.level_time = 27.8
	await step_physics(30)
	assert_eq(arrows.size(), 0, "no arrow in the slack")
	assert_eq(game.events.skipped.get(CurrentField.KIND, 0), skipped_before + 1, "the 28 s slot is skipped")
	assert_eq(game.m5_log_values()["events_skipped"], game.events.skipped_total(), "events_skipped logs every skip")
	game.level_time = 45.8
	await _wait_until(func() -> bool: return not arrows.is_empty(), 60)
	assert_eq(arrows.size(), 1, "the next arrow")
	if arrows.size() == 1:
		assert_true(_near(arrows[0], 46.0, _tick()), "on the grid at 46 s (%.3f)" % arrows[0])
	await _shut_down(game)
	return true


## M5-AC-26: a Timer level keeps its drop timer running in a slack (`8-4`).
func test_drop_timer_runs_in_slack() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "8-4"), "8-4 starts")
	assert_true(game.slack.enabled, "8-4 has a slack")
	await _drop_opening(game)
	game.slack.start_warning()
	game.slack.step(2.0)
	assert_true(game.slack.is_active(), "a slack effect runs")
	await _wait_until(func() -> bool: return game.drop_timer.is_running(), 120)
	assert_true(game.drop_timer.is_running(), "the drop timer runs")
	var left: float = game.drop_timer.remaining
	await step_physics(10)
	assert_true(game.drop_timer.remaining < left, "and counts down in the slack")
	await _shut_down(game)
	return true


## M5-AC-27: Pause freezes the slack; the whale's cancel and a celebration do
## not end it.
func test_pause_and_whale_do_not_cancel() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "8-1"), "8-1 starts")
	await _drop_opening(game)
	game.level_time = 21.8
	await _wait_until(func() -> bool: return game.slack.is_warning(), 60)
	game._set_paused(true)
	var left: float = game.slack.warning_left
	await step_physics(30)
	assert_eq(game.slack.warning_left, left, "Pause freezes the telegraph")
	game._set_paused(false)
	game._cancel_events()
	assert_true(game.slack.is_warning(), "the whale's cancel leaves the telegraph")
	assert_true(game.events.is_quiet(game.level_time), "and the quiet window")
	await _wait_until(func() -> bool: return game.slack.is_active(), 200)
	game._cancel_events()
	assert_true(game.slack.is_active(), "the whale's cancel leaves the effect")
	game.state = game.State.CELEBRATING
	left = game.slack.effect_left
	var tide_at: float = game.tide_time
	await step_physics(30)
	assert_eq(game.slack.effect_left, left, "a celebration freezes the effect")
	game.state = game.State.PLAYING
	await step_physics(2)
	assert_true(game.slack.effect_left < left, "it goes on after")
	assert_eq(game.tide_time, tide_at, "the tide is still held")
	await _shut_down(game)
	return true


## M5-AC-33: a level and the endless game with no slack: none is scheduled
## and the tide moves as before.
func test_no_slack_left_alone() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "6-5"), "6-5 starts")
	assert_true(not game.slack.enabled and not game.bloom.enabled, "6-5 has neither")
	assert_true(not game.events.has_kind(SlackEvent.KIND), "no slack scheduled")
	assert_eq(game.events.quiet_until, -INF, "never quiet")
	var rules: String = str(game.m3_log_values().get("rules", ""))
	assert_true(not rules.split("+").has("slack") and not rules.split("+").has("bloom"), "no new rule words (%s)" % rules)
	if game._tide_enabled:
		var tide_at: float = game.tide_time
		await step_physics(5)
		assert_true(game.tide_time > tide_at, "the tide moves")
	game.prepare_game()
	game.begin_play()
	await step_physics(1)
	assert_true(not game.slack.enabled and not game.events.has_kind(SlackEvent.KIND), "the endless game has none")
	await _shut_down(game)
	return true


## m5 10.1: a slack level logs the word `slack` in `rules`; `8-5` both.
func test_rules_word() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "8-1"), "8-1 starts")
	var rules: PackedStringArray = str(game.m3_log_values().get("rules", "")).split("+")
	assert_true(rules.has("slack") and not rules.has("bloom"), "8-1: slack (%s)" % "+".join(rules))
	assert_true(await _start_level(game, "8-5"), "8-5 starts")
	rules = str(game.m3_log_values().get("rules", "")).split("+")
	assert_true(rules.has("slack") and rules.has("bloom"), "8-5: bloom and slack (%s)" % "+".join(rules))
	await _shut_down(game)
	return true


# --- Sound and world visuals (8.1 to 8.3, M5-AC-23, M5-AC-53) -----------------

## M5-AC-23, 8.1: in `8-1` the telegraph plays `slack_warn` once, the surface
## calms to flat over the 2.0 s, stays flat in the effect while the tide line
## simply stops (no pause mark: Board 2026-12-09), ripples again over the last
## 1.0 s, and the tide moves again after. Restart clears the calm at once.
func test_slack_cue_surface_and_tide_stop() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "8-1"), "8-1 starts")
	await _drop_opening(game)
	var pool: PoolView = game._pool_view
	# Headless runs may read the system Reduce Motion as on; this test checks motion.
	pool.reduce_motion = false
	var line: LimitLineView = game._limit_line
	# Board 2026-12-09: no pause mark (||) on the tide indicator at all.
	assert_true(not line.has_method("set_tide_hold"), "the tide indicator has no pause mark")
	assert_eq(pool.surface_amplitude(), PoolView.WAVE_AMPLITUDE, "the normal ripple before")
	assert_eq(pool.calm_tint_alpha(), 0.0, "no calm wash before")
	game.sound.reset_counts()
	game.level_time = 21.8
	await _wait_until(func() -> bool: return game.slack.is_warning(), 60)
	assert_eq(game.sound.count(SoundStub.CUE_SLACK_WARN), 1, "slack_warn with the telegraph")
	var tide_at: float = game.tide_time
	await step_physics(30)
	assert_true(game.tide_time > tide_at, "the tide still moves in the telegraph")
	var mid: float = pool.calm()
	assert_true(mid > 0.1 and mid < 0.9, "calming over the telegraph (%.3f)" % mid)
	assert_true(pool.calm_tint_alpha() > 0.0 and pool.calm_tint_alpha() < PoolView.CALM_TINT_ALPHA, "the wash fades in over the telegraph (%.3f)" % pool.calm_tint_alpha())
	await _wait_until(func() -> bool: return game.slack.is_active(), 200)
	await step_physics(1)
	assert_eq(pool.surface_amplitude(), 0.0, "flat in the effect")
	assert_true(pool.water_still(), "the surface waves and bubbles stop")
	assert_true(absf(pool.calm_tint_alpha() - PoolView.CALM_TINT_ALPHA) < 0.0001, "the full wash in the effect")
	assert_true(PoolView.CALM_TINT_ALPHA >= 0.15 and PoolView.CALM_TINT_ALPHA <= 0.2, "the wash is 15 to 20 % (Board)")
	var hue: Color = PoolView.CALM_TINT
	assert_true(hue.b >= hue.r and hue.s < 0.2 and hue.v > 0.9, "a light, desaturated blue wash")
	var water_clock: float = pool._water_time
	var held_tide: float = game.tide_time
	await step_physics(20)
	await tree().process_frame
	assert_eq(pool._water_time, water_clock, "the water clock is stopped in the effect")
	assert_eq(game.tide_time, held_tide, "the tide line stops in the effect")
	game.slack.effect_left = 0.5
	await step_physics(1)
	assert_true(pool.calm() < 0.55, "the ripple returns over the last second (%.3f)" % pool.calm())
	await _wait_until(func() -> bool: return not game.slack.is_active(), 60)
	await step_physics(1)
	assert_eq(pool.surface_amplitude(), PoolView.WAVE_AMPLITUDE, "the normal ripple after")
	assert_eq(pool.calm_tint_alpha(), 0.0, "the wash is gone after")
	var after_tide: float = game.tide_time
	await step_physics(2)
	assert_true(game.tide_time > after_tide, "the tide moves again after")
	assert_eq(game.sound.count(SoundStub.CUE_SLACK_WARN), 1, "no sound at the end")
	# A new slack, then Restart: everything back at once.
	game.slack.start_warning()
	game.slack.warning_left = 0.0
	await step_physics(2)
	assert_true(game.slack.holds_tide(), "held again")
	game.restart()
	await step_physics(2)
	assert_eq(pool.calm(), 0.0, "Restart: the ripple back")
	assert_true(not game.slack.holds_tide(), "Restart: the tide is free")
	await _shut_down(game)
	return true


## Board 2026-12-09, item 3: in `8-5` (fast tide) a slack effect stops the tide
## line (no icon), shows the wash, and the water is still.
func test_level_8_5_tide_stops_visibly() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "8-5"), "8-5 starts")
	assert_true(game._tide_enabled, "8-5 has a tide")
	await _drop_opening(game)
	var pool: PoolView = game._pool_view
	pool.reduce_motion = false
	game.slack.start_warning()
	game.slack.warning_left = 0.0
	await step_physics(2)
	assert_true(game.slack.is_active(), "a slack effect runs")
	var held_time: float = game.tide_time
	var held_height: float = game.line_height
	await step_physics(30)
	assert_eq(game.tide_time, held_time, "the tide clock stops")
	assert_true(absf(game.line_height - held_height) <= 0.01, "the tide line stops")
	assert_true(pool.water_still(), "the water is still")
	assert_true(pool.calm_tint_alpha() > 0.15, "the calm wash shows")
	await _shut_down(game)
	return true


## Board 2026-12-09, item 5: with Reduce Motion the calm has no fade; the wash
## is full for the whole telegraph and effect, and gone at once after.
func test_slack_reduce_motion_keeps_the_tint() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "8-1"), "8-1 starts")
	await _drop_opening(game)
	var pool: PoolView = game._pool_view
	pool.reduce_motion = true
	game.slack.start_warning()
	await step_physics(2)
	assert_eq(pool.calm_tint_alpha(), PoolView.CALM_TINT_ALPHA, "Reduce Motion: the full wash from the telegraph's start")
	assert_true(pool.water_still(), "Reduce Motion: the water is still at once")
	game.slack.warning_left = 0.0
	await step_physics(2)
	game.slack.effect_left = 0.4
	await step_physics(2)
	assert_eq(pool.calm_tint_alpha(), PoolView.CALM_TINT_ALPHA, "Reduce Motion: no fade in the last second")
	await _wait_until(func() -> bool: return not game.slack.is_active(), 60)
	await step_physics(1)
	assert_eq(pool.calm_tint_alpha(), 0.0, "Reduce Motion: gone after")
	await _shut_down(game)
	return true


## 4.4: a slack in a level with no tide still calms the surface. Sound off:
## no `slack_warn`.
func test_slack_without_tide_and_sound_off() -> bool:
	var game: Node2D = await _boot()
	assert_true(await _start_level(game, "8-1"), "8-1 starts")
	await _drop_opening(game)
	game._tide_enabled = false
	var settings: SettingsStore = SettingsStore.shared()
	var was_on: bool = settings.sound
	settings.sound = false
	game.sound.reset_counts()
	game.slack.start_warning()
	game.slack.warning_left = 0.0
	await step_physics(2)
	assert_eq(game.sound.count(SoundStub.CUE_SLACK_WARN), 0, "Sound off: no slack_warn")
	assert_eq(game._pool_view.surface_amplitude(), 0.0, "Sound off: the surface still flat")
	settings.sound = was_on
	await _shut_down(game)
	return true
