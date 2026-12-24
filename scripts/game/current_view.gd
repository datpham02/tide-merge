class_name CurrentView
extends Control
## The Ocean Current on screen (m3-design.md 4.2, 7.4, 8.1; SOU-163 round 2).
## Purely cosmetic: it follows the `CurrentField` signals and never decides
## anything. Round 3 (Board 2026-12-06) made it stronger: a visible moving
## wash, longer and faster streaks, a surge at the gust start; the chevrons,
## the push and the timings are unchanged. Two layers:
##
## - The **arrow band** (`%Band`): a translucent band of moving water across
##   the pool width, y 380 to 550 at 1080 x 1920 (scaled with the pool
##   layout), its top and bottom BAND_FEATHER_PX fading to nothing (a soft
##   stream, phase4-effects.md 8.4), with 1, 2 or 3 painted chevrons
##   (`assets/levels/current_chevron.png`, with the deep-blue rim that keeps
##   them readable on bright water; SOU-262) for the strength, flipped for a
##   push to the left. It fades in and pulses at
##   `current_arrow_pulse_hz` during the 2.0 s warning, is solid during the
##   gust, and fades out over FADE_S when the gust ends or is cancelled. It
##   sits above the pieces in the world, so the UI layer (the power-up fan)
##   is drawn over it.
## - The **streaks** (`%Streaks`): during the gust, painted bubble streaks
##   (`assets/levels/current_streak.png`, rimmed), stretched along the push, drift the
##   push direction across the whole water height at STREAK_SPEED_UNITS, at
##   most `current_streak_max` alive, under the pieces.
## - The **surge**: the first SURGE_S of the gust the band flashes brighter
##   and half the streaks burst in at once.
##
## Reduce Motion: no streaks, no pulse, no surge and a still wash; the arrow
## keeps a plain fade.
## Nothing here catches a touch (every Control ignores the mouse).
## Time runs in `_process`, so Pause (a paused tree) freezes it with the game.

enum Phase { HIDDEN, WARNING, GUST, FADING }

const CHEVRON_TEXTURE: Texture2D = preload("res://assets/levels/current_chevron.png")
const STREAK_TEXTURE: Texture2D = preload("res://assets/levels/current_streak.png")

## The band in the base 1080 x 1920 layout (7.4); scaled with the pool.
const BASE_VIEWPORT: Vector2 = Vector2(1080.0, 1920.0)
const BAND_TOP_PX: float = 380.0
const BAND_BOTTOM_PX: float = 550.0
## One chevron is 128 px at the base layout; the next one sits 96 px further
## (the art handoff in the SVG: they nest without touching). Round 3 keeps the
## arrow exactly as in round 2 (Board 2026-12-06).
const CHEVRON_PX: float = 128.0
const CHEVRON_STEP_PX: float = 96.0
## The wash behind the chevrons (round 3: twice the round 2 0.12), a light
## sea-white so the whole width reads as water.
const BAND_TINT: Color = Color(0.86, 0.97, 1.0, 0.24)
## Brighter stripes in the wash that move with the push: width, spacing at the
## base layout, peak alpha and speed in pool units/s. Each stripe has soft
## left and right edges: 0 at its sides, rising over WASH_STRIPE_SOFT of its
## width on each side to the peak (the core and its half-bright shoulders of
## round 3 together: same strength in the middle).
const WASH_STRIPE_PX: float = 120.0
const WASH_STRIPE_SOFT: float = 0.375
const WASH_STRIPE_STEP_PX: float = 240.0
const WASH_STRIPE_ALPHA: float = 0.16
const WASH_STRIPE_PEAK_ALPHA: float = 1.0 - (1.0 - WASH_STRIPE_ALPHA) * (1.0 - WASH_STRIPE_ALPHA * 0.5)
const WASH_SPEED_UNITS: float = 60.0
## The band's top and bottom feather (phase4-effects.md 8.4; at the base
## layout): the wash, the stripes and the surge fade to 0 over it (vertex
## colours), so the band has no hard edge. Board Operator review 2026-12-24:
## 12 px still read as a hard rectangle on the painted scenes, so 48 px.
const BAND_FEATHER_PX: float = 48.0
## The surge at the gust start: its length, the extra white over the band at
## its start (falling to 0), and the share of `current_streak_max` that
## bursts in at once.
const SURGE_S: float = 0.2
const SURGE_FLASH_ALPHA: float = 0.35
const SURGE_BURST_SHARE: float = 0.5
## Fade in at the warning's start and fade out at the end (7.4: 0.3 s).
const FADE_S: float = 0.3
## The pulse swings the arrow's alpha between this and 1.
const PULSE_LOW: float = 0.45
## Streaks: lifetime, length at the base layout (round 3: twice the SVG
## handoff's 48-96 px), a fixed height so they stretch along the push, peak
## alpha with a quick fade in and a longer fade out (shares of the life), and
## the water they cross (fractions of the tank height from the wall top).
const STREAK_LIFE_S: float = 1.0
const STREAK_MIN_PX: float = 96.0
const STREAK_MAX_PX: float = 192.0
const STREAK_HEIGHT_PX: float = 26.0
const STREAK_ALPHA: float = 0.7
const STREAK_FADE_IN: float = 0.12
const STREAK_FADE_OUT: float = 0.4
const STREAK_TOP: float = 0.02
const STREAK_BOTTOM: float = 0.98
## Streak speed in pool units per second (round 3: twice 8.1's 40 units/s).
const STREAK_SPEED_UNITS: float = 80.0

