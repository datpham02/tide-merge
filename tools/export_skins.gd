extends SceneTree
## Creature skin-set exporter: the skin variant of tools/export_creatures.gd (SOU-202, M6-04;
## docs/design/m6-design.md 4.2 and 13.1; style sheet section 27).
##
## A wave-1 creature set is a recolour plus one overlay on the Classic drawings (decision D3). For every set folder
## `art_src/skins/cs_<name>/` and every creature, this tool:
##   1. reads the Classic source `art_src/creatures/<species>.svg` and the skin overlay
##      `art_src/skins/<set_id>/<species>.svg` (hand-authored: the root attributes `data-classic-base`,
##      `data-skin-base`, `data-tint-mix`, optional `<defs>`, and the groups `skin_under_shade` / `skin_over_shade`);
##   2. recolours the Classic text: every colour gets the HSV change that takes the Classic base to the skin base
##      (hue added, saturation and value scaled, clamped). Kept as they are: the outline #2B2D42, white, the tongue
##      #FF8FA3 and every colour of the `*_blush`, `*_sclera`, `*_iris`, `*_lid_shine` gradients (the face);
##   3. replaces the overlay token #FF00F1 with the skin base mixed `data-tint-mix` toward white, appends the overlay
##      defs to the Classic defs, inserts `skin_under_shade` just before the body's ambient-shade element (`*_ao`,
##      inside the body clip) and `skin_over_shade` just before the body outline (the last body element);
##   4. renders only the `base` layer (groups details_back + body + details, as export_creatures.gd) at 512 x 512
##      to `assets/skins/<set_id>/<species>_base.png`. The paths are the Classic paths, so the silhouette is the
##      Classic one by construction (C1); the bubble and eye layers stay Classic's and are not exported here;
##   5. preflights each creature and each set against the starting values of m6-design 4.2: C1 (alpha mask against
##      the Classic base PNG), C2 (nothing beyond r 190), C4 (hue, luminance, grey, 3:1 to the outline), C5 (chain
##      dE, with Classic's own calibration), C6 (pattern tint dE to the base), C7 (no near-white sphere), C9 (all 11).
##      C3 and C8 hold by construction and are hand-checked in the overlay headers. The authority is M6-09's
##      tools/check_skin.gd; this is the art preflight. Any failure: exit code 1.
## Variant A is the set as authored (exported). Variant B (review only, never exported) is the same saturation and
## value change with no hue shift: the L1 candidate the review compares A against.
##
## Run from the repository root (writes PNGs, then re-import so `.import` sidecars exist):
##   godot --headless --path . --script res://tools/export_skins.gd
##   godot --headless --path . --script res://tools/export_skins.gd -- --review art_src/review/SOU-202
##   godot --headless --path . --import
## With `--review <dir>` it also writes, into that folder (sizes use data/balance.json and PoolLayout at 1080 x 1920:
## 10 px per pool unit, pool x 40 to 1040, floor y 1860):
##   preflight.txt          the preflight report (also printed);
##   ladder_game_size.png   rows Classic, then each set (A): the 11 at game size on the water gradient, resting on one
##                          line with bubbles touching; below, the same rows in greyscale (checks S8 and S10);
##   ladder_small.png       collider 64 px (left) and 48 px (right), rows Classic, then per set A and B, on the water
##                          top tone (upper block) and the bottom tone (lower block) (S8, small size, candidates);
##   closeup_192.png        every creature at a 192 px sprite, columns Classic, then per set A and B (detail check);
##   pile_1080x1920.png     panels Classic, then each set (A): a mock pool of seven resting pieces of mixed sizes plus
##                          Buoy, Pearl and Jellyfish and the held plankton, limit line and walls (S11 at 1920 only).
## Deterministic: no random numbers, no network; reads only the repository; writes only the two folders above.

const CLASSIC_SRC: String = "res://art_src/creatures/"
const CLASSIC_PNG: String = "res://assets/creatures/"
const SKIN_SRC: String = "res://art_src/skins/"
const OUTPUT_DIR: String = "res://assets/skins/"
const SPECIALS_DIR: String = "res://assets/specials/"
const BALANCE_PATH: String = "res://data/balance.json"
const CANVAS_SIZE: int = 512
## The source collider diameter on the 512 canvas (style sheet 2a): sprite side = 512 x collider px / 400.
const COLLIDER_UNITS: float = 400.0

## The chain, in size order.
const SPECIES: Array[String] = [
	"plankton", "shrimp", "crab", "clownfish", "puffer", "turtle",
	"octopus", "dolphin", "shark", "whale", "blue_whale",
]
const LAYER_GROUPS: Array[String] = [
	"bubble_back", "details_back", "body", "details",
	"bubble_front", "eyes_open", "eyes_closed", "collider",
]
const BASE_GROUPS: Array[String] = ["details_back", "body", "details"]
const HIDDEN_STYLE: String = ' style="display:none"'

