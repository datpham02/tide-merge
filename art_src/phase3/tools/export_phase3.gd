extends SceneTree
## SOU-234 (UI revamp Phase 3: Skins, Shop and Ranking art) task-local export, check and review renderer.
## Artwork production script (game-artist, kind 3), started from art_src/phase2/tools/export_phase2.gd: deterministic
## (no random numbers, no network, no clock in the output). It reads only res://art_src/phase3/*.svg, the game's font
## res://assets/ui/fonts/Fredoka-Variable.ttf (+ its OFL.txt), the creature PNGs of res://assets/creatures/ and
## res://assets/skins/, the effect sprites of res://assets/skins/fx/, the Home art of res://assets/ui/art/home/ (deep
## water, rays, seabed, the coin pill, Play), the Phase 2 parts of res://assets/ui/art/phase2/ (ribbon, cream panel,
## cards, tab plates, Back, chip, lock) and the six before pictures of res://docs/design/phase3-revamp/, and writes
## only into the Task's write set:
##   res://assets/ui/art/phase3/*.png            runtime art (+ a .import sidecar when none exists yet)
##   res://art_src/review/SOU-phase3/*.png, preflight.txt   review sheets and the check report
## Never loaded by the game (art_src/ has a .gdignore).
##
## Run from the repository root, then import so the new PNGs get their .import sidecars processed:
##   godot --headless --path . --script res://art_src/phase3/tools/export_phase3.gd
##   godot --headless --path . --import
## Exit code 1 on any failed check.
##
## Checks (each failure is printed and counted), the Phase 2 set:
##   every SVG has no <text>, <tspan>, <textPath>, <image>, <foreignObject> or font-family; each PNG has its expected
##   size; no side above 2048; every file has a transparent top-left pixel (every Phase 3 file is a rounded or round
##   shape on a transparent canvas); the three stages and the state scene are opaque at their centre and at the four
##   points 60 px inside their corners (nothing shows through a preview); the total runtime weight is at most 4 MB;
##   the font licence file exists; the font weight axis took effect (stem check).
## Mocks (docs/design/phase3-revamp/README.md; the exact Phase 3 spec is written in parallel and wins later): six
##   screens at 1080 x 1920 with T = B = 0, each beside its before picture.

const SRC: String = "res://art_src/phase3/"
const OUT: String = "res://assets/ui/art/phase3/"
const REVIEW: String = "res://art_src/review/SOU-phase3/"
const FONT_PATH: String = "res://assets/ui/fonts/Fredoka-Variable.ttf"
const FONT_LICENCE: String = "res://assets/ui/fonts/OFL.txt"
const CREATURES: String = "res://assets/creatures/"
const SKINS: String = "res://assets/skins/"
const HOME: String = "res://assets/ui/art/home/"
const PHASE2: String = "res://assets/ui/art/phase2/"
const COIN_SVG: String = "res://assets/ui/icons/m2/coin_small.svg"
const BEFORE: String = "res://docs/design/phase3-revamp/"

const MAX_SIDE: int = 2048
const MAX_TOTAL_BYTES: int = 4 * 1024 * 1024
const GLYPH_SIZE: int = 256
const WEIGHT_BOLD: int = 700
const MIN_STEM_RATIO: float = 0.14

const NAVY_HEX: String = "#2B2D42"
const NAVY: Color = Color("#2B2D42")
const SHEET_BG_TOP: Color = Color("#3FB4EE")
const SHEET_BG_BOTTOM: Color = Color("#1A80D4")
const CREAM: Color = Color("#FFF3D6")
const PAPER: Color = Color("#F4F1EA")

## [id, source svg in SRC, render scale, width, height, mipmaps]
const ASSETS: Array = [
	["stage_creatures", "stage_creatures.svg", 1.0, 952, 1000, false],
	["stage_pools", "stage_pools.svg", 1.0, 952, 1000, false],
	["stage_effects", "stage_effects.svg", 1.0, 952, 1000, false],
	["tab_creatures", "tab_creatures.svg", 1.0, 160, 160, true],
	["tab_pools", "tab_pools.svg", 1.0, 160, 160, true],
	["tab_effects", "tab_effects.svg", 1.0, 160, 160, true],
	["badge_equipped", "badge_equipped.svg", 1.0, 96, 96, true],
	["badge_owned", "badge_owned.svg", 1.0, 96, 96, true],
	["badge_new", "badge_new.svg", 1.0, 144, 72, true],
	["shop_card", "shop_card.svg", 1.0, 480, 240, false],
	["shop_icon_pop", "shop_icon_pop.svg", 1.0, 160, 160, true],
	["shop_icon_shrink", "shop_icon_shrink.svg", 1.0, 160, 160, true],
	["shop_icon_wave", "shop_icon_wave.svg", 1.0, 160, 160, true],
	["pip_on", "pip_on.svg", 1.0, 48, 48, true],
	["pip_off", "pip_off.svg", 1.0, 48, 48, true],
	["chest_strip", "chest_strip.svg", 1.0, 600, 200, false],
	["podium_1", "podium_1.svg", 1.0, 304, 300, false],
	["podium_2", "podium_2.svg", 1.0, 304, 250, false],
	["podium_3", "podium_3.svg", 1.0, 304, 220, false],
	["medal_1", "medal_1.svg", 1.0, 144, 144, true],
	["medal_2", "medal_2.svg", 1.0, 144, 144, true],
	["medal_3", "medal_3.svg", 1.0, 144, 144, true],
	["rank_row", "rank_row.svg", 1.0, 400, 112, false],
	["rank_row_alt", "rank_row_alt.svg", 1.0, 400, 112, false],
	["rank_own", "rank_own.svg", 1.0, 400, 112, false],
	["state_scene", "state_scene.svg", 1.0, 952, 1000, false],
]

## Nine-patch margins [left, top, right, bottom] (art_src/phase3/README.md repeats them), plus the reused Phase 1 / 2
## parts the mocks stretch (their margins from art_src/home/README.md and art_src/phase2/README.md).
const NINE: Dictionary = {
	"shop_card": [200, 44, 44, 52],
	"chest_strip": [264, 60, 60, 70],
	"rank_row": [48, 40, 48, 52],
	"rank_row_alt": [48, 40, 48, 52],
	"rank_own": [48, 40, 48, 52],
	"tab_plate": [44, 44, 44, 60],
	"tab_plate_on": [44, 44, 44, 60],
	"card_plate": [40, 40, 40, 48],
	"card_plate_selected": [40, 40, 40, 48],
	"card_plate_locked": [40, 40, 40, 48],
	"book_chip": [24, 20, 24, 26],
	"panel_cream": [60, 60, 60, 72],
	"button_back": [72, 56, 72, 74],
	"home_play": [150, 100, 150, 110],
}

## Reused runtime parts loaded into _images for the mocks (id -> PNG path). Read only, never re-exported.
const EXT: Dictionary = {
	"title_ribbon": "res://assets/ui/art/phase2/title_ribbon.png",
	"panel_cream": "res://assets/ui/art/phase2/panel_cream.png",
	"button_back": "res://assets/ui/art/phase2/button_back.png",
	"book_chip": "res://assets/ui/art/phase2/book_chip.png",
	"state_lock": "res://assets/ui/art/phase2/state_lock.png",
	"card_plate": "res://assets/ui/art/phase2/card_plate.png",
	"card_plate_selected": "res://assets/ui/art/phase2/card_plate_selected.png",
	"card_plate_locked": "res://assets/ui/art/phase2/card_plate_locked.png",
	"tab_plate": "res://assets/ui/art/phase2/tab_plate.png",
	"tab_plate_on": "res://assets/ui/art/phase2/tab_plate_on.png",
	"sparkle": "res://assets/ui/art/phase2/sparkle.png",
	"home_play": "res://assets/ui/art/home/home_play.png",
}

## Files that fade out: the borders that must be fully transparent (none in Phase 3; kept for the shared check).
const FADE: Dictionary = {}

## The opaque pictures: opaque at the centre and 60 px inside each corner.
const OPAQUE: Array[String] = ["stage_creatures", "stage_pools", "stage_effects", "state_scene"]
const FORBIDDEN: Array[String] = ["<text", "<tspan", "<textPath", "<image", "<foreignObject", "font-family"]

const SPECIES: Array[String] = ["plankton", "shrimp", "crab", "clownfish", "puffer", "turtle", "octopus", "dolphin",
		"shark", "whale", "blue_whale"]
