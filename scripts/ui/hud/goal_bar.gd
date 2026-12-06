class_name GoalBar
extends Control
## The thin progress bar under the Score goal's target (score / target): a navy
## edged track with a gold fill. Draws only; it never catches a touch.

@export var fraction: float = 0.0:
	set(value):
		fraction = clampf(value, 0.0, 1.0)
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var inset: float = float(UiTokens.BORDER_THIN - 1)
	var track: StyleBoxFlat = _box(Color(UiTokens.NAVY, 0.18))
	track.set_border_width_all(int(inset))
	track.border_color = UiTokens.NAVY
	draw_style_box(track, Rect2(Vector2.ZERO, size))
	if fraction <= 0.0:
		return
	var width: float = maxf((size.x - 2.0 * inset) * fraction, size.y - 2.0 * inset)
	draw_style_box(_box(UiTokens.GOLD), Rect2(Vector2(inset, inset), Vector2(width, size.y - 2.0 * inset)))


func _box(color: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(int(size.y * 0.5))
	return box
