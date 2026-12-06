class_name SharkView
extends Node2D
## The hungry shark on screen (m3-design.md 5.2, 7.4, 8.1; style sheet 21;
## SOU-164). Purely cosmetic: it follows the `SharkEvent` signals and never
## decides anything. It sits in the world above the pieces, at the world's
## origin, so its coordinates are the pieces' coordinates. It is a Node2D of
## sprites: nothing here can catch a touch, and a Pop tap on the marked piece
## works as on any piece.
##
## - **Warning** (3.0 s): the navy silhouette (`hungry_shark_glide.svg`, 35 %,
##   facing its swim direction) glides in from the entry wall over GLIDE_S in
##   the band of 7.4 (y 380 to 550 at 1080 x 1920, scaled with the pool) and
##   then follows the target's x; the marker (`hungry_shark_marker.svg`, a
##   magenta ring with the fin badge) sits on the target, follows it, is
##   scaled to (piece radius + 10 px) / 108 and pulses at
##   `shark_ring_pulse_hz`. It goes when the target goes.
## - **Bite** (0.35 s): the round front pose (`hungry_shark_bite_body.svg`
##   with `_mouth_open.svg`, the big "O", no teeth) surges onto the target's
##   spot, mouth over the piece; `shark_gulp_particles` burp bubbles
##   (`hungry_shark_burp_bubble.svg`, 12 to 28 px) pop out in a ring and one
##   burp bubble rises from the mouth.
## - **Denied** (0.35 s): the same pose with `_mouth_closed.svg`, a shrug.
## - **Leave** (0.6 s): the pose fades, the silhouette swims out through the
##   far wall.
##
## Reduce Motion: no glide, no swim, no surge, no shrug, no pulse: the
## silhouette and the pose only fade in and out where they are; the marker
## stays. Time runs in `_process`, so Pause (a paused tree) freezes it.

enum Phase { HIDDEN, WARNING, BITE, DENIED, LEAVE, FADING }

const GLIDE_TEXTURE: Texture2D = preload("res://assets/levels/hungry_shark_glide.svg")
const BODY_TEXTURE: Texture2D = preload("res://assets/levels/hungry_shark_bite_body.svg")
const MOUTH_OPEN_TEXTURE: Texture2D = preload("res://assets/levels/hungry_shark_bite_mouth_open.svg")
const MOUTH_CLOSED_TEXTURE: Texture2D = preload("res://assets/levels/hungry_shark_bite_mouth_closed.svg")
const MARKER_TEXTURE: Texture2D = preload("res://assets/levels/hungry_shark_marker.svg")
const BURP_TEXTURE: Texture2D = preload("res://assets/levels/hungry_shark_burp_bubble.svg")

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
## The silhouette's glide in from the entry wall, its fade, and a slow swim
## bob (amplitude at the base layout, frequency).
const GLIDE_S: float = 1.2
const FADE_S: float = 0.3
const BOB_PX: float = 6.0
const BOB_HZ: float = 0.8
## The bite pose: the mouth's centre on the 360 px export, relative to the
## texture's centre (source (256, 384) on a 512 canvas), so the mouth is put
## over the piece. The surge grows the pose from SURGE_FROM over SURGE_S.
const MOUTH_OFFSET_PX: Vector2 = Vector2(0.0, 90.0)
const SURGE_FROM: float = 0.55
const SURGE_S: float = 0.18
const POSE_FADE_IN_S: float = 0.08
## The denied shrug: a tilt to each side over the arrival.
const SHRUG_DEG: float = 8.0
## In the leave the pose fades over this share of `shark_leave_s`.
const POSE_FADE_OUT_SHARE: float = 0.4
## Burp bubbles: sizes on screen at the base layout (the art: 12 to 28 px of
## a 64 px canvas), travel past the piece's edge, rise, lifetime.
const BURP_CANVAS_PX: float = 64.0
const BURP_MIN_PX: float = 12.0
const BURP_MAX_PX: float = 28.0
const BURP_TRAVEL_PX: float = 46.0
const BURP_RISE_PX: float = 30.0
const BURP_LIFE_S: float = 0.6
## The one burp bubble that rises from the mouth: size, rise, lifetime.
const MOUTH_BURP_PX: float = 28.0
const MOUTH_BURP_RISE_PX: float = 120.0
const MOUTH_BURP_LIFE_S: float = 0.8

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
var _bite_s: float = 0.35
var _leave_s: float = 0.6
var _scale: float = 1.0
var _band_y: float = 0.0
var _left_x: float = 0.0
var _right_x: float = 0.0
## Live burp bubbles: {"sprite": Sprite2D, "from": Vector2, "to": Vector2,
## "age": float, "life": float, "scale": float}.
var _burps: Array[Dictionary] = []

