class_name Skins
extends RefCounted
## The skin rules of m6-design.md sections 5 and 6 (task M6-07, no scene, no
## sound): what each card is, the one-tap buy that also equips, equip (Classic
## is the unequip), the earned skins of 5.3 and their "new" marks, the
## developer buttons of 8.2, and the equipped ids a game, the log and
## `CreatureTextures` read. It sits on a `ProgressStore` (the coins and the
## `[skins]` section) and the `SkinCatalog` of `data/skins.json`.
##
## Every action the design lists as a write saves the store before it returns,
## once: a purchase writes the coins, `own_<id>` and `eq_<category>` together
## (6.2, 8.2). A tap on a card never buys (6.1): selecting is the UI's, and
## nothing here changes on a selection. Nothing here touches a game rule, a
## score, a coin income or an ad (AC-17, AC-29, AC-30): the only number it
## changes is the balance, on a purchase.

## What the action button of a selected card shows (6.1, 6.2).
enum Action { EQUIP, EQUIPPED, BUY, CANT_AFFORD, LOCKED, UNKNOWN }

## What a tap on the action button did.
enum Result { BOUGHT, EQUIPPED, ALREADY_EQUIPPED, TOO_POOR, LOCKED, NOT_FOR_SALE, UNKNOWN }

## The playtest log columns (m6 10) and the category each one reports.
const LOG_SET: String = "skin_set"
const LOG_POOL: String = "skin_pool"
const LOG_FX: String = "skin_fx"
const LOG_CATEGORIES: Dictionary = {
	LOG_SET: SkinCatalog.CATEGORY_CREATURE_SET,
	LOG_POOL: SkinCatalog.CATEGORY_POOL_THEME,
	LOG_FX: SkinCatalog.CATEGORY_MERGE_EFFECT,
}

var store: ProgressStore
var catalog: SkinCatalog


func _init(progress: ProgressStore) -> void:
	store = progress
	catalog = progress.skin_catalog()


## The skins of the game's current progress file (the player's; the test
## stand-in under the test runner), read fresh.
static func from_saved_progress() -> Skins:
	var file_path: String = ProgressStore.TEST_RUN_PATH if PlaytestLog.is_test_run() else ProgressStore.SAVE_PATH
	return Skins.new(ProgressStore.load_from(Balance.load_default(), file_path))


# --- What the screen shows ---------------------------------------------------------

## The category ids with at least one card, in chip order (3.3, AC-4).
func categories() -> Array[String]:
	var result: Array[String] = []
	for category: String in catalog.category_ids():
		if not cards(category).is_empty():
			result.append(category)
	return result


## The cards of a category in file order (the default first): only skins whose
## art is in the build (6.3; the default always has a card).
func cards(category: String) -> Array[String]:
	var result: Array[String] = []
	for skin_id: String in catalog.ids_in(category):
		if catalog.is_default(skin_id) or catalog.has_art(skin_id):
			result.append(skin_id)
	return result


func is_owned(skin_id: String) -> bool:
	return store.is_skin_owned(skin_id)


func equipped(category: String) -> String:
	return store.equipped_skin(category)


func is_equipped(skin_id: String) -> bool:
	return catalog.has(skin_id) and equipped(catalog.category_of(skin_id)) == skin_id


## The coin price of a coin skin (from the data file, AC-26), 0 for any other.
func price(skin_id: String) -> int:
	return catalog.price(skin_id)


## The action button for a selected card (6.1, 6.2).
func action_for(skin_id: String) -> Action:
	if not catalog.has(skin_id):
		return Action.UNKNOWN
	if is_equipped(skin_id):
		return Action.EQUIPPED
	if is_owned(skin_id):
		return Action.EQUIP
	if catalog.is_coin(skin_id):
		return Action.BUY if store.coins >= price(skin_id) else Action.CANT_AFFORD
	return Action.LOCKED


## An earned skin's progress as (done, needed), "7 / 11" (6.1).
func earn_progress(skin_id: String) -> Vector2i:
	return store.skin_earn_progress(skin_id)


## True for an earned skin that is owned and whose "new" mark is not cleared.
func is_new(skin_id: String) -> bool:
	return catalog.is_earned(skin_id) and is_owned(skin_id) and not store.is_skin_seen(skin_id)


## The gold dot of the menu's Skins button (3.2): an earned skin is unlocked and
## unseen. A skin becoming affordable never gives one.
func has_unseen_earned() -> bool:
	for skin_id: String in catalog.earned_ids():
		if is_new(skin_id):
			return true
	return false


# --- Actions -----------------------------------------------------------------------

## The action button of a selected card: buys (and equips) a coin skin, equips
## an owned one. See `buy` and `equip`.
func press_action(skin_id: String) -> Result:
	if catalog.is_coin(skin_id) and not is_owned(skin_id):
		return buy(skin_id)
	return equip(skin_id)


## Buys a coin skin (6.2 step 2): with enough coins, the price is subtracted,
## the skin owned and equipped, saved in one write. Nothing changes otherwise.
func buy(skin_id: String) -> Result:
	if not catalog.has(skin_id):
		return Result.UNKNOWN
	if not catalog.is_coin(skin_id):
		return Result.NOT_FOR_SALE
	if is_owned(skin_id):
		return equip(skin_id)
	if store.coins < price(skin_id):
		return Result.TOO_POOR
	store.coins = maxi(store.coins - price(skin_id), 0)
	store.set_skin_owned(skin_id, true)
	store.equip_skin(skin_id)
	store.save()
	return Result.BOUGHT


## Equips an owned skin (6.2 step 4), saved at once. Equipping the default is
## the unequip. A coin skin not bought or an earned skin not earned is LOCKED.
func equip(skin_id: String) -> Result:
	if not catalog.has(skin_id):
		return Result.UNKNOWN
	if not is_owned(skin_id):
		return Result.LOCKED
	if is_equipped(skin_id):
		return Result.ALREADY_EQUIPPED
	store.equip_skin(skin_id)
	store.save()
	return Result.EQUIPPED


## Opening the Skins screen (3.2, 8.2): every earned skin that is unlocked and
## unseen is marked seen, saved in one write, and returned, so the screen can
## show their "new" marks until each is selected. Empty (and no write) when
## there is none.
func open_screen() -> Array[String]:
	var fresh: Array[String] = []
	for skin_id: String in catalog.earned_ids():
		if store.mark_skin_seen(skin_id):
			fresh.append(skin_id)
	if not fresh.is_empty():
		store.save()
	return fresh


# --- Developer buttons (8.2, debug builds only) -------------------------------------

func own_all() -> void:
	store.own_all_skins()
	store.save()


func unlock_all_earned() -> void:
	store.unlock_all_earned_skins()
	store.save()


func reset() -> void:
	store.reset_skins()
	store.save()


# --- What the game reads (6.2 step 8, 7.2, 10) --------------------------------------

## The equipped id per category id.
func equipped_ids() -> Dictionary:
	var result: Dictionary = {}
	for category: String in catalog.category_ids():
		result[category] = equipped(category)
	return result


## The three playtest log columns (m6 10): `skin_set`, `skin_pool`, `skin_fx`.
func log_values() -> Dictionary:
	var result: Dictionary = {}
	for column: String in LOG_CATEGORIES:
		result[column] = equipped(String(LOG_CATEGORIES[column]))
	return result


## The creature textures of the equipped set, Classic where its art is missing.
func creature_textures() -> CreatureTextures:
	return CreatureTextures.for_set(equipped(SkinCatalog.CATEGORY_CREATURE_SET), catalog)
