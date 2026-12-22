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

## Simulation speed-up (SOU-168). Headless, the engine runs physics ticks in
## step with the wall clock, so a test that waits 10 s of game time used to
## take 10 s. The runner raises the tick rate and the time scale by the same
## factor: one tick still advances physics, `_physics_process` and timers by
## exactly 1 / 60 s (TestCase.physics_hz()), so every tick simulates what it
## did before, only SPEED_UP times as many ticks run per wall-clock second.
## Headless, the engine cannot draw, so it sleeps
## `OS.low_processor_usage_mode_sleep_usec` (6.9 ms by default) after every
## frame; that sleep is divided by the same factor, so about as many process
## frames (tween, timer and `_process` steps) run per tick as at the real
## speed, instead of several ticks piling up in one frame. The per-frame tick
## limit stays at Godot's default of 8: after a slow frame (a scene load) no
## more ticks run back to back than at the real speed, and the engine shortens
## the process step to the ticks it ran (measured: 5.0 s of ticks, 4.985 s of
## process time), so physics, timers and tweens stay in step; a slow frame
## only slows the simulation down. Tests convert seconds with
## TestCase.physics_hz(), never with Engine.physics_ticks_per_second. A test
## listed in its file's TestCase.real_time_tests() runs at speed 1.
const SPEED_UP: int = 8
## Godot's default limit of physics ticks run in one frame, at every speed.
const MAX_PHYSICS_STEPS: int = 8
## One tick per frame, as fast as the machine runs (SOU-253). A test listed in
## its file's TestCase.tick_per_frame_tests() runs with the tick rate and the
## time scale raised by TICK_PER_FRAME_SPEED_UP, at most one physics tick per
## frame and no sleep after a frame. One tick still simulates 1 / physics_hz()
## s; the engine shortens each frame's process step to the one tick it ran, so
## a frame never covers more than one tick of game time, even a slow one (a
## scene load), and a deferred call (a merge) lands after the tick that made
## it, as on a phone at 60 frames a second. The factor is a ceiling the
## machine does not reach: the frame rate, not the tick rate, sets the pace.
const TICK_PER_FRAME_SPEED_UP: int = 64
## The engine's own sleep after each headless frame, read at start.
var _base_frame_sleep_usec: int = 0

var _passed: int = 0
var _failed: int = 0
## Wall-clock start of the run (msec), for the watchdog. Not the frame delta:
## that is scaled by Engine.time_scale.
var _started_msec: int = 0
var _finished: bool = false
## Wall-clock milliseconds per file and per test: [name, ms] pairs.
var _file_times: Array = []
var _test_times: Array = []
## How many of the slowest tests the end-of-run report lists.
const SLOWEST_TESTS_SHOWN: int = 20


func _initialize() -> void:
	_started_msec = Time.get_ticks_msec()
	_base_frame_sleep_usec = OS.low_processor_usage_mode_sleep_usec
	_run_all()


## Runs the simulation `factor` times as fast as the wall clock; 1 is the
## game's own speed. Each physics tick simulates 1 / physics_hz() s either way.
func set_speed(factor: int) -> void:
	Engine.physics_ticks_per_second = TestCase.physics_hz() * factor
	Engine.max_physics_steps_per_frame = MAX_PHYSICS_STEPS
	Engine.time_scale = float(factor)
	OS.low_processor_usage_mode_sleep_usec = _base_frame_sleep_usec / factor


## One physics tick per frame and no frame sleep (see TICK_PER_FRAME_SPEED_UP).
func set_tick_per_frame() -> void:
	Engine.physics_ticks_per_second = TestCase.physics_hz() * TICK_PER_FRAME_SPEED_UP
	Engine.max_physics_steps_per_frame = 1
	Engine.time_scale = float(TICK_PER_FRAME_SPEED_UP)
	OS.low_processor_usage_mode_sleep_usec = 0


