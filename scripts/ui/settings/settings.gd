class_name SettingsScreen
extends UiScreen
## Settings (m1-design.md section 10): Sound, Music, Haptics, Tilt control
## (Motion / Buttons), Reset best score with a confirm step, and the M1
## developer section (Twist variant, Export playtest log, Show physics debug).
## Reads and writes a `SettingsStore` (the shared one in the game) and saves
## after every change. Reset best score and Export log are requests: the core
## has no `GameEvents` request for them, so `UiRoot` forwards them.
## Back returns to Pause.

signal back_pressed
signal reset_best_requested
signal export_log_requested

@onready var _sound: SettingToggle = %SoundToggle
@onready var _music: SettingToggle = %MusicToggle
@onready var _haptics: SettingToggle = %HapticsToggle
@onready var _tilt_motion: Button = %TiltMotionButton
@onready var _tilt_buttons: Button = %TiltButtonsButton
@onready var _reset_button: Button = %ResetBestButton
@onready var _confirm_box: Control = %ConfirmBox
@onready var _confirm_cancel: Button = %ConfirmCancelButton
@onready var _confirm_reset: Button = %ConfirmResetButton
@onready var _variant_none: Button = %VariantNoneButton
@onready var _variant_tilt: Button = %VariantTiltButton
@onready var _variant_tide: Button = %VariantTideButton
@onready var _variant_both: Button = %VariantBothButton
@onready var _export_button: Button = %ExportLogButton
@onready var _debug_toggle: SettingToggle = %DebugPhysicsToggle
@onready var _status_label: Label = %StatusLabel
@onready var _back_button: Button = %BackButton
@onready var _scroll: ScrollContainer = %Scroll

var _store: SettingsStore
var _loading: bool = false
var _variant_buttons: Dictionary = {}


func _ready() -> void:
	_variant_buttons = {
		SettingsStore.VARIANT_NONE: _variant_none,
		SettingsStore.VARIANT_TILT: _variant_tilt,
		SettingsStore.VARIANT_TIDE: _variant_tide,
		SettingsStore.VARIANT_BOTH: _variant_both,
	}
	var tilt_group: ButtonGroup = ButtonGroup.new()
	_tilt_motion.button_group = tilt_group
	_tilt_buttons.button_group = tilt_group
	var variant_group: ButtonGroup = ButtonGroup.new()
	for variant: String in _variant_buttons.keys():
		var button: Button = _variant_buttons[variant]
		button.button_group = variant_group
		button.toggled.connect(_on_variant_toggled.bind(variant))
	_sound.toggled.connect(func(on: bool) -> void: _change(func() -> void: _store.set_sound(on)))
	_music.toggled.connect(func(on: bool) -> void: _change(func() -> void: _store.set_music(on)))
	_haptics.toggled.connect(func(on: bool) -> void: _change(func() -> void: _store.set_haptics(on)))
	_debug_toggle.toggled.connect(func(on: bool) -> void: _change(func() -> void: _store.set_debug_physics(on)))
	_tilt_motion.toggled.connect(_on_tilt_toggled.bind(SettingsStore.TILT_MOTION))
	_tilt_buttons.toggled.connect(_on_tilt_toggled.bind(SettingsStore.TILT_BUTTONS))
	_reset_button.pressed.connect(_on_reset_pressed)
	_confirm_cancel.pressed.connect(_hide_confirm)
	_confirm_reset.pressed.connect(_on_reset_confirmed)
	_export_button.pressed.connect(_on_export_pressed)
	_back_button.pressed.connect(func() -> void: back_pressed.emit())
	_hide_confirm()
	if _store == null:
		setup(SettingsStore.shared())


## Binds the screen to a store and shows its values. Changes are saved to the
## store's own path.
func setup(store: SettingsStore) -> void:
	_store = store
	refresh()


## Shows the store's current values without writing anything back.
func refresh() -> void:
	if _store == null or not is_node_ready():
		return
	_loading = true
	_sound.set_value(_store.sound)
	_music.set_value(_store.music)
	_haptics.set_value(_store.haptics)
	_debug_toggle.set_value(_store.debug_physics)
	_tilt_motion.set_pressed_no_signal(_store.tilt_control == SettingsStore.TILT_MOTION)
	_tilt_buttons.set_pressed_no_signal(_store.tilt_control == SettingsStore.TILT_BUTTONS)
	for variant: String in _variant_buttons.keys():
		var button: Button = _variant_buttons[variant]
		button.set_pressed_no_signal(variant == _store.variant)
	_loading = false


func open() -> void:
	refresh()
	_hide_confirm()
	_status_label.text = ""
	_scroll.scroll_vertical = 0
	super.open()


func close() -> void:
	_hide_confirm()
	super.close()


func status_text() -> String:
	return _status_label.text


func confirm_visible() -> bool:
	return _confirm_box.visible


func _change(apply: Callable) -> void:
	if _loading or _store == null:
		return
	apply.call()
	_store.save()


func _on_tilt_toggled(on: bool, value: String) -> void:
	if on:
		_change(func() -> void: _store.set_tilt_control(value))


func _on_variant_toggled(on: bool, variant: String) -> void:
	if on:
		_change(func() -> void: _store.set_variant(variant))


func _on_reset_pressed() -> void:
	_reset_button.visible = false
	_confirm_box.visible = true
	_status_label.text = ""


func _hide_confirm() -> void:
	_confirm_box.visible = false
	_reset_button.visible = true


func _on_reset_confirmed() -> void:
	_hide_confirm()
	reset_best_requested.emit()
	_status_label.text = "Best score reset."


func _on_export_pressed() -> void:
	export_log_requested.emit()
	_status_label.text = "Playtest log export requested."
