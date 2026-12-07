class_name DecorArt
extends RefCounted
## Helpers for the decor PNGs (style sheet 22.2): every item is a 512 px canvas
## with the item inside it, so the card fits the opaque area into its picture box
## and the tank hit-tests on it. The opaque rectangle of a picture is read once
## (`Image.get_used_rect`) and kept per texture path.

## The canvas the art is drawn on, and where a floor item stands in it.
const CANVAS: float = 512.0
const FLOOR_BASE: Vector2 = Vector2(256.0, 488.0)
const WATER_PIVOT: Vector2 = Vector2(256.0, 256.0)

static var _used: Dictionary = {}


## The opaque rectangle of `texture` in its own pixels; the whole picture when it
## cannot be read.
static func used_rect(texture: Texture2D) -> Rect2i:
	if texture == null:
		return Rect2i()
	var key: String = texture.resource_path
	if not key.is_empty() and _used.has(key):
		return _used[key] as Rect2i
	var image: Image = texture.get_image()
	var rect: Rect2i = Rect2i(Vector2i.ZERO, Vector2i(texture.get_width(), texture.get_height()))
	if image != null:
		var found: Rect2i = image.get_used_rect()
		if found.size.x > 0 and found.size.y > 0:
			rect = found
	if not key.is_empty():
		_used[key] = rect
	return rect


## A texture that shows only the opaque area of `texture`.
static func cropped(texture: Texture2D) -> Texture2D:
	if texture == null:
		return null
	var rect: Rect2i = used_rect(texture)
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(rect)
	return atlas
