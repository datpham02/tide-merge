extends SceneTree
## SOU-230 (UI revamp Phase 2: My Aquarium and Ocean Book art) task-local export, check and review renderer.
## Artwork production script (game-artist, kind 3), started from art_src/home/tools/export_home.gd: deterministic
## (no random numbers, no network, no clock in the output). It reads only res://art_src/phase2/*.svg, the game's font
## res://assets/ui/fonts/Fredoka-Variable.ttf (+ its OFL.txt), the creature PNGs of res://assets/creatures/, the decor
## PNGs of res://assets/aquarium/decor/, the Home art of res://assets/ui/art/home/ (deep water, rays, seabed, the coin
## pill and icon_plus for the mocks) and the three before pictures of res://docs/design/phase2-revamp/, and writes only
## into the Task's write set:
##   res://assets/ui/art/phase2/*.png            runtime art (+ a .import sidecar when none exists yet)
##   res://art_src/review/SOU-phase2/*.png, preflight.txt   review sheets and the check report
## Never loaded by the game (art_src/ has a .gdignore).
##
## Run from the repository root, then import so the new PNGs get their .import sidecars processed:
##   godot --headless --path . --script res://art_src/phase2/tools/export_phase2.gd
##   godot --headless --path . --import
## Exit code 1 on any failed check.
##
## Checks (each failure is printed and counted), the Home set plus the fade test:
##   every SVG has no <text>, <tspan>, <textPath>, <image>, <foreignObject> or font-family; each PNG has its expected
##   size; no side above 2048; the four tank backdrops (952 x 1800, phase2-design.md 2.3: bottom-anchored, top-cropped)
##   are opaque at the top centre and at the two crop rows (y 724 and 904, the top edge of a 1076 and an 896 tank)
##   and transparent at both top corners (the rx 48 clip); every other file has a transparent top-left pixel; FADE:
##   every file that is meant to fade is fully transparent along the borders it fades on (tank_light left / right /
##   bottom; the two front corners, select_mark and sparkle on all four); the total runtime weight is at most 4 MB;
##   the font licence file exists; the font weight axis took effect (stem check).
## Round 2 (Board review 2026-12-17): the mocks follow docs/design/phase2-revamp/phase2-design.md (2.1, 2.2, 4.3, 5.1,
##   5.2) at 1080 x 1920 with T = B = 0; the tank is clipped to a radius 48 rounded rectangle; the coin is the real
##   assets/ui/icons/m2/coin_small.svg; the coin pill has no "+"; labels are centred on their cap height.

const SRC: String = "res://art_src/phase2/"
const OUT: String = "res://assets/ui/art/phase2/"
const REVIEW: String = "res://art_src/review/SOU-phase2/"
const FONT_PATH: String = "res://assets/ui/fonts/Fredoka-Variable.ttf"
const FONT_LICENCE: String = "res://assets/ui/fonts/OFL.txt"
const CREATURES: String = "res://assets/creatures/"
const DECOR: String = "res://assets/aquarium/decor/"
const HOME: String = "res://assets/ui/art/home/"
const COIN_SVG: String = "res://assets/ui/icons/m2/coin_small.svg"
const BEFORE: String = "res://docs/design/phase2-revamp/"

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
	["tank_frame2", "tank_frame2.svg", 1.0, 480, 480, false],
	["tank_back_blue_lagoon", "tank_back_blue_lagoon.svg", 1.0, 952, 1800, false],
	["tank_back_sunset_reef", "tank_back_sunset_reef.svg", 1.0, 952, 1800, false],
	["tank_back_deep_blue", "tank_back_deep_blue.svg", 1.0, 952, 1800, false],
	["tank_back_kelp_forest", "tank_back_kelp_forest.svg", 1.0, 952, 1800, false],
	["tank_light", "tank_light.svg", 0.5, 476, 360, false],
	["tank_front_left", "tank_front_left.svg", 1.0, 260, 420, false],
	["tank_front_right", "tank_front_right.svg", 1.0, 260, 420, false],
	["tab_plate", "tab_plate.svg", 1.0, 160, 168, false],
	["tab_plate_on", "tab_plate_on.svg", 1.0, 160, 168, false],
	["tab_plants", "tab_plants.svg", 1.0, 160, 160, true],
	["tab_coral", "tab_coral.svg", 1.0, 160, 160, true],
	["tab_shells", "tab_shells.svg", 1.0, 160, 160, true],
	["tab_fun", "tab_fun.svg", 1.0, 160, 160, true],
	["tab_backdrops", "tab_backdrops.svg", 1.0, 160, 160, true],
	["tab_trophies", "tab_trophies.svg", 1.0, 160, 160, true],
	["card_plate", "card_plate.svg", 1.0, 232, 280, false],
	["card_plate_selected", "card_plate_selected.svg", 1.0, 232, 280, false],
	["card_plate_locked", "card_plate_locked.svg", 1.0, 232, 280, false],
	["state_owned", "state_owned.svg", 1.0, 96, 96, true],
	["state_place", "state_place.svg", 1.0, 96, 96, true],
	["state_in_tank", "state_in_tank.svg", 1.0, 96, 96, true],
	["state_lock", "state_lock.svg", 1.0, 96, 96, true],
	["select_mark", "select_mark.svg", 1.0, 320, 120, false],
	["book_card_small", "book_card_small.svg", 1.0, 296, 296, false],
	["book_card_medium", "book_card_medium.svg", 1.0, 296, 296, false],
	["book_card_big", "book_card_big.svg", 1.0, 296, 296, false],
	["book_card_giant", "book_card_giant.svg", 1.0, 296, 296, false],
	["book_card_locked", "book_card_locked.svg", 1.0, 296, 296, false],
	["book_chip", "book_chip.svg", 1.0, 120, 48, false],
	["book_header", "book_header.svg", 1.0, 400, 120, false],
	["book_header_gold", "book_header_gold.svg", 1.0, 400, 120, false],
	["book_bar_track", "book_bar_track.svg", 1.0, 200, 40, false],
	["book_bar_fill", "book_bar_fill.svg", 1.0, 200, 40, false],
	["book_stage_small", "book_stage_small.svg", 1.0, 760, 700, false],
	["book_stage_medium", "book_stage_medium.svg", 1.0, 760, 700, false],
	["book_stage_big", "book_stage_big.svg", 1.0, 760, 700, false],
	["book_stage_giant", "book_stage_giant.svg", 1.0, 760, 700, false],
	["book_note", "book_note.svg", 1.0, 952, 180, false],
	["book_stat_tile", "book_stat_tile.svg", 1.0, 200, 120, false],
	["seal_new", "seal_new.svg", 1.0, 128, 128, true],
	["sparkle", "sparkle.svg", 1.0, 64, 64, true],
	["title_ribbon", "title_ribbon.svg", 1.0, 728, 180, true],
	["panel_cream", "panel_cream.svg", 1.0, 400, 400, false],
	["button_back", "button_back.svg", 1.0, 360, 140, false],
	["button_back_pressed", "button_back_pressed.svg", 1.0, 360, 140, false],
	["button_arrow", "button_arrow.svg", 1.0, 160, 168, false],
	["button_arrow_pressed", "button_arrow_pressed.svg", 1.0, 160, 168, false],
]

