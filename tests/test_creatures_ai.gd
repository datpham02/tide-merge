extends TestCase
## The AI creature layers (SOU-246): the 11 creatures of assets/creatures/ and the two set folders are the export
## of tools/export_creatures_ai.gd from art_src/creatures_ai/. Checks the committed files, not the tool run:
## every layer is a 512 px imported texture; the base and both set bases reach at most r 190 of the pivot and
## carry no alpha between 0 and 0.06; every eyes_open and eyes_closed pixel lies inside the base's alpha; the
## closed eyes are navy #2B2D42 only; the set bases keep the Classic alpha and the dark outline pixels; the bubble
## layers are the blobs merged on main (the tool's constants); eyes.json and sets.json describe all 11 creatures.

const Tool: GDScript = preload("res://tools/export_creatures_ai.gd")
const DIR: String = "res://assets/creatures/"
const SKINS: String = "res://assets/skins/"
const EYES_JSON: String = "res://art_src/creatures_ai/eyes.json"
const SETS_JSON: String = "res://art_src/creatures_ai/sets.json"
const SPECIES: Array[String] = [
	"plankton", "shrimp", "crab", "clownfish", "puffer", "turtle",
	"octopus", "dolphin", "shark", "whale", "blue_whale",
]
const SETS: Array[String] = ["cs_candy_shore", "cs_neon_reef"]
const TWO_EYED: Array[String] = ["crab", "octopus", "plankton", "puffer"]
const CANVAS: int = 512
const PIVOT: float = 256.0
const REACH_MAX: float = 190.0
## Alpha at or below this is "below 0.06" (0.06 x 255 = 15.3).
const ALPHA_EMPTY: int = 15
const NAVY: Color = Color("#2B2D42")
## A dark pixel of the Classic base (max of R, G, B over 255 below this) is outline; the sets keep it.
const DARK_VALUE: float = 0.28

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


func _set_base(set_id: String, sp: String) -> Image:
	return _image("%s%s/%s_base.png" % [SKINS, set_id, sp])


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
		for set_id: String in SETS:
			var path: String = "%s%s/%s_base.png" % [SKINS, set_id, sp]
			assert_true(ResourceLoader.exists(path), "%s is imported" % path)
			var img: Image = _image(path)
			assert_true(img != null and img.get_size() == Vector2i(CANVAS, CANVAS), "%s loads as a %d px image" % [path, CANVAS])
	return true


func test_bases_reach_at_most_r_190_and_carry_no_faint_alpha() -> bool:
	for sp: String in SPECIES:
		var layers: Array[Image] = [_layer(sp, "base"), _layer(sp, "eyes_open"), _layer(sp, "eyes_closed")]
		var names: Array[String] = ["base", "eyes_open", "eyes_closed"]
		for set_id: String in SETS:
			layers.append(_set_base(set_id, sp))
			names.append(set_id)
		for i: int in layers.size():
			if layers[i] == null:
				assert_true(false, "%s %s loads" % [sp, names[i]])
				continue
			var counts: Array[int] = _reach_and_faint(layers[i])
			assert_eq(counts[0], 0, "%s %s: pixels beyond r %d" % [sp, names[i], int(REACH_MAX)])
			assert_eq(counts[1], 0, "%s %s: pixels with alpha between 0 and 0.06" % [sp, names[i]])
	return true


func test_eye_layers_lie_inside_the_base_alpha_and_are_not_empty() -> bool:
	for sp: String in SPECIES:
		var base: Image = _layer(sp, "base")
		if base == null:
			assert_true(false, "%s base loads" % sp)
			continue
		var b: PackedByteArray = base.get_data()
		for layer: String in ["eyes_open", "eyes_closed"]:
			var img: Image = _layer(sp, layer)
			if img == null:
				assert_true(false, "%s %s loads" % [sp, layer])
				continue
			assert_true(not img.is_invisible(), "%s %s has pixels" % [sp, layer])
			var a: PackedByteArray = img.get_data()
			var outside: int = 0
			for i: int in range(3, a.size(), 4):
				if a[i] > ALPHA_EMPTY and b[i] <= ALPHA_EMPTY:
					outside += 1
			assert_eq(outside, 0, "%s %s: pixels outside the base's alpha" % [sp, layer])
	return true


