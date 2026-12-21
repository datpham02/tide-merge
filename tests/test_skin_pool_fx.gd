extends TestCase
## M6-08 (m6-design.md 4.4, 4.5, P8): pool themes and merge effects in the
## game. AC-20: the equipped theme replaces the standard scene in the endless
## game only (its own water, far and mid, its swimmers, near placement and
## tint row over the shared art; the frame is the pool view's and never
## themed; Reduce Motion keeps the layers and stops the motion); a Climb level,
## an Event Map and the Daily challenge keep their tier scene. AC-21 (SOU-222
## rule of 4.5): the equipped merge effect draws the merge splash with its own
## textures, tints and motion profile (count, size, lifetime from its `fx`
## block; the first frame on Classic's ring, E5), every other effect stays
## Classic (E4), and Reduce Motion shows Classic (E6). The motions themselves
## are tested in test_fx_motion.gd.
## AC-13: the equipped ids are read at game and level start, never during a
## game. Uses its own files in `user://`, never the player's.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const THEMES: Array[String] = ["pt_twilight_reef", "pt_emerald_cove"]
const FX_ID: String = "fx_sparkle_burst"
const FX_SIZE: int = 64
const EPS: float = 0.001

var _progress_path: String = unique_user_path("test_skin_pool_fx_progress.cfg")
var _log_path: String = unique_user_path("test_skin_pool_fx_log.csv")
var _best_path: String = unique_user_path("test_skin_pool_fx_best.cfg")
var _catalog_path: String = unique_user_path("test_skin_pool_fx_skins.json")
var _art_dir: String = "user://test_skin_pool_fx_art_%d/" % OS.get_process_id()
var _real_economy: Economy = null


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	for file_path: String in [_log_path, _best_path, _catalog_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file_path))
	_remove_dir(_art_dir)


func _remove_dir(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for sub: String in DirAccess.get_directories_at(folder):
		_remove_dir(folder.path_join(sub))
	for file_name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(folder.path_join(file_name)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))


## A skins catalogue like the shipped one, with FX_ID's art in a `user://`
## folder of two 64 px PNGs (the shipped effect PNGs may not be in the build)
## and, when given, `tints` in place of its own.
func _fixture_catalog(tints: Array = []) -> String:
	var root: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SkinCatalog.PATH)) as Dictionary
	var folder: String = _art_dir + FX_ID + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for file_name: String in ["a_star.png", "b_twinkle.png"]:
		var image: Image = Image.create(FX_SIZE, FX_SIZE, false, Image.FORMAT_RGBA8)
		image.fill(Color(1, 1, 1, 0.88))
		image.save_png(folder + file_name)
	for entry: Variant in root["items"]:
		if (entry as Dictionary)["id"] == FX_ID:
			(entry as Dictionary)["art"] = folder
			if not tints.is_empty():
				(entry as Dictionary)["tints"] = tints
	var file: FileAccess = FileAccess.open(_catalog_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(root))
	file.close()
	return _catalog_path


## A fresh progress store on the fixture catalogue with `owned` bought and equipped.
func _store(owned: Array[String] = []) -> ProgressStore:
	var store: ProgressStore = ProgressStore.load_from(Balance.load_default(), _progress_path, ProgressStore.CATALOGUE_PATH, _fixture_catalog())
	store.starter_granted = true
	for skin_id: String in owned:
		store.set_skin_owned(skin_id, true)
		assert_true(store.equip_skin(skin_id), "%s equips" % skin_id)
	store.save()
	return store


func _boot(owned: Array[String] = []) -> Node2D:
	_remove_files()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	tree().root.add_child(game)
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	_real_economy = game.power_ups.economy
	game.power_ups.economy = Economy.new(_store(owned), Balance.load_default())
	await step_physics(1)
	return game


func _shut_down(game: Node2D) -> void:
	await step_physics(2)
	tree().paused = false
	game._set_lateral(0.0)
	if game.get_parent() != null:
		game.get_parent().remove_child(game)
	game.power_ups.new_game()
	game.power_ups.economy = _real_economy
	game.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


func _background(game: Node2D) -> PoolBackground:
	return game.get_node("%PoolBackground") as PoolBackground


func _effects(game: Node2D) -> Effects:
	return game.get_node("%Effects") as Effects


func _store_of(game: Node2D) -> ProgressStore:
	return (game.economy() as Economy).store


