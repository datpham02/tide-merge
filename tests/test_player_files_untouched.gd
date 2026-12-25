extends TestCase
## Test isolation (SOU-144, Board 2026-12-05): no test writes the player's
## real `user://playtest_log.csv` or `user://best_score.cfg`, nor (SOU-145)
## `user://settings.cfg`. Running the suite used to append lines to the real
## log (401 found), rewrite the real best score and save the real settings.
## Two parts prove the fix:
## 1. The guard: under the test runner, `PlaytestLog`, `ScoreKeeper` and
##    `SettingsStore` use a stand-in file for their default path, so even a
##    test that forgets its own path cannot touch the player's files.
## 2. This test plays games exactly as the app does, with the default paths
##    (abandon, loss, Restart, a best of 0 saved, the window closing), and checks that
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
	# SOU-145: the settings too.
	assert_eq(SettingsStore.new().resolved_path(), SettingsStore.TEST_RUN_PATH, "the default settings path is replaced")
	assert_eq(SettingsStore.load_from(SettingsStore.SAVE_PATH).resolved_path(), SettingsStore.TEST_RUN_PATH, "also for a store loaded from the default path")
	assert_eq(SettingsStore.shared().resolved_path(), SettingsStore.TEST_RUN_PATH, "and for the shared store")
	assert_true(SettingsStore.TEST_RUN_PATH != SettingsStore.SAVE_PATH, "by another file")
	assert_eq(SettingsStore.load_from("user://some_test.cfg").resolved_path(), "user://some_test.cfg", "a test's own path is kept")
	return true


func test_games_with_the_default_paths_leave_the_player_files_untouched() -> bool:
	var log_before: Dictionary = _state(PlaytestLog.DEFAULT_PATH)
	var best_before: Dictionary = _state(ScoreKeeper.SAVE_PATH)
	var settings_before: Dictionary = _state(SettingsStore.SAVE_PATH)
	print("Player files: playtest_log.csv %s, best_score.cfg %s, settings.cfg %s" % [log_before, best_before, settings_before])
	for path: String in [PlaytestLog.TEST_RUN_PATH, ScoreKeeper.TEST_RUN_PATH, SettingsStore.TEST_RUN_PATH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var writes_before: int = PlaytestLog.redirected_writes
	var saves_before: int = ScoreKeeper.redirected_saves
	var settings_saves_before: int = SettingsStore.redirected_saves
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
	# A setting changed and saved the way the Settings screen and the HUD do
	# (shared store), and a store loaded from the default path, then put back.
	var shared_settings: SettingsStore = game.settings
	var debug_was: bool = shared_settings.debug_physics
	shared_settings.set_debug_physics(not debug_was)
	shared_settings.save()
	shared_settings.set_debug_physics(debug_was)
	shared_settings.save()
	var loaded: SettingsStore = SettingsStore.load_from(SettingsStore.SAVE_PATH)
	assert_eq(loaded.debug_physics, debug_was, "a store loaded from the default path reads the stand-in file")
	loaded.save()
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
	# A best score of 0 saved at the default path (what "Reset best score" did before
	# SOU-272 removed it), the app background and the window closing.
	game.score.best = 0
	game.score.save_best()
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
	assert_eq(_state(SettingsStore.SAVE_PATH), settings_before, "the player's settings.cfg is untouched")
	assert_true(SettingsStore.redirected_saves - settings_saves_before >= 3, "the settings saves went to the stand-in file (%d)" % (SettingsStore.redirected_saves - settings_saves_before))
	assert_true(FileAccess.file_exists(SettingsStore.TEST_RUN_PATH), "the stand-in settings file got them")
	assert_true(PlaytestLog.redirected_writes - writes_before >= 4, "the log lines went to the stand-in file (%d)" % (PlaytestLog.redirected_writes - writes_before))
	assert_true(ScoreKeeper.redirected_saves - saves_before >= 4, "the best score saves went to the stand-in file (%d)" % (ScoreKeeper.redirected_saves - saves_before))
	var stand_in: PackedStringArray = PlaytestLog.new().read_lines()
	assert_eq(stand_in.size(), 1 + PlaytestLog.redirected_writes - writes_before, "the stand-in log holds the header and every game")
	for path: String in [PlaytestLog.TEST_RUN_PATH, ScoreKeeper.TEST_RUN_PATH, SettingsStore.TEST_RUN_PATH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true
