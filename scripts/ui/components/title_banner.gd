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

var _label: Label
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(640.0, float(UiTokens.BANNER_HEIGHT))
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
		var pulse: float = 1.0 + 0.14 * sin(_time * 4.0 + star.z)
		var centre: Vector2 = Vector2(size.x * 0.5 + star.x * 118.0, 14.0 - (star.y - 40.0) * 0.1)
		UiDecor.star(self, centre, star.y * 0.62 * pulse, UiTokens.GOLD, UiTokens.NAVY, 5.0)
