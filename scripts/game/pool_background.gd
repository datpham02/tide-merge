class_name PoolBackground
extends Node2D
## The living pool background (SOU-194; art SOU-193, style sheet section 25;
## painted scenes SOU-260): one painted picture per scene, drawn inside the
## tank behind the pool's surface, glass and pieces, with far swimmers, soft
## moving light and swaying near plants over it.
## Board 2026-12-09: shimmering light (rays fading in and out, caustics moving
## on the sand), small far swimmers now and then, plants swaying, and one scene
## per climb tier; the endless game and the menu keep the standard scene, an
## Event Map uses its band's tier (`tier_for`).
## M6-08 (m6-design.md 4.4, P8): in the endless game the equipped pool theme
## replaces the standard scene (its own picture, its tint row, swimmers and
## near placement over the shared art); levels, Event Maps and the Daily
## challenge keep their tier scene. The glass frame is the pool view's and is
## never themed.
## SOU-260 (Board 2026-12-24): the picture (`scene.webp` of the scene's folder,
## the Board-approved painting with its own light rays, corals and sand)
## replaces the old water, far, mid and sand layers. The painted light is
## already there, so the moving rays and caustics are only a soft extra on top
## (low alphas in `scene_data`); the corals are painted, so the near layer
## keeps only the five painted plants, placed at the walls clear of them.
##
## Everything here is visual: no collider, no input, no link to the pieces.
## The layers live in pool-local coordinates (the 1000 × 1500 water rect of
## the 1080 × 1920 base, style sheet 25.2) under `Layers`, which `setup()`
## places on the water and scales with the layout. The full-height layers
## (the picture, the rays) are drawn as the water body with a tilted top edge
## (`surface_source`), so nothing shows above the surface line.
##
## One picture in memory (m6 4.4 P9): only the shown scene's picture is
## loaded, and the one before it is released when the scene changes.
##
## One clock drives every motion. It advances in `_process` only, so Pause
## (the tree pauses this node) freezes the light, the sway and the swimmers;
## the shaders read it as a uniform, never TIME. Reduce Motion stops the
## clock and the sway, removes the swimmers and holds the rays and caustics
## still at the scene's alpha (style sheet 25.6).

const ART: String = "res://assets/pool_bg/"
## The painted picture of a scene, in the scene's folder (m6 4.4, P9).
const PICTURE: String = "scene.webp"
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
## The base line of the near pieces (their bottom-centre pivot), on the
## painted sand in front of the painted rocks and corals; a placement may
## give its own base y (a plant on a rock's top).
const NEAR_BASE_Y: float = 1468.0

## The tier shown by the endless game and the menu.
const STANDARD: int = 0
const TIER_COUNT: int = 8
## An Event Map's band (1 to 3) uses the tier closest to its difficulty:
## m5-design.md 6.4 puts bands 1 to 3 at about tiers 3 to 4, 6 to 7 and 7 to
## 8; each band takes the top of its range.
const BAND_TIERS: Dictionary = {1: 4, 2: 7, 3: 8}

## Light: the rays slide this far per second (they tile in x) and their alpha
## breathes between RAY_LOW and 1 × the scene's alpha over RAY_PERIOD_S (slow:
## no flashing).
const RAY_SLIDE_PX_S: float = 7.0
const RAY_LOW: float = 0.45
const RAY_PERIOD_S: float = 11.0
## The glow anemone's own slow alpha pulse (style sheet 25.4).
const GLOW_LOW: float = 0.8
const GLOW_PERIOD_S: float = 5.0

