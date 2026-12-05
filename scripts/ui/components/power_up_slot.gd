class_name PowerUpSlot
extends Button
## One slot of the power-up tray (m2-design.md 8.2 and 9.1): a see-through glass
## plate, an opaque icon, a `×n` badge at the top right and, for the Wave slot,
## a 12 px meter ring inside the plate's edge. A slot has no logic: a tap emits
## `tapped(kind)` and the tray hands it to `PowerUps.tap_slot`. It plays no sound.
##
## The slot is a Button only for its touch handling; everything drawn lives on
## the `Body` child, which is what lifts (armed), shakes (rejected) and dims.

signal tapped(kind: String)

const PLATE_CORNER: float = 44.0
const ICON_PATHS: Dictionary = {
	PowerUps.POP: "res://assets/ui/icons/powerups/powerup_pop.svg",
	PowerUps.SHRINK: "res://assets/ui/icons/powerups/powerup_shrink.svg",
	PowerUps.WAVE: "res://assets/ui/icons/powerups/powerup_wave.svg",
}
const SHAKE_PX: float = 8.0
const SHAKE_WAVES: float = 3.0
const WOBBLE_EVERY_S: float = 3.0
const WOBBLE_RAD: float = 0.07
const FLASH_S: float = 0.18

@export var kind: String = PowerUps.POP

var _body: Control
var _icon: TextureRect
var _badge: Label
var _count: int = 0
var _armed: bool = false
var _enabled: bool = true
var _meter_value: int = 0
var _meter_max: int = 1
var _glow: float = 0.0
var _flash: float = 0.0
var _lift: float = 0.0
var _shake_t: float = -1.0
var _lift_tween: Tween = null
var _glow_tween: Tween = null
var _wobble_tween: Tween = null
var _shake_tween: Tween = null
var _plate: StyleBoxFlat = StyleBoxFlat.new()
var _ring_points: PackedVector2Array = PackedVector2Array()
var _ring_lengths: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	custom_minimum_size = Vector2(UiTokens.SLOT_SIZE, UiTokens.SLOT_SIZE)
	focus_mode = Control.FOCUS_NONE
	flat = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_plate.set_corner_radius_all(int(PLATE_CORNER))
	_build_body()
	pressed.connect(_on_pressed)
	resized.connect(_on_resized)
	_on_resized()
	_apply_look()


func _on_pressed() -> void:
	tapped.emit(kind)


func _build_body() -> void:
	_body = Control.new()
	_body.name = "Body"
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_body)
	_body.draw.connect(_draw_body)
	_icon = TextureRect.new()
	_icon.name = "Icon"
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.texture = load(ICON_PATHS[kind]) as Texture2D
	_body.add_child(_icon)
	_badge = Label.new()
	_badge.name = "Badge"
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.add_theme_font_size_override("font_size", UiTokens.FONT_CAPTION - 4)
	_badge.add_theme_color_override("font_color", UiTokens.WHITE)
	_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var pill: StyleBoxFlat = StyleBoxFlat.new()
	pill.bg_color = UiTokens.NAVY
	pill.set_corner_radius_all(UiTokens.RADIUS_PILL)
	pill.content_margin_left = 12.0
	pill.content_margin_right = 12.0
	pill.content_margin_top = 0.0
	pill.content_margin_bottom = 0.0
	_badge.add_theme_stylebox_override("normal", pill)
	_body.add_child(_badge)
	_set_badge_text()


# --- State the tray sets -----------------------------------------------------------

## The owned count shown in the badge; 0 dims the slot to 40 %.
func set_count(value: int) -> void:
	_count = maxi(value, 0)
	_set_badge_text()
	_apply_look()


func count() -> int:
	return _count


## The slot is armed: lifted 12 px with a gold outline.
func set_armed(on: bool) -> void:
	if on == _armed:
		return
	_armed = on
	if _lift_tween != null:
		_lift_tween.kill()
	_lift_tween = create_tween()
	_lift_tween.tween_method(_set_lift, _lift, float(UiTokens.SLOT_LIFT) if on else 0.0, UiTokens.SLOT_LIFT_S)
	_body.queue_redraw()


func is_armed() -> bool:
	return _armed


## The tray works (false: greyed, e.g. Pause or the celebration).
func set_slot_enabled(on: bool) -> void:
	_enabled = on
	_apply_look()


func is_slot_enabled() -> bool:
	return _enabled


## Opacity of the whole slot now: 40 % with none left, grey when the tray is off.
func slot_alpha() -> float:
	return _body.modulate.a if _body != null else 1.0


func is_dimmed() -> bool:
	return _count <= 0


