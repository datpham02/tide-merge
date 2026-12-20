extends SceneTree
## SOU-239 (Phase 4 track A pilot: whale and clownfish redraw) task-local review renderer and preflight.
## Artwork production script (game-artist, kind 3): deterministic (no random numbers, no network, no clock in the
## output). It reads only res://art_src/creatures_v8/*.svg, res://art_src/skins/cs_*/<species>.svg, the creature
## PNGs of res://assets/creatures/, the skin PNGs of res://assets/skins/, the pool art of res://assets/pool_bg/, the
## Home and Phase 2 UI art of res://assets/ui/art/home/ and /phase2/, res://data/skins.json and the Board's creature
## reference res://docs/design/phase4-revamp/creatures_reference.png (two crops, for fit_90.png and
## reference_512.png only), and writes only into
## res://art_src/review/SOU-p4-creatures/. Never loaded by the game (art_src/ has a .gdignore). Nothing in
## assets/ changes: the v8 candidates are rasterised here, in memory, with the same layer isolation as
## tools/export_creatures.gd, and the recolours with the same rule as tools/export_skins.gd (copied, so this tool does
## not depend on the exporter).
##
## Run from the repository root (the permission layer refuses it for game-artist; the Board runs it, muted):
##   godot --headless --path . --script res://art_src/creatures_v8/tools/render_review.gd
##
## Writes into art_src/review/SOU-p4-creatures/ ("today" = assets/creatures/ as exported from art_src/creatures/,
## "v8" = art_src/creatures_v8/; in every pair today is on the LEFT, v8 on the RIGHT):
##   sizes.png            per species two rows (with the bubble as in the pool; without, as on the screens): today |
##                        v8 at a bubble diameter of 360, 90 and 48 px, then the 90 and the 48 blown up 4 x with
##                        nearest-neighbour (what the pixels really are), on the Classic water gradient
##   pool_<theme>.png     1080 x 1920 twice, side by side: the style sheet 8 size ladder pile (all 11, resting,
##                        bubbles touching) in the pool of pt_classic, pt_twilight_reef and pt_emerald_cove; left all
##                        today, right today's nine plus the v8 whale and clownfish; frame and limit line, no HUD
##   screen_home.png      Home at 1080 x 1920 (the SOU-227 mock layout, labels omitted: no font here) today | v8; the
##                        whale shows its closed-eye smile as on Home
##   screen_book.png      the Ocean Book page stage (whale, pic radius 312) with, below it, the list cards of the
##                        clownfish and the whale (pic radius 80 / 92 in the card window), today | v8
##   screen_aquarium.png  My Aquarium's tank (Blue Lagoon, the light, the 11 residents on the phase2-design 3.2 lanes,
##                        the front corners, the frame; no decor), today | v8
##   recolour.png         per species and set (Candy Shore, Neon Reef): Classic today | v8 at 360, then the set today
##                        (assets/skins PNG) | v8 (the v8 SVG through the export_skins rule) at 360, 90 and 48
##   silhouette.png       per species: today's alpha mask, v8's, their XOR (red = only one of them, grey = both),
##                        and the filled 64 px silhouettes (the S9 test) blown up 4 x
##   fit_90.png           (Board, round 2) the reference's whale (round 5: a crop of creatures_reference.png, mirrored
##                        to face right; rounds 2-4 used the Home concept), the v8 whale and clownfish, then today's
##                        other nine, all at a 90 px bubble: on the Classic water, on paper, and blown up 2 x nearest
##   reference_512.png    (Board, round 5) per species on paper: the reference crop scaled so the creature is the size
##                        of the drawing at the 512 canvas, the same crop mirrored (the drawing faces right), the v8
##                        with the eyes open and with the eyes closed (no bubble), so the redraw can be checked
##                        against the picture it was drawn from
##   outline_512.png      (Board, round 3) per species at 512 px on paper: the line work alone with the eyes open, the
##                        same with the eyes closed, then the full render. "Line work alone" = only the elements tagged
##                        data-line in the SVG (the navy ink silhouette, the outline (navy 8 since round 6), the tapered
##                        inner lines, the band edges, the eye ink discs, the spout's blue outline); the colour fills
##                        tagged data-line="colour" are painted paper so the ink band between the outer and the inner
##                        contour shows as the variable-width line
##   preflight.txt        the numbers: layer sizes, C2 reach (0 px beyond r 190; round 6: where the farthest pixel is
##                        and the reach per group), bounding boxes, the outline ring navy share (the S3 measure; round
##                        6: ring 2..4 px on body + details, the old 2..6 reported), the declared base colour, the
##                        recolour anchors (round 6: navy 8; the exporter's 16 key is noted) and the recolour's C2,
##                        and (round 3) that each file has exactly one outer contour element (data-line="outer"), that
##                        it is one closed subpath and the recolour anchor, and exactly one ink silhouette;
##                        C1 xor today -> v8, the 64 px filled xor (S9) and the skin xor against today's skin are
##                        reported but no longer checked (Board decision 2026-12-19: the redraw may change the
##                        silhouette; the species must still read at 48 px, which is a visual check on sizes.png);
##                        round 4: the whale's declared base is reported, not compared with today (the Board
##                        changed its palette), and a skin overlay whose data-classic-base is no longer a colour
##                        of the v8 file is recoloured with the v8 declared base and noted (PALETTE_CHANGED)
## Exit code 1 on any read/write error or failed check (the images are written first).

const V8_SRC: String = "res://art_src/creatures_v8/"
const CLASSIC_PNG: String = "res://assets/creatures/"
const SKIN_SRC: String = "res://art_src/skins/"
const SKIN_PNG: String = "res://assets/skins/"
const POOL: String = "res://assets/pool_bg/"
const HOME: String = "res://assets/ui/art/home/"
const PHASE2: String = "res://assets/ui/art/phase2/"
const DATA: String = "res://data/skins.json"
## The Board's creature reference (1280 x 720, Board decision 2026-12-20) and the crops of the two pilot creatures
## in it (whale bottom middle, clownfish top right), in reference pixels.
const REFERENCE: String = "res://docs/design/phase4-revamp/creatures_reference.png"
const REF_CROP: Dictionary = {
	"whale": Rect2i(420, 455, 300, 235),
	"clownfish": Rect2i(930, 35, 300, 210),
}
## Final pixels (512 canvas, 0.85 scale) per reference pixel: the mapping scale of each v8 file's header
## (1.56 cu / px whale, 1.54 cu / px clownfish) times 0.85.
const REF_SCALE: Dictionary = {
	"whale": 1.326,
	"clownfish": 1.309,
}
const OUT: String = "res://art_src/review/SOU-p4-creatures/"

const CANVAS: int = 512
const PIVOT: float = 256.0
const PILOT: Array[String] = ["whale", "clownfish"]
const SPECIES: Array[String] = ["plankton", "shrimp", "crab", "clownfish", "puffer", "turtle", "octopus", "dolphin",
	"shark", "whale", "blue_whale"]
const SETS: Array[String] = ["cs_candy_shore", "cs_neon_reef"]
## Species whose declared base the Board changed (round 4, 2026-12-19; round 5 takes the reference's blue), with the
## reason: the "same as today" check becomes a note for them, and the skin overlays authored on the old base are
## recoloured through the fallback in _read_recipe.
const PALETTE_CHANGED: Dictionary = {
	"whale": "the reference's sky blue (#7BC9F7 top, #4FA8EE base, #3789D8 bottom) with a white belly and a rosy cheek",
}
const THEMES: Array[String] = ["pt_classic", "pt_twilight_reef", "pt_emerald_cove"]

