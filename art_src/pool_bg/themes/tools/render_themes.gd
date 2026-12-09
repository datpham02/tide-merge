extends SceneTree
## SOU-204 (M6-05b, pool theme scenes) task-local review renderer and preflight. Artwork production script
## (game-artist, kind 3): deterministic (no random numbers, no network, no time). It reads only SVG files under
## res://art_src/pool_bg/, res://assets/specials/*.svg, the creature and skin PNGs of res://assets/creatures/ and
## res://assets/skins/, and res://data/skins.json, and writes only into res://art_src/review/SOU-M6-05b/.
## Never loaded by the game (art_src/ has a .gdignore). It is a preview of the art, NOT the integration (M6-08 wires
## a theme into PoolBackground).
##
## Run from the repository root (the permission layer refuses it for game-artist; the Board runs it):
##   godot --headless --path . --script res://art_src/pool_bg/themes/tools/render_themes.gd
##
## Writes into art_src/review/SOU-M6-05b/:
##   mock_<theme>_<1920|2400|2640>.png   each theme at 1080 x H behind the skins.json preview pile (7 pieces, Buoy,
##                                       Pearl, Jellyfish), the limit line and the tide indicator (m6-design 13.1 item 3)
##   review_sheet.png                    1620 wide: row 1 standard / Twilight A / Emerald A at 0.5; row 2 Twilight B /
##                                       Emerald B / tier 5 Kelp Reef at 0.5; row 3 the six theme layers on grey;
##                                       row 4 the 64 px ladders (Classic, Candy Shore, Neon Reef) on the four P3
##                                       sample tones of standard, Twilight and Emerald
##   preflight.txt                       the measured P2, P3, P4, P5, P6, P9 numbers (m6-design 4.4)
## Exit code 1 on any read/write error or failed check (the images are written first).

const SRC: String = "res://art_src/pool_bg/"
const OUT: String = "res://art_src/review/SOU-M6-05b/"
const CREATURES: String = "res://assets/creatures/"
const SKINS: String = "res://assets/skins/"
const SPECIALS: String = "res://assets/specials/"
const DATA: String = "res://data/skins.json"

## The pool at the 1080 x 1920 base (scripts/game/pool_layout.gd, data/balance.json: 10 px per unit). The layout
## is width-limited on all three phone heights, so the pool keeps its size and its floor sits 60 px above the bottom.
const POOL_X: int = 40
const POOL_W: int = 1000
const POOL_H: int = 1500
const FLOOR_MARGIN: int = 60
const NEAR_BASE_Y: float = 1468.0
const CAUSTIC_TOP: int = 1180
const LIMIT_HEIGHT_PX: int = 1150   # limit_line_height 115 units
const SCREEN_BG: Color = Color("#BFE9FF")
const PANEL_BG: Color = Color("#7A8A99")
const LIMIT_RED: Color = Color("#FF5C5C")

## The preview frame of data/skins.json (art_src/mockups/game-screen.svg): walls x 70 and 1010, floor y 1820.
const MOCK_LEFT: float = 70.0
const MOCK_W: float = 940.0
const MOCK_FLOOR: float = 1820.0

const SPECIES: Array[String] = ["plankton", "shrimp", "crab", "clownfish", "puffer", "turtle", "octopus", "dolphin",
	"shark", "whale", "blue_whale"]
## Base colours (style sheet 7 and 27.3): Classic, Candy Shore, Neon Reef, in SPECIES order.
const BASES: Dictionary = {
	"classic": ["#9BE564", "#FF8A73", "#F0533A", "#FF9F1C", "#FFD23F", "#4CBB6C", "#9B5DE5", "#86C5F0", "#8E9AAF",
		"#6577D8", "#1E88E5"],
	"cs_candy_shore": ["#A0F59D", "#FFA8BB", "#F2886D", "#FFBC70", "#FFE97A", "#7ACCAA", "#B980D6", "#A1DAE6",
		"#AFB1CC", "#8189CC", "#56ACD8"],
	"cs_neon_reef": ["#A0F224", "#FF708D", "#FF4326", "#FF9900", "#FFE01A", "#21D94F", "#BE3DFF", "#40CFFF",
		"#969BD6", "#776BFF", "#1AA0FF"],
}
const SETS: Array[String] = ["classic", "cs_candy_shore", "cs_neon_reef"]

