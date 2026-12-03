class_name PoolLayout
extends RefCounted
## Converts the design's pool units (1 unit = 1 % of `pool_width`) to screen
## pixels (m1-design.md section 2). The pool fills the viewport width minus
## `pool_side_margin` on each side and sits `pool_floor_margin` above the
## bottom edge, so it anchors to the visible rect on any portrait aspect.

var pixels_per_unit: float = 1.0
var floor_y: float = 0.0
var left_x: float = 0.0
var right_x: float = 0.0
var centre_x: float = 0.0
var wall_top_y: float = 0.0
var drop_y: float = 0.0
var wall_height_px: float = 0.0


func _init(balance: Balance, viewport_size: Vector2) -> void:
	var pool_width: float = balance.get_float("pool_width")
	var side_margin: float = balance.get_float("pool_side_margin")
	var floor_margin: float = balance.get_float("pool_floor_margin")
	pixels_per_unit = viewport_size.x / (pool_width + 2.0 * side_margin)
	left_x = side_margin * pixels_per_unit
	right_x = left_x + pool_width * pixels_per_unit
	centre_x = (left_x + right_x) * 0.5
	floor_y = viewport_size.y - floor_margin * pixels_per_unit
	wall_height_px = balance.get_float("pool_wall_height") * pixels_per_unit
	wall_top_y = floor_y - wall_height_px
	drop_y = floor_y - balance.get_float("drop_height") * pixels_per_unit


func px(units: float) -> float:
	return units * pixels_per_unit


func units(pixels: float) -> float:
	return pixels / pixels_per_unit


## Screen y of a height above the floor.
func height_to_y(height_units: float) -> float:
	return floor_y - height_units * pixels_per_unit


## Height above the floor of a screen y.
func y_to_height(y: float) -> float:
	return (floor_y - y) / pixels_per_unit


## Clamps a piece centre so it stays `margin_units` inside the walls.
func clamp_x(x: float, radius_units: float, margin_units: float) -> float:
	var inset: float = px(radius_units + margin_units)
	return clampf(x, left_x + inset, right_x - inset)
