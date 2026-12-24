class_name PowerUpSlot
extends Button
## One slot of the power-up fan (m2-design.md 8.2 and 9.1): a see-through glass
## plate, an opaque icon and a `×n` badge at the top right. A slot has no logic:
## a tap emits `tapped(kind)` and the HUD hands it to `PowerUps.tap_slot`. It
## plays no sound. The meter ring is on the power-up button, not on a slot.
##
## The slot is a Button only for its touch handling; everything drawn lives on
## the `Body` child, which is what lifts (armed), shakes (rejected) and dims.
##
## Phase 4 (phase4-screens.md 4.2 items 9 and 10, SOU-247): the plate is the
## `tray_slot` picture (glass, at most 70 % opaque), the icons are the Phase 3 Shop
## icons `shop_icon_*` in 104, the count sits on `tray_badge` (60 x 44, "×n" 38
## white) and FREE on `tray_badge_free` (a gift tag 44 tall, 25 navy, with the bow on its
## left end; Board, SOU-247 render review 2). An armed slot shows the
## gold `tray_slot_armed` ring (148) behind it and lifts 12 px; the assist slot
## keeps the ring at TRAY_ASSIST_RING_ALPHA as its gold outline. All are nodes with
## textures: nothing is drawn by code.

signal tapped(kind: String)

const PLATE_ART: Texture2D = preload("res://assets/ui/art/phase4/tray_slot.png")
const ARMED_ART: Texture2D = preload("res://assets/ui/art/phase4/tray_slot_armed.png")
const BADGE_ART: Texture2D = preload("res://assets/ui/art/phase4/tray_badge.png")
const BADGE_FREE_ART: Texture2D = preload("res://assets/ui/art/phase4/tray_badge_free.png")
## The ribbon variant (m3-design.md 2.5, 14.1 item 12): the free assist Pop. It
## is not a `PowerUps` kind; it has the Pop icon, the gift ribbon on its top-left
## corner and a FREE pill instead of the count, and never dims.
const ASSIST: String = "assist"
const RIBBON_PATH: String = "res://assets/ui/art/levels/gift_ribbon.svg"
## FREE is a gift tag (Board, SOU-247 render review 2): a pill as tall as the x2 badge,
## centred on the slot and straddling its top edge (half above, half below), the word at
## 25 with 2 px letter spacing. The bow is tied on the pill's left end: its ink (file x
## 15..113, y 31..107 of 128, so RIBBON_INK in the 96 box) is centred on the pill's middle
## line and a third of its width lies over the pill; the word starts TRAY_FREE_BOW_GAP
## after it. The bow is drawn over the pill.
const RIBBON_SIDE: float = 96.0
const RIBBON_INK: Rect2 = Rect2(11.25, 23.25, 73.5, 57.0)
## On the assist slot the Pop icon sits this much lower, so its spark clears the FREE tag.
const ASSIST_ICON_DROP: float = 8.0
const FREE_TEXT: String = "FREE"
const PULSE_SCALE: float = 1.14
const PULSE_S: float = 0.5
## The Classic fan icons are the Phase 3 Shop icons (m6 4.6: never skinned).
const ICON_PATHS: Dictionary = {
	ASSIST: "res://assets/ui/art/phase3/shop_icon_pop.png",
	PowerUps.POP: "res://assets/ui/art/phase3/shop_icon_pop.png",
	PowerUps.SHRINK: "res://assets/ui/art/phase3/shop_icon_shrink.png",
	PowerUps.WAVE: "res://assets/ui/art/phase3/shop_icon_wave.png",
}
const SHAKE_PX: float = 8.0
const SHAKE_WAVES: float = 3.0

@export var kind: String = PowerUps.POP

var _body: Control
var _armed_ring: TextureRect
var _plate: TextureRect
var _icon: TextureRect
var _badge: NinePatchRect
var _badge_label: Label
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


func _ready() -> void:
	custom_minimum_size = Vector2(UiTokens.SLOT_SIZE, UiTokens.SLOT_SIZE)
	size = custom_minimum_size
	focus_mode = Control.FOCUS_NONE
	flat = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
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
	_armed_ring = _picture("ArmedRing", ARMED_ART)
	_armed_ring.visible = is_ribbon()
	_body.add_child(_armed_ring)
	_plate = _picture("Plate", PLATE_ART)
	_body.add_child(_plate)
	_icon = _picture("Icon", load(ICON_PATHS[kind]) as Texture2D)
	_body.add_child(_icon)
	_badge = NinePatchRect.new()
	_badge.name = "Badge"
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.texture = BADGE_FREE_ART if is_ribbon() else BADGE_ART
	var margins: Vector4 = UiTokens.TRAY_BADGE_FREE_MARGINS if is_ribbon() else UiTokens.TRAY_BADGE_MARGINS
	_badge.patch_margin_left = int(margins.x)
	_badge.patch_margin_top = int(margins.y)
	_badge.patch_margin_right = int(margins.z)
	_badge.patch_margin_bottom = int(margins.w)
	_badge_label = Label.new()
	_badge_label.name = "Text"
	_badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_label.add_theme_font_size_override("font_size", UiTokens.TRAY_BADGE_FREE_FONT if is_ribbon() else UiTokens.TRAY_BADGE_FONT)
	_badge_label.add_theme_color_override("font_color", UiTokens.NAVY if is_ribbon() else UiTokens.WHITE)
	_badge_label.add_theme_constant_override("outline_size", 0)
	if is_ribbon():
		# A copy of the theme's font, not a variation on top of it: a FontVariation of a
		# FontVariation keeps neither the weight nor the line correction (SOU-269).
		var theme_font: Font = _badge_label.get_theme_font("font")
		var spaced: FontVariation = theme_font.duplicate() as FontVariation if theme_font is FontVariation else FontVariation.new()
		if not (theme_font is FontVariation):
			spaced.base_font = theme_font
		spaced.spacing_glyph = UiTokens.TRAY_FREE_SPACING
		_badge_label.add_theme_font_override("font", spaced)
	_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_badge.add_child(_badge_label)
	_body.add_child(_badge)
	_ribbon = TextureRect.new()
	_ribbon.name = "Ribbon"
	_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ribbon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ribbon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ribbon.texture = load(RIBBON_PATH) as Texture2D
	_ribbon.size = Vector2(RIBBON_SIDE, RIBBON_SIDE)
	_ribbon.visible = is_ribbon()
	# Last: the bow is tied over the FREE pill's left end (it never reaches the word).
	_body.add_child(_ribbon)
	_set_badge_text()


