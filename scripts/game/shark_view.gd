class_name SharkView
extends Node2D
## The hungry shark on screen (m3-design.md 5.2, 7.4, 8.1; style sheet 21;
## SOU-164; phase4-effects.md 8.1, SOU-262). Purely cosmetic: it follows the
## `SharkEvent` signals and never decides anything. It sits in the world at
## the world's origin, so its coordinates are the pieces' coordinates. It is a
## Node2D of sprites and one drawn layer: nothing here can catch a touch, and a
## Pop tap on the marked piece works as on any piece.
##
## Board, 2026-12-24, on the shark pictures: "Mà tôi nghĩ nên thêm 1 hiệu ứng
## cắn của cá mập nhỉ ? Có màu , bơi phía sau sinh vật" (add a bite effect; in
## colour; swimming behind the creatures). So:
##
## - The **swimming shark** (`hungry_shark_glide.png`, full colour, alpha 1)
##   lives in `%Swim`, a layer the game moves into the world **behind the
##   pieces and in front of the pool background** (`attach_swim_layer`).
## - The **marker**, the **bite pose**, the bitten creature's picture and the
##   **bite effect** stay in this node, above the pieces.
##
## Times (`shark_warn_s` 3.0, `shark_bite_s` 0.35, `shark_leave_s` 0.6 are the
## logic's; `b` is the time since the bite):
## - **Warning**: the shark glides in from the entry wall over GLIDE_S in the
##   band of 7.4, bobbing, then follows the target's x; the marker sits on the
##   target and pulses. In the last DIVE_S the shark tilts down (to DIVE_TILT,
##   toward the side it faces) and rushes, accelerating, from the band to the
##   target, still behind the pieces.
## - **Open** (b 0 to SNAP_AT): the open-mouth pose pops from POP_FROM to
##   POP_TO over POP_S; the bitten creature's picture (handed over by the
##   game; the piece itself is already gone) shows in the open mouth, in front
##   of the pose, shrinking to PREY_SHRINK_TO.
## - **Snap** (b SNAP_AT): the closed-mouth picture replaces the open one,
##   squashed to SNAP_SQUASH and springing back over SNAP_S; the creature's
##   picture is freed. Behind the pose, from the mouth: one `fx_burst_ring`,
##   STROKES tapered strokes, DROPLETS `fx_droplet` and the
##   `shark_gulp_particles` burps on `fx_bubble`.
## - **Chew** (b CHEW_AT, CHEW_S): two small squash wobbles, fading.
## - **Leave** (b LEAVE_AT to the end of `shark_leave_s`): the pose shrinks
##   away about the mouth over POSE_EXIT_S; only when it is gone (SWIM_AT) does
##   the swimming shark appear there, at full alpha within one frame, and swim
##   back up to its band and out through the far wall, behind the pieces; one
##   FRONT_BURP_PX burp rises. The two sharks are never shown at once (Board
##   Operator review, 2026-12-24).
## - **Denied**: the dive, then today's closed-mouth shrug; the leave is the
##   same exit of the pose, then the swim out from the mouth.
##
## Everything of the bite (`%Bite`) and the swimming shark (`%Swim`) is clipped
## to the tank's water body, so nothing leaves the tank at a wall, the floor or
## the surface. The pose is also kept whole: its centre (the mouth, `_mouth`)
## is moved in from the target's spot (`_spot`) so that the drawing at its
## largest scale, squash and tilt fits inside the tank on all four sides
## (`mouth_spot`); the dive aims there, the creature's picture travels there
## while it shrinks, and the effect, the burps and the leave start there.
## Sizes are at the 1080 px base layout times `_scale`.
##
## Everything here is moved in `_process`, so the view and its swim layer opt
## out of physics interpolation: a new warning shows the marker on its new
## target at once instead of a frame part of the way from the last one.
##
## Reduce Motion: no glide, swim, dive, pop, snap squash, strokes, ring,
## droplets, chew or pulse: the shark and the pose only fade in and out where
## they are (open, then closed at SNAP_AT), the marker stays, the burps are
## today's ring; the leave fades the pose out and shows no swimming shark.
## Time runs in `_process`, so Pause (a paused tree) freezes it.

enum Phase { HIDDEN, WARNING, BITE, DENIED, LEAVE, FADING }

const GLIDE_TEXTURE: Texture2D = preload("res://assets/levels/hungry_shark_glide.png")
const MOUTH_OPEN_TEXTURE: Texture2D = preload("res://assets/levels/hungry_shark_bite_open.png")
const MOUTH_CLOSED_TEXTURE: Texture2D = preload("res://assets/levels/hungry_shark_bite_closed.png")
const MARKER_TEXTURE: Texture2D = preload("res://assets/levels/hungry_shark_marker.svg")
const BUBBLE_TEXTURE: Texture2D = preload("res://assets/fx/fx_bubble.png")
const RING_TEXTURE: Texture2D = preload("res://assets/fx/fx_burst_ring.png")
const DROPLET_TEXTURE: Texture2D = preload("res://assets/fx/fx_droplet.png")

