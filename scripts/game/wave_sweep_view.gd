class_name WaveSweepView
extends Control
## The Wave sweep's water block (SOU-149; m2-design.md 6.2 and 9.1, style
## sheet section 20). Purely cosmetic: the game decides what the wave removes
## from its own front x (`game.gd` `_sweep_front_x`) and hands the same front
## to this view every physics step, so the drawn leading edge and the
## detection share one position and one timeline.
##
## The control covers the water's bounding box (the inner wall edges, the
## surface, the floor) and clips to it. Inside it the block is one mesh of
## vertex-coloured triangles, rebuilt from the band's two x values every
## frame. Every vertex is clamped into the water body, which is convex (a
## rounded-bottom rectangle under the surface line), so every triangle, and
## so every drawn pixel, stays inside it: below the surface foam, above the
## floor, inside both walls and the rounded bottom corners. Nothing here is
## animated over time: the colours are fixed per vertex and the curves are
## fixed in the tank, so only the block's two edges move.

## Inner margin from every water edge (pixels), on top of the surface clearance.
const EDGE_INSET_PX: float = 1.0
## The surface line's foam is drawn 6 px wide by `PoolView`; the block keeps
## below its lowest point (its wave amplitude plus half that width).
const SURFACE_FOAM_HALF_PX: float = 3.0
## Leading edge: a gentle wavy curve whose foremost points touch the front.
const LEAD_WAVELENGTH_UNITS: float = 28.0
const LEAD_DEPTH_UNITS: float = 2.0
## Trailing edge: a longer, softer curve; the colour fades to nothing there.
const TRAIL_WAVELENGTH_UNITS: float = 37.0
const TRAIL_DEPTH_UNITS: float = 3.0
const TRAIL_PHASE: float = 1.3
## Neither curve is deeper than this fraction of the band's width, so while
## the band expands from the left wall the curves grow with it.
const MAX_CURVE_FRACTION: float = 0.25
## Rows per leading-edge wavelength (enough for a smooth curve).
const ROWS_PER_WAVE: float = 12.0
## Width of the soft fall-off on the outside of the bright rim (pixels).
const FEATHER_PX: float = 2.0

## Colours: translucent cyan water, lighter near the surface, a soft blue near
## the floor; a cyan-white highlight along the leading edge.
const BODY_TOP: Color = Color("#A8F0EE")
const BODY_MID: Color = Color("#7EE0DB")
const BODY_BOTTOM: Color = Color("#5BC2EC")
const HIGHLIGHT: Color = Color("#F2FFFE")
## Static internal variation (a smooth, fixed pattern, never animated).
const VARIATION_ALPHA: float = 0.12
const VARIATION_LIGHT: float = 0.06

## The block's columns from the trailing edge to the leading edge:
## x = lerp(trailing curve, leading curve, fraction) - offset, where the offset
## is `units` pool units plus `pixels` pixels back from the leading curve;
## then its alpha and how much of the highlight colour it takes.
## Columns 1 to 4 carry the internal variation.
const COLUMNS: Array[Dictionary] = [
	{"fraction": 0.0, "units": 0.0, "pixels": 0.0, "alpha": 0.0, "white": 0.0},
	{"fraction": 0.2, "units": 0.0, "pixels": 0.0, "alpha": 0.15, "white": 0.0},
	{"fraction": 0.42, "units": 0.0, "pixels": 0.0, "alpha": 0.28, "white": 0.0},
	{"fraction": 0.64, "units": 0.0, "pixels": 0.0, "alpha": 0.38, "white": 0.05},
	{"fraction": 0.82, "units": 0.0, "pixels": 0.0, "alpha": 0.45, "white": 0.1},
	{"fraction": 1.0, "units": 3.0, "pixels": 0.0, "alpha": 0.52, "white": 0.3},
	{"fraction": 1.0, "units": 1.0, "pixels": 0.0, "alpha": 0.68, "white": 0.7},
	{"fraction": 1.0, "units": 0.0, "pixels": FEATHER_PX, "alpha": 0.8, "white": 0.9},
	{"fraction": 1.0, "units": 0.0, "pixels": 0.0, "alpha": 0.0, "white": 0.9},
]
const VARIED_FIRST: int = 1
const VARIED_LAST: int = 4

