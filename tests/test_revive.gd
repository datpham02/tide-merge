extends TestCase
## M4 Revive and +5 drops in the game (m4-design.md 6.4 to 6.6, 10; AC-32 to
## AC-40, AC-60; SOU-180): which pieces a revive removes, the pool coming back,
## the `revive` cue and haptic, the resume; the coins of a revived endless game
## (AC-34); the one-line log rule in its four cases; a level revive (goal,
## drops, seed, events, end window, `f_<id>` once, stars D10) and +5 drops.
## The game scene runs on its own with the debug stub on *Available*; every
## save, best score and log is a per-process test file.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const DAY: String = "2026-12-07"
const MAX_FRAMES: int = 600

var _progress_path: String = TestCase.unique_user_path("test_revive_progress.cfg")
var _log_path: String = TestCase.unique_user_path("test_revive_log.csv")
var _best_path: String = TestCase.unique_user_path("test_revive_best.cfg")
var _real_economy: Economy = null
var _stub: AdServiceDebugStub = null


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	for path: String in [_log_path, _best_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## An economy on the test file: 0 coins, no power-up, every book entry unlocked.
func _economy() -> Economy:
	_remove_files()
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
	store.starter_granted = true
	for kind: String in ProgressStore.POWER_UPS:
		store.power_ups[kind] = 0
	for index: int in store.size_count():
		store.book_dates[index] = "2026-12-01"
		store.book_seen[index] = true
	store.unlock_all_levels()
	store.save()
	return Economy.new(store, balance)


func _saved() -> ProgressStore:
	return ProgressStore.load_from(Balance.load_default(), _progress_path)


func _wait_until(condition: Callable, limit: int = MAX_FRAMES) -> int:
	var frames: int = 0
	while frames < limit and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


## The bare game scene on the menu, on `economy`, test files, the stub ads.
func _boot(economy: Economy, mode: AdServiceDebugStub.Mode = AdServiceDebugStub.Mode.AVAILABLE) -> Node2D:
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_stub = AdServiceDebugStub.new()
	_stub.set_mode(mode)
	AdService.set_shared(_stub)
	var offers: AdOffers = AdOffers.new(_stub, economy, economy.balance)
	offers.today_override = DAY
	AdOffers.set_shared(offers)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	tree().root.add_child(game)
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	_real_economy = game.power_ups.economy
	game.power_ups.economy = economy
	await step_physics(1)
	return game


func _shut_down(game: Node2D) -> void:
	await step_physics(2)
	tree().paused = false
	game._set_lateral(0.0)
	if game.get_parent() != null:
		game.get_parent().remove_child(game)
	game.power_ups.new_game()
	game.power_ups.economy = _real_economy
	game.free()
	AdService.set_shared(null)
	AdOffers.set_shared(null)
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


func _start_endless(game: Node2D) -> void:
	game.prepare_game()
	game.begin_play()
	await _wait_until(func() -> bool: return game._held != null)


func _start_level(game: Node2D, id: String) -> bool:
	if not game.prepare_level(id):
		return false
	game.begin_play()
	await _wait_until(func() -> bool: return game._held != null)
	return true


func _log_lines(game: Node2D) -> int:
	return maxi((game.playtest_log as PlaytestLog).read_lines().size() - 1, 0)


func _last_field(game: Node2D, column: String) -> String:
	var lines: PackedStringArray = (game.playtest_log as PlaytestLog).read_lines()
	if lines.size() < 2:
		return "<no line>"
	var fields: PackedStringArray = lines[lines.size() - 1].split(",")
	var at: int = PlaytestLog.COLUMNS.find(column)
	return fields[at] if at >= 0 and at < fields.size() else "<missing>"


## A pool piece of `code` whose centre is `height` units above the floor at `x_units`.
func _piece(game: Node2D, code: int, x_units: float, height: float) -> Piece:
	return game._create_pool_piece(code, Vector2(game.layout.units_to_x(x_units), game.layout.height_to_y(height)), Vector2.ZERO)


## The endless loss now (the sink), then Game Over.
func _lose(game: Node2D) -> void:
	game._start_game_over()
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)


