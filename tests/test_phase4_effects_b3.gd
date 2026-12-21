extends TestCase
## SOU-252, phase4-effects.md Track B Task B3 (parts 7, 9, 11 and 12; part 15 B17, B18, B23, B24, B26 and the common
## rows B1 to B8 for these effects): the limit line's dashes, band and light-red pulse, the tide indicator and its turn
## accent, the Game Over sink (the pictures, the 3 bubbles each, the wash) and the revive's return, the level clear's
## white rising sparkles, the drop trail and the landing bubbles, and the strips of `tools/render_fx_strip.gd`
## (`--effect=limit`, `tide_turn`, `drop`, `sink`, `level_clear`). Real values, headless.

const StripTool: GDScript = preload("res://tools/render_fx_strip.gd")
const GAME_SCENE: String = "res://scenes/game/game.tscn"
## The strips are written here by the strip test: the project's own cache folder (`.godot/`, never committed).
const STRIP_OUT: String = "res://.godot/fx_strips/SOU-252/"
const EPS: float = 0.01
const MAX_FRAMES: int = 600

var LOG_PATH: String = unique_user_path("test_phase4_effects_b3_log.csv")
var BEST_PATH: String = unique_user_path("test_phase4_effects_b3_best.json")
var PROGRESS_PATH: String = unique_user_path("test_phase4_effects_b3_progress.cfg")
var _real_economy: Economy = null


## None: every test runs at the runner's speed. The timed checks are made at a frame's start (`_frame_start`), where
## the process clock (timers, tweens, effects) has caught up with the ticks counted.
func real_time_tests() -> Array[String]:
	return []


# --- Helpers -----------------------------------------------------------------

func _balance() -> Balance:
	return Balance.load_default()


func _layout() -> PoolLayout:
	return PoolLayout.new(_balance(), Vector2(1080.0, 1920.0))


## A bare Effects node on a 1080 x 1920 layout, in the tree, Classic equipped.
func _effects(still: bool = false) -> Effects:
	var balance: Balance = _balance()
	var effects: Effects = Effects.new()
	tree().root.add_child(effects)
	effects.setup(balance, PoolLayout.new(balance, Vector2(1080.0, 1920.0)))
	effects.set_merge_effect("fx_classic", SkinCatalog.load_default())
	effects.reduce_motion = still
	return effects


func _free_effects(effects: Effects) -> void:
	tree().root.remove_child(effects)
	effects.free()


## A LimitLineView set up on the 1080 x 1920 layout (not in the tree: driven by `_process` by hand).
func _line(still: bool = false) -> LimitLineView:
	var view: LimitLineView = LimitLineView.new()
	view.setup(_layout(), _balance())
	view.reduce_motion = still
	view.set_height(_balance().get_float("limit_line_height"))
	return view


func _tagged(effects: Effects, tag: StringName) -> Array[Sprite2D]:
	var result: Array[Sprite2D] = []
	for sprite: Sprite2D in effects.classic_particles():
		if sprite.has_meta(tag):
			result.append(sprite)
	return result


func _side(sprite: Sprite2D) -> float:
	return float(maxi(sprite.texture.get_width(), sprite.texture.get_height())) * sprite.scale.x


func _remove_files() -> void:
	for path: String in [LOG_PATH, BEST_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		if FileAccess.file_exists(PROGRESS_PATH + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PROGRESS_PATH + suffix))


func _boot(variant: String = SettingsStore.VARIANT_NONE) -> Node2D:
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
	# The system's Reduce Motion may read on in a headless run: set it here.
	game._effects.reduce_motion = false
	game._limit_line.reduce_motion = false
	return game


func _shut_down(game: Node2D) -> void:
	await step_physics(2)
	tree().paused = false
	if _real_economy != null:
		game.power_ups.new_game()
		game.power_ups.economy = _real_economy
		_real_economy = null
	tree().root.remove_child(game)
	game.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


## The first tick of the next frame. The frame before has run its process step (`_process`, timers, tweens) over
## every tick it ran, so the process clock has caught up with the ticks; a timer or tween started here is not
## credited with ticks from before it existed (a frame can run several ticks, and a process-time timer made on a
## later tick of one gets the whole frame).
func _frame_start() -> void:
	await tree().process_frame
	await step_physics(1)


func _wait_until(condition: Callable, limit: int = MAX_FRAMES) -> int:
	var frames: int = 0
	while frames < limit and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


## A piece of `size` resting on the floor at `x_units`.
func _on_floor(game: Node2D, size: int, x_units: float) -> Piece:
	var layout: PoolLayout = game.layout
	return game._create_pool_piece(size, Vector2(layout.units_to_x(x_units), layout.height_to_y(game.balance.radius_units(size))), Vector2.ZERO)


func _small_pile(game: Node2D) -> Array[Piece]:
	var pieces: Array[Piece] = []
	for index: int in 5:
		pieces.append(_on_floor(game, 2 + index, 10.0 + 18.0 * float(index)))
	return pieces


# --- B17: the limit line (part 7.1, 7.2) ---------------------------------------------------------------------------

