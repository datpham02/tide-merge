extends TestCase
## The main menu flow (m1-design.md section 10, revision 4; acceptance 35 to
## 47) on the live main scene: the app opens on the menu with no game running,
## Play starts a fresh game after the cross-fade, Home from Pause and from Game
## Over returns to the menu with nothing left of the game, nothing runs on the
## menu, the Back button does one step per screen, the menu's best score is
## current after every game, and the screens emit the signals of the SOU-122
## hand-off. The Play press and a menu-background tap go through
## `Input.parse_input_event` as real `InputEventScreenTouch` events (the whole
## pipeline: Input, the Window, the GUI's emulated click, `_unhandled_input`),
## because direct handler calls hid a bug in SOU-119. Every wait is a bounded
## number of physics ticks; the best score and the playtest log go to test
## files, never to the player's.

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const MAX_FRAMES: int = 400
## Physics ticks that cover the cross-fade plus the entry, with a margin.
const MENU_READY_S: float = UiRoot.MENU_FADE_S + UiRoot.MENU_ENTRY_S + 0.2
## Short drop timer for the "nothing runs" check.
const SHORT_TIMER_S: float = 1.0
const SHORT_WARN_S: float = 0.4

## Per-process test files (SOU-145): every checkout shares one `user://`
## folder, so with fixed names another checkout's suite running this file at
## the same time could write its best (120 in the Home-from-Pause test) into
## this run's file between saving 250 and reading it back.
var _log_path: String = "user://test_menu_flow_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_menu_flow_best_%d.cfg" % OS.get_process_id()
var _settings_path: String = "user://test_menu_flow_settings_%d.cfg" % OS.get_process_id()
var _signals: Array[String] = []


## Both check input during the menu entry and the transition, sampled over
## process frames (see TestCase.real_time_tests).
func real_time_tests() -> Array[String]:
	return [
		"test_play_through_a_real_touch_starts_one_fresh_game_after_the_transition",
		"test_back_does_one_step_on_every_screen",
	]


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for path: String in [_log_path, _best_path, _settings_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _ticks(seconds: float) -> int:
	return int(ceil(seconds * physics_hz()))


func _wait_until(condition: Callable) -> int:
	var frames: int = 0
	while frames < MAX_FRAMES and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


## The main scene as the app launches it, with the playtest log and the best
## score redirected to test files (the saved best starts at 0). Returned on
## the menu, during its entry.
func _boot() -> Node:
	_remove_files()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	await tree().process_frame
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	main.quits_app = false
	tree().root.add_child(main)
	var game: Node2D = main.get_node("Game") as Node2D
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	# The menu opened with the player's saved best before the redirect: show
	# it again the way launch does, from the (empty) test file.
	_ui(main).show_menu(game.best_score(), false)
	await step_physics(2)
	await tree().process_frame
	return main


func _ui(main: Node) -> UiRoot:
	return main.get_node("Ui") as UiRoot


func _game(main: Node) -> Node2D:
	return main.get_node("Game") as Node2D


func _shut_down(main: Node) -> void:
	await step_physics(2)
	tree().root.remove_child(main)
	main.free()
	_remove_files()


## Waits for the menu's cross-fade and entry to finish.
func _wait_menu_ready(main: Node) -> void:
	var ui: UiRoot = _ui(main)
	await _wait_until(func() -> bool: return ui.menu_accepts_input() and not main.transitioning())


## Presses Play through the button's signal and waits for the game to be live.
func _start_game(main: Node) -> void:
	await _wait_menu_ready(main)
	var game: Node2D = _game(main)
	_ui(main).menu_screen.play_button().pressed.emit()
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and game._held != null)


## A real touch of finger `index` at `at` (viewport coordinates) through the
## Input singleton. Input buffers it and the display server flushes it at the
## start of the next main-loop iteration, before that iteration's process
## step; two process frames guarantee it has been delivered whether this is
## called from a process or a physics frame.
func _touch(viewport: Viewport, at: Vector2, pressed: bool, index: int = 0) -> void:
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.position = viewport.get_final_transform() * at
	touch.index = index
	touch.pressed = pressed
	Input.parse_input_event(touch)
	await tree().process_frame
	await tree().process_frame


