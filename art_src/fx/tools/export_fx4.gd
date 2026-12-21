extends SceneTree
## Phase 4 Track B effect textures (SOU-243): task-local exporter, review renderer and preflight. An artwork
## production script (game-artist, kind 3), started from art_src/skins_fx/tools/export_fx.gd (SOU-221). It is
## deterministic: no random numbers, no network, no clock. Pilot run: fx_bubble and fx_burst_ring (parts 2 and 6 of
## docs/design/phase4-revamp/phase4-effects.md); the later textures of part 13 are added to TEXTURES as they come.
## It reads only:
##   - res://art_src/fx/*.svg and res://art_src/fx/candidates/*.svg (the sources and the B candidates);
##   - the water of the Classic pool and of the two pool themes: res://art_src/pool_bg/standard/water.svg,
##     res://assets/pool_bg/themes/pt_twilight_reef/water.svg, res://assets/pool_bg/themes/pt_emerald_cove/water.svg;
##   - the Classic creature PNGs in res://assets/creatures/ (the merged piece in the stills);
##   - res://data/balance.json (radii, px per unit, the particle caps, Classic's numbers).
## It writes only into res://assets/fx/, res://assets/skins/fx/ (run 2) and res://art_src/review/SOU-phase4-fx/. The game never loads it (art_src/
## has a .gdignore). It does not integrate the textures: the engine side (effects.gd, the pooling, the strip tool's
## new modes) is gameplay-programmer's (part 14).
##
## Run from the repository root, then import (the permission layer does not allow `godot --script` for game-artist,
## so the Board runs it):
##   godot --headless --path . --script res://art_src/fx/tools/export_fx4.gd
##   godot --headless --path . --import
##
## Writes:
##   assets/fx/<name>.png (+ a .import sidecar when none exists yet: filter on, mipmaps off, as the Phase 2 art)
##       the textures of part 13, each at its own canvas (at most 128 x 128), alpha at most 0.9, the shape filling
##       at least 85 % of the longer side; the folder at most 1 MB
##   art_src/review/SOU-phase4-fx/fx4_bubble_sizes_top.png, fx4_bubble_sizes_floor.png
##       THE BUBBLE REVIEW SHEET. Rows: fx_bubble (A), then candidate B. Left: the texture at 1:1 and at 2x on grey.
##       Then three water panels, left to right Classic, Twilight Reef, Emerald Cove; in each panel today's
##       procedural bubble at its game sizes (12 px plankton merge, 25 clownfish, 38 blue whale; modulate alpha
##       0.8), a gap, then the texture at the new sizes (18 plankton with the floor, 25, 38; modulate 1.0), a gap,
##       then the small uses (12 sink, 16 trail, 20 foam, 36 whale foam). "top" is the water just under the
##       surface (the palest), "floor" the water near the floor (the darkest)
##   art_src/review/SOU-phase4-fx/fx4_ring_sizes.png
##       Rows: fx_burst_ring (A), then candidate B. Left: 1:1 on grey. Then the three waters (mid-depth): the ring at
##       a plankton merge at 1.8 r, 2.4 r and 3.0 r (alpha 0.7, 0.35, 0.1: the growth of part 2 at t 0, about 0.1
##       and 0.25 s), then at a clownfish merge at 1.8 r and 3.0 r
##   art_src/review/SOU-phase4-fx/fx4_merge_still_t0.png, fx4_merge_still_t015.png
##       Illustrative stills, not the engine's strip (that is tools/render_fx_strip.gd, B11): rows plankton,
##       clownfish, blue whale; columns the three waters. The merged piece, the burst ring under 12 bubbles on
##       Classic's ring at the part 2 numbers (box max(18, 32 x clamp(r / 120, 0.35, 1.2)), ease-out travel 108 px,
##       rise 40 %, linear fade from 1.0, shrink to 0.4 over 0.6 s; the ring 1.8 r to 3.0 r ease-out over 0.25 s,
##       alpha 0.7 to 0), at t = 0 and at t = 0.15 s
##   art_src/review/SOU-phase4-fx/fx4_candidates.png
##       one row per texture: A and B at 1:1 on grey, then both at the read size (the bubble at 18 px; the ring at
##       a plankton merge's 1.8 r) on each of the three waters (top)
##   art_src/review/SOU-phase4-fx/fx4_before_after.png
##       today's procedural bubble (32 px, at 2x nearest) beside fx_bubble at 2x on grey, then on the Classic water:
##       today at 12, 25, 38 px (alpha 0.8) and fx_bubble at 18, 25, 38 px
##   Run 2 (after the Board's pilot render, no findings): fx_droplet and fx_mote join TEXTURES; the eight skin
##   effect textures of part 3 are redrawn and exported here too (they read art_src/skins_fx/<id>/*.svg,
##   art_src/review/SOU-phase4-fx/before/*.svg (the SOU-221 sources) and data/skins.json (tints, sizes)):
##   assets/skins/fx/<id>/<file>.png (their SOU-221 .import sidecars are kept)
##   art_src/review/SOU-phase4-fx/fx4_droplet_mote_sizes.png
##       the droplet (A, B) at 24 / 32 / 40 px and the mote, today's two circles beside fx_mote, on the bloom wash
##   art_src/review/SOU-phase4-fx/fx4_skins_before_after.png
##       each skin texture, SOU-221 beside the redraw, at its read size in every tint on the three waters
##   art_src/review/SOU-phase4-fx/fx4_skins_family.png
##       the eight new skin textures beside each other on the three waters
##   art_src/review/SOU-phase4-fx/preflight.txt
##       the measured numbers
## Exit code 1 on any read or write error or failed check. The images are written first.

const SRC: String = "res://art_src/fx/"
const CANDIDATES: String = "res://art_src/fx/candidates/"
const OUT: String = "res://assets/fx/"
const REVIEW: String = "res://art_src/review/SOU-phase4-fx/"
const BALANCE: String = "res://data/balance.json"
const CREATURES: String = "res://assets/creatures/"
## The three waters of the review sheets, in column order.
const WATER_NAMES: Array[String] = ["Classic", "Twilight Reef", "Emerald Cove"]
const WATER_FILES: Array[String] = [
	"res://art_src/pool_bg/standard/water.svg",
	"res://assets/pool_bg/themes/pt_twilight_reef/water.svg",
	"res://assets/pool_bg/themes/pt_emerald_cove/water.svg",
]
## Crop rows of the 1000 x 1500 water: just under the surface (palest), mid-depth, and near the floor (darkest).
const WATER_TOP_Y: int = 40
const WATER_MID_Y: int = 600
const WATER_FLOOR_Y: int = 1320

