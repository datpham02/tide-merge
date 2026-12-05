extends TestCase
## Pool proportions (section 2): the pool fills the width minus the margin
## and every height converts from units to pixels and back.


func test_pool_fills_the_width_minus_the_margin() -> bool:
	var balance: Balance = Balance.load_default()
	# 1080 x 2400: width-limited (at 1080 x 1920 the taller HUD band makes the height the limit).
	var layout: PoolLayout = PoolLayout.new(balance, Vector2(1080, 2400))
	assert_eq(layout.pixels_per_unit, 10.0, "1080 px = 100 + 2 x 4 units")
	assert_eq(layout.left_x, 40.0, "left wall at the margin")
	assert_eq(layout.right_x, 1040.0, "right wall at the margin")
	assert_eq(layout.right_x - layout.left_x, 1000.0, "pool width 100 units")
	assert_eq(layout.wall_top_y, layout.floor_y - 1500.0, "walls 150 units tall")
	assert_eq(layout.drop_y, layout.floor_y - 1600.0, "drop height 160 units")
	assert_eq(layout.height_to_y(115.0), layout.floor_y - 1150.0, "limit line at 115 units")
	assert_eq(layout.y_to_height(layout.floor_y), 0.0, "floor is height zero")
	return true


func test_clamp_keeps_the_piece_inside_the_walls() -> bool:
	var balance: Balance = Balance.load_default()
	var layout: PoolLayout = PoolLayout.new(balance, Vector2(1080, 1920))
	var radius: float = balance.radius_units(5)
	var margin: float = balance.get_float("drop_wall_margin")
	assert_eq(layout.clamp_x(-500.0, radius, margin), layout.left_x + layout.px(radius + margin), "clamped at the left wall")
	assert_eq(layout.clamp_x(5000.0, radius, margin), layout.right_x - layout.px(radius + margin), "clamped at the right wall")
	assert_eq(layout.clamp_x(540.0, radius, margin), 540.0, "centre is free")
	return true


func test_tall_phone_is_width_limited_and_leaves_the_hud_band() -> bool:
	var balance: Balance = Balance.load_default()
	var layout: PoolLayout = PoolLayout.new(balance, Vector2(1080, 2400))
	assert_true(not layout.height_limited, "1080 x 2400 is limited by the width")
	assert_eq(layout.hud_band_px, balance.get_float("hud_band_height") * 10.0, "HUD band in units x 10 px")
	assert_eq(layout.playfield_top_y, layout.drop_y - 120.0, "top margin 12 units above the drop centre")
	assert_true(layout.playfield_top_y >= layout.hud_band_px, "the playfield starts below the HUD band")
	var puffer_top: float = layout.drop_y - layout.px(balance.radius_units(5))
	assert_true(puffer_top >= layout.hud_band_px, "the largest droppable piece clears the HUD band")
	return true


func test_short_viewport_fits_the_height_and_centres_the_pool() -> bool:
	# A 1080 x 1061 desktop window with stretch `expand` shows 1954 x 1920.
	var balance: Balance = Balance.load_default()
	var layout: PoolLayout = PoolLayout.new(balance, Vector2(1954, 1920))
	assert_true(layout.height_limited, "1954 x 1920 is limited by the height")
	var expected: float = 1920.0 / (6.0 + 160.0 + 12.0 + balance.get_float("hud_band_height"))
	assert_true(is_equal_approx(layout.pixels_per_unit, expected), "scale = height / (floor + drop + top + hud)")
	assert_true(layout.pixels_per_unit < 1954.0 / 108.0, "smaller than the width-based scale")
	assert_true(is_equal_approx(layout.centre_x, 977.0), "pool centred horizontally")
	assert_true(is_equal_approx(layout.left_x + layout.right_x, 1954.0), "walls symmetric about the centre")
	assert_true(layout.playfield_top_y >= layout.hud_band_px - 0.001, "the held piece and its margin fit under the HUD band")
	assert_true(layout.height_to_y(balance.get_float("tide_high")) > 0.0, "the highest tide line is on screen")
	assert_true(layout.wall_top_y > 0.0, "the top of the walls is on screen")
	assert_true(is_equal_approx(layout.floor_y, 1920.0 - 6.0 * layout.pixels_per_unit), "floor anchored above the bottom edge")
	return true


func test_tall_viewport_keeps_the_pool_at_the_bottom() -> bool:
	var balance: Balance = Balance.load_default()
	var layout: PoolLayout = PoolLayout.new(balance, Vector2(1080, 2400))
	assert_true(not layout.height_limited, "a 9:20 phone is limited by the width")
	assert_eq(layout.pixels_per_unit, 10.0, "same scale as the base viewport")
	assert_eq(layout.floor_y, 2400.0 - 60.0, "floor anchored above the bottom edge")
	assert_true(layout.playfield_top_y > layout.hud_band_px, "spare height sits between the HUD and the held piece")
	return true


func test_unit_and_pixel_conversions_round_trip() -> bool:
	var balance: Balance = Balance.load_default()
	var layout: PoolLayout = PoolLayout.new(balance, Vector2(1954, 1920))
	assert_true(is_equal_approx(layout.x_to_units(layout.units_to_x(37.5)), 37.5), "x round trip")
	assert_true(is_equal_approx(layout.units_to_x(0.0), layout.left_x), "unit 0 is the left wall")
	assert_true(is_equal_approx(layout.units_to_x(100.0), layout.right_x), "unit 100 is the right wall")
	return true


func test_two_whales_fit_side_by_side() -> bool:
	var balance: Balance = Balance.load_default()
	var pair: float = 4.0 * balance.radius_units(10)
	assert_true(pair < balance.get_float("pool_width"), "two whales (%.1f units) fit in the pool" % pair)
	return true
