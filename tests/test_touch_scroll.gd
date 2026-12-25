extends TestCase
## SOU-218: finger drag scrolling on a phone. Real fingers through the engine's
## input path (`Input.parse_input_event` of `InputEventScreenTouch` and
## `InputEventScreenDrag`, turned into mouse events by the project's default
## `emulate_mouse_from_touch`), at 1080 x 1920:
## - the Ranking list follows the finger 1:1, glides on after a flick (one step
##   per drawn frame, not per physics tick), and a drag rebuilds and redraws no row;
## - the Skins card strip scrolls on a swipe across the cards (the cards are
##   buttons), a swipe selects no card, and a short tap still selects one.
## Each drag also runs with `Input.emulate_touch_from_mouse` on, which makes
## `DisplayServer.is_touchscreen_available()` true as on a phone, so the engine's
## own ScrollContainer touch drag would run too: the scroll must stay 1:1, not 2:1.
##
## SOU-219: the same `DragScroll` (now `scripts/ui/common/`) on Settings, the
## Aquarium strip, the Level map (Climb and Events) and the Ocean Book (a full book
## on a short screen). For each: nothing in the list stops the press, a swipe that
## starts on a button scrolls 1:1 past the dead zone and presses nothing, a flick
## glides on once per drawn frame, and a short tap still presses the button.

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const PHONE: Vector2i = Vector2i(1080, 1920)
const STEP: float = 40.0
const STEPS: int = 6

var _progress_path: String = TestCase.unique_user_path("test_touch_scroll_progress.cfg")
var _settings_path: String = TestCase.unique_user_path("test_touch_scroll_settings.cfg")
var _ui: UiRoot = null
var _economy: Economy = null
var _original_size: Vector2i = Vector2i.ZERO
var _draws: int = 0
var _sorts: int = 0


# --- Helpers -------------------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_settings_path))


func _start() -> void:
	_remove_files()
	var stub: LeaderboardServiceStub = LeaderboardServiceStub.new()
	stub.open_panel = false
	stub.set_mode(LeaderboardServiceStub.Mode.SIGNED_IN)
	LeaderboardService.set_shared(stub)
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
	store.starter_granted = true
	store.leaderboard_opted_in = true
	store.save()
	_economy = Economy.new(store, balance)
	_economy.grant_start_inventory()
	_ui = (load(UI_SCENE) as PackedScene).instantiate() as UiRoot
	_ui.setup(SettingsStore.load_from(_settings_path), null, _economy)
	_original_size = tree().root.size
	tree().root.add_child(_ui)
	tree().root.size = PHONE
	await _frames(4)


func _stop() -> bool:
	Input.emulate_touch_from_mouse = false
	tree().root.size = _original_size
	if _ui != null:
		_ui.ranking_screen.close()
		tree().root.remove_child(_ui)
		_ui.free()
		_ui = null
	await _frames(2)
	LeaderboardService.set_shared(null)
	_remove_files()
	return true


func _frames(count: int) -> void:
	for _frame: int in count:
		await tree().process_frame


func _open_ranking() -> RankingScreen:
	_ui.show_menu(1000, false)
	for _frame: int in range(90):
		if _ui.menu_accepts_input():
			break
		await step_physics(1)
	_ui.menu_screen.leaderboard_button().pressed.emit()
	await tree().create_timer(UiMotion.POP_TIME + 0.2).timeout
	await _frames(3)
	return _ui.ranking_screen


## Skins on the Effects chip (five cards: wider than the strip at 1080 px).
func _open_skins() -> SkinsScreen:
	_ui.open_skins()
	await step_physics(24)
	await _frames(2)
	var screen: SkinsScreen = _ui.skins_screen
	screen.select_category(SkinCatalog.CATEGORY_MERGE_EFFECT)
	await tree().create_timer(UiMotion.POP_TIME + 0.2).timeout
	await _frames(3)
	return screen


## One finger event through the engine; it lands on the next main-loop step.
func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	await tree().process_frame
	await tree().process_frame


func _touch(at: Vector2, pressed: bool) -> void:
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = pressed
	touch.position = tree().root.get_final_transform() * at
	await _send(touch)


