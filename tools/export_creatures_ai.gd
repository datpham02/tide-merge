extends SceneTree
## AI creature export (SOU-246, SOU-258). Turns the Board-approved AI sources into the layers the game draws, for
## all 11 creatures: Classic from `art_src/creatures_ai/<id>.webp` (1024 x 1024) and each creature set from its own
## source `art_src/skins_ai/<set>/<id>.webp` (1254 x 1254; README there). Since SOU-258 a set is its own drawing
## (material, pattern and hue differ on purpose), not a recolour of Classic, and it has its own eye layers.
## Artwork production script: deterministic (no random numbers, no network, no clock in the output). It reads only
## the sources, `art_src/creatures_ai/eyes.json`, `art_src/skins_ai/eyes.json`, today's layers in
## `assets/creatures/`, the pool art of `assets/pool_bg/`, the Home and Phase 2 UI art of `assets/ui/art/` and
## `data/balance.json`; it writes only into `assets/skins/cs_*/` and REVIEW_DIR (`art_src/review/SOU-258/` until
## SOU-270; since then `art_src/review/SKIN-BRIGHT/sheets/`, so a re-export leaves older evidence as it was).
## **No Classic file is ever written** (SOU-258): Classic is rebuilt in memory, compared with the committed files,
## and the git blob id of every file of `assets/creatures/` is checked to be the same after the run as before it.
##
## Run from the repository root (a test can drive it too: `run()` returns the exit code):
##   godot --headless --audio-driver Dummy --path . --script res://tools/export_creatures_ai.gd
## Exit code 1 when any check fails or a file cannot be read or written (everything is still written first).
##
## Per creature id (Classic: in memory only, as SOU-246 wrote it; each set: written to assets/skins/<set>/ with the
## same steps on its own source and its own ellipses of art_src/skins_ai/eyes.json):
##   assets/creatures/<id>_base.png         the creature, alpha < 0.06 cleared, centred on the alpha bounding box
##                                          and scaled (Lanczos, premultiplied) so the farthest opaque pixel lands at
##                                          r 186 of the pivot (256, 256); each eye ellipse of eyes.json, grown by
##                                          2 output px, is filled with the skin around it (round 2: a plane fit of
##                                          the body gradient through ring samples just outside the ellipse, with
##                                          cheeks, near-white, navy, dark and transparent pixels and outliers left
##                                          out, plus the ring's residual fading inward), so the eye layers sit on
##                                          top; the opaque interior is snapped to alpha 255 after the resize.
##                                          Round 3: the cheeks keep their source shape: the visible cheek pixels
##                                          are kept, and the part the eye hid is painted back in the cheek's own
##                                          colour, so the blush stays round during the blink (checked per cheek)
##   assets/creatures/<id>_eyes_open.png    the source pixels inside the eye ellipses (1 px feather), through the
##                                          same crop and scale, alpha clamped to the base's
##   assets/creatures/<id>_eyes_closed.png  one upward arc per eye, round caps, 90 % of the eye's width, as wide as
##                                          the creature's measured outline at 512; navy #2B2D42 for Classic, the
##                                          creature's `lash` of art_src/skins_ai/eyes.json for a set (the light
##                                          #EAF6FF only where navy does not read on the body; since SOU-270 the
##                                          Neon Reef blue whale)
##   assets/skins/<set>/<id>_base.png, <id>_eyes_open.png, <id>_eyes_closed.png
##                                          the same three layers made from the set's own source
## This run also calls tools/check_skin.gd on the files (S1 to S7, S9 of the three sets).
## Review sheets in REVIEW_DIR: lineup_<set>.png, blink_<set>.png, eyefill_<set>.png, sets.png,
## pool_<variant>.png, home_<variant>.png, book_<variant>.png, aquarium_<variant>.png, preflight.txt (one line per
## check).
##
## Checks (each one line in preflight.txt): reach at most r 190 for every base; every eyes_open and eyes_closed pixel
## inside its base's alpha; the bubble layers byte-identical to main's; no alpha between 0 and 0.06 in any output;
## every id has all five Classic layers and the three layers of each set; each eye fill found enough ring samples;
## the recorded fit is the computed one; the cheeks keep the source; for a set: the lash has at least 3:1 contrast to
## the skin under it, the whole eye (its dark blob) lies inside the filled ellipse and no eye ink or highlight is left
## in the base under the closed eye; Classic: every file of assets/creatures/ has the same git blob id after the run.

const SRC_DIR: String = "res://art_src/creatures_ai/"
const EYES_PATH: String = SRC_DIR + "eyes.json"
const SKIN_SRC_DIR: String = "res://art_src/skins_ai/"
const SKIN_EYES_PATH: String = SKIN_SRC_DIR + "eyes.json"
const OUT_DIR: String = "res://assets/creatures/"
const SKIN_DIR: String = "res://assets/skins/"
const REVIEW_DIR: String = "res://art_src/review/SKIN-BRIGHT/sheets/"
const CLASSIC: String = "classic"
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
const LAYERS: Array[String] = ["base", "eyes_open", "eyes_closed"]
const SOURCE_SIZE: int = 1024
## The set sources (art_src/skins_ai/README.md) are larger than Classic's; the fit scales both to the same canvas.
const SET_SOURCE_SIZE: int = 1254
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
const RING_OFFSETS_PX: Array[float] = [2.0, 4.0, 6.0, 8.0]
const RING_SAMPLES: int = 72
const RING_MIN_SAMPLES: int = 12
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
## 8-bit alpha at or above this after the fit's resize is the opaque interior (the resize leaves it at 254).
const ALPHA_SOLID: int = 248
## Outline ink (shared with tools/check_skin.gd S3): within INK_NAVY_DE (CIE76) of #2B2D42, or as dark as it and
## nearly neutral (L* at most INK_L_MAX, chroma at most INK_CHROMA_MAX). The AI sources draw their outline in a
## navy darker than #2B2D42 (about dE 15 from it), so dE alone does not find it.
const INK_NAVY_DE: float = 10.0
const INK_L_MAX: float = 22.0
const INK_CHROMA_MAX: float = 25.0
## Body weight (dominant_body_colour, and tools/check_skin.gd's recolour of a non-AI set): 0 on outline ink, a soft
## step on value (not the dark shading next to the outline) and 0 on white (low saturation and high value:
## highlights, bellies, the clownfish band), times 1 inside no cheek ellipse (grown by CHEEK_GROW_PX, 2 px soft edge).
const BODY_VALUE_LO: float = 0.28
const BODY_VALUE_HI: float = 0.42
const BODY_SAT_LO: float = 0.08
const BODY_SAT_HI: float = 0.18
const WHITE_VALUE_LO: float = 0.80
const WHITE_VALUE_HI: float = 0.92
const CHEEK_GROW_PX: float = 2.0
## The creature's body colour (the declared base of tools/check_skin.gd): the peak hue bin (count-weighted) of the
## opaque full-weight body pixels at least this bright, then the median hue, saturation and value in that band.
const HUE_BINS: int = 36
const DOMINANT_VALUE_MIN: float = 0.40
## SOU-258, the set eyes. The closed lash has at least LASH_CONTRAST_MIN (WCAG) to the skin under it (the eye fill's
## colour at the eye centre). The whole eye lies inside its filled ellipse: the eye is the dark connected blob (HSV
## value under EYE_BLOB_DARK) from the darkest pixel inside the ellipse, bounded by the ellipse grown EYE_BLOB_BOUND
## times (so it never runs into the outline), and every blob pixel must lie inside the ellipse grown by
## EYE_GROW_PX. Under the closed eye no eye ink (value under EYE_LEFT_DARK) or eye highlight (saturation under
## EYE_LEFT_WHITE_SAT, value over EYE_LEFT_WHITE_VALUE) may be left in the base, inside the grown ellipse plus
## EYE_LEFT_BAND_PX (0: the filled area itself; outside it the base is the source art around the eye, such as the
## Candy crab's glossy orb, and the blob check already holds the eye's rim inside).
const LASH_CONTRAST_MIN: float = 3.0
const EYE_BLOB_DARK: float = 0.22
const EYE_BLOB_BOUND: float = 1.6
const EYE_LEFT_DARK: float = 0.12
const EYE_LEFT_WHITE_SAT: float = 0.10
const EYE_LEFT_WHITE_VALUE: float = 0.95
const EYE_LEFT_BAND_PX: float = 0.0
## Eye fill (round 2): ring samples skip cheeks grown by this many output px (their blush runs past the ellipse),
## near-white pixels (saturation under RING_WHITE_SAT and value over RING_WHITE_VALUE), and anything darker than
## RING_DARK_VALUE (navy rim, shading); outliers are dropped against a plane fit (residual over RING_OUTLIER x the
## median, at least RING_OUTLIER_MIN) in RING_FIT_ROUNDS rounds; the ring's residual fades inward over
## RESIDUAL_FADE_PX output px.
const RING_CHEEK_GROW_PX: float = 6.0
const RING_WHITE_SAT: float = 0.16
const RING_WHITE_VALUE: float = 0.82
const RING_DARK_VALUE: float = 0.45
const RING_OUTLIER: float = 2.5
const RING_OUTLIER_MIN: float = 0.03
const RING_FIT_ROUNDS: int = 3
const RESIDUAL_FADE_PX: float = 2.5
const RING_OFFSETS_WIDE_PX: Array[float] = [2.0, 4.0, 6.0, 8.0, 10.0, 12.0]
## Round 3 cheeks: between the eye and its grown fill edge, source pixels inside a cheek ellipse grown by this many
## output px (its blush) are kept, fading out (over CHEEK_KEEP_DARK_SOFT of value) where the source is the dark eye
## rim; the cheek check compares the base with the fitted source beyond CHEEK_CHECK_BAND_PX of the eye ellipse
## (the resize's kernel reaches that far into the fill) and allows CHEEK_CHECK_DE (CIE76) per pixel.
const CHEEK_KEEP_GROW_PX: float = 4.0
const CHEEK_KEEP_DARK_SOFT: float = 0.15
const CHEEK_CHECK_BAND_PX: float = 4.0
const CHEEK_CHECK_DE: float = 2.0
## Where the eye hid part of a cheek, the cheek ellipse is painted back in its own colour (median of at least this
## many visible cheek pixels); the check then wants that part within CHEEK_PAINT_DE of the colour.
const CHEEK_MIN_SAMPLES: int = 20
const CHEEK_PAINT_DE: float = 8.0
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
## variant ("classic" or a set id) -> id -> {"base", "eyes_open", "eyes_closed": Image (512); "fit": Dictionary;
## "eyes": Array of canvas ellipses; "cheeks": Array of canvas ellipses; "outline": float}
var _art: Dictionary = {}
## id -> radius in pool units
var _radius: Dictionary = {}
var _cache: Dictionary = {}
var _eyes_data: Dictionary = {}
var _skin_eyes: Dictionary = {}


