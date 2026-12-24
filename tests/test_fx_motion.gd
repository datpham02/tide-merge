extends TestCase
## SOU-222 (m6-design.md 4.5, 4.8 S17, S19): every merge effect draws with its own motion profile (the `fx`
## block of its data/skins.json row). Each motion kind moves its particles its own way; the count, the size range
## and the lifetime are the data's; nothing outlives the lifetime and the particles are reused; the first frame is
## Classic's frame, on Classic's ring (E5); Reduce Motion shows Classic (E6); the limits of E2 and E7 fail the
## data check. Also drives the Board's strip tool (tools/render_fx_strip.gd) so it is known to run.

const StripTool: GDScript = preload("res://tools/render_fx_strip.gd")
const EFFECTS: Array[String] = ["fx_sparkle_burst", "fx_confetti_pop", "fx_pearl_shimmer", "fx_tide_ribbons"]
const AT: Vector2 = Vector2(540.0, 900.0)
const EPS: float = 0.001

var _out_dir: String = "user://test_fx_motion_%d/" % OS.get_process_id()


# --- Helpers -----------------------------------------------------------------

func _balance() -> Balance:
	return Balance.load_default()


func _profile(skin_id: String) -> Effects.FxProfile:
	return Effects.FxProfile.from_data(SkinCatalog.load_default().fx_block(skin_id),
		_balance().values.get("skin_fx_motion_params", {}))


## A bare Effects node on a 1080 x 1920 layout, in the tree, motion on, with `skin_id` equipped from the shipped
## catalogue (its art is in the build).
func _effects(skin_id: String) -> Effects:
	var balance: Balance = _balance()
	var effects: Effects = Effects.new()
	tree().root.add_child(effects)
	effects.setup(balance, PoolLayout.new(balance, Vector2(1080.0, 1920.0)))
	effects.reduce_motion = false
	effects.set_merge_effect(skin_id, SkinCatalog.load_default())
	return effects


func _visible_skinned(effects: Effects) -> Array[Sprite2D]:
	var result: Array[Sprite2D] = []
	for child: Node in effects.get_children():
		var sprite: Sprite2D = child as Sprite2D
		if sprite != null and sprite.visible and sprite.has_meta(Effects.META_SKIN_SPLASH) and not sprite.is_queued_for_deletion():
			result.append(sprite)
	return result


func _drawn_side(sprite: Sprite2D) -> float:
	return float(maxi(sprite.texture.get_width(), sprite.texture.get_height())) * sprite.scale.x


func _fx(extra: Dictionary) -> Dictionary:
	var fx: Dictionary = {"motion": "burst_twinkle", "count": 14, "lifetime_s": 0.9, "size_px": [36, 48], "speed": 20}
	fx.merge(extra, true)
	return fx


func _remove_dir(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for file_name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(folder.path_join(file_name)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))


# --- The four motions (4.5) ----------------------------------------------------

func test_every_shipped_effect_has_its_own_motion_profile() -> bool:
	var catalog: SkinCatalog = SkinCatalog.load_default()
	var motions: Dictionary = {}
	for skin_id: String in EFFECTS:
		var profile: Effects.FxProfile = _profile(skin_id)
		assert_not_null(profile, "%s: its fx block reads as a profile" % skin_id)
		if profile == null:
			continue
		var fx: Dictionary = catalog.fx_block(skin_id)
		assert_eq(profile.motion, str(fx["motion"]), "%s: motion" % skin_id)
		assert_eq(profile.count, int(fx["count"]), "%s: count" % skin_id)
		assert_true(is_equal_approx(profile.lifetime, float(fx["lifetime_s"])), "%s: lifetime" % skin_id)
		motions[profile.motion] = true
	assert_eq(motions.size(), 4, "four effects, four different motions (E7)")
	assert_eq(catalog.fx_block("fx_classic"), {}, "Classic has no fx block")
	return true


