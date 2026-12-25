extends TestCase
## M4 leaderboard core (m4-design.md 5.2, 5.3, 5.6, 5.8.8; AC-47, AC-51 to AC-55,
## AC-69 and the stub half of AC-58; SOU-181, SOU-199): the factory, the debug
## stub and its account modes, the none service, the sync's start, Sign in (the
## Ranking screen's button) and submission rules (opt-in, the
## minimum, above `submitted_*`, the cooldown, the retry moments, the switch),
## and the two `GameEvents` signals the game now emits (`best_saved` with the
## revive rule of AC-51, `level_won`). Every save and log is a per-process test
## file; the stub never opens its panel here (`open_panel` false).

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const DAY: String = "2026-12-07"
const MAX_FRAMES: int = 600

var _progress_path: String = TestCase.unique_user_path("test_leaderboard_progress.cfg")
var _settings_path: String = TestCase.unique_user_path("test_leaderboard_settings.cfg")
var _log_path: String = TestCase.unique_user_path("test_leaderboard_log.csv")
var _best_path: String = TestCase.unique_user_path("test_leaderboard_best.cfg")
var _now: float = 1000.0
var _real_economy: Economy = null
var _ad_stub: AdServiceDebugStub = null


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	for path: String in [_settings_path, _log_path, _best_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## A saved progress on the test file; `stars` earned in total over the first levels.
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


## A sync in the tree on `store`, `stub` and a settings store, with a test clock.
func _sync(store: ProgressStore, stub: LeaderboardService, settings: SettingsStore = null) -> LeaderboardSync:
	_now = 1000.0
	var sync: LeaderboardSync = LeaderboardSync.new()
	sync.service_override = stub
	sync.clock = func() -> float: return _now
	if settings == null:
		settings = SettingsStore.load_from(_settings_path)
	sync.setup(settings, func() -> ProgressStore: return store)
	tree().root.add_child(sync)
	return sync


func _free(sync: LeaderboardSync) -> void:
	if is_instance_valid(sync):
		if sync.get_parent() != null:
			sync.get_parent().remove_child(sync)
		sync.free()
	_remove_files()


## The stub answers one frame later.
func _answer() -> void:
	await tree().process_frame
	await tree().process_frame


func _values(stub: LeaderboardServiceStub, board: String) -> Array[int]:
	var out: Array[int] = []
	for entry: Dictionary in stub.submissions:
		if str(entry["board"]) == board:
			out.append(int(entry["value"]))
	return out


# --- AC-58: the factory, the stub and the none service ----------------------------

func test_the_factory_gives_the_stub_only_in_a_debug_build_and_none_otherwise() -> bool:
	var debug_service: LeaderboardService = LeaderboardService.create(true, false)
	assert_eq(debug_service.kind(), LeaderboardService.KIND_STUB, "debug without the plugin: the stub")
	assert_true(debug_service is LeaderboardServiceStub, "it is LeaderboardServiceStub")
	assert_true(debug_service.is_available(), "the stub is available, so the button can be tested")
	var release: LeaderboardService = LeaderboardService.create(false, false)
	assert_eq(release.kind(), LeaderboardService.KIND_NONE, "release without the plugin: none")
	assert_true(release is LeaderboardServiceNone, "it is LeaderboardServiceNone")
	assert_true(not release.is_available(), "never available: no button")
	# No Play Games adapter before M4-C3: a release build with the plugin is none too,
	# and never the stub's fake "signed in".
	var release_plugin: LeaderboardService = LeaderboardService.create(false, true)
	assert_true(not (release_plugin is LeaderboardServiceStub), "release with the plugin never gets the stub")
	assert_true(not release_plugin.is_available(), "and shows nothing until M4-C3 adds the adapter")
	assert_eq(LeaderboardService.create().kind(), LeaderboardService.KIND_STUB if OS.is_debug_build() else LeaderboardService.KIND_NONE, "this build's own factory result")
	return true


func test_the_none_service_does_nothing_and_never_emits() -> bool:
	var none: LeaderboardService = LeaderboardServiceNone.new()
	var heard: Array[String] = []
	none.sign_in_finished.connect(func(_ok: bool) -> void: heard.append("sign_in"))
	none.submit_finished.connect(func(_b: String, _v: int, _ok: bool) -> void: heard.append("submit"))
	none.start()
	none.sign_in()
	none.submit(LeaderboardService.BOARD_BEST, 900)
	none.show_leaderboards()
	await _answer()
	assert_eq(heard.size(), 0, "no signal ever")
	assert_true(not none.is_signed_in(), "never signed in")
	assert_true(not none.is_window_open(), "no window")
	return true


## AC-55: the stub keeps everything in memory; its four modes.
func test_the_stub_modes_and_it_never_submits_anywhere_real() -> bool:
	var stub: LeaderboardServiceStub = _stub()
	var answers: Array[bool] = []
	stub.sign_in_finished.connect(func(ok: bool) -> void: answers.append(ok))
	assert_true(not stub.is_signed_in(), "not signed in before start (lazy start)")
	stub.start()
	assert_true(stub.is_signed_in(), "Signed in: the start signs in silently")
	stub.submit(LeaderboardService.BOARD_BEST, 1200)
	assert_eq(stub.accepted_value(LeaderboardService.BOARD_BEST), 1200, "kept in memory")
	stub.set_mode(LeaderboardServiceStub.Mode.SIGNED_OUT)
	assert_true(not stub.is_signed_in(), "Signed out ends the session")
	stub.sign_in()
	stub.set_mode(LeaderboardServiceStub.Mode.OFFLINE)
	assert_true(not stub.has_connection(), "Offline: no connection")
	stub.sign_in()
	stub.set_mode(LeaderboardServiceStub.Mode.ERROR)
	stub.sign_in()
	stub.submit(LeaderboardService.BOARD_BEST, 1500)
	await _answer()
	assert_eq(answers, [true, false, false, false] as Array[bool], "start signs in; Signed out, Offline and Error fail the sign-in")
	assert_eq(stub.accepted_value(LeaderboardService.BOARD_BEST), 1200, "Error accepts nothing")
	assert_eq(stub.submissions.size(), 2, "every call is recorded")
	# Nothing in the stub, the sync or the none service reaches a network.
	for path: String in ["res://scripts/common/leaderboard_service_stub.gd", "res://scripts/common/leaderboard_sync.gd", "res://scripts/common/leaderboard_service_none.gd"]:
		var text: String = FileAccess.get_file_as_string(path)
		for word: String in ["HTTPRequest", "HTTPClient", "StreamPeer", "PacketPeer", "Engine.get_singleton", "JavaClassWrapper"]:
			assert_true(not text.contains(word), "%s uses no %s" % [path.get_file(), word])
	return true


## AC-55 / AC-58: only the sync and the services call the service's methods.
func test_only_the_sync_calls_the_leaderboard_service() -> bool:
	var allowed: Array[String] = ["leaderboard_service.gd", "leaderboard_service_stub.gd", "leaderboard_service_none.gd", "leaderboard_sync.gd"]
	var found: Array[String] = []
	for path: String in _scripts("res://scripts"):
		if allowed.has(path.get_file()):
			continue
		var text: String = FileAccess.get_file_as_string(path)
		for call: String in [".sign_in(", ".submit(", ".show_leaderboards("]:
			if text.contains(call) and text.contains("Leaderboard"):
				found.append("%s %s" % [path, call])
	assert_eq(found, [] as Array[String], "no screen or game script calls sign_in, submit or show_leaderboards")
	return true


func _scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	for file_name: String in DirAccess.get_files_at(dir):
		if file_name.ends_with(".gd"):
			out.append(dir.path_join(file_name))
	for sub: String in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(sub)))
	return out


