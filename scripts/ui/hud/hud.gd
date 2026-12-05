class_name HudScreen
extends UiScreen
## The in-game HUD (m1-design.md sections 2 and 10): score and best at the top
## left, the Next preview and the Pause button at the top right, all above the
## pool. In Buttons tilt mode the two tilt buttons sit in the bottom corners.
## Driven only by `GameEvents`.
##
## Touches (m1-design.md section 4, "Play area"): the buttons and the Next
## porthole (with its NEXT tag) stop touches, so a tap on them never drops a
## piece; the game's `control_under` reads the same rectangles for raw
## touches. Everything else ignores the mouse, so a tap anywhere else in the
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

## Gap kept between the score and its neighbours in the top row (px).
const SCORE_GAP: float = 12.0
## Room kept above the score at the screen top (px); the score never grows into the ring below.
const SCORE_TOP_PAD: int = 4
## Clear space kept between the score's bump peak and the ring (px).
const SCORE_RING_GAP: float = 4.0
## Height of a digit in Fredoka bold, as a fraction of the font size (generous).
const SCORE_DIGIT_EM: float = 0.75

@onready var _top_bar: Container = %TopBar
@onready var _best_panel: Control = %BestPanel
@onready var _next_holder: Control = %NextHolder
@onready var _score_holder: Control = %ScoreHolder
@onready var _score_label: ScoreDisplay = %ScoreLabel
@onready var _best_label: Label = %BestLabel
@onready var _next_view: CreaturePreview = %NextView
@onready var _pause_button: Button = %PauseButton
@onready var _tilt_left_button: Button = %TiltLeftButton
@onready var _tilt_right_button: Button = %TiltRightButton

var _balance: Balance
var _textures: CreatureTextures
var _refit_queued: bool = false
## The score label's own vertical offsets from the scene (the 9:20 position).
var _score_base_top: float = 0.0
var _score_base_bottom: float = 0.0


func _ready() -> void:
	_score_base_top = _score_label.offset_top
	_score_base_bottom = _score_label.offset_bottom
	_balance = Balance.load_default()
	_textures = CreatureTextures.new()
	_pause_button.pressed.connect(GameEvents.request_pause)
	_tilt_left_button.button_down.connect(_set_tilt.bind(ACTION_TILT_LEFT, true))
	_tilt_left_button.button_up.connect(_set_tilt.bind(ACTION_TILT_LEFT, false))
	_tilt_right_button.button_down.connect(_set_tilt.bind(ACTION_TILT_RIGHT, true))
	_tilt_right_button.button_up.connect(_set_tilt.bind(ACTION_TILT_RIGHT, false))
	# A container moves a child without resizing it, and `resized` alone missed
	# that: the score was fitted against the Next porthole still at x = 0 and
	# pushed off screen until the next score change, so a score of 0 was not
	# shown. Moves count too, and the refit waits until the layout has settled.
	_top_bar.sort_children.connect(_queue_refit)
	for control: Control in [_best_panel, _next_holder, _score_holder]:
		control.item_rect_changed.connect(_queue_refit)
	visibility_changed.connect(_queue_refit)
	GameEvents.score_changed.connect(on_score_changed)
	GameEvents.next_changed.connect(on_next_changed)
	show_tilt_buttons(false)


func on_score_changed(score: int, best: int) -> void:
	_best_label.text = UiFormat.score(best)
	_fit_score_width()
	_score_label.show_score(score)
	_place_score()


## The score is centred, but it must never run into the Best pill or the Next
## porthole. The room is the gap between them, in the score holder's x: the
## number shrinks to fit it, also at the peak of its bump (UiMotion.BUMP_PEAK).
func _score_room() -> Vector2:
	var origin: float = _score_holder.global_position.x
	var left: float = _best_panel.get_global_rect().end.x + SCORE_GAP - origin
	var right: float = _next_holder.get_global_rect().position.x - SCORE_GAP - origin
	return Vector2(left, right)


## Refits once, after the containers have placed everything this frame.
func _queue_refit() -> void:
	if _refit_queued:
		return
	_refit_queued = true
	_refit_score.call_deferred()


func _refit_score() -> void:
	_refit_queued = false
	_fit_score_width()
	_place_score()


func _layout_ready() -> bool:
	return is_node_ready() and _score_holder.size.x > 1.0 and _next_holder.size.x > 1.0


func _fit_score_width() -> void:
	if not _layout_ready():
		return
	var room: Vector2 = _score_room()
	var widest: float = (room.y - room.x) / UiMotion.BUMP_PEAK - float(UiTokens.OUTLINE_SCORE)
	_score_label.set_max_width(maxf(widest, float(UiTokens.FONT_BODY)))


