class_name SlackEvent
extends RefCounted
## E5 Slack water of a level (m5-design.md 4 and 5; SOU-184): a breather, a
## boon, not a hazard. A 2.0 s flat-water telegraph (the tide still moves),
## then a 10.0 s effect during which the tide clock is frozen. For the whole
## 12.0 s no gust or shark visit starts: the slack is a quiet window of the
## `EventScheduler` (5.2), which skips the hazard slots inside it.
##
## Pure logic on the level clock: the game starts the telegraph when its
## scheduler says so, steps this in play only (so Pause, the celebrations and
## the sinks freeze it), and does not advance the tide clock while
## `holds_tide()`. Nothing here cancels it (5.2). Physics, the loss rule, the
## drop timer, power-ups, merges and bloom are not touched (4.2). No visuals:
## the chip, the flat surface and the cue listen to the signals.

## The telegraph starts: the effect starts in `seconds` of level time.
signal slack_warning(seconds: float)
## The effect starts: the tide holds for `seconds`.
signal slack_started(seconds: float)
## The last `slack_end_warn_s` of the effect begins (the chip blinks, the
## ripple returns).
signal slack_ending(seconds: float)
## The effect is over: the tide resumes from the held phase.
signal slack_ended

enum Phase { IDLE, WARNING, EFFECT }

## The scheduler's kind for a slack.
const KIND: String = "slack"

var warn_s: float = 2.0
var duration_s: float = 10.0
var end_warn_s: float = 1.0

var enabled: bool = false
var first_s: float = 0.0
var interval_s: float = 0.0

var phase: Phase = Phase.IDLE
## Level seconds left of the telegraph, and of the effect.
var warning_left: float = 0.0
var effect_left: float = 0.0
## This attempt's slack effects that started (the playtest log, m5 10.1).
var slacks: int = 0

var _ending_sent: bool = false


func _init(balance: Balance) -> void:
	warn_s = balance.get_float("slack_warn_s")
	duration_s = balance.get_float("slack_duration_s")
	end_warn_s = balance.get_float("slack_end_warn_s")


## Sets the level's `slack` (null or absent: none, the endless game):
## `{"first_s", "interval_s"}`, `first_s` being the level time the first
## **effect** starts (4.2). Resets the state.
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


## At rest with no signal and the counter at 0 (a new attempt).
func reset() -> void:
	phase = Phase.IDLE
	warning_left = 0.0
	effect_left = 0.0
	slacks = 0
	_ending_sent = false


## Registers the slacks on `scheduler`: effect k starts at `first_s` +
## k × `interval_s`, so its telegraph is due `warn_s` earlier; it holds a
## quiet window for the telegraph plus the effect (5.1).
func schedule_on(scheduler: EventScheduler) -> void:
	if enabled:
		scheduler.add(KIND, first_s - warn_s, interval_s, warn_s + duration_s, EventScheduler.Role.QUIET)


## The scheduler started the telegraph: the effect starts `warn_s` later.
func start_warning() -> void:
	if not enabled:
		return
	phase = Phase.WARNING
	warning_left = warn_s
	slack_warning.emit(warn_s)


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
				slacks += 1
				slack_started.emit(duration_s)
				_check_effect()
		Phase.EFFECT:
			effect_left -= delta
			_check_effect()


func _check_effect() -> void:
	if not _ending_sent and effect_left <= end_warn_s:
		_ending_sent = true
		slack_ending.emit(maxf(effect_left, 0.0))
	if effect_left <= 0.0:
		phase = Phase.IDLE
		effect_left = 0.0
		slack_ended.emit()


func is_warning() -> bool:
	return phase == Phase.WARNING


## True while the effect runs.
func is_active() -> bool:
	return phase == Phase.EFFECT


## How calm the surface is now, 0 (normal ripple) to 1 (flat) (8.1): it
## calms over the telegraph, stays flat through the effect and ripples again
## over the last `end_warn_s`. Read by the pool view; 0 after a reset.
func presence() -> float:
	match phase:
		Phase.WARNING:
			return clampf(1.0 - warning_left / maxf(warn_s, 0.001), 0.0, 1.0)
		Phase.EFFECT:
			return clampf(effect_left / maxf(end_warn_s, 0.001), 0.0, 1.0)
	return 0.0


## The tide clock is frozen (4.2): during the effect only; the tide still
## moves during the telegraph.
func holds_tide() -> bool:
	return phase == Phase.EFFECT
