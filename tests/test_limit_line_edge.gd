extends TestCase
## SOU-260: the limit line has a thin dark edge under every dash, so it reads on the light painted scenes
## (Shallows, Sandbar, Kelp Reef) as on the dark ones. Its place, dash rhythm, red and warning are unchanged.


func _line() -> LimitLineView:
	var balance: Balance = Balance.load_default()
	var view: LimitLineView = LimitLineView.new()
	tree().root.add_child(view)
	view.setup(PoolLayout.new(balance, Vector2(1080.0, 1920.0)), balance)
	view.set_height(balance.get_float("limit_line_height"))
	return view


func test_the_limit_line_is_drawn_with_its_edge() -> bool:
	assert_true(LimitLineView.EDGE_WIDTH > 0.0 and LimitLineView.EDGE_WIDTH <= 3.0, "a thin edge")
	var edge: Color = LimitLineView.EDGE_COLOUR
	assert_true(edge.v < 0.4 and edge.a >= 0.7, "a dark, nearly opaque backing")
	assert_true(edge.r > edge.g and edge.r > edge.b, "a deep red, so the line stays red")
	assert_eq(LimitLineView.LINE_COLOUR, Color("#FF5C5C"), "the red is unchanged")
	assert_eq(LimitLineView.LINE_WIDTH, 6.0, "the dash is unchanged")
	var view: LimitLineView = _line()
	view.queue_redraw()
	await tree().process_frame
	await tree().process_frame
	var dashes: int = LimitLineView.dash_spans(view._layout.left_x, view._layout.right_x).size()
	assert_true(dashes > 10, "dashes across the pool")
	assert_eq(view.edges_drawn(), dashes, "every dash is drawn over its edge")
	# The warning keeps its pulse and its edge.
	view.set_warning(true)
	view._process(0.1)
	await tree().process_frame
	assert_true(view.line_colour() != LimitLineView.LINE_COLOUR, "the warning still pulses the line")
	assert_eq(view.edges_drawn(), dashes, "the warning line keeps its edge")
	view.queue_free()
	await tree().process_frame
	return true


## SOU-260 (Board Operator, performance): the dashes and their edges are rects of one white atlas (edges first,
## then dashes), so they batch; no line or circle is drawn per dash. The atlas capsules keep the look: the dash
## 6 px high with round caps, the edge 2 px around it.
func test_the_limit_line_uses_the_batched_atlas_path() -> bool:
	var view: LimitLineView = _line()
	view.queue_redraw()
	await tree().process_frame
	await tree().process_frame
	var spans: Array[Vector2] = LimitLineView.dash_spans(view._layout.left_x, view._layout.right_x)
	var dots: int = 0
	for span: Vector2 in spans:
		if span.y - span.x <= LimitLineView.LINE_WIDTH:
			dots += 1
	# Per dash: left cap, middle, right cap (a dot has no middle); twice (edge, dash).
	assert_eq(view.atlas_rects_drawn(), 2 * (3 * spans.size() - dots), "every dash and edge is atlas rects")
	assert_eq(view.unbatched_dash_draws(), 0, "no line or circle per dash")
	var atlas: Image = LimitLineView.dash_atlas().get_image()
	var edge: Rect2 = LimitLineView.atlas_row(true)
	var dash: Rect2 = LimitLineView.atlas_row(false)
	assert_eq(edge.size.y, LimitLineView.LINE_WIDTH + LimitLineView.EDGE_WIDTH * 2.0, "the edge capsule is 10 px high")
	assert_eq(dash.size.y, LimitLineView.LINE_WIDTH, "the dash capsule is 6 px high")
	for row: Rect2 in [edge, dash]:
		var centre: Vector2i = Vector2i(roundi(row.get_center().x), roundi(row.get_center().y))
		assert_eq(atlas.get_pixelv(centre).a, 1.0, "the capsule is opaque inside")
		assert_true(atlas.get_pixelv(Vector2i(row.position)).a < 0.5, "and round at its corners (round caps)")
		assert_eq(atlas.get_pixelv(Vector2i(row.position) - Vector2i.ONE).a, 0.0, "with a transparent margin")
		assert_eq(atlas.get_pixelv(centre).r, 1.0, "white, so the tint is the colour")
	# The warning still pulses through the tint and keeps the same path.
	view.set_warning(true)
	view._process(0.1)
	await tree().process_frame
	assert_eq(view.atlas_rects_drawn(), 2 * (3 * spans.size() - dots), "the warning line is batched too")
	view.queue_free()
	await tree().process_frame
	return true