## The proposed swimmer placement of each theme for the mock (README): [name, x, y, scale, flip], pool-local centre.
## skins.json holds the swimmer ids; y and scale are this Task's proposal for the integration (PoolBackground keeps
## [name, y, scale] per scene).
const THEME_SWIMMERS: Dictionary = {
	"pt_twilight_reef": [["jellyfish", 760.0, 640.0, 0.9, false], ["ray", 260.0, 900.0, 0.7, true]],
	"pt_emerald_cove": [["fish_school", 700.0, 560.0, 0.8, false], ["turtle", 280.0, 880.0, 0.8, true]],
}

## P2 / P3 numbers (m6-design 4.4, data/balance.json group skins starting values).
const P2_FLOOR_LUM: float = 0.10
const P2_HUE_MIN: float = 135.0
const P2_HUE_MAX: float = 270.0
const P2_SAT_MIN: float = 0.12
const P2_LUM_MAX: float = 0.85
const P3_DE_MIN: float = 12.0
const FAR_OPACITY_MIN: float = 0.15
const FAR_OPACITY_MAX: float = 0.45
const SVG_KB_MAX: float = 60.0
const THEME_KB_MAX: float = 150.0

var _errors: int = 0
var _fails: int = 0
var _counting: bool = true
var _written: int = 0
var _cache: Dictionary = {}
var _report: PackedStringArray = []
var _data: Dictionary = {}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if typeof(parsed) != TYPE_DICTIONARY:
		_error("cannot parse %s" % DATA)
		quit(1)
		return
	_data = parsed
	var standard: Dictionary = _standard_scene()
	var kelp: Dictionary = _kelp_scene()
	var twilight: Dictionary = _theme_scene("pt_twilight_reef")
	var emerald: Dictionary = _theme_scene("pt_emerald_cove")
	var row1: Array[Image] = []
	var row2: Array[Image] = []
	for scene: Dictionary in [standard, twilight, emerald]:
		row1.append(_scaled(_mock(scene, 1920, str(scene["far"])), 0.5))
	row2.append(_scaled(_mock(twilight, 1920, "themes/candidates/twilight_far_b_spire_field.svg"), 0.5))
	row2.append(_scaled(_mock(emerald, 1920, "themes/candidates/emerald_far_b_grass_crests.svg"), 0.5))
	row2.append(_scaled(_mock(kelp, 1920, str(kelp["far"])), 0.5))
	for scene: Dictionary in [twilight, emerald]:
		for h: int in [1920, 2400, 2640]:
			_save(_mock(scene, h, str(scene["far"])), OUT + "mock_%s_%d.png" % [scene["id"], h])
	_sheet(row1, row2, [standard, twilight, emerald], [twilight, emerald])
	_report.append("")
	# The standard scene is measured for comparison only (INFO lines; M6-09 calibrates the thresholds on it).
	_counting = false
	_preflight(standard)
	_counting = true
	_preflight(twilight)
	_preflight(emerald)
	_report.append("RESULT: %d failed check(s), %d error(s), %d PNG written" % [_fails, _errors, _written])
	var f: FileAccess = FileAccess.open(OUT + "preflight.txt", FileAccess.WRITE)
	if f == null:
		_error("cannot write preflight.txt")
	else:
		f.store_string("\n".join(_report) + "\n")
		f.close()
	print("\n".join(_report))
	quit(1 if _errors > 0 or _fails > 0 else 0)


# ------------------------------------------------------------------------------------------------ data

## A scene: its layer files, near pieces [name, x, scale, flip], swimmers [name, x, y, scale, flip] and tints.
func _scene(id: String, dir: String, near: Array, swimmers: Array, near_tint: Color, sand_tint: Color,
		swim_tint: Color, swim_alpha: float, ray_tint: Color, ray_alpha: float, caustic_tint: Color,
		caustic_alpha: float) -> Dictionary:
	return {
		"id": id, "water": dir + "water.svg", "far": dir + "far.svg", "mid": dir + "mid.svg", "near": near,
		"swimmers": swimmers, "near_tint": near_tint, "sand_tint": sand_tint, "swim_tint": swim_tint,
		"swim_alpha": swim_alpha, "ray_tint": ray_tint, "ray_alpha": ray_alpha, "caustic_tint": caustic_tint,
		"caustic_alpha": caustic_alpha,
	}


