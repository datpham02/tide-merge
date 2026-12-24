class_name Effects
extends Node2D
## Short-lived feel effects (section 11): the merge bubble burst, the score
## pop text, the detached shrink of merged pieces and the whale wave sweep.
## Every effect is a node that frees itself when its tween ends, so they
## pause with the tree. Each one is placed where it starts, so its physics
## interpolation is reset on entry: it appears there instead of gliding in.
##
## M6-08 (m6-design.md 4.5): the merge splash (`merge_splash`) draws the
## equipped merge effect's particle textures and tints; every other effect
## here keeps the Classic bubble (E4).
##
## SOU-222 (m6-design.md 4.5, SOU-220 rule change): an equipped effect draws
## with its own motion profile (the `fx` block of its `data/skins.json` row:
## count, lifetime, size range, speed and one of four motions, `FxProfile`).
## Its particles are pooled Sprite2D children that are hidden and reused when
## a splash ends (no allocation per merge), moved each frame by `advance_fx`.
## Classic, and every splash under Reduce Motion (E6), is the Classic ring.
##
## SOU-250 (phase4-effects.md parts 1.1, 2 and 6): Classic's bubbles take
## `fx_bubble.png` (white 1.0, a linear fade, an 18 px floor), the merge
## splash adds one burst ring, and the blue whale gets its own double ring,
## rising sparkles and caption. Every Classic particle is a pooled Sprite2D
## moved by `advance_fx` as a pure function of its time (`classic_offset`
## and friends), so `tools/render_fx_strip.gd` draws what the game draws, and
## a global live cap (LIVE_CAP) halves and then skips unprotected effects.
##
## SOU-251 (parts 4 and 5): the score pop's combo sizes and its captions
## ("COMBO n", "WAVE"; `score_pop`), Pop's burst ring and ghost bump
## (`pop_burst`, `pop_ghost`) and Shrink's inward ring (`shrink_burst`,
## `bubble_ring_in`), pooled and moved as pure functions of their time.
##
## SOU-252 (parts 9, 11 and 12): the sink's 3 bubbles per piece and the
## picture's sink move (`sink_bubble`, `sink_piece`), the drop trail under the
## pieces (`start_trail`, `trail_layer`), the landing bubbles
## (`landing_bubbles`) and the level clear's white rising sparkles (FX_WHITE),
## pooled, capped and moved as pure functions of their time.

## The procedural bubble's colour (the fallback texture only; since SOU-264
## the Skins screen's Classic card and `tools/check_skin.gd` take
## `fx_bubble.png` at white 1.0, `classic_bubble_texture`); `fx_bubble.png` is
## drawn with white 1.0 (part 2: the texture carries its own alpha).
const BUBBLE_COLOUR: Color = Color(1, 1, 1, 0.8)
const SCORE_COLOUR: Color = Color("#FFF8EA")
const SCORE_OUTLINE: Color = Color("#2B2D42")
## The procedural fallback bubble's side (px), and Classic's drawn box at
## scale 1 (part 2: `32 x clamp(r / 120, 0.35, 1.2)`).
const BUBBLE_TEXTURE_SIZE: int = 32
const CLASSIC_DRAWN_PX: float = 32.0
## Part 2: the drawn box never falls under this (px at 1080 width).
const CLASSIC_DRAWN_MIN_PX: float = 18.0
## The art of parts 2 and 6 (SOU-243) and the Phase 2 sparkle.
const BUBBLE_TEXTURE_PATH: String = "res://assets/fx/fx_bubble.png"
const BURST_RING_TEXTURE_PATH: String = "res://assets/fx/fx_burst_ring.png"
const SPARKLE_TEXTURE_PATH: String = "res://assets/ui/art/phase2/sparkle.png"
## The ring's diameter on the 128 px burst ring canvas (part 13).
const BURST_RING_CANVAS_DIAMETER: float = 100.0
const BURST_RING_CANVAS_PX: float = 128.0
## Part 2: the merge splash's burst ring, 1.8 r to 3.0 r (ring diameter, in
## the new piece's radius) over 0.25 s (ease out), alpha 0.7 to 0.
const BURST_FROM_X: float = 1.8
const MERGE_BURST_TO_X: float = 3.0
const MERGE_BURST_S: float = 0.25
const BURST_ALPHA: float = 0.7
## Part 6: the blue whale's own splash. 10 bubbles on Classic's angles at the
## radius travelling 160 px, 10 at half a step further starting at 0.7 r
## travelling 110 px, over 0.8 s; a burst ring 1.8 r to 3.4 r over 0.3 s.
const WHALE_RING_COUNT: int = 10
const WHALE_OUTER_TRAVEL_PX: float = 160.0
const WHALE_INNER_TRAVEL_PX: float = 110.0
const WHALE_INNER_START_X: float = 0.7
const WHALE_RING_S: float = 0.8
const WHALE_BURST_TO_X: float = 3.4
const WHALE_BURST_S: float = 0.3
## Part 6: 12 rising sparkles, box 24 to 40 px, twinkling 0.7 to 1.2 over 2
## cycles, fading in the last 30 % of their time.
const RISING_SPARKLES: int = 12
const SPARKLE_BOX_MIN_PX: float = 24.0
const SPARKLE_BOX_MAX_PX: float = 40.0
const SPARKLE_TWINKLE_MIN: float = 0.7
const SPARKLE_TWINKLE_MAX: float = 1.2
const SPARKLE_TWINKLE_CYCLES: float = 2.0
const SPARKLE_FADE_FROM: float = 0.7
## The Board operator's review of the pilot strip (SOU-250, 2026-12-21): the
## sparkles rise as a scattered shower, not one level row. Each has its own
## start delay (0 to SPARKLE_DELAY_MAX_S), its own speed (1 +- SPARKLE_SPEED_
## SPREAD), a fixed x jitter (+- SPARKLE_X_JITTER of its slot) and a sideways
## drift (up to SPARKLE_DRIFT of its slot over its life) with a small sway,
## all fixed by the index (the multipliers below), so the motion stays a pure
## function of the time.
const SPARKLE_DELAY_MAX_S: float = 0.3
const SPARKLE_SPEED_SPREAD: float = 0.2
const SPARKLE_X_JITTER: float = 0.3
const SPARKLE_DRIFT: float = 0.6
const SPARKLE_SWAY: float = 0.12
## A sparkle's centre keeps this share of a slot from either wall.
const SPARKLE_WALL_KEEP: float = 0.3
const SPARKLE_DELAY_STRIDE: int = 5
const SPARKLE_SPEED_SPREAD_STEP: float = 0.5698403
const SPARKLE_JITTER_SPREAD: float = 0.4142136
const SPARKLE_DRIFT_SPREAD: float = 0.2360680
## Part 6: the whale caption above the bonus; both pop in from 0.6 to 1.0 in
## 0.15 s (ease out, back), hold, and fade over the last 0.4 s; no rise.
## Board-operator change of part 6 (SOU-250, 2026-12-21): "BLUE WHALE!" is
## the headline at 72 px GOLD_LIGHT with the big numbers' 10 px navy outline,
## the bonus under it at 56 px GOLD (outline 8); part 6 had 36 over 72.
const WHALE_CAPTION_TEXT: String = "BLUE WHALE!"
const WHALE_CAPTION_FONT_PX: int = 72
const WHALE_CAPTION_OUTLINE_PX: int = 10
const WHALE_NUMBER_FONT_PX: int = 56
const WHALE_NUMBER_OUTLINE_PX: int = 8
const WHALE_CAPTION_GAP_PX: float = 10.0
const WHALE_POP_FROM: float = 0.6
const WHALE_POP_S: float = 0.15
const WHALE_FADE_S: float = 0.4
const GOLD: Color = Color("#FFC531")
const GOLD_LIGHT: Color = Color("#FFE27A")
const CAPTION_FONT_PATH: String = "res://assets/ui/fonts/Fredoka-Variable.ttf"
## Fredoka's weight axis ("wght") and the bold weight of the UI theme.
const FONT_WEIGHT_TAG: int = 2003265652
const FONT_WEIGHT_BOLD: float = 700.0
## Part 1.1: live pooled effect sprites. From LIVE_HALF_FROM a new unprotected
## effect draws half its count (rounded up), at LIVE_CAP nothing.
const LIVE_CAP: int = 160
const LIVE_HALF_FROM: int = 120
## Hidden Classic sprites kept for reuse (the cap and a whale's protected 21).
const CLASSIC_POOL_MAX: int = LIVE_CAP + 40
## Tags: a Classic pooled particle, a burst ring, a rising sparkle, the whale
## caption (tests, QA).
const META_CLASSIC: StringName = &"classic_fx"
const META_BURST_RING: StringName = &"burst_ring"
const META_RISING_SPARKLE: StringName = &"rising_sparkle"
const META_WHALE_CAPTION: StringName = &"whale_caption"
## The celebration's clip (Board operator, SOU-250): every sprite of the blue
## whale celebration (the pops, the whale's double ring and burst ring, the
## rising sparkles) is drawn inside the tank's water body. A Polygon2D of the
## water body with `clip_children` only masks its children; it draws nothing.
const TANK_CLIP_NAME: String = "TankClip"
## Points along each rounded bottom corner of the clip polygon.
const TANK_CLIP_CORNER_STEPS: int = 12
## The kinds of a Classic burst's motion.
enum Kind { RING, BURST_RING, SINK, RISE, RING_IN, TRAIL, LAND, GOLDEN }
## SOU-252 (part 9): the sink's bubbles. SINK_BUBBLES per piece leave its rim
## at SINK_ANGLES_DEG and rise SINK_RISE_X radii, box 12 to 20 px, over the
## sink's wait (SINK_BUBBLE_S unless the game gives it). The Board's pilot
## rule (no rigid row): each has its own start (a share of the life), speed
## and outward drift (a share of the radius by the end), and fades over the
## second half of its own time.
const SINK_BUBBLES: int = 3
const SINK_ANGLES_DEG: Array[float] = [-60.0, -90.0, -120.0]
const SINK_RISE_X: float = 2.5
const SINK_BUBBLE_S: float = 0.4
const SINK_BOX_MIN_PX: float = 12.0
const SINK_BOX_MAX_PX: float = 20.0
const SINK_DELAYS: Array[float] = [0.12, 0.0, 0.22]
const SINK_SPEEDS: Array[float] = [0.82, 1.0, 0.68]
const SINK_DRIFT_X: float = 0.35
const SINK_FADE_FROM: float = 0.5
## Part 9: the picture sinks SINK_DROP_X radii and scales to SINK_END_SCALE.
const SINK_DROP_X: float = 0.6
const SINK_END_SCALE: float = 0.8
## SOU-252 (part 12): the drop trail. One bubble every TRAIL_EVERY_S, at most
## TRAIL_MAX_LIVE live, box 10 to 16 px, alpha at most 0.5, within
## TRAIL_SPREAD_X x the radius of the centre line, rising TRAIL_RISE_PX
## (times its own speed, 1 to 1 - TRAIL_SPEED_SPREAD) with a drift of up to
## TRAIL_DRIFT_PX over TRAIL_LIFE_S.
const TRAIL_MAX_LIVE: int = 6
const TRAIL_EVERY_S: float = 0.05
const TRAIL_LIFE_S: float = 0.3
const TRAIL_RISE_PX: float = 20.0
const TRAIL_SPEED_SPREAD: float = 0.25
const TRAIL_DRIFT_PX: float = 4.0
const TRAIL_BOX_MIN_PX: float = 10.0
const TRAIL_BOX_MAX_PX: float = 16.0
const TRAIL_ALPHA_MAX: float = 0.5
const TRAIL_SPREAD_X: float = 0.6
## Part 12: the landing. LAND_COUNT bubbles (box 10 to 14 px) leave the lower
## rim beside the contact point at LAND_RIM_DEG (the mirror of part 12's -45,
## -75, -105, -135 degrees about the horizontal: where those rays leave the
## contact point's side of the piece) and run along the rim's upward tangent,
## so no bubble crosses the piece (the Board's pilot rule: nothing touches
## anything else); each with its own start and speed.
const LAND_COUNT: int = 4
const LAND_RIM_DEG: Array[float] = [45.0, 75.0, 105.0, 135.0]
const LAND_TRAVEL_PX: float = 30.0
const LAND_S: float = 0.3
const LAND_BOX_MIN_PX: float = 10.0
const LAND_BOX_MAX_PX: float = 14.0
const LAND_DELAYS: Array[float] = [0.0, 0.12, 0.06, 0.18]
const LAND_SPEEDS: Array[float] = [1.0, 0.8, 0.9, 0.75]
const LAND_FADE_FROM: float = 0.4
## Part 11: the level clear's sparkles are white (the whale's are GOLD_LIGHT).
const FX_WHITE: Color = Color("#FFFFFF")
const META_SINK_BUBBLE: StringName = &"sink_bubble"
const META_TRAIL: StringName = &"drop_trail"
const META_LANDING: StringName = &"landing_bubble"
## The bloom's doubled score pop and golden pop (m5-design.md 8.1).
const BLOOM_GOLD: Color = Color("#FFD35C")
const BLOOM_MARK: String = "×2"
## Tags for tests and QA: a score pop (true when a bloom pop) and a golden
## pop bubble.
const META_BLOOM_POP: StringName = &"bloom_pop"
const META_GOLDEN_POP: StringName = &"golden_pop"
## SOU-251 (part 4): the score pop's number by combo level (44, 52, 56, 60
## from 4 up), its 8 px navy outline and its box width; the caption ("COMBO
## n" from combo 2, "WAVE" on the sweep's total) at 28 px in FX_CYAN with a
## 6 px navy outline, its ink 4 px under the number's.
const SCORE_FONT_PX: int = 44
const SCORE_FONT_STEPS: Array[int] = [44, 52, 56, 60]
const SCORE_OUTLINE_PX: int = 8
const SCORE_POP_WIDTH: float = 480.0
const FX_CYAN: Color = Color("#6FE3EF")
const COMBO_CAPTION: String = "COMBO %d"
const COMBO_CAPTION_FROM: int = 2
const WAVE_CAPTION: String = "WAVE"
const WAVE_NUMBER_FONT_PX: int = 56
const POP_CAPTION_FONT_PX: int = 28
const POP_CAPTION_OUTLINE_PX: int = 6
const POP_CAPTION_GAP_PX: float = 4.0
## The glyphs whose ink sets a line's height (no descender in either).
const INK_DIGITS: String = "0123456789"
const INK_CAPTION: String = "COMBOWAVE0123456789"
const META_POP_CAPTION: StringName = &"pop_caption"
## The Board's pilot rule "nothing touches anything else" for a score pop: its
## block (number and caption ink) keeps this gap from every piece's circle, and
## is moved at most POP_CLEAR_SIDE_PX sideways and POP_CLEAR_UP_PX up, in
## POP_CLEAR_STEP_PX steps, to find such a place (never down, onto the pile).
const POP_CLEAR_GAP_PX: float = 4.0
const POP_CLEAR_SIDE_PX: float = 160.0
const POP_CLEAR_UP_PX: float = 200.0
const POP_CLEAR_STEP_PX: float = 8.0
## Part 5.1: Pop's ghost bumps to 1.12 over 0.04 s before its 0.08 s shrink.
const POP_BUMP_SCALE: float = 1.12
const POP_BUMP_S: float = 0.04
## Part 5.2: Shrink's inward ring. The bubbles start at 1.6 x the old radius
## and reach the new radius over 0.25 s (ease in), shrinking to 0.6 of their
## box and fading from 1.0 to 0 over the last 40 %; the burst ring shrinks
## from 2.4 r(old) to 1.8 r(new) at alpha 0.5 to 0 over the same 0.25 s.
const SHRINK_IN_FROM_X: float = 1.6
const SHRINK_IN_S: float = 0.25
const SHRINK_IN_END_SCALE: float = 0.6
const SHRINK_IN_FADE_FROM: float = 0.6
const SHRINK_BURST_FROM_X: float = 2.4
const SHRINK_BURST_TO_X: float = 1.8
const SHRINK_BURST_ALPHA: float = 0.5
## Tag of a particle of a skinned merge splash (m6-design.md 4.5; tests, QA).
const META_SKIN_SPLASH: StringName = &"skin_splash"
## An effect folder holds at most this many particle textures (m6 9.2, E2).
const FX_TEXTURES_MAX: int = 2
## E4: a tint never takes the limit-line red.
const LIMIT_RED: Color = Color("#FF5C5C")
## Classic's particle scale is clamp(radius / CLASSIC_SCALE_RADIUS,
## CLASSIC_SCALE_MIN, CLASSIC_SCALE_MAX) (section 11). Its two lower ends (a
## radius of 42 px and of 120 px) are also the ends of an effect's merge-size
## factor (m6 4.5 E3).
const CLASSIC_SCALE_RADIUS: float = 120.0
const CLASSIC_SCALE_MIN: float = 0.35
const CLASSIC_SCALE_MAX: float = 1.2
## Classic's rise: 40 % of its outward travel (also `burst_twinkle`'s, 4.5).
const CLASSIC_RISE: float = 0.4
## Classic's shrink: a particle ends at this share of its size.
const CLASSIC_SHRINK: float = 0.4
## The screen the `size_px` of an effect is given at (m6 4.5: "pixels at
## 1080 px screen width"): the project's base viewport.
const REFERENCE_VIEWPORT: Vector2 = Vector2(1080.0, 1920.0)
## The deterministic size spread of 4.5: particle `i` takes
## min + (max - min) * frac(i * SIZE_SPREAD).
const SIZE_SPREAD: float = 0.618034
## The four motion kinds of an effect's `fx` block (m6 4.5).
const MOTION_BURST_TWINKLE: String = "burst_twinkle"
const MOTION_POP_FALL: String = "pop_fall"
const MOTION_RISE_FLOAT: String = "rise_float"
const MOTION_ORBIT_SWIRL: String = "orbit_swirl"
const MOTIONS: Array[String] = [MOTION_BURST_TWINKLE, MOTION_POP_FALL, MOTION_RISE_FLOAT, MOTION_ORBIT_SWIRL]
## The reach of a profile (m6 4.5 "Reach") is sampled at this many steps of
## its lifetime and every REACH_ANGLE_STEP_DEG of start angle.
const REACH_STEPS: int = 60
const REACH_ANGLE_STEP_DEG: int = 5
## Hidden particles kept for reuse: this many splashes of the equipped count.
const POOL_SPLASHES: int = 4

