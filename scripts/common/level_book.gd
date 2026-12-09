class_name LevelBook
extends RefCounted
## The levels of the climb (m3-design.md sections 2, 3.4 and 10; m5-design.md
## 2: 8 tiers, 40 levels), loaded from the designer-owned file
## `data/levels.json`, and the data checks of m3 3.5 and m5 9.4.
##
## Every level is checked when the file loads. A level that breaks a check is
## **rejected**: it is left out of `ids()` and `level()` returns `{}` for it,
## so it can never be started. Each broken rule adds one line to `errors`,
## starting with the level id and the check number ("2-3: check 6: ...").
## Checks 10 and 11 are about the `daily` list; their lines start with the
## daily id they name and reject no level. Check 16 is about the coin and cap
## arrays of `data/balance.json`; its lines start with `balance` and reject no
## level. The numbers the checks compare against come from
## `data/balance.json` (groups `levels`, `bloom`, `slack`, `events` and the M1,
## M2 keys they cite), never from a literal here.
##
## The Event Maps (m5 6.4, the `events` list) are loaded and checked apart
## from the climb (`maps`, `map()`): they never count in `level_count()`
## (check 17) and `ids()` never names one. Playing them is a later Task.

const DEFAULT_PATH: String = "res://data/levels.json"
## The id prefix of an Event Map ("E-01", m5 6.4).
const MAP_PREFIX: String = "E-"
## Seconds each event kind holds the scheduler for the duty check (m5 5.1,
## check 14) come from these balance keys, summed.
const HOLD_GUST_KEYS: Array[String] = ["current_warn_s", "current_duration_s"]
const HOLD_VISIT_KEYS: Array[String] = ["shark_warn_s", "shark_bite_s", "shark_leave_s"]
const HOLD_BLOOM_KEYS: Array[String] = ["bloom_warn_s"]

const GOAL_SCORE: String = "score"
const GOAL_MAKE: String = "make"
const GOAL_SURVIVE: String = "survive"
const GOALS: Array[String] = [GOAL_SCORE, GOAL_MAKE, GOAL_SURVIVE]
## A gift's `piece` (3.5 check 9) to its queue code.
const GIFT_PIECES: Dictionary = { "pearl": SpecialPieces.PEARL, "buoy": SpecialPieces.BUOY }

## Accepted levels in level-index order (1-1 first). Each is the level's
## dictionary from the file.
var levels: Array[Dictionary] = []
## Tier number to its name (2.1).
var tier_names: Dictionary = {}
## The daily list (12.1), as in the file.
var daily: Array[String] = []
## One line per broken rule (3.5); empty when the whole file passes.
var errors: PackedStringArray = []
## Ids of the rejected levels, to true.
var rejected: Dictionary = {}
## The path the levels came from (empty when built from a dictionary).
var source_path: String = ""
## Accepted Event Maps in number order (m5 6.4), apart from the climb.
var maps: Array[Dictionary] = []
## Band number to its name (m5 6.4).
var band_names: Dictionary = {}

var _balance: Balance
var _by_id: Dictionary = {}
var _maps_by_id: Dictionary = {}


func _init(balance: Balance = null) -> void:
	_balance = balance if balance != null else Balance.load_default()


static func load_default(balance: Balance = null) -> LevelBook:
	return load_from(DEFAULT_PATH, balance)


## Loads and checks a levels file. Errors are pushed, never thrown; a file
## that cannot be read gives an empty book with one line in `errors`.
static func load_from(path: String, balance: Balance = null) -> LevelBook:
	var book: LevelBook = LevelBook.new(balance)
	book.source_path = path
	var text: String = FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	var json: JSON = JSON.new()
	if text.is_empty() or json.parse(text) != OK or json.data is not Dictionary:
		book.errors.append("%s: cannot read the levels file" % path)
		push_error("LevelBook: %s" % book.errors[0])
		return book
	book._ingest(json.data as Dictionary)
	for line: String in book.errors:
		push_error("LevelBook: %s" % line)
	return book


## Builds and checks a book from an already parsed file (tests use it to
## break one rule at a time). Pushes nothing.
static func from_data(root: Dictionary, balance: Balance = null) -> LevelBook:
	var book: LevelBook = LevelBook.new(balance)
	book._ingest(root)
	return book


