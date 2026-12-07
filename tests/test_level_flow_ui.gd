extends TestCase
## The level HUD and the win / fail overlays wired to the level flow
## (m3-design.md 7.4 to 7.7, 13; SOU-166), driven from the main menu with the
## real buttons: Levels -> map -> 1-1 -> Start -> the level HUD -> win -> the win
## overlay -> Next level -> 1-2's card; a fail -> the fail overlay -> Shop and
## back -> Try again; Home and Levels from both overlays; Back on both; and
## every level of tiers 1 to 3 won in a row from the map, the tier row on each
## tier's last level. Every save, best score and log is a per-process test
## file; every wait is bounded.

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const MAX_FRAMES: int = 300
## The win celebration and the fail sink in this file (seconds).
const FAST_END_S: float = 0.15

var _progress_path: String = "user://test_level_flow_ui_progress_%d.cfg" % OS.get_process_id()
var _log_path: String = "user://test_level_flow_ui_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_level_flow_ui_best_%d.cfg" % OS.get_process_id()
## The shared power-ups' own economy, put back after each test.
var _real_economy: Economy = null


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


## The main scene on `economy` and test files, on the menu once it accepts input.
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
	# This file plays many attempts: a short celebration and sink keep it within
	# the runner's watchdog. Their real 1.0 s and 0.4 s are checked in
	# test_level_flow.gd; the order (celebration or sink, then the overlay) is
	# what this file checks.
	game.balance.values["level_win_celebration_s"] = FAST_END_S
	game.balance.values["game_over_sink_time"] = FAST_END_S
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


## From the menu: the Levels button, the map's node for `id`, the card's Start;
## waits for the first waiting piece. False when a step did not happen.
func _start_from_menu(main: Node, id: String) -> bool:
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	if not ui.levels_open():
		ui.menu_screen.levels_button().pressed.emit()
	if not ui.levels_open():
		return false
	return await _start_from_map(main, id)


## The map is open: the node for `id`, then the card's Start.
func _start_from_map(main: Node, id: String) -> bool:
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	var game: Node2D = main.get_node("Game") as Node2D
	if not ui.level_card_open() or ui.level_start_screen.level_id() != id:
		var node: LevelNode = ui.level_map_screen.node_for(id)
		if node == null:
			return false
		node.pressed.emit()
	if not ui.level_card_open() or ui.level_start_screen.level_id() != id:
		return false
	ui.level_start_screen.start_button().pressed.emit()
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and not main.transitioning() and game._held != null)
	return game.in_level_mode() and game.state == game.State.PLAYING


func _tap(game: Node2D, x_units: float) -> void:
	var layout: PoolLayout = game.layout
	game.pointer_pressed(Vector2(layout.units_to_x(x_units), layout.floor_y - 1.0), 0)
	game.pointer_released(0)


## One real drop: the waiting piece falls; the pool is emptied after it.
func _drop_one(game: Node2D) -> void:
	await _wait_until(func() -> bool: return game._held != null or game.state != game.State.PLAYING, 120)
	if game._held == null:
		return
	_tap(game, 50.0)
	for piece: Piece in game._pool_pieces():
		game._remove_piece(piece)
	game._cooldown = 0.0


## Wins the running attempt: one real drop, then the goal is met (whatever its
## type) and the celebration runs; returns once the win overlay is up.
func _win(main: Node) -> void:
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	await _drop_one(game)
	game.level_runner.goal_met = true
	await _wait_until(func() -> bool: return game.state == game.State.LEVEL_CLEAR, 30)
	await _wait_until(func() -> bool: return ui.level_win_screen.is_open(), 200)


## Fails the running attempt (Pile too high); returns once the fail overlay is up.
func _fail(main: Node) -> void:
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	await _drop_one(game)
	game._level_pile_lost = true
	await _wait_until(func() -> bool: return game.state == game.State.SINKING, 30)
	await _wait_until(func() -> bool: return ui.level_fail_screen.is_open(), 200)


func _menu_again(main: Node) -> void:
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	await _wait_until(func() -> bool: return ui.menu_accepts_input() and not main.transitioning())


# --- The win path --------------------------------------------------------------

