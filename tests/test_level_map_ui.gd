extends TestCase
## M3-08 (SOU-161, m3-design.md 7.1 to 7.3, 7.7, 7.8; M3-AC-45, 46, 47, 51, 52 for the
## parts this task builds): the menu's Levels button, the level map with its tier panels
## and nodes, the start card, the Android Back steps and the level-mode Pause. `UiRoot`
## runs on its own with a temporary progress file, so nothing touches the player's
## `user://progress.cfg`. Starting a level (M3-10), the HUD and the overlays (M3-09) are
## not here.

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]

## Per-run test files (SOU-168): every checkout shares one `user://` folder.
var SETTINGS_PATH: String = unique_user_path("test_level_map_settings.cfg")
var PROGRESS_PATH: String = unique_user_path("test_level_map_progress.cfg")

var _ui: UiRoot = null
var _economy: Economy = null
var _original_size: Vector2i = Vector2i.ZERO


## The menu entry and the node shake are sampled over process frames (see
## TestCase.real_time_tests).
func real_time_tests() -> Array[String]:
	return [
		"test_the_levels_button_shows_the_star_total_the_focus_order_and_the_entry_time",
		"test_a_locked_node_shakes_and_does_nothing_and_an_open_or_cleared_node_is_chosen",
	]


func _remove_files() -> void:
	for path: String in [SETTINGS_PATH, PROGRESS_PATH, PROGRESS_PATH + ".bak", PROGRESS_PATH + ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## A UiRoot over a fresh progress file. `unlocked` is the level index that is open and
## `stars` maps level ids to their stars masks.
func _start(unlocked: int, stars: Dictionary) -> UiRoot:
	_remove_files()
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, PROGRESS_PATH)
	store.unlocked = unlocked
	store.level_stars = stars.duplicate()
	_economy = Economy.new(store, balance)
	_ui = (load(UI_SCENE) as PackedScene).instantiate() as UiRoot
	_ui.setup(SettingsStore.load_from(SETTINGS_PATH), null, _economy)
	_original_size = tree().root.size
	tree().root.add_child(_ui)
	await tree().process_frame
	return _ui


func _stop() -> void:
	tree().root.size = _original_size
	if _ui != null:
		tree().root.remove_child(_ui)
		_ui.free()
		_ui = null
	_remove_files()


func _resize(size: Vector2i) -> void:
	tree().root.size = size
	# Long enough for a screen's 0.24 s pop to end: a rectangle read mid-pop is scaled.
	await step_physics(24)
	await tree().process_frame
	await tree().process_frame


func _open_menu() -> void:
	_ui.show_menu(0, false)
	for _frame: int in range(80):
		if _ui.menu_accepts_input():
			break
		await step_physics(1)
	await tree().process_frame


func _open_map() -> void:
	_ui.open_levels()
	await step_physics(24)
	await tree().process_frame
	await tree().process_frame


## The first level id whose goal is `kind`.
func _level_with_goal(kind: String) -> String:
	var book: LevelBook = _ui.level_book()
	for id: String in book.ids():
		if LevelBook.goal_type(book.level(id)) == kind:
			return id
	return ""


func _mid_progress() -> Dictionary:
	return {"1-1": 7, "1-2": 3, "1-3": 1, "1-4": 5, "1-5": 7, "2-1": 1, "2-2": 3}


# --- 7.1 The menu ----------------------------------------------------------------------------

