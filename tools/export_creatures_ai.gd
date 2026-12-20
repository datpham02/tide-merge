extends SceneTree
## AI creature export (SOU-246). Turns the Board-approved AI sources `art_src/creatures_ai/<id>.webp` (1024 x 1024,
## alpha; README there) into the layers the game draws, for all 11 creatures, Classic and the two creature sets.
## Artwork production script (game-artist, kind 3): deterministic (no random numbers, no network, no clock in the
## output). It reads only the sources, `art_src/creatures_ai/eyes.json` and `sets.json`, today's bubble layers in
## `assets/creatures/`, the pool art of `assets/pool_bg/`, the Home and Phase 2 UI art of `assets/ui/art/` and
## `data/balance.json`; it writes only into `assets/creatures/`, `assets/skins/cs_*/` and `art_src/review/SOU-246/`.
## The bubble layers are never written (they are checked byte for byte against the blobs merged on main).
##
## Run from the repository root (the permission layer refuses `--script` for game-artist; the Board runs it, muted):
##   godot --headless --audio-driver Dummy --path . --script res://tools/export_creatures_ai.gd
## Exit code 1 when any check fails or a file cannot be read or written (everything is still written first).
##
## Per creature id:
##   assets/creatures/<id>_base.png         the creature, alpha < 0.06 cleared, centred on the alpha bounding box
##                                          and scaled (Lanczos, premultiplied) so the farthest opaque pixel lands at
##                                          r 186 of the pivot (256, 256); each eye ellipse of eyes.json, grown by
##                                          2 output px, is filled with the skin around it (an inverse-distance blend
##                                          of samples on a ring just outside the ellipse; dark rim pixels and
##                                          transparent pixels are skipped), so the eye layers sit on top
##   assets/creatures/<id>_eyes_open.png    the source pixels inside the eye ellipses (1 px feather), through the
##                                          same crop and scale, alpha clamped to the base's
##   assets/creatures/<id>_eyes_closed.png  one upward arc per eye, navy #2B2D42, round caps, 90 % of the eye's
##                                          width, as wide as the creature's measured outline at 512
##   assets/skins/<set>/<id>_base.png       the Classic base with the HSV change of sets.json on the body pixels
##                                          only (the dark outline, whites and the cheek ellipses are kept)
## Review sheets in art_src/review/SOU-246/: lineup.png, blink.png, eyefill.png, sets.png, pool_<variant>.png,
## screens_home.png, screens_book.png, screens_aquarium.png, preflight.txt (one line per check).
##
## Checks (each one line in preflight.txt): reach at most r 190 for every base and set base; every eyes_open and
## eyes_closed pixel inside its base's alpha; the bubble layers byte-identical to main's; no alpha between 0 and
## 0.06 in any output; every id has all five layers and both set bases; each eye fill found enough ring samples;
## each set base has exactly the Classic base's alpha.

const SRC_DIR: String = "res://art_src/creatures_ai/"
const EYES_PATH: String = SRC_DIR + "eyes.json"
const SETS_PATH: String = SRC_DIR + "sets.json"
const OUT_DIR: String = "res://assets/creatures/"
const SKIN_DIR: String = "res://assets/skins/"
const REVIEW_DIR: String = "res://art_src/review/SOU-246/"
const POOL: String = "res://assets/pool_bg/"
const HOME: String = "res://assets/ui/art/home/"
const PHASE2: String = "res://assets/ui/art/phase2/"
const BALANCE_PATH: String = "res://data/balance.json"

## The chain, in size order.
const SPECIES: Array[String] = [
	"plankton", "shrimp", "crab", "clownfish", "puffer", "turtle",
	"octopus", "dolphin", "shark", "whale", "blue_whale",
]
const SETS: Array[String] = ["cs_candy_shore", "cs_neon_reef"]
const BUBBLE_LAYERS: Array[String] = ["bubble_back", "bubble_front"]
const EYE_LAYERS: Array[String] = ["eyes_open", "eyes_closed"]
const SOURCE_SIZE: int = 1024
const CANVAS: int = 512
const PIVOT: float = 256.0
## Style sheet 2a: the collider (bubble) radius on the canvas; sprite side = 512 x bubble px / 400.
const COLLIDER_UNITS: float = 400.0
## Fit: the farthest opaque pixel lands here; nothing may lie beyond REACH_MAX.
const FIT_RADIUS: float = 186.0
const REACH_MAX: float = 190.0
## 8-bit alpha at or below this is "below 0.06" (0.06 x 255 = 15.3) and is cleared.
const ALPHA_EMPTY: int = 15
## Alpha above this counts as inside the silhouette for the "inside the base" checks (as the loader's edges blend).
const ALPHA_IN: int = 15
## The eye fill: the ellipse grows by this many output px; ring samples sit this many output px outside the grown
## ellipse; this many angles per ring; at least this many samples or the check fails.
const EYE_GROW_PX: float = 2.0
const RING_OFFSETS_PX: Array[float] = [2.0, 4.0, 6.0]
const RING_SAMPLES: int = 72
const RING_MIN_SAMPLES: int = 12
## A ring sample darker than this (max of R, G, B over 255) is the eye's rim or an outline, not skin.
const SKIN_VALUE_MIN: float = 0.35
## The closed-eye lash (the old art's shape): span, how far the ends sit below the eye centre and the control point
## above it, as shares of the eye's width; the stroke is the creature's measured outline weight, clamped.
const LASH_SPAN: float = 0.9
const LASH_END_DROP: float = 0.14
const LASH_CONTROL_RISE: float = 0.36
const LASH_WIDTH_MIN: float = 4.0
const LASH_WIDTH_MAX: float = 14.0
const NAVY: Color = Color("#2B2D42")
const NAVY_HEX: String = "#2B2D42"
## Outline weight measurement: dark pixels (value under OUTLINE_DARK_VALUE) within OUTLINE_BAND px of the
## silhouette edge, divided by the edge length.
const OUTLINE_DARK_VALUE: float = 0.30
const OUTLINE_BAND: float = 20.0
## Set recolour: a pixel's body weight is a soft step on value (not the dark outline) and on saturation (not white),
## times 1 inside no cheek ellipse (grown by CHEEK_GROW_PX, 2 px soft edge).
const BODY_VALUE_LO: float = 0.28
const BODY_VALUE_HI: float = 0.42
const BODY_SAT_LO: float = 0.08
const BODY_SAT_HI: float = 0.18
const CHEEK_GROW_PX: float = 2.0
## Dominant body colour ("auto" classic_base): hue histogram bins and the band around the peak.
const HUE_BINS: int = 36
const DOMINANT_VALUE_MIN: float = 0.40
const DOMINANT_SAT_MIN: float = 0.20
## Git blob SHA-1 of today's bubble layers (the same two files for all 11 creatures; `git ls-files -s` on main).
const BUBBLE_BLOBS: Dictionary = {
	"bubble_back": "4f0e262aff2244fbbdad39f022c56b3ff09cccda",
	"bubble_front": "ae35e9d038720d0a59d766015d2cdd14de0a59e6",
}

## Sheet look (style sheet 7 water; the cream of the UI).
const CREAM: Color = Color("#FBEFD5")
const WATER_TOP: Color = Color("#8BEAF5")
const WATER_MID: Color = Color("#2DB4E6")
const RULE: Color = Color("#2B2D42")
const PAD: int = 32
const GAP: int = 16

## The pool at the 1080 x 1920 base (art_src/pool_bg/themes/tools/render_themes.gd, SOU-239 render_review.gd).
const POOL_X: int = 40
const POOL_W: int = 1000
const POOL_H: int = 1500
const FLOOR_MARGIN: int = 60
const NEAR_BASE_Y: float = 1468.0
const CAUSTIC_TOP: int = 1180
const LIMIT_HEIGHT_PX: int = 1150
const SCREEN_BG: Color = Color("#BFE9FF")
const LIMIT_RED: Color = Color("#FF5C5C")
const MOCK_LEFT: float = 70.0
const MOCK_W: float = 940.0
const MOCK_FLOOR: float = 1820.0
## The style sheet 8 size ladder: every creature as one settled pile in the mock frame (walls x 70 and 1010, floor
## y 1820): [species, centre x, centre y, bubble radius px]. Hand-solved there; bubbles touch, nothing overlaps.
const LADDER_PILE: Array = [
	["blue_whale", 290.0, 1600.0, 220.0], ["whale", 693.5, 1635.0, 185.0], ["shark", 547.9, 1327.8, 155.0],
	["dolphin", 882.0, 1385.1, 128.0], ["octopus", 764.5, 1184.0, 105.0], ["turtle", 155.0, 1326.5, 85.0],
	["puffer", 325.3, 1314.2, 68.0], ["clownfish", 893.4, 1766.0, 54.0], ["crab", 246.0, 1237.9, 42.0],
	["shrimp", 629.7, 1159.6, 32.0], ["plankton", 883.6, 1233.1, 24.0],
]
## Nine-patch margins of the UI art used in the screen mocks (export_home.gd, export_phase2.gd).
const NINE: Dictionary = {
	"home_play": [150, 100, 150, 110],
	"home_panel_best": [90, 60, 90, 70],
	"home_panel_levels": [72, 56, 72, 74],
	"home_nav_tile": [48, 48, 48, 92],
	"home_coin_pill": [100, 36, 56, 36],
	"tank_frame2": [96, 96, 96, 104],
	"panel_cream": [60, 60, 60, 72],
	"button_back": [72, 56, 72, 74],
}
## My Aquarium residents (phase2-design.md 3.2, index = size - 1; export_phase2.gd).
const TANK_W: int = 952
const SAND_PX: float = 147.0
const RES_SCALE: Array[float] = [0.75, 0.75, 0.75, 0.75, 0.6, 0.6, 0.6, 0.52, 0.52, 0.46, 0.46]
const RES_LANE: Array[float] = [0.100, 0.207, 0.100, 0.207, 0.345, 0.345, 0.500, 0.500, 0.695, 0.695, 0.880]
const RES_START: Array[float] = [20.0, 45.0, 70.0, 90.0, 15.0, 62.0, 40.0, 85.0, 20.0, 62.0, 87.0]
const RES_DIR: Array[int] = [1, -1, 1, -1, 1, 1, -1, -1, 1, 1, -1]
const GROUP_OF_SIZE: Array[String] = ["small", "small", "small", "small", "medium", "medium", "medium", "big", "big",
	"giant", "giant"]
