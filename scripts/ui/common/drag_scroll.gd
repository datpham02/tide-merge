class_name DragScroll
extends Node
## Finger drag scrolling for a `ScrollContainer`, as a native phone list (SOU-218,
## shared by every scrolling list since SOU-219): the content follows the finger
## 1:1 and, on release, glides on with momentum that slows down smoothly. Add it
## as a child of the container (`attach`).
##
## Why not the engine's own touch drag: `ScrollContainer` only drags when
## `DisplayServer.is_touchscreen_available()`, and it moves the fling on
## **physics ticks**, which are not in step with the display (0, 1 or 2 ticks
## per drawn frame; 60 Hz on a 90 or 120 Hz phone), so the glide moves in
## uneven steps and the list feels laggy. Here the drag follows each pointer
## event and the glide advances once per drawn frame, by the wall-clock time
## since the last one, so it is smooth at any refresh rate.
##
## It reads the left mouse button and mouse motion, which the engine emulates
## from a finger (`input_devices/pointing/emulate_mouse_from_touch`, on by
## default), so a finger and a desktop mouse drag alike. The container only sees
## a press that its content lets through: `pass_drag` turns every `STOP` control
## of the content (rows, cards, buttons) into `PASS`, so the events reach the
## container after the control. Call it again on content built later.
##
## A move along the scroll axis past the container's `scroll_deadzone` starts the
## drag: the button under the finger drops its press (`_drop_press`) and the
## content gets `NOTIFICATION_SCROLL_BEGIN`. A swipe never presses a button; a
## short tap (finger jitter inside the dead zone) still does. Lists of buttons
## therefore need a dead zone (`TAP_DEADZONE`). The mouse wheel and the keyboard
## are left to the container.

## The drag passed the dead zone and the content started to follow the finger.
signal drag_started
## The content came to rest after a drag (at once, or after the glide).
signal settled

## How fast the glide slows down (1 / s): the speed falls to 1/e in 1 / this.
const GLIDE_DECAY: float = 3.2
## A glide slower than this (px / s) stops.
const GLIDE_MIN_SPEED: float = 24.0
## The fastest glide (px / s), so a flick never throws the list too far.
const GLIDE_MAX_SPEED: float = 9000.0
## The finger speed is measured over the last this many seconds of motion.
const SAMPLE_WINDOW_S: float = 0.1
## A finger that rested this long before lifting does not fling.
const REST_BEFORE_LIFT_S: float = 0.06
## The dead zone (px) of a list whose rows are buttons: a finger always moves a
## pixel or two during a tap, which must not start a scroll and drop the press.
const TAP_DEADZONE: int = UiTokens.AQUA_SWIPE_DEADZONE

var _container: ScrollContainer = null
var _vertical: bool = true
var _pressing: bool = false
var _dragging: bool = false
## Where the drag is measured from, on the scroll axis (container pixels).
var _origin: float = 0.0
var _origin_scroll: float = 0.0
## Where the finger went down, in canvas pixels (to find the pressed button).
var _press_point: Vector2 = Vector2.ZERO
## [msec since the press, pointer on the axis] pairs of the recent motion.
var _samples: Array[Vector2] = []
var _press_usec: int = 0
var _speed: float = 0.0
## The glide's own position: the scroll bar may round to whole pixels, and a
## slow glide adds less than one per frame.
var _glide_at: float = 0.0
var _gliding: bool = false
var _last_tick_usec: int = 0


## Makes `container` drag-scrollable along its one enabled axis (vertical unless
## vertical scrolling is disabled), and lets its current content pass the drag
## (`pass_drag`). Returns the scroller (a child of `container`).
static func attach(container: ScrollContainer) -> DragScroll:
	var scroller: DragScroll = DragScroll.new()
	scroller.name = "DragScroll"
	scroller._container = container
	scroller._vertical = container.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED
	container.add_child(scroller, false, Node.INTERNAL_MODE_BACK)
	container.gui_input.connect(scroller._on_gui_input)
	scroller.set_process(false)
	for child: Node in container.get_children():
		pass_drag(child)
	return scroller


## `root` and every control under it that stops the mouse pass it on instead, so
## a press on a row, a card or a button also reaches the scroll container.
## Controls that ignore the mouse keep ignoring it.
static func pass_drag(root: Node) -> void:
	var control: Control = root as Control
	if control != null and control.mouse_filter == Control.MOUSE_FILTER_STOP:
		control.mouse_filter = Control.MOUSE_FILTER_PASS
	for child: Node in root.get_children():
		pass_drag(child)


## The scroller attached to `container`, or null.
static func of(container: ScrollContainer) -> DragScroll:
	if container == null:
		return null
	for child: Node in container.get_children(true):
		if child is DragScroll:
			return child as DragScroll
	return null


func container() -> ScrollContainer:
	return _container