## As tools/export_creatures.gd and tools/export_skins.gd.
const LAYER_GROUPS: Array[String] = [
	"bubble_back", "details_back", "body", "details", "bubble_front", "eyes_open", "eyes_closed", "collider",
]
const EXPORTS: Dictionary = {
	"bubble_back": ["bubble_back"],
	"base": ["details_back", "body", "details"],
	"bubble_front": ["bubble_front"],
	"eyes_open": ["eyes_open"],
	"eyes_closed": ["eyes_closed"],
}
const HIDDEN_STYLE: String = ' style="display:none"'
const TINT_TOKEN: String = "#FF00F1"
const KEEP_COLOURS: Array[String] = ["#2B2D42", "#FFFFFF", "#FF8FA3"]
## Round 6 (Board review of round 5, 2026-12-20: the line at half the weight): the v8 body outline is a navy 8
## stroke. tools/export_skins.gd keys its skin_over_shade insertion on the literal 16 (EXPORTER_OUTLINE_KEY, its
## OUTLINE_KEY constant); that constant must become 8 in the skin Task. This tool runs the same rule with the v8 key.
const OUTLINE_KEY: String = 'stroke="#2B2D42" stroke-width="8"'
const EXPORTER_OUTLINE_KEY: String = 'stroke="#2B2D42" stroke-width="16"'
const HEX_PATTERN: String = "#[0-9A-Fa-f]{6}(?![0-9A-Za-z_])"
const FACE_BLOCK_PATTERN: String = '<(linearGradient|radialGradient)\\b[^>]*id="[a-z_]+_(?:blush|sclera|iris|lid_shine)"[\\s\\S]*?</\\1>'

## Rule values (m6-design 4.2, style sheet 2a) and the measurement settings of tools/check_skin.gd.
const XOR_MAX: float = 0.12
const REACH_MAX: float = 190.0
const ALPHA_IN: int = 127
const REACH_ALPHA: int = 8
const NAVY: Color = Color("#2B2D42")
const NAVY_DE: float = 10.0
## The outline ring: the band RING_MIN..RING_MAX px inside the silhouette edge that must be navy. Round 6: the v8
## line is 8-11 cu = 6.8-9.4 px (today's is 16 cu = 13.6 px), so the ring is 2..4 px (a 2..6 ring needs 7 px of
## navy, more than the new line on top; 2..4 sits inside the thinnest v8 line with 2 px to spare). The old 2..6
## share is still reported. The v8 ring is measured on the groups RING_GROUPS (body + details): the whale's spout in
## details_back has a blue outline by the Board's round-6 direction and is not navy by design.
const RING_MIN: float = 2.0
const RING_MAX: float = 4.0
const RING_MAX_OLD: float = 6.0
const RING_GROUPS: Array[String] = ["body", "details"]
const SIL64: int = 64

## The pool at the 1080 x 1920 base (as art_src/pool_bg/themes/tools/render_themes.gd).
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

## The swimmer placement of the two themes used by the M6 review (render_themes.gd): [name, x, y, scale, flip].
const THEME_SWIMMERS: Dictionary = {
	"pt_twilight_reef": [["jellyfish", 760.0, 640.0, 0.9, false], ["ray", 260.0, 900.0, 0.7, true]],
	"pt_emerald_cove": [["fish_school", 700.0, 560.0, 0.8, false], ["turtle", 280.0, 880.0, 0.8, true]],
}

## Nine-patch margins of the UI art used in the screen mocks (art_src/home/tools/export_home.gd and
## art_src/phase2/tools/export_phase2.gd).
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
const RADII: Array[float] = [4.5, 5.8, 7.4, 9.3, 11.5, 13.8, 16.2, 18.8, 21.5, 24.3, 27.5]
const RES_SCALE: Array[float] = [0.75, 0.75, 0.75, 0.75, 0.6, 0.6, 0.6, 0.52, 0.52, 0.46, 0.46]
const RES_LANE: Array[float] = [0.100, 0.207, 0.100, 0.207, 0.345, 0.345, 0.500, 0.500, 0.695, 0.695, 0.880]
const RES_START: Array[float] = [20.0, 45.0, 70.0, 90.0, 15.0, 62.0, 40.0, 85.0, 20.0, 62.0, 87.0]
const RES_DIR: Array[int] = [1, -1, 1, -1, 1, 1, -1, -1, 1, 1, -1]
const GROUP_OF_SIZE: Array[String] = ["small", "small", "small", "small", "medium", "medium", "medium", "big", "big",
	"giant", "giant"]
const BOOK_PIC_R: Dictionary = {"small": 80, "medium": 88, "big": 92, "giant": 94}

## Sheet look.
const WATER_TOP: Color = Color("#8BEAF5")
const WATER_MID: Color = Color("#2DB4E6")
const WATER_BOTTOM: Color = Color("#1257B3")
const PAPER: Color = Color("#F4F1EA")
const PAPER_HEX: String = "#F4F1EA"
const RULE: Color = Color("#2B2D42")
const PAD: int = 32
const GAP: int = 16

var _errors: int = 0
var _fails: int = 0
var _written: Array[String] = []
var _report: PackedStringArray = []
var _cache: Dictionary = {}
var _data: Dictionary = {}
var _hex_re: RegEx = RegEx.create_from_string(HEX_PATTERN)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if typeof(parsed) == TYPE_DICTIONARY:
		_data = parsed
	else:
		_error("cannot parse %s" % DATA)
	_report.append("SOU-239 creature redraw pilot: preflight (today = assets/creatures, v8 = art_src/creatures_v8)")
	_report.append("")
	_preflight()
	_sheet_sizes()
	for theme: String in THEMES:
		_save(_pool_pair(theme), OUT + "pool_%s.png" % theme)
	_save(_pair(_mock_home("today"), _mock_home("v8")), OUT + "screen_home.png")
	_save(_pair(_mock_book("today"), _mock_book("v8")), OUT + "screen_book.png")
	_save(_pair(_mock_aquarium("today"), _mock_aquarium("v8")), OUT + "screen_aquarium.png")
	_sheet_recolour()
	_sheet_silhouette()
	_sheet_fit()
	_sheet_outline()
	_sheet_reference()
	_report.append("")
	_report.append("RESULT: %d failed check(s), %d error(s), %d PNG written" % [_fails, _errors, _written.size()])
	for path: String in _written:
		_report.append("  " + path)
	var f: FileAccess = FileAccess.open(OUT + "preflight.txt", FileAccess.WRITE)
	if f == null:
		_error("cannot write preflight.txt")
	else:
		f.store_string("\n".join(_report) + "\n")
		f.close()
	for line: String in _report:
		print(line)
	quit(1 if _errors > 0 or _fails > 0 else 0)


# ------------------------------------------------------------------------------------------------ layers

## A today layer: the exported PNG of assets/creatures/.
func _today_layer(sp: String, layer: String) -> Image:
	return _png(CLASSIC_PNG + sp + "_" + layer + ".png")


## A v8 layer, rasterised from the candidate SVG with the export tool's isolation; today's for a species that has
## no candidate.
func _v8_layer(sp: String, layer: String) -> Image:
	if not PILOT.has(sp):
		return _today_layer(sp, layer)
	var key: String = "v8:%s:%s" % [sp, layer]
	if _cache.has(key):
		return (_cache[key] as Image).duplicate() as Image
	var text: String = _text(V8_SRC + sp + ".svg")
	var img: Image = _render_layer(text, EXPORTS[layer], "v8 %s %s" % [sp, layer])
	_cache[key] = img
	return img.duplicate() as Image