const BOOK_PIC_R: Dictionary = {"small": 80, "medium": 88, "big": 92, "giant": 94}

var _errors: int = 0
var _fails: int = 0
var _lines: PackedStringArray = []
var _written: PackedStringArray = []
## id -> {"base", "eyes_open", "eyes_closed": Image (512); "fit": Dictionary; "eyes": Array of canvas ellipses;
## "cheeks": Array of canvas ellipses; "outline": float}
var _creatures: Dictionary = {}
## "set/id" -> Image (512)
var _set_bases: Dictionary = {}
## id -> radius in pool units
var _radius: Dictionary = {}
var _cache: Dictionary = {}
var _hsv_cache: Dictionary = {}
var _eyes_data: Dictionary = {}
var _sets_data: Dictionary = {}


func _initialize() -> void:
	_lines.append("SOU-246 export_creatures_ai preflight (sources art_src/creatures_ai, outputs assets/creatures and assets/skins)")
	_lines.append("")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(REVIEW_DIR))
	_eyes_data = _json(EYES_PATH)
	_sets_data = _json(SETS_PATH)
	_read_balance()
	for sp: String in SPECIES:
		_lines.append("== %s" % sp)
		_export_creature(sp)
		_lines.append("")
	_lines.append("== sets")
	for set_id: String in SETS:
		for sp: String in SPECIES:
			_export_set_base(set_id, sp)
	_lines.append("")
	_lines.append("== files")
	_check_files()
	_lines.append("")
	_lines.append("== review sheets")
	_write_review()
	_lines.append("")
	_lines.append("RESULT: %d failed check(s), %d error(s), %d PNG written" % [_fails, _errors, _written.size()])
	_write_report()
	for line: String in _lines:
		print(line)
	quit(1 if _errors > 0 or _fails > 0 else 0)


# ------------------------------------------------------------------------------------------- one creature

func _export_creature(sp: String) -> void:
	var src: Image = _load_source(sp)
	if src == null:
		return
	var spec: Dictionary = (_eyes_data.get("creatures", {}) as Dictionary).get(sp, {})
	var eyes: Array = spec.get("eyes", [])
	var cheeks: Array = spec.get("cheeks", [])
	_check("%s: eyes.json lists at least one eye (%d)" % [sp, eyes.size()], eyes.size() >= 1)
	_clear_faint(src)
	var fit: Dictionary = _fit(src)
	_info("%s: alpha bbox x %d..%d y %d..%d, centre (%.1f, %.1f), farthest opaque pixel %.1f src px, scale %.4f, crop origin (%d, %d) side %d" % [
		sp, (fit["bbox"] as Rect2i).position.x, (fit["bbox"] as Rect2i).end.x - 1, (fit["bbox"] as Rect2i).position.y,
		(fit["bbox"] as Rect2i).end.y - 1, (fit["centre"] as Vector2).x, (fit["centre"] as Vector2).y, fit["max_dist"],
		fit["scale"], (fit["origin"] as Vector2i).x, (fit["origin"] as Vector2i).y, fit["side"]])
	var original: Image = src.duplicate() as Image
	# Eyes-open source: the eye pixels alone, 1 px feather.
	var eyes_src: Image = Image.create_empty(SOURCE_SIZE, SOURCE_SIZE, false, Image.FORMAT_RGBA8)
	var canvas_eyes: Array = []
	for i: int in eyes.size():
		var e: Dictionary = eyes[i]
		var ell: Dictionary = _ellipse(e)
		_cut_eye(original, eyes_src, ell)
		var samples: int = _fill_eye(src, original, ell, fit)
		_check("%s: eye %d fill found %d ring samples (at least %d)" % [sp, i + 1, samples, RING_MIN_SAMPLES], samples >= RING_MIN_SAMPLES)
		canvas_eyes.append(_to_canvas(ell, fit))
	var canvas_cheeks: Array = []
	for c: Dictionary in cheeks:
		canvas_cheeks.append(_to_canvas(_ellipse(c), fit))
	var base: Image = _fit_image(src, fit)
	var eyes_open: Image = _fit_image(eyes_src, fit)
	_clamp_alpha_to(eyes_open, base)
	var outline: float = _outline_weight(base)
	var lash: float = clampf(outline, LASH_WIDTH_MIN, LASH_WIDTH_MAX)
	_info("%s: outline weight at 512 about %.1f px, lash stroke %.1f px" % [sp, outline, lash])
	var eyes_closed: Image = _draw_lashes(canvas_eyes, lash)
	_clamp_alpha_to(eyes_closed, base)
	for i: int in canvas_eyes.size():
		var ce: Dictionary = canvas_eyes[i]
		_info("%s: eye %d on the canvas: centre (%.1f, %.1f), radii (%.1f, %.1f), rotation %.1f" % [
			sp, i + 1, (ce["centre"] as Vector2).x, (ce["centre"] as Vector2).y, (ce["radii"] as Vector2).x,
			(ce["radii"] as Vector2).y, ce["rotation"]])
	_creatures[sp] = {
		"base": base, "eyes_open": eyes_open, "eyes_closed": eyes_closed, "fit": fit, "eyes": canvas_eyes,
		"cheeks": canvas_cheeks, "outline": outline,
	}
	# Checks on the three layers.
	var reach: Dictionary = _reach(base)
	_check("%s: base reach: %d px beyond r %d (farthest %.1f, target %.0f)" % [sp, reach["beyond"], int(REACH_MAX), reach["farthest"], FIT_RADIUS],
		int(reach["beyond"]) == 0)
	_check("%s: base farthest pixel within 1.5 px of r %.0f (%.1f)" % [sp, FIT_RADIUS, reach["farthest"]],
		absf(float(reach["farthest"]) - FIT_RADIUS) <= 1.5)
	for layer: String in EYE_LAYERS:
		var img: Image = _creatures[sp][layer]
		var outside: int = _outside_alpha(img, base)
		_check("%s: every %s pixel lies inside the base's alpha (%d outside)" % [sp, layer, outside], outside == 0)
		_check("%s: %s is not empty" % [sp, layer], not img.is_invisible())
	for layer: String in ["base", "eyes_open", "eyes_closed"]:
		var img: Image = _creatures[sp][layer]
		var faint: int = _faint_count(img)
		_check("%s: %s has no alpha between 0 and 0.06 (%d px)" % [sp, layer, faint], faint == 0)
		_save_png(img, "%s%s_%s.png" % [OUT_DIR, sp, layer])
	for layer: String in BUBBLE_LAYERS:
		var path: String = "%s%s_%s.png" % [OUT_DIR, sp, layer]
		var sha: String = git_blob_sha1(FileAccess.get_file_as_bytes(path))
		_check("%s: %s is byte-identical to main's (%s)" % [sp, layer, sha], sha == str(BUBBLE_BLOBS[layer]))
	_eye_diagnostics(sp, base, eyes_open, canvas_eyes)


## The source as RGBA8, or null (an error is recorded).
func _load_source(sp: String) -> Image:
	var path: String = SRC_DIR + sp + ".webp"
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var img: Image = Image.new()
	if bytes.is_empty() or img.load_webp_from_buffer(bytes) != OK:
		_error("cannot read %s" % path)
		return null
	img.convert(Image.FORMAT_RGBA8)
	if img.get_width() != SOURCE_SIZE or img.get_height() != SOURCE_SIZE:
		_error("%s is %d x %d, expected %d" % [path, img.get_width(), img.get_height(), SOURCE_SIZE])
		return null
	return img


## Alpha at or below ALPHA_EMPTY becomes fully transparent black (clean premultiplication later).
func _clear_faint(img: Image) -> void:
	var data: PackedByteArray = img.get_data()
	for i: int in range(3, data.size(), 4):
		if data[i] <= ALPHA_EMPTY:
			data[i] = 0
			data[i - 1] = 0
			data[i - 2] = 0
			data[i - 3] = 0
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)