## A level's "Pile too high" through the runner (the frame order of 2.2).
func _fail_by_pile(game: Node2D) -> void:
	game._level_pile_lost = true
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)


func _fail_out_of_drops(game: Node2D) -> void:
	var runner: LevelRunner = game.level_runner
	runner.drops = runner.drops_max
	runner.end_window_left = 0.0
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)


func _grant_and_resume(game: Node2D, placement: String) -> bool:
	var granted: bool = Revive.grant(placement)
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING)
	return granted


static func _codes(pieces: Array) -> Array[int]:
	var codes: Array[int] = []
	for piece: Variant in pieces:
		if is_instance_valid(piece) and piece is Piece:
			var p: Piece = piece as Piece
			codes.append(p.special if p.is_special() else p.size)
	codes.sort()
	return codes


# --- The removal rule (6.4 step 3) -------------------------------------------------

func test_the_pieces_over_the_line_and_the_five_smallest_creatures_are_removed() -> bool:
	var game: Node2D = await _boot(_economy())
	await _start_endless(game)
	var line: float = game.line_height
	var layout: PoolLayout = game.layout
	var high_crab: Piece = _piece(game, 3, 50.0, line + 2.0)
	var high_buoy: Piece = _piece(game, SpecialPieces.BUOY, 20.0, line)
	var low_pearl: Piece = _piece(game, SpecialPieces.PEARL, 80.0, 5.0)
	var low: Array[Piece] = []
	var low_x: Array[float] = [8.0, 22.0, 36.0, 50.0, 64.0, 78.0, 92.0]
	var low_sizes: Array[int] = [5, 1, 2, 1, 4, 2, 3]
	for index: int in low_sizes.size():
		low.append(_piece(game, low_sizes[index], low_x[index], game.balance.radius_units(low_sizes[index])))
	# Just under the line: its top is below it, so it is not "over".
	var under: Piece = _piece(game, 1, 30.0, line - game.balance.radius_units(1) - 1.0)
	assert_true(Revive.is_over_line(high_crab, layout, line) and Revive.is_over_line(high_buoy, layout, line), "the high pieces' tops are over the line")
	assert_true(not Revive.is_over_line(under, layout, line), "a top under the line is not over it")
	var pool: Array[Piece] = game._pool_pieces()
	var removed: Array[Piece] = Revive.pieces_to_remove(pool, layout, line, 5)
	assert_eq(removed.size(), 7, "the 2 over the line and 5 more")
	assert_true(removed.has(high_crab) and removed.has(high_buoy), "every piece over the line, a special too")
	assert_true(not removed.has(low_pearl), "a special under the line stays")
	# The 5 smallest of the rest: 1, 1, 1 (the one under the line is size 1 too), 2, 2.
	assert_eq(_codes(removed.slice(2)), [1, 1, 1, 2, 2] as Array[int], "then the 5 smallest creatures")
	# Equal sizes: the lowest first. The plankton under the line is the highest of the three.
	var smallest_three: Array[Piece] = removed.slice(2, 5)
	assert_true(smallest_three[2] == under, "among equal sizes the lowest in the pool goes first")
	# Fewer than 5 left: all of them.
	var few: Array[Piece] = Revive.pieces_to_remove([low[0], low[1]] as Array[Piece], layout, line, 5)
	assert_eq(few.size(), 2, "fewer than 5: all of them")
	assert_eq(Revive.coin_delta(48, 38), 10, "the coin delta of AC-34")
	assert_eq(Revive.coin_delta(38, 38), 0, "the same score pays 0")
	assert_eq(Revive.coin_delta(30, 38), 0, "never below 0")
	await _shut_down(game)
	return true


# --- AC-32, AC-33: the endless revive -------------------------------------------------