func test_burst_twinkle_flies_straight_out_with_a_rise_and_pulses() -> bool:
	var p: Effects.FxProfile = _profile("fx_sparkle_burst")
	var ppu: float = Effects.reference_px_per_unit(_balance())
	var ring: float = 60.0
	var travel: float = p.speed * ppu * p.lifetime
	for index: int in p.count:
		var angle: float = p.angle_of(index)
		var dir: Vector2 = Vector2.from_angle(angle)
		var end: Vector2 = p.position_at(index, angle, ring, ppu, 1.0)
		assert_true(end.is_equal_approx(dir * (ring + travel) + Vector2(0.0, -travel * Effects.CLASSIC_RISE)),
			"#%d: ends travel out along its angle plus the 40 %% rise" % index)
		var half: Vector2 = p.position_at(index, angle, ring, ppu, 0.5)
		assert_true(half.distance_to(dir * ring) > 0.5 * end.distance_to(dir * ring), "#%d: eases out (over half the way at half time)" % index)
	var scales: Array[float] = []
	for step: int in 41:
		scales.append(p.scale_at(0, float(step) / 40.0))
	assert_true(scales.max() > 1.1 and scales.min() < 0.8, "the star pulses between the twinkle scales (%.2f..%.2f)" % [scales.min(), scales.max()])
	var params: Dictionary = _balance().values["skin_fx_motion_params"]["burst_twinkle"]
	assert_true(scales.max() <= float(params["twinkle_scale_max"]) + EPS, "never above twinkle_scale_max")
	assert_true(scales.min() >= float(params["twinkle_scale_min"]) - EPS, "never below twinkle_scale_min")
	assert_eq(p.alpha_at(0, float(params["fade_start"]) - 0.01), 1.0, "alpha 1 until fade_start")
	assert_true(p.alpha_at(0, 1.0) < EPS, "faded out at the end")
	return true


func test_pop_fall_pops_up_then_falls_under_gravity_spinning() -> bool:
	var p: Effects.FxProfile = _profile("fx_confetti_pop")
	var ppu: float = Effects.reference_px_per_unit(_balance())
	var params: Dictionary = _balance().values["skin_fx_motion_params"]["pop_fall"]
	var apex_t: float = float(params["apex_t"])
	var spread: float = deg_to_rad(float(params["launch_spread_deg"]))
	for index: int in p.count:
		var angle: float = p.angle_of(index)
		var start: Vector2 = p.position_at(index, angle, 60.0, ppu, 0.0)
		var apex: Vector2 = p.position_at(index, angle, 60.0, ppu, apex_t)
		var before: Vector2 = p.position_at(index, angle, 60.0, ppu, apex_t - 0.1)
		var after: Vector2 = p.position_at(index, angle, 60.0, ppu, apex_t + 0.1)
		var end: Vector2 = p.position_at(index, angle, 60.0, ppu, 1.0)
		assert_true(apex.y < start.y, "#%d: goes up first" % index)
		assert_true(apex.y <= before.y + EPS and apex.y <= after.y + EPS, "#%d: highest at apex_t" % index)
		assert_true(end.y > apex.y, "#%d: then falls" % index)
		var launch: Vector2 = p.position_at(index, angle, 60.0, ppu, 0.01) - start
		assert_true(absf(Vector2.UP.angle_to(launch)) <= spread + 0.01, "#%d: launched within the spread of straight up" % index)
		var turns: float = absf(p.rotation_at(index, angle, 60.0, ppu, 1.0)) / TAU
		assert_true(is_equal_approx(turns, float(params["spin_turns"])), "#%d: spins spin_turns turns" % index)
	assert_true(signf(p.rotation_at(0, 0.0, 60.0, ppu, 0.5)) != signf(p.rotation_at(1, 0.0, 60.0, ppu, 0.5)), "the spin alternates by index")
	var right: Vector2 = p.position_at(0, 0.0, 60.0, ppu, 0.3) - p.position_at(0, 0.0, 60.0, ppu, 0.0)
	var left: Vector2 = p.position_at(0, PI, 60.0, ppu, 0.3) - p.position_at(0, PI, 60.0, ppu, 0.0)
	assert_true(right.x > 0.0 and left.x < 0.0, "the right side of the ring launches right, the left side left")
	return true


