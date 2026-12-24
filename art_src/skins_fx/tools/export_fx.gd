extends SceneTree
## The eight merge effect textures of the Skins (SOU-264, phase4-effects.md part 3, Phase 4 B5). Replaces the SVG
## exporter of SOU-205 / SOU-221: the Board approved painted art on 2026-12-24 ("Duyet, dua vao game") from the film
## made with art_src/review/SOU-264/ref/b5key.gd.txt (the cut-out) and fx.gd.txt (the tone curve). This tool repeats
## exactly what the film did, so the shipped PNGs are the film's textures. Deterministic: no random numbers, no clock.
##
## Reads only:
##   - res://art_src/skins_fx/ai/<texture>.webp  the sources: grey art on flat magenta, lossless WebP (README 9);
##   - res://art_src/skins_fx/ai/<texture>.png   only with --convert (the Board Operator's PNGs, not committed);
##   - res://art_src/review/SOU-264/ref/thu_128/ the film's 8 textures, when present (compared, never written);
##   - the 8 .import sidecars in res://assets/skins/fx/<effect>/ (only the mipmaps line is changed).
## Writes only:
##   - res://art_src/skins_fx/ai/<texture>.webp  with --convert (lossless, checked pixel for pixel against the PNG);
##   - res://assets/skins/fx/<effect>/<texture>.png and the mipmaps line of its .import sidecar;
##   - res://art_src/review/SOU-264/export.txt   the measured numbers.
##
## The steps, per texture (b5key.gd.txt, then fx.gd.txt):
##   1. unmix the magenta: the background is the first pixel (r, g, b); a pixel's alpha is
##      1 - (min(r, b) - g) / (min(bg r, bg b) - bg g), clamped, under ALPHA_LOW cut to 0 and over ALPHA_HIGH set to 1;
##      its grey is (g - (1 - a) x bg g) / a (the green channel carries the art, the magenta carries none);
##   2. the shape's box: every pixel with alpha byte over BOX_ALPHA, SCAN_INSET px in from the edges (the source's
##      frame is ignored), grown by 2 px on each side; centred in a square of its longer side;
##   3. Lanczos to INNER_PX and placed MARGIN_PX in from each side of the TEX_PX canvas (2 px of margin);
##   4. the alpha times ALPHA_CAP (no pixel above 0.9);
##   5. the tone curve (a deeper outline, cleaner light areas): grey v under 0.62 becomes v x 0.45; from 0.62 to 0.82 it
##      rises from 0.28 to 1.0; from 0.82 up it stays; neutral grey only (r = g = b).
##
## Run from the repository root, then import (the permission layer sends `--script` through the test runner: a probe
## test calls `load(this).new().run(args)`):
##   godot --headless --path . --script res://art_src/skins_fx/tools/export_fx.gd -- [--convert]
##   godot --headless --path . --import
## Exit code 1 on a read or write error or a failed check (128 px, alpha at most 0.9, the shape at least 85 % of the
## longer side, neutral grey).

const SRC: String = "res://art_src/skins_fx/ai/"
const OUT: String = "res://assets/skins/fx/"
const REF: String = "res://art_src/review/SOU-264/ref/thu_128/"
const REPORT: String = "res://art_src/review/SOU-264/export.txt"
## Effect id -> its two textures (data/skins.json `art` folders; the names and folders of SOU-221).
const TEXTURES: Dictionary = {
	"fx_sparkle_burst": ["sparkle_star", "sparkle_twinkle"],
	"fx_confetti_pop": ["confetti_square", "confetti_squiggle"],
	"fx_pearl_shimmer": ["pearl_bead", "pearl_pair"],
	"fx_tide_ribbons": ["ribbon_curl", "ribbon_wave"],
}
const TEX_PX: int = 128
const INNER_PX: int = 124
const MARGIN_PX: int = 2
const ALPHA_CAP: float = 0.9
const ALPHA_LOW: float = 0.06
const ALPHA_HIGH: float = 0.93
const SCAN_INSET: int = 8
const BOX_ALPHA: int = 100
const BOX_GROW: int = 2
## Tone curve (fx.gd.txt).
const CURVE_DARK: float = 0.62
const CURVE_LIGHT: float = 0.82
const CURVE_DARK_GAIN: float = 0.45
const CURVE_MID_FROM: float = 0.28
## The checks (phase4-effects.md 1.1 and B4).
const FILL_MIN: float = 0.85
const FILL_ALPHA: float = 0.05
const ALPHA_EPS: float = 1.0 / 255.0