## The band of 7.4 in the base 1080 x 1920 layout; scaled with the pool.
const BASE_VIEWPORT: Vector2 = Vector2(1080.0, 1920.0)
const BAND_TOP_PX: float = 380.0
const BAND_BOTTOM_PX: float = 550.0
## The marker art: the ring's centre line radius on its 256 px canvas, and the
## gap outside the piece's bubble at the base layout (style sheet 21.3).
const MARKER_RING_PX: float = 108.0
const MARKER_GAP_PX: float = 10.0
## The marker's pulse: its scale swings between 1 and this.
const MARKER_PULSE_SCALE: float = 1.08
const MARKER_FADE_S: float = 0.15
## Drawn widths at the base layout (tools/export_events_ai.gd exports them x
## its EXPORT_SCALE; the bite pictures are centred on the mouth).
const GLIDE_PX: float = 360.0
const POSE_PX: float = 360.0
## The exporter's scale (`tools/export_events_ai.gd` EXPORT_SCALE).
const ART_EXPORT_SCALE: float = 1.5
## The glide in from the entry wall, the fade, and a slow swim bob (amplitude
## at the base layout, frequency).
const GLIDE_S: float = 1.2
const FADE_S: float = 0.3
const BOB_PX: float = 6.0
const BOB_HZ: float = 0.8
## The warning when `show_warning` is given none (`shark_warn_s`).
const WARNING_S: float = 3.0
## The dive: the last DIVE_S of the warning, a tilt to DIVE_TILT (radians,
## about 52 degrees) toward the facing side, a growth of DIVE_GROW.
const DIVE_S: float = 0.25
const DIVE_TILT: float = 0.9
const DIVE_GROW: float = 0.1
## The open pose pops from POP_FROM to POP_TO over POP_S (ease 0.3).
const POP_FROM: float = 0.55
const POP_TO: float = 1.18
const POP_S: float = 0.12
## The bitten creature shrinks to PREY_SHRINK_TO over PREY_SHRINK_S and is
## freed at the snap.
const PREY_SHRINK_TO: float = 0.42
const PREY_SHRINK_S: float = 0.13
## The snap: the closed mouth replaces the open one, squashed, and springs
## back to 1 over SNAP_S.
const SNAP_AT: float = 0.14
const SNAP_SQUASH: Vector2 = Vector2(1.24, 0.78)
const SNAP_S: float = 0.21
## The chew: two wobbles of CHEW_AMOUNT, fading out.
const CHEW_AT: float = 0.35
const CHEW_S: float = 0.24
const CHEW_AMOUNT: float = 0.07
const CHEW_CYCLES: float = 2.0
## The leave of a bite: from LEAVE_AT the pose shrinks to POSE_EXIT_SCALE
## about the mouth and fades over POSE_EXIT_S; at SWIM_AT, when it is gone,
## the swimming shark appears at the mouth at full alpha within SWIM_FADE_IN_S
## (one frame at 60 fps) and swims out by the end of `shark_leave_s`. A denied
## leave does the same from the start of the leave.
const LEAVE_AT: float = 0.59
const POSE_EXIT_S: float = 0.08
const POSE_EXIT_SCALE: float = 0.45
const SWIM_AT: float = LEAVE_AT + POSE_EXIT_S
const SWIM_FADE_IN_S: float = 1.0 / 60.0
## The swim out: the shark tilts up by LEAVE_TILT (radians) at its start.
const LEAVE_TILT: float = 0.35
## The pose is kept whole inside the tank: the drawing at its largest clears
## the walls, the floor and the surface by POSE_MARGIN_PX (at the base layout)
## and the floor's rounded corners (PoolView.CORNER_RADIUS).
const POSE_MARGIN_PX: float = 4.0
## The step at which `pose_reach_rect` samples the bite's motion (s).
const REACH_SAMPLE_S: float = 0.002
## Today's denied shrug, its fade-in under Reduce Motion, and the denied
## leave's pose fade (share of `shark_leave_s`).
const SURGE_FROM: float = 0.55
const SURGE_S: float = 0.18
const POSE_FADE_IN_S: float = 0.08
const SHRUG_DEG: float = 8.0
const POSE_FADE_OUT_SHARE: float = 0.4
## The ring (`fx_burst_ring`): its box grows RING_FROM_PX to RING_TO_PX (ease
## out) over RING_S from the snap, alpha RING_ALPHA to 0.
const RING_FROM_PX: float = 180.0
const RING_TO_PX: float = 520.0
const RING_S: float = 0.28
const RING_ALPHA: float = 0.9
## The strokes: STROKES tapered strokes (a kite STROKE_LONG_PX long and
## STROKE_WIDE_PX wide, every other one STROKE_SHORT of that), cream and
## white in turn, from STROKE_FROM_PX to STROKE_TO_PX out from STROKE_LIFT_PX
## above the mouth, shrinking away over STROKE_S.
const STROKES: int = 10
const STROKE_LONG_PX: float = 70.0
const STROKE_WIDE_PX: float = 18.0
const STROKE_SHORT: float = 0.7
const STROKE_FROM_PX: float = 165.0
const STROKE_TO_PX: float = 235.0
const STROKE_LIFT_PX: float = 30.0
const STROKE_S: float = 0.2
const STROKE_CREAM: Color = Color("#FFF3C4")
## The droplets: DROPLETS `fx_droplet`, DROPLET_MIN_PX to +16 wide by index,
## thrown up and to both sides and falling under DROPLET_GRAVITY px/s², fading
## in the last 30 % of DROPLET_S.
const DROPLETS: int = 8
const DROPLET_MIN_PX: float = 40.0
const DROPLET_GRAVITY: float = 1900.0
const DROPLET_S: float = 0.5
## The burps after the snap: `shark_gulp_particles` `fx_bubble` (today's 12 to
## 28 px) puffing out from BURP_FROM_PX around the mouth, rising, over
## BURP_S (+ a little by index).
const BURP_MIN_PX: float = 12.0
const BURP_MAX_PX: float = 28.0
const BURP_FROM_PX: float = 110.0
const BURP_OUT_PX: float = 70.0
const BURP_RISE_PX: float = 50.0
const BURP_S: float = 0.5
## Today's burp ring (Reduce Motion): travel past the piece's edge, rise, life.
const RING_BURP_TRAVEL_PX: float = 46.0
const RING_BURP_RISE_PX: float = 30.0
const RING_BURP_S: float = 0.6
## The one burp of the leave: size, start (b), life, rise, sway.
const FRONT_BURP_PX: float = 44.0
const FRONT_BURP_AT: float = 0.5
const FRONT_BURP_S: float = 0.7
const FRONT_BURP_RISE_PX: float = 170.0
const FRONT_BURP_LIFT_PX: float = 40.0
const FRONT_BURP_SWAY_PX: float = 10.0
## After this (b) nothing of a bite is left to draw.
const BITE_END: float = FRONT_BURP_AT + FRONT_BURP_S

var reduce_motion: bool = false

## `func() -> Variant`: the marked piece now, or null when it is gone (the
## game binds `SharkEvent.target`). Unbound: the piece given to
## `show_warning` while it is valid.
var target_source: Callable = Callable()

