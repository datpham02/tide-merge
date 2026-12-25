extends TestCase
## SOU-216 D8 (m6-design.md AC-15, AC-18).
## AC-15: Settings (opened from the menu through `UiRoot`, then Back) changes
## nothing in `[skins]` nor in the saved best score: every own, equip and seen
## key of the saved file is the same before and after, and so is what the store
## reads back. (It checked "Reset best score" until SOU-272 removed that row.)
## AC-18: with a creature set equipped, a locked Ocean Book page (and its list
## card) still shows the Classic silhouette tinted `#2B2D42`: no eyes, the
## navy tint, and a shape that is Classic's (the alpha mask of the drawn base,
## alpha > 127, differs from Classic's by at most `skin_silhouette_xor_max` of
## Classic's area, the S1 rule of tools/check_skin.gd). An unlocked page under
## the same set draws the set, so the check is not against Classic by accident.
## `UiRoot` runs with temporary progress, settings and best-score files.

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const GAME_SCENE: String = "res://scenes/game/game.tscn"
const SETS: Array[String] = ["cs_candy_shore", "cs_neon_reef"]
const BEST_BEFORE: int = 4321
const UNLOCK_DATE: String = "2026-12-10"

var SETTINGS_PATH: String = unique_user_path("test_skin_reset_book_settings.cfg")
var PROGRESS_PATH: String = unique_user_path("test_skin_reset_book_progress.cfg")
var BEST_PATH: String = unique_user_path("test_skin_reset_book_best.cfg")
var LOG_PATH: String = unique_user_path("test_skin_reset_book_log.csv")

var _classic_masks: Dictionary = {}


