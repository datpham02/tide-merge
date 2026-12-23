extends TestCase
## M4 leaderboard screens (m4-design.md 4.4, 5.3, 5.4, 13.2 items 6 and 11;
## AC-47 to AC-50, AC-54, AC-55; SOU-181): the round cup button on the menu
## (136 px, right of the best score, centred on it, a 9-digit best never meets
## it, it enters with the best score), shown only with an available service and
## the switch on; the tap through the menu (the debug "Test leaderboard" panel,
## the "Not signed in" and "No connection" toasts); the Settings switch and the
## developer Leaderboard mode; no prompt anywhere else. At 1080 × 1920, 2400 and
## 2640. Every save is a per-process test file.

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const PANEL_SCENE: String = "res://scenes/ui/leaderboard/test_leaderboard_panel.tscn"
const PHONE_SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]

var _progress_path: String = TestCase.unique_user_path("test_leaderboard_ui_progress.cfg")
var _settings_path: String = TestCase.unique_user_path("test_leaderboard_ui_settings.cfg")
var _ui: UiRoot = null
var _original_size: Vector2i = Vector2i.ZERO


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_settings_path))


func _saved() -> ProgressStore:
	return ProgressStore.load_from(Balance.load_default(), _progress_path)


func _stub(mode: LeaderboardServiceStub.Mode = LeaderboardServiceStub.Mode.SIGNED_IN) -> LeaderboardServiceStub:
	var stub: LeaderboardServiceStub = LeaderboardServiceStub.new()
	stub.set_mode(mode)
	LeaderboardService.set_shared(stub)
	return stub


## The UI root on a test progress (`stars` over the first levels) and a test settings file.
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
	await _frames(2)
	return _ui


func _stop() -> void:
	tree().root.size = _original_size
	var stub: LeaderboardServiceStub = LeaderboardService.shared() as LeaderboardServiceStub
	if stub != null and stub.panel() != null:
		stub.panel().close()
	if _ui != null:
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


# --- AC-48: the button ------------------------------------------------------------------

func test_the_button_is_136_px_right_of_the_best_score_and_a_nine_digit_best_never_meets_it() -> bool:
	await _start(_stub())
	var menu: MainMenuScreen = _ui.menu_screen
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		await _open_menu(999999999)
		var button: Button = menu.leaderboard_button()
		assert_true(button.is_visible_in_tree(), "%s: the button is shown" % tag)
		var rect: Rect2 = button.get_global_rect()
		var badge: Rect2 = (menu.get_node("Safe/Layout/BestCenter/BestPanel") as Control).get_global_rect()
		var screen: Rect2 = menu.get_viewport().get_visible_rect()
		# Home revamp part 0.2 (SOU-228): the button moved to the top bar's left, its art
		# 120 x 120 at cx - 500, S_top, in a 132 px touch area (TOUCH_MIN). It was 136 px
		# at x 884 to 1020, centred on the best score.
		assert_true(rect.size.is_equal_approx(Vector2(132.0, 132.0)), "%s: a 132 px touch area (%s)" % [tag, rect.size])
		assert_true(absf(rect.position.x - 40.0) < 0.5 and absf(rect.position.y - float(UiTokens.HOME_EDGE_TOP)) < 0.5, "%s: top left at cx - 500, S_top (%s)" % [tag, rect.position])
		assert_true(absf(badge.get_center().x - screen.size.x * 0.5) < 1.0, "%s: the best score stays centred" % tag)
		assert_eq(menu.best_text(), "999 999 999", "%s: the 9-digit best" % tag)
		assert_true(not badge.intersects(rect), "%s: a 9-digit best does not meet the button" % tag)
		assert_true(screen.encloses(rect), "%s: on screen" % tag)
		assert_true(rect.size.y >= float(UiTokens.TOUCH_MIN) - 0.5, "%s: a full thumb target" % tag)
	await _stop()
	return true


