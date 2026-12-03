extends TestCase
## The playtest log (section 8, acceptance 11): one correct CSV line per game.

const LOG_PATH: String = "user://test_playtest_log.csv"


func _remove() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LOG_PATH))


func test_header_and_one_line_per_game() -> bool:
	_remove()
	var log_file: PlaytestLog = PlaytestLog.new(LOG_PATH)
	var err: Error = log_file.append_game("2026-12-03T10:00:00", "tide", "buttons", 183.4, 412, "shark", 37, 52, 0.0, 0, PlaytestLog.END_LOSS)
	assert_eq(err, OK, "first append")
	err = log_file.append_game("2026-12-03T10:05:00", "both", "motion", 60.0, 90, "turtle", 10, 20, 12.5, 1, PlaytestLog.END_QUIT)
	assert_eq(err, OK, "second append")
	var lines: PackedStringArray = log_file.read_lines()
	assert_eq(lines.size(), 3, "header plus two games")
	if lines.size() < 3:
		_remove()
		return true
	assert_eq(lines[0], ",".join(PlaytestLog.COLUMNS), "header line")
	assert_eq(lines[1], "2026-12-03T10:00:00,tide,buttons,183.4,412,shark,37,52,0.0,0,loss", "first game line")
	assert_eq(lines[2], "2026-12-03T10:05:00,both,motion,60.0,90,turtle,10,20,12.5,1,quit", "second game line")
	_remove()
	return true


func test_columns_match_the_design() -> bool:
	assert_eq(PlaytestLog.COLUMNS.size(), 11, "eleven columns")
	assert_eq(PlaytestLog.COLUMNS[0], "date_time", "first column")
	assert_eq(PlaytestLog.COLUMNS[10], "ended", "last column")
	return true
