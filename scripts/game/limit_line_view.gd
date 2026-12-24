class_name LimitLineView
extends Node2D
## The dashed limit line (or tide line) across the pool, its red warning
## flash (section 5) and the tide indicator ring with a direction arrow
## (section 7). The game sets the height every frame.
##
## SOU-252 (phase4-effects.md part 7): 6 px dashes of 24 with gaps of 12 and
## round caps over a soft band (16 px, LINE_COLOUR at 0.10 at the line fading
## to 0 at its edges). The warning pulses the line between LINE_COLOUR and
## PULSE_LIGHT (never white) and grows the band to 32 px at 0.25 to 0.45. The
## indicator: a 4 px track, a 7 px fill, a 2 px halo and a filled triangle
## head on a 4 px shaft; at a tide turn (`turned`) it scales 1.0 to 1.3 to 1.0
## over 0.4 s. Under Reduce Motion the warning holds PULSE_MID and a 32 px
## band at 0.35 and the turn has no scale; `pulsed` still fires.

const LINE_COLOUR: Color = Color("#FF5C5C")
## Part 7.2: the pulse's light end and the Reduce Motion hold.
const PULSE_LIGHT: Color = Color("#FFB3B3")
const PULSE_MID: Color = Color("#FF8A8A")
## Part 7.1: the line and its dashes (px at 1080 width; round caps included).
const LINE_WIDTH: float = 6.0
const DASH: float = 24.0
const DASH_GAP: float = 12.0
## SOU-260: a thin dark edge around every dash (EDGE_WIDTH px on each side, the
## same round caps), drawn under it, so the red reads on the light painted
## scenes (Shallows, Sandbar, Kelp Reef) as well as on the dark ones. The
## dash itself, its colour, rhythm and warning are unchanged. Dashes and edges
## are tinted rects of one white atlas so they batch (see `dash_atlas`).
const EDGE_WIDTH: float = 2.0
const EDGE_COLOUR: Color = Color(0.29, 0.04, 0.08, 0.85)
## Part 7.1 and 7.2: the soft band's half height and its alpha at the line.
const BAND_HALF: float = 8.0
const BAND_ALPHA: float = 0.10
const WARNING_BAND_HALF: float = 16.0
const WARNING_BAND_ALPHA_MIN: float = 0.25
const WARNING_BAND_ALPHA_MAX: float = 0.45
const WARNING_BAND_ALPHA_STILL: float = 0.35
const INDICATOR_INSET: float = 12.0
## Part 7.3: the indicator's strokes and head (shares of its radius).
const TRACK_WIDTH: float = 4.0
const TRACK_ALPHA: float = 0.5
const FILL_WIDTH: float = 7.0
const HALO_WIDTH: float = 2.0
const HALO_ALPHA: float = 0.15
const SHAFT_WIDTH: float = 4.0
const HEAD_BASE: float = 0.6
const HEAD_HEIGHT: float = 0.4
## The arrow's tip and tail (shares of the radius from the centre).
const ARROW_REACH: float = 0.55
## Part 7.3: the turn's accent.
const TURN_SCALE_PEAK: float = 1.3
const TURN_PULSE_S: float = 0.4
const ARC_POINTS: int = 48

## Reduce Motion (part 7): no pulse, no turn scale. The game sets it at every
## game start.
var reduce_motion: bool = false

var _layout: PoolLayout
var _height_units: float = 0.0
var _warning: bool = false
var _pulse_period: float = 0.5
var _pulse_time: float = 0.0
var _show_indicator: bool = false
var _tide_phase: float = 0.0
var _tide_rising: bool = false
var _indicator_radius: float = 0.0
## Seconds since the last turn's accent began (< 0: none running).
var _turn_time: float = -1.0
## How many dash edges the last draw put under the dashes (tests, QA).
var _edges_drawn: int = 0
## The textured rects of the last draw's dashes and edges, and the draws of
## the line that were not a rect of DASH_ATLAS (tests: the batched path).
var _atlas_rects: int = 0
var _unbatched_dash_draws: int = 0

