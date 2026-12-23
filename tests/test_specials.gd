extends TestCase
## Special pieces (m2-design.md section 5; acceptance AC-33 to AC-40, AC-44,
## AC-52 and AC-53): the queue roll and its limits, the Buoy lift and hop, the
## Pearl merge, the Jellyfish shelf, and what the specials do not do. The roll
## runs on a seeded queue; the pieces run on the game scene under real
## physics, headless. Every wait is a bounded number of physics ticks; the
## best score and the playtest log go to test files.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const SEED: int = 20261205
const MAX_FRAMES: int = 400
const VARIANTS: Array[String] = [
	SettingsStore.VARIANT_NONE, SettingsStore.VARIANT_TILT,
	SettingsStore.VARIANT_TIDE, SettingsStore.VARIANT_BOTH,
]

## Per-run test files (SOU-168): every checkout shares one `user://` folder.
var LOG_PATH: String = unique_user_path("test_specials_log.csv")
var BEST_PATH: String = unique_user_path("test_specials_best.cfg")


# --- Helpers -----------------------------------------------------------------

func _ticks(seconds: float) -> int:
	return int(ceil(seconds * physics_hz()))


func _boot_game(variant: String = SettingsStore.VARIANT_NONE) -> Node2D:
	SettingsStore.shared().set_variant(variant)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	tree().root.add_child(game)
	game.playtest_log = PlaytestLog.new(LOG_PATH)
	game.score.path = BEST_PATH
	await step_physics(2)
	game.sound.reset_counts()
	return game


## The sideways force of the Tilt twist: in Tilt and Both the right tilt
## button is held (Buttons mode); in the other variants the same force is set
## on the pool directly, so every variant sees it.
func _push_sideways(game: Node2D, variant: String) -> void:
	if variant == SettingsStore.VARIANT_TILT or variant == SettingsStore.VARIANT_BOTH:
		Input.action_press(HudScreen.ACTION_TILT_RIGHT)
	else:
		game._set_lateral(game.balance.get_float("tilt_max_lateral_g"))