## Home revamp 9, m3 7.1 row (SOU-228): Levels is now **below** Play, 880 x 152, 32 px
## under it; Play hangs from S_bot (centre 67 to 78 % of H); the row ends on S_bot. Before
## the edit: Levels 952 x 170..190 at 56 %, at least 48 px above Play at 70 %, row at 82 %.
func test_the_menu_has_levels_under_play_at_the_three_sizes() -> bool:
	await _start(1, {})
	await _open_menu()
	var menu: MainMenuScreen = _ui.menu_screen
	for size: Vector2i in SIZES:
		await _resize(size)
		var screen: Vector2 = tree().root.get_visible_rect().size
		var tag: String = "%dx%d" % [size.x, size.y]
		var levels: Rect2 = menu.levels_button().get_global_rect()
		var play_button: Button = menu.play_button()
		var play: Rect2 = Rect2(play_button.global_position - play_button.pivot_offset * (Vector2.ONE - play_button.scale), play_button.size)
		var row: Rect2 = menu.shop_button().get_global_rect()
		var best: Rect2 = (menu.get_node("Safe/Layout/BestCenter/BestPanel") as Control).get_global_rect()
		assert_true(absf(levels.size.x - 880.0) < 1.0, "%s: Levels is 880 px wide (%.0f)" % [tag, levels.size.x])
		assert_true(absf(levels.size.y - 152.0) < 0.5, "%s: Levels is 152 px tall (%.0f)" % [tag, levels.size.y])
		var play_share: float = play.get_center().y / screen.y * 100.0
		assert_true(play_share >= 67.0 and play_share <= 79.0, "%s: Play's centre at 67 to 79%% (%.1f%%)" % [tag, play_share])
		assert_true(play.size.y >= 200.0 - 0.5, "%s: Play is at least 200 px tall (%.0f)" % [tag, play.size.y])
		assert_true(absf(levels.position.y - play.end.y - 32.0) <= 1.0, "%s: Levels is 32 px under Play (%.0f)" % [tag, levels.position.y - play.end.y])
		assert_true(absf(row.end.y - (screen.y - 56.0)) <= 0.5, "%s: the row ends on S_bot (%.0f)" % [tag, row.end.y])
		assert_true(best.end.y <= play.position.y, "%s: the Best score ends above Play (%.0f vs %.0f)" % [tag, best.end.y, play.position.y])
		assert_true(row.end.y <= screen.y - 56.0, "%s: the row clears the gesture bar's room" % tag)
		assert_true(levels.position.x >= 0.0 and levels.end.x <= screen.x, "%s: Levels is inside the width" % tag)
	await _resize(Vector2i(1080, 1920))
	_stop()
	return true


func test_the_levels_button_shows_the_star_total_the_focus_order_and_the_entry_time() -> bool:
	await _start(3, {"1-1": 7, "1-2": 3})
	var menu: MainMenuScreen = _ui.menu_screen
	_ui.show_menu(0, false)
	await step_physics(2)
	assert_true(not _ui.menu_accepts_input(), "the entry is running")
	var presses: Array[int] = [0]
	_ui.menu_levels_pressed.connect(func() -> void: presses[0] += 1)
	menu.levels_button().pressed.emit()
	assert_true(presses[0] == 0 and not _ui.levels_open(), "a press during the entry is lost, not queued")
	assert_true(is_equal_approx(menu.entry_total_s(), 0.49), "the entry takes 0.49 s (%.3f)" % menu.entry_total_s())
	await _open_menu()
	# SOU-185 (m5 7.2): was `"5 / 90"`, "... over the 90 the climb offers".
	assert_eq(menu.star_total_text(), "5 / %d" % (3 * _ui.level_book().level_count()), "the button shows the stars earned over the 3 × level_count() the climb offers")
	assert_eq(menu.star_total_text(), "5 / 120", "120 with the M5 data")
	var names: Array[String] = []
	for button: Button in menu.focus_order():
		names.append(button.text)
	# Home revamp 8 (SOU-228): Play first, then Levels (was Levels, then Play).
	assert_eq(names[0], "Play", "Play first")
	assert_eq(names[1], "Levels", "then Levels")
	# SOU-179 (m4 3.2): this line (145 before the edit) ended with Shop, Book, Settings.
	# SOU-210 (m6 3.2): Skins joins the row between Aquarium and Settings (names[5] was Settings).
	assert_true(names[2] == "Shop" and (names[3] == "Ocean Book" or names[3] == "Book") and (names[4] == "Aquarium" or names[4] == "Tank") and names[5] == "Skins" and names[6] == "Settings", "then Shop, Book, Aquarium, Skins, Settings")
	var order: Array[Button] = menu.focus_order()
	for index: int in range(order.size()):
		assert_eq(order[index].get_node(order[index].focus_next), order[(index + 1) % order.size()], "focus goes %d -> next" % index)
	assert_true(not menu.daily_dot_visible(), "no daily dot until the challenge is built")
	menu.set_daily_dot(true)
	assert_true(menu.daily_dot_visible(), "the hook lights the gold dot")
	menu.levels_button().pressed.emit()
	assert_eq(presses[0], 1, "the press is re-emitted once the menu accepts input")
	assert_true(_ui.levels_open() and not _ui.menu_accepts_input(), "the map opens and the menu ignores input under it")
	_stop()
	return true


