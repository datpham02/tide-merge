extends TestCase
## M6-08b (m6-design.md 4.2, 7.2, AC-18): the game's pieces draw the equipped
## creature set. With `cs_candy_shore` equipped the pool pieces, the waiting
## piece and the Next preview draw the Candy Shore `base` and eye layers
## together (SOU-258); the bubbles stay Classic's, and the collider of every
## size is the same in every set. The set applies in every mode (endless, a Climb
## level, an Event Map, the Daily challenge; P8 is about pool themes only) and
## is read at game and level start, never during a game (AC-13). Classic
## equipped draws Classic. The HUD of main.tscn draws the set in the Next
## porthole and the Make goal pill. Uses its own files in `user://`, never the player's.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const HUD_SCENE: String = "res://scenes/ui/hud/hud.tscn"
const SET_ID: String = "cs_candy_shore"
const OTHER_SET_ID: String = "cs_neon_reef"
const CLASSIC_DIR: String = "res://assets/creatures/"
const SET_DIR: String = "res://assets/skins/cs_candy_shore/"
const OTHER_SET_DIR: String = "res://assets/skins/cs_neon_reef/"

var _progress_path: String = unique_user_path("test_skin_creatures_progress.cfg")
var _log_path: String = unique_user_path("test_skin_creatures_log.csv")
var _best_path: String = unique_user_path("test_skin_creatures_best.cfg")
var _real_economy: Economy = null


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	for file_path: String in [_log_path, _best_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file_path))


## A fresh progress store with `owned` bought and equipped, in that order.
func _store(owned: Array[String]) -> ProgressStore:
	var store: ProgressStore = ProgressStore.load_from(Balance.load_default(), _progress_path)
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
	Daily.end()
	game._set_lateral(0.0)
	if game.get_parent() != null:
		game.get_parent().remove_child(game)
	game.power_ups.new_game()
	game.power_ups.economy = _real_economy
	game.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


func _store_of(game: Node2D) -> ProgressStore:
	return (game.economy() as Economy).store


func _path_of(sprite: Sprite2D) -> String:
	if sprite == null or sprite.texture == null:
		return ""
	return sprite.texture.resource_path


## True when `visual` draws its `base` and both eye layers from `base_dir` (SOU-258:
## a set's eyes come with its base) and the bubbles from Classic's folder.
func _draws(visual: PieceVisual, base_dir: String, what: String) -> void:
	assert_true(visual != null, "%s: has a visual" % what)
	if visual == null:
		return
	for layer: Sprite2D in [visual._base, visual._eyes_open, visual._eyes_closed]:
		assert_true(_path_of(layer).begins_with(base_dir),
				"%s: %s from %s (got %s)" % [what, layer.name, base_dir, _path_of(layer)])
	for layer: Sprite2D in [visual._bubble_back, visual._bubble_front]:
		assert_true(_path_of(layer).begins_with(CLASSIC_DIR),
				"%s: %s is Classic's (got %s)" % [what, layer.name, _path_of(layer)])


## The waiting piece, the Next preview and a new pool piece all draw from `base_dir`.
func _all_draw(game: Node2D, base_dir: String, what: String) -> void:
	var held: Piece = game._held as Piece
	assert_true(held != null and not held.is_special(), "%s: a creature is waiting" % what)
	if held != null and not held.is_special():
		_draws(held.visual, base_dir, "%s, waiting piece" % what)
	var hud: Node = game.get_node("%HUD")
	_draws(hud._preview as PieceVisual, base_dir, "%s, Next preview" % what)
	var layout: PoolLayout = game.layout
	var pool_piece: Piece = game._create_pool_piece(3, Vector2(layout.units_to_x(50.0), layout.floor_y - 100.0), Vector2.ZERO)
	_draws(pool_piece.visual, base_dir, "%s, pool piece" % what)


# --- Tests -------------------------------------------------------------------

func test_the_set_art_is_in_the_build() -> bool:
	var textures: CreatureTextures = CreatureTextures.for_set(SET_ID)
	assert_eq(textures.set_id, SET_ID, "Candy Shore is a creature set of the catalogue")
	assert_true(textures.uses_set_file("crab"), "the crab's Candy Shore base is in the build")
	return true


func test_endless_pieces_draw_the_equipped_set() -> bool:
	var game: Node2D = await _boot([SET_ID])
	game.prepare_game()
	game.begin_play()
	assert_eq((game.textures as CreatureTextures).set_id, SET_ID, "the game reads the equipped set")
	_all_draw(game, SET_DIR, "endless")
	# A dropped waiting piece keeps its set in the pool.
	var held: Piece = game._held as Piece
	game._drop_held(game.layout.centre_x)
	await step_physics(2)
	if held != null and not held.is_special():
		_draws(held.visual, SET_DIR, "endless, dropped piece")
	await _shut_down(game)
	return true


## The HUD of main.tscn (`HudScreen`), bound to the game as main.gd binds it.
func _screen_hud(game: Node2D) -> HudScreen:
	var hud: HudScreen = (load(HUD_SCENE) as PackedScene).instantiate() as HudScreen
	tree().root.add_child(hud)
	await tree().process_frame
	hud.bind_game(game)
	return hud


func _free_screen_hud(hud: HudScreen) -> void:
	hud.bind_game(null)
	if hud.get_parent() != null:
		hud.get_parent().remove_child(hud)
	hud.free()