## Nine-patch margins [left, top, right, bottom] (art_src/phase2/README.md repeats them).
const NINE: Dictionary = {
	"tank_frame2": [96, 96, 96, 104],
	"tab_plate": [44, 44, 44, 60],
	"tab_plate_on": [44, 44, 44, 60],
	"card_plate": [40, 40, 40, 48],
	"card_plate_selected": [40, 40, 40, 48],
	"card_plate_locked": [40, 40, 40, 48],
	"book_chip": [24, 20, 24, 26],
	"book_header": [60, 48, 60, 60],
	"book_header_gold": [60, 48, 60, 60],
	"book_bar_track": [20, 18, 20, 18],
	"book_bar_fill": [16, 14, 16, 14],
	"book_stat_tile": [40, 36, 40, 44],
	"panel_cream": [60, 60, 60, 72],
	"button_back": [72, 56, 72, 74],
	"button_back_pressed": [72, 56, 72, 74],
}

## Files that fade out: the borders that must be fully transparent.
const FADE: Dictionary = {
	"tank_light": ["left", "right", "bottom"],
	"tank_front_left": ["left", "right", "top", "bottom"],
	"tank_front_right": ["left", "right", "top", "bottom"],
	"select_mark": ["left", "right", "top", "bottom"],
	"sparkle": ["left", "right", "top", "bottom"],
}

const BACKDROPS: Array[String] = ["tank_back_blue_lagoon", "tank_back_sunset_reef", "tank_back_deep_blue", "tank_back_kelp_forest"]
const FORBIDDEN: Array[String] = ["<text", "<tspan", "<textPath", "<image", "<foreignObject", "font-family"]

const SPECIES: Array[String] = ["plankton", "shrimp", "crab", "clownfish", "puffer", "turtle", "octopus", "dolphin",
		"shark", "whale", "blue_whale"]
const NAMES: Array[String] = ["Plankton", "Shrimp", "Crab", "Clownfish", "Puffer", "Turtle", "Octopus", "Dolphin",
		"Shark", "Whale", "Blue whale"]
## The hint plurals of scripts/ui/ocean_book/book_entries.gd ("Merge two Whales.").
const PLURALS: Array[String] = ["Plankton", "Shrimp", "Crabs", "Clownfish", "Puffers", "Turtles", "Octopuses",
		"Dolphins", "Sharks", "Whales", "Blue whales"]
## data/balance.json creature radii (pool units); the tank resident radius is radius x 952 / 100 x 0.6.
const RADII: Array[float] = [4.5, 5.8, 7.4, 9.3, 11.5, 13.8, 16.2, 18.8, 21.5, 24.3, 27.5]
const GROUP_OF_SIZE: Array[String] = ["small", "small", "small", "small", "medium", "medium", "medium", "big", "big",
		"giant", "giant"]
