class_name PieceQueue
extends RefCounted
## The drop queue (m1-design.md section 4): `queue_depth` sizes ahead, the
## first `opening_sequence` pieces fixed, then independent weighted draws over
## the droppable sizes. Seedable for deterministic tests.

var _balance: Balance
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _opening: PackedInt32Array = []
var _drawn_count: int = 0
var _sizes: PackedInt32Array = []
var _weights: PackedFloat32Array = []
var _queue: Array[int] = []
var _depth: int = 2


func _init(balance: Balance, seed_value: int = -1) -> void:
	_balance = balance
	_opening = balance.get_int_array("opening_sequence")
	_depth = maxi(1, balance.get_int("queue_depth"))
	for size: int in balance.droppable_sizes():
		_sizes.append(size)
		_weights.append(balance.drop_weight(size))
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	reset()


## Starts a new game: the opening sequence first, then random draws.
func reset() -> void:
	_drawn_count = 0
	_queue.clear()
	while _queue.size() < _depth:
		_queue.append(draw())


## The upcoming sizes: index 0 is the piece the game spawns on the next
## `take()`. Between two takes, index 0 is what the "Next" preview shows.
func peek(index: int = 0) -> int:
	if index < 0 or index >= _queue.size():
		return 0
	return _queue[index]


## The size the next `take()` returns (the "Next" preview after a spawn).
func next() -> int:
	return peek(0)


## The size after `next()`.
func after_next() -> int:
	return peek(1)


## Removes the front size from the queue (it becomes the held piece), refills
## the queue, and returns the size.
func take() -> int:
	var size: int = _queue.pop_front()
	_queue.append(draw())
	return size


## One size from the opening sequence while it lasts, then a weighted draw.
func draw() -> int:
	var size: int
	if _drawn_count < _opening.size():
		size = _opening[_drawn_count]
	else:
		size = _sizes[_rng.rand_weighted(_weights)]
	_drawn_count += 1
	return size


func droppable_sizes() -> PackedInt32Array:
	return _sizes