var _pixels_per_unit: float = 1.0
var _tilt_max_deg: float = 0.0
var _tilt_fraction: Callable = Callable()
## The band in this control's coordinates (0 is the inner left wall).
var _trail: float = 0.0
var _front: float = 0.0
var _rows: int = 0
var _points: PackedVector2Array = PackedVector2Array()
var _colours: PackedColorArray = PackedColorArray()
var _indices: PackedInt32Array = PackedInt32Array()
## Surface clearance of the current frame, as the top line max(flat, tilted).
var _rise: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


## Fits the control to the water body of `layout`. `tilt_fraction` returns the
## Tilt twist's surface tilt in [-1, 1] (0 when the twist is off), the value
## `PoolView.set_tilt` draws with; cheap to call every frame (the mesh layout
## is rebuilt only when the tank's size changes).
func setup(layout: PoolLayout, tilt_max_deg: float, tilt_fraction: Callable) -> void:
	_pixels_per_unit = layout.pixels_per_unit
	_tilt_max_deg = tilt_max_deg
	_tilt_fraction = tilt_fraction
	var rect_position: Vector2 = Vector2(layout.left_x, layout.wall_top_y)
	var rect_size: Vector2 = Vector2(layout.right_x - layout.left_x, layout.floor_y - layout.wall_top_y)
	if not position.is_equal_approx(rect_position):
		position = rect_position
	if not size.is_equal_approx(rect_size):
		size = rect_size
	var wavelength: float = maxf(LEAD_WAVELENGTH_UNITS * _pixels_per_unit, 1.0)
	var rows: int = maxi(2, int(ceil(size.y / (wavelength / ROWS_PER_WAVE)))) + 1
	if rows != _rows:
		_build_topology(rows)


## The band from its trailing x to its front x, in the game's (pool) x.
func set_band(trail_x: float, front_x: float) -> void:
	_trail = clampf(trail_x - position.x, 0.0, size.x)
	_front = clampf(front_x - position.x, _trail, size.x)
	rebuild()


func _process(_delta: float) -> void:
	# The surface may tilt between physics steps; follow it at draw time.
	rebuild()


## Recomputes every vertex for the current band and surface.
func rebuild() -> void:
	if _rows == 0:
		return
	var fraction: float = 0.0
	if _tilt_fraction.is_valid():
		fraction = clampf(float(_tilt_fraction.call()), -1.0, 1.0)
	_rise = tan(deg_to_rad(fraction * _tilt_max_deg)) * size.x * 0.5
	var width: float = _front - _trail
	var lead_depth: float = minf(LEAD_DEPTH_UNITS * _pixels_per_unit, width * MAX_CURVE_FRACTION)
	var trail_depth: float = minf(TRAIL_DEPTH_UNITS * _pixels_per_unit, width * MAX_CURVE_FRACTION)
	var lead_wave: float = maxf(LEAD_WAVELENGTH_UNITS * _pixels_per_unit, 1.0)
	var trail_wave: float = maxf(TRAIL_WAVELENGTH_UNITS * _pixels_per_unit, 1.0)
	var bottom: float = size.y - EDGE_INSET_PX
	var columns: int = COLUMNS.size()
	for row: int in _rows:
		var y: float = bottom * float(row) / float(_rows - 1)
		var lead: float = _front - lead_depth * (0.5 - 0.5 * cos(TAU * y / lead_wave))
		var trail: float = _trail + trail_depth * (0.5 - 0.5 * cos(TAU * y / trail_wave + TRAIL_PHASE))
		var previous: float = trail
		for column: int in columns:
			var spec: Dictionary = COLUMNS[column]
			var x: float = lerpf(trail, lead, float(spec["fraction"]))
			x -= float(spec["units"]) * _pixels_per_unit + float(spec["pixels"])
			x = clampf(x, previous, lead)
			previous = x
			_points[row * columns + column] = _clamp_inside(Vector2(x, y))
	queue_redraw()


