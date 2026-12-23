extends TestCase
## Integration tests: the game scene under real physics, headless. Pieces are
## placed or tapped through the pointer API, physics ticks run, and merges,
## score, drops and the Next preview are asserted on the live scene. No
## wall-clock waits: every wait is a bounded number of physics ticks. The tap
## to drop rules themselves are in test_tap_to_drop.gd.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
## Physics ticks allowed for a fall from the drop height or a merge.
const MAX_FRAMES: int = 400
const SHRIMP_ONLY: Array[int] = [2]
const PLANKTON_AND_SHRIMP: Array[int] = [1, 2]


## Sizes of the pieces in the pool (the held piece excluded), sorted.
func _pool_sizes(game: Node2D) -> Array[int]:
	var result: Array[int] = []
	for piece: Piece in game._pool_pieces():
		result.append(piece.size)
	result.sort()
	return result


func _boot_game() -> Node2D:
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	var packed: PackedScene = load(GAME_SCENE) as PackedScene
	var game: Node2D = packed.instantiate() as Node2D
	tree().root.add_child(game)
	await step_physics(2)
	return game


func _shut_down(game: Node2D) -> void:
	await step_physics(2)
	tree().root.remove_child(game)
	game.free()


## Waits until `condition` holds or MAX_FRAMES passed; returns the tick count.
func _wait_until(condition: Callable) -> int:
	var frames: int = 0
	while frames < MAX_FRAMES and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


## One tap at `x` in viewport coordinates: touch-down drops, the lift follows.
func _drop_at(game: Node2D, x: float) -> void:
	var y: float = game.layout.drop_y
	game.pointer_pressed(Vector2(x, y))
	game.pointer_released()


func test_two_equal_pieces_in_contact_merge_under_physics() -> bool:
	# One plankton rests on the floor; a second one falls onto it off-centre.
	var game: Node2D = await _boot_game()
	var layout: PoolLayout = game.layout
	var radius: float = layout.px(game.balance.radius_units(1))
	var floor_centre: float = layout.floor_y - radius
	game._create_pool_piece(1, Vector2(layout.centre_x, floor_centre), Vector2.ZERO)
	game._create_pool_piece(1, Vector2(layout.centre_x + radius * 0.5, floor_centre - radius * 4.0), Vector2.ZERO)
	var frames: int = await _wait_until(func() -> bool: return _pool_sizes(game) == SHRIMP_ONLY)
	assert_eq(_pool_sizes(game), SHRIMP_ONLY, "two plankton in contact became one shrimp (after %d ticks)" % frames)
	assert_eq(game.score.score, game.balance.score_for(2), "the merge scored the shrimp value")
	assert_eq(game.merges, 1, "one merge counted")
	await _shut_down(game)
	return true


func test_different_sizes_in_contact_do_not_merge() -> bool:
	var game: Node2D = await _boot_game()
	var layout: PoolLayout = game.layout
	var radius: float = layout.px(game.balance.radius_units(1))
	game._create_pool_piece(1, Vector2(layout.centre_x, layout.floor_y - radius), Vector2.ZERO)
	game._create_pool_piece(2, Vector2(layout.centre_x + radius * 0.5, layout.floor_y - radius * 5.0), Vector2.ZERO)
	await step_physics(120)
	assert_eq(_pool_sizes(game), PLANKTON_AND_SHRIMP, "a plankton and a shrimp stay as they are")
	assert_eq(game.score.score, 0, "no score without a merge")
	await _shut_down(game)
	return true


func test_dropped_pieces_merge_and_next_follows_the_queue() -> bool:
	# The real path: waiting piece, tap, fall, land, next piece, tap beside
	# the first, contact, merge. Also the Next preview (section 4).
	var game: Node2D = await _boot_game()
	var layout: PoolLayout = game.layout
	var previews: Array[int] = []
	var on_next: Callable = func(size: int) -> void: previews.append(size)
	GameEvents.next_changed.connect(on_next)
	assert_not_null(game._held, "a piece is held at the start")
	assert_eq(game._held.size, 1, "opening sequence: the first piece is a plankton")
	assert_eq(game.queue.next(), 1, "opening sequence: the second piece is a plankton")
	assert_eq(game._hud.next_preview.get_child_count(), 1, "the HUD draws the Next preview from the start")
	assert_eq(game._hud.preview_size(), 1, "the preview shows the second piece, a plankton")

	var first: Piece = game._held
	_drop_at(game, layout.centre_x)
	assert_eq(game._held, null, "the tap dropped the waiting piece")
	assert_true(not first.is_held, "the dropped piece is in the pool")
	var fall: int = await _wait_until(func() -> bool: return first.has_landed)
	assert_true(first.has_landed, "the first piece landed within %d ticks" % fall)
	await _wait_until(func() -> bool: return game._held != null)
	assert_not_null(game._held, "the next piece appeared after the landing")
	assert_eq(game._held.size, 1, "the second held piece is a plankton")
	assert_eq(previews.size(), 1, "next_changed fired once for the second spawn")
	if previews.size() == 1:
		assert_eq(previews[0], game.queue.next(), "next_changed carries the piece after the held one")
		assert_eq(previews[0], 2, "opening sequence: the third piece is a shrimp")
	assert_eq(game._hud.preview_size(), 2, "the preview now shows the shrimp")

	_drop_at(game, layout.centre_x + layout.px(3.0))
	var frames: int = await _wait_until(func() -> bool: return _pool_sizes(game) == SHRIMP_ONLY)
	assert_eq(_pool_sizes(game), SHRIMP_ONLY, "the two dropped plankton merged into a shrimp (after %d ticks)" % frames)
	assert_eq(game.score.score, game.balance.score_for(2), "score after the merge")
	assert_eq(game._hud.score_label.text, "Score %d" % game.balance.score_for(2), "the HUD shows the score")
	GameEvents.next_changed.disconnect(on_next)
	await _shut_down(game)
	return true


