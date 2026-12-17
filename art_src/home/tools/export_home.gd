extends SceneTree
## SOU-227 (Home revamp, Phase 1) task-local export, check and review renderer. Artwork production script
## (game-artist, kind 3): deterministic (no random numbers, no network, no clock in the output), reads only
## res://art_src/home/, the game's font res://assets/ui/fonts/Fredoka-Variable.ttf (+ its OFL.txt), the creature
## PNGs of res://assets/creatures/, res://assets/ui/art/levels/menu_levels.svg and the Board's concept
## res://docs/design/home-revamp/concept.webp, and writes only into the Task's write set:
##   res://art_src/home/generated/home_logo.svg   the logo with its lettering as paths (no text node)
##   res://assets/ui/art/home/*.png                runtime art (+ a .import sidecar when none exists yet)
##   res://art_src/review/SOU-home/*.png, preflight.txt   review sheets and the check report
## Never loaded by the game (art_src/ has a .gdignore).
##
## Run from the repository root, then import so the new PNGs get their .import sidecars processed:
##   godot --headless --path . --script res://art_src/home/tools/export_home.gd
##   godot --headless --path . --import
## Exit code 1 on any failed check.
##
## Checks (each failure is printed and counted): every SVG has no <text>, <tspan>, <textPath>, <image>,
## <foreignObject> or font-family and no unreplaced marker; each PNG has its expected size; no side above 2048;
## the far backdrop is opaque and every other layer has a transparent top-left pixel; the total runtime PNG
## weight is at most 4 MB; the font licence file exists; the font weight axis took effect (stem check).

const SRC: String = "res://art_src/home/"
const GEN_DIR: String = "res://art_src/home/generated/"
const OUT: String = "res://assets/ui/art/home/"
const REVIEW: String = "res://art_src/review/SOU-home/"
const FONT_PATH: String = "res://assets/ui/fonts/Fredoka-Variable.ttf"
const FONT_LICENCE: String = "res://assets/ui/fonts/OFL.txt"
const CREATURES: String = "res://assets/creatures/"
const CONCEPT: String = "res://docs/design/home-revamp/concept.webp"
const LEVELS_ICON: String = "res://assets/ui/art/levels/menu_levels.svg"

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

## [id, source svg in SRC ("" = the generated logo), render scale, width, height, mipmaps]
const ASSETS: Array = [
	["home_backdrop_far", "home_backdrop_far.svg", 0.5, 720, 1320, false],
	["home_rays", "home_rays.svg", 0.5, 720, 900, false],
	["home_reef_left", "home_reef_left.svg", 1.0, 320, 1100, false],
	["home_reef_right", "home_reef_right.svg", 1.0, 320, 1100, false],
	["home_seabed", "home_seabed.svg", 1.0, 1440, 220, false],
	["home_logo", "", 1.0, 900, 760, true],
	["splash_front", "splash_front.svg", 1.0, 640, 160, true],
	["home_play", "home_play.svg", 1.0, 440, 240, false],
	["home_play_pressed", "home_play_pressed.svg", 1.0, 440, 240, false],
	["home_panel_best", "home_panel_best.svg", 1.0, 400, 160, false],
	["home_panel_levels", "home_panel_levels.svg", 1.0, 360, 140, false],
	["home_panel_levels_pressed", "home_panel_levels_pressed.svg", 1.0, 360, 140, false],
	["home_nav_tile", "home_nav_tile.svg", 1.0, 200, 216, false],
	["home_nav_tile_pressed", "home_nav_tile_pressed.svg", 1.0, 200, 216, false],
	["home_profile_card", "home_profile_card.svg", 1.0, 520, 120, false],
	["home_coin_pill", "home_coin_pill.svg", 1.0, 400, 96, false],
	["icon_shop", "icon_shop.svg", 1.0, 160, 160, true],
	["icon_book", "icon_book.svg", 1.0, 160, 160, true],
	["icon_tank", "icon_tank.svg", 1.0, 160, 160, true],
	["icon_skins", "icon_skins.svg", 1.0, 160, 160, true],
	["icon_settings", "icon_settings.svg", 1.0, 160, 160, true],
	["icon_crown", "icon_crown.svg", 1.0, 112, 112, true],
	["icon_plus", "icon_plus.svg", 1.0, 112, 112, true],
	["icon_chevron", "icon_chevron.svg", 1.0, 112, 112, true],
	["badge_alert", "badge_alert.svg", 1.0, 112, 112, true],
	["badge_level", "badge_level.svg", 1.0, 128, 128, true],
	["laurel", "laurel.svg", 1.0, 112, 160, true],
	["ranking_button", "ranking_button.svg", 1.0, 180, 180, true],
]

