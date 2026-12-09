extends SceneTree
## SOU-193 (living pool background) task-local review renderer. Artwork production script (game-artist, kind 3):
## deterministic (no random numbers, no network, no time), reads only SVG files under res://art_src/pool_bg/ and
## creature PNGs of res://assets/creatures/, and writes PNG files only into res://art_src/pool_bg/review/.
## Never loaded by the game (art_src/ has a .gdignore). It is a preview of the art, NOT the integration: the
## integration Task animates and wires the layers in the engine (style sheet 25).
##
## Run from the repository root (the permission layer refuses it for game-artist; the Board runs it):
##   godot --headless --path . --script res://art_src/pool_bg/tools/render_review.gd
##
## Writes:
##   art_src/pool_bg/review/scene_<id>_1080.png   9 scenes at 1080 x 1920 (standard + 8 tiers) behind real pieces
##   art_src/pool_bg/review/scene_standard_far_b_1080.png   the standard scene with the L1 candidate B far layer
##   art_src/pool_bg/review/review_sheet.png      the 9 scenes at 0.5, candidate B, the layer breakdown, the near
##                                                pieces and swimmers at 1:1 and the caustics tile 2 x 2
## Exit code 1 on any error.

const SRC: String = "res://art_src/pool_bg/"
const OUT: String = "res://art_src/pool_bg/review/"
const CREATURES: String = "res://assets/creatures/"

## The pool at the 1080 x 1920 base (scripts/game/pool_layout.gd with data/balance.json: 10 px per unit).
const POOL: Vector2i = Vector2i(40, 360)
const POOL_W: int = 1000
const POOL_H: int = 1500
const NEAR_BASE_Y: float = 1468.0
const CAUSTIC_TOP: int = 1180
const SCREEN_BG: Color = Color("#BFE9FF")
const PANEL_BG: Color = Color("#7A8A99")

## Real pieces drawn over every scene: species, collider px (style sheet 8), centre in screen px.
const PIECES: Array = [
	["blue_whale", 440, Vector2(270, 1640)],
	["dolphin", 256, Vector2(912, 1732)],
	["puffer", 136, Vector2(560, 1792)],
	["clownfish", 108, Vector2(560, 1670)],
	["turtle", 170, Vector2(300, 1260)],
	["shark", 310, Vector2(730, 1190)],
	["shrimp", 64, Vector2(380, 900)],
	["crab", 84, Vector2(540, 560)],
]

var _errors: int = 0
var _written: int = 0
var _cache: Dictionary = {}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var scenes: Array = _scenes()
	var small: Array[Image] = []
	for scene: Dictionary in scenes:
		var img: Image = _scene(scene, str(scene["far"]))
		_save(img, OUT + "scene_" + str(scene["id"]) + "_1080.png")
		small.append(_scaled(img, 0.5))
	var cand: Image = _scene(scenes[0], "candidates/standard_far_b_dunes.svg")
	_save(cand, OUT + "scene_standard_far_b_1080.png")
	_sheet(small, _scaled(cand, 0.5), scenes[0])
	print("render_review: %d PNG written, %d error(s)" % [_written, _errors])
	quit(1 if _errors > 0 else 0)


# ------------------------------------------------------------------------------------------------ data

