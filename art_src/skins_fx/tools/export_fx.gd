extends SceneTree
## M6 merge effects: task-local exporter, review renderer and preflight (SOU-205 M6-05; SOU-209; rewritten for the
## 128 px textures of SOU-221). An artwork production script (game-artist, kind 3). It is deterministic: no random
## numbers, no network, no clock.
## It reads only:
##   - res://art_src/skins_fx/** (the effect sources, the B candidates, the icons);
##   - res://art_src/review/SOU-M6-fx2/before/ (byte copies of the 64 px sources before SOU-221);
##   - the water of the Classic pool and of the two pool themes: res://art_src/pool_bg/standard/water.svg,
##     res://assets/pool_bg/themes/pt_twilight_reef/water.svg, res://assets/pool_bg/themes/pt_emerald_cove/water.svg;
##   - the Classic creature PNGs in res://assets/creatures/ (the merged piece in the ring mock);
##   - res://assets/ui/art/m6/ (to check the icons' byte copies);
##   - res://data/skins.json and res://data/balance.json.
## It writes only into res://assets/skins/fx/ and res://art_src/review/SOU-M6-fx2/. The game never loads it (art_src/
## has a .gdignore). It does not integrate the effects: the engine side (size, motion) is gameplay-programmer's.
##
## SOU-221 rule (Board feedback, game-designer's rule change of the same day): particles are drawn at 28 to 64 px at
## 1080 width. Each texture is 128 x 128 (a power of two), so it is never magnified (at most 0.5 x). This replaces
## the S17 area check of SOU-209 (a texture's drawn area under Classic's bubble), which held the shapes at about
## 14 px. The checks now are: canvas TEX_PX, power of two, alpha cap, white and greys only, a transparent margin, the
## shape fills its box, a darker edge on the outline, the review sizes within DISPLAY_MIN..DISPLAY_MAX, size on disk.
##
## Run from the repository root, then import (the permission layer does not allow `godot --script` for game-artist,
## so the Board runs it):
##   godot --headless --path . --script res://art_src/skins_fx/tools/export_fx.gd
##   godot --headless --path . --import
##
## Writes:
##   assets/skins/fx/<fx_id>/<texture>.png
##       the 8 particle textures, 128 x 128, white and greys, alpha at most 0.9. A PNG in an effect folder that is not
##       one of its two textures (a renamed texture: confetti_disc, ribbon_s) is deleted with its .import sidecar,
##       so each folder holds exactly its 2 PNGs (data check "1 or 2 PNGs")
##   art_src/review/SOU-M6-fx2/fx2_sizes_top.png, fx2_sizes_floor.png
##       THE REVIEW SHEET. One row per texture (8 rows, effect order, texture order). Left: the texture at 1:1 on
##       grey. Then three water panels, left to right Classic, Twilight Reef, Emerald Cove; in each panel Classic's
##       bubble at its game sizes (25 px clownfish merge, 38 px whale merge, alpha 0.8), a gap, then the texture at
##       28, 36, 48 and 64 px, tinted with the effect's tints in turn (tint 1, 2, 3, 1). "top" uses the water just
##       under the surface (the palest, worst case for a pale particle), "floor" the water near the floor (darkest)
##   art_src/review/SOU-M6-fx2/fx2_ring.png
##       an illustrative still, not the engine's motion: rows Classic, Sparkle Burst, Confetti Pop, Pearl Shimmer,
##       Tide Ribbons; columns the three waters. A clownfish (the merged piece) with 12 particles around it, at the
##       effect's read size (36, 28, 30, 48 px), textures and tints alternating by index as bubble_ring() does
##   art_src/review/SOU-M6-fx2/fx2_before_after.png
##       one row per effect: before (64 px sources) and after (128 px) at 1:1 on grey (before upscaled 2x nearest),
##       then on the Classic water: before at its old game size (25 px box), after at the read size and at 64 px
##   art_src/review/SOU-M6-fx2/fx2_candidates.png
##       one row per effect: A1, A2 and the B candidate at 1:1 on grey, then all three at the read size on each of
##       the three waters (top)
##   art_src/review/SOU-M6-fx2/preflight.txt
##       the measured numbers
## Exit code 1 on any read or write error or failed check. The images are written first.

