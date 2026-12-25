extends TestCase
## The M2 wiring (m2-design.md 2.3, 4.3, 4.4, 8.6, 10.2, 10.3 and 12; AC-1 to
## AC-3, AC-5, AC-7, AC-25, AC-26, AC-29, AC-30, AC-32, AC-45, AC-47, AC-54;
## SOU-151): a lost or abandoned game pays its coins once, a game the system
## ends pays none, Game Over counts the coins up with the `coin` cue and a tap
## skips it, a first creature size unlocks its Ocean Book entry with the toast
## and `book_unlock` (which wait for the whale chord and give way to the hint
## pill), specials never unlock, the log has the ten M2 columns, the developer
## buttons work in debug builds only, and the start inventory is given once.
## Every save, best score, log and settings file is a per-process test file;
## every wait is bounded.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const SETTINGS_SCENE: String = "res://scenes/ui/settings/settings.tscn"
const MAX_FRAMES: int = 400

var _progress_path: String = "user://test_m2_wiring_progress_%d.cfg" % OS.get_process_id()
var _log_path: String = "user://test_m2_wiring_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_m2_wiring_best_%d.cfg" % OS.get_process_id()
var _settings_path: String = "user://test_m2_wiring_settings_%d.cfg" % OS.get_process_id()
var _inventory_path: String = "user://test_m2_wiring_inventory_%d.cfg" % OS.get_process_id()
## The shared power-ups' own economy, put back after each game test.
var _real_economy: Economy = null


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for base: String in [_progress_path, _inventory_path]:
		for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(base + suffix))
	for path: String in [_log_path, _best_path, _settings_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _ticks(seconds: float) -> int:
	return int(ceil(seconds * physics_hz()))


func _wait_until(condition: Callable, limit: int = MAX_FRAMES) -> int:
	var frames: int = 0
	while frames < limit and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


## An economy on the test file: 0 coins, the starter given, and every book
## entry already unlocked and seen when `unlock_all` (so no book coin mixes
## into a coin check).
func _economy(unlock_all: bool) -> Economy:
	_remove_files()
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
	store.starter_granted = true
	if unlock_all:
		for index: int in store.size_count():
			store.book_dates[index] = "2026-12-01"
			store.book_seen[index] = true
	store.save()
	return Economy.new(store, balance)


## The test file as a fresh read from disk.
func _saved() -> ProgressStore:
	return ProgressStore.load_from(Balance.load_default(), _progress_path)


## The game scene on its own, in play, on `economy` and test files.
func _boot(economy: Economy) -> Node2D:
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	tree().root.add_child(game)
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	_real_economy = game.power_ups.economy
	game.power_ups.economy = economy
	game._start_game()
	await step_physics(2)
	game.sound.reset_counts()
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
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


## The main scene as the app launches it, on `economy` and test files, on the
## menu once its entry has finished.
func _boot_main(economy: Economy) -> Node:
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	await tree().process_frame
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	main.quits_app = false
	tree().root.add_child(main)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	_real_economy = game.power_ups.economy
	game.power_ups.economy = economy
	ui.set_economy(economy)
	ui.show_menu(game.best_score(), false)
	await _wait_until(func() -> bool: return ui.menu_accepts_input() and not main.transitioning())
	return main


func _shut_down_main(main: Node) -> void:
	await step_physics(2)
	tree().paused = false
	var game: Node2D = main.get_node("Game") as Node2D
	tree().root.remove_child(main)
	game.power_ups.new_game()
	game.power_ups.economy = _real_economy
	main.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


## A creature or special of `code` resting on the floor at pool x `x_units`.
func _on_floor(game: Node2D, code: int, x_units: float) -> Piece:
	var radius: float = SpecialPieces.radius_units(code, game.balance) if SpecialPieces.is_special(code) else game.balance.radius_units(code)
	var at: Vector2 = Vector2(game.layout.units_to_x(x_units), game.layout.height_to_y(radius))
	return game._create_pool_piece(code, at, Vector2.ZERO)


## Merges two pieces of `size - 1` placed far apart into `size` (the game's
## own merge path), then empties the pool so nothing merges on its own.
func _merge_into(game: Node2D, size: int) -> void:
	var a: Piece = _on_floor(game, size - 1, 15.0)
	var b: Piece = _on_floor(game, size - 1, 85.0)
	game._complete_merge(a, b, size)
	_clear_pool(game)


func _clear_pool(game: Node2D) -> void:
	for piece: Piece in game._pool_pieces():
		game._remove_piece(piece)


## The fields of game line `index` (1 = the first game) of the test log.
func _log_fields(game: Node2D, index: int) -> PackedStringArray:
	var lines: PackedStringArray = (game.playtest_log as PlaytestLog).read_lines()
	if lines.size() <= index:
		return PackedStringArray()
	return lines[index].split(",")


func _field(fields: PackedStringArray, column: String) -> String:
	var at: int = PlaytestLog.COLUMNS.find(column)
	return fields[at] if at >= 0 and at < fields.size() else "<missing>"


## Silent mono 16-bit stream of `seconds`.
static func _wav(seconds: float) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 44100
	wav.stereo = false
	var data: PackedByteArray = PackedByteArray()
	data.resize(int(seconds * 44100.0) * 2)
	wav.data = data
	return wav


## A settings store on the test file with Sound on.
func _sound_store() -> SettingsStore:
	var store: SettingsStore = SettingsStore.new()
	store.path = _settings_path
	store.sound = true
	store.music = false
	return store


## An audio director with short test streams (the whale chord `whale_s` long).
func _director(store: SettingsStore, whale_s: float) -> AudioDirector:
	var streams: Dictionary = {"music": _wav(1.0)}
	for cue: String in AudioDirector.CUES:
		streams[cue] = _wav(0.3)
	streams[AudioDirector.CUE_WHALE] = _wav(whale_s)
	var director: AudioDirector = AudioDirector.new()
	director.setup(store, streams)
	tree().root.add_child(director)
	for _frame: int in AudioDirector.MUSIC_START_FRAMES + 1:
		await tree().process_frame
	return director


func _free_director(director: AudioDirector) -> void:
	tree().root.remove_child(director)
	director.free()
	var shared: SettingsStore = SettingsStore.shared()
	AudioServer.set_bus_mute(AudioServer.get_bus_index(AudioDirector.BUS_SFX), not shared.sound)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(AudioDirector.BUS_MUSIC), not shared.music)