## Nine-patch margins [left, top, right, bottom] (the hand-off repeats them).
const NINE: Dictionary = {
	"home_play": [150, 100, 150, 110],
	"home_play_pressed": [150, 100, 150, 110],
	"home_panel_best": [90, 60, 90, 70],
	"home_panel_levels": [72, 56, 72, 74],
	"home_panel_levels_pressed": [72, 56, 72, 74],
	"home_nav_tile": [48, 48, 48, 92],
	"home_nav_tile_pressed": [48, 48, 48, 92],
	"home_profile_card": [140, 40, 60, 50],
	"home_coin_pill": [100, 36, 56, 36],
}

const FORBIDDEN: Array[String] = ["<text", "<tspan", "<textPath", "<image", "<foreignObject", "font-family", "<!--@"]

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
	for dir: String in [GEN_DIR, OUT, REVIEW]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	_log("export_home (SOU-227)")
	if _setup_font():
		_build_logo()
		_export_all()
		if _errors == 0:
			_review_mocks()
			_icon_sheet()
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


# --------------------------------------------------------------------------------------------- font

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
	# A second instance at the font's default weight, only to prove that the weight axis takes effect.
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
	_log("info font variation coordinates: %s" % str(_ts.font_get_variation_coordinates(_rid)))
	# Probe: does font_get_glyph_contours take a glyph index or a character code? Decide by contour counts.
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
	# Fredoka is a variable font with overlapping contours, so some letters have more contours than the
	# probe expects (Board, round 2): the better score decides, not a perfect one.
	if score_index > score_code:
		_by_char_code = false
	elif score_code > score_index:
		_by_char_code = true
	else:
		_fail("cannot identify how font_get_glyph_contours indexes glyphs")
		return false
	# Orientation: in y-down glyph space the capital H lies above the baseline (negative y).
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
	# Weight check: the stem of "I" against its height, bold instance against the default instance.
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
	# Advances: trust them only when they agree with the outlines.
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


## One TrueType/CFF contour to SVG path data, transformed. Implied on-curve points between two conic
## control points are inserted first, so every Q has an explicit end point.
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


## Lays a string out at glyph size. Returns glyphs with "x" (pen position in raw units) and the raw extents.
## mode "outline": letters spaced by their outlines with gap_raw between them (logo words);
## mode "advance": typographic advances (labels, ribbon), or outline spacing when advances are unusable.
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


# --------------------------------------------------------------------------------------------- logo