func test_b17_the_line_is_6_px_dash_24_gap_12_over_a_16_px_band_at_0_10() -> bool:
	assert_eq(LimitLineView.LINE_WIDTH, 6.0, "6 px")
	assert_eq(LimitLineView.DASH, 24.0, "dash 24")
	assert_eq(LimitLineView.DASH_GAP, 12.0, "gap 12")
	assert_eq(LimitLineView.LINE_COLOUR, Color("#FF5C5C"), "the colour is unchanged (I7)")
	var layout: PoolLayout = _layout()
	var spans: Array[Vector2] = LimitLineView.dash_spans(layout.left_x, layout.right_x)
	assert_true(spans.size() > 10, "dashes across the inner width (%d)" % spans.size())
	for index: int in spans.size() - 1:
		assert_true(absf(spans[index].y - spans[index].x - 24.0) < EPS, "dash %d is 24 px long" % index)
		assert_true(absf(spans[index + 1].x - spans[index].y - 12.0) < EPS, "gap %d is 12 px" % index)
	assert_true(spans[-1].y <= layout.right_x + EPS, "the last dash stops at the wall")
	var view: LimitLineView = _line()
	assert_eq(view.line_colour(), LimitLineView.LINE_COLOUR, "calm: the line red")
	assert_eq(view.band_half_height() * 2.0, 16.0, "calm: the band is 16 px tall")
	assert_true(absf(view.band_alpha() - 0.10) < 0.0001, "calm: the band is 0.10 at the line")
	view.free()
	return true


func test_b17_the_warning_pulses_between_the_red_and_ffb3b3_never_white() -> bool:
	var view: LimitLineView = _line()
	var pulses: Array[int] = [0]
	view.pulsed.connect(func() -> void: pulses[0] += 1)
	view.set_warning(true)
	var light: Color = Color("#FFB3B3")
	var red: Color = LimitLineView.LINE_COLOUR
	var lightest: float = 0.0
	var reddest: float = 1.0
	var steps: int = 100
	for step: int in steps:
		view._process(0.01)
		var colour: Color = view.line_colour()
		assert_true(is_equal_approx(colour.r, 1.0), "step %d: red channel full" % step)
		assert_true(colour.g >= red.g - 0.0001 and colour.g <= light.g + 0.0001, "step %d: green %.3f between the red and #FFB3B3" % [step, colour.g])
		assert_true(colour.b >= red.b - 0.0001 and colour.b <= light.b + 0.0001, "step %d: blue %.3f between the red and #FFB3B3" % [step, colour.b])
		assert_true(colour != Color.WHITE, "step %d: never white" % step)
		lightest = maxf(lightest, colour.g)
		reddest = minf(reddest, colour.g)
		assert_eq(view.band_half_height() * 2.0, 32.0, "step %d: the band is 32 px in the warning" % step)
		assert_true(view.band_alpha() >= 0.25 - 0.0001 and view.band_alpha() <= 0.45 + 0.0001, "step %d: band alpha %.3f in 0.25 to 0.45" % [step, view.band_alpha()])
	assert_true(lightest > light.g - 0.02, "the pulse reaches #FFB3B3 (%.3f)" % lightest)
	assert_true(reddest < red.g + 0.02, "the pulse comes back to the red (%.3f)" % reddest)
	assert_eq(pulses[0], 2, "`pulsed` every 0.5 s as today (2 in 1.0 s)")
	view.set_warning(false)
	assert_eq(view.line_colour(), red, "the warning ends: the red again")
	view.free()
	return true


func test_b5_b17_reduce_motion_holds_ff8a8a_and_a_still_band_and_still_pulses() -> bool:
	var view: LimitLineView = _line(true)
	var pulses: Array[int] = [0]
	view.pulsed.connect(func() -> void: pulses[0] += 1)
	view.set_warning(true)
	for step: int in 100:
		view._process(0.01)
		assert_eq(view.line_colour(), Color("#FF8A8A"), "step %d: the colour holds #FF8A8A" % step)
		assert_true(absf(view.band_alpha() - 0.35) < 0.0001, "step %d: the band holds 0.35" % step)
		assert_eq(view.band_half_height() * 2.0, 32.0, "step %d: the band holds 32 px" % step)
	assert_eq(pulses[0], 2, "`pulsed` still fires (the sound is the accessibility cue)")
	view.free()
	return true


func test_b17_the_game_sets_the_lines_reduce_motion_and_its_warning() -> bool:
	var game: Node2D = await _boot()
	var line: LimitLineView = game._limit_line
	assert_eq(line.line_colour(), LimitLineView.LINE_COLOUR, "in play: the red")
	line.set_warning(true)
	await step_physics(10)
	var colour: Color = line.line_colour()
	assert_true(colour.g <= Color("#FFB3B3").g + 0.0001, "in the game the pulse stays at or under #FFB3B3")
	line.set_warning(false)
	game.restart()
	await step_physics(2)
	assert_eq(line.reduce_motion, CurrentView.system_reduce_motion(), "a game start reads the system Reduce Motion")
	await _shut_down(game)
	return true


