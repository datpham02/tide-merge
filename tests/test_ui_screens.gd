extends TestCase
## The M1 screens (SOU-111): HUD, Pause, Game Over and Settings open and close
## through `GameEvents`, every button is big enough for a thumb, the buttons
## call the core's request methods, and there is no ad UI.

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const MAIN_SCENE: String = "res://scenes/main/main.tscn"
## 48 dp on a phone up to 2.75 px per dp at the 1080 px base width.
const MIN_BUTTON_PX: float = 132.0
## Per-run test file (SOU-168): every checkout shares one `user://` folder.
var SETTINGS_PATH: String = unique_user_path("test_ui_screens_settings.cfg")

var _requests: Array[String] = []


func _make_ui() -> UiRoot:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))
	var packed: PackedScene = load(UI_SCENE) as PackedScene
	var ui: UiRoot = packed.instantiate() as UiRoot
	ui.setup(SettingsStore.load_from(SETTINGS_PATH), null)
	tree().root.add_child(ui)
	return ui


func _drop(ui: UiRoot) -> void:
	tree().root.remove_child(ui)
	ui.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))


func _record(request: String) -> void:
	_requests.append(request)


func _watch_requests() -> void:
	_requests.clear()
	GameEvents.pause_requested.connect(_record.bind("pause"))
	GameEvents.resume_requested.connect(_record.bind("resume"))
	GameEvents.restart_requested.connect(_record.bind("restart"))
	GameEvents.recalibrate_requested.connect(_record.bind("recalibrate"))


func _unwatch_requests() -> void:
	for signal_name: String in ["pause_requested", "resume_requested", "restart_requested", "recalibrate_requested"]:
		for connection: Dictionary in GameEvents.get_signal_connection_list(signal_name):
			var callable: Callable = connection["callable"]
			if callable.get_object() == self:
				GameEvents.disconnect(signal_name, callable)


func _all_buttons(node: Node, found: Array[Button]) -> void:
	if node is Button:
		found.append(node as Button)
	for child: Node in node.get_children():
		_all_buttons(child, found)


func test_main_scene_has_the_new_ui_and_hides_the_placeholder_hud() -> bool:
	var packed: PackedScene = load(MAIN_SCENE) as PackedScene
	var root: Node = packed.instantiate()
	# main.gd hides the placeholder in _ready (not a scene override, which the
	# Android export dropped), so the scene must enter the tree first.
	tree().root.add_child(root)
	var ui: Node = root.get_node_or_null("Ui")
	var game: Node = root.get_node_or_null("Game")
	assert_not_null(ui, "Ui child exists")
	assert_not_null(game, "Game child exists")
	if ui != null and game != null:
		assert_true(ui.get_index() < game.get_index(), "Ui is ready before the game emits its first signals")
		assert_true(ui is UiRoot, "Ui is a UiRoot")
		var placeholder: CanvasLayer = game.get_node("HUD") as CanvasLayer
		assert_true(not placeholder.visible, "the placeholder HUD is hidden")
	await step_physics(2)
	tree().root.remove_child(root)
	root.free()
	return true


func test_hud_follows_the_game_events() -> bool:
	var ui: UiRoot = _make_ui()
	_watch_requests()
	GameEvents.score_changed.emit(12480, 15200)
	assert_eq(ui.hud.score_text(), "12 480", "score text")
	assert_eq(ui.hud.best_text(), "Best 15 200", "best text")
	GameEvents.next_changed.emit(3)
	assert_eq(ui.hud.next_size(), 3, "next preview shows size 3")
	GameEvents.next_changed.emit(1)
	assert_eq(ui.hud.next_size(), 1, "next preview changes")
	ui.hud.pause_button().pressed.emit()
	assert_eq(_requests, ["pause"], "the pause button requests pause")
	_unwatch_requests()
	_drop(ui)
	return true


func test_tilt_buttons_show_only_in_buttons_mode() -> bool:
	# SOU-162 round 6: the on-screen tilt buttons are gone in every mode.
	var ui: UiRoot = _make_ui()
	GameEvents.game_started.emit(SettingsStore.VARIANT_NONE, SettingsStore.TILT_BUTTONS)
	assert_true(not ui.hud.tilt_buttons_visible(), "no tilt buttons without the Tilt variant")
	GameEvents.game_started.emit(SettingsStore.VARIANT_TILT, SettingsStore.TILT_BUTTONS)
	assert_true(not ui.hud.tilt_buttons_visible(), "no tilt buttons in the Tilt variant with Buttons")
	GameEvents.game_started.emit(SettingsStore.VARIANT_BOTH, SettingsStore.TILT_MOTION)
	assert_true(not ui.hud.tilt_buttons_visible(), "no tilt buttons with Motion control")
	_drop(ui)
	return true


