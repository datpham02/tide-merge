class_name SettingsScreen
extends UiScreen
## Settings (m1-design.md section 10): Audio (Sound, Music), Controls (Haptics,
## Reset best score with a confirm step) and the M1 developer section (Twist
## variant segmented control, Export playtest log, Show physics debug). Reads
## and writes a `SettingsStore` (the shared one in the game) and saves after
## every change. Reset best score and Export log are requests: the core has no
## `GameEvents` request for them, so `UiRoot` forwards them. Back returns to
## the screen that opened it (Pause or Home). The content scrolls when it is taller than
## the panel, also under a finger that starts on a card or a button (`DragScroll`,
## SOU-219).
##
## Phase 4 (phase4-screens.md part 6; SOU-248): a full screen over Home's water
## (`DeepBackdrop`; no dim, no `OceanBackground`). The `title_ribbon` "Settings" in a
## 560 x 120 box at (cx - 500, S_top); the `panel_cream` panel 952 wide from S_top + 144
## to S_bot - 160 with a 48 px inset (inner 856) holding the scroll; Back `button_back`
## 952 x 136 on S_bot (the word only). Sections are `settings_section` plates 856 wide,
## 24 apart, with a 24 px inset: a header (icon 56 + name 48) and rows 16 apart. Toggle
## rows are `ToggleSwitch`es on `settings_row` (808, or 396 two-up); action rows are
## `button_back` plates (icon 56 + label 44 shrinking to 30); a confirm swaps its row for
## a line and Cancel + the gold action (396 each); the segmented choices are `tab_plate`
## chips. The Developer section is on `card_plate_locked` (a tool, not a setting).
## Board, SOU-248 render review: a release panel is as tall as its sections (no empty
## cream on a tall screen) and the title, panel and Back sit as one centred group; the
## confirm's Cancel and action words are the row label size (44 shrinking to 30).
##
## Release builds (6.2, C22): no node of the Developer section is in the screen (it was
## shown before this Task: the m1 10 / m3 6.3 defect). The section is built and then
## kept out of the tree, so its buttons still exist for the calls that reach them and
## each still checks `debug_build` and does nothing. The status line stays in the section
## that owns it: "Best score reset." under Reset best score in Controls, the developer
## messages at the end of the Developer section.
##
## No "Tilt control" (Board 2026-12-06): Tilt is phone motion only.
##
## M2 developer buttons (m2-design.md 10.3, SOU-151), in debug builds only:
## "Reset progress" (with its own confirm) calls `Economy.reset_progress` and
## "Grant 500 coins" calls `Economy.grant_coins(500)`. A release build hides
## them and they do nothing. "Reset best score" never touches the progress.
##
## M3 (m3-design.md 6.3, 7.9): the Twist variant selector is in debug builds
## only and sets the endless game's variant; a release build hides it (the
## endless game is then always None). Two more developer buttons in debug
## builds: "Unlock all levels" and "Clear level progress" (with its own
## confirm); both save the progress at once.
##
## M4 (m4-design.md 6.9, 6.11, 8.1, AC-44; SOU-180): a Privacy card with
## "Privacy policy" (only while `data/ad_config.json` has a URL; opens the system
## browser) and "Privacy options" (only while the consent SDK asks for it;
## reopens the consent form); the card is hidden when both are. Two developer
## controls, debug builds with the debug ad stub only: the test "Ad mode" and
## "Reset ad counters" (`[ads]`, saved at once).
##
## M4-B2 (SOU-265), debug builds only: one line "Ad service: ..." with the
## service in use and, for AdMob, each placement's state (loading, ready,
## failed with its code), kept current from `availability_changed`; and on an
## Android debug build with the AdMob plugin the switch "Google test ads"
## (the default) / "Simulated" (`AdService.use_simulated`).
##
## M4 leaderboard (m4-design.md 5.3, 8.1, 13.2 item 11; SOU-181): a
## **Leaderboard** switch under Haptics (default on, saved as
## `leaderboard_enabled` in `settings.cfg`), drawn only when this build has a
## leaderboard (`LeaderboardService.is_available()`); and the developer control
## "Leaderboard mode" (Signed in, Signed out, Offline, Error) in debug builds
## with the leaderboard stub only.
##
## M6 (m6-design.md 8.2, row M6-11; SOU-213): three skin developer buttons in
## debug builds only, under the level buttons: "Own all skins"
## (`Skins.own_all`), "Reset skins" (`Skins.reset`, `[skins]` only) and "Unlock
## all earned skins" (`Skins.unlock_all_earned`). Each saves the progress once,
## shows a status line like the other developer buttons, emits `skins_changed`
## and refreshes the menu's Skins dot. A release build hides them and they do
## nothing.

signal back_pressed
signal reset_best_requested
signal export_log_requested
## A developer button changed the progress (coins, power-ups or the book).
signal progress_changed
## A developer button changed the level progress (unlocks, stars, attempts).
signal levels_changed
## A developer button changed the `[skins]` section (owned, earned, equipped, seen).
signal skins_changed

## The developer ad switch (SOU-265): the ids of its two chips.
const AD_SOURCE_ADMOB: String = "admob"
const AD_SOURCE_SIMULATED: String = "simulated"
## Coins the developer "Grant" button adds (10.3).
const DEV_GRANT_COINS: int = 500

const TOGGLE_SCENE: String = "res://scenes/ui/components/toggle_switch.tscn"
const SEGMENTED_SCENE: String = "res://scenes/ui/components/segmented_control.tscn"
const LEADERBOARD_ICON: String = "res://assets/ui/art/m4/leaderboard_cup.png"
## The developer Leaderboard mode in two rows of three (`LeaderboardServiceStub.MODE_IDS`):
## the account modes, then Error and the Ranking screen's Empty and Slow (m4 5.8.7).
const LEADERBOARD_MODE_ROWS: Array[Array] = [["signed_in", "signed_out", "offline"], ["error", "empty", "slow"]]
const LEADERBOARD_MODE_LABELS: Array[Array] = [["In", "Out", "Offline"], ["Error", "Empty", "Slow"]]