@onready var _silhouette: Sprite2D = %Silhouette
@onready var _marker: Sprite2D = %Marker
@onready var _pose: Node2D = %Pose
@onready var _body: Sprite2D = %Body
@onready var _mouth_open: Sprite2D = %MouthOpen
@onready var _mouth_closed: Sprite2D = %MouthClosed
@onready var _burp_layer: Node2D = %Burps


func _ready() -> void:
	_silhouette.texture = GLIDE_TEXTURE
	_marker.texture = MARKER_TEXTURE
	_body.texture = BODY_TEXTURE
	_mouth_open.texture = MOUTH_OPEN_TEXTURE
	_mouth_closed.texture = MOUTH_CLOSED_TEXTURE
	for sprite: Sprite2D in [_body, _mouth_open, _mouth_closed]:
		sprite.offset = -MOUTH_OFFSET_PX
	_update()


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
	_silhouette.scale = Vector2(_scale, _scale)
	_pose.scale = Vector2(_scale, _scale)
	_update()


# --- Signals from the SharkEvent ----------------------------------------------

## The warning starts (`shark_warning`): `target` is marked, the shark enters
## from `side` (-1 the left wall, +1 the right wall).
func show_warning(target: Node2D, side: int, _seconds: float = 0.0) -> void:
	_clear_burps()
	_side = -1 if side < 0 else 1
	_target = target
	_has_target = target != null
	if target != null:
		_target_pos = target.position
		var radius: Variant = target.get("radius_px")
		_target_radius = float(radius) if radius != null else _target_radius
	_spot = _target_pos
	_phase = Phase.WARNING
	_time = 0.0
	_marker_time = 0.0
	_update()


## The bite (`shark_bit`): the open-mouth pose surges onto `at` and the burp
## bubbles pop out.
func show_bite(at: Vector2) -> void:
	_spot = at
	_has_target = false
	_target = null
	_phase = Phase.BITE
	_time = 0.0
	_spawn_burps(at)
	_update()


## Denied (`shark_denied`): the pose arrives at `at` with its mouth closed
## and shrugs; nothing pops.
func show_denied(at: Vector2) -> void:
	_spot = at
	_has_target = false
	_target = null
	_phase = Phase.DENIED
	_time = 0.0
	_update()


## The shark swims out through the far wall (`shark_leaving`).
func show_leave(_from_side: int = 0) -> void:
	_phase = Phase.LEAVE
	_time = 0.0
	_update()


## The visit ended by itself (`shark_left`): nothing shown (the burps finish).
func end_visit() -> void:
	_phase = Phase.HIDDEN
	_time = 0.0
	_has_target = false
	_target = null
	_update()


