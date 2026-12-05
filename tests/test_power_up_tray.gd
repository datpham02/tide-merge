extends TestCase
## M2-09 (SOU-143): the power-up tray of m2-design.md 8.2 and 9.1: three slots
## (Pop, Shrink, Wave) at the bottom centre, the `×n` badges and the 40 % dim,
## the armed lift, the shake, the Wave slot's meter ring, the white rings on the
## valid targets, the hint pill and the toast slot. The slot visuals run on a
## stand-alone HUD bound to a test `PowerUps`; the layout, the touches and the
## target rings run on the real main scene at the three phone sizes. The save,
## the best score and the playtest log go to test files.

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const HUD_SCENE: String = "res://scenes/ui/hud/hud.tscn"
const PROGRESS_PATH: String = "user://test_power_up_tray_progress.cfg"
const LOG_PATH: String = "user://test_power_up_tray_log.csv"
const BEST_PATH: String = "user://test_power_up_tray_best.cfg"
const MAX_FRAMES: int = 500
const PHONE_SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]
const POP: String = PowerUps.POP
const SHRINK: String = PowerUps.SHRINK
const WAVE: String = PowerUps.WAVE
## Design values (8.2).
const SLOT: float = 150.0
const GAP: float = 20.0
const TRAY_WIDTH: float = 490.0
const BOTTOM_GAP: float = 24.0
const LIFT: float = 12.0
const METER_MAX: int = 40

var _real_economy: Economy = null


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


# --- Slot looks: badge, dim, armed, shake, ring -----------------------------------------

func test_each_slot_shows_its_count_and_a_slot_with_none_left_dims_to_40_percent() -> bool:
	var machine: PowerUps = _machine(2, 0, 3)
	var hud: HudScreen = await _hud_with(machine)
	assert_eq(hud.slot(POP).badge_text(), "×2", "Pop badge")
	assert_eq(hud.slot(SHRINK).badge_text(), "×0", "Shrink badge")
	assert_eq(hud.slot(WAVE).badge_text(), "×3", "Wave badge")
	assert_true(hud.slot(SHRINK).is_dimmed(), "×0 is dimmed")
	assert_true(is_equal_approx(hud.slot(SHRINK).slot_alpha(), 0.4), "×0 slot is at 40 %")
	assert_eq(hud.slot(POP).slot_alpha(), 1.0, "a slot with items is opaque")
	assert_true(not hud.slot(POP).is_dimmed() and not hud.slot(WAVE).is_dimmed(), "the others are not dimmed")
	# A purchase or a use changes the badge at once.
	machine.economy.use_power_up(POP)
	machine.refresh_counts()
	assert_eq(hud.slot(POP).badge_text(), "×1", "after a use")
	machine.economy.use_power_up(POP)
	machine.refresh_counts()
	assert_true(is_equal_approx(hud.slot(POP).slot_alpha(), 0.4), "×0 after the last use dims it")
	assert_true(UiTokens.SLOT_PLATE_ALPHA <= 0.7, "the glass plate is at most 70 % opaque")
	assert_eq(UiTokens.SLOT_DIM_ALPHA, 0.4, "the dim token is 40 %")
	_free_hud(hud)
	return true


