class_name PowerUpButton
extends Button
## The round power-up button under the Next porthole (Board decision 2026-12-05,
## m2-design.md 8.2): a glass plate like the tilt buttons, a sparkle on it, the
## wave meter ring inside its edge (12 px, filling clockwise from the top in 20
## steps, a gold glow pulsing twice a second when full), and a small dot when the
## player owns any power-up. It dims to 40 % when nothing is owned and the meter
## is not full. A tap opens or closes the fan (the HUD decides); it has no logic.
##
## Phase 4 (phase4-screens.md 4.2 item 8, SOU-247): the plate is the `tray_button`
## picture (a glass disc, at most 70 % opaque), a child drawn behind the ring, the
## icon and the dots, which stay code-drawn. Open, a gold edge is drawn round it as
## before. Reduce Motion (4.3): the full meter's halo shows steady, with no pulse
## and no wobble. Nothing loops while the button is hidden.

signal tapped

const PLATE_ART: Texture2D = preload("res://assets/ui/art/phase4/tray_button.png")
## The steady halo's strength under Reduce Motion (the pulse's middle).
const STEADY_GLOW: float = 0.5

const WOBBLE_EVERY_S: float = 3.0
const WOBBLE_RAD: float = 0.07
const FLASH_S: float = 0.18
const DOT_RADIUS: float = 15.0
const GIFT_DOT_RADIUS: float = 22.0
## The glyph: icon B, the shell basket (Board 2026-12-09, style sheet 24), drawn at SLOT_ICON.
const ICON_PATH: String = "res://assets/icons/powerup_button/powerup_button_b_shell.svg"
const ICON: Texture2D = preload(ICON_PATH)
const GIFT_RIBBON: Texture2D = preload("res://assets/ui/art/levels/gift_ribbon.svg")

var _body: Control
var _open: bool = false
var _enabled: bool = true
var _owns_any: bool = false
var _gift_dot: bool = false
var _meter_value: int = 0
var _meter_max: int = 1
var _glow: float = 0.0
var _flash: float = 0.0
var _glow_tween: Tween = null
var _wobble_tween: Tween = null
var _plate: TextureRect = null
## The full meter's halo is on (it pulses unless Reduce Motion).
var _halo_on: bool = false

## Reduce Motion: the halo is steady, no wobble (the HUD sets it).
var reduce_motion: bool = false:
	set(value):
		if value == reduce_motion:
			return
		reduce_motion = value
		_restart_glow()


func _ready() -> void:
	custom_minimum_size = Vector2(UiTokens.POWER_BUTTON, UiTokens.POWER_BUTTON)
	size = custom_minimum_size
	focus_mode = Control.FOCUS_NONE
	flat = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_body = Control.new()
	_body.name = "Body"
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_body)
	_plate = TextureRect.new()
	_plate.name = "Plate"
	_plate.texture = PLATE_ART
	_plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.show_behind_parent = true
	_plate.set_anchors_preset(Control.PRESET_FULL_RECT)
	_body.add_child(_plate)
	_body.draw.connect(_draw_body)
	pressed.connect(_on_pressed)
	resized.connect(_on_resized)
	_on_resized()
	_apply_look()


func _notification(what: int) -> void:
	# Nothing loops while hidden (phase4-screens.md 8): the halo starts again when
	# the button shows.
	if what == NOTIFICATION_VISIBILITY_CHANGED and _body != null:
		_restart_glow()


## The plate under the ring (tests).
func plate() -> TextureRect:
	return _plate


func _on_pressed() -> void:
	tapped.emit()


func _on_resized() -> void:
	if _body != null:
		_body.pivot_offset = size * 0.5
		_body.queue_redraw()


# --- State the HUD sets ------------------------------------------------------------

## The fan is open: a gold outline.
func set_open(on: bool) -> void:
	_open = on
	_body.queue_redraw()


func is_open() -> bool:
	return _open


## The tray works (false: greyed, e.g. Pause or the celebration).
func set_button_enabled(on: bool) -> void:
	_enabled = on
	_apply_look()


## The player owns at least one power-up: the dot shows.
func set_owns_any(on: bool) -> void:
	_owns_any = on
	_apply_look()


func owns_any() -> bool:
	return _owns_any


func dot_visible() -> bool:
	return _owns_any


## The free assist Pop is unused: a small gift dot (gold with the ribbon) shows at
## the top left, so the player knows to open the fan.
func set_gift_dot(on: bool) -> void:
	_gift_dot = on
	_apply_look()


func gift_dot_visible() -> bool:
	return _gift_dot


## The ring: `value` of `maximum`; a full meter glows gold and keeps the button lit.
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
	_apply_look()


func is_meter_full() -> bool:
	return _meter_value >= _meter_max


## True while the full ring's gold glow shows (pulsing, or steady under Reduce Motion).
func is_glowing() -> bool:
	return _halo_on


