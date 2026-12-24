extends TestCase
## The Ranking screen (m4-design.md 5.8; M4-R5; AC-61 to AC-68, AC-73, AC-74,
## AC-76): the cup opens it over the menu in every stub mode; Back and Android
## Back return to the menu with the focus on the cup; the layout at 1080 × 1920,
## 2400 and 2640 (the stack in the lower 30%, the extra height in the list, the
## Total stars and Signed-out layouts); the rows (medals, "Player", the ellipsis,
## the nine-digit value, a six-digit rank, the scroll); the own row; every state
## and its controls; Sign in on the screen; the "Test data" chip; no literal
## colour, size or font; Reduce Motion; real touches on the tabs and chips; no
## save byte changed. Every save is a per-process test file.
##
## SOU-237 (phase3-design.md part 7 and 9): the layout is measured from S_top and S_bot at
## the four sizes with and without insets (7.2); ranks 1 to 3 stand on the podium and the
## list starts at rank 4 (7.3); the rows, the own row, the chips and tabs and the panel are
## on the Phase 2 and 3 plates (7.4, 7.5); each state shows its scene (7.6).

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const PHONE_SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]
const INSETS: Array[Vector2] = [Vector2.ZERO, Vector2(120.0, 60.0)]
const ROW_ART: String = "res://assets/ui/art/phase3/rank_row.png"
const ROW_ALT_ART: String = "res://assets/ui/art/phase3/rank_row_alt.png"
const OWN_ART: String = "res://assets/ui/art/phase3/rank_own.png"
const PANEL_ART: String = "res://assets/ui/art/phase2/panel_cream.png"
const TAB_ON_ART: String = "res://assets/ui/art/phase2/tab_plate_on.png"
const TAB_ART: String = "res://assets/ui/art/phase2/tab_plate.png"
const SCENE_ART: String = "res://assets/ui/art/phase3/state_scene.png"

var _progress_path: String = TestCase.unique_user_path("test_ranking_ui_progress.cfg")
var _settings_path: String = TestCase.unique_user_path("test_ranking_ui_settings.cfg")
var _ui: UiRoot = null
var _original_size: Vector2i = Vector2i.ZERO


func real_time_tests() -> Array[String]:
	return ["test_rows_fade_in_staggered_and_the_skeleton_pulses_unless_reduce_motion"]


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_settings_path))


func _saved() -> ProgressStore:
	return ProgressStore.load_from(Balance.load_default(), _progress_path)


func _stub(mode: LeaderboardServiceStub.Mode = LeaderboardServiceStub.Mode.SIGNED_IN) -> LeaderboardServiceStub:
	var stub: LeaderboardServiceStub = LeaderboardServiceStub.new()
	stub.open_panel = false
	stub.set_mode(mode)
	return stub


## The UI root on a test progress and settings file, with `service`.
func _start(service: LeaderboardService, opted_in: bool = false, stars: int = 0) -> UiRoot:
	_remove_files()
	LeaderboardService.set_shared(service)
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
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
	var economy: Economy = Economy.new(store, balance)
	_ui = (load(UI_SCENE) as PackedScene).instantiate() as UiRoot
	_ui.setup(SettingsStore.load_from(_settings_path), null, economy)
	_original_size = tree().root.size
	tree().root.add_child(_ui)
	_ui.ranking_screen.follow_system_motion = false
	_ui.ranking_screen.reduce_motion = false
	await _frames(2)
	return _ui


func _stop() -> void:
	tree().root.size = _original_size
	if _ui != null:
		_ui.ranking_screen.close()
		tree().root.remove_child(_ui)
		_ui.free()
		_ui = null
	await _frames(2)
	LeaderboardService.set_shared(null)
	_remove_files()


func _frames(count: int) -> void:
	for _frame: int in count:
		await tree().process_frame


func _open_menu(best: int) -> void:
	_ui.show_menu(best, false)
	for _frame: int in range(90):
		if _ui.menu_accepts_input():
			break
		await step_physics(1)
	await _frames(3)


func _resize(size: Vector2i) -> void:
	tree().root.size = size
	await _frames(4)


## The cup tapped on the menu; waits for the pop-in to end.
func _open_ranking() -> RankingScreen:
	_ui.menu_screen.leaderboard_button().pressed.emit()
	await _settle()
	return _ui.ranking_screen


func _settle() -> void:
	await tree().create_timer(UiMotion.POP_TIME + 0.2).timeout
	await _frames(3)


func _rect(control: Control) -> Rect2:
	return control.get_global_rect()


## A real finger tap at `at` (canvas pixels) through `Input.parse_input_event`.
func _finger(at: Vector2) -> void:
	var viewport: Viewport = tree().root
	for pressed: bool in [true, false]:
		var touch: InputEventScreenTouch = InputEventScreenTouch.new()
		touch.position = viewport.get_final_transform() * at
		touch.index = 0
		touch.pressed = pressed
		Input.parse_input_event(touch)
		await tree().process_frame
		await tree().process_frame


