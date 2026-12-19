extends SceneTree
## SOU-242 (UI revamp Phase 4, Track C: the game screens' art) task-local export, check and review renderer.
## Artwork production script (game-artist, kind 3), started from art_src/phase3/tools/export_phase3.gd: deterministic
## (no random numbers, no network, no clock in the output). It reads only res://art_src/phase4/*.svg, the game's font
## res://assets/ui/fonts/Fredoka-Variable.ttf (+ its OFL.txt), the creature PNGs of res://assets/creatures/, the Home
## art of res://assets/ui/art/home/, the Phase 2 parts of res://assets/ui/art/phase2/, the Phase 3 parts of
## res://assets/ui/art/phase3/, the kept icons (star, coin, coin_small, trophy, the sound / music / haptics icons,
## the m3 rule_* / goal_* / gift_ribbon, the m5 chip glyphs, the power-up button icon, the m4 reward pictures) and
## the before pictures of res://docs/design/phase4-revamp/, and writes only into the Task's write set:
##   res://assets/ui/art/phase4/*.png                       runtime art (+ a .import sidecar when none exists yet)
##   res://art_src/review/SOU-phase4-screens/*.png, preflight.txt   review sheets and the check report
## Never loaded by the game (art_src/ has a .gdignore).
##
## Run from the repository root, then import so the new PNGs get their .import sidecars processed:
##   godot --headless --path . --script res://art_src/phase4/tools/export_phase4.gd
##   godot --headless --path . --import
## Exit code 1 on any failed check.
##
## Checks (each failure is printed and counted), the Phase 3 set plus one:
##   every SVG has no <text>, <tspan>, <textPath>, <image>, <foreignObject> or font-family; each PNG has its expected
##   size; no side above 2048; every file has a transparent top-left pixel (every Phase 4 file is a rounded, round or
##   ribbon shape on a transparent canvas); the total runtime weight is at most 4 MB; the font licence file exists;
##   the font weight axis took effect (stem check); NEW (phase4-screens.md 4.2, part 9, C13): the five glass plates
##   hud_pill, hud_chip, tray_button, tray_slot and hud_toast have no pixel above alpha 0.70 in their middle region
##   (the nine-patch stretch cell, or the central half of a picture).
## Mocks (phase4-screens.md parts 2 to 7): ten screens at 1080 x 1920 with T = B = 0, each beside its before picture.

const SRC: String = "res://art_src/phase4/"
const OUT: String = "res://assets/ui/art/phase4/"
const REVIEW: String = "res://art_src/review/SOU-phase4-screens/"
const FONT_PATH: String = "res://assets/ui/fonts/Fredoka-Variable.ttf"
const FONT_LICENCE: String = "res://assets/ui/fonts/OFL.txt"
const CREATURES: String = "res://assets/creatures/"
const HOME: String = "res://assets/ui/art/home/"
const PHASE2: String = "res://assets/ui/art/phase2/"
const PHASE3: String = "res://assets/ui/art/phase3/"
const COIN_SVG: String = "res://assets/ui/icons/m2/coin_small.svg"
const COIN_BIG_SVG: String = "res://assets/ui/icons/m2/coin.svg"
const STAR_SVG: String = "res://assets/ui/art/star.svg"
const TROPHY_SVG: String = "res://assets/ui/art/trophy.svg"
const ICONS: String = "res://assets/icons/"
const LEVELS_ART: String = "res://assets/ui/art/levels/"
const M5_ART: String = "res://assets/ui/art/m5/"
const M4_ART: String = "res://assets/ui/art/m4/"
const POWERUP_ICON: String = "res://assets/icons/powerup_button/powerup_button_b_shell.svg"
const BEFORE: String = "res://docs/design/phase4-revamp/"

const MAX_SIDE: int = 2048
const MAX_TOTAL_BYTES: int = 4 * 1024 * 1024
const GLYPH_SIZE: int = 256
const WEIGHT_BOLD: int = 700
const MIN_STEM_RATIO: float = 0.14
const GLASS_MAX_ALPHA: float = 0.70

const NAVY_HEX: String = "#2B2D42"
const NAVY: Color = Color("#2B2D42")
const SHEET_BG_TOP: Color = Color("#3FB4EE")
const SHEET_BG_BOTTOM: Color = Color("#1A80D4")
const CREAM: Color = Color("#FFF3D6")
const PAPER: Color = Color("#F4F1EA")
const DIM: Color = Color(0.03, 0.14, 0.34, 0.5)
const GOLD_DARK_HEX: String = "#D98A0C"
const DEEP_OCEAN_HEX: String = "#0E4FA6"
const PURPLE_DARK_HEX: String = "#5731AE"
const SCORE_OUTLINE_HEX: String = "#17306E"
const LIMIT_RED: Color = Color("#FF5C5C")
const WHITE_HEX: String = "#FFFFFF"

## [id, source svg in SRC, render scale, width, height, mipmaps]
const ASSETS: Array = [
	# the pilot (part 13 Task 1): banners, Game Over and results parts
	["banner_blue", "banner_blue.svg", 1.0, 720, 160, false],
	["banner_gold", "banner_gold.svg", 1.0, 720, 160, false],
	["banner_wood", "banner_wood.svg", 1.0, 720, 160, false],
	["new_best_pill", "new_best_pill.svg", 1.0, 200, 72, false],
	["badge_new_best", "badge_new_best.svg", 1.0, 112, 112, true],
	["watch_plate", "watch_plate.svg", 1.0, 280, 136, false],
	["watch_icon", "watch_icon.svg", 1.0, 144, 144, true],
	["icon_restart", "icon_restart.svg", 1.0, 144, 144, true],
	["icon_play", "icon_play.svg", 1.0, 144, 144, true],
	["icon_home", "icon_home.svg", 1.0, 144, 144, true],
	["icon_levels", "icon_levels.svg", 1.0, 144, 144, true],
	["icon_recalibrate", "icon_recalibrate.svg", 1.0, 144, 144, true],
	["icon_events", "icon_events.svg", 1.0, 144, 144, true],
	["star_socket", "star_socket.svg", 1.0, 112, 112, true],
	["star_gold", "star_gold.svg", 1.0, 112, 112, true],
	["star_glyph_no_powerups", "star_glyph_no_powerups.svg", 1.0, 88, 88, true],
	["star_glyph_calm", "star_glyph_calm.svg", 1.0, 88, 88, true],
	# the HUD and the tray (part 4)
	["hud_pause", "hud_pause.svg", 1.0, 136, 136, true],
	["hud_pause_pressed", "hud_pause_pressed.svg", 1.0, 136, 136, true],
	["hud_pill", "hud_pill.svg", 1.0, 200, 120, false],
	["hud_porthole", "hud_porthole.svg", 1.0, 208, 208, false],
	["hud_next_tag", "hud_next_tag.svg", 1.0, 136, 56, false],
	["tray_button", "tray_button.svg", 1.0, 132, 132, true],
	["tray_slot", "tray_slot.svg", 1.0, 132, 132, true],
	["tray_slot_armed", "tray_slot_armed.svg", 1.0, 148, 148, true],
	["tray_badge", "tray_badge.svg", 1.0, 60, 44, false],
	["tray_badge_free", "tray_badge_free.svg", 1.0, 60, 32, false],
	["hud_chip", "hud_chip.svg", 1.0, 160, 96, false],
	["hud_chip_amber", "hud_chip_amber.svg", 1.0, 160, 96, false],
	["hud_toast", "hud_toast.svg", 1.0, 200, 106, false],
	# Settings (part 6)
	["settings_section", "settings_section.svg", 1.0, 240, 240, false],
	["settings_row", "settings_row.svg", 1.0, 360, 136, false],
	["switch_track_off", "switch_track_off.svg", 1.0, 144, 80, false],
	["switch_track_on", "switch_track_on.svg", 1.0, 144, 80, false],
	["switch_knob", "switch_knob.svg", 1.0, 68, 68, true],
	["icon_audio", "icon_audio.svg", 1.0, 112, 112, true],
	["icon_controls", "icon_controls.svg", 1.0, 112, 112, true],
	["icon_privacy", "icon_privacy.svg", 1.0, 112, 112, true],
	["icon_developer", "icon_developer.svg", 1.0, 112, 112, true],
	# Levels and the start card (part 7)
	["today_card", "today_card.svg", 1.0, 300, 150, false],
	["tier_panel", "tier_panel.svg", 1.0, 300, 300, false],
	["tier_band_light", "tier_band_light.svg", 1.0, 300, 148, false],
	["tier_band_dark", "tier_band_dark.svg", 1.0, 300, 148, false],
	["tier_emblem_1", "tier_emblem_1.svg", 1.0, 120, 120, true],
	["tier_emblem_2", "tier_emblem_2.svg", 1.0, 120, 120, true],
	["tier_emblem_3", "tier_emblem_3.svg", 1.0, 120, 120, true],
	["tier_emblem_4", "tier_emblem_4.svg", 1.0, 120, 120, true],
	["tier_emblem_5", "tier_emblem_5.svg", 1.0, 120, 120, true],
	["tier_emblem_6", "tier_emblem_6.svg", 1.0, 120, 120, true],
	["tier_emblem_7", "tier_emblem_7.svg", 1.0, 120, 120, true],
	["tier_emblem_8", "tier_emblem_8.svg", 1.0, 120, 120, true],
	["rule_plate", "rule_plate.svg", 1.0, 112, 112, true],
	["lock_band", "lock_band.svg", 1.0, 240, 96, false],
	["node_locked", "node_locked.svg", 1.0, 136, 136, true],
	["node_open", "node_open.svg", 1.0, 136, 136, true],
	["node_cleared", "node_cleared.svg", 1.0, 136, 136, true],
	["node_finale_ring", "node_finale_ring.svg", 1.0, 176, 176, true],
	["map_dot", "map_dot.svg", 1.0, 20, 20, true],
	["map_dot_on", "map_dot_on.svg", 1.0, 20, 20, true],
	["rule_chip", "rule_chip.svg", 1.0, 200, 96, false],
	["rule_chip_calm", "rule_chip_calm.svg", 1.0, 200, 96, false],
]