## The textures of part 13 exported by this run, in sheet order: name -> {canvas, candidate (B, art_src/fx/candidates/),
## fill_min (share of the longer side the painted box must reach; part 1.1 says 85 %, the bubble's spec 90 %)}.
const TEXTURES: Dictionary = {
	"fx_bubble": {"canvas": 64, "candidate": "fx4_bubble_b_heavy", "fill_min": 0.90},
	"fx_burst_ring": {"canvas": 128, "candidate": "fx4_ring_b_double", "fill_min": 0.85},
	"fx_droplet": {"canvas": 64, "candidate": "fx4_droplet_b_streak", "fill_min": 0.85},
	"fx_mote": {"canvas": 32, "candidate": "", "fill_min": 0.85},
}
const ORDER: Array[String] = ["fx_bubble", "fx_burst_ring", "fx_droplet", "fx_mote"]
## Run 2: the eight skin effect textures of part 3, redrawn. Source art_src/skins_fx/<id>/<file>.svg, export
## assets/skins/fx/<id>/<file>.png (their .import sidecars exist since SOU-221 and are kept), the SOU-221 sources
## for the before/after in art_src/review/SOU-phase4-fx/before/<file>.svg. Tints and sizes are read from
## data/skins.json (the profiles are not changed).
const SKINS_SRC: String = "res://art_src/skins_fx/"
const SKINS_OUT: String = "res://assets/skins/fx/"
const SKINS_DATA: String = "res://data/skins.json"
const BEFORE: String = "res://art_src/review/SOU-phase4-fx/before/"
const SKIN_ORDER: Array[Array] = [
	["fx_sparkle_burst", "sparkle_star"], ["fx_sparkle_burst", "sparkle_twinkle"],
	["fx_confetti_pop", "confetti_square"], ["fx_confetti_pop", "confetti_squiggle"],
	["fx_pearl_shimmer", "pearl_bead"], ["fx_pearl_shimmer", "pearl_pair"],
	["fx_tide_ribbons", "ribbon_curl"], ["fx_tide_ribbons", "ribbon_wave"],
]
## SOU-221's read sizes (art_src/skins_fx/README.md 2): the size each effect must read as its object at.
const SKIN_READ_PX: Dictionary = {"fx_sparkle_burst": 36, "fx_confetti_pop": 28, "fx_pearl_shimmer": 30, "fx_tide_ribbons": 48}
const SKIN_CANVAS: int = 128
const SKIN_FILL_MIN: float = 0.85
const SKIN_MARGIN_MIN: int = 2
const SKIN_FOLDER_BYTES_MAX: int = 209715
## White and greys only (a tint is a multiply): a pixel of alpha 0.5 or more may differ by at most this per channel.
const GREY_TOLERANCE: float = 2.5 / 255.0
## Part 8.1: the droplets' box; part 8.2: the mote (BloomView: core radius 3.5 to 7 px, halo 2 x, so a 14 to 28 px
## rect), MOTE_COLOUR, MOTE_ALPHA and the halo's GLOW_COLOUR at 0.25 as today's two draw_circle calls.
const DROPLET_SIZES: Array[int] = [24, 32, 40]
const MOTE_RADII: Array[float] = [3.5, 5.0, 7.0]
const MOTE_COLOUR: Color = Color("#FFF6B0")
const MOTE_ALPHA: float = 0.85
const GLOW_COLOUR: Color = Color("#D8F06A")
## Part 1.1 limits (also data/balance.json skin_particle_texture_max_px and skin_particle_alpha_max, read below).
const TEX_MAX_PX: int = 128
const ALPHA_MAX: float = 0.9
const FOLDER_BYTES_MAX: int = 1048576
## A transparent margin on every side (bilinear filtering never clips the edge; fix_alpha_border is on).
const MARGIN_MIN: int = 1
## Part 1.2 / B6: colours a texture pixel must never equal.
const FORBIDDEN: Dictionary = {
	"limit red #FF5C5C": Color("#FF5C5C"),
	"bloom wash #D8F06A": Color("#D8F06A"),
	"bloom gold #FFD35C": Color("#FFD35C"),
	"navy outline #2B2D42": Color("#2B2D42"),
}
const FORBIDDEN_DE: float = 3.0

## Classic's splash today (scripts/game/effects.gd): a 32 px procedural bubble at modulate alpha 0.8, drawn at
## 32 x clamp(r / 120, 0.35, 1.2). Part 2: the new box is max(18, the same), modulate 1.0.
const CLASSIC_TEX: int = 32
const CLASSIC_ALPHA_TODAY: float = 0.8
const CLASSIC_SCALE_RADIUS: float = 120.0
const CLASSIC_SCALE_MIN: float = 0.35
const CLASSIC_SCALE_MAX: float = 1.2
const CLASSIC_DRAWN_MIN_PX: int = 18
const CLASSIC_RISE: float = 0.4
const CLASSIC_SHRINK: float = 0.4
## The burst ring (part 2): diameter 1.8 r to 3.0 r over 0.25 s ease-out, alpha 0.7 to 0, drawn under the bubbles.
## The ring's centre-line diameter is RING_CANVAS_DIAMETER px on its 128 px canvas.
const RING_FROM: float = 1.8
const RING_TO: float = 3.0
const RING_SECONDS: float = 0.25
const RING_ALPHA: float = 0.7
const RING_CANVAS_DIAMETER: float = 100.0
## The other uses of fx_bubble (parts 9, 12, 5.3, 6): the sink's 12 to 20, the trail's 10 to 16, the sweep foam's
## 16 to 28, the whale foam's 20 to 36.
const SMALL_USES: Array[int] = [12, 16, 20, 36]
const SMALL_USE_NAMES: Array[String] = ["sink 12", "trail 16", "foam 20", "whale foam 36"]
## The merges of the stills and the sheets.
const STILL_SPECIES: Array[String] = ["plankton", "clownfish", "blue_whale"]
const STILL_PANEL: Array[int] = [300, 440, 900]
const STILL_TIMES: Array[float] = [0.0, 0.15]
const STILL_FILES: Array[String] = ["fx4_merge_still_t0.png", "fx4_merge_still_t015.png"]

const GREY_PANEL: Color = Color("#7A8A99")
const SHEET_BG: Color = Color("#FBEFD5")

var _errors: int = 0
var _fails: int = 0
var _written: int = 0
var _report: PackedStringArray = []
var _balance: Variant = null
var _count: int = 12
var _lifetime: float = 0.6
var _speed: float = 18.0
var _px_per_unit: float = 10.0
var _tex_max: int = 128
var _alpha_max: float = 0.9
var _waters: Array[Image] = []
var _today: Image = null
## data/skins.json merge_effect items by id: {"tints": Array[Color], "size_px": [min, max]}.
var _skin_items: Dictionary = {}


func _initialize() -> void:
	for dir: String in [REVIEW, OUT]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	if not _load_data():
		_finish()
		return
	for path: String in WATER_FILES:
		_waters.append(_svg(path, 1.0))
	_today = _classic_bubble_today()
	_report.append("Phase 4 Track B effect textures preflight, SOU-243 (pilot: fx_bubble, fx_burst_ring; run 2: fx_droplet, fx_mote, the eight skin effect textures). Numbers read from data/balance.json: merge_particles %d, merge_particle_lifetime %.2f s, merge_particle_speed %.0f, %.1f px per unit; skin_particle_alpha_max %.2f; skin_particle_texture_max_px %d." % [_count, _lifetime, _speed, _px_per_unit, _alpha_max, _tex_max])
	_report.append("Game sizes of fx_bubble (part 2): plankton %d px, shrimp %d, clownfish %d, blue whale %d (today: %d, %d, %d, %d)." % [
		_new_px("plankton"), _new_px("shrimp"), _new_px("clownfish"), _new_px("blue_whale"),
		_today_px("plankton"), _today_px("shrimp"), _today_px("clownfish"), _today_px("blue_whale")])
	_report.append("Burst ring diameters (1.8 r to 3.0 r): plankton %.0f to %.0f px, clownfish %.0f to %.0f, blue whale %.0f to %.0f (sprite side = diameter x %.2f)." % [
		RING_FROM * _radius_px("plankton"), RING_TO * _radius_px("plankton"), RING_FROM * _radius_px("clownfish"),
		RING_TO * _radius_px("clownfish"), RING_FROM * _radius_px("blue_whale"), RING_TO * _radius_px("blue_whale"),
		128.0 / RING_CANVAS_DIAMETER])
	_report.append("")
	var textures: Dictionary = _export_textures()
	_check_folder()
	_bubble_sizes_sheet(textures, WATER_TOP_Y, REVIEW + "fx4_bubble_sizes_top.png")
	_bubble_sizes_sheet(textures, WATER_FLOOR_Y, REVIEW + "fx4_bubble_sizes_floor.png")
	_ring_sizes_sheet(textures)
	for i: int in STILL_TIMES.size():
		_merge_still(textures, STILL_TIMES[i], REVIEW + STILL_FILES[i])
	_candidates_sheet(textures)
	_before_after_sheet(textures)
	_droplet_mote_sheet(textures)
	_report.append("")
	var skins: Dictionary = _export_skins()
	_skins_before_after_sheet(skins)
	_skins_family_sheet(skins)
	_finish()


