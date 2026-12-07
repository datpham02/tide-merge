extends TestCase
## The economy rules (m2-design.md sections 2, 3.4, 3.6, 4.3, 10.3) on a
## progress store with its own file: the coin formula and the worked examples
## (AC-1), the cap (AC-4), abandoned games (AC-3), the start inventory (AC-7),
## purchases (AC-22, AC-23), book unlocks and rewards (AC-25, AC-26, AC-29,
## AC-31), and the resets (AC-45). Expected numbers are computed from
## `data/balance.json` where the design states a rule, and are the design's
## own figures where it states a worked example.

const POP: String = ProgressStore.POWER_UP_POP
const SHRINK: String = ProgressStore.POWER_UP_SHRINK
const WAVE: String = ProgressStore.POWER_UP_WAVE

## Per-run test files (SOU-168): every checkout shares one `user://` folder.
var PATH: String = unique_user_path("test_economy_progress.cfg")
var BALANCE_COPY: String = unique_user_path("test_economy_balance.json")
var BEST_PATH: String = unique_user_path("test_economy_best.cfg")


func _clean() -> void:
	for file_path: String in [PATH, PATH + ProgressStore.BAK_SUFFIX, PATH + ProgressStore.TMP_SUFFIX, BALANCE_COPY, BEST_PATH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file_path))


## A fresh store on the test file, and its economy.
func _economy(balance: Balance = null) -> Economy:
	_clean()
	if balance == null:
		balance = Balance.load_default()
	return Economy.new(ProgressStore.load_from(balance, PATH), balance)


func _reload(economy: Economy) -> ProgressStore:
	return ProgressStore.load_from(economy.balance, PATH)


## `data/balance.json` with one key of a group changed, loaded from a copy.
func _balance_with(group: String, key: String, value: Variant) -> Balance:
	var root: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Balance.DEFAULT_PATH))
	(root[group] as Dictionary)[key] = value
	var file: FileAccess = FileAccess.open(BALANCE_COPY, FileAccess.WRITE)
	file.store_string(JSON.stringify(root))
	file.close()
	return Balance.load_from(BALANCE_COPY)


func test_worked_examples_of_2_2() -> bool:
	var economy: Economy = _economy()
	assert_eq(economy.coins_for_game(1200, 7, 0), 38, "typical: 30 + 8")
	assert_eq(economy.coins_for_game(180, 5, 0), 7, "short: 4 + 3")
	assert_eq(economy.coins_for_game(4500, 11, 1), 167, "great: 112 + 40 + 15")
	assert_eq(economy.coins_for_game(39, 2, 0), 0, "score 39, shrimp: nothing, no minimum")
	assert_eq(economy.coins_for_game(0, 0, 0), 0, "an empty game")
	assert_eq(economy.coins_for_game(-50, 1, -1), 0, "never negative")
	_clean()
	return true


func test_formula_reads_every_term_from_the_data_file() -> bool:
	var balance: Balance = Balance.load_default()
	var economy: Economy = _economy(balance)
	var divisor: int = balance.get_int("coins_score_divisor")
	var bonus: PackedInt32Array = balance.get_int_array("coins_creature_bonus")
	var per_clear: int = balance.get_int("coins_per_whale_clear")
	for size: int in range(1, balance.max_size() + 1):
		assert_eq(economy.coins_for_game(0, size, 0), bonus[size - 1], "creature bonus of size %d" % size)
	assert_eq(economy.coins_for_game(divisor * 3 - 1, 1, 0), 2 + bonus[0], "score part is floored")
	assert_eq(economy.coins_for_game(0, 1, 2), 2 * per_clear + bonus[0], "per whale clear")
	# AC-1: changing the divisor in the file to 20 changes 38 to 68.
	var changed: Economy = _economy(_balance_with("economy", "coins_score_divisor", 20))
	assert_eq(changed.coins_for_game(1200, 7, 0), 68, "divisor 20 in the file")
	_clean()
	return true