## data/balance.json creature radii (pool units); on the Skins stage the set is shown at radius x 952 / 100 x 0.5.
const RADII: Array[float] = [4.5, 5.8, 7.4, 9.3, 11.5, 13.8, 16.2, 18.8, 21.5, 24.3, 27.5]
const COIN_SHORT_HEX: String = "#B3122E"
const BLUE_TEXT_HEX: String = "#1F5FAA"
const GOLD_TINT: Color = Color("#FFC531")

var _errors: int = 0
var _report: PackedStringArray = PackedStringArray()
var _images: Dictionary = {}

var _ts: TextServer
var _font: FontFile
var _rid: RID
var _by_char_code: bool = false
var _flip_y: bool = false
var _cap0: float = 0.0
var _use_advance: bool = true


func _initialize() -> void:
	for dir: String in [OUT, REVIEW]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	_log("export_phase3 (SOU-234)")
	if _setup_font():
		_export_all()
		if _errors == 0:
			_load_ext()
			_review_mocks()
			_parts_sheet()
			_panel_sheet()
	_log("RESULT: %d error(s)" % _errors)
	var f: FileAccess = FileAccess.open(REVIEW + "preflight.txt", FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(_report) + "\n")
		f.close()
	quit(1 if _errors > 0 else 0)


func _load_ext() -> void:
	for id: String in EXT:
		_images[id] = _load_png(EXT[id])

func _log(line: String) -> void:
	print(line)
	_report.append(line)


func _fail(line: String) -> void:
	_errors += 1
	_log("FAIL: " + line)


# --------------------------------------------------------------------------------------------- font (export_home.gd)

func _setup_font() -> bool:
	if not FileAccess.file_exists(FONT_LICENCE):
		_fail("font licence file missing: " + FONT_LICENCE)
		return false
	_log("ok   font licence present: " + FONT_LICENCE)
	_font = FontFile.new()
	var err: Error = _font.load_dynamic_font(FONT_PATH)
	if err != OK:
		_fail("cannot load font %s (error %d)" % [FONT_PATH, err])
		return false
	_ts = TextServerManager.get_primary_interface()
	var plain: FontFile = FontFile.new()
	if plain.load_dynamic_font(FONT_PATH) != OK or plain.get_rids().is_empty():
		_fail("cannot load the default-weight font instance")
		return false
	var plain_rid: RID = plain.get_rids()[0]
	var coords: Dictionary = {}
	coords[_ts.name_to_tag("wght")] = WEIGHT_BOLD
	_font.set_variation_coordinates(0, coords)
	var rids: Array[RID] = _font.get_rids()
	if rids.is_empty():
		_fail("font has no RID")
		return false
	_rid = rids[0]
	_ts.font_set_variation_coordinates(_rid, coords)
	var probe: Dictionary = {"B": 3, "O": 2, "L": 1, "A": 2, "H": 1}
	var score_index: int = 0
	var score_code: int = 0
	for ch: String in probe:
		var code: int = ch.unicode_at(0)
		var gi: int = _ts.font_get_glyph_index(_rid, GLYPH_SIZE, code, 0)
		var want: int = probe[ch]
		if _contour_count(_ts.font_get_glyph_contours(_rid, GLYPH_SIZE, gi)) == want:
			score_index += 1
		if _contour_count(_ts.font_get_glyph_contours(_rid, GLYPH_SIZE, code)) == want:
			score_code += 1
	_log("info contour probe: by glyph index %d/5, by char code %d/5" % [score_index, score_code])
	if score_index > score_code:
		_by_char_code = false
	elif score_code > score_index:
		_by_char_code = true
	else:
		_fail("cannot identify how font_get_glyph_contours indexes glyphs")
		return false
	var h: Dictionary = _glyph_raw("H".unicode_at(0))
	var hb: Rect2 = _bbox(h["points"])
	if hb.position.y >= 0.0:
		_flip_y = true
		h = _glyph_raw("H".unicode_at(0))
		hb = _bbox(h["points"])
	_cap0 = hb.size.y
	if _cap0 <= 0.0:
		_fail("cap height is zero")
		return false
	var ib: Rect2 = _bbox(_glyph_raw("I".unicode_at(0))["points"])
	var stem: float = ib.size.x / maxf(ib.size.y, 0.001)
	var bold_rid: RID = _rid
	_rid = plain_rid
	var pb: Rect2 = _bbox(_glyph_raw("I".unicode_at(0))["points"])
	_rid = bold_rid
	var stem_plain: float = pb.size.x / maxf(pb.size.y, 0.001)
	_log("info stem ratio of I: weight %d %.3f, default instance %.3f" % [WEIGHT_BOLD, stem, stem_plain])
	if stem < MIN_STEM_RATIO or stem < stem_plain * 1.08:
		_fail("font weight axis not applied (stem %.3f, default %.3f, minimum %.2f)" % [stem, stem_plain, MIN_STEM_RATIO])
		return false
	_log("ok   font weight %d applied, cap height %.1f at size %d, flip_y %s" % [WEIGHT_BOLD, _cap0, GLYPH_SIZE, str(_flip_y)])
	var o: Dictionary = _glyph_raw("O".unicode_at(0))
	var ow: float = _bbox(o["points"]).size.x
	var ratio: float = float(o["advance"]) / maxf(ow, 0.001)
	_use_advance = ratio > 0.95 and ratio < 1.7
	_log("info advance/outline ratio of O: %.3f -> %s" % [ratio, "advances" if _use_advance else "outline spacing"])
	return true


func _contour_count(d: Dictionary) -> int:
	if not d.has("contours"):
		return -1
	var c: PackedInt32Array = d["contours"]
	return c.size()


func _glyph_raw(code: int) -> Dictionary:
	var gi: int = _ts.font_get_glyph_index(_rid, GLYPH_SIZE, code, 0)
	var d: Dictionary = _ts.font_get_glyph_contours(_rid, GLYPH_SIZE, code if _by_char_code else gi)
	var pts: PackedVector3Array = PackedVector3Array()
	var ends: PackedInt32Array = PackedInt32Array()
	if d.has("points"):
		pts = d["points"]
		ends = d["contours"]
	if _flip_y:
		for i: int in range(pts.size()):
			pts[i] = Vector3(pts[i].x, -pts[i].y, pts[i].z)
	var adv: Vector2 = _ts.font_get_glyph_advance(_rid, GLYPH_SIZE, gi)
	return {"points": pts, "ends": ends, "advance": adv.x}


func _bbox(pts: PackedVector3Array) -> Rect2:
	if pts.is_empty():
		return Rect2()
	var mn: Vector2 = Vector2(pts[0].x, pts[0].y)
	var mx: Vector2 = mn
	for p: Vector3 in pts:
		mn = Vector2(minf(mn.x, p.x), minf(mn.y, p.y))
		mx = Vector2(maxf(mx.x, p.x), maxf(mx.y, p.y))
	return Rect2(mn, mx - mn)


func _tag(p: Vector3) -> int:
	var t: int = int(p.z) & 3
	return 1 if (t & 1) == 1 else t


func _pt(p: Vector3, xf: Transform2D) -> String:
	var v: Vector2 = xf * Vector2(p.x, p.y)
	return "%.1f %.1f" % [v.x, v.y]


func _contour_path(c: Array[Vector3], xf: Transform2D) -> String:
	var n: int = c.size()
	if n < 2:
		return ""
	var e: Array[Vector3] = []
	for i: int in range(n):
		var p: Vector3 = c[i]
		var q: Vector3 = c[(i + 1) % n]
		e.append(p)
		if _tag(p) == 0 and _tag(q) == 0:
			e.append(Vector3((p.x + q.x) * 0.5, (p.y + q.y) * 0.5, 1.0))
	var s: int = -1
	for i: int in range(e.size()):
		if _tag(e[i]) == 1:
			s = i
			break
	if s == -1:
		return ""
	var seq: Array[Vector3] = []
	for i: int in range(e.size()):
		seq.append(e[(s + i) % e.size()])
	seq.append(seq[0])
	var d: String = "M " + _pt(seq[0], xf)
	var k: int = 1
	while k < seq.size():
		var t: int = _tag(seq[k])
		if t == 1:
			d += " L " + _pt(seq[k], xf)
			k += 1
		elif t == 0 and k + 1 < seq.size():
			d += " Q " + _pt(seq[k], xf) + " " + _pt(seq[k + 1], xf)
			k += 2
		elif t == 2 and k + 2 < seq.size():
			d += " C " + _pt(seq[k], xf) + " " + _pt(seq[k + 1], xf) + " " + _pt(seq[k + 2], xf)
			k += 3
		else:
			break
	return d + " Z"


