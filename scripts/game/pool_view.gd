class_name PoolView
extends Node2D
## Draws the pool as a slice of ocean in a glass tank (style sheet colours, the
## approved mock `art_src/mockups/game-screen.svg` and the Board's UI reference
## `art_src/review/SOU-111/board-ui-reference.png`): a smooth light-cyan to deep
## blue water gradient, soft light rays, a few faint fish, rising bubbles, a
## wavy surface with foam, a sandy floor with coral and seaweed, a pale glass
## rim and the single dark outline `#2B2D42` with rounded bottom corners. In
## the Tilt variant the water surface line tilts by up to `tilt_visual_max_deg`;
## the pool itself never rotates. Visual only: the size, position and colliders
## come from `PoolLayout` and are not touched here. Everything drawn here is
## behind the pieces (it is the first child of the world) and is never a
## collider.

const WATER_TOP: Color = Color("#8BEAF5")
const WATER_MID: Color = Color("#2DB4E6")
const WATER_BOTTOM: Color = Color("#1257B3")
const WATER_MID_AT: float = 0.4
const GLASS_RIM: Color = Color("#EAF6F8")
const OUTLINE: Color = Color("#2B2D42")
const SHADOW: Color = Color(0.168627, 0.176471, 0.258824, 0.28)
const FOAM: Color = Color(1, 1, 1, 0.9)
const BUBBLE: Color = Color(1, 1, 1, 0.3)
const RIM_WIDTH: float = 14.0
const OUTLINE_WIDTH: float = 18.0
const CORNER_RADIUS: float = 36.0
const SHADOW_OFFSET: Vector2 = Vector2(0.0, 10.0)
const ARC_STEPS: int = 8
const SAND_HEIGHT: float = 56.0
const WAVE_AMPLITUDE: float = 5.0
const WAVE_LENGTH: float = 110.0
## Rising bubbles: x fraction, speed (px/s), radius (px), start offset (0..1).
const BUBBLES: Array[Vector4] = [
	Vector4(0.14, 38.0, 9.0, 0.10), Vector4(0.22, 52.0, 6.0, 0.55), Vector4(0.82, 44.0, 8.0, 0.30),
	Vector4(0.88, 36.0, 11.0, 0.80), Vector4(0.50, 58.0, 6.0, 0.45), Vector4(0.33, 46.0, 7.0, 0.90),
	Vector4(0.68, 40.0, 6.0, 0.65), Vector4(0.58, 32.0, 10.0, 0.20),
]

## Slack water (m5-design.md 4.2, 8.1): returns how calm the surface is, 0
## (the normal ripple) to 1 (a straight line). The game binds
## `SlackEvent.presence`; unbound, the surface always ripples. The calm only
## scales the ripple: the surface line keeps its place and its tilt.
var calm_source: Callable = Callable()

## Slack made plain (Board, 2026-12-09): as the water calms, the surface waves
## and the rising bubbles slow to a stop (their clock runs at 1 − calm), the
## surface becomes one bright straight line with a soft sheen under it, and a
## pale, desaturated blue wash of up to CALM_TINT_ALPHA covers the water.
const CALM_TINT: Color = Color("#DDEBF2")
const CALM_TINT_ALPHA: float = 0.18
## Phase 4 (phase4-effects.md 8.3, SOU-262): the calm line is 8 px at 0.8.
const CALM_LINE: Color = Color(1, 1, 1, 0.8)
const CALM_LINE_WIDTH: float = 8.0
const CALM_SHEEN_HEIGHT: float = 34.0
## Surface glints (8.3): while `calm()` is GLINT_FROM_CALM or more, one
## `sparkle.png` at each of GLINT_X (shares of the inner width) on the surface
## line, over it; boxes GLINT_MIN_PX to GLINT_MAX_PX (at 1080 px width) by
## index, white at GLINT_ALPHA x calm, each twinkling on its own GLINT_CYCLE_S
## (scale GLINT_SCALE_LOW to 1 and alpha 0 to 1 and back, phases spread).
## All of one texture in this canvas item, so they batch. None under Reduce
## Motion.
const GLINT_TEXTURE: Texture2D = preload("res://assets/ui/art/phase2/sparkle.png")
const GLINT_X: Array[float] = [0.15, 0.32, 0.5, 0.68, 0.85]
const GLINT_FROM_CALM: float = 0.5
const GLINT_MIN_PX: float = 16.0
const GLINT_MAX_PX: float = 24.0
const GLINT_ALPHA: float = 0.7
const GLINT_CYCLE_S: float = 1.5
const GLINT_SCALE_LOW: float = 0.6

