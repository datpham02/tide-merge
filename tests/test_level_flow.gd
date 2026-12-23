extends TestCase
## Stage A wiring (m3-design.md 6.3, 7.3 to 7.9, 8.1, 8.2, 11.1; SOU-165): the
## map's start card starts a level through `main.start_level`, the win
## celebration plays `level_clear` (held while `whale_chord` sounds) and
## exposes its result, `next_level()` opens the next start card, a fail then
## `retry_level()` gives the same pieces, `shop_from_fail()` opens the Shop and
## Back closes it, `home_from_level()` returns to the menu, Pause's Levels
## goes to the map, Back follows 7.7; the star and tier-clear cues; Settings
## without a Tilt control, the variant selector and the level buttons in
## debug only, a release endless game always None; Tilt by motion only; and
## the 11.1 log columns. Every save, best score and log is a per-process test
## file; every wait is bounded.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const SETTINGS_SCENE: String = "res://scenes/ui/settings/settings.tscn"
const MAX_FRAMES: int = 300

var _progress_path: String = "user://test_level_flow_progress_%d.cfg" % OS.get_process_id()
var _log_path: String = "user://test_level_flow_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_level_flow_best_%d.cfg" % OS.get_process_id()
## The shared power-ups' own economy, put back after each test.
var _real_economy: Economy = null


