class_name DropTimer
extends RefCounted
## The drop timer (m1-design.md section 4, "Drop timer", revision 6): the
## countdown on the waiting piece and its warning window with the
## `timer_tick` schedule. When it runs out the game drops the waiting piece
## at the pool centre (the auto-drop, done by the game). It is a challenge
## modifier: off in the shipped data (`drop_timer_enabled` false), turned on
## by a mode or level through `set_overrides()` (section 4.1) or by QA in the
## data file. Pure logic, no nodes: the game steps it in play time only (so
## Pause, the celebration and the sink freeze it) and the ring view reads it.
## Every number is read from `data/balance.json` on each `start()`, so a
## changed file changes the behaviour (acceptance 32).

## Below this (seconds, or fraction of a tick) two times are treated as equal.
const TICK_EPSILON: float = 0.0001
## The only keys a mode or level may override (section 4.1: no new key).
const OVERRIDE_ENABLED: String = "drop_timer_enabled"
const OVERRIDE_SECONDS: String = "drop_timer_s"

var enabled: bool = false
## Seconds a waiting piece may wait (`drop_timer_s`, or the level's).
var total: float = 0.0
## Warning window at the end (`drop_timer_warn_s`).
var warn_s: float = 0.0
## Interval of the `timer_tick` sound inside the warning (`drop_timer_tick_s`).
var tick_s: float = 0.0
## A touch-down this soon after an auto-drop is ignored (`auto_drop_tap_guard_s`).
var tap_guard_s: float = 0.0
## Least time left after a resume (`auto_drop_resume_min_s`).
var resume_min_s: float = 0.0
## Time left for the current piece.
var remaining: float = 0.0
## Size of the piece the timer runs for (0 when idle).
var size: int = 0

var _balance: Balance
## The running mode's or level's override of OVERRIDE_ENABLED and
## OVERRIDE_SECONDS; empty for the normal game.
var _overrides: Dictionary = {}
var _running: bool = false
var _ticks_played: int = 0


func _init(balance: Balance) -> void:
	_balance = balance
	_read_tunables()


func _read_tunables() -> void:
	enabled = bool(_overrides.get(OVERRIDE_ENABLED, _balance.get_bool("drop_timer_enabled")))
	total = maxf(0.0, float(_overrides.get(OVERRIDE_SECONDS, _balance.get_float("drop_timer_s"))))
	warn_s = clampf(_balance.get_float("drop_timer_warn_s"), 0.0, total)
	tick_s = maxf(0.0, _balance.get_float("drop_timer_tick_s"))
	tap_guard_s = maxf(0.0, _balance.get_float("auto_drop_tap_guard_s"))
	resume_min_s = clampf(_balance.get_float("auto_drop_resume_min_s"), 0.0, total)


## The per-mode / per-level hook of section 4.1. `overrides` may hold
## `drop_timer_enabled` (bool) and `drop_timer_s` (seconds); an empty
## dictionary is the normal game (the data file's values). Returns "" when
## accepted, else why it was rejected, and then the previous overrides stay.
## The data check: only those two keys, and a level's `drop_timer_s` must be
## greater than `drop_timer_warn_s` and `auto_drop_resume_min_s`.
func set_overrides(overrides: Dictionary) -> String:
	var problem: String = check_overrides(overrides, _balance)
	if problem.is_empty():
		_overrides = overrides.duplicate()
		_read_tunables()
	return problem


func get_overrides() -> Dictionary:
	return _overrides.duplicate()


## The override of a level (m3-design.md 3.1): `drop_timer_s` above 0 turns
## the timer on with that many seconds; 0 or absent turns it off, whatever
## the data file says, so a level without a timer never gets one.
static func level_overrides(seconds: float) -> Dictionary:
	if seconds > 0.0:
		return {OVERRIDE_ENABLED: true, OVERRIDE_SECONDS: seconds}
	return {OVERRIDE_ENABLED: false}


static func check_overrides(overrides: Dictionary, balance: Balance) -> String:
	for key: Variant in overrides:
		if key != OVERRIDE_ENABLED and key != OVERRIDE_SECONDS:
			return "unknown key `%s` (only %s and %s)" % [key, OVERRIDE_ENABLED, OVERRIDE_SECONDS]
	if overrides.has(OVERRIDE_ENABLED) and overrides[OVERRIDE_ENABLED] is not bool:
		return "`%s` must be a bool" % OVERRIDE_ENABLED
	if overrides.has(OVERRIDE_SECONDS):
		var value: Variant = overrides[OVERRIDE_SECONDS]
		if not (value is float or value is int):
			return "`%s` must be a number" % OVERRIDE_SECONDS
		var seconds: float = float(value)
		if seconds <= balance.get_float("drop_timer_warn_s") or seconds <= balance.get_float("auto_drop_resume_min_s"):
			return "`%s` = %s must be greater than drop_timer_warn_s and auto_drop_resume_min_s" % [OVERRIDE_SECONDS, seconds]
	return ""


## A waiting piece of `piece_size` appeared. The timer runs only when it is
## enabled and the piece is past the opening sequence (`counts`). Every
## droppable size has it, the puffer included (revision 6). A special piece
## (`piece_size` below 1, m2-design.md 5.1) has no timer: no ring, no
## warning, no tick and no auto-drop, however long it waits.
func start(piece_size: int, counts: bool) -> void:
	_read_tunables()
	size = piece_size
	remaining = total
	_ticks_played = 0
	_running = enabled and counts and total > 0.0 and piece_size >= 1


## The piece was dropped, sunk or cleared: nothing waits.
func stop() -> void:
	_running = false
	size = 0
	remaining = 0.0
	_ticks_played = 0


## Play resumed (Pause, the background, the end of the celebration): the
## piece keeps the time it had, but at least `resume_min_s`. Ticks already
## played are not played again for the lifted time.
func resume() -> void:
	if _running:
		remaining = maxf(remaining, resume_min_s)


func is_running() -> bool:
	return _running


## Filled share of the ring: 1 at the start, 0 at expiry.
func fraction() -> float:
	if not _running or total <= 0.0:
		return 0.0
	return clampf(remaining / total, 0.0, 1.0)


func is_warning() -> bool:
	return _running and remaining <= warn_s


## Seconds since the warning began (0 before it); the shake and the ring
## pulse take their phase from this, so a frozen timer freezes them too.
func warning_elapsed() -> float:
	if not is_warning():
		return 0.0
	return warn_s - remaining


func is_expired() -> bool:
	return _running and remaining <= 0.0


## Advances by `delta` seconds of play time. Returns the number of
## `timer_tick` cues due in this step: one at `warn_s` left and one every
## `tick_s` after it while time is left (1.5, 1.0 and 0.5 s by default),
## each once per waiting piece.
func step(delta: float) -> int:
	if not _running:
		return 0
	remaining = maxf(0.0, remaining - delta)
	if remaining <= TICK_EPSILON:
		# Summed frame deltas may stop a hair above zero; treat that as zero.
		remaining = 0.0
	var due: int = _ticks_due()
	var play: int = maxi(0, due - _ticks_played)
	_ticks_played = maxi(_ticks_played, due)
	return play


func _ticks_due() -> int:
	if remaining > warn_s:
		return 0
	if tick_s <= 0.0:
		return 1
	var elapsed: float = warn_s - remaining
	# Slots at warn_s, warn_s - tick_s, ... while the slot time is above zero.
	var slots: int = int(ceil(warn_s / tick_s - TICK_EPSILON))
	var due: int = int(floor(elapsed / tick_s + TICK_EPSILON)) + 1
	return mini(due, slots)
