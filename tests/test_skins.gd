extends TestCase
## The skin core of m6-design.md (task M6-07, no scene): `SkinCatalog` and its
## data checks (M6-AC-25 to AC-27), the rules of `Skins` (own, buy, equip,
## earned skins; M6-AC-5, AC-8 to AC-12, AC-15 to AC-17), `CreatureTextures`
## with a set id and the Classic fallback (C9, AC-25), the colliders under
## every set (AC-30) and the playtest log columns (AC-31). Uses its own files
## in `user://`, never the player's.

var PATH: String = unique_user_path("test_skins_progress.cfg")
var LOG_PATH: String = unique_user_path("test_skins_log.csv")
var CATALOG_PATH: String = unique_user_path("test_skins_catalog.json")
var ART_DIR: String = "user://test_skins_art_%d/" % OS.get_process_id()

const CATEGORIES: Array[String] = ["creature_set", "pool_theme", "merge_effect"]
const DEFAULTS: Array[String] = ["cs_classic", "pt_classic", "fx_classic"]
const COIN_SKINS: Array[String] = [
	"cs_candy_shore", "cs_neon_reef", "pt_twilight_reef", "pt_emerald_cove", "fx_sparkle_burst", "fx_confetti_pop",
]


func _clean() -> void:
	for file_path: String in [PATH, PATH + ProgressStore.BAK_SUFFIX, PATH + ProgressStore.TMP_SUFFIX, LOG_PATH, CATALOG_PATH]:
		if FileAccess.file_exists(file_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file_path))
	_remove_dir(ART_DIR)


func _remove_dir(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for sub: String in DirAccess.get_directories_at(folder):
		_remove_dir(folder.path_join(sub))
	for file_name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(folder.path_join(file_name)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))


func _skins(coins: int = 0, skins_path: String = SkinCatalog.PATH) -> Skins:
	var store: ProgressStore = ProgressStore.load_from(Balance.load_default(), PATH, ProgressStore.CATALOGUE_PATH, skins_path)
	store.coins = coins
	return Skins.new(store)


## The shipped `data/skins.json` as a Dictionary, to edit into a fixture.
func _shipped() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(SkinCatalog.PATH)) as Dictionary


func _item(root: Dictionary, skin_id: String) -> Dictionary:
	for entry: Variant in root["items"]:
		if (entry as Dictionary)["id"] == skin_id:
			return entry
	return {}


func _write_catalog(root: Dictionary) -> SkinCatalog:
	var file: FileAccess = FileAccess.open(CATALOG_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(root))
	file.close()
	return SkinCatalog.load_from(CATALOG_PATH)


func _write_png(file_path: String, colour: Color) -> void:
	var image: Image = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	image.fill(colour)
	image.save_png(file_path)


func _has_error(errors: PackedStringArray, fragment: String) -> bool:
	for line: String in errors:
		if line.contains(fragment):
			return true
	return false


# --- Data checks (9.2, M6-AC-25 to AC-27) ---------------------------------------