## Nine-patch margins [left, top, right, bottom] (art_src/phase4/README.md repeats them), plus the reused Phase 1 / 2
## parts the mocks stretch at the margins phase4-screens.md names for them (1, 1.2: panel_cream, home_play and
## button_back at 60; book_chip 16; book_stat_tile 40; tab_plate as Phase 2).
const NINE: Dictionary = {
	"new_best_pill": [36, 30, 36, 36],
	"watch_plate": [56, 56, 56, 64],
	"hud_pill": [40, 40, 40, 40],
	"hud_next_tag": [24, 24, 24, 30],
	"tray_badge": [20, 20, 20, 20],
	"tray_badge_free": [20, 12, 20, 12],
	"hud_chip": [40, 40, 40, 44],
	"hud_chip_amber": [40, 40, 40, 44],
	"hud_toast": [40, 40, 40, 46],
	"settings_section": [48, 48, 48, 54],
	"settings_row": [40, 40, 40, 48],
	"today_card": [48, 48, 48, 56],
	"tier_panel": [48, 48, 48, 58],
	"tier_band_light": [48, 48, 48, 56],
	"tier_band_dark": [48, 48, 48, 56],
	"lock_band": [40, 40, 40, 44],
	"rule_chip": [40, 40, 40, 44],
	"rule_chip_calm": [40, 40, 40, 44],
	"panel_cream": [60, 60, 60, 60],
	"button_back": [60, 60, 60, 60],
	"home_play": [60, 60, 60, 60],
	"book_chip": [16, 16, 16, 16],
	"book_stat_tile": [40, 40, 40, 40],
	"tab_plate": [44, 44, 44, 60],
	"tab_plate_on": [44, 44, 44, 60],
	"card_plate_locked": [40, 40, 40, 48],
}

## Reused runtime parts loaded into _images for the mocks (id -> PNG path). Read only, never re-exported.
const EXT: Dictionary = {
	"title_ribbon": "res://assets/ui/art/phase2/title_ribbon.png",
	"panel_cream": "res://assets/ui/art/phase2/panel_cream.png",
	"button_back": "res://assets/ui/art/phase2/button_back.png",
	"book_chip": "res://assets/ui/art/phase2/book_chip.png",
	"book_stat_tile": "res://assets/ui/art/phase2/book_stat_tile.png",
	"state_lock": "res://assets/ui/art/phase2/state_lock.png",
	"card_plate_locked": "res://assets/ui/art/phase2/card_plate_locked.png",
	"tab_plate": "res://assets/ui/art/phase2/tab_plate.png",
	"tab_plate_on": "res://assets/ui/art/phase2/tab_plate_on.png",
	"sparkle": "res://assets/ui/art/phase2/sparkle.png",
	"home_play": "res://assets/ui/art/home/home_play.png",
	"icon_crown": "res://assets/ui/art/home/icon_crown.png",
	"icon_settings": "res://assets/ui/art/home/icon_settings.png",
	"icon_shop": "res://assets/ui/art/home/icon_shop.png",
	"badge_alert": "res://assets/ui/art/home/badge_alert.png",
	"state_scene": "res://assets/ui/art/phase3/state_scene.png",
	"shop_icon_pop": "res://assets/ui/art/phase3/shop_icon_pop.png",
	"shop_icon_shrink": "res://assets/ui/art/phase3/shop_icon_shrink.png",
	"shop_icon_wave": "res://assets/ui/art/phase3/shop_icon_wave.png",
	"pip_on": "res://assets/ui/art/phase3/pip_on.png",
	"revive": "res://assets/ui/art/m4/revive.png",
	"plus5_drops": "res://assets/ui/art/m4/plus5_drops.png",
	"leaderboard_cup": "res://assets/ui/art/m4/leaderboard_cup.png",
}

## Files that fade out: the borders that must be fully transparent (none in Phase 4; kept for the shared check).
const FADE: Dictionary = {}

## The opaque pictures: opaque at the centre and 60 px inside each corner (none in Phase 4: every file has alpha).
const OPAQUE: Array[String] = []
const FORBIDDEN: Array[String] = ["<text", "<tspan", "<textPath", "<image", "<foreignObject", "font-family"]

## The glass plates over the water (phase4-screens.md part 9, C13): id -> the middle region checked for alpha <= 0.7.
## Nine-patches: their stretch cell. Pictures: the central half of the canvas.
const GLASS: Dictionary = {
	"hud_pill": Rect2i(40, 40, 120, 40),
	"hud_chip": Rect2i(40, 40, 80, 12),
	"tray_button": Rect2i(33, 33, 66, 66),
	"tray_slot": Rect2i(33, 33, 66, 66),
	"hud_toast": Rect2i(40, 40, 120, 20),
}

const SPECIES: Array[String] = ["plankton", "shrimp", "crab", "clownfish", "puffer", "turtle", "octopus", "dolphin",
		"shark", "whale", "blue_whale"]
const SPECIES_NAMES: Array[String] = ["Plankton", "Shrimp", "Crab", "Clownfish", "Puffer", "Turtle", "Octopus",
		"Dolphin", "Shark", "Whale", "Blue whale"]
const TIER_NAMES: Array[String] = ["Shallows", "Sandbar", "Tide Pools", "Open Water", "Kelp Reef", "The Deep",
		"Storm Shelf", "Abyss Gate"]
const COIN_SHORT_HEX: String = "#B3122E"
const BLUE_TEXT_HEX: String = "#1F5FAA"
const REPLAY_GREY_HEX: String = "#6B6D80"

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
	_log("export_phase4 (SOU-242)")
	if _setup_font():
		_export_all()
		if _errors == 0:
			_glass_checks()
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


## NEW in Phase 4: no pixel of a glass plate's middle region above alpha 0.70 (phase4-screens.md C13).
func _glass_checks() -> void:
	for id: String in GLASS:
		if not _images.has(id):
			_fail("glass check: %s was not exported" % id)
			continue
		var img: Image = _images[id]
		var r: Rect2i = GLASS[id]
		var peak: float = 0.0
		for y: int in range(r.position.y, r.end.y):
			for x: int in range(r.position.x, r.end.x):
				peak = maxf(peak, img.get_pixel(x, y).a)
		if peak > GLASS_MAX_ALPHA + 0.004:
			_fail("%s: alpha %.3f in the middle region %s is above %.2f" % [id, peak, str(r), GLASS_MAX_ALPHA])
		else:
			_log("ok   %s: middle region %s peak alpha %.3f (limit %.2f)" % [id, str(r), peak, GLASS_MAX_ALPHA])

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



# --------------------------------------------------------------------------------------------- Phase 4 helpers

## An SVG asset file (128 x 128 or any square canvas) rendered at `px` pixels.
func _svg_px(path: String, px: int) -> Image:
	var text: String = _text(path)
	if text == "":
		return Image.create_empty(px, px, false, Image.FORMAT_RGBA8)
	var w: float = 128.0
	var head: String = text.get_slice("<svg", 1).get_slice(">", 0)
	if head.contains('width="'):
		w = float(head.get_slice('width="', 1).get_slice('"', 0))
	return _svg_image(text, float(px) / maxf(w, 1.0))


## An icon and a text as ONE centred group (HomeArtButton centred_group): icon `icon_px`, gap 12, the text's cap
## height centred on centre.y. When `align` is "left", centre.x is the group's left edge.
func _icon_group(img: Image, icon: Image, icon_px: int, text: String, font_px: float, fill: String,
		centre: Vector2, gap: int = 12, outline: String = "", ow: float = 0.0, align: String = "center") -> void:
	var lab: Image = _label(text, font_px * CAP, fill, outline, ow)
	var tw: int = icon_px + gap + lab.get_width() - roundi((ow + 4.0) * 2.0)
	var left: float = centre.x - tw * 0.5 if align == "center" else centre.x
	_blend_center(img, icon, Vector2(left + icon_px * 0.5, centre.y), icon_px, icon_px)
	_put_label(img, text, font_px * CAP, fill, Vector2(left + icon_px + gap, centre.y), outline, ow, "left")


