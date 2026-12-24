extends TestCase
## Phase 4 batch B4 (SOU-262; phase4-effects.md 8.1 to 8.4, 15 B19 to B22): the
## coloured hungry shark that swims behind the pieces, dives and bites with its
## own effect; the painted current with its rim and soft band; the smooth bloom
## wash, its textured motes and the golden pop of sparkles; slack water's calm
## line and glints. Board, 2026-12-24: "Mà tôi nghĩ nên thêm 1 hiệu ứng cắn của
## cá mập nhỉ ? Có màu , bơi phía sau sinh vật".

const ExportTool: GDScript = preload("res://tools/export_events_ai.gd")
const GAME_SCENE: String = "res://scenes/game/game.tscn"
const VIEW_SCENE: String = "res://scenes/game/shark_view.tscn"
const CURRENT_SCENE: String = "res://scenes/game/current_view.tscn"
const STEP_S: float = 0.005
const EPS: float = 0.001
const MAX_FRAMES: int = 600

var _progress_path: String = "user://test_b4_progress_%d.cfg" % OS.get_process_id()
var _log_path: String = "user://test_b4_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_b4_best_%d.cfg" % OS.get_process_id()
var _real_economy: Economy = null


func real_time_tests() -> Array[String]:
	return ["test_b19_pause_freezes_the_bite"]


# --- Helpers -----------------------------------------------------------------

func _near(actual: float, expected: float, slack: float = EPS) -> bool:
	return absf(actual - expected) <= slack


func _layout(viewport: Vector2 = Vector2(1080.0, 1920.0)) -> PoolLayout:
	return PoolLayout.new(Balance.load_default(), viewport)


func _view(viewport: Vector2 = Vector2(1080.0, 1920.0)) -> SharkView:
	var view: SharkView = (load(VIEW_SCENE) as PackedScene).instantiate() as SharkView
	tree().root.add_child(view)
	view.set_process(false)
	view.reduce_motion = false
	view.setup(_layout(viewport), Balance.load_default())
	return view


func _piece(at: Vector2, size: int = 4, viewport: Vector2 = Vector2(1080.0, 1920.0)) -> Piece:
	var balance: Balance = Balance.load_default()
	var piece: Piece = Piece.create_from_code(size, balance, _layout(viewport), CreatureTextures.new())
	piece.freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	piece.freeze = true
	piece.collision_layer = 0
	piece.collision_mask = 0
	piece.position = at
	tree().root.add_child(piece)
	return piece


func _free(node: Variant) -> void:
	if node != null and is_instance_valid(node):
		var n: Node = node
		if n.get_parent() != null:
			n.get_parent().remove_child(n)
		n.free()


func _advance(view: SharkView, seconds: float) -> void:
	var left: float = seconds
	while left > 0.0000001:
		var step: float = minf(STEP_S, left)
		view.advance(step)
		left -= step


## A view whose warning ran to the bite at `at` (entered from `side`), with
## the piece's picture handed over; returns [view, piece].
func _bitten(side: int, at: Vector2, viewport: Vector2 = Vector2(1080.0, 1920.0)) -> Array:
	var view: SharkView = _view(viewport)
	var piece: Piece = _piece(at, 4, viewport)
	view.show_warning(piece, side, 3.0)
	_advance(view, 3.0)
	view.show_bite(piece.position, piece.visual)
	return [view, piece]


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


func _clear_pool(game: Node2D) -> void:
	for piece: Piece in game._pool_pieces():
		game._remove_piece(piece)


## A shark level with an empty pool and one clownfish at x 40 units.
func _game_with_piece() -> Array:
	var game: Node2D = await _boot()
	assert_true(game.prepare_level("2-3"), "2-3 starts")
	game.begin_play()
	await step_physics(1)
	_clear_pool(game)
	var radius: float = game.balance.radius_units(4)
	var piece: Piece = game._create_pool_piece(4, Vector2(game.layout.units_to_x(40.0), game.layout.height_to_y(radius)), Vector2.ZERO)
	await step_physics(2)
	game.shark_view.reduce_motion = false
	return [game, piece]


# --- The art (B19, B22) -------------------------------------------------------

## 8.1, 8.4: the exporter's files are what the game loads, at today's drawn
## sizes x the export scale; the two bite pictures share one canvas (one scale,
## one pivot at the mouth).
func test_art_exports_match_the_committed_files() -> bool:
	var tool: Object = ExportTool.new()
	tool.set("write", false)
	assert_eq(tool.call("run"), 0, "the exporter runs")
	var images: Dictionary = tool.get("images")
	for file: String in images:
		var committed: Image = Image.load_from_file(ProjectSettings.globalize_path("res://assets/levels/" + file))
		committed.convert(Image.FORMAT_RGBA8)
		var built: Image = images[file]
		assert_eq(committed.get_size(), built.get_size(), "%s: the committed size" % file)
		assert_true(committed.get_data() == built.get_data(), "%s: the committed pixels are the exporter's" % file)
	assert_eq(ExportTool.EXPORT_SCALE, SharkView.ART_EXPORT_SCALE, "the view knows the export scale")
	var glide: Texture2D = SharkView.GLIDE_TEXTURE
	assert_eq(glide.get_width(), roundi(360.0 * ExportTool.EXPORT_SCALE), "glide 360 px wide x the export scale")
	assert_true(glide.get_width() * 1080 / 360 >= 1440, "sharp on a 1440 px wide screen")
	var open: Texture2D = SharkView.MOUTH_OPEN_TEXTURE
	var closed: Texture2D = SharkView.MOUTH_CLOSED_TEXTURE
	assert_eq(open.get_size(), closed.get_size(), "the bite pictures share one canvas")
	var open_box: Rect2i = (images[ExportTool.OPEN_FILE] as Image).get_used_rect()
	assert_true(absi(open_box.size.x - roundi(360.0 * ExportTool.EXPORT_SCALE)) <= 2, "the pose's drawing is 360 px wide x the scale (%d)" % open_box.size.x)
	assert_eq(CurrentView.CHEVRON_TEXTURE.get_size(), Vector2(128.0, 128.0) * ExportTool.EXPORT_SCALE, "chevron box 128")
	assert_eq(CurrentView.STREAK_TEXTURE.get_size(), Vector2(96.0, 32.0) * ExportTool.EXPORT_SCALE, "streak box 96 x 32")
	tool.free()
	return true


