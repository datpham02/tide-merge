class_name ProgressStore
extends RefCounted
## Player progress (m2-design.md section 10), saved in `user://progress.cfg`:
## the coin balance, the owned power-ups, the Ocean Book entries and the
## start-inventory flag. This class only holds and stores the data; the rules
## (coin formula, purchase, unlock reward, start inventory) are in `Economy`.
##
## Layout version 2 (m3-design.md section 9) adds the level climb: per level
## the stars mask, the attempts and the failed attempts in a row (`[levels]`,
## keys `c_`, `t_`, `f_` + the id with `_`, e.g. `c_3_2`), the highest open
## level and the tiers whose bonus was paid (`[climb]`), the rule explainers
## already shown (`[rules_seen]`) and the last cleared daily (`[daily]`). The
## level rules (stars, coins, unlocks) are in `LevelRunner`. A version 1 file
## loads unchanged with these at their first-launch values; the next save
## writes version 2.
##
## Layout version 3 (m4-design.md section 8) adds the three M4 sections:
## `[aquarium]` (owned decor copies, paid backdrops, the active backdrop, the
## placements `p_n`, the trophies auto-placed once, the last tab), `[ads]`
## (the rewarded-ad counters of one local day, and the lifetime total) and
## `[leaderboard]` (the opt-in and the last accepted submissions). Trophies are
## not stored as owned: trophy n is owned while bit n - 1 of `tiers_paid` is
## set (2.5). The item ids and maxima come from `data/aquarium.json`. This
## class only stores and validates; buying, placing, ad offers and submissions
## are the rules of `Aquarium`, `AdOffers` and the leaderboard sync. A version
## 1 or 2 file loads unchanged with empty M4 sections; the next save writes
## version 3.
##
## Layout version 5 (m6-design.md section 8) adds `[skins]`: `own_<id>` for
## every coin skin of `data/skins.json`, `eq_<prefix>` (`eq_cs`, `eq_pt`,
## `eq_fx`) for the equipped skin of each category and `seen_<id>` for every
## earned skin. Earned skins are never stored as owned: they are owned while
## their condition holds (the Ocean Book complete, the Event Maps cleared,
## 5.3). An equipped id that is unknown, of another category or not owned is
## replaced by the category's default, silently. (The M5 build kept writing
## version 3 with the `[events]` section in it.) A version 1 to 4 file loads
## unchanged with the defaults equipped; the next save writes version 5. The
## skin rules (buy, equip, the write of each) are in `Skins`.
##
## Loading never fails: a missing or unreadable file, or one without
## `[meta] version`, falls back to `progress.cfg.bak`, then to the first-launch
## state (`source == SOURCE_NEW`). Values outside their range are clamped.
## Keys this version does not know are kept and written back.
##
## A save writes `progress.cfg.tmp`, copies the current good file to
## `progress.cfg.bak`, then renames the temporary file over `progress.cfg`.
## Tests pass their own path to `load_from`, never the real one.

const SAVE_PATH: String = "user://progress.cfg"
const TMP_SUFFIX: String = ".tmp"
const BAK_SUFFIX: String = ".bak"
## Layout version written by this build (m2 section 10.1, m3 section 9.1,
## m4 section 8.1, m6 section 8.1).
const VERSION: int = 5
## The progress file the game uses under the headless test runner (the
## stand-in of `_isolate_progress_in_tests` in `game.gd`), so a test that
## reads the equipped skins never reads the player's file.
const TEST_RUN_PATH: String = "user://test_run_progress.cfg"

const SECTION_META: String = "meta"
const SECTION_COINS: String = "coins"
const SECTION_POWERUPS: String = "powerups"
const SECTION_BOOK: String = "book"
const KEY_VERSION: String = "version"
const KEY_STARTER_GRANTED: String = "starter_granted"
const KEY_BALANCE: String = "balance"
const KEY_LIFETIME: String = "lifetime"
const KEY_DATE_PREFIX: String = "date_"
const KEY_COUNT_PREFIX: String = "count_"
const KEY_SEEN_PREFIX: String = "seen_"

const SECTION_LEVELS: String = "levels"
const SECTION_CLIMB: String = "climb"
const SECTION_RULES_SEEN: String = "rules_seen"
const SECTION_DAILY: String = "daily"
const SECTION_EVENTS: String = "events"
const KEY_SEEN: String = "seen"
## The id prefix of an Event Map ("E-01", m5 6.4).
const EVENT_PREFIX: String = "E-"
const KEY_STARS_PREFIX: String = "c_"
const KEY_ATTEMPTS_PREFIX: String = "t_"
const KEY_FAILS_PREFIX: String = "f_"
const KEY_UNLOCKED: String = "unlocked"
const KEY_TIERS_PAID: String = "tiers_paid"
const KEY_LAST_CLEARED: String = "last_cleared"

## Version 3 (m4 section 8.1).
const SECTION_AQUARIUM: String = "aquarium"
const SECTION_ADS: String = "ads"
const SECTION_LEADERBOARD: String = "leaderboard"
const KEY_BACKDROP: String = "backdrop"
const KEY_OWN_PREFIX: String = "own_"
const KEY_BACKDROP_PREFIX: String = "backdrop_"
const KEY_PLACED_COUNT: String = "placed_count"
const KEY_PLACEMENT_PREFIX: String = "p_"
const KEY_TROPHY_SEEN: String = "trophy_seen"
const KEY_TAB: String = "tab"
const KEY_DAY: String = "day"
const KEY_TOTAL: String = "total"
const KEY_OPTED_IN: String = "opted_in"
const KEY_SUBMITTED_PREFIX: String = "submitted_"
## Version 5 (m6 section 8.1); its keys use `own_`, `seen_` and the catalogue's
## `eq_<prefix>`.
const SECTION_SKINS: String = "skins"

## The catalogue the `[aquarium]` keys are checked against (m4 section 9).
const CATALOGUE_PATH: String = "res://data/aquarium.json"
const KIND_FLOOR: String = "floor"
const KIND_WATER: String = "water"
const KIND_BACKDROP: String = "backdrop"
## Placement coordinates are thousandths of the tank width and height (8.1).
const POSITION_MAX: int = 1000

## Rewarded-ad placements with a daily counter in `[ads]` (m4 6.2, 8.1).
const AD_REVIVE: String = "revive"
const AD_EXTRA_DROPS: String = "extra_drops"
const AD_CHEST: String = "chest"
const AD_PLACEMENTS: Array[String] = [AD_REVIVE, AD_EXTRA_DROPS, AD_CHEST]

## Leaderboard boards (m4 5.1, 5.6); each has a `submitted_<board>` key.
const BOARD_BEST: String = "best"
const BOARD_STARS: String = "stars"
const BOARDS: Array[String] = [BOARD_BEST, BOARD_STARS]
## Upper bound of the submitted values and the lifetime ad count (8.1).
const INT32_MAX: int = 2147483647

## Bits of a level's stars mask (m3 section 2.4, 9.1).
const STAR_CLEAR: int = 1
const STAR_NO_POWER_UPS: int = 2
const STAR_CALM_WATER: int = 4
const STARS_MASK_MAX: int = 7
## Upper bound of the attempt and fail counters (9.2).
const COUNT_MAX: int = 9999

