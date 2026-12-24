extends TestCase
## SOU-264, Phase 4 Track B Task B5 (docs/design/phase4-revamp/phase4-effects.md parts 3 and 10, B4 and B25):
## the eight painted merge effect textures (size, alpha, fill, neutral grey, mipmaps, and the exporter reproduces
## them from the committed sources), the tints and fades of the Board's film against the data, Classic's card and
## the check tool on fx_bubble.png, the toast's 6 sparkles and the 2 gold coin sparkles per step of Game Over's and
## the level results' count-up. Every time-dependent test drives the tweens itself (paused, `custom_step`), so a
## slow machine cannot change what it sees (SOU-262).

const CheckSkin: GDScript = preload("res://tools/check_skin.gd")
const EXPORTER: String = "res://art_src/skins_fx/tools/export_fx.gd"
const OVER_SCENE: String = "res://scenes/ui/game_over/game_over.tscn"
const WIN_SCENE: String = "res://scenes/ui/level_result/level_win.tscn"
const FX_ART: Dictionary = {
	"fx_sparkle_burst": ["sparkle_star", "sparkle_twinkle"],
	"fx_confetti_pop": ["confetti_square", "confetti_squiggle"],
	"fx_pearl_shimmer": ["pearl_bead", "pearl_pair"],
	"fx_tide_ribbons": ["ribbon_curl", "ribbon_wave"],
}
## The Board's film (2026-12-24): the approved tints and fades.
const FILM_TINTS: Dictionary = {
	"fx_sparkle_burst": ["#FFC933", "#FFFFFF", "#FFE9A8"],
	"fx_confetti_pop": ["#4FC3F7", "#B388FF", "#FFD166"],
	"fx_pearl_shimmer": ["#FFFFFF", "#FFB3D4"],
	"fx_tide_ribbons": ["#F2FEFF", "#8CF7D6"],
}
const FILM_FADE_START: float = 0.7
const FILM_SHIMMER_MIN: float = 0.85
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.001

var _progress_path: String = TestCase.unique_user_path("test_phase4_effects_b5_progress.cfg")
var _nodes: Array[Node] = []
var _original_size: Vector2i = Vector2i.ZERO
var _closest_gap: float = INF
var _worst_overlap: float = 0.0


# --- Helpers -----------------------------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))


## The ad stub with no ad (no Revive row), the shared offers, a fresh save.
func _begin() -> void:
	_remove_files()
	_original_size = tree().root.size
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
	store.starter_granted = true
	store.coins = 100
	store.save()
	var stub: AdServiceDebugStub = AdServiceDebugStub.new()
	stub.set_mode(AdServiceDebugStub.Mode.UNAVAILABLE)
	AdService.set_shared(stub)
	var offers: AdOffers = AdOffers.new(stub, Economy.new(store, balance), balance)
	AdOffers.set_shared(offers)


func _add(scene_path: String) -> Node:
	var node: Node = (load(scene_path) as PackedScene).instantiate()
	tree().root.add_child(node)
	_nodes.append(node)
	await tree().process_frame
	await tree().process_frame
	return node


func _end() -> bool:
	tree().root.size = _original_size
	for node: Node in _nodes:
		if is_instance_valid(node):
			if node.has_method("close"):
				node.call("close")
			if node.get_parent() != null:
				node.get_parent().remove_child(node)
			node.free()
	_nodes.clear()
	AdService.set_shared(null)
	AdOffers.set_shared(null)
	_remove_files()
	return true


func _rgba(path: String) -> Image:
	var image: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
	if image != null:
		image.convert(Image.FORMAT_RGBA8)
	return image


## Pauses every spray tween under `root` tagged `tag` the first time it is seen, then steps them all by one frame.
func _step_sprays(root: Node, tag: StringName, known: Array[Tween]) -> void:
	for spray: Control in ResultKit.sprays(root, tag):
		var tween: Tween = spray.get_meta("tween") as Tween
		if tween != null and not known.has(tween):
			tween.pause()
			known.append(tween)
	for tween: Tween in known:
		if tween.is_valid():
			tween.custom_step(FRAME)


## The live sparkle sprites of the sprays tagged `tag` under `root`.
func _spray_sprites(root: Node, tag: StringName) -> Array[TextureRect]:
	var out: Array[TextureRect] = []
	for spray: Control in ResultKit.sprays(root, tag):
		for child: Node in spray.get_children():
			out.append(child as TextureRect)
	return out


## The rectangle of a label's text (centred in its box, as ResultKit's labels are).
func _text_rect(label: Label) -> Rect2:
	var font: Font = label.get_theme_font("font")
	var font_size: int = label.get_theme_font_size("font_size")
	var text_size: Vector2 = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
	var box: Rect2 = label.get_global_rect()
	return Rect2(box.get_center() - text_size * 0.5, text_size)


## The toast's rectangles no star may cross (global): the seal's, the coin icon's, and the text of "NEW", the
## name and "+N" (each label's text placed by its own alignment).
func _toast_keep_clear(toast: BookToast) -> Dictionary:
	var out: Dictionary = {}
	for node_name: String in ["Seal", "CoinIcon"]:
		var node: Control = toast.find_child(node_name, true, false) as Control
		if node != null:
			out[node_name] = node.get_global_rect()
	for node_name: String in ["NewLabel", "NameLabel", "CoinLabel"]:
		var label: Label = toast.find_child(node_name, true, false) as Label
		if label == null:
			continue
		var font: Font = label.get_theme_font("font")
		var text_size: Vector2 = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label.get_theme_font_size("font_size"))
		var box: Rect2 = label.get_global_rect()
		var x: float = box.position.x
		if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
			x = box.get_center().x - text_size.x * 0.5
		out[node_name] = Rect2(Vector2(x, box.get_center().y - text_size.y * 0.5), text_size)
	return out


## The number of whole screen pixels of `rect` on which the star drawn in `box` (the texture stretched to the box)
## has an alpha above 0.05.
func _star_pixels_in(star: Image, box: Rect2, rect: Rect2) -> int:
	if not box.intersects(rect):
		return 0
	var shared: Rect2 = box.intersection(rect)
	var count: int = 0
	for y: int in range(int(floor(shared.position.y)), int(ceil(shared.end.y))):
		for x: int in range(int(floor(shared.position.x)), int(ceil(shared.end.x))):
			var at: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5)
			if not shared.has_point(at):
				continue
			var uv: Vector2 = (at - box.position) / box.size
			var px: int = clampi(int(uv.x * float(star.get_width())), 0, star.get_width() - 1)
			var py: int = clampi(int(uv.y * float(star.get_height())), 0, star.get_height() - 1)
			if star.get_pixel(px, py).a > 0.05:
				count += 1
	return count


