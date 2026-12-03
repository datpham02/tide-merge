class_name OceanBackground
extends Control
## The screen behind the game (SOU-111): a bright sky with soft clouds on top, a
## wavy horizon where the pool's water surface is, deep ocean blue on the sides
## with faint light rays, and a sandy floor with coral, seaweed and starfish at
## the bottom. Purely decorative and drawn behind everything: it ignores the
## mouse, and nothing here is a collider. It reads the pool's geometry from a
## `PoolLayout` (the same numbers the game uses), so the horizon and the floor
## line up with the pool at any screen size.

const WAVE_AMPLITUDE: float = 7.0
const WAVE_LENGTH: float = 150.0
const SAND_RISE: float = 26.0
const SEPARATION_BAND: float = 90.0

var _balance: Balance
var _layout: PoolLayout
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_balance = Balance.load_default()
	get_viewport().size_changed.connect(_rebuild)
	_rebuild()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _rebuild() -> void:
	_layout = PoolLayout.new(_balance, get_viewport_rect().size)
	queue_redraw()


func _draw() -> void:
	if _layout == null:
		return
	var width: float = size.x
	var height: float = size.y
	var horizon: float = _layout.wall_top_y
	var floor_y: float = _layout.floor_y
	# Sky, then the ocean body in two blended steps.
	_band(0.0, horizon + 2.0, UiTokens.SKY, UiTokens.SKY_LIGHT)
	var middle: float = horizon + (height - horizon) * 0.45
	_band(horizon, middle, UiTokens.OCEAN_BLUE, UiTokens.DEEP_OCEAN)
	_band(middle - 1.0, height, UiTokens.DEEP_OCEAN, UiTokens.DEEP_OCEAN_DARK)
	_draw_clouds(horizon)
	# A soft darker band where the sky meets the water, so the HUD never looks
	# as if it floats on the surface.
	var band_top: float = maxf(horizon - SEPARATION_BAND, 0.0)
	draw_polygon(
		PackedVector2Array([Vector2(0.0, band_top), Vector2(size.x, band_top), Vector2(size.x, horizon + 2.0), Vector2(0.0, horizon + 2.0)]),
		PackedColorArray([Color(UiTokens.DEEP_OCEAN, 0.0), Color(UiTokens.DEEP_OCEAN, 0.0), Color(UiTokens.DEEP_OCEAN, 0.34), Color(UiTokens.DEEP_OCEAN, 0.34)]))
	_draw_rays(horizon, floor_y)
	_draw_fish(horizon, floor_y)
	_draw_horizon(horizon)
	_draw_floor(floor_y, height)


func _band(top: float, bottom: float, from: Color, to: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, top), Vector2(size.x, top), Vector2(size.x, bottom), Vector2(0.0, bottom),
	])
	draw_polygon(points, PackedColorArray([from, from, to, to]))


func _draw_clouds(horizon: float) -> void:
	var drift: float = sin(_time * 0.15) * 14.0
	# The clouds frame the corners, low in the sky; none sits behind the score.
	var clouds: Array[Vector3] = [Vector3(0.1, 0.66, 0.27), Vector3(0.92, 0.8, 0.22)]
	for cloud: Vector3 in clouds:
		var centre: Vector2 = Vector2(size.x * cloud.x + drift * (cloud.z * 3.0), horizon * cloud.y)
		UiDecor.cloud(self, centre, size.x * cloud.z, Color(1.0, 1.0, 1.0, 0.85))


func _draw_rays(horizon: float, floor_y: float) -> void:
	var drop: float = floor_y - horizon
	for fraction: float in [0.08, 0.34, 0.62, 0.9]:
		var x: float = size.x * fraction
		var points: PackedVector2Array = PackedVector2Array([
			Vector2(x, horizon), Vector2(x + 110.0, horizon),
			Vector2(x + 110.0 + drop * 0.22, floor_y), Vector2(x + drop * 0.22 - 30.0, floor_y),
		])
		draw_colored_polygon(points, Color(1.0, 1.0, 1.0, 0.05))