## SOU-252 (phase4-effects.md part 9): the Game Over sink's wash over the
## water body, under the pieces and over the calm tint. The game sets its
## alpha (0 to SINK_WASH_ALPHA) as the pile sinks and back to 0 at a revive or
## a new game.
const SINK_WASH: Color = Color("#0A2E70")
const SINK_WASH_ALPHA: float = 0.25

## Reduce Motion: the calm has no fade; it is full whenever the slack shows.
var reduce_motion: bool = false

var _sink_wash: float = 0.0

## False when a `PoolBackground` paints the scene behind this view (SOU-194):
## the water fill, rays, fish and floor are then left out, and only the
## bubbles, slack wash, surface and glass are drawn here, over the background.
var draws_scene: bool = true

var _layout: PoolLayout
## Pixel sizes at 1080 px width x this (the pool's scale).
var _size_scale: float = 1.0
var _surface_angle_deg: float = 0.0
var _max_surface_deg: float = 0.0
var _time: float = 0.0
## The clock of the surface waves and the bubbles: it slows and stops in a slack.
var _water_time: float = 0.0


func setup(layout: PoolLayout, balance: Balance) -> void:
	_layout = layout
	_max_surface_deg = balance.get_float("tilt_visual_max_deg")
	_size_scale = layout.pixels_per_unit / Effects.reference_px_per_unit(balance)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_water_time += delta * (1.0 - calm())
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
	# Water, light and life inside it.
	if draws_scene:
		_draw_water(surface_left, surface_right)
		_draw_rays(top_y)
		_draw_fish(top_y)
	_draw_bubbles(top_y)
	if draws_scene:
		_draw_floor()
	_draw_calm_tint(surface_left, surface_right)
	_draw_sink_wash(surface_left, surface_right)
	# The wavy surface with foam, and the slack's glints over it.
	_draw_surface(surface_left, surface_right)
	_draw_glints(surface_left, surface_right)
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
	draw_line(Vector2(glint_x, top_y + 60.0), Vector2(glint_x, _layout.floor_y - SAND_HEIGHT - 40.0), Color(1, 1, 1, 0.22), 8.0, true)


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


## The two bottom corner arcs of the water body, right corner then left corner.
func _bottom_arcs() -> PackedVector2Array:
	var left: float = _layout.left_x
	var right: float = _layout.right_x
	var floor_y: float = _layout.floor_y
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in range(ARC_STEPS + 1):
		var angle: float = (PI * 0.5) * float(step) / ARC_STEPS
		points.append(Vector2(right - CORNER_RADIUS, floor_y - CORNER_RADIUS) + Vector2(cos(angle), sin(angle)) * CORNER_RADIUS)
	for step: int in range(ARC_STEPS + 1):
		var angle: float = PI * 0.5 + (PI * 0.5) * float(step) / ARC_STEPS
		points.append(Vector2(left + CORNER_RADIUS, floor_y - CORNER_RADIUS) + Vector2(cos(angle), sin(angle)) * CORNER_RADIUS)
	return points


func _water_colour(y: float, top_y: float) -> Color:
	var span: float = maxf(_layout.floor_y - top_y, 1.0)
	var t: float = clampf((y - top_y) / span, 0.0, 1.0)
	if t < WATER_MID_AT:
		return WATER_TOP.lerp(WATER_MID, t / WATER_MID_AT)
	return WATER_MID.lerp(WATER_BOTTOM, (t - WATER_MID_AT) / (1.0 - WATER_MID_AT))


