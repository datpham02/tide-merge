class_name ProgressStore
extends RefCounted
## Player progress (m2-design.md section 10), saved in `user://progress.cfg`:
## the coin balance, the owned power-ups, the Ocean Book entries and the
## start-inventory flag. This class only holds and stores the data; the rules
## (coin formula, purchase, unlock reward, start inventory) are in `Economy`.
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
## Layout version written by this build (section 10.1).
const VERSION: int = 1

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
var path: String = SAVE_PATH
## SOURCE_NEW, SOURCE_FILE or SOURCE_BACKUP.
var source: String = SOURCE_NEW

var _coins_max: int = 0
var _max_held: int = 0
var _sizes: int = 0
## The last loaded file, so unknown sections and keys survive a save.
var _config: ConfigFile = ConfigFile.new()
var _version: int = VERSION


func _init(balance: Balance = null, file_path: String = SAVE_PATH) -> void:
	path = file_path
	if balance == null:
		balance = Balance.load_default()
	_coins_max = balance.get_int("coins_max")
	_max_held = balance.get_int("powerup_max_held")
	_sizes = balance.max_size()
	_reset_values()


## Loads `file_path` (or its backup), or returns the first-launch state.
static func load_from(balance: Balance, file_path: String = SAVE_PATH) -> ProgressStore:
	var store: ProgressStore = ProgressStore.new(balance, file_path)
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


## Deletes the file, its backup and any temporary file, and returns this
## store to the first-launch state in memory (the developer "Reset progress",
## section 10.3). Nothing is written.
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
	return true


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
