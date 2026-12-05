class_name HudScreen
extends UiScreen
## The in-game HUD (m1-design.md sections 2 and 10): score and best at the top
## left, the Next preview and the Pause button at the top right, all above the
## pool. In Buttons tilt mode the two tilt buttons sit in the bottom corners.
## Driven by `GameEvents`, and (M2-09, m2-design.md 8.2) by the shared
## `PowerUps` and `WaveMeter` for the power-up tray: three slots (Pop, Shrink,
## Wave) at the bottom centre, the Wave slot's meter ring, the hint pill and a
## toast slot at the top centre, and a white ring on every valid target while
## Pop or Shrink is armed. A tap on a slot calls `PowerUps.tap_slot`.
##
## Touches (m1-design.md section 4, "Play area"): the buttons, the tray's slots
## and the Next porthole (with its NEXT tag) stop touches, so a tap on them
## never drops a piece; the game's `control_under` reads the same rectangles for
## raw touches. Everything else ignores the mouse (the hint pill, the toast slot,
## the target rings), so a tap anywhere else in the play area still drops.

## The tilt buttons feed the core through the `tilt_left` / `tilt_right` input
## actions, which the core reads every frame (`Hud.tilt_direction()`).
const ACTION_TILT_LEFT: String = "tilt_left"
const ACTION_TILT_RIGHT: String = "tilt_right"
## Preview scale: pixels per pool unit (about half the pool scale), capped so
## a puffer fits the Next slot. Sizes 1 to 5 keep their relative size.
const PREVIEW_PX_PER_UNIT: float = 8.0
## The porthole is 150 px wide, so a creature keeps a radius of 40 to 48 px
## (80 px or more across) and stays readable; size order stays visible in the art.
const PREVIEW_MIN_RADIUS: float = 52.0
const PREVIEW_MAX_RADIUS: float = 64.0

## The score sits in the top-left corner under Pause and the Best pill, from the
## Pause button's left edge. Width it may use at the peak of its bump (px): from
## x 24 to 412 at the base width, which stays 4 px left of the drop timer ring
## around the waiting piece (the ring's left edge is x 416 at 1080 px wide).
const SCORE_ROOM: float = 388.0
## Gap between the bottom of the Best pill and the top of the score at its peak (px).
const SCORE_GAP_Y: float = 6.0
## Height of a digit in Fredoka bold, as a fraction of the font size (generous).
const SCORE_DIGIT_EM: float = 0.75
## The score's font is fixed: the largest size at which the widest 6-character
## value (`UiFormat.score_compact`) fits `SCORE_ROOM` at the peak of its bump,
## never above this.
const SCORE_FONT_MAX: int = 110
## Widest-looking values of the short form, measured to size the font.
const SCORE_WIDEST: PackedStringArray = ["888,8K", "999,9K", "100,0K", "88,8M", "8,88M", "888M", "88 888"]
## Hint pill texts (m2-design.md 8.2).
const HINT_TARGET: String = "Tap a piece"
const HINT_WAVE: String = "Tap again for wave"

@onready var _top_bar: Container = %TopBar
@onready var _best_panel: Control = %BestPanel
@onready var _score_holder: Control = %ScoreHolder
@onready var _score_label: ScoreDisplay = %ScoreLabel
@onready var _best_label: Label = %BestLabel
@onready var _next_view: CreaturePreview = %NextView
@onready var _pause_button: Button = %PauseButton
@onready var _tilt_left_button: Button = %TiltLeftButton
@onready var _tilt_right_button: Button = %TiltRightButton
@onready var _tray: Control = %Tray
@onready var _pop_slot: PowerUpSlot = %PopSlot
@onready var _shrink_slot: PowerUpSlot = %ShrinkSlot
@onready var _wave_slot: PowerUpSlot = %WaveSlot
@onready var _hint_pill: Control = %HintPill
@onready var _hint_label: Label = %HintLabel
@onready var _toast_slot: Control = %ToastSlot
@onready var _target_rings: Control = %TargetRings