## Menu -> Levels -> 1-1 -> Start: the level HUD; the win celebration, then the
## win overlay with its stars and coins; Next level opens 1-2's start card.
func test_menu_to_win_overlay_and_next_level_card() -> bool:
	var economy: Economy = _economy()
	var main: Node = await _boot_main(economy)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	assert_true(not ui.hud.in_level_mode() and ui.hud.best_pill_visible(), "the HUD starts endless")
	assert_true(await _start_from_menu(main, "1-1"), "Levels -> 1-1 -> Start plays 1-1")
	assert_true(ui.hud.visible and ui.hud.in_level_mode(), "the level HUD")
	assert_true(ui.hud.goal_pill_visible() and not ui.hud.best_pill_visible(), "the goal pill replaces the Best pill")
	assert_true(ui.hud.drops_chip_visible(), "the drops chip")
	assert_eq(ui.hud.drops_text(), str(int(game.levels().level("1-1")["drops_max"])), "the drops chip shows the budget")
	await _drop_one(game)
	await _drop_one(game)
	var radius: float = game.balance.radius_units(3)
	var a: Piece = game._create_pool_piece(3, Vector2(game.layout.units_to_x(15.0), game.layout.height_to_y(radius)), Vector2.ZERO)
	var b: Piece = game._create_pool_piece(3, Vector2(game.layout.units_to_x(85.0), game.layout.height_to_y(radius)), Vector2.ZERO)
	game._complete_merge(a, b, 4)
	await step_physics(1)
	assert_eq(game.state, game.State.LEVEL_CLEAR, "the goal starts the celebration")
	assert_true(not ui.level_win_screen.is_open(), "no overlay during the celebration")
	main._on_back()
	assert_true(game.state == game.State.LEVEL_CLEAR and not ui.pause_screen.is_open(), "Back is ignored in the celebration")
	await _wait_until(func() -> bool: return ui.level_win_screen.is_open(), 200)
	assert_true(ui.level_win_screen.is_open() and game.level_over(), "the win overlay after the celebration")
	assert_eq(ui.level_win_screen.ribbon_text(), LevelWinScreen.TITLE_CLEAR, "Level clear")
	assert_true(ui.level_win_screen.next_button().visible, "Next level is offered")
	assert_true(not ui.level_win_screen.tier_row_visible(), "no tier row on 1-1")
	ui.level_win_screen.skip()
	assert_eq(ui.level_win_screen.stars_shown(), ProgressStore.STARS_MASK_MAX, "three stars")
	assert_eq(ui.level_win_screen.coin_text(), "+25", "the clear and the two new stars")
	assert_eq(ui.level_win_screen.total_text(), UiFormat.score(economy.coins()), "the saved balance")
	assert_eq(economy.coins(), 25, "paid once")
	ui.level_win_screen.next_button().pressed.emit()
	assert_true(game.on_menu() and not game.in_level_mode(), "Next level leaves the attempt")
	assert_true(not ui.level_win_screen.is_open(), "the overlay closes")
	assert_true(ui.levels_open() and ui.level_card_open(), "the map with a start card")
	assert_eq(ui.level_start_screen.level_id(), "1-2", "for 1-2")
	await _wait_until(func() -> bool: return not main.transitioning())
	assert_true(await _start_from_map(main, "1-2"), "1-2 starts from its card")
	assert_true(ui.hud.in_level_mode(), "the level HUD again")
	await _shut_down_main(main)
	return true


# --- The fail path -------------------------------------------------------------

## A fail: no overlay in the sink; the fail overlay with the cause and the
## progress; Shop over it and Back returns to it; Try again plays at once.
func test_fail_overlay_shop_and_try_again() -> bool:
	var economy: Economy = _economy()
	var main: Node = await _boot_main(economy)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	assert_true(await _start_from_menu(main, "1-1"), "1-1 starts")
	await _drop_one(game)
	game._level_pile_lost = true
	await step_physics(1)
	assert_eq(game.state, game.State.SINKING, "the fail sink")
	assert_true(not ui.level_fail_screen.is_open(), "no overlay in the sink")
	main._on_back()
	assert_eq(game.state, game.State.SINKING, "Back is ignored in the sink")
	await _wait_until(func() -> bool: return ui.level_fail_screen.is_open(), 200)
	assert_true(ui.level_fail_screen.is_open() and game.level_over(), "the fail overlay")
	assert_true(not ui.level_win_screen.is_open(), "not the win overlay")
	assert_eq(ui.level_fail_screen.cause_text(), LevelFailScreen.CAUSE_PILE, "the cause line")
	var result: Dictionary = game.level_result()
	assert_eq(ui.level_fail_screen.progress_text(), LevelFailScreen.progress_line(str(result["goal_type"]), int(result["goal_value"]), int(result["goal_target"]), game.balance), "the goal progress")
	# Shop, then Back: the fail overlay again.
	ui.level_fail_screen.shop_button().pressed.emit()
	assert_true(ui.shop_open(), "Shop opens over the fail overlay")
	await tree().process_frame
	main._on_back()
	assert_true(ui.shop_open() and game.level_over(), "the flow owner leaves Back to the Shop")
	assert_true(ui.handle_back(), "the Shop takes Back")
	assert_true(not ui.shop_open() and ui.level_fail_screen.is_open(), "back to the fail overlay")
	# The Shop's own Back button does the same.
	ui.level_fail_screen.shop_button().pressed.emit()
	ui.shop_screen.back_pressed.emit()
	assert_true(not ui.shop_open() and ui.level_fail_screen.is_open() and game.level_over(), "the Shop's Back returns to it too")
	# Try again: a new attempt at once, the overlay gone, the level HUD reset.
	ui.level_fail_screen.try_again_button().pressed.emit()
	assert_eq(game.state, game.State.PLAYING, "Try again plays at once")
	assert_true(game.in_level_mode() and not ui.level_fail_screen.is_open(), "the same level, no overlay")
	assert_true(ui.hud.in_level_mode() and ui.hud.drops_chip_visible(), "the level HUD")
	assert_eq(ui.hud.drops_text(), str(int(game.levels().level("1-1")["drops_max"])), "a full budget")
	assert_eq(ProgressStore.load_from(Balance.load_default(), _progress_path).attempts("1-1"), 2, "two attempts")
	await _shut_down_main(main)
	return true