## A primary (gold) modal button 856 x h at (112, y): home_play, icon 72 + label 84 navy as one centred group.
func _primary(img: Image, y: int, icon: Image, text: String, h: int = 184) -> void:
	_blend(img, _nine("home_play", 856, h), Vector2i(112, y))
	_icon_group(img, icon, 72, text, 84.0, NAVY_HEX, Vector2(540, y + h * 0.5 - 4))


## A secondary (cream) modal button 856 x 136 at (112, y): button_back, icon 56 + label 64 navy.
func _secondary(img: Image, y: int, icon: Image, text: String, x: int = 112, w: int = 856) -> void:
	_blend(img, _nine("button_back", w, 136), Vector2i(x, y))
	if icon == null:
		_put_label(img, text, 64.0 * CAP, NAVY_HEX, Vector2(x + w * 0.5, y + 62))
	else:
		_icon_group(img, icon, 56, text, 64.0, NAVY_HEX, Vector2(x + w * 0.5, y + 62))


## An ad row 856 x 136 at (112, y) (phase4-screens.md 1.2): watch_plate, watch_icon 72 at the left, the label 56
## navy, the reward picture 88 at the right.
func _watch_row(img: Image, y: int, text: String, reward_id: String) -> void:
	_blend(img, _nine("watch_plate", 856, 136), Vector2i(112, y))
	_blend_center(img, _images["watch_icon"], Vector2(112 + 28 + 36, y + 63), 72, 72)
	_put_label(img, text, 56.0 * CAP, NAVY_HEX, Vector2(112 + 28 + 72 + 24, y + 63), "", 0.0, "left")
	_blend_fit(img, _images[reward_id], Vector2(112 + 856 - 28 - 44, y + 63), 88)


## The 4 px divider in navy at 18 %, 760 wide, centred (phase4-screens.md 2.1 item 5).
func _divider(img: Image, y: int) -> void:
	img.blend_rect(_solid(760, 4, Color(NAVY.r, NAVY.g, NAVY.b, 0.18)), Rect2i(0, 0, 760, 4), Vector2i(160, y))


func _solid(w: int, h: int, c: Color) -> Image:
	var s: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	s.fill(c)
	return s


## The Ocean Book row (2.1 item 7): "NEW IN BOOK" 32, up to 5 creature bodies at 64, "+n" 32, "+N" 32 gold, gap 12,
## centred on (540, cy).
func _book_row(img: Image, cy: float, species: Array, extra: int, coins: int) -> void:
	var cap: Image = _label("NEW IN BOOK", 32.0 * CAP, NAVY_HEX)
	var more: Image = _label("+%d" % extra, 32.0 * CAP, NAVY_HEX) if extra > 0 else null
	var gold: Image = _label("+%d" % coins, 32.0 * CAP, GOLD_DARK_HEX)
	var n: int = mini(species.size(), 5)
	var total: int = cap.get_width() - 8 + 12 + n * 76 + (more.get_width() - 8 + 12 if more != null else 0) + gold.get_width() - 8
	var x: float = 540.0 - total * 0.5
	_put_label(img, "NEW IN BOOK", 32.0 * CAP, NAVY_HEX, Vector2(x, cy), "", 0.0, "left")
	x += cap.get_width() - 8 + 12
	for i: int in range(n):
		_blend_body(img, _creature(str(species[i]), false), Vector2(x + 32, cy), 64)
		x += 76
	if more != null:
		_put_label(img, "+%d" % extra, 32.0 * CAP, NAVY_HEX, Vector2(x, cy), "", 0.0, "left")
		x += more.get_width() - 8 + 12
	_put_label(img, "+%d" % coins, 32.0 * CAP, GOLD_DARK_HEX, Vector2(x, cy), "", 0.0, "left")


## DIM (UiTokens.DIM, unchanged) over the whole picture.
func _dim(img: Image) -> void:
	img.blend_rect(_solid(img.get_width(), img.get_height(), DIM), Rect2i(0, 0, img.get_width(), img.get_height()), Vector2i.ZERO)


## A modal over the frozen pool (phase4-screens.md 1): panel_cream 952 x panel_h with its bottom on S_bot (1864 at
## 1080 x 1920 without insets; Pause: 1768), the banner 720 x 160 at (180, p - 80) with the title 72 white outline 6
## in its middle box (centre y p). Returns p.
func _modal(img: Image, panel_h: int, banner_id: String, title: String, bottom: int = 1864) -> int:
	var p: int = bottom - panel_h
	_blend(img, _nine("panel_cream", 952, panel_h), Vector2i(64, p))
	_blend(img, _images[banner_id], Vector2i(180, p - 80))
	_put_label(img, title, 72.0 * CAP, WHITE_HEX, Vector2(540, p), NAVY_HEX, 6.0)
	return p


## The creature bubble (style-sheet 2a) of diameter d.
func _bubble(d: int) -> Image:
	var svg: String = '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 400 400">' % [d, d]
	svg += '<circle cx="200" cy="200" r="194" fill="#FFFFFF" fill-opacity="0.12"/>'
	svg += '<circle cx="200" cy="200" r="196" fill="none" stroke="#FFFFFF" stroke-opacity="0.6" stroke-width="8"/>'
	svg += '<path d="M 110.3 124.9 A 196 196 0 0 1 69.6 195.4" fill="none" stroke="#FFFFFF" stroke-opacity="0.95" stroke-width="8" stroke-linecap="round"/></svg>'
	return _svg_image(svg, 1.0)


## A creature in its bubble at `centre` with collider radius r (sprite = r x 2 x 512 / 400).
func _piece(img: Image, species: String, centre: Vector2, r: float, flip: bool = false) -> void:
	var bubble: Image = _bubble(roundi(r * 2.0))
	_blend_center(img, bubble, centre, bubble.get_width(), bubble.get_height())
	var sprite: int = roundi(r * 2.0 * 512.0 / 400.0)
	_blend_center(img, _creature(species, flip), centre, sprite, sprite)


## A ring stroke drawn as an SVG (the gold timer ring, the chip rings, the meter ring).
func _ring(d: int, width: float, colour: String, opacity: float, from_deg: float = 0.0, to_deg: float = 360.0) -> Image:
	var r: float = d * 0.5 - width * 0.5
	var c: float = d * 0.5
	var svg: String = '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">' % [d, d, d, d]
	if to_deg - from_deg >= 360.0:
		svg += '<circle cx="%f" cy="%f" r="%f" fill="none" stroke="%s" stroke-opacity="%f" stroke-width="%f"/>' % [c, c, r, colour, opacity, width]
	else:
		var a0: float = deg_to_rad(from_deg - 90.0)
		var a1: float = deg_to_rad(to_deg - 90.0)
		var large: int = 1 if to_deg - from_deg > 180.0 else 0
		svg += '<path d="M %f %f A %f %f 0 %d 1 %f %f" fill="none" stroke="%s" stroke-opacity="%f" stroke-width="%f" stroke-linecap="round"/>' \
				% [c + r * cos(a0), c + r * sin(a0), r, r, large, c + r * cos(a1), c + r * sin(a1), colour, opacity, width]
	svg += "</svg>"
	return _svg_image(svg, 1.0)