func test_the_shipped_catalogue_passes_the_data_checks() -> bool:
	var balance: Balance = Balance.load_default()
	var catalog: SkinCatalog = SkinCatalog.load_default()
	assert_true(catalog.is_loaded(), "data/skins.json loads")
	var set_cards: Array[String] = ["cs_classic", "cs_candy_shore", "cs_neon_reef"]
	assert_eq(Skins.new(ProgressStore.new(balance, PATH)).cards("creature_set"), set_cards, "three set cards")
	var errors: PackedStringArray = catalog.data_errors(balance)
	assert_eq(errors, PackedStringArray(), "no data error (AC-26, AC-27)")
	var art: PackedStringArray = catalog.art_errors(balance)
	assert_eq(art, PackedStringArray(), "every art folder in the build is complete (AC-25)")
	assert_eq(catalog.ids().size(), 11, "the 11 items of 5.2")
	assert_eq(catalog.category_ids(), CATEGORIES, "three categories in chip order")
	for index: int in CATEGORIES.size():
		assert_eq(catalog.default_of(CATEGORIES[index]), DEFAULTS[index], "%s default" % CATEGORIES[index])
		assert_eq(catalog.ids_in(CATEGORIES[index])[0], DEFAULTS[index], "%s: the default is the first card" % CATEGORIES[index])
	assert_eq(catalog.equip_key("creature_set"), "eq_cs", "eq_cs")
	assert_eq(catalog.equip_key("pool_theme"), "eq_pt", "eq_pt")
	assert_eq(catalog.equip_key("merge_effect"), "eq_fx", "eq_fx")
	var total: int = 0
	for skin_id: String in catalog.coin_ids():
		total += catalog.price(skin_id)
	assert_eq(total, 2700, "the coin prices sum to 2,700 (AC-26)")
	assert_eq(catalog.coin_ids(), COIN_SKINS, "six coin skins")
	assert_eq(catalog.earned_ids(), ["fx_pearl_shimmer", "fx_tide_ribbons"] as Array[String], "two earned skins")
	for skin_id: String in catalog.ids():
		assert_true(catalog.sold_for(skin_id) != SkinCatalog.SOLD_MONEY, "%s is not sold for money" % skin_id)
	assert_eq(catalog.set_missing_files("cs_classic"), [] as Array[String], "Classic holds all 11 base layers")
	assert_eq(catalog.creature_ids().size(), Balance.load_default().max_size(), "one creature per size")
	for size: int in range(1, balance.max_size() + 1):
		assert_eq(catalog.creature_ids()[size - 1], balance.creature_id(size), "creature_ids in size order (%d)" % size)
	# The two wave-1 sets are in the build: complete, with a card, and (SOU-258)
	# their own base and eye layers drawn together; the bubbles stay Classic's.
	for set_id: String in ["cs_candy_shore", "cs_neon_reef"]:
		assert_eq(catalog.set_missing_files(set_id), [] as Array[String], "%s holds all 11 base layers" % set_id)
		var textures: CreatureTextures = CreatureTextures.for_set(set_id, catalog)
		for creature_id: String in catalog.creature_ids():
			assert_true(textures.uses_set_file(creature_id), "%s draws its own %s" % [set_id, creature_id])
			for layer: String in CreatureTextures.SET_LAYERS:
				assert_eq(textures.get_layer(creature_id, layer).resource_path,
					"res://assets/skins/%s/%s_%s.png" % [set_id, creature_id, layer], "%s: its own %s %s" % [set_id, creature_id, layer])
			for layer: String in [CreatureTextures.LAYER_BUBBLE_BACK, CreatureTextures.LAYER_BUBBLE_FRONT]:
				assert_eq(textures.get_layer(creature_id, layer).resource_path, CreatureTextures.path_for(creature_id, layer),
					"%s: Classic's %s %s" % [set_id, creature_id, layer])
	# Art that a later Task brings (themes, effects) has no card yet and draws
	# Classic (6.3). Listed for the reviewer.
	print("  Skin art not in this build yet (no card, Classic drawn): %s" % ", ".join(catalog.missing_art()))
	return true


