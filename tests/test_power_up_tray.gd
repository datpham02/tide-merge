extends TestCase
## M2-09 (SOU-143, Board decision 2026-12-05): the power-up button and its fan
## (m2-design.md 8.2 and 9.1). One round button at the bottom centre carries the
## wave meter ring; a tap fans the Pop, Shrink and Wave slots out above it. Also
## the `×n` badges and the 40 % dim, the armed lift, the shake, the white rings on
## the valid targets, the hint pill and the toast slot. The visuals run on a
## stand-alone HUD bound to a test `PowerUps`; the layout, the touches and the
## target rings run on the real main scene at the three phone sizes. The save,
## the best score and the playtest log go to test files.

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const HUD_SCENE: String = "res://scenes/ui/hud/hud.tscn"
## Per-run test files (SOU-168): every checkout shares one `user://` folder.
var PROGRESS_PATH: String = unique_user_path("test_power_up_tray_progress.cfg")
var LOG_PATH: String = unique_user_path("test_power_up_tray_log.csv")
var BEST_PATH: String = unique_user_path("test_power_up_tray_best.cfg")
const MAX_FRAMES: int = 500
const PHONE_SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]
const POP: String = PowerUps.POP
const SHRINK: String = PowerUps.SHRINK
const WAVE: String = PowerUps.WAVE
## Design values (8.2).
const BUTTON: float = 132.0
const SLOT_MIN: float = 132.0
const BOTTOM_GAP: float = 24.0
const LIFT: float = 12.0
const METER_MAX: int = 40

var _real_economy: Economy = null


## The 0.15 s shake is sampled on the wall clock (see TestCase.real_time_tests).
func real_time_tests() -> Array[String]:
	return ["test_a_slot_with_nothing_to_use_shakes_for_015_s_and_does_not_arm"]


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for path: String in [PROGRESS_PATH, PROGRESS_PATH + ".bak", PROGRESS_PATH + ".tmp", LOG_PATH, BEST_PATH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _wait_until(condition: Callable) -> int:
	var frames: int = 0
	while frames < MAX_FRAMES and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


func _seconds(seconds: float) -> void:
	await tree().create_timer(seconds).timeout


func _economy(pop: int, shrink: int, wave: int) -> Economy:
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, PROGRESS_PATH)
	store.starter_granted = true
	store.power_ups[POP] = pop
	store.power_ups[SHRINK] = shrink
	store.power_ups[WAVE] = wave
	store.save()
	return Economy.new(store, balance)


## An enabled state machine on the test file with its own meter.
func _machine(pop: int = 1, shrink: int = 1, wave: int = 1) -> PowerUps:
	_remove_files()
	var balance: Balance = Balance.load_default()
	var machine: PowerUps = PowerUps.new(balance, _economy(pop, shrink, wave), WaveMeter.new(balance))
	machine.set_enabled(true)
	return machine


## A stand-alone HUD bound to `machine`.
func _hud_with(machine: PowerUps) -> HudScreen:
	var hud: HudScreen = (load(HUD_SCENE) as PackedScene).instantiate() as HudScreen
	tree().root.add_child(hud)
	hud.bind_power_ups(machine)
	await tree().process_frame
	await tree().process_frame
	return hud


func _free_hud(hud: HudScreen) -> void:
	hud.clear_toast()
	tree().root.remove_child(hud)
	hud.free()
	_remove_files()


## Opens the fan and lets it finish.
func _open(hud: HudScreen) -> void:
	hud.open_fan()
	await _seconds(UiTokens.FAN_OPEN_S + 0.15)


func _touch(viewport: Viewport, at: Vector2, pressed: bool) -> void:
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.position = viewport.get_final_transform() * at
	touch.index = 0
	touch.pressed = pressed
	Input.parse_input_event(touch)
	await tree().process_frame
	await tree().process_frame


func _tap(viewport: Viewport, at: Vector2) -> void:
	await _touch(viewport, at, true)
	await _touch(viewport, at, false)


## The main scene in play with a test economy of `pop`, `shrink` and `wave`.
func _boot_main(pop: int = 1, shrink: int = 1, wave: int = 1) -> Node:
	_remove_files()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	await tree().process_frame
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	main.quits_app = false
	tree().root.add_child(main)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	game.playtest_log = PlaytestLog.new(LOG_PATH)
	game.score.path = BEST_PATH
	game.score.load_best()
	_real_economy = game.power_ups.economy
	game.power_ups.economy = _economy(pop, shrink, wave)
	ui.show_menu(game.best_score(), false)
	await step_physics(2)
	await _wait_until(func() -> bool: return ui.menu_accepts_input() and not main.transitioning())
	await _tap(game.get_viewport(), ui.menu_screen.play_button().get_global_rect().get_center())
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and game._held != null)
	await tree().process_frame
	game.power_ups.refresh_counts()
	return main


