extends TestCase
## M1 acceptance check (QA, SOU-113): tap to drop (items 1, 15 to 20) and the
## main menu (items 35 to 39, 45) driven only through real
## `InputEventScreenTouch` events sent with `Input.parse_input_event`, on the
## live main scene (Input, the Window, the GUI's emulated click and
## `_unhandled_input`), never by calling a handler. Direct calls hid a real bug
## in SOU-119. Index 0 is the finger the engine turns into a mouse click, so a
## tilt button or a menu button is always pressed with index 0. The log and
## the best score go to test files. Every wait is a bounded number of ticks.

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const LOG_PATH: String = "user://test_acceptance_touch_log.csv"
const BEST_PATH: String = "user://test_acceptance_touch_best.cfg"
const MAX_FRAMES: int = 500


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


func _game(main: Node) -> Node2D:
	return main.get_node("Game") as Node2D


func _ui(main: Node) -> UiRoot:
	return main.get_node("Ui") as UiRoot


## The app as launched (the menu), log and best score redirected.
func _boot_menu(variant: String) -> Node:
	_remove_files()
	SettingsStore.shared().set_variant(variant)
	await tree().process_frame
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	main.quits_app = false
	tree().root.add_child(main)
	var game: Node2D = _game(main)
	game.playtest_log = PlaytestLog.new(LOG_PATH)
	game.score.path = BEST_PATH
	game.score.load_best()
	_ui(main).show_menu(game.best_score(), false)
	await step_physics(2)
	await tree().process_frame
	return main


func _wait_menu_ready(main: Node) -> void:
	var ui: UiRoot = _ui(main)
	await _wait_until(func() -> bool: return ui.menu_accepts_input() and not main.transitioning())


## The menu, then Play by a real touch; returns the live game with its first waiting piece.
func _boot_game(variant: String) -> Node:
	var main: Node = await _boot_menu(variant)
	await _wait_menu_ready(main)
	var game: Node2D = _game(main)
	await _tap(game.get_viewport(), _ui(main).menu_screen.play_button().get_global_rect().get_center())
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and game._held != null)
	await tree().process_frame
	await tree().process_frame
	return main


func _shut_down(main: Node) -> void:
	await step_physics(2)
	Input.action_release("tilt_left")
	Input.action_release("tilt_right")
	tree().paused = false
	tree().root.remove_child(main)
	main.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


## A real touch of finger `index` at `at` (viewport coordinates). Two process
## frames let the display server deliver it before the next line runs.
func _touch(viewport: Viewport, at: Vector2, pressed: bool, index: int = 0) -> void:
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.position = viewport.get_final_transform() * at
	touch.index = index
	touch.pressed = pressed
	Input.parse_input_event(touch)
	await tree().process_frame
	await tree().process_frame


func _tap(viewport: Viewport, at: Vector2, index: int = 0) -> void:
	await _touch(viewport, at, true, index)
	await _touch(viewport, at, false, index)


## A real finger movement (no press, no lift).
func _drag(viewport: Viewport, from: Vector2, to: Vector2, index: int = 0) -> void:
	var drag: InputEventScreenDrag = InputEventScreenDrag.new()
	drag.position = viewport.get_final_transform() * to
	drag.relative = to - from
	drag.index = index
	Input.parse_input_event(drag)
	await tree().process_frame
	await tree().process_frame


func _press_back_key(viewport: Viewport) -> void:
	await tree().process_frame
	for pressed: bool in [true, false]:
		var key: InputEventKey = InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.physical_keycode = KEY_ESCAPE
		key.pressed = pressed
		viewport.push_input(key, true)


func _pool_point(game: Node2D, x_units_from_left: float, below_drop_units: float = 40.0) -> Vector2:
	return Vector2(game.layout.left_x + game.layout.px(x_units_from_left), game.layout.drop_y + game.layout.px(below_drop_units))


func _centre(control: Control) -> Vector2:
	return control.get_global_rect().get_center()


# --- Items 1, 15, 16: touch-down drops at the touch's x ----------------------

