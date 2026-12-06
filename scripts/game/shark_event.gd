class_name SharkEvent
extends RefCounted
## The hungry shark of a level (m3-design.md 5.2 and 5.4; SOU-164): a visitor,
## not the size-9 Shark creature. A visit is a 3.0 s warning (the silhouette
## glides in from the entry wall and a marker sits on the target), a 0.35 s
## bite (the target is gulped) and a 0.6 s leave. A target gone before the
## bite makes the visit **denied**: the shark arrives, finds nothing, leaves.
##
## Pure logic on the level clock, like `CurrentField`: the game starts a visit
## when its `EventScheduler` says so, steps this in play only (so Pause, the
## celebrations and the sinks freeze the warning), removes the piece on
## `shark_bit`, and cancels a visit with `cancel()` (the blue whale
## celebration, the goal, a fail, Restart, leaving the level). Nothing here
## locks input, physics, the drop timer or the loss rule. No visuals: the
## silhouette, the marker and the cues listen to the signals.

## The warning starts: `target` is marked, the shark enters from `side`
## (-1 the left wall, +1 the right wall), the bite comes in `seconds`.
signal shark_warning(target: Piece, side: int, seconds: float)
## The bite: the game removes `target` now (no score, no coins, no combo, no
## meter, no book count). `at` is its centre in the world.
signal shark_bit(target: Piece, at: Vector2)
## The target was gone at the bite: nothing is removed. `at` is where it was
## last seen.
signal shark_denied(at: Vector2)
## The shark swims out (after the bite or the denied arrival).
signal shark_leaving(side: int)
## The visit is over by itself.
signal shark_left
## A visit in progress was cut short (with no bite).
signal shark_cancelled

enum Phase { IDLE, WARNING, BITE, LEAVE }

## The scheduler's kind for a visit.
const KIND: String = "shark"
## The entry walls (the shark swims toward the other one).
const SIDE_LEFT: int = -1
const SIDE_RIGHT: int = 1

var warn_s: float = 3.0
var bite_s: float = 0.35
var leave_s: float = 0.6
var retry_s: float = 6.0
var target_max_size: int = 4

var enabled: bool = false
var interval_s: float = 0.0
var first_s: float = 0.0

var phase: Phase = Phase.IDLE
## The entry wall of the visit in progress (or the last one).
var side: int = SIDE_LEFT
## Level seconds into the current phase.
var phase_time: float = 0.0
## The visit in progress was denied (decided at the bite).
var was_denied: bool = false
## Where the target was last seen (world), for the shark and a denied shrug.
var last_position: Vector2 = Vector2.ZERO
## This attempt's visits that started, bites, denied visits, and the
## scheduler slots that found no eligible piece (the playtest log, 11.1).
var visits: int = 0
var bites: int = 0
var denied: int = 0
var no_target: int = 0

## `func(piece: Piece) -> bool`: true while the game has claimed `piece` for a
## merge this step (it is about to go). Unbound: never claimed.
var is_claimed: Callable = Callable()

## The marked piece, kept as a Variant so a freed one is checked, not used.
var _target: Variant = null
var _default_first_s: float = 20.0


func _init(balance: Balance) -> void:
	warn_s = balance.get_float("shark_warn_s")
	bite_s = balance.get_float("shark_bite_s")
	leave_s = balance.get_float("shark_leave_s")
	retry_s = balance.get_float("shark_retry_s")
	target_max_size = balance.get_int("shark_target_max_size")
	_default_first_s = balance.get_float("shark_first_delay_s")


## Sets the level's `shark` (null or absent: no shark, the endless game).
## `{"interval_s", "first_s" (default `shark_first_delay_s`)}`. Resets.
func configure(data: Variant) -> void:
	reset()
	enabled = false
	interval_s = 0.0
	first_s = 0.0
	if data is not Dictionary:
		return
	var row: Dictionary = data
	interval_s = float(row.get("interval_s", 0.0))
	first_s = float(row.get("first_s", _default_first_s))
	enabled = interval_s > 0.0


## At rest with no signal and the counters at 0 (a new attempt).
func reset() -> void:
	phase = Phase.IDLE
	side = SIDE_LEFT
	phase_time = 0.0
	was_denied = false
	last_position = Vector2.ZERO
	visits = 0
	bites = 0
	denied = 0
	no_target = 0
	_target = null


## Registers the visits on `scheduler`: visit k's warning starts at
## `first_s` + k × `interval_s` of level time and holds the scheduler for
## the warning, the bite and the leave.
func schedule_on(scheduler: EventScheduler) -> void:
	if enabled:
		scheduler.add(KIND, first_s, interval_s, visit_length())


## The whole visit in level seconds (warning + bite + leave).
func visit_length() -> float:
	return warn_s + bite_s + leave_s


## The entry wall of the next visit: left first, then alternating.
func next_side() -> int:
	return SIDE_LEFT if visits % 2 == 0 else SIDE_RIGHT


