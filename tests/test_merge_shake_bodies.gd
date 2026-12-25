extends TestCase
## SOU-273: the big merge shake (m1-design.md section 9, `big_merge_shake`)
## moves only the picture of the pool, never a physics body or a wall. On
## main `ad62b83` it moved `_world`, the parent of every piece and of the
## walls, so each step of the shake teleported every body in the physics
## server: pieces stood still while their velocity grew, and after the shake
## some were thousands of pixels outside the pool.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const OCTOPUS: int = 7
const PLANKTON: int = 1
## How far a piece centre may be past a wall line or the floor (px) and still
## count as in the pool (contact slop of a resting piece).
const POOL_SLOP_PX: float = 4.0
## Seeds of the stress runs: a few short runs, each a fresh game.
const STRESS_SEEDS: Array[int] = [273, 1225, 8, 42, 7]
## Big merges in one stress run, and the ticks between two of them.
const STRESS_MERGES: int = 8
const STRESS_GAP_TICKS: int = 16
## A small creature falls in every few ticks of a stress run, at a quick drop
## speed (units per second).
const DROP_EVERY_TICKS: int = 8
const DROP_SPEED_UNITS: float = 120.0
## The fill: rows of small creatures from FILL_FIRST_UNITS up, one every
## FILL_ROW_UNITS of height, settled for SETTLE_TICKS.
const FILL_ROWS: int = 5
const FILL_FIRST_UNITS: float = 14.0
const FILL_ROW_UNITS: float = 13.0
const SETTLE_TICKS: int = 90


func _boot_game() -> Node2D:
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	tree().root.add_child(game)
	await step_physics(2)
	return game


func _shut_down(game: Node2D) -> void:
	await step_physics(2)
	tree().root.remove_child(game)
	game.free()


func _shake_ticks(game: Node2D) -> int:
	return int(ceil(game.balance.get_float("big_merge_shake_time") * physics_hz())) + 2


## Two octopuses just touching, side by side at `height` units above the
## floor, from `left_units`: they merge into a dolphin (size 8, a big merge).
## With `must_be_clear`, returns false (and places nothing) when another piece
## is in the way.
func _place_octopus_pair(game: Node2D, left_units: float, height: float, must_be_clear: bool = true) -> bool:
	var layout: PoolLayout = game.layout
	var r: float = game.balance.radius_units(OCTOPUS)
	var y: float = layout.height_to_y(height + r)
	var a: Vector2 = Vector2(layout.units_to_x(left_units + r), y)
	var b: Vector2 = Vector2(layout.units_to_x(left_units + r * 2.0 * 0.98 + r), y)
	if must_be_clear and (not _is_clear(game, a, layout.px(r)) or not _is_clear(game, b, layout.px(r))):
		return false
	game._create_pool_piece(OCTOPUS, a, Vector2.ZERO)
	game._create_pool_piece(OCTOPUS, b, Vector2.ZERO)
	return true


## Two octopuses born touching each other on the top of the pile near
## `left_units`, pressed into it by as much as a dolphin is bigger than an
## octopus: the overlap a merge in the pile gives its neighbours.
func _press_octopus_pair_into_pile(game: Node2D, left_units: float) -> void:
	var layout: PoolLayout = game.layout
	var r: float = game.balance.radius_units(OCTOPUS)
	var press: float = game.balance.radius_units(OCTOPUS + 1) - r
	var from_x: float = layout.units_to_x(left_units)
	var to_x: float = layout.units_to_x(left_units + r * 4.0)
	var top: float = 0.0
	for piece: Piece in game._pool_pieces():
		var p: Vector2 = piece.global_position
		if p.x + piece.radius_px > from_x and p.x - piece.radius_px < to_x:
			top = maxf(top, layout.y_to_height(p.y - piece.radius_px))
	_place_octopus_pair(game, left_units, maxf(top - press, 0.0), false)


## True when a circle of `radius_px` at `at` touches no piece of the pool.
func _is_clear(game: Node2D, at: Vector2, radius_px: float) -> bool:
	for piece: Piece in game._pool_pieces():
		if piece.global_position.distance_to(at) < radius_px + piece.radius_px + 1.0:
			return false
	return true