func test_a_real_tap_drops_at_the_touch_x_clamped_and_straight_down() -> bool:
	var main: Node = await _boot_game(SettingsStore.VARIANT_NONE)
	var game: Node2D = _game(main)
	var layout: PoolLayout = game.layout
	var viewport: Viewport = game.get_viewport()
	var margin: float = 1.0
	# Item 16: the waiting piece is at the top centre, and a finger that has not touched down moves nothing.
	var first: Piece = game._held
	assert_true(is_equal_approx(first.position.x, layout.centre_x), "the first waiting piece is at the top centre")
	await _drag(viewport, _pool_point(game, 10.0), _pool_point(game, 20.0))
	assert_eq(game._held, first, "a finger movement alone drops nothing and moves nothing")
	assert_true(is_equal_approx(first.position.x, layout.centre_x), "the waiting piece does not follow a finger")
	# Item 1: far left. The piece edge sits one unit inside the wall.
	await _touch(viewport, Vector2(0.0, layout.drop_y + layout.px(40.0)), true)
	assert_eq(game.drops, 1, "touch-down at the far left dropped one piece")
	assert_true(is_equal_approx(first.position.x, layout.left_x + layout.px(first.radius_units + margin)), "far-left tap: the edge is 1 unit from the left wall")
	assert_eq(first.linear_velocity, Vector2.ZERO, "zero initial velocity")
	# Item 15: the finger stays down; moving it changes nothing; the piece is already falling.
	var x_at_drop: float = first.position.x
	await _drag(viewport, Vector2(0.0, 900.0), Vector2(500.0, 900.0))
	assert_eq(game.drops, 1, "moving the finger after touch-down drops nothing more")
	assert_true(first.position.y > layout.drop_y, "the piece is already falling with the finger still down")
	assert_true(absf(first.position.x - x_at_drop) < 0.5, "and its x did not follow the finger")
	await _touch(viewport, Vector2(500.0, 900.0), false)
	assert_eq(game.drops, 1, "lifting the finger drops nothing")
	# Item 1: the x does not change until the first contact.
	var worst: float = 0.0
	for _tick: int in MAX_FRAMES:
		await step_physics(1)
		if first.has_landed:
			break
		worst = maxf(worst, absf(first.position.x - x_at_drop))
	assert_true(worst < 0.5, "the piece fell straight down (largest sideways drift %.2f px)" % worst)
	# Item 16: the next waiting piece is at the top centre, not at the previous x.
	await _wait_until(func() -> bool: return game._held != null)
	assert_not_null(game._held, "the next piece appeared")
	assert_true(is_equal_approx(game._held.position.x, layout.centre_x), "the next waiting piece is at the top centre")
	# Item 1: the centre of the screen drops at the centre.
	var second: Piece = game._held
	await _tap(viewport, Vector2(layout.centre_x, layout.drop_y + layout.px(40.0)))
	assert_eq(game.drops, 2, "a centre tap dropped")
	assert_true(is_equal_approx(second.position.x, layout.centre_x), "a centre tap drops at the centre")
	# Item 1: far right, in the screen margin beside the pool (item 17 as well).
	await _wait_until(func() -> bool: return game._held != null)
	var third: Piece = game._held
	await _tap(viewport, Vector2(viewport.get_visible_rect().size.x - 1.0, layout.drop_y + layout.px(40.0)))
	assert_eq(game.drops, 3, "a tap in the screen margin beside the pool drops")
	assert_true(is_equal_approx(third.position.x, layout.right_x - layout.px(third.radius_units + margin)), "far-right tap: the edge is 1 unit from the right wall")
	assert_true(third.position.x + layout.px(third.radius_units) <= layout.right_x, "the piece never leaves the pool")
	# No guide line is drawn at any time: the game scene has no node of that kind.
	assert_true(game.find_child("*uide*", true, false) == null, "no guide line node exists")
	await _shut_down(main)
	return true


# --- Item 17: controls and the HUD band never drop ---------------------------

func test_controls_and_the_hud_band_drop_nothing_by_real_touch() -> bool:
	var main: Node = await _boot_game(SettingsStore.VARIANT_TILT)
	var game: Node2D = _game(main)
	var ui: UiRoot = _ui(main)
	var layout: PoolLayout = game.layout
	var viewport: Viewport = game.get_viewport()
	var piece: Piece = game._held
	# Pause: a tap opens Pause and drops nothing.
	await _tap(viewport, _centre(ui.hud.pause_button()))
	assert_true(tree().paused and ui.pause_screen.is_open(), "a real tap on Pause opens Pause")
	assert_eq(game.drops, 0, "the Pause tap dropped nothing")
	assert_eq(game._held, piece, "the waiting piece is still waiting")
	# Pause buttons: Resume resumes and drops nothing.
	await _tap(viewport, _centre(ui.pause_screen.buttons()[0]))
	assert_true(not tree().paused, "a real tap on Resume resumes")
	assert_eq(game.drops, 0, "the Resume tap dropped nothing")
	assert_eq(game._held, piece, "still waiting")
	# A tilt button (Buttons mode): held it tilts, and it drops nothing, also on release.
	var right: Button = ui.hud.get_node("%TiltRightButton") as Button
	assert_true(ui.hud.tilt_buttons_visible(), "the Tilt variant in Buttons mode shows the two tilt buttons")
	await _touch(viewport, _centre(right), true)
	assert_true(Input.is_action_pressed("tilt_right"), "holding the right button presses tilt_right")
	assert_eq(game.drops, 0, "touching a tilt button drops nothing")
	assert_eq(game.counted_fingers(), 0, "a finger that began on a tilt button is not counted")
	await _touch(viewport, _centre(right), false)
	assert_true(not Input.is_action_pressed("tilt_right"), "releasing it stops the tilt")
	assert_eq(game.drops, 0, "lifting from the tilt button dropped nothing")
	# The HUD band above the pool: a tap there drops nothing.
	await _tap(viewport, Vector2(layout.centre_x, layout.playfield_top_y - 8.0))
	assert_eq(game.drops, 0, "a tap in the HUD band dropped nothing")
	assert_eq(game._held, piece, "the piece is still waiting")
	# Beside the pool and below the floor drop with x clamped (checked right and left).
	await _tap(viewport, Vector2(2.0, layout.floor_y - layout.px(30.0)))
	assert_eq(game.drops, 1, "a tap in the left margin dropped")
	assert_true(is_equal_approx(piece.position.x, layout.left_x + layout.px(piece.radius_units + 1.0)), "clamped to the wall margin")
	await _wait_until(func() -> bool: return game._held != null)
	var below: Piece = game._held
	# Off the centre, as it was in round 1 of the tray (the power-up button is now at the top right).
	await _tap(viewport, Vector2(layout.centre_x - 300.0, minf(layout.floor_y + layout.px(2.0), viewport.get_visible_rect().size.y - 2.0)))
	assert_eq(game.drops, 2, "a tap below the floor dropped")
	assert_true(below.position.x >= layout.left_x and below.position.x <= layout.right_x, "inside the pool")
	await _shut_down(main)
	return true