## A sound front whose `whale_chord` is "sounding" while `whale` is true.
class ChordSound:
	extends SoundStub
	var whale: bool = false

	func _init(settings: SettingsStore) -> void:
		super(settings)

	func is_sounding(cue: String) -> bool:
		return whale and cue == SoundStub.CUE_WHALE


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	for path: String in [_log_path, _best_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _wait_until(condition: Callable, limit: int = MAX_FRAMES) -> int:
	var frames: int = 0
	while frames < limit and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


## An economy on the test file: 0 coins, no item, every book entry already
## unlocked (so no book coin mixes into a level coin check).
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
	store.save()
	return Economy.new(store, balance)


func _saved() -> ProgressStore:
	return ProgressStore.load_from(Balance.load_default(), _progress_path)


func _use_test_files(game: Node2D, economy: Economy) -> void:
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	_real_economy = game.power_ups.economy
	game.power_ups.economy = economy


## The game scene on its own, on the menu, on `economy` and test files.
func _boot_game(economy: Economy) -> Node2D:
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	tree().root.add_child(game)
	_use_test_files(game, economy)
	await step_physics(1)
	return game


func _shut_down_game(game: Node2D) -> void:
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


## The main scene on `economy`, on the menu once it accepts input.
func _boot_main(economy: Economy) -> Node:
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	await tree().process_frame
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	main.quits_app = false
	tree().root.add_child(main)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	_use_test_files(game, economy)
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


## Starts level `id` in the bare game scene and waits for its first piece.
func _start_level(game: Node2D, id: String) -> bool:
	if not game.prepare_level(id):
		return false
	game.begin_play()
	await step_physics(1)
	return true


static func _held_code(game: Node2D) -> int:
	var held: Piece = game._held
	if held == null:
		return 0
	return held.special if held.is_special() else held.size


func _tap(game: Node2D, x_units: float) -> void:
	var layout: PoolLayout = game.layout
	game.pointer_pressed(Vector2(layout.units_to_x(x_units), layout.floor_y - 1.0), 0)
	game.pointer_released(0)


## Drops `count` pieces with real taps, each into an empty pool, and returns
## the queue codes of the dropped pieces in order.
func _drop_into_empty_pool(game: Node2D, count: int) -> Array[int]:
	var codes: Array[int] = []
	for _index: int in count:
		await _wait_until(func() -> bool: return game._held != null or game.state != game.State.PLAYING, 120)
		if game._held == null:
			break
		codes.append(_held_code(game))
		_tap(game, 50.0)
		for piece: Piece in game._pool_pieces():
			game._remove_piece(piece)
		game._cooldown = 0.0
	return codes


## Two pieces of `size - 1` merge into `size` through the game's merge path.
func _merge_into(game: Node2D, size: int) -> void:
	var radius: float = game.balance.radius_units(size - 1)
	var a: Piece = game._create_pool_piece(size - 1, Vector2(game.layout.units_to_x(15.0), game.layout.height_to_y(radius)), Vector2.ZERO)
	var b: Piece = game._create_pool_piece(size - 1, Vector2(game.layout.units_to_x(85.0), game.layout.height_to_y(radius)), Vector2.ZERO)
	game._complete_merge(a, b, size)


## The fields of the last log line, or [] when the log has no game line.
func _last_log_fields(game: Node2D) -> PackedStringArray:
	var lines: PackedStringArray = (game.playtest_log as PlaytestLog).read_lines()
	if lines.size() < 2:
		return PackedStringArray()
	return lines[lines.size() - 1].split(",")


func _field(fields: PackedStringArray, column: String) -> String:
	var at: int = PlaytestLog.COLUMNS.find(column)
	return fields[at] if at >= 0 and at < fields.size() else "<missing>"


# --- The acceptance path -----------------------------------------------------

## Map -> 1-1 Start -> play -> win celebration with `level_clear` -> the
## result for the overlay -> `next_level()` opens 1-2's start card.
func test_map_start_win_and_next_level_opens_the_next_card() -> bool:
	var economy: Economy = _economy()
	var main: Node = await _boot_main(economy)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	ui.open_levels()
	assert_true(ui.levels_open(), "the map opens from the menu")
	ui.level_map_screen.level_chosen.emit("1-1")
	assert_true(ui.level_card_open(), "a node opens its start card")
	ui.level_start_screen.start_button().pressed.emit()
	assert_true(main.transitioning(), "Start begins the 0.2 s cross-fade")
	assert_true(game.in_level_mode(), "the level is built at once")
	assert_true(not ui.levels_open() and not ui.level_card_open(), "the map and the card close")
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and not main.transitioning())
	assert_true(game._held != null, "the first waiting piece after the fade")
	assert_true(ui.pause_screen.level_mode(), "Pause has the level buttons")
	await _drop_into_empty_pool(game, 2)
	game.sound.reset_counts()
	_merge_into(game, 4)
	await step_physics(1)
	assert_eq(game.state, game.State.LEVEL_CLEAR, "the win celebration")
	assert_eq(game.sound.count(SoundStub.CUE_LEVEL_CLEAR), 1, "level_clear at its start")
	assert_eq(game.sound.last_pitch, 1.0, "at pitch 1.0")
	var result: Dictionary = game.level_result()
	assert_eq(result.get("level_id"), "1-1", "the result names the level")
	assert_true(bool(result.get("won", false)), "won")
	assert_eq(result.get("stars"), ProgressStore.STARS_MASK_MAX, "three stars this attempt")
	assert_eq(result.get("new_stars"), ProgressStore.STARS_MASK_MAX, "all three new")
	assert_eq(result.get("coins"), 25, "15 + 5 + 5 first-time coins")
	assert_eq(result.get("coins_tier"), 0, "no tier coins")
	assert_true(not bool(result.get("tier_completed", true)), "no tier row")
	assert_eq(result.get("next_level_id"), "1-2", "the next level")
	assert_true(not main.next_level(), "Next level does nothing during the celebration")
	await _wait_until(func() -> bool: return game.level_over())
	assert_eq(ui.pause_screen.is_open(), false, "no Pause over the finished attempt")
	assert_true(main.next_level(), "Next level")
	assert_true(game.on_menu() and not game.in_level_mode(), "the attempt is left")
	assert_true(ui.levels_open(), "the map is open")
	assert_true(ui.level_card_open(), "with a start card over it")
	assert_eq(ui.level_start_screen.level_id(), "1-2", "for 1-2")
	await _wait_until(func() -> bool: return not main.transitioning())
	await _shut_down_main(main)
	return true


