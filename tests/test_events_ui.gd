extends TestCase
## M5 Events UI (SOU-186, m5-design.md 6.2, 6.3, 6.5, 7.2; M5-AC-34 to 37, 41, 42): the
## Climb | Events tab strip of the Levels screen, the lock until `3-5` is cleared, the
## three band panels with 12 map nodes, the "new" dot, the first-clear coins in the
## store, and the return tab. `UiRoot` runs on its own with a temporary progress file.

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]
## `unlocked` once `3-5` is cleared (index 15 is `3-5`).
const OPEN_EVENTS: int = 16

var SETTINGS_PATH: String = unique_user_path("test_events_ui_settings.cfg")
var PROGRESS_PATH: String = unique_user_path("test_events_ui_progress.cfg")

var _ui: UiRoot = null
var _store: ProgressStore = null
var _original_size: Vector2i = Vector2i.ZERO


func _remove_files() -> void:
	for path: String in [SETTINGS_PATH, PROGRESS_PATH, PROGRESS_PATH + ".bak", PROGRESS_PATH + ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _start(unlocked: int) -> UiRoot:
	_remove_files()
	var balance: Balance = Balance.load_default()
	_store = ProgressStore.load_from(balance, PROGRESS_PATH)
	_store.unlocked = unlocked
	var economy: Economy = Economy.new(_store, balance)
	_ui = (load(UI_SCENE) as PackedScene).instantiate() as UiRoot
	_ui.setup(SettingsStore.load_from(SETTINGS_PATH), null, economy)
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


func _settle() -> void:
	await step_physics(24)
	await tree().process_frame
	await tree().process_frame


func _open_map(tab: LevelMapScreen.Tab = LevelMapScreen.Tab.CLIMB) -> void:
	_ui.set_levels_return_tab(tab)
	_ui.open_levels()
	await _settle()


# --- 6.2 The lock ----------------------------------------------------------------------------

func test_events_is_locked_until_3_5_is_cleared_and_a_tap_shows_the_reason() -> bool:
	await _start(OPEN_EVENTS - 1)
	await _open_map()
	var map: LevelMapScreen = _ui.level_map_screen
	assert_true(not _store.events_unlocked(), "unlocked 15 (3-5 open, not cleared): the tab is locked")
	# Phase 4 (phase4-screens.md 7.1 item 5, part 10; SOU-249): the lock is `state_lock` 44
	# on the tab's face before the word (was `map.events_tab_button().icon != null`).
	assert_true(map.events_tab_button().is_locked() and map.events_tab_button().lock_icon().is_visible_in_tree(), "the locked tab wears the lock")
	assert_eq(map.lock_line_text(), "", "no reason shown before a tap")
	map.events_tab_button().pressed.emit()
	await tree().process_frame
	assert_eq(map.lock_line_text(), "Clear 3-5 to open", "a tap shows the reason line")
	assert_eq(map.current_tab(), LevelMapScreen.Tab.CLIMB, "the screen stays on Climb")
	assert_true(not map.events_panel().visible, "no Events content is shown")
	assert_true(not map.events_dot_visible(), "no new dot while locked")
	_stop()
	return true


func test_events_opens_after_3_5_and_after_unlock_all_and_saves_no_flag() -> bool:
	await _start(OPEN_EVENTS)
	assert_true(_store.events_unlocked(), "unlocked 16 opens the tab")
	_store.unlocked = 1
	_store.unlock_all_levels()
	assert_true(_store.events_unlocked(), "Unlock all levels opens the tab")
	assert_eq(_store.events_cleared_count(), 0, "and clears no map")
	_store.save()
	var config: ConfigFile = ConfigFile.new()
	config.load(PROGRESS_PATH)
	assert_true(not config.has_section_key("events", "unlocked"), "no unlock flag is saved for the tab")
	_stop()
	return true


# --- 6.3 The tab strip -----------------------------------------------------------------------

func test_the_tab_strip_sits_above_back_at_the_three_sizes() -> bool:
	await _start(OPEN_EVENTS)
	await _open_map()
	var map: LevelMapScreen = _ui.level_map_screen
	for size: Vector2i in SIZES:
		tree().root.size = size
		await _settle()
		var tag: String = "%dx%d" % [size.x, size.y]
		var screen: Vector2 = tree().root.get_visible_rect().size
		var climb: Rect2 = map.climb_tab_button().get_global_rect()
		var events: Rect2 = map.events_tab_button().get_global_rect()
		var back: Rect2 = map.back_button().get_global_rect()
		assert_true(absf(climb.size.x - 468.0) < 1.0 and absf(events.size.x - 468.0) < 1.0, "%s: each tab is 468 px wide (%.0f, %.0f)" % [tag, climb.size.x, events.size.x])
		assert_true(climb.size.y >= 136.0 - 0.5 and events.size.y >= 136.0 - 0.5, "%s: each tab is at least 136 px tall" % tag)
		assert_true(climb.end.y <= back.position.y and events.end.y <= back.position.y, "%s: the strip is above Back" % tag)
		assert_true(back.end.y <= screen.y and back.size.y >= 136.0, "%s: Back is visible, at least 136 px tall" % tag)
		assert_true(absf(climb.position.y - events.position.y) < 1.0 and climb.end.x <= events.position.x, "%s: Climb then Events in one row" % tag)
		assert_true(not map.scroll().get_global_rect().intersects(Rect2(climb.position + Vector2(0, 1), climb.size - Vector2(0, 2))), "%s: the list never runs under the strip" % tag)
	_stop()
	return true


func test_the_screen_opens_on_climb_and_the_active_tab_changes_the_header() -> bool:
	await _start(OPEN_EVENTS)
	await _open_map()
	var map: LevelMapScreen = _ui.level_map_screen
	assert_eq(map.current_tab(), LevelMapScreen.Tab.CLIMB, "opens on Climb")
	assert_eq(map.star_total_text(), "0 / 120", "Climb shows the star total")
	assert_true(map.scroll().visible and not map.events_panel().visible, "Climb shows the tier list")
	# Phase 4 (part 10; SOU-249): was `theme_type_variation` PrimaryButton / SecondaryButton.
	assert_true(map.climb_tab_button().is_selected() and map.climb_tab_button().plate_texture() == LevelsTab.PLATE_ON, "the active tab is the gold plate")
	assert_true(not map.events_tab_button().is_selected() and map.events_tab_button().plate_texture() == LevelsTab.PLATE, "the other one is the blue plate")
	map.events_tab_button().pressed.emit()
	await _settle()
	assert_eq(map.current_tab(), LevelMapScreen.Tab.EVENTS, "Events opens")
	assert_eq(map.star_total_text(), "0 / 12", "Events shows the maps cleared")
	assert_true(not map.scroll().visible and map.events_panel().visible, "Events shows the band list")
	assert_true(map.today_card() == null or not map.today_card().visible, "no Today card on Events")
	# Phase 4 (part 10; SOU-249): was `theme_type_variation == &"PrimaryButton"`.
	assert_true(map.events_tab_button().is_selected() and map.events_tab_button().plate_texture() == LevelsTab.PLATE_ON, "Events is now the gold plate")
	_stop()
	return true


# --- The bands and nodes ---------------------------------------------------------------------

func test_the_events_tab_shows_three_bands_and_twelve_open_nodes() -> bool:
	await _start(OPEN_EVENTS)
	await _open_map(LevelMapScreen.Tab.EVENTS)
	var map: LevelMapScreen = _ui.level_map_screen
	var panel: EventsPanel = map.events_panel()
	assert_eq(map.current_tab(), LevelMapScreen.Tab.EVENTS, "returns to the Events tab when asked")
	var bands: Array[PanelContainer] = panel.bands()
	assert_eq(bands.size(), 3, "three band panels")
	assert_eq(panel.band_name_text(bands[0]), "Riptide", "band 3 is at the top")
	assert_eq(panel.band_name_text(bands[2]), "Lagoon", "band 1 is at the bottom")
	for index: int in 3:
		assert_eq(panel.band_dot_count(bands[index]), 3 - index, "band %d shows %d dot(s)" % [3 - index, 3 - index])
		assert_true(absf(bands[index].size.x - 952.0) < 1.0, "band %d is 952 px wide" % (3 - index))
		assert_true(bands[index].get_global_rect().position.y < (bands[index + 1].get_global_rect().position.y if index < 2 else 99999.0), "bands go up with the band number")
	for number: int in range(1, 13):
		var id: String = "E-%02d" % number
		var node: LevelNode = panel.node_for(id)
		assert_not_null(node, "%s has a node" % id)
		if node == null:
			continue
		assert_eq(node.state, LevelNode.State.OPEN, "%s is open (all 12 open at once)" % id)
		assert_eq(node.number_text(), "%02d" % number, "%s shows its number" % id)
		assert_true(absf(node.size.x - 136.0) < 1.0, "%s is 136 px" % id)
		assert_true(node.get_parent().name == "Row", "%s sits in the band's one row" % id)
	assert_eq(panel.current_map_id(), "E-01", "the first uncleared map is E-01")
	_stop()
	return true


func test_a_cleared_map_shows_cleared_and_the_count_and_the_list_scrolls_to_the_next() -> bool:
	await _start(OPEN_EVENTS)
	for id: String in ["E-01", "E-02", "E-03", "E-04", "E-05"]:
		_store.record_event_clear(id)
	await _open_map(LevelMapScreen.Tab.EVENTS)
	var map: LevelMapScreen = _ui.level_map_screen
	assert_eq(map.star_total_text(), "5 / 12", "n / 12 counts maps cleared")
	assert_eq(map.events_panel().node_for("E-03").state, LevelNode.State.CLEARED, "E-03 is cleared")
	assert_eq(map.events_panel().node_for("E-06").state, LevelNode.State.OPEN, "E-06 is open")
	assert_eq(map.events_panel().current_map_id(), "E-06", "the list scrolls to E-06")
	var node: LevelNode = map.events_panel().node_for("E-06")
	var centre: float = node.get_global_rect().get_center().y
	var list: Rect2 = map.events_panel().get_global_rect()
	assert_true(centre >= list.position.y and centre <= list.end.y, "E-06 is inside the visible list")
	_stop()
	return true


func test_tapping_a_map_node_emits_its_id_and_changes_no_climb_value() -> bool:
	await _start(OPEN_EVENTS)
	await _open_map(LevelMapScreen.Tab.EVENTS)
	var chosen: Array[String] = []
	_ui.event_map_chosen.connect(func(id: String) -> void: chosen.append(id))
	var stars: int = _store.total_stars()
	var unlocked: int = _store.unlocked
	_ui.level_map_screen.events_panel().node_for("E-07").pressed.emit()
	assert_eq(chosen, ["E-07"] as Array[String], "the tap carries the map id")
	assert_eq(_store.total_stars(), stars, "no climb star")
	assert_eq(_store.unlocked, unlocked, "unlocked is unchanged")
	_stop()
	return true


# --- The "new" dot ---------------------------------------------------------------------------

func test_the_new_dot_shows_until_the_tab_is_opened_once() -> bool:
	await _start(OPEN_EVENTS)
	await _open_map()
	var map: LevelMapScreen = _ui.level_map_screen
	assert_true(map.events_dot_visible(), "the dot shows from the moment the tab unlocks")
	map.events_tab_button().pressed.emit()
	await _settle()
	assert_true(_store.events_seen, "opening the tab sets seen")
	assert_true(not map.events_dot_visible(), "the dot is gone")
	map.show_tab(LevelMapScreen.Tab.CLIMB)
	map.show_tab(LevelMapScreen.Tab.EVENTS)
	assert_true(not map.events_dot_visible(), "and does not come back")
	var config: ConfigFile = ConfigFile.new()
	config.load(PROGRESS_PATH)
	assert_eq(config.get_value("events", "seen", false), true, "seen is saved")
	_stop()
	return true


# --- 6.5 and 7.2 The store -------------------------------------------------------------------

func test_first_clear_pays_once_and_adds_no_star_trophy_or_unlock() -> bool:
	await _start(OPEN_EVENTS)
	var coins: int = _store.coins
	var tiers_paid: int = _store.tiers_paid
	assert_eq(_store.record_event_clear("E-01"), 40, "E-01 pays 40")
	assert_eq(_store.coins, coins + 40, "the coins are in the store")
	assert_eq(_store.record_event_clear("E-01"), 0, "a replay pays 0")
	assert_eq(_store.record_event_clear("E-05"), 60, "E-05 pays 60")
	assert_eq(_store.record_event_clear("E-12"), 80, "E-12 pays 80")
	assert_eq(_store.total_stars(), 0, "no climb star")
	assert_eq(_store.tiers_paid, tiers_paid, "no trophy bit")
	assert_eq(_store.unlocked, OPEN_EVENTS, "unlocked is unchanged")
	var loaded: ProgressStore = ProgressStore.load_from(Balance.load_default(), PROGRESS_PATH)
	assert_true(loaded.is_event_cleared("E-01") and loaded.is_event_cleared("E-12") and not loaded.is_event_cleared("E-02"), "the flags are in the saved file")
	assert_eq(loaded.coins, coins + 180, "and so are the coins")
	assert_eq(_store.record_event_clear("E-99"), 0, "an unknown id pays 0")
	_stop()
	return true


func test_event_attempts_fails_and_clear_level_progress() -> bool:
	await _start(OPEN_EVENTS)
	_store.record_event_start("E-02")
	_store.record_event_fail("E-02")
	_store.record_event_fail("E-02")
	assert_eq(_store.event_attempts_of("E-02"), 1, "attempts count")
	assert_eq(_store.event_fails_in_a_row("E-02"), 2, "fails in a row count")
	_store.record_event_clear("E-02")
	assert_eq(_store.event_fails_in_a_row("E-02"), 0, "a clear resets the fails")
	_store.events_seen = true
	_store.clear_level_progress()
	assert_true(not _store.is_event_cleared("E-02") and not _store.events_seen and _store.event_attempts_of("E-02") == 0, "Clear level progress resets [events]")
	assert_true(not _store.events_unlocked(), "the tab is locked again")
	_stop()
	return true


func test_an_older_file_loads_with_the_events_defaults_and_writes_the_events_section() -> bool:
	_remove_files()
	var file: FileAccess = FileAccess.open(PROGRESS_PATH, FileAccess.WRITE)
	file.store_string("[meta]\nversion=3\nstarter_granted=true\n[climb]\nunlocked=20\n")
	file.close()
	var store: ProgressStore = ProgressStore.load_from(Balance.load_default(), PROGRESS_PATH)
	assert_true(store.events_unlocked() and not store.events_seen and store.events_cleared_count() == 0, "defaults: open by unlocked, not seen, none cleared")
	store.save()
	var config: ConfigFile = ConfigFile.new()
	config.load(PROGRESS_PATH)
	assert_eq(config.get_value("events", "c_E_01"), false, "[events] is written")
	_remove_files()
	return true


# --- SOU-190: D1 the new dot and D2 the "Events open" row -------------------------------------

func test_the_new_dot_sits_inside_the_events_tab_at_the_three_sizes() -> bool:
	await _start(OPEN_EVENTS)
	await _open_map()
	var map: LevelMapScreen = _ui.level_map_screen
	assert_true(map.events_dot_visible(), "the dot shows while Events is unseen")
	var dot: Control = map.events_tab_button().get_node("NewDot") as Control
	for size: Vector2i in SIZES:
		tree().root.size = size
		await _settle()
		var tag: String = "%dx%d" % [size.x, size.y]
		var tab: Rect2 = map.events_tab_button().get_global_rect()
		var rect: Rect2 = dot.get_global_rect()
		assert_true(rect.size.x > 0.0 and tab.encloses(rect), "%s: the dot %s is inside the tab %s" % [tag, rect, tab])
		assert_true(Rect2(Vector2.ZERO, tree().root.get_visible_rect().size).encloses(rect), "%s: the dot is on screen" % tag)
	_stop()
	return true


func test_the_3_5_win_shows_events_open_only_on_the_clearing_win() -> bool:
	await _start(OPEN_EVENTS)
	var win: LevelWinScreen = _ui.level_win_screen
	win.show_win("3-5", 1, ProgressStore.STAR_CLEAR, 30, 0, ProgressStore.STAR_CLEAR, 100, false)
	assert_true(win.events_open_visible(), "3-5 first clear: the row shows")
	assert_eq(win.events_open_text(), "Events open", "its words")
	win.show_win("3-5", 1, 0, 0, 0, ProgressStore.STAR_CLEAR, 100, false)
	assert_true(not win.events_open_visible(), "a replay: no row")
	win.show_win("3-4", 1, ProgressStore.STAR_CLEAR, 30, 0, ProgressStore.STAR_CLEAR, 100, false)
	assert_true(not win.events_open_visible(), "another level: no row")
	win.show_win("3-5", 1, ProgressStore.STAR_CLEAR, 30, 0, ProgressStore.STAR_CLEAR, 100, false)
	win.show_daily_win("3-5", 40, 100, false)
	assert_true(not win.events_open_visible(), "a daily win clears the row")
	_stop()
	return true