## Reduce Motion (m6 4.5 E6): the merge splash is Classic's, whatever effect
## is equipped. Read from the system at every game start; tests set it.
var reduce_motion: bool = false

var _balance: Balance
var _layout: PoolLayout
var _bubble_texture: Texture2D
## The equipped merge effect (M6-08): its id, particle textures and tints.
## No texture = Classic (the default, or an effect whose art is not in the
## build, which draws Classic with no error, m6 C9).
var _fx_id: String = ""
var _fx_textures: Array[Texture2D] = []
var _fx_tints: Array[Color] = []
## The equipped effect's motion profile (null for Classic).
var _fx_profile: FxProfile = null
## Screen px per pool unit, and the share of the reference screen's
## (`size_px` is given at 1080 px width and scales with the screen).
var _px_per_unit: float = 1.0
var _size_scale: float = 1.0
## Hidden particles ready for reuse, and the splashes on screen.
var _fx_free: Array[Sprite2D] = []
var _fx_splashes: Array[FxSplash] = []
## Classic's pooled particles (part 1.1): hidden ones ready for reuse, and
## the bursts on screen. The burst ring and sparkle textures (null when the
## art is missing: those effects are then not drawn).
var _burst_ring_texture: Texture2D
var _sparkle_texture: Texture2D
var _classic_free: Array[Sprite2D] = []
var _classic_bursts: Array[ClassicBurst] = []
## The whale captions on screen.
var _captions: Array[CaptionState] = []
## Pop's ghosts on screen (part 5.1).
var _ghosts: Array[GhostState] = []
static var _caption_font: Font = null
## The celebration's clip node (made on first use; the game frees every child
## of this node at a new game, so it is made again then).
var _tank_clip: Polygon2D = null
## Hidden sprites of the clip, kept for reuse (its own pool: they stay its
## children).
var _clip_free: Array[Sprite2D] = []
## The drop trail's layer under the pieces (part 12; the game makes it). Null:
## the trail is drawn in this node.
var trail_layer: Node2D = null
## The falling piece of the trail (null: none), its radius, its clock and the
## bubbles it spawned; the trail layer's hidden sprites.
var _trail_piece: Variant = null
var _trail_radius: float = 0.0
var _trail_clock: float = 0.0
var _trail_spawned: int = 0
var _trail_free: Array[Sprite2D] = []


## One Classic burst on screen (part 1.1, 2, 6): its kind, where and when it
## started, its sizes and the ring index of each of its sprites. Every value
## the sprites take is a pure function of `elapsed` (see `classic_offset`,
## `classic_scale_at`, `classic_alpha_at`, `burst_ring_diameter`).
class ClassicBurst:
	extends RefCounted

	var kind: int = 0
	var at: Vector2 = Vector2.ZERO
	## RING / SINK: the start ring (px), the travel (px), the full count of the
	## ring's angles and the angle offset (a share of one step). BURST_RING:
	## `ring` is the piece's radius, `from_x` / `to_x` the diameters in radii.
	## RISE: `ring` is the rise (px), `spread` the width the sprites cover.
	var ring: float = 0.0
	var travel: float = 0.0
	var count: int = 0
	var angle_offset: float = 0.0
	var from_x: float = 0.0
	var to_x: float = 0.0
	var alpha: float = 1.0
	var spread: float = 0.0
	## The drawn box at t = 0 (px) of a bubble; a sparkle's size by index.
	var side: float = 0.0
	var lifetime: float = 0.0
	var elapsed: float = 0.0
	var is_protected: bool = false
	var sprites: Array[Sprite2D] = []
	var indices: Array[int] = []


## A Pop ghost on screen (part 5.1) and its clock.
class GhostState:
	extends RefCounted

	var node: Node2D = null
	var elapsed: float = 0.0
	var shrink_s: float = 0.0


## The whale caption on screen (part 6) and its clock.
class CaptionState:
	extends RefCounted

	var node: Control = null
	var elapsed: float = 0.0
	var duration: float = 0.0
	var reduce_motion: bool = false


## A motion profile of m6-design.md 4.5: the `fx` block of an effect's row and
## the per-kind constants of `skin_fx_motion_params` (balance.json). Every
## function is a pure function of the particle index and the time share `t`
## (0 at the first frame, 1 at `lifetime`), so a test, the check tool and a
## strip render see exactly what the game draws. Positions are relative to the
## merge point, in px; `px_per_unit` is the screen's pool unit.
class FxProfile:
	extends RefCounted

	var motion: String = ""
	var count: int = 0
	var lifetime: float = 0.0
	var size_min: float = 0.0
	var size_max: float = 0.0
	## Pool units per second (what it drives depends on `motion`, 4.5).
	var speed: float = 0.0
	var fade_start: float = 1.0
	var twinkle_min: float = 1.0
	var twinkle_max: float = 1.0
	var twinkle_cycles: float = 0.0
	var spread: float = 0.0
	var apex_t: float = 0.5
	var spin_turns: float = 0.0
	var sway_units: float = 0.0
	var sway_cycles: float = 0.0
	var shimmer_min: float = 1.0
	var shimmer_cycles: float = 0.0
	var orbit_turns: float = 0.0

	## The profile of an `fx` block, or null when the block is not a
	## well-formed profile (missing field, unknown motion, no count, lifetime,
	## speed or size). The data check (SkinCatalog.fx_profile_errors) says why.
	static func from_data(fx: Variant, motion_params: Variant) -> FxProfile:
		if not fx is Dictionary:
			return null
		var block: Dictionary = fx
		var motion_name: String = str(block.get("motion", ""))
		var sizes: Variant = block.get("size_px", null)
		if not MOTIONS.has(motion_name) or not sizes is Array or (sizes as Array).size() != 2:
			return null
		for key: String in ["count", "lifetime_s", "speed"]:
			if not (block.get(key) is int or block.get(key) is float):
				return null
		for value: Variant in sizes:
			if not (value is int or value is float):
				return null
		var profile: FxProfile = FxProfile.new()
		profile.motion = motion_name
		profile.count = int(block["count"])
		profile.lifetime = float(block["lifetime_s"])
		profile.speed = float(block["speed"])
		profile.size_min = float(sizes[0])
		profile.size_max = float(sizes[1])
		if profile.count < 1 or profile.lifetime <= 0.0 or profile.speed <= 0.0 or profile.size_min <= 0.0:
			return null
		var all_params: Dictionary = motion_params if motion_params is Dictionary else {}
		var params: Dictionary = all_params.get(motion_name, {}) if all_params.get(motion_name) is Dictionary else {}
		profile.fade_start = clampf(float(params.get("fade_start", 1.0)), 0.0, 1.0)
		profile.twinkle_min = float(params.get("twinkle_scale_min", 1.0))
		profile.twinkle_max = float(params.get("twinkle_scale_max", 1.0))
		profile.twinkle_cycles = float(params.get("twinkle_cycles", 0.0))
		profile.spread = deg_to_rad(float(params.get("launch_spread_deg", 0.0)))
		profile.apex_t = maxf(float(params.get("apex_t", 0.5)), 0.01)
		profile.spin_turns = float(params.get("spin_turns", 0.0))
		profile.sway_units = float(params.get("sway_units", 0.0))
		profile.sway_cycles = float(params.get("sway_cycles", 0.0))
		profile.shimmer_min = float(params.get("shimmer_alpha_min", 1.0))
		profile.shimmer_cycles = float(params.get("shimmer_cycles", 0.0))
		profile.orbit_turns = float(params.get("orbit_turns", 0.0))
		return profile

	## The start angle of particle `index`: Classic's ring of `count`.
	func angle_of(index: int) -> float:
		return TAU * float(index) / float(count)

	## The displayed side of particle `index` at 1080 px width and merge-size
	## factor 1.0 (4.5: evenly and deterministically spread, no random number).
	func size_of(index: int) -> float:
		return size_min + (size_max - size_min) * fposmod(float(index) * SIZE_SPREAD, 1.0)

	## Position of particle `index` at time share `t`, relative to the merge
	## point: it starts on the ring of `ring_px` at `angle` (E5).
	func position_at(index: int, angle: float, ring_px: float, px_per_unit: float, t: float) -> Vector2:
		var direction: Vector2 = Vector2.from_angle(angle)
		var start: Vector2 = direction * ring_px
		var v: float = speed * px_per_unit
		var seconds: float = t * lifetime
		match motion:
			MOTION_BURST_TWINKLE:
				# Classic's path: straight out (ease out) with a 40 % rise.
				var travel: float = v * lifetime
				var eased: float = 1.0 - (1.0 - t) * (1.0 - t)
				return start + (direction * travel + Vector2(0.0, -travel * CLASSIC_RISE)) * eased
			MOTION_POP_FALL:
				# Launched up, spread by the side of the ring it starts on, then
				# falling with its highest point at apex_t of the lifetime.
				var launch: float = spread * direction.x
				var up: float = v * cos(launch)
				var gravity: float = up / (apex_t * lifetime)
				return start + Vector2(v * sin(launch) * seconds, -up * seconds + 0.5 * gravity * seconds * seconds)
			MOTION_RISE_FLOAT:
				# Straight up at a constant speed, swaying (the side alternates by index).
				var side: float = 1.0 if index % 2 == 0 else -1.0
				var sway: float = sway_units * px_per_unit * sin(TAU * sway_cycles * t) * side
				return start + Vector2(sway, -v * seconds)
			MOTION_ORBIT_SWIRL:
				# Around the merge point while the radius grows from the ring.
				var radius: float = ring_px + v * seconds
				return Vector2.from_angle(angle + TAU * orbit_turns * t) * radius
		return start

	## The size multiplier of the motion at `t` (burst_twinkle pulses).
	func scale_at(_index: int, t: float) -> float:
		if motion == MOTION_BURST_TWINKLE:
			var mid: float = (twinkle_min + twinkle_max) * 0.5
			return mid + (twinkle_max - twinkle_min) * 0.5 * sin(TAU * twinkle_cycles * t)
		return 1.0

	## The largest size multiplier the motion reaches (for the peak area, E2).
	func peak_scale() -> float:
		return maxf(twinkle_max, 1.0) if motion == MOTION_BURST_TWINKLE else 1.0

	## The rotation of particle `index` at `t`: pop_fall spins (the direction
	## alternates by index), orbit_swirl faces along its path.
	func rotation_at(index: int, angle: float, ring_px: float, px_per_unit: float, t: float) -> float:
		match motion:
			MOTION_POP_FALL:
				return (1.0 if index % 2 == 0 else -1.0) * TAU * spin_turns * t
			MOTION_ORBIT_SWIRL:
				var phi: float = angle + TAU * orbit_turns * t
				var radius: float = ring_px + speed * px_per_unit * t * lifetime
				# d/dt of the position: outward growth plus the turn.
				var velocity: Vector2 = Vector2.from_angle(phi) * speed * px_per_unit * lifetime \
					+ Vector2.from_angle(phi + PI * 0.5) * radius * TAU * orbit_turns
				return velocity.angle()
		return 0.0

	## The alpha of particle `index` at `t` (a share of its texture's): 1, or
	## the rise_float shimmer, until fade_start, then down to 0 at t = 1.
	func alpha_at(_index: int, t: float) -> float:
		var alpha: float = 1.0
		if motion == MOTION_RISE_FLOAT:
			alpha = lerpf(shimmer_min, 1.0, 0.5 + 0.5 * cos(TAU * shimmer_cycles * t))
		if t > fade_start:
			alpha *= clampf((1.0 - t) / maxf(1.0 - fade_start, 0.0001), 0.0, 1.0)
		return alpha

	## The reach of 4.5: the largest distance from the merge point, minus the
	## ring, that a particle reaches along its path, at factor 1.0 and the worst
	## start angle. Sampled at REACH_STEPS steps on a ring of 0 (the distance
	## from the start point, at least the distance from the merge point minus
	## the ring, so a safe upper bound, exact for burst_twinkle and orbit_swirl).
	func reach_px(px_per_unit: float) -> float:
		var reach: float = 0.0
		for degrees: int in range(0, 360, REACH_ANGLE_STEP_DEG):
			for index: int in 2:
				for step: int in REACH_STEPS + 1:
					var t: float = float(step) / float(REACH_STEPS)
					reach = maxf(reach, position_at(index, deg_to_rad(float(degrees)), 0.0, px_per_unit, t).length())
		return reach


