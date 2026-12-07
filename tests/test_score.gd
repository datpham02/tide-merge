extends TestCase
## Score values (section 3 table, acceptance 2 and 5).

## Per-run test file (SOU-168): every checkout shares one `user://` folder.
var SCORE_PATH: String = unique_user_path("test_best_score.cfg")


func test_score_table_is_triangular() -> bool:
	var balance: Balance = Balance.load_default()
	var expected: PackedInt32Array = [0, 1, 3, 6, 10, 15, 21, 28, 36, 45, 55]
	for size: int in range(1, 12):
		assert_eq(balance.score_for(size), expected[size - 1], "score for size %d" % size)
	assert_eq(balance.score_for(1), 0, "a plankton never scores")
	return true


func test_whale_clear_bonus() -> bool:
	var balance: Balance = Balance.load_default()
	var pieces_removed: int = 7
	var bonus: int = balance.get_int("whale_clear_bonus") + balance.get_int("whale_clear_per_piece") * pieces_removed
	assert_eq(bonus, 570, "500 plus 10 per piece for 7 pieces")
	return true


func test_score_keeper_tracks_best_and_largest() -> bool:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SCORE_PATH))
	var keeper: ScoreKeeper = ScoreKeeper.new(SCORE_PATH)
	keeper.start_game()
	assert_eq(keeper.best, 0, "fresh best")
	keeper.add(3)
	keeper.add(6)
	keeper.record_size(4)
	keeper.record_size(2)
	assert_eq(keeper.score, 9, "score adds up")
	assert_eq(keeper.best, 9, "best follows the score live")
	assert_eq(keeper.largest_size, 4, "largest size kept")
	assert_true(keeper.is_new_best(), "new best in the first game")
	keeper.save_best()
	var reloaded: ScoreKeeper = ScoreKeeper.new(SCORE_PATH)
	assert_eq(reloaded.best, 9, "best score persists")
	reloaded.start_game()
	reloaded.add(5)
	assert_true(not reloaded.is_new_best(), "5 does not beat 9")
	assert_eq(reloaded.score, 5, "new game starts at zero")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SCORE_PATH))
	return true


func test_the_default_path_is_redirected_under_the_test_runner() -> bool:
	# SOU-144: a keeper made with no path never reaches the player's file here.
	var keeper: ScoreKeeper = ScoreKeeper.new()
	assert_eq(keeper.path, ScoreKeeper.SAVE_PATH, "the game's keeper keeps its real path")
	assert_eq(keeper.resolved_path(), ScoreKeeper.TEST_RUN_PATH, "but saves to the stand-in file")
	assert_eq(ScoreKeeper.new(SCORE_PATH).resolved_path(), SCORE_PATH, "a test path is used as given")
	return true