func _render_layer(svg_text: String, visible: Array, label: String) -> Image:
	var img: Image = Image.new()
	var err: Error = img.load_svg_from_string(_isolate_groups(svg_text, visible), 1.0)
	if svg_text.is_empty() or err != OK:
		_error("%s: failed to rasterise (%s)" % [label, error_string(err)])
		img = Image.create_empty(CANVAS, CANVAS, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	if img.get_width() != CANVAS or img.get_height() != CANVAS:
		_error("%s: %d x %d, expected %d" % [label, img.get_width(), img.get_height(), CANVAS])
	return img


## Every top-level layer group hidden except `visible` (tools/export_creatures.gd).
func _isolate_groups(svg_text: String, visible: Array) -> String:
	var result: String = svg_text
	for group_id: String in LAYER_GROUPS:
		var open_tag_start: int = result.find('<g id="%s"' % group_id)
		if open_tag_start < 0:
			continue
		var open_tag_end: int = result.find(">", open_tag_start)
		var open_tag: String = result.substr(open_tag_start, open_tag_end - open_tag_start + 1)
		var new_tag: String = open_tag.replace(HIDDEN_STYLE, "")
		if not visible.has(group_id):
			new_tag = new_tag.insert(new_tag.length() - 1, HIDDEN_STYLE)
		result = result.substr(0, open_tag_start) + new_tag + result.substr(open_tag_end + 1)
	return result


## The base layer of a set: "today" = assets/skins/<set>/<species>_base.png; "v8" = the v8 SVG recoloured by the
## export_skins rule (today's for a species without a candidate).
func _skin_base(sp: String, set_id: String, variant: String) -> Image:
	if variant == "today" or not PILOT.has(sp):
		return _png(SKIN_PNG + set_id + "/" + sp + "_base.png")
	var key: String = "skin:%s:%s" % [set_id, sp]
	if _cache.has(key):
		return (_cache[key] as Image).duplicate() as Image
	var text: String = _text(V8_SRC + sp + ".svg")
	var recipe: Dictionary = _read_recipe(set_id, sp, text)
	var img: Image
	if recipe.is_empty():
		img = Image.create_empty(CANVAS, CANVAS, false, Image.FORMAT_RGBA8)
	else:
		var svg: String = _compose(sp, text, recipe, "%s/%s v8" % [set_id, sp])
		img = _render_layer(svg, EXPORTS["base"], "%s/%s v8 base" % [set_id, sp])
	_cache[key] = img
	return img.duplicate() as Image


## A whole piece as the engine draws it: bubble_back, base, bubble_front, eyes; `variant` is "today", "v8",
## "today@<set>" or "v8@<set>"; `bubble_px` is the bubble (collider) diameter on screen.
func _piece(sp: String, variant: String, bubble_px: float, eyes_closed: bool = false, bubble: bool = true) -> Image:
	var parts: PackedStringArray = variant.split("@")
	var v: String = parts[0]
	var set_id: String = parts[1] if parts.size() > 1 else ""
	var base: Image
	if set_id == "":
		base = _v8_layer(sp, "base") if v == "v8" else _today_layer(sp, "base")
	else:
		base = _skin_base(sp, set_id, v)
	var eyes_layer: String = "eyes_closed" if eyes_closed else "eyes_open"
	var eyes: Image = _v8_layer(sp, eyes_layer) if v == "v8" else _today_layer(sp, eyes_layer)
	var img: Image = Image.create_empty(CANVAS, CANVAS, false, Image.FORMAT_RGBA8)
	if bubble:
		_put(img, _today_layer(sp, "bubble_back"), Vector2i.ZERO)
	_put(img, base, Vector2i.ZERO)
	if bubble:
		_put(img, _today_layer(sp, "bubble_front"), Vector2i.ZERO)
	_put(img, eyes, Vector2i.ZERO)
	img.fix_alpha_edges()
	var side: int = maxi(1, roundi(float(CANVAS) * bubble_px / 400.0))
	if side != CANVAS:
		img.resize(side, side, Image.INTERPOLATE_LANCZOS)
	return img


## A piece without the bubble, as Home, the Book and the aquarium draw it (base + eyes at the 512 canvas).
func _creature(sp: String, variant: String, flip: bool, eyes_closed: bool = false) -> Image:
	var img: Image = _piece(sp, variant, 400.0, eyes_closed, false)
	if flip:
		img.flip_x()
	return img


# ----------------------------------------------------------------------------------------- recolour rule

## tools/export_skins.gd _read_recipe, with the v8 text in place of the Classic text.
func _read_recipe(set_id: String, sp: String, classic_text: String) -> Dictionary:
	var path: String = "%s%s/%s.svg" % [SKIN_SRC, set_id, sp]
	var text: String = _text(path)
	if text.is_empty() or classic_text.is_empty():
		return {}
	var classic_hex: String = _attr(text, "data-classic-base").to_upper()
	var skin_hex: String = _attr(text, "data-skin-base").to_upper()
	var mix_text: String = _attr(text, "data-tint-mix")
	if _attr(text, "data-species") != sp or not Color.html_is_valid(classic_hex) \
			or not Color.html_is_valid(skin_hex) or not mix_text.is_valid_float():
		_error("%s: bad root attributes" % path)
		return {}
	if not classic_text.contains(classic_hex):
		# Round 4 (Board 2026-12-19): the whale's palette changed to the concept's sky blue, so the overlays
		# authored against the old base no longer name a colour of the v8 file. tools/export_skins.gd would stop
		# here; this review tool runs the same rule with the v8 declared base instead and notes, once per overlay,
		# that the overlay's data-classic-base must be re-authored in the skin Task.
		var declared: String = _declared_base(classic_text, sp)
		if declared.is_empty():
			_error("%s: data-classic-base %s is not a colour of the v8 %s.svg and no declared base found" % [path, classic_hex, sp])
			return {}
		var note_key: String = "recipe_fallback/" + path
		if not _data.has(note_key):
			_data[note_key] = true
			_note("%s/%s: overlay data-classic-base %s is not a colour of the v8 file; the recolour ran with the v8 declared base %s (tools/export_skins.gd needs no change; the overlay's data-classic-base must become %s in the skin Task)" % [set_id, sp, classic_hex, declared, declared])
		classic_hex = declared
	var recipe: Dictionary = {
		"path": path,
		"classic_base": Color(classic_hex),
		"skin_base": Color(skin_hex),
		"tint_mix": clampf(mix_text.to_float(), 0.0, 1.0),
		"defs": _between(text, "<defs>", "</defs>"),
		"under": _group_inner(text, "skin_under_shade"),
		"over": _group_inner(text, "skin_over_shade"),
	}
	return recipe


## tools/export_skins.gd _compose.
func _compose(sp: String, classic_text: String, recipe: Dictionary, label: String) -> String:
	var text: String = _recolour(classic_text, recipe)
	var tint: String = _hex((recipe["skin_base"] as Color).lerp(Color.WHITE, recipe["tint_mix"]))
	var defs: String = (recipe["defs"] as String).replace(TINT_TOKEN, tint)
	var under: String = (recipe["under"] as String).replace(TINT_TOKEN, tint)
	var over: String = (recipe["over"] as String).replace(TINT_TOKEN, tint)
	if not defs.strip_edges().is_empty():
		var defs_end: int = text.find("</defs>")
		if defs_end < 0:
			_error("%s: no </defs>" % label)
			return ""
		text = text.insert(defs_end, defs)
	var body: PackedInt32Array = _group_span(text, "body")
	if body.is_empty():
		_error("%s: no closed body group" % label)
		return ""
	if not over.strip_edges().is_empty():
		var key: int = text.rfind(OUTLINE_KEY, body[2])
		if key < body[1]:
			_error("%s: no body outline (%s) in the body group" % [label, OUTLINE_KEY])
			return ""
		text = text.insert(text.rfind("<", key), over)
	if not under.strip_edges().is_empty():
		var ao: int = text.find('fill="url(#%s_ao)"' % sp, body[1])
		if ao < 0 or ao > body[2]:
			_error("%s: no ambient-shade element (%s_ao) in the body group" % [label, sp])
			return ""
		text = text.insert(text.rfind("<", ao), under)
	return text


## tools/export_skins.gd _recolour (variant A, hue shift as authored).
func _recolour(text: String, recipe: Dictionary) -> String:
	var keep: Dictionary = {}
	for hex: String in KEEP_COLOURS:
		keep[hex] = true
	var face_re: RegEx = RegEx.create_from_string(FACE_BLOCK_PATTERN)
	for block: RegExMatch in face_re.search_all(text):
		for m: RegExMatch in _hex_re.search_all(block.get_string()):
			keep[m.get_string().to_upper()] = true
	var classic: Color = recipe["classic_base"]
	var skin: Color = recipe["skin_base"]
	var classic_hex: String = _hex(classic)
	var dh: float = fposmod(skin.h - classic.h + 0.5, 1.0) - 0.5
	var rs: float = skin.s / maxf(classic.s, 0.0001)
	var rv: float = skin.v / maxf(classic.v, 0.0001)
	var out: String = ""
	var last: int = 0
	for m: RegExMatch in _hex_re.search_all(text):
		var hex: String = m.get_string().to_upper()
		var repl: String = hex
		if not keep.has(hex):
			if hex == classic_hex:
				repl = _hex(skin)
			else:
				var c: Color = Color(hex)
				repl = _hex(Color.from_hsv(fposmod(c.h + dh, 1.0), clampf(c.s * rs, 0.0, 1.0), clampf(c.v * rv, 0.0, 1.0), 1.0))
		out += text.substr(last, m.get_start() - last) + repl
		last = m.get_end()
	out += text.substr(last)
	return out


func _attr(text: String, name: String) -> String:
	var re: RegEx = RegEx.create_from_string(name + '="([^"]*)"')
	var m: RegExMatch = re.search(text)
	return m.get_string(1) if m != null else ""


func _between(text: String, open: String, close: String) -> String:
	var a: int = text.find(open)
	if a < 0:
		return ""
	var b: int = text.find(close, a)
	if b < 0:
		return ""
	return text.substr(a + open.length(), b - a - open.length())


func _group_inner(text: String, group_id: String) -> String:
	var span: PackedInt32Array = _group_span(text, group_id)
	if span.is_empty():
		return ""
	return text.substr(span[1], span[2] - span[1])


## [open tag start, open tag end (after ">"), close tag start, close tag end] of `<g id="group_id"`.
func _group_span(text: String, group_id: String) -> PackedInt32Array:
	var start: int = text.find('<g id="%s"' % group_id)
	if start < 0:
		return PackedInt32Array()
	var open_end: int = text.find(">", start) + 1
	var depth: int = 1
	var pos: int = open_end
	while depth > 0:
		var next_close: int = text.find("</g>", pos)
		if next_close < 0:
			return PackedInt32Array()
		var next_open: int = _find_group_open(text, pos)
		if next_open >= 0 and next_open < next_close:
			var tag_end: int = text.find(">", next_open)
			if text.substr(tag_end - 1, 1) != "/":
				depth += 1
			pos = tag_end + 1
		else:
			depth -= 1
			if depth == 0:
				return PackedInt32Array([start, open_end, next_close, next_close + 4])
			pos = next_close + 4
	return PackedInt32Array()


func _find_group_open(text: String, from: int) -> int:
	var p: int = text.find("<g", from)
	while p >= 0:
		var c: String = text.substr(p + 2, 1)
		if c == " " or c == ">" or c == "\n" or c == "\t" or c == "/":
			return p
		p = text.find("<g", p + 2)
	return -1


func _hex(c: Color) -> String:
	return "#" + c.to_html(false).to_upper()


# ------------------------------------------------------------------------------------------------ preflight

func _preflight() -> void:
	for sp: String in PILOT:
		_report.append("== %s" % sp)
		var text: String = _text(V8_SRC + sp + ".svg")
		for group_id: String in LAYER_GROUPS:
			if not text.contains('<g id="%s"' % group_id):
				_check("%s: group `%s` present" % [sp, group_id], false)
		for forbidden: String in ["<filter", "<mask", "<pattern", "<image", "<text", "<use", "feGaussianBlur"]:
			_check("%s: no %s element" % [sp, forbidden], not text.contains(forbidden))
		var outer_n: int = text.count('data-line="outer"')
		_check("%s: exactly one outer contour element (data-line=\"outer\"), found %d" % [sp, outer_n], outer_n == 1)
		var ink_n: int = text.count('data-line="ink"')
		_check("%s: exactly one ink silhouette element (data-line=\"ink\"), found %d" % [sp, ink_n], ink_n == 1)
		var outer_line: String = _tagged_line(text, "outer")
		var outer_d: String = _attr(outer_line, "d")
		var one_path: bool = not outer_d.is_empty() and outer_d.count("M") == 1 and outer_d.count("m") == 0 \
				and outer_d.strip_edges().ends_with("Z")
		_check("%s: the outer contour is one closed subpath (one M, ends with Z; %d segments)" % [
			sp, outer_d.count("C") + outer_d.count("Q") + outer_d.count("L") + outer_d.count("A")], one_path)
		_check("%s: the outer contour element is the v8 recolour anchor (%s)" % [sp, OUTLINE_KEY],
			outer_line.contains(OUTLINE_KEY))
		_note("%s: the outline is navy 8 (round 6, half of today's 16); tools/export_skins.gd OUTLINE_KEY is still %s and must become the v8 key in the skin Task (this tool composes the skins with the v8 key)" % [sp, EXPORTER_OUTLINE_KEY])
		_check("%s: the ink silhouette and the outer contour share one path" % sp,
			not outer_d.is_empty() and _attr(_tagged_line(text, "ink"), "d") == outer_d)
		for layer: String in EXPORTS.keys():
			var img: Image = _v8_layer(sp, layer)
			var ok: bool = img.get_width() == CANVAS and img.get_height() == CANVAS and not img.is_invisible()
			_check("%s: v8 layer %s renders at %d x %d and is not empty" % [sp, layer, CANVAS, CANVAS], ok)
		var today: Dictionary = _analyse(_today_layer(sp, "base"))
		var v8: Dictionary = _analyse(_v8_layer(sp, "base"))
		var xor: float = _xor_share(today["mask"], v8["mask"], today["area"])
		_note("%s: C1 silhouette xor today -> v8 = %.4f (reported only; the Board relaxed C1 for the redraw)" % [sp, xor])
		_check("%s: C2 reach: %d px of the v8 base beyond r %d (max reach %.1f, today %.1f)" % [
			sp, v8["reach_px"], int(REACH_MAX), v8["reach_max"], today["reach_max"]], int(v8["reach_px"]) == 0)
		# Round 6: where the farthest pixel is (final px, alpha > REACH_ALPHA), the farthest opaque pixel, and the
		# reach of each group of the base layer on its own, so a reach failure can be traced to its element.
		var at: Vector2i = v8["reach_at"]
		var by_group: PackedStringArray = []
		for group_id: String in EXPORTS["base"]:
			var part: Dictionary = _analyse(_render_layer(text, [group_id], "v8 %s %s" % [sp, group_id]))
			by_group.append("%s %.1f at (%d,%d)" % [group_id, part["reach_max"], (part["reach_at"] as Vector2i).x,
				(part["reach_at"] as Vector2i).y])
		_note("%s: reach of the v8 base: farthest pixel %.1f at (%d,%d), farthest opaque pixel (alpha > %d) %.1f; by group: %s" % [
			sp, v8["reach_max"], at.x, at.y, ALPHA_IN, v8["reach_opaque"], ", ".join(by_group)])
		for layer: String in ["eyes_open", "eyes_closed"]:
			var eyes: Dictionary = _analyse(_v8_layer(sp, layer))
			_check("%s: C2 reach: %d px of the v8 %s beyond r %d" % [sp, eyes["reach_px"], layer, int(REACH_MAX)],
				int(eyes["reach_px"]) == 0)
		_report.append("  bbox today %s, v8 %s (alpha > %d)" % [_rect(today["bbox"]), _rect(v8["bbox"]), ALPHA_IN])
		_report.append("  area today %d px, v8 %d px; navy today %d px, v8 %d px" % [today["area"], v8["area"],
			today["navy_area"], v8["navy_area"]])
		var ringed: Dictionary = _analyse(_render_layer(text, RING_GROUPS, "v8 %s ring groups" % sp))
		var ring_t: float = _ring_navy(today, RING_MIN, RING_MAX)
		var ring_v: float = _ring_navy(ringed, RING_MIN, RING_MAX)
		_check("%s: outline ring (px %.0f..%.0f inside the edge; v8 on %s) navy share v8 %.3f vs today %.3f (>= today - 0.03)" % [
			sp, RING_MIN, RING_MAX, " + ".join(RING_GROUPS), ring_v, ring_t], ring_v >= ring_t - 0.03)
		_note("%s: the round-5 ring (px %.0f..%.0f, whole base) for comparison: v8 %.3f vs today %.3f (not checked: the v8 line is thinner than that ring by design)" % [
			sp, RING_MIN, RING_MAX_OLD, _ring_navy(v8, RING_MIN, RING_MAX_OLD), _ring_navy(today, RING_MIN, RING_MAX_OLD)])
		var s64_t: PackedByteArray = _small_silhouette(today["mask"])
		var s64_v: PackedByteArray = _small_silhouette(v8["mask"])
		var area64: int = 0
		for b: int in s64_t:
			area64 += b
		var xor64: float = float(_xor_count(s64_t, s64_v)) / float(maxi(area64, 1))
		_note("%s: S9 filled silhouette at 64 px xor %.4f (reported only; see C1)" % [sp, xor64])
		var declared: String = _declared_base(text, sp)
		var today_declared: String = _declared_base(_text("res://art_src/creatures/" + sp + ".svg"), sp)
		if PALETTE_CHANGED.has(sp):
			_check("%s: declared base (middle stop of %s_body_grad) present: %s" % [sp, sp, declared], declared != "")
			_note("%s: declared base %s, today %s (changed by the Board's round-4 direction: %s)" % [
				sp, declared, today_declared, PALETTE_CHANGED[sp]])
		else:
			_check("%s: declared base (middle stop of %s_body_grad) %s, today %s (same)" % [sp, sp, declared, today_declared],
				declared == today_declared and declared != "")
		for set_id: String in SETS:
			var recipe: Dictionary = _read_recipe(set_id, sp, text)
			_check("%s/%s: skin overlay recipe reads and anchors on the v8 file" % [set_id, sp], not recipe.is_empty())
			if recipe.is_empty():
				continue
			var skin_v8: Dictionary = _analyse(_skin_base(sp, set_id, "v8"))
			var skin_today: Dictionary = _analyse(_skin_base(sp, set_id, "today"))
			var xs: float = _xor_share(v8["mask"], skin_v8["mask"], v8["area"])
			var xt: float = _xor_share(skin_today["mask"], skin_v8["mask"], skin_today["area"])
			_check("%s/%s: C1 xor v8 Classic -> v8 skin %.4f (<= %.2f: the recolour keeps the v8 silhouette)" % [
				set_id, sp, xs, XOR_MAX], xs <= XOR_MAX)
			_note("%s/%s: xor today's skin -> v8 skin %.4f (reported only; see C1)" % [set_id, sp, xt])
			_check("%s/%s: C2 reach: %d px of the v8 skin beyond r %d" % [set_id, sp, skin_v8["reach_px"], int(REACH_MAX)],
				int(skin_v8["reach_px"]) == 0)
			_report.append("  %s/%s: skin base %s (declared %s), tint %s" % [set_id, sp, _hex(recipe["skin_base"]),
				_hex(recipe["classic_base"]), _hex((recipe["skin_base"] as Color).lerp(Color.WHITE, recipe["tint_mix"]))])
		_report.append("")


## The first line of the SVG text whose element carries data-line="<tag>" (one element per line in the v8 files).
func _tagged_line(text: String, tag: String) -> String:
	for line: String in text.split("\n"):
		if line.contains('data-line="%s"' % tag):
			return line
	return ""


## The middle stop of <species>_body_grad (tools/check_skin.gd declared_bases).
func _declared_base(text: String, sp: String) -> String:
	var start: int = text.find('id="%s_body_grad"' % sp)
	if start < 0:
		return ""
	var block: String = text.substr(start, maxi(text.find("Gradient>", start) - start, 0))
	var stop_re: RegEx = RegEx.create_from_string('stop-color="(#[0-9A-Fa-f]{6})"')
	var stops: Array[RegExMatch] = stop_re.search_all(block)
	if stops.is_empty():
		return ""
	return stops[stops.size() / 2].get_string(1).to_upper()


## Mask (alpha > ALPHA_IN), navy pixels, reach, bbox and the depth map of a 512 base layer (tools/check_skin.gd).
func _analyse(img: Image) -> Dictionary:
	var data: PackedByteArray = img.get_data()
	var n: int = CANVAS * CANVAS
	var mask: PackedByteArray = PackedByteArray()
	mask.resize(n)
	var navy: PackedByteArray = PackedByteArray()
	navy.resize(n)
	var area: int = 0
	var navy_area: int = 0
	var reach_px: int = 0
	var reach_max: float = 0.0
	var reach_at: Vector2i = Vector2i(-1, -1)
	var reach_opaque: float = 0.0
	var lim: float = REACH_MAX * REACH_MAX
	var navy_lab: Vector3 = _lab(NAVY)
	var navy_keys: Dictionary = {}
	var min_x: int = CANVAS
	var max_x: int = -1
	var min_y: int = CANVAS
	var max_y: int = -1
	for i: int in n:
		var a: int = data[i * 4 + 3]
		if a > REACH_ALPHA:
			var dx: float = float(i % CANVAS) + 0.5 - PIVOT
			var dy: float = float(i / CANVAS) + 0.5 - PIVOT
			var d2: float = dx * dx + dy * dy
			if sqrt(d2) > reach_max:
				reach_max = sqrt(d2)
				reach_at = Vector2i(i % CANVAS, i / CANVAS)
			if d2 > lim:
				reach_px += 1
			if a > ALPHA_IN:
				reach_opaque = maxf(reach_opaque, sqrt(d2))
		if a <= ALPHA_IN:
			continue
		mask[i] = 1
		area += 1
		var x: int = i % CANVAS
		var y: int = i / CANVAS
		min_x = mini(min_x, x)
		max_x = maxi(max_x, x)
		min_y = mini(min_y, y)
		max_y = maxi(max_y, y)
		if a >= 200:
			var key: int = (data[i * 4] << 16) | (data[i * 4 + 1] << 8) | data[i * 4 + 2]
			if not navy_keys.has(key):
				navy_keys[key] = _lab(Color8((key >> 16) & 255, (key >> 8) & 255, key & 255)).distance_to(navy_lab) <= NAVY_DE
			if navy_keys[key]:
				navy[i] = 1
				navy_area += 1
	var outside: PackedByteArray = PackedByteArray()
	outside.resize(n)
	for i: int in n:
		outside[i] = 1 - mask[i]
	return {
		"mask": mask, "navy": navy, "area": area, "navy_area": navy_area, "reach_px": reach_px, "reach_max": reach_max,
		"reach_at": reach_at, "reach_opaque": reach_opaque,
		"depth": _distance_to(outside), "bbox": Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1),
	}


