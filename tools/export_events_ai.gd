extends SceneTree
## Event art export (SOU-262, phase4-effects.md 8.1 and 8.4). Turns the Board-approved painted sources of
## `art_src/levels_ai/` (lossless WebP, README there) into the files the game draws:
##
##   assets/levels/hungry_shark_glide.png        the swimming shark (faces right): faint alpha cleared, trimmed to
##                                               its visible box, scaled (Lanczos, premultiplied) to GLIDE_PX x
##                                               EXPORT_SCALE wide; its pivot is the texture centre
##   assets/levels/hungry_shark_bite_open.png    the bite pose, open mouth } one crop (the union of both visible
##   assets/levels/hungry_shark_bite_closed.png  the bite pose, closed     } boxes), one scale (POSE_PX x
##                                               EXPORT_SCALE across that union) and one pivot: each canvas is
##                                               padded so the mouth (MOUTH_SHARE of the source) is its centre,
##                                               so the face does not move when the closed picture replaces the
##                                               open one and the pose scales about the mouth
##   assets/levels/current_chevron.png           the current's chevron (points right) on a CHEVRON_PX box, its
##                                               drawing CHEVRON_DRAWN_PX high, with the deep-blue rim
##   assets/levels/current_streak.png            the current's streak (head right) on a STREAK_BOX box, its
##                                               drawing STREAK_DRAWN_PX long, with the deep-blue rim
##
## The rim (Board Operator, `art_src/review/SOU-262/ref/current_*_rim.png`): plain, the painted water vanishes on
## bright water. The art's colour becomes value x RIM_ART_GAIN + RIM_ART_LIFT (of 255); under it the drawing's
## alpha grown by RIM_GROW_PX and blurred RIM_BLUR_PX (both at drawn size), in RIM_COLOUR at the piece's alpha
## (RIM_ALPHA_CHEVRON, RIM_ALPHA_STREAK).
##
## Every box is the drawn size at the 1080 px base layout times EXPORT_SCALE, so the art stays sharp up to
## a 1080 x EXPORT_SCALE px wide screen (1620; the target is 1440).
##
## Artwork pipeline script: deterministic (no random numbers, no clock, no network). It reads only the five sources
## and writes only the five files above. Run from the repository root (a test can drive it too: `run()` returns the
## exit code):
##   godot --headless --audio-driver Dummy --path . --script res://tools/export_events_ai.gd
## then `godot --headless --path . --import`. Exit code 1 when a file cannot be read or written. `report` holds one
## line per file.

const PoolAi = preload("res://tools/export_pool_ai.gd")

const SRC: String = "res://art_src/levels_ai/"
const OUT: String = "res://assets/levels/"
## Drawn size x this = exported size.
const EXPORT_SCALE: float = 1.5
## Drawn sizes at the 1080 px base layout (today's boxes, style sheet 21).
const GLIDE_PX: float = 360.0
const POSE_PX: float = 360.0
const CHEVRON_PX: float = 128.0
## The chevron's drawing in its box (the old SVG's painted extent, y 9 to 119).
const CHEVRON_DRAWN_PX: float = 110.0
const STREAK_BOX: Vector2 = Vector2(96.0, 32.0)
## The streak's drawing along its box (its rim fits inside the 96 px).
const STREAK_DRAWN_PX: float = 84.0
## The mouth's centre as a share of the bite sources (both the same size): the middle of the open mouth, measured
## on shark_bite_open.webp (x 445 to 870, y 665 to 865 of 1254).
const MOUTH_SHARE: Vector2 = Vector2(0.524, 0.610)
## The rim, at drawn size (px) and in colour.
const RIM_ART_GAIN: float = 0.7
const RIM_ART_LIFT: float = 80.0
const RIM_GROW_PX: float = 4.5
const RIM_BLUR_PX: float = 1.2
const RIM_COLOUR: Color = Color8(8, 78, 150)
const RIM_ALPHA_CHEVRON: float = 0.9
const RIM_ALPHA_STREAK: float = 0.75

const GLIDE_FILE: String = "hungry_shark_glide.png"
const OPEN_FILE: String = "hungry_shark_bite_open.png"
const CLOSED_FILE: String = "hungry_shark_bite_closed.png"
const CHEVRON_FILE: String = "current_chevron.png"
const STREAK_FILE: String = "current_streak.png"

var report: PackedStringArray = []
var _failed: bool = false
## The exported images by file name (tests read them without the disk).
var images: Dictionary = {}
## Write the files (false: build `images` only).
var write: bool = true


func _initialize() -> void:
	quit(run())


func run() -> int:
	report.clear()
	images.clear()
	_failed = false
	_export_glide()
	_export_pose()
	_export_rimmed("current_chevron.webp", CHEVRON_FILE, Vector2(CHEVRON_PX, CHEVRON_PX), CHEVRON_DRAWN_PX, false,
		RIM_ALPHA_CHEVRON)
	_export_rimmed("current_streak.webp", STREAK_FILE, STREAK_BOX, STREAK_DRAWN_PX, true, RIM_ALPHA_STREAK)
	return 1 if _failed else 0