## Classic = the standard scene, copied from SOU-193's render_review.gd and style sheet 25.6.
func _standard_scene() -> Dictionary:
	return _scene("standard", "standard/",
		[["seaweed_tall", 36.0, 0.62, false], ["coral_fan", 100.0, 0.5, false], ["seaweed_short", 152.0, 0.7, false],
		["grass_tuft", 250.0, 0.6, false], ["grass_tuft", 740.0, 0.5, true], ["seaweed_short", 836.0, 0.6, true],
		["coral_branch", 900.0, 0.55, false], ["seaweed_tall", 964.0, 0.7, true]],
		[["fish_school", 720.0, 520.0, 0.8, false], ["ray", 230.0, 820.0, 0.7, true], ["whale", 560.0, 1010.0, 0.7, false]],
		Color.WHITE, Color.WHITE, Color("#0B3D7E"), 0.16, Color.WHITE, 1.0, Color.WHITE, 0.35)


## Tier 5 Kelp Reef, for the "Emerald Cove must look different" comparison (m6-design 4.4).
func _kelp_scene() -> Dictionary:
	return _scene("t5_kelp_reef", "tiers/5_kelp_reef/",
		[["kelp_ribbon", 40.0, 0.8, false], ["kelp_ribbon", 110.0, 0.6, true], ["seaweed_short", 180.0, 0.5, false],
		["grass_tuft", 820.0, 0.5, false], ["kelp_ribbon", 890.0, 0.6, false], ["kelp_ribbon", 960.0, 0.85, true]],
		[["fish_school", 640.0, 560.0, 0.8, false], ["turtle", 360.0, 900.0, 0.8, true]],
		Color.WHITE, Color("#E0F0D8"), Color("#1F5F50"), 0.18, Color("#F2FFE0"), 0.6, Color("#F2FFE0"), 0.3)


## A theme from data/skins.json: its scene row (tints, near placement) and the swimmer placement proposal.
func _theme_scene(id: String) -> Dictionary:
	var row: Dictionary = {}
	for item: Dictionary in _data.get("items", []):
		if str(item.get("id", "")) == id:
			row = item.get("scene", {})
	if row.is_empty():
		_error("no scene row for %s in skins.json" % id)
		return _standard_scene()
	var tint: Dictionary = row["tint"]
	var near: Array = []
	for n: Dictionary in row["near"]:
		near.append([str(n["piece"]), float(n["x"]), float(n["scale"]), bool(n["flip"])])
	var swim: Array = tint["swimmers"]
	var rays: Array = tint["rays"]
	var caus: Array = tint["caustics"]
	return _scene(id, "themes/" + id + "/", near, THEME_SWIMMERS[id], Color(str(tint["near"])),
		Color(str(tint["sand"])), Color(str(swim[0])), float(swim[1]), Color(str(rays[0])), float(rays[1]),
		Color(str(caus[0])), float(caus[1]))


# ---------------------------------------------------------------------------------------------- layers

## Layers 1-8 of style sheet 25.2 (water, far, swimmers, rays, mid, sand, caustics, near) in pool-local pixels.
func _layers(scene: Dictionary, far_file: String) -> Image:
	var img: Image = _svg_file(str(scene["water"]), 1.0)
	_put(img, _svg_file(far_file, 1.0), Vector2i.ZERO)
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
		_put(img, plant, Vector2i(int(round(float(n[1]) - plant.get_width() * 0.5)), int(round(NEAR_BASE_Y - plant.get_height()))))
	return img


## Caustics tiled over the lower water and the sand (pool-local y 1180..1500), faded in over 140 px, tinted.
func _caustic_band(tint: Color, alpha: float) -> Image:
	var h: int = POOL_H - CAUSTIC_TOP
	var band: Image = Image.create(POOL_W, h, false, Image.FORMAT_RGBA8)
	band.fill(Color(0, 0, 0, 0))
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