## The rule explainers of the start card (m3 section 7.3, 9.1), in save order.
const RULE_TIDE: String = "tide"
const RULE_CURRENT: String = "current"
const RULE_TILT: String = "tilt"
const RULE_TIMER: String = "timer"
const RULE_SHARK: String = "shark"
const RULE_GIFT: String = "gift"
const RULES: Array[String] = [RULE_TIDE, RULE_CURRENT, RULE_TILT, RULE_TIMER, RULE_SHARK, RULE_GIFT]

const POWER_UP_POP: String = "pop"
const POWER_UP_SHRINK: String = "shrink"
const POWER_UP_WAVE: String = "wave"
## The M2 power-ups, in tray order (section 3.3). Each is a key of `[powerups]`.
const POWER_UPS: Array[String] = [POWER_UP_POP, POWER_UP_SHRINK, POWER_UP_WAVE]

## Where the loaded values came from.
const SOURCE_NEW: String = "new"
const SOURCE_FILE: String = "file"
const SOURCE_BACKUP: String = "backup"

## Coin balance, 0 to `coins_max`.
var coins: int = 0
## Total coins ever earned (statistics only).
var lifetime_coins: int = 0
## Owned count per power-up id, 0 to `powerup_max_held`.
var power_ups: Dictionary = {}
## Book entry per size; index 0 = size 1. An empty date means locked.
var book_dates: PackedStringArray = []
var book_counts: PackedInt32Array = []
var book_seen: Array[bool] = []
## True once the start inventory has been given (never given twice).
var starter_granted: bool = false
## Per level id ("3-2"): stars mask 0 to 7, attempts started, failed attempts
## in a row. Every level of the climb has an entry.
var level_stars: Dictionary = {}
var level_attempts: Dictionary = {}
var level_fails: Dictionary = {}
## Level index (1 = `1-1`) of the highest open level, 1 to the level count.
var unlocked: int = 1
## Bit mask of the tiers whose clear bonus has been paid (bit 0 = tier 1).
var tiers_paid: int = 0
## Rule id to true once its start-card explainer has been shown.
var rules_seen: Dictionary = {}
## ISO local date of the last cleared daily challenge, "" when none.
var daily_last_cleared: String = ""
## Event Maps (m5 6.4, 7.1): cleared flag, attempts and fails in a row by id ("E-01").
var event_cleared: Dictionary = {}
var event_attempts: Dictionary = {}
var event_fails: Dictionary = {}
## The Events tab has been opened since it unlocked (the "new" dot, m5 6.3).
var events_seen: bool = false
## Id of the active backdrop; always an owned one (the default when unsure).
var aquarium_backdrop: String = ""
## Bit mask of the trophies auto-placed once (bit n - 1 = trophy_n, 2.5).
var trophy_seen: int = 0
## Index of the last open tab of the aquarium (not required, 8.1).
var aquarium_tab: int = 0
## Local date ("YYYY-MM-DD") the `[ads]` day counters belong to, "" when none.
var ads_day: String = ""
## Rewarded ads granted on `ads_day`, all placements together.
var ads_total: int = 0
## Rewarded ads ever granted (statistics only).
var ads_lifetime: int = 0
## True once the player has signed in to the leaderboard (m4 5.3).
var leaderboard_opted_in: bool = false
## The `[skins]` section (m6 8.1): owned flag per coin skin id, equipped id per
## category id, "new" mark cleared per earned skin id.
var _skins_owned: Dictionary = {}
var _skins_equipped: Dictionary = {}
var _skins_seen: Dictionary = {}
var _skin_catalog: SkinCatalog = null
var path: String = SAVE_PATH
## SOURCE_NEW, SOURCE_FILE or SOURCE_BACKUP.
var source: String = SOURCE_NEW

var _coins_max: int = 0
var _max_held: int = 0
var _sizes: int = 0
var _tiers: int = 0
var _per_tier: int = 0
var _event_count: int = 0
var _event_unlock_index: int = 0
var _event_coins: PackedInt32Array = PackedInt32Array()
var _max_placed: int = 0
## Daily cap per ad placement id, and the global one (m4 section 9).
var _ad_caps: Dictionary = {}
var _ads_per_day_max: int = 0
## The catalogue of `data/aquarium.json`: decor id -> max_owned (kinds floor
## and water, no trophy), decor id -> kind, the paid backdrops in file order,
## the default backdrop, trophy id -> tier, and the number of tabs.
var _decor_max: Dictionary = {}
var _decor_kind: Dictionary = {}
var _decor_ids: Array[String] = []
var _paid_backdrops: Array[String] = []
var _default_backdrop: String = ""
var _trophy_tier: Dictionary = {}
var _trophy_ids: Array[String] = []
var _tab_count: int = 0
## Owned copies per decor id, owned flag per paid backdrop id.
var _owned: Dictionary = {}
var _backdrops_owned: Dictionary = {}
## The placements in draw order: {"id": String, "x": int, "y": int}.
var _placements: Array[Dictionary] = []
## Granted count on `ads_day` per placement of `AD_PLACEMENTS`.
var _ad_counts: Dictionary = {}
## Last accepted value per board of `BOARDS`.
var _submitted: Dictionary = {}
## The last loaded file, so unknown sections and keys survive a save.
var _config: ConfigFile = ConfigFile.new()
var _version: int = VERSION


func _init(balance: Balance = null, file_path: String = SAVE_PATH, catalogue_path: String = CATALOGUE_PATH, skins_path: String = SkinCatalog.PATH) -> void:
	path = file_path
	_skin_catalog = SkinCatalog.load_default() if skins_path == SkinCatalog.PATH else SkinCatalog.load_from(skins_path)
	if balance == null:
		balance = Balance.load_default()
	_coins_max = balance.get_int("coins_max")
	_max_held = balance.get_int("powerup_max_held")
	_sizes = balance.max_size()
	_tiers = maxi(balance.get_int("level_tiers"), 0)
	_per_tier = maxi(balance.get_int("levels_per_tier"), 0)
	_max_placed = maxi(balance.get_int("aquarium_max_placed"), 0)
	if balance.has("event_per_band") and balance.has("event_hazard_cap"):
		_event_count = maxi(balance.get_int("event_per_band"), 0) * balance.get_int_array("event_hazard_cap").size()
	if balance.has("event_clear_coins"):
		_event_coins = balance.get_int_array("event_clear_coins")
	if balance.has("event_unlock_level"):
		_event_unlock_index = _climb_index(balance.get_string("event_unlock_level"))
	_ads_per_day_max = maxi(balance.get_int("ads_per_day_max"), 0)
	_ad_caps = {
		AD_REVIVE: maxi(balance.get_int("revive_per_day"), 0),
		AD_EXTRA_DROPS: maxi(balance.get_int("extra_drops_per_day"), 0),
		AD_CHEST: maxi(balance.get_int("chest_per_day"), 0),
	}
	_load_catalogue(catalogue_path)
	_reset_values()