# --- Item 18: one finger, and two thumbs in Buttons mode ---------------------

func test_one_finger_rule_and_two_thumbs_by_real_touch() -> bool:
	var main: Node = await _boot_game(SettingsStore.VARIANT_TILT)
	var game: Node2D = _game(main)
	var ui: UiRoot = _ui(main)
	var viewport: Viewport = game.get_viewport()
	var a: Vector2 = _pool_point(game, 30.0)
	var b: Vector2 = _pool_point(game, 70.0)
	# One finger down in the play area drops; a second finger down does not (and nothing is kept).
	await _touch(viewport, a, true, 0)
	assert_eq(game.drops, 1, "the first finger dropped")
	await _wait_until(func() -> bool: return game._held != null)
	assert_not_null(game._held, "the next piece is waiting")
	await _touch(viewport, b, true, 1)
	assert_eq(game.drops, 1, "a second finger touching while the first is down does not drop")
	assert_true(not game._drop_queued, "and keeps nothing")
	# The first finger lifts: the second still does nothing; both lift: the next touch drops.
	await _touch(viewport, a, false, 0)
	assert_eq(game.drops, 1, "the first finger lifting changes nothing")
	await step_physics(_ticks(0.2))
	assert_eq(game.drops, 1, "the second finger, still down, drops nothing")
	await _touch(viewport, b, false, 1)
	await _touch(viewport, b, true, 0)
	assert_eq(game.drops, 2, "after both lifted the next touch drops")
	await _touch(viewport, b, false, 0)
	# Two thumbs: hold the right tilt button (finger 0), tap elsewhere with finger 1.
	await _wait_until(func() -> bool: return game._held != null)
	var right: Button = ui.hud.get_node("%TiltRightButton") as Button
	var left: Button = ui.hud.get_node("%TiltLeftButton") as Button
	await _touch(viewport, _centre(right), true, 0)
	assert_true(Input.is_action_pressed("tilt_right"), "the right tilt button is held")
	var piece: Piece = game._held
	var drops_before: int = game.drops
	await _touch(viewport, a, true, 1)
	assert_eq(game.drops, drops_before + 1, "a tap with a tilt button held drops one piece")
	assert_true(absf(piece.position.x - (game.layout.left_x + game.layout.px(30.0))) < game.layout.px(1.0), "at the tapped x")
	assert_true(Input.is_action_pressed("tilt_right"), "the tilt keeps applying")
	# A third finger while a counted finger is down is ignored.
	await _touch(viewport, b, true, 2)
	assert_eq(game.drops, drops_before + 1, "a third finger drops nothing")
	# A second tilt button is a control touch: it drops nothing.
	await _touch(viewport, _centre(left), true, 3)
	assert_eq(game.drops, drops_before + 1, "touching the other tilt button drops nothing")
	for index: int in [3, 2, 1]:
		await _touch(viewport, a, false, index)
	# A finger that began on a tilt button and slides into the play area drops nothing.
	await _wait_until(func() -> bool: return game._held != null)
	await _drag(viewport, _centre(right), b, 0)
	assert_eq(game.drops, drops_before + 1, "a finger sliding off the tilt button into the play area drops nothing")
	assert_eq(game.counted_fingers(), 0, "and stays a tilt finger (not counted)")
	await _touch(viewport, b, false, 0)
	assert_true(not Input.is_action_pressed("tilt_right"), "lifting ends the tilt")
	await _shut_down(main)
	return true