var _report: PackedStringArray = []
var _failed: bool = false


func _initialize() -> void:
	quit(run(OS.get_cmdline_user_args()))


func run(args: PackedStringArray = PackedStringArray()) -> int:
	_report.clear()
	_failed = false
	_report.append("SOU-264 merge effect textures: %d px canvas, shape in %d px (%d px margin), alpha x %.2f, tone curve %.2f / %.2f." % [
		TEX_PX, INNER_PX, MARGIN_PX, ALPHA_CAP, CURVE_DARK, CURVE_LIGHT])
	if args.has("--convert"):
		_convert_sources()
	for id: String in TEXTURES:
		for name: String in TEXTURES[id]:
			_export(id, name)
	var file: FileAccess = FileAccess.open(REPORT, FileAccess.WRITE)
	if file == null:
		_error("cannot write %s" % REPORT)
	else:
		file.store_string("\n".join(_report) + "\n")
		file.close()
	return 1 if _failed else 0


## The report lines of the last run.
func report() -> PackedStringArray:
	return _report


## --convert: each source PNG becomes a lossless WebP beside it, checked pixel for pixel.
func _convert_sources() -> void:
	for id: String in TEXTURES:
		for name: String in TEXTURES[id]:
			var png: Image = Image.load_from_file(ProjectSettings.globalize_path(SRC + name + ".png"))
			if png == null:
				_error("cannot read %s.png" % name)
				continue
			png.convert(Image.FORMAT_RGB8)
			var path: String = ProjectSettings.globalize_path(SRC + name + ".webp")
			if png.save_webp(path, false) != OK:
				_error("cannot write %s.webp" % name)
				continue
			var back: Image = Image.load_from_file(path)
			back.convert(Image.FORMAT_RGB8)
			var same: bool = back.get_data() == png.get_data()
			_report.append("convert %s: %d x %d, lossless WebP %s" % [name, png.get_width(), png.get_height(), "identical" if same else "DIFFERS"])
			if not same:
				_error("%s.webp differs from the PNG" % name)


func _export(id: String, name: String) -> void:
	var source: Image = Image.load_from_file(ProjectSettings.globalize_path(SRC + name + ".webp"))
	if source == null:
		_error("cannot read %s%s.webp" % [SRC, name])
		return
	var texture: Image = texture_from_source(source)
	if texture == null:
		_error("%s: no shape found" % name)
		return
	var path: String = OUT + id + "/" + name + ".png"
	if texture.save_png(ProjectSettings.globalize_path(path)) != OK:
		_error("cannot write %s" % path)
		return
	_set_mipmaps(path + ".import")
	var numbers: Dictionary = measure(texture)
	var line: String = "%s/%s: %d x %d, alpha max %.3f, shape %d x %d px (%.0f %% of the longer side), grey %s, alpha sum %.0f" % [
		id, name, texture.get_width(), texture.get_height(), numbers["alpha_max"], numbers["shape"].x, numbers["shape"].y,
		100.0 * numbers["fill"], "neutral" if numbers["grey"] else "NOT NEUTRAL", numbers["alpha_sum"]]
	var ref: Image = Image.load_from_file(ProjectSettings.globalize_path(REF + name + ".png")) if FileAccess.file_exists(REF + name + ".png") else null
	if ref != null:
		var diff: Dictionary = compare(texture, ref)
		line += "; against the film's texture: max channel difference %d, pixels that differ %d" % [diff["max"], diff["count"]]
	_report.append(line)
	for problem: String in problems(texture):
		_error("%s/%s: %s" % [id, name, problem])