func _remove_files() -> void:
	for path: String in [SETTINGS_PATH, PROGRESS_PATH, PROGRESS_PATH + ProgressStore.BAK_SUFFIX,
			PROGRESS_PATH + ProgressStore.TMP_SUFFIX, BEST_PATH, LOG_PATH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _economy(store: ProgressStore) -> Economy:
	return Economy.new(store, Balance.load_default())


## A store with every skin owned, Candy Shore, Twilight Reef and Pearl Shimmer
## equipped, the earned skins unlocked and one of them seen; saved.
func _skinned_store() -> ProgressStore:
	var store: ProgressStore = ProgressStore.load_from(Balance.load_default(), PROGRESS_PATH)
	store.starter_granted = true
	store.own_all_skins()
	store.unlock_all_earned_skins(UNLOCK_DATE)
	assert_true(store.equip_skin("cs_candy_shore"), "Candy Shore equips")
	assert_true(store.equip_skin("pt_twilight_reef"), "Twilight Reef equips")
	assert_true(store.equip_skin("fx_pearl_shimmer"), "Pearl Shimmer equips")
	store.mark_skin_seen("fx_pearl_shimmer")
	store.save()
	return store


## Every key and value of the saved file's `[skins]` section.
func _saved_skins_section() -> Dictionary:
	var config: ConfigFile = ConfigFile.new()
	var err: Error = config.load(PROGRESS_PATH)
	assert_eq(err, OK, "the progress file reads")
	var result: Dictionary = {}
	if err != OK or not config.has_section(ProgressStore.SECTION_SKINS):
		return result
	for key: String in config.get_section_keys(ProgressStore.SECTION_SKINS):
		result[key] = config.get_value(ProgressStore.SECTION_SKINS, key)
	return result


# --- AC-15: Settings leaves [skins] and the best score --------------------------------

func test_settings_leaves_the_skins_section_and_the_best_score() -> bool:
	_remove_files()
	var store: ProgressStore = _skinned_store()
	var economy: Economy = _economy(store)
	var before: Dictionary = _saved_skins_section()
	assert_true(before.size() >= 11, "the [skins] section is written (%d keys)" % before.size())
	assert_eq(before.get(store.skin_catalog().equip_key(SkinCatalog.CATEGORY_CREATURE_SET), ""), "cs_candy_shore", "the saved set is Candy Shore")
	# The game with a saved best, on the test files.
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	tree().root.add_child(game)
	game.playtest_log = PlaytestLog.new(LOG_PATH)
	var real_economy: Economy = game.power_ups.economy
	game.power_ups.economy = economy
	game.score.path = BEST_PATH
	game.score.best = BEST_BEFORE
	game.score.save_best()
	assert_eq(ScoreKeeper.new(BEST_PATH).best, BEST_BEFORE, "a best score is saved")
	var ui: UiRoot = (load(UI_SCENE) as PackedScene).instantiate() as UiRoot
	ui.setup(SettingsStore.load_from(SETTINGS_PATH), game, economy)
	tree().root.add_child(ui)
	await tree().process_frame
	# Settings from the menu, then Back, as UiRoot wires it.
	ui.open_settings_from_menu()
	await step_physics(2)
	assert_true(ui.settings_opened_from_menu(), "Settings is open")
	ui.settings_screen.back_pressed.emit()
	await step_physics(2)
	assert_eq(ScoreKeeper.new(BEST_PATH).best, BEST_BEFORE, "the best score is unchanged in storage")
	assert_eq(game.score.best, BEST_BEFORE, "and in the game")
	assert_eq(_saved_skins_section(), before, "AC-15: every [skins] key and value is unchanged")
	var reloaded: ProgressStore = ProgressStore.load_from(Balance.load_default(), PROGRESS_PATH)
	assert_eq(Skins.new(reloaded).equipped_ids(), Skins.new(store).equipped_ids(), "the equipped skins read back the same")
	for skin_id: String in store.skin_catalog().ids_in(SkinCatalog.CATEGORY_CREATURE_SET) + store.skin_catalog().earned_ids():
		assert_eq(reloaded.is_skin_owned(skin_id), store.is_skin_owned(skin_id), "%s stays owned as it was" % skin_id)
	assert_true(reloaded.is_skin_seen("fx_pearl_shimmer"), "the seen mark stays")
	tree().root.remove_child(ui)
	ui.free()
	tree().root.remove_child(game)
	game.power_ups.new_game()
	game.power_ups.economy = real_economy
	game.free()
	_remove_files()
	return true


# --- AC-18: the locked Book page keeps the Classic silhouette ------------------------

## The alpha mask (alpha > 127, the S1 rule) of a texture, and its area.
static func _mask(texture: Texture2D) -> Dictionary:
	var image: Image = texture.get_image() if texture != null else null
	if image == null or image.is_empty():
		return {"mask": PackedByteArray(), "area": 0, "size": Vector2i.ZERO}
	image = image.duplicate() as Image
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = image.get_data()
	var mask: PackedByteArray = PackedByteArray()
	mask.resize(data.size() / 4)
	var area: int = 0
	for index: int in mask.size():
		var on: int = 1 if data[index * 4 + 3] > 127 else 0
		mask[index] = on
		area += on
	return {"mask": mask, "area": area, "size": image.get_size()}


func _classic_mask(creature_id: String) -> Dictionary:
	if not _classic_masks.has(creature_id):
		_classic_masks[creature_id] = _mask(CreatureTextures.new().get_layer(creature_id, CreatureTextures.LAYER_BASE))
	return _classic_masks[creature_id]


## Share of Classic's area where the drawn silhouette and Classic's differ.
func _xor_share(texture: Texture2D, creature_id: String) -> float:
	var drawn: Dictionary = _mask(texture)
	var classic: Dictionary = _classic_mask(creature_id)
	if drawn["size"] != classic["size"] or int(classic["area"]) == 0:
		return 1.0
	var a: PackedByteArray = drawn["mask"]
	var b: PackedByteArray = classic["mask"]
	var diff: int = 0
	for index: int in a.size():
		if a[index] != b[index]:
			diff += 1
	return float(diff) / float(classic["area"])


func _assert_classic_silhouette(picture: BookPicture, creature_id: String, max_share: float, what: String) -> void:
	assert_true(picture.is_silhouette(), "%s: a silhouette" % what)
	assert_eq(picture.silhouette_colour(), UiTokens.NAVY, "%s: tinted #2B2D42" % what)
	assert_eq(UiTokens.NAVY, Color("#2B2D42"), "the navy token is #2B2D42")
	assert_true(not picture.eyes_shown(), "%s: no eyes" % what)
	var base: Sprite2D = picture.base_sprite()
	assert_true(base != null and base.texture != null, "%s: a base picture is drawn" % what)
	if base == null or base.texture == null:
		return
	var share: float = _xor_share(base.texture, creature_id)
	assert_true(share <= max_share, "%s: Classic's shape (xor %.4f of Classic's area, at most %.4f)" % [what, share, max_share])


func test_a_locked_book_page_keeps_the_classic_silhouette_under_a_set() -> bool:
	var balance: Balance = Balance.load_default()
	var max_share: float = balance.get_float("skin_silhouette_xor_max")
	var unlocked_size: int = 1
	for set_id: String in SETS:
		_remove_files()
		var store: ProgressStore = ProgressStore.load_from(balance, PROGRESS_PATH)
		store.starter_granted = true
		store.set_skin_owned(set_id, true)
		assert_true(store.equip_skin(set_id), "%s equips" % set_id)
		# Only the plankton is unlocked: every other page is locked.
		store.book_dates[unlocked_size - 1] = UNLOCK_DATE
		store.book_counts[unlocked_size - 1] = 1
		store.save()
		var ui: UiRoot = (load(UI_SCENE) as PackedScene).instantiate() as UiRoot
		ui.setup(SettingsStore.load_from(SETTINGS_PATH), null, _economy(store))
		tree().root.add_child(ui)
		await tree().process_frame
		ui.open_book()
		await tree().process_frame
		var book: OceanBookScreen = ui.book_screen
		var set_dir: String = store.skin_catalog().art_path(set_id)
		# The unlocked page draws the set itself.
		book.show_page(unlocked_size)
		await tree().process_frame
		var unlocked: BookPicture = book.page_picture()
		assert_true(not unlocked.is_silhouette() and unlocked.eyes_shown(), "%s: the unlocked page is the creature" % set_id)
		assert_true(unlocked.base_sprite().texture.resource_path.begins_with(set_dir),
				"%s: the unlocked page draws the set's base (%s)" % [set_id, unlocked.base_sprite().texture.resource_path])
		for size: int in range(unlocked_size + 1, balance.max_size() + 1):
			var creature_id: String = balance.creature_id(size)
			assert_true(not store.is_unlocked(size), "%s is locked" % creature_id)
			book.show_page(size)
			await tree().process_frame
			_assert_classic_silhouette(book.page_picture(), creature_id, max_share, "%s, locked page %s" % [set_id, creature_id])
			_assert_classic_silhouette(book.card_at(size).picture(), creature_id, max_share, "%s, locked card %s" % [set_id, creature_id])
		tree().root.remove_child(ui)
		ui.free()
	_remove_files()
	return true
