class_name PoolBackground
extends Node2D
## The living pool background (SOU-194; art SOU-193, style sheet section 25):
## the water, far, swimmer, ray, mid, sand, caustics and near layers of one
## scene, drawn inside the tank behind the pool's surface, glass and pieces.
## Board 2026-12-09: shimmering light (rays fading in and out, caustics moving
## on the sand), small far swimmers now and then, plants swaying in a near and
## a far layer, and one scene per climb tier; the endless game and the menu
## keep the standard scene, an Event Map uses its band's tier (`tier_for`).
## M6-08 (m6-design.md 4.4, P8): in the endless game the equipped pool theme
## replaces the standard scene (its own water, far and mid, its tint row,
## swimmers and near placement over the shared art); levels, Event Maps and
## the Daily challenge keep their tier scene. The glass frame is the pool
## view's and is never themed.
##
## Everything here is visual: no collider, no input, no link to the pieces.
## The layers live in pool-local coordinates (the 1000 × 1500 water rect of
## the 1080 × 1920 base, style sheet 25.2) under `Layers`, which `setup()`
## places on the water and scales with the layout. The full-height layers
## (water, far, rays) are drawn as the water body with a tilted top edge
## (`surface_source`), so nothing shows above the surface line.
##
## One clock drives every motion. It advances in `_process` only, so Pause
## (the tree pauses this node) freezes the light, the sway and the swimmers;
## the shaders read it as a uniform, never TIME. Reduce Motion stops the
## clock and the sway, removes the swimmers and holds the rays and caustics
## still at the scene's alpha (style sheet 25.6).

const ART: String = "res://assets/pool_bg/"
## The three layers a pool theme owns (m6 4.4, P9): the rest is shared art.
const THEME_LAYERS: Array[String] = ["water.svg", "far.svg", "mid.svg"]
const SWAY_SHADER: Shader = preload("res://shaders/pool_sway.gdshader")
const CAUSTICS_SHADER: Shader = preload("res://shaders/pool_caustics.gdshader")

## The water rect in pool-local pixels (style sheet 25.2).
const POOL_W: float = 1000.0
const POOL_H: float = 1500.0
const RAYS_SIZE: Vector2 = Vector2(1024.0, 1536.0)
const CAUSTICS_TILE: float = 512.0
## Caustics cover the water below this y and the sand, faded in over 140 px.
const CAUSTICS_TOP: float = 1180.0
const CAUSTICS_FADE: float = 140.0
## The sand canvas (1000 × 72) sits with its bottom on the floor.
const SAND_HEIGHT: float = 72.0
## The base line of the near pieces (their bottom-centre pivot).
const NEAR_BASE_Y: float = 1468.0
## The mid layer: base lines at y 1470; drawn from MID_TOP_Y down (the tallest
## mid art, Kelp Reef's kelp, reaches y 1190), swaying from MID_SWAY_TOP_Y.
const MID_BASE_Y: float = 1470.0
const MID_TOP_Y: float = 1160.0
const MID_SWAY_TOP_Y: float = 1190.0

## The tier shown by the endless game and the menu.
const STANDARD: int = 0
const TIER_COUNT: int = 8
## An Event Map's band (1 to 3) uses the tier closest to its difficulty:
## m5-design.md 6.4 puts bands 1 to 3 at about tiers 3 to 4, 6 to 7 and 7 to
## 8; each band takes the top of its range.
const BAND_TIERS: Dictionary = {1: 4, 2: 7, 3: 8}

## Light: the rays slide this far per second (they tile in x) and their alpha
## breathes between RAY_LOW and 1 × the scene's alpha over RAY_PERIOD_S (slow:
## no flashing). The far layer drifts ±FAR_DRIFT_PX over FAR_PERIOD_S (the
## parallax depth; the mid, sand and near layers stay put).
const RAY_SLIDE_PX_S: float = 7.0
const RAY_LOW: float = 0.45
const RAY_PERIOD_S: float = 11.0
const FAR_DRIFT_PX: float = 5.0
const FAR_PERIOD_S: float = 28.0
## The mid ("far plants") layer ripples by up to this many pixels at its top,
## out of step along x; the near pieces lean more (NEAR_SWAY).
const MID_RIPPLE_PX: float = 2.5
const MID_PERIOD_S: float = 3.8
const MID_SPREAD: float = 25.0
## The glow anemone's own slow alpha pulse (style sheet 25.4).
const GLOW_LOW: float = 0.8
const GLOW_PERIOD_S: float = 5.0

