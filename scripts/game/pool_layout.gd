class_name PoolLayout
extends RefCounted
## Converts the design's pool units (1 unit = 1 % of `pool_width`) to screen
## pixels (m1-design.md section 2). The scale is the smaller of the two fits:
## the pool fills the viewport width minus `pool_side_margin` on each side,
## or the whole playfield (floor margin, drop height, `pool_top_margin` above
## the held piece and the `hud_band_height` reserved for the HUD) fills the
## viewport height. The pool is centred horizontally and its floor sits
## `pool_floor_margin` above the bottom edge, so a short or wide viewport
## (desktop window, tablet, foldable) still shows the limit line, the held
## piece and the HUD.

var pixels_per_unit: float = 1.0
var floor_y: float = 0.0
var left_x: float = 0.0
var right_x: float = 0.0
var centre_x: float = 0.0
var wall_top_y: float = 0.0
var drop_y: float = 0.0
var wall_height_px: float = 0.0
## Top of the playfield: the HUD band ends here and the held piece's top
## margin starts.
var playfield_top_y: float = 0.0
## Height in pixels of the band reserved above the playfield for the HUD.
var hud_band_px: float = 0.0
## True when the viewport height, not its width, set the scale.
var height_limited: bool = false


func _init(balance: Balance, viewport_size: Vector2) -> void:
	var pool_width: float = balance.get_float("pool_width")
	var side_margin: float = balance.get_float("pool_side_margin")
	var floor_margin: float = balance.get_float("pool_floor_margin")
	var drop_height: float = balance.get_float("drop_height")
	var top_margin: float = balance.get_float("pool_top_margin")
	var hud_band: float = balance.get_float("hud_band_height")
	var width_units: float = pool_width + 2.0 * side_margin
	var height_units: float = floor_margin + drop_height + top_margin + hud_band
	var by_width: float = viewport_size.x / width_units
	var by_height: float = viewport_size.y / height_units
	height_limited = by_height < by_width
	pixels_per_unit = minf(by_width, by_height)
	var pool_px: float = pool_width * pixels_per_unit
	left_x = (viewport_size.x - pool_px) * 0.5
	right_x = left_x + pool_px
	centre_x = viewport_size.x * 0.5
	floor_y = viewport_size.y - floor_margin * pixels_per_unit
	wall_height_px = balance.get_float("pool_wall_height") * pixels_per_unit
	wall_top_y = floor_y - wall_height_px
	drop_y = floor_y - drop_height * pixels_per_unit
	playfield_top_y = drop_y - top_margin * pixels_per_unit
	hud_band_px = hud_band * pixels_per_unit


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


## Pool units from the left wall of a screen x.
func x_to_units(x: float) -> float:
	return (x - left_x) / pixels_per_unit


## Screen x of a distance in units from the left wall.
func units_to_x(x_units: float) -> float:
	return left_x + x_units * pixels_per_unit


## Clamps a piece centre so it stays `margin_units` inside the walls.
func clamp_x(x: float, radius_units: float, margin_units: float) -> float:
	var inset: float = px(radius_units + margin_units)
	return clampf(x, left_x + inset, right_x - inset)