const SRC: String = "res://art_src/skins_fx/"
const OUT_FX: String = "res://assets/skins/fx/"
const REVIEW: String = "res://art_src/review/SOU-M6-fx2/"
## The 64 px sources as they were before SOU-221 (byte copies), for the before/after sheet.
const BEFORE: String = "res://art_src/review/SOU-M6-fx2/before/"
const BEFORE_FX: Dictionary = {
	"fx_sparkle_burst": ["sparkle_star", "sparkle_twinkle"],
	"fx_confetti_pop": ["confetti_disc", "confetti_square"],
	"fx_pearl_shimmer": ["pearl_bead", "pearl_pair"],
	"fx_tide_ribbons": ["ribbon_curl", "ribbon_s"],
}
const UI_OUT: String = "res://assets/ui/art/m6/"
const DATA: String = "res://data/skins.json"
const BALANCE: String = "res://data/balance.json"
const CREATURES: String = "res://assets/creatures/"
## The three waters of the review sheets, in column order.
const WATER_NAMES: Array[String] = ["Classic", "Twilight Reef", "Emerald Cove"]
const WATER_FILES: Array[String] = [
	"res://art_src/pool_bg/standard/water.svg",
	"res://assets/pool_bg/themes/pt_twilight_reef/water.svg",
	"res://assets/pool_bg/themes/pt_emerald_cove/water.svg",
]
## Crop rows of the 1000 x 1500 water: just under the surface (palest) and near the floor (darkest).
const WATER_TOP_Y: int = 40
const WATER_FLOOR_Y: int = 1320

## Effect id -> its two textures (art_src/skins_fx/<fx_id>/<name>.svg), in file-name order: the order the engine
## lists and alternates them.
const FX: Dictionary = {
	"fx_sparkle_burst": ["sparkle_star", "sparkle_twinkle"],
	"fx_confetti_pop": ["confetti_square", "confetti_squiggle"],
	"fx_pearl_shimmer": ["pearl_bead", "pearl_pair"],
	"fx_tide_ribbons": ["ribbon_curl", "ribbon_wave"],
}
const FX_ORDER: Array[String] = ["fx_sparkle_burst", "fx_confetti_pop", "fx_pearl_shimmer", "fx_tide_ribbons"]
const FX_CANDIDATE: Dictionary = {
	"fx_sparkle_burst": "fx2_sparkle_b_flare",
	"fx_confetti_pop": "fx2_confetti_b_dot",
	"fx_pearl_shimmer": "fx2_pearl_b_strand",
	"fx_tide_ribbons": "fx2_ribbon_b_swell",
}
## The size (px at 1080 width) at which each effect must read as its object (SOU-221 art direction).
const READ_AT: Dictionary = {
	"fx_sparkle_burst": 36,
	"fx_confetti_pop": 28,
	"fx_pearl_shimmer": 30,
	"fx_tide_ribbons": 48,
}
## One-colour navy icons (style sheet 11, 20.1) and their B candidates (unchanged since SOU-205; checked only).
const ICONS: Array[String] = ["chip_creatures", "chip_pools", "chip_effects", "menu_skins"]
const ICON_CANDIDATE: Dictionary = {
	"chip_creatures": "chip_creatures_b_ladder",
	"chip_pools": "chip_pools_b_tank",
	"chip_effects": "chip_effects_b_ring",
	"menu_skins": "menu_skins_b_shell",
}

const GREY_PANEL: Color = Color("#7A8A99")
const SHEET_BG: Color = Color("#FBEFD5")
## E4: the signals an effect tint must not use.
const LIMIT_RED: Color = Color("#FF5C5C")
const BLOOM_GREEN: Color = Color("#C9F25C")
const BLOOM_LIGHT: Color = Color("#E4FA8C")
## The bloom golden pop (scripts/game/effects.gd BLOOM_GOLD): reported, not a hard rule of E4.
const BLOOM_GOLD: Color = Color("#FFD35C")
const SIGNAL_DE_MIN: float = 10.0

## Classic splash (scripts/game/effects.gd): a 32 px white bubble at modulate alpha 0.8, drawn at
## clamp(r / 120, 0.35, 1.2).
const CLASSIC_TEX: int = 32
const CLASSIC_ALPHA: float = 0.8
## The skin particles' modulate alpha in the mocks (the texture carries the 0.9 cap).
const SKIN_ALPHA: float = 1.0

