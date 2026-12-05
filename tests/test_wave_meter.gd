extends TestCase
## M2-02 (SOU-133): the wave meter of m1-design.md section 9 ("Wave meter
## (M2)"). The combo and meter numbers asserted here are typed in from the
## design (1.5 s window, max 40, sizes 1 and 2, 2 points each, 0.8 s sweep), so
## a drifting data file or code that ignores it is caught. The pure logic runs
## on its own `WaveMeter`; the sweep, the freezes and the resets run on the
## live game scene under real physics; the HUD checks run on the main scene at
## the three phone sizes.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const LOG_PATH: String = "user://test_wave_meter_log.csv"
const BEST_PATH: String = "user://test_wave_meter_best.cfg"
const MAX_FRAMES: int = 400
const PHONE_SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]
const VARIANTS: Array[String] = [SettingsStore.VARIANT_NONE, SettingsStore.VARIANT_TILT, SettingsStore.VARIANT_TIDE, SettingsStore.VARIANT_BOTH]

## Design values (section 9).
const COMBO_WINDOW_S: float = 1.5
const METER_MAX: int = 40
const SCORE_PER_PIECE: int = 2
const SWEEP_S: float = 0.8

## A row of pieces on the floor, far enough apart that none touch: size and
## x in pool units from the left wall. Sizes 1 and 2 go, 3 and 5 stay.
const ROW: Array[Vector2] = [Vector2(1, 8), Vector2(3, 24), Vector2(2, 40), Vector2(5, 60), Vector2(2, 80), Vector2(1, 93)]


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for path: String in [LOG_PATH, BEST_PATH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _ticks(seconds: float) -> int:
	return int(ceil(seconds * Engine.physics_ticks_per_second))


func _wait_until(condition: Callable) -> int:
	var frames: int = 0
	while frames < MAX_FRAMES and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


func _boot(variant: String) -> Node2D:
	_remove_files()
	SettingsStore.shared().set_variant(variant)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	tree().root.add_child(game)
	game.playtest_log = PlaytestLog.new(LOG_PATH)
	game.score.path = BEST_PATH
	game.score.load_best()
	game._start_game()
	await step_physics(2)
	return game


func _shut_down(game: Node2D) -> void:
	await step_physics(2)
	tree().paused = false
	Input.action_release("tilt_left")
	Input.action_release("tilt_right")
	tree().root.remove_child(game)
	game.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


## Lays ROW on the floor and lets it settle.
func _lay_row(game: Node2D) -> Array[Piece]:
	var pieces: Array[Piece] = []
	var layout: PoolLayout = game.layout
	for entry: Vector2 in ROW:
		var size: int = int(entry.x)
		var radius: float = game.balance.radius_units(size)
		var at: Vector2 = Vector2(layout.units_to_x(entry.y), layout.height_to_y(radius))
		pieces.append(game._create_pool_piece(size, at, Vector2.ZERO))
	await step_physics(10)
	return pieces


## Fills the meter with nine merges inside one window: 1+2+...+9 = 45, capped at 40.
func _fill(meter: WaveMeter) -> void:
	for _merge: int in 9:
		meter.record_merge()


func _pool_sizes(game: Node2D) -> Array[int]:
	var sizes: Array[int] = []
	for piece: Piece in game._pool_pieces():
		sizes.append(piece.size)
	sizes.sort()
	return sizes


# --- Pure logic --------------------------------------------------------------

func test_the_design_values_are_in_the_data_file() -> bool:
	var balance: Balance = Balance.load_default()
	assert_eq(balance.get_float("combo_window_s"), COMBO_WINDOW_S, "combo_window_s")
	assert_eq(balance.get_int("wave_meter_max"), METER_MAX, "wave_meter_max")
	assert_eq(balance.get_int_array("wave_clears_sizes"), PackedInt32Array([1, 2]), "wave_clears_sizes")
	assert_eq(balance.get_int("wave_score_per_piece"), SCORE_PER_PIECE, "wave_score_per_piece")
	assert_eq(balance.get_float("wave_sweep_s"), SWEEP_S, "wave_sweep_s")
	return true


func test_combo_levels_and_meter_values_for_a_scripted_run_of_merges() -> bool:
	var meter: WaveMeter = WaveMeter.new(Balance.load_default())
	assert_eq(meter.value, 0, "a new meter is empty")
	# [seconds since the previous merge, combo level, meter value after it].
	var script: Array[Vector3] = [
		Vector3(0.0, 1, 1),    # first merge: combo 1
		Vector3(1.0, 2, 3),    # inside the window: combo 2, adds 2
		Vector3(1.4, 3, 6),    # inside: combo 3
		Vector3(1.6, 1, 7),    # outside the window: adds 1, combo back to 1
		Vector3(1.5, 2, 9),    # exactly 1.5 s is inside: combo 2
		Vector3(0.2, 3, 12),
		Vector3(3.0, 1, 13),   # a long gap
		Vector3(0.5, 2, 15),
		Vector3(0.5, 3, 18),
		Vector3(0.5, 4, 22),
		Vector3(0.5, 5, 27),
		Vector3(0.5, 6, 33),
		Vector3(0.5, 7, 40),
		Vector3(0.5, 8, 40),   # 40 + 8 = 48, capped at 40
	]
	for index: int in script.size():
		var row: Vector3 = script[index]
		meter.step(row.x)
		meter.record_merge()
		assert_eq(meter.combo, int(row.y), "merge %d: combo level" % (index + 1))
		assert_eq(meter.value, int(row.z), "merge %d: meter value" % (index + 1))
	assert_true(meter.is_full(), "the meter is full at 40")
	assert_true(meter.is_ready(), "and the Wave button may light")
	return true


func test_a_full_meter_holds_until_tapped_and_never_fires_by_itself() -> bool:
	var meter: WaveMeter = WaveMeter.new(Balance.load_default())
	var requests: Array[int] = [0]
	meter.wave_requested.connect(func() -> void: requests[0] += 1)
	_fill(meter)
	assert_eq(meter.value, METER_MAX, "full")
	for _second: int in 60:
		meter.step(1.0)
	meter.record_merge()
	assert_eq(meter.value, METER_MAX, "a minute later and one more merge: still exactly full")
	assert_true(meter.is_ready(), "still lit")
	assert_eq(requests[0], 0, "no wave was asked for on its own")
	meter.request_wave()
	assert_eq(requests[0], 1, "a tap asks for one wave")
	assert_true(meter.begin_wave(), "the wave starts")
	assert_true(not meter.is_ready(), "the button is not lit while the sweep runs")
	assert_eq(meter.value, METER_MAX, "the meter stays full while the wave sweeps")
	assert_eq(meter.record_merge(), 0, "a merge during the sweep adds nothing")
	meter.finish_wave()
	assert_eq(meter.value, 0, "then it resets")
	meter.record_merge()
	assert_eq(meter.combo, 1, "and the next merge starts a new combo")
	return true


func test_a_frozen_meter_neither_fills_nor_runs_its_clock() -> bool:
	var meter: WaveMeter = WaveMeter.new(Balance.load_default())
	meter.record_merge()
	meter.set_frozen(true)
	var clock: float = meter.clock()
	meter.step(5.0)
	assert_eq(meter.clock(), clock, "the combo window does not run while frozen")
	assert_eq(meter.record_merge(), 0, "a merge adds nothing while frozen")
	assert_eq(meter.value, 1, "the meter is unchanged")
	meter.set_frozen(false)
	meter.step(1.0)
	meter.record_merge()
	assert_eq(meter.combo, 2, "the combo continues after the freeze (1 s of play since the last merge)")
	return true


# --- On the game scene -------------------------------------------------------

func test_real_merges_feed_the_meter_with_their_combo_level() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE)
	var layout: PoolLayout = game.layout
	var radius: float = game.balance.radius_units(1)
	assert_eq(game.wave.value, 0, "a new game starts with an empty meter")
	# Each pair overlaps a little, so the two touch at once (as in test_audio_flow).
	for x_units: float in [20.0, 80.0]:
		var y: float = layout.height_to_y(radius)
		game._create_pool_piece(1, Vector2(layout.units_to_x(x_units - radius + 0.8), y), Vector2.ZERO)
		game._create_pool_piece(1, Vector2(layout.units_to_x(x_units + radius - 0.8), y), Vector2.ZERO)
		var target: int = game.merges + 1
		await _wait_until(func() -> bool: return game.merges >= target)
	assert_eq(game.merges, 2, "two merges")
	assert_eq(game.wave.combo, 2, "the second came within 1.5 s: combo 2")
	assert_eq(game.wave.value, 3, "1 + 2 in the meter")
	await _shut_down(game)
	return true