# --- B18: the tide indicator and the turn (part 7.3) -----------------------------------------------------------------

func test_b18_the_turn_scale_passes_1_3_and_is_1_at_0_4_s() -> bool:
	assert_eq(LimitLineView.turn_scale(-0.01), 1.0, "no accent before")
	assert_eq(LimitLineView.turn_scale(0.0), 1.0, "1.0 at the turn")
	assert_true(absf(LimitLineView.turn_scale(0.2) - 1.3) < 0.0001, "1.3 at 0.2 s")
	assert_eq(LimitLineView.turn_scale(0.4), 1.0, "1.0 again at 0.4 s")
	var peak: float = 0.0
	for step: int in 41:
		peak = maxf(peak, LimitLineView.turn_scale(0.01 * float(step)))
	assert_true(peak >= 1.3 - 0.0001 and peak <= 1.3 + 0.0001, "the scale passes 1.3, no more (%.3f)" % peak)
	# The accent never reaches the line or the wall (the Board's rule: nothing touches anything else).
	var view: LimitLineView = _line()
	var layout: PoolLayout = _layout()
	var y: float = layout.height_to_y(_balance().get_float("limit_line_height"))
	view.set_tide(true, 0.5, true)
	view.turned()
	for step: int in 40:
		view._process(0.01)
		var reach: float = view.indicator_extent() * view.indicator_scale()
		var at: Vector2 = view.indicator_drawn_centre(y)
		assert_true(at.y + reach < y - LimitLineView.LINE_WIDTH * 0.5, "step %d: the ring stays above the line" % step)
		assert_true(at.x + reach < layout.right_x, "step %d: the ring stays inside the wall" % step)
	view.free()
	return true


## The tide time just before the tide's first turn of `game`.
func _time_before_turn(game: Node2D) -> float:
	var tide: Tide = game.tide
	var t: float = 0.0
	while t < 600.0 and not tide.turned_between(t, t + 0.01):
		t += 0.01
	return t


func test_b18_the_arrow_flips_on_the_turns_frame_and_the_ring_pulses() -> bool:
	for still: bool in [false, true]:
		var game: Node2D = await _boot(SettingsStore.VARIANT_TIDE)
		var line: LimitLineView = game._limit_line
		line.reduce_motion = still
		assert_true(line._show_indicator, "the tide game shows the indicator")
		var layout: PoolLayout = game.layout
		var radius: float = layout.px(game.balance.get_float("tide_indicator_radius"))
		assert_true(absf(line.indicator_radius() - radius) < EPS, "the radius is the data's (unchanged)")
		var y: float = layout.height_to_y(game.line_height)
		var centre: Vector2 = Vector2(layout.right_x - LimitLineView.INDICATOR_INSET - radius, y - radius - LimitLineView.INDICATOR_INSET)
		assert_true(line.indicator_centre(y).distance_to(centre) < EPS, "the centre is today's place")
		var before: float = _time_before_turn(game)
		game.tide_time = before - 0.005
		game._update_line_height()
		var was_up: bool = line.arrow_up()
		game._update_tide(0.02)
		assert_true(line.arrow_up() != was_up, "still %s: the arrow flipped on the turn's frame" % still)
		assert_eq(line.arrow_up(), game.tide.rising_at(game.tide_time), "still %s: the arrow shows the tide's direction" % still)
		assert_eq(line.indicator_scale(), 1.0, "still %s: 1.0 on the turn's frame" % still)
		line._process(0.2)
		if still:
			assert_eq(line.indicator_scale(), 1.0, "Reduce Motion: no scale")
		else:
			assert_true(absf(line.indicator_scale() - 1.3) < 0.0001, "the ring is at 1.3 at 0.2 s (%.3f)" % line.indicator_scale())
		line._process(0.2)
		assert_eq(line.indicator_scale(), 1.0, "still %s: 1.0 again at 0.4 s" % still)
		await _shut_down(game)
	return true


# --- B23: the sink and the revive's return (part 9) ------------------------------------------------------------------

