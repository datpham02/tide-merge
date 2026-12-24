extends SceneTree
## Painted pool export (SOU-260). Turns the Board-approved painted sources of `art_src/pool_bg_ai/` and
## `art_src/powerups_ai/` (lossless WebP, README there) into the files the game loads:
##
##   assets/pool_bg/<scene dir>scene.webp  one opaque picture per scene (standard, the 8 climb tiers, the 2 pool
##                                         themes), the 1024 x 1536 source unchanged in size, lossy WebP at one
##                                         quality for all 11: the highest of QUALITIES with every file at most
##                                         skin_theme_svg_kb_max KB and the 11 at most skin_theme_total_kb_max KB
##                                         (data/balance.json; m6-design 4.4 P9)
##   assets/pool_bg/near/<piece>.png       the 5 painted plants: faint alpha (<= ALPHA_EMPTY) cleared, trimmed to
##                                         their visible box (the base is the bottom centre of that box), scaled
##                                         (Lanczos, premultiplied) to PLANT_HEIGHT px high
##   assets/ui/art/phase3/shop_icon_<id>.png  the 3 power-up icons, 160 x 160: faint alpha cleared, the visible
##                                         drawing (alpha > ICON_BOX_ALPHA) scaled to ICON_FILL px on its longer
##                                         side and centred, so every icon fills the same share of its canvas
##
## Artwork pipeline script: deterministic (no random numbers, no clock, no network). It reads only the sources and
## data/balance.json and writes only the files above. Run from the repository root (a test can drive it too:
## `run()` returns the exit code):
##   godot --headless --audio-driver Dummy --path . --script res://tools/export_pool_ai.gd
## then `godot --headless --path . --import`. Exit code 1 when a file cannot be read or written or a size rule
## fails. `report` holds one line per file (sizes, quality, error against the source).

const SRC: String = "res://art_src/pool_bg_ai/"
const ICON_SRC: String = "res://art_src/powerups_ai/"
const OUT: String = "res://assets/pool_bg/"
const ICON_OUT: String = "res://assets/ui/art/phase3/"
const PICTURE: String = "scene.webp"
## Source file -> scene folder under OUT (the folders of PoolBackground.scene_data and the themes' `art`).
const SCENES: Dictionary = {
	"standard.webp": "standard/",
	"1_shallows.webp": "tiers/1_shallows/", "2_sandbar.webp": "tiers/2_sandbar/",
	"3_tide_pools.webp": "tiers/3_tide_pools/", "4_open_water.webp": "tiers/4_open_water/",
	"5_kelp_reef.webp": "tiers/5_kelp_reef/", "6_the_deep.webp": "tiers/6_the_deep/",
	"7_storm_shelf.webp": "tiers/7_storm_shelf/", "8_abyss_gate.webp": "tiers/8_abyss_gate/",
	"pt_twilight_reef.webp": "themes/pt_twilight_reef/", "pt_emerald_cove.webp": "themes/pt_emerald_cove/",
}
## Lossy WebP qualities tried, best first (0.9 and up keep the long water gradients free of banding).
const QUALITIES: Array[float] = [0.95, 0.92, 0.9, 0.88, 0.85, 0.82, 0.8]
## The plants' heights in px (pool-local at scale 1): close to the SVGs they replace, so the placement scales
## keep today's size on screen (SVG canvas heights 340, 200, 460, 110, 130; the painted shapes are wider, so the
## wide ones are a little lower to keep their area close).
const PLANT_HEIGHT: Dictionary = {
	"seaweed_tall": 330, "seaweed_short": 170, "kelp_ribbon": 440, "grass_tuft": 110, "glow_anemone": 120,
}
## Alpha at or below this (of 255) is a faint halo of the generator, cleared to transparent black.
const ALPHA_EMPTY: int = 15
## A pixel this opaque after the resize is snapped to fully opaque (Lanczos leaves the interior at 254).
const ALPHA_SOLID: int = 250
const ICONS: Array[String] = ["pop", "shrink", "wave"]
const ICON_SIZE: int = 160
## The visible drawing of every icon spans this many px on its longer side (90 % of the canvas: the old icons
## spanned 142 to 152 px; 144 keeps the HUD's free tag 4 px clear of Pop's spark).
const ICON_FILL: int = 144
## The icon's drawing is measured on its body (alpha above this), not its soft edge.
const ICON_BOX_ALPHA: int = 128
## Mirrored left to right (Board, SOU-260 review of 4c6d2e0): the tray's count badge sits at the slot's top right
## and hid Pop's star, the part that says "pop"; mirrored, the star is at the upper left.
const ICON_FLIP: Array[String] = ["pop"]
## The drawing moved inside its canvas, in canvas px (+x right, +y down; at most the 8 px margin), so less of it
## lies under the count badge (the top right of the slot). Measured by tests/test_pool_background.gd's badge check.
const ICON_SHIFT: Dictionary = {"pop": Vector2i(0, 6), "shrink": Vector2i(-7, 6), "wave": Vector2i(-7, 6)}