## cfg: id, cx, base_y, width, cap, arch, arch_half, tilt, bounce, gap_px, mode, outline, fatten, side, side_color,
##      shadow, shadow_color, shadow_opacity, stops (Array of [offset, colour]), gloss (bool)
func _logo_word(text: String, cfg: Dictionary) -> String:
	var gap_px: float = cfg["gap_px"]
	var mode: String = cfg["mode"]
	# Two passes: the gap is in logo pixels, so the raw gap depends on the scale.
	var s: float = 1.0
	var lay: Dictionary = {}
	for _pass: int in range(3):
		lay = _layout(text, mode, gap_px / s)
		var w0: float = float(lay["right"]) - float(lay["left"])
		s = minf(float(cfg["width"]) / w0, float(cfg["cap"]) / _cap0)
	var mid_raw: float = (float(lay["left"]) + float(lay["right"])) * 0.5
	var cx: float = cfg["cx"]
	var half: float = cfg["arch_half"]
	var arch: float = cfg["arch"]
	var paths: PackedStringArray = PackedStringArray()
	var boxes: Array[Rect2] = []
	var angles: Array[float] = []
	var glyphs: Array[Dictionary] = lay["glyphs"]
	for i: int in range(glyphs.size()):
		var g: Dictionary = glyphs[i]
		var bb: Rect2 = g["bbox"]
		var bcx: float = bb.position.x + bb.size.x * 0.5
		var x_logo: float = cx + (float(g["x"]) + bcx - mid_raw) * s
		var u: float = clampf((x_logo - cx) / half, -1.0, 1.0)
		var y_logo: float = float(cfg["base_y"]) - arch * (1.0 - u * u)
		var slope: float = arch * 2.0 * u / half
		var jitter: float = deg_to_rad(float(cfg["tilt"])) * (1.0 if i % 2 == 0 else -1.0)
		var ang: float = atan(slope) + jitter
		var k: float = 1.0 + float(cfg["bounce"]) * (1.0 - u * u)
		var xf: Transform2D = Transform2D(ang, Vector2(s * k, s * k), 0.0, Vector2(x_logo, y_logo)) \
				* Transform2D(0.0, Vector2(-bcx, 0.0))
		paths.append(_glyph_path(g, xf))
		var corners: Array[Vector2] = [xf * bb.position, xf * Vector2(bb.end.x, bb.position.y), xf * bb.end,
				xf * Vector2(bb.position.x, bb.end.y)]
		var mn: Vector2 = corners[0]
		var mx: Vector2 = corners[0]
		for v: Vector2 in corners:
			mn = Vector2(minf(mn.x, v.x), minf(mn.y, v.y))
			mx = Vector2(maxf(mx.x, v.x), maxf(mx.y, v.y))
		boxes.append(Rect2(mn, mx - mn))
		angles.append(ang)
	var all_d: String = " ".join(paths)
	var top: float = INF
	var bottom: float = -INF
	var lft: float = INF
	var rgt: float = -INF
	for b: Rect2 in boxes:
		top = minf(top, b.position.y)
		bottom = maxf(bottom, b.end.y)
		lft = minf(lft, b.position.x)
		rgt = maxf(rgt, b.end.x)
	var id: String = cfg["id"]
	var o: float = cfg["outline"]
	var f: float = cfg["fatten"]
	var side: float = cfg["side"]
	var w_out: String = "%.1f" % (2.0 * o + f)
	var m: PackedStringArray = PackedStringArray()
	m.append('<g id="word_%s">' % id)
	m.append("<defs>")
	m.append('<linearGradient id="face_%s" x1="0" y1="%.1f" x2="0" y2="%.1f" gradientUnits="userSpaceOnUse">'
			% [id, top, bottom])
	var stops: Array = cfg["stops"]
	for st: Array in stops:
		m.append('<stop offset="%s" stop-color="%s"/>' % [str(st[0]), str(st[1])])
	m.append("</linearGradient>")
	m.append('<linearGradient id="gloss_%s" x1="0" y1="%.1f" x2="0" y2="%.1f" gradientUnits="userSpaceOnUse">'
			% [id, top, top + (bottom - top) * 0.55])
	m.append('<stop offset="0" stop-color="#FFFFFF" stop-opacity="0.6"/>')
	m.append('<stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/>')
	m.append("</linearGradient>")
	m.append('<clipPath id="clip_%s"><path d="%s"/></clipPath>' % [id, all_d])
	m.append("</defs>")
	# drop shadow (group opacity, so fill and stroke do not double up)
	m.append('<g opacity="%s"><path d="%s" transform="translate(0 %.1f)" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"/></g>'
			% [str(cfg["shadow_opacity"]), all_d, float(cfg["shadow"]), cfg["shadow_color"], cfg["shadow_color"], w_out])
	if side > 0.0:
		m.append('<path d="%s" transform="translate(0 %.1f)" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"/>'
				% [all_d, side, NAVY_HEX, NAVY_HEX, w_out])
	m.append('<path d="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"/>'
			% [all_d, NAVY_HEX, NAVY_HEX, w_out])
	if side > 0.0:
		m.append('<path d="%s" transform="translate(0 %.1f)" fill="%s" stroke="%s" stroke-width="%.1f" stroke-linejoin="round"/>'
				% [all_d, side, cfg["side_color"], cfg["side_color"], f])
	m.append('<path d="%s" fill="url(#face_%s)" stroke="url(#face_%s)" stroke-width="%.1f" stroke-linejoin="round"/>'
			% [all_d, id, id, f])
	if bool(cfg["gloss"]):
		m.append('<g clip-path="url(#clip_%s)">' % id)
		m.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="url(#gloss_%s)"/>'
				% [lft - 4.0, top - 4.0, rgt - lft + 8.0, bottom - top, id])
		for i: int in range(boxes.size()):
			var b: Rect2 = boxes[i]
			m.append('<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" transform="rotate(%.1f %.1f %.1f)" fill="#FFFFFF" fill-opacity="0.7"/>'
					% [b.position.x + b.size.x * 0.34, b.position.y + b.size.y * 0.22, maxf(b.size.x * 0.2, 7.0),
					maxf(b.size.y * 0.075, 4.0), rad_to_deg(angles[i]) - 14.0,
					b.position.x + b.size.x * 0.34, b.position.y + b.size.y * 0.22])
		m.append("</g>")
	m.append("</g>")
	_log("info logo word %s: scale %.4f, box x %.0f..%.0f y %.0f..%.0f" % [id, s, lft, rgt, top, bottom])
	return "\n".join(m)


