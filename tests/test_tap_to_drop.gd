extends TestCase
## Tap to drop and the drop timer on the live game scene (m1-design.md
## section 4, acceptance 15 to 34): a tap drops at its x, controls and the
## HUD band never drop, the one-finger rule with a tilt finger, the kept tap
## during the cooldown, the timer that swaps to a larger size only, the puffer
## and the opening pieces that never swap, Pause that freezes the timer, and
## Next that a swap never changes. Every wait is a bounded number of physics
## ticks; the timer tunables are shortened through `balance.values` so the
## waits stay short (the timer reads them on every start).

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const MAX_FRAMES: int = 400
const LOG_PATH: String = "user://test_tap_to_drop_log.csv"
## Short timer for the integration runs: 1.0 s with a 0.4 s warning (so half
## time is outside the warning).
const SHORT_TIMER_S: float = 1.0
const SHORT_WARN_S: float = 0.4

var _swaps_seen: Array[Vector2i] = []


func _boot_game() -> Node2D:
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	var packed: PackedScene = load(GAME_SCENE) as PackedScene
	var game: Node2D = packed.instantiate() as Node2D
	tree().root.add_child(game)
	await step_physics(2)
	return game


## The full main scene: background, the real UI (HUD, Pause, Game Over,
## Settings) and the game, so touches go through the real GUI. The app opens
## on the main menu (test_menu_flow.gd), so Play is pressed and the game is
## returned live, with its first waiting piece.
func _boot_main() -> Node:
	var packed: PackedScene = load(MAIN_SCENE) as PackedScene
	var main: Node = packed.instantiate()
	tree().root.add_child(main)
	var game: Node2D = main.get_node("Game") as Node2D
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


func _record_swap(old_size: int, new_size: int) -> void:
	_swaps_seen.append(Vector2i(old_size, new_size))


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


# --- Drop timer --------------------------------------------------------------

func test_opening_pieces_have_no_timer_and_never_swap() -> bool:
	# Acceptance 21 and 26.
	var game: Node2D = await _boot_game()
	_shorten_timer(game)
	var sizes: Array[int] = []
	for _piece: int in 3:
		await _wait_until(func() -> bool: return game._held != null)
		sizes.append(game._held.size)
		assert_true(not game.drop_timer.is_running(), "no timer for opening piece %d" % sizes.size())
		assert_true(not game._timer_ring.is_shown(), "no ring for opening piece %d" % sizes.size())
		await step_physics(_ticks(SHORT_TIMER_S * 2.0))
		assert_eq(game.drop_timer_swaps, 0, "no swap while waiting on opening piece %d" % sizes.size())
		assert_eq(game._held.size, sizes[sizes.size() - 1], "opening piece %d kept its size" % sizes.size())
		_tap(game, game.layout.centre_x)
		await step_physics(1)
	assert_eq(sizes, [1, 1, 2], "the opening is plankton, plankton, shrimp")
	await _wait_until(func() -> bool: return game._held != null)
	var fourth_can_swap: bool = game.drop_timer.has_larger(game._held.size)
	assert_eq(game.drop_timer.is_running(), fourth_can_swap, "the timer first runs on the fourth piece (unless it is a puffer)")
	assert_eq(game._timer_ring.is_shown(), fourth_can_swap, "the ring first appears on the fourth piece")
	await _shut_down(game)
	return true