# --- Coins (2.3, AC-1 to AC-3) -------------------------------------------------

func test_a_lost_game_pays_its_coins_once_at_the_start_of_the_sink() -> bool:
	var economy: Economy = _economy(true)
	var game: Node2D = await _boot(economy)
	game.score.add(1200)
	game.score.record_size(7)
	var expected: int = economy.coins_for_game(1200, 7, 0)
	assert_eq(expected, 38, "AC-1: score 1200, largest 7, no clear gives 38 with the shipped data")
	game._start_game_over()
	assert_eq(game.coins_earned, expected, "the game's coins are paid as the sink starts")
	assert_eq(_saved().coins, expected, "AC-2: and are in the saved file before the sink ends")
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)
	assert_eq(_saved().coins, expected, "Game Over adds nothing more")
	game.restart()
	assert_eq(_saved().coins, expected, "Play again after Game Over pays nothing more")
	var fields: PackedStringArray = _log_fields(game, 1)
	assert_eq(_field(fields, "ended"), PlaytestLog.END_LOSS, "the loss is logged")
	assert_eq(_field(fields, "coins_earned"), str(expected), "with its coins")
	await _shut_down(game)
	return true


func test_restart_and_home_pay_once_and_a_game_the_system_ends_pays_nothing() -> bool:
	var economy: Economy = _economy(true)
	var game: Node2D = await _boot(economy)
	# Restart from a running game pays the coins of that moment.
	game.score.add(400)
	game.score.record_size(5)
	var first: int = economy.coins_for_game(400, 5, 0)
	game.restart()
	assert_eq(_saved().coins, first, "AC-3: Restart pays the abandoned game's coins")
	assert_eq(game.coins_earned, 0, "the new game starts with nothing earned")
	# Home from Pause pays once.
	game.score.add(200)
	game.score.record_size(4)
	var second: int = economy.coins_for_game(200, 4, 0)
	game._set_paused(true)
	game.abandon_game()
	assert_eq(_saved().coins, first + second, "AC-3: Home from Pause pays the game's coins")
	# A loss pays at the start of the sink; Home during the sink pays nothing more.
	game.prepare_game()
	game.begin_play()
	await step_physics(2)
	game.score.add(80)
	game.score.record_size(3)
	var third: int = economy.coins_for_game(80, 3, 0)
	game._start_game_over()
	game.abandon_game()
	assert_eq(_saved().coins, first + second + third, "Home in the sink does not pay twice")
	# A game the system ends: background, then the window closing.
	game.prepare_game()
	game.begin_play()
	await step_physics(2)
	game.score.add(4000)
	game.score.record_size(9)
	var count_before: int = _saved().book_count(game._held.size)
	var dropped_size: int = game._held.size
	game._drop_held(game.layout.centre_x)
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	tree().paused = false
	assert_eq(_saved().coins, first + second + third, "AC-3: the background pays nothing")
	assert_eq(_saved().book_count(dropped_size), count_before + 1, "10.2: the book counts are saved on the background")
	game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	assert_eq(_saved().coins, first + second + third, "AC-3: closing the app pays nothing")
	var lines: PackedStringArray = (game.playtest_log as PlaytestLog).read_lines()
	assert_eq(lines.size(), 5, "four games logged (%s)" % [lines])
	var expected: Array[String] = [str(first), str(second), str(third), "0"]
	for index: int in range(1, mini(lines.size(), 5)):
		assert_eq(_field(lines[index].split(","), "coins_earned"), expected[index - 1], "game %d logs the coins it was paid" % index)
	await _shut_down(game)
	return true