func _shut_down_main(main: Node) -> void:
	var game: Node2D = main.get_node("Game") as Node2D
	await step_physics(2)
	tree().paused = false
	game.power_ups.new_game()
	game.power_ups.economy = _real_economy
	WaveMeter.shared().reset()
	tree().root.remove_child(main)
	main.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


func _resize(size: Vector2i) -> void:
	tree().root.size = size
	await step_physics(4)
	await tree().process_frame
	await tree().process_frame


func _control(hud: HudScreen, unique_name: String) -> Control:
	return hud.get_node("%" + unique_name) as Control


func _centre(control: Control) -> Vector2:
	return control.get_global_rect().get_center()


## The ring around a waiting clownfish at its warning peak (the widest ring).
func _ring_outer_rect(game: Node2D, piece_size: int) -> Rect2:
	var ring: DropTimerRing = game._timer_ring
	var units: float = game.balance.radius_units(piece_size)
	var peak_width: float = ring.width_for(units) * (1.0 + UiTokens.RING_PULSE_GROW)
	var outline: float = float(UiTokens.RING_OUTLINE) * ring._px_scale
	var centre_radius: float = game.layout.px(units) + ring.gap_for(units) + peak_width * 0.5
	var outer: float = centre_radius + (peak_width + 2.0 * outline) * 0.5
	return Rect2(game.layout.centre_x - outer, game.layout.drop_y - outer, outer * 2.0, outer * 2.0)


func _score_peak_rect(hud: HudScreen) -> Rect2:
	var rect: Rect2 = _control(hud, "ScoreLabel").get_global_rect()
	var pivot: Vector2 = rect.get_center()
	return Rect2(pivot + (rect.position - pivot) * UiMotion.BUMP_PEAK, rect.size * UiMotion.BUMP_PEAK)


# --- Idle state: nothing armed, nothing showing -----------------------------------------

func test_at_rest_the_fan_is_shut_nothing_is_armed_and_no_pill_shows() -> bool:
	var machine: PowerUps = _machine()
	var hud: HudScreen = await _hud_with(machine)
	assert_true(not hud.fan_open(), "the fan is shut")
	for kind: String in PowerUps.KINDS:
		assert_true(not hud.slot(kind).visible, "%s is folded away" % kind)
		assert_true(not hud.slot(kind).is_armed(), "%s does not look armed" % kind)
	assert_true(not hud.hint_visible(), "no hint pill")
	assert_true(not hud.power_button().is_open(), "the button is not in its open look")
	_free_hud(hud)
	return true


func test_a_silent_disarm_never_leaves_an_armed_look_or_a_pill_behind() -> bool:
	var machine: PowerUps = _machine()
	var hud: HudScreen = await _hud_with(machine)
	await _open(hud)
	hud.slot(SHRINK).pressed.emit()
	assert_true(hud.slot(SHRINK).is_armed() and hud.hint_visible(), "Shrink is armed with its pill")
	# A new game (or Home) ends the arm without a signal.
	machine.new_game()
	await tree().process_frame
	await tree().process_frame
	assert_true(not hud.hint_visible(), "the pill is gone after a new game")
	for kind: String in PowerUps.KINDS:
		assert_true(not hud.slot(kind).is_armed(), "%s is not armed after a new game" % kind)
	assert_true(not hud.fan_open(), "the fan closed with the arm")
	_free_hud(hud)
	return true


func test_a_cancelled_arm_hides_the_pill_and_closes_the_fan() -> bool:
	var machine: PowerUps = _machine()
	var hud: HudScreen = await _hud_with(machine)
	await _open(hud)
	hud.slot(POP).pressed.emit()
	assert_true(hud.hint_visible(), "armed: the pill shows")
	assert_true(hud.fan_open(), "the fan stays open while armed")
	hud.slot(POP).pressed.emit()
	assert_true(not hud.hint_visible(), "cancelled: no pill")
	assert_true(not hud.fan_open(), "the fan closed")
	assert_true(not hud.slot(POP).is_armed(), "no armed look")
	_free_hud(hud)
	return true


# --- The button: ring, dot, dim --------------------------------------------------------

