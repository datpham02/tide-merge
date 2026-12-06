class_name PieceQueue
extends RefCounted
## The drop queue (m1-design.md section 4): `queue_depth` pieces ahead, the
## first `opening_sequence` pieces fixed, then independent weighted draws over
## the droppable sizes. Seedable for deterministic tests.
##
## Special pieces (m2-design.md 5.1) are off until the game turns them on with
## `set_specials_enabled` (it passes `specials_enabled` from the data file), so
## a bare queue draws creatures only. When on, a piece that **enters the
## queue** is rolled once: below the three chances it is a special (a negative
## code of `SpecialPieces`) instead of a creature. Never before draw
## `special_first_piece` (the opening is never special), and never right
## behind another special, so the waiting piece and Next are never two
## specials. A piece a Buoy lifts comes back to the front (`push_returned`).
##
## **Level stream** (m3-design.md 2.7): `set_level_stream` gives the queue a
## level's seed, spawn mix and gift pieces. Every `reset()` then restarts the
## random stream from that seed, so each attempt gets the same pieces in the
## same order, specials included. A gift replaces the draw of its piece
## number and uses no random number; the piece just before a gift is never
## rolled special, so Next and the waiting piece stay one special at most. A
## piece a Buoy returns uses no draw, so it never shifts the order. The
## endless game never calls it and stays unseeded (it draws from a randomized
## stream that a reset does not restart).

var _balance: Balance
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _opening: PackedInt32Array = []
var _drawn_count: int = 0
var _sizes: PackedInt32Array = []
var _weights: PackedFloat32Array = []
var _queue: Array[int] = []
var _depth: int = 2
var _specials_enabled: bool = false
## The piece taken last (the waiting piece), for the one-special rule when the
## queue is empty at a draw.
var _last_taken: int = 0
## The front of the queue is a piece a Buoy returned (5.2 rule 5).
var _returned_front: bool = false
## The last `take()` returned a piece a Buoy had lifted.
var _took_returned: bool = false
## Specials drawn since the last reset, by code (for tests and the log).
var specials_drawn: Dictionary = {}
## The creature weights of the endless game (the data file's `drop_weight`s).
var _base_weights: PackedFloat32Array = []
## Level stream (2.7): on, its seed, and its gifts by piece number (1 = the
## first piece to enter the queue) to the special code.
var _level_stream: bool = false
var _level_seed: int = 0
var _gifts: Dictionary = {}


func _init(balance: Balance, seed_value: int = -1) -> void:
	_balance = balance
	_opening = balance.get_int_array("opening_sequence")
	_depth = maxi(1, balance.get_int("queue_depth"))
	for size: int in balance.droppable_sizes():
		_sizes.append(size)
		_weights.append(balance.drop_weight(size))
	_base_weights = _weights.duplicate()
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	reset()


## Turns the special roll on or off for the pieces that enter the queue from
## now on. The game calls it before `reset()` with `specials_enabled`.
func set_specials_enabled(enabled: bool) -> void:
	_specials_enabled = enabled


func specials_enabled() -> bool:
	return _specials_enabled


## Turns on the level stream of m3-design.md 2.7 for the next `reset()` and
## every one after it: `seed_value` restarts the random stream at each reset,
## `weights` (one per droppable size, in order; empty keeps the data file's
## `drop_weight`s) replaces the creature weights, and `gifts` maps a piece
## number to the special code that piece is instead of the draw. The caller
## resets the queue after it.
func set_level_stream(seed_value: int, weights: PackedFloat32Array = PackedFloat32Array(), gifts: Dictionary = {}) -> void:
	_level_stream = true
	_level_seed = seed_value
	if weights.size() == _sizes.size():
		_weights = weights.duplicate()
	else:
		if not weights.is_empty():
			push_error("PieceQueue: %d mix weights for %d droppable sizes; the data file's weights are used" % [weights.size(), _sizes.size()])
		_weights = _base_weights.duplicate()
	_gifts = {}
	for at: Variant in gifts.keys():
		_gifts[int(at)] = int(gifts[at])


