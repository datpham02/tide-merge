extends TestCase
## Tap to drop on the live game scene (m1-design.md section 4, acceptance 15
## to 20): a tap drops at its x, controls and the HUD band never drop, the
## one-finger rule with a tilt finger and the kept tap during the cooldown;
## and the drop timer ring's geometry. The drop timer's auto-drop (revision 6,
## items 21 to 34 and 48 to 51) is in test_auto_drop.gd and
## test_acceptance_core.gd. Every wait is a bounded number of physics ticks.
## The playtest log and the best score go to test files, never the player's.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const MAX_FRAMES: int = 400
const LOG_PATH: String = "user://test_tap_to_drop_log.csv"
const BEST_PATH: String = "user://test_tap_to_drop_best.cfg"
## Short timer for the ring check: 1.0 s with a 0.4 s warning.
const SHORT_TIMER_S: float = 1.0
const SHORT_WARN_S: float = 0.4


func _boot_game() -> Node2D:
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	var packed: PackedScene = load(GAME_SCENE) as PackedScene
	var game: Node2D = packed.instantiate() as Node2D
	tree().root.add_child(game)
	_use_test_files(game)
	await step_physics(2)
	return game


func _use_test_files(game: Node2D) -> void:
	game.playtest_log = PlaytestLog.new(LOG_PATH)
	game.score.path = BEST_PATH


## The full main scene: background, the real UI (HUD, Pause, Game Over,
## Settings) and the game, so touches go through the real GUI. The app opens
## on the main menu (test_menu_flow.gd), so Play is pressed and the game is
## returned live, with its first waiting piece.
func _boot_main() -> Node:
	var packed: PackedScene = load(MAIN_SCENE) as PackedScene
	var main: Node = packed.instantiate()
	tree().root.add_child(main)
	var game: Node2D = main.get_node("Game") as Node2D
	_use_test_files(game)
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	await _wait_until(func() -> bool: return ui.menu_accepts_input())
	ui.menu_screen.play_button().pressed.emit()
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and game._held != null)
	await tree().process_frame
	await tree().process_frame
	return main


func _shut_down(node: Node) -> void:
	await step_physics(2)
	tree().root.remove_child(node)
	node.free()


func _ticks(seconds: float) -> int:
	return int(ceil(seconds * Engine.physics_ticks_per_second))


func _cooldown_ticks(game: Node2D) -> int:
	return _ticks(game.balance.get_float("drop_cooldown_max")) + 2


func _wait_until(condition: Callable) -> int:
	var frames: int = 0
	while frames < MAX_FRAMES and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


func _tap(game: Node2D, x: float, pointer_id: int = 0) -> void:
	game.pointer_pressed(Vector2(x, game.layout.drop_y), pointer_id)
	game.pointer_released(pointer_id)


func _shorten_timer(game: Node2D) -> void:
	game.balance.values["drop_timer_s"] = SHORT_TIMER_S
	game.balance.values["drop_timer_warn_s"] = SHORT_WARN_S


## Drops the three opening pieces and waits for the fourth waiting piece,
## forcing its size to `fourth` and the Next preview to `next` beforehand.
func _past_opening(game: Node2D, fourth: int, next: int) -> void:
	for _drop: int in 3:
		await _wait_until(func() -> bool: return game._held != null)
		_tap(game, game.layout.centre_x)
		await step_physics(1)
	game.queue._queue[0] = fourth
	game.queue._queue[1] = next
	await _wait_until(func() -> bool: return game._held != null)


func _touch(viewport: Viewport, at: Vector2, index: int, pressed: bool) -> void:
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.position = at
	touch.index = index
	touch.pressed = pressed
	viewport.push_input(touch, true)


## The mouse event Godot emulates from the first finger (what a Button takes).
func _emulated_click(viewport: Viewport, at: Vector2, pressed: bool) -> void:
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.position = at
	click.global_position = at
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	click.device = InputEvent.DEVICE_ID_EMULATION
	viewport.push_input(click, true)


# --- Tap to drop -------------------------------------------------------------