func test_coins_are_capped_and_saved_with_the_game() -> bool:
	var economy: Economy = _economy()
	var coins_max: int = economy.balance.get_int("coins_max")
	assert_eq(economy.award_game(1200, 7, 0), 38, "a lost or abandoned game pays its coins")
	assert_eq(economy.coins(), 38, "balance")
	assert_eq(_reload(economy).coins, 38, "saved at once (AC-2, AC-3)")
	assert_eq(economy.add_coins(0), 0, "adding 0")
	assert_eq(economy.add_coins(-10), 0, "a negative amount adds nothing")
	assert_eq(economy.coins(), 38, "balance unchanged")
	economy.store.coins = coins_max - 5
	assert_eq(economy.add_coins(20), 5, "only 5 fit under the cap")
	assert_eq(economy.coins(), coins_max, "capped at coins_max (AC-4)")
	assert_eq(economy.award_game(4500, 11, 1), 167, "the game still reports what it earned")
	assert_eq(economy.coins(), coins_max, "the extra is lost")
	assert_eq(_reload(economy).coins, coins_max, "the capped balance is saved")
	assert_eq(_reload(economy).lifetime_coins, 38 + 20 + 167, "lifetime counts what was earned")
	_clean()
	return true


func test_start_inventory_is_granted_once() -> bool:
	var economy: Economy = _economy()
	var start: int = economy.balance.get_int("powerup_start_count")
	assert_true(economy.grant_start_inventory(), "first launch grants")
	for power_up: String in ProgressStore.POWER_UPS:
		assert_eq(economy.owned(power_up), start, "%s start count" % power_up)
	assert_eq(economy.coins(), 0, "and 0 coins (AC-7)")
	assert_true(not economy.grant_start_inventory(), "a second call grants nothing")
	for power_up: String in ProgressStore.POWER_UPS:
		assert_true(economy.use_power_up(power_up), "using %s" % power_up)
	# Restart the app: a new store and economy on the same file.
	var relaunched: Economy = Economy.new(_reload(economy), economy.balance)
	assert_true(relaunched.store.starter_granted, "flag saved")
	assert_true(not relaunched.grant_start_inventory(), "the starter is not given again after a restart")
	for power_up: String in ProgressStore.POWER_UPS:
		assert_eq(relaunched.owned(power_up), 0, "%s stays spent" % power_up)
	_clean()
	return true


func test_use_power_up_spends_one_and_saves() -> bool:
	var economy: Economy = _economy()
	economy.store.power_ups[POP] = 1
	assert_true(economy.use_power_up(POP), "one Pop used")
	assert_eq(economy.owned(POP), 0, "x1 to x0")
	assert_eq(_reload(economy).power_up_count(POP), 0, "saved at once (AC-8)")
	assert_true(not economy.use_power_up(POP), "none left")
	assert_eq(economy.owned(POP), 0, "never below 0")
	assert_true(not economy.use_power_up("swap"), "an unknown power-up")
	_clean()
	return true


func test_buy_one_tap_no_confirm() -> bool:
	var economy: Economy = _economy()
	var pop_price: int = economy.price(POP)
	assert_eq(pop_price, economy.balance.get_int("powerup_pop_price"), "Pop price from the file")
	assert_eq(economy.price(SHRINK), economy.balance.get_int("powerup_shrink_price"), "Shrink price from the file")
	assert_eq(economy.price(WAVE), economy.balance.get_int("powerup_wave_price"), "Wave price from the file")
	assert_eq(economy.price("swap"), -1, "an unknown power-up has no price")
	# AC-22: with 100 coins, one tap on Pop's Buy leaves 10 and Pop n+1.
	economy.store.coins = 100
	economy.store.power_ups[POP] = 1
	assert_eq(economy.can_buy(POP), Economy.BuyResult.OK, "affordable")
	assert_eq(economy.buy(POP), Economy.BuyResult.OK, "bought")
	assert_eq(economy.coins(), 100 - pop_price, "balance after Pop")
	assert_eq(economy.owned(POP), 2, "Pop x2")
	var saved: ProgressStore = _reload(economy)
	assert_eq(saved.coins, 100 - pop_price, "balance in the file at once")
	assert_eq(saved.power_up_count(POP), 2, "count in the file at once")
	_clean()
	return true


