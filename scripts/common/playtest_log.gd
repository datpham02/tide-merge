class_name PlaytestLog
extends RefCounted
## M1 playtest log (m1-design.md section 8): one CSV line per finished game in
## `user://playtest_log.csv`. No analytics SDK. The Settings screen calls
## `export_log()` ("Export log"): on Android it hands the file to the system
## share sheet, on desktop it opens the folder that holds the file.
##
## `auto_drops` (revision 6, written directly after `drops`, where revision 3
## had `drop_timer_swaps`) counts the drop timer's auto-drops in the game. An
## auto-drop is a drop, so `drops` includes them. It is 0 in every game with
## the timer off (the normal game). A file written before revision 6 has
## another meaning in that column; old files are not read back, and a new
## file gets the new header.
##
## M2 (m2-design.md section 12, SOU-151): the ten M2_COLUMNS come after the
## M1 ones; `append_game` takes their values by column name. An older file
## keeps its shorter lines and header (it is never rewritten).
##
## M3 (m3-design.md 11.1, SOU-165): the eleven M3_COLUMNS come after the 22,
## also by name in the same dictionary. `mode` is `endless`, `level` or
## `daily`; an endless line leaves every other M3 column empty. `ended` gains
## `clear` and `out_of_drops` for levels; `variant` is the effective variant;
## `coins_earned` is the 2.6 sum of a level attempt.
##
## M4 (m4-design.md 10, SOU-180): the five M4_COLUMNS come after the 33. A game
## or attempt still gets exactly one line, never rewritten; with a Revive or
## +5 drops row on its end screen the game writes it when the player leaves
## that screen, or at the final end of a revived game (the log rule of 6.4).
##
## M5 (m5-design.md 10.1, SOU-189): the five M5_COLUMNS come after the 38
## (`blooms`, `bloom_merges`, `bloom_bonus`, `slacks`, `events_skipped`). `mode`
## gains `event` for an Event Map attempt (`level_id` `E-01` to `E-12`, `stars`
## 0); the `rules` column already lists `bloom` and `slack`.
##
## M6 (m6-design.md 10, SOU-203): the three M6_COLUMNS come after the 43
## (`skin_set`, `skin_pool`, `skin_fx`), the equipped skin ids of the game or
## attempt. A caller may pass them by name; a missing one is read from the
## saved equipped skins (`Skins.from_saved_progress`). A skin never changes
## during a game (the Skins screen is menu-only, m6 6.2), so the ids read when
## the line is written are the ids at its start.
##
## Test isolation (SOU-144): under the headless test runner the player's real
## file is never written or read. A log whose path is DEFAULT_PATH then uses
## TEST_RUN_PATH instead (`resolved_path()`), so a test that forgets to give
## its own path cannot touch the player's file; tests give their own path.

const DEFAULT_PATH: String = "user://playtest_log.csv"
## Stands in for DEFAULT_PATH while the test runner runs.
const TEST_RUN_PATH: String = "user://test_run_default_playtest_log.csv"
## The headless test runner (`AGENTS.md`); its SceneTree script is the main loop.
const TEST_RUNNER_SCRIPT: String = "res://tests/run_tests.gd"
const END_LOSS: String = "loss"
const END_QUIT: String = "quit"
## Level endings (m3 11.1): the goal met; the drop budget spent with it unmet.
const END_CLEAR: String = "clear"
const END_OUT_OF_DROPS: String = "out_of_drops"

## The `mode` column (m3 11.1).
const MODE_ENDLESS: String = "endless"
const MODE_LEVEL: String = "level"
const MODE_DAILY: String = "daily"
## An Event Map attempt (m5 10.1).
const MODE_EVENT: String = "event"