## One splash on screen: its particles, where and when it started.
class FxSplash:
	extends RefCounted

	var profile: FxProfile = null
	var at: Vector2 = Vector2.ZERO
	var ring: float = 0.0
	var factor: float = 1.0
	var elapsed: float = 0.0
	var sprites: Array[Sprite2D] = []


func _ready() -> void:
	# AC-13: the equipped effect is read at every game and level start, never
	# during a game (the Skins screen is menu-only).
	# The autoload is reached through the tree, not its bare name, so this
	# script also compiles where autoloads do not exist (tools/check_skin.gd
	# run standalone).
	var events: Node = get_node_or_null("/root/GameEvents")
	if events != null:
		events.connect(&"game_started", _on_game_started)


func setup(balance: Balance, layout: PoolLayout) -> void:
	_balance = balance
	_layout = layout
	if _bubble_texture == null:
		# Part 13: the procedural bubble is only the fallback, so a broken
		# import never breaks a merge.
		_bubble_texture = classic_bubble_texture()
		_burst_ring_texture = _load_texture(BURST_RING_TEXTURE_PATH)
		_sparkle_texture = _load_texture(SPARKLE_TEXTURE_PATH)
	_px_per_unit = layout.pixels_per_unit
	_size_scale = layout.pixels_per_unit / reference_px_per_unit(balance)
	set_process(_has_live_effects())


