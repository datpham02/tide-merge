class_name UiGlossButton
extends Button
## A chunky button with a lighter top highlight and a darker bottom edge (the 3D
## look of the reference). The fill, border and corner come from the theme
## variation; this only paints the highlight and the lip on top. Used by
## PrimaryButton and IconButton. The press-scale of 0.95 is wired by `UiMotion`.

## Colour of the darker bottom lip, inside the border.
@export var edge_color: Color = UiTokens.GOLD_DARK
## Corner radius the theme variation uses (px), so the lip follows the corners.
@export var corner_radius: int = UiTokens.RADIUS_M

var _lip: StyleBoxFlat = StyleBoxFlat.new()
var _gloss: StyleBoxFlat = StyleBoxFlat.new()


func _ready() -> void:
	_gloss.bg_color = Color(1.0, 1.0, 1.0, 0.4)
	_gloss.set_corner_radius_all(18)
	_lip.corner_radius_bottom_left = maxi(corner_radius - UiTokens.BORDER, 0)
	_lip.corner_radius_bottom_right = maxi(corner_radius - UiTokens.BORDER, 0)
	_lip.bg_color = edge_color
	_lip.bg_color.a = 0.85
	resized.connect(queue_redraw)


func _draw() -> void:
	if disabled or size.x < 60.0 or size.y < 60.0:
		return
	var inset: float = float(UiTokens.BORDER)
	var lip_height: float = clampf(size.y * 0.11, 10.0, 18.0)
	if not button_pressed and not is_pressed():
		draw_style_box(_lip, Rect2(inset, size.y - inset - lip_height, size.x - inset * 2.0, lip_height))
	var side: float = minf(float(corner_radius) * 0.6, size.x * 0.3)
	draw_style_box(_gloss, Rect2(inset + side, inset + 8.0, size.x - (inset + side) * 2.0, minf(size.y * 0.15, 24.0)))