## A fail, Shop from the fail and back, Try again with the same pieces, then
## Home to the menu.
func test_fail_shop_retry_same_pieces_and_home() -> bool:
	var economy: Economy = _economy()
	var main: Node = await _boot_main(economy)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	assert_true(main.start_level("1-1"), "1-1 starts")
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and not main.transitioning())
	var first: Array[int] = await _drop_into_empty_pool(game, 6)
	assert_true(not main.shop_from_fail(), "no Shop from a running attempt")
	game._level_pile_lost = true
	await step_physics(1)
	assert_eq(game.state, game.State.SINKING, "the pile fail sinks")
	var fields: PackedStringArray = _last_log_fields(game)
	assert_eq(_field(fields, "ended"), PlaytestLog.END_LOSS, "the fail is logged at the sink")
	main._on_back()
	assert_eq(game.state, game.State.SINKING, "Back is ignored in the sink")
	await _wait_until(func() -> bool: return game.level_over())
	var result: Dictionary = game.level_result()
	assert_true(not bool(result.get("won", true)), "a fail")
	assert_eq(result.get("reason"), game.FAIL_PILE, "pile too high")
	assert_eq(result.get("coins"), 0, "a fail pays nothing")
	assert_true(main.next_level() == false, "no Next level after a fail")
	# Shop from the fail overlay; Back closes it and the attempt still waits.
	assert_true(main.shop_from_fail(), "the Shop opens")
	assert_true(ui.shop_open(), "the Shop is up")
	await tree().process_frame
	main._on_back()
	assert_true(game.level_over(), "the flow owner leaves Back to the Shop")
	assert_true(ui.handle_back(), "UiRoot takes the Back")
	assert_true(not ui.shop_open() and game.level_over(), "back to the fail overlay")
	# Try again: the same pieces in the same order.
	assert_true(main.retry_level(), "Try again")
	assert_eq(game.state, game.State.PLAYING, "a new attempt at once")
	var second: Array[int] = await _drop_into_empty_pool(game, 6)
	assert_eq(first.size(), 6, "six pieces")
	assert_eq(second, first, "the same pieces")
	assert_eq(_saved().attempts("1-1"), 2, "two attempts")
	# Home: the menu, no map.
	assert_true(main.home_from_level(), "Home")
	assert_true(game.on_menu() and not game.in_level_mode(), "the attempt is left")
	await _wait_until(func() -> bool: return ui.menu_accepts_input() and not main.transitioning())
	assert_true(ui.menu_open() and not ui.levels_open(), "Home shows the menu without the map")
	assert_eq(_field(_last_log_fields(game), "ended"), PlaytestLog.END_QUIT, "the left attempt is logged quit")
	assert_true(not main.home_from_level(), "Home does nothing on the menu")
	await _shut_down_main(main)
	return true


## Pause in a level: Levels leaves to the map (logged quit); Back during the
## win celebration does nothing and on the finished attempt goes to the map.
func test_pause_levels_and_back_go_to_the_map() -> bool:
	var economy: Economy = _economy()
	var main: Node = await _boot_main(economy)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	assert_true(main.start_level("1-1"), "1-1 starts")
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and not main.transitioning())
	GameEvents.request_pause()
	assert_true(ui.pause_screen.is_open() and ui.pause_screen.level_mode(), "Pause in level mode")
	ui.pause_screen.levels_button().pressed.emit()
	assert_true(game.on_menu() and not game.in_level_mode(), "Levels leaves the attempt")
	assert_true(ui.levels_open(), "and opens the map")
	assert_true(not tree().paused, "the tree runs again")
	var fields: PackedStringArray = _last_log_fields(game)
	assert_eq(_field(fields, "ended"), PlaytestLog.END_QUIT, "logged quit")
	assert_eq(_field(fields, "mode"), PlaytestLog.MODE_LEVEL, "as a level row")
	assert_eq(_saved().fails_in_a_row("1-1"), 0, "no fail")
	await _wait_until(func() -> bool: return not main.transitioning())
	# Back in the celebration is ignored; on the finished attempt it goes to the map.
	ui.close_levels()
	assert_true(main.start_level("1-1"), "1-1 again")
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and not main.transitioning())
	_merge_into(game, 4)
	await step_physics(1)
	assert_eq(game.state, game.State.LEVEL_CLEAR, "the celebration")
	main._on_back()
	assert_true(game.state == game.State.LEVEL_CLEAR and not ui.pause_screen.is_open(), "Back does nothing in the celebration")
	await _wait_until(func() -> bool: return game.level_over())
	await tree().process_frame
	main._on_back()
	assert_true(game.on_menu() and ui.levels_open(), "Back on the finished attempt goes to the map")
	await _wait_until(func() -> bool: return not main.transitioning())
	# Play afterwards is the endless game; Pause has Home again.
	ui.close_levels()
	main._on_play_pressed()
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and not main.transitioning())
	assert_true(not game.in_level_mode() and not ui.pause_screen.level_mode(), "the endless game's Pause")
	await _shut_down_main(main)
	return true


# --- The win celebration and the cues ------------------------------------------