func test_tap_drops_at_the_tap_x_straight_down_and_the_next_waits_at_the_centre() -> bool:
	# Acceptance 1, 15 and 16.
	var game: Node2D = await _boot_game()
	var layout: PoolLayout = game.layout
	var piece: Piece = game._held
	assert_true(is_equal_approx(piece.position.x, layout.centre_x), "the waiting piece is at the top centre")
	var x: float = layout.centre_x + layout.px(30.0)
	# The tap's y is ignored: tap low in the pool.
	game.pointer_pressed(Vector2(x, layout.floor_y - layout.px(10.0)))
	assert_eq(game._held, null, "touch-down dropped the piece")
	assert_true(not piece.is_held, "the piece is in the pool")
	assert_true(is_equal_approx(piece.position.x, x), "the collider is at the tap's x from the frame of the touch")
	assert_true(is_equal_approx(piece.position.y, layout.drop_y), "the drop starts at the drop height")
	assert_eq(piece.linear_velocity, Vector2.ZERO, "zero initial velocity")
	# drop_snap_visual_s is 0 (Board decision 2026-12-04): no slide, the
	# picture is on the collider at the tap's x at once and no tween runs.
	assert_true(is_zero_approx(piece.visual.position.x), "the picture is at the tap's x at once")
	assert_true(not piece.visual.is_snapping(), "no slide tween with drop_snap_visual_s = 0")
	assert_eq(game.drops, 1, "one drop counted")
	await step_physics(6)
	assert_true(absf(piece.position.x - x) < 0.5, "the x does not change while falling")
	assert_true(absf(piece.linear_velocity.x) < 1.0, "no sideways velocity")
	game.pointer_released()
	await step_physics(1)
	assert_eq(game.drops, 1, "the lift drops nothing")
	await _wait_until(func() -> bool: return game._held != null)
	assert_not_null(game._held, "the next piece appeared")
	assert_true(is_equal_approx(game._held.position.x, layout.centre_x), "the next piece waits at the top centre, not at the previous x")
	assert_true(is_zero_approx(piece.visual.position.x), "the picture is still on the collider")
	await _shut_down(game)
	return true


func test_snap_slide_of_zero_skips_the_tween_and_a_positive_one_slides() -> bool:
	# `drop_snap_visual_s` = 0 means no tween at all; the slide code stays for
	# a designer who sets it back above 0.
	var balance: Balance = Balance.load_default()
	var textures: CreatureTextures = CreatureTextures.new()
	var visual: PieceVisual = PieceVisual.new()
	visual.setup(2, balance, textures, 60.0)
	tree().root.add_child(visual)
	visual.play_snap(120.0, 0.0)
	assert_true(is_zero_approx(visual.position.x), "0 s: the picture sits on the collider at once")
	assert_true(not visual.is_snapping(), "0 s: no tween")
	visual.play_snap(120.0, 0.08)
	assert_true(is_equal_approx(visual.position.x, 120.0), "0.08 s: the picture starts offset")
	assert_true(visual.is_snapping(), "0.08 s: the slide tween runs")
	visual.play_snap(50.0, 0.0)
	assert_true(is_zero_approx(visual.position.x), "a later 0 s snap cancels the running slide")
	assert_true(not visual.is_snapping(), "and leaves no tween")
	tree().root.remove_child(visual)
	visual.free()
	return true


func test_ring_follows_the_waiting_piece_without_interpolation() -> bool:
	# Physics interpolation is on for the project (Board approval 2026-12-04)
	# so the falling pieces are smooth on 90/120 Hz screens. The ring is moved
	# in _process and opts out, so it is drawn exactly on the waiting piece.
	assert_eq(ProjectSettings.get_setting("physics/common/physics_interpolation"), true, "physics interpolation is on in project.godot")
	var game: Node2D = await _boot_game()
	# The timer is a challenge modifier, off in the shipped data: QA's flag.
	game.balance.values["drop_timer_enabled"] = true
	await _past_opening(game, 1, 1)
	var piece: Piece = game._held
	assert_true(game._timer_ring.is_shown(), "the ring is shown")
	assert_eq(game._timer_ring.physics_interpolation_mode, Node.PHYSICS_INTERPOLATION_MODE_OFF, "the ring is not interpolated")
	assert_true(not game._timer_ring.is_physics_interpolated(), "the ring is drawn where it is put")
	assert_true(piece.is_physics_interpolated(), "the pieces are interpolated")
	await tree().process_frame
	assert_true(game._timer_ring.global_position.is_equal_approx(piece.global_position), "the ring sits on the waiting piece")
	# The warning shake moves the picture under the ring, never the ring.
	_shorten_timer(game)
	game.drop_timer.start(piece.size, true)
	await step_physics(_ticks(SHORT_TIMER_S - SHORT_WARN_S * 0.5))
	assert_true(game.drop_timer.is_warning(), "in the warning")
	var shaken: bool = false
	for _tick: int in 4:
		await step_physics(1)
		await tree().process_frame
		shaken = shaken or not is_zero_approx(piece.visual.shake_offset())
		assert_true(game._timer_ring.global_position.is_equal_approx(piece.global_position), "the ring stays on the collider while the picture shakes")
	assert_true(shaken, "the picture shook")
	await _shut_down(game)
	return true