## One entry per scene: the layer files, the near pieces [name, x, scale, flip], the swimmers
## [name, x, y, scale, flip] (pool-local centre) and the engine tints of style sheet 25.6.
func _scenes() -> Array:
	var list: Array = []
	list.append(_entry("standard", "standard/",
		[["seaweed_tall", 36.0, 0.62, false], ["coral_fan", 100.0, 0.5, false], ["seaweed_short", 152.0, 0.7, false],
		["grass_tuft", 250.0, 0.6, false], ["grass_tuft", 740.0, 0.5, true], ["seaweed_short", 836.0, 0.6, true],
		["coral_branch", 900.0, 0.55, false], ["seaweed_tall", 964.0, 0.7, true]],
		[["fish_school", 720.0, 520.0, 0.8, false], ["ray", 230.0, 820.0, 0.7, true], ["whale", 560.0, 1010.0, 0.7, false]],
		Color.WHITE, Color.WHITE, Color("#0B3D7E"), 0.16, Color.WHITE, 1.0, Color.WHITE, 0.35))
	list.append(_entry("t1_shallows", "tiers/1_shallows/",
		[["grass_tuft", 60.0, 0.7, false], ["seaweed_short", 130.0, 0.6, false], ["coral_fan", 880.0, 0.5, false],
		["grass_tuft", 950.0, 0.6, true]],
		[["fish_school", 720.0, 520.0, 0.8, false], ["turtle", 230.0, 860.0, 0.8, true]],
		Color.WHITE, Color.WHITE, Color("#1A6FA8"), 0.16, Color.WHITE, 1.0, Color.WHITE, 0.45))
	list.append(_entry("t2_sandbar", "tiers/2_sandbar/",
		[["grass_tuft", 50.0, 0.7, false], ["grass_tuft", 120.0, 0.5, true], ["grass_tuft", 870.0, 0.55, false],
		["seaweed_short", 940.0, 0.65, true]],
		[["fish_school", 300.0, 600.0, 0.8, true], ["ray", 700.0, 900.0, 0.7, false]],
		Color.WHITE, Color.WHITE, Color("#2A7F94"), 0.16, Color("#FFF6E0"), 0.9, Color.WHITE, 0.45))
	list.append(_entry("t3_tide_pools", "tiers/3_tide_pools/",
		[["coral_fan", 70.0, 0.5, false], ["tube_sponge", 150.0, 0.5, false], ["coral_branch", 870.0, 0.5, false],
		["seaweed_short", 950.0, 0.6, true]],
		[["fish_school", 720.0, 560.0, 0.8, false], ["jellyfish", 220.0, 800.0, 0.8, false]],
		Color.WHITE, Color("#E8F0F0"), Color("#1F5F80"), 0.16, Color.WHITE, 0.8, Color.WHITE, 0.4))
	list.append(_entry("t4_open_water", "tiers/4_open_water/",
		[["seaweed_tall", 40.0, 0.55, false], ["grass_tuft", 960.0, 0.55, true]],
		[["whale", 520.0, 760.0, 1.0, false], ["ray", 250.0, 1040.0, 0.7, true], ["fish_school", 780.0, 460.0, 0.7, false]],
		Color.WHITE, Color("#E0ECF4"), Color("#0B4E97"), 0.2, Color.WHITE, 0.8, Color.WHITE, 0.3))
	list.append(_entry("t5_kelp_reef", "tiers/5_kelp_reef/",
		[["kelp_ribbon", 40.0, 0.8, false], ["kelp_ribbon", 110.0, 0.6, true], ["seaweed_short", 180.0, 0.5, false],
		["grass_tuft", 820.0, 0.5, false], ["kelp_ribbon", 890.0, 0.6, false], ["kelp_ribbon", 960.0, 0.85, true]],
		[["fish_school", 640.0, 560.0, 0.8, false], ["turtle", 360.0, 900.0, 0.8, true]],
		Color.WHITE, Color("#E0F0D8"), Color("#1F5F50"), 0.18, Color("#F2FFE0"), 0.6, Color("#F2FFE0"), 0.3))
	list.append(_entry("t6_the_deep", "tiers/6_the_deep/",
		[["glow_anemone", 70.0, 0.6, false], ["tube_sponge", 150.0, 0.45, false], ["seaweed_short", 850.0, 0.5, true],
		["glow_anemone", 920.0, 0.7, true]],
		[["jellyfish", 760.0, 640.0, 0.9, false], ["whale", 400.0, 980.0, 0.8, true]],
		Color("#8FB0D8"), Color("#8FA8CC"), Color("#6FE3EF"), 0.22, Color("#9FD8FF"), 0.3, Color("#6FE3EF"), 0.12))
	list.append(_entry("t7_storm_shelf", "tiers/7_storm_shelf/",
		[["seaweed_tall", 40.0, 0.6, false], ["grass_tuft", 120.0, 0.6, false], ["grass_tuft", 880.0, 0.55, false],
		["seaweed_tall", 960.0, 0.65, true]],
		[["fish_school", 640.0, 700.0, 0.7, false], ["ray", 300.0, 960.0, 0.6, false]],
		Color("#B8C8CC"), Color("#B0BCC0"), Color("#1E3F5C"), 0.2, Color("#D8E4EA"), 0.15, Color.WHITE, 0.1))
	list.append(_entry("t8_abyss_gate", "tiers/8_abyss_gate/",
		[["glow_anemone", 60.0, 0.7, false], ["glow_anemone", 150.0, 0.5, true], ["coral_branch", 860.0, 0.45, false],
		["glow_anemone", 940.0, 0.7, true]],
		[["jellyfish", 760.0, 640.0, 0.9, false], ["jellyfish", 240.0, 900.0, 0.7, false], ["whale", 520.0, 1060.0, 0.6, true]],
		Color("#7F90C8"), Color("#7F8EC0"), Color("#8FD8FF"), 0.24, Color.WHITE, 0.0, Color("#B48CFF"), 0.1))
	return list


