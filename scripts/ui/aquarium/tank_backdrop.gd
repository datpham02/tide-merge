class_name TankBackdrop
extends Control
## The water picture of the tank (phase2-design.md 2.3 layer 1): one 952 x 1800
## `tank_back_<id>` picture drawn at the tank's width, anchored to the tank's
## **bottom** and cropped at the top on a shorter tank; never stretched. Its bottom
## 147 px is the sand band. The picture is a TextureRect child, placed again only
## when the tank is resized (nothing redraws per frame). The tank clips it to the
## rounded glass. It takes no touches.

var _art: TextureRect = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art = TextureRect.new()
	_art.name = "Art"
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_art)
	resized.connect(_place)


func set_art(texture: Texture2D) -> void:
	_art.texture = texture
	_place()


func texture() -> Texture2D:
	return _art.texture


## Scale from the art's pixels to the tank's (1 at every supported size: the tank is
## always 952 wide).
func art_scale() -> float:
	return size.x / AquariumTokens.BACKDROP_SIZE.x


## Height of the sand band in the tank's pixels.
func sand_height() -> float:
	return UiTokens.AQUA_SAND_PX * art_scale()


## Where the sand starts, measured from the top of the tank.
func sand_top() -> float:
	return size.y - sand_height()


## The picture's rectangle in this control (its top is above 0 on a tank shorter
## than the file: the part above the tank is cropped by the glass).
func art_rect() -> Rect2:
	return Rect2(_art.position, _art.size)


func _place() -> void:
	var drawn: Vector2 = AquariumTokens.BACKDROP_SIZE * art_scale()
	_art.size = drawn
	_art.position = Vector2(0.0, size.y - drawn.y)
