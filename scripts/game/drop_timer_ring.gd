class_name DropTimerRing
extends Node2D
## The drop timer ring around the waiting piece (m1-design.md section 10 and
## `docs/art/style-sheet.md` section 17.2). A view only: it reads the
## `DropTimer` the game owns and never changes it. Drawn in the world above
## the pieces and below the HUD layer; it never catches a touch. Hidden while
## no piece waits, for the opening pieces, for a special and when the timer is
## off (the shipped data), because then the timer is not running. Every colour and size comes
## from `UiTokens`; the warning threshold comes from the timer (the design
## file), never from here. Nothing here advances while the tree is paused.
## The ring is moved in `_process`, so it opts out of physics interpolation:
## it is drawn exactly where it is put, on the waiting piece, which itself
## never moves while the ring is shown.

## Points on the full circle (the spec's 96).
const FULL_CIRCLE_POINTS: int = 96
## Below this fill only the track is drawn.
const MIN_VISIBLE_FRACTION: float = 0.02
## Pool scale (px per unit) the token pixel sizes are specified at: 1080 px wide.
const BASE_VIEWPORT_WIDTH: float = 1080.0

var _timer: DropTimer
var _balance: Balance
var _piece: Piece = null
## Token pixels are at the base width; a smaller pool scales them down with it.
var _px_scale: float = 1.0
var _radius_min_units: float = 0.0
var _radius_max_units: float = 0.0
## Seconds of the white flash left after an auto-drop (frozen with the tree),
## and the bubble size it is drawn around (the dropped piece's).
var _flash_left: float = 0.0
var _flash_radius_px: float = 0.0
var _flash_radius_units: float = 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func setup(timer: DropTimer, balance: Balance, layout: PoolLayout) -> void:
	_timer = timer
	_balance = balance
	var sizes: PackedInt32Array = balance.droppable_sizes()
	if sizes.size() > 0:
		_radius_min_units = balance.radius_units(sizes[0])
		_radius_max_units = balance.radius_units(sizes[sizes.size() - 1])
	var base_ppu: float = BASE_VIEWPORT_WIDTH / (balance.get_float("pool_width") + 2.0 * balance.get_float("pool_side_margin"))
	_px_scale = layout.pixels_per_unit / base_ppu if base_ppu > 0.0 else 1.0
	queue_redraw()


## Follows `piece` (or nothing when null). A new ring starts full each time.
func attach(piece: Piece) -> void:
	_piece = piece
	queue_redraw()


func detach() -> void:
	_piece = null
	_flash_left = 0.0
	queue_redraw()


## The auto-drop (m1-design.md section 11): the full ring flashes white for
## `RING_WARNING_FADE` (0.1 s) where `piece` waited, then is hidden. Called
## with the piece still at the top centre, before it falls; the ring stops
## following any piece.
func flash_and_hide(piece: Piece) -> void:
	_piece = null
	_flash_left = UiTokens.RING_WARNING_FADE
	_flash_radius_px = piece.radius_px
	_flash_radius_units = piece.radius_units
	global_position = piece.global_position
	queue_redraw()


func is_shown() -> bool:
	return _piece != null and is_instance_valid(_piece) and _timer != null and _timer.is_running()


## True while the white flash of an auto-drop is on screen.
func is_flashing() -> bool:
	return _flash_left > 0.0


func _process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left = maxf(0.0, _flash_left - delta)
		queue_redraw()
	if is_shown():
		# Global to global: `to_local` would be relative to the ring's own
		# transform and made it alternate between the origin and the piece.
		global_position = _piece.global_position
		queue_redraw()


## Ring width in px for a piece of `radius_units` (linear plankton to puffer).
func width_for(radius_units: float) -> float:
	return lerpf(float(UiTokens.RING_WIDTH_MIN), float(UiTokens.RING_WIDTH_MAX), _size_t(radius_units)) * _px_scale


