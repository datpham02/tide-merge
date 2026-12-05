class_name ScoreKeeper
extends RefCounted
## Score, best score and the largest creature of the game. The best score is
## saved in `user://best_score.cfg`.
##
## Test isolation (SOU-144): under the headless test runner the player's real
## file is never written or read. A keeper whose path is SAVE_PATH then uses
## TEST_RUN_PATH instead (`resolved_path()`); tests give their own path.

signal score_changed(score: int, best: int)

const SAVE_PATH: String = "user://best_score.cfg"
## Stands in for SAVE_PATH while the test runner runs.
const TEST_RUN_PATH: String = "user://test_run_default_best_score.cfg"
const SECTION: String = "score"
const KEY_BEST: String = "best"

## Saves the test runner redirected away from the player's file (for the proof test).
static var redirected_saves: int = 0

var score: int = 0
var best: int = 0
var largest_size: int = 0
var path: String = SAVE_PATH
var _best_at_start: int = 0


func _init(file_path: String = SAVE_PATH) -> void:
	path = file_path
	best = _load_best()


## The file actually used: `path`, except SAVE_PATH under the test runner.
func resolved_path() -> String:
	if path == SAVE_PATH and PlaytestLog.is_test_run():
		return TEST_RUN_PATH
	return path


func start_game() -> void:
	score = 0
	largest_size = 0
	_best_at_start = best
	score_changed.emit(score, best)


func add(points: int) -> void:
	if points == 0:
		score_changed.emit(score, best)
		return
	score += points
	if score > best:
		best = score
	score_changed.emit(score, best)


func record_size(size: int) -> void:
	largest_size = maxi(largest_size, size)


## True when this game beat the best that stood when it started.
func is_new_best() -> bool:
	return score > _best_at_start


func reset_best() -> void:
	best = 0
	_best_at_start = 0
	save_best()
	score_changed.emit(score, best)


func save_best() -> Error:
	var file_path: String = resolved_path()
	if file_path != path:
		redirected_saves += 1
	var config: ConfigFile = ConfigFile.new()
	config.set_value(SECTION, KEY_BEST, best)
	var err: Error = config.save(file_path)
	if err != OK:
		push_error("ScoreKeeper: cannot save %s (%s)" % [file_path, error_string(err)])
	return err


## Reads the saved best score back from storage and keeps it (the main menu
## reads storage every time it opens, m1-design.md section 10).
func load_best() -> int:
	best = _load_best()
	return best


func _load_best() -> int:
	var config: ConfigFile = ConfigFile.new()
	if config.load(resolved_path()) != OK:
		return 0
	return int(config.get_value(SECTION, KEY_BEST, 0))