func _entry(id: String, dir: String, near: Array, swimmers: Array, near_tint: Color, sand_tint: Color,
		swim_tint: Color, swim_alpha: float, ray_tint: Color, ray_alpha: float, caustic_tint: Color,
		caustic_alpha: float) -> Dictionary:
	return {
		"id": id, "water": dir + "water.svg", "far": dir + "far.svg", "mid": dir + "mid.svg",
		"near": near, "swimmers": swimmers, "near_tint": near_tint, "sand_tint": sand_tint,
		"swim_tint": swim_tint, "swim_alpha": swim_alpha, "ray_tint": ray_tint, "ray_alpha": ray_alpha,
		"caustic_tint": caustic_tint, "caustic_alpha": caustic_alpha,
	}


# ----------------------------------------------------------------------------------------------- scene

## The draw order of style sheet 25.2: water, far, swimmers, rays, mid, sand, caustics, near, pieces, frame.
func _scene(scene: Dictionary, far_file: String) -> Image:
	var canvas: Image = Image.create(1080, 1920, false, Image.FORMAT_RGBA8)
	canvas.fill(SCREEN_BG)
	_put(canvas, _svg_file(str(scene["water"]), 1.0), POOL)
	_put(canvas, _svg_file(far_file, 1.0), POOL)
	for s: Array in scene["swimmers"]:
		var img: Image = _svg_file("swimmers/" + str(s[0]) + ".svg", float(s[3]))
		if bool(s[4]):
			img.flip_x()
		_tint(img, scene["swim_tint"], float(scene["swim_alpha"]))
		_put(canvas, img, POOL + Vector2i(int(float(s[1])) - img.get_width() / 2, int(float(s[2])) - img.get_height() / 2))
	if float(scene["ray_alpha"]) > 0.0:
		var rays: Image = _svg_file("light/sun_rays.svg", 1.0).get_region(Rect2i(0, 0, POOL_W, POOL_H))
		_tint(rays, scene["ray_tint"], float(scene["ray_alpha"]))
		_put(canvas, rays, POOL)
	_put(canvas, _svg_file(str(scene["mid"]), 1.0), POOL)
	var sand: Image = _svg_file("shared/sand.svg", 1.0)
	_tint(sand, scene["sand_tint"], 1.0)
	_put(canvas, sand, POOL + Vector2i(0, POOL_H - sand.get_height()))
	_put(canvas, _caustic_band(scene["caustic_tint"], float(scene["caustic_alpha"])), POOL + Vector2i(0, CAUSTIC_TOP))
	for n: Array in scene["near"]:
		var name: String = str(n[0])
		var k: float = float(n[2])
		var img: Image = _svg_file("near/" + name + ".svg", k)
		if bool(n[3]):
			img.flip_x()
		if name != "glow_anemone":
			_tint(img, scene["near_tint"], 1.0)
		var at: Vector2 = Vector2(float(n[1]) - img.get_width() * 0.5, NEAR_BASE_Y - img.get_height())
		_put(canvas, img, POOL + Vector2i(int(round(at.x)), int(round(at.y))))
	for p: Array in PIECES:
		_piece(canvas, str(p[0]), float(int(p[1])), p[2])
	_put(canvas, _svg_file("shared/frame.svg", 1.0), POOL + Vector2i(-44, -12))
	return canvas