func test_rise_float_rises_slowly_swaying_and_shimmers() -> bool:
	var p: Effects.FxProfile = _profile("fx_pearl_shimmer")
	var ppu: float = Effects.reference_px_per_unit(_balance())
	var params: Dictionary = _balance().values["skin_fx_motion_params"]["rise_float"]
	var sway: float = float(params["sway_units"]) * ppu
	for index: int in p.count:
		var angle: float = p.angle_of(index)
		var start: Vector2 = p.position_at(index, angle, 60.0, ppu, 0.0)
		var rise_per_step: Array[float] = []
		var widest: float = 0.0
		var last: Vector2 = start
		for step: int in range(1, 11):
			var at: Vector2 = p.position_at(index, angle, 60.0, ppu, float(step) / 10.0)
			rise_per_step.append(last.y - at.y)
			widest = maxf(widest, absf(at.x - start.x))
			last = at
		assert_true(absf(rise_per_step.max() - rise_per_step.min()) < EPS, "#%d: rises at a constant speed" % index)
		assert_true(is_equal_approx(start.y - last.y, p.speed * ppu * p.lifetime), "#%d: rises speed x lifetime" % index)
		assert_true(widest > 0.5 * sway and widest <= sway + EPS, "#%d: sways sideways by at most sway_units (%.1f)" % [index, widest])
	var alphas: Array[float] = []
	for step: int in 41:
		alphas.append(p.alpha_at(0, float(step) / 40.0 * float(params["fade_start"])))
	# SOU-264: shimmer_alpha_min 0.85 (was 0.6; the Board's film): the dip reaches it, never under it.
	assert_true(alphas.min() < 1.0 - EPS and absf(alphas.min() - float(params["shimmer_alpha_min"])) < 0.02, "the shimmer dips to shimmer_alpha_min (%.3f)" % alphas.min())
	assert_eq(p.rotation_at(0, 0.0, 60.0, ppu, 0.5), 0.0, "pearls do not turn")
	return true


func test_orbit_swirl_circles_the_merge_point_growing_and_faces_its_path() -> bool:
	var p: Effects.FxProfile = _profile("fx_tide_ribbons")
	var ppu: float = Effects.reference_px_per_unit(_balance())
	var params: Dictionary = _balance().values["skin_fx_motion_params"]["orbit_swirl"]
	var ring: float = 60.0
	for index: int in p.count:
		var angle: float = p.angle_of(index)
		for step: int in 11:
			var t: float = float(step) / 10.0
			var at: Vector2 = p.position_at(index, angle, ring, ppu, t)
			assert_true(is_equal_approx(at.length(), ring + p.speed * ppu * p.lifetime * t), "#%d t %.1f: radius grows from the ring" % [index, t])
			var turned: float = angle_difference(angle, at.angle())
			var expected: float = angle_difference(0.0, fposmod(TAU * float(params["orbit_turns"]) * t, TAU))
			assert_true(absf(angle_difference(turned, expected)) < 0.001, "#%d t %.1f: turned orbit_turns x t" % [index, t])
			if step < 10:
				var ahead: Vector2 = p.position_at(index, angle, ring, ppu, t + 0.001) - at
				assert_true(absf(angle_difference(ahead.angle(), p.rotation_at(index, angle, ring, ppu, t))) < 0.05, "#%d t %.1f: faces along its path" % [index, t])
	return true


func test_the_four_motions_draw_four_different_paths() -> bool:
	var ppu: float = Effects.reference_px_per_unit(_balance())
	var paths: Dictionary = {}
	for skin_id: String in EFFECTS:
		var p: Effects.FxProfile = _profile(skin_id)
		var path: PackedVector2Array = []
		for step: int in 7:
			# The same particle (index 0, start angle 0) of a ring of 60, normalised by its own end distance.
			path.append(p.position_at(0, 0.0, 60.0, ppu, float(step) / 6.0))
		paths[skin_id] = path
	for a: int in EFFECTS.size():
		for b: int in range(a + 1, EFFECTS.size()):
			var pa: PackedVector2Array = paths[EFFECTS[a]]
			var pb: PackedVector2Array = paths[EFFECTS[b]]
			var apart: float = 0.0
			for step: int in pa.size():
				apart = maxf(apart, pa[step].distance_to(pb[step]))
			assert_true(apart > 40.0, "%s and %s take different paths (%.0f px apart at most)" % [EFFECTS[a], EFFECTS[b], apart])
	return true


