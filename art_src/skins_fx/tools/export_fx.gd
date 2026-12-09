extends SceneTree
## SOU-205 (M6-05: merge effects, icons, card parts) task-local exporter, review renderer and preflight.
## An artwork production script (game-artist, kind 3). It is deterministic: no random numbers, no network, no clock.
## It reads only:
##   - res://art_src/skins_fx/**;
##   - the M1 to M4 icon sources in res://art_src/icons/;
##   - res://art_src/pool_bg/standard/water.svg;
##   - the Classic creature PNGs in res://assets/creatures/;
##   - res://assets/ui/art/m6/ (to check the byte copies);
##   - res://data/skins.json and res://data/balance.json;
##   - the SOU-205 sources of the textures SOU-209 shrank, kept in res://art_src/review/SOU-M6-fix2/before/.
## It writes only into res://assets/skins/fx/ and res://art_src/review/SOU-M6-fix2/ (SOU-209 moved the review output
## there from SOU-M6-05/). The game never loads it (art_src/ has a .gdignore). It does not integrate the effects:
## M6-08 wires them into scripts/game/effects.gd.
##
## SOU-209 (S17 of tools/check_skin.gd, m6-design 4.8): each texture's drawn area (sum of alpha, fitted into
## Classic's 32 px bubble box) must not exceed Classic's bubble. The exporter now fails a texture above
## COVERAGE_SHARE_MAX of Classic, so every texture keeps a margin under the tool's limit.
##
## Run from the repository root, then import (the permission layer does not allow `godot --script` for game-artist,
## so the Board runs it):
##   godot --headless --path . --script res://art_src/skins_fx/tools/export_fx.gd
##   godot --headless --path . --import
##
## Writes:
##   assets/skins/fx/<fx_id>/<texture>.png
##       the 8 particle textures, 64 x 64, white and greys, alpha at most 0.9
##   art_src/review/SOU-M6-fix2/fx_splash.png
##       rows Classic, Sparkle Burst, Confetti Pop, Pearl Shimmer and Tide Ribbons. Each row has 6 frames of 400:
##       a clownfish merge at 1:1 (radius 93 px) at t 0, 0.15, 0.3 and 0.45 s, then a whale merge (radius 243 px) at
##       t 0.15 and 0.3 s, scaled 0.4. All frames are on the standard water. The motion copies bubble_ring() of
##       scripts/game/effects.gd
##   art_src/review/SOU-M6-fix2/fx_splash_before.png
##       the same frames with the SOU-205 textures (before SOU-209), for the before/after comparison
##   art_src/review/SOU-M6-fix2/before_after.png
##       one row per texture SOU-209 changed: before and after at 2x nearest on grey, then before and after in the
##       effect's first tint at 64 px and at the game sizes 25 px and 38 px on the water; the drawn area of each
##       (S17, px2 in Classic's box) is in preflight.txt
##   art_src/review/SOU-M6-fix2/fx_candidates.png
##       the same frames as fx_splash for the four B candidates (one texture each, the effect's own tints)
##   art_src/review/SOU-M6-fix2/fx_textures.png
##       one row per effect. Each texture (A1, A2, B) is shown at 2x nearest on grey. Each A texture is shown in
##       each tint at 64 px and at the game sizes 25 px and 38 px, on the water
##   art_src/review/SOU-M6-fix2/icons_sheet.png
##       each icon at 128, 96, 64, 48 and 32 on cream, on a 104 px chip, and its B candidate at 96 and 48. Then
##       the menu row of five (168 x 140), the three chips, and three skin cards (equipped, new, locked)
##   art_src/review/SOU-M6-fix2/preflight.txt
##       the measured numbers
## Exit code 1 on any read or write error or failed check. The images are written first.