var _balance: Balance
var _textures: CreatureTextures
var _refit_queued: bool = false
var _wave: WaveMeter
var _power_ups: PowerUps
var _targets: Array[Piece] = []
var _ring_clock: float = 0.0
var _toast: Control = null
var _toast_tween: Tween = null
## A special piece shown in the Next porthole (null when a creature is shown).
var _next_special: PieceVisual = null


func _ready() -> void:
	_balance = Balance.load_default()
	_textures = CreatureTextures.new()
	_pause_button.pressed.connect(GameEvents.request_pause)
	_tilt_left_button.button_down.connect(_set_tilt.bind(ACTION_TILT_LEFT, true))
	_tilt_left_button.button_up.connect(_set_tilt.bind(ACTION_TILT_LEFT, false))
	_tilt_right_button.button_down.connect(_set_tilt.bind(ACTION_TILT_RIGHT, true))
	_tilt_right_button.button_up.connect(_set_tilt.bind(ACTION_TILT_RIGHT, false))
	# The score sits under the Best pill; the refit waits until the layout has
	# settled (a container moves a child without always resizing it).
	_top_bar.sort_children.connect(_queue_refit)
	_best_panel.item_rect_changed.connect(_queue_refit)
	_score_holder.item_rect_changed.connect(_queue_refit)
	visibility_changed.connect(_queue_refit)
	GameEvents.score_changed.connect(on_score_changed)
	GameEvents.next_changed.connect(on_next_changed)
	_next_view.resized.connect(_centre_next_special)
	show_tilt_buttons(false)
	_target_rings.draw.connect(_draw_target_rings)
	set_process(false)
	_wave = WaveMeter.shared()
	_wave.changed.connect(on_wave_changed)
	on_wave_changed(_wave.value, _wave.maximum, _wave.is_ready())
	for slot: PowerUpSlot in _slots():
		slot.tapped.connect(_on_slot_tapped)
	bind_power_ups(PowerUps.shared())


func on_score_changed(score: int, best: int) -> void:
	_best_label.text = UiFormat.score_compact(best)
	_fit_score_font()
	_score_label.show_score(score)
	_place_score()


## Refits once, after the containers have placed everything this frame.
func _queue_refit() -> void:
	if _refit_queued:
		return
	_refit_queued = true
	_refit_score.call_deferred()


func _refit_score() -> void:
	_refit_queued = false
	_fit_score_font()
	_place_score()


func _layout_ready() -> bool:
	return is_node_ready() and _score_holder.size.x > 1.0 and _best_panel.size.x > 1.0


## Sets the score's fixed font: the widest short-form value, at the peak of its
## bump, fits `SCORE_ROOM`. It depends on the room only, never on the value, so
## the number never shrinks while playing.
func _fit_score_font() -> void:
	if not _layout_ready():
		return
	var room_width: float = SCORE_ROOM
	var outline: float = float(_score_label.get_theme_constant("outline_size"))
	var font: Font = _score_label.get_theme_font("font")
	var reference: int = 100
	var widest: float = 1.0
	for value: String in SCORE_WIDEST:
		widest = maxf(widest, font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, reference).x)
	var glyph_room: float = room_width / UiMotion.BUMP_PEAK - outline
	var fitted: int = int(floorf(float(reference) * glyph_room / widest))
	_score_label.set_fixed_font_size(clampi(fitted, UiTokens.FONT_BODY, SCORE_FONT_MAX))