func _porthole(hud: HudScreen) -> PieceVisual:
	return hud._next_view._visual


func test_the_screen_huds_next_porthole_and_goal_pill_draw_the_equipped_set() -> bool:
	var game: Node2D = await _boot([SET_ID])
	var hud: HudScreen = await _screen_hud(game)
	game.prepare_game()
	game.begin_play()
	await step_physics(1)
	_draws(_porthole(hud), SET_DIR, "endless, Next porthole")
	assert_true(game.prepare_level("1-1"), "level 1-1 starts")
	game.begin_play()
	await step_physics(1)
	_draws(_porthole(hud), SET_DIR, "level 1-1, Next porthole")
	assert_eq(hud.goal_creature_size(), 4, "1-1 is Make the Clownfish")
	_draws(hud._goal_creature._visual, SET_DIR, "level 1-1, goal pill")
	# Classic equipped: the next start draws Classic again, pill included.
	_store_of(game).equip_skin("cs_classic")
	assert_true(game.prepare_level("1-1"), "level 1-1 starts again")
	game.begin_play()
	await step_physics(1)
	_draws(_porthole(hud), CLASSIC_DIR, "Classic, Next porthole")
	_draws(hud._goal_creature._visual, CLASSIC_DIR, "Classic, goal pill")
	_free_screen_hud(hud)
	await _shut_down(game)
	return true


func test_classic_equipped_draws_classic() -> bool:
	var game: Node2D = await _boot()
	game.prepare_game()
	game.begin_play()
	assert_true((game.textures as CreatureTextures).is_classic(), "nothing equipped: Classic")
	_all_draw(game, CLASSIC_DIR, "Classic")
	await _shut_down(game)
	return true


## SOU-258: the set is art only. For every size the piece's collider (its one
## CircleShape2D) and its drawn bubble radius are the same in Classic, Candy
## Shore and Neon Reef, and the collider is the size's radius from the balance.
func test_the_collider_size_does_not_depend_on_the_set() -> bool:
	var balance: Balance = Balance.load_default()
	var radii: Dictionary = {}
	for owned: Array[String] in [[] as Array[String], [SET_ID] as Array[String], [OTHER_SET_ID] as Array[String]]:
		var tag: String = "Classic" if owned.is_empty() else owned[0]
		var game: Node2D = await _boot(owned)
		game.prepare_game()
		game.begin_play()
		assert_eq((game.textures as CreatureTextures).set_id, "" if owned.is_empty() else owned[0], "%s is drawn" % tag)
		var layout: PoolLayout = game.layout
		var row: Array[float] = []
		for size: int in range(1, balance.max_size() + 1):
			var piece: Piece = game._create_pool_piece(size, Vector2(layout.centre_x, layout.floor_y - 400.0), Vector2.ZERO)
			assert_true(is_equal_approx(piece.circle_shape.radius, layout.px(balance.radius_units(size))),
				"%s size %d: the collider is the balance radius" % [tag, size])
			assert_true(is_equal_approx(piece.visual.radius_px, piece.circle_shape.radius),
				"%s size %d: the drawn bubble is the collider" % [tag, size])
			row.append(piece.circle_shape.radius)
			game._remove_piece(piece)
		radii[tag] = row
		await _shut_down(game)
	assert_eq(radii[SET_ID], radii["Classic"], "Candy Shore colliders are Classic's")
	assert_eq(radii[OTHER_SET_ID], radii["Classic"], "Neon Reef colliders are Classic's")
	return true


func test_levels_event_maps_and_the_daily_draw_the_equipped_set() -> bool:
	var game: Node2D = await _boot([SET_ID])
	assert_true(game.prepare_level("1-1"), "level 1-1 starts")
	game.begin_play()
	_all_draw(game, SET_DIR, "Climb level 1-1")
	assert_true(game.prepare_level("E-05"), "Event Map E-05 starts")
	game.begin_play()
	_all_draw(game, SET_DIR, "Event Map E-05")
	Daily.begin("2-3", Daily.today())
	assert_true(game.prepare_level("2-3"), "the Daily challenge's level starts")
	game.begin_play()
	_all_draw(game, SET_DIR, "Daily challenge")
	Daily.end()
	await _shut_down(game)
	return true


func test_the_set_is_read_at_game_start_never_during_a_game() -> bool:
	var game: Node2D = await _boot([SET_ID])
	var store: ProgressStore = _store_of(game)
	game.prepare_game()
	game.begin_play()
	_all_draw(game, SET_DIR, "first game")
	store.set_skin_owned(OTHER_SET_ID, true)
	store.equip_skin(OTHER_SET_ID)
	store.save()
	await step_physics(5)
	assert_eq((game.textures as CreatureTextures).set_id, SET_ID, "equipping another set changes nothing during the game")
	_all_draw(game, SET_DIR, "first game after the equip")
	game.prepare_game()
	game.begin_play()
	_all_draw(game, OTHER_SET_DIR, "the next game")
	store.equip_skin("cs_classic")
	assert_true(game.prepare_level("1-1"), "level 1-1 starts")
	game.begin_play()
	_all_draw(game, CLASSIC_DIR, "a level after Classic is equipped")
	await _shut_down(game)
	return true