const SECTION_ART: Texture2D = preload("res://assets/ui/art/phase4/settings_section.png")
const DEV_SECTION_ART: Texture2D = preload("res://assets/ui/art/phase2/card_plate_locked.png")
const AUDIO_ICON: Texture2D = preload("res://assets/ui/art/phase4/icon_audio.png")
const CONTROLS_ICON: Texture2D = preload("res://assets/ui/art/phase4/icon_controls.png")
const PRIVACY_ICON: Texture2D = preload("res://assets/ui/art/phase4/icon_privacy.png")
const DEVELOPER_ICON: Texture2D = preload("res://assets/ui/art/phase4/icon_developer.png")
const SOUND_ON: Texture2D = preload("res://assets/icons/sound_on.svg")
const SOUND_OFF: Texture2D = preload("res://assets/icons/sound_off.svg")
const MUSIC_ON: Texture2D = preload("res://assets/icons/music_on.svg")
const MUSIC_OFF: Texture2D = preload("res://assets/icons/music_off.svg")
const HAPTICS_ON: Texture2D = preload("res://assets/icons/haptics_on.svg")
const HAPTICS_OFF: Texture2D = preload("res://assets/icons/haptics_off.svg")
const TROPHY_ICON: Texture2D = preload("res://assets/ui/art/trophy.svg")
const BACK_ART: Texture2D = preload("res://assets/ui/art/phase2/button_back.png")
const BACK_PRESSED_ART: Texture2D = preload("res://assets/ui/art/phase2/button_back_pressed.png")
const PLAY_ART: Texture2D = preload("res://assets/ui/art/home/home_play.png")
const PLAY_PRESSED_ART: Texture2D = preload("res://assets/ui/art/home/home_play_pressed.png")
## The gold action of a confirm (396 x 136): the whole `home_play` plate scaled to 136
## (its caps are taller than the row), the label centred above its lip.
const CONFIRM_GOLD_CONTENT: Vector4 = Vector4(24.0, 0.0, 24.0, 14.0)
const ROW_FULL: float = 808.0
const ROW_HALF: float = 396.0

## True in a debug build (the editor, a debug export). Read in `_ready`; tests
## set it before adding the screen to stand for a release build.
var debug_build: bool = OS.is_debug_build()

var _store: SettingsStore
var _loading: bool = false
var _economy: Economy = null
## Null: `AdService.shared()` (tests give their own).
var ad_service_override: AdService = null
## True on an Android debug build with the AdMob plugin: the developer switch
## "Google test ads" / "Simulated" is drawn. Read once; tests set it.
var admob_switch: bool = AdService.switch_available()
## The privacy policy page; tests set it before `open()` ("" hides the button).
var privacy_url: String = AdService.privacy_policy_url()
## Null: `LeaderboardService.shared()` (tests give their own).
var leaderboard_service_override: LeaderboardService = null
## The menu whose Skins dot the skin developer buttons refresh. Null: the
## `MainMenu` next to this screen under the UI root (tests give their own).
var menu_override: MainMenuScreen = null

var _backdrop: DeepBackdrop
var _layout: Control
var _title: TextureRect
var _title_text: Label
var _card: NinePatchRect
var _scroll: ScrollContainer
var _content: VBoxContainer
var _back_button: HomeArtButton

var _sound: ToggleSwitch
var _music: ToggleSwitch
var _haptics: ToggleSwitch
var _leaderboard_toggle: ToggleSwitch = null
var _reset_button: Button
var _confirm_box: Control
var _confirm_cancel: Button
var _confirm_reset: Button
var _controls_status: Label
var _privacy_card: Control
var _privacy_policy: Button
var _privacy_options: Button
var _dev_card: Control
var _variant_heading: Control
var _variant_control: SegmentedControl
var _export_button: Button
var _debug_toggle: ToggleSwitch
var _progress_row: Control
var _reset_progress_button: Button
var _grant_coins_button: Button
var _progress_confirm_box: Control
var _progress_cancel: Button
var _progress_confirm: Button
var _level_row: Control
var _unlock_levels_button: Button
var _clear_levels_button: Button
var _level_confirm_box: Control
var _level_cancel: Button
var _level_confirm: Button
var _skin_box: Control
var _own_all_skins_button: Button
var _unlock_earned_skins_button: Button
var _reset_skins_button: Button
var _ad_status: Label
var _ad_source: SegmentedControl
## The service whose `availability_changed` keeps `_ad_status` current.
var _ad_status_service: AdService = null
var _ad_mode_heading: Control
var _ad_mode: SegmentedControl
var _reset_ads_button: Button
var _lb_mode_heading: Label = null
var _lb_mode: SegmentedControl = null
var _lb_mode_more: SegmentedControl = null
var _status_label: Label
## The last status text, wherever it shows.
var _status: String = ""
var _reduce_motion: bool = false
## Finger drag scrolling of the content (SOU-219): a swipe that starts on a card,
## a switch or a button scrolls; a tap still presses.
var _drag: DragScroll = null