## Puts the score left-aligned at the Pause button's left edge, right under the
## Best pill. The bump scales the label around its centre, so the label is moved
## right by half the growth: at the peak its left edge is exactly the Pause
## button's, and at rest the number is a few px in.
func _place_score() -> void:
	if not _layout_ready():
		return
	var label_width: float = _score_label.visual_width()
	var left: float = (UiMotion.BUMP_PEAK - 1.0) * 0.5 * label_width
	_score_label.offset_left = left
	_score_label.offset_right = left + label_width
	# Vertically the peak's top sits SCORE_GAP_Y under the Best pill; the label
	# centres its one line, and the digits are about centred on it.
	var outline: float = float(_score_label.get_theme_constant("outline_size"))
	var peak_height: float = (SCORE_DIGIT_EM * float(_score_label.get_theme_font_size("font_size")) + outline) * UiMotion.BUMP_PEAK
	var centre_global: float = _best_panel.get_global_rect().end.y + SCORE_GAP_Y + peak_height * 0.5
	var centre: float = centre_global - _score_holder.global_position.y
	var half_height: float = 90.0
	_score_label.offset_top = centre - half_height
	_score_label.offset_bottom = centre + half_height


## `creature_size` is the size of the next piece, or a special's negative
## `SpecialPieces` code (m2-design.md 5.1: a special shows in Next like any
## piece, with its own art, so it is telegraphed before it waits).
func on_next_changed(creature_size: int) -> void:
	_clear_next_special()
	if _balance != null and SpecialPieces.is_special(creature_size):
		_next_view.show_creature(0, _balance, _textures, PREVIEW_MAX_RADIUS)
		_show_next_special(creature_size)
		return
	var radius: float = PREVIEW_MAX_RADIUS
	if _balance != null and creature_size >= 1 and creature_size <= _balance.max_size():
		radius = clampf(_balance.radius_units(creature_size) * PREVIEW_PX_PER_UNIT, PREVIEW_MIN_RADIUS, PREVIEW_MAX_RADIUS)
	_next_view.show_creature(creature_size, _balance, _textures, radius)


## Draws a special in the Next porthole, sized like a creature of its radius.
func _show_next_special(code: int) -> void:
	var radius: float = clampf(SpecialPieces.radius_units(code, _balance) * PREVIEW_PX_PER_UNIT, PREVIEW_MIN_RADIUS, PREVIEW_MAX_RADIUS)
	_next_special = PieceVisual.new()
	_next_special.name = "NextSpecial"
	_next_special.setup_special(code, _balance, _textures, radius)
	_next_view.add_child(_next_special)
	_centre_next_special()


func _clear_next_special() -> void:
	if _next_special == null:
		return
	if is_instance_valid(_next_special):
		_next_view.remove_child(_next_special)
		_next_special.queue_free()
	_next_special = null


func _centre_next_special() -> void:
	if _next_special != null and is_instance_valid(_next_special):
		_next_special.position = _next_view.size * 0.5


## The special code drawn in the Next preview (SpecialPieces.NONE when a
## creature or nothing is shown).
func next_special() -> int:
	return _next_special.special if _next_special != null else SpecialPieces.NONE


## The wave meter changed: the Wave slot's ring shows `value` of `maximum`.
func on_wave_changed(value: int, maximum: int, _lit: bool) -> void:
	_wave_slot.set_meter(value, maximum)


# --- Power-up tray (m2-design.md 3.3, 8.2, 9.1) ----------------------------------------

## Binds the tray to a `PowerUps` (the shared one by default; tests pass their
## own). The state is read at once, for a tray built after the signals fired.
func bind_power_ups(power_ups: PowerUps) -> void:
	if _power_ups != null:
		_unbind_power_ups()
	_power_ups = power_ups
	_power_ups.armed.connect(_on_armed)
	_power_ups.cancelled.connect(_on_cancelled)
	_power_ups.used.connect(_on_used)
	_power_ups.counts_changed.connect(_on_counts_changed)
	_power_ups.slot_rejected.connect(_on_slot_rejected)
	_power_ups.valid_targets_changed.connect(_on_valid_targets_changed)
	_power_ups.availability_changed.connect(_on_availability_changed)
	_on_counts_changed(power_ups.count(PowerUps.POP), power_ups.count(PowerUps.SHRINK), power_ups.count(PowerUps.WAVE))
	_on_availability_changed(power_ups.is_slot_enabled(PowerUps.POP), power_ups.is_slot_enabled(PowerUps.WAVE))
	for slot: PowerUpSlot in _slots():
		slot.set_armed(false)
	_hide_hint()
	_set_targets([])
	if power_ups.is_armed():
		_on_armed(power_ups.armed_kind)
		_set_targets(power_ups.valid_targets)
	_wave_slot.set_meter(_wave.value, _wave.maximum)