## SOU-221: the texture canvas and the displayed sizes.
const TEX_PX: int = 128
const DISPLAY_MIN: int = 28
const DISPLAY_MAX: int = 64
const DISPLAY_SIZES: Array[int] = [28, 36, 48, 64]
## A transparent margin on every side, so bilinear filtering never clips the edge.
const MARGIN_MIN: int = 2
## The shape fills its box: the painted box's long side is at least this share of the canvas (not a dot).
const BOX_SHARE_MIN: float = 0.7
## The darker edge: at least EDGE_SHARE_MIN of the outline pixels (alpha > EDGE_ALPHA with a 4-neighbour at most
## EDGE_ALPHA, or the canvas border) have a grey value at most EDGE_GREY_MAX (the edge is #6B6B6B = 0.42).
const EDGE_ALPHA: float = 0.1
const EDGE_GREY_MAX: float = 0.55
const EDGE_SHARE_MIN: float = 0.85
const FX_KB_MAX: float = 200.0
const RING_FRAME: int = 360

var _errors: int = 0
var _fails: int = 0
var _written: int = 0
var _report: PackedStringArray = []
var _skins: Dictionary = {}
var _balance: Variant = null
var _count: int = 12
var _px_per_unit: float = 10.0
var _tex_max: int = 64
var _alpha_max: float = 0.9
var _waters: Array[Image] = []
var _classic_tex: Image = null


func _initialize() -> void:
	for dir: String in [REVIEW, OUT_FX]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	if not _load_data():
		_finish()
		return
	for path: String in WATER_FILES:
		_waters.append(_svg(path, 1.0))
	_classic_tex = _classic_bubble()
	_report.append("M6 merge effects preflight, SOU-221 (128 px textures drawn at %d to %d px). Numbers read from data/balance.json: merge_particles %d, %.1f px per unit; skin_particle_alpha_max %.2f; skin_particle_texture_max_px %d." % [DISPLAY_MIN, DISPLAY_MAX, _count, _px_per_unit, _alpha_max, _tex_max])
	_report.append("")
	var textures: Dictionary = _export_textures()
	var before: Dictionary = _before_textures()
	_check_display()
	_check_tints()
	_check_icons()
	_sizes_sheet(textures, WATER_TOP_Y, REVIEW + "fx2_sizes_top.png")
	_sizes_sheet(textures, WATER_FLOOR_Y, REVIEW + "fx2_sizes_floor.png")
	_ring_sheet(textures)
	_before_after_sheet(textures, before)
	_candidates_sheet(textures)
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
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if typeof(parsed) != TYPE_DICTIONARY:
		_error("cannot parse %s" % DATA)
		return false
	_skins = parsed
	_balance = JSON.parse_string(FileAccess.get_file_as_string(BALANCE))
	if typeof(_balance) != TYPE_DICTIONARY:
		_error("cannot parse %s" % BALANCE)
		return false
	_count = int(_number("merge_particles"))
	_tex_max = int(_number("skin_particle_texture_max_px"))
	_alpha_max = _number("skin_particle_alpha_max")
	var width: float = _number("pool_width")
	var margin: float = _number("pool_side_margin")
	_px_per_unit = 1080.0 / (width + 2.0 * margin)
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


## Classic's bubble on screen for a merge of `species`: 32 px x clamp(r / 120, 0.35, 1.2).
func _classic_px(species: String) -> int:
	return int(round(float(CLASSIC_TEX) * clampf(_radius_px(species) / 120.0, 0.35, 1.2)))


func _item(id: String) -> Dictionary:
	for item: Variant in _skins.get("items", []):
		if typeof(item) == TYPE_DICTIONARY and str(item.get("id", "")) == id:
			return item
	_error("skins.json has no item '%s'" % id)
	return {}


func _tints(id: String) -> Array[Color]:
	var out: Array[Color] = []
	for hex: Variant in _item(id).get("tints", []):
		if Color.html_is_valid(str(hex)):
			out.append(Color(str(hex)))
		else:
			_fail("%s: tint '%s' is not a valid hex colour" % [id, str(hex)])
	if out.is_empty():
		out.append(Color.WHITE)
	return out


# -------------------------------------------------------------------------------------------- textures