## A real tap (touch-down, then lift) at `at`.
func _tap(viewport: Viewport, at: Vector2, index: int = 0) -> void:
	await _touch(viewport, at, true, index)
	await _touch(viewport, at, false, index)


## The desktop Esc key (the same action as Android Back), as a key event. A
## frame passes first: two Backs in one frame are the same press to the flow.
func _press_back_key(viewport: Viewport) -> void:
	await tree().process_frame
	for pressed: bool in [true, false]:
		var key: InputEventKey = InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.physical_keycode = KEY_ESCAPE
		key.pressed = pressed
		viewport.push_input(key, true)


## The Android Back button, as the OS go-back request.
func _press_back_android(main: Node) -> void:
	await tree().process_frame
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)


func _log_lines(game: Node2D) -> PackedStringArray:
	return (game.playtest_log as PlaytestLog).read_lines()


func _saved_best() -> int:
	return ScoreKeeper.new(_best_path).best


func _record(name: String) -> void:
	_signals.append(name)


# --- Launch ------------------------------------------------------------------

func test_app_starts_on_the_menu_with_no_game_running() -> bool:
	# Acceptance 35, 37 and 44: the menu, and nothing of a game.
	var main: Node = await _boot()
	var ui: UiRoot = _ui(main)
	var game: Node2D = _game(main)
	assert_true(ui.menu_open(), "the main menu is open on launch")
	assert_true(not ui.hud.visible, "no HUD under the menu")
	assert_true(not ui.overlay_open(), "no Pause, Settings or Game Over")
	assert_true(game.on_menu(), "no game exists")
	assert_eq(game._held, null, "no waiting piece")
	assert_eq(game._pieces.get_child_count(), 0, "no pieces")
	assert_true(not game._world.visible, "the pool is not shown")
	assert_true(not game.drop_timer.is_running(), "no drop timer")
	assert_true(not game._timer_ring.is_shown(), "no ring")
	assert_true(not tree().paused, "the menu is not a paused game")
	assert_eq(ui.menu_screen.best_text(), UiFormat.score(0), "a first launch shows a best score of 0")
	assert_eq(tree().quit_on_go_back, false, "Back is handled by the game, not by the OS")
	# The entry plays first: the menu ignores input until it is over.
	assert_true(not ui.menu_accepts_input(), "the menu is locked during its entry")
	await _wait_menu_ready(main)
	assert_true(ui.menu_accepts_input(), "the menu accepts input after the entry")
	# Time passes on the menu: no piece, no auto-drop, no clock, no sound, no log line.
	game.sound.reset_counts()
	await step_physics(_ticks(1.0))
	assert_eq(game._held, null, "still no waiting piece after a second")
	assert_eq(game._pieces.get_child_count(), 0, "still no pieces")
	assert_eq(game.auto_drops, 0, "no auto-drop")
	assert_eq(game.drops, 0, "no drop")
	assert_eq(game.play_time, 0.0, "the playtest clock did not run")
	assert_eq(game.tide_time, 0.0, "the tide did not move")
	assert_true(not game.loss.warning_active, "no loss warning")
	assert_eq(game.sound.count(SoundStub.CUE_TIMER_TICK) + game.sound.count(SoundStub.CUE_PULSE) + game.sound.count(SoundStub.CUE_TIDE_TURN), 0, "no game cue on the menu")
	assert_eq(_log_lines(game).size(), 0, "the playtest log has no line")
	# A real tap on the menu background (between the ribbon and the Best badge)
	# drops nothing, because there is no game.
	var viewport: Viewport = game.get_viewport()
	var fill: Control = ui.menu_screen.get_node("%Fill") as Control
	await _tap(viewport, fill.get_global_rect().get_center())
	await step_physics(2)
	assert_true(game.on_menu(), "a tap on the background starts nothing")
	assert_eq(game._held, null, "and drops nothing")
	assert_eq(game.drops, 0, "no drop counted")
	# Requests that only make sense in a game do nothing on the menu.
	GameEvents.request_restart()
	GameEvents.request_pause()
	assert_true(game.on_menu(), "Restart and Pause requests start nothing on the menu")
	assert_true(not tree().paused, "and pause nothing")
	# A setting changed from the menu never creates a game; the next Play uses it.
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_TIDE)
	assert_true(game.on_menu(), "changing the twist variant on the menu starts no game")
	assert_eq(game._pieces.get_child_count(), 0, "and moves no piece")
	assert_eq(_log_lines(game).size(), 0, "and adds no log line")
	await _start_game(main)
	assert_true(game._tide_enabled, "the next Play uses the new variant")
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	await _wait_until(func() -> bool: return game._held != null)
	# The app goes to the background and back on the menu: the menu stays as it is.
	GameEvents.request_pause()
	ui.pause_screen.home_button().pressed.emit()
	await _wait_menu_ready(main)
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_true(not tree().paused, "the app background pauses nothing on the menu")
	assert_true(not ui.pause_screen.is_open(), "no Pause overlay on the menu")
	assert_true(ui.menu_open() and ui.menu_accepts_input(), "the menu is as it was")
	await _shut_down(main)
	return true