var _phase: Phase = Phase.HIDDEN
var _time: float = 0.0
## The entry wall (-1 left, +1 right); the shark swims toward the other.
var _side: int = -1
var _target: Variant = null
var _target_pos: Vector2 = Vector2.ZERO
var _target_radius: float = 24.0
var _has_target: bool = false
var _marker_time: float = 0.0
## Where the bite or the shrug happens, and where the leave starts.
var _spot: Vector2 = Vector2.ZERO
var _fade_from: Dictionary = {}
var _pulse_hz: float = 2.0
var _burp_count: int = 8
var _warning_s: float = WARNING_S
var _bite_s: float = 0.35
var _leave_s: float = 0.6
var _scale: float = 1.0
var _band_y: float = 0.0
var _left_x: float = 0.0
var _right_x: float = 0.0
## Seconds since the bite (b), or -1 when no bite is on screen.
var _bite_time: float = -1.0
## The last visit was denied (the leave swims out from the spot at once).
var _denied: bool = false
## The bitten creature's picture while it shows in the mouth (or null).
var _prey: Node2D = null
## The pose's centre (its mouth): `_spot` moved in so the whole pose fits in
## the tank (`mouth_spot`).
var _mouth: Vector2 = Vector2.ZERO
## The tank's inside (the inner walls, the surface line and the floor).
var _tank: Rect2 = Rect2()

## The opaque drawing of the two bite pictures around the mouth, and the box it
## can reach through the bite's motion (pose px at scale 1; see the functions).
static var _art_rect: Rect2 = Rect2()
static var _reach_rect: Rect2 = Rect2()

@onready var _swim: Polygon2D = %Swim
@onready var _glide: Sprite2D = %Glide
@onready var _marker: Sprite2D = %Marker
@onready var _bite: Polygon2D = %Bite
@onready var _fx: Node2D = %Fx
@onready var _pose: Node2D = %Pose
@onready var _mouth_open: Sprite2D = %MouthOpen
@onready var _mouth_closed: Sprite2D = %MouthClosed
@onready var _prey_layer: Node2D = %Prey
@onready var _front_burp: Sprite2D = %FrontBurp


func _ready() -> void:
	# Moved in `_process`: no physics interpolation (the swim layer keeps its
	# own setting when the game moves it into the world).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_swim.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_glide.texture = GLIDE_TEXTURE
	_marker.texture = MARKER_TEXTURE
	_mouth_open.texture = MOUTH_OPEN_TEXTURE
	_mouth_closed.texture = MOUTH_CLOSED_TEXTURE
	_front_burp.texture = BUBBLE_TEXTURE
	# The bite pictures are exported at POSE_PX x ART_EXPORT_SCALE across
	# their drawing; the pose node carries the pool's scale and the pop.
	var pose_scale: float = 1.0 / ART_EXPORT_SCALE
	_mouth_open.scale = Vector2(pose_scale, pose_scale)
	_mouth_closed.scale = Vector2(pose_scale, pose_scale)
	_fx.draw.connect(_draw_fx)
	_update()


func _notification(what: int) -> void:
	# The swimming shark may live elsewhere in the world: it goes with the view.
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_swim) and _swim.get_parent() != self:
		_swim.queue_free()


## Fits the view to the pool of `layout` and reads the tunables.
func setup(layout: PoolLayout, balance: Balance) -> void:
	_pulse_hz = balance.get_float("shark_ring_pulse_hz")
	_burp_count = balance.get_int("shark_gulp_particles")
	_bite_s = balance.get_float("shark_bite_s")
	_leave_s = balance.get_float("shark_leave_s")
	var base: PoolLayout = PoolLayout.new(balance, BASE_VIEWPORT)
	_scale = layout.pixels_per_unit / base.pixels_per_unit
	var band_centre: float = (BAND_TOP_PX + BAND_BOTTOM_PX) * 0.5
	_band_y = layout.wall_top_y + (band_centre - base.wall_top_y) * _scale
	_left_x = layout.left_x
	_right_x = layout.right_x
	_tank = Rect2(layout.left_x, layout.wall_top_y, layout.right_x - layout.left_x, layout.floor_y - layout.wall_top_y)
	var tank: PackedVector2Array = Effects.water_body_polygon(layout)
	_swim.polygon = tank
	_bite.polygon = tank
	_update()


## Moves the swimming shark's layer under `parent` at child `index` (the game:
## the world, right under the pieces and over the pool background). It keeps
## this view's coordinates (both sit at the world's origin).
func attach_swim_layer(parent: Node, index: int) -> void:
	if _swim.get_parent() != null:
		_swim.get_parent().remove_child(_swim)
	parent.add_child(_swim)
	parent.move_child(_swim, index)


## The swimming shark's layer (tests: its place in the draw order).
func swim_layer() -> Node2D:
	return _swim


# --- Signals from the SharkEvent ----------------------------------------------

## The warning starts (`shark_warning`): `target` is marked, the shark enters
## from `side` (-1 the left wall, +1 the right wall) and dives at the end of
## the `seconds` warning.
func show_warning(target: Node2D, side: int, seconds: float = 0.0) -> void:
	_end_bite()
	_side = -1 if side < 0 else 1
	_warning_s = seconds if seconds > 0.0 else WARNING_S
	_target = target
	_has_target = target != null
	_denied = false
	if target != null:
		_target_pos = target.position
		var radius: Variant = target.get("radius_px")
		_target_radius = float(radius) if radius != null else _target_radius
	_spot = _target_pos
	_mouth = mouth_spot(_spot)
	_phase = Phase.WARNING
	_time = 0.0
	_marker_time = 0.0
	_update()


## The bite (`shark_bit`): the open-mouth pose pops up on `at`. `prey`, when
## given, is the bitten creature's picture (the piece is already out of the
## game): it is taken over, shown in the open mouth and freed at the snap.
func show_bite(at: Vector2, prey: Node2D = null) -> void:
	_end_bite()
	_spot = at
	_mouth = mouth_spot(at)
	_has_target = false
	_target = null
	_denied = false
	_phase = Phase.BITE
	_time = 0.0
	_bite_time = 0.0
	if prey != null and is_instance_valid(prey):
		if prey.get_parent() != null:
			prey.get_parent().remove_child(prey)
		prey.position = at
		_prey_layer.add_child(prey)
		prey.reset_physics_interpolation()
		_prey = prey
	_update()


