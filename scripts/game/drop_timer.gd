class_name DropTimer
extends RefCounted
## The drop timer (m1-design.md section 4, "Drop timer"): the countdown on the
## waiting piece, its warning window with the `timer_tick` schedule, and the
## swap draw that replaces a piece left waiting too long with a strictly
## larger size from the drop pool, weights renormalised over the larger sizes.
## Pure logic, no nodes: the game steps it in play time only (so Pause, the
## celebration and the sink freeze it) and the ring view reads it. Every
## number is read from `data/balance.json` on each `start()`, so a changed
## file changes the behaviour (acceptance 32). Seedable for deterministic tests.

## Below this (seconds, or fraction of a tick) two times are treated as equal.
const TICK_EPSILON: float = 0.0001

var enabled: bool = true
## Seconds a waiting piece may wait (`drop_timer_s`).
var total: float = 0.0
## Warning window at the end (`drop_timer_warn_s`).
var warn_s: float = 0.0
## Interval of the `timer_tick` sound inside the warning (`drop_timer_tick_s`).
var tick_s: float = 0.0
## Time left for the current piece.
var remaining: float = 0.0
## Size of the piece the timer runs for (0 when idle).
var size: int = 0

var _balance: Balance
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _running: bool = false
var _ticks_played: int = 0


func _init(balance: Balance, seed_value: int = -1) -> void:
	_balance = balance
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	_read_tunables()


func _read_tunables() -> void:
	enabled = _balance.get_bool("drop_timer_enabled")
	total = maxf(0.0, _balance.get_float("drop_timer_s"))
	warn_s = clampf(_balance.get_float("drop_timer_warn_s"), 0.0, total)
	tick_s = maxf(0.0, _balance.get_float("drop_timer_tick_s"))


## A waiting piece of `piece_size` appeared. The timer runs only when it is
## enabled, the piece is past the opening sequence (`counts`) and a larger
## droppable size exists: a puffer gets no timer at all, because a swap can
## never make it bigger and the design shows no ring or warning for it.
## A special piece (`piece_size` below 1, m2-design.md 5.1) has no timer
## either: no ring, no warning, no tick and no swap, however long it waits.
func start(piece_size: int, counts: bool) -> void:
	_read_tunables()
	size = piece_size
	remaining = total
	_ticks_played = 0
	_running = enabled and counts and total > 0.0 and piece_size >= 1 and has_larger(piece_size)


## The piece was dropped, swapped away, sunk or cleared: nothing waits.
func stop() -> void:
	_running = false
	size = 0
	remaining = 0.0
	_ticks_played = 0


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
## `tick_s` after it while time is left (1.5, 1.0 and 0.5 s by default).
func step(delta: float) -> int:
	if not _running:
		return 0
	remaining = maxf(0.0, remaining - delta)
	if remaining <= TICK_EPSILON:
		# Summed frame deltas may stop a hair above zero; treat that as zero.
		remaining = 0.0
	var due: int = _ticks_due()
	var play: int = due - _ticks_played
	_ticks_played = due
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


## Droppable sizes strictly larger than `piece_size`, in order. None for a
## special piece (`piece_size` below 1): it has no size, so nothing is larger.
func larger_sizes(piece_size: int) -> PackedInt32Array:
	var result: PackedInt32Array = []
	if piece_size < 1:
		return result
	for candidate: int in _balance.droppable_sizes():
		if candidate > piece_size and _balance.drop_weight(candidate) > 0.0:
			result.append(candidate)
	return result


func has_larger(piece_size: int) -> bool:
	return larger_sizes(piece_size).size() > 0


## The chance of each larger size on a swap from `piece_size`: its drop
## weight over the sum of the weights of the larger sizes (section 4 table).
## Empty for the largest droppable size.
func swap_chances(piece_size: int) -> Dictionary:
	var result: Dictionary = {}
	var sizes: PackedInt32Array = larger_sizes(piece_size)
	var total_weight: float = 0.0
	for candidate: int in sizes:
		total_weight += _balance.drop_weight(candidate)
	for candidate: int in sizes:
		result[candidate] = _balance.drop_weight(candidate) / total_weight
	return result


## One swap draw: a size strictly larger than `piece_size`, or 0 when none
## exists (the puffer does not swap) or the piece is a special (it has no
## size; the swap draws from the drop pool's sizes only).
func draw_swap(piece_size: int) -> int:
	if piece_size < 1:
		return 0
	var sizes: PackedInt32Array = larger_sizes(piece_size)
	if sizes.is_empty():
		return 0
	var weights: PackedFloat32Array = []
	for candidate: int in sizes:
		weights.append(_balance.drop_weight(candidate))
	return sizes[_rng.rand_weighted(weights)]