## The fit transform: bbox of alpha > 0, its centre, the farthest opaque pixel (to its far corner), the scale that
## puts it at FIT_RADIUS, and the integer crop (origin, side) whose resize to 512 realises it. Output point =
## (source point - origin) x scale.
func _fit(img: Image) -> Dictionary:
	var data: PackedByteArray = img.get_data()
	var w: int = img.get_width()
	var min_x: int = w
	var max_x: int = -1
	var min_y: int = w
	var max_y: int = -1
	for i: int in range(3, data.size(), 4):
		if data[i] > 0:
			var p: int = i / 4
			var x: int = p % w
			var y: int = p / w
			min_x = mini(min_x, x)
			max_x = maxi(max_x, x)
			min_y = mini(min_y, y)
			max_y = maxi(max_y, y)
	var centre: Vector2 = Vector2(float(min_x + max_x + 1) * 0.5, float(min_y + max_y + 1) * 0.5)
	var max_d: float = 0.0
	for i: int in range(3, data.size(), 4):
		if data[i] > 0:
			var p: int = i / 4
			var d: float = Vector2(float(p % w) + 0.5, float(p / w) + 0.5).distance_to(centre) + 0.7072
			max_d = maxf(max_d, d)
	var scale_fit: float = FIT_RADIUS / maxf(max_d, 1.0)
	var half: float = PIVOT / scale_fit
	var side: int = maxi(roundi(2.0 * half), 1)
	var origin: Vector2i = Vector2i(roundi(centre.x - half), roundi(centre.y - half))
	return {
		"bbox": Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1), "centre": centre, "max_dist": max_d,
		"scale": float(CANVAS) / float(side), "origin": origin, "side": side,
	}


## Crops `img` to the fit square (padding with transparency), premultiplies, resizes to 512 with Lanczos,
## un-premultiplies and clears faint alpha.
func _fit_image(img: Image, fit: Dictionary) -> Image:
	var side: int = fit["side"]
	var origin: Vector2i = fit["origin"]
	var square: Image = Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	var src_rect: Rect2i = Rect2i(origin, Vector2i(side, side)).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	if src_rect.size.x > 0 and src_rect.size.y > 0:
		square.blit_rect(img, src_rect, src_rect.position - origin)
	square.premultiply_alpha()
	square.resize(CANVAS, CANVAS, Image.INTERPOLATE_LANCZOS)
	var data: PackedByteArray = square.get_data()
	for i: int in range(3, data.size(), 4):
		var a: int = data[i]
		if a <= ALPHA_EMPTY:
			data[i] = 0
			data[i - 1] = 0
			data[i - 2] = 0
			data[i - 3] = 0
		elif a < 255:
			for k: int in 3:
				data[i - 3 + k] = mini(255, roundi(float(data[i - 3 + k]) * 255.0 / float(a)))
	var out: Image = Image.create_empty(CANVAS, CANVAS, false, Image.FORMAT_RGBA8)
	out.set_data(CANVAS, CANVAS, false, Image.FORMAT_RGBA8, data)
	return out


## An ellipse record of eyes.json as {centre: Vector2, radii: Vector2, rotation: float (degrees)}.
func _ellipse(e: Dictionary) -> Dictionary:
	var c: Array = e.get("centre", [0, 0])
	var r: Array = e.get("radii", [1, 1])
	return {
		"centre": Vector2(float(c[0]), float(c[1])), "radii": Vector2(maxf(float(r[0]), 1.0), maxf(float(r[1]), 1.0)),
		"rotation": float(e.get("rotation", 0.0)),
	}


## The same ellipse on the 512 canvas.
func _to_canvas(ell: Dictionary, fit: Dictionary) -> Dictionary:
	var s: float = fit["scale"]
	var origin: Vector2i = fit["origin"]
	return {
		"centre": ((ell["centre"] as Vector2) - Vector2(origin)) * s, "radii": (ell["radii"] as Vector2) * s,
		"rotation": ell["rotation"],
	}


## Signed distance (px, approximate) from a point to the ellipse edge: negative inside.
static func ellipse_distance(ell: Dictionary, p: Vector2) -> float:
	var c: Vector2 = ell["centre"]
	var r: Vector2 = ell["radii"]
	var d: Vector2 = (p - c).rotated(-deg_to_rad(float(ell["rotation"])))
	var f: float = sqrt((d.x / r.x) * (d.x / r.x) + (d.y / r.y) * (d.y / r.y))
	return (f - 1.0) * minf(r.x, r.y)


## Bounding box (pixels) of an ellipse grown by `margin` px.
static func ellipse_box(ell: Dictionary, margin: float, limit: int) -> Rect2i:
	var c: Vector2 = ell["centre"]
	var r: Vector2 = ell["radii"]
	var m: float = maxf(r.x, r.y) + margin + 1.0
	var x0: int = clampi(floori(c.x - m), 0, limit - 1)
	var y0: int = clampi(floori(c.y - m), 0, limit - 1)
	var x1: int = clampi(ceili(c.x + m), 0, limit - 1)
	var y1: int = clampi(ceili(c.y + m), 0, limit - 1)
	return Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)


## Copies the source pixels inside `ell` (1 px feather) into `dst`.
func _cut_eye(src: Image, dst: Image, ell: Dictionary) -> void:
	var box: Rect2i = ellipse_box(ell, 2.0, SOURCE_SIZE)
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			var cov: float = clampf(0.5 - ellipse_distance(ell, Vector2(x + 0.5, y + 0.5)), 0.0, 1.0)
			if cov <= 0.0:
				continue
			var c: Color = src.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			dst.set_pixel(x, y, Color(c.r, c.g, c.b, c.a * cov))


## Fills the eye ellipse (grown by EYE_GROW_PX output px) in `img` with the skin around it: an inverse-distance
## blend of the ring samples taken from `original` just outside the grown ellipse. Alpha is unchanged. Returns the
## number of samples used.
func _fill_eye(img: Image, original: Image, ell: Dictionary, fit: Dictionary) -> int:
	var s: float = fit["scale"]
	var grown: Dictionary = {
		"centre": ell["centre"], "radii": (ell["radii"] as Vector2) + Vector2.ONE * (EYE_GROW_PX / s),
		"rotation": ell["rotation"],
	}
	var samples: Array[Vector2] = []
	var colours: Array[Color] = []
	var offsets: Array[float] = []
	for o: float in RING_OFFSETS_PX:
		offsets.append(o / s)
	_ring_samples(original, grown, offsets, samples, colours)
	if samples.size() < RING_MIN_SAMPLES:
		var wider: Array[float] = []
		for o: float in RING_OFFSETS_PX:
			wider.append(2.0 * o / s)
		_ring_samples(original, grown, wider, samples, colours)
	if samples.is_empty():
		return 0
	var box: Rect2i = ellipse_box(grown, 2.0, SOURCE_SIZE)
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			var p: Vector2 = Vector2(x + 0.5, y + 0.5)
			var cov: float = clampf(0.5 - ellipse_distance(grown, p), 0.0, 1.0)
			if cov <= 0.0:
				continue
			var c: Color = img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			var sum: Color = Color(0, 0, 0, 0)
			var wsum: float = 0.0
			for i: int in samples.size():
				var w: float = 1.0 / (p.distance_squared_to(samples[i]) + 1.0)
				sum += colours[i] * w
				wsum += w
			var fill: Color = sum / wsum
			img.set_pixel(x, y, Color(lerpf(c.r, fill.r, cov), lerpf(c.g, fill.g, cov), lerpf(c.b, fill.b, cov), c.a))
	return samples.size()


## Appends the skin samples on rings `offsets` px outside `ell`: opaque, not dark.
func _ring_samples(original: Image, ell: Dictionary, offsets: Array[float], samples: Array[Vector2], colours: Array[Color]) -> void:
	var c: Vector2 = ell["centre"]
	var r: Vector2 = ell["radii"]
	var rot: float = deg_to_rad(float(ell["rotation"]))
	for o: float in offsets:
		for k: int in RING_SAMPLES:
			var t: float = TAU * float(k) / float(RING_SAMPLES)
			var p: Vector2 = c + Vector2((r.x + o) * cos(t), (r.y + o) * sin(t)).rotated(rot)
			var x: int = floori(p.x)
			var y: int = floori(p.y)
			if x < 0 or y < 0 or x >= original.get_width() or y >= original.get_height():
				continue
			var col: Color = original.get_pixel(x, y)
			if col.a < 0.9 or maxf(col.r, maxf(col.g, col.b)) < SKIN_VALUE_MIN:
				continue
			samples.append(Vector2(x + 0.5, y + 0.5))
			colours.append(Color(col.r, col.g, col.b, 1.0))


## Every pixel of `img` keeps at most the alpha of `base` at the same place; faint alpha is cleared.
func _clamp_alpha_to(img: Image, base: Image) -> void:
	var data: PackedByteArray = img.get_data()
	var b: PackedByteArray = base.get_data()
	for i: int in range(3, data.size(), 4):
		var a: int = mini(data[i], b[i])
		if a <= ALPHA_EMPTY:
			a = 0
		data[i] = a
		if a == 0:
			data[i - 1] = 0
			data[i - 2] = 0
			data[i - 3] = 0
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)