## Denied (`shark_denied`): the pose arrives at `at` with its mouth closed
## and shrugs; nothing pops.
func show_denied(at: Vector2) -> void:
	_end_bite()
	_spot = at
	_mouth = mouth_spot(at)
	_has_target = false
	_target = null
	_denied = true
	_phase = Phase.DENIED
	_time = 0.0
	_update()


## The shark swims out through the far wall (`shark_leaving`).
func show_leave(_from_side: int = 0) -> void:
	_phase = Phase.LEAVE
	_time = 0.0
	if _bite_time >= 0.0:
		_bite_time = _bite_s
	_update()


## The visit ended by itself (`shark_left`): nothing of the shark is shown;
## the last burps finish.
func end_visit() -> void:
	_phase = Phase.HIDDEN
	_time = 0.0
	_has_target = false
	_target = null
	_update()


## Cut (the whale celebration, the goal, a fail, Restart, leaving the
## level): the shark, the marker and the pose fade out over FADE_S; the bite
## effect and the creature's picture go at once.
func cancel() -> void:
	_end_bite()
	if _phase == Phase.HIDDEN or _phase == Phase.FADING:
		_update()
		return
	_fade_from = {
		"glide": _glide.modulate.a if _glide.visible else 0.0,
		"marker": _marker.modulate.a if _marker.visible else 0.0,
		"pose": _pose.modulate.a if _pose.visible else 0.0,
	}
	_has_target = false
	_target = null
	_phase = Phase.FADING
	_time = 0.0
	_update()


## Nothing shown, at once (a new attempt, the menu).
func clear() -> void:
	_end_bite()
	_phase = Phase.HIDDEN
	_time = 0.0
	_has_target = false
	_target = null
	_update()


func _end_bite() -> void:
	_bite_time = -1.0
	_free_prey()


func _free_prey() -> void:
	if _prey != null and is_instance_valid(_prey):
		if _prey.get_parent() != null:
			_prey.get_parent().remove_child(_prey)
		_prey.queue_free()
	_prey = null


# --- Time --------------------------------------------------------------------

func _process(delta: float) -> void:
	advance(delta)


## Advances the view by `delta` seconds (`_process`; tests call it directly).
func advance(delta: float) -> void:
	if _phase == Phase.HIDDEN and _bite_time < 0.0:
		return
	_time += delta
	_marker_time += delta
	if _bite_time >= 0.0:
		# The bite's clock follows the logic's: it holds at the end of the bite
		# until `shark_leaving` and runs on through the leave.
		if _phase == Phase.BITE:
			_bite_time = minf(_bite_time + delta, _bite_s)
		else:
			_bite_time += delta
		if _bite_time >= SNAP_AT:
			_free_prey()
		if _bite_time >= BITE_END and _phase != Phase.BITE and _phase != Phase.LEAVE:
			_bite_time = -1.0
	match _phase:
		Phase.BITE, Phase.DENIED:
			if _time >= _bite_s:
				# Held until `shark_leaving`.
				_time = _bite_s
		Phase.LEAVE:
			if _time >= _leave_s:
				_phase = Phase.HIDDEN
				_time = 0.0
		Phase.FADING:
			if _time >= FADE_S:
				_phase = Phase.HIDDEN
				_time = 0.0
	_update()


func _follow_target() -> void:
	var current: Variant = _target
	if target_source.is_valid():
		current = target_source.call()
	if current == null or not is_instance_valid(current) or not (current is Node2D):
		_has_target = false
		return
	var node: Node2D = current
	if not node.is_inside_tree() or node.is_queued_for_deletion():
		_has_target = false
		return
	_has_target = true
	_target_pos = node.position
	var radius: Variant = node.get("radius_px")
	if radius != null:
		_target_radius = float(radius)
	_spot = _target_pos
	_mouth = mouth_spot(_spot)


## The opaque drawing of the open and the closed bite pictures together (the
## union of their used rects), around the mouth, in pose px at scale 1 (the
## pictures are drawn at 1 / ART_EXPORT_SCALE, centred on the mouth).
static func pose_art_rect() -> Rect2:
	if _art_rect.has_area():
		return _art_rect
	var box: Rect2 = Rect2()
	var first: bool = true
	for texture: Texture2D in [MOUTH_OPEN_TEXTURE, MOUTH_CLOSED_TEXTURE]:
		var image: Image = texture.get_image()
		var used: Rect2 = Rect2(image.get_used_rect())
		used.position -= Vector2(image.get_size()) * 0.5
		box = used if first else box.merge(used)
		first = false
	_art_rect = Rect2(box.position / ART_EXPORT_SCALE, box.size / ART_EXPORT_SCALE)
	return _art_rect


## The box (pose px at scale 1, around the mouth) that the drawing can reach
## through the bite's motion: every squash of `bite_pose_at` (the pop to
## POP_TO, the snap's SNAP_SQUASH and its spring, the chew) and the denied
## shrug's tilt of SHRUG_DEG either way.
static func pose_reach_rect() -> Rect2:
	if _reach_rect.has_area():
		return _reach_rect
	var art: Rect2 = pose_art_rect()
	var corners: Array[Vector2] = [art.position, Vector2(art.end.x, art.position.y), art.end, Vector2(art.position.x, art.end.y)]
	var poses: Array[Transform2D] = []
	var b: float = 0.0
	while b <= BITE_END:
		poses.append(Transform2D(0.0, bite_pose_at(b)[0] as Vector2, 0.0, Vector2.ZERO))
		b += REACH_SAMPLE_S
	for tilt: float in [-deg_to_rad(SHRUG_DEG), deg_to_rad(SHRUG_DEG)]:
		poses.append(Transform2D(tilt, Vector2.ONE, 0.0, Vector2.ZERO))
	var reach: Rect2 = art
	for pose: Transform2D in poses:
		for corner: Vector2 in corners:
			reach = reach.expand(pose * corner)
	_reach_rect = reach
	return _reach_rect


