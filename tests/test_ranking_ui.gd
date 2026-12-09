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

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const PHONE_SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]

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

func test_the_layout_at_the_three_sizes() -> bool:
	var stub: LeaderboardServiceStub = _stub()
	await _start(stub, true)
	var panel_heights: Array[float] = []
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		await _open_menu(1000)
		var screen: RankingScreen = await _open_ranking()
		await _frames(3)
		var view: Rect2 = screen.get_viewport().get_visible_rect()
		var h: float = view.size.y
		var stack: Array[Control] = [screen.title_label(), screen.caption_label(), screen.list_panel(), screen.own_slot()]
		for chip: String in LeaderboardService.WINDOWS:
			stack.append(screen.chip_button(chip))
		for board: String in LeaderboardService.BOARDS:
			stack.append(screen.tab_button(board))
		stack.append(screen.back_button())
		for control: Control in stack:
			assert_true(control.is_visible_in_tree(), "%s: %s drawn" % [tag, control.name])
			assert_true(view.encloses(_rect(control)), "%s: %s on screen (%s)" % [tag, control.name, _rect(control)])
		for chip: String in LeaderboardService.WINDOWS:
			var rect: Rect2 = _rect(screen.chip_button(chip))
			assert_true(rect.size.is_equal_approx(Vector2(304.0, 136.0)), "%s: chip %s is 304 x 136 (%s)" % [tag, chip, rect.size])
			assert_true(rect.position.y >= h * 0.7, "%s: chip %s in the lower 30%%" % [tag, chip])
		for board: String in LeaderboardService.BOARDS:
			var rect: Rect2 = _rect(screen.tab_button(board))
			assert_true(rect.size.is_equal_approx(Vector2(468.0, 136.0)), "%s: tab %s is 468 x 136 (%s)" % [tag, board, rect.size])
			assert_true(rect.position.y >= h * 0.7, "%s: tab %s in the lower 30%%" % [tag, board])
		var back: Rect2 = _rect(screen.back_button())
		assert_true(back.size.is_equal_approx(Vector2(952.0, 136.0)), "%s: Back is 952 x 136 (%s)" % [tag, back.size])
		assert_true(absf(back.end.y - (h - 56.0)) < 1.0, "%s: Back 56 px above the bottom edge" % tag)
		assert_true(_rect(screen.own_slot()).size.is_equal_approx(Vector2(952.0, 136.0)), "%s: the own row slot is 952 x 136" % tag)
		# No overlap, top to bottom.
		var order: Array[Control] = [screen.title_label(), screen.list_panel(), screen.own_slot(), screen.chip_button("all"), screen.tab_button("best"), screen.back_button()]
		for index: int in range(1, order.size()):
			assert_true(_rect(order[index - 1]).end.y <= _rect(order[index]).position.y + 0.5, "%s: %s above %s" % [tag, order[index - 1].name, order[index].name])
		assert_true(absf(_rect(screen.list_panel()).position.y - 220.0) < 1.0, "%s: the list panel starts at y 220" % tag)
		assert_true(absf(h - _rect(screen.own_slot()).position.y - (1920.0 - 1248.0)) < 1.0, "%s: the own row is anchored to the bottom (y %.0f)" % [tag, _rect(screen.own_slot()).position.y])
		panel_heights.append(_rect(screen.list_panel()).size.y)
		# Total stars: no chips, the list and the own row 160 px lower.
		var own_y: float = _rect(screen.own_slot()).position.y
		var tab_y: float = _rect(screen.tab_button("best")).position.y
		screen.tab_button("stars").pressed.emit()
		await _frames(3)
		assert_true(not screen.chips_row().visible, "%s: Total stars draws no chips" % tag)
		assert_true(absf(_rect(screen.own_slot()).position.y - own_y - 160.0) < 1.0, "%s: the own row slot sits 160 px lower" % tag)
		assert_true(absf(_rect(screen.tab_button("best")).position.y - tab_y) < 0.5, "%s: the tabs do not move" % tag)
		assert_true(absf(_rect(screen.back_button()).end.y - back.end.y) < 0.5, "%s: nor Back" % tag)
		screen.back_button().pressed.emit()
		await _frames(2)
	assert_true(absf(panel_heights[1] - panel_heights[0] - 480.0) < 1.0, "2400: the extra 480 px go to the list (%s)" % [panel_heights])
	assert_true(absf(panel_heights[2] - panel_heights[0] - 720.0) < 1.0, "2640: the extra 720 px go to the list")
	await _stop()
	# Signed out: no chips, tabs or own row; Sign in (184 px) directly above Back.
	await _start(_stub())
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d signed out" % [size.x, size.y]
		await _open_menu(1000)
		var screen: RankingScreen = await _open_ranking()
		await _frames(3)
		var view: Rect2 = screen.get_viewport().get_visible_rect()
		assert_true(not screen.chips_row().visible and not screen.tabs_row().visible and not screen.own_slot().visible, "%s: no chips, tabs or own row" % tag)
		var sign_in: Rect2 = _rect(screen.sign_in_button())
		assert_true(screen.sign_in_button().is_visible_in_tree() and absf(sign_in.size.y - 184.0) < 0.5, "%s: Sign in is 184 px tall" % tag)
		assert_true(absf(_rect(screen.back_button()).position.y - sign_in.end.y - 24.0) < 0.5, "%s: directly above Back" % tag)
		assert_true(view.encloses(sign_in) and _rect(screen.list_panel()).end.y <= sign_in.position.y, "%s: on screen, the panel above it" % tag)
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
		var rows: Array[RankingRow] = screen.list_rows()
		assert_eq(rows.size(), 20, "%s: rank_top_rows rows" % tag)
		for index: int in range(rows.size()):
			assert_eq(rows[index].rank, index + 1, "%s: rank order" % tag)
			assert_true(rows[index].mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s: a row is not a button" % tag)
			assert_eq(rows[index].has_medal(), index < 3, "%s: rank %d medal %s" % [tag, index + 1, index < 3])
			assert_true(absf(rows[index].size.y - 120.0) < 0.5, "%s: rows are 120 px" % tag)
		assert_eq(rows[0].medal().number_text(), "1", "%s: the number is on the medal" % tag)
		assert_true(RankingMedal.colour_for(1) != RankingMedal.colour_for(2) and RankingMedal.colour_for(2) != RankingMedal.colour_for(3), "gold, silver, bronze")
		assert_eq(rows[6].name_text(), "Player", "%s: an empty name reads Player" % tag)
		var long: Label = rows[8].name_label()
		var font: Font = long.get_theme_font("font")
		var full: float = font.get_string_size(long.text, HORIZONTAL_ALIGNMENT_LEFT, -1, long.get_theme_font_size("font_size")).x
		assert_true(long.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS and long.clip_text and full > long.size.x, "%s: the 40-character name ends with an ellipsis" % tag)
		var value: Label = rows[0].value_label()
		assert_eq(value.text, "999 999 999", "%s: the 9-digit value" % tag)
		var needed: float = value.get_theme_font("font").get_string_size(value.text, HORIZONTAL_ALIGNMENT_LEFT, -1, value.get_theme_font_size("font_size")).x
		assert_true(needed <= value.size.x + 0.5, "%s: fully visible (%.0f in %.0f)" % [tag, needed, value.size.x])
		assert_true(_rect(rows[0]).encloses(_rect(value)), "%s: inside its row" % tag)
		assert_true(value.get_theme_font_size("font_size") >= UiTokens.FONT_CAPTION, "%s: shrunk at most to FONT_CAPTION" % tag)
		assert_true(rows[1].get_theme_stylebox("panel").bg_color == UiTokens.CREAM_SHADE, "%s: even rows tinted" % tag)
		# The list scrolls and the last row can be reached.
		var list: ScrollContainer = screen.list()
		list.scroll_vertical = 100000
		await _frames(2)
		assert_true(list.scroll_vertical > 0, "%s: the list scrolls" % tag)
		assert_true(_rect(list).grow(0.5).encloses(_rect(rows[19])), "%s: the last row can be reached" % tag)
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
## rank-1 medal was cut off by the top of the list.
func test_each_medal_is_centred_on_its_row_and_inside_the_list_at_scroll_0() -> bool:
	var stub: LeaderboardServiceStub = _stub()
	await _start(stub, true)
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		await _open_menu(1000)
		var screen: RankingScreen = await _open_ranking()
		await _frames(3)
		var list: ScrollContainer = screen.list()
		list.scroll_vertical = 0
		await _frames(2)
		var rows: Array[RankingRow] = screen.list_rows()
		for index: int in range(3):
			var medal: Rect2 = _rect(rows[index].medal())
			var row: Rect2 = _rect(rows[index])
			assert_true(medal.size.y > 0.0, "%s: medal %d has a size" % [tag, index + 1])
			assert_true(absf(medal.get_center().y - row.get_center().y) < 0.5, "%s: medal %d centre y %.1f equals its row centre y %.1f" % [tag, index + 1, medal.get_center().y, row.get_center().y])
			assert_true(row.grow(0.5).encloses(medal), "%s: medal %d inside its row" % [tag, index + 1])
			assert_true(_rect(list).grow(0.5).encloses(medal), "%s: medal %d fully inside the list at scroll 0" % [tag, index + 1])
		screen.back_button().pressed.emit()
		await _frames(2)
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
	assert_true(own.outlined(), "a gold-outlined plate")
	assert_true(own.get_theme_stylebox("panel").bg_color == UiTokens.GOLD_LIGHT, "GOLD_LIGHT")
	screen.back_button().pressed.emit()
	await _frames(2)
	# The stub accepts 50 000: the player is rank 6 in the list, and pinned.
	stub.submit(LeaderboardService.BOARD_BEST, 50000)
	await _frames(2)
	_ui.leaderboard.ranking.clear_cache()
	screen = await _open_ranking()
	var rows: Array[RankingRow] = screen.list_rows()
	assert_true(rows.size() == 20 and rows[5].is_player and rows[5].outlined(), "the list row of the player has the gold outline")
	assert_eq(rows[5].value_text(), "50 000", "with the value")
	assert_true(not rows[4].outlined(), "other rows do not")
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
	assert_true(screen.list_rows()[0].star_visible(), "with the star icon")
	assert_eq(screen.list_rows()[0].value_text(), "90", "90 stars")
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
	assert_eq((screen.test_chip().get_node("Text") as Label).text, "Test data", "reads Test data")
	assert_true(_rect(screen.test_chip()).position.x > _rect(screen.title_label()).end.x, "right of the title")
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
		if file_name.ends_with(".gd"):
			scripts.append("res://scripts/ui/ranking".path_join(file_name))
	assert_true(scripts.size() >= 3, "the screen, the row and the medal")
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
	# The looks: the cream panel with the navy border, the gold plate tab.
	await _start(_stub(), true)
	await _open_menu(700)
	var screen: RankingScreen = await _open_ranking()
	var panel: StyleBoxFlat = screen.list_panel().get_theme_stylebox("panel") as StyleBoxFlat
	assert_true(panel.bg_color == UiTokens.CREAM and panel.border_color == UiTokens.NAVY, "the cream panel with the navy border")
	assert_eq(screen.tab_button("best").theme_type_variation, &"PrimaryButton", "the selected tab is the gold plate")
	assert_eq(screen.tab_button("stars").theme_type_variation, &"SecondaryButton", "the other a glass button")
	assert_eq(screen.chip_button("all").theme_type_variation, &"PrimaryButton", "the selected chip is the gold plate")
	await _stop()
	return true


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
		assert_eq(rows.size(), 20, "the list")
		await tree().create_timer(0.1).timeout
		if reduce:
			assert_true(rows[7].modulate.a >= rows[0].modulate.a - 0.05, "no stagger: the rows fade together")
		else:
			assert_true(rows[7].modulate.a < rows[0].modulate.a, "staggered: row 8 behind row 1 (%.2f < %.2f)" % [rows[7].modulate.a, rows[0].modulate.a])
		await tree().create_timer(0.5).timeout
		assert_true(is_equal_approx(rows[19].modulate.a, 1.0), "every row ends fully drawn")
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
		assert_eq(screen.chip_button("week").theme_type_variation, &"PrimaryButton", "%s: now the gold plate" % tag)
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