## SOU-260 (Board Operator, performance): the dashes and their edges are rects
## of one small white atlas, tinted, all edges first and then all dashes, so
## the renderer batches them into a few draw calls (an antialiased line and
## two circles per dash, twice, cost 283 of the standard scene's 453 calls).
## Each atlas row is a capsule of the exact size: a half disc, a 2 px straight
## middle and a half disc, with a 1 px analytic antialiased rim. A dash is its
## left cap, its middle stretched to the dash and its right cap.
const ATLAS_PAD: int = 2
const ATLAS_MIDDLE: int = 2
static var _atlas: ImageTexture = null
## Emitted on every warning pulse so a low sound can play.
signal pulsed


## The dash edges of the last draw: one per dash (SOU-260).
func edges_drawn() -> int:
	return _edges_drawn


## The atlas rects of the last draw's dashes and edges (tests).
func atlas_rects_drawn() -> int:
	return _atlas_rects


## Line draws of the last draw that were not atlas rects (tests: 0).
func unbatched_dash_draws() -> int:
	return _unbatched_dash_draws


## The radius of the edge capsule and of the dash capsule (px).
static func edge_radius() -> float:
	return LINE_WIDTH * 0.5 + EDGE_WIDTH


static func dash_radius() -> float:
	return LINE_WIDTH * 0.5


## The shared white atlas: the edge capsule on the top row, the dash capsule
## below it (made once, kept for the whole run).
static func dash_atlas() -> ImageTexture:
	if _atlas == null:
		var re: int = ceili(edge_radius())
		var rd: int = ceili(dash_radius())
		var width: int = ATLAS_PAD * 2 + re * 2 + ATLAS_MIDDLE
		var height: int = ATLAS_PAD * 3 + re * 2 + rd * 2
		var img: Image = Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
		img.fill(Color(1.0, 1.0, 1.0, 0.0))
		_paint_capsule(img, atlas_row(true), edge_radius())
		_paint_capsule(img, atlas_row(false), dash_radius())
		_atlas = ImageTexture.create_from_image(img)
	return _atlas


## The atlas rect of a capsule row (edge or dash): x from ATLAS_PAD, the two
## half discs and the middle.
static func atlas_row(edge: bool) -> Rect2:
	var re: int = ceili(edge_radius())
	var r: int = re if edge else ceili(dash_radius())
	var top: int = ATLAS_PAD if edge else ATLAS_PAD * 2 + re * 2
	return Rect2(ATLAS_PAD, top, r * 2 + ATLAS_MIDDLE, r * 2)


static func _paint_capsule(img: Image, row: Rect2, radius: float) -> void:
	var r: float = row.size.y * 0.5
	var a: Vector2 = row.position + Vector2(r, r)
	var b: Vector2 = a + Vector2(ATLAS_MIDDLE, 0.0)
	for y: int in range(int(row.position.y) - 1, int(row.end.y) + 1):
		for x: int in range(int(row.position.x) - 1, int(row.end.x) + 1):
			var p: Vector2 = Vector2(x + 0.5, y + 0.5)
			var d: float = p.distance_to(Vector2(clampf(p.x, a.x, b.x), a.y))
			var cover: float = clampf(radius - d + 0.5, 0.0, 1.0)
			if cover > 0.0 and x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, cover))


func setup(layout: PoolLayout, balance: Balance) -> void:
	_layout = layout
	_pulse_period = maxf(0.05, balance.get_float("warning_pulse_period"))
	_indicator_radius = layout.px(balance.get_float("tide_indicator_radius"))
	queue_redraw()


func set_height(height_units: float) -> void:
	if not is_equal_approx(height_units, _height_units):
		_height_units = height_units
		queue_redraw()


func set_warning(active: bool) -> void:
	if active == _warning:
		return
	_warning = active
	_pulse_time = 0.0
	queue_redraw()


func set_tide(show: bool, phase: float, rising: bool) -> void:
	_show_indicator = show
	_tide_phase = phase
	_tide_rising = rising
	if not show:
		_turn_time = -1.0
	queue_redraw()


## The tide turned this frame (`Tide.turned_between`): the ring's accent
## starts (none under Reduce Motion). The arrow's direction is set by
## `set_tide` on this same frame, as before.
func turned() -> void:
	if reduce_motion or not _show_indicator:
		return
	_turn_time = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if _turn_time >= 0.0:
		_turn_time += delta
		if _turn_time >= TURN_PULSE_S:
			_turn_time = -1.0
		queue_redraw()
	if not _warning:
		return
	var before: int = int(_pulse_time / _pulse_period)
	_pulse_time += delta
	if int(_pulse_time / _pulse_period) != before:
		pulsed.emit()
	queue_redraw()