const TINT_TOKEN: String = "#FF00F1"
const KEEP_COLOURS: Array[String] = ["#2B2D42", "#FFFFFF", "#FF8FA3"]
const OUTLINE_KEY: String = 'stroke="#2B2D42" stroke-width="16"'
const OUTLINE: Color = Color("#2B2D42")
const HEX_PATTERN: String = "#[0-9A-Fa-f]{6}(?![0-9A-Za-z_])"
const FACE_BLOCK_PATTERN: String = '<(linearGradient|radialGradient)\\b[^>]*id="[a-z_]+_(?:blush|sclera|iris|lid_shine)"[\\s\\S]*?</\\1>'

## Rule values: the starting values of m6-design 4.2 and 9.1.
const HUE_SHIFT_MAX: float = 25.0
const LUM_SHIFT_MAX: float = 0.15
const GREY_SAT_CLASSIC: float = 0.25
const GREY_SAT_MAX: float = 0.35
const OUTLINE_CONTRAST_MIN: float = 3.0
const ADJ_DE_MIN: float = 20.0
const PAIR_DE_MIN: float = 12.0
const CALIBRATION: float = 0.8
const PATTERN_DE_MAX: float = 30.0
const REACH_MAX: float = 190.0
const SILHOUETTE_XOR_MAX: float = 0.12
const PEARL_LUM: float = 0.85
const PEARL_SAT: float = 0.10

## Hue scale per variant index: index 0 = A (hue shift as authored, exported), index 1 = B (no hue shift, review
## only).
const VARIANTS: Array[float] = [1.0, 0.0]
const VARIANT_NAMES: Array[String] = ["A (as authored)", "B (no hue shift, candidate)"]

## Review look (style sheet 7: water gradient; screen sand).
const WATER_TOP: Color = Color("#7EE0DB")
const WATER_BOTTOM: Color = Color("#2E9FA8")
const SAND: Color = Color("#FBEFD5")
const LIMIT_RED: Color = Color("#FF5C5C")
const PAD: int = 40
const RULE: int = 4
const SCREEN: Vector2i = Vector2i(1080, 1920)

## Mock pile (pool units: x from the left wall, height above the floor), hand-solved for the data/balance.json
## radii of 2026-12-09 so the bubbles rest on each other, the floor or a wall without overlap.
const PILE: Array = [
	["blue_whale", 27.5, 27.5], ["shark", 76.13, 21.5], ["turtle", 60.05, 52.93],
	["puffer", 88.5, 52.09], ["clownfish", 9.3, 59.48], ["crab", 25.75, 62.36],
	["shrimp", 76.12, 64.18],
]
const PILE_SPECIALS: Array = [["buoy", 17.13, 72.63], ["jellyfish", 41.09, 63.69], ["pearl", 67.23, 70.32]]

var _errors: int = 0
var _lines: PackedStringArray = []
var _review_dir: String = ""
var _hex_re: RegEx = RegEx.create_from_string(HEX_PATTERN)
## species -> Classic SVG text
var _classic: Dictionary = {}
## "set_id/species" -> recipe Dictionary
var _recipes: Dictionary = {}
## "set_id/species/variant" -> rendered base layer (Image, 512)
var _bases: Dictionary = {}
## "species/layer" -> Classic PNG layer (Image, 512)
var _layers: Dictionary = {}
## "key/species/size" -> composed piece (Image)
var _pieces: Dictionary = {}
## species or special id -> radius in pool units; plus playfield numbers
var _radius: Dictionary = {}
var _playfield: Dictionary = {}


func _initialize() -> void:
	_parse_args()
	for sp: String in SPECIES:
		_classic[sp] = _read_text(CLASSIC_SRC + sp + ".svg")
	var sets: PackedStringArray = _list_sets()
	if sets.is_empty():
		_fail("no set folder cs_* in %s" % SKIN_SRC)
	_lines.append("export_skins preflight: starting values of m6-design 4.2 (the authority is M6-09 tools/check_skin.gd)")
	var complete: PackedStringArray = []
	for set_id: String in sets:
		if _export_set(set_id):
			complete.append(set_id)
	if _review_dir != "":
		if complete.size() == sets.size() and not sets.is_empty():
			_write_review(complete)
		else:
			_fail("review sheets skipped: a set is incomplete")
		_write_report()
	for line: String in _lines:
		print(line)
	print("export_skins: %d set(s), %d error(s)" % [complete.size(), _errors])
	quit(1 if _errors > 0 else 0)


func _parse_args() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for i: int in args.size():
		if args[i] == "--review" and i + 1 < args.size():
			var path: String = args[i + 1].trim_prefix("res://").trim_suffix("/")
			_review_dir = "res://" + path + "/"


