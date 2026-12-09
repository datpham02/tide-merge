extends TestCase
## Ranking core (m4-design.md 5.8.4 to 5.8.9, section 9; M4-R2, M4-R3; AC-64 to
## AC-72, AC-74, AC-75, the core half of AC-47 and AC-66): the five tunables, the
## `load_scores` interface on the base, the stub and the none service, the stub's
## fixed data and its Empty and Slow modes, the `RankingModel` (states, cache,
## request ids, timeout, stale list, Try again) and the `LeaderboardSync` rules
## the screen relies on (no start before Sign in, the Sign in entry, the cache
## cleared on an accepted submission, the sign-in and the switch, the
## every-game submission rule of D22). Every clock is a test clock; every save
## is a per-process test file.

const DAY: String = "2026-12-09"

var _progress_path: String = TestCase.unique_user_path("test_ranking_progress.cfg")
var _settings_path: String = TestCase.unique_user_path("test_ranking_settings.cfg")
var _now: float = 1000.0


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_settings_path))


func _store(opted_in: bool, stars: int = 0) -> ProgressStore:
	_remove_files()
	var store: ProgressStore = ProgressStore.load_from(Balance.load_default(), _progress_path)
	store.starter_granted = true
	store.leaderboard_opted_in = opted_in
	var left: int = stars
	for id: String in store.level_ids():
		if left <= 0:
			break
		var take: int = mini(left, 3)
		store.level_stars[id] = (1 << take) - 1
		left -= take
	store.save()
	return store


func _saved() -> ProgressStore:
	return ProgressStore.load_from(Balance.load_default(), _progress_path)


func _stub(mode: LeaderboardServiceStub.Mode = LeaderboardServiceStub.Mode.SIGNED_IN) -> LeaderboardServiceStub:
	var stub: LeaderboardServiceStub = LeaderboardServiceStub.new()
	stub.open_panel = false
	stub.set_mode(mode)
	return stub


## A model on `service` with a test clock; `balance` changes a tunable.
func _model(service: LeaderboardService, balance: Balance = null) -> RankingModel:
	_now = 1000.0
	var model: RankingModel = RankingModel.new()
	model.setup(balance if balance != null else Balance.load_default())
	model.clock = func() -> float: return _now
	model.set_service(service)
	return model


func _sync(store: ProgressStore, stub: LeaderboardService, balance: Balance = null, settings: SettingsStore = null) -> LeaderboardSync:
	_now = 1000.0
	var sync: LeaderboardSync = LeaderboardSync.new()
	sync.service_override = stub
	sync.clock = func() -> float: return _now
	if settings == null:
		settings = SettingsStore.load_from(_settings_path)
	sync.setup(settings, func() -> ProgressStore: return store, balance)
	tree().root.add_child(sync)
	return sync


func _free(sync: LeaderboardSync) -> void:
	if is_instance_valid(sync):
		if sync.get_parent() != null:
			sync.get_parent().remove_child(sync)
		sync.free()
	_remove_files()


## A deferred answer arrives one frame later.
func _answer() -> void:
	await tree().process_frame
	await tree().process_frame


func _values(stub: LeaderboardServiceStub, board: String) -> Array[int]:
	var out: Array[int] = []
	for entry: Dictionary in stub.submissions:
		if str(entry["board"]) == board:
			out.append(int(entry["value"]))
	return out


## The stub signed in (started, silent sign-in done).
func _signed_in_stub(mode: LeaderboardServiceStub.Mode = LeaderboardServiceStub.Mode.SIGNED_IN) -> LeaderboardServiceStub:
	var stub: LeaderboardServiceStub = _stub()
	stub.start()
	stub.set_mode(mode)
	return stub


# --- M4-R2: the tunables -----------------------------------------------------------------

func test_the_five_leaderboard_keys_are_in_balance_json() -> bool:
	var balance: Balance = Balance.load_default()
	assert_eq(balance.get_int("lb_submit_every_game"), 1, "lb_submit_every_game 1 (D22)")
	assert_eq(balance.get_int("rank_windows_enabled"), 1, "rank_windows_enabled 1")
	assert_eq(balance.get_int("rank_top_rows"), 20, "rank_top_rows 20 (D24)")
	assert_eq(balance.get_int("rank_cache_s"), 120, "rank_cache_s 120 (D24)")
	assert_eq(balance.get_int("rank_load_timeout_s"), 8, "rank_load_timeout_s 8")
	var model: RankingModel = RankingModel.new()
	balance.values["rank_top_rows"] = 12
	balance.values["rank_cache_s"] = 30
	balance.values["rank_load_timeout_s"] = 3
	balance.values["rank_windows_enabled"] = 0
	model.setup(balance)
	assert_eq(model.top_rows, 12, "a change in the file changes the rows")
	assert_true(is_equal_approx(model.cache_s, 30.0) and is_equal_approx(model.timeout_s, 3.0), "and the cache and the timeout")
	assert_eq(model.windows_for(LeaderboardService.BOARD_BEST), [LeaderboardService.WINDOW_ALL] as Array[String], "windows off: All time only")
	return true