func _build_logo() -> void:
	var tpl: String = _text(SRC + "home_logo_template.svg")
	if tpl == "":
		return
	var splash: String = _logo_word("SPLASH", {
		"id": "splash", "cx": 450.0, "base_y": 362.0, "width": 700.0, "cap": 176.0, "arch": 14.0, "arch_half": 340.0,
		"tilt": 2.5, "bounce": 0.05, "gap_px": 9.0, "mode": "outline", "outline": 13.0, "fatten": 6.0, "side": 10.0,
		"side_color": "#4596DC", "shadow": 22.0, "shadow_color": "#0A2E70", "shadow_opacity": 0.35,
		"stops": [[0, "#FFFFFF"], [0.5, "#E3F6FF"], [1, "#9FD8F7"]], "gloss": true,
	})
	var merge: String = _logo_word("MERGE", {
		"id": "merge", "cx": 450.0, "base_y": 556.0, "width": 740.0, "cap": 186.0, "arch": 18.0, "arch_half": 360.0,
		"tilt": 2.5, "bounce": 0.05, "gap_px": 9.0, "mode": "outline", "outline": 13.0, "fatten": 6.0, "side": 11.0,
		"side_color": "#C9700A", "shadow": 24.0, "shadow_color": "#0A2E70", "shadow_opacity": 0.35,
		"stops": [[0, "#FFF7A8"], [0.45, "#FFD43A"], [1, "#F29A16"]], "gloss": true,
	})
	# Ribbon words sit on the ribbon's centre line: mid(x) = 627 - 22 (1 - u^2), u = (x - 450) / 300
	# (round 2: the ribbon moved up 28 px, tucked under MERGE, so the logo is one block).
	var ribbon: String = _logo_word("Ocean Animals", {
		"id": "ribbon", "cx": 450.0, "base_y": 627.0 + 24.0, "width": 420.0, "cap": 48.0, "arch": 22.0,
		"arch_half": 300.0, "tilt": 0.0, "bounce": 0.0, "gap_px": 0.0, "mode": "advance", "outline": 6.5,
		"fatten": 2.0, "side": 0.0, "side_color": "", "shadow": 5.0, "shadow_color": "#2A1460",
		"shadow_opacity": 0.55, "stops": [[0, "#FFFFFF"], [1, "#EFE6FF"]], "gloss": false,
	})
	var out: String = tpl.replace("<!--@WORD:SPLASH@-->", splash).replace("<!--@WORD:MERGE@-->", merge) \
			.replace("<!--@WORD:RIBBON@-->", ribbon)
	out = out.replace("This file holds everything except the lettering.",
			"GENERATED by art_src/home/tools/export_home.gd from home_logo_template.svg: do not edit by hand; edit the template or the script.\n     This file holds everything except the lettering.")
	var f: FileAccess = FileAccess.open(GEN_DIR + "home_logo.svg", FileAccess.WRITE)
	if f == null:
		_fail("cannot write " + GEN_DIR + "home_logo.svg")
		return
	f.store_string(out)
	f.close()
	_log("ok   wrote " + GEN_DIR + "home_logo.svg")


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


func _export_all() -> void:
	var total: int = 0
	for a: Array in ASSETS:
		var id: String = a[0]
		var file: String = a[1]
		var src_path: String = (GEN_DIR + "home_logo.svg") if file == "" else (SRC + file)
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
		if id == "home_backdrop_far":
			if corner < 0.999 or img.get_pixel(img.get_width() - 1, img.get_height() - 1).a < 0.999:
				_fail("%s: must be opaque" % id)
		elif corner > 0.0:
			_fail("%s: top-left pixel is not transparent (alpha %.2f)" % [id, corner])
		# Round 4 (Board): the reefs must fade to alpha 0 before the file's border, so no cut line shows beside the
		# panels: the inner column (right column of the left reef, left column of the right reef) and the bottom row
		# are fully transparent.
		if id == "home_reef_left" or id == "home_reef_right":
			var col: int = img.get_width() - 1 if id == "home_reef_left" else 0
			var bad_col: int = 0
			var bad_row: int = 0
			for y: int in range(img.get_height()):
				if img.get_pixel(col, y).a > 0.0:
					bad_col += 1
			for x: int in range(img.get_width()):
				if img.get_pixel(x, img.get_height() - 1).a > 0.0:
					bad_row += 1
			if bad_col > 0 or bad_row > 0:
				_fail("%s: inner column has %d and bottom row has %d non-transparent pixels" % [id, bad_col, bad_row])
			else:
				_log("ok   %s: inner column and bottom row fully transparent" % id)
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
		_log("ok   %-28s %4d x %-4d %8d B  mipmaps %s" % [id, img.get_width(), img.get_height(), bytes, str(a[5])])
	_log("info total runtime weight %d B (%.2f MB), limit %d B" % [total, total / 1048576.0, MAX_TOTAL_BYTES])
	if total > MAX_TOTAL_BYTES:
		_fail("total runtime weight %d B is above %d B" % [total, MAX_TOTAL_BYTES])


## Writes a minimal .import sidecar only when none exists, so the per-asset mipmap choice is in place before the
## first import; Godot fills in the uid and the cache paths on import.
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


## Additive blend (the rays layer): dst += src.rgb * src.a.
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


## A line of text rendered from the game's font as SVG paths (bold), with an optional outline.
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


func _put_label(dst: Image, text: String, cap_px: float, fill: String, center: Vector2, outline: String = "",
		ow: float = 0.0, align: String = "center") -> void:
	var img: Image = _label(text, cap_px, fill, outline, ow)
	var x: int = roundi(center.x - img.get_width() * 0.5)
	if align == "left":
		x = roundi(center.x)
	elif align == "right":
		x = roundi(center.x - img.get_width())
	_blend(dst, img, Vector2i(x, roundi(center.y - img.get_height() * 0.5)))


func _creature(species: String, flip: bool, eyes_closed: bool = false) -> Image:
	var base: Image = _load_png(CREATURES + species + "_base.png")
	var eyes: Image = _load_png(CREATURES + species + ("_eyes_closed.png" if eyes_closed else "_eyes_open.png"))
	if base.get_size() == eyes.get_size():
		_blend(base, eyes, Vector2i.ZERO)
	if flip:
		base.flip_x()
	return base