func _initialize() -> void:
	quit(run())


## The whole export; returns the exit code (0 when every check passed and every file was written).
func run() -> int:
	_lines.append("SOU-258 / SOU-270 export_creatures_ai preflight (sources art_src/creatures_ai and art_src/skins_ai, outputs assets/skins; Classic in memory only)")
	_lines.append("")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(REVIEW_DIR))
	_eyes_data = _json(EYES_PATH)
	_skin_eyes = _json(SKIN_EYES_PATH)
	_read_balance()
	var classic_before: Dictionary = classic_blobs()
	for variant: String in _variants():
		_art[variant] = {}
		for sp: String in SPECIES:
			_lines.append("== %s %s" % [variant, sp])
			_export_creature(variant, sp)
			_lines.append("")
	_lines.append("== skin validator (tools/check_skin.gd S1 to S7 and S9 on the files just written)")
	_run_skin_checks()
	_lines.append("")
	_lines.append("== files")
	_check_files()
	_lines.append("")
	_lines.append("== review sheets")
	_write_review()
	_lines.append("")
	_lines.append("== Classic unchanged")
	var classic_after: Dictionary = classic_blobs()
	var changed: PackedStringArray = []
	for path: String in classic_before:
		if classic_after.get(path, "") != classic_before[path]:
			changed.append(path)
	for path: String in classic_after:
		if not classic_before.has(path):
			changed.append(path)
	_check("every file of %s has the same git blob id after the run (%d files; changed or new: %s)" % [
		OUT_DIR.trim_prefix("res://"), classic_before.size(), ", ".join(changed) if not changed.is_empty() else "none"],
		changed.is_empty() and not classic_before.is_empty())
	_lines.append("")
	_lines.append("RESULT: %d failed check(s), %d error(s), %d PNG written" % [_fails, _errors, _written.size()])
	_write_report()
	for line: String in _lines:
		print(line)
	return 1 if _errors > 0 or _fails > 0 else 0


## path -> git blob id of every file in assets/creatures/ (the Classic layers and their import sidecars).
static func classic_blobs() -> Dictionary:
	var result: Dictionary = {}
	for name: String in DirAccess.get_files_at(OUT_DIR):
		result[OUT_DIR + name] = git_blob_sha1(FileAccess.get_file_as_bytes(OUT_DIR + name))
	return result


# ------------------------------------------------------------------------------------------- one creature

## The source description of one creature of a variant: {path, size, spec (eyes, cheeks, fit, lash), ring_dark}.
func _source_of(variant: String, sp: String) -> Dictionary:
	if variant == CLASSIC:
		return {
			"path": SRC_DIR + sp + ".webp", "size": SOURCE_SIZE, "ring_dark": RING_DARK_VALUE, "lash": NAVY,
			"white_sat": -1.0,
			"spec": (_eyes_data.get("creatures", {}) as Dictionary).get(sp, {}),
		}
	var set_row: Dictionary = (_skin_eyes.get("sets", {}) as Dictionary).get(variant, {})
	var spec: Dictionary = (set_row.get("creatures", {}) as Dictionary).get(sp, {})
	return {
		"path": "%s%s/%s.webp" % [SKIN_SRC_DIR, variant, sp], "size": SET_SOURCE_SIZE,
		"ring_dark": float(set_row.get("ring_dark_value", RING_DARK_VALUE)), "lash": Color(str(spec.get("lash", NAVY_HEX))),
		"white_sat": float(spec.get("white_sat", -1.0)), "spec": spec,
	}