var reduce_motion: bool = false:
	set(value):
		reduce_motion = value
		if value:
			_streaks.clear()
			if _streak_layer != null:
				_streak_layer.queue_redraw()

var _phase: Phase = Phase.HIDDEN
var _direction: int = 1
var _strength: int = 0
## Seconds in the current phase (warning: since the arrow appeared; fading:
## since the fade began).
var _time: float = 0.0
var _alpha: float = 0.0
var _fade_from: float = 0.0
var _fade_from_wash: float = 0.0
var _pulse_hz: float = 2.0
var _streak_max: int = 30
var _scale: float = 1.0
var _pixels_per_unit: float = 1.0
var _spawn_wait: float = 0.0
## How far the wash stripes have moved, in pixels (wraps at the stripe step).
var _wash_offset: float = 0.0
## Live streaks: {"position": Vector2 (local), "age": float, "length": float}.
var _streaks: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

@onready var _band: Control = %Band
@onready var _streak_layer: Control = %Streaks


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_streak_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_streak_layer.clip_contents = true
	_band.draw.connect(_draw_band)
	_streak_layer.draw.connect(_draw_streaks)
	_rng.seed = 0x5EA
	_apply_phase_visibility()


## Fits the view to the pool of `layout`: the control covers the tank (the
## inner walls, from the wall top to the floor), the band sits at y 380 to 550
## of the base layout scaled with the pool. Reads the pulse and streak tunables.
func setup(layout: PoolLayout, balance: Balance) -> void:
	_pulse_hz = balance.get_float("current_arrow_pulse_hz")
	_streak_max = balance.get_int("current_streak_max")
	var base: PoolLayout = PoolLayout.new(balance, BASE_VIEWPORT)
	_scale = layout.pixels_per_unit / base.pixels_per_unit
	_pixels_per_unit = layout.pixels_per_unit
	position = Vector2(layout.left_x, layout.wall_top_y)
	size = Vector2(layout.right_x - layout.left_x, layout.floor_y - layout.wall_top_y)
	var band_top: float = layout.wall_top_y + (BAND_TOP_PX - base.wall_top_y) * _scale
	var band_bottom: float = layout.wall_top_y + (BAND_BOTTOM_PX - base.wall_top_y) * _scale
	_band.position = Vector2(0.0, band_top - layout.wall_top_y)
	_band.size = Vector2(size.x, band_bottom - band_top)
	_streak_layer.position = Vector2.ZERO
	_streak_layer.size = size
	_band.queue_redraw()
	_streak_layer.queue_redraw()


## The OS asks for less animation (Android "Remove animations"); false where
## the display server cannot tell.
static func system_reduce_motion() -> bool:
	if DisplayServer.has_method("accessibility_should_reduce_animation"):
		return bool(DisplayServer.call("accessibility_should_reduce_animation"))
	return false


# --- Signals from the CurrentField ---------------------------------------------

## The arrow appears (`current_warning`): `direction` +1 right, -1 left.
func show_warning(direction: int, strength: int, _seconds: float = 0.0) -> void:
	_direction = 1 if direction >= 0 else -1
	_strength = clampi(strength, 1, 3)
	_phase = Phase.WARNING
	_time = 0.0
	_update_alpha()
	_apply_phase_visibility()


