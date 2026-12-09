extends Node
## Main scene root and owner of the screen flow (m1-design.md section 10,
## revision 4): the app opens on the main menu with no game running; Play
## starts a game after a 0.2 s cross-fade; Home from Pause or Game Over ends
## the game and returns to the menu; Settings from the menu returns to the
## menu; the Android Back button (and the desktop Esc key) does one step per
## press, as the table in section 10 says. The game scene is the child
## `Game`; the screens (`Ui`, SOU-111 and SOU-122) sit beside it and listen
## to `GameEvents`. The flow talks to them through `UiRoot` and the game's
## `prepare_game()`, `begin_play()` and `abandon_game()`.

const GAME_NODE: String = "Game"
const UI_NODE: String = "Ui"
## The SOU-110 placeholder HUD inside the game scene (`scenes/game/game.tscn`).
## It is only for running the game scene on its own.
const PLACEHOLDER_HUD: String = "Game/HUD"

## Tests turn this off: Back on the menu then only counts in `exit_requests`
## instead of quitting the process that runs the tests.
var quits_app: bool = true
## Times Back on the menu asked to exit the app.
var exit_requests: int = 0

## A transition is running (Play's cross-fade, or Home's cross-fade and menu
## entry): Play, Home and Back are ignored until it ends.
var _transitioning: bool = false
## Process frame of the last Back handled: one press is one step, even when
## the same press arrives both as the OS notification and as a key event.
var _last_back_frame: int = -1
## The shown win completed a tier: its cue plays when the count-up ends.
var _tier_cue_pending: bool = false

@onready var _game: Node2D = $Game
@onready var _ui: UiRoot = $Ui


## Runs before the children are ready. The game must not start a game on its
## own under the menu, and this node must keep processing while the tree is
## paused (Pause is a paused tree) to hear Back and run the transitions; the
## game and the backdrop keep pausing with the tree as before.
func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for child: Node in get_children():
		if child.name != UI_NODE and child.process_mode == Node.PROCESS_MODE_INHERIT:
			child.process_mode = Node.PROCESS_MODE_PAUSABLE
	var game: Node = get_node_or_null(GAME_NODE)
	if game != null:
		game.set("autostart", false)


func _ready() -> void:
	if not has_node(GAME_NODE) or not has_node(UI_NODE):
		push_error("Main: the game scene or the UI is missing")
		return
	_hide_placeholder_hud()
	# Back is ours: Android must not quit the app on its own.
	get_tree().quit_on_go_back = false
	_ui.menu_play_pressed.connect(_on_play_pressed)
	_ui.menu_settings_pressed.connect(_ui.open_settings_from_menu)
	_ui.home_pressed.connect(_on_home_pressed)
	_ui.menu_hidden.connect(_on_menu_hidden)
	_ui.menu_entered.connect(_on_menu_entered)
	_wire_m2()
	_wire_levels()
	# Launch: the menu, no cross-fade, the entry from the first frame.
	_transitioning = true
	_ui.show_menu(_game.best_score(), false)
	refresh_daily_dot()


## The real UI replaces the placeholder HUD, so the placeholder is hidden here,
## in code. A `visible = false` override in `main.tscn` is not enough: the
## Android export converts the text scene to binary and dropped that override,
## so the placeholder showed on top of the real HUD on the phone. The layer is
## hidden, not removed: its script keeps the desktop keyboard stand-ins (P, R,
## 1-4, C, F3, L), which do not depend on it being visible. It has no tilt
## buttons or tilt keys any more (Board 2026-12-06: Tilt is motion only).
func _hide_placeholder_hud() -> void:
	var placeholder: CanvasLayer = get_node_or_null(PLACEHOLDER_HUD) as CanvasLayer
	if placeholder == null:
		push_error("Main: the placeholder HUD is missing at %s" % PLACEHOLDER_HUD)
		return
	placeholder.visible = false


# --- M2 wiring (m2-design.md 2.3, 4.4, 8.6, 10.3; SOU-151) -------------------

## One economy for the game and the screens (the start inventory was given
## once when it opened, `PowerUps.shared`); the game's book toasts go to the
## real HUD; Game Over gets the game's coins and book row; a developer button
## refreshes the tray's counts.
func _wire_m2() -> void:
	_ui.set_economy(_game.economy())
	_game.book_toast = _ui.show_book_toast
	GameEvents.game_over.connect(_on_game_over)
	_ui.settings_screen.progress_changed.connect(_on_progress_changed)


## Runs after `UiRoot` has filled Game Over (it connected first): the coin row
## counts up the coins already saved at the start of the sink, with the `coin`
## cue per step, and the book row lists the game's unlocks.
func _on_game_over(_score: int, _best: int, _largest: int, _is_new_best: bool) -> void:
	_ui.show_game_over_coins(_game.coins_earned)
	_ui.show_game_over_book(_game.book_unlocks, _game.book_coins)