# ------------------------------------------------------------------------------------------------ mock

## A phone screen 1080 x h: the scene's layers, the skins.json preview pile (Classic pieces and the three
## specials), the frame, the limit line at limit_line_height and the tide indicator (limit_line_view.gd).
func _mock(scene: Dictionary, h: int, far_file: String) -> Image:
	var canvas: Image = Image.create(1080, h, false, Image.FORMAT_RGBA8)
	canvas.fill(SCREEN_BG)
	var floor_y: int = h - FLOOR_MARGIN
	var pool: Vector2i = Vector2i(POOL_X, floor_y - POOL_H)
	_put(canvas, _layers(scene, far_file), pool)
	var k: float = float(POOL_W) / MOCK_W
	var preview: Dictionary = {}
	for cat: Dictionary in _data.get("categories", []):
		if str(cat.get("id", "")) == "pool_theme":
			preview = cat.get("preview", {})
	for p: Dictionary in preview.get("pieces", []):
		var at: Vector2 = Vector2(POOL_X + (float(p["x"]) - MOCK_LEFT) * k, floor_y - (MOCK_FLOOR - float(p["y"])) * k)
		_piece(canvas, str(p["id"]), "classic", 2.0 * float(p["r"]) * k, at)
	for s: Dictionary in preview.get("specials", []):
		var at: Vector2 = Vector2(POOL_X + (float(s["x"]) - MOCK_LEFT) * k, floor_y - (MOCK_FLOOR - float(s["y"])) * k)
		_special(canvas, str(s["id"]), 2.0 * float(s["r"]) * k, at)
	_put(canvas, _svg_file("shared/frame.svg", 1.0), pool + Vector2i(-44, -12))
	var line_y: int = floor_y - LIMIT_HEIGHT_PX
	var x: int = POOL_X
	while x < POOL_X + POOL_W:
		canvas.fill_rect(Rect2i(x, line_y - 2, mini(18, POOL_X + POOL_W - x), 4), LIMIT_RED)
		x += 36
	_indicator(canvas, Vector2(POOL_X + POOL_W - 12 - 25, line_y - 25 - 12), 25.0, 0.35)
	return canvas


## The tide indicator of limit_line_view.gd: a ring at 50 %, a 6 px arc for the phase, an up arrow (rising).
func _indicator(canvas: Image, centre: Vector2, r: float, phase: float) -> void:
	for py: int in range(int(centre.y - r - 4), int(centre.y + r + 5)):
		for px: int in range(int(centre.x - r - 4), int(centre.x + r + 5)):
			var d: Vector2 = Vector2(px + 0.5, py + 0.5) - centre
			var dist: float = d.length()
			var ang: float = fposmod(atan2(d.y, d.x) + PI * 0.5, TAU)
			if absf(dist - r) <= 3.0 and ang <= TAU * phase:
				canvas.set_pixel(px, py, LIMIT_RED)
			elif absf(dist - r) <= 1.5:
				canvas.set_pixel(px, py, canvas.get_pixel(px, py).blend(Color(LIMIT_RED, 0.5)))
	var tip: Vector2 = centre + Vector2(0, -r * 0.5)
	_line(canvas, centre + Vector2(0, r * 0.5), tip)
	_line(canvas, tip, tip + Vector2(-r * 0.3, r * 0.3))
	_line(canvas, tip, tip + Vector2(r * 0.3, r * 0.3))


func _line(canvas: Image, a: Vector2, b: Vector2) -> void:
	var steps: int = int(ceil(a.distance_to(b))) + 1
	for i: int in steps:
		var p: Vector2 = a.lerp(b, float(i) / float(maxi(steps - 1, 1)))
		canvas.fill_rect(Rect2i(int(p.x) - 1, int(p.y) - 1, 3, 3), LIMIT_RED)