## Caustics tiled 2 x 1 over the lower water and the sand (pool-local y 1180..1500), faded in over the top
## 140 px, tinted and at the tier alpha: what the integration shader does, without the motion.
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


## Draws a creature as the engine does (bubble_back, base, bubble_front, eyes_open), centred, at the given
## collider diameter in px (sprite = 512 x collider / 400, style sheet 8).
func _piece(canvas: Image, species: String, collider_px: float, centre: Vector2) -> void:
	var size: int = int(round(512.0 * collider_px / 400.0))
	for layer: String in ["bubble_back", "base", "bubble_front", "eyes_open"]:
		var path: String = CREATURES + species + "_" + layer + ".png"
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
		if img == null or img.is_empty():
			push_error("render_review: cannot read %s" % path)
			_errors += 1
			return
		img.convert(Image.FORMAT_RGBA8)
		img.resize(size, size, Image.INTERPOLATE_LANCZOS)
		_put(canvas, img, Vector2i(int(round(centre.x)) - size / 2, int(round(centre.y)) - size / 2))


# ----------------------------------------------------------------------------------------------- sheet

## Rows 1-3: the 9 scenes at 0.5 (standard, then tiers 1-8, left to right, top to bottom). Row 4: the standard
## scene with candidate B, then the layer breakdown of the standard scene on grey at about 0.27 (water, far A,
## the 5 swimmers white, rays, mid, sand + caustics, near pieces as placed, frame). Row 5: the near pieces at 1:1
## and the swimmers at 1:1 (standard tint) on the standard floor water, the caustics tile 2 x 2 at 0.5 and the
## rays at 0.25 on the standard water. Sheet 1620 x 5100.
func _sheet(small: Array[Image], cand: Image, std: Dictionary) -> void:
	var w: int = 1620
	var canvas: Image = Image.create(w, 5100, false, Image.FORMAT_RGBA8)
	canvas.fill(Color("#FBEFD5"))
	for i: int in small.size():
		_put(canvas, small[i], Vector2i((i % 3) * 540, (i / 3) * 960))
	var y: int = 2880
	_put(canvas, cand, Vector2i(0, y))
	var panels: Array[Image] = []
	panels.append(_svg_file(str(std["water"]), 0.27))
	panels.append(_svg_file(str(std["far"]), 0.27))
	var swim: Image = Image.create(270, 405, false, Image.FORMAT_RGBA8)
	swim.fill(Color(0, 0, 0, 0))
	var sy: int = 20
	for name: String in ["fish_school", "turtle", "jellyfish", "ray", "whale"]:
		var img: Image = _svg_file("swimmers/" + name + ".svg", 0.5)
		_put(swim, img, Vector2i(135 - img.get_width() / 2, sy))
		sy += img.get_height() + 14
	panels.append(swim)
	panels.append(_svg_file("light/sun_rays.svg", 0.27))
	panels.append(_svg_file(str(std["mid"]), 0.27))
	var floor_panel: Image = Image.create(270, 405, false, Image.FORMAT_RGBA8)
	floor_panel.fill(Color(0, 0, 0, 0))
	var sand: Image = _svg_file("shared/sand.svg", 0.27)
	_put(floor_panel, sand, Vector2i(0, 405 - sand.get_height()))
	var tile: Image = _svg_file("light/caustics.svg", 0.27)
	_put(floor_panel, tile, Vector2i(0, 120))
	_put(floor_panel, tile, Vector2i(tile.get_width(), 120))
	panels.append(floor_panel)
	var near_panel: Image = Image.create(270, 405, false, Image.FORMAT_RGBA8)
	near_panel.fill(Color(0, 0, 0, 0))
	for n: Array in std["near"]:
		var img: Image = _svg_file("near/" + str(n[0]) + ".svg", float(n[2]) * 0.27)
		if bool(n[3]):
			img.flip_x()
		_put(near_panel, img, Vector2i(int(float(n[1]) * 0.27) - img.get_width() / 2, 397 - img.get_height()))
	panels.append(near_panel)
	panels.append(_svg_file("shared/frame.svg", 0.25))
	for i: int in panels.size():
		var px: int = 540 + (i % 4) * 270
		var py: int = y + (i / 4) * 480
		canvas.fill_rect(Rect2i(px + 2, py + 2, 266, 476), PANEL_BG)
		_put(canvas, panels[i], Vector2i(px + 135 - panels[i].get_width() / 2, py + 240 - panels[i].get_height() / 2))
	y += 960
	# Row 5: near pieces (1:1) and swimmers (1:1, standard tint) on the standard floor water; below them the
	# caustics tile 2 x 2 at 0.5 (shows the seams) on the floor colour, and the rays at 0.25 on the standard water.
	canvas.fill_rect(Rect2i(0, y, w, 1260), Color("#1B76C4"))
	var x: int = 20
	for name: String in ["seaweed_tall", "seaweed_short", "kelp_ribbon", "grass_tuft", "coral_fan", "coral_branch",
			"glow_anemone", "tube_sponge"]:
		var img: Image = _svg_file("near/" + name + ".svg", 1.0)
		_put(canvas, img, Vector2i(x, y + 480 - img.get_height()))
		x += img.get_width() + 20
	x = 20
	for name: String in ["fish_school", "turtle", "jellyfish", "ray", "whale"]:
		var img: Image = _svg_file("swimmers/" + name + ".svg", 1.0)
		_tint(img, Color("#0B3D7E"), 0.16)
		_put(canvas, img, Vector2i(x, y + 500))
		x += img.get_width() + 30
	var caus: Image = _svg_file("light/caustics.svg", 0.5)
	canvas.fill_rect(Rect2i(20, y + 700, 512, 512), Color("#1257B3"))
	for k: int in 4:
		_put(canvas, caus, Vector2i(20 + (k % 2) * 256, y + 700 + (k / 2) * 256))
	_put(canvas, _svg_file(str(std["water"]), 0.256), Vector2i(600, y + 700))
	_put(canvas, _svg_file("light/sun_rays.svg", 0.25), Vector2i(600, y + 700))
	canvas.crop(w, y + 1260)
	_save(canvas, OUT + "review_sheet.png")