func test_b23_the_sink_bubbles_are_3_per_piece_small_and_gone_by_0_4_s() -> bool:
	var effects: Effects = _effects()
	var at: Vector2 = Vector2(540.0, 1200.0)
	var radius: float = 60.0
	var drawn: Array[Sprite2D] = effects.sink_bubble(at, radius, 0.4)
	assert_eq(drawn.size(), 3, "3 bubbles per piece")
	for index: int in drawn.size():
		var sprite: Sprite2D = drawn[index]
		var side: float = _side(sprite)
		assert_true(side >= 12.0 - EPS and side <= 20.0 + EPS, "#%d: box %.1f in 12 to 20 px" % [index, side])
		assert_eq(sprite.texture, effects.bubble_texture(), "#%d: fx_bubble" % index)
		var direction: Vector2 = Vector2.from_angle(deg_to_rad(Effects.SINK_ANGLES_DEG[index]))
		assert_true(sprite.position.distance_to(at + direction * radius) < EPS, "#%d: leaves the rim at %d degrees" % [index, int(Effects.SINK_ANGLES_DEG[index])])
	# Each its own start, speed and drift (the Board's rule: never a rigid row).
	var rises: Array[float] = []
	for index: int in 3:
		rises.append(-(Effects.sink_bubble_offset(index, radius, 0.5) - Effects.sink_bubble_offset(index, radius, 0.0)).y)
	assert_true(rises[0] != rises[1] and rises[1] != rises[2] and rises[0] != rises[2], "three different rises at mid-life %s" % str(rises))
	var top: float = 0.0
	for index: int in 3:
		top = maxf(top, -(Effects.sink_bubble_offset(index, radius, 1.0) - Effects.sink_bubble_offset(index, radius, 0.0)).y)
	assert_true(absf(top - 2.5 * radius) < EPS, "the highest rises 2.5 radii (%.1f)" % top)
	effects.advance_fx(0.39)
	assert_true(_tagged(effects, Effects.META_SINK_BUBBLE).size() == 3, "still up at 0.39 s")
	effects.advance_fx(0.01)
	assert_eq(_tagged(effects, Effects.META_SINK_BUBBLE).size(), 0, "none alive at 0.4 s")
	_free_effects(effects)
	var still: Effects = _effects(true)
	assert_eq(still.sink_bubble(at, radius, 0.4).size(), 0, "Reduce Motion: no sink bubbles")
	_free_effects(still)
	return true


func test_b23_the_pose_ends_0_6_r_below_at_0_8_and_alpha_0() -> bool:
	var visual: Node2D = Node2D.new()
	Effects.apply_sink(1.0, visual, 50.0)
	assert_true(absf(visual.position.y - 30.0) < EPS, "0.6 r below")
	assert_true(absf(visual.scale.x - 0.8) < EPS and absf(visual.scale.y - 0.8) < EPS, "scale 0.8")
	assert_true(absf(visual.modulate.a) < EPS, "alpha 0")
	Effects.apply_sink(0.5, visual, 50.0)
	assert_true(absf(visual.position.y - 7.5) < EPS, "ease in: a quarter of the way at half time")
	Effects.apply_sink(0.0, visual, 50.0)
	assert_true(is_zero_approx(visual.position.y) and visual.scale.is_equal_approx(Vector2.ONE) and is_equal_approx(visual.modulate.a, 1.0), "the start pose is the rest pose")
	visual.free()
	return true


func test_b23_the_game_sinks_the_pile_with_its_bubbles_and_wash_and_game_over_on_time() -> bool:
	var game: Node2D = await _boot()
	var effects: Effects = game._effects
	var pool: PoolView = game._pool_view
	var pieces: Array[Piece] = _small_pile(game)
	await step_physics(2)
	var radii: Dictionary = {}
	for piece: Piece in pieces:
		radii[piece] = piece.radius_px
	var all_count: int = game._all_pieces().size()
	var ended: Array[int] = [-1]
	var frames: Array[int] = [0]
	var ended_usec: Array[int] = [0]
	var sinking_after_over: Array[bool] = [false]
	var on_over: Callable = func(_score: int, _best: int, _largest: int, _new_best: bool) -> void:
		ended[0] = frames[0]
		ended_usec[0] = Time.get_ticks_usec()
		sinking_after_over[0] = game.state == game.State.SINKING
	GameEvents.game_over.connect(on_over)
	assert_eq(pool.sink_wash(), 0.0, "no wash in play")
	await _frame_start()
	var started_usec: int = Time.get_ticks_usec()
	game._start_game_over()
	assert_eq(game.state, game.State.SINKING, "the sink starts")
	assert_eq(_tagged(effects, Effects.META_SINK_BUBBLE).size(), 3 * all_count, "3 bubbles per piece on the sink's frame")
	var sink: float = game.balance.get_float("game_over_sink_time")
	assert_eq(sink, 0.4, "the wait is the data's 0.4 s (B1)")
	var half: int = int(TestCase.physics_hz() * sink * 0.5)
	while ended[0] < 0 and frames[0] < MAX_FRAMES:
		await step_physics(1)
		frames[0] += 1
		if frames[0] == half and ended[0] < 0:
			await _frame_start()
			assert_true(pool.sink_wash() > 0.05 and pool.sink_wash() < 0.2, "the wash fades in (%.3f at half time)" % pool.sink_wash())
	GameEvents.game_over.disconnect(on_over)
	# The wait is today's `await create_timer(game_over_sink_time)`, unchanged (B1). It runs on process time, which a
	# slow frame before the timer starts can advance at once, so the span is not measured here: the state sequence is.
	assert_true(ended[0] > 0 and ended_usec[0] > started_usec, "game_over emits after the sink")
	assert_true(not sinking_after_over[0], "the state left SINKING on game_over's frame")
	assert_eq(game.state, game.State.GAME_OVER, "Game Over after the sink")
	assert_true(absf(pool.sink_wash() - 0.25) < 0.0001, "the wash reaches 0.25 (%.3f)" % pool.sink_wash())
	for piece: Piece in pieces:
		if not is_instance_valid(piece) or piece.is_queued_for_deletion():
			continue
		var r: float = radii[piece]
		assert_true(absf(piece.visual.position.y - 0.6 * r) < 0.5, "%s: 0.6 r below its start" % piece.name)
		assert_true(absf(piece.visual.scale.x - 0.8) < EPS, "%s: scale 0.8" % piece.name)
		assert_true(piece.visual.modulate.a < EPS, "%s: alpha 0" % piece.name)
	await step_physics(1)
	assert_eq(_tagged(effects, Effects.META_SINK_BUBBLE).size(), 0, "no sink bubble alive after 0.4 s")
	await step_physics(30)
	assert_true(absf(pool.sink_wash() - 0.25) < 0.0001, "the wash holds while the screen is up")
	game.restart()
	await step_physics(2)
	assert_eq(pool.sink_wash(), 0.0, "a new game: the wash goes with the pool")
	await _shut_down(game)
	return true