func _export_creature(variant: String, sp: String) -> void:
	var source: Dictionary = _source_of(variant, sp)
	var src: Image = _load_source(str(source["path"]), int(source["size"]))
	if src == null:
		return
	var label: String = sp if variant == CLASSIC else variant + "/" + sp
	var ring_dark: float = source["ring_dark"]
	var white_sat: float = source["white_sat"]
	if white_sat >= 0.0:
		_info("%s: near-white means saturation under %.2f (eyes.json white_sat; shared %.2f in the ring, %.2f under the closed eye)" % [
			label, white_sat, RING_WHITE_SAT, EYE_LEFT_WHITE_SAT])
	var lash_colour: Color = source["lash"]
	var spec: Dictionary = source["spec"]
	var eyes: Array = spec.get("eyes", [])
	var cheeks: Array = spec.get("cheeks", [])
	_check("%s: eyes.json lists at least one eye (%d)" % [label, eyes.size()], eyes.size() >= 1)
	_clear_faint(src)
	var size: int = src.get_width()
	var fit: Dictionary = _fit(src)
	_info("%s: alpha bbox x %d..%d y %d..%d, centre (%.1f, %.1f), farthest opaque pixel %.1f src px, scale %.4f, crop origin (%d, %d) side %d" % [
		label, (fit["bbox"] as Rect2i).position.x, (fit["bbox"] as Rect2i).end.x - 1, (fit["bbox"] as Rect2i).position.y,
		(fit["bbox"] as Rect2i).end.y - 1, (fit["centre"] as Vector2).x, (fit["centre"] as Vector2).y, fit["max_dist"],
		fit["scale"], (fit["origin"] as Vector2i).x, (fit["origin"] as Vector2i).y, fit["side"]])
	var recorded: Dictionary = spec.get("fit", {})
	var rec_origin: Array = recorded.get("origin", [])
	_check("%s: eyes.json fit (origin %s, side %s) is the computed fit (origin (%d, %d), side %d)" % [
		label, rec_origin, recorded.get("side", "-"), (fit["origin"] as Vector2i).x, (fit["origin"] as Vector2i).y, fit["side"]],
		rec_origin.size() == 2 and int(rec_origin[0]) == (fit["origin"] as Vector2i).x
		and int(rec_origin[1]) == (fit["origin"] as Vector2i).y and int(recorded.get("side", -1)) == int(fit["side"]))
	var original: Image = src.duplicate() as Image
	var src_cheeks: Array = []
	for c: Dictionary in cheeks:
		src_cheeks.append(_ellipse(c))
	var src_eyes: Array = []
	for e: Dictionary in eyes:
		src_eyes.append(_ellipse(e))
	# Eyes-open source: the eye pixels alone, 1 px feather.
	var eyes_src: Image = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var canvas_eyes: Array = []
	var cheek_cols: Array = []
	var skin_under: Array[Color] = []
	for i: int in eyes.size():
		var ell: Dictionary = src_eyes[i]
		if variant != CLASSIC:
			var blob: Dictionary = eye_blob(original, ell)
			var grown: Dictionary = _grow(ell, EYE_GROW_PX / float(fit["scale"]))
			_check("%s: eye %d: the whole eye lies inside its filled ellipse (dark blob of %d px, %d outside it)" % [
				label, i + 1, blob["count"], blob_outside(blob, grown)], int(blob["count"]) > 0 and blob_outside(blob, grown) == 0)
		_cut_eye(original, eyes_src, ell)
		var fill: Dictionary = _fill_eye(src, original, ell, src_eyes, src_cheeks, fit, ring_dark, white_sat)
		cheek_cols = fill.get("cheek_colours", cheek_cols)
		skin_under.append(fill["centre"])
		_check("%s: eye %d fill kept %d of %d ring samples (at least %d)" % [label, i + 1, fill["kept"], fill["found"], RING_MIN_SAMPLES],
			int(fill["kept"]) >= RING_MIN_SAMPLES)
		_info("%s: eye %d fill plane: top %s, centre %s, bottom %s, ring residual median %.3f" % [label, i + 1,
			_hex(fill["top"]), _hex(fill["centre"]), _hex(fill["bottom"]), fill["residual"]])
		canvas_eyes.append(_to_canvas(ell, fit))
	var canvas_cheeks: Array = []
	for c: Dictionary in cheeks:
		canvas_cheeks.append(_to_canvas(_ellipse(c), fit))
	var base: Image = _fit_image(src, fit)
	_check_cheeks(label, base, _fit_image(original, fit), canvas_eyes, canvas_cheeks, cheek_cols)
	var eyes_open: Image = _fit_image(eyes_src, fit)
	_clamp_alpha_to(eyes_open, base)
	var outline: float = _outline_weight(base)
	var lash: float = clampf(outline, LASH_WIDTH_MIN, LASH_WIDTH_MAX)
	_info("%s: outline weight at 512 about %.1f px, lash stroke %.1f px, lash colour %s" % [label, outline, lash, _hex(lash_colour)])
	var eyes_closed: Image = _draw_lashes(canvas_eyes, lash, lash_colour)
	_clamp_alpha_to(eyes_closed, base)
	for i: int in canvas_eyes.size():
		var ce: Dictionary = canvas_eyes[i]
		_info("%s: eye %d on the canvas: centre (%.1f, %.1f), radii (%.1f, %.1f), rotation %.1f" % [
			label, i + 1, (ce["centre"] as Vector2).x, (ce["centre"] as Vector2).y, (ce["radii"] as Vector2).x,
			(ce["radii"] as Vector2).y, ce["rotation"]])
		var c_lash: float = contrast(lash_colour, skin_under[i])
		var c_navy: float = contrast(NAVY, skin_under[i])
		var lash_line: String = "%s: eye %d: the lash %s has contrast %.2f:1 to the skin under it %s (navy %.2f:1; at least %.1f)" % [
			label, i + 1, _hex(lash_colour), c_lash, _hex(skin_under[i]), c_navy, LASH_CONTRAST_MIN]
		if variant == CLASSIC:
			_info(lash_line)
		else:
			_check(lash_line, c_lash >= LASH_CONTRAST_MIN)
			var left: Vector2i = eye_left_in_base(base, ce, white_sat)
			_check("%s: eye %d: nothing of the open eye is left under the closed eye (%d eye-ink px, %d highlight px in the filled ellipse)" % [
				label, i + 1, left.x, left.y], left == Vector2i.ZERO)
	_art[variant][sp] = {
		"base": base, "eyes_open": eyes_open, "eyes_closed": eyes_closed, "fit": fit, "eyes": canvas_eyes,
		"cheeks": canvas_cheeks, "outline": outline,
	}
	# Checks on the three layers.
	var reach: Dictionary = _reach(base)
	_check("%s: base reach: %d px beyond r %d (farthest %.1f, target %.0f)" % [label, reach["beyond"], int(REACH_MAX), reach["farthest"], FIT_RADIUS],
		int(reach["beyond"]) == 0)
	_check("%s: base farthest pixel within 1.5 px of r %.0f (%.1f)" % [label, FIT_RADIUS, reach["farthest"]],
		absf(float(reach["farthest"]) - FIT_RADIUS) <= 1.5)
	for layer: String in EYE_LAYERS:
		var img: Image = _art[variant][sp][layer]
		var outside: int = _outside_alpha(img, base)
		_check("%s: every %s pixel lies inside the base's alpha (%d outside)" % [label, layer, outside], outside == 0)
		_check("%s: %s is not empty" % [label, layer], not img.is_invisible())
	for layer: String in LAYERS:
		var img: Image = _art[variant][sp][layer]
		var faint: int = _faint_count(img)
		_check("%s: %s has no alpha between 0 and 0.06 (%d px)" % [label, layer, faint], faint == 0)
		if variant == CLASSIC:
			# SOU-258: Classic is never written. The rebuild is reported against the committed file.
			var committed: Image = _png("%s%s_%s.png" % [OUT_DIR, sp, layer])
			_info("%s: %s rebuilt in memory %s the committed file (not written)" % [label, layer,
				"equals" if committed.get_data() == img.get_data() else "differs from"])
		else:
			_save_png(img, "%s%s/%s_%s.png" % [SKIN_DIR, variant, sp, layer])
	if variant == CLASSIC:
		for layer: String in BUBBLE_LAYERS:
			var path: String = "%s%s_%s.png" % [OUT_DIR, sp, layer]
			var sha: String = git_blob_sha1(FileAccess.get_file_as_bytes(path))
			_check("%s: %s is byte-identical to main's (%s)" % [label, layer, sha], sha == str(BUBBLE_BLOBS[layer]))
	_eye_diagnostics(label, base, eyes_open, canvas_eyes)


