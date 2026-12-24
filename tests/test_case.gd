class_name TestCase
extends RefCounted
## Base class for headless tests. Each `test_*` method must return true at its
## end so the runner can tell a finished test from one aborted by a runtime
## error. Assertions record failures instead of stopping the run.

## Failures recorded by the current test method; reset by the runner.
var failures: int = 0


func assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		failures += 1
		push_error("  %s: expected %s, got %s" % [label, expected, actual])


func assert_true(condition: bool, label: String) -> void:
	assert_eq(condition, true, label)


func assert_not_null(value: Variant, label: String) -> void:
	if value == null:
		failures += 1
		push_error("  %s: expected a value, got null" % label)


## The game's physics rate: the project setting, 60 ticks per simulated
## second. The runner (SOU-168) raises `Engine.physics_ticks_per_second` and
## `Engine.time_scale` by the same factor, so one tick still simulates
## 1 / physics_hz() s, but the engine's own value is no longer the game's
## rate: convert seconds to ticks with this, never with the engine value.
static func physics_hz() -> int:
	return int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second", 60))


## Simulated seconds so far, counted in physics ticks: a span measured with it
## is in the game's seconds however fast the runner runs the simulation (and
## when a slow frame makes the engine drop time). Resolution: one tick.
static func game_seconds() -> float:
	return float(Engine.get_physics_frames()) / float(physics_hz())


## A `user://` path no other run can share (SOU-168): every checkout of the
## project uses the same `user://` folder, so two suites running at once in
## different worktrees must never write the same file. `file_name` is a bare
## file name such as "test_x_log.csv"; the process id goes before the extension.
static func unique_user_path(file_name: String) -> String:
	return "user://%s_%d.%s" % [file_name.get_basename(), OS.get_process_id(), file_name.get_extension()]


## How far `font` draws its glyphs below the baseline its metrics give (px), read from a
## shaped digit: the game's FontVariations move them down by their baseline offset
## (assets/ui/fonts/, SOU-269), which Font.get_ascent() does not include.
static func baseline_drop(font: Font, font_size: int) -> float:
	var line: TextLine = TextLine.new()
	line.add_string("0", font, font_size)
	var glyphs: Array = TextServerManager.get_primary_interface().shaped_text_get_glyphs(line.get_rid())
	return (glyphs[0] as Dictionary).get("offset", Vector2.ZERO).y if not glyphs.is_empty() else 0.0


## Names of this file's tests that must run at the real speed (SOU-168): the
## runner runs every other test with the simulation sped up (see SPEED_UP in
## run_tests.gd). A test belongs here when it samples a tween, an entry
## animation or real audio playback over process frames or the wall clock:
## sped up, one long frame (a scene load) covers several times the game time
## and the sample it checks is skipped. Override to list them.
func real_time_tests() -> Array[String]:
	return []


## Names of this file's tests that run with one physics tick per frame and no
## sleep between frames (SOU-253; see TICK_PER_FRAME_SPEED_UP in
## run_tests.gd): long physics runs (whole levels, seeded games) that step
## ticks and read the game's state, and never sample a tween over process
## frames or the wall clock. Each tick still simulates 1 / physics_hz() s, and
## no frame covers more than one tick. Override to list them, or return
## [EVERY_TEST] alone for every test of the file that is not in
## real_time_tests(); those still run at the real speed.
func tick_per_frame_tests() -> Array[String]:
	return []


## tick_per_frame_tests() entry for "every test of the file but the real-time ones".
const EVERY_TEST: String = "*"


## The running SceneTree (the test runner), for tests that add nodes.
func tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


## Lets real physics run for `frames` physics ticks. The caller must `await`
## this, which makes the test a coroutine; the runner awaits it in turn.
func step_physics(frames: int) -> void:
	for _frame: int in frames:
		await tree().physics_frame
