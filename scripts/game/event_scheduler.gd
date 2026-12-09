class_name EventScheduler
extends RefCounted
## The level event scheduler (m3-design.md 5.4), shared by the Ocean Current
## (section 4) and the hungry shark (5.2; SOU-164). It runs on the level clock
## (4.3): the game steps it only in play, so Pause, the background, every
## celebration and every sink freeze it.
##
## Each event kind has a grid of telegraph start times, `first_s` +
## k × `interval_s` (k = 0, 1, ...), in level time. The k-th telegraph keeps
## its grid time even when an earlier one was late. Rules:
## - One telegraph at a time: while an event is warning or active, and for
##   `event_gap_s` after it ended, no other starts.
## - A blocked telegraph (another event, the gap, the opening, the game's own
##   veto) waits at most `event_defer_max_s` past its grid time; past that it
##   is skipped. It is never shown late and never doubled.
## - The game passes `may_start` false where no telegraph may start (the
##   opening drops, the end window after the last drop); an event in progress
##   is not affected.
## - `cancel_active` ends the event in progress at once (the blue whale
##   celebration); the schedule goes on after, on the level clock.
## - `retry_active` takes back a telegraph that did not happen (a shark with no
##   eligible target, 5.2): no gap follows, and the same kind tries again
##   `retry_s` later, with the same deferral limit. The kind's next grid slot
##   replaces a pending retry (never doubled).
##
## M5 (m5-design.md 5.1 and 5.2; SOU-184) adds two roles beside the M3
## hazards (`Role.HAZARD`: the gust and the shark visit):
## - `Role.BOON` (the Plankton bloom): holds the scheduler for its telegraph
##   like a hazard, but `cancel_active` never ends it, and a quiet window does
##   not hold it back or skip it.
## - `Role.QUIET` (Slack water): it starts like any telegraph (the scheduler
##   free, past the gap), then holds a quiet window of its `length_s` that is
##   not the single active slot: during it no hazard telegraph starts, and
##   every hazard slot (or retry) due before the window ends is skipped, not
##   deferred, so no gust or visit is pent up behind it. Hazards may start
##   again `event_gap_s` after the window. A boon telegraph may start inside
##   the window. `cancel_active` never ends it.

## What an event is to the scheduler (5.1, 5.2).
enum Role { HAZARD, BOON, QUIET }

## A grid slot of an event: one dictionary per kind.
const KEY_KIND: String = "kind"
const KEY_ROLE: String = "role"
const KEY_FIRST: String = "first"
const KEY_INTERVAL: String = "interval"
const KEY_LENGTH: String = "length"
const KEY_NEXT: String = "next"
## A pending retry's level time (INF: none) and the grid index it retries.
const KEY_RETRY: String = "retry"
const KEY_RETRY_INDEX: String = "retry_index"

var gap_s: float = 1.0
var defer_max_s: float = 6.0

## The kind in progress ("" when none), its grid index, and the level time
## it ends at.
var active_kind: String = ""
var active_index: int = -1
var active_until: float = 0.0
## Grid slots skipped (past `defer_max_s`, or a hazard inside a quiet window),
## by kind, for tests and the log.
var skipped: Dictionary = {}
## The quiet kind of the last quiet window ("" when none yet) and the window
## itself, in level time (from its telegraph's start to its end).
var quiet_kind: String = ""
var quiet_from: float = INF
var quiet_until: float = -INF

var _entries: Array[Dictionary] = []
## No telegraph starts before this level time (the end of the last event
## plus the gap).
var _free_from: float = -INF
var _active_role: Role = Role.HAZARD


func _init(balance: Balance = null) -> void:
	if balance != null:
		gap_s = balance.get_float("event_gap_s")
		defer_max_s = balance.get_float("event_defer_max_s")


## Adds an event kind: its first telegraph at `first_s` of level time, then
## one every `interval_s`; each event lasts `length_s` from its telegraph's
## start to its end (warning plus the event itself). `role` says how it
## shares the scheduler (see the class comment); M3 events are hazards.
func add(kind: String, first_s: float, interval_s: float, length_s: float, role: Role = Role.HAZARD) -> void:
	_entries.append({KEY_KIND: kind, KEY_ROLE: role, KEY_FIRST: first_s, KEY_INTERVAL: maxf(interval_s, 0.001), KEY_LENGTH: length_s, KEY_NEXT: 0, KEY_RETRY: INF, KEY_RETRY_INDEX: -1})
	skipped[kind] = 0


func clear() -> void:
	_entries.clear()
	skipped.clear()
	active_kind = ""
	active_index = -1
	active_until = 0.0
	_active_role = Role.HAZARD
	_free_from = -INF
	quiet_kind = ""
	quiet_from = INF
	quiet_until = -INF


## True while a quiet window (a slack's telegraph and effect) holds at `now`.
func is_quiet(now: float) -> bool:
	return now >= quiet_from and now < quiet_until


## Every grid slot skipped so far, all kinds (the log's `events_skipped`).
func skipped_total() -> int:
	var total: int = 0
	for kind: Variant in skipped:
		total += int(skipped[kind])
	return total