## A creature as the engine draws it (bubble_back, base, bubble_front, eyes_open), centred, at the collider
## diameter in px (sprite = 512 x collider / 400, style sheet 8). `set_id` "classic" or a skin folder.
func _piece(canvas: Image, species: String, set_id: String, collider_px: float, centre: Vector2) -> void:
	var size: int = int(round(512.0 * collider_px / 400.0))
	for layer: String in ["bubble_back", "base", "bubble_front", "eyes_open"]:
		var path: String = CREATURES + species + "_" + layer + ".png"
		if layer == "base" and set_id != "classic":
			path = SKINS + set_id + "/" + species + "_base.png"
		var img: Image = _png(path)
		if img == null:
			return
		img.resize(size, size, Image.INTERPOLATE_LANCZOS)
		_put(canvas, img, Vector2i(int(round(centre.x)) - size / 2, int(round(centre.y)) - size / 2))


## A special (512 canvas, collider r 200 at the centre, style sheet 19.3), unchanged in every skin (I5).
func _special(canvas: Image, id: String, collider_px: float, centre: Vector2) -> void:
	var text: String = FileAccess.get_file_as_string(SPECIALS + id + ".svg")
	var img: Image = Image.new()
	var scale: float = collider_px / 400.0
	if text.is_empty() or img.load_svg_from_string(text, scale) != OK:
		_error("cannot render special %s" % id)
		return
	img.convert(Image.FORMAT_RGBA8)
	_put(canvas, img, Vector2i(int(round(centre.x)) - img.get_width() / 2, int(round(centre.y)) - img.get_height() / 2))


# ----------------------------------------------------------------------------------------------- sheet

func _sheet(row1: Array[Image], row2: Array[Image], ladder_scenes: Array, themes: Array) -> void:
	var w: int = 1620
	var canvas: Image = Image.create(w, 4000, false, Image.FORMAT_RGBA8)
	canvas.fill(Color("#FBEFD5"))
	for i: int in row1.size():
		_put(canvas, row1[i], Vector2i(i * 540, 0))
	for i: int in row2.size():
		_put(canvas, row2[i], Vector2i(i * 540, 960))
	# Row 3: water, far, mid of each theme at 0.27 on grey.
	var y: int = 1920
	var panel: int = 0
	for scene: Dictionary in themes:
		for key: String in ["water", "far", "mid"]:
			var px: int = panel * 270
			canvas.fill_rect(Rect2i(px + 2, y + 2, 266, 476), PANEL_BG)
			var img: Image = _svg_file(str(scene[key]), 0.27)
			_put(canvas, img, Vector2i(px + 135 - img.get_width() / 2, y + 240 - img.get_height() / 2))
			panel += 1
	y += 480
	# Row 4: per scene, 3 sets x 2 rows; each row = two bands of 792 px (top | 40 %, then y 1150 | floor), the 11
	# creatures at a 64 px collider on each band.
	for scene: Dictionary in ladder_scenes:
		var water: Image = _svg_file(str(scene["water"]), 1.0)
		var tones: Array[Color] = []
		for sy: int in [0, 600, 1150, 1499]:
			tones.append(water.get_pixel(500, sy))
		y += 20
		for set_id: String in SETS:
			for pair: int in 2:
				for half: int in 2:
					var bx: int = 18 + half * 792
					canvas.fill_rect(Rect2i(bx, y, 792, 80), tones[pair * 2 + half])
					for c: int in SPECIES.size():
						_piece(canvas, SPECIES[c], set_id, 64.0, Vector2(bx + 36 + c * 72, y + 40))
				y += 80
	canvas.crop(w, y + 20)
	_save(canvas, OUT + "review_sheet.png")


# ------------------------------------------------------------------------------------------- preflight

