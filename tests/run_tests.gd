extends SceneTree
## Headless test runner. Run from the repository root:
##   godot --headless --path . --script res://tests/run_tests.gd
## Exits 0 when every test passes, 1 otherwise. Never use bare assert() in a
## test: a failed assert() stops the runner before quit() and the process hangs.
## A test may `await` physics or process frames (see TestCase.step_physics);
## the runner awaits each test in turn, so the main loop keeps stepping. The
## watchdog below ends a run that awaits something that never comes.

## Test scripts to run. Each must extend TestCase (tests/test_case.gd).
const TEST_SCRIPTS: Array[String] = [
	"res://tests/test_main_scene.gd",
	"res://tests/test_menu_flow.gd",
	"res://tests/test_game_physics.gd",
	"res://tests/test_drop_timer.gd",
	"res://tests/test_tap_to_drop.gd",
	"res://tests/test_balance.gd",
	"res://tests/test_merge_rules.gd",
	"res://tests/test_score.gd",
	"res://tests/test_piece_queue.gd",
	"res://tests/test_loss_tracker.gd",
	"res://tests/test_tide.gd",
	"res://tests/test_tilt.gd",
	"res://tests/test_pool_layout.gd",
	"res://tests/test_playtest_log.gd",
	"res://tests/test_settings_store.gd",
	"res://tests/test_ui_screens.gd",
	"res://tests/test_ui_settings.gd",
	"res://tests/test_ui_components.gd",
	"res://tests/test_acceptance_core.gd",
	"res://tests/test_acceptance_touch.gd",
	"res://tests/test_audio.gd",
	"res://tests/test_audio_flow.gd",
]

## Wall-clock limit for the whole run; a test awaiting forever fails the gate
## instead of hanging it.
const WATCHDOG_SECONDS: float = 600.0

var _passed: int = 0
var _failed: int = 0
var _elapsed: float = 0.0
var _finished: bool = false


func _initialize() -> void:
	_run_all()


func _process(delta: float) -> bool:
	_elapsed += delta
	if not _finished and _elapsed > WATCHDOG_SECONDS:
		_finished = true
		push_error("FAIL: the run exceeded %d s; a test awaits something that never comes" % int(WATCHDOG_SECONDS))
		print("Results: %d passed, %d failed (watchdog)" % [_passed, _failed + 1])
		quit(1)
	return false


func _run_all() -> void:
	for script_path: String in TEST_SCRIPTS:
		await _run_script(script_path)
	_finished = true
	print("Results: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _run_script(script_path: String) -> void:
	var test_script: GDScript = load(script_path) as GDScript
	# A script with a parse error loads but cannot instantiate; count it as
	# a failure instead of skipping its tests.
	if test_script == null or not test_script.can_instantiate():
		_failed += 1
		push_error("FAIL %s: could not load test script" % script_path)
		print("FAIL %s" % script_path.get_file())
		return
	var test_case: TestCase = test_script.new() as TestCase
	if test_case == null:
		_failed += 1
		push_error("FAIL %s: script does not extend TestCase" % script_path)
		return
	for method: Dictionary in test_script.get_script_method_list():
		var method_name: String = method["name"]
		if not method_name.begins_with("test_"):
			continue
		var label: String = "%s.%s" % [script_path.get_file(), method_name]
		# A test that hits a runtime error aborts and returns null, not true.
		# `await` is a no-op for a plain return value and waits for a coroutine.
		var finished: Variant = await test_case.call(method_name)
		if finished != true:
			test_case.failures += 1
			push_error("FAIL %s: did not finish (runtime error?)" % label)
		if test_case.failures > 0:
			_failed += 1
			print("FAIL %s" % label)
		else:
			_passed += 1
			print("PASS %s" % label)
		test_case.failures = 0
