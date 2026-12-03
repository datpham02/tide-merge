class_name TiltController
extends RefCounted
## Twist A, tilt the pool (m1-design.md section 6). Maps a roll angle (or the
## two buttons) to a lateral gravity fraction in [-1, 1] with deadzone, full
## angle, calibration and exponential smoothing. The game multiplies the
## output by `tilt_max_lateral_g`. Pure logic; the game feeds it the sensor.

var _deadzone_deg: float
var _full_deg: float
var _smoothing_s: float
var _sign: float

## The angle treated as level (set by `calibrate`).
var calibration_deg: float = 0.0
## Smoothed output in [-1, 1]; positive slides pieces to the right (+x).
var value: float = 0.0
## The unsmoothed mapped input of the last step.
var target: float = 0.0


func _init(balance: Balance) -> void:
	_deadzone_deg = balance.get_float("tilt_deadzone_deg")
	_full_deg = maxf(balance.get_float("tilt_full_deg"), _deadzone_deg + 0.001)
	_smoothing_s = balance.get_float("tilt_smoothing_s")
	_sign = balance.get_float("tilt_sign")


func reset() -> void:
	value = 0.0
	target = 0.0


## Treats `raw_deg` as the level angle from now on.
func calibrate(raw_deg: float) -> void:
	calibration_deg = raw_deg


## Maps a calibrated angle to [-1, 1]: 0 inside the deadzone, linear up to
## the full angle, clamped beyond it.
func map_angle(angle_deg: float) -> float:
	var magnitude: float = absf(angle_deg)
	if magnitude < _deadzone_deg:
		return 0.0
	var fraction: float = (magnitude - _deadzone_deg) / (_full_deg - _deadzone_deg)
	return signf(angle_deg) * minf(fraction, 1.0) * _sign


## Whether the angle is beyond the deadzone (counts as "tilting" in the log).
func is_tilting(angle_deg: float) -> bool:
	return absf(angle_deg) >= _deadzone_deg


## Motion mode: one physics step with the raw roll angle from the sensor.
func step_motion(raw_deg: float, delta: float) -> float:
	target = map_angle(raw_deg - calibration_deg)
	return _smooth(delta)


## Buttons mode: -1 (left held), 0 (none), +1 (right held). Holding one
## applies the full lateral force at once; releasing it stops (section 6).
func step_buttons(direction: int, _delta: float) -> float:
	target = clampf(float(direction), -1.0, 1.0)
	value = target
	return value


## Roll angle in degrees from an accelerometer reading in the device frame
## held upright in portrait (x to the right, y up the screen).
static func roll_from_accelerometer(acceleration: Vector3) -> float:
	if acceleration.is_zero_approx():
		return 0.0
	return rad_to_deg(atan2(acceleration.x, acceleration.y))


func _smooth(delta: float) -> float:
	if _smoothing_s <= 0.0:
		value = target
	else:
		var blend: float = 1.0 - exp(-delta / _smoothing_s)
		value = lerpf(value, target, blend)
	if is_zero_approx(value):
		value = 0.0
	return value