## The outline weight of a 512 base: dark pixels within OUTLINE_BAND px of the silhouette edge per edge pixel.
func _outline_weight(base: Image) -> float:
	var data: PackedByteArray = base.get_data()
	var n: int = CANVAS * CANVAS
	var outside: PackedByteArray = PackedByteArray()
	outside.resize(n)
	var edge: int = 0
	for i: int in n:
		outside[i] = 1 if data[i * 4 + 3] <= 127 else 0
	for i: int in n:
		if outside[i] == 1:
			continue
		var x: int = i % CANVAS
		var y: int = i / CANVAS
		if x == 0 or y == 0 or x == CANVAS - 1 or y == CANVAS - 1 or outside[i - 1] == 1 or outside[i + 1] == 1 \
				or outside[i - CANVAS] == 1 or outside[i + CANVAS] == 1:
			edge += 1
	var depth: PackedFloat32Array = distance_to(outside)
	var dark: int = 0
	for i: int in n:
		if outside[i] == 1 or depth[i] > OUTLINE_BAND:
			continue
		var v: int = maxi(data[i * 4], maxi(data[i * 4 + 1], data[i * 4 + 2]))
		if float(v) / 255.0 < OUTLINE_DARK_VALUE:
			dark += 1
	return float(dark) / float(maxi(edge, 1))


## Chamfer 3-4 distance (px) from each pixel to the nearest source pixel; the canvas border counts as a source.
static func distance_to(sources: PackedByteArray) -> PackedFloat32Array:
	var n: int = CANVAS * CANVAS
	var d: PackedFloat32Array = PackedFloat32Array()
	d.resize(n)
	var big: float = 1.0e9
	for i: int in n:
		d[i] = 0.0 if sources[i] == 1 else big
	for y: int in CANVAS:
		for x: int in CANVAS:
			var i: int = y * CANVAS + x
			if d[i] == 0.0:
				continue
			var v: float = d[i]
			if x > 0:
				v = minf(v, d[i - 1] + 3.0)
			if y > 0:
				v = minf(v, d[i - CANVAS] + 3.0)
				if x > 0:
					v = minf(v, d[i - CANVAS - 1] + 4.0)
				if x < CANVAS - 1:
					v = minf(v, d[i - CANVAS + 1] + 4.0)
			if x == 0 or y == 0 or x == CANVAS - 1 or y == CANVAS - 1:
				v = minf(v, 3.0)
			d[i] = v
	for y: int in range(CANVAS - 1, -1, -1):
		for x: int in range(CANVAS - 1, -1, -1):
			var i: int = y * CANVAS + x
			if d[i] == 0.0:
				continue
			var v: float = d[i]
			if x < CANVAS - 1:
				v = minf(v, d[i + 1] + 3.0)
			if y < CANVAS - 1:
				v = minf(v, d[i + CANVAS] + 3.0)
				if x < CANVAS - 1:
					v = minf(v, d[i + CANVAS + 1] + 4.0)
				if x > 0:
					v = minf(v, d[i + CANVAS - 1] + 4.0)
			d[i] = v
	for i: int in n:
		d[i] = d[i] / 3.0
	return d


## The closed eyes: one upward arc per canvas ellipse, rendered from SVG at 512.
func _draw_lashes(canvas_eyes: Array, width: float) -> Image:
	var svg: String = '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">' % [CANVAS, CANVAS, CANVAS, CANVAS]
	for e: Dictionary in canvas_eyes:
		svg += lash_path(e, width)
	svg += "</svg>"
	var img: Image = Image.new()
	if img.load_svg_from_string(svg, 1.0) != OK:
		_error("the closed-eye SVG failed to rasterise")
		return Image.create_empty(CANVAS, CANVAS, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	if img.get_width() != CANVAS or img.get_height() != CANVAS:
		img.resize(CANVAS, CANVAS, Image.INTERPOLATE_LANCZOS)
	return img


## The SVG path of one lash: a quadratic arc over LASH_SPAN of the eye's width, ends LASH_END_DROP below the eye
## centre, control LASH_CONTROL_RISE above it, rotated with the eye.
static func lash_path(e: Dictionary, width: float) -> String:
	var c: Vector2 = e["centre"]
	var w: float = 2.0 * (e["radii"] as Vector2).x
	var half: float = 0.5 * LASH_SPAN * w
	return '<path d="M %.2f %.2f Q %.2f %.2f %.2f %.2f" fill="none" stroke="%s" stroke-width="%.2f" stroke-linecap="round" transform="rotate(%.2f %.2f %.2f)"/>' % [
		c.x - half, c.y + LASH_END_DROP * w, c.x, c.y - LASH_CONTROL_RISE * w, c.x + half, c.y + LASH_END_DROP * w,
		NAVY_HEX, width, float(e["rotation"]), c.x, c.y]


## Per eye: how dark the base still is inside the grown ellipse (should be skin now) and how much of the eye layer
## is there. Reported only; the eyefill sheet is the visual check.
func _eye_diagnostics(sp: String, base: Image, eyes_open: Image, canvas_eyes: Array) -> void:
	for i: int in canvas_eyes.size():
		var e: Dictionary = canvas_eyes[i]
		var grown: Dictionary = {"centre": e["centre"], "radii": (e["radii"] as Vector2) + Vector2.ONE * EYE_GROW_PX, "rotation": e["rotation"]}
		var box: Rect2i = ellipse_box(grown, 4.0, CANVAS)
		var inside: int = 0
		var dark_inside: int = 0
		var ring: int = 0
		var dark_ring: int = 0
		var eye_px: int = 0
		for y: int in range(box.position.y, box.end.y):
			for x: int in range(box.position.x, box.end.x):
				var d: float = ellipse_distance(grown, Vector2(x + 0.5, y + 0.5))
				var c: Color = base.get_pixel(x, y)
				if c.a <= 0.5:
					continue
				var dark: bool = maxf(c.r, maxf(c.g, c.b)) < OUTLINE_DARK_VALUE
				if d <= 0.0:
					inside += 1
					if dark:
						dark_inside += 1
					if eyes_open.get_pixel(x, y).a > 0.5:
						eye_px += 1
				elif d <= 3.0:
					ring += 1
					if dark:
						dark_ring += 1
		_info("%s: eye %d fill: %d px inside the grown ellipse, dark left inside %.3f, dark in the 3 px ring outside %.3f, eyes_open covers %.3f of it" % [
			sp, i + 1, inside, float(dark_inside) / float(maxi(inside, 1)), float(dark_ring) / float(maxi(ring, 1)),
			float(eye_px) / float(maxi(inside, 1))])


# ---------------------------------------------------------------------------------------------- sets

func _export_set_base(set_id: String, sp: String) -> void:
	if not _creatures.has(sp):
		_check("%s/%s: Classic base available" % [set_id, sp], false)
		return
	var base: Image = _creatures[sp]["base"]
	var entry: Dictionary = ((_sets_data.get("sets", {}) as Dictionary).get(set_id, {}) as Dictionary).get(sp, {})
	var skin_hex: String = str(entry.get("skin_base", "")).to_upper()
	if not Color.html_is_valid(skin_hex):
		_check("%s/%s: sets.json has a valid skin_base (%s)" % [set_id, sp, skin_hex], false)
		return
	var classic_hex: String = str((_sets_data.get("classic_base", {}) as Dictionary).get(sp, "auto")).to_upper()
	var measured: Color = _dominant_body_colour(sp, base)
	var classic: Color = measured if not Color.html_is_valid(classic_hex) else Color(classic_hex)
	_info("%s/%s: classic_base %s (%s; measured dominant body colour %s), skin_base %s" % [set_id, sp, _hex(classic),
		"measured" if not Color.html_is_valid(classic_hex) else "sets.json", _hex(measured), skin_hex])
	var skin: Color = Color(skin_hex)
	var dh: float = fposmod(skin.h - classic.h + 0.5, 1.0) - 0.5
	var rs: float = skin.s / maxf(classic.s, 0.0001)
	var rv: float = skin.v / maxf(classic.v, 0.0001)
	_info("%s/%s: HSV change hue %+.1f deg, saturation x %.3f, value x %.3f" % [set_id, sp, dh * 360.0, rs, rv])
	var cheeks: Array = []
	for c: Dictionary in _creatures[sp]["cheeks"]:
		cheeks.append({"centre": c["centre"], "radii": (c["radii"] as Vector2) + Vector2.ONE * CHEEK_GROW_PX, "rotation": c["rotation"]})
	var data: PackedByteArray = base.get_data()
	var out: PackedByteArray = data.duplicate()
	_hsv_cache.clear()
	var body_px: int = 0
	for i: int in CANVAS * CANVAS:
		var a: int = data[i * 4 + 3]
		if a == 0:
			continue
		var r: int = data[i * 4]
		var g: int = data[i * 4 + 1]
		var b: int = data[i * 4 + 2]
		var key: int = (r << 16) | (g << 8) | b
		var mapped: Color
		var weight: float
		if _hsv_cache.has(key):
			var cached: Array = _hsv_cache[key]
			mapped = cached[0]
			weight = cached[1]
		else:
			var c: Color = Color8(r, g, b)
			weight = smoothstep(BODY_VALUE_LO, BODY_VALUE_HI, c.v) * smoothstep(BODY_SAT_LO, BODY_SAT_HI, c.s)
			mapped = Color.from_hsv(fposmod(c.h + dh, 1.0), clampf(c.s * rs, 0.0, 1.0), clampf(c.v * rv, 0.0, 1.0), 1.0)
			_hsv_cache[key] = [mapped, weight]
		if weight <= 0.0:
			continue
		var x: int = i % CANVAS
		var y: int = i / CANVAS
		for ch: Dictionary in cheeks:
			weight *= clampf(ellipse_distance(ch, Vector2(x + 0.5, y + 0.5)) * 0.5 + 0.5, 0.0, 1.0)
		if weight <= 0.0:
			continue
		body_px += 1
		out[i * 4] = roundi(lerpf(float(r), mapped.r * 255.0, weight))
		out[i * 4 + 1] = roundi(lerpf(float(g), mapped.g * 255.0, weight))
		out[i * 4 + 2] = roundi(lerpf(float(b), mapped.b * 255.0, weight))
	var img: Image = Image.create_empty(CANVAS, CANVAS, false, Image.FORMAT_RGBA8)
	img.set_data(CANVAS, CANVAS, false, Image.FORMAT_RGBA8, out)
	_set_bases[set_id + "/" + sp] = img
	var reach: Dictionary = _reach(img)
	_check("%s/%s: reach: %d px beyond r %d" % [set_id, sp, reach["beyond"], int(REACH_MAX)], int(reach["beyond"]) == 0)
	_check("%s/%s: alpha identical to the Classic base" % [set_id, sp], _alpha_equal(img, base))
	_check("%s/%s: no alpha between 0 and 0.06" % [set_id, sp], _faint_count(img) == 0)
	_info("%s/%s: %d body px shifted" % [set_id, sp, body_px])
	_save_png(img, "%s%s/%s_base.png" % [SKIN_DIR, set_id, sp])


## The dominant body colour of a 512 base: the peak hue bin of the saturated, bright pixels and the median
## saturation and value in that band.
func _dominant_body_colour(sp: String, base: Image) -> Color:
	var key: String = "dominant:" + sp
	if _cache.has(key):
		return _cache[key]
	var data: PackedByteArray = base.get_data()
	var hist: PackedFloat32Array = PackedFloat32Array()
	hist.resize(HUE_BINS)
	var hs: PackedFloat32Array = PackedFloat32Array()
	var ss: PackedFloat32Array = PackedFloat32Array()
	var vs: PackedFloat32Array = PackedFloat32Array()
	for i: int in CANVAS * CANVAS:
		if data[i * 4 + 3] != 255:
			continue
		var c: Color = Color8(data[i * 4], data[i * 4 + 1], data[i * 4 + 2])
		if c.v < DOMINANT_VALUE_MIN or c.s < DOMINANT_SAT_MIN:
			continue
		hist[int(c.h * HUE_BINS) % HUE_BINS] += c.s
		hs.append(c.h)
		ss.append(c.s)
		vs.append(c.v)
	var peak: int = 0
	for b: int in HUE_BINS:
		if hist[b] > hist[peak]:
			peak = b
	var band_h: Array[float] = []
	var band_s: Array[float] = []
	var band_v: Array[float] = []
	for i: int in hs.size():
		var bin: int = int(hs[i] * HUE_BINS) % HUE_BINS
		var dist: int = mini(absi(bin - peak), HUE_BINS - absi(bin - peak))
		if dist <= 1:
			band_h.append(fposmod(hs[i] - float(peak) / float(HUE_BINS) + 0.5, 1.0))
			band_s.append(ss[i])
			band_v.append(vs[i])
	if band_h.is_empty():
		_cache[key] = Color.GRAY
		return Color.GRAY
	band_h.sort()
	band_s.sort()
	band_v.sort()
	var mid: int = band_h.size() / 2
	var result: Color = Color.from_hsv(fposmod(band_h[mid] - 0.5 + float(peak) / float(HUE_BINS), 1.0), band_s[mid], band_v[mid], 1.0)
	_cache[key] = result
	return result


# --------------------------------------------------------------------------------------------- checks

## Pixels with alpha > ALPHA_EMPTY whose centre lies beyond REACH_MAX, and the farthest such pixel's distance.
func _reach(img: Image) -> Dictionary:
	var data: PackedByteArray = img.get_data()
	var beyond: int = 0
	var farthest: float = 0.0
	var lim: float = REACH_MAX * REACH_MAX
	for i: int in CANVAS * CANVAS:
		if data[i * 4 + 3] > ALPHA_EMPTY:
			var dx: float = float(i % CANVAS) + 0.5 - PIVOT
			var dy: float = float(i / CANVAS) + 0.5 - PIVOT
			var d2: float = dx * dx + dy * dy
			farthest = maxf(farthest, sqrt(d2))
			if d2 > lim:
				beyond += 1
	return {"beyond": beyond, "farthest": farthest}


## Pixels of `img` with alpha > ALPHA_IN where `base` has alpha <= ALPHA_IN.
func _outside_alpha(img: Image, base: Image) -> int:
	var a: PackedByteArray = img.get_data()
	var b: PackedByteArray = base.get_data()
	var count: int = 0
	for i: int in range(3, a.size(), 4):
		if a[i] > ALPHA_IN and b[i] <= ALPHA_IN:
			count += 1
	return count


func _faint_count(img: Image) -> int:
	var data: PackedByteArray = img.get_data()
	var count: int = 0
	for i: int in range(3, data.size(), 4):
		if data[i] > 0 and data[i] <= ALPHA_EMPTY:
			count += 1
	return count


func _alpha_equal(a_img: Image, b_img: Image) -> bool:
	var a: PackedByteArray = a_img.get_data()
	var b: PackedByteArray = b_img.get_data()
	if a.size() != b.size():
		return false
	for i: int in range(3, a.size(), 4):
		if a[i] != b[i]:
			return false
	return true


## The git blob id of a file's bytes: SHA-1 of "blob <size>\0" + bytes.
static func git_blob_sha1(bytes: PackedByteArray) -> String:
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA1)
	ctx.update(("blob %d" % bytes.size()).to_utf8_buffer())
	ctx.update(PackedByteArray([0]))
	ctx.update(bytes)
	return ctx.finish().hex_encode()