func test_the_sweep_removes_exactly_plankton_and_shrimp_left_to_right_for_2_each() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE)
	await _lay_row(game)
	var clears: int = 0
	for entry: Vector2 in ROW:
		if int(entry.x) <= 2:
			clears += 1
	assert_eq(_pool_sizes(game), [1, 1, 2, 2, 3, 5], "the row is laid")
	game.wave.request_wave()
	assert_true(not game.is_sweeping(), "a tap with a meter that is not full does nothing")
	_fill(game.wave)
	var score_before: int = game.score.score
	var drops: int = game.drops
	game.sound.reset_counts()
	game.wave.request_wave()
	assert_true(game.is_sweeping(), "a tap on a full meter starts the sweep")
	assert_eq(game.sound.count(SoundStub.CUE_TIDE_TURN), 1 if game.settings.sound else 0, "the tide_turn cue plays for the sweep")
	# Halfway: the front is at the pool's middle; the left ones are gone, the right ones not yet.
	await step_physics(_ticks(SWEEP_S * 0.5))
	var popped_halfway: int = game.wave_pop_xs.size()
	assert_true(popped_halfway >= 2 and popped_halfway < clears, "halfway the left plankton and shrimp are gone, not the right ones (%d)" % popped_halfway)
	# A tap during the sweep drops nothing.
	game.pointer_pressed(Vector2(game.layout.centre_x, game.layout.drop_y))
	game.pointer_released()
	assert_eq(game.drops, drops, "drops are locked during the sweep")
	await step_physics(_ticks(SWEEP_S * 0.5) + 4)
	assert_true(not game.is_sweeping(), "the sweep ends after 0.8 s")
	assert_eq(_pool_sizes(game), [3, 5], "only the crab and the puffer are left")
	assert_eq(game.wave_pop_xs.size(), clears, "every plankton and shrimp was removed once")
	var ordered: Array[float] = game.wave_pop_xs.duplicate()
	ordered.sort()
	assert_eq(game.wave_pop_xs, ordered, "in the order the wave passed them (left to right)")
	assert_eq(game.score.score - score_before, clears * SCORE_PER_PIECE, "2 points each")
	assert_eq(game.merges, 0, "a sweep is no merge")
	assert_eq(game.wave.value, 0, "the meter resets")
	assert_true(not game.wave.frozen, "and is live again")
	if game.settings.sound:
		assert_eq(game.sound.count(SoundStub.CUE_MERGE), clears, "merge's pop for each removed piece")
	# After the sweep a tap drops again.
	await _wait_until(func() -> bool: return game._held != null)
	game.pointer_pressed(Vector2(game.layout.centre_x, game.layout.drop_y))
	game.pointer_released()
	assert_eq(game.drops, drops + 1, "a tap after the sweep drops")
	await _shut_down(game)
	return true