func test_the_button_ring_fills_in_twenty_steps_and_glows_gold_when_full() -> bool:
	var machine: PowerUps = _machine()
	var hud: HudScreen = await _hud_with(machine)
	var button: PowerUpButton = hud.power_button()
	hud.on_wave_changed(0, METER_MAX, false)
	assert_eq(button.ring_steps(), 0, "empty")
	hud.on_wave_changed(1, METER_MAX, false)
	assert_eq(button.ring_steps(), 1, "the first point shows a step")
	hud.on_wave_changed(20, METER_MAX, false)
	assert_eq(button.ring_steps(), 10, "half full is 10 of 20")
	hud.on_wave_changed(39, METER_MAX, false)
	assert_eq(button.ring_steps(), 19, "one short of full is 19, not full")
	assert_true(not button.is_meter_full() and not button.is_glowing(), "no glow yet")
	hud.on_wave_changed(METER_MAX, METER_MAX, true)
	assert_eq(button.ring_steps(), 20, "full is 20")
	assert_true(button.is_meter_full() and button.is_glowing(), "full: the gold glow runs")
	assert_eq(UiTokens.SLOT_GLOW_HZ, 2.0, "twice a second")
	assert_eq(UiTokens.SLOT_RING_WIDTH, 12, "the ring is 12 px")
	hud.on_wave_changed(0, METER_MAX, false)
	assert_eq(button.ring_steps(), 0, "the sweep empties it")
	assert_true(not button.is_glowing(), "and the glow stops")
	_free_hud(hud)
	return true


func test_the_button_glyph_is_icon_b_the_shell_basket() -> bool:
	assert_eq(PowerUpButton.ICON_PATH, "res://assets/icons/powerup_button/powerup_button_b_shell.svg", "icon B")
	assert_eq(PowerUpButton.ICON.resource_path, PowerUpButton.ICON_PATH, "the button loads icon B")
	assert_true(PowerUpButton.ICON.get_width() >= UiTokens.SLOT_ICON, "imported at least 104 px wide, sharp at 132")
	return true


## Phase 4 (phase4-screens.md 4.2 item 9, part 10; SOU-247): the fan's icons are the
## Phase 3 Shop icons; the button's icon above stays icon B.
func test_the_slot_icons_are_the_phase3_shop_icons() -> bool:
	var machine: PowerUps = _machine()
	var hud: HudScreen = await _hud_with(machine)
	var icons: Dictionary = {POP: "shop_icon_pop", SHRINK: "shop_icon_shrink", WAVE: "shop_icon_wave", PowerUpSlot.ASSIST: "shop_icon_pop"}
	for kind: String in icons:
		var icon: Texture2D = hud.slot(kind).icon_rect().texture
		assert_eq(icon.resource_path, "res://assets/ui/art/phase3/%s.png" % icons[kind], "%s: %s" % [kind, icons[kind]])
	_free_hud(hud)
	return true


func test_the_ring_follows_the_real_wave_meter() -> bool:
	var meter: WaveMeter = WaveMeter.shared()
	meter.reset()
	var machine: PowerUps = _machine()
	var hud: HudScreen = await _hud_with(machine)
	var button: PowerUpButton = hud.power_button()
	assert_eq(button.ring_steps(), 0, "a new game starts empty")
	for _merge: int in 3:
		meter.record_merge()
	assert_eq(meter.value, 6, "1 + 2 + 3 in one window")
	assert_eq(button.ring_steps(), 3, "6 of 40 is 3 steps")
	for _merge: int in 9:
		meter.record_merge()
	assert_true(meter.is_full(), "the meter is full")
	assert_true(button.is_meter_full() and button.is_glowing(), "the button glows")
	meter.reset()
	assert_eq(button.ring_steps(), 0, "a reset empties the ring")
	_free_hud(hud)
	return true


func test_the_dot_shows_with_any_power_up_and_the_button_dims_when_none_and_not_full() -> bool:
	var machine: PowerUps = _machine(0, 0, 0)
	var hud: HudScreen = await _hud_with(machine)
	var button: PowerUpButton = hud.power_button()
	hud.on_wave_changed(0, METER_MAX, false)
	assert_true(not button.dot_visible(), "no power-up owned: no dot")
	assert_true(button.is_dimmed() and is_equal_approx(button.button_alpha(), 0.4), "dimmed to 40 %")
	hud.on_wave_changed(METER_MAX, METER_MAX, true)
	assert_true(not button.is_dimmed() and button.button_alpha() == 1.0, "a full meter lights it even with none owned")
	hud.on_wave_changed(0, METER_MAX, false)
	machine.economy.store.power_ups[SHRINK] = 2
	machine.refresh_counts()
	assert_true(button.dot_visible(), "one owned: the dot shows")
	assert_true(not button.is_dimmed() and button.button_alpha() == 1.0, "and the button is bright")
	_free_hud(hud)
	return true


# --- The fan: open, close, place ------------------------------------------------------------