## Gap from the bubble rim to the ring's inner edge, in px.
func gap_for(radius_units: float) -> float:
	return lerpf(float(UiTokens.RING_GAP_MIN), float(UiTokens.RING_GAP_MAX), _size_t(radius_units)) * _px_scale


func _size_t(radius_units: float) -> float:
	var span: float = _radius_max_units - _radius_min_units
	if span <= 0.0:
		return 0.0
	return clampf((radius_units - _radius_min_units) / span, 0.0, 1.0)


## Width multiplier of the warning pulse at `elapsed` seconds into the warning:
## 1 at rest, 1 + RING_PULSE_GROW at the peak, once per RING_PULSE_PERIOD.
static func pulse_at(elapsed: float) -> float:
	var period: float = UiTokens.RING_PULSE_PERIOD
	if period <= 0.0:
		return 1.0
	return 1.0 + UiTokens.RING_PULSE_GROW * 0.5 * (1.0 - cos(TAU * elapsed / period))


func _draw() -> void:
	if not is_shown():
		if is_flashing():
			_draw_flash()
		return
	var outline: float = float(UiTokens.RING_OUTLINE) * _px_scale
	var base_width: float = width_for(_piece.radius_units)
	var gap: float = gap_for(_piece.radius_units)
	var warning: bool = _timer.is_warning()
	var width: float = base_width
	var fill_colour: Color = UiTokens.RING_NORMAL
	if warning:
		var elapsed: float = _timer.warning_elapsed()
		width = base_width * pulse_at(elapsed)
		var fade: float = 1.0 if UiTokens.RING_WARNING_FADE <= 0.0 else clampf(elapsed / UiTokens.RING_WARNING_FADE, 0.0, 1.0)
		fill_colour = UiTokens.RING_NORMAL.lerp(UiTokens.RING_WARNING, fade)
	# The inner edge stays fixed: the centre-line radius grows with the width.
	var centre_radius: float = _piece.radius_px + gap + width * 0.5
	var track_width: float = width + 2.0 * outline
	draw_arc(Vector2.ZERO, centre_radius, 0.0, TAU, FULL_CIRCLE_POINTS, UiTokens.RING_TRACK, track_width, true)
	var fraction: float = _timer.fraction()
	if fraction < MIN_VISIBLE_FRACTION:
		return
	# The consumed part grows clockwise from the top; the rest runs to the top.
	var start_angle: float = -PI * 0.5 + TAU * (1.0 - fraction)
	var end_angle: float = -PI * 0.5 + TAU
	var points: int = maxi(2, int(ceil(FULL_CIRCLE_POINTS * fraction)))
	var start_cap: Vector2 = Vector2.from_angle(start_angle) * centre_radius
	var end_cap: Vector2 = Vector2.from_angle(end_angle) * centre_radius
	draw_arc(Vector2.ZERO, centre_radius, start_angle, end_angle, points, UiTokens.RING_OUTLINE_COLOR, track_width, true)
	draw_circle(start_cap, track_width * 0.5, UiTokens.RING_OUTLINE_COLOR)
	draw_circle(end_cap, track_width * 0.5, UiTokens.RING_OUTLINE_COLOR)
	draw_arc(Vector2.ZERO, centre_radius, start_angle, end_angle, points, fill_colour, width, true)
	draw_circle(start_cap, width * 0.5, fill_colour)
	draw_circle(end_cap, width * 0.5, fill_colour)


## The full ring in white, at the size it had around the dropped piece.
func _draw_flash() -> void:
	var outline: float = float(UiTokens.RING_OUTLINE) * _px_scale
	var width: float = width_for(_flash_radius_units)
	var centre_radius: float = _flash_radius_px + gap_for(_flash_radius_units) + width * 0.5
	draw_arc(Vector2.ZERO, centre_radius, 0.0, TAU, FULL_CIRCLE_POINTS, UiTokens.RING_OUTLINE_COLOR, width + 2.0 * outline, true)
	draw_arc(Vector2.ZERO, centre_radius, 0.0, TAU, FULL_CIRCLE_POINTS, UiTokens.WHITE, width, true)
