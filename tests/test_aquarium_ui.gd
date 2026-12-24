extends TestCase
## M4-A3 (SOU-179, m4-design.md 3, 4, 11.1; AC-1 to AC-4, AC-8 to AC-18, AC-22, AC-23):
## the Aquarium button and its dot, the screen at 1080 x 1920, 2400 and 2640, the
## cards and their states, the tank's one-finger rules, the message toast, the sounds
## (checked with the `SoundStub` cue counter) and the win overlay's Trophy row.
## `UiRoot` runs on its own with a temporary progress file.

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]

var SETTINGS_PATH: String = unique_user_path("test_aquarium_ui_settings.cfg")
var PROGRESS_PATH: String = unique_user_path("test_aquarium_ui_progress.cfg")

var _ui: UiRoot = null
var _economy: Economy = null
var _settings: SettingsStore = null
var _original_size: Vector2i = Vector2i.ZERO


## These sample the entry or a tween over process frames (see TestCase.real_time_tests).
func real_time_tests() -> Array[String]:
	return [
		"test_the_menu_button_opens_the_aquarium_after_the_entry_and_back_returns",
		"test_the_coin_pill_counts_down_and_the_toast_floats_up",
	]


func _remove_files() -> void:
	for path: String in [SETTINGS_PATH, PROGRESS_PATH, PROGRESS_PATH + ".bak", PROGRESS_PATH + ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _start(coins: int) -> UiRoot:
	_remove_files()
	var balance: Balance = Balance.load_default()
	_economy = Economy.new(ProgressStore.load_from(balance, PROGRESS_PATH), balance)
	_economy.grant_start_inventory()
	_economy.store.coins = coins
	_economy.store.save()
	_settings = SettingsStore.load_from(SETTINGS_PATH)
	_ui = (load(UI_SCENE) as PackedScene).instantiate() as UiRoot
	_ui.setup(_settings, null, _economy)
	_original_size = tree().root.size
	tree().root.add_child(_ui)
	await tree().process_frame
	return _ui


func _stop() -> bool:
	tree().root.size = _original_size
	if _ui != null:
		tree().root.remove_child(_ui)
		_ui.free()
		_ui = null
	_remove_files()
	return true


func _resize(size: Vector2i) -> void:
	tree().root.size = size
	await step_physics(24)
	await tree().process_frame
	await tree().process_frame


## Opens the aquarium straight over a hidden menu (no entry to wait for).
func _open() -> AquariumScreen:
	_ui.open_aquarium()
	await step_physics(24)
	await tree().process_frame
	return _ui.aquarium_screen


func _card(item_id: String, tab: int) -> DecorCard:
	var screen: AquariumScreen = _ui.aquarium_screen
	screen.select_tab(tab)
	return screen.card_for(item_id)


func _press(card: DecorCard) -> void:
	card.pressed.emit()


func _saved() -> ProgressStore:
	return ProgressStore.load_from(Balance.load_default(), PROGRESS_PATH)


func _centre_of(tank: AquariumTank, index: int) -> Vector2:
	var node: Control = tank.item_node(index)
	return node.position - Vector2(0.0, tank.canvas_scale() * 60.0)


# --- AC-1, AC-2: the menu button and the way back -----------------------------------------

func test_the_menu_button_opens_the_aquarium_after_the_entry_and_back_returns() -> bool:
	await _start(0)
	_ui.show_menu(0, false)
	await step_physics(2)
	assert_true(not _ui.menu_accepts_input(), "the entry is running")
	_ui.menu_screen.aquarium_button().pressed.emit()
	assert_true(not _ui.aquarium_open(), "a press during the entry is lost, not queued")
	for _frame: int in range(80):
		if _ui.menu_accepts_input():
			break
		await step_physics(1)
	await tree().process_frame
	var seen: Array[int] = [0]
	_ui.menu_aquarium_pressed.connect(func() -> void: seen[0] += 1)
	_ui.menu_screen.aquarium_button().pressed.emit()
	assert_eq(seen[0], 1, "the button is re-emitted once the menu accepts input")
	assert_true(_ui.aquarium_open(), "the aquarium opens over the menu")
	assert_true(not _ui.menu_accepts_input(), "the menu ignores input under it")
	assert_true(not _ui.hud.visible or not _ui.hud.is_visible_in_tree(), "no game is on screen")
	assert_true(not _ui.overlay_open(), "it is not an overlay of a game (Pause, Settings, Game Over)")
	# Android Back with an item selected deselects first, the next leaves (4.5).
	_economy.store.coins = 200
	var tank: AquariumTank = _ui.aquarium_screen.tank()
	_press(_card("fan_coral", 1))
	assert_true(tank.selected_index() >= 0, "the bought item is selected")
	assert_true(_ui.handle_back(), "Back is taken")
	assert_true(tank.selected_index() < 0 and _ui.aquarium_open(), "the first Back deselects")
	assert_true(_ui.handle_back(), "Back is taken again")
	assert_true(not _ui.aquarium_open(), "the next Back leaves")
	assert_true(_ui.menu_open(), "the menu is still there")
	await tree().process_frame
	return _stop()


func test_the_aquarium_button_has_a_gold_dot_while_an_earned_trophy_is_unseen() -> bool:
	await _start(0)
	_ui.show_menu(0, false)
	await step_physics(2)
	var menu: MainMenuScreen = _ui.menu_screen
	assert_true(not menu.aquarium_new_visible(), "no dot on a new install")
	_economy.store.tiers_paid = 1
	_ui.show_menu(0, false)
	await step_physics(2)
	assert_true(menu.aquarium_new_visible(), "a trophy was earned and not seen: the dot is lit")
	_ui.open_aquarium()
	await step_physics(2)
	assert_true(not menu.aquarium_new_visible(), "the dot clears after that open")
	assert_eq(_ui.aquarium_screen.tank().aquarium.placed_count("trophy_1"), 1, "the trophy is on the sand")
	assert_eq(_ui.aquarium_screen.sound().count("decor_place"), 0, "the auto-placement plays no cue (audio spec 3.1)")
	_ui.close_aquarium()
	assert_true(not menu.aquarium_new_visible(), "still clear after leaving")
	return _stop()


# --- AC-3: the screen at the sizes ------------------------------------------------------------

## SOU-231 (phase2-design.md 7, row "test_aquarium_ui.gd 151 to 182"): was "tank at x 64,
## 952 wide, >= 560 tall; order; strip >= 70 % of H; tabs >= 96" at three sizes. Now the
## rectangles of the table of 2.2 (+/- 2) at the 8 sizes (1440 x 1920 and the insets
## added); the rest (order, six tabs of at least 132 px on screen, Back at least 136
## tall and clear of the bottom edge, cards 232 x 280) is kept.
const TABLE_SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]
const TABLE_INSETS: Array[Vector2] = [Vector2.ZERO, Vector2(120.0, 60.0)]
## 2.2, by "height/top inset": [tank top, tank bottom, tabs top, strip top, bar top].
const TABLE: Dictionary = {
	"1920/0": [168.0, 1244.0, 1268.0, 1424.0, 1728.0],
	"1920/120": [288.0, 1184.0, 1208.0, 1364.0, 1668.0],
	"2400/0": [168.0, 1724.0, 1748.0, 1904.0, 2208.0],
	"2400/120": [288.0, 1664.0, 1688.0, 1844.0, 2148.0],
	"2640/0": [168.0, 1964.0, 1988.0, 2144.0, 2448.0],
	"2640/120": [288.0, 1904.0, 1928.0, 2084.0, 2388.0],
}