const COLUMNS: PackedStringArray = [
	"date_time", "variant", "tilt_control", "duration_s", "score",
	"largest_creature", "merges", "drops", "auto_drops", "tilt_seconds",
	"blue_whale_clears", "ended",
	# M2 (section 12), after the M1 columns: the same names as M2_COLUMNS.
	"coins_earned", "book_unlocks", "pops", "shrinks", "waves_meter",
	"waves_bought", "specials_buoy", "specials_pearl", "specials_jellyfish",
	"arms_cancelled",
	# M3 (m3-design.md 11.1), after the 22: the same names as M3_COLUMNS.
	"mode", "level_id", "attempt_no", "stars", "drops_left", "warnings",
	"gusts", "shark_visits", "shark_bites", "shark_denied", "rules",
	# M4 (m4-design.md 10), after the 33: the same names as M4_COLUMNS.
	"revives", "extra_drops", "ad_offers", "ad_taps", "ad_rewards",
	# M5 (m5-design.md 10.1), after the 38: the same names as M5_COLUMNS.
	"blooms", "bloom_merges", "bloom_bonus", "slacks", "events_skipped",
	# M6 (m6-design.md 10), after the 43: the same names as M6_COLUMNS.
	"skin_set", "skin_pool", "skin_fx",
]
## The M2 columns (section 12) in file order, each an integer of the game:
## `coins_earned` is the 2.1 value paid for it (0 when nothing was paid: the
## app closed), `book_unlocks` the entries it unlocked, `waves_meter` and
## `waves_bought` the sweeps from the full meter and from Wave now,
## `specials_*` the specials that entered the pool, `arms_cancelled` the arms
## ended by a cancel tap, Back or the timeout.
const M2_COLUMNS: PackedStringArray = [
	"coins_earned", "book_unlocks", "pops", "shrinks", "waves_meter",
	"waves_bought", "specials_buoy", "specials_pearl", "specials_jellyfish",
	"arms_cancelled",
]
## The M3 columns (11.1) in file order: `mode`, then the level ones
## (`level_id`; `attempt_no` from `t_<id>`; `stars` the mask this attempt
## earned, 0 to 7; `drops_left`; `warnings` the limit-line warnings that
## started; `gusts`; `shark_visits`, `shark_bites`, `shark_denied`; `rules`
## such as `tide+current+tilt+timer+shark`, empty with none). A column with
## no value is written empty.
const M3_COLUMNS: PackedStringArray = [
	"mode", "level_id", "attempt_no", "stars", "drops_left", "warnings",
	"gusts", "shark_visits", "shark_bites", "shark_denied", "rules",
]
## The M4 columns (m4-design.md 10) in file order, integers of the game or
## attempt: `revives` (0 or 1), `extra_drops` (0 or 1, level lines only; empty
## on an endless line), `ad_offers` (Watch buttons drawn on its end screens),
## `ad_taps` (taps on them that started an ad), `ad_rewards` (rewards granted).
## A column with no value is written empty.
const M4_COLUMNS: PackedStringArray = [
	"revives", "extra_drops", "ad_offers", "ad_taps", "ad_rewards",
]
## The M5 columns (m5-design.md 10.1) in file order, integers of the game or
## attempt: bloom effects that started, merges that scored double, the extra
## points the doubling added, slack effects that started, and the scheduler's
## skipped grid slots (all kinds). A column with no value is written empty.
const M5_COLUMNS: PackedStringArray = [
	"blooms", "bloom_merges", "bloom_bonus", "slacks", "events_skipped",
]
## The M6 columns (m6-design.md 10) in file order: the equipped creature set,
## pool theme and merge effect ids (`cs_classic`, `pt_classic`, `fx_classic`
## on a new install).
const M6_COLUMNS: PackedStringArray = ["skin_set", "skin_pool", "skin_fx"]

## Writes the test runner redirected away from a player file (for the proof test).
static var redirected_writes: int = 0

var path: String = DEFAULT_PATH


func _init(file_path: String = DEFAULT_PATH) -> void:
	path = file_path


## True when the main loop is the headless test runner.
static func is_test_run() -> bool:
	var loop: MainLoop = Engine.get_main_loop()
	if loop == null:
		return false
	var script: Script = loop.get_script() as Script
	return script != null and script.resource_path == TEST_RUNNER_SCRIPT