func _finish() -> void:
	_report.append("")
	_report.append("RESULT: %d failed check(s), %d error(s), %d PNG written" % [_fails, _errors, _written])
	var f: FileAccess = FileAccess.open(REVIEW + "preflight.txt", FileAccess.WRITE)
	if f == null:
		_error("cannot write preflight.txt")
	else:
		f.store_string("\n".join(_report) + "\n")
		f.close()
	print("\n".join(_report))
	quit(1 if _errors > 0 or _fails > 0 else 0)


# ------------------------------------------------------------------------------------------------ data

func _load_data() -> bool:
	_balance = JSON.parse_string(FileAccess.get_file_as_string(BALANCE))
	if typeof(_balance) != TYPE_DICTIONARY:
		_error("cannot parse %s" % BALANCE)
		return false
	_count = int(_number("merge_particles"))
	_lifetime = _number("merge_particle_lifetime")
	_speed = _number("merge_particle_speed")
	_tex_max = int(_number("skin_particle_texture_max_px"))
	_alpha_max = _number("skin_particle_alpha_max")
	var width: float = _number("pool_width")
	var margin: float = _number("pool_side_margin")
	_px_per_unit = 1080.0 / (width + 2.0 * margin)
	var skins: Variant = JSON.parse_string(FileAccess.get_file_as_string(SKINS_DATA))
	var items: Variant = _find(skins, "items") if typeof(skins) == TYPE_DICTIONARY else null
	if typeof(items) != TYPE_ARRAY:
		_error("cannot read the items of %s" % SKINS_DATA)
		return false
	for item: Variant in items:
		if typeof(item) != TYPE_DICTIONARY or str(item.get("category", "")) != "merge_effect":
			continue
		var tints: Array[Color] = []
		for hex: Variant in item.get("tints", []):
			tints.append(Color(str(hex)))
		var fx: Dictionary = item.get("fx", {}) if typeof(item.get("fx")) == TYPE_DICTIONARY else {}
		var sizes: Array = fx.get("size_px", [32, 32])
		_skin_items[str(item["id"])] = {"tints": tints, "size_px": [int(sizes[0]), int(sizes[sizes.size() - 1])]}
	for pair: Array in SKIN_ORDER:
		if not _skin_items.has(pair[0]):
			_error("%s has no merge_effect '%s'" % [SKINS_DATA, pair[0]])
	return _errors == 0


## The first value stored under `key` anywhere in balance.json (the loader flattens the groups the same way).
func _number(key: String) -> float:
	var found: Variant = _find(_balance, key)
	if typeof(found) != TYPE_INT and typeof(found) != TYPE_FLOAT:
		_error("balance.json has no number '%s'" % key)
		return 0.0
	return float(found)


func _find(node: Variant, key: String) -> Variant:
	if typeof(node) == TYPE_DICTIONARY:
		var d: Dictionary = node
		if d.has(key):
			return d[key]
		for k: Variant in d.keys():
			var inner: Variant = _find(d[k], key)
			if inner != null:
				return inner
	elif typeof(node) == TYPE_ARRAY:
		for v: Variant in node:
			var inner: Variant = _find(v, key)
			if inner != null:
				return inner
	return null


## A creature's collider radius in px at the 1080 base (balance.json creatures).
func _radius_px(species: String) -> float:
	var list: Variant = _find(_balance, "creatures")
	if typeof(list) == TYPE_ARRAY:
		for c: Variant in list:
			if typeof(c) == TYPE_DICTIONARY and str(c.get("id", "")) == species:
				return float(c["radius"]) * _px_per_unit
	_error("balance.json has no creature '%s'" % species)
	return 90.0


## Classic's scale factor for a merge of `species` (effects.gd): clamp(r / 120, 0.35, 1.2).
func _classic_scale(species: String) -> float:
	return clampf(_radius_px(species) / CLASSIC_SCALE_RADIUS, CLASSIC_SCALE_MIN, CLASSIC_SCALE_MAX)


## Today's bubble box: 32 x the scale.
func _today_px(species: String) -> int:
	return int(round(float(CLASSIC_TEX) * _classic_scale(species)))


## Part 2's bubble box: max(18, 32 x the scale).
func _new_px(species: String) -> int:
	return maxi(CLASSIC_DRAWN_MIN_PX, _today_px(species))


# -------------------------------------------------------------------------------------------- textures

## Renders every texture to assets/fx/<name>.png, writes its .import when missing and checks it; renders the B
## candidates (never written to assets/). Returns { "<name>": Image, "<name>_b": Image }.
func _export_textures() -> Dictionary:
	var out: Dictionary = {}
	for name: String in ORDER:
		var spec: Dictionary = TEXTURES[name]
		var img: Image = _svg(SRC + name + ".svg", 1.0)
		_check_texture(name, img, int(spec["canvas"]), float(spec["fill_min"]), true)
		_save(img, OUT + name + ".png")
		_write_import(OUT + name + ".png")
		out[name] = img
		if str(spec["candidate"]) != "":
			var cand: Image = _svg(CANDIDATES + str(spec["candidate"]) + ".svg", 1.0)
			_check_texture("candidate " + str(spec["candidate"]), cand, int(spec["canvas"]), float(spec["fill_min"]), false)
			out[name + "_b"] = cand
		_report.append("")
	return out


## Run 2: renders the eight skin textures to assets/skins/fx/<id>/<file>.png and checks them (part 3 and 1.1: 128,
## alpha cap, fill 85 %, margin 2, white and greys only, no forbidden colour), the per-effect folder budget, and the
## SOU-221 sources (INFO). Returns { "<file>": Image, "<file>_before": Image }.
func _export_skins() -> Dictionary:
	var out: Dictionary = {}
	var folders: PackedStringArray = []
	for pair: Array in SKIN_ORDER:
		var id: String = pair[0]
		var file: String = pair[1]
		var img: Image = _svg(SKINS_SRC + id + "/" + file + ".svg", 1.0)
		_check_skin_texture(id + "/" + file, img, true)
		_save(img, SKINS_OUT + id + "/" + file + ".png")
		_write_import(SKINS_OUT + id + "/" + file + ".png")
		out[file] = img
		var before: Image = _svg(BEFORE + file + ".svg", 1.0)
		_check_skin_texture("before (SOU-221) " + file, before, false)
		out[file + "_before"] = before
		if not folders.has(id):
			folders.append(id)
	for id: String in folders:
		var bytes: int = 0
		for file_name: String in DirAccess.get_files_at(SKINS_OUT + id + "/"):
			var f: FileAccess = FileAccess.open(SKINS_OUT + id + "/" + file_name, FileAccess.READ)
			if f != null:
				bytes += f.get_length()
				f.close()
		_verdict(bytes <= SKIN_FOLDER_BYTES_MAX, "assets/skins/fx/%s/: %.1f KB on disk (budget %d KB, m6 13.1 item 4)" % [id, bytes / 1024.0, SKIN_FOLDER_BYTES_MAX / 1024])
	_report.append("NOTE the S17 to S19 run of tools/check_skin.gd is the authority on the skin textures' peak drawn area (part 3, B4); its output is pasted beside this preflight.")
	_report.append("")
	return out


