extends TestCase
## SOU-274 (Board 2026-12-25: "why not a fade or a notification, instead of taking up space
## on the screen"): a tap on the locked Events tab shows "Clear 3-5 to open" as the game's
## `MessageToast`, floating over the list and fading by itself.
##  1. It plays over the list, wholly on screen and clear of the tabs, Back, the top bar and
##     the Today card for its whole life; it fades in, rises and fades out, then frees
##     itself; under Reduce Motion it is a plain fade (no rise). The tab still shakes.
##  2. The list's rectangle and scroll position are the same before, during and after it.
##  3. A second tap never stacks two messages; Climb, opening again or closing the screen
##     (Back through UiRoot) leaves none; a finger under it still scrolls the list and taps
##     a level.

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const MAP_SCENE: String = "res://scenes/ui/levels/level_map.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400)]
## `unlocked` one short of opening Events (3-5 open, not cleared).
const LOCKED: int = 15
const DAY: String = "2026-12-07"

var _path: String = TestCase.unique_user_path("test_levels_lock_toast.cfg")
var SETTINGS_PATH: String = unique_user_path("test_levels_lock_toast_settings.cfg")
var _original_size: Vector2i = Vector2i.ZERO
var _nodes: Array[Node] = []


func _begin() -> void:
	_original_size = tree().root.size
	_remove_files()


func _end() -> bool:
	tree().root.size = _original_size
	for node: Node in _nodes:
		if is_instance_valid(node):
			if node.has_method("close"):
				node.call("close")
			if node.get_parent() != null:
				node.get_parent().remove_child(node)
			node.free()
	_nodes.clear()
	Daily.date_override = ""
	_remove_files()
	return true


func _remove_files() -> void:
	for path: String in [_path, SETTINGS_PATH]:
		for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))


func _frames(count: int) -> void:
	for _i: int in count:
		await tree().process_frame


func _settle() -> void:
	await tree().create_timer(UiMotion.POP_TIME + 0.16).timeout
	await _frames(8)


## A store one short of Events; `today` clears 3-2 so the Today card shows.
func _store(today: bool) -> ProgressStore:
	var book: LevelBook = LevelBook.load_default()
	var store: ProgressStore = ProgressStore.load_from(Balance.load_default(), _path)
	store.starter_granted = true
	store.unlocked = LOCKED
	var ids: Array[String] = book.ids()
	for index: int in range(LOCKED - 1):
		if not today and ids[index] == book.daily[0]:
			continue
		store.level_stars[ids[index]] = 3
	for rule: String in ProgressStore.RULES:
		store.rules_seen[rule] = true
	return store


func _map(store: ProgressStore, size: Vector2i) -> LevelMapScreen:
	Daily.date_override = DAY
	var map: LevelMapScreen = (load(MAP_SCENE) as PackedScene).instantiate() as LevelMapScreen
	tree().root.add_child(map)
	_nodes.append(map)
	map.setup(store, LevelBook.load_default())
	tree().root.size = size
	map.open_on(LevelMapScreen.Tab.CLIMB)
	map.set_reduce_motion(false)
	await _frames(4)
	map.set_insets(0.0, 0.0)
	await _settle()
	return map


func _toasts(map: LevelMapScreen) -> int:
	var count: int = 0
	for child: Node in map.toast_layer().get_children():
		if child is MessageToast and not child.is_queued_for_deletion():
			count += 1
	return count


# --- 1. Over the list, clear of everything else, fading by itself ----------------------------

