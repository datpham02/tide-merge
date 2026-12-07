class_name SettingsStore
extends RefCounted
## Player settings (m1-design.md section 10), saved in `user://settings.cfg`.
## Sound, music, haptics, twist variant, physics debug and the Leaderboard
## switch (m4-design.md 5.3).
## Reach the shared instance with `SettingsStore.shared()`; call `save()` after
## a change. The `changed` signal fires on every `set_*` call that changed a
## value so the running game can react (the variant restarts the game).
##
## No tilt control (Board 2026-12-06): Tilt is phone motion only, so the
## "Tilt control: Motion / Buttons" choice is gone. A `tilt_control` an older
## file holds is ignored and dropped at the next save. TILT_MOTION and
## TILT_BUTTONS stay only as the values of `GameEvents.game_started`, which is
## always TILT_MOTION now.
##
## The twist variant (m3-design.md 6.3): only a debug build uses it, and only
## for the endless game. A release build plays the endless game as variant
## None whatever the file holds; the saved value is ignored, not deleted
## (`effective_variant()`).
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

## The tilt input named in `GameEvents.game_started`: always TILT_MOTION.
const TILT_MOTION: String = "motion"
## No longer used by the game (no tilt buttons); kept for the screens that
## still compare against it until they drop their tilt buttons.
const TILT_BUTTONS: String = "buttons"

const KEY_SOUND: String = "sound"
const KEY_MUSIC: String = "music"
const KEY_HAPTICS: String = "haptics"
const KEY_VARIANT: String = "variant"
const KEY_DEBUG_PHYSICS: String = "debug_physics"
## The Settings Leaderboard switch (m4-design.md 5.3, 8.1). Here, not in
## `progress.cfg`, so "Reset progress" never touches it.
const KEY_LEADERBOARD: String = "leaderboard_enabled"

static var _shared: SettingsStore = null
## Saves the test runner redirected away from the player's file (for the proof test).
static var redirected_saves: int = 0

var sound: bool = true
var music: bool = true
var haptics: bool = true
## The saved twist variant; what the endless game uses is `effective_variant()`.
var variant: String = VARIANT_NONE
var debug_physics: bool = false
## Off: no leaderboard start, no submission, no menu button (5.3, AC-54).
var leaderboard_enabled: bool = true
var path: String = SAVE_PATH
## True in a debug build (the editor, a debug export): the variant applies.
## Tests set it false to stand for a release build.
var debug_build: bool = OS.is_debug_build()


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
	store.variant = _valid(str(config.get_value(SECTION, KEY_VARIANT, store.variant)), VARIANTS, store.variant)
	store.debug_physics = bool(config.get_value(SECTION, KEY_DEBUG_PHYSICS, store.debug_physics))
	store.leaderboard_enabled = bool(config.get_value(SECTION, KEY_LEADERBOARD, store.leaderboard_enabled))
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
	config.set_value(SECTION, KEY_VARIANT, variant)
	config.set_value(SECTION, KEY_DEBUG_PHYSICS, debug_physics)
	config.set_value(SECTION, KEY_LEADERBOARD, leaderboard_enabled)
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


func set_leaderboard_enabled(value: bool) -> void:
	if leaderboard_enabled != value:
		leaderboard_enabled = value
		changed.emit(KEY_LEADERBOARD)


## The variant the endless game plays (6.3): the saved one in a debug build,
## always None in a release build.
func effective_variant() -> String:
	return variant if debug_build else VARIANT_NONE


func tilt_enabled() -> bool:
	var playing: String = effective_variant()
	return playing == VARIANT_TILT or playing == VARIANT_BOTH


func tide_enabled() -> bool:
	var playing: String = effective_variant()
	return playing == VARIANT_TIDE or playing == VARIANT_BOTH


static func _valid(value: String, allowed: Array[String], fallback: String) -> String:
	return value if allowed.has(value) else fallback
