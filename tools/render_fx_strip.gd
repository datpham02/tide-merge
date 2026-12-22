extends SceneTree
## Merge effect strips (SOU-222; m6-design.md 4.5): a 6-frame strip of every merge effect of data/skins.json and
## of Classic, at the same moments (0, 0.2, ... 1.0 s after the merge), so the motions can be compared side by
## side. One PNG per effect and one sheet of all of them (Classic first), written to the folder given:
##
##   godot --headless --path . --script res://tools/render_fx_strip.gd -- --out=art_src/review/SOU-222/
##
## (default `user://fx_strips/`). It runs headless: the frames are composed on the CPU from the effect's own
## textures, tints and the same motion functions the game uses (Effects.FxProfile), not captured from a window.
## The merge is the Effects preview's (the result piece of the `merge_effect` category preview, a clownfish of
## r 54 at 1080 px width), its ring drawn faintly, at 1080 px width (10 px per pool unit). Classic is drawn as
## effects.gd draws it (Effects.bubble_ring). The motion is exact; the pixels are a plain bilinear blend, so the
## strip shows the motion and the size, not the final on-device anti-aliasing.
##
## SOU-250 (phase4-effects.md parts 2, 6 and 15 B11): Classic is drawn from `fx_bubble.png` with its 18 px floor and
## the burst ring under it, from the same pure functions the game moves its pooled sprites with
## (Effects.classic_offset, classic_scale_at, classic_alpha_at, burst_ring_diameter). Two more modes:
##
##   godot --headless --path . --script res://tools/render_fx_strip.gd -- --effect=classic --out=art_src/review/SOU-250/
##   godot --headless --path . --script res://tools/render_fx_strip.gd -- --effect=whale --out=art_src/review/SOU-250/
##
## `--effect=classic` writes only the Classic strip (6 frames at 0, 0.2, ... 1.0 s). `--effect=whale` writes the blue
## whale celebration (`fx_strip_whale.png`): 6 frames of 1080 x 1920 at 0, 0.3, ... 1.5 s on the mock pile of
## data/skins.json (the pool tableau's 7 creatures, popped smallest first, the blue whale last), with the whale-mode
## WaveSweepView mesh and foam, the rising sparkles, the caption (glyphs from the game's font) and the whale's double
## ring, composed on the CPU (`Whale`). The pool behind them is a plain backdrop of the tank's water colours, not
## PoolView's drawing.
##
## SOU-251 (phase4-effects.md parts 4 and 5; 15 B13 to B16): four more modes, 6 frames each, on the same mock pile
## and backdrop (`Power`):
##
##   godot --headless --path . --script res://tools/render_fx_strip.gd -- --effect=combo --out=art_src/review/SOU-251/
##   godot --headless --path . --script res://tools/render_fx_strip.gd -- --effect=pop --out=art_src/review/SOU-251/
##   godot --headless --path . --script res://tools/render_fx_strip.gd -- --effect=shrink --out=art_src/review/SOU-251/
##   godot --headless --path . --script res://tools/render_fx_strip.gd -- --effect=sweep --out=art_src/review/SOU-251/
##
## `combo`: a merge's score pop at combo 1, 2, 3, 4 and 7 and a bloom's doubled pop, each 0.1 s after the merge (720 px
## crops of the tank round the merge). `pop` and `shrink`: the armed target ring at its pulse's peak, then the use at
## 0, 0.04, 0.08, 0.16, 0.32 s (Pop) or 0, 0.06, 0.12, 0.18, 0.24 s (Shrink), 720 px crops round the target. `sweep`:
## the whole 1080 x 1920 frame at 0.1, 0.25, 0.4, 0.55, 0.7 and 0.85 s (the block, its foam, the Classic pops of the
## plankton and shrimp it passes, and the "WAVE" total at the end).
##
## SOU-252 (phase4-effects.md parts 7, 9, 11 and 12; 15 B17, B18, B23, B24, B26): five more modes, 6 frames each
## (`Signals`):
##
##   godot --headless --path . --script res://tools/render_fx_strip.gd -- --effect=limit --out=art_src/review/SOU-252/
##   godot --headless --path . --script res://tools/render_fx_strip.gd -- --effect=tide_turn --out=art_src/review/SOU-252/
##   godot --headless --path . --script res://tools/render_fx_strip.gd -- --effect=drop --out=art_src/review/SOU-252/
##   godot --headless --path . --script res://tools/render_fx_strip.gd -- --effect=sink --out=art_src/review/SOU-252/
##   godot --headless --path . --script res://tools/render_fx_strip.gd -- --effect=level_clear --out=art_src/review/SOU-252/
##
## `limit`: 1080 x 420 crops round the line: calm, the warning at 0, 0.125, 0.25 and 0.375 s of its pulse, and the
## warning under Reduce Motion. `tide_turn`: 240 px round the indicator shown 3 x: 0.1 s before a low-tide turn, then 0,
## 0.1, 0.2, 0.3 and 0.4 s after it. `drop`: whole frames of a shrimp falling (0.1, 0.25 s), just before its first
## contact and 0.06, 0.15, 0.28 s after it. `sink`: whole frames at 0, 0.1, 0.2, 0.3, 0.36 and 0.4 s of the wait.
## `level_clear`: whole frames at 0, 0.2, ... 1.0 s of the celebration.

func _initialize() -> void:
	var out: String = Strip.DEFAULT_OUT
	var effect: String = "all"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		elif arg.begins_with("--effect="):
			effect = arg.trim_prefix("--effect=")
	var report: PackedStringArray = []
	var errors: PackedStringArray = []
	var written: PackedStringArray = []
	match effect:
		"whale":
			var whale: Whale = Whale.new()
			written = whale.render_to(out)
			report = whale.report
			errors = whale.errors
		"classic":
			var strip: Strip = Strip.new()
			written = strip.render_classic_to(out)
			report = strip.report
			errors = strip.errors
		"combo", "pop", "shrink", "sweep":
			var power: Power = Power.new()
			written = power.render_effect_to(effect, out)
			report = power.report
			errors = power.errors
		"limit", "tide_turn", "drop", "sink", "level_clear":
			var signals: Signals = Signals.new()
			written = signals.render_signals_to(effect, out)
			report = signals.report
			errors = signals.errors
		"all":
			var strip: Strip = Strip.new()
			written = strip.render_all(out)
			report = strip.report
			errors = strip.errors
		_:
			errors.append("unknown --effect=%s (classic, whale, combo, pop, shrink, sweep, limit, tide_turn, drop, sink, level_clear or all)" % effect)
	for line: String in report:
		print(line)
	for line: String in errors:
		printerr(line)
	quit(0 if not written.is_empty() and errors.is_empty() else 1)