func _file_text(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


# --- AC-61: entry -----------------------------------------------------------------------

func test_the_cup_opens_the_screen_in_every_mode_and_back_returns_to_the_cup() -> bool:
	for index: int in range(LeaderboardServiceStub.MODE_IDS.size()):
		var mode: LeaderboardServiceStub.Mode = index as LeaderboardServiceStub.Mode
		var stub: LeaderboardServiceStub = _stub(mode)
		stub.slow_s = 0.2
		await _start(stub)
		await _open_menu(1500)
		var tag: String = LeaderboardServiceStub.MODE_IDS[mode]
		var progress_before: String = _file_text(_progress_path)
		var settings_before: String = _file_text(_settings_path)
		var screen: RankingScreen = await _open_ranking()
		assert_true(screen.is_open() and _ui.ranking_open(), "%s: the cup opens the Ranking screen" % tag)
		assert_true(_ui.menu_open(), "%s: over the menu" % tag)
		assert_true(not _ui.menu_accepts_input(), "%s: the menu takes no input under it" % tag)
		assert_eq(stub.starts + stub.sign_ins + stub.shows, 0, "%s: no start, no sign-in, no system window" % tag)
		assert_eq(_ui.menu_screen.last_message(), "", "%s: the tap shows no toast" % tag)
		assert_eq(screen.state(), RankingModel.STATE_SIGNED_OUT, "%s: not opted in: Signed out" % tag)
		# Android Back: one step to the menu, the focus on the cup.
		tree().root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		await _frames(3)
		assert_true(not screen.is_open(), "%s: Back leaves" % tag)
		assert_true(_ui.menu_accepts_input(), "%s: the menu takes input again" % tag)
		assert_true(_ui.menu_screen.leaderboard_button().has_focus(), "%s: the focus is on the cup" % tag)
		assert_eq(_file_text(_progress_path), progress_before, "%s: progress.cfg unchanged" % tag)
		assert_eq(_file_text(_settings_path), settings_before, "%s: settings.cfg unchanged" % tag)
		await _stop()
	# Opted in and signed in: the button Back, and the cup again.
	var signed: LeaderboardServiceStub = _stub()
	await _start(signed, true)
	await _open_menu(800)
	var screen2: RankingScreen = await _open_ranking()
	assert_eq(screen2.state(), RankingModel.STATE_LIST, "opted in: the list")
	screen2.back_button().pressed.emit()
	await _frames(2)
	assert_true(not screen2.is_open() and _ui.menu_accepts_input(), "the Back button returns to the menu")
	assert_true(_ui.menu_screen.leaderboard_button().has_focus(), "focus on the cup")
	await _stop()
	return true


func test_the_menu_lock_applies_and_no_other_screen_reaches_it() -> bool:
	var stub: LeaderboardServiceStub = _stub()
	await _start(stub, true)
	_ui.show_menu(1200, false)
	await _frames(1)
	assert_true(not _ui.menu_accepts_input(), "the menu is locked during its entry")
	_ui.menu_screen.leaderboard_button().pressed.emit()
	await _frames(2)
	assert_true(not _ui.ranking_open(), "a cup tap during the entry is lost")
	for _frame: int in range(90):
		if _ui.menu_accepts_input():
			break
		await step_physics(1)
	# Pause, Game Over, the aquarium, the shop and the level map have no way in.
	for path: String in ["res://scripts/ui/pause", "res://scripts/ui/game_over", "res://scripts/ui/aquarium", "res://scripts/ui/shop", "res://scripts/ui/levels", "res://scripts/ui/level_result"]:
		for file_name: String in DirAccess.get_files_at(path):
			if file_name.ends_with(".gd"):
				var text: String = FileAccess.get_file_as_string(path.path_join(file_name))
				assert_true(not text.contains("open_ranking") and not text.contains("RankingScreen"), "%s does not open the Ranking screen" % file_name)
	# The switch off hides the cup: no way in.
	_ui.open_settings_from_menu()
	await _frames(2)
	_ui.settings_screen.leaderboard_toggle().button_pressed = false
	await _frames(1)
	_ui.close_settings()
	_ui.open_ranking()
	await _frames(2)
	assert_true(not _ui.ranking_open(), "the switch off: no screen")
	await _stop()
	# A release build without Play Games: no cup and no screen.
	await _start(LeaderboardService.create(false, false))
	await _open_menu(500)
	assert_true(not _ui.menu_screen.leaderboard_button().visible, "release without Play Games: no cup")
	_ui.open_ranking()
	await _frames(2)
	assert_true(not _ui.ranking_open(), "and no way into the screen")
	await _stop()
	return true


# --- AC-62: layout --------------------------------------------------------------------------

## True when `rect` is `expected` within 2 px on every side (7.2: "+/- 2 px").
func _near_rect(rect: Rect2, expected: Rect2) -> bool:
	return absf(rect.position.x - expected.position.x) <= 2.0 and absf(rect.position.y - expected.position.y) <= 2.0 \
		and absf(rect.end.x - expected.end.x) <= 2.0 and absf(rect.end.y - expected.end.y) <= 2.0


func _tag(size: Vector2i, insets: Vector2) -> String:
	return "%dx%d T%d/B%d" % [size.x, size.y, int(insets.x), int(insets.y)]


## The screen at `size` with `insets` (the root re-pushes 0 / 0 on a resize, so the insets
## go in after it), opened from the menu and settled.
func _open_at(size: Vector2i, insets: Vector2, best: int = 1000) -> RankingScreen:
	await _resize(size)
	_ui.ranking_screen.set_insets(insets.x, insets.y)
	await _open_menu(best)
	var screen: RankingScreen = await _open_ranking()
	await _frames(3)
	return screen


## 7.2 (SOU-237): the old fixed values (panel at y 220, the own row at H - 672, Back 56 px
## above the bottom edge, Sign in directly above Back) are now measured from S_top = T + 24
## and S_bot = H - B - 56 at the four sizes with and without insets; with T / B 0 / 0 they
## are the old values to the pixel. Total stars, the +480 / +720 and the sizes are kept.
func test_the_layout_from_s_top_and_s_bot_at_every_size() -> bool:
	var stub: LeaderboardServiceStub = _stub()
	await _start(stub, true)
	var panel_heights: Dictionary = {}
	for insets: Vector2 in INSETS:
		for size: Vector2i in SIZES:
			var tag: String = _tag(size, insets)
			var screen: RankingScreen = await _open_at(size, insets)
			var view: Rect2 = screen.get_viewport().get_visible_rect()
			var h: float = view.size.y
			var cx: float = view.size.x * 0.5
			var left: float = cx - 476.0
			var s_top: float = insets.x + 24.0
			var s_bot: float = h - insets.y - 56.0
			var stack: Array[Control] = [screen.title_ribbon(), screen.caption_line(), screen.list_panel(), screen.own_slot()]
			for chip: String in LeaderboardService.WINDOWS:
				stack.append(screen.chip_button(chip))
			for board: String in LeaderboardService.BOARDS:
				stack.append(screen.tab_button(board))
			stack.append(screen.back_button())
			for control: Control in stack:
				assert_true(control.is_visible_in_tree(), "%s: %s drawn" % [tag, control.name])
				assert_true(view.encloses(_rect(control)), "%s: %s on screen (%s)" % [tag, control.name, _rect(control)])
			# The ribbon art fitted by its aspect into the 560 x 120 box, left-aligned (as Skins and Shop).
			var ribbon: Rect2 = _rect(screen.title_ribbon())
			assert_true(Rect2(cx - 500.0, s_top, 560.0, 120.0).grow(0.5).encloses(ribbon) and absf(ribbon.position.x - (cx - 500.0)) <= 2.0 and (absf(ribbon.size.x - 560.0) <= 2.0 or absf(ribbon.size.y - 120.0) <= 2.0), "%s: the ribbon in its 560 x 120 box at cx - 500, S_top (%s)" % [tag, ribbon])
			assert_true(_near_rect(_rect(screen.caption_line()), Rect2(left, s_top + 132.0, 952.0, 48.0)), "%s: the caption line (%s)" % [tag, _rect(screen.caption_line())])
			assert_true(_near_rect(_rect(screen.list_panel()), Rect2(left, s_top + 196.0, 952.0, s_bot - 640.0 - s_top - 196.0)), "%s: the panel S_top + 196 to S_bot - 640 (%s)" % [tag, _rect(screen.list_panel())])
			assert_true(_near_rect(_rect(screen.own_slot()), Rect2(left, s_bot - 616.0, 952.0, 136.0)), "%s: the own slot 952 x 136 at S_bot - 616 (%s)" % [tag, _rect(screen.own_slot())])
			for index: int in range(LeaderboardService.WINDOWS.size()):
				var chip: String = LeaderboardService.WINDOWS[index]
				var rect: Rect2 = _rect(screen.chip_button(chip))
				assert_true(_near_rect(rect, Rect2(left + 324.0 * float(index), s_bot - 456.0, 304.0, 136.0)), "%s: chip %s 304 x 136 at S_bot - 456 (%s)" % [tag, chip, rect])
				assert_true(rect.position.y >= h * 0.7, "%s: chip %s in the lower 30%%" % [tag, chip])
			for index: int in range(LeaderboardService.BOARDS.size()):
				var board: String = LeaderboardService.BOARDS[index]
				var rect: Rect2 = _rect(screen.tab_button(board))
				assert_true(_near_rect(rect, Rect2(left + 484.0 * float(index), s_bot - 296.0, 468.0, 136.0)), "%s: tab %s 468 x 136 at S_bot - 296 (%s)" % [tag, board, rect])
				assert_true(rect.position.y >= h * 0.7, "%s: tab %s in the lower 30%%" % [tag, board])
			var back: Rect2 = _rect(screen.back_button())
			assert_true(_near_rect(back, Rect2(left, s_bot - 136.0, 952.0, 136.0)), "%s: Back 952 x 136 ending at S_bot (%s)" % [tag, back])
			# The table of 7.2, literally, at 1080 x 1920 and 1440 x 1920.
			if size.y == 1920:
				var expected_top: float = 220.0 if insets.x == 0.0 else 340.0
				var expected_bottom: float = 1224.0 if insets.x == 0.0 else 1164.0
				assert_true(absf(_rect(screen.list_panel()).position.y - expected_top) <= 2.0 and absf(_rect(screen.list_panel()).end.y - expected_bottom) <= 2.0, "%s: the panel %d to %d (7.2)" % [tag, int(expected_top), int(expected_bottom)])
			# No overlap, top to bottom.
			var order: Array[Control] = [screen.title_ribbon(), screen.caption_line(), screen.list_panel(), screen.own_slot(), screen.chip_button("all"), screen.tab_button("best"), screen.back_button()]
			for index: int in range(1, order.size()):
				assert_true(_rect(order[index - 1]).end.y <= _rect(order[index]).position.y + 0.5, "%s: %s above %s" % [tag, order[index - 1].name, order[index].name])
			panel_heights["%d/%d/%d" % [size.x, size.y, int(insets.x)]] = _rect(screen.list_panel()).size.y
			# Total stars: no chips, the panel's bottom and the own row 160 px lower.
			var own_y: float = _rect(screen.own_slot()).position.y
			var panel_top: float = _rect(screen.list_panel()).position.y
			var panel_end: float = _rect(screen.list_panel()).end.y
			var tab_y: float = _rect(screen.tab_button("best")).position.y
			screen.tab_button("stars").pressed.emit()
			await _frames(3)
			assert_true(not screen.chips_row().visible, "%s: Total stars draws no chips" % tag)
			assert_true(absf(_rect(screen.own_slot()).position.y - own_y - 160.0) < 1.0, "%s: the own row slot sits 160 px lower" % tag)
			assert_true(absf(_rect(screen.list_panel()).end.y - panel_end - 160.0) < 1.0 and absf(_rect(screen.list_panel()).position.y - panel_top) < 0.5, "%s: the panel's bottom 160 px lower, its top kept" % tag)
			assert_true(absf(_rect(screen.tab_button("best")).position.y - tab_y) < 0.5, "%s: the tabs do not move" % tag)
			assert_true(absf(_rect(screen.back_button()).end.y - back.end.y) < 0.5, "%s: nor Back" % tag)
			screen.tab_button("best").pressed.emit()
			await _frames(2)
			screen.back_button().pressed.emit()
			await _frames(2)
	for inset: int in [0, 120]:
		var short: float = float(panel_heights["1080/1920/%d" % inset])
		assert_true(absf(float(panel_heights["1080/2400/%d" % inset]) - short - 480.0) < 1.0, "T%d: 2400: the extra 480 px go to the panel (%s)" % [inset, panel_heights])
		assert_true(absf(float(panel_heights["1080/2640/%d" % inset]) - short - 720.0) < 1.0, "T%d: 2640: the extra 720 px go to the panel" % inset)
		assert_true(absf(float(panel_heights["1440/1920/%d" % inset]) - short) < 1.0, "T%d: the tablet's panel is the phone's" % inset)
	await _stop()
	# Signed out: no chips, tabs or own row; Sign in 952 x 184 at S_bot - 344, 24 above Back;
	# the panel the same as on Empty / Offline / Error, its bottom at S_bot - 640, so the state
	# scene fills it (Board on SOU-237; was S_bot - 368, spec 7.2, which left cream bands).
	await _start(_stub())
	for insets: Vector2 in INSETS:
		for size: Vector2i in SIZES:
			var tag: String = "%s signed out" % _tag(size, insets)
			var screen: RankingScreen = await _open_at(size, insets)
			var view: Rect2 = screen.get_viewport().get_visible_rect()
			var cx: float = view.size.x * 0.5
			var s_bot: float = view.size.y - insets.y - 56.0
			assert_true(not screen.chips_row().visible and not screen.tabs_row().visible and not screen.own_slot().visible, "%s: no chips, tabs or own row" % tag)
			var sign_in: Rect2 = _rect(screen.sign_in_button())
			assert_true(screen.sign_in_button().is_visible_in_tree() and _near_rect(sign_in, Rect2(cx - 476.0, s_bot - 344.0, 952.0, 184.0)), "%s: Sign in 952 x 184 at S_bot - 344 (%s)" % [tag, sign_in])
			assert_true(absf(_rect(screen.back_button()).position.y - sign_in.end.y - 24.0) < 0.5, "%s: 24 above Back" % tag)
			var panel: Rect2 = _rect(screen.list_panel())
			assert_true(absf(panel.end.y - (s_bot - 640.0)) <= 2.0, "%s: the panel ends at S_bot - 640, as on Empty (%s)" % [tag, panel])
			# The scene fills the panel as on Empty: drawn as wide as the panel's inner width at
			# the phone height (1080 x 1920 and the tablet), no band of bare cream above or below.
			var scene: Rect2 = _rect(screen.state_scene())
			assert_true(screen.state_scene().is_visible_in_tree() and panel.grow(0.5).encloses(scene), "%s: the scene inside the panel (%s in %s)" % [tag, scene, panel])
			if size.y == 1920:
				assert_true(scene.position.y - panel.position.y <= 24.0 + 32.0 and panel.end.y - scene.end.y <= 24.0 + 32.0, "%s: no cream band above or below the scene (%s in %s)" % [tag, scene, panel])
			assert_true(view.encloses(sign_in) and _rect(screen.list_panel()).end.y <= sign_in.position.y, "%s: on screen, the panel above it" % tag)
			if size == Vector2i(1080, 1920):
				var top: float = 1520.0 if insets.x == 0.0 else 1460.0
				assert_true(absf(sign_in.position.y - top) <= 2.0 and absf(sign_in.end.y - (top + 184.0)) <= 2.0, "%s: Sign in %d to %d (7.2)" % [tag, int(top), int(top) + 184])
			screen.back_button().pressed.emit()
			await _frames(2)
	await _stop()
	return true


# --- AC-64, AC-65: rows and the own row --------------------------------------------------------

func test_the_rows_medals_names_values_and_scroll() -> bool:
	var stub: LeaderboardServiceStub = _stub()
	await _start(stub, true)
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		await _open_menu(1000)
		var screen: RankingScreen = await _open_ranking()
		await _frames(3)
		# 7.3 (SOU-237): ranks 1 to 3 stand on the podium (2nd, 1st, 3rd from the left) and the
		# list starts at rank 4: the stub's 20 rows are a podium and 17 rows (was 20 rows with
		# the medals on the first 3).
		var podium: RankingPodium = screen.podium()
		assert_true(screen.podium_visible(), "%s: the podium is drawn" % tag)
		var order: Array[Control] = podium.columns_in_order()
		assert_true(order[0] == podium.column(2) and order[1] == podium.column(1) and order[2] == podium.column(3), "%s: the columns in the order 2, 1, 3" % tag)
		assert_true(_rect(order[0]).position.x < _rect(order[1]).position.x and _rect(order[1]).position.x < _rect(order[2]).position.x, "%s: left to right" % tag)
		for rank: int in range(1, 4):
			assert_eq(podium.name_label(rank).text, LeaderboardServiceStub.fake_name(rank), "%s: the name of rank %d on the podium" % [tag, rank])
			# Board on SOU-237 (was "the numeral on medal %d"): the medal is its picture only.
			assert_eq(podium.medal(rank).get_child_count(), 1, "%s: no numeral on medal %d" % [tag, rank])
		var rows: Array[RankingRow] = screen.list_rows()
		assert_eq(rows.size(), 17, "%s: the 17 rows from rank 4" % tag)
		for index: int in range(rows.size()):
			assert_eq(rows[index].rank, index + 4, "%s: rank order" % tag)
			assert_true(rows[index].mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s: a row is not a button" % tag)
			assert_true(not rows[index].has_medal(), "%s: rank %d has no medal" % [tag, index + 4])
			assert_true(absf(rows[index].size.y - 120.0) < 0.5, "%s: rows are 120 px" % tag)
			# 7.4: rank_row on odd ranks, rank_row_alt on even ranks (was the CREAM_SHADE tint).
			var art: String = ROW_ART if rows[index].rank % 2 == 1 else ROW_ALT_ART
			assert_eq(rows[index].plate_texture().resource_path, art, "%s: rank %d on %s" % [tag, rows[index].rank, art.get_file()])
		assert_true(RankingMedal.texture_for(1) != RankingMedal.texture_for(2) and RankingMedal.texture_for(2) != RankingMedal.texture_for(3), "gold, silver, bronze")
		assert_eq(rows[3].name_text(), "Player", "%s: an empty name reads Player" % tag)
		var long: Label = rows[5].name_label()
		var font: Font = long.get_theme_font("font")
		var full: float = font.get_string_size(long.text, HORIZONTAL_ALIGNMENT_LEFT, -1, long.get_theme_font_size("font_size")).x
		assert_true(long.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS and long.clip_text and full > long.size.x, "%s: the 40-character name ends with an ellipsis" % tag)
		# The nine-digit value of rank 1 is on the podium's value band, fully visible.
		var value: Label = podium.value_label(1)
		assert_eq(value.text, "999 999 999", "%s: the 9-digit value" % tag)
		var needed: float = value.get_theme_font("font").get_string_size(value.text, HORIZONTAL_ALIGNMENT_LEFT, -1, value.get_theme_font_size("font_size")).x
		assert_true(needed <= value.size.x + 0.5, "%s: fully visible (%.0f in %.0f)" % [tag, needed, value.size.x])
		assert_true(_rect(podium.step(1)).encloses(_rect(value)), "%s: inside its step" % tag)
		assert_true(value.get_theme_font_size("font_size") >= 30, "%s: shrunk at most to 30" % tag)
		# The list scrolls and the last row can be reached.
		var list: ScrollContainer = screen.list()
		list.scroll_vertical = 100000
		await _frames(2)
		assert_true(list.scroll_vertical > 0, "%s: the list scrolls" % tag)
		assert_true(_rect(list).grow(0.5).encloses(_rect(rows[16])), "%s: the last row can be reached" % tag)
		# A six-digit rank and "1M+" fit the own row.
		screen.own_row().show_own({"rank": 999999, "value": 999999999}, false)
		await _frames(2)
		var rank: Label = screen.own_row().rank_label()
		var rank_needed: float = rank.get_theme_font("font").get_string_size(rank.text, HORIZONTAL_ALIGNMENT_LEFT, -1, rank.get_theme_font_size("font_size")).x
		assert_eq(rank.text, "999 999", "%s: a 6-digit rank" % tag)
		assert_true(rank_needed <= rank.size.x + 0.5 and _rect(screen.own_row()).encloses(_rect(rank)), "%s: fully visible" % tag)
		screen.own_row().show_own({"rank": 1234567, "value": 10}, false)
		assert_eq(screen.own_row().rank_text(), "1M+", "%s: above 999 999 reads 1M+" % tag)
		screen.back_button().pressed.emit()
		await _frames(2)
	await _stop()
	return true


## Board pass 2026-12-09: the medals sat about half a row above their rows and the
## rank-1 medal was cut off by the top of the list. SOU-237 (7.3): with the podium each
## medal is centred on its column, above its step, and the whole podium is inside the list
## at scroll 0; with a two-row answer (no podium) the medals are in the rows, centred on them.
func test_each_medal_is_centred_on_its_podium_column_or_row_and_inside_the_list_at_scroll_0() -> bool:
	var stub: LeaderboardServiceStub = _stub()
	await _start(stub, true)
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		await _open_menu(1000)
		var screen: RankingScreen = await _open_ranking()
		# The podium's entry (8: 0.6 s) is over.
		await tree().create_timer(0.8).timeout
		var list: ScrollContainer = screen.list()
		list.scroll_vertical = 0
		await _frames(2)
		var podium: RankingPodium = screen.podium()
		assert_true(_rect(list).grow(0.5).encloses(_rect(podium)), "%s: the podium fully inside the list at scroll 0" % tag)
		for rank: int in range(1, 4):
			var medal: Rect2 = _rect(podium.medal(rank))
			var column: Rect2 = _rect(podium.column(rank))
			assert_true(medal.size.y > 0.0, "%s: medal %d has a size" % [tag, rank])
			assert_true(absf(medal.get_center().x - column.get_center().x) < 0.5, "%s: medal %d centred on its column" % [tag, rank])
			assert_true(medal.get_center().y < _rect(podium.step(rank)).position.y, "%s: medal %d above its step" % [tag, rank])
			assert_true(_rect(list).grow(0.5).encloses(medal), "%s: medal %d fully inside the list at scroll 0" % [tag, rank])
		screen.back_button().pressed.emit()
		await _frames(2)
		# A two-row answer: no podium; ranks 1 and 2 show their medal in the row.
		_ui.leaderboard.ranking.top_rows = 2
		_ui.leaderboard.ranking.clear_cache()
		screen = await _open_ranking()
		await _frames(3)
		var rows: Array[RankingRow] = screen.list_rows()
		assert_true(not screen.podium_visible() and rows.size() == 2, "%s: two rows, no podium" % tag)
		for index: int in range(rows.size()):
			var medal: Rect2 = _rect(rows[index].medal())
			var row: Rect2 = _rect(rows[index])
			assert_true(rows[index].has_medal(), "%s: rank %d shows its medal" % [tag, index + 1])
			assert_true(absf(medal.get_center().y - row.get_center().y) < 0.5, "%s: medal %d centre y %.1f equals its row centre y %.1f" % [tag, index + 1, medal.get_center().y, row.get_center().y])
			assert_true(row.grow(0.5).encloses(medal), "%s: medal %d inside its row" % [tag, index + 1])
			assert_true(_rect(list).grow(0.5).encloses(medal), "%s: medal %d fully inside the list at scroll 0" % [tag, index + 1])
		screen.back_button().pressed.emit()
		await _frames(2)
		_ui.leaderboard.ranking.top_rows = 20
		_ui.leaderboard.ranking.clear_cache()
	await _stop()
	return true


func test_the_own_row_is_pinned_and_follows_the_answer() -> bool:
	var stub: LeaderboardServiceStub = _stub()
	await _start(stub, true)
	# A best of 0: the menu open submits nothing, so the stub has no entry.
	await _open_menu(0)
	var screen: RankingScreen = await _open_ranking()
	var own: RankingRow = screen.own_row()
	assert_true(own.is_visible_in_tree(), "the own row is drawn")
	assert_eq(own.name_text(), "You", "it reads You")
	assert_true(own.rank_text() == "–" and own.value_text() == "–", "no entry: a dash in rank and value")
	assert_true(own.outlined(), "the player's mark")
	# 7.4 (SOU-237): the own row is on `rank_own` (was a GOLD_LIGHT flat plate).
	assert_eq(own.plate_texture().resource_path, OWN_ART, "on rank_own")
	screen.back_button().pressed.emit()
	await _frames(2)
	# The stub accepts 50 000: the player is rank 6 in the list, and pinned. Under the
	# podium the list starts at rank 4, so rank 6 is rows[2] (was rows[5]).
	stub.submit(LeaderboardService.BOARD_BEST, 50000)
	await _frames(2)
	_ui.leaderboard.ranking.clear_cache()
	screen = await _open_ranking()
	var rows: Array[RankingRow] = screen.list_rows()
	assert_true(rows.size() == 17 and rows[2].is_player and rows[2].outlined(), "the list row of the player has the player's mark")
	assert_eq(rows[2].rank, 6, "at rank 6")
	assert_eq(rows[2].plate_texture().resource_path, OWN_ART, "on rank_own, as the pinned row")
	assert_eq(rows[2].value_text(), "50 000", "with the value")
	assert_true(not rows[1].outlined() and rows[1].plate_texture().resource_path != OWN_ART, "other rows do not")
	for rank: int in range(1, 4):
		assert_true(not screen.podium().outlined(rank), "no podium column carries the mark (rank %d)" % rank)
	assert_eq(screen.own_row().rank_text(), "6", "the pinned row: rank 6")
	assert_eq(screen.own_row().value_text(), "50 000", "and the value")
	var pinned: Rect2 = _rect(screen.own_slot())
	screen.list().scroll_vertical = 100000
	await _frames(2)
	assert_true(_rect(screen.own_slot()).is_equal_approx(pinned), "the own row does not scroll")
	# The player's name is never drawn: no row reads anything but names and "You".
	for row: RankingRow in rows:
		assert_true(row.name_text() != "You" or row.is_player, "only the own row reads You")
	screen.back_button().pressed.emit()
	await _frames(2)
	await _stop()
	return true


# --- AC-67, AC-68: states -------------------------------------------------------------------------

func test_each_stub_mode_draws_its_state_texts_and_controls() -> bool:
	var cases: Array[Array] = [
		[LeaderboardServiceStub.Mode.SIGNED_IN, RankingModel.STATE_LIST, "", ""],
		[LeaderboardServiceStub.Mode.EMPTY, RankingModel.STATE_EMPTY, "No scores yet", "Be the first!"],
		[LeaderboardServiceStub.Mode.ERROR, RankingModel.STATE_ERROR, "Can't load the ranking", ""],
		[LeaderboardServiceStub.Mode.OFFLINE, RankingModel.STATE_OFFLINE, "No connection", ""],
	]
	for case: Array in cases:
		var stub: LeaderboardServiceStub = _stub()
		await _start(stub, true)
		await _frames(2)
		stub.set_mode(case[0] as LeaderboardServiceStub.Mode)
		await _open_menu(700)
		var loads: int = stub.loads.size()
		var screen: RankingScreen = await _open_ranking()
		var tag: String = stub.mode_id()
		assert_eq(screen.state(), String(case[1]), "%s: %s" % [tag, case[1]])
		assert_eq(screen.state_message(), String(case[2]), "%s: the message" % tag)
		assert_eq(screen.state_sub(), String(case[3]), "%s: the second line" % tag)
		var failed: bool = case[1] == RankingModel.STATE_ERROR or case[1] == RankingModel.STATE_OFFLINE
		assert_eq(screen.try_again_button().is_visible_in_tree(), failed, "%s: Try again only in Error and Offline" % tag)
		assert_eq(screen.own_row().is_visible_in_tree(), not failed, "%s: the own row otherwise" % tag)
		assert_true(screen.tabs_row().is_visible_in_tree() and screen.chips_row().is_visible_in_tree(), "%s: tabs and chips" % tag)
		assert_true(not screen.sign_in_button().visible, "%s: no Sign in" % tag)
		# 7.6 (SOU-237): each state but List shows the scene and its own creature.
		var listing: bool = case[1] == RankingModel.STATE_LIST
		assert_eq(screen.state_scene().is_visible_in_tree(), not listing, "%s: the state scene %s" % [tag, "hidden" if listing else "drawn"])
		if not listing:
			assert_eq(screen.state_scene().texture.resource_path, SCENE_ART, "%s: state_scene" % tag)
			var creature: String = String(RankingScreen.STATE_CREATURES[case[1]])
			assert_eq(screen.state_creature_texture().resource_path, RankingScreen.CREATURE_ART % [creature, "base"], "%s: the %s" % [tag, creature])
		if failed:
			assert_true(screen.try_again_button() is HomeArtButton and (screen.try_again_button() as HomeArtButton).normal_art.resource_path.ends_with("button_back.png"), "%s: Try again on button_back" % tag)
		if case[1] == RankingModel.STATE_EMPTY:
			assert_eq(screen.own_row().rank_text(), "–", "Empty: the own row reads a dash")
		if case[1] == RankingModel.STATE_OFFLINE:
			assert_eq(stub.loads.size(), loads, "Offline: no request sent")
		if failed:
			screen.try_again_button().pressed.emit()
			if case[1] == RankingModel.STATE_ERROR:
				assert_true(screen.try_again_button().disabled, "Try again is dimmed while its request runs")
			await _frames(4)
			assert_true(not screen.try_again_button().disabled, "%s: enabled again after its answer" % tag)
		assert_true(_ui.find_children("*", "AcceptDialog", true, false).is_empty(), "%s: no popup" % tag)
		await _stop()
	# Signed out: the message, the caption, Sign in and Back only.
	await _start(_stub(LeaderboardServiceStub.Mode.SIGNED_OUT))
	await _open_menu(700)
	var out: RankingScreen = await _open_ranking()
	assert_eq(out.state_message(), "Sign in with Google Play Games to see the ranking.", "Signed out: the message")
	assert_eq(out.state_sub(), "Signing in is optional.", "and the caption")
	assert_true(out.sign_in_button().is_visible_in_tree() and out.back_button().is_visible_in_tree(), "Sign in and Back")
	assert_eq(out.sign_in_button().text, "Sign in", "reads Sign in")
	assert_true(out.sign_in_button() is AquariumDoneButton and (out.sign_in_button() as AquariumDoneButton).normal_art.resource_path.ends_with("home_play.png"), "Sign in on home_play")
	assert_true(out.state_scene().is_visible_in_tree(), "Signed out: the state scene")
	assert_eq(out.state_creature_texture().resource_path, RankingScreen.CREATURE_ART % ["turtle", "base"], "and the turtle")
	await _stop()
	return true


func test_loading_shows_the_skeleton_then_the_list_slow_mode() -> bool:
	var stub: LeaderboardServiceStub = _stub()
	stub.slow_s = 1.0
	await _start(stub, true)
	await _frames(2)
	stub.set_mode(LeaderboardServiceStub.Mode.SLOW)
	await _open_menu(700)
	_ui.menu_screen.leaderboard_button().pressed.emit()
	await _frames(1)
	var screen: RankingScreen = _ui.ranking_screen
	assert_eq(screen.state(), RankingModel.STATE_LOADING, "Loading within one frame")
	assert_true(screen.skeleton().visible and screen.skeleton().get_child_count() == 8, "8 skeleton rows")
	assert_true(screen.own_skeleton().visible, "and the skeleton of the own row")
	assert_eq(screen.state_message(), "", "no text")
	assert_true(not screen.state_box().visible, "no message box")
	# A tab while loading: its own state; the first answer is not drawn.
	screen.tab_button("stars").pressed.emit()
	await _frames(1)
	assert_eq(screen.state(), RankingModel.STATE_LOADING, "Total stars loading")
	await tree().create_timer(1.3).timeout
	await _frames(2)
	assert_eq(screen.state(), RankingModel.STATE_LIST, "Slow: then the list")
	assert_eq(screen.caption_text(), "Stars from all levels", "of Total stars")
	# SOU-237 (7.3): rank 1 is on the podium (was list_rows()[0]); the list rows keep the star.
	assert_true(screen.podium().star(1).visible and screen.list_rows()[0].star_visible(), "with the star icon")
	assert_eq(screen.podium().value_label(1).text, "90", "90 stars")
	screen.tab_button("best").pressed.emit()
	await _frames(1)
	assert_eq(screen.state(), RankingModel.STATE_LIST, "the first answer was cached")
	assert_eq(screen.caption_text(), "Best endless score", "Best endless score")
	await _stop()
	return true


func test_sign_in_on_the_screen() -> bool:
	var stub: LeaderboardServiceStub = _stub(LeaderboardServiceStub.Mode.OFFLINE)
	await _start(stub, false, 4)
	await _open_menu(1200)
	var screen: RankingScreen = await _open_ranking()
	assert_eq(screen.state(), RankingModel.STATE_SIGNED_OUT, "signed out and offline: Signed out")
	screen.sign_in_button().pressed.emit()
	await _frames(2)
	assert_eq(screen.last_message(), "No connection", "offline Sign in: the toast No connection")
	var toasts: Array[Node] = screen.toast_layer().find_children("*", "MessageToast", true, false)
	assert_true(not toasts.is_empty(), "the toast is on the screen")
	assert_eq(stub.starts + stub.sign_ins, 0, "nothing starts")
	stub.set_mode(LeaderboardServiceStub.Mode.SIGNED_OUT)
	screen.sign_in_button().pressed.emit()
	assert_true(screen.sign_in_button().disabled and screen.sign_in_button().text == "Signing in…", "dimmed, Signing in…")
	await _frames(5)
	assert_eq(screen.last_message(), "Not signed in", "declined: Not signed in")
	assert_true(not screen.sign_in_button().disabled and screen.sign_in_button().text == "Sign in", "enabled again")
	assert_true(not _saved().leaderboard_opted_in, "nothing saved")
	stub.set_mode(LeaderboardServiceStub.Mode.SIGNED_IN)
	screen.sign_in_button().pressed.emit()
	await _frames(4)
	assert_true(_saved().leaderboard_opted_in, "success: opted_in saved")
	assert_eq(stub.submissions.size(), 2, "the best and the star total submitted")
	await _frames(3)
	assert_eq(screen.state(), RankingModel.STATE_LIST, "then the list of Best score, All time")
	assert_true(screen.tabs_row().is_visible_in_tree(), "the tabs appear")
	assert_eq(stub.shows, 0, "the system window never opens")
	await _stop()
	return true


# --- AC-73, AC-74: look and the debug chip -----------------------------------------------------------

func test_the_test_data_chip_is_drawn_in_a_debug_build_only() -> bool:
	await _start(_stub(), true)
	await _open_menu(700)
	var screen: RankingScreen = await _open_ranking()
	assert_true(screen.test_chip().is_visible_in_tree(), "debug: the Test data chip")
	assert_eq(screen.test_chip().word(), "Test data", "reads Test data")
	assert_true(_rect(screen.test_chip()).position.x > _rect(screen.title_ribbon()).end.x, "right of the ribbon")
	# 7.1 row 2 (SOU-237): book_chip 200 x 56, right = cx + 500.
	var cx: float = screen.get_viewport().get_visible_rect().size.x * 0.5
	assert_true(_near_rect(_rect(screen.test_chip()), Rect2(cx + 300.0, 24.0 + 32.0, 200.0, 56.0)), "200 x 56, right = cx + 500, centred on S_top + 60 (%s)" % _rect(screen.test_chip()))
	screen.back_button().pressed.emit()
	await _frames(2)
	screen.debug_build = false
	screen = await _open_ranking()
	assert_true(not screen.test_chip().visible, "a release build draws no chip")
	await _stop()
	return true


func test_no_colour_size_or_font_literal_in_the_ranking_files() -> bool:
	var scripts: Array[String] = []
	for file_name: String in DirAccess.get_files_at("res://scripts/ui/ranking"):
		# SOU-237: `ranking_tokens.gd` is where the screen's sizes are written (the Task's
		# token file); every other ranking script reads them from there.
		if file_name.ends_with(".gd") and file_name != "ranking_tokens.gd":
			scripts.append("res://scripts/ui/ranking".path_join(file_name))
	assert_true(scripts.size() >= 5, "the screen, the row, the medal, the podium and the choice button")
	assert_true(FileAccess.file_exists("res://scripts/ui/ranking/ranking_tokens.gd"), "the token file")
	var colour: RegEx = RegEx.create_from_string("Color\\(|Color8\\(|\"#[0-9A-Fa-f]{3,8}\"|from_string\\(")
	var font: RegEx = RegEx.create_from_string("font_size\",\\s*[0-9]")
	var number: RegEx = RegEx.create_from_string("(Vector2\\(|Rect2\\(|custom_minimum_size\\.[xy]\\s*=\\s*)[^)]*[0-9]{2,}")
	for path: String in scripts:
		var text: String = FileAccess.get_file_as_string(path)
		assert_true(colour.search(text) == null, "%s: no colour literal" % path.get_file())
		assert_true(font.search(text) == null, "%s: no font size literal" % path.get_file())
		assert_true(number.search(text) == null, "%s: no size literal" % path.get_file())
	for file_name: String in DirAccess.get_files_at("res://scenes/ui/ranking"):
		if not file_name.ends_with(".tscn"):
			continue
		var scene: String = FileAccess.get_file_as_string("res://scenes/ui/ranking".path_join(file_name))
		for word: String in ["Color(", "theme_override", "custom_minimum_size", "font_size", "offset_"]:
			assert_true(not scene.contains(word), "%s: no %s" % [file_name, word])
	# The looks (SOU-237, 7.1 and 7.5): the panel draws `panel_cream` (was a CREAM / NAVY
	# StyleBoxFlat); exactly the selected tab and chip are `is_selected()` on `tab_plate_on`
	# with a navy label, the others on `tab_plate` with a navy label too (Board on SOU-237:
	# was white with a 5 px outline on `tab_plate`, hard to read; at first the PrimaryButton /
	# SecondaryButton variation).
	await _start(_stub(), true)
	await _open_menu(700)
	var screen: RankingScreen = await _open_ranking()
	var panel: StyleBoxTexture = screen.list_panel().get_theme_stylebox("panel") as StyleBoxTexture
	assert_true(panel != null and panel.texture.resource_path == PANEL_ART, "the panel draws panel_cream")
	for board: String in LeaderboardService.BOARDS:
		var tab: RankingChoiceButton = screen.tab_button(board)
		var on: bool = board == LeaderboardService.BOARD_BEST
		assert_eq(tab.is_selected(), on, "tab %s selected %s" % [board, on])
		assert_eq(tab.plate_texture().resource_path, TAB_ON_ART if on else TAB_ART, "tab %s plate" % board)
		assert_true(tab.label_colour() == UiTokens.NAVY, "tab %s label navy" % board)
		assert_eq(tab.label_outline(), 0, "tab %s label with no outline" % board)
		assert_eq(tab.get_theme_font_size("font_size"), 52, "tab %s label 52" % board)
		_assert_choice_contrast(tab, "tab %s" % board)
	for window: String in LeaderboardService.WINDOWS:
		var chip: RankingChoiceButton = screen.chip_button(window)
		var on: bool = window == LeaderboardService.WINDOW_ALL
		assert_eq(chip.is_selected(), on, "chip %s selected %s" % [window, on])
		assert_eq(chip.plate_texture().resource_path, TAB_ON_ART if on else TAB_ART, "chip %s plate" % window)
		assert_true(chip.label_colour() == UiTokens.NAVY and chip.label_outline() == 0, "chip %s label navy, no outline" % window)
		assert_eq(chip.get_theme_font_size("font_size"), 44, "chip %s label 44" % window)
		_assert_choice_contrast(chip, "chip %s" % window)
	# Both states of one button: select an unselected chip, then the first chip again.
	var week: RankingChoiceButton = screen.chip_button(LeaderboardService.WINDOWS[1])
	for selected: bool in [true, false]:
		week.set_selected(selected)
		assert_eq(week.plate_texture().resource_path, TAB_ON_ART if selected else TAB_ART, "the chip's plate follows its state %s" % selected)
		assert_true(week.label_colour() == UiTokens.NAVY, "navy when selected %s" % selected)
		_assert_choice_contrast(week, "the chip selected %s" % selected)
	await _stop()
	return true


## The label against its plate's face (the plate file's middle, on the label's centre line
## +- 8 file px): the mean face colour at least 4.5 : 1, and 90 % of the face's opaque pixels
## too (a gloss highlight may be lighter).
func _assert_choice_contrast(button: RankingChoiceButton, tag: String) -> void:
	var image: Image = button.plate_texture().get_image()
	if image.is_compressed():
		image.decompress()
	var scale: float = float(image.get_height()) / RankingTokens.CONTROL_HEIGHT
	var centre_y: int = int(roundf((RankingTokens.CHOICE_TEXT_Y_ON if button.is_selected() else RankingTokens.CHOICE_TEXT_Y) * scale))
	var left: int = int(RankingTokens.CHOICE_MARGINS.x * scale)
	var right: int = image.get_width() - int(RankingTokens.CHOICE_MARGINS.z * scale)
	var reach: int = int(roundf(8.0 * scale))
	var colour: Color = button.label_colour()
	var total: Color = Color(0.0, 0.0, 0.0, 0.0)
	var count: int = 0
	var passing: int = 0
	for y: int in range(centre_y - reach, centre_y + reach + 1):
		for x: int in range(left, right):
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a < 0.9:
				continue
			total += pixel
			count += 1
			if _contrast(colour, pixel) >= RankingTokens.CHOICE_MIN_CONTRAST:
				passing += 1
	assert_true(count > 0, "%s: the plate's face sampled" % tag)
	if count == 0:
		return
	var mean: Color = total / float(count)
	assert_true(_contrast(colour, mean) >= RankingTokens.CHOICE_MIN_CONTRAST, "%s: the label at least 4.5 : 1 on its plate (%.2f on %s)" % [tag, _contrast(colour, mean), mean.to_html(false)])
	assert_true(float(passing) / float(count) >= 0.9, "%s: 90 %% of the face at least 4.5 : 1 (%d of %d)" % [tag, passing, count])


static func _luminance(colour: Color) -> float:
	var channels: Array[float] = []
	for value: float in [colour.r, colour.g, colour.b]:
		channels.append(value / 12.92 if value <= 0.03928 else pow((value + 0.055) / 1.055, 2.4))
	return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2]


static func _contrast(a: Color, b: Color) -> float:
	var la: float = _luminance(a)
	var lb: float = _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func test_rows_fade_in_staggered_and_the_skeleton_pulses_unless_reduce_motion() -> bool:
	for reduce: bool in [false, true]:
		var stub: LeaderboardServiceStub = _stub()
		stub.slow_s = 0.6
		await _start(stub, true)
		await _frames(2)
		_ui.ranking_screen.reduce_motion = reduce
		stub.set_mode(LeaderboardServiceStub.Mode.SLOW)
		await _open_menu(700)
		_ui.menu_screen.leaderboard_button().pressed.emit()
		await _frames(2)
		var screen: RankingScreen = _ui.ranking_screen
		screen.reduce_motion = reduce
		assert_eq(screen.pulsing(), not reduce, "reduce %s: the skeleton pulses %s" % [reduce, not reduce])
		if reduce:
			assert_true(is_equal_approx(screen.skeleton().modulate.a, UiTokens.RANK_SKELETON_ALPHA_STILL), "a still skeleton")
		await tree().create_timer(0.7).timeout
		await _frames(1)
		var rows: Array[RankingRow] = screen.list_rows()
		# SOU-237 (7.3): the podium heads the list, so the list holds ranks 4 to 20 (was 20).
		assert_eq(rows.size(), 17, "the list")
		await tree().create_timer(0.1).timeout
		if reduce:
			assert_true(rows[7].modulate.a >= rows[0].modulate.a - 0.05, "no stagger: the rows fade together")
		else:
			assert_true(rows[7].modulate.a < rows[0].modulate.a, "staggered: row 8 behind row 1 (%.2f < %.2f)" % [rows[7].modulate.a, rows[0].modulate.a])
		await tree().create_timer(0.5).timeout
		assert_true(is_equal_approx(rows[16].modulate.a, 1.0), "every row ends fully drawn")
		assert_true(is_equal_approx(screen.podium().modulate.a, 1.0), "and the podium")
		await _stop()
	return true


# --- Real touches at the three sizes ----------------------------------------------------------------

func test_real_touches_on_the_tabs_chips_and_back() -> bool:
	var stub: LeaderboardServiceStub = _stub()
	await _start(stub, true)
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		await _open_menu(900)
		await _finger(_rect(_ui.menu_screen.leaderboard_button()).get_center())
		await _settle()
		var screen: RankingScreen = _ui.ranking_screen
		assert_true(screen.is_open(), "%s: a finger on the cup opens it" % tag)
		await _finger(_rect(screen.chip_button("week")).get_center())
		await _frames(3)
		assert_eq(screen.model().window, LeaderboardService.WINDOW_WEEK, "%s: a finger on This week" % tag)
		assert_true(screen.chip_button("week").is_selected() and not screen.chip_button("all").is_selected(), "%s: now the selected one (SOU-237: is_selected, was PrimaryButton)" % tag)
		await _finger(_rect(screen.tab_button("stars")).get_center())
		await _frames(3)
		assert_eq(screen.model().board, LeaderboardService.BOARD_STARS, "%s: a finger on Total stars" % tag)
		# A finger on a row does nothing.
		var before: String = "%s|%s|%s" % [screen.model().board, screen.model().window, screen.state()]
		if not screen.list_rows().is_empty():
			await _finger(_rect(screen.list_rows()[2]).get_center())
		assert_eq("%s|%s|%s" % [screen.model().board, screen.model().window, screen.state()], before, "%s: a row tap does nothing" % tag)
		await _finger(_rect(screen.back_button()).get_center())
		await _frames(2)
		assert_true(not screen.is_open(), "%s: a finger on Back leaves" % tag)
	await _stop()
	return true


# --- AC-76: no effect on the save ---------------------------------------------------------------------

func test_using_the_screen_writes_nothing() -> bool:
	var stub: LeaderboardServiceStub = _stub()
	await _start(stub, true)
	await _open_menu(900)
	await _frames(4)
	var progress_before: String = _file_text(_progress_path)
	var settings_before: String = _file_text(_settings_path)
	var sent: int = stub.submissions.size()
	var screen: RankingScreen = await _open_ranking()
	for board: String in LeaderboardService.BOARDS:
		screen.tab_button(board).pressed.emit()
		await _frames(3)
		if board == LeaderboardService.BOARD_BEST:
			for window: String in LeaderboardService.WINDOWS:
				screen.chip_button(window).pressed.emit()
				await _frames(3)
	screen.list().scroll_vertical = 500
	screen.back_button().pressed.emit()
	await _frames(3)
	assert_eq(_file_text(_progress_path), progress_before, "progress.cfg unchanged")
	assert_eq(_file_text(_settings_path), settings_before, "settings.cfg unchanged")
	assert_eq(stub.submissions.size(), sent, "nothing submitted by the screen")
	await _stop()
	return true


# --- SOU-266: the toast on the signed-out screen ------------------------------------------------

const TOAST_STEP_S: float = 1.0 / 60.0


## Plays `toast` to its end through `tween` in steps of TOAST_STEP_S (the test's own time,
## no wall clock): [the toast's own rectangle, the drawn one with the shadow] at the start
## and after every step.
func _toast_path(toast: MessageToast, tween: Tween) -> Array[Array]:
	var out: Array[Array] = []
	tween.pause()
	out.append([toast.get_global_rect(), toast.drawn_global_rect()])
	var total: float = BookToast.FADE_IN_S + BookToast.HOLD_S + BookToast.RISE_S
	for _step: int in range(ceili(total / TOAST_STEP_S) + 2):
		tween.custom_step(TOAST_STEP_S)
		if not is_instance_valid(toast):
			break
		out.append([toast.get_global_rect(), toast.drawn_global_rect()])
	return out


## Item 1 and 3: at the four sizes with and without insets, both texts play in the band
## between the panel's bottom and Sign in's top, centred, 16 px from both for the whole
## life (shadow included), touching neither the panel, the message, the second line nor
## Sign in, and rise a little.
func test_the_signed_out_toast_plays_in_the_band_between_the_panel_and_sign_in() -> bool:
	await _start(_stub())
	for insets: Vector2 in INSETS:
		for size: Vector2i in SIZES:
			var tag: String = "%s signed out" % _tag(size, insets)
			var screen: RankingScreen = await _open_at(size, insets)
			assert_eq(screen.state(), RankingModel.STATE_SIGNED_OUT, "%s: Signed out" % tag)
			var panel: Rect2 = _rect(screen.list_panel())
			var sign_in: Rect2 = _rect(screen.sign_in_button())
			var band: Rect2 = Rect2(panel.position.x, panel.end.y, panel.size.x, sign_in.position.y - panel.end.y)
			var inner: Rect2 = band.grow(-MessageToast.BAND_GAP).grow(0.01)
			var others: Dictionary = {
				"the panel": panel,
				"the message": _rect(screen.state_message_label()),
				"the second line": _rect(screen.state_sub_label()),
				"Sign in": sign_in,
			}
			for words: String in ["Not signed in", "No connection"]:
				screen.show_message(words)
				var toast: MessageToast = screen.toast()
				assert_true(toast != null and toast.message() == words, "%s: the toast \"%s\"" % [tag, words])
				if toast == null:
					continue
				var path: Array[Array] = _toast_path(toast, screen.toast_tween())
				assert_true(path.size() >= 60, "%s %s: sampled from start to end (%d)" % [tag, words, path.size()])
				var bad: String = ""
				for sample: Array in path:
					var drawn: Rect2 = sample[1] as Rect2
					if not inner.encloses(drawn):
						bad = "%s outside the band less 16 (%s)" % [drawn, inner]
					for other: String in others:
						if drawn.intersects(others[other] as Rect2, true):
							bad = "%s touches %s (%s)" % [drawn, other, others[other]]
					if bad != "":
						break
				assert_eq(bad, "", "%s %s: in the band, 16 px from the panel and Sign in, all its life" % [tag, words])
				var first: Rect2 = path.front()[1] as Rect2
				var last: Rect2 = path.back()[1] as Rect2
				assert_true(absf(first.get_center().x - band.get_center().x) <= 1.0, "%s %s: centred on the column (%s in %s)" % [tag, words, first, band])
				assert_true(absf(first.get_center().y - band.get_center().y) <= 1.0, "%s %s: centred in the band (%s in %s)" % [tag, words, first, band])
				var rise: float = first.position.y - last.position.y
				assert_true(rise > 0.0 and rise <= MessageToast.BAND_RISE_PX + 0.01, "%s %s: a small rise (%.1f)" % [tag, words, rise])
			screen.back_button().pressed.emit()
			await _frames(2)
	await _stop()
	return true


## Reduce Motion: it does not move. Two quick messages: one toast, the newer. A state
## without Sign in (the list): no band, the centre and 200 px at 1920 as before.
func test_the_ranking_toast_under_reduce_motion_one_at_a_time_and_at_the_centre_without_sign_in() -> bool:
	await _start(_stub())
	var screen: RankingScreen = await _open_at(Vector2i(1080, 1920), Vector2(120.0, 60.0))
	assert_true(screen.toast_band().has_area(), "Signed out: a band")
	screen.reduce_motion = true
	screen.show_message("Not signed in")
	var still: Array[Array] = _toast_path(screen.toast(), screen.toast_tween())
	var moved: bool = false
	for sample: Array in still:
		moved = moved or not (sample[0] as Rect2).position.is_equal_approx((still[0][0] as Rect2).position)
	assert_true(still.size() >= 60 and not moved, "Reduce Motion: the toast does not move")
	screen.reduce_motion = false
	screen.show_message("Not signed in")
	screen.show_message("No connection")
	var toasts: Array[Node] = screen.toast_layer().find_children("*", "MessageToast", true, false)
	assert_eq(toasts.size(), 1, "two quick messages: one toast")
	assert_true(toasts.size() == 1 and (toasts[0] as MessageToast).message() == "No connection", "the newer one")
	await _frames(2)
	assert_eq(screen.toast_layer().find_children("*", "MessageToast", true, false).size(), 1, "still one a frame later")
	_toast_path(screen.toast(), screen.toast_tween())
	screen.back_button().pressed.emit()
	await _frames(2)
	await _stop()
	await _start(_stub(), true)
	var listing: RankingScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	assert_eq(listing.state(), RankingModel.STATE_LIST, "opted in: the list")
	assert_true(not listing.toast_band().has_area(), "no Sign in: no band")
	listing.show_message("No connection")
	var toast: MessageToast = listing.toast()
	var layer: Control = listing.toast_layer()
	var start: Vector2 = ((layer.size - toast.size) * 0.5).floor()
	var path: Array[Array] = _toast_path(toast, listing.toast_tween())
	var origin: Vector2 = layer.get_global_rect().position
	assert_true(((path.front()[0] as Rect2).position - origin).is_equal_approx(start), "no band: it starts at the centre (%s, %s)" % [(path.front()[0] as Rect2).position - origin, start])
	assert_true(absf((path.back()[0] as Rect2).position.y - origin.y - (start.y - BookToast.RISE_PX * layer.size.y / 1920.0)) <= 0.5, "and ends 200 px higher at 1920")
	listing.back_button().pressed.emit()
	await _frames(2)
	await _stop()
	return true


## Item 2: `play` without a band is unchanged for the Aquarium, the menu and Skins: the
## centre of the layer, rising 200 px at 1920 (250 at 2400); Reduce Motion no rise.
func test_the_message_toast_without_a_band_keeps_the_centre_and_the_200_px() -> bool:
	for height: float in [1920.0, 2400.0]:
		for reduce: bool in [false, true]:
			var layer: Control = Control.new()
			layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tree().root.add_child(layer)
			layer.position = Vector2.ZERO
			layer.size = Vector2(1080.0, height)
			var toast: MessageToast = MessageToast.new()
			toast.setup("Tank is full")
			var tween: Tween = toast.play(layer, reduce)
			var start: Vector2 = ((layer.size - toast.size) * 0.5).floor()
			var path: Array[Array] = _toast_path(toast, tween)
			var first: Vector2 = (path.front()[0] as Rect2).position - layer.global_position
			var last: Vector2 = (path.back()[0] as Rect2).position - layer.global_position
			var rise: float = 0.0 if reduce else BookToast.RISE_PX * height / 1920.0
			var tag: String = "%d%s" % [int(height), " Reduce Motion" if reduce else ""]
			assert_true(first.is_equal_approx(start), "%s: starts at the centre (%s, %s)" % [tag, first, start])
			assert_true(absf(last.y - (start.y - rise)) <= 0.5 and is_equal_approx(last.x, start.x), "%s: ends %d px higher (%s)" % [tag, int(rise), last])
			if is_instance_valid(toast):
				toast.free()
			layer.free()
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