func test_the_screen_fits_the_table_of_2_2_at_the_eight_sizes() -> bool:
	await _start(300)
	await _open()
	var screen: AquariumScreen = _ui.aquarium_screen
	for size: Vector2i in TABLE_SIZES:
		for insets: Vector2 in TABLE_INSETS:
			await _resize(size)
			screen.set_insets(insets.x, insets.y)
			await step_physics(4)
			await tree().process_frame
			var tag: String = "%dx%d T%d/B%d" % [size.x, size.y, int(insets.x), int(insets.y)]
			var height: float = float(size.y)
			var row: Array = TABLE["%d/%d" % [size.y, int(insets.x)]]
			var shift: float = float(size.x) * 0.5 - 540.0
			var tank: Rect2 = screen.tank().get_global_rect()
			var tabs: Rect2 = screen.tabs_row().get_global_rect()
			var strip: Rect2 = screen.strip().get_global_rect()
			var bar: Rect2 = screen.back_button().get_global_rect()
			var pill: Rect2 = screen.coin_pill().get_global_rect()
			assert_true(absf(tank.size.x - 952.0) <= 2.0 and absf(tank.position.x - (64.0 + shift)) <= 2.0, "%s: the tank is 952 wide at cx - 476 (%s)" % [tag, tank])
			assert_true(absf(tank.position.y - float(row[0])) <= 2.0 and absf(tank.end.y - float(row[1])) <= 2.0, "%s: the tank is %s to %s (%s)" % [tag, row[0], row[1], tank])
			assert_true(absf(tabs.position.y - float(row[2])) <= 2.0 and absf(tabs.size.y - 136.0) <= 2.0, "%s: the tabs start at %s (%s)" % [tag, row[2], tabs])
			assert_true(absf(strip.position.y - float(row[3])) <= 2.0 and absf(strip.size.y - 280.0) <= 2.0, "%s: the strip starts at %s (%s)" % [tag, row[3], strip])
			assert_true(absf(bar.position.y - float(row[4])) <= 2.0 and absf(bar.size.y - 136.0) <= 2.0, "%s: the bar starts at %s (%s)" % [tag, row[4], bar])
			assert_true(tank.end.y <= tabs.position.y and tabs.end.y <= strip.position.y and strip.end.y <= bar.position.y, "%s: tank, tabs, strip, bar from top to bottom with no overlap" % tag)
			assert_true(pill.end.y <= tank.position.y, "%s: the coin pill is above the tank" % tag)
			assert_eq(screen.tab_buttons().size(), 6, "%s: six tabs" % tag)
			for button: Button in screen.tab_buttons():
				var rect: Rect2 = button.get_global_rect()
				assert_true(rect.size.x >= 132.0 and rect.size.y >= 132.0, "%s: a tab is at least 132 px (%s)" % [tag, rect.size])
				assert_true(Rect2(Vector2.ZERO, Vector2(float(size.x), height)).encloses(rect), "%s: a tab is on screen" % tag)
			assert_true(bar.size.y >= 136.0 - 0.5, "%s: Back is at least 136 px tall (%.0f)" % [tag, bar.size.y])
			assert_true(height - bar.end.y >= 32.0 - 0.5, "%s: the bar keeps clear of the bottom edge" % tag)
			for card: DecorCard in screen.cards():
				var rect: Rect2 = card.get_global_rect()
				assert_true(absf(rect.size.x - 232.0) <= 1.0 and absf(rect.size.y - 280.0) <= 1.0, "%s: a card is 232 x 280 (%s)" % [tag, rect.size])
	screen.set_insets(0.0, 0.0)
	await _resize(Vector2i(1080, 1920))
	return _stop()