# --- Game Over count-up, full game from the menu (8.6, 9.1, AC-5, AC-29) -------

func test_a_game_from_the_menu_earns_unlocks_and_shows_its_coins_with_the_coin_cue() -> bool:
	var economy: Economy = _economy(false)
	var main: Node = await _boot_main(economy)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	var screen: GameOverScreen = ui.game_over_screen
	ui.menu_screen.play_button().pressed.emit()
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and game._held != null)
	# Three drops (the opening plankton, plankton, shrimp) unlock entries 1 and 2.
	for _drop: int in 3:
		await _wait_until(func() -> bool: return game._held != null)
		game.pointer_pressed(Vector2(game.layout.centre_x, game.layout.drop_y))
		game.pointer_released()
		await step_physics(1)
	assert_true(game.book_unlocks.has(1) and game.book_unlocks.has(2), "the first plankton and shrimp unlock their entries (%s)" % [game.book_unlocks])
	assert_eq(game.pending_book_toasts(), 0, "AC-25: sizes 1 and 2 unlock without a toast")
	assert_eq(_saved().unlocked_count(), game.book_unlocks.size(), "AC-29: the unlocks are saved at once")
	game.score.add(1200)
	game.score.record_size(7)
	var steps: Array[float] = []
	var on_step: Callable = func(_index: int, _total: int, pitch: float) -> void: steps.append(pitch)
	screen.coin_stepped.connect(on_step)
	var audio: AudioDirector = tree().root.get_node_or_null("Audio") as AudioDirector
	var coin_cues_before: int = audio.started_count(AudioDirector.CUE_COIN) if audio != null else 0
	game._start_game_over()
	var earned: int = game.coins_earned
	assert_eq(earned, economy.coins_for_game(1200, 7, 0), "the game's coins")
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)
	assert_true(screen.is_open() and screen.coin_row_visible(), "Game Over shows the coin row")
	assert_true(screen.is_coin_counting(), "the +N counts up")
	await _wait_until(func() -> bool: return not screen.is_coin_counting(), _ticks(2.0))
	var expected_steps: int = mini(earned, game.balance.get_int("coin_countup_steps"))
	assert_eq(steps.size(), expected_steps, "AC-5: one coin step per count-up step, at most 8")
	if steps.size() >= 2:
		assert_true(is_equal_approx(steps[0], 1.0) and is_equal_approx(steps[steps.size() - 1], 1.5), "the coin pitch climbs from 1.0 to 1.5 (%s)" % [steps])
	if audio != null and SettingsStore.shared().sound:
		assert_eq(audio.started_count(AudioDirector.CUE_COIN) - coin_cues_before, expected_steps, "each step plays the coin cue")
	assert_eq(screen.coin_text(), "+%s" % UiFormat.score(earned), "the count ends on the game's coins")
	var saved: ProgressStore = _saved()
	assert_eq(saved.coins, earned + game.book_coins, "the saved balance holds the game's and the book's coins")
	assert_eq(screen.total_text(), UiFormat.score(saved.coins), "the total line is the saved balance")
	assert_true(screen.book_row_visible(), "AC-29: the book row lists the game's unlocks")
	assert_eq(screen.book_picture_count(), mini(game.book_unlocks.size(), GameOverScreen.BOOK_ROW_MAX), "one picture per unlock")
	assert_eq(screen.book_coins_text(), "+%s" % UiFormat.score(game.book_coins), "and their coins")
	var fields: PackedStringArray = _log_fields(game, 1)
	assert_eq(fields.size(), PlaytestLog.COLUMNS.size(), "the log line has every column")
	assert_eq(_field(fields, "coins_earned"), str(earned), "the log has the game's coins")
	assert_eq(_field(fields, "book_unlocks"), str(game.book_unlocks.size()), "and its unlocks")
	# Play again, then a tap on the panel skips the count-up; the save is not touched.
	screen.play_again_button().pressed.emit()
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and game._held != null)
	game.score.add(2000)
	game.score.record_size(8)
	game._start_game_over()
	var balance_after_pay: int = _saved().coins
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)
	assert_true(screen.is_coin_counting(), "the second game counts up too")
	var tap: InputEventMouseButton = InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	(screen.get_node("Dim") as Control).gui_input.emit(tap)
	assert_true(not screen.is_coin_counting(), "AC-5: a tap on the panel skips the count-up")
	assert_eq(screen.coin_text(), "+%s" % UiFormat.score(game.coins_earned), "it jumps to the end")
	assert_eq(_saved().coins, balance_after_pay, "AC-5: the saved balance does not change at the skip")
	screen.coin_stepped.disconnect(on_step)
	# Home: the menu's Book dot follows the unseen entries (AC-30).
	screen.home_button().pressed.emit()
	await step_physics(2)
	assert_true(ui.menu_screen.book_new_visible(), "AC-30: the menu Book dot is lit for the new entries")
	# SOU-272: Settings from the menu has no Reset best score; opening and closing it leaves
	# the saved best score, the coins and the book as they were.
	var best_before: int = game.best_score()
	var coins_before: int = _saved().coins
	var unlocked_before: int = _saved().unlocked_count()
	assert_true(best_before > 0, "a best score is saved")
	ui.open_settings_from_menu()
	await step_physics(2)
	ui.close_settings()
	await step_physics(2)
	assert_eq(game.best_score(), best_before, "Settings leaves the saved best score")
	assert_eq(_saved().coins, coins_before, "and the coins")
	assert_eq(_saved().unlocked_count(), unlocked_before, "and the book")
	await _shut_down_main(main)
	return true


