class_name Tide
extends RefCounted
## Twist B, the tide line (m1-design.md section 7): the limit line moves
## between `tide_low` and `tide_high` over `tide_period_s`, starting at high
## tide. Pure functions of the tide clock so the game can pause the clock.

const CURVE_SINE: String = "sine"
const CURVE_TRIANGLE: String = "triangle"
const PHASE_HIGH: String = "high"
const PHASE_LOW: String = "low"

var period: float
var high: float
var low: float
var curve: String
var start_phase: String


func _init(balance: Balance) -> void:
	period = maxf(0.001, balance.get_float("tide_period_s"))
	high = balance.get_float("tide_high")
	low = balance.get_float("tide_low")
	curve = balance.get_string("tide_curve")
	start_phase = balance.get_string("tide_start_phase")


## Fraction of the cycle elapsed, 0 at the start, wrapping at 1.
func phase_at(time: float) -> float:
	return fposmod(time / period, 1.0)


## Position in the cycle where 0 = high tide and 0.5 = low tide.
func _high_phase(time: float) -> float:
	var offset: float = 0.5 if start_phase == PHASE_LOW else 0.0
	return fposmod(phase_at(time) + offset, 1.0)


## Line height in pool units at `time` seconds into the game.
func height_at(time: float) -> float:
	var mean: float = (high + low) * 0.5
	var amplitude: float = (high - low) * 0.5
	var p: float = _high_phase(time)
	if curve == CURVE_TRIANGLE:
		# 1 at p = 0, -1 at p = 0.5, back to 1 at p = 1.
		var tri: float = 1.0 - 4.0 * absf(p - 0.5)
		return mean - amplitude * tri
	return mean + amplitude * cos(TAU * p)


## True while the line is going up (from low tide toward high tide).
func rising_at(time: float) -> bool:
	return _high_phase(time) >= 0.5


## True on the frame the tide turned (passed the top or the bottom) between
## `previous_time` and `time`; used for the wave sound.
func turned_between(previous_time: float, time: float) -> bool:
	return rising_at(previous_time) != rising_at(time)