## Near pieces: lean in degrees at the top, sway period in seconds (style
## sheet 25.4: ±4–8°, 2.5–4 s; the fan leans slowly, the branch a little,
## the sponge is static).
const NEAR_SWAY: Dictionary = {
	"seaweed_tall": Vector2(7.0, 3.4), "seaweed_short": Vector2(6.0, 2.8),
	"kelp_ribbon": Vector2(6.0, 4.0), "grass_tuft": Vector2(5.0, 2.6),
	"coral_fan": Vector2(2.0, 4.0), "coral_branch": Vector2(1.2, 3.6),
	"glow_anemone": Vector2(3.0, 3.2), "tube_sponge": Vector2(0.0, 3.0),
}
## Never tinted (style sheet 25.6): it carries its own light.
const GLOW_PIECE: String = "glow_anemone"
const NEAR_RIPPLE_UV: float = 0.015

## Swimmers (style sheet 25.5): one at a time, a gap of SWIM_GAP_MIN_S to
## SWIM_GAP_MAX_S between two, a slow crossing at their own speed (pool px per
## second) with a soft fade at both ends, kept between SWIM_TOP and
## SWIM_BOTTOM (well under the HUD and above the floor and its controls).
const SWIM_GAP_MIN_S: float = 6.0
const SWIM_GAP_MAX_S: float = 15.0
const SWIM_TOP: float = 440.0
const SWIM_BOTTOM: float = 1100.0
const SWIM_FADE: float = 0.18
const SWIM_MARGIN: float = 12.0
const SWIM_SPEED: Dictionary = {
	"fish_school": 60.0, "turtle": 40.0, "ray": 45.0, "whale": 30.0, "jellyfish": 22.0,
}
const SWIM_BOB_PX: float = 6.0
const JELLY_BOB_PX: float = 14.0

## Returns the Tilt surface angle in degrees, as the pool draws it; unbound,
## the surface is level.
var surface_source: Callable = Callable()

## Reduce Motion: the layers stay; no sway, no swimmers, still light.
var reduce_motion: bool = false:
	set(value):
		reduce_motion = value
		if value:
			_clear_swimmer()
		_apply_motion()

## The random source of the swimmers (tests seed it).
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _tier: int = -1
var _scene: Dictionary = {}
var _time: float = 0.0
var _textures: Dictionary = {}
var _near_sprites: Array[Sprite2D] = []
var _swimmer: Sprite2D = null
var _swim_name: String = ""
var _swim_from: float = 0.0
var _swim_to: float = 0.0
var _swim_y: float = 0.0
var _swim_progress: float = 0.0
var _swim_duration: float = 1.0
var _swim_wait: float = 0.0
var _last_swimmer: String = ""
var _mid_material: ShaderMaterial = null
var _caustics_material: ShaderMaterial = null
## The surface line the water was last drawn under (Reduce Motion redraws on change).
var _drawn_surface: Vector2 = Vector2.ZERO

@onready var _layers: Node2D = $Layers
@onready var _water_far: Node2D = $Layers/WaterFar
@onready var _swimmers: Node2D = $Layers/Swimmers
@onready var _rays: Node2D = $Layers/Rays
@onready var _mid: Sprite2D = $Layers/Mid
@onready var _sand: Sprite2D = $Layers/Sand
@onready var _caustics: Sprite2D = $Layers/Caustics
@onready var _near: Node2D = $Layers/Near


