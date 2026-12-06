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
##
## M2 developer buttons (m2-design.md 10.3, SOU-151), in debug builds only:
## "Reset progress" (with its own confirm) calls `Economy.reset_progress` and
## "Grant 500 coins" calls `Economy.grant_coins(500)`. A release build hides
## them and they do nothing. "Reset best score" never touches the progress.

signal back_pressed
signal reset_best_requested
signal export_log_requested
## A developer button changed the progress (coins, power-ups or the book).
signal progress_changed

## Coins the developer "Grant" button adds (10.3).
const DEV_GRANT_COINS: int = 500

## True in a debug build (the editor, a debug export). Read in `_ready`; tests
## set it before adding the screen to stand for a release build.
var debug_build: bool = OS.is_debug_build()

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
@onready var _progress_row: Control = %ProgressRow
@onready var _reset_progress_button: Button = %ResetProgressButton
@onready var _grant_coins_button: Button = %GrantCoinsButton
@onready var _progress_confirm_box: Control = %ProgressConfirmBox
@onready var _progress_cancel: Button = %ProgressCancelButton
@onready var _progress_confirm: Button = %ProgressConfirmButton

var _store: SettingsStore
var _loading: bool = false
var _economy: Economy = null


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
	_reset_progress_button.pressed.connect(_on_reset_progress_pressed)
	_progress_cancel.pressed.connect(_hide_progress_confirm)
	_progress_confirm.pressed.connect(_on_reset_progress_confirmed)
	_grant_coins_button.pressed.connect(_on_grant_coins_pressed)
	_hide_confirm()
	_hide_progress_confirm()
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


## The economy the developer buttons change; by default the game's shared one.
func set_economy(economy: Economy) -> void:
	_economy = economy


func economy() -> Economy:
	if _economy == null:
		_economy = PowerUps.shared().economy
	return _economy


func open() -> void:
	refresh()
	_hide_confirm()
	_hide_progress_confirm()
	_set_status("")
	_scroll.scroll_vertical = 0
	super.open()


func close() -> void:
	_hide_confirm()
	_hide_progress_confirm()
	super.close()


## True when the developer progress buttons are on screen (debug builds).
func dev_progress_visible() -> bool:
	return _progress_row.visible


func progress_confirm_visible() -> bool:
	return _progress_confirm_box.visible


func reset_progress_button() -> Button:
	return _reset_progress_button


func grant_coins_button() -> Button:
	return _grant_coins_button


func progress_confirm_button() -> Button:
	return _progress_confirm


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


func _on_reset_progress_pressed() -> void:
	if not debug_build:
		return
	_progress_row.visible = false
	_progress_confirm_box.visible = true
	_set_status("")


## The confirm box closes and the two buttons come back (debug builds only).
func _hide_progress_confirm() -> void:
	_progress_confirm_box.visible = false
	_progress_row.visible = debug_build


func _on_reset_progress_confirmed() -> void:
	_hide_progress_confirm()
	if not debug_build:
		return
	economy().reset_progress()
	progress_changed.emit()
	_set_status("Progress reset.")


func _on_grant_coins_pressed() -> void:
	if not debug_build:
		return
	economy().grant_coins(DEV_GRANT_COINS)
	progress_changed.emit()
	_set_status("%d coins added." % DEV_GRANT_COINS)


## The status line takes no room until it has text.
func _set_status(text: String) -> void:
	_status_label.text = text
	_status_label.visible = text != ""