const GROUP_WORD: Dictionary = {"small": "Small", "medium": "Medium", "big": "Big", "giant": "Giant"}
const GROUP_TINT: Dictionary = {
	"small": Color("#4FD3E6"), "medium": Color("#FF7A8A"), "big": Color("#A66BE0"), "giant": Color("#FFC531"),
}

const TANK_W: int = 952
const DECOR_SCALE: float = 0.4053
const SAND_PX: float = 147.0
## phase2-design.md 3.2 (index = size - 1): scale per group, lane as a share of the water height (body centre),
## start x in % of the tank width, direction (+1 right).
const RES_SCALE: Array[float] = [0.75, 0.75, 0.75, 0.75, 0.6, 0.6, 0.6, 0.52, 0.52, 0.46, 0.46]
const RES_LANE: Array[float] = [0.100, 0.207, 0.100, 0.207, 0.345, 0.345, 0.500, 0.500, 0.695, 0.695, 0.880]
const RES_START: Array[float] = [20.0, 45.0, 70.0, 90.0, 15.0, 62.0, 40.0, 85.0, 20.0, 62.0, 87.0]
const RES_DIR: Array[int] = [1, -1, 1, -1, 1, 1, -1, -1, 1, 1, -1]
## phase2-design.md 5.1 picture radius by group is 80 / 90 / 100 / 108; the card's window is r 94 (centre (148, 118)),
## so the mock caps the ladder at the window: 80 / 88 / 92 / 94 (flagged in the handoff).
const BOOK_PIC_R: Dictionary = {"small": 80, "medium": 88, "big": 92, "giant": 94}
const COIN_SHORT_HEX: String = "#B3122E"
const BLUE_TEXT_HEX: String = "#1F5FAA"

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
	_log("export_phase2 (SOU-230)")
	if _setup_font():
		_export_all()
		if _errors == 0:
			_review_mocks()
			_parts_sheet()
			_backdrops_sheet()
			_panel_sheet()
	_log("RESULT: %d error(s)" % _errors)
	var f: FileAccess = FileAccess.open(REVIEW + "preflight.txt", FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(_report) + "\n")
		f.close()
	quit(1 if _errors > 0 else 0)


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
		if id in BACKDROPS:
			# opaque at the top centre and along the two crop rows (phase2-design.md 2.3: bottom-anchored, the top
			# edge of a 1076 tank is y 724, of an 896 tank y 904), transparent at both top corners (clipped rx 48)
			var w: int = img.get_width()
			var h: int = img.get_height()
			var bad: int = 0
			for y: int in [2, h - 1076, h - 896]:
				for x: int in [60, w / 4, w / 2, w * 3 / 4, w - 60]:
					if img.get_pixel(x, y).a < 0.999:
						bad += 1
			if bad > 0:
				_fail("%s: %d sampled pixels of rows 2, %d and %d are not opaque" % [id, bad, h - 1076, h - 896])
			var corner_r: float = img.get_pixel(w - 1, 0).a
			if corner > 0.0 or corner_r > 0.0:
				_fail("%s: a top corner pixel is not transparent (alpha %.2f, %.2f)" % [id, corner, corner_r])
			else:
				_log("ok   %s: opaque at the top and the crop rows, top corners clear; top centre %s, crop rows %s / %s" \
						% [id, img.get_pixel(w / 2, 2).to_html(false), img.get_pixel(w / 2, h - 1076).to_html(false),
						img.get_pixel(w / 2, h - 896).to_html(false)])
		elif corner > 0.0:
			_fail("%s: top-left pixel is not transparent (alpha %.2f)" % [id, corner])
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


# --------------------------------------------------------------------------------------------- review 1: mocks

func _review_mocks() -> void:
	var aq: Image = _mock_aquarium()
	aq.save_png(ProjectSettings.globalize_path(REVIEW + "mock_aquarium_1080x1920.png"))
	_vs_before(aq, "before_aquarium.png", "mock_aquarium_vs_before.png", "Aquarium")
	var list_mix: Image = _mock_book_list(9, true)
	list_mix.save_png(ProjectSettings.globalize_path(REVIEW + "mock_book_list_1080x1920.png"))
	_vs_before(list_mix, "before_book_list.png", "mock_book_list_vs_before.png", "Book list (9 / 11, 2 new, 2 locked)")
	var list_full: Image = _mock_book_list(11, false)
	list_full.save_png(ProjectSettings.globalize_path(REVIEW + "mock_book_list_full_1080x1920.png"))
	_vs_before(list_full, "before_book_list.png", "mock_book_list_full_vs_before.png", "Book list at 11 / 11")
	var page: Image = _mock_book_page(10, true)
	page.save_png(ProjectSettings.globalize_path(REVIEW + "mock_book_page_giant_1080x1920.png"))
	_vs_before(page, "before_book_page.png", "mock_book_page_giant_vs_before.png", "Book page, Whale (Giant)")
	var locked: Image = _mock_book_page(11, false)
	locked.save_png(ProjectSettings.globalize_path(REVIEW + "mock_book_page_locked_1080x1920.png"))
	_vs_before(locked, "before_book_page.png", "mock_book_page_locked_vs_before.png", "Book page, locked (Blue whale)")
	_log("ok   review: five mocks at 1080 x 1920 and their *_vs_before sheets")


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


