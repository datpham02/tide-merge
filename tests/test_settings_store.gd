extends TestCase
## The settings store (section 10): values persist in a cfg file and the
## variant drives the twists.

## Per-run test file (SOU-168): every checkout shares one `user://` folder.
var PATH: String = unique_user_path("test_settings.cfg")


func test_defaults_and_round_trip() -> bool:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var store: SettingsStore = SettingsStore.load_from(PATH)
	assert_eq(store.variant, SettingsStore.VARIANT_NONE, "default variant")
	assert_true(store.sound and store.music and store.haptics, "sound, music, haptics on")
	assert_true(not store.debug_physics, "debug physics off")
	store.set_variant(SettingsStore.VARIANT_BOTH)
	store.set_haptics(false)
	store.set_debug_physics(true)
	assert_eq(store.save(), OK, "save")
	var reloaded: SettingsStore = SettingsStore.load_from(PATH)
	assert_eq(reloaded.variant, SettingsStore.VARIANT_BOTH, "variant persists")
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


## Board 2026-12-06: no tilt control. An older file's `tilt_control` is
## ignored (the store has no such setting) and dropped at the next save.
func test_an_old_tilt_control_value_is_ignored_and_dropped() -> bool:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var old: ConfigFile = ConfigFile.new()
	old.set_value(SettingsStore.SECTION, "tilt_control", "buttons")
	old.set_value(SettingsStore.SECTION, SettingsStore.KEY_SOUND, false)
	assert_eq(old.save(PATH), OK, "an old file with a tilt control")
	var store: SettingsStore = SettingsStore.load_from(PATH)
	assert_true(not store.sound, "the other values still load")
	assert_true(not ("tilt_control" in store), "the store has no tilt control")
	assert_eq(store.save(), OK, "save")
	var after: ConfigFile = ConfigFile.new()
	assert_eq(after.load(PATH), OK, "reload the file")
	assert_true(not after.has_section_key(SettingsStore.SECTION, "tilt_control"), "the next save drops it")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	return true


## m3-design.md 6.3 (M3-AC-19): a release build plays the endless game as
## variant None whatever the file holds; the saved value is kept, not deleted.
func test_a_release_build_ignores_the_saved_variant() -> bool:
	var store: SettingsStore = SettingsStore.new()
	store.set_variant(SettingsStore.VARIANT_BOTH)
	store.debug_build = true
	assert_eq(store.effective_variant(), SettingsStore.VARIANT_BOTH, "a debug build uses the saved variant")
	assert_true(store.tilt_enabled() and store.tide_enabled(), "with both twists")
	store.debug_build = false
	assert_eq(store.effective_variant(), SettingsStore.VARIANT_NONE, "a release build plays None")
	assert_true(not store.tilt_enabled() and not store.tide_enabled(), "with no twist")
	assert_eq(store.variant, SettingsStore.VARIANT_BOTH, "the saved value is not deleted")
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