static func _load_texture(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


## The Classic bubble's texture (fx_bubble.png, or the procedural fallback).
func bubble_texture() -> Texture2D:
	return _bubble_texture


## The Classic bubble the game draws: fx_bubble.png, or the procedural texture
## only when the PNG is not in the build. The Skins screen's Classic card and
## tools/check_skin.gd (Classic's peak area, S17) read it too (SOU-264).
static func classic_bubble_texture() -> Texture2D:
	var loaded: Texture2D = _load_texture(BUBBLE_TEXTURE_PATH)
	return loaded if loaded != null else _make_bubble_texture()


## Screen px per 1080 px of width (`size_px` values are given at 1080).
func size_scale() -> float:
	return _size_scale


## Pool px per unit on the reference screen (1080 px wide), the screen an
## effect's `size_px` and reach are given at (m6 4.5: 10 px per unit).
static func reference_px_per_unit(balance: Balance) -> float:
	return PoolLayout.new(balance, REFERENCE_VIEWPORT).pixels_per_unit


## E3: the merge-size factor of a piece of `radius_ref_px` (px at 1080 width):
## `small_x` up to a radius of 42 px, 1.0 from 120 px, linear in between (the
## two ends of Classic's own scale clamp).
static func merge_size_factor(radius_ref_px: float, small_x: float) -> float:
	var low: float = CLASSIC_SCALE_MIN * CLASSIC_SCALE_RADIUS
	var share: float = clampf((radius_ref_px - low) / (CLASSIC_SCALE_RADIUS - low), 0.0, 1.0)
	return lerpf(small_x, 1.0, share)


## Ring of `merge_particles` Classic bubbles leaving a piece of `radius_px` at
## `at`. Never skinned: the jellyfish dissolve, the blue whale clear, the wave
## sweep, the Pop power-up and the revive pop use it (m6 4.5 E4, D13).
## `clipped`: drawn inside the tank's water body (`tank_clip`; the blue whale
## celebration's pops).
func merge_burst(at: Vector2, radius_px: float, clipped: bool = false) -> void:
	bubble_ring(at, radius_px, _balance.get_int("merge_particles"), clipped)


## The splash of a merge (m6-design.md 4.5). With an effect equipped: its own
## `count` particles, textures and tints, each starting on Classic's ring
## (the piece's radius) on this very frame at full alpha (E5), moved by the
## effect's motion and gone after its `lifetime_s` (E1, E2). Its size grows
## with the merge (E3). Under Reduce Motion, or with Classic equipped, it is
## exactly `merge_burst` (E6): the profile is not used at all.
##
## Classic with motion on (part 2): the ring plus one burst ring drawn under
## the bubbles, 1.8 r to 3.0 r over 0.25 s. Never on a skinned splash and
## never under Reduce Motion.
func merge_splash(at: Vector2, radius_px: float) -> void:
	if reduce_motion:
		merge_burst(at, radius_px)
		return
	if not is_skinned():
		burst_ring(at, radius_px, BURST_FROM_X, MERGE_BURST_TO_X, MERGE_BURST_S, BURST_ALPHA)
		merge_burst(at, radius_px)
		return
	_profile_splash(at, radius_px)


## The equipped merge effect's id, after the fallback: the Classic effect's
## own id when it is equipped or its art is missing ("" before any read).
func merge_effect_id() -> String:
	return _fx_id


## True when merge splashes draw the equipped effect (not Classic).
func is_skinned() -> bool:
	return not _fx_textures.is_empty() and _fx_profile != null


## The equipped effect's motion profile (null for Classic).
func effect_profile() -> FxProfile:
	return _fx_profile


## The particle textures and tints of the equipped effect (empty for Classic).
func effect_textures() -> Array[Texture2D]:
	return _fx_textures


func effect_tints() -> Array[Color]:
	return _fx_tints


## Uses `skin_id` of `catalog` for the merge splash: its 1 or 2 PNG particle
## textures (at most `skin_particle_texture_max_px`), in file-name order, its
## 1 to 3 tints and its motion profile (`fx`). A default, unknown or
## non-effect id, one whose art is not in the build, or one whose `fx` block
## fails the data check (SkinCatalog.fx_profile_errors) gives Classic.
func set_merge_effect(skin_id: String, catalog: SkinCatalog) -> void:
	_fx_textures.clear()
	_fx_tints.clear()
	_fx_profile = null
	_fx_id = skin_id
	if catalog == null or not catalog.has(skin_id) or catalog.category_of(skin_id) != SkinCatalog.CATEGORY_MERGE_EFFECT:
		_fx_id = catalog.default_of(SkinCatalog.CATEGORY_MERGE_EFFECT) if catalog != null else ""
		return
	if catalog.is_default(skin_id):
		return
	var balance: Balance = _balance if _balance != null else Balance.load_default()
	if not SkinCatalog.fx_profile_errors(catalog.fx_block(skin_id), balance).is_empty():
		_fx_id = catalog.default_of(SkinCatalog.CATEGORY_MERGE_EFFECT)
		return
	var profile: FxProfile = FxProfile.from_data(catalog.fx_block(skin_id), balance.values.get("skin_fx_motion_params", {}))
	if profile == null:
		_fx_id = catalog.default_of(SkinCatalog.CATEGORY_MERGE_EFFECT)
		return
	var folder: String = catalog.art_path(skin_id)
	if folder.is_empty() or not DirAccess.dir_exists_absolute(folder):
		_fx_id = catalog.default_of(SkinCatalog.CATEGORY_MERGE_EFFECT)
		return
	if not folder.ends_with("/"):
		folder += "/"
	var max_px: int = _balance.get_int("skin_particle_texture_max_px") if _balance != null else BUBBLE_TEXTURE_SIZE * 2
	# An exported build lists imported files through the resource loader; a
	# plain folder (`user://`, the tests' effects) through DirAccess.
	var listed: PackedStringArray = ResourceLoader.list_directory(folder) if folder.begins_with("res://") else DirAccess.get_files_at(folder)
	var names: Array[String] = []
	for file_name: String in listed:
		if file_name.get_extension().to_lower() == "png":
			names.append(file_name)
	names.sort()
	for file_name: String in names:
		var texture: Texture2D = CreatureTextures._load(folder + file_name)
		if texture != null and texture.get_width() <= max_px and texture.get_height() <= max_px:
			_fx_textures.append(texture)
		if _fx_textures.size() >= FX_TEXTURES_MAX:
			break
	if _fx_textures.is_empty():
		_fx_id = catalog.default_of(SkinCatalog.CATEGORY_MERGE_EFFECT)
		return
	for hex: String in catalog.tints(skin_id):
		if Color.html_is_valid(hex) and Color.html(hex).to_html(false) != LIMIT_RED.to_html(false):
			_fx_tints.append(Color(Color.html(hex), 1.0))
	_fx_profile = profile
	# The first splash of the game takes ready particles, not new ones.
	_prune_free()
	while _fx_free.size() < profile.count:
		_fx_free.append(_new_particle())


## Reads the equipped merge effect and the system Reduce Motion again (a game
## or level start, AC-13): from the game's progress store, else the saved file.
func refresh_equipped() -> void:
	reduce_motion = CurrentView.system_reduce_motion()
	var store: ProgressStore = game_progress(self)
	set_merge_effect(store.equipped_skin(SkinCatalog.CATEGORY_MERGE_EFFECT), store.skin_catalog())


## The progress a game plays with: the economy store of the game that owns
## `node`, else the saved progress file (the test stand-in under the runner).
static func game_progress(node: Node) -> ProgressStore:
	var game: Node = node.owner
	if game != null and game.has_method("economy"):
		var bank: Variant = game.call("economy")
		if bank is Economy and (bank as Economy).store != null:
			return (bank as Economy).store
	return Skins.from_saved_progress().store


func _on_game_started(_variant: String, _tilt_control: String) -> void:
	# Only the game this node belongs to (a bare test node ignores other games).
	if owner != null and owner.has_method("economy"):
		refresh_equipped()


## The smaller ring of `drop_swap_particles` bubbles of a drop timer swap
## (section 11), so it reads as the game changing the piece, not as a merge.
func swap_burst(at: Vector2, radius_px: float) -> void:
	bubble_ring(at, radius_px, _balance.get_int("drop_swap_particles"))


## Ring of `count` Classic bubbles leaving a piece of `radius_px` at `at`:
## straight out (ease out) with a rise, shrinking and fading linearly from
## 1.0 over `merge_particle_lifetime` (Classic's numbers of balance.json, E1;
## the fade is part 2's). Pooled and capped (part 1.1). Returns the sprites
## drawn (fewer than `count` near the cap).
func bubble_ring(at: Vector2, radius_px: float, count: int, clipped: bool = false) -> Array[Sprite2D]:
	var lifetime: float = _balance.get_float("merge_particle_lifetime")
	var travel: float = _layout.px(_balance.get_float("merge_particle_speed")) * lifetime
	return _ring(at, radius_px, travel, count, 0.0, lifetime, classic_side(radius_px, _size_scale), false, clipped)


## Pop's use (part 5.1): Classic's ring plus the burst ring of part 2 at the
## popped piece's radius (1.8 r to 3.0 r over 0.25 s). Under Reduce Motion
## Classic's ring only. Clipped to the tank's water body (`tank_clip`; the
## Board's pilot rule: effects stay inside the tank).
func pop_burst(at: Vector2, radius_px: float) -> void:
	if not reduce_motion:
		burst_ring(at, radius_px, BURST_FROM_X, MERGE_BURST_TO_X, MERGE_BURST_S, BURST_ALPHA, false, true)
	merge_burst(at, radius_px, true)


## Shrink's use (part 5.2): `drop_swap_particles` bubbles moving inward from
## 1.6 x `old_radius_px` to `new_radius_px` and a burst ring shrinking from
## 2.4 r(old) to 1.8 r(new), both over 0.25 s. Under Reduce Motion today's
## outward swap ring (`swap_burst`), no burst ring. Clipped to the tank's
## water body (`tank_clip`).
func shrink_burst(at: Vector2, old_radius_px: float, new_radius_px: float) -> void:
	if reduce_motion:
		swap_burst(at, new_radius_px)
		return
	if new_radius_px > 0.0:
		burst_ring(at, new_radius_px, SHRINK_BURST_FROM_X * old_radius_px / new_radius_px, SHRINK_BURST_TO_X,
			SHRINK_IN_S, SHRINK_BURST_ALPHA, false, true)
	bubble_ring_in(at, SHRINK_IN_FROM_X * old_radius_px, new_radius_px, _balance.get_int("drop_swap_particles"), true)


## A ring of `count` Classic bubbles moving inward (part 5.2): each starts on
## the ring of `from_px` at Classic's angles and reaches the ring of `to_px`
## at SHRINK_IN_S (ease in), shrinking from its box (Classic's box of the
## piece it ends on) to 0.6 of it and fading over the last 40 %. Pooled and
## capped (part 1.1). Returns the sprites drawn. `clipped`: drawn inside the
## tank's water body (`tank_clip`).
func bubble_ring_in(at: Vector2, from_px: float, to_px: float, count: int, clipped: bool = false) -> Array[Sprite2D]:
	var drawn: Array[Sprite2D] = []
	var allowed: int = _allowed(count, false)
	if allowed < 1 or count < 1:
		return drawn
	var burst: ClassicBurst = ClassicBurst.new()
	burst.kind = Kind.RING_IN
	burst.at = at
	burst.ring = from_px
	burst.travel = to_px
	burst.count = count
	burst.lifetime = SHRINK_IN_S
	burst.side = classic_side(to_px, _size_scale)
	for index: int in _spread_indices(count, allowed):
		var sprite: Sprite2D = _take_classic(_bubble_texture, clipped)
		burst.sprites.append(sprite)
		burst.indices.append(index)
		drawn.append(sprite)
	_start(burst)
	return drawn


## Where bubble `index` of an inward ring of `count` is at time share `t`:
## on Classic's angle, from the ring of `from_px` to the ring of `to_px`
## (quadratic ease in).
static func ring_in_offset(index: int, count: int, from_px: float, to_px: float, t: float) -> Vector2:
	var u: float = clampf(t, 0.0, 1.0)
	return Vector2.from_angle(TAU * float(index) / float(maxi(count, 1))) * lerpf(from_px, to_px, u * u)


## An inward bubble's size share at `t` (1 to 0.6, linear).
static func ring_in_scale_at(t: float) -> float:
	return lerpf(1.0, SHRINK_IN_END_SCALE, clampf(t, 0.0, 1.0))


## An inward bubble's alpha at `t`: 1.0, then down to 0 over the last 40 %.
static func ring_in_alpha_at(t: float) -> float:
	var u: float = clampf(t, 0.0, 1.0)
	if u <= SHRINK_IN_FADE_FROM:
		return 1.0
	return clampf((1.0 - u) / (1.0 - SHRINK_IN_FADE_FROM), 0.0, 1.0)


## Pop's ghost (part 5.1): the detached picture scales 1.0 to 1.12 over 0.04 s,
## then to 0 over `seconds` (`merge_shrink_time`), moved by `advance_fx` as
## the pure function `pop_ghost_scale`, and is freed at the end. The body is
## already gone (nothing of play waits on the ghost). Under Reduce Motion the
## plain `shrink_ghost`.
func pop_ghost(visual: PieceVisual, at: Vector2, seconds: float) -> void:
	if reduce_motion:
		shrink_ghost(visual, at, seconds)
		return
	var owner_piece: Node = visual.get_parent()
	if owner_piece != null:
		owner_piece.remove_child(visual)
	visual.blink_enabled = false
	visual.finish_pop()
	visual.position = at
	add_child(visual)
	visual.reset_physics_interpolation()
	var ghost: GhostState = GhostState.new()
	ghost.node = visual
	ghost.shrink_s = seconds
	_ghosts.append(ghost)
	visual.scale = Vector2.ONE * pop_ghost_scale(0.0, seconds)
	set_process(true)


## Pop's ghosts in flight (tests).
func pop_ghost_count() -> int:
	return _ghosts.size()


## Pop's ghost scale at `seconds` after the tap (the tween's linear path; the
## strip tool draws it): 1.0 to 1.12 over 0.04 s, then to 0 over `shrink_s`.
static func pop_ghost_scale(seconds: float, shrink_s: float) -> float:
	if seconds < POP_BUMP_S:
		return lerpf(1.0, POP_BUMP_SCALE, maxf(seconds, 0.0) / POP_BUMP_S)
	return lerpf(POP_BUMP_SCALE, 0.0, clampf((seconds - POP_BUMP_S) / maxf(shrink_s, 0.0001), 0.0, 1.0))


## The burst ring of part 2 (the two bubbles bursting): one `fx_burst_ring`
## at `at` whose ring diameter goes from `from_x` to `to_x` times `radius_px`
## over `seconds` (ease out) while its alpha goes from `alpha` to 0. Drawn
## under the bubbles. Pooled and capped (part 1.1) unless `protect`.
## `clipped`: drawn inside the tank's water body (`tank_clip`).
func burst_ring(at: Vector2, radius_px: float, from_x: float, to_x: float, seconds: float, alpha: float, protect: bool = false, clipped: bool = false) -> Sprite2D:
	if _burst_ring_texture == null or _allowed(1, protect) < 1:
		return null
	var burst: ClassicBurst = ClassicBurst.new()
	burst.kind = Kind.BURST_RING
	burst.at = at
	burst.ring = radius_px
	burst.from_x = from_x
	burst.to_x = to_x
	burst.alpha = alpha
	burst.lifetime = seconds
	burst.is_protected = protect
	var sprite: Sprite2D = _take_classic(_burst_ring_texture, clipped)
	sprite.set_meta(META_BURST_RING, true)
	# Under every other effect sprite of its layer (the bubbles of the same
	# splash); in the clip, under the clip's other sprites.
	sprite.get_parent().move_child(sprite, 0)
	burst.sprites.append(sprite)
	burst.indices.append(0)
	_start(burst)
	return sprite


## The blue whale's own splash (part 6): a double ring of 20 bubbles (10 on
## Classic's angles at the radius travelling 160 px, 10 half a step on from
## 0.7 r travelling 110 px) over 0.8 s, and a burst ring 1.8 r to 3.4 r over
## 0.3 s. Protected: never halved or skipped by the cap. Under Reduce Motion
## it is Classic's ring (`merge_burst`). All of it is clipped to the tank's
## water body (`tank_clip`).
func whale_splash(at: Vector2, radius_px: float) -> void:
	if reduce_motion:
		merge_burst(at, radius_px, true)
		return
	burst_ring(at, radius_px, BURST_FROM_X, WHALE_BURST_TO_X, WHALE_BURST_S, BURST_ALPHA, true, true)
	var side: float = classic_side(radius_px, _size_scale)
	_ring(at, radius_px, WHALE_OUTER_TRAVEL_PX * _size_scale, WHALE_RING_COUNT, 0.0, WHALE_RING_S, side, true, true)
	_ring(at, radius_px * WHALE_INNER_START_X, WHALE_INNER_TRAVEL_PX * _size_scale, WHALE_RING_COUNT, 0.5, WHALE_RING_S, side, true, true)


## The tank's water body in this node's coordinates (the pool's): the inner
## wall edges from the wall top down to the floor, with PoolView's rounded
## bottom corners. Convex.
static func water_body_polygon(layout: PoolLayout) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var radius: float = PoolView.CORNER_RADIUS
	points.append(Vector2(layout.left_x, layout.wall_top_y))
	points.append(Vector2(layout.right_x, layout.wall_top_y))
	var right_centre: Vector2 = Vector2(layout.right_x - radius, layout.floor_y - radius)
	for step: int in TANK_CLIP_CORNER_STEPS + 1:
		var angle: float = PI * 0.5 * float(step) / float(TANK_CLIP_CORNER_STEPS)
		points.append(right_centre + Vector2(cos(angle), sin(angle)) * radius)
	var left_centre: Vector2 = Vector2(layout.left_x + radius, layout.floor_y - radius)
	for step: int in TANK_CLIP_CORNER_STEPS + 1:
		var angle: float = PI * 0.5 + PI * 0.5 * float(step) / float(TANK_CLIP_CORNER_STEPS)
		points.append(left_centre + Vector2(cos(angle), sin(angle)) * radius)
	return points


## The celebration's clip: a Polygon2D of the water body whose children are
## drawn only inside it (`CLIP_CHILDREN_ONLY`: the polygon itself is not
## drawn). Made on first use, again after the game freed it.
func tank_clip() -> Polygon2D:
	if _tank_clip == null or not _alive(_tank_clip):
		_tank_clip = Polygon2D.new()
		_tank_clip.name = TANK_CLIP_NAME
		_tank_clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
		_tank_clip.color = Color.WHITE
		add_child(_tank_clip)
	if _layout != null:
		_tank_clip.polygon = water_body_polygon(_layout)
	return _tank_clip


## The rising sparkles of part 6: RISING_SPARKLES `sparkle.png` tinted
## `tint`, leaving `floor_y` at fixed x positions spread over `left_x` to
## `right_x` and rising toward `surface_y`, all gone by `seconds`, twinkling
## and fading in their last 30 %; scattered by index (`sparkle_offset`).
## Clipped to the tank's water body. Not drawn under Reduce Motion.
func rising_sparkles(left_x: float, right_x: float, floor_y: float, surface_y: float, seconds: float, tint: Color) -> Array[Sprite2D]:
	var drawn: Array[Sprite2D] = []
	if reduce_motion or _sparkle_texture == null:
		return drawn
	var count: int = _allowed(RISING_SPARKLES, false)
	if count < 1:
		return drawn
	var burst: ClassicBurst = ClassicBurst.new()
	burst.kind = Kind.RISE
	burst.at = Vector2(left_x, floor_y)
	burst.spread = right_x - left_x
	burst.ring = floor_y - surface_y
	burst.count = RISING_SPARKLES
	burst.lifetime = seconds
	for index: int in _spread_indices(RISING_SPARKLES, count):
		var sprite: Sprite2D = _take_classic(_sparkle_texture, true)
		sprite.modulate = Color(tint, 1.0)
		sprite.set_meta(META_RISING_SPARKLE, true)
		burst.sprites.append(sprite)
		burst.indices.append(index)
		drawn.append(sprite)
	_start(burst)
	return drawn


## The whale clear's caption (part 6): "BLUE WHALE!" above the bonus, centred
## on `at`, popping in, holding and fading out by `seconds`. Under Reduce
## Motion it fades in and out with no scale. Never catches a touch.
func whale_caption(at: Vector2, bonus: int, seconds: float) -> Control:
	var font: Font = caption_font()
	var box: Control = Control.new()
	box.name = "WhaleCaption"
	box.set_meta(META_WHALE_CAPTION, true)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caption: Label = _caption_label("Caption", WHALE_CAPTION_TEXT, font, WHALE_CAPTION_FONT_PX, GOLD_LIGHT, WHALE_CAPTION_OUTLINE_PX)
	var number: Label = _caption_label("Number", "+%d" % bonus, font, WHALE_NUMBER_FONT_PX, GOLD, WHALE_NUMBER_OUTLINE_PX)
	var caption_h: float = whale_caption_line_height(WHALE_CAPTION_FONT_PX, WHALE_CAPTION_OUTLINE_PX)
	var number_h: float = whale_caption_line_height(WHALE_NUMBER_FONT_PX, WHALE_NUMBER_OUTLINE_PX)
	var width: float = 720.0
	caption.position = Vector2.ZERO
	caption.size = Vector2(width, caption_h)
	number.position = Vector2(0.0, caption_h + WHALE_CAPTION_GAP_PX)
	number.size = Vector2(width, number_h)
	box.add_child(caption)
	box.add_child(number)
	box.size = Vector2(width, caption_h + WHALE_CAPTION_GAP_PX + number_h)
	box.pivot_offset = box.size * 0.5
	box.position = at - box.size * 0.5
	add_child(box)
	box.reset_physics_interpolation()
	var state: CaptionState = CaptionState.new()
	state.node = box
	state.duration = seconds
	state.reduce_motion = reduce_motion
	_captions.append(state)
	_place_caption(state)
	set_process(true)
	return box


## The height of one caption line: the font's line height plus the outline
## on both sides (the Label's own box, so two lines never overlap).
static func whale_caption_line_height(font_px: int, outline_px: int) -> float:
	return caption_font().get_height(font_px) + float(outline_px)


## The captions' font: Fredoka at the theme's bold weight (part 4, 6).
static func caption_font() -> Font:
	if _caption_font == null:
		var variation: FontVariation = FontVariation.new()
		var file: Font = load(CAPTION_FONT_PATH) as Font if ResourceLoader.exists(CAPTION_FONT_PATH) else null
		if file == null:
			_caption_font = ThemeDB.fallback_font
			return _caption_font
		variation.base_font = file
		variation.variation_opentype = {FONT_WEIGHT_TAG: FONT_WEIGHT_BOLD}
		_caption_font = variation
	return _caption_font


static func _caption_label(label_name: String, text: String, font: Font, font_px: int, colour: Color, outline_px: int) -> Label:
	var label: Label = Label.new()
	label.name = label_name
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_px)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", SCORE_OUTLINE)
	label.add_theme_constant_override("outline_size", outline_px)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