## A bare Effects node on a 1080 × 1920 layout, in the tree, motion on.
func _bare_effects() -> Effects:
	var balance: Balance = Balance.load_default()
	var effects: Effects = Effects.new()
	tree().root.add_child(effects)
	effects.setup(balance, PoolLayout.new(balance, Vector2(1080.0, 1920.0)))
	effects.reduce_motion = false
	return effects


## The particles on screen among the children from index `from` (an effect's
## hidden particles waiting for reuse are not on screen).
func _particles(effects: Effects, from: int) -> Array[Sprite2D]:
	var result: Array[Sprite2D] = []
	for index: int in range(from, effects.get_child_count()):
		var sprite: Sprite2D = effects.get_child(index) as Sprite2D
		if sprite != null and sprite.visible and not sprite.is_queued_for_deletion():
			result.append(sprite)
	return result


func _skinned_count(effects: Effects) -> int:
	var count: int = 0
	for child: Node in effects.get_children():
		if child.has_meta(Effects.META_SKIN_SPLASH) and (child as CanvasItem).visible and not child.is_queued_for_deletion():
			count += 1
	return count



# --- Pool themes: data (AC-20) ------------------------------------------------

func test_theme_scene_data_is_the_data_row_over_the_shared_art() -> bool:
	var catalog: SkinCatalog = SkinCatalog.load_default()
	var standard: Dictionary = PoolBackground.scene_data(PoolBackground.STANDARD)
	var swim_max: int = Balance.load_default().get_int("skin_swimmers_on_screen_max")
	for theme_id: String in THEMES:
		var scene: Dictionary = PoolBackground.theme_scene_data(theme_id, catalog)
		var row: Dictionary = catalog.item(theme_id)["scene"]
		assert_eq(str(scene.get("id", "")), theme_id, "%s: its own scene" % theme_id)
		assert_true(bool(scene.get("theme", false)), "%s: marked as a theme" % theme_id)
		assert_eq(str(scene["dir"]), catalog.art_path(theme_id), "%s: its own water, far and mid folder" % theme_id)
		for layer: String in PoolBackground.THEME_LAYERS:
			assert_true(ResourceLoader.exists(str(scene["dir"]) + layer), "%s: %s in the build" % [theme_id, layer])
		var near: Array = scene["near"]
		assert_eq(near.size(), (row["near"] as Array).size(), "%s: every near plant of the data" % theme_id)
		for index: int in near.size():
			var plant: Dictionary = (row["near"] as Array)[index]
			assert_eq(str(near[index][0]), str(plant["piece"]), "%s near %d: the shared plant" % [theme_id, index])
			assert_eq(float(near[index][1]), float(plant["x"]), "%s near %d: x" % [theme_id, index])
			assert_eq(float(near[index][2]), float(plant["scale"]), "%s near %d: scale" % [theme_id, index])
			assert_eq(bool(near[index][3]), bool(plant["flip"]), "%s near %d: flip" % [theme_id, index])
		var swimmers: Array = scene["swimmers"]
		assert_true(swimmers.size() >= 1 and swimmers.size() <= swim_max, "%s: 1 to %d swimmer kinds" % [theme_id, swim_max])
		for entry: Array in swimmers:
			assert_true((row["swimmers"] as Array).has(str(entry[0])), "%s: swimmer %s is of its set" % [theme_id, entry[0]])
			var depth: Array = []
			for standard_entry: Array in standard["swimmers"]:
				if str(standard_entry[0]) == str(entry[0]):
					depth = standard_entry
			assert_eq(entry, depth, "%s: %s at the standard depth and size" % [theme_id, entry[0]])
		var tint: Dictionary = row["tint"]
		assert_eq(scene["near_tint"], Color.html(str(tint["near"])), "%s: near tint" % theme_id)
		assert_eq(scene["sand_tint"], Color.html(str(tint["sand"])), "%s: sand tint" % theme_id)
		for part: Array in [["swim_tint", "swim_alpha", "swimmers"], ["ray_tint", "ray_alpha", "rays"], ["caustic_tint", "caustic_alpha", "caustics"]]:
			var pair: Array = tint[part[2]]
			assert_eq(scene[part[0]], Color.html(str(pair[0])), "%s: %s colour" % [theme_id, part[2]])
			assert_true(absf(float(scene[part[1]]) - float(pair[1])) < EPS, "%s: %s alpha" % [theme_id, part[2]])
		assert_true(float(scene["ray_alpha"]) <= float(standard["ray_alpha"]) + EPS, "%s: rays no brighter than the standard (P5)" % theme_id)
		assert_true(float(scene["caustic_alpha"]) <= 0.45 + EPS, "%s: caustics at most 0.45 (P5)" % theme_id)
	for not_a_theme: String in ["pt_classic", "fx_sparkle_burst", "cs_candy_shore", "pt_nothing"]:
		assert_true(PoolBackground.theme_scene_data(not_a_theme, catalog).is_empty(), "%s: no theme scene (standard)" % not_a_theme)
	assert_true(PoolBackground.theme_scene_data(THEMES[0], null).is_empty(), "no catalogue: standard")
	return true


