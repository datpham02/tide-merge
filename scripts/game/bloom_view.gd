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
## Phase 4 (phase4-effects.md 8.2, SOU-262): the wash is one polygon with
## vertex colours (no steps), and each mote is one `fx_mote.png` texture rect
## tinted MOTE_COLOUR (all of one texture in one canvas item, so they batch).
##
## Reduce Motion: a still wash with a plain fade; no pulse and no motes.

const MOTE_TEXTURE: Texture2D = preload("res://assets/fx/fx_mote.png")
## A mote's drawn box is its radius times this (the old halo's span).
const MOTE_BOX_PER_RADIUS: float = 4.0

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

## Returns 0 to 1; unbound: hidden.
var presence_source: Callable = Callable()
var reduce_motion: bool = false

var _layout: PoolLayout
var _mote_max: int = 24
var _time: float = 0.0
var _presence: float = 0.0
## Each mote: x fraction, speed (units/s), radius (units), start offset 0..1.
var _motes: Array[Vector4] = []
## The motes' alphas of the last `mote_rects` call, in its order.
var _mote_alpha: Array[float] = []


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
	var wash: PackedColorArray = wash_colours()
	draw_polygon(PackedVector2Array([
		Vector2(left, top), Vector2(right, top), Vector2(right, bottom), Vector2(left, bottom),
	]), wash)
	if mote_count() == 0:
		return
	var rects: Array[Rect2] = mote_rects()
	for index: int in rects.size():
		draw_texture_rect(MOTE_TEXTURE, rects[index], false, Color(MOTE_COLOUR, _mote_alpha[index]))


## The wash's four vertex colours now (surface left, surface right, floor
## right, floor left): SURFACE_ALPHA to MAX_ALPHA at full presence, breathing.
func wash_colours() -> PackedColorArray:
	var bottom_alpha: float = floor_alpha()
	var top_alpha: float = bottom_alpha * SURFACE_ALPHA / MAX_ALPHA
	var top: Color = Color(GLOW_COLOUR, top_alpha)
	var bottom: Color = Color(GLOW_COLOUR, bottom_alpha)
	return PackedColorArray([top, top, bottom, bottom])


## The motes' boxes now (and their alphas, kept for `_draw` in the same
## order): each rises, sways, fades in off the floor and out near the surface.
func mote_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	_mote_alpha.clear()
	if _layout == null or mote_count() == 0:
		return rects
	var left: float = _layout.left_x
	var bottom: float = _layout.floor_y
	var travel: float = maxf(bottom - _layout.wall_top_y, 1.0)
	var width: float = _layout.right_x - left
	for mote: Vector4 in _motes:
		var rise: float = fposmod(mote.w * travel + _time * _layout.px(mote.y), travel)
		var y: float = bottom - rise
		var life: float = rise / travel
		var fade: float = clampf(life / 0.15, 0.0, 1.0) * clampf((1.0 - life) / 0.25, 0.0, 1.0)
		var x: float = left + width * mote.x + sin(rise * 0.02 + mote.w * 6.0) * _layout.px(0.6)
		var side: float = _layout.px(mote.z) * MOTE_BOX_PER_RADIUS
		rects.append(Rect2(Vector2(x, y) - Vector2(side, side) * 0.5, Vector2(side, side)))
		_mote_alpha.append(MOTE_ALPHA * fade * _presence)
	return rects