func _ready() -> void:
	_backdrop = %Backdrop as DeepBackdrop
	_layout = %Panel as Control
	_title = %Title as TextureRect
	_title_text = %TitleText as Label
	_card = %Card as NinePatchRect
	_scroll = %Scroll as ScrollContainer
	_content = %Content as VBoxContainer
	_back_button = %BackButton as HomeArtButton
	_build()
	_claim_all()
	# As the Book and Ranking lists: the content scrolls under a finger with no bar, so the
	# column keeps its 856 (6.1) in a debug build too.
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.scroll_deadzone = DragScroll.TAP_DEADZONE
	_drag = DragScroll.attach(_scroll)
	_privacy_policy.pressed.connect(_on_privacy_policy_pressed)
	_privacy_options.pressed.connect(_on_privacy_options_pressed)
	_ad_mode.selection_changed.connect(_on_ad_mode_changed)
	_ad_source.selection_changed.connect(_on_ad_source_changed)
	_reset_ads_button.pressed.connect(_on_reset_ads_pressed)
	_variant_control.selection_changed.connect(func(id: String) -> void: _change(func() -> void: _store.set_variant(id)))
	# The variant selector is a developer control (6.3): a release build hides it.
	_variant_heading.visible = debug_build
	_variant_control.visible = debug_build
	_unlock_levels_button.pressed.connect(_on_unlock_levels_pressed)
	_clear_levels_button.pressed.connect(_on_clear_levels_pressed)
	_level_cancel.pressed.connect(_hide_level_confirm)
	_level_confirm.pressed.connect(_on_clear_levels_confirmed)
	_hide_level_confirm()
	_own_all_skins_button.pressed.connect(_on_own_all_skins_pressed)
	_unlock_earned_skins_button.pressed.connect(_on_unlock_earned_skins_pressed)
	_reset_skins_button.pressed.connect(_on_reset_skins_pressed)
	_skin_box.visible = debug_build
	_sound.toggled.connect(func(on: bool) -> void: _change(func() -> void: _store.set_sound(on)))
	_music.toggled.connect(func(on: bool) -> void: _change(func() -> void: _store.set_music(on)))
	_haptics.toggled.connect(func(on: bool) -> void: _change(func() -> void: _store.set_haptics(on)))
	_leaderboard_toggle.toggled.connect(func(on: bool) -> void: _change(func() -> void: _store.set_leaderboard_enabled(on)))
	_debug_toggle.toggled.connect(func(on: bool) -> void: _change(func() -> void: _store.set_debug_physics(on)))
	for control: SegmentedControl in [_lb_mode, _lb_mode_more]:
		control.selection_changed.connect(_on_leaderboard_mode_changed)
	_reset_button.pressed.connect(_on_reset_pressed)
	_confirm_cancel.pressed.connect(_hide_confirm)
	_confirm_reset.pressed.connect(_on_reset_confirmed)
	_export_button.pressed.connect(_on_export_pressed)
	_back_button.pressed.connect(func() -> void: back_pressed.emit())
	_reset_progress_button.pressed.connect(_on_reset_progress_pressed)
	_progress_cancel.pressed.connect(_hide_progress_confirm)
	_progress_confirm.pressed.connect(_on_reset_progress_confirmed)
	_grant_coins_button.pressed.connect(_on_grant_coins_pressed)
	_hide_confirm()
	_hide_progress_confirm()
	_set_status("")
	_refresh_ad_rows()
	# Release (6.2, C22): the whole Developer section leaves the screen.
	if not debug_build:
		_content.remove_child(_dev_card)
	_layout.resized.connect(_apply_layout)
	# A release panel follows its content: a confirm or the status line opening refits it.
	_content.minimum_size_changed.connect(_apply_layout)
	_apply_layout()
	if _store == null:
		setup(SettingsStore.shared())


func _notification(what: int) -> void:
	# The Developer section kept out of a release screen goes with the screen.
	if what == NOTIFICATION_PREDELETE and _dev_card != null and is_instance_valid(_dev_card) and _dev_card.get_parent() == null:
		_dev_card.free()


## Binds the screen to a store and shows its values. Changes are saved to the
## store's own path.
func setup(store: SettingsStore) -> void:
	_store = store
	refresh()


## Shows the store's current values without writing anything back.
func refresh() -> void:
	if _store == null or not is_node_ready():
		return
	_loading = true
	_sound.set_value(_store.sound)
	_music.set_value(_store.music)
	_haptics.set_value(_store.haptics)
	_debug_toggle.set_value(_store.debug_physics)
	_variant_control.select(_store.variant)
	_leaderboard_toggle.set_value(_store.leaderboard_enabled)
	_refresh_ad_rows()
	_loading = false


## The economy the developer buttons change; by default the game's shared one.
func set_economy(economy: Economy) -> void:
	_economy = economy


func economy() -> Economy:
	if _economy == null:
		_economy = PowerUps.shared().economy
	return _economy


func open() -> void:
	refresh()
	_hide_confirm()
	_hide_progress_confirm()
	_hide_level_confirm()
	_set_status("")
	_drag.stop()
	_scroll.scroll_vertical = 0
	_reduce_motion = CurrentView.system_reduce_motion()
	_apply_layout()
	super.open()
	_backdrop.set_reduce_motion(_reduce_motion)


## Every tween ends (the rays stand; a switch's slide jumps to its end).
func close() -> void:
	_hide_confirm()
	_hide_progress_confirm()
	_hide_level_confirm()
	super.close()


## Reduce Motion: the rays stand still (the switches still slide: 0.12 s is feedback).
func set_reduce_motion(on: bool) -> void:
	_reduce_motion = on
	_backdrop.set_reduce_motion(on)


# --- Building (6.2) ----------------------------------------------------------------------

func _build() -> void:
	# Audio: Sound and Music two-up.
	var audio: VBoxContainer = _section("AudioCard", "Audio", AUDIO_ICON, false)
	var audio_row: HBoxContainer = _hbox("AudioRow")
	audio.add_child(audio_row)
	_sound = _toggle("SoundToggle", "Sound", SOUND_ON, SOUND_OFF)
	_music = _toggle("MusicToggle", "Music", MUSIC_ON, MUSIC_OFF)
	for toggle: ToggleSwitch in [_sound, _music]:
		toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		audio_row.add_child(toggle)
	# Controls: Haptics, Leaderboard, Reset best score (its confirm), the status line.
	var controls: VBoxContainer = _section("ControlsCard", "Controls", CONTROLS_ICON, false)
	_haptics = _toggle("HapticsToggle", "Haptics", HAPTICS_ON, HAPTICS_OFF)
	controls.add_child(_haptics)
	var cup: Texture2D = load(LEADERBOARD_ICON) as Texture2D
	_leaderboard_toggle = _toggle("LeaderboardToggle", "Leaderboard", cup, cup)
	controls.add_child(_leaderboard_toggle)
	_reset_button = _action("ResetBestButton", "Reset best score", TROPHY_ICON, ROW_FULL)
	controls.add_child(_reset_button)
	var confirm: Array = _confirm("Confirm", "Reset your best score to 0?", "Reset")
	_confirm_box = confirm[0]
	_confirm_cancel = confirm[1]
	_confirm_reset = confirm[2]
	controls.add_child(_confirm_box)
	_controls_status = _caption("ControlsStatus", "")
	_controls_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_child(_controls_status)
	# Privacy: the two buttons two-up (one alone is full width).
	var privacy: VBoxContainer = _section("PrivacyCard", "Privacy", PRIVACY_ICON, false)
	_privacy_card = privacy.get_parent() as Control
	var privacy_row: HBoxContainer = _hbox("PrivacyRow")
	privacy.add_child(privacy_row)
	_privacy_policy = _action("PrivacyPolicyButton", "Privacy policy", PRIVACY_ICON, ROW_HALF)
	_privacy_options = _action("PrivacyOptionsButton", "Privacy options", PRIVACY_ICON, ROW_HALF)
	for button: Button in [_privacy_policy, _privacy_options]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		privacy_row.add_child(button)
	_build_developer()