func test_a_theme_without_its_art_shows_the_standard_scene() -> bool:
	_remove_files()
	var root: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SkinCatalog.PATH)) as Dictionary
	for entry: Variant in root["items"]:
		if (entry as Dictionary)["id"] == THEMES[0]:
			(entry as Dictionary)["art"] = _art_dir + "no_such_theme/"
	var file: FileAccess = FileAccess.open(_catalog_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(root))
	file.close()
	var catalog: SkinCatalog = SkinCatalog.load_from(_catalog_path)
	assert_true(PoolBackground.theme_scene_data(THEMES[0], catalog).is_empty(), "missing art: no theme scene")
	var bg: PoolBackground = (load("res://scenes/game/pool_background.tscn") as PackedScene).instantiate() as PoolBackground
	tree().root.add_child(bg)
	assert_true(not bg.show_theme(THEMES[0], catalog), "missing art: the theme is not shown")
	assert_eq(bg.scene_id(), "standard", "missing art: the standard scene, no error")
	assert_true(bg.show_theme(THEMES[1], catalog), "a theme with its art is shown")
	assert_eq(bg.scene_id(), THEMES[1], "the theme's scene")
	bg.set_tier(PoolBackground.STANDARD)
	assert_eq(bg.scene_id(), "standard", "set_tier(standard) puts the standard scene back")
	assert_true(not bg.is_theme(), "no theme after it")
	bg.queue_free()
	_remove_files()
	return true


# --- Pool themes in the game (AC-20, P8, AC-13) -------------------------------

func test_endless_shows_the_equipped_theme_and_levels_maps_daily_keep_their_tier() -> bool:
	var game: Node2D = await _boot([THEMES[0]])
	var bg: PoolBackground = _background(game)
	assert_eq(bg.scene_id(), "standard", "menu at boot: standard")
	game.prepare_game()
	game.begin_play()
	assert_eq(bg.scene_id(), THEMES[0], "endless game: the equipped theme")
	assert_true(bg.is_theme(), "a theme is shown")
	assert_eq(bg.tier(), PoolBackground.STANDARD, "in the standard scene's place")
	var view: PoolView = game.get_node("%PoolView") as PoolView
	assert_true(not view.draws_scene, "the pool view draws only the surface and the frame over it")
	assert_true(view.get_index() > bg.get_index(), "the frame is drawn above the theme, untinted")
	assert_eq(view.modulate, Color.WHITE, "the frame is never tinted")
	assert_true(game.prepare_level("3-1"), "level 3-1 starts")
	assert_eq(bg.scene_id(), "t3_tide_pools", "a Climb level: its tier scene, not the theme")
	assert_true(game.prepare_level("E-05"), "Event Map E-05 starts")
	assert_eq(bg.tier(), 7, "an Event Map: its band's tier")
	assert_true(not bg.is_theme(), "an Event Map: no theme")
	Daily.begin("2-3", Daily.today())
	assert_true(game.prepare_level("2-3"), "the Daily challenge's level starts")
	assert_eq(bg.scene_id(), "t2_sandbar", "the Daily challenge: its tier scene, not the theme")
	Daily.end()
	game.prepare_game()
	assert_eq(bg.scene_id(), THEMES[0], "endless after a level: the theme again")
	game._enter_menu()
	assert_eq(bg.scene_id(), "standard", "the menu keeps the standard scene")
	await _shut_down(game)
	return true