# --- 7.2 The map -----------------------------------------------------------------------------

## SOU-185 (m5 2.1, 7.2): was "six tier panels"; the map now has `tier_count()` (8).
func test_the_map_has_six_tier_panels_tier_one_at_the_bottom() -> bool:
	await _start(8, _mid_progress())
	await _open_menu()
	await _open_map()
	var map: LevelMapScreen = _ui.level_map_screen
	var panels: Array[TierPanel] = map.panels()
	# SOU-185: was `assert_eq(panels.size(), 6, "six tier panels")`.
	assert_eq(panels.size(), 8, "eight tier panels")
	# SOU-185: was `assert_eq(panels[0].tier, 6, "tier 6 at the top")`.
	assert_eq(panels[0].tier, 8, "tier 8 at the top")
	# SOU-185: was `panels[5]` (the 6th panel) in the next two lines.
	assert_eq(panels[7].tier, 1, "tier 1 at the bottom")
	assert_true(panels[0].get_global_rect().position.y < panels[7].get_global_rect().position.y, "the climb goes up")
	var book: LevelBook = _ui.level_book()
	for panel: TierPanel in panels:
		assert_eq(panel.name_text(), book.tier_name(panel.tier), "tier %d shows its name" % panel.tier)
		assert_true(absf(panel.size.x - 952.0) < 1.0, "tier %d is 952 px wide (%.0f)" % [panel.tier, panel.size.x])
	assert_eq(panels[1].name_text(), "Storm Shelf", "tier 7 is Storm Shelf")
	assert_eq(panels[0].name_text(), "Abyss Gate", "tier 8 is Abyss Gate")
	assert_eq(map.title_text(), "Levels", "the header")
	# SOU-185: was `"%d / 90" % ...`.
	assert_eq(map.star_total_text(), "%d / 120" % _economy.store.total_stars(), "the star total")
	# Rule icons: tier 1 has no hazard, tier 3 has a Tide, tiers 6 and 8 use every rule icon.
	# SOU-185: the panel indexes were 5 (tier 1), 3 (tier 3) and 0 (tier 6).
	assert_true(panels[7].rule_ids().is_empty(), "tier 1 has no rule icon")
	assert_true(panels[5].rule_ids().has("tide"), "tier 3 shows the Tide icon")
	assert_eq(panels[2].rule_ids().size(), 5, "tier 6 shows all five rule icons")
	assert_eq(panels[0].rule_ids().size(), 5, "tier 8 shows all five rule icons")
	_stop()
	return true