func test_the_button_enters_with_the_best_score_and_the_entry_and_locks_are_unchanged() -> bool:
	var stub: LeaderboardServiceStub = _stub()
	await _start(stub)
	var menu: MainMenuScreen = _ui.menu_screen
	assert_true(is_equal_approx(menu.entry_total_s(), 0.49), "the entry is still 0.49 s")
	# SOU-210 (m6 3.2): was 5, "Play and the row of four"; Skins joins the row.
	assert_eq(menu.buttons().size(), 6, "buttons(): Play and the row of five")
	assert_true(not menu.buttons().has(menu.leaderboard_button()), "the button is not in buttons()")
	assert_true(not menu.focus_order().has(menu.leaderboard_button()), "and not in the focus order (no focus test asks for it)")
	_ui.show_menu(1200, false)
	await _frames(1)
	# Home revamp part 0.2 (SOU-228): it enters with the top bar group, the logo block's
	# group (was with the best score).
	var badge_group: Control = menu.get_node("Safe/Layout/LogoHolder") as Control
	assert_true(is_equal_approx(menu.leaderboard_button().modulate.a, badge_group.modulate.a), "the button fades with the top bar")
	# A tap during the entry is lost, as for every menu button.
	assert_true(not _ui.menu_accepts_input(), "the menu is locked during the entry")
	menu.leaderboard_button().pressed.emit()
	await _frames(2)
	assert_eq(stub.starts + stub.sign_ins + stub.shows, 0, "a tap in the entry does nothing")
	for _frame: int in range(90):
		if _ui.menu_accepts_input():
			break
		await step_physics(1)
	await _frames(2)
	assert_true(is_equal_approx(menu.leaderboard_button().modulate.a, 1.0), "in place with the best score")
	await _stop()
	return true


func test_the_button_is_hidden_in_a_release_build_and_with_the_switch_off() -> bool:
	await _start(LeaderboardService.create(false, false))
	await _open_menu(500)
	assert_true(not _ui.menu_screen.leaderboard_button().visible, "release without the plugin: no button")
	assert_true(not _ui.settings_screen.leaderboard_toggle().visible, "and no switch for a leaderboard it does not have")
	assert_true(not _ui.settings_screen.dev_leaderboard_visible(), "and no developer mode")
	await _stop()
	var stub: LeaderboardServiceStub = _stub()
	await _start(stub, true)
	await _open_menu(500)
	var button: Button = _ui.menu_screen.leaderboard_button()
	assert_true(button.visible, "debug with the stub: shown")
	_ui.open_settings_from_menu()
	await _frames(2)
	var toggle: ToggleSwitch = _ui.settings_screen.leaderboard_toggle()
	assert_true(toggle.is_visible_in_tree() and toggle.button_pressed, "the Leaderboard switch is on")
	toggle.button_pressed = false
	await _frames(1)
	assert_true(not button.visible, "off: the button is hidden")
	assert_true(not SettingsStore.load_from(_settings_path).leaderboard_enabled, "saved in settings.cfg")
	var starts_before: int = stub.starts
	toggle.button_pressed = true
	await _frames(2)
	assert_true(button.visible, "on again: the button returns")
	assert_eq(stub.sign_ins, 0, "with opted_in true no prompt")
	assert_true(stub.starts >= starts_before, "the service starts silently")
	_ui.close_settings()
	await _stop()
	return true


# --- AC-49, AC-50: the tap -----------------------------------------------------------------

## Amended for m4 5.7 / 5.8 (SOU-199): the tap opens the Ranking screen and
## signs in nothing; the test panel is never opened.
func test_a_tap_opens_the_ranking_screen_and_signs_in_nothing() -> bool:
	var stub: LeaderboardServiceStub = _stub()
	await _start(stub, false, 4)
	await _open_menu(1200)
	_ui.menu_screen.leaderboard_button().pressed.emit()
	await _frames(3)
	assert_true(_ui.ranking_open(), "the Ranking screen opens")
	assert_true(not _saved().leaderboard_opted_in, "no opt-in from the tap")
	assert_eq(stub.starts + stub.sign_ins + stub.shows, 0, "no start, no sign-in, no system window")
	assert_true(stub.panel() == null, "the test panel is not opened")
	assert_true(not _ui.menu_accepts_input(), "the menu takes no input under it, so Back never leaves the app")
	tree().root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(3)
	assert_true(not _ui.ranking_open(), "Back closes it")
	assert_true(_ui.menu_accepts_input(), "the menu takes input again")
	assert_eq(_ui.menu_screen.last_message(), "", "no message")
	await _stop()
	return true


