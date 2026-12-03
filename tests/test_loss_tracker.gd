extends TestCase
## The loss rule (section 5, acceptance 6): a settled piece over the line
## for 2.0 s ends the game, a falling piece passing the line does not, and
## the warning starts at 0.5 s. Stepped at a fixed 1/60 s, no real time.

const STEP: float = 1.0 / 60.0
const LINE: float = 115.0


func _tracker() -> LossTracker:
	return LossTracker.new(Balance.load_default())


func test_settled_piece_over_the_line_for_two_seconds_ends_the_game() -> bool:
	var tracker: LossTracker = _tracker()
	# Settled (speed 0), dropped long ago (5 s), centre above the line.
	assert_true(tracker.counts(LINE + 1.0, 0.0, 5.0, LINE), "settled piece over the line counts")
	var lost: bool = false
	var frames: int = 0
	while not lost and frames < 200:
		lost = tracker.step(STEP, true)
		frames += 1
	assert_true(lost, "the game is lost")
	assert_true(tracker.game_over, "game_over flag set")
	assert_true(absf(frames * STEP - 2.0) <= STEP, "lost after 2.0 s (%d frames)" % frames)
	return true


func test_falling_piece_passing_the_line_does_not_count() -> bool:
	var tracker: LossTracker = _tracker()
	assert_true(not tracker.counts(LINE + 10.0, 80.0, 0.2, LINE), "fast piece just dropped")
	assert_true(not tracker.counts(LINE + 10.0, 0.0, 0.5, LINE), "slow but dropped under 1.0 s ago")
	assert_true(not tracker.counts(LINE + 10.0, 50.0, 3.0, LINE), "moving piece dropped long ago")
	assert_true(not tracker.counts(LINE - 1.0, 0.0, 5.0, LINE), "settled piece under the line")
	assert_true(tracker.counts(LINE + 0.1, 9.9, 1.0, LINE), "settled at the exempt boundary counts")
	assert_true(tracker.counts(LINE + 0.1, 0.0, -1.0, LINE), "a merge-born piece is never exempt")
	# Feed a falling piece for 3 s: the timer never starts.
	for _frame: int in 180:
		var counted: bool = tracker.counts(LINE + 10.0, 80.0, 0.2, LINE)
		tracker.step(STEP, counted)
	assert_eq(tracker.timer, 0.0, "timer stays at zero")
	assert_true(not tracker.game_over, "no loss")
	return true


func test_warning_from_half_a_second_and_reset() -> bool:
	var tracker: LossTracker = _tracker()
	for _frame: int in 24:  # 0.4 s
		tracker.step(STEP, true)
	assert_true(not tracker.warning_active, "no warning at 0.4 s")
	for _frame: int in 12:  # 0.6 s
		tracker.step(STEP, true)
	assert_true(tracker.warning_active, "warning at 0.6 s")
	tracker.step(STEP, false)
	assert_eq(tracker.timer, 0.0, "timer resets when nothing is over the line")
	assert_true(not tracker.warning_active, "warning stops on reset")
	assert_true(not tracker.game_over, "no loss after reset")
	return true


func test_reset_clears_game_over() -> bool:
	var tracker: LossTracker = _tracker()
	tracker.step(3.0, true)
	assert_true(tracker.game_over, "lost")
	tracker.reset()
	assert_true(not tracker.game_over and tracker.timer == 0.0, "reset for a new game")
	return true