func test_the_bar_shows_back_or_put_away_and_done_and_the_extra_height_goes_to_the_tank() -> bool:
	await _start(300)
	await _open()
	var screen: AquariumScreen = _ui.aquarium_screen
	assert_true(screen.back_button().visible and not screen.put_away_button().visible and not screen.done_button().visible, "nothing selected: Back only")
	_press(_card("fan_coral", 1))
	assert_true(not screen.back_button().visible and screen.put_away_button().visible and screen.done_button().visible, "an item selected: Put away and Done")
	await step_physics(4)
	await tree().process_frame
	var put_away: Rect2 = screen.put_away_button().get_global_rect()
	var done: Rect2 = screen.done_button().get_global_rect()
	assert_true(put_away.end.x <= done.position.x, "Put away on the left, Done on the right")
	assert_true(put_away.size.y >= 136.0 - 0.5 and done.size.y >= 136.0 - 0.5, "both at least 136 px tall")
	screen.done_button().pressed.emit()
	assert_true(screen.tank().selected_index() < 0, "Done deselects")
	assert_true(screen.back_button().visible and not screen.done_button().visible, "and the bar is Back again")
	await _resize(Vector2i(1080, 1920))
	var tall: float = screen.tank().get_global_rect().size.y
	await _resize(Vector2i(1080, 2640))
	# SOU-231 (phase2-design.md 7, row "test_aquarium_ui.gd 202 to 204"): was "> tall + 500";
	# the stack hangs from S_bot, so the tank takes all 720 px (2.2: 1076 to 1796).
	var grown: float = screen.tank().get_global_rect().size.y - tall
	assert_true(absf(grown - 720.0) <= 2.0, "on a taller screen all the extra height goes to the tank (%.0f)" % grown)
	await _resize(Vector2i(1080, 1920))
	return _stop()


# --- AC-8 to AC-11, AC-22, AC-23: cards ----------------------------------------------------------

func test_one_tap_on_a_card_buys_places_selects_and_plays_the_cues() -> bool:
	await _start(100)
	var screen: AquariumScreen = await _open()
	assert_eq(screen.current_tab(), 0, "the first tab is Plants")
	var card: DecorCard = screen.card_for("seagrass")
	assert_true(card != null, "the Seagrass card is on the Plants tab")
	assert_eq(card.state, Aquarium.CardState.BUYABLE, "buyable")
	assert_eq(card.bottom_text(), "30", "the price")
	assert_eq(card.count_text(), "0/3", "owned 0/3")
	_press(card)
	assert_eq(_economy.coins(), 70, "balance 70")
	assert_eq(card.count_text(), "1/3", "owned 1/3")
	var tank: AquariumTank = screen.tank()
	assert_true(tank.selected_index() >= 0, "the new copy is selected")
	assert_true(tank.outline_visible(tank.selected_index()), "with the gold outline")
	assert_true(card.dot_visible(), "the in-tank dot shows")
	var saved: ProgressStore = _saved()
	assert_eq(saved.coins, 70, "the file shows the new balance before the next frame")
	assert_eq(saved.owned_count("seagrass"), 1, "own_seagrass=1")
	assert_eq(saved.placed_count_of("seagrass"), 1, "and the placement")
	var sound: SoundStub = screen.sound()
	assert_eq(sound.count("decor_place"), 1, "decor_place plays once on a buy")
	assert_eq(sound.count("coin"), 1, "and coin once")
	assert_eq(sound.last_cue, "coin", "coin after decor_place")
	assert_true(is_equal_approx(sound.last_pitch, 1.25), "coin at pitch 1.25")
	assert_true(not screen.find_children("*", "ConfirmationDialog", true, false).size() > 0, "no confirm")
	return _stop()


func test_the_coin_pill_counts_down_and_the_toast_floats_up() -> bool:
	await _start(100)
	var screen: AquariumScreen = await _open()
	assert_eq(screen.coin_pill().balance_value(), 100, "the pill shows the balance")
	_press(_card("seagrass", 0))
	assert_eq(screen.coin_pill().balance_value(), 70, "it counts to the new balance")
	assert_true(screen.coin_pill().is_counting(), "over 0.3 s")
	await step_physics(40)
	assert_eq(screen.coin_pill().text(), "70", "and shows it")
	screen.show_message("Tank is full")
	await tree().process_frame
	var toasts: Array[Node] = screen.find_children("*", "MessageToast", true, false)
	assert_eq(toasts.size(), 1, "one toast")
	var toast: MessageToast = toasts[0] as MessageToast
	assert_eq(toast.message(), "Tank is full", "the message")
	assert_true(toast.mouse_filter == Control.MOUSE_FILTER_IGNORE, "it ignores touches")
	var start_y: float = toast.position.y
	await step_physics(50)
	if is_instance_valid(toast):
		assert_true(toast.position.y < start_y or toast.modulate.a < 1.0, "it floats up and fades")
	screen.show_message("This message is far too long to show")
	await tree().process_frame
	var long: MessageToast = screen.find_children("*", "MessageToast", true, false).back() as MessageToast
	assert_true(long.message().length() <= 24, "at most 24 characters (%d)" % long.message().length())
	return _stop()


func test_a_card_that_cannot_be_afforded_is_greyed_shakes_and_changes_nothing() -> bool:
	await _start(29)
	var screen: AquariumScreen = await _open()
	var card: DecorCard = screen.card_for("seagrass")
	assert_eq(card.state, Aquarium.CardState.CANT_AFFORD, "can't afford")
	assert_true(card.is_greyed(), "greyed")
	assert_eq(card.price_colour(), UiTokens.COIN_SHORT, "price in the short colour")
	_press(card)
	assert_true(card.is_shaking(), "the card shakes")
	assert_eq(_economy.coins(), 29, "nothing spent")
	assert_eq(screen.rules().placement_count(), 0, "nothing placed")
	assert_eq(screen.sound().count("decor_place"), 0, "and no cue")
	_economy.store.coins = 500
	for _copy: int in range(3):
		_press(screen.card_for("seagrass"))
	var full: DecorCard = screen.card_for("seagrass")
	assert_true(full.check_visible(), "three of three: a check")
	var coins: int = _economy.coins()
	_press(full)
	assert_eq(_economy.coins(), coins, "a tap does nothing")
	return _stop()


