class_name Daily
extends RefCounted
## The daily challenge (m3-design.md 12.1): one level a day from the `daily`
## list of `data/levels.json`, picked by the local date, played for a coin
## reward once a day. It reuses the level machinery; this class holds only the
## daily's own rules:
## - **Open** once the first id of the `daily` list (`3-2`) is cleared; until
##   then the Today card is hidden and the menu shows no daily dot.
## - **Eligible** = the `daily` ids whose level index is at most `unlocked`, in
##   `daily` order. The day's id is eligible[(days since 2026-01-01) mod count].
## - **Seed** = the date as YYYYMMDD, so a replay of the day has the same pieces.
## - **Reward** `daily_clear_coins` for the first clear of the day, once
##   (`[daily] last_cleared` holds that date); a retry the same day pays 0. No
##   stars, no streak, no penalty.
##
## Dates are ISO local dates ("2026-12-07"). `date_override` lets tests inject
## the date; the game uses the device date (12.1 "Known limit").
##
## The running daily attempt is a **session** (`begin` / `end`): the flow owner
## begins it when the Today card's Play starts the day's level and ends it when
## the player leaves the level. While it runs, a `LevelRunner` of that level is
## a daily attempt (the date seed, the daily reward) and its log line has
## `mode` = `daily`. Try again and Restart keep the session (same date, same
## seed); any other start ends it.

## Day 0 of the rotation (12.1).
const EPOCH: String = "2026-01-01"
const SECONDS_PER_DAY: int = 86400

## Tests set an ISO date here; "" uses the device's local date.
static var date_override: String = ""

static var _session_level: String = ""
static var _session_date: String = ""
static var _session_attempts: int = 0


## Today's ISO local date (or `date_override`).
static func today() -> String:
	if not date_override.is_empty():
		return date_override
	var now: Dictionary = Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(now["year"]), int(now["month"]), int(now["day"])]


## True when `date` is "YYYY-MM-DD" with a real month and day.
static func is_valid_date(date: String) -> bool:
	var parts: PackedStringArray = date.split("-")
	if parts.size() != 3 or parts[0].length() != 4 or parts[1].length() != 2 or parts[2].length() != 2:
		return false
	for part: String in parts:
		if not part.is_valid_int():
			return false
	var month: int = parts[1].to_int()
	var day: int = parts[2].to_int()
	return month >= 1 and month <= 12 and day >= 1 and day <= 31


## Whole days from 2026-01-01 to `date` (negative before it); 0 for a bad date.
static func days_since_epoch(date: String) -> int:
	if not is_valid_date(date):
		return 0
	return int(floor(float(_unix_day(date) - _unix_day(EPOCH)) / float(SECONDS_PER_DAY)))


## The seed of the day: YYYYMMDD as a number (0 for a bad date).
static func seed_for(date: String) -> int:
	return date.replace("-", "").to_int() if is_valid_date(date) else 0


## True once the daily challenge is unlocked: the first `daily` id is cleared.
static func is_open(book: LevelBook, store: ProgressStore) -> bool:
	return not book.daily.is_empty() and store.is_cleared(book.daily[0])


## The `daily` ids the player has reached (level index at most `unlocked`), in
## `daily` order. Rejected or unknown levels are never eligible.
static func eligible(book: LevelBook, store: ProgressStore) -> Array[String]:
	var result: Array[String] = []
	for level_id: String in book.daily:
		var index: int = book.level_index(level_id)
		if book.has_level(level_id) and index >= 1 and index <= store.unlocked:
			result.append(level_id)
	return result


## The level of `date`; "" while the daily is closed or nothing is eligible.
static func level_for(book: LevelBook, store: ProgressStore, date: String) -> String:
	if not is_open(book, store):
		return ""
	var ids: Array[String] = eligible(book, store)
	if ids.is_empty():
		return ""
	return ids[posmod(days_since_epoch(date), ids.size())]


## True when the daily of `date` has been cleared (its reward is paid).
static func is_cleared_on(store: ProgressStore, date: String) -> bool:
	return not date.is_empty() and store.daily_last_cleared == date


## The gold dot on the menu Levels button: the daily is open and today's is
## not cleared yet.
static func dot_visible(book: LevelBook, store: ProgressStore, date: String) -> bool:
	return not level_for(book, store, date).is_empty() and not is_cleared_on(store, date)


## The clear of the daily of `date`: the first one that day saves the date and
## adds `daily_clear_coins` (capped by `coins_max` in `Economy`); a later one
## adds nothing. Returns the coins of the reward row ("+40" or "+0"). The
## caller saves (the runner's one clear write).
static func pay_clear(store: ProgressStore, economy: Economy, balance: Balance, date: String) -> int:
	if is_cleared_on(store, date) or not is_valid_date(date):
		return 0
	store.daily_last_cleared = date
	var coins: int = maxi(balance.get_int("daily_clear_coins"), 0)
	economy.add_coins(coins)
	return coins


# --- The running daily attempt --------------------------------------------------

## A daily attempt of `level_id` on `date` starts (the Today card's Play).
static func begin(level_id: String, date: String) -> void:
	_session_level = level_id
	_session_date = date
	_session_attempts = 0


## The player left the daily (Levels, Home, another level, the endless game).
static func end() -> void:
	_session_level = ""
	_session_date = ""
	_session_attempts = 0


## True while a daily session of `level_id` runs.
static func is_active_for(level_id: String) -> bool:
	return not _session_level.is_empty() and _session_level == level_id


static func is_active() -> bool:
	return not _session_level.is_empty()


static func session_level() -> String:
	return _session_level


static func session_date() -> String:
	return _session_date


## Counts one more attempt of the running session and returns its number (the
## log's `attempt_no` for a daily; the level's own `t_<id>` is not touched).
static func note_attempt() -> int:
	_session_attempts += 1
	return _session_attempts


static func _unix_day(date: String) -> int:
	var parts: PackedStringArray = date.split("-")
	return Time.get_unix_time_from_datetime_dict({
		"year": parts[0].to_int(), "month": parts[1].to_int(), "day": parts[2].to_int(),
		"hour": 0, "minute": 0, "second": 0,
	})