## The near pieces (the painted plants of `assets/pool_bg/near/`): lean in
## degrees at the top, sway period in seconds (style sheet 25.4: ±4–8°,
## 2.5–4 s). Every piece sways.
const NEAR_SWAY: Dictionary = {
	"seaweed_tall": Vector2(7.0, 3.4), "seaweed_short": Vector2(6.0, 2.8),
	"kelp_ribbon": Vector2(6.0, 4.0), "grass_tuft": Vector2(5.0, 2.6),
	"glow_anemone": Vector2(4.0, 3.2),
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
## The shown scene's picture (the only one held).
var _picture_texture: Texture2D = null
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
var _caustics_material: ShaderMaterial = null
## The surface line the water was last drawn under (Reduce Motion redraws on change).
var _drawn_surface: Vector2 = Vector2.ZERO

@onready var _layers: Node2D = $Layers
@onready var _picture: Node2D = $Layers/Picture
@onready var _swimmers: Node2D = $Layers/Swimmers
@onready var _rays: Node2D = $Layers/Rays
@onready var _caustics: Sprite2D = $Layers/Caustics
@onready var _near: Node2D = $Layers/Near


func _ready() -> void:
	rng.randomize()
	_picture.draw.connect(_draw_picture)
	_rays.draw.connect(_draw_rays)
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
	_picture.queue_redraw()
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
## id or a theme whose picture is not in the build shows the standard scene,
## with no error (m6 C9). True when the theme itself is shown.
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
	_tier = tier
	_scene = scene
	# P9 / AC-32: the new picture replaces the old one in memory.
	_picture_texture = load(picture_path(scene)) as Texture2D
	_caustics_material.set_shader_parameter("tint", _scene["caustic_tint"])
	_caustics_material.set_shader_parameter("strength", float(_scene["caustic_alpha"]))
	_caustics.visible = float(_scene["caustic_alpha"]) > 0.0
	_rays.visible = float(_scene["ray_alpha"]) > 0.0
	_rays.modulate = Color(_scene["ray_tint"], float(_scene["ray_alpha"]))
	_build_near()
	_clear_swimmer()
	_swim_wait = rng.randf_range(SWIM_GAP_MIN_S, SWIM_GAP_MAX_S)
	_apply_motion()
	_picture.queue_redraw()
	_rays.queue_redraw()


## The tier shown (0 = standard).
func tier() -> int:
	return _tier


## The shown scene's id ("standard", "t1_shallows" … "t8_abyss_gate", or a theme id).
func scene_id() -> String:
	return str(_scene.get("id", ""))


## The shown scene's picture (the only picture this node holds).
func picture() -> Texture2D:
	return _picture_texture


## The picture file of a scene row (`scene_data`, `theme_scene_data`).
static func picture_path(scene: Dictionary) -> String:
	var dir: String = str(scene.get("dir", ""))
	return (dir if dir.contains("://") else ART + dir) + PICTURE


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
			_picture.queue_redraw()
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
	# The surface may tilt every frame; the picture follows it.
	var surface: Vector2 = _surface()
	if surface != _drawn_surface:
		_drawn_surface = surface
		_picture.queue_redraw()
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


## The painted picture over the whole water body (1000 × 1500 pool-local,
## whatever the file's own size), cut at the surface line.
func _draw_picture() -> void:
	if _scene.is_empty() or _picture_texture == null:
		return
	var white: PackedColorArray = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	var body: Array = _body(Vector2(POOL_W, POOL_H), 0.0)
	_picture.draw_polygon(body[0], white, body[1], _picture_texture)


func _draw_rays() -> void:
	if _scene.is_empty() or float(_scene["ray_alpha"]) <= 0.0:
		return
	var white: PackedColorArray = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	var slide: float = 0.0 if reduce_motion else fposmod(_time * RAY_SLIDE_PX_S, RAYS_SIZE.x)
	var rays: Array = _body(RAYS_SIZE, slide)
	_rays.draw_polygon(rays[0], white, rays[1], _texture("light/sun_rays.svg"))


## The near pieces of the scene: a sprite each, pivot at its bottom centre on
## its base line, its own sway material, out of phase with its neighbours.
func _build_near() -> void:
	for sprite: Sprite2D in _near_sprites:
		sprite.queue_free()
	_near_sprites.clear()
	var index: int = 0
	for entry: Array in _scene["near"]:
		var piece: String = str(entry[0])
		var texture: Texture2D = _texture(near_path(piece))
		if texture == null:
			continue
		var sprite: Sprite2D = Sprite2D.new()
		sprite.name = "%s_%d" % [piece, index]
		sprite.texture = texture
		sprite.centered = false
		sprite.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
		sprite.position = Vector2(float(entry[1]), near_base_y(entry))
		sprite.scale = Vector2(float(entry[2]), float(entry[2]))
		sprite.flip_h = bool(entry[3])
		var sway: Vector2 = NEAR_SWAY.get(piece, Vector2(5.0, 3.0))
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = SWAY_SHADER
		material.set_shader_parameter("lean_px", tan(deg_to_rad(sway.x)) * texture.get_height())
		material.set_shader_parameter("ripple_uv", NEAR_RIPPLE_UV)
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


## The file of near piece `piece`.
static func near_path(piece: String) -> String:
	return "near/" + piece + ".png"


## The base y of a near placement [piece, x, scale, flip, base y?].
static func near_base_y(entry: Array) -> float:
	return float(entry[4]) if entry.size() > 4 else NEAR_BASE_Y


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

## The shared art under ART (light, near plants, swimmers), loaded once.
func _texture(rel: String) -> Texture2D:
	if not _textures.has(rel):
		var path: String = ART + rel
		_textures[rel] = load(path) as Texture2D if ResourceLoader.exists(path) else null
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
## own picture (`id` the theme id, `dir` its folder), its swimmer set at the
## standard scene's depths and sizes, its near placement and its tint row over
## the shared art. {} for the Classic theme (its scene is `null`: the standard
## scene), an unknown or non-theme id, or a theme whose picture is not in the
## build. A near plant whose art is not in the build is left out.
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
	if not ResourceLoader.exists(dir + PICTURE):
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
		if not ResourceLoader.exists(ART + near_path(piece)):
			continue
		var entry: Array = [piece, float((plant as Dictionary).get("x", 0.0)), float((plant as Dictionary).get("scale", 1.0)),
			bool((plant as Dictionary).get("flip", false))]
		if (plant as Dictionary).has("y"):
			entry.append(float((plant as Dictionary)["y"]))
		near.append(entry)
	var tint: Dictionary = (scene as Dictionary).get("tint", {}) if (scene as Dictionary).get("tint", {}) is Dictionary else {}
	var swim: Array = _pair(tint.get("swimmers", null), float(standard["swim_alpha"]))
	var rays: Array = _pair(tint.get("rays", null), float(standard["ray_alpha"]))
	var caustics: Array = _pair(tint.get("caustics", null), float(standard["caustic_alpha"]))
	var result: Dictionary = _entry(skin_id, dir, near, swimmers, _hex(tint.get("near", null)),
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


## One scene: its folder (the picture is `scene.webp` there), near pieces
## [piece, x, scale, flip, base y?] and swimmers [name, y, scale], and the
## engine tints: the near tint lowers the plants to the scene's light, the
## swimmers are faint dark far shapes, and the rays and caustics only add a
## soft shimmer to the painted light.
## The plants (Board, SOU-260 review of 4c6d2e0) frame both walls as in the
## approved mock: groups of two or three at x 30 to 190 and 810 to 970 (a
## small one may stand nearer the clear band, never in skin_near_clear_x),
## with different heights and flips, not mirrored left to right, in front of
## the painted rocks' edges and clear of the painted corals' middles. Tall
## seaweed stands about 200 to 270 px high, kelp 350 to 480 (texture
## heights 330 and 440 times the scale). Kelp Reef is a kelp forest (5 kelp
## in two groups); Open Water stays sparse. Each entry is drawn over the one
## before it, so the tall back plants come first; a lower base (y) stands
## nearer the viewer.
static func scene_data(tier: int) -> Dictionary:
	match tier:
		1:
			return _entry("t1_shallows", "tiers/1_shallows/",
				[["seaweed_tall", 38.0, 0.72, true, 1490.0], ["grass_tuft", 215.0, 0.7, false, 1494.0],
				["seaweed_tall", 805.0, 0.64, false, 1488.0], ["grass_tuft", 870.0, 0.62, true, 1496.0],
				["seaweed_short", 975.0, 0.6, true, 1497.0]],
				[["fish_school", 520.0, 0.8], ["turtle", 860.0, 0.8]],
				Color.WHITE, Color("#3A9CC8"), 0.16, Color.WHITE, 0.3, Color.WHITE, 0.22)
		2:
			return _entry("t2_sandbar", "tiers/2_sandbar/",
				[["seaweed_tall", 135.0, 0.8, false, 1488.0], ["seaweed_tall", 40.0, 0.66, true, 1495.0],
				["grass_tuft", 222.0, 0.72, false, 1494.0],
				["seaweed_tall", 815.0, 0.74, true, 1490.0], ["seaweed_short", 762.0, 0.58, false, 1496.0],
				["grass_tuft", 985.0, 0.7, true, 1497.0]],
				[["fish_school", 600.0, 0.8], ["ray", 900.0, 0.7]],
				Color.WHITE, Color("#4E9E8A"), 0.16, Color("#FFF6E0"), 0.28, Color.WHITE, 0.22)
		3:
			return _entry("t3_tide_pools", "tiers/3_tide_pools/",
				[["seaweed_tall", 185.0, 0.66, false, 1492.0], ["seaweed_short", 62.0, 0.7, true, 1496.0],
				["grass_tuft", 240.0, 0.6, true, 1495.0],
				["seaweed_tall", 820.0, 0.72, true, 1494.0], ["seaweed_short", 950.0, 0.6, false, 1497.0],
				["grass_tuft", 768.0, 0.55, false, 1496.0]],
				[["fish_school", 560.0, 0.8], ["jellyfish", 800.0, 0.8]],
				Color.WHITE, Color("#1E8A8A"), 0.16, Color.WHITE, 0.25, Color.WHITE, 0.2)
		4:
			return _entry("t4_open_water", "tiers/4_open_water/",
				[["seaweed_tall", 160.0, 0.78, false, 1490.0], ["grass_tuft", 95.0, 0.7, true, 1496.0],
				["kelp_ribbon", 815.0, 0.82, true, 1490.0]],
				[["whale", 760.0, 1.0], ["ray", 1040.0, 0.7], ["fish_school", 460.0, 0.7]],
				Color.WHITE, Color("#1A70B8"), 0.16, Color.WHITE, 0.25, Color.WHITE, 0.16)
		5:
			return _entry("t5_kelp_reef", "tiers/5_kelp_reef/",
				[["kelp_ribbon", 115.0, 1.08, true, 1480.0], ["kelp_ribbon", 38.0, 0.92, false, 1494.0],
				["kelp_ribbon", 185.0, 0.8, false, 1488.0], ["grass_tuft", 235.0, 0.62, true, 1496.0],
				["kelp_ribbon", 960.0, 1.04, true, 1490.0], ["kelp_ribbon", 875.0, 0.84, false, 1495.0],
				["grass_tuft", 812.0, 0.7, false, 1497.0]],
				[["fish_school", 560.0, 0.8], ["turtle", 900.0, 0.8]],
				Color.WHITE, Color("#3E8A50"), 0.16, Color("#F2FFE0"), 0.22, Color("#F2FFE0"), 0.15)
		6:
			return _entry("t6_the_deep", "tiers/6_the_deep/",
				[["seaweed_tall", 60.0, 0.7, false, 1494.0], ["glow_anemone", 150.0, 0.8, false, 1494.0],
				["grass_tuft", 210.0, 0.6, true, 1496.0],
				["kelp_ribbon", 950.0, 0.82, true, 1490.0], ["glow_anemone", 860.0, 0.72, true, 1496.0]],
				[["jellyfish", 640.0, 0.9], ["whale", 980.0, 0.8]],
				Color("#6F90B8"), Color("#021A33"), 0.22, Color("#9FD8FF"), 0.12, Color("#6FE3EF"), 0.08)
		7:
			return _entry("t7_storm_shelf", "tiers/7_storm_shelf/",
				[["seaweed_tall", 175.0, 0.7, false, 1492.0], ["seaweed_short", 60.0, 0.65, true, 1496.0],
				["grass_tuft", 238.0, 0.6, false, 1496.0],
				["seaweed_tall", 830.0, 0.66, true, 1494.0], ["grass_tuft", 920.0, 0.7, true, 1497.0]],
				[["fish_school", 700.0, 0.7], ["ray", 960.0, 0.6]],
				Color("#A0B0BC"), Color("#1A3448"), 0.2, Color("#D8E4EA"), 0.08, Color.WHITE, 0.06)
		8:
			return _entry("t8_abyss_gate", "tiers/8_abyss_gate/",
				[["seaweed_tall", 70.0, 0.66, false, 1495.0], ["glow_anemone", 175.0, 0.8, false, 1494.0],
				["glow_anemone", 240.0, 0.55, true, 1497.0],
				["seaweed_short", 870.0, 0.7, true, 1494.0], ["glow_anemone", 800.0, 0.75, true, 1496.0],
				["glow_anemone", 950.0, 0.6, false, 1497.0]],
				[["jellyfish", 640.0, 0.9], ["jellyfish", 900.0, 0.7], ["whale", 1060.0, 0.6]],
				Color("#8A84C8"), Color("#120A3A"), 0.22, Color.WHITE, 0.0, Color("#B48CFF"), 0.06)
	return _entry("standard", "standard/",
		[["seaweed_tall", 188.0, 0.8, false, 1478.0], ["seaweed_tall", 30.0, 0.68, true, 1495.0],
		["grass_tuft", 105.0, 0.7, false, 1494.0],
		["seaweed_tall", 815.0, 0.76, true, 1482.0], ["seaweed_short", 885.0, 0.7, false, 1495.0],
		["grass_tuft", 975.0, 0.75, true, 1497.0]],
		[["fish_school", 520.0, 0.8], ["ray", 820.0, 0.7], ["whale", 1010.0, 0.7], ["turtle", 700.0, 0.8],
		["jellyfish", 620.0, 0.8]],
		Color.WHITE, Color("#1F6FB5"), 0.16, Color.WHITE, 0.3, Color.WHITE, 0.2)


static func _entry(id: String, dir: String, near: Array, swimmers: Array, near_tint: Color,
		swim_tint: Color, swim_alpha: float, ray_tint: Color, ray_alpha: float, caustic_tint: Color,
		caustic_alpha: float) -> Dictionary:
	return {
		"id": id, "dir": dir, "near": near, "swimmers": swimmers, "near_tint": near_tint,
		"swim_tint": swim_tint, "swim_alpha": swim_alpha, "ray_tint": ray_tint, "ray_alpha": ray_alpha,
		"caustic_tint": caustic_tint, "caustic_alpha": caustic_alpha,
	}