func _on_progress_changed() -> void:
	_game.power_ups.refresh_counts()


# --- Flow --------------------------------------------------------------------

## Play (section 10): one press starts one fresh game. The game is built at
## once (score 0, the HUD with it), the menu fades out over it, and the first
## waiting piece appears when the fade ends. A second press during the fade
## does nothing (the menu is locked).
func _on_play_pressed() -> void:
	if _transitioning or not _game.on_menu():
		return
	_transitioning = true
	Daily.end()
	_ui.set_level_mode(false)
	_game.prepare_game()
	_ui.hide_menu_for_play()


func _on_menu_hidden() -> void:
	_game.begin_play()
	_transitioning = false


## Home from Pause or Game Over (section 10): no confirm. The game is ended
## and cleared first (an abandoned game is logged as `quit` and its score
## counts toward the best), then the menu cross-fades in with the saved best
## and its entry plays. Play again never comes through here.
func _on_home_pressed() -> void:
	if _transitioning or _game.on_menu():
		return
	_transitioning = true
	_game.abandon_game()
	_ui.show_menu(_game.best_score(), true)
	refresh_daily_dot()


func _on_menu_entered() -> void:
	_transitioning = false


# --- Levels (m3-design.md 2, 7.3, 7.5 to 7.8; SOU-160, SOU-165) ----------------

## The level screens' wiring (stage A): Start on the start card starts the
## level; Levels in Pause leaves it for the map; a developer level button in
## Settings refreshes the menu's star total. The win and fail overlays (M3-09)
## call the flow functions below: `next_level()`, `retry_level()`,
## `leave_level()`, `home_from_level()` and `shop_from_fail()`.
func _wire_levels() -> void:
	_ui.level_start_pressed.connect(func(level_id: String) -> void: start_level(level_id))
	_ui.levels_pressed.connect(func() -> void: leave_level())
	_ui.settings_screen.levels_changed.connect(_refresh_star_total)
	_ui.settings_screen.levels_changed.connect(refresh_daily_dot)
	_ui.settings_screen.progress_changed.connect(refresh_daily_dot)
	_ui.level_map_screen.daily_play_pressed.connect(func(_level_id: String) -> void: start_daily())
	_ui.event_map_chosen.connect(open_event_card)
	_wire_level_overlays()


# --- Event Maps (m5-design.md 6; SOU-189) --------------------------------------------

## A map node on the Events tab: the map's start card over the Levels screen (6.3).
## Its Start comes back through `level_start_pressed` and `start_level`.
func open_event_card(map_id: String) -> void:
	var bank: Economy = _ui.economy()
	if bank == null:
		return
	_ui.level_start_screen.setup(bank.store, _ui.level_book(), bank.balance)
	_ui.level_start_screen.show_map(map_id)


## True while the game is an Event Map attempt (also on its overlays).
func in_event_map() -> bool:
	return _game.in_level_mode() and _game.level_runner.is_event


# --- Level HUD and overlays (m3-design.md 7.4 to 7.7; SOU-166) ---------------------

## The level HUD follows the game's level signals (the goal pill, the drops
## chip); `UiRoot.set_level_mode` switches it with Pause. The win overlay opens
## on `level_won` (fired when the 1.0 s celebration ends), the fail overlay on
## `level_failed` (after the sink or the fade); their buttons call the flow
## functions above. Back on either overlay is `_on_back`'s finished-attempt step.
func _wire_level_overlays() -> void:
	_ui.hud.bind_game(_game)
	_game.level_won.connect(_on_level_won)
	_game.level_failed.connect(_on_level_failed)
	_ui.level_next_pressed.connect(func() -> void: next_level())
	_ui.level_retry_pressed.connect(func() -> void: retry_level())
	_ui.level_home_pressed.connect(func() -> void: home_from_level())
	_ui.level_shop_pressed.connect(func() -> void: shop_from_fail())
	_ui.level_win_screen.star_filled.connect(_on_star_filled)
	_ui.level_win_screen.coin_countup_finished.connect(_on_win_countup_finished)


