extends TestCase
## M2-18 (SOU-149): the Wave sweep's water block. The Board's numbers are typed
## in here (0.8 s, block 30 % of the inner width, expansion 0.24 s, translation
## 0.56 s), so code that drifts from them is caught. The block's geometry is
## checked on its own at several portrait and wide viewports, with the Tilt
## surface flat and fully tilted both ways; the timeline, the sync with the
## detection front, the fade and the immune pieces run on the live game.
## The sweep's gameplay itself (sizes 1 and 2, left to right, 2 points, the
## merge pop and sound) is covered by `test_wave_meter.gd`, specials and
## Buoy-lifted pieces by `test_specials.gd`.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const VIEW_SCENE: String = "res://scenes/game/wave_sweep_view.tscn"
## Per-run test files (SOU-168): every checkout shares one `user://` folder.
var LOG_PATH: String = unique_user_path("test_wave_sweep_view_log.csv")
var BEST_PATH: String = unique_user_path("test_wave_sweep_view_best.cfg")
const MAX_FRAMES: int = 400

## Board specification (SOU-149 sections 2 and 8).
const SWEEP_S: float = 0.8
const BAND_FRACTION: float = 0.3
const EXPAND_S: float = 0.24
## Viewports: base portrait, 20:9 and 19.5:9 phones, a small phone, a 4:3
## tablet and a wide desktop window.
const VIEWPORTS: Array[Vector2] = [
	Vector2(1080, 1920), Vector2(1080, 2400), Vector2(1170, 2532), Vector2(720, 1280),
	Vector2(1536, 2048), Vector2(1920, 1080),
]
const TILTS: Array[float] = [0.0, 1.0, -1.0, 0.4]
## `PoolView`'s surface foam: wave amplitude 5 px plus half its 6 px width.
const SURFACE_FOAM_LOWEST_PX: float = 8.0
const EPSILON: float = 0.01

## Sizes on the floor, x in pool units from the left wall: plankton hugging
## both walls, shrimp in the middle, and a crab and a puffer that must stay.
const ROW: Array[Vector2] = [Vector2(1, 4.6), Vector2(3, 22), Vector2(2, 45), Vector2(5, 70), Vector2(1, 95.4)]