# --- AC-47: nothing before the first tap ----------------------------------------------

func test_nothing_starts_or_submits_before_the_first_tap_while_not_opted_in() -> bool:
	var store: ProgressStore = _store(false, 6)
	var stub: LeaderboardServiceStub = _stub()
	var sync: LeaderboardSync = _sync(store, stub)
	var messages: Array[String] = []
	sync.message_requested.connect(func(text: String) -> void: messages.append(text))
	sync.begin()
	sync.on_menu_opened(4200)
	GameEvents.best_saved.emit(5000)
	GameEvents.level_won.emit("1-1", 7, 7)
	_now += 60.0
	sync.poll()
	await _answer()
	assert_eq(stub.starts, 0, "start() was not called")
	assert_eq(stub.sign_ins, 0, "no sign-in")
	assert_eq(stub.submissions.size(), 0, "nothing submitted")
	assert_eq(messages.size(), 0, "no message")
	assert_true(sync.button_visible(), "the button is there to tap")
	_free(sync)
	return true


# --- AC-69 (was AC-49, AC-50): Sign in on the Ranking screen ------------------------------

func test_sign_in_when_not_signed_in_signs_in_saves_and_submits_both() -> bool:
	var store: ProgressStore = _store(false, 5)
	var stub: LeaderboardServiceStub = _stub()
	var sync: LeaderboardSync = _sync(store, stub)
	sync.on_menu_opened(1200)
	sync.sign_in_from_screen()
	await _answer()
	assert_eq(stub.starts, 1, "the first Sign in starts the service")
	assert_true(_saved().leaderboard_opted_in, "opted_in is saved")
	assert_eq(_values(stub, LeaderboardService.BOARD_BEST), [1200] as Array[int], "the best is submitted")
	assert_eq(_values(stub, LeaderboardService.BOARD_STARS), [5] as Array[int], "the star total is submitted at once (no cooldown at sign-in)")
	assert_eq(stub.shows, 0, "the system window never opens")
	await _answer()
	assert_eq(_saved().submitted_value(LeaderboardService.BOARD_BEST), 1200, "submitted_best saved on the success callback")
	assert_eq(_saved().submitted_value(LeaderboardService.BOARD_STARS), 5, "submitted_stars saved on the success callback")
	_free(sync)
	# With 0 best and 0 stars: signed in, nothing submitted.
	store = _store(false, 0)
	stub = _stub()
	sync = _sync(store, stub)
	sync.on_menu_opened(0)
	sync.sign_in_from_screen()
	await _answer()
	assert_true(_saved().leaderboard_opted_in, "opted in")
	assert_eq(stub.submissions.size(), 0, "0 is not submitted")
	assert_eq(stub.shows, 0, "no system window")
	_free(sync)
	return true