func test_the_fan_opens_above_the_button_in_order_and_closes_again() -> bool:
	var machine: PowerUps = _machine()
	var hud: HudScreen = await _hud_with(machine)
	hud.power_button().pressed.emit()
	assert_true(hud.fan_open(), "a tap on the button opens the fan")
	await _seconds(UiTokens.FAN_OPEN_S + 0.15)
	var button: Rect2 = hud.power_button().get_global_rect()
	var rects: Array[Rect2] = []
	for kind: String in PowerUps.KINDS:
		assert_true(hud.slot(kind).visible, "%s is shown" % kind)
		var rect: Rect2 = hud.slot(kind).get_global_rect()
		rects.append(rect)
		assert_true(rect.size.x >= SLOT_MIN and rect.size.y >= SLOT_MIN, "%s is at least 132 px" % kind)
		assert_true(rect.position.y + rect.size.y * 0.5 >= button.get_center().y - 1.0, "%s sits at or below the button's middle" % kind)
		assert_true(not rect.intersects(button), "%s does not cover the button" % kind)
	assert_true(rects[0].get_center().x < rects[1].get_center().x and rects[1].get_center().x < rects[2].get_center().x, "Pop left, Shrink down-left, Wave below")
	assert_true(absf(rects[2].get_center().x - button.get_center().x) < 1.0, "Wave is straight below the button")
	assert_true(absf(rects[0].get_center().y - button.get_center().y) < 1.0, "Pop is level with the button, to its left")
	assert_true(rects[0].get_center().y < rects[1].get_center().y and rects[1].get_center().y < rects[2].get_center().y, "the arc runs downward")
	assert_true(not rects[0].intersects(rects[1]) and not rects[1].intersects(rects[2]), "the slots do not overlap")
	hud.power_button().pressed.emit()
	assert_true(not hud.fan_open(), "a second tap closes it")
	await _seconds(UiTokens.FAN_OPEN_S + 0.15)
	for kind: String in PowerUps.KINDS:
		assert_true(not hud.slot(kind).visible, "%s is folded away again" % kind)
	_free_hud(hud)
	return true


func test_the_fan_does_not_open_while_the_tray_is_off_and_closes_when_it_goes_off() -> bool:
	var machine: PowerUps = _machine()
	var hud: HudScreen = await _hud_with(machine)
	machine.set_enabled(false)
	hud.power_button().pressed.emit()
	assert_true(not hud.fan_open(), "the tray is off (Pause, the celebration): the button does nothing")
	machine.set_enabled(true)
	await _open(hud)
	assert_true(hud.fan_open(), "open in play")
	machine.set_enabled(false)
	assert_true(not hud.fan_open(), "Pause or Game Over closes the fan")
	_free_hud(hud)
	return true


func test_back_cancels_an_arm_then_closes_the_fan_one_step_at_a_time() -> bool:
	var machine: PowerUps = _machine()
	var hud: HudScreen = await _hud_with(machine)
	assert_true(not hud.handle_back(), "nothing open or armed: Back is left for Pause")
	await _open(hud)
	assert_true(hud.handle_back(), "an open fan: Back closes it")
	assert_true(not hud.fan_open(), "closed")
	assert_true(not hud.handle_back(), "the next Back is left for Pause")
	await _open(hud)
	hud.slot(POP).pressed.emit()
	assert_true(hud.handle_back(), "armed: Back cancels the arm, and the fan with it")
	assert_true(not hud.fan_open() and not machine.is_armed() and not hud.hint_visible(), "one press, one step: all closed")
	assert_true(not hud.handle_back(), "then Back goes to Pause")
	_free_hud(hud)
	return true


func test_a_use_or_the_free_wave_or_a_timeout_closes_the_fan() -> bool:
	var machine: PowerUps = _machine()
	var hud: HudScreen = await _hud_with(machine)
	await _open(hud)
	hud.slot(POP).pressed.emit()
	var target: Piece = Piece.new()
	assert_true(machine.use_on(target), "Pop is used")
	target.free()
	assert_true(not hud.fan_open(), "a use closes the fan")
	await _open(hud)
	hud.slot(SHRINK).pressed.emit()
	machine.cancel(PowerUps.CancelReason.TIMEOUT)
	assert_true(not hud.fan_open(), "the arm timeout closes it")
	for _merge: int in 9:
		machine.meter.record_merge()
	await _open(hud)
	hud.slot(WAVE).pressed.emit()
	machine.set_sweeping(true)
	assert_true(not hud.fan_open(), "the free wave closes it when the sweep starts")
	_free_hud(hud)
	return true


# --- Slot looks: badge, dim, armed, shake, grey -----------------------------------------