## True when every level and the daily list pass every check.
func is_valid() -> bool:
	return errors.is_empty()


## Accepted level ids in index order.
func ids() -> Array[String]:
	var result: Array[String] = []
	for row: Dictionary in levels:
		result.append(str(row["id"]))
	return result


func has_level(level_id: String) -> bool:
	return _by_id.has(level_id)


## The level's data, or `{}` when it is unknown or rejected.
func level(level_id: String) -> Dictionary:
	return _by_id.get(level_id, {})


## Accepted Event Map ids in number order ("E-01" first).
func map_ids() -> Array[String]:
	var result: Array[String] = []
	for row: Dictionary in maps:
		result.append(str(row["id"]))
	return result


## The map's data, or `{}` when it is unknown or rejected.
func map(map_id: String) -> Dictionary:
	return _maps_by_id.get(map_id, {})


## Number of Event Maps the balance asks for (`event_per_band` per band of
## `event_hazard_cap`, m5 6.4 and check 15).
func map_count() -> int:
	if not _balance.has("event_per_band") or not _balance.has("event_hazard_cap"):
		return 0
	return maxi(_balance.get_int("event_per_band"), 0) * _balance.get_int_array("event_hazard_cap").size()


## The id of map `number` ("E-01"), from the number alone.
static func map_id_at(number: int) -> String:
	return "%s%02d" % [MAP_PREFIX, number]


## The band of a map number: ceil(number / `event_per_band`) (m5 6.4).
func band_of(number: int) -> int:
	var per_band: int = maxi(_balance.get_int("event_per_band"), 1)
	@warning_ignore("integer_division")
	return (number + per_band - 1) / per_band


## The bloom multiplier m of m5 2.5 that check 2 credits a Score level with:
## 1 + `level_bloom_credit` × the share of the estimated level time the bloom
## windows that fit can cover. 1.0 for a row with no bloom.
func bloom_multiplier(row: Dictionary) -> float:
	var bloom: Variant = row.get("bloom")
	if bloom is not Dictionary:
		return 1.0
	var first_s: float = _num((bloom as Dictionary).get("first_s"), -1.0)
	var interval_s: float = _num((bloom as Dictionary).get("interval_s"), -1.0)
	var duration_s: float = _balance.get_float("bloom_duration_s")
	var level_s: float = float(_int(row.get("drops_max"), 0)) * _balance.get_float("level_est_s_per_drop")
	if first_s < 0.0 or interval_s <= 0.0 or duration_s <= 0.0 or level_s < first_s + duration_s:
		return 1.0
	var windows: int = floori((level_s - first_s - duration_s) / interval_s) + 1
	var coverage: float = minf(1.0, float(windows) * duration_s / level_s)
	return 1.0 + _balance.get_float("level_bloom_credit") * coverage


## The share of level time the scheduler is held by gusts, shark visits and
## bloom glows (m5 5.4, check 14). Slack is not counted.
func event_duty(row: Dictionary) -> float:
	var duty: float = 0.0
	for pair: Array in [[row.get("current"), HOLD_GUST_KEYS], [row.get("shark"), HOLD_VISIT_KEYS], [row.get("bloom"), HOLD_BLOOM_KEYS]]:
		if pair[0] is not Dictionary:
			continue
		var interval_s: float = _num((pair[0] as Dictionary).get("interval_s"), -1.0)
		if interval_s <= 0.0:
			continue
		var held_s: float = 0.0
		for key: Variant in (pair[1] as Array):
			held_s += _balance.get_float(str(key))
		duty += held_s / interval_s
	return duty


## The level index of 12.1 (`1-1` is 1, `8-5` is 40), from the id alone; 0
## for an id that is not "<tier>-<number>" inside the climb.
func level_index(level_id: String) -> int:
	var parts: PackedStringArray = level_id.split("-")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return 0
	var tier: int = parts[0].to_int()
	var number: int = parts[1].to_int()
	if tier < 1 or tier > tier_count() or number < 1 or number > per_tier():
		return 0
	return (tier - 1) * per_tier() + number


