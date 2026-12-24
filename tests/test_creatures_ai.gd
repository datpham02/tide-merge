extends TestCase
## The AI creature layers (SOU-246, SOU-258): the 11 Classic creatures of assets/creatures/ (from
## art_src/creatures_ai/) and the two set folders (each from its own source in art_src/skins_ai/) are the export of
## tools/export_creatures_ai.gd. Checks the committed files, not the tool run: every layer is a 512 px imported
## texture; every base reaches at most r 190 of the pivot and carries no alpha between 0 and 0.06; every eyes_open
## and eyes_closed pixel lies inside its own base's alpha; Classic's closed eyes are navy #2B2D42 only and a set's
## are its creature's lash colour only; every set has base, open and closed eyes for all 11 and they are its own,
## not Classic's; Classic's files are the blobs merged on main (the bubbles and, since SOU-258, the 33 creature
## layers); both eyes.json files describe all 11 creatures.

const Tool: GDScript = preload("res://tools/export_creatures_ai.gd")
const DIR: String = "res://assets/creatures/"
const SKINS: String = "res://assets/skins/"
const EYES_JSON: String = "res://art_src/creatures_ai/eyes.json"
const SKIN_EYES_JSON: String = "res://art_src/skins_ai/eyes.json"
const SKIN_SOURCES: String = "res://art_src/skins_ai/"
const SPECIES: Array[String] = [
	"plankton", "shrimp", "crab", "clownfish", "puffer", "turtle",
	"octopus", "dolphin", "shark", "whale", "blue_whale",
]
const SETS: Array[String] = ["cs_candy_shore", "cs_neon_reef"]
const LAYERS: Array[String] = ["base", "eyes_open", "eyes_closed"]
const TWO_EYED: Array[String] = ["crab", "octopus", "plankton", "puffer"]
const CANVAS: int = 512
const PIVOT: float = 256.0
const REACH_MAX: float = 190.0
## Alpha at or below this is "below 0.06" (0.06 x 255 = 15.3).
const ALPHA_EMPTY: int = 15
const NAVY: Color = Color("#2B2D42")
## SOU-258: Classic is never written by the set export. Git blob ids of Classic's creature layers on main (e79473d,
## `git ls-files -s assets/creatures/`); the bubble layers are the tool's BUBBLE_BLOBS.
const CLASSIC_BLOBS: Dictionary = {
	"blue_whale_base": "84946ab87f6e5511d7c668b7f8daa2cd712e9b2f",
	"blue_whale_eyes_closed": "0dbb0b43fa5a29cdfd59ce12dd99d8ec7a89ea72",
	"blue_whale_eyes_open": "ca856185dc4e72850d8753c74cd9650334e2deb4",
	"clownfish_base": "6ca54064373504a27c7afa99f412923fd4009675",
	"clownfish_eyes_closed": "4624f58333573011253d6591db46815345e5ae88",
	"clownfish_eyes_open": "0c3107e408d3642b4b65987c3c709f72e6396dcb",
	"crab_base": "173903800ea42b5ea69eca9567cf5ce49add537e",
	"crab_eyes_closed": "08e39ad2cfecd92e401264b1035d3325cbafd9a2",
	"crab_eyes_open": "e5eee91a0abfdfc20405fe8910172844390b8229",
	"dolphin_base": "4ebdcaec512f9ac6c5bd7d2f7d93a8ce039bc951",
	"dolphin_eyes_closed": "224a55a4887aea44829a30dc5a7b333e5b78bacd",
	"dolphin_eyes_open": "2d7931a16ccb596c00de1363c6570e81873bad2f",
	"octopus_base": "824e177ecec9bb4f8ed30066f92ce1822bbf4e5f",
	"octopus_eyes_closed": "0b0a0eef7573958a0a4cb3451993d72726165db4",
	"octopus_eyes_open": "6409445b936c8fa27a323fa3c7874d6c81f88960",
	"plankton_base": "72d439ead94f82ce957d6a6ae37c9c02de2435d0",
	"plankton_eyes_closed": "f2db3bfc8a11f17da46e57f26fd7ab0c8fdef5f2",
	"plankton_eyes_open": "66578bd42fa9ad410d971b11b9104723760ab85f",
	"puffer_base": "f20765fb7e51356564ada0f71b284b8e548f9326",
	"puffer_eyes_closed": "fd5d0c3a97ae4b336a7984b814cb031a615730e6",
	"puffer_eyes_open": "761d0e76ee79750962519a067358a6f2d2203458",
	"shark_base": "2dc9018c932a3611e611bda6c6905a40277e5912",
	"shark_eyes_closed": "3763dfbca192c2255e0c50279b925dac0ecf0f1c",
	"shark_eyes_open": "a4380e5b97c974cbd2d184118548f0631d5ad7fd",
	"shrimp_base": "9e210ba1148e3475ba1a9ad685574d0ae5cc7584",
	"shrimp_eyes_closed": "83d85185acd983b20c1caf3e9175123b8f9e5f27",
	"shrimp_eyes_open": "135fd4c082e65d694566f0de79a6e204874aa124",
	"turtle_base": "5c367056d1f2a43ea4a6ab28ce035e338389c559",
	"turtle_eyes_closed": "d115183ffc44f379318ca35f11529307a9b60cfb",
	"turtle_eyes_open": "25212af8e853b9ba7af7bd23fb90db3e1c8f8f97",
	"whale_base": "7f14a3c2ed34a33e931f21d587be4a8eaa6b0d47",
	"whale_eyes_closed": "2a3b2d03dd090694483bb08b0195ae1d3df3beff",
	"whale_eyes_open": "c6d4e577ef74fecab37d06b4075fa7f70ef94de1",
}