func _fail(line: String) -> void:
	_failed = true
	report.append("FAIL " + line)
	push_error("export_events_ai: " + line)


func _source(file: String) -> Image:
	var img: Image = PoolAi.load_source(SRC + file)
	if img == null:
		_fail("cannot read %s%s" % [SRC, file])
		return null
	PoolAi.clear_faint(img)
	return img


# --- The shark ---------------------------------------------------------------------------------------

func _export_glide() -> void:
	var img: Image = _source("shark_glide.webp")
	if img == null:
		return
	var box: Rect2i = PoolAi.alpha_box(img, PoolAi.ALPHA_EMPTY)
	var w: int = roundi(GLIDE_PX * EXPORT_SCALE)
	var h: int = maxi(roundi(float(box.size.y) * float(w) / float(box.size.x)), 1)
	var out: Image = PoolAi.scaled(img.get_region(box), Vector2i(w, h))
	_save(out, GLIDE_FILE)
	report.append("%s%s: %d x %d (source box %s)" % [OUT, GLIDE_FILE, w, h, box])


func _export_pose() -> void:
	var open: Image = _source("shark_bite_open.webp")
	var closed: Image = _source("shark_bite_closed.webp")
	if open == null or closed == null:
		return
	if open.get_size() != closed.get_size():
		_fail("the bite sources differ in size: %s, %s" % [open.get_size(), closed.get_size()])
		return
	var box: Rect2i = PoolAi.alpha_box(open, PoolAi.ALPHA_EMPTY).merge(PoolAi.alpha_box(closed, PoolAi.ALPHA_EMPTY))
	var k: float = POSE_PX * EXPORT_SCALE / float(box.size.x)
	var size: Vector2i = Vector2i(roundi(float(box.size.x) * k), roundi(float(box.size.y) * k))
	var mouth: Vector2 = (Vector2(open.get_size()) * MOUTH_SHARE - Vector2(box.position)) * k
	var half: Vector2 = Vector2(maxf(mouth.x, float(size.x) - mouth.x), maxf(mouth.y, float(size.y) - mouth.y))
	var canvas: Vector2i = Vector2i(ceili(half.x) * 2, ceili(half.y) * 2)
	var at: Vector2i = Vector2i(roundi(float(canvas.x) * 0.5 - mouth.x), roundi(float(canvas.y) * 0.5 - mouth.y))
	for pair: Array in [[open, OPEN_FILE], [closed, CLOSED_FILE]]:
		var drawn: Image = PoolAi.scaled((pair[0] as Image).get_region(box), size)
		var out: Image = Image.create_empty(canvas.x, canvas.y, false, Image.FORMAT_RGBA8)
		out.blit_rect(drawn, Rect2i(Vector2i.ZERO, size), at)
		_save(out, str(pair[1]))
		report.append("%s%s: %d x %d, drawing %d x %d at %s, mouth at the centre (source box %s)" % [OUT, pair[1],
			canvas.x, canvas.y, size.x, size.y, at, box])


# --- The current ------------------------------------------------------------------------------------

## A drawing trimmed, scaled to `drawn_px` along its long side (`by_width`: its width, else its height), centred
## on a `box` canvas (drawn sizes; both x EXPORT_SCALE), recoloured and rimmed.
func _export_rimmed(file: String, out_file: String, box: Vector2, drawn_px: float, by_width: bool, rim_alpha: float) -> void:
	var img: Image = _source(file)
	if img == null:
		return
	var trim: Rect2i = PoolAi.alpha_box(img, PoolAi.ALPHA_EMPTY)
	var k: float = drawn_px * EXPORT_SCALE / float(trim.size.x if by_width else trim.size.y)
	var size: Vector2i = Vector2i(maxi(roundi(float(trim.size.x) * k), 1), maxi(roundi(float(trim.size.y) * k), 1))
	var canvas: Vector2i = Vector2i(roundi(box.x * EXPORT_SCALE), roundi(box.y * EXPORT_SCALE))
	var drawn: Image = PoolAi.scaled(img.get_region(trim), size)
	var art: Image = Image.create_empty(canvas.x, canvas.y, false, Image.FORMAT_RGBA8)
	art.blit_rect(drawn, Rect2i(Vector2i.ZERO, size), (canvas - size) / 2)
	var out: Image = rimmed(art, RIM_GROW_PX * EXPORT_SCALE, RIM_BLUR_PX * EXPORT_SCALE, rim_alpha)
	_save(out, out_file)
	report.append("%s%s: %d x %d, drawing %d x %d, rim %.1f px grown, %.1f px blur, alpha %.2f (source box %s)" % [OUT,
		out_file, canvas.x, canvas.y, size.x, size.y, RIM_GROW_PX * EXPORT_SCALE, RIM_BLUR_PX * EXPORT_SCALE, rim_alpha,
		trim])