## Renders every effect texture to assets/skins/fx/<id>/<name>.png and checks it; deletes stale PNGs.
## Returns { "<fx_id>": [Image, Image], "<fx_id>_b": [Image] }.
func _export_textures() -> Dictionary:
	var out: Dictionary = {}
	var classic: Dictionary = _measure(_classic_tex)
	var classic_big: int = _classic_px("whale")
	var classic_area: float = float(classic["coverage"]) * CLASSIC_ALPHA * pow(float(classic_big) / float(CLASSIC_TEX), 2.0)
	_report.append("Reference: Classic bubble %d px texture, alpha %.1f; at a whale merge (%d px) its drawn area is %.1f px2 (INFO for the game-designer's size rule)." % [CLASSIC_TEX, CLASSIC_ALPHA, classic_big, classic_area])
	_report.append("")
	for fx_id: String in FX_ORDER:
		var dir: String = OUT_FX + fx_id + "/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
		_remove_stale(fx_id, dir)
		var images: Array[Image] = []
		var bytes: int = 0
		for name: String in FX[fx_id]:
			var img: Image = _svg(SRC + fx_id + "/" + name + ".svg", 1.0)
			_check_texture(fx_id + "/" + name, img, classic_area, true)
			var path: String = dir + name + ".png"
			_save(img, path)
			var f: FileAccess = FileAccess.open(path, FileAccess.READ)
			if f != null:
				bytes += f.get_length()
				f.close()
			images.append(img)
		var kb: float = bytes / 1024.0
		_verdict(kb <= FX_KB_MAX, "%s: %d textures, %.1f KB on disk (budget %.0f KB, 13.1 item 4)" % [fx_id, images.size(), kb, FX_KB_MAX])
		var pngs: int = 0
		for file_name: String in DirAccess.get_files_at(dir):
			if file_name.get_extension().to_lower() == "png":
				pngs += 1
		_verdict(pngs == (FX[fx_id] as Array).size(), "%s: the folder holds %d PNG(s) (data check: 1 or 2, here exactly its textures)" % [fx_id, pngs])
		var art: String = str(_item(fx_id).get("art", ""))
		_verdict(art == "assets/skins/fx/%s/" % fx_id, "%s: skins.json 'art' is '%s'" % [fx_id, art])
		out[fx_id] = images
		var cand: Image = _svg(SRC + "candidates/" + str(FX_CANDIDATE[fx_id]) + ".svg", 1.0)
		_check_texture("candidate " + str(FX_CANDIDATE[fx_id]), cand, classic_area, false)
		var cands: Array[Image] = [cand]
		out[fx_id + "_b"] = cands
		_report.append("")
	return out


## Deletes every PNG in `dir` that is not one of the effect's textures, with its .import sidecar (a renamed texture).
func _remove_stale(fx_id: String, dir: String) -> void:
	var keep: Array = FX[fx_id]
	for file_name: String in DirAccess.get_files_at(dir):
		var base: String = file_name.trim_suffix(".import")
		if base.get_extension().to_lower() != "png" or keep.has(base.get_basename()):
			continue
		var err: Error = DirAccess.remove_absolute(ProjectSettings.globalize_path(dir + file_name))
		if err != OK:
			_error("cannot delete stale %s%s (%s)" % [dir, file_name, error_string(err)])
		else:
			_report.append("REMOVED stale %s%s (renamed texture)" % [dir, file_name])


## The effects before SOU-221 (the 64 px sources in BEFORE), keyed by effect id. Never written to assets/.
func _before_textures() -> Dictionary:
	var out: Dictionary = {}
	for fx_id: String in FX_ORDER:
		var images: Array[Image] = []
		for name: String in BEFORE_FX[fx_id]:
			images.append(_svg(BEFORE + name + ".svg", 1.0))
		out[fx_id] = images
	return out


func _measure(img: Image) -> Dictionary:
	var footprint: int = 0
	var coverage: float = 0.0
	var max_a: float = 0.0
	var grey: bool = true
	for py: int in img.get_height():
		for px: int in img.get_width():
			var c: Color = img.get_pixel(px, py)
			if c.a > 0.02:
				footprint += 1
				if absf(c.r - c.g) > 0.02 or absf(c.g - c.b) > 0.02:
					grey = false
			coverage += c.a
			max_a = maxf(max_a, c.a)
	return {"footprint": footprint, "coverage": coverage, "max_alpha": max_a, "grey": grey, "used": img.get_used_rect()}