# --- Ocean Book unlocks (4.3, 4.4, AC-25, AC-26, AC-31, AC-32) -----------------

func test_a_first_size_unlocks_with_its_toast_and_cue_0_25_s_after_the_merge() -> bool:
	var economy: Economy = _economy(false)
	var game: Node2D = await _boot(economy)
	var shown: Array[int] = []
	game.book_toast = func(size: int) -> bool:
		shown.append(size)
		return true
	var rewards: PackedInt32Array = game.balance.get_int_array("book_unlock_coins")
	# The first plankton drop: unlocked, silent, its coins saved at once.
	var first_size: int = game._held.size
	game._drop_held(game.layout.centre_x)
	assert_true(economy.store.is_unlocked(first_size), "AC-26: the first drop unlocks its size")
	assert_eq(_saved().coins, rewards[first_size - 1], "AC-25: its coins are saved at once")
	assert_true(not _saved().unlock_date(first_size).is_empty(), "with the unlock date")
	assert_eq(game.pending_book_toasts(), 0, "AC-25: plankton unlocks silently")
	_clear_pool(game)
	# A first crab from a merge: the toast and book_unlock 0.25 s after the merge.
	_merge_into(game, 3)
	assert_eq(game.book_unlocks, [first_size, 3] as Array[int], "the crab is a new unlock")
	assert_eq(_saved().coins, rewards[first_size - 1] + rewards[2], "its coins are saved at once")
	assert_eq(game.pending_book_toasts(), 1, "its toast waits")
	var ticks: int = await _wait_until(func() -> bool: return not shown.is_empty(), _ticks(1.0))
	var expected: int = _ticks(game.BOOK_TOAST_DELAY_S)
	assert_true(is_equal_approx(game.BOOK_TOAST_DELAY_S, 0.25), "4.4: the delay is 0.25 s")
	assert_true(ticks >= expected - 1 and ticks <= expected + 2, "AC-25: the toast shows 0.25 s after the merge (%d ticks, expected about %d)" % [ticks, expected])
	assert_eq(shown, [3] as Array[int], "the crab's toast")
	assert_eq(game.sound.count(SoundStub.CUE_BOOK_UNLOCK), 1, "with one book_unlock")
	# A second crab: no coins, no toast, the count rises.
	var coins_before: int = economy.coins()
	_merge_into(game, 3)
	assert_eq(economy.coins(), coins_before, "AC-26: a second creation gives no coins")
	assert_eq(game.pending_book_toasts(), 0, "and no toast")
	assert_eq(economy.store.book_count(3), 2, "the count rises")
	# A Pearl that makes a new size unlocks it (AC-31).
	var pearl: Piece = _on_floor(game, SpecialPieces.PEARL, 15.0)
	var crab: Piece = _on_floor(game, 4, 85.0)
	game._complete_merge(pearl, crab, 5)
	_clear_pool(game)
	assert_true(economy.store.is_unlocked(5), "AC-31: a Pearl merge unlocks the size it makes")
	await _shut_down(game)
	return true