func test_a_declined_or_failed_sign_in_shows_not_signed_in_and_saves_nothing() -> bool:
	for mode: LeaderboardServiceStub.Mode in [LeaderboardServiceStub.Mode.SIGNED_OUT, LeaderboardServiceStub.Mode.ERROR]:
		var tag: String = LeaderboardServiceStub.MODE_LABELS[mode]
		var store: ProgressStore = _store(false, 3)
		var stub: LeaderboardServiceStub = _stub(mode)
		var sync: LeaderboardSync = _sync(store, stub)
		var messages: Array[String] = []
		sync.message_requested.connect(func(text: String) -> void: messages.append(text))
		sync.on_menu_opened(800)
		sync.sign_in_from_screen()
		await _answer()
		await _answer()
		assert_eq(messages, ["Not signed in"] as Array[String], "%s: the toast Not signed in" % tag)
		assert_true(not store.leaderboard_opted_in and not _saved().leaderboard_opted_in, "%s: nothing saved" % tag)
		assert_eq(stub.submissions.size(), 0, "%s: nothing submitted" % tag)
		assert_eq(stub.shows, 0, "%s: no boards" % tag)
		assert_true(sync.button_visible(), "%s: the button stays as it was" % tag)
		assert_true(not sync.sign_in_pending(), "%s: Sign in is enabled again" % tag)
		_free(sync)
	return true