## The gust starts (`current_gust_started`): the arrow is solid.
func show_gust(direction: int, strength: int) -> void:
	_direction = 1 if direction >= 0 else -1
	_strength = clampi(strength, 1, 3)
	_phase = Phase.GUST
	_time = 0.0
	_spawn_wait = 0.0
	if not reduce_motion:
		# The surge: half the streaks burst in at once.
		var burst: int = mini(roundi(float(_streak_max) * SURGE_BURST_SHARE), _streak_max)
		while _streaks.size() < burst:
			_streaks.append(_new_streak())
		_streak_layer.queue_redraw()
	_update_alpha()
	_apply_phase_visibility()


## The gust ended by itself: the arrow fades out over FADE_S; the streaks
## already drifting finish their short life.
func end_gust() -> void:
	_start_fade()


## Cut (the whale celebration, the goal, a fail, Restart, leaving the
## level): the arrow fades out over FADE_S and the streaks go at once.
func cancel() -> void:
	_streaks.clear()
	_streak_layer.queue_redraw()
	_start_fade()


## Nothing shown, at once (a new attempt, the menu).
func clear() -> void:
	_phase = Phase.HIDDEN
	_time = 0.0
	_alpha = 0.0
	_streaks.clear()
	_apply_phase_visibility()
	_streak_layer.queue_redraw()


func _start_fade() -> void:
	if _phase == Phase.HIDDEN or _phase == Phase.FADING:
		return
	_fade_from = _alpha
	_fade_from_wash = wash_alpha()
	_phase = Phase.FADING
	_time = 0.0
	_update_alpha()


# --- Time --------------------------------------------------------------------

func _process(delta: float) -> void:
	advance(delta)


## Advances the view by `delta` seconds (`_process`; tests call it directly).
func advance(delta: float) -> void:
	if _phase == Phase.HIDDEN and _streaks.is_empty():
		return
	_time += delta
	if not reduce_motion and _scale > 0.0:
		var wash_speed: float = WASH_SPEED_UNITS * _pixels_per_unit
		_wash_offset = fposmod(_wash_offset + wash_speed * delta, WASH_STRIPE_STEP_PX * _scale)
	if _phase == Phase.FADING and _time >= FADE_S:
		_phase = Phase.HIDDEN
		_time = 0.0
	_update_alpha()
	_step_streaks(delta)
	_apply_phase_visibility()


func _update_alpha() -> void:
	match _phase:
		Phase.WARNING:
			var fade_in: float = clampf(_time / FADE_S, 0.0, 1.0)
			_alpha = fade_in if reduce_motion else fade_in * pulse_at(_time)
		Phase.GUST:
			_alpha = 1.0
		Phase.FADING:
			_alpha = _fade_from * clampf(1.0 - _time / FADE_S, 0.0, 1.0)
		_:
			_alpha = 0.0
	_band.queue_redraw()


## The pulse factor `t` seconds into the warning: 1 at the start, down to
## PULSE_LOW and back `current_arrow_pulse_hz` times a second.
func pulse_at(t: float) -> float:
	return lerpf(PULSE_LOW, 1.0, 0.5 + 0.5 * cos(TAU * _pulse_hz * t))


## The surge now: 1 at the gust start down to 0 after SURGE_S (0 outside the
## gust's start and with Reduce Motion).
func surge_level() -> float:
	if _phase != Phase.GUST or reduce_motion:
		return 0.0
	return clampf(1.0 - _time / SURGE_S, 0.0, 1.0)


## The wash's opacity factor now, 0 to 1: it fades in and out with the arrow
## but never pulses, so the water keeps moving through the warning.
func wash_alpha() -> float:
	match _phase:
		Phase.WARNING:
			return clampf(_time / FADE_S, 0.0, 1.0)
		Phase.GUST:
			return 1.0
		Phase.FADING:
			return _fade_from_wash * clampf(1.0 - _time / FADE_S, 0.0, 1.0)
		_:
			return 0.0


func _apply_phase_visibility() -> void:
	_band.visible = _phase != Phase.HIDDEN
	visible = _phase != Phase.HIDDEN or not _streaks.is_empty()