## The id of a level index ("" outside 1 to `level_count()`).
func id_at(index: int) -> String:
	if index < 1 or index > level_count():
		return ""
	@warning_ignore("integer_division")
	var tier: int = (index - 1) / per_tier() + 1
	return "%d-%d" % [tier, (index - 1) % per_tier() + 1]


func tier_count() -> int:
	return _balance.get_int("level_tiers")


func per_tier() -> int:
	return maxi(_balance.get_int("levels_per_tier"), 1)


func level_count() -> int:
	return tier_count() * per_tier()


func tier_name(tier: int) -> String:
	return str(tier_names.get(tier, ""))


## The ids of a tier, 1 to `per_tier()`, accepted or not.
func tier_ids(tier: int) -> Array[String]:
	var result: Array[String] = []
	for number: int in range(1, per_tier() + 1):
		result.append("%d-%d" % [tier, number])
	return result


static func goal_type(row: Dictionary) -> String:
	var goal: Variant = row.get("goal")
	return str((goal as Dictionary).get("type", "")) if goal is Dictionary else ""


## The goal's number: the score, the size or the drops (2.2).
static func goal_value(row: Dictionary) -> int:
	var goal: Variant = row.get("goal")
	if goal is not Dictionary:
		return 0
	var key: String = {GOAL_SCORE: "score", GOAL_MAKE: "size", GOAL_SURVIVE: "drops"}.get(goal_type(row), "")
	return _int((goal as Dictionary).get(key), 0)


## The spawn weights of a named mix (3.3), one per droppable size; empty for
## an unknown mix.
func mix_weights(mix: String) -> PackedFloat32Array:
	var result: PackedFloat32Array = []
	var mixes: Variant = _balance.values.get("mixes")
	if mixes is not Dictionary or not (mixes as Dictionary).has(mix):
		return result
	var row: Variant = mixes[mix]
	if row is not Array or (row as Array).size() != _balance.droppable_sizes().size():
		return result
	for weight: Variant in (row as Array):
		result.append(float(weight))
	return result


## Mean mass of one drop of a mix in plankton-equivalents (2.3): a size s
## holds 2^(s-1). 0 for an unknown mix.
func mean_mass(mix: String) -> float:
	var weights: PackedFloat32Array = mix_weights(mix)
	var sizes: PackedInt32Array = _balance.droppable_sizes()
	var total: float = 0.0
	var mass: float = 0.0
	for index: int in weights.size():
		total += weights[index]
		mass += weights[index] * float(1 << (sizes[index] - 1))
	return mass / total if total > 0.0 else 0.0


## Fewest drops that can make a creature of `size` with perfect play (2.3).
func min_make_drops(size: int, mix: String) -> int:
	var mean: float = mean_mass(mix)
	if mean <= 0.0 or size < 1:
		return 0
	# The small epsilon keeps an exact quotient from rounding up by float noise.
	return ceili(float(1 << (size - 1)) / mean - 0.000001)


## The tide preset of a level (`tide_low`, `tide_high`, `tide_period_s`), or
## `{}` for a level without tide or with an unknown preset.
func tide_preset(row: Dictionary) -> Dictionary:
	var preset_name: Variant = row.get("tide")
	var presets: Variant = _balance.values.get("tide_presets")
	if preset_name is not String or presets is not Dictionary:
		return {}
	var preset: Variant = (presets as Dictionary).get(preset_name)
	return preset if preset is Dictionary else {}