## 8.4: the painted chevron and streak carry the deep-blue rim (RGB 8, 78,
## 150) around the art, so they read on bright water.
func test_b22_current_art_has_the_deep_blue_rim() -> bool:
	for file: String in [ExportTool.CHEVRON_FILE, ExportTool.STREAK_FILE]:
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path("res://assets/levels/" + file))
		img.convert(Image.FORMAT_RGBA8)
		var w: int = img.get_width()
		var h: int = img.get_height()
		# Walk down the middle column from the top: the first visible pixels are the rim's deep blue.
		var x: int = w / 2
		var found: bool = false
		for y: int in h:
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.3:
				found = c.b > c.r + 0.2 and c.b > c.g + 0.1 and c.r < 0.25
				break
		assert_true(found, "%s: the outer edge is the deep-blue rim" % file)
	return true


# --- The review renderer ------------------------------------------------------

## tools/render_events_review.gd parses and runs every shot headless without a
## frame (capture off): the 15 pictures and, with --frames, the whole visit at
## 60 fps; its warning is the play timing.
func test_review_renderer_runs_without_capture() -> bool:
	var script: GDScript = load("res://tools/render_events_review.gd") as GDScript
	assert_true(script != null and script.can_instantiate(), "the renderer parses")
	var review: Variant = script.Review.new(tree(), "res://.godot/sou262_review_dry_run")
	review.capture = false
	review.frames = true
	var time_scale: float = Engine.time_scale
	# The renderer's stand-ins swap the shared power-ups' economy for an in-memory one: put it back after.
	var shared_economy: Economy = PowerUps._shared.economy if PowerUps._shared != null else null
	var code: int = await review.run_review()
	if PowerUps._shared != null and shared_economy != null:
		PowerUps._shared.economy = shared_economy
	assert_eq(Engine.time_scale, time_scale, "the time scale is given back")
	assert_eq(code, 0, "it runs every shot")
	assert_eq((review.written as Array).size(), 15, "15 pictures")
	assert_eq(float(script.Review.WARNING_S), Balance.load_default().get_float("shark_warn_s"), "the warning is shark_warn_s")
	assert_eq((script.Review.KEY_TIMES as Array).size(), 10, "10 key frames")
	return true


# --- B19: the shark -----------------------------------------------------------

## 8.1: full colour (alpha 1, no tint), 360 px wide x the pool's scale, facing
## its swim; an entry from the right is mirrored.
func test_b19_the_swimming_shark_is_in_full_colour_and_mirrors() -> bool:
	for side: int in [-1, 1]:
		var view: SharkView = _view()
		var piece: Piece = _piece(Vector2(540.0, 1500.0))
		view.show_warning(piece, side, 3.0)
		_advance(view, 1.5)
		assert_true(view.is_silhouette_visible(), "side %d: it shows" % side)
		assert_true(_near(view.silhouette_alpha(), 1.0), "side %d: alpha 1 (was 0.35 / 0.45)" % side)
		assert_eq(view.get_node("%Glide").modulate, Color.WHITE, "side %d: no tint, full colour" % side)
		assert_true(_near(view.silhouette_width(), 360.0, 0.5), "side %d: 360 px wide" % side)
		assert_eq(view.silhouette_faces_left(), side > 0, "side %d: faces its swim" % side)
		assert_eq(view.facing(), -side, "side %d: facing" % side)
		_free(view)
		_free(piece)
	var big: SharkView = _view(Vector2(1440.0, 2560.0))
	var piece2: Piece = _piece(Vector2(700.0, 2000.0), 4, Vector2(1440.0, 2560.0))
	big.show_warning(piece2, -1, 3.0)
	_advance(big, 1.5)
	var scale: float = _layout(Vector2(1440.0, 2560.0)).pixels_per_unit / _layout().pixels_per_unit
	assert_true(_near(big.silhouette_width(), 360.0 * scale, 0.5), "it scales with the pool (%.1f)" % big.silhouette_width())
	_free(big)
	_free(piece2)
	return true


## 8.1: in the last 0.25 s of the warning the shark tilts down toward its
## facing side (to about 52 degrees) and rushes, accelerating, from the band
## to the target.
func test_b19_the_dive_tilts_and_rushes_to_the_target() -> bool:
	for side: int in [-1, 1]:
		var view: SharkView = _view()
		var at: Vector2 = Vector2(540.0, 1500.0)
		var piece: Piece = _piece(at)
		view.show_warning(piece, side, 3.0)
		_advance(view, 2.74)
		assert_true(_near(view.silhouette_rotation(), 0.0), "side %d: level before the dive" % side)
		assert_true(absf(view.silhouette_position().y - view.band_y()) <= 7.0, "side %d: in the band" % side)
		_advance(view, 0.135)
		var half: float = view.dive_share()
		assert_true(half > 0.2 and half < 0.3, "side %d: halfway in time, a quarter of the way (accelerating): %.3f" % [side, half])
		var y_half: float = view.silhouette_position().y
		assert_true(y_half > view.band_y() + 10.0 and y_half < at.y - 10.0, "side %d: on the way down" % side)
		_advance(view, 0.125)
		assert_true(_near(view.dive_share(), 1.0), "side %d: the dive is done at the bite" % side)
		assert_true(_near(view.silhouette_position().y, at.y, 0.5), "side %d: at the target's height" % side)
		assert_true(_near(view.silhouette_position().x, at.x, 0.5), "side %d: at the target's x" % side)
		var tilt: float = view.silhouette_rotation()
		assert_true(_near(absf(rad_to_deg(tilt)), rad_to_deg(SharkView.DIVE_TILT), 0.1), "side %d: about 52 degrees" % side)
		assert_true(signf(tilt) == float(-side), "side %d: tilted toward its facing side (nose down)" % side)
		assert_true(view.glide_scale() > 1.05, "side %d: closer, so a little larger" % side)
		_free(view)
		_free(piece)
	return true