func test_arming_lifts_the_slot_12_px_shows_the_hint_and_cancelling_puts_it_back() -> bool:
	var machine: PowerUps = _machine()
	var hud: HudScreen = await _hud_with(machine)
	assert_true(not hud.hint_visible(), "no hint at rest")
	hud.slot(POP).pressed.emit()
	assert_true(hud.slot(POP).is_armed(), "Pop is armed")
	assert_true(not hud.slot(SHRINK).is_armed() and not hud.slot(WAVE).is_armed(), "only that slot")
	assert_true(hud.hint_visible(), "the pill shows")
	assert_eq(hud.hint_text(), "Tap a piece", "Pop's hint")
	await _seconds(UiTokens.SLOT_LIFT_S + 0.15)
	assert_eq(hud.slot(POP).body_offset().y, -LIFT, "lifted 12 px")
	# The arm moves to another slot.
	hud.slot(SHRINK).pressed.emit()
	assert_true(hud.slot(SHRINK).is_armed() and not hud.slot(POP).is_armed(), "the arm moved to Shrink")
	assert_eq(hud.hint_text(), "Tap a piece", "Shrink's hint")
	# A second tap on the armed slot cancels.
	hud.slot(SHRINK).pressed.emit()
	assert_true(not hud.slot(SHRINK).is_armed(), "cancelled")
	assert_true(not hud.hint_visible(), "the pill hides")
	await _seconds(UiTokens.SLOT_LIFT_S + 0.15)
	assert_eq(hud.slot(SHRINK).body_offset().y, 0.0, "back down")
	assert_eq(hud.slot(POP).body_offset().y, 0.0, "Pop is down too")
	# Wave now: its own hint.
	hud.slot(WAVE).pressed.emit()
	assert_true(hud.slot(WAVE).is_armed(), "Wave is armed")
	assert_eq(hud.hint_text(), "Tap again for wave", "Wave's hint")
	# Android Back cancels it and hides the pill.
	assert_true(machine.handle_back(), "Back cancels the arm")
	assert_true(not hud.slot(WAVE).is_armed() and not hud.hint_visible(), "armed state and pill cleared")
	_free_hud(hud)
	return true


func test_a_use_ends_the_armed_state() -> bool:
	var machine: PowerUps = _machine()
	var hud: HudScreen = await _hud_with(machine)
	hud.slot(POP).pressed.emit()
	var target: Piece = Piece.new()
	assert_true(machine.use_on(target), "Pop is used on a piece")
	target.free()
	assert_true(not hud.slot(POP).is_armed(), "no longer armed")
	assert_true(not hud.hint_visible(), "pill hidden")
	assert_eq(hud.slot(POP).badge_text(), "×0", "the count fell")
	assert_true(is_equal_approx(hud.slot(POP).slot_alpha(), 0.4), "and the slot is dimmed")
	_free_hud(hud)
	return true


func test_a_slot_with_nothing_to_use_shakes_for_015_s_and_does_not_arm() -> bool:
	var machine: PowerUps = _machine(0, 1, 1)
	var hud: HudScreen = await _hud_with(machine)
	var widest: float = 0.0
	hud.slot(POP).pressed.emit()
	assert_true(not hud.slot(POP).is_armed(), "×0 does not arm")
	assert_true(not hud.hint_visible(), "no pill")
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
		assert_eq(hud.slot(kind).slot_alpha(), 1.0, "%s opaque" % kind)
	machine.set_sweeping(true)
	assert_true(hud.slot(POP).is_slot_enabled() and hud.slot(SHRINK).is_slot_enabled(), "a sweep leaves Pop and Shrink")
	assert_true(not hud.slot(WAVE).is_slot_enabled(), "the Wave slot is greyed in a sweep")
	assert_true(hud.slot(WAVE).slot_alpha() < 1.0, "and lighter")
	machine.set_sweeping(false)
	assert_true(hud.slot(WAVE).is_slot_enabled(), "back after the sweep")
	hud.slot(POP).pressed.emit()
	machine.set_enabled(false)
	for kind: String in PowerUps.KINDS:
		assert_true(not hud.slot(kind).is_slot_enabled(), "%s greyed when the tray is off" % kind)
		assert_true(hud.slot(kind).slot_alpha() < 1.0, "%s lighter" % kind)
	assert_true(not hud.slot(POP).is_armed() and not hud.hint_visible(), "turning the tray off cancelled the arm")
	machine.set_enabled(true)
	assert_eq(hud.slot(POP).slot_alpha(), 1.0, "and it is back to normal")
	_free_hud(hud)
	return true