func _list_sets() -> PackedStringArray:
	var result: PackedStringArray = []
	var dir: DirAccess = DirAccess.open(SKIN_SRC)
	if dir == null:
		return result
	for name: String in dir.get_directories():
		if name.begins_with("cs_"):
			result.append(name)
	result.sort()
	return result


# --------------------------------------------------------------------------------------------- export

## Exports one set; returns true when all 11 creatures exported (C9).
func _export_set(set_id: String) -> bool:
	_lines.append("")
	_lines.append("== %s" % set_id)
	var make_err: Error = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR + set_id))
	if make_err != OK:
		_fail("cannot create %s%s (%s)" % [OUTPUT_DIR, set_id, error_string(make_err)])
		return false
	var complete: bool = true
	for sp: String in SPECIES:
		var recipe: Dictionary = _read_recipe(set_id, sp)
		if recipe.is_empty():
			complete = false
			continue
		_recipes[set_id + "/" + sp] = recipe
		for v: int in VARIANTS.size():
			var label: String = "%s/%s %s" % [set_id, sp, "A" if v == 0 else "B"]
			var svg: String = _compose(sp, recipe, VARIANTS[v], label)
			if svg.is_empty():
				complete = false
				break
			var img: Image = _render_base(svg, label)
			if img == null:
				complete = false
				break
			_bases["%s/%s/%d" % [set_id, sp, v]] = img
			if v == 0:
				_save_png(img, "%s%s/%s_base.png" % [OUTPUT_DIR, set_id, sp])
				_check_creature(set_id, sp, recipe, img)
	if not complete:
		_fail("%s: incomplete set, C9 needs all 11" % set_id)
		return false
	for v: int in VARIANTS.size():
		_check_chain(set_id, v)
	return true


func _read_recipe(set_id: String, sp: String) -> Dictionary:
	var path: String = "%s%s/%s.svg" % [SKIN_SRC, set_id, sp]
	var text: String = _read_text(path)
	if text.is_empty() or (_classic[sp] as String).is_empty():
		return {}
	var classic_hex: String = _attr(text, "data-classic-base").to_upper()
	var skin_hex: String = _attr(text, "data-skin-base").to_upper()
	var mix_text: String = _attr(text, "data-tint-mix")
	if _attr(text, "data-species") != sp or not Color.html_is_valid(classic_hex) \
			or not Color.html_is_valid(skin_hex) or not mix_text.is_valid_float():
		_fail("%s: bad root attributes (data-species, data-classic-base, data-skin-base, data-tint-mix)" % path)
		return {}
	if not (_classic[sp] as String).contains(classic_hex):
		_fail("%s: data-classic-base %s is not a colour of %s.svg" % [path, classic_hex, sp])
		return {}
	var recipe: Dictionary = {
		"path": path,
		"classic_base": Color(classic_hex),
		"skin_base": Color(skin_hex),
		"tint_mix": clampf(mix_text.to_float(), 0.0, 1.0),
		"defs": _between(text, "<defs>", "</defs>"),
		"under": _group_inner(text, "skin_under_shade"),
		"over": _group_inner(text, "skin_over_shade"),
	}
	if (recipe["under"] as String).strip_edges().is_empty() and (recipe["over"] as String).strip_edges().is_empty():
		_fail("%s: no skin_under_shade or skin_over_shade group" % path)
		return {}
	# Overlay colours come only from the base: the tint token (and white). Anything else would be a second colour.
	var overlay: String = (recipe["defs"] as String) + (recipe["under"] as String) + (recipe["over"] as String)
	for m: RegExMatch in _hex_re.search_all(overlay):
		var hex: String = m.get_string().to_upper()
		if hex != TINT_TOKEN and hex != "#FFFFFF":
			_fail("%s: overlay colour %s; use the tint token %s" % [path, hex, TINT_TOKEN])
			return {}
	return recipe


## The skin SVG text of one creature: Classic recoloured, overlay inserted. Empty on error.
func _compose(sp: String, recipe: Dictionary, hue_scale: float, label: String) -> String:
	var text: String = _recolour(_classic[sp], recipe, hue_scale)
	var tint: String = _hex(_tint(recipe, hue_scale))
	var defs: String = (recipe["defs"] as String).replace(TINT_TOKEN, tint)
	var under: String = (recipe["under"] as String).replace(TINT_TOKEN, tint)
	var over: String = (recipe["over"] as String).replace(TINT_TOKEN, tint)
	if not defs.strip_edges().is_empty():
		var defs_end: int = text.find("</defs>")
		if defs_end < 0:
			_fail("%s: Classic file has no </defs>" % label)
			return ""
		text = text.insert(defs_end, defs)
	var body: PackedInt32Array = _group_span(text, "body")
	if body.is_empty():
		_fail("%s: Classic file has no closed body group" % label)
		return ""
	# Insert at the later anchor (the outline) first, so the earlier anchor's index stays valid.
	if not over.strip_edges().is_empty():
		var key: int = text.rfind(OUTLINE_KEY, body[2])
		if key < body[1]:
			_fail("%s: no body outline (%s) in the body group" % [label, OUTLINE_KEY])
			return ""
		text = text.insert(text.rfind("<", key), over)
	if not under.strip_edges().is_empty():
		var ao: int = text.find('fill="url(#%s_ao)"' % sp, body[1])
		if ao < 0 or ao > body[2]:
			_fail("%s: no ambient-shade element (%s_ao) in the body group" % [label, sp])
			return ""
		text = text.insert(text.rfind("<", ao), under)
	return text


