class_name SettingsStore
extends RefCounted
## Player settings (m1-design.md section 10), saved in `user://settings.cfg`.
## Sound, music, haptics, tilt control, twist variant and physics debug.
## Reach the shared instance with `SettingsStore.shared()`; call `save()` after
## a change. The `changed` signal fires on every `set_*` call that changed a
## value so the running game can react (the variant restarts the game).
##
## Test isolation (SOU-145, like `PlaytestLog` and `ScoreKeeper` in SOU-144):
## under the headless test runner the player's real file is never written or
## read. A store whose path is SAVE_PATH then uses TEST_RUN_PATH instead
## (`resolved_path()`), and the shared instance starts from the defaults
## instead of loading a file, so no test depends on whatever settings a
## previous run (or another checkout sharing `user://`) left behind. Tests
## that need a file of their own pass their own path to `load_from()`.

signal changed(key: String)

const SAVE_PATH: String = "user://settings.cfg"
## Stands in for SAVE_PATH while the test runner runs.
const TEST_RUN_PATH: String = "user://test_run_default_settings.cfg"
const SECTION: String = "settings"

const VARIANT_NONE: String = "none"
const VARIANT_TILT: String = "tilt"
const VARIANT_TIDE: String = "tide"
const VARIANT_BOTH: String = "both"
const VARIANTS: Array[String] = [VARIANT_NONE, VARIANT_TILT, VARIANT_TIDE, VARIANT_BOTH]

const TILT_MOTION: String = "motion"
const TILT_BUTTONS: String = "buttons"
const TILT_CONTROLS: Array[String] = [TILT_MOTION, TILT_BUTTONS]

const KEY_SOUND: String = "sound"
const KEY_MUSIC: String = "music"
const KEY_HAPTICS: String = "haptics"
const KEY_TILT_CONTROL: String = "tilt_control"
const KEY_VARIANT: String = "variant"
const KEY_DEBUG_PHYSICS: String = "debug_physics"

static var _shared: SettingsStore = null
## Saves the test runner redirected away from the player's file (for the proof test).
static var redirected_saves: int = 0

var sound: bool = true
var music: bool = true
var haptics: bool = true
var tilt_control: String = TILT_MOTION
var variant: String = VARIANT_NONE
var debug_physics: bool = false
var path: String = SAVE_PATH


## The process-wide instance, loaded from disk on first use (from the
## defaults under the test runner).
static func shared() -> SettingsStore:
	if _shared == null:
		if PlaytestLog.is_test_run():
			_shared = SettingsStore.new()
		else:
			_shared = SettingsStore.load_from(SAVE_PATH)
	return _shared


static func load_from(file_path: String) -> SettingsStore:
	var store: SettingsStore = SettingsStore.new()
	store.path = file_path
	var config: ConfigFile = ConfigFile.new()
	if config.load(store.resolved_path()) != OK:
		return store
	store.sound = bool(config.get_value(SECTION, KEY_SOUND, store.sound))
	store.music = bool(config.get_value(SECTION, KEY_MUSIC, store.music))
	store.haptics = bool(config.get_value(SECTION, KEY_HAPTICS, store.haptics))
	store.tilt_control = _valid(str(config.get_value(SECTION, KEY_TILT_CONTROL, store.tilt_control)), TILT_CONTROLS, store.tilt_control)
	store.variant = _valid(str(config.get_value(SECTION, KEY_VARIANT, store.variant)), VARIANTS, store.variant)
	store.debug_physics = bool(config.get_value(SECTION, KEY_DEBUG_PHYSICS, store.debug_physics))
	return store


## The file actually used: `path`, except SAVE_PATH under the test runner.
func resolved_path() -> String:
	if path == SAVE_PATH and PlaytestLog.is_test_run():
		return TEST_RUN_PATH
	return path


func save() -> Error:
	var config: ConfigFile = ConfigFile.new()
	config.set_value(SECTION, KEY_SOUND, sound)
	config.set_value(SECTION, KEY_MUSIC, music)
	config.set_value(SECTION, KEY_HAPTICS, haptics)
	config.set_value(SECTION, KEY_TILT_CONTROL, tilt_control)
	config.set_value(SECTION, KEY_VARIANT, variant)
	config.set_value(SECTION, KEY_DEBUG_PHYSICS, debug_physics)
	var file_path: String = resolved_path()
	if file_path != path:
		redirected_saves += 1
	var err: Error = config.save(file_path)
	if err != OK:
		push_error("SettingsStore: cannot save %s (%s)" % [file_path, error_string(err)])
	return err


func set_sound(value: bool) -> void:
	if sound != value:
		sound = value
		changed.emit(KEY_SOUND)


func set_music(value: bool) -> void:
	if music != value:
		music = value
		changed.emit(KEY_MUSIC)


func set_haptics(value: bool) -> void:
	if haptics != value:
		haptics = value
		changed.emit(KEY_HAPTICS)


func set_tilt_control(value: String) -> void:
	if not TILT_CONTROLS.has(value):
		push_error("SettingsStore: unknown tilt control `%s`" % value)
		return
	if tilt_control != value:
		tilt_control = value
		changed.emit(KEY_TILT_CONTROL)


func set_variant(value: String) -> void:
	if not VARIANTS.has(value):
		push_error("SettingsStore: unknown variant `%s`" % value)
		return
	if variant != value:
		variant = value
		changed.emit(KEY_VARIANT)


func set_debug_physics(value: bool) -> void:
	if debug_physics != value:
		debug_physics = value
		changed.emit(KEY_DEBUG_PHYSICS)


func tilt_enabled() -> bool:
	return variant == VARIANT_TILT or variant == VARIANT_BOTH


func tide_enabled() -> bool:
	return variant == VARIANT_TIDE or variant == VARIANT_BOTH


static func _valid(value: String, allowed: Array[String], fallback: String) -> String:
	return value if allowed.has(value) else fallback