## `level_clear` never over `whale_chord` (8.2, m3-audio-spec 4.3): it waits,
## the pops do not; leaving first drops it.
func test_level_clear_waits_for_the_whale_chord() -> bool:
	var economy: Economy = _economy()
	var game: Node2D = await _boot_game(economy)
	var fake: ChordSound = ChordSound.new(game.settings)
	game.sound = fake
	assert_true(await _start_level(game, "1-1"), "1-1 starts")
	fake.whale = true
	_merge_into(game, 4)
	await step_physics(1)
	assert_eq(game.state, game.State.LEVEL_CLEAR, "the celebration starts")
	assert_eq(fake.count(SoundStub.CUE_LEVEL_CLEAR), 0, "no level_clear while the chord sounds")
	assert_true(game.level_clear_cue_pending(), "it waits")
	await step_physics(10)
	assert_eq(fake.count(SoundStub.CUE_LEVEL_CLEAR), 0, "still waiting")
	fake.whale = false
	await step_physics(2)
	assert_eq(fake.count(SoundStub.CUE_LEVEL_CLEAR), 1, "plays once the chord has stopped")
	assert_true(not game.level_clear_cue_pending(), "and is no longer pending")
	await _wait_until(func() -> bool: return game.level_over())
	# Left before it starts: dropped.
	game.retry_level()
	await step_physics(1)
	fake.whale = true
	fake.reset_counts()
	_merge_into(game, 4)
	await step_physics(1)
	assert_true(game.level_clear_cue_pending(), "waiting again")
	game.abandon_game()
	fake.whale = false
	await step_physics(3)
	assert_eq(fake.count(SoundStub.CUE_LEVEL_CLEAR), 0, "dropped when the player leaves")
	await _shut_down_game(game)
	return true


## The win celebration pops every piece smallest first over 1.0 s and locks
## input; `level_won` fires after it with the result already there.
func test_win_celebration_locks_input_and_pops_smallest_first() -> bool:
	var economy: Economy = _economy()
	var game: Node2D = await _boot_game(economy)
	var won: Array = []
	game.level_won.connect(func(id: String, _stars: int, _new: int, _coins: int) -> void: won.append(id))
	assert_true(await _start_level(game, "1-1"), "1-1 starts")
	var small: Piece = game._create_pool_piece(1, Vector2(game.layout.units_to_x(10.0), game.layout.height_to_y(game.balance.radius_units(1))), Vector2.ZERO)
	var big: Piece = game._create_pool_piece(3, Vector2(game.layout.units_to_x(90.0), game.layout.height_to_y(game.balance.radius_units(3))), Vector2.ZERO)
	# By instance id: the pieces are freed during the test, so neither a lambda
	# nor a later call may hold them.
	var small_id: int = small.get_instance_id()
	var big_id: int = big.get_instance_id()
	_merge_into(game, 4)
	await step_physics(1)
	assert_eq(game.state, game.State.LEVEL_CLEAR, "the celebration")
	var started_at: int = Engine.get_physics_frames()
	var drops: int = game.drops
	_tap(game, 50.0)
	assert_eq(game.drops, drops, "input is locked")
	var gone: Callable = func(id: int) -> bool:
		var node: Node = instance_from_id(id) as Node
		return node == null or node.is_queued_for_deletion()
	await _wait_until(func() -> bool: return gone.call(small_id), 120)
	assert_true(not gone.call(big_id), "the smaller piece pops first")
	assert_eq(won.size(), 0, "level_won waits for the celebration")
	await _wait_until(func() -> bool: return game.level_over(), 200)
	var seconds: float = float(Engine.get_physics_frames() - started_at + 1) / float(physics_hz())
	assert_true(seconds > 0.85 and seconds < 1.2, "the celebration lasts about 1.0 s (%.2f s)" % seconds)
	assert_eq(won, ["1-1"], "level_won after it")
	assert_eq(game._all_pieces().size(), 0, "every piece popped")
	await _shut_down_game(game)
	return true