# --------------------------------------------------------------------------------------------- review 1: mocks

func _review_mocks() -> void:
	var m1920: Image = _mock(1920, 0, 0)
	m1920.save_png(ProjectSettings.globalize_path(REVIEW + "home_mock_1080x1920.png"))
	var m2400: Image = _mock(2400, 120, 60)
	m2400.save_png(ProjectSettings.globalize_path(REVIEW + "home_mock_1080x2400.png"))
	# side by side at half scale: the Board's concept, the 1920 mock, the 2400 mock (scaled to 1920 high)
	var concept: Image = _load_png(CONCEPT)
	var cw: int = 540
	var ch: int = roundi(concept.get_height() * 540.0 / concept.get_width())
	var gap: int = 16
	var w2400: int = roundi(1080.0 * 960.0 / 2400.0)
	var sheet: Image = Image.create_empty(cw + 540 + w2400 + gap * 4, 960 + 64 + gap, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("#F4F1EA"))
	_blend(sheet, _scaled(concept, cw, ch), Vector2i(gap, 64))
	_blend(sheet, _scaled(m1920, 540, 960), Vector2i(gap * 2 + cw, 64))
	_blend(sheet, _scaled(m2400, w2400, 960), Vector2i(gap * 3 + cw + 540, 64))
	_put_label(sheet, "Board concept", 22.0, NAVY_HEX, Vector2(gap + cw * 0.5, 32))
	_put_label(sheet, "Mock 1080 x 1920", 22.0, NAVY_HEX, Vector2(gap * 2 + cw + 270, 32))
	_put_label(sheet, "Mock 1080 x 2400", 22.0, NAVY_HEX, Vector2(gap * 3 + cw + 540 + w2400 * 0.5, 32))
	sheet.save_png(ProjectSettings.globalize_path(REVIEW + "home_mock_vs_concept.png"))
	_log("ok   review: home_mock_1080x1920.png, home_mock_1080x2400.png, home_mock_vs_concept.png")


## Fredoka's cap height as a share of the font size: the sizes of home-design.md 6.1 are font sizes, _label takes caps.
const CAP: float = 0.7


## The font size, shrunk in steps of 2 (never below min_size) until the text is at most max_w wide (home-design.md 6.1).
func _fit_size(text: String, size: float, min_size: float, max_w: float) -> float:
	var s: float = size
	while s > min_size and _label(text, s * CAP, NAVY_HEX).get_width() > max_w:
		s -= 2.0
	return s