func _ready() -> void:
	rng.randomize()
	_water_far.draw.connect(_draw_water_far)
	_rays.draw.connect(_draw_rays)
	_mid_material = ShaderMaterial.new()
	_mid_material.shader = SWAY_SHADER
	_mid_material.set_shader_parameter("ripple_uv", MID_RIPPLE_PX / POOL_W)
	_mid_material.set_shader_parameter("period_s", MID_PERIOD_S)
	_mid_material.set_shader_parameter("ripple_spread", MID_SPREAD)
	_mid_material.set_shader_parameter("base_v", MID_BASE_Y / POOL_H)
	_mid_material.set_shader_parameter("top_v", MID_SWAY_TOP_Y / POOL_H)
	_mid.material = _mid_material
	_mid.position = Vector2(0.0, MID_TOP_Y)
	_mid.region_rect = Rect2(0.0, MID_TOP_Y, POOL_W, POOL_H - MID_TOP_Y)
	_sand.position = Vector2(0.0, POOL_H - SAND_HEIGHT)
	_caustics_material = ShaderMaterial.new()
	_caustics_material.shader = CAUSTICS_SHADER
	_caustics_material.set_shader_parameter("fade_uv", CAUSTICS_FADE / CAUSTICS_TILE)
	_caustics.material = _caustics_material
	_caustics.position = Vector2(0.0, CAUSTICS_TOP)
	_caustics.region_rect = Rect2(0.0, 0.0, POOL_W, POOL_H - CAUSTICS_TOP)
	_caustics.texture = _texture("light/caustics.svg")
	if _tier < 0:
		set_tier(STANDARD)
	# The autoload is reached through the tree, not its bare name, so this
	# script also compiles where autoloads do not exist (tools/check_skin.gd
	# run standalone).
	var events: Node = get_node_or_null("/root/GameEvents")
	if events != null:
		events.connect(&"game_started", _on_game_started)


## Places the layers on the water of `layout` (pool-local px × the layout's
## scale). Call again after a relayout.
func setup(layout: PoolLayout) -> void:
	var k: float = (layout.right_x - layout.left_x) / POOL_W
	_layers.position = Vector2(layout.left_x, layout.wall_top_y)
	_layers.scale = Vector2(k, k)
	_water_far.queue_redraw()
	_rays.queue_redraw()


## The tier of an attempt: a level's own tier (1 to 8), the tier of an Event
## Map's band (BAND_TIERS), else the standard scene (0).
static func tier_for(is_event: bool, tier: int, band: int) -> int:
	if is_event:
		return int(BAND_TIERS.get(band, STANDARD))
	return tier if tier >= 1 and tier <= TIER_COUNT else STANDARD


## Shows the scene of `tier` (0 = standard, 1 to 8 = the climb tiers; any
## other value is the standard scene). Same scene: nothing changes. A pool
## theme shown before is replaced by the standard scene.
func set_tier(tier: int) -> void:
	var wanted: int = tier if tier >= 1 and tier <= TIER_COUNT else STANDARD
	_show(wanted, scene_data(wanted))


## Shows pool theme `skin_id` of `catalog` in place of the standard scene (m6
## 4.4; the endless game and the Skins preview). The Classic theme, an unknown
## id or a theme whose art is not in the build shows the standard scene, with
## no error (m6 C9). True when the theme itself is shown.
func show_theme(skin_id: String, catalog: SkinCatalog) -> bool:
	var themed: Dictionary = theme_scene_data(skin_id, catalog)
	_show(STANDARD, themed if not themed.is_empty() else scene_data(STANDARD))
	return not themed.is_empty()


## True while a pool theme (not the standard or a tier scene) is shown.
func is_theme() -> bool:
	return bool(_scene.get("theme", false))


func _show(tier: int, scene: Dictionary) -> void:
	if tier == _tier and str(scene["id"]) == scene_id():
		return
	var old_dir: String = str(_scene.get("dir", ""))
	_tier = tier
	_scene = scene
	# P9 / AC-32: a theme's three layers replace the standard scene's in memory.
	if not old_dir.is_empty() and old_dir != str(_scene["dir"]):
		for layer: String in THEME_LAYERS:
			_textures.erase(old_dir + layer)
	_mid.texture = _texture(str(_scene["dir"]) + "mid.svg")
	_sand.texture = _texture("shared/sand.svg")
	_sand.modulate = _scene["sand_tint"]
	_caustics_material.set_shader_parameter("tint", _scene["caustic_tint"])
	_caustics_material.set_shader_parameter("strength", float(_scene["caustic_alpha"]))
	_caustics.visible = float(_scene["caustic_alpha"]) > 0.0
	_rays.visible = float(_scene["ray_alpha"]) > 0.0
	_rays.modulate = Color(_scene["ray_tint"], float(_scene["ray_alpha"]))
	_build_near()
	_clear_swimmer()
	_swim_wait = rng.randf_range(SWIM_GAP_MIN_S, SWIM_GAP_MAX_S)
	_apply_motion()
	_water_far.queue_redraw()
	_rays.queue_redraw()