var _images: Dictionary = {}


func _image(path: String) -> Image:
	if _images.has(path):
		return _images[path]
	var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
	if img != null and not img.is_empty():
		img.convert(Image.FORMAT_RGBA8)
	_images[path] = img
	return img


func _layer(sp: String, layer: String) -> Image:
	return _image("%s%s_%s.png" % [DIR, sp, layer])


func _set_layer(set_id: String, sp: String, layer: String) -> Image:
	return _image("%s%s/%s_%s.png" % [SKINS, set_id, sp, layer])


## The 512 px layers of `sp` in one variant ("" = Classic): layer -> Image.
func _variant(set_id: String, sp: String) -> Dictionary:
	var result: Dictionary = {}
	for layer: String in LAYERS:
		result[layer] = _layer(sp, layer) if set_id.is_empty() else _set_layer(set_id, sp, layer)
	return result


## [pixels with alpha > ALPHA_EMPTY beyond r REACH_MAX, pixels with alpha in 1..ALPHA_EMPTY]
func _reach_and_faint(img: Image) -> Array[int]:
	var data: PackedByteArray = img.get_data()
	var beyond: int = 0
	var faint: int = 0
	var lim: float = REACH_MAX * REACH_MAX
	for i: int in CANVAS * CANVAS:
		var a: int = data[i * 4 + 3]
		if a == 0:
			continue
		if a <= ALPHA_EMPTY:
			faint += 1
			continue
		var dx: float = float(i % CANVAS) + 0.5 - PIVOT
		var dy: float = float(i / CANVAS) + 0.5 - PIVOT
		if dx * dx + dy * dy > lim:
			beyond += 1
	return [beyond, faint]


func _json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func test_every_layer_is_a_512_px_imported_texture() -> bool:
	for sp: String in SPECIES:
		for layer: String in ["bubble_back", "base", "bubble_front", "eyes_open", "eyes_closed"]:
			var path: String = "%s%s_%s.png" % [DIR, sp, layer]
			assert_true(ResourceLoader.exists(path), "%s is imported" % path)
			var texture: Texture2D = load(path) as Texture2D
			assert_true(texture != null and texture.get_width() == CANVAS and texture.get_height() == CANVAS, "%s is a %d px texture" % [path, CANVAS])
			var img: Image = _image(path)
			assert_true(img != null and img.get_size() == Vector2i(CANVAS, CANVAS), "%s loads as a %d px image" % [path, CANVAS])
		# SOU-258: every set has its own base, open and closed eyes for all 11.
		for set_id: String in SETS:
			for layer: String in LAYERS:
				var path: String = "%s%s/%s_%s.png" % [SKINS, set_id, sp, layer]
				assert_true(ResourceLoader.exists(path), "%s is imported" % path)
				var texture: Texture2D = load(path) as Texture2D
				assert_true(texture != null and texture.get_width() == CANVAS and texture.get_height() == CANVAS, "%s is a %d px texture" % [path, CANVAS])
	return true