func test_each_slot_shows_its_count_and_a_slot_with_none_left_dims_to_40_percent() -> bool:
	var machine: PowerUps = _machine(2, 0, 3)
	var hud: HudScreen = await _hud_with(machine)
	assert_eq(hud.slot(POP).badge_text(), "×2", "Pop badge")
	assert_eq(hud.slot(SHRINK).badge_text(), "×0", "Shrink badge")
	assert_eq(hud.slot(WAVE).badge_text(), "×3", "Wave badge")
	assert_true(hud.slot(SHRINK).is_dimmed(), "×0 is dimmed")
	assert_true(is_equal_approx(hud.slot(SHRINK).slot_alpha(), 0.4), "×0 slot is at 40 %")
	assert_eq(hud.slot(POP).slot_alpha(), 1.0, "a slot with items is opaque")
	machine.economy.use_power_up(POP)
	machine.refresh_counts()
	assert_eq(hud.slot(POP).badge_text(), "×1", "after a use")
	machine.economy.use_power_up(POP)
	machine.refresh_counts()
	assert_true(is_equal_approx(hud.slot(POP).slot_alpha(), 0.4), "×0 after the last use dims it")
	assert_true(UiTokens.SLOT_PLATE_ALPHA <= 0.7, "the glass plate is at most 70 % opaque")
	_free_hud(hud)
	return true


func test_arming_lifts_only_that_slot_12_px_and_the_arm_moves_with_a_tap_on_another() -> bool:
	var machine: PowerUps = _machine()
	var hud: HudScreen = await _hud_with(machine)
	await _open(hud)
	hud.slot(POP).pressed.emit()
	assert_true(hud.slot(POP).is_armed(), "Pop is armed")
	assert_true(not hud.slot(SHRINK).is_armed() and not hud.slot(WAVE).is_armed(), "only that slot")
	assert_eq(hud.hint_text(), "Tap a piece", "Pop's hint")
	await _seconds(UiTokens.SLOT_LIFT_S + 0.15)
	assert_eq(hud.slot(POP).body_offset().y, -LIFT, "lifted 12 px")
	hud.slot(SHRINK).pressed.emit()
	assert_true(hud.slot(SHRINK).is_armed() and not hud.slot(POP).is_armed(), "the arm moved to Shrink")
	await _seconds(UiTokens.SLOT_LIFT_S + 0.15)
	assert_eq(hud.slot(POP).body_offset().y, 0.0, "Pop is down")
	hud.slot(WAVE).pressed.emit()
	assert_eq(hud.hint_text(), "Tap again for wave", "Wave now: its own hint")
	assert_true(hud.fan_open(), "the fan is still open while armed")
	_free_hud(hud)
	return true


func test_a_slot_with_nothing_to_use_shakes_for_015_s_and_does_not_arm() -> bool:
	var machine: PowerUps = _machine(0, 1, 1)
	var hud: HudScreen = await _hud_with(machine)
	await _open(hud)
	var widest: float = 0.0
	hud.slot(POP).pressed.emit()
	assert_true(not hud.slot(POP).is_armed(), "×0 does not arm")
	assert_true(not hud.hint_visible(), "no pill")
	assert_true(hud.fan_open(), "the fan stays open")
	var started: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < int((PowerUps.REJECT_SHAKE_S + 0.1) * 1000.0):
		widest = maxf(widest, absf(hud.slot(POP).body_offset().x))
		await tree().process_frame
	assert_true(widest > 1.0, "the slot moved sideways (%.1f px)" % widest)
	assert_eq(hud.slot(POP).body_offset(), Vector2.ZERO, "and came to rest")
	_free_hud(hud)
	return true


func test_the_tray_greys_on_availability_and_only_the_wave_slot_during_a_sweep() -> bool:
	var machine: PowerUps = _machine()
	var hud: HudScreen = await _hud_with(machine)
	for kind: String in PowerUps.KINDS:
		assert_true(hud.slot(kind).is_slot_enabled(), "%s works in play" % kind)
	machine.set_sweeping(true)
	assert_true(hud.slot(POP).is_slot_enabled() and hud.slot(SHRINK).is_slot_enabled(), "a sweep leaves Pop and Shrink")
	assert_true(not hud.slot(WAVE).is_slot_enabled() and hud.slot(WAVE).slot_alpha() < 1.0, "the Wave slot is greyed in a sweep")
	machine.set_sweeping(false)
	assert_true(hud.slot(WAVE).is_slot_enabled(), "back after the sweep")
	machine.set_enabled(false)
	for kind: String in PowerUps.KINDS:
		assert_true(not hud.slot(kind).is_slot_enabled() and hud.slot(kind).slot_alpha() < 1.0, "%s greyed when the tray is off" % kind)
	assert_true(hud.power_button().button_alpha() < 1.0, "and the button too")
	machine.set_enabled(true)
	assert_eq(hud.slot(POP).slot_alpha(), 1.0, "back to normal")
	_free_hud(hud)
	return true


func test_a_tap_on_the_wave_slot_with_a_full_meter_asks_for_the_free_wave() -> bool:
	var machine: PowerUps = _machine(1, 1, 1)
	var hud: HudScreen = await _hud_with(machine)
	var requests: Array[int] = [0]
	machine.meter.wave_requested.connect(func() -> void: requests[0] += 1)
	for _merge: int in 9:
		machine.meter.record_merge()
	await _open(hud)
	hud.slot(WAVE).pressed.emit()
	assert_eq(requests[0], 1, "a full meter: one tap on the slot asks for a wave")
	assert_eq(machine.count(WAVE), 1, "and spends nothing")
	assert_true(not hud.slot(WAVE).is_armed(), "no arm")
	_free_hud(hud)
	return true