func test_signed_in_the_screen_loads_and_offline_sign_in_shows_no_connection() -> bool:
	var store: ProgressStore = _store(true, 0)
	var stub: LeaderboardServiceStub = _stub()
	var sync: LeaderboardSync = _sync(store, stub)
	var messages: Array[String] = []
	sync.message_requested.connect(func(text: String) -> void: messages.append(text))
	sync.begin()
	await _answer()
	sync.open_ranking()
	assert_eq(stub.loads.size(), 1, "signed in: the screen loads its list")
	assert_eq(stub.shows, 0, "no system window")
	assert_eq(stub.sign_ins, 0, "no sign-in prompt")
	sync.close_ranking()
	_free(sync)
	# Offline before ever signing in: the toast, no start.
	store = _store(false, 0)
	stub = _stub(LeaderboardServiceStub.Mode.OFFLINE)
	sync = _sync(store, stub)
	messages.clear()
	sync.message_requested.connect(func(text: String) -> void: messages.append(text))
	sync.sign_in_from_screen()
	assert_eq(messages, ["No connection"] as Array[String], "offline Sign in: No connection")
	assert_eq(stub.starts + stub.sign_ins, 0, "no sign-in started")
	_free(sync)
	return true


# --- AC-51, AC-52, AC-53: submissions ----------------------------------------------

func test_only_a_value_above_the_accepted_one_and_at_least_one_is_sent() -> bool:
	var store: ProgressStore = _store(true, 0)
	var stub: LeaderboardServiceStub = _stub()
	var sync: LeaderboardSync = _sync(store, stub)
	sync.begin()
	await _answer()
	GameEvents.best_saved.emit(0)
	assert_eq(stub.submissions.size(), 0, "0 is below lb_min_submit_score")
	GameEvents.best_saved.emit(500)
	assert_eq(_values(stub, LeaderboardService.BOARD_BEST), [500] as Array[int], "500 is sent")
	await _answer()
	assert_eq(_saved().submitted_value(LeaderboardService.BOARD_BEST), 500, "accepted: submitted_best 500 saved")
	_now += 10.0
	GameEvents.best_saved.emit(500)
	GameEvents.best_saved.emit(400)
	assert_eq(stub.submissions.size(), 1, "the same or a lower value sends nothing")
	# AC-52: a local best below the board's (a deleted save; SOU-272 removed Reset best
	# score) never lowers the board.
	sync.on_menu_opened(0)
	GameEvents.best_saved.emit(300)
	assert_eq(stub.submissions.size(), 1, "after a reset a best below submitted_best sends nothing")
	GameEvents.best_saved.emit(650)
	assert_eq(_values(stub, LeaderboardService.BOARD_BEST), [500, 650] as Array[int], "a best above it is sent")
	_free(sync)
	return true


func test_the_star_total_is_sent_only_when_a_level_win_earned_stars() -> bool:
	var store: ProgressStore = _store(true, 2)
	var stub: LeaderboardServiceStub = _stub()
	var sync: LeaderboardSync = _sync(store, stub)
	store.set_submitted_value(LeaderboardService.BOARD_STARS, 2)
	store.save()
	sync.begin()
	await _answer()
	assert_eq(stub.submissions.size(), 0, "nothing above the accepted value at the start")
	# A replay that earns nothing, and the daily challenge (no stars): nothing.
	GameEvents.level_won.emit("1-1", ProgressStore.STAR_CLEAR, 0)
	assert_eq(stub.submissions.size(), 0, "a win with no new stars sends nothing")
	store.level_stars["4-2"] = ProgressStore.STAR_CLEAR
	GameEvents.level_won.emit("4-2", ProgressStore.STAR_CLEAR, ProgressStore.STAR_CLEAR)
	assert_eq(_values(stub, LeaderboardService.BOARD_STARS), [3] as Array[int], "the total that rose is sent")
	assert_eq(_values(stub, LeaderboardService.BOARD_BEST), [] as Array[int], "no best (it is 0)")
	_free(sync)
	return true