func _draw_fish(horizon: float, floor_y: float) -> void:
	var span: float = floor_y - horizon
	UiDecor.fish(self, Vector2(size.x * 0.12, horizon + span * 0.34), 70.0, Color(0.04, 0.2, 0.45, 0.22))
	UiDecor.fish(self, Vector2(size.x * 0.9, horizon + span * 0.6), 56.0, Color(0.04, 0.2, 0.45, 0.2))


## A light band under the wavy surface, and foam lines on the waves.
func _draw_horizon(horizon: float) -> void:
	var phase: float = _time * 0.8
	var crest: PackedVector2Array = UiDecor.wave_points(0.0, size.x, horizon, WAVE_AMPLITUDE, WAVE_LENGTH, phase)
	var body: PackedVector2Array = crest.duplicate()
	body.append(Vector2(size.x, horizon + 40.0))
	body.append(Vector2(0.0, horizon + 40.0))
	var colours: PackedColorArray = PackedColorArray()
	for point: Vector2 in body:
		var below: float = clampf((point.y - horizon) / 40.0, 0.0, 1.0)
		colours.append(Color(UiTokens.OCEAN_CYAN, lerpf(0.75, 0.0, below)))
	draw_polygon(body, colours)
	draw_polyline(crest, Color(1.0, 1.0, 1.0, 0.9), 7.0, true)
	var second: PackedVector2Array = UiDecor.wave_points(0.0, size.x, horizon + 22.0, WAVE_AMPLITUDE * 0.7, WAVE_LENGTH * 0.8, phase + 1.7)
	draw_polyline(second, Color(1.0, 1.0, 1.0, 0.35), 4.0, true)


## The sandy floor under and beside the pool, with a few decorations.
func _draw_floor(floor_y: float, height: float) -> void:
	var top: float = floor_y - SAND_RISE
	var crest: PackedVector2Array = UiDecor.wave_points(0.0, size.x, top, 6.0, 220.0, 0.6)
	var body: PackedVector2Array = crest.duplicate()
	body.append(Vector2(size.x, height))
	body.append(Vector2(0.0, height))
	var colours: PackedColorArray = PackedColorArray()
	for point: Vector2 in body:
		var t: float = clampf((point.y - top) / maxf(height - top, 1.0), 0.0, 1.0)
		colours.append(UiTokens.SAND.lerp(UiTokens.SAND_DARK, t))
	draw_polygon(body, colours)
	draw_polyline(crest, Color(1.0, 1.0, 1.0, 0.5), 4.0, true)
	# Side decor stands on the sand beside the pool (only where there is room).
	var side_room: float = _layout.left_x
	if side_room > 60.0:
		var left_x: float = side_room * 0.5
		var right_x: float = size.x - side_room * 0.5
		UiDecor.seaweed(self, Vector2(left_x - 14.0, top + 10.0), 110.0, UiTokens.SEAWEED, _time)
		UiDecor.coral(self, Vector2(left_x + 12.0, top + 14.0), 64.0, UiTokens.CORAL_PINK)
		UiDecor.coral(self, Vector2(right_x - 12.0, top + 14.0), 74.0, UiTokens.CORAL_PURPLE)
		UiDecor.seaweed(self, Vector2(right_x + 14.0, top + 10.0), 120.0, UiTokens.SEAWEED, _time + 1.3)
	# A starfish or two on the strip under the pool.
	var strip_y: float = minf(floor_y + 44.0, height - 14.0)
	UiDecor.starfish(self, Vector2(size.x * 0.2, strip_y), 14.0, UiTokens.STARFISH)
	UiDecor.starfish(self, Vector2(size.x * 0.78, strip_y), 11.0, UiTokens.CORAL_PINK)