func _picture(node_name: String, texture: Texture2D) -> TextureRect:
	var picture: TextureRect = TextureRect.new()
	picture.name = node_name
	picture.texture = texture
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return picture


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
	_show_ring()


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
	return _badge_label.text


## The badge's plate and text, the slot's plate, icon and armed ring (tests).
func badge() -> NinePatchRect:
	return _badge


func badge_label() -> Label:
	return _badge_label


func plate() -> TextureRect:
	return _plate


func icon_rect() -> TextureRect:
	return _icon


func armed_ring() -> TextureRect:
	return _armed_ring


## The gift ribbon's picture (tests).
func ribbon() -> TextureRect:
	return _ribbon


## True while the gold FREE label shows where the count badge sits.
func free_label_visible() -> bool:
	return is_ribbon() and _badge.visible and _badge_label.text == FREE_TEXT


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
	_badge_label.text = FREE_TEXT if is_ribbon() else "×%d" % _count
	_place_badge()


## The count badge: at least 60 x 44, wider for a long text with 10 px each side, at
## the top right 4 px in. The FREE tag: 44 tall, the bow's third, the gap, the word and
## TRAY_FREE_PAD, centred on the slot across its top edge, the bow on its left end. The
## text is centred on the plate's text row by hand (a Label never shrinks below its line).
func _place_badge() -> void:
	var box: Vector2 = UiTokens.TRAY_BADGE_FREE if is_ribbon() else UiTokens.TRAY_BADGE
	var font: Font = _badge_label.get_theme_font("font")
	var font_size: int = _badge_label.get_theme_font_size("font_size")
	var text_width: float = ceilf(font.get_string_size(_badge_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x)
	var line: Vector2 = _badge_label.get_minimum_size()
	if is_ribbon():
		var text_left: float = bow_overlap() + UiTokens.TRAY_FREE_BOW_GAP
		var tag_size: Vector2 = Vector2(maxf(box.x, text_left + text_width + UiTokens.TRAY_FREE_PAD), box.y)
		_badge.size = tag_size
		_badge.position = Vector2((size.x - tag_size.x) * 0.5, -tag_size.y * 0.5)
		_badge_label.size = Vector2(text_width, line.y)
		_badge_label.position = Vector2(text_left, (tag_size.y - line.y) * 0.5)
		_ribbon.position = _badge.position + Vector2(bow_overlap() - RIBBON_INK.end.x, tag_size.y * 0.5 - RIBBON_INK.get_center().y)
		return
	var badge_size: Vector2 = Vector2(maxf(box.x, text_width + 20.0), box.y)
	_badge.size = badge_size
	_badge.position = Vector2(size.x - badge_size.x - 4.0, 4.0)
	_badge_label.size = Vector2(badge_size.x, line.y)
	_badge_label.position = Vector2(0.0, (badge_size.y - line.y) * 0.5)


## How far the bow's ink lies over the FREE pill's left end: a third of its width.
static func bow_overlap() -> float:
	return RIBBON_INK.size.x / 3.0


func _on_resized() -> void:
	if _body == null:
		return
	var icon_side: float = float(UiTokens.SLOT_ICON)
	_icon.size = Vector2(icon_side, icon_side)
	_icon.position = (size - _icon.size) * 0.5
	if is_ribbon():
		_icon.position.y += ASSIST_ICON_DROP
	_plate.size = size
	_plate.position = Vector2.ZERO
	var ring: float = UiTokens.TRAY_ARMED_RING
	_armed_ring.size = Vector2(ring, ring)
	_armed_ring.position = (size - _armed_ring.size) * 0.5
	_place_badge()
	_body.pivot_offset = size * 0.5


func _apply_look() -> void:
	if _body == null:
		return
	var alpha: float = UiTokens.SLOT_DIM_ALPHA if is_dimmed() else 1.0
	var tint: Color = Color.WHITE
	if not _enabled:
		tint = UiTokens.SLOT_GREY
	_body.modulate = Color(tint.r, tint.g, tint.b, minf(alpha, tint.a))
	_show_ring()


## The gold ring behind the slot: full while armed; the assist slot keeps it
## lighter as its outline while it waits.
func _show_ring() -> void:
	if _armed_ring == null:
		return
	_armed_ring.visible = _armed or is_ribbon()
	_armed_ring.modulate.a = 1.0 if _armed else UiTokens.TRAY_ASSIST_RING_ALPHA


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