var report: PackedStringArray = []
var quality: float = 0.0
var _failed: bool = false


func _initialize() -> void:
	quit(run())


func run() -> int:
	report.clear()
	_failed = false
	var balance: Balance = Balance.load_default()
	_export_scenes(balance.get_float("skin_theme_svg_kb_max"), balance.get_float("skin_theme_total_kb_max"))
	for piece: String in PLANT_HEIGHT:
		_export_plant(piece)
	for icon: String in ICONS:
		_export_icon(icon)
	return 1 if _failed else 0


func _fail(line: String) -> void:
	_failed = true
	report.append("FAIL " + line)
	push_error("export_pool_ai: " + line)


# --- Scenes ------------------------------------------------------------------------------------------

func _export_scenes(file_kb_max: float, total_kb_max: float) -> void:
	var sources: Dictionary = {}
	for file: String in SCENES:
		var img: Image = load_source(SRC + file)
		if img == null:
			_fail("cannot read %s%s" % [SRC, file])
			return
		img.convert(Image.FORMAT_RGB8)
		sources[file] = img
	var chosen: Dictionary = {}
	for q: float in QUALITIES:
		var buffers: Dictionary = {}
		var total: float = 0.0
		var fits: bool = true
		for file: String in SCENES:
			var bytes: PackedByteArray = (sources[file] as Image).save_webp_to_buffer(true, q)
			buffers[file] = bytes
			total += float(bytes.size()) / 1024.0
			fits = fits and float(bytes.size()) / 1024.0 <= file_kb_max
		if fits and total <= total_kb_max:
			chosen = buffers
			quality = q
			break
	if chosen.is_empty():
		_fail("no quality of %s fits %d KB per picture and %d KB for all" % [QUALITIES, file_kb_max, total_kb_max])
		return
	var total_kb: float = 0.0
	for file: String in SCENES:
		var path: String = OUT + str(SCENES[file]) + PICTURE
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
		var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if out == null:
			_fail("cannot write %s" % path)
			continue
		var bytes: PackedByteArray = chosen[file]
		out.store_buffer(bytes)
		out.close()
		total_kb += float(bytes.size()) / 1024.0
		var back: Image = Image.new()
		back.load_webp_from_buffer(bytes)
		back.convert(Image.FORMAT_RGB8)
		var err: Vector2 = picture_error(sources[file], back)
		report.append("%s: %.1f KB, quality %.2f, mean error %.2f, max error %d (of 255)" % [path, bytes.size() / 1024.0,
			quality, err.x, int(err.y)])
	report.append("scenes: 11 pictures, %.1f KB in all (max %d KB each, %d KB in all)" % [total_kb, file_kb_max, total_kb_max])


## Mean and max channel difference (0-255) of two same-size RGB8 images.
static func picture_error(a: Image, b: Image) -> Vector2:
	var da: PackedByteArray = a.get_data()
	var db: PackedByteArray = b.get_data()
	var total: float = 0.0
	var worst: int = 0
	for i: int in da.size():
		var d: int = absi(int(da[i]) - int(db[i]))
		total += float(d)
		worst = maxi(worst, d)
	return Vector2(total / maxf(float(da.size()), 1.0), float(worst))


# --- Plants and icons --------------------------------------------------------------------------------

func _export_plant(piece: String) -> void:
	var img: Image = load_source(SRC + "near/" + piece + ".webp")
	if img == null:
		_fail("cannot read %snear/%s.webp" % [SRC, piece])
		return
	clear_faint(img)
	var box: Rect2i = alpha_box(img, ALPHA_EMPTY)
	var h: int = int(PLANT_HEIGHT[piece])
	var w: int = maxi(roundi(float(box.size.x) * float(h) / float(box.size.y)), 1)
	var out: Image = scaled(img.get_region(box), Vector2i(w, h))
	_save_png(out, OUT + "near/" + piece + ".png")
	report.append("%snear/%s.png: %d x %d (source box %s)" % [OUT, piece, w, h, box])