## The caption's scale at `seconds` (part 6): 0.6 to 1.0 over 0.15 s with an
## ease out back, then 1.0; always 1.0 under Reduce Motion.
static func whale_caption_scale(seconds: float, still: bool) -> float:
	if still:
		return 1.0
	var x: float = clampf(seconds / WHALE_POP_S, 0.0, 1.0)
	return lerpf(WHALE_POP_FROM, 1.0, ease_out_back(x))


## The caption's alpha at `seconds` of `duration` (part 6): 1 until the last
## 0.4 s, then down to 0 at `duration`; under Reduce Motion it also fades in
## over the pop's 0.15 s.
static func whale_caption_alpha(seconds: float, duration: float, still: bool) -> float:
	var alpha: float = clampf((duration - seconds) / WHALE_FADE_S, 0.0, 1.0)
	if still:
		alpha = minf(alpha, clampf(seconds / WHALE_POP_S, 0.0, 1.0))
	return alpha


## Godot's TRANS_BACK EASE_OUT curve (overshoot 1.70158).
static func ease_out_back(x: float) -> float:
	var s: float = 1.70158
	var u: float = x - 1.0
	return 1.0 + (s + 1.0) * u * u * u + s * u * u


## Classic's drawn bubble box (part 2): `max(18, 32 x clamp(r / 120, 0.35,
## 1.2))`, the floor scaled with the screen.
static func classic_side(radius_px: float, size_scale_value: float) -> float:
	var factor: float = clampf(radius_px / CLASSIC_SCALE_RADIUS, CLASSIC_SCALE_MIN, CLASSIC_SCALE_MAX)
	return maxf(CLASSIC_DRAWN_MIN_PX * size_scale_value, CLASSIC_DRAWN_PX * factor)


## Classic's quadratic ease out (the old Tween's TRANS_QUAD EASE_OUT).
static func ease_out_quad(t: float) -> float:
	return 1.0 - (1.0 - t) * (1.0 - t)


## Where bubble `index` of a Classic ring of `count` is at time share `t`,
## relative to the burst point: it starts on the ring of `ring_px` at angle
## (index + angle_offset) / count, travels `travel_px` out with a 40 % rise
## (ease out).
static func classic_offset(index: int, count: int, ring_px: float, travel_px: float, t: float, angle_offset: float = 0.0) -> Vector2:
	var direction: Vector2 = Vector2.from_angle(TAU * (float(index) + angle_offset) / float(count))
	return direction * ring_px + (direction * travel_px + Vector2(0.0, -travel_px * CLASSIC_RISE)) * ease_out_quad(clampf(t, 0.0, 1.0))


## A Classic bubble's size share at `t` (1 to CLASSIC_SHRINK, linear).
static func classic_scale_at(t: float) -> float:
	return lerpf(1.0, CLASSIC_SHRINK, clampf(t, 0.0, 1.0))


## A Classic bubble's alpha at `t`: linear from 1.0 to 0 (part 2).
static func classic_alpha_at(t: float) -> float:
	return 1.0 - clampf(t, 0.0, 1.0)


## A burst ring's ring diameter (px) at `t` (ease out from `from_x` to `to_x`
## times the radius).
static func burst_ring_diameter(radius_px: float, from_x: float, to_x: float, t: float) -> float:
	return radius_px * lerpf(from_x, to_x, ease_out_quad(clampf(t, 0.0, 1.0)))


## A burst ring's alpha at `t`: `alpha` to 0, linear.
static func burst_ring_alpha(alpha: float, t: float) -> float:
	return alpha * (1.0 - clampf(t, 0.0, 1.0))


## A share in [-1, 1] fixed by `index` and a spread step (no random number).
static func _index_signed(index: int, step: float) -> float:
	return 2.0 * fposmod(float(index) * step + 0.5, 1.0) - 1.0


## A rising sparkle's start delay (s): RISING_SPARKLES even steps from 0 to
## SPARKLE_DELAY_MAX_S, dealt out by index with a stride of
## SPARKLE_DELAY_STRIDE (prime to the count), so neighbours start far apart
## (never more than a quarter of a short `duration`).
static func sparkle_delay(index: int, duration: float) -> float:
	var step: int = posmod(index * SPARKLE_DELAY_STRIDE, RISING_SPARKLES)
	return minf(SPARKLE_DELAY_MAX_S, duration * 0.25) * float(step) / float(RISING_SPARKLES - 1)


## A rising sparkle's speed factor: 1 +- SPARKLE_SPEED_SPREAD by index.
static func sparkle_speed(index: int) -> float:
	return 1.0 + SPARKLE_SPEED_SPREAD * _index_signed(index, SPARKLE_SPEED_SPREAD_STEP)


## A rising sparkle's own time share at `seconds` of a `duration` shower: 0
## until its delay, 1 at `duration` (it lives from its delay to the end).
static func sparkle_time_share(index: int, seconds: float, duration: float) -> float:
	var delay: float = sparkle_delay(index, duration)
	return clampf((seconds - delay) / maxf(duration - delay, 0.0001), 0.0, 1.0)


## True once sparkle `index` has left the floor (its delay is over).
static func sparkle_started(index: int, seconds: float, duration: float) -> bool:
	return seconds >= sparkle_delay(index, duration)


## The rise of sparkle `index` over its life (px): its speed factor times its
## life times a base speed set so the farthest of the `count` just reaches
## `rise_px` (no sparkle passes the surface).
static func sparkle_rise(index: int, count: int, rise_px: float, duration: float) -> float:
	var longest: float = 0.0
	for k: int in count:
		longest = maxf(longest, sparkle_speed(k) * (duration - sparkle_delay(k, duration)))
	if longest <= 0.0:
		return 0.0
	return rise_px * sparkle_speed(index) * (duration - sparkle_delay(index, duration)) / longest


## A rising sparkle's offset from (left, floor) at `seconds` of a `duration`
## shower: its slot's centre with a fixed jitter, drifting sideways and
## swaying a little, rising its own `sparkle_rise` with an ease out over its
## own life; kept SPARKLE_WALL_KEEP of a slot from the walls.
static func sparkle_offset(index: int, count: int, spread_px: float, rise_px: float, seconds: float, duration: float) -> Vector2:
	var slot: float = spread_px / float(maxi(count, 1))
	var t: float = sparkle_time_share(index, seconds, duration)
	var x: float = slot * (float(index) + 0.5 + SPARKLE_X_JITTER * _index_signed(index, SPARKLE_JITTER_SPREAD))
	x += slot * SPARKLE_DRIFT * _index_signed(index, SPARKLE_DRIFT_SPREAD) * t
	x += slot * SPARKLE_SWAY * sin(TAU * (t + fposmod(float(index) * SIZE_SPREAD, 1.0)))
	x = clampf(x, slot * SPARKLE_WALL_KEEP, spread_px - slot * SPARKLE_WALL_KEEP)
	return Vector2(x, -sparkle_rise(index, count, rise_px, duration) * ease_out_quad(t))


## A rising sparkle's box (px at 1080 width): deterministic by index.
static func sparkle_side(index: int) -> float:
	return SPARKLE_BOX_MIN_PX + (SPARKLE_BOX_MAX_PX - SPARKLE_BOX_MIN_PX) * fposmod(float(index) * SIZE_SPREAD, 1.0)


## A rising sparkle's twinkle (0.7 to 1.2, 2 cycles, phases spread by index).
static func sparkle_scale_at(index: int, t: float) -> float:
	var mid: float = (SPARKLE_TWINKLE_MIN + SPARKLE_TWINKLE_MAX) * 0.5
	var amp: float = (SPARKLE_TWINKLE_MAX - SPARKLE_TWINKLE_MIN) * 0.5
	return mid + amp * sin(TAU * (SPARKLE_TWINKLE_CYCLES * t + fposmod(float(index) * SIZE_SPREAD, 1.0)))


## A rising sparkle's alpha at its own time share: 1, then down to 0 over the
## last 30 %.
static func sparkle_alpha_at(t: float) -> float:
	if t <= SPARKLE_FADE_FROM:
		return 1.0
	return clampf((1.0 - t) / (1.0 - SPARKLE_FADE_FROM), 0.0, 1.0)


## Sparkle `index`'s alpha at `seconds` of a `duration` shower: 0 before its
## delay, then `sparkle_alpha_at` of its own time share.
static func sparkle_alpha(index: int, seconds: float, duration: float) -> float:
	if not sparkle_started(index, seconds, duration):
		return 0.0
	return sparkle_alpha_at(sparkle_time_share(index, seconds, duration))


## `drawn` of `count` ring indices, spread evenly round the ring.
static func _spread_indices(count: int, drawn: int) -> Array[int]:
	var result: Array[int] = []
	for k: int in drawn:
		result.append(int(floor(float(k) * float(count) / float(drawn))))
	return result


## The live pooled effect sprites (part 1.1): Classic particles, burst rings,
## sparkles and the profile splashes' particles on screen.
func live_fx_count() -> int:
	var live: int = fx_particles().size()
	for burst: ClassicBurst in _classic_bursts:
		for sprite: Variant in burst.sprites:
			if _alive(sprite) and (sprite as Sprite2D).visible:
				live += 1
	return live


## The live unprotected sprites (the cap's own count, B2).
func live_unprotected_count() -> int:
	var live: int = 0
	for burst: ClassicBurst in _classic_bursts:
		if burst.is_protected:
			continue
		for sprite: Variant in burst.sprites:
			if _alive(sprite) and (sprite as Sprite2D).visible:
				live += 1
	return live


## Part 1.1: how many of `requested` sprites a new effect may draw now. A
## protected one draws all; an unprotected one draws all under
## LIVE_HALF_FROM live, half (rounded up) from there, never past LIVE_CAP,
## and nothing at LIVE_CAP.
func _allowed(requested: int, protect: bool) -> int:
	if protect:
		return requested
	var live: int = live_fx_count()
	if live >= LIVE_CAP:
		return 0
	var count: int = requested if live < LIVE_HALF_FROM else int(ceil(float(requested) / 2.0))
	return mini(count, LIVE_CAP - live)


## A ring burst of `count` angles (fewer drawn near the cap).
func _ring(at: Vector2, ring_px: float, travel: float, count: int, angle_offset: float, lifetime: float, side: float, protect: bool, clipped: bool = false) -> Array[Sprite2D]:
	var drawn: Array[Sprite2D] = []
	var allowed: int = _allowed(count, protect)
	if allowed < 1 or count < 1:
		return drawn
	var burst: ClassicBurst = ClassicBurst.new()
	burst.kind = Kind.RING
	burst.at = at
	burst.ring = ring_px
	burst.travel = travel
	burst.count = count
	burst.angle_offset = angle_offset
	burst.lifetime = lifetime
	burst.side = side
	burst.is_protected = protect
	for index: int in _spread_indices(count, allowed):
		var sprite: Sprite2D = _take_classic(_bubble_texture, clipped)
		burst.sprites.append(sprite)
		burst.indices.append(index)
		drawn.append(sprite)
	_start(burst)
	return drawn


## Puts a new burst's sprites at t = 0 on this frame and starts the clock.
func _start(burst: ClassicBurst) -> void:
	_classic_bursts.append(burst)
	_place_classic(burst)
	for sprite: Sprite2D in burst.sprites:
		sprite.visible = true
		sprite.reset_physics_interpolation()
	set_process(true)


## Puts each sprite of a Classic burst where its motion is at its time.
func _place_classic(burst: ClassicBurst) -> void:
	var t: float = clampf(burst.elapsed / burst.lifetime, 0.0, 1.0) if burst.lifetime > 0.0 else 1.0
	for k: int in burst.sprites.size():
		var entry: Variant = burst.sprites[k]
		if not _alive(entry):
			continue
		var sprite: Sprite2D = entry as Sprite2D
		var index: int = burst.indices[k]
		var texture_side: float = float(maxi(sprite.texture.get_width(), sprite.texture.get_height()))
		match burst.kind:
			Kind.RING:
				sprite.position = burst.at + classic_offset(index, burst.count, burst.ring, burst.travel, t, burst.angle_offset)
				sprite.scale = Vector2.ONE * (burst.side * classic_scale_at(t) / texture_side)
				sprite.modulate.a = classic_alpha_at(t)
			Kind.RING_IN:
				sprite.position = burst.at + ring_in_offset(index, burst.count, burst.ring, burst.travel, t)
				sprite.scale = Vector2.ONE * (burst.side * ring_in_scale_at(t) / texture_side)
				sprite.modulate.a = ring_in_alpha_at(t)
			Kind.SINK:
				sprite.position = burst.at + sink_bubble_offset(index, burst.ring, t)
				sprite.scale = Vector2.ONE * (sink_bubble_side(index) * _size_scale / texture_side)
				sprite.modulate.a = sink_bubble_alpha(index, t)
			Kind.TRAIL:
				sprite.position = burst.at + trail_offset(index, t) * _size_scale
				sprite.scale = Vector2.ONE * (burst.side / texture_side)
				sprite.modulate.a = trail_alpha(t)
			Kind.LAND:
				var side: float = landing_side(index) * _size_scale
				sprite.position = burst.at + landing_offset(index, burst.ring, burst.travel, side, t)
				sprite.scale = Vector2.ONE * (side / texture_side)
				sprite.modulate.a = landing_alpha(index, t)
			Kind.BURST_RING:
				sprite.position = burst.at
				var diameter: float = burst_ring_diameter(burst.ring, burst.from_x, burst.to_x, t)
				var canvas_diameter: float = BURST_RING_CANVAS_DIAMETER * float(sprite.texture.get_width()) / BURST_RING_CANVAS_PX
				sprite.scale = Vector2.ONE * (diameter / canvas_diameter)
				sprite.modulate.a = burst_ring_alpha(burst.alpha, t)
			Kind.RISE:
				var seconds: float = minf(burst.elapsed, burst.lifetime)
				var own_t: float = sparkle_time_share(index, seconds, burst.lifetime)
				sprite.position = burst.at + sparkle_offset(index, burst.count, burst.spread, burst.ring, seconds, burst.lifetime)
				sprite.scale = Vector2.ONE * (sparkle_side(index) * _size_scale * sparkle_scale_at(index, own_t) / texture_side)
				sprite.modulate.a = sparkle_alpha(index, seconds, burst.lifetime)
			Kind.GOLDEN:
				sprite.position = burst.at + classic_offset(index, burst.count, burst.ring, burst.travel, t)
				sprite.scale = Vector2.ONE * (sparkle_side(index) * _size_scale * sparkle_scale_at(index, t) / texture_side)
				sprite.modulate.a = golden_alpha_at(t)