func _check_files() -> void:
	for sp: String in SPECIES:
		for layer: String in ["bubble_back", "base", "bubble_front", "eyes_open", "eyes_closed"]:
			var path: String = "%s%s_%s.png" % [OUT_DIR, sp, layer]
			_check("%s: %s exists" % [sp, path.trim_prefix("res://")], FileAccess.file_exists(path))
		for set_id: String in SETS:
			var path: String = "%s%s/%s_base.png" % [SKIN_DIR, set_id, sp]
			_check("%s: %s exists" % [sp, path.trim_prefix("res://")], FileAccess.file_exists(path))


# --------------------------------------------------------------------------------------- review sheets

func _write_review() -> void:
	if _creatures.size() != SPECIES.size():
		_error("review sheets skipped: %d of %d creatures exported" % [_creatures.size(), SPECIES.size()])
		return
	_sheet_lineup()
	_sheet_blink()
	_sheet_eyefill()
	_sheet_sets()
	for variant: String in _variants():
		_save_png(_pool_mock(_standard_scene(), variant), REVIEW_DIR + "pool_%s.png" % variant)
	_save_png(_mock_home("classic"), REVIEW_DIR + "screens_home.png")
	_save_png(_mock_book("classic"), REVIEW_DIR + "screens_book.png")
	_save_png(_mock_aquarium("classic"), REVIEW_DIR + "screens_aquarium.png")


## All 11 bases with the open eyes on cream, in tier order (two rows), no bubble.
func _sheet_lineup() -> void:
	var cols: int = 6
	var rows: int = 2
	var w: int = PAD + cols * (CANVAS + GAP) - GAP + PAD
	var h: int = PAD + rows * (CANVAS + GAP) - GAP + PAD
	var canvas: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	canvas.fill(CREAM)
	for i: int in SPECIES.size():
		var x: int = PAD + (i % cols) * (CANVAS + GAP)
		var y: int = PAD + (i / cols) * (CANVAS + GAP)
		_put(canvas, _creature(SPECIES[i], "classic", false, false), Vector2i(x, y))
	_save_png(canvas, REVIEW_DIR + "lineup.png")


## Each creature open | closed at 512 and at a 120 px sprite, on cream; three column groups of four rows.
func _sheet_blink() -> void:
	var small: int = 120
	var group_w: int = CANVAS * 2 + small * 2 + 3 * GAP
	var groups: int = 3
	var rows: int = 4
	var w: int = PAD + groups * (group_w + PAD)
	var row_h: int = CANVAS + GAP
	var h: int = PAD + rows * row_h + PAD
	var canvas: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	canvas.fill(CREAM)
	for i: int in SPECIES.size():
		var g: int = i / rows
		var r: int = i % rows
		var x: int = PAD + g * (group_w + PAD)
		var y: int = PAD + r * row_h
		_put(canvas, _creature(SPECIES[i], "classic", false, false), Vector2i(x, y))
		_put(canvas, _creature(SPECIES[i], "classic", false, true), Vector2i(x + CANVAS + GAP, y))
		var open_small: Image = _scaled(_creature(SPECIES[i], "classic", false, false), small, small)
		var closed_small: Image = _scaled(_creature(SPECIES[i], "classic", false, true), small, small)
		_put(canvas, open_small, Vector2i(x + 2 * (CANVAS + GAP), y + CANVAS / 2 - small / 2))
		_put(canvas, closed_small, Vector2i(x + 2 * (CANVAS + GAP) + small + GAP, y + CANVAS / 2 - small / 2))
	for g: int in range(1, groups):
		canvas.fill_rect(Rect2i(PAD + g * (group_w + PAD) - PAD / 2 - 2, 0, 4, h), RULE)
	_save_png(canvas, REVIEW_DIR + "blink.png")