func test_the_hint_pill_holds_the_toast_and_a_long_hold_drops_it() -> bool:
	var economy: Economy = _economy(false)
	var game: Node2D = await _boot(economy)
	var allow: Array[bool] = [false]
	var asked: Array[int] = []
	game.book_toast = func(size: int) -> bool:
		asked.append(size)
		return allow[0]
	_merge_into(game, 4)
	await step_physics(_ticks(0.5))
	assert_true(not asked.is_empty(), "the toast was tried")
	assert_eq(game.pending_book_toasts(), 1, "4.4: the hint pill wins, the toast waits")
	assert_eq(game.sound.count(SoundStub.CUE_BOOK_UNLOCK), 0, "and its cue waits with it")
	allow[0] = true
	await step_physics(2)
	assert_eq(game.pending_book_toasts(), 0, "it shows once the pill is gone")
	assert_eq(game.sound.count(SoundStub.CUE_BOOK_UNLOCK), 1, "with its cue")
	# Held longer than the arm timeout: dropped, never shown, still listed.
	allow[0] = false
	game.balance.values["powerup_arm_timeout_s"] = 0.3
	_merge_into(game, 6)
	await step_physics(_ticks(0.25 + 0.3) + 4)
	assert_eq(game.pending_book_toasts(), 0, "a toast held past the timeout is dropped")
	assert_eq(game.sound.count(SoundStub.CUE_BOOK_UNLOCK), 1, "without its cue")
	assert_true(game.book_unlocks.has(6), "Game Over still lists the entry")
	await _shut_down(game)
	return true


func test_book_unlock_waits_for_the_whale_chord_and_the_celebration() -> bool:
	var economy: Economy = _economy(false)
	var game: Node2D = await _boot(economy)
	var store: SettingsStore = _sound_store()
	var director: AudioDirector = await _director(store, 0.6)
	game.sound = SoundStub.new(store, director)
	var shown: Array[int] = []
	game.book_toast = func(size: int) -> bool:
		shown.append(size)
		return true
	# A chord sounding: the toast and the cue wait until it stops (m2-audio-spec 3.3).
	director.play_cue(AudioDirector.CUE_WHALE)
	_merge_into(game, 4)
	var together: bool = false
	var deadline: int = Time.get_ticks_msec() + 3000
	while shown.is_empty() and Time.get_ticks_msec() < deadline:
		await step_physics(1)
		together = together or (not shown.is_empty() and director.sounding_voice_count(AudioDirector.CUE_WHALE) > 0)
	assert_eq(shown, [4] as Array[int], "the toast shows after the chord")
	assert_true(not together, "AC-54: never while whale_chord sounds")
	assert_eq(director.started_count(AudioDirector.CUE_BOOK_UNLOCK), 1, "book_unlock plays once, after the chord")
	# A blue whale: its toast waits for the celebration and the chord (AC-32).
	shown.clear()
	director.reset_started()
	var a: Piece = _on_floor(game, 10, 25.0)
	var b: Piece = _on_floor(game, 10, 75.0)
	game._complete_merge(a, b, 11)
	assert_eq(game.state, game.State.CELEBRATING, "the blue whale clear runs")
	var during: bool = false
	deadline = Time.get_ticks_msec() + 5000
	while shown.is_empty() and Time.get_ticks_msec() < deadline:
		await step_physics(1)
		during = during or (not shown.is_empty() and game.state == game.State.CELEBRATING)
	assert_eq(shown, [11] as Array[int], "the blue whale's toast shows")
	assert_true(not during, "AC-32: not during the celebration")
	assert_eq(game.state, game.State.PLAYING, "but after it")
	assert_eq(director.sounding_voice_count(AudioDirector.CUE_WHALE), 0, "AC-32: and after the chord")
	assert_eq(director.started_count(AudioDirector.CUE_BOOK_UNLOCK), 1, "with one book_unlock")
	await _shut_down(game)
	_free_director(director)
	return true


