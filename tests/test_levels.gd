extends TestCase
## The level core of m3-design.md (task M3-06), no scene: the levels file and
## the data checks of 3.5, the seeded piece stream and gifts of 2.7, the goals
## of 2.2, the drop budget and end window of 2.3, the stars of 2.4, the assist
## of 2.5, the first-time coins of 2.6 and the save writes of 9.2. Covers the
## scene-free parts of M3-AC-1 to 17, 20, 24 and 43. Uses its own save file.

const SEED_RUNS: int = 30

## Per-run test file (SOU-168): every checkout shares one `user://` folder.
var PATH: String = unique_user_path("test_levels_progress.cfg")


func _clean() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))


## A fresh parse of `data/levels.json`, safe to break.
func _raw() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(LevelBook.DEFAULT_PATH)) as Dictionary


func _row(root: Dictionary, level_id: String) -> Dictionary:
	for row: Variant in (root["levels"] as Array):
		if str((row as Dictionary)["id"]) == level_id:
			return row
	return {}


func _has_error(book: LevelBook, level_id: String, check: int) -> bool:
	var prefix: String = "%s: check %d:" % [level_id, check]
	for line: String in book.errors:
		if line.begins_with(prefix):
			return true
	return false


## Asserts that the book rejects `level_id` under `check`, names it, and
## still accepts the levels that were not broken.
func _assert_rejected(book: LevelBook, level_id: String, check: int, label: String) -> void:
	assert_true(_has_error(book, level_id, check), "%s: an error names %s under check %d (errors: %s)" % [label, level_id, check, book.errors])
	assert_true(book.rejected.has(level_id), "%s: %s is rejected" % [label, level_id])
	assert_true(book.level(level_id).is_empty() and not book.ids().has(level_id), "%s: %s cannot be started" % [label, level_id])
	assert_true(book.has_level("1-2") or level_id == "1-2", "%s: other levels stay" % label)


func _fresh_store(balance: Balance) -> ProgressStore:
	_clean()
	return ProgressStore.load_from(balance, PATH)


func _runner(book: LevelBook, level_id: String, store: ProgressStore, balance: Balance) -> LevelRunner:
	var runner: LevelRunner = LevelRunner.new(book, level_id, store, null, balance)
	runner.start()
	return runner


## Plays a win of a Make or Score level in one call, with or without the
## power-up and warning that cost the bonus stars.
func _win(book: LevelBook, level_id: String, store: ProgressStore, balance: Balance, use_power_up: bool = false, warn: bool = false) -> LevelRunner:
	var runner: LevelRunner = _runner(book, level_id, store, balance)
	runner.record_drop()
	if use_power_up:
		runner.report_power_up_used()
	if warn:
		runner.report_warning_started()
	match runner.goal_type:
		LevelBook.GOAL_MAKE:
			runner.report_created(runner.goal_value)
		LevelBook.GOAL_SCORE:
			runner.report_score(runner.goal_value)
		_:
			while runner.can_drop():
				runner.record_drop()
			runner.cooldown_ended()
			runner.step(balance.get_float("level_end_window_s"))
	runner.step(0.016)
	return runner


func _fail_attempt(book: LevelBook, level_id: String, store: ProgressStore, balance: Balance) -> LevelRunner:
	var runner: LevelRunner = _runner(book, level_id, store, balance)
	runner.record_drop()
	runner.step(0.016, true)
	return runner


## The first `count` pieces to enter the queue after a reset, in order.
func _stream(queue: PieceQueue, count: int) -> Array:
	var pieces: Array = []
	for _index: int in count:
		pieces.append(queue.take())
	return pieces


## A balance whose special chances are high, so a stream of 30 pieces holds
## several specials.
func _special_heavy_balance() -> Balance:
	var balance: Balance = Balance.load_default()
	balance.values["buoy_chance"] = 0.1
	balance.values["pearl_chance"] = 0.1
	balance.values["jellyfish_chance"] = 0.1
	return balance


# --- The file and the data checks (3.5, M3-AC-1, 11, 20, 24) -----------------

func test_the_levels_file_passes_every_check() -> bool:
	var book: LevelBook = LevelBook.load_default()
	assert_true(book.is_valid(), "data/levels.json passes 3.5 (errors: %s)" % book.errors)
	# SOU-185 (m5 2.1): was `assert_eq(book.level_count(), 30, "30 levels")`,
	# `assert_eq(book.ids().size(), 30, "30 accepted levels")`,
	# `assert_eq(book.ids()[29], "6-5", "last level")` and `range(1, 7)`.
	assert_eq(book.level_count(), 40, "40 levels")
	assert_eq(book.ids().size(), 40, "40 accepted levels")
	assert_eq(book.ids()[0], "1-1", "first level")
	assert_eq(book.ids()[39], "8-5", "last level")
	assert_eq(book.tier_name(7), "Storm Shelf", "tier 7 name")
	assert_eq(book.tier_name(8), "Abyss Gate", "tier 8 name")
	for tier: int in range(1, 9):
		assert_eq(book.tier_ids(tier).size(), 5, "tier %d has 5 levels" % tier)
		assert_true(not book.tier_name(tier).is_empty(), "tier %d has a name" % tier)
	assert_eq(book.tier_name(3), "Tide Pools", "tier 3 name")
	var limit: int = Balance.load_default().get_int("level_drops_max_limit")
	for level_id: String in book.ids():
		assert_true(int(book.level(level_id)["drops_max"]) <= limit, "%s drops_max <= %d" % [level_id, limit])
		assert_eq(book.id_at(book.level_index(level_id)), level_id, "%s index round trip" % level_id)
	assert_eq(book.level_index("3-2"), 12, "3-2 is index 12 (12.1)")
	assert_eq(book.level_index("6-5"), 30, "6-5 is index 30")
	# SOU-185 (m5 2.1): was `assert_eq(book.level_index("7-1"), 0, "7-1 is not a level")`.
	assert_eq(book.level_index("7-1"), 31, "7-1 is index 31")
	assert_eq(book.level_index("8-5"), 40, "8-5 is index 40")
	assert_eq(book.level_index("9-1"), 0, "9-1 is not a level")
	# m5 9.2 and check 17: the 12 Event Maps are loaded apart and never count as levels.
	assert_eq(book.map_ids().size(), 12, "12 Event Maps")
	assert_eq(book.map_ids()[0], "E-01", "first map")
	assert_eq(book.map_ids()[11], "E-12", "last map")
	assert_true(not book.ids().has("E-01") and book.level_index("E-01") == 0, "a map is not a climb level")
	assert_eq(book.band_names.get(3, ""), "Riptide", "band 3 name")
	return true