## The pulse share now: 0 at LINE_COLOUR, 1 at PULSE_LIGHT (a sine over the
## period, starting at its middle as before).
func pulse_share() -> float:
	return 0.5 + 0.5 * sin(TAU * _pulse_time / _pulse_period)


## The line's colour now (part 7.2): LINE_COLOUR out of a warning; in one,
## between LINE_COLOUR and PULSE_LIGHT, or PULSE_MID under Reduce Motion.
func line_colour() -> Color:
	if not _warning:
		return LINE_COLOUR
	if reduce_motion:
		return PULSE_MID
	return LINE_COLOUR.lerp(PULSE_LIGHT, pulse_share())


## The soft band's half height now (px).
func band_half_height() -> float:
	return WARNING_BAND_HALF if _warning else BAND_HALF


## The soft band's alpha at the line now (part 7.1, 7.2).
func band_alpha() -> float:
	if not _warning:
		return BAND_ALPHA
	if reduce_motion:
		return WARNING_BAND_ALPHA_STILL
	return lerpf(WARNING_BAND_ALPHA_MIN, WARNING_BAND_ALPHA_MAX, pulse_share())


## The indicator's scale at `seconds` into a turn's accent: 1 to 1.3 to 1
## over TURN_PULSE_S (a half sine), 1 outside it.
static func turn_scale(seconds: float) -> float:
	if seconds < 0.0 or seconds >= TURN_PULSE_S:
		return 1.0
	return 1.0 + (TURN_SCALE_PEAK - 1.0) * sin(PI * seconds / TURN_PULSE_S)


## The indicator's scale now (tests, QA).
func indicator_scale() -> float:
	return turn_scale(_turn_time)


## The indicator's centre for the line at `line_y` (unchanged place).
func indicator_centre(line_y: float) -> Vector2:
	return Vector2(_layout.right_x - INDICATOR_INSET - _indicator_radius, line_y - _indicator_radius - INDICATOR_INSET)


## The indicator's outer extent from its centre (px): the radius, half the
## fill and the halo.
func indicator_extent() -> float:
	return _indicator_radius + FILL_WIDTH * 0.5 + HALO_WIDTH


## Where the indicator's centre is drawn now: it scales about the lower right
## corner of its box, so the turn's accent grows up and inward, away from the
## line and the wall (the Board's pilot rule: nothing touches anything else).
func indicator_drawn_centre(line_y: float) -> Vector2:
	var centre: Vector2 = indicator_centre(line_y)
	var pivot: Vector2 = centre + Vector2(indicator_extent(), indicator_extent())
	return pivot + (centre - pivot) * indicator_scale()


## The indicator's radius (px; the data's `tide_indicator_radius`).
func indicator_radius() -> float:
	return _indicator_radius


## True while the arrow points up (tests).
func arrow_up() -> bool:
	return _tide_rising


## The dashes of the line from `left` to `right` (x ranges of each dash,
## round caps included): DASH long, DASH_GAP apart, the last one cut at
## `right`.
static func dash_spans(left: float, right: float) -> Array[Vector2]:
	var spans: Array[Vector2] = []
	var x: float = left
	while x < right:
		spans.append(Vector2(x, minf(x + DASH, right)))
		x += DASH + DASH_GAP
	return spans


