class_name MenuOceanLife
extends Control
## The ambient life of Home (home-design.md 3, 7): a few bubbles rising and five
## creatures of the equipped set (shark, crab, puffer, octopus, whale) bobbing in their
## boxes. No bubble circle round the creatures: only `Base` and the eyes are drawn, and
## each creature's visible body (not its texture square) is fitted into its box, aspect
## kept, filling it. Purely decorative: it ignores the mouse and only runs while it is
## on screen. The bubbles are the one layer that redraws per frame.

## Chain sizes in the order of `HomeLayout.creatures`: shark, crab, puffer, octopus, whale.
const CREATURE_SIZES: Array[int] = [9, 3, 5, 7, 10]
## Bob period of each (s), in the same order (7).
const BOB_PERIODS: Array[float] = [3.4, 2.6, 2.9, 3.1, 3.8]

## Opaque rectangle of a texture (`opaque_rect`), in texture pixels, by instance id.
static var _body_cache: Dictionary = {}

var _time: float = 0.0
var _boxes: Array[Rect2] = []
var _views: Array[PieceVisual] = []
var _bodies: Array[Rect2] = []
var _bubbles: Array[Vector4] = []
var _textures: CreatureTextures = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_views()
	# x fraction, speed (px/s), radius, phase: fixed numbers, so every launch looks the same.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 122
	for index: int in range(UiTokens.MENU_BUBBLES):
		_bubbles.append(Vector4(rng.randf(), rng.randf_range(40.0, 110.0), rng.randf_range(8.0, 26.0), rng.randf() * TAU))
	visibility_changed.connect(_update_processing)
	_update_processing()
	_place()


## The five creatures in the equipped creature set (m6 7.2): read when Home opens
## (`refresh_skin`), never while it shows.
func _build_views() -> void:
	var balance: Balance = Balance.load_default()
	var textures: CreatureTextures = _textures if _textures != null else SkinTextures.equipped()
	for view: PieceVisual in _views:
		remove_child(view)
		view.queue_free()
	_views.clear()
	_bodies.clear()
	for size: int in CREATURE_SIZES:
		var view: PieceVisual = PieceVisual.new()
		view.setup(size, balance, textures, CreatureTextures.BUBBLE_RADIUS)
		for layer: String in ["Squash/BubbleBack", "Squash/BubbleFront"]:
			(view.get_node(layer) as CanvasItem).visible = false
		add_child(view)
		_views.append(view)
		_bodies.append(_body_rect(view))
	_update_processing()


## Draws the creatures again in the set that is equipped now, or in `textures`.
func refresh_skin(textures: CreatureTextures = null) -> void:
	_textures = textures
	_build_views()
	_place()


## The body boxes (in this Control's coordinates), in the order of CREATURE_SIZES.
func set_boxes(boxes: Array[Rect2]) -> void:
	_boxes = boxes
	_place()


func views() -> Array[PieceVisual]:
	return _views


## Puts the bob and the bubbles at `seconds` (the checks sample a bob period; the
## render tool takes still frames).
func set_time(seconds: float) -> void:
	_time = seconds
	_place()
	queue_redraw()


## The box creature `index` is fitted into (without its bob).
func box(index: int) -> Rect2:
	return _boxes[index] if index < _boxes.size() else Rect2()


## The visible body of creature `index` on screen now (bob included, tilt ignored).
func body_rect(index: int) -> Rect2:
	var view: PieceVisual = _views[index]
	var scale_now: float = CreatureTextures.scale_for_radius(view.radius_px)
	var body: Rect2 = _bodies[index]
	return Rect2(view.position + body.position * scale_now, body.size * scale_now)


func _update_processing() -> void:
	var on: bool = is_visible_in_tree()
	set_process(on)
	for view: PieceVisual in _views:
		view.set_process(on)


func _process(delta: float) -> void:
	_time += delta
	_place()
	queue_redraw()


## Bob and tilt of creature `index` at time `time` (7): +/- MENU_BOB_PX, +/- HOME_TILT.
static func bob_at(index: int, time: float) -> float:
	return sin(time * TAU / BOB_PERIODS[index] + float(index)) * UiTokens.MENU_BOB_PX