## A hidden Classic sprite from the pool, or a new one when the pool is empty.
## `clipped`: a child of `tank_clip` (drawn inside the water body), from the
## clip's own pool; otherwise a direct child of this node. A sprite never
## changes parent, so no node moves once both pools are warm.
func _take_classic(texture: Texture2D, clipped: bool = false) -> Sprite2D:
	var sprite: Sprite2D = null
	var spare: Array[Sprite2D] = _clip_free if clipped else _classic_free
	while not spare.is_empty():
		var entry: Variant = spare.pop_back()
		if _alive(entry):
			sprite = entry as Sprite2D
			break
	if sprite == null:
		sprite = Sprite2D.new()
		sprite.set_meta(META_CLASSIC, true)
		sprite.visible = false
		(tank_clip() if clipped else self).add_child(sprite)
	sprite.texture = texture
	sprite.modulate = Color.WHITE
	sprite.rotation = 0.0
	return sprite


## Hides a Classic sprite and keeps it for reuse (up to CLASSIC_POOL_MAX).
func _release_classic(entry: Variant) -> void:
	if not _alive(entry):
		return
	var sprite: Sprite2D = entry as Sprite2D
	for tag: StringName in [META_GOLDEN_POP, META_BURST_RING, META_RISING_SPARKLE, META_SINK_BUBBLE, META_TRAIL, META_LANDING]:
		if sprite.has_meta(tag):
			sprite.remove_meta(tag)
	var parent: Node = sprite.get_parent()
	var spare: Array[Sprite2D] = _classic_free
	if parent == _tank_clip:
		spare = _clip_free
	elif parent != null and parent == trail_layer:
		spare = _trail_free
	if spare.size() >= CLASSIC_POOL_MAX:
		sprite.queue_free()
		return
	sprite.visible = false
	spare.append(sprite)


## The Classic bursts on screen (tests, QA).
func classic_burst_count() -> int:
	return _classic_bursts.size()


## The visible Classic sprites (bubbles, burst rings, sparkles), oldest first.
func classic_particles() -> Array[Sprite2D]:
	var result: Array[Sprite2D] = []
	for burst: ClassicBurst in _classic_bursts:
		for sprite: Variant in burst.sprites:
			if _alive(sprite) and (sprite as Sprite2D).visible:
				result.append(sprite as Sprite2D)
	return result


## The whale captions on screen (tests).
func captions() -> Array[Control]:
	var result: Array[Control] = []
	for state: CaptionState in _captions:
		if is_instance_valid(state.node) and not state.node.is_queued_for_deletion():
			result.append(state.node)
	return result


func _place_caption(state: CaptionState) -> void:
	var box: Control = state.node
	# Over every other effect (the sparkles pass behind the words).
	if box.get_index() != get_child_count() - 1:
		move_child(box, get_child_count() - 1)
	var s: float = whale_caption_scale(state.elapsed, state.reduce_motion)
	box.scale = Vector2(s, s)
	box.modulate.a = whale_caption_alpha(state.elapsed, state.duration, state.reduce_motion)


func _has_live_effects() -> bool:
	return not _fx_splashes.is_empty() or not _classic_bursts.is_empty() or not _captions.is_empty() or not _ghosts.is_empty() \
		or _trail_piece != null


## The splash of the equipped profile (see `merge_splash`): `count`
## particles from the pool, placed at t = 0 on this frame.
func _profile_splash(at: Vector2, radius_px: float) -> void:
	var profile: FxProfile = _fx_profile
	var splash: FxSplash = FxSplash.new()
	splash.profile = profile
	splash.at = at
	splash.ring = radius_px
	var small_x: float = _balance.get_float("skin_fx_size_small_merge_x") if _balance.has("skin_fx_size_small_merge_x") else 1.0
	splash.factor = merge_size_factor(radius_px / _size_scale, small_x)
	for index: int in profile.count:
		var particle: Sprite2D = _take_particle()
		particle.texture = _fx_textures[index % _fx_textures.size()]
		particle.modulate = _fx_tints[index % _fx_tints.size()] if not _fx_tints.is_empty() else Color.WHITE
		splash.sprites.append(particle)
	_fx_splashes.append(splash)
	_place(splash)
	for particle: Sprite2D in splash.sprites:
		particle.visible = true
		particle.reset_physics_interpolation()
	set_process(true)


## Moves every profile splash on by `seconds` (the frame's delta; tests call
## it directly). A splash whose lifetime is over hides its particles and gives
## them back to the pool on that same call: nothing outlives `lifetime_s`.
##
## The Classic bursts and the whale captions move on the same clock: a burst
## whose lifetime is over gives its sprites back to the pool on that call.
func advance_fx(seconds: float) -> void:
	var index: int = 0
	while index < _fx_splashes.size():
		var splash: FxSplash = _fx_splashes[index]
		splash.elapsed += seconds
		if splash.elapsed >= splash.profile.lifetime:
			for particle: Variant in splash.sprites:
				_release(particle)
			_fx_splashes.remove_at(index)
			continue
		_place(splash)
		index += 1
	index = 0
	while index < _classic_bursts.size():
		var burst: ClassicBurst = _classic_bursts[index]
		burst.elapsed += seconds
		if burst.elapsed >= burst.lifetime:
			for sprite: Variant in burst.sprites:
				_release_classic(sprite)
			_classic_bursts.remove_at(index)
			continue
		_place_classic(burst)
		index += 1
	_advance_trail(seconds)
	index = 0
	while index < _captions.size():
		var state: CaptionState = _captions[index]
		state.elapsed += seconds
		if not is_instance_valid(state.node) or state.node.is_queued_for_deletion() or state.elapsed >= state.duration:
			if is_instance_valid(state.node) and not state.node.is_queued_for_deletion():
				state.node.queue_free()
			_captions.remove_at(index)
			continue
		_place_caption(state)
		index += 1
	index = 0
	while index < _ghosts.size():
		var ghost: GhostState = _ghosts[index]
		ghost.elapsed += seconds
		if not is_instance_valid(ghost.node) or ghost.node.is_queued_for_deletion() or ghost.elapsed >= POP_BUMP_S + ghost.shrink_s:
			if is_instance_valid(ghost.node) and not ghost.node.is_queued_for_deletion():
				ghost.node.queue_free()
			_ghosts.remove_at(index)
			continue
		ghost.node.scale = Vector2.ONE * pop_ghost_scale(ghost.elapsed, ghost.shrink_s)
		index += 1
	if not _has_live_effects():
		set_process(false)


## The profile splashes on screen (tests, QA).
func fx_splash_count() -> int:
	return _fx_splashes.size()


## The particles of the profile splashes on screen, oldest splash first.
func fx_particles() -> Array[Sprite2D]:
	var result: Array[Sprite2D] = []
	for splash: FxSplash in _fx_splashes:
		for particle: Variant in splash.sprites:
			if _alive(particle):
				result.append(particle as Sprite2D)
	return result


## The hidden particles waiting for reuse: the profile's and Classic's.
func fx_pool_size() -> int:
	_prune_free()
	for spare: Array[Sprite2D] in [_classic_free, _clip_free, _trail_free]:
		var index: int = spare.size() - 1
		while index >= 0:
			if not _alive(spare[index]):
				spare.remove_at(index)
			index -= 1
	return _fx_free.size() + _classic_free.size() + _clip_free.size() + _trail_free.size()


func _process(delta: float) -> void:
	advance_fx(delta)


## Puts each particle of `splash` where its motion is at its elapsed time.
func _place(splash: FxSplash) -> void:
	var profile: FxProfile = splash.profile
	var t: float = clampf(splash.elapsed / profile.lifetime, 0.0, 1.0)
	for index: int in splash.sprites.size():
		var entry: Variant = splash.sprites[index]
		if not _alive(entry):
			continue
		var particle: Sprite2D = entry as Sprite2D
		var angle: float = profile.angle_of(index)
		particle.position = splash.at + profile.position_at(index, angle, splash.ring, _px_per_unit, t)
		particle.rotation = profile.rotation_at(index, angle, splash.ring, _px_per_unit, t)
		var side: float = float(maxi(particle.texture.get_width(), particle.texture.get_height()))
		var drawn: float = profile.size_of(index) * _size_scale * splash.factor * profile.scale_at(index, t)
		particle.scale = Vector2.ONE * (drawn / side)
		particle.modulate.a = profile.alpha_at(index, t)


func _new_particle() -> Sprite2D:
	var particle: Sprite2D = Sprite2D.new()
	particle.set_meta(META_SKIN_SPLASH, true)
	# The Skin effects' 128 px textures are drawn at 24 to 64 px: sample their
	# mipmaps (on in the import), not the project's plain linear filter (SOU-264).
	particle.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	particle.visible = false
	add_child(particle)
	return particle


## A hidden particle from the pool, or a new one when the pool is empty.
## (The game frees every child of this node at a new game or the menu.)
func _take_particle() -> Sprite2D:
	while not _fx_free.is_empty():
		var entry: Variant = _fx_free.pop_back()
		if _alive(entry):
			return entry as Sprite2D
	return _new_particle()


## Hides a particle and keeps it for the next splash (up to POOL_SPLASHES
## splashes of the equipped count; more are freed).
func _release(entry: Variant) -> void:
	if not _alive(entry):
		return
	var particle: Sprite2D = entry as Sprite2D
	var keep: int = POOL_SPLASHES * (_fx_profile.count if _fx_profile != null else 0)
	if _fx_free.size() >= keep:
		particle.queue_free()
		return
	particle.visible = false
	_fx_free.append(particle)


func _prune_free() -> void:
	var index: int = _fx_free.size() - 1
	while index >= 0:
		if not _alive(_fx_free[index]):
			_fx_free.remove_at(index)
		index -= 1


## A particle that is still a live child (not freed or about to be).
static func _alive(entry: Variant) -> bool:
	return is_instance_valid(entry) and not (entry as Node).is_queued_for_deletion()


## The bubbles of a sinking piece (Game Over, part 9): SINK_BUBBLES
## `fx_bubble` (box 12 to 20 px) leave the top of the piece of `radius_px` at
## `at` at -60, -90 and -120 degrees and rise 2.5 radii, each with its own
## start, speed and outward drift (`sink_bubble_offset`), all gone by
## `seconds` (the sink's wait, `game_over_sink_time`). Unprotected under the
## live cap (part 1.1), clipped to the tank's water body. None under Reduce
## Motion. Returns the sprites drawn.
func sink_bubble(at: Vector2, radius_px: float, seconds: float = SINK_BUBBLE_S) -> Array[Sprite2D]:
	var drawn: Array[Sprite2D] = []
	if reduce_motion:
		return drawn
	var allowed: int = _allowed(SINK_BUBBLES, false)
	if allowed < 1:
		return drawn
	var burst: ClassicBurst = ClassicBurst.new()
	burst.kind = Kind.SINK
	burst.at = at
	burst.ring = radius_px
	burst.count = SINK_BUBBLES
	burst.lifetime = seconds
	for index: int in _spread_indices(SINK_BUBBLES, allowed):
		var sprite: Sprite2D = _take_classic(_bubble_texture, true)
		sprite.set_meta(META_SINK_BUBBLE, true)
		burst.sprites.append(sprite)
		burst.indices.append(index)
		drawn.append(sprite)
	_start(burst)
	return drawn


## Sink bubble `index`'s own time share at the burst's share `t`: 0 until its
## delay, 1 at the end of the burst.
static func sink_bubble_time(index: int, t: float) -> float:
	var delay: float = SINK_DELAYS[posmod(index, SINK_BUBBLES)]
	return clampf((t - delay) / (1.0 - delay), 0.0, 1.0)


## Where sink bubble `index` is at the burst's share `t`, from the piece's
## centre: it leaves the rim at its angle and rises its own share of
## SINK_RISE_X radii (ease out) while drifting outward.
static func sink_bubble_offset(index: int, radius_px: float, t: float) -> Vector2:
	var k: int = posmod(index, SINK_BUBBLES)
	var direction: Vector2 = Vector2.from_angle(deg_to_rad(SINK_ANGLES_DEG[k]))
	var u: float = sink_bubble_time(index, t)
	var rise: float = SINK_RISE_X * radius_px * SINK_SPEEDS[k] * ease_out_quad(u)
	return direction * radius_px + Vector2(direction.x * SINK_DRIFT_X * radius_px * u, -rise)


## A sink bubble's box at 1080 px width: 12 to 20 px by index.
static func sink_bubble_side(index: int) -> float:
	return SINK_BOX_MIN_PX + (SINK_BOX_MAX_PX - SINK_BOX_MIN_PX) * fposmod(float(index) * SIZE_SPREAD, 1.0)