func test_the_data_checks_catch_each_broken_rule() -> bool:
	_clean()
	var balance: Balance = Balance.load_default()
	var root: Dictionary = _shipped()
	_item(root, "cs_neon_reef")["sold_for"] = "money"
	_item(root, "pt_emerald_cove")["price"] = 0
	_item(root, "fx_pearl_shimmer")["unlock_text"] = "Finish every page of the book"
	_item(root, "fx_tide_ribbons")["earn"] = {"rule": "events_cleared", "count": 13}
	_item(root, "fx_confetti_pop")["tints"] = ["#FF5C5C"]
	_item(root, "pt_twilight_reef")["scene"]["near"][0]["x"] = 500
	_item(root, "pt_twilight_reef")["scene"]["tint"]["swimmers"] = ["#3A2A7A", 0.5]
	_item(root, "pt_twilight_reef")["scene"]["swimmers"] = ["kraken"]
	var duplicate: Dictionary = _item(root, "fx_classic").duplicate(true)
	(root["items"] as Array).append(duplicate)
	var second_default: Dictionary = _item(root, "cs_classic").duplicate(true)
	second_default["id"] = "cs_plain"
	(root["items"] as Array).append(second_default)
	var unknown_rule: Dictionary = _item(root, "fx_pearl_shimmer").duplicate(true)
	unknown_rule["id"] = "fx_star_rain"
	unknown_rule["earn"] = {"rule": "stars", "count": 120}
	unknown_rule["unlock_text"] = "Earn all 120 stars"
	(root["items"] as Array).append(unknown_rule)
	var errors: PackedStringArray = _write_catalog(root).data_errors(balance)
	assert_true(_has_error(errors, "cs_neon_reef: sold_for 'money' is reserved"), "money is refused (AC-27)")
	assert_true(_has_error(errors, "pt_emerald_cove: a coin item needs a price of 1 or more"), "a coin price of 0")
	assert_true(_has_error(errors, "fx_pearl_shimmer: unlock_text"), "unlock_text over 24 characters (AC-27)")
	assert_true(_has_error(errors, "fx_tide_ribbons: events_cleared needs a count of 1 to 12"), "events count 13")
	assert_true(_has_error(errors, "fx_confetti_pop: tint #FF5C5C is the limit-line red"), "limit-line red tint (E4)")
	assert_true(_has_error(errors, "pt_twilight_reef: near plant at x 500"), "a near plant in the clear band")
	assert_true(_has_error(errors, "pt_twilight_reef: scene.tint.swimmers alpha"), "a swimmer alpha over P5")
	assert_true(_has_error(errors, "pt_twilight_reef: unknown swimmer 'kraken'"), "an unknown swimmer")
	assert_true(_has_error(errors, "fx_classic: the id is not unique"), "ids are unique (AC-27)")
	assert_true(_has_error(errors, "creature_set: 2 default items"), "one default per category (AC-27)")
	assert_true(_has_error(errors, "fx_star_rain: unknown earn rule 'stars'"), "an unknown earn rule (AC-27)")
	assert_true(_has_error(errors, "the wave-1 coin prices sum to"), "the coin total (AC-26)")
	_clean()
	return true


## M6-AC-25, C9: a set folder that exists must hold all 11 `base` PNGs; a file
## missing at run time draws Classic's with no error; such a set has no card.
## SOU-258: a set's base and eyes go together, so a missing file draws Classic's
## base AND eyes, never the set's base under Classic's eyes.
func test_an_incomplete_set_fails_the_check_and_draws_classic() -> bool:
	_clean()
	var balance: Balance = Balance.load_default()
	var folder: String = ART_DIR + "cs_candy_shore/"
	DirAccess.make_dir_recursive_absolute(folder)
	var creatures: Array[String] = SkinCatalog.load_default().creature_ids()
	for index: int in creatures.size() - 1:
		for layer: String in CreatureTextures.SET_LAYERS:
			_write_png(folder + creatures[index] + "_" + layer + ".png", Color(1.0, 0.8, 0.9))
	var root: Dictionary = _shipped()
	_item(root, "cs_candy_shore")["art"] = folder
	var catalog: SkinCatalog = _write_catalog(root)
	var errors: PackedStringArray = catalog.art_errors(balance)
	assert_eq(errors.size(), 1, "one missing file reported")
	assert_true(_has_error(errors, "cs_candy_shore: missing %sblue_whale_base.png" % folder), "the missing blue whale named")
	assert_true(not catalog.has_art("cs_candy_shore"), "an incomplete set is not in the build")
	var textures: CreatureTextures = CreatureTextures.for_set("cs_candy_shore", catalog)
	var classic: CreatureTextures = CreatureTextures.new()
	assert_true(not textures.is_classic(), "a set loader")
	assert_true(textures.uses_set_file("crab"), "the crab comes from the set")
	assert_true(textures.get_layer("crab", CreatureTextures.LAYER_BASE) != classic.get_layer("crab", CreatureTextures.LAYER_BASE), "a different crab body")
	assert_eq(textures.get_layer("crab", CreatureTextures.LAYER_BASE).get_width(), 8, "the set's own picture")
	assert_true(not textures.uses_set_file("blue_whale"), "the missing blue whale falls back")
	for layer: String in CreatureTextures.LAYERS:
		assert_eq(textures.get_layer("blue_whale", layer).resource_path, CreatureTextures.path_for("blue_whale", layer),
			"the missing blue whale: Classic's %s" % layer)
	for layer: String in [CreatureTextures.LAYER_EYES_OPEN, CreatureTextures.LAYER_EYES_CLOSED]:
		assert_eq(textures.get_layer("crab", layer).get_width(), 8, "the crab's %s is the set's own, with its base" % layer)
	for layer: String in [CreatureTextures.LAYER_BUBBLE_BACK, CreatureTextures.LAYER_BUBBLE_FRONT]:
		assert_eq(textures.get_layer("crab", layer).resource_path, CreatureTextures.path_for("crab", layer), "the %s layer is Classic's" % layer)
	assert_true(textures.get_layer("crab", CreatureTextures.LAYER_BASE) == textures.get_layer("crab", CreatureTextures.LAYER_BASE), "cached: the same texture twice")
	# A creature whose base is there but one eye layer is not: Classic's base and eyes, never a mix.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder + "shrimp_eyes_closed.png"))
	var partial: CreatureTextures = CreatureTextures.for_set("cs_candy_shore", catalog)
	assert_true(not partial.uses_set_file("shrimp"), "a shrimp without its closed eyes is not drawn from the set")
	for layer: String in CreatureTextures.SET_LAYERS:
		assert_eq(partial.get_layer("shrimp", layer).resource_path, CreatureTextures.path_for("shrimp", layer),
			"the shrimp's %s is Classic's, with Classic's base" % layer)
	# The 11th file completes the set.
	_write_png(folder + "blue_whale_base.png", Color(1.0, 0.8, 0.9))
	assert_eq(catalog.art_errors(balance), PackedStringArray(), "a complete set passes")
	assert_true(catalog.has_art("cs_candy_shore"), "and is in the build")
	var store: ProgressStore = ProgressStore.load_from(balance, PATH, ProgressStore.CATALOGUE_PATH, CATALOG_PATH)
	assert_true(Skins.new(store).cards("creature_set").has("cs_candy_shore"), "a complete set has a card")
	_clean()
	return true