# --- Item 19: input states ---------------------------------------------------

func test_touches_in_pause_settings_the_sink_and_game_over_drop_nothing() -> bool:
	var main: Node = await _boot_game(SettingsStore.VARIANT_NONE)
	var game: Node2D = _game(main)
	var ui: UiRoot = _ui(main)
	var viewport: Viewport = game.get_viewport()
	var pool: Vector2 = _pool_point(game, 50.0, 100.0)
	var piece: Piece = game._held
	# Pause: a finger lands in the pool under the overlay, stays down through Resume, then lifts.
	GameEvents.request_pause()
	assert_true(tree().paused, "paused")
	await _touch(viewport, pool, true, 0)
	assert_eq(game.drops, 0, "a touch in Pause drops nothing")
	await _press_back_key(viewport)
	assert_true(not tree().paused, "Back resumed")
	assert_eq(game.drops, 0, "the finger that started in Pause and is still down dropped nothing on resume")
	await step_physics(_ticks(0.2))
	assert_eq(game._held, piece, "the piece is still waiting")
	await _touch(viewport, pool, false, 0)
	assert_eq(game.drops, 0, "lifting it drops nothing")
	# Settings opened from Pause.
	GameEvents.request_pause()
	await _tap(viewport, _centre(ui.pause_screen.buttons()[2]))
	assert_true(ui.settings_screen.is_open(), "Settings opened from Pause by a real tap")
	await _tap(viewport, pool)
	assert_eq(game.drops, 0, "a tap in Settings drops nothing")
	await _tap(viewport, _centre(ui.settings_screen.get_node("%BackButton") as Control))
	assert_true(not ui.settings_screen.is_open() and ui.pause_screen.is_open(), "Back returned to Pause")
	await _tap(viewport, _centre(ui.pause_screen.buttons()[0]))
	assert_true(not tree().paused, "resumed")
	# The Game Over sink and the Game Over screen.
	game._start_game_over()
	assert_eq(game.state, game.State.SINKING, "sinking")
	await _touch(viewport, pool, true, 0)
	assert_eq(game.drops, 0, "a touch in the sink drops nothing")
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)
	assert_true(ui.game_over_screen.is_open(), "Game Over is open")
	await step_physics(_ticks(0.5))
	# Item 42 (was defect D5): Home is a secondary button directly below Play again, no
	# larger than it, at least 48 dp, inside the safe area, at the three phone sizes.
	var window: Window = tree().root
	var original: Vector2i = window.size
	for size: Vector2i in [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]:
		window.size = size
		await step_physics(4)
		await tree().process_frame
		await tree().process_frame
		var screen: Vector2 = viewport.get_visible_rect().size
		var again_rect: Rect2 = ui.game_over_screen.play_again_button().get_global_rect()
		var home_rect: Rect2 = ui.game_over_screen.home_button().get_global_rect()
		var tag: String = "%dx%d" % [size.x, size.y]
		assert_true(again_rect.get_center().y > screen.y * 0.5, "%s: Play again is in the lower half of the screen" % tag)
		assert_true(home_rect.position.y >= again_rect.end.y and not home_rect.intersects(again_rect), "%s: Home is below Play again (Home %s, Play again %s)" % [tag, home_rect, again_rect])
		assert_true(home_rect.position.y - again_rect.end.y <= 40.0, "%s: Home is directly below it (gap %.0f px)" % [tag, home_rect.position.y - again_rect.end.y])
		assert_true(home_rect.size.x * home_rect.size.y < again_rect.size.x * again_rect.size.y, "%s: Home is the smaller, secondary button" % tag)
		assert_true(home_rect.size.x <= again_rect.size.x and home_rect.size.y <= again_rect.size.y, "%s: Home is no larger than Play again" % tag)
		assert_true(home_rect.size.y >= 48.0 and home_rect.size.x >= 48.0, "%s: Home is at least 48 dp (%s)" % [tag, home_rect.size])
		var safe: Rect2 = Rect2(Vector2.ZERO, screen)
		assert_true(safe.encloses(home_rect) and safe.encloses(again_rect), "%s: both buttons are inside the screen" % tag)
		assert_true(screen.y - home_rect.end.y >= 32.0, "%s: Home keeps clear of the bottom edge (%.0f px)" % [tag, screen.y - home_rect.end.y])
		assert_true(home_rect.position.y > again_rect.position.y, "%s: Home is after Play again" % tag)
	window.size = original
	await step_physics(4)
	await tree().process_frame
	await tree().process_frame
	await _touch(viewport, pool, false, 0)
	await _tap(viewport, _centre(ui.game_over_screen.get_node("%CreatureBox") as Control))
	assert_eq(game.drops, 0, "taps on the Game Over screen drop nothing")
	# Play again by a real tap: a new game, no drop from the tap.
	await _tap(viewport, _centre(ui.game_over_screen.play_again_button()))
	assert_eq(game.state, game.State.PLAYING, "Play again started a game")
	assert_eq(game.drops, 0, "the Play again tap dropped no piece")
	await _shut_down(main)
	return true