## The scheduler started a visit: picks the target among `pieces` (the pool
## pieces) and starts the warning. With no eligible piece no visit starts
## and this returns false (the game then asks the scheduler to retry).
func start_visit(pieces: Array[Piece]) -> bool:
	if not enabled:
		return false
	var entry: int = next_side()
	var target: Piece = pick_target(pieces, entry)
	if target == null:
		no_target += 1
		return false
	visits += 1
	side = entry
	phase = Phase.WARNING
	phase_time = 0.0
	was_denied = false
	_target = target
	last_position = target.position
	shark_warning.emit(target, side, warn_s)
	return true


## The target rule (5.2): among the eligible pieces, the one whose centre is
## nearest to the entry wall `entry` (-1 left: the smallest x; +1 right: the
## largest x); ties: the lower piece (the larger y), then the lower id.
## Null when none is eligible.
func pick_target(pieces: Array[Piece], entry: int) -> Piece:
	var best: Piece = null
	for piece: Piece in pieces:
		if not is_eligible(piece):
			continue
		if best == null or _before(piece, best, entry):
			best = piece
	return best


## True when `a` goes before `b`: nearer the entry wall (the left wall: a
## smaller x; the right wall: a larger x), then lower, then the lower id.
static func _before(a: Piece, b: Piece, entry: int) -> bool:
	var a_key: float = a.position.x * float(-entry)
	var b_key: float = b.position.x * float(-entry)
	if not is_equal_approx(a_key, b_key):
		return a_key < b_key
	if not is_equal_approx(a.position.y, b.position.y):
		return a.position.y > b.position.y
	return a.get_instance_id() < b.get_instance_id()


## Eligible (5.2): a creature of size 1 to `shark_target_max_size` in the
## pool that has made its first contact, is not lifted, not in a merge, not
## going away. Immune: every special, the waiting piece (Next is not a piece
## yet), size 5 and more, a falling piece.
func is_eligible(piece: Variant) -> bool:
	if not _is_live(piece):
		return false
	var candidate: Piece = piece
	return candidate.has_landed and candidate.size >= 1 and candidate.size <= target_max_size


## The piece is still a piece the shark may take: a free creature in the pool
## (not special, waiting, lifted, fading, frozen by a retire or claimed by a
## merge) and still small enough.
func _is_live(piece: Variant) -> bool:
	if piece == null or not is_instance_valid(piece) or not (piece is Piece):
		return false
	var candidate: Piece = piece
	if not candidate.is_free_creature() or candidate.freeze or candidate.buoy_target != null:
		return false
	if not candidate.is_inside_tree() or candidate.size > target_max_size:
		return false
	if is_claimed.is_valid() and bool(is_claimed.call(candidate)):
		return false
	return true


## The marked piece while it is still there and still a target (null after
## the bite, when it went, or with no visit).
func target() -> Piece:
	if phase == Phase.WARNING and _is_live(_target):
		return _target as Piece
	return null


## True while a target is marked (the marker shows).
func has_target() -> bool:
	return target() != null


## Advances by `delta` seconds of level time. The bite is decided when the
## warning's time is up, so it comes after the taps, the power-ups, the goal
## check and the loss check of this frame (5.4 frame order).
func step(delta: float) -> void:
	if phase == Phase.IDLE:
		return
	phase_time += delta
	match phase:
		Phase.WARNING:
			var marked: Piece = target()
			if marked != null:
				last_position = marked.position
			if phase_time >= warn_s:
				_bite(phase_time - warn_s)
		Phase.BITE:
			if phase_time >= bite_s:
				_start_leave(phase_time - bite_s)
		Phase.LEAVE:
			if phase_time >= leave_s:
				phase = Phase.IDLE
				phase_time = 0.0
				_target = null
				shark_left.emit()


func _bite(over: float) -> void:
	var marked: Piece = target()
	phase = Phase.BITE
	phase_time = over
	_target = null
	if marked != null:
		last_position = marked.position
		bites += 1
		was_denied = false
		shark_bit.emit(marked, last_position)
	else:
		denied += 1
		was_denied = true
		shark_denied.emit(last_position)
	if phase == Phase.BITE and phase_time >= bite_s:
		_start_leave(phase_time - bite_s)


func _start_leave(over: float) -> void:
	phase = Phase.LEAVE
	phase_time = over
	shark_leaving.emit(side)
	if phase_time >= leave_s:
		phase = Phase.IDLE
		phase_time = 0.0
		shark_left.emit()


## Cuts a visit in progress (with `shark_cancelled`); the target stays.
## Returns true when something was cut.
func cancel() -> bool:
	var was_on: bool = phase != Phase.IDLE
	phase = Phase.IDLE
	phase_time = 0.0
	_target = null
	if was_on:
		shark_cancelled.emit()
	return was_on


func is_visiting() -> bool:
	return phase != Phase.IDLE


func is_warning() -> bool:
	return phase == Phase.WARNING