## m5 2.4 (M5-AC-2, AC-4): the ten new rows carry their hazards, bloom and slack.
func test_the_rows_of_tiers_7_and_8() -> bool:
	var book: LevelBook = LevelBook.load_default()
	var hazards: Dictionary = {"7-1": 1, "7-2": 2, "7-3": 2, "7-4": 2, "7-5": 3, "8-1": 2, "8-2": 2, "8-3": 2, "8-4": 3, "8-5": 4}
	for level_id: String in hazards.keys():
		var row: Dictionary = book.level(level_id)
		assert_true(not row.is_empty(), "%s is accepted" % level_id)
		assert_eq(LevelBook.hazard_count(row), int(hazards[level_id]), "%s hazards" % level_id)
		assert_true(LevelBook.has_tilt(row), "%s has tilt" % level_id)
		assert_eq(int(row["seed"]), 1000 * int(row["tier"]) + 10 * int(row["number"]), "%s seed" % level_id)
	for level_id: String in ["7-1", "7-3", "7-5", "8-2", "8-5"]:
		assert_true(book.level(level_id).get("bloom") is Dictionary, "%s has a bloom" % level_id)
	for level_id: String in ["8-1", "8-3", "8-4", "8-5"]:
		assert_true(book.level(level_id).get("slack") is Dictionary, "%s has a slack" % level_id)
	return true


## m5 2.5: the bloom credit. Worked example 7-5: T = 210 s, 6 windows, coverage
## 60 / 210, m = 1.229, cap 3.4 × 5.40 × 100 × m = 2,256.
func test_the_bloom_credit_of_2_5() -> bool:
	var book: LevelBook = LevelBook.load_default()
	assert_true(absf(book.bloom_multiplier(book.level("7-5")) - (1.0 + 0.8 * 60.0 / 210.0)) < 0.0001, "7-5: m = 1.229 (%.4f)" % book.bloom_multiplier(book.level("7-5")))
	assert_true(absf(book.bloom_multiplier(book.level("7-1")) - 1.272) < 0.001, "7-1: m = 1.272 (%.4f)" % book.bloom_multiplier(book.level("7-1")))
	assert_true(absf(book.bloom_multiplier(book.level("8-5")) - 1.173) < 0.001, "8-5: m = 1.173 (%.4f)" % book.bloom_multiplier(book.level("8-5")))
	assert_eq(book.bloom_multiplier(book.level("6-5")), 1.0, "no bloom: m = 1")
	# A short level fits no window: no credit.
	assert_eq(book.bloom_multiplier({"drops_max": 10, "bloom": {"first_s": 15, "interval_s": 30}}), 1.0, "T under first_s + 10: m = 1")
	# Check 2 with the credit (M5-AC-3): 7-5 at the cap passes, one above fails.
	var cap: int = floori(3.4 * book.mean_mass("crowded") * 100.0 * book.bloom_multiplier(book.level("7-5")))
	var root: Dictionary = _raw()
	(_row(root, "7-5")["goal"] as Dictionary)["score"] = cap
	assert_true(LevelBook.from_data(root).has_level("7-5"), "7-5 at the credited cap %d passes" % cap)
	root = _raw()
	(_row(root, "7-5")["goal"] as Dictionary)["score"] = cap + 1
	_assert_rejected(LevelBook.from_data(root), "7-5", 2, "7-5 above the credited cap")
	# Without its bloom the same goal is over the M3 cap.
	root = _raw()
	_row(root, "7-5")["bloom"] = null
	_assert_rejected(LevelBook.from_data(root), "7-5", 2, "7-5 without its bloom credit")
	return true


func test_check_4_hazard_cap_of_tiers_7_and_8() -> bool:
	var root: Dictionary = _raw()
	# 7-4 has a current and a shark; a tide and a timer make four.
	_row(root, "7-4")["tide"] = "gentle"
	_row(root, "7-4")["drop_timer_s"] = 7.0
	_assert_rejected(LevelBook.from_data(root), "7-4", 4, "4 hazards in tier 7 (cap 3)")
	return true


func test_check_12_bloom() -> bool:
	var root: Dictionary = _raw()
	_row(root, "7-2")["bloom"] = { "first_s": 15, "interval_s": 30 }
	_assert_rejected(LevelBook.from_data(root), "7-2", 12, "bloom on a Make goal (M5-AC-21)")
	root = _raw()
	_row(root, "7-4")["bloom"] = { "first_s": 15, "interval_s": 30 }
	_assert_rejected(LevelBook.from_data(root), "7-4", 12, "bloom on a Survive goal")
	root = _raw()
	_row(root, "7-1")["bloom"] = { "first_s": 14, "interval_s": 30 }
	_assert_rejected(LevelBook.from_data(root), "7-1", 12, "bloom before 15 s")
	root = _raw()
	_row(root, "7-1")["bloom"] = { "first_s": 15, "interval_s": 24 }
	_assert_rejected(LevelBook.from_data(root), "7-1", 12, "bloom interval under 25 s")
	root = _raw()
	_row(root, "7-1")["bloom"] = 5
	_assert_rejected(LevelBook.from_data(root), "7-1", 12, "bloom not an object")
	return true