## The darker edge: the share of outline pixels whose grey value is at most EDGE_GREY_MAX.
func _edge(img: Image) -> Dictionary:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var outline: int = 0
	var dark: int = 0
	var steps: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for py: int in h:
		for px: int in w:
			var c: Color = img.get_pixel(px, py)
			if c.a <= EDGE_ALPHA:
				continue
			var on_outline: bool = false
			for s: Vector2i in steps:
				var q: Vector2i = Vector2i(px, py) + s
				if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or img.get_pixel(q.x, q.y).a <= EDGE_ALPHA:
					on_outline = true
					break
			if not on_outline:
				continue
			outline += 1
			if maxf(c.r, maxf(c.g, c.b)) <= EDGE_GREY_MAX:
				dark += 1
	return {"outline": outline, "share": float(dark) / float(maxi(outline, 1))}


func _check_texture(label: String, img: Image, classic_area: float, counts: bool) -> void:
	var m: Dictionary = _measure(img)
	var e: Dictionary = _edge(img)
	var used: Rect2i = m["used"]
	var w: int = img.get_width()
	var h: int = img.get_height()
	var margin: int = mini(mini(used.position.x, used.position.y), mini(w - used.end.x, h - used.end.y))
	var box_share: float = float(maxi(used.size.x, used.size.y)) / float(maxi(w, 1))
	var lines: PackedStringArray = [
		"%s: %d x %d, painted %s, max alpha %.3f, white/grey only %s" % [label, w, h, str(used), float(m["max_alpha"]), str(m["grey"])],
		"    margin %d px (min %d); box long side %.0f %% of the canvas (min %.0f %%); darker edge on %.0f %% of %d outline px (min %.0f %%)" % [margin, MARGIN_MIN, 100.0 * box_share, 100.0 * BOX_SHARE_MIN, 100.0 * float(e["share"]), int(e["outline"]), 100.0 * EDGE_SHARE_MIN],
		"    INFO painted box at %d px displayed: %.0f x %.0f px; at %d px: %.0f x %.0f px. Drawn area at %d px: %.0f px2 (%.1f x Classic's whale-merge bubble)" % [DISPLAY_MIN, used.size.x * DISPLAY_MIN / float(maxi(w, 1)), used.size.y * DISPLAY_MIN / float(maxi(w, 1)), DISPLAY_MAX, used.size.x * DISPLAY_MAX / float(maxi(w, 1)), used.size.y * DISPLAY_MAX / float(maxi(w, 1)), DISPLAY_MAX, float(m["coverage"]) * pow(float(DISPLAY_MAX) / float(maxi(w, 1)), 2.0), float(m["coverage"]) * pow(float(DISPLAY_MAX) / float(maxi(w, 1)), 2.0) / maxf(classic_area, 0.001)],
	]
	if not counts:
		_report.append("INFO " + "\n".join(lines))
		return
	var ok: bool = w == TEX_PX and h == TEX_PX and (w & (w - 1)) == 0
	ok = ok and float(m["max_alpha"]) <= _alpha_max + 0.5 / 255.0
	ok = ok and bool(m["grey"])
	ok = ok and margin >= MARGIN_MIN
	ok = ok and box_share >= BOX_SHARE_MIN
	ok = ok and int(e["outline"]) > 0 and float(e["share"]) >= EDGE_SHARE_MIN
	_verdict(ok, "\n".join(lines))


## The new size rule: each texture is TEX_PX and is shown at most DISPLAY_MAX (never magnified); every review size and
## every read size is within DISPLAY_MIN..DISPLAY_MAX.
func _check_display() -> void:
	_report.append("Display (SOU-221 rule, replaces the S17 area check): textures %d px, drawn %d..%d px" % [TEX_PX, DISPLAY_MIN, DISPLAY_MAX])
	var sizes_ok: bool = DISPLAY_MAX <= TEX_PX
	for size: int in DISPLAY_SIZES:
		sizes_ok = sizes_ok and size >= DISPLAY_MIN and size <= DISPLAY_MAX
	_verdict(sizes_ok, "review sizes %s px are within %d..%d and at most the texture (%d), so a texture is never magnified (largest scale %.2f)" % [str(DISPLAY_SIZES), DISPLAY_MIN, DISPLAY_MAX, TEX_PX, float(DISPLAY_MAX) / float(TEX_PX)])
	for fx_id: String in FX_ORDER:
		var read: int = int(READ_AT[fx_id])
		_verdict(read >= DISPLAY_MIN and read <= DISPLAY_MAX, "%s: read size %d px is within %d..%d" % [fx_id, read, DISPLAY_MIN, DISPLAY_MAX])
	_report.append("Review waters, left to right: %s (rows %d top, %d floor, of the 1000 x 1500 water)" % [", ".join(PackedStringArray(WATER_NAMES)), WATER_TOP_Y, WATER_FLOOR_Y])
	if _tex_max < TEX_PX:
		_report.append("NOTE (dependency, not counted): data/balance.json skin_particle_texture_max_px is %d, under %d. Until game-designer raises it, scripts/game/effects.gd skips these textures (Classic is shown) and SkinCatalog.art_errors() reports them. Merge this after that change." % [_tex_max, TEX_PX])
	_report.append("")


