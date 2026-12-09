class_name BloomEvent
extends RefCounted
## E4 Plankton bloom of a level (m5-design.md 3 and 5; SOU-184): a boon, not a
## hazard. A 2.0 s glow (the telegraph), then a 10.0 s effect during which
## every merge scores `bloom_score_mult` times its merge points.
##
## Pure logic on the level clock, like `CurrentField` and `SharkEvent`: the
## game starts a glow when its `EventScheduler` says so (the glow holds the
## scheduler, the effect does not, 5.1), steps this in play only (so Pause,
## the celebrations and the sinks freeze both), and asks `doubles_merges()`
## at the start of each frame (3.2, "Which merges count"). Nothing here
## cancels it: the blue whale celebration and a Revive only stop the clock
## (3.3). No visuals: the chip, the glow and the cues listen to the signals.

## The glow starts: the effect starts in `seconds` of level time.
signal bloom_warning(seconds: float)
## The effect starts: merges score double for `seconds`.
signal bloom_started(seconds: float)
## The last `bloom_end_warn_s` of the effect begins (the chip blinks).
signal bloom_ending(seconds: float)
## The effect is over.
signal bloom_ended

enum Phase { IDLE, WARNING, EFFECT }

## The scheduler's kind for a bloom.
const KIND: String = "bloom"

var warn_s: float = 2.0
var duration_s: float = 10.0
var end_warn_s: float = 1.0
var score_mult: int = 2

var enabled: bool = false
var first_s: float = 0.0
var interval_s: float = 0.0

var phase: Phase = Phase.IDLE
## Level seconds left of the glow, and of the effect.
var warning_left: float = 0.0
var effect_left: float = 0.0
## This attempt's effects that started, merges that scored the multiple and
## the extra points the multiple added (the playtest log, m5 10.1).
var blooms: int = 0
var bloom_merges: int = 0
var bloom_bonus: int = 0

var _ending_sent: bool = false


func _init(balance: Balance) -> void:
	warn_s = balance.get_float("bloom_warn_s")
	duration_s = balance.get_float("bloom_duration_s")
	end_warn_s = balance.get_float("bloom_end_warn_s")
	score_mult = balance.get_int("bloom_score_mult")


## Sets the level's `bloom` (null or absent: none, the endless game):
## `{"first_s", "interval_s"}`, `first_s` being the level time the first
## **effect** starts (3.2). Resets the state.
func configure(data: Variant) -> void:
	reset()
	enabled = false
	first_s = 0.0
	interval_s = 0.0
	if data is not Dictionary:
		return
	var row: Dictionary = data
	first_s = float(row.get("first_s", 0.0))
	interval_s = float(row.get("interval_s", 0.0))
	enabled = interval_s > 0.0


## At rest with no signal and the counters at 0 (a new attempt).
func reset() -> void:
	phase = Phase.IDLE
	warning_left = 0.0
	effect_left = 0.0
	blooms = 0
	bloom_merges = 0
	bloom_bonus = 0
	_ending_sent = false


## Registers the blooms on `scheduler`: effect k starts at `first_s` +
## k × `interval_s`, so its glow is due `warn_s` earlier; the glow alone
## holds the scheduler (5.1), and a slack never skips it (5.2).
func schedule_on(scheduler: EventScheduler) -> void:
	if enabled:
		scheduler.add(KIND, first_s - warn_s, interval_s, warn_s, EventScheduler.Role.BOON)


## The scheduler started a glow: the effect starts `warn_s` later. (Data
## check 12 keeps blooms 25 s apart, so a glow never meets a running effect.)
func start_warning() -> void:
	if not enabled:
		return
	phase = Phase.WARNING
	warning_left = warn_s
	bloom_warning.emit(warn_s)


## Advances by `delta` seconds of level time.
func step(delta: float) -> void:
	match phase:
		Phase.WARNING:
			warning_left -= delta
			if warning_left <= 0.0:
				var over: float = -warning_left
				warning_left = 0.0
				phase = Phase.EFFECT
				effect_left = duration_s - over
				_ending_sent = false
				blooms += 1
				bloom_started.emit(duration_s)
				_check_effect()
		Phase.EFFECT:
			effect_left -= delta
			_check_effect()


func _check_effect() -> void:
	if not _ending_sent and effect_left <= end_warn_s:
		_ending_sent = true
		bloom_ending.emit(maxf(effect_left, 0.0))
	if effect_left <= 0.0:
		phase = Phase.IDLE
		effect_left = 0.0
		bloom_ended.emit()


func is_warning() -> bool:
	return phase == Phase.WARNING


## True while the effect runs (merges score the multiple).
func is_active() -> bool:
	return phase == Phase.EFFECT


## How strongly the glow shows now, 0 to 1 (8.1): it rises over the glow,
## holds through the effect and falls over the last `end_warn_s`. The view
## reads it, so it freezes with the level clock and is 0 after a reset.
func presence() -> float:
	match phase:
		Phase.WARNING:
			return clampf(1.0 - warning_left / maxf(warn_s, 0.001), 0.0, 1.0)
		Phase.EFFECT:
			return clampf(effect_left / maxf(end_warn_s, 0.001), 0.0, 1.0)
	return 0.0


## The points a merge worth `points` scores now with `doubled` (the state at
## the start of its frame, 3.2), and the counters it adds to.
func merge_points(points: int, doubled: bool) -> int:
	if not doubled or points <= 0:
		return points
	var scored: int = points * score_mult
	bloom_merges += 1
	bloom_bonus += scored - points
	return scored