func test_a_reached_tier_has_five_136_px_nodes_in_two_rows_and_a_locked_tier_has_none() -> bool:
	await _start(8, _mid_progress())
	await _open_menu()
	await _open_map()
	var map: LevelMapScreen = _ui.level_map_screen
	for panel: TierPanel in map.panels():
		if panel.tier > 2:
			assert_true(panel.tier_locked and panel.has_lock_band() and panel.nodes().is_empty(), "tier %d is locked: its name and a lock, no nodes" % panel.tier)
			continue
		assert_eq(panel.nodes().size(), 5, "tier %d has five nodes" % panel.tier)
		var rows: Dictionary = {}
		for node: LevelNode in panel.nodes():
			assert_true(absf(node.size.x - 136.0) < 1.0 and absf(node.size.y - 136.0) < 1.0, "%s is a 136 px button (%s)" % [node.level_id, node.size])
			var key: int = roundi(node.global_position.y)
			if not rows.has(key):
				rows[key] = []
			(rows[key] as Array).append(node)
		assert_eq(rows.size(), 2, "tier %d has two rows" % panel.tier)
		var counts: Array[int] = []
		for key: Variant in rows.keys():
			var row: Array = rows[key]
			counts.append(row.size())
			for index: int in range(1, row.size()):
				var gap: float = (row[index] as LevelNode).global_position.x - (row[index - 1] as LevelNode).global_position.x - 136.0
				assert_true(absf(gap - 32.0) < 1.0, "tier %d: nodes are 32 px apart (%.1f)" % [panel.tier, gap])
		counts.sort()
		assert_eq(counts, [2, 3] as Array[int], "tier %d: rows of 3 and 2" % panel.tier)
	_stop()
	return true


func test_nodes_show_locked_open_cleared_and_finale_and_only_the_first_uncleared_pulses() -> bool:
	await _start(8, _mid_progress())
	await _open_menu()
	await _open_map()
	var map: LevelMapScreen = _ui.level_map_screen
	assert_eq(map.node_for("1-1").state, LevelNode.State.CLEARED, "1-1 is cleared")
	assert_eq(map.node_for("2-2").state, LevelNode.State.CLEARED, "2-2 is cleared")
	assert_eq(map.node_for("2-3").state, LevelNode.State.OPEN, "2-3 is open")
	assert_eq(map.node_for("2-4").state, LevelNode.State.LOCKED, "2-4 is locked")
	assert_true(map.node_for("2-3").is_pulsing(), "the first uncleared level pulses")
	var pulsing: int = 0
	var finales: int = 0
	for panel: TierPanel in map.panels():
		for node: LevelNode in panel.nodes():
			pulsing += int(node.is_pulsing())
			finales += int(node.finale_ring_visible())
			assert_eq(node.finale_ring_visible(), node.level_id.ends_with("-5"), "%s: the finale ring is on the 5th node only" % node.level_id)
			assert_eq(node.number_visible(), node.state != LevelNode.State.LOCKED, "%s: a locked node shows a lock, not its number" % node.level_id)
	assert_eq(pulsing, 1, "only one node pulses")
	assert_eq(finales, 2, "a finale ring per reached tier")
	# Stars: a cleared node shows its saved mask under it; an open one shows none.
	# SOU-185: was `map.panels()[5]` (tier 1 of six); tier 1 is the last panel.
	var panel_one: TierPanel = map.panels()[map.panels().size() - 1]
	assert_true(panel_one.stars_of("1-1").is_filled(0) and panel_one.stars_of("1-1").is_filled(1) and panel_one.stars_of("1-1").is_filled(2), "1-1 has all three stars")
	assert_true(panel_one.stars_of("1-3").is_filled(0) and not panel_one.stars_of("1-3").is_filled(1) and not panel_one.stars_of("1-3").is_filled(2), "1-3 has the Clear star only")
	assert_eq(panel_one.stars_of("1-3").modulate.a, 1.0, "a cleared node's slots show")
	# SOU-185: was `map.panels()[4]` (tier 2 of six); tier 2 is the second-last panel.
	assert_eq(map.panels()[map.panels().size() - 2].stars_of("2-3").modulate.a, 0.0, "an open node's slots stay empty and hidden")
	_stop()
	return true