## Fills the water body with a three-stop vertical gradient (light cyan, ocean
## blue, deep blue) as two convex polygons with per-vertex colours.
func _draw_water(surface_left: float, surface_right: float) -> void:
	var left: float = _layout.left_x
	var right: float = _layout.right_x
	var top_y: float = minf(surface_left, surface_right)
	var span: float = maxf(_layout.floor_y - top_y, 1.0)
	var mid_y: float = maxf(top_y + span * WATER_MID_AT, maxf(surface_left, surface_right) + 1.0)
	var upper: PackedVector2Array = PackedVector2Array([
		Vector2(left, surface_left), Vector2(right, surface_right), Vector2(right, mid_y), Vector2(left, mid_y),
	])
	var upper_colours: PackedColorArray = PackedColorArray()
	for point: Vector2 in upper:
		upper_colours.append(_water_colour(point.y, top_y))
	draw_polygon(upper, upper_colours)
	var lower: PackedVector2Array = PackedVector2Array([Vector2(left, mid_y), Vector2(right, mid_y)])
	lower.append_array(_bottom_arcs())
	var lower_colours: PackedColorArray = PackedColorArray()
	for point: Vector2 in lower:
		lower_colours.append(_water_colour(point.y, top_y))
	draw_polygon(lower, lower_colours)


## Soft light rays slanting down from the surface, kept inside the walls.
func _draw_rays(top_y: float) -> void:
	var width: float = _layout.right_x - _layout.left_x
	var depth: float = _layout.floor_y - top_y
	for fraction: float in [0.12, 0.38, 0.66, 0.9]:
		var x: float = _layout.left_x + width * fraction
		var points: PackedVector2Array = PackedVector2Array([
			Vector2(x, top_y), Vector2(x + width * 0.12, top_y),
			Vector2(x + width * 0.12 + depth * 0.2, _layout.floor_y - SAND_HEIGHT), Vector2(x + depth * 0.2 - width * 0.06, _layout.floor_y - SAND_HEIGHT),
		])
		for index: int in range(points.size()):
			points[index].x = clampf(points[index].x, _layout.left_x, _layout.right_x)
		draw_colored_polygon(points, Color(1.0, 1.0, 1.0, 0.045))


## A few faint fish silhouettes, drifting slowly.
func _draw_fish(top_y: float) -> void:
	var width: float = _layout.right_x - _layout.left_x
	var depth: float = _layout.floor_y - top_y
	var colour: Color = Color(0.03, 0.17, 0.42, 0.14)
	var drift: float = sin(_time * 0.3) * 18.0
	UiDecor.fish(self, Vector2(_layout.left_x + width * 0.78 + drift, top_y + depth * 0.46), 64.0, colour)
	UiDecor.fish(self, Vector2(_layout.left_x + width * 0.24 - drift, top_y + depth * 0.68), 48.0, colour)
	UiDecor.fish(self, Vector2(_layout.left_x + width * 0.6 + drift, top_y + depth * 0.2), 36.0, colour)


## Bubbles that rise from the floor to the surface and start again.
func _draw_bubbles(top_y: float) -> void:
	var width: float = _layout.right_x - _layout.left_x
	var travel: float = maxf(_layout.floor_y - SAND_HEIGHT - top_y - 24.0, 1.0)
	for bubble: Vector4 in BUBBLES:
		var progress: float = fposmod(bubble.w * travel + _water_time * bubble.y, travel)
		var y: float = _layout.floor_y - SAND_HEIGHT - progress
		var x: float = _layout.left_x + width * bubble.x + sin(progress * 0.03 + bubble.w * 6.0) * 8.0
		draw_circle(Vector2(x, y), bubble.z, BUBBLE)
		draw_arc(Vector2(x, y), bubble.z, 0.0, TAU, 16, Color(1, 1, 1, 0.5), 2.0, true)
		draw_circle(Vector2(x - bubble.z * 0.35, y - bubble.z * 0.35), bubble.z * 0.22, Color(1, 1, 1, 0.7))


