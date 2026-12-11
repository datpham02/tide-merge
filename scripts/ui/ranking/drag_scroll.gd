class_name DragScroll
extends Node
## Finger drag scrolling for a `ScrollContainer`, as a native phone list (SOU-218):
## the content follows the finger 1:1 and, on release, glides on with momentum
## that slows down smoothly. Add it as a child of the container (`attach`).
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
## default), so a finger and a desktop mouse drag alike. Children that should
## not block the drag (cards that are buttons) use `MOUSE_FILTER_PASS`; the
## events then reach the container after the child. A move along the scroll
## axis past the container's `scroll_deadzone` starts the drag and sends
## `NOTIFICATION_SCROLL_BEGIN` to the content, so a card under the finger drops
## its press (`SkinCard`): a swipe never selects, a short tap still does.
## The mouse wheel and the keyboard are left to the container.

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

var _container: ScrollContainer = null
var _vertical: bool = true
var _pressing: bool = false
var _dragging: bool = false
## Where the drag is measured from, on the scroll axis (container pixels).
var _origin: float = 0.0
var _origin_scroll: float = 0.0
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
## vertical scrolling is disabled). Returns the scroller (a child of `container`).
static func attach(container: ScrollContainer) -> DragScroll:
	var scroller: DragScroll = DragScroll.new()
	scroller.name = "DragScroll"
	scroller._container = container
	scroller._vertical = container.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED
	container.add_child(scroller, false, Node.INTERNAL_MODE_BACK)
	container.gui_input.connect(scroller._on_gui_input)
	scroller.set_process(false)
	return scroller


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
		_container.propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
		drag_started.emit()
	_set_scroll(_origin_scroll - (at - _origin))
	var now: float = _since_press_ms()
	_samples.append(Vector2(now, at))
	while _samples.size() > 2 and now - _samples[0].x > SAMPLE_WINDOW_S * 1000.0:
		_samples.pop_front()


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