func test_b23_out_of_drops_and_reduce_motion_keep_the_plain_fade_plus_the_wash() -> bool:
	for case: int in 2:
		var game: Node2D = await _boot()
		var effects: Effects = game._effects
		var fade: bool = case == 0
		effects.reduce_motion = not fade
		var pieces: Array[Piece] = _small_pile(game)
		await step_physics(2)
		game._start_game_over(fade)
		assert_eq(_tagged(effects, Effects.META_SINK_BUBBLE).size(), 0, "%s: no sink bubbles" % ("out of drops" if fade else "Reduce Motion"))
		await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)
		await step_physics(1)
		assert_true(absf(game._pool_view.sink_wash() - 0.25) < 0.0001, "the wash reaches 0.25 too")
		for piece: Piece in pieces:
			if is_instance_valid(piece) and not piece.is_queued_for_deletion():
				assert_true(is_zero_approx(piece.visual.position.y) and piece.visual.scale.is_equal_approx(Vector2.ONE), "%s: no move, no scale (a plain fade)" % piece.name)
				assert_true(piece.visual.modulate.a < EPS, "%s: faded out" % piece.name)
		await _shut_down(game)
	return true


func test_b23_the_revive_reverses_the_move_and_the_wash() -> bool:
	var game: Node2D = await _boot()
	var piece: Piece = _on_floor(game, 4, 50.0)
	await step_physics(2)
	var r: float = piece.radius_px
	Effects.apply_sink(1.0, piece.visual, r)
	game._fade_sink_wash(PoolView.SINK_WASH_ALPHA, 0.0)
	var seconds: float = game.balance.get_float("revive_unsink_s")
	await _frame_start()
	game._bring_back(piece, seconds, false)
	game._fade_sink_wash(0.0, seconds)
	await step_physics(int(TestCase.physics_hz() * seconds * 0.5) - 1)
	await _frame_start()
	assert_true(piece.visual.position.y > 0.5 and piece.visual.position.y < 0.6 * r, "half way: rising back (%.1f)" % piece.visual.position.y)
	assert_true(game._pool_view.sink_wash() > 0.0 and game._pool_view.sink_wash() < 0.25, "half way: the wash fading out")
	await step_physics(int(TestCase.physics_hz() * seconds * 0.5) + 2)
	await _frame_start()
	assert_true(is_zero_approx(piece.visual.position.y), "back in place")
	assert_true(piece.visual.scale.is_equal_approx(Vector2.ONE) and is_equal_approx(piece.visual.modulate.a, 1.0), "full size and alpha")
	assert_eq(game._pool_view.sink_wash(), 0.0, "the wash is gone")
	await _shut_down(game)
	return true


func test_b2_an_80_piece_sink_draws_at_most_160() -> bool:
	var effects: Effects = _effects()
	var asked: int = 0
	for piece: int in 80:
		effects.sink_bubble(Vector2(60.0 + float(piece) * 12.0, 1500.0), 45.0)
		asked += Effects.SINK_BUBBLES
	assert_eq(asked, 240, "240 asked")
	assert_eq(effects.live_unprotected_count(), Effects.LIVE_CAP, "160 drawn")
	_free_effects(effects)
	return true


# --- B24: the level clear (part 11) ------------------------------------------------------------------------------------

