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

func _initialize() -> void:
	var out: String = Strip.DEFAULT_OUT
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	var strip: Strip = Strip.new()
	var written: PackedStringArray = strip.render_all(out)
	for line: String in strip.report:
		print(line)
	quit(0 if not written.is_empty() and strip.errors.is_empty() else 1)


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


	## Writes one strip per effect and the sheet into `folder`; returns the files written.
	func render_all(folder: String) -> PackedStringArray:
		var written: PackedStringArray = []
		var dir: String = folder if folder.ends_with("/") else folder + "/"
		var global_dir: String = ProjectSettings.globalize_path(dir) if dir.contains("://") else dir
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
			report.append("%s: Classic, %d bubbles, %.2f s" % [skin_id, balance.get_int("merge_particles"),
				balance.get_float("merge_particle_lifetime")])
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


	## Classic's ring at `seconds`, as Effects.bubble_ring tweens it (ease-out travel with the rise, linear fade
	## from the bubble's alpha, linear shrink).
	func _classic_particles(seconds: float) -> Array[Dictionary]:
		var result: Array[Dictionary] = []
		var lifetime: float = balance.get_float("merge_particle_lifetime")
		if seconds >= lifetime:
			return result
		var t: float = seconds / lifetime
		var fx: Effects = Effects.new()
		var bubble: Image = fx._make_bubble_texture().get_image()
		fx.free()
		var count: int = balance.get_int("merge_particles")
		var travel: float = Effects.reference_px_per_unit(balance) * balance.get_float("merge_particle_speed") * lifetime
		var start_scale: float = clampf(ring / Effects.CLASSIC_SCALE_RADIUS, Effects.CLASSIC_SCALE_MIN, Effects.CLASSIC_SCALE_MAX)
		var eased: float = 1.0 - (1.0 - t) * (1.0 - t)
		for index: int in count:
			var direction: Vector2 = Vector2.from_angle(TAU * float(index) / float(count))
			var colour: Color = Effects.BUBBLE_COLOUR
			colour.a = Effects.BUBBLE_COLOUR.a * (1.0 - t)
			result.append({
				"image": bubble,
				"position": direction * ring + (direction * travel + Vector2(0.0, -travel * Effects.CLASSIC_RISE)) * eased,
				"side": float(Effects.BUBBLE_TEXTURE_SIZE) * start_scale * lerpf(1.0, Effects.CLASSIC_SHRINK, t),
				"rotation": 0.0,
				"colour": colour,
			})
		return result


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