# --- Play --------------------------------------------------------------------

func test_play_through_a_real_touch_starts_one_fresh_game_after_the_transition() -> bool:
	# Acceptance 38 and 47: a real InputEventScreenTouch on Play, the lock
	# before the entry has finished, the transition, no drop from the tap.
	var main: Node = await _boot()
	var ui: UiRoot = _ui(main)
	var game: Node2D = _game(main)
	var viewport: Viewport = game.get_viewport()
	var play_at: Vector2 = ui.menu_screen.play_button().get_global_rect().get_center()
	# About 0.1 s after launch: inside the entry, the tap is lost.
	await _tap(viewport, play_at)
	await step_physics(2)
	assert_true(game.on_menu(), "a tap on Play during the entry starts no game")
	await _wait_menu_ready(main)
	var game_id_before: int = game._game_id
	await _touch(viewport, play_at, true)
	assert_true(game.on_menu(), "the touch-down on Play starts nothing yet (the button fires on release)")
	await _touch(viewport, play_at, false)
	assert_eq(game.state, game.State.STARTING, "Play built the game; it waits for the transition")
	assert_true(ui.menu_open(), "the menu is still fading")
	assert_true(ui.hud.visible, "the HUD appears with the transition")
	assert_eq(ui.hud.score_text(), UiFormat.score(0), "score 0 on the HUD")
	assert_eq(game._held, null, "no waiting piece during the transition")
	assert_true(not ui.menu_accepts_input(), "the menu ignores input during the transition")
	# A second tap on Play during the transition: still one game.
	await _tap(viewport, play_at)
	assert_eq(game._game_id, game_id_before + 1, "a double tap on Play starts one game")
	# A finger down in the play area during the transition, kept down past it.
	var pool_at: Vector2 = Vector2(game.layout.centre_x, game.layout.drop_y + game.layout.px(40.0))
	await _touch(viewport, pool_at, true, 1)
	assert_eq(game.drops, 0, "a touch during the transition drops nothing")
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING)
	assert_true(not ui.menu_open(), "the menu is gone when the transition ends")
	assert_not_null(game._held, "the first waiting piece appears when the transition ends")
	if game._held != null:
		assert_eq(game._held.size, 1, "the first piece is a plankton")
		assert_true(is_equal_approx(game._held.position.x, game.layout.centre_x), "at the top centre")
	assert_eq(game.queue.next(), 1, "then a plankton")
	assert_eq(game.queue.after_next(), 2, "then a shrimp")
	assert_eq(ui.hud.next_size(), 1, "the Next preview shows the second plankton")
	assert_eq(game.score.score, 0, "score 0")
	assert_eq(game.drops, 0, "the finger kept down from the transition dropped nothing")
	assert_true(not game.drop_timer.is_running(), "no timer on an opening piece")
	assert_eq(game.tide_time, 0.0, "the tide is at its start")
	await _touch(viewport, pool_at, false, 1)
	await step_physics(2)
	assert_eq(game.drops, 0, "lifting it drops nothing either")
	# The next touch-down drops, through the same real pipeline.
	await _touch(viewport, pool_at, true, 1)
	assert_eq(game.drops, 1, "a fresh touch in the pool drops")
	await _touch(viewport, pool_at, false, 1)
	assert_eq(game._game_id, game_id_before + 1, "still one game")
	await _shut_down(main)
	return true