func test_the_meter_does_not_fill_during_the_celebration_and_no_wave_starts() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE)
	game.wave.record_merge()
	game._start_whale_clear()
	assert_eq(game.state, game.State.CELEBRATING, "the celebration runs")
	assert_true(game.wave.frozen, "the meter is frozen")
	var clock: float = game.wave.clock()
	assert_eq(game.wave.record_merge(), 0, "a merge adds nothing")
	await step_physics(10)
	assert_eq(game.wave.value, 1, "the meter did not fill")
	assert_eq(game.wave.clock(), clock, "the combo window did not run")
	_fill(game.wave)
	assert_eq(game.wave.value, 1, "even a burst of merges adds nothing")
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING)
	assert_true(not game.wave.frozen, "after the celebration the meter is live")
	_fill(game.wave)
	game._start_whale_clear()
	game.wave.request_wave()
	assert_true(not game.is_sweeping(), "a full meter cannot sweep during the celebration")
	assert_true(game.wave.is_full(), "and stays full for after it")
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING)
	assert_true(game.wave.is_ready(), "lit again after the celebration")
	await _shut_down(game)
	return true


func test_pause_freezes_the_meter_and_blocks_the_wave() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE)
	_fill(game.wave)
	game._set_paused(true)
	var clock: float = game.wave.clock()
	await step_physics(10)
	assert_eq(game.wave.clock(), clock, "the combo window does not run in Pause")
	game.wave.request_wave()
	assert_true(not game.is_sweeping(), "no wave starts in Pause")
	game._set_paused(false)
	await step_physics(2)
	game.wave.request_wave()
	assert_true(game.is_sweeping(), "after Resume the wave starts")
	# A pause in the middle of the sweep holds it where it is.
	await step_physics(5)
	game._set_paused(true)
	var popped: int = game.wave_pop_xs.size()
	var sweep_time: float = game._sweep_time
	await step_physics(30)
	assert_eq(game._sweep_time, sweep_time, "the sweep holds in Pause")
	assert_eq(game.wave_pop_xs.size(), popped, "nothing pops in Pause")
	game._set_paused(false)
	await _wait_until(func() -> bool: return not game.is_sweeping())
	assert_eq(game.wave.value, 0, "the sweep finishes after Resume and resets the meter")
	await _shut_down(game)
	return true