## Loads `file_path` (or its backup), or returns the first-launch state.
static func load_from(balance: Balance, file_path: String = SAVE_PATH, catalogue_path: String = CATALOGUE_PATH, skins_path: String = SkinCatalog.PATH) -> ProgressStore:
	var store: ProgressStore = ProgressStore.new(balance, file_path, catalogue_path, skins_path)
	if store._read(file_path):
		store.source = SOURCE_FILE
	elif store._read(file_path + BAK_SUFFIX):
		store.source = SOURCE_BACKUP
	return store


## Number of book entries (one per creature size).
func size_count() -> int:
	return _sizes


func power_up_count(power_up: String) -> int:
	return int(power_ups.get(power_up, 0))


func is_unlocked(size: int) -> bool:
	return _has_size(size) and not book_dates[size - 1].is_empty()


## ISO local date of the first unlock, "" when locked.
func unlock_date(size: int) -> String:
	return book_dates[size - 1] if _has_size(size) else ""


func book_count(size: int) -> int:
	return book_counts[size - 1] if _has_size(size) else 0


func is_seen(size: int) -> bool:
	return book_seen[size - 1] if _has_size(size) else false


## Entries unlocked so far (the "n / 11" of the book).
func unlocked_count() -> int:
	var total: int = 0
	for date: String in book_dates:
		if not date.is_empty():
			total += 1
	return total


## True while an unlocked entry has not been opened (the menu Book dot).
func has_unseen() -> bool:
	for index: int in _sizes:
		if not book_dates[index].is_empty() and not book_seen[index]:
			return true
	return false


## Marks an unlocked entry as opened; returns true when that changed it.
## The caller saves when the book closes (section 10.1).
func mark_seen(size: int) -> bool:
	if not is_unlocked(size) or book_seen[size - 1]:
		return false
	book_seen[size - 1] = true
	return true


## Number of levels in the climb (`level_tiers` × `levels_per_tier`).
func level_count() -> int:
	return _tiers * _per_tier


## The level ids of the climb in index order ("1-1", "1-2", ... "8-5" with
## the M5 data).
func level_ids() -> Array[String]:
	var ids: Array[String] = []
	for tier: int in range(1, _tiers + 1):
		for number: int in range(1, _per_tier + 1):
			ids.append("%d-%d" % [tier, number])
	return ids


func has_level(level_id: String) -> bool:
	return level_stars.has(level_id)


func stars_mask(level_id: String) -> int:
	return int(level_stars.get(level_id, 0))


func attempts(level_id: String) -> int:
	return int(level_attempts.get(level_id, 0))


func fails_in_a_row(level_id: String) -> int:
	return int(level_fails.get(level_id, 0))


func is_cleared(level_id: String) -> bool:
	return (stars_mask(level_id) & STAR_CLEAR) != 0


## Stars earned over the whole climb (the n of "★ n / 120", m3 7.1 and m5
## 7.2; the maximum is 3 × `level_count()`).
func total_stars() -> int:
	var total: int = 0
	for mask: Variant in level_stars.values():
		var bits: int = int(mask)
		while bits > 0:
			total += bits & 1
			bits >>= 1
	return total


func is_tier_paid(tier: int) -> bool:
	return tier >= 1 and (tiers_paid & (1 << (tier - 1))) != 0


func is_rule_seen(rule: String) -> bool:
	return bool(rules_seen.get(rule, false))


## The developer "Clear level progress" (m3 9.3): `[levels]`, `[climb]`,
## `[daily]` and `[rules_seen]` back to the first-launch state in memory.
## Coins, power-ups, the book and the rest of the aquarium are kept; the
## trophies go with `tiers_paid` (m4 2.5), so their placements are dropped.
## The caller saves.
func clear_level_progress() -> void:
	_reset_level_values()
	_drop_unowned_trophy_placements()


## The developer "Unlock all levels" (m3 9.3): every level open, nothing else
## (no stars, no coins). The caller saves.
func unlock_all_levels() -> void:
	unlocked = maxi(level_count(), 1)


# --- [events] (m5 6.2, 6.5, 7.1, 7.2) ----------------------------------------

## The Event Map ids in number order ("E-01" first).
func event_ids() -> Array[String]:
	var ids: Array[String] = []
	for number: int in range(1, _event_count + 1):
		ids.append("%s%02d" % [EVENT_PREFIX, number])
	return ids


func has_event(event_id: String) -> bool:
	return event_cleared.has(event_id)


func event_count() -> int:
	return _event_count


## The Events tab is open once the unlock level is cleared: `unlocked` is above
## its index (m5 6.2). Nothing is saved for it; "Unlock all levels" opens it too.
func events_unlocked() -> bool:
	return _event_unlock_index > 0 and unlocked > _event_unlock_index


func is_event_cleared(event_id: String) -> bool:
	return bool(event_cleared.get(event_id, false))


## Maps cleared (the n of "n / 12").
func events_cleared_count() -> int:
	var total: int = 0
	for value: Variant in event_cleared.values():
		if bool(value):
			total += 1
	return total


func event_attempts_of(event_id: String) -> int:
	return int(event_attempts.get(event_id, 0))


func event_fails_in_a_row(event_id: String) -> int:
	return int(event_fails.get(event_id, 0))


## The first-clear coins of a map (`event_clear_coins[number - 1]`), 0 for an unknown id.
func event_clear_coins(event_id: String) -> int:
	var index: int = event_ids().find(event_id)
	return _event_coins[index] if index >= 0 and index < _event_coins.size() else 0


## The "new" dot of the Events tab and the menu Levels button: the tab is open
## and has not been opened yet (m5 6.3).
func has_new_events() -> bool:
	return events_unlocked() and not events_seen


## Opening the Events tab the first time; true when that changed it. The caller saves.
func mark_events_seen() -> bool:
	if not events_unlocked() or events_seen:
		return false
	events_seen = true
	return true


## A map attempt starts: `t_E_nn` + 1. The caller saves.
func record_event_start(event_id: String) -> void:
	if has_event(event_id):
		event_attempts[event_id] = mini(event_attempts_of(event_id) + 1, COUNT_MAX)


## A map attempt failed: `f_E_nn` + 1. The caller saves.
func record_event_fail(event_id: String) -> void:
	if has_event(event_id):
		event_fails[event_id] = mini(event_fails_in_a_row(event_id) + 1, COUNT_MAX)


## A map is cleared (m5 7.2): the flag, `f_E_nn` = 0 and the first-clear coins in
## one write. A flag that is already set pays 0. Adds no star, trophy or `unlocked`.
## Returns the coins paid.
func record_event_clear(event_id: String) -> int:
	if not has_event(event_id):
		return 0
	var paid: int = 0
	if not is_event_cleared(event_id):
		paid = event_clear_coins(event_id)
		coins = clampi(coins + paid, 0, _coins_max)
		lifetime_coins += paid
	event_cleared[event_id] = true
	event_fails[event_id] = 0
	save()
	return paid


## The level index (1-based) of a climb id such as "3-5", 0 when it is not one.
func _climb_index(level_id: String) -> int:
	return level_ids().find(level_id) + 1


# --- [aquarium] (m4 sections 2.2 to 2.6, 8.1) --------------------------------

## The purchasable decor ids (kinds floor and water) in catalogue order.
func decor_ids() -> Array[String]:
	return _decor_ids.duplicate()


## The paid backdrop ids in catalogue order (the default is not one).
func paid_backdrop_ids() -> Array[String]:
	return _paid_backdrops.duplicate()


