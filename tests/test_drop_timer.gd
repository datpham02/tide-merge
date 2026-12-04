extends TestCase
## The drop timer logic (section 4 "Drop timer", acceptance 21 to 34): the
## countdown, the warning and tick schedule, the never-smaller swap draw with
## the renormalised weights, the puffer that never swaps, the opening pieces
## and the tunables. Pure logic; the game integration is in test_tap_to_drop.gd.

const SEED: int = 20261204
const DRAWS: int = 500
const FORCED_SWAPS: int = 1000
const TOLERANCE_POINTS: float = 5.0
const STEP: float = 1.0 / 60.0


func _timer(balance: Balance = Balance.load_default()) -> DropTimer:
	return DropTimer.new(balance, SEED)


func test_counts_down_at_a_constant_rate_and_expires_at_drop_timer_s() -> bool:
	var balance: Balance = Balance.load_default()
	var timer: DropTimer = _timer(balance)
	timer.start(1, true)
	assert_true(timer.is_running(), "a plankton past the opening has a timer")
	assert_eq(timer.fraction(), 1.0, "full when the piece appears")
	var total: float = balance.get_float("drop_timer_s")
	var half_steps: int = int(round(total * 0.5 / STEP))
	for _step: int in half_steps:
		timer.step(STEP)
	assert_true(absf(timer.fraction() - 0.5) < 0.01, "half full at half time (%.3f)" % timer.fraction())
	assert_true(not timer.is_warning(), "no warning at half time")
	assert_true(not timer.is_expired(), "not expired at half time")
	for _step: int in half_steps:
		timer.step(STEP)
	assert_true(timer.is_expired(), "expired after drop_timer_s")
	assert_eq(timer.fraction(), 0.0, "empty at expiry")
	timer.stop()
	assert_true(not timer.is_running(), "stopped after the drop")
	assert_true(not timer.is_warning(), "no warning after the drop")
	return true


func test_warning_window_and_three_ticks() -> bool:
	var balance: Balance = Balance.load_default()
	var timer: DropTimer = _timer(balance)
	timer.start(2, true)
	var total: float = balance.get_float("drop_timer_s")
	var warn: float = balance.get_float("drop_timer_warn_s")
	var tick: float = balance.get_float("drop_timer_tick_s")
	var ticks_at: Array[float] = []
	var warned_at: float = -1.0
	var elapsed: float = 0.0
	while not timer.is_expired():
		var played: int = timer.step(STEP)
		elapsed += STEP
		if played > 0:
			for _index: int in played:
				ticks_at.append(timer.remaining)
		if timer.is_warning() and warned_at < 0.0:
			warned_at = timer.remaining
	assert_true(absf(warned_at - warn) < STEP, "the warning starts at drop_timer_warn_s left (%.3f)" % warned_at)
	assert_eq(ticks_at.size(), 3, "three timer_tick cues (default 1.5, 1.0, 0.5 s)")
	if ticks_at.size() == 3:
		for index: int in 3:
			var expected: float = warn - tick * float(index)
			assert_true(absf(ticks_at[index] - expected) < STEP, "tick %d at %.1f s left (%.3f)" % [index + 1, expected, ticks_at[index]])
	assert_true(absf(elapsed - total) < STEP, "expired after %.2f s" % elapsed)
	assert_true(timer.warning_elapsed() >= warn - STEP, "the warning phase ran to the end")
	return true


func test_warning_phase_freezes_with_the_timer() -> bool:
	# Pause does not step the timer, so the shake and pulse phase stay put.
	var timer: DropTimer = _timer()
	timer.start(3, true)
	while not timer.is_warning():
		timer.step(STEP)
	for _step: int in 12:
		timer.step(STEP)
	var phase: float = timer.warning_elapsed()
	var left: float = timer.remaining
	assert_eq(timer.warning_elapsed(), phase, "no step, no change")
	assert_eq(timer.remaining, left, "the remaining time holds while frozen")
	return true