## 8.1 Open: the open pose pops 0.55 to 1.18; the creature's picture shows in
## the mouth, in front of the pose, shrinking to 0.42. Snap at 0.14: the
## closed mouth, squashed 1.24 x 0.78, springs back to 1 within 0.21 s; the
## picture is freed.
func test_b19_open_and_snap() -> bool:
	var setup: Array = _bitten(-1, Vector2(540.0, 1500.0))
	var view: SharkView = setup[0]
	var piece: Piece = setup[1]
	var picture: Node2D = piece.visual
	assert_true(view.is_pose_visible() and view.is_mouth_open(), "open at t = 0")
	assert_true(_near(view.pose_scale(), SharkView.POP_FROM), "pops from 0.55")
	assert_true(not view.is_silhouette_visible(), "the pose replaces the swimming shark")
	assert_eq(view.prey(), picture, "the creature's picture is in the view")
	var bite: Node = view.get_node("%Bite")
	assert_true(view.get_node("%Prey").get_index() > view.get_node("%Pose").get_index(), "the picture is in front of the pose")
	assert_true(view.get_node("%Fx").get_index() < view.get_node("%Pose").get_index(), "the effect is behind the pose")
	assert_eq(picture.get_parent(), view.get_node("%Prey"), "its parent is the view's prey layer")
	assert_true(picture.get_parent().get_parent() == bite, "inside the bite's clip")
	_advance(view, 0.12)
	assert_true(_near(view.pose_scale(), SharkView.POP_TO, 0.002), "at 1.18 by 0.12 s (%.3f)" % view.pose_scale())
	assert_true(view.is_mouth_open(), "still open")
	_advance(view, 0.01)
	assert_true(_near(picture.scale.x, SharkView.PREY_SHRINK_TO, 0.002), "the creature shrank to 0.42")
	assert_true(view.prey() != null, "still shown before the snap")
	_advance(view, 0.0101)
	assert_true(not view.is_mouth_open(), "closed at 0.14")
	assert_eq(view.prey(), null, "the picture is gone at the snap")
	assert_true(not is_instance_valid(picture) or picture.is_queued_for_deletion(), "and freed")
	var squash: Vector2 = view.pose_squash()
	assert_true(_near(squash.x, SharkView.SNAP_SQUASH.x, 0.02) and _near(squash.y, SharkView.SNAP_SQUASH.y, 0.02), "squashed 1.24 x 0.78 (%s)" % squash)
	_advance(view, 0.21)
	assert_true(_near(view.pose_squash().x, 1.0, 0.01) and _near(view.pose_squash().y, 1.0, 0.01), "back to 1 by 0.35 (%s)" % view.pose_squash())
	_free(view)
	_free(piece)
	return true


## 8.1 Snap effect: one ring (180 to 520 px over 0.28 s), 10 strokes (0.2 s),
## 8 droplets 40 to 56 px (0.5 s), the 8 burps on fx_bubble; their lifetimes.
func test_b19_snap_effect_counts_sizes_and_lifetimes() -> bool:
	var setup: Array = _bitten(-1, Vector2(540.0, 1500.0))
	var view: SharkView = setup[0]
	var empty: Dictionary = view.fx_counts()
	assert_eq(int(empty["ring"]) + int(empty["strokes"]) + int(empty["droplets"]) + int(empty["burps"]), 0, "nothing before the snap")
	_advance(view, SharkView.SNAP_AT + 0.01)
	var counts: Dictionary = view.fx_counts()
	assert_eq(int(counts["ring"]), 1, "one ring")
	assert_eq(int(counts["strokes"]), 10, "10 strokes")
	assert_eq(int(counts["droplets"]), 8, "8 droplets")
	assert_eq(int(counts["burps"]), Balance.load_default().get_int("shark_gulp_particles"), "the 8 burps")
	assert_true(_near(SharkView.ring_at(0.0).x, 180.0) and _near(SharkView.ring_at(SharkView.RING_S).x, 520.0), "the ring grows 180 to 520")
	assert_true(_near(SharkView.ring_at(SharkView.RING_S).y, 0.0), "and fades out")
	for index: int in 8:
		var px: float = SharkView.droplet_px(index)
		assert_true(px >= 40.0 and px <= 56.0, "droplet %d: 40 to 56 px (%.0f)" % [index, px])
		assert_true(view.burp_px(index) >= 12.0 and view.burp_px(index) <= 28.0, "burp %d: 12 to 28 px" % index)
	var sides: Array[float] = []
	for index: int in 8:
		var early: Vector2 = SharkView.droplet_at(index, 0.1)[0]
		var before_end: Vector2 = SharkView.droplet_at(index, 0.45)[0]
		var end: Vector2 = SharkView.droplet_at(index, SharkView.DROPLET_S)[0]
		sides.append(signf(early.x))
		assert_true(early.y < 0.0, "droplet %d: thrown up" % index)
		assert_true(end.y > before_end.y, "droplet %d: falling at the end" % index)
	assert_true(sides.has(-1.0) and sides.has(1.0), "to both sides")
	_advance(view, 0.2)
	assert_eq(int(view.fx_counts()["strokes"]), 0, "the strokes are gone after 0.2 s")
	# The bite's clock holds at 0.35 s until the leave starts.
	view.show_leave(-1)
	_advance(view, 0.08)
	assert_eq(int(view.fx_counts()["ring"]), 0, "the ring is gone after 0.28 s")
	_advance(view, 0.22)
	assert_eq(int(view.fx_counts()["droplets"]), 0, "the droplets are gone after 0.5 s")
	_advance(view, 0.1)
	assert_eq(int(view.fx_counts()["burps"]), 0, "the burps are gone by 0.59 s")
	_free(view)
	_free(setup[1])
	return true