## The Developer section (debug builds), in today's order.
func _build_developer() -> void:
	var dev: VBoxContainer = _section("DevCard", "Developer (M1 playtest)", DEVELOPER_ICON, true)
	_dev_card = dev.get_parent() as Control
	_variant_heading = _caption("VariantHeading", "Twist variant (endless game only). Changing it restarts the game.")
	dev.add_child(_variant_heading)
	_variant_control = _segmented("VariantControl", PackedStringArray(["none", "tilt", "tide", "both"]), PackedStringArray(["None", "Tilt", "Tide", "Both"]))
	dev.add_child(_variant_control)
	var dev_row: VBoxContainer = VBoxContainer.new()
	dev_row.name = "DevRow"
	dev_row.add_theme_constant_override("separation", UiTokens.SETTINGS_ROW_GAP)
	_own(dev_row)
	dev.add_child(dev_row)
	_export_button = _action("ExportLogButton", "Export log", null, ROW_FULL)
	dev_row.add_child(_export_button)
	_debug_toggle = _toggle("DebugPhysicsToggle", "Physics debug", null, null)
	dev_row.add_child(_debug_toggle)
	_progress_row = _hbox("ProgressRow")
	dev.add_child(_progress_row)
	_reset_progress_button = _action("ResetProgressButton", "Reset progress", null, ROW_HALF)
	_grant_coins_button = _action("GrantCoinsButton", "Grant 500 coins", null, ROW_HALF)
	_add_two_up(_progress_row, _reset_progress_button, _grant_coins_button)
	var progress_confirm: Array = _confirm("ProgressConfirm", "Delete all coins, power-ups and Ocean Book entries?", "Reset", "ProgressCancelButton", "ProgressConfirmButton")
	_progress_confirm_box = progress_confirm[0]
	_progress_cancel = progress_confirm[1]
	_progress_confirm = progress_confirm[2]
	dev.add_child(_progress_confirm_box)
	_level_row = _hbox("LevelRow")
	dev.add_child(_level_row)
	_unlock_levels_button = _action("UnlockLevelsButton", "Unlock all levels", null, ROW_HALF)
	_clear_levels_button = _action("ClearLevelsButton", "Clear level progress", null, ROW_HALF)
	_add_two_up(_level_row, _unlock_levels_button, _clear_levels_button)
	var level_confirm: Array = _confirm("LevelConfirm", "Delete all level stars, attempts and unlocks?", "Clear", "LevelCancelButton", "LevelConfirmButton")
	_level_confirm_box = level_confirm[0]
	_level_cancel = level_confirm[1]
	_level_confirm = level_confirm[2]
	dev.add_child(_level_confirm_box)
	var skin_box: VBoxContainer = VBoxContainer.new()
	skin_box.name = "SkinBox"
	skin_box.add_theme_constant_override("separation", UiTokens.SETTINGS_ROW_GAP)
	_own(skin_box)
	dev.add_child(skin_box)
	_skin_box = skin_box
	var skin_row: HBoxContainer = _hbox("SkinRow")
	skin_box.add_child(skin_row)
	_own_all_skins_button = _action("OwnAllSkinsButton", "Own all skins", null, ROW_HALF)
	_reset_skins_button = _action("ResetSkinsButton", "Reset skins", null, ROW_HALF)
	_add_two_up(skin_row, _own_all_skins_button, _reset_skins_button)
	_unlock_earned_skins_button = _action("UnlockEarnedSkinsButton", "Unlock all earned skins", null, ROW_FULL)
	skin_box.add_child(_unlock_earned_skins_button)
	_ad_status = _caption("AdServiceStatus", "")
	dev.add_child(_ad_status)
	_ad_source = _segmented("AdSourceControl", PackedStringArray([AD_SOURCE_ADMOB, AD_SOURCE_SIMULATED]), PackedStringArray(["Google test ads", "Simulated"]))
	dev.add_child(_ad_source)
	_ad_mode_heading = _caption("AdModeHeading","Test ad mode: On = available, Off = unavailable, Early = closed early, Error.")
	dev.add_child(_ad_mode_heading)
	_ad_mode = _segmented("AdModeControl", PackedStringArray(["available", "unavailable", "closed_early", "error"]), PackedStringArray(["On", "Off", "Early", "Error"]))
	dev.add_child(_ad_mode)
	_reset_ads_button = _action("ResetAdCountersButton", "Reset ad counters", null, ROW_FULL)
	dev.add_child(_reset_ads_button)
	_lb_mode_heading = _caption("LeaderboardModeHeading", "Test leaderboard mode: In = signed in, Out = signed out, Offline, Error, Empty (no rows), Slow (3 s).")
	dev.add_child(_lb_mode_heading)
	for row: int in range(LEADERBOARD_MODE_ROWS.size()):
		var control: SegmentedControl = _segmented("LeaderboardModeControl" if row == 0 else "LeaderboardModeControl%d" % (row + 1), PackedStringArray(LEADERBOARD_MODE_ROWS[row]), PackedStringArray(LEADERBOARD_MODE_LABELS[row]))
		dev.add_child(control)
		if row == 0:
			_lb_mode = control
		else:
			_lb_mode_more = control
	_status_label = _caption("StatusLabel", "")
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dev.add_child(_status_label)


## A section plate (`settings_section`, or `card_plate_locked` for the Developer section)
## added to the content, with its header; returns the box its rows go in.
func _section(node_name: String, title: String, icon: Texture2D, developer: bool) -> VBoxContainer:
	var plate: PanelContainer = PanelContainer.new()
	plate.name = node_name
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = DEV_SECTION_ART if developer else SECTION_ART
	var margins: Vector4 = UiTokens.SETTINGS_DEV_MARGINS if developer else UiTokens.SETTINGS_SECTION_MARGINS
	style.texture_margin_left = margins.x
	style.texture_margin_top = margins.y
	style.texture_margin_right = margins.z
	style.texture_margin_bottom = margins.w
	style.set_content_margin_all(UiTokens.SETTINGS_SECTION_INSET)
	plate.add_theme_stylebox_override("panel", style)
	plate.set_meta("plate", "card_plate_locked" if developer else "settings_section")
	_own(plate)
	_content.add_child(plate)
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "Box"
	box.add_theme_constant_override("separation", UiTokens.SETTINGS_ROW_GAP)
	plate.add_child(box)
	var header: HBoxContainer = HBoxContainer.new()
	header.name = "Header"
	header.custom_minimum_size = Vector2(0.0, UiTokens.SETTINGS_HEADER_HEIGHT)
	header.add_theme_constant_override("separation", UiTokens.SETTINGS_HEADER_GAP)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(header)
	var picture: TextureRect = ResultKit.make_icon("Icon", icon, float(UiTokens.SETTINGS_HEADER_ICON))
	header.add_child(picture)
	var label: Label = ResultKit.make_label("Title", title, UiTokens.SETTINGS_HEADER_FONT, UiTokens.DEEP_OCEAN)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(label)
	return box


