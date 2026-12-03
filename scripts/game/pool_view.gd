class_name PoolView
extends Node2D
## Draws the pool: the water, the floor and the two walls (style sheet
## section 7 colours). In the Tilt variant the water surface line tilts by up
## to `tilt_visual_max_deg`; the pool itself never rotates.

const WATER_TOP: Color = Color("#7EE0DB")
const WATER_BOTTOM: Color = Color("#2E9FA8")
const GLASS_RIM: Color = Color("#EAF6F8")
const OUTLINE: Color = Color("#2B2D42")
const RIM_WIDTH: float = 10.0
const WATER_BANDS: int = 6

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
	# Water: a few horizontal bands approximate the gradient, clipped under the surface line.
	var band_count: int = WATER_BANDS
	for band: int in band_count:
		var t0: float = float(band) / band_count
		var t1: float = float(band + 1) / band_count
		var y0: float = lerpf(_layout.floor_y, minf(surface_left, surface_right), t0)
		var y1: float = lerpf(_layout.floor_y, minf(surface_left, surface_right), t1)
		var colour: Color = WATER_BOTTOM.lerp(WATER_TOP, t0)
		draw_rect(Rect2(_layout.left_x, y1, half_width * 2.0, y0 - y1), colour)
	# The tilted surface wedge.
	var wedge: PackedVector2Array = [
		Vector2(_layout.left_x, surface_left),
		Vector2(_layout.right_x, surface_right),
		Vector2(_layout.right_x, minf(surface_left, surface_right)),
		Vector2(_layout.left_x, minf(surface_left, surface_right)),
	]
	draw_colored_polygon(wedge, WATER_TOP)
	draw_line(Vector2(_layout.left_x, surface_left), Vector2(_layout.right_x, surface_right), Color(1, 1, 1, 0.5), 3.0)
	# Glass: floor and walls.
	var rim: Color = GLASS_RIM
	var left: Vector2 = Vector2(_layout.left_x - RIM_WIDTH * 0.5, _layout.wall_top_y)
	var right: Vector2 = Vector2(_layout.right_x + RIM_WIDTH * 0.5, _layout.wall_top_y)
	var floor_y: float = _layout.floor_y + RIM_WIDTH * 0.5
	draw_line(left, Vector2(left.x, floor_y), rim, RIM_WIDTH)
	draw_line(right, Vector2(right.x, floor_y), rim, RIM_WIDTH)
	draw_line(Vector2(left.x, floor_y), Vector2(right.x, floor_y), rim, RIM_WIDTH)
	draw_line(left + Vector2(-RIM_WIDTH * 0.5, 0), Vector2(left.x - RIM_WIDTH * 0.5, floor_y + RIM_WIDTH * 0.5), OUTLINE, 2.0)
	draw_line(right + Vector2(RIM_WIDTH * 0.5, 0), Vector2(right.x + RIM_WIDTH * 0.5, floor_y + RIM_WIDTH * 0.5), OUTLINE, 2.0)
	draw_line(Vector2(left.x - RIM_WIDTH * 0.5, floor_y + RIM_WIDTH * 0.5), Vector2(right.x + RIM_WIDTH * 0.5, floor_y + RIM_WIDTH * 0.5), OUTLINE, 2.0)