## Cut (the whale celebration, the goal, a fail, Restart, leaving the
## level): everything fades out over FADE_S and the burps go at once.
func cancel() -> void:
	_clear_burps()
	if _phase == Phase.HIDDEN or _phase == Phase.FADING:
		return
	_fade_from = {
		"silhouette": _silhouette.modulate.a if _silhouette.visible else 0.0,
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
	_clear_burps()
	_phase = Phase.HIDDEN
	_time = 0.0
	_has_target = false
	_target = null
	_update()


# --- Time --------------------------------------------------------------------

func _process(delta: float) -> void:
	advance(delta)


## Advances the view by `delta` seconds (`_process`; tests call it directly).
func advance(delta: float) -> void:
	if _phase == Phase.HIDDEN and _burps.is_empty():
		return
	_time += delta
	_marker_time += delta
	match _phase:
		Phase.BITE, Phase.DENIED:
			if _time >= _bite_s:
				# Held until `shark_leaving`; the pose stays at its full size.
				_time = _bite_s
		Phase.LEAVE:
			if _time >= _leave_s:
				_phase = Phase.HIDDEN
				_time = 0.0
		Phase.FADING:
			if _time >= FADE_S:
				_phase = Phase.HIDDEN
				_time = 0.0
	_step_burps(delta)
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


func _update() -> void:
	if _phase == Phase.WARNING:
		_follow_target()
	_update_silhouette()
	_update_marker()
	_update_pose()
	_apply_visibility()


func _update_silhouette() -> void:
	var alpha: float = 0.0
	var x: float = _spot.x
	var y: float = _band_y
	match _phase:
		Phase.WARNING:
			alpha = clampf(_time / FADE_S, 0.0, 1.0)
			if not reduce_motion:
				var entry_x: float = _left_x if _side < 0 else _right_x
				var glide: float = clampf(_time / GLIDE_S, 0.0, 1.0)
				x = lerpf(entry_x, _spot.x, ease(glide, 0.4))
				y += sin(TAU * BOB_HZ * _time) * BOB_PX * _scale
		Phase.LEAVE:
			var share: float = clampf(_time / maxf(_leave_s, 0.001), 0.0, 1.0)
			if reduce_motion:
				alpha = 1.0 - share
			else:
				var far: float = _right_x if _side < 0 else _left_x
				var half: float = GLIDE_TEXTURE.get_width() * 0.5 * _scale
				var exit_x: float = far + half * float(-_side)
				x = lerpf(_spot.x, exit_x, ease(share, 1.8))
				alpha = clampf(share / 0.15, 0.0, 1.0) * clampf((1.0 - share) / 0.3, 0.0, 1.0)
		Phase.FADING:
			alpha = float(_fade_from.get("silhouette", 0.0)) * clampf(1.0 - _time / FADE_S, 0.0, 1.0)
			x = _silhouette.position.x
			y = _silhouette.position.y
	_silhouette.position = Vector2(x, y)
	# The art faces right: an entry from the right wall swims left.
	_silhouette.flip_h = _side > 0
	_silhouette.modulate.a = alpha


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


func _update_pose() -> void:
	var alpha: float = 0.0
	var grow: float = 1.0
	var tilt: float = 0.0
	match _phase:
		Phase.BITE, Phase.DENIED:
			# The surge is the entrance; with Reduce Motion a quick plain fade.
			alpha = clampf(_time / POSE_FADE_IN_S, 0.0, 1.0) if reduce_motion else 1.0
			if not reduce_motion:
				grow = lerpf(SURGE_FROM, 1.0, ease(clampf(_time / SURGE_S, 0.0, 1.0), 0.3))
				if _phase == Phase.DENIED:
					tilt = deg_to_rad(SHRUG_DEG) * sin(TAU * _time / maxf(_bite_s, 0.001))
		Phase.LEAVE:
			var fade: float = _leave_s * POSE_FADE_OUT_SHARE
			alpha = clampf(1.0 - _time / maxf(fade, 0.001), 0.0, 1.0)
			if not reduce_motion:
				grow = lerpf(1.0, 0.8, clampf(_time / maxf(fade, 0.001), 0.0, 1.0))
		Phase.FADING:
			alpha = float(_fade_from.get("pose", 0.0)) * clampf(1.0 - _time / FADE_S, 0.0, 1.0)
			grow = _pose.scale.x / maxf(_scale, 0.0001)
	if _phase != Phase.LEAVE and _phase != Phase.FADING:
		_mouth_open.visible = _phase != Phase.DENIED
		_mouth_closed.visible = _phase == Phase.DENIED
	_pose.position = _spot
	_pose.scale = Vector2(_scale, _scale) * grow
	_pose.rotation = tilt
	_pose.modulate.a = alpha


func _apply_visibility() -> void:
	_silhouette.visible = _silhouette.modulate.a > 0.0
	_marker.visible = _marker.modulate.a > 0.0
	_pose.visible = _pose.modulate.a > 0.0
	visible = _phase != Phase.HIDDEN or not _burps.is_empty()


# --- Burp bubbles ------------------------------------------------------------

func _spawn_burps(at: Vector2) -> void:
	_clear_burps()
	var count: int = maxi(_burp_count, 0)
	for index: int in count:
		var angle: float = TAU * float(index) / float(maxi(count, 1)) - PI * 0.5
		var direction: Vector2 = Vector2.from_angle(angle)
		# Sizes step evenly through 12 to 28 px, so the ring reads as a burp.
		var share: float = float((index * 3) % maxi(count, 1)) / float(maxi(count - 1, 1))
		var pixels: float = lerpf(BURP_MIN_PX, BURP_MAX_PX, share) * _scale
		var from: Vector2 = at + direction * _target_radius * 0.6
		var to: Vector2 = at + direction * (_target_radius + BURP_TRAVEL_PX * _scale) + Vector2(0.0, -BURP_RISE_PX * _scale)
		_add_burp(from, to, pixels, BURP_LIFE_S)
	# One burp bubble rises from the mouth (8.1), not counted in the ring.
	if not reduce_motion:
		var mouth: Vector2 = at
		_add_burp(mouth, mouth + Vector2(0.0, -MOUTH_BURP_RISE_PX * _scale), MOUTH_BURP_PX * _scale, MOUTH_BURP_LIFE_S, true)


func _add_burp(from: Vector2, to: Vector2, pixels: float, life: float, from_mouth: bool = false) -> void:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = BURP_TEXTURE
	var size: float = pixels / BURP_CANVAS_PX
	sprite.scale = Vector2(size, size)
	sprite.position = from
	_burp_layer.add_child(sprite)
	_burps.append({"sprite": sprite, "from": from, "to": to, "age": 0.0, "life": life, "scale": size, "mouth": from_mouth})


func _step_burps(delta: float) -> void:
	var alive: Array[Dictionary] = []
	for burp: Dictionary in _burps:
		var sprite: Sprite2D = burp["sprite"]
		burp["age"] = float(burp["age"]) + delta
		var share: float = float(burp["age"]) / float(burp["life"])
		if share >= 1.0 or not is_instance_valid(sprite):
			if is_instance_valid(sprite):
				sprite.queue_free()
			continue
		var travel: float = 1.0 - pow(1.0 - share, 2.0)
		sprite.position = (burp["from"] as Vector2).lerp(burp["to"] as Vector2, travel)
		sprite.modulate.a = clampf((1.0 - share) / 0.5, 0.0, 1.0)
		alive.append(burp)
	_burps = alive


func _clear_burps() -> void:
	for burp: Dictionary in _burps:
		var sprite: Variant = burp["sprite"]
		if is_instance_valid(sprite):
			(sprite as Sprite2D).queue_free()
	_burps.clear()


# --- Queries (tests, QA) -----------------------------------------------------

func phase() -> Phase:
	return _phase


func is_silhouette_visible() -> bool:
	return _silhouette.visible and _silhouette.modulate.a > 0.0


func is_marker_visible() -> bool:
	return _marker.visible and _marker.modulate.a > 0.0


func is_pose_visible() -> bool:
	return _pose.visible and _pose.modulate.a > 0.0


## True when the pose shows the open mouth (a bite), false for the closed
## one (a denied visit).
func is_mouth_open() -> bool:
	return _mouth_open.visible and not _mouth_closed.visible


func silhouette_position() -> Vector2:
	return _silhouette.position


func silhouette_alpha() -> float:
	return _silhouette.modulate.a if _silhouette.visible else 0.0


## True when the silhouette faces left (an entry from the right wall).
func silhouette_faces_left() -> bool:
	return _silhouette.flip_h


func marker_position() -> Vector2:
	return _marker.position


func marker_scale() -> float:
	return _marker.scale.x


func pose_position() -> Vector2:
	return _pose.position


func pose_scale() -> float:
	return _pose.scale.x / maxf(_scale, 0.0001)


## The burp bubbles of the ring still alive (the mouth's own one not counted).
func burp_count() -> int:
	var count: int = 0
	for burp: Dictionary in _burps:
		if not bool(burp["mouth"]):
			count += 1
	return count


## The band the silhouette swims in, as a y in the world.
func band_y() -> float:
	return _band_y