func test_bases_reach_at_most_r_190_and_carry_no_faint_alpha() -> bool:
	for sp: String in SPECIES:
		var layers: Array[Image] = []
		var names: Array[String] = []
		for set_id: String in [""] + SETS:
			for layer: String in LAYERS:
				layers.append(_layer(sp, layer) if set_id.is_empty() else _set_layer(set_id, sp, layer))
				names.append(("Classic " if set_id.is_empty() else set_id + " ") + layer)
		for i: int in layers.size():
			if layers[i] == null:
				assert_true(false, "%s %s loads" % [sp, names[i]])
				continue
			var counts: Array[int] = _reach_and_faint(layers[i])
			assert_eq(counts[0], 0, "%s %s: pixels beyond r %d" % [sp, names[i], int(REACH_MAX)])
			assert_eq(counts[1], 0, "%s %s: pixels with alpha between 0 and 0.06" % [sp, names[i]])
	return true


## Every eye layer lies inside its OWN base's alpha (a set's eyes inside the set's base, Classic's inside Classic's).
func test_eye_layers_lie_inside_the_base_alpha_and_are_not_empty() -> bool:
	for sp: String in SPECIES:
		for set_id: String in [""] + SETS:
			var tag: String = sp if set_id.is_empty() else "%s/%s" % [set_id, sp]
			var layers: Dictionary = _variant(set_id, sp)
			var base: Image = layers["base"]
			if base == null:
				assert_true(false, "%s base loads" % tag)
				continue
			var b: PackedByteArray = base.get_data()
			for layer: String in ["eyes_open", "eyes_closed"]:
				var img: Image = layers[layer]
				if img == null:
					assert_true(false, "%s %s loads" % [tag, layer])
					continue
				assert_true(not img.is_invisible(), "%s %s has pixels" % [tag, layer])
				var a: PackedByteArray = img.get_data()
				var outside: int = 0
				for i: int in range(3, a.size(), 4):
					if a[i] > ALPHA_EMPTY and b[i] <= ALPHA_EMPTY:
						outside += 1
				assert_eq(outside, 0, "%s %s: pixels outside the base's alpha" % [tag, layer])
	return true


## Opaque closed-eye pixels of `img` that are not `colour` (within 6 of 255 per channel): [opaque, off].
func _lash_pixels(img: Image, colour: Color) -> Array[int]:
	var data: PackedByteArray = img.get_data()
	var off: int = 0
	var opaque: int = 0
	for i: int in CANVAS * CANVAS:
		if data[i * 4 + 3] < 200:
			continue
		opaque += 1
		if absi(data[i * 4] - colour.r8) > 6 or absi(data[i * 4 + 1] - colour.g8) > 6 or absi(data[i * 4 + 2] - colour.b8) > 6:
			off += 1
	return [opaque, off]


## Classic's closed eyes are navy lines only; a set's are its creature's `lash` of art_src/skins_ai/eyes.json only
## (SOU-258: a light lash where navy does not read on a dark Neon Reef body).
func test_closed_eyes_are_lash_lines_only() -> bool:
	var skin_eyes: Dictionary = _json(SKIN_EYES_JSON)
	for sp: String in SPECIES:
		for set_id: String in [""] + SETS:
			var tag: String = sp if set_id.is_empty() else "%s/%s" % [set_id, sp]
			var img: Image = _layer(sp, "eyes_closed") if set_id.is_empty() else _set_layer(set_id, sp, "eyes_closed")
			if img == null:
				assert_true(false, "%s eyes_closed loads" % tag)
				continue
			var colour: Color = NAVY
			if not set_id.is_empty():
				colour = Color(str(skin_eyes["sets"][set_id]["creatures"][sp].get("lash", "")))
			var counts: Array[int] = _lash_pixels(img, colour)
			assert_true(counts[0] > 0, "%s: the closed eyes have opaque pixels" % tag)
			assert_eq(counts[1], 0, "%s: opaque closed-eye pixels that are not %s" % [tag, Tool._hex_static(colour)])
	return true


## SOU-258: a set's three layers are its own drawing, not Classic's files and not Classic's eyes.
func test_set_layers_are_the_sets_own() -> bool:
	for sp: String in SPECIES:
		for set_id: String in SETS:
			for layer: String in LAYERS:
				var path: String = "%s%s/%s_%s.png" % [SKINS, set_id, sp, layer]
				var classic_path: String = "%s%s_%s.png" % [DIR, sp, layer]
				assert_true(FileAccess.get_file_as_bytes(path) != FileAccess.get_file_as_bytes(classic_path),
					"%s/%s %s is not Classic's file" % [set_id, sp, layer])
			var classic: Image = _layer(sp, "eyes_open")
			var own: Image = _set_layer(set_id, sp, "eyes_open")
			if classic != null and own != null:
				assert_true(classic.get_data() != own.get_data(), "%s/%s: the open eyes are cut from the set's source" % [set_id, sp])
	return true