func test_check_13_slack() -> bool:
	var root: Dictionary = _raw()
	_row(root, "1-2")["slack"] = { "first_s": 24, "interval_s": 45 }
	_assert_rejected(LevelBook.from_data(root), "1-2", 13, "slack with no tide, current or shark (M5-AC-29)")
	root = _raw()
	_row(root, "8-1")["slack"] = { "first_s": 24, "interval_s": 39 }
	_assert_rejected(LevelBook.from_data(root), "8-1", 13, "slack interval under 40 s")
	root = _raw()
	_row(root, "8-1")["slack"] = { "first_s": 19, "interval_s": 45 }
	_assert_rejected(LevelBook.from_data(root), "8-1", 13, "slack before 20 s")
	return true


func test_check_14_duty() -> bool:
	var book: LevelBook = LevelBook.load_default()
	# m5 5.4: 8-5 is 4 / 12 + 3.95 / 25 + 2 / 40 = 0.541.
	assert_true(absf(book.event_duty(book.level("8-5")) - (4.0 / 12.0 + 3.95 / 25.0 + 2.0 / 40.0)) < 0.0001, "8-5 duty 0.54")
	assert_eq(book.event_duty(book.level("1-1")), 0.0, "no event: no duty")
	var root: Dictionary = _raw()
	(_row(root, "8-5")["current"] as Dictionary)["interval_s"] = 10
	_assert_rejected(LevelBook.from_data(root), "8-5", 14, "8-5 with a gust every 10 s is over 0.55")
	return true


func test_check_15_event_maps() -> bool:
	var root: Dictionary = _raw()
	(root["events"] as Array)[4]["band"] = 1
	var book: LevelBook = LevelBook.from_data(root)
	assert_true(_has_error(book, "E-05", 15) and book.map("E-05").is_empty(), "a wrong band is rejected")
	root = _raw()
	(root["events"] as Array)[0]["seed"] = 9011
	assert_true(_has_error(LevelBook.from_data(root), "E-01", 15), "a seed off the formula is rejected")
	root = _raw()
	(root["events"] as Array)[1]["tide"] = "gentle"
	(root["events"] as Array)[1]["drop_timer_s"] = 7.0
	assert_true(_has_error(LevelBook.from_data(root), "E-02", 15), "3 hazards in band 1 (cap 2)")
	root = _raw()
	(root["events"] as Array)[0]["tilt"] = true
	assert_true(_has_error(LevelBook.from_data(root), "E-01", 15), "tilt without a current")
	root = _raw()
	(root["events"] as Array)[3]["name"] = ""
	assert_true(_has_error(LevelBook.from_data(root), "E-04", 15), "a map with no name")
	root = _raw()
	(root["events"] as Array).remove_at(11)
	book = LevelBook.from_data(root)
	assert_true(_has_error(book, "E-12", 15) and book.map_ids().size() == 11, "a missing map is named")
	assert_eq(book.ids().size(), 40, "the climb is untouched by a map error")
	# A map is checked as a level too (check 12 here), and shares the seed space (check 1).
	root = _raw()
	(root["events"] as Array)[1]["bloom"] = { "first_s": 15, "interval_s": 30 }
	assert_true(_has_error(LevelBook.from_data(root), "E-02", 12), "bloom on a Make map")
	root = _raw()
	_row(root, "1-1")["seed"] = 9010
	book = LevelBook.from_data(root)
	assert_true(_has_error(book, "1-1", 1) and _has_error(book, "E-01", 1), "a level and a map share a seed")
	return true


func test_check_16_coins_and_caps() -> bool:
	var short: Balance = Balance.load_default()
	short.values["tier_clear_coins"] = [25, 30, 40, 50, 60, 100]
	var book: LevelBook = LevelBook.from_data(_raw(), short)
	assert_true(_has_error(book, "balance", 16), "tier_clear_coins with 6 entries for 8 tiers")
	assert_eq(book.ids().size(), 40, "and no level is rejected for it")
	var maps_short: Balance = Balance.load_default()
	maps_short.values["event_clear_coins"] = [40, 40]
	assert_true(_has_error(LevelBook.from_data(_raw(), maps_short), "balance", 16), "event_clear_coins with 2 entries for 12 maps")
	return true


func test_check_17_count() -> bool:
	var root: Dictionary = _raw()
	(root["levels"] as Array).append((root["events"] as Array)[0])
	var book: LevelBook = LevelBook.from_data(root)
	assert_true(_has_error(book, "levels", 17), "41 rows in the levels list")
	assert_true(_has_error(book, "E-01", 17), "a map in the levels list is named")
	assert_eq(book.level_count(), 40, "level_count() stays tiers × per tier")
	return true