func test_buy_refuses_when_short_or_full() -> bool:
	var economy: Economy = _economy()
	var shrink_price: int = economy.price(SHRINK)
	var max_held: int = economy.balance.get_int("powerup_max_held")
	economy.store.coins = shrink_price - 1
	economy.store.save()
	assert_eq(economy.can_buy(SHRINK), Economy.BuyResult.NOT_ENOUGH_COINS, "can't afford state")
	assert_eq(economy.buy(SHRINK), Economy.BuyResult.NOT_ENOUGH_COINS, "a tap does nothing")
	assert_eq(economy.coins(), shrink_price - 1, "balance unchanged")
	assert_eq(economy.owned(SHRINK), 0, "count unchanged")
	economy.store.coins = 1000
	economy.store.power_ups[SHRINK] = max_held
	assert_eq(economy.buy(SHRINK), Economy.BuyResult.INVENTORY_FULL, "full")
	assert_eq(economy.owned(SHRINK), max_held, "the count stays at the cap")
	assert_eq(economy.coins(), 1000, "nothing taken")
	economy.store.coins = 0
	assert_eq(economy.can_buy(SHRINK), Economy.BuyResult.INVENTORY_FULL, "full wins over the price")
	assert_eq(economy.buy("swap"), Economy.BuyResult.UNKNOWN_POWER_UP, "unknown power-up")
	# Buying up to the cap, then one more.
	economy.store.coins = economy.price(WAVE) * (max_held + 1)
	for _i: int in max_held:
		assert_eq(economy.buy(WAVE), Economy.BuyResult.OK, "buy a Wave")
	assert_eq(economy.buy(WAVE), Economy.BuyResult.INVENTORY_FULL, "the cap stops the next one")
	assert_eq(economy.coins(), economy.price(WAVE), "only the bought ones were charged")
	_clean()
	return true


func test_price_change_in_the_file_changes_the_charge() -> bool:
	var economy: Economy = _economy(_balance_with("powerups", "powerup_pop_price", 50))
	assert_eq(economy.price(POP), 50, "the price shown (AC-23)")
	economy.store.coins = 60
	assert_eq(economy.buy(POP), Economy.BuyResult.OK, "bought")
	assert_eq(economy.coins(), 10, "the charge")
	_clean()
	return true


func test_book_unlock_rewards_once_and_saves_with_the_flag() -> bool:
	var economy: Economy = _economy()
	var rewards: PackedInt32Array = economy.balance.get_int_array("book_unlock_coins")
	assert_eq(economy.unlock_book_entry(1, "2026-12-05"), rewards[0], "first plankton: +2")
	assert_eq(economy.coins(), rewards[0], "on the balance at once")
	var saved: ProgressStore = _reload(economy)
	assert_true(saved.is_unlocked(1), "flag saved")
	assert_eq(saved.unlock_date(1), "2026-12-05", "first-reached date saved")
	assert_eq(saved.coins, rewards[0], "coins saved in the same write")
	assert_true(not saved.is_seen(1), "new entry not yet opened")
	assert_eq(economy.unlock_book_entry(1, "2026-12-06"), 0, "a second unlock gives nothing")
	assert_eq(economy.store.unlock_date(1), "2026-12-05", "the first date stays")
	assert_eq(economy.coins(), rewards[0], "no second reward")
	assert_eq(economy.unlock_book_entry(2), rewards[1], "first shrimp: +3")
	assert_eq(economy.store.unlock_date(2), Time.get_date_string_from_system(), "today's local date by default")
	assert_true(economy.store.unlock_date(2).length() == 10, "ISO date")
	_clean()
	return true


