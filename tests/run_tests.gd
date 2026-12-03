extends SceneTree
## Headless test runner. Run from the repository root:
##   godot --headless --path . --script res://tests/run_tests.gd
## Exits 0 when every test passes, 1 otherwise. Never use bare assert() in a
## test: a failed assert() stops the runner before quit() and the process hangs.

## Test scripts to run. Each must extend TestCase (tests/test_case.gd).
const TEST_SCRIPTS: Array[String] = [
	"res://tests/test_main_scene.gd",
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
]

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	for script_path: String in TEST_SCRIPTS:
		_run_script(script_path)
	print("Results: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _run_script(script_path: String) -> void:
	var test_script: GDScript = load(script_path) as GDScript
	if test_script == null:
		_failed += 1
		push_error("FAIL %s: could not load test script" % script_path)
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
		var finished: Variant = test_case.call(method_name)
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