## SOU-258: the set export never writes Classic. Every Classic creature layer is the blob merged on main.
func test_classic_files_are_unchanged() -> bool:
	for sp: String in SPECIES:
		for layer: String in LAYERS:
			var path: String = "%s%s_%s.png" % [DIR, sp, layer]
			assert_eq(Tool.git_blob_sha1(FileAccess.get_file_as_bytes(path)), str(CLASSIC_BLOBS["%s_%s" % [sp, layer]]),
				"%s is main's" % path)
	return true


## The 22 set sources are in the build's art folder: 1254 x 1254 WebP with alpha, one per creature and set.
func test_the_set_sources_are_there() -> bool:
	for set_id: String in SETS:
		for sp: String in SPECIES:
			var path: String = "%s%s/%s.webp" % [SKIN_SOURCES, set_id, sp]
			var img: Image = Image.new()
			assert_eq(img.load_webp_from_buffer(FileAccess.get_file_as_bytes(path)), OK, "%s reads" % path)
			assert_eq(img.get_size(), Vector2i(Tool.SET_SOURCE_SIZE, Tool.SET_SOURCE_SIZE), "%s is %d px" % [path, Tool.SET_SOURCE_SIZE])
			assert_true(img.detect_alpha() != Image.ALPHA_NONE, "%s has alpha" % path)
	return true


func test_bubble_layers_are_the_blobs_merged_on_main() -> bool:
	var blobs: Dictionary = Tool.BUBBLE_BLOBS
	for sp: String in SPECIES:
		for layer: String in ["bubble_back", "bubble_front"]:
			var path: String = "%s%s_%s.png" % [DIR, sp, layer]
			assert_eq(Tool.git_blob_sha1(FileAccess.get_file_as_bytes(path)), str(blobs[layer]), "%s unchanged" % path)
	return true


## One creature of an eyes.json: its eyes (as many as Classic has), cheeks, and the eye centres in the source.
func _assert_eye_spec(tag: String, spec: Dictionary, sp: String, source_size: int) -> void:
	var eyes: Array = spec.get("eyes", [])
	assert_eq(eyes.size(), 2 if TWO_EYED.has(sp) else 1, "%s: number of eyes" % tag)
	for e: Dictionary in eyes:
		var c: Array = e.get("centre", [])
		var r: Array = e.get("radii", [])
		assert_true(c.size() == 2 and r.size() == 2 and float(r[0]) > 0.0 and float(r[1]) > 0.0, "%s: eye has a centre and radii" % tag)
		if c.size() == 2:
			assert_true(float(c[0]) >= 0.0 and float(c[0]) < source_size and float(c[1]) >= 0.0 and float(c[1]) < source_size,
				"%s: eye centre in source pixels" % tag)
		assert_true(e.has("rotation"), "%s: eye has a rotation" % tag)
	assert_true(not (spec.get("cheeks", []) as Array).is_empty(), "%s: cheeks listed" % tag)
	var fit: Dictionary = spec.get("fit", {})
	assert_true((fit.get("origin", []) as Array).size() == 2 and int(fit.get("side", 0)) > 0, "%s: the fit is recorded" % tag)


func test_eyes_json_describes_every_creature() -> bool:
	var creatures: Dictionary = _json(EYES_JSON).get("creatures", {})
	for sp: String in SPECIES:
		assert_true(creatures.has(sp), "eyes.json has %s" % sp)
		if creatures.has(sp):
			_assert_eye_spec(sp, creatures[sp], sp, Tool.SOURCE_SIZE)
	return true


## SOU-258: art_src/skins_ai/eyes.json measures each set's eyes on its own source, with a lash colour that reads.
func test_the_set_eyes_json_describes_every_creature_of_both_sets() -> bool:
	var sets: Dictionary = _json(SKIN_EYES_JSON).get("sets", {})
	var classic: Dictionary = _json(EYES_JSON).get("creatures", {})
	for set_id: String in SETS:
		assert_true(sets.has(set_id), "the set eyes.json has %s" % set_id)
		var creatures: Dictionary = (sets.get(set_id, {}) as Dictionary).get("creatures", {})
		for sp: String in SPECIES:
			var tag: String = "%s/%s" % [set_id, sp]
			assert_true(creatures.has(sp), "%s is listed" % tag)
			if not creatures.has(sp):
				continue
			var spec: Dictionary = creatures[sp]
			_assert_eye_spec(tag, spec, sp, Tool.SET_SOURCE_SIZE)
			var lash: String = str(spec.get("lash", ""))
			assert_true(Color.html_is_valid(lash), "%s: a lash colour (%s)" % [tag, lash])
			# Measured, not copied: the set's eyes are not Classic's numbers scaled.
			var own: Array = (spec["eyes"] as Array)[0]["centre"]
			var theirs: Array = ((classic[sp] as Dictionary)["eyes"] as Array)[0]["centre"]
			assert_true(own != theirs, "%s: the eye is measured on the set's source" % tag)
	return true


