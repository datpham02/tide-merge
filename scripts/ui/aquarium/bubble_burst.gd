class_name BubbleBurst
extends Node2D
## A few small bubbles that rise and fade where something was placed, put away or
## tapped (m4-design.md 2.3, 11.1: 6 bubbles on a place, 4 on a resident tap, a small
## ring on a put away). Pure decoration: no input, frees itself when it ends. The
## spread is fixed (no random numbers), so two runs look the same.

const RISE_PX: float = 110.0
const LIFE_S: float = 0.6
const RADIUS_MIN: float = 6.0
const RADIUS_MAX: float = 14.0

var _count: int = 0
var _ring: bool = false
var _progress: float = 0.0


## Starts a burst of `count` bubbles at `at` (the parent's coordinates). `ring`
## draws them on a circle that opens instead (the put-away ring).
static func spawn(parent: Node, at: Vector2, count: int, ring: bool = false) -> BubbleBurst:
	var burst: BubbleBurst = BubbleBurst.new()
	burst.position = at
	burst._count = maxi(count, 1)
	burst._ring = ring
	parent.add_child(burst)
	var tween: Tween = burst.create_tween()
	tween.tween_property(burst, "_progress", 1.0, LIFE_S)
	tween.tween_callback(burst.queue_free)
	return burst


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var fade: float = 1.0 - _progress
	for index: int in range(_count):
		var share: float = float(index) / float(maxi(_count - 1, 1))
		var radius: float = lerpf(RADIUS_MIN, RADIUS_MAX, fmod(float(index) * 0.37, 1.0))
		var spot: Vector2
		if _ring:
			var angle: float = TAU * float(index) / float(_count)
			spot = Vector2(cos(angle), sin(angle)) * (24.0 + 46.0 * _progress)
		else:
			spot = Vector2(lerpf(-34.0, 34.0, share), -RISE_PX * _progress * lerpf(0.7, 1.0, fmod(float(index) * 0.61, 1.0)))
		draw_circle(spot, radius, Color(1.0, 1.0, 1.0, 0.55 * fade), true, -1.0, true)
		draw_arc(spot, radius, 0.0, TAU, 32, Color(UiTokens.NAVY, 0.7 * fade), 2.0, true)