func _recolour(text: String, recipe: Dictionary, hue_scale: float) -> String:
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
	var out: String = ""
	var last: int = 0
	for m: RegExMatch in _hex_re.search_all(text):
		var hex: String = m.get_string().to_upper()
		var repl: String = hex
		if not keep.has(hex):
			if hex == classic_hex:
				repl = _hex(_variant_base(recipe, hue_scale))
			else:
				repl = _hex(_map(Color(hex), recipe, hue_scale))
		out += text.substr(last, m.get_start() - last) + repl
		last = m.get_end()
	out += text.substr(last)
	return out


## The HSV change Classic base -> skin base, applied to one colour (hue scaled by hue_scale).
func _map(c: Color, recipe: Dictionary, hue_scale: float) -> Color:
	var classic: Color = recipe["classic_base"]
	var skin: Color = recipe["skin_base"]
	var dh: float = _hue_delta(classic.h, skin.h) * hue_scale
	var rs: float = skin.s / maxf(classic.s, 0.0001)
	var rv: float = skin.v / maxf(classic.v, 0.0001)
	return Color.from_hsv(fposmod(c.h + dh, 1.0), clampf(c.s * rs, 0.0, 1.0), clampf(c.v * rv, 0.0, 1.0), 1.0)


func _variant_base(recipe: Dictionary, hue_scale: float) -> Color:
	if hue_scale == 1.0:
		return recipe["skin_base"]
	return _map(recipe["classic_base"], recipe, hue_scale)


func _tint(recipe: Dictionary, hue_scale: float) -> Color:
	return _variant_base(recipe, hue_scale).lerp(Color.WHITE, recipe["tint_mix"])


## Renders the base layer (details_back + body + details) of a composed creature SVG.
func _render_base(svg: String, label: String) -> Image:
	var img: Image = Image.new()
	var err: Error = img.load_svg_from_string(_isolate_groups(svg, BASE_GROUPS), 1.0)
	if err != OK:
		_fail("%s: base failed to rasterise (%s)" % [label, error_string(err)])
		return null
	if img.get_width() != CANVAS_SIZE or img.get_height() != CANVAS_SIZE:
		_fail("%s: base is %dx%d, expected %d" % [label, img.get_width(), img.get_height(), CANVAS_SIZE])
		return null
	if img.is_invisible():
		_fail("%s: base rendered fully transparent" % label)
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


## As export_creatures.gd: every top-level layer group hidden except `visible`.
func _isolate_groups(svg_text: String, visible: Array[String]) -> String:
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


# ---------------------------------------------------------------------------------------------- checks

func _check_creature(set_id: String, sp: String, recipe: Dictionary, img: Image) -> void:
	var classic: Color = recipe["classic_base"]
	var skin: Color = recipe["skin_base"]
	var dh: float = _hue_delta(classic.h, skin.h) * 360.0
	var dl: float = _lum(skin) - _lum(classic)
	var contrast: float = _contrast(skin, OUTLINE)
	var problems: PackedStringArray = []
	if absf(dh) > HUE_SHIFT_MAX:
		problems.append("C4 hue shift")
	if absf(dl) > LUM_SHIFT_MAX:
		problems.append("C4 luminance shift")
	if contrast < OUTLINE_CONTRAST_MIN:
		problems.append("C4 contrast to the outline")
	if classic.s < GREY_SAT_CLASSIC and skin.s > GREY_SAT_MAX:
		problems.append("C4 grey creature saturation")
	if _lum(skin) >= PEARL_LUM and skin.s < PEARL_SAT:
		problems.append("C7 near-white base")
	var pattern: String = "edge (no pattern)"
	if not (recipe["under"] as String).strip_edges().is_empty():
		var de: float = _delta_e(_tint(recipe, 1.0), skin)
		pattern = "pattern tint %s dE %.1f" % [_hex(_tint(recipe, 1.0)), de]
		if de > PATTERN_DE_MAX:
			problems.append("C6 pattern dE")
	var xor: float = _silhouette_xor(sp, img)
	if xor < 0.0 or xor > SILHOUETTE_XOR_MAX:
		problems.append("C1 silhouette")
	var reach: int = _reach_pixels(img)
	if reach > 0:
		problems.append("C2 reach")
	_lines.append("  %-10s base %s (Classic %s)  hue %+.1f  S %.2f->%.2f  V %.2f->%.2f  lum %.3f (%+.3f)  outline %.1f:1  %s  xor %.4f  beyond r190 %d  %s" % [
		sp, _hex(skin), _hex(classic), dh, classic.s, skin.s, classic.v, skin.v, _lum(skin), dl, contrast,
		pattern, xor, reach, "ok" if problems.is_empty() else "FAIL " + ", ".join(problems)])
	for p: String in problems:
		_fail("%s/%s: %s" % [set_id, sp, p])