func test_a_second_submission_within_the_cooldown_waits() -> bool:
	var store: ProgressStore = _store(true, 0)
	var stub: LeaderboardServiceStub = _stub()
	var sync: LeaderboardSync = _sync(store, stub)
	var cooldown: float = Balance.load_default().get_float("lb_submit_cooldown_s")
	assert_eq(cooldown, 5.0, "lb_submit_cooldown_s is read from balance.json")
	sync.begin()
	await _answer()
	GameEvents.best_saved.emit(900)
	await _answer()
	_now += 1.0
	# A Game Over followed at once by a level win does not hammer the service.
	store.level_stars["1-1"] = 7
	GameEvents.level_won.emit("1-1", 7, 7)
	assert_eq(stub.submissions.size(), 1, "the second waits")
	assert_true(sync.is_waiting(), "it waits for the cooldown")
	_now += cooldown - 1.5
	sync.poll()
	assert_eq(stub.submissions.size(), 1, "still waiting before 5 s")
	_now += 1.0
	sync.poll()
	assert_eq(_values(stub, LeaderboardService.BOARD_STARS), [3] as Array[int], "sent when the cooldown is over")
	assert_true(not sync.is_waiting(), "nothing waits any more")
	_free(sync)
	return true


func test_a_failed_offline_or_signed_out_submission_is_retried_at_the_next_moment_only() -> bool:
	var store: ProgressStore = _store(true, 0)
	var stub: LeaderboardServiceStub = _stub()
	var sync: LeaderboardSync = _sync(store, stub)
	var messages: Array[String] = []
	sync.message_requested.connect(func(text: String) -> void: messages.append(text))
	sync.begin()
	await _answer()
	for mode: LeaderboardServiceStub.Mode in [LeaderboardServiceStub.Mode.ERROR, LeaderboardServiceStub.Mode.OFFLINE]:
		stub.set_mode(mode)
		_now += 10.0
		GameEvents.best_saved.emit(700)
		await _answer()
		assert_eq(_saved().submitted_value(LeaderboardService.BOARD_BEST), 0, "%s: submitted_best is not written" % LeaderboardServiceStub.MODE_LABELS[mode])
	assert_eq(_values(stub, LeaderboardService.BOARD_BEST), [700, 700] as Array[int], "each failed once")
	# Back online: no timer, no retry loop.
	stub.set_mode(LeaderboardServiceStub.Mode.SIGNED_IN)
	_now += 60.0
	sync.poll()
	await _answer()
	assert_eq(stub.submissions.size(), 2, "nothing is sent by itself")
	# The next menu open retries.
	sync.on_menu_opened(700)
	assert_eq(_values(stub, LeaderboardService.BOARD_BEST), [700, 700, 700] as Array[int], "the menu open sends it")
	await _answer()
	assert_eq(_saved().submitted_value(LeaderboardService.BOARD_BEST), 700, "written on the success callback")
	stub.set_mode(LeaderboardServiceStub.Mode.SIGNED_OUT)
	_now += 10.0
	GameEvents.best_saved.emit(800)
	sync.on_menu_opened(800)
	assert_eq(stub.submissions.size(), 3, "signed out: nothing is sent")
	assert_eq(messages.size(), 0, "never a message")
	_free(sync)
	# The next app start retries too (the silent sign-in of the start).
	store = _store(true, 0)
	store.set_submitted_value(LeaderboardService.BOARD_BEST, 100)
	store.save()
	stub = _stub()
	sync = _sync(store, stub)
	sync.on_menu_opened(900)
	await _answer()
	assert_eq(_values(stub, LeaderboardService.BOARD_BEST), [900] as Array[int], "app start and menu open: the local best above submitted_best is sent")
	assert_eq(stub.sign_ins, 0, "with opted_in no prompt")
	_free(sync)
	return true


# --- AC-54: the switch -------------------------------------------------------------------