## The overlay's cues (m3-audio-spec 4.2, 4.4): stars `coin` at 1.0, 1.25,
## 1.5; the tier clear `level_clear` at 1.15 then `book_unlock` 0.25 s later,
## dropped if the player leaves first; nothing with Sound off.
func test_star_and_tier_clear_cues() -> bool:
	var settings: SettingsStore = SettingsStore.new()
	var sound: SoundStub = SoundStub.new(settings)
	var pitches: Array[float] = []
	for order: int in 3:
		sound.play_star(order)
		pitches.append(sound.last_pitch)
	assert_eq(sound.count(SoundStub.CUE_COIN), 3, "three coin cues")
	assert_eq(pitches, [1.0, 1.25, 1.5] as Array[float], "at 1.0, 1.25, 1.5")
	sound.reset_counts()
	sound.play_tier_clear()
	assert_eq(sound.count(SoundStub.CUE_LEVEL_CLEAR), 1, "level_clear for the tier")
	assert_true(is_equal_approx(sound.last_pitch, 1.15), "at 1.15")
	assert_eq(sound.count(SoundStub.CUE_BOOK_UNLOCK), 0, "book_unlock not yet")
	await tree().create_timer(0.15).timeout
	assert_eq(sound.count(SoundStub.CUE_BOOK_UNLOCK), 0, "not before 0.25 s")
	await tree().create_timer(0.2).timeout
	assert_eq(sound.count(SoundStub.CUE_BOOK_UNLOCK), 1, "book_unlock 0.25 s later")
	assert_eq(sound.last_pitch, 1.0, "at 1.0")
	sound.reset_counts()
	sound.play_tier_clear()
	sound.stop_game_effects()
	await tree().create_timer(0.35).timeout
	assert_eq(sound.count(SoundStub.CUE_BOOK_UNLOCK), 0, "leaving drops the waiting book_unlock")
	sound.reset_counts()
	settings.set_sound(false)
	sound.play_star(0)
	sound.play_tier_clear()
	await tree().create_timer(0.35).timeout
	assert_eq(sound.count(SoundStub.CUE_COIN) + sound.count(SoundStub.CUE_LEVEL_CLEAR) + sound.count(SoundStub.CUE_BOOK_UNLOCK), 0, "Sound off: nothing")
	# The game's own entry points for the overlay.
	var economy: Economy = _economy()
	var game: Node2D = await _boot_game(economy)
	game.sound.reset_counts()
	game.play_star_cue(2)
	assert_eq(game.sound.count(SoundStub.CUE_COIN), 1, "the game's star cue")
	assert_eq(game.sound.last_pitch, 1.5, "third star at 1.5")
	game.play_tier_clear_cue()
	assert_eq(game.sound.count(SoundStub.CUE_LEVEL_CLEAR), 1, "the game's tier-clear cue")
	await _shut_down_game(game)
	return true


func test_level_clear_is_a_loaded_cue() -> bool:
	assert_eq(AudioDirector.CUE_LEVEL_CLEAR, "level_clear", "the cue name")
	assert_eq(int(AudioDirector.VOICE_LIMITS.get(AudioDirector.CUE_LEVEL_CLEAR, 0)), 1, "one voice")
	assert_true(not AudioDirector.UI_CUES.has(AudioDirector.CUE_LEVEL_CLEAR), "a game effect, cut by leaving")
	assert_true(not AudioDirector.DUCK_CUES.has(AudioDirector.CUE_LEVEL_CLEAR), "no duck")
	assert_true(ResourceLoader.exists(AudioDirector.SFX_DIR + "level_clear.ogg"), "the file is in the build")
	var audio: AudioDirector = tree().root.get_node_or_null("Audio") as AudioDirector
	if audio != null:
		assert_true(audio.stream_for(AudioDirector.CUE_LEVEL_CLEAR) != null, "the director loaded it")
	return true


# --- Settings (6.3, 7.9) and Tilt -----------------------------------------------

func _settings_screen(debug: bool, economy: Economy) -> SettingsScreen:
	var screen: SettingsScreen = (load(SETTINGS_SCENE) as PackedScene).instantiate() as SettingsScreen
	screen.debug_build = debug
	screen.set_economy(economy)
	tree().root.add_child(screen)
	screen.setup(SettingsStore.new())
	screen.open()
	return screen


func _drop_screen(screen: SettingsScreen) -> void:
	tree().root.remove_child(screen)
	screen.free()