## C5 for one variant of a set; failures count only for A (B is a review candidate).
func _check_chain(set_id: String, v: int) -> void:
	var classic: Array[Color] = []
	var skin: Array[Color] = []
	for sp: String in SPECIES:
		var recipe: Dictionary = _recipes[set_id + "/" + sp]
		classic.append(recipe["classic_base"])
		skin.append(_variant_base(recipe, VARIANTS[v]))
	var c_adj: float = _min_adjacent(classic)
	var c_pair: float = _min_pair(classic)
	var adj_thr: float = ADJ_DE_MIN if c_adj >= ADJ_DE_MIN else CALIBRATION * c_adj
	var pair_thr: float = PAIR_DE_MIN if c_pair >= PAIR_DE_MIN else CALIBRATION * c_pair
	var steps: PackedStringArray = []
	for i: int in SPECIES.size() - 1:
		steps.append("%s>%s %.1f" % [SPECIES[i], SPECIES[i + 1], _delta_e(skin[i], skin[i + 1])])
	var s_adj: float = _min_adjacent(skin)
	var s_pair: float = _min_pair(skin)
	var ok: bool = s_adj >= adj_thr and s_pair >= pair_thr
	_lines.append("  C5 %s: adjacent dE min %.1f (threshold %.1f; Classic min %.1f), all pairs min %.1f (threshold %.1f; Classic %.1f): %s" % [
		VARIANT_NAMES[v], s_adj, adj_thr, c_adj, s_pair, pair_thr, c_pair, "ok" if ok else ("FAIL" if v == 0 else "below")])
	_lines.append("     " + ", ".join(steps))
	var bases: PackedStringArray = []
	for i: int in SPECIES.size():
		bases.append("%s %s L*%.1f" % [SPECIES[i], _hex(skin[i]), _lab(skin[i]).x])
	_lines.append("     " + ", ".join(bases))
	if v == 0 and not ok:
		_fail("%s: C5 chain colour difference" % set_id)


func _min_adjacent(cols: Array[Color]) -> float:
	var m: float = INF
	for i: int in cols.size() - 1:
		m = minf(m, _delta_e(cols[i], cols[i + 1]))
	return m


func _min_pair(cols: Array[Color]) -> float:
	var m: float = INF
	for i: int in cols.size():
		for j: int in range(i + 1, cols.size()):
			m = minf(m, _delta_e(cols[i], cols[j]))
	return m


## Symmetric difference of the alpha masks (alpha > 127) against the Classic base PNG, over Classic's area.
func _silhouette_xor(sp: String, img: Image) -> float:
	var classic: Image = _layer(sp, "base")
	if classic == null:
		return -1.0
	var a: PackedByteArray = img.get_data()
	var b: PackedByteArray = classic.get_data()
	var area: int = 0
	var diff: int = 0
	for i: int in range(3, a.size(), 4):
		var in_a: bool = a[i] > 127
		var in_b: bool = b[i] > 127
		if in_b:
			area += 1
		if in_a != in_b:
			diff += 1
	return float(diff) / float(maxi(area, 1))


## Pixels with alpha > 8 whose centre lies beyond r 190 of the pivot (256, 256).
func _reach_pixels(img: Image) -> int:
	var data: PackedByteArray = img.get_data()
	var limit: float = REACH_MAX * REACH_MAX
	var count: int = 0
	for y: int in CANVAS_SIZE:
		var dy: float = float(y) + 0.5 - 256.0
		for x: int in CANVAS_SIZE:
			if data[(y * CANVAS_SIZE + x) * 4 + 3] > 8:
				var dx: float = float(x) + 0.5 - 256.0
				if dx * dx + dy * dy > limit:
					count += 1
	return count


# ---------------------------------------------------------------------------------------------- colour

func _hue_delta(from_h: float, to_h: float) -> float:
	return fposmod(to_h - from_h + 0.5, 1.0) - 0.5


func _lum(c: Color) -> float:
	var l: Color = c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


func _contrast(a: Color, b: Color) -> float:
	var la: float = _lum(a)
	var lb: float = _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## CIE L*a*b* (D65).