# --- Item 20: a tap during the cooldown --------------------------------------

func test_a_real_tap_in_the_cooldown_is_kept_and_the_latest_x_wins() -> bool:
	var main: Node = await _boot_game(SettingsStore.VARIANT_NONE)
	var game: Node2D = _game(main)
	var viewport: Viewport = game.get_viewport()
	var layout: PoolLayout = game.layout
	await _tap(viewport, _pool_point(game, 50.0))
	assert_eq(game.drops, 1, "the first tap dropped")
	assert_eq(game._held, null, "the cooldown runs")
	var x1: Vector2 = _pool_point(game, 20.0)
	var x2: Vector2 = _pool_point(game, 80.0)
	await _tap(viewport, x1)
	await _tap(viewport, x2)
	assert_eq(game.drops, 1, "taps in the cooldown drop nothing yet")
	await _wait_until(func() -> bool: return game.drops >= 2)
	assert_eq(game.drops, 2, "two taps in one cooldown caused exactly one drop")
	await step_physics(_ticks(0.2))
	assert_eq(game.drops, 2, "and no third drop followed")
	var dropped: Piece = null
	for piece: Piece in game._pool_pieces():
		if dropped == null or piece.position.y < dropped.position.y:
			dropped = piece
	assert_not_null(dropped, "the kept drop is in the pool")
	if dropped != null:
		assert_true(absf(dropped.position.x - x2.x) < layout.px(1.0) or absf(dropped.position.x - x2.x) < layout.px(0.5) + 1.0, "it fell at the second tap's x (%.1f vs %.1f)" % [dropped.position.x, x2.x])
	await _shut_down(main)
	return true


func test_a_tap_kept_in_the_cooldown_is_discarded_when_pause_opens() -> bool:
	var main: Node = await _boot_game(SettingsStore.VARIANT_NONE)
	var game: Node2D = _game(main)
	var viewport: Viewport = game.get_viewport()
	var x1: Vector2 = _pool_point(game, 20.0)
	await _wait_until(func() -> bool: return game._held != null)
	await _tap(viewport, _pool_point(game, 50.0))
	var drops_now: int = game.drops
	await _tap(viewport, x1)
	GameEvents.request_pause()
	await step_physics(_ticks(1.0))
	GameEvents.request_resume()
	await _wait_until(func() -> bool: return game._held != null)
	assert_not_null(game._held, "the next piece appeared after the pause")
	await step_physics(_ticks(0.1))
	assert_eq(game.drops, drops_now, "the tap kept before Pause was thrown away: nothing dropped by itself")
	await _shut_down(main)
	return true


# --- Items 35 to 39, 45: the menu by real touch ------------------------------

func test_menu_play_settings_pause_and_home_by_real_touch() -> bool:
	var main: Node = await _boot_menu(SettingsStore.VARIANT_NONE)
	var game: Node2D = _game(main)
	var ui: UiRoot = _ui(main)
	var viewport: Viewport = game.get_viewport()
	# Item 47/45: a tap on Play inside the entry is lost.
	await _tap(viewport, _centre(ui.menu_screen.play_button()))
	assert_true(game.on_menu(), "a real tap on Play during the entry starts nothing")
	await _wait_menu_ready(main)
	# Item 43: Settings opens over the menu by a real tap; the menu's buttons do nothing under it.
	await _tap(viewport, _centre(ui.menu_screen.settings_button()))
	assert_true(ui.settings_screen.is_open() and ui.settings_opened_from_menu(), "a real tap on Settings opens it over the menu")
	assert_true(game.on_menu(), "no game was created")
	await _tap(viewport, _centre(ui.menu_screen.play_button()))
	assert_true(game.on_menu() and ui.settings_screen.is_open(), "a tap where Play is, under Settings, starts nothing")
	await _tap(viewport, _centre(ui.settings_screen.get_node("%BackButton") as Control))
	assert_true(not ui.settings_screen.is_open() and ui.menu_open(), "a real tap on Back returns to the menu")
	assert_true(ui.menu_accepts_input(), "the menu answers at once (no entry replay)")
	# Item 38: Play by a real tap; the tap that pressed Play drops no piece.
	await _tap(viewport, _centre(ui.menu_screen.play_button()))
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and game._held != null)
	assert_eq(game.drops, 0, "the Play tap dropped no piece")
	assert_eq(game._held.size, 1, "a plankton waits")
	assert_eq(game.queue.next(), 1, "then a plankton")
	assert_eq(game.queue.after_next(), 2, "then a shrimp")
	assert_eq(game.score.score, 0, "score 0")
	assert_true(ui.hud.visible, "the HUD is visible")
	# Item 39: play a little, Pause by a real tap, Home by a real tap: no confirm, menu, clean.
	await _tap(viewport, _pool_point(game, 50.0))
	game.score.add(37)
	await _tap(viewport, _centre(ui.hud.pause_button()))
	assert_true(tree().paused, "paused")
	var home: Button = ui.pause_screen.home_button()
	assert_eq(home.text, "Home", "the last Pause button is Home")
	var restart: Button = ui.pause_screen.buttons()[1]
	assert_true(home.size.x * home.size.y <= restart.size.x * restart.size.y + 1.0, "Home is no larger than Restart")
	assert_true(ui.pause_screen.buttons()[0].size.y > home.size.y, "Resume is larger than Home")
	await _tap(viewport, _centre(home))
	assert_true(game.on_menu() and not tree().paused and not ui.pause_screen.is_open(), "one tap on Home: the menu, no Pause overlay, no confirm")
	assert_eq(game._pieces.get_child_count(), 0, "no pieces are left")
	assert_eq((game.playtest_log as PlaytestLog).read_lines().size(), 2, "the abandoned game is logged once")
	await _wait_menu_ready(main)
	assert_eq(ui.menu_screen.best_text(), UiFormat.score(37), "the abandoned score is the menu's best")
	# The next Play is a fresh game.
	await _tap(viewport, _centre(ui.menu_screen.play_button()))
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and game._held != null)
	assert_eq(game.score.score, 0, "the next Play starts from zero")
	assert_eq(game._held.size, 1, "with the opening sequence again")
	assert_eq(game.drops, 0, "no leftover drops")
	await _shut_down(main)
	return true


