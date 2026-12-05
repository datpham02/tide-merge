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

## Space kept at each side of the score row (px), so the widest value at the
## peak of its bump never touches the screen margin.
const SCORE_PADDING: float = 40.0
## The score has its own row below the top bar. Its font is fixed: the largest
## size at which the widest 6-character value (`UiFormat.score_compact`) fits the
## row at the peak of its bump, never above this. At 140 px (outline 21) the bump
## peak is about 145 px tall, which the 170 px row (and the HUD band) holds.
const SCORE_FONT_MAX: int = 140
## Widest-looking values of the short form, measured to size the font.
const SCORE_WIDEST: PackedStringArray = ["888,8K", "999,9K", "100,0K", "88,8M", "8,88M", "888M", "88 888"]

@onready var _top_bar: Container = %TopBar
@onready var _score_row: Control = %ScoreRow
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
	# The score font follows the row's width; the refit waits until the layout
	# has settled (a container moves a child without always resizing it).
	_top_bar.sort_children.connect(_queue_refit)
	_score_row.item_rect_changed.connect(_queue_refit)
	visibility_changed.connect(_queue_refit)
	GameEvents.score_changed.connect(on_score_changed)
	GameEvents.next_changed.connect(on_next_changed)
	show_tilt_buttons(false)


func on_score_changed(score: int, best: int) -> void:
	_best_label.text = UiFormat.score_compact(best)
	_fit_score_font()
	_score_label.show_score(score)


## Refits once, after the containers have placed everything this frame.
func _queue_refit() -> void:
	if _refit_queued:
		return
	_refit_queued = true
	_refit_score.call_deferred()


func _refit_score() -> void:
	_refit_queued = false
	_fit_score_font()


func _layout_ready() -> bool:
	return is_node_ready() and _score_row.size.x > 1.0


## Sets the score's fixed font for its row: the widest short-form value, at the
## peak of its bump, fits the row's width less the padding. It depends on the row
## only, never on the value, so the number never shrinks while playing; it
## changes only when the layout does (a resize).
func _fit_score_font() -> void:
	if not _layout_ready():
		return
	var room_width: float = _score_row.size.x - 2.0 * SCORE_PADDING
	var outline: float = float(_score_label.get_theme_constant("outline_size"))
	var font: Font = _score_label.get_theme_font("font")
	var reference: int = 100
	var widest: float = 1.0
	for value: String in SCORE_WIDEST:
		widest = maxf(widest, font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, reference).x)
	var glyph_room: float = room_width / UiMotion.BUMP_PEAK - outline
	var fitted: int = int(floorf(float(reference) * glyph_room / widest))
	_score_label.set_fixed_font_size(clampi(fitted, UiTokens.FONT_BODY, SCORE_FONT_MAX))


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