# --------------------------------------------------------------------------------------------- helpers

func _svg_file(rel: String, scale: float) -> Image:
	var key: String = rel + "@" + str(scale)
	if _cache.has(key):
		var cached: Image = _cache[key]
		return cached.duplicate() as Image
	var text: String = FileAccess.get_file_as_string(SRC + rel)
	var img: Image = Image.new()
	if text.is_empty():
		push_error("render_review: cannot read %s" % (SRC + rel))
		_errors += 1
		img = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	else:
		var err: Error = img.load_svg_from_string(text, scale)
		if err != OK:
			push_error("render_review: svg failed %s (%s)" % [rel, error_string(err)])
			_errors += 1
			img = Image.create(8, 8, false, Image.FORMAT_RGBA8)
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


func _scaled(img: Image, k: float) -> Image:
	var out: Image = img.duplicate() as Image
	out.resize(int(round(img.get_width() * k)), int(round(img.get_height() * k)), Image.INTERPOLATE_LANCZOS)
	return out


func _put(canvas: Image, img: Image, at: Vector2i) -> void:
	canvas.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at)


func _save(img: Image, res_path: String) -> void:
	var err: Error = img.save_png(ProjectSettings.globalize_path(res_path))
	if err != OK:
		push_error("render_review: cannot write %s (%s)" % [res_path, error_string(err)])
		_errors += 1
		return
	_written += 1