func test_the_rows_of_3_4_carry_their_rules() -> bool:
	var book: LevelBook = LevelBook.load_default()
	for tier_one: String in book.tier_ids(1):
		assert_eq(LevelBook.hazard_count(book.level(tier_one)), 0, "%s has no hazard" % tier_one)
	var tide: Dictionary = book.tide_preset(book.level("3-1"))
	assert_eq([tide["tide_low"], tide["tide_high"], tide["tide_period_s"]], [107.0, 123.0, 60.0], "3-1 gentle tide")
	assert_true(not LevelBook.has_tilt(book.level("3-1")), "3-1 has no tilt")
	for tier: int in [5, 6]:
		for level_id: String in book.tier_ids(tier):
			assert_true(LevelBook.has_tilt(book.level(level_id)), "%s has tilt" % level_id)
	assert_eq(LevelBook.timer_s(book.level("5-4")), 8.0, "5-4 timer 8.0 s")
	assert_eq(LevelBook.rules(book.level("6-5")), [ProgressStore.RULE_TIDE, ProgressStore.RULE_CURRENT, ProgressStore.RULE_TILT, ProgressStore.RULE_TIMER, ProgressStore.RULE_SHARK, ProgressStore.RULE_GIFT], "6-5 rules")
	assert_eq(LevelBook.queue_gifts(book.level("2-2")), {12: SpecialPieces.PEARL}, "2-2 gift")
	assert_true(absf(book.mean_mass("gentle") - 3.34) < 0.001, "gentle mean mass 3.34 (2.3)")
	assert_true(absf(book.mean_mass("base") - 4.06) < 0.001, "base mean mass 4.06")
	assert_eq(book.min_make_drops(9, "crowded"), 48, "size 9 at crowded: 48 perfect drops")
	return true


func test_check_1_ids_seeds_and_tiers() -> bool:
	var root: Dictionary = _raw()
	_row(root, "1-3")["id"] = "1-2"
	var book: LevelBook = LevelBook.from_data(root)
	assert_true(_has_error(book, "1-2", 1) and book.rejected.has("1-2"), "a duplicated id is rejected and named")
	assert_true(_has_error(book, "1-3", 1), "the missing id is named")

	root = _raw()
	_row(root, "2-4")["seed"] = 2030
	book = LevelBook.from_data(root)
	_assert_rejected(book, "2-4", 1, "duplicate seed")
	_assert_rejected(book, "2-3", 1, "duplicate seed, other level")

	root = _raw()
	_row(root, "4-2")["tier"] = 5
	_assert_rejected(LevelBook.from_data(root), "4-2", 1, "tier does not match the id")

	root = _raw()
	_row(root, "6-5")["id"] = "6-6"
	book = LevelBook.from_data(root)
	_assert_rejected(book, "6-6", 1, "an id outside 5 per tier")
	assert_true(_has_error(book, "6-5", 1), "6-5 missing is named")
	return true


func test_check_2_goal_against_budget() -> bool:
	var root: Dictionary = _raw()
	# 1-1 Make 4 at gentle: 1.8 × ceil(8 / 3.34) = 5.4 drops at least.
	_row(root, "1-1")["drops_max"] = 5
	_assert_rejected(LevelBook.from_data(root), "1-1", 2, "make budget too small")
	root = _raw()
	_row(root, "1-1")["drops_max"] = 6
	assert_true(not LevelBook.from_data(root).rejected.has("1-1"), "make budget at the floor passes")

	root = _raw()
	# 1-2 Score at gentle, 20 drops: at most 3.4 × 3.34 × 20 = 227.1.
	(_row(root, "1-2")["goal"] as Dictionary)["score"] = 228
	_assert_rejected(LevelBook.from_data(root), "1-2", 2, "score above the cap")

	root = _raw()
	(_row(root, "4-4")["goal"] as Dictionary)["drops"] = 59
	_assert_rejected(LevelBook.from_data(root), "4-4", 2, "survive drops differ from drops_max")

	root = _raw()
	_row(root, "3-1")["mix"] = "stormy"
	_assert_rejected(LevelBook.from_data(root), "3-1", 2, "unknown mix")
	return true


func test_check_3_budget_limit() -> bool:
	var root: Dictionary = _raw()
	_row(root, "6-3")["drops_max"] = 121
	_assert_rejected(LevelBook.from_data(root), "6-3", 3, "drops_max above 120")
	return true


func test_check_4_hazard_cap() -> bool:
	var root: Dictionary = _raw()
	_row(root, "1-4")["shark"] = { "interval_s": 30, "first_s": 20 }
	_assert_rejected(LevelBook.from_data(root), "1-4", 4, "a tier-1 level with a shark (M3-AC-24)")
	root = _raw()
	_row(root, "3-3")["drop_timer_s"] = 7.0
	_assert_rejected(LevelBook.from_data(root), "3-3", 4, "tier 3 with tide and timer")
	return true


func test_check_5_current() -> bool:
	for broken: Dictionary in [
		{ "strength": 4, "interval_s": 20, "first_s": 12, "pattern": [1, -1] },
		{ "strength": 0, "interval_s": 20, "first_s": 12, "pattern": [1, -1] },
		{ "strength": 1, "interval_s": 7, "first_s": 12, "pattern": [1, -1] },
		{ "strength": 1, "interval_s": 20, "first_s": 11, "pattern": [1, -1] },
	]:
		var root: Dictionary = _raw()
		_row(root, "4-1")["current"] = broken
		_assert_rejected(LevelBook.from_data(root), "4-1", 5, "current %s" % broken)
	var weak_tilt: Balance = Balance.load_default()
	weak_tilt.values["tilt_max_lateral_g"] = 0.15
	var book: LevelBook = LevelBook.from_data(_raw(), weak_tilt)
	_assert_rejected(book, "4-3", 5, "strength 2 (0.18 g) above a 0.15 g tilt")
	assert_true(book.has_level("4-1"), "strength 1 (0.10 g) still passes")
	return true


func test_check_6_shark() -> bool:
	for broken: Dictionary in [{ "interval_s": 19, "first_s": 20 }, { "interval_s": 30, "first_s": 19 }]:
		var root: Dictionary = _raw()
		_row(root, "2-3")["shark"] = broken
		_assert_rejected(LevelBook.from_data(root), "2-3", 6, "shark %s" % broken)
	return true