func test_an_endless_revive_brings_the_pool_back_pops_and_resumes_play() -> bool:
	var economy: Economy = _economy()
	var game: Node2D = await _boot(economy)
	await _start_endless(game)
	var line: float = game.line_height
	var over: Piece = _piece(game, 4, 50.0, line + 3.0)
	var keepers: Array[Piece] = []
	for index: int in 8:
		keepers.append(_piece(game, 3 + (index % 3), 6.0 + 12.0 * float(index), game.balance.radius_units(5)))
	var smalls: Array[Piece] = []
	for index: int in 5:
		smalls.append(_piece(game, 1 + (index % 2), 10.0 + 18.0 * float(index), 30.0))
	game.score.add(37)
	var score_before: int = game.score.score
	var held_before: Piece = game._held
	var next_before: int = game.queue.next()
	await _lose(game)
	assert_true(game.log_line_pending(), "a Revive row is possible: the log line waits (6.4)")
	assert_eq(_log_lines(game), 0, "no line at the first Game Over")
	assert_true(game.ad_context(AdService.PLACEMENT_REVIVE)[AdOffers.CONTEXT_ELIGIBLE], "Game Over offers Revive")
	assert_true(AdOffers.shared().can_offer(AdService.PLACEMENT_REVIVE, game.ad_context(AdService.PLACEMENT_REVIVE)), "the button may be drawn")
	assert_eq(game._pool_pieces().size(), 14, "the pool is kept (hidden) for the reward")
	var coins_before: int = economy.coins()
	var book_before: int = economy.store.book_counts[0]
	game.sound.reset_counts()
	var unsink_s: float = game.balance.get_float("revive_unsink_s")
	assert_true(Revive.grant(AdService.PLACEMENT_REVIVE), "the granted revive is taken")
	assert_eq(game.state, game.State.REVIVING, "input locked while the pool comes back")
	await _wait_until(func() -> bool: return game.sound.count(SoundStub.CUE_REVIVE) > 0)
	var popped_at: float = TestCase.game_seconds()
	assert_eq(game.sound.count(SoundStub.CUE_REVIVE), 1, "`revive` at the first pop")
	assert_eq(game.sound.count(SoundStub.CUE_DROP_SWAP), 1, "`drop_swap` once with it")
	assert_true(unsink_s > 0.0, "the pieces float back over revive_unsink_s")
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING)
	var resumed_after: float = TestCase.game_seconds() - popped_at
	assert_true(resumed_after >= game.balance.get_float("revive_resume_delay_s") - 0.05, "play resumes 0.8 s after the first pop (%.2f)" % resumed_after)
	await step_physics(4)
	assert_eq(game.sound.count(SoundStub.CUE_REVIVE), 1, "once per revive, not per pop")
	assert_true(not is_instance_valid(over) or over.is_queued_for_deletion() or over.get_parent() == null, "the piece over the line is gone")
	var smalls_left: int = 0
	for piece: Piece in smalls:
		if is_instance_valid(piece) and piece.get_parent() != null and not piece.is_queued_for_deletion():
			smalls_left += 1
	assert_eq(smalls_left, 0, "the 5 smallest are gone")
	var keepers_left: int = 0
	for piece: Piece in keepers:
		if is_instance_valid(piece) and piece.get_parent() != null and not piece.is_queued_for_deletion():
			keepers_left += 1
			assert_true(piece.visual.scale.is_equal_approx(Vector2.ONE) and is_equal_approx(piece.visual.modulate.a, 1.0), "a kept piece is drawn in full again")
			assert_true(piece.collision_layer == Piece.LAYER_POOL and not piece.freeze, "a kept piece is a pool body again")
	assert_eq(keepers_left, 8, "the rest of the pool is as it was")
	assert_eq(game.score.score, score_before, "no score from a revive")
	assert_eq(economy.coins(), coins_before, "no coins from a revive")
	assert_eq(economy.store.book_counts[0], book_before, "no book count from a revive")
	assert_true(is_zero_approx(game.loss.timer), "the loss timer is 0")
	assert_true(game._held == held_before and game._held != null and game._held.is_held, "the waiting piece is back")
	assert_eq(game.queue.next(), next_before, "Next is as it was")
	assert_eq(game.revives, 1, "one revive in this game")
	assert_true(not game.ad_context(AdService.PLACEMENT_REVIVE)[AdOffers.CONTEXT_ELIGIBLE], "no row while playing")
	await _shut_down(game)
	return true