func test_pause_opens_and_closes_and_recalibrate_follows_the_variant() -> bool:
	var ui: UiRoot = _make_ui()
	_watch_requests()
	GameEvents.game_started.emit(SettingsStore.VARIANT_NONE, SettingsStore.TILT_BUTTONS)
	GameEvents.pause_state_changed.emit(true)
	assert_true(ui.pause_screen.is_open(), "pause opens")
	assert_true(not ui.pause_screen.recalibrate_visible(), "no Recalibrate without the Tilt variant")
	GameEvents.pause_state_changed.emit(false)
	assert_true(not ui.pause_screen.is_open(), "pause closes")
	GameEvents.game_started.emit(SettingsStore.VARIANT_TILT, SettingsStore.TILT_BUTTONS)
	assert_true(not ui.pause_screen.recalibrate_visible(), "no Recalibrate in Buttons mode")
	GameEvents.game_started.emit(SettingsStore.VARIANT_TILT, SettingsStore.TILT_MOTION)
	assert_true(ui.pause_screen.recalibrate_visible(), "Recalibrate in the Tilt variant with Motion")
	GameEvents.pause_state_changed.emit(true)
	var names: Array[String] = []
	for button: Button in ui.pause_screen.buttons():
		names.append(button.text)
	assert_eq(names, ["Resume", "Restart", "Settings", "Recalibrate tilt"], "pause buttons in order")
	var buttons: Array[Button] = ui.pause_screen.buttons()
	buttons[0].pressed.emit()
	buttons[1].pressed.emit()
	buttons[3].pressed.emit()
	assert_eq(_requests, ["resume", "restart", "recalibrate"], "pause buttons call the request methods")
	_unwatch_requests()
	_drop(ui)
	return true


func test_settings_opens_from_pause_and_returns_to_pause() -> bool:
	var ui: UiRoot = _make_ui()
	GameEvents.pause_state_changed.emit(true)
	ui.pause_screen.buttons()[2].pressed.emit()
	assert_true(ui.settings_screen.is_open(), "settings open")
	assert_true(not ui.pause_screen.is_open(), "pause is hidden behind settings")
	ui.settings_screen.back_pressed.emit()
	assert_true(not ui.settings_screen.is_open(), "settings close")
	assert_true(ui.pause_screen.is_open(), "back returns to pause")
	GameEvents.pause_state_changed.emit(false)
	assert_true(not ui.overlay_open(), "resume closes everything")
	_drop(ui)
	return true


func test_game_over_shows_the_result_and_play_again_restarts() -> bool:
	var ui: UiRoot = _make_ui()
	_watch_requests()
	GameEvents.game_over.emit(48210, 48210, 9, true)
	assert_true(ui.game_over_screen.is_open(), "game over opens")
	assert_eq(ui.game_over_screen.score_text(), "48 210", "final score")
	assert_eq(ui.game_over_screen.best_text(), "Best 48 210", "best score")
	assert_true(ui.game_over_screen.new_best_visible(), "new best badge")
	assert_eq(ui.game_over_screen.creature_name_text(), "Shark", "largest creature name")
	# Phase 4 (SOU-245, phase4-screens.md 2.1, part 10): the creature has no bubble.
	var shark: PieceVisual = ui.game_over_screen.creature_view().visual()
	assert_true(shark != null and not (shark.get_node("Squash/BubbleBack") as CanvasItem).visible and not (shark.get_node("Squash/BubbleFront") as CanvasItem).visible, "BubbleBack and BubbleFront hidden on the creature")
	ui.game_over_screen.play_again_button().pressed.emit()
	assert_eq(_requests, ["restart"], "Play again requests a restart")
	GameEvents.game_started.emit(SettingsStore.VARIANT_NONE, SettingsStore.TILT_BUTTONS)
	assert_true(not ui.game_over_screen.is_open(), "a new game closes game over")
	GameEvents.game_over.emit(100, 500, 2, false)
	assert_true(not ui.game_over_screen.new_best_visible(), "no badge when the best stands")
	assert_true(not ui.game_over_screen.new_best_pill().visible and ui.game_over_screen.new_best_pill().get_parent() != null, "the pill's slot is empty (kept, nothing drawn)")
	assert_eq(ui.game_over_screen.creature_name_text(), "Shrimp", "largest creature changes")
	_unwatch_requests()
	_drop(ui)
	return true


func test_every_button_is_big_enough_and_no_ad_ui_exists() -> bool:
	var ui: UiRoot = _make_ui()
	var buttons: Array[Button] = []
	_all_buttons(ui, buttons)
	assert_true(buttons.size() >= 20, "found the buttons of all four screens")
	for button: Button in buttons:
		var minimum: Vector2 = button.get_combined_minimum_size()
		assert_true(minimum.y >= MIN_BUTTON_PX, "%s is at least 48 dp tall (%s)" % [button.name, minimum.y])
		if button.text == "":
			assert_true(minimum.x >= MIN_BUTTON_PX, "icon button %s is at least 48 dp wide (%s)" % [button.name, minimum.x])
		# M4 (m4-design.md 6.2 replaces M2 AC-51): the only ad buttons are the
		# Watch buttons, hidden until an offer is possible (the stub starts Unavailable).
		if button is WatchButton:
			assert_true(not button.visible, "%s is hidden with no ad" % button.name)
			continue
		var lowered: String = button.text.to_lower()
		assert_true(not lowered.contains("watch") and not lowered.begins_with("ad ") and lowered != "ad",
			"%s is not an ad button" % button.name)
	_drop(ui)
	return true