## The frozen pool at 1080 x 1920 (T = 0): sky, the pool (water x 30..1050, y 360..1836, navy walls 8 px, a sand
## strip, bubbles), the limit line (dashed #FF5C5C at y 708, never covered), a settled pile (the style-sheet game-screen
## positions), the waiting piece at the drop point (540, 260), and the NEW HUD art of part 4 at today's rectangles.
## level_mode: the goal pill replaces the Best pill, the Bloom and Slack chips show. fan_open: the three slots (and
## the Assist slot) around the button, the Pop slot armed. with_toast: the Book toast at the screen's centre.
func _pool_scene(level_mode: bool, fan_open: bool, with_toast: bool) -> Image:
	var w: int = 1080
	var h: int = 1920
	var img: Image = _gradient_bg(w, h, Color("#8EDBFF"), Color("#D8F3FF"))
	# clouds
	var cloud: Image = _svg_image('<svg xmlns="http://www.w3.org/2000/svg" width="320" height="120" viewBox="0 0 320 120"><g fill="#FFFFFF" fill-opacity="0.9"><ellipse cx="90" cy="80" rx="80" ry="34"/><ellipse cx="150" cy="60" rx="70" ry="40"/><ellipse cx="230" cy="82" rx="86" ry="32"/></g></svg>', 1.0)
	_blend(img, cloud, Vector2i(-40, 230))
	_blend(img, cloud, Vector2i(760, 200))
	# the pool water and walls
	var pool: String = '<svg xmlns="http://www.w3.org/2000/svg" width="1080" height="1920" viewBox="0 0 1080 1920">'
	pool += '<defs><linearGradient id="w" x1="0" y1="360" x2="0" y2="1836" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#8FE3F8"/><stop offset="0.5" stop-color="#4FB8EC"/><stop offset="1" stop-color="#2A8FD0"/></linearGradient>'
	pool += '<linearGradient id="s" x1="0" y1="1756" x2="0" y2="1836" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#F6DFAA"/><stop offset="1" stop-color="#D9B06E"/></linearGradient></defs>'
	pool += '<path d="M 30 360 L 1050 360 L 1050 1796 Q 1050 1836 1010 1836 L 70 1836 Q 30 1836 30 1796 Z" fill="url(#w)"/>'
	pool += '<path d="M 30 1770 C 200 1750, 400 1780, 540 1766 C 700 1750, 900 1780, 1050 1760 L 1050 1796 Q 1050 1836 1010 1836 L 70 1836 Q 30 1836 30 1796 Z" fill="url(#s)"/>'
	pool += '<path d="M 30 360 C 120 350, 200 372, 300 362 C 420 350, 520 374, 640 362 C 760 350, 880 374, 1050 360" fill="none" stroke="#FFFFFF" stroke-opacity="0.8" stroke-width="5"/>'
	pool += '<g fill="#FFFFFF" fill-opacity="0.3"><circle cx="270" cy="630" r="9"/><circle cx="615" cy="400" r="7"/><circle cx="545" cy="560" r="6"/><circle cx="920" cy="830" r="10"/><circle cx="715" cy="905" r="7"/><circle cx="850" cy="1260" r="8"/></g>'
	pool += '<g fill="#2B2D42"><rect x="22" y="352" width="8" height="1484" rx="4"/><rect x="1050" y="352" width="8" height="1484" rx="4"/><path d="M 22 1796 Q 22 1844 70 1844 L 1010 1844 Q 1058 1844 1058 1796 L 1050 1796 Q 1050 1836 1010 1836 L 70 1836 Q 30 1836 30 1796 Z"/></g>'
	pool += '<path d="M 70 708 L 1010 708" fill="none" stroke="#FF5C5C" stroke-width="4" stroke-dasharray="24 16"/>'
	pool += '</svg>'
	_blend(img, _svg_image(pool, 1.0), Vector2i.ZERO)
	# the settled pile (style-sheet 8, the game-screen mock positions)
	_piece(img, "shark", Vector2(225, 1665), 155)
	_piece(img, "blue_whale", Vector2(594.3, 1600), 220, true)
	_piece(img, "turtle", Vector2(867.8, 1735), 85)
	_piece(img, "clownfish", Vector2(342.5, 1492.1), 54)
	_piece(img, "crab", Vector2(112, 1503.6), 42)
	_piece(img, "puffer", Vector2(942, 1601.2), 68, true)
	_piece(img, "shrimp", Vector2(405.3, 1433.4), 32)
	# the waiting piece at the drop point with the timer ring (code-drawn, gold, never covered)
	_piece(img, "plankton", Vector2(540, 260), 24)
	if level_mode:
		var ring: Image = _ring(84, 6, "#FFC531", 1.0, 0.0, 250.0)
		_blend_center(img, ring, Vector2(540, 260), 84, 84)
	# --- the HUD (phase4-screens.md 4.2, T = 0) ---
	_blend(img, _images["hud_pause"], Vector2i(24, 8))
	if level_mode:
		# goal pill 392 x 144: the goal box (creature 76 + "MAKE"), a divider, the drops chip (amber here)
		_blend(img, _nine("hud_pill", 392, 144), Vector2i(176, 8))
		_blend_body(img, _creature("turtle", false), Vector2(176 + 72, 8 + 64), 76)
		_put_label(img, "MAKE", 28.0 * CAP, NAVY_HEX, Vector2(176 + 72, 8 + 118))
		img.blend_rect(_solid(4, 88, Color(NAVY.r, NAVY.g, NAVY.b, 0.18)), Rect2i(0, 0, 4, 88), Vector2i(176 + 138, 8 + 28))
		_blend(img, _nine("hud_chip_amber", 200, 88), Vector2i(176 + 164, 8 + 28))
		_icon_group(img, _svg_px(LEVELS_ART + "goal_drops.svg", 44), 44, "12", 44.0, NAVY_HEX, Vector2(176 + 264, 8 + 72), 10)
		# the Bloom and Slack chips at (24, 278) and (186, 278) with their code rings and the m5 glyphs
		_blend(img, _nine("hud_chip", 152, 96), Vector2i(24, 278))
		_blend_center(img, _ring(64, 5, "#C9F25C", 1.0, 0.0, 300.0), Vector2(24 + 44, 278 + 44), 64, 64)
		_blend_center(img, _svg_px(M5_ART + "chip_bloom.svg", 56), Vector2(24 + 44, 278 + 44), 56, 56)
		_put_label(img, "x2", 34.0 * CAP, NAVY_HEX, Vector2(24 + 112, 278 + 46))
		_blend(img, _nine("hud_chip", 200, 96), Vector2i(186, 278))
		_blend_center(img, _ring(64, 5, "#7CC6F2", 1.0, 0.0, 200.0), Vector2(186 + 44, 278 + 44), 64, 64)
		_blend_center(img, _svg_px(M5_ART + "chip_slack.svg", 56), Vector2(186 + 44, 278 + 44), 56, 56)
		_put_label(img, "Slack", 34.0 * CAP, NAVY_HEX, Vector2(186 + 134, 278 + 46))
	else:
		_blend(img, _nine("hud_pill", 270, 136), Vector2i(176, 8))
		_icon_group(img, _svg_px(STAR_SVG, 44), 44, "BEST", 36.0, NAVY_HEX, Vector2(176 + 135, 8 + 44), 10)
		_put_label(img, "581", 52.0 * CAP, NAVY_HEX, Vector2(176 + 135, 8 + 100))
	# the score, white with the SCORE_OUTLINE outline, 6 under the pill (style sheet 17.3)
	_put_label(img, "35", 96.0 * CAP, WHITE_HEX, Vector2(24, 150 + 48), SCORE_OUTLINE_HEX, 7.0, "left")
	# the hint pill (shown only while a slot is armed)
	if fan_open:
		_blend(img, _nine("hud_pill", 248, 106), Vector2i(584, 24))
		_put_label(img, "Tap a piece", 30.0 * CAP, NAVY_HEX, Vector2(584 + 124, 24 + 53))
	# the Next porthole, its creature and the tag
	_blend(img, _images["hud_porthole"], Vector2i(848, 8))
	_blend_body(img, _creature("octopus", false), Vector2(952, 112), 120)
	_blend(img, _nine("hud_next_tag", 136, 56), Vector2i(884, 168))
	_put_label(img, "NEXT", 42.0 * CAP, NAVY_HEX, Vector2(952, 168 + 25))
	# the power-up button at centre (952, 302): the glass disc, the meter ring (code), the shell icon 104, the owned dot
	_blend_center(img, _images["tray_button"], Vector2(952, 302), 132, 132)
	_blend_center(img, _ring(132, 8, "#FFC531", 1.0, 0.0, 220.0), Vector2(952, 302), 132, 132)
	_blend_center(img, _svg_px(POWERUP_ICON, 104), Vector2(952, 302), 104, 104)
	var dot: Image = _svg_image('<svg xmlns="http://www.w3.org/2000/svg" width="28" height="28" viewBox="0 0 28 28"><circle cx="14" cy="14" r="11" fill="#FFC531" stroke="#2B2D42" stroke-width="4"/></svg>', 1.0)
	_blend_center(img, dot, Vector2(952 + 52, 302 - 52), 28, 28)
	if fan_open:
		var slots: Array = [["shop_icon_pop", Vector2(952 - 205, 302), "x 1", true], ["shop_icon_shrink", Vector2(952 - 150, 302 + 140), "x 1", false],
				["shop_icon_wave", Vector2(952, 302 + 185), "x 2", false]]
		for s: Array in slots:
			var c: Vector2 = s[1]
			var armed: bool = bool(s[3])
			if armed:
				_blend_center(img, _images["tray_slot_armed"], Vector2(c.x, c.y - 12), 148, 148)
				c = Vector2(c.x, c.y - 12)
			_blend_center(img, _images["tray_slot"], c, 132, 132)
			_blend_center(img, _images[str(s[0])], c, 104, 104)
			_blend(img, _nine("tray_badge", 60, 44), Vector2i(roundi(c.x + 66 - 4 - 60), roundi(c.y - 66 + 4)))
			_put_label(img, str(s[2]), 38.0 * CAP, WHITE_HEX, Vector2(c.x + 66 - 4 - 30, c.y - 66 + 4 + 22))
		# the Assist slot: the gift ribbon 96 and the FREE badge
		var a: Vector2 = Vector2(952 - 345, 302)
		_blend_center(img, _images["tray_slot"], a, 132, 132)
		_blend_center(img, _svg_px(LEVELS_ART + "gift_ribbon.svg", 96), a, 96, 96)
		_blend(img, _nine("tray_badge_free", 60, 32), Vector2i(roundi(a.x + 66 - 4 - 60), roundi(a.y - 66 + 4)))
		_put_label(img, "FREE", 24.0 * CAP, NAVY_HEX, Vector2(a.x + 66 - 4 - 30, a.y - 66 + 4 + 16))
	if with_toast:
		var tx: int = 540 - 185
		var ty: int = 960 - 53
		_blend(img, _nine("hud_toast", 370, 106), Vector2i(tx, ty))
		_blend_body(img, _creature("puffer", false), Vector2(tx + 24 + 38, ty + 53), 76)
		_put_label(img, "NEW", 30.0 * CAP, PURPLE_DARK_HEX, Vector2(tx + 110, ty + 34), "", 0.0, "left")
		_put_label(img, "Puffer", 40.0 * CAP, NAVY_HEX, Vector2(tx + 110, ty + 72), "", 0.0, "left")
		_icon_group(img, _coin(36), 36, "+20", 32.0, GOLD_DARK_HEX, Vector2(tx + 370 - 24 - 50, ty + 53), 8)
	return img