## Amended for m4 5.8.8 (SOU-199): the toasts come from the Ranking screen's Sign in.
func test_not_signed_in_and_no_connection_show_the_message_toast() -> bool:
	var stub: LeaderboardServiceStub = _stub(LeaderboardServiceStub.Mode.SIGNED_OUT)
	await _start(stub)
	await _open_menu(800)
	_ui.menu_screen.leaderboard_button().pressed.emit()
	await _frames(3)
	assert_eq(_ui.menu_screen.last_message(), "", "the cup tap shows no toast")
	_ui.ranking_screen.sign_in_button().pressed.emit()
	await _frames(6)
	assert_eq(_ui.ranking_screen.last_message(), "Not signed in", "declined: Not signed in")
	assert_true(_toasts().has("Not signed in"), "the one-line toast is on the Ranking screen")
	assert_true(not _saved().leaderboard_opted_in, "nothing saved")
	assert_true(_ui.menu_screen.leaderboard_button().visible, "the button stays")
	stub.set_mode(LeaderboardServiceStub.Mode.OFFLINE)
	_ui.ranking_screen.sign_in_button().pressed.emit()
	await _frames(2)
	assert_eq(_ui.ranking_screen.last_message(), "No connection", "offline: No connection")
	assert_true(_toasts().has("No connection"), "the toast shows it")
	assert_true(stub.panel() == null, "and nothing else")
	await _stop()
	return true


func _toasts() -> Array[String]:
	var out: Array[String] = []
	for node: Node in _ui.ranking_screen.find_children("*", "MessageToast", true, false):
		out.append((node as MessageToast).message())
	return out


# --- AC-47: no prompt anywhere else --------------------------------------------------------

func test_no_prompt_at_launch_game_over_or_settings() -> bool:
	var stub: LeaderboardServiceStub = _stub()
	await _start(stub)
	await _open_menu(2000)
	_ui.open_settings_from_menu()
	await _frames(2)
	_ui.close_settings()
	_ui.game_over_screen.show_result(2000, 2000, 6, true)
	await _frames(3)
	_ui.game_over_screen.close()
	assert_eq(stub.starts, 0, "not started before the first tap")
	assert_eq(stub.sign_ins, 0, "no sign-in")
	assert_eq(stub.submissions.size(), 0, "nothing submitted")
	assert_eq(_ui.menu_screen.last_message(), "", "no message")
	await _stop()
	return true


# --- Settings ---------------------------------------------------------------------------

func test_the_settings_switch_and_the_developer_leaderboard_mode() -> bool:
	var stub: LeaderboardServiceStub = _stub()
	await _start(stub)
	var settings: SettingsScreen = _ui.settings_screen
	_ui.open_settings_from_menu()
	await _frames(2)
	var toggle: ToggleSwitch = settings.leaderboard_toggle()
	assert_eq(toggle.text, "Leaderboard", "the switch reads Leaderboard")
	var haptics: Control = settings.get_node("%HapticsToggle") as Control
	assert_eq(toggle.get_index(), haptics.get_index() + 1, "under Haptics")
	# Phase 4 (phase4-screens.md 6.2, part 10; SOU-248): a settings_row 136 tall (was a global
	# height >= 96). Read as the row's own size: two frames in, the screen is still popping in.
	assert_true(absf(toggle.size.y - 136.0) <= 0.5, "a full row, 136 tall (%.1f)" % toggle.size.y)
	assert_true(settings.dev_leaderboard_visible(), "debug with the stub: the Leaderboard mode")
	var control: SegmentedControl = settings.leaderboard_mode_control()
	assert_eq(control.selected_id, "signed_in", "it shows the stub's mode")
	control.button_for("offline").button_pressed = true
	await _frames(1)
	assert_eq(stub.mode, LeaderboardServiceStub.Mode.OFFLINE, "the control sets the stub's mode")
	_ui.close_settings()
	await _stop()
	# A release build: no developer mode, and no test panel (the none service).
	var stub2: LeaderboardServiceStub = _stub()
	_remove_files()
	var screen: SettingsScreen = (load("res://scenes/ui/settings/settings.tscn") as PackedScene).instantiate() as SettingsScreen
	screen.debug_build = false
	screen.leaderboard_service_override = stub2
	tree().root.add_child(screen)
	screen.setup(SettingsStore.load_from(_settings_path))
	await _frames(2)
	assert_true(not screen.dev_leaderboard_visible(), "release: no developer Leaderboard mode")
	tree().root.remove_child(screen)
	screen.free()
	LeaderboardService.set_shared(null)
	return true