## The eye of a source: the connected pixels darker than EYE_BLOB_DARK (4-neighbour) from the darkest opaque pixel
## inside `ell` (shrunk to 0.8), never beyond `ell` grown EYE_BLOB_BOUND times. {count, pixels (PackedVector2Array of
## pixel centres)}.
static func eye_blob(img: Image, ell: Dictionary) -> Dictionary:
	var w: int = img.get_width()
	var centre: Vector2 = ell["centre"]
	var radii: Vector2 = ell["radii"]
	var bound: Dictionary = {"centre": centre, "radii": radii * EYE_BLOB_BOUND, "rotation": ell["rotation"]}
	var inner: Dictionary = {"centre": centre, "radii": radii * 0.8, "rotation": ell["rotation"]}
	var box: Rect2i = ellipse_box(bound, 2.0, w)
	var seed: Vector2i = Vector2i(-1, -1)
	var seed_v: float = 2.0
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			if ellipse_distance(inner, Vector2(x + 0.5, y + 0.5)) > 0.0:
				continue
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.9 and c.v < seed_v:
				seed_v = c.v
				seed = Vector2i(x, y)
	var pixels: PackedVector2Array = PackedVector2Array()
	if seed.x < 0 or seed_v >= EYE_BLOB_DARK:
		return {"count": 0, "pixels": pixels}
	var seen: Dictionary = {seed: true}
	var stack: Array[Vector2i] = [seed]
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		pixels.append(Vector2(p.x + 0.5, p.y + 0.5))
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = p + d
			if seen.has(q) or q.x < 0 or q.y < 0 or q.x >= w or q.y >= img.get_height():
				continue
			seen[q] = true
			if ellipse_distance(bound, Vector2(q.x + 0.5, q.y + 0.5)) > 0.0:
				continue
			var c: Color = img.get_pixel(q.x, q.y)
			if c.a > 0.5 and c.v < EYE_BLOB_DARK:
				stack.append(q)
	return {"count": pixels.size(), "pixels": pixels}


## How many pixels of an eye blob lie outside `ell`.
static func blob_outside(blob: Dictionary, ell: Dictionary) -> int:
	var n: int = 0
	for p: Vector2 in (blob["pixels"] as PackedVector2Array):
		if ellipse_distance(ell, p) > 0.0:
			n += 1
	return n


## What of the open eye is left in a 512 base inside the canvas eye `ce` grown by EYE_GROW_PX + EYE_LEFT_BAND_PX:
## Vector2i(eye-ink px, highlight px) among the opaque pixels. `white_sat` (>= 0, a creature's eyes.json `white_sat`)
## replaces EYE_LEFT_WHITE_SAT for a body whose own skin is near-white (SOU-270: the Neon Reef dolphin).
static func eye_left_in_base(base: Image, ce: Dictionary, white_sat: float = -1.0) -> Vector2i:
	var sat_max: float = white_sat if white_sat >= 0.0 else EYE_LEFT_WHITE_SAT
	var grown: Dictionary = _grow(ce, EYE_GROW_PX + EYE_LEFT_BAND_PX)
	var box: Rect2i = ellipse_box(grown, 1.0, CANVAS)
	var ink: int = 0
	var white: int = 0
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			if ellipse_distance(grown, Vector2(x + 0.5, y + 0.5)) > 0.0:
				continue
			var c: Color = base.get_pixel(x, y)
			if c.a < 0.9:
				continue
			if c.v < EYE_LEFT_DARK:
				ink += 1
			elif c.s < sat_max and c.v > EYE_LEFT_WHITE_VALUE:
				white += 1
	return Vector2i(ink, white)


## WCAG contrast between two colours.
static func contrast(a: Color, b: Color) -> float:
	var la: float = lum(a) + 0.05
	var lb: float = lum(b) + 0.05
	return maxf(la, lb) / minf(la, lb)


## Round 3 (Board, run 2): each cheek keeps the source's shape. Inside each cheek ellipse on the canvas, every
## pixel farther than CHEEK_CHECK_BAND_PX from every eye ellipse equals the fitted source (dE at most
## CHEEK_CHECK_DE); every pixel the eye hid (1.5 px inside both the eye and the cheek) is the cheek's colour
## (dE at most CHEEK_PAINT_DE), so the blush is round during the blink.
func _check_cheeks(sp: String, base: Image, fitted_src: Image, canvas_eyes: Array, canvas_cheeks: Array,
		cheek_cols: Array) -> void:
	for k: int in canvas_cheeks.size():
		var ch: Dictionary = canvas_cheeks[k]
		var col: Color = cheek_cols[k] if k < cheek_cols.size() else Color(0, 0, 0, 0)
		var box: Rect2i = ellipse_box(ch, 1.0, CANVAS)
		var compared: int = 0
		var changed: int = 0
		var worst: float = 0.0
		var hidden: int = 0
		var unpainted: int = 0
		for y: int in range(box.position.y, box.end.y):
			for x: int in range(box.position.x, box.end.x):
				var p: Vector2 = Vector2(x + 0.5, y + 0.5)
				var dc: float = ellipse_distance(ch, p)
				if dc > 0.0:
					continue
				var b: Color = base.get_pixel(x, y)
				if b.a < 0.9:
					continue
				var de: float = INF
				for e: Dictionary in canvas_eyes:
					de = minf(de, ellipse_distance(e, p))
				if de > CHEEK_CHECK_BAND_PX:
					compared += 1
					var d: float = lab(b).distance_to(lab(fitted_src.get_pixel(x, y)))
					worst = maxf(worst, d)
					if d > CHEEK_CHECK_DE:
						changed += 1
				elif de < -1.5 and dc < -1.5 and col.a > 0.0:
					hidden += 1
					if lab(b).distance_to(lab(col)) > CHEEK_PAINT_DE:
						unpainted += 1
		_check("%s: cheek %d keeps the source: %d of %d px beyond %.0f px of the eyes differ (worst dE %.1f, at most %.0f)" % [
			sp, k + 1, changed, compared, CHEEK_CHECK_BAND_PX, worst, CHEEK_CHECK_DE], changed == 0)
		_check("%s: cheek %d is round under the eye: %d of %d hidden px not the cheek colour %s (dE at most %.0f)" % [
			sp, k + 1, unpainted, hidden, _hex(col) if col.a > 0.0 else "-", CHEEK_PAINT_DE], unpainted == 0)


## The source as RGBA8, or null (an error is recorded).
func _load_source(path: String, size: int) -> Image:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var img: Image = Image.new()
	if bytes.is_empty() or img.load_webp_from_buffer(bytes) != OK:
		_error("cannot read %s" % path)
		return null
	img.convert(Image.FORMAT_RGBA8)
	if img.get_width() != size or img.get_height() != size:
		_error("%s is %d x %d, expected %d" % [path, img.get_width(), img.get_height(), size])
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
			# Round 2: the resize leaves the opaque interior at 254; snap it back to fully opaque (the checks and
			# the skin validator count a body pixel as alpha 255).
			if a >= ALPHA_SOLID:
				data[i] = 255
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
	var box: Rect2i = ellipse_box(ell, 2.0, src.get_width())
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			var cov: float = clampf(0.5 - ellipse_distance(ell, Vector2(x + 0.5, y + 0.5)), 0.0, 1.0)
			if cov <= 0.0:
				continue
			var c: Color = src.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			dst.set_pixel(x, y, Color(c.r, c.g, c.b, c.a * cov))