func test_timer_swaps_to_a_larger_size_and_next_is_unchanged() -> bool:
	# Acceptance 22, 23, 24, 30 and 31.
	var game: Node2D = await _boot_game()
	_shorten_timer(game)
	_swaps_seen.clear()
	GameEvents.drop_timer_swapped.connect(_record_swap)
	await _past_opening(game, 1, 3)
	var old: Piece = game._held
	assert_eq(old.size, 1, "the fourth piece is a plankton")
	assert_eq(game.queue.next(), 3, "Next is a crab")
	assert_true(game.drop_timer.is_running(), "the timer runs")
	assert_true(game._timer_ring.is_shown(), "the ring is shown")
	assert_eq(game.drop_timer.fraction(), 1.0, "full when the piece appears")
	var drops_before: int = game.drops
	var largest_before: int = game.score.largest_size
	game.sound.reset_counts()
	await step_physics(_ticks(SHORT_TIMER_S * 0.5))
	assert_true(absf(game.drop_timer.fraction() - 0.5) < 0.05, "half full at half time (%.2f)" % game.drop_timer.fraction())
	assert_true(not game.drop_timer.is_warning(), "no warning yet")
	assert_eq(old.visual.shake_offset(), 0.0, "no shake before the warning")
	await step_physics(_ticks(SHORT_WARN_S * 0.5))
	assert_true(game.drop_timer.is_warning(), "the warning is on in the last drop_timer_warn_s")
	var shaken: bool = false
	for _tick: int in 4:
		await step_physics(1)
		shaken = shaken or not is_zero_approx(old.visual.shake_offset())
	assert_true(shaken, "the piece shakes in the warning")
	assert_true(game.sound.count(SoundStub.CUE_TIMER_TICK) >= 1, "a timer_tick played in the warning")
	var frames: int = await _wait_until(func() -> bool: return game.drop_timer_swaps == 1)
	assert_eq(game.drop_timer_swaps, 1, "the piece was swapped after drop_timer_s (%d ticks)" % frames)
	var piece: Piece = game._held
	assert_not_null(piece, "a new piece waits")
	assert_true(piece != old, "it is a different piece")
	assert_true(piece.size > 1, "the swap gave a strictly larger size (%d)" % piece.size)
	assert_true(piece.size <= 5, "and a droppable one")
	assert_true(is_equal_approx(piece.position.x, game.layout.centre_x) and is_equal_approx(piece.position.y, game.layout.drop_y), "at the top centre")
	assert_true(piece.is_held, "waiting, not dropped: the game never drops a piece")
	assert_eq(game.queue.next(), 3, "Next is unchanged by the swap")
	assert_eq(game._hud.preview_size(), 3, "the Next preview is unchanged")
	assert_eq(game.drops, drops_before, "a swap is not a drop")
	assert_eq(game.score.largest_size, largest_before, "the largest creature is unchanged")
	assert_true(game._cooldown <= 0.0, "no cooldown started")
	assert_eq(game.sound.count(SoundStub.CUE_DROP_SWAP), 1, "the drop_swap cue played once")
	assert_eq(_swaps_seen, [Vector2i(1, piece.size)], "drop_timer_swapped carried the sizes")
	assert_true(game.drop_timer.is_running() == game.drop_timer.has_larger(piece.size), "the timer restarted unless the new piece is a puffer")
	if game.drop_timer.is_running():
		assert_true(game.drop_timer.fraction() > 0.9, "the ring refilled")
		assert_true(game._timer_ring.is_shown(), "the ring is shown around the new piece")
	else:
		assert_true(not game._timer_ring.is_shown(), "no ring for a puffer")
	assert_true(piece.visual.is_popping(), "the swap pop is playing")
	# A tap during the swap animation drops the new piece at full size.
	_tap(game, game.layout.centre_x)
	assert_eq(game._held, null, "the tap dropped the swapped piece")
	assert_eq(piece.visual.scale, Vector2.ONE, "shown at full size")
	assert_true(not piece.visual.is_popping(), "the pop was cancelled")
	assert_eq(piece.visual.shake_offset(), 0.0, "no leftover shake")
	assert_true(not game._timer_ring.is_shown(), "no leftover ring")
	assert_eq(game.drops, drops_before + 1, "the tap was a drop")
	GameEvents.drop_timer_swapped.disconnect(_record_swap)
	await _shut_down(game)
	return true