## Where the pose's mouth goes for a target at `at`: `at`, moved in just
## enough that the whole pose at its largest (`pose_reach_rect` x `_scale`)
## stays inside the tank: off the walls and the floor (and their rounded
## corners) and under the surface. Without a layout yet: `at`.
func mouth_spot(at: Vector2) -> Vector2:
	if not _tank.has_area():
		return at
	var reach: Rect2 = pose_reach_rect()
	reach = Rect2(reach.position * _scale, reach.size * _scale)
	var margin: float = POSE_MARGIN_PX * _scale
	# A box corner this far in from a rounded floor corner lies on its arc.
	var corner: float = PoolView.CORNER_RADIUS * (1.0 - sqrt(0.5))
	var low: Vector2 = Vector2(_tank.position.x + margin + corner - reach.position.x, _tank.position.y + margin - reach.position.y)
	var high: Vector2 = Vector2(_tank.end.x - margin - corner - reach.end.x, _tank.end.y - margin - corner - reach.end.y)
	var x: float = clampf(at.x, low.x, high.x) if low.x <= high.x else (low.x + high.x) * 0.5
	var y: float = clampf(at.y, low.y, high.y) if low.y <= high.y else (low.y + high.y) * 0.5
	return Vector2(x, y)


func _update() -> void:
	if _phase == Phase.WARNING:
		_follow_target()
	_update_glide()
	_update_marker()
	_update_pose()
	_update_prey()
	_update_front_burp()
	_apply_visibility()
	_fx.queue_redraw()


## +1 when the shark faces right (it entered from the left wall), -1 left.
func facing() -> int:
	return -_side


## The dive's share now (0 to 1, squared: it accelerates); 0 outside the
## warning and with Reduce Motion.
func dive_share() -> float:
	if _phase != Phase.WARNING or reduce_motion:
		return 0.0
	var share: float = clampf((_time - (_warning_s - DIVE_S)) / DIVE_S, 0.0, 1.0)
	return share * share


## Seconds the swimming shark has swum out in the leave (negative while the
## pose is still leaving, before SWIM_AT of a bite or POSE_EXIT_S into a
## denied leave).
func swim_time() -> float:
	if _phase != Phase.LEAVE:
		return -1.0
	if _denied or _bite_time < 0.0:
		return _time - POSE_EXIT_S
	return _bite_time - SWIM_AT


func _update_glide() -> void:
	var alpha: float = 0.0
	var x: float = _spot.x
	var y: float = _band_y
	var tilt: float = 0.0
	var grow: float = 1.0
	var face: float = float(facing())
	match _phase:
		Phase.WARNING:
			alpha = clampf(_time / FADE_S, 0.0, 1.0)
			if not reduce_motion:
				var entry_x: float = _left_x if _side < 0 else _right_x
				var glide: float = clampf(_time / GLIDE_S, 0.0, 1.0)
				x = lerpf(entry_x, _spot.x, ease(glide, 0.4))
				var dive: float = dive_share()
				# The dive ends where the pose's mouth will be.
				x = lerpf(x, _mouth.x, dive)
				y = lerpf(y + sin(TAU * BOB_HZ * _time) * BOB_PX * _scale, _mouth.y, dive)
				tilt = face * DIVE_TILT * dive
				grow = 1.0 + DIVE_GROW * dive
		Phase.LEAVE:
			# Reduce Motion: the pose fades out where it is and no shark swims.
			if not reduce_motion:
				var since: float = swim_time()
				var length: float = _bite_s + _leave_s - SWIM_AT
				if _denied or _bite_time < 0.0:
					length = _leave_s - POSE_EXIT_S
				var swim: float = clampf(since / maxf(length, 0.001), 0.0, 1.0)
				if since > 0.0 and swim < 1.0:
					var half: float = GLIDE_PX * 0.5 * _scale
					var exit_x: float = (_right_x if _side < 0 else _left_x) + half * face
					x = lerpf(_mouth.x, exit_x, swim * swim)
					y = lerpf(_mouth.y, _band_y, swim)
					tilt = -face * LEAVE_TILT * (1.0 - swim)
					alpha = clampf(since / SWIM_FADE_IN_S, 0.0, 1.0)
		Phase.FADING:
			alpha = float(_fade_from.get("glide", 0.0)) * clampf(1.0 - _time / FADE_S, 0.0, 1.0)
			x = _glide.position.x
			y = _glide.position.y
			tilt = _glide.rotation
			grow = glide_scale()
	_glide.position = Vector2(x, y)
	_glide.rotation = tilt
	var size: float = GLIDE_PX * _scale / float(GLIDE_TEXTURE.get_width()) * grow
	_glide.scale = Vector2(size, size)
	# The art faces right: an entry from the right wall swims left.
	_glide.flip_h = _side > 0
	_glide.modulate.a = alpha


func _update_marker() -> void:
	var alpha: float = 0.0
	if _phase == Phase.WARNING and _has_target:
		alpha = clampf(_marker_time / MARKER_FADE_S, 0.0, 1.0)
		_marker.position = _target_pos
	elif _phase == Phase.FADING:
		alpha = float(_fade_from.get("marker", 0.0)) * clampf(1.0 - _time / FADE_S, 0.0, 1.0)
	var size: float = (_target_radius + MARKER_GAP_PX * _scale) / MARKER_RING_PX
	var pulse: float = 1.0
	if not reduce_motion and _phase == Phase.WARNING:
		pulse = lerpf(1.0, MARKER_PULSE_SCALE, 0.5 - 0.5 * cos(TAU * _pulse_hz * _marker_time))
	_marker.scale = Vector2(size, size) * pulse
	_marker.modulate.a = alpha


## The elastic spring of the snap (0 to 1 with an overshoot).
static func spring(x: float) -> float:
	if x <= 0.0:
		return 0.0
	return 1.0 - pow(2.0, -9.0 * x) * cos(x * 16.0)


