extends TestCase
## The hungry shark on screen (SOU-164; m3-design.md 5.2, 7.4, 8.1, 13
## M3-AC-35, 37, 38, 44; style sheet 21): the silhouette's glide from the
## entry wall in the band, its facing and how it follows the target; the
## marker on the target, its size, pulse and how it follows a moving piece
## and goes with it; the bite pose with the open mouth and the 8 burp
## bubbles; the denied pose with the closed mouth; the leave; the cancel;
## Reduce Motion; no touch capture; Pause; and, in the game, each state at
## the right time with its cue. Every wait is bounded.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const VIEW_SCENE: String = "res://scenes/game/shark_view.tscn"
const MAX_FRAMES: int = 600
## The view is stepped in this many seconds per call in the pure tests.
const STEP_S: float = 0.01

var _progress_path: String = "user://test_shark_view_progress_%d.cfg" % OS.get_process_id()
var _log_path: String = "user://test_shark_view_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_shark_view_best_%d.cfg" % OS.get_process_id()
var _real_economy: Economy = null


## The warning, the visit, the denied visit and the Pause freeze are sampled
## over process frames (see TestCase.real_time_tests).
func real_time_tests() -> Array[String]:
	return ["test_visit_on_screen", "test_denied_on_screen", "test_pause_freezes_the_view"]


# --- Helpers -----------------------------------------------------------------

func _near(actual: float, expected: float, slack: float) -> bool:
	return absf(actual - expected) <= slack


func _layout() -> PoolLayout:
	return PoolLayout.new(Balance.load_default(), Vector2(1080.0, 1920.0))


## A view on its own at the base 1080 x 1920 layout, with its own clock
## stopped so the test steps it.
func _view() -> SharkView:
	var view: SharkView = (load(VIEW_SCENE) as PackedScene).instantiate() as SharkView
	tree().root.add_child(view)
	view.set_process(false)
	var balance: Balance = Balance.load_default()
	view.setup(_layout(), balance)
	return view


## A target: a creature piece of `size`, frozen where it is put.
func _target(at: Vector2, size: int = 2) -> Piece:
	var balance: Balance = Balance.load_default()
	var piece: Piece = Piece.create_from_code(size, balance, _layout(), CreatureTextures.new())
	piece.freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	piece.freeze = true
	piece.collision_layer = 0
	piece.collision_mask = 0
	piece.position = at
	tree().root.add_child(piece)
	return piece


func _rest_scale(piece: Piece) -> float:
	return (piece.radius_px + SharkView.MARKER_GAP_PX) / SharkView.MARKER_RING_PX


func _free(node: Node) -> void:
	if is_instance_valid(node):
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.free()


func _advance(view: SharkView, seconds: float) -> void:
	var left: float = seconds
	while left > 0.0000001:
		var step: float = minf(STEP_S, left)
		view.advance(step)
		left -= step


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


func _drop_opening(game: Node2D) -> void:
	var layout: PoolLayout = game.layout
	for _index: int in game.balance.get_int_array("opening_sequence").size():
		await _wait_until(func() -> bool: return game._held != null, 120)
		game.pointer_pressed(Vector2(layout.units_to_x(50.0), layout.floor_y - 1.0), 0)
		game.pointer_released(0)
		_clear_pool(game)
		game._cooldown = 0.0
	await _wait_until(func() -> bool: return game._held != null, 120)


func _place(game: Node2D, code: int, x_units: float) -> Piece:
	var radius: float = game.balance.radius_units(code)
	var at: Vector2 = Vector2(game.layout.units_to_x(x_units), game.layout.height_to_y(radius))
	return game._create_pool_piece(code, at, Vector2.ZERO)


## Every Control of `node` and below, `node` included.
func _controls(node: Node) -> Array[Control]:
	var result: Array[Control] = []
	if node is Control:
		result.append(node as Control)
	for child: Node in node.get_children():
		result.append_array(_controls(child))
	return result


# --- The view on its own -----------------------------------------------------