## C9 and 7.2: a set whose art is not in the build draws Classic for every
## creature with no error; Classic and an unknown id give the Classic loader.
func test_a_set_without_art_draws_classic() -> bool:
	var root: Dictionary = _shipped()
	_item(root, "cs_neon_reef")["art"] = ART_DIR + "not_there/"
	var catalog: SkinCatalog = _write_catalog(root)
	var textures: CreatureTextures = CreatureTextures.for_set("cs_neon_reef", catalog)
	var classic: CreatureTextures = CreatureTextures.new()
	for creature_id: String in catalog.creature_ids():
		assert_true(not textures.uses_set_file(creature_id), "%s falls back" % creature_id)
		assert_eq(textures.get_layer(creature_id, CreatureTextures.LAYER_BASE).resource_path,
				classic.get_layer(creature_id, CreatureTextures.LAYER_BASE).resource_path, "%s draws Classic" % creature_id)
		assert_true(textures.has_all_layers(creature_id), "%s has all five layers" % creature_id)
	assert_true(CreatureTextures.for_set("cs_classic").is_classic(), "Classic gives the Classic loader")
	assert_true(CreatureTextures.for_set("no_such_set").is_classic(), "an unknown id gives Classic")
	assert_true(CreatureTextures.for_set("pt_twilight_reef").is_classic(), "a theme is not a creature set")
	assert_eq(CreatureTextures.for_set("cs_candy_shore").base_path("crab"), "res://assets/skins/cs_candy_shore/crab_base.png", "the set's file path")
	assert_eq(textures.get_special("buoy"), classic.get_special("buoy"), "the specials are never skinned (I5)")
	_clean()
	return true


# --- Rules (5, 6; M6-AC-5, AC-8 to AC-12, AC-15, AC-16) -----------------------