func _glyph_path(g: Dictionary, xf: Transform2D) -> String:
	var pts: PackedVector3Array = g["points"]
	var ends: PackedInt32Array = g["ends"]
	var parts: PackedStringArray = PackedStringArray()
	var start: int = 0
	for end_i: int in ends:
		var contour: Array[Vector3] = []
		for i: int in range(start, end_i + 1):
			contour.append(pts[i])
		start = end_i + 1
		var d: String = _contour_path(contour, xf)
		if d != "":
			parts.append(d)
	return " ".join(parts)


func _layout(text: String, mode: String, gap_raw: float) -> Dictionary:
	var glyphs: Array[Dictionary] = []
	var pen: float = 0.0
	var left: float = INF
	var right: float = -INF
	for i: int in range(text.length()):
		var code: int = text.unicode_at(i)
		if code == 32:
			pen += _cap0 * 0.30
			continue
		var g: Dictionary = _glyph_raw(code)
		var bb: Rect2 = _bbox(g["points"])
		if mode == "outline" or not _use_advance:
			var x: float = pen - bb.position.x
			g["x"] = x
			pen = x + bb.end.x + (gap_raw if mode == "outline" else _cap0 * 0.07)
		else:
			g["x"] = pen
			pen += float(g["advance"])
		g["bbox"] = bb
		left = minf(left, float(g["x"]) + bb.position.x)
		right = maxf(right, float(g["x"]) + bb.end.x)
		glyphs.append(g)
	return {"glyphs": glyphs, "left": left, "right": right}


# --------------------------------------------------------------------------------------------- export

func _text(path: String) -> String:
	if not FileAccess.file_exists(path):
		_fail("missing " + path)
		return ""
	return FileAccess.get_file_as_string(path)


func _check_svg(name: String, text: String) -> void:
	for token: String in FORBIDDEN:
		if text.contains(token):
			_fail("%s contains forbidden '%s'" % [name, token])


func _border_clear(img: Image, side: String) -> int:
	var bad: int = 0
	var w: int = img.get_width()
	var h: int = img.get_height()
	if side == "left" or side == "right":
		var x: int = 0 if side == "left" else w - 1
		for y: int in range(h):
			if img.get_pixel(x, y).a > 0.0:
				bad += 1
	else:
		var y: int = 0 if side == "top" else h - 1
		for x: int in range(w):
			if img.get_pixel(x, y).a > 0.0:
				bad += 1
	return bad


func _export_all() -> void:
	var total: int = 0
	for a: Array in ASSETS:
		var id: String = a[0]
		var src_path: String = SRC + str(a[1])
		var text: String = _text(src_path)
		if text == "":
			continue
		_check_svg(src_path, text)
		var img: Image = Image.new()
		var err: Error = img.load_svg_from_string(text, float(a[2]))
		if err != OK:
			_fail("%s: SVG render error %d" % [id, err])
			continue
		img.convert(Image.FORMAT_RGBA8)
		var want: Vector2i = Vector2i(int(a[3]), int(a[4]))
		if img.get_size() != want:
			_fail("%s: size %s, expected %s" % [id, str(img.get_size()), str(want)])
		if img.get_width() > MAX_SIDE or img.get_height() > MAX_SIDE:
			_fail("%s: side above %d" % [id, MAX_SIDE])
		var corner: float = img.get_pixel(0, 0).a
		if corner > 0.0:
			_fail("%s: top-left pixel is not transparent (alpha %.2f)" % [id, corner])
		if id in OPAQUE:
			# a preview picture: opaque at the centre and 60 px inside each corner (the rx 48 clip ends by 48)
			var w: int = img.get_width()
			var h: int = img.get_height()
			var bad: int = 0
			for p: Vector2i in [Vector2i(w / 2, h / 2), Vector2i(60, 60), Vector2i(w - 60, 60), Vector2i(60, h - 60),
					Vector2i(w - 60, h - 60)]:
				if img.get_pixel(p.x, p.y).a < 0.999:
					bad += 1
			if bad > 0:
				_fail("%s: %d of the five sampled pixels (centre and 60 px inside the corners) are not opaque" % [id, bad])
			else:
				_log("ok   %s: opaque at the centre and inside the corners; centre %s" % [id, img.get_pixel(w / 2, h / 2).to_html(false)])
		if FADE.has(id):
			var sides: PackedStringArray = PackedStringArray(FADE[id])
			var report: PackedStringArray = PackedStringArray()
			var bad_total: int = 0
			for side: String in sides:
				var bad: int = _border_clear(img, side)
				bad_total += bad
				report.append("%s %d" % [side, bad])
			if bad_total > 0:
				_fail("%s: fade borders not transparent (%s non-transparent pixels)" % [id, ", ".join(report)])
			else:
				_log("ok   %s: fade borders transparent (%s)" % [id, ", ".join(sides)])
		var out_path: String = OUT + id + ".png"
		err = img.save_png(ProjectSettings.globalize_path(out_path))
		if err != OK:
			_fail("%s: cannot save PNG (error %d)" % [id, err])
			continue
		var fa: FileAccess = FileAccess.open(out_path, FileAccess.READ)
		var bytes: int = fa.get_length() if fa != null else 0
		if fa != null:
			fa.close()
		total += bytes
		_images[id] = img
		_write_import(id, bool(a[5]))
		_log("ok   %-24s %4d x %-4d %8d B  mipmaps %s" % [id, img.get_width(), img.get_height(), bytes, str(a[5])])
	_log("info total runtime weight %d B (%.2f MB), limit %d B" % [total, total / 1048576.0, MAX_TOTAL_BYTES])
	if total > MAX_TOTAL_BYTES:
		_fail("total runtime weight %d B is above %d B" % [total, MAX_TOTAL_BYTES])


func _write_import(id: String, mipmaps: bool) -> void:
	var path: String = OUT + id + ".png.import"
	if FileAccess.file_exists(path):
		return
	var lines: PackedStringArray = PackedStringArray([
		"[remap]", "", 'importer="texture"', 'type="CompressedTexture2D"', "", "[deps]", "",
		'source_file="%s"' % (OUT + id + ".png"), "", "[params]", "",
		"compress/mode=0", "compress/high_quality=false", "compress/lossy_quality=0.7", "compress/uastc_level=0",
		"compress/rdo_quality_loss=0.0", "compress/hdr_compression=1", "compress/normal_map=0",
		"compress/channel_pack=0", "mipmaps/generate=%s" % ("true" if mipmaps else "false"), "mipmaps/limit=-1",
		"roughness/mode=0", 'roughness/src_normal=""', "process/channel_remap/red=0",
		"process/channel_remap/green=1", "process/channel_remap/blue=2", "process/channel_remap/alpha=3",
		"process/fix_alpha_border=true", "process/premult_alpha=false", "process/normal_map_invert_y=false",
		"process/hdr_as_srgb=false", "process/hdr_clamp_exposure=false", "process/size_limit=0",
		"detect_3d/compress_to=1", "",
	])
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		_fail("cannot write " + path)
		return
	f.store_string("\n".join(lines))
	f.close()


# --------------------------------------------------------------------------------------------- image helpers

func _img(id: String) -> Image:
	var src: Image = _images[id]
	return src.duplicate() as Image


func _load_png(path: String) -> Image:
	var img: Image = Image.new()
	var err: Error = img.load(ProjectSettings.globalize_path(path))
	if err != OK:
		_fail("cannot load " + path)
		return Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	return img


func _svg_image(svg: String, scale: float) -> Image:
	var img: Image = Image.new()
	var err: Error = img.load_svg_from_string(svg, scale)
	if err != OK:
		_fail("review SVG render error %d" % err)
		return Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	return img


func _scaled(src: Image, w: int, h: int) -> Image:
	var img: Image = src.duplicate() as Image
	img.resize(maxi(w, 1), maxi(h, 1), Image.INTERPOLATE_LANCZOS)
	return img


func _blend(dst: Image, src: Image, pos: Vector2i) -> void:
	dst.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), pos)


func _blend_center(dst: Image, src: Image, center: Vector2, w: int, h: int) -> void:
	var img: Image = _scaled(src, w, h)
	_blend(dst, img, Vector2i(roundi(center.x - w * 0.5), roundi(center.y - h * 0.5)))


## Fits the opaque part of src into a box of side `box` (the card picture rule: Image.get_used_rect).
func _blend_fit(dst: Image, src: Image, center: Vector2, box: int) -> void:
	var used: Rect2i = src.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return
	var part: Image = src.get_region(used)
	var s: float = minf(float(box) / used.size.x, float(box) / used.size.y)
	_blend_center(dst, part, center, maxi(roundi(used.size.x * s), 1), maxi(roundi(used.size.y * s), 1))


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


