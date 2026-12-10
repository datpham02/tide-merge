extends TestCase
## SOU-216 D4 (m6-design.md AC-19, 4.2 I5): the Buoy, the Pearl and the
## Jellyfish are pixel-identical in every skin. One game, re-started with
## Classic, each creature set, each pool theme and each merge effect equipped
## (the skins are read at game start, AC-13). In each, a pool piece of every
## special is made the way the game makes one, and its drawn picture is
## compared with Classic's: the SHA-256 of the texture's pixels, its size and
## format, the sprite scale and every tint on the way to the screen. Each
## skinned start is also checked to really draw its skin, so the comparison is
## never against a skin that silently fell back to Classic. Uses its own files
## in `user://`, never the player's.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const SETS: Array[String] = ["cs_candy_shore", "cs_neon_reef"]
const THEMES: Array[String] = ["pt_twilight_reef", "pt_emerald_cove"]
const EFFECTS: Array[String] = ["fx_sparkle_burst", "fx_confetti_pop", "fx_pearl_shimmer", "fx_tide_ribbons"]

var _progress_path: String = unique_user_path("test_skin_specials_progress.cfg")
var _log_path: String = unique_user_path("test_skin_specials_log.csv")
var _best_path: String = unique_user_path("test_skin_specials_best.cfg")
var _real_economy: Economy = null


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	for file_path: String in [_log_path, _best_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file_path))


func _boot() -> Node2D:
	_remove_files()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	tree().root.add_child(game)
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	var store: ProgressStore = ProgressStore.load_from(Balance.load_default(), _progress_path)
	store.starter_granted = true
	store.own_all_skins()
	store.unlock_all_earned_skins()
	store.save()
	_real_economy = game.power_ups.economy
	game.power_ups.economy = Economy.new(store, Balance.load_default())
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


func _store_of(game: Node2D) -> ProgressStore:
	return (game.economy() as Economy).store


## Equips Classic in every category, then `skin_id` (if any), and starts a
## fresh endless game, which reads the equipped skins.
func _start_with(game: Node2D, skin_id: String) -> void:
	var store: ProgressStore = _store_of(game)
	for category: String in store.skin_catalog().category_ids():
		store.equip_skin(store.skin_catalog().default_of(category))
	if not skin_id.is_empty():
		assert_true(store.equip_skin(skin_id), "%s equips" % skin_id)
	game.prepare_game()
	game.begin_play()
	await step_physics(1)


## SHA-256 of a texture's pixels, with its size and format: equal strings
## mean pixel-identical pictures.
static func _texture_print(texture: Texture2D) -> String:
	if texture == null:
		return "no texture"
	var image: Image = texture.get_image()
	if image == null or image.is_empty():
		return "no image (%s)" % texture.resource_path
	var hashing: HashingContext = HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(image.get_data())
	return "%dx%d f%d %s" % [image.get_width(), image.get_height(), image.get_format(), hashing.finish().hex_encode()]


## Everything that decides how special `code` looks in the pool now: the
## pixels of its one picture, the picture's scale, the radius, and the tint of
## the piece, the visual and the sprite.
func _special_print(game: Node2D, code: int) -> Dictionary:
	var layout: PoolLayout = game.layout
	var piece: Piece = game._create_pool_piece(code, Vector2(layout.centre_x, layout.floor_y - 300.0), Vector2.ZERO)
	var visual: PieceVisual = piece.visual
	var sprite: Sprite2D = visual._base
	var result: Dictionary = {
		"pixels": _texture_print(sprite.texture),
		"path": sprite.texture.resource_path if sprite.texture != null else "",
		"scale": sprite.scale,
		"radius": visual.radius_px,
		"tints": [piece.modulate, piece.self_modulate, visual.modulate, visual.self_modulate, sprite.modulate, sprite.self_modulate],
		"material": sprite.material == null and visual.material == null and piece.material == null,
		"layers": [visual._bubble_back.texture == null, visual._bubble_front.texture == null, visual._eyes_open.texture == null],
	}
	game._remove_piece(piece)
	return result


func _all_specials(game: Node2D) -> Dictionary:
	var result: Dictionary = {}
	for code: int in SpecialPieces.KINDS:
		result[code] = _special_print(game, code)
	return result


## The skin of `skin_id` is really on screen in this game.
func _assert_skin_drawn(game: Node2D, skin_id: String) -> void:
	if SETS.has(skin_id):
		var textures: CreatureTextures = game.textures
		assert_eq(textures.set_id, skin_id, "%s: the game draws the set" % skin_id)
		assert_true(textures.uses_set_file("crab"), "%s: the crab's base comes from the set's own file" % skin_id)
	elif THEMES.has(skin_id):
		var background: PoolBackground = game.get_node("%PoolBackground") as PoolBackground
		assert_true(background.is_theme(), "%s: the pool shows a theme" % skin_id)
		assert_eq(background.scene_id(), skin_id, "%s: the pool shows this theme" % skin_id)
	elif EFFECTS.has(skin_id):
		var effects: Effects = game.get_node("%Effects") as Effects
		assert_eq(effects.merge_effect_id(), skin_id, "%s: the merge splash uses the effect" % skin_id)
		assert_true(not effects.effect_textures().is_empty(), "%s: with its own textures" % skin_id)


# --- Tests -------------------------------------------------------------------

func test_the_specials_are_pixel_identical_with_every_creature_set_theme_and_effect() -> bool:
	var game: Node2D = await _boot()
	await _start_with(game, "")
	var classic: Dictionary = _all_specials(game)
	for code: int in SpecialPieces.KINDS:
		var print_classic: Dictionary = classic[code]
		assert_true(str(print_classic["pixels"]).length() > 64 and not str(print_classic["pixels"]).begins_with("no "),
				"Classic: the %s has a picture (%s)" % [SpecialPieces.display_name(code), print_classic["pixels"]])
		assert_true(str(print_classic["path"]).begins_with(CreatureTextures.SPECIALS_DIRECTORY), "Classic: the %s is the shared special art" % SpecialPieces.display_name(code))
	var skins: Array[String] = []
	skins.append_array(SETS)
	skins.append_array(THEMES)
	skins.append_array(EFFECTS)
	for skin_id: String in skins:
		await _start_with(game, skin_id)
		_assert_skin_drawn(game, skin_id)
		var skinned: Dictionary = _all_specials(game)
		for code: int in SpecialPieces.KINDS:
			var name: String = SpecialPieces.display_name(code)
			var a: Dictionary = classic[code]
			var b: Dictionary = skinned[code]
			assert_eq(b["pixels"], a["pixels"], "%s: the %s's pixels are Classic's" % [skin_id, name])
			assert_eq(b["path"], a["path"], "%s: the %s's file is Classic's" % [skin_id, name])
			assert_eq(b["scale"], a["scale"], "%s: the %s's picture scale" % [skin_id, name])
			assert_eq(b["radius"], a["radius"], "%s: the %s's radius" % [skin_id, name])
			assert_eq(b["tints"], a["tints"], "%s: the %s's tints" % [skin_id, name])
			assert_true(bool(b["material"]), "%s: no shader on the %s" % [skin_id, name])
			assert_eq(b["layers"], [true, true, true], "%s: the %s has no bubble or eye layer" % [skin_id, name])
	await _shut_down(game)
	return true
