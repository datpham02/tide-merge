extends TestCase
## Tilt mapping (section 6, acceptance 7): nothing under 4 degrees, full
## force at 20 degrees and beyond, linear between, calibration and the
## button fallback.

const EPSILON: float = 0.001


func _tilt() -> TiltController:
	return TiltController.new(Balance.load_default())


func test_deadzone_and_full_angle() -> bool:
	var tilt: TiltController = _tilt()
	assert_eq(tilt.map_angle(0.0), 0.0, "level")
	assert_eq(tilt.map_angle(3.9), 0.0, "inside the deadzone")
	assert_eq(tilt.map_angle(-3.9), 0.0, "inside the deadzone, left")
	assert_true(absf(tilt.map_angle(12.0) - 0.5) < EPSILON, "halfway between 4 and 20 is 0.5")
	assert_true(absf(tilt.map_angle(20.0) - 1.0) < EPSILON, "full at 20 degrees")
	assert_true(absf(tilt.map_angle(45.0) - 1.0) < EPSILON, "clamped beyond full")
	assert_true(absf(tilt.map_angle(-20.0) + 1.0) < EPSILON, "full to the left")
	assert_true(not tilt.is_tilting(3.0) and tilt.is_tilting(5.0), "is_tilting follows the deadzone")
	return true


func test_calibration_shifts_zero() -> bool:
	var tilt: TiltController = _tilt()
	tilt.calibrate(10.0)
	var value: float = tilt.step_motion(10.0, 10.0)
	assert_eq(value, 0.0, "the calibrated angle is level")
	tilt.reset()
	value = tilt.step_motion(30.0, 10.0)
	assert_true(absf(value - 1.0) < EPSILON, "20 degrees past the calibration is full")
	return true


func test_smoothing_approaches_the_target() -> bool:
	var tilt: TiltController = _tilt()
	var first: float = tilt.step_motion(20.0, 1.0 / 60.0)
	assert_true(first > 0.0 and first < 1.0, "one frame moves part of the way (%.3f)" % first)
	for _frame: int in 120:
		tilt.step_motion(20.0, 1.0 / 60.0)
	assert_true(absf(tilt.value - 1.0) < EPSILON, "settles at full after 2 s")
	for _frame: int in 120:
		tilt.step_motion(0.0, 1.0 / 60.0)
	assert_eq(tilt.value, 0.0, "returns to zero when level")
	return true


func test_buttons_give_the_same_force() -> bool:
	var tilt: TiltController = _tilt()
	assert_eq(tilt.step_buttons(1, 1.0 / 60.0), 1.0, "right button is full force at once")
	assert_eq(tilt.step_buttons(-1, 1.0 / 60.0), -1.0, "left button is full force the other way")
	assert_eq(tilt.step_buttons(0, 1.0 / 60.0), 0.0, "released stops at once")
	return true


func test_roll_from_accelerometer() -> bool:
	assert_eq(TiltController.roll_from_accelerometer(Vector3.ZERO), 0.0, "no sensor reads level")
	assert_true(absf(TiltController.roll_from_accelerometer(Vector3(0, 9.8, 0))) < EPSILON, "upright is level")
	var roll: float = TiltController.roll_from_accelerometer(Vector3(9.8, 9.8, 0))
	assert_true(absf(roll - 45.0) < EPSILON, "equal x and y is 45 degrees")
	return true