## My Aquarium at 1080 x 1920, T = B = 0 (phase2-design.md 2.1 / 2.2): ribbon in a 560 x 120 box at (40, 24), the coin
## pill (right 1040, centre y 84, no "+"), the tank x 64..1016 / y 168..1244 (1076 tall, water 929) with Blue Lagoon
## bottom-anchored and top-cropped, clipped to radius 48, the light in a 952 x 600 box at the top, the 11 residents
## on the six rows of 3.2 (body centre on the lane, start x, facing their direction; no bubble), four decor items
## on the sand (the chest selected: one gold outline and the landing mark of 4.2), the two front corners in their
## 260 x 420 boxes 16 px in, the frame; the six tabs 136 x 136 at y 1268 (Shells and rocks selected: gold plate,
## icon 80; the others icon 68); the card strip at y 1424 with the four states of 4.3; Back 952 x 136 at y 1728.
func _mock_aquarium() -> Image:
	var w: int = 1080
	var h: int = 1920
	var img: Image = _deep_water(w, h)
	_ribbon_title(img, "My Aquarium", Rect2i(40, 24, 560, 120), 40.0 * CAP, "left")
	_coin_pill(img, 1040, 84, "2 450")
	# ---- the tank, composed on its own canvas and clipped to the glass
	var tx: int = 64
	var ty: int = 168
	var th: int = 1076
	var tank: Image = Image.create_empty(TANK_W, th, false, Image.FORMAT_RGBA8)
	var back: Image = _images["tank_back_blue_lagoon"]
	var crop: int = back.get_height() - th
	_blend(tank, back.get_region(Rect2i(0, crop, TANK_W, th)), Vector2i.ZERO)
	_add(tank, _scaled(_images["tank_light"], 952, 600), Vector2i.ZERO)
	var water_h: float = th - SAND_PX
	var sand_top: float = th - SAND_PX
	for i: int in range(11):
		var radius: float = RADII[i] * TANK_W / 100.0 * RES_SCALE[i]
		var sprite: int = roundi(radius * 2.0 * 512.0 / 400.0)
		var c: Vector2 = Vector2(RES_START[i] * TANK_W / 100.0, RES_LANE[i] * water_h)
		_blend_body(tank, _creature(SPECIES[i], RES_DIR[i] < 0), c, sprite)
	# decor on the sand: pivot (256, 488) of the 512 canvas at (x, sand_top + 50); the chest is selected
	var ds: float = TANK_W * DECOR_SCALE / 512.0
	var foot: float = sand_top + 50.0
	var side: int = roundi(512.0 * ds)
	var decor: Array = [["kelp", 150], ["treasure_chest", 360], ["coral_castle", 640], ["starfish", 850]]
	for d: Array in decor:
		var id: String = d[0]
		var px: float = float(d[1])
		var art: Image = _scaled(_load_png(DECOR + id + ".png"), side, side)
		var pos: Vector2i = Vector2i(roundi(px - 256.0 * ds), roundi(foot - 488.0 * ds))
		if id == "treasure_chest":
			# the landing mark: 1.4 x the item's width by 0.25 x that, alpha 0.7, under the item at its base
			var item_w: int = art.get_used_rect().size.x
			var mw: int = maxi(roundi(item_w * 1.4), 120)
			var mh: int = maxi(roundi(mw * 0.25), 30)
			var mark: Image = _scaled(_images["select_mark"], mw, mh)
			for yy: int in range(mark.get_height()):
				for xx: int in range(mark.get_width()):
					var mc: Color = mark.get_pixel(xx, yy)
					mark.set_pixel(xx, yy, Color(mc.r, mc.g, mc.b, mc.a * 0.7))
			_blend_center(tank, mark, Vector2(px, foot + 6.0), mw, mh)
			_outlined(tank, art, pos, 6)
		else:
			_blend(tank, art, pos)
	# the glow jelly lamp in the water (pivot = canvas centre), its glow behind it
	var lamp_c: Vector2 = Vector2(860, 560)
	_blend(tank, _scaled(_load_png(DECOR + "glow_jelly_glow.png"), side, side), Vector2i(roundi(lamp_c.x - side * 0.5), roundi(lamp_c.y - side * 0.5)))
	_blend(tank, _scaled(_load_png(DECOR + "glow_jelly.png"), side, side), Vector2i(roundi(lamp_c.x - side * 0.5), roundi(lamp_c.y - side * 0.5)))
	# front corners (260 x 420 boxes, 16 px in from the inner edge), the clip, then the frame over everything
	_blend(tank, _images["tank_front_left"], Vector2i(16, th - 16 - 420))
	_blend(tank, _images["tank_front_right"], Vector2i(TANK_W - 16 - 260, th - 16 - 420))
	_round_clip(tank, 48)
	_blend(img, tank, Vector2i(tx, ty))
	_blend(img, _nine("tank_frame2", TANK_W, th), Vector2i(tx, ty))
	# ---- tabs: six 136 x 136 chips, 20 apart (916 wide, centred), top 1268; the third (Shells and rocks) selected
	var tabs: Array[String] = ["tab_plants", "tab_coral", "tab_shells", "tab_fun", "tab_backdrops", "tab_trophies"]
	var tab_y: int = 1268
	for i: int in range(6):
		var x: int = 82 + i * 156
		var on: bool = i == 2
		_blend(img, _nine("tab_plate_on" if on else "tab_plate", 136, 136), Vector2i(x, tab_y))
		var icon: int = 80 if on else 68
		_blend_center(img, _images[tabs[i]], Vector2(x + 68, tab_y + (56 if on else 60)), icon, icon)
	# ---- the card strip: 232 x 280, 24 apart, from x 64, top 1424, clipped to the strip's 952 width (it scrolls)
	# [plate, decor, name, state, count text, in tank, price text]; state: owned | place | buy | cant_afford
	var card_y: int = 1424
	var cards: Array = [
		["card_plate", "pebbles", "Pebbles", "owned", "3/3", true, ""],
		["card_plate", "starfish", "Starfish", "place", "1/3", true, ""],
		["card_plate", "spiral_shell", "Spiral shell", "buy", "", false, "40"],
		["card_plate_locked", "mossy_rock", "Mossy rock", "cant_afford", "", false, "90"],
	]
	var strip: Image = Image.create_empty(TANK_W, 280, false, Image.FORMAT_RGBA8)
	for i: int in range(cards.size()):
		var c: Array = cards[i]
		var x: int = i * 256
		_blend(strip, _images[c[0]], Vector2i(x, 0))
		# picture box 176 x 148 at top 14, centred (box x 28..204, y 14..162)
		var pic_box: int = 148
		var art: Image = _load_png(DECOR + str(c[1]) + ".png")
		if str(c[3]) == "cant_afford":
			pic_box = roundi(148 * 0.78)
		_blend_fit(strip, art, Vector2(x + 116, 88), pic_box)
		if bool(c[5]):
			_blend_center(strip, _images["state_in_tank"], Vector2(x + 172, 46), 36, 36)
		if str(c[4]) != "":
			# the count chip 72 x 36, right at card right - 14, bottom at y 162, "n/max" 26 navy
			_blend(strip, _tinted(_nine("book_chip", 72, 36), CREAM), Vector2i(x + 146, 126))
			_put_label(strip, str(c[4]), 26.0 * CAP, NAVY_HEX, Vector2(x + 182, 144))
		_put_label(strip, str(c[2]), 34.0 * CAP, NAVY_HEX, Vector2(x + 116, 190))
		# the state line at y 218, 48 tall, centred: icon 44 + text 40
		var line_y: float = 242.0
		match str(c[3]):
			"owned", "place":
				var icon_id: String = "state_owned" if str(c[3]) == "owned" else "state_place"
				var word: String = "Owned" if str(c[3]) == "owned" else "Place"
				var lab: Image = _label(word, 40.0 * CAP, NAVY_HEX)
				var lw: int = 44 + 10 + lab.get_width()
				_blend_center(strip, _images[icon_id], Vector2(x + 116 - lw * 0.5 + 22, line_y), 44, 44)
				_put_label(strip, word, 40.0 * CAP, NAVY_HEX, Vector2(x + 116 - lw * 0.5 + 54, line_y), "", 0.0, "left")
			_:
				var colour: String = COIN_SHORT_HEX if str(c[3]) == "cant_afford" else NAVY_HEX
				var price: Image = _label(str(c[6]), 44.0 * CAP, colour)
				var pw: int = 44 + 10 + price.get_width()
				_blend_center(strip, _coin(44), Vector2(x + 116 - pw * 0.5 + 22, line_y), 44, 44)
				_put_label(strip, str(c[6]), 44.0 * CAP, colour, Vector2(x + 116 - pw * 0.5 + 54, line_y), "", 0.0, "left")
	_blend(img, strip, Vector2i(64, card_y))
	# ---- Back 952 x 136 at y 1728 (label centred in the visible body, which sits 4 px above the box centre)
	_blend(img, _nine("button_back", 952, 136), Vector2i(64, 1728))
	_put_label(img, "Back", 64.0 * CAP, NAVY_HEX, Vector2(540, 1728 + 62))
	_log("info mock aquarium: tank %d x %d at (%d, %d), 11 residents on the 3.2 rows, 4 decor + lamp (chest selected), tabs y %d, cards y %d" \
			% [TANK_W, th, tx, ty, tab_y, card_y])
	return img