func test_check_7_timer() -> bool:
	var root: Dictionary = _raw()
	_row(root, "5-4")["drop_timer_s"] = 4.5
	_assert_rejected(LevelBook.from_data(root), "5-4", 7, "timer below level_timer_min_s")
	root = _raw()
	_row(root, "5-4")["drop_timer_s"] = 1.5
	_assert_rejected(LevelBook.from_data(root), "5-4", 7, "timer not above drop_timer_warn_s")
	return true


func test_check_8_tide() -> bool:
	var root: Dictionary = _raw()
	_row(root, "3-2")["tide"] = "spring"
	_assert_rejected(LevelBook.from_data(root), "3-2", 8, "unknown tide preset")
	var high_tide: Balance = Balance.load_default()
	((high_tide.values["tide_presets"] as Dictionary)["gentle"] as Dictionary)["tide_high"] = 131
	var book: LevelBook = LevelBook.from_data(_raw(), high_tide)
	_assert_rejected(book, "3-1", 8, "gentle tide above 130")
	assert_true(book.has_level("3-3"), "a standard-tide level still passes")
	var upside_down: Balance = Balance.load_default()
	((upside_down.values["tide_presets"] as Dictionary)["standard"] as Dictionary)["tide_low"] = 130
	_assert_rejected(LevelBook.from_data(_raw(), upside_down), "3-3", 8, "tide_low not below tide_high")
	return true


func test_check_9_gifts() -> bool:
	for broken: Dictionary in [{ "piece": "pearl", "at": 3 }, { "piece": "jellyfish", "at": 12 }, { "piece": "pearl", "at": 29 }]:
		var root: Dictionary = _raw()
		_row(root, "2-2")["gifts"] = [broken]
		_assert_rejected(LevelBook.from_data(root), "2-2", 9, "gift %s" % broken)
	var root_ok: Dictionary = _raw()
	_row(root_ok, "2-2")["gifts"] = [{ "piece": "buoy", "at": 4 }]
	assert_true(LevelBook.from_data(root_ok).has_level("2-2"), "a gift at piece 4 passes")
	return true


func test_checks_10_and_11_daily_list() -> bool:
	var root: Dictionary = _raw()
	# SOU-185 (m5 2.1): was `append("7-1")`, `_has_error(book, "7-1", 10)` and
	# `assert_eq(book.ids().size(), 30, ...)`; 7-1 is a level now, 9-1 is not.
	(root["daily"] as Array).append("9-1")
	var book: LevelBook = LevelBook.from_data(root)
	assert_true(_has_error(book, "9-1", 10), "a daily id that is not a level is named")
	assert_eq(book.ids().size(), 40, "no level is rejected for the daily list")
	root = _raw()
	(root["daily"] as Array).append("2-1")
	assert_true(_has_error(LevelBook.from_data(root), "3-2", 11), "the first daily id must have the lowest index")
	return true


func test_a_missing_file_is_an_empty_book() -> bool:
	var book: LevelBook = LevelBook.from_data({})
	assert_true(not book.is_valid(), "an empty file fails")
	assert_eq(book.ids().size(), 0, "no level")
	return true


# --- The seeded stream and gifts (2.7, M3-AC-9, 10, 43) ----------------------

func test_same_seed_same_pieces_every_attempt() -> bool:
	var balance: Balance = _special_heavy_balance()
	var book: LevelBook = LevelBook.load_default(balance)
	var runner: LevelRunner = LevelRunner.new(book, "3-2", _fresh_store(balance), null, balance)
	var first_queue: PieceQueue = PieceQueue.new(balance)
	runner.configure_queue(first_queue)
	var first: Array = _stream(first_queue, SEED_RUNS + 3)
	assert_eq(first.slice(0, 3), [1, 1, 2], "the opening is still 1, 1, 2")
	var specials: int = first.filter(func(code: int) -> bool: return SpecialPieces.is_special(code)).size()
	assert_true(specials > 0, "the stream holds specials (%d)" % specials)
	# A retry resets the same queue; another queue object gets the same too.
	first_queue.reset()
	assert_eq(_stream(first_queue, SEED_RUNS + 3), first, "Try again: the same pieces in the same order")
	var other_queue: PieceQueue = PieceQueue.new(balance, 99)
	runner.configure_queue(other_queue)
	assert_eq(_stream(other_queue, SEED_RUNS + 3), first, "a new queue with the level seed gives the same pieces")
	var other_level: PieceQueue = PieceQueue.new(balance)
	LevelRunner.new(book, "3-3", ProgressStore.new(balance, PATH), null, balance).configure_queue(other_level)
	assert_true(_stream(other_level, SEED_RUNS + 3) != first, "another seed gives another order")
	_clean()
	return true


func test_a_buoy_return_does_not_shift_the_order() -> bool:
	var balance: Balance = Balance.load_default()
	var book: LevelBook = LevelBook.load_default(balance)
	var runner: LevelRunner = LevelRunner.new(book, "3-2", ProgressStore.new(balance, PATH), null, balance)
	var queue: PieceQueue = PieceQueue.new(balance)
	runner.configure_queue(queue)
	var expected: Array = _stream(queue, SEED_RUNS)
	queue.reset()
	var seen: Array = []
	for index: int in SEED_RUNS:
		seen.append(queue.take())
		if index == 10:
			queue.push_returned(3)
			assert_eq(queue.take(), 3, "the returned piece comes back first")
	assert_eq(seen, expected, "the stream after a Buoy return is unchanged")
	return true


