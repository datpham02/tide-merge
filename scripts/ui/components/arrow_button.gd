class_name ArrowButton
extends UiGlossButton
## A square gloss button with a navy chevron, pointing left (`direction` -1) or
## right (1): the previous and next page of the Ocean Book. It looks like an
## `IconButton`; the chevron is drawn here, so no icon file is needed. At least
## 136 px square (`UiTokens.BOOK_ARROW`). A disabled arrow is dimmed.

const CHEVRON_WIDTH: float = 16.0

var direction: int = 1


func _init(point: int = 1) -> void:
	direction = point
	theme_type_variation = &"IconButton"
	edge_color = UiTokens.BLUE_BUTTON_DARK
	corner_radius = UiTokens.RADIUS_S
	custom_minimum_size = Vector2.ONE * float(UiTokens.BOOK_ARROW)
	focus_mode = Control.FOCUS_ALL


func _draw() -> void:
	super._draw()
	var middle: Vector2 = size * 0.5
	var reach: float = minf(size.x, size.y) * 0.17
	var tip: float = float(direction) * reach * 0.6
	var colour: Color = UiTokens.NAVY
	colour.a = 0.35 if disabled else 1.0
	var points: PackedVector2Array = [
		middle + Vector2(-tip, -reach * 1.4), middle + Vector2(tip, 0.0), middle + Vector2(-tip, reach * 1.4),
	]
	draw_polyline(points, colour, CHEVRON_WIDTH, true)
	for point: Vector2 in points:
		draw_circle(point, CHEVRON_WIDTH * 0.5, colour, true, -1.0, true)