func has_kind(kind: String) -> bool:
	for entry: Dictionary in _entries:
		if entry[KEY_KIND] == kind:
			return true
	return false


func is_busy() -> bool:
	return not active_kind.is_empty()


## The level time of the next telegraph of `kind`: its grid time, or a
## pending retry when earlier (INF if unknown).
func next_due(kind: String) -> float:
	for entry: Dictionary in _entries:
		if entry[KEY_KIND] == kind:
			return _pending(entry)
	return INF


## Advances to level time `now`. Ends the event in progress when its time is
## up, skips every slot now past its deferral limit, then starts at most one
## telegraph: the earliest due slot (ties: the kind added first). Returns
## `{"kind": String, "index": int, "due": float}` for a start, else {}.
## A hazard slot due before the end of a quiet window that has begun is
## skipped once its time comes; hazards start only `gap_s` after the window.
func step(now: float, may_start: bool = true) -> Dictionary:
	if is_busy() and now >= active_until:
		_end_active(active_until)
	for entry: Dictionary in _entries:
		if int(entry[KEY_ROLE]) == Role.HAZARD and now >= quiet_from:
			while _due(entry) < quiet_until and _due(entry) <= now:
				_skip_slot(entry)
			if float(entry[KEY_RETRY]) < quiet_until and float(entry[KEY_RETRY]) <= now:
				_drop_retry(entry)
				skipped[entry[KEY_KIND]] = int(skipped[entry[KEY_KIND]]) + 1
		while now > _due(entry) + defer_max_s + 0.000001:
			_skip_slot(entry)
		if now > float(entry[KEY_RETRY]) + defer_max_s + 0.000001:
			_drop_retry(entry)
			skipped[entry[KEY_KIND]] = int(skipped[entry[KEY_KIND]]) + 1
	if is_busy() or not may_start or now < _free_from:
		return {}
	var chosen: Dictionary = {}
	for entry: Dictionary in _entries:
		var due: float = _pending(entry)
		if now < due:
			continue
		var role: int = int(entry[KEY_ROLE])
		if role == Role.HAZARD and now < quiet_until + gap_s:
			continue
		if role == Role.QUIET and now < quiet_until:
			continue
		if chosen.is_empty() or due < _pending(chosen):
			chosen = entry
	if chosen.is_empty():
		return {}
	var index: int
	var due_at: float = _pending(chosen)
	if float(chosen[KEY_RETRY]) < _due(chosen):
		# A retry of a slot that found nothing to do: the grid stays.
		index = int(chosen[KEY_RETRY_INDEX])
	else:
		index = int(chosen[KEY_NEXT])
		chosen[KEY_NEXT] = index + 1
	_drop_retry(chosen)
	var kind: String = chosen[KEY_KIND]
	if int(chosen[KEY_ROLE]) == Role.QUIET:
		# The window holds hazards back; the single slot stays free (5.2).
		quiet_kind = kind
		quiet_from = now
		quiet_until = now + float(chosen[KEY_LENGTH])
		return {"kind": kind, "index": index, "due": due_at}
	active_kind = kind
	active_index = index
	active_until = now + float(chosen[KEY_LENGTH])
	_active_role = int(chosen[KEY_ROLE]) as Role
	return {"kind": active_kind, "index": index, "due": due_at}


## The hazard in progress ends now (blue whale celebration, 5.4); the next
## telegraph waits the gap from `now`. A boon's telegraph and a quiet window
## are never cancelled (m5 5.2): they wait on the frozen level clock.
func cancel_active(now: float) -> void:
	if is_busy() and _active_role == Role.HAZARD:
		_end_active(now)


## The telegraph just started did not happen (the hungry shark found no
## eligible target, 5.2): the scheduler is free again at once, with no gap,
## and the same kind tries again at `now + retry_s` (its grid index kept).
func retry_active(now: float, retry_s: float) -> void:
	if not is_busy():
		return
	for entry: Dictionary in _entries:
		if entry[KEY_KIND] == active_kind:
			entry[KEY_RETRY] = now + maxf(retry_s, 0.001)
			entry[KEY_RETRY_INDEX] = active_index
	active_kind = ""
	active_index = -1


func _end_active(at: float) -> void:
	active_kind = ""
	active_index = -1
	_active_role = Role.HAZARD
	_free_from = at + gap_s


func _skip_slot(entry: Dictionary) -> void:
	entry[KEY_NEXT] = int(entry[KEY_NEXT]) + 1
	skipped[entry[KEY_KIND]] = int(skipped[entry[KEY_KIND]]) + 1


static func _drop_retry(entry: Dictionary) -> void:
	entry[KEY_RETRY] = INF
	entry[KEY_RETRY_INDEX] = -1


## The earlier of the grid time and a pending retry.
static func _pending(entry: Dictionary) -> float:
	return minf(_due(entry), float(entry[KEY_RETRY]))


static func _due(entry: Dictionary) -> float:
	return float(entry[KEY_FIRST]) + float(entry[KEY_NEXT]) * float(entry[KEY_INTERVAL])