## The visible labels with text under `root`.
func _labels(root: Node) -> Array[Label]:
	var out: Array[Label] = []
	for node: Node in root.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label.is_visible_in_tree() and not label.text.strip_edges().is_empty():
			out.append(label)
	return out


# --- B4: the eight textures ---------------------------------------------------------------------

func test_b4_each_effect_has_its_two_painted_textures_within_the_rules() -> bool:
	var catalog: SkinCatalog = SkinCatalog.load_default()
	for id: String in FX_ART:
		var folder: String = catalog.art_path(id)
		if not folder.ends_with("/"):
			folder += "/"
		var pngs: Array[String] = []
		for file: String in DirAccess.get_files_at(folder):
			if file.get_extension() == "png":
				pngs.append(file.get_basename())
		pngs.sort()
		var expected: Array[String] = []
		expected.assign(FX_ART[id])
		expected.sort()
		assert_eq(pngs, expected, "%s: its two textures, same names" % id)
		var bytes: int = 0
		for name: String in FX_ART[id]:
			var path: String = folder + name + ".png"
			var image: Image = _rgba(path)
			assert_not_null(image, "%s loads" % path)
			if image == null:
				continue
			var file: FileAccess = FileAccess.open(path, FileAccess.READ)
			bytes += file.get_length()
			assert_eq(image.get_size(), Vector2i(128, 128), "%s: 128 x 128" % name)
			var data: PackedByteArray = image.get_data()
			var top: int = 0
			var grey: bool = true
			var x0: int = 128
			var x1: int = -1
			var y0: int = 128
			var y1: int = -1
			for i: int in range(0, data.size(), 4):
				var a: int = data[i + 3]
				top = maxi(top, a)
				if a > 0 and (data[i] != data[i + 1] or data[i + 1] != data[i + 2]):
					grey = false
				if float(a) / 255.0 > 0.05:
					var x: int = (i / 4) % 128
					var y: int = (i / 4) / 128
					x0 = mini(x0, x)
					x1 = maxi(x1, x)
					y0 = mini(y0, y)
					y1 = maxi(y1, y)
			assert_true(float(top) / 255.0 <= 0.9 + 1.0 / 255.0, "%s: no pixel above alpha 0.9 (%.3f)" % [name, float(top) / 255.0])
			var longer: int = maxi(x1 - x0 + 1, y1 - y0 + 1)
			assert_true(float(longer) >= 0.85 * 128.0, "%s: the shape fills at least 85 %% of the longer side (%d px)" % [name, longer])
			assert_true(grey, "%s: neutral grey only (r = g = b), so the tints colour it" % name)
			assert_true(x0 >= 1 and y0 >= 1 and x1 <= 126 and y1 <= 126, "%s: a transparent margin (box %d..%d, %d..%d)" % [name, x0, x1, y0, y1])
			var import_text: String = FileAccess.get_file_as_string(path + ".import")
			assert_true(import_text.contains("mipmaps/generate=true"), "%s: mipmaps on (drawn at 28 to 64 px)" % name)
			assert_true(ResourceLoader.exists(path), "%s: imported" % name)
		assert_true(bytes <= 200 * 1024, "%s: the folder is at most 0.2 MB (%d bytes)" % [id, bytes])
	return true


func test_b4_the_exporter_rebuilds_the_shipped_textures_from_the_committed_sources() -> bool:
	var script: GDScript = load(EXPORTER) as GDScript
	assert_not_null(script, "the exporter loads")
	if script == null:
		return true
	for id: String in FX_ART:
		for name: String in FX_ART[id]:
			var source_path: String = "res://art_src/skins_fx/ai/%s.webp" % name
			var source: Image = Image.load_from_file(ProjectSettings.globalize_path(source_path))
			assert_not_null(source, "%s: the lossless WebP source is committed" % name)
			if source == null:
				continue
			var built: Image = script.texture_from_source(source)
			var shipped: Image = _rgba("res://assets/skins/fx/%s/%s.png" % [id, name])
			var diff: Dictionary = script.compare(built, shipped)
			assert_eq(diff["count"], 0, "%s: the exporter's texture is the shipped PNG (max difference %d)" % [name, diff["max"]])
			assert_eq(script.problems(built), PackedStringArray(), "%s: passes the exporter's checks" % name)
	return true


func test_b4_the_exporter_unmixes_magenta_and_applies_the_films_tone_curve() -> bool:
	var script: GDScript = load(EXPORTER) as GDScript
	# The curve (fx.gd.txt): dark x 0.45, the middle lifted from 0.28 to 1, light kept.
	assert_true(absf(script.tone(0.5) - 0.225) < EPS, "a dark grey is deepened (0.5 -> 0.225)")
	assert_true(absf(script.tone(0.62) - 0.28) < EPS, "0.62 -> 0.28")
	assert_true(absf(script.tone(0.72) - 0.64) < EPS, "the middle rises (0.72 -> 0.64)")
	assert_true(absf(script.tone(0.9) - 0.9) < EPS, "a light grey stays (0.9)")
	# A grey disc (128) with a white core on flat magenta: grey only, 128 px, alpha 0.9, centred, 2 px margin.
	var side: int = 300
	var source: Image = Image.create(side, side, false, Image.FORMAT_RGB8)
	source.fill(Color8(255, 0, 255))
	for y: int in side:
		for x: int in side:
			var d: float = Vector2(x + 0.5, y + 0.5).distance_to(Vector2(150.0, 150.0))
			if d <= 80.0:
				source.set_pixel(x, y, Color8(128, 128, 128) if d > 40.0 else Color8(255, 255, 255))
	var built: Image = script.texture_from_source(source)
	assert_not_null(built, "a shape is found")
	if built == null:
		return true
	assert_eq(script.problems(built), PackedStringArray(), "128 x 128, alpha at most 0.9, filled, neutral grey")
	var centre: Color = built.get_pixel(64, 64)
	assert_true(absf(centre.a - 0.9) < 2.0 / 255.0 and centre.r > 0.99, "the white core: alpha 0.9, white (%s)" % centre)
	var ring: Color = built.get_pixel(64, 20)
	assert_true(absf(ring.r - 128.0 / 255.0 * 0.45) < 3.0 / 255.0, "the mid grey ring deepened to %.3f (%.3f)" % [128.0 / 255.0 * 0.45, ring.r])
	assert_true(built.get_pixel(0, 64).a == 0.0 and built.get_pixel(64, 0).a == 0.0, "the 2 px margin is clear")
	assert_true(built.get_pixel(6, 64).a > 0.5 and built.get_pixel(121, 64).a > 0.5, "the shape reaches the margin on both sides")
	return true


