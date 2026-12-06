class_name LossTracker
extends RefCounted
## The loss rule (m1-design.md section 5). The game asks `counts(...)` for
## every piece in the pool, then calls `step(delta, any_counted)` once per
## physics frame. Heights and speeds are in pool units.

var _settle_speed: float
var _drop_exempt_time: float
var _grace: float
var _warning_from: float

## Seconds a settled piece has been over the line (0 when none is).
var timer: float = 0.0
## True from `loss_warning_seconds` on the timer until it resets.
var warning_active: bool = false
## Set once the timer reaches the grace; stays set until `reset()`.
var game_over: bool = false


func _init(balance: Balance) -> void:
	_settle_speed = balance.get_float("settle_speed")
	_drop_exempt_time = balance.get_float("drop_exempt_time")
	_grace = balance.get_float("loss_grace_seconds")
	_warning_from = balance.get_float("loss_warning_seconds")


func reset() -> void:
	timer = 0.0
	warning_active = false
	game_over = false


## A piece counts toward the loss when its centre is above the line, it is
## settled (slow), and it was not dropped less than `drop_exempt_time` ago.
## `seconds_since_drop` is negative for a piece that was never dropped (born
## from a merge): such a piece is never exempt.
## `excluded` is true for a piece the loss rule never counts (m2-design.md
## 5.2): a piece a Buoy lifts and the Buoy that lifts it (both rise high over
## the line, moved by the game, not by physics), and a Buoy fading out. The
## Pearl and the Jellyfish count like any piece and are not excluded.
func counts(centre_height: float, speed: float, seconds_since_drop: float, line_height: float, excluded: bool = false) -> bool:
	if excluded:
		return false
	if centre_height <= line_height:
		return false
	if speed >= _settle_speed:
		return false
	if seconds_since_drop >= 0.0 and seconds_since_drop < _drop_exempt_time:
		return false
	return true


## Advances the timer. Returns true on the frame the game is lost.
## `frozen` (an Ocean Current gust and its settle grace, m3-design.md 4.2):
## the timer neither advances nor resets, and the warning stays as it is.
func step(delta: float, any_counted: bool, frozen: bool = false) -> bool:
	if game_over or frozen:
		return false
	if any_counted:
		timer += delta
	else:
		timer = 0.0
	warning_active = timer >= _warning_from and not is_zero_approx(timer)
	if timer >= _grace:
		game_over = true
		return true
	return false
