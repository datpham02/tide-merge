class_name TankBackdrop
extends Control
## The water picture of the tank (m4-design.md 2.2, style sheet 22.3): one 952 x 1130
## panel with the sand band at its foot, drawn at the tank's width and anchored to the
## bottom. On a taller tank the top colour is extended upward (the extension is a
## rounded rectangle that meets the art's own rounded top corners); on a shorter one
## the top of the art is cropped. It takes no touches.

var _texture: Texture2D = null
var _top_colour: Color = UiTokens.SKY_LIGHT


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func set_art(texture: Texture2D) -> void:
	_texture = texture
	if texture != null:
		var image: Image = texture.get_image()
		if image != null and image.get_width() > 0:
			_top_colour = image.get_pixel(image.get_width() / 2, mini(2, image.get_height() - 1))
	queue_redraw()


func texture() -> Texture2D:
	return _texture


## Scale from the art's pixels to the tank's (1 at the 1080 base).
func art_scale() -> float:
	return size.x / UiTokens.AQUA_BACKDROP_SIZE.x


## Height of the sand band in the tank's pixels.
func sand_height() -> float:
	return UiTokens.AQUA_SAND_PX * art_scale()


## Where the sand starts, measured from the top of the tank.
func sand_top() -> float:
	return size.y - sand_height()


func _draw() -> void:
	if _texture == null:
		return
	var scale_now: float = art_scale()
	var art_height: float = UiTokens.AQUA_BACKDROP_SIZE.y * scale_now
	var top: float = size.y - art_height
	if top > 0.0:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = _top_colour
		style.corner_radius_top_left = UiTokens.AQUA_RADIUS
		style.corner_radius_top_right = UiTokens.AQUA_RADIUS
		draw_style_box(style, Rect2(0.0, 0.0, size.x, top + 80.0 * scale_now))
	draw_texture_rect(_texture, Rect2(0.0, top, size.x, art_height), false)