func test_restart_home_and_the_loss_reset_or_stop_the_meter() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE)
	_fill(game.wave)
	game.restart()
	await step_physics(2)
	assert_eq(game.wave.value, 0, "Restart empties the meter")
	assert_eq(game.wave.combo, 0, "and the combo")
	_fill(game.wave)
	game.wave.request_wave()
	assert_true(game.is_sweeping(), "a sweep runs")
	game.abandon_game()
	assert_true(not game.is_sweeping(), "Home stops it")
	assert_eq(game.wave.value, 0, "Home empties the meter")
	game.wave.request_wave()
	assert_true(not game.is_sweeping(), "no wave on the menu")
	game._start_game()
	await step_physics(2)
	assert_eq(game.wave.value, 0, "a new game starts empty")
	_fill(game.wave)
	game.wave.request_wave()
	await step_physics(3)
	game._start_game_over()
	assert_true(not game.is_sweeping(), "the loss stops the sweep")
	assert_true(game.wave.frozen, "the meter is frozen in the sink")
	assert_eq(game.wave.record_merge(), 0, "and fills no more")
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)
	game.restart()
	await step_physics(2)
	assert_eq(game.wave.value, 0, "Play again starts empty")
	assert_true(not game.wave.frozen, "and live")
	await _shut_down(game)
	return true