# --- Home --------------------------------------------------------------------

func test_home_from_pause_returns_to_the_menu_and_counts_the_abandoned_score() -> bool:
	# Acceptance 39, 40, 41 and 47: one tap, no confirm, logged as quit, the
	# score counts toward the best and is saved at once, the next Play is fresh.
	var main: Node = await _boot()
	var ui: UiRoot = _ui(main)
	var game: Node2D = _game(main)
	game.score.best = 100
	game.score.save_best()
	await _start_game(main)
	game.pointer_pressed(Vector2(game.layout.centre_x, game.layout.drop_y))
	game.pointer_released()
	await step_physics(_ticks(0.5))
	game.score.add(120)
	assert_eq(game.score.best, 120, "the HUD best rose to 120 during play")
	GameEvents.request_pause()
	assert_true(tree().paused and ui.pause_screen.is_open(), "paused")
	await step_physics(_ticks(0.5))
	var play_time: float = game.play_time
	var names: Array[String] = []
	for button: Button in ui.pause_screen.buttons():
		names.append(button.text)
	assert_eq(ui.pause_screen.home_button().text, "Home", "Pause has a Home button")
	assert_true(ui.pause_screen.home_button().get_index() > ui.pause_screen.buttons()[-1].get_index(), "Home is the last button of Pause")
	ui.pause_screen.home_button().pressed.emit()
	# At once: the game is over and gone, the tree runs, the overlay is closed.
	assert_true(game.on_menu(), "Home ends the game in one tap")
	assert_true(not tree().paused, "the menu is not a paused game")
	assert_true(not ui.pause_screen.is_open(), "the Pause overlay is gone")
	assert_eq(game._pieces.get_child_count(), 0, "no pieces are left")
	assert_eq(game._held, null, "no waiting piece is left")
	assert_true(not game.drop_timer.is_running(), "the drop timer is reset")
	assert_eq(_saved_best(), 120, "the abandoned score is saved as the best at that moment")
	var lines: PackedStringArray = _log_lines(game)
	assert_eq(lines.size(), 2, "one log line for the abandoned game (plus the header)")
	if lines.size() == 2:
		var fields: PackedStringArray = lines[1].split(",")
		assert_eq(fields[11], PlaytestLog.END_QUIT, "logged as quit")
		assert_eq(fields[4], "120", "with its score")
		assert_eq(fields[7], "1", "and its drops")
		assert_eq(fields[3], "%.1f" % play_time, "with the play time up to the tap, paused time excluded")
	# The menu cross-fades in and its entry plays: Play is ignored at 0.3 s and works at 0.7 s.
	assert_true(ui.menu_open(), "the menu is coming in")
	assert_true(not ui.game_over_screen.new_best_visible() and not ui.game_over_screen.is_open(), "no New best badge for an abandoned game")
	await step_physics(_ticks(0.3))
	ui.menu_screen.play_button().pressed.emit()
	await step_physics(1)
	assert_true(game.on_menu(), "a tap on Play 0.3 s after Home starts no game")
	await step_physics(_ticks(0.5))
	assert_true(ui.menu_accepts_input(), "the menu responds about 0.63 s after Home")
	assert_true(not ui.hud.visible, "the HUD is hidden under the menu")
	assert_eq(ui.menu_screen.best_text(), UiFormat.score(120), "the menu shows the new best")
	ui.menu_screen.play_button().pressed.emit()
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and game._held != null)
	assert_eq(game.score.score, 0, "the next Play starts from zero")
	assert_eq(game.drops, 0, "no drops carried over")
	assert_eq(game._spawned, 1, "the opening sequence starts again")
	assert_eq(game._held.size, 1, "with a plankton")
	assert_eq(game._pieces.get_child_count(), 1, "only the waiting piece exists")
	assert_true(not game.loss.warning_active, "no leftover warning")
	# A game left below the best leaves the best alone.
	game.score.add(80)
	GameEvents.request_pause()
	ui.pause_screen.home_button().pressed.emit()
	await _wait_menu_ready(main)
	assert_eq(_saved_best(), 120, "a game left at 200 total does not change a best of 120")
	game.score.best = 100
	game.score.save_best()
	await _start_game(main)
	game.score.add(80)
	GameEvents.request_pause()
	ui.pause_screen.home_button().pressed.emit()
	await _wait_menu_ready(main)
	assert_eq(_saved_best(), 100, "a game left at 80 leaves a best of 100")
	assert_eq(ui.menu_screen.best_text(), UiFormat.score(100), "and the menu shows 100")
	assert_eq(_log_lines(game).size(), 4, "every abandoned game is logged once")
	await _shut_down(main)
	return true


