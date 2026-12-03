class_name PoolView
extends Node2D
## Draws the pool as a glass tide-pool tank (style sheet section 7 colours and
## the approved mock `art_src/mockups/game-screen.svg`): a smooth water
## gradient, a pale glass rim, the single dark outline `#2B2D42`, rounded
## bottom corners, a soft drop shadow, a few bubbles and weeds. In the Tilt
## variant the water surface line tilts by up to `tilt_visual_max_deg`; the
## pool itself never rotates. Visual only: the size, position and colliders
## come from `PoolLayout` and are not touched here.

const WATER_TOP: Color = Color("#7EE0DB")
const WATER_BOTTOM: Color = Color("#2E9FA8")
const GLASS_RIM: Color = Color("#EAF6F8")
const OUTLINE: Color = Color("#2B2D42")
const SHADOW: Color = Color(0.168627, 0.176471, 0.258824, 0.28)
const FOAM: Color = Color(1, 1, 1, 0.55)
const BUBBLE: Color = Color(1, 1, 1, 0.28)
const WEED: Color = Color("#2E8F7D")
const RIM_WIDTH: float = 14.0
const OUTLINE_WIDTH: float = 18.0
const CORNER_RADIUS: float = 36.0
const SHADOW_OFFSET: Vector2 = Vector2(0.0, 10.0)
const ARC_STEPS: int = 8

var _layout: PoolLayout
var _surface_angle_deg: float = 0.0
var _max_surface_deg: float = 0.0


func setup(layout: PoolLayout, balance: Balance) -> void:
	_layout = layout
	_max_surface_deg = balance.get_float("tilt_visual_max_deg")
	queue_redraw()


## `fraction` in [-1, 1] from the tilt controller.
func set_tilt(fraction: float) -> void:
	var angle: float = clampf(fraction, -1.0, 1.0) * _max_surface_deg
	if not is_equal_approx(angle, _surface_angle_deg):
		_surface_angle_deg = angle
		queue_redraw()


func _draw() -> void:
	if _layout == null:
		return
	var half_width: float = (_layout.right_x - _layout.left_x) * 0.5
	var rise: float = tan(deg_to_rad(_surface_angle_deg)) * half_width
	var surface_left: float = _layout.wall_top_y + rise
	var surface_right: float = _layout.wall_top_y - rise
	var top_y: float = minf(surface_left, surface_right)
	# Soft drop shadow under the whole tank.
	var shadow_path: PackedVector2Array = _tank_path(RIM_WIDTH + OUTLINE_WIDTH * 0.5, SHADOW_OFFSET)
	draw_polyline(shadow_path, SHADOW, OUTLINE_WIDTH * 2.0, true)
	# Water: one smooth vertical gradient under the (tilted) surface line.
	_draw_water(surface_left, surface_right)
	# Light scenery inside the water.
	_draw_scenery(top_y)
	# Foam line on the surface.
	draw_line(Vector2(_layout.left_x, surface_left), Vector2(_layout.right_x, surface_right), FOAM, 5.0, true)
	# Glass: pale rim, then the single dark outline outside it.
	var rim_path: PackedVector2Array = _tank_path(RIM_WIDTH * 0.5, Vector2.ZERO)
	draw_polyline(rim_path, GLASS_RIM, RIM_WIDTH, true)
	var outline_path: PackedVector2Array = _tank_path(RIM_WIDTH + OUTLINE_WIDTH * 0.5, Vector2.ZERO)
	draw_polyline(outline_path, OUTLINE, OUTLINE_WIDTH, true)
	# Round the open ends of the walls.
	for end: Vector2 in [outline_path[0], outline_path[outline_path.size() - 1]]:
		draw_circle(end, OUTLINE_WIDTH * 0.5, OUTLINE)
	for end: Vector2 in [rim_path[0], rim_path[rim_path.size() - 1]]:
		draw_circle(end, RIM_WIDTH * 0.5, GLASS_RIM)
	# A soft glass glint down the left wall.
	var glint_x: float = _layout.left_x + 22.0
	draw_line(Vector2(glint_x, top_y + 60.0), Vector2(glint_x, _layout.floor_y - CORNER_RADIUS - 40.0), Color(1, 1, 1, 0.22), 8.0, true)


