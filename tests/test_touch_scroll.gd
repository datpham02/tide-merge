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
	assert_eq(screen.list_rows().size(), 20, "the stub's 20 rows are shown")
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