func test_settings_has_no_tilt_control_and_debug_only_developer_controls() -> bool:
	var economy: Economy = _economy()
	var release: SettingsScreen = _settings_screen(false, economy)
	assert_true(release.get_node_or_null("%TiltControl") == null, "no Tilt control")
	assert_true(not release.variant_selector_visible(), "release: no variant selector")
	assert_true(not release.dev_levels_visible(), "release: no level buttons")
	release.unlock_levels_button().pressed.emit()
	assert_eq(economy.store.unlocked, 1, "release: the button does nothing")
	_drop_screen(release)
	var debug: SettingsScreen = _settings_screen(true, economy)
	var changes: Array[int] = []
	debug.levels_changed.connect(func() -> void: changes.append(1))
	assert_true(debug.get_node_or_null("%TiltControl") == null, "debug: no Tilt control either")
	assert_true(debug.variant_selector_visible(), "debug: the variant selector")
	assert_true(debug.dev_levels_visible(), "debug: the two level buttons")
	debug.unlock_levels_button().pressed.emit()
	assert_eq(_saved().unlocked, economy.store.level_count(), "Unlock all levels opens every level, saved")
	assert_eq(changes.size(), 1, "levels_changed")
	economy.store.level_stars["1-1"] = ProgressStore.STARS_MASK_MAX
	economy.store.save()
	debug.clear_levels_button().pressed.emit()
	assert_true(debug.level_confirm_visible() and not debug.dev_levels_visible(), "Clear asks to confirm")
	(debug.get_node("%LevelCancelButton") as Button).pressed.emit()
	assert_true(not debug.level_confirm_visible() and debug.dev_levels_visible(), "Cancel goes back")
	assert_eq(_saved().stars_mask("1-1"), ProgressStore.STARS_MASK_MAX, "Cancel clears nothing")
	debug.clear_levels_button().pressed.emit()
	debug.level_confirm_button().pressed.emit()
	var saved: ProgressStore = _saved()
	assert_eq(saved.stars_mask("1-1"), 0, "Clear level progress clears the stars")
	assert_eq(saved.unlocked, 1, "and the unlocks")
	assert_eq(changes.size(), 2, "levels_changed again")
	_drop_screen(debug)
	_remove_files()
	return true


## A release build plays the endless game as None whatever the file holds; a
## debug build plays the saved variant (M3-AC-19).
func test_release_endless_is_always_variant_none() -> bool:
	var economy: Economy = _economy()
	var game: Node2D = await _boot_game(economy)
	var settings: SettingsStore = game.settings
	settings.set_variant(SettingsStore.VARIANT_BOTH)
	settings.debug_build = false
	game.prepare_game()
	game.begin_play()
	await step_physics(1)
	assert_true(not game._tilt_enabled and not game._tide_enabled, "release: variant None")
	game.restart()
	var fields: PackedStringArray = _last_log_fields(game)
	assert_eq(_field(fields, "variant"), SettingsStore.VARIANT_NONE, "logged as None")
	settings.debug_build = true
	game.restart()
	await step_physics(1)
	assert_true(game._tilt_enabled and game._tide_enabled, "debug: the saved variant")
	settings.set_variant(SettingsStore.VARIANT_NONE)
	await _shut_down_game(game)
	return true


## Tilt is phone motion only (Board 2026-12-06): no tilt button anywhere, the
## game reports Motion, and a Tilt level shows Recalibrate.
func test_tilt_is_motion_only_in_a_tilt_level() -> bool:
	var economy: Economy = _economy()
	var game: Node2D = await _boot_game(economy)
	var controls: Array[String] = []
	var on_started: Callable = func(_variant: String, control: String) -> void: controls.append(control)
	GameEvents.game_started.connect(on_started)
	Input.set_accelerometer(Vector3.ZERO)
	assert_true(await _start_level(game, "5-1"), "5-1 starts")
	assert_true(game._tilt_enabled, "5-1 has Tilt")
	assert_eq(controls, [SettingsStore.TILT_MOTION] as Array[String], "the game reports Motion")
	assert_true(not game._hud.has_tilt_buttons(), "the placeholder HUD has no tilt button")
	assert_true(game._hud.recalibrate_button.visible, "Recalibrate is offered")
	Input.action_press("tilt_right")
	await step_physics(10)
	Input.action_release("tilt_right")
	assert_true(is_zero_approx(game.tilt.value), "the old key input gives no tilt")
	var big: float = deg_to_rad(25.0)
	game.tilt.calibrate(0.0)
	Input.set_accelerometer(Vector3(sin(big), cos(big), 0.0) * 9.8)
	await step_physics(int(physics_hz()))
	assert_true(game.tilt.value > 0.9, "the phone's motion tilts (value %.2f)" % game.tilt.value)
	Input.set_accelerometer(Vector3.ZERO)
	GameEvents.game_started.disconnect(on_started)
	await _shut_down_game(game)
	return true


# --- The log (11.1) --------------------------------------------------------------