func test_home_in_the_blue_whale_celebration_abandons_the_game() -> bool:
	# Acceptance 39, last sentence: Pause in the celebration, then Home.
	var main: Node = await _boot()
	var ui: UiRoot = _ui(main)
	var game: Node2D = _game(main)
	await _start_game(main)
	game.state = game.State.CELEBRATING
	GameEvents.request_pause()
	assert_true(tree().paused, "Pause opens in the celebration")
	ui.pause_screen.home_button().pressed.emit()
	assert_true(game.on_menu(), "Home abandons the game")
	assert_true(not tree().paused, "and clears the paused state")
	assert_eq(_log_lines(game).size(), 2, "logged as one game")
	await _wait_menu_ready(main)
	assert_true(ui.menu_accepts_input(), "the menu is up")
	await _shut_down(main)
	return true


func test_home_from_game_over_returns_to_the_menu_without_a_new_log_line() -> bool:
	# Acceptance 42: Home after Game Over logs nothing more and the menu's best
	# equals the best shown on Game Over; Play again never shows the menu.
	var main: Node = await _boot()
	var ui: UiRoot = _ui(main)
	var game: Node2D = _game(main)
	await _start_game(main)
	game.score.add(50)
	game._start_game_over()
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)
	assert_true(ui.game_over_screen.is_open(), "Game Over is open")
	assert_eq(ui.game_over_screen.best_text(), "Best %s" % UiFormat.score(50), "Game Over shows the best")
	assert_eq(_log_lines(game).size(), 2, "the lost game is logged")
	assert_true(ui.game_over_screen.home_button().get_index() > ui.game_over_screen.play_again_button().get_index(), "Home sits after (below) Play again")
	ui.game_over_screen.home_button().pressed.emit()
	assert_true(game.on_menu(), "Home goes to the menu in one tap")
	assert_true(not ui.game_over_screen.is_open(), "Game Over is closed")
	assert_eq(game._pieces.get_child_count(), 0, "no pieces")
	await _wait_menu_ready(main)
	assert_eq(ui.menu_screen.best_text(), UiFormat.score(50), "the menu's best equals the Game Over best")
	assert_eq(_log_lines(game).size(), 2, "Home from Game Over adds no log line")
	assert_eq(_saved_best(), 50, "the best is unchanged")
	# Play again from a second Game Over starts a game at once, no menu.
	await _start_game(main)
	game._start_game_over()
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)
	ui.game_over_screen.play_again_button().pressed.emit()
	assert_eq(game.state, game.State.PLAYING, "Play again starts a game at once")
	assert_true(not ui.menu_open(), "without showing the menu")
	await _shut_down(main)
	return true


# --- Nothing runs on the menu ------------------------------------------------