func _move(at: Vector2, step: Vector2) -> void:
	var transform: Transform2D = tree().root.get_final_transform()
	var drag: InputEventScreenDrag = InputEventScreenDrag.new()
	drag.index = 0
	drag.position = transform * at
	drag.relative = transform.basis_xform(step)
	await _send(drag)


## Presses at `from` and moves `steps` times by `step` (canvas pixels), calling
## `each` (with the step number, from 1) after every move. Returns the finger's
## last position; it stays down.
func _drag(from: Vector2, step: Vector2, steps: int, each: Callable) -> Vector2:
	await _touch(from, true)
	var at: Vector2 = from
	for index: int in range(steps):
		at += step
		await _move(at, step)
		each.call(index + 1)
	return at


## A short tap: press, a few pixels of finger jitter, lift.
func _tap(at: Vector2) -> void:
	await _touch(at, true)
	await _move(at + Vector2(3.0, 2.0), Vector2(3.0, 2.0))
	await _touch(at + Vector2(3.0, 2.0), false)


func _count_draws(item: CanvasItem) -> void:
	item.draw.connect(func() -> void: _draws += 1)
	for child: Node in item.get_children():
		if child is CanvasItem:
			_count_draws(child as CanvasItem)


# --- Ranking -------------------------------------------------------------------------

func test_the_ranking_list_follows_a_finger_one_to_one_with_and_without_touch_emulation() -> bool:
	await _start()
	var screen: RankingScreen = await _open_ranking()
	var list: ScrollContainer = screen.list()
	# SOU-237 (phase3-design.md 7.3, R20): ranks 1 to 3 stand on the podium at the head of
	# the list, so the stub's 20 rows are the podium and 17 list rows (was 20 list rows).
	assert_eq(screen.list_rows().size(), 17, "the stub's 20 rows are shown (3 on the podium)")
	var centre: Vector2 = list.get_global_rect().get_center()
	for emulate: bool in [false, true]:
		Input.emulate_touch_from_mouse = emulate
		var tag: String = "touchscreen %s" % DisplayServer.is_touchscreen_available()
		list.scroll_vertical = 0
		await _frames(2)
		var each: Callable = func(index: int) -> void:
			assert_eq(list.scroll_vertical, int(STEP) * index, "%s: after %d px up the list scrolled %d px" % [tag, int(STEP) * index, int(STEP) * index])
		var at: Vector2 = await _drag(centre, Vector2(0.0, -STEP), STEPS, each)
		assert_true(screen.list_drag().is_dragging(), "%s: the drag is the list's own" % tag)
		# Back down with the finger still on the list: it follows the other way too.
		await _move(at + Vector2(0.0, STEP), Vector2(0.0, STEP))
		assert_eq(list.scroll_vertical, int(STEP) * (STEPS - 1), "%s: a move back down scrolls back" % tag)
		await tree().create_timer(0.15, true, false, true).timeout
		await _touch(at + Vector2(0.0, STEP), false)
		assert_true(not screen.list_drag().is_gliding(), "%s: a finger that rested before the lift does not fling" % tag)
		assert_eq(list.scroll_vertical, int(STEP) * (STEPS - 1), "%s: and the list stays where the finger left it" % tag)
	return await _stop()