## The tier shown (0 = standard).
func tier() -> int:
	return _tier


## The shown scene's id ("standard", "t1_shallows" … "t8_abyss_gate").
func scene_id() -> String:
	return str(_scene.get("id", ""))


## The motion clock in seconds (it stops with Pause and Reduce Motion).
func clock() -> float:
	return _time


## The sway strength now: 1, or 0 under Reduce Motion.
func sway_amount() -> float:
	return 0.0 if reduce_motion else 1.0


## The rays' alpha now (the scene's alpha × the slow breath; the scene's
## alpha itself under Reduce Motion).
func ray_alpha_now() -> float:
	var base: float = float(_scene.get("ray_alpha", 0.0))
	if reduce_motion:
		return base
	var breath: float = 0.5 + 0.5 * sin(_time * TAU / RAY_PERIOD_S)
	return base * lerpf(RAY_LOW, 1.0, breath)


## The swimmer crossing now, or null.
func swimmer() -> Sprite2D:
	return _swimmer


## The near pieces of the shown scene.
func near_sprites() -> Array[Sprite2D]:
	return _near_sprites


## Starts a swimmer at once if none is crossing (tests, QA). Nothing under
## Reduce Motion.
func spawn_swimmer_now() -> void:
	if _swimmer == null and not reduce_motion:
		_spawn_swimmer()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if reduce_motion:
		# Still light, but the water keeps following the Tilt surface.
		var surface: Vector2 = _surface()
		if surface != _drawn_surface:
			_drawn_surface = surface
			_water_far.queue_redraw()
			_rays.queue_redraw()
		return
	_time += delta
	_step_swimmer(delta)
	_apply_motion()


## Pushes the clock (or the Reduce Motion stills) to the shaders and the
## per-frame draws.
func _apply_motion() -> void:
	if _scene.is_empty() or not is_node_ready():
		return
	var amount: float = sway_amount()
	_mid_material.set_shader_parameter("t", _time)
	_mid_material.set_shader_parameter("amount", amount)
	_caustics_material.set_shader_parameter("t", _time)
	for sprite: Sprite2D in _near_sprites:
		var material: ShaderMaterial = sprite.material as ShaderMaterial
		material.set_shader_parameter("t", _time)
		material.set_shader_parameter("amount", amount)
		if sprite.has_meta("glow"):
			var pulse: float = 1.0
			if not reduce_motion:
				pulse = lerpf(GLOW_LOW, 1.0, 0.5 + 0.5 * sin(_time * TAU / GLOW_PERIOD_S + float(sprite.get_meta("glow"))))
			sprite.self_modulate.a = pulse
	_rays.modulate.a = ray_alpha_now()
	_water_far.queue_redraw()
	_rays.queue_redraw()


# --- Layers ------------------------------------------------------------------

## The surface line's two ends in pool-local y (the Tilt surface; 0 level).
func _surface() -> Vector2:
	var degrees: float = 0.0
	if surface_source.is_valid():
		degrees = float(surface_source.call())
	var rise: float = tan(deg_to_rad(degrees)) * POOL_W * 0.5
	return Vector2(rise, -rise)


## The water body (under the surface line) with UVs over a texture of `size`
## placed at the water's top-left, shifted by `shift_x` pool px.
func _body(size: Vector2, shift_x: float) -> Array:
	var surface: Vector2 = _surface()
	var points: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, surface.x), Vector2(POOL_W, surface.y), Vector2(POOL_W, POOL_H), Vector2(0.0, POOL_H),
	])
	var uvs: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in points:
		uvs.append(Vector2((point.x - shift_x) / size.x, point.y / size.y))
	return [points, uvs]


