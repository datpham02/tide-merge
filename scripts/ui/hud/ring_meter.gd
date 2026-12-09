class_name RingMeter
extends Control
## A ring that shows a fraction (the Survive goal's drops / N, the drops chip's
## end window): a faint track, a sweep from the top clockwise, a navy edge on
## both sides so it reads on light and on amber plates. Draws only; it never
## catches a touch.

const EDGE_PX: float = 3.0
## Segments for a full circle: enough that no corner shows on a 200 px ring.
const RING_POINTS: int = 96

@export var fraction: float = 1.0:
	set(value):
		fraction = clampf(value, 0.0, 1.0)
		queue_redraw()
@export var ring_width: float = 9.0:
	set(value):
		ring_width = value
		queue_redraw()
@export var sweep_color: Color = Color("#FFC531"):
	set(value):
		sweep_color = value
		queue_redraw()
@export var track_color: Color = Color(0.168627, 0.176471, 0.258824, 0.3):
	set(value):
		track_color = value
		queue_redraw()
## Draw the navy edge around the sweep (off when the sweep is navy itself).
@export var edged: bool = true:
	set(value):
		edged = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var centre: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5 - ring_width * 0.5 - EDGE_PX
	if radius <= 0.0:
		return
	draw_arc(centre, radius, 0.0, TAU, RING_POINTS, track_color, ring_width, true)
	if fraction <= 0.0:
		return
	var from: float = -PI * 0.5
	var to: float = from + TAU * fraction
	var steps: int = maxi(int(ceil(float(RING_POINTS) * fraction)), 2)
	if edged:
		draw_arc(centre, radius, from, to, steps, UiTokens.NAVY, ring_width + 2.0 * EDGE_PX, true)
	draw_arc(centre, radius, from, to, steps, sweep_color, ring_width, true)