func _shut_down(game: Node2D) -> void:
	Input.action_release(HudScreen.ACTION_TILT_RIGHT)
	game._set_lateral(0.0)
	await step_physics(2)
	tree().root.remove_child(game)
	game.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	for path: String in [LOG_PATH, BEST_PATH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _wait_until(condition: Callable, limit: int = MAX_FRAMES) -> int:
	var frames: int = 0
	while frames < limit and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


func _radius_px(game: Node2D, code: int) -> float:
	if SpecialPieces.is_special(code):
		return game.layout.px(SpecialPieces.radius_units(code, game.balance))
	return game.layout.px(game.balance.radius_units(code))


## A piece of `code` resting on the floor at pool x `x` (pixels).
func _on_floor(game: Node2D, code: int, x: float) -> Piece:
	return game._create_pool_piece(code, Vector2(x, game.layout.floor_y - _radius_px(game, code)), Vector2.ZERO)


## A piece of `code` just above `below` (a gap of `gap_units`), so it falls on it.
func _above(game: Node2D, code: int, below: Piece, gap_units: float = 1.0) -> Piece:
	var y: float = below.position.y - below.radius_px - _radius_px(game, code) - game.layout.px(gap_units)
	return game._create_pool_piece(code, Vector2(below.position.x, y), Vector2.ZERO)


## A piece of `code` at height `height` (pool units, centre above the floor).
func _at_height(game: Node2D, code: int, x: float, height: float) -> Piece:
	return game._create_pool_piece(code, Vector2(x, game.layout.height_to_y(height)), Vector2.ZERO)


## Untyped on purpose: a freed piece cannot be passed as a `Piece`.
func _gone(piece: Variant) -> bool:
	return not is_instance_valid(piece) or (piece as Node).is_queued_for_deletion()


func _alive(piece: Variant) -> bool:
	return not _gone(piece)


## A Buoy clipped straight onto `target` (the clip itself is tested under
## physics in test_buoy_clips_onto_a_crab_rises_and_hops_to_the_queue).
func _clip(game: Node2D, target: Piece) -> Piece:
	var buoy: Piece = _above(game, SpecialPieces.BUOY, target, 0.0)
	game._clip_buoy(buoy, target)
	return buoy


## Specials among `count` pieces entering a seeded queue (opening included).
func _roll(count: int, seed_value: int, enabled: bool = true) -> Dictionary:
	var balance: Balance = Balance.load_default()
	var queue: PieceQueue = PieceQueue.new(balance, seed_value)
	queue.set_specials_enabled(enabled)
	queue.reset()
	var codes: Array[int] = []
	for _index: int in count:
		codes.append(queue.take())
	return { "codes": codes, "queue": queue }


# --- 5.1: the roll and the queue ---------------------------------------------

func test_roll_thresholds_follow_the_three_chances() -> bool:
	var balance: Balance = Balance.load_default()
	var buoy: float = balance.get_float("buoy_chance")
	var pearl: float = balance.get_float("pearl_chance")
	var jelly: float = balance.get_float("jellyfish_chance")
	assert_eq(SpecialPieces.kind_for_roll(0.0, balance), SpecialPieces.BUOY, "0 is a Buoy")
	assert_eq(SpecialPieces.kind_for_roll(buoy - 0.0001, balance), SpecialPieces.BUOY, "just below buoy_chance is a Buoy")
	assert_eq(SpecialPieces.kind_for_roll(buoy, balance), SpecialPieces.PEARL, "buoy_chance is a Pearl")
	assert_eq(SpecialPieces.kind_for_roll(buoy + pearl - 0.0001, balance), SpecialPieces.PEARL, "just below 0.06 is a Pearl")
	assert_eq(SpecialPieces.kind_for_roll(buoy + pearl, balance), SpecialPieces.JELLYFISH, "0.06 is a Jellyfish")
	assert_eq(SpecialPieces.kind_for_roll(buoy + pearl + jelly - 0.0001, balance), SpecialPieces.JELLYFISH, "just below 0.09 is a Jellyfish")
	assert_eq(SpecialPieces.kind_for_roll(buoy + pearl + jelly, balance), SpecialPieces.NONE, "0.09 and above is a normal piece")
	assert_eq(SpecialPieces.kind_for_roll(0.999, balance), SpecialPieces.NONE, "a high roll is a normal piece")
	return true


func test_about_9_percent_of_1000_pieces_are_specials() -> bool:
	# AC-33: between 7 % and 11 % of the pieces entering the queue.
	var codes: Array[int] = _roll(1000, SEED)["codes"]
	var specials: int = 0
	for code: int in codes:
		if SpecialPieces.is_special(code):
			specials += 1
	var share: float = 100.0 * float(specials) / float(codes.size())
	assert_true(share >= 7.0 and share <= 11.0, "%.1f %% of 1,000 pieces are specials (7 to 11 %%)" % share)
	return true


func test_specials_split_about_4_2_3() -> bool:
	# AC-33: the three kinds in the ratio of their chances, over many draws.
	var balance: Balance = Balance.load_default()
	var queue: PieceQueue = _roll(20000, SEED + 1)["queue"]
	var total: int = 0
	for code: int in SpecialPieces.KINDS:
		total += int(queue.specials_drawn.get(code, 0))
	var chance_sum: float = 0.0
	for code: int in SpecialPieces.KINDS:
		chance_sum += SpecialPieces.chance(code, balance)
	for code: int in SpecialPieces.KINDS:
		var expected: float = 100.0 * SpecialPieces.chance(code, balance) / chance_sum
		var observed: float = 100.0 * float(queue.specials_drawn.get(code, 0)) / float(maxi(total, 1))
		assert_true(absf(observed - expected) <= 4.0, "%s share of the specials %.1f %% is within 4 points of %.1f %%" % [SpecialPieces.display_name(code), observed, expected])
	return true


func test_never_in_the_opening_and_the_first_special_can_be_piece_4() -> bool:
	var balance: Balance = Balance.load_default()
	var first: int = balance.get_int("special_first_piece")
	var opening: PackedInt32Array = balance.get_int_array("opening_sequence")
	var seen_at_first: bool = false
	for seed_value: int in 300:
		var codes: Array[int] = _roll(first + 2, seed_value)["codes"]
		for index: int in first - 1:
			if SpecialPieces.is_special(codes[index]):
				assert_true(false, "seed %d: piece %d is a special" % [seed_value, index + 1])
		for index: int in opening.size():
			assert_eq(codes[index], opening[index], "seed %d: opening piece %d unchanged" % [seed_value, index + 1])
		if SpecialPieces.is_special(codes[first - 1]):
			seen_at_first = true
	assert_true(seen_at_first, "piece %d (special_first_piece) can be a special" % first)
	return true


func test_never_two_specials_among_the_waiting_piece_and_next() -> bool:
	var balance: Balance = Balance.load_default()
	var queue: PieceQueue = PieceQueue.new(balance, SEED + 2)
	queue.set_specials_enabled(true)
	queue.reset()
	var specials: int = 0
	for index: int in 5000:
		var waiting: int = queue.take()
		if SpecialPieces.is_special(waiting):
			specials += 1
		if SpecialPieces.is_special(waiting) and SpecialPieces.is_special(queue.next()):
			assert_true(false, "take %d: the waiting piece and Next are both specials" % index)
			break
		# A Buoy's return now and then must not break the rule either.
		if index % 97 == 0:
			queue.push_returned(2)
	assert_true(specials > 300, "specials were drawn (%d)" % specials)
	return true


func test_specials_off_draws_none() -> bool:
	# AC-33: with `specials_enabled` false there are none; a bare queue is off.
	var codes: Array[int] = _roll(2000, SEED, false)["codes"]
	var bare: PieceQueue = PieceQueue.new(Balance.load_default(), SEED)
	var any: bool = false
	for code: int in codes:
		any = any or SpecialPieces.is_special(code)
	for _index: int in 2000:
		any = any or SpecialPieces.is_special(bare.take())
	assert_true(not any, "no special with the roll off")
	var game: Node2D = await _boot_game()
	assert_true(game.queue.specials_enabled(), "the game turns specials on from the data file")
	game.balance.values["specials_enabled"] = false
	game.restart()
	assert_true(not game.queue.specials_enabled(), "specials_enabled false in the data turns them off at the next game")
	game.balance.values["specials_enabled"] = true
	await _shut_down(game)
	return true


func test_a_buoy_return_goes_to_the_front_and_nothing_is_lost() -> bool:
	var queue: PieceQueue = PieceQueue.new(Balance.load_default(), SEED)
	queue.take()
	var old_next: int = queue.next()
	var old_after: int = queue.after_next()
	queue.push_returned(4)
	assert_eq(queue.next(), 4, "the returned piece is Next at once")
	assert_eq(queue.peek(1), old_next, "the old Next moved back one place")
	assert_true(queue.has_returned(), "a returned piece is in Next")
	assert_eq(queue.take(), 4, "it is the next waiting piece")
	assert_true(queue.took_returned(), "the take knows it was returned")
	assert_true(not queue.has_returned(), "nothing returned is left in the queue")
	assert_eq(queue.take(), old_next, "then the old Next")
	assert_true(not queue.took_returned(), "which was not returned")
	assert_eq(queue.take(), old_after, "then the piece after it; nothing was dropped from the queue")
	return true


# --- 5.1: a waiting special --------------------------------------------------

## Makes the next waiting piece `code`, past the opening, and spawns it.
func _wait_with(game: Node2D, code: int) -> Piece:
	game.queue._queue[0] = code
	game._spawned = 5
	game.pointer_pressed(Vector2(game.layout.centre_x, game.layout.drop_y))
	game.pointer_released()
	await _wait_until(func() -> bool: return game._held != null)
	return game._held


func test_a_waiting_special_has_no_drop_timer() -> bool:
	# AC-34: no ring, no warning, no tick and no auto-drop, however long it
	# waits, with the timer on (QA's flag; the shipped data has it off).
	var game: Node2D = await _boot_game()
	game.balance.values["drop_timer_enabled"] = true
	# The test forces each special itself. The live queue's own roll is off,
	# so the pieces between them are never a random special: `_wait_with`
	# drops whatever waits, and a random Jellyfish there was counted too
	# (the "expected 1, got 2" flake). The queue has drawn only opening
	# pieces so far, and those are never special.
	game.queue.set_specials_enabled(false)
	for code: int in SpecialPieces.KINDS:
		var held: Piece = await _wait_with(game, code)
		assert_eq(held.special, code, "%s waits" % SpecialPieces.display_name(code))
		assert_true(not game.drop_timer.is_running(), "%s: no drop timer" % SpecialPieces.display_name(code))
		game.sound.reset_counts()
		for _second: int in 20:
			game._update_drop_timer(1.0)
		await step_physics(_ticks(0.5))
		assert_eq(game._held, held, "%s: still the same waiting piece after 20 s" % SpecialPieces.display_name(code))
		assert_eq(game.auto_drops, 0, "%s: no auto-drop" % SpecialPieces.display_name(code))
		assert_eq(game.sound.count(SoundStub.CUE_TIMER_TICK), 0, "%s: no tick" % SpecialPieces.display_name(code))
		assert_eq(held.visual.shake_offset(), 0.0, "%s: no warning shake" % SpecialPieces.display_name(code))
		assert_true(not game._timer_ring.is_shown(), "%s: no ring" % SpecialPieces.display_name(code))
		# Drop it at the far left: clamped with its own radius, exempt like any drop.
		var largest: int = game.score.largest_size
		game.pointer_pressed(Vector2(0.0, game.layout.drop_y))
		game.pointer_released()
		assert_true(not held.is_held, "%s: the tap dropped it" % SpecialPieces.display_name(code))
		assert_true(is_equal_approx(held.position.x, game.layout.clamp_x(0.0, held.radius_units, game.balance.get_float("drop_wall_margin"))), "%s: clamped with its own radius" % SpecialPieces.display_name(code))
		assert_true(is_equal_approx(held.dropped_at, game.play_time), "%s: drop_exempt_time starts at the drop" % SpecialPieces.display_name(code))
		assert_eq(int(game.specials_dropped.get(code, 0)), 1, "%s: counted as entering the pool" % SpecialPieces.display_name(code))
		assert_eq(game.score.largest_size, largest, "%s: never the largest creature" % SpecialPieces.display_name(code))
		await _wait_until(func() -> bool: return game._held != null)
	await _shut_down(game)
	return true


# --- 5.2: Buoy -----------------------------------------------------------------

func test_buoy_clips_onto_a_crab_rises_and_hops_to_the_queue() -> bool:
	# AC-35 and AC-37; with the timer on (QA's flag) the returned piece has it.
	var game: Node2D = await _boot_game()
	game.balance.values["drop_timer_enabled"] = true
	var layout: PoolLayout = game.layout
	var crab: Piece = _on_floor(game, 3, layout.centre_x)
	var shrimp_x: float = layout.centre_x - crab.radius_px - _radius_px(game, 2) - 1.0
	var shrimp: Piece = _on_floor(game, 2, shrimp_x)
	await step_physics(20)
	var buoy: Piece = _above(game, SpecialPieces.BUOY, crab)
	await _wait_until(func() -> bool: return buoy.buoy_target != null or buoy.is_fading)
	assert_eq(buoy.buoy_target, crab, "the Buoy clipped onto the crab")
	assert_true(crab.is_lifted, "the crab is lifted")
	assert_eq(crab.collision_layer, 0, "the lifted crab passes through every piece")
	assert_true(game._loss_excluded(crab) and game._loss_excluded(buoy), "neither counts for the loss rule")
	assert_true(not crab.is_free_creature(), "a lifted piece cannot merge or be targeted")
	var old_next: int = game.queue.next()
	var crab_x: float = crab.position.x
	var shrimp_before: float = shrimp.position.x
	game.sound.reset_counts()
	var h0: float = crab.centre_height(layout)
	await step_physics(30)
	var speed: float = (crab.centre_height(layout) - h0) / (30.0 / float(physics_hz()))
	var rise: float = game.balance.get_float("buoy_rise_speed")
	assert_true(absf(speed - rise) <= 1.0, "it rises at %.1f units/s (buoy_rise_speed %.0f)" % [speed, rise])
	var straight: bool = true
	var loss_quiet: bool = true
	var line: float = game.line_height
	var frames: int = 0
	while frames < MAX_FRAMES and _alive(crab) and crab.is_lifted:
		straight = straight and is_equal_approx(crab.position.x, crab_x)
		if crab.centre_height(layout) > line:
			loss_quiet = loss_quiet and is_zero_approx(game.loss.timer)
		await step_physics(1)
		frames += 1
	assert_true(straight, "it rose straight up")
	assert_true(loss_quiet, "high over the line it never started the loss timer (AC-37)")
	assert_true(_gone(crab), "the crab left the pool at the top")
	assert_true(_gone(buoy) or buoy.is_fading, "the Buoy popped")
	assert_eq(game.queue.next(), 3, "the crab is the next waiting piece")
	assert_eq(game.queue.peek(1), old_next, "the old Next moved back one place")
	assert_eq(game._hud.preview_size(), 3, "the Next preview shows the crab at once")
	assert_eq(game.buoy_returns, 1, "one return")
	assert_eq(game.sound.count(SoundStub.CUE_DROP_SWAP), 1 if game.settings.sound else 0, "drop_swap played once")
	assert_true(absf(shrimp.position.x - shrimp_before) < 1.0, "the shrimp beside the crab was not pushed sideways")
	# The returned crab waits like a normal piece, with its drop timer.
	game._spawned = 5
	game.pointer_pressed(Vector2(layout.centre_x + layout.px(20.0), layout.drop_y))
	game.pointer_released()
	await _wait_until(func() -> bool: return game._held != null)
	assert_eq(game._held.size, 3, "the crab waits")
	assert_true(game._held.is_returned, "as the returned piece")
	assert_true(game.drop_timer.is_running(), "with its drop timer")
	await _shut_down(game)
	return true


func test_buoy_lets_go_on_a_large_creature_a_special_or_the_floor() -> bool:
	# AC-36, first sentence. A wall contact does nothing.
	var partners: Array[int] = [6, 9, SpecialPieces.PEARL, SpecialPieces.JELLYFISH]
	for code: int in partners:
		var game: Node2D = await _boot_game()
		var partner: Piece = _on_floor(game, code, game.layout.centre_x)
		await step_physics(20)
		var buoy: Piece = _above(game, SpecialPieces.BUOY, partner)
		await _wait_until(func() -> bool: return buoy.is_fading or buoy.buoy_target != null)
		var label: String = SpecialPieces.display_name(code) if SpecialPieces.is_special(code) else "size %d" % code
		assert_true(buoy.is_fading, "on a %s the Buoy lets go" % label)
		assert_true(buoy.buoy_target == null and not partner.is_lifted, "on a %s nothing is lifted" % label)
		await step_physics(_ticks(SpecialPieces.BUOY_FADE_S + 0.1))
		assert_true(_gone(buoy), "on a %s it is removed after its fade" % label)
		assert_true(_alive(partner), "the %s stays" % label)
		await _shut_down(game)
	# Two Buoys in the air (a Buoy on the floor would let go before the other
	# arrives): the upper one catches the lower one and both let go up there.
	var pair_game: Node2D = await _boot_game()
	var lower: Piece = _at_height(pair_game, SpecialPieces.BUOY, pair_game.layout.centre_x, 80.0)
	var upper: Piece = _above(pair_game, SpecialPieces.BUOY, lower, 0.5)
	upper.linear_velocity = Vector2(0.0, pair_game.layout.px(60.0))
	await _wait_until(func() -> bool: return upper.is_fading or upper.buoy_target != null)
	assert_true(upper.is_fading and lower.is_fading, "a Buoy on another Buoy: both let go")
	assert_true(upper.centre_height(pair_game.layout) > 40.0, "before either reached the floor")
	await _shut_down(pair_game)
	var floor_game: Node2D = await _boot_game()
	var layout: PoolLayout = floor_game.layout
	var radius: float = _radius_px(floor_game, SpecialPieces.BUOY)
	# Against the left wall, high up: the wall contact does nothing.
	var buoy_on_wall: Piece = floor_game._create_pool_piece(SpecialPieces.BUOY, Vector2(layout.left_x + radius - 2.0, layout.height_to_y(40.0)), Vector2.ZERO)
	await _wait_until(func() -> bool: return buoy_on_wall.has_landed)
	await step_physics(2)
	assert_true(buoy_on_wall.has_landed and buoy_on_wall.centre_height(layout) > 20.0, "it touched the wall high up")
	assert_true(not buoy_on_wall.is_fading, "a wall contact does nothing")
	await _wait_until(func() -> bool: return buoy_on_wall.is_fading)
	assert_true(buoy_on_wall.is_fading, "it slid down and let go on the floor")
	await _shut_down(floor_game)
	return true


func test_a_second_returned_piece_falls_back_at_the_top() -> bool:
	# AC-36, second sentence (5.2 rule 5).
	var game: Node2D = await _boot_game()
	game.queue.push_returned(2)
	var next_before: int = game.queue.next()
	var plankton: Piece = _at_height(game, 1, game.layout.centre_x, game.balance.get_float("buoy_float_height") - 3.0)
	var buoy: Piece = _clip(game, plankton)
	assert_true(plankton.is_lifted, "lifted")
	await _wait_until(func() -> bool: return not plankton.is_lifted)
	assert_true(_alive(plankton), "the piece stays in the pool")
	assert_true(not plankton.is_lifted and not plankton.freeze, "it is a normal piece again and falls")
	assert_eq(plankton.collision_layer, Piece.LAYER_POOL, "it collides again")
	assert_true(absf(plankton.dropped_at - game.play_time) <= 0.05, "with a fresh drop_exempt_time")
	assert_true(buoy.is_fading, "the Buoy lets go")
	assert_eq(game.queue.next(), next_before, "Next is unchanged: no second return")
	assert_eq(game.buoy_returns, 0, "no return")
	await step_physics(_ticks(SpecialPieces.BUOY_FADE_S + 0.1))
	assert_true(_gone(buoy), "the Buoy is removed")
	# A returned piece that already waits blocks a return the same way.
	var returned: Piece = await _wait_with(game, 2)
	returned.is_returned = true
	game.queue._returned_front = false
	var shrimp: Piece = _at_height(game, 2, game.layout.centre_x + game.layout.px(20.0), game.balance.get_float("buoy_float_height") - 2.0)
	_clip(game, shrimp)
	await _wait_until(func() -> bool: return not shrimp.is_lifted)
	assert_true(_alive(shrimp), "with a returned piece waiting, the next lifted piece falls back")
	await _shut_down(game)
	return true


func test_tilt_does_not_bend_the_rise_and_the_float_height_clears_high_tide() -> bool:
	# AC-52 (float height) and AC-53 (a lifted piece rises straight in Tilt).
	var balance: Balance = Balance.load_default()
	assert_true(balance.get_float("buoy_float_height") > balance.get_float("tide_high"), "132 is above the highest tide line")
	assert_true(balance.get_float("buoy_float_height") < balance.get_float("pool_wall_height"), "and below the wall top")
	for variant: String in VARIANTS:
		var game: Node2D = await _boot_game(variant)
		_push_sideways(game, variant)
		var crab: Piece = _at_height(game, 3, game.layout.centre_x, 100.0)
		var x: float = crab.position.x
		_clip(game, crab)
		var straight: bool = true
		var frames: int = 0
		while frames < MAX_FRAMES and _alive(crab) and crab.is_lifted:
			straight = straight and is_equal_approx(crab.position.x, x)
			await step_physics(1)
			frames += 1
		assert_true(straight, "%s: the lifted piece rose straight under the tilt force" % variant)
		assert_eq(game.queue.next(), 3, "%s: it hopped into the queue" % variant)
		assert_true(game.line_height < game.balance.get_float("buoy_float_height"), "%s: the float height is above the line" % variant)
		await _shut_down(game)
	return true


# --- 5.3: Pearl ----------------------------------------------------------------

func test_a_pearl_on_a_clownfish_makes_a_puffer() -> bool:
	# AC-38 and AC-44: the size 5 score, the merge effects and a combo step.
	var game: Node2D = await _boot_game()
	var fish: Piece = _on_floor(game, 4, game.layout.centre_x)
	await step_physics(20)
	var pearl: Piece = _above(game, SpecialPieces.PEARL, fish)
	await _wait_until(func() -> bool: return game.merges > 0)
	assert_true(_gone(fish) and _gone(pearl), "both pieces were removed")
	var made: Array[Piece] = []
	for piece: Piece in game._pool_pieces():
		made.append(piece)
	assert_eq(made.size(), 1, "one piece is left")
	if made.size() == 1:
		assert_eq(made[0].size, 5, "a puffer")
		assert_true(absf(made[0].position.x - game.layout.centre_x) < game.layout.px(1.0), "at the midpoint")
	assert_eq(game.score.score, game.balance.score_for(5), "with the puffer's score")
	assert_eq(game.merges, 1, "it counts as a merge")
	assert_eq(game.wave.value, 1, "and adds a combo step to the wave meter")
	assert_eq(game.score.largest_size, 5, "the puffer is the largest creature")
	await _shut_down(game)
	return true


func test_a_pearl_on_the_floor_or_on_a_special_waits() -> bool:
	# AC-38: floor, wall and other specials do nothing; two Pearls just touch.
	var game: Node2D = await _boot_game()
	var first: Piece = _on_floor(game, SpecialPieces.PEARL, game.layout.centre_x)
	await step_physics(30)
	var second: Piece = _above(game, SpecialPieces.PEARL, first)
	var jelly: Piece = _on_floor(game, SpecialPieces.JELLYFISH, game.layout.centre_x + game.layout.px(30.0))
	var third: Piece = _above(game, SpecialPieces.PEARL, jelly)
	await step_physics(60)
	for pearl: Piece in [first, second, third]:
		assert_true(_alive(pearl), "the Pearl is still there")
	assert_true(second.has_landed and third.has_landed, "the Pearls touched another Pearl and a Jellyfish")
	assert_eq(game.merges, 0, "no merge")
	assert_eq(game.score.score, 0, "no score")
	await _shut_down(game)
	return true


func test_a_pearl_on_a_whale_makes_a_blue_whale_clear() -> bool:
	# AC-38, last part (5.3 rule 3).
	var game: Node2D = await _boot_game()
	var whale: Piece = _on_floor(game, 10, game.layout.centre_x)
	await step_physics(20)
	_above(game, SpecialPieces.PEARL, whale)
	await _wait_until(func() -> bool: return game.whale_clears > 0)
	assert_eq(game.whale_clears, 1, "the Pearl made a blue whale and the clear started")
	assert_eq(game.score.largest_size, 11, "the blue whale was reached")
	await _shut_down(game)
	return true


func test_a_normal_merge_wins_over_a_pearl_in_the_same_step() -> bool:
	# 5.3 rules 2 and 5, on the claim rules.
	var rules: MergeRules = MergeRules.new(Balance.load_default())
	assert_true(rules.try_merge(1, 3, 2, 3), "two crabs claim their merge first")
	assert_true(not rules.try_pearl_merge(9, 1, 3), "the Pearl cannot take a crab already in a merge")
	assert_true(not rules.is_consumed(9), "and keeps waiting")
	assert_true(rules.try_pearl_merge(9, 5, 4), "it can take a free clownfish")
	assert_true(not rules.can_pearl_merge(0), "never a special")
	assert_true(not rules.can_pearl_merge(11), "never the blue whale")
	assert_true(rules.can_pearl_merge(10), "a whale, yes")
	return true


# --- 5.4: Jellyfish ------------------------------------------------------------

func test_jellyfish_shelf_pulse_and_dissolve() -> bool:
	# AC-39.
	var game: Node2D = await _boot_game()
	var layout: PoolLayout = game.layout
	var jelly: Piece = _at_height(game, SpecialPieces.JELLYFISH, layout.centre_x, 40.0)
	await _wait_until(func() -> bool: return jelly.is_stuck)
	assert_true(jelly.is_stuck and jelly.freeze, "it became static at its first contact")
	assert_true(jelly.centre_height(layout) < 10.0, "on the floor")
	assert_true(not game._loss_excluded(jelly), "it counts for the loss rule")
	var at: Vector2 = jelly.position
	# The Tilt force does not move it.
	game._set_lateral(game.balance.get_float("tilt_max_lateral_g"))
	await step_physics(30)
	game._set_lateral(0.0)
	assert_true(jelly.position.is_equal_approx(at), "the tilt force did not move it")
	# A shelf: a shrimp dropped on it rests on it.
	var shrimp: Piece = _above(game, 2, jelly)
	await step_physics(60)
	var shelf_height: float = shrimp.centre_height(layout)
	assert_true(shelf_height > jelly.centre_height(layout), "a shrimp rests on the Jellyfish")
	# No pulse before the warning, a pulse in the last jellyfish_warn_s.
	var lifetime: float = game.balance.get_float("jellyfish_lifetime_s")
	var warn: float = game.balance.get_float("jellyfish_warn_s")
	jelly.stuck_age = lifetime - warn - 1.0
	await step_physics(10)
	assert_true(is_equal_approx(jelly.visual.warning_scale(), 1.0), "no pulse before the last %.0f s" % warn)
	jelly.stuck_age = lifetime - warn
	var peak: float = 1.0
	for _tick: int in _ticks(0.5):
		await step_physics(1)
		peak = maxf(peak, jelly.visual.warning_scale())
	assert_true(peak > 1.08 and peak <= SpecialPieces.JELLYFISH_PULSE_SCALE + 0.001, "it pulses up to %.2f in the warning" % peak)
	# Pause freezes its lifetime.
	game._set_paused(true)
	var age: float = jelly.stuck_age
	await step_physics(20)
	assert_true(is_equal_approx(jelly.stuck_age, age), "Pause freezes its 12 s")
	game._set_paused(false)
	# It dissolves at the end of its lifetime: no score, no sound.
	var score_before: int = game.score.score
	game.sound.reset_counts()
	jelly.stuck_age = lifetime - 0.05
	await _wait_until(func() -> bool: return jelly.is_fading)
	assert_true(jelly.is_fading, "it dissolves")
	assert_true(jelly.stuck_age >= lifetime, "at %.0f s" % lifetime)
	assert_eq(jelly.collision_layer, 0, "pieces on it fall")
	await step_physics(_ticks(SpecialPieces.JELLYFISH_DISSOLVE_S + 0.1))
	assert_true(_gone(jelly), "and is removed after 0.3 s")
	assert_eq(game.score.score, score_before, "no score")
	assert_eq(game.sound.last_cue, "", "no sound")
	await step_physics(30)
	assert_true(shrimp.centre_height(layout) < shelf_height, "the shrimp fell")
	await _shut_down(game)
	return true


func test_jellyfish_sticks_on_a_piece_in_every_variant() -> bool:
	# AC-39 and AC-53 in each twist variant: it sticks where it first touches.
	for variant: String in VARIANTS:
		var game: Node2D = await _boot_game(variant)
		var crab: Piece = _on_floor(game, 3, game.layout.centre_x)
		await step_physics(20)
		var jelly: Piece = _above(game, SpecialPieces.JELLYFISH, crab)
		await _wait_until(func() -> bool: return jelly.is_stuck)
		assert_true(jelly.is_stuck, "%s: it stuck on the crab" % variant)
		assert_true(jelly.centre_height(game.layout) > crab.centre_height(game.layout), "%s: above the crab, where it touched" % variant)
		var at: Vector2 = jelly.position
		_push_sideways(game, variant)
		await step_physics(30)
		assert_true(jelly.position.is_equal_approx(at), "%s: it does not slide" % variant)
		await _shut_down(game)
	return true


## Watches `piece` for one second: its largest sideways and vertical drift
## (px), its squash scale range, and the land and contact events it reports.
func _watch_rest(piece: Piece) -> Dictionary:
	var events: Dictionary = {"landed": 0, "touched": 0}
	var on_landed: Callable = func(_piece: Piece) -> void: events["landed"] += 1
	var on_touched: Callable = func(_piece: Piece, _other: Node) -> void: events["touched"] += 1
	piece.landed.connect(on_landed)
	piece.touched.connect(on_touched)
	var start: Vector2 = piece.position
	var drift: Vector2 = Vector2.ZERO
	var squash_min: float = 1.0
	var squash_max: float = 1.0
	for _tick: int in _ticks(1.0):
		await step_physics(1)
		drift.x = maxf(drift.x, absf(piece.position.x - start.x))
		drift.y = maxf(drift.y, absf(piece.position.y - start.y))
		var squash: Vector2 = piece.visual.squash_scale()
		squash_min = minf(squash_min, minf(squash.x, squash.y))
		squash_max = maxf(squash_max, maxf(squash.x, squash.y))
	piece.landed.disconnect(on_landed)
	piece.touched.disconnect(on_touched)
	return {"drift": drift, "squash_min": squash_min, "squash_max": squash_max,
		"landed": events["landed"], "touched": events["touched"]}


func _assert_still(rest: Dictionary, phase: String) -> void:
	var drift: Vector2 = rest["drift"]
	assert_true(drift.x < 0.5, "%s: sideways drift %.3f px is under 0.5 px over 1 s" % [phase, drift.x])
	assert_true(drift.y < 0.5, "%s: vertical drift %.3f px is under 0.5 px over 1 s" % [phase, drift.y])
	assert_true(is_equal_approx(rest["squash_min"], 1.0) and is_equal_approx(rest["squash_max"], 1.0),
		"%s: no repeated squash (scale %.3f to %.3f)" % [phase, rest["squash_min"], rest["squash_max"]])
	assert_eq(rest["landed"], 0, "%s: no repeated land event" % phase)
	assert_eq(rest["touched"], 0, "%s: no contact lost and found again" % phase)


func test_a_piece_resting_on_a_jellyfish_is_still() -> bool:
	# Board 2026-12-05: a piece on the Jellyfish jittered (it was frozen STATIC
	# on the tick it bounced off the floor; see Piece.stick). It must rest as
	# still as on the floor, before and during the warning.
	var game: Node2D = await _boot_game()
	var layout: PoolLayout = game.layout
	var jelly: Piece = _at_height(game, SpecialPieces.JELLYFISH, layout.centre_x, 40.0)
	await _wait_until(func() -> bool: return jelly.is_stuck)
	assert_true(jelly.is_stuck, "the Jellyfish stuck where it landed")
	var jelly_at: Vector2 = jelly.position
	var plankton: Piece = _above(game, 1, jelly)
	await step_physics(_ticks(1.0))
	assert_true(plankton.position.y < jelly.position.y, "the plankton rests on top of the Jellyfish")
	var lifetime: float = game.balance.get_float("jellyfish_lifetime_s")
	var warn: float = game.balance.get_float("jellyfish_warn_s")
	assert_true(jelly.stuck_age < lifetime - warn - 1.0, "the first watch is before the warning")
	_assert_still(await _watch_rest(plankton), "before the warning")
	jelly.stuck_age = lifetime - warn + 0.1
	await step_physics(1)
	assert_true(jelly.visual.warning_scale() > 1.0, "the warning pulse runs")
	_assert_still(await _watch_rest(plankton), "during the warning")
	assert_true(jelly.stuck_age < lifetime and not jelly.is_fading, "the second watch ends before the dissolve")
	assert_true(jelly.position.is_equal_approx(jelly_at), "the Jellyfish itself never moved")
	await _shut_down(game)
	return true


# --- 5.5 and the other rules ---------------------------------------------------

func test_the_wave_sweep_never_touches_specials_or_lifted_pieces() -> bool:
	# 5.5 and 6.2: a sweep removes free plankton and shrimp only.
	var game: Node2D = await _boot_game()
	var layout: PoolLayout = game.layout
	var pearl: Piece = _on_floor(game, SpecialPieces.PEARL, layout.left_x + layout.px(10.0))
	var jelly: Piece = _on_floor(game, SpecialPieces.JELLYFISH, layout.left_x + layout.px(30.0))
	var plankton: Piece = _on_floor(game, 1, layout.left_x + layout.px(50.0))
	var lifted: Piece = _at_height(game, 1, layout.left_x + layout.px(70.0), 20.0)
	var buoy: Piece = _clip(game, lifted)
	await step_physics(5)
	for _merge: int in 12:
		game.wave.record_merge()
	assert_true(game.wave.is_full(), "the meter is full")
	game.request_wave()
	await step_physics(_ticks(game.balance.get_float("wave_sweep_s") + 0.2))
	assert_true(_gone(plankton), "the free plankton was swept")
	assert_true(_alive(pearl) and _alive(jelly), "the Pearl and the Jellyfish stay")
	assert_true(_alive(lifted) and lifted.is_lifted, "the lifted plankton stays")
	assert_true(_alive(buoy), "the Buoy stays")
	await _shut_down(game)
	return true


func test_the_whale_celebration_removes_specials_without_bonus() -> bool:
	# AC-40.
	var game: Node2D = await _boot_game()
	var layout: PoolLayout = game.layout
	_on_floor(game, 3, layout.left_x + layout.px(15.0))
	_on_floor(game, 3, layout.right_x - layout.px(15.0))
	_on_floor(game, SpecialPieces.PEARL, layout.centre_x - layout.px(15.0))
	var jelly: Piece = _on_floor(game, SpecialPieces.JELLYFISH, layout.centre_x + layout.px(10.0))
	jelly.stick()
	var lifted: Piece = _at_height(game, 2, layout.centre_x, 60.0)
	_clip(game, lifted)
	await step_physics(5)
	var score_before: int = game.score.score
	game._start_whale_clear()
	var creatures: int = 2
	var bonus: int = game.balance.get_int("whale_clear_bonus") + game.balance.get_int("whale_clear_per_piece") * creatures
	assert_eq(game.score.score - score_before, bonus, "the bonus counts the two crabs only")
	await step_physics(_ticks(game.balance.get_float("whale_clear_duration") + 0.3))
	assert_eq(game._pool_pieces().size(), 0, "every piece, special and lifted pieces included, is gone")
	assert_eq(game.buoy_returns, 0, "the lifted piece was removed, not returned")
	assert_true(not game.queue.has_returned(), "nothing hopped into the queue")
	await _shut_down(game)
	return true


func test_game_over_and_home_clear_the_specials() -> bool:
	var game: Node2D = await _boot_game()
	var layout: PoolLayout = game.layout
	var jelly: Piece = _on_floor(game, SpecialPieces.JELLYFISH, layout.centre_x)
	var lifted: Piece = _at_height(game, 1, layout.centre_x + layout.px(20.0), 30.0)
	_clip(game, lifted)
	await step_physics(5)
	game._start_game_over()
	await step_physics(_ticks(game.balance.get_float("game_over_sink_time") + 0.2))
	assert_true(_gone(jelly) and _gone(lifted), "the sink cleared the specials and the lifted piece")
	assert_eq(game.buoy_returns, 0, "nothing hopped during the sink")
	game.restart()
	var pearl: Piece = _on_floor(game, SpecialPieces.PEARL, layout.centre_x)
	game.abandon_game()
	assert_true(_gone(pearl), "Home cleared the Pearl")
	await _shut_down(game)
	return true


func test_loss_exclusion_is_only_for_lifted_and_going_pieces() -> bool:
	var loss: LossTracker = LossTracker.new(Balance.load_default())
	assert_true(loss.counts(140.0, 0.0, 5.0, 115.0), "a settled piece over the line counts")
	assert_true(not loss.counts(140.0, 0.0, 5.0, 115.0, true), "an excluded one never does")
	return true


func test_the_art_is_the_source_unchanged_and_hidden_layers_stay_hidden() -> bool:
	# The SVGs are copied from art_src unchanged; Godot's SVG renderer (the one
	# the importer uses) must not draw the hidden magenta `collider` layer.
	for code: int in SpecialPieces.KINDS:
		var id: String = SpecialPieces.id(code)
		var asset: String = CreatureTextures.special_path(id)
		var source: String = "res://art_src/specials/%s.svg" % id
		assert_eq(FileAccess.get_md5(asset), FileAccess.get_md5(source), "%s.svg is the art_src file unchanged" % id)
		var image: Image = Image.new()
		assert_eq(image.load_svg_from_buffer(FileAccess.get_file_as_bytes(asset)), OK, "%s.svg renders" % id)
		assert_eq(image.get_width(), int(CreatureTextures.CANVAS_SIZE), "%s: 512 canvas" % id)
		var magenta: int = 0
		for y: int in range(0, image.get_height(), 2):
			for x: int in range(0, image.get_width(), 2):
				var pixel: Color = image.get_pixel(x, y)
				if pixel.a > 0.5 and pixel.r > 0.9 and pixel.g < 0.25 and pixel.b > 0.9:
					magenta += 1
		assert_eq(magenta, 0, "%s: the hidden collider layer is not drawn" % id)
		# Nothing is drawn outside the collider circle (r 200 + antialiasing).
		var centre: float = CreatureTextures.CANVAS_SIZE * 0.5
		var outside: int = 0
		for y: int in range(0, image.get_height(), 2):
			for x: int in range(0, image.get_width(), 2):
				if Vector2(x + 0.5, y + 0.5).distance_to(Vector2(centre, centre)) > CreatureTextures.BUBBLE_RADIUS + 3.0 and image.get_pixel(x, y).a > 0.1:
					outside += 1
		assert_eq(outside, 0, "%s: the disc fills its collider and nothing reaches outside it" % id)
	return true


func test_next_preview_shows_a_special() -> bool:
	# 5.1: a special shows in the Next porthole with its own art.
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	await tree().process_frame
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	main.quits_app = false
	tree().root.add_child(main)
	var game: Node2D = main.get_node("Game") as Node2D
	game.playtest_log = PlaytestLog.new(LOG_PATH)
	game.score.path = BEST_PATH
	await step_physics(2)
	var hud: HudScreen = (main.get_node("Ui") as UiRoot).hud
	for code: int in SpecialPieces.KINDS:
		GameEvents.next_changed.emit(code)
		assert_eq(hud.next_special(), code, "Next shows the %s" % SpecialPieces.display_name(code))
		assert_eq(hud.next_size(), 0, "and no creature")
	GameEvents.next_changed.emit(2)
	assert_eq(hud.next_special(), SpecialPieces.NONE, "a creature replaces the special")
	assert_eq(hud.next_size(), 2, "the shrimp")
	var textures: CreatureTextures = CreatureTextures.new()
	for code: int in SpecialPieces.KINDS:
		assert_not_null(textures.get_special(SpecialPieces.id(code)), "the %s art is imported" % SpecialPieces.display_name(code))
	await step_physics(2)
	tree().root.remove_child(main)
	main.free()
	for path: String in [LOG_PATH, BEST_PATH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
