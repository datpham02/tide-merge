class_name WaveMeter
extends RefCounted
## The wave meter (m1-design.md section 9, "Wave meter (M2)"): pure logic, no
## nodes. A **combo** is a run of merges, each within `combo_window_s` of the
## previous one; its level starts at 1 and rises by 1 per merge in the run.
## Each merge adds its combo level to the meter (capped at `wave_meter_max`);
## a merge outside the window adds 1 and starts a new combo at 1. A full meter
## stays full until the player taps the Wave button; it never fires by itself.
##
## Time is the meter's own clock, stepped by the game only while it is in play
## (`step`), so Pause, the blue whale celebration and the Game Over sink freeze
## the combo window. While `frozen` (the celebration, the sink, a running
## sweep) a merge adds nothing and the clock stands still.
##
## The game and the HUD share one instance (`shared()`), the same pattern as
## `SettingsStore.shared()`: the HUD reads `changed` and its Wave button calls
## `request_wave()`; the game listens to `wave_requested` and decides whether a
## sweep starts. Tests may build their own instance with `WaveMeter.new()`.

## The meter's value, its maximum, or whether the Wave button is lit changed.
## `lit` is true when the meter is full and a wave may start now.
signal changed(value: int, maximum: int, lit: bool)
## The player tapped the Wave button (the game checks it is allowed).
signal wave_requested

static var _shared: WaveMeter = null

var combo_window_s: float = 1.5
var maximum: int = 20
## Points in the meter, 0 to `maximum`.
var value: int = 0
## The combo level of the last merge (0 before the first merge of a game).
var combo: int = 0
## True in the celebration, the sink and a sweep: merges add nothing.
var frozen: bool = false

var _clock: float = 0.0
var _last_merge: float = 0.0
var _has_last: bool = false


func _init(balance: Balance = null) -> void:
	if balance == null:
		balance = Balance.load_default()
	combo_window_s = balance.get_float("combo_window_s")
	maximum = balance.get_int("wave_meter_max")


## The process-wide meter that the game and the HUD share.
static func shared() -> WaveMeter:
	if _shared == null:
		_shared = WaveMeter.new()
	return _shared


## A new game, Restart or Home: empty meter, no combo, clock at 0, not frozen.
func reset() -> void:
	value = 0
	combo = 0
	frozen = false
	_clock = 0.0
	_last_merge = 0.0
	_has_last = false
	_emit()


## Play time passes (only while the game is in play).
func step(delta: float) -> void:
	if not frozen:
		_clock += delta


## The meter's clock (seconds of play since the reset, frozen time excluded).
func clock() -> float:
	return _clock


## One merge happened now. Returns the points it added to the meter (0 when
## frozen or already full). The combo is tracked also while the meter is full.
func record_merge() -> int:
	if frozen:
		return 0
	if _has_last and _clock - _last_merge <= combo_window_s:
		combo += 1
	else:
		combo = 1
	_last_merge = _clock
	_has_last = true
	var before: int = value
	value = mini(maximum, value + combo)
	if value != before:
		_emit()
	return value - before


func is_full() -> bool:
	return value >= maximum


## The Wave button is lit: the meter is full and nothing freezes it.
func is_ready() -> bool:
	return is_full() and not frozen


func set_frozen(on: bool) -> void:
	if frozen == on:
		return
	frozen = on
	_emit()


## The Wave button was tapped. The game decides whether the wave starts.
func request_wave() -> void:
	wave_requested.emit()


## A sweep starts: the meter stays full while it runs but is frozen (no
## filling, the button is not lit). False when the meter is not ready.
func begin_wave() -> bool:
	if not is_ready():
		return false
	set_frozen(true)
	return true


## The sweep ended: the meter resets to empty and the combo starts over.
func finish_wave() -> void:
	value = 0
	combo = 0
	_has_last = false
	frozen = false
	_emit()


func _emit() -> void:
	changed.emit(value, maximum, is_ready())