## The pose's scale (x, y) and alpha at `b` seconds after a bite (motion).
static func bite_pose_at(b: float) -> Array:
	var squash: Vector2 = Vector2.ONE
	var alpha: float = 1.0
	if b < SNAP_AT:
		squash = Vector2.ONE * lerpf(POP_FROM, POP_TO, ease(clampf(b / POP_S, 0.0, 1.0), 0.3))
	elif b < SNAP_AT + SNAP_S:
		var k: float = spring((b - SNAP_AT) / SNAP_S)
		squash = Vector2(lerpf(SNAP_SQUASH.x, 1.0, k), lerpf(SNAP_SQUASH.y, 1.0, k))
	elif b >= CHEW_AT:
		var q: float = clampf((b - CHEW_AT) / CHEW_S, 0.0, 1.0)
		var wobble: float = sin(q * TAU * CHEW_CYCLES) * (1.0 - q)
		squash = Vector2(1.0 + CHEW_AMOUNT * wobble, 1.0 - CHEW_AMOUNT * wobble)
	# The exit: it shrinks away about the mouth, gone at SWIM_AT.
	var exit: float = clampf((b - LEAVE_AT) / POSE_EXIT_S, 0.0, 1.0)
	squash *= lerpf(1.0, POSE_EXIT_SCALE, exit)
	alpha = 0.0 if b >= SWIM_AT else 1.0 - exit
	return [squash, alpha]


func _update_pose() -> void:
	var alpha: float = 0.0
	var squash: Vector2 = Vector2.ONE
	var tilt: float = 0.0
	var open: bool = false
	if _bite_time >= 0.0 and (_phase == Phase.BITE or _phase == Phase.LEAVE):
		open = _bite_time < SNAP_AT
		if reduce_motion:
			if _phase == Phase.BITE:
				alpha = clampf(_bite_time / POSE_FADE_IN_S, 0.0, 1.0)
			else:
				alpha = 1.0 - clampf(_time / maxf(_leave_s * POSE_FADE_OUT_SHARE, 0.001), 0.0, 1.0)
		else:
			var state: Array = bite_pose_at(_bite_time)
			squash = state[0]
			alpha = state[1]
	else:
		match _phase:
			Phase.DENIED:
				alpha = clampf(_time / POSE_FADE_IN_S, 0.0, 1.0) if reduce_motion else 1.0
				if not reduce_motion:
					squash = Vector2.ONE * lerpf(SURGE_FROM, 1.0, ease(clampf(_time / SURGE_S, 0.0, 1.0), 0.3))
					tilt = deg_to_rad(SHRUG_DEG) * sin(TAU * _time / maxf(_bite_s, 0.001))
			Phase.LEAVE:
				if reduce_motion:
					var fade: float = _leave_s * POSE_FADE_OUT_SHARE
					alpha = clampf(1.0 - _time / maxf(fade, 0.001), 0.0, 1.0)
				else:
					# The same exit as a bite's, then the swim (`swim_time`).
					var exit: float = clampf(_time / POSE_EXIT_S, 0.0, 1.0)
					alpha = 0.0 if _time >= POSE_EXIT_S else 1.0 - exit
					squash = Vector2.ONE * lerpf(1.0, POSE_EXIT_SCALE, exit)
			Phase.FADING:
				alpha = float(_fade_from.get("pose", 0.0)) * clampf(1.0 - _time / FADE_S, 0.0, 1.0)
				squash = _pose.scale / maxf(_scale, 0.0001)
				tilt = _pose.rotation
				open = _mouth_open.visible
	_mouth_open.visible = open
	_mouth_closed.visible = not open
	_pose.position = _mouth
	_pose.scale = squash * _scale
	_pose.rotation = tilt
	_pose.modulate.a = alpha


func _update_prey() -> void:
	if _prey == null or not is_instance_valid(_prey):
		return
	_prey.position = _spot
	var shrink: float = 1.0
	if not reduce_motion:
		# From its own place into the (moved-in) mouth while it shrinks.
		var share: float = clampf(_bite_time / PREY_SHRINK_S, 0.0, 1.0)
		_prey.position = _spot.lerp(_mouth, ease(share, 0.5))
		shrink = lerpf(1.0, PREY_SHRINK_TO, share)
	_prey.scale = Vector2(shrink, shrink)


func _update_front_burp() -> void:
	var share: float = -1.0
	if _bite_time >= 0.0 and not reduce_motion:
		share = (_bite_time - FRONT_BURP_AT) / FRONT_BURP_S
	_front_burp.visible = share > 0.0 and share < 1.0
	if not _front_burp.visible:
		return
	_front_burp.position = _mouth + Vector2(sin(share * 6.0) * FRONT_BURP_SWAY_PX, -FRONT_BURP_LIFT_PX - FRONT_BURP_RISE_PX * share) * _scale
	var size: float = FRONT_BURP_PX * _scale / float(BUBBLE_TEXTURE.get_width())
	_front_burp.scale = Vector2(size, size)
	_front_burp.modulate.a = clampf((1.0 - share) / 0.3, 0.0, 1.0)


func _apply_visibility() -> void:
	_pose.visible = _pose.modulate.a > 0.0
	# Never two sharks at once: the pose wins.
	if _pose.visible:
		_glide.modulate.a = 0.0
	_glide.visible = _glide.modulate.a > 0.0
	_swim.visible = _glide.visible
	_marker.visible = _marker.modulate.a > 0.0
	var fx_on: bool = _bite_time >= 0.0
	_bite.visible = _pose.visible or fx_on or (_prey != null and is_instance_valid(_prey))
	visible = _phase != Phase.HIDDEN or fx_on


# --- The bite effect (drawn by %Fx, behind the pose) --------------------------

## Seconds since the snap (negative before it, -1 with no bite).
func _snap_time() -> float:
	return _bite_time - SNAP_AT if _bite_time >= 0.0 else -1.0


## A burp's size (px at the base layout) by index: today's 12 to 28 px.
func burp_px(index: int) -> float:
	var count: int = maxi(_burp_count, 1)
	var share: float = float((index * 3) % count) / float(maxi(count - 1, 1))
	return lerpf(BURP_MIN_PX, BURP_MAX_PX, share)