## Back to the endless game's queue: the data file's weights, no gifts, and a
## new random stream that a reset does not restart.
func clear_level_stream() -> void:
	_level_stream = false
	_level_seed = 0
	_gifts = {}
	_weights = _base_weights.duplicate()
	_rng.randomize()


## True while the level stream of 2.7 is on.
func is_level_stream() -> bool:
	return _level_stream


## The creature weights in use, one per droppable size.
func weights() -> PackedFloat32Array:
	return _weights


## Starts a new game: the opening sequence first, then random draws. With the
## level stream on, the random stream restarts from the level's seed.
func reset() -> void:
	if _level_stream:
		_rng.seed = _level_seed
	_drawn_count = 0
	_queue.clear()
	_last_taken = 0
	_returned_front = false
	_took_returned = false
	specials_drawn.clear()
	while _queue.size() < _depth:
		_queue.append(draw())


## The upcoming codes: index 0 is the piece the game spawns on the next
## `take()`. Between two takes, index 0 is what the "Next" preview shows. A
## creature is its size; a special is a negative `SpecialPieces` code.
func peek(index: int = 0) -> int:
	if index < 0 or index >= _queue.size():
		return 0
	return _queue[index]


## The code the next `take()` returns (the "Next" preview after a spawn).
func next() -> int:
	return peek(0)


## The code after `next()`.
func after_next() -> int:
	return peek(1)


## Removes the front code from the queue (it becomes the held piece), refills
## the queue to its depth, and returns the code.
func take() -> int:
	var code: int = _queue.pop_front()
	_took_returned = _returned_front
	_returned_front = false
	_last_taken = code
	while _queue.size() < _depth:
		_queue.append(draw())
	return code


## True when the last `take()` gave the piece a Buoy returned.
func took_returned() -> bool:
	return _took_returned


## True while a piece a Buoy returned is at the front of the queue (in Next).
func has_returned() -> bool:
	return _returned_front


## A Buoy lifted a creature of `size` to the top (5.2 rule 3): it goes to the
## front, so Next shows it at once; the piece that was Next moves back one
## place and nothing is lost (the queue refills only below its depth).
func push_returned(size: int) -> void:
	_queue.push_front(size)
	_returned_front = true


## One piece entering the queue: from the opening sequence while it lasts,
## then a level gift at its piece number, then the special roll (when on),
## then a weighted creature draw.
func draw() -> int:
	var code: int
	if _drawn_count < _opening.size():
		code = _opening[_drawn_count]
	elif _gifts.has(_drawn_count + 1):
		code = int(_gifts[_drawn_count + 1])
		specials_drawn[code] = int(specials_drawn.get(code, 0)) + 1
	else:
		code = _roll_special()
		if code == SpecialPieces.NONE:
			code = _sizes[_rng.rand_weighted(_weights)]
	_drawn_count += 1
	return code


## The special roll of 5.1 for the piece entering the queue now (draw number
## `_drawn_count + 1`). Skipped (NONE) when specials are off, before
## `special_first_piece`, or when the piece just ahead of it (the last in the
## queue, or the waiting piece when the queue is empty) is a special.
func _roll_special() -> int:
	if not _specials_enabled:
		return SpecialPieces.NONE
	if _drawn_count + 1 < _balance.get_int("special_first_piece"):
		return SpecialPieces.NONE
	var ahead: int = _queue.back() if not _queue.is_empty() else _last_taken
	if SpecialPieces.is_special(ahead):
		return SpecialPieces.NONE
	# A gift enters right after this piece: it stays a creature (2.7, 5.1).
	if _gifts.has(_drawn_count + 2):
		return SpecialPieces.NONE
	var code: int = SpecialPieces.kind_for_roll(_rng.randf(), _balance)
	if code != SpecialPieces.NONE:
		specials_drawn[code] = int(specials_drawn.get(code, 0)) + 1
	return code


func droppable_sizes() -> PackedInt32Array:
	return _sizes
