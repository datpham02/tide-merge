class_name SettingsScreen
extends UiScreen
## Settings (m1-design.md section 10): Audio (Sound, Music), Controls (Haptics,
## Reset best score with a confirm step) and the M1 developer section (Twist
## variant segmented control, Export playtest log, Show physics debug). Reads
## and writes a `SettingsStore` (the shared one in the game) and saves after
## every change. Reset best score and Export log are requests: the core has no
## `GameEvents` request for them, so `UiRoot` forwards them. Back returns to
## Pause. The content scrolls when it is taller than the panel, also under a
## finger that starts on a card or a button (`DragScroll`, SOU-219).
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
## M4 leaderboard (m4-design.md 5.3, 8.1, 13.2 item 11; SOU-181): a
## **Leaderboard** switch under Haptics (default on, saved as
## `leaderboard_enabled` in `settings.cfg`), drawn only when this build has a
## leaderboard (`LeaderboardService.is_available()`); and the developer control
## "Leaderboard mode" (Signed in, Signed out, Offline, Error) in debug builds
## with the leaderboard stub only. Both are built here in code.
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

## Coins the developer "Grant" button adds (10.3).
const DEV_GRANT_COINS: int = 500

## True in a debug build (the editor, a debug export). Read in `_ready`; tests
## set it before adding the screen to stand for a release build.
var debug_build: bool = OS.is_debug_build()

@onready var _sound: ToggleSwitch = %SoundToggle
@onready var _music: ToggleSwitch = %MusicToggle
@onready var _haptics: ToggleSwitch = %HapticsToggle
@onready var _reset_button: Button = %ResetBestButton
@onready var _confirm_box: Control = %ConfirmBox
@onready var _confirm_cancel: Button = %ConfirmCancelButton
@onready var _confirm_reset: Button = %ConfirmResetButton
@onready var _variant_heading: Control = %VariantHeading
@onready var _variant_control: SegmentedControl = %VariantControl
@onready var _export_button: Button = %ExportLogButton
@onready var _debug_toggle: ToggleSwitch = %DebugPhysicsToggle
@onready var _status_label: Label = %StatusLabel
@onready var _back_button: Button = %BackButton
@onready var _scroll: ScrollContainer = %Scroll
@onready var _progress_row: Control = %ProgressRow
@onready var _reset_progress_button: Button = %ResetProgressButton
@onready var _grant_coins_button: Button = %GrantCoinsButton
@onready var _progress_confirm_box: Control = %ProgressConfirmBox
@onready var _progress_cancel: Button = %ProgressCancelButton
@onready var _progress_confirm: Button = %ProgressConfirmButton
@onready var _level_row: Control = %LevelRow
@onready var _unlock_levels_button: Button = %UnlockLevelsButton
@onready var _clear_levels_button: Button = %ClearLevelsButton
@onready var _level_confirm_box: Control = %LevelConfirmBox
@onready var _level_cancel: Button = %LevelCancelButton
@onready var _level_confirm: Button = %LevelConfirmButton
@onready var _skin_box: Control = %SkinBox
@onready var _own_all_skins_button: Button = %OwnAllSkinsButton
@onready var _unlock_earned_skins_button: Button = %UnlockEarnedSkinsButton
@onready var _reset_skins_button: Button = %ResetSkinsButton
@onready var _privacy_card: Control = %PrivacyCard
@onready var _privacy_policy: Button = %PrivacyPolicyButton
@onready var _privacy_options: Button = %PrivacyOptionsButton
@onready var _ad_mode_heading: Control = %AdModeHeading
@onready var _ad_mode: SegmentedControl = %AdModeControl
@onready var _reset_ads_button: Button = %ResetAdCountersButton

var _store: SettingsStore
var _loading: bool = false
var _economy: Economy = null
## Null: `AdService.shared()` (tests give their own).
var ad_service_override: AdService = null
## The privacy policy page; tests set it before `open()` ("" hides the button).
var privacy_url: String = AdService.privacy_policy_url()
## Null: `LeaderboardService.shared()` (tests give their own).
var leaderboard_service_override: LeaderboardService = null
## The menu whose Skins dot the skin developer buttons refresh. Null: the
## `MainMenu` next to this screen under the UI root (tests give their own).
var menu_override: MainMenuScreen = null