## The renderer, usable from tests: `Strip.new()`, then `render(id)` (one strip Image) or `render_all(folder)`.
class Strip:
	extends RefCounted

	const DEFAULT_OUT: String = "user://fx_strips/"
	const CLASSIC_ID: String = "fx_classic"
	const FRAMES: int = 6
	## The moment of frame k is k x FRAME_STEP_S seconds after the merge (the longest allowed lifetime is 1.2 s).
	const FRAME_STEP_S: float = 0.2
	## A tile is this many px square (at 1080 px width), the merge point at its centre: room for the 300 px reach
	## past the ring on every side.
	const TILE: int = 720
	## Space between tiles and rows.
	const GAP: int = 6
	const BACKGROUND: Color = Color("#2A6FB8")
	const GAP_COLOUR: Color = Color("#0E2140")
	const RING_COLOUR: Color = Color(1, 1, 1, 0.25)
	## The merge's ring when the preview data does not give one (the clownfish of the Effects preview).
	const FALLBACK_RING: float = 54.0

	var balance: Balance = Balance.load_default()
	var catalog: SkinCatalog = SkinCatalog.load_default()
	var ring: float = FALLBACK_RING
	var report: PackedStringArray = []
	var errors: PackedStringArray = []


	func _init() -> void:
		var root: Variant = JSON.parse_string(FileAccess.get_file_as_string(SkinCatalog.PATH))
		if root is Dictionary:
			for category: Variant in (root as Dictionary).get("categories", []):
				if category is Dictionary and str((category as Dictionary).get("id", "")) == SkinCatalog.CATEGORY_MERGE_EFFECT:
					var result: Variant = ((category as Dictionary).get("preview", {}) as Dictionary).get("result", {})
					if result is Dictionary and (result as Dictionary).has("r"):
						ring = float((result as Dictionary)["r"])


	## Every effect id in sheet order: Classic, then the file's order.
	func effect_ids() -> Array[String]:
		var ids: Array[String] = [catalog.default_of(SkinCatalog.CATEGORY_MERGE_EFFECT)]
		for skin_id: String in catalog.ids_in(SkinCatalog.CATEGORY_MERGE_EFFECT):
			if not ids.has(skin_id):
				ids.append(skin_id)
		return ids


	## Writes only the Classic strip into `folder` (B11); returns the file written.
	func render_classic_to(folder: String) -> PackedStringArray:
		var written: PackedStringArray = []
		var global_dir: String = Strip.global_folder(folder)
		DirAccess.make_dir_recursive_absolute(global_dir)
		var classic_id: String = catalog.default_of(SkinCatalog.CATEGORY_MERGE_EFFECT)
		var row: Image = render(classic_id)
		if row == null:
			return written
		var file: String = global_dir + "fx_strip_%s.png" % classic_id
		if row.save_png(file) == OK:
			written.append(file)
			report.append("render_fx_strip: Classic, frames at %s s, ring r %.0f px -> %s" % [", ".join(_moments()), ring, file])
		else:
			errors.append("cannot write %s" % file)
		return written


	## A folder argument as an absolute path ending in "/".
	static func global_folder(folder: String) -> String:
		var dir: String = folder if folder.ends_with("/") else folder + "/"
		return ProjectSettings.globalize_path(dir) if dir.contains("://") else dir


	func _moments() -> PackedStringArray:
		var moments: PackedStringArray = []
		for seconds: float in frame_seconds():
			moments.append("%.1f" % seconds)
		return moments


	## Writes one strip per effect and the sheet into `folder`; returns the files written.
	func render_all(folder: String) -> PackedStringArray:
		var written: PackedStringArray = []
		var global_dir: String = Strip.global_folder(folder)
		DirAccess.make_dir_recursive_absolute(global_dir)
		var rows: Array[Image] = []
		for skin_id: String in effect_ids():
			var row: Image = render(skin_id)
			if row == null:
				continue
			rows.append(row)
			var file: String = global_dir + "fx_strip_%s.png" % skin_id
			if row.save_png(file) == OK:
				written.append(file)
			else:
				errors.append("cannot write %s" % file)
		if rows.is_empty():
			return written
		var sheet: Image = Image.create(rows[0].get_width(), rows.size() * (TILE + GAP) - GAP, false, Image.FORMAT_RGBA8)
		sheet.fill(GAP_COLOUR)
		for index: int in rows.size():
			sheet.blit_rect(rows[index], Rect2i(Vector2i.ZERO, rows[index].get_size()), Vector2i(0, index * (TILE + GAP)))
		var sheet_file: String = global_dir + "fx_strips.png"
		if sheet.save_png(sheet_file) == OK:
			written.append(sheet_file)
		else:
			errors.append("cannot write %s" % sheet_file)
		var moments: PackedStringArray = []
		for seconds: float in frame_seconds():
			moments.append("%.1f" % seconds)
		report.append("render_fx_strip: %d effects, frames at %s s, ring r %.0f px -> %s" % [rows.size(),
			", ".join(moments), ring, global_dir])
		return written


	## The moments of the FRAMES frames, in seconds after the merge.
	func frame_seconds() -> Array[float]:
		var result: Array[float] = []
		for k: int in FRAMES:
			result.append(FRAME_STEP_S * float(k))
		return result


	## The strip of one effect: FRAMES tiles left to right. null (and an error) when the effect cannot be drawn.
	func render(skin_id: String) -> Image:
		var strip: Image = Image.create(FRAMES * (TILE + GAP) - GAP, TILE, false, Image.FORMAT_RGBA8)
		strip.fill(GAP_COLOUR)
		var particles: Callable
		if catalog.is_default(skin_id):
			particles = _classic_particles
			report.append("%s: Classic, %d bubbles (fx_bubble, %.0f px) + 1 burst ring (%.1f r to %.1f r, %.2f s), %.2f s" % [
				skin_id, balance.get_int("merge_particles"), Effects.classic_side(ring, 1.0), Effects.BURST_FROM_X,
				Effects.MERGE_BURST_TO_X, Effects.MERGE_BURST_S, balance.get_float("merge_particle_lifetime")])
		else:
			var profile: Effects.FxProfile = Effects.FxProfile.from_data(catalog.fx_block(skin_id),
				balance.values.get("skin_fx_motion_params", {}))
			var textures: Array[Image] = _textures(skin_id)
			if profile == null or textures.is_empty():
				errors.append("%s: no motion profile or no textures" % skin_id)
				return null
			var tints: Array[Color] = _tints(skin_id)
			particles = _profile_particles.bind(profile, textures, tints)
			report.append("%s: %s, %d particles, %.2f s, %d to %d px" % [skin_id, profile.motion, profile.count,
				profile.lifetime, int(profile.size_min), int(profile.size_max)])
		var k: int = 0
		for seconds: float in frame_seconds():
			var tile: Image = Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
			tile.fill(BACKGROUND)
			_draw_ring(tile, Vector2(TILE, TILE) * 0.5, ring)
			for p: Dictionary in particles.call(seconds):
				draw_particle(tile, p["image"], Vector2(TILE, TILE) * 0.5 + p["position"], p["side"], p["rotation"],
					p["colour"])
			strip.blit_rect(tile, Rect2i(0, 0, TILE, TILE), Vector2i(k * (TILE + GAP), 0))
			k += 1
		return strip


	## The particles of a profile at `seconds`: none once its lifetime is over (as the game: nothing outlives it).
	func _profile_particles(seconds: float, profile: Effects.FxProfile, textures: Array[Image], tints: Array[Color]) -> Array[Dictionary]:
		var result: Array[Dictionary] = []
		if seconds >= profile.lifetime:
			return result
		var t: float = seconds / profile.lifetime
		var ppu: float = Effects.reference_px_per_unit(balance)
		var factor: float = Effects.merge_size_factor(ring, balance.get_float("skin_fx_size_small_merge_x"))
		for index: int in profile.count:
			var angle: float = profile.angle_of(index)
			var colour: Color = tints[index % tints.size()] if not tints.is_empty() else Color.WHITE
			colour.a = profile.alpha_at(index, t)
			result.append({
				"image": textures[index % textures.size()],
				"position": profile.position_at(index, angle, ring, ppu, t),
				"side": profile.size_of(index) * factor * profile.scale_at(index, t),
				"rotation": profile.rotation_at(index, angle, ring, ppu, t),
				"colour": colour,
			})
		return result


	## Classic's merge splash at `seconds`, as Effects.merge_splash draws it on the 1080 px screen: the burst ring
	## first (under the bubbles; 1.8 r to 3.0 r over 0.25 s, alpha 0.7 to 0), then the 12 bubbles of `fx_bubble.png`
	## at white 1.0 (ease-out travel with the rise, linear shrink to 0.4 and linear fade from 1.0, part 2).
	func _classic_particles(seconds: float) -> Array[Dictionary]:
		return Strip.classic_splash(balance, Effects.reference_px_per_unit(balance), Vector2.ZERO, ring, seconds, true)


	## The particles of a Classic splash of a piece of `radius` at `at`, `seconds` after it, on a screen of `ppu`
	## px per pool unit (positions absolute): the burst ring (when `with_ring`) and `merge_particles` bubbles.
	static func classic_splash(bal: Balance, ppu: float, at: Vector2, radius: float, seconds: float, with_ring: bool) -> Array[Dictionary]:
		var result: Array[Dictionary] = []
		if with_ring and seconds < Effects.MERGE_BURST_S:
			result.append(burst_ring_particle(at, radius, Effects.BURST_FROM_X, Effects.MERGE_BURST_TO_X, Effects.MERGE_BURST_S, seconds))
		var lifetime: float = bal.get_float("merge_particle_lifetime")
		var travel: float = ppu * bal.get_float("merge_particle_speed") * lifetime
		var size_scale: float = ppu / Effects.reference_px_per_unit(bal)
		result.append_array(classic_ring(at, radius, travel, bal.get_int("merge_particles"), 0.0, lifetime,
			Effects.classic_side(radius, size_scale), seconds))
		return result


	## One Classic ring of `count` bubbles (Effects._ring's motion) at `seconds`; none once `lifetime` is over.
	static func classic_ring(at: Vector2, ring_px: float, travel: float, count: int, angle_offset: float, lifetime: float, side: float, seconds: float) -> Array[Dictionary]:
		var result: Array[Dictionary] = []
		if seconds < 0.0 or seconds >= lifetime:
			return result
		var t: float = seconds / lifetime
		var colour: Color = Color(1, 1, 1, Effects.classic_alpha_at(t))
		for index: int in count:
			result.append({
				"image": Strip.bubble_image(),
				"position": at + Effects.classic_offset(index, count, ring_px, travel, t, angle_offset),
				"side": side * Effects.classic_scale_at(t),
				"rotation": 0.0,
				"colour": colour,
			})
		return result


	## A burst ring (Effects.burst_ring) at `seconds`: its drawn side is the canvas, the ring 100 px of 128.
	static func burst_ring_particle(at: Vector2, radius: float, from_x: float, to_x: float, lifetime: float, seconds: float) -> Dictionary:
		var t: float = clampf(seconds / lifetime, 0.0, 1.0)
		var diameter: float = Effects.burst_ring_diameter(radius, from_x, to_x, t)
		return {
			"image": Strip.burst_ring_image(),
			"position": at,
			"side": diameter * Effects.BURST_RING_CANVAS_PX / Effects.BURST_RING_CANVAS_DIAMETER,
			"rotation": 0.0,
			"colour": Color(1, 1, 1, Effects.burst_ring_alpha(Effects.BURST_ALPHA, t)) if seconds < lifetime else Color(1, 1, 1, 0),
		}


	static var _bubble: Image = null
	static var _burst: Image = null
	static var _sparkle: Image = null


	## The game's textures as images (the PNG files the imports read).
	static func bubble_image() -> Image:
		if _bubble == null:
			_bubble = Strip.load_png(Effects.BUBBLE_TEXTURE_PATH)
		return _bubble


	static func burst_ring_image() -> Image:
		if _burst == null:
			_burst = Strip.load_png(Effects.BURST_RING_TEXTURE_PATH)
		return _burst


	static func sparkle_image() -> Image:
		if _sparkle == null:
			_sparkle = Strip.load_png(Effects.SPARKLE_TEXTURE_PATH)
		return _sparkle


	static func load_png(path: String) -> Image:
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
		if img == null or img.is_empty():
			return Image.create(1, 1, false, Image.FORMAT_RGBA8)
		img.convert(Image.FORMAT_RGBA8)
		return img


	## The effect's PNGs in file-name order (as Effects.set_merge_effect loads them).
	func _textures(skin_id: String) -> Array[Image]:
		var result: Array[Image] = []
		var folder: String = catalog.art_path(skin_id)
		if folder.is_empty() or not DirAccess.dir_exists_absolute(folder):
			return result
		var names: Array[String] = []
		for file_name: String in DirAccess.get_files_at(folder):
			if file_name.get_extension().to_lower() == "png":
				names.append(file_name)
		names.sort()
		for file_name: String in names:
			var img: Image = Image.load_from_file(ProjectSettings.globalize_path(folder.path_join(file_name)))
			if img != null and not img.is_empty():
				img.convert(Image.FORMAT_RGBA8)
				result.append(img)
			if result.size() >= Effects.FX_TEXTURES_MAX:
				break
		return result


	func _tints(skin_id: String) -> Array[Color]:
		var result: Array[Color] = []
		for hex: String in catalog.tints(skin_id):
			if Color.html_is_valid(hex) and Color.html(hex).to_html(false) != Effects.LIMIT_RED.to_html(false):
				result.append(Color(Color.html(hex), 1.0))
		return result


	func _draw_ring(tile: Image, centre: Vector2, radius: float) -> void:
		var steps: int = maxi(int(TAU * radius), 8)
		for step: int in steps:
			var p: Vector2 = centre + Vector2.from_angle(TAU * float(step) / float(steps)) * radius
			var x: int = int(p.x)
			var y: int = int(p.y)
			if x >= 0 and y >= 0 and x < tile.get_width() and y < tile.get_height():
				tile.set_pixel(x, y, tile.get_pixel(x, y).blend(RING_COLOUR))


	## Draws `img` centred at `at`, its longer side `side` px, turned by `rotation`, multiplied by `colour`
	## (alpha included), over `tile` (bilinear sampling, "over" blending).
	static func draw_particle(tile: Image, img: Image, at: Vector2, side: float, rotation: float, colour: Color) -> void:
		if side <= 0.0 or colour.a <= 0.0:
			return
		var w: int = img.get_width()
		var h: int = img.get_height()
		var k: float = side / float(maxi(w, h))
		var half: float = 0.5 * sqrt(float(w * w + h * h)) * k + 1.0
		var x0: int = maxi(int(floor(at.x - half)), 0)
		var x1: int = mini(int(ceil(at.x + half)), tile.get_width() - 1)
		var y0: int = maxi(int(floor(at.y - half)), 0)
		var y1: int = mini(int(ceil(at.y + half)), tile.get_height() - 1)
		var cos_r: float = cos(-rotation)
		var sin_r: float = sin(-rotation)
		for y: int in range(y0, y1 + 1):
			for x: int in range(x0, x1 + 1):
				var d: Vector2 = Vector2(float(x) + 0.5 - at.x, float(y) + 0.5 - at.y)
				# Back into the texture: undo the turn, then the scale.
				var u: float = (d.x * cos_r - d.y * sin_r) / k + float(w) * 0.5 - 0.5
				var v: float = (d.x * sin_r + d.y * cos_r) / k + float(h) * 0.5 - 0.5
				if u < -1.0 or v < -1.0 or u > float(w) or v > float(h):
					continue
				var texel: Color = _bilinear(img, u, v)
				if texel.a <= 0.0:
					continue
				var src: Color = Color(texel.r * colour.r, texel.g * colour.g, texel.b * colour.b, texel.a * colour.a)
				tile.set_pixel(x, y, tile.get_pixel(x, y).blend(src))


	static func _bilinear(img: Image, u: float, v: float) -> Color:
		var x: int = int(floor(u))
		var y: int = int(floor(v))
		var fx: float = u - float(x)
		var fy: float = v - float(y)
		var top: Color = _texel(img, x, y).lerp(_texel(img, x + 1, y), fx)
		var bottom: Color = _texel(img, x, y + 1).lerp(_texel(img, x + 1, y + 1), fx)
		return top.lerp(bottom, fy)


	static func _texel(img: Image, x: int, y: int) -> Color:
		if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
			return Color(0, 0, 0, 0)
		return img.get_pixel(x, y)