## The tank as an open U: down the left wall, round the bottom corners, across
## the floor and up the right wall. `outset` grows it outward (pixels from the
## water edge), `shift` moves it as a whole.
func _tank_path(outset: float, shift: Vector2) -> PackedVector2Array:
	var left: float = _layout.left_x - outset + shift.x
	var right: float = _layout.right_x + outset + shift.x
	var floor_y: float = _layout.floor_y + outset + shift.y
	var top: float = _layout.wall_top_y + shift.y
	var radius: float = CORNER_RADIUS + outset
	var points: PackedVector2Array = PackedVector2Array()
	points.append(Vector2(left, top))
	for step: int in range(ARC_STEPS + 1):
		var angle: float = PI - (PI * 0.5) * float(step) / ARC_STEPS
		points.append(Vector2(left + radius, floor_y - radius) + Vector2(cos(angle), sin(angle)) * radius)
	for step: int in range(ARC_STEPS + 1):
		var angle: float = PI * 0.5 - (PI * 0.5) * float(step) / ARC_STEPS
		points.append(Vector2(right - radius, floor_y - radius) + Vector2(cos(angle), sin(angle)) * radius)
	points.append(Vector2(right, top))
	return points


## Fills the water body with a vertical gradient. The body is convex, and the
## colour is linear in y, so per-vertex colours interpolate exactly.
func _draw_water(surface_left: float, surface_right: float) -> void:
	var left: float = _layout.left_x
	var right: float = _layout.right_x
	var floor_y: float = _layout.floor_y
	var radius: float = CORNER_RADIUS
	var top_y: float = minf(surface_left, surface_right)
	var points: PackedVector2Array = PackedVector2Array()
	points.append(Vector2(left, surface_left))
	points.append(Vector2(right, surface_right))
	for step: int in range(ARC_STEPS + 1):
		var angle: float = (PI * 0.5) * float(step) / ARC_STEPS
		points.append(Vector2(right - radius, floor_y - radius) + Vector2(cos(angle), sin(angle)) * radius)
	for step: int in range(ARC_STEPS + 1):
		var angle: float = PI * 0.5 + (PI * 0.5) * float(step) / ARC_STEPS
		points.append(Vector2(left + radius, floor_y - radius) + Vector2(cos(angle), sin(angle)) * radius)
	var colours: PackedColorArray = PackedColorArray()
	var span: float = maxf(floor_y - top_y, 1.0)
	for point: Vector2 in points:
		var t: float = clampf((point.y - top_y) / span, 0.0, 1.0)
		colours.append(WATER_TOP.lerp(WATER_BOTTOM, t))
	draw_polygon(points, colours)


## A few fixed bubbles and weeds so the tank is not a flat slab. Static, so
## nothing here moves or costs per frame.
func _draw_scenery(top_y: float) -> void:
	var width: float = _layout.right_x - _layout.left_x
	var height: float = _layout.floor_y - top_y
	var bubbles: Array[Vector3] = [
		Vector3(0.14, 0.30, 9.0), Vector3(0.18, 0.40, 6.0), Vector3(0.82, 0.22, 8.0),
		Vector3(0.86, 0.52, 11.0), Vector3(0.50, 0.12, 6.0), Vector3(0.30, 0.66, 7.0),
		Vector3(0.70, 0.78, 6.0),
	]
	for bubble: Vector3 in bubbles:
		var centre: Vector2 = Vector2(_layout.left_x + width * bubble.x, top_y + height * bubble.y)
		draw_circle(centre, bubble.z, BUBBLE)
		draw_arc(centre, bubble.z, 0.0, TAU, 16, Color(1, 1, 1, 0.4), 2.0, true)
	for weed_x: float in [0.08, 0.13, 0.90]:
		var base: Vector2 = Vector2(_layout.left_x + width * weed_x, _layout.floor_y - 2.0)
		var weed: PackedVector2Array = PackedVector2Array([
			base, base + Vector2(10, -40), base + Vector2(-6, -80), base + Vector2(8, -120),
		])
		draw_polyline(weed, WEED, 8.0, true)
