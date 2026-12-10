extends TestCase
## M6-11 (SOU-213, m6-design.md 8.2, AC-15): the three skin developer buttons of
## Settings. "Own all skins" sets every `own_` and no earned condition, "Unlock
## all earned skins" makes the earned conditions hold, "Reset skins" clears
## `[skins]` only. Each writes the save once, shows a status line, emits
## `skins_changed` and refreshes the menu's Skins dot; a release build hides
## them and they do nothing. `UiRoot` runs on its own with temporary progress
## and settings files.

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const SETTINGS_SCENE: String = "res://scenes/ui/settings/settings.tscn"

var SETTINGS_PATH: String = unique_user_path("test_settings_skin_dev_settings.cfg")
var PROGRESS_PATH: String = unique_user_path("test_settings_skin_dev_progress.cfg")

var _ui: UiRoot = null
var _economy: Economy = null
var _store: CountingStore = null


## A progress store that counts its writes.
class CountingStore:
	extends ProgressStore
	var saves: int = 0

	func _init(balance: Balance, file_path: String) -> void:
		super(balance, file_path)

	func save() -> Error:
		saves += 1
		return super.save()


func _remove_files() -> void:
	for path: String in [SETTINGS_PATH, PROGRESS_PATH, PROGRESS_PATH + ".bak", PROGRESS_PATH + ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## A fresh install on the test file, with some coins and every level open (so a
## skin button that touched either would show).
func _make_economy() -> Economy:
	_remove_files()
	var balance: Balance = Balance.load_default()
	_store = CountingStore.new(balance, PROGRESS_PATH)
	_economy = Economy.new(_store, balance)
	_store.coins = 1234
	_store.unlock_all_levels()
	_store.save()
	_store.saves = 0
	return _economy


func _start() -> UiRoot:
	_make_economy()
	_ui = (load(UI_SCENE) as PackedScene).instantiate() as UiRoot
	_ui.setup(SettingsStore.load_from(SETTINGS_PATH), null, _economy)
	tree().root.add_child(_ui)
	# `setup` does not hand the economy to Settings; this does (as `main` does).
	_ui.set_economy(_economy)
	_ui.show_menu(0, false)
	await tree().process_frame
	_store.saves = 0
	return _ui


func _stop() -> bool:
	if _ui != null:
		tree().root.remove_child(_ui)
		_ui.free()
		_ui = null
	_remove_files()
	return true


func _saved() -> ProgressStore:
	return ProgressStore.load_from(Balance.load_default(), PROGRESS_PATH)


func _catalog() -> SkinCatalog:
	return _store.skin_catalog()


func _count(screen: SettingsScreen, signal_name: StringName) -> Array[int]:
	var hits: Array[int] = []
	screen.connect(signal_name, func() -> void: hits.append(1))
	return hits


# --- Release build -------------------------------------------------------------------

func test_a_release_build_hides_the_skin_buttons_and_they_do_nothing() -> bool:
	var economy: Economy = _make_economy()
	var screen: SettingsScreen = (load(SETTINGS_SCENE) as PackedScene).instantiate() as SettingsScreen
	screen.debug_build = false
	screen.set_economy(economy)
	tree().root.add_child(screen)
	screen.setup(SettingsStore.new())
	screen.open()
	var changes: Array[int] = _count(screen, &"skins_changed")
	assert_true(not screen.dev_skins_visible(), "release: no skin buttons")
	assert_true(not screen.own_all_skins_button().is_visible_in_tree(), "release: Own all skins hidden")
	assert_true(not screen.unlock_earned_skins_button().is_visible_in_tree(), "release: Unlock all earned skins hidden")
	assert_true(not screen.reset_skins_button().is_visible_in_tree(), "release: Reset skins hidden")
	screen.own_all_skins_button().pressed.emit()
	screen.unlock_earned_skins_button().pressed.emit()
	screen.reset_skins_button().pressed.emit()
	assert_eq(_store.saves, 0, "release: no write")
	assert_eq(changes.size(), 0, "release: no skins_changed")
	assert_eq(screen.status_text(), "", "release: no status")
	for skin_id: String in _catalog().coin_ids() + _catalog().earned_ids():
		assert_true(not _store.is_skin_owned(skin_id), "release: %s still not owned" % skin_id)
	tree().root.remove_child(screen)
	screen.free()
	_remove_files()
	return true


func test_a_debug_build_shows_the_three_skin_buttons_in_the_developer_card() -> bool:
	await _start()
	var screen: SettingsScreen = _ui.settings_screen
	assert_true(screen.debug_build, "the test runner is a debug build")
	assert_true(screen.dev_skins_visible(), "debug: the skin buttons")
	assert_eq(screen.own_all_skins_button().text, "Own all skins", "label")
	assert_eq(screen.unlock_earned_skins_button().text, "Unlock all earned skins", "label")
	assert_eq(screen.reset_skins_button().text, "Reset skins", "label")
	var dev_card: Node = screen.get_node("Safe/Panel/Card/Margin/Body/Scroll/Content/DevCard")
	for button: Button in [screen.own_all_skins_button(), screen.unlock_earned_skins_button(), screen.reset_skins_button()]:
		assert_true(dev_card.is_ancestor_of(button), "%s is in the developer card" % button.text)
	return _stop()


# --- The three buttons -----------------------------------------------------------------

func test_own_all_skins_sets_every_own_and_no_earned_condition() -> bool:
	await _start()
	var screen: SettingsScreen = _ui.settings_screen
	var changes: Array[int] = _count(screen, &"skins_changed")
	assert_true(not _ui.menu_screen.skins_new_visible(), "no dot before")
	screen.own_all_skins_button().pressed.emit()
	assert_eq(_store.saves, 1, "one write")
	var saved: ProgressStore = _saved()
	for skin_id: String in _catalog().coin_ids():
		assert_true(saved.is_skin_owned(skin_id), "%s owned, saved" % skin_id)
	for skin_id: String in _catalog().earned_ids():
		assert_true(not saved.is_skin_owned(skin_id), "%s: its condition is not touched" % skin_id)
	assert_eq(saved.coins, 1234, "the coins are kept")
	assert_eq(screen.status_text(), "All skins owned.", "the status line")
	assert_eq(changes.size(), 1, "skins_changed")
	assert_true(not _ui.menu_screen.skins_new_visible(), "owning coin skins gives no dot")
	return _stop()


func test_unlock_all_earned_skins_makes_every_condition_hold_and_lights_the_dot() -> bool:
	await _start()
	var screen: SettingsScreen = _ui.settings_screen
	var changes: Array[int] = _count(screen, &"skins_changed")
	var progress: Array[int] = _count(screen, &"progress_changed")
	assert_true(not _catalog().earned_ids().is_empty(), "the catalogue has earned skins")
	screen.unlock_earned_skins_button().pressed.emit()
	assert_eq(_store.saves, 1, "one write")
	var saved: ProgressStore = _saved()
	for skin_id: String in _catalog().earned_ids():
		assert_true(saved.is_skin_owned(skin_id), "%s earned, saved" % skin_id)
	for skin_id: String in _catalog().coin_ids():
		assert_true(not saved.is_skin_owned(skin_id), "%s is not bought by it" % skin_id)
	assert_eq(saved.coins, 1234, "no coins given")
	assert_eq(screen.status_text(), "All earned skins unlocked.", "the status line")
	assert_eq(changes.size(), 1, "skins_changed")
	assert_eq(progress.size(), 1, "progress_changed (the book entries it fills)")
	assert_true(_ui.menu_screen.skins_new_visible(), "the menu's Skins dot lights at once")
	return _stop()


func test_reset_skins_clears_the_skins_section_only_and_the_dot_follows() -> bool:
	await _start()
	var screen: SettingsScreen = _ui.settings_screen
	var changes: Array[int] = _count(screen, &"skins_changed")
	var bought: String = _catalog().coin_ids()[0]
	_store.own_all_skins()
	_store.equip_skin(bought)
	_store.save()
	assert_true(_saved().is_skin_owned(bought), "bought before the reset")
	_store.saves = 0
	screen.reset_skins_button().pressed.emit()
	assert_eq(_store.saves, 1, "one write")
	var saved: ProgressStore = _saved()
	for skin_id: String in _catalog().coin_ids():
		assert_true(not saved.is_skin_owned(skin_id), "%s no longer owned" % skin_id)
	for category: String in _catalog().category_ids():
		assert_true(_catalog().is_default(saved.equipped_skin(category)), "%s back on its default" % category)
	assert_eq(saved.coins, 1234, "the coins are kept")
	assert_eq(saved.unlocked, saved.level_count(), "the levels are kept")
	assert_eq(screen.status_text(), "Skins reset.", "the status line")
	assert_eq(changes.size(), 1, "skins_changed")
	assert_true(not _ui.menu_screen.skins_new_visible(), "no earned skin, no dot")
	# Earned skins whose conditions still hold come back unseen after a reset.
	screen.unlock_earned_skins_button().pressed.emit()
	assert_true(_ui.menu_screen.skins_new_visible(), "dot on after Unlock all earned skins")
	_ui.open_skins()
	_ui.close_skins()
	assert_true(not _ui.menu_screen.skins_new_visible(), "seen")
	_store.saves = 0
	screen.reset_skins_button().pressed.emit()
	assert_eq(_store.saves, 1, "one write")
	assert_true(_ui.menu_screen.skins_new_visible(), "the seen marks are cleared, so the dot is back")
	return _stop()