# --- AC-75: the interface -------------------------------------------------------------------

func test_load_scores_answers_a_frame_later_and_none_never_answers() -> bool:
	for service: LeaderboardService in [LeaderboardServiceNone.new(), _signed_in_stub()]:
		var heard: Array[int] = []
		service.scores_loaded.connect(func(id: int, _b: String, _w: String, _r: Dictionary) -> void: heard.append(id))
		var first: int = service.load_scores(LeaderboardService.BOARD_BEST, LeaderboardService.WINDOW_ALL, 20)
		var second: int = service.load_scores(LeaderboardService.BOARD_STARS, LeaderboardService.WINDOW_ALL, 20)
		assert_true(first >= 1 and second > first, "%s: ids 1 or more, increasing" % service.kind())
		assert_eq(heard.size(), 0, "%s: never within the call" % service.kind())
		await _answer()
		if service is LeaderboardServiceNone:
			assert_eq(heard.size(), 0, "none: never emits")
		else:
			assert_eq(heard, [first, second] as Array[int], "stub: both answered one frame later")
	var base: LeaderboardService = LeaderboardService.new()
	assert_true(base.load_scores(LeaderboardService.BOARD_BEST, LeaderboardService.WINDOW_ALL, 20) >= 1, "the base class has load_scores")
	assert_eq(LeaderboardService.WINDOWS, ["all", "week", "day"] as Array[String], "the three windows")
	return true


func test_no_ui_or_scene_script_calls_play_games_or_show_leaderboards() -> bool:
	var found: Array[String] = []
	for dir: String in ["res://scripts/ui", "res://scenes"]:
		for path: String in _files(dir, [".gd", ".tscn"]):
			var text: String = FileAccess.get_file_as_string(path)
			for word: String in ["show_leaderboards(", "GodotPlayGameServices", "Engine.get_singleton", ".load_scores(", ".submit(", ".sign_in()"]:
				if text.contains(word):
					found.append("%s %s" % [path, word])
	assert_eq(found, [] as Array[String], "no screen calls the service or the platform")
	return true


func _files(dir: String, endings: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for file_name: String in DirAccess.get_files_at(dir):
		for ending: String in endings:
			if file_name.ends_with(ending):
				out.append(dir.path_join(file_name))
	for sub: String in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(sub), endings))
	return out


# --- AC-64, AC-74: the stub's fixed data ------------------------------------------------------

func test_the_stub_rows_are_the_fixed_test_data() -> bool:
	var stub: LeaderboardServiceStub = _signed_in_stub()
	var best: Dictionary = stub.answer_for(LeaderboardService.BOARD_BEST, LeaderboardService.WINDOW_ALL, 20)
	assert_eq(String(best["status"]), LeaderboardService.STATUS_OK, "ok")
	var rows: Array = best["rows"]
	assert_eq(rows.size(), 20, "20 rows")
	assert_eq((best["player"] as Dictionary).size(), 0, "nothing accepted: no player entry")
	for index: int in range(rows.size()):
		var row: Dictionary = rows[index]
		assert_eq(int(row["rank"]), index + 1, "rank order")
		if index > 0:
			assert_true(int(row["value"]) <= int((rows[index - 1] as Dictionary)["value"]), "values never rise")
	assert_eq(int((rows[0] as Dictionary)["value"]), 999999999, "rank 1: 999 999 999")
	assert_eq(int((rows[1] as Dictionary)["value"]), 60000, "rank 2: 60 000")
	assert_eq(int((rows[19] as Dictionary)["value"]), 60000 - 2900 * 18, "60 000 minus 2 900 per rank")
	assert_eq(String((rows[2] as Dictionary)["name"]), "Tester 03", "names Tester 01 to 20")
	assert_eq(String((rows[6] as Dictionary)["name"]), "", "rank 7: empty name")
	assert_eq(RankingModel.display_name(rows[6] as Dictionary), "Player", "shown as Player")
	assert_eq(String((rows[8] as Dictionary)["name"]).length(), 40, "rank 9: a 40-character name")
	var week: Array = stub.answer_for(LeaderboardService.BOARD_BEST, LeaderboardService.WINDOW_WEEK, 20)["rows"]
	var day: Array = stub.answer_for(LeaderboardService.BOARD_BEST, LeaderboardService.WINDOW_DAY, 20)["rows"]
	assert_eq(int((week[1] as Dictionary)["value"]), 30000, "this week: times 0.5")
	assert_eq(int((day[1] as Dictionary)["value"]), 12000, "today: times 0.2")
	assert_eq(int((day[2] as Dictionary)["value"]), 11420, "rounded to tens (57 100 x 0.2)")
	assert_true(str(week) != str(rows) and str(day) != str(week), "a chip changes the list")
	var stars: Array = stub.answer_for(LeaderboardService.BOARD_STARS, LeaderboardService.WINDOW_ALL, 20)["rows"]
	assert_eq(int((stars[0] as Dictionary)["value"]), 90, "stars: rank 1 = 90")
	assert_eq(int((stars[19] as Dictionary)["value"]), 71, "rank 20 = 71")
	assert_eq(str(stub.answer_for(LeaderboardService.BOARD_BEST, LeaderboardService.WINDOW_ALL, 20)), str(best), "the same on every call")
	assert_eq((stub.answer_for(LeaderboardService.BOARD_BEST, LeaderboardService.WINDOW_ALL, 5)["rows"] as Array).size(), 5, "at most max_rows")
	return true