func test_the_map_opens_with_the_first_uncleared_level_in_the_lower_half_at_the_three_sizes() -> bool:
	await _start(8, _mid_progress())
	await _open_menu()
	for size: Vector2i in SIZES:
		_ui.close_levels()
		await _resize(size)
		await _open_map()
		var map: LevelMapScreen = _ui.level_map_screen
		var screen: Vector2 = tree().root.get_visible_rect().size
		var tag: String = "%dx%d" % [size.x, size.y]
		var node: LevelNode = map.node_for("2-3")
		var scroll_rect: Rect2 = map.scroll().get_global_rect()
		var middle: float = (node.get_global_rect().get_center().y - scroll_rect.position.y) / scroll_rect.size.y
		assert_true(middle > 0.5 and middle < 0.95, "%s: the first uncleared level sits in the lower half of the list (%.2f)" % [tag, middle])
		assert_true(scroll_rect.encloses(node.get_global_rect()), "%s: it is fully on screen" % tag)
		var back: Rect2 = map.back_button().get_global_rect()
		assert_true(back.size.y >= 136.0 - 0.5, "%s: Back is at least 136 px tall (%.0f)" % [tag, back.size.y])
		assert_true(back.end.y <= screen.y - 32.0 and back.position.y > scroll_rect.end.y - 1.0, "%s: Back is always visible below the list" % tag)
		assert_true(back.position.y > screen.y * 0.7, "%s: Back is in the thumb's reach (%.0f)" % [tag, back.position.y])
		for panel: TierPanel in map.panels():
			var rect: Rect2 = panel.get_global_rect()
			assert_true(rect.position.x >= 0.0 and rect.end.x <= screen.x, "%s: tier %d is inside the width" % [tag, panel.tier])
	await _resize(Vector2i(1080, 1920))
	_stop()
	return true


func test_a_locked_node_shakes_and_does_nothing_and_an_open_or_cleared_node_is_chosen() -> bool:
	await _start(8, _mid_progress())
	await _open_menu()
	await _open_map()
	var map: LevelMapScreen = _ui.level_map_screen
	var chosen: Array[String] = []
	_ui.level_chosen.connect(func(id: String) -> void: chosen.append(id))
	var locked: LevelNode = map.node_for("2-5")
	locked.pressed.emit()
	assert_true(locked.is_shaking(), "a locked node shakes")
	assert_true(chosen.is_empty() and not _ui.level_card_open(), "and does nothing else")
	await step_physics(14)
	assert_true(not locked.is_shaking(), "the shake lasts 0.15 s")
	map.node_for("2-3").pressed.emit()
	assert_eq(chosen, ["2-3"] as Array[String], "an open node is chosen")
	assert_true(_ui.level_card_open(), "and opens the start card")
	_ui.close_level_card()
	map.node_for("1-2").pressed.emit()
	assert_eq(chosen.back(), "1-2", "a cleared node is chosen too")
	_stop()
	return true


# --- 7.3 The start card ------------------------------------------------------------------------

