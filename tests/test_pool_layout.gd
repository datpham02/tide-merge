extends TestCase
## Pool proportions (section 2): the pool fills the width minus the margin
## and every height converts from units to pixels and back.


func test_pool_fills_the_width_minus_the_margin() -> bool:
	var balance: Balance = Balance.load_default()
	var layout: PoolLayout = PoolLayout.new(balance, Vector2(1080, 1920))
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


func test_two_whales_fit_side_by_side() -> bool:
	var balance: Balance = Balance.load_default()
	var pair: float = 4.0 * balance.radius_units(10)
	assert_true(pair < balance.get_float("pool_width"), "two whales (%.1f units) fit in the pool" % pair)
	return true