func test_the_drop_timer_and_the_game_clocks_do_not_run_on_the_menu() -> bool:
	# Acceptance 44 and 49: Home with the timer in its warning; then nothing
	# moves. The timer is off in the shipped data; QA's flag turns it on.
	var main: Node = await _boot()
	var ui: UiRoot = _ui(main)
	var game: Node2D = _game(main)
	await _start_game(main)
	game.balance.values["drop_timer_enabled"] = true
	game.balance.values["drop_timer_s"] = SHORT_TIMER_S
	game.balance.values["drop_timer_warn_s"] = SHORT_WARN_S
	for _drop: int in 3:
		await _wait_until(func() -> bool: return game._held != null)
		game.pointer_pressed(Vector2(game.layout.centre_x, game.layout.drop_y))
		game.pointer_released()
		await step_physics(1)
	game.queue._queue[0] = 1
	await _wait_until(func() -> bool: return game._held != null)
	assert_true(game.drop_timer.is_running(), "the timer runs on the fourth piece")
	await _wait_until(func() -> bool: return game.drop_timer.is_warning())
	assert_true(game.drop_timer.is_warning(), "in the warning")
	GameEvents.request_pause()
	ui.pause_screen.home_button().pressed.emit()
	assert_true(game.on_menu(), "on the menu")
	assert_true(not game.drop_timer.is_running(), "the drop timer stopped")
	assert_true(not game._timer_ring.is_shown(), "no ring")
	var play_time: float = game.play_time
	var tide_time: float = game.tide_time
	var drops: int = game.drops
	game.sound.reset_counts()
	await step_physics(_ticks(SHORT_TIMER_S * 2.0))
	assert_eq(game.auto_drops, 0, "no auto-drop on the menu")
	assert_eq(game.drops, drops, "no piece dropped on the menu")
	assert_eq(game._held, null, "no waiting piece appeared")
	assert_eq(game._pieces.get_child_count(), 0, "no pieces")
	assert_true(not game.drop_timer.is_running(), "the timer still does not run")
	assert_eq(game.sound.count(SoundStub.CUE_TIMER_TICK), 0, "no timer_tick")
	assert_eq(game.sound.count(SoundStub.CUE_DROP), 0, "no drop cue")
	assert_eq(game.sound.count(SoundStub.CUE_PULSE), 0, "no pulse")
	assert_eq(game.play_time, play_time, "the playtest clock is stopped")
	assert_eq(game.tide_time, tide_time, "the tide is stopped")
	assert_true(not game.loss.warning_active, "no loss warning")
	assert_eq(game._cooldown, 0.0, "no cooldown")
	# The next game starts with a full timer later: the first piece has none.
	await _start_game(main)
	assert_true(not game.drop_timer.is_running(), "no leftover timer on the first piece")
	assert_eq(game.auto_drops, 0, "auto_drops reset")
	assert_eq(game._held.visual.shake_offset(), 0.0, "no leftover shake")
	await _shut_down(main)
	return true


# --- Back --------------------------------------------------------------------