func test_specials_and_shrink_never_unlock_or_count() -> bool:
	var economy: Economy = _economy(false)
	var game: Node2D = await _boot(economy)
	var counts_before: PackedInt32Array = economy.store.book_counts.duplicate()
	# A dropped Pearl enters the pool but has no entry.
	game._remove_piece(game._held)
	game._held = null
	game._place_held(SpecialPieces.PEARL)
	game._drop_held(game.layout.centre_x)
	assert_eq(economy.store.book_counts, counts_before, "4.6: a special changes no book count")
	assert_eq(economy.store.unlocked_count(), 0, "and unlocks nothing")
	assert_eq(int(game.specials_dropped.get(SpecialPieces.PEARL, 0)), 1, "it is counted as a special")
	_clear_pool(game)
	# Shrink makes a smaller creature: no count, no unlock (AC-10, AC-26).
	var piece: Piece = _on_floor(game, 7, 50.0)
	game._shrink_piece_by_power_up(piece)
	assert_eq(piece.size, 6, "the piece shrank")
	assert_eq(economy.store.book_counts, counts_before, "AC-10: a Shrink adds no book count")
	assert_eq(economy.store.unlocked_count(), 0, "and never unlocks an entry")
	assert_eq(game.pending_book_toasts(), 0, "and shows no toast")
	await _shut_down(game)
	return true


# --- Playtest log (section 12, AC-47) -----------------------------------------

func test_the_log_has_the_ten_m2_columns_with_the_games_values() -> bool:
	# SOU-189 (m5 10.1): was `assert_eq(PlaytestLog.COLUMNS.size(), 38, ...)`.
	# SOU-203 (m6 10): was 43.
	assert_eq(PlaytestLog.COLUMNS.size(), 46, "12 M1 columns, 10 M2 columns, 11 M3 columns, 5 M4 columns, 5 M5 columns and 3 M6 columns")
	assert_eq(PlaytestLog.COLUMNS[11], "ended", "the M1 columns come first, unchanged")
	assert_eq(PlaytestLog.COLUMNS.slice(12, 22), PlaytestLog.M2_COLUMNS, "then the M2 columns")
	assert_eq(PlaytestLog.M2_COLUMNS, PackedStringArray(["coins_earned", "book_unlocks", "pops", "shrinks", "waves_meter", "waves_bought", "specials_buoy", "specials_pearl", "specials_jellyfish", "arms_cancelled"]), "the section 12 names in order")
	var economy: Economy = _economy(true)
	var game: Node2D = await _boot(economy)
	game.power_ups.pops = 2
	game.power_ups.shrinks = 1
	game.power_ups.waves_bought = 1
	game.power_ups.arms_cancelled = 3
	game.specials_dropped[SpecialPieces.BUOY] = 1
	game.specials_dropped[SpecialPieces.PEARL] = 2
	game.specials_dropped[SpecialPieces.JELLYFISH] = 3
	game._begin_sweep(false)
	game._end_sweep()
	game._begin_sweep(true)
	game._end_sweep()
	game.score.add(400)
	game.score.record_size(5)
	game.restart()
	var lines: PackedStringArray = (game.playtest_log as PlaytestLog).read_lines()
	assert_eq(lines[0], ",".join(PlaytestLog.COLUMNS), "the header has every column")
	var fields: PackedStringArray = _log_fields(game, 1)
	# SOU-189: was `assert_eq(fields.size(), 38, ...)`.
	# SOU-203: was 43.
	assert_eq(fields.size(), 46, "the game line has 46 fields")
	var expected: Dictionary = {
		"coins_earned": str(economy.coins_for_game(400, 5, 0)), "book_unlocks": "0",
		"pops": "2", "shrinks": "1", "waves_meter": "1", "waves_bought": "1",
		"specials_buoy": "1", "specials_pearl": "2", "specials_jellyfish": "3",
		"arms_cancelled": "3",
	}
	for column: String in expected:
		assert_eq(_field(fields, column), expected[column], "column %s" % column)
	await _shut_down(game)
	return true