func test_book_rewards_follow_the_data_file() -> bool:
	var economy: Economy = _economy()
	var rewards: PackedInt32Array = economy.balance.get_int_array("book_unlock_coins")
	var total: int = 0
	for size: int in range(1, economy.store.size_count() + 1):
		assert_eq(economy.book_reward(size), rewards[size - 1], "reward of size %d" % size)
		total += economy.unlock_book_entry(size, "2026-12-05")
	assert_eq(total, 328, "the lifetime book income of 4.3")
	assert_eq(economy.store.unlocked_count(), economy.store.size_count(), "11 / 11")
	var toast_min: int = economy.balance.get_int("book_toast_min_size")
	assert_true(not economy.shows_book_toast(toast_min - 1), "below the toast size: silent")
	assert_true(economy.shows_book_toast(toast_min), "from the toast size: toast")
	_clean()
	return true


func test_specials_never_unlock_an_entry() -> bool:
	var economy: Economy = _economy()
	for size: int in [0, -1, -2, -3, economy.store.size_count() + 1]:
		assert_eq(economy.unlock_book_entry(size), 0, "size %d unlocks nothing" % size)
		assert_eq(economy.piece_entered_pool(size), 0, "size %d entering the pool counts nothing" % size)
	assert_eq(economy.store.unlocked_count(), 0, "no entry")
	assert_eq(economy.coins(), 0, "no coins")
	assert_true(not FileAccess.file_exists(PATH), "nothing was saved")
	_clean()
	return true


func test_piece_entered_pool_counts_and_unlocks_first_time() -> bool:
	var economy: Economy = _economy()
	var reward: int = economy.book_reward(5)
	assert_eq(economy.piece_entered_pool(5, "2026-12-05"), reward, "first puffer unlocks")
	assert_eq(economy.piece_entered_pool(5, "2026-12-05"), 0, "second puffer: nothing")
	assert_eq(economy.piece_entered_pool(5, "2026-12-05"), 0, "third puffer: nothing")
	assert_eq(economy.store.book_count(5), 3, "made 3 times")
	assert_eq(economy.coins(), reward, "rewarded once (AC-26)")
	assert_eq(_reload(economy).book_count(5), 1, "the count waits for the end-of-game save (10.2)")
	economy.store.save()
	assert_eq(_reload(economy).book_count(5), 3, "saved at the end of the game")
	_clean()
	return true


func test_reset_best_score_leaves_progress_alone() -> bool:
	var economy: Economy = _economy()
	economy.grant_start_inventory()
	economy.award_game(1200, 7, 0)
	economy.unlock_book_entry(3, "2026-12-05")
	var keeper: ScoreKeeper = ScoreKeeper.new(BEST_PATH)
	keeper.start_game()
	keeper.add(1200)
	keeper.save_best()
	keeper.reset_best()
	assert_eq(ScoreKeeper.new(BEST_PATH).best, 0, "best score reset")
	var saved: ProgressStore = _reload(economy)
	assert_eq(saved.coins, 38 + economy.book_reward(3), "coins kept (AC-45)")
	assert_eq(saved.power_up_count(POP), economy.balance.get_int("powerup_start_count"), "power-ups kept")
	assert_true(saved.is_unlocked(3), "book kept")
	_clean()
	return true


func test_reset_progress_returns_to_a_first_launch() -> bool:
	var economy: Economy = _economy()
	economy.grant_start_inventory()
	economy.grant_coins(500)
	assert_eq(economy.coins(), 500, "Grant 500 coins")
	assert_eq(_reload(economy).coins, 500, "granted coins saved")
	economy.buy(SHRINK)
	economy.unlock_book_entry(4, "2026-12-05")
	economy.store.save()
	assert_true(FileAccess.file_exists(PATH + ProgressStore.BAK_SUFFIX), "a backup exists")
	economy.reset_progress()
	assert_eq(economy.coins(), 0, "coins gone")
	assert_eq(economy.store.unlocked_count(), 0, "book empty")
	assert_true(not FileAccess.file_exists(PATH + ProgressStore.BAK_SUFFIX), "the old backup is deleted")
	var saved: ProgressStore = _reload(economy)
	assert_eq(saved.coins, 0, "saved coins gone")
	assert_eq(saved.unlocked_count(), 0, "saved book empty")
	for power_up: String in ProgressStore.POWER_UPS:
		assert_eq(saved.power_up_count(power_up), economy.balance.get_int("powerup_start_count"), "%s back to the start inventory" % power_up)
	_clean()
	return true