func _hbox(node_name: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = node_name
	row.add_theme_constant_override("separation", UiTokens.SETTINGS_ROW_GAP)
	_own(row)
	return row


func _add_two_up(row: HBoxContainer, left: Control, right: Control) -> void:
	for control: Control in [left, right]:
		control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(control)


## A switch row (`ToggleSwitch`): the icon swaps with the state; no ": On" text.
func _toggle(node_name: String, words: String, on_icon: Texture2D, off_icon: Texture2D) -> ToggleSwitch:
	var toggle: ToggleSwitch = (load(TOGGLE_SCENE) as PackedScene).instantiate() as ToggleSwitch
	toggle.name = node_name
	toggle.label_text = words
	toggle.show_state_text = false
	toggle.icon_on = on_icon
	toggle.icon_off = off_icon
	toggle.icon = on_icon
	_own(toggle)
	return toggle


## An action row on `button_back` (6.2): icon 56 + the label as one centred group (or the
## label alone), the label 44 shrinking in steps of 2 to 30 to fit `width` on one line.
func _action(node_name: String, words: String, icon: Texture2D, width: float) -> HomeArtButton:
	var button: HomeArtButton = HomeArtButton.new()
	button.name = node_name
	button.text = words
	button.normal_art = BACK_ART
	button.pressed_art = BACK_PRESSED_ART
	button.art_margins = UiTokens.BACK_PLATE_MARGINS
	button.content_margins = UiTokens.BACK_PLATE_CONTENT
	button.pressed_brightness = UiTokens.HOME_PRESSED
	button.sink_px = UiTokens.HOME_SINK
	button.gold_focus = false
	button.custom_minimum_size = Vector2(0.0, UiTokens.SETTINGS_ROW_HEIGHT)
	button.add_theme_color_override("font_color", UiTokens.NAVY)
	button.add_theme_constant_override("outline_size", 0)
	# The width comes from the column (808 or 396), never from the words.
	button.clip_text = true
	var room: float = width - UiTokens.BACK_PLATE_CONTENT.x - UiTokens.BACK_PLATE_CONTENT.z
	if icon != null:
		button.icon = icon
		button.expand_icon = true
		button.centred_group = true
		button.add_theme_constant_override("icon_max_width", UiTokens.SETTINGS_ROW_ICON)
		button.add_theme_constant_override("h_separation", UiTokens.MODAL_BUTTON_ICON_GAP)
		room -= float(UiTokens.SETTINGS_ROW_ICON + UiTokens.MODAL_BUTTON_ICON_GAP)
	button.add_theme_font_size_override("font_size", _fit(words, UiTokens.SETTINGS_ROW_FONT, room))
	button.set_meta("plate", "button_back")
	_own(button)
	return button


## The confirm swap (6.2): a line 40 navy, then Cancel (`button_back`) and the action
## (`home_play`), 396 x 136 each, both words navy at the row label size (44 shrinking to
## 30; Board, SOU-248 render review: 64 read louder than the section's other rows).
## Returns [box, cancel, action].
func _confirm(prefix: String, line: String, action: String, cancel_name: String = "ConfirmCancelButton", action_name: String = "ConfirmResetButton") -> Array:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = prefix + "Box"
	box.add_theme_constant_override("separation", UiTokens.SETTINGS_ROW_GAP)
	_own(box)
	var label: Label = ResultKit.make_label(prefix + "Label", line, UiTokens.SETTINGS_CONFIRM_FONT)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(label)
	var row: HBoxContainer = _hbox(prefix + "Row")
	box.add_child(row)
	var cancel: HomeArtButton = _action(cancel_name, "Cancel", null, ROW_HALF)
	var gold: AquariumDoneButton = AquariumDoneButton.new()
	gold.name = action_name
	gold.text = action
	gold.normal_art = PLAY_ART
	gold.pressed_art = PLAY_PRESSED_ART
	gold.art_margins = UiTokens.PLAY_PLATE_MARGINS
	gold.content_margins = CONFIRM_GOLD_CONTENT
	gold.pressed_brightness = UiTokens.HOME_PRESSED_PLAY
	gold.sink_px = UiTokens.HOME_SINK
	gold.gold_focus = false
	gold.custom_minimum_size = Vector2(0.0, UiTokens.SETTINGS_ROW_HEIGHT)
	gold.add_theme_font_size_override("font_size", _fit(action, UiTokens.SETTINGS_ROW_FONT, ROW_HALF - CONFIRM_GOLD_CONTENT.x - CONFIRM_GOLD_CONTENT.z))
	gold.add_theme_color_override("font_color", UiTokens.NAVY)
	gold.add_theme_constant_override("outline_size", 0)
	gold.set_meta("plate", "home_play")
	_own(gold)
	_add_two_up(row, cancel, gold)
	return [box, cancel, gold]


## A caption (6.2): 36 navy at 85 %, wrapping, 808 wide.
func _caption(node_name: String, words: String) -> Label:
	var label: Label = ResultKit.make_label(node_name, words, UiTokens.SETTINGS_CAPTION_FONT, Color(UiTokens.NAVY, UiTokens.SETTINGS_CAPTION_ALPHA))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_own(label)
	return label


func _segmented(node_name: String, ids: PackedStringArray, labels: PackedStringArray) -> SegmentedControl:
	var control: SegmentedControl = (load(SEGMENTED_SCENE) as PackedScene).instantiate() as SegmentedControl
	control.name = node_name
	control.option_ids = ids
	control.option_labels = labels
	_own(control)
	return control


## The largest size from `largest` down to 30 in steps of 2 at which `words` fit `room`.
func _fit(words: String, largest: int, room: float) -> int:
	var font: Font = get_theme_font(&"font", &"Button")
	var fitted: int = largest
	while fitted > UiTokens.SETTINGS_ROW_FONT_MIN and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > room:
		fitted -= UiTokens.SETTINGS_ROW_FONT_STEP
	return fitted


## Marks a built node as the screen's: `_claim_all` makes it findable by `%Name` once the
## whole content is in the screen's tree.
func _own(node: Node) -> void:
	node.set_meta(&"settings_owned", true)


func _claim_all() -> void:
	for node: Node in find_children("*", "", true, false):
		if node.has_meta(&"settings_owned"):
			node.owner = self
			node.unique_name_in_owner = true


# --- Layout (6.1) --------------------------------------------------------------------------

## The rectangles of 6.1 in the layout's coordinates (y 0 is S_top, the layout's height
## is S_bot - S_top), for a layout of `width` x `height`. By name: title, panel, back.
##
## `content_height` < 0 (a debug build): the full-height panel from S_top + 144 to
## S_bot - 160, its content scrolling inside. Otherwise (a release build; Board, SOU-248
## render review: "the panel's height follows the sections") the panel is as tall as the
## content and its 48 px insets, at most that full height, and the title, the panel and
## Back keep their gaps (144 above the panel, 24 below it) as one group centred between
## S_top and S_bot. Content that needs the full height gives the debug rectangles.
static func layout_rects(width: float, height: float, content_height: float = -1.0) -> Dictionary:
	var cx: float = width * 0.5
	var panel_left: float = cx - UiTokens.SETTINGS_PANEL_WIDTH * 0.5
	var full: float = height - UiTokens.SETTINGS_PANEL_BOTTOM_GAP - UiTokens.SETTINGS_PANEL_TOP
	var panel_height: float = full
	if content_height >= 0.0:
		panel_height = minf(ceilf(content_height + UiTokens.SETTINGS_PANEL_INSET * 2.0), full)
	var top: float = roundf((full - panel_height) * 0.5)
	var panel_top: float = top + UiTokens.SETTINGS_PANEL_TOP
	var back: Vector2 = UiTokens.SETTINGS_BACK
	var back_top: float = panel_top + panel_height + UiTokens.SETTINGS_PANEL_BOTTOM_GAP - back.y
	return {
		"title": Rect2(cx - UiTokens.SETTINGS_TITLE_LEFT_FROM_CX, top, UiTokens.SETTINGS_TITLE_BOX.x, UiTokens.SETTINGS_TITLE_BOX.y),
		"panel": Rect2(panel_left, panel_top, UiTokens.SETTINGS_PANEL_WIDTH, panel_height),
		"back": Rect2(cx - back.x * 0.5, back_top, back.x, back.y),
	}


## The content's height the release panel fits (-1 in a debug build: the full panel).
func fit_height() -> float:
	if debug_build or _content == null:
		return -1.0
	return _content.get_combined_minimum_size().y


func _apply_layout() -> void:
	if _layout == null or _layout.size.x < 1.0:
		return
	var rects: Dictionary = layout_rects(_layout.size.x, _layout.size.y, fit_height())
	_place_title(rects["title"] as Rect2)
	_put(_card, rects["panel"] as Rect2)
	_put(_back_button, rects["back"] as Rect2)


func _put(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


## The ribbon as on the Shop and the Skins screen: aspect kept in its 560 x 120 box,
## left-aligned; the title between the two stars with 14 px to each, 46 shrinking in
## steps of 2 (the Board's rule on SOU-231: 52 covered the stars), placed again after its
## font size changed.
func _place_title(box: Rect2) -> void:
	var file: Vector2 = AquariumTokens.RIBBON_FILE
	var factor: float = minf(box.size.x / file.x, box.size.y / file.y)
	var drawn: Vector2 = file * factor
	_title.stretch_mode = TextureRect.STRETCH_SCALE
	_title.position = Vector2(box.position.x, box.position.y + (box.size.y - drawn.y) * 0.5)
	_title.size = drawn
	var left: float = AquariumTokens.RIBBON_STAR_LEFT_END * factor + AquariumTokens.TITLE_STAR_GAP
	var right: float = AquariumTokens.RIBBON_STAR_RIGHT_START * factor - AquariumTokens.TITLE_STAR_GAP
	var outline: float = float(AquariumTokens.TITLE_OUTLINE)
	var band: float = right - left - outline
	var font: Font = _title_text.get_theme_font("font")
	var font_size: int = AquariumTokens.TITLE_FONT
	while font_size > AquariumTokens.TITLE_FONT_MIN and font.get_string_size(_title_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x > band:
		font_size -= 2
	_title_text.add_theme_font_size_override("font_size", font_size)
	_title_text.add_theme_constant_override("outline_size", AquariumTokens.TITLE_OUTLINE)
	_title_text.reset_size()
	var words: Vector2 = _title_text.get_combined_minimum_size()
	var width: float = font.get_string_size(_title_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x + outline
	_title_text.size = Vector2(maxf(width, words.x), words.y)
	_title_text.position = Vector2((left + right - _title_text.size.x) * 0.5, AquariumTokens.RIBBON_TEXT_Y * factor - words.y * 0.5)


## S_top and S_bot in this screen's coordinates.
func s_top() -> float:
	return _layout.position.y + (_safe as Control).position.y


func s_bot() -> float:
	return s_top() + _layout.size.y


# --- Accessors (tests and the render tool) -------------------------------------------------

func backdrop() -> DeepBackdrop:
	return _backdrop


func title_ribbon() -> TextureRect:
	return _title


func title_label() -> Label:
	return _title_text


## The cream panel (6.1 item 2).
func panel() -> NinePatchRect:
	return _card


func back_button() -> Button:
	return _back_button


## The section plates in the screen, top to bottom (the Developer section only in a
## debug build).
func sections() -> Array[Control]:
	var list: Array[Control] = []
	for child: Node in _content.get_children():
		if child is PanelContainer:
			list.append(child as Control)
	return list


## The Developer section's plate (in the screen only in a debug build).
func dev_section() -> Control:
	return _dev_card


func sound_toggle() -> ToggleSwitch:
	return _sound


func music_toggle() -> ToggleSwitch:
	return _music


func haptics_toggle() -> ToggleSwitch:
	return _haptics


func debug_physics_toggle() -> ToggleSwitch:
	return _debug_toggle


func export_log_button() -> Button:
	return _export_button


func variant_control() -> SegmentedControl:
	return _variant_control


func confirm_reset_button() -> Button:
	return _confirm_reset


func confirm_cancel_button() -> Button:
	return _confirm_cancel


## The status line under Reset best score (Controls).
func controls_status_label() -> Label:
	return _controls_status


## The status line at the end of the Developer section.
func dev_status_label() -> Label:
	return _status_label


## True when the developer progress buttons are on screen (debug builds).
func dev_progress_visible() -> bool:
	return _progress_row.visible


## True when the Twist variant selector is on screen (debug builds, 6.3).
func variant_selector_visible() -> bool:
	return _variant_control.visible


## True when the two level developer buttons are on screen (debug builds).
func dev_levels_visible() -> bool:
	return _level_row.visible


func level_confirm_visible() -> bool:
	return _level_confirm_box.visible


func unlock_levels_button() -> Button:
	return _unlock_levels_button


func clear_levels_button() -> Button:
	return _clear_levels_button


func level_confirm_button() -> Button:
	return _level_confirm


func progress_confirm_visible() -> bool:
	return _progress_confirm_box.visible


func reset_progress_button() -> Button:
	return _reset_progress_button


func grant_coins_button() -> Button:
	return _grant_coins_button


func progress_confirm_button() -> Button:
	return _progress_confirm


func status_text() -> String:
	return _status


func confirm_visible() -> bool:
	return _confirm_box.visible


func scroll() -> ScrollContainer:
	return _scroll


func scroll_drag() -> DragScroll:
	return _drag


func reset_best_button() -> Button:
	return _reset_button


func _change(apply: Callable) -> void:
	if _loading or _store == null:
		return
	apply.call()
	_store.save()


func _on_reset_pressed() -> void:
	_reset_button.visible = false
	_confirm_box.visible = true
	_set_status("")


func _hide_confirm() -> void:
	_confirm_box.visible = false
	_reset_button.visible = true


func _on_reset_confirmed() -> void:
	_hide_confirm()
	reset_best_requested.emit()
	_set_status("Best score reset.", false)


func _on_export_pressed() -> void:
	export_log_requested.emit()
	_set_status("Playtest log export requested.")


func _on_reset_progress_pressed() -> void:
	if not debug_build:
		return
	_progress_row.visible = false
	_progress_confirm_box.visible = true
	_set_status("")


## The confirm box closes and the two buttons come back (debug builds only).
func _hide_progress_confirm() -> void:
	_progress_confirm_box.visible = false
	_progress_row.visible = debug_build


func _on_reset_progress_confirmed() -> void:
	_hide_progress_confirm()
	if not debug_build:
		return
	economy().reset_progress()
	progress_changed.emit()
	_set_status("Progress reset.")


func _on_grant_coins_pressed() -> void:
	if not debug_build:
		return
	economy().grant_coins(DEV_GRANT_COINS)
	progress_changed.emit()
	_set_status("%d coins added." % DEV_GRANT_COINS)


## "Unlock all levels" (6.3, 9.3): every level opens, nothing else changes.
func _on_unlock_levels_pressed() -> void:
	if not debug_build:
		return
	var store: ProgressStore = economy().store
	store.unlock_all_levels()
	store.save()
	levels_changed.emit()
	_set_status("All levels unlocked.")


func _on_clear_levels_pressed() -> void:
	if not debug_build:
		return
	_level_row.visible = false
	_level_confirm_box.visible = true
	_set_status("")


## The confirm box closes and the two level buttons come back (debug builds only).
func _hide_level_confirm() -> void:
	_level_confirm_box.visible = false
	_level_row.visible = debug_build


## "Clear level progress" after its confirm (9.3): stars, attempts, fails,
## unlocks, tiers paid, the explainers seen and the daily date go back to the
## first launch; coins, power-ups and the book are kept.
func _on_clear_levels_confirmed() -> void:
	_hide_level_confirm()
	if not debug_build:
		return
	var store: ProgressStore = economy().store
	store.clear_level_progress()
	store.save()
	levels_changed.emit()
	_set_status("Level progress cleared.")


# --- Skins (m6 8.2, debug builds only) -----------------------------------------

## True when the three skin developer buttons are on screen (debug builds).
func dev_skins_visible() -> bool:
	return _skin_box.visible


func own_all_skins_button() -> Button:
	return _own_all_skins_button


func unlock_earned_skins_button() -> Button:
	return _unlock_earned_skins_button


func reset_skins_button() -> Button:
	return _reset_skins_button


## The skins of the economy the developer buttons change (one save per action).
func _skins() -> Skins:
	return Skins.new(economy().store)


## "Own all skins" (8.2): every `own_` set; the earned conditions are not touched.
func _on_own_all_skins_pressed() -> void:
	if not debug_build:
		return
	_skins().own_all()
	_after_skins_change("All skins owned.")


## "Unlock all earned skins" (8.2): the saves' conditions hold, as "Unlock all
## levels" does, for the skins only. The book entries it fills are progress too.
func _on_unlock_earned_skins_pressed() -> void:
	if not debug_build:
		return
	_skins().unlock_all_earned()
	progress_changed.emit()
	_after_skins_change("All earned skins unlocked.")


## "Reset skins" (8.2): `[skins]` only; coins, levels and the book are kept.
func _on_reset_skins_pressed() -> void:
	if not debug_build:
		return
	_skins().reset()
	_after_skins_change("Skins reset.")


func _after_skins_change(status: String) -> void:
	skins_changed.emit()
	_refresh_menu_skins_dot()
	_set_status(status)


## The menu's gold Skins dot follows the save at once (3.2).
func _refresh_menu_skins_dot() -> void:
	var menu: MainMenuScreen = menu_override
	if menu == null and get_parent() != null:
		menu = get_parent().get_node_or_null(^"MainMenu") as MainMenuScreen
	if menu != null:
		menu.set_skins_new(_skins().has_unseen_earned())


# --- Privacy and the test ads (m4 6.8, 6.9, 8.1) -------------------------------

func ad_service() -> AdService:
	return ad_service_override if ad_service_override != null else AdService.shared()


## The debug stub behind the test ads, or null (a release build, or no stub).
func _stub() -> AdServiceDebugStub:
	return ad_service() as AdServiceDebugStub if debug_build else null


## Privacy policy: only with a URL; Privacy options: only when the consent SDK
## asks for it; the card only with one of them. The ad mode and the counter
## reset: debug builds with the debug stub only.
func _refresh_ad_rows() -> void:
	if _privacy_card == null:
		return
	_privacy_policy.visible = not privacy_url.is_empty()
	_privacy_options.visible = ad_service().privacy_options_required()
	_privacy_card.visible = _privacy_policy.visible or _privacy_options.visible
	var stub: AdServiceDebugStub = _stub()
	_ad_mode_heading.visible = stub != null
	_ad_mode.visible = stub != null
	_reset_ads_button.visible = debug_build
	_ad_status.visible = debug_build
	_ad_source.visible = debug_build and admob_switch
	var was_loading: bool = _loading
	_loading = true
	if stub != null:
		_ad_mode.select(stub.mode_id())
	if _ad_source.visible:
		_ad_source.select(AD_SOURCE_ADMOB if ad_service().kind() == AdService.KIND_ADMOB else AD_SOURCE_SIMULATED)
	_loading = was_loading
	_refresh_ad_status()
	_refresh_leaderboard_rows()


## The developer line "Ad service: ..." (debug builds), followed from the
## service in use.
func _refresh_ad_status() -> void:
	if not debug_build:
		_follow_ad_status(null)
		return
	var service: AdService = ad_service()
	_follow_ad_status(service)
	_ad_status.text = "Ad service: %s" % service.describe()


func _follow_ad_status(service: AdService) -> void:
	if service == _ad_status_service:
		return
	if _ad_status_service != null and _ad_status_service.availability_changed.is_connected(_on_ad_availability_changed):
		_ad_status_service.availability_changed.disconnect(_on_ad_availability_changed)
	_ad_status_service = service
	if service != null:
		service.availability_changed.connect(_on_ad_availability_changed)


func _on_ad_availability_changed(_placement: String) -> void:
	if _ad_status_service != null:
		_ad_status.text = "Ad service: %s" % _ad_status_service.describe()


func ad_status_label() -> Label:
	return _ad_status


func ad_source_control() -> SegmentedControl:
	return _ad_source


## "Google test ads" / "Simulated" (Android debug builds with the plugin).
func _on_ad_source_changed(id: String) -> void:
	if _loading or not debug_build or not admob_switch:
		return
	AdService.use_simulated(id == AD_SOURCE_SIMULATED, debug_build, admob_switch)
	_refresh_ad_rows()
	_set_status("Ads: %s." % ("Simulated" if id == AD_SOURCE_SIMULATED else "Google test ads"))


func privacy_policy_button() -> Button:
	return _privacy_policy


func privacy_options_button() -> Button:
	return _privacy_options


func privacy_card_visible() -> bool:
	return _privacy_card.visible


func ad_mode_control() -> SegmentedControl:
	return _ad_mode


func reset_ad_counters_button() -> Button:
	return _reset_ads_button


func dev_ads_visible() -> bool:
	return _ad_mode.visible


func _on_privacy_policy_pressed() -> void:
	if not privacy_url.is_empty():
		OS.shell_open(privacy_url)


func _on_privacy_options_pressed() -> void:
	ad_service().show_privacy_options()


func _on_ad_mode_changed(id: String) -> void:
	if _loading:
		return
	var stub: AdServiceDebugStub = _stub()
	if stub == null:
		return
	stub.set_mode_id(id)
	_set_status("Ad mode: %s." % AdServiceDebugStub.MODE_LABELS[AdServiceDebugStub.MODE_IDS.find(id)])


## "Reset ad counters" (8.1): the `[ads]` day counters, saved at once.
func _on_reset_ads_pressed() -> void:
	if not debug_build:
		return
	var store: ProgressStore = economy().store
	store.reset_ad_counters()
	store.save()
	progress_changed.emit()
	_set_status("Ad counters reset.")


# --- Leaderboard (m4 5.3, 8.1; SOU-181) ------------------------------------------

func leaderboard_service() -> LeaderboardService:
	return leaderboard_service_override if leaderboard_service_override != null else LeaderboardService.shared()


## The leaderboard stub behind the developer mode, or null (a release build, or
## no stub).
func _leaderboard_stub() -> LeaderboardServiceStub:
	return leaderboard_service() as LeaderboardServiceStub if debug_build else null


## The switch only where the build has a leaderboard; the developer mode only in
## a debug build with the stub (a release build shows neither the mode nor the
## stub's test panel).
func _refresh_leaderboard_rows() -> void:
	if _leaderboard_toggle == null:
		return
	_leaderboard_toggle.visible = leaderboard_service().is_available()
	var stub: LeaderboardServiceStub = _leaderboard_stub()
	_lb_mode_heading.visible = stub != null
	_lb_mode.visible = stub != null
	_lb_mode_more.visible = stub != null
	if stub != null:
		_show_leaderboard_mode(stub.mode_id())


## Selects `id` in its row and clears the other row (one mode across both), with
## no signal.
func _show_leaderboard_mode(id: String) -> void:
	var was_loading: bool = _loading
	_loading = true
	for control: SegmentedControl in [_lb_mode, _lb_mode_more]:
		control.select(id if control.option_ids.has(id) else "")
	_loading = was_loading


func leaderboard_toggle() -> ToggleSwitch:
	return _leaderboard_toggle


func leaderboard_mode_control() -> SegmentedControl:
	return _lb_mode


## The second row of the developer Leaderboard mode: Error, Empty, Slow.
func leaderboard_mode_control_more() -> SegmentedControl:
	return _lb_mode_more


## The control row holding the button of mode `id`.
func leaderboard_mode_button(id: String) -> Button:
	for control: SegmentedControl in [_lb_mode, _lb_mode_more]:
		if control.option_ids.has(id):
			return control.button_for(id)
	return null


func dev_leaderboard_visible() -> bool:
	return _lb_mode.visible


func _on_leaderboard_mode_changed(id: String) -> void:
	if _loading:
		return
	var stub: LeaderboardServiceStub = _leaderboard_stub()
	if stub == null:
		return
	stub.set_mode_id(id)
	_show_leaderboard_mode(id)
	_set_status("Leaderboard mode: %s." % LeaderboardServiceStub.MODE_LABELS[LeaderboardServiceStub.MODE_IDS.find(id)])


## The status line takes no room until it has text. It shows in the section that owns
## the action: "Best score reset." in Controls (`in_dev` false), the developer messages at
## the end of the Developer section. An empty text clears both.
func _set_status(text: String, in_dev: bool = true) -> void:
	_status = text
	for label: Label in [_controls_status, _status_label]:
		var mine: bool = text != "" and (label == _status_label) == in_dev
		label.text = text if mine else ""
		label.visible = mine