# --------------------------------------------------------------------------------------------- review 1: mocks

func _review_mocks() -> void:
	var m1: Image = _mock_game_over(true)
	m1.save_png(ProjectSettings.globalize_path(REVIEW + "mock_game_over_new_best_1080x1920.png"))
	_vs_before(m1, "before_18_game_over.png", "mock_game_over_new_best_vs_before.png", "Game Over, new best, Revive offered, 7 Book entries")
	var m2: Image = _mock_game_over(false)
	m2.save_png(ProjectSettings.globalize_path(REVIEW + "mock_game_over_plain_1080x1920.png"))
	_vs_before(m2, "before_18_game_over.png", "mock_game_over_plain_vs_before.png", "Game Over, not a new best, no Revive, no Book row")
	var m3: Image = _mock_level_clear()
	m3.save_png(ProjectSettings.globalize_path(REVIEW + "mock_level_clear_1080x1920.png"))
	_vs_before(m3, "before_19_level_win.png", "mock_level_clear_vs_before.png", "Level clear, 3 stars, tier clear + trophy")
	var m4: Image = _mock_not_this_time()
	m4.save_png(ProjectSettings.globalize_path(REVIEW + "mock_not_this_time_1080x1920.png"))
	_vs_before(m4, "before_20_level_fail.png", "mock_not_this_time_vs_before.png", "Not this time, the pile, Revive offered")
	var m5: Image = _mock_hud_endless()
	m5.save_png(ProjectSettings.globalize_path(REVIEW + "mock_hud_endless_1080x1920.png"))
	_vs_before(m5, "before_15_game_endless.png", "mock_hud_endless_vs_before.png", "The HUD over the pool (endless) with a Book toast")
	var m6: Image = _mock_tray_armed()
	m6.save_png(ProjectSettings.globalize_path(REVIEW + "mock_tray_armed_1080x1920.png"))
	_vs_before(m6, "before_16_game_powerups.png", "mock_tray_armed_vs_before.png", "Level mode: the fan open, Pop armed, chips, goal pill")
	var m7: Image = _mock_pause()
	m7.save_png(ProjectSettings.globalize_path(REVIEW + "mock_pause_1080x1920.png"))
	_vs_before(m7, "before_17_pause.png", "mock_pause_vs_before.png", "Paused (endless)")
	var m8: Image = _mock_settings()
	m8.save_png(ProjectSettings.globalize_path(REVIEW + "mock_settings_1080x1920.png"))
	_vs_before(m8, "before_10_settings.png", "mock_settings_vs_before.png", "Settings (release build)")
	var m9: Image = _mock_levels_climb()
	m9.save_png(ProjectSettings.globalize_path(REVIEW + "mock_levels_climb_1080x1920.png"))
	_vs_before(m9, "before_12_levels_climb.png", "mock_levels_climb_vs_before.png", "Levels, Climb (tier 8 open, tier 6 locked)")
	var m10: Image = _mock_levels_events()
	m10.save_png(ProjectSettings.globalize_path(REVIEW + "mock_levels_events_1080x1920.png"))
	_vs_before(m10, "before_13_levels_events.png", "mock_levels_events_vs_before.png", "Levels, Events tab")
	var m11: Image = _mock_start_card(m9)
	m11.save_png(ProjectSettings.globalize_path(REVIEW + "mock_level_start_card_1080x1920.png"))
	_vs_before(m11, "before_14_level_start_card.png", "mock_level_start_card_vs_before.png", "The level start card (Level 5, Make Turtle)")
	_log("ok   review: eleven mocks at 1080 x 1920 and their *_vs_before sheets")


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


## Game Over (phase4-screens.md 2): the 1560 panel (p = 304), banner_blue "Game Over", the score hero, the New best
## pill (new_best), the Best line, the divider, the two cells (largest creature on state_scene; coins), the Book row,
## the Revive slot (new_best), Play again, Home, Shop.
func _mock_game_over(new_best: bool) -> Image:
	var img: Image = _pool_scene(false, false, false)
	_dim(img)
	var p: int = _modal(img, 1560, "banner_blue", "Game Over")
	_put_label(img, "SCORE", 32.0 * CAP, NAVY_HEX, Vector2(540, p + 122))
	var score: String = "48 210" if new_best else "1 284"
	_put_label(img, score, 176.0 * CAP, SCORE_OUTLINE_HEX, Vector2(540, p + 234))
	var star: Image = _svg_px(STAR_SVG, 64)
	_blend_center(img, star, Vector2(540 - 376, p + 234), 64, 64)
	_blend_center(img, star, Vector2(540 + 312, p + 234), 64, 64)
	if new_best:
		_blend(img, _nine("new_best_pill", 440, 72), Vector2i(320, p + 332))
		_icon_group(img, _images["badge_new_best"], 56, "New best!", 48.0, NAVY_HEX, Vector2(540, p + 332 + 33))
	_icon_group(img, _images["icon_crown"], 48, "Best " + score if new_best else "Best 48 210", 44.0, NAVY_HEX, Vector2(540, p + 444))
	_divider(img, p + 484)
	# cell 6a: the largest creature on the state scene fitted into 400 x 176 (the spec's box: 167 x 176 by aspect)
	var scene: Image = _images["state_scene"]
	var sc: float = minf(400.0 / scene.get_width(), 176.0 / scene.get_height())
	var sw: int = roundi(scene.get_width() * sc)
	var sh: int = roundi(scene.get_height() * sc)
	var scx: int = 112 + (400 - sw) / 2
	_blend(img, _scaled(scene, sw, sh), Vector2i(scx, p + 504))
	var largest: String = "shark" if new_best else "dolphin"
	_blend_body(img, _creature(largest, false), Vector2(scx + sw * 0.5, p + 504 + sh * 0.52), 136)
	_put_label(img, "Shark" if new_best else "Dolphin", 40.0 * CAP, NAVY_HEX, Vector2(scx + sw * 0.5, p + 710))
	# cell 6b: coins
	_icon_group(img, _svg_px(COIN_BIG_SVG, 72), 72, "+64", 96.0, GOLD_DARK_HEX, Vector2(768, p + 588))
	_icon_group(img, _coin(36), 36, "2 450", 36.0, NAVY_HEX, Vector2(768, p + 672), 8)
	if new_best:
		_book_row(img, p + 784, ["plankton", "shrimp", "crab", "clownfish", "puffer"], 2, 140)
		_watch_row(img, p + 840, "Watch: Revive", "revive")
	_primary(img, p + 1024, _images["icon_restart"], "Play again")
	_secondary(img, p + 1224, _images["icon_home"], "Home")
	_secondary(img, p + 1376, _images["icon_shop"], "Shop")
	_log("info mock game over (new best %s): p %d, buttons at %d / %d / %d" % [str(new_best), p, p + 1024, p + 1224, p + 1376])
	return img


