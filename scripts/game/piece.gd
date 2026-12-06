class_name Piece
extends RigidBody2D
## One creature in the pool: a RigidBody2D with a single CircleShape2D of the
## design radius (style sheet 2a: the bubble is the collider) and a
## PieceVisual. Built in code by `Piece.create`; no scene file.

## First physics contact with anything after the drop or the birth.
signal landed(piece: Piece)
## Any contact with another body (the game resolves merges from it).
signal touched(piece: Piece, other: Node)

## Physics layer shared by the pool walls and every piece in the pool.
const LAYER_POOL: int = 1

## The creature size 1..11; 0 for a special piece.
var size: int = 0
## The `SpecialPieces` code (m2-design.md section 5); NONE for a creature.
var special: int = SpecialPieces.NONE
var radius_units: float = 0.0
var radius_px: float = 0.0
## Game clock when the piece was dropped; -1 when born from a merge.
var dropped_at: float = -1.0
var is_held: bool = false
var has_landed: bool = false
var visual: PieceVisual
## The one collider (the bubble); resized with the layout.
var circle_shape: CircleShape2D

## A creature a Buoy lifts (5.2): it rises straight, moved by the game, with no
## collision with pieces; it cannot merge, be targeted or count for the loss.
var is_lifted: bool = false
## The waiting piece came back from a Buoy (5.2 rule 5: at most one waits).
var is_returned: bool = false
## A Buoy: the creature it clipped onto (null until it clips).
var buoy_target: Piece = null
## A Buoy: the side of the lifted piece it sits on (a unit vector from the
## piece's centre), kept for the whole rise.
var buoy_side: Vector2 = Vector2.UP
## A special that is going away (a Buoy letting go or popping, a Jellyfish
## dissolving): no more contacts, no loss count, removed when its fade ends.
var is_fading: bool = false
## A Jellyfish that stuck (5.4): a fixed body where it touched first.
var is_stuck: bool = false
## Play time a stuck Jellyfish has lived (5.4: it dissolves at 12 s).
var stuck_age: float = 0.0

var _balance: Balance
## Bodies a special touched since the game last read them (`take_touches`).
var _touches: Array[Node] = []
var _shape: CollisionShape2D
## `piece_keep_upright`: the body still rolls (the pile settles the same) but
## the drawing is counter-rotated every frame so the creature stays upright
## and its eye shift keeps pointing sideways in world space (design section 6).
var _keep_upright: bool = true


static func create(piece_size: int, balance: Balance, layout: PoolLayout, textures: CreatureTextures) -> Piece:
	var piece: Piece = Piece.new()
	piece._setup(piece_size, balance, layout, textures)
	return piece


## A special piece (m2-design.md section 5) of `code` (a `SpecialPieces`
## code): the same body as a creature, with the special's radius and picture.
## Its mass follows the piece formula with its radius (5.1).
static func create_special(code: int, balance: Balance, layout: PoolLayout, textures: CreatureTextures) -> Piece:
	var piece: Piece = Piece.new()
	piece._setup(0, balance, layout, textures, code)
	return piece


## A piece from a queue code: a creature size (1..11) or a special's code.
static func create_from_code(code: int, balance: Balance, layout: PoolLayout, textures: CreatureTextures) -> Piece:
	if SpecialPieces.is_special(code):
		return create_special(code, balance, layout, textures)
	return create(code, balance, layout, textures)


func _setup(piece_size: int, balance: Balance, layout: PoolLayout, textures: CreatureTextures, special_code: int = SpecialPieces.NONE) -> void:
	_balance = balance
	size = piece_size
	special = special_code
	if is_special():
		radius_units = SpecialPieces.radius_units(special, balance)
		name = "Special_%s" % SpecialPieces.id(special)
	else:
		radius_units = balance.radius_units(piece_size)
		name = "Piece_%s" % balance.creature_id(piece_size)
	radius_px = layout.px(radius_units)

	circle_shape = CircleShape2D.new()
	circle_shape.radius = radius_px
	_shape = CollisionShape2D.new()
	_shape.name = "Shape"
	_shape.shape = circle_shape
	add_child(_shape)

	visual = PieceVisual.new()
	visual.name = "Visual"
	if is_special():
		visual.setup_special(special, balance, textures, radius_px)
	else:
		visual.setup(piece_size, balance, textures, radius_px)
	add_child(visual)
	_keep_upright = balance.get_bool("piece_keep_upright")

	var material: PhysicsMaterial = PhysicsMaterial.new()
	material.friction = balance.get_float("piece_friction")
	material.bounce = balance.get_float("piece_bounce")
	physics_material_override = material
	linear_damp = balance.get_float("piece_linear_damp")
	gravity_scale = balance.get_float("gravity_scale")
	var smallest: float = balance.radius_units(1)
	mass = pow(radius_units / smallest, balance.get_float("piece_mass_exponent"))
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	contact_monitor = true
	max_contacts_reported = 8
	can_sleep = true
	body_entered.connect(_on_body_entered)


