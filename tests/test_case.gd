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


## The running SceneTree (the test runner), for tests that add nodes.
func tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


## Lets real physics run for `frames` physics ticks. The caller must `await`
## this, which makes the test a coroutine; the runner awaits it in turn.
func step_physics(frames: int) -> void:
	for _frame: int in frames:
		await tree().physics_frame