## RGB multiplied by a colour, alpha kept (the UI's modulate on the white chip).
func _tinted(src: Image, tint: Color) -> Image:
	var img: Image = src.duplicate() as Image
	for y: int in range(img.get_height()):
		for x: int in range(img.get_width()):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.0:
				img.set_pixel(x, y, Color(c.r * tint.r, c.g * tint.g, c.b * tint.b, c.a))
	return img


## A flat silhouette: every pixel's RGB becomes `colour`, alpha scaled by `alpha` (the locked creature).
func _silhouette(src: Image, colour: Color, alpha: float) -> Image:
	var img: Image = src.duplicate() as Image
	for y: int in range(img.get_height()):
		for x: int in range(img.get_width()):
			var a: float = img.get_pixel(x, y).a
			if a > 0.0:
				img.set_pixel(x, y, Color(colour.r, colour.g, colour.b, a * alpha))
	return img


func _nine(id: String, w: int, h: int) -> Image:
	var src: Image = _images[id]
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
			var cell: Image = src.get_region(srect)
			if cell.get_size() != dsize:
				cell.resize(dsize.x, dsize.y, Image.INTERPOLATE_BILINEAR)
			dst.blit_rect(cell, Rect2i(Vector2i.ZERO, dsize), Vector2i(dx[c], dy[r]))
	return dst


func _gradient_bg(w: int, h: int, top: Color, bottom: Color) -> Image:
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y: int in range(h):
		var c: Color = top.lerp(bottom, float(y) / float(maxi(h - 1, 1)))
		img.fill_rect(Rect2i(0, y, w, 1), c)
	return img


func _label(text: String, cap_px: float, fill: String, outline: String = "", ow: float = 0.0) -> Image:
	var lay: Dictionary = _layout(text, "advance", 0.0)
	var s: float = cap_px / _cap0
	var pad: float = ow + 4.0
	var w0: float = (float(lay["right"]) - float(lay["left"])) * s
	var width: int = ceili(w0 + pad * 2.0)
	var height: int = ceili(cap_px * 1.45 + pad * 2.0)
	var base: float = pad + cap_px * 1.08
	var parts: PackedStringArray = PackedStringArray()
	var glyphs: Array[Dictionary] = lay["glyphs"]
	for g: Dictionary in glyphs:
		var xf: Transform2D = Transform2D(0.0, Vector2(s, s), 0.0,
				Vector2(pad + (float(g["x"]) - float(lay["left"])) * s, base))
		parts.append(_glyph_path(g, xf))
	var d: String = " ".join(parts)
	var svg: String = '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">' \
			% [width, height, width, height]
	if outline != "" and ow > 0.0:
		svg += '<path d="%s" fill="%s" stroke="%s" stroke-width="%.1f" stroke-linejoin="round"/>' \
				% [d, outline, outline, ow * 2.0]
	svg += '<path d="%s" fill="%s"/></svg>' % [d, fill]
	return _svg_image(svg, 1.0)


## Places a label so that the CAP HEIGHT (baseline to cap line) is centred on center.y: the label image is
## cap_px x 1.45 + padding tall with the baseline at pad + 1.08 cap, so the caps' centre sits 0.145 cap above the
## image centre (round 2: texts sat too high in their plates).
func _put_label(dst: Image, text: String, cap_px: float, fill: String, center: Vector2, outline: String = "",
		ow: float = 0.0, align: String = "center") -> void:
	var img: Image = _label(text, cap_px, fill, outline, ow)
	var x: int = roundi(center.x - img.get_width() * 0.5)
	if align == "left":
		x = roundi(center.x)
	elif align == "right":
		x = roundi(center.x - img.get_width())
	_blend(dst, img, Vector2i(x, roundi(center.y - img.get_height() * 0.5 + cap_px * 0.145)))


## Breaks a sentence into at most `max_lines` lines no wider than max_w (greedy on words).
func _wrap(text: String, cap_px: float, max_w: float, max_lines: int) -> PackedStringArray:
	var words: PackedStringArray = text.split(" ")
	var lines: PackedStringArray = PackedStringArray()
	var current: String = ""
	for w: String in words:
		var trial: String = w if current == "" else current + " " + w
		if current != "" and _label(trial, cap_px, NAVY_HEX).get_width() > max_w and lines.size() < max_lines - 1:
			lines.append(current)
			current = w
		else:
			current = trial
	if current != "":
		lines.append(current)
	return lines


## Fredoka's cap height as a share of the font size.
const CAP: float = 0.7


func _creature(species: String, flip: bool, eyes_closed: bool = false) -> Image:
	var base: Image = _load_png(CREATURES + species + "_base.png")
	var eyes: Image = _load_png(CREATURES + species + ("_eyes_closed.png" if eyes_closed else "_eyes_open.png"))
	if base.get_size() == eyes.get_size():
		_blend(base, eyes, Vector2i.ZERO)
	if flip:
		base.flip_x()
	return base


## The real coin icon (assets/ui/icons/m2/coin_small.svg, 48 x 48) rendered at `size` px, used as the price coin on
## cards and on the Reward tile (round 2: no more cut-out of the coin pill).
func _coin(size: int) -> Image:
	var text: String = _text(COIN_SVG)
	if text == "":
		return Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	return _svg_image(text, float(size) / 48.0)


## Clears every pixel outside a rounded rectangle of radius r (the tank's radius 48 glass, phase2-design.md 2.1).
func _round_clip(img: Image, r: int) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	# only the four corner squares can change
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


## Draws src scaled to `side` so that the CENTRE OF ITS OPAQUE RECTANGLE (the body box of phase2-design.md 3.1) lands
## on `center`; returns the drawn body rectangle.
func _blend_body(dst: Image, src: Image, center: Vector2, side: int) -> Rect2i:
	var img: Image = _scaled(src, side, side)
	var used: Rect2i = img.get_used_rect()
	var pos: Vector2i = Vector2i(roundi(center.x - used.position.x - used.size.x * 0.5),
			roundi(center.y - used.position.y - used.size.y * 0.5))
	_blend(dst, img, pos)
	return Rect2i(pos + used.position, used.size)


## A gold outline 6 px around an item (phase2-design.md 4.2: the one selection outline): the item's silhouette blended
## at eight offsets, then the item itself on top.
func _outlined(dst: Image, art: Image, pos: Vector2i, width: int) -> void:
	var sil: Image = _silhouette(art, Color("#FFC531"), 1.0)
	for o: Vector2i in [Vector2i(width, 0), Vector2i(-width, 0), Vector2i(0, width), Vector2i(0, -width),
			Vector2i(width, width), Vector2i(-width, width), Vector2i(width, -width), Vector2i(-width, -width)]:
		_blend(dst, sil, pos + o)
	_blend(dst, art, pos)


## Home's deep water behind both screens (phase2-revamp README decision 7): far backdrop covered, rays additive,
## the seabed strip at the bottom.
func _deep_water(w: int, h: int) -> Image:
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var far: Image = _load_png(HOME + "home_backdrop_far.png")
	var sc: float = maxf(float(w) / far.get_width(), float(h) / far.get_height())
	var fw: int = ceili(far.get_width() * sc)
	var fh: int = ceili(far.get_height() * sc)
	_blend(img, _scaled(far, fw, fh), Vector2i((w - fw) / 2, (h - fh) / 2))
	_add(img, _scaled(_load_png(HOME + "home_rays.png"), 1440, 1800), Vector2i((w - 1440) / 2, 0))
	_blend(img, _load_png(HOME + "home_seabed.png"), Vector2i((w - 1440) / 2, h - 220))
	return img


## The title ribbon fitted into a box (aspect kept, phase2-design.md 2.1 / 5.1): left-aligned when `align` is "left",
## else centred in the box. The title sits on the arch's centre line (file y 75 of 180 at the middle; the band is
## y 30..120 there).
func _ribbon_title(img: Image, text: String, box: Rect2i, cap: float, align: String = "center") -> void:
	var rib: Image = _images["title_ribbon"]
	var s: float = minf(float(box.size.x) / rib.get_width(), float(box.size.y) / rib.get_height())
	var w: int = roundi(rib.get_width() * s)
	var h: int = roundi(rib.get_height() * s)
	var x: int = box.position.x if align == "left" else box.position.x + (box.size.x - w) / 2
	var y: int = box.position.y + (box.size.y - h) / 2
	_blend(img, _scaled(rib, w, h), Vector2i(x, y))
	_put_label(img, text, cap, "#FFFFFF", Vector2(x + w * 0.5, y + h * 75.0 / 180.0), NAVY_HEX, 6.0)


