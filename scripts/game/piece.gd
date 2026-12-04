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

var size: int = 0
var radius_units: float = 0.0
var radius_px: float = 0.0
## Game clock when the piece was dropped; -1 when born from a merge.
var dropped_at: float = -1.0
var is_held: bool = false
var has_landed: bool = false
var visual: PieceVisual
## The one collider (the bubble); resized with the layout.
var circle_shape: CircleShape2D

var _balance: Balance
var _shape: CollisionShape2D
## `piece_keep_upright`: the body still rolls (the pile settles the same) but
## the drawing is counter-rotated every frame so the creature stays upright
## and its eye shift keeps pointing sideways in world space (design section 6).
var _keep_upright: bool = true


static func create(piece_size: int, balance: Balance, layout: PoolLayout, textures: CreatureTextures) -> Piece:
	var piece: Piece = Piece.new()
	piece._setup(piece_size, balance, layout, textures)
	return piece


func _setup(piece_size: int, balance: Balance, layout: PoolLayout, textures: CreatureTextures) -> void:
	_balance = balance
	size = piece_size
	radius_units = balance.radius_units(piece_size)
	radius_px = layout.px(radius_units)
	name = "Piece_%s" % balance.creature_id(piece_size)

	circle_shape = CircleShape2D.new()
	circle_shape.radius = radius_px
	_shape = CollisionShape2D.new()
	_shape.name = "Shape"
	_shape.shape = circle_shape
	add_child(_shape)

	visual = PieceVisual.new()
	visual.name = "Visual"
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


func _on_body_entered(body: Node) -> void:
	if is_held:
		return
	if not has_landed:
		has_landed = true
		visual.play_squash()
		visual.play_wobble()
		landed.emit(self)
	touched.emit(self, body)
