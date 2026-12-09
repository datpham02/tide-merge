class_name TitleBanner
extends Control
## The title sign on top of a modal: a wooden plank with small leaves
## ("Paused", "Settings") or a purple ribbon with gold stars ("Game Over").
## The title is a child Label with the chunky white outlined style. Drawn in
## code with the single dark outline, so it needs no art file.

enum Kind { WOOD, RIBBON }

@export var kind: Kind = Kind.WOOD:
	set(value):
		kind = value
		queue_redraw()
@export var title: String = "":
	set(value):
		title = value
		if _label != null:
			_label.text = value

const BURST_SECONDS: float = 1.1
const BURST_COUNT: int = 12

var _label: Label
var _time: float = 0.0
var _burst_start: float = 0.0
var _burst_on: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(700.0, float(UiTokens.BANNER_HEIGHT))
	_label = Label.new()
	_label.theme_type_variation = &"TitleLabel"
	_label.text = title
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_label)
	visibility_changed.connect(_update_processing)
	_update_processing()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## Only the ribbon's stars twinkle, and only while the banner is on screen.
func _update_processing() -> void:
	set_process(kind == Kind.RIBBON and is_visible_in_tree())


func _draw() -> void:
	if kind == Kind.RIBBON:
		_draw_ribbon()
	else:
		_draw_plank()


func _draw_plank() -> void:
	var rect: Rect2 = Rect2(Vector2(18.0, 22.0), size - Vector2(36.0, 44.0))
	var plank: StyleBoxFlat = StyleBoxFlat.new()
	plank.bg_color = UiTokens.WOOD
	plank.border_color = UiTokens.NAVY
	plank.set_border_width_all(UiTokens.BORDER)
	plank.set_corner_radius_all(UiTokens.RADIUS_S)
	plank.shadow_color = UiTokens.SHADOW
	plank.shadow_size = 1
	plank.shadow_offset = Vector2(0.0, float(UiTokens.SHADOW_OFFSET_Y))
	draw_style_box(plank, rect)
	# Wood grain: a lighter top strip and two thin dark seams.
	var strip: StyleBoxFlat = StyleBoxFlat.new()
	strip.bg_color = UiTokens.WOOD_LIGHT
	strip.set_corner_radius_all(14)
	draw_style_box(strip, Rect2(rect.position + Vector2(14.0, 12.0), Vector2(rect.size.x - 28.0, 16.0)))
	# Wood grain: long thin wavy lines along the plank, and a few knots.
	for row: int in range(3):
		var grain: PackedVector2Array = PackedVector2Array()
		var gy: float = rect.position.y + 52.0 + float(row) * 26.0
		var x: float = rect.position.x + 44.0
		while x < rect.end.x - 44.0:
			grain.append(Vector2(x, gy + sin(x * 0.02 + float(row) * 1.7) * 3.5))
			x += 16.0
		draw_polyline(grain, Color(UiTokens.WOOD_DARK, 0.32), 4.0, true)
	for knot: Vector2 in [Vector2(0.2, 0.62), Vector2(0.82, 0.45)]:
		draw_circle(rect.position + rect.size * knot, 9.0, Color(UiTokens.WOOD_DARK, 0.4), true, -1.0, true)
		draw_arc(rect.position + rect.size * knot, 15.0, 0.0, TAU, 32, Color(UiTokens.WOOD_DARK, 0.3), 3.0, true)
	# Two plank joints, kept well away from the title text.
	for fraction: float in [0.1, 0.9]:
		var x: float = rect.position.x + rect.size.x * fraction
		draw_line(Vector2(x, rect.position.y + 34.0), Vector2(x, rect.end.y - 14.0), Color(UiTokens.WOOD_DARK, 0.7), 5.0, true)
	# Leaves peeking from both top corners.
	UiDecor.leaf(self, rect.position + Vector2(10.0, 12.0), deg_to_rad(-150.0), 70.0, UiTokens.SOFT_GREEN)
	UiDecor.leaf(self, rect.position + Vector2(34.0, 4.0), deg_to_rad(-105.0), 62.0, UiTokens.SOFT_GREEN_DARK)
	UiDecor.leaf(self, Vector2(rect.end.x - 10.0, rect.position.y + 12.0), deg_to_rad(-30.0), 70.0, UiTokens.SOFT_GREEN)
	UiDecor.leaf(self, Vector2(rect.end.x - 34.0, rect.position.y + 4.0), deg_to_rad(-75.0), 62.0, UiTokens.SOFT_GREEN_DARK)