## 8.1 Chew and leave: two fading wobbles 0.35 to 0.59; then the pose shrinks
## away by 0.67 and only then the shark swims from the mouth up to its band and
## out through the far wall, behind the pieces; one 44 px burp rises; nothing
## is left after.
func test_b19_chew_and_leave_both_sides() -> bool:
	for side: int in [-1, 1]:
		var at: Vector2 = Vector2(540.0, 1500.0)
		var setup: Array = _bitten(side, at)
		var view: SharkView = setup[0]
		_advance(view, 0.35)
		view.show_leave(side)
		var wobble: float = 0.0
		for step: int in 24:
			_advance(view, 0.01)
			wobble = maxf(wobble, absf(view.pose_squash().x - 1.0))
		assert_true(wobble > 0.02 and wobble <= SharkView.CHEW_AMOUNT + EPS, "side %d: the chew wobbles (%.3f)" % [side, wobble])
		assert_true(_near(view.bite_time(), 0.59, 0.002), "side %d: b is 0.59" % side)
		assert_true(view.is_front_burp_visible(), "side %d: the burp rises" % side)
		_advance(view, 0.06)
		assert_true(view.is_pose_visible() and not view.is_silhouette_visible(), "side %d: at 0.65 the pose is still leaving, alone" % side)
		assert_true(view.pose_scale() < 0.8, "side %d: shrinking away (%.2f)" % [side, view.pose_scale()])
		_advance(view, 0.03)
		assert_true(not view.is_pose_visible(), "side %d: the pose is gone by 0.67" % side)
		assert_true(view.is_silhouette_visible(), "side %d: the shark swims out" % side)
		var y: float = view.silhouette_position().y
		assert_true(y < at.y and y > view.band_y(), "side %d: between the target and the band" % side)
		assert_true(signf(view.silhouette_rotation()) == float(side), "side %d: nose up toward its swim" % side)
		assert_eq(view.silhouette_faces_left(), side > 0, "side %d: still facing its swim" % side)
		var x: float = view.silhouette_position().x
		_advance(view, 0.1)
		assert_true(view.pose_alpha() < 0.01, "side %d: no pose" % side)
		assert_true((view.silhouette_position().x - x) * float(-side) > 0.0, "side %d: toward the far wall" % side)
		_advance(view, 0.18)
		assert_eq(view.phase(), SharkView.Phase.HIDDEN, "side %d: the leave ends at 0.95" % side)
		view.end_visit()
		_advance(view, SharkView.BITE_END)
		assert_true(not view.visible, "side %d: nothing left" % side)
		assert_true(_near(view.bite_time(), -1.0), "side %d: the bite is over" % side)
		_free(view)
		_free(setup[1])
	return true


## 8.1: everything of the effect stays inside the tank: the bite (pose,
## picture, effect, burp) is drawn under a clip of the tank's water body, and
## so is the swimming shark; for a target at each wall, the floor and the
## surface the effect is drawn, and over its life some positions would leave
## the tank without the clip (the droplets fly about 410 px).
func test_b19_the_effect_is_bound_to_the_tank() -> bool:
	var layout: PoolLayout = _layout()
	var water: PackedVector2Array = Effects.water_body_polygon(layout)
	var spots: Array[Vector2] = [
		Vector2(layout.left_x + 30.0, 1500.0), Vector2(layout.right_x - 30.0, 1500.0),
		Vector2(540.0, layout.floor_y - 30.0), Vector2(540.0, layout.wall_top_y + 30.0),
	]
	var outside: int = 0
	for at: Vector2 in spots:
		var setup: Array = _bitten(-1, at)
		var view: SharkView = setup[0]
		var bite: Polygon2D = view.bite_clip()
		assert_eq(bite.clip_children, CanvasItem.CLIP_CHILDREN_ONLY, "%s: the bite is clipped" % at)
		assert_eq(bite.polygon, water, "%s: to the tank's water body" % at)
		var swim: Polygon2D = view.swim_layer() as Polygon2D
		assert_eq(swim.clip_children, CanvasItem.CLIP_CHILDREN_ONLY, "%s: the swimming shark is clipped" % at)
		assert_eq(swim.polygon, water, "%s: to the same body" % at)
		for name: String in ["%Fx", "%Pose", "%Prey", "%FrontBurp"]:
			assert_true(bite.is_ancestor_of(view.get_node(name)), "%s: %s is inside the clip" % [at, name])
		_advance(view, SharkView.SNAP_AT + 0.05)
		assert_true(view.fx_positions().size() > 0, "%s: the effect is drawn" % at)
		# Every 60 fps frame of the effect's life (the leave starts at 0.35).
		var leaving: bool = false
		while view.bite_time() < SharkView.SNAP_AT + SharkView.DROPLET_S:
			for point: Vector2 in view.fx_positions():
				if not Geometry2D.is_point_in_polygon(point, water):
					outside += 1
			if not leaving and view.bite_time() >= 0.35 - 0.0001:
				view.show_leave(-1)
				leaving = true
			_advance(view, 1.0 / 60.0)
		_free(view)
		_free(setup[1])
	assert_true(outside > 0, "the clip is what keeps the droplets in (%d positions outside)" % outside)
	return true


## Board Operator review 2026-12-24: never two sharks at once. Stepped at 60
## fps from the warning's start to the end of the visit, for a bite and a
## denied visit, from both walls, with motion and with Reduce Motion: the
## swimming shark and the pose are never both visible. With motion the pose is
## gone by 0.67 s (a denied pose 0.08 s into the leave), the swimming shark is
## at full alpha within two frames after, and the leave still ends at 0.95 s.
func test_b19_never_two_sharks_at_once() -> bool:
	var frame: float = 1.0 / 60.0
	var bite_s: float = Balance.load_default().get_float("shark_bite_s")
	var leave_s: float = Balance.load_default().get_float("shark_leave_s")
	for reduce: bool in [false, true]:
		for denied: bool in [false, true]:
			for side: int in [-1, 1]:
				var tag: String = "%s, %s, side %d" % ["denied" if denied else "bite", "Reduce Motion" if reduce else "motion", side]
				var view: SharkView = _view()
				view.reduce_motion = reduce
				var at: Vector2 = Vector2(540.0, 1500.0)
				var piece: Piece = _piece(at)
				view.show_warning(piece, side, 3.0)
				var both: int = 0
				var steps: int = 0
				for _step: int in 180:
					view.advance(frame)
					if view.is_silhouette_visible() and view.is_pose_visible():
						both += 1
				if denied:
					view.show_denied(at)
				else:
					view.show_bite(at, piece.visual)
				# t from the bite, at 60 fps; the logic's events at 0.35 and 0.95.
				var t: float = 0.0
				var pose_gone_at: float = -1.0
				var full_at: float = -1.0
				var hidden_at: float = -1.0
				var left: bool = false
				while t < 1.1:
					view.advance(frame)
					t += frame
					steps += 1
					if not left and t >= bite_s - 0.0001:
						view.show_leave(side)
						left = true
					var shark: bool = view.is_silhouette_visible()
					var pose: bool = view.is_pose_visible()
					if shark and pose:
						both += 1
					if left and not pose and pose_gone_at < 0.0:
						pose_gone_at = t
					if shark and view.silhouette_alpha() >= 1.0 - EPS and full_at < 0.0:
						full_at = t
					if left and view.phase() == SharkView.Phase.HIDDEN and hidden_at < 0.0:
						hidden_at = t
				assert_eq(both, 0, "%s: never both visible (%d frames of %d)" % [tag, both, steps + 180])
				assert_true(hidden_at > 0.0 and absf(hidden_at - (bite_s + leave_s)) <= frame + EPS, "%s: the leave ends at 0.95 (%.3f)" % [tag, hidden_at])
				if not reduce:
					var gone_by: float = SharkView.SWIM_AT if not denied else bite_s + SharkView.POSE_EXIT_S
					assert_true(pose_gone_at > 0.0 and pose_gone_at <= gone_by + frame + EPS, "%s: the pose is gone by %.2f (%.3f)" % [tag, gone_by, pose_gone_at])
					assert_true(full_at > 0.0 and full_at - pose_gone_at <= 2.0 * frame + EPS, "%s: the swimming shark at full alpha within two frames (%.3f after)" % [tag, full_at - pose_gone_at])
				else:
					assert_true(full_at < 0.0, "%s: Reduce Motion: no swimming shark in the leave" % tag)
				_free(view)
				_free(piece)
	return true