## The Book list (phase2-design.md 5.1, 1080 x 1920, T = B = 0): ribbon in a 640 x 130 box at the top, the header
## 952 x 120 at y 170 ("n / 11" 52 px at x + 32; the bar 520 x 36 right-aligned, the fill clipped to n / 11; gold
## with the crown and the shine's sparkles at 11 / 11), the grid of 296 cards, 32 apart, from y 314 on Home's water
## (no panel), Back 952 x 136 at y 1728. Cards: the group chip 112 x 36 at (12, 12) tinted in the group colour
## with white outlined text (approved by the Board), the picture in the card's round window, the name 42 px on the
## plate, seal_new 64 at the top right while new; locked: the navy silhouette, "???", the lock at the lower right.
func _mock_book_list(seen: int, with_new: bool) -> Image:
	var w: int = 1080
	var h: int = 1920
	var img: Image = _deep_water(w, h)
	_ribbon_title(img, "Ocean Book", Rect2i(220, 24, 640, 130), 46.0 * CAP)
	var full: bool = seen >= 11
	var hx: int = 64
	var hy: int = 170
	_blend(img, _nine("book_header_gold" if full else "book_header", 952, 120), Vector2i(hx, hy))
	var num_x: float = hx + 32
	if full:
		_blend_center(img, _load_png(HOME + "icon_crown.png"), Vector2(num_x + 20, hy + 60), 40, 40)
		num_x += 52
	_put_label(img, "%d / 11" % seen, 52.0 * CAP, NAVY_HEX, Vector2(num_x, hy + 60), "", 0.0, "left")
	var bar_x: int = hx + 920 - 520
	var bar_y: int = hy + 60 - 18
	_blend(img, _nine("book_bar_track", 520, 36), Vector2i(bar_x, bar_y))
	var fill_w: int = roundi(520.0 * seen / 11.0)
	if fill_w > 0:
		var fill: Image = _nine("book_bar_fill", 520, 36)
		_blend(img, fill.get_region(Rect2i(0, 0, fill_w, 36)), Vector2i(bar_x, bar_y))
	if full:
		for i: int in range(8):
			_blend_center(img, _images["sparkle"], Vector2(hx + 60 + 120 * i, hy + (30 if i % 2 == 0 else 90)), 44, 44)
	for i: int in range(11):
		var col: int = i % 3
		var row: int = i / 3
		var x: int = 64 + col * 328
		var y: int = 314 + row * 328
		var size_n: int = i + 1
		var unlocked: bool = size_n <= seen
		var is_new: bool = with_new and unlocked and size_n > seen - 2
		var group: String = GROUP_OF_SIZE[i]
		_blend(img, _images["book_card_" + group if unlocked else "book_card_locked"], Vector2i(x, y))
		var creature: Image = _creature(SPECIES[i], false)
		var pic: int = roundi(float(BOOK_PIC_R[group]) * 2.0 * 512.0 / 400.0)
		if unlocked:
			_blend_center(img, creature, Vector2(x + 148, y + 118), pic, pic)
		else:
			_blend_center(img, _silhouette(creature, NAVY, 0.45), Vector2(x + 148, y + 118), pic, pic)
			_blend_center(img, _images["state_lock"], Vector2(x + 148 + 58, y + 118 + 58), 44, 44)
		# the group chip 112 x 36 at (12, 12), tinted in the group colour (grey on a locked card), white text 24
		var tint: Color = GROUP_TINT[group] if unlocked else Color("#8FA6C2")
		_blend(img, _tinted(_nine("book_chip", 112, 36), tint), Vector2i(x + 12, y + 12))
		_put_label(img, GROUP_WORD[group], 24.0 * CAP, "#FFFFFF", Vector2(x + 12 + 56, y + 12 + 18), NAVY_HEX, 3.0)
		_put_label(img, NAMES[i] if unlocked else "???", 42.0 * CAP, NAVY_HEX, Vector2(x + 148, y + 242))
		if is_new:
			_blend_center(img, _images["seal_new"], Vector2(x + 296 - 6 - 32, y + 6 + 32), 64, 64)
	_blend(img, _nine("button_back", 952, 136), Vector2i(64, 1728))
	_put_label(img, "Back", 64.0 * CAP, NAVY_HEX, Vector2(540, 1728 + 62))
	_log("info mock book list: seen %d, new %s, header %s" % [seen, str(with_new), "gold" if full else "cream"])
	return img