# --- AC-34, AC-35, AC-60: the coins and the log line of a revived game ---------------

func test_a_revived_game_pays_only_the_difference_and_logs_one_line_at_its_final_end() -> bool:
	var economy: Economy = _economy()
	var game: Node2D = await _boot(economy)
	assert_eq(economy.coins_for_game(1200, 7, 0), 38, "AC-34: score 1,200, largest 7: 38 coins")
	assert_eq(economy.coins_for_game(1600, 7, 0), 48, "AC-34: score 1,600, largest 7: 48 coins")
	await _start_endless(game)
	game.score.add(1200)
	game.score.record_size(7)
	await _lose(game)
	assert_eq(game.coins_earned, 38, "the first end pays 38")
	assert_eq(economy.coins(), 38, "the balance rose by 38")
	assert_eq(_saved().coins, 38, "saved at the first Game Over")
	assert_eq(_log_lines(game), 0, "no line yet: a Revive row is possible")
	await _grant_and_resume(game, AdService.PLACEMENT_REVIVE)
	game.score.add(400)
	await _lose(game)
	assert_eq(game.coins_earned, 10, "the final end pays the difference: +10")
	assert_eq(economy.coins(), 48, "48 in all")
	assert_true(not game.ad_context(AdService.PLACEMENT_REVIVE)[AdOffers.CONTEXT_ELIGIBLE], "no second Revive row (1 per game)")
	assert_eq(_log_lines(game), 1, "exactly one line, at the final end")
	assert_eq(_last_field(game, "revives"), "1", "revives = 1")
	assert_eq(_last_field(game, "ad_rewards"), "1", "ad_rewards = 1")
	assert_eq(_last_field(game, "extra_drops"), "", "extra_drops is empty on an endless line")
	assert_eq(_last_field(game, "coins_earned"), "48", "the line's coins_earned is everything the game paid")
	assert_eq(_last_field(game, "score"), "1600", "the final score")
	# A revived game that ends again with the same score pays 0 the second time.
	game.restart()
	await _wait_until(func() -> bool: return game._held != null)
	game.score.add(1200)
	game.score.record_size(7)
	await _lose(game)
	await _grant_and_resume(game, AdService.PLACEMENT_REVIVE)
	await _lose(game)
	assert_eq(game.coins_earned, 0, "the same score pays 0 the second time")
	await _shut_down(game)
	return true


func test_the_log_rule_one_line_with_no_row_and_one_line_when_the_row_is_left() -> bool:
	var economy: Economy = _economy()
	# Case 1: no row (no ad loaded): the line at the end, as before.
	var game: Node2D = await _boot(economy, AdServiceDebugStub.Mode.UNAVAILABLE)
	await _start_endless(game)
	await _lose(game)
	assert_true(not game.log_line_pending(), "no row possible: nothing waits")
	assert_eq(_log_lines(game), 1, "case 1: the line is written at the end")
	assert_eq(_last_field(game, "revives"), "0", "revives 0")
	assert_eq(_last_field(game, "ad_offers"), "0", "no button drawn")
	assert_eq(game._pool_pieces().size(), 0, "no row possible: the pool is cleared as before")
	# Case 2: a row drawn and left (Play again): the line when it is left.
	_stub.set_mode(AdServiceDebugStub.Mode.AVAILABLE)
	game.restart()
	await _wait_until(func() -> bool: return game._held != null)
	await _lose(game)
	game.note_ad_offer(AdService.PLACEMENT_REVIVE)
	assert_eq(_log_lines(game), 1, "case 2: nothing written while the row is up")
	game.restart()
	assert_eq(_log_lines(game), 2, "case 2: one line when Play again leaves the screen")
	assert_eq(_last_field(game, "ended"), "loss", "ended loss")
	assert_eq(_last_field(game, "revives"), "0", "revives 0")
	assert_eq(_last_field(game, "ad_offers"), "1", "the row was drawn once")
	await _wait_until(func() -> bool: return game._held != null)
	# Home leaves too.
	await _lose(game)
	game.abandon_game()
	assert_eq(_log_lines(game), 3, "Home writes the waiting line")
	# The late window ends with nothing drawn: the line is written then.
	game.prepare_game()
	game.begin_play()
	await _wait_until(func() -> bool: return game._held != null)
	await _lose(game)
	Revive.settle(false)
	assert_eq(_log_lines(game), 4, "no row drawn after all: the line is written")
	assert_true(not game.ad_context(AdService.PLACEMENT_REVIVE)[AdOffers.CONTEXT_ELIGIBLE], "and no row can appear any more")
	assert_true(not Revive.grant(AdService.PLACEMENT_REVIVE), "nor be granted")
	game.restart()
	assert_eq(_log_lines(game), 4, "leaving writes nothing more")
	await _shut_down(game)
	return true