func _step_streaks(delta: float) -> void:
	var alive: Array[Dictionary] = []
	var speed: float = STREAK_SPEED_UNITS * _pixels_per_unit * float(_direction)
	for streak: Dictionary in _streaks:
		streak["age"] = float(streak["age"]) + delta
		if float(streak["age"]) >= STREAK_LIFE_S:
			continue
		streak["position"] = (streak["position"] as Vector2) + Vector2(speed * delta, 0.0)
		alive.append(streak)
	_streaks = alive
	if _phase == Phase.GUST and not reduce_motion and _streak_max > 0:
		# A steady stream that keeps `current_streak_max` alive at most.
		var every: float = STREAK_LIFE_S / float(_streak_max)
		_spawn_wait -= delta
		while _spawn_wait <= 0.0:
			_spawn_wait += every
			if _streaks.size() < _streak_max:
				_streaks.append(_new_streak())
	_streak_layer.queue_redraw()


func _new_streak() -> Dictionary:
	var length: float = _rng.randf_range(STREAK_MIN_PX, STREAK_MAX_PX) * _scale
	var y: float = _rng.randf_range(STREAK_TOP, STREAK_BOTTOM) * _streak_layer.size.y
	return {"position": Vector2(_rng.randf_range(0.0, size.x), y), "age": 0.0, "length": length}


# --- Drawing -----------------------------------------------------------------

func _draw_band() -> void:
	var wash: float = wash_alpha()
	if _alpha <= 0.0 and wash <= 0.0:
		return
	var band: Vector2 = _band.size
	# The wash fades with the arrow but does not pulse: the water stays.
	_feathered(0.0, band.x, Color(BAND_TINT, BAND_TINT.a * wash))
	_draw_wash_stripes(band, wash)
	var surge: float = surge_level()
	if surge > 0.0:
		_feathered(0.0, band.x, Color(1.0, 1.0, 1.0, SURGE_FLASH_ALPHA * surge))
	var modulate_colour: Color = Color(1.0, 1.0, 1.0, _alpha)
	var centre: Vector2 = band * 0.5
	# Mirror the whole group about the band's centre for a push to the left.
	_band.draw_set_transform(centre, 0.0, Vector2(float(_direction), 1.0))
	for rect: Rect2 in chevron_rects_local():
		_band.draw_texture_rect(CHEVRON_TEXTURE, rect, false, modulate_colour)
	_band.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Soft brighter stripes across the band moving with the push, repeated
## across the width: each fades in from 0 at its left side to the peak and
## out to 0 at its right side, and has the band's top and bottom feather.
func _draw_wash_stripes(band: Vector2, wash: float) -> void:
	var step: float = WASH_STRIPE_STEP_PX * _scale
	var width: float = WASH_STRIPE_PX * _scale
	if step <= 0.0 or wash <= 0.0:
		return
	var offset: float = _wash_offset if _direction > 0 else -_wash_offset
	var x: float = fposmod(offset, step) - step
	var peak: Color = Color(1.0, 1.0, 1.0, WASH_STRIPE_PEAK_ALPHA * wash)
	var soft: float = width * WASH_STRIPE_SOFT
	while x < band.x:
		_soft_columns([x, x + soft, x + width - soft, x + width], [0.0, 1.0, 1.0, 0.0], peak, band.x)
		x += step


## A stripe's alpha share at `x` px across it (0 at both sides, 1 in the
## middle; tests, QA).
func stripe_profile_at(x: float) -> float:
	var width: float = WASH_STRIPE_PX * _scale
	var soft: float = width * WASH_STRIPE_SOFT
	if soft <= 0.0:
		return 1.0
	return clampf(minf(x, width - x) / soft, 0.0, 1.0)


## Vertical strips between the columns `xs` whose alpha shares `shares` (one
## per column) blend linearly across, times the band's top and bottom feather
## (vertex colours, one batch). The part outside 0 to `limit` is cut, with
## the share at the cut interpolated, so a stripe leaving the band keeps its
## soft profile.
func _soft_columns(xs: Array[float], shares: Array[float], colour: Color, limit: float) -> void:
	for index: int in xs.size() - 1:
		var left: float = xs[index]
		var right: float = xs[index + 1]
		if right <= left or right <= 0.0 or left >= limit:
			continue
		var cut_left: float = maxf(left, 0.0)
		var cut_right: float = minf(right, limit)
		var left_share: float = lerpf(shares[index], shares[index + 1], (cut_left - left) / (right - left))
		var right_share: float = lerpf(shares[index], shares[index + 1], (cut_right - left) / (right - left))
		_feathered(cut_left, cut_right, colour, left_share, right_share)