func test_the_switch_off_starts_nothing_sends_nothing_and_hides_the_button() -> bool:
	var store: ProgressStore = _store(true, 4)
	var stub: LeaderboardServiceStub = _stub()
	var settings: SettingsStore = SettingsStore.load_from(_settings_path)
	settings.set_leaderboard_enabled(false)
	var sync: LeaderboardSync = _sync(store, stub, settings)
	sync.begin()
	sync.on_menu_opened(3000)
	GameEvents.best_saved.emit(3000)
	sync.sign_in_from_screen()
	await _answer()
	assert_true(not sync.button_visible(), "no button")
	assert_eq(stub.starts, 0, "no start")
	assert_eq(stub.submissions.size(), 0, "no submission")
	assert_eq(stub.shows + stub.sign_ins, 0, "Sign in does nothing")
	settings.set_leaderboard_enabled(true)
	sync.on_switch_changed()
	await _answer()
	assert_true(sync.button_visible(), "on again: the button returns")
	assert_eq(stub.starts, 1, "the service starts silently")
	assert_eq(stub.sign_ins, 0, "with opted_in true no prompt")
	assert_eq(_values(stub, LeaderboardService.BOARD_BEST), [3000] as Array[int], "the waiting best is sent")
	assert_eq(_values(stub, LeaderboardService.BOARD_STARS), [4] as Array[int], "and the stars")
	_free(sync)
	return true


func test_the_switch_is_saved_in_settings_cfg_and_not_in_progress_cfg() -> bool:
	_remove_files()
	var settings: SettingsStore = SettingsStore.load_from(_settings_path)
	assert_true(settings.leaderboard_enabled, "default on")
	settings.set_leaderboard_enabled(false)
	settings.save()
	assert_true(not SettingsStore.load_from(_settings_path).leaderboard_enabled, "off survives a reload")
	var config: ConfigFile = ConfigFile.new()
	config.load(_settings_path)
	assert_eq(config.get_value(SettingsStore.SECTION, "leaderboard_enabled", true), false, "saved as leaderboard_enabled")
	var store: ProgressStore = _store(false)
	store.save()
	var progress: ConfigFile = ConfigFile.new()
	progress.load(_progress_path)
	for section: String in progress.get_sections():
		assert_true(not progress.has_section_key(section, "leaderboard_enabled"), "not in progress.cfg [%s]" % section)
	_remove_files()
	return true


# --- AC-51: the game's events ----------------------------------------------------------

func _boot(mode: AdServiceDebugStub.Mode) -> Node2D:
	_remove_files()
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
	store.starter_granted = true
	for kind: String in ProgressStore.POWER_UPS:
		store.power_ups[kind] = 0
	store.unlock_all_levels()
	store.save()
	var economy: Economy = Economy.new(store, balance)
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_ad_stub = AdServiceDebugStub.new()
	_ad_stub.set_mode(mode)
	AdService.set_shared(_ad_stub)
	var offers: AdOffers = AdOffers.new(_ad_stub, economy, balance)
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
	_remove_files()


func _wait_until(condition: Callable, limit: int = MAX_FRAMES) -> int:
	var frames: int = 0
	while frames < limit and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


func _start_endless(game: Node2D) -> void:
	game.prepare_game()
	game.begin_play()
	await _wait_until(func() -> bool: return game._held != null)


func _lose(game: Node2D) -> void:
	game._start_game_over()
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)


func test_best_saved_at_game_over_at_once_without_a_row_and_on_leaving_with_one() -> bool:
	var saved: Array[int] = []
	var listen: Callable = func(best: int) -> void: saved.append(best)
	GameEvents.best_saved.connect(listen)
	# No Revive row possible (no ad): at once.
	var game: Node2D = await _boot(AdServiceDebugStub.Mode.UNAVAILABLE)
	await _start_endless(game)
	game.score.add(1200)
	await step_physics(5)
	assert_eq(saved.size(), 0, "a score change or a merge sends nothing")
	await _lose(game)
	assert_eq(saved, [1200] as Array[int], "no row: best_saved at Game Over")
	game.restart()
	assert_eq(saved.size(), 1, "leaving adds nothing")
	await _wait_until(func() -> bool: return game._held != null)
	# A Revive row possible: when the player leaves the screen (Play again).
	_ad_stub.set_mode(AdServiceDebugStub.Mode.AVAILABLE)
	game.score.add(1500)
	await _lose(game)
	assert_eq(saved.size(), 1, "a row is drawn: nothing yet")
	game.restart()
	assert_eq(saved, [1200, 1500] as Array[int], "Play again: best_saved")
	await _wait_until(func() -> bool: return game._held != null)
	# Home leaves too, and the late window ending with nothing drawn too.
	await _lose(game)
	game.abandon_game()
	assert_eq(saved.size(), 3, "Home: best_saved")
	game.prepare_game()
	game.begin_play()
	await _wait_until(func() -> bool: return game._held != null)
	await _lose(game)
	Revive.settle(false)
	assert_eq(saved.size(), 4, "no row drawn after all: best_saved")
	game.restart()
	assert_eq(saved.size(), 4, "and not again when leaving")
	await _shut_down(game)
	GameEvents.best_saved.disconnect(listen)
	return true


