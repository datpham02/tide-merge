extends SceneTree
## The skin check tool (task M6-09; docs/design/m6-design.md 4.8, AC-22): the headless checks S1 to S7, S9, S13,
## S15 and S17 to S19 of the per-skin checklist, run on every item of `data/skins.json` (Classic included), plus
## the standard scene and the 8 tier scenes of the pool redo. It prints one report and exits 1 if any check fails.
##
##   godot --headless --path . --script res://tools/check_skin.gd
##
## Every rule number comes from `data/balance.json`, group `skins`. Where m6-design.md says a threshold is
## "calibrated by M6-09" (C5, P3), the tool measures Classic first and, when Classic's own minimum is below the
## file's number, uses 0.8 x Classic's minimum. For the P2 water floor (4.4: "Classic's own scene and all 8 tier
## scenes must pass; if one does not, the number is wrong and M6-09 corrects it") it uses the darkest play-area
## colour the redo's own scenes draw when that is darker than the file. Every calibration is printed with the value
## the file should read; the file is updated by its owner, `game-designer`. SOU-260: the P2 floor is no longer
## calibrated (the painted Deep and Abyss Gate would lower it for every scene); those two are named exceptions
## instead (P2_FLOOR_EXCEPTIONS, Board 2026-12-24). The other constants below are
## measurement settings of this tool (how a pixel is classed), not design tunables; each says why it has its value.
##
## What each check measures (512 x 512 creature canvas: 1 px = 1 canvas unit; pool scenes: 1000 x 1500
## pool-local px, 10 px per pool unit):
##   S1  silhouette: alpha masks (alpha > 127) of the set's base layer and Classic's, symmetric difference over
##       Classic's area, at most skin_silhouette_xor_max (C1). A missing file fails here (C9).
## The base colour of a creature is the one its art declares (declared_bases). Since SOU-246 the creatures are the
## AI art of art_src/creatures_ai/: Classic's base colour is its body colour measured on the Classic base PNG (with
## the shared functions of tools/export_creatures_ai.gd, the tool that wrote the PNGs). A recolour set is the
## Classic base recoloured plus at most one overlay (decision D3), so the tool rebuilds the declared recolour from
## the Classic PNG with no overlay (expected_for) and the overlay is exactly where the shipped PNG differs from it.
##
## SOU-258, the AI sets (every set of art_src/skins_ai/eyes.json: Candy Shore and Neon Reef). Each is its own
## drawing with its own eyes, differing from Classic in material, pattern and hue on purpose, so the recolour
## checks cannot fit it. For an AI set: S1 and S2 (reach) run as they are; S4 and S6 are not applied (SKIP); its
## base colour (for S13) is measured on its PNG. Board decision 2026-12-24 ("keep the images, change the rules", for
## the AI sets only; Classic keeps every rule and value; the skin_ai_* keys of data/balance.json, m6-design.md 4.8):
## S3 checks only that the edge ring is dark (share with L* <= RING_DARK_L at least Classic's minus
## skin_ai_ring_dark_tolerance), not navy, and does not compare the inner navy pixels; S5 compares the 11 shipped
## images with each other (the mean Lab of each base's interior): adjacent sizes at least
## skin_ai_adjacent_delta_e_min, all pairs as before, and prints the three closest pairs; S7 ignores translucent
## pixels within skin_ai_translucent_edge_px of the silhouette edge (resize antialiasing); S9 allows
## skin_ai_silhouette_64_max; S13 keeps its minimum except the named skin_ai_water_creature_exceptions.
##   S2  reach: no pixel with alpha > 8 beyond r skin_reach_max of the pivot (256, 256) (C2); eyes: no overlay
##       pixel within skin_eye_clearance_units of Classic's open-eye layer, the eye ring (C8).
##   S3  outline: the navy pixels (outline ink: dE <= NAVY_DE to #2B2D42, or the AI art's deeper navy, see
##       is_outline) of the base layer, symmetric difference with
##       Classic's navy pixels over Classic's navy area, at most OUTLINE_XOR_MAX; and the ring just inside the
##       silhouette edge (OUTLINE_RING px) is as navy as Classic's (colour, width, no glow, no double, C3).
##   S4  colour family (C4): the declared base keeps the hue within skin_hue_shift_max, the relative luminance
##       within skin_lum_shift_max, a grey creature's saturation at most skin_grey_sat_max, and
##       skin_outline_contrast_min to the outline; and the PNG is that recolour (at least EXPLAINED_MIN of the body
##       is not overlay), so a declaration cannot pass for art that does not carry it.
##   S5  chain (C5): CIE76 dE of the base colours, adjacent sizes and all pairs, against the calibrated minimums.
##   S6  pattern (C6): overlay parts within EDGE_BAND px of an outline are a light edge ("just inside the
##       outline", 4.2), not a pattern. The rest are pattern marks: one tint (the marks' colour shifts point the
##       same way, PATTERN_ANGLE), each mark within skin_pattern_delta_e_max of the body under it, each mark not
##       clipped by an outline, the outside or another shape at least skin_pattern_mark_min_units across, no
##       straight band across the body, and no speckle (specks under NOISE_PX at most SPECK_SHARE_MAX of the body).
##   S7  not a special (C7): no red-and-white banding (Buoy), no near-white body (Pearl), no translucent body
##       (Jellyfish: no pixel inside the silhouette edge less opaque than Classic's).
##   S9  silhouette test: the 11 filled black at 64 px equal Classic's (holes filled, SILHOUETTE_64_MAX).
## SOU-260 (Board 2026-12-24): every scene (standard, the 8 tiers, the 2 themes) is one painted picture,
## `scene.webp` of its folder, drawn over the whole 1000 x 1500 water; S13 and S15 measure that picture (resized to
## 1000 x 1500 as the game draws it) where they measured the water, far, mid and sand SVGs.
##   S13 water (P2, P3): the scene's picture, sampled every WATER_STEP px over skin_water_play_area: never darker
##       than the floor (skin_water_floor_color, the file's number: no calibration since SOU-260; the Deep and Abyss
##       Gate are darker and are named Board exceptions, P2_FLOOR_EXCEPTIONS, reported with every creature's body
##       against their water instead), hue within skin_water_hue_min..max where the saturation is at least
##       WATER_SAT_FOR_HUE, luminance at most skin_water_lum_max; and every creature base colour of every set
##       differs by skin_water_creature_delta_e_min (calibrated) from the water at the top, the 40 % row, y 1150 and
##       the floor (the picture's row average over the play area). The 8 tier scenes are the redo's own: S13 runs
##       on them with P3 binding Classic (the sets' minimum on them is printed for QA).
##   S15 quiet background (P4, P5, P9; themes and the standard scene): no red, orange or pink shape wider or taller
##       than skin_limit_band_warm_px_max in the limit-line band (the scene as composed: the picture and the tinted
##       near plants as placed); no navy #2B2D42 in the picture's play area; swimmers: one on screen at a time
##       (PoolBackground) and for a theme at most skin_swimmers_on_screen_max kinds, alpha
##       skin_swimmer_alpha_min..max; ray and caustic alpha no higher than the redo's own rows; at most
##       skin_near_count_max near plants, each a plant whose art is in the build, none with x inside
##       skin_near_clear_x. P9: the picture is opaque, 2:3, at most skin_theme_svg_kb_max KB, and the 11 pictures
##       together at most skin_theme_total_kb_max KB (one more S15 row, "all scenes"). The far-layer rule of P5
##       (tint opacities) no longer applies: there is no far layer.
##   S17 effect motion profile (E1, E2, E5, E7; SOU-222 rule): an effect item carries only the schema's fields, its
##       folder holds 1 or 2 PNGs of at most skin_particle_texture_max_px a side, and its `fx` block passes
##       SkinCatalog.fx_profile_errors (count 1 to skin_fx_count_max, lifetime at most skin_fx_lifetime_max_s,
##       size_px within skin_fx_size_min_px..skin_fx_size_max_px, speed above 0, a known motion, reach along the
##       motion path at most skin_fx_reach_max_px). The peak drawn area (each particle's texture alpha summed at its
##       displayed size and the largest scale of its motion, over all `count` particles) is at most
##       skin_fx_peak_area_x times Classic's peak (merge_particles x the drawn area of fx_bubble.png, the bubble the
##       game draws, in Classic's 32 px box at white 1.0; SOU-264, was the procedural bubble). It is distinct (E7): no
##       other effect has its motion, none (Classic's merge_particles / merge_particle_lifetime included) has both
##       its count and its lifetime. First frame (E5): every particle starts on Classic's ring at an alpha of at
##       least E5_ALPHA_MIN of its texture's. Classic has no `fx` block and keeps the balance.json numbers.
##   S18 effect signals (E4): 1 to 3 valid tints, each at least SIGNAL_DE_MIN from the limit-line red and the
##       bloom wash; no texture pixel above skin_particle_alpha_max (no flash).
##   S19 Reduce Motion (E6): an effect item has no field that could change what Reduce Motion shows, so the
##       Classic fade holds. The runtime behaviour itself is tested where the effect is wired (task M6-08).
##
## A skin whose art is not in the build yet (an effect folder that does not exist) is reported SKIP, never PASS.

## The checks this tool runs, in report order.
const CHECKS: Array[String] = ["S1", "S2", "S3", "S4", "S5", "S6", "S7", "S9", "S13", "S15", "S17", "S18", "S19"]


func _initialize() -> void:
	var checker: Checker = Checker.new()
	var results: Array[Dictionary] = checker.run_all()
	print(Checker.format_report(results, checker.calibration_lines()))
	quit(1 if Checker.count_status(results, Checker.FAIL) > 0 else 0)