## True from the press past the dead zone until the finger lifts.
func is_dragging() -> bool:
	return _dragging


## True while the content glides on after a flick.
func is_gliding() -> bool:
	return _gliding


## Stops a glide where it is (a new list, a closed screen).
func stop() -> void:
	_pressing = false
	_dragging = false
	_end_glide()


func _bar() -> ScrollBar:
	return _container.get_v_scroll_bar() if _vertical else _container.get_h_scroll_bar()


func _scroll_value() -> float:
	return _bar().value


func _max_scroll() -> float:
	var bar: ScrollBar = _bar()
	return maxf(bar.max_value - bar.page, 0.0)


## Sets the scroll to `value` (clamped); returns false when it hit an end.
func _set_scroll(value: float) -> bool:
	var clamped: float = clampf(value, 0.0, _max_scroll())
	_bar().value = clamped
	return is_equal_approx(clamped, value)


func _axis(point: Vector2) -> float:
	return point.y if _vertical else point.x


func _on_gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_press(_axis(button.position))
			_press_point = _container.get_global_transform() * button.position
		else:
			_release()
		# The container's own touch drag never starts: it would scroll a second time.
		_container.accept_event()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and _pressing:
		_move(_axis(motion.position))
		_container.accept_event()


func _press(at: float) -> void:
	_end_glide()
	_pressing = true
	_dragging = false
	_origin = at
	_origin_scroll = _scroll_value()
	_samples.clear()
	_press_usec = Time.get_ticks_usec()


func _move(at: float) -> void:
	if not _dragging:
		var deadzone: float = float(_container.scroll_deadzone)
		if absf(at - _origin) <= deadzone:
			return
		_dragging = true
		# Measured from the edge of the dead zone: the content does not jump by
		# the dead zone, and the move past it is not lost.
		_origin += signf(at - _origin) * deadzone
		_origin_scroll = _scroll_value()
		_drop_press()
		_container.propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
		drag_started.emit()
	_set_scroll(_origin_scroll - (at - _origin))
	var now: float = _since_press_ms()
	_samples.append(Vector2(now, at))
	while _samples.size() > 2 and now - _samples[0].x > SAMPLE_WINDOW_S * 1000.0:
		_samples.pop_front()


## The button the finger went down on lets go of its press, so the lift does not
## press it and it is not drawn pressed while the list moves. Briefly disabling a
## button is how Godot ends a press; it emits nothing, and the button's
## `button_up` still comes with the lift (the press scale springs back then).
func _drop_press() -> void:
	for node: Node in _container.find_children("*", "BaseButton", true, false):
		var button: BaseButton = node as BaseButton
		if button.disabled or not button.is_visible_in_tree():
			continue
		var local: Vector2 = button.get_global_transform().affine_inverse() * _press_point
		if Rect2(Vector2.ZERO, button.size).has_point(local):
			button.disabled = true
			button.disabled = false


func _release() -> void:
	if not _pressing:
		return
	_pressing = false
	if not _dragging:
		return
	_dragging = false
	_container.propagate_notification(Control.NOTIFICATION_SCROLL_END)
	_speed = _finger_speed()
	if absf(_speed) < GLIDE_MIN_SPEED:
		settled.emit()
		return
	_gliding = true
	_glide_at = _scroll_value()
	_last_tick_usec = Time.get_ticks_usec()
	set_process(true)


func _since_press_ms() -> float:
	return float(Time.get_ticks_usec() - _press_usec) / 1000.0


## The finger's speed on the axis at the lift (px / s; positive scrolls forward).
func _finger_speed() -> float:
	if _samples.size() < 2:
		return 0.0
	var now: float = _since_press_ms()
	var last: Vector2 = _samples[_samples.size() - 1]
	if now - last.x > REST_BEFORE_LIFT_S * 1000.0:
		return 0.0
	var first: Vector2 = _samples[0]
	var span_s: float = maxf((last.x - first.x) / 1000.0, 0.001)
	return clampf(-(last.y - first.y) / span_s, -GLIDE_MAX_SPEED, GLIDE_MAX_SPEED)


## One drawn frame of the glide, by the wall-clock time since the last one (the
## UI glides at its own pace, whatever `Engine.time_scale` the game uses).
func _process(_delta: float) -> void:
	if not _gliding:
		set_process(false)
		return
	var now: int = Time.get_ticks_usec()
	var step_s: float = clampf(float(now - _last_tick_usec) / 1000000.0, 0.0, 0.1)
	_last_tick_usec = now
	_glide_at += _speed * step_s
	var free: bool = _set_scroll(_glide_at)
	_speed *= exp(-GLIDE_DECAY * step_s)
	if not free or absf(_speed) < GLIDE_MIN_SPEED:
		_end_glide()
		settled.emit()


func _end_glide() -> void:
	_gliding = false
	_speed = 0.0
	set_process(false)