## Chamfer 3-4 distance (px) from each pixel to the nearest source pixel; the canvas border counts as a source.
static func _distance_to(sources: PackedByteArray) -> PackedFloat32Array:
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


## Share of the ring lo..hi px inside the silhouette that is outline navy.
static func _ring_navy(a: Dictionary, lo: float, hi: float) -> float:
	var depth: PackedFloat32Array = a["depth"]
	var navy: PackedByteArray = a["navy"]
	var ring: int = 0
	var hit: int = 0
	for i: int in depth.size():
		var d: float = depth[i]
		if d >= lo and d <= hi:
			ring += 1
			hit += navy[i]
	return float(hit) / float(maxi(ring, 1))


## The mask with its holes filled, at SIL64 px (a cell is in when half of it is).
static func _small_silhouette(mask: PackedByteArray) -> PackedByteArray:
	var n: int = CANVAS * CANVAS
	var outside: PackedByteArray = PackedByteArray()
	outside.resize(n)
	var stack: PackedInt32Array = PackedInt32Array()
	for k: int in CANVAS:
		for p: int in [k, (CANVAS - 1) * CANVAS + k, k * CANVAS, k * CANVAS + CANVAS - 1]:
			if mask[p] == 0 and outside[p] == 0:
				outside[p] = 1
				stack.append(p)
	while not stack.is_empty():
		var p: int = stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		var x: int = p % CANVAS
		var y: int = p / CANVAS
		for q: int in [p - 1 if x > 0 else -1, p + 1 if x < CANVAS - 1 else -1,
				p - CANVAS if y > 0 else -1, p + CANVAS if y < CANVAS - 1 else -1]:
			if q >= 0 and mask[q] == 0 and outside[q] == 0:
				outside[q] = 1
				stack.append(q)
	var cell: int = CANVAS / SIL64
	var result: PackedByteArray = PackedByteArray()
	result.resize(SIL64 * SIL64)
	for cy: int in SIL64:
		for cx: int in SIL64:
			var inside: int = 0
			for y: int in range(cy * cell, cy * cell + cell):
				for x: int in range(cx * cell, cx * cell + cell):
					inside += 1 - outside[y * CANVAS + x]
			result[cy * SIL64 + cx] = 1 if inside * 2 >= cell * cell else 0
	return result