func test_hidden_at_rest() -> bool:
	var view: SharkView = _view()
	assert_eq(view.phase(), SharkView.Phase.HIDDEN, "hidden")
	assert_true(not view.visible, "the node is hidden")
	assert_true(not view.is_silhouette_visible() and not view.is_marker_visible() and not view.is_pose_visible(), "nothing shows")
	_free(view)
	return true


## M3-AC-35: the silhouette enters from the left wall in the band (y 380 to
## 550 at 1920), faces right, glides to the target's x and follows it; the
## marker is on the target from the start and follows it.
func test_warning_from_the_left() -> bool:
	var view: SharkView = _view()
	var layout: PoolLayout = _layout()
	var target: Node2D = _target(Vector2(layout.units_to_x(60.0), layout.floor_y - 40.0))
	view.show_warning(target, -1, 3.0)
	_advance(view, 0.05)
	assert_true(view.is_silhouette_visible(), "the silhouette shows")
	assert_true(view.silhouette_position().x < layout.left_x + 100.0, "it starts at the left wall")
	assert_true(not view.silhouette_faces_left(), "it faces right")
	assert_true(view.band_y() >= 380.0 and view.band_y() <= 550.0, "it swims in the band of 7.4")
	assert_true(_near(view.silhouette_position().y, view.band_y(), 7.0), "at the band's height")
	assert_true(view.is_marker_visible(), "the marker shows")
	assert_eq(view.marker_position(), target.position, "on the target")
	_advance(view, SharkView.GLIDE_S)
	assert_true(_near(view.silhouette_position().x, target.position.x, 1.0), "the silhouette reached the target's x")
	assert_true(_near(view.silhouette_alpha(), 1.0, 0.001), "fully in")
	target.position.x = layout.units_to_x(30.0)
	target.position.y -= 50.0
	_advance(view, 0.05)
	assert_eq(view.marker_position(), target.position, "the marker follows the moving piece")
	assert_true(_near(view.silhouette_position().x, target.position.x, 1.0), "the silhouette follows its x")
	_free(view)
	_free(target)
	return true


## M3-AC-35: a visit from the right enters at the right wall facing left.
func test_warning_from_the_right() -> bool:
	var view: SharkView = _view()
	var layout: PoolLayout = _layout()
	var target: Node2D = _target(Vector2(layout.units_to_x(20.0), layout.floor_y - 40.0))
	view.show_warning(target, 1, 3.0)
	_advance(view, 0.05)
	assert_true(view.silhouette_position().x > layout.right_x - 100.0, "it starts at the right wall")
	assert_true(view.silhouette_faces_left(), "it faces left")
	_free(view)
	_free(target)
	return true


## Style sheet 21.3: the marker's ring sits 10 px outside the bubble (scale
## (radius + 10) / 108) and pulses at `shark_ring_pulse_hz`.
func test_marker_size_and_pulse() -> bool:
	var view: SharkView = _view()
	var target: Piece = _target(Vector2(500.0, 1500.0), 4)
	var rest: float = _rest_scale(target)
	assert_true(target.radius_px > 0.0, "a clownfish has a radius")
	view.show_warning(target, -1, 3.0)
	assert_true(_near(view.marker_scale(), rest, 0.001), "scale (radius + 10) / 108 at rest")
	_advance(view, 0.25)
	assert_true(view.marker_scale() > rest * 1.05, "a quarter period (2 Hz) later it is at the pulse's top")
	_advance(view, 0.25)
	assert_true(_near(view.marker_scale(), rest, 0.002), "back after half a second")
	_free(view)
	_free(target)
	return true


## 5.2: when the target goes (merged, popped, swept), the marker goes; the
## silhouette stays.
func test_marker_goes_with_the_target() -> bool:
	var view: SharkView = _view()
	var target: Node2D = _target(Vector2(500.0, 1500.0))
	var present: Array[bool] = [true]
	view.target_source = func() -> Variant: return target if present[0] else null
	view.show_warning(target, -1, 3.0)
	_advance(view, 0.5)
	assert_true(view.is_marker_visible(), "marked")
	present[0] = false
	_advance(view, 0.02)
	assert_true(not view.is_marker_visible(), "the marker goes with the target")
	assert_true(view.is_silhouette_visible(), "the shark still comes")
	_free(view)
	_free(target)
	return true


