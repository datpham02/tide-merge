extends TestCase
## Test isolation (SOU-144, Board 2026-12-05): no test writes the player's
## real `user://playtest_log.csv` or `user://best_score.cfg`. Running the
## suite used to append lines to the real log (401 found) and rewrite the real
## best score. Two parts prove the fix:
## 1. The guard: under the test runner, `PlaytestLog` and `ScoreKeeper` use a
##    stand-in file for their default path, so even a test that forgets its
##    own path cannot touch the player's files.
## 2. This test plays games exactly as the app does, with the default paths
##    (abandon, loss, Restart, reset best, the window closing), and checks that
##    the real files' modification time, size and checksum did not change,
##    while the stand-in files got the writes.
## It prints the real files' state on one line ("Player files: ..."). Note:
## every checkout of this project shares one `user://` folder, so a suite run
## from an older checkout (without the guard) at the same time can still
## change them; this test checks only its own window.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const MAX_FRAMES: int = 400


## Existence, modification time, size and MD5 of `path`.
static func _state(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"exists": false}
	return {
		"exists": true,
		"modified": FileAccess.get_modified_time(path),
		"size": FileAccess.get_file_as_bytes(path).size(),
		"md5": FileAccess.get_md5(path),
	}


func _wait_until(condition: Callable) -> int:
	var frames: int = 0
	while frames < MAX_FRAMES and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


func _tap(game: Node2D) -> void:
	game.pointer_pressed(Vector2(game.layout.centre_x, game.layout.drop_y))
	game.pointer_released()


func test_the_guard_is_active_in_the_test_runner() -> bool:
	assert_true(PlaytestLog.is_test_run(), "the test runner is detected")
	assert_eq(PlaytestLog.new().resolved_path(), PlaytestLog.TEST_RUN_PATH, "the default log path is replaced")
	assert_eq(ScoreKeeper.new().resolved_path(), ScoreKeeper.TEST_RUN_PATH, "the default best score path is replaced")
	assert_true(PlaytestLog.TEST_RUN_PATH != PlaytestLog.DEFAULT_PATH, "by another file")
	assert_true(ScoreKeeper.TEST_RUN_PATH != ScoreKeeper.SAVE_PATH, "by another file")
	return true


func test_games_with_the_default_paths_leave_the_player_files_untouched() -> bool:
	var log_before: Dictionary = _state(PlaytestLog.DEFAULT_PATH)
	var best_before: Dictionary = _state(ScoreKeeper.SAVE_PATH)
	print("Player files: playtest_log.csv %s, best_score.cfg %s" % [log_before, best_before])
	for path: String in [PlaytestLog.TEST_RUN_PATH, ScoreKeeper.TEST_RUN_PATH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var writes_before: int = PlaytestLog.redirected_writes
	var saves_before: int = ScoreKeeper.redirected_saves
	# The game scene on its own starts a game at once with its default paths,
	# exactly as the app builds it (no test path is set here on purpose).
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	tree().root.add_child(game)
	assert_eq(game.playtest_log.path, PlaytestLog.DEFAULT_PATH, "the game's own log path")
	assert_eq(game.score.path, ScoreKeeper.SAVE_PATH, "the game's own best score path")
	for _drop: int in 3:
		await _wait_until(func() -> bool: return game._held != null)
		_tap(game)
		await step_physics(1)
	game.score.add(7)
	# Restart: logs a quit and saves the best.
	game.restart()
	await step_physics(2)
	# A loss: the sink, then a logged loss and a saved best.
	game.score.add(3)
	game._start_game_over()
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)
	# Home from Game Over, then Play: nothing more is logged; then Home from a game.
	game.abandon_game()
	game.prepare_game()
	game.begin_play()
	await step_physics(2)
	game.abandon_game()
	# Reset best score, the app background and the window closing.
	game.score.reset_best()
	game.prepare_game()
	game.begin_play()
	await step_physics(2)
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	tree().paused = false
	game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await step_physics(2)
	tree().root.remove_child(game)
	game.free()
	assert_eq(_state(PlaytestLog.DEFAULT_PATH), log_before, "the player's playtest_log.csv is untouched")
	assert_eq(_state(ScoreKeeper.SAVE_PATH), best_before, "the player's best_score.cfg is untouched")
	assert_true(PlaytestLog.redirected_writes - writes_before >= 4, "the log lines went to the stand-in file (%d)" % (PlaytestLog.redirected_writes - writes_before))
	assert_true(ScoreKeeper.redirected_saves - saves_before >= 4, "the best score saves went to the stand-in file (%d)" % (ScoreKeeper.redirected_saves - saves_before))
	var stand_in: PackedStringArray = PlaytestLog.new().read_lines()
	assert_eq(stand_in.size(), 1 + PlaytestLog.redirected_writes - writes_before, "the stand-in log holds the header and every game")
	for path: String in [PlaytestLog.TEST_RUN_PATH, ScoreKeeper.TEST_RUN_PATH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true