static func _xor_count(a: PackedByteArray, b: PackedByteArray) -> int:
	var count: int = 0
	for i: int in mini(a.size(), b.size()):
		if a[i] != b[i]:
			count += 1
	return count


static func _xor_share(a: PackedByteArray, b: PackedByteArray, area: int) -> float:
	return float(_xor_count(a, b)) / float(maxi(area, 1))


func _lab(c: Color) -> Vector3:
	var l: Color = c.srgb_to_linear()
	var x: float = (0.4124 * l.r + 0.3576 * l.g + 0.1805 * l.b) / 0.95047
	var y: float = 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
	var z: float = (0.0193 * l.r + 0.1192 * l.g + 0.9505 * l.b) / 1.08883
	return Vector3(116.0 * _f(y) - 16.0, 500.0 * (_f(x) - _f(y)), 200.0 * (_f(y) - _f(z)))


func _f(t: float) -> float:
	return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0


func _rect(r: Rect2i) -> String:
	return "x %d..%d y %d..%d (%d x %d)" % [r.position.x, r.end.x - 1, r.position.y, r.end.y - 1, r.size.x, r.size.y]


# ------------------------------------------------------------------------------------------- sheet: sizes

## Per species two rows (bubble on / off): today | v8 at 360, 90, 48, then 90 and 48 blown up 4 x (nearest).
func _sheet_sizes() -> void:
	var sizes: Array[float] = [360.0, 90.0, 48.0]
	var row_h: int = roundi(360.0 * 512.0 / 400.0) + 2 * PAD
	var cols: Array[int] = []
	var w: int = PAD
	for s: float in sizes:
		var side: int = roundi(s * 512.0 / 400.0)
		cols.append(w)
		w += side * 2 + GAP + PAD
	for s: float in [90.0, 48.0]:
		var side: int = roundi(s * 512.0 / 400.0) * 4
		cols.append(w)
		w += side * 2 + GAP + PAD
	var rows: int = PILOT.size() * 2
	var canvas: Image = Image.create_empty(w, rows * row_h, false, Image.FORMAT_RGBA8)
	for r: int in rows:
		var sp: String = PILOT[r / 2]
		var bubble: bool = r % 2 == 0
		var top: int = r * row_h
		_gradient(canvas, Rect2i(0, top, w, row_h), WATER_TOP if bubble else WATER_MID, WATER_MID if bubble else WATER_BOTTOM)
		var cy: int = top + row_h / 2
		for i: int in sizes.size():
			var side: int = roundi(sizes[i] * 512.0 / 400.0)
			var a: Image = _piece(sp, "today", sizes[i], false, bubble)
			var b: Image = _piece(sp, "v8", sizes[i], false, bubble)
			_put(canvas, a, Vector2i(cols[i], cy - side / 2))
			_put(canvas, b, Vector2i(cols[i] + side + GAP, cy - side / 2))
		for j: int in 2:
			var s: float = [90.0, 48.0][j]
			var side: int = roundi(s * 512.0 / 400.0)
			var a: Image = _piece(sp, "today", s, false, bubble)
			var b: Image = _piece(sp, "v8", s, false, bubble)
			a.resize(side * 4, side * 4, Image.INTERPOLATE_NEAREST)
			b.resize(side * 4, side * 4, Image.INTERPOLATE_NEAREST)
			var x: int = cols[sizes.size() + j]
			_put(canvas, a, Vector2i(x, cy - side * 2))
			_put(canvas, b, Vector2i(x + side * 4 + GAP, cy - side * 2))
		if r > 0:
			canvas.fill_rect(Rect2i(0, top, w, 4), RULE)
	_save(canvas, OUT + "sizes.png")