func test_a_copy_in_storage_shows_the_place_badge_and_is_placed_free() -> bool:
	await _start(500)
	var screen: AquariumScreen = await _open()
	_press(screen.card_for("seagrass"))
	screen.put_away_button().pressed.emit()
	var card: DecorCard = screen.card_for("seagrass")
	assert_true(card.place_badge_visible() and card.bottom_text() == "Place", "the place badge shows in place of the price")
	var coins: int = _economy.coins()
	var before: int = screen.sound().count("decor_place")
	_press(card)
	assert_eq(_economy.coins(), coins, "free")
	assert_eq(screen.sound().count("decor_place"), before + 1, "decor_place plays")
	assert_true(is_equal_approx(screen.sound().last_pitch, 1.0), "at pitch 1.0")
	assert_true(screen.tank().selected_index() >= 0, "and the copy is selected")
	return _stop()


func test_a_full_tank_shakes_shows_the_toast_and_spends_nothing_but_a_backdrop_is_still_bought() -> bool:
	await _start(99999)
	var screen: AquariumScreen = await _open()
	# SOU-185 (m5 7.2): was `tiers_paid = 63` (six tiers); every trophy is now 255.
	_economy.store.tiers_paid = 255
	screen.rules().place_new_trophies()
	var placed: int = 0
	for item_id: String in ["pebbles", "seagrass", "starfish", "kelp", "spiral_shell", "bubble_stream"]:
		for _copy: int in range(3):
			if placed < 16 and int(screen.rules().tap_card(item_id)["tap"]) == Aquarium.Tap.BOUGHT_AND_PLACED:
				placed += 1
	screen.tank().refresh()
	assert_eq(screen.rules().placed_decor_count(), 16, "16 placed")
	var card: DecorCard = _card("fan_coral", 1)
	var coins: int = _economy.coins()
	_press(card)
	assert_true(screen.tank().is_shaking(), "the tank shakes")
	await tree().process_frame
	var toasts: Array[Node] = screen.find_children("*", "MessageToast", true, false)
	assert_true(not toasts.is_empty() and (toasts.back() as MessageToast).message() == "Tank is full", "the toast says Tank is full")
	assert_eq(_economy.coins(), coins, "nothing spent")
	var backdrop: DecorCard = _card("sunset_reef", 4)
	_press(backdrop)
	assert_eq(screen.rules().active_backdrop(), "sunset_reef", "a backdrop is still bought and made active")
	return _stop()


# --- AC-12, AC-13, AC-15: the tank -------------------------------------------------------------------

func test_a_drag_lifts_the_item_moves_it_and_saves_at_the_drop() -> bool:
	await _start(500)
	var screen: AquariumScreen = await _open()
	var tank: AquariumTank = screen.tank()
	_press(_card("glow_jelly", 3))
	var index: int = tank.selected_index()
	tank.deselect()
	var start: Vector2 = tank.item_node(index).position
	tank.touch_down(start)
	assert_eq(tank.selected_index(), index, "touch-down selects")
	assert_true(not tank.is_dragging(), "a touch alone is no drag")
	var wish: Vector2 = Vector2(300.0, 400.0)
	tank.touch_move(wish)
	assert_true(tank.is_dragging(), "the finger moved: a drag")
	var held: Control = tank.item_node(index)
	assert_true(is_equal_approx(held.scale.x, 1.08), "held at 1.08 times")
	assert_true(absf(held.position.y - (wish.y - 60.0)) <= 2.0, "a water item is drawn 60 px above the touch (%.1f)" % held.position.y)
	# A second finger is ignored while one holds the item (it is never emulated as a mouse
	# button; a stray second touch-down changes nothing).
	tank.touch_down(Vector2(10.0, 10.0))
	assert_true(tank.is_dragging() and tank.selected_index() == index, "a second finger changes nothing")
	var before: int = screen.sound().count("decor_place")
	tank.touch_up(wish)
	assert_true(not tank.is_dragging(), "the drop ends the drag")
	assert_eq(screen.sound().count("decor_place"), before + 1, "decor_place plays at the drop")
	assert_true(is_equal_approx(screen.sound().last_pitch, 0.9), "at pitch 0.9")
	var saved: Dictionary = {}
	for placement: Dictionary in _saved().placements():
		if placement["id"] == "glow_jelly":
			saved = placement
	var expected: Vector2 = tank.to_thousandths(Vector2(300.0, 340.0))
	assert_true(absf(float(saved["x"]) - expected.x) <= 2.0 and absf(float(saved["y"]) - expected.y) <= 2.0, "the place is saved at the drop (%s vs %s)" % [saved, expected])
	return _stop()


func test_a_floor_item_keeps_its_y_on_the_sand_and_stays_inside_the_tank() -> bool:
	await _start(500)
	var screen: AquariumScreen = await _open()
	var tank: AquariumTank = screen.tank()
	_press(_card("mossy_rock", 2))
	var index: int = tank.selected_index()
	var node: Control = tank.item_node(index)
	var sand_y: float = node.position.y
	tank.touch_down(node.position - Vector2(0.0, 20.0))
	tank.touch_move(Vector2(-300.0, 100.0))
	assert_true(is_equal_approx(tank.item_node(index).position.y, sand_y - 60.0), "the picture rides 60 px above the sand while held")
	tank.touch_up(Vector2(-300.0, 100.0))
	var placement: Dictionary = screen.rules().placement_at(index)
	assert_eq(int(placement["y"]), Aquarium.FLOOR_Y, "y stays on the sand")
	assert_eq(int(placement["x"]), 100, "x is clamped so the 20 %% wide rock stays inside")
	assert_true(is_equal_approx(tank.item_node(index).position.y, sand_y), "and it is back on the sand")
	return _stop()


