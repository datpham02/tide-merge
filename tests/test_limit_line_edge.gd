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