func test_b24_level_clear_raises_12_white_sparkles_and_the_pops_have_no_burst_ring() -> bool:
	_remove_files()
	var balance: Balance = _balance()
	var store: ProgressStore = ProgressStore.load_from(balance, PROGRESS_PATH)
	store.starter_granted = true
	for kind: String in ProgressStore.POWER_UPS:
		store.power_ups[kind] = 0
	for index: int in store.size_count():
		store.book_dates[index] = "2026-12-01"
		store.book_seen[index] = true
	store.save()
	var economy: Economy = Economy.new(store, balance)
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	tree().root.add_child(game)
	game.playtest_log = PlaytestLog.new(LOG_PATH)
	game.score.path = BEST_PATH
	game.score.load_best()
	_real_economy = game.power_ups.economy
	game.power_ups.economy = economy
	await step_physics(1)
	assert_true(game.prepare_level("1-1"), "1-1 starts")
	game.begin_play()
	await step_physics(1)
	var effects: Effects = game._effects
	effects.reduce_motion = false
	_on_floor(game, 2, 38.0)
	_on_floor(game, 1, 62.0)
	var radius: float = game.balance.radius_units(3)
	var a: Piece = game._create_pool_piece(3, Vector2(game.layout.units_to_x(15.0), game.layout.height_to_y(radius)), Vector2.ZERO)
	var b: Piece = game._create_pool_piece(3, Vector2(game.layout.units_to_x(85.0), game.layout.height_to_y(radius)), Vector2.ZERO)
	await _frame_start()
	var started: float = game_seconds()
	game._complete_merge(a, b, 4)
	await step_physics(1)
	assert_eq(game.state, game.State.LEVEL_CLEAR, "the goal starts the celebration")
	var sparkles: Array[Sprite2D] = _tagged(effects, Effects.META_RISING_SPARKLE)
	assert_eq(sparkles.size(), 12, "12 sparkles")
	for sprite: Sprite2D in sparkles:
		assert_true(is_equal_approx(sprite.modulate.r, 1.0) and is_equal_approx(sprite.modulate.g, 1.0) and is_equal_approx(sprite.modulate.b, 1.0), "white (not the whale's gold)")
		assert_true(sprite.get_parent() == effects.tank_clip(), "clipped to the tank")
	var frames: int = 0
	var rings_after: int = 0
	var sparkle_frames: int = 0
	while game.state == game.State.LEVEL_CLEAR and frames < MAX_FRAMES:
		# Sampled at each frame's start, where the effects' clock has caught up with the ticks.
		await _frame_start()
		frames += 1
		# The win's own merge splash has its burst ring (0.25 s); none of the celebration's pops does.
		if game_seconds() - started > 0.3:
			rings_after += _tagged(effects, Effects.META_BURST_RING).size()
		if _tagged(effects, Effects.META_RISING_SPARKLE).size() > 0:
			sparkle_frames += 1
	assert_eq(rings_after, 0, "no burst ring on a celebration pop")
	assert_true(sparkle_frames >= frames - 3, "the sparkles rise over the whole celebration (%d of %d frames)" % [sparkle_frames, frames])
	await step_physics(2)
	assert_eq(_tagged(effects, Effects.META_RISING_SPARKLE).size(), 0, "gone by the celebration's end")
	await _shut_down(game)
	return true


# --- B26: the drop (part 12) -----------------------------------------------------------------------------------------

func test_b26_a_falling_creature_trails_at_most_6_faint_bubbles_above_its_centre() -> bool:
	var game: Node2D = await _boot()
	var effects: Effects = game._effects
	await _wait_until(func() -> bool: return game._held != null)
	var piece: Piece = game._held
	assert_true(not piece.is_special(), "an opening creature")
	game._drop_held(game.layout.units_to_x(30.0))
	assert_true(effects.trail_active(), "the trail starts with the drop")
	var most: int = 0
	var seen: int = 0
	var frames: int = 0
	while not piece.has_landed and frames < MAX_FRAMES:
		await step_physics(1)
		frames += 1
		var trail: Array[Sprite2D] = effects.trail_particles()
		most = maxi(most, trail.size())
		seen += trail.size()
		for sprite: Sprite2D in trail:
			assert_true(sprite.modulate.a <= 0.5 + 0.0001, "alpha at most 0.5 (%.3f)" % sprite.modulate.a)
			assert_true(sprite.position.y < piece.position.y, "never below the piece's centre")
			var trail_box: float = _side(sprite) / effects.size_scale()
			assert_true(trail_box >= 10.0 - EPS and trail_box <= 16.0 + EPS, "box 10 to 16 px at 1080 (%.1f)" % trail_box)
			assert_true(sprite.get_parent() == game._trail_layer, "drawn in the trail layer")
	assert_true(piece.has_landed, "the piece landed")
	assert_true(seen > 0, "trail bubbles were drawn while it fell")
	assert_true(most <= 6, "at most 6 live (%d)" % most)
	assert_true(not effects.trail_active(), "the trail stops at the first contact")
	var landing: Array[Sprite2D] = _tagged(effects, Effects.META_LANDING)
	assert_eq(landing.size(), 4, "4 landing bubbles at the contact")
	for sprite: Sprite2D in landing:
		var land_box: float = _side(sprite) / effects.size_scale()
		assert_true(land_box >= 10.0 - EPS and land_box <= 14.0 + EPS, "landing box 10 to 14 px at 1080 (%.1f)" % land_box)
		assert_true(sprite.position.y > piece.position.y, "they leave beside the contact (under the centre)")
		assert_true(sprite.position.distance_to(piece.position) >= piece.radius_px - 2.0, "outside the piece")
	await step_physics(int(TestCase.physics_hz() * 0.3) + 2)
	await _frame_start()
	assert_eq(effects.trail_particles().size(), 0, "the trail is gone 0.3 s after landed")
	assert_eq(_tagged(effects, Effects.META_LANDING).size(), 0, "the landing bubbles are gone by 0.3 s")
	# B7: the trail layer is under the pieces.
	assert_true(game._trail_layer.get_index() < game._pieces.get_index(), "the trail layer is drawn under %Pieces")
	await _shut_down(game)
	return true