func test_a_tap_on_empty_water_slides_the_selected_item_and_does_nothing_with_none_selected() -> bool:
	await _start(500)
	var screen: AquariumScreen = await _open()
	var tank: AquariumTank = screen.tank()
	_press(_card("fan_coral", 1))
	var index: int = tank.selected_index()
	var before: Dictionary = screen.rules().placement_at(index)
	var target: Vector2 = Vector2(tank.size.x * 0.85, tank.size.y * 0.3)
	tank.touch_down(target)
	tank.touch_up(target)
	var after: Dictionary = screen.rules().placement_at(index)
	assert_true(int(after["x"]) > int(before["x"]) or int(before["x"]) >= 840, "the item slides to the tapped x")
	assert_true(absf(float(after["x"]) - 850.0) <= 2.0, "at x 85 %% (%s)" % after)
	assert_eq(int(after["y"]), Aquarium.FLOOR_Y, "and stays on the sand")
	var moved_to: Dictionary = _saved().placements()[0]
	assert_eq(int(moved_to["x"]), int(after["x"]), "saved")
	assert_eq(screen.sound().count("decor_place"), 1, "the slide is silent (only the buy played)")
	await step_physics(24)
	tank.deselect()
	var x_now: int = int(screen.rules().placement_at(index)["x"])
	tank.touch_down(Vector2(tank.size.x * 0.1, tank.size.y * 0.3))
	tank.touch_up(Vector2(tank.size.x * 0.1, tank.size.y * 0.3))
	assert_eq(int(screen.rules().placement_at(index)["x"]), x_now, "with nothing selected a tap on empty water does nothing")
	assert_eq(tank.selected_index(), -1, "and selects nothing")
	return _stop()


func test_overlapping_items_select_the_one_drawn_in_front() -> bool:
	await _start(1000)
	var screen: AquariumScreen = await _open()
	var tank: AquariumTank = screen.tank()
	_press(_card("fan_coral", 1))
	var first: int = tank.selected_index()
	_press(_card("brain_coral", 1))
	var second: int = tank.selected_index()
	screen.rules().move(first, 500, 0)
	screen.rules().move(second, 500, 0)
	tank.refresh()
	tank.deselect()
	var point: Vector2 = tank.item_node(second).position - Vector2(0.0, tank.canvas_scale() * 60.0)
	assert_eq(tank.item_at(point), second, "a touch on the overlap picks the one drawn in front (placed last)")
	assert_eq(screen.rules().placement_count(), 2, "both stay")
	return _stop()


# --- SOU-267: the trophy back row (Board 2026-12-24) -----------------------------------------------

const TROPHY_SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1440, 1920)]


## The placement index of every trophy in the tank, by id.
func _trophy_indices(rules: Aquarium) -> Dictionary:
	var found: Dictionary = {}
	for index: int in range(rules.placement_count()):
		var item_id: String = String(rules.placement_at(index)["id"])
		if rules.is_trophy(item_id):
			found[item_id] = index
	return found


func test_eight_auto_placed_trophies_are_drawn_smaller_in_one_row_with_no_picture_overlap() -> bool:
	await _start(0)
	_economy.store.tiers_paid = 255
	var screen: AquariumScreen = await _open()
	var tank: AquariumTank = screen.tank()
	var rules: Aquarium = screen.rules()
	var trophies: Dictionary = _trophy_indices(rules)
	assert_eq(trophies.size(), 8, "eight trophies auto-placed on the open")
	for size: Vector2i in TROPHY_SIZES:
		await _resize(size)
		var rects: Dictionary = {}
		for item_id: String in trophies.keys():
			var index: int = int(trophies[item_id])
			var rect: Rect2 = tank.picture_rect(index)
			rects[item_id] = rect
			var used: Rect2i = DecorArt.used_rect(rules.texture(item_id))
			assert_true(absf(rect.size.x - float(used.size.x) * tank.canvas_scale() * 0.62) <= 0.5, "%s at %s: drawn at 0.62 of the decor scale (%.1f px)" % [item_id, size, rect.size.x])
			var art: TextureRect = tank.item_node(index).get_node("Art") as TextureRect
			assert_true(absf(art.size.x - DecorArt.CANVAS * tank.canvas_scale() * 0.62) <= 0.5, "%s: the picture node follows" % item_id)
			var shadow: TextureRect = tank.item_node(index).get_node("Shadow") as TextureRect
			assert_true(is_equal_approx(shadow.size.x, art.size.x), "%s: and its shadow" % item_id)
			var outline: TextureRect = tank.item_node(index).get_node("Outline/O0") as TextureRect
			assert_true(is_equal_approx(outline.size.x, art.size.x), "%s: and its gold outline" % item_id)
			var base_y: float = tank.item_node(index).position.y
			assert_true(absf(base_y - 0.893 * tank.size.y) <= 1.0, "%s stands at y 893 (%.1f of %.1f)" % [item_id, base_y, tank.size.y])
			assert_true(rect.position.x >= -0.5 and rect.end.x <= tank.size.x + 0.5, "%s inside the tank at %s" % [item_id, size])
		var ids: Array = rects.keys()
		for a: int in range(ids.size()):
			for b: int in range(a + 1, ids.size()):
				var rect_a: Rect2 = rects[ids[a]] as Rect2
				var rect_b: Rect2 = rects[ids[b]] as Rect2
				assert_true(not rect_a.intersects(rect_b), "%s: %s %s and %s %s do not overlap" % [size, ids[a], rect_a, ids[b], rect_b])
	# The hit area and the landing mark follow the smaller picture.
	await _resize(TROPHY_SIZES[0])
	var gate: int = int(trophies["trophy_8"])
	var gate_rect: Rect2 = tank.picture_rect(gate)
	var beside: Vector2 = Vector2(gate_rect.end.x + 12.0, gate_rect.get_center().y)
	assert_true(maxf(gate_rect.size.x, 96.0) * 0.5 + 12.0 < DecorArt.used_rect(rules.texture("trophy_8")).size.x * tank.canvas_scale() * 0.5, "the probe point is inside the old full-size picture")
	assert_eq(tank.item_at(beside), -1, "a tap just beside the smaller trophy hits nothing")
	assert_eq(tank.item_at(gate_rect.get_center()), gate, "a tap on it selects it")
	var mark: Rect2 = tank.mark_rect_for(gate, tank.item_node(gate).position.x)
	assert_true(absf(mark.size.x - maxf(gate_rect.size.x * AquariumTokens.MARK_WIDTH_FACTOR, AquariumTokens.MARK_MIN.x)) <= 0.5, "the landing mark follows (%.1f)" % mark.size.x)
	assert_true(absf(mark.get_center().y - 0.893 * tank.size.y) <= 1.0, "on the back row")
	return _stop()


