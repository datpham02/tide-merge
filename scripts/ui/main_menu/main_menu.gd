class_name MainMenuScreen
extends UiScreen
## The main menu (Board decision 2026-12-04, SOU-122): the Splash Merge logo, the
## best score, a big Play button in the lower half and a Settings button. It holds
## no game logic: it emits `play_pressed` and `settings_pressed`, and the owner
## pushes the best score in with `set_best_score`. Opened and closed like every
## screen (`open()` / `close()`); it paints its own ocean, so it covers the game.

signal play_pressed
signal settings_pressed
## The last entry element (Settings) is in place; the menu may take input.
signal entry_finished

@onready var _best_label: Label = %BestLabel
@onready var _logo_holder: Control = $Safe/Layout/LogoHolder
@onready var _best_center: Control = $Safe/Layout/BestCenter
@onready var _play_button: Button = %PlayButton
@onready var _settings_button: Button = %SettingsButton
@onready var _fill: Control = %Fill
@onready var _life: MenuOceanLife = %Life
@onready var _ribbon: Control = %Ribbon
@onready var _chest_band: Control = %ChestBand
@onready var _layout: Control = $Safe/Layout

## The "Ocean Animals" ribbon is wider than the modal title banner.
const RIBBON_SIZE: Vector2 = Vector2(900.0, 170.0)
## The decorative creatures are drawn this many times larger than in SOU-122.
const CREATURE_SCALE: float = 1.5

## The entry groups, in order: title (logo and ribbon), best score, Play, Settings.
var _groups: Array[Array] = []
## Layout position and the rise currently added to it, per group (see `_apply_rise`).
var _rise: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _base: Dictionary = {}
var _applied: Dictionary = {}
var _entry_tween: Tween = null
var _breath_tween: Tween = null
var _entering: bool = false


func _ready() -> void:
	# UiScreen.set_insets() rebuilds the bottom margin from edge_bottom, so the menu's
	# gap must live there (the scene sets 56 too; this keeps it tied to the token).
	edge_bottom = UiTokens.MENU_BOTTOM_GAP
	_ribbon.custom_minimum_size = RIBBON_SIZE
	_groups = [[_logo_holder, _ribbon], [_best_center], [_play_button], [_settings_button]]
	_play_button.pressed.connect(func() -> void: play_pressed.emit())
	_settings_button.pressed.connect(func() -> void: settings_pressed.emit())
	# Play breathes while idle and holds still while it is pressed.
	_play_button.button_down.connect(_stop_breathing)
	_play_button.button_up.connect(_resume_breathing, CONNECT_DEFERRED)
	set_best_score(0)
	set_process(false)
	visibility_changed.connect(func() -> void: set_process(is_visible_in_tree()))


## The creatures follow the free space between the logo and the Best badge. The
## container lays out over a few frames, so the area is read again each frame
## while the menu is on screen (a rectangle copy, nothing more).
func _process(_delta: float) -> void:
	_update_chest_band()
	_place_life()
	_apply_rise()


## Shows the menu with no pop (the entry animates the content instead).
func open() -> void:
	visible = true


func close() -> void:
	_kill_entry()
	_stop_breathing()
	_play_button.scale = Vector2.ONE
	visible = false


## Hides the four entry elements and parks them 24 px low; the ocean stays.
func prepare_entry() -> void:
	_kill_entry()
	_stop_breathing()
	_entering = true
	for index: int in range(_groups.size()):
		_set_group(index, 0.0)
	_apply_rise()


## The entry (section 11): title, best score, Play and Settings each rise 24 px
## into place while fading in over 0.25 s, 0.06 s apart, in that order. Emits
## `entry_finished` when Settings is in place, then Play starts to breathe.
func play_entry() -> void:
	prepare_entry()
	var tween: Tween = create_tween()
	_entry_tween = tween
	tween.tween_method(_set_entry_time, 0.0, UiMotion.MENU_ENTRY_TOTAL_S, UiMotion.MENU_ENTRY_TOTAL_S)
	tween.tween_callback(_finish_entry)


## True while the entry animation runs (not while it only waits for the cross-fade).
func is_entering() -> bool:
	return _entry_tween != null and _entry_tween.is_valid()


## True while Play's breathing tween runs.
func is_breathing() -> bool:
	return _breath_tween != null and _breath_tween.is_valid()


func _set_entry_time(time: float) -> void:
	for index: int in range(_groups.size()):
		var progress: float = clampf((time - UiMotion.MENU_STAGGER_S * float(index)) / UiMotion.MENU_ELEMENT_S, 0.0, 1.0)
		_set_group(index, 1.0 - pow(1.0 - progress, 3.0))
	_apply_rise()


## `eased` 0 = hidden and low, 1 = in place and opaque.
func _set_group(index: int, eased: float) -> void:
	_rise[index] = UiMotion.MENU_RISE_PX * (1.0 - eased)
	for node: Variant in _groups[index]:
		(node as Control).modulate.a = eased


func _finish_entry() -> void:
	_entry_tween = null
	_entering = false
	for index: int in range(_groups.size()):
		_set_group(index, 1.0)
	_apply_rise()
	_resume_breathing()
	entry_finished.emit()


func _kill_entry() -> void:
	if _entry_tween != null and _entry_tween.is_valid():
		_entry_tween.kill()
	_entry_tween = null
	_entering = false


## The containers set the groups' positions whenever they sort, so the rise is
## added on top each frame: if a group is where this function left it, its layout
## position is unchanged; otherwise the container moved it and that is the new base.
func _apply_rise() -> void:
	for index: int in range(_groups.size()):
		for member: Variant in _groups[index]:
			var control: Control = member as Control
			var applied: float = float(_applied.get(control, NAN))
			if not is_equal_approx(control.position.y, applied):
				_base[control] = control.position.y
			var target: float = float(_base[control]) + _rise[index]
			control.position.y = target
			_applied[control] = target


func _stop_breathing() -> void:
	if _breath_tween != null and _breath_tween.is_valid():
		_breath_tween.kill()
	_breath_tween = null


func _resume_breathing() -> void:
	if _entering or not is_visible_in_tree() or _play_button.button_pressed or _play_button.is_pressed():
		return
	_stop_breathing()
	var half: float = UiMotion.MENU_BREATH_S * 0.5
	var tween: Tween = create_tween().set_loops()
	_breath_tween = tween
	tween.tween_property(_play_button, "scale", Vector2.ONE * UiMotion.MENU_BREATH_PEAK, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_play_button, "scale", Vector2.ONE, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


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
	# The ocean life draws its creatures at a size from the free height; the layer is
	# scaled up around the centre creature so they read CREATURE_SCALE times larger
	# (SOU-125), and the area is narrowed by the same factor so the left and right
	# creatures land where they did. Purely visual: the layer takes no input.
	var area: Rect2 = Rect2(_fill.global_position - global_position, _fill.size)
	var centre: Vector2 = Vector2(area.get_center().x, area.position.y + area.size.y * MenuOceanLife.SLOTS[1].y)
	_life.pivot_offset = centre
	_life.scale = Vector2.ONE * CREATURE_SCALE
	var narrow: float = area.size.x / CREATURE_SCALE
	_life.set_area(Rect2(Vector2(centre.x - narrow * 0.5, area.position.y), Vector2(narrow, area.size.y)))