func test_the_locked_tap_floats_the_message_over_the_list_and_it_fades_by_itself() -> bool:
	_begin()
	for today: bool in [false, true]:
		for size: Vector2i in SIZES:
			var tag: String = "%dx%d%s" % [size.x, size.y, " today" if today else ""]
			var map: LevelMapScreen = await _map(_store(today), size)
			assert_eq(map.today_card() != null and map.today_card().is_visible_in_tree(), today, "%s: the Today card %s" % [tag, "shows" if today else "is closed"])
			assert_eq(map.lock_line_text(), "", "%s: no message before the tap" % tag)
			var list: Rect2 = map.scroll().get_global_rect()
			var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(size))
			var keep_off: Array[Control] = [map.climb_tab_button(), map.events_tab_button(), map.back_button(), map.header()]
			if today:
				keep_off.append(map.today_card())
			var tab: LevelsTab = map.events_tab_button()
			tab.pressed.emit()
			assert_true(tab.is_shaking(), "%s: the locked tab still shakes" % tag)
			var toast: MessageToast = map.lock_toast()
			assert_not_null(toast, "%s: a message toast shows" % tag)
			if toast == null:
				_end()
				return true
			assert_eq(toast.message(), "Clear 3-5 to open", "%s: the words" % tag)
			assert_eq(map.current_tab(), LevelMapScreen.Tab.CLIMB, "%s: the screen stays on Climb" % tag)
			assert_true(toast.get_parent() == map.toast_layer() and map.toast_layer().get_index() == map.toast_layer().get_parent().get_child_count() - 1, "%s: on the layer drawn over the list and the tabs" % tag)
			var first_y: float = INF
			var last_y: float = -INF
			var peak: float = 0.0
			var frames: int = 0
			var touched: Array[String] = []
			while is_instance_valid(toast) and not toast.is_queued_for_deletion() and frames < 600:
				await tree().process_frame
				frames += 1
				if not is_instance_valid(toast) or toast.is_queued_for_deletion():
					break
				var drawn: Rect2 = toast.drawn_global_rect()
				if first_y == INF:
					first_y = drawn.position.y
				last_y = drawn.position.y
				peak = maxf(peak, toast.modulate.a)
				if not list.grow(0.5).encloses(drawn) and not touched.has("list"):
					touched.append("list")
				if not screen.encloses(drawn) and not touched.has("screen"):
					touched.append("screen")
				for item: Control in keep_off:
					if item.get_global_rect().intersects(drawn) and not touched.has(item.name):
						touched.append(item.name)
			assert_true(touched.is_empty(), "%s: the message stays inside the list and on screen, off the tabs, Back, the top bar and the Today card (left: %s)" % [tag, touched])
			assert_true(peak >= 0.99, "%s: it is fully shown (alpha %.2f)" % [tag, peak])
			assert_true(first_y - last_y >= 20.0, "%s: it floats up while it fades (%.0f px)" % [tag, first_y - last_y])
			var life: float = BookToast.FADE_IN_S + BookToast.HOLD_S + BookToast.RISE_S
			assert_true(frames < 600, "%s: it goes by itself (about %.1f s)" % [tag, life])
			await _frames(2)
			assert_eq(_toasts(map), 0, "%s: and leaves nothing behind" % tag)
			assert_eq(map.lock_line_text(), "", "%s: no words left" % tag)
			_end()
			_begin()
	return _end()


func test_under_reduce_motion_the_message_is_a_plain_fade() -> bool:
	_begin()
	var map: LevelMapScreen = await _map(_store(false), SIZES[0])
	map.set_reduce_motion(true)
	map.events_tab_button().pressed.emit()
	var toast: MessageToast = map.lock_toast()
	assert_not_null(toast, "a message toast shows")
	if toast == null:
		return _end()
	var start: Vector2 = toast.position
	var moved: bool = false
	var faded_out: bool = false
	var peak: float = 0.0
	for _frame: int in range(600):
		await tree().process_frame
		if not is_instance_valid(toast) or toast.is_queued_for_deletion():
			faded_out = true
			break
		peak = maxf(peak, toast.modulate.a)
		if not toast.position.is_equal_approx(start):
			moved = true
	assert_true(not moved, "Reduce Motion: the message never moves")
	assert_true(peak >= 0.99 and faded_out, "Reduce Motion: it fades in and out by itself")
	return _end()


# --- 2. The list keeps its size and scroll --------------------------------------------------

func test_the_list_keeps_its_size_and_scroll_before_during_and_after_the_message() -> bool:
	_begin()
	for size: Vector2i in SIZES:
		var tag: String = "%dx%d" % [size.x, size.y]
		var map: LevelMapScreen = await _map(_store(false), size)
		for scrolled: bool in [false, true]:
			var bar: VScrollBar = map.scroll().get_v_scroll_bar()
			if scrolled:
				map.scroll().scroll_vertical = int(bar.max_value)
				await _frames(3)
			var where: String = "%s %s" % [tag, "at the end" if scrolled else "as it opens"]
			var rect: Rect2 = map.scroll().get_global_rect()
			var at: int = map.scroll().scroll_vertical
			map.events_tab_button().pressed.emit()
			var toast: MessageToast = map.lock_toast()
			var checks: int = 0
			while toast != null and is_instance_valid(toast) and not toast.is_queued_for_deletion() and checks < 600:
				await tree().process_frame
				checks += 1
				if not map.scroll().get_global_rect().is_equal_approx(rect) or map.scroll().scroll_vertical != at:
					assert_true(false, "%s: the list changed while the message showed (%s, scroll %d, was %s, %d)" % [where, map.scroll().get_global_rect(), map.scroll().scroll_vertical, rect, at])
					break
			assert_true(checks > 10, "%s: the message was watched over its life (%d frames)" % [where, checks])
			await _frames(3)
			assert_true(map.scroll().get_global_rect().is_equal_approx(rect), "%s: the list's rectangle is the same after" % where)
			assert_eq(map.scroll().scroll_vertical, at, "%s: the scroll position is the same after" % where)
		_end()
		_begin()
	return _end()


# --- 3. Never two; nothing left behind; no touch blocked ------------------------------------