## SOU-258: the two sets differ from Classic and from each other (they are their own drawings, not recolours):
## for every creature the mean colour of the set's base is at least 6 (CIE76) from Classic's and from the other set's.
func test_the_sets_look_different_from_classic_and_each_other() -> bool:
	for sp: String in SPECIES:
		var means: Array[Vector3] = []
		for set_id: String in [""] + SETS:
			var img: Image = _layer(sp, "base") if set_id.is_empty() else _set_layer(set_id, sp, "base")
			means.append(_mean_lab(img) if img != null else Vector3.ZERO)
		assert_true(means[1].distance_to(means[0]) >= 6.0, "%s: Candy Shore differs from Classic (dE %.1f)" % [sp, means[1].distance_to(means[0])])
		assert_true(means[2].distance_to(means[0]) >= 6.0, "%s: Neon Reef differs from Classic (dE %.1f)" % [sp, means[2].distance_to(means[0])])
		assert_true(means[1].distance_to(means[2]) >= 6.0, "%s: the two sets differ (dE %.1f)" % [sp, means[1].distance_to(means[2])])
	return true


func _mean_lab(img: Image) -> Vector3:
	var data: PackedByteArray = img.get_data()
	var sum: Vector3 = Vector3.ZERO
	var n: int = 0
	for i: int in range(0, data.size(), 16):
		if data[i + 3] == 255:
			sum += Tool.lab(Color8(data[i], data[i + 1], data[i + 2]))
			n += 1
	return sum / float(maxi(n, 1))


## The resize's opaque interior is fully opaque (the skin validator counts body pixels at alpha 255), in Classic
## and in both sets.
func test_the_base_interior_is_fully_opaque() -> bool:
	for sp: String in SPECIES:
		for set_id: String in [""] + SETS:
			var img: Image = _layer(sp, "base") if set_id.is_empty() else _set_layer(set_id, sp, "base")
			if img == null:
				continue
			var data: PackedByteArray = img.get_data()
			var solid: int = 0
			var inside: int = 0
			for i: int in CANVAS * CANVAS:
				var a: int = data[i * 4 + 3]
				if a > 127:
					inside += 1
					if a == 255:
						solid += 1
			assert_true(float(solid) >= 0.9 * float(inside), "%s %s: %d of %d opaque pixels are at 255" % [set_id, sp, solid, inside])
	return true


func test_outline_ink_covers_the_ai_navy() -> bool:
	assert_true(Tool.is_ink(NAVY), "#2B2D42 is ink")
	assert_true(Tool.is_ink(Color("#14122B")), "the AI's deeper navy is ink")
	assert_true(not Tool.is_ink(Color("#5A2D82")), "a purple is not ink")
	assert_true(not Tool.is_ink(Color("#7A1A10")), "a dark red shade is not ink")
	assert_eq(Tool.body_weight(Color.WHITE), 0.0, "white is kept")
	assert_eq(Tool.body_weight(Color("#6FBF4A")), 1.0, "a body green is recoloured")
	return true


func test_the_lash_path_spans_90_percent_of_the_eye() -> bool:
	var e: Dictionary = {"centre": Vector2(100.0, 200.0), "radii": Vector2(20.0, 25.0), "rotation": 0.0}
	var path: String = Tool.lash_path(e, 6.0)
	assert_true(path.contains('stroke="#2B2D42"') and path.contains('stroke-linecap="round"'), "navy, round caps")
	assert_true(path.contains("M 82.00 ") and path.contains(" 118.00 "), "ends at 90 % of the 40 px width")
	assert_true(path.contains('stroke-width="6.00"'), "the given weight")
	assert_true(Tool.lash_path(e, 6.0, "#EAF6FF").contains('stroke="#EAF6FF"'), "a set's lash colour (SOU-258)")
	assert_true(is_equal_approx(Tool.ellipse_distance(e, Vector2(120.0, 200.0)), 0.0), "the ellipse edge is at distance 0")
	assert_true(Tool.ellipse_distance(e, Vector2(100.0, 200.0)) < 0.0, "the centre is inside")
	return true