func test_the_start_card_shows_tier_level_goal_drops_chips_and_star_slots() -> bool:
	# SOU-185: was `_start(30, ...)` (every level open with 30); the loop below opens a card
	# for every level, so every one of the 40 must be open.
	await _start(40, {"1-1": 7, "1-2": 1})
	await _open_menu()
	await _open_map()
	var card: LevelStartCard = _ui.level_start_screen
	var book: LevelBook = _ui.level_book()
	# A Make goal: the creature's picture and the drops; no rule.
	_ui.open_level_card("1-1")
	await step_physics(24)
	assert_eq(card.tier_text(), "Tier 1 · Shallows", "the tier line")
	assert_eq(card.level_text(), "Level 1", "the level")
	assert_eq(card.goal_texts(), [str(int(book.level("1-1")["drops_max"]))] as Array[String], "Make shows the picture and the drops")
	assert_eq(card.chip_words(), ["No rules"] as Array[String], "a level with no rule shows one calm chip")
	assert_true(card.stars().is_filled(0) and card.stars().is_filled(1) and card.stars().is_filled(2), "earned stars are filled")
	# A Score goal: the number, then the drops.
	var score_id: String = _level_with_goal("score")
	_ui.open_level_card(score_id)
	await step_physics(2)
	var score_row: Dictionary = book.level(score_id)
	assert_eq(card.goal_texts(), [str(LevelBook.goal_value(score_row)), str(int(score_row["drops_max"]))] as Array[String], "Score shows its target and the drops")
	# A Survive goal.
	var survive_id: String = _level_with_goal("survive")
	_ui.open_level_card(survive_id)
	await step_physics(2)
	assert_eq(card.goal_texts()[0], str(LevelBook.goal_value(book.level(survive_id))), "Survive shows its drops")
	# A Timer level always shows its Timer chip with the seconds.
	for id: String in book.ids():
		var row: Dictionary = book.level(id)
		if LevelBook.timer_s(row) > 0.0:
			_ui.open_level_card(id)
			await step_physics(2)
			var seconds: String = str(int(LevelBook.timer_s(row)))
			var found: bool = false
			for words: String in card.chip_words():
				found = found or (words.begins_with("Timer") and words.contains(seconds))
			assert_true(found, "%s: the Timer chip shows %s s (%s)" % [id, seconds, card.chip_words()])
	# One chip per rule, each at least 96 px tall and inside the card.
	for id: String in book.ids():
		_ui.open_level_card(id)
		await step_physics(1)
		var rule_chips: int = 0
		for rule: String in LevelBook.rules(book.level(id)):
			rule_chips += int(rule != ProgressStore.RULE_GIFT)
		# SOU-184 (m5 8.1): plus one calm chip per boon (Bloom, Slack).
		rule_chips += LevelStartCard.boon_rules(book.level(id)).size()
		assert_eq(card.chips().size(), maxi(rule_chips, 1), "%s: one chip per rule" % id)
	_stop()
	return true


func test_the_start_card_fits_the_screen_with_large_buttons_in_the_lower_half_at_the_three_sizes() -> bool:
	await _start(30, {})
	await _open_menu()
	await _open_map()
	for size: Vector2i in SIZES:
		_ui.close_level_card()
		await _resize(size)
		_ui.open_level_card("5-4")
		await step_physics(24)
		await tree().process_frame
		var screen: Vector2 = tree().root.get_visible_rect().size
		var tag: String = "%dx%d" % [size.x, size.y]
		var card: LevelStartCard = _ui.level_start_screen
		var panel: Rect2 = card.panel().get_global_rect()
		var start: Rect2 = card.start_button().get_global_rect()
		var back: Rect2 = card.back_button().get_global_rect()
		assert_true(panel.position.y >= 0.0 and panel.end.y <= screen.y, "%s: the card is on screen (%s of %.0f)" % [tag, panel, screen.y])
		assert_true(absf(panel.size.x - 952.0) < 2.0, "%s: the card is about 952 px wide (%.0f)" % [tag, panel.size.x])
		assert_true(start.size.y >= float(UiTokens.MENU_PLAY_HEIGHT) - 0.5, "%s: Start is as large as Play (%.0f)" % [tag, start.size.y])
		assert_true(start.position.y > screen.y * 0.5, "%s: Start is in the lower half" % tag)
		assert_true(back.size.y >= 136.0 - 0.5 and back.end.y <= screen.y - 32.0, "%s: Back is at least 136 px tall and above the bottom edge" % tag)
		for chip: Node in card.chips():
			var rect: Rect2 = (chip as Control).get_global_rect()
			assert_true(rect.size.y >= 96.0 - 0.5, "%s: a chip is at least 96 px tall (%.0f)" % [tag, rect.size.y])
			var words: Label = chip.find_child("Words", true, false) as Label
			assert_true(words.get_global_rect().end.x <= rect.end.x - 16.0, "%s: the chip's words keep a margin inside it (%.0f of %.0f)" % [tag, words.get_global_rect().end.x, rect.end.x])
			assert_true(rect.end.x <= panel.end.x, "%s: a chip is inside the card" % tag)
	await _resize(Vector2i(1080, 1920))
	_stop()
	return true