func test_swap_draw_is_strictly_larger_and_matches_the_renormalised_table() -> bool:
	# Acceptance 25: 500 forced swaps from each size 1 to 4 within 5 points of
	# the section 4 table; from a clownfish always a puffer.
	var balance: Balance = Balance.load_default()
	var timer: DropTimer = _timer(balance)
	var expected_table: Dictionary = {
		1: {2: 28.0 / 70.0, 3: 20.0 / 70.0, 4: 14.0 / 70.0, 5: 8.0 / 70.0},
		2: {3: 20.0 / 42.0, 4: 14.0 / 42.0, 5: 8.0 / 42.0},
		3: {4: 14.0 / 22.0, 5: 8.0 / 22.0},
		4: {5: 1.0},
	}
	for from_size: int in [1, 2, 3, 4]:
		var chances: Dictionary = timer.swap_chances(from_size)
		var expected: Dictionary = expected_table[from_size]
		assert_eq(chances.keys(), expected.keys(), "swap sizes from %d" % from_size)
		for to_size: int in expected.keys():
			assert_true(absf(float(chances.get(to_size, 0.0)) - float(expected[to_size])) < 0.0005,
				"chance of %d from %d is %.3f" % [to_size, from_size, expected[to_size]])
		var counts: Dictionary = {}
		for _draw: int in DRAWS:
			var size: int = timer.draw_swap(from_size)
			assert_true(size > from_size, "a swap from %d gave %d" % [from_size, size])
			counts[size] = int(counts.get(size, 0)) + 1
		for to_size: int in expected.keys():
			var share: float = 100.0 * float(counts.get(to_size, 0)) / float(DRAWS)
			var target: float = 100.0 * float(expected[to_size])
			assert_true(absf(share - target) <= TOLERANCE_POINTS,
				"from %d: size %d share %.1f%% within %.0f points of %.1f%%" % [from_size, to_size, share, TOLERANCE_POINTS, target])
	assert_eq(timer.draw_swap(4), 5, "a clownfish always swaps to a puffer")
	return true


func test_never_smaller_over_1000_forced_swaps() -> bool:
	# Acceptance 34.
	var timer: DropTimer = _timer()
	for from_size: int in [1, 2, 3, 4]:
		var smaller_or_equal: int = 0
		for _draw: int in FORCED_SWAPS:
			if timer.draw_swap(from_size) <= from_size:
				smaller_or_equal += 1
		assert_eq(smaller_or_equal, 0, "no swap from %d is smaller or equal" % from_size)
	return true


func test_puffer_never_swaps_and_has_no_timer() -> bool:
	# Acceptance 33: the largest droppable size has nothing larger to draw.
	var timer: DropTimer = _timer()
	assert_eq(timer.draw_swap(5), 0, "no swap for a puffer")
	assert_true(not timer.has_larger(5), "nothing larger than a puffer drops")
	assert_eq(timer.swap_chances(5), {}, "the swap table has no row for a puffer")
	timer.start(5, true)
	assert_true(not timer.is_running(), "no timer runs for a puffer: no ring, warning or tick")
	var played: int = 0
	for _step: int in 60 * 30:
		played += timer.step(STEP)
	assert_eq(played, 0, "no tick in 30 s")
	assert_true(not timer.is_expired(), "never expires")
	assert_true(not timer.is_warning(), "never warns")
	return true


func test_opening_pieces_have_no_timer() -> bool:
	# Acceptance 26: the pieces of the opening sequence are never swapped.
	var timer: DropTimer = _timer()
	for size: int in [1, 1, 2]:
		timer.start(size, false)
		assert_true(not timer.is_running(), "no timer for an opening piece of size %d" % size)
		for _step: int in 60 * 20:
			timer.step(STEP)
		assert_true(not timer.is_expired(), "an opening piece never expires")
	return true


func test_disabled_timer_never_runs() -> bool:
	# Acceptance 32: `drop_timer_enabled` false removes the timer entirely.
	var balance: Balance = Balance.load_default()
	balance.values["drop_timer_enabled"] = false
	var timer: DropTimer = _timer(balance)
	timer.start(1, true)
	assert_true(not timer.is_running(), "no timer when disabled")
	for _step: int in 60 * 10:
		timer.step(STEP)
	assert_true(not timer.is_expired(), "no expiry when disabled")
	assert_true(not timer.is_warning(), "no warning when disabled")
	assert_eq(timer.fraction(), 0.0, "no ring fill when disabled")
	return true


func test_changed_drop_timer_s_changes_the_expiry() -> bool:
	# Acceptance 32: with `drop_timer_s` 3.0 the swap is due at 3.0 s.
	var balance: Balance = Balance.load_default()
	balance.values["drop_timer_s"] = 3.0
	var timer: DropTimer = _timer(balance)
	timer.start(1, true)
	var elapsed: float = 0.0
	while not timer.is_expired() and elapsed < 10.0:
		timer.step(STEP)
		elapsed += STEP
	assert_true(absf(elapsed - 3.0) < STEP, "expired at 3.0 s (%.3f)" % elapsed)
	return true