## The Home screen composed from the exported files at 1080 wide, laid out from the merged spec
## docs/design/home-revamp/home-design.md (2.1 to 2.3, 2.5, 3, 4, 5, 6.1 to 6.5): the bottom stack hangs from
## S_bot, the logo block and the creature zone share the middle band, the creatures sit in their lanes.
func _mock(h: int, inset_top: int, inset_bottom: int) -> Image:
	var w: int = 1080
	var cx: float = 540.0
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	# ---- 2.1 / 2.2 symbols
	var s_top: int = inset_top + 24
	var s_bot: int = h - inset_bottom - 56
	var best_top: int = s_bot - 828
	var play_top: int = s_bot - 636
	var levels_top: int = s_bot - 364
	var row_top: int = s_bot - 176
	var m_free: int = best_top - (s_top + 120)
	var g_top: int = 40
	var zone: int = 300
	var s_logo: float = 1.0
	if m_free >= 860:
		g_top = 40 + mini(roundi((m_free - 860) * 0.3), 120)
		zone = m_free - g_top - 520
	else:
		var short: int = 860 - m_free
		var a: int = mini(short, 28)
		g_top = 40 - a
		short -= a
		var b: int = mini(short, 90)
		zone = 300 - b
		short -= b
		s_logo = (520.0 - short) / 520.0
	var logo_h: int = roundi(520.0 * s_logo)
	var logo_top: int = s_top + 120 + g_top
	var whale_scale: float = clampf((zone - 40) / 220.0, 0.75, 1.0)

	# ---- 2.5 layers 1, 2, 3, 6: backdrop (covers), rays (top-anchored, full width), reefs (bottom at Levels' top),
	# seabed (bottom-anchored, full width; the 1440 canvas is centred)
	var far: Image = _images["home_backdrop_far"]
	var sc: float = maxf(float(w) / far.get_width(), float(h) / far.get_height())
	var fw: int = ceili(far.get_width() * sc)
	var fh: int = ceili(far.get_height() * sc)
	_blend(img, _scaled(far, fw, fh), Vector2i((w - fw) / 2, (h - fh) / 2))
	_add(img, _scaled(_images["home_rays"], 1440, 1800), Vector2i((w - 1440) / 2, 0))
	_blend(img, _images["home_reef_left"], Vector2i(0, levels_top - 1100))
	_blend(img, _images["home_reef_right"], Vector2i(w - 320, levels_top - 1100))
	_blend(img, _images["home_seabed"], Vector2i((w - 1440) / 2, h - 220))

	# ---- 3 creatures (lanes are offsets from cx); the whale shows its closed-eye smile as in the concept
	var whale_size: int = roundi(500.0 * whale_scale)
	var whale_cy: float = best_top - 24.0 - 0.145 * whale_size
	var whale_body_cy: float = best_top - 24.0 - 110.0 * whale_scale
	_blend_center(img, _creature("shark", false), Vector2(cx - 400, logo_top + 0.42 * logo_h), 240, 240)
	_blend_center(img, _creature("puffer", true), Vector2(cx + 400, logo_top + 0.38 * logo_h), 200, 200)
	_blend_center(img, _creature("crab", false), Vector2(cx - 350, whale_body_cy - 10), 176, 176)
	_blend_center(img, _creature("octopus", false), Vector2(cx + 375, whale_body_cy - 30), 200, 200)
	_blend_center(img, _creature("whale", false, true), Vector2(cx, whale_cy), whale_size, whale_size)
	# 2.5 layer 5: splash_front in a 420 x 80 box, bottom = Best.top - 8 (the 640 x 160 file fits as 320 x 80)
	_blend_center(img, _images["splash_front"], Vector2(cx, best_top - 8 - 40), 320, 80)

	# ---- the logo block: 720 x 520 x s_logo, the 900 x 760 file fitted into it, centred
	var fit: float = minf(720.0 * s_logo / 900.0, logo_h / 760.0)
	var lw: int = roundi(900.0 * fit)
	var lh: int = roundi(760.0 * fit)
	_blend_center(img, _images["home_logo"], Vector2(cx, logo_top + logo_h * 0.5), lw, lh)

	# ---- 4 profile card 520 x 120 at (cx - 500, S_top): avatar disc 104 at left + 8, badge 56, name 44 (row centre
	# y 36), bar y 66..106 with the "n / 15" text centred on it (round 4: both rows centred in the plate)
	var card_x: int = roundi(cx - 500)
	_blend(img, _nine("home_profile_card", 520, 120), Vector2i(card_x, s_top))
	var av: Vector2 = Vector2(card_x + 60, s_top + 60)
	_blend_center(img, _creature("clownfish", false), av, 104, 104)
	_blend_center(img, _images["badge_level"], av + Vector2(34, 34), 56, 56)
	# the star's centre of mass is 3 px below the file's centre; navy, no outline (6.1)
	_put_label(img, "12", 40.0 * CAP, NAVY_HEX, av + Vector2(34, 37))
	_put_label(img, "Player", 44.0 * CAP, "#FFFFFF", Vector2(card_x + 128, s_top + 36), NAVY_HEX, 6.0, "left")
	var trough_l: int = card_x + 128
	var trough_r: int = card_x + 496
	var fill_w: int = roundi((trough_r - trough_l - 8) * 7.0 / 15.0)
	var bar: String = ('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="32" viewBox="0 0 %d 32">' \
			+ '<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="32" gradientUnits="userSpaceOnUse">' \
			+ '<stop offset="0" stop-color="#FFF3A0"/><stop offset="0.5" stop-color="#FFC531"/>' \
			+ '<stop offset="1" stop-color="#F0A010"/></linearGradient></defs>' \
			+ '<rect x="0" y="0" width="%d" height="32" rx="16" fill="url(#g)"/></svg>') % [fill_w, fill_w, fill_w]
	_blend(img, _svg_image(bar, 1.0), Vector2i(trough_l + 4, s_top + 70))
	_put_label(img, "7 / 15", 30.0 * CAP, "#FFFFFF", Vector2((trough_l + trough_r) * 0.5, s_top + 86), NAVY_HEX, 5.0)

	# ---- 5 coin pill 400 x 96, right = cx + 500, centred on S_top + 60; number 52; "+" 84 at the right end
	var pill_r: int = roundi(cx + 500)
	_blend(img, _nine("home_coin_pill", 400, 96), Vector2i(pill_r - 400, s_top + 12))
	_put_label(img, "2 450", 52.0 * CAP, "#FFFFFF", Vector2(pill_r - 112, s_top + 60), NAVY_HEX, 6.0, "right")
	_blend_center(img, _images["icon_plus"], Vector2(pill_r - 50, s_top + 60), 84, 84)

	# ---- 6.2 Best panel 600 x 160, laurels 64 x 96, crown 40, 36 / 76
	var best_cy: float = best_top + 80.0
	_blend(img, _nine("home_panel_best", 600, 160), Vector2i(roundi(cx - 300), best_top))
	_blend_center(img, _images["laurel"], Vector2(cx - 300 + 28 + 32, best_cy), 64, 96)
	var laurel_r: Image = _img("laurel")
	laurel_r.flip_x()
	_blend_center(img, laurel_r, Vector2(cx + 300 - 28 - 32, best_cy), 64, 96)
	var cap_img: Image = _label("BEST SCORE", 36.0 * CAP, NAVY_HEX)
	var cap_w: int = cap_img.get_width() + 12 + 40
	_blend_center(img, _images["icon_crown"], Vector2(cx - cap_w * 0.5 + 20, best_top + 42), 40, 40)
	_blend(img, cap_img, Vector2i(roundi(cx - cap_w * 0.5 + 52), roundi(best_top + 42 - cap_img.get_height() * 0.5)))
	_put_label(img, "581", 76.0 * CAP, NAVY_HEX, Vector2(cx, best_top + 110))
	# 6.2 / 2.1 Ranking button 136, right edge cx + 480, on the panel's centre line
	_blend_center(img, _images["ranking_button"], Vector2(cx + 480 - 68, best_cy), 136, 136)

	# ---- 6.3 Play 880 x 240: icon 96 + "Play" 112
	_blend(img, _nine("home_play", 880, 240), Vector2i(roundi(cx - 440), play_top))
	var play_img: Image = _label("Play", 112.0 * CAP, NAVY_HEX)
	var play_w: int = 96 + 20 + play_img.get_width()
	var tri: String = '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96">' \
			+ '<path d="M 20 14 L 82 48 L 20 82 Z" fill="#2B2D42" stroke="#2B2D42" stroke-width="18" stroke-linejoin="round"/></svg>'
	_blend(img, _svg_image(tri, 1.0), Vector2i(roundi(cx - play_w * 0.5), play_top + 120 - 48))
	_blend(img, play_img, Vector2i(roundi(cx - play_w * 0.5 + 116), roundi(play_top + 120 - play_img.get_height() * 0.5)))

	# ---- 6.4 Levels 880 x 152: icon 100, "Levels" 64, star pill (star 52 + "n / 120" 44), chevron 56
	var lv_l: int = roundi(cx - 440)
	var lv_r: int = roundi(cx + 440)
	var lv_cy: float = levels_top + 76.0
	_blend(img, _nine("home_panel_levels", 880, 152), Vector2i(lv_l, levels_top))
	var lv_svg: String = _text(LEVELS_ICON)
	if lv_svg != "":
		var lv: Image = _svg_image(lv_svg, 1.0)
		_blend_center(img, lv, Vector2(lv_l + 36 + 50, lv_cy), 100, roundi(100.0 * lv.get_height() / maxf(lv.get_width(), 1.0)))
	_put_label(img, "Levels", 64.0 * CAP, NAVY_HEX, Vector2(lv_l + 160, lv_cy), "", 0.0, "left")
	var chev_cx: float = lv_r - 24 - 28
	_blend_center(img, _images["icon_chevron"], Vector2(chev_cx, lv_cy), 56, 56)
	var total_img: Image = _label("0 / 120", 44.0 * CAP, NAVY_HEX)
	var pill_w: int = 16 + 52 + 10 + total_img.get_width() + 20
	var pill_x: int = roundi(chev_cx - 28 - 16 - pill_w)
	var pill_svg: String = ('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="72" viewBox="0 0 %d 72">' \
			+ '<rect x="0" y="0" width="%d" height="72" rx="36" fill="#F1DDB0"/></svg>') % [pill_w, pill_w, pill_w]
	_blend(img, _svg_image(pill_svg, 1.0), Vector2i(pill_x, roundi(lv_cy - 36)))
	_blend_center(img, _images["badge_level"], Vector2(pill_x + 16 + 26, lv_cy), 52, 52)
	_blend(img, total_img, Vector2i(pill_x + 16 + 52 + 10, roundi(lv_cy - total_img.get_height() * 0.5)))

	# ---- 6.4 the row: five tiles 168 x 176, 28 apart (952 wide, centred); icon 80, label 32 (shrinks to 26, one size)
	var nav_icons: Array[String] = ["icon_shop", "icon_book", "icon_tank", "icon_skins", "icon_settings"]
	var nav_words: Array[String] = ["Shop", "Book", "Tank", "Skins", "Settings"]
	var tile: Image = _nine("home_nav_tile", 168, 176)
	# the tile's plate (art x 20..180 of 200, so 20..148 after the nine-patch) is 128 wide; labels keep 8 px clear
	var label_size: float = 32.0
	for word: String in nav_words:
		label_size = minf(label_size, _fit_size(word, 32.0, 26.0, 120.0))
	for i: int in range(5):
		var x: int = roundi(cx - 476) + i * 196
		_blend(img, tile, Vector2i(x, row_top))
		_blend_center(img, _images[nav_icons[i]], Vector2(x + 84, row_top + 54), 80, 80)
		_put_label(img, nav_words[i], label_size * CAP, NAVY_HEX, Vector2(x + 84, row_top + 118))
		if i == 1 or i == 3:
			# 6.5: 48 x 48, centre 12 px inside the tile's top right corner
			_blend_center(img, _images["badge_alert"], Vector2(x + 168 - 12, row_top + 12), 48, 48)
	_log("info mock %dx%d insets %d/%d: g_top %d, zone %d, logo scale %.3f, whale scale %.2f, row label %d" \
			% [w, h, inset_top, inset_bottom, g_top, zone, s_logo, whale_scale, int(label_size)])
	return img