## The backdrop owned and active on a new install (Blue Lagoon).
func default_backdrop() -> String:
	return _default_backdrop


## The trophy ids in catalogue order (trophy_1 to trophy_8).
func trophy_ids() -> Array[String]:
	return _trophy_ids.duplicate()


func is_decor(item_id: String) -> bool:
	return _decor_max.has(item_id)


func is_trophy(item_id: String) -> bool:
	return _trophy_tier.has(item_id)


func is_backdrop(item_id: String) -> bool:
	return item_id == _default_backdrop or _paid_backdrops.has(item_id)


## "floor" or "water" for a decor item or a trophy (trophies stand on the
## sand), "" for anything else.
func item_kind(item_id: String) -> String:
	if is_trophy(item_id):
		return KIND_FLOOR
	return String(_decor_kind.get(item_id, ""))


## The most copies of a decor item that can be owned, 0 for an unknown id.
func max_owned(item_id: String) -> int:
	return int(_decor_max.get(item_id, 0))


## Owned copies of a decor item, placed or in storage.
func owned_count(item_id: String) -> int:
	return int(_owned.get(item_id, 0))


## Sets the owned copies of a decor item, clamped to 0 to its max. Placements
## beyond the new count are removed (last placed first). False for an id that
## is not purchasable decor.
func set_owned_count(item_id: String, count: int) -> bool:
	if not is_decor(item_id):
		return false
	_owned[item_id] = clampi(count, 0, max_owned(item_id))
	while placed_count_of(item_id) > owned_count(item_id):
		for index: int in range(_placements.size() - 1, -1, -1):
			if _placements[index]["id"] == item_id:
				_placements.remove_at(index)
				break
	return true


## The tier (1 to `level_tiers`) a trophy id belongs to, 0 for anything else.
func trophy_tier(item_id: String) -> int:
	return int(_trophy_tier.get(item_id, 0))


## A trophy is owned if and only if its tier's bit of `tiers_paid` is set (2.5).
func is_trophy_owned(item_id: String) -> bool:
	return is_trophy(item_id) and is_tier_paid(trophy_tier(item_id))


## The default backdrop is always owned; a paid one once bought.
func is_backdrop_owned(item_id: String) -> bool:
	if item_id == _default_backdrop and not item_id.is_empty():
		return true
	return bool(_backdrops_owned.get(item_id, false))


## Marks a paid backdrop owned or not. Losing the active one makes the default
## active. False for an id that is not a paid backdrop.
func set_backdrop_owned(item_id: String, owned: bool) -> bool:
	if not _paid_backdrops.has(item_id):
		return false
	_backdrops_owned[item_id] = owned
	if not is_backdrop_owned(aquarium_backdrop):
		aquarium_backdrop = _default_backdrop
	return true


## Makes an owned backdrop the active one; false (nothing changed) otherwise.
func set_active_backdrop(item_id: String) -> bool:
	if not is_backdrop(item_id) or not is_backdrop_owned(item_id):
		return false
	aquarium_backdrop = item_id
	return true


## A copy of the placements in draw order, each {"id", "x", "y"} with x and y
## in thousandths of the tank (y means nothing for a floor item).
func placements() -> Array[Dictionary]:
	var copy: Array[Dictionary] = []
	for placement: Dictionary in _placements:
		copy.append(placement.duplicate())
	return copy


func placement_count() -> int:
	return _placements.size()


## Placed copies of one id.
func placed_count_of(item_id: String) -> int:
	var total: int = 0
	for placement: Dictionary in _placements:
		if placement["id"] == item_id:
			total += 1
	return total


## Placed purchased items (trophies are not counted, 2.2).
func placed_decor_count() -> int:
	var total: int = 0
	for placement: Dictionary in _placements:
		if is_decor(String(placement["id"])):
			total += 1
	return total


## The most purchased items placed at once (`aquarium_max_placed`).
func max_placed() -> int:
	return _max_placed


## True when one more copy of `item_id` may be placed by the save's rules: a
## decor id with a copy in storage while fewer than `max_placed` decor items
## are placed, or an owned trophy that is not placed yet.
func can_place(item_id: String) -> bool:
	if is_decor(item_id):
		return placed_count_of(item_id) < owned_count(item_id) and placed_decor_count() < _max_placed
	if is_trophy(item_id):
		return is_trophy_owned(item_id) and placed_count_of(item_id) == 0
	return false


## Adds a placement at the end of the draw order, position clamped inside the
## tank. Returns its index, or -1 (nothing changed) when `can_place` is false.
func add_placement(item_id: String, x: int, y: int) -> int:
	if not can_place(item_id):
		return -1
	_placements.append({"id": item_id, "x": clampi(x, 0, POSITION_MAX), "y": clampi(y, 0, POSITION_MAX)})
	return _placements.size() - 1


## Moves a placement, position clamped inside the tank; false for a bad index.
func move_placement(index: int, x: int, y: int) -> bool:
	if index < 0 or index >= _placements.size():
		return false
	_placements[index]["x"] = clampi(x, 0, POSITION_MAX)
	_placements[index]["y"] = clampi(y, 0, POSITION_MAX)
	return true


## Removes a placement (put away); the item stays owned. False for a bad index.
func remove_placement(index: int) -> bool:
	if index < 0 or index >= _placements.size():
		return false
	_placements.remove_at(index)
	return true


func is_trophy_seen(tier: int) -> bool:
	return tier >= 1 and (trophy_seen & (1 << (tier - 1))) != 0


func set_trophy_seen(tier: int) -> void:
	if tier >= 1 and tier <= _tiers:
		trophy_seen |= 1 << (tier - 1)


# --- [ads] (m4 sections 6.1, 6.2, 8.1) ---------------------------------------

## The daily cap of a placement (`revive_per_day`, `extra_drops_per_day`,
## `chest_per_day`), 0 for an unknown one.
func ad_cap(placement: String) -> int:
	return int(_ad_caps.get(placement, 0))


## The global daily cap (`ads_per_day_max`).
func ads_cap() -> int:
	return _ads_per_day_max


## Starts a new ad day when `today` differs from `ads_day`, in either
## direction (6.1 rule 7): the day counters go to 0. True when it reset them.
func roll_ads_day(today: String) -> bool:
	if ads_day == today:
		return false
	ads_day = today
	ads_total = 0
	for placement: String in AD_PLACEMENTS:
		_ad_counts[placement] = 0
	return true


## Rewards of one placement granted on `today` (0 when the saved day differs).
func ads_granted_on(placement: String, today: String) -> int:
	if ads_day != today:
		return 0
	return int(_ad_counts.get(placement, 0))


## Rewards of all placements granted on `today` (0 when the saved day differs).
func ads_total_on(today: String) -> int:
	return ads_total if ads_day == today else 0


## Counts one granted reward of `placement` on `today` (6.1 rule 4): rolls the
## day, then raises the placement count, the day total (each capped) and the
## lifetime count. False (nothing changed) for an unknown placement. Whether
## an ad may be offered is `AdOffers`'s rule, not checked here.
func record_ad_reward(placement: String, today: String) -> bool:
	if not AD_PLACEMENTS.has(placement):
		return false
	roll_ads_day(today)
	_ad_counts[placement] = mini(int(_ad_counts[placement]) + 1, ad_cap(placement))
	ads_total = mini(ads_total + 1, _ads_per_day_max)
	ads_lifetime = mini(ads_lifetime + 1, INT32_MAX)
	return true


