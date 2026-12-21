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
##
## SOU-250 (phase4-effects.md part 6): whale mode. The blue whale
## celebration's wave is this same block with a wider band, lighter colours
## and 16 foam bubbles riding its crest (drawn with `draw_texture_rect`, no
## nodes). It runs itself on its own clock (`start_whale`): the front crosses
## the inner width over the given seconds (sine in and out), then the block
## fades out over FADE_S and frees itself. Under Reduce Motion the block is a
## still wash of the water instead (`start_wash`). Every value is a pure
## function of the time (`whale_front_share`, `foam_rects`), so the strip
## tool draws what the game draws.
##
## SOU-251 (part 5.3): the sweep's block carries 10 foam bubbles of 16 to
## 28 px on its crest (`start_sweep_foam`), bobbing on the sweep's own clock.

## Whale mode (part 6): the band's share of the inner width, the lifted body
## colours and the white rim.
const WHALE_BAND_FRACTION: float = 0.45
const WHALE_BODY_TOP: Color = Color("#D2FAF8")
const WHALE_BODY_MID: Color = Color("#A8F0EE")
const WHALE_BODY_BOTTOM: Color = Color("#7EE0DB")
const WHALE_HIGHLIGHT: Color = Color("#FFFFFF")
## The block's fade at the end of its travel (the game's WAVE_FADE_S).
const FADE_S: float = 0.15
## Crest foam (parts 5.3 and 6): `fx_bubble` boxes riding the leading edge at
## fixed heights spread over FOAM_TOP_SHARE to FOAM_BOTTOM_SHARE of the tank,
## bobbing FOAM_BOB_PX up and down (peak to peak) at FOAM_BOB_HZ, their
## centre FOAM_AHEAD_PX ahead of the front, at FOAM_ALPHA.
const WHALE_FOAM_COUNT: int = 16
const WHALE_FOAM_MIN_PX: float = 20.0
const WHALE_FOAM_MAX_PX: float = 36.0
## SOU-251 (part 5.3): the sweep's crest foam, 10 boxes of 16 to 28 px.
const SWEEP_FOAM_COUNT: int = 10
const SWEEP_FOAM_MIN_PX: float = 16.0
const SWEEP_FOAM_MAX_PX: float = 28.0
const FOAM_TOP_SHARE: float = 0.02
const FOAM_BOTTOM_SHARE: float = 0.98
const FOAM_BOB_PX: float = 6.0
const FOAM_BOB_HZ: float = 3.0
const FOAM_AHEAD_PX: float = 1.5
const FOAM_ALPHA: float = 0.8
## The deterministic size spread (Effects.SIZE_SPREAD).
const FOAM_SPREAD: float = 0.618034
const FOAM_TEXTURE_PATH: String = "res://assets/fx/fx_bubble.png"
## Reduce Motion (part 6): a still wash of the water, fading in over WASH_FADE_S
## and out over the last WASH_FADE_S.
const WASH_COLOUR: Color = Color("#A8F0EE")
const WASH_ALPHA: float = 0.35
const WASH_FADE_S: float = 0.3
## Points along each rounded bottom corner of the wash polygon.
const WASH_CORNER_STEPS: int = 8

enum Mode { SWEEP, WHALE, WASH }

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
## The leading curve of the current frame (for the foam).
var _lead_depth: float = 0.0
var _lead_wave: float = 1.0
## Whale mode and the wash: the mode, the clock and the travel time.
var _mode: Mode = Mode.SWEEP
var _time: float = 0.0
var _seconds: float = 0.0
var _fading: bool = false
var _foam_count: int = 0
var _foam_min: float = 0.0
var _foam_max: float = 0.0
var _foam_texture: Texture2D = null
var _wash_alpha: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


## Whale mode (part 6): the lifted colours, the wider band and the crest foam;
## the front crosses the inner width over `seconds` from now. `size_scale` is
## the screen's share of 1080 px (the foam's boxes are given at 1080).
## Call after `setup`.
func start_whale(seconds: float, size_scale: float) -> void:
	_mode = Mode.WHALE
	_seconds = maxf(seconds, 0.001)
	_time = 0.0
	_foam_count = WHALE_FOAM_COUNT
	_foam_min = WHALE_FOAM_MIN_PX * size_scale
	_foam_max = WHALE_FOAM_MAX_PX * size_scale
	if _foam_texture == null and ResourceLoader.exists(FOAM_TEXTURE_PATH):
		_foam_texture = load(FOAM_TEXTURE_PATH) as Texture2D
	if _rows > 0:
		_build_topology(_rows)
	set_whale_time(0.0)
	set_process(true)