## The win overlay (7.5): the stars (earlier ones filled at once, new ones one
## by one), the coins of the clear and the new stars counting up to the saved
## balance, the tier row when this clear completed a tier, the book row.
func _on_level_won(_level_id: String, _stars: int, _new_stars: int, _coins: int) -> void:
	var result: Dictionary = _game.level_result()
	if bool(result.get("event", false)):
		# The Event win (m5 6.3): no stars, the first-clear coins (0 on a replay).
		_tier_cue_pending = false
		_ui.level_win_screen.show_event_win(str(result.get("level_id", "")), int(result.get("coins_event", 0)), _ui.economy().coins())
		_ui.level_win_screen.show_book_unlocks(_sizes(result.get("book_unlocks", [])), int(result.get("book_coins", 0)))
		return
	if _game.level_runner != null and _game.level_runner.is_daily():
		# The daily win (12.1): the daily reward row instead of stars and level coins.
		_tier_cue_pending = false
		_ui.level_win_screen.show_daily_win(str(result.get("level_id", "")), int(result.get("coins", 0)), _ui.economy().coins())
		_ui.level_win_screen.show_book_unlocks(_sizes(result.get("book_unlocks", [])), int(result.get("book_coins", 0)))
		return
	var tier_done: bool = bool(result.get("tier_completed", false))
	var tier_coins: int = int(result.get("coins_tier", 0)) if tier_done else 0
	_tier_cue_pending = tier_coins > 0
	_ui.level_win_screen.show_win(str(result.get("level_id", "")), int(result.get("stars", 0)),
			int(result.get("new_stars", 0)), int(result.get("coins", 0)), tier_coins,
			int(result.get("stars_saved", -1)), _ui.economy().coins())
	_ui.level_win_screen.show_book_unlocks(_sizes(result.get("book_unlocks", [])), int(result.get("book_coins", 0)))


## The fail overlay (7.6): the cause and the goal progress; no coin row.
func _on_level_failed(_level_id: String, reason: String) -> void:
	var result: Dictionary = _game.level_result()
	_ui.level_fail_screen.show_fail(reason, str(result.get("goal_type", "")),
			int(result.get("goal_value", 0)), int(result.get("goal_target", 0)))
	_ui.level_fail_screen.show_book_unlocks(_sizes(result.get("book_unlocks", [])), int(result.get("book_coins", 0)))


## The overlay plays the star's `coin` cue itself; the 20 ms haptic is added
## here (8.1, 8.3), under the Haptics switch like every game haptic.
func _on_star_filled(_slot: int, _pitch: float) -> void:
	var ms: int = _game.balance.get_int("haptic_star_ms")
	if _game.settings.haptics and ms > 0:
		Input.vibrate_handheld(ms)


## The tier row's cue (8.1: `level_clear` at 1.15, then `book_unlock`) once the
## stars and coins have finished, and only while the won attempt still waits:
## an overlay closed early (Try again, Levels, Home, Back) plays nothing.
func _on_win_countup_finished() -> void:
	if not _tier_cue_pending:
		return
	_tier_cue_pending = false
	if _game.level_over() and _ui.level_win_screen.is_open():
		_game.play_tier_clear_cue()


static func _sizes(list: Variant) -> Array[int]:
	var sizes: Array[int] = []
	if list is Array:
		for size: Variant in list:
			sizes.append(int(size))
	return sizes


## Starts an attempt of level `level_id` from the menu (the level start card's
## Start, M3-08): the same 0.2 s cross-fade as Play, the first waiting piece
## at its end. Only an open level starts (2.1). An Event Map id ("E-01", from
## its start card) starts the map the same way while the Events tab is open
## (m5 6). False when nothing started (a transition runs, a game exists, the
## level is locked, unknown or rejected).
func start_level(level_id: String) -> bool:
	if _transitioning or not _game.on_menu():
		return false
	# A level from its start card is never the daily, even the day's level.
	Daily.end()
	return _start_level_attempt(level_id)


## The daily challenge (m3-design.md 12.1) from the Today card's Play: today's
## level with the date seed, in a daily session (`Daily`) that Try again and
## Restart keep and leaving the level ends. False when nothing started (a
## transition runs, a game exists, or the daily is not open).
func start_daily() -> bool:
	if _transitioning or not _game.on_menu():
		return false
	var bank: Economy = _game.economy()
	if bank == null:
		return false
	var date: String = Daily.today()
	var level_id: String = Daily.level_for(_game.levels(), bank.store, date)
	if level_id.is_empty():
		return false
	Daily.begin(level_id, date)
	if not _start_level_attempt(level_id):
		Daily.end()
		return false
	return true


func _start_level_attempt(level_id: String) -> bool:
	var bank: Economy = _game.economy()
	if bank == null or not LevelRunner.is_level_open(_game.levels(), bank.store, level_id):
		return false
	# Pause shows the level buttons (7.8) from the first frame of the attempt.
	_ui.set_level_mode(true)
	if not _game.prepare_level(level_id):
		_ui.set_level_mode(false)
		return false
	_transitioning = true
	_ui.hide_menu_for_play()
	return true


## Try again (the fail overlay, or the win overlay for stars): a new attempt
## of the same level at once, with the same seed (2.5). Restart in Pause does
## the same through `GameEvents.request_restart`. False when nothing started.
func retry_level() -> bool:
	if _transitioning or not _game.in_level_mode():
		return false
	_game.retry_level()
	return true


