class_name UiRoot
extends CanvasLayer
## Root of the M1 screens (Main menu, HUD, Pause, Game Over, Settings). It
## listens to `GameEvents` and opens and closes the screens; it never reaches
## into the game scene except for the two things the core exposes no request
## for: "Reset best score" (`game.score.reset_best()`) and "Export playtest
## log" (`game.export_log()`). Keeps processing while the tree is paused.
##
## The menu flow (m1-design.md section 10, revision 4) is owned by `main.gd`:
## it calls `show_menu()` and `hide_menu_for_play()` and reacts to the three
## re-emitted signals below. This node only connects the screens.
##
## Must come BEFORE the `Game` node in `main.tscn`, so it is ready (and
## connected) before the game emits its first `score_changed`, `next_changed`
## and `game_started`.

## The player asked for the main menu's Play / Settings, or Home from Pause or
## Game Over. `UiRoot` only re-emits them; the owner of the game flow reacts.
## Play and Settings are not re-emitted while the menu ignores input
## (`menu_accepts_input()`), so a press during the transition or the entry is
## lost, not queued (section 10, "When the menu accepts input").
signal menu_play_pressed
signal menu_settings_pressed
signal home_pressed
## `show_menu()` finished: the cross-fade and the entry are over and the menu
## accepts input.
signal menu_entered
## `hide_menu_for_play()` finished: the menu is gone and the game may show
## its first waiting piece.
signal menu_hidden

## Menu to game and Home to menu: a 0.2 s cross-fade (section 11). The menu
## paints its own ocean, so fading it out over the game and the HUD is the
## cross-fade; the reverse for Home.
const MENU_FADE_S: float = 0.2
## Length of the menu's entry (section 11: four elements of 0.25 s, 0.06 s
## apart). The menu's buttons and Back ignore input until it has finished.
const MENU_ENTRY_S: float = UiMotion.MENU_ENTRY_TOTAL_S

@onready var hud: HudScreen = %Hud
@onready var menu_screen: MainMenuScreen = %MainMenu
@onready var pause_screen: PauseScreen = %Pause
@onready var game_over_screen: GameOverScreen = %GameOver
@onready var settings_screen: SettingsScreen = %Settings

var _game: Node
var _settings: SettingsStore
## Settings was opened from the menu (Back returns there), not from Pause.
var _settings_from_menu: bool = false
## From the start of the cross-fade to the end of the entry (section 10).
var _menu_locked: bool = false
## The running menu transition, if any (a new one replaces it).
var _menu_tween: Tween = null


## Optional: tests bind a store and a game stand-in before adding the node.
func setup(settings: SettingsStore, game: Node) -> void:
	_settings = settings
	_game = game


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _settings == null:
		_settings = SettingsStore.shared()
	if _game == null:
		_game = get_node_or_null("../Game")
	UiMotion.wire_buttons(self)
	_wire_ui_taps()
	settings_screen.setup(_settings)
	pause_screen.close()
	game_over_screen.close()
	settings_screen.close()
	menu_screen.close()
	menu_screen.play_pressed.connect(_on_menu_play_pressed)
	menu_screen.settings_pressed.connect(_on_menu_settings_pressed)
	menu_screen.entry_finished.connect(_finish_menu_entry)
	pause_screen.home_pressed.connect(func() -> void: home_pressed.emit())
	game_over_screen.home_pressed.connect(func() -> void: home_pressed.emit())
	GameEvents.score_changed.connect(_on_score_changed)
	GameEvents.game_started.connect(_on_game_started)
	GameEvents.pause_state_changed.connect(_on_pause_state_changed)
	GameEvents.game_over.connect(_on_game_over)
	pause_screen.settings_pressed.connect(open_settings)
	settings_screen.back_pressed.connect(close_settings)
	settings_screen.reset_best_requested.connect(_on_reset_best_requested)
	settings_screen.export_log_requested.connect(_on_export_log_requested)
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()


# --- Main menu ---------------------------------------------------------------

## Opens the main menu over everything with `best` in its badge. With `fade`
## (Home) the menu cross-fades in over the game for MENU_FADE_S first; on
## launch it is simply there. Then the entry plays and the menu ignores input
## until it has finished; `menu_entered` is emitted then. Every overlay closes
## at once and the HUD is hidden under the menu. Driven by a tween with
## callbacks, not a coroutine, so nothing is left pending at exit.
func show_menu(best: int, fade: bool) -> void:
	_menu_locked = true
	_settings_from_menu = false
	_close_overlays()
	hud.release_tilt()
	menu_screen.set_best_score(best)
	_kill_menu_tween()
	# The four entry elements are invisible until their turn; the ocean is there.
	menu_screen.prepare_entry()
	if fade:
		var tween: Tween = create_tween()
		_menu_tween = tween
		menu_screen.modulate.a = 0.0
		menu_screen.visible = true
		tween.tween_property(menu_screen, "modulate:a", 1.0, MENU_FADE_S)
		# The entry starts when the cross-fade ends.
		tween.tween_callback(_start_menu_entry)
	else:
		_start_menu_entry()


func _start_menu_entry() -> void:
	hud.visible = false
	menu_screen.open()
	menu_screen.play_entry()


func _finish_menu_entry() -> void:
	_menu_locked = false
	menu_entered.emit()


## Play: the menu fades out over the game and the HUD for MENU_FADE_S; the
## HUD is shown under it from the first frame. `menu_hidden` is emitted when
## the menu is gone and the game may show its first waiting piece.
func hide_menu_for_play() -> void:
	_menu_locked = true
	settings_screen.close()
	_sync_hud()
	hud.visible = true
	_kill_menu_tween()
	var tween: Tween = create_tween()
	_menu_tween = tween
	tween.tween_property(menu_screen, "modulate:a", 0.0, MENU_FADE_S)
	tween.tween_callback(_finish_menu_hide)