func _draw_water_far() -> void:
	if _scene.is_empty():
		return
	var white: PackedColorArray = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	var water: Array = _body(Vector2(POOL_W, POOL_H), 0.0)
	_water_far.draw_polygon(water[0], white, water[1], _texture(str(_scene["dir"]) + "water.svg"))
	var drift: float = 0.0 if reduce_motion else FAR_DRIFT_PX * sin(_time * TAU / FAR_PERIOD_S)
	var far: Array = _body(Vector2(POOL_W, POOL_H), drift)
	_water_far.draw_polygon(far[0], white, far[1], _texture(str(_scene["dir"]) + "far.svg"))


func _draw_rays() -> void:
	if _scene.is_empty() or float(_scene["ray_alpha"]) <= 0.0:
		return
	var white: PackedColorArray = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	var slide: float = 0.0 if reduce_motion else fposmod(_time * RAY_SLIDE_PX_S, RAYS_SIZE.x)
	var rays: Array = _body(RAYS_SIZE, slide)
	_rays.draw_polygon(rays[0], white, rays[1], _texture("light/sun_rays.svg"))


## The near pieces of the scene: a sprite each, pivot at its bottom centre on
## the base line, its own sway material, out of phase with its neighbours.
func _build_near() -> void:
	for sprite: Sprite2D in _near_sprites:
		sprite.queue_free()
	_near_sprites.clear()
	var index: int = 0
	for entry: Array in _scene["near"]:
		var piece: String = str(entry[0])
		var texture: Texture2D = _texture("near/" + piece + ".svg")
		var sprite: Sprite2D = Sprite2D.new()
		sprite.name = "%s_%d" % [piece, index]
		sprite.texture = texture
		sprite.centered = false
		sprite.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
		sprite.position = Vector2(float(entry[1]), NEAR_BASE_Y)
		sprite.scale = Vector2(float(entry[2]), float(entry[2]))
		sprite.flip_h = bool(entry[3])
		var sway: Vector2 = NEAR_SWAY.get(piece, Vector2.ZERO)
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = SWAY_SHADER
		material.set_shader_parameter("lean_px", tan(deg_to_rad(sway.x)) * texture.get_height())
		material.set_shader_parameter("ripple_uv", NEAR_RIPPLE_UV if sway.x > 0.0 else 0.0)
		material.set_shader_parameter("ripple_spread", 2.0)
		material.set_shader_parameter("period_s", sway.y)
		material.set_shader_parameter("phase", float(index) * 1.7 + float(entry[1]) * 0.013)
		sprite.material = material
		if piece == GLOW_PIECE:
			sprite.set_meta("glow", float(index) * 2.3)
		else:
			sprite.modulate = _scene["near_tint"]
		_near.add_child(sprite)
		_near_sprites.append(sprite)
		index += 1


# --- Swimmers ----------------------------------------------------------------

func _step_swimmer(delta: float) -> void:
	if _swimmer == null:
		_swim_wait -= delta
		if _swim_wait <= 0.0:
			_spawn_swimmer()
		return
	_swim_progress += delta / _swim_duration
	if _swim_progress >= 1.0:
		_clear_swimmer()
		_swim_wait = rng.randf_range(SWIM_GAP_MIN_S, SWIM_GAP_MAX_S)
		return
	_place_swimmer()