## The pieces of the pool whose centre is outside the walls, below the floor
## or far above the screen, as "code at position" strings.
func _escaped(game: Node2D) -> Array[String]:
	var layout: PoolLayout = game.layout
	var result: Array[String] = []
	for piece: Piece in game._pool_pieces():
		var p: Vector2 = piece.global_position
		if p.x < layout.left_x - POOL_SLOP_PX or p.x > layout.right_x + POOL_SLOP_PX \
				or p.y > layout.floor_y + POOL_SLOP_PX or p.y < -layout.floor_y:
			result.append("%d at %s" % [piece.size, p])
	return result


func test_shake_moves_no_body_and_a_falling_piece_keeps_falling() -> bool:
	var game: Node2D = await _boot_game()
	var layout: PoolLayout = game.layout
	var world: Node2D = game._world
	var walls: StaticBody2D = game._pool_body
	var walls_at: Transform2D = walls.global_transform
	# A plankton high on the right falls freely; two octopuses on the floor on
	# the left merge into a dolphin and start the shake.
	var faller: Piece = game._create_pool_piece(PLANKTON, Vector2(layout.units_to_x(88.0), layout.height_to_y(110.0)), Vector2.ZERO)
	await step_physics(3)
	var merges_before: int = game.merges
	_place_octopus_pair(game, 1.0, 0.0)
	var waited: int = 0
	while game.merges == merges_before and waited < 30:
		await step_physics(1)
		waited += 1
	assert_eq(game.merges, merges_before + 1, "the two octopuses merged")
	var shook: bool = false
	var moved_bodies: int = 0
	var frozen_ticks: int = 0
	var off_velocity_ticks: int = 0
	var last_y: float = faller.global_position.y
	var dt: float = 1.0 / float(physics_hz())
	for _tick: int in _shake_ticks(game):
		var v_before: float = faller.linear_velocity.y
		await step_physics(1)
		var offset: Variant = game.get("shake_offset")
		if offset is Vector2 and (offset as Vector2) != Vector2.ZERO:
			shook = true
		if world.global_transform != Transform2D.IDENTITY or walls.global_transform != walls_at:
			moved_bodies += 1
		for piece: Piece in game._pool_pieces():
			var server: Transform2D = PhysicsServer2D.body_get_state(piece.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM)
			if piece.global_position.distance_to(server.origin) > 0.01:
				moved_bodies += 1
		var y: float = faller.global_position.y
		var step: float = y - last_y
		if step <= 0.0:
			frozen_ticks += 1
		# The piece moves by its velocity: between the speeds before and after
		# the tick (gravity and the water's damping), with a little slack.
		var lo: float = minf(v_before, faller.linear_velocity.y) * dt
		var hi: float = maxf(v_before, faller.linear_velocity.y) * dt
		if step < lo - 0.5 or step > hi + 0.5:
			off_velocity_ticks += 1
		last_y = y
	assert_true(shook, "the big merge shook the picture of the pool")
	assert_eq(moved_bodies, 0, "no node, wall or body was moved by the shake")
	assert_eq(frozen_ticks, 0, "the falling plankton fell on every tick of the shake")
	assert_eq(off_velocity_ticks, 0, "the falling plankton moved by its velocity on every tick")
	assert_eq(game.get("shake_offset"), Vector2.ZERO, "after the shake the pool is drawn in place")
	await _shut_down(game)
	return true


func test_restart_pause_home_and_a_second_shake_leave_nothing_shifted() -> bool:
	var game: Node2D = await _boot_game()
	var px: float = game.layout.px(game.balance.get_float("big_merge_shake"))
	var seconds: float = game.balance.get_float("big_merge_shake_time")
	# A second big merge during a shake starts it again; it still ends in place.
	game._shake(px, seconds)
	await step_physics(4)
	game._shake(px, seconds)
	await step_physics(4)
	assert_true(game.get("shake_offset") != Vector2.ZERO, "the second shake runs")
	await step_physics(_shake_ticks(game))
	assert_eq(game.get("shake_offset"), Vector2.ZERO, "two overlapping shakes end in place")
	# Pause during a shake: the world under the Pause screen is drawn in place.
	game._shake(px, seconds)
	await step_physics(2)
	game._set_paused(true)
	assert_eq(game.get("shake_offset"), Vector2.ZERO, "Pause ends the shake")
	game._set_paused(false)
	await step_physics(_shake_ticks(game))
	assert_eq(game.get("shake_offset"), Vector2.ZERO, "nothing resumes the shake after Pause")
	# Restart during a shake.
	game._shake(px, seconds)
	await step_physics(2)
	game.restart()
	assert_eq(game.get("shake_offset"), Vector2.ZERO, "Restart ends the shake")
	await step_physics(_shake_ticks(game))
	assert_eq(game.get("shake_offset"), Vector2.ZERO, "and no old shake step comes back")
	# Home during a shake.
	game._shake(px, seconds)
	await step_physics(2)
	game.abandon_game()
	assert_eq(game.get("shake_offset"), Vector2.ZERO, "Home ends the shake")
	assert_eq(game._world.position, Vector2.ZERO, "the world node never moved")
	await _shut_down(game)
	return true