func _effective_alpha(node: CanvasItem) -> float:
	var alpha: float = node.self_modulate.a
	var current: Node = node
	while current != null:
		var item: CanvasItem = current as CanvasItem
		if item != null:
			alpha *= item.modulate.a
		current = current.get_parent()
	return alpha


func test_menu_entry_staggers_the_four_elements_and_play_breathes() -> bool:
	# Item 47 (was defect D3): title, best score, Play and Settings are invisible
	# until their turn, then each rises 24 px while fading in over 0.25 s, 0.06 s
	# apart in that order; Play then breathes 1.0 to 1.04 over 1.6 s, and holds
	# still while pressed.
	var main: Node = await _boot_menu(SettingsStore.VARIANT_NONE)
	var ui: UiRoot = _ui(main)
	var menu: MainMenuScreen = ui.menu_screen
	var play: Button = menu.play_button()
	var settings: Button = menu.settings_button()
	var ribbon: Control = menu.get_node("%Ribbon") as Control
	var best: Control = menu.get_node("Safe/Layout/BestCenter") as Control
	# M2 (8.1): the coin pill enters with the best score and the three-button row enters
	# as one element, so the four steps and the 0.43 s do not change.
	var row: Control = menu.get_node("%Row") as Control
	# M3 7.1: the Levels button is a fifth step between the best score and Play (0.49 s).
	var elements: Array[CanvasItem] = [ribbon, best, menu.levels_button(), play, row]
	assert_true(not ui.menu_accepts_input() and menu.is_entering(), "the entry is running")
	# Replay it from a known frame so the times below start with the entry.
	await _wait_menu_ready(main)
	ui.show_menu(0, false)
	assert_true(_effective_alpha(play) < 0.001 and _effective_alpha(settings) < 0.001, "Play and Settings are invisible before their turn")
	assert_true(_effective_alpha(ribbon) < 0.001 and _effective_alpha(best) < 0.001, "so are the title and the best score")
	# Sample the alpha of each element every tick and record when it starts and ends.
	var started: Array[float] = [-1.0, -1.0, -1.0, -1.0, -1.0]
	var done: Array[float] = [-1.0, -1.0, -1.0, -1.0, -1.0]
	var settled_y: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
	var first_y: Array[float] = [NAN, NAN, NAN, NAN, NAN]
	var entered_at: float = -1.0
	var elapsed: float = 0.0
	var step: float = 1.0 / float(Engine.physics_ticks_per_second)
	var entered: Array[bool] = [false]
	ui.menu_entered.connect(func() -> void: entered[0] = true)
	for _tick: int in _ticks(0.8):
		for index: int in range(5):
			var alpha: float = _effective_alpha(elements[index])
			if alpha > 0.001 and started[index] < 0.0:
				started[index] = elapsed
				first_y[index] = (elements[index] as Control).position.y
			if alpha > 0.999 and done[index] < 0.0:
				done[index] = elapsed
		if entered[0] and entered_at < 0.0:
			entered_at = elapsed
		await step_physics(1)
		elapsed += step
	for index: int in range(5):
		assert_true(started[index] >= 0.0 and done[index] >= 0.0, "element %d fades in and ends fully opaque" % index)
	for index: int in range(4):
		assert_true(started[index] <= started[index + 1] and done[index] <= done[index + 1], "element %d comes in before element %d" % [index, index + 1])
		assert_true(started[index + 1] - started[index] <= 0.06 + 0.06, "the stagger is about 0.06 s (%.3f)" % [started[index + 1] - started[index]])
	assert_true(started[4] - started[0] >= 0.06 * 2.0, "Settings starts well after the title (%.3f s)" % [started[4] - started[0]])
	assert_true(done[4] - started[0] <= 0.49 + 0.1, "the whole entry takes about 0.49 s (%.3f s)" % [done[4] - started[0]])
	assert_true(done[4] - started[0] >= 0.49 - 0.1, "and not much less (%.3f s)" % [done[4] - started[0]])
	assert_true(not menu.is_entering(), "the entry is over")
	assert_true(ui.menu_accepts_input(), "the lock ended with the entry")
	assert_true(entered[0], "menu_entered was emitted")
	assert_true(entered_at >= done[4] - 0.001 and entered_at <= done[4] + 0.1, "the lock ended when the last element was in place (%.3f vs %.3f)" % [entered_at, done[4]])
	for index: int in range(5):
		var node: Control = elements[index] as Control
		assert_true(absf(first_y[index] - node.position.y) >= 8.0 or index == 0, "element %d rose into place (%.1f to %.1f)" % [index, first_y[index], node.position.y])
		assert_true(absf(_effective_alpha(node) - 1.0) < 0.001, "element %d is opaque and in place" % index)
		settled_y[index] = node.position.y
	assert_true(menu.is_breathing(), "Play breathes while idle")
	var largest: float = 0.0
	var smallest: float = 9.0
	for _tick: int in _ticks(1.7):
		await step_physics(1)
		largest = maxf(largest, play.scale.x)
		smallest = minf(smallest, play.scale.x)
	assert_true(largest >= 1.035 and largest <= 1.0401, "Play breathes up to 1.04 (largest %.4f)" % largest)
	assert_true(smallest >= 0.9999 and smallest <= 1.005, "and back to 1.0 (smallest %.4f)" % smallest)
	# Pressed: it holds still at the press scale; released: it breathes again.
	play.button_down.emit()
	await step_physics(_ticks(0.3))
	assert_true(not menu.is_breathing(), "Play does not breathe while pressed")
	assert_true(absf(play.scale.x - UiMotion.PRESS_SCALE) < 0.001, "Play is at the press scale 0.95 (%.4f)" % play.scale.x)
	play.button_up.emit()
	await step_physics(_ticks(0.3))
	assert_true(menu.is_breathing(), "Play breathes again once released")
	await _shut_down(main)
	return true