func test_floor_decor_is_drawn_in_front_of_trophies_and_is_selected_and_dragged_where_they_cross() -> bool:
	await _start(1000)
	_economy.store.tiers_paid = 255
	var screen: AquariumScreen = await _open()
	var tank: AquariumTank = screen.tank()
	var rules: Aquarium = screen.rules()
	_press(_card("mossy_rock", 2))
	var rock: int = tank.selected_index()
	var gate: int = int(_trophy_indices(rules)["trophy_8"])
	rules.move(rock, 566, 0)
	tank.refresh()
	tank.deselect()
	var layer: Control = tank.items_layer()
	assert_true(tank.item_node(rock).get_index() > tank.item_node(gate).get_index(), "the rock is drawn in front of the trophy")
	var overlap: Rect2 = tank.picture_rect(rock).intersection(tank.picture_rect(gate))
	assert_true(overlap.has_area(), "they cross (%s)" % overlap)
	var point: Vector2 = overlap.get_center()
	assert_eq(tank.item_at(point), rock, "a tap where they cross picks the rock in front")
	var gate_before: Dictionary = rules.placement_at(gate)
	tank.touch_down(point)
	assert_eq(tank.selected_index(), rock, "touch-down selects the rock")
	tank.touch_move(point + Vector2(200.0, 0.0))
	assert_true(tank.is_dragging(), "and drags it")
	assert_eq(layer.get_child(layer.get_child_count() - 1), tank.item_node(rock), "held on top")
	tank.touch_up(point + Vector2(200.0, 0.0))
	var moved: Dictionary = rules.placement_at(rock)
	assert_true(int(moved["x"]) > 600, "the rock moved right (%s)" % moved)
	assert_eq(int(moved["y"]), Aquarium.FLOOR_Y, "floor decor stays at 950")
	assert_eq(rules.placement_at(gate), gate_before, "the trophy did not move")
	assert_true(tank.item_node(rock).get_index() > tank.item_node(gate).get_index(), "after the drop the rock is still in front")
	return _stop()


func test_a_dragged_trophy_keeps_its_y_on_the_back_row() -> bool:
	await _start(0)
	_economy.store.tiers_paid = 0b1
	var screen: AquariumScreen = await _open()
	var tank: AquariumTank = screen.tank()
	var rules: Aquarium = screen.rules()
	var index: int = int(_trophy_indices(rules)["trophy_1"])
	var start: Vector2 = tank.picture_rect(index).get_center()
	tank.touch_down(start)
	tank.touch_move(Vector2(tank.size.x * 0.5, tank.size.y * 0.3))
	assert_true(tank.is_dragging(), "dragged")
	tank.touch_up(Vector2(tank.size.x * 0.5, tank.size.y * 0.3))
	var placement: Dictionary = rules.placement_at(index)
	assert_eq(int(placement["y"]), 893, "y stays on the back row")
	assert_true(absf(float(placement["x"]) - 500.0) <= 60.0, "x follows the finger (%s)" % placement)
	assert_true(absf(tank.item_node(index).position.y - 0.893 * tank.size.y) <= 1.0, "drawn back on the row")
	var saved: Dictionary = _saved().placements()[0]
	assert_eq(saved, placement, "saved")
	return _stop()


func test_put_away_shrinks_the_item_keeps_it_owned_and_plays_drop_swap_at_1_1() -> bool:
	await _start(300)
	var screen: AquariumScreen = await _open()
	var tank: AquariumTank = screen.tank()
	_press(_card("fan_coral", 1))
	var coins: int = _economy.coins()
	screen.put_away_button().pressed.emit()
	assert_eq(screen.rules().placed_count("fan_coral"), 0, "out of the tank")
	assert_eq(screen.rules().owned("fan_coral"), 1, "still owned")
	assert_eq(_economy.coins(), coins, "nothing refunded or spent")
	assert_eq(screen.sound().count("drop_swap"), 1, "drop_swap plays once")
	assert_true(is_equal_approx(screen.sound().last_pitch, 1.1), "at pitch 1.1")
	assert_eq(tank.selected_index(), -1, "nothing is selected")
	assert_true(screen.back_button().visible, "the bar is Back again")
	assert_true(screen.card_for("fan_coral").place_badge_visible(), "the card offers to place it again")
	return _stop()


# --- AC-14: backdrops ---------------------------------------------------------------------------------

func test_a_backdrop_tap_crossfades_in_0_3_s_and_plays_ui_tap() -> bool:
	await _start(300)
	var screen: AquariumScreen = await _open()
	var tank: AquariumTank = screen.tank()
	var lagoon: DecorCard = _card("blue_lagoon", 4)
	assert_true(lagoon.has_gold_ring(), "the active backdrop has the gold ring")
	var reef: DecorCard = screen.card_for("sunset_reef")
	assert_eq(reef.bottom_text(), "150", "Sunset Reef costs 150")
	_press(reef)
	assert_eq(_economy.coins(), 150, "bought")
	assert_eq(screen.rules().active_backdrop(), "sunset_reef", "and active")
	assert_true(tank.is_fading(), "a 0.3 s cross-fade")
	assert_eq(screen.sound().count("ui_tap"), 1, "ui_tap")
	assert_eq(screen.sound().count("decor_place"), 0, "a backdrop is not a placed item: no decor_place")
	await step_physics(40)
	assert_true(not tank.is_fading(), "the fade is over")
	_press(screen.card_for("blue_lagoon"))
	assert_eq(screen.rules().active_backdrop(), "blue_lagoon", "an owned one is active at once")
	assert_true(screen.card_for("blue_lagoon").has_gold_ring() and not screen.card_for("sunset_reef").has_gold_ring(), "exactly one ring")
	return _stop()