func _draw_ribbon() -> void:
	var middle: Rect2 = Rect2(Vector2(80.0, 26.0), Vector2(size.x - 160.0, size.y - 52.0))
	# Tails first, so the middle sits over them.
	for side: int in [-1, 1]:
		var edge_x: float = middle.position.x + 18.0 if side < 0 else middle.end.x - 18.0
		var outer_x: float = 12.0 if side < 0 else size.x - 12.0
		var notch_x: float = outer_x + 30.0 * float(-side)
		var top: float = middle.position.y + 22.0
		var bottom: float = middle.end.y + 22.0
		var tail: PackedVector2Array = PackedVector2Array([
			Vector2(edge_x, top), Vector2(outer_x, top), Vector2(notch_x, (top + bottom) * 0.5),
			Vector2(outer_x, bottom), Vector2(edge_x, bottom),
		])
		var closed: PackedVector2Array = tail.duplicate()
		closed.append(tail[0])
		draw_polyline(closed, UiTokens.NAVY, float(UiTokens.BORDER) * 2.0, true)
		draw_colored_polygon(tail, UiTokens.PURPLE_DARK)
		# The fold: a small dark triangle where the tail tucks behind the ribbon.
		var corner_x: float = middle.position.x if side < 0 else middle.end.x
		var fold: PackedVector2Array = PackedVector2Array([
			Vector2(corner_x, middle.end.y), Vector2(corner_x + 30.0 * float(side), middle.end.y), Vector2(corner_x, bottom),
		])
		draw_colored_polygon(fold, Color(UiTokens.NAVY, 0.7))
		draw_line(Vector2(outer_x + 14.0 * float(-side), top + 12.0), Vector2(edge_x, top + 12.0), Color(1.0, 1.0, 1.0, 0.16), 6.0, true)
	var ribbon: StyleBoxFlat = StyleBoxFlat.new()
	ribbon.bg_color = UiTokens.PURPLE
	ribbon.border_color = UiTokens.NAVY
	ribbon.set_border_width_all(UiTokens.BORDER)
	ribbon.set_corner_radius_all(UiTokens.RADIUS_S)
	ribbon.shadow_color = UiTokens.SHADOW
	ribbon.shadow_size = 1
	ribbon.shadow_offset = Vector2(0.0, float(UiTokens.SHADOW_OFFSET_Y))
	draw_style_box(ribbon, middle)
	var shine: StyleBoxFlat = StyleBoxFlat.new()
	shine.bg_color = Color(1.0, 1.0, 1.0, 0.18)
	shine.set_corner_radius_all(14)
	draw_style_box(shine, Rect2(middle.position + Vector2(18.0, 12.0), Vector2(middle.size.x - 36.0, 16.0)))
	# Three gold stars above the ribbon, twinkling.
	var stars: Array[Vector3] = [Vector3(-1.0, 40.0, 0.0), Vector3(0.0, 56.0, 1.7), Vector3(1.0, 40.0, 3.4)]
	for star: Vector3 in stars:
		var pulse: float = 1.0 + 0.16 * sin(_time * 4.0 + star.z)
		var centre: Vector2 = Vector2(size.x * 0.5 + star.x * 130.0, 12.0 - (star.y - 40.0) * 0.5)
		UiDecor.star(self, centre, star.y * 0.9 * pulse, UiTokens.GOLD, UiTokens.NAVY, 6.0)
	_draw_burst()


## Starts the short celebration: small stars fly out from the banner.
func play_burst() -> void:
	_burst_start = _time
	_burst_on = true
	set_process(true)


func _draw_burst() -> void:
	if not _burst_on:
		return
	var age: float = (_time - _burst_start) / BURST_SECONDS
	if age >= 1.0:
		_burst_on = false
		return
	var eased: float = 1.0 - pow(1.0 - age, 3.0)
	for index: int in range(BURST_COUNT):
		var angle: float = TAU * float(index) / float(BURST_COUNT) + 0.3
		var reach: float = (110.0 + 70.0 * float(index % 3)) * eased
		var centre: Vector2 = size * Vector2(0.5, 0.35) + Vector2(cos(angle) * reach * 1.6, sin(angle) * reach)
		var colour: Color = UiTokens.GOLD if index % 2 == 0 else UiTokens.WHITE
		colour.a = 1.0 - age
		UiDecor.star(self, centre, 16.0 * (1.0 - age * 0.5), colour, Color(UiTokens.NAVY, colour.a), 3.0)