## Try again on the win overlay replays the level for stars.
func test_win_overlay_try_again() -> bool:
	var economy: Economy = _economy()
	var main: Node = await _boot_main(economy)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	assert_true(await _start_from_menu(main, "1-1"), "1-1 starts")
	await _win(main)
	assert_true(ui.level_win_screen.is_open(), "the win overlay")
	ui.level_win_screen.try_again_button().pressed.emit()
	assert_eq(game.state, game.State.PLAYING, "Try again plays at once")
	assert_true(game.in_level_mode() and not ui.level_win_screen.is_open(), "the same level, no overlay")
	await step_physics(int(Engine.physics_ticks_per_second))
	assert_true(not ui.level_win_screen.is_animating(), "the overlay's count-up stopped with it")
	# A replay pays "+0" in grey.
	await _win(main)
	ui.level_win_screen.skip()
	assert_eq(ui.level_win_screen.coin_text(), "+0", "a replay pays nothing")
	assert_true(ui.level_win_screen.coin_is_grey(), "in grey")
	await _shut_down_main(main)
	return true


# --- Home, Levels and Back from both overlays ------------------------------------

func test_home_from_both_overlays() -> bool:
	var economy: Economy = _economy()
	var main: Node = await _boot_main(economy)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	assert_true(await _start_from_menu(main, "1-1"), "1-1 starts")
	await _win(main)
	ui.level_win_screen.home_button().pressed.emit()
	assert_true(game.on_menu() and not game.in_level_mode(), "Home on the win overlay leaves the attempt")
	assert_true(not ui.level_win_screen.is_open(), "the overlay closes")
	await _menu_again(main)
	assert_true(ui.menu_open() and not ui.levels_open(), "the menu, no map")
	assert_true(await _start_from_menu(main, "1-2"), "1-2 starts from the menu")
	await _fail(main)
	ui.level_fail_screen.home_button().pressed.emit()
	assert_true(game.on_menu() and not game.in_level_mode(), "Home on the fail overlay leaves the attempt")
	assert_true(not ui.level_fail_screen.is_open(), "the overlay closes")
	await _menu_again(main)
	assert_true(ui.menu_open() and not ui.levels_open(), "the menu, no map")
	# Play afterwards: the endless HUD.
	ui.menu_screen.play_button().pressed.emit()
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and not main.transitioning())
	assert_true(not game.in_level_mode(), "the endless game")
	assert_true(not ui.hud.in_level_mode() and ui.hud.best_pill_visible(), "the endless HUD: the Best pill")
	assert_true(not ui.hud.goal_pill_visible() and not ui.hud.drops_chip_visible(), "no goal pill, no drops chip")
	await _shut_down_main(main)
	return true


func test_levels_from_both_overlays() -> bool:
	var economy: Economy = _economy()
	var main: Node = await _boot_main(economy)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	assert_true(await _start_from_menu(main, "1-1"), "1-1 starts")
	await _win(main)
	ui.level_win_screen.levels_button().pressed.emit()
	assert_true(game.on_menu() and not game.in_level_mode(), "Levels on the win overlay leaves the attempt")
	assert_true(ui.levels_open() and not ui.level_card_open(), "the map, no card")
	assert_true(not ui.level_win_screen.is_open(), "the overlay closes")
	await _wait_until(func() -> bool: return not main.transitioning())
	assert_true(await _start_from_map(main, "1-2"), "1-2 starts from the map")
	await _fail(main)
	ui.level_fail_screen.levels_button().pressed.emit()
	assert_true(game.on_menu() and not game.in_level_mode(), "Levels on the fail overlay leaves the attempt")
	assert_true(ui.levels_open() and not ui.level_fail_screen.is_open(), "the map")
	await _wait_until(func() -> bool: return not main.transitioning())
	ui.level_map_screen.back_button().pressed.emit()
	assert_true(not ui.levels_open() and ui.menu_open(), "the map's Back reaches the menu")
	await _shut_down_main(main)
	return true