# --- In the game's Effects node (E1, E3, E5, E6, lifetime, reuse) -------------

func test_a_splash_has_the_data_count_sizes_tints_and_first_frame() -> bool:
	var catalog: SkinCatalog = SkinCatalog.load_default()
	var small_x: float = _balance().get_float("skin_fx_size_small_merge_x")
	for skin_id: String in EFFECTS:
		var effects: Effects = _effects(skin_id)
		assert_true(effects.is_skinned(), "%s: equipped with its art" % skin_id)
		var p: Effects.FxProfile = effects.effect_profile()
		for radius: float in [30.0, 54.0, 120.0, 200.0]:
			effects.merge_splash(AT, radius)
			var shown: Array[Sprite2D] = effects.fx_particles()
			assert_eq(shown.size(), p.count, "%s r %d: count from the data" % [skin_id, int(radius)])
			var factor: float = Effects.merge_size_factor(radius, small_x)
			var tints: PackedStringArray = catalog.tints(skin_id)
			for index: int in shown.size():
				var sprite: Sprite2D = shown[index]
				# E5: on this frame, before any frame has run: visible, on Classic's ring, at least half alpha.
				assert_true(sprite.visible, "%s #%d: on screen on the merge's frame (E5)" % [skin_id, index])
				var ring_point: Vector2 = AT + Vector2.from_angle(TAU * float(index) / float(p.count)) * radius
				assert_true(sprite.position.distance_to(ring_point) < 0.01, "%s #%d: on Classic's ring (E5)" % [skin_id, index])
				assert_true(sprite.modulate.a >= 0.5, "%s #%d: alpha at least 0.5 (E5)" % [skin_id, index])
				var expected: float = p.size_of(index) * factor * p.scale_at(index, 0.0)
				assert_true(absf(_drawn_side(sprite) - expected) < 0.01, "%s r %d #%d: drawn %.2f px, data says %.2f" % [skin_id, int(radius), index, _drawn_side(sprite), expected])
				assert_true(p.size_of(index) >= p.size_min - EPS and p.size_of(index) <= p.size_max + EPS, "%s #%d: within size_px" % [skin_id, index])
				assert_eq(sprite.texture, effects.effect_textures()[index % effects.effect_textures().size()], "%s #%d: texture i %% textures" % [skin_id, index])
				assert_eq(Color(sprite.modulate, 1.0), Color.html(tints[index % tints.size()]), "%s #%d: tint i %% tints" % [skin_id, index])
			effects.advance_fx(p.lifetime + 0.01)
		effects.queue_free()
	return true


func test_a_bigger_merge_is_never_drawn_smaller_e3() -> bool:
	var small_x: float = _balance().get_float("skin_fx_size_small_merge_x")
	assert_true(is_equal_approx(Effects.merge_size_factor(20.0, small_x), small_x), "a tiny merge: skin_fx_size_small_merge_x")
	assert_true(is_equal_approx(Effects.merge_size_factor(42.0, small_x), small_x), "radius 42: the small factor")
	assert_true(is_equal_approx(Effects.merge_size_factor(120.0, small_x), 1.0), "radius 120: 1.0")
	assert_true(is_equal_approx(Effects.merge_size_factor(260.0, small_x), 1.0), "the blue whale: 1.0")
	var last: float = 0.0
	for radius: int in range(10, 280, 5):
		var factor: float = Effects.merge_size_factor(float(radius), small_x)
		assert_true(factor >= last - EPS, "r %d: no smaller than a smaller merge" % radius)
		last = factor
	return true