## True while the halo pulses and the button wobbles (never under Reduce Motion,
## never while hidden).
func is_pulsing() -> bool:
	return _glow_tween != null and _glow_tween.is_valid()


## How many of the 20 ring steps are filled.
func ring_steps() -> int:
	if _meter_value <= 0:
		return 0
	if _meter_value >= _meter_max:
		return UiTokens.SLOT_RING_STEPS
	var steps: int = int(floor(float(_meter_value) * float(UiTokens.SLOT_RING_STEPS) / float(_meter_max)))
	return clampi(maxi(steps, 1), 1, UiTokens.SLOT_RING_STEPS - 1)


## Opacity of the whole button: 40 % when nothing is owned and the meter is not full.
func button_alpha() -> float:
	return _body.modulate.a if _body != null else 1.0


func is_dimmed() -> bool:
	return not _owns_any and not is_meter_full()


# --- Drawing -----------------------------------------------------------------------

func _apply_look() -> void:
	if _body == null:
		return
	var alpha: float = UiTokens.SLOT_DIM_ALPHA if is_dimmed() else 1.0
	var tint: Color = Color.WHITE if _enabled else UiTokens.SLOT_GREY
	_body.modulate = Color(tint.r, tint.g, tint.b, minf(alpha, tint.a))
	_body.queue_redraw()


func _start_glow() -> void:
	_stop_glow()
	_halo_on = true
	_restart_glow()


## Starts the pulse and the wobble when the halo is on, the button shows and
## motion is not reduced; else the halo is steady (or off) and nothing loops.
func _restart_glow() -> void:
	if _body == null:
		return
	for tween: Tween in [_glow_tween, _wobble_tween]:
		if tween != null:
			tween.kill()
	_glow_tween = null
	_wobble_tween = null
	_body.rotation = 0.0
	_glow = STEADY_GLOW if _halo_on else 0.0
	_body.queue_redraw()
	if not _halo_on or reduce_motion or not is_visible_in_tree():
		return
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
	_halo_on = false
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
	var centre: Vector2 = size * 0.5
	var outer: float = minf(size.x, size.y) * 0.5
	var border_width: float = float(UiTokens.BORDER + (2 if _open else 0))
	# The glass plate is the `tray_button` picture (the Plate child, behind this
	# drawing); open, a gold edge is drawn over its rim as before.
	if _open:
		_body.draw_arc(centre, outer - border_width * 0.5, 0.0, TAU, 64, UiTokens.GOLD, border_width, true)
	# The ring sits inside the edge.
	var ring_width: float = float(UiTokens.SLOT_RING_WIDTH)
	var ring_radius: float = outer - border_width - ring_width * 0.5
	_body.draw_arc(centre, ring_radius, 0.0, TAU, 64, UiTokens.RING_TRACK, ring_width, true)
	var steps: int = ring_steps()
	if steps > 0:
		var full: bool = is_meter_full()
		if full:
			var halo: Color = UiTokens.GOLD_LIGHT
			halo.a = 0.25 + 0.45 * _glow
			_body.draw_arc(centre, ring_radius, 0.0, TAU, 64, halo, ring_width + 8.0 + 6.0 * _glow, true)
		var colour: Color = (UiTokens.GOLD if full else UiTokens.OCEAN_BLUE).lerp(UiTokens.WHITE, _flash)
		var sweep: float = TAU * float(steps) / float(UiTokens.SLOT_RING_STEPS)
		_body.draw_arc(centre, ring_radius, -PI * 0.5, -PI * 0.5 + sweep, 64, colour, ring_width, true)
	var icon_side: float = float(UiTokens.SLOT_ICON)
	_body.draw_texture_rect(ICON, Rect2(centre - Vector2(icon_side, icon_side) * 0.5, Vector2(icon_side, icon_side)), false)
	if _owns_any:
		var dot_centre: Vector2 = centre + Vector2(outer * 0.72, -outer * 0.72)
		_body.draw_circle(dot_centre, DOT_RADIUS + 3.0, UiTokens.NAVY, true, -1.0, true)
		_body.draw_circle(dot_centre, DOT_RADIUS, UiTokens.GOLD, true, -1.0, true)
	if _gift_dot:
		var gift_centre: Vector2 = centre + Vector2(-outer * 0.72, -outer * 0.72)
		_body.draw_circle(gift_centre, GIFT_DOT_RADIUS + 4.0, UiTokens.NAVY, true, -1.0, true)
		_body.draw_circle(gift_centre, GIFT_DOT_RADIUS, UiTokens.GOLD_LIGHT, true, -1.0, true)
		var side: float = GIFT_DOT_RADIUS * 2.0 - 2.0
		_body.draw_texture_rect(GIFT_RIBBON, Rect2(gift_centre - Vector2(side, side) * 0.5, Vector2(side, side)), false)