func _finish_menu_hide() -> void:
	menu_screen.close()
	menu_screen.modulate.a = 1.0
	menu_hidden.emit()


func _kill_menu_tween() -> void:
	if _menu_tween != null and _menu_tween.is_valid():
		_menu_tween.kill()
	_menu_tween = null


## True while the main menu is showing (also under Settings or mid-fade).
func menu_open() -> bool:
	return menu_screen.is_open()


## True when the menu is up and its buttons and Back respond (section 10):
## not during the cross-fade or the entry, and not under Settings.
func menu_accepts_input() -> bool:
	return menu_screen.is_open() and not _menu_locked and not settings_screen.is_open()


## `ui_tap` on every button press of the screens (Board decision 2026-12-05).
## In the HUD only Pause: the tilt buttons are play controls, not UI, and a
## tap that drops a piece is no button at all. Gated by Sound in `Audio`.
func _wire_ui_taps() -> void:
	var audio: AudioDirector = get_node_or_null("/root/Audio") as AudioDirector
	if audio == null:
		return
	for node: Node in find_children("*", "BaseButton", true, false):
		if hud.is_ancestor_of(node) and node != hud.pause_button():
			continue
		(node as BaseButton).pressed.connect(audio.play_ui_tap)


func _on_menu_play_pressed() -> void:
	if menu_accepts_input():
		menu_play_pressed.emit()


func _on_menu_settings_pressed() -> void:
	if menu_accepts_input():
		menu_settings_pressed.emit()


# --- Settings ----------------------------------------------------------------

## Settings from Pause: Back returns to Pause.
func open_settings() -> void:
	_settings_from_menu = false
	pause_screen.close()
	settings_screen.open()
	_sync_hud()


## Settings from the menu: it opens over the menu, which is only covered, so
## Back returns to the menu with no entry and no lock.
func open_settings_from_menu() -> void:
	_settings_from_menu = true
	settings_screen.open()
	_sync_hud()


## Back from Settings returns to the screen that opened it.
func close_settings() -> void:
	settings_screen.close()
	if not _settings_from_menu:
		pause_screen.open()
	_sync_hud()


## True while Settings is open over the menu rather than over Pause.
func settings_opened_from_menu() -> bool:
	return settings_screen.is_open() and _settings_from_menu


## The Settings panel covers the top of the screen, so the HUD fades out while
## it is open (its banner never sits on the score or the Best pill).
func _sync_hud() -> void:
	hud.modulate.a = 0.0 if settings_screen.is_open() else 1.0


## True when any overlay (Pause, Settings, Game Over) is showing.
func overlay_open() -> bool:
	return pause_screen.is_open() or settings_screen.is_open() or game_over_screen.is_open()


func _close_overlays() -> void:
	pause_screen.close()
	settings_screen.close()
	game_over_screen.close()
	_sync_hud()


# --- Game events -------------------------------------------------------------

## The menu's best score follows the saved best: it shows the new value at
## once when "Reset best score" is confirmed from the menu.
func _on_score_changed(_score: int, best: int) -> void:
	menu_screen.set_best_score(best)


func _on_game_started(variant: String, tilt_control: String) -> void:
	_close_overlays()
	var tilt_on: bool = variant == SettingsStore.VARIANT_TILT or variant == SettingsStore.VARIANT_BOTH
	hud.show_tilt_buttons(tilt_on and tilt_control == SettingsStore.TILT_BUTTONS)
	pause_screen.show_recalibrate(tilt_on and tilt_control == SettingsStore.TILT_MOTION)
	hud.release_tilt()


func _on_pause_state_changed(paused: bool) -> void:
	hud.release_tilt()
	if paused:
		if not game_over_screen.is_open():
			pause_screen.open()
	else:
		pause_screen.close()
		settings_screen.close()
		_sync_hud()


func _on_game_over(score: int, best: int, largest_size: int, is_new_best: bool) -> void:
	hud.release_tilt()
	pause_screen.close()
	settings_screen.close()
	_sync_hud()
	game_over_screen.show_result(score, best, largest_size, is_new_best)


func _on_reset_best_requested() -> void:
	if _game != null and _game.get("score") != null:
		var keeper: Variant = _game.get("score")
		if keeper is ScoreKeeper:
			(keeper as ScoreKeeper).reset_best()


func _on_export_log_requested() -> void:
	if _game != null and _game.has_method("export_log"):
		_game.call("export_log")


## Pushes the phone's safe area (notch, gesture bar) into every screen. Only
## on a phone: on desktop the safe area is the whole display, not the window.
func _apply_safe_area() -> void:
	var top: float = 0.0
	var bottom: float = 0.0
	if OS.has_feature("mobile"):
		var window_size: Vector2 = Vector2(DisplayServer.window_get_size())
		var screen_size: Vector2 = Vector2(DisplayServer.screen_get_size())
		var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
		var viewport_size: Vector2 = get_viewport().get_visible_rect().size
		if window_size.x > 0.0 and screen_size.y > 0.0:
			var factor: float = viewport_size.x / window_size.x
			top = maxf(safe.position.y, 0.0) * factor
			bottom = maxf(screen_size.y - safe.end.y, 0.0) * factor
	for screen: UiScreen in [hud, menu_screen, pause_screen, game_over_screen, settings_screen]:
		screen.set_insets(top, bottom)