# -------------------------------------------------------------------------------------------- sheet: pool

## Two phone screens side by side: the ladder pile in the theme's pool, all today (left) and with the v8 pilots (right).
func _pool_pair(theme: String) -> Image:
	var scene: Dictionary = _standard_scene() if theme == "pt_classic" else _theme_scene(theme)
	return _pair(_pool_mock(scene, "today"), _pool_mock(scene, "v8"))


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
		var piece: Image = _piece(sp, variant, 2.0 * float(entry[3]) * k)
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


## A theme from data/skins.json: its scene row (tints, near placement) and the M6 review's swimmer placement.
func _theme_scene(id: String) -> Dictionary:
	var row: Dictionary = {}
	for item: Dictionary in _data.get("items", []):
		if str(item.get("id", "")) == id and item.get("scene") is Dictionary:
			row = item["scene"]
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
	return _scene(id, "themes/" + id + "/", near, THEME_SWIMMERS.get(id, []), Color(str(tint["near"])),
		Color(str(tint["sand"])), Color(str(swim[0])), float(swim[1]), Color(str(rays[0])), float(rays[1]),
		Color(str(caus[0])), float(caus[1]))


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


# ----------------------------------------------------------------------------------------- sheet: screens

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
	_put_center(img, _creature("shark", variant, false), Vector2(cx - 400, logo_top + 0.42 * logo_h), 256, 256)
	_put_center(img, _creature("puffer", variant, true), Vector2(cx + 400, logo_top + 0.38 * logo_h), 222, 222)
	_put_center(img, _creature("crab", variant, false), Vector2(cx - 350, whale_body_cy - 10), 198, 198)
	_put_center(img, _creature("octopus", variant, false), Vector2(cx + 375, whale_body_cy - 30), 222, 222)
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
	_put(img, _svg_text(tri, 1.0), Vector2i(roundi(cx - 48), play_top + 120 - 48))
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
	_put_center(img, _creature("whale", variant, false), Vector2(540, stage_y + 350), pic, pic)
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
		_put_center(img, _creature(sp, variant, false), Vector2(x + 148, y + 118), pic_c, pic_c)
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
		var radius: float = RADII[i] * TANK_W / 100.0 * RES_SCALE[i]
		var sprite: int = roundi(radius * 2.0 * 512.0 / 400.0)
		var c: Vector2 = Vector2(RES_START[i] * TANK_W / 100.0, RES_LANE[i] * water_h)
		_put_body(tank, _creature(SPECIES[i], variant, RES_DIR[i] < 0), c, sprite)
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