func test_tap_during_cooldown_drops_when_the_piece_appears() -> bool:
	# Section 4: a tap during the cooldown is kept and the next piece drops
	# at the tapped x as soon as it appears (`drop_buffer_release`).
	var game: Node2D = await _boot_game()
	var layout: PoolLayout = game.layout
	var target_x: float = layout.centre_x - layout.px(20.0)
	_drop_at(game, layout.centre_x)
	await step_physics(1)
	assert_eq(game._held, null, "the cooldown is running: nothing waits")
	_drop_at(game, target_x)
	assert_true(game._drop_queued, "the tap during the cooldown is kept")
	var cooldown_ticks: int = int(ceil(game.balance.get_float("drop_cooldown_max") * physics_hz())) + 2
	await step_physics(cooldown_ticks)
	var dropped: Array[Piece] = game._pool_pieces()
	assert_eq(dropped.size(), 2, "both taps produced a dropped piece")
	assert_eq(game._held, null, "the kept tap dropped the piece at once; the cooldown runs again")
	assert_true(not game._drop_queued, "the kept tap was consumed")
	for piece: Piece in dropped:
		assert_true(piece.dropped_at >= 0.0, "each piece was dropped, not placed")
	if dropped.size() == 2:
		var second: Piece = dropped[1]
		assert_true(is_equal_approx(second.position.x, game._clamp_piece_x(target_x, second)), "the kept tap dropped at its x")
	await _shut_down(game)
	return true


func test_touch_down_during_whale_celebration_never_drops() -> bool:
	var game: Node2D = await _boot_game()
	var held: Piece = game._held
	game.state = game.State.CELEBRATING
	game.pointer_pressed(Vector2(game.layout.centre_x, game.layout.drop_y))
	game.state = game.State.PLAYING
	assert_eq(game._held, held, "a touch-down while input was locked does not drop")
	game.pointer_released()
	assert_eq(game._held, held, "and the lift after the resume does not drop either")
	assert_true(held.is_held, "the piece still waits")
	assert_true(not game._drop_queued, "and nothing is kept")
	await _shut_down(game)
	return true


func test_resizing_the_viewport_keeps_the_pile_in_pool_units() -> bool:
	var game: Node2D = await _boot_game()
	var old_layout: PoolLayout = game.layout
	var radius: float = old_layout.px(game.balance.radius_units(3))
	var piece: Piece = game._create_pool_piece(3, Vector2(old_layout.centre_x, old_layout.floor_y - radius), Vector2.ZERO)
	await step_physics(2)
	var height_before: float = piece.centre_height(old_layout)
	# A narrower window: relayout for the base 1080 x 1920 viewport.
	game.relayout(Vector2(1080, 1920))
	var layout: PoolLayout = game.layout
	assert_true(not is_equal_approx(layout.pixels_per_unit, old_layout.pixels_per_unit), "the scale changed")
	assert_true(is_equal_approx(piece.radius_px, layout.px(game.balance.radius_units(3))), "the collider follows the new scale")
	assert_true(is_equal_approx(piece.circle_shape.radius, piece.radius_px), "the circle shape was resized")
	assert_true(absf(piece.centre_height(layout) - height_before) < 0.5, "the piece keeps its height in pool units")
	assert_true(is_equal_approx(game._held.position.y, layout.drop_y), "the waiting piece sits at the new drop height")
	assert_true(is_equal_approx(game._held.position.x, layout.centre_x), "the waiting piece stays at the top centre")
	await _shut_down(game)
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