## A sink bubble's alpha at the burst's share `t`: 0 before its delay, 1,
## then down to 0 over the second half of its own time.
static func sink_bubble_alpha(index: int, t: float) -> float:
	if t < SINK_DELAYS[posmod(index, SINK_BUBBLES)]:
		return 0.0
	var u: float = sink_bubble_time(index, t)
	if u <= SINK_FADE_FROM:
		return 1.0
	return clampf((1.0 - u) / (1.0 - SINK_FADE_FROM), 0.0, 1.0)


## The sink of a piece's picture (part 9): over `seconds` (ease in) it moves
## down SINK_DROP_X x `radius_px`, scales to SINK_END_SCALE and fades to 0
## (`apply_sink`). The picture stays the piece's child; a revive brings it
## back. Returns the tween (on the picture, so it pauses with the tree).
func sink_piece(visual: Node2D, radius_px: float, seconds: float) -> Tween:
	var tween: Tween = visual.create_tween()
	tween.tween_method(_apply_sink.bind(visual, radius_px), 0.0, 1.0, seconds)
	return tween


func _apply_sink(t: float, visual: Node2D, radius_px: float) -> void:
	if is_instance_valid(visual):
		apply_sink(t, visual, radius_px)


## The sunk pose at share `t` (0 to 1, the ease in applied here).
static func apply_sink(t: float, visual: Node2D, radius_px: float) -> void:
	var u: float = sink_share(t)
	visual.position.y = SINK_DROP_X * radius_px * u
	visual.scale = Vector2.ONE * lerpf(1.0, SINK_END_SCALE, u)
	visual.modulate.a = 1.0 - u


## The sink's ease in (quadratic) at `t`.
static func sink_share(t: float) -> float:
	var u: float = clampf(t, 0.0, 1.0)
	return u * u


## The drop trail (part 12): while `piece` (a creature; the game never passes
## a special) falls, one `fx_bubble` every TRAIL_EVERY_S at its upper edge,
## at most TRAIL_MAX_LIVE live, drawn in `trail_layer` (under the pieces).
## Ends at its first contact (`has_landed`) or `stop_trail`. None under
## Reduce Motion.
func start_trail(piece: Node2D, radius_px: float) -> void:
	if reduce_motion:
		stop_trail()
		return
	_trail_piece = piece
	_trail_radius = radius_px
	_trail_clock = 0.0
	_trail_spawned = 0
	set_process(true)


## Ends the trail (only `piece`'s when given: a later drop's trail goes on).
func stop_trail(piece: Node2D = null) -> void:
	if piece == null or _trail_piece == null or not _alive(_trail_piece) or _trail_piece == piece:
		_trail_piece = null


## True while a trail spawns bubbles.
func trail_active() -> bool:
	return _trail_piece != null and _alive(_trail_piece)


## The visible trail bubbles (tests, QA).
func trail_particles() -> Array[Sprite2D]:
	var result: Array[Sprite2D] = []
	for burst: ClassicBurst in _classic_bursts:
		if burst.kind != Kind.TRAIL:
			continue
		for sprite: Variant in burst.sprites:
			if _alive(sprite) and (sprite as Sprite2D).visible:
				result.append(sprite as Sprite2D)
	return result


## Where trail bubble `n` (the n-th of a drop) leaves the piece, from its
## centre: on its upper edge, within TRAIL_SPREAD_X x the radius of its centre
## line (spread by `n`).
static func trail_spawn_offset(n: int, radius_px: float) -> Vector2:
	var dx: float = TRAIL_SPREAD_X * radius_px * _index_signed(n, SIZE_SPREAD)
	return Vector2(dx, -sqrt(maxf(radius_px * radius_px - dx * dx, 0.0)))


## Trail bubble `n` at its share `t` of TRAIL_LIFE_S, from where it left: up
## TRAIL_RISE_PX times its own speed (ease out) with its own small drift.
static func trail_offset(n: int, t: float) -> Vector2:
	var u: float = clampf(t, 0.0, 1.0)
	var speed: float = 1.0 - TRAIL_SPEED_SPREAD * (0.5 + 0.5 * _index_signed(n, SPARKLE_SPEED_SPREAD_STEP))
	var drift: float = TRAIL_DRIFT_PX * _index_signed(n, SPARKLE_DRIFT_SPREAD)
	return Vector2(drift * u, -TRAIL_RISE_PX * speed * ease_out_quad(u))


## A trail bubble's box at 1080 px width: 10 to 16 px by `n`.
static func trail_side(n: int) -> float:
	return TRAIL_BOX_MIN_PX + (TRAIL_BOX_MAX_PX - TRAIL_BOX_MIN_PX) * fposmod(float(n) * SIZE_SPREAD, 1.0)


## A trail bubble's alpha at `t`: TRAIL_ALPHA_MAX down to 0, linear.
static func trail_alpha(t: float) -> float:
	return TRAIL_ALPHA_MAX * (1.0 - clampf(t, 0.0, 1.0))


## The trail's clock (from `advance_fx`, after the bursts moved): a bubble
## every TRAIL_EVERY_S while the piece falls; it stops at the first contact.
func _advance_trail(seconds: float) -> void:
	if _trail_piece == null:
		return
	if not _alive(_trail_piece) or (_trail_piece as Node).get("has_landed") == true or (_trail_piece as Node).get("is_held") == true:
		_trail_piece = null
		return
	_trail_clock += seconds
	while _trail_clock >= TRAIL_EVERY_S:
		_trail_clock -= TRAIL_EVERY_S
		_spawn_trail_bubble()


func _trail_live() -> int:
	return trail_particles().size()


## The next trail bubble of the falling piece (never past TRAIL_MAX_LIVE or
## the cap; only inside the water, so nothing rises out of the tank).
func _spawn_trail_bubble() -> void:
	var n: int = _trail_spawned
	_trail_spawned += 1
	if _trail_live() >= TRAIL_MAX_LIVE or _allowed(1, false) < 1:
		return
	var piece: Node2D = _trail_piece as Node2D
	var at: Vector2 = piece.position + trail_spawn_offset(n, _trail_radius)
	var side: float = trail_side(n) * _size_scale
	if _layout != null and at.y - TRAIL_RISE_PX * _size_scale - side < _layout.wall_top_y:
		return
	var burst: ClassicBurst = ClassicBurst.new()
	burst.kind = Kind.TRAIL
	burst.at = at
	burst.side = side
	burst.count = 1
	burst.lifetime = TRAIL_LIFE_S
	var sprite: Sprite2D = _take_trail()
	sprite.set_meta(META_TRAIL, true)
	burst.sprites.append(sprite)
	burst.indices.append(n)
	_start(burst)


## A hidden sprite of the trail layer (its own pool), or a new one.
func _take_trail() -> Sprite2D:
	var layer: Node2D = trail_layer if trail_layer != null and _alive(trail_layer) else null
	if layer == null:
		return _take_classic(_bubble_texture)
	var sprite: Sprite2D = null
	while not _trail_free.is_empty():
		var entry: Variant = _trail_free.pop_back()
		if _alive(entry) and (entry as Node).get_parent() == layer:
			sprite = entry as Sprite2D
			break
	if sprite == null:
		sprite = Sprite2D.new()
		sprite.set_meta(META_CLASSIC, true)
		sprite.visible = false
		layer.add_child(sprite)
	sprite.texture = _bubble_texture
	sprite.modulate = Color.WHITE
	sprite.rotation = 0.0
	return sprite


## The landing (part 12): LAND_COUNT `fx_bubble` (box 10 to 14 px) leave the
## lower rim of the piece of `radius_px` centred at `at` beside its contact
## point and run LAND_TRAVEL_PX along the rim's upward tangent (so they never
## cross the piece) over LAND_S, fading. Every piece (creatures and specials).
## Clipped to the water body. None under Reduce Motion.
func landing_bubbles(at: Vector2, radius_px: float) -> Array[Sprite2D]:
	var drawn: Array[Sprite2D] = []
	if reduce_motion:
		return drawn
	var allowed: int = _allowed(LAND_COUNT, false)
	if allowed < 1:
		return drawn
	var burst: ClassicBurst = ClassicBurst.new()
	burst.kind = Kind.LAND
	burst.at = at
	burst.ring = radius_px
	burst.travel = LAND_TRAVEL_PX * _size_scale
	burst.count = LAND_COUNT
	burst.lifetime = LAND_S
	for index: int in _spread_indices(LAND_COUNT, allowed):
		var sprite: Sprite2D = _take_classic(_bubble_texture, true)
		sprite.set_meta(META_LANDING, true)
		burst.sprites.append(sprite)
		burst.indices.append(index)
		drawn.append(sprite)
	_start(burst)
	return drawn


## Landing bubble `k`'s direction: the upward tangent of the lower rim at
## LAND_RIM_DEG[k] (outward on its own side).
static func landing_direction(k: int) -> Vector2:
	var rim: float = LAND_RIM_DEG[posmod(k, LAND_COUNT)]
	return Vector2.from_angle(deg_to_rad(rim - 90.0 if rim < 90.0 else rim + 90.0))


## Landing bubble `k`'s own time share at the burst's share `t`.
static func landing_time(k: int, t: float) -> float:
	var delay: float = LAND_DELAYS[posmod(k, LAND_COUNT)]
	return clampf((t - delay) / (1.0 - delay), 0.0, 1.0)


## Where landing bubble `k` is at the burst's share `t`, from the piece's
## centre: just outside the rim at LAND_RIM_DEG[k], then along its direction
## its own share of `travel_px` (ease out).
static func landing_offset(k: int, radius_px: float, travel_px: float, side_px: float, t: float) -> Vector2:
	var index: int = posmod(k, LAND_COUNT)
	var rim: Vector2 = Vector2.from_angle(deg_to_rad(LAND_RIM_DEG[index])) * (radius_px + side_px * 0.5)
	return rim + landing_direction(index) * travel_px * LAND_SPEEDS[index] * ease_out_quad(landing_time(index, t))


## A landing bubble's box at 1080 px width: 10 to 14 px by index.
static func landing_side(k: int) -> float:
	return LAND_BOX_MIN_PX + (LAND_BOX_MAX_PX - LAND_BOX_MIN_PX) * fposmod(float(k) * SIZE_SPREAD, 1.0)


## A landing bubble's alpha at the burst's share `t`: 0 before its delay, 1,
## then down to 0 over the last 60 % of its own time.
static func landing_alpha(k: int, t: float) -> float:
	if t < LAND_DELAYS[posmod(k, LAND_COUNT)]:
		return 0.0
	var u: float = landing_time(k, t)
	if u <= LAND_FADE_FROM:
		return 1.0
	return clampf((1.0 - u) / (1.0 - LAND_FADE_FROM), 0.0, 1.0)


## Floating "+N" text. A bloom merge (m5-design.md 3.2, 8.1) is `doubled`:
## gold, with a small "×2" mark after the (already doubled) number.
##
## SOU-251 (phase4-effects.md parts 4 and 5.3): the captions family. The
## number is `font_px` (`score_font_px` of the combo: 44, 52, 56, 60; the
## sweep's total 56) in Fredoka bold, and a `caption` ("COMBO n", "WAVE") is
## drawn 4 px under it in FX_CYAN at 28 px with a 6 px navy outline. The
## caption is a child Label of the number, so it rises and fades with it
## (one moving node, two lines). A bloom's doubled pop never carries a caption
## and keeps 44 px (E4). Under Reduce Motion the pop fades in place (no rise)
## over the same `score_pop_time`. The pop is kept inside the tank's walls and
## under the wall top at the end of its rise, and clear of the `pieces` (each
## a Vector3: centre x, y and radius; the game passes every piece in the tank,
## the new one at its pop's peak), see `pop_clear_centre`. Never catches a touch.
func score_pop(at: Vector2, points: int, doubled: bool = false, caption: String = "", font_px: int = SCORE_FONT_PX, pieces: PackedVector3Array = PackedVector3Array()) -> Label:
	if doubled:
		caption = ""
		font_px = SCORE_FONT_PX
	var font: Font = caption_font()
	var label: Label = Label.new()
	label.name = "ScorePop"
	label.set_meta(META_BLOOM_POP, doubled)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = ("+%d " + BLOOM_MARK) % points if doubled else "+%d" % points
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_px)
	label.add_theme_color_override("font_color", BLOOM_GOLD if doubled else SCORE_COLOUR)
	label.add_theme_color_override("font_outline_color", SCORE_OUTLINE)
	label.add_theme_constant_override("outline_size", SCORE_OUTLINE_PX)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size = Vector2(SCORE_POP_WIDTH, whale_caption_line_height(font_px, SCORE_OUTLINE_PX))
	var rise: float = 0.0 if reduce_motion else _layout.px(_balance.get_float("score_pop_rise"))
	if not caption.is_empty():
		var line: Label = _caption_label("Caption", caption, font, POP_CAPTION_FONT_PX, FX_CYAN, POP_CAPTION_OUTLINE_PX)
		line.set_meta(META_POP_CAPTION, true)
		line.size = Vector2(SCORE_POP_WIDTH, whale_caption_line_height(POP_CAPTION_FONT_PX, POP_CAPTION_OUTLINE_PX))
		line.position = Vector2(0.0, label.size.y * 0.5 + pop_caption_offset(font_px) - line.size.y * 0.5)
		label.add_child(line)
	label.position = pop_clear_centre(_layout, at, label.text, font_px, caption, rise, pieces) - label.size * 0.5
	add_child(label)
	label.reset_physics_interpolation()
	var seconds: float = _balance.get_float("score_pop_time")
	var tween: Tween = label.create_tween().set_parallel(true)
	if rise > 0.0:
		tween.tween_property(label, "position:y", label.position.y - rise, seconds).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, seconds).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(label.queue_free)
	return label


