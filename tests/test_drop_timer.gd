extends TestCase
## The drop timer logic (section 4 "Drop timer", revision 6; acceptance 21
## to 34 with the flag on, 51 with the shipped data): the countdown, the
## warning and tick schedule, the puffer that has a timer like every size,
## the opening pieces and specials with none, the resume minimum, the
## per-mode/per-level override of section 4.1 and the tunables. Pure logic;
## the game integration is in test_auto_drop.gd and test_tap_to_drop.gd.

const STEP: float = 1.0 / 60.0
const TIMER_ON: Dictionary = {"drop_timer_enabled": true}


## A timer with the flag on, the way a mode or level turns it on (4.1).
func _timer(balance: Balance = Balance.load_default()) -> DropTimer:
	var timer: DropTimer = DropTimer.new(balance)
	assert_eq(timer.set_overrides(TIMER_ON), "", "the override is accepted")
	return timer


func test_shipped_data_has_the_timer_off_for_every_size() -> bool:
	# Acceptance 51: with `data/balance.json` as shipped nothing runs, for any
	# size, the puffer included, however long the piece waits.
	var timer: DropTimer = DropTimer.new(Balance.load_default())
	assert_true(not timer.enabled, "the timer is off in the shipped data")
	for size: int in [1, 2, 3, 4, 5]:
		timer.start(size, true)
		assert_true(not timer.is_running(), "no timer for size %d" % size)
		var played: int = 0
		for _step: int in 60 * 60:
			played += timer.step(STEP)
		assert_eq(played, 0, "no tick in 60 s for size %d" % size)
		assert_true(not timer.is_expired(), "never expires for size %d" % size)
		assert_true(not timer.is_warning(), "never warns for size %d" % size)
		assert_eq(timer.fraction(), 0.0, "no ring fill for size %d" % size)
	return true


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


func test_warning_window_and_three_ticks_for_every_size() -> bool:
	# Acceptance 23 and 33: the same warning for sizes 1 to 5, the puffer too.
	var balance: Balance = Balance.load_default()
	var total: float = balance.get_float("drop_timer_s")
	var warn: float = balance.get_float("drop_timer_warn_s")
	var tick: float = balance.get_float("drop_timer_tick_s")
	for size: int in [1, 2, 3, 4, 5]:
		var timer: DropTimer = _timer(balance)
		timer.start(size, true)
		assert_true(timer.is_running(), "size %d has a timer" % size)
		var ticks_at: Array[float] = []
		var warned_at: float = -1.0
		var elapsed: float = 0.0
		while not timer.is_expired() and elapsed < total + 1.0:
			var played: int = timer.step(STEP)
			elapsed += STEP
			for _index: int in played:
				ticks_at.append(timer.remaining)
			if timer.is_warning() and warned_at < 0.0:
				warned_at = timer.remaining
		assert_true(absf(warned_at - warn) < STEP, "size %d: the warning starts at drop_timer_warn_s left (%.3f)" % [size, warned_at])
		assert_eq(ticks_at.size(), 3, "size %d: three timer_tick cues" % size)
		if ticks_at.size() == 3:
			for index: int in 3:
				var expected: float = warn - tick * float(index)
				assert_true(absf(ticks_at[index] - expected) < STEP, "size %d: tick %d at %.1f s left (%.3f)" % [size, index + 1, expected, ticks_at[index]])
		assert_true(absf(elapsed - total) < STEP, "size %d expired after %.2f s" % [size, elapsed])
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


func test_resume_gives_at_least_auto_drop_resume_min_s_and_never_repeats_a_tick() -> bool:
	# Acceptance 27: 2.0 s left stays 2.0 s; 0.1 s left becomes 1.0 s; the
	# ticks of 1.5, 1.0 and 0.5 s that already sounded do not sound again.
	var balance: Balance = Balance.load_default()
	var resume_min: float = balance.get_float("auto_drop_resume_min_s")
	var timer: DropTimer = _timer(balance)
	timer.start(2, true)
	while timer.remaining > 2.0 + STEP * 0.5:
		timer.step(STEP)
	var left: float = timer.remaining
	timer.resume()
	assert_eq(timer.remaining, left, "more than the minimum left: unchanged")
	var ticks: int = 0
	while timer.remaining > 0.1 + STEP * 0.5:
		ticks += timer.step(STEP)
	assert_eq(ticks, 3, "three ticks before 0.1 s left")
	timer.resume()
	assert_true(absf(timer.remaining - resume_min) < 0.0001, "0.1 s left becomes auto_drop_resume_min_s (%.3f)" % timer.remaining)
	assert_true(absf(timer.fraction() - resume_min / balance.get_float("drop_timer_s")) < 0.001, "the ring jumps to the new fill")
	var elapsed: float = 0.0
	while not timer.is_expired() and elapsed < 5.0:
		ticks += timer.step(STEP)
		elapsed += STEP
	assert_eq(ticks, 3, "no tick repeated after the lift")
	assert_true(absf(elapsed - resume_min) < STEP * 1.5, "expired %.3f s after the resume" % elapsed)
	return true