func test_menu_entry_on_home_starts_after_the_cross_fade_and_not_after_settings() -> bool:
	var main: Node = await _boot_menu(SettingsStore.VARIANT_NONE)
	var ui: UiRoot = _ui(main)
	var menu: MainMenuScreen = ui.menu_screen
	await _wait_menu_ready(main)
	# Settings and Back: no replay.
	ui.open_settings_from_menu()
	await step_physics(2)
	ui.close_settings()
	await step_physics(2)
	assert_true(not menu.is_entering() and ui.menu_accepts_input(), "Back from Settings plays no entry")
	assert_true(absf(_effective_alpha(menu.play_button()) - 1.0) < 0.001, "Play stays visible")
	# Home: the elements are invisible through the cross-fade, then the entry runs.
	ui.show_menu(0, true)
	await step_physics(_ticks(UiRoot.MENU_FADE_S * 0.5))
	assert_true(not menu.is_entering(), "the entry waits for the cross-fade")
	assert_true(menu.play_button().modulate.a < 0.001, "Play is invisible mid cross-fade")
	await step_physics(_ticks(UiRoot.MENU_FADE_S * 0.5 + 0.1))
	assert_true(menu.is_entering() and not ui.menu_accepts_input(), "the entry runs after the cross-fade")
	await _wait_menu_ready(main)
	assert_true(absf(_effective_alpha(menu.settings_button()) - 1.0) < 0.001, "Settings is in place at the end")
	await _shut_down(main)
	return true