## Home's coin pill, 400 x 96, its right edge at pill_r and its centre line at cy; the amount right-aligned, NO "+"
## (phase2-design.md 2.1 element 2).
func _coin_pill(img: Image, pill_r: int, cy: int, amount: String) -> void:
	var pill: Image = _load_png(HOME + "home_coin_pill.png")
	_blend(img, pill, Vector2i(pill_r - 400, cy - 48))
	_put_label(img, amount, 52.0 * CAP, "#FFFFFF", Vector2(pill_r - 44, cy), NAVY_HEX, 6.0, "right")


# --------------------------------------------------------------------------------------------- Phase 3 helpers

## A creature of a skin set: assets/skins/<set>/<species>_base.png with the Classic open eyes when the canvases match;
## "cs_classic" is the Classic art of assets/creatures/.
func _skin_creature(set_id: String, species: String) -> Image:
	if set_id == "cs_classic":
		return _creature(species, false)
	var base: Image = _load_png(SKINS + set_id + "/" + species + "_base.png")
	var eyes: Image = _load_png(CREATURES + species + "_eyes_open.png")
	if base.get_size() == eyes.get_size():
		_blend(base, eyes, Vector2i.ZERO)
	return base


## The three Skins tabs, 136 x 136, 20 apart, centred on 540 at `y`; the selected one on the gold plate with the icon
## at 80 and 4 px higher (phase2-design.md 4.1), the others at 68.
func _skins_tabs(img: Image, selected: int, y: int) -> void:
	var tabs: Array[String] = ["tab_creatures", "tab_pools", "tab_effects"]
	for i: int in range(3):
		var x: int = 316 + i * 156
		var on: bool = i == selected
		_blend(img, _nine("tab_plate_on" if on else "tab_plate", 136, 136), Vector2i(x, y))
		var icon: int = 80 if on else 68
		_blend_center(img, _images[tabs[i]], Vector2(x + 68, y + (56 if on else 60)), icon, icon)


## One skin card 232 x 280 at (x, y): plate, picture fitted into the 148 box at (116, 88), name 34 at y 190, the state
## line at y 242 (Equipped / Owned / price / locked condition), the badge at the upper right (badge_equipped,
## badge_owned 48, badge_new 96 x 48 at the upper left), a gold outline when selected and locked.
## state: equipped | owned | buy | cant_afford | locked
func _skin_card(img: Image, x: int, y: int, art: Image, name: String, state: String, price: String,
		is_new: bool, selected: bool, progress: String = "") -> void:
	var plate: String = "card_plate"
	if state == "locked" or state == "cant_afford":
		plate = "card_plate_locked"
	elif selected or state == "equipped":
		plate = "card_plate_selected"
	if selected and plate == "card_plate_locked":
		_outlined(img, _images[plate], Vector2i(x, y), 6)
	else:
		_blend(img, _images[plate], Vector2i(x, y))
	var box: int = 148
	if state == "locked":
		_blend_fit(img, _silhouette(art, NAVY, 0.45), Vector2(x + 116, y + 88), roundi(box * 0.9))
		_blend_center(img, _images["state_lock"], Vector2(x + 116 + 50, y + 88 + 46), 44, 44)
	elif state == "cant_afford":
		_blend_fit(img, art, Vector2(x + 116, y + 88), roundi(box * 0.82))
	else:
		_blend_fit(img, art, Vector2(x + 116, y + 88), box)
	_put_label(img, name, 32.0 * CAP, NAVY_HEX, Vector2(x + 116, y + 190))
	var line_y: float = y + 242.0
	match state:
		"equipped":
			_put_label(img, "Equipped", 36.0 * CAP, "#B8860B", Vector2(x + 116, line_y))
			_blend_center(img, _images["badge_equipped"], Vector2(x + 232 - 14 - 24, y + 14 + 24), 48, 48)
		"owned":
			_put_label(img, "Owned", 36.0 * CAP, NAVY_HEX, Vector2(x + 116, line_y))
			_blend_center(img, _images["badge_owned"], Vector2(x + 232 - 14 - 24, y + 14 + 24), 48, 48)
		"locked":
			_put_label(img, progress, 34.0 * CAP, BLUE_TEXT_HEX, Vector2(x + 116, line_y))
		_:
			var colour: String = COIN_SHORT_HEX if state == "cant_afford" else NAVY_HEX
			var pl: Image = _label(price, 40.0 * CAP, colour)
			var pw: int = 40 + 10 + pl.get_width()
			_blend_center(img, _coin(40), Vector2(x + 116 - pw * 0.5 + 20, line_y), 40, 40)
			_put_label(img, price, 40.0 * CAP, colour, Vector2(x + 116 - pw * 0.5 + 50, line_y), "", 0.0, "left")
	if is_new:
		_blend_center(img, _images["badge_new"], Vector2(x + 6 + 48, y + 6 + 24), 96, 48)


## The Skins bottom row at y 1728: Back 296 x 136 at x 64 and the action 632 x 136 at x 384. kind: gold (Buy n),
## cream (Equipped with the check / the locked condition with the lock).
func _skins_action_row(img: Image, kind: String, text: String, price: String = "") -> void:
	var y: int = 1728
	_blend(img, _nine("button_back", 296, 136), Vector2i(64, y))
	_put_label(img, "Back", 56.0 * CAP, NAVY_HEX, Vector2(64 + 148, y + 62))
	var ax: int = 384
	var aw: int = 632
	if kind == "gold":
		_blend(img, _nine("home_play", aw, 136), Vector2i(ax, y))
		var lab: Image = _label(text + "  " + price, 56.0 * CAP, NAVY_HEX)
		var tw: int = 48 + 12 + lab.get_width()
		_blend_center(img, _coin(48), Vector2(ax + aw * 0.5 - tw * 0.5 + 24, y + 60), 48, 48)
		_put_label(img, text + "  " + price, 56.0 * CAP, NAVY_HEX, Vector2(ax + aw * 0.5 - tw * 0.5 + 60, y + 60), "", 0.0, "left")
	else:
		_blend(img, _nine("button_back", aw, 136), Vector2i(ax, y))
		var icon: String = "badge_equipped" if kind == "equipped" else "state_lock"
		var lab2: Image = _label(text, 48.0 * CAP, NAVY_HEX)
		var tw2: int = 52 + 14 + lab2.get_width()
		_blend_center(img, _images[icon], Vector2(ax + aw * 0.5 - tw2 * 0.5 + 26, y + 62), 52, 52)
		_put_label(img, text, 48.0 * CAP, NAVY_HEX, Vector2(ax + aw * 0.5 - tw2 * 0.5 + 66, y + 62), "", 0.0, "left")


## A gold or cream chip button (the Ranking filters): rank_own (selected) or button_back (not), label 34 centred.
func _filter(img: Image, x: int, y: int, w: int, text: String, on: bool) -> void:
	if on:
		_blend(img, _nine("rank_own", w, 112), Vector2i(x, y))
		_put_label(img, text, 34.0 * CAP, NAVY_HEX, Vector2(x + w * 0.5, y + 52))
	else:
		_blend(img, _nine("button_back", w, 112), Vector2i(x, y))
		_put_label(img, text, 34.0 * CAP, NAVY_HEX, Vector2(x + w * 0.5, y + 56))


## The Ranking header: ribbon at the left, the "Test data" chip (debug builds), the board name under it in white.
func _ranking_header(img: Image, with_chip: bool) -> void:
	_ribbon_title(img, "Ranking", Rect2i(40, 24, 560, 120), 40.0 * CAP, "left")
	if with_chip:
		_blend(img, _tinted(_nine("book_chip", 200, 56), GOLD_TINT), Vector2i(640, 56))
		_put_label(img, "Test data", 28.0 * CAP, NAVY_HEX, Vector2(740, 84))
	_put_label(img, "Best endless score", 32.0 * CAP, "#FFFFFF", Vector2(64, 176), NAVY_HEX, 5.0, "left")


## The Ranking bottom: the filter rows (All time / This week / Today at y 1416; Best score / Total stars at y 1544)
## and Back at y 1728.
func _ranking_bottom(img: Image) -> void:
	var y1: int = 1416
	_filter(img, 64, y1, 296, "All time", true)
	_filter(img, 392, y1, 296, "This week", false)
	_filter(img, 720, y1, 296, "Today", false)
	var y2: int = 1544
	_filter(img, 64, y2, 464, "Best score", true)
	_filter(img, 552, y2, 464, "Total stars", false)
	_blend(img, _nine("button_back", 952, 136), Vector2i(64, 1728))
	_put_label(img, "Back", 64.0 * CAP, NAVY_HEX, Vector2(540, 1728 + 62))