# --- Developer buttons (10.3, AC-45) --------------------------------------------

func _settings_screen(debug_build: bool) -> SettingsScreen:
	var screen: SettingsScreen = (load(SETTINGS_SCENE) as PackedScene).instantiate() as SettingsScreen
	screen.debug_build = debug_build
	tree().root.add_child(screen)
	await tree().process_frame
	return screen


func test_the_developer_buttons_are_hidden_in_a_release_build() -> bool:
	var economy: Economy = _economy(true)
	var screen: SettingsScreen = await _settings_screen(false)
	screen.set_economy(economy)
	screen.open()
	assert_true(not screen.dev_progress_visible(), "a release build hides Reset progress and Grant 500 coins")
	var changed: Array[int] = [0]
	screen.progress_changed.connect(func() -> void: changed[0] += 1)
	screen.grant_coins_button().pressed.emit()
	screen.reset_progress_button().pressed.emit()
	assert_true(not screen.progress_confirm_visible(), "no confirm opens")
	assert_eq(_saved().coins, 0, "nothing is granted")
	assert_eq(_saved().unlocked_count(), _saved().size_count(), "nothing is reset")
	assert_eq(changed[0], 0, "no progress change is reported")
	tree().root.remove_child(screen)
	screen.free()
	_remove_files()
	return true


func test_the_developer_buttons_grant_coins_and_reset_progress_in_a_debug_build() -> bool:
	var economy: Economy = _economy(true)
	economy.store.power_ups[ProgressStore.POWER_UP_POP] = 3
	economy.store.save()
	var screen: SettingsScreen = await _settings_screen(true)
	screen.set_economy(economy)
	screen.open()
	assert_true(screen.dev_progress_visible(), "a debug build shows the two buttons")
	var changed: Array[int] = [0]
	screen.progress_changed.connect(func() -> void: changed[0] += 1)
	screen.grant_coins_button().pressed.emit()
	assert_eq(_saved().coins, SettingsScreen.DEV_GRANT_COINS, "AC-45: Grant 500 coins adds 500, saved")
	assert_eq(changed[0], 1, "the change is reported")
	screen.reset_progress_button().pressed.emit()
	assert_true(screen.progress_confirm_visible(), "Reset progress asks first")
	assert_eq(_saved().coins, SettingsScreen.DEV_GRANT_COINS, "nothing is reset before the confirm")
	screen.progress_confirm_button().pressed.emit()
	assert_true(not screen.progress_confirm_visible() and screen.dev_progress_visible(), "the confirm closes")
	var saved: ProgressStore = _saved()
	assert_eq(saved.coins, 0, "AC-45: Reset progress deletes the coins")
	assert_eq(saved.unlocked_count(), 0, "and the book")
	assert_eq(saved.power_up_count(ProgressStore.POWER_UP_POP), Balance.load_default().get_int("powerup_start_count"), "and returns to the start inventory")
	assert_true(saved.starter_granted, "given once again, as on a first launch")
	assert_eq(changed[0], 2, "the reset is reported")
	tree().root.remove_child(screen)
	screen.free()
	_remove_files()
	return true


## The texts of every button and label in `screen`'s tree (the Developer section only
## where it is in the screen).
func _screen_texts(screen: SettingsScreen) -> Array[String]:
	var texts: Array[String] = []
	for node: Node in screen.find_children("*", "", true, false):
		if node is Button:
			texts.append((node as Button).text)
		elif node is Label:
			texts.append((node as Label).text)
	return texts