## M6-AC-5: a new install owns exactly the three defaults, equipped.
func test_a_new_install_has_the_defaults_equipped() -> bool:
	_clean()
	var skins: Skins = _skins()
	for category: String in CATEGORIES:
		assert_true(skins.categories().has(category), "%s has a chip" % category)
		assert_true(skins.cards(category)[0] in DEFAULTS, "%s: Classic first" % category)
	var owned: Array[String] = []
	for skin_id: String in skins.catalog.ids():
		if skins.is_owned(skin_id):
			owned.append(skin_id)
	assert_eq(owned, DEFAULTS, "exactly the three defaults owned")
	assert_eq(skins.equipped_ids(), {"creature_set": "cs_classic", "pool_theme": "pt_classic", "merge_effect": "fx_classic"}, "the defaults equipped")
	for skin_id: String in DEFAULTS:
		assert_eq(skins.action_for(skin_id), Skins.Action.EQUIPPED, "%s reads Equipped" % skin_id)
	assert_eq(skins.action_for("cs_candy_shore"), Skins.Action.CANT_AFFORD, "0 coins: can't afford")
	assert_eq(skins.action_for("fx_pearl_shimmer"), Skins.Action.LOCKED, "earned: locked")
	assert_eq(skins.action_for("no_such_skin"), Skins.Action.UNKNOWN, "unknown")
	assert_true(skins.creature_textures().is_classic(), "the game looks as before M6")
	assert_true(not skins.has_unseen_earned(), "no menu dot")
	assert_true(not FileAccess.file_exists(PATH), "nothing written by looking")
	_clean()
	return true


## M6-AC-8, AC-16: 800 coins buy Candy Shore: balance 0, owned, equipped, the
## file shows all three after one write. No confirm step exists.
func test_buying_a_set_spends_owns_and_equips_in_one_write() -> bool:
	_clean()
	var skins: Skins = _skins(800)
	assert_eq(skins.action_for("cs_candy_shore"), Skins.Action.BUY, "Buy 800")
	assert_eq(skins.price("cs_candy_shore"), 800, "the price of the data file")
	assert_eq(skins.press_action("cs_candy_shore"), Skins.Result.BOUGHT, "bought")
	assert_eq(skins.store.coins, 0, "balance 0, never below")
	assert_true(skins.is_owned("cs_candy_shore"), "owned")
	assert_eq(skins.equipped("creature_set"), "cs_candy_shore", "equipped on purchase")
	assert_eq(skins.action_for("cs_candy_shore"), Skins.Action.EQUIPPED, "now reads Equipped")
	var config: ConfigFile = ConfigFile.new()
	assert_eq(config.load(PATH), OK, "the file was written")
	assert_eq(config.get_value("coins", "balance"), 0, "file: balance")
	assert_eq(config.get_value("skins", "own_cs_candy_shore"), true, "file: own flag")
	assert_eq(config.get_value("skins", "eq_cs"), "cs_candy_shore", "file: eq_cs")
	assert_true(not FileAccess.file_exists(PATH + ProgressStore.BAK_SUFFIX), "one write (no backup of an earlier one)")
	assert_eq(skins.buy("cs_candy_shore"), Skins.Result.ALREADY_EQUIPPED, "buying again spends nothing")
	assert_eq(skins.store.coins, 0, "still 0")
	assert_eq(skins.buy("fx_pearl_shimmer"), Skins.Result.NOT_FOR_SALE, "an earned skin is never for sale")
	assert_eq(skins.buy("cs_classic"), Skins.Result.NOT_FOR_SALE, "a default is not sold")
	_clean()
	return true


## M6-AC-9: with 799 coins nothing is spent and nothing is written.
func test_too_few_coins_spend_nothing() -> bool:
	_clean()
	var skins: Skins = _skins(799)
	assert_eq(skins.action_for("cs_candy_shore"), Skins.Action.CANT_AFFORD, "greyed")
	assert_eq(skins.press_action("cs_candy_shore"), Skins.Result.TOO_POOR, "too poor")
	assert_eq(skins.store.coins, 799, "nothing spent")
	assert_true(not skins.is_owned("cs_candy_shore"), "not owned")
	assert_eq(skins.equipped("creature_set"), "cs_classic", "Classic still equipped")
	assert_true(not FileAccess.file_exists(PATH), "nothing written")
	assert_eq(skins.action_for("fx_sparkle_burst"), Skins.Action.BUY, "150 is affordable")
	_clean()
	return true