# --- Tints and fades (the Board's film) -------------------------------------------------------

func test_tints_and_fades_are_the_films_and_the_game_draws_them_from_the_data() -> bool:
	var catalog: SkinCatalog = SkinCatalog.load_default()
	var balance: Balance = Balance.load_default()
	var params: Dictionary = balance.values["skin_fx_motion_params"]
	for motion: String in Effects.MOTIONS:
		assert_true(absf(float(params[motion]["fade_start"]) - FILM_FADE_START) < EPS, "%s: fade_start 0.7" % motion)
	assert_true(absf(float(params["rise_float"]["shimmer_alpha_min"]) - FILM_SHIMMER_MIN) < EPS, "shimmer_alpha_min 0.85")
	for id: String in FILM_TINTS:
		var tints: Array[String] = []
		for hex: String in catalog.tints(id):
			tints.append(hex.to_upper())
		var film: Array[String] = []
		film.assign(FILM_TINTS[id])
		assert_eq(tints, film, "%s: the film's tints" % id)
		var effects: Effects = Effects.new()
		effects.setup(balance, PoolLayout.new(balance, Vector2(1080.0, 1920.0)))
		effects.set_merge_effect(id, catalog)
		assert_true(effects.is_skinned(), "%s: drawn as its own effect" % id)
		var drawn: Array[String] = []
		for colour: Color in effects.effect_tints():
			drawn.append("#" + colour.to_html(false).to_upper())
		assert_eq(drawn, film, "%s: the game draws the data's tints" % id)
		var profile: Effects.FxProfile = effects.effect_profile()
		if profile != null:
			assert_true(absf(profile.fade_start - float(params[profile.motion]["fade_start"])) < EPS, "%s: the profile's fade_start is the data's" % id)
			assert_eq(profile.alpha_at(0, 0.69) > 0.84, true, "%s: still (nearly) full at 69 %% of its life" % id)
			assert_true(profile.alpha_at(0, 1.0) < EPS, "%s: gone at the end of its unchanged lifetime" % id)
			if profile.motion == Effects.MOTION_RISE_FLOAT:
				assert_true(absf(profile.shimmer_min - FILM_SHIMMER_MIN) < EPS, "the pearls' shimmer dips to 0.85 only")
		effects.free()
	return true


# --- Step 3: Classic's card and the check tool take fx_bubble.png ------------------------------

func test_classic_card_and_check_tool_use_the_bubble_the_game_draws() -> bool:
	var catalog: SkinCatalog = SkinCatalog.load_default()
	var texture: Texture2D = SkinCard._effect_texture(catalog, catalog.default_of(SkinCatalog.CATEGORY_MERGE_EFFECT))
	assert_not_null(texture, "Classic's card has a particle texture")
	if texture != null:
		assert_eq(texture.resource_path, Effects.BUBBLE_TEXTURE_PATH, "Classic's card draws fx_bubble.png")
	assert_eq(Effects.classic_bubble_texture().resource_path, Effects.BUBBLE_TEXTURE_PATH, "the game's Classic bubble")
	var reference: Dictionary = CheckSkin.Checker.classic_particle()
	var bubble: Image = _rgba(Effects.BUBBLE_TEXTURE_PATH)
	var expected: float = CheckSkin.Checker.particle_area(bubble, int(Effects.CLASSIC_DRAWN_PX))
	assert_eq(int(reference["size"]), 32, "measured in Classic's 32 px box (factor 1.0)")
	assert_true(absf(float(reference["area"]) - expected) < 0.01, "the area is fx_bubble.png's at white 1.0 (%.1f px2)" % expected)
	assert_true(absf(float(reference["area"]) - 227.7) < 1.0, "Classic's particle area is 228 px2 (was 208, the procedural bubble at 0.8)")
	assert_true(float(reference["alpha"]) <= 0.9 + 1.0 / 255.0, "no Classic pixel above 0.9")
	# The shipped effects pass S17 to S19 against the new reference (their peaks are 7,475 to 11,447 px2 of 16,394).
	var checker: Variant = CheckSkin.Checker.new()
	var root: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skins.json"))
	var effects: Array = []
	for entry: Variant in root["items"]:
		if (entry as Dictionary)["category"] == "merge_effect":
			effects.append(entry)
	for entry: Variant in effects:
		var item: Dictionary = entry
		for result: Dictionary in checker.check_effect(item, null, effects):
			assert_eq(result["status"], "PASS", "%s %s: %s" % [item["id"], result["check"], result["detail"]])
	return true