## Fills the pool with packed rows of small creatures (seeded sizes, packed
## tighter than they fit, so the pile settles pressed together) and lets them
## settle; with `jelly`, a Jellyfish sits on the floor first and sticks.
func _fill_pool(game: Node2D, rng: RandomNumberGenerator, jelly: bool) -> void:
	var layout: PoolLayout = game.layout
	if jelly:
		var jr: float = game.balance.get_float("jellyfish_radius")
		game._create_pool_piece(SpecialPieces.JELLYFISH, Vector2(layout.units_to_x(rng.randf_range(20.0, 80.0)), layout.height_to_y(jr)), Vector2.ZERO)
	for row: int in FILL_ROWS:
		var x: float = 6.0
		while x < 94.0:
			var size: int = rng.randi_range(1, 4)
			var r: float = game.balance.radius_units(size)
			if x + r > 99.0:
				break
			game._create_pool_piece(size, Vector2(layout.units_to_x(x + r * 0.5), layout.height_to_y(FILL_FIRST_UNITS + row * FILL_ROW_UNITS)), Vector2.ZERO)
			x += r * 2.0 + 1.0
	await step_physics(SETTLE_TICKS)


## One seeded run: the full pool, then big merges one after the other. Two
## octopuses are born touching each other, pressed into the top of the pile
## (as the bigger creature of a merge is born overlapping its neighbours), so
## a dolphin is made in a full pool and the shake runs while the pile is in
## contact; small creatures keep falling in at a quick drop speed. Returns
## every tick on which a piece was outside the pool.
func _stress_run(seed: int, jelly: bool) -> Array[String]:
	var game: Node2D = await _boot_game()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed
	await _fill_pool(game, rng, jelly)
	var problems: Array[String] = []
	if jelly:
		var stuck: bool = false
		for piece: Piece in game._pool_pieces():
			stuck = stuck or (piece.is_special() and piece.is_stuck)
		if not stuck:
			problems.append("seed %d: no stuck Jellyfish in the pool" % seed)
	var merges_before: int = game.merges
	for merge: int in STRESS_MERGES:
		if game.state != game.State.PLAYING:
			break
		_press_octopus_pair_into_pile(game, rng.randf_range(0.5, 33.0))
		for tick: int in STRESS_GAP_TICKS:
			if tick % DROP_EVERY_TICKS == DROP_EVERY_TICKS - 1:
				var size: int = rng.randi_range(1, 3)
				var at: Vector2 = Vector2(game.layout.units_to_x(rng.randf_range(10.0, 90.0)), game.layout.drop_y)
				if _is_clear(game, at, game.layout.px(game.balance.radius_units(size))):
					game._create_pool_piece(size, at, Vector2(0.0, game.layout.px(DROP_SPEED_UNITS)))
			await step_physics(1)
			for where: String in _escaped(game):
				problems.append("seed %d%s, merge %d: %s" % [seed, " (jelly)" if jelly else "", merge, where])
	if game.merges - merges_before < STRESS_MERGES:
		problems.append("seed %d: only %d merges" % [seed, game.merges - merges_before])
	await _shut_down(game)
	return problems


func test_big_merges_in_a_full_pool_never_throw_a_piece_out() -> bool:
	var problems: Array[String] = []
	for seed: int in STRESS_SEEDS:
		problems.append_array(await _stress_run(seed, false))
	assert_true(problems.is_empty(), "no piece left the pool during big merges (%d cases, first: %s)" % [problems.size(), problems.slice(0, 5)])
	return true


func test_big_merges_beside_a_stuck_jellyfish_never_throw_a_piece_out() -> bool:
	var problems: Array[String] = []
	for seed: int in STRESS_SEEDS:
		problems.append_array(await _stress_run(seed, true))
	assert_true(problems.is_empty(), "no piece left the pool during big merges with a stuck Jellyfish (%d cases, first: %s)" % [problems.size(), problems.slice(0, 5)])
	return true


func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