func test_a_flick_glides_on_once_per_drawn_frame_and_comes_to_rest() -> bool:
	await _start()
	var screen: RankingScreen = await _open_ranking()
	var list: ScrollContainer = screen.list()
	var scroller: DragScroll = screen.list_drag()
	var centre: Vector2 = list.get_global_rect().get_center()
	var at: Vector2 = await _drag(centre, Vector2(0.0, -STEP), 3, func(_index: int) -> void: pass)
	var lifted_at: int = list.scroll_vertical
	await _touch(at, false)
	assert_true(scroller.is_gliding(), "a flick glides on after the lift")
	assert_true(scroller.is_processing() and not scroller.is_physics_processing(), "the glide steps with the drawn frames, not the physics ticks")
	var previous: float = list.get_v_scroll_bar().value
	var moved_frames: int = 0
	for _frame: int in range(5):
		await tree().process_frame
		var now: float = list.get_v_scroll_bar().value
		if now > previous:
			moved_frames += 1
		previous = now
	assert_eq(moved_frames, 5, "the glide moves the list on every drawn frame")
	assert_true(list.scroll_vertical > lifted_at, "the list went on past where the finger lifted (%d > %d)" % [list.scroll_vertical, lifted_at])
	for _frame: int in range(4000):
		if not scroller.is_gliding():
			break
		await tree().process_frame
	assert_true(not scroller.is_gliding() and not scroller.is_processing(), "the glide comes to rest and stops processing")
	var bar: ScrollBar = list.get_v_scroll_bar()
	assert_true(bar.value >= 0.0 and bar.value <= bar.max_value - bar.page + 0.5, "inside the list's ends")
	# A press stops a glide where it is.
	list.scroll_vertical = 0
	await _drag(centre, Vector2(0.0, -STEP), 3, func(_index: int) -> void: pass)
	await _touch(centre + Vector2(0.0, -STEP * 3.0), false)
	await _touch(centre, true)
	assert_true(not scroller.is_gliding(), "a new press stops the glide")
	var held: int = list.scroll_vertical
	await _frames(5)
	assert_eq(list.scroll_vertical, held, "and the list holds still under the finger")
	await _touch(centre, false)
	return await _stop()


## The per-frame cost of a drag: no row is rebuilt, re-laid out or redrawn, and
## the screen does not redraw the model; only the list's offset changes.
func test_a_drag_rebuilds_relays_and_redraws_no_row() -> bool:
	await _start()
	var screen: RankingScreen = await _open_ranking()
	var list: ScrollContainer = screen.list()
	var rows: Array[RankingRow] = screen.list_rows().duplicate()
	var rows_box: Control = rows[0].get_parent() as Control
	await _frames(30)
	_draws = 0
	_sorts = 0
	for row: RankingRow in rows:
		_count_draws(row)
	rows_box.sort_children.connect(func() -> void: _sorts += 1)
	var caption: String = screen.caption_text()
	var centre: Vector2 = list.get_global_rect().get_center()
	var at: Vector2 = await _drag(centre, Vector2(0.0, -STEP), STEPS, func(_index: int) -> void: pass)
	assert_eq(list.scroll_vertical, int(STEP) * STEPS, "the list scrolled with the finger")
	assert_eq(_draws, 0, "no row, label or medal redrew during the drag")
	assert_eq(_sorts, 0, "the rows were not laid out again during the drag")
	assert_eq(rows_box.get_child_count(), rows.size(), "no row was added or removed")
	var same: bool = true
	for index: int in range(rows.size()):
		same = same and is_instance_valid(rows[index]) and screen.list_rows()[index] == rows[index]
	assert_true(same, "the same row nodes are shown (no rebuild)")
	assert_eq(screen.caption_text(), caption, "the screen kept its state")
	await _touch(at, false)
	return await _stop()


# --- Skins ---------------------------------------------------------------------------

