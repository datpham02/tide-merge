extends TestCase
## SOU-216 D7 (m6-design.md AC-1, 3.2): the menu's row of five (Shop, Book,
## Aquarium, Skins, Settings) clears the gesture bar and the notch on the tall
## screens, 1080 x 2400 and 1080 x 2640. `UiRoot` pushes the phone's safe-area
## insets into every screen (`UiScreen.set_insets`); here the menu gets them
## the same way, with no insets and with insets standing for a tall phone's
## notch and gesture bar (the values of test_ads_ui, and a deeper pair). With
## each: every button of the row lies between the notch and the gesture bar,
## keeps the menu's bottom gap to the gesture bar, keeps its 168 x 140 size,
## stays on screen, and nothing else of the menu (Levels, Play, the best score,
## the logo) is under the notch or overlaps the row. `UiRoot` runs on its own
## with temporary progress and settings files.

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
## Home revamp 9 (SOU-228): 1080 x 1920 and 1440 x 1920 join 2400 and 2640.
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]
## (top, bottom) in base px: none; a notch and gesture bar as in
## test_ads_ui.NOTCH_INSETS; Home revamp's check pair 120 / 60 (added); a deeper
## cut-out and a taller bar.
const INSETS: Array[Vector2] = [Vector2.ZERO, Vector2(100.0, 50.0), Vector2(120.0, 60.0), Vector2(160.0, 96.0)]
## Home revamp 2.2: Home supports H >= 1692 + T + B; a pair a screen cannot hold is skipped.
const SUPPORTED_MIN: float = 1692.0

var SETTINGS_PATH: String = unique_user_path("test_menu_row_safe_settings.cfg")
var PROGRESS_PATH: String = unique_user_path("test_menu_row_safe_progress.cfg")

var _ui: UiRoot = null
var _original_size: Vector2i = Vector2i.ZERO


func _remove_files() -> void:
	for path: String in [SETTINGS_PATH, PROGRESS_PATH, PROGRESS_PATH + ".bak", PROGRESS_PATH + ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _start() -> void:
	_remove_files()
	var balance: Balance = Balance.load_default()
	var economy: Economy = Economy.new(ProgressStore.load_from(balance, PROGRESS_PATH), balance)
	economy.grant_start_inventory()
	economy.store.save()
	_ui = (load(UI_SCENE) as PackedScene).instantiate() as UiRoot
	_ui.setup(SettingsStore.load_from(SETTINGS_PATH), null, economy)
	_original_size = tree().root.size
	tree().root.add_child(_ui)
	await tree().process_frame


func _stop() -> bool:
	tree().root.size = _original_size
	await tree().process_frame
	if _ui != null:
		tree().root.remove_child(_ui)
		_ui.free()
		_ui = null
	_remove_files()
	return true


## Sets the screen size and the insets, opens the menu and waits until its
## entry is over and the layout has settled.
func _menu_at(size: Vector2i, insets: Vector2) -> MainMenuScreen:
	tree().root.size = size
	await step_physics(12)
	_ui.menu_screen.set_insets(insets.x, insets.y)
	_ui.show_menu(0, false)
	for _frame: int in range(80):
		if _ui.menu_accepts_input():
			break
		await step_physics(1)
	await step_physics(24)
	await tree().process_frame
	await tree().process_frame
	return _ui.menu_screen


# --- Tests -------------------------------------------------------------------

func test_the_menu_row_clears_the_gesture_bar_and_the_notch_at_2400_and_2640() -> bool:
	await _start()
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			if float(size.y) < SUPPORTED_MIN + insets.x + insets.y:
				continue
			var menu: MainMenuScreen = await _menu_at(size, insets)
			var tag: String = "%dx%d, notch %d, gesture bar %d" % [size.x, size.y, int(insets.x), int(insets.y)]
			var screen: Rect2 = menu.get_viewport().get_visible_rect()
			assert_eq(screen.size, Vector2(size), "%s: the screen is the size asked for" % tag)
			var safe_top: float = insets.x
			var safe_bottom: float = screen.size.y - insets.y
			var row: Array[Button] = menu.row_buttons()
			assert_eq(row.size(), 5, "%s: five buttons in the row" % tag)
			for button: Button in row:
				var rect: Rect2 = button.get_global_rect()
				assert_true(button.is_visible_in_tree(), "%s: %s is shown" % [tag, button.name])
				assert_true(rect.position.y >= safe_top, "%s: %s is below the notch (top %.0f)" % [tag, button.name, rect.position.y])
				assert_true(rect.end.y <= safe_bottom - float(UiTokens.MENU_BOTTOM_GAP) + 0.5,
						"%s: %s keeps the %d px gap above the gesture bar (bottom %.0f, bar at %.0f)" % [tag, button.name, UiTokens.MENU_BOTTOM_GAP, rect.end.y, safe_bottom])
				assert_true(rect.position.x >= 0.0 and rect.end.x <= screen.size.x, "%s: %s is inside the screen's width" % [tag, button.name])
				assert_true(is_equal_approx(rect.size.x, UiTokens.MENU_ROW5_BUTTON.x), "%s: %s is 168 px wide (%.1f)" % [tag, button.name, rect.size.x])
				# Home revamp 2.1: 176 px tall (MENU_ROW5_BUTTON; was 140).
				assert_true(rect.size.y >= float(UiTokens.TOUCH_MIN) and rect.size.y <= UiTokens.MENU_ROW5_BUTTON.y + 8.0,
						"%s: %s is about 176 px tall and at least 132 (%.1f)" % [tag, button.name, rect.size.y])
			# The rest of the menu stays clear of the notch and of the row.
			var row_top: float = row[0].get_global_rect().position.y
			for button: Button in [menu.levels_button(), menu.play_button()]:
				# At rest: Play breathes about its centre.
				var rect: Rect2 = Rect2(button.global_position - button.pivot_offset * (Vector2.ONE - button.scale), button.size)
				assert_true(rect.position.y >= safe_top, "%s: %s is below the notch" % [tag, button.name])
				assert_true(rect.end.y <= row_top, "%s: %s is above the row (bottom %.0f, row top %.0f)" % [tag, button.name, rect.end.y, row_top])
			var safe: MarginContainer = menu.get_node("%Safe") as MarginContainer
			assert_true(safe.get_global_rect().position.y + float(safe.get_theme_constant("margin_top")) >= safe_top,
					"%s: the menu's content starts below the notch" % tag)
	return await _stop()


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