## The developer "Reset ad counters" (8.1): the day counters back to 0 and no
## day. The lifetime count is kept. The caller saves.
func reset_ad_counters() -> void:
	ads_day = ""
	ads_total = 0
	for placement: String in AD_PLACEMENTS:
		_ad_counts[placement] = 0


# --- [leaderboard] (m4 sections 5.2, 5.3, 8.1) -------------------------------

## The last value the service accepted for `board` ("best" or "stars").
func submitted_value(board: String) -> int:
	return int(_submitted.get(board, 0))


## Records the value the service accepted for `board`, clamped to 0 to
## 2,147,483,647. False (nothing changed) for an unknown board.
func set_submitted_value(board: String, value: int) -> bool:
	if not BOARDS.has(board):
		return false
	_submitted[board] = clampi(value, 0, INT32_MAX)
	return true


# --- [skins] (m6 sections 5.3, 6.2, 8.1, 8.2) --------------------------------

## The skin catalogue the `[skins]` keys are checked against.
func skin_catalog() -> SkinCatalog:
	return _skin_catalog


## A default skin is always owned; a coin skin once bought (`own_<id>`); an
## earned skin while its condition holds (5.3). False for an unknown id.
func is_skin_owned(skin_id: String) -> bool:
	if not _skin_catalog.has(skin_id):
		return false
	match _skin_catalog.sold_for(skin_id):
		SkinCatalog.SOLD_DEFAULT:
			return true
		SkinCatalog.SOLD_COINS:
			return bool(_skins_owned.get(skin_id, false))
		SkinCatalog.SOLD_EARNED:
			return is_skin_earned(skin_id)
	return false


## Marks a coin skin owned or not (a purchase, the developer buttons). Losing the
## equipped one equips the default of its category. False (nothing changed) for
## an id that is not a coin skin. The caller saves.
func set_skin_owned(skin_id: String, owned: bool) -> bool:
	if not _skin_catalog.is_coin(skin_id):
		return false
	_skins_owned[skin_id] = owned
	return true


## True when an earned skin's condition holds, from the saves the game already
## keeps (5.3): `book_complete` = all book entries unlocked; `events_cleared` =
## at least `count` Event Maps cleared. False for any other id or rule.
func is_skin_earned(skin_id: String) -> bool:
	var progress: Vector2i = skin_earn_progress(skin_id)
	return progress.y > 0 and progress.x >= progress.y


## The progress of an earned skin's condition as (done, needed): (7, 11) for the
## book, (5, 12) for the Event Maps (6.1, "7 / 11"). (0, 0) for anything else.
func skin_earn_progress(skin_id: String) -> Vector2i:
	if not _skin_catalog.is_earned(skin_id):
		return Vector2i.ZERO
	match _skin_catalog.earn_rule(skin_id):
		SkinCatalog.RULE_BOOK_COMPLETE:
			return Vector2i(unlocked_count(), _sizes)
		SkinCatalog.RULE_EVENTS_CLEARED:
			var needed: int = _skin_catalog.earn_count(skin_id)
			return Vector2i(mini(events_cleared_count(), needed), needed)
	return Vector2i.ZERO


## The equipped skin of a category: the saved id while it is known, of this
## category and owned; the category's default otherwise (8.2). So an earned
## skin that stopped being owned (Clear level progress) is never returned.
## "" for an unknown category.
func equipped_skin(category: String) -> String:
	var skin_id: String = str(_skins_equipped.get(category, ""))
	if _is_equippable(skin_id, category):
		return skin_id
	return _skin_catalog.default_of(category)


## Equips an owned skin in its category; false (nothing changed) for an
## unknown or unowned id. Equipping the default is the unequip (6.2). The
## caller saves.
func equip_skin(skin_id: String) -> bool:
	var category: String = _skin_catalog.category_of(skin_id)
	if not _is_equippable(skin_id, category):
		return false
	_skins_equipped[category] = skin_id
	return true


## True once the "new" mark of an earned skin has been cleared (8.1 `seen_<id>`).
func is_skin_seen(skin_id: String) -> bool:
	return bool(_skins_seen.get(skin_id, false))


## Clears the "new" mark of an earned skin that is owned; true when that changed
## it. The caller saves.
func mark_skin_seen(skin_id: String) -> bool:
	if not _skin_catalog.is_earned(skin_id) or not is_skin_owned(skin_id) or is_skin_seen(skin_id):
		return false
	_skins_seen[skin_id] = true
	return true


## The developer "Own all skins" (8.2): every `own_` set; earned conditions are
## not touched. The caller saves.
func own_all_skins() -> void:
	for skin_id: String in _skin_catalog.coin_ids():
		_skins_owned[skin_id] = true


## The developer "Unlock all earned skins" (8.2): makes the saves' conditions
## hold, as "Unlock all levels" does, for the skins only: every locked book
## entry is unlocked on `date` (no coins, no count) and the Event Maps an
## `events_cleared` rule needs are cleared (no coins). The caller saves.
func unlock_all_earned_skins(date: String = "") -> void:
	if date.is_empty():
		date = Time.get_date_string_from_system()
	for skin_id: String in _skin_catalog.earned_ids():
		match _skin_catalog.earn_rule(skin_id):
			SkinCatalog.RULE_BOOK_COMPLETE:
				for index: int in _sizes:
					if book_dates[index].is_empty():
						book_dates[index] = date
			SkinCatalog.RULE_EVENTS_CLEARED:
				var ids: Array[String] = event_ids()
				var index: int = 0
				while events_cleared_count() < _skin_catalog.earn_count(skin_id) and index < ids.size():
					event_cleared[ids[index]] = true
					index += 1


## The developer "Reset skins" (8.2): `[skins]` only, back to the first-launch
## state (keys of unknown ids go too). The caller saves.
func reset_skins() -> void:
	if _config.has_section(SECTION_SKINS):
		_config.erase_section(SECTION_SKINS)
	_reset_skin_values()


func _is_equippable(skin_id: String, category: String) -> bool:
	return not skin_id.is_empty() and _skin_catalog.has(skin_id) \
			and _skin_catalog.category_of(skin_id) == category and is_skin_owned(skin_id)


func _reset_skin_values() -> void:
	_skins_owned = {}
	for skin_id: String in _skin_catalog.coin_ids():
		_skins_owned[skin_id] = false
	_skins_equipped = {}
	for category: String in _skin_catalog.category_ids():
		_skins_equipped[category] = _skin_catalog.default_of(category)
	_skins_seen = {}
	for skin_id: String in _skin_catalog.earned_ids():
		_skins_seen[skin_id] = false