## A Book page (phase2-design.md 5.2, 1080 x 1920, T = B = 0): the ribbon with the name in a 640 x 130 box, the panel
## 1000 x 1534 at y 170, the stage 760 x 700 at y 194 with the creature at its centre at the 5.2 radius (312; a navy
## silhouette and the lock on a locked page), the size chip 320 x 56 at y 910 (cream; "Size n of 11" 36 navy), the
## note 952 x 180 at y 982 with the fact (or the hint), three stat tiles 296 x 150 at y 1186 ("---" on the data
## tiles and the reward at 0.85 without the check when locked), the nav row at y 1728: arrow, Back 608, arrow.
func _mock_book_page(size_n: int, unlocked: bool) -> Image:
	var w: int = 1080
	var h: int = 1920
	var img: Image = _deep_water(w, h)
	var i: int = size_n - 1
	var group: String = GROUP_OF_SIZE[i]
	_ribbon_title(img, NAMES[i] if unlocked else "???", Rect2i(220, 24, 640, 130), 46.0 * CAP)
	var panel_h: int = 1534
	_blend(img, _nine("panel_cream", 1000, panel_h), Vector2i(40, 170))
	var stage_y: int = 194
	_blend(img, _images["book_stage_" + group], Vector2i(160, stage_y))
	var creature: Image = _creature(SPECIES[i], false)
	var pic: int = roundi(312.0 * 2.0 * 512.0 / 400.0)
	var sc: Vector2 = Vector2(540, stage_y + 350)
	if unlocked:
		_blend_center(img, creature, sc, pic, pic)
		_blend_center(img, _images["sparkle"], Vector2(540 + 250, stage_y + 120), 48, 48)
		_blend_center(img, _images["sparkle"], Vector2(540 - 270, stage_y + 420), 32, 32)
	else:
		_blend_center(img, _silhouette(creature, NAVY, 0.5), sc, pic, pic)
		_blend_center(img, _images["state_lock"], sc, 96, 96)
	# the size chip
	var chip_y: int = stage_y + 700 + 16
	_blend(img, _tinted(_nine("book_chip", 320, 56), CREAM), Vector2i(380, chip_y))
	_put_label(img, "Size %d of 11" % size_n, 36.0 * CAP, NAVY_HEX, Vector2(540, chip_y + 28))
	# the note (a fixed picture with its tail at the top centre)
	var note_y: int = chip_y + 56 + 16
	_blend(img, _images["book_note"], Vector2i(64, note_y))
	var facts: PackedStringArray = PackedStringArray([
		"Plankton are tiny drifters, and the ocean's food starts with them.", "Shrimp flick their tails to zip backwards.",
		"Crabs walk sideways, and they are very good at it.", "Clownfish hide in anemones that would sting other fish.",
		"A startled puffer gulps water and puffs up like a ball.", "A resting sea turtle can hold its breath for hours.",
		"An octopus has three hearts and eight clever arms.", "Each dolphin has its own whistle, a bit like a name.",
		"Sharks are older than trees, and most are shy of people.", "A whale's song can travel for many miles underwater.",
		"The blue whale is the biggest animal that has ever lived.",
	])
	var lines: PackedStringArray
	if unlocked:
		lines = _wrap(facts[i], 38.0 * CAP, 856.0, 2)
	else:
		lines = PackedStringArray(["Merge two %s." % PLURALS[i - 1], "Keep merging!"])
	for li: int in range(lines.size()):
		var cy: float = note_y + 100 - (lines.size() - 1) * 26.0 + li * 52.0
		_put_label(img, lines[li], 38.0 * CAP, NAVY_HEX, Vector2(540, cy))
	# the three stat tiles 296 x 150, 32 apart: caption 30 above the value 40; the Reward tile shows the check, the
	# real coin and "+n" (locked: "---" on the data tiles, the reward at 0.85 without the check)
	var tiles_y: int = note_y + 180 + 24
	var tiles: Array = [["First reached", "17 Dec 2026" if unlocked else "---"], ["Made", "3 times" if unlocked else "---"],
			["Reward", "+40"]]
	for t: int in range(3):
		var x: int = 64 + t * 328
		_blend(img, _nine("book_stat_tile", 296, 150), Vector2i(x, tiles_y))
		_put_label(img, str(tiles[t][0]), 30.0 * CAP, BLUE_TEXT_HEX, Vector2(x + 148, tiles_y + 46))
		if t == 2:
			var val: Image = _label(str(tiles[t][1]), 40.0 * CAP, NAVY_HEX)
			var check_w: int = 44 if unlocked else 0
			var vw: int = check_w + 40 + 8 + val.get_width()
			var row: Image = Image.create_empty(vw, 60, false, Image.FORMAT_RGBA8)
			if unlocked:
				_blend_center(row, _images["state_owned"], Vector2(18, 30), 36, 36)
			_blend_center(row, _coin(40), Vector2(check_w + 20, 30), 40, 40)
			_put_label(row, str(tiles[t][1]), 40.0 * CAP, NAVY_HEX, Vector2(check_w + 48, 30), "", 0.0, "left")
			if not unlocked:
				for yy: int in range(row.get_height()):
					for xx: int in range(row.get_width()):
						var rc: Color = row.get_pixel(xx, yy)
						row.set_pixel(xx, yy, Color(rc.r, rc.g, rc.b, rc.a * 0.85))
			_blend(img, row, Vector2i(roundi(x + 148 - vw * 0.5), tiles_y + 100 - 30))
		else:
			_put_label(img, str(tiles[t][1]), 40.0 * CAP, NAVY_HEX, Vector2(x + 148, tiles_y + 100))
	# the nav row at y 1728: arrow 136, Back 608 (24 gaps), arrow 136
	var nav_y: int = 1728
	var prev: Image = _scaled(_images["button_arrow"], 129, 136)
	prev.flip_x()
	_blend_center(img, prev, Vector2(64 + 68, nav_y + 68), 129, 136)
	_blend_center(img, _scaled(_images["button_arrow"], 129, 136), Vector2(1016 - 68, nav_y + 68), 129, 136)
	_blend(img, _nine("button_back", 608, 136), Vector2i(224, nav_y))
	_put_label(img, "Back", 64.0 * CAP, NAVY_HEX, Vector2(540, nav_y + 62))
	_log("info mock book page: size %d (%s), %s" % [size_n, group, "seen" if unlocked else "locked"])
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
		# cream-background pieces get a cream square behind them
		if id.begins_with("book_chip") or id.begins_with("book_bar") or id.begins_with("book_note") or id.begins_with("book_stat"):
			sheet.fill_rect(Rect2i(ox + 15, oy + 15, 300, 270), CREAM)
		var s: float = minf(280.0 / src.get_width(), 250.0 / src.get_height())
		s = minf(s, 1.0)
		var dw: int = maxi(roundi(src.get_width() * s), 1)
		var dh: int = maxi(roundi(src.get_height() * s), 1)
		_blend_center(sheet, src, Vector2(ox + 165, oy + 150), dw, dh)
		_put_label(sheet, "%s %dx%d" % [id, src.get_width(), src.get_height()], 18.0, "#FFFFFF", Vector2(ox + 165, oy + 300), NAVY_HEX, 3.0)
	sheet.save_png(ProjectSettings.globalize_path(REVIEW + "parts_sheet.png"))
	_log("ok   review: parts_sheet.png")