## The fade-out is sampled over process frames (see TestCase.real_time_tests).
func real_time_tests() -> Array[String]:
	return ["test_the_block_fades_out_and_leaves_nothing_behind"]


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for path: String in [LOG_PATH, BEST_PATH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _ticks(seconds: float) -> int:
	return int(ceil(seconds * physics_hz()))


func _boot() -> Node2D:
	_remove_files()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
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
	tree().root.remove_child(game)
	game.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


func _lay_row(game: Node2D) -> Array[Piece]:
	var pieces: Array[Piece] = []
	var layout: PoolLayout = game.layout
	for entry: Vector2 in ROW:
		var size: int = int(entry.x)
		var radius: float = game.balance.radius_units(size)
		var x: float = clampf(entry.y, radius + 0.1, 100.0 - radius - 0.1)
		var at: Vector2 = Vector2(layout.units_to_x(x), layout.height_to_y(radius))
		pieces.append(game._create_pool_piece(size, at, Vector2.ZERO))
	await step_physics(30)
	return pieces


func _sweep_views(game: Node2D) -> Array[WaveSweepView]:
	var views: Array[WaveSweepView] = []
	for child: Node in game._effects.get_children():
		if child is WaveSweepView and not child.is_queued_for_deletion():
			views.append(child as WaveSweepView)
	return views


## Every vertex of the block, checked against the tank as `PoolView` draws it
## (not against the view's own region): inside the inner wall edges, above
## the floor, inside the rounded bottom corners, and below the surface foam
## both for the tilted surface and for a flat one. Returns the first failure.
func _outside_report(view: WaveSweepView, layout: PoolLayout, tilt_fraction: float, tilt_max_deg: float) -> String:
	var width: float = layout.right_x - layout.left_x
	var rise: float = tan(deg_to_rad(tilt_fraction * tilt_max_deg)) * width * 0.5
	var radius: float = PoolView.CORNER_RADIUS
	for local: Vector2 in view.points():
		var point: Vector2 = view.position + local
		var t: float = (point.x - layout.left_x) / width
		var tilted_foam: float = layout.wall_top_y + lerpf(rise, -rise, t) + SURFACE_FOAM_LOWEST_PX
		var flat_foam: float = layout.wall_top_y + SURFACE_FOAM_LOWEST_PX
		if point.x < layout.left_x - EPSILON or point.x > layout.right_x + EPSILON:
			return "x %.2f outside the walls %.2f..%.2f" % [point.x, layout.left_x, layout.right_x]
		if point.y > layout.floor_y + EPSILON:
			return "y %.2f below the floor %.2f" % [point.y, layout.floor_y]
		if point.y < tilted_foam - EPSILON or point.y < flat_foam - EPSILON:
			return "(%.2f, %.2f) above the surface foam" % [point.x, point.y]
		var corner_y: float = layout.floor_y - radius
		if point.y > corner_y:
			for centre_x: float in [layout.left_x + radius, layout.right_x - radius]:
				var in_corner: bool = point.x < layout.left_x + radius if centre_x < layout.centre_x else point.x > layout.right_x - radius
				if in_corner and point.distance_to(Vector2(centre_x, corner_y)) > radius + EPSILON:
					return "(%.2f, %.2f) outside a rounded bottom corner" % [point.x, point.y]
		if not view.is_inside(local):
			return "(%.2f, %.2f) outside the view's own region" % [point.x, point.y]
	return ""


# --- The block on its own ----------------------------------------------------

func test_the_block_stays_inside_the_tank_at_every_viewport_tilt_and_moment() -> bool:
	var balance: Balance = Balance.load_default()
	var tilt_max: float = balance.get_float("tilt_visual_max_deg")
	var view: WaveSweepView = (load(VIEW_SCENE) as PackedScene).instantiate() as WaveSweepView
	tree().root.add_child(view)
	var tilt_box: Array[float] = [0.0]
	var failures: Array[String] = []
	for viewport: Vector2 in VIEWPORTS:
		var layout: PoolLayout = PoolLayout.new(balance, viewport)
		var width: float = layout.right_x - layout.left_x
		for tilt_fraction: float in TILTS:
			tilt_box[0] = tilt_fraction
			view.setup(layout, tilt_max, func() -> float: return tilt_box[0])
			for step: int in 101:
				var front: float = lerpf(layout.left_x, layout.right_x, float(step) / 100.0)
				var trail: float = maxf(layout.left_x, front - width * BAND_FRACTION)
				view.set_band(trail, front)
				var report: String = _outside_report(view, layout, tilt_fraction, tilt_max)
				if report != "":
					failures.append("%s tilt %.1f step %d: %s" % [viewport, tilt_fraction, step, report])
					break
		assert_true(view.clip_contents, "%s: the block clips to the water's box" % viewport)
		assert_true(view.position.is_equal_approx(Vector2(layout.left_x, layout.wall_top_y)) and view.size.is_equal_approx(Vector2(width, layout.floor_y - layout.wall_top_y)), "%s: the box is the inner tank" % viewport)
	assert_eq(failures, [] as Array[String], "every vertex inside the tank (walls, floor, corners, below the surface foam)")
	assert_eq(view.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the block never takes a touch")
	tree().root.remove_child(view)
	view.free()
	return true


func test_the_leading_edge_is_curved_and_touches_the_front_and_the_trailing_edge_fades() -> bool:
	var balance: Balance = Balance.load_default()
	var layout: PoolLayout = PoolLayout.new(balance, Vector2(1080, 1920))
	var view: WaveSweepView = (load(VIEW_SCENE) as PackedScene).instantiate() as WaveSweepView
	tree().root.add_child(view)
	view.setup(layout, 0.0, Callable())
	var width: float = layout.right_x - layout.left_x
	var front: float = layout.left_x + width * 0.6
	view.set_band(front - width * BAND_FRACTION, front)
	var columns: int = WaveSweepView.COLUMNS.size()
	var points: PackedVector2Array = view.points()
	var colours: PackedColorArray = view.colours()
	var rows: int = points.size() / columns
	assert_true(rows > 20, "enough rows for a smooth curve (%d)" % rows)
	var lead_min: float = INF
	var lead_max: float = -INF
	var trail_min: float = INF
	var trail_max: float = -INF
	var max_alpha: float = 0.0
	for row: int in rows:
		var lead: Vector2 = points[row * columns + columns - 1]
		var trail: Vector2 = points[row * columns]
		lead_min = minf(lead_min, lead.x)
		lead_max = maxf(lead_max, lead.x)
		trail_min = minf(trail_min, trail.x)
		trail_max = maxf(trail_max, trail.x)
		if colours[row * columns].a != 0.0 or colours[row * columns + columns - 1].a != 0.0:
			assert_true(false, "row %d: both outer columns fade to nothing" % row)
		for column: int in columns:
			max_alpha = maxf(max_alpha, colours[row * columns + column].a)
	var local_front: float = front - view.position.x
	assert_true(absf(lead_max - local_front) < 1.5, "the curve's foremost points touch the front (%.2f vs %.2f)" % [lead_max, local_front])
	assert_true(lead_max - lead_min > layout.px(1.0), "the leading edge is curved, not straight (%.2f px deep)" % [lead_max - lead_min])
	assert_true(trail_max - trail_min > layout.px(1.0), "the trailing edge is curved too")
	assert_true(max_alpha < 0.9, "the water stays translucent (max alpha %.2f)" % max_alpha)
	# The bright rim sits at the front: the rim column is whiter than the body.
	var rim: Color = colours[columns - 2]
	var body: Color = colours[3]
	assert_true(rim.a > body.a and rim.v > body.v, "a cyan-white highlight along the leading edge")
	tree().root.remove_child(view)
	view.free()
	return true


# --- On the live game --------------------------------------------------------

func test_the_block_expands_for_0_24_s_then_translates_to_the_right_wall_in_step_with_the_front() -> bool:
	var game: Node2D = await _boot()
	await _lay_row(game)
	var layout: PoolLayout = game.layout
	var width: float = layout.right_x - layout.left_x
	var band: float = width * BAND_FRACTION
	assert_eq(game.balance.get_float("wave_sweep_s"), SWEEP_S, "the sweep lasts 0.8 s")
	for _merge: int in 12:
		game.wave.record_merge()
	game.request_wave()
	assert_true(game.is_sweeping(), "the sweep starts")
	var views: Array[WaveSweepView] = _sweep_views(game)
	assert_eq(views.size(), 1, "one water block")
	var view: WaveSweepView = views[0]
	var start: Vector2 = view.band()
	assert_true(start.x == 0.0 and start.y < 1.0, "it starts on the inner left wall with no width")
	var colours_at_start: PackedColorArray = view.colours().duplicate()
	var mismatches: Array[String] = []
	var reached_full_at: float = -1.0
	var previous_front: float = -1.0
	while game.is_sweeping():
		var time: float = game._sweep_time
		var shown: Vector2 = view.band()
		var detection_front: float = game._sweep_front_x() - layout.left_x
		var expected_front: float = width * minf(time / SWEEP_S, 1.0)
		var expected_trail: float = maxf(0.0, expected_front - band)
		if absf(shown.y - detection_front) > EPSILON or absf(shown.y - expected_front) > 0.05:
			mismatches.append("t %.4f: front %.2f, detection %.2f, expected %.2f" % [time, shown.y, detection_front, expected_front])
		if absf(shown.x - expected_trail) > 0.05:
			mismatches.append("t %.4f: trailing edge %.2f, expected %.2f" % [time, shown.x, expected_trail])
		if time < EXPAND_S - EPSILON and shown.x != 0.0:
			mismatches.append("t %.4f: the trailing edge left the wall during the expansion" % time)
		if time > EXPAND_S + EPSILON and absf((shown.y - shown.x) - band) > 0.05:
			mismatches.append("t %.4f: width %.2f during the translation, expected %.2f" % [time, shown.y - shown.x, band])
		if reached_full_at < 0.0 and shown.y - shown.x >= band - 0.05:
			reached_full_at = time
		if shown.y < previous_front - EPSILON:
			mismatches.append("t %.4f: the front went back" % time)
		previous_front = shown.y
		await step_physics(1)
	assert_eq(mismatches, [] as Array[String], "the block follows the Board's timeline and the detection front every step")
	var tick: float = 1.0 / float(physics_hz())
	assert_true(absf(reached_full_at - EXPAND_S) <= tick + EPSILON, "full width (30 %%) at 0.24 s (%.4f)" % reached_full_at)
	var final_band: Vector2 = view.band()
	assert_true(absf(final_band.y - width) < EPSILON, "the front ends on the inner right wall")
	assert_true(absf(final_band.x - (width - band)) < EPSILON, "with the block's full width behind it")
	assert_eq(view.colours(), colours_at_start, "the water's colours never change during the sweep (a still body)")
	await _shut_down(game)
	return true


func test_the_block_fades_out_and_leaves_nothing_behind() -> bool:
	var game: Node2D = await _boot()
	await _lay_row(game)
	for _merge: int in 12:
		game.wave.record_merge()
	game.request_wave()
	var view: WaveSweepView = _sweep_views(game)[0]
	await step_physics(_ticks(SWEEP_S) + 1)
	assert_true(not game.is_sweeping(), "the sweep ended")
	assert_true(is_instance_valid(view) and view.modulate.a < 1.0, "the block is fading out where it stopped")
	var band: Vector2 = view.band()
	await step_physics(2)
	assert_true(not is_instance_valid(view) or view.band() == band, "it does not move while it fades")
	await step_physics(_ticks(0.15) + 4)
	assert_true(not is_instance_valid(view) or view.is_queued_for_deletion(), "then it is gone")
	assert_eq(_sweep_views(game).size(), 0, "no water block is left over")
	await _shut_down(game)
	return true


func test_plankton_at_both_walls_go_and_large_pieces_stay_where_they_are() -> bool:
	var game: Node2D = await _boot()
	var pieces: Array[Piece] = await _lay_row(game)
	var crab: Piece = pieces[1]
	var puffer: Piece = pieces[3]
	var crab_at: Vector2 = crab.position
	var puffer_at: Vector2 = puffer.position
	var crab_rotation: float = crab.rotation
	var score_before: int = game.score.score
	for _merge: int in 12:
		game.wave.record_merge()
	game.request_wave()
	await step_physics(_ticks(SWEEP_S) + 2)
	assert_true(not game.is_sweeping(), "the sweep ended")
	assert_true(not is_instance_valid(pieces[0]) or pieces[0].is_queued_for_deletion(), "the plankton at the left wall went")
	assert_true(not is_instance_valid(pieces[4]) or pieces[4].is_queued_for_deletion(), "the plankton at the right wall went")
	assert_true(not is_instance_valid(pieces[2]) or pieces[2].is_queued_for_deletion(), "the shrimp went")
	assert_eq(game.wave_pop_xs.size(), 3, "three pieces, each once")
	var ordered: Array[float] = game.wave_pop_xs.duplicate()
	ordered.sort()
	assert_eq(game.wave_pop_xs, ordered, "left to right")
	assert_eq(game.score.score - score_before, 3 * game.balance.get_int("wave_score_per_piece"), "2 points each, once")
	assert_true(is_instance_valid(crab) and is_instance_valid(puffer), "the crab and the puffer stay")
	assert_true(crab.position.distance_to(crab_at) < 1.0 and puffer.position.distance_to(puffer_at) < 1.0, "and do not move (%.2f, %.2f px)" % [crab.position.distance_to(crab_at), puffer.position.distance_to(puffer_at)])
	assert_true(absf(crab.rotation - crab_rotation) < 0.01, "nor turn")
	assert_eq([crab.size, puffer.size], [3, 5], "nor change")
	await _shut_down(game)
	return true