func _unbind_power_ups() -> void:
	_power_ups.armed.disconnect(_on_armed)
	_power_ups.cancelled.disconnect(_on_cancelled)
	_power_ups.used.disconnect(_on_used)
	_power_ups.counts_changed.disconnect(_on_counts_changed)
	_power_ups.slot_rejected.disconnect(_on_slot_rejected)
	_power_ups.valid_targets_changed.disconnect(_on_valid_targets_changed)
	_power_ups.availability_changed.disconnect(_on_availability_changed)


func _slots() -> Array[PowerUpSlot]:
	return [_pop_slot, _shrink_slot, _wave_slot]


## The slot of `kind` (`PowerUps.POP`, `SHRINK` or `WAVE`).
func slot(kind: String) -> PowerUpSlot:
	match kind:
		PowerUps.POP:
			return _pop_slot
		PowerUps.SHRINK:
			return _shrink_slot
	return _wave_slot


## The tray (the row of three slots).
func tray() -> Control:
	return _tray


func _on_slot_tapped(kind: String) -> void:
	_power_ups.tap_slot(kind)


func _on_armed(kind: String) -> void:
	for tray_slot: PowerUpSlot in _slots():
		tray_slot.set_armed(tray_slot.kind == kind)
	_show_hint(HINT_WAVE if kind == PowerUps.WAVE else HINT_TARGET)


func _on_cancelled(kind: String, _reason: PowerUps.CancelReason) -> void:
	slot(kind).set_armed(false)
	_hide_hint()
	_set_targets([])


func _on_used(kind: String) -> void:
	slot(kind).set_armed(false)
	_hide_hint()
	_set_targets([])


func _on_counts_changed(pop: int, shrink: int, wave: int) -> void:
	_pop_slot.set_count(pop)
	_shrink_slot.set_count(shrink)
	_wave_slot.set_count(wave)


func _on_slot_rejected(kind: String) -> void:
	slot(kind).shake()


## Greys the tray (`enabled` false) or only the Wave slot (a sweep runs).
func _on_availability_changed(enabled: bool, wave_enabled: bool) -> void:
	_pop_slot.set_slot_enabled(enabled)
	_shrink_slot.set_slot_enabled(enabled)
	_wave_slot.set_slot_enabled(enabled and wave_enabled)


func _on_valid_targets_changed(targets: Array[Piece]) -> void:
	_set_targets(targets)


# --- Valid-target rings --------------------------------------------------------------

func _set_targets(targets: Array[Piece]) -> void:
	_targets = targets.duplicate()
	set_process(not _targets.is_empty())
	_target_rings.queue_redraw()


## The pieces that carry a white ring now.
func target_ring_pieces() -> Array[Piece]:
	return _targets.duplicate()


func _process(delta: float) -> void:
	_ring_clock += delta
	_target_rings.queue_redraw()


## A white ring (navy edge on both sides, so it shows on light and dark water)
## round each valid target, pulsing: it follows the piece's picture on screen.
func _draw_target_rings() -> void:
	var pulse: float = 0.5 - 0.5 * cos(_ring_clock * TAU / UiTokens.TARGET_RING_PULSE_S)
	for piece: Piece in _targets:
		if not is_instance_valid(piece) or not piece.is_inside_tree():
			continue
		var canvas: Transform2D = piece.get_global_transform_with_canvas()
		var centre: Vector2 = _target_rings.get_global_transform().affine_inverse() * canvas.origin
		var radius: float = piece.radius_px * canvas.get_scale().x + UiTokens.TARGET_RING_GAP + 4.0 * pulse
		var edge: float = UiTokens.TARGET_RING_WIDTH + 6.0
		var white: Color = UiTokens.WHITE
		white.a = 0.65 + 0.35 * pulse
		_target_rings.draw_arc(centre, radius, 0.0, TAU, 48, UiTokens.NAVY, edge, true)
		_target_rings.draw_arc(centre, radius, 0.0, TAU, 48, white, UiTokens.TARGET_RING_WIDTH, true)