func test_b26_trail_bubbles_stay_within_the_pieces_radius_and_rise_20_px() -> bool:
	for n: int in 40:
		var offset: Vector2 = Effects.trail_spawn_offset(n, 50.0)
		assert_true(absf(offset.x) <= 0.6 * 50.0 + EPS, "#%d: within 0.6 r of the centre line" % n)
		assert_true(offset.y < 0.0, "#%d: on the upper edge" % n)
		var rise: float = -Effects.trail_offset(n, 1.0).y
		assert_true(rise <= 20.0 + EPS and rise >= 20.0 * (1.0 - Effects.TRAIL_SPEED_SPREAD) - EPS, "#%d: rises up to 20 px (%.1f)" % [n, rise])
		assert_true(absf(offset.x) + Effects.TRAIL_DRIFT_PX <= 50.0, "#%d: never wider than the radius" % n)
	assert_true(Effects.trail_offset(1, 1.0) != Effects.trail_offset(2, 1.0), "each bubble its own speed and drift")
	return true


func test_b26_no_trail_on_a_special_but_it_lands_with_bubbles() -> bool:
	for code: int in [SpecialPieces.BUOY, SpecialPieces.PEARL, SpecialPieces.JELLYFISH]:
		var game: Node2D = await _boot()
		var effects: Effects = game._effects
		await _wait_until(func() -> bool: return game._held != null)
		var held: Piece = game._held
		game._pieces.remove_child(held)
		held.free()
		game._held = null
		var special: Piece = game._place_held(code)
		game._drop_held(game.layout.units_to_x(50.0))
		assert_true(not effects.trail_active(), "%d: no trail on a special" % code)
		var landed: bool = false
		var frames: int = 0
		var landing: int = 0
		while frames < MAX_FRAMES and not landed:
			await step_physics(1)
			frames += 1
			assert_eq(effects.trail_particles().size(), 0, "%d: no trail bubble" % code)
			landed = not is_instance_valid(special) or special.has_landed
			landing = _tagged(effects, Effects.META_LANDING).size()
		assert_eq(landing, 4, "%d: the special lands with its 4 bubbles" % code)
		await _shut_down(game)
	return true


func test_b5_b26_reduce_motion_draws_no_trail_and_no_landing_bubbles() -> bool:
	var game: Node2D = await _boot()
	var effects: Effects = game._effects
	effects.reduce_motion = true
	await _wait_until(func() -> bool: return game._held != null)
	var piece: Piece = game._held
	game._drop_held(game.layout.units_to_x(70.0))
	var frames: int = 0
	var drawn: int = 0
	while frames < MAX_FRAMES and not piece.has_landed:
		await step_physics(1)
		frames += 1
		drawn += effects.trail_particles().size()
	await step_physics(1)
	assert_eq(drawn, 0, "no trail")
	assert_eq(_tagged(effects, Effects.META_LANDING).size(), 0, "no landing bubbles")
	await _shut_down(game)
	return true


# --- Common rows ------------------------------------------------------------------------------------------------------

func test_b2_b3_the_new_bubbles_are_capped_and_pooled() -> bool:
	var effects: Effects = _effects()
	var layer: Node2D = Node2D.new()
	tree().root.add_child(layer)
	effects.trail_layer = layer
	var falling: Node2D = Node2D.new()
	falling.position = Vector2(540.0, 1000.0)
	tree().root.add_child(falling)
	# Warm-up: one of each.
	effects.sink_bubble(Vector2(540.0, 1500.0), 60.0)
	effects.landing_bubbles(Vector2(540.0, 1500.0), 60.0)
	effects.start_trail(falling, 50.0)
	for step: int in 12:
		effects.advance_fx(0.05)
	effects.stop_trail()
	effects.advance_fx(1.0)
	var children: int = effects.get_child_count() + effects.tank_clip().get_child_count() + layer.get_child_count()
	var pool: int = effects.fx_pool_size()
	for round_index: int in 5:
		effects.sink_bubble(Vector2(540.0, 1500.0), 60.0)
		effects.landing_bubbles(Vector2(540.0, 1500.0), 60.0)
		effects.start_trail(falling, 50.0)
		for step: int in 12:
			effects.advance_fx(0.05)
			falling.position.y += 10.0
		effects.stop_trail()
		effects.advance_fx(1.0)
		falling.position.y = 1000.0
		var now: int = effects.get_child_count() + effects.tank_clip().get_child_count() + layer.get_child_count()
		assert_eq(now, children, "round %d: no new node after warm-up" % round_index)
		assert_eq(effects.fx_pool_size(), pool, "round %d: every sprite back in the pool" % round_index)
	# The cap: at 160 live nothing more is drawn.
	while effects.live_fx_count() < Effects.LIVE_CAP:
		effects.bubble_ring(Vector2(540.0, 900.0), 60.0, 12)
	assert_eq(effects.sink_bubble(Vector2(540.0, 1500.0), 60.0).size(), 0, "at 160: no sink bubble")
	assert_eq(effects.landing_bubbles(Vector2(540.0, 1500.0), 60.0).size(), 0, "at 160: no landing bubble")
	tree().root.remove_child(falling)
	falling.free()
	_free_effects(effects)
	tree().root.remove_child(layer)
	layer.free()
	return true