# --- AC-36, AC-37: the level revive ----------------------------------------------------

func test_a_level_revive_continues_the_attempt_f_once_and_the_stars_rule() -> bool:
	var economy: Economy = _economy()
	var game: Node2D = await _boot(economy)
	assert_true(await _start_level(game, "1-2"), "1-2 starts")
	var runner: LevelRunner = game.level_runner
	game.score.add(40)
	await step_physics(1)
	runner.end_window_left = 1.0
	var drops_before: int = runner.drops
	var next_before: int = game.queue.next()
	var score_before: int = game.score.score
	await _fail_by_pile(game)
	assert_eq(_saved().fails_in_a_row("1-2"), 1, "f_ goes up at the first fail")
	assert_true(game.ad_context(AdService.PLACEMENT_REVIVE)[AdOffers.CONTEXT_ELIGIBLE], "Pile too high offers Revive")
	assert_true(not game.ad_context(AdService.PLACEMENT_EXTRA_DROPS)[AdOffers.CONTEXT_ELIGIBLE], "and not +5 drops")
	assert_true(game.log_line_pending(), "the attempt's line waits")
	var coins_before: int = economy.coins()
	game.sound.reset_counts()
	assert_true(await _grant_and_resume(game, AdService.PLACEMENT_REVIVE), "the revive is taken")
	assert_eq(game.sound.count(SoundStub.CUE_REVIVE), 1, "`revive` plays in a level too")
	assert_eq(runner.outcome, LevelRunner.Outcome.PLAYING, "the attempt goes on")
	assert_eq(runner.drops, drops_before, "drops used unchanged")
	assert_eq(game.score.score, score_before, "score unchanged")
	assert_eq(game.queue.next(), next_before, "the seed stream unchanged")
	assert_true(is_equal_approx(runner.end_window_left, game.balance.get_float("level_end_window_s")), "the end window restarts at 3.0 s")
	assert_true(not game.events.is_busy(), "no event is active after the revive")
	assert_eq(economy.coins(), coins_before, "no coins for a revive")
	# A second fail: f_ does not rise again, no second row.
	await _fail_by_pile(game)
	assert_eq(_saved().fails_in_a_row("1-2"), 1, "a revived attempt that fails again adds nothing to f_")
	assert_true(not game.ad_context(AdService.PLACEMENT_REVIVE)[AdOffers.CONTEXT_ELIGIBLE], "no second Revive row")
	assert_eq(_log_lines(game), 1, "the attempt's one line, at its final end")
	assert_eq(_last_field(game, "revives"), "1", "revives 1 on the level line")
	assert_eq(_last_field(game, "extra_drops"), "0", "extra_drops 0 on a level line")
	# Another attempt: revive, then win: ★ Clear only, f_ cleared.
	game.retry_level()
	await _wait_until(func() -> bool: return game._held != null)
	runner = game.level_runner
	await _fail_by_pile(game)
	await _grant_and_resume(game, AdService.PLACEMENT_REVIVE)
	game.score.add(200)
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER, 900)
	assert_eq(runner.outcome, LevelRunner.Outcome.WON, "the revived attempt is won")
	assert_eq(runner.stars_earned, ProgressStore.STAR_CLEAR, "★ Clear only: no ★ No power-ups, no ★ Calm water (D10)")
	assert_eq(_saved().fails_in_a_row("1-2"), 0, "the win clears f_")
	assert_eq(_log_lines(game), 2, "one line for that attempt too")
	assert_eq(_last_field(game, "ended"), "clear", "ended clear")
	await _shut_down(game)
	return true