## `[skins]` with the clamps of m6 8.2: booleans clamped, an `eq_` that names an
## unknown id, a skin of another category or one that is not owned becomes the
## default. Keys of ids this build does not know stay in the file, ignored.
func _read_skins(config: ConfigFile) -> void:
	for skin_id: String in _skin_catalog.coin_ids():
		_skins_owned[skin_id] = _to_bool(config.get_value(SECTION_SKINS, KEY_OWN_PREFIX + skin_id, false), false)
	for skin_id: String in _skin_catalog.earned_ids():
		_skins_seen[skin_id] = _to_bool(config.get_value(SECTION_SKINS, KEY_SEEN_PREFIX + skin_id, false), false)
	for category: String in _skin_catalog.category_ids():
		var value: Variant = config.get_value(SECTION_SKINS, _skin_catalog.equip_key(category), "")
		var skin_id: String = value if value is String else ""
		_skins_equipped[category] = skin_id if _is_equippable(skin_id, category) else _skin_catalog.default_of(category)


## The version 5 section (m6 8.1): one `own_` per coin skin, one `eq_` per
## category (always a valid, owned id), one `seen_` per earned skin.
func _write_skins_section(config: ConfigFile) -> void:
	for skin_id: String in _skin_catalog.coin_ids():
		config.set_value(SECTION_SKINS, KEY_OWN_PREFIX + skin_id, bool(_skins_owned.get(skin_id, false)))
	for category: String in _skin_catalog.category_ids():
		config.set_value(SECTION_SKINS, _skin_catalog.equip_key(category), equipped_skin(category))
	for skin_id: String in _skin_catalog.earned_ids():
		config.set_value(SECTION_SKINS, KEY_SEEN_PREFIX + skin_id, is_skin_seen(skin_id))


## Writes the progress atomically (tmp file, backup, rename).
func save() -> Error:
	var config: ConfigFile = _config
	config.set_value(SECTION_META, KEY_VERSION, maxi(_version, VERSION))
	config.set_value(SECTION_META, KEY_STARTER_GRANTED, starter_granted)
	config.set_value(SECTION_COINS, KEY_BALANCE, coins)
	config.set_value(SECTION_COINS, KEY_LIFETIME, lifetime_coins)
	for power_up: String in POWER_UPS:
		config.set_value(SECTION_POWERUPS, power_up, power_up_count(power_up))
	for index: int in _sizes:
		var size: int = index + 1
		config.set_value(SECTION_BOOK, KEY_DATE_PREFIX + str(size), book_dates[index])
		config.set_value(SECTION_BOOK, KEY_COUNT_PREFIX + str(size), book_counts[index])
		config.set_value(SECTION_BOOK, KEY_SEEN_PREFIX + str(size), book_seen[index])
	for level_id: String in level_ids():
		var key: String = level_key(level_id)
		config.set_value(SECTION_LEVELS, KEY_STARS_PREFIX + key, clampi(stars_mask(level_id), 0, STARS_MASK_MAX))
		config.set_value(SECTION_LEVELS, KEY_ATTEMPTS_PREFIX + key, clampi(attempts(level_id), 0, COUNT_MAX))
		config.set_value(SECTION_LEVELS, KEY_FAILS_PREFIX + key, clampi(fails_in_a_row(level_id), 0, COUNT_MAX))
	config.set_value(SECTION_CLIMB, KEY_UNLOCKED, clampi(unlocked, 1, maxi(level_count(), 1)))
	config.set_value(SECTION_CLIMB, KEY_TIERS_PAID, clampi(tiers_paid, 0, _tiers_mask_max()))
	for rule: String in RULES:
		config.set_value(SECTION_RULES_SEEN, rule, is_rule_seen(rule))
	config.set_value(SECTION_DAILY, KEY_LAST_CLEARED, daily_last_cleared)
	config.set_value(SECTION_EVENTS, KEY_SEEN, events_seen)
	for event_id: String in event_ids():
		var event_key: String = level_key(event_id)
		config.set_value(SECTION_EVENTS, KEY_STARS_PREFIX + event_key, is_event_cleared(event_id))
		config.set_value(SECTION_EVENTS, KEY_ATTEMPTS_PREFIX + event_key, clampi(event_attempts_of(event_id), 0, COUNT_MAX))
		config.set_value(SECTION_EVENTS, KEY_FAILS_PREFIX + event_key, clampi(event_fails_in_a_row(event_id), 0, COUNT_MAX))
	_write_m4_sections(config)
	_write_skins_section(config)
	var tmp_path: String = path + TMP_SUFFIX
	var err: Error = config.save(tmp_path)
	if err != OK:
		push_error("ProgressStore: cannot write %s (%s)" % [tmp_path, error_string(err)])
		return err
	if _is_valid_file(path):
		err = DirAccess.copy_absolute(path, path + BAK_SUFFIX)
		if err != OK:
			push_error("ProgressStore: cannot back up %s (%s)" % [path, error_string(err)])
	err = DirAccess.rename_absolute(tmp_path, path)
	if err != OK and FileAccess.file_exists(path):
		# Some platforms do not rename over an existing file. The backup
		# holds the last good copy for the moment the file is missing.
		DirAccess.remove_absolute(path)
		err = DirAccess.rename_absolute(tmp_path, path)
	if err != OK:
		push_error("ProgressStore: cannot replace %s (%s)" % [path, error_string(err)])
	return err


## The three version 3 sections (m4 8.1). Old `p_n` keys past the current
## placements are removed; other unknown keys of these sections are kept.
func _write_m4_sections(config: ConfigFile) -> void:
	config.set_value(SECTION_AQUARIUM, KEY_BACKDROP, aquarium_backdrop if is_backdrop_owned(aquarium_backdrop) else _default_backdrop)
	for item_id: String in _decor_ids:
		config.set_value(SECTION_AQUARIUM, KEY_OWN_PREFIX + item_id, clampi(owned_count(item_id), 0, max_owned(item_id)))
	for item_id: String in _paid_backdrops:
		config.set_value(SECTION_AQUARIUM, KEY_BACKDROP_PREFIX + item_id, is_backdrop_owned(item_id))
	if config.has_section(SECTION_AQUARIUM):
		for key: String in config.get_section_keys(SECTION_AQUARIUM):
			if _placement_number(key) > 0:
				config.erase_section_key(SECTION_AQUARIUM, key)
	config.set_value(SECTION_AQUARIUM, KEY_PLACED_COUNT, _placements.size())
	for index: int in _placements.size():
		var placement: Dictionary = _placements[index]
		config.set_value(SECTION_AQUARIUM, KEY_PLACEMENT_PREFIX + str(index + 1),
				"%s,%d,%d" % [placement["id"], placement["x"], placement["y"]])
	config.set_value(SECTION_AQUARIUM, KEY_TROPHY_SEEN, clampi(trophy_seen, 0, _tiers_mask_max()))
	config.set_value(SECTION_AQUARIUM, KEY_TAB, clampi(aquarium_tab, 0, maxi(_tab_count - 1, 0)))
	config.set_value(SECTION_ADS, KEY_DAY, ads_day)
	config.set_value(SECTION_ADS, KEY_TOTAL, clampi(ads_total, 0, _ads_per_day_max))
	for placement_id: String in AD_PLACEMENTS:
		config.set_value(SECTION_ADS, placement_id, clampi(int(_ad_counts.get(placement_id, 0)), 0, ad_cap(placement_id)))
	config.set_value(SECTION_ADS, KEY_LIFETIME, clampi(ads_lifetime, 0, INT32_MAX))
	config.set_value(SECTION_LEADERBOARD, KEY_OPTED_IN, leaderboard_opted_in)
	for board: String in BOARDS:
		config.set_value(SECTION_LEADERBOARD, KEY_SUBMITTED_PREFIX + board, submitted_value(board))