## Top of the drop timer ring around the largest waiting piece (a puffer) at
## the peak of its warning pulse, in screen y. Mirrors `DropTimerRing`'s sizes:
## piece radius, gap, pulsed width and the track outline, all scaled with the pool.
func _ring_top_y() -> float:
	var layout: PoolLayout = PoolLayout.new(_balance, get_viewport_rect().size)
	var sizes: PackedInt32Array = _balance.droppable_sizes()
	var radius_units: float = _balance.radius_units(sizes[sizes.size() - 1]) if sizes.size() > 0 else 0.0
	var base_ppu: float = DropTimerRing.BASE_VIEWPORT_WIDTH / (_balance.get_float("pool_width") + 2.0 * _balance.get_float("pool_side_margin"))
	var token_scale: float = layout.pixels_per_unit / base_ppu if base_ppu > 0.0 else 1.0
	var ring: float = float(UiTokens.RING_GAP_MAX) + float(UiTokens.RING_WIDTH_MAX) * (1.0 + UiTokens.RING_PULSE_GROW) + float(UiTokens.RING_OUTLINE)
	return layout.drop_y - layout.px(radius_units) - ring * token_scale


## The score never reaches the drop timer ring: where the screen is too short
## (9:16) its peak size is capped so it fits between the screen top and the ring
## (SCORE_GAP clear), and it is centred in that space. Where there is room (9:20
## and taller) nothing changes: full size, at the scene's own position.
func _fit_score_height() -> void:
	var label: ScoreDisplay = _score_label
	# Back to the width-fitted size first: a cap from an earlier call must not stick.
	label.set_max_width(label.max_text_width)
	var font: Font = label.get_theme_font("font")
	var outline: float = float(label.get_theme_constant("outline_size"))
	var top: float = float(SCORE_TOP_PAD)
	var space: float = _ring_top_y() - SCORE_RING_GAP - top
	var size_now: int = label.get_theme_font_size("font_size")
	# Peak height of the drawn digits for a font size, as the bump scales it.
	var peak_height: float = (SCORE_DIGIT_EM * float(size_now) + outline) * UiMotion.BUMP_PEAK
	var smallest_peak: float = (SCORE_DIGIT_EM * float(UiTokens.FONT_BODY) + outline) * UiMotion.BUMP_PEAK
	var base_top: float = _score_base_top
	var base_bottom: float = _score_base_bottom
	# A short window (desktop) leaves less room than the smallest readable score
	# needs: capping would only shrink it for nothing, so it is left as it was.
	if peak_height > space and space >= smallest_peak:
		var capped: int = int(floorf((space / UiMotion.BUMP_PEAK - outline) / SCORE_DIGIT_EM))
		size_now = maxi(mini(size_now, capped), UiTokens.FONT_BODY)
		label.add_theme_font_size_override("font_size", size_now)
		# Centre the capped digits in the space: the digit box sits `dy` above or
		# below the label's centre (the label centres its line vertically).
		var height: float = SCORE_DIGIT_EM * float(size_now) + outline
		var box_centre_dy: float = font.get_ascent(size_now) - font.get_height(size_now) * 0.5 - height * 0.5 + outline * 0.5
		var want: float = top + space * 0.5 - box_centre_dy * UiMotion.BUMP_PEAK
		var shift: float = want - (_score_holder.global_position.y + (base_top + base_bottom) * 0.5)
		base_top += shift
		base_bottom += shift
	label.offset_top = base_top
	label.offset_bottom = base_bottom


## Slides a long number sideways, only as far as needed, to stay inside the room.
func _place_score() -> void:
	if not _layout_ready():
		return
	_fit_score_height()
	var holder: Control = _score_holder
	var room: Vector2 = _score_room()
	var width: float = _score_label.visual_width() * UiMotion.BUMP_PEAK
	var centre: float = holder.size.x * 0.5
	var shift: float = 0.0
	if centre - width * 0.5 < room.x:
		shift = room.x - (centre - width * 0.5)
	if centre + width * 0.5 + shift > room.y:
		shift = room.y - width * 0.5 - centre
	_score_label.offset_left = shift
	_score_label.offset_right = shift


func on_next_changed(creature_size: int) -> void:
	var radius: float = PREVIEW_MAX_RADIUS
	if _balance != null and creature_size >= 1 and creature_size <= _balance.max_size():
		radius = clampf(_balance.radius_units(creature_size) * PREVIEW_PX_PER_UNIT, PREVIEW_MIN_RADIUS, PREVIEW_MAX_RADIUS)
	_next_view.show_creature(creature_size, _balance, _textures, radius)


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