# --- Hint pill and toast slot -------------------------------------------------------------

func test_the_toast_slot_shows_content_unless_the_pill_is_up() -> bool:
	var machine: PowerUps = _machine()
	var hud: HudScreen = await _hud_with(machine)
	var content: Label = Label.new()
	content.text = "NEW"
	assert_true(hud.show_toast(content, 0.2), "with no pill the toast shows")
	assert_true(hud.toast_showing(), "it is on screen")
	assert_eq(content.mouse_filter, Control.MOUSE_FILTER_IGNORE, "it ignores touches")
	await _open(hud)
	hud.slot(POP).pressed.emit()
	assert_true(hud.hint_visible(), "the pill is up")
	var later: Label = Label.new()
	assert_true(not hud.show_toast(later, 0.2), "the pill wins: a toast is refused while it shows")
	machine.cancel(PowerUps.CancelReason.SLOT)
	await _seconds(UiTokens.TOAST_IN_S + 0.2 + UiTokens.TOAST_OUT_S + 0.3)
	assert_true(not hud.toast_showing(), "the toast ends by itself")
	assert_eq(hud.hint_rect(), hud.toast_rect(), "the pill and the toast share one box")
	_free_hud(hud)
	return true


func test_the_old_wave_bar_button_and_three_slot_tray_are_gone() -> bool:
	var machine: PowerUps = _machine()
	var hud: HudScreen = await _hud_with(machine)
	for node_name: String in ["WaveBox", "WaveMeter", "WaveButton", "WaveRow"]:
		assert_true(hud.find_child(node_name, true, false) == null, "%s was removed" % node_name)
	assert_true(hud.tray() is Control and not (hud.tray() is Container), "the tray is no longer a row")
	_free_hud(hud)
	return true


# --- On the main scene: layout, touches, target rings -----------------------------------

func test_the_button_the_fan_and_the_hint_pill_fit_at_the_three_phone_sizes() -> bool:
	var main: Node = await _boot_main()
	var game: Node2D = main.get_node("Game") as Node2D
	var hud: HudScreen = (main.get_node("Ui") as UiRoot).hud
	var original: Vector2i = tree().root.size
	hud.on_score_changed(12345678, 12345678)
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		var screen: Rect2 = game.get_viewport().get_visible_rect()
		var button: Rect2 = hud.power_button().get_global_rect()
		var porthole: Rect2 = _control(hud, "NextHolder").get_global_rect()
		var next: Rect2 = porthole.merge(_control(hud, "NextTag").get_global_rect())
		assert_eq(button.size, Vector2(BUTTON, BUTTON), "%s: the button is 132 x 132" % tag)
		assert_true(absf(button.get_center().x - porthole.get_center().x) < 1.0, "%s: centred under the Next porthole" % tag)
		assert_true(button.position.y >= next.end.y + 8.0, "%s: under the Next tag (%s, tag ends %.0f)" % [tag, button, next.end.y])
		assert_true(screen.encloses(button), "%s: on screen" % tag)
		var limit_y: float = game.layout.height_to_y(game.balance.get_float("limit_line_height"))
		var highest_limit_y: float = game.layout.height_to_y(130.0)
		assert_true(button.end.y < highest_limit_y, "%s: the closed button is above the limit line (button ends %.0f, line %.0f, highest tide %.0f)" % [tag, button.end.y, limit_y, highest_limit_y])
		var pool_above_line: Rect2 = Rect2(game.layout.left_x, game.layout.wall_top_y, game.layout.right_x - game.layout.left_x, limit_y - game.layout.wall_top_y)
		print("SOU-143 layout %s: button %s, limit line y %.0f (highest tide %.0f), pool walls from y %.0f to x %.0f, button overlaps the pool's box above the line: %s" % [tag, button, limit_y, highest_limit_y, game.layout.wall_top_y, game.layout.right_x, button.intersects(pool_above_line)])
		var ring: Rect2 = _ring_outer_rect(game, 4)
		var score: Rect2 = _score_peak_rect(hud)
		var best: Rect2 = _control(hud, "BestPanel").get_global_rect()
		var pause: Rect2 = hud.pause_button().get_global_rect()
		var others: Dictionary = {"Pause": pause, "Best": best, "Next": next, "score": score, "clownfish ring": ring, "hint pill": hud.hint_rect()}
		for name: String in others:
			assert_true(not button.intersects(others[name]), "%s: the closed button clears %s" % [tag, name])
		assert_true(not hud.slot(POP).visible, "%s: closed, no slot is shown" % tag)
		# Open: every slot is on screen, at least 132 px, and clear of the HUD.
		await _open(hud)
		for kind: String in PowerUps.KINDS:
			var rect: Rect2 = hud.slot(kind).get_global_rect()
			assert_true(screen.encloses(rect), "%s: %s on screen" % [tag, kind])
			assert_true(rect.size.x >= SLOT_MIN, "%s: %s at least 132 px" % [tag, kind])
			assert_true(rect.end.y < highest_limit_y, "%s: open %s stays above the limit line (ends %.0f)" % [tag, kind, rect.end.y])
			assert_true(not rect.intersects(button), "%s: open %s clears the button" % [tag, kind])
			for name: String in others:
				assert_true(not rect.intersects(others[name]), "%s: open %s clears %s %s" % [tag, kind, name, others[name]])
			print("SOU-143 layout %s: open %s %s" % [tag, kind, rect])
		hud.close_fan()
		await _seconds(UiTokens.FAN_OPEN_S + 0.15)
		var pill: Rect2 = hud.hint_rect()
		assert_eq(pill.size, Vector2(370, 106), "%s: the hint pill is 370 x 106" % tag)
		assert_true(absf(pill.position.x - 462.0) < 1.0 and absf(pill.position.y - 24.0) < 1.0, "%s: at x 462, y 24 (%s)" % [tag, pill])
		assert_true(pill.end.y <= 130.0 + 1.0, "%s: its lower edge is at y 130" % tag)
		for name: String in others:
			if name != "hint pill":
				assert_true(not pill.intersects(others[name]), "%s: the hint pill clears %s" % [tag, name])
		assert_eq(hud.toast_rect(), pill, "%s: the toast slot is the pill's box" % tag)
	tree().root.size = original
	await _shut_down_main(main)
	return true