## SOU-272 (Board 2026-12-25): no "Reset best score" in either build, no confirm or status
## line of it, no request for it; the developer confirms still ask first and still work;
## a saved best score is not touched by Settings.
func test_no_reset_best_score_in_either_build_and_the_developer_confirms_still_work() -> bool:
	var economy: Economy = _economy(true)
	economy.store.coins = 77
	economy.store.unlock_all_levels()
	economy.store.save()
	var keeper: ScoreKeeper = ScoreKeeper.new(_best_path)
	keeper.best = 4321
	keeper.save_best()
	for debug: bool in [false, true]:
		var tag: String = "debug" if debug else "release"
		var screen: SettingsScreen = await _settings_screen(debug)
		screen.set_economy(economy)
		screen.open()
		await tree().process_frame
		for text: String in _screen_texts(screen):
			assert_true(not text.containsn("reset best") and not text.containsn("best score reset") and not text.containsn("best score to 0"), "%s: no control or line \"%s\"" % [tag, text])
		assert_true(not screen.has_signal("reset_best_requested"), "%s: no reset request" % tag)
		assert_true(screen.get_node_or_null("%ResetBestButton") == null, "%s: no ResetBestButton" % tag)
		if debug:
			# Reset progress: Cancel changes nothing; the confirm deletes the progress.
			screen.reset_progress_button().pressed.emit()
			assert_true(screen.progress_confirm_visible(), "debug: Reset progress asks first")
			(screen.get_node("%ProgressCancelButton") as Button).pressed.emit()
			assert_true(not screen.progress_confirm_visible() and screen.dev_progress_visible(), "debug: Cancel goes back")
			assert_eq(_saved().coins, 77, "debug: Cancel keeps the coins")
			# Clear level progress first (Reset progress would clear the levels too).
			screen.clear_levels_button().pressed.emit()
			assert_true(screen.level_confirm_visible() and not screen.dev_levels_visible(), "debug: Clear level progress asks first")
			assert_true(_saved().unlocked > 1, "debug: nothing cleared before the confirm")
			screen.level_confirm_button().pressed.emit()
			assert_true(not screen.level_confirm_visible() and screen.dev_levels_visible(), "debug: its confirm closes")
			assert_eq(_saved().unlocked, 1, "debug: Clear level progress locks the levels again")
			assert_eq(_saved().coins, 77, "debug: and keeps the coins")
			assert_eq(screen.status_text(), "Level progress cleared.", "debug: its status line")
			screen.reset_progress_button().pressed.emit()
			screen.progress_confirm_button().pressed.emit()
			assert_eq(_saved().coins, 0, "debug: Reset progress deletes the coins")
			assert_eq(screen.status_text(), "Progress reset.", "debug: its status line")
		screen.close()
		tree().root.remove_child(screen)
		screen.free()
	assert_eq(ScoreKeeper.new(_best_path).best, 4321, "the saved best score is unchanged by Settings")
	_remove_files()
	return true


# --- Start inventory and the player's file (3.4, AC-7) ---------------------------

func test_the_start_inventory_is_given_once_and_tests_never_use_the_players_file() -> bool:
	_remove_files()
	var balance: Balance = Balance.load_default()
	var start: int = balance.get_int("powerup_start_count")
	var first: Economy = Economy.new(ProgressStore.load_from(balance, _inventory_path), balance)
	assert_true(first.grant_start_inventory(), "AC-7: a new install gets the start inventory")
	for kind: String in ProgressStore.POWER_UPS:
		assert_eq(first.owned(kind), start, "%s x%d" % [kind, start])
	assert_eq(first.coins(), 0, "and 0 coins")
	for kind: String in ProgressStore.POWER_UPS:
		first.use_power_up(kind)
	var relaunch: Economy = Economy.new(ProgressStore.load_from(balance, _inventory_path), balance)
	assert_true(not relaunch.grant_start_inventory(), "AC-7: not given again after a restart")
	assert_eq(relaunch.owned(ProgressStore.POWER_UP_POP), 0, "the spent items stay spent")
	# The game's shared economy never sits on the player's progress.cfg here.
	var economy: Economy = _economy(true)
	var game: Node2D = await _boot(economy)
	assert_true(_real_economy.store.path != ProgressStore.SAVE_PATH, "under the test runner the shared economy is not the player's file (%s)" % _real_economy.store.path)
	assert_eq(_real_economy.store.path, game.TEST_PROGRESS_PATH, "it uses the stand-in file")
	assert_true(_real_economy.store.starter_granted, "with its start inventory given")
	await _shut_down(game)
	return true