## Each base without the eye layers, a 260 x 200 px window on the eyes zoomed 2 x (Lanczos), on cream.
func _sheet_eyefill() -> void:
	var win: Vector2i = Vector2i(260, 200)
	var cell: Vector2i = win * 2
	var cols: int = 4
	var rows: int = 3
	var w: int = PAD + cols * (cell.x + GAP) - GAP + PAD
	var h: int = PAD + rows * (cell.y + GAP) - GAP + PAD
	var canvas: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	canvas.fill(CREAM)
	for i: int in SPECIES.size():
		var sp: String = SPECIES[i]
		var eyes: Array = _creatures[sp]["eyes"]
		var centre: Vector2 = Vector2.ZERO
		for e: Dictionary in eyes:
			centre += e["centre"] as Vector2
		centre /= float(maxi(eyes.size(), 1))
		var at: Vector2i = Vector2i(clampi(roundi(centre.x) - win.x / 2, 0, CANVAS - win.x), clampi(roundi(centre.y) - win.y / 2, 0, CANVAS - win.y))
		var crop: Image = (_creatures[sp]["base"] as Image).get_region(Rect2i(at, win))
		crop.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
		var x: int = PAD + (i % cols) * (cell.x + GAP)
		var y: int = PAD + (i / cols) * (cell.y + GAP)
		_put(canvas, crop, Vector2i(x, y))
	_save_png(canvas, REVIEW_DIR + "eyefill.png")


## Rows Classic, Candy Shore, Neon Reef: the 11 pieces with bubble and open eyes at a 240 px sprite on the water.
func _sheet_sets() -> void:
	var side: int = 240
	var variants: Array[String] = _variants()
	var w: int = PAD + SPECIES.size() * (side + GAP) - GAP + PAD
	var row_h: int = side + 2 * PAD
	var canvas: Image = Image.create_empty(w, variants.size() * row_h, false, Image.FORMAT_RGBA8)
	for r: int in variants.size():
		var top: int = r * row_h
		_gradient(canvas, Rect2i(0, top, w, row_h), WATER_TOP, WATER_MID)
		for i: int in SPECIES.size():
			var piece: Image = _piece(SPECIES[i], variants[r], float(side) * COLLIDER_UNITS / float(CANVAS), false, true)
			_put(canvas, piece, Vector2i(PAD + i * (side + GAP), top + PAD))
		if r > 0:
			canvas.fill_rect(Rect2i(0, top, w, 4), RULE)
	_save_png(canvas, REVIEW_DIR + "sets.png")


## Classic first, then the sets.
func _variants() -> Array[String]:
	var result: Array[String] = ["classic"]
	result.append_array(SETS)
	return result


## A whole piece as the engine draws it: bubble_back, base (Classic or a set), bubble_front, eyes; `bubble_px` is
## the bubble (collider) diameter on screen.
func _piece(sp: String, variant: String, bubble_px: float, eyes_closed: bool, bubble: bool) -> Image:
	var base: Image = _creatures[sp]["base"] if variant == "classic" else _set_bases.get(variant + "/" + sp, null)
	if base == null:
		_error("review: no base for %s %s" % [variant, sp])
		base = _creatures[sp]["base"]
	var eyes: Image = _creatures[sp]["eyes_closed" if eyes_closed else "eyes_open"]
	var img: Image = Image.create_empty(CANVAS, CANVAS, false, Image.FORMAT_RGBA8)
	if bubble:
		_put(img, _png("%s%s_bubble_back.png" % [OUT_DIR, sp]), Vector2i.ZERO)
	_put(img, base, Vector2i.ZERO)
	if bubble:
		_put(img, _png("%s%s_bubble_front.png" % [OUT_DIR, sp]), Vector2i.ZERO)
	_put(img, eyes, Vector2i.ZERO)
	var side: int = maxi(1, roundi(float(CANVAS) * bubble_px / COLLIDER_UNITS))
	if side != CANVAS:
		img = _scaled(img, side, side)
	return img


## A piece without the bubble, as Home, the Book and the aquarium draw it (base + eyes at the 512 canvas).
func _creature(sp: String, variant: String, flip: bool, eyes_closed: bool) -> Image:
	var img: Image = _piece(sp, variant, COLLIDER_UNITS, eyes_closed, false)
	if flip:
		img.flip_x()
	return img


# ------------------------------------------------------------------------------------------ pool mock

func _read_balance() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(BALANCE_PATH))
	if not (data is Dictionary):
		_error("cannot parse %s" % BALANCE_PATH)
		return
	for entry: Variant in (data as Dictionary).get("creatures", []):
		if entry is Dictionary:
			_radius[(entry as Dictionary).get("id", "")] = float((entry as Dictionary).get("radius", 0.0))


## The ladder pile in the standard (Classic) pool at 1080 x 1920, frame and limit line, no HUD.
func _pool_mock(scene: Dictionary, variant: String) -> Image:
	var h: int = 1920
	var canvas: Image = Image.create_empty(1080, h, false, Image.FORMAT_RGBA8)
	canvas.fill(SCREEN_BG)
	var floor_y: int = h - FLOOR_MARGIN
	var pool: Vector2i = Vector2i(POOL_X, floor_y - POOL_H)
	_put(canvas, _layers(scene), pool)
	var k: float = float(POOL_W) / MOCK_W
	for entry: Array in LADDER_PILE:
		var sp: String = entry[0]
		var at: Vector2 = Vector2(POOL_X + (float(entry[1]) - MOCK_LEFT) * k, floor_y - (MOCK_FLOOR - float(entry[2])) * k)
		var piece: Image = _piece(sp, variant, 2.0 * float(entry[3]) * k, false, true)
		_put(canvas, piece, Vector2i(roundi(at.x) - piece.get_width() / 2, roundi(at.y) - piece.get_height() / 2))
	_put(canvas, _svg_file("shared/frame.svg", 1.0), pool + Vector2i(-44, -12))
	var line_y: int = floor_y - LIMIT_HEIGHT_PX
	var x: int = POOL_X
	while x < POOL_X + POOL_W:
		canvas.fill_rect(Rect2i(x, line_y - 2, mini(18, POOL_X + POOL_W - x), 4), LIMIT_RED)
		x += 36
	return canvas


func _scene(id: String, dir: String, near: Array, swimmers: Array, near_tint: Color, sand_tint: Color,
		swim_tint: Color, swim_alpha: float, ray_tint: Color, ray_alpha: float, caustic_tint: Color,
		caustic_alpha: float) -> Dictionary:
	return {
		"id": id, "water": dir + "water.svg", "far": dir + "far.svg", "mid": dir + "mid.svg", "near": near,
		"swimmers": swimmers, "near_tint": near_tint, "sand_tint": sand_tint, "swim_tint": swim_tint,
		"swim_alpha": swim_alpha, "ray_tint": ray_tint, "ray_alpha": ray_alpha, "caustic_tint": caustic_tint,
		"caustic_alpha": caustic_alpha,
	}


## Classic = the standard scene (style sheet 25.6, as render_themes.gd).
func _standard_scene() -> Dictionary:
	return _scene("pt_classic", "standard/",
		[["seaweed_tall", 36.0, 0.62, false], ["coral_fan", 100.0, 0.5, false], ["seaweed_short", 152.0, 0.7, false],
		["grass_tuft", 250.0, 0.6, false], ["grass_tuft", 740.0, 0.5, true], ["seaweed_short", 836.0, 0.6, true],
		["coral_branch", 900.0, 0.55, false], ["seaweed_tall", 964.0, 0.7, true]],
		[["fish_school", 720.0, 520.0, 0.8, false], ["ray", 230.0, 820.0, 0.7, true], ["whale", 560.0, 1010.0, 0.7, false]],
		Color.WHITE, Color.WHITE, Color("#0B3D7E"), 0.16, Color.WHITE, 1.0, Color.WHITE, 0.35)


## Layers 1-8 of style sheet 25.2 (water, far, swimmers, rays, mid, sand, caustics, near) in pool-local pixels.
func _layers(scene: Dictionary) -> Image:
	var key: String = "layers:" + str(scene["id"])
	if _cache.has(key):
		return (_cache[key] as Image).duplicate() as Image
	var img: Image = _svg_file(str(scene["water"]), 1.0)
	_put(img, _svg_file(str(scene["far"]), 1.0), Vector2i.ZERO)
	for s: Array in scene["swimmers"]:
		var sw: Image = _svg_file("swimmers/" + str(s[0]) + ".svg", float(s[3]))
		if bool(s[4]):
			sw.flip_x()
		_tint(sw, scene["swim_tint"], float(scene["swim_alpha"]))
		_put(img, sw, Vector2i(int(float(s[1])) - sw.get_width() / 2, int(float(s[2])) - sw.get_height() / 2))
	if float(scene["ray_alpha"]) > 0.0:
		var rays: Image = _svg_file("light/sun_rays.svg", 1.0).get_region(Rect2i(0, 0, POOL_W, POOL_H))
		_tint(rays, scene["ray_tint"], float(scene["ray_alpha"]))
		_put(img, rays, Vector2i.ZERO)
	_put(img, _svg_file(str(scene["mid"]), 1.0), Vector2i.ZERO)
	var sand: Image = _svg_file("shared/sand.svg", 1.0)
	_tint(sand, scene["sand_tint"], 1.0)
	_put(img, sand, Vector2i(0, POOL_H - sand.get_height()))
	_put(img, _caustic_band(scene["caustic_tint"], float(scene["caustic_alpha"])), Vector2i(0, CAUSTIC_TOP))
	for n: Array in scene["near"]:
		var name: String = str(n[0])
		var plant: Image = _svg_file("near/" + name + ".svg", float(n[2]))
		if bool(n[3]):
			plant.flip_x()
		if name != "glow_anemone":
			_tint(plant, scene["near_tint"], 1.0)
		_put(img, plant, Vector2i(roundi(float(n[1]) - plant.get_width() * 0.5), roundi(NEAR_BASE_Y - plant.get_height())))
	_cache[key] = img
	return img.duplicate() as Image