func test_gifts_arrive_at_their_piece_number() -> bool:
	var balance: Balance = _special_heavy_balance()
	var book: LevelBook = LevelBook.load_default(balance)
	for case: Array in [["2-2", {12: SpecialPieces.PEARL}], ["6-5", {45: SpecialPieces.PEARL, 70: SpecialPieces.BUOY}], ["4-5", {30: SpecialPieces.BUOY}]]:
		var level_id: String = case[0]
		var gifts: Dictionary = case[1]
		var queue: PieceQueue = PieceQueue.new(balance)
		LevelRunner.new(book, level_id, ProgressStore.new(balance, PATH), null, balance).configure_queue(queue)
		var pieces: Array = _stream(queue, 80)
		for at: int in gifts.keys():
			assert_eq(pieces[at - 1], gifts[at], "%s: piece %d is the gift" % [level_id, at])
			assert_true(not SpecialPieces.is_special(pieces[at - 2]), "%s: the piece before the gift is a creature" % level_id)
		queue.reset()
		assert_eq(_stream(queue, 80), pieces, "%s: the gifts repeat on a retry" % level_id)
	return true


func test_the_endless_queue_stays_unseeded() -> bool:
	var balance: Balance = Balance.load_default()
	var endless: PieceQueue = PieceQueue.new(balance)
	assert_true(not endless.is_level_stream(), "a new queue is the endless queue")
	var game_one: Array = _stream(endless, SEED_RUNS + 3)
	endless.reset()
	var game_two: Array = _stream(endless, SEED_RUNS + 3)
	assert_eq(game_two.slice(0, 3), [1, 1, 2], "the endless opening")
	assert_true(game_one != game_two, "two endless games differ")
	# A level then back to endless: the base weights and a random stream.
	var queue: PieceQueue = PieceQueue.new(balance)
	LevelRunner.new(LevelBook.load_default(balance), "1-1", ProgressStore.new(balance, PATH), null, balance).configure_queue(queue)
	var level_stream: Array = _stream(queue, SEED_RUNS)
	queue.clear_level_stream()
	queue.reset()
	assert_true(not queue.is_level_stream(), "the level stream is off")
	var base: PackedFloat32Array = []
	for size: int in balance.droppable_sizes():
		base.append(balance.drop_weight(size))
	assert_eq(queue.weights(), base, "the endless weights are back")
	assert_true(_stream(queue, SEED_RUNS) != level_stream, "the endless game is not seeded by the level")
	return true


func test_a_level_mix_sets_the_draw_shares() -> bool:
	var balance: Balance = Balance.load_default()
	balance.values["specials_enabled"] = false
	var book: LevelBook = LevelBook.load_default(balance)
	var queue: PieceQueue = PieceQueue.new(balance)
	LevelRunner.new(book, "6-1", ProgressStore.new(balance, PATH), null, balance).configure_queue(queue)
	_stream(queue, balance.get_int_array("opening_sequence").size())
	var counts: Dictionary = {}
	var draws: int = 500
	for _index: int in draws:
		var size: int = queue.take()
		counts[size] = int(counts.get(size, 0)) + 1
	var weights: PackedFloat32Array = book.mix_weights("crowded")
	var total: float = 0.0
	for weight: float in weights:
		total += weight
	for index: int in weights.size():
		var size: int = balance.droppable_sizes()[index]
		var expected: float = 100.0 * weights[index] / total
		var observed: float = 100.0 * float(counts.get(size, 0)) / float(draws)
		assert_true(absf(observed - expected) <= 5.0, "crowded size %d share %.1f%% within 5 points of %.1f%%" % [size, observed, expected])
	return true


# --- Goals, budget and end window (2.2, 2.3, M3-AC-2 to 8) -------------------

func test_make_goal_wins_when_the_size_is_created() -> bool:
	var balance: Balance = Balance.load_default()
	var book: LevelBook = LevelBook.load_default(balance)
	var runner: LevelRunner = _runner(book, "1-1", _fresh_store(balance), balance)
	assert_eq(runner.goal_type, LevelBook.GOAL_MAKE, "1-1 is a Make goal")
	runner.record_drop()
	runner.report_created(3)
	assert_eq(runner.step(0.016), LevelRunner.Outcome.PLAYING, "a crab does not win 1-1")
	runner.report_created(4)
	assert_eq(runner.step(0.016), LevelRunner.Outcome.WON, "a clownfish made by a merge wins 1-1")
	runner.report_created(5)
	assert_eq(runner.step(0.016, true), LevelRunner.Outcome.WON, "the win is already recorded")
	_clean()
	return true


func test_score_goal_wins_at_the_target() -> bool:
	var balance: Balance = Balance.load_default()
	var book: LevelBook = LevelBook.load_default(balance)
	var runner: LevelRunner = _runner(book, "1-2", _fresh_store(balance), balance)
	runner.record_drop()
	runner.report_score(99)
	assert_eq(runner.step(0.016), LevelRunner.Outcome.PLAYING, "99 of 100")
	runner.report_score(100)
	assert_eq(runner.step(0.016), LevelRunner.Outcome.WON, "100 wins 1-2")
	_clean()
	return true


