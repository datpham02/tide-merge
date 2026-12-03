extends TestCase
## The Settings screen (SOU-111): every control round-trips through the
## `SettingsStore` and its file, Reset best score has a confirm step, and the
## developer section requests the log export.

const SETTINGS_SCENE: String = "res://scenes/ui/settings/settings.tscn"
const PATH: String = "user://test_ui_settings_screen.cfg"

var _resets: int = 0
var _exports: int = 0


func _remove_file() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func _make_screen(store: SettingsStore) -> SettingsScreen:
	var packed: PackedScene = load(SETTINGS_SCENE) as PackedScene
	var screen: SettingsScreen = packed.instantiate() as SettingsScreen
	tree().root.add_child(screen)
	screen.setup(store)
	return screen


func _drop(screen: SettingsScreen) -> void:
	tree().root.remove_child(screen)
	screen.free()
	_remove_file()


func test_toggles_and_choices_round_trip_through_the_store_file() -> bool:
	_remove_file()
	var store: SettingsStore = SettingsStore.load_from(PATH)
	var screen: SettingsScreen = _make_screen(store)
	(screen.get_node("%SoundToggle") as Button).button_pressed = false
	(screen.get_node("%MusicToggle") as Button).button_pressed = false
	(screen.get_node("%HapticsToggle") as Button).button_pressed = false
	(screen.get_node("%DebugPhysicsToggle") as Button).button_pressed = true
	(screen.get_node("%TiltControl") as SegmentedControl).button_for(SettingsStore.TILT_BUTTONS).button_pressed = true
	(screen.get_node("%VariantControl") as SegmentedControl).button_for(SettingsStore.VARIANT_TIDE).button_pressed = true
	assert_true(not store.sound and not store.music and not store.haptics, "toggles reach the store")
	assert_true(store.debug_physics, "physics debug reaches the store")
	assert_eq(store.tilt_control, SettingsStore.TILT_BUTTONS, "tilt control reaches the store")
	assert_eq(store.variant, SettingsStore.VARIANT_TIDE, "variant reaches the store")
	var reloaded: SettingsStore = SettingsStore.load_from(PATH)
	assert_true(not reloaded.sound and not reloaded.music and not reloaded.haptics, "toggles are saved")
	assert_true(reloaded.debug_physics, "physics debug is saved")
	assert_eq(reloaded.tilt_control, SettingsStore.TILT_BUTTONS, "tilt control is saved")
	assert_eq(reloaded.variant, SettingsStore.VARIANT_TIDE, "variant is saved")
	_drop(screen)
	return true


func test_a_new_screen_shows_the_saved_values() -> bool:
	_remove_file()
	var store: SettingsStore = SettingsStore.load_from(PATH)
	store.set_sound(false)
	store.set_variant(SettingsStore.VARIANT_BOTH)
	store.set_tilt_control(SettingsStore.TILT_BUTTONS)
	store.set_debug_physics(true)
	assert_eq(store.save(), OK, "save")
	var screen: SettingsScreen = _make_screen(SettingsStore.load_from(PATH))
	assert_true(not (screen.get_node("%SoundToggle") as Button).button_pressed, "sound shows off")
	assert_true((screen.get_node("%MusicToggle") as Button).button_pressed, "music shows on")
	# The compact Audio row shows the state by the switch and the icon, not by text.
	var sound_toggle: ToggleSwitch = screen.get_node("%SoundToggle")
	assert_eq(sound_toggle.text, "Sound", "toggle text")
	assert_true(sound_toggle.icon == sound_toggle.icon_off, "sound shows the off icon")
	var variants: SegmentedControl = screen.get_node("%VariantControl")
	assert_eq(variants.selected_id, SettingsStore.VARIANT_BOTH, "variant Both selected")
	assert_true(variants.button_for(SettingsStore.VARIANT_BOTH).button_pressed, "variant Both shows pressed")
	assert_true(not variants.button_for(SettingsStore.VARIANT_NONE).button_pressed, "variant None cleared")
	var tilt: SegmentedControl = screen.get_node("%TiltControl")
	assert_eq(tilt.selected_id, SettingsStore.TILT_BUTTONS, "tilt Buttons selected")
	assert_true(tilt.button_for(SettingsStore.TILT_BUTTONS).button_pressed, "tilt Buttons shows pressed")
	assert_true((screen.get_node("%DebugPhysicsToggle") as Button).button_pressed, "debug shows on")
	_drop(screen)
	return true


func test_showing_the_values_does_not_change_the_store() -> bool:
	_remove_file()
	var store: SettingsStore = SettingsStore.load_from(PATH)
	var changes: Array[String] = []
	store.changed.connect(func(key: String) -> void: changes.append(key))
	var screen: SettingsScreen = _make_screen(store)
	screen.open()
	screen.close()
	assert_eq(changes.size(), 0, "opening and closing writes nothing")
	assert_true(not FileAccess.file_exists(PATH), "no file is written by opening")
	_drop(screen)
	return true


func test_reset_best_score_needs_a_confirm() -> bool:
	_remove_file()
	_resets = 0
	var screen: SettingsScreen = _make_screen(SettingsStore.load_from(PATH))
	screen.reset_best_requested.connect(func() -> void: _resets += 1)
	var reset_button: Button = screen.get_node("%ResetBestButton")
	reset_button.pressed.emit()
	assert_true(screen.confirm_visible(), "the confirm step shows")
	assert_true(not reset_button.visible, "the reset button is replaced by the confirm")
	assert_eq(_resets, 0, "nothing is reset before the confirm")
	(screen.get_node("%ConfirmCancelButton") as Button).pressed.emit()
	assert_true(not screen.confirm_visible() and reset_button.visible, "cancel goes back")
	assert_eq(_resets, 0, "cancel resets nothing")
	reset_button.pressed.emit()
	(screen.get_node("%ConfirmResetButton") as Button).pressed.emit()
	assert_eq(_resets, 1, "confirm resets once")
	assert_true(not screen.confirm_visible(), "the confirm closes")
	_drop(screen)
	return true


func test_export_log_is_requested() -> bool:
	_remove_file()
	_exports = 0
	var screen: SettingsScreen = _make_screen(SettingsStore.load_from(PATH))
	screen.export_log_requested.connect(func() -> void: _exports += 1)
	(screen.get_node("%ExportLogButton") as Button).pressed.emit()
	assert_eq(_exports, 1, "export log request")
	_drop(screen)
	return true