## Fills the eye ellipse (grown by EYE_GROW_PX output px) in `img` with the skin around it (round 2, the Board's
## run-1 finding "a soft light blob with a pink haze"): skin samples on rings just outside the grown ellipse
## (cheeks, near-white highlights, navy and dark shading left out; see _ring_samples), a least-squares plane per
## channel through them (the body's light-to-dark gradient across the eye, top to bottom and side to side) with
## outliers dropped, plus the ring's own residual near the edge, fading inward so the edge meets its surroundings.
## Alpha is unchanged. Returns {found, kept, residual (median, kept), top, centre, bottom (the plane's colours)}.
## `ring_dark`: skin darker than this HSV value is not sampled (RING_DARK_VALUE for Classic; a set's own
## `ring_dark_value` of art_src/skins_ai/eyes.json, 0.45 for every set since the brighter Neon Reef of SOU-270).
## `white_sat` (>= 0): the creature's own near-white saturation for the ring samples (see _ring_samples).
func _fill_eye(img: Image, original: Image, ell: Dictionary, all_eyes: Array, cheeks: Array, fit: Dictionary,
		ring_dark: float = RING_DARK_VALUE, white_sat: float = -1.0) -> Dictionary:
	var s: float = fit["scale"]
	var grown: Dictionary = _grow(ell, EYE_GROW_PX / s)
	var avoid: Array = []
	for other: Dictionary in all_eyes:
		if other != ell:
			avoid.append(_grow(other, EYE_GROW_PX / s))
	for ch: Dictionary in cheeks:
		avoid.append(_grow(ch, RING_CHEEK_GROW_PX / s))
	var samples: Array[Vector2] = []
	var colours: Array[Color] = []
	var offsets: Array[float] = []
	for o: float in RING_OFFSETS_PX:
		offsets.append(o / s)
	_ring_samples(original, grown, offsets, avoid, samples, colours, ring_dark, white_sat)
	if samples.size() < 2 * RING_MIN_SAMPLES:
		samples.clear()
		colours.clear()
		offsets.clear()
		for o: float in RING_OFFSETS_WIDE_PX:
			offsets.append(o / s)
		_ring_samples(original, grown, offsets, avoid, samples, colours, ring_dark, white_sat)
	var found: int = samples.size()
	var centre: Vector2 = ell["centre"]
	var unit: float = maxf((grown["radii"] as Vector2).x, (grown["radii"] as Vector2).y)
	var keep: Array[bool] = []
	keep.resize(found)
	keep.fill(true)
	var plane: Array = plane_fit(samples, colours, keep, centre, unit)
	var median: float = 0.0
	for _round: int in RING_FIT_ROUNDS:
		var res: Array[float] = []
		for i: int in found:
			res.append(_colour_distance(colours[i], plane_at(plane, samples[i], centre, unit)))
		var kept_res: Array[float] = []
		for i: int in found:
			if keep[i]:
				kept_res.append(res[i])
		kept_res.sort()
		median = kept_res[kept_res.size() / 2] if not kept_res.is_empty() else 0.0
		var limit: float = maxf(RING_OUTLIER * median, RING_OUTLIER_MIN)
		var changed: bool = false
		for i: int in found:
			var k: bool = res[i] <= limit
			if k != keep[i]:
				changed = true
			keep[i] = k
		plane = plane_fit(samples, colours, keep, centre, unit)
		if not changed:
			break
	var kept_pts: Array[Vector2] = []
	var kept_res_col: Array[Color] = []
	for i: int in found:
		if keep[i]:
			kept_pts.append(samples[i])
			var p0: Color = plane_at(plane, samples[i], centre, unit)
			kept_res_col.append(Color(colours[i].r - p0.r, colours[i].g - p0.g, colours[i].b - p0.b, 0.0))
	var r_y: float = (grown["radii"] as Vector2).y
	var result: Dictionary = {
		"found": found, "kept": kept_pts.size(), "residual": median,
		"top": plane_at(plane, centre + Vector2(0, -r_y), centre, unit), "centre": plane_at(plane, centre, centre, unit),
		"bottom": plane_at(plane, centre + Vector2(0, r_y), centre, unit),
	}
	if kept_pts.is_empty():
		return result
	var fade: float = RESIDUAL_FADE_PX / s
	# Round 3: the colour of each cheek, measured on its visible pixels, so the part the eye hid is painted back
	# as the round blush when the eye is gone (the blink shows the base).
	var cheek_cols: Array[Color] = []
	for ch: Dictionary in cheeks:
		cheek_cols.append(cheek_colour(original, ch, all_eyes, s, ring_dark))
	result["cheek_colours"] = cheek_cols
	var box: Rect2i = ellipse_box(grown, 2.0, img.get_width())
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			var p: Vector2 = Vector2(x + 0.5, y + 0.5)
			var d: float = ellipse_distance(grown, p)
			var cov: float = clampf(0.5 - d, 0.0, 1.0)
			if cov <= 0.0:
				continue
			var c: Color = img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			# Round 3 (Board, run 2: "the cheeks are cut"): outside the eye itself, the source's cheek and its blush
			# are kept; only the dark eye rim there is filled.
			if ellipse_distance(ell, p) > 0.0:
				var keep_cheek: float = 0.0
				for ch: Dictionary in cheeks:
					var cd: float = ellipse_distance(_grow(ch, CHEEK_KEEP_GROW_PX / s), p) * s
					keep_cheek = maxf(keep_cheek, clampf(0.5 - cd, 0.0, 1.0))
				if keep_cheek > 0.0:
					var o: Color = original.get_pixel(x, y)
					keep_cheek *= smoothstep(ring_dark, ring_dark + CHEEK_KEEP_DARK_SOFT, o.v)
					cov *= 1.0 - keep_cheek
					if cov <= 0.0:
						continue
			var fill: Color = plane_at(plane, p, centre, unit)
			var near: float = exp(-maxf(-d, 0.0) / fade)
			if near > 0.01:
				var sum: Color = Color(0, 0, 0, 0)
				var wsum: float = 0.0
				for i: int in kept_pts.size():
					var w: float = 1.0 / (p.distance_squared_to(kept_pts[i]) + 1.0)
					sum += kept_res_col[i] * w
					wsum += w
				fill = Color(fill.r + near * sum.r / wsum, fill.g + near * sum.g / wsum, fill.b + near * sum.b / wsum, 1.0)
			fill = Color(clampf(fill.r, 0.0, 1.0), clampf(fill.g, 0.0, 1.0), clampf(fill.b, 0.0, 1.0), 1.0)
			for k: int in cheeks.size():
				if (cheek_cols[k] as Color).a <= 0.0:
					continue
				var cc: float = clampf(0.5 - ellipse_distance(cheeks[k], p) * s, 0.0, 1.0)
				if cc > 0.0:
					fill = fill.lerp(Color((cheek_cols[k] as Color).r, (cheek_cols[k] as Color).g,
						(cheek_cols[k] as Color).b, 1.0), cc)
			img.set_pixel(x, y, Color(lerpf(c.r, fill.r, cov), lerpf(c.g, fill.g, cov), lerpf(c.b, fill.b, cov), c.a))
	return result


## The blush colour of one cheek (source ellipse `ch`): the per-channel median of the source pixels at least
## 1.5 output px inside it, not under an eye (grown by EYE_GROW_PX), opaque, not dark, not ink and not near-white.
## Transparent when fewer than CHEEK_MIN_SAMPLES are found (the cheek is then not painted back).
func cheek_colour(original: Image, ch: Dictionary, all_eyes: Array, s: float, ring_dark: float = RING_DARK_VALUE) -> Color:
	var rs: Array[float] = []
	var gs: Array[float] = []
	var bs: Array[float] = []
	var box: Rect2i = ellipse_box(ch, 1.0, original.get_width())
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			var p: Vector2 = Vector2(x + 0.5, y + 0.5)
			if ellipse_distance(ch, p) * s > -1.5:
				continue
			var under_eye: bool = false
			for e: Dictionary in all_eyes:
				if ellipse_distance(_grow(e, EYE_GROW_PX / s), p) <= 0.0:
					under_eye = true
					break
			if under_eye:
				continue
			var c: Color = original.get_pixel(x, y)
			if c.a < 0.9 or c.v < ring_dark or is_ink(c) or (c.s < RING_WHITE_SAT and c.v > RING_WHITE_VALUE):
				continue
			rs.append(c.r)
			gs.append(c.g)
			bs.append(c.b)
	if rs.size() < CHEEK_MIN_SAMPLES:
		return Color(0, 0, 0, 0)
	rs.sort()
	gs.sort()
	bs.sort()
	var m: int = rs.size() / 2
	return Color(rs[m], gs[m], bs[m], 1.0)