func _lab(c: Color) -> Vector3:
	var l: Color = c.srgb_to_linear()
	var x: float = (0.4124 * l.r + 0.3576 * l.g + 0.1805 * l.b) / 0.95047
	var y: float = 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
	var z: float = (0.0193 * l.r + 0.1192 * l.g + 0.9505 * l.b) / 1.08883
	var fx: float = _lab_f(x)
	var fy: float = _lab_f(y)
	var fz: float = _lab_f(z)
	return Vector3(116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


func _lab_f(t: float) -> float:
	return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0


## CIE76.
func _delta_e(a: Color, b: Color) -> float:
	return _lab(a).distance_to(_lab(b))


func _hex(c: Color) -> String:
	return "#" + c.to_html(false).to_upper()


# ---------------------------------------------------------------------------------------------- review

func _write_review(sets: PackedStringArray) -> void:
	_read_balance()
	if _radius.size() < SPECIES.size() + 3:
		_fail("review: data/balance.json radii missing")
		return
	var make_err: Error = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_review_dir))
	if make_err != OK:
		_fail("cannot create %s (%s)" % [_review_dir, error_string(make_err)])
		return
	var a_keys: PackedStringArray = ["classic"]
	var all_keys: PackedStringArray = ["classic"]
	for set_id: String in sets:
		a_keys.append(set_id + "|0")
		all_keys.append(set_id + "|0")
		all_keys.append(set_id + "|1")
	_sheet_ladder(a_keys)
	_sheet_small(all_keys)
	_sheet_closeup(all_keys)
	_sheet_pile(a_keys)


func _read_balance() -> void:
	var data: Variant = JSON.parse_string(_read_text(BALANCE_PATH))
	if not (data is Dictionary):
		return
	var root: Dictionary = data
	for entry: Variant in root.get("creatures", []):
		if entry is Dictionary:
			_radius[(entry as Dictionary).get("id", "")] = float((entry as Dictionary).get("radius", 0.0))
	var specials: Dictionary = root.get("specials", {})
	for name: String in ["buoy", "pearl", "jellyfish"]:
		_radius[name] = float(specials.get(name + "_radius", 0.0))
	_playfield = root.get("playfield", {})


## Pixels per pool unit and the pool frame at 1080 x 1920, as PoolLayout computes them.
func _layout() -> Dictionary:
	var pool_w: float = float(_playfield.get("pool_width", 100.0))
	var side: float = float(_playfield.get("pool_side_margin", 4.0))
	var floor_m: float = float(_playfield.get("pool_floor_margin", 6.0))
	var by_w: float = float(SCREEN.x) / (pool_w + 2.0 * side)
	var by_h: float = float(SCREEN.y) / (floor_m + float(_playfield.get("drop_height", 160.0))
		+ float(_playfield.get("pool_top_margin", 12.0)) + float(_playfield.get("hud_band_height", 12.0)))
	var ppu: float = minf(by_w, by_h)
	var floor_y: float = float(SCREEN.y) - floor_m * ppu
	return {
		"ppu": ppu,
		"left": (float(SCREEN.x) - pool_w * ppu) * 0.5,
		"right": (float(SCREEN.x) + pool_w * ppu) * 0.5,
		"floor": floor_y,
		"wall_top": floor_y - float(_playfield.get("pool_wall_height", 150.0)) * ppu,
		"limit": floor_y - float(_playfield.get("limit_line_height", 115.0)) * ppu,
		"drop": floor_y - float(_playfield.get("drop_height", 160.0)) * ppu,
	}


## Game-size ladder: one row per key on the water gradient, then the same rows in greyscale.
func _sheet_ladder(keys: PackedStringArray) -> void:
	var ppu: float = float(_layout()["ppu"])
	var diam: Array[float] = []
	var total: float = 0.0
	for sp: String in SPECIES:
		var d: float = 2.0 * float(_radius[sp]) * ppu
		diam.append(d)
		total += d
	var row_h: int = ceili(diam.back()) + 2 * PAD
	var w: int = ceili(total) + 2 * PAD
	var rows: int = keys.size() * 2
	var canvas: Image = Image.create(w, rows * row_h, false, Image.FORMAT_RGBA8)
	for r: int in rows:
		var top: int = r * row_h
		var key: String = keys[r % keys.size()]
		_gradient(canvas, Rect2i(0, top, w, row_h), WATER_TOP, WATER_BOTTOM)
		var x: float = float(PAD)
		var floor_y: float = float(top + row_h - PAD)
		for i: int in SPECIES.size():
			var d: float = diam[i]
			_put(canvas, _piece(key, SPECIES[i], _sprite(d)), Vector2(x + d * 0.5, floor_y - d * 0.5))
			x += d
		if r >= keys.size():
			_greyscale(canvas, Rect2i(0, top, w, row_h))
		if r > 0:
			canvas.fill_rect(Rect2i(0, top, w, RULE), OUTLINE)
	_save_png(canvas, _review_dir + "ladder_game_size.png")