# ---------------------------------------------------------------------------------------- sheet: recolour

## Per species and set: Classic today | v8 at 360; the set today | v8 at 360, 90 and 48, on the Classic water.
func _sheet_recolour() -> void:
	var s360: int = roundi(360.0 * 512.0 / 400.0)
	var s90: int = roundi(90.0 * 512.0 / 400.0)
	var s48: int = roundi(48.0 * 512.0 / 400.0)
	var row_h: int = s360 + 2 * PAD
	var x_classic: int = PAD
	var x_set: int = x_classic + s360 * 2 + GAP + PAD
	var x_small: int = x_set + s360 * 2 + GAP + PAD
	var w: int = x_small + s90 * 2 + GAP + PAD + s48 * 2 + GAP + PAD
	var rows: int = PILOT.size() * SETS.size()
	var canvas: Image = Image.create_empty(w, rows * row_h, false, Image.FORMAT_RGBA8)
	var r: int = 0
	for sp: String in PILOT:
		for set_id: String in SETS:
			var top: int = r * row_h
			_gradient(canvas, Rect2i(0, top, w, row_h), WATER_TOP, WATER_MID)
			var cy: int = top + row_h / 2
			_put(canvas, _piece(sp, "today", 360.0), Vector2i(x_classic, cy - s360 / 2))
			_put(canvas, _piece(sp, "v8", 360.0), Vector2i(x_classic + s360 + GAP, cy - s360 / 2))
			_put(canvas, _piece(sp, "today@" + set_id, 360.0), Vector2i(x_set, cy - s360 / 2))
			_put(canvas, _piece(sp, "v8@" + set_id, 360.0), Vector2i(x_set + s360 + GAP, cy - s360 / 2))
			_put(canvas, _piece(sp, "today@" + set_id, 90.0), Vector2i(x_small, cy - s90 / 2))
			_put(canvas, _piece(sp, "v8@" + set_id, 90.0), Vector2i(x_small + s90 + GAP, cy - s90 / 2))
			var x48: int = x_small + s90 * 2 + GAP + PAD
			_put(canvas, _piece(sp, "today@" + set_id, 48.0), Vector2i(x48, cy - s48 / 2))
			_put(canvas, _piece(sp, "v8@" + set_id, 48.0), Vector2i(x48 + s48 + GAP, cy - s48 / 2))
			if r > 0:
				canvas.fill_rect(Rect2i(0, top, w, 4), RULE)
			r += 1
	_save(canvas, OUT + "recolour.png")


# -------------------------------------------------------------------------------------- sheet: silhouette

## Per species: today's mask, v8's mask, their XOR (red where only one, grey where both), the 64 px filled
## silhouettes blown up 4 x, each at 256 px.
func _sheet_silhouette() -> void:
	var cell: int = 256
	var cols: int = 5
	var w: int = PAD + cols * (cell + GAP) - GAP + PAD
	var row_h: int = cell + 2 * PAD
	var canvas: Image = Image.create_empty(w, PILOT.size() * row_h, false, Image.FORMAT_RGBA8)
	canvas.fill(PAPER)
	for r: int in PILOT.size():
		var sp: String = PILOT[r]
		var top: int = r * row_h + PAD
		var a: Dictionary = _analyse(_today_layer(sp, "base"))
		var b: Dictionary = _analyse(_v8_layer(sp, "base"))
		var ma: Image = _mask_image(a["mask"], CANVAS, NAVY, Color(0, 0, 0, 0), PackedByteArray())
		var mb: Image = _mask_image(b["mask"], CANVAS, NAVY, Color(0, 0, 0, 0), PackedByteArray())
		var mx: Image = _mask_image(a["mask"], CANVAS, Color("#9AA0AE"), Color("#E53935"), b["mask"])
		var sa: Image = _mask_image(_small_silhouette(a["mask"]), SIL64, NAVY, Color(0, 0, 0, 0), PackedByteArray())
		var sb: Image = _mask_image(_small_silhouette(b["mask"]), SIL64, NAVY, Color(0, 0, 0, 0), PackedByteArray())
		var imgs: Array[Image] = [ma, mb, mx, sa, sb]
		for c: int in cols:
			var img: Image = imgs[c]
			img.resize(cell, cell, Image.INTERPOLATE_NEAREST if c >= 3 else Image.INTERPOLATE_BILINEAR)
			_put(canvas, img, Vector2i(PAD + c * (cell + GAP), top))
		if r > 0:
			canvas.fill_rect(Rect2i(0, r * row_h, w, 4), RULE)
	_save(canvas, OUT + "silhouette.png")


# --------------------------------------------------------------------------------------------- sheet: fit

## (Board, round 2) Does the new style fit the rest? The reference's whale (round 5; mirrored to face right), the v8
## whale and clownfish, then today's other nine in ladder order, every creature at a 90 px bubble (the reference
## crop scaled so its whale is about that size): row 1 on the Classic water, row 2 on paper, row 3 the water row
## blown up 2 x nearest.
func _sheet_fit() -> void:
	var side: int = roundi(90.0 * 512.0 / 400.0)
	var concept: Image = _reference_crop("whale", float(side + 24) / float((REF_CROP["whale"] as Rect2i).size.y))
	concept.flip_x()
	var others: Array[String] = []
	for sp: String in SPECIES:
		if not PILOT.has(sp):
			others.append(sp)
	var cells: int = 1 + PILOT.size() + others.size()
	var row_w: int = PAD + concept.get_width() + GAP + PAD + (cells - 1) * (side + GAP) - GAP + PAD
	var row_h: int = maxi(side, concept.get_height()) + 2 * PAD
	var big_w: int = PAD + concept.get_width() * 2 + GAP + PAD + (cells - 1) * (side * 2 + GAP) - GAP + PAD
	var big_h: int = maxi(side, concept.get_height()) * 2 + 2 * PAD
	var w: int = maxi(row_w, big_w)
	var canvas: Image = Image.create_empty(w, row_h * 2 + big_h, false, Image.FORMAT_RGBA8)
	for r: int in 3:
		var top: int = r * row_h
		var h: int = big_h if r == 2 else row_h
		var zoom: int = 2 if r == 2 else 1
		if r == 1:
			canvas.fill_rect(Rect2i(0, top, w, h), PAPER)
		else:
			_gradient(canvas, Rect2i(0, top, w, h), WATER_TOP, WATER_MID)
		var cy: int = top + h / 2
		var c: Image = concept.duplicate() as Image
		if zoom > 1:
			c.resize(c.get_width() * zoom, c.get_height() * zoom, Image.INTERPOLATE_NEAREST)
		_put(canvas, c, Vector2i(PAD, cy - c.get_height() / 2))
		var x: int = PAD + c.get_width() + GAP + PAD
		for sp: String in PILOT:
			var p: Image = _piece(sp, "v8", 90.0)
			if zoom > 1:
				p.resize(side * zoom, side * zoom, Image.INTERPOLATE_NEAREST)
			_put(canvas, p, Vector2i(x, cy - p.get_height() / 2))
			x += side * zoom + GAP
		x += PAD
		for sp: String in others:
			var p: Image = _piece(sp, "today", 90.0)
			if zoom > 1:
				p.resize(side * zoom, side * zoom, Image.INTERPOLATE_NEAREST)
			_put(canvas, p, Vector2i(x, cy - p.get_height() / 2))
			x += side * zoom + GAP
		if r > 0:
			canvas.fill_rect(Rect2i(0, top, w, 4), RULE)
	_save(canvas, OUT + "fit_90.png")