# --------------------------------------------------------------------------------------------- review 2: icons

func _icon_sheet() -> void:
	## [id, display w, display h, label]
	var icons: Array = [
		["icon_shop", 80, 80, "icon_shop 80"], ["icon_book", 80, 80, "icon_book 80"],
		["icon_tank", 80, 80, "icon_tank 80"], ["icon_skins", 80, 80, "icon_skins 80"],
		["icon_settings", 80, 80, "icon_settings 80"], ["ranking_button", 136, 136, "ranking_button 136"],
		["icon_crown", 40, 40, "icon_crown 40"], ["icon_plus", 84, 84, "icon_plus 84"],
		["icon_chevron", 56, 56, "icon_chevron 56"], ["badge_alert", 48, 48, "badge_alert 48"],
		["badge_level", 56, 56, "badge_level 56"], ["laurel", 64, 96, "laurel 64 x 96"],
	]
	var cols: int = 3
	var cell: Vector2i = Vector2i(360, 250)
	var rows: int = ceili(icons.size() / float(cols))
	var sheet: Image = _gradient_bg(cols * cell.x, rows * cell.y + 300, SHEET_BG_TOP, SHEET_BG_BOTTOM)
	for i: int in range(icons.size()):
		var it: Array = icons[i]
		var ox: int = (i % cols) * cell.x
		var oy: int = (i / cols) * cell.y
		var dw: int = it[1]
		var dh: int = it[2]
		_blend_center(sheet, _images[it[0]], Vector2(ox + 120, oy + 110), dw, dh)
		_blend_center(sheet, _images[it[0]], Vector2(ox + 270, oy + 110), maxi(dw / 2, 1), maxi(dh / 2, 1))
		_put_label(sheet, str(it[3]) + " / half", 20.0, "#FFFFFF", Vector2(ox + cell.x * 0.5, oy + 218), NAVY_HEX, 3.0)
	# the five nav icons on their tiles, at display size, then at half size (a 0.5 phone scale check)
	var y0: int = rows * cell.y + 30
	var nav_icons: Array[String] = ["icon_shop", "icon_book", "icon_tank", "icon_skins", "icon_settings"]
	# home-design.md 6.4: tile 168 x 176, icon 80 (round 3)
	var tile: Image = _nine("home_nav_tile", 168, 176)
	var tile_half: Image = _scaled(tile, 84, 88)
	for i: int in range(5):
		var x: int = 20 + i * 196
		_blend(sheet, tile, Vector2i(x, y0))
		_blend_center(sheet, _images[nav_icons[i]], Vector2(x + 84, y0 + 54), 80, 80)
	sheet.save_png(ProjectSettings.globalize_path(REVIEW + "icons_sheet.png"))
	var half: Image = _gradient_bg(560, 160, SHEET_BG_TOP, SHEET_BG_BOTTOM)
	for i: int in range(5):
		var x: int = 10 + i * 110
		_blend(half, tile_half, Vector2i(x, 20))
		_blend_center(half, _images[nav_icons[i]], Vector2(x + 42, 20 + 27), 40, 40)
	half.save_png(ProjectSettings.globalize_path(REVIEW + "icons_nav_half.png"))
	_log("ok   review: icons_sheet.png, icons_nav_half.png")