## The sandy floor inside the tank with coral, seaweed and a starfish at the
## corners (kept to the sides so the creatures stay readable).
func _draw_floor() -> void:
	var left: float = _layout.left_x
	var right: float = _layout.right_x
	var sand_top: float = _layout.floor_y - SAND_HEIGHT
	var points: PackedVector2Array = UiDecor.wave_points(left, right, sand_top, 5.0, 170.0, 0.3)
	var crest: PackedVector2Array = points.duplicate()
	points.append_array(_bottom_arcs())
	# Sand gradient: light on the crest, a warmer sand at the bottom.
	var colours: PackedColorArray = PackedColorArray()
	for point: Vector2 in points:
		var depth: float = clampf((point.y - sand_top) / maxf(_layout.floor_y - sand_top, 1.0), 0.0, 1.0)
		colours.append(UiTokens.SAND.lightened(0.18).lerp(UiTokens.SAND_DARK, depth))
	draw_polygon(points, colours)
	draw_polyline(crest, Color(1.0, 1.0, 1.0, 0.55), 4.0, true)
	var width: float = right - left
	# Clumps stand at the two sides, behind the pieces; the middle stays clear.
	var base: float = sand_top + 10.0
	UiDecor.seaweed(self, Vector2(left + width * 0.04, base - 2.0), 116.0, UiTokens.SEAWEED, _time * 0.8)
	UiDecor.coral(self, Vector2(left + width * 0.1, base), 64.0, UiTokens.CORAL_PINK)
	UiDecor.seaweed(self, Vector2(left + width * 0.155, base - 2.0), 84.0, UiTokens.SOFT_GREEN_DARK, _time * 0.8 + 0.7)
	UiDecor.coral(self, Vector2(right - width * 0.1, base), 72.0, UiTokens.CORAL_PURPLE)
	UiDecor.seaweed(self, Vector2(right - width * 0.16, base - 2.0), 90.0, UiTokens.SOFT_GREEN_DARK, _time * 0.8 + 2.1)
	UiDecor.seaweed(self, Vector2(right - width * 0.04, base - 2.0), 128.0, UiTokens.SEAWEED, _time * 0.8 + 1.4)
	UiDecor.coral(self, Vector2(right - width * 0.21, base + 4.0), 40.0, UiTokens.CORAL_PINK)
	UiDecor.starfish(self, Vector2(left + width * 0.27, sand_top + 28.0), 14.0, UiTokens.STARFISH)
	UiDecor.starfish(self, Vector2(right - width * 0.29, sand_top + 32.0), 11.0, UiTokens.CORAL_PINK)


## The water surface: a wavy foam line along the (tilted) surface, with a
## second softer line below it.
func _draw_surface(surface_left: float, surface_right: float) -> void:
	var left: float = _layout.left_x
	var right: float = _layout.right_x
	var phase: float = _water_time * 1.2
	var amplitude: float = surface_amplitude()
	var still: float = calm()
	if still > 0.0:
		# The calm surface: a bright straight line and a soft sheen under it.
		var sheen: PackedVector2Array = PackedVector2Array([
			Vector2(left, surface_left), Vector2(right, surface_right),
			Vector2(right, surface_right + CALM_SHEEN_HEIGHT), Vector2(left, surface_left + CALM_SHEEN_HEIGHT),
		])
		var white: Color = Color(1, 1, 1, 0.3 * still)
		draw_polygon(sheen, PackedColorArray([white, white, Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0)]))
		draw_line(Vector2(left, surface_left), Vector2(right, surface_right), Color(CALM_LINE, CALM_LINE.a * still), CALM_LINE_WIDTH, true)
	for line: int in range(2):
		var points: PackedVector2Array = PackedVector2Array()
		var x: float = left
		while x < right + 12.0:
			var clamped: float = minf(x, right)
			var t: float = (clamped - left) / maxf(right - left, 1.0)
			var base_y: float = lerpf(surface_left, surface_right, t) + float(line) * 18.0
			points.append(Vector2(clamped, base_y + sin((clamped / WAVE_LENGTH) * TAU + phase + float(line)) * amplitude))
			x += 14.0
		draw_polyline(points, FOAM if line == 0 else Color(1, 1, 1, 0.35), 6.0 if line == 0 else 4.0, true)