func test_the_first_time_line_shows_once_per_rule_and_never_more_than_one() -> bool:
	await _start(30, {})
	await _open_menu()
	await _open_map()
	var card: LevelStartCard = _ui.level_start_screen
	var store: ProgressStore = _economy.store
	_ui.open_level_card("1-1")
	assert_eq(card.explainer_text(), "", "a level with no rule has no line")
	# 3-1 is the first Tide level.
	assert_true(not store.is_rule_seen(ProgressStore.RULE_TIDE), "the Tide is new")
	_ui.open_level_card("3-1")
	await step_physics(2)
	assert_eq(card.explainer_text(), "The tide moves the line.", "the Tide line")
	assert_true(store.is_rule_seen(ProgressStore.RULE_TIDE), "the card marks it seen")
	_ui.open_level_card("3-1")
	await step_physics(2)
	assert_eq(card.explainer_text(), "", "the Tide line shows once")
	# The Timer line carries the level's seconds; it is the one line even with other new rules.
	_ui.open_level_card("5-4")
	await step_physics(2)
	assert_true(card.explainer_text() != "", "5-4 has a new rule")
	assert_eq(card.explainer_text().count("."), 1, "one short line")
	var reloaded: ProgressStore = ProgressStore.load_from(_economy.balance, PROGRESS_PATH)
	assert_true(reloaded.is_rule_seen(ProgressStore.RULE_TIDE), "the flag is saved")
	store.clear_level_progress()
	store.unlocked = 30
	_ui.open_level_card("3-1")
	await step_physics(2)
	assert_eq(card.explainer_text(), "The tide moves the line.", "Reset progress clears the flags")
	_stop()
	return true


func test_start_and_back_on_the_card_and_a_locked_level_has_no_card() -> bool:
	await _start(8, {})
	await _open_menu()
	await _open_map()
	var started: Array[String] = []
	_ui.level_start_pressed.connect(func(id: String) -> void: started.append(id))
	_ui.open_level_card("5-4")
	assert_true(not _ui.level_card_open(), "a locked level opens no card")
	_ui.open_level_card("2-3")
	assert_true(_ui.level_card_open(), "an open level does")
	_ui.level_start_screen.start_button().pressed.emit()
	assert_eq(started, ["2-3"] as Array[String], "Start emits the level id")
	_ui.level_start_screen.back_button().pressed.emit()
	assert_true(not _ui.level_card_open() and _ui.levels_open(), "Back returns to the map")
	_stop()
	return true


# --- 7.7 Android Back --------------------------------------------------------------------------

func test_android_back_steps_card_to_map_to_menu() -> bool:
	await _start(8, {})
	await _open_menu()
	await _open_map()
	_ui.open_level_card("2-3")
	assert_true(_ui.handle_back(), "Back is taken on the card")
	assert_true(not _ui.level_card_open() and _ui.levels_open(), "the start card returns to the map")
	assert_true(_ui.handle_back(), "Back is taken on the map")
	assert_true(not _ui.levels_open() and _ui.menu_open(), "the map returns to the menu")
	assert_true(_ui.menu_accepts_input(), "the menu answers again")
	assert_true(not _ui.handle_back(), "on the menu Back is not taken here (the flow owner exits)")
	await _open_map()
	_ui.level_map_screen.back_button().pressed.emit()
	assert_true(not _ui.levels_open(), "the Back button does the same")
	_stop()
	return true