func test_a_second_tap_never_stacks_two_messages() -> bool:
	_begin()
	var map: LevelMapScreen = await _map(_store(false), SIZES[0])
	map.events_tab_button().pressed.emit()
	await _frames(10)
	var first: MessageToast = map.lock_toast()
	map.events_tab_button().pressed.emit()
	assert_eq(_toasts(map), 1, "a second tap at once: one message")
	assert_true(map.lock_toast() != first, "the new tap's message replaces the old one")
	for _tap: int in range(5):
		map.events_tab_button().pressed.emit()
		await _frames(1)
		assert_eq(_toasts(map), 1, "fast taps: never more than one message")
	return _end()


func test_climb_opening_again_and_closing_leave_no_message() -> bool:
	_begin()
	var map: LevelMapScreen = await _map(_store(false), SIZES[0])
	map.events_tab_button().pressed.emit()
	await _frames(3)
	map.climb_tab_button().pressed.emit()
	await _frames(1)
	assert_eq(_toasts(map), 0, "the Climb tab removes the message at once")
	map.events_tab_button().pressed.emit()
	await _frames(3)
	map.open_on(LevelMapScreen.Tab.CLIMB)
	await _frames(1)
	assert_eq(_toasts(map), 0, "opening the screen again removes it")
	map.events_tab_button().pressed.emit()
	await _frames(3)
	map.close()
	await _frames(1)
	assert_eq(_toasts(map), 0, "closing the screen removes it")
	_end()
	# Leaving through Back in the real screen flow.
	_begin()
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = _store(false)
	var ui: UiRoot = (load(UI_SCENE) as PackedScene).instantiate() as UiRoot
	ui.setup(SettingsStore.load_from(SETTINGS_PATH), null, Economy.new(store, balance))
	tree().root.add_child(ui)
	_nodes.append(ui)
	tree().root.size = SIZES[0]
	await _frames(2)
	ui.open_levels()
	await step_physics(24)
	await _frames(2)
	var screen: LevelMapScreen = ui.level_map_screen
	screen.events_tab_button().pressed.emit()
	await _frames(2)
	assert_true(screen.lock_toast() != null, "UiRoot: the message shows")
	screen.back_button().pressed.emit()
	await _frames(2)
	assert_eq(_toasts(screen), 0, "UiRoot: Back leaves no message behind")
	return _end()


## One finger event through the engine (it lands on the next main-loop step).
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


func test_a_finger_under_the_message_scrolls_the_list_and_taps_a_level() -> bool:
	_begin()
	var map: LevelMapScreen = await _map(_store(false), SIZES[0])
	var chosen: Array[String] = []
	map.level_chosen.connect(func(id: String) -> void: chosen.append(id))
	map.events_tab_button().pressed.emit()
	await _frames(12)
	var toast: MessageToast = map.lock_toast()
	assert_not_null(toast, "a message toast shows")
	if toast == null:
		return _end()
	# Held on screen while the finger works under it (its life is about 1.2 s).
	map.lock_toast_tween().pause()
	toast.modulate.a = 1.0
	assert_true(toast.mouse_filter == Control.MOUSE_FILTER_IGNORE and map.toast_layer().mouse_filter == Control.MOUSE_FILTER_IGNORE, "the message and its layer ignore touches")
	for item: Node in toast.find_children("*", "Control", true, false):
		assert_eq((item as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s ignores touches" % item.name)
	var face: Rect2 = toast.get_global_rect()
	# A swipe that starts on the message scrolls the list 1:1.
	var bar: VScrollBar = map.scroll().get_v_scroll_bar()
	map.scroll().scroll_vertical = int(bar.max_value * 0.5)
	await _frames(3)
	var before: int = map.scroll().scroll_vertical
	var at: Vector2 = face.get_center()
	await _touch(at, true)
	for _step: int in range(6):
		at += Vector2(0.0, 40.0)
		await _move(at, Vector2(0.0, 40.0))
	await _touch(at, false)
	assert_true(map.scroll().scroll_vertical <= before - 120, "a swipe on the message scrolls the list (%d -> %d)" % [before, map.scroll().scroll_vertical])
	map.scroll_drag().stop()
	await _frames(3)
	# A short tap on the message opens the open level under it.
	var target: LevelNode = null
	for node: Node in map.find_children("*", "LevelNode", true, false):
		var level: LevelNode = node as LevelNode
		if level.state == LevelNode.State.LOCKED:
			continue
		var centre: Vector2 = level.get_global_rect().get_center()
		if centre.x > face.position.x + 20.0 and centre.x < face.end.x - 20.0:
			target = level
			break
	assert_not_null(target, "an open node lines up with the message")
	if target == null:
		return _end()
	var node_centre: float = target.get_global_rect().get_center().y
	map.scroll().scroll_vertical += int(node_centre - face.get_center().y)
	await _frames(3)
	var point: Vector2 = Vector2(target.get_global_rect().get_center().x, face.get_center().y)
	assert_true(face.has_point(point) and target.get_global_rect().has_point(point), "the tap lands on the message and on %s" % target.level_id)
	await _touch(point, true)
	await _touch(point, false)
	assert_eq(chosen, [target.level_id] as Array[String], "a tap under the message opens %s" % target.level_id)
	return _end()