## M6-AC-10: equipping an owned skin saves at once; Classic is the unequip.
func test_equip_saves_at_once_and_classic_unequips() -> bool:
	_clean()
	var skins: Skins = _skins(2000)
	assert_eq(skins.equip("pt_twilight_reef"), Skins.Result.LOCKED, "an unbought theme cannot be equipped")
	assert_eq(skins.buy("pt_twilight_reef"), Skins.Result.BOUGHT, "buy the theme")
	assert_eq(skins.buy("pt_emerald_cove"), Skins.Result.BOUGHT, "buy the other")
	assert_eq(skins.equipped("pool_theme"), "pt_emerald_cove", "the last bought is equipped")
	assert_eq(skins.action_for("pt_twilight_reef"), Skins.Action.EQUIP, "owned: Equip")
	assert_eq(skins.press_action("pt_twilight_reef"), Skins.Result.EQUIPPED, "equipped")
	assert_eq(ProgressStore.load_from(Balance.load_default(), PATH).equipped_skin("pool_theme"), "pt_twilight_reef", "saved at once")
	assert_eq(skins.equip("pt_twilight_reef"), Skins.Result.ALREADY_EQUIPPED, "already equipped")
	assert_eq(skins.equip("pt_classic"), Skins.Result.EQUIPPED, "equip Classic")
	assert_eq(ProgressStore.load_from(Balance.load_default(), PATH).equipped_skin("pool_theme"), "pt_classic", "the unequip is saved")
	assert_true(skins.is_owned("pt_twilight_reef"), "still owned: no sell-back")
	assert_eq(skins.store.coins, 2000 - 800, "the coins are not refunded")
	assert_eq(skins.equipped("creature_set"), "cs_classic", "the categories are independent")
	_clean()
	return true


## M6-AC-11, AC-12: a locked earned skin can be selected but not bought or
## equipped, shows its progress; meeting the condition makes it owned with the
## "new" mark and the menu dot; opening the screen clears them in one write.
func test_earned_skins_lock_unlock_and_mark_new() -> bool:
	_clean()
	var skins: Skins = _skins(5000)
	var store: ProgressStore = skins.store
	for size: int in range(1, 8):
		store.book_dates[size - 1] = "2026-12-09"
	assert_eq(skins.earn_progress("fx_pearl_shimmer"), Vector2i(7, 11), "7 / 11")
	assert_eq(skins.catalog.unlock_text("fx_pearl_shimmer"), "Finish the Ocean Book", "the condition line")
	assert_eq(skins.action_for("fx_pearl_shimmer"), Skins.Action.LOCKED, "locked")
	assert_eq(skins.press_action("fx_pearl_shimmer"), Skins.Result.LOCKED, "cannot be equipped")
	assert_eq(skins.buy("fx_pearl_shimmer"), Skins.Result.NOT_FOR_SALE, "cannot be bought")
	assert_eq(skins.price("fx_pearl_shimmer"), 0, "no price")
	assert_eq(store.coins, 5000, "nothing spent")
	assert_true(not skins.has_unseen_earned(), "no dot yet")
	assert_eq(skins.open_screen(), [] as Array[String], "nothing new to mark")
	assert_true(not FileAccess.file_exists(PATH), "and nothing written")
	# The developer "Unlock all earned skins" makes both conditions hold.
	skins.unlock_all_earned()
	assert_true(skins.is_owned("fx_pearl_shimmer") and skins.is_owned("fx_tide_ribbons"), "both owned")
	assert_true(skins.is_new("fx_pearl_shimmer") and skins.is_new("fx_tide_ribbons"), "both new")
	assert_true(skins.has_unseen_earned(), "the menu dot")
	assert_eq(skins.action_for("fx_tide_ribbons"), Skins.Action.EQUIP, "owned: Equip")
	assert_eq(skins.open_screen(), ["fx_pearl_shimmer", "fx_tide_ribbons"] as Array[String], "opening the screen returns the new ones")
	assert_true(not skins.has_unseen_earned(), "the dot clears")
	var config: ConfigFile = ConfigFile.new()
	config.load(PATH)
	assert_eq(config.get_value("skins", "seen_fx_pearl_shimmer"), true, "seen saved")
	assert_eq(skins.equip("fx_tide_ribbons"), Skins.Result.EQUIPPED, "equip Tide Ribbons")
	# Clear level progress (Dev) un-owns Tide Ribbons; eq_fx falls back on the next load.
	store.clear_level_progress()
	store.save()
	var reloaded: Skins = _skins()
	assert_true(not reloaded.is_owned("fx_tide_ribbons"), "Tide Ribbons un-owned")
	assert_eq(reloaded.equipped("merge_effect"), "fx_classic", "eq_fx is Classic on the next load")
	assert_true(reloaded.is_owned("fx_pearl_shimmer"), "Pearl Shimmer stays with the book")
	_clean()
	return true