func test_closed_eyes_are_navy_lines_only() -> bool:
	for sp: String in SPECIES:
		var img: Image = _layer(sp, "eyes_closed")
		if img == null:
			assert_true(false, "%s eyes_closed loads" % sp)
			continue
		var data: PackedByteArray = img.get_data()
		var off: int = 0
		var opaque: int = 0
		for i: int in CANVAS * CANVAS:
			if data[i * 4 + 3] < 200:
				continue
			opaque += 1
			if absi(data[i * 4] - NAVY.r8) > 6 or absi(data[i * 4 + 1] - NAVY.g8) > 6 or absi(data[i * 4 + 2] - NAVY.b8) > 6:
				off += 1
		assert_true(opaque > 0, "%s: the closed eyes have opaque pixels" % sp)
		assert_eq(off, 0, "%s: opaque closed-eye pixels that are not #2B2D42" % sp)
	return true


func test_set_bases_keep_the_classic_alpha_and_the_dark_outline() -> bool:
	for sp: String in SPECIES:
		var classic: Image = _layer(sp, "base")
		if classic == null:
			assert_true(false, "%s base loads" % sp)
			continue
		var c: PackedByteArray = classic.get_data()
		for set_id: String in SETS:
			var img: Image = _set_base(set_id, sp)
			if img == null:
				assert_true(false, "%s/%s loads" % [set_id, sp])
				continue
			var s: PackedByteArray = img.get_data()
			var alpha_diff: int = 0
			var outline_diff: int = 0
			var changed: int = 0
			for i: int in CANVAS * CANVAS:
				if c[i * 4 + 3] != s[i * 4 + 3]:
					alpha_diff += 1
				if c[i * 4 + 3] == 0:
					continue
				var same: bool = c[i * 4] == s[i * 4] and c[i * 4 + 1] == s[i * 4 + 1] and c[i * 4 + 2] == s[i * 4 + 2]
				if not same:
					changed += 1
				var v: int = maxi(c[i * 4], maxi(c[i * 4 + 1], c[i * 4 + 2]))
				if float(v) / 255.0 < DARK_VALUE and not same:
					outline_diff += 1
			assert_eq(alpha_diff, 0, "%s/%s: alpha differs from Classic" % [set_id, sp])
			assert_eq(outline_diff, 0, "%s/%s: dark outline pixels changed" % [set_id, sp])
			assert_true(changed > 0, "%s/%s: the body is recoloured" % [set_id, sp])
	return true


func test_bubble_layers_are_the_blobs_merged_on_main() -> bool:
	var blobs: Dictionary = Tool.BUBBLE_BLOBS
	for sp: String in SPECIES:
		for layer: String in ["bubble_back", "bubble_front"]:
			var path: String = "%s%s_%s.png" % [DIR, sp, layer]
			assert_eq(Tool.git_blob_sha1(FileAccess.get_file_as_bytes(path)), str(blobs[layer]), "%s unchanged" % path)
	return true


func test_eyes_json_describes_every_creature() -> bool:
	var data: Dictionary = _json(EYES_JSON)
	var creatures: Dictionary = data.get("creatures", {})
	for sp: String in SPECIES:
		assert_true(creatures.has(sp), "eyes.json has %s" % sp)
		if not creatures.has(sp):
			continue
		var eyes: Array = (creatures[sp] as Dictionary).get("eyes", [])
		assert_eq(eyes.size(), 2 if TWO_EYED.has(sp) else 1, "%s: number of eyes" % sp)
		for e: Dictionary in eyes:
			var c: Array = e.get("centre", [])
			var r: Array = e.get("radii", [])
			assert_true(c.size() == 2 and r.size() == 2 and float(r[0]) > 0.0 and float(r[1]) > 0.0, "%s: eye has a centre and radii" % sp)
			assert_true(float(c[0]) >= 0.0 and float(c[0]) < 1024.0 and float(c[1]) >= 0.0 and float(c[1]) < 1024.0, "%s: eye centre in source pixels" % sp)
			assert_true(e.has("rotation"), "%s: eye has a rotation" % sp)
		assert_true(not ((creatures[sp] as Dictionary).get("cheeks", []) as Array).is_empty(), "%s: cheeks listed" % sp)
	return true