func test_nothing_outlives_the_lifetime_and_particles_are_reused() -> bool:
	for skin_id: String in EFFECTS:
		var effects: Effects = _effects(skin_id)
		var p: Effects.FxProfile = effects.effect_profile()
		assert_eq(effects.fx_pool_size(), p.count, "%s: one splash of particles ready before the first merge" % skin_id)
		var children: int = effects.get_child_count()
		effects.merge_splash(AT, 60.0)
		assert_eq(effects.get_child_count(), children, "%s: the first splash takes ready particles (no new node)" % skin_id)
		var first: Array[Sprite2D] = effects.fx_particles()
		effects.advance_fx(p.lifetime * 0.5)
		assert_eq(_visible_skinned(effects).size(), p.count, "%s: all on screen mid-lifetime" % skin_id)
		var moved: int = 0
		for index: int in first.size():
			if first[index].position.distance_to(AT + Vector2.from_angle(p.angle_of(index)) * 60.0) > 1.0:
				moved += 1
		assert_eq(moved, p.count, "%s: every particle has moved" % skin_id)
		effects.advance_fx(p.lifetime * 0.5 - 0.02)
		assert_eq(_visible_skinned(effects).size(), p.count, "%s: still on screen just before lifetime_s" % skin_id)
		effects.advance_fx(0.03)
		assert_eq(_visible_skinned(effects).size(), 0, "%s: none left after lifetime_s" % skin_id)
		assert_eq(effects.fx_splash_count(), 0, "%s: no splash left" % skin_id)
		assert_true(not effects.is_processing(), "%s: the node stops processing when idle" % skin_id)
		# A run of merges: the same particles come back, the node count stays bounded.
		for merge: int in 10:
			effects.merge_splash(AT, 60.0)
			effects.advance_fx(p.lifetime * 0.3)
		var again: Array[Sprite2D] = effects.fx_particles()
		var reused: int = 0
		for sprite: Sprite2D in again:
			if first.has(sprite):
				reused += 1
		assert_true(reused > 0, "%s: particles are reused" % skin_id)
		var live: int = effects.fx_particles().size() + effects.fx_pool_size()
		assert_true(live <= Effects.POOL_SPLASHES * p.count + 4 * p.count, "%s: bounded node count (%d)" % [skin_id, live])
		effects.advance_fx(p.lifetime + 0.1)
		assert_eq(_visible_skinned(effects).size(), 0, "%s: all gone after the last lifetime" % skin_id)
		effects.queue_free()
	return true


func test_the_motion_runs_on_its_own_with_the_frames() -> bool:
	var effects: Effects = _effects("fx_tide_ribbons")
	var p: Effects.FxProfile = effects.effect_profile()
	effects.merge_splash(AT, 60.0)
	var start: Vector2 = effects.fx_particles()[0].position
	assert_true(effects.is_processing(), "processing while a splash is on screen")
	await step_physics(int(physics_hz() * p.lifetime * 0.4))
	assert_true(effects.fx_particles()[0].position.distance_to(start) > 1.0, "the particle moved with the frames")
	await step_physics(int(physics_hz() * (p.lifetime * 0.6 + 0.3)))
	assert_eq(_visible_skinned(effects).size(), 0, "gone after its lifetime")
	effects.queue_free()
	return true


func test_reduce_motion_shows_classics_fade_e6() -> bool:
	for skin_id: String in EFFECTS:
		var effects: Effects = _effects(skin_id)
		effects.reduce_motion = true
		effects.merge_burst(AT, 80.0)
		var classic: int = effects.classic_particles().size()
		effects.merge_splash(AT, 80.0)
		assert_eq(effects.fx_splash_count(), 0, "%s: the profile is not used (E6)" % skin_id)
		assert_eq(_visible_skinned(effects).size(), 0, "%s: no effect particle (E6)" % skin_id)
		var count: int = _balance().get_int("merge_particles")
		var shown: Array[Sprite2D] = effects.classic_particles()
		assert_eq(shown.size() - classic, count, "%s: Classic's %d bubbles" % [skin_id, count])
		for index: int in range(classic, shown.size()):
			var bubble: Sprite2D = shown[index]
			# SOU-250 (phase4-effects.md part 2, B10): fx_bubble.png drawn white 1.0 (BUBBLE_COLOUR 0.8 retired).
			assert_eq(bubble.modulate, Color(1, 1, 1, 1), "%s #%d: the Classic bubble" % [skin_id, index])
			assert_eq(bubble.texture, effects.bubble_texture(), "%s #%d: on fx_bubble" % [skin_id, index])
		effects.queue_free()
	return true