## Runs after physics each frame: undoes the body's roll on the drawing only.
## The collider is a circle, so the rotation has no other visible effect.
func _process(_delta: float) -> void:
	keep_visual_upright()


## Counter-rotates the visual so it is upright in world space. Called every
## frame when `piece_keep_upright` is on; public so tests can step one frame.
func keep_visual_upright() -> void:
	if _keep_upright and visual != null:
		visual.global_rotation = 0.0


## Re-derives the pixel radius from a new layout (viewport resized) and
## resizes the collider and the drawing to match. The caller moves the piece.
func apply_layout(layout: PoolLayout) -> void:
	radius_px = layout.px(radius_units)
	circle_shape.radius = radius_px
	visual.set_radius(radius_px)


## Waiting above the pool: frozen, no collisions, at the top centre until a
## tap drops it or the drop timer swaps it (section 4).
func hold() -> void:
	is_held = true
	freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	freeze = true
	collision_layer = 0
	collision_mask = 0


## Released into the pool straight down with zero initial velocity.
func drop(game_time: float) -> void:
	is_held = false
	dropped_at = game_time
	has_landed = false
	collision_layer = LAYER_POOL
	collision_mask = LAYER_POOL
	freeze = false
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0


## Born from a merge, already in the pool, with the averaged velocity.
func enter_pool(velocity: Vector2) -> void:
	is_held = false
	dropped_at = -1.0
	has_landed = false
	collision_layer = LAYER_POOL
	collision_mask = LAYER_POOL
	freeze = false
	linear_velocity = velocity


## Speed in pool units per second (for the settle rule).
func speed_units(layout: PoolLayout) -> float:
	return layout.units(linear_velocity.length())


## Centre height above the floor in pool units.
func centre_height(layout: PoolLayout) -> float:
	return layout.y_to_height(position.y)


## Seconds since the drop, or -1 for a piece that was never dropped.
func seconds_since_drop(game_time: float) -> float:
	if dropped_at < 0.0:
		return -1.0
	return game_time - dropped_at


## Stops physics and contacts (whale clear, game over) without freeing.
func retire() -> void:
	freeze = true
	collision_layer = 0
	collision_mask = 0
	set_deferred("contact_monitor", false)


func is_special() -> bool:
	return special != SpecialPieces.NONE


func is_buoy() -> bool:
	return special == SpecialPieces.BUOY


func is_pearl() -> bool:
	return special == SpecialPieces.PEARL


func is_jellyfish() -> bool:
	return special == SpecialPieces.JELLYFISH


## A creature of size 1 to 11 in the pool that is free: not waiting, not
## lifted, not going away. The pieces a Buoy can clip onto and a Pearl can
## merge with are among these.
func is_free_creature() -> bool:
	return not is_special() and not is_held and not is_lifted and not is_fading and not is_queued_for_deletion()


## A Buoy clipped on (5.2 rule 2): the piece is moved by the game, straight up,
## and has no collision with pieces or walls (it rises straight, so it stays
## between the walls it was already between). Pieces that rested on it fall.
func lift() -> void:
	is_lifted = true
	_detach_from_physics()


## The Buoy that lifts a piece rides with it, the same way.
func ride() -> void:
	_detach_from_physics()


## A lifted piece the Buoy let go of at the top (5.2 rule 5): a normal piece
## again where it is, falling from rest, with a fresh `drop_exempt_time`.
func release_lift(game_time: float) -> void:
	is_lifted = false
	dropped_at = game_time
	collision_layer = LAYER_POOL
	collision_mask = LAYER_POOL
	freeze = false
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0


