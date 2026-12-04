class_name PlaytestLog
extends RefCounted
## M1 playtest log (m1-design.md section 8): one CSV line per finished game in
## `user://playtest_log.csv`. No analytics SDK. The Settings screen calls
## `export_log()` ("Export log"): on Android it hands the file to the system
## share sheet, on desktop it opens the folder that holds the file.
##
## `drop_timer_swaps` (revision 3, written directly after `drops`) counts the
## drop timer's swaps in the game; a swap is not a drop and is not in `drops`.
## A log file written before revision 3 has one column fewer; old files are
## not read back, and a new file gets the new header.

const DEFAULT_PATH: String = "user://playtest_log.csv"
const END_LOSS: String = "loss"
const END_QUIT: String = "quit"

const COLUMNS: PackedStringArray = [
	"date_time", "variant", "tilt_control", "duration_s", "score",
	"largest_creature", "merges", "drops", "drop_timer_swaps", "tilt_seconds",
	"blue_whale_clears", "ended",
]

var path: String = DEFAULT_PATH


func _init(file_path: String = DEFAULT_PATH) -> void:
	path = file_path


## Appends one game. `largest_creature` is the creature id (e.g. "shark").
func append_game(
	date_time: String, variant: String, tilt_control: String, duration_s: float,
	score: int, largest_creature: String, merges: int, drops: int, drop_timer_swaps: int,
	tilt_seconds: float, blue_whale_clears: int, ended: String
) -> Error:
	var fields: PackedStringArray = [
		date_time, variant, tilt_control, "%.1f" % duration_s, str(score),
		largest_creature, str(merges), str(drops), str(drop_timer_swaps),
		"%.1f" % tilt_seconds, str(blue_whale_clears), ended,
	]
	return append_fields(fields)


func append_fields(fields: PackedStringArray) -> Error:
	if fields.size() != COLUMNS.size():
		push_error("PlaytestLog: %d fields, expected %d" % [fields.size(), COLUMNS.size()])
		return ERR_INVALID_PARAMETER
	var is_new: bool = not FileAccess.file_exists(path)
	var file: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE if not is_new else FileAccess.WRITE)
	if file == null:
		push_error("PlaytestLog: cannot open %s (%s)" % [path, error_string(FileAccess.get_open_error())])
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
	if not FileAccess.file_exists(path):
		return []
	var text: String = FileAccess.get_file_as_string(path)
	var lines: PackedStringArray = text.split("\n", false)
	return lines


## "Export log": share on Android, reveal in the file manager on desktop.
## Returns false when there is nothing to export or the platform cannot.
func export_log() -> bool:
	if not FileAccess.file_exists(path):
		return false
	var global_path: String = ProjectSettings.globalize_path(path)
	if OS.get_name() == "Android":
		# Godot has no built-in share sheet; opening the file with the
		# system viewer is the M1 fallback. A share plugin is an Android
		# build-task item (see the SOU-110 hand-off).
		return OS.shell_open(global_path) == OK
	return OS.shell_show_in_file_manager(global_path, true) == OK