func test_the_wave_works_in_every_twist_variant() -> bool:
	for variant: String in VARIANTS:
		var game: Node2D = await _boot(variant)
		await _lay_row(game)
		var score_before: int = game.score.score
		_fill(game.wave)
		game.wave.request_wave()
		assert_true(game.is_sweeping(), "%s: the sweep starts" % variant)
		await _wait_until(func() -> bool: return not game.is_sweeping())
		var sizes: Array[int] = _pool_sizes(game)
		assert_true(not sizes.has(1) and not sizes.has(2), "%s: no plankton or shrimp left (%s)" % [variant, sizes])
		assert_true(sizes.has(3) and sizes.has(5), "%s: the larger pieces stay (%s)" % [variant, sizes])
		assert_eq(game.score.score - score_before, 4 * SCORE_PER_PIECE, "%s: 2 points for each of the 4" % variant)
		assert_eq(game.state, game.State.PLAYING, "%s: still in play" % variant)
		await _shut_down(game)
	return true


# --- On the main scene: HUD -------------------------------------------------

func _touch(viewport: Viewport, at: Vector2, pressed: bool) -> void:
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.position = viewport.get_final_transform() * at
	touch.index = 0
	touch.pressed = pressed
	Input.parse_input_event(touch)
	await tree().process_frame
	await tree().process_frame


func _tap(viewport: Viewport, at: Vector2) -> void:
	await _touch(viewport, at, true)
	await _touch(viewport, at, false)


func _boot_main() -> Node:
	_remove_files()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	await tree().process_frame
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	main.quits_app = false
	tree().root.add_child(main)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	game.playtest_log = PlaytestLog.new(LOG_PATH)
	game.score.path = BEST_PATH
	game.score.load_best()
	ui.show_menu(game.best_score(), false)
	await step_physics(2)
	await _wait_until(func() -> bool: return ui.menu_accepts_input() and not main.transitioning())
	await _tap(game.get_viewport(), ui.menu_screen.play_button().get_global_rect().get_center())
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and game._held != null)
	await tree().process_frame
	return main


func _shut_down_main(main: Node) -> void:
	await step_physics(2)
	tree().paused = false
	tree().root.remove_child(main)
	main.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


func _resize(size: Vector2i) -> void:
	tree().root.size = size
	await step_physics(4)
	await tree().process_frame
	await tree().process_frame


func _control(hud: HudScreen, unique_name: String) -> Control:
	return hud.get_node("%" + unique_name) as Control


## The ring around a waiting clownfish at its warning peak (the widest ring).
func _ring_outer_rect(game: Node2D, piece_size: int) -> Rect2:
	var ring: DropTimerRing = game._timer_ring
	var units: float = game.balance.radius_units(piece_size)
	var peak_width: float = ring.width_for(units) * (1.0 + UiTokens.RING_PULSE_GROW)
	var outline: float = float(UiTokens.RING_OUTLINE) * ring._px_scale
	var centre_radius: float = game.layout.px(units) + ring.gap_for(units) + peak_width * 0.5
	var outer: float = centre_radius + (peak_width + 2.0 * outline) * 0.5
	return Rect2(game.layout.centre_x - outer, game.layout.drop_y - outer, outer * 2.0, outer * 2.0)


## The score label's rectangle grown by the bump around its centre (generous:
## the label is taller than its digits).
func _score_peak_rect(hud: HudScreen) -> Rect2:
	var rect: Rect2 = _control(hud, "ScoreLabel").get_global_rect()
	var pivot: Vector2 = rect.get_center()
	return Rect2(pivot + (rect.position - pivot) * UiMotion.BUMP_PEAK, rect.size * UiMotion.BUMP_PEAK)