func _check_skin_texture(label: String, img: Image, counts: bool) -> void:
	var m: Dictionary = _measure(img)
	var used: Rect2i = m["used"]
	var w: int = img.get_width()
	var h: int = img.get_height()
	var margin: int = mini(mini(used.position.x, used.position.y), mini(w - used.end.x, h - used.end.y))
	var box_share: float = float(maxi(used.size.x, used.size.y)) / float(maxi(w, 1))
	var not_grey: int = 0
	var light_sum: float = 0.0
	var light_n: int = 0
	for py: int in h:
		for px: int in w:
			var c: Color = img.get_pixel(px, py)
			if c.a < 0.5:
				continue
			if maxf(absf(c.r - c.g), maxf(absf(c.g - c.b), absf(c.r - c.b))) > GREY_TOLERANCE:
				not_grey += 1
			# The body's lightness, the edge (#6B6B6B, value 0.42) left out: a tint is a multiply.
			if c.r > 0.5:
				light_sum += c.r
				light_n += 1
	var forbidden: PackedStringArray = m["forbidden"]
	var text: String = "%s: %d x %d, painted %s, max alpha %.3f, %d px with alpha (drawn-area share %.3f), margin %d px (min %d), box long side %.0f %% (min %.0f %%), non-grey px %d, body mean value %.3f, forbidden colours: %s" % [
		label, w, h, str(used), float(m["max_alpha"]), int(m["footprint"]), float(m["coverage"]) / float(w * h),
		margin, SKIN_MARGIN_MIN, 100.0 * box_share, 100.0 * SKIN_FILL_MIN, not_grey,
		light_sum / float(maxi(light_n, 1)), "none" if forbidden.is_empty() else ", ".join(forbidden)]
	if not counts:
		_report.append("INFO " + text)
		return
	var ok: bool = w == SKIN_CANVAS and h == SKIN_CANVAS and w <= _tex_max
	ok = ok and float(m["max_alpha"]) <= minf(ALPHA_MAX, _alpha_max) + 0.5 / 255.0
	ok = ok and margin >= SKIN_MARGIN_MIN and box_share >= SKIN_FILL_MIN
	ok = ok and not_grey == 0 and forbidden.is_empty()
	_verdict(ok, text)


func _write_import(png_path: String) -> void:
	var path: String = png_path + ".import"
	if FileAccess.file_exists(path):
		return
	var lines: PackedStringArray = PackedStringArray([
		"[remap]", "", 'importer="texture"', 'type="CompressedTexture2D"', "", "[deps]", "",
		'source_file="%s"' % png_path, "", "[params]", "",
		"compress/mode=0", "compress/high_quality=false", "compress/lossy_quality=0.7", "compress/uastc_level=0",
		"compress/rdo_quality_loss=0.0", "compress/hdr_compression=1", "compress/normal_map=0",
		"compress/channel_pack=0", "mipmaps/generate=false", "mipmaps/limit=-1",
		"roughness/mode=0", 'roughness/src_normal=""', "process/channel_remap/red=0",
		"process/channel_remap/green=1", "process/channel_remap/blue=2", "process/channel_remap/alpha=3",
		"process/fix_alpha_border=true", "process/premult_alpha=false", "process/normal_map_invert_y=false",
		"process/hdr_as_srgb=false", "process/hdr_clamp_exposure=false", "process/size_limit=0",
		"detect_3d/compress_to=1", "",
	])
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		_error("cannot write " + path)
		return
	f.store_string("\n".join(lines))
	f.close()
	_report.append("WROTE %s (filter on, mipmaps off; `godot --headless --path . --import` fills in the uid)" % path)


func _measure(img: Image) -> Dictionary:
	var footprint: int = 0
	var coverage: float = 0.0
	var max_a: float = 0.0
	var forbidden: PackedStringArray = []
	for py: int in img.get_height():
		for px: int in img.get_width():
			var c: Color = img.get_pixel(px, py)
			if c.a > 0.02:
				footprint += 1
				if c.a >= 0.5:
					for label: String in FORBIDDEN.keys():
						if not forbidden.has(label) and _de(Color(c, 1.0), FORBIDDEN[label]) <= FORBIDDEN_DE:
							forbidden.append(label)
			coverage += c.a
			max_a = maxf(max_a, c.a)
	return {"footprint": footprint, "coverage": coverage, "max_alpha": max_a, "forbidden": forbidden, "used": img.get_used_rect()}


func _check_texture(label: String, img: Image, canvas: int, fill_min: float, counts: bool) -> void:
	var m: Dictionary = _measure(img)
	var used: Rect2i = m["used"]
	var w: int = img.get_width()
	var h: int = img.get_height()
	var margin: int = mini(mini(used.position.x, used.position.y), mini(w - used.end.x, h - used.end.y))
	var box_share: float = float(maxi(used.size.x, used.size.y)) / float(maxi(w, 1))
	var forbidden: PackedStringArray = m["forbidden"]
	var lines: PackedStringArray = [
		"%s: %d x %d (expected %d, at most %d), painted %s, max alpha %.3f (cap %.2f), %d px with alpha, forbidden colours: %s" % [
			label, w, h, canvas, mini(TEX_MAX_PX, _tex_max), str(used), float(m["max_alpha"]), _alpha_max,
			int(m["footprint"]), "none" if forbidden.is_empty() else ", ".join(forbidden)],
		"    margin %d px (min %d); box long side %.0f %% of the canvas (min %.0f %%)" % [margin, MARGIN_MIN, 100.0 * box_share, 100.0 * fill_min],
	]
	if not counts:
		_report.append("INFO " + "\n".join(lines))
		return
	var ok: bool = w == canvas and h == canvas and w <= TEX_MAX_PX and w <= _tex_max
	ok = ok and float(m["max_alpha"]) <= minf(ALPHA_MAX, _alpha_max) + 0.5 / 255.0
	ok = ok and margin >= MARGIN_MIN
	ok = ok and box_share >= fill_min
	ok = ok and forbidden.is_empty()
	_verdict(ok, "\n".join(lines))