## The blue whale celebration strip (phase4-effects.md part 6, 15 B11): `Whale.new()`, then `render_frame(s)` (one
## 1080 x 1920 Image), `render()` (the strip) or `render_to(folder)`. Every moving value comes from the functions the
## game uses: Effects (the rings, the burst rings, the sparkles, the caption's scale and alpha, Classic's box),
## WaveSweepView (the whale-mode mesh, its colours, its fade and the foam boxes) and the game's timings (the pop
## order smallest first, spaced `whale_clear_duration` x i / n; the 0.08 s shrink). Drawn in the game's order: the
## pool, the pieces still in it, the burst rings, the wave, the shrinking ghosts, the bubbles and sparkles, the
## caption on top. The burst rings, bubbles and sparkles are clipped to the water body as the game's
## Effects.tank_clip clips them (Effects.water_body_polygon as the mask).
class Whale:
	extends RefCounted

	const WIDTH: int = 1080
	const HEIGHT: int = 1920
	const FRAMES: int = 6
	const FRAME_STEP_S: float = 0.3
	const GAP: int = 6
	const FILE_NAME: String = "fx_strip_whale.png"
	const GAP_COLOUR: Color = Color("#0E2140")
	## The backdrop: a sky above the tank, its water (PoolView's colours), the glass and the surface line.
	const SKY_TOP: Color = Color("#1D5FA8")
	const SKY_BOTTOM: Color = Color("#3C8FD6")
	const GLASS: Color = Color(0.917647, 0.964706, 0.972549, 0.55)
	const SURFACE: Color = Color(1, 1, 1, 0.9)
	## The wave mesh is rasterised at 1 / WAVE_RASTER_SHARE of the frame, then scaled up (a smooth gradient).
	const WAVE_RASTER_SHARE: int = 2

	var balance: Balance = Balance.load_default()
	var layout: PoolLayout = null
	var report: PackedStringArray = []
	var errors: PackedStringArray = []
	## The mock pile, smallest first (the pop order): {id, size, at, r, pop_s}.
	var pile: Array[Dictionary] = []
	var glyphs_drawn: int = 0
	var _creatures: Dictionary = {}
	var _backdrop: Image = null
	var _mask: Image = null
	var _glyph_pages: Dictionary = {}


	func _init() -> void:
		layout = PoolLayout.new(balance, Vector2(WIDTH, HEIGHT))
		var root: Variant = JSON.parse_string(FileAccess.get_file_as_string(SkinCatalog.PATH))
		var pieces: Array = []
		if root is Dictionary:
			for category: Variant in (root as Dictionary).get("categories", []):
				if category is Dictionary and str((category as Dictionary).get("id", "")) == SkinCatalog.CATEGORY_POOL_THEME:
					var preview: Dictionary = (category as Dictionary).get("preview", {})
					pieces = (preview.get("pieces", []) as Array).duplicate()
		if pieces.is_empty():
			errors.append("no pool tableau in %s" % SkinCatalog.PATH)
			return
		# The tableau sits on its own floor (the lowest piece bottom); it is moved down onto the tank's floor.
		var mock_floor: float = 0.0
		for entry: Variant in pieces:
			mock_floor = maxf(mock_floor, float((entry as Dictionary)["y"]) + float((entry as Dictionary)["r"]))
		pieces.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["r"]) < float(b["r"]))
		var duration: float = balance.get_float("whale_clear_duration")
		for index: int in pieces.size():
			var entry: Dictionary = pieces[index]
			var creature: String = str(entry["id"])
			var size: int = 0
			for code: int in range(1, balance.max_size() + 1):
				if balance.creature_id(code) == creature:
					size = code
			pile.append({
				"id": creature, "size": size, "r": float(entry["r"]),
				"at": Vector2(float(entry["x"]), float(entry["y"]) + layout.floor_y - mock_floor),
				"pop_s": duration * float(index) / float(pieces.size()),
			})


	## The moments of the frames, in seconds after the celebration starts.
	func frame_seconds() -> Array[float]:
		var result: Array[float] = []
		for k: int in FRAMES:
			result.append(FRAME_STEP_S * float(k))
		return result


	## The bonus the mock pile would score (whale_clear_bonus + whale_clear_per_piece x its pieces).
	func bonus() -> int:
		return balance.get_int("whale_clear_bonus") + balance.get_int("whale_clear_per_piece") * pile.size()


	## Writes the whale strip into `folder`; returns the file written.
	func render_to(folder: String) -> PackedStringArray:
		var written: PackedStringArray = []
		var global_dir: String = Strip.global_folder(folder)
		DirAccess.make_dir_recursive_absolute(global_dir)
		var strip: Image = render()
		if strip == null:
			return written
		var file: String = global_dir + FILE_NAME
		if strip.save_png(file) == OK:
			written.append(file)
		else:
			errors.append("cannot write %s" % file)
		var moments: PackedStringArray = []
		for seconds: float in frame_seconds():
			moments.append("%.1f" % seconds)
		report.append("render_fx_strip --effect=whale: %d frames of %d x %d at %s s, %d pieces (the whale pops at %.2f s), %d glyphs -> %s" % [
			FRAMES, WIDTH, HEIGHT, ", ".join(moments), pile.size(), float(pile[-1]["pop_s"]), glyphs_drawn, file])
		return written


	## The strip: FRAMES frames left to right.
	func render() -> Image:
		if pile.is_empty():
			return null
		var strip: Image = Image.create(FRAMES * (WIDTH + GAP) - GAP, HEIGHT, false, Image.FORMAT_RGBA8)
		strip.fill(GAP_COLOUR)
		var k: int = 0
		for seconds: float in frame_seconds():
			var frame: Image = render_frame(seconds)
			strip.blit_rect(frame, Rect2i(0, 0, WIDTH, HEIGHT), Vector2i(k * (WIDTH + GAP), 0))
			k += 1
		if glyphs_drawn == 0:
			errors.append("the caption drew no glyph")
		return strip


	## The celebration `seconds` after it starts.
	func render_frame(seconds: float) -> Image:
		var frame: Image = _make_backdrop().duplicate() as Image
		var shrink: float = balance.get_float("merge_shrink_time")
		var duration: float = balance.get_float("whale_clear_duration")
		var ppu: float = layout.pixels_per_unit
		var size_scale: float = ppu / Effects.reference_px_per_unit(balance)
		for piece: Dictionary in pile:
			if seconds < float(piece["pop_s"]):
				_draw_creature(frame, piece, 1.0)
		var rings: Array[Dictionary] = []
		var bubbles: Array[Dictionary] = []
		for piece: Dictionary in pile:
			var since: float = seconds - float(piece["pop_s"])
			if since < 0.0:
				continue
			var at: Vector2 = piece["at"]
			var radius: float = float(piece["r"])
			if is_whale(piece):
				if since < Effects.WHALE_BURST_S:
					rings.append(Strip.burst_ring_particle(at, radius, Effects.BURST_FROM_X, Effects.WHALE_BURST_TO_X, Effects.WHALE_BURST_S, since))
				var side: float = Effects.classic_side(radius, size_scale)
				bubbles.append_array(Strip.classic_ring(at, radius, Effects.WHALE_OUTER_TRAVEL_PX * size_scale,
					Effects.WHALE_RING_COUNT, 0.0, Effects.WHALE_RING_S, side, since))
				bubbles.append_array(Strip.classic_ring(at, radius * Effects.WHALE_INNER_START_X,
					Effects.WHALE_INNER_TRAVEL_PX * size_scale, Effects.WHALE_RING_COUNT, 0.5, Effects.WHALE_RING_S, side, since))
			else:
				bubbles.append_array(Strip.classic_splash(balance, ppu, at, radius, since, false))
		# Every effect sprite of the celebration is clipped to the water body (Effects.tank_clip).
		_draw_clipped(frame, rings)
		_draw_wave(frame, seconds)
		for piece: Dictionary in pile:
			var since: float = seconds - float(piece["pop_s"])
			if since >= 0.0 and since < shrink:
				_draw_creature(frame, piece, 1.0 - since / shrink)
		bubbles.append_array(_sparkles(seconds, duration, size_scale))
		_draw_clipped(frame, bubbles)
		_draw_caption(frame, seconds, duration)
		return frame


	## `particles` drawn on a clear layer, then laid over `frame` only inside the water body (the clip's mask).
	func _draw_clipped(frame: Image, particles: Array[Dictionary]) -> void:
		if particles.is_empty():
			return
		var layer: Image = Image.create(WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
		layer.fill(Color(0, 0, 0, 0))
		for p: Dictionary in particles:
			Strip.draw_particle(layer, p["image"], p["position"], p["side"], p["rotation"], p["colour"])
		frame.blend_rect_mask(layer, water_mask(), Rect2i(0, 0, WIDTH, HEIGHT), Vector2i.ZERO)


	## The clip's mask: opaque inside Effects.water_body_polygon (the pixel centres inside the convex polygon, row by
	## row), clear elsewhere.
	func water_mask() -> Image:
		if _mask != null:
			return _mask
		var polygon: PackedVector2Array = Effects.water_body_polygon(layout)
		_mask = Image.create(WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
		_mask.fill(Color(0, 0, 0, 0))
		for y: int in HEIGHT:
			var cy: float = float(y) + 0.5
			var low: float = INF
			var high: float = -INF
			for k: int in polygon.size():
				var a: Vector2 = polygon[k]
				var b: Vector2 = polygon[(k + 1) % polygon.size()]
				if (a.y <= cy and b.y > cy) or (b.y <= cy and a.y > cy):
					var x: float = a.x + (cy - a.y) / (b.y - a.y) * (b.x - a.x)
					low = minf(low, x)
					high = maxf(high, x)
			if high <= low:
				continue
			var x0: int = clampi(int(ceil(low - 0.5)), 0, WIDTH)
			var x1: int = clampi(int(floor(high - 0.5)), -1, WIDTH - 1)
			if x1 >= x0:
				_mask.fill_rect(Rect2i(x0, y, x1 - x0 + 1, 1), Color.WHITE)
		return _mask


	func is_whale(piece: Dictionary) -> bool:
		return int(piece["size"]) == balance.max_size()


	## The rising sparkles as Effects.rising_sparkles places them (with game.gd's floor and surface margins), tinted
	## `tint` (the whale's GOLD_LIGHT; the level clear's FX_WHITE).
	func _sparkles(seconds: float, duration: float, size_scale: float, tint: Color = Effects.GOLD_LIGHT) -> Array[Dictionary]:
		var result: Array[Dictionary] = []
		if seconds >= duration:
			return result
		var margin: float = Effects.SPARKLE_BOX_MAX_PX * 0.5 * size_scale
		var floor_y: float = layout.floor_y - margin
		var rise: float = floor_y - (layout.wall_top_y + margin)
		for index: int in Effects.RISING_SPARKLES:
			var own_t: float = Effects.sparkle_time_share(index, seconds, duration)
			result.append({
				"image": Strip.sparkle_image(),
				"position": Vector2(layout.left_x, floor_y) + Effects.sparkle_offset(index, Effects.RISING_SPARKLES, layout.right_x - layout.left_x, rise, seconds, duration),
				"side": Effects.sparkle_side(index) * size_scale * Effects.sparkle_scale_at(index, own_t),
				"rotation": 0.0,
				"colour": Color(tint, Effects.sparkle_alpha(index, seconds, duration)),
			})
		return result


	## The whale-mode WaveSweepView at `seconds`: its mesh (rasterised with its vertex colours and fade) and its foam.
	func _draw_wave(frame: Image, seconds: float) -> void:
		var view: WaveSweepView = (load("res://scenes/game/wave_sweep_view.tscn") as PackedScene).instantiate() as WaveSweepView
		view.setup(layout, 0.0, Callable())
		view.start_whale(balance.get_float("whale_wave_sweep_time"), layout.pixels_per_unit / Effects.reference_px_per_unit(balance))
		if seconds >= view.whale_lifetime():
			view.free()
			return
		view.set_whale_time(seconds)
		_draw_view(frame, view)
		view.free()


	## A WaveSweepView as it is now (its band, colours, fade and foam): its mesh rasterised with its vertex colours and
	## clipped to the water body, then its foam boxes on `fx_bubble`.
	func _draw_view(frame: Image, view: WaveSweepView) -> void:
		var fade: float = view.modulate.a
		var origin: Vector2 = view.position
		var share: float = float(WAVE_RASTER_SHARE)
		var layer: Image = Image.create(WIDTH / WAVE_RASTER_SHARE, HEIGHT / WAVE_RASTER_SHARE, false, Image.FORMAT_RGBA8)
		layer.fill(Color(WaveSweepView.WHALE_BODY_MID, 0.0))
		var points: PackedVector2Array = view.points()
		var colours: PackedColorArray = view.colours()
		var indices: PackedInt32Array = view.triangle_indices()
		for tri: int in range(0, indices.size(), 3):
			var a: Vector2 = (points[indices[tri]] + origin) / share
			var b: Vector2 = (points[indices[tri + 1]] + origin) / share
			var c: Vector2 = (points[indices[tri + 2]] + origin) / share
			_fill_triangle(layer, a, b, c, colours[indices[tri]], colours[indices[tri + 1]], colours[indices[tri + 2]], fade)
		layer.resize(WIDTH, HEIGHT, Image.INTERPOLATE_BILINEAR)
		# The scale-up's soft edge would spill a pixel past the water; the game's view clips to it (no vertex outside).
		frame.blend_rect_mask(layer, water_mask(), Rect2i(0, 0, WIDTH, HEIGHT), Vector2i.ZERO)
		for rect: Rect2 in view.foam_rects():
			Strip.draw_particle(frame, Strip.bubble_image(), rect.get_center() + origin, rect.size.x, 0.0,
				Color(1, 1, 1, view.foam_alpha() * fade))


	## A triangle with vertex colours, blended over `layer` (the pixel centres inside it).
	static func _fill_triangle(layer: Image, a: Vector2, b: Vector2, c: Vector2, ca: Color, cb: Color, cc: Color, fade: float) -> void:
		var area: float = (b.x - a.x) * (c.y - a.y) - (c.x - a.x) * (b.y - a.y)
		if absf(area) < 0.0001:
			return
		var x0: int = maxi(int(floor(minf(a.x, minf(b.x, c.x)))), 0)
		var x1: int = mini(int(ceil(maxf(a.x, maxf(b.x, c.x)))), layer.get_width() - 1)
		var y0: int = maxi(int(floor(minf(a.y, minf(b.y, c.y)))), 0)
		var y1: int = mini(int(ceil(maxf(a.y, maxf(b.y, c.y)))), layer.get_height() - 1)
		for y: int in range(y0, y1 + 1):
			for x: int in range(x0, x1 + 1):
				var p: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5)
				var w0: float = ((b.x - p.x) * (c.y - p.y) - (c.x - p.x) * (b.y - p.y)) / area
				var w1: float = ((c.x - p.x) * (a.y - p.y) - (a.x - p.x) * (c.y - p.y)) / area
				var w2: float = 1.0 - w0 - w1
				if w0 < -0.0001 or w1 < -0.0001 or w2 < -0.0001:
					continue
				var colour: Color = Color(
					ca.r * w0 + cb.r * w1 + cc.r * w2, ca.g * w0 + cb.g * w1 + cc.g * w2,
					ca.b * w0 + cb.b * w1 + cc.b * w2, (ca.a * w0 + cb.a * w1 + cc.a * w2) * fade)
				if colour.a <= 0.0:
					continue
				layer.set_pixel(x, y, layer.get_pixel(x, y).blend(colour))


	## A creature of the pile at `scale` of its size: the layers PieceVisual stacks (bubble back, body, open eyes,
	## bubble front) on CreatureTextures.CANVAS_SIZE for a bubble of BUBBLE_RADIUS. `alpha` multiplies its alpha and
	## `offset` moves it (the sink, SOU-252).
	func _draw_creature(frame: Image, piece: Dictionary, scale: float, alpha: float = 1.0, offset: Vector2 = Vector2.ZERO) -> void:
		var creature: String = str(piece["id"])
		if not _creatures.has(creature):
			var canvas: int = int(CreatureTextures.CANVAS_SIZE)
			var image: Image = Image.create(canvas, canvas, false, Image.FORMAT_RGBA8)
			image.fill(Color(0, 0, 0, 0))
			for layer_name: String in [CreatureTextures.LAYER_BUBBLE_BACK, CreatureTextures.LAYER_BASE, CreatureTextures.LAYER_EYES_OPEN, CreatureTextures.LAYER_BUBBLE_FRONT]:
				var part: Image = Strip.load_png(CreatureTextures.path_for(creature, layer_name))
				if part.get_width() != canvas or part.get_height() != canvas:
					continue
				image.blend_rect(part, Rect2i(0, 0, canvas, canvas), Vector2i.ZERO)
			_creatures[creature] = image
		var side: int = int(round(CreatureTextures.CANVAS_SIZE * float(piece["r"]) / CreatureTextures.BUBBLE_RADIUS * scale))
		if side < 2:
			return
		var drawn: Image = (_creatures[creature] as Image).duplicate() as Image
		drawn.resize(side, side, Image.INTERPOLATE_BILINEAR)
		if alpha <= 0.0:
			return
		if alpha < 1.0:
			for y: int in side:
				for x: int in side:
					var texel: Color = drawn.get_pixel(x, y)
					if texel.a > 0.0:
						drawn.set_pixel(x, y, Color(texel, texel.a * alpha))
		var at: Vector2 = (piece["at"] as Vector2) + offset
		frame.blend_rect(drawn, Rect2i(0, 0, side, side), Vector2i(int(round(at.x - float(side) * 0.5)), int(round(at.y - float(side) * 0.5))))


	## The pool behind the effects: a sky gradient, the tank's water (PoolView's three colours and rounded bottom
	## corners), a light glass edge and the surface line.
	func _make_backdrop() -> Image:
		if _backdrop != null:
			return _backdrop
		var image: Image = Image.create(WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
		for y: int in HEIGHT:
			image.fill_rect(Rect2i(0, y, WIDTH, 1), SKY_TOP.lerp(SKY_BOTTOM, float(y) / float(HEIGHT)))
		var top: int = int(layout.wall_top_y)
		var bottom: int = int(layout.floor_y)
		var corner: float = PoolView.CORNER_RADIUS
		var centre_y: float = layout.floor_y - corner
		for y: int in range(top, bottom):
			var share: float = float(y - top) / float(maxi(bottom - top, 1))
			var colour: Color = PoolView.WATER_MID.lerp(PoolView.WATER_BOTTOM, (share - PoolView.WATER_MID_AT) / (1.0 - PoolView.WATER_MID_AT))
			if share < PoolView.WATER_MID_AT:
				colour = PoolView.WATER_TOP.lerp(PoolView.WATER_MID, share / PoolView.WATER_MID_AT)
			var inset: float = 0.0
			if float(y) > centre_y:
				var dy: float = float(y) - centre_y
				inset = corner - sqrt(maxf(corner * corner - dy * dy, 0.0))
			var left: int = int(layout.left_x + inset)
			var right: int = int(layout.right_x - inset)
			image.fill_rect(Rect2i(left, y, right - left, 1), colour)
			image.fill_rect(Rect2i(left - 4, y, 4, 1), GLASS)
			image.fill_rect(Rect2i(right, y, 4, 1), GLASS)
		image.fill_rect(Rect2i(int(layout.left_x), top - 3, int(layout.right_x - layout.left_x), 6), SURFACE)
		_backdrop = image
		return _backdrop


	## The caption and the bonus as Effects.whale_caption lays them out (centred on the game's caption point: the
	## caption line, the gap, the number line, each text centred in its line), scaled about that point and faded by
	## Effects.whale_caption_scale / whale_caption_alpha. The glyphs come from the game's caption font.
	func _draw_caption(frame: Image, seconds: float, duration: float) -> void:
		if seconds >= duration:
			return
		var alpha: float = Effects.whale_caption_alpha(seconds, duration, false)
		var scale: float = Effects.whale_caption_scale(seconds, false)
		if alpha <= 0.0:
			return
		var at: Vector2 = Vector2(layout.centre_x, layout.wall_top_y + layout.wall_height_px * 0.5)
		var caption_h: float = Effects.whale_caption_line_height(Effects.WHALE_CAPTION_FONT_PX, Effects.WHALE_CAPTION_OUTLINE_PX)
		var number_h: float = Effects.whale_caption_line_height(Effects.WHALE_NUMBER_FONT_PX, Effects.WHALE_NUMBER_OUTLINE_PX)
		var top: float = at.y - (caption_h + Effects.WHALE_CAPTION_GAP_PX + number_h) * 0.5
		_draw_text(frame, Effects.WHALE_CAPTION_TEXT, Effects.WHALE_CAPTION_FONT_PX, Effects.WHALE_CAPTION_OUTLINE_PX,
			Effects.GOLD_LIGHT, Vector2(at.x, top + caption_h * 0.5), at, scale, alpha)
		_draw_text(frame, "+%d" % bonus(), Effects.WHALE_NUMBER_FONT_PX, Effects.WHALE_NUMBER_OUTLINE_PX,
			Effects.GOLD, Vector2(at.x, top + caption_h + Effects.WHALE_CAPTION_GAP_PX + number_h * 0.5), at, scale, alpha)


	## `text` centred on `line_centre` (a Label line, centred vertically): the outline first, then the fill, both
	## scaled by `scale` about `pivot`.
	func _draw_text(frame: Image, text: String, font_px: int, outline_px: int, fill: Color, line_centre: Vector2, pivot: Vector2, scale: float, alpha: float) -> void:
		var font: Font = Effects.caption_font()
		var ts: TextServer = TextServerManager.get_primary_interface()
		var shaped: RID = ts.create_shaped_text()
		ts.shaped_text_add_string(shaped, text, font.get_rids(), font_px)
		var width: float = ts.shaped_text_get_width(shaped)
		var ascent: float = ts.shaped_text_get_ascent(shaped)
		var descent: float = ts.shaped_text_get_descent(shaped)
		var glyphs: Array[Dictionary] = ts.shaped_text_get_glyphs(shaped)
		var baseline: Vector2 = Vector2(line_centre.x - width * 0.5, line_centre.y - (ascent + descent) * 0.5 + ascent)
		# Every glyph of both passes is rendered into the font's cache first, then the cache pages are read: a page
		# read before a later glyph lands on it would miss that glyph.
		for glyph: Dictionary in glyphs:
			var glyph_rid: RID = glyph["font_rid"]
			if glyph_rid.is_valid():
				ts.font_render_glyph(glyph_rid, Vector2i(font_px, outline_px), int(glyph["index"]))
				ts.font_render_glyph(glyph_rid, Vector2i(font_px, 0), int(glyph["index"]))
		_glyph_pages.clear()
		for pass_outline: bool in [true, false]:
			var key: Vector2i = Vector2i(font_px, outline_px if pass_outline else 0)
			var colour: Color = Color(Effects.SCORE_OUTLINE if pass_outline else fill, alpha)
			var pen: float = 0.0
			for glyph: Dictionary in glyphs:
				var rid: RID = glyph["font_rid"]
				var index: int = int(glyph["index"])
				var offset: Vector2 = glyph.get("offset", Vector2.ZERO)
				var origin: Vector2 = baseline + Vector2(pen, 0.0) + offset
				pen += float(glyph["advance"])
				if not rid.is_valid():
					continue
				var page: int = ts.font_get_glyph_texture_idx(rid, key, index)
				if page < 0:
					continue
				var uv: Rect2 = ts.font_get_glyph_uv_rect(rid, key, index)
				var glyph_size: Vector2 = ts.font_get_glyph_size(rid, key, index)
				var glyph_offset: Vector2 = ts.font_get_glyph_offset(rid, key, index)
				if uv.size.x <= 0.0 or uv.size.y <= 0.0:
					continue
				var image: Image = _glyph_page(ts, rid, key, page)
				var dest: Rect2 = Rect2(pivot + (origin + glyph_offset - pivot) * scale, glyph_size * scale)
				_draw_region(frame, image, uv, dest, colour)
				glyphs_drawn += 1
		ts.free_rid(shaped)


	func _glyph_page(ts: TextServer, rid: RID, key: Vector2i, page: int) -> Image:
		var cache_key: String = "%d/%d/%d/%d" % [rid.get_id(), key.x, key.y, page]
		if not _glyph_pages.has(cache_key):
			var source: Image = ts.font_get_texture_image(rid, key, page)
			var image: Image = source.duplicate() as Image if source != null else Image.create(1, 1, false, Image.FORMAT_RGBA8)
			if image.is_compressed():
				image.decompress()
			image.convert(Image.FORMAT_RGBA8)
			_glyph_pages[cache_key] = image
		return _glyph_pages[cache_key]


	## `region` of `image` drawn into `dest` (bilinear), multiplied by `colour`, "over" `frame`.
	static func _draw_region(frame: Image, image: Image, region: Rect2, dest: Rect2, colour: Color) -> void:
		if dest.size.x <= 0.0 or dest.size.y <= 0.0:
			return
		var x0: int = maxi(int(floor(dest.position.x)), 0)
		var x1: int = mini(int(ceil(dest.end.x)), frame.get_width() - 1)
		var y0: int = maxi(int(floor(dest.position.y)), 0)
		var y1: int = mini(int(ceil(dest.end.y)), frame.get_height() - 1)
		var kx: float = region.size.x / dest.size.x
		var ky: float = region.size.y / dest.size.y
		for y: int in range(y0, y1 + 1):
			for x: int in range(x0, x1 + 1):
				var u: float = region.position.x + (float(x) + 0.5 - dest.position.x) * kx - 0.5
				var v: float = region.position.y + (float(y) + 0.5 - dest.position.y) * ky - 0.5
				if u < region.position.x - 1.0 or v < region.position.y - 1.0 or u > region.end.x or v > region.end.y:
					continue
				var texel: Color = Strip._bilinear(image, u, v)
				if texel.a <= 0.0:
					continue
				var src: Color = Color(texel.r * colour.r, texel.g * colour.g, texel.b * colour.b, texel.a * colour.a)
				frame.set_pixel(x, y, frame.get_pixel(x, y).blend(src))


## The power-ups, the sweep and the combo (phase4-effects.md parts 4 and 5, 15 B13 to B16): `Power.new()`, then
## `render_effect(effect)` (the strip Image) or `render_effect_to(effect, folder)`. On the Whale's tank, backdrop and mock pile (the
## pool tableau of data/skins.json) plus, for the sweep, two plankton and a shrimp resting on it. Every moving value
## comes from the functions the game uses: Effects (the score pop's sizes, captions, layout and ink, Classic's ring,
## the burst ring, the inward ring, Pop's ghost scale), WaveSweepView (the sweep's mesh and foam) and HudScreen (the
## target ring's colour). The score pop's Tween is linear (TRANS_LINEAR), so its rise and fade are linear in time.
class Power:
	extends Whale

	const TILE: int = 720
	const COMBO_LEVELS: Array[int] = [1, 2, 3, 4, 7]
	const COMBO_AT_S: float = 0.1
	## Pop: the armed frame, then these moments after the tap; Shrink likewise.
	const POP_MOMENTS: Array[float] = [0.0, 0.04, 0.08, 0.16, 0.32]
	const SHRINK_MOMENTS: Array[float] = [0.0, 0.06, 0.12, 0.18, 0.24]
	const SWEEP_MOMENTS: Array[float] = [0.1, 0.25, 0.4, 0.55, 0.7, 0.85]
	## The merge of the combo frames (the tableau's clownfish), Pop's target (the crab by the left wall) and Shrink's
	## (the puffer by the right wall).
	const COMBO_PIECE: String = "clownfish"
	const POP_PIECE: String = "crab"
	const SHRINK_PIECE: String = "puffer"
	## The sweep's block: WAVE_BAND_FRACTION of game.gd (the sweep's band) and its fade WAVE_FADE_S.
	const SWEEP_BAND_FRACTION: float = 0.3
	const SWEEP_FADE_S: float = 0.15

	var sweep_pile: Array[Dictionary] = []


	func _init() -> void:
		super()
		if pile.is_empty():
			return
		var r1: float = balance.radius_units(1) * layout.pixels_per_unit
		var r2: float = balance.radius_units(2) * layout.pixels_per_unit
		sweep_pile = pile.duplicate()
		sweep_pile.append(_resting("blue_whale", 1, r1, 166.0))
		sweep_pile.append(_resting("crab", 1, r1, 10.0))
		sweep_pile.append(_resting("puffer", 2, r2, -12.0))


	## A creature of `size` and radius `r` resting on the pile's `base` piece, `dx` px right of its centre.
	func _resting(base: String, size: int, r: float, dx: float) -> Dictionary:
		var under: Dictionary = _piece(base)
		var centre: Vector2 = under["at"]
		var reach: float = float(under["r"]) + r
		var at: Vector2 = Vector2(centre.x + dx, centre.y - sqrt(maxf(reach * reach - dx * dx, 0.0)))
		return {"id": balance.creature_id(size), "size": size, "r": r, "at": at, "pop_s": 0.0}


	func _piece(creature: String) -> Dictionary:
		for piece: Dictionary in pile:
			if str(piece["id"]) == creature:
				return piece
		return pile[0]


	## Writes `fx_strip_<effect>.png` into `folder`; returns the file written.
	func render_effect_to(effect: String, folder: String) -> PackedStringArray:
		var written: PackedStringArray = []
		var global_dir: String = Strip.global_folder(folder)
		DirAccess.make_dir_recursive_absolute(global_dir)
		var strip: Image = render_effect(effect)
		if strip == null:
			return written
		var file: String = global_dir + "fx_strip_%s.png" % effect
		if strip.save_png(file) == OK:
			written.append(file)
			report.append("render_fx_strip --effect=%s: 6 frames, %d x %d -> %s" % [effect, strip.get_width(), strip.get_height(), file])
		else:
			errors.append("cannot write %s" % file)
		return written


	## The strip of `effect` (combo, pop, shrink or sweep): 6 frames left to right; null (and an error) if unknown.
	func render_effect(effect: String) -> Image:
		if pile.is_empty():
			return null
		var frames: Array[Image] = []
		match effect:
			"combo":
				for combo: int in COMBO_LEVELS:
					frames.append(combo_frame(combo, false))
				frames.append(combo_frame(3, true))
			"pop":
				frames.append(pop_frame(-1.0))
				for seconds: float in POP_MOMENTS:
					frames.append(pop_frame(seconds))
			"shrink":
				frames.append(shrink_frame(-1.0))
				for seconds: float in SHRINK_MOMENTS:
					frames.append(shrink_frame(seconds))
			"sweep":
				for seconds: float in SWEEP_MOMENTS:
					frames.append(sweep_frame(seconds))
			_:
				errors.append("unknown effect %s" % effect)
				return null
		var w: int = frames[0].get_width()
		var h: int = frames[0].get_height()
		var strip: Image = Image.create(frames.size() * (w + GAP) - GAP, h, false, Image.FORMAT_RGBA8)
		strip.fill(GAP_COLOUR)
		for k: int in frames.size():
			strip.blit_rect(frames[k], Rect2i(0, 0, w, h), Vector2i(k * (w + GAP), 0))
		return strip


	## The pile's frame without the pieces in `skip` (by creature id).
	func _pile_frame(skip: Array[String]) -> Image:
		var frame: Image = _make_backdrop().duplicate() as Image
		for piece: Dictionary in pile:
			if not skip.has(str(piece["id"])):
				_draw_creature(frame, piece, 1.0)
		return frame


	## A TILE x TILE crop of `frame` centred on `centre`, kept inside the frame.
	func _crop(frame: Image, centre: Vector2) -> Image:
		var x: int = clampi(int(round(centre.x)) - TILE / 2, 0, WIDTH - TILE)
		var y: int = clampi(int(round(centre.y)) - TILE / 2, 0, HEIGHT - TILE)
		return frame.get_region(Rect2i(x, y, TILE, TILE))


	## A merge at the tableau's clownfish COMBO_AT_S after it: the new piece popping in (0 to the peak over 60 % of
	## `merge_pop_time`), Classic's splash with its burst ring, and the score pop of `combo` (a bloom's doubled pop
	## when `bloom`: gold, the mark, 44 px, no caption).
	func combo_frame(combo: int, bloom: bool) -> Image:
		var piece: Dictionary = _piece(COMBO_PIECE)
		var at: Vector2 = piece["at"]
		var radius: float = float(piece["r"])
		var frame: Image = _pile_frame([COMBO_PIECE])
		var peak: float = balance.get_float("merge_pop_peak")
		var grow_s: float = balance.get_float("merge_pop_time") * 0.6
		_draw_creature(frame, piece, lerpf(0.0, peak, clampf(COMBO_AT_S / grow_s, 0.0, 1.0)))
		for p: Dictionary in Strip.classic_splash(balance, layout.pixels_per_unit, at, radius, COMBO_AT_S, true):
			Strip.draw_particle(frame, p["image"], p["position"], p["side"], p["rotation"], p["colour"])
		var points: int = 12 * (2 if bloom else 1)
		var font_px: int = Effects.SCORE_FONT_PX if bloom else Effects.score_font_px(combo)
		var caption: String = "" if bloom else Effects.combo_caption(combo)
		var text: String = ("+%d " + Effects.BLOOM_MARK) % points if bloom else "+%d" % points
		_draw_pop(frame, at + Vector2(0.0, -radius), text, font_px, Effects.BLOOM_GOLD if bloom else Effects.SCORE_COLOUR,
			caption, COMBO_AT_S, pile_circles(COMBO_PIECE, maxf(1.0, peak)))
		return _crop(frame, at + Vector2(0.0, -radius))


	## The pile as circles (x, y, radius) for a score pop to keep clear of, as game.gd's `_pop_obstacles`: the
	## `grown` creature at `grown_scale` (its merge pop's peak).
	func pile_circles(grown: String, grown_scale: float) -> PackedVector3Array:
		var circles: PackedVector3Array = PackedVector3Array()
		for piece: Dictionary in pile:
			var at: Vector2 = piece["at"]
			var r: float = float(piece["r"]) * (grown_scale if str(piece["id"]) == grown else 1.0)
			circles.append(Vector3(at.x, at.y, r))
		return circles


	## A score pop as Effects.score_pop lays it out, `seconds` after it started: the number line (and the caption line
	## under it) at Effects.pop_clear_centre, risen and faded linearly over `score_pop_time`.
	func _draw_pop(frame: Image, at: Vector2, text: String, font_px: int, colour: Color, caption: String, seconds: float, circles: PackedVector3Array = PackedVector3Array()) -> void:
		var duration: float = balance.get_float("score_pop_time")
		if seconds < 0.0 or seconds >= duration:
			return
		var rise: float = layout.px(balance.get_float("score_pop_rise"))
		var centre: Vector2 = Effects.pop_clear_centre(layout, at, text, font_px, caption, rise, circles)
		var t: float = seconds / duration
		var line: Vector2 = centre - Vector2(0.0, rise * t)
		var alpha: float = 1.0 - t
		_draw_text(frame, text, font_px, Effects.SCORE_OUTLINE_PX, colour, line, line, 1.0, alpha)
		if not caption.is_empty():
			var below: Vector2 = line + Vector2(0.0, Effects.pop_caption_offset(font_px))
			_draw_text(frame, caption, Effects.POP_CAPTION_FONT_PX, Effects.POP_CAPTION_OUTLINE_PX, Effects.FX_CYAN, below, below, 1.0, alpha)


	## The HUD's target ring round a piece at its pulse's peak in `peak`'s colour (HudScreen._draw_target_rings).
	func _draw_target_ring(frame: Image, piece: Dictionary, peak: Color) -> void:
		var radius: float = float(piece["r"]) + UiTokens.TARGET_RING_GAP + 4.0
		_draw_band(frame, piece["at"], radius, UiTokens.TARGET_RING_WIDTH + 6.0, UiTokens.NAVY)
		_draw_band(frame, piece["at"], radius, UiTokens.TARGET_RING_WIDTH, HudScreen.target_ring_colour(peak, 1.0))


	## An anti-aliased circle band of `width` px on the circle of `radius` round `centre`.
	static func _draw_band(frame: Image, centre: Vector2, radius: float, width: float, colour: Color) -> void:
		var outer: float = radius + width * 0.5 + 1.0
		var x0: int = maxi(int(floor(centre.x - outer)), 0)
		var x1: int = mini(int(ceil(centre.x + outer)), frame.get_width() - 1)
		var y0: int = maxi(int(floor(centre.y - outer)), 0)
		var y1: int = mini(int(ceil(centre.y + outer)), frame.get_height() - 1)
		for y: int in range(y0, y1 + 1):
			for x: int in range(x0, x1 + 1):
				var d: float = absf(Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(centre) - radius)
				var cover: float = clampf(width * 0.5 - d + 0.5, 0.0, 1.0)
				if cover > 0.0:
					frame.set_pixel(x, y, frame.get_pixel(x, y).blend(Color(colour, colour.a * cover)))


	## Pop on the crab by the left wall: `seconds` < 0 is the armed frame (the gold ring); then the ghost (Effects.
	## pop_ghost_scale), the burst ring and Classic's ring, clipped to the water body as Effects.pop_burst draws them.
	func pop_frame(seconds: float) -> Image:
		var piece: Dictionary = _piece(POP_PIECE)
		var at: Vector2 = piece["at"]
		var radius: float = float(piece["r"])
		var frame: Image = _pile_frame([POP_PIECE])
		if seconds < 0.0:
			_draw_creature(frame, piece, 1.0)
			_draw_target_ring(frame, piece, UiTokens.GOLD_LIGHT)
			return _crop(frame, at)
		var ghost: float = Effects.pop_ghost_scale(seconds, balance.get_float("merge_shrink_time"))
		if ghost > 0.0:
			_draw_creature(frame, piece, ghost)
		_draw_clipped(frame, Strip.classic_splash(balance, layout.pixels_per_unit, at, radius, seconds, true))
		return _crop(frame, at)


	## Shrink on the puffer by the right wall: `seconds` < 0 is the armed frame (the cyan ring); then the smaller
	## creature growing from the old size to its own over SHRINK_VISUAL_S, the shrinking burst ring and the inward ring,
	## clipped to the water body as Effects.shrink_burst draws them.
	func shrink_frame(seconds: float) -> Image:
		var piece: Dictionary = _piece(SHRINK_PIECE)
		var at: Vector2 = piece["at"]
		var old_r: float = float(piece["r"])
		var frame: Image = _pile_frame([SHRINK_PIECE])
		if seconds < 0.0:
			_draw_creature(frame, piece, 1.0)
			_draw_target_ring(frame, piece, UiTokens.OCEAN_CYAN)
			return _crop(frame, at)
		var size: int = int(piece["size"]) - 1
		var new_r: float = balance.radius_units(size) * layout.pixels_per_unit
		var smaller: Dictionary = {"id": balance.creature_id(size), "size": size, "r": new_r, "at": at}
		_draw_creature(frame, smaller, lerpf(old_r / new_r, 1.0, clampf(seconds / PowerUps.SHRINK_VISUAL_S, 0.0, 1.0)))
		var parts: Array[Dictionary] = []
		if seconds < Effects.SHRINK_IN_S:
			var t: float = seconds / Effects.SHRINK_IN_S
			var ring: Dictionary = Strip.burst_ring_particle(at, new_r, Effects.SHRINK_BURST_FROM_X * old_r / new_r,
				Effects.SHRINK_BURST_TO_X, Effects.SHRINK_IN_S, seconds)
			ring["colour"] = Color(1, 1, 1, Effects.burst_ring_alpha(Effects.SHRINK_BURST_ALPHA, t))
			parts.append(ring)
			var count: int = balance.get_int("drop_swap_particles")
			var side: float = Effects.classic_side(new_r, 1.0)
			for index: int in count:
				parts.append({
					"image": Strip.bubble_image(),
					"position": at + Effects.ring_in_offset(index, count, Effects.SHRINK_IN_FROM_X * old_r, new_r, t),
					"side": side * Effects.ring_in_scale_at(t),
					"rotation": 0.0,
					"colour": Color(1, 1, 1, Effects.ring_in_alpha_at(t)),
				})
		_draw_clipped(frame, parts)
		return _crop(frame, at)


	## The sweep `seconds` after it began on the pile with its plankton and shrimp: the block (WaveSweepView with its
	## foam; the front crosses the inner width linearly over `wave_sweep_s`, the band SWEEP_BAND_FRACTION of it, then
	## the 0.15 s fade), each plankton and shrimp popping (Classic's ring, clipped; the 0.08 s shrink) when the front
	## passes its centre, and the total pop with "WAVE" at the end.
	func sweep_frame(seconds: float) -> Image:
		var frame: Image = _make_backdrop().duplicate() as Image
		var duration: float = balance.get_float("wave_sweep_s")
		var shrink: float = balance.get_float("merge_shrink_time")
		var width: float = layout.right_x - layout.left_x
		var clears: PackedInt32Array = balance.get_int_array("wave_clears_sizes")
		var swept: Array[Dictionary] = []
		for piece: Dictionary in sweep_pile:
			if clears.has(int(piece["size"])) and sweep_pop_s(piece) <= seconds:
				swept.append(piece)
			else:
				_draw_creature(frame, piece, 1.0)
		var view: WaveSweepView = (load("res://scenes/game/wave_sweep_view.tscn") as PackedScene).instantiate() as WaveSweepView
		view.setup(layout, 0.0, Callable())
		view.start_sweep_foam(layout.pixels_per_unit / Effects.reference_px_per_unit(balance))
		var travel: float = minf(seconds, duration)
		var front: float = lerpf(layout.left_x, layout.right_x, travel / duration)
		view.set_sweep_time(travel)
		view.set_band(maxf(layout.left_x, front - width * SWEEP_BAND_FRACTION), front)
		view.modulate.a = clampf(1.0 - (seconds - duration) / SWEEP_FADE_S, 0.0, 1.0)
		if view.modulate.a > 0.0:
			_draw_view(frame, view)
		view.free()
		var bubbles: Array[Dictionary] = []
		var total: int = 0
		var spot: Vector2 = Vector2.ZERO
		for piece: Dictionary in swept:
			var since: float = seconds - sweep_pop_s(piece)
			if since < shrink:
				_draw_creature(frame, piece, 1.0 - since / shrink)
			bubbles.append_array(Strip.classic_splash(balance, layout.pixels_per_unit, piece["at"], float(piece["r"]), since, false))
			total += balance.get_int("wave_score_per_piece")
			spot += (piece["at"] as Vector2) + Vector2(0.0, -float(piece["r"]))
		_draw_clipped(frame, bubbles)
		if seconds >= duration and not swept.is_empty():
			# The pieces the sweep left, which the total keeps clear of (game.gd `_pop_obstacles`).
			var left: PackedVector3Array = PackedVector3Array()
			for piece: Dictionary in sweep_pile:
				if not swept.has(piece):
					left.append(Vector3((piece["at"] as Vector2).x, (piece["at"] as Vector2).y, float(piece["r"])))
			_draw_pop(frame, spot / float(swept.size()), "+%d" % total, Effects.WAVE_NUMBER_FONT_PX, Effects.SCORE_COLOUR,
				Effects.WAVE_CAPTION, seconds - duration, left)
		return frame


	## When the sweep's front passes `piece`'s centre (s).
	func sweep_pop_s(piece: Dictionary) -> float:
		var at: Vector2 = piece["at"]
		return balance.get_float("wave_sweep_s") * (at.x - layout.left_x) / (layout.right_x - layout.left_x)


## The signals, the drop and the sink (phase4-effects.md parts 7, 9, 11 and 12; 15 B17, B18, B23, B24, B26):
## `Signals.new()`, then `render_effect(effect)` or `render_effect_to(effect, folder)` for `limit`, `tide_turn`,
## `drop`, `sink` and `level_clear`, 6 frames each, on the Whale's tank, backdrop and mock pile. Every moving value
## comes from the functions the game uses: LimitLineView (the colour, the band, the dashes, the indicator and its turn
## scale, read from a LimitLineView driven like the game drives it), Effects (the trail, the landing and sink bubbles,
## the sink pose, Classic's ring, the rising sparkles) and the data's timings.
class Signals:
	extends Power

	const EFFECTS: Array[String] = ["limit", "tide_turn", "drop", "sink", "level_clear"]
	## `limit`: 1080 x LIMIT_CROP_H crops round the line: calm, then the warning at these moments of its pulse, then
	## the warning under Reduce Motion.
	const LIMIT_CROP_H: int = 420
	const WARNING_MOMENTS: Array[float] = [0.0, 0.125, 0.25, 0.375]
	## `tide_turn`: TURN_CROP px round the indicator, shown TURN_ZOOM x (720 px tiles): just before a low-tide turn
	## (falling), then these moments after it (rising, the accent).
	const TURN_CROP: int = 240
	const TURN_ZOOM: int = 3
	const TURN_MOMENTS: Array[float] = [-0.1, 0.0, 0.1, 0.2, 0.3, 0.4]
	const TURN_PHASE: float = 0.5
	## `drop`: a shrimp dropped from the waiting place at DROP_DX right of the tank's centre, falling at the
	## project's default gravity; frames at these moments of the fall, then after its first contact.
	const DROP_SIZE: int = 2
	const DROP_DX: float = 150.0
	const DROP_FALL_MOMENTS: Array[float] = [0.1, 0.25]
	const DROP_LAND_MOMENTS: Array[float] = [-0.02, 0.06, 0.15, 0.28]
	## `sink`: the moments of the 0.4 s wait.
	const SINK_MOMENTS: Array[float] = [0.0, 0.1, 0.2, 0.3, 0.36, 0.4]
	## `level_clear`: the moments of `level_win_celebration_s`.
	const CLEAR_MOMENTS: Array[float] = [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]
	const AA_SAMPLES: int = 4


	## Writes `fx_strip_<effect>.png` into `folder`; returns the file written.
	func render_signals_to(effect: String, folder: String) -> PackedStringArray:
		var written: PackedStringArray = []
		var global_dir: String = Strip.global_folder(folder)
		DirAccess.make_dir_recursive_absolute(global_dir)
		var strip: Image = render_signals(effect)
		if strip == null:
			return written
		var file: String = global_dir + "fx_strip_%s.png" % effect
		if strip.save_png(file) == OK:
			written.append(file)
			report.append("render_fx_strip --effect=%s: 6 frames, %d x %d -> %s" % [effect, strip.get_width(), strip.get_height(), file])
		else:
			errors.append("cannot write %s" % file)
		return written


	## The strip of `effect`: 6 frames left to right; null (and an error) if unknown.
	func render_signals(effect: String) -> Image:
		if pile.is_empty():
			return null
		var frames: Array[Image] = []
		match effect:
			"limit":
				frames.append(limit_frame(-1.0, false))
				for seconds: float in WARNING_MOMENTS:
					frames.append(limit_frame(seconds, false))
				frames.append(limit_frame(0.125, true))
			"tide_turn":
				for seconds: float in TURN_MOMENTS:
					frames.append(turn_frame(seconds))
			"drop":
				var land_s: float = drop_land_s()
				for seconds: float in DROP_FALL_MOMENTS:
					frames.append(drop_frame(seconds))
				for after: float in DROP_LAND_MOMENTS:
					frames.append(drop_frame(land_s + after))
			"sink":
				for seconds: float in SINK_MOMENTS:
					frames.append(sink_frame(seconds))
			"level_clear":
				for seconds: float in CLEAR_MOMENTS:
					frames.append(clear_frame(seconds))
			_:
				errors.append("unknown effect %s" % effect)
				return null
		var w: int = frames[0].get_width()
		var h: int = frames[0].get_height()
		var strip: Image = Image.create(frames.size() * (w + GAP) - GAP, h, false, Image.FORMAT_RGBA8)
		strip.fill(GAP_COLOUR)
		for k: int in frames.size():
			strip.blit_rect(frames[k], Rect2i(0, 0, w, h), Vector2i(k * (w + GAP), 0))
		return strip


	# --- The limit line and the tide indicator (part 7) ---------------------------------------------------------------

	## A LimitLineView set up on the strip's layout as the game sets it (not in the tree; its state only).
	func line_view(still: bool) -> LimitLineView:
		var view: LimitLineView = LimitLineView.new()
		view.setup(layout, balance)
		view.reduce_motion = still
		view.set_height(balance.get_float("limit_line_height"))
		return view


	func line_y() -> float:
		return layout.height_to_y(balance.get_float("limit_line_height"))


	## The line `seconds` into a warning (`seconds` < 0: calm), as LimitLineView draws it, over the pile.
	func limit_frame(seconds: float, still: bool) -> Image:
		var frame: Image = _pile_frame([])
		var view: LimitLineView = line_view(still)
		if seconds >= 0.0:
			view.set_warning(true)
			view._process(seconds)
		draw_line_view(frame, view)
		view.free()
		var top: int = clampi(int(round(line_y())) - LIMIT_CROP_H / 2, 0, HEIGHT - LIMIT_CROP_H)
		return frame.get_region(Rect2i(0, top, WIDTH, LIMIT_CROP_H))


	## The indicator `seconds` after a low-tide turn (before it: falling; from it: rising and the accent), zoomed.
	func turn_frame(seconds: float) -> Image:
		var frame: Image = _pile_frame([])
		var view: LimitLineView = line_view(false)
		view.set_tide(true, TURN_PHASE, seconds >= 0.0)
		if seconds >= 0.0:
			view.turned()
			view._process(seconds)
		draw_line_view(frame, view)
		var centre: Vector2 = view.indicator_centre(line_y())
		view.free()
		var x: int = clampi(int(round(centre.x)) - TURN_CROP / 2, 0, WIDTH - TURN_CROP)
		var y: int = clampi(int(round(centre.y)) - TURN_CROP / 2, 0, HEIGHT - TURN_CROP)
		var crop: Image = frame.get_region(Rect2i(x, y, TURN_CROP, TURN_CROP))
		crop.resize(TURN_CROP * TURN_ZOOM, TURN_CROP * TURN_ZOOM, Image.INTERPOLATE_CUBIC)
		return crop


	## Draws `view` as its `_draw` does: the soft band, the dashes with round caps, then the indicator.
	func draw_line_view(frame: Image, view: LimitLineView) -> void:
		var y: float = line_y()
		var colour: Color = view.line_colour()
		var half: float = view.band_half_height()
		var core: float = view.band_alpha()
		for row: int in range(int(floor(y - half)), int(ceil(y + half)) + 1):
			var share: float = 1.0 - absf(float(row) + 0.5 - y) / half
			if share <= 0.0 or row < 0 or row >= HEIGHT:
				continue
			_blend_row(frame, row, int(layout.left_x), int(layout.right_x), Color(LimitLineView.LINE_COLOUR, core * share))
		var cap: float = LimitLineView.LINE_WIDTH * 0.5
		for span: Vector2 in LimitLineView.dash_spans(layout.left_x, layout.right_x):
			var a: Vector2 = Vector2(minf(span.x + cap, (span.x + span.y) * 0.5), y)
			var b: Vector2 = Vector2(maxf(span.y - cap, (span.x + span.y) * 0.5), y)
			_draw_capsule(frame, a, b, cap, colour)
		if view._show_indicator:
			_draw_indicator(frame, view, colour)


	func _draw_indicator(frame: Image, view: LimitLineView, colour: Color) -> void:
		var centre: Vector2 = view.indicator_drawn_centre(line_y())
		var s: float = view.indicator_scale()
		var r: float = view.indicator_radius() * s
		var halo_r: float = (view.indicator_radius() + LimitLineView.FILL_WIDTH * 0.5 + LimitLineView.HALO_WIDTH * 0.5) * s
		_draw_band(frame, centre, halo_r, LimitLineView.HALO_WIDTH * s, Color(LimitLineView.LINE_COLOUR, LimitLineView.HALO_ALPHA))
		_draw_band(frame, centre, r, LimitLineView.TRACK_WIDTH * s, Color(colour, LimitLineView.TRACK_ALPHA))
		if view._tide_phase > 0.0:
			_draw_arc(frame, centre, r, LimitLineView.FILL_WIDTH * s, -PI * 0.5, TAU * view._tide_phase, colour)
		var up: float = -1.0 if view.arrow_up() else 1.0
		var reach: float = view.indicator_radius() * s
		var tip: Vector2 = centre + Vector2(0.0, up * reach * LimitLineView.ARROW_REACH)
		var base_y: float = tip.y - up * reach * LimitLineView.HEAD_HEIGHT
		var tail: Vector2 = centre + Vector2(0.0, -up * reach * LimitLineView.ARROW_REACH)
		_draw_capsule(frame, tail, Vector2(centre.x, base_y), LimitLineView.SHAFT_WIDTH * s * 0.5, colour, false)
		var half_base: float = reach * LimitLineView.HEAD_BASE * 0.5
		_fill_triangle_aa(frame, tip, Vector2(centre.x + half_base, base_y), Vector2(centre.x - half_base, base_y), colour)


	static func _blend_row(frame: Image, row: int, x0: int, x1: int, colour: Color) -> void:
		for x: int in range(maxi(x0, 0), mini(x1, frame.get_width())):
			frame.set_pixel(x, row, frame.get_pixel(x, row).blend(colour))


	## A segment `a`-`b` of half width `half`, round ends when `round_caps` (else butt ends), anti-aliased.
	static func _draw_capsule(frame: Image, a: Vector2, b: Vector2, half: float, colour: Color, round_caps: bool = true) -> void:
		var x0: int = maxi(int(floor(minf(a.x, b.x) - half - 1.0)), 0)
		var x1: int = mini(int(ceil(maxf(a.x, b.x) + half + 1.0)), frame.get_width() - 1)
		var y0: int = maxi(int(floor(minf(a.y, b.y) - half - 1.0)), 0)
		var y1: int = mini(int(ceil(maxf(a.y, b.y) + half + 1.0)), frame.get_height() - 1)
		var ab: Vector2 = b - a
		var length_sq: float = maxf(ab.length_squared(), 0.0001)
		for y: int in range(y0, y1 + 1):
			for x: int in range(x0, x1 + 1):
				var p: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5)
				var u: float = (p - a).dot(ab) / length_sq
				if not round_caps and (u < 0.0 or u > 1.0):
					continue
				var d: float = p.distance_to(a + ab * clampf(u, 0.0, 1.0))
				var cover: float = clampf(half - d + 0.5, 0.0, 1.0)
				if cover > 0.0:
					frame.set_pixel(x, y, frame.get_pixel(x, y).blend(Color(colour, colour.a * cover)))


	## An arc band from `from_angle` over `sweep` radians (clockwise on screen, as draw_arc), anti-aliased.
	static func _draw_arc(frame: Image, centre: Vector2, radius: float, width: float, from_angle: float, sweep: float, colour: Color) -> void:
		var outer: float = radius + width * 0.5 + 1.0
		for y: int in range(maxi(int(floor(centre.y - outer)), 0), mini(int(ceil(centre.y + outer)), frame.get_height() - 1) + 1):
			for x: int in range(maxi(int(floor(centre.x - outer)), 0), mini(int(ceil(centre.x + outer)), frame.get_width() - 1) + 1):
				var p: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5) - centre
				if fposmod(p.angle() - from_angle, TAU) > sweep:
					continue
				var cover: float = clampf(width * 0.5 - absf(p.length() - radius) + 0.5, 0.0, 1.0)
				if cover > 0.0:
					frame.set_pixel(x, y, frame.get_pixel(x, y).blend(Color(colour, colour.a * cover)))


	## A filled triangle, AA_SAMPLES x AA_SAMPLES samples a pixel.
	static func _fill_triangle_aa(frame: Image, a: Vector2, b: Vector2, c: Vector2, colour: Color) -> void:
		var x0: int = maxi(int(floor(minf(a.x, minf(b.x, c.x)))), 0)
		var x1: int = mini(int(ceil(maxf(a.x, maxf(b.x, c.x)))), frame.get_width() - 1)
		var y0: int = maxi(int(floor(minf(a.y, minf(b.y, c.y)))), 0)
		var y1: int = mini(int(ceil(maxf(a.y, maxf(b.y, c.y)))), frame.get_height() - 1)
		var polygon: PackedVector2Array = PackedVector2Array([a, b, c])
		for y: int in range(y0, y1 + 1):
			for x: int in range(x0, x1 + 1):
				var inside: int = 0
				for sy: int in AA_SAMPLES:
					for sx: int in AA_SAMPLES:
						var p: Vector2 = Vector2(float(x) + (float(sx) + 0.5) / float(AA_SAMPLES), float(y) + (float(sy) + 0.5) / float(AA_SAMPLES))
						if Geometry2D.is_point_in_polygon(p, polygon):
							inside += 1
				if inside > 0:
					var cover: float = float(inside) / float(AA_SAMPLES * AA_SAMPLES)
					frame.set_pixel(x, y, frame.get_pixel(x, y).blend(Color(colour, colour.a * cover)))


	# --- The drop (part 12) -----------------------------------------------------------------------------------------

	## The dropped piece: a DROP_SIZE creature at the waiting place, DROP_DX right of the centre.
	func drop_piece() -> Dictionary:
		var r: float = balance.radius_units(DROP_SIZE) * layout.pixels_per_unit
		return {"id": balance.creature_id(DROP_SIZE), "size": DROP_SIZE, "r": r,
			"at": Vector2(layout.centre_x + DROP_DX, layout.drop_y), "pop_s": 0.0}


	func _gravity() -> float:
		return float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))


	## Where the dropped piece comes to its first contact (on the pile or the floor): its centre's y.
	func drop_land_y() -> float:
		var piece: Dictionary = drop_piece()
		var at: Vector2 = piece["at"]
		var r: float = float(piece["r"])
		var land: float = layout.floor_y - r
		for other: Dictionary in pile:
			var centre: Vector2 = other["at"]
			var reach: float = r + float(other["r"])
			var dx: float = absf(centre.x - at.x)
			if dx < reach:
				land = minf(land, centre.y - sqrt(reach * reach - dx * dx))
		return land


	## The moment of the first contact (s after the tap).
	func drop_land_s() -> float:
		var fall: float = drop_land_y() - float((drop_piece()["at"] as Vector2).y)
		return sqrt(2.0 * maxf(fall, 0.0) / _gravity())


	## The dropped piece's centre `seconds` after the tap (a free fall, then at rest).
	func drop_at(seconds: float) -> Vector2:
		var start: Vector2 = drop_piece()["at"]
		var t: float = clampf(seconds, 0.0, drop_land_s())
		return Vector2(start.x, minf(start.y + 0.5 * _gravity() * t * t, drop_land_y()))


	## The trail bubbles live `seconds` after the tap, as Effects spawns them: bubble n at n x TRAIL_EVERY_S while
	## falling, at the piece's upper edge, only inside the water, living TRAIL_LIFE_S.
	func trail_particles(seconds: float) -> Array[Dictionary]:
		var result: Array[Dictionary] = []
		var r: float = float(drop_piece()["r"])
		var land: float = drop_land_s()
		var n: int = 0
		while true:
			var born: float = float(n + 1) * Effects.TRAIL_EVERY_S
			if born >= land or born > seconds:
				break
			var age: float = seconds - born
			var at: Vector2 = drop_at(born) + Effects.trail_spawn_offset(n, r)
			var side: float = Effects.trail_side(n)
			var inside: bool = at.y - Effects.TRAIL_RISE_PX - side >= layout.wall_top_y
			if inside and age < Effects.TRAIL_LIFE_S:
				var t: float = age / Effects.TRAIL_LIFE_S
				result.append({"image": Strip.bubble_image(), "position": at + Effects.trail_offset(n, t), "side": side,
					"rotation": 0.0, "colour": Color(1, 1, 1, Effects.trail_alpha(t))})
			n += 1
		return result


	## The landing bubbles `since` seconds after the first contact (none before it or after LAND_S).
	func landing_particles(since: float) -> Array[Dictionary]:
		var result: Array[Dictionary] = []
		if since < 0.0 or since >= Effects.LAND_S:
			return result
		var at: Vector2 = drop_at(drop_land_s())
		var r: float = float(drop_piece()["r"])
		var t: float = since / Effects.LAND_S
		for k: int in Effects.LAND_COUNT:
			var side: float = Effects.landing_side(k)
			result.append({"image": Strip.bubble_image(), "position": at + Effects.landing_offset(k, r, Effects.LAND_TRAVEL_PX, side, t),
				"side": side, "rotation": 0.0, "colour": Color(1, 1, 1, Effects.landing_alpha(k, t))})
		return result


	## The drop `seconds` after the tap: the trail under the pieces, the pile and the falling shrimp, the landing
	## bubbles (clipped) over them.
	func drop_frame(seconds: float) -> Image:
		var frame: Image = _make_backdrop().duplicate() as Image
		_draw_clipped(frame, trail_particles(seconds))
		for piece: Dictionary in pile:
			_draw_creature(frame, piece, 1.0)
		var falling: Dictionary = drop_piece()
		falling["at"] = drop_at(seconds)
		_draw_creature(frame, falling, 1.0)
		_draw_clipped(frame, landing_particles(seconds - drop_land_s()))
		return frame


	# --- The sink (part 9) ------------------------------------------------------------------------------------------

	## The sink `seconds` into the wait: the wash over the water (linear to 0.25), each picture sinking (Effects.
	## apply_sink's pose) and its 3 bubbles (clipped).
	func sink_frame(seconds: float) -> Image:
		var frame: Image = _make_backdrop().duplicate() as Image
		var sink: float = balance.get_float("game_over_sink_time")
		var t: float = clampf(seconds / sink, 0.0, 1.0)
		var wash: Image = Image.create(WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
		wash.fill(Color(PoolView.SINK_WASH, PoolView.SINK_WASH_ALPHA * t))
		frame.blend_rect_mask(wash, water_mask(), Rect2i(0, 0, WIDTH, HEIGHT), Vector2i.ZERO)
		var u: float = Effects.sink_share(t)
		var bubbles: Array[Dictionary] = []
		for piece: Dictionary in pile:
			var r: float = float(piece["r"])
			_draw_creature(frame, piece, lerpf(1.0, Effects.SINK_END_SCALE, u), 1.0 - u, Vector2(0.0, Effects.SINK_DROP_X * r * u))
			if seconds >= sink:
				continue
			for index: int in Effects.SINK_BUBBLES:
				bubbles.append({"image": Strip.bubble_image(), "position": (piece["at"] as Vector2) + Effects.sink_bubble_offset(index, r, t),
					"side": Effects.sink_bubble_side(index), "rotation": 0.0, "colour": Color(1, 1, 1, Effects.sink_bubble_alpha(index, t))})
		_draw_clipped(frame, bubbles)
		return frame


	# --- The level clear (part 11) ----------------------------------------------------------------------------------

	## The level clear `seconds` in: the pile pops smallest first over `level_win_celebration_s` (Classic's ring, no
	## burst ring, clipped; the 0.08 s shrink) under 12 white rising sparkles.
	func clear_frame(seconds: float) -> Image:
		var frame: Image = _make_backdrop().duplicate() as Image
		var duration: float = balance.get_float("level_win_celebration_s")
		var shrink: float = balance.get_float("merge_shrink_time")
		var bubbles: Array[Dictionary] = []
		for index: int in pile.size():
			var piece: Dictionary = pile[index]
			var since: float = seconds - duration * float(index) / float(pile.size())
			if since < 0.0:
				_draw_creature(frame, piece, 1.0)
				continue
			if since < shrink:
				_draw_creature(frame, piece, 1.0 - since / shrink)
			bubbles.append_array(Strip.classic_splash(balance, layout.pixels_per_unit, piece["at"], float(piece["r"]), since, false))
		bubbles.append_array(_sparkles(seconds, duration, 1.0, Effects.FX_WHITE))
		_draw_clipped(frame, bubbles)
		return frame