func test_the_player_row_follows_what_the_stub_accepted() -> bool:
	var stub: LeaderboardServiceStub = _signed_in_stub()
	stub.submit(LeaderboardService.BOARD_BEST, 1200)
	await _answer()
	var all: Dictionary = stub.answer_for(LeaderboardService.BOARD_BEST, LeaderboardService.WINDOW_ALL, 20)
	assert_eq(int((all["player"] as Dictionary)["value"]), 1200, "a game of 1 200 has an entry")
	assert_eq(int((all["player"] as Dictionary)["rank"]), 480, "beside the list, rank at most 480")
	var day: Dictionary = stub.answer_for(LeaderboardService.BOARD_BEST, LeaderboardService.WINDOW_DAY, 20)
	var last: int = LeaderboardServiceStub.fake_value(LeaderboardService.BOARD_BEST, LeaderboardService.WINDOW_DAY, 20)
	@warning_ignore("integer_division")
	var expected: int = 21 + (last - 1200) / 10
	assert_eq(int((day["player"] as Dictionary)["rank"]), expected, "today: 21 + (20th - value) / 10")
	stub.submit(LeaderboardService.BOARD_BEST, 50000)
	await _answer()
	all = stub.answer_for(LeaderboardService.BOARD_BEST, LeaderboardService.WINDOW_ALL, 20)
	var rows: Array = all["rows"]
	assert_eq(rows.size(), 20, "still 20 rows (the last drops out)")
	var row: Dictionary = rows[5]
	assert_true(bool(row["is_player"]) and int(row["value"]) == 50000 and int(row["rank"]) == 6, "inserted at its rank (6)")
	assert_eq(int((all["player"] as Dictionary)["rank"]), 6, "the own entry has that rank")
	assert_eq(int((rows[19] as Dictionary)["rank"]), 20, "ranks renumbered")
	stub.submit(LeaderboardService.BOARD_STARS, 80)
	await _answer()
	var stars: Dictionary = stub.answer_for(LeaderboardService.BOARD_STARS, LeaderboardService.WINDOW_ALL, 20)
	assert_eq(int((stars["player"] as Dictionary)["rank"]), 12, "80 stars: in the list, after the tester with 80 (rank 12)")
	stub.accepted[LeaderboardService.BOARD_STARS] = 60
	stars = stub.answer_for(LeaderboardService.BOARD_STARS, LeaderboardService.WINDOW_ALL, 20)
	assert_eq(int((stars["player"] as Dictionary)["rank"]), 21 + 11, "60 stars: 21 + (71 - 60)")
	return true