## M3-AC-37, 44: the bite shows the round pose with the open mouth over the
## piece's spot, then (SOU-262, phase4-effects.md 8.1) snaps shut with the 8
## burp bubbles; the silhouette and the marker are gone.
func test_bite_pose_and_burps() -> bool:
	var view: SharkView = _view()
	view.reduce_motion = false
	var target: Node2D = _target(Vector2(500.0, 1500.0))
	view.show_warning(target, -1, 3.0)
	_advance(view, 3.0)
	view.show_bite(target.position)
	_advance(view, 0.01)
	assert_true(view.is_pose_visible(), "the bite pose shows")
	assert_true(view.is_mouth_open(), "with the open mouth")
	assert_eq(view.pose_position(), target.position, "over the piece's spot")
	assert_true(view.pose_scale() < 1.0, "popping in")
	assert_eq(view.burp_count(), 0, "no burp before the snap")
	assert_true(not view.is_silhouette_visible(), "no silhouette")
	assert_true(not view.is_marker_visible(), "no marker")
	_advance(view, SharkView.SNAP_AT)
	assert_true(not view.is_mouth_open(), "the mouth snaps shut")
	assert_eq(view.burp_count(), 8, "8 burp bubbles at the snap")
	_advance(view, 0.2)
	assert_true(_near(view.pose_scale(), 1.0, 0.001), "full size by the end of the bite")
	view.show_leave(-1)
	_advance(view, SharkView.LEAVE_AT - 0.35 + 0.05)
	assert_true(view.is_silhouette_visible(), "the shark swims out")
	var x: float = view.silhouette_position().x
	_advance(view, 0.2)
	assert_true(view.silhouette_position().x > x, "toward the far (right) wall")
	_advance(view, 0.01)
	_advance(view, 0.31)
	assert_eq(view.phase(), SharkView.Phase.HIDDEN, "gone after 0.6 s")
	assert_true(not view.is_silhouette_visible() and not view.is_pose_visible(), "nothing left of the shark")
	_advance(view, 1.0)
	assert_eq(view.burp_count(), 0, "the burps are gone")
	assert_true(not view.visible, "hidden")
	_free(view)
	_free(target)
	return true


## M3-AC-38: a denied visit shows the pose with the closed mouth (the shrug),
## no burp.
func test_denied_pose() -> bool:
	var view: SharkView = _view()
	var target: Node2D = _target(Vector2(500.0, 1500.0))
	view.show_warning(target, 1, 3.0)
	_advance(view, 3.0)
	view.show_denied(Vector2(480.0, 1490.0))
	_advance(view, 0.1)
	assert_true(view.is_pose_visible(), "the shark arrives")
	assert_true(not view.is_mouth_open(), "with its mouth closed")
	assert_eq(view.burp_count(), 0, "nothing pops")
	assert_eq(view.pose_position(), Vector2(480.0, 1490.0), "where the target was")
	view.show_leave(1)
	_advance(view, 0.61)
	assert_eq(view.phase(), SharkView.Phase.HIDDEN, "it leaves in 0.6 s")
	_free(view)
	_free(target)
	return true


## 5.4: a cancel fades everything within 0.3 s and drops the burps.
func test_cancel_fades() -> bool:
	var view: SharkView = _view()
	var target: Node2D = _target(Vector2(500.0, 1500.0))
	view.show_warning(target, -1, 3.0)
	_advance(view, 1.0)
	view.cancel()
	assert_eq(view.phase(), SharkView.Phase.FADING, "fading")
	_advance(view, SharkView.FADE_S + 0.01)
	assert_eq(view.phase(), SharkView.Phase.HIDDEN, "hidden after the fade")
	assert_true(not view.is_silhouette_visible() and not view.is_marker_visible(), "nothing shows")
	view.show_warning(target, -1, 3.0)
	_advance(view, 3.0)
	view.show_bite(target.position)
	view.cancel()
	assert_eq(view.burp_count(), 0, "the burps go at once")
	_free(view)
	_free(target)
	return true