## M6-AC-15: Own all sets every coin skin; Reset skins clears [skins] only;
## Reset progress clears everything.
func test_developer_buttons_save() -> bool:
	_clean()
	var skins: Skins = _skins(321)
	skins.own_all()
	var config: ConfigFile = ConfigFile.new()
	config.load(PATH)
	for skin_id: String in COIN_SKINS:
		assert_eq(config.get_value("skins", "own_" + skin_id), true, "own all saved: %s" % skin_id)
	skins.equip("cs_neon_reef")
	skins.reset()
	var after: Skins = _skins()
	for skin_id: String in COIN_SKINS:
		assert_true(not after.is_owned(skin_id), "reset: %s" % skin_id)
	assert_eq(after.equipped("creature_set"), "cs_classic", "reset: Classic")
	assert_eq(after.store.coins, 0, "the helper reloaded with 0; the file kept the balance")
	config.load(PATH)
	assert_eq(config.get_value("coins", "balance"), 321, "reset skins keeps the coins")
	_clean()
	return true


## M6-AC-26: a price comes from the data file; changing it changes the charge.
func test_the_charge_is_the_data_price() -> bool:
	_clean()
	var root: Dictionary = _shipped()
	_item(root, "fx_sparkle_burst")["price"] = 90
	_write_catalog(root)
	var skins: Skins = _skins(100, CATALOG_PATH)
	assert_eq(skins.price("fx_sparkle_burst"), 90, "the card shows 90")
	assert_eq(skins.buy("fx_sparkle_burst"), Skins.Result.BOUGHT, "bought")
	assert_eq(skins.store.coins, 10, "charged 90")
	_clean()
	return true


# --- No effect on play (M6-AC-17, AC-30) ---------------------------------------

## M6-AC-17: the `skins` group adds keys and changes no other tunable, and the
## skin rules change no tunable.
func test_the_skins_group_changes_no_other_tunable() -> bool:
	_clean()
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json")) as Dictionary
	var balance: Balance = Balance.load_default()
	assert_true(raw.has("skins"), "the skins group exists")
	var skin_keys: Array = (raw["skins"] as Dictionary).keys()
	for group: Variant in raw.keys():
		if str(group) == "skins" or str(group) == "creatures" or not raw[group] is Dictionary:
			continue
		for key: Variant in (raw[group] as Dictionary).keys():
			assert_true(not skin_keys.has(key), "%s is not shadowed by a skins key" % key)
			assert_eq(balance.values[str(key)], raw[group][key], "%s reads its own value" % key)
	var before: Dictionary = balance.values.duplicate(true)
	var skins: Skins = Skins.new(ProgressStore.load_from(balance, PATH))
	skins.store.coins = 3000
	skins.buy("cs_candy_shore")
	skins.buy("pt_twilight_reef")
	skins.equip("cs_classic")
	skins.unlock_all_earned()
	assert_eq(balance.values, before, "no tunable changed by the skin rules")
	_clean()
	return true


## M6-AC-30: the colliders, radii and the size chain are the same with every
## creature set equipped (the set changes one texture, never a radius).
func test_every_set_keeps_the_colliders_and_radii() -> bool:
	var balance: Balance = Balance.load_default()
	var layout: PoolLayout = PoolLayout.new(balance, Vector2(1080, 1920))
	var classic: CreatureTextures = CreatureTextures.new()
	for set_id: String in SkinCatalog.load_default().ids_in(SkinCatalog.CATEGORY_CREATURE_SET):
		var textures: CreatureTextures = CreatureTextures.for_set(set_id)
		for size: int in range(1, balance.max_size() + 1):
			var piece: Piece = Piece.create(size, balance, layout, textures)
			var reference: Piece = Piece.create(size, balance, layout, classic)
			assert_eq(piece.circle_shape.radius, reference.circle_shape.radius, "%s size %d: the same collider" % [set_id, size])
			assert_eq(piece.radius_units, balance.radius_units(size), "%s size %d: the radius of the chain" % [set_id, size])
			assert_eq(piece.mass, reference.mass, "%s size %d: the same mass" % [set_id, size])
			piece.free()
			reference.free()
	return true