func test_survive_wins_when_the_end_window_ends() -> bool:
	var balance: Balance = Balance.load_default()
	var book: LevelBook = LevelBook.load_default(balance)
	var window: float = balance.get_float("level_end_window_s")
	var runner: LevelRunner = _runner(book, "4-4", _fresh_store(balance), balance)
	for drop: int in 60:
		assert_true(runner.record_drop(), "drop %d allowed" % (drop + 1))
		if drop < 59:
			runner.cooldown_ended()
			runner.step(0.5)
	assert_true(not runner.end_window_running(), "no window before the last cooldown")
	runner.cooldown_ended()
	assert_eq(runner.drops_left(), 0, "the chip shows 0")
	assert_true(not runner.can_drop() and not runner.record_drop(), "a tap after the last drop drops nothing")
	assert_true(runner.end_window_running(), "the window runs after the last cooldown")
	assert_eq(runner.step(window - 0.5), LevelRunner.Outcome.PLAYING, "still in the window")
	assert_eq(runner.step(0.5), LevelRunner.Outcome.WON, "the window ends with the pile legal: win")
	runner = _runner(book, "4-4", _fresh_store(balance), balance)
	while runner.can_drop():
		runner.record_drop()
	runner.cooldown_ended()
	runner.step(window / 2.0)
	assert_eq(runner.step(0.016, true), LevelRunner.Outcome.FAILED_PILE, "a loss inside the window fails Survive")
	_clean()
	return true


func test_out_of_drops_and_a_goal_met_in_the_window() -> bool:
	var balance: Balance = Balance.load_default()
	var book: LevelBook = LevelBook.load_default(balance)
	var store: ProgressStore = _fresh_store(balance)
	var window: float = balance.get_float("level_end_window_s")
	var runner: LevelRunner = _runner(book, "1-1", store, balance)
	while runner.can_drop():
		runner.record_drop()
	assert_eq(runner.drops, 15, "15 drops")
	runner.step(1.0)
	assert_true(not runner.end_window_running(), "the window waits for the last cooldown")
	runner.cooldown_ended()
	runner.step(window - 0.5)
	assert_eq(runner.outcome, LevelRunner.Outcome.PLAYING, "merges still run")
	runner.step(0.5)
	assert_eq(runner.outcome, LevelRunner.Outcome.FAILED_OUT_OF_DROPS, "goal unmet: out of drops")
	assert_eq(store.fails_in_a_row("1-1"), 1, "the fail is counted")
	assert_eq(ProgressStore.load_from(balance, PATH).fails_in_a_row("1-1"), 1, "and saved")

	runner = _runner(book, "1-1", store, balance)
	while runner.can_drop():
		runner.record_drop()
	runner.cooldown_ended()
	runner.step(window - 0.5)
	runner.report_created(4)
	assert_eq(runner.step(0.016), LevelRunner.Outcome.WON, "a goal met in the window wins")
	_clean()
	return true


func test_a_win_beats_a_loss_in_the_same_frame() -> bool:
	var balance: Balance = Balance.load_default()
	var book: LevelBook = LevelBook.load_default(balance)
	var runner: LevelRunner = _runner(book, "1-1", _fresh_store(balance), balance)
	runner.record_drop()
	runner.report_created(4)
	assert_eq(runner.step(0.016, true), LevelRunner.Outcome.WON, "win and loss in one frame: win")
	_clean()
	return true


func test_the_budget_counts_drops_not_buoy_returns() -> bool:
	var balance: Balance = Balance.load_default()
	var book: LevelBook = LevelBook.load_default(balance)
	var runner: LevelRunner = _runner(book, "1-1", _fresh_store(balance), balance)
	runner.record_drop()
	runner.record_drop(true)
	assert_eq(runner.drops_left(), 14, "a returned piece is not a new drop")
	while runner.drops_left() > balance.get_int("drops_warn_at") + 1:
		runner.record_drop()
	assert_true(not runner.drops_warning(), "6 left: no warning")
	runner.record_drop()
	assert_true(runner.drops_warning(), "5 left: the chip warns")
	_clean()
	return true


# --- Stars, coins, retries, assist, save (2.4 to 2.6, 9.2, M3-AC-12 to 17) ---

func test_stars_and_first_time_coins_of_1_1() -> bool:
	var balance: Balance = Balance.load_default()
	var book: LevelBook = LevelBook.load_default(balance)
	var store: ProgressStore = _fresh_store(balance)
	var runner: LevelRunner = _win(book, "1-1", store, balance, true, true)
	assert_eq(runner.stars_earned, ProgressStore.STAR_CLEAR, "a power-up and a warning: Clear only")
	assert_eq(runner.coins_earned, 15, "first clear of 1-1: 15 coins")
	assert_eq(store.coins, 15, "balance 15 (no M2 formula)")
	runner = _win(book, "1-1", store, balance, true, false)
	assert_eq(runner.new_stars, ProgressStore.STAR_CALM_WATER, "Calm water is new")
	assert_eq(runner.coins_earned, 5, "a first Calm water: 5")
	runner = _win(book, "1-1", store, balance, false, true)
	assert_eq(runner.coins_earned, 5, "a first No power-ups: 5")
	assert_eq(store.stars_mask("1-1"), 7, "the mask is the union over attempts")
	runner = _win(book, "1-1", store, balance)
	assert_eq(runner.stars_earned, 7, "a perfect replay earns all three")
	assert_eq(runner.coins_earned, 0, "a replay adds 0")
	_fail_attempt(book, "1-1", store, balance)
	assert_eq(store.coins, 25, "a fail adds 0; total 15 + 5 + 5")
	assert_eq(store.stars_mask("1-1"), 7, "a fail keeps the stars")
	_clean()
	return true