# ----------------------------------------------------------------------------------------------- tints

func _check_tints() -> void:
	_report.append("E4 tints (data/skins.json; dE is CIE76; a tint must be at least %.0f from the limit red and the bloom wash)" % SIGNAL_DE_MIN)
	for fx_id: String in FX_ORDER:
		var raw: Array = _item(fx_id).get("tints", [])
		_verdict(raw.size() >= 1 and raw.size() <= 3, "%s: %d tint(s)" % [fx_id, raw.size()])
		for tint: Color in _tints(fx_id):
			var red: float = _de(tint, LIMIT_RED)
			var wash: float = minf(_de(tint, BLOOM_GREEN), _de(tint, BLOOM_LIGHT))
			_verdict(red >= SIGNAL_DE_MIN and wash >= SIGNAL_DE_MIN, "%s #%s: dE to limit red %.1f, to the bloom wash %.1f; INFO dE to the golden pop gold %.1f" % [fx_id, tint.to_html(false).to_upper(), red, wash, _de(tint, BLOOM_GOLD)])
	_report.append("")


# ----------------------------------------------------------------------------------------------- icons

func _check_icons() -> void:
	_report.append("Icons (unchanged since SOU-205; style sheet 11, 20.1): canvas, painted box (live area x and y 16..112 at 128), colours outside <defs>, byte copy in assets/ui/art/m6/")
	for name: String in ICONS:
		_check_icon(name, ["#2B2D42"], 128, true)
	_check_icon("card_equipped_check", ["#2B2D42", "#FFC531", "#FFFFFF"], 128, true)
	_check_icon("card_equipped_ring", ["#2B2D42", "#FFC531", "#FFFFFF"], 232, false)
	for name: String in ICON_CANDIDATE.values():
		var img: Image = _svg(SRC + "candidates/" + name + ".svg", 1.0)
		_report.append("INFO candidate %s: painted %s" % [name, str(img.get_used_rect())])
	_report.append("")


func _check_icon(name: String, allowed: Array, canvas: int, live_area: bool) -> void:
	var path: String = SRC + "icons/" + name + ".svg"
	var text: String = FileAccess.get_file_as_string(path)
	var img: Image = _svg(path, 1.0)
	var used: Rect2i = img.get_used_rect()
	var ok: bool = img.get_width() == canvas
	if live_area:
		ok = ok and used.position.x >= 15 and used.position.y >= 15 and used.end.x <= 113 and used.end.y <= 113
	var body: String = text
	var defs_end: int = text.find("</defs>")
	if defs_end >= 0:
		body = text.substr(defs_end)
	var svg_start: int = body.find("<svg")
	if svg_start >= 0:
		body = body.substr(svg_start)
	var colours: PackedStringArray = []
	var rx: RegEx = RegEx.create_from_string("#[0-9A-Fa-f]{6}")
	for m: RegExMatch in rx.search_all(body):
		var hex: String = m.get_string().to_upper()
		if not colours.has(hex):
			colours.append(hex)
		if not allowed.has(hex):
			ok = false
	var copy: String = FileAccess.get_file_as_string(UI_OUT + name + ".svg")
	var same: bool = copy == text
	ok = ok and same
	_verdict(ok, "%s: %d x %d, painted %s, colours %s, copy in assets/ui/art/m6/ identical %s" % [name, img.get_width(), img.get_height(), str(used), ", ".join(colours), str(same)])


# ---------------------------------------------------------------------------------------------- sheets