## The band's feather now (px): BAND_FEATHER_PX at the pool's scale, at most
## a third of the band.
func band_feather_px() -> float:
	return minf(BAND_FEATHER_PX * _scale, _band.size.y / 3.0)


## The band's alpha share at `y` px from its top (0 at both edges, 1 inside
## the feather; tests, QA).
func band_profile_at(y: float) -> float:
	var feather: float = band_feather_px()
	if feather <= 0.0:
		return 1.0
	var height: float = _band.size.y
	return clampf(minf(y, height - y) / feather, 0.0, 1.0)


## A full-height strip of the band from `left` to `right` in `colour`, its top
## and bottom feather fading to 0 (three vertex-coloured quads, one batch);
## its alpha times `left_share` at its left side and `right_share` at its
## right side.
func _feathered(left: float, right: float, colour: Color, left_share: float = 1.0, right_share: float = 1.0) -> void:
	var height: float = _band.size.y
	var feather: float = band_feather_px()
	var rows: Array[float] = [0.0, feather, height - feather, height]
	var row_shares: Array[float] = [0.0, 1.0, 1.0, 0.0]
	for row: int in 3:
		var top: float = rows[row]
		var bottom: float = rows[row + 1]
		if bottom <= top:
			continue
		var a: float = colour.a
		_band.draw_polygon(PackedVector2Array([
			Vector2(left, top), Vector2(right, top), Vector2(right, bottom), Vector2(left, bottom),
		]), PackedColorArray([
			Color(colour, a * left_share * row_shares[row]), Color(colour, a * right_share * row_shares[row]),
			Color(colour, a * right_share * row_shares[row + 1]), Color(colour, a * left_share * row_shares[row + 1]),
		]))


func _draw_streaks() -> void:
	for streak: Dictionary in _streaks:
		var alpha: float = streak_alpha(float(streak["age"]))
		var length: float = float(streak["length"])
		var height: float = STREAK_HEIGHT_PX * _scale
		var rect: Rect2 = Rect2(Vector2(-length * 0.5, -height * 0.5), Vector2(length, height))
		_streak_layer.draw_set_transform(streak["position"] as Vector2, 0.0, Vector2(float(_direction), 1.0))
		_streak_layer.draw_texture_rect(STREAK_TEXTURE, rect, false, Color(1.0, 1.0, 1.0, alpha))
	_streak_layer.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A streak's opacity at `age` seconds: a quick fade in, a longer fade out.
func streak_alpha(age: float) -> float:
	var life: float = clampf(age / STREAK_LIFE_S, 0.0, 1.0)
	var fade_in: float = clampf(life / STREAK_FADE_IN, 0.0, 1.0)
	var fade_out: float = clampf((1.0 - life) / STREAK_FADE_OUT, 0.0, 1.0)
	return STREAK_ALPHA * fade_in * fade_out


## The chevrons' rects around the band's centre, before the left flip: the
## strength's 1 to 3 chevrons, each CHEVRON_PX tall, CHEVRON_STEP_PX apart.
func chevron_rects_local() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var side: float = minf(CHEVRON_PX * _scale, _band.size.y)
	var step: float = CHEVRON_STEP_PX * _scale
	var count: int = chevron_count()
	var first: float = -step * float(count - 1) * 0.5
	for index: int in count:
		var centre_x: float = first + step * float(index)
		rects.append(Rect2(Vector2(centre_x - side * 0.5, -side * 0.5), Vector2(side, side)))
	return rects


# --- Queries (tests, QA) -----------------------------------------------------

func phase() -> Phase:
	return _phase


## Chevrons drawn now (0 while hidden).
func chevron_count() -> int:
	return _strength if _phase != Phase.HIDDEN else 0


## +1 the chevrons point right, -1 left.
func arrow_direction() -> int:
	return _direction


## The arrow's opacity now, 0 to 1 (on top of the art's own 80 %).
func arrow_alpha() -> float:
	return _alpha if _phase != Phase.HIDDEN else 0.0


func is_arrow_visible() -> bool:
	return _band.visible and arrow_alpha() > 0.0


## The band's rect in the world (the game's) coordinates.
func band_rect() -> Rect2:
	return Rect2(position + _band.position, _band.size)


func streak_count() -> int:
	return _streaks.size()


## The live streaks' positions in this control's coordinates.
func streak_positions() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for streak: Dictionary in _streaks:
		result.append(streak["position"] as Vector2)
	return result