func test_classic_keeps_classics_numbers_e1() -> bool:
	var effects: Effects = _effects("fx_classic")
	assert_true(not effects.is_skinned(), "Classic equipped")
	assert_eq(effects.effect_profile(), null, "no profile")
	effects.merge_splash(AT, 60.0)
	assert_eq(effects.fx_splash_count(), 0, "Classic's ring, not a profile splash")
	# SOU-250 (phase4-effects.md part 2, B10): merge_particles bubbles plus one burst ring (13).
	assert_eq(effects.get_child_count(), _balance().get_int("merge_particles") + 1, "merge_particles bubbles and the burst ring")
	effects.queue_free()
	return true


func test_a_profile_that_fails_the_data_check_draws_classic() -> bool:
	var root: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SkinCatalog.PATH)) as Dictionary
	for entry: Variant in root["items"]:
		if (entry as Dictionary)["id"] == "fx_sparkle_burst":
			(entry as Dictionary)["fx"]["motion"] = "spiral_madness"
			(entry as Dictionary)["art"] = "res://assets/skins/fx/fx_sparkle_burst/"
	var path: String = unique_user_path("test_fx_motion_skins.json")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(root))
	file.close()
	var balance: Balance = _balance()
	var effects: Effects = Effects.new()
	tree().root.add_child(effects)
	effects.setup(balance, PoolLayout.new(balance, Vector2(1080.0, 1920.0)))
	effects.set_merge_effect("fx_sparkle_burst", SkinCatalog.load_from(path))
	assert_true(not effects.is_skinned(), "an unknown motion: Classic, no error")
	assert_eq(effects.merge_effect_id(), "fx_classic", "reported as Classic")
	effects.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true


# --- Limits (E2, E7) and reach --------------------------------------------------

func test_the_fx_limits_fail_the_data_check() -> bool:
	var balance: Balance = _balance()
	assert_eq(SkinCatalog.fx_profile_errors(_fx({}), balance), PackedStringArray(), "the Sparkle Burst profile passes")
	var cases: Dictionary = {
		"count 21": {"count": 21}, "count 0": {"count": 0}, "count 2.5": {"count": 2.5},
		"lifetime 1.3": {"lifetime_s": 1.3}, "lifetime 0": {"lifetime_s": 0},
		"size min 20": {"size_px": [20, 40]}, "size max 70": {"size_px": [30, 70]}, "size min above max": {"size_px": [50, 40]},
		"size not a pair": {"size_px": [40]}, "speed 0": {"speed": 0}, "unknown motion": {"motion": "zigzag"},
		"reach over 300 px": {"speed": 30, "lifetime_s": 1.2},
	}
	for label: String in cases:
		var errors: PackedStringArray = SkinCatalog.fx_profile_errors(_fx(cases[label]), balance)
		assert_true(not errors.is_empty(), "%s fails" % label)
	assert_true(not SkinCatalog.fx_profile_errors({}, balance).is_empty(), "no fx block fails")
	assert_true(not SkinCatalog.fx_profile_errors(null, balance).is_empty(), "a missing fx block fails")
	assert_true(SkinCatalog.fx_profile_errors(_fx({"motion": "zigzag"}), balance)[0].contains("zigzag"), "names the unknown motion")
	return true