func test_the_stub_modes_answer_every_state() -> bool:
	var cases: Dictionary = {
		LeaderboardServiceStub.Mode.SIGNED_OUT: LeaderboardService.STATUS_SIGNED_OUT,
		LeaderboardServiceStub.Mode.OFFLINE: LeaderboardService.STATUS_OFFLINE,
		LeaderboardServiceStub.Mode.ERROR: LeaderboardService.STATUS_ERROR,
		LeaderboardServiceStub.Mode.EMPTY: LeaderboardService.STATUS_OK,
	}
	for mode: LeaderboardServiceStub.Mode in cases:
		var stub: LeaderboardServiceStub = _signed_in_stub(mode)
		var result: Dictionary = stub.answer_for(LeaderboardService.BOARD_BEST, LeaderboardService.WINDOW_ALL, 20)
		assert_eq(String(result["status"]), String(cases[mode]), "%s: %s" % [stub.mode_id(), cases[mode]])
		assert_eq((result["rows"] as Array).size(), 0, "%s: no rows" % stub.mode_id())
		assert_eq((result["player"] as Dictionary).size(), 0, "%s: no player" % stub.mode_id())
	assert_eq(LeaderboardServiceStub.MODE_IDS, ["signed_in", "signed_out", "offline", "error", "empty", "slow"] as Array[String], "six modes")
	# Slow: the normal answer after slow_s.
	var slow: LeaderboardServiceStub = _signed_in_stub(LeaderboardServiceStub.Mode.SLOW)
	slow.slow_s = 0.5
	var heard: Array[Dictionary] = []
	slow.scores_loaded.connect(func(_id: int, _b: String, _w: String, result: Dictionary) -> void: heard.append(result))
	slow.load_scores(LeaderboardService.BOARD_BEST, LeaderboardService.WINDOW_ALL, 20)
	await _answer()
	assert_eq(heard.size(), 0, "slow: no answer after a frame")
	await tree().create_timer(0.6).timeout
	assert_eq(heard.size(), 1, "slow: answered after slow_s")
	if heard.size() == 1:
		assert_eq((heard[0]["rows"] as Array).size(), 20, "with the normal rows")
	assert_eq(slow.loads.size(), 1, "every load is recorded")
	assert_eq(String(slow.loads[0]["window"]), "all", "with its board and window")
	# Signed out, Offline, Error: the sign-in fails; Empty and Slow: it works.
	for mode: LeaderboardServiceStub.Mode in [LeaderboardServiceStub.Mode.EMPTY, LeaderboardServiceStub.Mode.SLOW]:
		var stub: LeaderboardServiceStub = _stub(mode)
		var answers: Array[bool] = []
		stub.sign_in_finished.connect(func(ok: bool) -> void: answers.append(ok))
		stub.start()
		await _answer()
		assert_eq(answers, [true] as Array[bool], "%s: the start signs in" % stub.mode_id())
	var out: LeaderboardServiceStub = _stub(LeaderboardServiceStub.Mode.SIGNED_OUT)
	var silent: Array[bool] = []
	out.sign_in_finished.connect(func(ok: bool) -> void: silent.append(ok))
	out.start()
	await _answer()
	assert_eq(silent, [false] as Array[bool], "signed out: the silent start answers false")
	return true


# --- AC-67, AC-70, AC-71: the model -----------------------------------------------------------

func test_open_loads_once_then_the_cache_is_reused_for_rank_cache_s() -> bool:
	var stub: LeaderboardServiceStub = _signed_in_stub()
	var model: RankingModel = _model(stub)
	model.open()
	assert_eq(model.state, RankingModel.STATE_LOADING, "Loading at once")
	assert_eq(stub.loads.size(), 1, "one request")
	assert_eq(int(stub.loads[0]["max_rows"]), 20, "of rank_top_rows rows")
	assert_true(model.board == "best" and model.window == "all", "Best score, All time")
	await _answer()
	assert_eq(model.state, RankingModel.STATE_LIST, "the answer: List")
	assert_eq(model.rows.size(), 20, "20 rows")
	assert_eq(model.player.size(), 0, "no player entry")
	model.close()
	_now += 60.0
	model.open()
	assert_eq(model.state, RankingModel.STATE_LIST, "within 120 s: the list at once")
	assert_eq(stub.loads.size(), 1, "and no request")
	model.close()
	_now += 61.0
	model.open()
	assert_eq(model.state, RankingModel.STATE_LOADING, "after 120 s: Loading")
	assert_eq(stub.loads.size(), 2, "and one request")
	await _answer()
	assert_eq(model.state, RankingModel.STATE_LIST, "the list again")
	# Tabs and chips: one request per uncached selection.
	model.select_window(LeaderboardService.WINDOW_WEEK)
	assert_eq(model.state, RankingModel.STATE_LOADING, "an uncached chip: Loading")
	await _answer()
	model.select_board(LeaderboardService.BOARD_STARS)
	assert_eq(model.window, LeaderboardService.WINDOW_ALL, "Total stars is All time only")
	assert_true(not model.shows_windows(), "no chip row")
	await _answer()
	model.select_board(LeaderboardService.BOARD_BEST)
	assert_eq(model.state, RankingModel.STATE_LIST, "back to a cached selection: at once")
	assert_eq(stub.loads.size(), 4, "requests: open, open after 120 s, This week, Total stars")
	model.select_board(LeaderboardService.BOARD_BEST)
	assert_eq(stub.loads.size(), 4, "the selected tab while fresh: nothing")
	model.close()
	return true


func test_a_second_selection_while_pending_draws_only_its_own_answer() -> bool:
	var stub: LeaderboardServiceStub = _signed_in_stub()
	var model: RankingModel = _model(stub)
	model.open()
	model.select_window(LeaderboardService.WINDOW_DAY)
	assert_eq(stub.loads.size(), 2, "two requests")
	model.select_window(LeaderboardService.WINDOW_ALL)
	assert_eq(stub.loads.size(), 2, "never twice for the same selection while pending")
	model.select_window(LeaderboardService.WINDOW_DAY)
	assert_eq(model.state, RankingModel.STATE_LOADING, "Loading for Today")
	await _answer()
	assert_eq(model.window, LeaderboardService.WINDOW_DAY, "Today is shown")
	assert_eq(int(model.rows[1]["value"]), 12000, "with Today's rows, not All time's")
	assert_true(model.has_cached(LeaderboardService.BOARD_BEST, LeaderboardService.WINDOW_ALL), "the first answer is cached")
	model.select_window(LeaderboardService.WINDOW_ALL)
	assert_eq(stub.loads.size(), 2, "and shown from the cache with no request")
	assert_eq(int(model.rows[1]["value"]), 60000, "All time rows")
	model.close()
	return true


