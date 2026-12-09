extends TestCase
## The playtest log (section 8, acceptance 11 and 31): one correct CSV line
## per game, with the `auto_drops` column directly after `drops` (revision 6;
## the column held `drop_timer_swaps` before), and the test-run guard that
## keeps the player's real file out of every test (SOU-144).

## Per-run test file (SOU-168): every checkout shares one `user://` folder.
var LOG_PATH: String = unique_user_path("test_playtest_log.csv")


func _remove() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LOG_PATH))


func test_header_and_one_line_per_game() -> bool:
	_remove()
	var log_file: PlaytestLog = PlaytestLog.new(LOG_PATH)
	var err: Error = log_file.append_game("2026-12-03T10:00:00", "tide", "buttons", 183.4, 412, "shark", 37, 52, 0, 0.0, 0, PlaytestLog.END_LOSS)
	assert_eq(err, OK, "first append")
	var m2: Dictionary = {
		"coins_earned": 38, "book_unlocks": 2, "pops": 1, "shrinks": 0, "waves_meter": 2,
		"waves_bought": 1, "specials_buoy": 3, "specials_pearl": 1, "specials_jellyfish": 2,
		"arms_cancelled": 4,
	}
	err = log_file.append_game("2026-12-03T10:05:00", "both", "motion", 60.0, 90, "turtle", 10, 20, 3, 12.5, 1, PlaytestLog.END_QUIT, m2)
	assert_eq(err, OK, "second append")
	var lines: PackedStringArray = log_file.read_lines()
	assert_eq(lines.size(), 3, "header plus two games")
	if lines.size() < 3:
		_remove()
		return true
	assert_eq(lines[0], ",".join(PlaytestLog.COLUMNS), "header line")
	# SOU-189 (m5 10.1): both expected lines gained five empty M5 fields (",,,,,").
	# SOU-203 (m6 10): and the three equipped skin ids, read from the test
	# stand-in save, which never equips a skin.
	assert_eq(lines[1], "2026-12-03T10:00:00,tide,buttons,183.4,412,shark,37,52,0,0.0,0,loss,0,0,0,0,0,0,0,0,0,0,,,,,,,,,,,,,,,,,,,,,,cs_classic,pt_classic,fx_classic", "first game line: the M2 columns default to 0, the M3, M4 and M5 ones to empty")
	assert_eq(lines[2], "2026-12-03T10:05:00,both,motion,60.0,90,turtle,10,20,3,12.5,1,quit,38,2,1,0,2,1,3,1,2,4,,,,,,,,,,,,,,,,,,,,,,cs_classic,pt_classic,fx_classic", "second game line with three auto-drops and its M2 values")
	var fields: PackedStringArray = lines[2].split(",")
	assert_eq(fields[7], "20", "drops is the drops count (auto-drops included)")
	assert_eq(fields[8], "3", "the auto-drop count is written directly after drops")
	_remove()
	return true


func test_columns_match_the_design() -> bool:
	# SOU-189 (m5 10.1): was `assert_eq(PlaytestLog.COLUMNS.size(), 38, ...)`.
	# SOU-203 (m6 10): was 43.
	assert_eq(PlaytestLog.COLUMNS.size(), 46, "twelve M1 columns, ten M2 columns, eleven M3 columns, five M4 columns, five M5 columns and three M6 columns")
	assert_eq(PlaytestLog.COLUMNS[0], "date_time", "first column")
	assert_eq(PlaytestLog.COLUMNS[7], "drops", "drops column")
	assert_eq(PlaytestLog.COLUMNS[8], "auto_drops", "auto_drops is the column after drops")
	assert_true(not PlaytestLog.COLUMNS.has("drop_timer_swaps"), "drop_timer_swaps is gone")
	assert_eq(PlaytestLog.COLUMNS[9], "tilt_seconds", "tilt_seconds follows it")
	assert_eq(PlaytestLog.COLUMNS[11], "ended", "last M1 column")
	# m2-design.md section 12 (AC-47): appended after the M1 ones, in order.
	assert_eq(PlaytestLog.COLUMNS.slice(12, 22), PlaytestLog.M2_COLUMNS, "the M2 columns follow")
	assert_eq(PlaytestLog.COLUMNS[12], "coins_earned", "first M2 column")
	assert_eq(PlaytestLog.COLUMNS[21], "arms_cancelled", "last M2 column")
	return true


func test_an_old_shorter_log_is_appended_to_not_rewritten() -> bool:
	# AC-47: a file written before M2 keeps its lines; new lines are appended.
	_remove()
	var old_header: String = ",".join(PlaytestLog.COLUMNS.slice(0, 12))
	var old_line: String = "2026-12-01T09:00:00,none,off,30.0,50,crab,3,9,0,0.0,0,loss"
	var file: FileAccess = FileAccess.open(LOG_PATH, FileAccess.WRITE)
	file.store_line(old_header)
	file.store_line(old_line)
	file.close()
	var log_file: PlaytestLog = PlaytestLog.new(LOG_PATH)
	assert_eq(log_file.append_game("2026-12-06T10:00:00", "none", "off", 10.0, 5, "plankton", 0, 2, 0, 0.0, 0, PlaytestLog.END_QUIT), OK, "append to the old file")
	var lines: PackedStringArray = log_file.read_lines()
	assert_eq(lines.size(), 3, "the old header, the old line and the new line")
	if lines.size() == 3:
		assert_eq(lines[0], old_header, "the old header is not rewritten")
		assert_eq(lines[1], old_line, "the old line is not rewritten")
		# SOU-189: was 38. SOU-203: was 43.
		assert_eq(lines[2].split(",").size(), 46, "the new line has every column")
	_remove()
	return true


func test_the_default_path_is_redirected_under_the_test_runner() -> bool:
	# SOU-144: a log made with no path never reaches the player's file here.
	assert_true(PlaytestLog.is_test_run(), "the runner is detected")
	var log_file: PlaytestLog = PlaytestLog.new()
	assert_eq(log_file.path, PlaytestLog.DEFAULT_PATH, "the game's log keeps its real path")
	assert_eq(log_file.resolved_path(), PlaytestLog.TEST_RUN_PATH, "but writes the stand-in file")
	assert_eq(PlaytestLog.new(LOG_PATH).resolved_path(), LOG_PATH, "a test path is used as given")
	return true
