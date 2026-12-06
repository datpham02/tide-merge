class_name EventScheduler
extends RefCounted
## The level event scheduler (m3-design.md 5.4), shared by the Ocean Current
## (section 4) and, later, the hungry shark (5.2). It runs on the level clock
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

## A grid slot of an event: one dictionary per kind.
const KEY_KIND: String = "kind"
const KEY_FIRST: String = "first"
const KEY_INTERVAL: String = "interval"
const KEY_LENGTH: String = "length"
const KEY_NEXT: String = "next"

var gap_s: float = 1.0
var defer_max_s: float = 6.0

## The kind in progress ("" when none), its grid index, and the level time
## it ends at.
var active_kind: String = ""
var active_index: int = -1
var active_until: float = 0.0
## Grid slots skipped (past `defer_max_s`), by kind, for tests and the log.
var skipped: Dictionary = {}

var _entries: Array[Dictionary] = []
## No telegraph starts before this level time (the end of the last event
## plus the gap).
var _free_from: float = -INF


func _init(balance: Balance = null) -> void:
	if balance != null:
		gap_s = balance.get_float("event_gap_s")
		defer_max_s = balance.get_float("event_defer_max_s")


## Adds an event kind: its first telegraph at `first_s` of level time, then
## one every `interval_s`; each event lasts `length_s` from its telegraph's
## start to its end (warning plus the event itself).
func add(kind: String, first_s: float, interval_s: float, length_s: float) -> void:
	_entries.append({KEY_KIND: kind, KEY_FIRST: first_s, KEY_INTERVAL: maxf(interval_s, 0.001), KEY_LENGTH: length_s, KEY_NEXT: 0})
	skipped[kind] = 0


func clear() -> void:
	_entries.clear()
	skipped.clear()
	active_kind = ""
	active_index = -1
	active_until = 0.0
	_free_from = -INF


func has_kind(kind: String) -> bool:
	for entry: Dictionary in _entries:
		if entry[KEY_KIND] == kind:
			return true
	return false


func is_busy() -> bool:
	return not active_kind.is_empty()


## The grid time of the next telegraph of `kind` (INF if unknown).
func next_due(kind: String) -> float:
	for entry: Dictionary in _entries:
		if entry[KEY_KIND] == kind:
			return _due(entry)
	return INF


## Advances to level time `now`. Ends the event in progress when its time is
## up, skips every slot now past its deferral limit, then starts at most one
## telegraph: the earliest due slot (ties: the kind added first). Returns
## `{"kind": String, "index": int, "due": float}` for a start, else {}.
func step(now: float, may_start: bool = true) -> Dictionary:
	if is_busy() and now >= active_until:
		_end_active(active_until)
	for entry: Dictionary in _entries:
		while now > _due(entry) + defer_max_s + 0.000001:
			entry[KEY_NEXT] = int(entry[KEY_NEXT]) + 1
			skipped[entry[KEY_KIND]] = int(skipped[entry[KEY_KIND]]) + 1
	if is_busy() or not may_start or now < _free_from:
		return {}
	var chosen: Dictionary = {}
	for entry: Dictionary in _entries:
		var due: float = _due(entry)
		if now < due:
			continue
		if chosen.is_empty() or due < _due(chosen):
			chosen = entry
	if chosen.is_empty():
		return {}
	var index: int = int(chosen[KEY_NEXT])
	var due_at: float = _due(chosen)
	chosen[KEY_NEXT] = index + 1
	active_kind = chosen[KEY_KIND]
	active_index = index
	active_until = now + float(chosen[KEY_LENGTH])
	return {"kind": active_kind, "index": index, "due": due_at}


## The event in progress ends now (blue whale celebration, 5.4); the next
## telegraph waits the gap from `now`.
func cancel_active(now: float) -> void:
	if is_busy():
		_end_active(now)


func _end_active(at: float) -> void:
	active_kind = ""
	active_index = -1
	_free_from = at + gap_s


static func _due(entry: Dictionary) -> float:
	return float(entry[KEY_FIRST]) + float(entry[KEY_NEXT]) * float(entry[KEY_INTERVAL])
