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

var _balance: Balance


func _init(balance: Balance) -> void:
	_balance = balance
	configure()


## A level's tide preset (m3-design.md 3.1 and 3.3): `tide_low`, `tide_high`
## and `tide_period_s` from the preset, starting at high tide; the curve stays
## the data file's. An empty preset (the endless game) puts back every value
## of `data/balance.json`. A key missing from the preset keeps the file's value.
func configure(preset: Dictionary = {}) -> void:
	period = maxf(0.001, _number(preset.get("tide_period_s"), _balance.get_float("tide_period_s")))
	high = _number(preset.get("tide_high"), _balance.get_float("tide_high"))
	low = _number(preset.get("tide_low"), _balance.get_float("tide_low"))
	curve = _balance.get_string("tide_curve")
	start_phase = PHASE_HIGH if not preset.is_empty() else _balance.get_string("tide_start_phase")


static func _number(value: Variant, fallback: float) -> float:
	return float(value) if value is float or value is int else fallback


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