func test_the_theme_is_read_at_game_start_never_during_a_game() -> bool:
	var game: Node2D = await _boot([THEMES[0]])
	var bg: PoolBackground = _background(game)
	var store: ProgressStore = _store_of(game)
	game.prepare_game()
	game.begin_play()
	assert_eq(bg.scene_id(), THEMES[0], "the equipped theme at the start")
	store.set_skin_owned(THEMES[1], true)
	store.equip_skin(THEMES[1])
	store.save()
	await step_physics(5)
	assert_eq(bg.scene_id(), THEMES[0], "equipping another theme changes nothing during the game")
	game.prepare_game()
	assert_eq(bg.scene_id(), THEMES[1], "the next game reads the new theme")
	store.equip_skin("pt_classic")
	game.prepare_game()
	assert_eq(bg.scene_id(), "standard", "Classic equipped: the standard scene")
	await _shut_down(game)
	return true


func test_theme_tint_row_swimmers_and_near_placement_apply() -> bool:
	var game: Node2D = await _boot([THEMES[0]])
	var bg: PoolBackground = _background(game)
	game.prepare_game()
	game.begin_play()
	bg.reduce_motion = false
	var scene: Dictionary = PoolBackground.theme_scene_data(THEMES[0], SkinCatalog.load_default())
	var sand: Sprite2D = bg.get_node("Layers/Sand") as Sprite2D
	assert_eq(sand.modulate, scene["sand_tint"], "the shared sand takes the theme's tint")
	assert_eq(sand.texture.resource_path, PoolBackground.ART + "shared/sand.svg", "the sand is the shared art")
	var mid: Sprite2D = bg.get_node("Layers/Mid") as Sprite2D
	assert_eq(mid.texture.resource_path, str(scene["dir"]) + "mid.svg", "the theme's own mid layer")
	var rays: Node2D = bg.get_node("Layers/Rays") as Node2D
	assert_eq(Color(rays.modulate, 1.0), Color(scene["ray_tint"], 1.0), "the rays take the theme's tint")
	var caustics: Sprite2D = bg.get_node("Layers/Caustics") as Sprite2D
	var caustic_tint: Color = (caustics.material as ShaderMaterial).get_shader_parameter("tint")
	assert_eq(caustic_tint, scene["caustic_tint"], "the caustics take the theme's tint")
	var near: Array[Sprite2D] = bg.near_sprites()
	assert_eq(near.size(), (scene["near"] as Array).size(), "the theme's near placement")
	for index: int in near.size():
		var entry: Array = (scene["near"] as Array)[index]
		assert_true(is_equal_approx(near[index].position.x, float(entry[1])), "near %d at its x" % index)
		assert_true(near[index].texture.resource_path.ends_with("near/" + str(entry[0]) + ".svg"), "near %d is the shared plant" % index)
		assert_eq(near[index].flip_h, bool(entry[3]), "near %d flip" % index)
	bg.rng.seed = 208
	var kinds: Dictionary = {}
	for attempt: int in 6:
		bg.spawn_swimmer_now()
		var swimmer: Sprite2D = bg.swimmer()
		assert_not_null(swimmer, "a swimmer crosses the theme")
		kinds[swimmer.texture.resource_path.get_file().get_basename()] = true
		assert_eq(Color(swimmer.modulate, 1.0), Color(scene["swim_tint"], 1.0), "the swimmer takes the theme's tint")
		assert_true(swimmer.modulate.a <= float(scene["swim_alpha"]) + EPS, "the swimmer stays faint")
		bg._clear_swimmer()
	for kind: String in kinds:
		assert_true((SkinCatalog.load_default().item(THEMES[0])["scene"]["swimmers"] as Array).has(kind), "swimmer %s is of the theme's set" % kind)
	await _shut_down(game)
	return true


func test_reduce_motion_keeps_the_theme_and_stops_its_motion() -> bool:
	var game: Node2D = await _boot([THEMES[1]])
	var bg: PoolBackground = _background(game)
	game.prepare_game()
	game.begin_play()
	bg.reduce_motion = false
	bg.spawn_swimmer_now()
	assert_not_null(bg.swimmer(), "a swimmer with motion on")
	bg.reduce_motion = true
	assert_eq(bg.scene_id(), THEMES[1], "Reduce Motion: the theme's layers stay")
	assert_eq(bg.swimmer(), null, "no swimmer")
	assert_eq(bg.sway_amount(), 0.0, "no sway")
	for sprite: Sprite2D in bg.near_sprites():
		assert_eq(float((sprite.material as ShaderMaterial).get_shader_parameter("amount")), 0.0, "%s does not sway" % sprite.name)
	var clock: float = bg.clock()
	await step_physics(physics_hz())
	assert_eq(bg.clock(), clock, "no drift or scroll: the clock holds")
	var scene: Dictionary = PoolBackground.theme_scene_data(THEMES[1], SkinCatalog.load_default())
	assert_true(is_equal_approx(bg.ray_alpha_now(), float(scene["ray_alpha"])), "still rays at the theme's alpha")
	await _shut_down(game)
	return true


