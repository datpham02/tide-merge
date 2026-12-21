extends TestCase
## The reusable UI components of the redesign (SOU-111): ToggleSwitch and
## SegmentedControl (state, signal), the design tokens against the theme, the
## ModalPanel content slot, and the ScoreDisplay count-up.

const THEME_PATH: String = "res://assets/ui/theme.tres"
const TOGGLE_SCENE: String = "res://scenes/ui/components/toggle_switch.tscn"
const SEGMENTED_SCENE: String = "res://scenes/ui/components/segmented_control.tscn"
const MODAL_SCENE: String = "res://scenes/ui/components/modal_panel.tscn"
const SCORE_SCENE: String = "res://scenes/ui/components/score_display.tscn"

var _toggles: Array[bool] = []
var _picks: Array[String] = []


func _add(path: String) -> Node:
	var node: Node = (load(path) as PackedScene).instantiate()
	tree().root.add_child(node)
	return node


func _drop(node: Node) -> void:
	tree().root.remove_child(node)
	node.free()


## Colours compare with a tolerance: the theme stores rounded floats.
func _same(actual: Color, expected: Color, label: String) -> void:
	assert_true(actual.is_equal_approx(expected), label)


func _make_toggle() -> ToggleSwitch:
	var packed: PackedScene = load(TOGGLE_SCENE) as PackedScene
	var toggle: ToggleSwitch = packed.instantiate() as ToggleSwitch
	toggle.label_text = "Sound"
	tree().root.add_child(toggle)
	return toggle


func _make_segmented() -> SegmentedControl:
	var packed: PackedScene = load(SEGMENTED_SCENE) as PackedScene
	var control: SegmentedControl = packed.instantiate() as SegmentedControl
	control.option_ids = PackedStringArray(["motion", "buttons"])
	control.option_labels = PackedStringArray(["Motion", "Buttons"])
	tree().root.add_child(control)
	return control


## A segmented control with the four twist variants (the Settings selector).
func _make_variant_segmented() -> SegmentedControl:
	var packed: PackedScene = load(SEGMENTED_SCENE) as PackedScene
	var control: SegmentedControl = packed.instantiate() as SegmentedControl
	control.option_ids = PackedStringArray(SettingsStore.VARIANTS)
	control.option_labels = PackedStringArray(["None", "Tilt", "Tide", "Both"])
	tree().root.add_child(control)
	return control


func test_toggle_switch_state_and_signal() -> bool:
	var toggle: ToggleSwitch = _make_toggle()
	_toggles.clear()
	toggle.toggled.connect(func(on: bool) -> void: _toggles.append(on))
	assert_true(not toggle.button_pressed, "starts off")
	assert_eq(toggle.text, "Sound: Off", "off text")
	toggle.button_pressed = true
	assert_true(toggle.button_pressed, "a touch turns it on")
	assert_eq(toggle.text, "Sound: On", "on text")
	toggle.button_pressed = false
	assert_eq(_toggles, [true, false], "toggled fires for each change")
	toggle.set_value(true)
	assert_true(toggle.button_pressed, "set_value turns it on")
	assert_eq(_toggles, [true, false], "set_value does not fire toggled")
	assert_eq(toggle.text, "Sound: On", "set_value updates the text")
	_drop(toggle)
	return true


func test_segmented_control_selects_one_and_signals() -> bool:
	var control: SegmentedControl = _make_segmented()
	_picks.clear()
	control.selection_changed.connect(func(id: String) -> void: _picks.append(id))
	assert_eq(control.buttons().size(), 2, "one button per option")
	assert_eq(control.button_for("buttons").text, "Buttons", "label")
	control.select("motion")
	assert_eq(control.selected_id, "motion", "select sets the id")
	assert_true(control.button_for("motion").button_pressed, "select shows it pressed")
	assert_eq(_picks.size(), 0, "select does not fire the signal")
	control.button_for("buttons").button_pressed = true
	assert_eq(control.selected_id, "buttons", "a touch changes the selection")
	assert_true(not control.button_for("motion").button_pressed, "only one is selected")
	assert_eq(_picks, ["buttons"], "selection_changed fires once with the id")
	# Phase 4 (phase4-screens.md 6.2, part 10; SOU-248): the selected chip is on tab_plate_on.
	assert_eq(control.plate_of("buttons").resource_path, "res://assets/ui/art/phase2/tab_plate_on.png", "the selected chip's plate is tab_plate_on")
	assert_eq(control.plate_of("motion").resource_path, "res://assets/ui/art/phase2/tab_plate.png", "the other chip's plate is tab_plate")
	_drop(control)
	return true


