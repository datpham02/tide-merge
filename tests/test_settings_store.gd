extends TestCase
## The settings store (section 10): values persist in a cfg file and the
## variant drives the twists.

const PATH: String = "user://test_settings.cfg"


func test_defaults_and_round_trip() -> bool:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var store: SettingsStore = SettingsStore.load_from(PATH)
	assert_eq(store.variant, SettingsStore.VARIANT_NONE, "default variant")
	assert_eq(store.tilt_control, SettingsStore.TILT_MOTION, "default tilt control")
	assert_true(store.sound and store.music and store.haptics, "sound, music, haptics on")
	assert_true(not store.debug_physics, "debug physics off")
	store.set_variant(SettingsStore.VARIANT_BOTH)
	store.set_tilt_control(SettingsStore.TILT_BUTTONS)
	store.set_haptics(false)
	store.set_debug_physics(true)
	assert_eq(store.save(), OK, "save")
	var reloaded: SettingsStore = SettingsStore.load_from(PATH)
	assert_eq(reloaded.variant, SettingsStore.VARIANT_BOTH, "variant persists")
	assert_eq(reloaded.tilt_control, SettingsStore.TILT_BUTTONS, "tilt control persists")
	assert_true(not reloaded.haptics, "haptics persists")
	assert_true(reloaded.debug_physics, "debug physics persists")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	return true


func test_variant_enables_the_twists() -> bool:
	var store: SettingsStore = SettingsStore.new()
	store.set_variant(SettingsStore.VARIANT_NONE)
	assert_true(not store.tilt_enabled() and not store.tide_enabled(), "none")
	store.set_variant(SettingsStore.VARIANT_TILT)
	assert_true(store.tilt_enabled() and not store.tide_enabled(), "tilt")
	store.set_variant(SettingsStore.VARIANT_TIDE)
	assert_true(not store.tilt_enabled() and store.tide_enabled(), "tide")
	store.set_variant(SettingsStore.VARIANT_BOTH)
	assert_true(store.tilt_enabled() and store.tide_enabled(), "both")
	return true


func test_changed_signal_fires_once_per_change() -> bool:
	var store: SettingsStore = SettingsStore.new()
	var keys: Array[String] = []
	store.changed.connect(func(key: String) -> void: keys.append(key))
	store.set_sound(false)
	store.set_sound(false)
	store.set_variant(SettingsStore.VARIANT_TIDE)
	assert_eq(keys, [SettingsStore.KEY_SOUND, SettingsStore.KEY_VARIANT] as Array[String], "one signal per real change")
	return true