func test_sets_json_maps_every_creature_of_both_sets() -> bool:
	var data: Dictionary = _json(SETS_JSON)
	var sets: Dictionary = data.get("sets", {})
	for set_id: String in SETS:
		assert_true(sets.has(set_id), "sets.json has %s" % set_id)
		assert_true((sets.get(set_id, {}) as Dictionary).has("style"), "%s has its style" % set_id)
		for sp: String in SPECIES:
			var creatures: Dictionary = (sets.get(set_id, {}) as Dictionary).get("creatures", {})
			assert_true(creatures.has(sp), "%s lists %s" % [set_id, sp])
			var p: Dictionary = Tool.set_params(data, set_id, sp, Color("#6FA8DC"))
			assert_true(not p.is_empty() and p.has("lift"), "%s/%s: the style resolves" % [set_id, sp])
	return true


## Round 2 (Board, run 1): every creature keeps its own hue in both sets, the two sets differ from each other and
## from Classic, Candy Shore is lighter and less saturated, Neon Reef more saturated.
func test_sets_keep_each_creatures_hue_and_read_as_pastel_and_vivid() -> bool:
	var data: Dictionary = _json(SETS_JSON)
	for sp: String in SPECIES:
		var classic_img: Image = _layer(sp, "base")
		if classic_img == null:
			continue
		var classic: Color = Tool.dominant_body_colour(classic_img)
		assert_true(classic.a > 0.0, "%s: the Classic base has body pixels" % sp)
		var got: Dictionary = {}
		for set_id: String in SETS:
			var img: Image = _set_base(set_id, sp)
			if img == null:
				continue
			var body: Color = Tool.dominant_body_colour(img)
			got[set_id] = body
			var turn: float = absf(fposmod(body.h - classic.h + 0.5, 1.0) - 0.5) * 360.0
			if classic.s >= 0.15:
				assert_true(turn <= 12.0, "%s/%s keeps its hue: %.1f deg from Classic %s (%s)" % [set_id, sp, turn,
					Tool._hex_static(classic), Tool._hex_static(body)])
			var declared: Color = Tool.map_colour(classic, Tool.set_params(data, set_id, sp, classic))
			assert_true(Tool.lab(body).distance_to(Tool.lab(declared)) <= Tool.SET_BASE_MATCH_DE,
				"%s/%s: the set body %s is the declared one %s" % [set_id, sp, Tool._hex_static(body), Tool._hex_static(declared)])
		if got.size() == 2:
			var candy: Color = got["cs_candy_shore"]
			var neon: Color = got["cs_neon_reef"]
			assert_true(Tool.lum(candy) > Tool.lum(classic), "%s: Candy Shore is lighter" % sp)
			assert_true(candy.s < classic.s or classic.s < 0.15, "%s: Candy Shore is less saturated" % sp)
			assert_true(neon.s >= classic.s, "%s: Neon Reef is at least as saturated" % sp)
			assert_true(Tool.lab(candy).distance_to(Tool.lab(neon)) >= 6.0, "%s: the two sets differ (%s, %s)" % [sp,
				Tool._hex_static(candy), Tool._hex_static(neon)])
	return true


## The validator rebuilds each set base from the Classic base and sets.json exactly as the tool wrote it.
func test_set_bases_are_the_shared_recolour_of_the_classic_base() -> bool:
	var data: Dictionary = _json(SETS_JSON)
	var eyes: Dictionary = _json(EYES_JSON)
	for sp: String in ["plankton", "shark"]:
		var classic_img: Image = _layer(sp, "base")
		if classic_img == null:
			continue
		var classic: Color = Tool.dominant_body_colour(classic_img)
		for set_id: String in SETS:
			var img: Image = _set_base(set_id, sp)
			if img == null:
				continue
			var rebuilt: Image = Tool.recolour_image(classic_img, Tool.set_params(data, set_id, sp, classic),
				Tool.canvas_cheeks(eyes, sp))
			assert_true(rebuilt.get_data() == img.get_data(), "%s/%s is the recolour of sets.json" % [set_id, sp])
	return true


## The resize's opaque interior is fully opaque (the skin validator counts body pixels at alpha 255).
func test_the_base_interior_is_fully_opaque() -> bool:
	for sp: String in SPECIES:
		var img: Image = _layer(sp, "base")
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
		assert_true(float(solid) >= 0.9 * float(inside), "%s: %d of %d opaque pixels are at 255" % [sp, solid, inside])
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
	assert_true(is_equal_approx(Tool.ellipse_distance(e, Vector2(120.0, 200.0)), 0.0), "the ellipse edge is at distance 0")
	assert_true(Tool.ellipse_distance(e, Vector2(100.0, 200.0)) < 0.0, "the centre is inside")
	return true
