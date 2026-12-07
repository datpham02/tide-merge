class_name Economy
extends RefCounted
## The M2 economy rules (m2-design.md sections 2, 3.4, 3.6, 4.3 and 10.3) on
## top of a `ProgressStore`: the coin formula and its cap, the one-tap
## purchase, the start inventory, power-up use and the Ocean Book unlock with
## its coin reward. Every number comes from `data/balance.json` (groups
## `economy` and `powerups`). Each method that the design lists as a save
## event (section 2.3 and 10.1) saves the store itself before it returns.
## No scene, no UI: later Tasks call these methods.

## Result of `buy` and `can_buy` (section 3.6: normal, can't afford, full).
enum BuyResult { OK, NOT_ENOUGH_COINS, INVENTORY_FULL, UNKNOWN_POWER_UP }

const PRICE_KEY_PREFIX: String = "powerup_"
const PRICE_KEY_SUFFIX: String = "_price"

var store: ProgressStore
var balance: Balance


func _init(progress: ProgressStore, tunables: Balance = null) -> void:
	store = progress
	balance = tunables if tunables != null else Balance.load_default()


## Coins a game gives (section 2.1): floor(score / divisor) + creature bonus
## of the largest size + per-clear coins × blue whale clears. Never negative.
func coins_for_game(score: int, largest_size: int, whale_clears: int) -> int:
	var divisor: int = balance.get_int("coins_score_divisor")
	var from_score: int = floori(float(maxi(score, 0)) / float(divisor)) if divisor > 0 else 0
	var bonus: int = _by_size("coins_creature_bonus", largest_size)
	var from_clears: int = balance.get_int("coins_per_whale_clear") * maxi(whale_clears, 0)
	return maxi(from_score + bonus + from_clears, 0)


## Coin balance (0 to `coins_max`).
func coins() -> int:
	return store.coins


## Adds coins up to `coins_max`; coins above the cap are lost (2.1). Returns
## the coins actually added. Does not save; see `award_game`.
func add_coins(amount: int) -> int:
	if amount <= 0:
		return 0
	var before: int = store.coins
	store.coins = mini(before + amount, balance.get_int("coins_max"))
	store.lifetime_coins += amount
	return store.coins - before


## Pays a finished or abandoned game (section 2.3) and saves at once.
## Returns the coins the game earned (the Game Over "+N"), before the cap.
## A game killed by the system must not call this.
func award_game(score: int, largest_size: int, whale_clears: int) -> int:
	return award_game_rest(score, largest_size, whale_clears, 0)


## The end of a game that may have been paid before (a revived game, m4-design.md
## 6.4): pays the formula on the game as it is now minus `already_paid`, never
## below 0, and saves at once. Returns the coins this end paid (the "+N").
func award_game_rest(score: int, largest_size: int, whale_clears: int, already_paid: int) -> int:
	var earned: int = maxi(coins_for_game(score, largest_size, whale_clears) - maxi(already_paid, 0), 0)
	add_coins(earned)
	store.save()
	return earned


## Developer "Grant N coins" (section 10.3); saves at once.
func grant_coins(amount: int) -> int:
	var added: int = add_coins(amount)
	store.save()
	return added


## Price of a power-up from `powerup_<id>_price`; -1 for an unknown id.
func price(power_up: String) -> int:
	if not ProgressStore.POWER_UPS.has(power_up):
		return -1
	return balance.get_int(PRICE_KEY_PREFIX + power_up + PRICE_KEY_SUFFIX)


## Owned count of a power-up.
func owned(power_up: String) -> int:
	return store.power_up_count(power_up)


func max_held() -> int:
	return balance.get_int("powerup_max_held")


## What a tap on Buy would do now, without doing it (the button state).
## A full inventory wins over the price.
func can_buy(power_up: String) -> BuyResult:
	if not ProgressStore.POWER_UPS.has(power_up):
		return BuyResult.UNKNOWN_POWER_UP
	if owned(power_up) >= max_held():
		return BuyResult.INVENTORY_FULL
	if store.coins < price(power_up):
		return BuyResult.NOT_ENOUGH_COINS
	return BuyResult.OK


## One tap, no confirm (3.6): on OK the price is taken, the count rises by
## one and the store is saved at once. Any other result changes nothing.
func buy(power_up: String) -> BuyResult:
	var result: BuyResult = can_buy(power_up)
	if result != BuyResult.OK:
		return result
	store.coins -= price(power_up)
	store.power_ups[power_up] = owned(power_up) + 1
	store.save()
	return BuyResult.OK


## Uses one owned power-up and saves at once, before the caller applies the
## effect (10.1: a kill cannot refund it). False when none is owned.
func use_power_up(power_up: String) -> bool:
	if owned(power_up) <= 0:
		return false
	store.power_ups[power_up] = owned(power_up) - 1
	store.save()
	return true


## Gives `powerup_start_count` of each power-up once per install (3.4, 10.1)
## and saves. Returns false (and changes nothing) when already given.
func grant_start_inventory() -> bool:
	if store.starter_granted:
		return false
	var count: int = mini(balance.get_int("powerup_start_count"), max_held())
	for power_up: String in ProgressStore.POWER_UPS:
		store.power_ups[power_up] = maxi(owned(power_up), count)
	store.starter_granted = true
	store.save()
	return true


## Unlock coins of a book entry (`book_unlock_coins`, plankton first).
func book_reward(size: int) -> int:
	return _by_size("book_unlock_coins", size)


## True when the unlock of `size` shows the in-game toast (4.4).
func shows_book_toast(size: int) -> bool:
	return size >= balance.get_int("book_toast_min_size")


## First unlock of a creature size (4.3): stores the date, adds the reward and
## saves both in one write. Returns the coins added; 0 when the entry is
## already unlocked or `size` is not a creature (a special never unlocks).
## `date` defaults to today's local ISO date.
func unlock_book_entry(size: int, date: String = "") -> int:
	if not _is_creature(size) or store.is_unlocked(size):
		return 0
	store.book_dates[size - 1] = date if not date.is_empty() else Time.get_date_string_from_system()
	store.book_seen[size - 1] = false
	var added: int = add_coins(book_reward(size))
	store.save()
	return added


## A piece of `size` entered the pool (dropped, merged or made by a Pearl,
## 4.2 and 4.3): counts it and unlocks the entry the first time. Returns the
## unlock coins (0 when nothing unlocked). The count itself is saved by the
## caller at the end of the game (10.2); an unlock saves at once.
func piece_entered_pool(size: int, date: String = "") -> int:
	if not _is_creature(size):
		return 0
	store.book_counts[size - 1] += 1
	return unlock_book_entry(size, date)


## Developer "Reset progress" (10.3): deletes `progress.cfg` and its backup
## and returns to the state of a first launch, start inventory included.
## "Reset best score" never calls this: it does not touch progress.
func reset_progress() -> void:
	store.delete_files()
	grant_start_inventory()


func _is_creature(size: int) -> bool:
	return size >= 1 and size <= store.size_count()


## Entry of a per-size list (index 0 = size 1); 0 outside the list.
func _by_size(key: String, size: int) -> int:
	var values: PackedInt32Array = balance.get_int_array(key)
	if size < 1 or size > values.size():
		return 0
	return values[size - 1]
