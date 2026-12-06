class_name PauseScreen
extends UiScreen
## Pause overlay (m1-design.md section 10): Resume, Restart, Settings and, in
## the Tilt variant with Motion control only, Recalibrate tilt. The buttons sit
## in the lower half of the screen. Settings is opened by `UiRoot`, which
## returns here when Settings closes.

signal settings_pressed
## Back to the main menu. The owner decides what that does to the game.
signal home_pressed
## Level mode only (m3-design.md 7.8): abandon the attempt and go to the map. The owner
## logs the attempt as `quit`, pays nothing and opens the map.
signal levels_pressed

@onready var _levels_button: Button = %LevelsButton
@onready var _resume_button: Button = %ResumeButton
@onready var _restart_button: Button = %RestartButton
@onready var _settings_button: Button = %SettingsButton
@onready var _recalibrate_button: Button = %RecalibrateButton
@onready var _home_button: Button = %HomeButton

var _level_mode: bool = false


func _ready() -> void:
	_resume_button.pressed.connect(GameEvents.request_resume)
	_restart_button.pressed.connect(GameEvents.request_restart)
	_recalibrate_button.pressed.connect(GameEvents.request_recalibrate)
	_settings_button.pressed.connect(func() -> void: settings_pressed.emit())
	_home_button.pressed.connect(func() -> void: home_pressed.emit())
	_levels_button.pressed.connect(func() -> void: levels_pressed.emit())
	show_recalibrate(false)
	set_level_mode(false)


func home_button() -> Button:
	return _home_button


func levels_button() -> Button:
	return _levels_button


## Level mode (7.8): Resume, Restart, Settings, Recalibrate tilt (when shown) and Levels
## last, with no Home (the map's Back reaches the menu). Endless mode keeps Home.
func set_level_mode(on: bool) -> void:
	_level_mode = on
	_home_button.visible = not on
	_levels_button.visible = on


func level_mode() -> bool:
	return _level_mode


func show_recalibrate(shown: bool) -> void:
	_recalibrate_button.visible = shown


func recalibrate_visible() -> bool:
	return _recalibrate_button.visible


## The buttons in on-screen order, for tests and layout checks.
func buttons() -> Array[Button]:
	var list: Array[Button] = [_resume_button, _restart_button, _settings_button]
	if _recalibrate_button.visible:
		list.append(_recalibrate_button)
	if _level_mode:
		list.append(_levels_button)
	return list