func _preflight(scene: Dictionary) -> void:
	var id: String = str(scene["id"])
	_report.append("== %s ==" % id)
	# P2: the composite of water, far and mid over the play area (x 200..800, y 0..1150), every 5 px.
	var comp: Image = _svg_file(str(scene["water"]), 1.0)
	_put(comp, _svg_file(str(scene["far"]), 1.0), Vector2i.ZERO)
	_put(comp, _svg_file(str(scene["mid"]), 1.0), Vector2i.ZERO)
	var lum_min: float = 9.0
	var lum_max: float = -1.0
	var at_min: Vector2i = Vector2i.ZERO
	var hue_min: float = 999.0
	var hue_max: float = -1.0
	for py: int in range(0, 1151, 5):
		for px: int in range(200, 801, 5):
			var c: Color = comp.get_pixel(px, py)
			var lum: float = _lum(c)
			if lum < lum_min:
				lum_min = lum
				at_min = Vector2i(px, py)
			lum_max = maxf(lum_max, lum)
			if c.s >= P2_SAT_MIN:
				hue_min = minf(hue_min, c.h * 360.0)
				hue_max = maxf(hue_max, c.h * 360.0)
	_check("P2 play-area luminance min %.3f at %s (>= %.2f)" % [lum_min, at_min, P2_FLOOR_LUM], lum_min >= P2_FLOOR_LUM)
	_check("P2 play-area luminance max %.3f (<= %.2f)" % [lum_max, P2_LUM_MAX], lum_max <= P2_LUM_MAX)
	_check("P2 play-area hue %.1f..%.1f where s >= %.2f (%.0f..%.0f)" % [hue_min, hue_max, P2_SAT_MIN, P2_HUE_MIN, P2_HUE_MAX],
		hue_min >= P2_HUE_MIN and hue_max <= P2_HUE_MAX)
	# P3: the water layer at x 500 at the top, the 40 % stop, y 1150 and the floor, against the 33 bases.
	var water: Image = _svg_file(str(scene["water"]), 1.0)
	var names: Array[String] = ["top", "40%", "y1150", "floor"]
	var ys: Array[int] = [0, 600, 1150, 1499]
	for k: int in 4:
		var wc: Color = water.get_pixel(500, ys[k])
		var best: float = 999.0
		var who: String = ""
		for set_id: String in SETS:
			var list: Array = BASES[set_id]
			for c: int in list.size():
				var de: float = _lab(wc).distance_to(_lab(Color(str(list[c]))))
				if de < best:
					best = de
					who = "%s %s %s" % [set_id, SPECIES[c], list[c]]
		_check("P3 %s #%s luminance %.3f: min dE %.1f (%s) (>= %.0f)" % [names[k], wc.to_html(false).to_upper(),
			_lum(wc), best, who, P3_DE_MIN], best >= P3_DE_MIN)
	# P4: red / orange / pink pixels in the limit-line band (pool-local y 200..500, the lowest to the highest tide),
	# on the theme as composed (layers 1-8 with the tinted shared art).
	var layers: Image = _layers(scene, str(scene["far"]))
	var warm: int = 0
	for py: int in range(200, 501):
		for px: int in POOL_W:
			var c: Color = layers.get_pixel(px, py)
			var hue: float = c.h * 360.0
			if c.s >= 0.25 and (hue <= 45.0 or hue >= 300.0):
				warm += 1
	_check("P4 warm (red/orange/pink) pixels in the tide band y 200..500: %d (0)" % warm, warm == 0)
	# P5, P9: navy, far opacities, file sizes.
	var total_kb: float = 0.0
	var re: RegEx = RegEx.create_from_string("(?:fill|stroke)-opacity=\"([0-9.]+)\"")
	for key: String in ["water", "far", "mid"]:
		var path: String = SRC + str(scene[key])
		var text: String = FileAccess.get_file_as_string(path)
		var kb: float = text.to_utf8_buffer().size() / 1024.0
		total_kb += kb
		_check("P5 %s.svg has no navy #2B2D42" % key, not text.to_upper().contains("#2B2D42"))
		_check("P9 %s.svg %.1f KB (<= %.0f)" % [key, kb, SVG_KB_MAX], kb <= SVG_KB_MAX)
		if key == "far":
			var lo: float = 9.0
			var hi: float = -1.0
			for m: RegExMatch in re.search_all(text):
				lo = minf(lo, float(m.get_string(1)))
				hi = maxf(hi, float(m.get_string(1)))
			_check("P5 far opacities %.2f..%.2f (%.2f..%.2f)" % [lo, hi, FAR_OPACITY_MIN, FAR_OPACITY_MAX],
				lo >= FAR_OPACITY_MIN and hi <= FAR_OPACITY_MAX)
	_check("P9 theme total %.1f KB (<= %.0f)" % [total_kb, THEME_KB_MAX], total_kb <= THEME_KB_MAX)
	# P6 / style sheet 25.1 heights: far nothing above y 900 in x 200..800; mid tops (walls >= 1284, middle
	# x 330..680 >= 1410).
	var far: Image = _svg_file(str(scene["far"]), 1.0)
	var far_top: int = _top(far, 200, 801)
	_check("25.1 far top in x 200..800: y %d (>= 900)" % far_top, far_top >= 900)
	var mid: Image = _svg_file(str(scene["mid"]), 1.0)
	var wall_top: int = mini(_top(mid, 0, 330), _top(mid, 681, 1000))
	var middle_top: int = _top(mid, 330, 681)
	_check("P6 mid top at the walls: y %d (>= 1284)" % wall_top, wall_top >= 1284)
	_check("P6 mid top in x 330..680: y %d (>= 1410)" % middle_top, middle_top >= 1410)
	# P5 near plants and swimmers.
	var near_ok: bool = scene["near"].size() <= 8
	for n: Array in scene["near"]:
		if float(n[1]) > 260.0 and float(n[1]) < 740.0:
			near_ok = false
	_check("P5 near plants: %d, none with x in 260..740" % scene["near"].size(), near_ok)
	var sa: float = float(scene["swim_alpha"])
	_check("P5 swimmers: %d kinds, alpha %.2f (0.14..0.28)" % [scene["swimmers"].size(), sa],
		scene["swimmers"].size() >= 1 and sa >= 0.14 and sa <= 0.28)
	_report.append("")