## 64 px and 48 px collider ladders on the water top tone and the bottom tone.
func _sheet_small(keys: PackedStringArray) -> void:
	var sizes: Array[int] = [64, 48]
	var pitch: Array[int] = [96, 72]
	var row_h: int = 100
	var w: int = PAD + 11 * pitch[0] + PAD + 11 * pitch[1] + PAD
	var block_h: int = keys.size() * row_h + PAD
	var canvas: Image = Image.create(w, 2 * block_h, false, Image.FORMAT_RGBA8)
	for b: int in 2:
		var top: int = b * block_h
		canvas.fill_rect(Rect2i(0, top, w, block_h), WATER_TOP if b == 0 else WATER_BOTTOM)
		for r: int in keys.size():
			var cy: float = float(top + PAD / 2 + r * row_h + row_h / 2)
			var x0: int = PAD
			for s: int in sizes.size():
				for i: int in SPECIES.size():
					var cx: float = float(x0 + pitch[s] / 2 + i * pitch[s])
					_put(canvas, _piece(keys[r], SPECIES[i], _sprite(float(sizes[s]))), Vector2(cx, cy))
				x0 += 11 * pitch[s] + PAD
		if b > 0:
			canvas.fill_rect(Rect2i(0, top, w, RULE), OUTLINE)
	_save_png(canvas, _review_dir + "ladder_small.png")


## Every creature at a 192 px sprite: rows the species, columns the keys.
func _sheet_closeup(keys: PackedStringArray) -> void:
	var cell: int = 208
	var sprite: int = 192
	var w: int = keys.size() * cell + 2 * PAD
	var h: int = SPECIES.size() * cell + 2 * PAD
	var canvas: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	canvas.fill(WATER_TOP.lerp(WATER_BOTTOM, 0.5))
	for c: int in keys.size():
		for r: int in SPECIES.size():
			var centre: Vector2 = Vector2(PAD + c * cell + cell / 2, PAD + r * cell + cell / 2)
			_put(canvas, _piece(keys[c], SPECIES[r], sprite), centre)
	_save_png(canvas, _review_dir + "closeup_192.png")


## Mock pool at 1080 x 1920 per key, side by side.
func _sheet_pile(keys: PackedStringArray) -> void:
	var lay: Dictionary = _layout()
	var ppu: float = lay["ppu"]
	var left: float = lay["left"]
	var right: float = lay["right"]
	var floor_y: float = lay["floor"]
	var wall_top: float = lay["wall_top"]
	var limit: float = lay["limit"]
	var canvas: Image = Image.create(SCREEN.x * keys.size(), SCREEN.y, false, Image.FORMAT_RGBA8)
	for k: int in keys.size():
		var ox: int = k * SCREEN.x
		canvas.fill_rect(Rect2i(ox, 0, SCREEN.x, SCREEN.y), SAND)
		_gradient(canvas, Rect2i(ox + roundi(left), roundi(wall_top), roundi(right - left), roundi(floor_y - wall_top)),
			WATER_TOP, WATER_BOTTOM)
		var dash: int = 0
		while dash < roundi(right - left):
			canvas.fill_rect(Rect2i(ox + roundi(left) + dash, roundi(limit) - 3, 24, 6), LIMIT_RED)
			dash += 40
		for entry: Array in PILE:
			var sp: String = entry[0]
			var d: float = 2.0 * float(_radius[sp]) * ppu
			_put(canvas, _piece(keys[k], sp, _sprite(d)),
				Vector2(ox + left + float(entry[1]) * ppu, floor_y - float(entry[2]) * ppu))
		for entry: Array in PILE_SPECIALS:
			var name: String = entry[0]
			var d: float = 2.0 * float(_radius[name]) * ppu
			_put(canvas, _special(name, _sprite(d)),
				Vector2(ox + left + float(entry[1]) * ppu, floor_y - float(entry[2]) * ppu))
		var held: float = 2.0 * float(_radius["plankton"]) * ppu
		_put(canvas, _piece(keys[k], "plankton", _sprite(held)), Vector2(ox + SCREEN.x * 0.5, float(lay["drop"])))
		canvas.fill_rect(Rect2i(ox + roundi(left) - 6, roundi(wall_top), 6, roundi(floor_y - wall_top) + 6), OUTLINE)
		canvas.fill_rect(Rect2i(ox + roundi(right), roundi(wall_top), 6, roundi(floor_y - wall_top) + 6), OUTLINE)
		canvas.fill_rect(Rect2i(ox + roundi(left) - 6, roundi(floor_y), roundi(right - left) + 12, 6), OUTLINE)
		if k > 0:
			canvas.fill_rect(Rect2i(ox, 0, RULE, SCREEN.y), OUTLINE)
	_save_png(canvas, _review_dir + "pile_1080x1920.png")