func test_the_skins_strip_scrolls_on_a_swipe_across_the_cards() -> bool:
	await _start()
	var screen: SkinsScreen = await _open_skins()
	var strip: ScrollContainer = screen.strip()
	var cards: Array[SkinCard] = screen.cards()
	assert_eq(cards.size(), 5, "the Effects chip has five cards")
	var content: Control = cards[0].get_parent() as Control
	assert_true(content.size.x > strip.size.x, "they are wider than the strip (%.0f > %.0f)" % [content.size.x, strip.size.x])
	for card: SkinCard in cards:
		assert_eq(card.mouse_filter, Control.MOUSE_FILTER_PASS, "%s lets the drag through to the strip" % card.name)
	var selected: String = screen.selected_skin()
	var picked: Array[String] = []
	screen.skin_selected.connect(func(id: String) -> void: picked.append(id))
	var deadzone: int = strip.scroll_deadzone
	assert_eq(deadzone, UiTokens.AQUA_SWIPE_DEADZONE, "the strip keeps the aquarium's swipe dead zone")
	for emulate: bool in [false, true]:
		Input.emulate_touch_from_mouse = emulate
		var tag: String = "touchscreen %s" % DisplayServer.is_touchscreen_available()
		strip.scroll_horizontal = 0
		await _frames(2)
		var from: Vector2 = cards[1].get_global_rect().get_center()
		var each: Callable = func(index: int) -> void:
			var expected: int = maxi(int(STEP) * index - deadzone, 0)
			assert_eq(strip.scroll_horizontal, expected, "%s: a swipe of %d px left scrolls the strip %d px" % [tag, int(STEP) * index, expected])
		var at: Vector2 = await _drag(from, Vector2(-STEP, 0.0), STEPS, each)
		assert_true(not cards[1].button_pressed and cards[1].get_draw_mode() != BaseButton.DRAW_PRESSED, "%s: the card under the finger is no longer drawn pressed" % tag)
		await tree().create_timer(0.15, true, false, true).timeout
		await _touch(at, false)
		assert_eq(strip.scroll_horizontal, int(STEP) * STEPS - deadzone, "%s: the strip stays where the finger left it" % tag)
		assert_eq(screen.selected_skin(), selected, "%s: a swipe selects no card" % tag)
		assert_eq(picked.size(), 0, "%s: no card was picked" % tag)
	# A swipe the other way scrolls back.
	var back_from: Vector2 = cards[2].get_global_rect().get_center()
	var back_at: Vector2 = await _drag(back_from, Vector2(STEP, 0.0), STEPS, func(_index: int) -> void: pass)
	assert_eq(strip.scroll_horizontal, 0, "a swipe right scrolls back to the start")
	await _touch(back_at, false)
	return await _stop()


func test_a_short_tap_on_a_card_still_selects_it_also_after_a_swipe() -> bool:
	await _start()
	var screen: SkinsScreen = await _open_skins()
	var strip: ScrollContainer = screen.strip()
	var cards: Array[SkinCard] = screen.cards()
	Input.emulate_touch_from_mouse = true
	var coins: int = _economy.coins()
	var target: SkinCard = cards[2]
	assert_true(target.skin_id != screen.selected_skin(), "the third card is not the selected one yet")
	await _tap(target.get_global_rect().get_center())
	assert_eq(screen.selected_skin(), target.skin_id, "a short tap (3 px of jitter) selects the card")
	# Swipe to the end, then tap the last card where it now is.
	var at: Vector2 = await _drag(cards[1].get_global_rect().get_center(), Vector2(-STEP, 0.0), 12, func(_index: int) -> void: pass)
	await _touch(at, false)
	for _frame: int in range(4000):
		if not screen.strip_drag().is_gliding():
			break
		await tree().process_frame
	assert_true(strip.scroll_horizontal > 0, "the strip scrolled")
	var last: SkinCard = cards[cards.size() - 1]
	var rect: Rect2 = last.get_global_rect()
	assert_true(strip.get_global_rect().encloses(rect), "the last card is in view after the swipe")
	await _tap(rect.get_center())
	assert_eq(screen.selected_skin(), last.skin_id, "a tap on the scrolled card selects it")
	assert_eq(_economy.coins(), coins, "a tap never buys")
	return await _stop()


# --- SOU-219: the shared checks ----------------------------------------------------------

func _bar(scroll: ScrollContainer) -> ScrollBar:
	var vertical: bool = scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED
	return scroll.get_v_scroll_bar() if vertical else scroll.get_h_scroll_bar()


func _room(scroll: ScrollContainer) -> float:
	var bar: ScrollBar = _bar(scroll)
	return bar.max_value - bar.page


## The scroll axis part of `step`.
func _along(scroll: ScrollContainer, step: Vector2) -> float:
	return step.y if scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED else step.x


func _set_scroll(scroll: ScrollContainer, value: float) -> void:
	_bar(scroll).value = value
	await _frames(2)


