class_name UiDecor
extends RefCounted
## Simple flat decor shapes drawn in code with the single dark outline, shared
## by the ocean background, the pool and the banners. Cute and light: circles,
## polygons and thick lines only. Every function draws into the `CanvasItem`
## it is given and returns nothing. Never a collider.


static func ellipse_points(centre: Vector2, radius_x: float, radius_y: float, steps: int = 20) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in range(steps):
		var angle: float = TAU * float(step) / float(steps)
		points.append(centre + Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
	return points


## A five-point star with an optional outline (`outline_width` 0 = none).
static func star(item: CanvasItem, centre: Vector2, radius: float, fill: Color, outline: Color, outline_width: float) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in range(10):
		var r: float = radius if step % 2 == 0 else radius * 0.46
		var angle: float = -PI * 0.5 + TAU * float(step) / 10.0
		points.append(centre + Vector2(cos(angle), sin(angle)) * r)
	if outline_width > 0.0:
		var closed: PackedVector2Array = points.duplicate()
		closed.append(points[0])
		item.draw_polyline(closed, outline, outline_width * 2.0, true)
		for point: Vector2 in points:
			item.draw_circle(point, outline_width, outline, true, -1.0, true)
	item.draw_colored_polygon(points, fill)


## A soft white cloud `width` wide, centred on `centre`.
static func cloud(item: CanvasItem, centre: Vector2, width: float, colour: Color) -> void:
	var u: float = width / 100.0
	var shade: Color = Color(0.72, 0.86, 0.96, colour.a)
	item.draw_circle(centre + Vector2(0.0, 6.0 * u), 24.0 * u, shade, true, -1.0, true)
	item.draw_circle(centre + Vector2(-26.0 * u, 6.0 * u), 18.0 * u, shade, true, -1.0, true)
	item.draw_circle(centre + Vector2(28.0 * u, 8.0 * u), 17.0 * u, shade, true, -1.0, true)
	item.draw_circle(centre + Vector2(0.0, 0.0), 24.0 * u, colour, true, -1.0, true)
	item.draw_circle(centre + Vector2(-26.0 * u, 2.0 * u), 18.0 * u, colour, true, -1.0, true)
	item.draw_circle(centre + Vector2(28.0 * u, 4.0 * u), 17.0 * u, colour, true, -1.0, true)
	item.draw_circle(centre + Vector2(-8.0 * u, -14.0 * u), 20.0 * u, colour, true, -1.0, true)
	item.draw_circle(centre + Vector2(14.0 * u, -8.0 * u), 16.0 * u, colour, true, -1.0, true)


## Points of a sine wave from `x0` to `x1`.
static func wave_points(x0: float, x1: float, y: float, amplitude: float, wavelength: float, phase: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var step: float = maxf(wavelength / 8.0, 4.0)
	var x: float = x0
	while x < x1:
		points.append(Vector2(x, y + sin((x / wavelength) * TAU + phase) * amplitude))
		x += step
	points.append(Vector2(x1, y + sin((x1 / wavelength) * TAU + phase) * amplitude))
	return points


## A swaying seaweed blade standing on `base`.
static func seaweed(item: CanvasItem, base: Vector2, height: float, colour: Color, sway: float = 0.0) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in range(7):
		var t: float = float(step) / 6.0
		points.append(base + Vector2(sin(t * 5.0 + sway) * height * 0.09 * t, -height * t))
	item.draw_polyline(points, UiTokens.NAVY, height * 0.12 + 6.0, true)
	item.draw_polyline(points, colour, height * 0.12, true)


## A branching coral with round tips.
static func coral(item: CanvasItem, base: Vector2, height: float, colour: Color) -> void:
	var width: float = height * 0.16
	var tips: Array[Vector2] = [
		base + Vector2(0.0, -height),
		base + Vector2(-height * 0.34, -height * 0.72),
		base + Vector2(height * 0.34, -height * 0.78),
	]
	var joint: Vector2 = base + Vector2(0.0, -height * 0.36)
	item.draw_line(base, joint, UiTokens.NAVY, width + 8.0, true)
	for tip: Vector2 in tips:
		item.draw_line(joint, tip, UiTokens.NAVY, width + 8.0, true)
		item.draw_circle(tip, width * 0.5 + 4.0, UiTokens.NAVY, true, -1.0, true)
	item.draw_circle(base, width * 0.5 + 4.0, UiTokens.NAVY, true, -1.0, true)
	item.draw_line(base, joint, colour, width, true)
	for tip: Vector2 in tips:
		item.draw_line(joint, tip, colour, width, true)
		item.draw_circle(tip, width * 0.5, colour, true, -1.0, true)
	item.draw_circle(base, width * 0.5, colour, true, -1.0, true)


## A starfish lying on the floor.
static func starfish(item: CanvasItem, centre: Vector2, radius: float, colour: Color) -> void:
	star(item, centre, radius, colour, UiTokens.NAVY, 4.0)
	item.draw_circle(centre, radius * 0.16, UiTokens.GOLD_LIGHT, true, -1.0, true)


## A faint fish silhouette facing right.
static func fish(item: CanvasItem, centre: Vector2, length: float, colour: Color) -> void:
	var body: PackedVector2Array = ellipse_points(centre, length * 0.5, length * 0.24, 16)
	item.draw_colored_polygon(body, colour)
	var tail: PackedVector2Array = PackedVector2Array([
		centre + Vector2(-length * 0.42, 0.0),
		centre + Vector2(-length * 0.72, -length * 0.22),
		centre + Vector2(-length * 0.72, length * 0.22),
	])
	item.draw_colored_polygon(tail, colour)


## One leaf: a pointed oval from `base` towards `angle` (radians).
static func leaf(item: CanvasItem, base: Vector2, angle: float, length: float, colour: Color) -> void:
	var direction: Vector2 = Vector2(cos(angle), sin(angle))
	var side: Vector2 = Vector2(-direction.y, direction.x)
	var points: PackedVector2Array = PackedVector2Array([
		base,
		base + direction * length * 0.45 + side * length * 0.28,
		base + direction * length,
		base + direction * length * 0.45 - side * length * 0.28,
	])
	var closed: PackedVector2Array = points.duplicate()
	closed.append(points[0])
	item.draw_polyline(closed, UiTokens.NAVY, 8.0, true)
	item.draw_colored_polygon(points, colour)