# --- Merge effects (AC-21, E1 to E6) ------------------------------------------

func test_merge_splash_draws_the_effects_own_profile() -> bool:
	_remove_files()
	var catalog: SkinCatalog = SkinCatalog.load_from(_fixture_catalog())
	var effects: Effects = _bare_effects()
	effects.set_merge_effect(FX_ID, catalog)
	assert_true(effects.is_skinned(), "the effect's textures and profile are loaded")
	assert_eq(effects.merge_effect_id(), FX_ID, "the equipped effect")
	assert_eq(effects.effect_textures().size(), 2, "its two textures")
	var profile: Effects.FxProfile = effects.effect_profile()
	var fx: Dictionary = catalog.fx_block(FX_ID)
	assert_eq(profile.count, int(fx["count"]), "the count of its fx block, not merge_particles (E1)")
	assert_true(is_equal_approx(profile.lifetime, float(fx["lifetime_s"])), "the lifetime of its fx block (E1)")
	var tints: PackedStringArray = catalog.tints(FX_ID)
	var balance: Balance = Balance.load_default()
	var small_x: float = balance.get_float("skin_fx_size_small_merge_x")
	# Every merge size's radius.
	for radius: float in [12.0, 30.0, 60.0, 120.0, 200.0, 260.0]:
		var at: Vector2 = Vector2(540.0, 900.0)
		effects.merge_splash(at, radius)
		var skinned: Array[Sprite2D] = effects.fx_particles()
		assert_eq(skinned.size(), profile.count, "r %d: the effect's count" % int(radius))
		for index: int in skinned.size():
			var sprite: Sprite2D = skinned[index]
			assert_true(sprite.has_meta(Effects.META_SKIN_SPLASH), "r %d #%d: tagged as the skin's splash" % [int(radius), index])
			assert_eq(sprite.texture, effects.effect_textures()[index % 2], "r %d #%d: texture i %% textures" % [int(radius), index])
			assert_eq(Color(sprite.modulate, 1.0), Color.html(tints[index % tints.size()]), "r %d #%d: tint i %% tints" % [int(radius), index])
			assert_true(sprite.modulate.a <= 1.0 and sprite.modulate.a >= 0.5, "r %d #%d: at least half alpha on the first frame (E5)" % [int(radius), index])
			var ring: Vector2 = at + Vector2.from_angle(TAU * float(index) / float(profile.count)) * radius
			assert_true(sprite.position.distance_to(ring) < 0.01, "r %d #%d: the first frame on Classic's ring (E5)" % [int(radius), index])
			var drawn: float = FX_SIZE * sprite.scale.x
			var expected: float = profile.size_of(index) * Effects.merge_size_factor(radius, small_x) * profile.scale_at(index, 0.0)
			assert_true(absf(drawn - expected) < 0.01, "r %d #%d: drawn %.2f px, the data's %.2f (E2, E3)" % [int(radius), index, drawn, expected])
		effects.advance_fx(profile.lifetime + 0.01)
	effects.merge_splash(Vector2(540.0, 900.0), 60.0)
	await step_physics(int(physics_hz() * profile.lifetime * 0.5))
	assert_true(_skinned_count(effects) > 0, "mid-lifetime: still on screen")
	await step_physics(int(physics_hz() * (profile.lifetime * 0.5 + 0.3)))
	assert_eq(_skinned_count(effects), 0, "gone after the effect's lifetime")
	effects.queue_free()
	_remove_files()
	return true