## Part 4: the number's font by combo level (44 at 1, 52 at 2, 56 at 3, 60
## at 4 and above; 44 with no combo, a frozen meter).
static func score_font_px(combo: int) -> int:
	return SCORE_FONT_STEPS[clampi(combo, 1, SCORE_FONT_STEPS.size()) - 1]


## Part 4: "COMBO n" from combo 2 up, else "" (no caption).
static func combo_caption(combo: int) -> String:
	return COMBO_CAPTION % combo if combo >= COMBO_CAPTION_FROM else ""


## The pop's start centre (its number line's centre) for a pop asked at `at`:
## moved in so its widest line stays inside the tank's inner walls and the
## number's ink (top `ink_top` from the line's centre) stays under the wall
## top at the end of its `rise`. The Board's pilot rule: effects stay inside
## the tank.
static func pop_centre(layout: PoolLayout, at: Vector2, half_width: float, ink_top: float, rise: float) -> Vector2:
	if layout == null:
		return at
	var low: float = layout.left_x + half_width
	var high: float = layout.right_x - half_width
	var x: float = clampf(at.x, low, high) if high >= low else layout.centre_x
	var y: float = maxf(at.y, layout.wall_top_y + rise - ink_top)
	return Vector2(x, y)


## The number line's centre for a pop asked at `at` (the top of the merged
## piece): `at` itself with no caption, as today; with a caption the pair is
## lifted by the caption's height, so the caption sits where the number's
## lower half sat and never covers the new piece (the Board's pilot rule:
## nothing touches anything else).
static func pop_anchor(at: Vector2, font_px: int, caption: String) -> Vector2:
	if caption.is_empty():
		return at
	return at - Vector2(0.0, pop_caption_offset(font_px) + caption_ink().y - number_ink(font_px).y)


## The pop's start centre (its number line's centre) for a pop asked at `at`
## with `number_text`, `font_px` and `caption`, rising `rise` px: the
## `pop_anchor`, kept inside the tank by `pop_centre`, then moved the least
## distance (sideways or up, never down) so that its block, over its whole
## rise, keeps POP_CLEAR_GAP_PX from every circle in `pieces` (x, y, radius).
## If no such place exists within POP_CLEAR_SIDE_PX / POP_CLEAR_UP_PX, the
## nearest place where its start block is clear (the moment it is most
## opaque); failing that, the unmoved centre. The Board's pilot rule: nothing
## touches anything else.
static func pop_clear_centre(layout: PoolLayout, at: Vector2, number_text: String, font_px: int, caption: String, rise: float, pieces: PackedVector3Array = PackedVector3Array()) -> Vector2:
	var half: float = pop_half_width(number_text, font_px, caption)
	var ink_top: float = number_ink(font_px).x
	var base: Vector2 = pop_anchor(at, font_px, caption)
	var home: Vector2 = pop_centre(layout, base, half, ink_top, rise)
	if pieces.is_empty():
		return home
	# Only the circles the block can reach in the search matter.
	var reach: Rect2 = pop_block_rect(home, number_text, font_px, caption).grow_individual(
		POP_CLEAR_SIDE_PX + POP_CLEAR_GAP_PX, POP_CLEAR_UP_PX + rise + POP_CLEAR_GAP_PX,
		POP_CLEAR_SIDE_PX + POP_CLEAR_GAP_PX, POP_CLEAR_GAP_PX)
	var near: PackedVector3Array = PackedVector3Array()
	for circle: Vector3 in pieces:
		if _circle_hits_rect(circle, reach, 0.0):
			near.append(circle)
	if near.is_empty():
		return home
	var start_clear: Vector2 = Vector2.INF
	for step: Vector2 in _pop_clear_steps():
		var centre: Vector2 = pop_centre(layout, base + step, half, ink_top, rise)
		var block: Rect2 = pop_block_rect(centre, number_text, font_px, caption)
		if not _any_circle_hits(near, block.grow_side(SIDE_TOP, rise)):
			return centre
		if start_clear == Vector2.INF and not _any_circle_hits(near, block):
			start_clear = centre
	return start_clear if start_clear != Vector2.INF else home


## The ink box of a pop whose number line is centred at `centre`: the
## number's ink (and the caption's under it), as wide as its widest line.
static func pop_block_rect(centre: Vector2, number_text: String, font_px: int, caption: String) -> Rect2:
	var half: float = pop_half_width(number_text, font_px, caption)
	var top: float = centre.y + number_ink(font_px).x
	var bottom: float = centre.y + (pop_caption_offset(font_px) + caption_ink().y if not caption.is_empty() else number_ink(font_px).y)
	return Rect2(centre.x - half, top, half * 2.0, bottom - top)


## The caption line's ink box of a pop centred at `centre` (an empty Rect2
## with no caption): as wide as the caption's text with its outline.
static func pop_caption_rect(centre: Vector2, font_px: int, caption: String) -> Rect2:
	if caption.is_empty():
		return Rect2()
	var half: float = caption_font().get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1.0, POP_CAPTION_FONT_PX).x * 0.5 + float(POP_CAPTION_OUTLINE_PX)
	var line_y: float = centre.y + pop_caption_offset(font_px)
	var ink: Vector2 = caption_ink()
	return Rect2(centre.x - half, line_y + ink.x, half * 2.0, ink.y - ink.x)


## True if the circle (x, y, radius) widened by `gap` overlaps `rect`.
static func _circle_hits_rect(circle: Vector3, rect: Rect2, gap: float) -> bool:
	var nearest: Vector2 = Vector2(clampf(circle.x, rect.position.x, rect.end.x), clampf(circle.y, rect.position.y, rect.end.y))
	var r: float = circle.z + gap
	return nearest.distance_squared_to(Vector2(circle.x, circle.y)) < r * r


static func _any_circle_hits(circles: PackedVector3Array, rect: Rect2) -> bool:
	for circle: Vector3 in circles:
		if _circle_hits_rect(circle, rect, POP_CLEAR_GAP_PX):
			return true
	return false


static var _clear_steps: Array[Vector2] = []


## The moves `pop_clear_centre` tries, nearest first (ties: up before
## sideways, left before right), from no move to the search's limits.
static func _pop_clear_steps() -> Array[Vector2]:
	if _clear_steps.is_empty():
		var side: int = int(POP_CLEAR_SIDE_PX / POP_CLEAR_STEP_PX)
		var up: int = int(POP_CLEAR_UP_PX / POP_CLEAR_STEP_PX)
		for j: int in up + 1:
			for i: int in range(-side, side + 1):
				_clear_steps.append(Vector2(float(i), -float(j)) * POP_CLEAR_STEP_PX)
		_clear_steps.sort_custom(func(a: Vector2, b: Vector2) -> bool:
			var la: float = a.length_squared()
			var lb: float = b.length_squared()
			if la != lb:
				return la < lb
			if absf(a.x) != absf(b.x):
				return absf(a.x) < absf(b.x)
			return a.x < b.x)
	return _clear_steps


## Half the width of a pop's widest line (the number or its caption) with its
## outline (px).
static func pop_half_width(number_text: String, font_px: int, caption: String) -> float:
	var font: Font = caption_font()
	var half: float = font.get_string_size(number_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_px).x * 0.5 + float(SCORE_OUTLINE_PX)
	if not caption.is_empty():
		half = maxf(half, font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1.0, POP_CAPTION_FONT_PX).x * 0.5 + float(POP_CAPTION_OUTLINE_PX))
	return half


static var _ink_cache: Dictionary = {}


## The ink of a line of `text_sample` glyphs at `font_px` with `outline_px`
## (the outline drawn), relative to the centre of its Label line (a Label of
## `whale_caption_line_height` with the text centred vertically): x the top
## (negative, up), y the bottom. Read from the caption font's rendered glyphs
## and cached, so a pop and the strip tool lay out the same lines.
static func ink_span(text_sample: String, font_px: int, outline_px: int) -> Vector2:
	var key: String = "%s|%d|%d" % [text_sample, font_px, outline_px]
	if _ink_cache.has(key):
		return _ink_cache[key]
	var font: Font = caption_font()
	var ts: TextServer = TextServerManager.get_primary_interface()
	var shaped: RID = ts.create_shaped_text()
	ts.shaped_text_add_string(shaped, text_sample, font.get_rids(), font_px)
	var ascent: float = ts.shaped_text_get_ascent(shaped)
	var descent: float = ts.shaped_text_get_descent(shaped)
	var baseline: float = (ascent - descent) * 0.5
	var top: float = INF
	var bottom: float = -INF
	var glyph_key: Vector2i = Vector2i(font_px, outline_px)
	for glyph: Dictionary in ts.shaped_text_get_glyphs(shaped):
		var rid: RID = glyph["font_rid"]
		if not rid.is_valid():
			continue
		var index: int = int(glyph["index"])
		ts.font_render_glyph(rid, glyph_key, index)
		var glyph_size: Vector2 = ts.font_get_glyph_size(rid, glyph_key, index)
		if glyph_size.y <= 0.0:
			continue
		var offset: Vector2 = ts.font_get_glyph_offset(rid, glyph_key, index)
		top = minf(top, offset.y)
		bottom = maxf(bottom, offset.y + glyph_size.y)
	ts.free_rid(shaped)
	var span: Vector2 = Vector2(baseline + top, baseline + bottom) if top <= bottom else Vector2(-float(font_px) * 0.5, float(font_px) * 0.5)
	_ink_cache[key] = span
	return span


## The ink of a score pop's digits at `font_px` (the number's outline drawn).
static func number_ink(font_px: int) -> Vector2:
	return ink_span(INK_DIGITS, font_px, SCORE_OUTLINE_PX)


## The ink of a caption line (capitals and digits, its outline drawn).
static func caption_ink() -> Vector2:
	return ink_span(INK_CAPTION, POP_CAPTION_FONT_PX, POP_CAPTION_OUTLINE_PX)


## The caption line's centre below the number line's centre (px): the
## caption's ink top POP_CAPTION_GAP_PX under the number's ink bottom.
static func pop_caption_offset(font_px: int) -> float:
	return number_ink(font_px).y + POP_CAPTION_GAP_PX - caption_ink().x


## The golden pop of a bloom merge (m5-design.md 8.1; phase4-effects.md 1.6
## and 8.2, SOU-262): GOLDEN_SPARKLES `sparkle.png` in BLOOM_GOLD (boxes 24 to
## 40 px by index) on Classic's ring angles from the piece's edge, bursting
## out GOLDEN_TRAVEL_PX with Classic's rise over GOLDEN_S, twinkling 0.7 to 1.2
## (2 cycles) and fading from GOLDEN_FADE_FROM of the life. At most one per
## merge; never skinned (E4); unprotected under the live cap (part 1.1). Cut
## with Reduce Motion by the caller.
const GOLDEN_SPARKLES: int = 8
const GOLDEN_TRAVEL_PX: float = 120.0
const GOLDEN_S: float = 0.5
const GOLDEN_FADE_FROM: float = 0.4


func golden_pop(at: Vector2, radius_px: float) -> Array[Sprite2D]:
	var drawn: Array[Sprite2D] = []
	if _sparkle_texture == null:
		return drawn
	var count: int = _allowed(GOLDEN_SPARKLES, false)
	if count < 1:
		return drawn
	var burst: ClassicBurst = ClassicBurst.new()
	burst.kind = Kind.GOLDEN
	burst.at = at
	burst.ring = radius_px
	burst.travel = GOLDEN_TRAVEL_PX * _size_scale
	burst.count = GOLDEN_SPARKLES
	burst.lifetime = GOLDEN_S
	for index: int in _spread_indices(GOLDEN_SPARKLES, count):
		var sprite: Sprite2D = _take_classic(_sparkle_texture)
		sprite.modulate = BLOOM_GOLD
		sprite.set_meta(META_GOLDEN_POP, true)
		burst.sprites.append(sprite)
		burst.indices.append(index)
		drawn.append(sprite)
	_start(burst)
	return drawn


## A golden pop sparkle's alpha at its time share `t`: 1, then down to 0 from
## GOLDEN_FADE_FROM.
static func golden_alpha_at(t: float) -> float:
	if t <= GOLDEN_FADE_FROM:
		return 1.0
	return clampf((1.0 - t) / (1.0 - GOLDEN_FADE_FROM), 0.0, 1.0)


## Detaches a piece's visual so it can shrink after the body is freed.
func shrink_ghost(visual: PieceVisual, at: Vector2, seconds: float) -> void:
	var owner_piece: Node = visual.get_parent()
	if owner_piece != null:
		owner_piece.remove_child(visual)
	visual.blink_enabled = false
	visual.position = at
	add_child(visual)
	visual.reset_physics_interpolation()
	var tween: Tween = visual.play_shrink(seconds)
	tween.tween_callback(visual.queue_free)


## The procedural bubble: the fallback when `fx_bubble.png` is missing (part
## 13), and the texture `tools/check_skin.gd` measures Classic with.
static func _make_bubble_texture() -> Texture2D:
	var image: Image = Image.create(BUBBLE_TEXTURE_SIZE, BUBBLE_TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	var centre: Vector2 = Vector2(BUBBLE_TEXTURE_SIZE, BUBBLE_TEXTURE_SIZE) * 0.5
	var radius: float = BUBBLE_TEXTURE_SIZE * 0.5 - 1.0
	for y: int in BUBBLE_TEXTURE_SIZE:
		for x: int in BUBBLE_TEXTURE_SIZE:
			var distance: float = Vector2(x + 0.5, y + 0.5).distance_to(centre)
			var alpha: float = 0.0
			if distance <= radius:
				var rim: float = clampf((distance - radius + 4.0) / 4.0, 0.0, 1.0)
				alpha = lerpf(0.25, 1.0, rim) * clampf(radius - distance, 0.0, 1.0)
			image.set_pixel(x, y, Color(1, 1, 1, alpha))
	return ImageTexture.create_from_image(image)
