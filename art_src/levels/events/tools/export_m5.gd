extends SceneTree
## SOU-187 (M5 art) task-local export and review renderer. Artwork production script (game-artist, kind 3),
## the same method as res://art_src/aquarium/tools/export_m4.gd: deterministic (no random numbers, no network),
## reads only SVG files under res://art_src/aquarium/trophies/, res://art_src/levels/events/ and two existing
## level SVGs of res://assets/levels/ (the shark marker and the current chevron, for the readability check), and
## writes PNG files only into the Task's write set. Never loaded by the game (art_src/ has a .gdignore).
##
## Run from the repository root, then import so the PNGs get their .import sidecars:
##   godot --headless --path . --script res://art_src/levels/events/tools/export_m5.gd
##   godot --headless --path . --import
##
## Writes:
##   assets/aquarium/trophies/trophy_7.png, trophy_8.png        512 x 512, the catalogue's art paths
##   art_src/levels/events/review/review_sheet.png               trophies 1-8, icons, candidates
##   art_src/levels/events/review/bloom_slack_water_1080.png     the pool at 1080 wide with glow, motes, chips,
##                                                               a shark marker, a gust chevron, the flat surface
## Exit code 1 on any error.

const TROPHY_SRC: String = "res://art_src/aquarium/trophies/"
const EV_SRC: String = "res://art_src/levels/events/"
const OUT_TROPHY: String = "res://assets/aquarium/trophies/"
const OUT_REVIEW: String = "res://art_src/levels/events/review/"
const LEVEL_ASSETS: String = "res://assets/levels/"

const TROPHIES: Array[String] = [
	"trophy_1", "trophy_2", "trophy_3", "trophy_4", "trophy_5", "trophy_6", "trophy_7", "trophy_8",
]
const NEW_TROPHIES: Array[String] = ["trophy_7", "trophy_8"]
const ICONS: Array[String] = ["chip_bloom", "chip_slack", "rule_bloom", "rule_slack", "tide_pause_mark"]
const ICON_SIZES: Array[int] = [128, 96, 64, 48]

## Decor scale (style sheet 22.2): 480 canvas units = 38 % of the tank width (952 px).
const UNIT_PX: float = 952.0 * 0.38 / 480.0

const SCREEN: Color = Color("#FBEFD5")
const CREAM: Color = Color("#FFF3D6")
const CARD: Color = Color("#FFF8EA")
const NAVY: Color = Color("#2B2D42")
const DEEP: Color = Color("#0E4FA6")
const AQUA_TOP: Color = Color("#A6EDE6")
const AQUA_BOTTOM: Color = Color("#4DB7BC")
const POOL_TOP: Color = Color("#7EE0DB")
const POOL_BOTTOM: Color = Color("#2E9FA8")
const SAND: Color = Color("#F3D690")

var _errors: int = 0
var _written: int = 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_TROPHY))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_REVIEW))
	for id: String in NEW_TROPHIES:
		_save(_svg_file(TROPHY_SRC + id + ".svg", 1.0), OUT_TROPHY + id + ".png")
	_review_sheet()
	_water_check()
	print("export_m5: %d PNG written, %d error(s)" % [_written, _errors])
	quit(1 if _errors > 0 else 0)


# -------------------------------------------------------------------------------------- review sheet