# --- Hint pill and toast slot -------------------------------------------------------------

func _show_hint(text: String) -> void:
	_hint_label.text = text
	_fit_hint_font()
	_hint_pill.visible = true
	_toast_slot.visible = false


func _hide_hint() -> void:
	_hint_pill.visible = false
	_toast_slot.visible = true


## The largest caption size at which the text fits the pill on one line.
func _fit_hint_font() -> void:
	var font: Font = _hint_label.get_theme_font("font")
	var room: float = 370.0 - 2.0 * 24.0
	var fitted: int = UiTokens.FONT_CAPTION
	while fitted > UiTokens.HINT_FONT_MIN and font.get_string_size(_hint_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > room:
		fitted -= 2
	_hint_label.add_theme_font_size_override("font_size", fitted)


## True when the hint pill is showing.
func hint_visible() -> bool:
	return _hint_pill.visible


func hint_text() -> String:
	return _hint_label.text


## The pill's rectangle (the toast slot has the same one).
func hint_rect() -> Rect2:
	return _hint_pill.get_global_rect()


func toast_rect() -> Rect2:
	return _toast_slot.get_global_rect()


## Shows `content` (the Ocean Book Task builds the creature, "NEW", name and
## "+N") in the toast slot: it rises 24 px in 0.25 s, holds, then fades in 0.2 s
## and is freed. The pill wins: with the pill showing nothing is shown and
## false is returned. A new toast replaces the one on screen.
func show_toast(content: Control, hold_s: float = UiTokens.TOAST_HOLD_S) -> bool:
	if _hint_pill.visible:
		content.queue_free()
		return false
	clear_toast()
	_toast = content
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	_toast_slot.add_child(content)
	content.modulate.a = 0.0
	content.position.y = UiTokens.TOAST_RISE_PX
	_toast_tween = create_tween()
	_toast_tween.set_parallel(true)
	_toast_tween.tween_property(content, "modulate:a", 1.0, UiTokens.TOAST_IN_S)
	_toast_tween.tween_property(content, "position:y", 0.0, UiTokens.TOAST_IN_S)
	_toast_tween.chain().tween_interval(hold_s)
	_toast_tween.chain().tween_property(content, "modulate:a", 0.0, UiTokens.TOAST_OUT_S)
	_toast_tween.chain().tween_callback(clear_toast)
	return true


func clear_toast() -> void:
	if _toast_tween != null:
		_toast_tween.kill()
		_toast_tween = null
	if _toast != null and is_instance_valid(_toast):
		_toast.queue_free()
	_toast = null


func toast_showing() -> bool:
	return _toast != null and is_instance_valid(_toast)


## The size drawn in the Next preview (0 when empty).
func next_size() -> int:
	return _next_view.shown_size


func show_tilt_buttons(shown: bool) -> void:
	_tilt_left_button.visible = shown
	_tilt_right_button.visible = shown
	if not shown:
		release_tilt()


## Lets go of both tilt actions (pause, game over, restart, buttons hidden).
func release_tilt() -> void:
	_set_tilt(ACTION_TILT_LEFT, false)
	_set_tilt(ACTION_TILT_RIGHT, false)


func score_text() -> String:
	return _score_label.text


## The pill shows a "BEST" caption over the number; this returns them together.
func best_text() -> String:
	return "Best %s" % _best_label.text


func pause_button() -> Button:
	return _pause_button


func tilt_buttons_visible() -> bool:
	return _tilt_left_button.visible and _tilt_right_button.visible


func _set_tilt(action: String, held: bool) -> void:
	if held:
		Input.action_press(action)
	else:
		Input.action_release(action)