const SRC: String = "res://art_src/skins_fx/"
const OUT_FX: String = "res://assets/skins/fx/"
const REVIEW: String = "res://art_src/review/SOU-M6-fix2/"
## SOU-209: the SOU-205 sources of the textures it shrank (byte copies), for the before/after sheet.
const BEFORE: String = "res://art_src/review/SOU-M6-fix2/before/"
const BEFORE_FX: Dictionary = {
	"fx_confetti_pop": ["confetti_square"],
	"fx_pearl_shimmer": ["pearl_bead", "pearl_pair"],
	"fx_tide_ribbons": ["ribbon_s", "ribbon_curl"],
}
const UI_OUT: String = "res://assets/ui/art/m6/"
const DATA: String = "res://data/skins.json"
const BALANCE: String = "res://data/balance.json"
const CREATURES: String = "res://assets/creatures/"
const WATER: String = "res://art_src/pool_bg/standard/water.svg"

## Effect id -> its two textures (art_src/skins_fx/<fx_id>/<name>.svg), in the order the engine alternates them.
const FX: Dictionary = {
	"fx_sparkle_burst": ["sparkle_star", "sparkle_twinkle"],
	"fx_confetti_pop": ["confetti_disc", "confetti_square"],
	"fx_pearl_shimmer": ["pearl_bead", "pearl_pair"],
	"fx_tide_ribbons": ["ribbon_s", "ribbon_curl"],
}
const FX_ORDER: Array[String] = ["fx_sparkle_burst", "fx_confetti_pop", "fx_pearl_shimmer", "fx_tide_ribbons"]
const FX_CANDIDATE: Dictionary = {
	"fx_sparkle_burst": "sparkle_b_star5",
	"fx_confetti_pop": "confetti_b_strip",
	"fx_pearl_shimmer": "pearl_b_ring",
	"fx_tide_ribbons": "ribbon_b_wave",
}
## One-colour navy icons (style sheet 11, 20.1) and their B candidates.
const ICONS: Array[String] = ["chip_creatures", "chip_pools", "chip_effects", "menu_skins"]
const ICON_CANDIDATE: Dictionary = {
	"chip_creatures": "chip_creatures_b_ladder",
	"chip_pools": "chip_pools_b_tank",
	"chip_effects": "chip_effects_b_ring",
	"menu_skins": "menu_skins_b_shell",
}
## Colour glyph card parts (style sheet 20.1).
const CARD_PARTS: Array[String] = ["card_equipped_check", "card_equipped_ring"]

const NAVY: Color = Color("#2B2D42")
const GOLD: Color = Color("#FFC531")
const CREAM: Color = Color("#FFF3D6")
const SKY: Color = Color("#BFE9FF")
const GREY_PANEL: Color = Color("#7A8A99")
const SHEET_BG: Color = Color("#FBEFD5")
## E4: the signals an effect tint must not use.
const LIMIT_RED: Color = Color("#FF5C5C")
const BLOOM_GREEN: Color = Color("#C9F25C")
const BLOOM_LIGHT: Color = Color("#E4FA8C")
## The bloom golden pop (scripts/game/effects.gd BLOOM_GOLD): reported, not a hard rule of E4.
const BLOOM_GOLD: Color = Color("#FFD35C")
const SIGNAL_DE_MIN: float = 10.0

## Classic splash (scripts/game/effects.gd): a 32 px white bubble at modulate alpha 0.8.
const CLASSIC_TEX: int = 32
const CLASSIC_ALPHA: float = 0.8
## A skin texture is 64 px drawn at half the Classic scale, so it covers the same screen box as the 32 px bubble.
const SKIN_DRAW_FACTOR: float = 0.5
## The skin particles' modulate alpha in the mock (the texture carries the 0.9 cap; README, engine note).
const SKIN_ALPHA: float = 1.0
## SOU-209: a texture's drawn area (alpha-weighted coverage in Classic's box, as S17 of tools/check_skin.gd) may be at
## most this share of Classic's bubble, so it keeps a 10 % margin under the tool's limit (100 %).
const COVERAGE_SHARE_MAX: float = 0.9
const FX_KB_MAX: float = 200.0
const FRAME: int = 400

var _errors: int = 0
var _fails: int = 0
var _written: int = 0
var _report: PackedStringArray = []
var _skins: Dictionary = {}
var _balance: Variant = null
var _count: int = 12
var _lifetime: float = 0.6
var _speed: float = 18.0
var _px_per_unit: float = 10.0
var _tex_max: int = 64
var _alpha_max: float = 0.9
var _water: Image = null
var _classic_tex: Image = null
## SOU-209: texture name -> its SOU-205 render (before), for the before/after sheet.
var _before_imgs: Dictionary = {}