## Level clear (3.1): the 1360 panel (p = 504), banner_gold, three gold stars with glyphs, captions, divider, the coin
## row, the total, the rows (Tier clear + Trophy, Events open, Book row), Next level, Try again, Levels, Home.
func _mock_level_clear() -> Image:
	var img: Image = _pool_scene(true, false, false)
	_dim(img)
	var p: int = _modal(img, 1360, "banner_gold", "Level clear")
	var caps: Array[String] = ["Clear", "No power-ups", "Calm water"]
	var glyphs: Array[String] = ["", "star_glyph_no_powerups", "star_glyph_calm"]
	for i: int in range(3):
		var sx: int = 540 - 242 + i * 242 - 56
		var sy: int = p + 104
		_blend_center(img, _images["star_gold"], Vector2(sx + 56, sy + 56), 112, 112)
		if glyphs[i] != "":
			_blend_center(img, _images[glyphs[i]], Vector2(sx + 90, sy + 90), 44, 44)
		_put_label(img, caps[i], 34.0 * CAP, NAVY_HEX, Vector2(sx + 56, p + 244))
	_divider(img, p + 280)
	_icon_group(img, _svg_px(COIN_BIG_SVG, 72), 72, "+45", 96.0, GOLD_DARK_HEX, Vector2(540, p + 344))
	_icon_group(img, _coin(36), 36, "2 495", 36.0, NAVY_HEX, Vector2(540, p + 416), 8)
	# rows slot
	var tier: Image = _label("Tier clear", 32.0 * CAP, NAVY_HEX)
	var plus: Image = _label("+40", 32.0 * CAP, GOLD_DARK_HEX)
	var trophy: Image = _label("Trophy", 32.0 * CAP, NAVY_HEX)
	var tw: int = 40 + 12 + tier.get_width() - 8 + 12 + plus.get_width() - 8 + 24 + 64 + 12 + trophy.get_width() - 8
	var x: float = 540.0 - tw * 0.5
	_blend_center(img, _svg_px(STAR_SVG, 40), Vector2(x + 20, p + 472), 40, 40)
	x += 52
	_put_label(img, "Tier clear", 32.0 * CAP, NAVY_HEX, Vector2(x, p + 472), "", 0.0, "left")
	x += tier.get_width() - 8 + 12
	_put_label(img, "+40", 32.0 * CAP, GOLD_DARK_HEX, Vector2(x, p + 472), "", 0.0, "left")
	x += plus.get_width() - 8 + 24
	_blend_center(img, _svg_px(TROPHY_SVG, 64), Vector2(x + 32, p + 472), 64, 64)
	x += 76
	_put_label(img, "Trophy", 32.0 * CAP, NAVY_HEX, Vector2(x, p + 472), "", 0.0, "left")
	_icon_group(img, _images["icon_levels"], 40, "Events open", 32.0, NAVY_HEX, Vector2(540, p + 528))
	_book_row(img, p + 596, ["turtle"], 0, 20)
	_primary(img, p + 672, _images["icon_play"], "Next level")
	_secondary(img, p + 872, _images["icon_restart"], "Try again")
	_secondary(img, p + 1024, _images["icon_levels"], "Levels")
	_secondary(img, p + 1176, _images["icon_home"], "Home")
	_log("info mock level clear: p %d" % p)
	return img


## Not this time (3.2): the 1280 panel (p = 584), banner_wood, the cause, the progress chip, a Book row, the Revive
## slot, Try again, Levels, Home, Shop.
func _mock_not_this_time() -> Image:
	var img: Image = _pool_scene(true, false, false)
	_dim(img)
	var p: int = _modal(img, 1280, "banner_wood", "Not this time")
	_put_label(img, "The pile got too high.", 52.0 * CAP, NAVY_HEX, Vector2(540, p + 132))
	_blend(img, _tinted(_nine("book_chip", 760, 96), CREAM), Vector2i(160, p + 176))
	_put_label(img, "Score 410 / 460", 48.0 * CAP, NAVY_HEX, Vector2(540, p + 176 + 46))
	_book_row(img, p + 328, ["crab"], 0, 20)
	_watch_row(img, p + 408, "Watch: Revive", "revive")
	_primary(img, p + 592, _images["icon_restart"], "Try again")
	_secondary(img, p + 792, _images["icon_levels"], "Levels")
	_secondary(img, p + 944, _images["icon_home"], "Home")
	_secondary(img, p + 1096, _images["icon_shop"], "Shop")
	_log("info mock not this time: p %d" % p)
	return img


func _mock_hud_endless() -> Image:
	var img: Image = _pool_scene(false, false, true)
	_log("info mock hud endless: Best pill, porthole, tray button, Book toast at the centre")
	return img


func _mock_tray_armed() -> Image:
	var img: Image = _pool_scene(true, true, false)
	_log("info mock tray armed: level mode, goal pill 392 x 144, chips at y 278, fan open with Pop armed and lifted 12")
	return img


## Pause (part 5): the 792 panel with its bottom at S_bot - 96 (p = 976), banner_wood "Paused", Resume, Restart,
## Settings, Home.
func _mock_pause() -> Image:
	var img: Image = _pool_scene(false, false, false)
	_dim(img)
	var p: int = _modal(img, 792, "banner_wood", "Paused", 1768)
	_primary(img, p + 104, _images["icon_play"], "Resume")
	_secondary(img, p + 304, _images["icon_restart"], "Restart")
	_secondary(img, p + 456, _images["icon_settings"], "Settings")
	_secondary(img, p + 608, _images["icon_home"], "Home")
	_log("info mock pause: p %d, Home at %d" % [p, p + 608])
	return img


## A switch 144 x 80 at (x, y): the track and the knob (left when off, right when on).
func _switch(img: Image, x: int, y: int, on: bool) -> void:
	_blend(img, _images["switch_track_on" if on else "switch_track_off"], Vector2i(x, y))
	_blend_center(img, _images["switch_knob"], Vector2(x + (102 if on else 38), y + 40), 68, 68)


## A toggle row w x 136 at (x, y): settings_row, icon 56 + label 44 at the left, the switch at the right 24 in.
func _toggle_row(img: Image, x: int, y: int, w: int, icon: Image, text: String, on: bool) -> void:
	_blend(img, _nine("settings_row", w, 136), Vector2i(x, y))
	_icon_group(img, icon, 56, text, 44.0, NAVY_HEX, Vector2(x + 28, y + 64), 16, "", 0.0, "left")
	_switch(img, x + w - 24 - 144, y + 28, on)


## A section header: icon 56 + name 48 DEEP_OCEAN, 64 tall, 24 in from the section's edge.
func _section_header(img: Image, x: int, y: int, icon_id: String, name: String) -> void:
	_icon_group(img, _images[icon_id], 56, name, 48.0, DEEP_OCEAN_HEX, Vector2(x + 24, y + 24 + 32), 16, "", 0.0, "left")


## Settings (part 6), release build: Home's deep water, the ribbon, the 952 x 1536 panel at (64, 168) holding the
## Audio (264), Controls (568) and Privacy (264) sections 24 apart, Back at y 1728.
func _mock_settings() -> Image:
	var img: Image = _deep_water(1080, 1920)
	_ribbon_title(img, "Settings", Rect2i(40, 24, 560, 120), 52.0 * CAP, "left")
	_blend(img, _nine("panel_cream", 952, 1536), Vector2i(64, 168))
	var x: int = 112
	var y: int = 216
	# Audio
	_blend(img, _nine("settings_section", 856, 264), Vector2i(x, y))
	_section_header(img, x, y, "icon_audio", "Audio")
	_toggle_row(img, x + 24, y + 104, 396, _svg_px(ICONS + "sound_on.svg", 56), "Sound", true)
	_toggle_row(img, x + 24 + 396 + 16, y + 104, 396, _svg_px(ICONS + "music_on.svg", 56), "Music", true)
	y += 264 + 24
	# Controls
	_blend(img, _nine("settings_section", 856, 568), Vector2i(x, y))
	_section_header(img, x, y, "icon_controls", "Controls")
	_toggle_row(img, x + 24, y + 104, 808, _svg_px(ICONS + "haptics_on.svg", 56), "Haptics", true)
	_toggle_row(img, x + 24, y + 104 + 152, 808, _images["leaderboard_cup"], "Leaderboard", true)
	_blend(img, _nine("button_back", 808, 136), Vector2i(x + 24, y + 104 + 304))
	_icon_group(img, _svg_px(TROPHY_SVG, 56), 56, "Reset best score", 44.0, NAVY_HEX, Vector2(x + 24 + 404, y + 104 + 304 + 62))
	y += 568 + 24
	# Privacy
	_blend(img, _nine("settings_section", 856, 264), Vector2i(x, y))
	_section_header(img, x, y, "icon_privacy", "Privacy")
	_blend(img, _nine("button_back", 396, 136), Vector2i(x + 24, y + 104))
	_icon_group(img, _images["icon_privacy"], 56, "Privacy policy", 36.0, NAVY_HEX, Vector2(x + 24 + 198, y + 104 + 62))
	_blend(img, _nine("button_back", 396, 136), Vector2i(x + 24 + 412, y + 104))
	_icon_group(img, _images["icon_privacy"], 56, "Privacy options", 34.0, NAVY_HEX, Vector2(x + 24 + 412 + 198, y + 104 + 62))
	_blend(img, _nine("button_back", 952, 136), Vector2i(64, 1728))
	_put_label(img, "Back", 64.0 * CAP, NAVY_HEX, Vector2(540, 1728 + 62))
	_log("info mock settings: panel 952 x 1536 at (64, 168), sections at 216 / 504 / 1096, Back at 1728")
	return img