## The four backdrops in the frame with the light and the front corners, at the two extreme tank heights of
## phase2-design.md 2.2: 896 (the top 904 px cropped) and 1796 (the whole 1800 shows), each at a third of its size.
func _backdrops_sheet() -> void:
	var heights: Array[int] = [896, 1796]
	var sheet: Image = _gradient_bg(4 * 336 + 16, 48 + 4 * 16 + roundi(896 / 3.0) + roundi(1796 / 3.0) + 40, SHEET_BG_TOP, SHEET_BG_BOTTOM)
	var y: int = 48
	for th: int in heights:
		for i: int in range(BACKDROPS.size()):
			var id: String = BACKDROPS[i]
			var tank: Image = Image.create_empty(TANK_W, th, false, Image.FORMAT_RGBA8)
			var back: Image = _images[id]
			_blend(tank, back.get_region(Rect2i(0, back.get_height() - th, TANK_W, th)), Vector2i.ZERO)
			_add(tank, _scaled(_images["tank_light"], 952, 600), Vector2i.ZERO)
			_blend(tank, _images["tank_front_left"], Vector2i(16, th - 16 - 420))
			_blend(tank, _images["tank_front_right"], Vector2i(TANK_W - 16 - 260, th - 16 - 420))
			_round_clip(tank, 48)
			_blend(tank, _nine("tank_frame2", TANK_W, th), Vector2i.ZERO)
			var sw: int = roundi(TANK_W / 3.0)
			var sh: int = roundi(th / 3.0)
			_blend(sheet, _scaled(tank, sw, sh), Vector2i(16 + i * 336, y))
			if th == heights[0]:
				_put_label(sheet, id, 18.0, "#FFFFFF", Vector2(16 + i * 336 + sw * 0.5, 24), NAVY_HEX, 3.0)
		_put_label(sheet, "tank %d tall" % th, 18.0, "#FFFFFF", Vector2(16, y + roundi(th / 3.0) + 10), NAVY_HEX, 3.0, "left")
		y += roundi(th / 3.0) + 32
	sheet.save_png(ProjectSettings.globalize_path(REVIEW + "backdrops_sheet.png"))
	_log("ok   review: backdrops_sheet.png")


