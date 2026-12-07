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
	assert_eq(store.level_count(), 30, "30 levels")
	assert_eq(store.level_ids().size(), 30, "one entry per level")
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
	assert_eq(config.get_value("meta", "version"), 2, "the next write is version 2")
	assert_eq(config.get_value("coins", "balance"), 321, "coins written back")
	assert_eq(config.get_section_keys("levels").size(), 3 * 30, "three keys per level")
	assert_eq(config.get_value("levels", "c_1_1"), 0, "levels/c_1_1")
	assert_eq(config.get_value("levels", "t_6_5"), 0, "levels/t_6_5")
	assert_eq(config.get_value("levels", "f_3_2"), 0, "levels/f_3_2")
	assert_eq(config.get_value("climb", "unlocked"), 1, "climb/unlocked")
	assert_eq(config.get_value("climb", "tiers_paid"), 0, "climb/tiers_paid")
	assert_eq(config.get_section_keys("rules_seen").size(), ProgressStore.RULES.size(), "six rule flags")
	assert_eq(config.get_value("daily", "last_cleared"), "", "daily/last_cleared")
	assert_true(not config.has_section("aquarium"), "aquarium is reserved, not written")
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
	assert_eq(store.unlocked, 30, "unlocked clamped to 30")
	assert_eq(store.tiers_paid, 63, "tiers_paid clamped to six tiers")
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
	assert_eq(store.unlocked, 30, "every level open")
	assert_eq(store.total_stars(), 0, "no star given")
	assert_eq(store.coins, 50, "no coin given")
	store.save()
	store.delete_files()
	assert_eq(store.unlocked, 1, "Reset progress clears the climb too")
	_clean()
	return true