## Board Operator review 2026-12-24: the face is never cut. For a target at
## each wall, each corner, the floor and the surface, the whole pose (its
## opaque drawing at its scale, squash and tilt) stays inside the tank in every
## 60 fps frame of the bite and of a denied visit; the mouth is moved in only as
## far as needed; the creature's picture travels from its place into the mouth
## while it shrinks; the effect and the leave start at the mouth; the dive aims
## at it. At 1440 x 2560 too.
func test_b19_the_whole_pose_stays_in_the_tank() -> bool:
	var frame: float = 1.0 / 60.0
	for viewport: Vector2 in [Vector2(1080.0, 1920.0), Vector2(1440.0, 2560.0)]:
		var layout: PoolLayout = _layout(viewport)
		var water: PackedVector2Array = Effects.water_body_polygon(layout)
		var radius: float = 30.0 * layout.pixels_per_unit / _layout().pixels_per_unit
		var mid: Vector2 = Vector2((layout.left_x + layout.right_x) * 0.5, (layout.wall_top_y + layout.floor_y) * 0.5)
		var spots: Dictionary = {
			"left wall": Vector2(layout.left_x + radius, mid.y), "right wall": Vector2(layout.right_x - radius, mid.y),
			"floor": Vector2(mid.x, layout.floor_y - radius), "surface": Vector2(mid.x, layout.wall_top_y + radius),
			"floor left corner": Vector2(layout.left_x + radius, layout.floor_y - radius),
			"floor right corner": Vector2(layout.right_x - radius, layout.floor_y - radius),
			"surface left corner": Vector2(layout.left_x + radius, layout.wall_top_y + radius),
			"surface right corner": Vector2(layout.right_x - radius, layout.wall_top_y + radius),
		}
		for name: String in spots:
			var at: Vector2 = spots[name]
			for denied: bool in [false, true]:
				var tag: String = "%s, %s, %dx%d" % [name, "denied" if denied else "bite", int(viewport.x), int(viewport.y)]
				var view: SharkView = _view(viewport)
				var piece: Piece = _piece(at, 4, viewport)
				view.show_warning(piece, -1, 3.0)
				_advance(view, 3.0)
				var mouth: Vector2 = view.mouth_position()
				assert_true(mouth.distance_to(at) > 1.0, "%s: the mouth is moved in" % tag)
				assert_true(_near(view.silhouette_position().x, mouth.x, 0.5) and _near(view.silhouette_position().y, mouth.y, 0.5), "%s: the dive ends at the mouth" % tag)
				var picture: Node2D = piece.visual
				if denied:
					view.show_denied(at)
				else:
					view.show_bite(at, picture)
					assert_true(picture.position.distance_to(at) < 0.01, "%s: the picture starts at its own place" % tag)
				var cut: int = 0
				var frames: int = 0
				var t: float = 0.0
				var left: bool = false
				while t < 0.95:
					view.advance(frame)
					t += frame
					if not left and t >= 0.35 - 0.0001:
						view.show_leave(-1)
						left = true
					if not denied and t < SharkView.SNAP_AT and t >= SharkView.PREY_SHRINK_S:
						assert_true(picture.position.distance_to(mouth) < 0.5, "%s: the picture is in the mouth" % tag)
					if not denied and t >= SharkView.SNAP_AT and t < SharkView.SNAP_AT + frame:
						assert_eq(view.fx_positions()[0], mouth, "%s: the ring starts at the mouth" % tag)
					if not view.is_pose_visible():
						continue
					frames += 1
					for corner: Vector2 in view.pose_corners():
						if not Geometry2D.is_point_in_polygon(corner, water):
							cut += 1
				assert_true(frames > 0, "%s: the pose was shown" % tag)
				assert_eq(cut, 0, "%s: the whole pose inside the tank in all %d frames" % [tag, frames])
				_free(view)
				_free(piece)
			# The leave starts at the mouth: just after SWIM_AT the swimming shark is there.
			var setup: Array = _bitten(-1, at, viewport)
			var leaver: SharkView = setup[0]
			_advance(leaver, 0.35)
			leaver.show_leave(-1)
			_advance(leaver, SharkView.SWIM_AT - 0.35 + 0.001)
			assert_true(leaver.is_silhouette_visible(), "%s: the shark swims out" % name)
			assert_true(leaver.silhouette_position().distance_to(leaver.mouth_position()) < 8.0, "%s: from the mouth (%.1f px)" % [name, leaver.silhouette_position().distance_to(leaver.mouth_position())])
			_free(leaver)
			_free(setup[1])
	# A target in the open water is not moved.
	var open: SharkView = _view()
	assert_eq(open.mouth_spot(Vector2(540.0, 1300.0)), Vector2(540.0, 1300.0), "in the open the mouth is the target's spot")
	_free(open)
	return true