# --------------------------------------------------------------------------------------------- review 3: panels

func _panel_sheet() -> void:
	var ids: Array[String] = ["tank_frame2", "tab_plate", "tab_plate_on", "card_plate", "book_chip", "book_header",
			"book_header_gold", "book_bar_track", "book_bar_fill", "book_stat_tile", "panel_cream",
			"button_back", "button_back_pressed"]
	var widths: Array[int] = [300, 600, 900]
	var total_h: int = 20
	for id: String in ids:
		var src: Image = _images[id]
		var hh: int = mini(src.get_height(), 200)
		total_h += 44 + (hh + 16) * widths.size()
	var sheet: Image = _gradient_bg(960, total_h, SHEET_BG_TOP, SHEET_BG_BOTTOM)
	var y: int = 20
	for id: String in ids:
		var src: Image = _images[id]
		var m: Array = NINE[id]
		var hh: int = mini(src.get_height(), 200)
		_put_label(sheet, "%s  (nine-patch L %d T %d R %d B %d)  at 300 / 600 / 900" % [id, m[0], m[1], m[2], m[3]],
				20.0, "#FFFFFF", Vector2(20, y + 18), NAVY_HEX, 3.0, "left")
		y += 44
		for wd: int in widths:
			var cw: int = maxi(wd, int(m[0]) + int(m[2]) + 8)
			var ch: int = maxi(hh, int(m[1]) + int(m[3]) + 8)
			_blend(sheet, _nine(id, cw, ch), Vector2i(20, y))
			y += hh + 16
	sheet.save_png(ProjectSettings.globalize_path(REVIEW + "panels_stretch_sheet.png"))
	_log("ok   review: panels_stretch_sheet.png")