## The Wave slot's ring: `value` of `maximum` in 20 steps, gold glow when full.
func set_meter(value: int, maximum: int) -> void:
	var was_full: bool = is_meter_full()
	_meter_max = maxi(maximum, 1)
	_meter_value = clampi(value, 0, _meter_max)
	var now_full: bool = is_meter_full()
	if now_full and not was_full:
		_start_glow()
		_flash_once()
	elif not now_full and was_full:
		_stop_glow()
	_body.queue_redraw()


## True while the full ring's gold glow pulses.
func is_glowing() -> bool:
	return _glow_tween != null and _glow_tween.is_valid()


func is_meter_full() -> bool:
	return kind == PowerUps.WAVE and _meter_value >= _meter_max


## How many of the 20 ring steps are filled.
func ring_steps() -> int:
	if kind != PowerUps.WAVE or _meter_value <= 0:
		return 0
	if _meter_value >= _meter_max:
		return UiTokens.SLOT_RING_STEPS
	var steps: int = int(floor(float(_meter_value) * float(UiTokens.SLOT_RING_STEPS) / float(_meter_max)))
	return clampi(maxi(steps, 1), 1, UiTokens.SLOT_RING_STEPS - 1)


## Nothing to use: a shake of 0.15 s, no sound.
func shake() -> void:
	if _shake_tween != null:
		_shake_tween.kill()
	_shake_tween = create_tween()
	_shake_tween.tween_method(_set_shake, 0.0, PowerUps.REJECT_SHAKE_S, PowerUps.REJECT_SHAKE_S)
	_shake_tween.tween_callback(_set_shake.bind(-1.0))


## The body's offset from its resting place (lift and shake), for tests.
func body_offset() -> Vector2:
	return _body.position


func badge_text() -> String:
	return _badge.text


# --- Drawing -----------------------------------------------------------------------

func _set_badge_text() -> void:
	_badge.text = "×%d" % _count
	_place_badge()


func _place_badge() -> void:
	var badge_size: Vector2 = _badge.get_minimum_size()
	badge_size.y = 44.0
	badge_size.x = maxf(badge_size.x, 60.0)
	_badge.size = badge_size
	_badge.position = Vector2(size.x - badge_size.x - 4.0, 4.0)


func _on_resized() -> void:
	if _body == null:
		return
	var icon_side: float = float(UiTokens.SLOT_ICON)
	_icon.size = Vector2(icon_side, icon_side)
	_icon.position = (size - _icon.size) * 0.5
	_place_badge()
	_body.pivot_offset = size * 0.5
	_build_ring()
	_body.queue_redraw()


func _apply_look() -> void:
	if _body == null:
		return
	var alpha: float = UiTokens.SLOT_DIM_ALPHA if _count <= 0 else 1.0
	var tint: Color = Color.WHITE
	if not _enabled:
		tint = UiTokens.SLOT_GREY
	_body.modulate = Color(tint.r, tint.g, tint.b, minf(alpha, tint.a))
	_body.queue_redraw()


func _set_lift(value: float) -> void:
	_lift = value
	_sync_offset()


func _set_shake(t: float) -> void:
	_shake_t = t
	_sync_offset()


func _sync_offset() -> void:
	var dx: float = 0.0
	if _shake_t >= 0.0:
		var phase: float = _shake_t / PowerUps.REJECT_SHAKE_S
		dx = sin(phase * TAU * SHAKE_WAVES) * SHAKE_PX * (1.0 - phase)
	_body.position = Vector2(dx, -_lift)


func _start_glow() -> void:
	_stop_glow()
	var half: float = 0.5 / UiTokens.SLOT_GLOW_HZ
	_glow_tween = create_tween().set_loops()
	_glow_tween.tween_method(_set_glow, 0.0, 1.0, half).set_trans(Tween.TRANS_SINE)
	_glow_tween.tween_method(_set_glow, 1.0, 0.0, half).set_trans(Tween.TRANS_SINE)
	_wobble_tween = create_tween().set_loops()
	_wobble_tween.tween_interval(WOBBLE_EVERY_S)
	_wobble_tween.tween_property(_body, "rotation", WOBBLE_RAD, 0.06)
	_wobble_tween.tween_property(_body, "rotation", -WOBBLE_RAD, 0.12)
	_wobble_tween.tween_property(_body, "rotation", 0.0, 0.06)


func _stop_glow() -> void:
	for tween: Tween in [_glow_tween, _wobble_tween]:
		if tween != null:
			tween.kill()
	_glow_tween = null
	_wobble_tween = null
	_glow = 0.0
	_body.rotation = 0.0
	_body.queue_redraw()