func test_back_does_one_step_on_every_screen() -> bool:
	# Acceptance 45, with the desktop Esc key and the Android go-back request.
	var main: Node = await _boot()
	var ui: UiRoot = _ui(main)
	var game: Node2D = _game(main)
	var viewport: Viewport = game.get_viewport()
	# Menu, during the entry: ignored. After: exits the app.
	await _press_back_key(viewport)
	assert_eq(main.exit_requests, 0, "Back during the menu entry does nothing")
	await _wait_menu_ready(main)
	await _press_back_key(viewport)
	assert_eq(main.exit_requests, 1, "Back on the menu exits the app")
	assert_true(ui.menu_open(), "(the test keeps the process alive)")
	await _press_back_android(main)
	assert_eq(main.exit_requests, 2, "the Android go-back request is the same action")
	# Settings from the menu: Back returns to the menu, no entry, no lock.
	ui.menu_screen.settings_button().pressed.emit()
	assert_true(ui.settings_screen.is_open() and ui.settings_opened_from_menu(), "Settings opens from the menu")
	assert_true(not ui.pause_screen.is_open(), "no Pause behind it")
	ui.menu_screen.play_button().pressed.emit()
	assert_true(game.on_menu(), "the menu's buttons do nothing under Settings")
	await _press_back_key(viewport)
	assert_true(not ui.settings_screen.is_open(), "Back closes Settings")
	assert_true(ui.menu_open() and ui.menu_accepts_input(), "and the menu responds at once")
	assert_eq(main.exit_requests, 2, "without exiting")
	# In the game: Pause. In Pause: Resume.
	await _start_game(main)
	await _press_back_key(viewport)
	assert_true(tree().paused and ui.pause_screen.is_open(), "Back in the game opens Pause")
	assert_true(not game.on_menu(), "and does not go Home")
	await _press_back_key(viewport)
	assert_true(not tree().paused and not ui.pause_screen.is_open(), "Back in Pause resumes")
	# The same press arriving as both the OS request and a key event in one
	# frame is one step (no frame passes between the two here).
	await tree().process_frame
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	var same_frame_key: InputEventKey = InputEventKey.new()
	same_frame_key.keycode = KEY_ESCAPE
	same_frame_key.physical_keycode = KEY_ESCAPE
	same_frame_key.pressed = true
	viewport.push_input(same_frame_key, true)
	assert_true(tree().paused and ui.pause_screen.is_open(), "one press is one step: Pause is open, not opened and closed")
	# Settings from Pause: Back returns to Pause.
	ui.pause_screen.buttons()[2].pressed.emit()
	assert_true(ui.settings_screen.is_open() and not ui.settings_opened_from_menu(), "Settings opens from Pause")
	await _press_back_key(viewport)
	assert_true(not ui.settings_screen.is_open() and ui.pause_screen.is_open(), "Back from Settings returns to Pause")
	assert_true(tree().paused, "still paused")
	await tree().process_frame
	await _press_back_android(main)
	assert_true(not tree().paused, "Back in Pause resumes (Android)")
	# In the celebration: Pause, like in play.
	game.state = game.State.CELEBRATING
	await tree().process_frame
	await _press_back_key(viewport)
	assert_true(tree().paused, "Back in the celebration opens Pause")
	await tree().process_frame
	await _press_back_key(viewport)
	assert_true(not tree().paused, "and Back resumes it")
	game.state = game.State.PLAYING
	# During the Game Over sink: nothing. On Game Over: Home, no game started.
	game._start_game_over()
	assert_eq(game.state, game.State.SINKING, "sinking")
	await tree().process_frame
	await _press_back_key(viewport)
	assert_true(not tree().paused and not ui.pause_screen.is_open(), "Back during the sink does nothing")
	assert_eq(game.state, game.State.SINKING, "still sinking")
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)
	assert_true(ui.game_over_screen.is_open(), "Game Over is open")
	await tree().process_frame
	await _press_back_key(viewport)
	assert_true(game.on_menu(), "Back on Game Over goes Home")
	assert_true(not ui.game_over_screen.is_open(), "Game Over is closed")
	assert_eq(game._pieces.get_child_count(), 0, "and starts no game")
	# Double Back: the second press falls inside the lock; a third after the entry exits.
	await tree().process_frame
	await _press_back_key(viewport)
	assert_eq(main.exit_requests, 2, "a second Back right after Home does not exit")
	assert_true(ui.menu_open(), "still on the menu")
	await _wait_menu_ready(main)
	await _press_back_key(viewport)
	assert_eq(main.exit_requests, 3, "a third Back after the entry exits")
	await _shut_down(main)
	return true


# --- Best score --------------------------------------------------------------