## The level's gifts as the queue wants them: piece number to special code.
static func queue_gifts(row: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	var gifts: Variant = row.get("gifts", [])
	if gifts is not Array:
		return result
	for gift: Variant in (gifts as Array):
		if gift is Dictionary and GIFT_PIECES.has(str((gift as Dictionary).get("piece", ""))):
			result[_int((gift as Dictionary).get("at"), 0)] = GIFT_PIECES[str(gift["piece"])]
	return result


static func has_tide(row: Dictionary) -> bool:
	return row.get("tide") != null


static func has_current(row: Dictionary) -> bool:
	return row.get("current") is Dictionary


static func has_shark(row: Dictionary) -> bool:
	return row.get("shark") is Dictionary


static func timer_s(row: Dictionary) -> float:
	var value: Variant = row.get("drop_timer_s", 0)
	return float(value) if value is float or value is int else 0.0


static func has_tilt(row: Dictionary) -> bool:
	return row.get("tilt", false) == true


## Hazards of 3.1 (Tide, Current, shark, timer) the level turns on.
static func hazard_count(row: Dictionary) -> int:
	return int(has_tide(row)) + int(has_current(row)) + int(has_shark(row)) + int(timer_s(row) > 0.0)


## The rule ids of the level's start card (`ProgressStore.RULES`, 7.3, 9.1).
static func rules(row: Dictionary) -> Array[String]:
	var result: Array[String] = []
	if has_tide(row):
		result.append(ProgressStore.RULE_TIDE)
	if has_current(row):
		result.append(ProgressStore.RULE_CURRENT)
	if has_tilt(row):
		result.append(ProgressStore.RULE_TILT)
	if timer_s(row) > 0.0:
		result.append(ProgressStore.RULE_TIMER)
	if has_shark(row):
		result.append(ProgressStore.RULE_SHARK)
	if not queue_gifts(row).is_empty():
		result.append(ProgressStore.RULE_GIFT)
	return result


func _ingest(root: Dictionary) -> void:
	var tiers: Variant = root.get("tiers", [])
	if tiers is Array:
		for entry: Variant in (tiers as Array):
			if entry is Dictionary:
				tier_names[_int((entry as Dictionary).get("tier"), 0)] = str(entry.get("name", ""))
	var daily_list: Variant = root.get("daily", [])
	if daily_list is Array:
		for entry: Variant in (daily_list as Array):
			daily.append(str(entry))
	var bands: Variant = root.get("event_bands", [])
	if bands is Array:
		for entry: Variant in (bands as Array):
			if entry is Dictionary:
				band_names[_int((entry as Dictionary).get("band"), 0)] = str(entry.get("name", ""))
	var rows: Array[Dictionary] = _dictionaries(root.get("levels", []))
	var map_rows: Array[Dictionary] = _dictionaries(root.get("events", []))
	_check_ids(rows, map_rows)
	var present: Dictionary = {}
	for row: Dictionary in rows:
		present[str(row.get("id", ""))] = true
		_check_level(row)
	_check_maps(map_rows)
	for row: Dictionary in map_rows:
		_check_level(row, true)
	_check_daily(present)
	_check_coins()
	_check_count(rows, map_rows)
	var accepted: Array[Dictionary] = []
	for row: Dictionary in rows:
		var level_id: String = str(row.get("id", ""))
		if not rejected.has(level_id) and level_index(level_id) > 0:
			accepted.append(row)
			_by_id[level_id] = row
	accepted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return level_index(str(a["id"])) < level_index(str(b["id"])))
	levels = accepted
	for row: Dictionary in map_rows:
		var map_id: String = str(row.get("id", ""))
		if not rejected.has(map_id) and not _maps_by_id.has(map_id):
			maps.append(row)
			_maps_by_id[map_id] = row