# --- AC-39, AC-40, AC-60: +5 drops ------------------------------------------------------

func test_five_more_drops_continue_an_out_of_drops_attempt() -> bool:
	var economy: Economy = _economy()
	var game: Node2D = await _boot(economy)
	assert_true(await _start_level(game, "1-2"), "1-2 starts")
	var runner: LevelRunner = game.level_runner
	var pieces_before: int = game._pool_pieces().size()
	var drops_max: int = runner.drops_max
	await _fail_out_of_drops(game)
	assert_true(game.ad_context(AdService.PLACEMENT_EXTRA_DROPS)[AdOffers.CONTEXT_ELIGIBLE], "Out of drops offers +5 drops")
	assert_true(not game.ad_context(AdService.PLACEMENT_REVIVE)[AdOffers.CONTEXT_ELIGIBLE], "and not Revive")
	assert_true(game.log_line_pending(), "the line waits")
	game.sound.reset_counts()
	assert_true(await _grant_and_resume(game, AdService.PLACEMENT_EXTRA_DROPS), "+5 drops taken")
	assert_eq(runner.drops_max, drops_max + 5, "the budget grew by 5")
	assert_eq(runner.drops_left(), 5, "5 drops left")
	assert_true(runner.drops_warning(), "the drops number is amber")
	assert_true(runner.power_up_used, "it loses ★ No power-ups")
	assert_eq(game.sound.count(SoundStub.CUE_UI_TAP), 1, "`ui_tap` once for the grant")
	assert_eq(game.sound.count(SoundStub.CUE_REVIVE), 0, "no `revive` cue for +5 drops")
	assert_true(game._pool_pieces().size() >= pieces_before, "the pool is as it was")
	await _wait_until(func() -> bool: return game._held != null)
	assert_true(game._held != null, "the next waiting piece appears")
	assert_eq(game.extra_drops_used, 1, "one +5 drops in this attempt")
	assert_true(not game.ad_context(AdService.PLACEMENT_EXTRA_DROPS)[AdOffers.CONTEXT_ELIGIBLE], "once per attempt")
	# Then a win: one line with extra_drops 1.
	game.score.add(200)
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER, 900)
	assert_eq(runner.outcome, LevelRunner.Outcome.WON, "won after +5 drops")
	assert_eq(_log_lines(game), 1, "one line for the attempt")
	assert_eq(_last_field(game, "extra_drops"), "1", "extra_drops 1")
	assert_eq(_last_field(game, "ended"), "clear", "at its final end")
	await _shut_down(game)
	return true


func test_a_survive_level_never_offers_five_more_drops() -> bool:
	var economy: Economy = _economy()
	var game: Node2D = await _boot(economy)
	assert_true(await _start_level(game, "4-4"), "4-4 (Survive) starts")
	game._start_game_over(true)
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)
	assert_true(not game.ad_context(AdService.PLACEMENT_EXTRA_DROPS)[AdOffers.CONTEXT_ELIGIBLE], "no +5 drops in a Survive level")
	assert_eq(_log_lines(game), 1, "no row possible: the line is written at once")
	await _shut_down(game)
	return true


func test_an_attempt_may_take_one_revive_and_one_five_more_drops() -> bool:
	var economy: Economy = _economy()
	var game: Node2D = await _boot(economy)
	assert_true(await _start_level(game, "1-2"), "1-2 starts")
	await _fail_out_of_drops(game)
	await _grant_and_resume(game, AdService.PLACEMENT_EXTRA_DROPS)
	await _wait_until(func() -> bool: return game._held != null)
	await _fail_by_pile(game)
	assert_true(game.ad_context(AdService.PLACEMENT_REVIVE)[AdOffers.CONTEXT_ELIGIBLE], "after +5 drops a Revive is still offered")
	assert_true(await _grant_and_resume(game, AdService.PLACEMENT_REVIVE), "and taken")
	assert_eq(game.revives + game.extra_drops_used, 2, "one of each")
	await _shut_down(game)
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