## THE REVIEW SHEET: one row per texture; the texture at 1:1 on grey, then for each water a panel with Classic's
## bubble at 25 and 38 px and the texture at 28, 36, 48 and 64 px (tints in turn).
func _sizes_sheet(textures: Dictionary, water_y: int, path: String) -> void:
	var row_h: int = 140
	var panel_w: int = 340
	var rows: Array[Array] = []
	for fx_id: String in FX_ORDER:
		var list: Array = textures.get(fx_id, [])
		for i: int in list.size():
			rows.append([fx_id, list[i]])
	var canvas: Image = Image.create(10 + 132 + WATER_FILES.size() * (panel_w + 10) + 10, 10 + rows.size() * (row_h + 10), false, Image.FORMAT_RGBA8)
	canvas.fill(SHEET_BG)
	var classic_sizes: Array[int] = [_classic_px("clownfish"), _classic_px("whale")]
	for r: int in rows.size():
		var fx_id: String = rows[r][0]
		var tex: Image = rows[r][1]
		var y: int = 10 + r * (row_h + 10)
		canvas.fill_rect(Rect2i(10, y + (row_h - 132) / 2, 132, 132), GREY_PANEL)
		_put(canvas, tex, Vector2i(12, y + (row_h - 128) / 2))
		var tints: Array[Color] = _tints(fx_id)
		for wi: int in WATER_FILES.size():
			var px0: int = 10 + 132 + 10 + wi * (panel_w + 10)
			_put(canvas, _water_strip(_waters[wi], water_y, panel_w, row_h), Vector2i(px0, y))
			var x: int = px0 + 10
			for size: int in classic_sizes:
				var bubble: Image = _classic_tex.duplicate() as Image
				bubble.resize(size, size, Image.INTERPOLATE_BILINEAR)
				_tint(bubble, Color.WHITE, CLASSIC_ALPHA)
				_put(canvas, bubble, Vector2i(x, y + (row_h - size) / 2))
				x += size + 8
			x += 14
			for k: int in DISPLAY_SIZES.size():
				var size: int = DISPLAY_SIZES[k]
				var s: Image = _scaled(tex, size)
				_tint(s, tints[k % tints.size()], SKIN_ALPHA)
				_put(canvas, s, Vector2i(x, y + (row_h - size) / 2))
				x += size + 10
	_save(canvas, path)


## Illustrative still (not the engine's motion): a clownfish with 12 particles around it at the effect's read size.
func _ring_sheet(textures: Dictionary) -> void:
	var rows: int = 1 + FX_ORDER.size()
	var canvas: Image = Image.create(10 + WATER_FILES.size() * (RING_FRAME + 10), 10 + rows * (RING_FRAME + 10), false, Image.FORMAT_RGBA8)
	canvas.fill(SHEET_BG)
	var radius: float = _radius_px("clownfish")
	for row: int in rows:
		var tex: Array[Image] = []
		var tints: Array[Color] = []
		var size: int = _classic_px("clownfish")
		var alpha: float = CLASSIC_ALPHA
		if row == 0:
			tex.append(_classic_tex)
			tints.append(Color.WHITE)
		else:
			var fx_id: String = FX_ORDER[row - 1]
			for img: Image in textures.get(fx_id, []):
				tex.append(img)
			tints = _tints(fx_id)
			size = int(READ_AT[fx_id])
			alpha = SKIN_ALPHA
		if tex.is_empty():
			_error("ring: no textures for row %d" % row)
			continue
		for wi: int in WATER_FILES.size():
			var frame: Image = _water_strip(_waters[wi], 300, RING_FRAME, RING_FRAME)
			var centre: Vector2 = Vector2(RING_FRAME, RING_FRAME) * 0.5
			_piece(frame, "clownfish", 2.0 * radius, centre)
			for i: int in _count:
				var dir: Vector2 = Vector2.from_angle(TAU * float(i) / float(_count))
				var pos: Vector2 = centre + dir * (radius + 36.0)
				var s: Image = _scaled(tex[i % tex.size()], size)
				_tint(s, tints[i % tints.size()], alpha)
				_put(frame, s, Vector2i(int(round(pos.x)) - size / 2, int(round(pos.y)) - size / 2))
			_put(canvas, frame, Vector2i(10 + wi * (RING_FRAME + 10), 10 + row * (RING_FRAME + 10)))
	_save(canvas, REVIEW + "fx2_ring.png")