# --- AC-16 to AC-18: trophies ------------------------------------------------------------------------

func test_a_locked_trophy_card_shows_the_silhouette_a_lock_and_the_tier_and_shakes() -> bool:
	await _start(0)
	var screen: AquariumScreen = await _open()
	var card: DecorCard = _card("trophy_3", 5)
	assert_true(card.silhouette_shown(), "a navy silhouette")
	assert_true(card.lock_visible(), "a lock")
	assert_eq(card.name_text(), "Tier 3", "the tier name")
	assert_eq(card.bottom_text(), "Tide Pools", "and what it is called")
	_press(card)
	assert_true(card.is_shaking(), "a tap shakes it")
	assert_eq(screen.rules().placement_count(), 0, "and changes nothing")
	assert_eq(screen.card_for("trophy_1").state, Aquarium.CardState.LOCKED_TROPHY, "all eight are locked on a new install")
	# SOU-185: was assert_eq(screen.cards().size(), 6, "six trophy cards") (SOU-187 added trophy_7/8 art)
	assert_eq(screen.cards().size(), 8, "eight trophy cards")
	return _stop()


func test_an_earned_trophy_is_on_the_sand_on_the_first_open_and_can_be_put_away_and_placed() -> bool:
	await _start(0)
	_economy.store.tiers_paid = 0b000110
	var screen: AquariumScreen = await _open()
	assert_eq(screen.rules().placed_count("trophy_2"), 1, "trophy 2 is placed")
	assert_eq(screen.rules().placed_count("trophy_3"), 1, "trophy 3 is placed")
	assert_eq(screen.rules().placed_decor_count(), 0, "they do not count toward the 16")
	var card: DecorCard = _card("trophy_2", 5)
	assert_true(card.dot_visible() and not card.lock_visible(), "an owned trophy shows the placed dot, no lock")
	_press(card)
	assert_eq(screen.rules().placed_count("trophy_2"), 0, "a tap takes it away")
	assert_eq(screen.sound().count("drop_swap"), 1, "with the put-away cue")
	_press(screen.card_for("trophy_2"))
	assert_eq(screen.rules().placed_count("trophy_2"), 1, "and places it again, free")
	assert_eq(_economy.coins(), 0, "free")
	assert_eq(screen.sound().count("decor_place"), 1, "with decor_place")
	return _stop()


# --- AC-5, AC-6: residents --------------------------------------------------------------------------------

func test_each_unlocked_book_entry_is_one_resident_drawn_behind_the_decor_and_a_tap_squashes_it() -> bool:
	await _start(0)
	var screen: AquariumScreen = await _open()
	assert_true(screen.tank().resident_sizes().is_empty(), "a new install shows no resident")
	_ui.close_aquarium()
	_economy.unlock_book_entry(2)
	_economy.unlock_book_entry(6)
	_economy.unlock_book_entry(11)
	await _open()
	var tank: AquariumTank = screen.tank()
	assert_eq(tank.resident_sizes(), [11, 6, 2], "one per unlocked entry, larger sizes first (behind)")
	var visual: PieceVisual = tank.resident_node(6)
	assert_true(visual != null, "the size 6 resident is drawn")
	assert_true(tank.get_node("Residents").get_index() < tank.get_node("Items").get_index(), "the residents are behind the decor")
	# SOU-231 (phase2-design.md 7, row "test_aquarium_ui.gd 531 to 533"): was "the blue
	# whale is 0.25 to 0.45 of the tank wide" (its bubble). Now its body is 219 px wide
	# (+/- 10 %) and its bubble layers are hidden.
	var whale_body: Rect2 = tank.resident_body_rect(11)
	assert_true(absf(whale_body.size.x - 219.0) <= 21.9, "the blue whale's body is 219 px wide (%.0f)" % whale_body.size.x)
	var whale: PieceVisual = tank.resident_node(11)
	assert_true(not (whale.get_node("Squash/BubbleBack") as CanvasItem).visible and not (whale.get_node("Squash/BubbleFront") as CanvasItem).visible, "its bubble layers are hidden")
	var point: Vector2 = tank.resident_body_rect(6).get_center()
	var taps: int = screen.sound().count("ui_tap")
	tank.touch_down(point)
	tank.touch_up(point)
	assert_eq(screen.sound().count("ui_tap"), taps + 1, "ui_tap plays")
	assert_true(is_equal_approx(screen.sound().last_pitch, 1.0 + 6.0 * 0.04), "at 1.0 + size x 0.04")
	assert_eq(tank.selected_index(), -1, "a resident tap selects nothing")
	assert_true(not tank.find_children("*", "BubbleBurst", true, false).is_empty(), "with bubbles")
	_ui.close_aquarium()
	return _stop()


func test_residents_swim_the_same_way_twice_and_stand_still_under_reduce_motion() -> bool:
	await _start(0)
	_economy.unlock_book_entry(4)
	var screen: AquariumScreen = await _open()
	var tank: AquariumTank = screen.tank()
	var visual: PieceVisual = tank.resident_node(4)
	# SOU-231 (phase2-design.md 7, row "test_aquarium_ui.gd 546 to 561"): was the bubble
	# centre on the lane; now the body centre at 0.207 of the water (+/- 0.03).
	var lane: float = float(screen.rules().resident_layout(4)["lane"])
	assert_true(is_equal_approx(lane, 0.207), "size 4's lane is 0.207")
	var body_y: float = tank.resident_body_rect(4).get_center().y / tank.water_height()
	assert_true(absf(body_y - lane) <= 0.03, "size 4's body centre swims on its lane (%.3f)" % body_y)
	tank.reduce_motion = true
	tank._time = 0.0
	tank._process(0.5)
	var first: Vector2 = visual.position
	tank._process(3.0)
	assert_eq(visual.position, first, "Reduce Motion: it stands still")
	tank.reduce_motion = false
	return _stop()


