extends SceneTree
## Headless test runner. Run from the repository root:
##   godot --headless --path . --script res://tests/run_tests.gd
## Exits 0 when every test passes, 1 otherwise. Never use bare assert() in a
## test: a failed assert() stops the runner before quit() and the process hangs.
## A test may `await` physics or process frames (see TestCase.step_physics);
## the runner awaits each test in turn, so the main loop keeps stepping. The
## watchdog below ends a run that awaits something that never comes.

## Test scripts are found, not listed: every `test_*.gd` in this folder runs,
## sorted by file name so the order is stable. Each must extend TestCase and
## have at least one `test_` method; a file without one fails the run, so a
## renamed or emptied file cannot silently drop out of the gate.
const TEST_DIR: String = "res://tests/"
const TEST_PREFIX: String = "test_"
const TEST_SUFFIX: String = ".gd"
## The base class matches the pattern but holds no tests.
const BASE_SCRIPT: String = "test_case.gd"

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
	# `_initialize` runs before the root window is in the tree: a node added
	# then never gets `_ready`. Start the first test on the first frame.
	await process_frame
	var scripts: Array[String] = test_scripts()
	if scripts.is_empty():
		_failed += 1
		push_error("FAIL: no %s*%s file found in %s" % [TEST_PREFIX, TEST_SUFFIX, TEST_DIR])
	for script_path: String in scripts:
		await _run_script(script_path)
	_finished = true
	print("Results: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


## Every test file in TEST_DIR, as `res://` paths sorted by file name.
static func test_scripts() -> Array[String]:
	var names: Array[String] = []
	for file_name: String in DirAccess.get_files_at(TEST_DIR):
		if file_name.begins_with(TEST_PREFIX) and file_name.ends_with(TEST_SUFFIX) and file_name != BASE_SCRIPT:
			names.append(file_name)
	names.sort()
	var paths: Array[String] = []
	for file_name: String in names:
		paths.append(TEST_DIR + file_name)
	return paths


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
		print("FAIL %s" % script_path.get_file())
		return
	var tests_found: int = 0
	for method: Dictionary in test_script.get_script_method_list():
		var method_name: String = method["name"]
		if not method_name.begins_with(TEST_PREFIX):
			continue
		tests_found += 1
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
	if tests_found == 0:
		_failed += 1
		push_error("FAIL %s: no %s methods" % [script_path, TEST_PREFIX])
		print("FAIL %s" % script_path.get_file())