func _initialize() -> void:
	for dir: String in [REVIEW, OUT_FX]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	if not _load_data():
		_finish()
		return
	_water = _svg(WATER, 1.0)
	_classic_tex = _classic_bubble()
	_report.append("SOU-205 (M6-05) preflight, re-run for SOU-209 (S17 drawn area). Numbers read from data/balance.json: merge_particles %d, lifetime %.2f s, speed %.1f units/s, %.1f px per unit; skin_particle_texture_max_px %d, skin_particle_alpha_max %.2f." % [_count, _lifetime, _speed, _px_per_unit, _tex_max, _alpha_max])
	_report.append("")
	var textures: Dictionary = _export_textures()
	var before: Dictionary = _before_textures(textures)
	_check_tints()
	_check_icons()
	_fx_splash_sheet(textures, false, REVIEW + "fx_splash.png")
	_fx_splash_sheet(before, false, REVIEW + "fx_splash_before.png")
	_before_after_sheet(textures)
	_fx_splash_sheet(textures, true, REVIEW + "fx_candidates.png")
	_fx_texture_sheet(textures)
	_icons_sheet()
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
	_lifetime = _number("merge_particle_lifetime")
	_speed = _number("merge_particle_speed")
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


## A creature's collider radius in px at the 1080 base (balance.json creatures, 10 px per unit).
func _radius_px(species: String) -> float:
	var list: Variant = _find(_balance, "creatures")
	if typeof(list) == TYPE_ARRAY:
		for c: Variant in list:
			if typeof(c) == TYPE_DICTIONARY and str(c.get("id", "")) == species:
				return float(c["radius"]) * _px_per_unit
	_error("balance.json has no creature '%s'" % species)
	return 90.0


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

## Renders every effect texture to assets/skins/fx/<id>/<name>.png and checks it (E2, data checks).
## Returns { "<fx_id>": [Image, Image], "<fx_id>_b": [Image] }.
func _export_textures() -> Dictionary:
	var out: Dictionary = {}
	var classic: Dictionary = _measure(_classic_tex, CLASSIC_ALPHA)
	_report.append("E2 reference, Classic bubble (32 px, modulate alpha %.1f): footprint %d px, alpha-weighted coverage %.1f px." % [CLASSIC_ALPHA, int(classic["footprint"]), float(classic["coverage"])])
	_report.append("A skin texture (64 px) is drawn at %.1f x the Classic scale, so its on-screen footprint is footprint x %.2f." % [SKIN_DRAW_FACTOR, SKIN_DRAW_FACTOR * SKIN_DRAW_FACTOR])
	_report.append("")
	for fx_id: String in FX_ORDER:
		var dir: String = OUT_FX + fx_id + "/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
		var images: Array[Image] = []
		var bytes: int = 0
		for name: String in FX[fx_id]:
			var img: Image = _svg(SRC + fx_id + "/" + name + ".svg", 1.0)
			_check_texture(fx_id + "/" + name, img, classic, true)
			var path: String = dir + name + ".png"
			_save(img, path)
			var f: FileAccess = FileAccess.open(path, FileAccess.READ)
			if f != null:
				bytes += f.get_length()
				f.close()
			images.append(img)
		var kb: float = bytes / 1024.0
		_verdict(kb <= FX_KB_MAX, "%s: %d textures, %.1f KB on disk (budget %.0f KB, 13.1 item 4)" % [fx_id, images.size(), kb, FX_KB_MAX])
		var art: String = str(_item(fx_id).get("art", ""))
		_verdict(art == "assets/skins/fx/%s/" % fx_id, "%s: skins.json 'art' is '%s'" % [fx_id, art])
		out[fx_id] = images
		var cand: Image = _svg(SRC + "candidates/" + str(FX_CANDIDATE[fx_id]) + ".svg", 1.0)
		_check_texture("candidate " + str(FX_CANDIDATE[fx_id]), cand, classic, false)
		var cands: Array[Image] = [cand]
		out[fx_id + "_b"] = cands
		_report.append("")
	return out