## One tier panel (7.2) drawn at (x, y): open (596 tall) with the band, the emblem, the name, the rule discs, the
## path dots, the five nodes and the star sockets; or locked (292) with the band and the lock band.
## states: per node 0 locked, 1 open (the next), 2 cleared; stars: per node the earned count (cleared nodes).
func _tier_panel(img: Image, x: int, y: int, tier: int, rules: Array, states: Array, stars: Array) -> void:
	var locked: bool = states.is_empty()
	var ph: int = 292 if locked else 596
	_blend(img, _nine("tier_panel", 952, ph), Vector2i(x, y))
	var dark: bool = tier >= 6
	var bx: int = x + 18
	var by: int = y + 12
	_blend(img, _nine("tier_band_dark" if dark else "tier_band_light", 916, 148), Vector2i(bx, by))
	_blend_center(img, _images["tier_emblem_%d" % tier], Vector2(bx + 916 - 16 - 60, by + 14 + 60), 120, 120)
	if dark:
		_put_label(img, TIER_NAMES[tier - 1], 56.0 * CAP, WHITE_HEX, Vector2(bx + 40, by + 46), NAVY_HEX, 6.0, "left")
	else:
		_put_label(img, TIER_NAMES[tier - 1], 56.0 * CAP, NAVY_HEX, Vector2(bx + 40, by + 46), "", 0.0, "left")
	for i: int in range(rules.size()):
		var c: Vector2 = Vector2(bx + 40 + 28 + i * 72, by + 88 + 28)
		_blend_center(img, _images["rule_plate"], c, 56, 56)
		_blend_center(img, _svg_px(LEVELS_ART + "rule_%s.svg" % str(rules[i]), 44), c, 44, 44)
	if locked:
		_blend(img, _nine("lock_band", 916, 96), Vector2i(bx, by + 148 + 12))
		_icon_group(img, _images["state_lock"], 44, "Locked", 40.0, NAVY_HEX, Vector2(x + 476, by + 148 + 12 + 48))
		return
	# node centres: rows of 3 and 2, nodes 136, 32 apart, cells 136 x 194, 12 between rows
	var cs: Array[Vector2] = [Vector2(x + 372, y + 240), Vector2(x + 540, y + 240), Vector2(x + 708, y + 240),
			Vector2(x + 456, y + 446), Vector2(x + 624, y + 446)]
	# the path dots behind the nodes: segments 1-2, 2-3, 3-4, 4-5, a dot every 36 px
	for seg: int in range(4):
		var a: Vector2 = cs[seg]
		var b: Vector2 = cs[seg + 1]
		var on: bool = int(states[seg]) == 2 and int(states[seg + 1]) == 2
		var seg_len: float = a.distance_to(b)
		var t: float = 36.0
		while t < seg_len - 35.0:
			var d: Vector2 = a.lerp(b, t / seg_len)
			_blend_center(img, _images["map_dot_on" if on else "map_dot"], d, 20, 20)
			t += 36.0
	_blend_center(img, _images["node_finale_ring"], cs[4], 176, 176)
	for i: int in range(5):
		var st: int = int(states[i])
		var id: String = "node_locked" if st == 0 else ("node_open" if st == 1 else "node_cleared")
		_blend_center(img, _images[id], cs[i], 136, 136)
		if st > 0:
			_put_label(img, str(i + 1), 68.0 * CAP, NAVY_HEX, Vector2(cs[i].x, cs[i].y - 2))
		if st == 2:
			var earned: int = int(stars[i])
			for k: int in range(3):
				var sc: Vector2 = Vector2(cs[i].x + (k - 1) * 48, cs[i].y + 68 + 14 + 22)
				_blend_center(img, _images["star_gold" if k < earned else "star_socket"], sc, 44, 44)
				if k > 0:
					_blend_center(img, _images["star_glyph_no_powerups" if k == 1 else "star_glyph_calm"], Vector2(sc.x + 14, sc.y + 14), 18, 18)


## The Levels top bar: the ribbon at the left, the total pill at the right.
func _levels_top(img: Image, title: String, icon: Image, total: String) -> void:
	_ribbon_title(img, title, Rect2i(40, 24, 560, 120), 52.0 * CAP, "left")
	_blend(img, _nine("hud_pill", 400, 96), Vector2i(640, 36))
	_icon_group(img, icon, 48, total, 44.0, NAVY_HEX, Vector2(840, 84))


## The Levels bottom: the two tabs at y 1568 (the selected one on tab_plate_on) and Back at y 1728.
func _levels_bottom(img: Image, events_selected: bool, new_dot: bool) -> void:
	var y: int = 1568
	if events_selected:
		_blend(img, _nine("tab_plate", 468, 136), Vector2i(64, y))
		_put_label(img, "Climb", 52.0 * CAP, WHITE_HEX, Vector2(64 + 234, y + 64), NAVY_HEX, 5.0)
		_blend(img, _nine("tab_plate_on", 468, 136), Vector2i(548, y))
		_put_label(img, "Events", 52.0 * CAP, NAVY_HEX, Vector2(548 + 234, y + 60))
	else:
		_blend(img, _nine("tab_plate_on", 468, 136), Vector2i(64, y))
		_put_label(img, "Climb", 52.0 * CAP, NAVY_HEX, Vector2(64 + 234, y + 60))
		_blend(img, _nine("tab_plate", 468, 136), Vector2i(548, y))
		_put_label(img, "Events", 52.0 * CAP, WHITE_HEX, Vector2(548 + 234, y + 64), NAVY_HEX, 5.0)
	if new_dot:
		_blend_center(img, _images["badge_alert"], Vector2(548 + 468 - 12, y + 12), 48, 48)
	_blend(img, _nine("button_back", 952, 136), Vector2i(64, 1728))
	_put_label(img, "Back", 64.0 * CAP, NAVY_HEX, Vector2(540, 1728 + 62))


## Levels, Climb (7.1, 7.2): the list 952 x 1376 at (64, 168) with tier 8 open on top (1 and 2 cleared, 3 the next,
## 4 and 5 locked), tier 7 open under it (all cleared), tier 6 locked (clipped at the list's bottom); tabs and Back.
func _mock_levels_climb() -> Image:
	var img: Image = _deep_water(1080, 1920)
	_levels_top(img, "Levels", _svg_px(STAR_SVG, 48), "31 / 120")
	var list: Image = Image.create_empty(952, 1376, false, Image.FORMAT_RGBA8)
	var five: Array = ["tide", "current", "tilt", "timer", "shark"]
	_tier_panel(list, 0, 0, 8, five, [2, 2, 1, 0, 0], [3, 2, 0, 0, 0])
	_tier_panel(list, 0, 596 + 24, 7, five, [2, 2, 2, 2, 2], [3, 3, 2, 3, 1])
	_tier_panel(list, 0, (596 + 24) * 2, 6, five, [], [])
	_blend(img, list, Vector2i(64, 168))
	_levels_bottom(img, false, true)
	_log("info mock levels climb: list at (64, 168) 952 x 1376, tier 8 / 7 open, tier 6 locked, tabs y 1568")
	return img


## One Events band panel (7.3) 952 x 296 at (x, y): the name 56 navy, the difficulty pips, four nodes with "01".."12".
func _band_panel(img: Image, x: int, y: int, name: String, pips: int, first: int, states: Array) -> void:
	_blend(img, _nine("tier_panel", 952, 296), Vector2i(x, y))
	_put_label(img, name, 56.0 * CAP, NAVY_HEX, Vector2(x + 24 + 16, y + 24 + 32), "", 0.0, "left")
	for i: int in range(pips):
		_blend_center(img, _images["pip_on"], Vector2(x + 952 - 24 - 16 - 14 - (pips - 1 - i) * 36, y + 24 + 32), 28, 28)
	for i: int in range(4):
		var c: Vector2 = Vector2(x + 156 + 68 + i * 168, y + 112 + 68)
		var st: int = int(states[i])
		_blend_center(img, _images["node_open" if st == 1 else "node_cleared"], c, 136, 136)
		_put_label(img, "%02d" % (first + i), 68.0 * CAP, NAVY_HEX, Vector2(c.x, c.y - 2))


func _mock_levels_events() -> Image:
	var img: Image = _deep_water(1080, 1920)
	_levels_top(img, "Events", _images["icon_events"], "10 / 12")
	_band_panel(img, 64, 168, "Riptide", 3, 9, [2, 2, 1, 1])
	_band_panel(img, 64, 168 + 296 + 24, "Swell", 2, 5, [2, 2, 2, 2])
	_band_panel(img, 64, 168 + (296 + 24) * 2, "Lagoon", 1, 1, [2, 2, 2, 2])
	_levels_bottom(img, true, false)
	_log("info mock levels events: three band panels 952 x 296 from y 168, Events tab selected")
	return img