func test_a_revived_game_sends_its_best_only_at_its_final_end() -> bool:
	var saved: Array[int] = []
	var listen: Callable = func(best: int) -> void: saved.append(best)
	GameEvents.best_saved.connect(listen)
	var game: Node2D = await _boot(AdServiceDebugStub.Mode.AVAILABLE)
	await _start_endless(game)
	game.score.add(1200)
	await _lose(game)
	assert_eq(saved.size(), 0, "Revive row: nothing at the first Game Over")
	assert_true(Revive.grant(AdService.PLACEMENT_REVIVE), "the revive is taken")
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING)
	# The app going to the background during the rescued game: not yet.
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_eq(saved.size(), 0, "a rescued game sends nothing before its final end")
	tree().paused = false
	game._set_paused(false)
	game.score.add(400)
	await _lose(game)
	assert_eq(saved, [1600] as Array[int], "the final end (no second row: 1 per game) sends 1,600")
	game.restart()
	assert_eq(saved.size(), 1, "once")
	await _shut_down(game)
	GameEvents.best_saved.disconnect(listen)
	return true


func test_best_saved_on_an_abandoned_game_and_on_the_background() -> bool:
	var saved: Array[int] = []
	var listen: Callable = func(best: int) -> void: saved.append(best)
	GameEvents.best_saved.connect(listen)
	var game: Node2D = await _boot(AdServiceDebugStub.Mode.UNAVAILABLE)
	await _start_endless(game)
	game.score.add(300)
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_eq(saved, [300] as Array[int], "the background sends the best")
	tree().paused = false
	game._set_paused(false)
	game.score.add(200)
	game.restart()
	assert_eq(saved, [300, 500] as Array[int], "Restart abandons the game: sent")
	await _wait_until(func() -> bool: return game._held != null)
	game.score.add(700)
	game.abandon_game()
	assert_eq(saved, [300, 500, 700] as Array[int], "Home from Pause: sent")
	# A level never touches the endless best.
	assert_true(game.prepare_level("1-2"), "1-2 starts")
	game.begin_play()
	await _wait_until(func() -> bool: return game._held != null)
	game.score.add(50)
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	tree().paused = false
	game._set_paused(false)
	game.abandon_game()
	assert_eq(saved.size(), 3, "a level score sends nothing")
	await _shut_down(game)
	GameEvents.best_saved.disconnect(listen)
	return true


func test_level_won_is_emitted_with_the_new_stars() -> bool:
	var won: Array[Array] = []
	var listen: Callable = func(id: String, stars: int, new_stars: int) -> void: won.append([id, stars, new_stars])
	GameEvents.level_won.connect(listen)
	var game: Node2D = await _boot(AdServiceDebugStub.Mode.UNAVAILABLE)
	for attempt: int in 2:
		assert_true(game.prepare_level("1-2"), "1-2 starts")
		game.begin_play()
		await _wait_until(func() -> bool: return game._held != null)
		game.score.add(200)
		await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER, 900)
		game.abandon_game()
	assert_eq(won.size(), 2, "one GameEvents.level_won per win")
	if won.size() == 2:
		assert_eq(str(won[0][0]), "1-2", "the level id")
		assert_true(int(won[0][2]) != 0, "the first win earns stars")
		assert_eq(int(won[1][2]) & int(won[0][2]), 0, "a replay never earns the same stars again")
	await _shut_down(game)
	GameEvents.level_won.disconnect(listen)
	return true