## 5.4 Reduce Motion: no glide (the silhouette is at the target's x and only
## fades in), no pulse, no surge; the marker stays.
func test_reduce_motion() -> bool:
	var view: SharkView = _view()
	view.reduce_motion = true
	var layout: PoolLayout = _layout()
	var target: Piece = _target(Vector2(layout.units_to_x(70.0), 1500.0))
	view.show_warning(target, -1, 3.0)
	_advance(view, 0.1)
	assert_true(_near(view.silhouette_position().x, target.position.x, 0.001), "no glide: at the target's x")
	assert_true(view.silhouette_alpha() > 0.0 and view.silhouette_alpha() < 1.0, "a plain fade in")
	assert_true(_near(view.silhouette_position().y, view.band_y(), 0.001), "no swim bob")
	assert_true(view.is_marker_visible(), "the marker stays")
	var rest: float = _rest_scale(target)
	_advance(view, 0.15)
	assert_true(_near(view.marker_scale(), rest, 0.0001), "no pulse")
	_advance(view, 3.0)
	view.show_bite(target.position)
	_advance(view, 0.02)
	assert_true(_near(view.pose_scale(), 1.0, 0.0001), "no surge")
	_free(view)
	_free(target)
	return true


## 7.4: the marker and the shark never catch a touch: the view has no
## Control at all.
func test_no_touch_capture() -> bool:
	var view: SharkView = _view()
	assert_eq(_controls(view).size(), 0, "no Control in the shark view")
	_free(view)
	return true


# --- In the game -------------------------------------------------------------

## 5.2, 8.1: in a shark level the warning shows the silhouette and the marker
## (on the piece, following it) with `shark_warn`; the bite shows the open
## mouth with `shark_gulp`; the leave ends with nothing on screen; a Pop tap
## on the marked piece still finds the piece (the marker catches nothing).
func test_visit_on_screen() -> bool:
	var game: Node2D = await _boot()
	assert_true(game.prepare_level("2-3"), "2-3 starts")
	game.begin_play()
	await step_physics(1)
	await _drop_opening(game)
	_clear_pool(game)
	var plankton: Piece = _place(game, 1, 25.0)
	await _wait_until(func() -> bool: return plankton.has_landed, 120)
	var view: SharkView = game.shark_view
	assert_not_null(view, "the game has a shark view")
	# The system's Reduce Motion may read on in a headless run: the bite's motion is checked here.
	view.reduce_motion = false
	assert_eq(_controls(view).size(), 0, "nothing in it catches a touch")
	game.sound.reset_counts()
	game.level_time = 19.9
	await _wait_until(func() -> bool: return game.shark.is_warning(), 30)
	assert_eq(game.sound.count(SoundStub.CUE_SHARK_WARN), 1, "shark_warn with the warning")
	await step_physics(20)
	assert_true(view.is_silhouette_visible(), "the silhouette shows in the warning")
	assert_true(view.is_marker_visible(), "the marker shows in the warning")
	assert_true(view.marker_position().distance_to(plankton.position) < 2.0, "the marker is on the piece")
	plankton.apply_central_impulse(Vector2(400.0 * plankton.mass, 0.0))
	await step_physics(10)
	await tree().process_frame
	if is_instance_valid(plankton):
		assert_true(view.marker_position().distance_to(plankton.position) < 12.0, "the marker follows the moving piece")
	await _wait_until(func() -> bool: return game.shark.phase == SharkEvent.Phase.BITE, 240)
	await tree().process_frame
	await tree().process_frame
	assert_true(view.is_pose_visible(), "the bite pose shows at the bite")
	if view.bite_time() < SharkView.SNAP_AT:
		assert_true(view.is_mouth_open(), "with the open mouth")
	assert_true(not view.is_marker_visible(), "the marker is gone with the piece")
	assert_eq(game.sound.count(SoundStub.CUE_SHARK_GULP), 1, "shark_gulp at the bite")
	# SOU-262: the burps come at the snap.
	await _wait_until(func() -> bool: return view.bite_time() >= SharkView.SNAP_AT + 0.02, 60)
	assert_eq(view.burp_count(), 8, "8 burp bubbles")
	await _wait_until(func() -> bool: return not game.shark.is_visiting(), 120)
	await tree().process_frame
	assert_true(not view.is_silhouette_visible() and not view.is_pose_visible() and not view.is_marker_visible(), "nothing of the shark after the leave")
	await _shut_down(game)
	return true


