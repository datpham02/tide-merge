extends TestCase
## The progress save (m2-design.md section 10): layout, round trip, atomic
## save with a backup, safe defaults for a missing, empty or corrupt file,
## clamping, unknown keys kept (AC-46). Uses its own file, never the real one.

## Per-run test file (SOU-168): every checkout shares one `user://` folder.
var PATH: String = unique_user_path("test_progress.cfg")


func _clean() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))


func _balance() -> Balance:
	return Balance.load_default()


func _write(file_path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(file_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_missing_file_is_the_first_launch_state() -> bool:
	_clean()
	var balance: Balance = _balance()
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	assert_eq(store.source, ProgressStore.SOURCE_NEW, "source")
	assert_eq(store.coins, 0, "coins")
	assert_eq(store.lifetime_coins, 0, "lifetime")
	assert_true(not store.starter_granted, "starter not granted yet")
	for power_up: String in ProgressStore.POWER_UPS:
		assert_eq(store.power_up_count(power_up), 0, "%s count" % power_up)
	assert_eq(store.size_count(), balance.max_size(), "one entry per creature size")
	assert_eq(store.unlocked_count(), 0, "0 / 11")
	assert_true(not store.has_unseen(), "no unseen entry")
	for size: int in range(1, balance.max_size() + 1):
		assert_true(not store.is_unlocked(size), "entry %d locked" % size)
		assert_eq(store.book_count(size), 0, "entry %d count" % size)
	assert_true(not FileAccess.file_exists(PATH), "loading writes nothing")
	return true


func test_round_trip_writes_the_section_10_layout() -> bool:
	_clean()
	var balance: Balance = _balance()
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	store.coins = 123
	store.lifetime_coins = 456
	store.starter_granted = true
	store.power_ups[ProgressStore.POWER_UP_POP] = 2
	store.power_ups[ProgressStore.POWER_UP_WAVE] = 3
	store.book_dates[6] = "2026-12-05"
	store.book_counts[6] = 23
	store.book_seen[6] = true
	store.book_dates[0] = "2026-12-04"
	store.book_counts[0] = 4
	assert_eq(store.save(), OK, "save")
	assert_true(not FileAccess.file_exists(PATH + ProgressStore.TMP_SUFFIX), "no temporary file left")

	var config: ConfigFile = ConfigFile.new()
	assert_eq(config.load(PATH), OK, "the file is a ConfigFile")
	assert_eq(config.get_value("meta", "version"), ProgressStore.VERSION, "meta/version")
	assert_eq(config.get_value("meta", "starter_granted"), true, "meta/starter_granted")
	assert_eq(config.get_value("coins", "balance"), 123, "coins/balance")
	assert_eq(config.get_value("coins", "lifetime"), 456, "coins/lifetime")
	assert_eq(config.get_value("powerups", "pop"), 2, "powerups/pop")
	assert_eq(config.get_value("powerups", "shrink"), 0, "powerups/shrink")
	assert_eq(config.get_value("powerups", "wave"), 3, "powerups/wave")
	assert_eq(config.get_value("book", "date_7"), "2026-12-05", "book/date_7")
	assert_eq(config.get_value("book", "count_7"), 23, "book/count_7")
	assert_eq(config.get_value("book", "seen_7"), true, "book/seen_7")
	assert_eq(config.get_value("book", "date_11"), "", "book/date_11 locked")
	assert_eq(config.get_section_keys("book").size(), 3 * balance.max_size(), "three keys per size")

	var reloaded: ProgressStore = ProgressStore.load_from(balance, PATH)
	assert_eq(reloaded.source, ProgressStore.SOURCE_FILE, "source")
	assert_eq(reloaded.coins, 123, "coins")
	assert_eq(reloaded.lifetime_coins, 456, "lifetime")
	assert_true(reloaded.starter_granted, "starter flag")
	assert_eq(reloaded.power_up_count(ProgressStore.POWER_UP_POP), 2, "pop")
	assert_eq(reloaded.power_up_count(ProgressStore.POWER_UP_SHRINK), 0, "shrink")
	assert_eq(reloaded.power_up_count(ProgressStore.POWER_UP_WAVE), 3, "wave")
	assert_true(reloaded.is_unlocked(7) and reloaded.is_unlocked(1), "entries 1 and 7 unlocked")
	assert_eq(reloaded.unlock_date(7), "2026-12-05", "date")
	assert_eq(reloaded.book_count(7), 23, "count")
	assert_true(reloaded.is_seen(7) and not reloaded.is_seen(1), "seen flags")
	assert_eq(reloaded.unlocked_count(), 2, "2 / 11")
	assert_true(reloaded.has_unseen(), "entry 1 is unseen")
	assert_true(reloaded.mark_seen(1), "opening entry 1")
	assert_true(not reloaded.mark_seen(1), "already seen")
	assert_true(not reloaded.mark_seen(2), "a locked entry cannot be seen")
	assert_true(not reloaded.has_unseen(), "no unseen entry left")
	_clean()
	return true


func test_save_keeps_the_last_good_file_as_backup() -> bool:
	_clean()
	var balance: Balance = _balance()
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	store.coins = 10
	assert_eq(store.save(), OK, "first save")
	assert_true(not FileAccess.file_exists(PATH + ProgressStore.BAK_SUFFIX), "no backup before a second save")
	store.coins = 20
	assert_eq(store.save(), OK, "second save")
	assert_eq(ProgressStore.load_from(balance, PATH).coins, 20, "the file has the new value")
	assert_eq(ProgressStore.load_from(balance, PATH + ProgressStore.BAK_SUFFIX).coins, 10, "the backup has the previous one")
	_clean()
	return true


func test_corrupt_empty_or_versionless_file_loads_the_backup() -> bool:
	var balance: Balance = _balance()
	for bad: String in ["this is [not a config", "", "[coins]\nbalance=500\n"]:
		_clean()
		var store: ProgressStore = ProgressStore.load_from(balance, PATH)
		store.coins = 77
		store.starter_granted = true
		store.save()
		store.coins = 88
		store.save()
		_write(PATH, bad)
		var loaded: ProgressStore = ProgressStore.load_from(balance, PATH)
		assert_eq(loaded.source, ProgressStore.SOURCE_BACKUP, "falls back to the backup for %s" % bad.c_escape())
		assert_eq(loaded.coins, 77, "backup coins for %s" % bad.c_escape())
		# The next save must not copy the bad file over the good backup.
		loaded.coins = 99
		assert_eq(loaded.save(), OK, "save after a bad file")
		assert_eq(ProgressStore.load_from(balance, PATH).coins, 99, "the file is good again")
		assert_eq(ProgressStore.load_from(balance, PATH + ProgressStore.BAK_SUFFIX).coins, 77, "the good backup is kept")
	_clean()
	return true


func test_bad_file_and_bad_backup_give_the_first_launch_state() -> bool:
	_clean()
	_write(PATH, "garbage ][")
	_write(PATH + ProgressStore.BAK_SUFFIX, "")
	var store: ProgressStore = ProgressStore.load_from(_balance(), PATH)
	assert_eq(store.source, ProgressStore.SOURCE_NEW, "first-launch state")
	assert_eq(store.coins, 0, "coins")
	assert_true(not store.starter_granted, "starter not granted")
	_clean()
	return true


func test_out_of_range_values_are_clamped() -> bool:
	_clean()
	var balance: Balance = _balance()
	var coins_max: int = balance.get_int("coins_max")
	var max_held: int = balance.get_int("powerup_max_held")
	_write(PATH, "\n".join([
		"[meta]", "version=1", "starter_granted=true",
		"[coins]", "balance=%d" % (coins_max + 1000), "lifetime=-5",
		"[powerups]", "pop=%d" % (max_held + 4), "shrink=-2", "wave=\"two\"",
		"[book]", "date_3=7", "count_3=-9", "seen_3=\"yes\"", "count_4=12",
	]))
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	assert_eq(store.source, ProgressStore.SOURCE_FILE, "the file loads")
	assert_eq(store.coins, coins_max, "coins clamped to coins_max")
	assert_eq(store.lifetime_coins, 0, "lifetime never negative")
	assert_eq(store.power_up_count(ProgressStore.POWER_UP_POP), max_held, "pop clamped to max held")
	assert_eq(store.power_up_count(ProgressStore.POWER_UP_SHRINK), 0, "shrink clamped to 0")
	assert_eq(store.power_up_count(ProgressStore.POWER_UP_WAVE), 0, "a wrong type reads as 0")
	assert_true(not store.is_unlocked(3), "a non-string date is locked")
	assert_eq(store.book_count(3), 0, "count never negative")
	assert_true(not store.is_seen(3), "a non-bool seen is false")
	assert_eq(store.book_count(4), 12, "a count without a date is kept")
	_write(PATH, "[meta]\nversion=1\n[coins]\nbalance=-40\n")
	assert_eq(ProgressStore.load_from(balance, PATH).coins, 0, "coins clamped to 0")
	_clean()
	return true


func test_existing_file_without_the_flag_never_grants_again() -> bool:
	_clean()
	_write(PATH, "[meta]\nversion=1\n")
	var store: ProgressStore = ProgressStore.load_from(_balance(), PATH)
	assert_true(store.starter_granted, "a file exists, so the starter was given")
	_clean()
	return true


func test_unknown_keys_survive_a_save() -> bool:
	_clean()
	var balance: Balance = _balance()
	_write(PATH, "[meta]\nversion=1\nfuture_flag=true\n[coins]\nbalance=5\n[cosmetics]\nhat=\"shell\"\n")
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	store.coins = 6
	assert_eq(store.save(), OK, "save")
	var config: ConfigFile = ConfigFile.new()
	config.load(PATH)
	assert_eq(config.get_value("meta", "future_flag", false), true, "unknown key kept")
	assert_eq(config.get_value("cosmetics", "hat", ""), "shell", "unknown section kept")
	assert_eq(config.get_value("coins", "balance", 0), 6, "known key updated")
	_clean()
	return true


func test_delete_files_removes_the_file_and_backup() -> bool:
	_clean()
	var balance: Balance = _balance()
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	store.coins = 3
	store.save()
	store.coins = 4
	store.save()
	assert_true(FileAccess.file_exists(PATH) and FileAccess.file_exists(PATH + ProgressStore.BAK_SUFFIX), "file and backup exist")
	store.delete_files()
	assert_true(not FileAccess.file_exists(PATH), "file deleted")
	assert_true(not FileAccess.file_exists(PATH + ProgressStore.BAK_SUFFIX), "backup deleted")
	assert_eq(store.coins, 0, "memory back to the first-launch state")
	assert_eq(store.source, ProgressStore.SOURCE_NEW, "source")
	_clean()
	return true


# --- Version 2 (m3-design.md section 9, M3-AC-55, 56) ------------------------

func test_a_version_1_file_loads_unchanged_and_gains_empty_level_data() -> bool:
	_clean()
	var balance: Balance = _balance()
	_write(PATH, "\n".join([
		"[meta]", "version=1", "starter_granted=true",
		"[coins]", "balance=321", "lifetime=900",
		"[powerups]", "pop=2", "shrink=1", "wave=3",
		"[book]", "date_5=\"2026-12-04\"", "count_5=8", "seen_5=true",
	]))
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	assert_eq(store.source, ProgressStore.SOURCE_FILE, "the M2 file loads")
	assert_eq(store.coins, 321, "coins intact")
	assert_eq(store.lifetime_coins, 900, "lifetime intact")
	assert_eq([store.power_up_count("pop"), store.power_up_count("shrink"), store.power_up_count("wave")], [2, 1, 3], "power-ups intact")
	assert_true(store.is_unlocked(5) and store.book_count(5) == 8 and store.is_seen(5), "book intact")
	# SOU-185 (m5 2.1): was `assert_eq(store.level_count(), 30, "30 levels")` and
	# `assert_eq(store.level_ids().size(), 30, ...)`.
	assert_eq(store.level_count(), 40, "40 levels")
	assert_eq(store.level_ids().size(), 40, "one entry per level")
	assert_eq(store.level_ids()[39], "8-5", "the last level is 8-5")
	assert_eq(store.unlocked, 1, "only 1-1 open")
	assert_eq(store.tiers_paid, 0, "no tier paid")
	assert_eq(store.total_stars(), 0, "no star")
	for level_id: String in store.level_ids():
		assert_true(store.stars_mask(level_id) == 0 and store.attempts(level_id) == 0 and store.fails_in_a_row(level_id) == 0, "%s at its default" % level_id)
	for rule: String in ProgressStore.RULES:
		assert_true(not store.is_rule_seen(rule), "%s explainer not seen" % rule)
	assert_eq(store.daily_last_cleared, "", "no daily")

	assert_eq(store.save(), OK, "save")
	var config: ConfigFile = ConfigFile.new()
	config.load(PATH)
	assert_eq(config.get_value("meta", "version"), ProgressStore.VERSION, "the next write is the current version")
	assert_eq(config.get_value("coins", "balance"), 321, "coins written back")
	# SOU-185 (m5 7.1): was `3 * 30`.
	assert_eq(config.get_section_keys("levels").size(), 3 * 40, "three keys per level")
	assert_eq(config.get_value("levels", "c_8_5"), 0, "levels/c_8_5")
	assert_eq(config.get_value("levels", "c_1_1"), 0, "levels/c_1_1")
	assert_eq(config.get_value("levels", "t_6_5"), 0, "levels/t_6_5")
	assert_eq(config.get_value("levels", "f_3_2"), 0, "levels/f_3_2")
	assert_eq(config.get_value("climb", "unlocked"), 1, "climb/unlocked")
	assert_eq(config.get_value("climb", "tiers_paid"), 0, "climb/tiers_paid")
	assert_eq(config.get_section_keys("rules_seen").size(), ProgressStore.RULES.size(), "six rule flags")
	assert_eq(config.get_value("daily", "last_cleared"), "", "daily/last_cleared")
	assert_true(config.has_section("aquarium"), "the version 3 aquarium section is written")
	_clean()
	return true


func test_level_sections_round_trip() -> bool:
	_clean()
	var balance: Balance = _balance()
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	store.level_stars["3-2"] = ProgressStore.STAR_CLEAR | ProgressStore.STAR_CALM_WATER
	store.level_attempts["3-2"] = 4
	store.level_fails["3-3"] = 2
	store.unlocked = 13
	store.tiers_paid = 3
	store.rules_seen[ProgressStore.RULE_TIDE] = true
	store.daily_last_cleared = "2026-12-06"
	assert_eq(store.save(), OK, "save")
	var config: ConfigFile = ConfigFile.new()
	config.load(PATH)
	assert_eq(config.get_value("levels", "c_3_2"), 5, "levels/c_3_2")
	assert_eq(config.get_value("rules_seen", "tide"), true, "rules_seen/tide")
	var reloaded: ProgressStore = ProgressStore.load_from(balance, PATH)
	assert_eq(reloaded.stars_mask("3-2"), 5, "stars")
	assert_true(reloaded.is_cleared("3-2") and not reloaded.is_cleared("3-3"), "cleared flags")
	assert_eq(reloaded.attempts("3-2"), 4, "attempts")
	assert_eq(reloaded.fails_in_a_row("3-3"), 2, "fails")
	assert_eq(reloaded.unlocked, 13, "unlocked")
	assert_true(reloaded.is_tier_paid(1) and reloaded.is_tier_paid(2) and not reloaded.is_tier_paid(3), "tiers paid")
	assert_true(reloaded.is_rule_seen(ProgressStore.RULE_TIDE) and not reloaded.is_rule_seen(ProgressStore.RULE_SHARK), "rules seen")
	assert_eq(reloaded.daily_last_cleared, "2026-12-06", "daily")
	assert_eq(reloaded.total_stars(), 2, "2 stars in all")
	_clean()
	return true


func test_level_values_out_of_range_are_clamped() -> bool:
	_clean()
	var balance: Balance = _balance()
	_write(PATH, "\n".join([
		"[meta]", "version=2",
		"[levels]", "c_1_1=9", "c_1_2=-1", "t_1_1=123456", "f_1_1=-3", "c_1_3=\"seven\"",
		"[climb]", "unlocked=99", "tiers_paid=500",
		"[rules_seen]", "tide=\"yes\"", "shark=true",
		"[daily]", "last_cleared=20261206",
	]))
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	assert_eq(store.stars_mask("1-1"), ProgressStore.STARS_MASK_MAX, "mask clamped to 7")
	assert_eq(store.stars_mask("1-2"), 0, "mask clamped to 0")
	assert_eq(store.stars_mask("1-3"), 0, "a wrong type reads as 0")
	assert_eq(store.attempts("1-1"), ProgressStore.COUNT_MAX, "attempts clamped to 9999")
	assert_eq(store.fails_in_a_row("1-1"), 0, "fails clamped to 0")
	# SOU-185 (m5 7.2): was `assert_eq(store.unlocked, 30, "unlocked clamped to 30")`.
	assert_eq(store.unlocked, 40, "unlocked clamped to 40")
	# SOU-185 (m5 7.2): was `assert_eq(store.tiers_paid, 63, "tiers_paid clamped to six tiers")`.
	assert_eq(store.tiers_paid, 255, "tiers_paid clamped to eight tiers")
	assert_true(not store.is_rule_seen(ProgressStore.RULE_TIDE) and store.is_rule_seen(ProgressStore.RULE_SHARK), "rule flags")
	assert_eq(store.daily_last_cleared, "", "a non-string date is empty")
	_write(PATH, "[meta]\nversion=2\n[climb]\nunlocked=0\n")
	assert_eq(ProgressStore.load_from(balance, PATH).unlocked, 1, "unlocked clamped to 1")
	_clean()
	return true


func test_clear_level_progress_and_unlock_all() -> bool:
	_clean()
	var balance: Balance = _balance()
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	store.coins = 50
	store.power_ups[ProgressStore.POWER_UP_POP] = 2
	store.book_dates[0] = "2026-12-06"
	store.level_stars["1-1"] = 7
	store.level_attempts["1-1"] = 3
	store.unlocked = 4
	store.tiers_paid = 1
	store.rules_seen[ProgressStore.RULE_GIFT] = true
	store.daily_last_cleared = "2026-12-06"
	store.clear_level_progress()
	assert_eq(store.stars_mask("1-1"), 0, "stars cleared")
	assert_eq(store.attempts("1-1"), 0, "attempts cleared")
	assert_eq(store.unlocked, 1, "climb cleared")
	assert_eq(store.tiers_paid, 0, "tiers cleared")
	assert_true(not store.is_rule_seen(ProgressStore.RULE_GIFT), "rules_seen cleared")
	assert_eq(store.daily_last_cleared, "", "daily cleared")
	assert_eq(store.coins, 50, "coins kept")
	assert_eq(store.power_up_count(ProgressStore.POWER_UP_POP), 2, "power-ups kept")
	assert_true(store.is_unlocked(1), "book kept")
	store.unlock_all_levels()
	# SOU-185 (M5-AC-11): was `assert_eq(store.unlocked, 30, "every level open")`.
	assert_eq(store.unlocked, 40, "every level open")
	assert_eq(store.total_stars(), 0, "no star given")
	assert_eq(store.coins, 50, "no coin given")
	store.save()
	store.delete_files()
	assert_eq(store.unlocked, 1, "Reset progress clears the climb too")
	_clean()
	return true


## SOU-185 (m5 7.2, M5-AC-10): a save of the 6-tier climb with `6-5` cleared and
## `unlocked` = 30 (the old cap) opens `7-1`; stars, coins and `tiers_paid` are kept.
func test_a_finished_six_tier_climb_opens_7_1_on_load() -> bool:
	_clean()
	var balance: Balance = _balance()
	_write(PATH, "\n".join([
		"[meta]", "version=3",
		"[coins]", "balance=1685",
		"[levels]", "c_6_4=7", "c_6_5=7", "c_7_2=0",
		"[climb]", "unlocked=30", "tiers_paid=63",
	]))
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	assert_eq(store.unlocked, 31, "7-1 (index 31) is open")
	assert_eq(store.coins, 1685, "coins kept")
	assert_eq(store.tiers_paid, 63, "tiers_paid kept")
	assert_eq(store.total_stars(), 6, "stars kept")
	# A save that is behind its own clears never goes down, and nothing passes level_count().
	_write(PATH, "[meta]\nversion=3\n[levels]\nc_2_1=1\n[climb]\nunlocked=20\n")
	assert_eq(ProgressStore.load_from(balance, PATH).unlocked, 20, "unlocked is never lowered")
	_write(PATH, "[meta]\nversion=3\n[levels]\nc_8_5=1\n[climb]\nunlocked=40\n")
	assert_eq(ProgressStore.load_from(balance, PATH).unlocked, 40, "8-5 cleared keeps 40, never 41")
	_clean()
	return true


# --- Version 3 (m4-design.md section 8, M4-AC-17 to 19, 21, 30, 52, 53) -------

## The decor ids with three copies (enough for more than 16 placements).
const MULTI_DECOR: Array[String] = ["pebbles", "seagrass", "starfish", "kelp", "spiral_shell", "bubble_stream"]


func test_a_version_2_file_loads_unchanged_and_gains_empty_m4_sections() -> bool:
	_clean()
	var balance: Balance = _balance()
	_write(PATH, "\n".join([
		"[meta]", "version=2", "starter_granted=true",
		"[coins]", "balance=640", "lifetime=2000",
		"[powerups]", "pop=1", "shrink=2", "wave=0",
		"[book]", "date_4=\"2026-12-03\"", "count_4=6", "seen_4=true",
		"[levels]", "c_2_5=7", "t_2_5=3",
		"[climb]", "unlocked=11", "tiers_paid=3",
		"[rules_seen]", "tide=true",
		"[daily]", "last_cleared=\"2026-12-06\"",
	]))
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	assert_eq(store.source, ProgressStore.SOURCE_FILE, "the M3 file loads")
	assert_eq(store.coins, 640, "coins intact")
	assert_eq(store.lifetime_coins, 2000, "lifetime intact")
	assert_eq([store.power_up_count("pop"), store.power_up_count("shrink")], [1, 2], "power-ups intact")
	assert_true(store.is_unlocked(4) and store.book_count(4) == 6 and store.is_seen(4), "book intact")
	assert_eq(store.stars_mask("2-5"), 7, "stars intact")
	assert_eq(store.attempts("2-5"), 3, "attempts intact")
	assert_eq(store.unlocked, 11, "climb intact")
	assert_eq(store.tiers_paid, 3, "tiers intact")
	assert_true(store.is_rule_seen(ProgressStore.RULE_TIDE), "rules intact")
	assert_eq(store.daily_last_cleared, "2026-12-06", "daily intact")
	# The aquarium is empty, with the default backdrop.
	assert_eq(store.aquarium_backdrop, "blue_lagoon", "Blue Lagoon is active")
	assert_true(store.is_backdrop_owned("blue_lagoon"), "Blue Lagoon is owned")
	for item_id: String in store.decor_ids():
		assert_eq(store.owned_count(item_id), 0, "%s not owned" % item_id)
	for item_id: String in store.paid_backdrop_ids():
		assert_true(not store.is_backdrop_owned(item_id), "%s not owned" % item_id)
	assert_eq(store.placement_count(), 0, "nothing placed")
	assert_eq(store.trophy_seen, 0, "no trophy seen")
	# Trophies cleared before M4 are owned at once (2.5, AC-17).
	assert_true(store.is_trophy_owned("trophy_1") and store.is_trophy_owned("trophy_2"), "tiers 1 and 2 give their trophies")
	assert_true(not store.is_trophy_owned("trophy_3"), "tier 3 not cleared")
	assert_eq(store.ads_day, "", "no ad day")
	assert_eq(store.ads_total, 0, "no ad counted")
	assert_eq(store.ads_lifetime, 0, "no ad ever")
	for placement: String in ProgressStore.AD_PLACEMENTS:
		assert_eq(store.ads_granted_on(placement, ""), 0, "%s at 0" % placement)
	assert_true(not store.leaderboard_opted_in, "not opted in")
	assert_eq(store.submitted_value(ProgressStore.BOARD_BEST), 0, "nothing submitted (best)")
	assert_eq(store.submitted_value(ProgressStore.BOARD_STARS), 0, "nothing submitted (stars)")

	assert_eq(store.save(), OK, "save")
	var config: ConfigFile = ConfigFile.new()
	config.load(PATH)
	# SOU-203 (m6 8.1): was version 3; the next write is now version 5.
	assert_eq(config.get_value("meta", "version"), 5, "the next write is version 5")
	assert_eq(config.get_value("coins", "balance"), 640, "coins written back")
	assert_eq(config.get_value("climb", "tiers_paid"), 3, "climb written back")
	assert_eq(config.get_value("daily", "last_cleared"), "2026-12-06", "daily written back")
	# The section 8.1 layout.
	assert_eq(config.get_value("aquarium", "backdrop"), "blue_lagoon", "aquarium/backdrop")
	assert_eq(store.decor_ids().size(), 15, "15 decor items in the catalogue")
	for item_id: String in store.decor_ids():
		assert_eq(config.get_value("aquarium", "own_" + item_id), 0, "aquarium/own_%s" % item_id)
	assert_eq(store.paid_backdrop_ids(), ["sunset_reef", "deep_blue", "kelp_forest"] as Array[String], "three paid backdrops")
	for item_id: String in store.paid_backdrop_ids():
		assert_eq(config.get_value("aquarium", "backdrop_" + item_id), false, "aquarium/backdrop_%s" % item_id)
	assert_true(not config.has_section_key("aquarium", "backdrop_blue_lagoon"), "the default backdrop has no owned key")
	assert_true(not config.has_section_key("aquarium", "own_trophy_1"), "trophies have no own key")
	assert_eq(config.get_value("aquarium", "placed_count"), 0, "aquarium/placed_count")
	assert_eq(config.get_value("aquarium", "trophy_seen"), 0, "aquarium/trophy_seen")
	assert_eq(config.get_value("aquarium", "tab"), 0, "aquarium/tab")
	assert_eq(config.get_section_keys("aquarium").size(), 1 + 15 + 3 + 3, "backdrop, 15 own, 3 backdrop flags, count, seen, tab")
	assert_eq(config.get_value("ads", "day"), "", "ads/day")
	for key: String in ["total", "revive", "extra_drops", "chest", "lifetime"]:
		assert_eq(config.get_value("ads", key), 0, "ads/%s" % key)
	assert_eq(config.get_section_keys("ads").size(), 6, "six ad keys")
	assert_eq(config.get_value("leaderboard", "opted_in"), false, "leaderboard/opted_in")
	assert_eq(config.get_value("leaderboard", "submitted_best"), 0, "leaderboard/submitted_best")
	assert_eq(config.get_value("leaderboard", "submitted_stars"), 0, "leaderboard/submitted_stars")
	assert_eq(config.get_section_keys("leaderboard").size(), 3, "three leaderboard keys")
	_clean()
	return true


func test_a_version_1_file_gains_empty_m4_sections_too() -> bool:
	_clean()
	_write(PATH, "[meta]\nversion=1\n[coins]\nbalance=12\n")
	var store: ProgressStore = ProgressStore.load_from(_balance(), PATH)
	assert_eq(store.coins, 12, "coins intact")
	assert_eq(store.aquarium_backdrop, "blue_lagoon", "default backdrop")
	assert_eq(store.placement_count(), 0, "empty tank")
	assert_true(not store.is_trophy_owned("trophy_1"), "no trophy")
	assert_eq(store.save(), OK, "save")
	var config: ConfigFile = ConfigFile.new()
	config.load(PATH)
	# SOU-203 (m6 8.1): was version 3.
	assert_eq(config.get_value("meta", "version"), 5, "written as version 5")
	assert_true(config.has_section("aquarium") and config.has_section("ads") and config.has_section("leaderboard"), "the three M4 sections")
	_clean()
	return true


func test_m4_sections_round_trip() -> bool:
	_clean()
	var balance: Balance = _balance()
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	store.tiers_paid = 1
	assert_true(store.set_owned_count("seagrass", 2), "own 2 seagrass")
	assert_true(store.set_owned_count("glow_jelly", 1), "own the glow jelly")
	assert_true(store.set_backdrop_owned("deep_blue", true), "own Deep Blue")
	assert_true(store.set_active_backdrop("deep_blue"), "Deep Blue active")
	assert_eq(store.add_placement("seagrass", 320, 1000), 0, "seagrass placed first")
	assert_eq(store.add_placement("glow_jelly", 500, 400), 1, "glow jelly placed second")
	assert_eq(store.add_placement("trophy_1", 700, 0), 2, "trophy placed third")
	assert_eq(store.add_placement("seagrass", 100, 0), 3, "second seagrass placed")
	store.set_trophy_seen(1)
	store.aquarium_tab = 4
	assert_true(store.record_ad_reward(ProgressStore.AD_REVIVE, "2026-12-07"), "a revive reward")
	assert_true(store.record_ad_reward(ProgressStore.AD_CHEST, "2026-12-07"), "a chest reward")
	store.leaderboard_opted_in = true
	assert_true(store.set_submitted_value(ProgressStore.BOARD_BEST, 15320), "best submitted")
	assert_true(store.set_submitted_value(ProgressStore.BOARD_STARS, 14), "stars submitted")
	assert_eq(store.save(), OK, "save")

	var config: ConfigFile = ConfigFile.new()
	config.load(PATH)
	assert_eq(config.get_value("aquarium", "backdrop"), "deep_blue", "aquarium/backdrop")
	assert_eq(config.get_value("aquarium", "own_seagrass"), 2, "aquarium/own_seagrass")
	assert_eq(config.get_value("aquarium", "backdrop_deep_blue"), true, "aquarium/backdrop_deep_blue")
	assert_eq(config.get_value("aquarium", "placed_count"), 4, "aquarium/placed_count")
	assert_eq(config.get_value("aquarium", "p_1"), "seagrass,320,1000", "aquarium/p_1")
	assert_eq(config.get_value("aquarium", "p_2"), "glow_jelly,500,400", "aquarium/p_2")
	assert_eq(config.get_value("aquarium", "p_3"), "trophy_1,700,0", "aquarium/p_3")
	assert_eq(config.get_value("aquarium", "trophy_seen"), 1, "aquarium/trophy_seen")
	assert_eq(config.get_value("aquarium", "tab"), 4, "aquarium/tab")
	assert_eq(config.get_value("ads", "day"), "2026-12-07", "ads/day")
	assert_eq(config.get_value("ads", "total"), 2, "ads/total")
	assert_eq(config.get_value("ads", "revive"), 1, "ads/revive")
	assert_eq(config.get_value("ads", "extra_drops"), 0, "ads/extra_drops")
	assert_eq(config.get_value("ads", "chest"), 1, "ads/chest")
	assert_eq(config.get_value("ads", "lifetime"), 2, "ads/lifetime")
	assert_eq(config.get_value("leaderboard", "opted_in"), true, "leaderboard/opted_in")
	assert_eq(config.get_value("leaderboard", "submitted_best"), 15320, "leaderboard/submitted_best")
	assert_eq(config.get_value("leaderboard", "submitted_stars"), 14, "leaderboard/submitted_stars")

	var reloaded: ProgressStore = ProgressStore.load_from(balance, PATH)
	assert_eq(reloaded.aquarium_backdrop, "deep_blue", "backdrop survives a restart")
	assert_eq(reloaded.owned_count("seagrass"), 2, "owned survives")
	assert_eq(reloaded.owned_count("glow_jelly"), 1, "owned survives (water)")
	assert_true(reloaded.is_backdrop_owned("deep_blue") and not reloaded.is_backdrop_owned("sunset_reef"), "backdrops owned")
	var expected: Array[Dictionary] = [
		{"id": "seagrass", "x": 320, "y": 1000},
		{"id": "glow_jelly", "x": 500, "y": 400},
		{"id": "trophy_1", "x": 700, "y": 0},
		{"id": "seagrass", "x": 100, "y": 0},
	]
	assert_eq(reloaded.placements(), expected, "placements survive in draw order")
	assert_eq(reloaded.placed_decor_count(), 3, "the trophy is not counted")
	assert_true(reloaded.is_trophy_seen(1) and not reloaded.is_trophy_seen(2), "trophy_seen survives")
	assert_eq(reloaded.aquarium_tab, 4, "tab survives")
	assert_eq(reloaded.ads_total_on("2026-12-07"), 2, "ad total survives")
	assert_eq(reloaded.ads_granted_on(ProgressStore.AD_REVIVE, "2026-12-07"), 1, "revive count survives")
	assert_eq(reloaded.ads_granted_on(ProgressStore.AD_CHEST, "2026-12-07"), 1, "chest count survives")
	assert_eq(reloaded.ads_lifetime, 2, "lifetime survives")
	assert_true(reloaded.leaderboard_opted_in, "opt-in survives")
	assert_eq(reloaded.submitted_value(ProgressStore.BOARD_BEST), 15320, "submitted best survives")
	assert_eq(reloaded.submitted_value(ProgressStore.BOARD_STARS), 14, "submitted stars survive")
	_clean()
	return true


func test_m4_values_out_of_range_are_clamped() -> bool:
	_clean()
	var balance: Balance = _balance()
	_write(PATH, "\n".join([
		"[meta]", "version=3",
		"[climb]", "tiers_paid=1",
		"[aquarium]", "backdrop=\"kelp_forest\"",
		"own_pebbles=9", "own_anchor=-2", "own_kelp=\"three\"", "own_coral_castle=1",
		"backdrop_sunset_reef=\"yes\"", "backdrop_kelp_forest=false",
		"trophy_seen=500", "tab=99",
		"[ads]", "day=20261207", "total=40", "revive=12", "extra_drops=-1", "chest=3", "lifetime=-8",
		"[leaderboard]", "opted_in=\"true\"", "submitted_best=9999999999", "submitted_stars=-4",
	]))
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	assert_eq(store.source, ProgressStore.SOURCE_FILE, "the file loads")
	assert_eq(store.owned_count("pebbles"), 3, "own clamped to the item's max")
	assert_eq(store.owned_count("anchor"), 0, "own clamped to 0")
	assert_eq(store.owned_count("kelp"), 0, "a wrong type reads as 0")
	assert_eq(store.owned_count("coral_castle"), 1, "a valid count is kept")
	assert_true(not store.is_backdrop_owned("sunset_reef"), "a non-bool backdrop flag is false")
	assert_eq(store.aquarium_backdrop, "blue_lagoon", "an unowned active backdrop falls back to the default")
	# SOU-185 (m5 7.2): was `assert_eq(store.trophy_seen, 63, "trophy_seen clamped to six bits")`.
	assert_eq(store.trophy_seen, 255, "trophy_seen clamped to eight bits")
	assert_eq(store.aquarium_tab, 5, "tab clamped to the six tabs")
	assert_eq(store.ads_day, "", "a non-string day is empty")
	assert_eq(store.ads_total, balance.get_int("ads_per_day_max"), "total clamped to ads_per_day_max")
	assert_eq(store.ad_cap(ProgressStore.AD_REVIVE), balance.get_int("revive_per_day"), "revive cap from the data")
	assert_eq(store.ads_granted_on(ProgressStore.AD_REVIVE, ""), balance.get_int("revive_per_day"), "revive clamped to revive_per_day")
	assert_eq(store.ads_granted_on(ProgressStore.AD_EXTRA_DROPS, ""), 0, "extra_drops clamped to 0")
	assert_eq(store.ads_granted_on(ProgressStore.AD_CHEST, ""), 1, "chest clamped to 0 or 1")
	assert_eq(store.ads_lifetime, 0, "lifetime never negative")
	assert_true(not store.leaderboard_opted_in, "a non-bool opt-in is false")
	assert_eq(store.submitted_value(ProgressStore.BOARD_BEST), ProgressStore.INT32_MAX, "submitted_best clamped to 2,147,483,647")
	assert_eq(store.submitted_value(ProgressStore.BOARD_STARS), 0, "submitted_stars clamped to 0")
	_write(PATH, "[meta]\nversion=3\n[aquarium]\nbackdrop=\"no_such_backdrop\"\n")
	assert_eq(ProgressStore.load_from(balance, PATH).aquarium_backdrop, "blue_lagoon", "an unknown backdrop reads as the default")
	_clean()
	return true


func test_bad_placements_are_dropped_and_positions_clamped() -> bool:
	_clean()
	var balance: Balance = _balance()
	# p_1 kept and clamped; p_2 unknown id; p_3 not owned; p_4 a second copy
	# with one owned; p_5 the trophy of a tier not cleared; p_6 an owned trophy
	# (kept); p_7 the same trophy twice; p_8 a backdrop; p_9 bad format; p_10
	# not a string; p_11 not a number; p_12 kept; p_13 past placed_count.
	_write(PATH, "\n".join([
		"[meta]", "version=3",
		"[climb]", "tiers_paid=2",
		"[aquarium]", "own_seagrass=1", "own_anchor=1", "backdrop_deep_blue=true",
		"placed_count=12",
		"p_1=\"seagrass,1500,-20\"",
		"p_2=\"no_such_item,100,100\"",
		"p_3=\"kelp,100,100\"",
		"p_4=\"seagrass,200,100\"",
		"p_5=\"trophy_1,300,0\"",
		"p_6=\"trophy_2,400,0\"",
		"p_7=\"trophy_2,450,0\"",
		"p_8=\"deep_blue,10,10\"",
		"p_9=\"anchor,10\"",
		"p_10=42",
		"p_11=\"anchor,ten,10\"",
		"p_12=\"anchor,600,700\"",
		"p_13=\"anchor,1,1\"",
	]))
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	assert_eq(store.source, ProgressStore.SOURCE_FILE, "the file loads with no error")
	var expected: Array[Dictionary] = [
		{"id": "seagrass", "x": 1000, "y": 0},
		{"id": "trophy_2", "x": 400, "y": 0},
		{"id": "anchor", "x": 600, "y": 700},
	]
	assert_eq(store.placements(), expected, "only the valid placements, clamped, in order")
	assert_eq(store.save(), OK, "save")
	var config: ConfigFile = ConfigFile.new()
	config.load(PATH)
	assert_eq(config.get_value("aquarium", "placed_count"), 3, "three written")
	assert_eq(config.get_value("aquarium", "p_3"), "anchor,600,700", "renumbered")
	for number: int in range(4, 14):
		assert_true(not config.has_section_key("aquarium", "p_%d" % number), "old p_%d removed" % number)
	_write(PATH, "[meta]\nversion=3\n[aquarium]\nown_pebbles=1\nplaced_count=500\np_1=\"pebbles,5,5\"\n")
	assert_eq(ProgressStore.load_from(balance, PATH).placement_count(), 1, "a huge placed_count reads what is there")
	_clean()
	return true


func test_more_than_the_placed_limit_keeps_the_first() -> bool:
	_clean()
	var balance: Balance = _balance()
	var limit: int = balance.get_int("aquarium_max_placed")
	# SOU-185 (m5 7.2): was `tiers_paid=63` (every trophy of six tiers); now 255.
	var lines: Array[String] = ["[meta]", "version=3", "[climb]", "tiers_paid=255", "[aquarium]"]
	for item_id: String in MULTI_DECOR:
		lines.append("own_%s=3" % item_id)
	var number: int = 0
	for item_id: String in MULTI_DECOR:
		for copy: int in 3:
			number += 1
			lines.append("p_%d=\"%s,%d,0\"" % [number, item_id, number * 10])
	number += 1
	lines.append("p_%d=\"trophy_6,900,0\"" % number)
	lines.append("placed_count=%d" % number)
	_write(PATH, "\n".join(lines))
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	assert_true(number - 1 > limit, "the file has more than %d decor placements" % limit)
	assert_eq(store.placed_decor_count(), limit, "the first %d decor items are kept" % limit)
	assert_eq(store.placements()[limit - 1]["x"], limit * 10, "the kept ones are the first")
	assert_eq(store.placed_count_of("trophy_6"), 1, "a trophy is not counted toward the limit")
	assert_true(not store.can_place("bubble_stream"), "a full tank takes no more decor")
	assert_eq(store.add_placement("bubble_stream", 0, 0), -1, "add refused when full")
	assert_true(store.can_place("trophy_1"), "an owned trophy can still be placed")
	_clean()
	return true


func test_aquarium_api() -> bool:
	_clean()
	var store: ProgressStore = ProgressStore.load_from(_balance(), PATH)
	assert_eq(store.default_backdrop(), "blue_lagoon", "default backdrop from the data")
	# SOU-185 (m5 7.3): was `assert_eq(store.trophy_ids().size(), 6, "six trophies")`.
	assert_eq(store.trophy_ids().size(), 8, "eight trophies")
	assert_eq(store.trophy_tier("trophy_8"), 8, "trophy_8 is tier 8 (bit 7)")
	assert_eq(store.item_kind("bubble_stream"), ProgressStore.KIND_WATER, "water kind")
	assert_eq(store.item_kind("kelp"), ProgressStore.KIND_FLOOR, "floor kind")
	assert_eq(store.item_kind("trophy_3"), ProgressStore.KIND_FLOOR, "trophies stand on the sand")
	assert_eq(store.item_kind("deep_blue"), "", "a backdrop is not placed")
	assert_eq(store.max_owned("pebbles"), 3, "max from the data")
	assert_true(not store.set_owned_count("trophy_1", 1), "a trophy is never owned by count")
	assert_true(not store.set_owned_count("sunset_reef", 1), "a backdrop is not decor")
	assert_true(not store.set_owned_count("nothing", 1), "unknown id")
	store.set_owned_count("kelp", 7)
	assert_eq(store.owned_count("kelp"), 3, "set clamps to max_owned")
	assert_true(not store.can_place("anchor"), "nothing owned, nothing placed")
	assert_eq(store.add_placement("kelp", -5, 2000), 0, "placed")
	assert_eq(store.placements()[0], {"id": "kelp", "x": 0, "y": 1000}, "add clamps the position")
	store.add_placement("kelp", 200, 0)
	store.add_placement("kelp", 300, 0)
	assert_eq(store.add_placement("kelp", 400, 0), -1, "no fourth copy")
	assert_true(store.move_placement(1, 1234, -1), "moved")
	assert_eq(store.placements()[1], {"id": "kelp", "x": 1000, "y": 0}, "move clamps the position")
	assert_true(not store.move_placement(9, 0, 0), "bad index")
	assert_true(store.remove_placement(0), "put away")
	assert_eq(store.placed_count_of("kelp"), 2, "two left in the tank")
	assert_eq(store.owned_count("kelp"), 3, "still owned")
	assert_true(not store.remove_placement(-1), "bad index")
	store.set_owned_count("kelp", 1)
	assert_eq(store.placed_count_of("kelp"), 1, "lowering the owned count removes the extra placements")
	var copy: Array[Dictionary] = store.placements()
	copy[0]["x"] = 5
	assert_true(store.placements()[0]["x"] != 5, "placements() is a copy")
	# Backdrops.
	assert_true(not store.set_active_backdrop("kelp_forest"), "an unowned backdrop cannot be active")
	assert_true(not store.set_active_backdrop("kelp"), "decor is not a backdrop")
	assert_true(not store.set_backdrop_owned("blue_lagoon", false), "the default is always owned")
	store.set_backdrop_owned("kelp_forest", true)
	assert_true(store.set_active_backdrop("kelp_forest"), "owned backdrop active")
	store.set_backdrop_owned("kelp_forest", false)
	assert_eq(store.aquarium_backdrop, "blue_lagoon", "losing the active backdrop falls back to the default")
	# Trophies follow tiers_paid.
	assert_true(not store.can_place("trophy_4"), "unowned trophy")
	store.tiers_paid = 1 << 3
	assert_true(store.is_trophy_owned("trophy_4") and store.trophy_tier("trophy_4") == 4, "tier 4 bit gives trophy_4")
	assert_true(store.add_placement("trophy_4", 10, 0) >= 0, "trophy placed")
	assert_true(not store.can_place("trophy_4"), "a trophy is placed once")
	store.set_trophy_seen(4)
	store.set_trophy_seen(9)
	assert_eq(store.trophy_seen, 8, "only real tiers are marked seen")
	_clean()
	return true


func test_ad_counters_follow_the_local_day() -> bool:
	_clean()
	var balance: Balance = _balance()
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	var cap: int = balance.get_int("ads_per_day_max")
	assert_eq(store.ads_cap(), cap, "global cap from the data")
	assert_true(not store.record_ad_reward("double_coins", "2026-12-07"), "a cut placement is not counted")
	for index: int in 3:
		store.record_ad_reward(ProgressStore.AD_REVIVE, "2026-12-07")
	assert_eq(store.ads_granted_on(ProgressStore.AD_REVIVE, "2026-12-07"), 3, "three revives today")
	assert_eq(store.ads_total_on("2026-12-07"), 3, "three in all")
	assert_eq(store.ads_granted_on(ProgressStore.AD_REVIVE, "2026-12-08"), 0, "another day reads 0")
	for index: int in 20:
		store.record_ad_reward(ProgressStore.AD_EXTRA_DROPS, "2026-12-07")
		store.record_ad_reward(ProgressStore.AD_CHEST, "2026-12-07")
	assert_eq(store.ads_granted_on(ProgressStore.AD_EXTRA_DROPS, "2026-12-07"), balance.get_int("extra_drops_per_day"), "per-placement count capped")
	assert_eq(store.ads_granted_on(ProgressStore.AD_CHEST, "2026-12-07"), 1, "chest 0 or 1")
	assert_eq(store.ads_total_on("2026-12-07"), cap, "total never above ads_per_day_max")
	assert_eq(store.ads_lifetime, 43, "lifetime counts every grant")
	# A new day, and a day in the past (the clock set back), both reset.
	assert_true(store.roll_ads_day("2026-12-08"), "next day resets")
	assert_eq(store.ads_total, 0, "total reset")
	assert_true(not store.roll_ads_day("2026-12-08"), "same day keeps")
	store.record_ad_reward(ProgressStore.AD_REVIVE, "2026-12-08")
	store.record_ad_reward(ProgressStore.AD_REVIVE, "2026-12-01")
	assert_eq(store.ads_day, "2026-12-01", "an earlier date is a new day too")
	assert_eq(store.ads_granted_on(ProgressStore.AD_REVIVE, "2026-12-01"), 1, "counted from 0")
	store.reset_ad_counters()
	assert_eq(store.ads_day, "", "Reset ad counters clears the day")
	assert_eq(store.ads_total, 0, "and the total")
	assert_eq(store.ads_lifetime, 45, "the lifetime count is kept")
	_clean()
	return true


func test_leaderboard_values() -> bool:
	_clean()
	var store: ProgressStore = ProgressStore.load_from(_balance(), PATH)
	assert_true(not store.set_submitted_value("level", 5), "unknown board")
	assert_true(store.set_submitted_value(ProgressStore.BOARD_BEST, -3), "best set")
	assert_eq(store.submitted_value(ProgressStore.BOARD_BEST), 0, "clamped to 0")
	store.set_submitted_value(ProgressStore.BOARD_STARS, 90)
	assert_eq(store.submitted_value(ProgressStore.BOARD_STARS), 90, "stars set")
	assert_eq(store.submitted_value("level"), 0, "unknown board reads 0")
	_clean()
	return true


func test_reset_progress_clears_m4_and_clear_level_progress_drops_trophies() -> bool:
	_clean()
	var balance: Balance = _balance()
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	store.coins = 80
	store.tiers_paid = 3
	store.set_owned_count("anchor", 1)
	store.set_backdrop_owned("sunset_reef", true)
	store.set_active_backdrop("sunset_reef")
	store.add_placement("anchor", 100, 0)
	store.add_placement("trophy_2", 200, 0)
	store.set_trophy_seen(2)
	store.record_ad_reward(ProgressStore.AD_CHEST, "2026-12-07")
	store.leaderboard_opted_in = true
	store.set_submitted_value(ProgressStore.BOARD_BEST, 500)
	# Clear level progress (debug): the trophies go with [climb] (2.5).
	store.clear_level_progress()
	assert_true(not store.is_trophy_owned("trophy_2"), "trophy lost with tiers_paid")
	var expected: Array[Dictionary] = [{"id": "anchor", "x": 100, "y": 0}]
	assert_eq(store.placements(), expected, "its placement is dropped, the decor stays")
	assert_eq(store.owned_count("anchor"), 1, "decor kept")
	assert_eq(store.aquarium_backdrop, "sunset_reef", "backdrop kept")
	assert_eq(store.ads_lifetime, 1, "ad counters kept")
	assert_true(store.leaderboard_opted_in, "opt-in kept")
	# A file whose trophy is no longer owned drops it on load too.
	store.tiers_paid = 2
	store.add_placement("trophy_2", 200, 0)
	store.save()
	var config: ConfigFile = ConfigFile.new()
	config.load(PATH)
	config.set_value("climb", "tiers_paid", 0)
	config.save(PATH)
	assert_eq(ProgressStore.load_from(balance, PATH).placed_count_of("trophy_2"), 0, "an unowned trophy placement is dropped on load")
	# Reset progress (debug): everything, M4 included (8.1, AC-21).
	store.save()
	store.delete_files()
	assert_true(not FileAccess.file_exists(PATH), "file deleted")
	assert_eq(store.owned_count("anchor"), 0, "decor cleared")
	assert_true(not store.is_backdrop_owned("sunset_reef"), "backdrops cleared")
	assert_eq(store.aquarium_backdrop, "blue_lagoon", "default backdrop")
	assert_eq(store.placement_count(), 0, "tank empty")
	assert_eq(store.trophy_seen, 0, "trophy_seen cleared")
	assert_eq(store.ads_lifetime, 0, "ad counters cleared")
	assert_eq(store.ads_day, "", "ad day cleared")
	assert_true(not store.leaderboard_opted_in, "opt-in cleared")
	assert_eq(store.submitted_value(ProgressStore.BOARD_BEST), 0, "submissions cleared")
	_clean()
	return true


func test_unknown_aquarium_keys_survive_a_save() -> bool:
	_clean()
	_write(PATH, "[meta]\nversion=3\n[aquarium]\nown_future_lamp=2\nzoom=3\n[ads]\nfuture_slot=1\n")
	var store: ProgressStore = ProgressStore.load_from(_balance(), PATH)
	assert_eq(store.save(), OK, "save")
	var config: ConfigFile = ConfigFile.new()
	config.load(PATH)
	assert_eq(config.get_value("aquarium", "own_future_lamp", 0), 2, "unknown own key kept")
	assert_eq(config.get_value("aquarium", "zoom", 0), 3, "unknown aquarium key kept")
	assert_eq(config.get_value("ads", "future_slot", 0), 1, "unknown ads key kept")
	_clean()
	return true


# --- Version 5 (m6-design.md section 8, M6-AC-5, 12, 14, 15) ------------------

const COIN_SKINS: Array[String] = [
	"cs_candy_shore", "cs_neon_reef", "pt_twilight_reef", "pt_emerald_cove", "fx_sparkle_burst", "fx_confetti_pop",
]
const EARNED_SKINS: Array[String] = ["fx_pearl_shimmer", "fx_tide_ribbons"]
const DEFAULT_SKINS: Dictionary = {"creature_set": "cs_classic", "pool_theme": "pt_classic", "merge_effect": "fx_classic"}


func _assert_default_skins(store: ProgressStore, label: String) -> void:
	for category: String in DEFAULT_SKINS:
		assert_eq(store.equipped_skin(category), DEFAULT_SKINS[category], "%s: %s equips its default" % [label, category])
		assert_true(store.is_skin_owned(DEFAULT_SKINS[category]), "%s: %s owned" % [label, DEFAULT_SKINS[category]])
	for skin_id: String in COIN_SKINS + EARNED_SKINS:
		assert_true(not store.is_skin_owned(skin_id), "%s: %s not owned" % [label, skin_id])


## The [skins] section of m6 8.1 as written: 6 own_, 3 eq_, 2 seen_.
func _assert_skins_layout(config: ConfigFile, label: String) -> void:
	assert_true(config.has_section("skins"), "%s: [skins] written" % label)
	if not config.has_section("skins"):
		return
	for skin_id: String in COIN_SKINS:
		assert_eq(config.get_value("skins", "own_" + skin_id), false, "%s: skins/own_%s" % [label, skin_id])
	assert_eq(config.get_value("skins", "eq_cs"), "cs_classic", "%s: skins/eq_cs" % label)
	assert_eq(config.get_value("skins", "eq_pt"), "pt_classic", "%s: skins/eq_pt" % label)
	assert_eq(config.get_value("skins", "eq_fx"), "fx_classic", "%s: skins/eq_fx" % label)
	for skin_id: String in EARNED_SKINS:
		assert_eq(config.get_value("skins", "seen_" + skin_id), false, "%s: skins/seen_%s" % [label, skin_id])
	assert_eq(config.get_section_keys("skins").size(), 6 + 3 + 2, "%s: 11 skin keys" % label)
	assert_true(not config.has_section_key("skins", "own_cs_classic"), "%s: a default needs no own key" % label)
	assert_true(not config.has_section_key("skins", "own_fx_pearl_shimmer"), "%s: an earned skin is never stored as owned" % label)


## M6-AC-5: a new install owns exactly the three defaults and equips them.
func test_a_new_install_owns_and_equips_the_three_default_skins() -> bool:
	_clean()
	var store: ProgressStore = ProgressStore.load_from(_balance(), PATH)
	_assert_default_skins(store, "new install")
	assert_eq(store.save(), OK, "save")
	var config: ConfigFile = ConfigFile.new()
	config.load(PATH)
	assert_eq(config.get_value("meta", "version"), 5, "written as version 5")
	_assert_skins_layout(config, "new install")
	_clean()
	return true


## M6-AC-14: a version 3 file (the M5 build wrote 3 with `[events]` in it) and a
## version 4 file load with everything kept and the defaults equipped; the
## next write is version 5 and keeps every section.
func test_version_3_and_4_files_keep_everything_and_gain_skins() -> bool:
	var balance: Balance = _balance()
	for version: int in [3, 4]:
		_clean()
		_write(PATH, "\n".join([
			"[meta]", "version=%d" % version, "starter_granted=true",
			"[coins]", "balance=2345", "lifetime=9000",
			"[powerups]", "pop=2", "shrink=1", "wave=3",
			"[book]", "date_5=\"2026-12-01\"", "count_5=9", "seen_5=true",
			"[levels]", "c_7_3=5", "t_7_3=4", "f_7_3=2",
			"[climb]", "unlocked=34", "tiers_paid=63",
			"[rules_seen]", "shark=true",
			"[daily]", "last_cleared=\"2026-12-08\"",
			"[events]", "seen=true", "c_E_03=true", "t_E_03=6", "f_E_04=2",
			"[aquarium]", "backdrop=\"sunset_reef\"", "backdrop_sunset_reef=true", "own_pebbles=2",
			"placed_count=1", "p_1=\"pebbles,300,950\"", "trophy_seen=3", "tab=2",
			"[ads]", "day=\"2026-12-08\"", "total=3", "chest=1", "lifetime=40",
			"[leaderboard]", "opted_in=true", "submitted_best=8800", "submitted_stars=71",
		]))
		var label: String = "version %d" % version
		var store: ProgressStore = ProgressStore.load_from(balance, PATH)
		assert_eq(store.source, ProgressStore.SOURCE_FILE, "%s loads" % label)
		assert_eq([store.coins, store.lifetime_coins], [2345, 9000], "%s: coins kept" % label)
		assert_eq([store.power_up_count("pop"), store.power_up_count("shrink"), store.power_up_count("wave")], [2, 1, 3], "%s: power-ups kept" % label)
		assert_true(store.is_unlocked(5) and store.book_count(5) == 9 and store.is_seen(5), "%s: book kept" % label)
		assert_eq([store.stars_mask("7-3"), store.attempts("7-3"), store.fails_in_a_row("7-3")], [5, 4, 2], "%s: level kept" % label)
		assert_eq([store.unlocked, store.tiers_paid], [34, 63], "%s: climb kept" % label)
		assert_true(store.is_rule_seen(ProgressStore.RULE_SHARK), "%s: rules kept" % label)
		assert_eq(store.daily_last_cleared, "2026-12-08", "%s: daily kept" % label)
		assert_true(store.events_seen and store.is_event_cleared("E-03"), "%s: events kept" % label)
		assert_eq([store.event_attempts_of("E-03"), store.event_fails_in_a_row("E-04")], [6, 2], "%s: event counters kept" % label)
		assert_eq(store.aquarium_backdrop, "sunset_reef", "%s: backdrop kept" % label)
		assert_eq([store.owned_count("pebbles"), store.placement_count(), store.trophy_seen, store.aquarium_tab], [2, 1, 3, 2], "%s: aquarium kept" % label)
		assert_eq([store.ads_total_on("2026-12-08"), store.ads_granted_on("chest", "2026-12-08"), store.ads_lifetime], [3, 1, 40], "%s: ads kept" % label)
		assert_true(store.leaderboard_opted_in, "%s: opt-in kept" % label)
		assert_eq([store.submitted_value("best"), store.submitted_value("stars")], [8800, 71], "%s: submissions kept" % label)
		_assert_default_skins(store, label)
		assert_eq(store.save(), OK, "%s: save" % label)
		var config: ConfigFile = ConfigFile.new()
		config.load(PATH)
		assert_eq(config.get_value("meta", "version"), 5, "%s: the next write is version 5" % label)
		_assert_skins_layout(config, label)
		var again: ProgressStore = ProgressStore.load_from(balance, PATH)
		assert_eq([again.coins, again.unlocked, again.tiers_paid, again.events_cleared_count()], [2345, 34, 63, 1], "%s: kept after the version 5 write" % label)
		assert_eq([again.owned_count("pebbles"), again.placement_count(), again.submitted_value("best")], [2, 1, 8800], "%s: M4 kept after the write" % label)
	_clean()
	return true


## M6-AC-14: owned skins and the equipped ids survive a restart.
func test_owned_and_equipped_skins_survive_a_reload() -> bool:
	_clean()
	var balance: Balance = _balance()
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	assert_true(store.set_skin_owned("cs_neon_reef", true), "own Neon Reef")
	assert_true(store.set_skin_owned("fx_confetti_pop", true), "own Confetti Pop")
	assert_true(store.equip_skin("cs_neon_reef"), "equip Neon Reef")
	assert_true(store.equip_skin("fx_confetti_pop"), "equip Confetti Pop")
	assert_true(not store.equip_skin("pt_twilight_reef"), "an unowned theme cannot be equipped")
	assert_true(not store.equip_skin("no_such_skin"), "an unknown id cannot be equipped")
	assert_true(not store.set_skin_owned("cs_classic", false), "a default is not a coin skin")
	assert_true(not store.set_skin_owned("fx_pearl_shimmer", true), "an earned skin cannot be set owned")
	assert_eq(store.save(), OK, "save")
	var config: ConfigFile = ConfigFile.new()
	config.load(PATH)
	assert_eq(config.get_value("skins", "own_cs_neon_reef"), true, "own flag written")
	assert_eq(config.get_value("skins", "eq_cs"), "cs_neon_reef", "eq_cs written")
	assert_eq(config.get_value("skins", "eq_fx"), "fx_confetti_pop", "eq_fx written")
	var again: ProgressStore = ProgressStore.load_from(balance, PATH)
	assert_true(again.is_skin_owned("cs_neon_reef") and again.is_skin_owned("fx_confetti_pop"), "owned after a reload")
	assert_true(not again.is_skin_owned("cs_candy_shore"), "Candy Shore still not owned")
	assert_eq(again.equipped_skin("creature_set"), "cs_neon_reef", "set equipped after a reload")
	assert_eq(again.equipped_skin("pool_theme"), "pt_classic", "theme still Classic")
	assert_eq(again.equipped_skin("merge_effect"), "fx_confetti_pop", "effect equipped after a reload")
	# Equipping Classic is the unequip (6.2 step 5).
	assert_true(again.equip_skin("cs_classic"), "equip Classic")
	assert_eq(again.equipped_skin("creature_set"), "cs_classic", "Classic equipped")
	assert_true(again.is_skin_owned("cs_neon_reef"), "Neon Reef stays owned")
	_clean()
	return true


## m6 8.2 and M6-AC-14: a bad `eq_` (unknown, another category, not owned) is
## replaced by the default silently; booleans are clamped; keys of unknown ids
## are kept in the file but ignored.
func test_bad_skin_keys_are_clamped_and_unknown_ones_kept() -> bool:
	_clean()
	_write(PATH, "\n".join([
		"[meta]", "version=5",
		"[skins]", "own_cs_candy_shore=\"yes\"", "own_pt_emerald_cove=true", "own_cs_future_set=true",
		"eq_cs=\"cs_future_set\"", "eq_pt=\"fx_sparkle_burst\"", "eq_fx=\"fx_sparkle_burst\"",
		"seen_fx_pearl_shimmer=7", "eq_tr=\"tr_comet\"",
	]))
	var store: ProgressStore = ProgressStore.load_from(_balance(), PATH)
	assert_true(not store.is_skin_owned("cs_candy_shore"), "a non-boolean own flag is false")
	assert_true(store.is_skin_owned("pt_emerald_cove"), "a real own flag is read")
	assert_true(not store.is_skin_owned("cs_future_set"), "an unknown id is not owned")
	assert_eq(store.equipped_skin("creature_set"), "cs_classic", "an unknown eq_cs falls back")
	assert_eq(store.equipped_skin("pool_theme"), "pt_classic", "an eq_pt of another category falls back")
	assert_eq(store.equipped_skin("merge_effect"), "fx_classic", "an unowned eq_fx falls back")
	assert_true(not store.is_skin_seen("fx_pearl_shimmer"), "a non-boolean seen flag is false")
	assert_eq(store.save(), OK, "save")
	var config: ConfigFile = ConfigFile.new()
	config.load(PATH)
	assert_eq(config.get_value("skins", "own_cs_candy_shore"), false, "clamped own flag written")
	assert_eq(config.get_value("skins", "eq_pt"), "pt_classic", "eq_pt written as the default")
	assert_eq(config.get_value("skins", "eq_fx"), "fx_classic", "eq_fx written as the default")
	assert_eq(config.get_value("skins", "own_cs_future_set", false), true, "an unknown own key is kept")
	assert_eq(config.get_value("skins", "eq_tr", ""), "tr_comet", "an unknown category key is kept")
	_clean()
	return true


## m6 5.3, 8.2, M6-AC-12: earned skins are owned if and only if their condition
## holds and are never stored as owned; Clear level progress un-owns Tide
## Ribbons and, if equipped, `eq_fx` is the default on the next load.
func test_earned_skins_follow_the_book_and_the_event_maps() -> bool:
	_clean()
	var balance: Balance = _balance()
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	assert_eq(store.skin_earn_progress("fx_pearl_shimmer"), Vector2i(0, 11), "book 0 / 11")
	assert_eq(store.skin_earn_progress("fx_tide_ribbons"), Vector2i(0, 12), "events 0 / 12")
	assert_eq(store.skin_earn_progress("cs_candy_shore"), Vector2i.ZERO, "a coin skin has no progress")
	for size: int in range(1, 11):
		store.book_dates[size - 1] = "2026-12-09"
	assert_eq(store.skin_earn_progress("fx_pearl_shimmer"), Vector2i(10, 11), "book 10 / 11")
	assert_true(not store.is_skin_owned("fx_pearl_shimmer"), "10 of 11 is not enough")
	assert_true(not store.equip_skin("fx_pearl_shimmer"), "a locked earned skin cannot be equipped")
	store.book_dates[10] = "2026-12-09"
	assert_true(store.is_skin_owned("fx_pearl_shimmer"), "the book complete gives Pearl Shimmer")
	var ids: Array[String] = store.event_ids()
	for index: int in 11:
		store.event_cleared[ids[index]] = true
	assert_eq(store.skin_earn_progress("fx_tide_ribbons"), Vector2i(11, 12), "events 11 / 12")
	assert_true(not store.is_skin_owned("fx_tide_ribbons"), "11 maps are not enough")
	store.event_cleared[ids[11]] = true
	assert_true(store.is_skin_owned("fx_tide_ribbons"), "12 maps give Tide Ribbons")
	assert_true(store.equip_skin("fx_tide_ribbons"), "an earned skin can be equipped")
	assert_true(store.mark_skin_seen("fx_tide_ribbons"), "its new mark clears")
	assert_true(not store.mark_skin_seen("fx_tide_ribbons"), "only once")
	assert_eq(store.save(), OK, "save")
	var config: ConfigFile = ConfigFile.new()
	config.load(PATH)
	assert_true(not config.has_section_key("skins", "own_fx_tide_ribbons"), "never stored as owned")
	assert_eq(config.get_value("skins", "eq_fx"), "fx_tide_ribbons", "eq_fx written")
	assert_eq(config.get_value("skins", "seen_fx_tide_ribbons"), true, "seen written")
	# Clear level progress (m3 9.3) clears `[events]` too: Tide Ribbons goes.
	var reloaded: ProgressStore = ProgressStore.load_from(balance, PATH)
	assert_eq(reloaded.equipped_skin("merge_effect"), "fx_tide_ribbons", "still equipped after a reload")
	reloaded.clear_level_progress()
	assert_true(not reloaded.is_skin_owned("fx_tide_ribbons"), "un-owned with the maps cleared")
	assert_true(reloaded.is_skin_owned("fx_pearl_shimmer"), "the book is kept, so Pearl Shimmer stays")
	reloaded.save()
	var after: ProgressStore = ProgressStore.load_from(balance, PATH)
	assert_eq(after.equipped_skin("merge_effect"), "fx_classic", "eq_fx falls back to Classic on the next load")
	# A file that names an earned skin whose condition does not hold falls back too.
	_write(PATH, "[meta]\nversion=5\n[skins]\neq_fx=\"fx_pearl_shimmer\"\n")
	assert_eq(ProgressStore.load_from(balance, PATH).equipped_skin("merge_effect"), "fx_classic", "an unearned eq_fx falls back")
	_clean()
	return true


## m6 8.2, M6-AC-15: the developer buttons and "Reset progress".
func test_skin_developer_buttons_and_reset_progress() -> bool:
	_clean()
	var balance: Balance = _balance()
	var store: ProgressStore = ProgressStore.load_from(balance, PATH)
	store.coins = 77
	store.own_all_skins()
	for skin_id: String in COIN_SKINS:
		assert_true(store.is_skin_owned(skin_id), "own all: %s" % skin_id)
	for skin_id: String in EARNED_SKINS:
		assert_true(not store.is_skin_owned(skin_id), "own all does not touch earned: %s" % skin_id)
	store.unlock_all_earned_skins("2026-12-09")
	for skin_id: String in EARNED_SKINS:
		assert_true(store.is_skin_owned(skin_id), "unlock all earned: %s" % skin_id)
	assert_eq(store.coins, 77, "no coins paid by the developer buttons")
	assert_eq(store.book_count(1), 0, "no book count added")
	store.equip_skin("cs_candy_shore")
	store.mark_skin_seen("fx_pearl_shimmer")
	store.save()
	store.reset_skins()
	_assert_default_skins_owned_coins_off(store)
	assert_true(store.is_skin_owned("fx_pearl_shimmer"), "reset skins keeps the book (the condition)")
	assert_true(not store.is_skin_seen("fx_pearl_shimmer"), "reset skins clears seen")
	assert_eq(store.coins, 77, "reset skins keeps the coins")
	store.save()
	var config: ConfigFile = ConfigFile.new()
	config.load(PATH)
	assert_eq(config.get_value("skins", "eq_cs"), "cs_classic", "eq_cs reset in the file")
	assert_eq(config.get_value("skins", "own_cs_candy_shore"), false, "own reset in the file")
	# "Reset progress" deletes the file: everything with it.
	store.set_skin_owned("cs_neon_reef", true)
	store.equip_skin("cs_neon_reef")
	store.save()
	store.delete_files()
	assert_eq(store.equipped_skin("creature_set"), "cs_classic", "reset progress: Classic")
	assert_true(not store.is_skin_owned("cs_neon_reef"), "reset progress: nothing owned")
	assert_true(not FileAccess.file_exists(PATH), "file gone")
	_clean()
	return true


func _assert_default_skins_owned_coins_off(store: ProgressStore) -> void:
	for skin_id: String in COIN_SKINS:
		assert_true(not store.is_skin_owned(skin_id), "reset skins: %s not owned" % skin_id)
	for category: String in DEFAULT_SKINS:
		assert_eq(store.equipped_skin(category), DEFAULT_SKINS[category], "reset skins: %s default" % category)
