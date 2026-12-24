extends TestCase
## SOU-194 living pool background: the scene per mode and tier (endless and
## menu standard, a level its tier, an Event Map its band's tier), the
## layer order (behind the pool drawing and the pieces), Reduce Motion (no
## sway, no swimmers, still light) and Pause (every motion stops). Every wait
## is bounded.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const EPS: float = 0.0001

var _progress_path: String = "user://test_pool_bg_progress_%d.cfg" % OS.get_process_id()
var _log_path: String = "user://test_pool_bg_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_pool_bg_best_%d.cfg" % OS.get_process_id()
var _real_economy: Economy = null


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	for path: String in [_log_path, _best_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _economy() -> Economy:
	_remove_files()
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
	store.starter_granted = true
	store.save()
	return Economy.new(store, balance)


func _boot() -> Node2D:
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	tree().root.add_child(game)
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	_real_economy = game.power_ups.economy
	game.power_ups.economy = _economy()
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


## A running endless game with the background's motion on (headless runs can
## read the system Reduce Motion as on).
func _endless(game: Node2D) -> PoolBackground:
	game.prepare_game()
	game.begin_play()
	var bg: PoolBackground = _background(game)
	bg.reduce_motion = false
	return bg


# --- Scene per mode and tier -------------------------------------------------

func test_tier_for_maps_levels_maps_and_the_rest() -> bool:
	for tier: int in range(1, 9):
		assert_eq(PoolBackground.tier_for(false, tier, 0), tier, "level of tier %d" % tier)
	assert_eq(PoolBackground.tier_for(false, 0, 0), PoolBackground.STANDARD, "no tier: standard")
	assert_eq(PoolBackground.tier_for(false, 9, 0), PoolBackground.STANDARD, "unknown tier: standard")
	assert_eq(PoolBackground.tier_for(true, 0, 1), 4, "band 1 (tiers 3-4): Open Water")
	assert_eq(PoolBackground.tier_for(true, 0, 2), 7, "band 2 (tiers 6-7): Storm Shelf")
	assert_eq(PoolBackground.tier_for(true, 0, 3), 8, "band 3 (tiers 7-8): Abyss Gate")
	assert_eq(PoolBackground.tier_for(true, 0, 7), PoolBackground.STANDARD, "unknown band: standard")
	return true


## SOU-260: every scene (standard, 8 tiers, 2 themes) has its painted picture and only plants whose art exists;
## the corals left the placements (they are painted).
func test_every_scene_has_its_picture_and_only_existing_plants() -> bool:
	var catalog: SkinCatalog = SkinCatalog.load_default()
	var scenes: Array[Dictionary] = []
	for tier: int in range(0, 9):
		scenes.append(PoolBackground.scene_data(tier))
	for theme: String in ["pt_twilight_reef", "pt_emerald_cove"]:
		var themed: Dictionary = PoolBackground.theme_scene_data(theme, catalog)
		assert_true(not themed.is_empty(), "%s has its picture" % theme)
		assert_eq(themed["near"].size(), ((catalog.item(theme)["scene"] as Dictionary)["near"] as Array).size(),
			"%s keeps every placed plant" % theme)
		scenes.append(themed)
	assert_eq(scenes.size(), 11, "11 scenes")
	for scene: Dictionary in scenes:
		var picture: String = PoolBackground.picture_path(scene)
		assert_true(ResourceLoader.exists(picture), "%s picture %s" % [scene["id"], picture])
		var texture: Texture2D = load(picture) as Texture2D
		assert_eq(texture.get_width() * 3, texture.get_height() * 2, "%s picture is 2:3" % scene["id"])
		for entry: Array in scene["near"]:
			assert_true(PoolBackground.NEAR_SWAY.has(str(entry[0])), "%s near %s is a painted plant" % [scene["id"], entry[0]])
			assert_true(ResourceLoader.exists(PoolBackground.ART + PoolBackground.near_path(str(entry[0]))), "%s near %s" % [scene["id"], entry[0]])
			var x: float = float(entry[1])
			assert_true(x < 260.0 or x > 740.0, "%s near %s stays in the side bands" % [scene["id"], entry[0]])
	for piece: String in ["coral_fan", "coral_branch", "tube_sponge"]:
		assert_true(not ResourceLoader.exists(PoolBackground.ART + PoolBackground.near_path(piece)), "%s art is gone" % piece)
	for tier: int in range(0, 9):
		var scene: Dictionary = PoolBackground.scene_data(tier)
		assert_true(not (scene["swimmers"] as Array).is_empty(), "%s has swimmers" % scene["id"])
		for entry: Array in scene["swimmers"]:
			assert_true(ResourceLoader.exists(PoolBackground.ART + "swimmers/" + str(entry[0]) + ".svg"), "%s swimmer %s" % [scene["id"], entry[0]])
	assert_eq(str(PoolBackground.scene_data(0)["id"]), "standard", "tier 0 is the standard scene")
	assert_eq(str(PoolBackground.scene_data(8)["id"]), "t8_abyss_gate", "tier 8 is Abyss Gate")
	return true


func test_endless_levels_maps_and_menu_use_their_scene() -> bool:
	var game: Node2D = await _boot()
	var bg: PoolBackground = _background(game)
	assert_eq(bg.scene_id(), "standard", "menu at boot: standard")
	game.prepare_game()
	game.begin_play()
	assert_eq(bg.scene_id(), "standard", "endless game: standard")
	var names: Array[String] = ["", "t1_shallows", "t2_sandbar", "t3_tide_pools", "t4_open_water", "t5_kelp_reef",
		"t6_the_deep", "t7_storm_shelf", "t8_abyss_gate"]
	for tier: int in range(1, 9):
		assert_true(game.prepare_level("%d-1" % tier), "level %d-1 starts" % tier)
		assert_eq(bg.tier(), tier, "level %d-1 tier" % tier)
		assert_eq(bg.scene_id(), names[tier], "level %d-1 scene" % tier)
	var maps: Dictionary = {"E-01": 4, "E-05": 7, "E-12": 8}
	for map_id: String in maps:
		assert_true(game.prepare_level(map_id), "%s starts" % map_id)
		assert_eq(bg.tier(), int(maps[map_id]), "%s uses its band's tier" % map_id)
	game.prepare_game()
	assert_eq(bg.scene_id(), "standard", "endless after a level: standard")
	assert_true(game.prepare_level("6-2"), "level 6-2 starts")
	game._enter_menu()
	assert_eq(bg.scene_id(), "standard", "menu after a level: standard")
	await _shut_down(game)
	return true


func test_background_sits_behind_the_pool_and_pieces() -> bool:
	var game: Node2D = await _boot()
	var bg: PoolBackground = _background(game)
	var world: Node2D = game.get_node("%World") as Node2D
	assert_eq(bg.get_parent(), world, "the background is in the world")
	assert_eq(bg.get_index(), 0, "the background is drawn first")
	assert_true(bg.get_index() < (game.get_node("%PoolView") as Node).get_index(), "behind the pool drawing")
	assert_true(bg.get_index() < (game.get_node("%Pieces") as Node).get_index(), "behind the pieces")
	var layout: PoolLayout = game.layout
	var layers: Node2D = bg.get_node("Layers") as Node2D
	assert_true(layers.position.is_equal_approx(Vector2(layout.left_x, layout.wall_top_y)), "layers on the water")
	assert_true(is_equal_approx(layers.scale.x * PoolBackground.POOL_W, layout.right_x - layout.left_x), "layers span the water")
	await _shut_down(game)
	return true


func test_pool_view_leaves_the_scene_to_the_background_and_shares_the_tilt() -> bool:
	var bare: PoolView = PoolView.new()
	assert_true(bare.draws_scene, "a bare PoolView still draws its own water")
	bare.free()
	var game: Node2D = await _boot()
	var bg: PoolBackground = _background(game)
	var view: PoolView = game.get_node("%PoolView") as PoolView
	assert_true(not view.draws_scene, "in the game the old water, rays, fish and floor are off")
	assert_true(bg.surface_source.is_valid(), "the background reads the pool's surface")
	view.set_tilt(0.0)
	assert_true(bg._surface().is_equal_approx(Vector2.ZERO), "level surface")
	view.set_tilt(1.0)
	var degrees: float = view.surface_angle_deg()
	assert_true(degrees > 0.0, "the surface tilts")
	var rise: float = tan(deg_to_rad(degrees)) * PoolBackground.POOL_W * 0.5
	assert_true(bg._surface().is_equal_approx(Vector2(rise, -rise)), "the background water follows the tilted surface")
	view.set_tilt(0.0)
	await _shut_down(game)
	return true


# --- Motion ------------------------------------------------------------------

func test_swimmers_cross_inside_the_water_one_at_a_time() -> bool:
	var game: Node2D = await _boot()
	var bg: PoolBackground = _endless(game)
	bg.rng.seed = 194
	assert_eq(bg.swimmer(), null, "no swimmer at the start (a 6-15 s gap first)")
	bg.spawn_swimmer_now()
	var swimmer: Sprite2D = bg.swimmer()
	assert_not_null(swimmer, "a swimmer starts")
	var start_x: float = swimmer.position.x
	await step_physics(physics_hz())
	assert_true(not is_equal_approx(swimmer.position.x, start_x), "it moves")
	var half: float = swimmer.texture.get_width() * swimmer.scale.x * 0.5
	assert_true(swimmer.position.x - half >= 0.0 and swimmer.position.x + half <= PoolBackground.POOL_W, "inside the walls")
	assert_true(swimmer.position.y >= PoolBackground.SWIM_TOP - 20.0 and swimmer.position.y <= PoolBackground.SWIM_BOTTOM + 20.0, "clear of the HUD and the floor")
	assert_true(swimmer.modulate.a <= float(PoolBackground.scene_data(0)["swim_alpha"]) + EPS, "faint")
	bg.spawn_swimmer_now()
	assert_eq(bg.swimmer(), swimmer, "one at a time")
	await _shut_down(game)
	return true


func test_reduce_motion_stops_sway_swimmers_and_light() -> bool:
	var game: Node2D = await _boot()
	var bg: PoolBackground = _endless(game)
	bg.spawn_swimmer_now()
	assert_not_null(bg.swimmer(), "a swimmer with motion on")
	bg.reduce_motion = true
	assert_eq(bg.swimmer(), null, "Reduce Motion removes the swimmer")
	bg.spawn_swimmer_now()
	assert_eq(bg.swimmer(), null, "and no swimmer starts")
	assert_eq(bg.sway_amount(), 0.0, "no sway")
	for sprite: Sprite2D in bg.near_sprites():
		var material: ShaderMaterial = sprite.material as ShaderMaterial
		assert_eq(float(material.get_shader_parameter("amount")), 0.0, "%s does not sway" % sprite.name)
	var clock: float = bg.clock()
	var rays: float = bg.ray_alpha_now()
	await step_physics(physics_hz())
	assert_eq(bg.clock(), clock, "the clock holds")
	assert_eq(bg.ray_alpha_now(), rays, "the rays hold")
	assert_true(is_equal_approx(rays, float(PoolBackground.scene_data(0)["ray_alpha"])), "rays at the scene's alpha")
	assert_eq(bg.swimmer(), null, "still no swimmer after a second")
	bg.reduce_motion = false
	assert_eq(bg.sway_amount(), 1.0, "sway back with motion on")
	await step_physics(physics_hz() / 2)
	assert_true(bg.clock() > clock, "the clock runs again")
	await _shut_down(game)
	return true


func test_pause_freezes_every_motion() -> bool:
	var game: Node2D = await _boot()
	var bg: PoolBackground = _endless(game)
	bg.spawn_swimmer_now()
	await step_physics(physics_hz() / 2)
	assert_true(bg.clock() > 0.0, "the clock runs in play")
	game._set_paused(true)
	assert_true(tree().paused, "paused")
	var clock: float = bg.clock()
	var swimmer: Sprite2D = bg.swimmer()
	var at: Vector2 = swimmer.position
	var rays: float = bg.ray_alpha_now()
	await step_physics(physics_hz())
	assert_eq(bg.clock(), clock, "the clock stops with Pause")
	assert_eq(swimmer.position, at, "the swimmer stops")
	assert_eq(bg.ray_alpha_now(), rays, "the light stops")
	for sprite: Sprite2D in bg.near_sprites():
		assert_eq(float((sprite.material as ShaderMaterial).get_shader_parameter("t")), clock, "%s holds its sway" % sprite.name)
	game._set_paused(false)
	await step_physics(physics_hz() / 2)
	assert_true(bg.clock() > clock, "it runs again after Resume")
	await _shut_down(game)
	return true


func test_near_pieces_sway_out_of_phase_and_tints_apply() -> bool:
	var game: Node2D = await _boot()
	var bg: PoolBackground = _endless(game)
	var phases: Array[float] = []
	for sprite: Sprite2D in bg.near_sprites():
		phases.append(float((sprite.material as ShaderMaterial).get_shader_parameter("phase")))
	assert_eq(phases.size(), (PoolBackground.scene_data(0)["near"] as Array).size(), "the standard scene's near pieces")
	var distinct: Dictionary = {}
	for phase: float in phases:
		distinct[snappedf(phase, 0.001)] = true
	assert_eq(distinct.size(), phases.size(), "every near piece has its own phase")
	assert_true(game.prepare_level("6-1"), "The Deep")
	var glows: int = 0
	for sprite: Sprite2D in bg.near_sprites():
		if sprite.has_meta("glow"):
			glows += 1
			assert_eq(sprite.modulate, Color.WHITE, "the anemone is never tinted")
		else:
			assert_eq(sprite.modulate, PoolBackground.scene_data(6)["near_tint"], "%s tinted for The Deep" % sprite.name)
			assert_true(sprite.modulate.v < 0.9, "%s lowered to The Deep's light" % sprite.name)
	assert_eq(glows, 2, "two glow anemones in The Deep")
	await _shut_down(game)
	return true


## A bare background in the tree, motion on.
func _bare_background() -> PoolBackground:
	var bg: PoolBackground = (load("res://scenes/game/pool_background.tscn") as PackedScene).instantiate() as PoolBackground
	tree().root.add_child(bg)
	bg.reduce_motion = false
	return bg


## SOU-260, P9: only the shown scene's picture is held; after a switch the one before it is released.
func test_one_scene_picture_in_memory_after_a_switch() -> bool:
	var bg: PoolBackground = _bare_background()
	var standard: String = PoolBackground.picture_path(PoolBackground.scene_data(0))
	var shallows: String = PoolBackground.picture_path(PoolBackground.scene_data(1))
	assert_eq(bg.picture().resource_path, standard, "the standard picture at the start")
	bg.set_tier(1)
	await tree().process_frame
	await tree().process_frame
	assert_eq(bg.picture().resource_path, shallows, "the Shallows picture after the switch")
	for value: Variant in bg._textures.values():
		var texture: Texture2D = value as Texture2D
		assert_true(texture == null or not texture.resource_path.ends_with(PoolBackground.PICTURE), "no picture in the shared cache")
	assert_true(not ResourceLoader.has_cached(standard), "the standard picture is released")
	assert_true(ResourceLoader.has_cached(shallows), "the Shallows picture is loaded")
	var started: int = Time.get_ticks_usec()
	bg.set_tier(8)
	print("scene switch (standard art cache warm, picture cold): %.1f ms" % ((Time.get_ticks_usec() - started) / 1000.0))
	await tree().process_frame
	assert_true(not ResourceLoader.has_cached(shallows), "the Shallows picture is released in turn")
	bg.queue_free()
	await tree().process_frame
	return true


## SOU-260: every near piece of every scene sways (a lean and a ripple), except under Reduce Motion.
func test_every_near_piece_sways_except_under_reduce_motion() -> bool:
	var bg: PoolBackground = _bare_background()
	for tier: int in range(0, 9):
		bg.set_tier(tier)
		bg.reduce_motion = false
		assert_eq(bg.near_sprites().size(), (PoolBackground.scene_data(tier)["near"] as Array).size(), "tier %d: every plant" % tier)
		for sprite: Sprite2D in bg.near_sprites():
			var material: ShaderMaterial = sprite.material as ShaderMaterial
			assert_true(float(material.get_shader_parameter("lean_px")) > 0.0, "tier %d %s leans" % [tier, sprite.name])
			assert_true(float(material.get_shader_parameter("ripple_uv")) > 0.0, "tier %d %s ripples" % [tier, sprite.name])
			assert_eq(float(material.get_shader_parameter("amount")), 1.0, "tier %d %s sways" % [tier, sprite.name])
			assert_true(is_equal_approx(sprite.offset.y, -float(sprite.texture.get_height())), "%s base at the bottom" % sprite.name)
			assert_true(is_equal_approx(sprite.offset.x, -float(sprite.texture.get_width()) * 0.5), "%s base at the centre" % sprite.name)
		bg.reduce_motion = true
		for sprite: Sprite2D in bg.near_sprites():
			assert_eq(float((sprite.material as ShaderMaterial).get_shader_parameter("amount")), 0.0, "tier %d %s still" % [tier, sprite.name])
	bg.queue_free()
	await tree().process_frame
	return true