func test_a_timeout_is_an_error_and_the_late_answer_is_dropped() -> bool:
	var stub: LeaderboardServiceStub = _signed_in_stub(LeaderboardServiceStub.Mode.SLOW)
	stub.slow_s = 0.3
	var balance: Balance = Balance.load_default()
	balance.values["rank_load_timeout_s"] = 2
	var model: RankingModel = _model(stub, balance)
	model.open()
	assert_eq(model.state, RankingModel.STATE_LOADING, "Loading")
	_now += 2.0
	model.poll()
	assert_eq(model.state, RankingModel.STATE_ERROR, "no answer within the timeout: Error")
	await tree().create_timer(0.4).timeout
	assert_eq(model.state, RankingModel.STATE_ERROR, "the late answer is not drawn")
	assert_true(not model.has_cached(LeaderboardService.BOARD_BEST, LeaderboardService.WINDOW_ALL), "and not cached")
	# Try again: dimmed while its request runs, the picture kept.
	_now += 1.0
	model.try_again()
	assert_true(model.retry_pending(), "Try again's request is pending (the button is dimmed)")
	assert_eq(model.state, RankingModel.STATE_ERROR, "the Error picture stays meanwhile")
	var loads: int = stub.loads.size()
	model.try_again()
	assert_eq(stub.loads.size(), loads, "a second tap starts nothing")
	await tree().create_timer(0.4).timeout
	assert_eq(model.state, RankingModel.STATE_LIST, "its answer: the list")
	assert_true(not model.retry_pending(), "Try again enabled again")
	model.close()
	return true


func test_a_failed_reload_shows_the_old_list_not_up_to_date() -> bool:
	var stub: LeaderboardServiceStub = _signed_in_stub()
	var model: RankingModel = _model(stub)
	model.open()
	await _answer()
	var old: String = str(model.rows)
	model.close()
	_now += 200.0
	stub.set_mode(LeaderboardServiceStub.Mode.ERROR)
	model.open()
	assert_eq(model.state, RankingModel.STATE_LOADING, "an old entry is not shown as fresh")
	await _answer()
	assert_eq(model.state, RankingModel.STATE_LIST, "the request failed: the old list")
	assert_true(model.stale, "Not up to date")
	assert_eq(str(model.rows), old, "as shown before")
	# A tap on the selected tab or chip tries again.
	stub.set_mode(LeaderboardServiceStub.Mode.SIGNED_IN)
	var loads: int = stub.loads.size()
	model.select_window(LeaderboardService.WINDOW_ALL)
	assert_eq(stub.loads.size(), loads + 1, "the selected chip while stale: a request")
	assert_true(model.retry_pending(), "pending")
	await _answer()
	assert_true(model.state == RankingModel.STATE_LIST and not model.stale, "fresh again")
	# Offline with the old entry: stale; with none: Offline and no request.
	model.close()
	_now += 200.0
	stub.set_mode(LeaderboardServiceStub.Mode.OFFLINE)
	loads = stub.loads.size()
	model.open()
	assert_true(model.state == RankingModel.STATE_LIST and model.stale, "offline with an old list: Not up to date")
	model.select_board(LeaderboardService.BOARD_STARS)
	assert_eq(model.state, RankingModel.STATE_OFFLINE, "offline with nothing cached: Offline")
	assert_eq(stub.loads.size(), loads, "no request offline")
	model.try_again()
	assert_eq(model.state, RankingModel.STATE_OFFLINE, "Try again while still offline: Offline")
	assert_eq(stub.loads.size(), loads, "still no request")
	model.close()
	return true