## The folder budget (part 1.1): assets/fx/ at most 1 MB, PNGs only counted with their sidecars.
func _check_folder() -> void:
	var bytes: int = 0
	var files: PackedStringArray = []
	for file_name: String in DirAccess.get_files_at(OUT):
		var f: FileAccess = FileAccess.open(OUT + file_name, FileAccess.READ)
		if f == null:
			continue
		bytes += f.get_length()
		f.close()
		files.append(file_name)
	files.sort()
	_verdict(bytes <= FOLDER_BYTES_MAX, "assets/fx/: %d file(s) (%s), %.1f KB on disk (budget %d KB, part 1.1)" % [
		files.size(), ", ".join(files), bytes / 1024.0, FOLDER_BYTES_MAX / 1024])
	_report.append("Review waters, left to right: %s (rows %d top, %d mid, %d floor, of the 1000 x 1500 water)" % [
		", ".join(PackedStringArray(WATER_NAMES)), WATER_TOP_Y, WATER_MID_Y, WATER_FLOOR_Y])
	_report.append("")


# ---------------------------------------------------------------------------------------------- sheets

## THE BUBBLE SHEET: rows A and B; the texture at 1:1 and 2x on grey, then per water today's bubble at 12 / 25 / 38
## (alpha 0.8), the new one at 18 / 25 / 38 (alpha 1.0), then the small uses.
func _bubble_sizes_sheet(textures: Dictionary, water_y: int, path: String) -> void:
	var row_h: int = 150
	var panel_w: int = 560
	var rows: Array[Array] = [["fx_bubble (A)", textures["fx_bubble"]], ["candidate B heavy", textures["fx_bubble_b"]]]
	var left_w: int = 10 + 70 + 10 + 132 + 10
	var canvas: Image = Image.create(left_w + WATER_FILES.size() * (panel_w + 10) + 10, 10 + rows.size() * (row_h + 10), false, Image.FORMAT_RGBA8)
	canvas.fill(SHEET_BG)
	var today_sizes: Array[int] = [_today_px("plankton"), _today_px("clownfish"), _today_px("blue_whale")]
	var new_sizes: Array[int] = [_new_px("plankton"), _new_px("clownfish"), _new_px("blue_whale")]
	for r: int in rows.size():
		var tex: Image = rows[r][1]
		var y: int = 10 + r * (row_h + 10)
		canvas.fill_rect(Rect2i(10, y + (row_h - 68) / 2, 68, 68), GREY_PANEL)
		_put(canvas, tex, Vector2i(12, y + (row_h - 64) / 2))
		var big: Image = tex.duplicate() as Image
		big.resize(128, 128, Image.INTERPOLATE_NEAREST)
		canvas.fill_rect(Rect2i(90, y + (row_h - 132) / 2, 132, 132), GREY_PANEL)
		_put(canvas, big, Vector2i(92, y + (row_h - 128) / 2))
		for wi: int in WATER_FILES.size():
			var px0: int = left_w + wi * (panel_w + 10)
			_put(canvas, _water_strip(_waters[wi], water_y, panel_w, row_h), Vector2i(px0, y))
			var x: int = px0 + 10
			for size: int in today_sizes:
				var bubble: Image = _scaled(_today, size)
				_tint(bubble, Color.WHITE, CLASSIC_ALPHA_TODAY)
				_put(canvas, bubble, Vector2i(x, y + (row_h - size) / 2))
				x += size + 8
			x += 16
			for size: int in new_sizes:
				_put(canvas, _scaled(tex, size), Vector2i(x, y + (row_h - size) / 2))
				x += size + 8
			x += 16
			for size: int in SMALL_USES:
				_put(canvas, _scaled(tex, size), Vector2i(x, y + (row_h - size) / 2))
				x += size + 8
	_save(canvas, path)
	_report.append("sheet %s: per water panel, left to right: today at %s px (alpha %.1f) | new at %s px | small uses %s" % [
		path.get_file(), str(today_sizes), CLASSIC_ALPHA_TODAY, str(new_sizes), ", ".join(PackedStringArray(SMALL_USE_NAMES))])


## THE RING SHEET: rows A and B; 1:1 on grey, then per water (mid-depth) the ring at a plankton merge at 1.8 / 2.4 /
## 3.0 r (alpha 0.7 / 0.35 / 0.1) and at a clownfish merge at 1.8 / 3.0 r.
func _ring_sizes_sheet(textures: Dictionary) -> void:
	var row_h: int = 320
	var panel_w: int = 1000
	var rows: Array[Array] = [["fx_burst_ring (A)", textures["fx_burst_ring"]], ["candidate B double", textures["fx_burst_ring_b"]]]
	var left_w: int = 10 + 132 + 10
	var canvas: Image = Image.create(left_w + WATER_FILES.size() * (panel_w + 10) + 10, 10 + rows.size() * (row_h + 10), false, Image.FORMAT_RGBA8)
	canvas.fill(SHEET_BG)
	var r_plankton: float = _radius_px("plankton")
	var r_clown: float = _radius_px("clownfish")
	var cells: Array[Array] = [
		[RING_FROM * r_plankton, 0.7], [2.4 * r_plankton, 0.35], [RING_TO * r_plankton, 0.1],
		[RING_FROM * r_clown, 0.7], [RING_TO * r_clown, 0.1],
	]
	for r: int in rows.size():
		var tex: Image = rows[r][1]
		var y: int = 10 + r * (row_h + 10)
		canvas.fill_rect(Rect2i(10, y + (row_h - 132) / 2, 132, 132), GREY_PANEL)
		_put(canvas, tex, Vector2i(12, y + (row_h - 128) / 2))
		for wi: int in WATER_FILES.size():
			var px0: int = left_w + wi * (panel_w + 10)
			var frame: Image = _water_strip(_waters[wi], WATER_MID_Y, panel_w, row_h)
			var x: float = 20.0
			for cell: Array in cells:
				var diameter: float = cell[0]
				var side: float = diameter * 128.0 / RING_CANVAS_DIAMETER
				_draw_scaled(frame, tex, Vector2(x + side * 0.5, row_h * 0.5), side, Color(1, 1, 1, float(cell[1])))
				x += side + 24.0
			_put(canvas, frame, Vector2i(px0, y))
	_save(canvas, REVIEW + "fx4_ring_sizes.png")
	_report.append("sheet fx4_ring_sizes.png: per water panel, the ring at a plankton merge at 1.8 / 2.4 / 3.0 r (diameters %.0f / %.0f / %.0f px, alpha 0.7 / 0.35 / 0.1), then at a clownfish merge at 1.8 / 3.0 r (%.0f / %.0f px)" % [
		RING_FROM * r_plankton, 2.4 * r_plankton, RING_TO * r_plankton, RING_FROM * r_clown, RING_TO * r_clown])