# --- AC-16: the win overlay ------------------------------------------------------------------------------

func test_the_win_overlay_shows_the_trophy_row_only_when_a_tier_was_just_completed() -> bool:
	await _start(0)
	var win: LevelWinScreen = _ui.level_win_screen
	win.show_win("2-5", 7, 7, 60, 40, 7, 100, false)
	assert_true(win.tier_row_visible(), "the tier row shows")
	assert_true(win.trophy_row_visible(), "the Trophy row shows with it")
	assert_eq(win.trophy_text(), "Trophy", "the word Trophy")
	assert_true(win.trophy_picture().texture != null, "and the trophy's small picture")
	win.show_win("2-4", 7, 0, 20, 0, 7, 100, false)
	assert_true(not win.trophy_row_visible() and not win.tier_row_visible(), "a clear that completes no tier shows none")
	win.show_win("2-5", 7, 0, 0, 0, 7, 100, false)
	assert_true(not win.trophy_row_visible(), "a replay of the tier's last level shows none")
	win.show_daily_win("daily", 40, 100, false)
	assert_true(not win.trophy_row_visible(), "the daily win shows none")
	win.close()
	return _stop()


# --- AC-23: sound off -------------------------------------------------------------------------------------

func test_sound_off_silences_every_cue_of_the_aquarium() -> bool:
	await _start(500)
	_settings.sound = false
	var screen: AquariumScreen = await _open()
	_press(screen.card_for("seagrass"))
	screen.put_away_button().pressed.emit()
	assert_eq(screen.sound().count("decor_place"), 0, "decor_place does not play")
	assert_eq(screen.sound().count("coin"), 0, "nor coin")
	assert_eq(screen.sound().count("drop_swap"), 0, "nor drop_swap")
	_settings.sound = true
	return _stop()


# --- Round 2 (Board): real screen touches on the cards, and the menu label -------------------------------

## A real finger on `at` (canvas pixels): press, optional small jitter, release, through the
## engine's input path (`Input.parse_input_event`), as test_acceptance_touch.gd does.
func _finger(at: Vector2, jitter: Vector2 = Vector2.ZERO) -> void:
	var viewport: Viewport = tree().root
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.position = viewport.get_final_transform() * at
	touch.index = 0
	touch.pressed = true
	Input.parse_input_event(touch)
	await tree().process_frame
	await tree().process_frame
	if jitter != Vector2.ZERO:
		var drag: InputEventScreenDrag = InputEventScreenDrag.new()
		drag.position = viewport.get_final_transform() * (at + jitter)
		drag.relative = jitter
		drag.index = 0
		Input.parse_input_event(drag)
		await tree().process_frame
		await tree().process_frame
	var lift: InputEventScreenTouch = InputEventScreenTouch.new()
	lift.position = viewport.get_final_transform() * (at + jitter)
	lift.index = 0
	lift.pressed = false
	Input.parse_input_event(lift)
	await tree().process_frame
	await tree().process_frame


func test_a_short_real_touch_on_a_decor_card_buys_and_places_even_with_finger_jitter() -> bool:
	await _start(1000)
	var screen: AquariumScreen = await _open()
	var card: DecorCard = _card("starfish", 2)
	await tree().process_frame
	await _finger(card.get_global_rect().get_center())
	assert_eq(_economy.coins(), 965, "a clean tap on the Starfish card buys it (35)")
	assert_eq(screen.rules().placed_count("starfish"), 1, "and places it")
	assert_true(screen.tank().selected_index() >= 0, "and selects it")
	var castle: DecorCard = _card("coral_castle", 1)
	await tree().process_frame
	await _finger(castle.get_global_rect().get_center(), Vector2(3.0, 2.0))
	assert_eq(_economy.coins(), 515, "a tap with 3 px of jitter buys the Coral castle (450)")
	assert_eq(screen.rules().placed_count("coral_castle"), 1, "and places it")
	assert_eq(screen.sound().count("decor_place"), 2, "decor_place played for both")
	return _stop()


func test_a_real_touch_on_a_backdrop_card_still_works_and_the_strip_scrolls_on_a_swipe() -> bool:
	await _start(1000)
	var screen: AquariumScreen = await _open()
	var card: DecorCard = _card("sunset_reef", 4)
	await tree().process_frame
	await _finger(card.get_global_rect().get_center())
	assert_eq(screen.rules().active_backdrop(), "sunset_reef", "a backdrop tap buys and activates it")
	assert_eq(screen.strip().scroll_deadzone, UiTokens.AQUA_SWIPE_DEADZONE, "the strip has a swipe dead zone")
	return _stop()


func test_the_menu_row_labels_fit_their_buttons_at_the_three_sizes() -> bool:
	await _start(0)
	_ui.show_menu(0, false)
	for _frame: int in range(60):
		if _ui.menu_accepts_input():
			break
		await step_physics(1)
	var menu: MainMenuScreen = _ui.menu_screen
	for size: Vector2i in SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		for button: Button in [menu.shop_button(), menu.book_button(), menu.aquarium_button(), menu.settings_button()]:
			var style: StyleBox = button.get_theme_stylebox("normal")
			var room: float = button.size.x - style.get_margin(SIDE_LEFT) - style.get_margin(SIDE_RIGHT)
			var font: Font = button.get_theme_font("font")
			var wide: float = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, button.get_theme_font_size("font_size")).x
			assert_true(wide <= room, "%s: the label %s is not cut (%.0f of %.0f px)" % [tag, button.text, wide, room])
		assert_true(menu.aquarium_button().text == "Aquarium" or menu.aquarium_button().text == "Tank", "%s: Aquarium or Tank" % tag)
	await _resize(Vector2i(1080, 1920))
	return _stop()


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