## Steps 1 to 5 on one source image (grey art on flat magenta); null when no shape is found.
static func texture_from_source(source: Image) -> Image:
	var im: Image = source.duplicate() as Image
	im.convert(Image.FORMAT_RGB8)
	var w: int = im.get_width()
	var h: int = im.get_height()
	var d: PackedByteArray = im.get_data()
	var br: float = d[0]
	var bg: float = d[1]
	var bb: float = d[2]
	var span: float = minf(br, bb) - bg
	if span <= 0.0:
		return null
	var o: PackedByteArray = PackedByteArray()
	o.resize(w * h * 4)
	for i: int in w * h:
		var r: float = d[i * 3]
		var g: float = d[i * 3 + 1]
		var b: float = d[i * 3 + 2]
		var a: float = clampf(1.0 - (minf(r, b) - g) / span, 0.0, 1.0)
		if a < ALPHA_LOW:
			a = 0.0
		elif a > ALPHA_HIGH:
			a = 1.0
		var v: float = clampf((g - (1.0 - a) * bg) / maxf(a, 0.01), 0.0, 255.0)
		o[i * 4] = int(v)
		o[i * 4 + 1] = int(v)
		o[i * 4 + 2] = int(v)
		o[i * 4 + 3] = int(a * 255.0)
	var unmixed: Image = Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, o)
	var x0: int = w
	var y0: int = h
	var x1: int = 0
	var y1: int = 0
	for y: int in range(SCAN_INSET, h - SCAN_INSET):
		for x: int in range(SCAN_INSET, w - SCAN_INSET):
			if o[(y * w + x) * 4 + 3] > BOX_ALPHA:
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
				y0 = mini(y0, y)
				y1 = maxi(y1, y)
	if x1 < x0 or y1 < y0:
		return null
	var box: Rect2i = Rect2i(x0 - BOX_GROW, y0 - BOX_GROW, x1 - x0 + 1 + 2 * BOX_GROW, y1 - y0 + 1 + 2 * BOX_GROW)
	var side: int = maxi(box.size.x, box.size.y)
	var square: Image = Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	square.blit_rect(unmixed.get_region(box), Rect2i(Vector2i.ZERO, box.size), (Vector2i(side, side) - box.size) / 2)
	square.resize(INNER_PX, INNER_PX, Image.INTERPOLATE_LANCZOS)
	var t: Image = Image.create_empty(TEX_PX, TEX_PX, false, Image.FORMAT_RGBA8)
	t.blit_rect(square, Rect2i(0, 0, INNER_PX, INNER_PX), Vector2i(MARGIN_PX, MARGIN_PX))
	for y: int in TEX_PX:
		for x: int in TEX_PX:
			var p: Color = t.get_pixel(x, y)
			p.a = minf(p.a, 1.0) * ALPHA_CAP
			t.set_pixel(x, y, p)
	for y: int in TEX_PX:
		for x: int in TEX_PX:
			var c: Color = t.get_pixel(x, y)
			var v: float = tone(c.r)
			t.set_pixel(x, y, Color(v, v, v, c.a))
	return t


## Step 5: the film's tone curve on a grey value (0..1).
static func tone(grey: float) -> float:
	if grey < CURVE_DARK:
		return grey * CURVE_DARK_GAIN
	if grey < CURVE_LIGHT:
		return lerpf(CURVE_MID_FROM, 1.0, clampf((grey - CURVE_DARK) / (CURVE_LIGHT - CURVE_DARK), 0.0, 1.0))
	return grey