## An illustrative still of the merge splash at `seconds` after the merge: rows plankton, clownfish, blue whale;
## columns the three waters. The piece, the burst ring under the 12 bubbles, at the part 2 numbers.
func _merge_still(textures: Dictionary, seconds: float, path: String) -> void:
	var bubble: Image = textures["fx_bubble"]
	var ring: Image = textures["fx_burst_ring"]
	var total_h: int = 10
	for panel: int in STILL_PANEL:
		total_h += panel + 10
	var panel_w: int = STILL_PANEL[STILL_PANEL.size() - 1]
	var canvas: Image = Image.create(10 + WATER_FILES.size() * (panel_w + 10), total_h, false, Image.FORMAT_RGBA8)
	canvas.fill(SHEET_BG)
	var y: int = 10
	for si: int in STILL_SPECIES.size():
		var species: String = STILL_SPECIES[si]
		var panel: int = STILL_PANEL[si]
		var radius: float = _radius_px(species)
		for wi: int in WATER_FILES.size():
			var frame: Image = _water_strip(_waters[wi], WATER_MID_Y, panel, panel)
			var centre: Vector2 = Vector2(panel, panel) * 0.5
			_piece(frame, species, 2.0 * radius, centre)
			# The burst ring under the bubbles: 1.8 r to 3.0 r over 0.25 s ease-out, alpha 0.7 to 0.
			if seconds < RING_SECONDS:
				var rt: float = seconds / RING_SECONDS
				var eased_r: float = 1.0 - (1.0 - rt) * (1.0 - rt)
				var diameter: float = radius * lerpf(RING_FROM, RING_TO, eased_r)
				_draw_scaled(frame, ring, centre, diameter * 128.0 / RING_CANVAS_DIAMETER, Color(1, 1, 1, RING_ALPHA * (1.0 - rt)))
			# Classic's 12 bubbles: ease-out travel 108 px with a 40 % rise, linear fade from 1.0, shrink to 0.4.
			if seconds < _lifetime:
				var t: float = seconds / _lifetime
				var travel: float = _px_per_unit * _speed * _lifetime
				var eased: float = 1.0 - (1.0 - t) * (1.0 - t)
				var box: float = float(_new_px(species)) * lerpf(1.0, CLASSIC_SHRINK, t)
				for i: int in _count:
					var direction: Vector2 = Vector2.from_angle(TAU * float(i) / float(_count))
					var at: Vector2 = centre + direction * radius + (direction * travel + Vector2(0.0, -travel * CLASSIC_RISE)) * eased
					_draw_scaled(frame, bubble, at, box, Color(1, 1, 1, 1.0 - t))
			_put(canvas, frame, Vector2i(10 + wi * (panel_w + 10), y))
		y += panel + 10
	_save(canvas, path)
	_report.append("sheet %s: the merge splash at t = %.2f s; rows %s; the piece, the burst ring (diameter %.1f r, alpha %.2f) under %d bubbles" % [
		path.get_file(), seconds, ", ".join(PackedStringArray(STILL_SPECIES)),
		lerpf(RING_FROM, RING_TO, 1.0 - (1.0 - minf(seconds / RING_SECONDS, 1.0)) * (1.0 - minf(seconds / RING_SECONDS, 1.0))),
		maxf(RING_ALPHA * (1.0 - seconds / RING_SECONDS), 0.0), _count])


## One row per texture: A and B at 1:1 on grey, then both at the read size on each water (top).
func _candidates_sheet(textures: Dictionary) -> void:
	var row_h: int = 150
	var panel_w: int = 300
	var left_w: int = 10 + 2 * 135 + 10
	var names: Array[String] = []
	for n: String in ORDER:
		if str(TEXTURES[n]["candidate"]) != "":
			names.append(n)
	var canvas: Image = Image.create(left_w + WATER_FILES.size() * (panel_w + 10) + 10, 10 + names.size() * (row_h + 10), false, Image.FORMAT_RGBA8)
	canvas.fill(SHEET_BG)
	for r: int in names.size():
		var name: String = names[r]
		var y: int = 10 + r * (row_h + 10)
		var pair: Array[Image] = [textures[name], textures[name + "_b"]]
		for i: int in pair.size():
			var img: Image = pair[i]
			canvas.fill_rect(Rect2i(10 + i * 135, y + (row_h - 132) / 2, 132, 132), GREY_PANEL)
			_put(canvas, img, Vector2i(10 + i * 135 + (132 - img.get_width()) / 2, y + (row_h - img.get_height()) / 2))
		for wi: int in WATER_FILES.size():
			var px0: int = left_w + wi * (panel_w + 10)
			var frame: Image = _water_strip(_waters[wi], WATER_TOP_Y, panel_w, row_h)
			for i: int in pair.size():
				var cx: float = panel_w * (0.25 + 0.5 * float(i))
				if name == "fx_bubble":
					_draw_scaled(frame, pair[i], Vector2(cx, row_h * 0.5), float(_new_px("plankton")), Color.WHITE)
				elif name == "fx_droplet":
					_draw_scaled(frame, pair[i], Vector2(cx, row_h * 0.5), float(DROPLET_SIZES[0]), Color.WHITE)
				else:
					var side: float = RING_FROM * _radius_px("plankton") * 128.0 / RING_CANVAS_DIAMETER
					_draw_scaled(frame, pair[i], Vector2(cx, row_h * 0.5), side, Color(1, 1, 1, RING_ALPHA))
			_put(canvas, frame, Vector2i(px0, y))
	_save(canvas, REVIEW + "fx4_candidates.png")
	_report.append("sheet fx4_candidates.png: rows %s; per row A then B at 1:1, then A and B on each water at the read size (bubble %d px; ring at a plankton merge's 1.8 r, alpha %.1f; droplet %d px)" % [
		", ".join(PackedStringArray(names)), _new_px("plankton"), RING_ALPHA, DROPLET_SIZES[0]])


## Today's bubble beside the new one at 2x on grey, then on the Classic water today at 12 / 25 / 38 (alpha 0.8) and
## the new one at 18 / 25 / 38.
func _before_after_sheet(textures: Dictionary) -> void:
	var row_h: int = 150
	var water_w: int = 520
	var canvas: Image = Image.create(10 + 2 * 135 + 10 + water_w + 10, 10 + row_h + 10, false, Image.FORMAT_RGBA8)
	canvas.fill(SHEET_BG)
	var y: int = 10
	var cells: Array[Image] = []
	var old: Image = _today.duplicate() as Image
	old.resize(128, 128, Image.INTERPOLATE_NEAREST)
	_tint(old, Color.WHITE, CLASSIC_ALPHA_TODAY)
	cells.append(old)
	var now: Image = (textures["fx_bubble"] as Image).duplicate() as Image
	now.resize(128, 128, Image.INTERPOLATE_NEAREST)
	cells.append(now)
	for i: int in cells.size():
		canvas.fill_rect(Rect2i(10 + i * 135, y + (row_h - 132) / 2, 132, 132), GREY_PANEL)
		_put(canvas, cells[i], Vector2i(12 + i * 135, y + (row_h - 128) / 2))
	var wx: int = 10 + 2 * 135 + 10
	_put(canvas, _water_strip(_waters[0], WATER_MID_Y, water_w, row_h), Vector2i(wx, y))
	var x: int = wx + 14
	for species: String in ["plankton", "clownfish", "blue_whale"]:
		var size: int = _today_px(species)
		var b: Image = _scaled(_today, size)
		_tint(b, Color.WHITE, CLASSIC_ALPHA_TODAY)
		_put(canvas, b, Vector2i(x, y + (row_h - size) / 2))
		x += size + 10
	x += 30
	for species: String in ["plankton", "clownfish", "blue_whale"]:
		var size: int = _new_px(species)
		_put(canvas, _scaled(textures["fx_bubble"], size), Vector2i(x, y + (row_h - size) / 2))
		x += size + 10
	_save(canvas, REVIEW + "fx4_before_after.png")
	_report.append("sheet fx4_before_after.png: today (alpha 0.8) and fx_bubble at 2x on grey; on the Classic water today at %d / %d / %d px, then fx_bubble at %d / %d / %d px" % [
		_today_px("plankton"), _today_px("clownfish"), _today_px("blue_whale"),
		_new_px("plankton"), _new_px("clownfish"), _new_px("blue_whale")])