func test_log_has_the_11_1_columns() -> bool:
	# SOU-189 (m5 10.1): was `assert_eq(PlaytestLog.COLUMNS.size(), 38, ...)`.
	# SOU-203 (m6 10): was 43.
	assert_eq(PlaytestLog.COLUMNS.size(), 46, "22 old columns, 11 M3 ones, 5 M4 ones, 5 M5 ones and 3 M6 ones")
	assert_eq(PlaytestLog.COLUMNS.slice(22, 33), PlaytestLog.M3_COLUMNS, "the 11.1 columns come after the old 22")
	assert_eq(PlaytestLog.M3_COLUMNS, PackedStringArray(["mode", "level_id", "attempt_no", "stars", "drops_left", "warnings", "gusts", "shark_visits", "shark_bites", "shark_denied", "rules"]), "in the 11.1 order")
	var economy: Economy = _economy()
	var game: Node2D = await _boot_game(economy)
	# An endless row: mode endless, the level columns empty.
	game.prepare_game()
	game.begin_play()
	await step_physics(1)
	game.restart()
	var endless: PackedStringArray = _last_log_fields(game)
	# SOU-189: was 38. SOU-203: was 43.
	assert_eq(endless.size(), 46, "an endless line has every column")
	assert_eq(_field(endless, "mode"), PlaytestLog.MODE_ENDLESS, "mode endless")
	for column: String in PlaytestLog.M3_COLUMNS.slice(1):
		assert_eq(_field(endless, column), "", "endless: %s is empty" % column)
	# A level quit: 3-1 (gentle tide), two drops, one warning.
	assert_true(await _start_level(game, "3-1"), "3-1 starts")
	await _drop_into_empty_pool(game, 2)
	game.warnings = 1
	game.abandon_game()
	var quit: PackedStringArray = _last_log_fields(game)
	# SOU-189: was 38. SOU-203: was 43.
	assert_eq(quit.size(), 46, "a level line has every column")
	assert_eq(_field(quit, "mode"), PlaytestLog.MODE_LEVEL, "mode level")
	assert_eq(_field(quit, "level_id"), "3-1", "level_id")
	assert_eq(_field(quit, "attempt_no"), "1", "attempt_no")
	assert_eq(_field(quit, "stars"), "0", "no star on a quit")
	assert_eq(_field(quit, "drops_left"), str(int(game.levels().level("3-1")["drops_max"]) - 2), "drops_left")
	assert_eq(_field(quit, "warnings"), "1", "warnings")
	assert_eq(_field(quit, "gusts"), "0", "gusts")
	assert_eq(_field(quit, "shark_visits"), "0", "shark_visits")
	assert_eq(_field(quit, "rules"), "tide", "rules")
	assert_eq(_field(quit, "variant"), SettingsStore.VARIANT_TIDE, "the effective variant")
	assert_eq(_field(quit, "ended"), PlaytestLog.END_QUIT, "ended quit")
	# A win: ended clear, the stars and the 2.6 coins.
	assert_true(await _start_level(game, "1-1"), "1-1 starts")
	_merge_into(game, 4)
	await step_physics(1)
	var clear: PackedStringArray = _last_log_fields(game)
	assert_eq(_field(clear, "ended"), PlaytestLog.END_CLEAR, "ended clear")
	assert_eq(_field(clear, "stars"), str(ProgressStore.STARS_MASK_MAX), "the stars mask")
	assert_eq(_field(clear, "coins_earned"), "25", "the 2.6 coins")
	assert_eq(_field(clear, "rules"), "", "no rule in 1-1")
	assert_eq(_field(clear, "variant"), SettingsStore.VARIANT_NONE, "variant None")
	await _wait_until(func() -> bool: return game.level_over())
	var lines: int = (game.playtest_log as PlaytestLog).read_lines().size()
	game.abandon_game()
	assert_eq((game.playtest_log as PlaytestLog).read_lines().size(), lines, "a finished attempt is not logged again")
	# Out of drops: ended out_of_drops.
	assert_true(await _start_level(game, "1-1"), "1-1 again")
	await _drop_into_empty_pool(game, 15)
	await _wait_until(func() -> bool: return game.state != game.State.PLAYING, 300)
	assert_eq(_field(_last_log_fields(game), "ended"), PlaytestLog.END_OUT_OF_DROPS, "ended out_of_drops")
	assert_eq(_field(_last_log_fields(game), "drops_left"), "0", "no drop left")
	await _shut_down_game(game)
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