func test_b6_b8_the_new_effects_use_no_reserved_colour_and_catch_no_touch() -> bool:
	assert_eq(PoolView.SINK_WASH, Color("#0A2E70"), "the wash is DEEP_OCEAN_DARK")
	assert_eq(PoolView.SINK_WASH_ALPHA, 0.25, "at 0.25")
	for colour: Color in [PoolView.SINK_WASH, Effects.FX_WHITE, LimitLineView.PULSE_LIGHT, LimitLineView.PULSE_MID]:
		for reserved: String in ["#D8F06A", "#FFD35C", "#2B2D42"]:
			assert_true(colour.to_html(false) != Color(reserved).to_html(false), "%s is not %s" % [colour.to_html(false), reserved])
	for colour: Color in [PoolView.SINK_WASH, Effects.FX_WHITE]:
		assert_true(colour.to_html(false) != LimitLineView.LINE_COLOUR.to_html(false), "only the limit line is #FF5C5C")
	var game: Node2D = await _boot()
	assert_true(game._trail_layer is Node2D and not (game._trail_layer is Control), "the trail layer is a Node2D (no touch)")
	await _shut_down(game)
	return true


# --- The strips --------------------------------------------------------------------------------------------------------

## The whole path (6 frames composed, written, read back) on the smallest strip; for the other four, one frame each
## at its size and 6 moments each (composing and writing all five 6-frame strips took over 3 s of the suite's
## watchdog; the Board's PNGs come from the render commands).
func test_the_five_strips_compose_6_frames_each() -> bool:
	var signals: Variant = StripTool.Signals.new()
	assert_eq(signals.errors, PackedStringArray(), "no error")
	var written: PackedStringArray = signals.render_signals_to("limit", STRIP_OUT)
	assert_eq(written.size(), 1, "limit: one strip written")
	if not written.is_empty():
		var image: Image = Image.load_from_file(written[0])
		assert_eq(image.get_width(), 6 * 1080 + 5 * 6, "limit: 6 frames of 1080 px")
		assert_eq(image.get_height(), 420, "limit: 420 px tall")
	assert_eq(1 + StripTool.Signals.WARNING_MOMENTS.size() + 1, 6, "limit: 6 moments")
	assert_eq(StripTool.Signals.TURN_MOMENTS.size(), 6, "tide_turn: 6 moments")
	assert_eq(StripTool.Signals.DROP_FALL_MOMENTS.size() + StripTool.Signals.DROP_LAND_MOMENTS.size(), 6, "drop: 6 moments")
	assert_eq(StripTool.Signals.SINK_MOMENTS.size(), 6, "sink: 6 moments")
	assert_eq(StripTool.Signals.CLEAR_MOMENTS.size(), 6, "level_clear: 6 moments")
	var frames: Dictionary = {
		"tide_turn": signals.turn_frame(StripTool.Signals.TURN_MOMENTS[3]),
		"drop": signals.drop_frame(signals.drop_land_s() + StripTool.Signals.DROP_LAND_MOMENTS[1]),
		"sink": signals.sink_frame(StripTool.Signals.SINK_MOMENTS[2]),
		"level_clear": signals.clear_frame(StripTool.Signals.CLEAR_MOMENTS[2]),
	}
	var sizes: Dictionary = {"tide_turn": Vector2i(720, 720), "drop": Vector2i(1080, 1920), "sink": Vector2i(1080, 1920), "level_clear": Vector2i(1080, 1920)}
	for effect: String in frames:
		var frame: Image = frames[effect]
		assert_not_null(frame, "%s: a frame" % effect)
		if frame != null:
			assert_eq(frame.get_size(), sizes[effect], "%s: a frame of %s" % [effect, str(sizes[effect])])
	assert_eq(signals.errors, PackedStringArray(), "no error after the renders")
	return true


func test_the_drop_strip_trails_and_lands_like_the_game() -> bool:
	var signals: Variant = StripTool.Signals.new()
	var land: float = signals.drop_land_s()
	assert_true(land > 0.2, "the shrimp falls for a while (%.2f s)" % land)
	var most: int = 0
	var t: float = 0.0
	while t < land + 0.35:
		var trail: Array[Dictionary] = signals.trail_particles(t)
		most = maxi(most, trail.size())
		for p: Dictionary in trail:
			assert_true((p["colour"] as Color).a <= 0.5 + 0.0001, "%.2f s: trail alpha at most 0.5" % t)
		t += 0.01
	assert_true(most > 0 and most <= 6, "the strip's trail is 1 to 6 live (%d)" % most)
	assert_eq(signals.trail_particles(land + 0.31).size(), 0, "gone 0.3 s after the contact")
	assert_eq(signals.landing_particles(0.0).size(), 4, "4 landing bubbles at the contact")
	assert_eq(signals.landing_particles(0.3).size(), 0, "gone by 0.3 s")
	return true