func test_states_for_each_stub_mode() -> bool:
	var expected: Dictionary = {
		LeaderboardServiceStub.Mode.SIGNED_IN: RankingModel.STATE_LIST,
		LeaderboardServiceStub.Mode.EMPTY: RankingModel.STATE_EMPTY,
		LeaderboardServiceStub.Mode.ERROR: RankingModel.STATE_ERROR,
	}
	for mode: LeaderboardServiceStub.Mode in expected:
		var stub: LeaderboardServiceStub = _signed_in_stub(mode)
		var model: RankingModel = _model(stub)
		model.open()
		await _answer()
		assert_eq(model.state, String(expected[mode]), "%s: %s" % [stub.mode_id(), expected[mode]])
		model.close()
	var offline: LeaderboardServiceStub = _signed_in_stub(LeaderboardServiceStub.Mode.OFFLINE)
	var model_off: RankingModel = _model(offline)
	model_off.open()
	assert_eq(model_off.state, RankingModel.STATE_OFFLINE, "offline: Offline at once")
	assert_eq(offline.loads.size(), 0, "with no request")
	var out: LeaderboardServiceStub = _stub(LeaderboardServiceStub.Mode.SIGNED_OUT)
	var model_out: RankingModel = _model(out)
	model_out.open()
	assert_eq(model_out.state, RankingModel.STATE_SIGNED_OUT, "signed out: Signed out")
	assert_eq(out.loads.size(), 0, "nothing loaded")
	model_out.select_board(LeaderboardService.BOARD_STARS)
	assert_eq(out.loads.size(), 0, "a tab does nothing signed out")
	# Waiting for the silent sign-in: Loading, then its answer.
	var waiting: LeaderboardServiceStub = _stub()
	var model_wait: RankingModel = _model(waiting)
	model_wait.open(true)
	assert_eq(model_wait.state, RankingModel.STATE_LOADING, "the silent sign-in has not answered: Loading")
	_now += 8.0
	model_wait.poll()
	assert_eq(model_wait.state, RankingModel.STATE_SIGNED_OUT, "no answer within the timeout: Signed out")
	model_wait.close()
	waiting.start()
	model_wait.open(true)
	assert_eq(model_wait.state, RankingModel.STATE_LOADING, "signed in by the start: Loading at once")
	assert_eq(waiting.loads.size(), 1, "and the request")
	return true


func test_formats_and_the_name_fallback() -> bool:
	assert_eq(RankingModel.format_rank(1234), "1 234", "1 234")
	assert_eq(RankingModel.format_rank(999999), "999 999", "a 6-digit rank")
	assert_eq(RankingModel.format_rank(1000000), "1M+", "above 999 999: 1M+")
	assert_eq(RankingModel.format_rank(0), "–", "no rank: a dash")
	assert_eq(RankingModel.format_value(999999999), "999 999 999", "the 9-digit value")
	assert_eq(RankingModel.format_value(0, false), "–", "no value: a dash")
	assert_eq(RankingModel.display_name({"name": "  "}), "Player", "a blank name: Player")
	assert_eq(RankingModel.display_name({}), "Player", "a missing name: Player")
	assert_eq(RankingModel.display_name({"name": "Mira"}), "Mira", "the display name")
	return true


# --- AC-47, AC-69: the sync and Sign in -----------------------------------------------------------

func test_opening_the_screen_signed_out_starts_and_loads_nothing() -> bool:
	var store: ProgressStore = _store(false, 3)
	var stub: LeaderboardServiceStub = _stub()
	var sync: LeaderboardSync = _sync(store, stub)
	sync.begin()
	sync.on_menu_opened(900)
	var model: RankingModel = sync.open_ranking()
	assert_eq(model.state, RankingModel.STATE_SIGNED_OUT, "Signed out")
	model.select_board(LeaderboardService.BOARD_STARS)
	model.select_window(LeaderboardService.WINDOW_DAY)
	model.try_again()
	await _answer()
	sync.close_ranking()
	assert_eq(stub.starts + stub.sign_ins + stub.loads.size(), 0, "0 calls to start, sign_in and load_scores")
	assert_eq(stub.shows, 0, "no system window")
	_free(sync)
	return true


func test_sign_in_saves_submits_clears_the_cache_and_loads_best_all_time() -> bool:
	var store: ProgressStore = _store(false, 5)
	var stub: LeaderboardServiceStub = _stub()
	var sync: LeaderboardSync = _sync(store, stub)
	sync.on_menu_opened(1200)
	var model: RankingModel = sync.open_ranking()
	var states: Array[bool] = []
	sync.sign_in_state_changed.connect(func() -> void: states.append(sync.sign_in_pending()))
	sync.sign_in_from_screen()
	assert_true(sync.sign_in_pending(), "pending: the button dims")
	sync.sign_in_from_screen()
	assert_eq(stub.starts, 1, "a second tap starts nothing more")
	await _answer()
	assert_true(not sync.sign_in_pending(), "done")
	assert_true(_saved().leaderboard_opted_in, "opted_in saved")
	assert_eq(_values(stub, LeaderboardService.BOARD_BEST), [1200] as Array[int], "the best submitted at once")
	assert_eq(_values(stub, LeaderboardService.BOARD_STARS), [5] as Array[int], "and the star total")
	assert_eq(stub.loads.size(), 1, "the screen loads")
	assert_true(String(stub.loads[0]["board"]) == "best" and String(stub.loads[0]["window"]) == "all", "Best score, All time")
	await _answer()
	assert_eq(model.state, RankingModel.STATE_LIST, "then the list")
	assert_eq(stub.shows, 0, "the system window never opens")
	assert_eq(states, [true, false] as Array[bool], "the button dimmed, then enabled")
	_free(sync)
	return true