## One far silhouette from the scene's set (not the last one when it can),
## crossing left to right or right to left at its depth.
func _spawn_swimmer() -> void:
	var options: Array = _scene.get("swimmers", [])
	if options.is_empty():
		return
	var pick: Array = options[rng.randi_range(0, options.size() - 1)]
	if options.size() > 1 and str(pick[0]) == _last_swimmer:
		pick = options[(options.find(pick) + 1) % options.size()]
	_swim_name = str(pick[0])
	_last_swimmer = _swim_name
	var texture: Texture2D = _texture("swimmers/" + _swim_name + ".svg")
	var scale_k: float = float(pick[2])
	var half: float = texture.get_width() * scale_k * 0.5
	var rightward: bool = rng.randf() < 0.5
	var left_end: float = half + SWIM_MARGIN
	var right_end: float = POOL_W - half - SWIM_MARGIN
	_swim_from = left_end if rightward else right_end
	_swim_to = right_end if rightward else left_end
	_swim_y = clampf(float(pick[1]) + rng.randf_range(-60.0, 60.0), SWIM_TOP, SWIM_BOTTOM)
	_swim_duration = maxf(absf(_swim_to - _swim_from) / float(SWIM_SPEED.get(_swim_name, 40.0)), 1.0)
	_swim_progress = 0.0
	_swimmer = Sprite2D.new()
	_swimmer.name = "Swimmer"
	_swimmer.texture = texture
	_swimmer.scale = Vector2(scale_k, scale_k)
	_swimmer.flip_h = not rightward
	_swimmers.add_child(_swimmer)
	_place_swimmer()


func _place_swimmer() -> void:
	var p: float = clampf(_swim_progress, 0.0, 1.0)
	var bob: float = JELLY_BOB_PX if _swim_name == "jellyfish" else SWIM_BOB_PX
	var seconds: float = p * _swim_duration
	_swimmer.position = Vector2(lerpf(_swim_from, _swim_to, p), _swim_y + sin(seconds * 0.8) * bob)
	var fade: float = minf(clampf(p / SWIM_FADE, 0.0, 1.0), clampf((1.0 - p) / SWIM_FADE, 0.0, 1.0))
	_swimmer.modulate = Color(_scene["swim_tint"], float(_scene["swim_alpha"]) * fade)


func _clear_swimmer() -> void:
	if _swimmer != null:
		_swimmer.queue_free()
		_swimmer = null
	_swim_name = ""


# --- Data --------------------------------------------------------------------

## `rel` is under ART, or a full path (a pool theme's own folder).
func _texture(rel: String) -> Texture2D:
	if not _textures.has(rel):
		_textures[rel] = load(rel if rel.contains("://") else ART + rel) as Texture2D
	return _textures[rel]


# --- Pool themes (m6-design.md 4.4, P8; M6-08) --------------------------------

## A game started (AC-13: the equipped theme is read at every game start). In
## the endless game of the game that owns this node the equipped theme
## replaces the standard scene; a Climb level, an Event Map and the Daily
## challenge (level mode) keep their tier scene (P8), and the menu, which
## calls `set_tier(STANDARD)`, keeps the standard scene.
func _on_game_started(_variant: String, _tilt_control: String) -> void:
	var game: Node = owner
	if game == null or not game.has_method("in_level_mode") or bool(game.call("in_level_mode")):
		return
	if _tier != STANDARD:
		return
	var store: ProgressStore = Effects.game_progress(self)
	show_theme(store.equipped_skin(SkinCatalog.CATEGORY_POOL_THEME), store.skin_catalog())


## The scene of pool theme `skin_id` (m6 4.4) in the form of `scene_data`: its
## own water, far and mid SVGs (`id` the theme id, `dir` its folder), its
## swimmer set at the standard scene's depths and sizes, its near placement and
## its tint row over the shared art. {} for the Classic theme (its scene is
## `null`: the standard scene), an unknown or non-theme id, or a theme whose
## three SVGs are not all in the build.
static func theme_scene_data(skin_id: String, catalog: SkinCatalog) -> Dictionary:
	if catalog == null or not catalog.has(skin_id) or catalog.category_of(skin_id) != SkinCatalog.CATEGORY_POOL_THEME:
		return {}
	var row: Dictionary = catalog.item(skin_id)
	var scene: Variant = row.get("scene", null)
	if not scene is Dictionary:
		return {}
	var dir: String = catalog.art_path(skin_id)
	if dir.is_empty():
		return {}
	if not dir.ends_with("/"):
		dir += "/"
	for layer: String in THEME_LAYERS:
		if not ResourceLoader.exists(dir + layer):
			return {}
	var standard: Dictionary = scene_data(STANDARD)
	var swimmers: Array = []
	for swimmer: Variant in (scene as Dictionary).get("swimmers", []):
		for entry: Array in standard["swimmers"]:
			if str(entry[0]) == str(swimmer):
				swimmers.append(entry.duplicate())
	var near: Array = []
	for plant: Variant in (scene as Dictionary).get("near", []):
		if not plant is Dictionary:
			continue
		var piece: String = str((plant as Dictionary).get("piece", ""))
		if not ResourceLoader.exists(ART + "near/" + piece + ".svg"):
			continue
		near.append([piece, float((plant as Dictionary).get("x", 0.0)), float((plant as Dictionary).get("scale", 1.0)),
			bool((plant as Dictionary).get("flip", false))])
	var tint: Dictionary = (scene as Dictionary).get("tint", {}) if (scene as Dictionary).get("tint", {}) is Dictionary else {}
	var swim: Array = _pair(tint.get("swimmers", null), float(standard["swim_alpha"]))
	var rays: Array = _pair(tint.get("rays", null), float(standard["ray_alpha"]))
	var caustics: Array = _pair(tint.get("caustics", null), float(standard["caustic_alpha"]))
	var result: Dictionary = _entry(skin_id, dir, near, swimmers, _hex(tint.get("near", null)), _hex(tint.get("sand", null)),
		swim[0], swim[1], rays[0], rays[1], caustics[0], caustics[1])
	result["theme"] = true
	return result