## A droplet's width (px at the base layout) by index: 40 to 56.
static func droplet_px(index: int) -> float:
	return DROPLET_MIN_PX + float((index * 5) % 17)


## A burp's life (s) by index.
static func burp_life(index: int) -> float:
	return BURP_S + 0.03 * float(index % 4)


## Burp `index`'s offset from the mouth (px at the base layout) at `c` s after
## the snap, and its alpha: [Vector2, float].
func burp_at(index: int, c: float) -> Array:
	var count: int = maxi(_burp_count, 1)
	var angle: float = TAU * float(index) / float(count) + 0.3
	var u: float = clampf(c / burp_life(index), 0.0, 1.0)
	var e: float = 1.0 - pow(1.0 - u, 2.0)
	var out: float = BURP_FROM_PX + (BURP_OUT_PX + 13.0 * float(index * 4 % 7)) * e
	var offset: Vector2 = Vector2.from_angle(angle) * out + Vector2(sin(u * 5.0 + float(index)) * 8.0, -BURP_RISE_PX * u)
	return [offset, clampf((1.0 - u) / 0.4, 0.0, 1.0)]


## Today's ring burp `index` (Reduce Motion) at `b` s after the bite: offset
## from the mouth in world px and alpha.
func ring_burp_at(index: int, b: float) -> Array:
	var count: int = maxi(_burp_count, 1)
	var direction: Vector2 = Vector2.from_angle(TAU * float(index) / float(count) - PI * 0.5)
	var share: float = clampf(b / RING_BURP_S, 0.0, 1.0)
	var travel: float = 1.0 - pow(1.0 - share, 2.0)
	var from: Vector2 = direction * _target_radius * 0.6
	var to: Vector2 = direction * (_target_radius + RING_BURP_TRAVEL_PX * _scale) + Vector2(0.0, -RING_BURP_RISE_PX * _scale)
	return [from.lerp(to, travel), clampf((1.0 - share) / 0.5, 0.0, 1.0)]


## Droplet `index`'s offset from the mouth (px at the base layout), its
## rotation and alpha at `c` s after the snap: [Vector2, float, float].
static func droplet_at(index: int, c: float) -> Array:
	var side: float = -1.0 if index % 2 == 0 else 1.0
	var row: float = float(index / 2)
	var velocity: Vector2 = Vector2(side * (180.0 + 110.0 * row), -760.0 + 130.0 * row)
	var t: float = clampf(c, 0.0, DROPLET_S)
	var start: Vector2 = Vector2(side * (60.0 + 32.0 * row), -110.0 + 45.0 * row)
	var offset: Vector2 = start + velocity * t + Vector2(0.0, 0.5 * DROPLET_GRAVITY * t * t)
	var heading: float = (velocity + Vector2(0.0, DROPLET_GRAVITY * t)).angle() + PI * 1.5
	return [offset, heading, 1.0 - clampf((c / DROPLET_S - 0.7) / 0.3, 0.0, 1.0)]


## Stroke `index`'s centre offset from the mouth (px at the base layout), its
## angle and scale at `c` s after the snap: [Vector2, float, float].
static func stroke_at(index: int, c: float) -> Array:
	var angle: float = TAU * (float(index) + 0.5) / float(STROKES)
	var u: float = clampf(c / STROKE_S, 0.0, 1.0)
	var reach: float = lerpf(STROKE_FROM_PX, STROKE_TO_PX, 1.0 - pow(1.0 - u, 2.0))
	var offset: Vector2 = Vector2(0.0, -STROKE_LIFT_PX) + Vector2.from_angle(angle) * reach
	var size: float = (1.0 if index % 2 == 0 else STROKE_SHORT) * (1.0 - u * u)
	return [offset, angle, size]


## The ring's box (px at the base layout) and alpha at `c` s after the snap.
static func ring_at(c: float) -> Vector2:
	var u: float = clampf(c / RING_S, 0.0, 1.0)
	return Vector2(lerpf(RING_FROM_PX, RING_TO_PX, 1.0 - pow(1.0 - u, 2.0)), RING_ALPHA * (1.0 - u))


## What the bite effect draws now: {"ring": 0 or 1, "strokes", "droplets",
## "burps"} (tests, QA).
func fx_counts() -> Dictionary:
	var counts: Dictionary = {"ring": 0, "strokes": 0, "droplets": 0, "burps": 0}
	if _bite_time < 0.0:
		return counts
	var c: float = _snap_time()
	if reduce_motion:
		if _bite_time >= SNAP_AT and _bite_time < SNAP_AT + RING_BURP_S:
			counts["burps"] = maxi(_burp_count, 0)
		return counts
	if c < 0.0:
		return counts
	counts["ring"] = 1 if c < RING_S else 0
	counts["strokes"] = STROKES if c < STROKE_S else 0
	counts["droplets"] = DROPLETS if c < DROPLET_S else 0
	var burps: int = 0
	for index: int in maxi(_burp_count, 0):
		if c < burp_life(index):
			burps += 1
	counts["burps"] = burps
	return counts


## The world positions of what the bite effect draws now (tests: the tank
## bound is the clip; these show where each item would be).
func fx_positions() -> Array[Vector2]:
	var points: Array[Vector2] = []
	var counts: Dictionary = fx_counts()
	var c: float = _snap_time()
	if reduce_motion:
		for index: int in int(counts["burps"]):
			points.append(_mouth + (ring_burp_at(index, _bite_time - SNAP_AT)[0] as Vector2))
		return points
	if int(counts["ring"]) > 0:
		points.append(_mouth)
	if int(counts["strokes"]) > 0:
		for index: int in STROKES:
			points.append(_mouth + (stroke_at(index, c)[0] as Vector2) * _scale)
	if int(counts["droplets"]) > 0:
		for index: int in DROPLETS:
			points.append(_mouth + (droplet_at(index, c)[0] as Vector2) * _scale)
	for index: int in maxi(_burp_count, 0):
		if c < burp_life(index):
			points.append(_mouth + (burp_at(index, c)[0] as Vector2) * _scale)
	return points