func test_far_taps_are_clamped_to_the_wall_margin() -> bool:
	var game: Node2D = await _boot_game()
	var layout: PoolLayout = game.layout
	var margin: float = game.balance.get_float("drop_wall_margin")
	var piece: Piece = game._held
	_tap(game, 0.0)
	assert_true(is_equal_approx(piece.position.x, layout.left_x + layout.px(piece.radius_units + margin)), "a tap at the far left sits the piece one unit from the left wall")
	await step_physics(_cooldown_ticks(game))
	piece = game._held
	assert_not_null(piece, "a second piece waits")
	_tap(game, layout.right_x + layout.px(50.0))
	assert_true(is_equal_approx(piece.position.x, layout.right_x - layout.px(piece.radius_units + margin)), "a tap beside the pool on the right is clamped to the right wall")
	assert_eq(game.drops, 2, "both taps dropped")
	await _shut_down(game)
	return true


func test_hud_band_never_drops_but_the_screen_margin_does() -> bool:
	# Acceptance 17: the band above the playfield is not play area.
	var game: Node2D = await _boot_game()
	var layout: PoolLayout = game.layout
	var piece: Piece = game._held
	game.pointer_pressed(Vector2(layout.centre_x, layout.playfield_top_y - 1.0))
	game.pointer_released()
	assert_eq(game._held, piece, "a tap in the HUD band drops nothing")
	assert_eq(game.drops, 0, "no drop counted")
	assert_true(not game._drop_queued, "and nothing is kept")
	game.pointer_pressed(Vector2(2.0, layout.floor_y + 2.0))
	game.pointer_released()
	assert_eq(game._held, null, "a tap in the screen margin below the floor drops")
	assert_eq(game.drops, 1, "one drop")
	await _shut_down(game)
	return true


func test_tap_on_a_hud_button_does_not_drop() -> bool:
	# Acceptance 17 with the real UI: a touch that starts on Pause belongs to
	# Pause, whether it arrives as the emulated mouse event (which the button
	# takes) or as the raw touch (which falls through to the game).
	var main: Node = await _boot_main()
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	var viewport: Viewport = game.get_viewport()
	var pause_at: Vector2 = ui.hud.pause_button().get_global_rect().get_center()
	var pool_at: Vector2 = Vector2(game.layout.centre_x, game.layout.drop_y + game.layout.px(40.0))
	assert_true(game.control_under(pause_at), "the Pause button is a control under its centre")
	assert_true(not game.control_under(pool_at), "nothing stops a touch in the pool")
	var piece: Piece = game._held
	_touch(viewport, pause_at, 0, true)
	assert_eq(game._held, piece, "the raw touch on Pause drops nothing")
	assert_eq(game.counted_fingers(), 0, "a finger that began on a control is not counted")
	_touch(viewport, pause_at, 0, false)
	_emulated_click(viewport, pause_at, true)
	_emulated_click(viewport, pause_at, false)
	assert_true(tree().paused, "the emulated click reached the Pause button")
	assert_eq(game._held, piece, "and dropped nothing")
	assert_eq(game.drops, 0, "no drop from the button")
	GameEvents.request_resume()
	assert_true(not tree().paused, "resumed")
	_touch(viewport, pool_at, 0, true)
	assert_eq(game._held, null, "a touch in the pool through the same pipeline drops")
	assert_eq(game.drops, 1, "one drop")
	_touch(viewport, pool_at, 0, false)
	await _shut_down(main)
	return true