## Deletes the file, its backup and any temporary file, and returns this
## store to the first-launch state in memory (the developer "Reset progress",
## section 10.3; with it the aquarium, the ad counters and the leaderboard
## opt-in, m4 8.1). Nothing is written.
func delete_files() -> void:
	for file_path: String in [path, path + BAK_SUFFIX, path + TMP_SUFFIX]:
		if FileAccess.file_exists(file_path):
			DirAccess.remove_absolute(file_path)
	_config = ConfigFile.new()
	_version = VERSION
	source = SOURCE_NEW
	_reset_values()


func _reset_values() -> void:
	coins = 0
	lifetime_coins = 0
	starter_granted = false
	power_ups = {}
	for power_up: String in POWER_UPS:
		power_ups[power_up] = 0
	book_dates = []
	book_counts = []
	book_seen = []
	book_dates.resize(_sizes)
	book_counts.resize(_sizes)
	book_seen.resize(_sizes)
	for index: int in _sizes:
		book_dates[index] = ""
		book_counts[index] = 0
		book_seen[index] = false
	_reset_level_values()
	_reset_m4_values()
	_reset_skin_values()


func _reset_m4_values() -> void:
	aquarium_backdrop = _default_backdrop
	_owned = {}
	for item_id: String in _decor_ids:
		_owned[item_id] = 0
	_backdrops_owned = {}
	for item_id: String in _paid_backdrops:
		_backdrops_owned[item_id] = false
	_placements = []
	trophy_seen = 0
	aquarium_tab = 0
	ads_day = ""
	ads_total = 0
	ads_lifetime = 0
	_ad_counts = {}
	for placement: String in AD_PLACEMENTS:
		_ad_counts[placement] = 0
	leaderboard_opted_in = false
	_submitted = {}
	for board: String in BOARDS:
		_submitted[board] = 0


func _reset_level_values() -> void:
	level_stars = {}
	level_attempts = {}
	level_fails = {}
	for level_id: String in level_ids():
		level_stars[level_id] = 0
		level_attempts[level_id] = 0
		level_fails[level_id] = 0
	unlocked = 1
	tiers_paid = 0
	rules_seen = {}
	for rule: String in RULES:
		rules_seen[rule] = false
	daily_last_cleared = ""
	event_cleared = {}
	event_attempts = {}
	event_fails = {}
	events_seen = false
	for event_id: String in event_ids():
		event_cleared[event_id] = false
		event_attempts[event_id] = 0
		event_fails[event_id] = 0


## The id as it appears in a key: "3-2" becomes "3_2" (9.1).
static func level_key(level_id: String) -> String:
	return level_id.replace("-", "_")


## `tiers_paid` and `trophy_seen` range: one bit per tier (255 for 8 tiers).
func _tiers_mask_max() -> int:
	return (1 << _tiers) - 1


## The level index (1 to `level_count()`) of the highest level with its Clear
## star, 0 when none is cleared.
func _highest_cleared_index() -> int:
	var ids: Array[String] = level_ids()
	for index: int in range(ids.size(), 0, -1):
		if is_cleared(ids[index - 1]):
			return index
	return 0


## Reads one file into this store; false (and nothing changed) when the file
## is missing, unreadable or has no `[meta] version`.
func _read(file_path: String) -> bool:
	if not FileAccess.file_exists(file_path):
		return false
	var config: ConfigFile = ConfigFile.new()
	if config.load(file_path) != OK or not config.has_section_key(SECTION_META, KEY_VERSION):
		return false
	_config = config
	_version = _to_int(config.get_value(SECTION_META, KEY_VERSION, VERSION), VERSION)
	# The file exists, so the start inventory is never given again (10.1).
	starter_granted = _to_bool(config.get_value(SECTION_META, KEY_STARTER_GRANTED, true), true)
	coins = clampi(_to_int(config.get_value(SECTION_COINS, KEY_BALANCE, 0), 0), 0, _coins_max)
	lifetime_coins = maxi(_to_int(config.get_value(SECTION_COINS, KEY_LIFETIME, 0), 0), 0)
	for power_up: String in POWER_UPS:
		power_ups[power_up] = clampi(_to_int(config.get_value(SECTION_POWERUPS, power_up, 0), 0), 0, _max_held)
	for index: int in _sizes:
		var size: int = index + 1
		var date: Variant = config.get_value(SECTION_BOOK, KEY_DATE_PREFIX + str(size), "")
		book_dates[index] = date if date is String else ""
		book_counts[index] = maxi(_to_int(config.get_value(SECTION_BOOK, KEY_COUNT_PREFIX + str(size), 0), 0), 0)
		book_seen[index] = _to_bool(config.get_value(SECTION_BOOK, KEY_SEEN_PREFIX + str(size), false), false)
	# Version 2 sections (m3 9.1). A version 1 file has none of them, so every
	# value keeps its first-launch default.
	_reset_level_values()
	for level_id: String in level_ids():
		var key: String = level_key(level_id)
		level_stars[level_id] = clampi(_to_int(config.get_value(SECTION_LEVELS, KEY_STARS_PREFIX + key, 0), 0), 0, STARS_MASK_MAX)
		level_attempts[level_id] = clampi(_to_int(config.get_value(SECTION_LEVELS, KEY_ATTEMPTS_PREFIX + key, 0), 0), 0, COUNT_MAX)
		level_fails[level_id] = clampi(_to_int(config.get_value(SECTION_LEVELS, KEY_FAILS_PREFIX + key, 0), 0), 0, COUNT_MAX)
	unlocked = clampi(_to_int(config.get_value(SECTION_CLIMB, KEY_UNLOCKED, 1), 1), 1, maxi(level_count(), 1))
	# m5 7.2: a climb that grew (6 to 8 tiers) opens the level after the
	# highest cleared one, so a save with `6-5` cleared and `unlocked` 30
	# (the old cap) opens `7-1`. Never lowers `unlocked`.
	unlocked = clampi(maxi(unlocked, _highest_cleared_index() + 1), 1, maxi(level_count(), 1))
	tiers_paid = clampi(_to_int(config.get_value(SECTION_CLIMB, KEY_TIERS_PAID, 0), 0), 0, _tiers_mask_max())
	for rule: String in RULES:
		rules_seen[rule] = _to_bool(config.get_value(SECTION_RULES_SEEN, rule, false), false)
	var date: Variant = config.get_value(SECTION_DAILY, KEY_LAST_CLEARED, "")
	daily_last_cleared = date if date is String else ""
	events_seen = _to_bool(config.get_value(SECTION_EVENTS, KEY_SEEN, false), false)
	for event_id: String in event_ids():
		var event_key: String = level_key(event_id)
		event_cleared[event_id] = _to_bool(config.get_value(SECTION_EVENTS, KEY_STARS_PREFIX + event_key, false), false)
		event_attempts[event_id] = clampi(_to_int(config.get_value(SECTION_EVENTS, KEY_ATTEMPTS_PREFIX + event_key, 0), 0), 0, COUNT_MAX)
		event_fails[event_id] = clampi(_to_int(config.get_value(SECTION_EVENTS, KEY_FAILS_PREFIX + event_key, 0), 0), 0, COUNT_MAX)
	# Version 3 sections (m4 8.1). A version 1 or 2 file has none of them, so
	# the aquarium is empty with the default backdrop, no ad counted, not
	# opted in. Read after `[climb]`: trophy ownership comes from `tiers_paid`.
	_reset_m4_values()
	_read_aquarium(config)
	var day: Variant = config.get_value(SECTION_ADS, KEY_DAY, "")
	ads_day = day if day is String else ""
	ads_total = clampi(_to_int(config.get_value(SECTION_ADS, KEY_TOTAL, 0), 0), 0, _ads_per_day_max)
	for placement: String in AD_PLACEMENTS:
		_ad_counts[placement] = clampi(_to_int(config.get_value(SECTION_ADS, placement, 0), 0), 0, ad_cap(placement))
	ads_lifetime = clampi(_to_int(config.get_value(SECTION_ADS, KEY_LIFETIME, 0), 0), 0, INT32_MAX)
	leaderboard_opted_in = _to_bool(config.get_value(SECTION_LEADERBOARD, KEY_OPTED_IN, false), false)
	for board: String in BOARDS:
		_submitted[board] = clampi(_to_int(config.get_value(SECTION_LEADERBOARD, KEY_SUBMITTED_PREFIX + board, 0), 0), 0, INT32_MAX)
	# Version 5 (m6 8.1). Read last: an earned skin's ownership comes from the
	# book and `[events]`. A version 1 to 4 file has no `[skins]`: the defaults.
	_reset_skin_values()
	_read_skins(config)
	return true