func _draw_fx() -> void:
	if _bite_time < 0.0:
		return
	var c: float = _snap_time()
	if reduce_motion:
		# Today's ring of burps from the snap on, nothing else.
		var b: float = _bite_time - SNAP_AT
		if b < 0.0 or b >= RING_BURP_S:
			return
		for index: int in maxi(_burp_count, 0):
			var state: Array = ring_burp_at(index, b)
			_draw_sprite(BUBBLE_TEXTURE, _mouth + (state[0] as Vector2), 0.0, burp_px(index) * _scale, float(state[1]))
		return
	if c < 0.0:
		return
	if c < RING_S:
		var ring: Vector2 = ring_at(c)
		_draw_sprite(RING_TEXTURE, _mouth, 0.0, ring.x * _scale, ring.y)
	if c < STROKE_S:
		for index: int in STROKES:
			var stroke: Array = stroke_at(index, c)
			var size: float = float(stroke[2]) * _scale
			if size <= 0.0:
				continue
			var colour: Color = STROKE_CREAM if index % 2 == 0 else Color.WHITE
			var long: float = STROKE_LONG_PX * size
			var wide: float = STROKE_WIDE_PX * 0.5 * size
			var points: PackedVector2Array = PackedVector2Array([
				Vector2(-long * 0.5, 0.0), Vector2(-long * 0.5 + long * 0.37, -wide),
				Vector2(long * 0.5, 0.0), Vector2(-long * 0.5 + long * 0.37, wide),
			])
			_fx.draw_set_transform(_mouth + (stroke[0] as Vector2) * _scale, float(stroke[1]), Vector2.ONE)
			_fx.draw_colored_polygon(points, colour)
		_fx.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if c < DROPLET_S:
		for index: int in DROPLETS:
			var drop: Array = droplet_at(index, c)
			_draw_sprite(DROPLET_TEXTURE, _mouth + (drop[0] as Vector2) * _scale, float(drop[1]), droplet_px(index) * _scale, float(drop[2]))
	for index: int in maxi(_burp_count, 0):
		if c >= burp_life(index):
			continue
		var burp: Array = burp_at(index, c)
		_draw_sprite(BUBBLE_TEXTURE, _mouth + (burp[0] as Vector2) * _scale, 0.0, burp_px(index) * _scale, float(burp[1]))


## `texture` drawn `width` px wide (its own aspect), centred on `at`, turned
## by `angle`, at `alpha`.
func _draw_sprite(texture: Texture2D, at: Vector2, angle: float, width: float, alpha: float) -> void:
	if alpha <= 0.0 or width <= 0.0:
		return
	var size: Vector2 = Vector2(width, width * float(texture.get_height()) / float(texture.get_width()))
	_fx.draw_set_transform(at, angle, Vector2.ONE)
	_fx.draw_texture_rect(texture, Rect2(-size * 0.5, size), false, Color(1.0, 1.0, 1.0, alpha))
	_fx.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# --- Queries (tests, QA) -----------------------------------------------------

func phase() -> Phase:
	return _phase


## Seconds since the bite, or -1 with no bite on screen.
func bite_time() -> float:
	return _bite_time


func is_silhouette_visible() -> bool:
	return _swim.visible and _glide.visible and _glide.modulate.a > 0.0


func is_marker_visible() -> bool:
	return _marker.visible and _marker.modulate.a > 0.0


func is_pose_visible() -> bool:
	return _bite.visible and _pose.visible and _pose.modulate.a > 0.0


## True when the pose shows the open mouth, false for the closed one.
func is_mouth_open() -> bool:
	return _mouth_open.visible and not _mouth_closed.visible


func silhouette_position() -> Vector2:
	return _glide.position


func silhouette_alpha() -> float:
	return _glide.modulate.a if _glide.visible else 0.0


## The swimming shark's turn in radians (+ clockwise).
func silhouette_rotation() -> float:
	return _glide.rotation


## True when the shark faces left (an entry from the right wall).
func silhouette_faces_left() -> bool:
	return _glide.flip_h


## The swimming shark's drawn width now (px).
func silhouette_width() -> float:
	return float(GLIDE_TEXTURE.get_width()) * _glide.scale.x


## The swimming shark's size share (1 = GLIDE_PX x the pool's scale).
func glide_scale() -> float:
	return _glide.scale.x * float(GLIDE_TEXTURE.get_width()) / maxf(GLIDE_PX * _scale, 0.0001)


func marker_position() -> Vector2:
	return _marker.position


func marker_scale() -> float:
	return _marker.scale.x


func pose_position() -> Vector2:
	return _pose.position


## Where the pose's mouth is (the target's spot moved in; the effect, the
## burps and the leave start there).
func mouth_position() -> Vector2:
	return _mouth


## The corners of the pose's opaque drawing (`pose_art_rect`) in the world as
## it is drawn now: its place, scale, squash and tilt.
func pose_corners() -> PackedVector2Array:
	var art: Rect2 = pose_art_rect()
	var xf: Transform2D = _pose.transform
	return PackedVector2Array([xf * art.position, xf * Vector2(art.end.x, art.position.y), xf * art.end, xf * Vector2(art.position.x, art.end.y)])


func pose_scale() -> float:
	return _pose.scale.x / maxf(_scale, 0.0001)


## The pose's (x, y) scale share (the squash).
func pose_squash() -> Vector2:
	return _pose.scale / maxf(_scale, 0.0001)


func pose_alpha() -> float:
	return _pose.modulate.a if _pose.visible else 0.0


## The bitten creature's picture while it shows (or null).
func prey() -> Node2D:
	return _prey if _prey != null and is_instance_valid(_prey) else null


## The burps alive now (the leave's one burp not counted).
func burp_count() -> int:
	return int(fx_counts()["burps"])


func is_front_burp_visible() -> bool:
	return _front_burp.visible and _bite.visible


## The band the shark swims in, as a y in the world.
func band_y() -> float:
	return _band_y


## The clip of the bite and of the swimming shark (the tank's water body).
func bite_clip() -> Polygon2D:
	return _bite