func test_tap_while_a_tilt_button_is_held_still_drops() -> bool:
	# Acceptance 18, two thumbs (Buttons mode): the finger on the tilt button
	# is a tilt finger and is not counted; the other thumb taps to drop.
	var settings: SettingsStore = SettingsStore.shared()
	settings.set_variant(SettingsStore.VARIANT_TILT)
	settings.set_tilt_control(SettingsStore.TILT_BUTTONS)
	var main: Node = await _boot_main()
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	var viewport: Viewport = game.get_viewport()
	assert_true(ui.hud.tilt_buttons_visible(), "tilt buttons are shown")
	var left_button: Button = ui.hud.get_node("%TiltLeftButton") as Button
	var tilt_at: Vector2 = left_button.get_global_rect().get_center()
	var pool_at: Vector2 = Vector2(game.layout.centre_x + game.layout.px(10.0), game.layout.drop_y)
	assert_true(game.control_under(tilt_at), "the tilt button stops touches")
	# Thumb A on the tilt button: the emulated click presses it, the raw touch falls through.
	_emulated_click(viewport, tilt_at, true)
	_touch(viewport, tilt_at, 0, true)
	assert_eq(game._hud.tilt_direction(), -1, "the tilt button is held")
	assert_eq(game.counted_fingers(), 0, "the tilt finger is not counted")
	assert_not_null(game._held, "nothing dropped")
	# Thumb B taps in the pool: drops while the tilt keeps applying.
	var piece: Piece = game._held
	_touch(viewport, pool_at, 1, true)
	assert_eq(game._held, null, "the tap dropped the piece")
	assert_true(is_equal_approx(piece.position.x, pool_at.x), "at the tapped x")
	assert_eq(game._hud.tilt_direction(), -1, "the tilt is still applied")
	assert_eq(game.counted_fingers(), 1, "one counted finger down")
	# A third finger while thumb B is down: ignored, nothing kept.
	_touch(viewport, Vector2(pool_at.x - 100.0, pool_at.y), 2, true)
	assert_true(not game._drop_queued, "a third finger is ignored")
	_touch(viewport, pool_at, 1, false)
	_touch(viewport, Vector2(pool_at.x - 100.0, pool_at.y), 2, false)
	assert_eq(game.counted_fingers(), 0, "both counted fingers lifted")
	await step_physics(_cooldown_ticks(game))
	assert_not_null(game._held, "the next piece waits")
	_touch(viewport, pool_at, 1, true)
	assert_eq(game._held, null, "thumb B taps again and drops again")
	_touch(viewport, pool_at, 1, false)
	# A touch on the other tilt button drops nothing.
	var right_button: Button = ui.hud.get_node("%TiltRightButton") as Button
	await step_physics(_cooldown_ticks(game))
	_touch(viewport, right_button.get_global_rect().get_center(), 1, true)
	assert_not_null(game._held, "a touch on a second tilt button is a control touch")
	_touch(viewport, right_button.get_global_rect().get_center(), 1, false)
	_touch(viewport, tilt_at, 0, false)
	_emulated_click(viewport, tilt_at, false)
	assert_eq(game._hud.tilt_direction(), 0, "the tilt button released")
	assert_eq(game.drops, 2, "two drops in all")
	ui.hud.release_tilt()
	settings.set_variant(SettingsStore.VARIANT_NONE)
	await _shut_down(main)
	return true


func test_second_counted_finger_is_ignored_until_every_finger_lifts() -> bool:
	# Acceptance 18, one finger.
	var game: Node2D = await _boot_game()
	var layout: PoolLayout = game.layout
	game.pointer_pressed(Vector2(layout.centre_x, layout.drop_y), 0)
	assert_eq(game.drops, 1, "the first finger drops")
	await step_physics(_cooldown_ticks(game))
	var piece: Piece = game._held
	assert_not_null(piece, "the next piece waits while the first finger is still down")
	game.pointer_pressed(Vector2(layout.centre_x - layout.px(20.0), layout.drop_y), 1)
	assert_eq(game._held, piece, "a second finger drops nothing")
	assert_true(is_equal_approx(piece.position.x, layout.centre_x), "and moves nothing")
	game.pointer_released(0)
	game.pointer_pressed(Vector2(layout.centre_x, layout.drop_y), 0)
	assert_eq(game._held, piece, "with the second finger still down, a new touch drops nothing")
	game.pointer_released(0)
	game.pointer_released(1)
	game.pointer_pressed(Vector2(layout.centre_x, layout.drop_y), 1)
	assert_eq(game._held, null, "after every finger lifted, the next touch drops")
	assert_eq(game.drops, 2, "two drops")
	game.pointer_released(1)
	await _shut_down(game)
	return true


