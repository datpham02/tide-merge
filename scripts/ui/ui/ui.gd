class_name UiRoot
extends CanvasLayer
## Root of the M1 screens (HUD, Pause, Game Over, Settings). It listens to
## `GameEvents` and opens and closes the screens; it never reaches into the
## game scene except for the two things the core exposes no request for:
## "Reset best score" (`game.score.reset_best()`) and "Export playtest log"
## (`game.export_log()`). Keeps processing while the tree is paused.
##
## Must come BEFORE the `Game` node in `main.tscn`, so it is ready (and
## connected) before the game emits its first `score_changed`, `next_changed`
## and `game_started`.

## The player asked for the main menu's Play / Settings, or Home from Pause or
## Game Over. `UiRoot` only re-emits them; the owner of the game flow reacts.
signal menu_play_pressed
signal menu_settings_pressed
signal home_pressed

@onready var hud: HudScreen = %Hud
@onready var menu_screen: MainMenuScreen = %MainMenu
@onready var pause_screen: PauseScreen = %Pause
@onready var game_over_screen: GameOverScreen = %GameOver
@onready var settings_screen: SettingsScreen = %Settings

var _game: Node
var _settings: SettingsStore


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
	settings_screen.setup(_settings)
	pause_screen.close()
	game_over_screen.close()
	settings_screen.close()
	menu_screen.close()
	menu_screen.play_pressed.connect(func() -> void: menu_play_pressed.emit())
	menu_screen.settings_pressed.connect(func() -> void: menu_settings_pressed.emit())
	pause_screen.home_pressed.connect(func() -> void: home_pressed.emit())
	game_over_screen.home_pressed.connect(func() -> void: home_pressed.emit())
	GameEvents.game_started.connect(_on_game_started)
	GameEvents.pause_state_changed.connect(_on_pause_state_changed)
	GameEvents.game_over.connect(_on_game_over)
	pause_screen.settings_pressed.connect(open_settings)
	settings_screen.back_pressed.connect(close_settings)
	settings_screen.reset_best_requested.connect(_on_reset_best_requested)
	settings_screen.export_log_requested.connect(_on_export_log_requested)
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()


func open_settings() -> void:
	pause_screen.close()
	settings_screen.open()
	_sync_hud()


## Back from Settings returns to Pause.
func close_settings() -> void:
	settings_screen.close()
	pause_screen.open()
	_sync_hud()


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