## The reference crop of a pilot species (REF_CROP), scaled by `scale` (output px per reference px), Lanczos.
func _reference_crop(sp: String, scale: float) -> Image:
	var src: Image = _png(REFERENCE)
	var rect: Rect2i = (REF_CROP[sp] as Rect2i).intersection(Rect2i(0, 0, src.get_width(), src.get_height()))
	if rect.size.x <= 0 or rect.size.y <= 0:
		_error("reference crop %s of %s is outside the image" % [rect, sp])
		return Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	var crop: Image = src.get_region(rect)
	var w: int = maxi(1, roundi(float(rect.size.x) * scale))
	var h: int = maxi(1, roundi(float(rect.size.y) * scale))
	crop.resize(w, h, Image.INTERPOLATE_LANCZOS)
	return crop


# --------------------------------------------------------------------------------------- sheet: reference

## (Board, round 5) Each redraw beside the picture it was drawn from, at the same size: per species on paper, the
## reference crop scaled by REF_SCALE (so its creature is as large as the drawing at the 512 canvas), the same crop
## mirrored (the drawing faces right, the reference left), the v8 eyes open and the v8 eyes closed (no bubble).
func _sheet_reference() -> void:
	var cell: int = CANVAS
	var cols: int = 4
	var w: int = PAD + cols * (cell + GAP) - GAP + PAD
	var row_h: int = cell + 2 * PAD
	var canvas: Image = Image.create_empty(w, PILOT.size() * row_h, false, Image.FORMAT_RGBA8)
	canvas.fill(PAPER)
	for r: int in PILOT.size():
		var sp: String = PILOT[r]
		var top: int = r * row_h + PAD
		var crop: Image = _reference_crop(sp, float(REF_SCALE[sp]))
		var mirrored: Image = crop.duplicate() as Image
		mirrored.flip_x()
		var cells: Array[Image] = [crop, mirrored, _piece(sp, "v8", 400.0, false, false), _piece(sp, "v8", 400.0, true, false)]
		for c: int in cols:
			var img: Image = cells[c]
			var x: int = PAD + c * (cell + GAP) + (cell - img.get_width()) / 2
			var y: int = top + (cell - img.get_height()) / 2
			_put(canvas, img, Vector2i(x, y))
		if r > 0:
			canvas.fill_rect(Rect2i(0, r * row_h, w, 4), RULE)
	_save(canvas, OUT + "reference_512.png")


# ----------------------------------------------------------------------------------------- sheet: outline

## (Board, round 3) The line work alone at 512 px, so the single continuous contour and the variable line width
## can be checked: per species, the tagged line elements with the eyes open, the same with the eyes closed, then
## the full render, on paper.
func _sheet_outline() -> void:
	var cell: int = CANVAS
	var cols: int = 3
	var w: int = PAD + cols * (cell + GAP) - GAP + PAD
	var row_h: int = cell + 2 * PAD
	var canvas: Image = Image.create_empty(w, PILOT.size() * row_h, false, Image.FORMAT_RGBA8)
	canvas.fill(PAPER)
	for r: int in PILOT.size():
		var sp: String = PILOT[r]
		var lines: String = _outline_only(_text(V8_SRC + sp + ".svg"))
		var top: int = r * row_h + PAD
		for c: int in cols:
			var img: Image
			if c < 2:
				var eyes: String = "eyes_closed" if c == 1 else "eyes_open"
				img = _render_layer(lines, EXPORTS["base"], "v8 %s line work base" % sp)
				_put(img, _render_layer(lines, EXPORTS[eyes], "v8 %s line work %s" % [sp, eyes]), Vector2i.ZERO)
			else:
				img = _piece(sp, "v8", 400.0, false, false)
			_put(canvas, img, Vector2i(PAD + c * (cell + GAP), top))
		if r > 0:
			canvas.fill_rect(Rect2i(0, r * row_h, w, 4), RULE)
	_save(canvas, OUT + "outline_512.png")


## The SVG text reduced to its line work: outside <defs>, every drawing element (path, circle, ellipse, rect)
## without a data-line attribute is dropped; elements tagged data-line="colour" (the colour fill inside the ink,
## the scleras, the drops' white) get a paper fill so the ink band around them is what shows. Groups, clip paths
## and gradients are kept, so the layer isolation and the clips still work.
func _outline_only(text: String) -> String:
	var out: PackedStringArray = []
	var in_defs: bool = false
	var fill_re: RegEx = RegEx.create_from_string('fill="[^"]*"')
	for raw: String in text.split("\n"):
		var line: String = raw
		var s: String = raw.strip_edges()
		if s.begins_with("<defs"):
			in_defs = true
		elif s.begins_with("</defs"):
			in_defs = false
		var shape: bool = s.begins_with("<path") or s.begins_with("<circle") or s.begins_with("<ellipse") \
				or s.begins_with("<rect")
		if shape and not in_defs:
			if not line.contains('data-line="'):
				continue
			if line.contains('data-line="colour"'):
				line = fill_re.sub(line, 'fill="%s"' % PAPER_HEX)
		out.append(line)
	return "\n".join(out)


## A mask as an image: `on` where mask is 1. With `other` given, `on` where both, `diff` where exactly one.
func _mask_image(mask: PackedByteArray, side: int, on: Color, diff: Color, other: PackedByteArray) -> Image:
	var img: Image = Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	for i: int in side * side:
		var x: int = i % side
		var y: int = i / side
		if other.is_empty():
			if mask[i] == 1:
				img.set_pixel(x, y, on)
		else:
			if mask[i] == 1 and other[i] == 1:
				img.set_pixel(x, y, on)
			elif mask[i] != other[i]:
				img.set_pixel(x, y, diff)
	return img


# --------------------------------------------------------------------------------------------- helpers

func _pair(left: Image, right: Image) -> Image:
	var w: int = left.get_width() + right.get_width() + 4
	var h: int = maxi(left.get_height(), right.get_height())
	var canvas: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	canvas.fill(RULE)
	_put(canvas, left, Vector2i.ZERO)
	_put(canvas, right, Vector2i(left.get_width() + 4, 0))
	return canvas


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


func _text(path: String) -> String:
	var t: String = FileAccess.get_file_as_string(path)
	if t.is_empty():
		_error("cannot read %s" % path)
	return t


func _svg_file(rel: String, scale: float) -> Image:
	var key: String = "svg:" + rel + "@" + str(scale)
	if _cache.has(key):
		return (_cache[key] as Image).duplicate() as Image
	var img: Image = _svg_text(FileAccess.get_file_as_string(POOL + rel), scale, POOL + rel)
	_cache[key] = img
	return img.duplicate() as Image


func _svg_text(text: String, scale: float, label: String = "inline svg") -> Image:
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


func _save(img: Image, res_path: String) -> void:
	var err: Error = img.save_png(ProjectSettings.globalize_path(res_path))
	if err != OK:
		_error("cannot write %s (%s)" % [res_path, error_string(err)])
		return
	_written.append(res_path.trim_prefix("res://"))


func _check(text: String, ok: bool) -> void:
	_report.append("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_fails += 1


## A measured number that is reported but not a pass/fail gate.
func _note(text: String) -> void:
	_report.append("  info %s" % text)


func _error(text: String) -> void:
	push_error("render_review: " + text)
	_report.append("  ERROR " + text)
	_errors += 1
