class_name ScoreKeeper
extends RefCounted
## Score, best score and the largest creature of the game. The best score is
## saved in `user://best_score.cfg`.

signal score_changed(score: int, best: int)

const SAVE_PATH: String = "user://best_score.cfg"
const SECTION: String = "score"
const KEY_BEST: String = "best"

var score: int = 0
var best: int = 0
var largest_size: int = 0
var path: String = SAVE_PATH
var _best_at_start: int = 0


func _init(file_path: String = SAVE_PATH) -> void:
	path = file_path
	best = _load_best()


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
	var config: ConfigFile = ConfigFile.new()
	config.set_value(SECTION, KEY_BEST, best)
	var err: Error = config.save(path)
	if err != OK:
		push_error("ScoreKeeper: cannot save %s (%s)" % [path, error_string(err)])
	return err


## Reads the saved best score back from storage and keeps it (the main menu
## reads storage every time it opens, m1-design.md section 10).
func load_best() -> int:
	best = _load_best()
	return best


func _load_best() -> int:
	var config: ConfigFile = ConfigFile.new()
	if config.load(path) != OK:
		return 0
	return int(config.get_value(SECTION, KEY_BEST, 0))