## The view is moved in `_process`, so it and its swim layer opt out of
## physics interpolation: a new warning shows the marker on its new target in
## the first frame (the review's floor sheet showed it part of the way from the
## last target).
func test_b19_no_physics_interpolation() -> bool:
	var setup: Array = await _game_with_piece()
	var game: Node2D = setup[0]
	var view: SharkView = game.shark_view
	assert_eq(view.physics_interpolation_mode, Node.PHYSICS_INTERPOLATION_MODE_OFF, "the view opts out")
	assert_eq(view.swim_layer().physics_interpolation_mode, Node.PHYSICS_INTERPOLATION_MODE_OFF, "the swim layer too (in the world)")
	assert_true(not view.get_node("%Marker").is_physics_interpolated(), "the marker is not interpolated")
	assert_true(not view.swim_layer().get_child(0).is_physics_interpolated(), "the swimming shark is not interpolated")
	assert_true(game._pieces.get_child_count() == 0 or (game._pieces.get_child(0) as Node).is_physics_interpolated(), "the pieces still are")
	assert_true(not view.get_node("%Pose").is_physics_interpolated(), "the pose is not interpolated")
	await _shut_down(game)
	return true


## 8.1 Reduce Motion: no dive, pop, snap squash, strokes, ring, droplets or
## chew: the pose fades in open, shows the closed mouth at 0.14 and fades out;
## the burps as today (the ring of 8); no leave burp.
func test_b19_reduce_motion() -> bool:
	var view: SharkView = _view()
	view.reduce_motion = true
	var at: Vector2 = Vector2(540.0, 1500.0)
	var piece: Piece = _piece(at)
	view.show_warning(piece, -1, 3.0)
	_advance(view, 2.9)
	assert_true(_near(view.silhouette_rotation(), 0.0), "no dive tilt")
	assert_true(_near(view.silhouette_position().y, view.band_y()), "still in the band")
	_advance(view, 0.1)
	view.show_bite(at, piece.visual)
	_advance(view, 0.02)
	assert_true(view.is_mouth_open(), "open")
	assert_true(view.pose_alpha() > 0.0 and view.pose_alpha() < 1.0, "fading in")
	assert_eq(view.pose_squash(), Vector2.ONE, "no pop")
	_advance(view, 0.13)
	assert_true(not view.is_mouth_open(), "then closed")
	assert_eq(view.pose_squash(), Vector2.ONE, "no snap squash")
	var counts: Dictionary = view.fx_counts()
	assert_eq(int(counts["ring"]) + int(counts["strokes"]) + int(counts["droplets"]), 0, "no ring, strokes or droplets")
	assert_eq(int(counts["burps"]), 8, "the burps as today")
	view.show_leave(-1)
	_advance(view, 0.1)
	assert_eq(view.pose_squash(), Vector2.ONE, "no chew")
	assert_true(view.pose_alpha() < 1.0, "fading out")
	assert_true(not view.is_front_burp_visible(), "no leave burp")
	_free(view)
	_free(piece)
	return true


## `cancel()` and `clear()` in any phase leave no node behind, the creature's
## picture included.
func test_b19_cancel_and_clear_leave_no_node() -> bool:
	for how: String in ["cancel", "clear"]:
		for at_s: float in [-1.0, 0.05, 0.2, 0.5]:
			var view: SharkView = _view()
			var piece: Piece = _piece(Vector2(540.0, 1500.0))
			var picture: Node2D = piece.visual
			var nodes: int = _count_nodes(view)
			view.show_warning(piece, -1, 3.0)
			_advance(view, 2.0)
			if at_s >= 0.0:
				_advance(view, 1.0)
				view.show_bite(piece.position, picture)
				_advance(view, minf(at_s, 0.35))
				if at_s > 0.35:
					view.show_leave(-1)
					_advance(view, at_s - 0.35)
			view.call(how)
			var tag: String = "%s at %s" % [how, "warning" if at_s < 0.0 else "b %.2f" % at_s]
			assert_eq(view.prey(), null, "%s: no picture" % tag)
			if at_s >= 0.0:
				assert_true(not is_instance_valid(picture) or picture.is_queued_for_deletion(), "%s: the picture is freed" % tag)
			var counts: Dictionary = view.fx_counts()
			assert_eq(int(counts["ring"]) + int(counts["strokes"]) + int(counts["droplets"]) + int(counts["burps"]), 0, "%s: no effect" % tag)
			_advance(view, SharkView.FADE_S + 0.01)
			assert_eq(view.phase(), SharkView.Phase.HIDDEN, "%s: hidden" % tag)
			assert_true(not view.visible, "%s: the view is hidden" % tag)
			await tree().process_frame
			assert_eq(_count_nodes(view), nodes, "%s: no node left behind" % tag)
			_free(view)
			_free(piece)
	return true


func _count_nodes(node: Node) -> int:
	var count: int = 1
	for child: Node in node.get_children():
		count += _count_nodes(child)
	return count