func test_never_skinned_effects_stay_classic() -> bool:
	_remove_files()
	var effects: Effects = _bare_effects()
	effects.set_merge_effect(FX_ID, SkinCatalog.load_from(_fixture_catalog()))
	assert_true(effects.is_skinned(), "an effect is equipped")
	var at: Vector2 = Vector2(540.0, 900.0)
	effects.merge_burst(at, 60.0)
	effects.swap_burst(at, 60.0)
	effects.sink_bubble(at, 60.0)
	effects.golden_pop(at, 60.0)
	effects.bubble_ring(at, 60.0, 6)
	assert_eq(_skinned_count(effects), 0, "the jellyfish / whale clear / wave / Pop / revive ring, swap burst, sink bubble and golden pop are Classic (E4)")
	# SOU-250 (phase4-effects.md part 2): every non-skinned burst is on fx_bubble.png.
	for sprite: Sprite2D in _particles(effects, 0):
		assert_eq(sprite.texture, effects.bubble_texture(), "%s: the Classic bubble" % sprite.name)
	var label: Label = effects.score_pop(at, 40, true)
	assert_eq(label.text, "+40 " + Effects.BLOOM_MARK, "the score pop is not skinned")
	# SOU-250 (B12): the full-screen wave_sweep is retired; the whale's splash, sparkles and caption stay Classic.
	effects.whale_splash(at, 200.0)
	effects.rising_sparkles(40.0, 1040.0, 1840.0, 380.0, 1.2, Effects.GOLD_LIGHT)
	effects.whale_caption(at, 570, 1.2)
	assert_eq(_skinned_count(effects), 0, "nothing else is skinned")
	effects.queue_free()
	_remove_files()
	return true


func test_reduce_motion_shows_the_classic_splash() -> bool:
	_remove_files()
	var effects: Effects = _bare_effects()
	effects.set_merge_effect(FX_ID, SkinCatalog.load_from(_fixture_catalog()))
	effects.reduce_motion = true
	var at: Vector2 = Vector2(540.0, 900.0)
	effects.merge_burst(at, 80.0)
	# SOU-250 (part 1.1): Classic's bubbles are pooled, so they are read from the Effects node's own list.
	var classic: Array[Sprite2D] = effects.classic_particles()
	var first: int = classic.size()
	effects.merge_splash(at, 80.0)
	var shown: Array[Sprite2D] = effects.classic_particles().slice(first)
	assert_eq(shown.size(), classic.size(), "Reduce Motion: Classic's count")
	assert_eq(_skinned_count(effects), 0, "Reduce Motion: no skinned particle (E6)")
	for index: int in mini(shown.size(), classic.size()):
		# SOU-250 (part 2, B10): fx_bubble.png, drawn white 1.0 (BUBBLE_COLOUR 0.8 retired).
		assert_eq(shown[index].texture, effects.bubble_texture(), "#%d: the Classic bubble" % index)
		assert_eq(shown[index].modulate, Color(1, 1, 1, 1), "#%d: the Classic colour" % index)
		assert_true(shown[index].scale.is_equal_approx(classic[index].scale), "#%d: the Classic size" % index)
	effects.queue_free()
	_remove_files()
	return true


func test_classic_missing_art_and_forbidden_tints_fall_back() -> bool:
	_remove_files()
	var effects: Effects = _bare_effects()
	var shipped: SkinCatalog = SkinCatalog.load_default()
	for skin_id: String in ["fx_classic", "fx_nothing", "pt_twilight_reef", "cs_candy_shore"]:
		effects.set_merge_effect(skin_id, shipped)
		assert_true(not effects.is_skinned(), "%s: Classic" % skin_id)
		assert_eq(effects.merge_effect_id(), "fx_classic", "%s: reported as Classic" % skin_id)
	for skin_id: String in ["fx_sparkle_burst", "fx_confetti_pop", "fx_pearl_shimmer", "fx_tide_ribbons"]:
		effects.set_merge_effect(skin_id, shipped)
		if shipped.has_art(skin_id):
			assert_true(effects.is_skinned(), "%s: its art is in the build and is used" % skin_id)
			assert_eq(effects.merge_effect_id(), skin_id, "%s: equipped" % skin_id)
		else:
			assert_true(not effects.is_skinned(), "%s: art not in the build, Classic with no error" % skin_id)
			assert_eq(effects.merge_effect_id(), "fx_classic", "%s: falls back to Classic" % skin_id)
		var at: Vector2 = Vector2(540.0, 900.0)
		var first: int = effects.get_child_count()
		effects.merge_splash(at, 60.0)
		if effects.is_skinned():
			assert_eq(effects.fx_particles().size(), int(shipped.fx_block(skin_id)["count"]), "%s: its own splash is drawn" % skin_id)
			effects.advance_fx(effects.effect_profile().lifetime + 0.01)
		else:
			assert_eq(_particles(effects, first).size(), Balance.load_default().get_int("merge_particles"), "%s: Classic's splash is drawn" % skin_id)
	effects.set_merge_effect(FX_ID, SkinCatalog.load_from(_fixture_catalog(["#FF5C5C", "#FFFFFF"])))
	assert_eq(effects.effect_tints().size(), 1, "the limit-line red is never a tint (E4)")
	assert_eq(effects.effect_tints()[0], Color.WHITE, "the other tint stays")
	effects.queue_free()
	_remove_files()
	return true


