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


func _ready() -> void:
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


## Slides a long number sideways, only as far as needed, to stay inside the room.
func _place_score() -> void:
	if not _layout_ready():
		return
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