## The sweep's crest foam (part 5.3): SWEEP_FOAM_COUNT `fx_bubble` boxes of
## 16 to 28 px (at 1080 px width; `size_scale` is the screen's share) riding
## the leading edge, bobbing on the sweep's clock (`set_sweep_time`). They go
## with the block's fade. Not called under Reduce Motion (no foam).
func start_sweep_foam(size_scale: float) -> void:
	_foam_count = SWEEP_FOAM_COUNT
	_foam_min = SWEEP_FOAM_MIN_PX * size_scale
	_foam_max = SWEEP_FOAM_MAX_PX * size_scale
	if _foam_texture == null and ResourceLoader.exists(FOAM_TEXTURE_PATH):
		_foam_texture = load(FOAM_TEXTURE_PATH) as Texture2D
	queue_redraw()


## The sweep's clock (seconds since it began; the game hands it with the band
## every physics step): the foam's bob follows it, so Pause freezes it.
func set_sweep_time(seconds: float) -> void:
	if _mode == Mode.SWEEP:
		_time = seconds


## Reduce Motion's whale wave (part 6): a still wash of the water at
## WASH_ALPHA, fading in and out, for `seconds`; nothing moves.
func start_wash(seconds: float) -> void:
	_mode = Mode.WASH
	_seconds = maxf(seconds, 0.001)
	_time = 0.0
	_foam_count = 0
	set_whale_time(0.0)
	set_process(true)


## The mode the view draws in.
func mode() -> Mode:
	return _mode


## Whale mode: the front's share of the inner width at `seconds` (sine in
## and out over the travel, as the old full-screen wave's tween).
static func whale_front_share(seconds: float, travel_s: float) -> float:
	var t: float = clampf(seconds / maxf(travel_s, 0.001), 0.0, 1.0)
	return 0.5 - 0.5 * cos(PI * t)


## The wash's alpha at `seconds` of `duration`.
static func wash_alpha_at(seconds: float, duration: float) -> float:
	var fade: float = minf(seconds / WASH_FADE_S, (duration - seconds) / WASH_FADE_S)
	return WASH_ALPHA * clampf(fade, 0.0, 1.0)


## Puts the whale wave (or the wash) at `seconds` of its clock: the band, the
## foam's bob, the wash's alpha. The game's frames call it through
## `_process`; the strip tool calls it directly.
func set_whale_time(seconds: float) -> void:
	_time = seconds
	match _mode:
		Mode.WHALE:
			var front: float = whale_front_share(seconds, _seconds) * size.x
			var band: float = size.x * WHALE_BAND_FRACTION
			set_band(position.x + maxf(0.0, front - band), position.x + front)
			# At the far wall the block fades out over FADE_S.
			modulate.a = clampf(1.0 - (seconds - _seconds) / FADE_S, 0.0, 1.0)
		Mode.WASH:
			_wash_alpha = wash_alpha_at(seconds, _seconds)
			queue_redraw()


## The whale wave's (or the wash's) whole life: the travel and the fade.
func whale_lifetime() -> float:
	return _seconds + FADE_S if _mode == Mode.WHALE else _seconds


## The whale clock (seconds since `start_whale` or `start_wash`).
func whale_time() -> float:
	return _time


## The wash's alpha now (Reduce Motion; 0 in the other modes).
func wash_alpha() -> float:
	return _wash_alpha if _mode == Mode.WASH else 0.0