## In the game: the swimming shark is drawn behind the pieces and in front of
## the pool background; the marker, pose and effect above the pieces. At the
## bite the piece is out of the simulation at once while its picture shows in
## the mouth; the picture is freed by 0.14 s, on a cancel and on Restart.
func test_b19_in_game_draw_order_and_the_bitten_piece() -> bool:
	var setup: Array = await _game_with_piece()
	var game: Node2D = setup[0]
	var piece: Piece = setup[1]
	var view: SharkView = game.shark_view
	# The test drives the view's clock: a slow frame at the test speed can pass
	# more than SNAP_AT of game time in one `_process` and free the picture.
	view.set_process(false)
	var world: Node2D = game._world
	var swim: Node2D = view.swim_layer()
	assert_eq(swim.get_parent(), world, "the swimming shark is in the world")
	assert_true(swim.get_index() < game._pieces.get_index(), "behind the pieces")
	assert_true(swim.get_index() > game._pool_background.get_index(), "in front of the pool background")
	assert_true(swim.get_index() > game._pool_view.get_index(), "and of the water")
	assert_true(view.get_index() > game._pieces.get_index(), "the marker, pose and effect above the pieces")
	var picture: Node2D = piece.visual
	var at: Vector2 = piece.position
	game._on_shark_bit(piece, at)
	assert_true(not game._pool_pieces().has(piece), "the piece is out of the pool at t = 0")
	assert_true(piece.is_queued_for_deletion(), "and freed")
	assert_eq(view.prey(), picture, "its picture shows in the mouth")
	assert_true(picture.is_inside_tree() and picture.visible, "on screen")
	await tree().process_frame
	await step_physics(1)
	assert_true(is_instance_valid(picture), "the picture outlives the piece")
	view.advance(SharkView.SNAP_AT)
	await tree().process_frame
	assert_true(not is_instance_valid(picture), "freed by 0.14 s")
	# A cancel mid-bite.
	var radius: float = game.balance.radius_units(4)
	var second: Piece = game._create_pool_piece(4, Vector2(game.layout.units_to_x(60.0), game.layout.height_to_y(radius)), Vector2.ZERO)
	await step_physics(1)
	var second_picture: Node2D = second.visual
	game._on_shark_bit(second, second.position)
	game._on_shark_cancelled()
	await tree().process_frame
	assert_true(not is_instance_valid(second_picture), "freed on a cancel")
	# Restart mid-bite.
	var third: Piece = game._create_pool_piece(4, Vector2(game.layout.units_to_x(30.0), game.layout.height_to_y(radius)), Vector2.ZERO)
	await step_physics(1)
	var third_picture: Node2D = third.visual
	game._on_shark_bit(third, third.position)
	game.restart()
	await tree().process_frame
	assert_true(not is_instance_valid(third_picture), "freed on Restart")
	assert_true(not view.visible and not swim.visible, "nothing of the shark after Restart")
	await _shut_down(game)
	assert_true(not is_instance_valid(swim), "the swimming shark goes with the game")
	return true


## Pause (a paused tree) freezes the bite: its clock, the pose and the effect.
func test_b19_pause_freezes_the_bite() -> bool:
	var setup: Array = await _game_with_piece()
	var game: Node2D = setup[0]
	var piece: Piece = setup[1]
	var view: SharkView = game.shark_view
	# The test moves the bite to just after the snap itself, with no frame in
	# between, so a slow frame cannot carry it past the effect.
	view.set_process(false)
	game._on_shark_bit(piece, piece.position)
	view.advance(SharkView.SNAP_AT + 0.02)
	assert_true(_near(view.bite_time(), SharkView.SNAP_AT + 0.02), "just after the snap")
	game._set_paused(true)
	view.set_process(true)
	var held: float = view.bite_time()
	var counts: Dictionary = view.fx_counts()
	assert_true(int(counts["ring"]) > 0 and int(counts["burps"]) > 0, "the effect is live")
	for _frame: int in 20:
		await tree().process_frame
	assert_eq(view.bite_time(), held, "the bite's clock is frozen")
	assert_eq(view.fx_counts(), counts, "the effect is frozen")
	game._set_paused(false)
	# Unpaused, the same `_process` runs the clock again.
	await _wait_until(func() -> bool: return view.bite_time() != held, 10)
	assert_true(view.bite_time() != held, "the clock runs again after Pause")
	await _shut_down(game)
	return true


# --- B20: the bloom -----------------------------------------------------------

## 8.2: one wash polygon 0.25 at the floor to 0.08 at the surface (no bands);
## 24 mote texture rects of fx_mote; none under Reduce Motion.
func test_b20_bloom_wash_and_motes() -> bool:
	var view: BloomView = BloomView.new()
	tree().root.add_child(view)
	view.set_process(false)
	view.setup(_layout(), Balance.load_default())
	view.presence_source = func() -> float: return 1.0
	view.reduce_motion = true
	view.advance(0.1)
	var colours: PackedColorArray = view.wash_colours()
	assert_eq(colours.size(), 4, "one polygon of 4 vertex colours")
	assert_true(_near(colours[0].a, 0.08) and _near(colours[1].a, 0.08), "0.08 at the surface")
	assert_true(_near(colours[2].a, 0.25) and _near(colours[3].a, 0.25), "0.25 at the floor")
	assert_eq(colours[2].to_html(false), BloomView.GLOW_COLOUR.to_html(false), "the gold-green wash")
	assert_eq(view.mote_rects().size(), 0, "Reduce Motion: no motes")
	view.reduce_motion = false
	var rects: Array[Rect2] = view.mote_rects()
	assert_eq(rects.size(), Balance.load_default().get_int("bloom_mote_max"), "24 motes")
	for rect: Rect2 in rects:
		assert_true(rect.size.x >= 14.0 - EPS and rect.size.x <= 28.0 + EPS, "a mote box of 4 x its 3.5 to 7 px radius (%.1f)" % rect.size.x)
	assert_eq(BloomView.MOTE_TEXTURE.resource_path, "res://assets/fx/fx_mote.png", "fx_mote.png")
	assert_true(not ("BANDS" in (view.get_script() as Script).get_script_constant_map()), "no bands")
	_free(view)
	return true


## 8.2: a bloom merge's golden pop is 8 sparkle.png in BLOOM_GOLD (24 to 40
## px), bursting 120 px out with Classic's rise over 0.5 s and fading from 0.4.
func test_b20_golden_pop_is_8_gold_sparkles() -> bool:
	var balance: Balance = Balance.load_default()
	var effects: Effects = Effects.new()
	tree().root.add_child(effects)
	effects.setup(balance, _layout())
	effects.reduce_motion = false
	var at: Vector2 = Vector2(540.0, 900.0)
	var radius: float = 60.0
	var drawn: Array[Sprite2D] = effects.golden_pop(at, radius)
	assert_eq(drawn.size(), 8, "8 sparkles")
	for sprite: Sprite2D in drawn:
		assert_eq(sprite.texture.resource_path, Effects.SPARKLE_TEXTURE_PATH, "sparkle.png")
		assert_eq(Color(sprite.modulate, 1.0), Effects.BLOOM_GOLD, "in BLOOM_GOLD")
		var side: float = float(maxi(sprite.texture.get_width(), sprite.texture.get_height())) * sprite.scale.x
		assert_true(side >= 24.0 * 0.7 - EPS and side <= 40.0 * 1.2 + EPS, "a 24 to 40 px box, twinkling (%.1f)" % side)
	effects.advance_fx(0.2)
	assert_true(_near(drawn[0].modulate.a, 1.0), "full before 0.4 of the life")
	effects.advance_fx(0.15)
	assert_true(drawn[0].modulate.a < 1.0 and drawn[0].modulate.a > 0.0, "fading after 0.4")
	var far: float = 0.0
	for sprite: Sprite2D in drawn:
		far = maxf(far, sprite.position.distance_to(at))
	# 120 px out plus Classic's 40 % rise.
	assert_true(far <= radius + 120.0 * (1.0 + Effects.CLASSIC_RISE) + 1.0, "within the 120 px burst and its rise (%.1f)" % far)
	assert_true(far >= radius + 100.0, "it bursts out (%.1f)" % far)
	effects.advance_fx(0.16)
	var live: int = 0
	for sprite: Sprite2D in effects.classic_particles():
		if sprite.has_meta(Effects.META_GOLDEN_POP):
			live += 1
	assert_eq(live, 0, "gone after 0.5 s")
	effects.queue_free()
	return true