func test_touches_on_the_button_and_slots_never_drop_and_an_outside_tap_only_closes_the_fan() -> bool:
	var main: Node = await _boot_main(1, 1, 1)
	var game: Node2D = main.get_node("Game") as Node2D
	var hud: HudScreen = (main.get_node("Ui") as UiRoot).hud
	var viewport: Viewport = game.get_viewport()
	var machine: PowerUps = game.power_ups
	var drops: int = game.drops
	assert_true(machine.is_enabled(), "the tray works in play")
	var button_centre: Vector2 = _centre(hud.power_button())
	assert_true(game.control_under(button_centre), "the game sees the button as a control")
	var pool_point: Vector2 = Vector2(game.layout.centre_x - 200.0, game.layout.floor_y - 600.0)
	assert_true(not game.control_under(pool_point), "the pool is no control while the fan is shut")
	await _tap(viewport, button_centre)
	assert_true(hud.fan_open(), "a real touch on the button opens the fan")
	assert_eq(game.drops, drops, "and drops nothing")
	await _seconds(UiTokens.FAN_OPEN_S + 0.15)
	assert_true(game.control_under(pool_point), "open and unarmed: the scrim takes the pool")
	await _tap(viewport, pool_point)
	assert_true(not hud.fan_open(), "a tap outside the slots closes the fan")
	assert_eq(game.drops, drops, "and drops nothing")
	assert_true(not game.control_under(pool_point), "after that the pool drops again")
	# Open again, tap a slot: arms through tap_slot, drops nothing, the fan stays.
	await _tap(viewport, button_centre)
	await _seconds(UiTokens.FAN_OPEN_S + 0.15)
	await _tap(viewport, _centre(hud.slot(POP)))
	assert_eq(machine.armed_kind, POP, "a touch on Pop arms it through tap_slot")
	assert_true(hud.slot(POP).is_armed() and hud.hint_visible() and hud.fan_open(), "slot lifted, pill shown, fan open")
	assert_eq(game.drops, drops, "no drop")
	assert_true(not game.control_under(pool_point), "armed: a tap in the pool goes to the game (pick or cancel)")
	# A tap on the button while armed cancels the arm and closes the fan.
	await _tap(viewport, button_centre)
	assert_eq(machine.armed_kind, PowerUps.NONE, "the button cancels the arm")
	assert_true(not hud.fan_open() and not hud.hint_visible(), "fan and pill closed")
	assert_eq(game.drops, drops, "still no drop")
	await _shut_down_main(main)
	return true


func test_android_back_closes_the_fan_before_it_opens_pause() -> bool:
	var main: Node = await _boot_main(1, 1, 1)
	var game: Node2D = main.get_node("Game") as Node2D
	var hud: HudScreen = (main.get_node("Ui") as UiRoot).hud
	hud.open_fan()
	await _seconds(UiTokens.FAN_OPEN_S + 0.1)
	main._on_back()
	assert_true(not hud.fan_open(), "the first Back closes the fan")
	assert_true(not tree().paused, "and does not pause")
	await tree().process_frame
	await tree().process_frame
	main._on_back()
	assert_true(tree().paused, "the next Back opens Pause")
	assert_true(game.power_ups.is_enabled() == false, "the tray is off under Pause")
	await _shut_down_main(main)
	return true