## All the checks, usable by tests without the SceneTree: `Checker.new()`, then `run_all()` or one family.
class Checker:
	extends RefCounted

	const PASS: String = "PASS"
	const FAIL: String = "FAIL"
	const SKIP: String = "SKIP"

	## SOU-246: the AI creature art (its body colour, ink rule and plain recolour are shared with the exporter).
	const CreatureArt: GDScript = preload("res://tools/export_creatures_ai.gd")
	const AI_EYES: String = "res://art_src/creatures_ai/eyes.json"
	## SOU-258: the AI creature sets, each its own drawing (not a recolour of Classic): every set listed here.
	const AI_SKIN_EYES: String = "res://art_src/skins_ai/eyes.json"
	## S5 of an AI set compares the images: the mean CIE Lab of each base's interior, the opaque pixels deeper than
	## IMAGE_INTERIOR_PX inside the silhouette (past the outline), and always lists the IMAGE_CLOSEST_PAIRS closest
	## pairs (three: Board decision 2026-12-24).
	const IMAGE_INTERIOR_PX: float = 12.0
	const IMAGE_CLOSEST_PAIRS: int = 3
	## S5: pairs the Task asks to look at by name (SOU-258).
	const IMAGE_WATCH_PAIRS: Array[Array] = [["dolphin", "blue_whale"]]
	const SKINS_PATH: String = "res://data/skins.json"
	const CLASSIC_PNG: String = "res://assets/creatures/"
	const POOL_ART: String = "res://assets/pool_bg/"
	const CLASSIC_SET: String = "cs_classic"
	const CLASSIC_SRC: String = "res://art_src/creatures/"
	const SKIN_SRC: String = "res://art_src/skins/"
	const CANVAS: int = 512
	const PIVOT: float = 256.0
	const BASE_SUFFIX: String = "_base.png"
	## C8 is measured to the eye ring: the open-eye layer (the closed lid is drawn inside it).
	const EYE_LAYERS: Array[String] = ["eyes_open"]
	## SOU-260: the one file of a scene folder, the painted picture.
	const PICTURE: String = PoolBackground.PICTURE
	const POOL_W: int = 1000
	const POOL_H: int = 1500
	## P2 (Board 2026-12-24, SOU-260): the painted Deep and Abyss Gate are darker than skin_water_floor_color and
	## were seen and approved as they are. Their P2 floor is reported, not failed; readability is shown instead
	## (every creature's body against their water, and the pile picture of art_src/review/SOU-260/).
	const P2_FLOOR_EXCEPTIONS: Array[String] = ["t6_the_deep", "t8_abyss_gate"]

	## Measurement settings (not design tunables).
	## Alpha above this is "in the silhouette" (as tools/export_skins.gd).
	const ALPHA_IN: int = 127
	## Any visible pixel counts for reach (as tools/export_skins.gd).
	const REACH_ALPHA: int = 8
	## A pixel within this dE of #2B2D42 is outline navy (antialiased outline edges blend toward the fill).
	const NAVY_DE: float = 10.0
	## The outline's pixels may move this much between Classic and a set (antialiasing next to a new fill).
	const OUTLINE_XOR_MAX: float = 0.05
	## The ring checked for the outline colour: px 2 to 6 inside the silhouette edge (the 13.6-unit outline
	## covers it on every creature), and how much of it may stop being navy.
	const OUTLINE_RING_MIN: float = 2.0
	const OUTLINE_RING_MAX: float = 6.0
	const OUTLINE_RING_LOSS_MAX: float = 0.03
	## For information beside S3 of an AI set: a ring pixel this dark (CIE L*) is dark whatever its hue.
	const RING_DARK_L: float = 30.0
	## Overlay (pattern or light edge): a body pixel more than OVERLAY_DE from the declared recolour rendered
	## with no overlay (expected_for). Both are rasterised by the same engine from the same paths, so anything
	## else differs by rounding only.
	const OVERLAY_DE: float = 6.0
	## A part grows from its overlay pixels into touching pixels more than OVERLAY_LOW_DE off: the rest of a mark
	## seen through a soft, semi-transparent shape drawn over it (a body highlight).
	const OVERLAY_LOW_DE: float = 3.0
	## S4 holds the PNG to its declared base: at least EXPLAINED_MIN of the body must be the declared recolour
	## (a pattern is a minority), or the declared base colour does not describe the PNG.
	const EXPLAINED_MIN: float = 0.5
	## The recolour of tools/export_skins.gd, repeated here so the check does not depend on the exporter: colours
	## kept as they are (the outline, white, the tongue and every colour of the face gradients), the hex pattern,
	## and the layer groups (the base layer is details_back + body + details).
	const KEEP_COLOURS: Array[String] = ["#2B2D42", "#FFFFFF", "#FF8FA3"]
	const HEX_PATTERN: String = "#[0-9A-Fa-f]{6}(?![0-9A-Za-z_])"
	const FACE_BLOCK_PATTERN: String = '<(linearGradient|radialGradient)\\b[^>]*id="[a-z_]+_(?:blush|sclera|iris|lid_shine)"[\\s\\S]*?</\\1>'
	const LAYER_GROUPS: Array[String] = [
		"bubble_back", "details_back", "body", "details", "bubble_front", "eyes_open", "eyes_closed", "collider",
	]
	const BASE_GROUPS: Array[String] = ["details_back", "body", "details"]
	const HIDDEN_STYLE: String = ' style="display:none"'
	## Overlay specks smaller than this (px, about 4 units across; 0.2 px at the 64 px game size) are not marks;
	## all specks together may cover at most SPECK_SHARE_MAX of the body (a speckle pattern fails S6).
	const NOISE_PX: int = 12
	const SPECK_SHARE_MAX: float = 0.01
	## A mark is clipped (exempt from the size rule) where it borders a Classic colour region this far (dE) from
	## the one under it: another shape drawn over the pattern (a belly, a fin, a highlight).
	const REGION_DE: float = 15.0
	## Overlay pixels this close (px) belong to one part: a mark crossed by an overlying shape's antialiased
	## edge (a highlight drawn over a dot) stays one mark.
	const LINK_PX: int = 2
	## An overlay part with OVERLAY_EDGE_SHARE of its pixels within EDGE_BAND px of an outline (Classic's navy)
	## is a light edge "just inside the outline" (the 6 to 10-unit highlight band of 4.2), not a pattern.
	const EDGE_BAND: float = 10.0
	const OVERLAY_EDGE_SHARE: float = 0.8
	## A mark within this many px of an outline or of the outside is clipped by it (exempt from the size rule).
	const CLIP_PX: float = 3.0
	## Marks of one pattern share a tint: their colour shift (Lab of the mark minus Lab of the body under it)
	## points within this angle (degrees) of the largest mark's. The direction, not the size: the body's shading
	## over a mark scales its shift.
	const PATTERN_ANGLE: float = 45.0
	## A straight band: a mark at least STRAIGHT_SPAN of the body's extent long and at least STRAIGHT_ELONGATION
	## times longer than wide.
	const STRAIGHT_SPAN: float = 0.5
	const STRAIGHT_ELONGATION: float = 4.0
	## Buoy banding: red (hue within RED_HUE of 0, saturation and value at least RED_SV) and white (saturation
	## under WHITE_SAT, value at least WHITE_VALUE) each over BAND_SHARE of the body.
	const RED_HUE: float = 12.0
	const RED_SV: float = 0.55
	const WHITE_SAT: float = 0.12
	const WHITE_VALUE: float = 0.92
	const BAND_SHARE: float = 0.12
	## Pearl: luminance and saturation of a near-white pixel (m6-design 4.2 C7), over half the body.
	const PEARL_LUM: float = 0.85
	const PEARL_SAT: float = 0.10
	const PEARL_SHARE: float = 0.5
	## Jellyfish: pixels deeper than this inside the silhouette must be fully opaque.
	const OPAQUE_DEPTH: float = 2.0
	## Grey creature: Classic saturation under this (m6-design 4.2 C4: "Classic saturation under 0.25").
	const GREY_CLASSIC_SAT: float = 0.25
	## C5 and P3 calibration factor (m6-design 4.2 C5).
	const CALIBRATION: float = 0.8
	## S9: the 64 px silhouette (filled) may differ by this share of Classic's at rounding.
	const SILHOUETTE_64: int = 64
	const SILHOUETTE_64_MAX: float = 0.02
	## S13: the sampling grid step (px), the saturation from which hue counts, and a rounding allowance for the
	## floor luminance (an SVG gradient rasterised to 8 bits).
	const WATER_STEP: int = 10
	const WATER_SAT_FOR_HUE: float = 0.12
	const WATER_LUM_EPS: float = 0.002
	## P3: the rows of the water gradient (top, the 40 % stop, y 1150, floor).
	const WATER_ROWS: Array[float] = [0.0, 0.4, -1150.0, 1.0]
	## P4: a warm pixel (red, orange or pink): hue from WARM_HUE_FROM through 360 to WARM_HUE_TO, saturation and
	## value at least WARM_SAT / WARM_VALUE (pale pink sand tints and the white haze are not shapes of colour).
	const WARM_HUE_FROM: float = 330.0
	const WARM_HUE_TO: float = 45.0
	const WARM_SAT: float = 0.35
	const WARM_VALUE: float = 0.45
	## A particle texture's alpha may exceed the max by one 8-bit step (0.9 x 255 is not a whole number).
	const ALPHA_EPS: float = 1.5 / 255.0
	## S18: a tint this close (dE) to a signal colour reads as that signal.
	const SIGNAL_DE_MIN: float = 15.0
	## S17/S19: the fields an effect item may carry (m6-design 9.2); anything else could change a number.
	const EFFECT_FIELDS: Array[String] = [
		"id", "category", "name", "sold_for", "price", "wave", "art", "tints", "earn", "unlock_text", "preview", "fx",
	]
	## E5: the first frame shows every particle at least at this share of its texture's alpha (m6 4.5).
	const E5_ALPHA_MIN: float = 0.5
	## E5: a particle is "on the ring" within this many px (float rounding).
	const E5_RING_EPS: float = 0.01
	## E5 is checked on a ring of this radius (px; any merge size starts on its own ring).
	const E5_RING_PX: float = 60.0

	var balance: Balance = null
	var species: Array[String] = []
	var thresholds: Dictionary = {}
	## Classic measurements and calibrated thresholds (filled by calibrate()).
	var classic: Dictionary = {}
	var calibrated: Dictionary = {}

	var _lab_cache: Dictionary = {}
	var _svg_cache: Dictionary = {}
	var _items: Array = []
	var _ai_eyes: Dictionary = {}
	var _ai_skin_eyes: Dictionary = {}


	func _init(balance_override: Balance = null) -> void:
		balance = balance_override if balance_override != null else Balance.load_default()
		for i: int in balance.max_size():
			species.append(balance.creature_id(i + 1))
		for key: String in [
			"skin_silhouette_xor_max", "skin_reach_max", "skin_hue_shift_max", "skin_lum_shift_max",
			"skin_grey_sat_max", "skin_outline_contrast_min", "skin_adjacent_delta_e_min", "skin_pair_delta_e_min",
			"skin_pattern_delta_e_max", "skin_pattern_mark_min_units", "skin_eye_clearance_units",
			"skin_water_hue_min", "skin_water_hue_max", "skin_water_lum_max", "skin_water_creature_delta_e_min",
			"skin_limit_band_warm_px_max",
			"skin_swimmers_on_screen_max", "skin_swimmer_alpha_min", "skin_swimmer_alpha_max", "skin_near_count_max",
			"skin_particle_texture_max_px", "skin_particle_alpha_max", "merge_particles", "merge_particle_lifetime",
			"merge_particle_speed", "skin_fx_peak_area_x",
			# SOU-258 Board decision 2026-12-24: the AI-set values of S3, S5, S7, S9 (m6-design.md 4.8).
			"skin_ai_ring_dark_tolerance", "skin_ai_adjacent_delta_e_min", "skin_ai_translucent_edge_px",
			"skin_ai_silhouette_64_max",
		]:
			thresholds[key] = balance.get_float(key)
		# S13 of the AI sets: named creature-on-theme exceptions, each with its measured value as the floor.
		thresholds["skin_ai_water_creature_exceptions"] = balance.values.get("skin_ai_water_creature_exceptions", [])
		# S13 of the painted scenes (Board decision 2026-12-24, SOU-260): each named scene's own measured limits.
		thresholds["skin_painted_water_exceptions"] = balance.values.get("skin_painted_water_exceptions", [])
		# S7 and S9 of the AI sets (Board decision 2026-12-25, SOU-270): named pixels and named creatures only.
		thresholds["skin_ai_translucent_px_exceptions"] = balance.values.get("skin_ai_translucent_px_exceptions", [])
		thresholds["skin_ai_silhouette_64_exceptions"] = balance.values.get("skin_ai_silhouette_64_exceptions", [])
		thresholds["skin_water_floor_color"] = Color(balance.get_string("skin_water_floor_color"))
		thresholds["skin_near_clear_x"] = balance.get_float_array("skin_near_clear_x")
		var area: Dictionary = balance.values.get("skin_water_play_area", {})
		thresholds["skin_water_play_area"] = Rect2i(int(area.get("x_min", 0)), int(area.get("y_min", 0)),
			int(area.get("x_max", 0)) - int(area.get("x_min", 0)), int(area.get("y_max", 0)) - int(area.get("y_min", 0)))
		var root: Variant = JSON.parse_string(FileAccess.get_file_as_string(SKINS_PATH))
		if root is Dictionary:
			_items = (root as Dictionary).get("items", [])
		for pair: Array in [[AI_EYES, "_ai_eyes"], [AI_SKIN_EYES, "_ai_skin_eyes"]]:
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(str(pair[0])))
			if parsed is Dictionary:
				set(str(pair[1]), parsed)


	# ------------------------------------------------------------------------------------------------ run

	## Every check on every item of data/skins.json, the standard scene and the 8 tier scenes.
	func run_all() -> Array[Dictionary]:
		var results: Array[Dictionary] = []
		calibrate()
		var sets: Dictionary = {}
		for item: Dictionary in _items_of("creature_set"):
			var set_id: String = str(item["id"])
			var bases: Dictionary = classic["bases"] if set_id == CLASSIC_SET else load_set(_res(str(item["art"])))
			results.append_array(check_creature_set(set_id, bases, declared_bases(set_id)))
			sets[set_id] = last_colours
		for tier: int in range(0, PoolBackground.TIER_COUNT + 1):
			var row: Dictionary = PoolBackground.scene_data(tier)
			var scene_id: String = "pt_classic (standard scene)" if tier == 0 else "tier %d (%s)" % [tier, row["id"]]
			# The tier scenes are the redo's own (not a theme): P2 and Classic's P3 bind them (AC-22); P5 binds themes.
			results.append_array(check_scene(scene_id, POOL_ART + str(row["dir"]), scene_row_from_redo(row), sets,
				tier != 0))
		for item: Dictionary in _items_of("pool_theme"):
			if item.get("scene") == null:
				continue
			results.append_array(check_scene(str(item["id"]), _res(str(item["art"])),
				scene_row_from_theme(item["scene"] as Dictionary), sets))
		results.append(check_picture_total(scene_folders()))
		var effects: Array = _items_of("merge_effect")
		for item: Dictionary in effects:
			results.append_array(check_effect(item, null, effects))
		return results


	## Measures Classic: its layers, base colours, chain minimums and its minimum dE to the water of the standard
	## and tier scenes; sets the calibrated thresholds.
	func calibrate() -> void:
		var bases: Dictionary = load_set(CLASSIC_PNG)
		var eyes: Dictionary = {}
		for sp: String in species:
			var eye: Image = null
			for layer: String in EYE_LAYERS:
				var img: Image = _load_png(CLASSIC_PNG + sp + "_" + layer + ".png")
				if img == null:
					continue
				if eye == null:
					eye = img.duplicate() as Image
				else:
					eye.blend_rect(img, Rect2i(0, 0, CANVAS, CANVAS), Vector2i.ZERO)
			eyes[sp] = eye
		classic = {"bases": bases, "eyes": eyes, "analysis": {}}
		var declared: Dictionary = declared_bases(CLASSIC_SET)
		var cols: Array[Color] = []
		for sp: String in species:
			if bases.has(sp) and declared.has(sp):
				classic["analysis"][sp] = analyse(bases[sp], declared[sp])
				cols.append(declared[sp])
			else:
				cols.append(Color(0, 0, 0, 0))
		classic["colours"] = cols
		var adj: float = min_adjacent(cols)
		var pair: float = min_pair(cols)
		calibrated["classic_adjacent"] = adj
		calibrated["classic_pair"] = pair
		calibrated["adjacent_min"] = _calibrate(thresholds["skin_adjacent_delta_e_min"], adj)
		calibrated["pair_min"] = _calibrate(thresholds["skin_pair_delta_e_min"], pair)
		# SOU-258: S5 of an AI set compares images; Classic measured the same way calibrates it (C5: 0.8 x Classic).
		var image_labs: Array[Vector3] = []
		for sp: String in species:
			image_labs.append(interior_lab(classic["analysis"][sp]) if classic["analysis"].has(sp) else Vector3.ZERO)
		classic["image_labs"] = image_labs
		var img_adj: float = min_adjacent_lab(image_labs)
		var img_pair: float = min_pair_lab(image_labs)
		calibrated["classic_image_adjacent"] = img_adj
		calibrated["classic_image_pair"] = img_pair
		var closest_at: Vector2i = Vector2i.ZERO
		for i: int in image_labs.size():
			for j: int in range(i + 1, image_labs.size()):
				if is_equal_approx(image_labs[i].distance_to(image_labs[j]), img_pair):
					closest_at = Vector2i(i, j)
		calibrated["classic_image_pair_where"] = "%s-%s" % [species[closest_at.x], species[closest_at.y]]
		calibrated["image_pair_min"] = _calibrate(thresholds["skin_pair_delta_e_min"], img_pair)
		var water_min: float = INF
		var water_where: String = ""
		for tier: int in range(0, PoolBackground.TIER_COUNT + 1):
			var row: Dictionary = PoolBackground.scene_data(tier)
			var water: Image = scene_picture(POOL_ART + str(row["dir"]))
			if water == null:
				continue
			for stop: Color in water_stops(water):
				for i: int in cols.size():
					var de: float = delta_e(cols[i], stop)
					if de < water_min:
						water_min = de
						water_where = "%s on %s" % [species[i], row["id"]]
		calibrated["classic_water"] = water_min
		calibrated["classic_water_where"] = water_where
		# SOU-260: P3 is kept at the file's number. Calibrating it on the painted scenes would lower it for every
		# scene (a loosening the Task forbids); Classic's own minimum is printed and a creature under it fails.
		calibrated["water_creature_min"] = thresholds["skin_water_creature_delta_e_min"]
		# P2 (SOU-260): the floor is the file's number for every scene; the painted Deep and Abyss Gate, darker and
		# approved by the Board, are named exceptions (P2_FLOOR_EXCEPTIONS), never a lower number for the others.
		calibrated["floor_color"] = thresholds["skin_water_floor_color"]
		calibrated["floor_where"] = "the file"


	func calibration_lines() -> PackedStringArray:
		var lines: PackedStringArray = []
		if calibrated.is_empty():
			return lines
		lines.append("Calibration on Classic (m6-design 4.2 C5, 4.4 P3; 0.8 x Classic's minimum when it is below the file):")
		lines.append("  C5 adjacent dE: Classic min %.1f, file %.1f -> threshold %.1f%s" % [calibrated["classic_adjacent"],
			thresholds["skin_adjacent_delta_e_min"], calibrated["adjacent_min"], _calibration_note("skin_adjacent_delta_e_min", "adjacent_min")])
		lines.append("  C5 all-pairs dE: Classic min %.1f, file %.1f -> threshold %.1f%s" % [calibrated["classic_pair"],
			thresholds["skin_pair_delta_e_min"], calibrated["pair_min"], _calibration_note("skin_pair_delta_e_min", "pair_min")])
		lines.append(("  C5 on the images (AI sets, SOU-258: mean Lab of each base's interior): adjacent at least %.1f"
			+ " (skin_ai_adjacent_delta_e_min, Board 2026-12-24; Classic's own adjacent min %.1f); all pairs: Classic min"
			+ " %.1f (%s) -> %.1f (the file's %.1f, or 0.8 x Classic's when Classic is below it)") % [
			thresholds["skin_ai_adjacent_delta_e_min"], calibrated["classic_image_adjacent"], calibrated["classic_image_pair"],
			calibrated["classic_image_pair_where"], calibrated["image_pair_min"], thresholds["skin_pair_delta_e_min"]])
		lines.append(("  AI sets (Board 2026-12-24, m6-design 4.8): S3 edge ring dark share >= Classic's - %.2f; S7 translucent"
			+ " px within %d px of the edge ignored; S9 at most %.2f; S13 exceptions %s") % [
			thresholds["skin_ai_ring_dark_tolerance"], int(thresholds["skin_ai_translucent_edge_px"]),
			thresholds["skin_ai_silhouette_64_max"], _exceptions_text()])
		lines.append(("  P3 creature-water dE: Classic min %.1f (%s), file %.1f -> threshold %.1f (not calibrated since SOU-260:"
			+ " the file's number holds for the painted scenes; a creature under it fails)") % [calibrated["classic_water"],
			calibrated["classic_water_where"], thresholds["skin_water_creature_delta_e_min"], calibrated["water_creature_min"]])
		var floor_file: Color = thresholds["skin_water_floor_color"]
		lines.append(("  P2 water floor: file %s (luminance %.3f) for every scene, not calibrated (SOU-260); named Board"
			+ " exceptions (darker painted scenes, readability reported): %s") % [hex(floor_file), lum(floor_file),
			", ".join(P2_FLOOR_EXCEPTIONS)])
		lines.append(("  Painted-scene exceptions (Board decision 2026-12-24, \"Giữ ảnh nền\"; skin_painted_water_exceptions; the"
			+ " shared limits hold for every other scene): %s") % _painted_text())
		return lines


	func _calibration_note(key: String, cal_key: String) -> String:
		if is_equal_approx(float(thresholds[key]), float(calibrated[cal_key])):
			return " (file value holds)"
		return " (CALIBRATED: data/balance.json %s should read %.1f)" % [key, calibrated[cal_key]]


	static func _calibrate(file_value: float, classic_min: float) -> float:
		return file_value if classic_min >= file_value else snappedf(CALIBRATION * classic_min, 0.1)


	# ------------------------------------------------------------------------------------------ creature sets

	## The base colour of each creature of a set (species -> Color; absent when none). SOU-246 (the AI art):
	## Classic's is the body colour measured on its base PNG (export_creatures_ai.gd dominant_body_colour). SOU-258:
	## an AI set (is_ai_set) is its own drawing, so its base colour is measured the same way on its own shipped PNG
	## (S13 compares it with the water). Any other set: `data-skin-base` of its overlay source
	## `art_src/skins/<set_id>/<species>.svg`, as before; its PNG is then held to it (S4 fails when the declared
	## recolour does not explain most of the body).
	func declared_bases(set_id: String) -> Dictionary:
		var result: Dictionary = {}
		var attr_re: RegEx = RegEx.create_from_string('data-skin-base="(#[0-9A-Fa-f]{6})"')
		var ai_folder: String = _art_folder(set_id) if is_ai_set(set_id) else ""
		for sp: String in species:
			if set_id == CLASSIC_SET:
				var classic_col: Color = _classic_declared(sp)
				if classic_col.a > 0.0:
					result[sp] = classic_col
				continue
			if is_ai_set(set_id):
				var img: Image = _load_png(ai_folder + sp + BASE_SUFFIX)
				if img != null:
					var col: Color = CreatureArt.dominant_body_colour(img)
					if col.a > 0.0:
						result[sp] = col
				continue
			var m: RegExMatch = attr_re.search(FileAccess.get_file_as_string("%s%s/%s.svg" % [SKIN_SRC, set_id, sp]))
			if m != null:
				result[sp] = Color(m.get_string(1))
		return result


	## SOU-258: a creature set made from its own AI source (listed in art_src/skins_ai/eyes.json), not a recolour of
	## Classic. S4 and S6 are not applied to it, S3 checks only the edge ring, and S5 compares its images.
	func is_ai_set(set_id: String) -> bool:
		return (_ai_skin_eyes.get("sets", {}) as Dictionary).has(set_id)


	## The `art` folder of a skin in data/skins.json (with a trailing slash), "" when the skin is not there.
	func _art_folder(set_id: String) -> String:
		for entry: Variant in _items:
			if entry is Dictionary and str((entry as Dictionary).get("id", "")) == set_id:
				var path: String = _res(str((entry as Dictionary).get("art", "")))
				return path if path.ends_with("/") else path + "/"
		return ""


	## Classic's declared base of `sp` (cached): the body colour of its base PNG; transparent when there is none.
	func _classic_declared(sp: String) -> Color:
		var key: String = "classic_declared:" + sp
		if _svg_cache.has(key):
			return _svg_cache[key]
		var img: Image = null
		if classic.has("bases") and (classic["bases"] as Dictionary).has(sp):
			img = classic["bases"][sp]
		else:
			img = _load_png(CLASSIC_PNG + sp + BASE_SUFFIX)
		var col: Color = Color(0, 0, 0, 0) if img == null else CreatureArt.dominant_body_colour(img)
		_svg_cache[key] = col
		return col


	## Outline ink, as S3 counts it (and as the AI set recolour keeps it): within NAVY_DE of #2B2D42, or as dark
	## and nearly neutral (the AI art's outline is a deeper navy, about dE 15 from #2B2D42).
	static func is_outline(c: Color) -> bool:
		return CreatureArt.is_ink(c)


	## species -> Image for every `<species>_base.png` present in `folder` (a missing file is simply absent).
	func load_set(folder: String) -> Dictionary:
		var result: Dictionary = {}
		var dir: String = folder if folder.ends_with("/") else folder + "/"
		for sp: String in species:
			var img: Image = _load_png(dir + sp + BASE_SUFFIX)
			if img != null:
				result[sp] = img
		return result


	## The base colours of the last set checked by check_creature_set, in chain order (alpha 0 where missing).
	var last_colours: Array[Color] = []


	## The per-creature checks S1, S2, S3, S4, S6, S7, S9 of one base layer against Classic's `sp`:
	## check -> {species, ok, detail, value}; plus "base" -> the base colour. `base` is the declared base colour of
	## this layer (declared_bases); `set_id` names the set whose style made it (sets.json), if any. Empty when
	## Classic lacks `sp`.
	func check_creature(sp: String, img: Image, base: Color, set_id: String = "") -> Dictionary:
		var c: Dictionary = classic["analysis"].get(sp, {})
		if c.is_empty():
			return {}
		var s: Dictionary = analyse(img, base)
		if is_ai_set(set_id):
			# SOU-258: an AI set is its own drawing. With no recolour of Classic to compare with there is no overlay:
			# S2 checks the reach (its eye layers are its own), S3 the edge ring only, S4 and S6 are not applied.
			var none: String = "not applied to an AI set (its own drawing, not a recolour of Classic; SOU-258)"
			return {
				"S1": _s1(sp, c, s), "S2": _s2(sp, s, {"parts": [], "mask": PackedByteArray()}), "S3": _s3(sp, c, s, true),
				"S4": _skip_sub(sp, none), "S6": _skip_sub(sp, none), "S7": _s7(sp, c, s, true, set_id), "S9": _s9(sp, c, s, true, set_id),
				"base": base, "lab": interior_lab(s),
			}
		var overlay: Dictionary = overlay_parts(c, s, expected_for(sp, base, set_id))
		return {
			"S1": _s1(sp, c, s), "S2": _s2(sp, s, overlay), "S3": _s3(sp, c, s), "S4": _s4(sp, c, s, overlay),
			"S6": _s6(sp, s, overlay), "S7": _s7(sp, c, s), "S9": _s9(sp, c, s), "base": base,
		}


	## The mean CIE Lab of an analysed base's interior: opaque pixels deeper than IMAGE_INTERIOR_PX inside the
	## silhouette (the outline and its antialiasing left out).
	func interior_lab(a: Dictionary) -> Vector3:
		var data: PackedByteArray = a["data"]
		var depth: PackedFloat32Array = a["depth"]
		var sum: Vector3 = Vector3.ZERO
		var n: int = 0
		for i: int in depth.size():
			if depth[i] <= IMAGE_INTERIOR_PX or data[i * 4 + 3] != 255:
				continue
			sum += _lab_at(data, i)
			n += 1
		return sum / float(maxi(n, 1))


	## S1 to S7 and S9 for one set (`bases`: species -> 512 px base layer; `declared`: species -> declared base
	## colour). calibrate() must have run.
	func check_creature_set(set_id: String, bases: Dictionary, declared: Dictionary) -> Array[Dictionary]:
		var per: Dictionary = {}
		for check: String in ["S1", "S2", "S3", "S4", "S6", "S7", "S9"]:
			per[check] = []
		var missing: PackedStringArray = []
		last_colours = []
		var labs: Array[Vector3] = []
		for sp: String in species:
			var one: Dictionary = {}
			if bases.has(sp) and declared.has(sp):
				one = check_creature(sp, bases[sp], declared[sp], set_id)
			if one.is_empty():
				if not bases.has(sp):
					missing.append(sp)
				elif not declared.has(sp):
					missing.append(sp + " (no declared base colour in its source)")
				else:
					missing.append(sp + " (Classic)")
				last_colours.append(Color(0, 0, 0, 0))
				labs.append(Vector3.ZERO)
				continue
			last_colours.append(one["base"])
			labs.append(one.get("lab", Vector3.ZERO))
			for check: String in per:
				per[check].append(one[check])
		var results: Array[Dictionary] = []
		var labels: Dictionary = {
			"S1": "silhouette XOR to Classic", "S2": "reach and eye clearance", "S3": "outline colour and width",
			"S4": "hue, luminance, grey, contrast", "S6": "pattern", "S7": "not a special",
			"S9": "filled silhouette at 64 px",
		}
		for check: String in ["S1", "S2", "S3", "S4"]:
			results.append(_summary(check, set_id, labels[check], per[check], missing))
		if is_ai_set(set_id):
			results.append(image_chain_check(set_id, labs, missing))
		else:
			results.append(chain_check(set_id, last_colours, missing))
		for check: String in ["S6", "S7", "S9"]:
			results.append(_summary(check, set_id, labels[check], per[check], missing))
		return results


	## Per-image measurements of a 512 px base layer whose declared base colour is `base`.
	func analyse(img: Image, base: Color) -> Dictionary:
		var data: PackedByteArray = _rgba(img).get_data()
		var n: int = CANVAS * CANVAS
		var mask: PackedByteArray = PackedByteArray()
		mask.resize(n)
		var navy: PackedByteArray = PackedByteArray()
		navy.resize(n)
		var area: int = 0
		var navy_area: int = 0
		var reach_px: int = 0
		var reach_lim: float = float(thresholds["skin_reach_max"]) ** 2
		var navy_lab: Vector3 = lab(Color("#2B2D42"))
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
				if dx * dx + dy * dy > reach_lim:
					reach_px += 1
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
			var key: int = (data[i * 4] << 16) | (data[i * 4 + 1] << 8) | data[i * 4 + 2]
			if a >= 200:
				if not navy_keys.has(key):
					navy_keys[key] = _lab_key(key).distance_to(navy_lab) <= NAVY_DE \
						or is_outline(Color8((key >> 16) & 255, (key >> 8) & 255, key & 255))
				if navy_keys[key]:
					navy[i] = 1
					navy_area += 1
		var outside: PackedByteArray = PackedByteArray()
		outside.resize(n)
		for i: int in n:
			outside[i] = 1 - mask[i]
		return {
			"data": data, "mask": mask, "navy": navy, "area": area, "navy_area": navy_area, "reach_px": reach_px,
			"base": base, "depth": _distance_to(outside, true), "navy_dist": _distance_to(navy, false),
			"bbox": Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1),
		}


	## Distance (chamfer 3-4, in px) from each pixel to the nearest pixel with `sources[i] == 1`. With
	## `border_is_source`, the canvas border counts as one (outside the canvas is outside the creature).
	static func _distance_to(sources: PackedByteArray, border_is_source: bool) -> PackedFloat32Array:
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
				if border_is_source and (x == 0 or y == 0 or x == CANVAS - 1 or y == CANVAS - 1):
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


	## The overlay of a set's layer `s` over Classic's `c`: connected parts (8-neighbour) of opaque pixels the
	## recolour does not explain. Each part: {pixels, edge (bool), touches_edge (bool), lab_shift (Vector3)}.
	func overlay_parts(c: Dictionary, s: Dictionary, expected: Image) -> Dictionary:
		var cd: PackedByteArray = c["data"]
		var sd: PackedByteArray = s["data"]
		var ed: PackedByteArray = _rgba(expected).get_data()
		var n: int = CANVAS * CANVAS
		var over: PackedByteArray = PackedByteArray()
		over.resize(n)
		var dev: PackedFloat32Array = PackedFloat32Array()
		dev.resize(n)
		var body_px: int = 0
		var over_px: int = 0
		var snavy: PackedByteArray = s["navy"]
		var identical: bool = sd == ed
		# A body pixel's distance (dE) from the declared recolour rendered with no overlay.
		for i: int in n:
			if sd[i * 4 + 3] != 255 or snavy[i] == 1:
				continue
			body_px += 1
			if identical:
				continue
			if ed[i * 4 + 3] != 255:
				dev[i] = 100.0
			else:
				var sk: int = _key_at(sd, i)
				var ek: int = _key_at(ed, i)
				if sk != ek:
					dev[i] = _lab_key(sk).distance_to(_lab_key(ek))
			if dev[i] > OVERLAY_DE:
				over[i] = 1
				over_px += 1
		var parts: Array[Dictionary] = []
		var specks: int = 0
		var depth: PackedFloat32Array = s["depth"]
		var navy_dist: PackedFloat32Array = c["navy_dist"]
		var seen: PackedByteArray = PackedByteArray()
		seen.resize(n)
		for start: int in n:
			if over[start] == 0 or seen[start] == 1:
				continue
			var pixels: PackedInt32Array = PackedInt32Array([start])
			seen[start] = 1
			var head: int = 0
			var near_edge: int = 0
			var touches: bool = false
			var shift: Vector3 = Vector3.ZERO
			while head < pixels.size():
				var p: int = pixels[head]
				head += 1
				if navy_dist[p] <= EDGE_BAND:
					near_edge += 1
				if navy_dist[p] <= CLIP_PX or depth[p] <= CLIP_PX:
					touches = true
				shift += _lab_at(sd, p) - _lab_at(ed, p)
				var px: int = p % CANVAS
				var py: int = p / CANVAS
				for oy: int in range(-LINK_PX, LINK_PX + 1):
					for ox: int in range(-LINK_PX, LINK_PX + 1):
						var qx: int = px + ox
						var qy: int = py + oy
						if qx < 0 or qy < 0 or qx >= CANVAS or qy >= CANVAS:
							continue
						var q: int = qy * CANVAS + qx
						if over[q] == 1 or (absi(ox) + absi(oy) == 1 and dev[q] > OVERLAY_LOW_DE):
							if seen[q] == 0:
								seen[q] = 1
								pixels.append(q)
						elif not touches and absi(ox) + absi(oy) == 1 \
								and _lab_at(cd, q).distance_to(_lab_at(cd, p)) > REGION_DE:
							touches = true
			if pixels.size() < NOISE_PX:
				specks += pixels.size()
				continue
			parts.append({
				"pixels": pixels, "edge": float(near_edge) >= OVERLAY_EDGE_SHARE * float(pixels.size()),
				"touches_edge": touches, "lab_shift": shift / float(pixels.size()),
			})
		return {"parts": parts, "mask": over, "body_px": body_px, "overlay_px": over_px, "specks": specks}


	## The base layer of `sp` recoloured to the declared base `base` with no overlay: what a set's PNG is apart
	## from its pattern or light edge (decision D3: a wave-1 set is a recolour of the Classic drawing plus one
	## overlay). SOU-246 (the AI art): the Classic base PNG through export_creatures_ai.gd recolour_image (outline
	## ink, whites and the cheeks kept) with the plain HSV change that takes Classic's base to `base` (hue added,
	## saturation and value scaled). Classic's own base: its PNG. Both are 8-bit rebuilds of the same pixels, so a
	## plain recolour has no overlay. (SOU-258: the sets.json style recolour is gone; an AI set is not compared with
	## a recolour at all, see check_creature. `set_id` is kept for callers.)
	func expected_for(sp: String, base: Color, _set_id: String = "") -> Image:
		var classic_base: Color = classic["colours"][species.find(sp)]
		if hex(base) == hex(classic_base):
			return classic["bases"][sp]
		var params: Dictionary = CreatureArt.shift_params(classic_base, base)
		var key: String = "expected:%s:%s:shift" % [sp, hex(base)]
		if _svg_cache.has(key):
			return _svg_cache[key]
		var img: Image = CreatureArt.recolour_image(classic["bases"][sp], params, CreatureArt.canvas_cheeks(_ai_eyes, sp))
		_svg_cache[key] = img
		return img


	## The pre-SOU-246 expected recolour: the Classic SVG of art_src/creatures/ re-rendered with the HSV change
	## (kept for reference; no shipped creature uses it since the AI art).
	func expected_for_svg(sp: String, base: Color) -> Image:
		var classic_base: Color = classic["colours"][species.find(sp)]
		var key: String = "expected_svg:%s:%s" % [sp, hex(base)]
		if _svg_cache.has(key):
			return _svg_cache[key]
		var text: String = FileAccess.get_file_as_string(CLASSIC_SRC + sp + ".svg")
		var hex_re: RegEx = RegEx.create_from_string(HEX_PATTERN)
		var keep: Dictionary = {}
		for k: String in KEEP_COLOURS:
			keep[k] = true
		for block: RegExMatch in RegEx.create_from_string(FACE_BLOCK_PATTERN).search_all(text):
			for m: RegExMatch in hex_re.search_all(block.get_string()):
				keep[m.get_string().to_upper()] = true
		var dh: float = hue_delta(classic_base.h, base.h)
		var rs: float = base.s / maxf(classic_base.s, 0.0001)
		var rv: float = base.v / maxf(classic_base.v, 0.0001)
		var out: String = ""
		var last: int = 0
		for m: RegExMatch in hex_re.search_all(text):
			var h: String = m.get_string().to_upper()
			var repl: String = h
			if h == hex(classic_base):
				repl = hex(base)
			elif not keep.has(h):
				var c: Color = Color(h)
				repl = hex(Color.from_hsv(fposmod(c.h + dh, 1.0), clampf(c.s * rs, 0.0, 1.0), clampf(c.v * rv, 0.0, 1.0)))
			out += text.substr(last, m.get_start() - last) + repl
			last = m.get_end()
		out += text.substr(last)
		for group: String in LAYER_GROUPS:
			var at: int = out.find('<g id="%s"' % group)
			if at < 0:
				continue
			var end: int = out.find(">", at)
			var tag: String = out.substr(at, end - at + 1).replace(HIDDEN_STYLE, "")
			if not BASE_GROUPS.has(group):
				tag = tag.insert(tag.length() - 1, HIDDEN_STYLE)
			out = out.substr(0, at) + tag + out.substr(end + 1)
		var img: Image = Image.new()
		if img.load_svg_from_string(out, 1.0) != OK:
			img = Image.create(CANVAS, CANVAS, false, Image.FORMAT_RGBA8)
		img = _rgba(img)
		_svg_cache[key] = img
		return img


	static func _key_at(data: PackedByteArray, p: int) -> int:
		return (data[p * 4] << 16) | (data[p * 4 + 1] << 8) | data[p * 4 + 2]


	func _lab_at(data: PackedByteArray, p: int) -> Vector3:
		return _lab_key((data[p * 4] << 16) | (data[p * 4 + 1] << 8) | data[p * 4 + 2])


	func _s1(sp: String, c: Dictionary, s: Dictionary) -> Dictionary:
		var xor: int = _xor_count(c["mask"], s["mask"])
		var share: float = float(xor) / float(maxi(int(c["area"]), 1))
		var ok: bool = share <= float(thresholds["skin_silhouette_xor_max"])
		return _sub(sp, ok, "xor %.4f" % share, share)


	func _s2(sp: String, s: Dictionary, overlay: Dictionary) -> Dictionary:
		var problems: PackedStringArray = []
		if int(s["reach_px"]) > 0:
			problems.append("%d px beyond r %d" % [s["reach_px"], thresholds["skin_reach_max"]])
		var eye: Image = classic["eyes"].get(sp, null)
		var under: int = 0
		var first_hit: Vector2i = Vector2i.ZERO
		if eye != null:
			var clearance: float = float(thresholds["skin_eye_clearance_units"])
			var ed: PackedByteArray = _rgba(eye).get_data()
			var r: int = ceili(clearance)
			var strict: PackedByteArray = overlay["mask"]
			for part: Dictionary in overlay["parts"]:
				for p: int in (part["pixels"] as PackedInt32Array):
					if strict[p] == 0:
						continue
					var px: int = p % CANVAS
					var py: int = p / CANVAS
					var hit: bool = false
					for oy: int in range(-r, r + 1):
						for ox: int in range(-r, r + 1):
							if ox * ox + oy * oy > clearance * clearance:
								continue
							var qx: int = px + ox
							var qy: int = py + oy
							if qx < 0 or qy < 0 or qx >= CANVAS or qy >= CANVAS:
								continue
							if ed[(qy * CANVAS + qx) * 4 + 3] > ALPHA_IN:
								hit = true
								break
						if hit:
							break
					if hit:
						if under == 0:
							first_hit = Vector2i(px, py)
						under += 1
		if under > 0:
			problems.append("%d overlay px within %s units of an eye, first at (%d, %d)" % [under,
				thresholds["skin_eye_clearance_units"], first_hit.x, first_hit.y])
		var detail: String = "beyond r %d: %d px, overlay near eyes: %d px" % [thresholds["skin_reach_max"], s["reach_px"], under]
		return _sub(sp, problems.is_empty(), detail if problems.is_empty() else ", ".join(problems),
			float(int(s["reach_px"]) + under))


	## `ring_only` (an AI set, SOU-258): only the edge ring is checked, and (Board decision 2026-12-24) for being
	## dark, not navy: its share with L* at most RING_DARK_L is at least Classic's share minus
	## skin_ai_ring_dark_tolerance. The inner navy pixels (the drawing's own lines) are not compared; the navy ring
	## and the inner navy XOR are printed for information.
	func _s3(sp: String, c: Dictionary, s: Dictionary, ring_only: bool = false) -> Dictionary:
		var xor: int = _xor_count(c["navy"], s["navy"])
		var share: float = float(xor) / float(maxi(int(c["navy_area"]), 1))
		var c_ring: float = _ring_navy(c)
		var s_ring: float = _ring_navy(s)
		var ring_ok: bool = s_ring >= c_ring - OUTLINE_RING_LOSS_MAX
		if ring_only:
			var c_dark: float = _ring_dark(c)
			var s_dark: float = _ring_dark(s)
			var least: float = c_dark - float(thresholds["skin_ai_ring_dark_tolerance"])
			return _sub(sp, s_dark >= least, ("edge ring dark (L* <= %.0f) %.3f (Classic %.3f, gap %.3f, at least %.3f);"
				+ " for information: edge ring navy %.3f (Classic %.3f), inner navy xor %.4f not compared") % [RING_DARK_L,
				s_dark, c_dark, c_dark - s_dark, least, s_ring, c_ring, share], c_dark - s_dark)
		var ok: bool = share <= OUTLINE_XOR_MAX and ring_ok
		return _sub(sp, ok, "navy xor %.4f, edge ring navy %.3f (Classic %.3f)" % [share, s_ring, c_ring], share)


	## Share of the ring OUTLINE_RING_MIN..MAX px inside the silhouette that is dark (L* at most RING_DARK_L), whatever
	## its hue: S3's measure for an AI set.
	func _ring_dark(a: Dictionary) -> float:
		var depth: PackedFloat32Array = a["depth"]
		var data: PackedByteArray = a["data"]
		var ring: int = 0
		var hit: int = 0
		for i: int in depth.size():
			var d: float = depth[i]
			if d >= OUTLINE_RING_MIN and d <= OUTLINE_RING_MAX:
				ring += 1
				if _lab_at(data, i).x <= RING_DARK_L:
					hit += 1
		return float(hit) / float(maxi(ring, 1))


	## Share of the ring OUTLINE_RING_MIN..MAX px inside the silhouette that is outline navy.
	static func _ring_navy(a: Dictionary) -> float:
		var depth: PackedFloat32Array = a["depth"]
		var navy: PackedByteArray = a["navy"]
		var ring: int = 0
		var hit: int = 0
		for i: int in depth.size():
			var d: float = depth[i]
			if d >= OUTLINE_RING_MIN and d <= OUTLINE_RING_MAX:
				ring += 1
				hit += navy[i]
		return float(hit) / float(maxi(ring, 1))


	func _s4(sp: String, c: Dictionary, s: Dictionary, overlay: Dictionary) -> Dictionary:
		var cb: Color = c["base"]
		var sb: Color = s["base"]
		var dh: float = hue_delta(cb.h, sb.h) * 360.0
		var dl: float = lum(sb) - lum(cb)
		var contrast: float = contrast_ratio(sb, Color("#2B2D42"))
		var explained: float = 1.0 - float(overlay["overlay_px"]) / float(maxi(int(overlay["body_px"]), 1))
		var problems: PackedStringArray = []
		if explained < EXPLAINED_MIN:
			problems.append("only %.2f of the body is the declared recolour (base %s)" % [explained, hex(sb)])
		if absf(dh) > float(thresholds["skin_hue_shift_max"]):
			problems.append("hue %+.1f" % dh)
		if absf(dl) > float(thresholds["skin_lum_shift_max"]):
			problems.append("luminance %+.3f" % dl)
		if cb.s < GREY_CLASSIC_SAT and sb.s > float(thresholds["skin_grey_sat_max"]):
			problems.append("grey creature saturation %.2f" % sb.s)
		if contrast < float(thresholds["skin_outline_contrast_min"]):
			problems.append("outline contrast %.2f:1" % contrast)
		var detail: String = "base %s (Classic %s) hue %+.1f lum %+.3f S %.2f contrast %.1f:1, recolour explains %.2f" % [
			hex(sb), hex(cb), dh, dl, sb.s, contrast, explained]
		return _sub(sp, problems.is_empty(), detail if problems.is_empty() else detail + ": " + ", ".join(problems),
			absf(dh))


	## S5 on the base colours of a set, in chain order.
	func chain_check(set_id: String, cols: Array[Color], missing: PackedStringArray = []) -> Dictionary:
		if not missing.is_empty():
			return _result("S5", set_id, FAIL, "chain dE: missing %s" % ", ".join(missing))
		var adj: float = min_adjacent(cols)
		var pair: float = min_pair(cols)
		var ok: bool = adj >= float(calibrated["adjacent_min"]) and pair >= float(calibrated["pair_min"])
		var steps: PackedStringArray = []
		for i: int in cols.size() - 1:
			steps.append("%.1f" % delta_e(cols[i], cols[i + 1]))
		return _result("S5", set_id, PASS if ok else FAIL,
			"chain dE: adjacent min %.1f (>= %.1f), all pairs min %.1f (>= %.1f); steps %s" % [
				adj, calibrated["adjacent_min"], pair, calibrated["pair_min"], " ".join(steps)])


	## S5 of an AI set (SOU-258): the 11 shipped images measured against each other, not declared base colours.
	## Each image is the mean Lab of its interior (interior_lab); the thresholds are C5's, calibrated on Classic's
	## images measured the same way. Reports the IMAGE_CLOSEST_PAIRS closest pairs (dE and the lightness gap, which
	## is what is left in greyscale) and every IMAGE_WATCH_PAIRS pair.
	func image_chain_check(set_id: String, labs: Array[Vector3], missing: PackedStringArray = []) -> Dictionary:
		if not missing.is_empty():
			return _result("S5", set_id, FAIL, "image dE: missing %s" % ", ".join(missing))
		var adj: float = min_adjacent_lab(labs)
		var pair: float = min_pair_lab(labs)
		# Board decision 2026-12-24: adjacent sizes at least skin_ai_adjacent_delta_e_min; the all-pairs rule as before.
		var adj_min: float = float(thresholds["skin_ai_adjacent_delta_e_min"])
		var ok: bool = adj >= adj_min and pair >= float(calibrated["image_pair_min"])
		var steps: PackedStringArray = []
		for i: int in labs.size() - 1:
			steps.append("%.1f" % labs[i].distance_to(labs[i + 1]))
		var pairs: Array = []
		for i: int in labs.size():
			for j: int in range(i + 1, labs.size()):
				pairs.append([labs[i].distance_to(labs[j]), i, j])
		pairs.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		var closest: PackedStringArray = []
		for k: int in mini(IMAGE_CLOSEST_PAIRS, pairs.size()):
			closest.append(_pair_text(labs, int(pairs[k][1]), int(pairs[k][2])))
		var watched: PackedStringArray = []
		for w: Array in IMAGE_WATCH_PAIRS:
			var i: int = species.find(str(w[0]))
			var j: int = species.find(str(w[1]))
			if i >= 0 and j >= 0:
				watched.append(_pair_text(labs, i, j))
		return _result("S5", set_id, PASS if ok else FAIL,
			("image dE (mean Lab of the interior): adjacent min %.1f (>= %.1f), all pairs min %.1f (>= %.1f); steps %s;"
			+ " closest pairs %s; watched %s") % [adj, adj_min, pair, calibrated["image_pair_min"],
				" ".join(steps), ", ".join(closest), ", ".join(watched)])


	func _pair_text(labs: Array[Vector3], i: int, j: int) -> String:
		return "%s-%s dE %.1f (dL %.1f)" % [species[i], species[j], labs[i].distance_to(labs[j]), absf(labs[i].x - labs[j].x)]


	func _s6(sp: String, s: Dictionary, overlay: Dictionary) -> Dictionary:
		var marks: Array[Dictionary] = []
		var edges: int = 0
		for part: Dictionary in overlay["parts"]:
			if part["edge"]:
				edges += 1
			else:
				marks.append(part)
		var problems: PackedStringArray = []
		var tint: Vector3 = Vector3.ZERO
		var largest: int = 0
		for mark: Dictionary in marks:
			if (mark["pixels"] as PackedInt32Array).size() > largest:
				largest = (mark["pixels"] as PackedInt32Array).size()
				tint = mark["lab_shift"]
		var off_tint: int = 0
		var worst_de: float = 0.0
		var smallest: float = INF
		var smallest_at: Vector2i = Vector2i.ZERO
		var body: Rect2i = s["bbox"]
		var body_len: float = float(maxi(body.size.x, body.size.y))
		for mark: Dictionary in marks:
			var shift: Vector3 = mark["lab_shift"]
			worst_de = maxf(worst_de, shift.length())
			if shift.length() > 0.0 and tint.length() > 0.0 \
					and rad_to_deg(shift.angle_to(tint)) > PATTERN_ANGLE:
				off_tint += 1
			var pixels: PackedInt32Array = mark["pixels"]
			var across: float = 2.0 * sqrt(float(pixels.size()) / PI)
			if not mark["touches_edge"] and across < smallest:
				smallest = across
				smallest_at = Vector2i(pixels[0] % CANVAS, pixels[0] / CANVAS)
			var shape: Vector2 = _shape(pixels)
			if shape.x >= STRAIGHT_SPAN * body_len and shape.x >= STRAIGHT_ELONGATION * maxf(shape.y, 1.0):
				problems.append("straight band %.0f x %.0f" % [shape.x, shape.y])
		if off_tint > 0:
			problems.append("%d mark(s) in a second tint" % off_tint)
		var speck_share: float = float(overlay["specks"]) / float(maxi(int(overlay["body_px"]), 1))
		if speck_share > SPECK_SHARE_MAX:
			problems.append("specks under %d px cover %.3f of the body" % [NOISE_PX, speck_share])
		if worst_de > float(thresholds["skin_pattern_delta_e_max"]):
			problems.append("mark dE %.1f" % worst_de)
		if smallest < float(thresholds["skin_pattern_mark_min_units"]):
			problems.append("mark %.1f units across at (%d, %d)" % [smallest, smallest_at.x, smallest_at.y])
		var detail: String = "%d mark(s), %d light-edge part(s), max mark dE %.1f, smallest free mark %s, specks %.3f" % [
			marks.size(), edges, worst_de, "-" if smallest == INF else "%.1f" % smallest, speck_share]
		return _sub(sp, problems.is_empty(), detail if problems.is_empty() else detail + ": " + ", ".join(problems),
			worst_de)


	## Length and width (px) of a set of pixels along its principal axes (4 standard deviations each).
	static func _shape(pixels: PackedInt32Array) -> Vector2:
		var n: float = float(pixels.size())
		var mx: float = 0.0
		var my: float = 0.0
		for p: int in pixels:
			mx += float(p % CANVAS)
			my += float(p / CANVAS)
		mx /= n
		my /= n
		var sxx: float = 0.0
		var syy: float = 0.0
		var sxy: float = 0.0
		for p: int in pixels:
			var dx: float = float(p % CANVAS) - mx
			var dy: float = float(p / CANVAS) - my
			sxx += dx * dx
			syy += dy * dy
			sxy += dx * dy
		sxx /= n
		syy /= n
		sxy /= n
		var tr: float = sxx + syy
		var det: float = sxx * syy - sxy * sxy
		var disc: float = sqrt(maxf(tr * tr / 4.0 - det, 0.0))
		var l1: float = tr / 2.0 + disc
		var l2: float = maxf(tr / 2.0 - disc, 0.0)
		return Vector2(4.0 * sqrt(l1), 4.0 * sqrt(l2))


	## Jellyfish: a body pixel deeper than OPAQUE_DEPTH that is less opaque than Classic's at the same place
	## (Classic's own thin interior gaps are its silhouette, not translucency). `ai` (an AI set, Board decision
	## 2026-12-24): its silhouette is its own, so any pixel deeper than skin_ai_translucent_edge_px that is not fully
	## opaque fails; the ones within that distance of the edge are the resize's antialiasing and are ignored.
	## Board decision 2026-12-25 (SOU-270): a pixel named in skin_ai_translucent_px_exceptions for `set_id` and `sp`
	## is excepted (only that pixel of that creature of that set; reported).
	func _s7(sp: String, c: Dictionary, s: Dictionary, ai: bool = false, set_id: String = "") -> Dictionary:
		var data: PackedByteArray = s["data"]
		var cdata: PackedByteArray = c["data"]
		var depth: PackedFloat32Array = s["depth"]
		var mask: PackedByteArray = s["mask"]
		var edge: float = float(thresholds["skin_ai_translucent_edge_px"]) if ai else OPAQUE_DEPTH
		var edge_ignored: int = 0
		var body: int = 0
		var red: int = 0
		var white: int = 0
		var pearl: int = 0
		var translucent: int = 0
		var excepted: PackedStringArray = []
		var allowed: Array[int] = translucent_px_exceptions(set_id, sp) if ai else ([] as Array[int])
		var cache: Dictionary = {}
		for i: int in mask.size():
			if mask[i] == 0:
				continue
			body += 1
			var a: int = data[i * 4 + 3]
			if ai:
				if a < 255:
					if depth[i] > edge:
						if allowed.has(i):
							excepted.append("(%d, %d) alpha %d" % [i % CANVAS, i / CANVAS, a])
						else:
							translucent += 1
					else:
						edge_ignored += 1
			elif depth[i] > edge and a < cdata[i * 4 + 3]:
				translucent += 1
			var key: int = (data[i * 4] << 16) | (data[i * 4 + 1] << 8) | data[i * 4 + 2]
			if not cache.has(key):
				var col: Color = Color8((key >> 16) & 255, (key >> 8) & 255, key & 255)
				var hue: float = col.h * 360.0
				var flags: int = 0
				if minf(hue, 360.0 - hue) <= RED_HUE and col.s >= RED_SV and col.v >= RED_SV:
					flags |= 1
				if col.s < WHITE_SAT and col.v >= WHITE_VALUE:
					flags |= 2
				if lum(col) >= PEARL_LUM and col.s < PEARL_SAT:
					flags |= 4
				cache[key] = flags
			var f: int = cache[key]
			red += f & 1
			white += (f >> 1) & 1
			pearl += (f >> 2) & 1
		var b: float = float(maxi(body, 1))
		var problems: PackedStringArray = []
		if float(red) / b > BAND_SHARE and float(white) / b > BAND_SHARE:
			problems.append("red-and-white (Buoy)")
		if float(pearl) / b > PEARL_SHARE:
			problems.append("near-white body (Pearl)")
		if translucent > 0:
			problems.append("%d translucent px (Jellyfish)" % translucent)
		var detail: String = "red %.2f white %.2f near-white %.2f translucent %d" % [
			float(red) / b, float(white) / b, float(pearl) / b, translucent]
		if ai:
			detail += " (deeper than %d px; %d px within it ignored)" % [int(edge), edge_ignored]
			if not excepted.is_empty():
				detail += "; Board exception 2026-12-25 (skin_ai_translucent_px_exceptions): " + ", ".join(excepted)
		return _sub(sp, problems.is_empty(), detail if problems.is_empty() else detail + ": " + ", ".join(problems),
			float(pearl) / b)


	## `ai` (an AI set): at most skin_ai_silhouette_64_max (Board decision 2026-12-24); Classic and recolours keep
	## SILHOUETTE_64_MAX. Board decision 2026-12-25 (SOU-270): a creature named in skin_ai_silhouette_64_exceptions for
	## `set_id` has its own maximum (its measured value) instead.
	func _s9(sp: String, c: Dictionary, s: Dictionary, ai: bool = false, set_id: String = "") -> Dictionary:
		var a: PackedByteArray = _small_silhouette(c["mask"])
		var b: PackedByteArray = _small_silhouette(s["mask"])
		var area: int = 0
		for v: int in a:
			area += v
		var share: float = float(_xor_count(a, b)) / float(maxi(area, 1))
		var limit: float = float(thresholds["skin_ai_silhouette_64_max"]) if ai else SILHOUETTE_64_MAX
		var own: float = silhouette_64_exception(set_id, sp) if ai else -1.0
		if own >= 0.0:
			return _sub(sp, share <= own, "64 px filled xor %.4f (at most %.4f, Board exception 2026-12-25; shared %.2f)" % [
				share, own, limit], share)
		return _sub(sp, share <= limit, "64 px filled xor %.4f (at most %.2f)" % [share, limit], share)


	## The mask with its holes filled, at SILHOUETTE_64 px (a cell is in when half of it is).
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
		var cell: int = CANVAS / SILHOUETTE_64
		var result: PackedByteArray = PackedByteArray()
		result.resize(SILHOUETTE_64 * SILHOUETTE_64)
		for cy: int in SILHOUETTE_64:
			for cx: int in SILHOUETTE_64:
				var inside: int = 0
				for y: int in range(cy * cell, cy * cell + cell):
					for x: int in range(cx * cell, cx * cell + cell):
						inside += 1 - outside[y * CANVAS + x]
				result[cy * SILHOUETTE_64 + cx] = 1 if inside * 2 >= cell * cell else 0
		return result


	static func _xor_count(a: PackedByteArray, b: PackedByteArray) -> int:
		var count: int = 0
		for i: int in a.size():
			if a[i] != b[i]:
				count += 1
		return count


	# -------------------------------------------------------------------------------------------- pool scenes

	## A redo scene row (PoolBackground.scene_data) in the tool's form.
	static func scene_row_from_redo(row: Dictionary) -> Dictionary:
		return {
			"near": row["near"], "swimmer_kinds": -1, "near_tint": row["near_tint"],
			"swim_alpha": float(row["swim_alpha"]), "ray_alpha": float(row["ray_alpha"]),
			"caustic_alpha": float(row["caustic_alpha"]), "valid": true,
		}


	## A theme's `scene` from data/skins.json in the tool's form (`valid` false on a malformed row).
	static func scene_row_from_theme(scene: Dictionary) -> Dictionary:
		var tint: Dictionary = scene.get("tint", {})
		var near: Array = []
		for entry: Variant in scene.get("near", []):
			var e: Dictionary = entry if entry is Dictionary else {}
			var placed: Array = [str(e.get("piece", "")), float(e.get("x", -1.0)), float(e.get("scale", 1.0)), bool(e.get("flip", false))]
			if e.has("y"):
				placed.append(float(e["y"]))
			near.append(placed)
		var valid: bool = true
		for key: String in ["near", "sand"]:
			valid = valid and Color.html_is_valid(str(tint.get(key, "")))
		for key: String in ["swimmers", "rays", "caustics"]:
			var pair: Variant = tint.get(key, [])
			valid = valid and pair is Array and (pair as Array).size() == 2 and Color.html_is_valid(str((pair as Array)[0]))
		if not valid:
			return {"valid": false, "near": near, "swimmer_kinds": (scene.get("swimmers", []) as Array).size()}
		return {
			"near": near, "swimmer_kinds": (scene.get("swimmers", []) as Array).size(),
			"near_tint": Color(str(tint["near"])),
			"swim_alpha": float(tint["swimmers"][1]), "ray_alpha": float(tint["rays"][1]),
			"caustic_alpha": float(tint["caustics"][1]), "valid": true,
		}


	## S13 and S15 for one scene folder (its painted `scene.webp`). `sets`: set id -> base colours.
	## `tier_scene`: a redo tier scene (not a theme): only S13 runs, and its P3 binds Classic (the other sets'
	## minimum is reported for QA; the tier looks are wave 2).
	func check_scene(scene_id: String, folder: String, row: Dictionary, sets: Dictionary,
			tier_scene: bool = false) -> Array[Dictionary]:
		var dir: String = folder if folder.ends_with("/") else folder + "/"
		var picture: Image = scene_picture(dir)
		if picture == null:
			var why: String = "cannot read %s%s" % [dir, PICTURE]
			if tier_scene:
				return [_result("S13", scene_id, FAIL, why)]
			return [_result("S13", scene_id, FAIL, why), _result("S15", scene_id, FAIL, why)]
		var s13: Dictionary = _s13(scene_id, picture, picture, sets, tier_scene)
		if tier_scene:
			return [s13]
		return [s13, _s15(scene_id, dir, picture, row)]


	## The scene's painted picture as the game draws it: `scene.webp` of the folder resized to 1000 x 1500 (cached;
	## null when it is not there).
	func scene_picture(dir: String) -> Image:
		var key: String = "picture:" + dir
		if _svg_cache.has(key):
			return _svg_cache[key]
		var result: Image = null
		var path: String = dir + PICTURE
		if FileAccess.file_exists(path):
			result = Image.load_from_file(ProjectSettings.globalize_path(path))
			if result != null:
				result.convert(Image.FORMAT_RGBA8)
				result.resize(POOL_W, POOL_H, Image.INTERPOLATE_LANCZOS)
		_svg_cache[key] = result
		return result


	## The 11 scene folders (standard, the 8 tiers, the themes with a scene) by scene id.
	func scene_folders() -> Dictionary:
		var result: Dictionary = {}
		for tier: int in range(0, PoolBackground.TIER_COUNT + 1):
			var row: Dictionary = PoolBackground.scene_data(tier)
			result[str(row["id"])] = POOL_ART + str(row["dir"])
		for item: Dictionary in _items_of("pool_theme"):
			if item.get("scene") != null:
				var dir: String = _res(str(item["art"]))
				result[str(item["id"])] = dir if dir.ends_with("/") else dir + "/"
		return result


	## P9 for one picture (opaque, 2:3, at most skin_theme_svg_kb_max KB); "" when it holds.
	func picture_errors(dir: String) -> String:
		var path: String = dir + PICTURE
		if not FileAccess.file_exists(path):
			return "no %s" % path
		var problems: PackedStringArray = []
		var kb: float = float(FileAccess.get_file_as_bytes(path).size()) / 1024.0
		var kb_max: float = balance.get_float("skin_theme_svg_kb_max")
		if kb > kb_max:
			problems.append("%s is %.1f KB (max %d)" % [path, kb, kb_max])
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
		if img == null:
			return "cannot read %s" % path
		if img.detect_alpha() != Image.ALPHA_NONE:
			problems.append("%s is not opaque" % path)
		if img.get_width() * 3 != img.get_height() * 2:
			problems.append("%s is %d x %d, not 2:3" % [path, img.get_width(), img.get_height()])
		return ", ".join(problems)


	## P9 over all the scene pictures: each holds picture_errors, and together at most skin_theme_total_kb_max KB.
	func check_picture_total(folders: Dictionary) -> Dictionary:
		var total: float = 0.0
		var problems: PackedStringArray = []
		var sizes: PackedStringArray = []
		for id: String in folders:
			var path: String = str(folders[id]) + PICTURE
			var kb: float = float(FileAccess.get_file_as_bytes(path).size()) / 1024.0 if FileAccess.file_exists(path) else 0.0
			total += kb
			sizes.append("%s %.0f" % [id, kb])
			var err: String = picture_errors(str(folders[id]))
			if not err.is_empty():
				problems.append(err)
		var total_max: float = balance.get_float("skin_theme_total_kb_max")
		if total > total_max:
			problems.append("the %d pictures are %.1f KB (max %d)" % [folders.size(), total, total_max])
		var detail: String = "P9 %d pictures, %.1f KB in all (max %d; each at most %d KB): %s" % [folders.size(), total,
			total_max, balance.get_float("skin_theme_svg_kb_max"), ", ".join(sizes)]
		return _result("S15", "all scenes (P9)", PASS if problems.is_empty() else FAIL,
			detail if problems.is_empty() else detail + ": " + ", ".join(problems))



	func _s13(scene_id: String, water: Image, composite: Image, sets: Dictionary, tier_scene: bool = false) -> Dictionary:
		var area: Rect2i = thresholds["skin_water_play_area"]
		var floor_colour: Color = calibrated.get("floor_color", thresholds["skin_water_floor_color"])
		var floor_lum: float = lum(floor_colour) - WATER_LUM_EPS
		var hue_min: float = thresholds["skin_water_hue_min"]
		var hue_max: float = thresholds["skin_water_hue_max"]
		var lum_max: float = thresholds["skin_water_lum_max"]
		# Board decision 2026-12-24 ("Giữ ảnh nền", SOU-260): a painted scene with a row of skin_painted_water_exceptions
		# is held to its own measured limits instead of the shared ones it breaks; every other scene keeps the shared
		# limits. The row's values are the limits here; the shared ones are still printed.
		var painted: Dictionary = painted_exception(painted_key(scene_id))
		var used: PackedStringArray = []
		if painted.has("lum_max"):
			lum_max = float(painted["lum_max"])
			used.append("luminance at most %.2f (shared %.2f)" % [lum_max, thresholds["skin_water_lum_max"]])
		if painted.has("lum_min"):
			floor_lum = float(painted["lum_min"])
			used.append("P2 floor luminance %.2f (shared %s, %.3f)" % [floor_lum, hex(floor_colour), lum(floor_colour)])
		if painted.has("hue_min"):
			hue_min = float(painted["hue_min"])
		if painted.has("hue_max"):
			hue_max = float(painted["hue_max"])
		if painted.has("hue_min") or painted.has("hue_max"):
			used.append("hue %d..%d (shared %d..%d)" % [hue_min, hue_max, thresholds["skin_water_hue_min"],
				thresholds["skin_water_hue_max"]])
		var darkest: float = INF
		var darkest_at: Vector2i = Vector2i.ZERO
		var brightest: float = -INF
		var hue_out: int = 0
		var hue_seen: Vector2 = Vector2(INF, -INF)
		var dark: int = 0
		var dark_box: Rect2i = Rect2i()
		var bright: int = 0
		var samples: int = 0
		for y: int in range(area.position.y, mini(area.end.y, POOL_H - 1) + 1, WATER_STEP):
			for x: int in range(area.position.x, mini(area.end.x, POOL_W - 1) + 1, WATER_STEP):
				var col: Color = composite.get_pixel(x, y)
				var l: float = lum(col)
				samples += 1
				if l < darkest:
					darkest = l
					darkest_at = Vector2i(x, y)
				brightest = maxf(brightest, l)
				if l < floor_lum:
					dark += 1
					dark_box = Rect2i(x, y, 1, 1) if dark == 1 else dark_box.expand(Vector2i(x, y))
				if l > lum_max:
					bright += 1
				if col.s >= WATER_SAT_FOR_HUE:
					var h: float = col.h * 360.0
					hue_seen = Vector2(minf(hue_seen.x, h), maxf(hue_seen.y, h))
					if h < hue_min or h > hue_max:
						hue_out += 1
		var problems: PackedStringArray = []
		var floor_exception: bool = P2_FLOOR_EXCEPTIONS.has(scene_id_of(scene_id))
		var floor_note: String = ""
		if dark > 0:
			var dark_text: String = "%d samples darker than %s, within x %d..%d y %d..%d" % [dark,
				("luminance %.2f" % floor_lum) if painted.has("lum_min") else hex(floor_colour), dark_box.position.x, dark_box.end.x - 1, dark_box.position.y,
				dark_box.end.y - 1]
			if floor_exception:
				floor_note = "; P2 floor: Board exception (SOU-260), %s" % dark_text
			else:
				problems.append(dark_text)
		if bright > 0:
			problems.append("%d samples above luminance %.2f" % [bright, lum_max])
		if hue_out > 0:
			problems.append("%d samples outside hue %d..%d" % [hue_out, hue_min, hue_max])
		var stops: Array[Color] = water_stops(water)
		var water_min: float = float(calibrated.get("water_creature_min", thresholds["skin_water_creature_delta_e_min"]))
		var de_min: float = INF
		var de_where: String = ""
		var info_min: float = INF
		var info_where: String = ""
		var excepted: PackedStringArray = []
		var under: PackedStringArray = []
		for set_id: String in sets:
			var binding: bool = not tier_scene or set_id == CLASSIC_SET
			var cols: Array[Color] = sets[set_id]
			for i: int in cols.size():
				if cols[i].a == 0.0:
					continue
				# A named exception (an AI set's creature on this theme, Board decision 2026-12-24): its own floor.
				var floor_de: float = water_exception(scene_id, set_id, species[i])
				# A named P3 pair of the scene's painted row (Board 2026-12-24, SOU-260): its measured value as the floor.
				if floor_de < 0.0:
					floor_de = painted_creature_floor(painted, set_id, species[i])
				var creature_min: float = INF
				var creature_where: String = ""
				for k: int in stops.size():
					var de: float = delta_e(cols[i], stops[k])
					var where: String = "%s %s at %s" % [set_id, species[i], ["top", "40 %", "y 1150", "floor"][k]]
					if de < creature_min:
						creature_min = de
						creature_where = where
				if not binding:
					if creature_min < info_min:
						info_min = creature_min
						info_where = creature_where
				elif floor_de >= 0.0:
					excepted.append("%s dE %.4f (exception, floor %.2f)" % [creature_where, creature_min, floor_de])
					if creature_min < floor_de:
						problems.append("creature dE %.2f under its exception floor %.2f (%s)" % [creature_min, floor_de,
							creature_where])
				else:
					if creature_min < water_min:
						under.append("creature dE %.2f (%s)" % [creature_min, creature_where])
					if creature_min < de_min:
						de_min = creature_min
						de_where = creature_where
		# Every creature under the minimum, not only the lowest (SOU-260: a named pair must not hide another).
		problems.append_array(under)
		var stop_hex: PackedStringArray = []
		for stop: Color in stops:
			stop_hex.append(hex(stop))
		var detail: String = ("P2 %d samples: darkest lum %.4f at %s (floor %.3f), brightest %.4f (max %.2f), hue %.2f..%.2f; "
			+ "P3 water %s, creature dE min %.2f (%s, >= %.1f)") % [samples, darkest, darkest_at,
			floor_lum if painted.has("lum_min") else floor_lum + WATER_LUM_EPS, brightest, lum_max, hue_seen.x, hue_seen.y,
			" ".join(stop_hex), de_min, de_where, calibrated.get("water_creature_min", thresholds["skin_water_creature_delta_e_min"])]
		if not painted.is_empty():
			for pair: Variant in painted.get("creatures", []):
				if pair is Dictionary:
					used.append("P3 %s %s dE at least %.2f (shared %.1f)" % [pair.get("set", ""), pair.get("species", ""),
						float(pair.get("delta_e_min", 0.0)), thresholds["skin_water_creature_delta_e_min"]])
			detail += "; painted-scene exception (Board 2026-12-24, skin_painted_water_exceptions) used: " + ", ".join(used)
		if info_min < INF:
			detail += "; for QA, the sets on this tier scene: dE min %.1f (%s)" % [info_min, info_where]
		if not excepted.is_empty():
			detail += "; " + ", ".join(excepted)
		detail += floor_note
		if floor_exception:
			detail += "; readability, every creature's body against this water (min dE over the 4 rows): " \
				+ readability_text(stops, sets)
		return _result("S13", scene_id, PASS if problems.is_empty() else FAIL,
			detail if problems.is_empty() else detail + ": " + ", ".join(problems))


	## The scene id of a report subject ("tier 6 (t6_the_deep)" -> "t6_the_deep"; a theme id stays as it is).
	static func scene_id_of(subject: String) -> String:
		var open: int = subject.find("(")
		var close: int = subject.find(")", open)
		if subject.begins_with("tier ") and open >= 0 and close > open:
			return subject.substr(open + 1, close - open - 1)
		return subject


	## Every creature of every set against the water rows `stops`: "set: species dE, ..." (lowest dE per creature).
	func readability_text(stops: Array[Color], sets: Dictionary) -> String:
		var parts: PackedStringArray = []
		for set_id: String in sets:
			var cols: Array[Color] = sets[set_id]
			var line: PackedStringArray = []
			for i: int in cols.size():
				if cols[i].a == 0.0:
					continue
				var low: float = INF
				for stop: Color in stops:
					low = minf(low, delta_e(cols[i], stop))
				line.append("%s %.1f" % [species[i], low])
			parts.append("%s: %s" % [set_id, ", ".join(line)])
		return "; ".join(parts)


	## S13 (Board decision 2026-12-24, SOU-258): the floor of a named exception of skin_ai_water_creature_exceptions
	## (an AI set's creature on a pool theme, its measured value), or -1 when the creature keeps the shared minimum.
	## Only an AI set can have one; Classic and the recolour sets never do. SOU-260 re-measures them.
	func water_exception(scene_id: String, set_id: String, sp: String) -> float:
		if not is_ai_set(set_id):
			return -1.0
		for entry: Variant in thresholds["skin_ai_water_creature_exceptions"]:
			if entry is Dictionary and str(entry.get("theme", "")) == scene_id and str(entry.get("set", "")) == set_id \
					and str(entry.get("species", "")) == sp:
				return float(entry.get("delta_e_min", -1.0))
		return -1.0


	## S7 (Board decision 2026-12-25, SOU-270): the canvas pixel indices (y * CANVAS + x) of `set_id`'s `sp` named in
	## skin_ai_translucent_px_exceptions; empty for every other creature, set, Classic and the recolours.
	func translucent_px_exceptions(set_id: String, sp: String) -> Array[int]:
		var result: Array[int] = []
		if not is_ai_set(set_id):
			return result
		for entry: Variant in thresholds.get("skin_ai_translucent_px_exceptions", []):
			if entry is Dictionary and str(entry.get("set", "")) == set_id and str(entry.get("species", "")) == sp:
				var px: Array = entry.get("px", [])
				if px.size() == 2:
					result.append(int(px[1]) * CANVAS + int(px[0]))
		return result


	## S9 (Board decision 2026-12-25, SOU-270): the own maximum of `set_id`'s `sp` in skin_ai_silhouette_64_exceptions,
	## or -1 when it keeps the shared skin_ai_silhouette_64_max.
	func silhouette_64_exception(set_id: String, sp: String) -> float:
		if not is_ai_set(set_id):
			return -1.0
		for entry: Variant in thresholds.get("skin_ai_silhouette_64_exceptions", []):
			if entry is Dictionary and str(entry.get("set", "")) == set_id and str(entry.get("species", "")) == sp:
				return float(entry.get("max", -1.0))
		return -1.0


	## The row key of a report subject in skin_painted_water_exceptions: "standard" for Classic's standard scene
	## ("pt_classic (standard scene)"), the scene id otherwise ("tier 5 (t5_kelp_reef)" -> "t5_kelp_reef").
	static func painted_key(subject: String) -> String:
		if subject.begins_with(PoolBackground.scene_data(PoolBackground.STANDARD)["id"]) or subject.begins_with("pt_classic"):
			return "standard"
		return scene_id_of(subject)


	## The scene's row of skin_painted_water_exceptions (Board decision 2026-12-24, SOU-260), {} when it has none.
	func painted_exception(key: String) -> Dictionary:
		for entry: Variant in thresholds.get("skin_painted_water_exceptions", []):
			if entry is Dictionary and str(entry.get("scene", "")) == key:
				return entry
		return {}


	## The P3 floor of a named pair in a painted row, or -1 when the creature keeps the shared minimum.
	static func painted_creature_floor(row: Dictionary, set_id: String, sp: String) -> float:
		for pair: Variant in row.get("creatures", []):
			if pair is Dictionary and str(pair.get("set", "")) == set_id and str(pair.get("species", "")) == sp:
				return float(pair.get("delta_e_min", -1.0))
		return -1.0


	func _painted_text() -> String:
		var parts: PackedStringArray = []
		for entry: Variant in thresholds.get("skin_painted_water_exceptions", []):
			if not entry is Dictionary:
				continue
			var row: Dictionary = entry
			var limits: PackedStringArray = []
			for key: String in ["lum_max", "lum_min", "hue_min", "hue_max"]:
				if row.has(key):
					limits.append("%s %s" % [key, str(row[key])])
			for pair: Variant in row.get("creatures", []):
				if pair is Dictionary:
					limits.append("%s %s dE >= %.2f" % [pair.get("set", ""), pair.get("species", ""), float(pair.get("delta_e_min", 0.0))])
			parts.append("%s (%s)" % [row.get("scene", ""), ", ".join(limits)])
		return "none" if parts.is_empty() else "; ".join(parts)


	func _exceptions_text() -> String:
		var parts: PackedStringArray = []
		for entry: Variant in thresholds["skin_ai_water_creature_exceptions"]:
			if entry is Dictionary:
				parts.append("%s %s on %s >= %.1f" % [entry.get("set", ""), entry.get("species", ""), entry.get("theme", ""),
					float(entry.get("delta_e_min", 0.0))])
		var text: String = "none" if parts.is_empty() else ", ".join(parts)
		var more: PackedStringArray = []
		for entry: Variant in thresholds.get("skin_ai_translucent_px_exceptions", []):
			if entry is Dictionary:
				more.append("S7 %s %s px %s" % [entry.get("set", ""), entry.get("species", ""), str(entry.get("px", []))])
		for entry: Variant in thresholds.get("skin_ai_silhouette_64_exceptions", []):
			if entry is Dictionary:
				more.append("S9 %s %s at most %.4f" % [entry.get("set", ""), entry.get("species", ""), float(entry.get("max", 0.0))])
		if not more.is_empty():
			text += "; Board exceptions 2026-12-25: " + ", ".join(more)
		return text


	## The water layer's colour at the top, the 40 % stop, y 1150 and the floor (row average over the play area).
	func water_stops(water: Image) -> Array[Color]:
		var area: Rect2i = thresholds["skin_water_play_area"]
		var result: Array[Color] = []
		for r: float in WATER_ROWS:
			var y: int = int(-r) if r < 0.0 else roundi(r * float(POOL_H - 1))
			var sum: Color = Color(0, 0, 0, 0)
			var count: int = 0
			for x: int in range(area.position.x, area.end.x):
				sum += water.get_pixel(x, y)
				count += 1
			result.append(Color(sum.r / count, sum.g / count, sum.b / count))
		return result


	func _s15(scene_id: String, dir: String, composite: Image, row: Dictionary) -> Dictionary:
		var problems: PackedStringArray = []
		var notes: PackedStringArray = []
		if not row.get("valid", false):
			return _result("S15", scene_id, FAIL, "the scene row (tint, swimmers, near) is malformed")
		# P4: warm shapes in the limit-line band, on the theme as composed.
		var composed: Image = composite.duplicate() as Image
		_compose_floor(composed, row)
		var band: Vector2i = limit_band()
		var warm: Vector2i = _largest_warm(composed, band)
		var warm_max: float = thresholds["skin_limit_band_warm_px_max"]
		notes.append("P4 band y %d..%d: largest warm shape %d x %d px" % [band.x, band.y, warm.x, warm.y])
		if float(maxi(warm.x, warm.y)) > warm_max:
			problems.append("warm shape %d x %d px in the limit-line band (max %d)" % [warm.x, warm.y, warm_max])
		# P5: no navy (the creatures' outline ink) in the picture's play area. (SOU-260: the far-layer tint rule
		# no longer applies; there is no far layer.)
		var navy: int = navy_samples(composite)
		notes.append("navy samples %d" % navy)
		if navy > 0:
			problems.append("%d navy #2B2D42 samples in the play area" % navy)
		# P9: the picture itself.
		var p9: String = picture_errors(dir)
		if not p9.is_empty():
			problems.append(p9)
		# P5: swimmers (PoolBackground draws one at a time; a theme lists at most the max kinds).
		var swim_max: int = int(thresholds["skin_swimmers_on_screen_max"])
		var kinds: int = int(row.get("swimmer_kinds", -1))
		if kinds == 0 or kinds > swim_max:
			problems.append("%d swimmer kinds (1..%d)" % [kinds, swim_max])
		var swim_alpha: float = row["swim_alpha"]
		if swim_alpha < float(thresholds["skin_swimmer_alpha_min"]) - 0.001 or swim_alpha > float(thresholds["skin_swimmer_alpha_max"]) + 0.001:
			problems.append("swimmer alpha %.2f" % swim_alpha)
		var redo_max: Vector2 = redo_light_max()
		if float(row["ray_alpha"]) > redo_max.x + 0.001:
			problems.append("ray alpha %.2f above %.2f" % [row["ray_alpha"], redo_max.x])
		if float(row["caustic_alpha"]) > redo_max.y + 0.001:
			problems.append("caustic alpha %.2f above %.2f" % [row["caustic_alpha"], redo_max.y])
		notes.append("swimmers 1 on screen%s at %.2f, rays %.2f, caustics %.2f" % [
			"" if kinds < 0 else " (%d kinds)" % kinds, swim_alpha, row["ray_alpha"], row["caustic_alpha"]])
		# P5: near plants.
		var near: Array = row["near"]
		var clear: PackedFloat64Array = thresholds["skin_near_clear_x"]
		if near.size() > int(thresholds["skin_near_count_max"]):
			problems.append("%d near plants (max %d)" % [near.size(), thresholds["skin_near_count_max"]])
		for entry: Array in near:
			var x: float = float(entry[1])
			if clear.size() == 2 and x > clear[0] and x < clear[1]:
				problems.append("near %s at x %.0f in the clear band" % [entry[0], x])
			if not FileAccess.file_exists(POOL_ART + PoolBackground.near_path(str(entry[0]))):
				problems.append("near %s has no art in the build" % entry[0])
		notes.append("%d near plants" % near.size())
		var detail: String = "; ".join(notes)
		return _result("S15", scene_id, PASS if problems.is_empty() else FAIL,
			detail if problems.is_empty() else detail + ": " + ", ".join(problems))


	## Pool-local y range of the limit line: every height it can take (the base line, every tide preset's low and
	## high, the endless tide), 10 px per unit up from the floor.
	func limit_band() -> Vector2i:
		var heights: PackedFloat64Array = [balance.get_float("limit_line_height"), balance.get_float("tide_low"),
			balance.get_float("tide_high")]
		var presets: Variant = balance.values.get("tide_presets", {})
		if presets is Dictionary:
			for name: Variant in presets:
				var p: Dictionary = presets[name]
				heights.append(float(p.get("tide_low", heights[0])))
				heights.append(float(p.get("tide_high", heights[0])))
		var lo: float = INF
		var hi: float = -INF
		for h: float in heights:
			lo = minf(lo, h)
			hi = maxf(hi, h)
		var ppu: float = float(POOL_W) / balance.get_float("pool_width")
		var wall: float = balance.get_float("pool_wall_height") * ppu
		return Vector2i(floori(wall - hi * ppu), ceili(wall - lo * ppu))


	## The highest ray and caustic alpha of the redo's own rows (standard and tiers).
	static func redo_light_max() -> Vector2:
		var result: Vector2 = Vector2.ZERO
		for tier: int in range(0, PoolBackground.TIER_COUNT + 1):
			var row: Dictionary = PoolBackground.scene_data(tier)
			result = Vector2(maxf(result.x, float(row["ray_alpha"])), maxf(result.y, float(row["caustic_alpha"])))
		return result


	## The P2 grid samples of the play area within NAVY_DE of the outline navy #2B2D42.
	func navy_samples(img: Image) -> int:
		var area: Rect2i = thresholds["skin_water_play_area"]
		var navy: Color = Color("#2B2D42")
		var count: int = 0
		for y: int in range(area.position.y, mini(area.end.y, POOL_H - 1) + 1, WATER_STEP):
			for x: int in range(area.position.x, mini(area.end.x, POOL_W - 1) + 1, WATER_STEP):
				if delta_e(img.get_pixel(x, y), navy) <= NAVY_DE:
					count += 1
		return count


	## Draws the tinted near plants as placed (PoolBackground's geometry) onto `img` (the picture: SOU-260).
	func _compose_floor(img: Image, row: Dictionary) -> void:
		for entry: Array in row["near"]:
			var piece: String = str(entry[0])
			var path: String = POOL_ART + PoolBackground.near_path(piece)
			if not FileAccess.file_exists(path):
				continue
			var sprite: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
			sprite.convert(Image.FORMAT_RGBA8)
			var k: float = float(entry[2])
			sprite.resize(maxi(roundi(sprite.get_width() * k), 1), maxi(roundi(sprite.get_height() * k), 1), Image.INTERPOLATE_BILINEAR)
			if bool(entry[3]):
				sprite.flip_x()
			var tint: Color = Color.WHITE if piece == PoolBackground.GLOW_PIECE else row["near_tint"]
			var base: float = PoolBackground.near_base_y(entry)
			var at: Vector2i = Vector2i(roundi(float(entry[1]) - sprite.get_width() * 0.5), roundi(base - sprite.get_height()))
			img.blend_rect(_tinted(sprite, tint), Rect2i(Vector2i.ZERO, sprite.get_size()), at)


	static func _tinted(img: Image, tint: Color) -> Image:
		if tint == Color.WHITE:
			return img
		var out: Image = img.duplicate() as Image
		var data: PackedByteArray = out.get_data()
		for i: int in range(0, data.size(), 4):
			data[i] = roundi(data[i] * tint.r)
			data[i + 1] = roundi(data[i + 1] * tint.g)
			data[i + 2] = roundi(data[i + 2] * tint.b)
		out.set_data(out.get_width(), out.get_height(), false, Image.FORMAT_RGBA8, data)
		return out


	## The largest warm shape (bounding box, px) inside the band of rows `band` (x..y).
	static func _largest_warm(img: Image, band: Vector2i) -> Vector2i:
		var w: int = img.get_width()
		var top: int = clampi(band.x, 0, img.get_height() - 1)
		var bottom: int = clampi(band.y, 0, img.get_height() - 1)
		var h: int = bottom - top + 1
		var warm: PackedByteArray = PackedByteArray()
		warm.resize(w * h)
		var cache: Dictionary = {}
		for y: int in h:
			for x: int in w:
				var col: Color = img.get_pixel(x, top + y)
				var key: int = col.to_rgba32()
				if not cache.has(key):
					var hue: float = col.h * 360.0
					cache[key] = (hue >= WARM_HUE_FROM or hue <= WARM_HUE_TO) and col.s >= WARM_SAT and col.v >= WARM_VALUE
				if cache[key]:
					warm[y * w + x] = 1
		var best: Vector2i = Vector2i.ZERO
		var seen: PackedByteArray = PackedByteArray()
		seen.resize(w * h)
		for start: int in w * h:
			if warm[start] == 0 or seen[start] == 1:
				continue
			seen[start] = 1
			var stack: PackedInt32Array = PackedInt32Array([start])
			var box: Rect2i = Rect2i(start % w, start / w, 1, 1)
			while not stack.is_empty():
				var p: int = stack[stack.size() - 1]
				stack.resize(stack.size() - 1)
				var px: int = p % w
				var py: int = p / w
				box = box.expand(Vector2i(px, py))
				for oy: int in range(-1, 2):
					for ox: int in range(-1, 2):
						var qx: int = px + ox
						var qy: int = py + oy
						if qx < 0 or qy < 0 or qx >= w or qy >= h:
							continue
						var q: int = qy * w + qx
						if warm[q] == 1 and seen[q] == 0:
							seen[q] = 1
							stack.append(q)
			var size: Vector2i = box.size + Vector2i.ONE
			if maxi(size.x, size.y) > maxi(best.x, best.y):
				best = size
		return best


	static func _max_alpha(img: Image) -> float:
		var data: PackedByteArray = img.get_data()
		var top: int = 0
		for i: int in range(3, data.size(), 4):
			top = maxi(top, data[i])
		return float(top) / 255.0


	# ----------------------------------------------------------------------------------------- merge effects

	## S17 to S19 for one merge_effect item of data/skins.json. `textures` overrides the art folder (tests);
	## `others` are the effect items it must be distinct from (E7; the item itself may be among them).
	func check_effect(item: Dictionary, textures: Variant = null, others: Array = []) -> Array[Dictionary]:
		var id: String = str(item.get("id", "?"))
		var extra: PackedStringArray = []
		for key: Variant in item:
			if not EFFECT_FIELDS.has(str(key)):
				extra.append(str(key))
		var art: String = str(item.get("art", ""))
		var classic_effect: bool = str(item.get("sold_for", "")) == "default"
		var reference: Dictionary = classic_particle()
		var e1: String = "merge_particles %d, lifetime %.2f s, speed %.0f from balance.json" % [
			thresholds["merge_particles"], thresholds["merge_particle_lifetime"], thresholds["merge_particle_speed"]]
		var images: Array[Image] = []
		var art_state: String = ""
		if textures is Array:
			for t: Variant in textures:
				images.append(t as Image)
		elif classic_effect and art.is_empty():
			art_state = "classic"
		else:
			var folder: String = _res(art)
			if not DirAccess.dir_exists_absolute(folder):
				art_state = "missing"
			else:
				var files: Array[String] = []
				for file: String in DirAccess.get_files_at(folder):
					files.append(file)
				files.sort()
				for file: String in files:
					if file.get_extension().to_lower() == "png":
						var img: Image = _load_png(folder.path_join(file))
						if img != null:
							images.append(img)
		var results: Array[Dictionary] = []
		# S17
		var s17: PackedStringArray = []
		if not extra.is_empty():
			s17.append("fields that could change a number: %s" % ", ".join(extra))
		for key: String in ["merge_particles", "merge_particle_lifetime", "merge_particle_speed"]:
			if float(thresholds[key]) <= 0.0:
				s17.append("%s is not positive" % key)
		var size_max: int = int(thresholds["skin_particle_texture_max_px"])
		var classic_peak: float = float(reference["area"]) * float(thresholds["merge_particles"])
		var peak_max: float = classic_peak * float(thresholds["skin_fx_peak_area_x"])
		var area_note: String = ""
		var profile: Effects.FxProfile = null
		if classic_effect:
			if item.has("fx"):
				s17.append("Classic has an fx block (it keeps the balance.json numbers, E1)")
		else:
			for problem: String in SkinCatalog.fx_profile_errors(item.get("fx", null), balance):
				s17.append("fx " + problem)
			profile = Effects.FxProfile.from_data(item.get("fx", null), balance.values.get("skin_fx_motion_params", {}))
			s17.append_array(distinct_errors(item, others))
		var ppu: float = Effects.reference_px_per_unit(balance)
		if profile != null:
			e1 = "%s: %d particles, %.2f s, %d to %d px, speed %s, reach %.0f px (max %d)" % [profile.motion,
				profile.count, profile.lifetime, int(profile.size_min), int(profile.size_max), str(item["fx"].get("speed")),
				profile.reach_px(ppu), int(balance.get_float("skin_fx_reach_max_px"))]
			var first: String = first_frame_errors(profile)
			if not first.is_empty():
				s17.append(first)
		if art_state == "classic":
			area_note = "Classic splash (fx_bubble.png in its %d px box, drawn area %.0f px2, peak %.0f px2)" % [
				reference["size"], reference["area"], classic_peak]
		elif art_state == "missing":
			pass
		else:
			if images.size() < 1 or images.size() > 2:
				s17.append("%d textures (1 or 2)" % images.size())
			for img: Image in images:
				if img.get_width() > size_max or img.get_height() > size_max:
					s17.append("texture %dx%d over %d px" % [img.get_width(), img.get_height(), size_max])
			if profile != null and not images.is_empty():
				var peak: float = peak_area(profile, images)
				area_note = "textures %d, peak drawn area %.0f px2 (at most %.0f = %s x Classic's %.0f)" % [images.size(),
					peak, peak_max, str(thresholds["skin_fx_peak_area_x"]), classic_peak]
				if peak > peak_max + 0.5:
					s17.append("peak drawn area %.0f px2 above %.0f" % [peak, peak_max])
		if art_state == "missing" and s17.is_empty():
			results.append(_result("S17", id, SKIP, "art %s is not in the build yet; %s" % [art, e1]))
		else:
			var d17: String = e1 + ("; " + area_note if not area_note.is_empty() else "")
			results.append(_result("S17", id, PASS if s17.is_empty() else FAIL, d17 if s17.is_empty() else d17 + ": " + ", ".join(s17)))
		# S18
		var s18: PackedStringArray = []
		var tints: Array = item.get("tints", []) if item.get("tints") is Array else []
		var signals: Dictionary = {"limit-line red": LimitLineView.LINE_COLOUR, "bloom wash": BloomView.GLOW_COLOUR}
		var closest: float = INF
		if not classic_effect and (tints.size() < 1 or tints.size() > 3):
			s18.append("%d tints (1 to 3)" % tints.size())
		for t: Variant in tints:
			if not Color.html_is_valid(str(t)):
				s18.append("tint %s is not a hex colour" % t)
				continue
			for name: String in signals:
				var de: float = delta_e(Color(str(t)), signals[name])
				closest = minf(closest, de)
				if de < SIGNAL_DE_MIN:
					s18.append("tint %s is %.1f from the %s" % [t, de, name])
		var alpha_max: float = 0.0
		for img: Image in images:
			alpha_max = maxf(alpha_max, _max_alpha(_rgba(img)))
		if alpha_max > float(thresholds["skin_particle_alpha_max"]) + ALPHA_EPS:
			s18.append("texture alpha %.2f above %.2f" % [alpha_max, thresholds["skin_particle_alpha_max"]])
		var d18: String = "tints %s, closest signal dE %s" % [str(tints), "-" if closest == INF else "%.1f" % closest]
		if not images.is_empty():
			d18 += ", texture alpha max %.2f" % alpha_max
		if art_state == "classic":
			d18 = "Classic splash: fx_bubble.png at white 1.0, texture alpha max %.2f" % reference["alpha"]
		if art_state == "missing" and s18.is_empty():
			results.append(_result("S18", id, SKIP, d18 + "; textures not in the build yet"))
		else:
			results.append(_result("S18", id, PASS if s18.is_empty() else FAIL, d18 if s18.is_empty() else d18 + ": " + ", ".join(s18)))
		# S19
		var d19: String = "no field can change Reduce Motion (runtime: the effect wiring's test, M6-08)"
		results.append(_result("S19", id, PASS if extra.is_empty() else FAIL,
			d19 if extra.is_empty() else "fields outside the schema: %s" % ", ".join(extra)))
		return results


	## Classic's merge particle as the game draws it (SOU-264): `fx_bubble.png` (Effects.classic_bubble_texture,
	## the procedural bubble only when the PNG is missing) in Classic's drawn box at merge-size factor 1.0
	## (Effects.CLASSIC_DRAWN_PX, 32 px) with the game's white 1.0 modulate: its box, its drawn area (sum of alpha)
	## and its peak alpha. Was the procedural 32 px bubble at BUBBLE_COLOUR 0.8 (208 px2).
	static func classic_particle() -> Dictionary:
		var tex: Texture2D = Effects.classic_bubble_texture()
		var img: Image = tex.get_image() if tex != null else null
		var size: int = int(Effects.CLASSIC_DRAWN_PX)
		if img == null or img.is_empty():
			return {"size": size, "area": 0.0, "alpha": 1.0}
		img = img.duplicate() as Image
		img.clear_mipmaps()
		return {"size": size, "area": particle_area(img, size), "alpha": _max_alpha(_rgba(img))}


	## Drawn area (sum of alpha, px2) of a particle texture fitted into Classic's `box` px bubble box.
	static func particle_area(img: Image, box: int) -> float:
		var data: PackedByteArray = _rgba(img).get_data()
		var sum: float = 0.0
		for i: int in range(3, data.size(), 4):
			sum += float(data[i]) / 255.0
		var k: float = float(box) / float(maxi(img.get_width(), img.get_height()))
		return sum * k * k


	## E2: the peak drawn area (px2 at 1080 px width, merge-size factor 1.0) of a profile drawn with `images`:
	## particle i takes texture i % textures, at its own displayed side (size_of) times the largest scale its
	## motion reaches; its alpha-weighted pixels, summed over all `count` particles.
	static func peak_area(profile: Effects.FxProfile, images: Array[Image]) -> float:
		var total: float = 0.0
		for index: int in profile.count:
			var img: Image = images[index % images.size()]
			total += particle_area(img, 1) * pow(profile.size_of(index) * profile.peak_scale(), 2.0)
		return total


	## E5: "" when every particle of the profile is, on the first frame, on Classic's ring (the piece's radius
	## around the merge point, at angle i / count of a turn) at an alpha of at least E5_ALPHA_MIN.
	static func first_frame_errors(profile: Effects.FxProfile) -> String:
		for index: int in profile.count:
			var angle: float = profile.angle_of(index)
			# At t = 0 nothing has moved yet, so the px per unit does not matter.
			var at: Vector2 = profile.position_at(index, angle, E5_RING_PX, 1.0, 0.0)
			if at.distance_to(Vector2.from_angle(angle) * E5_RING_PX) > E5_RING_EPS:
				return "particle %d starts off Classic's ring (E5)" % index
			if profile.alpha_at(index, 0.0) < E5_ALPHA_MIN:
				return "particle %d starts at alpha %.2f, under %.2f (E5)" % [index, profile.alpha_at(index, 0.0), E5_ALPHA_MIN]
		return ""


	## E7 for `item` against `others` (other effect items; itself is skipped by id): no shared motion, and no
	## other effect (Classic: merge_particles and merge_particle_lifetime) with both its count and its lifetime.
	func distinct_errors(item: Dictionary, others: Array) -> PackedStringArray:
		var errors: PackedStringArray = []
		var fx: Dictionary = item.get("fx", {}) if item.get("fx") is Dictionary else {}
		if fx.is_empty():
			return errors
		var id: String = str(item.get("id", ""))
		var count: int = int(fx.get("count", 0))
		var lifetime: float = float(fx.get("lifetime_s", 0.0))
		if count == int(thresholds["merge_particles"]) and is_equal_approx(lifetime, float(thresholds["merge_particle_lifetime"])):
			errors.append("the same count and lifetime as Classic (E7)")
		for other: Variant in others:
			if not other is Dictionary or str((other as Dictionary).get("id", "")) == id:
				continue
			var ofx: Variant = (other as Dictionary).get("fx", null)
			if not ofx is Dictionary:
				continue
			var other_id: String = str((other as Dictionary).get("id", ""))
			if str((ofx as Dictionary).get("motion", "")) == str(fx.get("motion", "")):
				errors.append("motion %s is also %s's (E7)" % [fx.get("motion", ""), other_id])
			if int((ofx as Dictionary).get("count", -1)) == count and is_equal_approx(float((ofx as Dictionary).get("lifetime_s", -1.0)), lifetime):
				errors.append("the same count and lifetime as %s (E7)" % other_id)
		return errors


	# ---------------------------------------------------------------------------------------------- report

	static func _result(check: String, subject: String, status: String, detail: String) -> Dictionary:
		return {"check": check, "subject": subject, "status": status, "detail": detail}


	static func _sub(sp: String, ok: bool, detail: String, value: float) -> Dictionary:
		return {"species": sp, "ok": ok, "detail": detail, "value": value}


	## A per-creature result for a check that is not applied (SOU-258: S4 and S6 on an AI set).
	static func _skip_sub(sp: String, detail: String) -> Dictionary:
		return {"species": sp, "ok": true, "skip": true, "detail": detail, "value": 0.0}


	## One result per check per set: PASS when all 11 pass; the worst creature's measure and every failure.
	func _summary(check: String, set_id: String, label: String, subs: Array, missing: PackedStringArray) -> Dictionary:
		if not subs.is_empty() and missing.is_empty() and subs.all(func(sub: Dictionary) -> bool: return sub.get("skip", false)):
			return _result(check, set_id, SKIP, "%s: %s" % [label, (subs[0] as Dictionary)["detail"]])
		var fails: PackedStringArray = []
		var worst: Dictionary = {}
		var passed: int = 0
		for sub: Dictionary in subs:
			if sub["ok"]:
				passed += 1
			else:
				fails.append("%s %s" % [sub["species"], sub["detail"]])
			if worst.is_empty() or float(sub["value"]) > float(worst["value"]):
				worst = sub
		if not missing.is_empty():
			fails.append("missing base layer: %s (C9)" % ", ".join(missing))
		var detail: String = "%s: %d of %d pass" % [label, passed, species.size()]
		if not worst.is_empty():
			detail += "; worst %s: %s" % [worst["species"], worst["detail"]]
		if not fails.is_empty():
			detail += "\n        FAIL " + "\n        FAIL ".join(fails)
		return _result(check, set_id, PASS if fails.is_empty() else FAIL, detail)


	static func count_status(results: Array[Dictionary], status: String) -> int:
		var n: int = 0
		for r: Dictionary in results:
			if r["status"] == status:
				n += 1
		return n


	static func format_report(results: Array[Dictionary], calibration: PackedStringArray) -> String:
		var lines: PackedStringArray = ["check_skin: m6-design.md 4.8 checks S1-S7, S9, S13, S15, S17-S19 (tools/check_skin.gd, M6-09)"]
		lines.append_array(calibration)
		var subject: String = ""
		for r: Dictionary in results:
			if r["subject"] != subject:
				subject = r["subject"]
				lines.append("")
				lines.append("== " + subject)
			lines.append("  %-4s %s  %s" % [r["check"], r["status"], r["detail"]])
		lines.append("")
		lines.append("check_skin: %d PASS, %d FAIL, %d SKIP" % [count_status(results, PASS), count_status(results, FAIL),
			count_status(results, SKIP)])
		return "\n".join(lines)


	# ---------------------------------------------------------------------------------------------- helpers

	func _items_of(category: String) -> Array[Dictionary]:
		var result: Array[Dictionary] = []
		for entry: Variant in _items:
			if entry is Dictionary and (entry as Dictionary).get("category", "") == category:
				result.append(entry)
		return result


	static func _res(path: String) -> String:
		return path if path.contains("://") else "res://" + path


	static func _rgba(img: Image) -> Image:
		if img.get_format() == Image.FORMAT_RGBA8:
			return img
		var copy: Image = img.duplicate() as Image
		copy.convert(Image.FORMAT_RGBA8)
		return copy


	static func _load_png(path: String) -> Image:
		var global: String = ProjectSettings.globalize_path(path)
		if not FileAccess.file_exists(path):
			return null
		var img: Image = Image.load_from_file(global)
		if img == null or img.is_empty():
			return null
		return _rgba(img)


	## An SVG rasterised at `scale` (cached), RGBA8; null when missing or unreadable.
	func render_svg(path: String, scale: float = 1.0) -> Image:
		var key: String = "%s@%.3f" % [path, scale]
		if _svg_cache.has(key):
			return _svg_cache[key]
		var text: String = FileAccess.get_file_as_string(path)
		var img: Image = null
		if not text.is_empty():
			img = Image.new()
			if img.load_svg_from_string(text, scale) != OK:
				img = null
			else:
				img = _rgba(img)
		_svg_cache[key] = img
		return img


	func _lab_key(key: int) -> Vector3:
		if not _lab_cache.has(key):
			_lab_cache[key] = lab(Color8((key >> 16) & 255, (key >> 8) & 255, key & 255))
		return _lab_cache[key]


	static func hue_delta(from_h: float, to_h: float) -> float:
		return fposmod(to_h - from_h + 0.5, 1.0) - 0.5


	static func lum(c: Color) -> float:
		var l: Color = c.srgb_to_linear()
		return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


	static func contrast_ratio(a: Color, b: Color) -> float:
		var la: float = lum(a)
		var lb: float = lum(b)
		return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


	## CIE L*a*b* (D65).
	static func lab(c: Color) -> Vector3:
		var l: Color = c.srgb_to_linear()
		var x: float = (0.4124 * l.r + 0.3576 * l.g + 0.1805 * l.b) / 0.95047
		var y: float = 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
		var z: float = (0.0193 * l.r + 0.1192 * l.g + 0.9505 * l.b) / 1.08883
		var fx: float = _lab_f(x)
		var fy: float = _lab_f(y)
		var fz: float = _lab_f(z)
		return Vector3(116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


	static func _lab_f(t: float) -> float:
		return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0


	## CIE76.
	static func delta_e(a: Color, b: Color) -> float:
		return lab(a).distance_to(lab(b))


	static func min_adjacent(cols: Array[Color]) -> float:
		var m: float = INF
		for i: int in cols.size() - 1:
			m = minf(m, delta_e(cols[i], cols[i + 1]))
		return m


	static func min_pair(cols: Array[Color]) -> float:
		var m: float = INF
		for i: int in cols.size():
			for j: int in range(i + 1, cols.size()):
				m = minf(m, delta_e(cols[i], cols[j]))
		return m


	## min_adjacent and min_pair on Lab values (CIE76 is their distance).
	static func min_adjacent_lab(labs: Array[Vector3]) -> float:
		var m: float = INF
		for i: int in labs.size() - 1:
			m = minf(m, labs[i].distance_to(labs[i + 1]))
		return m


	static func min_pair_lab(labs: Array[Vector3]) -> float:
		var m: float = INF
		for i: int in labs.size():
			for j: int in range(i + 1, labs.size()):
				m = minf(m, labs[i].distance_to(labs[j]))
		return m


	static func hex(c: Color) -> String:
		return "#" + c.to_html(false).to_upper()