func test_the_wave_ring_fills_in_twenty_steps_and_glows_gold_when_full() -> bool:
	var machine: PowerUps = _machine()
	var hud: HudScreen = await _hud_with(machine)
	var wave: PowerUpSlot = hud.slot(WAVE)
	hud.on_wave_changed(0, METER_MAX, false)
	assert_eq(wave.ring_steps(), 0, "empty")
	hud.on_wave_changed(1, METER_MAX, false)
	assert_eq(wave.ring_steps(), 1, "the first point shows a step")
	hud.on_wave_changed(20, METER_MAX, false)
	assert_eq(wave.ring_steps(), 10, "half full is 10 of 20")
	hud.on_wave_changed(39, METER_MAX, false)
	assert_eq(wave.ring_steps(), 19, "one short of full is 19, not full")
	assert_true(not wave.is_meter_full() and not wave.is_glowing(), "no glow yet")
	hud.on_wave_changed(METER_MAX, METER_MAX, true)
	assert_eq(wave.ring_steps(), 20, "full is 20")
	assert_true(wave.is_meter_full(), "full")
	assert_true(wave.is_glowing(), "the gold glow runs")
	assert_eq(UiTokens.SLOT_GLOW_HZ, 2.0, "twice a second")
	assert_eq(UiTokens.SLOT_RING_WIDTH, 12, "the ring is 12 px")
	hud.on_wave_changed(0, METER_MAX, false)
	assert_eq(wave.ring_steps(), 0, "the sweep empties it")
	assert_true(not wave.is_glowing(), "and the glow stops")
	for kind: String in [POP, SHRINK]:
		assert_eq(hud.slot(kind).ring_steps(), 0, "%s has no meter ring" % kind)
	_free_hud(hud)
	return true


func test_the_ring_follows_the_real_wave_meter() -> bool:
	var meter: WaveMeter = WaveMeter.shared()
	meter.reset()
	var machine: PowerUps = _machine()
	var hud: HudScreen = await _hud_with(machine)
	assert_eq(hud.slot(WAVE).ring_steps(), 0, "a new game starts empty")
	for _merge: int in 3:
		meter.record_merge()
	assert_eq(meter.value, 6, "1 + 2 + 3 in one window")
	assert_eq(hud.slot(WAVE).ring_steps(), 3, "6 of 40 is 3 steps")
	for _merge: int in 9:
		meter.record_merge()
	assert_true(meter.is_full(), "the meter is full")
	assert_true(hud.slot(WAVE).is_meter_full() and hud.slot(WAVE).is_glowing(), "the slot glows")
	meter.reset()
	assert_eq(hud.slot(WAVE).ring_steps(), 0, "a reset empties the ring")
	_free_hud(hud)
	return true


func test_a_tap_on_the_wave_slot_with_a_full_meter_asks_for_the_free_wave() -> bool:
	var machine: PowerUps = _machine(1, 1, 1)
	var hud: HudScreen = await _hud_with(machine)
	var requests: Array[int] = [0]
	machine.meter.wave_requested.connect(func() -> void: requests[0] += 1)
	for _merge: int in 9:
		machine.meter.record_merge()
	hud.slot(WAVE).pressed.emit()
	assert_eq(requests[0], 1, "a full meter: one tap asks for a wave")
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


func test_the_old_wave_bar_and_button_are_gone() -> bool:
	var machine: PowerUps = _machine()
	var hud: HudScreen = await _hud_with(machine)
	for node_name: String in ["WaveBox", "WaveMeter", "WaveButton", "WaveRow"]:
		assert_true(hud.find_child(node_name, true, false) == null, "%s was removed" % node_name)
	_free_hud(hud)
	return true


# --- On the main scene: layout, touches, target rings -----------------------------------