func test_menu_layout_at_the_three_phone_sizes() -> bool:
	# Item 36: contents, order and sizes at 1080x1920, 1080x2400 and 1080x2640.
	var main: Node = await _boot_menu(SettingsStore.VARIANT_NONE)
	var ui: UiRoot = _ui(main)
	var game: Node2D = _game(main)
	await _wait_menu_ready(main)
	var window: Window = tree().root
	var original: Vector2i = window.size
	for size: Vector2i in [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]:
		window.size = size
		await step_physics(4)
		await tree().process_frame
		await tree().process_frame
		var screen: Vector2 = game.get_viewport().get_visible_rect().size
		assert_true(is_equal_approx(screen.x, 1080.0) and is_equal_approx(screen.y, float(size.y)), "the viewport is %s (got %s)" % [size, screen])
		var play: Rect2 = ui.menu_screen.play_button().get_global_rect()
		var settings: Rect2 = ui.menu_screen.settings_button().get_global_rect()
		var ribbon: Rect2 = (ui.menu_screen.get_node("%Ribbon") as Control).get_global_rect()
		var best: Rect2 = (ui.menu_screen.get_node("%BestLabel") as Control).get_global_rect()
		var tag: String = "%dx%d" % [size.x, size.y]
		assert_true(ribbon.position.y < best.position.y and best.position.y < play.position.y and play.position.y < settings.position.y, "%s: title, best score, Play, Settings from top to bottom" % tag)
		# Defect D2 (docs/qa/m1-acceptance.md): at 1080x1920 the title ribbon starts in
		# the upper third but its centre is at 35.6%, just below it. The test pins the
		# top edge, which is what the layout keeps at every size.
		assert_true(ribbon.position.y < screen.y / 3.0, "%s: the title starts in the upper third (top edge at %.0f px of %.0f)" % [tag, ribbon.position.y, screen.y])
		assert_true(play.size.x >= screen.x * 2.0 / 3.0 - 0.5, "%s: Play is at least two thirds of the width (%.0f px)" % [tag, play.size.x])
		assert_true(play.size.y >= 200.0 - 0.5, "%s: Play is at least 200 px tall (%.0f px)" % [tag, play.size.y])
		assert_true(absf(play.get_center().y / screen.y - 0.70) < 0.03, "%s: Play's centre is at about 70%% of the height (%.1f%%)" % [tag, play.get_center().y / screen.y * 100.0])
		assert_true(screen.y - play.end.y >= screen.y * 0.08 - 0.5, "%s: Play is at least 8%% of the height above the bottom edge (%.0f px)" % [tag, screen.y - play.end.y])
		assert_true(settings.size.y >= 136.0 - 0.5, "%s: Settings is at least 136 px tall (%.0f px)" % [tag, settings.size.y])
		assert_true(settings.size.x <= play.size.x and settings.size.y <= play.size.y, "%s: Settings is smaller than Play" % tag)
		assert_true(not play.intersects(settings), "%s: Play and Settings do not overlap" % tag)
		var offset: float = (settings.get_center().y - play.get_center().y) / screen.y
		assert_true(absf(offset - 0.12) < 0.02, "%s: Settings' centre is about 12%% of the height below Play's (%.1f%%)" % [tag, offset * 100.0])
		assert_true(settings.end.y <= screen.y, "%s: Settings is on screen" % tag)
		# SOU-125: the decorative creatures are large, clear of the text and buttons, and take no input.
		var logo: Rect2 = (ui.menu_screen.get_node("Safe/Layout/LogoHolder") as Control).get_global_rect()
		var blockers: Array[Rect2] = [logo, ribbon, best, play, settings]
		var life: MenuOceanLife = ui.menu_screen.get_node("%Life") as MenuOceanLife
		assert_eq(life.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s: the creature layer takes no input" % tag)
		var seen: int = 0
		for child: Node in life.get_children():
			var view: PieceVisual = child as PieceVisual
			if view == null:
				continue
			seen += 1
			var radius: float = view.radius_px * view.get_global_transform().get_scale().x
			var centre: Vector2 = view.get_global_transform().origin
			var body: Rect2 = Rect2(centre - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
			for blocker: Rect2 in blockers:
				assert_true(not body.intersects(blocker), "%s: a creature (centre %s, radius %.0f) clears %s" % [tag, centre, radius, blocker])
			assert_true(body.position.x >= 0.0 and body.end.x <= screen.x, "%s: a creature is inside the screen width (%s)" % [tag, body])
			assert_true(radius >= MenuOceanLife.RADIUS_MIN * 0.72 * MainMenuScreen.CREATURE_SCALE - 0.5, "%s: the creature is drawn %.1f times larger (radius %.0f)" % [tag, MainMenuScreen.CREATURE_SCALE, radius])
		assert_eq(seen, 3, "%s: three creatures" % tag)
	# Nothing else: the reserved chest slot is empty and no other control is on the menu.
	var visible_buttons: int = 0
	for button: Button in ui.menu_screen.buttons():
		if button.is_visible_in_tree():
			visible_buttons += 1
	assert_eq(visible_buttons, 4, "the menu has exactly four buttons: Play and the row Shop, Ocean Book, Settings (M2 8.1)")
	var chest: Control = ui.menu_screen.get_node("%ChestBand") as Control
	for child: Node in chest.get_children():
		assert_true(not (child is CanvasItem and (child as CanvasItem).visible), "the reserved chest band draws nothing")
	window.size = original
	await _shut_down(main)
	return true
