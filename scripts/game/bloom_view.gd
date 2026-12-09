class_name BloomView
extends Node2D
## The Plankton bloom glow on screen (m5-design.md 3.2, 8.1; SOU-184): a
## gold-green wash rising from the floor over the whole water, at most
## MAX_ALPHA opacity (so an arrow, a shark marker, the timer ring and the HUD
## stay readable), with at most `bloom_mote_max` glowing motes drifting up.
## It sits in the world just above the pool drawing and under the pieces, and
## is never a collider (a Node2D catches no touch).
##
## Purely cosmetic: `presence_source` (the game binds `BloomEvent.presence`)
## gives how strongly it shows, 0 to 1: it fades in over the 2.0 s glow,
## holds for the effect and fades over its last 1.0 s. Read every frame in
## `_process`, so it freezes with the level clock and is gone after a reset.
##
## Reduce Motion: a still wash with a plain fade; no pulse and no motes.

## Gold-green, the glow's colour (8.1). The alpha comes from below.
const GLOW_COLOUR: Color = Color("#D8F06A")
## The wash's opacity at the floor and at the surface at full presence. The
## floor value is the 25% limit of 8.1.
const MAX_ALPHA: float = 0.25
const SURFACE_ALPHA: float = 0.08
## The slow breathing of the wash: share of the alpha and rate.
const PULSE_SHARE: float = 0.15
const PULSE_HZ: float = 0.5
## Motes: radius range in pool units, rise speed range in units/s, peak alpha.
const MOTE_MIN_UNITS: float = 0.35
const MOTE_MAX_UNITS: float = 0.7
const MOTE_MIN_SPEED: float = 4.0
const MOTE_MAX_SPEED: float = 9.0
const MOTE_ALPHA: float = 0.85
const MOTE_COLOUR: Color = Color("#FFF6B0")
## Bands of the wash (vertical steps of the gradient).
const BANDS: int = 12

## Returns 0 to 1; unbound: hidden.
var presence_source: Callable = Callable()
var reduce_motion: bool = false

var _layout: PoolLayout
var _mote_max: int = 24
var _time: float = 0.0
var _presence: float = 0.0
## Each mote: x fraction, speed (units/s), radius (units), start offset 0..1.
var _motes: Array[Vector4] = []


func setup(layout: PoolLayout, balance: Balance) -> void:
	_layout = layout
	_mote_max = maxi(balance.get_int("bloom_mote_max"), 0)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 0xB100
	_motes.clear()
	for index: int in _mote_max:
		_motes.append(Vector4(
			rng.randf_range(0.04, 0.96),
			rng.randf_range(MOTE_MIN_SPEED, MOTE_MAX_SPEED),
			rng.randf_range(MOTE_MIN_UNITS, MOTE_MAX_UNITS),
			rng.randf()))
	queue_redraw()


func _process(delta: float) -> void:
	advance(delta)


## Reads the presence and moves the motes by `delta` seconds (`_process`;
## tests call it directly).
func advance(delta: float) -> void:
	var now: float = presence()
	if now <= 0.0 and _presence <= 0.0:
		return
	_presence = now
	_time += delta
	visible = _presence > 0.0
	queue_redraw()


## How strongly the glow shows now, 0 to 1 (the source, read live).
func presence() -> float:
	if not presence_source.is_valid():
		return 0.0
	return clampf(float(presence_source.call()), 0.0, 1.0)


## The wash's opacity at the floor now (0 to MAX_ALPHA).
func floor_alpha() -> float:
	var breathing: float = 1.0
	if not reduce_motion:
		breathing = 1.0 - PULSE_SHARE * (0.5 + 0.5 * sin(TAU * PULSE_HZ * _time))
	return MAX_ALPHA * presence() * breathing


## Motes drawn now (0 with Reduce Motion or while hidden).
func mote_count() -> int:
	if reduce_motion or presence() <= 0.0:
		return 0
	return _motes.size()


func _draw() -> void:
	if _layout == null or _presence <= 0.0:
		return
	var left: float = _layout.left_x
	var right: float = _layout.right_x
	var top: float = _layout.wall_top_y
	var bottom: float = _layout.floor_y
	var span: float = bottom - top
	var bottom_alpha: float = floor_alpha()
	var top_alpha: float = bottom_alpha * SURFACE_ALPHA / MAX_ALPHA
	for band: int in BANDS:
		var y0: float = top + span * float(band) / float(BANDS)
		var y1: float = top + span * float(band + 1) / float(BANDS)
		var t0: float = float(band) / float(BANDS)
		var t1: float = float(band + 1) / float(BANDS)
		var points: PackedVector2Array = PackedVector2Array([
			Vector2(left, y0), Vector2(right, y0), Vector2(right, y1), Vector2(left, y1),
		])
		var a0: Color = Color(GLOW_COLOUR, lerpf(top_alpha, bottom_alpha, t0))
		var a1: Color = Color(GLOW_COLOUR, lerpf(top_alpha, bottom_alpha, t1))
		draw_polygon(points, PackedColorArray([a0, a0, a1, a1]))
	if mote_count() == 0:
		return
	var travel: float = maxf(span, 1.0)
	var width: float = right - left
	for mote: Vector4 in _motes:
		var rise: float = fposmod(mote.w * travel + _time * _layout.px(mote.y), travel)
		var y: float = bottom - rise
		var life: float = rise / travel
		# Fade in off the floor, fade out near the surface.
		var fade: float = clampf(life / 0.15, 0.0, 1.0) * clampf((1.0 - life) / 0.25, 0.0, 1.0)
		var x: float = left + width * mote.x + sin(rise * 0.02 + mote.w * 6.0) * _layout.px(0.6)
		var radius: float = _layout.px(mote.z)
		var alpha: float = MOTE_ALPHA * fade * _presence
		draw_circle(Vector2(x, y), radius * 2.0, Color(GLOW_COLOUR, alpha * 0.25))
		draw_circle(Vector2(x, y), radius, Color(MOTE_COLOUR, alpha))
