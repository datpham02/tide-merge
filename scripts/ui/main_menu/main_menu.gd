class_name MainMenuScreen
extends UiScreen
## The main menu (Board decision 2026-12-04, SOU-122): the Splash Merge logo, the
## best score, a big Play button in the lower half and a Settings button. It holds
## no game logic: it emits `play_pressed` and `settings_pressed`, and the owner
## pushes the best score in with `set_best_score`. Opened and closed like every
## screen (`open()` / `close()`); it paints its own ocean, so it covers the game.

signal play_pressed
signal settings_pressed

@onready var _best_label: Label = %BestLabel
@onready var _play_button: Button = %PlayButton
@onready var _settings_button: Button = %SettingsButton
@onready var _fill: Control = %Fill
@onready var _life: MenuOceanLife = %Life
@onready var _ribbon: Control = %Ribbon
@onready var _chest_band: Control = %ChestBand
@onready var _layout: Control = $Safe/Layout

## The "Ocean Animals" ribbon is wider than the modal title banner.
const RIBBON_SIZE: Vector2 = Vector2(900.0, 170.0)


func _ready() -> void:
	# UiScreen.set_insets() rebuilds the bottom margin from edge_bottom, so the menu's
	# gap must live there (the scene sets 56 too; this keeps it tied to the token).
	edge_bottom = UiTokens.MENU_BOTTOM_GAP
	_ribbon.custom_minimum_size = RIBBON_SIZE
	_play_button.pressed.connect(func() -> void: play_pressed.emit())
	_settings_button.pressed.connect(func() -> void: settings_pressed.emit())
	set_best_score(0)
	set_process(false)
	visibility_changed.connect(func() -> void: set_process(is_visible_in_tree()))


## The creatures follow the free space between the logo and the Best badge. The
## container lays out over a few frames, so the area is read again each frame
## while the menu is on screen (a rectangle copy, nothing more).
func _process(_delta: float) -> void:
	_update_chest_band()
	_place_life()


## Shows the best score in the Best badge (the same look as the HUD's).
func set_best_score(best: int) -> void:
	_best_label.text = UiFormat.score(best)


func best_text() -> String:
	return _best_label.text


func play_button() -> Button:
	return _play_button


func settings_button() -> Button:
	return _settings_button


## The buttons in on-screen order (Play first), for tests and layout checks.
func buttons() -> Array[Button]:
	return [_play_button, _settings_button]


## Section 10: Play's centre sits at 70% of the height and Settings' centre 12% of
## the height lower (both are anchored in the scene; the tokens say the same). The
## spacer at the end of the layout pushes the Best score up so that an empty band
## (the M2 daily chest slot, nothing drawn) stays free above Play.
func _update_chest_band() -> void:
	var play_top: float = _play_button.global_position.y - global_position.y
	var layout_bottom: float = size.y - float(_safe.get_theme_constant("margin_bottom"))
	var band_top: float = play_top - UiTokens.MENU_CHEST_GAP - UiTokens.MENU_CHEST_BAND
	var wanted: float = maxf(0.0, layout_bottom - band_top)
	# On a short screen the band gives way (it is empty), so the logo, ribbon and
	# Best badge are never pushed over Play: the top block keeps at least what it needs.
	var top_need: float = _layout.get_combined_minimum_size().y - _chest_band.custom_minimum_size.y
	var avail: float = size.y - float(_safe.get_theme_constant("margin_top")) \
			- float(_safe.get_theme_constant("margin_bottom")) - top_need
	_chest_band.custom_minimum_size.y = minf(wanted, maxf(0.0, avail))


func _place_life() -> void:
	if _life == null or _fill == null:
		return
	_life.set_area(Rect2(_fill.global_position - global_position, _fill.size))