## The Shrink power-up (m2-design.md 3.2): the creature becomes size `size - 1`
## at the same centre and with the same velocity. The collider takes the new
## radius at once; the picture is the new size's, scaled from the old radius
## to the new one over `seconds`. The drop age is kept (no new
## `drop_exempt_time`), and the mass follows the piece formula for the new
## radius. Returns false (and changes nothing) for a special or a plankton.
func shrink_one_size(balance: Balance, layout: PoolLayout, textures: CreatureTextures, seconds: float) -> bool:
	if is_special() or size <= 1:
		return false
	var velocity: Vector2 = linear_velocity
	var old_radius_px: float = radius_px
	size -= 1
	radius_units = balance.radius_units(size)
	radius_px = layout.px(radius_units)
	circle_shape.radius = radius_px
	mass = pow(radius_units / balance.radius_units(1), balance.get_float("piece_mass_exponent"))
	linear_velocity = velocity
	var old_visual: PieceVisual = visual
	remove_child(old_visual)
	old_visual.queue_free()
	visual = PieceVisual.new()
	visual.name = "Visual"
	visual.setup(size, balance, textures, radius_px)
	add_child(visual)
	keep_visual_upright()
	if seconds > 0.0 and radius_px > 0.0:
		var start: float = old_radius_px / radius_px
		visual.scale = Vector2(start, start)
		visual.create_tween().tween_property(visual, "scale", Vector2.ONE, seconds)
	return true


## A Jellyfish's first contact (5.4 rule 1): it becomes a fixed body where it
## is. Pieces still collide with it; nothing (gravity, the Tilt force, a push)
## moves it.
##
## Frozen as KINEMATIC, not STATIC: a body frozen STATIC on the tick it is
## still bouncing off its first contact makes Godot Physics 2D register a
## piece resting on it only one tick in three, so that piece falls and is
## caught in a 3-tick loop (1.4 px, never asleep): the jitter the Board saw.
## A kinematic freeze holds it just as still and lets resting pieces settle.
func stick() -> void:
	is_stuck = true
	stuck_age = 0.0
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0
	freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	freeze = true


## A special going away (fade or dissolve): no collisions from now on, so
## pieces that rested on it fall, and no more contacts.
func begin_fade() -> void:
	is_fading = true
	_detach_from_physics()


func _detach_from_physics() -> void:
	freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	freeze = true
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0
	collision_layer = 0
	collision_mask = 0


## True when an Ocean Current gust may push this piece (m3-design.md 4.2):
## a piece in the pool that has made its first contact. Never the waiting
## piece, a falling piece (a tap lands where it is tapped), a Jellyfish, a
## lifted piece or the Buoy riding it, a piece going away, or a retired one
## (its merge shrink, a celebration, the sink). The game also skips a piece
## claimed by a merge in this step.
func current_pushes() -> bool:
	return not is_held and has_landed and not freeze and not is_jellyfish() and not is_lifted \
		and buoy_target == null and not is_fading and not is_queued_for_deletion()


## The Ocean Current's sideways push: an acceleration of `accel_px` pixels
## per s² (+ right), held as a constant force until changed. Wakes the body,
## since a constant force does not wake a sleeping one.
func set_current_push(accel_px: float) -> void:
	var force: Vector2 = Vector2(accel_px * mass, 0.0)
	if constant_force == force:
		return
	constant_force = force
	if not is_zero_approx(accel_px):
		sleeping = false


## The bodies a special touched since the last call, oldest first (the game
## resolves a special's first contact from them, 5.2 to 5.4).
func take_touches() -> Array[Node]:
	var result: Array[Node] = _touches
	_touches = []
	return result


func _on_body_entered(body: Node) -> void:
	if is_held:
		return
	if is_special() and not is_stuck and not is_fading and buoy_target == null:
		_touches.append(body)
	if not has_landed:
		has_landed = true
		# A Jellyfish sticks with its own wobble instead (9.1).
		if not is_jellyfish():
			visual.play_squash()
			visual.play_wobble()
		landed.emit(self)
	touched.emit(self, body)