func _review_sheet() -> void:
	var w: int = 1600
	var canvas: Image = Image.create(w, 2400, false, Image.FORMAT_RGBA8)
	canvas.fill(SCREEN)
	var y: int = 0

	# Band A: trophies 1-8 at tank scale, standing on sand under the Blue Lagoon water (the size they have in
	# a 952 px tank), in order: the set must grow from 1 to 8 and 8 must be the largest.
	var band_h: int = 360
	_gradient(canvas, Rect2i(0, y, w, band_h), AQUA_TOP, AQUA_BOTTOM)
	canvas.fill_rect(Rect2i(0, y + 300, w, band_h - 300), SAND)
	var x: int = 24
	for id: String in TROPHIES:
		var img: Image = _trim(_svg_file(TROPHY_SRC + id + ".svg", UNIT_PX))
		_put(canvas, img, Vector2i(x, y + 330 - img.get_height()))
		x += img.get_width() + 40
	y += band_h

	# Band B: trophies on cards (232 x 280, picture fitted in 180): 7 and 8, their locked look (RGB navy, alpha
	# kept), trophies 4 and 6 for the silhouette comparison, and the rejected B candidates.
	canvas.fill_rect(Rect2i(0, y, w, 340), CREAM)
	var cards: Array[Array] = [
		[TROPHY_SRC + "trophy_7.svg", false], [TROPHY_SRC + "trophy_7.svg", true],
		[TROPHY_SRC + "candidates/trophy_7_b_standing_bell.svg", false],
		[TROPHY_SRC + "trophy_8.svg", false], [TROPHY_SRC + "trophy_8.svg", true],
		[TROPHY_SRC + "candidates/trophy_8_b_ring_gate.svg", false],
	]
	x = 20
	for card: Array in cards:
		canvas.fill_rect(Rect2i(x, y + 30, 232, 280), NAVY)
		canvas.fill_rect(Rect2i(x + 6, y + 36, 220, 268), CARD)
		var pic: Image = _fit(_text(str(card[0])), 180)
		if bool(card[1]):
			pic = _navy(pic)
		_put(canvas, pic, Vector2i(x + 116 - pic.get_width() / 2, y + 140 - pic.get_height() / 2))
		x += 262
	y += 340

	# Band C: the dark-shape test of all eight trophies at card size, in a row (every one navy).
	canvas.fill_rect(Rect2i(0, y, w, 220), CARD)
	x = 20
	for id: String in TROPHIES:
		var pic: Image = _navy(_fit(_text(TROPHY_SRC + id + ".svg"), 160))
		_put(canvas, pic, Vector2i(x + 90 - pic.get_width() / 2, y + 110 - pic.get_height() / 2))
		x += 196
	y += 220

	# Band D: icons at 128, 96, 64 and 48 on cream; then the same row on deep water.
	for bg: Color in [CREAM, DEEP]:
		canvas.fill_rect(Rect2i(0, y, w, 180), bg)
		x = 16
		for id: String in ICONS:
			for s: int in ICON_SIZES:
				var img: Image = _svg_file(EV_SRC + id + ".svg", float(s) / 128.0 if id != "tide_pause_mark" else float(s) / 48.0)
				_put(canvas, img, Vector2i(x, y + 20 + (128 - img.get_height()) / 2))
				x += img.get_width() + 8
			x += 16
		y += 180

	# Band E: the chip candidates, chosen A next to rejected B, at 128 and 48, on a cream plate.
	canvas.fill_rect(Rect2i(0, y, w, 200), CREAM)
	var pairs: Array[Array] = [
		["chip_bloom", "candidates/chip_bloom_b_glow_dot"],
		["chip_slack", "candidates/chip_slack_b_three_lines"],
	]
	x = 40
	for pair: Array in pairs:
		for k: int in 2:
			var path: String = EV_SRC + str(pair[k]) + ".svg"
			_put(canvas, _svg_file(path, 1.0), Vector2i(x, y + 16))
			_put(canvas, _svg_file(path, 48.0 / 128.0), Vector2i(x + 40, y + 150))
			x += 150
		x += 100
	# The badge, the pause mark and the golden pop at display size.
	_put(canvas, _svg_file(EV_SRC + "score_x2_badge.svg", 1.0), Vector2i(x, y + 30))
	_put(canvas, _svg_file(EV_SRC + "golden_pop.svg", 0.6), Vector2i(x + 130, y + 20))
	y += 200

	canvas.crop(w, y)
	_save(canvas, OUT_REVIEW + "review_sheet.png")


# --------------------------------------------------------------------------------------- water check