## The slack's surface glints now (8.3): [centre, box side, alpha] for each
## glint drawn (none under GLINT_FROM_CALM or with Reduce Motion).
func glints() -> Array[Array]:
	var drawn: Array[Array] = []
	var still: float = calm()
	if _layout == null or reduce_motion or still < GLINT_FROM_CALM:
		return drawn
	var half_width: float = (_layout.right_x - _layout.left_x) * 0.5
	var rise: float = tan(deg_to_rad(_surface_angle_deg)) * half_width
	var surface_left: float = _layout.wall_top_y + rise
	var surface_right: float = _layout.wall_top_y - rise
	var count: int = GLINT_X.size()
	for index: int in count:
		var share: float = GLINT_X[index]
		var at: Vector2 = Vector2(lerpf(_layout.left_x, _layout.right_x, share), lerpf(surface_left, surface_right, share))
		# Phases spread over the cycle with a stride, so neighbours differ.
		var phase: float = fposmod(_time / GLINT_CYCLE_S + float((index * 2) % count) / float(count), 1.0)
		var twinkle: float = 0.5 - 0.5 * cos(TAU * phase)
		var box: float = lerpf(GLINT_MIN_PX, GLINT_MAX_PX, float(index) / float(maxi(count - 1, 1))) * _size_scale
		var side: float = box * lerpf(GLINT_SCALE_LOW, 1.0, twinkle)
		drawn.append([at, side, GLINT_ALPHA * still * twinkle])
	return drawn


func _draw_glints(_surface_left: float, _surface_right: float) -> void:
	for glint: Array in glints():
		var side: float = float(glint[1])
		var alpha: float = float(glint[2])
		if alpha <= 0.0 or side <= 0.0:
			continue
		draw_texture_rect(GLINT_TEXTURE, Rect2((glint[0] as Vector2) - Vector2(side, side) * 0.5, Vector2(side, side)), false, Color(1.0, 1.0, 1.0, alpha))


## The calm line's width and alpha now (8.3; tests, QA): CALM_LINE_WIDTH at
## CALM_LINE.a x calm, 0 alpha with no calm.
func calm_line() -> Vector2:
	return Vector2(CALM_LINE_WIDTH, CALM_LINE.a * calm())


## The Tilt surface angle in degrees, as drawn here (the background clips its
## water to the same line).
func surface_angle_deg() -> float:
	return _surface_angle_deg


## The slack's pale wash over the whole water body (behind the pieces), at
## CALM_TINT_ALPHA × calm.
func _draw_calm_tint(surface_left: float, surface_right: float) -> void:
	var alpha: float = calm_tint_alpha()
	if alpha <= 0.0:
		return
	var body: PackedVector2Array = PackedVector2Array([Vector2(_layout.left_x, surface_left), Vector2(_layout.right_x, surface_right)])
	body.append_array(_bottom_arcs())
	draw_colored_polygon(body, Color(CALM_TINT, alpha))


## The sink wash's alpha (part 9): clamped to 0 .. SINK_WASH_ALPHA.
func set_sink_wash(alpha: float) -> void:
	var value: float = clampf(alpha, 0.0, SINK_WASH_ALPHA)
	if not is_equal_approx(value, _sink_wash):
		_sink_wash = value
		queue_redraw()


## The sink wash's alpha now (tests, QA).
func sink_wash() -> float:
	return _sink_wash


## The sink wash over the whole water body (behind the pieces, over the calm).
func _draw_sink_wash(surface_left: float, surface_right: float) -> void:
	if _sink_wash <= 0.0:
		return
	var body: PackedVector2Array = PackedVector2Array([Vector2(_layout.left_x, surface_left), Vector2(_layout.right_x, surface_right)])
	body.append_array(_bottom_arcs())
	draw_colored_polygon(body, Color(SINK_WASH, _sink_wash))


## The wash's opacity now (tests, QA): 0 with no slack, CALM_TINT_ALPHA when calm.
func calm_tint_alpha() -> float:
	return CALM_TINT_ALPHA * calm()


## True while the surface waves and bubbles are stopped (a full calm).
func water_still() -> bool:
	return calm() >= 1.0


## How calm the surface is now, 0 (ripple) to 1 (flat).
func calm() -> float:
	if not calm_source.is_valid():
		return 0.0
	var value: float = clampf(float(calm_source.call()), 0.0, 1.0)
	if reduce_motion:
		return 1.0 if value > 0.0 else 0.0
	return value


## The surface ripple's amplitude now, in pixels (tests, QA).
func surface_amplitude() -> float:
	return WAVE_AMPLITUDE * (1.0 - calm())