func _draw() -> void:
	if _rows == 0 or _indices.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _indices, _points, _colours)


## Local y of the top of the allowed region at local x: below the surface
## foam, whether `PoolView` draws the surface flat or tilted.
func top_at(x: float) -> float:
	var tilted: float = lerpf(_rise, -_rise, clampf(x / maxf(size.x, 1.0), 0.0, 1.0))
	return maxf(0.0, tilted) + PoolView.WAVE_AMPLITUDE + SURFACE_FOAM_HALF_PX + EDGE_INSET_PX


## The allowed x range at local y: inside both walls and, near the floor,
## inside the tank's rounded bottom corners.
func x_range_at(y: float) -> Vector2:
	var low: float = EDGE_INSET_PX
	var high: float = size.x - EDGE_INSET_PX
	var radius: float = PoolView.CORNER_RADIUS - EDGE_INSET_PX
	var centre_y: float = size.y - PoolView.CORNER_RADIUS
	if y > centre_y:
		var dy: float = minf(y - centre_y, radius)
		var reach: float = sqrt(maxf(radius * radius - dy * dy, 0.0))
		low = maxf(low, PoolView.CORNER_RADIUS - reach)
		high = minf(high, size.x - PoolView.CORNER_RADIUS + reach)
	return Vector2(low, maxf(low, high))


## True when a local point lies in the water body the block may cover.
func is_inside(point: Vector2, tolerance: float = 0.001) -> bool:
	if point.y < top_at(point.x) - tolerance or point.y > size.y - EDGE_INSET_PX + tolerance:
		return false
	var span: Vector2 = x_range_at(point.y)
	return point.x >= span.x - tolerance and point.x <= span.y + tolerance


## The mesh's vertices in this control's coordinates (for tests).
func points() -> PackedVector2Array:
	return _points


## The mesh's vertex colours (fixed when the mesh is built; for tests).
func colours() -> PackedColorArray:
	return _colours


## The band's trailing and front x in this control's coordinates (for tests).
func band() -> Vector2:
	return Vector2(_trail, _front)


func _clamp_inside(point: Vector2) -> Vector2:
	var x: float = clampf(point.x, EDGE_INSET_PX, size.x - EDGE_INSET_PX)
	var y: float = clampf(point.y, top_at(x), size.y - EDGE_INSET_PX)
	var span: Vector2 = x_range_at(y)
	x = clampf(x, span.x, span.y)
	# Near a bottom corner the x may have moved in; the surface line is far
	# above there, but keep the point under it in any case.
	y = maxf(y, top_at(x))
	return Vector2(x, y)


func _build_topology(rows: int) -> void:
	_rows = rows
	var columns: int = COLUMNS.size()
	_points.resize(rows * columns)
	_colours.resize(rows * columns)
	_indices.resize((rows - 1) * (columns - 1) * 6)
	for row: int in rows:
		var v: float = float(row) / float(rows - 1)
		var body: Color = BODY_TOP.lerp(BODY_MID, v / 0.5) if v < 0.5 else BODY_MID.lerp(BODY_BOTTOM, (v - 0.5) / 0.5)
		for column: int in columns:
			var spec: Dictionary = COLUMNS[column]
			var colour: Color = body.lerp(HIGHLIGHT, float(spec["white"]))
			var alpha: float = float(spec["alpha"])
			if column >= VARIED_FIRST and column <= VARIED_LAST:
				var wobble: float = sin(v * 9.0 + float(spec["fraction"]) * 4.0) * sin(v * 4.0 + 1.7)
				alpha *= 1.0 + VARIATION_ALPHA * wobble
				colour = colour.lightened(maxf(0.0, VARIATION_LIGHT * wobble))
			colour.a = alpha
			_colours[row * columns + column] = colour
			_points[row * columns + column] = Vector2.ZERO
	var index: int = 0
	for row: int in rows - 1:
		for column: int in columns - 1:
			var a: int = row * columns + column
			var b: int = a + 1
			var c: int = a + columns
			var d: int = c + 1
			for corner: int in [a, b, d, a, d, c]:
				_indices[index] = corner
				index += 1