## `art` recoloured (value x RIM_ART_GAIN + RIM_ART_LIFT) over its own alpha grown by `grow` px (a chamfer distance
## from the opaque half) and blurred `blur` px (a separable Gaussian, sigma = blur), in RIM_COLOUR at `rim_alpha`.
static func rimmed(art: Image, grow: float, blur: float, rim_alpha: float) -> Image:
	var w: int = art.get_width()
	var h: int = art.get_height()
	var data: PackedByteArray = art.get_data()
	var n: int = w * h
	# Distance (px) from every pixel to the drawing's opaque half (alpha >= 128): two chamfer passes.
	var far: float = float(w + h)
	var dist: PackedFloat32Array = PackedFloat32Array()
	dist.resize(n)
	for p: int in n:
		dist[p] = 0.0 if data[p * 4 + 3] >= 128 else far
	var d1: float = 1.0
	var d2: float = sqrt(2.0)
	for y: int in h:
		for x: int in w:
			var p: int = y * w + x
			var v: float = dist[p]
			if x > 0:
				v = minf(v, dist[p - 1] + d1)
			if y > 0:
				v = minf(v, dist[p - w] + d1)
				if x > 0:
					v = minf(v, dist[p - w - 1] + d2)
				if x < w - 1:
					v = minf(v, dist[p - w + 1] + d2)
			dist[p] = v
	for y: int in range(h - 1, -1, -1):
		for x: int in range(w - 1, -1, -1):
			var p: int = y * w + x
			var v: float = dist[p]
			if x < w - 1:
				v = minf(v, dist[p + 1] + d1)
			if y < h - 1:
				v = minf(v, dist[p + w] + d1)
				if x < w - 1:
					v = minf(v, dist[p + w + 1] + d2)
				if x > 0:
					v = minf(v, dist[p + w - 1] + d2)
			dist[p] = v
	var rim: PackedFloat32Array = PackedFloat32Array()
	rim.resize(n)
	for p: int in n:
		rim[p] = maxf(clampf(grow + 0.5 - dist[p], 0.0, 1.0), float(data[p * 4 + 3]) / 255.0)
	rim = _blur(rim, w, h, blur)
	var out: PackedByteArray = PackedByteArray()
	out.resize(n * 4)
	var lift: float = RIM_ART_LIFT / 255.0
	for p: int in n:
		var a_art: float = float(data[p * 4 + 3]) / 255.0
		var a_rim: float = clampf(rim[p], 0.0, 1.0) * rim_alpha
		var a: float = a_art + a_rim * (1.0 - a_art)
		if a <= 0.0:
			continue
		for c: int in 3:
			var art_c: float = minf(float(data[p * 4 + c]) / 255.0 * RIM_ART_GAIN + lift, 1.0)
			var rim_c: float = RIM_COLOUR[c]
			out[p * 4 + c] = clampi(roundi((art_c * a_art + rim_c * a_rim * (1.0 - a_art)) / a * 255.0), 0, 255)
		out[p * 4 + 3] = clampi(roundi(a * 255.0), 0, 255)
	var result: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	result.set_data(w, h, false, Image.FORMAT_RGBA8, out)
	return result


## A separable Gaussian blur of `values` (w x h), sigma `sigma` px (3 sigma each side).
static func _blur(values: PackedFloat32Array, w: int, h: int, sigma: float) -> PackedFloat32Array:
	if sigma <= 0.0:
		return values
	var reach: int = ceili(sigma * 3.0)
	var kernel: PackedFloat32Array = PackedFloat32Array()
	var total: float = 0.0
	for i: int in range(-reach, reach + 1):
		var g: float = exp(-float(i * i) / (2.0 * sigma * sigma))
		kernel.append(g)
		total += g
	for i: int in kernel.size():
		kernel[i] /= total
	var across: PackedFloat32Array = PackedFloat32Array()
	across.resize(w * h)
	for y: int in h:
		for x: int in w:
			var s: float = 0.0
			for i: int in range(-reach, reach + 1):
				var xx: int = clampi(x + i, 0, w - 1)
				s += values[y * w + xx] * kernel[i + reach]
			across[y * w + x] = s
	var result: PackedFloat32Array = PackedFloat32Array()
	result.resize(w * h)
	for y: int in h:
		for x: int in w:
			var s: float = 0.0
			for i: int in range(-reach, reach + 1):
				var yy: int = clampi(y + i, 0, h - 1)
				s += across[yy * w + x] * kernel[i + reach]
			result[y * w + x] = s
	return result


func _save(img: Image, file: String) -> void:
	images[file] = img
	if not write:
		return
	var path: String = OUT + file
	var err: Error = img.save_png(ProjectSettings.globalize_path(path))
	if err != OK:
		_fail("cannot write %s (%s)" % [path, error_string(err)])