## Run 2. THE DROPLET AND MOTE SHEET: rows fx_droplet (A), candidate B streak, fx_mote. Left: 1:1 and 2x (nearest)
## on grey. Then the three waters (mid-depth). Droplet rows: the droplet at 24 / 32 / 40 px (part 8.1), then
## fx_bubble at 25 px for the family. Mote row, over the bloom wash (GLOW_COLOUR at 0.25, the wash at the floor):
## today's mote (BloomView's two draw_circle: halo 2 r GLOW_COLOUR at 0.25 x MOTE_ALPHA, core r MOTE_COLOUR at
## MOTE_ALPHA) at r 3.5 / 5 / 7, then fx_mote at 4 r tinted MOTE_COLOUR at MOTE_ALPHA.
func _droplet_mote_sheet(textures: Dictionary) -> void:
	var row_h: int = 120
	var panel_w: int = 420
	var rows: Array[Array] = [["fx_droplet (A)", textures["fx_droplet"]], ["candidate B streak", textures["fx_droplet_b"]], ["fx_mote", textures["fx_mote"]]]
	var left_w: int = 10 + 132 + 10 + 132 + 10
	var canvas: Image = Image.create(left_w + WATER_FILES.size() * (panel_w + 10) + 10, 10 + rows.size() * (row_h + 10), false, Image.FORMAT_RGBA8)
	canvas.fill(SHEET_BG)
	for r: int in rows.size():
		var tex: Image = rows[r][1]
		var y: int = 10 + r * (row_h + 10)
		canvas.fill_rect(Rect2i(10, y + (row_h - 132) / 2, 132, 132).intersection(Rect2i(10, y, 132, row_h)), GREY_PANEL)
		_put(canvas, tex, Vector2i(10 + (132 - tex.get_width()) / 2, y + (row_h - tex.get_height()) / 2))
		var big: Image = tex.duplicate() as Image
		big.resize(tex.get_width() * 2 if tex.get_width() <= 32 else mini(tex.get_width() * 2, 116), tex.get_height() * 2 if tex.get_height() <= 32 else mini(tex.get_height() * 2, 116), Image.INTERPOLATE_NEAREST)
		canvas.fill_rect(Rect2i(152, y, 132, row_h), GREY_PANEL)
		_put(canvas, big, Vector2i(152 + (132 - big.get_width()) / 2, y + (row_h - big.get_height()) / 2))
		for wi: int in WATER_FILES.size():
			var frame: Image = _water_strip(_waters[wi], WATER_MID_Y, panel_w, row_h)
			var x: float = 20.0
			var cy: float = row_h * 0.5
			if r < 2:
				for size: int in DROPLET_SIZES:
					_draw_scaled(frame, tex, Vector2(x + size * 0.5, cy), float(size), Color.WHITE)
					x += size + 18.0
				x += 24.0
				_draw_scaled(frame, textures["fx_bubble"], Vector2(x + 12.5, cy), 25.0, Color.WHITE)
			else:
				var wash: Image = Image.create(panel_w, row_h, false, Image.FORMAT_RGBA8)
				wash.fill(Color(GLOW_COLOUR, 0.25))
				_put(frame, wash, Vector2i.ZERO)
				for radius: float in MOTE_RADII:
					_disc(frame, Vector2(x + 2.0 * radius, cy), 2.0 * radius, Color(GLOW_COLOUR, MOTE_ALPHA * 0.25))
					_disc(frame, Vector2(x + 2.0 * radius, cy), radius, Color(MOTE_COLOUR, MOTE_ALPHA))
					x += 4.0 * radius + 16.0
				x += 30.0
				for radius: float in MOTE_RADII:
					_draw_scaled(frame, tex, Vector2(x + 2.0 * radius, cy), 4.0 * radius, Color(MOTE_COLOUR, MOTE_ALPHA))
					x += 4.0 * radius + 16.0
			_put(canvas, frame, Vector2i(left_w + wi * (panel_w + 10), y))
	_save(canvas, REVIEW + "fx4_droplet_mote_sizes.png")
	_report.append("sheet fx4_droplet_mote_sizes.png: rows fx_droplet A, B streak, fx_mote; per water (mid-depth) the droplets at %s px then fx_bubble at 25; the mote row over the bloom wash: today's two circles at r %s, then fx_mote at 4 r tinted MOTE_COLOUR x %.2f" % [
		str(DROPLET_SIZES), str(MOTE_RADII), MOTE_ALPHA])


## Run 2. THE SKIN BEFORE/AFTER SHEET: one row per texture (8). Left: the SOU-221 texture (before) and the redraw
## (after) at 1:1 on grey. Then per water (top, the palest, where a pale tint is hardest to see): for each tint of
## the item, before then after at the effect's read size, then after at the item's largest size.
func _skins_before_after_sheet(skins: Dictionary) -> void:
	var row_h: int = 140
	var panel_w: int = 460
	var left_w: int = 10 + 2 * 135 + 10
	var canvas: Image = Image.create(left_w + WATER_FILES.size() * (panel_w + 10) + 10, 10 + SKIN_ORDER.size() * (row_h + 10), false, Image.FORMAT_RGBA8)
	canvas.fill(SHEET_BG)
	for r: int in SKIN_ORDER.size():
		var id: String = SKIN_ORDER[r][0]
		var file: String = SKIN_ORDER[r][1]
		var y: int = 10 + r * (row_h + 10)
		var pair: Array[Image] = [skins[file + "_before"], skins[file]]
		for i: int in pair.size():
			canvas.fill_rect(Rect2i(10 + i * 135, y + (row_h - 132) / 2, 132, 132), GREY_PANEL)
			_put(canvas, pair[i], Vector2i(12 + i * 135, y + (row_h - 128) / 2))
		var read: int = int(SKIN_READ_PX[id])
		var big: int = int(_skin_items[id]["size_px"][1])
		var tints: Array[Color] = _skin_items[id]["tints"]
		for wi: int in WATER_FILES.size():
			var frame: Image = _water_strip(_waters[wi], WATER_TOP_Y, panel_w, row_h)
			var x: float = 14.0
			for tint: Color in tints:
				for img: Image in pair:
					_draw_scaled(frame, img, Vector2(x + read * 0.5, row_h * 0.5), float(read), tint)
					x += read + 6.0
				x += 14.0
			_draw_scaled(frame, pair[1], Vector2(x + big * 0.5, row_h * 0.5), float(big), tints[0])
			_put(canvas, frame, Vector2i(left_w + wi * (panel_w + 10), y))
	_save(canvas, REVIEW + "fx4_skins_before_after.png")
	_report.append("sheet fx4_skins_before_after.png: rows %d skin textures; left before (SOU-221) and after at 1:1; per water (top) for each tint before then after at the read size (sparkle 36, confetti 28, pearl 30, ribbons 48 px), then after at the item's largest size in its first tint" % SKIN_ORDER.size())