## One list row 952 x 112 at (64, y): the medal (72) or the place number at the left (x + 40), the name at x + 136,
## the value right-aligned at x + 952 - 40; own = the gold rank_own.
func _rank_row(img: Image, y: int, place: int, name: String, value: String, alt: bool, own: bool) -> void:
	var id: String = "rank_own" if own else ("rank_row_alt" if alt else "rank_row")
	_blend(img, _nine(id, 952, 112), Vector2i(64, y))
	var cy: float = y + (52.0 if own else 54.0)
	if place >= 1 and place <= 3:
		_blend_center(img, _images["medal_%d" % place], Vector2(64 + 76, cy), 72, 72)
	else:
		_put_label(img, str(place), 40.0 * CAP, NAVY_HEX, Vector2(64 + 76, cy))
	_put_label(img, name, 40.0 * CAP, NAVY_HEX, Vector2(64 + 136, cy), "", 0.0, "left")
	_put_label(img, value, 40.0 * CAP, NAVY_HEX, Vector2(64 + 952 - 40, cy), "", 0.0, "right")


## The podium: steps 2, 1, 3 side by side (304 wide, 20 apart, from x 64) with their bottoms on `floor_y`, a medal 96
## above each top (centre 60 above the slab), the name on the plate (row centre top + 98) and the value in the band
## (top + 173, white with a navy outline).
func _podium(img: Image, floor_y: int, names: PackedStringArray, values: PackedStringArray) -> void:
	var order: Array[int] = [2, 1, 3]
	for i: int in range(3):
		var p: int = order[i]
		var step: Image = _images["podium_%d" % p]
		var x: int = 64 + i * 324
		var top: int = floor_y - step.get_height()
		_blend(img, step, Vector2i(x, top))
		_blend_center(img, _images["medal_%d" % p], Vector2(x + 152, top - 52), 112, 112)
		_put_label(img, names[p - 1], 32.0 * CAP, NAVY_HEX, Vector2(x + 152, top + 98))
		_put_label(img, values[p - 1], 32.0 * CAP, "#FFFFFF", Vector2(x + 152, top + 173), NAVY_HEX, 4.0)


# --------------------------------------------------------------------------------------------- review 1: mocks

func _review_mocks() -> void:
	var s1: Image = _mock_skins_creatures()
	s1.save_png(ProjectSettings.globalize_path(REVIEW + "mock_skins_creatures_1080x1920.png"))
	_vs_before(s1, "before_skins_creatures.png", "mock_skins_creatures_vs_before.png", "Skins, Creatures (equipped + for sale)")
	var s2: Image = _mock_skins_effects_locked()
	s2.save_png(ProjectSettings.globalize_path(REVIEW + "mock_skins_effects_locked_1080x1920.png"))
	_vs_before(s2, "before_skins_effects.png", "mock_skins_effects_locked_vs_before.png", "Skins, Effects (locked earned card selected)")
	var s3: Image = _mock_shop()
	s3.save_png(ProjectSettings.globalize_path(REVIEW + "mock_shop_1080x1920.png"))
	_vs_before(s3, "before_shop.png", "mock_shop_vs_before.png", "Shop (chest strip, one full, one too expensive)")
	var s4: Image = _mock_ranking_list()
	s4.save_png(ProjectSettings.globalize_path(REVIEW + "mock_ranking_list_1080x1920.png"))
	_vs_before(s4, "before_ranking_list.png", "mock_ranking_list_vs_before.png", "Ranking (podium + own row)")
	var s5: Image = _mock_ranking_state("empty")
	s5.save_png(ProjectSettings.globalize_path(REVIEW + "mock_ranking_empty_1080x1920.png"))
	_vs_before(s5, "before_ranking_list.png", "mock_ranking_empty_vs_before.png", "Ranking, empty state")
	var s6: Image = _mock_ranking_state("signed_out")
	s6.save_png(ProjectSettings.globalize_path(REVIEW + "mock_ranking_signed_out_1080x1920.png"))
	_vs_before(s6, "before_ranking_signed_out.png", "mock_ranking_signed_out_vs_before.png", "Ranking, signed out")
	_log("ok   review: six mocks at 1080 x 1920 and their *_vs_before sheets")


func _vs_before(mock: Image, before_file: String, out_file: String, title: String) -> void:
	var before: Image = _load_png(BEFORE + before_file)
	var gap: int = 16
	var bw: int = 540
	var bh: int = roundi(before.get_height() * 540.0 / maxf(before.get_width(), 1.0))
	var sheet: Image = Image.create_empty(bw + 540 + gap * 3, 960 + 64 + gap, false, Image.FORMAT_RGBA8)
	sheet.fill(PAPER)
	_blend(sheet, _scaled(before, bw, bh), Vector2i(gap, 64))
	_blend(sheet, _scaled(mock, 540, 960), Vector2i(gap * 2 + bw, 64))
	_put_label(sheet, "Before", 22.0, NAVY_HEX, Vector2(gap + bw * 0.5, 32))
	_put_label(sheet, title, 22.0, NAVY_HEX, Vector2(gap * 2 + bw + 270, 32))
	sheet.save_png(ProjectSettings.globalize_path(REVIEW + out_file))


## Skins, Creatures tab (1080 x 1920, T = B = 0): ribbon "Skins" in a 560 x 120 box at (40, 24), the coin pill (right
## 1040, centre y 84), the creature stage 952 x 1000 at (64, 168) with the eleven Classic creatures in three rows
## inside the calm middle (radius x 952 / 100 x 0.5, in bubbles like the pool), the three tabs at y 1192 (Creatures
## selected), the card strip at y 1348 (Classic equipped, Candy Shore 800, Neon Reef 800 with NEW), Back + the
## action row at y 1728 ("Equipped" on the cream plate with the gold check).
func _mock_skins_creatures() -> Image:
	var w: int = 1080
	var h: int = 1920
	var img: Image = _deep_water(w, h)
	_ribbon_title(img, "Skins", Rect2i(40, 24, 560, 120), 40.0 * CAP, "left")
	_coin_pill(img, 1040, 84, "2 450")
	var sx: int = 64
	var sy: int = 168
	_blend(img, _images["stage_creatures"], Vector2i(sx, sy))
	# three rows of the set: 4, 4, 3; row centres y 300, 520, 740 of the stage; columns 160 apart around 476
	var rows: Array = [[0, 1, 2, 3], [4, 5, 6, 7], [8, 9, 10]]
	var row_y: Array[int] = [300, 520, 740]
	for r: int in range(3):
		var ids: Array = rows[r]
		var n: int = ids.size()
		for c: int in range(n):
			var i: int = int(ids[c])
			var cx: float = 476.0 + (c - (n - 1) * 0.5) * 190.0
			var radius: float = RADII[i] * 952.0 / 100.0 * 0.5
			radius = clampf(radius, 44.0, 92.0)
			var sprite: int = roundi(radius * 2.0 * 512.0 / 400.0)
			var centre: Vector2 = Vector2(sx + cx, sy + row_y[r])
			var bubble: Image = _bubble(roundi(radius * 2.0))
			_blend_center(img, bubble, centre, bubble.get_width(), bubble.get_height())
			_blend_center(img, _creature(SPECIES[i], false), centre, sprite, sprite)
	_skins_tabs(img, 0, 1192)
	var cy: int = 1348
	_skin_card(img, 64, cy, _skin_creature("cs_classic", "whale"), "Classic", "equipped", "", false, true)
	_skin_card(img, 320, cy, _skin_creature("cs_candy_shore", "whale"), "Candy Shore", "buy", "800", false, false)
	_skin_card(img, 576, cy, _skin_creature("cs_neon_reef", "whale"), "Neon Reef", "buy", "800", true, false)
	_skins_action_row(img, "equipped", "Equipped")
	_log("info mock skins creatures: stage at (%d, %d), tabs y 1192, cards y %d" % [sx, sy, cy])
	return img


## A soft bubble ring of diameter d (the pool's bubble = collider, style-sheet 2a): fill white 12 %, rim white 60 %.
func _bubble(d: int) -> Image:
	var svg: String = '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 400 400">' % [d, d]
	svg += '<circle cx="200" cy="200" r="194" fill="#FFFFFF" fill-opacity="0.12"/>'
	svg += '<circle cx="200" cy="200" r="196" fill="none" stroke="#FFFFFF" stroke-opacity="0.6" stroke-width="8"/>'
	svg += '<path d="M 110.3 124.9 A 196 196 0 0 1 69.6 195.4" fill="none" stroke="#FFFFFF" stroke-opacity="0.95" stroke-width="8" stroke-linecap="round"/></svg>'
	return _svg_image(svg, 1.0)