func test_sign_in_offline_or_declined_saves_nothing() -> bool:
	var store: ProgressStore = _store(false, 2)
	var stub: LeaderboardServiceStub = _stub(LeaderboardServiceStub.Mode.OFFLINE)
	var sync: LeaderboardSync = _sync(store, stub)
	var messages: Array[String] = []
	sync.message_requested.connect(func(text: String) -> void: messages.append(text))
	sync.open_ranking()
	sync.sign_in_from_screen()
	assert_eq(messages, ["No connection"] as Array[String], "offline: No connection")
	assert_eq(stub.starts + stub.sign_ins, 0, "nothing starts")
	assert_true(not sync.sign_in_pending(), "the button stays enabled")
	stub.set_mode(LeaderboardServiceStub.Mode.SIGNED_OUT)
	sync.sign_in_from_screen()
	await _answer()
	await _answer()
	assert_eq(messages, ["No connection", "Not signed in"] as Array[String], "declined: Not signed in")
	assert_true(not _saved().leaderboard_opted_in, "nothing saved")
	assert_eq(stub.submissions.size(), 0, "nothing sent")
	assert_true(not sync.sign_in_pending(), "the button is enabled again")
	assert_eq(sync.ranking.state, RankingModel.STATE_SIGNED_OUT, "still Signed out")
	# Tapped again (started, declined): the platform is asked again, no nag.
	sync.sign_in_from_screen()
	await _answer()
	assert_eq(stub.sign_ins, 2, "asked again on the tap")
	_free(sync)
	return true


func test_back_during_a_pending_sign_in_saves_and_shows_nothing() -> bool:
	var store: ProgressStore = _store(false, 1)
	var stub: LeaderboardServiceStub = _stub()
	var sync: LeaderboardSync = _sync(store, stub)
	var messages: Array[String] = []
	sync.message_requested.connect(func(text: String) -> void: messages.append(text))
	sync.on_menu_opened(400)
	sync.open_ranking()
	sync.sign_in_from_screen()
	sync.close_ranking()
	await _answer()
	assert_true(_saved().leaderboard_opted_in, "the opt-in is saved")
	assert_eq(stub.submissions.size(), 2, "the two submissions are sent")
	assert_eq(stub.loads.size(), 0, "nothing loads with the screen closed")
	assert_eq(messages.size(), 0, "nothing shows")
	_free(sync)
	return true


func test_opted_in_the_screen_waits_for_the_silent_sign_in() -> bool:
	var store: ProgressStore = _store(true, 0)
	var stub: LeaderboardServiceStub = _stub()
	var sync: LeaderboardSync = _sync(store, stub)
	sync.begin()
	# The stub signs in synchronously; a real client answers later.
	var model: RankingModel = sync.open_ranking()
	assert_eq(model.state, RankingModel.STATE_LOADING, "signed in by the start: Loading")
	await _answer()
	assert_eq(model.state, RankingModel.STATE_LIST, "then the list")
	sync.close_ranking()
	_free(sync)
	# Signed out on the device: the silent start fails, the screen says Signed out.
	store = _store(true, 0)
	stub = _stub(LeaderboardServiceStub.Mode.SIGNED_OUT)
	sync = _sync(store, stub)
	sync.begin()
	model = sync.open_ranking()
	assert_eq(model.state, RankingModel.STATE_LOADING, "the silent sign-in has not answered: Loading")
	await _answer()
	assert_eq(model.state, RankingModel.STATE_SIGNED_OUT, "it answered no: Signed out")
	sync.close_ranking()
	_free(sync)
	return true


# --- AC-70, AC-72: the cache and the submission rule (D22) --------------------------------------------

func test_an_accepted_submission_clears_that_boards_cache() -> bool:
	var store: ProgressStore = _store(true, 0)
	var stub: LeaderboardServiceStub = _stub()
	var sync: LeaderboardSync = _sync(store, stub)
	sync.begin()
	await _answer()
	var model: RankingModel = sync.open_ranking()
	await _answer()
	model.select_board(LeaderboardService.BOARD_STARS)
	await _answer()
	sync.close_ranking()
	assert_true(model.has_cached("best", "all") and model.has_cached("stars", "all"), "both cached")
	GameEvents.game_started.emit("none", "motion")
	GameEvents.score_changed.emit(1200, 1200)
	GameEvents.best_saved.emit(1200)
	await _answer()
	assert_true(not model.has_cached("best", "all"), "the Best score cache is cleared")
	assert_true(model.has_cached("stars", "all"), "Total stars is kept")
	var loads: int = stub.loads.size()
	model = sync.open_ranking()
	assert_eq(stub.loads.size(), loads + 1, "the next open asks again")
	await _answer()
	assert_eq(int(model.player["value"]), 1200, "and shows the new score")
	sync.close_ranking()
	# The switch off clears everything.
	var settings: SettingsStore = SettingsStore.load_from(_settings_path)
	sync.free()
	sync = _sync(store, stub, null, settings)
	sync.ranking.set_service(stub)
	sync.open_ranking()
	await _answer()
	sync.close_ranking()
	assert_true(sync.ranking.has_cached("best", "all"), "cached")
	settings.set_leaderboard_enabled(false)
	sync.on_switch_changed()
	assert_true(not sync.ranking.has_cached("best", "all"), "the switch off clears the cache")
	_free(sync)
	return true