func test_the_tray_and_the_hint_pill_fit_at_the_three_phone_sizes_without_collisions() -> bool:
	var main: Node = await _boot_main()
	var game: Node2D = main.get_node("Game") as Node2D
	var hud: HudScreen = (main.get_node("Ui") as UiRoot).hud
	var original: Vector2i = tree().root.size
	hud.show_tilt_buttons(true)
	hud.on_score_changed(12345678, 12345678)
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		var screen: Rect2 = game.get_viewport().get_visible_rect()
		var slots: Array[Rect2] = []
		var union: Rect2 = Rect2()
		for kind: String in PowerUps.KINDS:
			var rect: Rect2 = hud.slot(kind).get_global_rect()
			slots.append(rect)
			union = rect if kind == POP else union.merge(rect)
			assert_eq(rect.size, Vector2(SLOT, SLOT), "%s: %s is 150 x 150" % [tag, kind])
			assert_true(rect.size.x >= UiTokens.TOUCH_MIN, "%s: above the touch minimum" % tag)
		assert_eq(slots[1].position.x - slots[0].end.x, GAP, "%s: 20 px between Pop and Shrink" % tag)
		assert_eq(slots[2].position.x - slots[1].end.x, GAP, "%s: 20 px between Shrink and Wave" % tag)
		assert_eq(union.size.x, TRAY_WIDTH, "%s: 490 px wide" % tag)
		assert_true(absf(union.get_center().x - screen.get_center().x) < 1.0, "%s: bottom centre (%s)" % [tag, union])
		assert_true(absf(union.end.y - (screen.end.y - BOTTOM_GAP)) < 1.0, "%s: 24 px above the bottom edge (%s)" % [tag, union])
		assert_true(screen.encloses(union), "%s: on screen" % tag)
		var left_tilt: Rect2 = _control(hud, "TiltLeftButton").get_global_rect()
		var right_tilt: Rect2 = _control(hud, "TiltRightButton").get_global_rect()
		assert_true(union.position.x - left_tilt.end.x >= 90.0, "%s: 90 px or more from the left tilt button" % tag)
		assert_true(right_tilt.position.x - union.end.x >= 90.0, "%s: 90 px or more from the right tilt button" % tag)
		var next: Rect2 = _control(hud, "NextHolder").get_global_rect().merge(_control(hud, "NextTag").get_global_rect())
		var ring: Rect2 = _ring_outer_rect(game, 4)
		var score: Rect2 = _score_peak_rect(hud)
		var best: Rect2 = _control(hud, "BestPanel").get_global_rect()
		var pause: Rect2 = hud.pause_button().get_global_rect()
		var others: Dictionary = {"Pause": pause, "Best": best, "Next": next, "score": score, "clownfish ring": ring, "tilt left": left_tilt, "tilt right": right_tilt}
		for name: String in others:
			assert_true(not union.intersects(others[name]), "%s: the tray clears %s" % [tag, name])
		var pill: Rect2 = hud.hint_rect()
		assert_eq(pill.size, Vector2(370, 106), "%s: the hint pill is 370 x 106" % tag)
		assert_true(absf(pill.position.x - 462.0) < 1.0 and absf(pill.position.y - 24.0) < 1.0, "%s: at x 462, y 24 (%s)" % [tag, pill])
		assert_true(pill.end.y <= 130.0 + 1.0, "%s: its lower edge is at y 130" % tag)
		for name: String in others:
			assert_true(not pill.intersects(others[name]), "%s: the hint pill clears %s %s" % [tag, name, others[name]])
		assert_true(pill.position.x - best.end.x >= 8.0 and next.position.x - pill.end.x >= 8.0, "%s: between Best and Next" % tag)
		assert_eq(hud.toast_rect(), pill, "%s: the toast slot is the pill's box" % tag)
	tree().root.size = original
	await _shut_down_main(main)
	return true


func test_a_touch_on_a_slot_calls_tap_slot_and_never_drops() -> bool:
	var main: Node = await _boot_main(1, 1, 1)
	var game: Node2D = main.get_node("Game") as Node2D
	var hud: HudScreen = (main.get_node("Ui") as UiRoot).hud
	var viewport: Viewport = game.get_viewport()
	var machine: PowerUps = game.power_ups
	var drops: int = game.drops
	assert_true(machine.is_enabled(), "the tray works in play")
	for kind: String in PowerUps.KINDS:
		var centre: Vector2 = hud.slot(kind).get_global_rect().get_center()
		assert_true(game.control_under(centre), "the game sees %s as a control" % kind)
	var pop_centre: Vector2 = hud.slot(POP).get_global_rect().get_center()
	await _tap(viewport, pop_centre)
	assert_eq(machine.armed_kind, POP, "a touch on Pop arms it through tap_slot")
	assert_true(hud.slot(POP).is_armed() and hud.hint_visible(), "slot lifted, pill shown")
	assert_eq(game.drops, drops, "and drops nothing")
	await _tap(viewport, pop_centre)
	assert_eq(machine.armed_kind, PowerUps.NONE, "a second touch cancels")
	assert_eq(game.drops, drops, "still no drop")
	await _tap(viewport, hud.slot(WAVE).get_global_rect().get_center())
	assert_eq(machine.armed_kind, WAVE, "a touch on Wave (meter not full, ×1) arms Wave now")
	assert_eq(hud.hint_text(), "Tap again for wave", "with its hint")
	assert_eq(game.drops, drops, "no drop")
	machine.cancel(PowerUps.CancelReason.SLOT)
	# The gap between two slots and the side of the tray are no control: a tap there still drops.
	var pop_rect: Rect2 = hud.slot(POP).get_global_rect()
	var gap_point: Vector2 = Vector2(pop_rect.end.x + GAP * 0.5, pop_rect.get_center().y)
	assert_true(not game.control_under(gap_point), "the gap between slots is not a control")
	var beside: Vector2 = Vector2(pop_rect.position.x - 60.0, pop_rect.get_center().y)
	assert_true(not game.control_under(beside), "beside the tray a tap still drops")
	assert_true(not game.control_under(hud.hint_rect().get_center()), "the hint pill ignores touches")
	await _shut_down_main(main)
	return true