## A hex colour of the data, white (no tint) when it is not one.
static func _hex(value: Variant) -> Color:
	return Color.html(str(value)) if value is String and Color.html_is_valid(value) else Color.WHITE


## A [colour, alpha] pair of the data's tint row, [white, `alpha`] when it is not one.
static func _pair(value: Variant, alpha: float) -> Array:
	if value is Array and (value as Array).size() == 2 and ((value as Array)[1] is float or (value as Array)[1] is int):
		return [_hex((value as Array)[0]), clampf(float((value as Array)[1]), 0.0, 1.0)]
	return [Color.WHITE, alpha]


## One scene (style sheet 25.3 to 25.6; placements from SOU-193's
## `art_src/pool_bg/tools/render_review.gd`): its folder, near pieces
## [piece, x, scale, flip], swimmers [name, y, scale] and the engine tints.
static func scene_data(tier: int) -> Dictionary:
	match tier:
		1:
			return _entry("t1_shallows", "tiers/1_shallows/",
				[["grass_tuft", 60.0, 0.7, false], ["seaweed_short", 130.0, 0.6, false], ["coral_fan", 880.0, 0.5, false],
				["grass_tuft", 950.0, 0.6, true]],
				[["fish_school", 520.0, 0.8], ["turtle", 860.0, 0.8]],
				Color.WHITE, Color.WHITE, Color("#1A6FA8"), 0.16, Color.WHITE, 1.0, Color.WHITE, 0.45)
		2:
			return _entry("t2_sandbar", "tiers/2_sandbar/",
				[["grass_tuft", 50.0, 0.7, false], ["grass_tuft", 120.0, 0.5, true], ["grass_tuft", 870.0, 0.55, false],
				["seaweed_short", 940.0, 0.65, true]],
				[["fish_school", 600.0, 0.8], ["ray", 900.0, 0.7]],
				Color.WHITE, Color.WHITE, Color("#2A7F94"), 0.16, Color("#FFF6E0"), 0.9, Color.WHITE, 0.45)
		3:
			return _entry("t3_tide_pools", "tiers/3_tide_pools/",
				[["coral_fan", 70.0, 0.5, false], ["tube_sponge", 150.0, 0.5, false], ["coral_branch", 870.0, 0.5, false],
				["seaweed_short", 950.0, 0.6, true]],
				[["fish_school", 560.0, 0.8], ["jellyfish", 800.0, 0.8]],
				Color.WHITE, Color("#E8F0F0"), Color("#1F5F80"), 0.16, Color.WHITE, 0.8, Color.WHITE, 0.4)
		4:
			return _entry("t4_open_water", "tiers/4_open_water/",
				[["seaweed_tall", 40.0, 0.55, false], ["grass_tuft", 960.0, 0.55, true]],
				[["whale", 760.0, 1.0], ["ray", 1040.0, 0.7], ["fish_school", 460.0, 0.7]],
				Color.WHITE, Color("#E0ECF4"), Color("#0B4E97"), 0.2, Color.WHITE, 0.8, Color.WHITE, 0.3)
		5:
			return _entry("t5_kelp_reef", "tiers/5_kelp_reef/",
				[["kelp_ribbon", 40.0, 0.8, false], ["kelp_ribbon", 110.0, 0.6, true], ["seaweed_short", 180.0, 0.5, false],
				["grass_tuft", 820.0, 0.5, false], ["kelp_ribbon", 890.0, 0.6, false], ["kelp_ribbon", 960.0, 0.85, true]],
				[["fish_school", 560.0, 0.8], ["turtle", 900.0, 0.8]],
				Color.WHITE, Color("#E0F0D8"), Color("#1F5F50"), 0.18, Color("#F2FFE0"), 0.6, Color("#F2FFE0"), 0.3)
		6:
			return _entry("t6_the_deep", "tiers/6_the_deep/",
				[["glow_anemone", 70.0, 0.6, false], ["tube_sponge", 150.0, 0.45, false], ["seaweed_short", 850.0, 0.5, true],
				["glow_anemone", 920.0, 0.7, true]],
				[["jellyfish", 640.0, 0.9], ["whale", 980.0, 0.8]],
				Color("#8FB0D8"), Color("#8FA8CC"), Color("#6FE3EF"), 0.22, Color("#9FD8FF"), 0.3, Color("#6FE3EF"), 0.12)
		7:
			return _entry("t7_storm_shelf", "tiers/7_storm_shelf/",
				[["seaweed_tall", 40.0, 0.6, false], ["grass_tuft", 120.0, 0.6, false], ["grass_tuft", 880.0, 0.55, false],
				["seaweed_tall", 960.0, 0.65, true]],
				[["fish_school", 700.0, 0.7], ["ray", 960.0, 0.6]],
				Color("#B8C8CC"), Color("#B0BCC0"), Color("#1E3F5C"), 0.2, Color("#D8E4EA"), 0.15, Color.WHITE, 0.1)
		8:
			return _entry("t8_abyss_gate", "tiers/8_abyss_gate/",
				[["glow_anemone", 60.0, 0.7, false], ["glow_anemone", 150.0, 0.5, true], ["coral_branch", 860.0, 0.45, false],
				["glow_anemone", 940.0, 0.7, true]],
				[["jellyfish", 640.0, 0.9], ["jellyfish", 900.0, 0.7], ["whale", 1060.0, 0.6]],
				Color("#7F90C8"), Color("#7F8EC0"), Color("#8FD8FF"), 0.24, Color.WHITE, 0.0, Color("#B48CFF"), 0.1)
	return _entry("standard", "standard/",
		[["seaweed_tall", 36.0, 0.62, false], ["coral_fan", 100.0, 0.5, false], ["seaweed_short", 152.0, 0.7, false],
		["grass_tuft", 250.0, 0.6, false], ["grass_tuft", 740.0, 0.5, true], ["seaweed_short", 836.0, 0.6, true],
		["coral_branch", 900.0, 0.55, false], ["seaweed_tall", 964.0, 0.7, true]],
		[["fish_school", 520.0, 0.8], ["ray", 820.0, 0.7], ["whale", 1010.0, 0.7], ["turtle", 700.0, 0.8],
		["jellyfish", 620.0, 0.8]],
		Color.WHITE, Color.WHITE, Color("#0B3D7E"), 0.16, Color.WHITE, 1.0, Color.WHITE, 0.35)


static func _entry(id: String, dir: String, near: Array, swimmers: Array, near_tint: Color, sand_tint: Color,
		swim_tint: Color, swim_alpha: float, ray_tint: Color, ray_alpha: float, caustic_tint: Color,
		caustic_alpha: float) -> Dictionary:
	return {
		"id": id, "dir": dir, "near": near, "swimmers": swimmers, "near_tint": near_tint, "sand_tint": sand_tint,
		"swim_tint": swim_tint, "swim_alpha": swim_alpha, "ray_tint": ray_tint, "ray_alpha": ray_alpha,
		"caustic_tint": caustic_tint, "caustic_alpha": caustic_alpha,
	}