# --- Playtest log (m6 10, M6-AC-31) -------------------------------------------

func _append(log: PlaytestLog, values: Dictionary) -> Error:
	return log.append_game("2026-12-09 10:00", "None", "off", 12.0, 340, "crab", 3, 9, 0, 0.0, 0, PlaytestLog.END_LOSS, values)


func test_the_log_gets_the_three_skin_columns_last() -> bool:
	_clean()
	var columns: PackedStringArray = PlaytestLog.COLUMNS
	assert_eq(columns.size(), 46, "43 columns and the three M6 ones")
	assert_eq(columns.slice(43), PackedStringArray(["skin_set", "skin_pool", "skin_fx"]), "after the existing columns, in the m6 10 order")
	assert_eq(PlaytestLog.M6_COLUMNS, columns.slice(43), "M6_COLUMNS")
	assert_eq(columns.slice(38, 43), PlaytestLog.M5_COLUMNS, "the M5 columns did not move")
	var log: PlaytestLog = PlaytestLog.new(LOG_PATH)
	assert_eq(_append(log, {"mode": "endless", "skin_set": "cs_neon_reef", "skin_pool": "pt_emerald_cove", "skin_fx": "fx_confetti_pop"}), OK, "a line with the ids given")
	var lines: PackedStringArray = log.read_lines()
	assert_eq(lines.size(), 2, "header and one line")
	var fields: PackedStringArray = lines[1].split(",")
	assert_eq(fields.size(), 46, "every column")
	assert_eq(fields.slice(43), PackedStringArray(["cs_neon_reef", "pt_emerald_cove", "fx_confetti_pop"]), "the given ids")
	# Without them the line reads the saved equipped skins (the test stand-in file).
	var saved: Dictionary = Skins.from_saved_progress().log_values()
	assert_eq(_append(log, {"mode": "endless"}), OK, "a line without the ids")
	fields = log.read_lines()[2].split(",")
	assert_eq(fields.slice(43), PackedStringArray([saved["skin_set"], saved["skin_pool"], saved["skin_fx"]]), "the saved equipped ids")
	var catalog: SkinCatalog = SkinCatalog.load_default()
	assert_eq(catalog.category_of(fields[43]), "creature_set", "skin_set is a creature set")
	assert_eq(catalog.category_of(fields[44]), "pool_theme", "skin_pool is a pool theme")
	assert_eq(catalog.category_of(fields[45]), "merge_effect", "skin_fx is a merge effect")
	_clean()
	return true


## An older file (the 43 columns of M5) is read and appended to without error.
func test_an_older_log_with_fewer_columns_still_reads() -> bool:
	_clean()
	var old_header: PackedStringArray = PlaytestLog.COLUMNS.slice(0, 43)
	var file: FileAccess = FileAccess.open(LOG_PATH, FileAccess.WRITE)
	file.store_csv_line(old_header)
	var old_line: PackedStringArray = []
	for column: String in old_header:
		old_line.append("0")
	file.store_csv_line(old_line)
	file.close()
	var log: PlaytestLog = PlaytestLog.new(LOG_PATH)
	assert_eq(log.read_lines().size(), 2, "the old file reads")
	assert_eq(_append(log, {"skin_set": "cs_classic", "skin_pool": "pt_classic", "skin_fx": "fx_classic"}), OK, "a new line appends")
	var lines: PackedStringArray = log.read_lines()
	assert_eq(lines.size(), 3, "three lines")
	assert_eq(lines[0].split(",").size(), 43, "the old header is kept")
	assert_eq(lines[1].split(",").size(), 43, "the old line is kept")
	assert_eq(lines[2].split(",").size(), 46, "the new line has the skin columns")
	_clean()
	return true