# --- B21: slack water ---------------------------------------------------------

## 8.3: 5 glints appear when calm() reaches 0.5 and go under it; the calm line
## is 8 px at 0.8 x calm; none with Reduce Motion.
func test_b21_slack_glints_and_calm_line() -> bool:
	var view: PoolView = PoolView.new()
	tree().root.add_child(view)
	view.set_process(false)
	var layout: PoolLayout = _layout()
	view.setup(layout, Balance.load_default())
	var calm: Array[float] = [0.0]
	view.calm_source = func() -> float: return calm[0]
	assert_eq(view.glints().size(), 0, "no glints with no calm")
	assert_eq(view.calm_line(), Vector2(8.0, 0.0), "the calm line is not drawn")
	calm[0] = 0.49
	assert_eq(view.glints().size(), 0, "none under 0.5")
	calm[0] = 0.5
	assert_eq(view.glints().size(), 5, "5 at 0.5")
	calm[0] = 1.0
	assert_true(_near(view.calm_line().x, 8.0) and _near(view.calm_line().y, 0.8), "8 px at 0.8")
	var xs: Array[float] = []
	var brightest: float = 0.0
	for step: int in 30:
		view._time = float(step) * 0.05
		for glint: Array in view.glints():
			var side: float = float(glint[1])
			assert_true(side >= 16.0 * 0.6 - EPS and side <= 24.0 + EPS, "a 16 to 24 px box, twinkling (%.1f)" % side)
			assert_true(float(glint[2]) <= 0.7 + EPS, "white at most 0.7 x calm")
			brightest = maxf(brightest, float(glint[2]))
			assert_true(_near((glint[0] as Vector2).y, layout.wall_top_y), "on the surface line")
			if step == 0:
				xs.append((glint[0] as Vector2).x)
	assert_true(brightest > 0.6, "they twinkle up to 0.7")
	for index: int in 5:
		var share: float = (xs[index] - layout.left_x) / (layout.right_x - layout.left_x)
		assert_true(_near(share, PoolView.GLINT_X[index]), "glint %d at %.0f %%" % [index, PoolView.GLINT_X[index] * 100.0])
	var alphas: Array[float] = []
	view._time = 0.3
	for glint: Array in view.glints():
		alphas.append(float(glint[2]))
	assert_true(alphas.max() - alphas.min() > 0.1, "their phases are spread")
	view.reduce_motion = true
	assert_eq(view.glints().size(), 0, "Reduce Motion: no glints")
	_free(view)
	return true


# --- B22: the current ---------------------------------------------------------

## 8.4: the band's top and bottom 48 px fade to 0 (no 4 px line; Board
## Operator review 2026-12-24: 12 px still read as a hard rectangle); the
## moving stripes have soft left and right edges and the same strength in the
## middle; the chevrons and streaks are the painted PNGs.
func test_b22_current_band_feather_and_painted_art() -> bool:
	var view: CurrentView = (load(CURRENT_SCENE) as PackedScene).instantiate() as CurrentView
	tree().root.add_child(view)
	view.set_process(false)
	view.setup(_layout(), Balance.load_default())
	view.show_gust(1, 3)
	assert_true(_near(view.band_feather_px(), 48.0), "a 48 px feather")
	var height: float = view.band_rect().size.y
	assert_true(height > 48.0 * 3.0 - EPS, "the band keeps a solid middle (%.0f px)" % height)
	assert_true(_near(view.band_profile_at(0.0), 0.0) and _near(view.band_profile_at(height), 0.0), "0 at both edges")
	assert_true(_near(view.band_profile_at(24.0), 0.5), "half way through the feather")
	assert_true(_near(view.band_profile_at(48.0), 1.0) and _near(view.band_profile_at(height * 0.5), 1.0), "full inside")
	var stripe: float = CurrentView.WASH_STRIPE_PX
	assert_true(_near(view.stripe_profile_at(0.0), 0.0) and _near(view.stripe_profile_at(stripe), 0.0), "stripes: 0 at both sides")
	assert_true(view.stripe_profile_at(stripe * 0.15) > 0.0 and view.stripe_profile_at(stripe * 0.15) < 1.0, "a soft edge")
	assert_true(_near(view.stripe_profile_at(stripe * 0.5), 1.0), "full in the middle")
	# Round 3's core over its half-bright shoulder.
	var round3: float = 1.0 - (1.0 - 0.16) * (1.0 - 0.08)
	assert_true(_near(CurrentView.WASH_STRIPE_PEAK_ALPHA, round3), "the same strength in the middle (%.3f)" % CurrentView.WASH_STRIPE_PEAK_ALPHA)
	assert_true(_near(CurrentView.WASH_SPEED_UNITS, 60.0), "the same speed")
	assert_true(not ("BAND_EDGE_PX" in (view.get_script() as Script).get_script_constant_map()), "no edge lines")
	assert_eq(CurrentView.CHEVRON_TEXTURE.resource_path, "res://assets/levels/current_chevron.png", "the painted chevron")
	assert_eq(CurrentView.STREAK_TEXTURE.resource_path, "res://assets/levels/current_streak.png", "the painted streak")
	assert_eq(view.chevron_count(), 3, "chevrons as today")
	assert_true(view.streak_count() > 0, "streaks as today")
	_free(view)
	return true
