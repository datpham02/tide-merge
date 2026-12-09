class_name MenuOceanLife
extends Control
## The light ambient life of the main menu (SOU-122): a few bubbles rising and
## three creatures in their bubbles bobbing in `set_area`. Purely decorative: it
## ignores the mouse and only runs while it is on screen. About 14 circles and
## three sprites, so it is cheap on a phone.

## Creature sizes shown (turtle, whale, octopus): left, centre, right.
const CREATURE_SIZES: Array[int] = [6, 10, 7]
## Centre of each creature in the area (x, y as fractions) and its relative radius.
const SLOTS: Array[Vector3] = [Vector3(0.17, 0.58, 0.72), Vector3(0.5, 0.45, 1.0), Vector3(0.83, 0.6, 0.72)]
const BOB_PERIODS: Array[float] = [2.4, 3.1, 2.7]
const RADIUS_MIN: float = 56.0
const RADIUS_MAX: float = 170.0

var _time: float = 0.0
var _area: Rect2 = Rect2()
var _views: Array[PieceVisual] = []
var _bubbles: Array[Vector4] = []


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


## The three creatures in the equipped creature set (m6 7.2): read when the menu
## opens (`refresh_skin`), never while it shows.
func _build_views() -> void:
	var balance: Balance = Balance.load_default()
	var textures: CreatureTextures = SkinTextures.equipped()
	for view: PieceVisual in _views:
		remove_child(view)
		view.queue_free()
	_views.clear()
	for index: int in range(CREATURE_SIZES.size()):
		var view: PieceVisual = PieceVisual.new()
		view.setup(CREATURE_SIZES[index], balance, textures, RADIUS_MIN)
		add_child(view)
		_views.append(view)


## Draws the creatures again in the set that is equipped now.
func refresh_skin() -> void:
	_build_views()
	_place()


## The rectangle (in this Control's coordinates) the creatures live in.
func set_area(area: Rect2) -> void:
	_area = area
	_place()


func _update_processing() -> void:
	set_process(is_visible_in_tree())


func _process(delta: float) -> void:
	_time += delta
	_place()
	queue_redraw()


func _place() -> void:
	if _views.is_empty() or _area.size.y < 1.0:
		return
	var base: float = clampf(_area.size.y * 0.3, RADIUS_MIN, RADIUS_MAX)
	for index: int in range(_views.size()):
		var slot: Vector3 = SLOTS[index]
		var bob: float = sin(_time * TAU / BOB_PERIODS[index] + float(index)) * UiTokens.MENU_BOB_PX
		_views[index].set_radius(base * slot.z)
		_views[index].position = _area.position + _area.size * Vector2(slot.x, slot.y) + Vector2(0.0, bob)
		_views[index].rotation = sin(_time * 1.3 + float(index) * 2.0) * 0.05


func _draw() -> void:
	var span: float = size.y + 80.0
	for bubble: Vector4 in _bubbles:
		var travel: float = fposmod(_time * bubble.y + bubble.w * 100.0, span)
		var centre: Vector2 = Vector2(size.x * bubble.x + sin(_time * 0.9 + bubble.w) * 16.0, size.y + 40.0 - travel)
		var fade: float = clampf(travel / 160.0, 0.0, 1.0) * clampf((span - travel) / 200.0, 0.0, 1.0)
		draw_circle(centre, bubble.z, Color(1.0, 1.0, 1.0, 0.16 * fade), true, -1.0, true)
		draw_arc(centre, bubble.z, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.7 * fade), 3.0, true)
		draw_circle(centre + Vector2(-bubble.z * 0.35, -bubble.z * 0.35), maxf(bubble.z * 0.16, 2.0), Color(1.0, 1.0, 1.0, 0.9 * fade), true, -1.0, true)