## The names of the controls under `root` that stop the mouse (a press there never
## reaches the scroll container).
func _stoppers(root: Node) -> Array[String]:
	var found: Array[String] = []
	for node: Node in root.find_children("*", "Control", true, false):
		if (node as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
			found.append(String(node.name))
	return found


## Nothing in the list stops a press, and the list has its own `DragScroll`.
func _check_list_passes(tag: String, scroll: ScrollContainer, drag: DragScroll) -> void:
	assert_true(drag != null and DragScroll.of(scroll) == drag, "%s: the list has its DragScroll" % tag)
	var content: Node = scroll.get_child(0)
	var stoppers: Array[String] = _stoppers(content)
	assert_eq(stoppers.size(), 0, "%s: nothing in the list stops a press (%s)" % [tag, ", ".join(stoppers)])


## A swipe of `STEPS` x `step` from `from` (on `button`), with and without touch
## emulation, from the start of the list: the list follows 1:1 past the dead zone,
## stays where a rested finger lifts, and `button` is never pressed.
func _check_swipe(tag: String, scroll: ScrollContainer, drag: DragScroll, button: BaseButton, step: Vector2) -> void:
	var presses: Array[int] = [0]
	var count: Callable = func() -> void: presses[0] += 1
	button.pressed.connect(count)
	var was_on: bool = button.button_pressed
	var deadzone: float = float(scroll.scroll_deadzone)
	var along: float = _along(scroll, step)
	var bar: ScrollBar = _bar(scroll)
	assert_true(_room(scroll) > absf(along) * STEPS, "%s: the list overflows (%.0f px to scroll)" % [tag, _room(scroll)])
	for emulate: bool in [false, true]:
		Input.emulate_touch_from_mouse = emulate
		var where: String = "%s, touchscreen %s" % [tag, DisplayServer.is_touchscreen_available()]
		await _set_scroll(scroll, 0.0)
		var from: Vector2 = button.get_global_rect().get_center()
		var each: Callable = func(index: int) -> void:
			var moved: float = maxf(absf(along) * float(index) - deadzone, 0.0)
			assert_true(absf(bar.value - moved) < 0.51, "%s: after %d px the list scrolled %.1f px (expected %.0f)" % [where, int(absf(along)) * index, bar.value, moved])
		var at: Vector2 = await _drag(from, step, STEPS, each)
		assert_true(drag.is_dragging(), "%s: the drag is the list's own" % where)
		await tree().create_timer(0.15, true, false, true).timeout
		await _touch(at, false)
		assert_true(not drag.is_gliding(), "%s: a finger that rested before the lift does not fling" % where)
		var expected: float = absf(along) * STEPS - deadzone
		assert_true(absf(bar.value - expected) < 0.51, "%s: the list stays where the finger left it (%.1f, expected %.0f)" % [where, bar.value, expected])
		assert_eq(presses[0], 0, "%s: the swipe pressed nothing" % where)
		assert_eq(button.button_pressed, was_on, "%s: the button kept its state" % where)
	button.pressed.disconnect(count)


## A flick from `button`: the list glides on after the lift, one step per drawn frame
## (not per physics tick), and comes to rest inside its ends.
func _check_glide(tag: String, scroll: ScrollContainer, drag: DragScroll, button: BaseButton, step: Vector2) -> void:
	Input.emulate_touch_from_mouse = true
	await _set_scroll(scroll, 0.0)
	var bar: ScrollBar = _bar(scroll)
	var at: Vector2 = await _drag(button.get_global_rect().get_center(), step, 3, func(_index: int) -> void: pass)
	var lifted: float = bar.value
	await _touch(at, false)
	assert_true(drag.is_gliding(), "%s: a flick glides on after the lift" % tag)
	assert_true(drag.is_processing() and not drag.is_physics_processing(), "%s: the glide steps with the drawn frames, not the physics ticks" % tag)
	var previous: float = bar.value
	var moved_frames: int = 0
	for _frame: int in range(3):
		await tree().process_frame
		if bar.value > previous:
			moved_frames += 1
		previous = bar.value
	assert_eq(moved_frames, 3, "%s: the glide moves the list on every drawn frame" % tag)
	assert_true(bar.value > lifted, "%s: the list went on past where the finger lifted (%.0f > %.0f)" % [tag, bar.value, lifted])
	for _frame: int in range(4000):
		if not drag.is_gliding():
			break
		await tree().process_frame
	assert_true(not drag.is_gliding() and not drag.is_processing(), "%s: the glide comes to rest and stops processing" % tag)
	assert_true(bar.value >= 0.0 and bar.value <= _room(scroll) + 0.5, "%s: inside the list's ends" % tag)


## A short tap (3 px of jitter) on `button` presses it once.
func _check_tap(tag: String, button: BaseButton) -> void:
	var presses: Array[int] = [0]
	var count: Callable = func() -> void: presses[0] += 1
	button.pressed.connect(count)
	Input.emulate_touch_from_mouse = true
	await _tap(button.get_global_rect().get_center())
	assert_eq(presses[0], 1, "%s: a short tap still presses the button" % tag)
	button.pressed.disconnect(count)


# --- Settings ----------------------------------------------------------------------------

func test_settings_scrolls_under_a_finger_that_starts_on_a_button_and_a_tap_still_works() -> bool:
	await _start()
	var screen: SettingsScreen = _ui.settings_screen
	_ui.open_settings_from_menu()
	await tree().create_timer(UiMotion.POP_TIME + 0.2).timeout
	await _frames(3)
	var scroll: ScrollContainer = screen.scroll()
	var drag: DragScroll = screen.scroll_drag()
	_check_list_passes("Settings", scroll, drag)
	assert_eq(scroll.scroll_deadzone, DragScroll.TAP_DEADZONE, "Settings: a tap's jitter does not start a scroll")
	# SOU-272: "Export log" (a debug build's action row, in view at the top) stands for the
	# action row "Reset best score" was. With no game behind this UiRoot its request does
	# nothing; the status line tells whether it was pressed.
	var action: Button = screen.export_log_button()
	assert_true(action.is_visible_in_tree() and scroll.get_global_rect().encloses(action.get_global_rect()), "Settings: Export log is in view")
	var up: Vector2 = Vector2(0.0, -STEP)
	await _check_swipe("Settings from Export log", scroll, drag, action, up)
	assert_eq(screen.status_text(), "", "Settings: the swipe did not press Export log")
	var sound: BaseButton = screen.get_node("%SoundToggle") as BaseButton
	await _check_swipe("Settings from the Sound switch", scroll, drag, sound, up)
	await _check_glide("Settings", scroll, drag, action, up)
	await _set_scroll(scroll, 0.0)
	await _check_tap("Settings Export log", action)
	assert_eq(screen.status_text(), "Playtest log export requested.", "Settings: the tap presses Export log")
	return await _stop()


# --- Aquarium ----------------------------------------------------------------------------

func test_the_aquarium_strip_scrolls_on_a_swipe_across_the_cards_and_a_tap_still_works() -> bool:
	await _start()
	_economy.grant_coins(5000)
	_ui.open_aquarium()
	await tree().create_timer(UiMotion.POP_TIME + 0.2).timeout
	await _frames(3)
	var screen: AquariumScreen = _ui.aquarium_screen
	# The tab with the most cards.
	var best_tab: int = 0
	var best_count: int = -1
	for index: int in range(screen.tab_buttons().size()):
		screen.select_tab(index)
		if screen.cards().size() > best_count:
			best_count = screen.cards().size()
			best_tab = index
	screen.select_tab(best_tab)
	await _frames(3)
	var strip: ScrollContainer = screen.strip()
	var cards: Array[DecorCard] = screen.cards()
	var content: Control = cards[0].get_parent() as Control
	assert_true(content.size.x > strip.size.x, "Aquarium tab %d: %d cards are wider than the strip (%.0f > %.0f)" % [best_tab, cards.size(), content.size.x, strip.size.x])
	for card: DecorCard in cards:
		assert_eq(card.mouse_filter, Control.MOUSE_FILTER_PASS, "%s lets the drag through to the strip" % card.name)
	_check_list_passes("Aquarium", strip, screen.strip_drag())
	var tapped: Array[String] = []
	screen.card_tapped.connect(func(id: String, _tap: Aquarium.Tap) -> void: tapped.append(id))
	var coins: int = _economy.coins()
	await _check_swipe("Aquarium", strip, screen.strip_drag(), cards[0], Vector2(-STEP, 0.0))
	assert_eq(tapped.size(), 0, "Aquarium: a swipe taps no card")
	assert_eq(_economy.coins(), coins, "Aquarium: a swipe buys nothing")
	await _check_glide("Aquarium", strip, screen.strip_drag(), cards[0], Vector2(-STEP, 0.0))
	await _set_scroll(strip, 0.0)
	await _check_tap("Aquarium card", cards[0])
	assert_eq(tapped.size(), 1, "Aquarium: a short tap taps the card")
	return await _stop()


# --- Level map ---------------------------------------------------------------------------

func test_the_level_map_scrolls_under_a_finger_on_a_node_glides_per_frame_and_a_tap_opens_a_level() -> bool:
	await _start()
	# Every tier open, so the top tier (at the start of the list) has its nodes.
	_economy.store.unlock_all_levels()
	_ui.open_levels()
	await tree().create_timer(UiMotion.POP_TIME + 0.2).timeout
	await _frames(10)
	var screen: LevelMapScreen = _ui.level_map_screen
	var scroll: ScrollContainer = screen.scroll()
	var drag: DragScroll = screen.scroll_drag()
	_check_list_passes("Level map", scroll, drag)
	_check_list_passes("Events", screen.events_panel(), screen.events_panel().scroll_drag())
	assert_eq(scroll.scroll_deadzone, DragScroll.TAP_DEADZONE, "Level map: a tap's jitter does not start a scroll")
	# The top tier is at the start of the list; its first node is under the finger.
	await _set_scroll(scroll, 0.0)
	var top: LevelNode = screen.node_for("%d-1" % _ui.level_book().tier_count())
	assert_true(top != null and screen.panels()[0].is_ancestor_of(top), "the top tier's first node is at the start of the list")
	var up: Vector2 = Vector2(0.0, -STEP)
	await _check_swipe("Level map", scroll, drag, top, up)
	assert_true(not _ui.level_card_open(), "Level map: a swipe opens no level")
	await _check_glide("Level map", scroll, drag, top, up)
	# The current (open) level, scrolled into view as on opening.
	screen.scroll_to_current()
	await _frames(2)
	var current: LevelNode = screen.node_for(screen.current_level_id())
	assert_true(scroll.get_global_rect().has_point(current.get_global_rect().get_center()), "the current level is in view")
	await _check_tap("Level map current node", current)
	assert_true(_ui.level_card_open(), "Level map: a short tap opens the level's card")
	_ui.close_level_card()
	return await _stop()


# --- Ocean Book --------------------------------------------------------------------------

func test_a_full_ocean_book_on_a_short_screen_scrolls_under_a_finger_and_a_tap_opens_a_page() -> bool:
	await _start()
	for number: int in range(1, BookEntries.count() + 1):
		_economy.unlock_book_entry(number)
	_ui.open_book()
	var screen: OceanBookScreen = _ui.book_screen
	# A short phone: a notch and a gesture bar take room from the list.
	screen.set_insets(360.0, 240.0)
	await tree().create_timer(UiMotion.POP_TIME + 0.2).timeout
	await _frames(4)
	var scroll: ScrollContainer = screen.scroll()
	var drag: DragScroll = screen.scroll_drag()
	_check_list_passes("Ocean Book", scroll, drag)
	assert_eq(scroll.scroll_deadzone, DragScroll.TAP_DEADZONE, "Ocean Book: a tap's jitter does not start a scroll")
	var card: BookCard = screen.card_at(1)
	var up: Vector2 = Vector2(0.0, -STEP)
	await _check_swipe("Ocean Book", scroll, drag, card, up)
	assert_true(screen.is_list_shown(), "Ocean Book: a swipe opens no page")
	await _check_glide("Ocean Book", scroll, drag, card, up)
	await _set_scroll(scroll, 0.0)
	await _check_tap("Ocean Book card 1", card)
	assert_true(screen.is_page_shown() and screen.page_size() == 1, "Ocean Book: a short tap opens the card's page")
	return await _stop()