func test_tap_during_cooldown_is_kept_and_the_latest_x_wins() -> bool:
	# Acceptance 20.
	var game: Node2D = await _boot_game()
	var layout: PoolLayout = game.layout
	var first_x: float = layout.centre_x - layout.px(25.0)
	var second_x: float = layout.centre_x + layout.px(25.0)
	_tap(game, layout.centre_x)
	await step_physics(1)
	_tap(game, first_x)
	assert_true(game._drop_queued, "the tap during the cooldown is kept")
	_tap(game, second_x)
	assert_true(is_equal_approx(game._queued_drop_x, second_x), "the latest x wins")
	await step_physics(_cooldown_ticks(game))
	assert_eq(game.drops, 2, "two taps in one cooldown drop one piece")
	var dropped: Array[Piece] = game._pool_pieces()
	assert_eq(dropped.size(), 2, "two pieces in the pool")
	if dropped.size() == 2:
		assert_true(is_equal_approx(dropped[1].position.x, game._clamp_piece_x(second_x, dropped[1])), "the kept piece dropped at the second tap's x")
	# A kept tap is thrown away when Pause opens before the piece appears.
	await step_physics(1)
	_tap(game, first_x)
	assert_true(game._drop_queued, "kept again")
	GameEvents.request_pause()
	assert_true(not game._drop_queued, "Pause discards the kept tap")
	GameEvents.request_resume()
	await step_physics(_cooldown_ticks(game))
	assert_not_null(game._held, "the next piece waits instead of dropping")
	assert_eq(game.drops, 2, "no third drop")
	await _shut_down(game)
	return true


# --- Ring view ---------------------------------------------------------------

func test_ring_geometry_follows_the_style_sheet() -> bool:
	# Style sheet 17.2 at the 1080 px base width: plankton 10 px wide with an
	# 8 px gap, puffer 16 px with 12 px; the pulse grows the width by a quarter.
	var balance: Balance = Balance.load_default()
	var ring: DropTimerRing = DropTimerRing.new()
	ring.setup(DropTimer.new(balance), balance, PoolLayout.new(balance, Vector2(1080, 1920)))
	assert_true(is_equal_approx(ring.width_for(balance.radius_units(1)), float(UiTokens.RING_WIDTH_MIN)), "plankton ring width")
	assert_true(is_equal_approx(ring.gap_for(balance.radius_units(1)), float(UiTokens.RING_GAP_MIN)), "plankton gap")
	assert_true(is_equal_approx(ring.width_for(balance.radius_units(5)), float(UiTokens.RING_WIDTH_MAX)), "puffer ring width")
	assert_true(is_equal_approx(ring.gap_for(balance.radius_units(5)), float(UiTokens.RING_GAP_MAX)), "puffer gap")
	var crab_width: float = ring.width_for(balance.radius_units(3))
	assert_true(crab_width > float(UiTokens.RING_WIDTH_MIN) and crab_width < float(UiTokens.RING_WIDTH_MAX), "a crab interpolates")
	assert_true(is_equal_approx(DropTimerRing.pulse_at(0.0), 1.0), "no growth at the start of a pulse")
	assert_true(is_equal_approx(DropTimerRing.pulse_at(UiTokens.RING_PULSE_PERIOD * 0.5), 1.0 + UiTokens.RING_PULSE_GROW), "a quarter wider at the peak")
	assert_true(is_equal_approx(DropTimerRing.pulse_at(UiTokens.RING_PULSE_PERIOD), 1.0), "back to rest after one period")
	assert_true(UiTokens.RING_WARNING != LimitLineView.LINE_COLOUR, "the warning colour is not the limit line's red")
	assert_true(not ring.is_shown(), "nothing to show without a piece")
	ring.free()
	return true