func _process(_delta: float) -> bool:
	var elapsed: float = float(Time.get_ticks_msec() - _started_msec) / 1000.0
	if not _finished and elapsed > WATCHDOG_SECONDS:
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
	_start_background_jobs(scripts)
	for script_path: String in scripts:
		var file_started: int = Time.get_ticks_msec()
		await _run_script(script_path)
		_file_times.append([script_path.get_file(), Time.get_ticks_msec() - file_started])
	_finished = true
	_print_timings()
	print("Results: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


## Prints the wall-clock time per file (in run order) and the slowest tests.
func _print_timings() -> void:
	var total_ms: int = 0
	print("Time per file (s):")
	for entry: Array in _file_times:
		total_ms += entry[1]
		print("  %7.2f  %s" % [entry[1] / 1000.0, entry[0]])
	print("  %7.2f  total" % (total_ms / 1000.0))
	var slowest: Array = _test_times.duplicate()
	slowest.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	print("Slowest %d tests (s):" % SLOWEST_TESTS_SHOWN)
	for entry: Array in slowest.slice(0, SLOWEST_TESTS_SHOWN):
		print("  %7.2f  %s" % [entry[1] / 1000.0, entry[0]])


## SOU-253: a test file may define `static func start_background() -> void`
## that starts long work on its own threads (a child process, a pure
## computation on files that never touches the scene tree). The runner calls it
## for every file before the first test, so that work runs beside the earlier
## files; the file's tests wait for it. Its tests still pass or fail as before.
const BACKGROUND_HOOK: String = "start_background"


func _start_background_jobs(scripts: Array[String]) -> void:
	for script_path: String in scripts:
		var test_script: GDScript = load(script_path) as GDScript
		if test_script == null or not test_script.can_instantiate():
			continue
		for method: Dictionary in test_script.get_script_method_list():
			if method["name"] == BACKGROUND_HOOK and int(method["flags"]) & METHOD_FLAG_STATIC:
				test_script.call(BACKGROUND_HOOK)
				break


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
	var real_time: Array[String] = test_case.real_time_tests()
	var tick_per_frame: Array[String] = test_case.tick_per_frame_tests()
	for method: Dictionary in test_script.get_script_method_list():
		var method_name: String = method["name"]
		if not method_name.begins_with(TEST_PREFIX):
			continue
		tests_found += 1
		var label: String = "%s.%s" % [script_path.get_file(), method_name]
		# A test that hits a runtime error aborts and returns null, not true.
		# `await` is a no-op for a plain return value and waits for a coroutine.
		if real_time.has(method_name):
			set_speed(1)
		elif tick_per_frame.has(method_name) or tick_per_frame.has(TestCase.EVERY_TEST):
			set_tick_per_frame()
		else:
			set_speed(SPEED_UP)
		var test_started: int = Time.get_ticks_msec()
		var finished: Variant = await test_case.call(method_name)
		_test_times.append([label, Time.get_ticks_msec() - test_started])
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
	# A misspelled or renamed entry would silently run that test sped up.
	var method_names: Array = test_script.get_script_method_list().map(func(m: Dictionary) -> String: return m["name"])
	for name: String in real_time:
		if not name.begins_with(TEST_PREFIX) or not method_names.has(name):
			_failed += 1
			push_error("FAIL %s: real_time_tests() names %s, which is not a test in the file" % [script_path, name])
			print("FAIL %s.real_time_tests" % script_path.get_file())
	for name: String in tick_per_frame:
		if name == TestCase.EVERY_TEST and tick_per_frame.size() == 1:
			continue
		if not name.begins_with(TEST_PREFIX) or not method_names.has(name) or real_time.has(name):
			_failed += 1
			push_error("FAIL %s: tick_per_frame_tests() names %s, which is not a test in the file or is also a real-time test" % [script_path, name])
			print("FAIL %s.tick_per_frame_tests" % script_path.get_file())
	if tests_found == 0:
		_failed += 1
		push_error("FAIL %s: no %s methods" % [script_path, TEST_PREFIX])
		print("FAIL %s" % script_path.get_file())