## `[aquarium]` with the clamps of m4 8.1: counts to 0 to the item's max, an
## active backdrop that is not owned falls back to the default, and a `p_n`
## with an unknown id, an id with no copy left to place (or a trophy not
## owned, or placed twice), a backdrop id or a bad format is dropped silently;
## positions are clamped inside the tank and more than `aquarium_max_placed`
## purchased items keep the first ones.
func _read_aquarium(config: ConfigFile) -> void:
	for item_id: String in _decor_ids:
		_owned[item_id] = clampi(_to_int(config.get_value(SECTION_AQUARIUM, KEY_OWN_PREFIX + item_id, 0), 0), 0, max_owned(item_id))
	for item_id: String in _paid_backdrops:
		_backdrops_owned[item_id] = _to_bool(config.get_value(SECTION_AQUARIUM, KEY_BACKDROP_PREFIX + item_id, false), false)
	var backdrop: Variant = config.get_value(SECTION_AQUARIUM, KEY_BACKDROP, _default_backdrop)
	aquarium_backdrop = _default_backdrop
	if backdrop is String and is_backdrop(backdrop) and is_backdrop_owned(backdrop):
		aquarium_backdrop = backdrop
	var count: int = clampi(_to_int(config.get_value(SECTION_AQUARIUM, KEY_PLACED_COUNT, 0), 0), 0, _max_placed + _trophy_ids.size())
	for number: int in range(1, count + 1):
		var placement: Dictionary = _parse_placement(config.get_value(SECTION_AQUARIUM, KEY_PLACEMENT_PREFIX + str(number), ""))
		if not placement.is_empty():
			add_placement(String(placement["id"]), int(placement["x"]), int(placement["y"]))
	trophy_seen = clampi(_to_int(config.get_value(SECTION_AQUARIUM, KEY_TROPHY_SEEN, 0), 0), 0, _tiers_mask_max())
	aquarium_tab = clampi(_to_int(config.get_value(SECTION_AQUARIUM, KEY_TAB, 0), 0), 0, maxi(_tab_count - 1, 0))


## "<id>,<x>,<y>" with integer x and y, as {"id", "x", "y"}; {} when the value
## is not in that format.
static func _parse_placement(value: Variant) -> Dictionary:
	if not value is String:
		return {}
	var parts: PackedStringArray = String(value).split(",")
	if parts.size() != 3:
		return {}
	var item_id: String = parts[0].strip_edges()
	var x: String = parts[1].strip_edges()
	var y: String = parts[2].strip_edges()
	if item_id.is_empty() or not x.is_valid_int() or not y.is_valid_int():
		return {}
	return {"id": item_id, "x": x.to_int(), "y": y.to_int()}


## n for a key "p_<n>" with n >= 1, else 0.
static func _placement_number(key: String) -> int:
	if not key.begins_with(KEY_PLACEMENT_PREFIX):
		return 0
	var number: String = key.substr(KEY_PLACEMENT_PREFIX.length())
	return number.to_int() if number.is_valid_int() and number.to_int() >= 1 else 0


func _drop_unowned_trophy_placements() -> void:
	for index: int in range(_placements.size() - 1, -1, -1):
		var item_id: String = String(_placements[index]["id"])
		if is_trophy(item_id) and not is_trophy_owned(item_id):
			_placements.remove_at(index)


## Reads the ids, kinds and maxima of `data/aquarium.json` (m4 section 9). A
## missing or unreadable file leaves an empty catalogue (no decor, no backdrop).
func _load_catalogue(catalogue_path: String) -> void:
	if not FileAccess.file_exists(catalogue_path):
		push_error("ProgressStore: no aquarium catalogue at %s" % catalogue_path)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(catalogue_path))
	if not parsed is Dictionary:
		push_error("ProgressStore: cannot read the aquarium catalogue %s" % catalogue_path)
		return
	var root: Dictionary = parsed
	var groups: Variant = root.get("groups", [])
	_tab_count = groups.size() if groups is Array else 0
	var items: Variant = root.get("items", [])
	if not items is Array:
		return
	for entry: Variant in items:
		if not entry is Dictionary:
			continue
		var item: Dictionary = entry
		var item_id: Variant = item.get("id", "")
		if not item_id is String or String(item_id).is_empty():
			continue
		var kind: String = str(item.get("kind", ""))
		if bool(item.get("trophy", false)):
			var tier: int = _to_int(item.get("tier", 0), 0)
			if tier >= 1 and tier <= _tiers:
				_trophy_tier[item_id] = tier
				_trophy_ids.append(item_id)
		elif kind == KIND_BACKDROP:
			if bool(item.get("default", false)):
				_default_backdrop = item_id
			else:
				_paid_backdrops.append(item_id)
		elif kind == KIND_FLOOR or kind == KIND_WATER:
			_decor_ids.append(item_id)
			_decor_max[item_id] = maxi(_to_int(item.get("max_owned", 0), 0), 0)
			_decor_kind[item_id] = kind


func _has_size(size: int) -> bool:
	return size >= 1 and size <= _sizes


static func _is_valid_file(file_path: String) -> bool:
	if not FileAccess.file_exists(file_path):
		return false
	var config: ConfigFile = ConfigFile.new()
	return config.load(file_path) == OK and config.has_section_key(SECTION_META, KEY_VERSION)


static func _to_int(value: Variant, fallback: int) -> int:
	if value is int:
		return value
	if value is float:
		return int(value)
	return fallback


static func _to_bool(value: Variant, fallback: bool) -> bool:
	return value if value is bool else fallback
