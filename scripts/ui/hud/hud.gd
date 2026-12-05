class_name HudScreen
extends UiScreen
## The in-game HUD (m1-design.md sections 2 and 10): score and best at the top
## left, the Next preview and the Pause button at the top right, all above the
## pool. In Buttons tilt mode the two tilt buttons sit in the bottom corners.
## Driven by `GameEvents`, and by the shared `WaveMeter` for the wave meter (M2,
## section 9): a slim meter and the Wave button under the Next porthole. The
## button is lit (gold, pulsing) only when the meter is full and a wave may
## start; a tap on it asks the game for a wave (`WaveMeter.request_wave`).
##
## Touches (m1-design.md section 4, "Play area"): the buttons and the Next
## porthole (with its NEXT tag) stop touches, so a tap on them never drops a
## piece; the game's `control_under` reads the same rectangles for raw
## touches. The wave box (meter, gap and Wave button) stops touches too, lit or
## not, so a tap on it never drops a piece. Everything else ignores the mouse, so a tap anywhere else in the
## play area still drops.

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
## The lit Wave button's glow pulse: brightness at the peak; one full pulse
## takes the Play button's breath time (`UiMotion.MENU_BREATH_S`).
const WAVE_GLOW: Color = Color(1.3, 1.3, 1.3, 1.0)

@onready var _top_bar: Container = %TopBar
@onready var _best_panel: Control = %BestPanel
@onready var _score_holder: Control = %ScoreHolder
@onready var _score_label: ScoreDisplay = %ScoreLabel
@onready var _best_label: Label = %BestLabel
@onready var _next_view: CreaturePreview = %NextView
@onready var _pause_button: Button = %PauseButton
@onready var _tilt_left_button: Button = %TiltLeftButton
@onready var _tilt_right_button: Button = %TiltRightButton
@onready var _wave_box: Control = %WaveBox
@onready var _wave_meter: ProgressBar = %WaveMeter
@onready var _wave_button: Button = %WaveButton

var _balance: Balance
var _textures: CreatureTextures
var _refit_queued: bool = false
var _wave: WaveMeter
var _wave_pulse: Tween = null
var _fill_normal: StyleBox
var _fill_full: StyleBoxFlat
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
	_fill_normal = _wave_meter.get_theme_stylebox("fill")
	_fill_full = (_fill_normal as StyleBoxFlat).duplicate() as StyleBoxFlat
	_fill_full.bg_color = UiTokens.GOLD
	_wave = WaveMeter.shared()
	_wave.changed.connect(on_wave_changed)
	_wave_button.pressed.connect(_wave.request_wave)
	on_wave_changed(_wave.value, _wave.maximum, _wave.is_ready())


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


## The wave meter changed: the bar shows `value` of `maximum` (gold when full)
## and the Wave button is lit and pulses only when `lit`.
func on_wave_changed(value: int, maximum: int, lit: bool) -> void:
	_wave_meter.max_value = float(maximum)
	_wave_meter.value = float(value)
	_wave_meter.add_theme_stylebox_override("fill", _fill_full if value >= maximum else _fill_normal)
	_wave_button.disabled = not lit
	if lit and _wave_pulse == null:
		var half: float = UiMotion.MENU_BREATH_S * 0.5
		_wave_pulse = create_tween().set_loops()
		_wave_pulse.tween_property(_wave_button, "modulate", WAVE_GLOW, half).set_trans(Tween.TRANS_SINE)
		_wave_pulse.tween_property(_wave_button, "modulate", Color.WHITE, half).set_trans(Tween.TRANS_SINE)
	elif not lit and _wave_pulse != null:
		_wave_pulse.kill()
		_wave_pulse = null
		_wave_button.modulate = Color.WHITE


func wave_button() -> Button:
	return _wave_button


## The meter and the Wave button together (the box that stops touches).
func wave_box() -> Control:
	return _wave_box


## True when the Wave button is lit (full meter, a wave may start).
func wave_lit() -> bool:
	return not _wave_button.disabled


## The value the meter bar shows.
func wave_meter_value() -> int:
	return int(_wave_meter.value)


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