static func _dictionaries(raw: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if raw is Array:
		for entry: Variant in (raw as Array):
			if entry is Dictionary:
				result.append(entry as Dictionary)
	return result


func _fail(level_id: String, check: int, message: String, reject: bool = true) -> void:
	errors.append("%s: check %d: %s" % [level_id, check, message])
	if reject:
		rejected[level_id] = true


## Check 1: ids unique, exactly `1-1` to the last id, tier and number match
## the id (so five per tier), seeds unique across levels and Event Maps (m5
## 9.4). A map's own id rules are check 15.
func _check_ids(rows: Array[Dictionary], map_rows: Array[Dictionary] = []) -> void:
	var count_by_id: Dictionary = {}
	var ids_by_seed: Dictionary = {}
	var all_rows: Array[Dictionary] = rows.duplicate()
	all_rows.append_array(map_rows)
	for position: int in all_rows.size():
		var row: Dictionary = all_rows[position]
		var level_id: String = str(row.get("id", ""))
		if position < rows.size():
			count_by_id[level_id] = int(count_by_id.get(level_id, 0)) + 1
			if level_index(level_id) == 0:
				_fail(level_id, 1, "the id is not <tier>-<number> inside %d tiers of %d" % [tier_count(), per_tier()])
			elif level_id != "%d-%d" % [_int(row.get("tier"), 0), _int(row.get("number"), 0)]:
				_fail(level_id, 1, "tier %s and number %s do not match the id" % [row.get("tier"), row.get("number")])
		var seed_value: Variant = row.get("seed")
		if seed_value is not float and seed_value is not int:
			_fail(level_id, 1, "seed is not a number")
		else:
			var key: int = int(seed_value)
			if not ids_by_seed.has(key):
				ids_by_seed[key] = []
			(ids_by_seed[key] as Array).append(level_id)
	for level_id: String in count_by_id.keys():
		if int(count_by_id[level_id]) > 1:
			_fail(level_id, 1, "the id appears %d times" % int(count_by_id[level_id]))
	for key: int in ids_by_seed.keys():
		var sharing: Array = ids_by_seed[key]
		if sharing.size() > 1:
			for level_id: Variant in sharing:
				_fail(str(level_id), 1, "seed %d is also used by %s" % [key, ", ".join(PackedStringArray(sharing))])
	for index: int in range(1, level_count() + 1):
		var expected: String = id_at(index)
		if not count_by_id.has(expected):
			_fail(expected, 1, "the level is missing", false)


## Checks 2 to 9 and 12 to 14 on one level or Event Map. A map has no tier:
## its hazard cap is its band's (check 15), not check 4.
func _check_level(row: Dictionary, is_map: bool = false) -> void:
	var level_id: String = str(row.get("id", ""))
	var tier: int = _int(row.get("tier"), 0)
	var drops_max: int = _int(row.get("drops_max"), -1)
	var mix: String = str(row.get("mix", ""))
	# Check 2: the goal against the budget at the level's own mix.
	var mean: float = mean_mass(mix)
	if mean <= 0.0:
		_fail(level_id, 2, "mix `%s` is not in balance.json `mixes`" % mix)
	var kind: String = goal_type(row)
	var value: int = goal_value(row)
	if drops_max < 1:
		_fail(level_id, 2, "drops_max is not a positive number")
	elif not GOALS.has(kind):
		_fail(level_id, 2, "goal type `%s` is not score, make or survive" % kind)
	elif kind == GOAL_MAKE:
		if value < 2 or value > _balance.max_size():
			_fail(level_id, 2, "make size %d is not a creature made by a merge" % value)
		elif mean > 0.0:
			var floor_drops: float = _balance.get_float("level_min_slack_make") * float(min_make_drops(value, mix))
			if float(drops_max) < floor_drops:
				_fail(level_id, 2, "drops_max %d < %.1f (level_min_slack_make × %d perfect drops for size %d at mix %s)" % [drops_max, floor_drops, min_make_drops(value, mix), value, mix])
	elif kind == GOAL_SCORE:
		# m5 2.5: the bloom credit m (1.0 with no bloom, so the M3 cap is unchanged).
		var multiplier: float = bloom_multiplier(row)
		var cap: float = _balance.get_float("level_max_score_per_unit") * mean * float(drops_max) * multiplier
		if value < 1 or float(value) > cap:
			_fail(level_id, 2, "score %d is not in 1 to %.1f (level_max_score_per_unit × mean mass %.2f × drops_max %d × bloom credit %.3f)" % [value, cap, mean, drops_max, multiplier])
	elif kind == GOAL_SURVIVE and value != drops_max:
		_fail(level_id, 2, "survive drops %d differ from drops_max %d" % [value, drops_max])
	# Check 3: the budget cap.
	if drops_max > _balance.get_int("level_drops_max_limit"):
		_fail(level_id, 3, "drops_max %d > level_drops_max_limit %d" % [drops_max, _balance.get_int("level_drops_max_limit")])
	# Check 4: hazards per tier.
	if not is_map:
		var caps: PackedInt32Array = _balance.get_int_array("tier_hazard_cap")
		var cap_here: int = caps[tier - 1] if tier >= 1 and tier <= caps.size() else 0
		if hazard_count(row) > cap_here:
			_fail(level_id, 4, "%d hazards > tier_hazard_cap %d of tier %d" % [hazard_count(row), cap_here, tier])
	_check_current(level_id, row.get("current"))
	_check_shark(level_id, row.get("shark"))
	_check_timer(level_id, row)
	_check_tide(level_id, row)
	_check_gifts(level_id, row.get("gifts", []), drops_max)
	_check_bloom(level_id, row)
	_check_slack(level_id, row)
	# Check 14: the scheduler duty of gusts, visits and bloom glows (m5 5.4).
	var duty: float = event_duty(row)
	if duty > _balance.get_float("event_duty_max") + 0.000001:
		_fail(level_id, 14, "event duty %.3f > event_duty_max %.2f" % [duty, _balance.get_float("event_duty_max")])


## Check 5.
func _check_current(level_id: String, current: Variant) -> void:
	if current == null:
		return
	if current is not Dictionary:
		_fail(level_id, 5, "current is neither null nor an object")
		return
	var data: Dictionary = current
	var strengths: PackedFloat64Array = _balance.get_float_array("current_strength_g")
	var strength: int = _int(data.get("strength"), 0)
	if strength < 1 or strength > strengths.size():
		_fail(level_id, 5, "current strength %d is not in 1 to %d" % [strength, strengths.size()])
	elif strengths[strength - 1] > _balance.get_float("tilt_max_lateral_g"):
		_fail(level_id, 5, "current_strength_g %.2f > tilt_max_lateral_g %.2f" % [strengths[strength - 1], _balance.get_float("tilt_max_lateral_g")])
	if _num(data.get("interval_s"), -1.0) < _balance.get_float("current_interval_min_s"):
		_fail(level_id, 5, "current interval_s %s < current_interval_min_s %s" % [data.get("interval_s"), _balance.get_float("current_interval_min_s")])
	if _num(data.get("first_s"), -1.0) < _balance.get_float("current_first_delay_s"):
		_fail(level_id, 5, "current first_s %s < current_first_delay_s %s" % [data.get("first_s"), _balance.get_float("current_first_delay_s")])


## Check 6.
func _check_shark(level_id: String, shark: Variant) -> void:
	if shark == null:
		return
	if shark is not Dictionary:
		_fail(level_id, 6, "shark is neither null nor an object")
		return
	var data: Dictionary = shark
	if _num(data.get("interval_s"), -1.0) < _balance.get_float("shark_interval_min_s"):
		_fail(level_id, 6, "shark interval_s %s < shark_interval_min_s %s" % [data.get("interval_s"), _balance.get_float("shark_interval_min_s")])
	if _num(data.get("first_s"), -1.0) < _balance.get_float("shark_first_delay_s"):
		_fail(level_id, 6, "shark first_s %s < shark_first_delay_s %s" % [data.get("first_s"), _balance.get_float("shark_first_delay_s")])


## Check 7 (a timer of 0 is off and not checked).
func _check_timer(level_id: String, row: Dictionary) -> void:
	var seconds: float = timer_s(row)
	if seconds <= 0.0:
		return
	if seconds <= _balance.get_float("drop_timer_warn_s"):
		_fail(level_id, 7, "drop_timer_s %.1f <= drop_timer_warn_s %.1f" % [seconds, _balance.get_float("drop_timer_warn_s")])
	if seconds <= _balance.get_float("auto_drop_resume_min_s"):
		_fail(level_id, 7, "drop_timer_s %.1f <= auto_drop_resume_min_s %.1f" % [seconds, _balance.get_float("auto_drop_resume_min_s")])
	if seconds < _balance.get_float("level_timer_min_s"):
		_fail(level_id, 7, "drop_timer_s %.1f < level_timer_min_s %.1f" % [seconds, _balance.get_float("level_timer_min_s")])


## Check 8: the preset exists, low < high, both inside the M1 tide range
## (`tide_low` to `tide_high`, 100 to 130), and the high tide stays under
## `buoy_float_height`.
func _check_tide(level_id: String, row: Dictionary) -> void:
	if not has_tide(row):
		return
	var preset: Dictionary = tide_preset(row)
	if preset.is_empty():
		_fail(level_id, 8, "tide `%s` is not in balance.json `tide_presets`" % row.get("tide"))
		return
	var low: float = _num(preset.get("tide_low"), -1.0)
	var high: float = _num(preset.get("tide_high"), -1.0)
	var range_low: float = _balance.get_float("tide_low")
	var range_high: float = _balance.get_float("tide_high")
	if low >= high:
		_fail(level_id, 8, "tide `%s`: tide_low %s is not below tide_high %s" % [row.get("tide"), low, high])
	if low < range_low or high > range_high:
		_fail(level_id, 8, "tide `%s` (%s to %s) leaves %s to %s" % [row.get("tide"), low, high, range_low, range_high])
	if high >= _balance.get_float("buoy_float_height"):
		_fail(level_id, 8, "tide `%s` high %s is not below buoy_float_height %s" % [row.get("tide"), high, _balance.get_float("buoy_float_height")])


## Check 9: pearl or buoy, never in the opening, at most `drops_max`.
func _check_gifts(level_id: String, gifts: Variant, drops_max: int) -> void:
	if gifts is not Array:
		_fail(level_id, 9, "gifts is not a list")
		return
	var first_allowed: int = _balance.get_int_array("opening_sequence").size() + 1
	for gift: Variant in (gifts as Array):
		if gift is not Dictionary:
			_fail(level_id, 9, "a gift is not an object")
			continue
		var piece: String = str((gift as Dictionary).get("piece", ""))
		var at: int = _int(gift.get("at"), 0)
		if not GIFT_PIECES.has(piece):
			_fail(level_id, 9, "gift piece `%s` is not pearl or buoy" % piece)
		if at < first_allowed or at > drops_max:
			_fail(level_id, 9, "gift at %d is not in %d to drops_max %d" % [at, first_allowed, drops_max])


## Check 12 (m5 9.4): a bloom only on a Score goal, not before
## `bloom_first_delay_s`, at least `bloom_interval_min_s` apart.
func _check_bloom(level_id: String, row: Dictionary) -> void:
	var bloom: Variant = row.get("bloom")
	if bloom == null:
		return
	if bloom is not Dictionary:
		_fail(level_id, 12, "bloom is neither null nor an object")
		return
	if goal_type(row) != GOAL_SCORE:
		_fail(level_id, 12, "bloom on a `%s` goal (only score)" % goal_type(row))
	var data: Dictionary = bloom
	if _num(data.get("first_s"), -1.0) < _balance.get_float("bloom_first_delay_s"):
		_fail(level_id, 12, "bloom first_s %s < bloom_first_delay_s %s" % [data.get("first_s"), _balance.get_float("bloom_first_delay_s")])
	if _num(data.get("interval_s"), -1.0) < _balance.get_float("bloom_interval_min_s"):
		_fail(level_id, 12, "bloom interval_s %s < bloom_interval_min_s %s" % [data.get("interval_s"), _balance.get_float("bloom_interval_min_s")])


## Check 13 (m5 9.4): a slack only on a row with a tide, a current or a
## shark, not before `slack_first_delay_s`, at least `slack_interval_min_s`
## apart.
func _check_slack(level_id: String, row: Dictionary) -> void:
	var slack: Variant = row.get("slack")
	if slack == null:
		return
	if slack is not Dictionary:
		_fail(level_id, 13, "slack is neither null nor an object")
		return
	if not (has_tide(row) or has_current(row) or has_shark(row)):
		_fail(level_id, 13, "slack on a row with no tide, current or shark")
	var data: Dictionary = slack
	if _num(data.get("first_s"), -1.0) < _balance.get_float("slack_first_delay_s"):
		_fail(level_id, 13, "slack first_s %s < slack_first_delay_s %s" % [data.get("first_s"), _balance.get_float("slack_first_delay_s")])
	if _num(data.get("interval_s"), -1.0) < _balance.get_float("slack_interval_min_s"):
		_fail(level_id, 13, "slack interval_s %s < slack_interval_min_s %s" % [data.get("interval_s"), _balance.get_float("slack_interval_min_s")])


## Check 15 (m5 9.4): ids `E-01` to the last map in order, `map_count()`
## maps, the band of the number, the seed `event_seed_base` + 10 × number,
## hazards at most the band's `event_hazard_cap`, tilt if and only if a
## current, a name. A missing map is named and rejects nothing.
func _check_maps(map_rows: Array[Dictionary]) -> void:
	var caps: PackedInt32Array = _balance.get_int_array("event_hazard_cap") if _balance.has("event_hazard_cap") else PackedInt32Array()
	var seed_base: int = _balance.get_int("event_seed_base") if _balance.has("event_seed_base") else 0
	var seen: Dictionary = {}
	for position: int in map_rows.size():
		var row: Dictionary = map_rows[position]
		var map_id: String = str(row.get("id", ""))
		var number: int = _int(row.get("number"), 0)
		if seen.has(map_id):
			_fail(map_id, 15, "the map id appears more than once")
			continue
		seen[map_id] = true
		if map_id != map_id_at(position + 1) or number != position + 1:
			_fail(map_id, 15, "map %d of the list is not %s with number %d" % [position + 1, map_id_at(position + 1), position + 1])
		if number < 1 or number > map_count():
			_fail(map_id, 15, "number %d is not in 1 to %d" % [number, map_count()])
			continue
		var band: int = band_of(number)
		if _int(row.get("band"), 0) != band:
			_fail(map_id, 15, "band %s is not ceil(%d / event_per_band) = %d" % [row.get("band"), number, band])
		if _int(row.get("seed"), -1) != seed_base + 10 * number:
			_fail(map_id, 15, "seed %s is not event_seed_base + 10 × %d = %d" % [row.get("seed"), number, seed_base + 10 * number])
		var cap_here: int = caps[band - 1] if band >= 1 and band <= caps.size() else 0
		if hazard_count(row) > cap_here:
			_fail(map_id, 15, "%d hazards > event_hazard_cap %d of band %d" % [hazard_count(row), cap_here, band])
		if has_tilt(row) != has_current(row):
			_fail(map_id, 15, "tilt %s but current %s (tilt if and only if a current)" % [has_tilt(row), has_current(row)])
		if str(row.get("name", "")).strip_edges().is_empty():
			_fail(map_id, 15, "the map has no name")
	for number: int in range(1, map_count() + 1):
		if not seen.has(map_id_at(number)):
			_fail(map_id_at(number), 15, "the map is missing", false)


## Check 16 (m5 9.4): the coin and cap arrays have one entry per tier
## (`level_tiers`) and per map. Names `balance`, rejects no level.
func _check_coins() -> void:
	for key: String in ["level_clear_coins", "level_star_coins", "tier_clear_coins", "tier_hazard_cap"]:
		var size: int = _balance.get_int_array(key).size() if _balance.has(key) else -1
		if size != tier_count():
			_fail("balance", 16, "%s has %d entries, level_tiers is %d" % [key, size, tier_count()], false)
	var map_coins: int = _balance.get_int_array("event_clear_coins").size() if _balance.has("event_clear_coins") else -1
	if map_coins != map_count():
		_fail("balance", 16, "event_clear_coins has %d entries, the maps are %d" % [map_coins, map_count()], false)


## Check 17 (m5 9.4): the `levels` list holds `level_count()` rows (the
## `events` list is not counted) and no map id.
func _check_count(rows: Array[Dictionary], map_rows: Array[Dictionary]) -> void:
	if rows.size() != level_count():
		_fail("levels", 17, "the levels list has %d rows, level_count() is %d (level_tiers × levels_per_tier)" % [rows.size(), level_count()], false)
	for row: Dictionary in rows:
		var level_id: String = str(row.get("id", ""))
		if level_id.begins_with(MAP_PREFIX):
			_fail(level_id, 17, "an Event Map is in the levels list")
	for row: Dictionary in map_rows:
		var map_id: String = str(row.get("id", ""))
		if level_index(map_id) > 0:
			_fail(map_id, 17, "a climb level is in the events list")


## Checks 10 and 11 on the daily list (they name the daily id, reject no level).
func _check_daily(present: Dictionary) -> void:
	var lowest: int = 0
	for level_id: String in daily:
		var index: int = level_index(level_id)
		if index == 0 or not present.has(level_id):
			_fail(level_id, 10, "the daily list names a level that does not exist", false)
		elif lowest == 0 or index < lowest:
			lowest = index
	if not daily.is_empty() and lowest > 0 and level_index(daily[0]) != lowest:
		_fail(daily[0], 11, "the first daily id is not the lowest level index of the list (%s is lower)" % id_at(lowest), false)


static func _int(value: Variant, fallback: int) -> int:
	if value is int:
		return value
	if value is float:
		return int(value)
	return fallback


static func _num(value: Variant, fallback: float) -> float:
	return float(value) if value is float or value is int else fallback