func test_the_toasts_and_the_settings_switch_are_on_screen_at_the_three_sizes() -> bool:
	var stub: LeaderboardServiceStub = _stub(LeaderboardServiceStub.Mode.SIGNED_OUT)
	await _start(stub)
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		await _open_menu(4500)
		var screen: Rect2 = _ui.menu_screen.get_viewport().get_visible_rect()
		# Amended for m4 5.8.8 (SOU-199): the toasts come from the Ranking screen's Sign in.
		_ui.menu_screen.leaderboard_button().pressed.emit()
		await _frames(3)
		for mode: LeaderboardServiceStub.Mode in [LeaderboardServiceStub.Mode.SIGNED_OUT, LeaderboardServiceStub.Mode.OFFLINE]:
			stub.set_mode(mode)
			_ui.ranking_screen.sign_in_button().pressed.emit()
			await _frames(6)
			var toasts: Array[Node] = _ui.ranking_screen.find_children("*", "MessageToast", true, false)
			assert_true(not toasts.is_empty(), "%s %s: a toast shows" % [tag, LeaderboardServiceStub.MODE_LABELS[mode]])
			for node: Node in toasts:
				var toast: MessageToast = node as MessageToast
				assert_true(screen.encloses(toast.get_global_rect()), "%s: the toast \"%s\" is on screen" % [tag, toast.message()])
				assert_true(toast.mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s: it ignores touches" % tag)
				toast.get_parent().remove_child(toast)
				toast.queue_free()
		_ui.close_ranking()
		_ui.open_settings_from_menu()
		await tree().create_timer(UiMotion.POP_TIME + 0.15).timeout
		await _frames(2)
		var toggle: Rect2 = _ui.settings_screen.leaderboard_toggle().get_global_rect()
		var scroll: Rect2 = (_ui.settings_screen.get_node("%Scroll") as Control).get_global_rect()
		assert_true(scroll.encloses(toggle), "%s: the Leaderboard switch is in view when Settings opens" % tag)
		assert_true(screen.encloses(toggle), "%s: and on screen" % tag)
		_ui.close_settings()
	await _stop()
	return true


# --- The debug panel at the three sizes ---------------------------------------------------

func test_the_test_leaderboard_panel_fits_at_the_three_sizes() -> bool:
	var original: Vector2i = tree().root.size
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		var panel: TestLeaderboardPanel = (load(PANEL_SCENE) as PackedScene).instantiate() as TestLeaderboardPanel
		panel.setup(123456789, 90)
		tree().root.add_child(panel)
		await _frames(3)
		var screen: Rect2 = panel.get_viewport().get_visible_rect()
		var root: Control = panel.get_node("Root") as Control
		assert_true(root.get_global_rect().encloses(screen) or root.get_global_rect().is_equal_approx(screen), "%s: it covers the screen" % tag)
		for path: String in ["Root/Center/TitleLabel", "Root/Center/Boards", "%CloseButton"]:
			var node: Control = panel.get_node(path) as Control
			assert_true(screen.encloses(node.get_global_rect()), "%s: %s on screen" % [tag, path])
		assert_eq(panel.best_text(), "123 456 789", "%s: the best score" % tag)
		assert_eq(panel.stars_text(), "90", "%s: the stars" % tag)
		assert_true(panel.close_button().get_global_rect().size.y >= 132.0, "%s: Close is a full button" % tag)
		var closed: Array[bool] = []
		panel.closed.connect(func() -> void: closed.append(true))
		panel.close_button().pressed.emit()
		assert_eq(closed.size(), 1, "%s: Close closes it" % tag)
		tree().root.remove_child(panel)
		panel.free()
	await _resize(original)
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