## Run 2. THE SKIN FAMILY SHEET (the four skin effects' textures beside each other, the Task's ask): per water
## (mid-depth), two rows: the eight new textures at their read sizes in their first tint, then at 64 px in their
## second tint, so the four effects are compared by shape at the same moment.
func _skins_family_sheet(skins: Dictionary) -> void:
	var row_h: int = 90
	var panel_w: int = 8 * 72 + 30
	var canvas: Image = Image.create(10 + panel_w + 10, 10 + WATER_FILES.size() * (2 * row_h + 10), false, Image.FORMAT_RGBA8)
	canvas.fill(SHEET_BG)
	for wi: int in WATER_FILES.size():
		var frame: Image = _water_strip(_waters[wi], WATER_MID_Y, panel_w, 2 * row_h)
		for line: int in 2:
			var x: float = 15.0
			for pair: Array in SKIN_ORDER:
				var id: String = pair[0]
				var tints: Array[Color] = _skin_items[id]["tints"]
				var size: int = int(SKIN_READ_PX[id]) if line == 0 else 64
				var tint: Color = tints[0] if line == 0 else tints[mini(1, tints.size() - 1)]
				_draw_scaled(frame, skins[pair[1]], Vector2(x + 36.0, row_h * (line + 0.5)), float(size), tint)
				x += 72.0
		_put(canvas, frame, Vector2i(10, 10 + wi * (2 * row_h + 10)))
	_save(canvas, REVIEW + "fx4_skins_family.png")
	_report.append("sheet fx4_skins_family.png: rows of panels %s (mid-depth); in each, left to right %s; top line at the read size in the first tint, bottom line at 64 px in the second tint" % [
		", ".join(PackedStringArray(WATER_NAMES)), ", ".join(PackedStringArray(SKIN_ORDER.map(func(p: Array) -> String: return str(p[1]))))])


# --------------------------------------------------------------------------------------------- helpers

## An anti-aliased filled disc blended over `canvas` (as CanvasItem.draw_circle).
func _disc(canvas: Image, centre: Vector2, radius: float, colour: Color) -> void:
	var size: int = int(ceil(radius * 2.0)) + 4
	var disc: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c: Vector2 = Vector2(size, size) * 0.5
	for py: int in size:
		for px: int in size:
			var coverage: float = clampf(radius + 0.5 - Vector2(px + 0.5, py + 0.5).distance_to(c), 0.0, 1.0)
			disc.set_pixel(px, py, Color(colour, colour.a * coverage))
	_put(canvas, disc, Vector2i(int(round(centre.x - size * 0.5)), int(round(centre.y - size * 0.5))))

## A w x h crop of a 1000 x 1500 water render, centred horizontally, starting at row y.
func _water_strip(water: Image, y: int, w: int, h: int) -> Image:
	var out: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(SHEET_BG)
	var cw: int = mini(w, water.get_width())
	var ch: int = mini(h, water.get_height() - y)
	out.blit_rect(water, Rect2i((water.get_width() - cw) / 2, y, cw, ch), Vector2i.ZERO)
	return out


## The texture drawn at `size` px, as the GPU's filtered minification does (Lanczos is the closest CPU stand-in).
func _scaled(img: Image, size: int) -> Image:
	var s: Image = img.duplicate() as Image
	s.resize(size, size, Image.INTERPOLATE_LANCZOS)
	return s


## `img` drawn centred at `at`, `side` px a side (Lanczos when minified, bilinear when magnified, as the GPU's
## linear filter), multiplied by `colour` (alpha included).
func _draw_scaled(canvas: Image, img: Image, at: Vector2, side: float, colour: Color) -> void:
	var px: int = maxi(int(round(side)), 1)
	var s: Image = img.duplicate() as Image
	s.resize(px, px, Image.INTERPOLATE_LANCZOS if px <= img.get_width() else Image.INTERPOLATE_BILINEAR)
	if colour != Color.WHITE:
		_tint(s, Color(colour, 1.0), colour.a)
	_put(canvas, s, Vector2i(int(round(at.x - px * 0.5)), int(round(at.y - px * 0.5))))


## A creature as the engine draws it (bubble_back, base, bubble_front, eyes_open), at a collider diameter in px
## (sprite = 512 x collider / 400, style sheet 8).
func _piece(canvas: Image, species: String, collider_px: float, centre: Vector2) -> void:
	var size: int = int(round(512.0 * collider_px / 400.0))
	for layer: String in ["bubble_back", "base", "bubble_front", "eyes_open"]:
		var img: Image = _png(CREATURES + species + "_" + layer + ".png")
		if img == null:
			return
		img.resize(size, size, Image.INTERPOLATE_LANCZOS)
		_put(canvas, img, Vector2i(int(round(centre.x)) - size / 2, int(round(centre.y)) - size / 2))


## Today's Classic bubble texture, copied from Effects._make_bubble_texture() (a white disc, alpha 0.25 in the
## middle rising to 1 at a 4 px rim).
func _classic_bubble_today() -> Image:
	var image: Image = Image.create(CLASSIC_TEX, CLASSIC_TEX, false, Image.FORMAT_RGBA8)
	var centre: Vector2 = Vector2(CLASSIC_TEX, CLASSIC_TEX) * 0.5
	var radius: float = CLASSIC_TEX * 0.5 - 1.0
	for y: int in CLASSIC_TEX:
		for x: int in CLASSIC_TEX:
			var distance: float = Vector2(x + 0.5, y + 0.5).distance_to(centre)
			var alpha: float = 0.0
			if distance <= radius:
				var rim: float = clampf((distance - radius + 4.0) / 4.0, 0.0, 1.0)
				alpha = lerpf(0.25, 1.0, rim) * clampf(radius - distance, 0.0, 1.0)
			image.set_pixel(x, y, Color(1, 1, 1, alpha))
	return image


## Multiplies every pixel by `tint` and its alpha by `alpha` (the engine's modulate).
func _tint(img: Image, tint: Color, alpha: float) -> void:
	for py: int in img.get_height():
		for px: int in img.get_width():
			var c: Color = img.get_pixel(px, py)
			if c.a > 0.0:
				img.set_pixel(px, py, Color(c.r * tint.r, c.g * tint.g, c.b * tint.b, c.a * alpha))


## CIE76 dE through CIE L*a*b* (D65), as the SOU-204 renderer.
func _de(a: Color, b: Color) -> float:
	return _lab(a).distance_to(_lab(b))


func _lab(c: Color) -> Vector3:
	var l: Color = c.srgb_to_linear()
	var x: float = (0.4124 * l.r + 0.3576 * l.g + 0.1805 * l.b) / 0.95047
	var y: float = 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
	var z: float = (0.0193 * l.r + 0.1192 * l.g + 0.9505 * l.b) / 1.08883
	return Vector3(116.0 * _f(y) - 16.0, 500.0 * (_f(x) - _f(y)), 200.0 * (_f(y) - _f(z)))


func _f(t: float) -> float:
	return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0


func _svg(path: String, scale: float) -> Image:
	var text: String = FileAccess.get_file_as_string(path)
	var img: Image = Image.new()
	if text.is_empty() or img.load_svg_from_string(text, scale) != OK:
		_error("cannot render %s" % path)
		img = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	return img


func _png(path: String) -> Image:
	var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		_error("cannot read %s" % path)
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


func _put(canvas: Image, img: Image, at: Vector2i) -> void:
	canvas.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at)


func _save(img: Image, res_path: String) -> void:
	var err: Error = img.save_png(ProjectSettings.globalize_path(res_path))
	if err != OK:
		_error("cannot write %s (%s)" % [res_path, error_string(err)])
		return
	_written += 1


func _verdict(ok: bool, text: String) -> void:
	_report.append(("PASS " if ok else "FAIL ") + text)
	if not ok:
		_fails += 1


func _error(text: String) -> void:
	push_error("export_fx4: " + text)
	_report.append("ERROR " + text)
	_errors += 1