## Levels (Pause in a level, or an overlay; Back on an overlay, 7.7): the
## attempt is abandoned (a running one logs `quit`, writes nothing and pays
## nothing), the endless values come back, and the menu cross-fades in with
## the level map open over it, scrolled to the first uncleared level. After an
## Event Map it opens on the Events tab (m5 6.3), whose header and checks are
## read again from the save. False when not in a level or a transition runs.
func leave_level() -> bool:
	var from_event: bool = in_event_map()
	if not _leave_level_to_menu():
		return false
	if from_event:
		_ui.set_levels_return_tab(LevelMapScreen.Tab.EVENTS)
	_ui.open_levels()
	return true


## Next level on the win overlay (7.5): leaves the level like Levels and opens
## the next level's start card over the map. False (nothing happens) unless
## the attempt was won, its celebration is over and a next level exists (none
## after the last, `6-5`).
func next_level() -> bool:
	var result: Dictionary = _game.level_result() if _game.level_over() else {}
	var next_id: String = str(result.get("next_level_id", ""))
	if not bool(result.get("won", false)) or next_id.is_empty() or Daily.is_active():
		return false
	if not leave_level():
		return false
	_ui.open_level_card(next_id)
	return true


## Home on the win or fail overlay (Board 2026-12-06): the attempt is left as
## by Levels, and the menu shows without the map.
func home_from_level() -> bool:
	return _leave_level_to_menu()


## Shop on the fail overlay (7.6): the Shop opens over the finished attempt;
## its Back (or Android Back) closes it and the overlay under it shows again.
## False unless a failed attempt waits.
func shop_from_fail() -> bool:
	if _transitioning or not _game.level_over() or _ui.shop_open():
		return false
	if bool(_game.level_result().get("won", true)):
		return false
	_ui.shop_screen.setup(_ui.economy())
	_ui.shop_screen.open()
	return true


func _leave_level_to_menu() -> bool:
	if _transitioning or not _game.in_level_mode() or _game.on_menu():
		return false
	# The daily session ends after the abandon, so a running attempt's quit
	# line is still logged as `daily`.
	_on_home_pressed()
	Daily.end()
	return true


## The gold dot on the menu Levels button (7.1, 12.1): lit while the daily is
## open and today's is not cleared.
func refresh_daily_dot() -> void:
	var bank: Economy = _game.economy()
	if bank == null:
		return
	_ui.menu_screen.set_daily_dot(Daily.dot_visible(_game.levels(), bank.store, Daily.today()))


## The menu's Levels button follows the saved stars after a developer button.
func _refresh_star_total() -> void:
	var bank: Economy = _game.economy()
	if bank != null:
		_ui.menu_screen.set_star_total(bank.store.total_stars(), 3 * _game.levels().level_count())


## True while a transition runs (for tests).
func transitioning() -> bool:
	return _transitioning


# --- Back --------------------------------------------------------------------

## The Android Back button arrives as a go-back request from the OS.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back()


## The desktop Esc key is the same action. Taken here, before the GUI and
## `_unhandled_input`, so no screen and not the placeholder HUD's pause toggle
## see it. Not on Android: there the Back button is the go-back request
## above, and a key for it on top would make one press two steps.
func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or OS.has_feature("android"):
		return
	if key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_on_back()


## One press is one step (section 10, "Android Back button"):
## menu: exit the app · Settings from the menu: back to the menu · game:
## Pause · Game Over sink: nothing · Pause: Resume · Settings from Pause:
## back to Pause · Game Over: Home · a transition or the menu entry: nothing.
## Levels (m3-design.md 7.7): a finished attempt's overlay goes to the map;
## the win celebration and the fail sink ignore Back; the Shop (also from the
## fail overlay), the map and the start card are `UiRoot`'s own step.
## A second Back in the same frame is the same press and is ignored.
func _on_back() -> void:
	var frame: int = Engine.get_process_frames()
	if frame == _last_back_frame:
		return
	_last_back_frame = frame
	if _transitioning or _ui.shop_open():
		return
	if _ui.menu_open():
		if _ui.settings_screen.is_open():
			_ui.close_settings()
		elif _ui.menu_accepts_input():
			_exit_app()
		return
	if _ui.settings_screen.is_open():
		_ui.close_settings()
	elif _ui.pause_screen.is_open():
		GameEvents.request_resume()
	elif _ui.game_over_screen.is_open():
		_on_home_pressed()
	elif _game.level_over():
		# A finished level attempt (its overlay, M3-09): Back leaves (7.7).
		leave_level()
	elif _game.state == _game.State.PLAYING or _game.state == _game.State.CELEBRATING:
		# An armed power-up or an open fan takes this press (m2-design 8.5).
		if _ui.hud.handle_back():
			return
		GameEvents.request_pause()


## Back on the menu: the best score is already saved, nothing is running.
func _exit_app() -> void:
	exit_requests += 1
	if quits_app:
		get_tree().quit()