func test_logged_game_carries_the_swap_count_and_drops_exclude_swaps() -> bool:
	# Acceptance 31: the log line of a game with swaps has them in the
	# drop_timer_swaps column, directly after drops, and drops stays the number
	# of taps that dropped a piece (the three opening pieces here).
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LOG_PATH))
	var game: Node2D = await _boot_game()
	game.playtest_log = PlaytestLog.new(LOG_PATH)
	_shorten_timer(game)
	await _past_opening(game, 1, 1)
	assert_eq(game.drops, 3, "the opening pieces were dropped")
	var frames: int = await _wait_until(func() -> bool: return game.drop_timer_swaps == 1)
	assert_eq(game.drop_timer_swaps, 1, "one swap happened (%d ticks)" % frames)
	assert_eq(game.drops, 3, "the swap is not a drop")
	# Restart logs the running game as quit.
	game.restart()
	var lines: PackedStringArray = (game.playtest_log as PlaytestLog).read_lines()
	assert_eq(lines.size(), 2, "the header and one game line")
	if lines.size() == 2:
		assert_eq(lines[0].split(",")[8], "drop_timer_swaps", "the column after drops is drop_timer_swaps")
		var fields: PackedStringArray = lines[1].split(",")
		assert_eq(fields.size(), PlaytestLog.COLUMNS.size(), "twelve fields")
		assert_eq(fields[7], "3", "drops excludes the swap")
		assert_eq(fields[8], "1", "drop_timer_swaps equals the number of swaps in the game")
		assert_eq(fields[11], PlaytestLog.END_QUIT, "logged as quit")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LOG_PATH))
	await _shut_down(game)
	return true


func test_puffer_never_swaps_and_shows_no_ring_warning_or_tick() -> bool:
	# Acceptance 33.
	var game: Node2D = await _boot_game()
	_shorten_timer(game)
	await _past_opening(game, 5, 2)
	var puffer: Piece = game._held
	assert_eq(puffer.size, 5, "the fourth piece is a puffer")
	assert_true(not game.drop_timer.is_running(), "no timer for a puffer")
	assert_true(not game._timer_ring.is_shown(), "no ring for a puffer")
	game.sound.reset_counts()
	await step_physics(_ticks(SHORT_TIMER_S * 3.0))
	assert_eq(game._held, puffer, "the puffer is never replaced")
	assert_eq(game.drop_timer_swaps, 0, "no swap counted")
	assert_eq(game.sound.count(SoundStub.CUE_DROP_SWAP), 0, "no drop_swap cue")
	assert_eq(game.sound.count(SoundStub.CUE_TIMER_TICK), 0, "no timer_tick")
	assert_eq(puffer.visual.shake_offset(), 0.0, "no warning shake")
	assert_true(not game._timer_ring.is_shown(), "still no ring")
	_tap(game, game.layout.centre_x)
	assert_eq(game._held, null, "a tap drops the puffer as usual")
	assert_eq(game.drops, 4, "four drops")
	await _shut_down(game)
	return true


func test_pause_freezes_the_timer_and_resume_continues() -> bool:
	# Acceptance 27 (Pause; Settings from Pause and the app background also pause the tree).
	var game: Node2D = await _boot_game()
	await _past_opening(game, 2, 1)
	assert_true(game.drop_timer.is_running(), "the timer runs on the fourth piece")
	var total: float = game.balance.get_float("drop_timer_s")
	await step_physics(_ticks(total - 2.0))
	var left: float = game.drop_timer.remaining
	assert_true(absf(left - 2.0) < 0.05, "about 2.0 s remain (%.3f)" % left)
	GameEvents.request_pause()
	assert_true(tree().paused, "paused")
	await step_physics(_ticks(10.0))
	assert_eq(game.drop_timer.remaining, left, "the timer did not move in 10 s of Pause")
	assert_eq(game.drop_timer_swaps, 0, "no swap in Pause")
	assert_true(game._timer_ring.is_shown(), "the ring stays on screen, frozen")
	GameEvents.request_resume()
	await step_physics(1)
	assert_true(game.drop_timer.remaining < left, "the timer continues after Resume")
	assert_true(game.drop_timer.remaining > left - 0.05, "from the remaining time, not refilled")
	# The blue whale celebration freezes it the same way.
	left = game.drop_timer.remaining
	game.state = game.State.CELEBRATING
	await step_physics(_ticks(3.0))
	assert_eq(game.drop_timer.remaining, left, "frozen during the celebration")
	game.state = game.State.PLAYING
	# Restart resets everything: the first piece has no timer and no swaps.
	game.restart()
	await step_physics(1)
	assert_eq(game.drop_timer_swaps, 0, "swaps reset")
	assert_true(not game.drop_timer.is_running(), "the first piece of a new game has no timer")
	assert_true(not game._timer_ring.is_shown(), "no ring on the first piece")
	await _shut_down(game)
	return true