static func tilt_at(index: int, time: float) -> float:
	return sin(time * UiTokens.HOME_TILT_RATE + float(index) * 2.0) * UiTokens.HOME_TILT


func _place() -> void:
	if _views.is_empty() or _boxes.size() < _views.size():
		return
	for index: int in range(_views.size()):
		var target: Rect2 = _boxes[index]
		var body: Rect2 = _bodies[index]
		if body.size.x < 1.0 or body.size.y < 1.0:
			continue
		var fit: float = minf(target.size.x / body.size.x, target.size.y / body.size.y)
		var view: PieceVisual = _views[index]
		if not is_equal_approx(view.radius_px, fit * CreatureTextures.BUBBLE_RADIUS):
			view.set_radius(fit * CreatureTextures.BUBBLE_RADIUS)
		# The body's centre (not the texture's) lands on the box's centre.
		view.position = target.get_center() - body.get_center() * fit + Vector2(0.0, bob_at(index, _time))
		view.rotation = tilt_at(index, _time)


## The visible body of a creature's base layer, relative to the texture's centre (the
## sprites are centred), in texture pixels. Read once per texture.
static func _body_rect(view: PieceVisual) -> Rect2:
	var base: Sprite2D = view.get_node("Squash/Base") as Sprite2D
	var texture: Texture2D = base.texture
	if texture == null:
		var side: float = CreatureTextures.BUBBLE_RADIUS * 2.0
		return Rect2(Vector2.ONE * -side * 0.5, Vector2.ONE * side)
	var used: Rect2 = opaque_rect(texture)
	return Rect2(used.position - texture.get_size() * 0.5, used.size)


## The bounding box of every pixel of `texture` that is not fully transparent, in the
## texture's pixels from its top left corner (the whole texture when it cannot be read).
## Read once per texture. Home fits creatures and the Ranking art by it.
static func opaque_rect(texture: Texture2D) -> Rect2:
	var key: int = texture.get_instance_id()
	if not _body_cache.has(key):
		var image: Image = texture.get_image()
		# A renderer that cannot read textures back (the headless one) gives no image;
		# the imported file's source PNG then stands in for it.
		if (image == null or image.is_empty()) and texture.resource_path.get_extension() == "png" \
				and FileAccess.file_exists(texture.resource_path):
			image = Image.new()
			if image.load_png_from_buffer(FileAccess.get_file_as_bytes(texture.resource_path)) != OK:
				image = null
		var used: Rect2 = Rect2(Vector2.ZERO, texture.get_size())
		if image != null and not image.is_empty():
			if image.is_compressed():
				image.decompress()
			# Native and fast: the bounding box of every pixel that is not fully transparent.
			var opaque: Rect2i = image.get_used_rect()
			if opaque.size.x > 0 and opaque.size.y > 0:
				var factor: Vector2 = texture.get_size() / Vector2(image.get_size())
				used = Rect2(Vector2(opaque.position) * factor, Vector2(opaque.size) * factor)
		_body_cache[key] = used
	return _body_cache[key]


func _draw() -> void:
	var span: float = size.y + 80.0
	for bubble: Vector4 in _bubbles:
		var travel: float = fposmod(_time * bubble.y + bubble.w * 100.0, span)
		var centre: Vector2 = Vector2(size.x * bubble.x + sin(_time * 0.9 + bubble.w) * 16.0, size.y + 40.0 - travel)
		var fade: float = clampf(travel / 160.0, 0.0, 1.0) * clampf((span - travel) / 200.0, 0.0, 1.0)
		draw_circle(centre, bubble.z, Color(1.0, 1.0, 1.0, 0.16 * fade), true, -1.0, true)
		draw_arc(centre, bubble.z, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.7 * fade), 3.0, true)
		draw_circle(centre + Vector2(-bubble.z * 0.35, -bubble.z * 0.35), maxf(bubble.z * 0.16, 2.0), Color(1.0, 1.0, 1.0, 0.9 * fade), true, -1.0, true)