const TOGGLE_SCENE: String = "res://scenes/ui/components/toggle_switch.tscn"
const SEGMENTED_SCENE: String = "res://scenes/ui/components/segmented_control.tscn"
const LEADERBOARD_ICON: String = "res://assets/ui/art/m4/leaderboard_cup.png"
## The developer Leaderboard mode in two rows of three (`LeaderboardServiceStub.MODE_IDS`):
## the account modes, then Error and the Ranking screen's Empty and Slow (m4 5.8.7).
const LEADERBOARD_MODE_ROWS: Array[Array] = [["signed_in", "signed_out", "offline"], ["error", "empty", "slow"]]
const LEADERBOARD_MODE_LABELS: Array[Array] = [["In", "Out", "Offline"], ["Error", "Empty", "Slow"]]

var _leaderboard_toggle: ToggleSwitch = null
var _lb_mode_heading: Label = null
var _lb_mode: SegmentedControl = null
var _lb_mode_more: SegmentedControl = null
## Finger drag scrolling of the content (SOU-219): a swipe that starts on a card,
## a switch or a button scrolls; a tap still presses.
var _drag: DragScroll = null


func _ready() -> void:
	_build_leaderboard_rows()
	_scroll.scroll_deadzone = DragScroll.TAP_DEADZONE
	_drag = DragScroll.attach(_scroll)
	_privacy_policy.pressed.connect(_on_privacy_policy_pressed)
	_privacy_options.pressed.connect(_on_privacy_options_pressed)
	_ad_mode.selection_changed.connect(_on_ad_mode_changed)
	_reset_ads_button.pressed.connect(_on_reset_ads_pressed)
	_refresh_ad_rows()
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
	_debug_toggle.toggled.connect(func(on: bool) -> void: _change(func() -> void: _store.set_debug_physics(on)))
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
	if _store == null:
		setup(SettingsStore.shared())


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
	super.open()


func close() -> void:
	_hide_confirm()
	_hide_progress_confirm()
	_hide_level_confirm()
	super.close()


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
	return _status_label.text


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
	_set_status("Best score reset.")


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
	if stub != null:
		var was_loading: bool = _loading
		_loading = true
		_ad_mode.select(stub.mode_id())
		_loading = was_loading
	_refresh_leaderboard_rows()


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


## The Leaderboard switch under Haptics, and the developer "Leaderboard mode"
## after "Reset ad counters", made from the shared components.
func _build_leaderboard_rows() -> void:
	var toggle_scene: PackedScene = load(TOGGLE_SCENE) as PackedScene
	var toggle: ToggleSwitch = toggle_scene.instantiate() as ToggleSwitch
	toggle.name = "LeaderboardToggle"
	toggle.label_text = "Leaderboard"
	toggle.show_state_text = false
	var cup: Texture2D = load(LEADERBOARD_ICON) as Texture2D
	toggle.icon_on = cup
	toggle.icon_off = cup
	toggle.icon = cup
	_haptics.add_sibling(toggle)
	toggle.toggled.connect(func(on: bool) -> void: _change(func() -> void: _store.set_leaderboard_enabled(on)))
	_leaderboard_toggle = toggle
	var heading: Label = Label.new()
	heading.name = "LeaderboardModeHeading"
	heading.theme_type_variation = &"CaptionLabel"
	heading.text = "Test leaderboard mode: In = signed in, Out = signed out, Offline, Error, Empty (no rows), Slow (3 s)."
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reset_ads_button.add_sibling(heading)
	_lb_mode_heading = heading
	var segmented_scene: PackedScene = load(SEGMENTED_SCENE) as PackedScene
	var after: Control = heading
	for row: int in range(LEADERBOARD_MODE_ROWS.size()):
		var control: SegmentedControl = segmented_scene.instantiate() as SegmentedControl
		control.name = "LeaderboardModeControl" if row == 0 else "LeaderboardModeControl%d" % (row + 1)
		control.option_ids = PackedStringArray(LEADERBOARD_MODE_ROWS[row])
		control.option_labels = PackedStringArray(LEADERBOARD_MODE_LABELS[row])
		after.add_sibling(control)
		control.selection_changed.connect(_on_leaderboard_mode_changed)
		after = control
		if row == 0:
			_lb_mode = control
		else:
			_lb_mode_more = control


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


## The status line takes no room until it has text.
func _set_status(text: String) -> void:
	_status_label.text = text
	_status_label.visible = text != ""