## Size, alpha, shape box (alpha over FILL_ALPHA), its share of the longer side, neutral grey, alpha sum.
static func measure(img: Image) -> Dictionary:
	var image: Image = img.duplicate() as Image
	image.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = image.get_data()
	var w: int = image.get_width()
	var top: int = 0
	var grey: bool = true
	var x0: int = w
	var y0: int = image.get_height()
	var x1: int = -1
	var y1: int = -1
	var sum: float = 0.0
	for i: int in range(0, data.size(), 4):
		var a: int = data[i + 3]
		top = maxi(top, a)
		sum += float(a) / 255.0
		if a > 0 and (data[i] != data[i + 1] or data[i + 1] != data[i + 2]):
			grey = false
		if float(a) / 255.0 > FILL_ALPHA:
			var x: int = (i / 4) % w
			var y: int = (i / 4) / w
			x0 = mini(x0, x)
			x1 = maxi(x1, x)
			y0 = mini(y0, y)
			y1 = maxi(y1, y)
	var shape: Vector2i = Vector2i(maxi(x1 - x0 + 1, 0), maxi(y1 - y0 + 1, 0))
	return {
		"alpha_max": float(top) / 255.0, "shape": shape, "grey": grey, "alpha_sum": sum,
		"fill": float(maxi(shape.x, shape.y)) / float(maxi(w, image.get_height())),
	}


## The failed checks of a texture (empty when it passes).
static func problems(img: Image) -> PackedStringArray:
	var out: PackedStringArray = []
	var numbers: Dictionary = measure(img)
	if img.get_width() != TEX_PX or img.get_height() != TEX_PX:
		out.append("%d x %d, not %d x %d" % [img.get_width(), img.get_height(), TEX_PX, TEX_PX])
	if float(numbers["alpha_max"]) > ALPHA_CAP + ALPHA_EPS:
		out.append("alpha %.3f above %.2f" % [numbers["alpha_max"], ALPHA_CAP])
	if float(numbers["fill"]) < FILL_MIN:
		out.append("the shape is %.0f %% of the longer side (at least %.0f %%)" % [100.0 * numbers["fill"], 100.0 * FILL_MIN])
	if not bool(numbers["grey"]):
		out.append("not neutral grey")
	return out


## The largest channel difference (0..255) and the number of pixels that differ at all.
static func compare(a: Image, b: Image) -> Dictionary:
	var one: Image = a.duplicate() as Image
	var two: Image = b.duplicate() as Image
	one.convert(Image.FORMAT_RGBA8)
	two.convert(Image.FORMAT_RGBA8)
	if one.get_size() != two.get_size():
		return {"max": 255, "count": one.get_width() * one.get_height()}
	var p: PackedByteArray = one.get_data()
	var q: PackedByteArray = two.get_data()
	var top: int = 0
	var count: int = 0
	for i: int in range(0, p.size(), 4):
		var worst: int = 0
		for k: int in 4:
			worst = maxi(worst, absi(int(p[i + k]) - int(q[i + k])))
		top = maxi(top, worst)
		if worst > 0:
			count += 1
	return {"max": top, "count": count}


## Mipmaps on (the particles are drawn at 28 to 64 px from a 128 px texture); every other import line is kept.
func _set_mipmaps(import_path: String) -> void:
	if not FileAccess.file_exists(import_path):
		_error("%s is missing (run the import)" % import_path)
		return
	var text: String = FileAccess.get_file_as_string(import_path)
	if text.contains("mipmaps/generate=true"):
		return
	if not text.contains("mipmaps/generate=false"):
		_error("%s has no mipmaps line" % import_path)
		return
	var file: FileAccess = FileAccess.open(import_path, FileAccess.WRITE)
	if file == null:
		_error("cannot write %s" % import_path)
		return
	file.store_string(text.replace("mipmaps/generate=false", "mipmaps/generate=true"))
	file.close()


func _error(text: String) -> void:
	_failed = true
	_report.append("ERROR " + text)
	push_error("export_fx: " + text)