## The pool at the 1080 base width (rows y 300..1300 of the 1920 screen, cropped): the bloom glow stretched
## over the whole water at alpha 1.0 (its baked 25 % cap), 24 motes at fixed places, the hungry shark marker
## and a gust chevron (the telegraphs the glow must never hide), both chips at 72 px on a cream plate, the
## slack flat surface tiled along the top; and the same strip without glow on the right half for comparison.
func _water_check() -> void:
	var w: int = 1080
	var h: int = 1000
	var canvas: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	_gradient(canvas, Rect2i(0, 0, w, h), POOL_TOP, POOL_BOTTOM)
	# Telegraphs first, as they would sit under the glow if the engine got the order wrong; the glow is meant
	# to be drawn under them, so this is the worst case.
	var marker: Image = _svg_file(LEVEL_ASSETS + "hungry_shark_marker.svg", 0.8)
	var chevron: Image = _svg_file(LEVEL_ASSETS + "current_chevron.svg", 1.0)
	for half: int in 2:
		var ox: int = half * 540
		_put(canvas, marker, Vector2i(ox + 60, 520))
		_put(canvas, chevron, Vector2i(ox + 300, 200))
		_put(canvas, chevron, Vector2i(ox + 396, 200))
	# Glow on the left half only.
	var glow: Image = _svg_file(EV_SRC + "bloom_glow.svg", 1.0)
	glow.resize(540, h, Image.INTERPOLATE_BILINEAR)
	_put(canvas, glow, Vector2i(0, 0))
	var mote: Image = _svg_file(EV_SRC + "bloom_mote.svg", 0.75)
	for i: int in 24:
		# Fixed pseudo-scatter (no random numbers): multiplicative steps, wrapped.
		var mx: int = (i * 211 + 37) % 520
		var my: int = 260 + (i * 389 + 91) % 720
		_put(canvas, mote, Vector2i(mx, my))
	# Slack surface on the right half: tiled along the top.
	var surf: Image = _svg_file(EV_SRC + "slack_surface.svg", 1.0)
	for tx: int in range(540, w, 128):
		_put(canvas, surf, Vector2i(tx, 40))
	# Chips at 72 px on a cream plate with a navy border, one per half; the golden pop on the left.
	for half: int in 2:
		var plate: Image = Image.create(108, 96, false, Image.FORMAT_RGBA8)
		plate.fill(NAVY)
		plate.fill_rect(Rect2i(4, 4, 100, 88), CREAM)
		var px: int = half * 540 + 400
		_put(canvas, plate, Vector2i(px, 820))
		var chip: Image = _svg_file(EV_SRC + ("chip_bloom.svg" if half == 0 else "chip_slack.svg"), 72.0 / 128.0)
		_put(canvas, chip, Vector2i(px + 18, 832))
	_put(canvas, _svg_file(EV_SRC + "golden_pop.svg", 0.5), Vector2i(300, 640))
	canvas.fill_rect(Rect2i(538, 0, 4, h), NAVY)
	_save(canvas, OUT_REVIEW + "bloom_slack_water_1080.png")


# ------------------------------------------------------------------------------------------- helpers

func _text(path: String) -> String:
	var t: String = FileAccess.get_file_as_string(path)
	if t.is_empty():
		push_error("export_m5: cannot read %s" % path)
		_errors += 1
	return t


func _svg_file(path: String, scale: float) -> Image:
	return _svg(_text(path), scale)


func _svg(text: String, scale: float) -> Image:
	var img: Image = Image.new()
	var err: Error = img.load_svg_from_string(text, scale)
	if err != OK:
		push_error("export_m5: svg failed (%s)" % error_string(err))
		_errors += 1
		img = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	return img


func _trim(img: Image) -> Image:
	var r: Rect2i = img.get_used_rect()
	if r.size.x == 0:
		return img
	return img.get_region(r)


## Renders an SVG so that its painted area fits a box of `box` px, trimmed.
func _fit(text: String, box: int) -> Image:
	var full: Image = _trim(_svg(text, 1.0))
	var k: float = float(box) / float(max(full.get_width(), full.get_height()))
	return _trim(_svg(text, k))


## The locked-card look and the dark-shape test: RGB set to navy, alpha kept (style sheet 20.6).
func _navy(img: Image) -> Image:
	for py: int in img.get_height():
		for px: int in img.get_width():
			var c: Color = img.get_pixel(px, py)
			img.set_pixel(px, py, Color(NAVY.r, NAVY.g, NAVY.b, c.a))
	return img


func _gradient(canvas: Image, rect: Rect2i, top: Color, bottom: Color) -> void:
	for row: int in rect.size.y:
		var t: float = float(row) / float(max(1, rect.size.y - 1))
		canvas.fill_rect(Rect2i(rect.position.x, rect.position.y + row, rect.size.x, 1), top.lerp(bottom, t))


func _put(canvas: Image, img: Image, at: Vector2i) -> void:
	canvas.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at)


func _save(img: Image, res_path: String) -> void:
	var err: Error = img.save_png(ProjectSettings.globalize_path(res_path))
	if err != OK:
		push_error("export_m5: cannot write %s (%s)" % [res_path, error_string(err)])
		_errors += 1
		return
	_written += 1