func test_assist_pop_counts_as_a_power_up() -> bool:
	var balance: Balance = Balance.load_default()
	var book: LevelBook = LevelBook.load_default(balance)
	var store: ProgressStore = _fresh_store(balance)
	var after: int = balance.get_int("level_assist_after_fails")
	for attempt: int in after:
		var failing: LevelRunner = _fail_attempt(book, "1-2", store, balance)
		assert_true(not failing.assist_active, "no assist on attempt %d" % (attempt + 1))
	var quitter: LevelRunner = _runner(book, "1-2", store, balance)
	assert_true(quitter.assist_active, "after %d fails in a row the next attempt has the free Pop" % after)
	quitter.quit()
	assert_eq(store.fails_in_a_row("1-2"), after, "a quit does not raise the streak")
	var runner: LevelRunner = _runner(book, "1-2", store, balance)
	assert_true(runner.assist_available(), "the free Pop is in the fan")
	assert_true(runner.use_assist_pop(), "it is used")
	assert_true(not runner.use_assist_pop(), "only once")
	runner.report_score(100)
	runner.step(0.016)
	assert_eq(runner.stars_earned & ProgressStore.STAR_NO_POWER_UPS, 0, "using it removes No power-ups")
	assert_eq(store.fails_in_a_row("1-2"), 0, "a clear clears the streak")
	assert_true(not _runner(book, "1-2", store, balance).assist_active, "no assist after the clear")
	assert_eq(store.attempts("1-2"), after + 3, "every start counts an attempt")

	var no_assist: Balance = Balance.load_default()
	no_assist.values["level_assist_after_fails"] = 0
	store = _fresh_store(no_assist)
	for _attempt: int in after + 2:
		_fail_attempt(book, "1-3", store, no_assist)
	assert_true(not _runner(book, "1-3", store, no_assist).assist_active, "level_assist_after_fails = 0: no assist")
	_clean()
	return true


func test_unlocks_and_the_tier_bonus() -> bool:
	var balance: Balance = Balance.load_default()
	var book: LevelBook = LevelBook.load_default(balance)
	var store: ProgressStore = _fresh_store(balance)
	assert_true(LevelRunner.is_level_open(book, store, "1-1"), "1-1 is open on a new install")
	assert_true(not LevelRunner.is_level_open(book, store, "1-2"), "1-2 is locked")
	var tier_coins: int = 0
	for number: int in range(1, 6):
		var runner: LevelRunner = _win(book, "1-%d" % number, store, balance)
		assert_eq(store.unlocked, number + 1, "clearing 1-%d opens the next level" % number)
		tier_coins += runner.coins_tier
		assert_eq(runner.tier_completed, number == 5, "the tier row only on the 5th clear (1-%d)" % number)
	assert_eq(tier_coins, 25, "tier 1 bonus 25, once")
	assert_true(store.is_tier_paid(1), "tiers_paid has tier 1")
	assert_true(LevelRunner.is_level_open(book, store, "2-1"), "the finale opens tier 2")
	var replay: LevelRunner = _win(book, "1-5", store, balance)
	assert_eq(replay.coins_earned, 0, "a replay of the finale pays 0")
	assert_true(not replay.tier_completed, "and no tier row")
	_win(book, "1-1", store, balance)
	assert_eq(store.unlocked, 6, "clearing an older level changes nothing")
	# 25 coins per level (15 + 5 + 5) and 25 for the tier.
	assert_eq(store.coins, 5 * 25 + 25, "tier 1 pays 150 in all")
	_clean()
	return true


func test_the_clear_is_saved_in_one_write_at_the_win() -> bool:
	var balance: Balance = Balance.load_default()
	var book: LevelBook = LevelBook.load_default(balance)
	var store: ProgressStore = _fresh_store(balance)
	_win(book, "1-1", store, balance, false, true)
	# A kill during the overlay: relaunch from the file alone.
	var relaunched: ProgressStore = ProgressStore.load_from(balance, PATH)
	assert_eq(relaunched.stars_mask("1-1"), ProgressStore.STAR_CLEAR | ProgressStore.STAR_NO_POWER_UPS, "the stars are saved")
	assert_eq(relaunched.unlocked, 2, "the next level is open")
	assert_eq(relaunched.coins, 20, "the coins are saved")
	assert_eq(relaunched.attempts("1-1"), 1, "the attempt is saved")
	_clean()
	return true


func test_start_counts_attempts_and_rule_explainers() -> bool:
	var balance: Balance = Balance.load_default()
	var book: LevelBook = LevelBook.load_default(balance)
	var store: ProgressStore = _fresh_store(balance)
	var runner: LevelRunner = _runner(book, "3-1", store, balance)
	assert_eq(runner.attempt_no, 1, "attempt 1")
	assert_eq(runner.new_rules, [ProgressStore.RULE_TIDE], "the tide explainer shows the first time")
	var relaunched: ProgressStore = ProgressStore.load_from(balance, PATH)
	assert_eq(relaunched.attempts("3-1"), 1, "the start write is saved")
	assert_true(relaunched.is_rule_seen(ProgressStore.RULE_TIDE), "tide seen is saved")
	runner.quit()
	runner = _runner(book, "3-2", relaunched, balance)
	assert_eq(runner.new_rules, [], "no explainer twice")
	assert_eq(runner.attempt_no, 1, "3-2 attempt 1")
	runner = _runner(book, "3-1", relaunched, balance)
	assert_eq(runner.attempt_no, 2, "Try again: attempt 2")
	_clean()
	return true


func test_a_rejected_level_cannot_start() -> bool:
	var balance: Balance = Balance.load_default()
	var root: Dictionary = _raw()
	_row(root, "1-1")["drops_max"] = 200
	var book: LevelBook = LevelBook.from_data(root, balance)
	var store: ProgressStore = _fresh_store(balance)
	var runner: LevelRunner = LevelRunner.new(book, "1-1", store, null, balance)
	assert_true(not runner.is_valid(), "the runner refuses a rejected level")
	runner.start()
	assert_true(not runner.started and store.attempts("1-1") == 0, "nothing is counted")
	assert_true(not FileAccess.file_exists(PATH), "nothing is written")
	_clean()
	return true