func _caustic_band(tint: Color, alpha: float) -> Image:
	var h: int = POOL_H - CAUSTIC_TOP
	var band: Image = Image.create_empty(POOL_W, h, false, Image.FORMAT_RGBA8)
	if alpha <= 0.0:
		return band
	var tile: Image = _svg_file("light/caustics.svg", 1.0)
	for tx: int in 2:
		band.blit_rect(tile, Rect2i(0, 0, mini(512, POOL_W - tx * 512), mini(512, h)), Vector2i(tx * 512, 0))
	for py: int in h:
		var ramp: float = clampf(float(py) / 140.0, 0.0, 1.0)
		for px: int in POOL_W:
			var c: Color = band.get_pixel(px, py)
			if c.a > 0.0:
				band.set_pixel(px, py, Color(c.r * tint.r, c.g * tint.g, c.b * tint.b, c.a * alpha * ramp))
	return band


# ---------------------------------------------------------------------------------------- screen mocks

## Home at 1080 x 1920 without insets (export_home.gd _mock, the SOU-227 layout; no labels: no font here).
func _mock_home(variant: String) -> Image:
	var w: int = 1080
	var h: int = 1920
	var cx: float = 540.0
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var s_top: int = 24
	var s_bot: int = h - 56
	var best_top: int = s_bot - 828
	var play_top: int = s_bot - 636
	var levels_top: int = s_bot - 364
	var row_top: int = s_bot - 176
	var m_free: int = best_top - (s_top + 120)
	var g_top: int = 40 + mini(roundi((m_free - 860) * 0.3), 120)
	var zone: int = m_free - g_top - 520
	var logo_h: int = 520
	var logo_top: int = s_top + 120 + g_top
	var whale_scale: float = clampf((zone - 40) / 220.0, 0.75, 1.0)
	var far: Image = _png(HOME + "home_backdrop_far.png")
	var sc: float = maxf(float(w) / far.get_width(), float(h) / far.get_height())
	var fw: int = ceili(far.get_width() * sc)
	var fh: int = ceili(far.get_height() * sc)
	_put(img, _scaled(far, fw, fh), Vector2i((w - fw) / 2, (h - fh) / 2))
	_add(img, _scaled(_png(HOME + "home_rays.png"), 1440, 1800), Vector2i((w - 1440) / 2, 0))
	_put(img, _png(HOME + "home_reef_left.png"), Vector2i(0, levels_top - 1100))
	_put(img, _png(HOME + "home_reef_right.png"), Vector2i(w - 320, levels_top - 1100))
	_put(img, _png(HOME + "home_seabed.png"), Vector2i((w - 1440) / 2, h - 220))
	var whale_size: int = roundi(500.0 * whale_scale)
	var whale_cy: float = best_top - 24.0 - 0.145 * whale_size
	var whale_body_cy: float = best_top - 24.0 - 110.0 * whale_scale
	_put_center(img, _creature("shark", variant, false, false), Vector2(cx - 400, logo_top + 0.42 * logo_h), 256, 256)
	_put_center(img, _creature("puffer", variant, true, false), Vector2(cx + 400, logo_top + 0.38 * logo_h), 222, 222)
	_put_center(img, _creature("crab", variant, false, false), Vector2(cx - 350, whale_body_cy - 10), 198, 198)
	_put_center(img, _creature("octopus", variant, false, false), Vector2(cx + 375, whale_body_cy - 30), 222, 222)
	_put_center(img, _creature("whale", variant, false, true), Vector2(cx, whale_cy), whale_size, whale_size)
	_put_center(img, _png(HOME + "splash_front.png"), Vector2(cx, best_top - 8 - 40), 420, 80)
	var li: Image = _png(HOME + "home_logo.png")
	var fit: float = minf(720.0 / li.get_width(), logo_h / float(li.get_height()))
	_put_center(img, li, Vector2(cx, logo_top + logo_h * 0.5), roundi(li.get_width() * fit), roundi(li.get_height() * fit))
	_put_center(img, _png(HOME + "ranking_button.png"), Vector2(cx - 500 + 60, s_top + 60), 120, 120)
	var pill_r: int = roundi(cx + 500)
	_put(img, _nine(HOME + "home_coin_pill.png", "home_coin_pill", 400, 96), Vector2i(pill_r - 400, s_top + 12))
	_put_center(img, _png(HOME + "icon_plus.png"), Vector2(pill_r - 50, s_top + 60), 84, 84)
	_put(img, _nine(HOME + "home_panel_best.png", "home_panel_best", 600, 160), Vector2i(roundi(cx - 300), best_top))
	_put_center(img, _png(HOME + "laurel.png"), Vector2(cx - 300 + 28 + 32, best_top + 80), 64, 96)
	var laurel_r: Image = _png(HOME + "laurel.png")
	laurel_r.flip_x()
	_put_center(img, laurel_r, Vector2(cx + 300 - 28 - 32, best_top + 80), 64, 96)
	_put_center(img, _png(HOME + "icon_crown.png"), Vector2(cx - 60, best_top + 40), 40, 40)
	_put(img, _nine(HOME + "home_play.png", "home_play", 880, 240), Vector2i(roundi(cx - 440), play_top))
	var tri: String = '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96">' \
			+ '<path d="M 20 14 L 82 48 L 20 82 Z" fill="#2B2D42" stroke="#2B2D42" stroke-width="18" stroke-linejoin="round"/></svg>'
	_put(img, _svg_text(tri, 1.0, "play triangle"), Vector2i(roundi(cx - 48), play_top + 120 - 48))
	_put(img, _nine(HOME + "home_panel_levels.png", "home_panel_levels", 880, 152), Vector2i(roundi(cx - 440), levels_top))
	_put_center(img, _png(HOME + "icon_chevron.png"), Vector2(cx + 440 - 24 - 28, levels_top + 76), 56, 56)
	var nav_icons: Array[String] = ["icon_shop", "icon_book", "icon_tank", "icon_skins", "icon_settings"]
	var tile: Image = _nine(HOME + "home_nav_tile.png", "home_nav_tile", 168, 176)
	for i: int in range(5):
		var x: int = roundi(cx - 476) + i * 196
		_put(img, tile, Vector2i(x, row_top))
		_put_center(img, _png(HOME + nav_icons[i] + ".png"), Vector2(x + 84, row_top + 54), 80, 80)
		if i == 1 or i == 3:
			_put_center(img, _png(HOME + "badge_alert.png"), Vector2(x + 168 - 12, row_top + 12), 48, 48)
	return img


## Home's deep water behind the Book and the aquarium (export_phase2.gd _deep_water).
func _deep_water(w: int, h: int) -> Image:
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var far: Image = _png(HOME + "home_backdrop_far.png")
	var sc: float = maxf(float(w) / far.get_width(), float(h) / far.get_height())
	var fw: int = ceili(far.get_width() * sc)
	var fh: int = ceili(far.get_height() * sc)
	_put(img, _scaled(far, fw, fh), Vector2i((w - fw) / 2, (h - fh) / 2))
	_add(img, _scaled(_png(HOME + "home_rays.png"), 1440, 1800), Vector2i((w - 1440) / 2, 0))
	_put(img, _png(HOME + "home_seabed.png"), Vector2i((w - 1440) / 2, h - 220))
	return img


## The Book page stage with the whale (phase2-design 5.2: pic radius 312) and, below it, the list cards of the
## clownfish and the whale (5.1: the picture in the card's round window, r 80 / 92 capped by the window).
func _mock_book(variant: String) -> Image:
	var w: int = 1080
	var h: int = 1920
	var img: Image = _deep_water(w, h)
	_put(img, _png(PHASE2 + "title_ribbon.png"), Vector2i(220, 24))
	_put(img, _nine(PHASE2 + "panel_cream.png", "panel_cream", 1000, 1534), Vector2i(40, 170))
	var stage_y: int = 194
	_put(img, _png(PHASE2 + "book_stage_giant.png"), Vector2i(160, stage_y))
	var pic: int = roundi(312.0 * 2.0 * 512.0 / 400.0)
	_put_center(img, _creature("whale", variant, false, false), Vector2(540, stage_y + 350), pic, pic)
	_put_center(img, _png(PHASE2 + "sparkle.png"), Vector2(540 + 250, stage_y + 120), 48, 48)
	_put_center(img, _png(PHASE2 + "sparkle.png"), Vector2(540 - 270, stage_y + 420), 32, 32)
	var cards: Array = [["clownfish", 3], ["whale", 9]]
	for c: int in cards.size():
		var sp: String = cards[c][0]
		var i: int = int(cards[c][1])
		var group: String = GROUP_OF_SIZE[i]
		var x: int = 212 + c * 360
		var y: int = stage_y + 700 + 60
		_put(img, _png(PHASE2 + "book_card_" + group + ".png"), Vector2i(x, y))
		var pic_c: int = roundi(float(BOOK_PIC_R[group]) * 2.0 * 512.0 / 400.0)
		_put_center(img, _creature(sp, variant, false, false), Vector2(x + 148, y + 118), pic_c, pic_c)
	_put(img, _nine(PHASE2 + "button_back.png", "button_back", 608, 136), Vector2i(236, 1728))
	return img