## One row per effect: before and after at 1:1 on grey, then on the Classic water before at its old game size and
## after at the read size and at 64 px (first tint).
func _before_after_sheet(textures: Dictionary, before: Dictionary) -> void:
	var row_h: int = 140
	var water_w: int = 560
	var canvas: Image = Image.create(10 + 4 * 135 + 10 + water_w + 10, 10 + FX_ORDER.size() * (row_h + 10), false, Image.FORMAT_RGBA8)
	canvas.fill(SHEET_BG)
	# The old 64 px texture was drawn at half the Classic scale: a 25 px box at a clownfish merge.
	var old_size: int = _classic_px("clownfish")
	for r: int in FX_ORDER.size():
		var fx_id: String = FX_ORDER[r]
		var y: int = 10 + r * (row_h + 10)
		var old: Array = before.get(fx_id, [])
		var now: Array = textures.get(fx_id, [])
		var cells: Array[Image] = []
		for img: Image in old:
			var big: Image = img.duplicate() as Image
			big.resize(128, 128, Image.INTERPOLATE_NEAREST)
			cells.append(big)
		for img: Image in now:
			cells.append(img)
		for i: int in cells.size():
			canvas.fill_rect(Rect2i(10 + i * 135, y + (row_h - 132) / 2, 132, 132), GREY_PANEL)
			_put(canvas, cells[i], Vector2i(12 + i * 135, y + (row_h - 128) / 2))
		var wx: int = 10 + 4 * 135 + 10
		_put(canvas, _water_strip(_waters[0], 600, water_w, row_h), Vector2i(wx, y))
		var tint: Color = _tints(fx_id)[0]
		var x: int = wx + 14
		var groups: Array[Array] = [[old, old_size], [now, int(READ_AT[fx_id])], [now, DISPLAY_MAX]]
		for g: Array in groups:
			var list: Array = g[0]
			var size: int = g[1]
			for img: Image in list:
				var s: Image = _scaled(img, size)
				_tint(s, tint, SKIN_ALPHA)
				_put(canvas, s, Vector2i(x, y + (row_h - size) / 2))
				x += size + 10
			x += 30
	_save(canvas, REVIEW + "fx2_before_after.png")


## One row per effect: A1, A2 and B at 1:1 on grey, then all three at the read size on each water (top), tint 1.
func _candidates_sheet(textures: Dictionary) -> void:
	var row_h: int = 140
	var panel_w: int = 210
	var canvas: Image = Image.create(10 + 3 * 135 + 10 + WATER_FILES.size() * (panel_w + 10), 10 + FX_ORDER.size() * (row_h + 10), false, Image.FORMAT_RGBA8)
	canvas.fill(SHEET_BG)
	for r: int in FX_ORDER.size():
		var fx_id: String = FX_ORDER[r]
		var y: int = 10 + r * (row_h + 10)
		var all: Array[Image] = []
		for img: Image in textures.get(fx_id, []):
			all.append(img)
		for img: Image in textures.get(fx_id + "_b", []):
			all.append(img)
		for i: int in all.size():
			canvas.fill_rect(Rect2i(10 + i * 135, y + (row_h - 132) / 2, 132, 132), GREY_PANEL)
			_put(canvas, all[i], Vector2i(12 + i * 135, y + (row_h - 128) / 2))
		var size: int = int(READ_AT[fx_id])
		var tint: Color = _tints(fx_id)[0]
		for wi: int in WATER_FILES.size():
			var px0: int = 10 + 3 * 135 + 10 + wi * (panel_w + 10)
			_put(canvas, _water_strip(_waters[wi], WATER_TOP_Y, panel_w, row_h), Vector2i(px0, y))
			var x: int = px0 + 14
			for img: Image in all:
				var s: Image = _scaled(img, size)
				_tint(s, tint, SKIN_ALPHA)
				_put(canvas, s, Vector2i(x, y + (row_h - size) / 2))
				x += size + 16
	_save(canvas, REVIEW + "fx2_candidates.png")


# --------------------------------------------------------------------------------------------- helpers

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


## The Classic bubble texture, copied from Effects._make_bubble_texture().
func _classic_bubble() -> Image:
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


func _fail(text: String) -> void:
	_verdict(false, text)


func _error(text: String) -> void:
	push_error("export_fx: " + text)
	_report.append("ERROR " + text)
	_errors += 1