func test_tap_in_the_frame_of_expiry_drops_and_never_swaps() -> bool:
	# Acceptance 29.
	var game: Node2D = await _boot_game()
	_shorten_timer(game)
	await _past_opening(game, 1, 1)
	var piece: Piece = game._held
	await _wait_until(func() -> bool: return game.drop_timer.remaining <= 1.0 / float(Engine.physics_ticks_per_second))
	assert_true(game.drop_timer.remaining > 0.0, "a sliver of time is left")
	_tap(game, game.layout.centre_x)
	await step_physics(2)
	assert_eq(game.drop_timer_swaps, 0, "the tap wins: no swap")
	assert_true(not piece.is_held, "the old piece dropped")
	assert_eq(game.drops, 4, "four drops")
	await _shut_down(game)
	return true


func test_game_over_stops_the_timer_and_hides_the_ring() -> bool:
	var game: Node2D = await _boot_game()
	await _past_opening(game, 1, 1)
	assert_true(game._timer_ring.is_shown(), "ring shown before the loss")
	game._start_game_over()
	assert_true(not game.drop_timer.is_running(), "the timer stops in the sink")
	assert_true(not game._timer_ring.is_shown(), "the ring is hidden in the sink")
	game.pointer_pressed(Vector2(game.layout.centre_x, game.layout.drop_y))
	assert_eq(game.drops, 3, "a touch in the sink drops nothing")
	game.pointer_released()
	await step_physics(_ticks(game.balance.get_float("game_over_sink_time")) + 4)
	assert_eq(game.state, game.State.GAME_OVER, "game over")
	assert_eq(game.drop_timer_swaps, 0, "no swap after the loss")
	await _shut_down(game)
	return true


func test_timer_disabled_in_the_file_removes_ring_warning_and_swap() -> bool:
	# Acceptance 32.
	var game: Node2D = await _boot_game()
	_shorten_timer(game)
	game.balance.values["drop_timer_enabled"] = false
	await _past_opening(game, 1, 1)
	assert_true(not game.drop_timer.is_running(), "no timer when disabled")
	assert_true(not game._timer_ring.is_shown(), "no ring when disabled")
	game.sound.reset_counts()
	await step_physics(_ticks(SHORT_TIMER_S * 2.0))
	assert_eq(game.drop_timer_swaps, 0, "no swap when disabled")
	assert_eq(game.sound.count(SoundStub.CUE_TIMER_TICK), 0, "no warning tick when disabled")
	await _shut_down(game)
	return true


# --- Ring view ---------------------------------------------------------------

func test_ring_geometry_follows_the_style_sheet() -> bool:
	# Style sheet 17.2 at the 1080 px base width: plankton 10 px wide with an
	# 8 px gap, puffer 16 px with 12 px; the pulse grows the width by a quarter.
	var balance: Balance = Balance.load_default()
	var ring: DropTimerRing = DropTimerRing.new()
	ring.setup(DropTimer.new(balance, 1), balance, PoolLayout.new(balance, Vector2(1080, 2400)))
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