func test_menu_best_score_is_current_after_every_game_and_after_reset() -> bool:
	# Acceptance 37, 42 and 43.
	var main: Node = await _boot()
	var ui: UiRoot = _ui(main)
	var game: Node2D = _game(main)
	await _wait_menu_ready(main)
	assert_eq(ui.menu_screen.best_text(), UiFormat.score(0), "0 on a first launch")
	await _start_game(main)
	game.score.add(250)
	game._start_game_over()
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)
	assert_true(ui.game_over_screen.new_best_visible(), "New best on Game Over")
	ui.game_over_screen.home_button().pressed.emit()
	await _wait_menu_ready(main)
	assert_eq(ui.menu_screen.best_text(), UiFormat.score(250), "the menu shows the best after a game")
	assert_eq(_saved_best(), 250, "and it is saved")
	# Reset best score from Settings opened from the menu: 0 on return.
	ui.menu_screen.settings_button().pressed.emit()
	assert_true(ui.settings_opened_from_menu(), "Settings from the menu")
	ui.settings_screen.reset_best_requested.emit()
	assert_eq(_saved_best(), 0, "the best is reset in storage")
	ui.settings_screen.back_pressed.emit()
	assert_true(ui.menu_open() and not ui.settings_screen.is_open(), "Back returns to the menu")
	assert_eq(ui.menu_screen.best_text(), UiFormat.score(0), "the menu shows 0 on return")
	assert_true(game.on_menu(), "no game started")
	await _shut_down(main)
	return true


# --- Hand-off signals --------------------------------------------------------

func test_menu_and_home_buttons_emit_the_handoff_signals() -> bool:
	# SOU-122 hand-off: MainMenuScreen `play_pressed` and `settings_pressed`,
	# PauseScreen and GameOverScreen `home_pressed`, and UiRoot re-emits them
	# as `menu_play_pressed`, `menu_settings_pressed` and `home_pressed`.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_settings_path))
	var ui: UiRoot = (load(UI_SCENE) as PackedScene).instantiate() as UiRoot
	ui.setup(SettingsStore.load_from(_settings_path), null)
	tree().root.add_child(ui)
	for pair: Array in [[ui.menu_screen, "play_pressed"], [ui.menu_screen, "settings_pressed"], [ui.pause_screen, "home_pressed"], [ui.game_over_screen, "home_pressed"], [ui, "menu_play_pressed"], [ui, "menu_settings_pressed"], [ui, "home_pressed"]]:
		var node: Node = pair[0]
		var signal_name: String = pair[1]
		assert_true(node.has_signal(signal_name), "%s has %s" % [node.name, signal_name])
	_signals.clear()
	ui.menu_screen.play_pressed.connect(_record.bind("menu.play_pressed"))
	ui.menu_screen.settings_pressed.connect(_record.bind("menu.settings_pressed"))
	ui.pause_screen.home_pressed.connect(_record.bind("pause.home_pressed"))
	ui.game_over_screen.home_pressed.connect(_record.bind("game_over.home_pressed"))
	ui.menu_play_pressed.connect(_record.bind("ui.menu_play_pressed"))
	ui.menu_settings_pressed.connect(_record.bind("ui.menu_settings_pressed"))
	ui.home_pressed.connect(_record.bind("ui.home_pressed"))
	ui.show_menu(0, false)
	assert_true(ui.menu_open(), "the menu is open")
	ui.menu_screen.play_button().pressed.emit()
	assert_eq(_signals, ["menu.play_pressed"], "during the entry the menu emits, UiRoot does not re-emit")
	await _wait_until(func() -> bool: return ui.menu_accepts_input())
	_signals.clear()
	ui.menu_screen.play_button().pressed.emit()
	ui.menu_screen.settings_button().pressed.emit()
	# UiRoot connected first, so its re-emit is recorded before the screen's own signal.
	assert_eq(_signals, ["ui.menu_play_pressed", "menu.play_pressed", "ui.menu_settings_pressed", "menu.settings_pressed"], "Play and Settings reach the flow owner")
	_signals.clear()
	ui.pause_screen.home_button().pressed.emit()
	ui.game_over_screen.home_button().pressed.emit()
	assert_eq(_signals, ["ui.home_pressed", "pause.home_pressed", "ui.home_pressed", "game_over.home_pressed"], "both Home buttons reach the flow owner")
	tree().root.remove_child(ui)
	ui.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_settings_path))
	return true