## The file actually used: `path`, except DEFAULT_PATH under the test runner.
func resolved_path() -> String:
	if path == DEFAULT_PATH and is_test_run():
		return TEST_RUN_PATH
	return path


## Appends one game or level attempt. `largest_creature` is the creature id
## (e.g. "shark"). `values` maps names of M2_COLUMNS to their integers (a
## missing one is 0) and names of M3_COLUMNS to their values (a missing one
## is empty). A `level` line of the level whose daily session runs (`Daily`,
## m3 12.1) is written with `mode` = `daily`.
func append_game(
	date_time: String, variant: String, tilt_control: String, duration_s: float,
	score: int, largest_creature: String, merges: int, drops: int, auto_drops: int,
	tilt_seconds: float, blue_whale_clears: int, ended: String,
	values: Dictionary = {}
) -> Error:
	if str(values.get("mode", "")) == MODE_LEVEL and Daily.is_active_for(str(values.get("level_id", ""))):
		values = values.duplicate()
		values["mode"] = MODE_DAILY
	var fields: PackedStringArray = [
		date_time, variant, tilt_control, "%.1f" % duration_s, str(score),
		largest_creature, str(merges), str(drops), str(auto_drops),
		"%.1f" % tilt_seconds, str(blue_whale_clears), ended,
	]
	for column: String in M2_COLUMNS:
		fields.append(str(int(values.get(column, 0))))
	for column: String in M3_COLUMNS:
		fields.append(str(values[column]) if values.has(column) else "")
	for column: String in M4_COLUMNS:
		fields.append(str(int(values[column])) if values.has(column) else "")
	for column: String in M5_COLUMNS:
		fields.append(str(int(values[column])) if values.has(column) else "")
	var skins: Dictionary = {}
	for column: String in M6_COLUMNS:
		if not values.has(column) and skins.is_empty():
			skins = Skins.from_saved_progress().log_values()
		fields.append(str(values[column]) if values.has(column) else str(skins.get(column, "")))
	return append_fields(fields)


func append_fields(fields: PackedStringArray) -> Error:
	if fields.size() != COLUMNS.size():
		push_error("PlaytestLog: %d fields, expected %d" % [fields.size(), COLUMNS.size()])
		return ERR_INVALID_PARAMETER
	var file_path: String = resolved_path()
	if file_path != path:
		redirected_writes += 1
	var is_new: bool = not FileAccess.file_exists(file_path)
	var file: FileAccess = FileAccess.open(file_path, FileAccess.READ_WRITE if not is_new else FileAccess.WRITE)
	if file == null:
		push_error("PlaytestLog: cannot open %s (%s)" % [file_path, error_string(FileAccess.get_open_error())])
		return FileAccess.get_open_error()
	if is_new:
		file.store_csv_line(COLUMNS)
	else:
		file.seek_end()
	file.store_csv_line(fields)
	file.close()
	return OK


## Reads every line (header included); empty when the file does not exist.
func read_lines() -> PackedStringArray:
	var file_path: String = resolved_path()
	if not FileAccess.file_exists(file_path):
		return []
	var text: String = FileAccess.get_file_as_string(file_path)
	var lines: PackedStringArray = text.split("\n", false)
	return lines


## "Export log": share on Android, reveal in the file manager on desktop.
## Returns false when there is nothing to export or the platform cannot.
func export_log() -> bool:
	var file_path: String = resolved_path()
	if not FileAccess.file_exists(file_path):
		return false
	var global_path: String = ProjectSettings.globalize_path(file_path)
	if OS.get_name() == "Android":
		# Godot has no built-in share sheet; opening the file with the
		# system viewer is the M1 fallback. A share plugin is an Android
		# build-task item (see the SOU-110 hand-off).
		return OS.shell_open(global_path) == OK
	return OS.shell_show_in_file_manager(global_path, true) == OK
