class_name LimitLineView
extends Node2D
## The dashed limit line (or tide line) across the pool, its red warning
## flash (section 5) and the tide indicator ring with a direction arrow
## (section 7). The game sets the height every frame.

const LINE_COLOUR: Color = Color("#FF5C5C")
const FLASH_COLOUR: Color = Color("#FFFFFF")
const LINE_WIDTH: float = 4.0
const DASH: float = 18.0
const INDICATOR_INSET: float = 12.0
## The held tide's pause mark (Slack water): navy bars on a cream disc.
const HELD_DISC: Color = Color("#FFF3D6")
const HELD_MARK: Color = Color("#2B2D42")

var _layout: PoolLayout
var _height_units: float = 0.0
var _warning: bool = false
var _pulse_period: float = 0.5
var _pulse_time: float = 0.0
var _show_indicator: bool = false
var _tide_phase: float = 0.0
var _tide_rising: bool = false
var _indicator_radius: float = 0.0
var _tide_held: bool = false
## Emitted on every warning pulse so a low sound can play.
signal pulsed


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
	queue_redraw()


## Slack water holds the tide (m5-design.md 4.2, 8.1): the indicator shows a
## pause mark (two bars) in place of its direction arrow while `held`.
func set_tide_hold(held: bool) -> void:
	if held == _tide_held:
		return
	_tide_held = held
	queue_redraw()


func is_tide_held() -> bool:
	return _tide_held


func _process(delta: float) -> void:
	if not _warning:
		return
	var before: int = int(_pulse_time / _pulse_period)
	_pulse_time += delta
	if int(_pulse_time / _pulse_period) != before:
		pulsed.emit()
	queue_redraw()


func _draw() -> void:
	if _layout == null:
		return
	var y: float = _layout.height_to_y(_height_units)
	var colour: Color = LINE_COLOUR
	if _warning:
		var pulse: float = 0.5 + 0.5 * sin(TAU * _pulse_time / _pulse_period)
		colour = LINE_COLOUR.lerp(FLASH_COLOUR, pulse)
	draw_dashed_line(Vector2(_layout.left_x, y), Vector2(_layout.right_x, y), colour, LINE_WIDTH, DASH)
	if _warning:
		draw_rect(Rect2(_layout.left_x, y - LINE_WIDTH * 2.0, _layout.right_x - _layout.left_x, LINE_WIDTH * 4.0), Color(colour, 0.25))
	if _show_indicator:
		_draw_indicator(y, colour)


func _draw_indicator(line_y: float, colour: Color) -> void:
	var centre: Vector2 = Vector2(_layout.right_x - INDICATOR_INSET - _indicator_radius, line_y - _indicator_radius - INDICATOR_INSET)
	draw_arc(centre, _indicator_radius, 0.0, TAU, 32, Color(colour, 0.5), 3.0)
	# Ring fill = tide phase (0 at high tide, full after a whole cycle).
	draw_arc(centre, _indicator_radius, -PI * 0.5, -PI * 0.5 + TAU * _tide_phase, 32, colour, 6.0)
	if _tide_held:
		# Pause mark (Board 2026-12-09: plainly visible): a cream disc and two
		# thick upright navy bars, so the stopped tide reads at a glance.
		draw_circle(centre, _indicator_radius * 0.9, HELD_DISC)
		draw_arc(centre, _indicator_radius * 0.9, 0.0, TAU, 32, HELD_MARK, 3.0)
		var bar_half: float = _indicator_radius * 0.45
		var gap: float = _indicator_radius * 0.24
		draw_line(centre + Vector2(-gap, -bar_half), centre + Vector2(-gap, bar_half), HELD_MARK, 7.0)
		draw_line(centre + Vector2(gap, -bar_half), centre + Vector2(gap, bar_half), HELD_MARK, 7.0)
		return
	# Direction arrow: up while rising, down while falling.
	var tip: float = -_indicator_radius * 0.5 if _tide_rising else _indicator_radius * 0.5
	var tail: float = -tip
	draw_line(centre + Vector2(0, tail), centre + Vector2(0, tip), colour, 3.0)
	var wing: float = _indicator_radius * 0.3
	var wing_y: float = tip + (wing if _tide_rising else -wing)
	draw_line(centre + Vector2(0, tip), centre + Vector2(-wing, wing_y), colour, 3.0)
	draw_line(centre + Vector2(0, tip), centre + Vector2(wing, wing_y), colour, 3.0)