# --------------------------------------------------------------------------------------------- review 3: panels

func _panel_sheet() -> void:
	var ids: Array[String] = ["home_play", "home_play_pressed", "home_panel_best", "home_panel_levels",
			"home_panel_levels_pressed", "home_nav_tile", "home_nav_tile_pressed", "home_profile_card",
			"home_coin_pill"]
	var widths: Array[int] = [600, 800, 960]
	var total_h: int = 20
	for id: String in ids:
		var src: Image = _images[id]
		total_h += 44 + (src.get_height() + 16) * widths.size()
	var sheet: Image = _gradient_bg(1000, total_h, SHEET_BG_TOP, SHEET_BG_BOTTOM)
	var y: int = 20
	for id: String in ids:
		var src: Image = _images[id]
		var m: Array = NINE[id]
		_put_label(sheet, "%s  (nine-patch L %d T %d R %d B %d)  at 600 / 800 / 960" % [id, m[0], m[1], m[2], m[3]],
				22.0, "#FFFFFF", Vector2(20, y + 18), NAVY_HEX, 3.0, "left")
		y += 44
		for wd: int in widths:
			_blend(sheet, _nine(id, wd, src.get_height()), Vector2i(20, y))
			y += src.get_height() + 16
	sheet.save_png(ProjectSettings.globalize_path(REVIEW + "panels_stretch_sheet.png"))
	_log("ok   review: panels_stretch_sheet.png")