## The level start card (7.4) over the Climb map: the 1212 panel (p = 652), banner_blue "Level 5", the tier line,
## the goal and drops tiles, the No rules chip, the explainer, three empty sockets with glyphs and captions, Start
## (856 x 220), Back.
func _mock_start_card(map: Image) -> Image:
	var img: Image = map.duplicate() as Image
	_dim(img)
	var p: int = _modal(img, 1212, "banner_blue", "Level 5")
	_put_label(img, "Tier 1 · Shallows", 40.0 * CAP, NAVY_HEX, Vector2(540, p + 128))
	_blend(img, _nine("book_stat_tile", 400, 200), Vector2i(112, p + 168))
	_blend_body(img, _creature("turtle", false), Vector2(312, p + 168 + 84), 136)
	_put_label(img, "Make Turtle", 36.0 * CAP, NAVY_HEX, Vector2(312, p + 168 + 172))
	_blend(img, _nine("book_stat_tile", 400, 200), Vector2i(568, p + 168))
	_icon_group(img, _svg_px(LEVELS_ART + "goal_drops.svg", 112), 112, "36", 88.0, NAVY_HEX, Vector2(768, p + 168 + 84), 8)
	_put_label(img, "Drops", 36.0 * CAP, NAVY_HEX, Vector2(768, p + 168 + 172))
	var chip: Image = _label("No rules", 40.0 * CAP, NAVY_HEX)
	var cw: int = chip.get_width() - 8 + 80
	_blend(img, _nine("rule_chip_calm", cw, 96), Vector2i(540 - cw / 2, p + 384))
	_put_label(img, "No rules", 40.0 * CAP, NAVY_HEX, Vector2(540, p + 384 + 44))
	_put_label(img, "Merge up to a Turtle before the drops run out.", 40.0 * CAP, NAVY_HEX, Vector2(540, p + 544))
	var caps: Array[String] = ["Clear", "No power-ups", "Calm water"]
	var glyphs: Array[String] = ["", "star_glyph_no_powerups", "star_glyph_calm"]
	for i: int in range(3):
		var c: Vector2 = Vector2(540 + (i - 1) * 128, p + 608 + 48)
		_blend_center(img, _images["star_socket"], c, 96, 96)
		if glyphs[i] != "":
			_blend_center(img, _images[glyphs[i]], Vector2(c.x + 28, c.y + 28), 40, 40)
		_put_label(img, caps[i], 30.0 * CAP, NAVY_HEX, Vector2(c.x, p + 608 + 96 + 8 + 16))
	_primary(img, p + 792, _images["icon_play"], "Start", 220)
	_secondary(img, p + 1028, null, "Back")
	_log("info mock level start card: p %d, Start at %d, Back at %d" % [p, p + 792, p + 1028])
	return img


# --------------------------------------------------------------------------------------------- review 2: parts

func _parts_sheet() -> void:
	var cols: int = 6
	var cell: Vector2i = Vector2i(330, 300)
	var rows: int = ceili(ASSETS.size() / float(cols))
	var sheet: Image = _gradient_bg(cols * cell.x, rows * cell.y, SHEET_BG_TOP, SHEET_BG_BOTTOM)
	for i: int in range(ASSETS.size()):
		var id: String = ASSETS[i][0]
		var src: Image = _images[id]
		var ox: int = (i % cols) * cell.x
		var oy: int = (i / cols) * cell.y
		# pieces that sit on cream get a cream square behind them
		if id.begins_with("icon_") or id.begins_with("star_") or id.begins_with("badge") or id.begins_with("switch") or id.begins_with("settings") or id.begins_with("rule_") or id.begins_with("map_dot") or id == "watch_plate" or id == "watch_icon" or id == "new_best_pill":
			sheet.fill_rect(Rect2i(ox + 15, oy + 15, 300, 240), CREAM)
		var s: float = minf(290.0 / src.get_width(), 220.0 / src.get_height())
		s = minf(s, 2.0 if src.get_width() <= 60 else 1.0)
		var dw: int = maxi(roundi(src.get_width() * s), 1)
		var dh: int = maxi(roundi(src.get_height() * s), 1)
		_blend_center(sheet, src, Vector2(ox + 165, oy + 135), dw, dh)
		_put_label(sheet, "%s %dx%d" % [id, src.get_width(), src.get_height()], 18.0, WHITE_HEX, Vector2(ox + 165, oy + 275), NAVY_HEX, 3.0)
	sheet.save_png(ProjectSettings.globalize_path(REVIEW + "parts_sheet.png"))
	# the marks at display size: the modal icons on their buttons, the stars at 112 / 96 / 44 with glyphs, the HUD
	# pieces over water, the section icons, the nodes, the emblems at 120
	var small: Image = _gradient_bg(1080, 720, SHEET_BG_TOP, SHEET_BG_BOTTOM)
	small.fill_rect(Rect2i(20, 20, 1040, 150), CREAM)
	var icons: Array[String] = ["icon_restart", "icon_play", "icon_home", "icon_levels", "icon_recalibrate", "icon_events", "watch_icon", "badge_new_best"]
	for i: int in range(icons.size()):
		_blend_center(small, _images[icons[i]], Vector2(70 + i * 120, 60), 72, 72)
		_blend_center(small, _images[icons[i]], Vector2(70 + i * 120, 130), 56, 56)
	_blend_center(small, _images["star_gold"], Vector2(1000, 60), 112, 112)
	_blend_center(small, _images["star_glyph_no_powerups"], Vector2(1034, 94), 44, 44)
	_blend_center(small, _images["star_socket"], Vector2(1000, 145), 44, 44)
	_blend_center(small, _images["star_glyph_calm"], Vector2(1014, 159), 18, 18)
	# HUD pieces over the water gradient at display size
	_blend(small, _images["hud_pause"], Vector2i(24, 200))
	_blend(small, _nine("hud_pill", 270, 136), Vector2i(176, 200))
	_blend(small, _images["hud_porthole"], Vector2i(470, 190))
	_blend(small, _nine("hud_next_tag", 136, 56), Vector2i(506, 352))
	_blend_center(small, _images["tray_slot_armed"], Vector2(760, 268), 148, 148)
	_blend_center(small, _images["tray_slot"], Vector2(760, 268), 132, 132)
	_blend_center(small, _images["tray_button"], Vector2(920, 268), 132, 132)
	_blend(small, _nine("tray_badge", 60, 44), Vector2i(1000, 206))
	_blend(small, _nine("tray_badge_free", 60, 32), Vector2i(1000, 260))
	_blend(small, _nine("hud_chip", 152, 96), Vector2i(24, 360))
	_blend(small, _nine("hud_chip_amber", 200, 96), Vector2i(190, 360))
	_blend(small, _nine("hud_toast", 370, 106), Vector2i(660, 356))
	# section icons, switches, nodes, emblems
	small.fill_rect(Rect2i(20, 480, 1040, 220), CREAM)
	var sec: Array[String] = ["icon_audio", "icon_controls", "icon_privacy", "icon_developer"]
	for i: int in range(4):
		_blend_center(small, _images[sec[i]], Vector2(60 + i * 80, 520), 56, 56)
	_switch(small, 360, 480, false)
	_switch(small, 520, 480, true)
	_blend_center(small, _images["node_locked"], Vector2(740, 540), 136, 136)
	_blend_center(small, _images["node_finale_ring"], Vector2(900, 540), 176, 176)
	_blend_center(small, _images["node_open"], Vector2(900, 540), 136, 136)
	_blend_center(small, _images["node_cleared"], Vector2(1020, 540), 136, 136)
	for i: int in range(8):
		_blend_center(small, _images["tier_emblem_%d" % (i + 1)], Vector2(80 + i * 128, 640), 120, 120)
	_put_label(small, "modal icons 72 / 56, stars 112 / 44 with glyphs, HUD parts at display size over water, section icons 56, switches, nodes 136, emblems 120", 16.0, NAVY_HEX, Vector2(540, 708))
	small.save_png(ProjectSettings.globalize_path(REVIEW + "marks_sheet.png"))
	_log("ok   review: parts_sheet.png, marks_sheet.png")


# --------------------------------------------------------------------------------------------- review 3: panels

func _panel_sheet() -> void:
	var ids: Array[String] = ["new_best_pill", "watch_plate", "hud_pill", "hud_next_tag", "tray_badge", "tray_badge_free",
			"hud_chip", "hud_chip_amber", "hud_toast", "settings_section", "settings_row", "today_card", "tier_panel",
			"tier_band_light", "tier_band_dark", "lock_band", "rule_chip", "rule_chip_calm"]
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
				20.0, WHITE_HEX, Vector2(20, y + 18), NAVY_HEX, 3.0, "left")
		y += 44
		for wd: int in widths:
			var cw: int = maxi(wd, int(m[0]) + int(m[2]) + 8)
			var ch: int = maxi(hh, int(m[1]) + int(m[3]) + 8)
			_blend(sheet, _nine(id, cw, ch), Vector2i(20, y))
			y += hh + 16
	sheet.save_png(ProjectSettings.globalize_path(REVIEW + "panels_stretch_sheet.png"))
	_log("ok   review: panels_stretch_sheet.png")