func test_resume_minimum_zero_continues_from_the_exact_time() -> bool:
	# Acceptance 32: `auto_drop_resume_min_s` = 0 gives the old behaviour.
	var balance: Balance = Balance.load_default()
	balance.values["auto_drop_resume_min_s"] = 0.0
	var timer: DropTimer = _timer(balance)
	timer.start(1, true)
	while timer.remaining > 0.1:
		timer.step(STEP)
	var left: float = timer.remaining
	timer.resume()
	assert_eq(timer.remaining, left, "no lift with a minimum of 0")
	return true


func test_resume_does_nothing_without_a_running_timer() -> bool:
	var timer: DropTimer = DropTimer.new(Balance.load_default())
	timer.start(1, true)
	timer.resume()
	assert_true(not timer.is_running(), "still off")
	assert_eq(timer.remaining, timer.total, "nothing lifted")
	return true


func test_puffer_has_a_timer_like_every_size() -> bool:
	# Acceptance 33 (revision 6): no exemption for the largest droppable size.
	var timer: DropTimer = _timer()
	timer.start(5, true)
	assert_true(timer.is_running(), "a puffer past the opening has a timer")
	var elapsed: float = 0.0
	while not timer.is_expired() and elapsed < 10.0:
		timer.step(STEP)
		elapsed += STEP
	assert_true(timer.is_expired(), "a puffer's timer expires")
	return true


func test_opening_pieces_and_specials_have_no_timer() -> bool:
	# Acceptance 26 and m2-design AC-34, with the flag on.
	var timer: DropTimer = _timer()
	for size: int in [1, 1, 2]:
		timer.start(size, false)
		assert_true(not timer.is_running(), "no timer for an opening piece of size %d" % size)
		for _step: int in 60 * 20:
			timer.step(STEP)
		assert_true(not timer.is_expired(), "an opening piece never expires")
	for code: int in [0, -1, -2, -3]:
		timer.start(code, true)
		assert_true(not timer.is_running(), "no timer for a special (code %d)" % code)
	return true


func test_disabled_timer_never_runs() -> bool:
	# Acceptance 32: `drop_timer_enabled` false removes the timer entirely,
	# also when the data file had turned it on.
	var balance: Balance = Balance.load_default()
	balance.values["drop_timer_enabled"] = true
	var timer: DropTimer = DropTimer.new(balance)
	timer.start(1, true)
	assert_true(timer.is_running(), "on in the data file: runs")
	balance.values["drop_timer_enabled"] = false
	timer.start(1, true)
	assert_true(not timer.is_running(), "no timer when disabled")
	for _step: int in 60 * 10:
		timer.step(STEP)
	assert_true(not timer.is_expired(), "no expiry when disabled")
	assert_true(not timer.is_warning(), "no warning when disabled")
	assert_eq(timer.fraction(), 0.0, "no ring fill when disabled")
	return true


func test_changed_drop_timer_s_changes_the_expiry() -> bool:
	# Acceptance 32: with `drop_timer_s` 3.0 the auto-drop is due at 3.0 s.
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


func test_level_override_turns_the_timer_on_and_sets_its_length() -> bool:
	# Section 4.1: a mode or level overrides `drop_timer_enabled` and
	# optionally `drop_timer_s`; no override is the data file (timer off).
	var timer: DropTimer = DropTimer.new(Balance.load_default())
	assert_eq(timer.set_overrides({"drop_timer_enabled": true, "drop_timer_s": 4.0}), "", "a valid level override")
	timer.start(1, true)
	assert_true(timer.is_running(), "the level turned the timer on")
	assert_eq(timer.total, 4.0, "the level's drop_timer_s")
	var elapsed: float = 0.0
	while not timer.is_expired() and elapsed < 10.0:
		timer.step(STEP)
		elapsed += STEP
	assert_true(absf(elapsed - 4.0) < STEP, "expired at the level's 4.0 s (%.3f)" % elapsed)
	assert_eq(timer.set_overrides({}), "", "back to the normal game")
	timer.start(1, true)
	assert_true(not timer.is_running(), "the next normal game has no timer")
	return true


func test_level_override_data_check_rejects_bad_values() -> bool:
	# Section 4.1: a level's drop_timer_s must be greater than
	# drop_timer_warn_s and auto_drop_resume_min_s; only the two keys exist.
	var timer: DropTimer = DropTimer.new(Balance.load_default())
	assert_eq(timer.set_overrides(TIMER_ON), "", "the flag alone is valid")
	assert_true(not timer.set_overrides({"drop_timer_enabled": true, "drop_timer_s": 1.5}).is_empty(), "not above drop_timer_warn_s")
	assert_true(not timer.set_overrides({"drop_timer_enabled": true, "drop_timer_s": 0.5}).is_empty(), "not above auto_drop_resume_min_s")
	assert_true(not timer.set_overrides({"drop_timer_warn_s": 1.0}).is_empty(), "no other key")
	assert_true(not timer.set_overrides({"drop_timer_enabled": 1}).is_empty(), "the flag is a bool")
	assert_eq(timer.get_overrides(), TIMER_ON, "a rejected override leaves the previous one")
	return true