## Sprite side in px for a collider diameter in px.
func _sprite(collider_px: float) -> int:
	return maxi(1, roundi(float(CANVAS_SIZE) * collider_px / COLLIDER_UNITS))


## A whole piece as the engine draws it: bubble_back, base (Classic or skin), bubble_front, open eyes.
func _piece(key: String, sp: String, size: int) -> Image:
	var cache_key: String = "%s/%s/%d" % [key, sp, size]
	if _pieces.has(cache_key):
		return _pieces[cache_key]
	var base: Image = null
	if key == "classic":
		base = _layer(sp, "base")
	else:
		var parts: PackedStringArray = key.split("|")
		base = _bases.get("%s/%s/%s" % [parts[0], sp, parts[1]], null)
	var back: Image = _layer(sp, "bubble_back")
	if base == null or back == null:
		_fail("review: missing layers for %s %s" % [key, sp])
		return Image.create(size, size, false, Image.FORMAT_RGBA8)
	var img: Image = back.duplicate() as Image
	for part: Variant in [base, _layer(sp, "bubble_front"), _layer(sp, "eyes_open")]:
		if part is Image:
			img.blend_rect(part, Rect2i(0, 0, CANVAS_SIZE, CANVAS_SIZE), Vector2i.ZERO)
	img.fix_alpha_edges()
	if size != CANVAS_SIZE:
		img.resize(size, size, Image.INTERPOLATE_LANCZOS)
	_pieces[cache_key] = img
	return img


func _special(name: String, size: int) -> Image:
	var img: Image = Image.new()
	var err: Error = img.load_svg_from_string(_read_text(SPECIALS_DIR + name + ".svg"), 1.0)
	if err != OK:
		_fail("review: special %s failed to rasterise (%s)" % [name, error_string(err)])
		return Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	img.fix_alpha_edges()
	img.resize(size, size, Image.INTERPOLATE_LANCZOS)
	return img


## A Classic PNG layer, cached.
func _layer(sp: String, layer: String) -> Image:
	var key: String = sp + "/" + layer
	if _layers.has(key):
		return _layers[key]
	var path: String = "%s%s_%s.png" % [CLASSIC_PNG, sp, layer]
	var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty() or img.get_width() != CANVAS_SIZE or img.get_height() != CANVAS_SIZE:
		_fail("cannot read %s as a %d px layer" % [path, CANVAS_SIZE])
		_layers[key] = null
		return null
	img.convert(Image.FORMAT_RGBA8)
	_layers[key] = img
	return img


func _put(canvas: Image, img: Image, centre: Vector2) -> void:
	var at: Vector2i = Vector2i(roundi(centre.x - img.get_width() * 0.5), roundi(centre.y - img.get_height() * 0.5))
	canvas.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at)


func _gradient(canvas: Image, rect: Rect2i, top: Color, bottom: Color) -> void:
	for row: int in rect.size.y:
		var t: float = float(row) / float(maxi(rect.size.y - 1, 1))
		canvas.fill_rect(Rect2i(rect.position.x, rect.position.y + row, rect.size.x, 1), top.lerp(bottom, t))


## Rec. 601 luma, in place, over `rect`.
func _greyscale(img: Image, rect: Rect2i) -> void:
	var w: int = img.get_width()
	var data: PackedByteArray = img.get_data()
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			var i: int = (y * w + x) * 4
			var l: int = (int(data[i]) * 299 + int(data[i + 1]) * 587 + int(data[i + 2]) * 114) / 1000
			data[i] = l
			data[i + 1] = l
			data[i + 2] = l
	img.set_data(w, img.get_height(), false, Image.FORMAT_RGBA8, data)


# ---------------------------------------------------------------------------------------------- text and files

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


## [open tag start, open tag end (after ">"), close tag start, close tag end] of `<g id="group_id"`, matching
## nested groups; empty when missing or unclosed.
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


func _read_text(path: String) -> String:
	var t: String = FileAccess.get_file_as_string(path)
	if t.is_empty():
		_fail("cannot read %s" % path)
	return t


func _save_png(img: Image, path: String) -> void:
	var abs_path: String = ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	var err: Error = img.save_png(abs_path)
	if err != OK:
		_fail("cannot write %s (%s)" % [path, error_string(err)])


func _write_report() -> void:
	var path: String = _review_dir + "preflight.txt"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_review_dir))
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_fail("cannot write %s" % path)
		return
	file.store_string("\n".join(_lines) + "\nerrors: %d\n" % _errors)
	file.close()


func _fail(message: String) -> void:
	push_error("export_skins: " + message)
	_lines.append("ERROR " + message)
	_errors += 1