## Skins, Effects tab, a locked earned card selected: the effect stage with two crabs about to merge at the lit
## centre of the floor and the Classic bubble pop drawn around them, tabs (Effects selected), cards Classic
## (equipped), Sparkle Burst 150, Confetti Pop 150, Pearl Shimmer locked ("Finish the Ocean Book", 7 / 11) selected
## with the gold outline; the action row shows the condition on the cream plate with the lock.
func _mock_skins_effects_locked() -> Image:
	var w: int = 1080
	var h: int = 1920
	var img: Image = _deep_water(w, h)
	_ribbon_title(img, "Skins", Rect2i(40, 24, 560, 120), 40.0 * CAP, "left")
	_coin_pill(img, 1040, 84, "2 450")
	var sx: int = 64
	var sy: int = 168
	_blend(img, _images["stage_effects"], Vector2i(sx, sy))
	# the sample: two crabs (r 42 x 1.6 for the preview) touching on the lit sand, the result's pop ring between them
	var r: float = 42.0 * 1.6
	var sprite: int = roundi(r * 2.0 * 512.0 / 400.0)
	var floor_y: float = sy + 850.0 - r
	for k: int in range(2):
		var c: Vector2 = Vector2(sx + 476.0 + (k - 0.5) * r * 2.0, floor_y)
		var bubble: Image = _bubble(roundi(r * 2.0))
		_blend_center(img, bubble, c, bubble.get_width(), bubble.get_height())
		_blend_center(img, _creature("crab", k == 1), c, sprite, sprite)
	# the Classic effect: a white ring and small pearls
	var ring: Image = _bubble(roundi(r * 4.4))
	_blend_center(img, ring, Vector2(sx + 476.0, floor_y - 10.0), ring.get_width(), ring.get_height())
	for k: int in range(6):
		var a: float = k * TAU / 6.0 - PI * 0.5
		_blend_center(img, _images["sparkle"], Vector2(sx + 476.0 + cos(a) * r * 2.6, floor_y - 10.0 + sin(a) * r * 2.6), 36, 36)
	_skins_tabs(img, 2, 1192)
	var cy: int = 1348
	var fx_classic: Image = _bubble(160)
	var fx_sparkle: Image = _load_png(SKINS + "fx/fx_sparkle_burst/sparkle_star.png")
	var fx_confetti: Image = _load_png(SKINS + "fx/fx_confetti_pop/confetti_square.png")
	var fx_pearl: Image = _load_png(SKINS + "fx/fx_pearl_shimmer/pearl_pair.png")
	# the strip scrolls: the four cards 232 wide, 24 apart, from x 64, clipped to 952
	var strip: Image = Image.create_empty(952, 290, false, Image.FORMAT_RGBA8)
	_skin_card(strip, 0, 4, fx_classic, "Classic", "equipped", "", false, false)
	_skin_card(strip, 256, 4, fx_sparkle, "Sparkle Burst", "buy", "150", false, false)
	_skin_card(strip, 512, 4, fx_confetti, "Confetti Pop", "buy", "150", false, false)
	_skin_card(strip, 768, 4, fx_pearl, "Pearl Shimmer", "locked", "", false, true, "7 / 11")
	_blend(img, strip, Vector2i(64, cy - 4))
	_skins_action_row(img, "locked", "Finish the Ocean Book")
	_log("info mock skins effects: locked earned card (Pearl Shimmer) selected, cards y %d" % cy)
	return img


## The Shop (1080 x 1920): ribbon "Shop" and the coin pill showing 60 coins; three shop_card 952 x 240 at y 168, 432,
## 696 (icon 120 in the well, name 44 at x + 212, the line 30 under it, the owned pips 28 px 8 apart; the gold buy
## button 260 x 112 right-aligned 20 in from the cream edge, centred on the card's y 118): Pop 90 TOO EXPENSIVE
## (price red, the button cream and quiet with the coin and "90"), Shrink 3 / 3 FULL (the button cream, "Full"),
## Wave now 45 affordable (gold button, coin + 45). The daily chest strip 952 x 200 at y 972 ("Daily chest" on the
## cream plate, "Come back in 5 h 12 m"). Back 952 x 136 at y 1728. No close button (decision 2).
func _mock_shop() -> Image:
	var w: int = 1080
	var h: int = 1920
	var img: Image = _deep_water(w, h)
	_ribbon_title(img, "Shop", Rect2i(40, 24, 560, 120), 40.0 * CAP, "left")
	_coin_pill(img, 1040, 84, "60")
	var items: Array = [
		["shop_icon_pop", "Pop", "Remove one piece.", 1, 3, "90", "cant_afford"],
		["shop_icon_shrink", "Shrink", "Make one piece smaller.", 3, 3, "60", "full"],
		["shop_icon_wave", "Wave now", "Sweep the small ones away.", 0, 3, "45", "buy"],
	]
	for i: int in range(items.size()):
		var it: Array = items[i]
		var x: int = 64
		var y: int = 168 + i * 264
		_blend(img, _nine("shop_card", 952, 240), Vector2i(x, y))
		_blend_center(img, _images[str(it[0])], Vector2(x + 108, y + 116), 120, 120)
		var tx: float = x + 212.0
		_put_label(img, str(it[1]), 44.0 * CAP, BLUE_TEXT_HEX, Vector2(tx, y + 72), "", 0.0, "left")
		_put_label(img, str(it[2]), 30.0 * CAP, NAVY_HEX, Vector2(tx, y + 124), "", 0.0, "left")
		# owned pips
		_put_label(img, "Owned", 26.0 * CAP, NAVY_HEX, Vector2(tx, y + 172), "", 0.0, "left")
		var owned_w: int = _label("Owned", 26.0 * CAP, NAVY_HEX).get_width()
		for p: int in range(int(it[4])):
			var pid: String = "pip_on" if p < int(it[3]) else "pip_off"
			_blend_center(img, _images[pid], Vector2(tx + owned_w + 14 + 14 + p * 36, y + 172), 28, 28)
		# the button 260 x 112, right edge at cream right - 20 (cream right = x + 952 - 15)
		var bw: int = 260
		var bx: int = x + 952 - 15 - 20 - bw
		var by: int = y + 118 - 56
		match str(it[6]):
			"buy":
				_blend(img, _nine("home_play", bw, 112), Vector2i(bx, by))
				var pl: Image = _label(str(it[5]), 44.0 * CAP, NAVY_HEX)
				var pw: int = 44 + 10 + pl.get_width()
				_blend_center(img, _coin(44), Vector2(bx + bw * 0.5 - pw * 0.5 + 22, by + 50), 44, 44)
				_put_label(img, str(it[5]), 44.0 * CAP, NAVY_HEX, Vector2(bx + bw * 0.5 - pw * 0.5 + 54, by + 50), "", 0.0, "left")
			"full":
				_blend(img, _nine("button_back", bw, 112), Vector2i(bx, by))
				_put_label(img, "Full", 40.0 * CAP, NAVY_HEX, Vector2(bx + bw * 0.5, by + 52))
			_:
				_blend(img, _nine("button_back", bw, 112), Vector2i(bx, by))
				var pl2: Image = _label(str(it[5]), 44.0 * CAP, COIN_SHORT_HEX)
				var pw2: int = 44 + 10 + pl2.get_width()
				_blend_center(img, _coin(44), Vector2(bx + bw * 0.5 - pw2 * 0.5 + 22, by + 52), 44, 44)
				_put_label(img, str(it[5]), 44.0 * CAP, COIN_SHORT_HEX, Vector2(bx + bw * 0.5 - pw2 * 0.5 + 54, by + 52), "", 0.0, "left")
	# the chest strip: cream plate x 236..584 of 600 -> at 952: x 236..936; rows y 72 / 124
	var cy: int = 972
	_blend(img, _nine("chest_strip", 952, 200), Vector2i(64, cy))
	_put_label(img, "Daily chest", 40.0 * CAP, NAVY_HEX, Vector2(64 + 586, cy + 72))
	_put_label(img, "Come back in 5 h 12 m", 30.0 * CAP, BLUE_TEXT_HEX, Vector2(64 + 586, cy + 124))
	_blend(img, _nine("button_back", 952, 136), Vector2i(64, 1728))
	_put_label(img, "Back", 64.0 * CAP, NAVY_HEX, Vector2(540, 1728 + 62))
	_log("info mock shop: three cards (too expensive / full / buy), chest strip y %d" % cy)
	return img