func _set_glow(value: float) -> void:
	_glow = value
	_body.queue_redraw()


func _flash_once() -> void:
	_flash = 1.0
	var tween: Tween = create_tween()
	tween.tween_method(_set_flash, 1.0, 0.0, FLASH_S)


func _set_flash(value: float) -> void:
	_flash = value
	_body.queue_redraw()


func _draw_body() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	var plate_colour: Color = UiTokens.CREAM
	plate_colour.a = UiTokens.SLOT_PLATE_ALPHA
	_plate.bg_color = plate_colour
	var border: Color = UiTokens.GOLD if _armed else UiTokens.NAVY
	border.a = 1.0 if _armed else UiTokens.SLOT_PLATE_ALPHA
	_plate.border_color = border
	_plate.set_border_width_all(UiTokens.BORDER + (2 if _armed else 0))
	_body.draw_style_box(_plate, rect)
	if kind == PowerUps.WAVE:
		_draw_ring()


## The ring's centre line: a rounded square inside the plate's border.
func _build_ring() -> void:
	_ring_points = PackedVector2Array()
	_ring_lengths = PackedFloat32Array()
	if size.x < 40.0:
		return
	var inset: float = float(UiTokens.BORDER) + float(UiTokens.SLOT_RING_WIDTH) * 0.5
	var left: float = inset
	var top: float = inset
	var right: float = size.x - inset
	var bottom: float = size.y - inset
	var radius: float = PLATE_CORNER - inset
	var centre_x: float = size.x * 0.5
	var pts: PackedVector2Array = PackedVector2Array()
	pts.append(Vector2(centre_x, top))
	pts.append(Vector2(right - radius, top))
	_append_arc(pts, Vector2(right - radius, top + radius), radius, -PI * 0.5, 0.0)
	pts.append(Vector2(right, bottom - radius))
	_append_arc(pts, Vector2(right - radius, bottom - radius), radius, 0.0, PI * 0.5)
	pts.append(Vector2(left + radius, bottom))
	_append_arc(pts, Vector2(left + radius, bottom - radius), radius, PI * 0.5, PI)
	pts.append(Vector2(left, top + radius))
	_append_arc(pts, Vector2(left + radius, top + radius), radius, PI, PI * 1.5)
	pts.append(Vector2(centre_x, top))
	_ring_points = pts
	var total: float = 0.0
	_ring_lengths.append(0.0)
	for index: int in range(1, pts.size()):
		total += pts[index].distance_to(pts[index - 1])
		_ring_lengths.append(total)


func _append_arc(pts: PackedVector2Array, centre: Vector2, radius: float, from: float, to: float) -> void:
	var segments: int = 8
	for step: int in range(1, segments + 1):
		var angle: float = lerpf(from, to, float(step) / float(segments))
		pts.append(centre + Vector2(cos(angle), sin(angle)) * radius)


## The first `fraction` of the ring from the top centre, clockwise.
func _ring_prefix(fraction: float) -> PackedVector2Array:
	var result: PackedVector2Array = PackedVector2Array()
	if _ring_points.size() < 2 or fraction <= 0.0:
		return result
	var total: float = _ring_lengths[_ring_lengths.size() - 1]
	var target: float = total * clampf(fraction, 0.0, 1.0)
	result.append(_ring_points[0])
	for index: int in range(1, _ring_points.size()):
		if _ring_lengths[index] <= target:
			result.append(_ring_points[index])
			continue
		var span: float = _ring_lengths[index] - _ring_lengths[index - 1]
		var t: float = (target - _ring_lengths[index - 1]) / maxf(span, 0.001)
		result.append(_ring_points[index - 1].lerp(_ring_points[index], t))
		break
	return result


func _draw_ring() -> void:
	if _ring_points.size() < 2:
		return
	var width: float = float(UiTokens.SLOT_RING_WIDTH)
	_body.draw_polyline(_ring_points, UiTokens.RING_TRACK, width, true)
	var steps: int = ring_steps()
	if steps <= 0:
		return
	var full: bool = is_meter_full()
	var colour: Color = UiTokens.GOLD if full else UiTokens.OCEAN_BLUE
	if full:
		var halo: Color = UiTokens.GOLD_LIGHT
		halo.a = 0.25 + 0.45 * _glow
		_body.draw_polyline(_ring_points, halo, width + 8.0 + 6.0 * _glow, true)
	var prefix: PackedVector2Array = _ring_prefix(float(steps) / float(UiTokens.SLOT_RING_STEPS))
	if prefix.size() >= 2:
		_body.draw_polyline(prefix, colour.lerp(UiTokens.WHITE, _flash), width, true)