func test_the_menu_star_total_follows_the_saved_stars_when_the_map_closes() -> bool:
	await _start(3, {"1-1": 7})
	await _open_menu()
	# SOU-185 (m5 7.2): was `"3 / 90"`.
	assert_eq(_ui.menu_screen.star_total_text(), "3 / 120", "three stars on the first launch")
	await _open_map()
	_economy.store.level_stars["1-2"] = 7
	_ui.close_levels()
	# SOU-185 (m5 7.2): was `"6 / 90"`.
	assert_eq(_ui.menu_screen.star_total_text(), "6 / 120", "the button follows the stars when the map closes")
	_stop()
	return true


# --- 7.8 Pause in level mode ---------------------------------------------------------------------

func test_pause_in_level_mode_has_levels_last_and_no_home() -> bool:
	await _start(1, {})
	var pause: PauseScreen = _ui.pause_screen
	assert_true(pause.home_button().visible and not pause.levels_button().visible, "the endless Pause keeps Home and has no Levels")
	_ui.set_level_mode(true)
	pause.show_recalibrate(true)
	pause.open()
	await step_physics(24)
	assert_true(not pause.home_button().visible, "no Home in level mode")
	var names: Array[String] = []
	for button: Button in pause.buttons():
		names.append(button.text)
	assert_eq(names, ["Resume", "Restart", "Settings", "Recalibrate tilt", "Levels"] as Array[String], "Resume, Restart, Settings, Recalibrate tilt, Levels")
	pause.show_recalibrate(false)
	names.clear()
	for button: Button in pause.buttons():
		names.append(button.text)
	assert_eq(names, ["Resume", "Restart", "Settings", "Levels"] as Array[String], "Recalibrate tilt only when shown")
	var seen: Array[int] = [0]
	_ui.levels_pressed.connect(func() -> void: seen[0] += 1)
	pause.levels_button().pressed.emit()
	assert_eq(seen[0], 1, "Levels is re-emitted for the flow owner")
	# Levels is the lowest button and the buttons sit in the lower half.
	var lowest: float = 0.0
	for button: Button in pause.buttons():
		lowest = maxf(lowest, button.get_global_rect().end.y)
		assert_true(button.size.y >= 136.0 - 0.5, "%s is at least 136 px tall" % button.text)
	assert_eq(lowest, pause.levels_button().get_global_rect().end.y, "Levels is last")
	# Phase 4 (phase4-screens.md 5, part 10; SOU-248): Levels at p + 608, or p + 760 with
	# Recalibrate tilt.
	var p: float = pause.panel().get_global_rect().position.y
	assert_true(absf(pause.levels_button().get_global_rect().position.y - (p + 608.0)) <= 2.0, "Levels at p + 608")
	pause.show_recalibrate(true)
	await step_physics(2)
	p = pause.panel().get_global_rect().position.y
	assert_true(absf(pause.levels_button().get_global_rect().position.y - (p + 760.0)) <= 2.0, "Levels at p + 760 with Recalibrate tilt")
	pause.show_recalibrate(false)
	_ui.set_level_mode(false)
	assert_true(pause.home_button().visible and not pause.levels_button().visible, "the endless Pause is back")
	pause.close()
	_stop()
	return true


func test_no_level_screen_has_an_ad_and_the_map_takes_no_game_input() -> bool:
	await _start(8, _mid_progress())
	await _open_menu()
	await _open_map()
	_ui.open_level_card("2-3")
	await step_physics(2)
	for screen: Control in [_ui.level_map_screen, _ui.level_start_screen]:
		for node: Node in screen.find_children("*", "", true, false):
			var lowered: String = node.name.to_lower()
			assert_true(not lowered.contains("ad_") and not lowered.begins_with("ad") and not lowered.contains("reward"), "%s has no ad control (%s)" % [screen.name, node.name])
	assert_true(not (_ui.level_start_screen.get_node("Dim") as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE, "the card's dim catches touches")
	_stop()
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