func test_reach_is_measured_along_the_motion_path() -> bool:
	var ppu: float = Effects.reference_px_per_unit(_balance())
	assert_true(is_equal_approx(ppu, 10.0), "10 px per unit at 1080 px width")
	# m6-design.md 4.5 "Reach": the expected values of the four starting profiles.
	var expected: Dictionary = {"fx_sparkle_burst": 252.0, "fx_confetti_pop": 265.0, "fx_pearl_shimmer": 126.0, "fx_tide_ribbons": 140.0}
	var limit: float = _balance().get_float("skin_fx_reach_max_px")
	for skin_id: String in expected:
		var reach: float = _profile(skin_id).reach_px(ppu)
		assert_true(reach <= float(expected[skin_id]) + 1.0, "%s: reach %.1f at most the formula's %.0f" % [skin_id, reach, expected[skin_id]])
		assert_true(reach >= float(expected[skin_id]) - 15.0, "%s: reach %.1f close to %.0f" % [skin_id, reach, expected[skin_id]])
		assert_true(reach <= limit, "%s: within %d px" % [skin_id, int(limit)])
	return true


func test_the_shipped_catalogue_passes_and_e7_duplicates_fail() -> bool:
	var balance: Balance = _balance()
	assert_eq(SkinCatalog.load_default().data_errors(balance), PackedStringArray(), "the shipped skins.json passes")
	var root: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SkinCatalog.PATH)) as Dictionary
	for entry: Variant in root["items"]:
		var item: Dictionary = entry
		if item["id"] == "fx_confetti_pop":
			item["fx"]["motion"] = "burst_twinkle"
		if item["id"] == "fx_pearl_shimmer":
			item["fx"]["count"] = 14
			item["fx"]["lifetime_s"] = 0.9
		if item["id"] == "fx_tide_ribbons":
			item["fx"]["count"] = 30
		if item["id"] == "fx_classic":
			item["fx"] = {"motion": "rise_float"}
	var path: String = unique_user_path("test_fx_motion_e7.json")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(root))
	file.close()
	var errors: String = "\n".join(SkinCatalog.load_from(path).data_errors(balance))
	assert_true(errors.contains("fx_confetti_pop: motion 'burst_twinkle' is also fx_sparkle_burst's"), "a shared motion fails (E7): %s" % errors)
	assert_true(errors.contains("the same count and lifetime as"), "a shared count and lifetime fails (E7)")
	assert_true(errors.contains("fx_tide_ribbons: fx count 30"), "an out-of-limit count fails (E2)")
	assert_true(errors.contains("fx_classic: Classic has no fx block"), "Classic with an fx block fails (E1)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true


# --- The Board's strip tool -----------------------------------------------------

func test_the_strip_tool_renders_six_frames_of_every_effect() -> bool:
	_remove_dir(_out_dir)
	var strip: Variant = StripTool.Strip.new()
	var written: PackedStringArray = strip.render_all(_out_dir)
	assert_eq(strip.errors, PackedStringArray(), "no error")
	var ids: Array[String] = strip.effect_ids()
	assert_eq(ids.size(), 5, "Classic and the four effects")
	assert_eq(written.size(), ids.size() + 1, "a strip per effect and the sheet")
	var tile: int = StripTool.Strip.TILE
	var gap: int = StripTool.Strip.GAP
	var frames: int = StripTool.Strip.FRAMES
	assert_eq(frames, 6, "6 frames")
	for skin_id: String in ids:
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(_out_dir + "fx_strip_%s.png" % skin_id))
		assert_not_null(img, "%s: strip written" % skin_id)
		if img == null:
			continue
		assert_eq(img.get_size(), Vector2i(frames * (tile + gap) - gap, tile), "%s: 6 tiles in a row" % skin_id)
		# Frame 0 (the merge's frame) has particles drawn: some pixel is not the water.
		var drawn: int = 0
		for y: int in range(0, tile, 4):
			for x: int in range(0, tile, 4):
				if not img.get_pixel(x, y).is_equal_approx(StripTool.Strip.BACKGROUND):
					drawn += 1
		assert_true(drawn > 20, "%s: particles on the first frame (%d px)" % [skin_id, drawn])
	var sheet: Image = Image.load_from_file(ProjectSettings.globalize_path(_out_dir + "fx_strips.png"))
	assert_not_null(sheet, "the sheet is written")
	if sheet != null:
		assert_eq(sheet.get_height(), ids.size() * (tile + gap) - gap, "one row per effect")
	_remove_dir(_out_dir)
	return true