func test_segmented_control_round_trips_through_the_settings_store() -> bool:
	var path: String = unique_user_path("test_ui_components_store.cfg")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var store: SettingsStore = SettingsStore.load_from(path)
	# The variant is the store's remaining choice (Board 2026-12-06: no tilt control).
	var control: SegmentedControl = _make_variant_segmented()
	control.selection_changed.connect(func(id: String) -> void:
		store.set_variant(id)
		store.save())
	control.select(store.variant)
	assert_eq(control.selected_id, SettingsStore.VARIANT_NONE, "shows the stored default")
	control.button_for(SettingsStore.VARIANT_TIDE).button_pressed = true
	assert_eq(SettingsStore.load_from(path).variant, SettingsStore.VARIANT_TIDE, "the choice is saved")
	var again: SegmentedControl = _make_variant_segmented()
	again.select(SettingsStore.load_from(path).variant)
	assert_eq(again.selected_id, SettingsStore.VARIANT_TIDE, "a new control shows the saved choice")
	_drop(control)
	_drop(again)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true


func test_theme_matches_the_design_tokens() -> bool:
	var theme: Theme = load(THEME_PATH) as Theme
	assert_not_null(theme, "theme loads")
	assert_eq(theme.get_font_size("font_size", "Label"), UiTokens.FONT_BODY, "body size")
	assert_eq(theme.get_font_size("font_size", "CaptionLabel"), UiTokens.FONT_CAPTION, "caption size")
	assert_eq(theme.get_font_size("font_size", "TitleLabel"), UiTokens.FONT_TITLE, "title size")
	assert_eq(theme.get_font_size("font_size", "HeroLabel"), UiTokens.FONT_DISPLAY, "display size")
	_same(theme.get_color("font_color", "Label"), UiTokens.NAVY, "text colour")
	_same(theme.get_color("font_outline_color", "HeroLabel"), UiTokens.SCORE_OUTLINE, "score outline colour")
	assert_eq(theme.get_constant("outline_size", "HeroLabel"), UiTokens.OUTLINE_SCORE, "score outline size")
	var secondary: StyleBoxFlat = theme.get_stylebox("normal", "Button") as StyleBoxFlat
	_same(secondary.bg_color, UiTokens.CREAM, "secondary button fill")
	_same(secondary.border_color, UiTokens.NAVY, "button outline")
	assert_eq(secondary.border_width_left, UiTokens.BORDER, "button border width")
	assert_eq(secondary.corner_radius_top_left, UiTokens.RADIUS_M, "button radius")
	var primary: StyleBoxFlat = theme.get_stylebox("normal", "PrimaryButton") as StyleBoxFlat
	_same(primary.bg_color, UiTokens.GOLD, "primary button fill")
	var icon: StyleBoxFlat = theme.get_stylebox("normal", "IconButton") as StyleBoxFlat
	_same(icon.bg_color, UiTokens.BLUE_BUTTON, "icon button fill")
	assert_eq(icon.corner_radius_top_left, UiTokens.RADIUS_S, "icon button radius")
	var card: StyleBoxFlat = theme.get_stylebox("panel", "PanelContainer") as StyleBoxFlat
	_same(card.bg_color, UiTokens.CREAM, "panel fill")
	assert_eq(card.corner_radius_top_left, UiTokens.RADIUS_L, "panel radius")
	# Phase 4 (phase4-screens.md part 10; SOU-248): the segment row reads the plate instead of
	# the theme's `SegmentButton` fill: a selected chip is drawn on the gold `tab_plate_on`.
	var control: SegmentedControl = _make_segmented()
	control.select("motion")
	var pressed: StyleBoxTexture = control.button_for("motion").get_theme_stylebox("pressed") as StyleBoxTexture
	assert_true(pressed != null and pressed.texture.resource_path == "res://assets/ui/art/phase2/tab_plate_on.png", "selected segment plate")
	_drop(control)
	return true


func test_modal_panel_has_a_banner_and_a_content_slot() -> bool:
	var modal: ModalPanel = _add(MODAL_SCENE) as ModalPanel
	modal.title = "Paused"
	assert_eq(modal.get_node("Banner").get("title"), "Paused", "the banner shows the title")
	# Phase 4 (SOU-245, phase4-screens.md 1.1, part 10): the banner is a picture with a Label.
	assert_eq(modal.banner().title_label().text, "Paused", "the banner's label reads the title")
	assert_true(modal.banner().art() != null, "on its picture")
	var body: VBoxContainer = modal.body()
	assert_not_null(body, "the content slot exists")
	var label: Label = Label.new()
	body.add_child(label)
	assert_eq(label.get_parent(), body, "content goes in the card")
	_drop(modal)
	return true


func test_score_display_counts_up_and_keeps_the_final_text() -> bool:
	var score: ScoreDisplay = _add(SCORE_SCENE) as ScoreDisplay
	score.count_to(48210, 0.0)
	assert_eq(score.text, "48 210", "no duration shows the value at once")
	score.count_to(1200, 0.5)
	assert_eq(score.final_text(), "1 200", "the final text is known while counting")
	assert_eq(score.text, "0", "the count starts at 0")
	score.show_score(7)
	assert_eq(score.text, "7", "show_score stops a count and shows the value")
	_drop(score)
	return true