## M3-AC-38 on screen: denied shows the closed mouth and plays `ui_tap` at
## 1.4; no burp.
func test_denied_on_screen() -> bool:
	var game: Node2D = await _boot()
	assert_true(game.prepare_level("2-3"), "2-3 starts")
	game.begin_play()
	await step_physics(1)
	await _drop_opening(game)
	_clear_pool(game)
	var plankton: Piece = _place(game, 1, 25.0)
	await _wait_until(func() -> bool: return plankton.has_landed, 120)
	game.level_time = 19.9
	await _wait_until(func() -> bool: return game.shark.is_warning(), 30)
	game._pop_piece_by_power_up(plankton)
	await step_physics(2)
	await tree().process_frame
	assert_true(not game.shark_view.is_marker_visible(), "the marker goes with the popped piece")
	game.sound.reset_counts()
	await _wait_until(func() -> bool: return game.shark.phase == SharkEvent.Phase.BITE, 240)
	await tree().process_frame
	assert_true(game.shark_view.is_pose_visible(), "the shark arrives")
	assert_true(not game.shark_view.is_mouth_open(), "mouth closed: it found nothing")
	assert_eq(game.shark_view.burp_count(), 0, "no burp")
	assert_eq(game.sound.count(SoundStub.CUE_UI_TAP), 1, "ui_tap")
	assert_true(absf(game.sound.last_pitch - 1.4) < 0.014, "at 1.4")
	assert_eq(game.sound.count(SoundStub.CUE_SHARK_GULP), 0, "no shark_gulp")
	await _shut_down(game)
	return true


## Pause freezes the view with the game (a paused tree).
func test_pause_freezes_the_view() -> bool:
	var game: Node2D = await _boot()
	assert_true(game.prepare_level("2-3"), "2-3 starts")
	game.begin_play()
	await step_physics(1)
	await _drop_opening(game)
	_clear_pool(game)
	var plankton: Piece = _place(game, 1, 80.0)
	await _wait_until(func() -> bool: return plankton.has_landed, 120)
	game.level_time = 19.9
	await _wait_until(func() -> bool: return game.shark.is_warning(), 30)
	await tree().process_frame
	game._set_paused(true)
	var at: Vector2 = game.shark_view.silhouette_position()
	for _frame: int in 20:
		await tree().process_frame
	assert_eq(game.shark_view.silhouette_position(), at, "the glide is frozen in Pause")
	assert_true(game.shark_view.is_marker_visible(), "the marker stays on screen")
	game._set_paused(false)
	await _shut_down(game)
	return true


## 5.4: the blue whale celebration cancels the visit on screen too.
func test_whale_clears_the_view() -> bool:
	var game: Node2D = await _boot()
	assert_true(game.prepare_level("2-3"), "2-3 starts")
	game.begin_play()
	await step_physics(1)
	await _drop_opening(game)
	_clear_pool(game)
	var plankton: Piece = _place(game, 1, 25.0)
	await _wait_until(func() -> bool: return plankton.has_landed, 120)
	game.level_time = 19.9
	await _wait_until(func() -> bool: return game.shark.is_warning(), 30)
	game._start_whale_clear()
	assert_eq(game.shark_view.phase(), SharkView.Phase.FADING, "the view fades")
	# Physics ticks keep real time; a headless process frame can be far shorter.
	await _wait_until(func() -> bool: return game.shark_view.phase() == SharkView.Phase.HIDDEN, 60)
	assert_eq(game.shark_view.phase(), SharkView.Phase.HIDDEN, "then hides")
	await _shut_down(game)
	return true
