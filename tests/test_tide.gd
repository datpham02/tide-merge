extends TestCase
## The tide line (section 7, acceptance 8): sine between 100 and 130 over
## 45 s, starting at high tide, with the direction for the indicator.

const EPSILON: float = 0.01


func _tide() -> Tide:
	return Tide.new(Balance.load_default())


func test_height_over_time() -> bool:
	var tide: Tide = _tide()
	assert_true(absf(tide.height_at(0.0) - 130.0) < EPSILON, "starts at high tide")
	assert_true(absf(tide.height_at(11.25) - 115.0) < EPSILON, "mean at a quarter period")
	assert_true(absf(tide.height_at(22.5) - 100.0) < EPSILON, "low tide at half period")
	assert_true(absf(tide.height_at(33.75) - 115.0) < EPSILON, "mean at three quarters")
	assert_true(absf(tide.height_at(45.0) - 130.0) < EPSILON, "back to high after one period")
	assert_true(absf(tide.height_at(90.0) - 130.0) < EPSILON, "periodic")
	return true


func test_stays_between_low_and_high() -> bool:
	var tide: Tide = _tide()
	var time: float = 0.0
	while time <= 90.0:
		var height: float = tide.height_at(time)
		assert_true(height >= 100.0 - EPSILON and height <= 130.0 + EPSILON, "height %.2f at %.1f s in range" % [height, time])
		time += 0.5
	return true


func test_direction_and_turns() -> bool:
	var tide: Tide = _tide()
	assert_true(not tide.rising_at(1.0), "falling after high tide")
	assert_true(tide.rising_at(23.0), "rising after low tide")
	assert_true(tide.turned_between(22.4, 22.6), "turns at the bottom")
	assert_true(tide.turned_between(44.9, 45.1), "turns at the top")
	assert_true(not tide.turned_between(5.0, 6.0), "no turn mid-fall")
	assert_eq(tide.phase_at(0.0), 0.0, "phase 0 at start")
	assert_true(absf(tide.phase_at(22.5) - 0.5) < EPSILON, "phase 0.5 at half period")
	return true


func test_first_quarter_period_stays_above_the_base_line() -> bool:
	# Starting at high tide, the line is above the base 115 until the first
	# quarter period (11.25 s) and above the low until half a period.
	var tide: Tide = _tide()
	var time: float = 0.0
	while time < 11.25:
		assert_true(tide.height_at(time) >= 115.0 - EPSILON, "line above 115 at %.1f s" % time)
		time += 0.25
	return true


func test_triangle_curve_option() -> bool:
	var tide: Tide = _tide()
	tide.curve = Tide.CURVE_TRIANGLE
	assert_true(absf(tide.height_at(0.0) - 130.0) < EPSILON, "triangle starts high")
	assert_true(absf(tide.height_at(11.25) - 115.0) < EPSILON, "triangle mean at a quarter")
	assert_true(absf(tide.height_at(22.5) - 100.0) < EPSILON, "triangle low at half")
	return true
