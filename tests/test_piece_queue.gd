extends TestCase
## The drop queue (section 4): opening sequence 1, 1, 2 and the weights over
## 500 draws within 5 points (acceptance 3 and 4). Seeded, so deterministic.

const SEED: int = 20261203
const DRAWS: int = 500
const TOLERANCE_POINTS: float = 5.0


func test_opening_sequence() -> bool:
	var balance: Balance = Balance.load_default()
	for seed_value: int in [1, 2, 3]:
		var queue: PieceQueue = PieceQueue.new(balance, seed_value)
		assert_eq(queue.next(), 1, "first spawn is plankton (seed %d)" % seed_value)
		assert_eq(queue.after_next(), 1, "second spawn is plankton (seed %d)" % seed_value)
		assert_eq(queue.take(), 1, "first drop plankton")
		assert_eq(queue.next(), 1, "Next preview after the first spawn: plankton")
		assert_eq(queue.take(), 1, "second drop plankton")
		assert_eq(queue.next(), 2, "Next preview after the second spawn: shrimp")
		assert_eq(queue.take(), 2, "third drop shrimp")
	return true


func test_reset_restores_the_opening() -> bool:
	var queue: PieceQueue = PieceQueue.new(Balance.load_default(), SEED)
	for _index: int in 10:
		queue.take()
	queue.reset()
	assert_eq([queue.take(), queue.take(), queue.take()], [1, 1, 2], "opening after reset")
	return true


func test_only_droppable_sizes_appear() -> bool:
	var queue: PieceQueue = PieceQueue.new(Balance.load_default(), SEED)
	for _index: int in DRAWS:
		var size: int = queue.take()
		if size < 1 or size > 5:
			failures += 1
			push_error("  size %d is not droppable" % size)
			return true
	return true


func test_drop_weights_over_500_draws() -> bool:
	var balance: Balance = Balance.load_default()
	var queue: PieceQueue = PieceQueue.new(balance, SEED)
	# Skip the fixed opening so only random draws are counted.
	for _index: int in balance.get_int_array("opening_sequence").size():
		queue.take()
	var counts: Dictionary = {}
	for _index: int in DRAWS:
		var size: int = queue.take()
		counts[size] = int(counts.get(size, 0)) + 1
	var total_weight: float = 0.0
	for size: int in balance.droppable_sizes():
		total_weight += balance.drop_weight(size)
	for size: int in balance.droppable_sizes():
		var expected_share: float = 100.0 * balance.drop_weight(size) / total_weight
		var observed_share: float = 100.0 * float(counts.get(size, 0)) / float(DRAWS)
		assert_true(absf(observed_share - expected_share) <= TOLERANCE_POINTS,
			"size %d share %.1f%% within %.0f points of %.1f%%" % [size, observed_share, TOLERANCE_POINTS, expected_share])
	return true
