class_name PowerUpSlot
extends Button
## One slot of the power-up fan (m2-design.md 8.2 and 9.1): a see-through glass
## plate, an opaque icon and a `×n` badge at the top right. A slot has no logic:
## a tap emits `tapped(kind)` and the HUD hands it to `PowerUps.tap_slot`. It
## plays no sound. The meter ring is on the power-up button, not on a slot.
##
## The slot is a Button only for its touch handling; everything drawn lives on
## the `Body` child, which is what lifts (armed), shakes (rejected) and dims.

signal tapped(kind: String)

const PLATE_CORNER: float = 44.0
## The ribbon variant (m3-design.md 2.5, 14.1 item 12): the free assist Pop. It
## is not a `PowerUps` kind; it has the Pop icon, the gift ribbon where the
## count badge sits, never dims and shows no count.
const ASSIST: String = "assist"
const RIBBON_PATH: String = "res://assets/ui/art/levels/gift_ribbon.svg"
## The ribbon is tied across the top of the slot: its bow above the top edge, its
## tails on the plate; the FREE label sits where the count badge does, over it.
const RIBBON_SIDE: float = 96.0
const RIBBON_POS: Vector2 = Vector2(0.0, -60.0)
const FREE_TEXT: String = "FREE"
const GLOW_SIZE: int = 20
const PULSE_SCALE: float = 1.14
const PULSE_S: float = 0.5
const ICON_PATHS: Dictionary = {
	ASSIST: "res://assets/ui/icons/powerups/powerup_pop.svg",
	PowerUps.POP: "res://assets/ui/icons/powerups/powerup_pop.svg",
	PowerUps.SHRINK: "res://assets/ui/icons/powerups/powerup_shrink.svg",
	PowerUps.WAVE: "res://assets/ui/icons/powerups/powerup_wave.svg",
}
const SHAKE_PX: float = 8.0
const SHAKE_WAVES: float = 3.0

@export var kind: String = PowerUps.POP

var _body: Control
var _icon: TextureRect
var _badge: Label
var _ribbon: TextureRect
var _count: int = 0
var _armed: bool = false
var _enabled: bool = true
var _lift: float = 0.0
var _shake_t: float = -1.0
var _lift_tween: Tween = null
var _shake_tween: Tween = null
var _pulse_tween: Tween = null
var _pulses: int = 0
var _plate: StyleBoxFlat = StyleBoxFlat.new()


func _ready() -> void:
	custom_minimum_size = Vector2(UiTokens.SLOT_SIZE, UiTokens.SLOT_SIZE)
	size = custom_minimum_size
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
	_badge.add_theme_font_size_override("font_size", UiTokens.FONT_CAPTION - (10 if is_ribbon() else 4))
	_badge.add_theme_color_override("font_color", UiTokens.NAVY if is_ribbon() else UiTokens.WHITE)
	_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var pill: StyleBoxFlat = StyleBoxFlat.new()
	pill.bg_color = UiTokens.GOLD if is_ribbon() else UiTokens.NAVY
	pill.set_corner_radius_all(UiTokens.RADIUS_PILL)
	pill.content_margin_left = 10.0
	pill.content_margin_right = 10.0
	pill.content_margin_top = 0.0
	pill.content_margin_bottom = 0.0
	_badge.add_theme_stylebox_override("normal", pill)
	_body.add_child(_badge)
	_ribbon = TextureRect.new()
	_ribbon.name = "Ribbon"
	_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ribbon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ribbon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ribbon.texture = load(RIBBON_PATH) as Texture2D
	_ribbon.size = Vector2(RIBBON_SIDE, RIBBON_SIDE)
	_ribbon.position = RIBBON_POS
	_ribbon.visible = is_ribbon()
	_body.add_child(_ribbon)
	# The FREE label (assist) or the count (others) is drawn over the ribbon's tails.
	_body.move_child(_badge, -1)
	_set_badge_text()


# --- State the HUD sets ------------------------------------------------------------

## The owned count shown in the badge; 0 dims the slot to 40 %.
func set_count(value: int) -> void:
	_count = maxi(value, 0)
	_set_badge_text()
	_apply_look()


func count() -> int:
	return _count


## The slot is armed: lifted 12 px with a gold outline. Only the armed slot.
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
	return _count <= 0 and not is_ribbon()


## The free assist Pop's slot: ribbon instead of a count, never dimmed.
func is_ribbon() -> bool:
	return kind == ASSIST


## True while the gift ribbon shows on the slot.
func ribbon_visible() -> bool:
	return _ribbon != null and _ribbon.visible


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


## True while the gold FREE label shows where the count badge sits.
func free_label_visible() -> bool:
	return is_ribbon() and _badge.visible and _badge.text == FREE_TEXT


## True while the gold outline and glow frame the slot (the assist slot, always).
func glow_visible() -> bool:
	return is_ribbon() and visible


## One gentle pulse of the slot after `delay` s (the fan is still opening). The
## HUD does not call it with Reduce Motion.
func pulse(delay: float = 0.0) -> void:
	_pulses += 1
	if _pulse_tween != null:
		_pulse_tween.kill()
	_body.scale = Vector2.ONE
	_pulse_tween = create_tween()
	_pulse_tween.tween_interval(delay)
	_pulse_tween.tween_property(_body, "scale", Vector2.ONE * PULSE_SCALE, PULSE_S * 0.5).set_trans(Tween.TRANS_SINE)
	_pulse_tween.tween_property(_body, "scale", Vector2.ONE, PULSE_S * 0.5).set_trans(Tween.TRANS_SINE)


## How many pulses were started, for tests.
func pulse_count() -> int:
	return _pulses


# --- Drawing -----------------------------------------------------------------------

func _set_badge_text() -> void:
	_badge.text = FREE_TEXT if is_ribbon() else "×%d" % _count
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
	_body.queue_redraw()


func _apply_look() -> void:
	if _body == null:
		return
	var alpha: float = UiTokens.SLOT_DIM_ALPHA if is_dimmed() else 1.0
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


func _draw_body() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	var plate_colour: Color = UiTokens.CREAM
	plate_colour.a = UiTokens.SLOT_PLATE_ALPHA
	_plate.bg_color = plate_colour
	var border: Color = UiTokens.GOLD if _armed else UiTokens.NAVY
	border.a = 1.0 if _armed else UiTokens.SLOT_PLATE_ALPHA
	if is_ribbon():
		# The assist slot is always outlined in the gift ring's gold, with a glow.
		border = UiTokens.GOLD
		_plate.shadow_color = Color(UiTokens.GOLD_LIGHT.r, UiTokens.GOLD_LIGHT.g, UiTokens.GOLD_LIGHT.b, 0.75)
		_plate.shadow_size = GLOW_SIZE
	_plate.border_color = border
	_plate.set_border_width_all(UiTokens.BORDER + (4 if is_ribbon() else (2 if _armed else 0)))
	_body.draw_style_box(_plate, rect)
