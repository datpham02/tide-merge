extends TestCase
## The playtest log (section 8, acceptance 11 and 31): one correct CSV line
## per game, with the `auto_drops` column directly after `drops` (revision 6;
## the column held `drop_timer_swaps` before), and the test-run guard that
## keeps the player's real file out of every test (SOU-144).

const LOG_PATH: String = "user://test_playtest_log.csv"


func _remove() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LOG_PATH))


func test_header_and_one_line_per_game() -> bool:
	_remove()
	var log_file: PlaytestLog = PlaytestLog.new(LOG_PATH)
	var err: Error = log_file.append_game("2026-12-03T10:00:00", "tide", "buttons", 183.4, 412, "shark", 37, 52, 0, 0.0, 0, PlaytestLog.END_LOSS)
	assert_eq(err, OK, "first append")
	err = log_file.append_game("2026-12-03T10:05:00", "both", "motion", 60.0, 90, "turtle", 10, 20, 3, 12.5, 1, PlaytestLog.END_QUIT)
	assert_eq(err, OK, "second append")
	var lines: PackedStringArray = log_file.read_lines()
	assert_eq(lines.size(), 3, "header plus two games")
	if lines.size() < 3:
		_remove()
		return true
	assert_eq(lines[0], ",".join(PlaytestLog.COLUMNS), "header line")
	assert_eq(lines[1], "2026-12-03T10:00:00,tide,buttons,183.4,412,shark,37,52,0,0.0,0,loss", "first game line")
	assert_eq(lines[2], "2026-12-03T10:05:00,both,motion,60.0,90,turtle,10,20,3,12.5,1,quit", "second game line with three auto-drops")
	var fields: PackedStringArray = lines[2].split(",")
	assert_eq(fields[7], "20", "drops is the drops count (auto-drops included)")
	assert_eq(fields[8], "3", "the auto-drop count is written directly after drops")
	_remove()
	return true


func test_columns_match_the_design() -> bool:
	assert_eq(PlaytestLog.COLUMNS.size(), 12, "twelve columns")
	assert_eq(PlaytestLog.COLUMNS[0], "date_time", "first column")
	assert_eq(PlaytestLog.COLUMNS[7], "drops", "drops column")
	assert_eq(PlaytestLog.COLUMNS[8], "auto_drops", "auto_drops is the column after drops")
	assert_true(not PlaytestLog.COLUMNS.has("drop_timer_swaps"), "drop_timer_swaps is gone")
	assert_eq(PlaytestLog.COLUMNS[9], "tilt_seconds", "tilt_seconds follows it")
	assert_eq(PlaytestLog.COLUMNS[11], "ended", "last column")
	return true


func test_the_default_path_is_redirected_under_the_test_runner() -> bool:
	# SOU-144: a log made with no path never reaches the player's file here.
	assert_true(PlaytestLog.is_test_run(), "the runner is detected")
	var log_file: PlaytestLog = PlaytestLog.new()
	assert_eq(log_file.path, PlaytestLog.DEFAULT_PATH, "the game's log keeps its real path")
	assert_eq(log_file.resolved_path(), PlaytestLog.TEST_RUN_PATH, "but writes the stand-in file")
	assert_eq(PlaytestLog.new(LOG_PATH).resolved_path(), LOG_PATH, "a test path is used as given")
	return true