func _export_icon(icon: String) -> void:
	var img: Image = load_source(ICON_SRC + icon + ".webp")
	if img == null:
		_fail("cannot read %s%s.webp" % [ICON_SRC, icon])
		return
	clear_faint(img)
	if ICON_FLIP.has(icon):
		img.flip_x()
	var body: Rect2i = alpha_box(img, ICON_BOX_ALPHA)
	var k: float = float(ICON_FILL) / float(maxi(body.size.x, body.size.y))
	# The whole visible drawing (soft edge included) at the body's scale, centred on the body, then moved by its
	# shift (the source window moves the other way).
	var src_side: int = roundi(float(ICON_SIZE) / k)
	var shift: Vector2 = Vector2(ICON_SHIFT.get(icon, Vector2i.ZERO)) / k
	var origin: Vector2i = Vector2i(roundi(body.get_center().x - src_side * 0.5 - shift.x),
		roundi(body.get_center().y - src_side * 0.5 - shift.y))
	var square: Image = Image.create_empty(src_side, src_side, false, Image.FORMAT_RGBA8)
	var src_rect: Rect2i = Rect2i(origin, Vector2i(src_side, src_side)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	square.blit_rect(img, src_rect, src_rect.position - origin)
	var out: Image = scaled(square, Vector2i(ICON_SIZE, ICON_SIZE))
	_save_png(out, ICON_OUT + "shop_icon_" + icon + ".png")
	var drawn: Rect2i = alpha_box(out, ICON_BOX_ALPHA)
	report.append("%sshop_icon_%s.png: drawing %d x %d of 160 at %s%s (source body %s)" % [ICON_OUT, icon, drawn.size.x,
		drawn.size.y, drawn.position, ", mirrored" if ICON_FLIP.has(icon) else "", body])


static func load_source(path: String) -> Image:
	if not FileAccess.file_exists(path):
		return null
	var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
	if img != null and img.get_format() != Image.FORMAT_RGBA8 and img.detect_alpha() != Image.ALPHA_NONE:
		img.convert(Image.FORMAT_RGBA8)
	return img


## Alpha at or below ALPHA_EMPTY becomes transparent black (clean premultiplication).
static func clear_faint(img: Image) -> void:
	img.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = img.get_data()
	for i: int in range(3, data.size(), 4):
		if data[i] <= ALPHA_EMPTY:
			data[i] = 0
			data[i - 1] = 0
			data[i - 2] = 0
			data[i - 3] = 0
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)


## The bounding box of the pixels with alpha above `alpha` (an empty rect when there is none).
static func alpha_box(img: Image, alpha: int) -> Rect2i:
	var data: PackedByteArray = img.get_data()
	var w: int = img.get_width()
	var lo: Vector2i = Vector2i(w, img.get_height())
	var hi: Vector2i = Vector2i(-1, -1)
	for i: int in range(3, data.size(), 4):
		if data[i] > alpha:
			var p: int = i / 4
			lo = Vector2i(mini(lo.x, p % w), mini(lo.y, p / w))
			hi = Vector2i(maxi(hi.x, p % w), maxi(hi.y, p / w))
	if hi.x < 0:
		return Rect2i()
	return Rect2i(lo, hi - lo + Vector2i.ONE)


## `img` resized to `size` with Lanczos on premultiplied colour, un-premultiplied, faint alpha cleared and the
## interior snapped to opaque.
static func scaled(img: Image, size: Vector2i) -> Image:
	var work: Image = img.duplicate() as Image
	work.convert(Image.FORMAT_RGBA8)
	work.premultiply_alpha()
	work.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	var data: PackedByteArray = work.get_data()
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
			if a >= ALPHA_SOLID:
				data[i] = 255
	var out: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	out.set_data(size.x, size.y, false, Image.FORMAT_RGBA8, data)
	return out


func _save_png(img: Image, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var err: Error = img.save_png(ProjectSettings.globalize_path(path))
	if err != OK:
		_fail("cannot write %s (%s)" % [path, error_string(err)])