## Android Back (7.7) on the win and the fail overlay goes to the map.
func test_back_on_both_overlays_goes_to_the_map() -> bool:
	var economy: Economy = _economy()
	var main: Node = await _boot_main(economy)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	assert_true(await _start_from_menu(main, "1-1"), "1-1 starts")
	await _win(main)
	await tree().process_frame
	main._on_back()
	assert_true(game.on_menu() and ui.levels_open() and not ui.level_win_screen.is_open(), "Back on the win overlay: the map")
	assert_true(not ui.level_card_open(), "starts nothing")
	await _wait_until(func() -> bool: return not main.transitioning())
	assert_true(await _start_from_map(main, "1-2"), "1-2 starts")
	await _fail(main)
	await tree().process_frame
	main._on_back()
	assert_true(game.on_menu() and ui.levels_open() and not ui.level_fail_screen.is_open(), "Back on the fail overlay: the map")
	await _wait_until(func() -> bool: return not main.transitioning())
	await _shut_down_main(main)
	return true


# --- Tiers 1 to 3 end to end ------------------------------------------------------

## Every level of tiers 1 to 3 from the map, won in turn: the level HUD in each,
## the win overlay after each, the tier row with its cue on each tier's last
## level, Next level to the next card (3-5's leads to 4-1).
func test_tiers_one_to_three_play_end_to_end() -> bool:
	var economy: Economy = _economy()
	var main: Node = await _boot_main(economy)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	var book: LevelBook = game.levels()
	var tier_coins: PackedInt32Array = game.balance.get_int_array("tier_clear_coins")
	ui.menu_screen.levels_button().pressed.emit()
	assert_true(ui.levels_open(), "the map from the menu")
	var played: int = 0
	for tier: int in range(1, 4):
		var ids: Array[String] = book.tier_ids(tier)
		assert_true(ids.size() > 0, "tier %d has levels" % tier)
		for at: int in ids.size():
			var id: String = str(ids[at])
			var last_of_tier: bool = at == ids.size() - 1
			assert_true(await _start_from_map(main, id), "%s starts from the map" % id)
			if not game.in_level_mode():
				await _shut_down_main(main)
				return true
			assert_true(ui.hud.in_level_mode() and ui.hud.goal_pill_visible() and ui.hud.drops_chip_visible(), "%s: the level HUD" % id)
			game.sound.reset_counts()
			await _win(main)
			assert_true(ui.level_win_screen.is_open(), "%s: the win overlay" % id)
			assert_eq(ui.level_win_screen.tier_row_visible(), last_of_tier, "%s: the tier row only on the tier's last level" % id)
			ui.level_win_screen.skip()
			if last_of_tier:
				assert_eq(ui.level_win_screen.tier_text(), "+%s" % UiFormat.score(tier_coins[tier - 1]), "%s: the tier bonus" % id)
				assert_eq(game.sound.count(SoundStub.CUE_LEVEL_CLEAR), 2, "%s: the tier-clear cue after the count-up" % id)
				assert_true(is_equal_approx(game.sound.last_pitch, 1.15), "%s: at 1.15" % id)
			assert_true(ui.level_win_screen.next_button().visible, "%s: Next level" % id)
			var next_id: String = str(game.level_result().get("next_level_id", ""))
			ui.level_win_screen.next_button().pressed.emit()
			assert_true(ui.levels_open() and ui.level_card_open(), "%s: Next level opens the next card" % id)
			assert_eq(ui.level_start_screen.level_id(), next_id, "%s: for %s" % [id, next_id])
			await _wait_until(func() -> bool: return not main.transitioning())
			played += 1
	assert_eq(played, 15, "fifteen levels played")
	var saved: ProgressStore = ProgressStore.load_from(Balance.load_default(), _progress_path)
	for tier: int in range(1, 4):
		assert_true(saved.is_tier_paid(tier), "tier %d is cleared and paid" % tier)
	assert_eq(ui.level_start_screen.level_id(), "4-1", "3-5's Next level opens 4-1")
	await _shut_down_main(main)
	return true