## `ell` grown by `margin` px on both radii.
static func _grow(ell: Dictionary, margin: float) -> Dictionary:
	return {"centre": ell["centre"], "radii": (ell["radii"] as Vector2) + Vector2.ONE * margin, "rotation": ell["rotation"]}


static func _colour_distance(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


## Least-squares plane per channel through the kept samples: colour = k0 + k1 u + k2 v, with (u, v) the offset from
## `centre` in units of `unit` px. Returns [Vector3 for r, g, b]; a flat mean where the system is singular.
static func plane_fit(points: Array[Vector2], colours: Array[Color], keep: Array[bool], centre: Vector2, unit: float) -> Array:
	var n: float = 0.0
	var su: float = 0.0
	var sv: float = 0.0
	var suu: float = 0.0
	var svv: float = 0.0
	var suv: float = 0.0
	var sc: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	for i: int in points.size():
		if not keep[i]:
			continue
		var u: float = (points[i].x - centre.x) / unit
		var v: float = (points[i].y - centre.y) / unit
		n += 1.0
		su += u
		sv += v
		suu += u * u
		svv += v * v
		suv += u * v
		var ch: Array[float] = [colours[i].r, colours[i].g, colours[i].b]
		for k: int in 3:
			sc[k] += Vector3(ch[k], ch[k] * u, ch[k] * v)
	var out: Array = []
	if n < 1.0:
		return [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var m: Basis = Basis(Vector3(n, su, sv), Vector3(su, suu, suv), Vector3(sv, suv, svv))
	var det: float = m.determinant()
	for k: int in 3:
		if absf(det) < 1.0e-6:
			out.append(Vector3(sc[k].x / n, 0.0, 0.0))
		else:
			out.append(m.inverse() * sc[k])
	return out


static func plane_at(plane: Array, p: Vector2, centre: Vector2, unit: float) -> Color:
	var u: float = (p.x - centre.x) / unit
	var v: float = (p.y - centre.y) / unit
	var w: Vector3 = Vector3(1.0, u, v)
	return Color((plane[0] as Vector3).dot(w), (plane[1] as Vector3).dot(w), (plane[2] as Vector3).dot(w), 1.0)


## Appends the skin samples on rings `offsets` px outside `ell`: opaque; not inside an `avoid` ellipse (the other
## eye, the cheeks grown by their blush); not near-white (a highlight or the eye's white); not dark (the navy rim,
## outline ink, deep shading). Near-white is saturation under RING_WHITE_SAT, or under `white_sat` when that is
## given (>= 0): a creature whose skin is itself near-white (SOU-270, the Neon Reef dolphin: skin by the eye at
## saturation 0.043 and up, its eye highlights 0.000 to 0.004) sets it in eyes.json so its skin is sampled.
func _ring_samples(original: Image, ell: Dictionary, offsets: Array[float], avoid: Array, samples: Array[Vector2],
		colours: Array[Color], ring_dark: float = RING_DARK_VALUE, white_sat: float = -1.0) -> void:
	var sat_max: float = white_sat if white_sat >= 0.0 else RING_WHITE_SAT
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
			var at: Vector2 = Vector2(x + 0.5, y + 0.5)
			var blocked: bool = false
			for a: Dictionary in avoid:
				if ellipse_distance(a, at) <= 0.0:
					blocked = true
					break
			if blocked:
				continue
			var col: Color = original.get_pixel(x, y)
			if col.a < 0.9 or col.v < ring_dark or is_ink(col):
				continue
			if col.s < sat_max and col.v > RING_WHITE_VALUE:
				continue
			samples.append(at)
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


## The closed eyes: one upward arc per canvas ellipse in `colour`, rendered from SVG at 512.
func _draw_lashes(canvas_eyes: Array, width: float, colour: Color = NAVY) -> Image:
	var svg: String = '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">' % [CANVAS, CANVAS, CANVAS, CANVAS]
	for e: Dictionary in canvas_eyes:
		svg += lash_path(e, width, "#" + colour.to_html(false).to_upper())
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
## centre, control LASH_CONTROL_RISE above it, rotated with the eye; stroked in `stroke` (navy by default).
static func lash_path(e: Dictionary, width: float, stroke: String = NAVY_HEX) -> String:
	var c: Vector2 = e["centre"]
	var w: float = 2.0 * (e["radii"] as Vector2).x
	var half: float = 0.5 * LASH_SPAN * w
	return '<path d="M %.2f %.2f Q %.2f %.2f %.2f %.2f" fill="none" stroke="%s" stroke-width="%.2f" stroke-linecap="round" transform="rotate(%.2f %.2f %.2f)"/>' % [
		c.x - half, c.y + LASH_END_DROP * w, c.x, c.y - LASH_CONTROL_RISE * w, c.x + half, c.y + LASH_END_DROP * w,
		stroke, width, float(e["rotation"]), c.x, c.y]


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

## The skin validator's creature-set checks on what this run wrote, so one run shows the numbers the suite holds
## (test_check_skin.gd test_shipped_skins_pass). The water and effect checks are the suite's.
func _run_skin_checks() -> void:
	var script: Variant = load("res://tools/check_skin.gd")
	if script == null:
		_error("cannot load tools/check_skin.gd")
		return
	var checker: Variant = script.Checker.new()
	checker.calibrate()
	for line: String in checker.calibration_lines():
		_info("check_skin: " + line.strip_edges())
	var ids: Array[String] = ["cs_classic"]
	ids.append_array(SETS)
	for set_id: String in ids:
		var bases: Dictionary = checker.classic["bases"] if set_id == "cs_classic" else checker.load_set(SKIN_DIR + set_id + "/")
		var declared: Dictionary = checker.declared_bases(set_id)
		var cols: PackedStringArray = []
		for sp: String in SPECIES:
			cols.append("%s %s" % [sp, _hex(declared[sp]) if declared.has(sp) else "-"])
		_info("check_skin %s base colours: %s" % [set_id, ", ".join(cols)])
		# A SKIP (S4 and S6 are not applied to an AI set, SOU-258) is not a failure.
		for r: Dictionary in checker.check_creature_set(set_id, bases, declared):
			_check("check_skin %s %s %s: %s" % [r["subject"], r["check"], r["status"], r["detail"]], str(r["status"]) != "FAIL")



## ----------------------------------------------------------------------- shared with tools/check_skin.gd
## (static, so the validator rebuilds exactly what this tool ships: check_skin preloads this script)

## CIE L*a*b* (D65), as tools/check_skin.gd.
static func lab(c: Color) -> Vector3:
	var l: Color = c.srgb_to_linear()
	var x: float = (0.4124 * l.r + 0.3576 * l.g + 0.1805 * l.b) / 0.95047
	var y: float = 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
	var z: float = (0.0193 * l.r + 0.1192 * l.g + 0.9505 * l.b) / 1.08883
	var fx: float = _lab_f(x)
	var fy: float = _lab_f(y)
	var fz: float = _lab_f(z)
	return Vector3(116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


static func _lab_f(t: float) -> float:
	return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0


## WCAG relative luminance, as tools/check_skin.gd.
static func lum(c: Color) -> float:
	var l: Color = c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


## Outline ink: near #2B2D42, or as dark as it and nearly neutral (the AI outline is a deeper navy).
static func is_ink(c: Color) -> bool:
	var l: Vector3 = lab(c)
	if l.distance_to(lab(NAVY)) <= INK_NAVY_DE:
		return true
	return l.x <= INK_L_MAX and Vector2(l.y, l.z).length() <= INK_CHROMA_MAX


## How much a set recolours this colour: 0 on outline ink and white, a soft step out of the dark shading.
static func body_weight(c: Color) -> float:
	if is_ink(c):
		return 0.0
	var white: float = (1.0 - smoothstep(BODY_SAT_LO, BODY_SAT_HI, c.s)) * smoothstep(WHITE_VALUE_LO, WHITE_VALUE_HI, c.v)
	return smoothstep(BODY_VALUE_LO, BODY_VALUE_HI, c.v) * (1.0 - white)


## The body colour of a 512 base layer (Classic or set): over the opaque pixels of full body weight and at least
## DOMINANT_VALUE_MIN bright, the peak of a count-weighted hue histogram, then the median hue, saturation and value
## within one bin of it. A grey body (the shark) is found the same way: its faint hue is steady. Transparent when
## the layer has no body pixel.
static func dominant_body_colour(img: Image) -> Color:
	var src: Image = img
	if src.get_format() != Image.FORMAT_RGBA8:
		src = img.duplicate() as Image
		src.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = src.get_data()
	var n: int = src.get_width() * src.get_height()
	var weights: Dictionary = {}
	var hist: PackedFloat32Array = PackedFloat32Array()
	hist.resize(HUE_BINS)
	var hs: PackedFloat32Array = PackedFloat32Array()
	var ss: PackedFloat32Array = PackedFloat32Array()
	var vs: PackedFloat32Array = PackedFloat32Array()
	for i: int in n:
		if data[i * 4 + 3] < 255:
			continue
		var key: int = (data[i * 4] << 16) | (data[i * 4 + 1] << 8) | data[i * 4 + 2]
		if not weights.has(key):
			var col: Color = Color8(data[i * 4], data[i * 4 + 1], data[i * 4 + 2])
			weights[key] = body_weight(col) >= 0.99 and col.v >= DOMINANT_VALUE_MIN
		if not weights[key]:
			continue
		var c: Color = Color8(data[i * 4], data[i * 4 + 1], data[i * 4 + 2])
		hist[int(c.h * HUE_BINS) % HUE_BINS] += 1.0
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
		return Color(0, 0, 0, 0)
	band_h.sort()
	band_s.sort()
	band_v.sort()
	var mid: int = band_h.size() / 2
	var result: Color = Color.from_hsv(fposmod(band_h[mid] - 0.5 + float(peak) / float(HUE_BINS), 1.0), band_s[mid], band_v[mid], 1.0)
	# Through 8 bits, so the tool's printed hex and the validator's declared base are the same colour.
	return Color8(result.r8, result.g8, result.b8)


## SOU-258: the sets.json style recolour (set_params, map_colour's style mode, the lift solver) is gone with the
## recolour sets; the plain shift below stays for tools/check_skin.gd, which still holds a non-AI set to a recolour
## of Classic (S4, S6).

## The plain HSV change that takes `from` to `to` (hue added, saturation and value scaled), as the old
## tools/export_skins.gd did; the validator's generic recolour for a declared base that is not a set's.
static func shift_params(from: Color, to: Color) -> Dictionary:
	return {
		"mode": "shift", "dh": fposmod(to.h - from.h + 0.5, 1.0) - 0.5, "rs": to.s / maxf(from.s, 0.0001),
		"rv": to.v / maxf(from.v, 0.0001),
	}


## One colour through a plain shift (shift_params): hue added, saturation and value scaled.
static func map_colour(c: Color, p: Dictionary) -> Color:
	return Color.from_hsv(fposmod(c.h + float(p["dh"]), 1.0), clampf(c.s * float(p["rs"]), 0.0, 1.0),
		clampf(c.v * float(p["rv"]), 0.0, 1.0), 1.0)


## The cheek ellipses of eyes.json on the 512 canvas, grown by CHEEK_GROW_PX: placed with the fit recorded there
## (`fit.origin`, `fit.side`; this tool checks it is the fit it computes).
static func canvas_cheeks(eyes_data: Dictionary, sp: String) -> Array:
	var spec: Dictionary = (eyes_data.get("creatures", {}) as Dictionary).get(sp, {})
	var fit: Dictionary = spec.get("fit", {})
	var origin: Array = fit.get("origin", [0, 0])
	var side: float = float(fit.get("side", CANVAS))
	var s: float = float(CANVAS) / maxf(side, 1.0)
	var out: Array = []
	for c: Dictionary in spec.get("cheeks", []):
		var ctr: Array = c.get("centre", [0, 0])
		var r: Array = c.get("radii", [1, 1])
		out.append({
			"centre": (Vector2(float(ctr[0]), float(ctr[1])) - Vector2(float(origin[0]), float(origin[1]))) * s,
			"radii": Vector2(float(r[0]), float(r[1])) * s + Vector2.ONE * CHEEK_GROW_PX, "rotation": float(c.get("rotation", 0.0)),
		})
	return out


## `base` with every body pixel moved toward map_colour by its body weight (cheeks, 2 px soft edge, kept); alpha,
## outline ink and whites exactly as they are.
static func recolour_image(base: Image, p: Dictionary, cheeks: Array) -> Image:
	var src: Image = base
	if src.get_format() != Image.FORMAT_RGBA8:
		src = base.duplicate() as Image
		src.convert(Image.FORMAT_RGBA8)
	var w: int = src.get_width()
	var data: PackedByteArray = src.get_data()
	var out: PackedByteArray = data.duplicate()
	var cache: Dictionary = {}
	for i: int in w * src.get_height():
		if data[i * 4 + 3] == 0:
			continue
		var r: int = data[i * 4]
		var g: int = data[i * 4 + 1]
		var b: int = data[i * 4 + 2]
		var key: int = (r << 16) | (g << 8) | b
		if not cache.has(key):
			var c: Color = Color8(r, g, b)
			cache[key] = [map_colour(c, p), body_weight(c)]
		var cached: Array = cache[key]
		var weight: float = cached[1]
		if weight <= 0.0:
			continue
		var at: Vector2 = Vector2(float(i % w) + 0.5, float(i / w) + 0.5)
		for ch: Dictionary in cheeks:
			weight *= clampf(ellipse_distance(ch, at) * 0.5 + 0.5, 0.0, 1.0)
		if weight <= 0.0:
			continue
		var mapped: Color = cached[0]
		out[i * 4] = roundi(lerpf(float(r), mapped.r * 255.0, weight))
		out[i * 4 + 1] = roundi(lerpf(float(g), mapped.g * 255.0, weight))
		out[i * 4 + 2] = roundi(lerpf(float(b), mapped.b * 255.0, weight))
	var img: Image = Image.create_empty(w, src.get_height(), false, Image.FORMAT_RGBA8)
	img.set_data(w, src.get_height(), false, Image.FORMAT_RGBA8, out)
	return img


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
			for layer: String in LAYERS:
				var path: String = "%s%s/%s_%s.png" % [SKIN_DIR, set_id, sp, layer]
				_check("%s: %s exists" % [sp, path.trim_prefix("res://")], FileAccess.file_exists(path))


# --------------------------------------------------------------------------------------- review sheets

func _write_review() -> void:
	for variant: String in _variants():
		if (_art.get(variant, {}) as Dictionary).size() != SPECIES.size():
			_error("review sheets skipped: %d of %d %s creatures exported" % [(_art.get(variant, {}) as Dictionary).size(),
				SPECIES.size(), variant])
			return
	for set_id: String in SETS:
		_sheet_lineup(set_id)
		_sheet_blink(set_id)
		_sheet_eyefill(set_id)
	_sheet_sets()
	for variant: String in _variants():
		_save_png(_pool_mock(_standard_scene(), variant), REVIEW_DIR + "pool_%s.png" % variant)
		_save_png(_mock_home(variant), REVIEW_DIR + "home_%s.png" % variant)
		_save_png(_mock_book(variant), REVIEW_DIR + "book_%s.png" % variant)
		_save_png(_mock_aquarium(variant), REVIEW_DIR + "aquarium_%s.png" % variant)


## The 11 pieces in their bubbles at play size (bubble diameter = 2 x radius x 10 px at the 1080 px width), Classic
## above for comparison, on the water; then the same two rows at 2 x.
func _sheet_lineup(set_id: String) -> void:
	# A sprite is 512 / 400 of its bubble's diameter (the canvas around the collider circle).
	var sprite_k: float = float(CANVAS) / COLLIDER_UNITS
	var widths: int = 0
	var tallest: int = 0
	for sp: String in SPECIES:
		var side: int = roundi(2.0 * float(_radius.get(sp, 10.0)) * 10.0 * sprite_k)
		widths += side
		tallest = maxi(tallest, side)
	var rows: Array = [[CLASSIC, 1], [set_id, 1], [CLASSIC, 2], [set_id, 2]]
	var w: int = PAD + 2 * widths + PAD
	var h: int = PAD
	for row: Array in rows:
		h += tallest * int(row[1]) + GAP
	h += PAD
	var canvas: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	_gradient(canvas, Rect2i(0, 0, w, h), WATER_TOP, WATER_MID)
	var y: int = PAD
	for row: Array in rows:
		var zoom: int = row[1]
		var x: int = PAD
		for sp: String in SPECIES:
			var d: float = 2.0 * float(_radius.get(sp, 10.0)) * 10.0 * zoom
			var piece: Image = _piece(sp, str(row[0]), d, false, true)
			_put(canvas, piece, Vector2i(x, y + tallest * zoom - piece.get_height()))
			x += piece.get_width()
		y += tallest * zoom + GAP
	_save_png(canvas, REVIEW_DIR + "lineup_%s.png" % set_id)


## Each creature of a set open | closed at 512 and at a 120 px sprite, on cream; three column groups of four rows.
func _sheet_blink(variant: String) -> void:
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
		_put(canvas, _creature(SPECIES[i], variant, false, false), Vector2i(x, y))
		_put(canvas, _creature(SPECIES[i], variant, false, true), Vector2i(x + CANVAS + GAP, y))
		var open_small: Image = _scaled(_creature(SPECIES[i], variant, false, false), small, small)
		var closed_small: Image = _scaled(_creature(SPECIES[i], variant, false, true), small, small)
		_put(canvas, open_small, Vector2i(x + 2 * (CANVAS + GAP), y + CANVAS / 2 - small / 2))
		_put(canvas, closed_small, Vector2i(x + 2 * (CANVAS + GAP) + small + GAP, y + CANVAS / 2 - small / 2))
	for g: int in range(1, groups):
		canvas.fill_rect(Rect2i(PAD + g * (group_w + PAD) - PAD / 2 - 2, 0, 4, h), RULE)
	_save_png(canvas, REVIEW_DIR + "blink_%s.png" % variant)


## Each base of a set without the eye layers, a 260 x 200 px window on the eyes zoomed 2 x (Lanczos), on cream:
## what shows under the closed eye.
func _sheet_eyefill(variant: String) -> void:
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
		var eyes: Array = _art[variant][sp]["eyes"]
		var centre: Vector2 = Vector2.ZERO
		for e: Dictionary in eyes:
			centre += e["centre"] as Vector2
		centre /= float(maxi(eyes.size(), 1))
		var at: Vector2i = Vector2i(clampi(roundi(centre.x) - win.x / 2, 0, CANVAS - win.x), clampi(roundi(centre.y) - win.y / 2, 0, CANVAS - win.y))
		var crop: Image = (_art[variant][sp]["base"] as Image).get_region(Rect2i(at, win))
		crop.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
		var x: int = PAD + (i % cols) * (cell.x + GAP)
		var y: int = PAD + (i / cols) * (cell.y + GAP)
		_put(canvas, crop, Vector2i(x, y))
	_save_png(canvas, REVIEW_DIR + "eyefill_%s.png" % variant)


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
	var result: Array[String] = [CLASSIC]
	result.append_array(SETS)
	return result


## A whole piece as the engine draws it: bubble_back, base, bubble_front, eyes, the base and the eyes always of the
## same variant (SOU-258: a set's base never takes Classic's eyes); `bubble_px` is the bubble (collider) diameter on
## screen.
func _piece(sp: String, variant: String, bubble_px: float, eyes_closed: bool, bubble: bool) -> Image:
	var layers: Dictionary = (_art.get(variant, {}) as Dictionary).get(sp, {})
	if layers.is_empty():
		_error("review: no layers for %s %s" % [variant, sp])
		layers = _art[CLASSIC][sp]
	var base: Image = layers["base"]
	var eyes: Image = layers["eyes_closed" if eyes_closed else "eyes_open"]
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
		"id": id, "picture": dir + "scene.webp", "near": near,
		"swimmers": swimmers, "near_tint": near_tint, "sand_tint": sand_tint, "swim_tint": swim_tint,
		"swim_alpha": swim_alpha, "ray_tint": ray_tint, "ray_alpha": ray_alpha, "caustic_tint": caustic_tint,
		"caustic_alpha": caustic_alpha,
	}


## Classic = the standard scene: its painted picture and placement of PoolBackground.scene_data (SOU-260).
func _standard_scene() -> Dictionary:
	var row: Dictionary = PoolBackground.scene_data(PoolBackground.STANDARD)
	return _scene("pt_classic", "standard/", row["near"],
		[["fish_school", 720.0, 520.0, 0.8, false], ["ray", 230.0, 820.0, 0.7, true], ["whale", 560.0, 1010.0, 0.7, false]],
		row["near_tint"], Color.WHITE, row["swim_tint"], float(row["swim_alpha"]), row["ray_tint"], float(row["ray_alpha"]),
		row["caustic_tint"], float(row["caustic_alpha"]))


## The painted picture, swimmers, rays, caustics and near plants (SOU-260) in pool-local pixels.
func _layers(scene: Dictionary) -> Image:
	var key: String = "layers:" + str(scene["id"])
	if _cache.has(key):
		return (_cache[key] as Image).duplicate() as Image
	var img: Image = Image.load_from_file(ProjectSettings.globalize_path(POOL + str(scene["picture"])))
	img.convert(Image.FORMAT_RGBA8)
	img.resize(POOL_W, POOL_H, Image.INTERPOLATE_LANCZOS)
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
	_put(img, _caustic_band(scene["caustic_tint"], float(scene["caustic_alpha"])), Vector2i(0, CAUSTIC_TOP))
	for n: Array in scene["near"]:
		var name: String = str(n[0])
		var plant: Image = Image.load_from_file(ProjectSettings.globalize_path(POOL + PoolBackground.near_path(name)))
		plant.convert(Image.FORMAT_RGBA8)
		plant.resize(maxi(roundi(plant.get_width() * float(n[2])), 1), maxi(roundi(plant.get_height() * float(n[2])), 1),
			Image.INTERPOLATE_LANCZOS)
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
	return _hex_static(c)


static func _hex_static(c: Color) -> String:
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
