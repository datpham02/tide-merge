class_name CurrentField
extends RefCounted
## The Ocean Current of a level (m3-design.md section 4): one gust at a time,
## each a 2.0 s warning (the arrow) then a 2.0 s gust with 0.3 s ramps, and
## the loss-timer grace after it. Pure logic on the level clock: the game
## starts a warning when its `EventScheduler` says so, steps this in play
## only (so Pause, celebrations and sinks freeze the arrow's countdown and an
## active gust), and applies `acceleration_g()` to the free pool pieces.
## No visuals here: the arrow, the stream and the cues listen to the signals.

## The arrow appears: `direction` +1 pushes right, -1 left; `strength` 1 to 3
## (the chevrons); the gust starts in `seconds`.
signal current_warning(direction: int, strength: int, seconds: float)
signal current_gust_started(direction: int, strength: int)
signal current_gust_ended
## A pending arrow or an active gust was cut short (blue whale celebration,
## the level win, a fail, Restart, leaving the level).
signal current_cancelled

enum Phase { IDLE, WARNING, GUST }

## The scheduler's kind for a gust.
const KIND: String = "current"

var warn_s: float = 2.0
var duration_s: float = 2.0
var ramp_s: float = 0.3
var grace_s: float = 1.5

var enabled: bool = false
var strength: int = 0
## Sideways acceleration of this level's gust at full, as a fraction of the
## vertical gravity (`current_strength_g[strength]`).
var strength_g: float = 0.0
var interval_s: float = 0.0
var first_s: float = 0.0
var pattern: Array[int] = [1, -1]

var phase: Phase = Phase.IDLE
## The gust in progress (or announced): +1 right, -1 left.
var direction: int = 0
## Level seconds left of the warning, of the gust, and of the grace.
var warning_left: float = 0.0
var gust_elapsed: float = 0.0
var grace_left: float = 0.0
## Gusts that started this attempt.
var gusts: int = 0

var _strengths: PackedFloat64Array = PackedFloat64Array()
var _default_first_s: float = 12.0


func _init(balance: Balance) -> void:
	warn_s = balance.get_float("current_warn_s")
	duration_s = balance.get_float("current_duration_s")
	ramp_s = balance.get_float("current_ramp_s")
	grace_s = balance.get_float("current_settle_grace_s")
	_strengths = balance.get_float_array("current_strength_g")
	_default_first_s = balance.get_float("current_first_delay_s")


## Sets the level's `current` (null or absent: no current, the endless game).
## `{"strength": 1..3, "interval_s", "first_s" (default
## `current_first_delay_s`), "pattern" (default [1, -1])}`. Resets the state.
func configure(data: Variant) -> void:
	reset()
	enabled = false
	strength = 0
	strength_g = 0.0
	if data is not Dictionary:
		return
	var row: Dictionary = data
	strength = clampi(int(row.get("strength", 1)), 1, _strengths.size())
	strength_g = _strengths[strength - 1]
	interval_s = float(row.get("interval_s", 0.0))
	first_s = float(row.get("first_s", _default_first_s))
	pattern = [1, -1]
	var raw: Variant = row.get("pattern")
	if raw is Array and not (raw as Array).is_empty():
		pattern = []
		for value: Variant in raw:
			pattern.append(1 if float(value) >= 0.0 else -1)
	enabled = interval_s > 0.0


## Puts the field at rest with no signal (a new attempt).
func reset() -> void:
	phase = Phase.IDLE
	direction = 0
	warning_left = 0.0
	gust_elapsed = 0.0
	grace_left = 0.0
	gusts = 0


## Registers this level's gusts on `scheduler`: the k-th gust starts at
## `first_s` + k × `interval_s`, so its telegraph is due `warn_s` earlier;
## each takes the scheduler for the warning plus the gust.
func schedule_on(scheduler: EventScheduler) -> void:
	if enabled:
		scheduler.add(KIND, first_s - warn_s, interval_s, warn_s + duration_s)


## The direction of grid gust `index` (the pattern repeats).
func direction_of(index: int) -> int:
	return pattern[index % pattern.size()]


## The scheduler started the telegraph of grid gust `index`: the arrow shows
## for `warn_s`, then the gust runs.
func start_warning(index: int) -> void:
	if not enabled:
		return
	phase = Phase.WARNING
	direction = direction_of(index)
	warning_left = warn_s
	gust_elapsed = 0.0
	current_warning.emit(direction, strength, warn_s)


## Advances by `delta` seconds of level time.
func step(delta: float) -> void:
	if phase != Phase.GUST:
		grace_left = maxf(0.0, grace_left - delta)
	match phase:
		Phase.WARNING:
			warning_left -= delta
			if warning_left <= 0.0:
				var over: float = -warning_left
				warning_left = 0.0
				phase = Phase.GUST
				gust_elapsed = over
				gusts += 1
				current_gust_started.emit(direction, strength)
				_check_gust_end()
		Phase.GUST:
			gust_elapsed += delta
			_check_gust_end()


func _check_gust_end() -> void:
	if gust_elapsed < duration_s:
		return
	# The grace counts from the gust's end; the part of this tick past it is
	# already spent.
	grace_left = maxf(0.0, grace_s - (gust_elapsed - duration_s))
	phase = Phase.IDLE
	gust_elapsed = 0.0
	current_gust_ended.emit()


## Cuts a pending arrow or an active gust (with `current_cancelled`); the
## grace is cleared too. Returns true when something was cut.
func cancel() -> bool:
	var was_on: bool = phase != Phase.IDLE
	phase = Phase.IDLE
	warning_left = 0.0
	gust_elapsed = 0.0
	grace_left = 0.0
	if was_on:
		current_cancelled.emit()
	return was_on


func is_warning() -> bool:
	return phase == Phase.WARNING


func is_gusting() -> bool:
	return phase == Phase.GUST


## The ramp of the gust now: 0 to 1 over `ramp_s`, 1, then 1 to 0 over the
## last `ramp_s` (0 when no gust).
func ramp() -> float:
	if phase != Phase.GUST or ramp_s <= 0.0:
		return 1.0 if phase == Phase.GUST else 0.0
	return clampf(minf(gust_elapsed / ramp_s, (duration_s - gust_elapsed) / ramp_s), 0.0, 1.0)


## The signed sideways acceleration now, as a fraction of the vertical
## gravity (+ right). It adds to Tilt's lateral gravity.
func acceleration_g() -> float:
	return float(direction) * strength_g * ramp()


## The loss timer does not advance while a gust is active nor for
## `current_settle_grace_s` after it (4.2).
func freezes_loss() -> bool:
	return phase == Phase.GUST or grace_left > 0.0
