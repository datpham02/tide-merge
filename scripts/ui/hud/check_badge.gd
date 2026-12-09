class_name CheckBadge
extends Control
## A round green badge with a white check, navy edged: "the creature is made"
## on the Make goal pill. Draws only; it never catches a touch.


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var centre: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5 - 2.0
	draw_circle(centre, radius, UiTokens.NAVY, true, -1.0, true)
	draw_circle(centre, radius - 3.0, UiTokens.SOFT_GREEN, true, -1.0, true)
	var unit: float = radius * 0.5
	var points: PackedVector2Array = [centre + Vector2(-0.8, 0.05) * unit, centre + Vector2(-0.2, 0.65) * unit, centre + Vector2(0.85, -0.6) * unit]
	draw_polyline(points, UiTokens.WHITE, maxf(radius * 0.26, 3.0), true)