func _draw() -> void:
	if _layout == null:
		return
	var y: float = _layout.height_to_y(_height_units)
	var colour: Color = line_colour()
	_draw_band(y, band_half_height(), band_alpha())
	var cap: float = LINE_WIDTH * 0.5
	var atlas: ImageTexture = dash_atlas()
	_edges_drawn = 0
	_atlas_rects = 0
	_unbatched_dash_draws = 0
	var spans: Array[Vector2] = dash_spans(_layout.left_x, _layout.right_x)
	# All edges first, then all dashes: every rect is DASH_ATLAS, so they batch.
	for pass_edge: bool in [true, false]:
		var radius: float = edge_radius() if pass_edge else dash_radius()
		var tone: Color = EDGE_COLOUR if pass_edge else colour
		var row: Rect2 = atlas_row(pass_edge)
		var rr: float = row.size.y * 0.5
		# Each region takes 1 transparent atlas px around the capsule (the pad), so
		# the antialiased rim is kept at a fractional line position.
		var left_src: Rect2 = Rect2(row.position - Vector2.ONE, Vector2(rr + 1.0, row.size.y + 2.0))
		var mid_src: Rect2 = Rect2(row.position + Vector2(rr + 0.5, -1.0), Vector2(ATLAS_MIDDLE - 1.0, row.size.y + 2.0))
		var right_src: Rect2 = Rect2(row.position + Vector2(rr + ATLAS_MIDDLE, -1.0), Vector2(rr + 1.0, row.size.y + 2.0))
		# The atlas row is whole px; a fractional radius keeps its size on screen.
		var k: float = radius / rr
		var h: float = (rr * 2.0 + 2.0) * k
		var cap_w: float = (rr + 1.0) * k
		for span: Vector2 in spans:
			# The dash's straight part (as before: the caps are inside the span; a
			# span shorter than a dash is a dot at its middle).
			var a: float = span.x + cap
			var b: float = span.y - cap
			if b <= a:
				a = (span.x + span.y) * 0.5
				b = a
			# The straight part starts at `a`; the left cap (with its 1 px margin) ends there.
			draw_texture_rect_region(atlas, Rect2(a - cap_w, y - h * 0.5, cap_w, h), left_src, tone)
			_atlas_rects += 1
			if b > a:
				draw_texture_rect_region(atlas, Rect2(a, y - h * 0.5, b - a, h), mid_src, tone)
				_atlas_rects += 1
			draw_texture_rect_region(atlas, Rect2(b, y - h * 0.5, cap_w, h), right_src, tone)
			_atlas_rects += 1
			if pass_edge:
				_edges_drawn += 1
	if _show_indicator:
		_draw_indicator(y, colour)


## The soft band: LINE_COLOUR at `alpha` on the line fading to 0 at `half`
## above and below (two vertex-coloured quads).
func _draw_band(y: float, half: float, alpha: float) -> void:
	var left: float = _layout.left_x
	var right: float = _layout.right_x
	var core: Color = Color(LINE_COLOUR, alpha)
	var edge: Color = Color(LINE_COLOUR, 0.0)
	draw_polygon(PackedVector2Array([Vector2(left, y - half), Vector2(right, y - half), Vector2(right, y), Vector2(left, y)]),
		PackedColorArray([edge, edge, core, core]))
	draw_polygon(PackedVector2Array([Vector2(left, y), Vector2(right, y), Vector2(right, y + half), Vector2(left, y + half)]),
		PackedColorArray([core, core, edge, edge]))


func _draw_indicator(line_y: float, colour: Color) -> void:
	var centre: Vector2 = indicator_drawn_centre(line_y)
	var r: float = _indicator_radius
	var s: float = indicator_scale()
	draw_set_transform(centre, 0.0, Vector2(s, s))
	draw_arc(Vector2.ZERO, r + FILL_WIDTH * 0.5 + HALO_WIDTH * 0.5, 0.0, TAU, ARC_POINTS, Color(LINE_COLOUR, HALO_ALPHA), HALO_WIDTH, true)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, ARC_POINTS, Color(colour, TRACK_ALPHA), TRACK_WIDTH, true)
	# Ring fill = tide phase (0 at high tide, full after a whole cycle).
	if _tide_phase > 0.0:
		draw_arc(Vector2.ZERO, r, -PI * 0.5, -PI * 0.5 + TAU * _tide_phase, ARC_POINTS, colour, FILL_WIDTH, true)
	# Direction arrow: up while rising, down while falling; a filled head.
	var up: float = -1.0 if _tide_rising else 1.0
	var tip: Vector2 = Vector2(0.0, up * r * ARROW_REACH)
	var base_y: float = tip.y - up * r * HEAD_HEIGHT
	var tail: Vector2 = Vector2(0.0, -up * r * ARROW_REACH)
	draw_line(tail, Vector2(0.0, base_y), colour, SHAFT_WIDTH, true)
	var half_base: float = r * HEAD_BASE * 0.5
	draw_colored_polygon(PackedVector2Array([tip, Vector2(half_base, base_y), Vector2(-half_base, base_y)]), colour)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
