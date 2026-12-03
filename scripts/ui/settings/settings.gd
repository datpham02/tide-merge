class_name SettingsScreen
extends UiScreen
## Settings (m1-design.md section 10): Audio (Sound, Music), Controls (Haptics,
## Tilt control as a Motion / Buttons segmented control, Reset best score with a
## confirm step) and the M1 developer section (Twist variant segmented control,
## Export playtest log, Show physics debug). Reads and writes a `SettingsStore`
## (the shared one in the game) and saves after every change. Reset best score
## and Export log are requests: the core has no `GameEvents` request for them,
## so `UiRoot` forwards them. Back returns to Pause. The content scrolls when it
## is taller than the panel.

signal back_pressed
signal reset_best_requested
signal export_log_requested

@onready var _sound: ToggleSwitch = %SoundToggle
@onready var _music: ToggleSwitch = %MusicToggle
@onready var _haptics: ToggleSwitch = %HapticsToggle
@onready var _tilt_control: SegmentedControl = %TiltControl
@onready var _reset_button: Button = %ResetBestButton
@onready var _confirm_box: Control = %ConfirmBox
@onready var _confirm_cancel: Button = %ConfirmCancelButton
@onready var _confirm_reset: Button = %ConfirmResetButton
@onready var _variant_control: SegmentedControl = %VariantControl
@onready var _export_button: Button = %ExportLogButton
@onready var _debug_toggle: ToggleSwitch = %DebugPhysicsToggle
@onready var _status_label: Label = %StatusLabel
@onready var _back_button: Button = %BackButton
@onready var _scroll: ScrollContainer = %Scroll

var _store: SettingsStore
var _loading: bool = false


func _ready() -> void:
	_variant_control.selection_changed.connect(func(id: String) -> void: _change(func() -> void: _store.set_variant(id)))
	_tilt_control.selection_changed.connect(func(id: String) -> void: _change(func() -> void: _store.set_tilt_control(id)))
	_sound.toggled.connect(func(on: bool) -> void: _change(func() -> void: _store.set_sound(on)))
	_music.toggled.connect(func(on: bool) -> void: _change(func() -> void: _store.set_music(on)))
	_haptics.toggled.connect(func(on: bool) -> void: _change(func() -> void: _store.set_haptics(on)))
	_debug_toggle.toggled.connect(func(on: bool) -> void: _change(func() -> void: _store.set_debug_physics(on)))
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
	_tilt_control.select(_store.tilt_control)
	_variant_control.select(_store.variant)
	_loading = false


func open() -> void:
	refresh()
	_hide_confirm()
	_set_status("")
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


func _on_reset_pressed() -> void:
	_reset_button.visible = false
	_confirm_box.visible = true
	_set_status("")


func _hide_confirm() -> void:
	_confirm_box.visible = false
	_reset_button.visible = true


func _on_reset_confirmed() -> void:
	_hide_confirm()
	reset_best_requested.emit()
	_set_status("Best score reset.")


func _on_export_pressed() -> void:
	export_log_requested.emit()
	_set_status("Playtest log export requested.")


## The status line takes no room until it has text.
func _set_status(text: String) -> void:
	_status_label.text = text
	_status_label.visible = text != ""