## The first row from the top with alpha > 0.02 in columns [x0, x1).
func _top(img: Image, x0: int, x1: int) -> int:
	for py: int in img.get_height():
		for px: int in range(x0, mini(x1, img.get_width())):
			if img.get_pixel(px, py).a > 0.02:
				return py
	return img.get_height()


func _check(text: String, ok: bool) -> void:
	if not _counting:
		_report.append(("INFO  pass  " if ok else "INFO  below ") + text)
		return
	_report.append(("PASS  " if ok else "FAIL  ") + text)
	if not ok:
		_fails += 1


## WCAG relative luminance.
func _lum(c: Color) -> float:
	var l: Color = c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


## CIE L*a*b* (D65) for CIE76 dE.
func _lab(c: Color) -> Vector3:
	var l: Color = c.srgb_to_linear()
	var x: float = (0.4124 * l.r + 0.3576 * l.g + 0.1805 * l.b) / 0.95047
	var y: float = 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
	var z: float = (0.0193 * l.r + 0.1192 * l.g + 0.9505 * l.b) / 1.08883
	var fx: float = _f(x)
	var fy: float = _f(y)
	var fz: float = _f(z)
	return Vector3(116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


func _f(t: float) -> float:
	return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0


# --------------------------------------------------------------------------------------------- helpers

func _svg_file(rel: String, scale: float) -> Image:
	var key: String = rel + "@" + str(scale)
	if _cache.has(key):
		var cached: Image = _cache[key]
		return cached.duplicate() as Image
	var text: String = FileAccess.get_file_as_string(SRC + rel)
	var img: Image = Image.new()
	if text.is_empty() or img.load_svg_from_string(text, scale) != OK:
		_error("cannot render %s" % (SRC + rel))
		img = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	_cache[key] = img
	return img.duplicate() as Image


func _png(path: String) -> Image:
	if _cache.has(path):
		var cached: Image = _cache[path]
		return cached.duplicate() as Image
	var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		_error("cannot read %s" % path)
		return null
	img.convert(Image.FORMAT_RGBA8)
	_cache[path] = img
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


func _scaled(img: Image, k: float) -> Image:
	var out: Image = img.duplicate() as Image
	out.resize(int(round(img.get_width() * k)), int(round(img.get_height() * k)), Image.INTERPOLATE_LANCZOS)
	return out


func _put(canvas: Image, img: Image, at: Vector2i) -> void:
	canvas.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at)


func _save(img: Image, res_path: String) -> void:
	var err: Error = img.save_png(ProjectSettings.globalize_path(res_path))
	if err != OK:
		_error("cannot write %s (%s)" % [res_path, error_string(err)])
		return
	_written += 1


func _error(text: String) -> void:
	push_error("render_themes: " + text)
	_errors += 1