func test_every_final_endless_score_is_submitted_with_lb_submit_every_game() -> bool:
	var store: ProgressStore = _store(true, 0)
	var stub: LeaderboardServiceStub = _stub()
	var sync: LeaderboardSync = _sync(store, stub)
	sync.begin()
	await _answer()
	var best: int = 0
	for score: int in [500, 900, 700]:
		best = await _play(score, best, 10.0)
	assert_eq(_values(stub, LeaderboardService.BOARD_BEST), [500, 900, 700] as Array[int], "500, 900 and 700 sent")
	assert_eq(_saved().submitted_value(LeaderboardService.BOARD_BEST), 900, "submitted_best keeps the highest")
	# A second moment of the same game (leaving Game Over after the background) sends nothing more.
	_now += 10.0
	GameEvents.best_saved.emit(best)
	await _answer()
	assert_eq(stub.submissions.size(), 3, "one game, one submission")
	best = await _play(0, best, 10.0)
	assert_eq(stub.submissions.size(), 3, "a game of 0 sends nothing")
	# Within the cooldown the score waits, then goes.
	best = await _play(300, best, 10.0)
	GameEvents.game_started.emit("none", "motion")
	GameEvents.score_changed.emit(250, best)
	_now += 1.0
	GameEvents.best_saved.emit(best)
	assert_true(sync.is_waiting(), "waits for the cooldown")
	_now += 5.0
	sync.poll()
	assert_eq(_values(stub, LeaderboardService.BOARD_BEST), [500, 900, 700, 300, 250] as Array[int], "sent after the cooldown")
	await _answer()
	# A failed per-game score is not queued.
	stub.set_mode(LeaderboardServiceStub.Mode.ERROR)
	best = await _play(400, best, 10.0)
	stub.set_mode(LeaderboardServiceStub.Mode.SIGNED_IN)
	_now += 10.0
	sync.on_menu_opened(best)
	await _answer()
	assert_eq(_values(stub, LeaderboardService.BOARD_BEST), [500, 900, 700, 300, 250, 400] as Array[int], "the failed 400 is not sent again")
	_free(sync)
	# With lb_submit_every_game = 0: records only (the 5.2 rule).
	var balance: Balance = Balance.load_default()
	balance.values["lb_submit_every_game"] = 0
	store = _store(true, 0)
	stub = _stub()
	sync = _sync(store, stub, balance)
	sync.begin()
	await _answer()
	best = 0
	for score: int in [500, 900, 700]:
		best = await _play(score, best, 10.0)
	assert_eq(_values(stub, LeaderboardService.BOARD_BEST), [500, 900] as Array[int], "only the records")
	_free(sync)
	return true


## One endless game ending at `score` (the game's events), `wait` s after the
## last; returns the new best.
func _play(score: int, best: int, wait: float) -> int:
	GameEvents.game_started.emit("none", "motion")
	GameEvents.score_changed.emit(0, best)
	var new_best: int = maxi(best, score)
	GameEvents.score_changed.emit(score, new_best)
	_now += wait
	GameEvents.best_saved.emit(new_best)
	await _answer()
	return new_best


func test_not_opted_in_no_game_score_is_sent() -> bool:
	var store: ProgressStore = _store(false, 0)
	var stub: LeaderboardServiceStub = _stub()
	var sync: LeaderboardSync = _sync(store, stub)
	GameEvents.game_started.emit("none", "motion")
	GameEvents.score_changed.emit(800, 800)
	GameEvents.best_saved.emit(800)
	await _answer()
	assert_eq(stub.starts + stub.submissions.size(), 0, "nothing starts, nothing is sent")
	_free(sync)
	return true


# --- AC-66: names are never saved or logged -------------------------------------------------------

func test_no_ranking_script_saves_or_logs_a_name() -> bool:
	var paths: Array[String] = ["res://scripts/common/ranking_model.gd", "res://scripts/common/leaderboard_sync.gd"]
	paths.append_array(_files("res://scripts/ui/ranking", [".gd"]))
	for path: String in paths:
		var text: String = FileAccess.get_file_as_string(path)
		for word: String in ["FileAccess", "ConfigFile", "print(", "push_warning(", "PlaytestLog", "store_string", "HTTPRequest"]:
			assert_true(not text.contains(word), "%s: no %s" % [path.get_file(), word])
	var sync_text: String = FileAccess.get_file_as_string("res://scripts/common/leaderboard_sync.gd")
	assert_true(not sync_text.contains("[\"name\"]") and not sync_text.contains("\"name\""), "the sync never reads a name")
	return true