## Ranking with a podium and the own row (1080 x 1920): header, the podium (2, 1, 3) with its floor at y 656 and the
## medals above (ranks 1..3 are on the podium, so the list starts at rank 4), five rows 952 x 112 8 apart from y 680
## (ranks 4..8; rank 7 is the player and uses the gold own row), the pinned own row at y 1288 ("7  You  45 500",
## the same gold), the filters and Back.
func _mock_ranking_list() -> Image:
	var w: int = 1080
	var h: int = 1920
	var img: Image = _deep_water(w, h)
	_ranking_header(img, true)
	_podium(img, 656, PackedStringArray(["Tester 01", "Tester 02", "Tester 03"]),
			PackedStringArray(["999 999 999", "60 000", "57 100"]))
	var rows: Array = [[4, "Tester 04", "54 200"], [5, "Tester 05", "51 300"], [6, "Tester 06", "48 400"],
			[7, "You", "45 500"], [8, "Tester 08", "42 600"]]
	for i: int in range(rows.size()):
		var r: Array = rows[i]
		var y: int = 680 + i * 120
		_rank_row(img, y, int(r[0]), str(r[1]), str(r[2]), i % 2 == 1, int(r[0]) == 7)
	_rank_row(img, 1288, 7, "You", "45 500", false, true)
	_ranking_bottom(img)
	_log("info mock ranking list: podium floor y 656, rows from y 680, own row pinned at y 1288")
	return img


## Ranking states (1080 x 1920): header, the state scene 952 x 1000 at (64, 220) with the state's creature at
## (540, 560) and its two lines at y 800 / 862 (the second smaller and blue); empty: the puffer, "No scores yet." /
## "Play a round to get on the board."; signed out: the turtle, "Sign in with Google Play Games" / "to see the
## ranking." and "Signing in is optional." then the gold Sign in 952 x 136 at y 1572; the filters stay in the empty
## state, Back at y 1728 in both.
func _mock_ranking_state(state: String) -> Image:
	var w: int = 1080
	var h: int = 1920
	var img: Image = _deep_water(w, h)
	_ranking_header(img, state == "empty")
	_blend(img, _images["state_scene"], Vector2i(64, 220))
	var species: String = "puffer" if state == "empty" else "turtle"
	var pic: int = roundi(140.0 * 2.0 * 512.0 / 400.0)
	_blend_center(img, _creature(species, false), Vector2(540, 560), pic, pic)
	if state == "empty":
		_put_label(img, "No scores yet.", 44.0 * CAP, NAVY_HEX, Vector2(540, 800))
		_put_label(img, "Play a round to get on the board.", 32.0 * CAP, BLUE_TEXT_HEX, Vector2(540, 862))
		_ranking_bottom(img)
	else:
		_put_label(img, "Sign in with Google Play Games", 40.0 * CAP, NAVY_HEX, Vector2(540, 790))
		_put_label(img, "to see the ranking.", 40.0 * CAP, NAVY_HEX, Vector2(540, 846))
		_put_label(img, "Signing in is optional.", 30.0 * CAP, BLUE_TEXT_HEX, Vector2(540, 920))
		_blend(img, _nine("home_play", 952, 136), Vector2i(64, 1572))
		_put_label(img, "Sign in", 64.0 * CAP, NAVY_HEX, Vector2(540, 1572 + 60))
		_blend(img, _nine("button_back", 952, 136), Vector2i(64, 1728))
		_put_label(img, "Back", 64.0 * CAP, NAVY_HEX, Vector2(540, 1728 + 62))
	_log("info mock ranking state: %s" % state)
	return img


# --------------------------------------------------------------------------------------------- review 2: parts

func _parts_sheet() -> void:
	var cols: int = 6
	var cell: Vector2i = Vector2i(330, 330)
	var rows: int = ceili(ASSETS.size() / float(cols))
	var sheet: Image = _gradient_bg(cols * cell.x, rows * cell.y, SHEET_BG_TOP, SHEET_BG_BOTTOM)
	for i: int in range(ASSETS.size()):
		var id: String = ASSETS[i][0]
		var src: Image = _images[id]
		var ox: int = (i % cols) * cell.x
		var oy: int = (i / cols) * cell.y
		# pieces that sit on cream get a cream square behind them
		if id.begins_with("pip") or id.begins_with("badge"):
			sheet.fill_rect(Rect2i(ox + 15, oy + 15, 300, 270), CREAM)
		var s: float = minf(280.0 / src.get_width(), 250.0 / src.get_height())
		s = minf(s, 1.0)
		var dw: int = maxi(roundi(src.get_width() * s), 1)
		var dh: int = maxi(roundi(src.get_height() * s), 1)
		_blend_center(sheet, src, Vector2(ox + 165, oy + 150), dw, dh)
		_put_label(sheet, "%s %dx%d" % [id, src.get_width(), src.get_height()], 18.0, "#FFFFFF", Vector2(ox + 165, oy + 300), NAVY_HEX, 3.0)
	sheet.save_png(ProjectSettings.globalize_path(REVIEW + "parts_sheet.png"))
	# the small marks at display size and half size on their plates (tabs on tab plates, badges on a card, medals
	# at 72 and 96, pips at 28, icons in the well)
	var small: Image = _gradient_bg(960, 420, SHEET_BG_TOP, SHEET_BG_BOTTOM)
	var tabs: Array[String] = ["tab_creatures", "tab_pools", "tab_effects"]
	for i: int in range(3):
		var x: int = 20 + i * 156
		_blend(small, _nine("tab_plate_on" if i == 0 else "tab_plate", 136, 136), Vector2i(x, 20))
		_blend_center(small, _images[tabs[i]], Vector2(x + 68, 20 + (56 if i == 0 else 60)), 80 if i == 0 else 68, 68 if i != 0 else 80)
	for i: int in range(3):
		var x: int = 520 + i * 140
		_blend_center(small, _images["medal_%d" % (i + 1)], Vector2(x + 48, 68), 96, 96)
		_blend_center(small, _images["medal_%d" % (i + 1)], Vector2(x + 110, 90), 72, 72)
	small.fill_rect(Rect2i(20, 180, 920, 220), CREAM)
	_blend_center(small, _images["badge_equipped"], Vector2(60, 220), 48, 48)
	_blend_center(small, _images["badge_owned"], Vector2(120, 220), 48, 48)
	_blend_center(small, _images["badge_new"], Vector2(220, 220), 96, 48)
	for p: int in range(3):
		_blend_center(small, _images["pip_on" if p < 2 else "pip_off"], Vector2(300 + p * 36, 220), 28, 28)
	var icons: Array[String] = ["shop_icon_pop", "shop_icon_shrink", "shop_icon_wave"]
	for i: int in range(3):
		_blend_center(small, _images[icons[i]], Vector2(460 + i * 150, 290), 120, 120)
	_put_label(small, "tabs at 80 / 68, medals at 96 / 72, badges 48, NEW 96 x 48, pips 28, shop icons 120", 18.0, NAVY_HEX, Vector2(480, 390))
	small.save_png(ProjectSettings.globalize_path(REVIEW + "marks_sheet.png"))
	_log("ok   review: parts_sheet.png, marks_sheet.png")


# --------------------------------------------------------------------------------------------- review 3: panels

func _panel_sheet() -> void:
	var ids: Array[String] = ["shop_card", "chest_strip", "rank_row", "rank_row_alt", "rank_own"]
	var widths: Array[int] = [400, 700, 952]
	var total_h: int = 20
	for id: String in ids:
		var src: Image = _images[id]
		var hh: int = mini(src.get_height(), 240)
		total_h += 44 + (hh + 16) * widths.size()
	var sheet: Image = _gradient_bg(1000, total_h, SHEET_BG_TOP, SHEET_BG_BOTTOM)
	var y: int = 20
	for id: String in ids:
		var src: Image = _images[id]
		var m: Array = NINE[id]
		var hh: int = mini(src.get_height(), 240)
		_put_label(sheet, "%s  (nine-patch L %d T %d R %d B %d)  at 400 / 700 / 952" % [id, m[0], m[1], m[2], m[3]],
				20.0, "#FFFFFF", Vector2(20, y + 18), NAVY_HEX, 3.0, "left")
		y += 44
		for wd: int in widths:
			var cw: int = maxi(wd, int(m[0]) + int(m[2]) + 8)
			var ch: int = maxi(hh, int(m[1]) + int(m[3]) + 8)
			_blend(sheet, _nine(id, cw, ch), Vector2i(20, y))
			y += hh + 16
	sheet.save_png(ProjectSettings.globalize_path(REVIEW + "panels_stretch_sheet.png"))
	_log("ok   review: panels_stretch_sheet.png")