## SOU-209: the effects as they were before it (the SOU-205 sources in BEFORE for the textures it changed, the current
## texture otherwise), keyed like _export_textures(). Reports each changed texture's drawn area before and after.
## Never written to assets/.
func _before_textures(textures: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var classic: Dictionary = _measure(_classic_tex, CLASSIC_ALPHA)
	var k: float = SKIN_DRAW_FACTOR * SKIN_DRAW_FACTOR
	_report.append("SOU-209 before/after, S17 drawn area (px2 in Classic's %d px box; Classic %.1f; tools/check_skin.gd fails above 100 %%):" % [CLASSIC_TEX, float(classic["coverage"])])
	for fx_id: String in FX_ORDER:
		var after: Array = textures.get(fx_id, [])
		var images: Array[Image] = []
		var names: Array = FX[fx_id]
		for i: int in names.size():
			var name: String = names[i]
			var now: Image = after[i] if i < after.size() else null
			if not BEFORE_FX.get(fx_id, []).has(name):
				images.append(now)
				continue
			var old: Image = _svg(BEFORE + name + ".svg", 1.0)
			images.append(old)
			_before_imgs[name] = old
			var a_old: float = float(_measure(old, 1.0)["coverage"]) * SKIN_ALPHA * k
			var a_new: float = float(_measure(now, 1.0)["coverage"]) * SKIN_ALPHA * k if now != null else 0.0
			_report.append("    %s/%s: %.1f (%.0f %%) -> %.1f (%.0f %%)" % [fx_id, name, a_old, 100.0 * a_old / float(classic["coverage"]), a_new, 100.0 * a_new / float(classic["coverage"])])
		out[fx_id] = images
	_report.append("")
	return out


## SOU-209: one row per changed texture: before | after at 2x nearest on grey, then before and after in the effect's
## first tint at 64 px and at the clownfish and whale game sizes, on the standard water.
func _before_after_sheet(textures: Dictionary) -> void:
	var rows: Array[Array] = []
	for fx_id: String in FX_ORDER:
		for name: String in BEFORE_FX.get(fx_id, []):
			rows.append([fx_id, name])
	var row_h: int = 150
	var canvas: Image = Image.create(980, row_h * rows.size() + 10, false, Image.FORMAT_RGBA8)
	canvas.fill(SHEET_BG)
	var sizes: Array[int] = [64, int(round(32.0 * clampf(_radius_px("whale") / 120.0, 0.35, 1.2))), int(round(32.0 * clampf(_radius_px("clownfish") / 120.0, 0.35, 1.2)))]
	for r: int in rows.size():
		var fx_id: String = rows[r][0]
		var name: String = rows[r][1]
		var y: int = 10 + r * row_h
		var after_list: Array = textures.get(fx_id, [])
		var idx: int = (FX[fx_id] as Array).find(name)
		if not _before_imgs.has(name) or idx < 0 or idx >= after_list.size():
			_error("before/after: no images for %s" % name)
			continue
		var pair: Array[Image] = [_before_imgs[name], after_list[idx]]
		for i: int in 2:
			canvas.fill_rect(Rect2i(10 + i * 135, y, 130, 130), GREY_PANEL)
			var big: Image = pair[i].duplicate() as Image
			big.resize(128, 128, Image.INTERPOLATE_NEAREST)
			_put(canvas, big, Vector2i(11 + i * 135, y + 1))
		var water: Image = Image.create(690, row_h - 20, false, Image.FORMAT_RGBA8)
		water.blit_rect(_water, Rect2i(150, 600, 690, row_h - 20), Vector2i.ZERO)
		_put(canvas, water, Vector2i(280, y))
		var tint: Color = _tints(fx_id)[0]
		var x: int = 295
		for size: int in sizes:
			for i: int in 2:
				var s: Image = pair[i].duplicate() as Image
				s.resize(size, size, Image.INTERPOLATE_BILINEAR)
				_tint(s, tint, SKIN_ALPHA)
				_put(canvas, s, Vector2i(x, y + (row_h - 20 - size) / 2))
				x += size + 8
			x += 40
	_save(canvas, REVIEW + "before_after.png")


func _measure(img: Image, alpha_mod: float) -> Dictionary:
	var footprint: int = 0
	var coverage: float = 0.0
	var max_a: float = 0.0
	var grey: bool = true
	for py: int in img.get_height():
		for px: int in img.get_width():
			var c: Color = img.get_pixel(px, py)
			var a: float = c.a * alpha_mod
			if a > 0.02:
				footprint += 1
				if absf(c.r - c.g) > 0.02 or absf(c.g - c.b) > 0.02:
					grey = false
			coverage += a
			max_a = maxf(max_a, a)
	return {"footprint": footprint, "coverage": coverage, "max_alpha": max_a, "grey": grey, "used": img.get_used_rect()}


func _check_texture(label: String, img: Image, classic: Dictionary, counts: bool) -> void:
	var m: Dictionary = _measure(img, 1.0)
	var k: float = SKIN_DRAW_FACTOR * SKIN_DRAW_FACTOR
	var fp: float = float(m["footprint"]) * k
	var cov: float = float(m["coverage"]) * SKIN_ALPHA * k
	var lines: PackedStringArray = [
		"%s: %d x %d, painted %s, max alpha %.3f, white/grey only %s" % [label, img.get_width(), img.get_height(), str(m["used"]), float(m["max_alpha"]), str(m["grey"])],
		"    on screen: footprint %.0f px (%.0f %% of Classic); S17 drawn area %.1f px2 (%.0f %% of Classic's %.1f, limit here %.0f %%)" % [fp, 100.0 * fp / maxf(float(classic["footprint"]), 1.0), cov, 100.0 * cov / maxf(float(classic["coverage"]), 0.001), float(classic["coverage"]), 100.0 * COVERAGE_SHARE_MAX],
	]
	if not counts:
		_report.append("INFO " + "\n".join(lines))
		return
	var ok: bool = img.get_width() <= _tex_max and img.get_height() <= _tex_max
	ok = ok and float(m["max_alpha"]) <= _alpha_max + 0.5 / 255.0
	ok = ok and bool(m["grey"])
	ok = ok and fp <= float(classic["footprint"])
	ok = ok and cov <= float(classic["coverage"]) * COVERAGE_SHARE_MAX
	_verdict(ok, "\n".join(lines))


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
	_report.append("Icons (style sheet 11, 20.1): canvas, painted box (live area x and y 16..112 at 128), colours outside <defs>, byte copy in assets/ui/art/m6/")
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

## Rows: Classic, then each effect (candidates = false) or each B candidate (true). Six frames of FRAME px each.
func _fx_splash_sheet(textures: Dictionary, candidates: bool, path: String) -> void:
	var rows: int = 1 + FX_ORDER.size()
	var canvas: Image = Image.create(FRAME * 6, FRAME * rows, false, Image.FORMAT_RGBA8)
	canvas.fill(SHEET_BG)
	var small: float = _radius_px("clownfish")
	var big: float = _radius_px("whale")
	for row: int in rows:
		var tex: Array[Image] = []
		var tints: Array[Color] = []
		var classic: bool = row == 0
		if classic:
			tex.append(_classic_tex)
			tints.append(Color.WHITE)
		else:
			var fx_id: String = FX_ORDER[row - 1]
			var key: String = fx_id + "_b" if candidates else fx_id
			for img: Image in textures.get(key, []):
				tex.append(img)
			tints = _tints(fx_id)
		if tex.is_empty():
			_error("no textures for row %d" % row)
			continue
		var times: Array[float] = [0.0, 0.15, 0.3, 0.45]
		for col: int in 4:
			var frame: Image = _frame("clownfish", small, FRAME, times[col], tex, tints, classic)
			_put(canvas, frame, Vector2i(col * FRAME, row * FRAME))
		var big_times: Array[float] = [0.15, 0.3]
		for col: int in 2:
			var frame: Image = _frame("whale", big, 1000, big_times[col], tex, tints, classic)
			frame.resize(FRAME, FRAME, Image.INTERPOLATE_LANCZOS)
			_put(canvas, frame, Vector2i((4 + col) * FRAME, row * FRAME))
	_save(canvas, path)


## A size x size crop of the standard water with the merged piece at the centre and the splash at time t.
func _frame(species: String, radius_px: float, size: int, t: float, tex: Array[Image], tints: Array[Color], classic: bool) -> Image:
	var w: int = mini(size, _water.get_width())
	var crop: Rect2i = Rect2i((_water.get_width() - w) / 2, 300, w, mini(size, _water.get_height() - 300))
	var frame: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	frame.fill(SHEET_BG)
	frame.blit_rect(_water, crop, Vector2i.ZERO)
	var centre: Vector2 = Vector2(size, size) * 0.5
	_piece(frame, species, 2.0 * radius_px, centre)
	_splash(frame, centre, radius_px, t, tex, tints, classic)
	return frame


## bubble_ring() of scripts/game/effects.gd at time t: particle i leaves the rim at angle TAU * i / count, eases out
## (quad) to rim + dir * travel + (0, -0.4 travel), fades linearly from its modulate alpha and shrinks to 0.4.
## A skin alternates its textures and tints by index.
func _splash(canvas: Image, centre: Vector2, radius_px: float, t: float, tex: Array[Image], tints: Array[Color], classic: bool) -> void:
	var travel: float = _speed * _px_per_unit * _lifetime
	var base_scale: float = clampf(radius_px / 120.0, 0.35, 1.2)
	var f: float = clampf(t / _lifetime, 0.0, 1.0)
	var move: float = 1.0 - (1.0 - f) * (1.0 - f)
	var scale_now: float = base_scale * lerpf(1.0, 0.4, f)
	var alpha: float = (CLASSIC_ALPHA if classic else SKIN_ALPHA) * (1.0 - f)
	var factor: float = 1.0 if classic else SKIN_DRAW_FACTOR
	for i: int in _count:
		var dir: Vector2 = Vector2.from_angle(TAU * float(i) / float(_count))
		var start: Vector2 = centre + dir * radius_px
		var target: Vector2 = start + dir * travel + Vector2(0.0, -travel * 0.4)
		var pos: Vector2 = start.lerp(target, move)
		var src: Image = tex[i % tex.size()]
		var px: int = int(round(src.get_width() * scale_now * factor))
		if px < 2:
			continue
		var img: Image = src.duplicate() as Image
		img.resize(px, px, Image.INTERPOLATE_BILINEAR)
		_tint(img, tints[i % tints.size()], alpha)
		_put(canvas, img, Vector2i(int(round(pos.x)) - px / 2, int(round(pos.y)) - px / 2))


## One row per effect: each texture at 2x nearest on grey, then each A texture in each tint at 64 px and at the game
## sizes of a clownfish (32 x 0.775 = 25 px) and a whale (32 x 1.2 = 38 px) merge, on the water.
func _fx_texture_sheet(textures: Dictionary) -> void:
	var row_h: int = 150
	var canvas: Image = Image.create(1500, row_h * FX_ORDER.size() + 10, false, Image.FORMAT_RGBA8)
	canvas.fill(SHEET_BG)
	var water: Image = Image.create(1080, row_h - 10, false, Image.FORMAT_RGBA8)
	water.blit_rect(_water, Rect2i(0, 600, 1000, row_h - 10), Vector2i.ZERO)
	water.blit_rect(_water, Rect2i(0, 600, 80, row_h - 10), Vector2i(1000, 0))
	var sizes: Array[int] = [64, int(round(32.0 * clampf(_radius_px("clownfish") / 120.0, 0.35, 1.2))), int(round(32.0 * clampf(_radius_px("whale") / 120.0, 0.35, 1.2)))]
	for row: int in FX_ORDER.size():
		var fx_id: String = FX_ORDER[row]
		var y: int = 10 + row * row_h
		var all: Array[Image] = []
		for img: Image in textures.get(fx_id, []):
			all.append(img)
		for img: Image in textures.get(fx_id + "_b", []):
			all.append(img)
		for i: int in all.size():
			canvas.fill_rect(Rect2i(10 + i * 135, y, 130, 130), GREY_PANEL)
			var big: Image = all[i].duplicate() as Image
			big.resize(128, 128, Image.INTERPOLATE_NEAREST)
			_put(canvas, big, Vector2i(11 + i * 135, y + 1))
		_put(canvas, water, Vector2i(415, y))
		var x: int = 425
		var a_tex: Array[Image] = []
		for img: Image in textures.get(fx_id, []):
			a_tex.append(img)
		for size: int in sizes:
			for tint: Color in _tints(fx_id):
				for img: Image in a_tex:
					# 64 = the texture itself; the game sizes are 32 px x the bubble scale (the 64 px texture at half
					# the Classic scale).
					var s: Image = img.duplicate() as Image
					s.resize(size, size, Image.INTERPOLATE_BILINEAR)
					_tint(s, tint, SKIN_ALPHA)
					_put(canvas, s, Vector2i(x, y + (row_h - 10 - size) / 2))
					x += size + 6
			x += 18
	_save(canvas, REVIEW + "fx_textures.png")


func _icons_sheet() -> void:
	var canvas: Image = Image.create(1200, 1560, false, Image.FORMAT_RGBA8)
	canvas.fill(SHEET_BG)
	var y: int = 10
	var rows: Array[String] = []
	for name: String in ICONS:
		rows.append(name)
	rows.append("card_equipped_check")
	for name: String in rows:
		var x: int = 10
		canvas.fill_rect(Rect2i(x, y, 128 + 96 + 64 + 48 + 32 + 60, 140), CREAM)
		x += 10
		for size: int in [128, 96, 64, 48, 32]:
			var icon: Image = _svg(SRC + "icons/" + name + ".svg", float(size) / 128.0)
			_put(canvas, icon, Vector2i(x, y + 6 + (128 - size) / 2))
			x += size + 10
		x += 20
		_rrect(canvas, Rect2i(x, y + 18, 104, 104), 52.0, CREAM, NAVY, 4.0)
		var chip: Image = _svg(SRC + "icons/" + name + ".svg", 0.5)
		_put(canvas, chip, Vector2i(x + 20, y + 38))
		x += 124
		if ICON_CANDIDATE.has(name):
			canvas.fill_rect(Rect2i(x, y, 96 + 48 + 30, 140), Color("#EDE3CC"))
			var b96: Image = _svg(SRC + "candidates/" + str(ICON_CANDIDATE[name]) + ".svg", 0.75)
			_put(canvas, b96, Vector2i(x + 10, y + 22))
			var b48: Image = _svg(SRC + "candidates/" + str(ICON_CANDIDATE[name]) + ".svg", 0.375)
			_put(canvas, b48, Vector2i(x + 116, y + 46))
		y += 150
	# The menu row of five (m6-design 3.2): 168 x 140 plates, gaps 28, icons at 80 (labels are set by the UI).
	y += 10
	canvas.fill_rect(Rect2i(0, y, 1200, 200), SKY)
	var menu: Array[String] = ["res://art_src/icons/menu_shop.svg", "res://art_src/icons/menu_book.svg", "res://art_src/icons/m4/menu_aquarium.svg", SRC + "icons/menu_skins.svg", "res://art_src/icons/settings.svg"]
	for i: int in menu.size():
		var bx: int = 124 + i * (168 + 28)
		_rrect(canvas, Rect2i(bx, y + 30, 168, 140), 32.0, CREAM, NAVY, 6.0)
		var icon: Image = _svg(menu[i], 80.0 / 128.0)
		_put(canvas, icon, Vector2i(bx + 44, y + 44))
	y += 210
	# The three chips (m6-design 3.3): round, at least 96 px; icons at 64.
	canvas.fill_rect(Rect2i(0, y, 1200, 140), SKY)
	for i: int in 3:
		var cx: int = 420 + i * 130
		_rrect(canvas, Rect2i(cx, y + 18, 104, 104), 52.0, CREAM, NAVY, 4.0)
		var icon: Image = _svg(SRC + "icons/" + ICONS[i] + ".svg", 0.5)
		_put(canvas, icon, Vector2i(cx + 20, y + 38))
	y += 150
	# Three skin cards (m6-design 6.1): Equipped (ring + check), New (tag_new), Earned locked (navy silhouette, lock).
	canvas.fill_rect(Rect2i(0, y, 1200, 330), SKY)
	for i: int in 3:
		var card: Rect2i = Rect2i(150 + i * 320, y + 25, 232, 280)
		_rrect(canvas, card, 44.0, CREAM, NAVY, 6.0)
		_piece(canvas, "clownfish", 150.0, Vector2(card.position.x + 116, card.position.y + 120), i == 2)
		if i == 0:
			_put(canvas, _svg(SRC + "icons/card_equipped_ring.svg", 1.0), card.position)
			_put(canvas, _svg(SRC + "icons/card_equipped_check.svg", 56.0 / 128.0), Vector2i(card.end.x - 66, card.position.y + 10))
		elif i == 1:
			_put(canvas, _svg("res://art_src/icons/tag_new.svg", 48.0 / 128.0), Vector2i(card.end.x - 60, card.position.y + 12))
		else:
			_rrect(canvas, Rect2i(card.position.x + 84, card.position.y + 186, 64, 64), 32.0, CREAM, NAVY, 3.0)
			_put(canvas, _svg("res://art_src/icons/lock.svg", 40.0 / 128.0), Vector2i(card.position.x + 96, card.position.y + 198))
	y += 340
	# Every new icon and the check at 48 and 32 in greyscale, side by side (the dark-shape test).
	canvas.fill_rect(Rect2i(0, y, 1200, 80), CREAM)
	var x2: int = 20
	for name: String in rows:
		for size: int in [48, 32]:
			var icon: Image = _svg(SRC + "icons/" + name + ".svg", float(size) / 128.0)
			_grey(icon)
			_put(canvas, icon, Vector2i(x2, y + 16 + (48 - size) / 2))
			x2 += size + 12
		x2 += 30
	_save(canvas, REVIEW + "icons_sheet.png")


# --------------------------------------------------------------------------------------------- helpers

## A creature as the engine draws it (bubble_back, base, bubble_front, eyes_open), at a collider diameter in px
## (sprite = 512 x collider / 400, style sheet 8). `locked`: the base alone with its RGB set to navy (style sheet 20.6).
func _piece(canvas: Image, species: String, collider_px: float, centre: Vector2, locked: bool = false) -> void:
	var size: int = int(round(512.0 * collider_px / 400.0))
	var layers: Array[String] = ["base"]
	if not locked:
		layers = ["bubble_back", "base", "bubble_front", "eyes_open"]
	for layer: String in layers:
		var img: Image = _png(CREATURES + species + "_" + layer + ".png")
		if img == null:
			return
		img.resize(size, size, Image.INTERPOLATE_LANCZOS)
		if locked:
			for py: int in img.get_height():
				for px: int in img.get_width():
					var c: Color = img.get_pixel(px, py)
					img.set_pixel(px, py, Color(NAVY, c.a))
		_put(canvas, img, Vector2i(int(round(centre.x)) - size / 2, int(round(centre.y)) - size / 2))


## A rounded rectangle with a border (anti-aliased signed distance).
func _rrect(canvas: Image, rect: Rect2i, radius: float, fill: Color, border: Color, border_w: float) -> void:
	var c: Vector2 = Vector2(rect.position) + Vector2(rect.size) * 0.5
	var half: Vector2 = Vector2(rect.size) * 0.5
	for py: int in range(maxi(rect.position.y, 0), mini(rect.end.y, canvas.get_height())):
		for px: int in range(maxi(rect.position.x, 0), mini(rect.end.x, canvas.get_width())):
			var p: Vector2 = Vector2(px + 0.5, py + 0.5)
			var q: Vector2 = (p - c).abs() - half + Vector2(radius, radius)
			var d: float = Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - radius
			var cover: float = clampf(0.5 - d, 0.0, 1.0)
			if cover <= 0.0:
				continue
			var t: float = clampf(d + border_w + 0.5, 0.0, 1.0)
			var col: Color = fill.lerp(border, t)
			canvas.set_pixel(px, py, canvas.get_pixel(px, py).blend(Color(col, col.a * cover)))


func _grey(img: Image) -> void:
	for py: int in img.get_height():
		for px: int in img.get_width():
			var c: Color = img.get_pixel(px, py)
			var l: float = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
			img.set_pixel(px, py, Color(l, l, l, c.a))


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