## Board 2026-12-24: the effects' 128 px textures are drawn at 24 to 64 px, so their particles sample the
## mipmaps the import generates (the project's default filter, plain linear, is not changed).
func test_b4_the_effect_particles_sample_their_mipmaps() -> bool:
	var balance: Balance = Balance.load_default()
	for fx_id: String in FX_ART:
		var effects: Effects = Effects.new()
		tree().root.add_child(effects)
		effects.setup(balance, PoolLayout.new(balance, Vector2(1080.0, 1920.0)))
		effects.reduce_motion = false
		effects.set_merge_effect(fx_id, SkinCatalog.load_default())
		effects.set_process(false)
		effects.merge_splash(Vector2(540.0, 900.0), 60.0)
		var particles: Array[Sprite2D] = effects.fx_particles()
		assert_true(not particles.is_empty(), "%s: a splash" % fx_id)
		for particle: Sprite2D in particles:
			assert_true(particle.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "%s: linear with mipmaps" % fx_id)
			assert_true(particle.texture.get_image().has_mipmaps(), "%s: the texture has mipmaps" % fx_id)
		effects.advance_fx(3.0)
		tree().root.remove_child(effects)
		effects.free()
	assert_eq(int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter", 1)), 1, "the project default stays linear")
	return true


## Board 2026-12-24 (second review): the pieces' layers sample their mipmaps too. Every view of a piece (the pool,
## the NEXT bubble, the piece in the hand, the specials) is a PieceVisual, so its layers carry the filter. The
## default set's creature art and the specials import their mipmaps; the other sets are reported.
func test_the_piece_layers_sample_their_mipmaps() -> bool:
	var balance: Balance = Balance.load_default()
	var textures: CreatureTextures = CreatureTextures.new()
	var views: Array[PieceVisual] = []
	for number: int in range(1, 12):
		var view: PieceVisual = PieceVisual.new()
		view.setup(number, balance, textures, 60.0)
		views.append(view)
	for code: int in [SpecialPieces.PEARL, SpecialPieces.BUOY, SpecialPieces.JELLYFISH]:
		var special: PieceVisual = PieceVisual.new()
		special.setup_special(code, balance, textures, 60.0)
		views.append(special)
	for view: PieceVisual in views:
		var layers: Array[Node] = view.find_children("*", "Sprite2D", true, false)
		assert_true(layers.size() >= 1, "%s: layers" % view.creature_id)
		for layer: Node in layers:
			var sprite: Sprite2D = layer as Sprite2D
			assert_true(sprite.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "%s %s: linear with mipmaps" % [view.creature_id, sprite.name])
			if sprite.texture != null:
				assert_true(sprite.texture.get_image().has_mipmaps(), "%s %s: its texture has mipmaps" % [view.creature_id, sprite.name])
		view.free()
	assert_eq(int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter", 1)), 1, "the project default stays linear")
	# Every creature texture of every set has mipmaps (Board 2026-12-24: cs_candy_shore and cs_neon_reef
	# imported their 33 PNGs each without them until SOU-264).
	var catalog: SkinCatalog = SkinCatalog.load_default()
	var sets: int = 0
	for set_id: String in catalog.ids_in(SkinCatalog.CATEGORY_CREATURE_SET):
		var set_textures: CreatureTextures = CreatureTextures.for_set(set_id, catalog)
		var counted: int = 0
		var without: Array[String] = []
		for number: int in range(1, 12):
			var creature: String = balance.creature_id(number)
			for layer_name: String in [CreatureTextures.LAYER_BUBBLE_BACK, CreatureTextures.LAYER_BASE, CreatureTextures.LAYER_BUBBLE_FRONT, CreatureTextures.LAYER_EYES_OPEN, CreatureTextures.LAYER_EYES_CLOSED]:
				var texture: Texture2D = set_textures.get_layer(creature, layer_name)
				if texture == null:
					continue
				counted += 1
				if not texture.get_image().has_mipmaps():
					without.append("%s_%s" % [creature, layer_name])
		assert_true(counted > 0, "%s: its textures load" % set_id)
		assert_eq(without.size(), 0, "%s: every creature texture has mipmaps (without: %s)" % [set_id, without])
		print("  creature set %s: %d layer textures, all with mipmaps" % [set_id, counted])
		sets += 1
	assert_true(sets >= 3, "the default set and the two painted sets are checked (%d)" % sets)
	return true


# --- B25: the toast ------------------------------------------------------------------------------

func test_b25_the_toast_spawns_six_sparkles_from_the_picture_and_none_under_reduce_motion() -> bool:
	var layer: Control = Control.new()
	layer.size = Vector2(1080.0, 1920.0)
	tree().root.add_child(layer)
	var toast: BookToast = BookToast.new()
	toast.setup(4, Balance.load_default(), CreatureTextures.new(), 12)
	var toast_tween: Tween = toast.play(layer, false)
	toast_tween.pause()
	var sprays: Array[Control] = ResultKit.sprays(layer, BookToast.SPARKLE_TAG)
	assert_eq(sprays.size(), 1, "one spray at play()")
	var sprites: Array[TextureRect] = _spray_sprites(layer, BookToast.SPARKLE_TAG)
	assert_eq(sprites.size(), BookToast.SPARKLES, "6 sparkles")
	assert_eq(BookToast.SPARKLES, 6, "the spec's 6")
	if sprays.is_empty() or sprites.size() != 6:
		layer.free()
		return true
	# Board 2026-12-24: drawn in the toast over its plate and behind its row (picture, "NEW", name, coins).
	assert_eq(sprays[0].get_parent(), toast, "a child of the toast")
	assert_true(sprays[0].get_index() < toast.row().get_index(), "drawn before the row: behind the picture and the texts")
	assert_true(sprays[0].texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "the star's mipmaps are sampled")
	for index: int in range(6):
		assert_eq(sprites[index].texture, ResultKit.SPARKLE_STAR_ART, "#%d: the painted star" % index)
		var tint: Color = UiTokens.GOLD if index % 2 == 0 else Color.WHITE
		assert_true(Color(sprites[index].modulate, 1.0).is_equal_approx(tint), "#%d: GOLD and white alternating (%s)" % [index, sprites[index].modulate])
	# The spray's own tween stays paused while the row lays the picture out.
	var known: Array[Tween] = []
	(sprays[0].get_meta("tween") as Tween).pause()
	known.append(sprays[0].get_meta("tween") as Tween)
	await tree().process_frame
	var centre: Vector2 = toast.picture().get_global_rect().get_center()
	var expected_centre: Vector2 = toast.get_global_rect().position + toast.picture_centre()
	assert_true(centre.distance_to(expected_centre) < 0.5, "picture_centre() is the laid-out picture's centre (%s, %s)" % [centre, expected_centre])
	# The toast's fade-in is the plate's and the row's: the sparkles are not dimmed by it.
	assert_true(toast.self_modulate.a < 0.01 and toast.row().modulate.a < 0.01, "the plate and the row start transparent")
	assert_true(is_equal_approx(toast.modulate.a, 1.0), "the toast itself (and so the sparkles) is not faded in")
	# Board 2026-12-24 (second review): six angles that leave the texts free.
	var degrees: Array[float] = [-60.0, -100.0, -140.0, 140.0, 100.0, 60.0]
	var angles: Array[float] = BookToast.sparkle_angles()
	assert_eq(angles.size(), 6, "six angles")
	for index: int in range(mini(angles.size(), 6)):
		assert_true(is_equal_approx(angles[index], deg_to_rad(degrees[index])), "#%d at %.0f degrees" % [index, degrees[index]])
	# What no star may cross: "NEW", the seal, the name and the coins (icon and "+N").
	var keep_clear: Dictionary = _toast_keep_clear(toast)
	assert_eq(keep_clear.size(), 5, "the seal, NEW, the name, the coin icon and +N are measured")
	var closest: float = INF
	var box_overlap: float = 0.0
	var box_overlap_frames: Dictionary = {}
	var star: Image = ResultKit.SPARKLE_STAR_ART.get_image()
	if star.is_compressed():
		star.decompress()
	var seen_sides: Array[float] = []
	var frames: int = int(round(0.6 / FRAME))
	for frame: int in range(1, frames):
		_step_sprays(layer, BookToast.SPARKLE_TAG, known)
		var t: float = float(frame) * FRAME
		var p: float = t / 0.6
		for index: int in range(sprites.size()):
			if not is_instance_valid(sprites[index]):
				continue
			var sprite: TextureRect = sprites[index]
			var side: float = sprite.size.x
			seen_sides.append(side)
			assert_true(side >= 28.0 - EPS and side <= 40.0 + EPS, "t %.2f: box 28 to 40 px (%.1f)" % [t, side])
			var box: Rect2 = sprite.get_global_rect()
			for what: String in keep_clear:
				var rect: Rect2 = keep_clear[what]
				closest = minf(closest, _gap(box, rect))
				if box.intersects(rect):
					var corner: Rect2 = box.intersection(rect)
					box_overlap = maxf(box_overlap, maxf(corner.size.x, corner.size.y))
					box_overlap_frames[frame] = true
				# Crossing: a visible pixel of the star (texture alpha above 0.05) inside the rectangle.
				var crossing: int = _star_pixels_in(star, box, rect)
				assert_eq(crossing, 0, "t %.2f #%d (%.0f degrees): %d star pixels cross %s %s" % [t, index, degrees[index], crossing, what, rect])
			var at: Vector2 = box.get_center()
			var expected: Vector2 = centre + ResultKit.spray_offset(angles[index], 90.0, p, 38.0)
			assert_true(at.distance_to(expected) < 0.5, "t %.2f #%d: from the picture's edge (38 px), eased 90 px further (%s, %s)" % [t, index, at, expected])
			var alpha: float = sprite.modulate.a
			if p <= 0.6:
				assert_true(is_equal_approx(alpha, 1.0), "t %.2f: full alpha for the first 60 %% (%.2f)" % [t, alpha])
			else:
				assert_true(absf(alpha - (1.0 - (p - 0.6) / 0.4)) < 0.01, "t %.2f: fading after 60 %% (%.2f)" % [t, alpha])
		if frame == 6:
			assert_eq(_spray_sprites(layer, BookToast.SPARKLE_TAG).size(), 6, "all 6 alive at 0.1 s")
	assert_true(seen_sides.max() > 39.0 and seen_sides.min() < 29.0, "they twinkle between 28 and 40 px")
	print("  toast: no star pixel crosses the seal, NEW, the name or the coins; their boxes touch those rectangles by up to %.1f px in %d frames (closest gap %.1f px)" % [box_overlap, box_overlap_frames.size(), closest])
	_step_sprays(layer, BookToast.SPARKLE_TAG, known)
	await tree().process_frame
	assert_eq(_spray_sprites(layer, BookToast.SPARKLE_TAG).size(), 0, "gone after 0.6 s (freed)")
	# The toast's own timing is unchanged.
	assert_true(is_equal_approx(BookToast.FADE_IN_S, 0.15) and is_equal_approx(BookToast.HOLD_S, 0.35) and is_equal_approx(BookToast.RISE_S, 0.7), "0.15 / 0.35 / 0.7 s")
	toast_tween.kill()
	toast.queue_free()
	# Freed with the toast when it goes first.
	var second: BookToast = BookToast.new()
	var second_tween: Tween = second.play(layer, false)
	second_tween.kill()
	assert_eq(_spray_sprites(layer, BookToast.SPARKLE_TAG).size(), 6, "a new toast sparkles")
	layer.remove_child(second)
	second.free()
	await tree().process_frame
	assert_eq(_spray_sprites(layer, BookToast.SPARKLE_TAG).size(), 0, "nothing left once the toast is gone")
	# Reduce Motion: none.
	var still: BookToast = BookToast.new()
	var still_tween: Tween = still.play(layer, true)
	still_tween.kill()
	assert_eq(UiMotion.live_sparkles(layer), 0, "Reduce Motion: no sparkle")
	still.queue_free()
	layer.queue_free()
	await tree().process_frame
	return true


# --- B25: the coin count-up ---------------------------------------------------------------------

## Drives `screen`'s count-up (tween `count`) and its coin sprays frame by frame for `seconds`, checking each
## frame: at most 16 live, the sprites clear of every label's text and of every divider, no two overlapping by more
## than a quarter of a box, a new spray only 0.15 s or more after the last, `per_step` stars each.
## Returns [steps seen, sprays made, peak live].
func _drive_count(screen: Control, count: Tween, seconds: float, steps: Array[int], tag: String, per_step: int = 2) -> Array[int]:
	count.pause()
	var known: Array[Tween] = []
	var made: int = 0
	var peak: int = 0
	var peak_pairs: int = 0
	var last_spray_frame: int = -1000
	var closest_divider: float = INF
	var icon: Control = screen.get_node("%CoinIcon") as Control
	var dividers: Array[Control] = []
	for node: Node in screen.find_children("*Divider*", "ColorRect", true, false):
		dividers.append(node as Control)
	_closest_gap = INF
	_worst_overlap = 0.0
	for frame: int in range(int(round(seconds / FRAME))):
		if count.is_valid():
			count.custom_step(FRAME)
		var fresh: Array[Control] = []
		for spray: Control in ResultKit.sprays(screen, ResultKit.COIN_SPARKLE_TAG):
			if not known.has(spray.get_meta("tween") as Tween):
				fresh.append(spray)
		made += fresh.size()
		assert_true(fresh.size() <= 1, "%s frame %d: one spray at a time" % [tag, frame])
		if not fresh.is_empty():
			# 0.15 s of count time; a step lands on the frame after its time, so one frame of slack.
			var since: float = float(frame - last_spray_frame) * FRAME
			assert_true(since >= 0.15 - FRAME - 0.001, "%s frame %d: a spray %.3f s after the last (0.15 s of count time)" % [tag, frame, since])
			last_spray_frame = frame
			# No live spray shares the new one's angles.
			for spray: Control in ResultKit.sprays(screen, ResultKit.COIN_SPARKLE_TAG):
				if spray != fresh[0]:
					assert_true(int(spray.get_meta("coin_set", -1)) != int(fresh[0].get_meta("coin_set", -2)), "%s frame %d: a live spray already uses these angles" % [tag, frame])
		for spray: Control in fresh:
			assert_eq(spray.get_child_count(), per_step, "%s: %d sparkles per step" % [tag, per_step])
			# Drawn behind the coin icon: before the branch that holds it, in the same parent.
			var branch: Control = ResultKit.behind_layer(icon)
			assert_true(spray.get_parent() == branch.get_parent() and spray.get_index() < branch.get_index(), "%s: drawn behind the coin icon" % tag)
		_step_sprays(screen, ResultKit.COIN_SPARKLE_TAG, known)
		# The containers lay the new "+N" out at the frame's end, as on screen (every tween here is paused).
		await tree().process_frame
		var live: int = UiMotion.live_sparkles(screen)
		peak = maxi(peak, live)
		assert_true(live <= UiTokens.SPARKLE_MAX_LIVE, "%s: at most 16 live (%d)" % [tag, live])
		var boxes: Array[Rect2] = []
		for sprite: TextureRect in _spray_sprites(screen, ResultKit.COIN_SPARKLE_TAG):
			var box: Rect2 = sprite.get_global_rect()
			assert_true(box.size.x >= 20.0 - EPS and box.size.x <= 26.0 + EPS, "%s: box 26 to 20 px (%.1f)" % [tag, box.size.x])
			for label: Label in _labels(screen):
				var text: Rect2 = _text_rect(label)
				_closest_gap = minf(_closest_gap, _gap(box, text))
				assert_true(not box.intersects(text), "%s frame %d: a sparkle %s touches \"%s\" %s" % [tag, frame, box, label.text, text])
			for divider: Control in dividers:
				if not divider.is_visible_in_tree():
					continue
				var line: Rect2 = divider.get_global_rect()
				closest_divider = minf(closest_divider, _gap(box, line))
				assert_true(not box.intersects(line), "%s frame %d: a sparkle %s meets the divider %s" % [tag, frame, box, line])
			# No two live stars overlap by more than a quarter of the smaller one's box.
			for other: Rect2 in boxes:
				var shared: float = box.intersection(other).get_area() if box.intersects(other) else 0.0
				var share: float = shared / minf(box.get_area(), other.get_area())
				_worst_overlap = maxf(_worst_overlap, share)
				assert_true(share <= 0.25, "%s frame %d: two stars overlap by %.0f %% of a box" % [tag, frame, share * 100.0])
			boxes.append(box)
			peak_pairs = maxi(peak_pairs, boxes.size())
	print("  %s: %d sprays; the closest coin sparkle box came %.1f px from a label's text box and %.1f px from a divider (%d dividers); the largest overlap of two stars was %.0f %% of a box; at most %d stars live" % [tag, made, _closest_gap, closest_divider, dividers.size(), _worst_overlap * 100.0, peak_pairs])
	return [steps.size(), made, peak]


## The gap between two rectangles (0 when they touch or overlap).
func _gap(a: Rect2, b: Rect2) -> float:
	var dx: float = maxf(0.0, maxf(b.position.x - a.end.x, a.position.x - b.end.x))
	var dy: float = maxf(0.0, maxf(b.position.y - a.end.y, a.position.y - b.end.y))
	return Vector2(dx, dy).length()


func test_b25_game_over_count_up_sends_two_gold_sparkles_per_step() -> bool:
	_begin()
	var over: GameOverScreen = await _add(OVER_SCENE) as GameOverScreen
	over.follow_system_motion = false
	over.reduce_motion = false
	tree().root.size = Vector2i(1080, 1920)
	# Opened (its labels drawn) with no celebration, the pop settled.
	over.reduce_motion = true
	over.show_result(1240, 1500, 6, false)
	over.reduce_motion = false
	for frame: int in range(12):
		await tree().process_frame
	var steps: Array[int] = []
	over.coin_stepped.connect(func(index: int, _steps: int, _pitch: float) -> void: steps.append(index))
	over.show_coins(64, 2450, true)
	var count: Tween = over.get("_coin_tween") as Tween
	assert_true(count != null and count.is_valid(), "the count-up runs")
	var seconds: float = GameOverScreen.countup_seconds(64, Balance.load_default())
	var icon: Control = over.get_node("%CoinIcon") as Control
	var centre: Vector2 = icon.get_global_rect().get_center()
	# The first step's sparkles: at its frame, both on the icon's edge (34 px), going to -65 and -155 degrees.
	var first: Array[Control] = []
	var known: Array[Tween] = []
	count.pause()
	while first.is_empty() and count.is_valid():
		count.custom_step(FRAME)
		first = ResultKit.sprays(over, ResultKit.COIN_SPARKLE_TAG)
	assert_eq(first.size(), 1, "step 0 sends one spray")
	if not first.is_empty():
		var pair: Array[Node] = first[0].get_children()
		for sprite: Node in pair:
			assert_eq((sprite as TextureRect).modulate, Color(UiTokens.GOLD, 1.0), "tinted GOLD #FFC531")
			assert_eq((sprite as TextureRect).texture, ResultKit.SPARKLE_STAR_ART, "the painted star")
			assert_true(is_equal_approx((sprite as Control).size.x, 26.0), "box 26 px at the start")
			var from_centre: float = (sprite as Control).get_global_rect().get_center().distance_to(centre)
			assert_true(absf(from_centre - 34.0) < 1.0, "they leave the coin icon's edge, 34 px from its centre (%.1f)" % from_centre)
		var reach: float = 34.0 + 18.0
		assert_true(is_equal_approx(ResultKit.COIN_SPARKLE_START, 34.0) and is_equal_approx(ResultKit.COIN_SPARKLE_REACH, 18.0), "34 px out, then 18 px further")
		var frames: int = int(round(0.32 / FRAME))
		for frame: int in range(1, frames + 2):
			_step_sprays(over, ResultKit.COIN_SPARKLE_TAG, known)
			if frame >= frames:
				continue
			var p: float = float(frame) * FRAME / 0.32
			var alpha: float = (pair[0] as CanvasItem).modulate.a
			if p <= 0.5:
				assert_true(is_equal_approx(alpha, 1.0), "frame %d: full alpha for the first half (%.2f)" % [frame, alpha])
			else:
				assert_true(absf(alpha - (1.0 - (p - 0.5) / 0.5)) < 0.01, "frame %d: fading in the second half (%.2f)" % [frame, alpha])
			if frame == frames - 2:
				centre = icon.get_global_rect().get_center()
				var a: Vector2 = (pair[0] as Control).get_global_rect().get_center() - centre
				var b: Vector2 = (pair[1] as Control).get_global_rect().get_center() - centre
				assert_true(absf(rad_to_deg(a.angle()) + 65.0) < 1.0 and absf(rad_to_deg(b.angle()) + 155.0) < 1.0, "even steps: -65 and -155 degrees (%.1f, %.1f)" % [rad_to_deg(a.angle()), rad_to_deg(b.angle())])
				assert_true(a.length() > reach - 1.0 and a.length() <= reach + 0.5, "about %.0f px out near 0.32 s (%.1f)" % [reach, a.length()])
				assert_true((pair[0] as Control).size.x < 21.0, "the box ends near 20 px (%.1f)" % (pair[0] as Control).size.x)
		await tree().process_frame
		assert_true(not is_instance_valid(first[0]) or first[0].is_queued_for_deletion() or first[0].get_parent() == null, "freed after 0.32 s")
	assert_eq(ResultKit.coin_sparkle_angles(1), [deg_to_rad(-110.0), deg_to_rad(160.0)] as Array[float], "odd steps: -110 and 160 degrees")
	# The rest of the count on this clock: at most 16 live, never over a text or the divider, 0.15 s apart,
	# never two live sprays on the same angles: 6 sprays in the 8 steps of 0.15 s.
	var result: Array[int] = await _drive_count(over, count, seconds + 0.5, steps, "Game Over")
	var total: int = mini(64, Balance.load_default().get_int("coin_countup_steps"))
	assert_eq(steps.size(), total, "every step ran")
	assert_eq(result[1] + 1, 6, "6 sprays in 8 steps (%d)" % (result[1] + 1))
	await tree().process_frame
	assert_eq(_spray_sprites(over, ResultKit.COIN_SPARKLE_TAG).size(), 0, "nothing left after the count")
	# Skipped: the count jumps to its end and no coin sparkle stays.
	over.show_coins(64, 2450, true)
	count = over.get("_coin_tween") as Tween
	count.pause()
	while ResultKit.sprays(over, ResultKit.COIN_SPARKLE_TAG).is_empty() and count.is_valid():
		count.custom_step(FRAME)
	over.skip_coin_countup()
	assert_eq(_spray_sprites(over, ResultKit.COIN_SPARKLE_TAG).size(), 0, "skipped: no coin sparkle")
	# A cut count (not animated) and Reduce Motion: none.
	over.show_coins(64, 2450, false)
	assert_eq(_spray_sprites(over, ResultKit.COIN_SPARKLE_TAG).size(), 0, "a cut count: none")
	over.reduce_motion = true
	over.show_coins(64, 2450, true)
	count = over.get("_coin_tween") as Tween
	if count != null and count.is_valid():
		count.pause()
		for frame: int in range(int(seconds / FRAME) + 2):
			if count.is_valid():
				count.custom_step(FRAME)
	assert_eq(_spray_sprites(over, ResultKit.COIN_SPARKLE_TAG).size(), 0, "Reduce Motion: none")
	over.skip_coin_countup()
	# Closing frees whatever is alive.
	over.reduce_motion = false
	over.show_coins(64, 2450, true)
	count = over.get("_coin_tween") as Tween
	count.pause()
	while ResultKit.sprays(over, ResultKit.COIN_SPARKLE_TAG).is_empty() and count.is_valid():
		count.custom_step(FRAME)
	over.close()
	await tree().process_frame
	assert_eq(UiMotion.live_sparkles(over), 0, "closed: nothing left")
	return _end()


func test_b25_level_results_count_up_sends_two_gold_sparkles_per_step_clear_of_the_texts() -> bool:
	_begin()
	var win: LevelWinScreen = await _add(WIN_SCENE) as LevelWinScreen
	win.follow_system_motion = false
	win.reduce_motion = false
	tree().root.size = Vector2i(1080, 1920)
	for frame: int in range(4):
		await tree().process_frame
	# A full count of 85, a short one of 20 (a step every 0.05 s) and the daily row's 40 (one star per step).
	var coins_of: Dictionary = {"level": 85, "short": 20, "daily": 40}
	for kind: String in ["level", "short", "daily"]:
		var steps: Array[int] = []
		var on_step: Callable = func(index: int, _steps: int, _pitch: float) -> void: steps.append(index)
		win.coin_stepped.connect(on_step)
		# No new star: the count-up starts at once (the stars' sequence is not this test's).
		if kind == "daily":
			win.show_daily_win("2-1", 40, 140)
		else:
			win.show_win("3-5", 7, 0, int(coins_of[kind]), 0, 7, 500)
		# The pause before the count runs on this test's clock too; the count-up tween is made inside it.
		var sequence: Tween = win.get("_sequence") as Tween
		if sequence != null and sequence.is_valid():
			sequence.pause()
			var guard: int = 0
			while sequence.is_valid() and (win.get("_coin_tween") == null or not (win.get("_coin_tween") as Tween).is_valid()) and guard < 600:
				sequence.custom_step(FRAME)
				guard += 1
		var count: Tween = win.get("_coin_tween") as Tween
		assert_true(count != null and count.is_valid(), "%s: the count-up runs" % kind)
		if count == null or not count.is_valid():
			win.coin_stepped.disconnect(on_step)
			win.close()
			continue
		var coins: int = int(coins_of[kind])
		if kind == "daily":
			assert_true(win.daily_row_visible(), "daily: the row shows \"Daily\" left of the coin")
		var result: Array[int] = await _drive_count(win, count, GameOverScreen.countup_seconds(coins, Balance.load_default()) + 0.5, steps, kind, 1 if kind == "daily" else 2)
		assert_true(result[1] >= 1 and result[1] <= steps.size(), "%s: at most one spray per step it saw (%d of %d)" % [kind, result[1], steps.size()])
		if kind == "level":
			# A step every 0.15 s: the even and odd pairs alternate, and a step whose set is still alive (0.30 s
			# after it, of 0.32 s) sends nothing: steps 0, 1, 3, 4, 6, 7.
			assert_eq(result[1], 6, "level 85: 6 sprays in 8 steps")
		else:
			# Faster steps: a pair only when the last is 0.15 s old, so fewer sprays than steps.
			assert_true(result[1] < steps.size(), "%s: fewer sprays than steps (%d of %d)" % [kind, result[1], steps.size()])
		assert_true(result[2] <= 16, "%s: at most 16 live" % kind)
		await tree().process_frame
		assert_eq(_spray_sprites(win, ResultKit.COIN_SPARKLE_TAG).size(), 0, "%s: nothing left after the count" % kind)
		win.coin_stepped.disconnect(on_step)
		win.close()
	# Skip and Reduce Motion: none.
	win.show_win("3-5", 7, 0, 85, 0, 7, 500)
	win.skip()
	assert_eq(_spray_sprites(win, ResultKit.COIN_SPARKLE_TAG).size(), 0, "skipped: none")
	win.close()
	win.reduce_motion = true
	win.show_win("3-5", 7, 0, 85, 0, 7, 500)
	assert_true(win.get("_coin_tween") == null or not (win.get("_coin_tween") as Tween).is_valid(), "Reduce Motion: the count is a cut")
	assert_eq(_spray_sprites(win, ResultKit.COIN_SPARKLE_TAG).size(), 0, "Reduce Motion: none")
	win.close()
	await tree().process_frame
	assert_eq(UiMotion.live_sparkles(win), 0, "closed: nothing left")
	return _end()


# --- The review renderer ------------------------------------------------------------------------

## tools/render_b5_review.gd parses and runs every shot headless without a frame (capture off): the 4 merge
## sheets, the Skins tab and 5 previews, 3 toast moments and 2 x 3 count-up moments, and the 2 close-ups of the toast
## and the coin row (21 pictures).
func test_review_renderer_runs_without_capture() -> bool:
	var script: GDScript = load("res://tools/render_b5_review.gd") as GDScript
	assert_true(script != null and script.can_instantiate(), "the renderer parses")
	if script == null:
		return true
	var review: Variant = script.B5Review.new(tree(), "res://.godot/sou264_review_dry_run")
	review.capture = false
	var time_scale: float = Engine.time_scale
	# The renderer's stand-ins swap the shared power-ups' economy for an in-memory one: put it back after.
	var shared_economy: Economy = PowerUps._shared.economy if PowerUps._shared != null else null
	var code: int = await review.run_b5()
	if PowerUps._shared != null and shared_economy != null:
		PowerUps._shared.economy = shared_economy
	AdService.set_shared(null)
	AdOffers.set_shared(null)
	assert_eq(Engine.time_scale, time_scale, "the time scale is given back")
	assert_eq(code, 0, "it runs every shot")
	assert_eq((review.written as Array).size(), 21, "21 pictures")
	assert_true((review.written as Array).has("toast_closeup_2x.png") and (review.written as Array).has("coin_row_closeup_2x.png"), "the two close-ups")
	return true


func test_b25_the_coin_sparkle_helper_respects_the_live_cap_and_reduce_motion() -> bool:
	var layer: Control = Control.new()
	layer.size = Vector2(1080.0, 1920.0)
	tree().root.add_child(layer)
	var icon: Control = Control.new()
	icon.size = Vector2(72.0, 72.0)
	icon.position = Vector2(500.0, 600.0)
	layer.add_child(icon)
	assert_eq(ResultKit.coin_sparkles(layer, icon, 0, true), null, "Reduce Motion: none")
	# A pair only when the newest left 0.15 s of count time before (Board 2026-12-24, option 1a): with a step
	# every 0.05 s, steps 1 and 2 send nothing, step 3 does.
	var first: Control = ResultKit.coin_sparkles(layer, icon, 0, false, 0.05)
	assert_true(first != null and first.get_child_count() == 2, "a pair")
	assert_eq(int(first.get_meta("coin_set")), ResultKit.COIN_SET_EVEN, "the first pair at -65 and -155 degrees")
	assert_eq(ResultKit.coin_sparkles(layer, icon, 1, false, 0.05), null, "none 0.05 s later")
	assert_eq(ResultKit.coin_sparkles(layer, icon, 2, false, 0.05), null, "none 0.10 s later")
	var second: Control = ResultKit.coin_sparkles(layer, icon, 3, false, 0.05)
	assert_true(second != null, "a pair 0.15 s later")
	assert_eq(int(second.get_meta("coin_set")) if second != null else -1, ResultKit.COIN_SET_ODD, "the next pair at -110 and 160 degrees")
	# A set is not used again while a spray of it lives (an 18 px path: a new star would sit on the old one).
	assert_eq(ResultKit.coin_sparkles(layer, icon, 6, false, 0.05), null, "the even set is still alive: none")
	var tween: Tween = first.get_meta("tween") as Tween
	tween.pause()
	for frame: int in range(20):
		tween.custom_step(FRAME)
	assert_true(ResultKit.sprays(layer, ResultKit.COIN_SPARKLE_TAG).size() == 1, "the first pair ended (0.32 s)")
	var third: Control = ResultKit.coin_sparkles(layer, icon, 9, false, 0.05)
	assert_true(third != null and int(third.get_meta("coin_set")) == ResultKit.COIN_SET_EVEN, "the even set again once its last pair ended")
	# Each spray is drawn behind the icon (before it in their parent).
	for spray: Control in ResultKit.sprays(layer, ResultKit.COIN_SPARKLE_TAG):
		assert_true(spray.get_parent() == layer and spray.get_index() < icon.get_index(), "behind the icon")
	ResultKit.free_sprays(layer, ResultKit.COIN_SPARKLE_TAG)
	assert_eq(UiMotion.live_sparkles(layer), 0, "free_sprays clears them")
	# The daily row (option 2a): one star straight up.
	var single: Control = ResultKit.coin_sparkles(layer, icon, 3, false, 0.15, true)
	assert_true(single != null and single.get_child_count() == 1, "one star")
	assert_eq(ResultKit.coin_sparkle_angles(3, true), [deg_to_rad(-90.0)] as Array[float], "at -90 degrees")
	ResultKit.free_sprays(layer, ResultKit.COIN_SPARKLE_TAG)
	# The 16 cap: other sparkles already on the screen leave no room for a pair.
	var others: Control = Control.new()
	others.set_meta("sparkle_burst", true)
	layer.add_child(others)
	for index: int in range(15):
		others.add_child(Control.new())
	assert_eq(ResultKit.coin_sparkles(layer, icon, 0, false), null, "15 live: no room for a pair")
	assert_true(ResultKit.coin_sparkles(layer, icon, 0, false, 0.15, true) != null, "room for one star")
	assert_eq(UiMotion.live_sparkles(layer), 16, "16 live at most")
	ResultKit.free_sprays(layer, ResultKit.COIN_SPARKLE_TAG)
	others.free()
	layer.queue_free()
	await tree().process_frame
	return true
