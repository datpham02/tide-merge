class_name PauseScreen
extends UiScreen
## Pause (m1-design.md section 10; phase4-screens.md part 5, SOU-248): a modal over the
## frozen pool. `panel_cream` 952 wide and 792 tall (944 with Recalibrate tilt), its
## bottom PAUSE_LIFT (96) above S_bot, with the `banner_wood` "Paused" over its top edge.
## Inside, from the panel's top: Resume (gold `home_play`, 856 x 184), Restart, Settings,
## Recalibrate tilt (the Tilt variant with Motion control only) and, last and lowest, Home
## (endless) or Levels (level mode), each on the cream `button_back`, 856 x 136, 16 apart,
## the last one 48 above the panel's bottom. The HUD under the dim is greyed as today.
## Settings is opened by `UiRoot`, which returns here when Settings closes. Nothing here
## animates but the open pop (`UiScreen.open`), so nothing runs while it is hidden.

signal settings_pressed
## Back to the main menu. The owner decides what that does to the game.
signal home_pressed
## Level mode only (m3-design.md 7.8): abandon the attempt and go to the map. The owner
## logs the attempt as `quit`, pays nothing and opens the map.
signal levels_pressed

const PLAY_ART: Texture2D = preload("res://assets/ui/art/phase4/icon_play.png")
const RESTART_ART: Texture2D = preload("res://assets/ui/art/phase4/icon_restart.png")
const SETTINGS_ART: Texture2D = preload("res://assets/ui/art/home/icon_settings.png")
const RECALIBRATE_ART: Texture2D = preload("res://assets/ui/art/phase4/icon_recalibrate.png")
const HOME_ART: Texture2D = preload("res://assets/ui/art/phase4/icon_home.png")
const LEVELS_ART: Texture2D = preload("res://assets/ui/art/phase4/icon_levels.png")
const PRIMARY_HEIGHT: float = 184.0
const SECONDARY_HEIGHT: float = 136.0

var _content: Control
var _resume_button: HomeArtButton
var _restart_button: HomeArtButton
var _settings_button: HomeArtButton
var _recalibrate_button: HomeArtButton
var _home_button: HomeArtButton
var _levels_button: HomeArtButton

var _level_mode: bool = false


func _ready() -> void:
	_content = $Safe/Layout/Panel/Content
	_resume_button = _add(ResultKit.make_primary("ResumeButton", "Resume", PLAY_ART))
	_restart_button = _add(ResultKit.make_secondary("RestartButton", "Restart", RESTART_ART))
	_settings_button = _add(ResultKit.make_secondary("SettingsButton", "Settings", SETTINGS_ART))
	_recalibrate_button = _add(ResultKit.make_secondary("RecalibrateButton", "Recalibrate tilt", RECALIBRATE_ART))
	_home_button = _add(ResultKit.make_secondary("HomeButton", "Home", HOME_ART))
	_levels_button = _add(ResultKit.make_secondary("LevelsButton", "Levels", LEVELS_ART))
	_resume_button.pressed.connect(GameEvents.request_resume)
	_restart_button.pressed.connect(GameEvents.request_restart)
	_recalibrate_button.pressed.connect(GameEvents.request_recalibrate)
	_settings_button.pressed.connect(func() -> void: settings_pressed.emit())
	_home_button.pressed.connect(func() -> void: home_pressed.emit())
	_levels_button.pressed.connect(func() -> void: levels_pressed.emit())
	show_recalibrate(false)
	set_level_mode(false)


func _add(button: HomeArtButton) -> HomeArtButton:
	_content.add_child(button)
	button.owner = self
	button.unique_name_in_owner = true
	return button


func home_button() -> Button:
	return _home_button


func levels_button() -> Button:
	return _levels_button


func banner() -> TitleBanner:
	return %Banner as TitleBanner


func panel() -> Control:
	return %Panel


## The panel's height now: 792, or 944 with Recalibrate tilt.
func panel_height() -> float:
	return (%Panel as Control).offset_bottom - (%Panel as Control).offset_top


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
	_layout()


func recalibrate_visible() -> bool:
	return _recalibrate_button.visible


## The rows of part 5 (y from p): Resume 104, Restart 304, Settings 456, Recalibrate tilt
## 608 when shown, Home or Levels at 608 (760 with Recalibrate); the panel 792 (944) tall,
## its bottom PAUSE_LIFT above S_bot.
func _layout() -> void:
	var tilt: bool = _recalibrate_button.visible
	ResultKit.place(_resume_button, ResultKit.row(UiTokens.PAUSE_RESUME_Y, PRIMARY_HEIGHT))
	ResultKit.place(_restart_button, ResultKit.row(UiTokens.PAUSE_RESTART_Y, SECONDARY_HEIGHT))
	ResultKit.place(_settings_button, ResultKit.row(UiTokens.PAUSE_SETTINGS_Y, SECONDARY_HEIGHT))
	ResultKit.place(_recalibrate_button, ResultKit.row(UiTokens.PAUSE_RECALIBRATE_Y, SECONDARY_HEIGHT))
	var last: Rect2 = ResultKit.row(UiTokens.PAUSE_LAST_Y_TILT if tilt else UiTokens.PAUSE_LAST_Y, SECONDARY_HEIGHT)
	ResultKit.place(_home_button, last)
	ResultKit.place(_levels_button, last)
	var panel_node: Control = %Panel as Control
	panel_node.offset_bottom = -UiTokens.PAUSE_LIFT
	panel_node.offset_top = -UiTokens.PAUSE_LIFT - (UiTokens.PAUSE_PANEL_HEIGHT_TILT if tilt else UiTokens.PAUSE_PANEL_HEIGHT)


## The buttons in on-screen order, for tests and layout checks. Home is never one of
## them (it stays the last button of the panel, outside this list).
func buttons() -> Array[Button]:
	var list: Array[Button] = [_resume_button, _restart_button, _settings_button]
	if _recalibrate_button.visible:
		list.append(_recalibrate_button)
	if _level_mode:
		list.append(_levels_button)
	return list