func test_pause_closes_an_open_fan() -> bool:
	var main: Node = await _boot_main(1, 1, 1)
	var game: Node2D = main.get_node("Game") as Node2D
	var hud: HudScreen = (main.get_node("Ui") as UiRoot).hud
	hud.open_fan()
	await _seconds(UiTokens.FAN_OPEN_S + 0.1)
	assert_true(hud.fan_open(), "open")
	game._set_paused(true)
	await tree().process_frame
	assert_true(not hud.fan_open(), "Pause closed it")
	game._set_paused(false)
	await _shut_down_main(main)
	return true


func test_a_full_meter_never_starts_a_wave_without_a_tap_on_the_wave_slot() -> bool:
	var main: Node = await _boot_main(1, 1, 1)
	var game: Node2D = main.get_node("Game") as Node2D
	var hud: HudScreen = (main.get_node("Ui") as UiRoot).hud
	var layout: PoolLayout = game.layout
	game._create_pool_piece(1, Vector2(layout.units_to_x(30.0), layout.height_to_y(game.balance.radius_units(1))), Vector2.ZERO)
	await step_physics(6)
	# Arm Pop and cancel it, then fill the meter: no sweep.
	hud.open_fan()
	await _seconds(UiTokens.FAN_OPEN_S + 0.1)
	hud.slot(POP).pressed.emit()
	hud.slot(POP).pressed.emit()
	for _merge: int in 9:
		game.wave.record_merge()
	assert_true(game.wave.is_full(), "the meter is full")
	await step_physics(40)
	assert_true(not game.is_sweeping(), "no sweep started by itself")
	assert_eq(game.wave_sweeps, 0, "none counted")
	assert_eq(game.wave.value, METER_MAX, "the meter stays full")
	assert_true(hud.power_button().is_glowing(), "the button only lights")
	assert_true(not hud.fan_open() and not hud.hint_visible(), "and nothing else shows")
	await _shut_down_main(main)
	return true


func test_valid_targets_pulse_a_white_ring_while_pop_or_shrink_is_armed() -> bool:
	var main: Node = await _boot_main(1, 1, 1)
	var game: Node2D = main.get_node("Game") as Node2D
	var hud: HudScreen = (main.get_node("Ui") as UiRoot).hud
	var layout: PoolLayout = game.layout
	var machine: PowerUps = game.power_ups
	var viewport: Viewport = game.get_viewport()
	var small: Piece = game._create_pool_piece(3, Vector2(layout.units_to_x(30.0), layout.height_to_y(game.balance.radius_units(3))), Vector2.ZERO)
	var large: Piece = game._create_pool_piece(5, Vector2(layout.units_to_x(70.0), layout.height_to_y(game.balance.radius_units(5))), Vector2.ZERO)
	await step_physics(6)
	assert_true(hud.target_ring_pieces().is_empty(), "no rings at rest")
	await _tap(viewport, _centre(hud.power_button()))
	await _seconds(UiTokens.FAN_OPEN_S + 0.15)
	await _tap(viewport, _centre(hud.slot(POP)))
	await _wait_until(func() -> bool: return not hud.target_ring_pieces().is_empty())
	var ringed: Array[Piece] = hud.target_ring_pieces()
	assert_true(ringed.has(small) and ringed.has(large), "both pieces carry a ring (%d)" % ringed.size())
	assert_eq(ringed.size(), game.power_up_targets(POP).size(), "exactly the valid targets")
	assert_true(not ringed.has(game._held), "never the waiting piece")
	machine.cancel(PowerUps.CancelReason.SLOT)
	await step_physics(2)
	assert_true(hud.target_ring_pieces().is_empty(), "the rings go when the arm ends")
	hud.open_fan()
	await _seconds(UiTokens.FAN_OPEN_S + 0.15)
	await _tap(viewport, _centre(hud.slot(SHRINK)))
	await _wait_until(func() -> bool: return not hud.target_ring_pieces().is_empty())
	assert_true(hud.target_ring_pieces().has(small), "Shrink rings the size 3 piece")
	machine.cancel(PowerUps.CancelReason.SLOT)
	hud.open_fan()
	await _seconds(UiTokens.FAN_OPEN_S + 0.15)
	await _tap(viewport, _centre(hud.slot(WAVE)))
	await step_physics(4)
	assert_eq(machine.armed_kind, WAVE, "Wave now is armed")
	assert_true(hud.target_ring_pieces().is_empty(), "Wave now has no target rings")
	await _shut_down_main(main)
	return true