## The foam boxes of the current frame, in this control's coordinates: one
## per fixed height, on the leading edge, bobbing, kept inside the water body.
## Empty while the band is empty, under Reduce Motion and in the wash.
func foam_rects() -> Array[Rect2]:
	var result: Array[Rect2] = []
	if _foam_count <= 0 or _rows == 0 or _front <= _trail:
		return result
	var bottom: float = size.y - EDGE_INSET_PX
	for index: int in _foam_count:
		var share: float = lerpf(FOAM_TOP_SHARE, FOAM_BOTTOM_SHARE, float(index) / float(maxi(_foam_count - 1, 1)))
		var side: float = lerpf(_foam_min, _foam_max, fposmod(float(index) * FOAM_SPREAD, 1.0))
		var half: float = side * 0.5
		var phase: float = TAU * fposmod(float(index) * FOAM_SPREAD, 1.0)
		var y: float = size.y * share + FOAM_BOB_PX * 0.5 * sin(TAU * FOAM_BOB_HZ * _time + phase)
		var x: float = _lead_at(y) + FOAM_AHEAD_PX
		# Keep the whole box in the water body (below the surface foam, inside
		# the walls and the rounded bottom corners).
		y = clampf(y, top_at(x) + half, bottom - half)
		var span: Vector2 = x_range_at(y + half)
		var span_top: Vector2 = x_range_at(y - half)
		x = clampf(x, maxf(span.x, span_top.x) + half, maxf(minf(span.y, span_top.y) - half, maxf(span.x, span_top.x) + half))
		y = maxf(y, top_at(x) + half)
		result.append(Rect2(x - half, y - half, side, side))
	return result


## The foam's alpha (a share of the texture's).
func foam_alpha() -> float:
	return FOAM_ALPHA


## The wash polygon: the water body (under the surface, inside the walls and
## the rounded bottom corners), in this control's coordinates.
func water_polygon() -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var bottom: float = size.y - EDGE_INSET_PX
	var radius: float = PoolView.CORNER_RADIUS - EDGE_INSET_PX
	points.append(Vector2(EDGE_INSET_PX, top_at(EDGE_INSET_PX)))
	points.append(Vector2(size.x - EDGE_INSET_PX, top_at(size.x - EDGE_INSET_PX)))
	var right_centre: Vector2 = Vector2(size.x - PoolView.CORNER_RADIUS, size.y - PoolView.CORNER_RADIUS)
	for step: int in WASH_CORNER_STEPS + 1:
		var angle: float = PI * 0.5 * float(step) / float(WASH_CORNER_STEPS)
		points.append(right_centre + Vector2(cos(angle), sin(angle)) * radius)
	var left_centre: Vector2 = Vector2(PoolView.CORNER_RADIUS, size.y - PoolView.CORNER_RADIUS)
	for step: int in WASH_CORNER_STEPS + 1:
		var angle: float = PI * 0.5 + PI * 0.5 * float(step) / float(WASH_CORNER_STEPS)
		points.append(left_centre + Vector2(cos(angle), sin(angle)) * radius)
	for index: int in points.size():
		points[index].y = minf(points[index].y, bottom)
	return points


func _lead_at(y: float) -> float:
	return _front - _lead_depth * (0.5 - 0.5 * cos(TAU * y / _lead_wave))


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


func _process(delta: float) -> void:
	if _mode != Mode.SWEEP:
		# Whale mode and the wash run on their own clock and free themselves.
		set_whale_time(_time + delta)
		if _time >= whale_lifetime():
			queue_free()
			return
		if _mode == Mode.WASH:
			return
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
	_lead_depth = lead_depth
	_lead_wave = lead_wave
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
	if _mode == Mode.WASH:
		if _wash_alpha > 0.0:
			draw_colored_polygon(water_polygon(), Color(WASH_COLOUR, _wash_alpha))
		return
	if _rows == 0 or _indices.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _indices, _points, _colours)
	if _foam_texture != null:
		for rect: Rect2 in foam_rects():
			draw_texture_rect(_foam_texture, rect, false, Color(1, 1, 1, FOAM_ALPHA))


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


## The mesh's triangles, three vertex indices each (the strip tool).
func triangle_indices() -> PackedInt32Array:
	return _indices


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
		var whale: bool = _mode == Mode.WHALE
		var top: Color = WHALE_BODY_TOP if whale else BODY_TOP
		var mid: Color = WHALE_BODY_MID if whale else BODY_MID
		var low: Color = WHALE_BODY_BOTTOM if whale else BODY_BOTTOM
		var rim: Color = WHALE_HIGHLIGHT if whale else HIGHLIGHT
		var body: Color = top.lerp(mid, v / 0.5) if v < 0.5 else mid.lerp(low, (v - 0.5) / 0.5)
		for column: int in columns:
			var spec: Dictionary = COLUMNS[column]
			var colour: Color = body.lerp(rim, float(spec["white"]))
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