func test_the_effect_is_read_at_game_and_level_start_never_during_a_game() -> bool:
	var game: Node2D = await _boot([FX_ID])
	var effects: Effects = _effects(game)
	var store: ProgressStore = _store_of(game)
	game.prepare_game()
	game.begin_play()
	assert_eq(effects.merge_effect_id(), FX_ID, "the equipped effect at the start")
	assert_true(effects.is_skinned(), "its textures")
	store.equip_skin("fx_classic")
	store.save()
	await step_physics(5)
	assert_eq(effects.merge_effect_id(), FX_ID, "unequipping changes nothing during the game")
	assert_true(game.prepare_level("1-1"), "level 1-1 starts")
	assert_eq(effects.merge_effect_id(), "fx_classic", "the level start reads Classic")
	assert_true(not effects.is_skinned(), "Classic splash")
	store.equip_skin(FX_ID)
	game.prepare_game()
	assert_true(effects.is_skinned(), "the next game reads the effect again")
	await _shut_down(game)
	return true


func test_the_pop_power_up_stays_classic_in_play() -> bool:
	var game: Node2D = await _boot([FX_ID])
	var effects: Effects = _effects(game)
	game.prepare_game()
	game.begin_play()
	effects.reduce_motion = false
	assert_true(effects.is_skinned(), "an effect is equipped")
	var layout: PoolLayout = game.layout
	var at: Vector2 = Vector2(layout.centre_x, layout.floor_y - 200.0)
	var piece: Piece = game._create_pool_piece(3, at, Vector2.ZERO)
	game._pop_piece_by_power_up(piece)
	assert_eq(_skinned_count(effects), 0, "the Pop power-up's ring stays Classic (E4)")
	await _shut_down(game)
	return true


## The skin check tool run on its own (`godot --headless --script
## res://tools/check_skin.gd`) has no autoloads; pool_background.gd and
## effects.gd, which it loads, must still compile there (no bare `GameEvents`).
## Runs it as a child process and reads its report.
func test_the_standalone_skin_check_tool_still_compiles_and_passes() -> bool:
	var output: Array = []
	var args: PackedStringArray = ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tools/check_skin.gd"]
	var code: int = OS.execute(OS.get_executable_path(), args, output, true)
	var text: String = "\n".join(output)
	assert_true(not text.contains("Compile Error"), "no compile error in the standalone tool")
	assert_true(not text.contains("Identifier not found"), "no missing identifier (an autoload) in the standalone tool")
	var summary: RegExMatch = RegEx.create_from_string("check_skin: (\\d+) PASS, (\\d+) FAIL, (\\d+) SKIP").search(text)
	assert_not_null(summary, "the tool prints its report")
	if summary != null:
		assert_true(int(summary.get_string(1)) >= 45, "at least 45 checks pass (got %s)" % summary.get_string(1))
		assert_eq(int(summary.get_string(2)), 0, "no check fails")
	assert_eq(code, 0, "the tool exits 0")
	if code != 0 or summary == null:
		print(text.right(4000))
	return true


func test_a_player_merge_in_play_shows_the_equipped_splash() -> bool:
	var game: Node2D = await _boot([FX_ID])
	var effects: Effects = _effects(game)
	game.prepare_game()
	game.begin_play()
	effects.reduce_motion = false
	assert_true(effects.is_skinned(), "an effect is equipped")
	var layout: PoolLayout = game.layout
	var a: Piece = game._create_pool_piece(2, Vector2(layout.units_to_x(15.0), layout.floor_y - 100.0), Vector2.ZERO)
	var b: Piece = game._create_pool_piece(2, Vector2(layout.units_to_x(85.0), layout.floor_y - 100.0), Vector2.ZERO)
	game._complete_merge(a, b, 3)
	assert_eq(_skinned_count(effects), effects.effect_profile().count, "the merge draws the equipped splash, its own count")
	await _shut_down(game)
	return true