func test_the_slots_do_not_play_a_sound_of_their_own() -> bool:
	var main: Node = await _boot_main(1, 1, 1)
	var game: Node2D = main.get_node("Game") as Node2D
	var hud: HudScreen = (main.get_node("Ui") as UiRoot).hud
	for kind: String in PowerUps.KINDS:
		var slot_node: PowerUpSlot = hud.slot(kind)
		var wired: bool = false
		for connection: Dictionary in slot_node.pressed.get_connections():
			var callable: Callable = connection["callable"]
			if callable.get_object() != slot_node:
				wired = true
		assert_true(not wired, "%s's pressed signal has no listener outside the slot (no ui_tap)" % kind)
	assert_eq(game.drops, 0, "nothing dropped")
	await _shut_down_main(main)
	return true


func test_valid_targets_pulse_a_white_ring_while_pop_or_shrink_is_armed() -> bool:
	var main: Node = await _boot_main(1, 1, 1)
	var game: Node2D = main.get_node("Game") as Node2D
	var hud: HudScreen = (main.get_node("Ui") as UiRoot).hud
	var layout: PoolLayout = game.layout
	var machine: PowerUps = game.power_ups
	var small: Piece = game._create_pool_piece(3, Vector2(layout.units_to_x(30.0), layout.height_to_y(game.balance.radius_units(3))), Vector2.ZERO)
	var large: Piece = game._create_pool_piece(5, Vector2(layout.units_to_x(70.0), layout.height_to_y(game.balance.radius_units(5))), Vector2.ZERO)
	await step_physics(6)
	assert_true(hud.target_ring_pieces().is_empty(), "no rings at rest")
	await _tap(game.get_viewport(), hud.slot(POP).get_global_rect().get_center())
	await _wait_until(func() -> bool: return not hud.target_ring_pieces().is_empty())
	var ringed: Array[Piece] = hud.target_ring_pieces()
	assert_true(ringed.has(small) and ringed.has(large), "both pieces carry a ring (%d)" % ringed.size())
	assert_eq(ringed.size(), game.power_up_targets(POP).size(), "exactly the valid targets")
	assert_true(not ringed.has(game._held), "never the waiting piece")
	machine.cancel(PowerUps.CancelReason.SLOT)
	await step_physics(2)
	assert_true(hud.target_ring_pieces().is_empty(), "the rings go when the arm ends")
	# Shrink: sizes 2 to 9 are valid (3 and 5); Wave now shows no rings.
	await _tap(game.get_viewport(), hud.slot(SHRINK).get_global_rect().get_center())
	await _wait_until(func() -> bool: return not hud.target_ring_pieces().is_empty())
	assert_true(hud.target_ring_pieces().has(small), "Shrink rings the size 3 piece")
	machine.cancel(PowerUps.CancelReason.SLOT)
	await _tap(game.get_viewport(), hud.slot(WAVE).get_global_rect().get_center())
	await step_physics(4)
	assert_eq(machine.armed_kind, WAVE, "Wave now is armed")
	assert_true(hud.target_ring_pieces().is_empty(), "Wave now has no target rings")
	await _shut_down_main(main)
	return true