## My Aquarium's tank (phase2-design 2.1 / 3.2; export_phase2.gd _mock_aquarium without decor, tabs and cards).
func _mock_aquarium(variant: String) -> Image:
	var w: int = 1080
	var h: int = 1920
	var img: Image = _deep_water(w, h)
	_put(img, _png(PHASE2 + "title_ribbon.png"), Vector2i(40, 24))
	var tx: int = 64
	var ty: int = 168
	var th: int = 1076
	var tank: Image = Image.create_empty(TANK_W, th, false, Image.FORMAT_RGBA8)
	var back: Image = _png(PHASE2 + "tank_back_blue_lagoon.png")
	var crop: int = back.get_height() - th
	_put(tank, back.get_region(Rect2i(0, crop, TANK_W, th)), Vector2i.ZERO)
	_add(tank, _scaled(_png(PHASE2 + "tank_light.png"), 952, 600), Vector2i.ZERO)
	var water_h: float = th - SAND_PX
	for i: int in range(11):
		var radius: float = float(_radius.get(SPECIES[i], 10.0)) * TANK_W / 100.0 * RES_SCALE[i]
		var sprite: int = roundi(radius * 2.0 * 512.0 / 400.0)
		var c: Vector2 = Vector2(RES_START[i] * TANK_W / 100.0, RES_LANE[i] * water_h)
		_put_body(tank, _creature(SPECIES[i], variant, RES_DIR[i] < 0, false), c, sprite)
	_put(tank, _png(PHASE2 + "tank_front_left.png"), Vector2i(16, th - 16 - 420))
	_put(tank, _png(PHASE2 + "tank_front_right.png"), Vector2i(TANK_W - 16 - 260, th - 16 - 420))
	_round_clip(tank, 48)
	_put(img, tank, Vector2i(tx, ty))
	_put(img, _nine(PHASE2 + "tank_frame2.png", "tank_frame2", TANK_W, th), Vector2i(tx, ty))
	_put(img, _nine(PHASE2 + "button_back.png", "button_back", 952, 136), Vector2i(64, 1728))
	return img


## Draws src scaled to `side` so that the centre of its opaque rectangle lands on `center` (the body box rule).
func _put_body(dst: Image, src: Image, center: Vector2, side: int) -> void:
	var img: Image = _scaled(src, side, side)
	var used: Rect2i = img.get_used_rect()
	var pos: Vector2i = Vector2i(roundi(center.x - used.position.x - used.size.x * 0.5),
			roundi(center.y - used.position.y - used.size.y * 0.5))
	_put(dst, img, pos)


## Clears every pixel outside a rounded rectangle of radius r (the tank's glass).
func _round_clip(img: Image, r: int) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(w - r, 0), Vector2i(0, h - r), Vector2i(w - r, h - r)]:
		for y: int in range(corner.y, corner.y + r):
			for x: int in range(corner.x, corner.x + r):
				var cx: int = clampi(x, r, w - 1 - r)
				var cy: int = clampi(y, r, h - 1 - r)
				var dx: float = x - cx
				var dy: float = y - cy
				var d: float = sqrt(dx * dx + dy * dy)
				if d > r:
					img.set_pixel(x, y, Color(0, 0, 0, 0))
				elif d > r - 1.0:
					var c: Color = img.get_pixel(x, y)
					c.a *= r - d
					img.set_pixel(x, y, c)


# --------------------------------------------------------------------------------------------- helpers

func _nine(path: String, id: String, w: int, h: int) -> Image:
	var src: Image = _png(path)
	var m: Array = NINE[id]
	var sw: int = src.get_width()
	var sh: int = src.get_height()
	var sx: Array[int] = [0, int(m[0]), sw - int(m[2]), sw]
	var sy: Array[int] = [0, int(m[1]), sh - int(m[3]), sh]
	var dx: Array[int] = [0, int(m[0]), w - int(m[2]), w]
	var dy: Array[int] = [0, int(m[1]), h - int(m[3]), h]
	var dst: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for r: int in range(3):
		for c: int in range(3):
			var srect: Rect2i = Rect2i(sx[c], sy[r], sx[c + 1] - sx[c], sy[r + 1] - sy[r])
			var dsize: Vector2i = Vector2i(dx[c + 1] - dx[c], dy[r + 1] - dy[r])
			if srect.size.x <= 0 or srect.size.y <= 0 or dsize.x <= 0 or dsize.y <= 0:
				continue
			var piece: Image = src.get_region(srect)
			if piece.get_size() != dsize:
				piece.resize(dsize.x, dsize.y, Image.INTERPOLATE_BILINEAR)
			dst.blit_rect(piece, Rect2i(Vector2i.ZERO, dsize), Vector2i(dx[c], dy[r]))
	return dst


func _svg_file(rel: String, scale: float) -> Image:
	var key: String = "svg:" + rel + "@" + str(scale)
	if _cache.has(key):
		return (_cache[key] as Image).duplicate() as Image
	var img: Image = _svg_text(FileAccess.get_file_as_string(POOL + rel), scale, POOL + rel)
	_cache[key] = img
	return img.duplicate() as Image


func _svg_text(text: String, scale: float, label: String) -> Image:
	var img: Image = Image.new()
	if text.is_empty() or img.load_svg_from_string(text, scale) != OK:
		_error("cannot render %s" % label)
		img = Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	return img


func _png(path: String) -> Image:
	var key: String = "png:" + path
	if _cache.has(key):
		return (_cache[key] as Image).duplicate() as Image
	var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		_error("cannot read %s" % path)
		img = Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	_cache[key] = img
	return img.duplicate() as Image


## Multiplies every pixel by `tint` and its alpha by `alpha` (the engine's modulate).
func _tint(img: Image, tint: Color, alpha: float) -> void:
	if tint == Color.WHITE and is_equal_approx(alpha, 1.0):
		return
	for py: int in img.get_height():
		for px: int in img.get_width():
			var c: Color = img.get_pixel(px, py)
			if c.a > 0.0:
				img.set_pixel(px, py, Color(c.r * tint.r, c.g * tint.g, c.b * tint.b, c.a * alpha))


func _scaled(src: Image, w: int, h: int) -> Image:
	var img: Image = src.duplicate() as Image
	img.resize(maxi(w, 1), maxi(h, 1), Image.INTERPOLATE_LANCZOS)
	return img


func _put(canvas: Image, img: Image, at: Vector2i) -> void:
	canvas.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at)


func _put_center(dst: Image, src: Image, center: Vector2, w: int, h: int) -> void:
	var img: Image = _scaled(src, w, h)
	_put(dst, img, Vector2i(roundi(center.x - w * 0.5), roundi(center.y - h * 0.5)))


## Additive blend (the light layers): dst += src.rgb * src.a.
func _add(dst: Image, src: Image, pos: Vector2i) -> void:
	var dw: int = dst.get_width()
	var dh: int = dst.get_height()
	for y: int in range(src.get_height()):
		var dy: int = pos.y + y
		if dy < 0 or dy >= dh:
			continue
		for x: int in range(src.get_width()):
			var dx: int = pos.x + x
			if dx < 0 or dx >= dw:
				continue
			var s: Color = src.get_pixel(x, y)
			if s.a <= 0.0:
				continue
			var d: Color = dst.get_pixel(dx, dy)
			dst.set_pixel(dx, dy, Color(minf(d.r + s.r * s.a, 1.0), minf(d.g + s.g * s.a, 1.0),
					minf(d.b + s.b * s.a, 1.0), d.a))


func _gradient(canvas: Image, rect: Rect2i, top: Color, bottom: Color) -> void:
	for row: int in rect.size.y:
		var t: float = float(row) / float(maxi(rect.size.y - 1, 1))
		canvas.fill_rect(Rect2i(rect.position.x, rect.position.y + row, rect.size.x, 1), top.lerp(bottom, t))


func _hex(c: Color) -> String:
	return "#" + c.to_html(false).to_upper()


func _json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	_error("cannot parse %s" % path)
	return {}


func _save_png(img: Image, res_path: String) -> void:
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	var err: Error = img.save_png(abs_path)
	if err != OK:
		_error("cannot write %s (%s)" % [res_path, error_string(err)])
		return
	_written.append(res_path.trim_prefix("res://"))


func _write_report() -> void:
	var f: FileAccess = FileAccess.open(REVIEW_DIR + "preflight.txt", FileAccess.WRITE)
	if f == null:
		_error("cannot write preflight.txt")
		return
	f.store_string("\n".join(_lines) + "\n")
	f.close()


func _check(text: String, ok: bool) -> void:
	_lines.append("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_fails += 1


## A measured number that is reported but not a pass/fail gate.
func _info(text: String) -> void:
	_lines.append("  info %s" % text)


func _error(text: String) -> void:
	push_error("export_creatures_ai: " + text)
	_lines.append("  ERROR " + text)
	_errors += 1
