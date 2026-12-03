class_name GuideLineView
extends Node2D
## The dashed vertical guide from the held piece to where it will land
## (section 4). The game updates it from a shape cast each physics frame
## while the player drags.

const COLOUR: Color = Color(1, 1, 1, 0.55)
const WIDTH: float = 3.0
const DASH: float = 14.0

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _shown: bool = false


func show_guide(from: Vector2, to: Vector2) -> void:
	_from = from
	_to = to
	_shown = true
	queue_redraw()


func hide_guide() -> void:
	if _shown:
		_shown = false
		queue_redraw()


func _draw() -> void:
	if not _shown or _to.y <= _from.y:
		return
	draw_dashed_line(_from, _to, COLOUR, WIDTH, DASH)