func test_the_meter_and_button_clear_the_hud_at_the_three_phone_sizes() -> bool:
	var main: Node = await _boot_main()
	var game: Node2D = main.get_node("Game") as Node2D
	var hud: HudScreen = (main.get_node("Ui") as UiRoot).hud
	var original: Vector2i = tree().root.size
	hud.show_tilt_buttons(true)
	hud.on_score_changed(12345678, 12345678)
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		var screen: Rect2 = game.get_viewport().get_visible_rect()
		var box: Rect2 = hud.wave_box().get_global_rect()
		var button: Rect2 = hud.wave_button().get_global_rect()
		var meter: Rect2 = _control(hud, "WaveMeter").get_global_rect()
		var next: Rect2 = _control(hud, "NextHolder").get_global_rect().merge(_control(hud, "NextTag").get_global_rect())
		var others: Dictionary = {
			"Pause": hud.pause_button().get_global_rect(),
			"Best": _control(hud, "BestPanel").get_global_rect(),
			"Next": next,
			"score": _score_peak_rect(hud),
			"clownfish ring": _ring_outer_rect(game, 4),
			"tilt left": _control(hud, "TiltLeftButton").get_global_rect(),
			"tilt right": _control(hud, "TiltRightButton").get_global_rect(),
		}
		assert_true(box.encloses(button) and box.encloses(meter), "%s: the box holds the meter and the button" % tag)
		for name: String in others:
			var other: Rect2 = others[name]
			assert_true(not box.intersects(other), "%s: the wave box %s clears %s %s" % [tag, box, name, other])
		assert_true(screen.encloses(box), "%s: on screen" % tag)
		assert_true(box.position.y >= next.end.y + 8.0, "%s: under the Next porthole" % tag)
		assert_true(box.get_center().x > screen.get_center().x, "%s: on the right, the thumb's side" % tag)
		var porthole: Rect2 = _control(hud, "NextHolder").get_global_rect()
		assert_true(absf(box.get_center().x - porthole.get_center().x) < 2.0, "%s: centred under the porthole (box %s, porthole %s)" % [tag, box, porthole])
		assert_true(button.size.x >= UiTokens.TOUCH_MIN and button.size.y >= UiTokens.TOUCH_MIN, "%s: the button is at least 48 dp (%s)" % [tag, button.size])
		assert_eq(box.size.x, float(UiTokens.PORTHOLE), "%s: as wide as the porthole" % tag)
		assert_true(meter.size.y <= 48.0, "%s: the meter is slim (%.0f px)" % [tag, meter.size.y])
	tree().root.size = original
	await _shut_down_main(main)
	return true


func test_a_tap_on_the_wave_button_or_meter_drops_nothing_and_a_lit_one_sweeps() -> bool:
	var main: Node = await _boot_main()
	var game: Node2D = main.get_node("Game") as Node2D
	var hud: HudScreen = (main.get_node("Ui") as UiRoot).hud
	var viewport: Viewport = game.get_viewport()
	assert_eq(hud.wave_meter_value(), 0, "the HUD meter starts empty")
	assert_true(not hud.wave_lit(), "the button is not lit")
	game.wave.record_merge()
	assert_eq(hud.wave_meter_value(), 1, "the HUD meter follows the meter")
	var drops: int = game.drops
	for point: Vector2 in [hud.wave_button().get_global_rect().get_center(), _control(hud, "WaveMeter").get_global_rect().get_center()]:
		assert_true(game.control_under(point), "the game sees the wave box as a control at %s" % point)
		await _tap(viewport, point)
		assert_eq(game.drops, drops, "a tap at %s drops nothing (not lit)" % point)
	assert_true(not game.is_sweeping(), "and starts no wave")
	_fill(game.wave)
	assert_true(hud.wave_lit(), "a full meter lights the button")
	assert_eq(hud.wave_meter_value(), METER_MAX, "the HUD meter is full")
	await _wait_until(func() -> bool: return game._held != null)
	await _tap(viewport, hud.wave_button().get_global_rect().get_center())
	assert_eq(game.drops, drops, "a tap on the lit button drops nothing")
	assert_true(game.is_sweeping(), "it starts the wave")
	assert_true(not hud.wave_lit(), "the button goes dark while the wave sweeps")
	await _wait_until(func() -> bool: return not game.is_sweeping())
	await tree().process_frame
	assert_eq(hud.wave_meter_value(), 0, "the HUD meter is empty after the wave")
	assert_true(not hud.wave_lit(), "and the button dark")
	await _shut_down_main(main)
	return true
