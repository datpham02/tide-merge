class_name SkinPreview
extends Control
## The stage of the Skins screen (phase3-design.md 3; m6-design.md 3.3, 7.1): it shows
## the **selected** card, never the equipped one. It is not physics and holds no rule:
## it draws a fixed picture from the position lists of `data/skins.json` (`preview`),
## so it is the same on every device. Depth, back to front (3):
##
## 1. `Stage/Art`: `stage_creatures`, `stage_pools` or `stage_effects` by the selected
##    tab, bottom-anchored, aspect kept, covering the stage, swapped with no fade.
## 2. `Stage/Light`: `tank_light` at the top (Creatures only), drifting as Phase 2's.
## 3. `Clip/Content`: the preview, the only layer that takes the tap. `Clip` is the
##    window of the content: the whole stage (radius 48), or on Effects the lens
##    (952 x min(stage, 1100), radius 40, centred, with a 6 px navy `LensOutline`).
## 4. `Frame`: `tank_frame2` over the whole stage, transparent middle.
##
## - **Creature set (3.1, with the Board's change on SOU-235):** all 11 creatures of the
##   set, no bubble, in the 4-4-3 grid in size order (SOU-212) spread over the water
##   above the sand, each body filling 70 % of its cell (about 155 px). Each bobs +/- 6
##   px and blinks. A tap squashes and enlarges a creature 1.35x (inside its cell); a
##   second tap, or a tap on another creature, sets it back.
## - **Pool theme (3.2):** the pool with the theme's scene under Classic's glass frame,
##   the limit line, the tide indicator, seven resting pieces in the equipped set and
##   one Buoy, one Pearl and one Jellyfish, at the stage's width, on its bottom.
## - **Merge effect (3.3, SOU-220/SOU-223):** a close-up of the equipped pool with two
##   resting crabs, zoomed `skin_preview_zoom` times on the clownfish's spot inside the
##   lens; the crabs merge by themselves every `skin_preview_replay_reset_s`, a tap
##   replays at once. Under Reduce Motion the fade plays once and on a tap.
##
## Hidden (the screen closed): nothing processes, the light's tweens are killed, the
## replay is freed (`release`). Under Reduce Motion: no bob, no blink, no light drift,
## the enlarge is a cut.

## A creature of the grid was tapped (its size 1 to 11).
signal creature_tapped(creature_size: int)
## The two crabs merged (the effect preview played once). `with_cue` is true for a tap
## and for the first merge after selecting a card, false for an automatic replay
## (m6-design.md 12.1: the `merge` cue never plays on automatic replays).
signal merged(with_cue: bool)

const POOL_BACKGROUND_SCENE: String = "res://scenes/game/pool_background.tscn"
const STAGE_ART: Dictionary = {
	SkinCatalog.CATEGORY_CREATURE_SET: "res://assets/ui/art/phase3/stage_creatures.png",
	SkinCatalog.CATEGORY_POOL_THEME: "res://assets/ui/art/phase3/stage_pools.png",
	SkinCatalog.CATEGORY_MERGE_EFFECT: "res://assets/ui/art/phase3/stage_effects.png",
}
const FRAME_ART: Texture2D = preload("res://assets/ui/art/phase2/tank_frame2.png")
const LIGHT_ART: Texture2D = preload("res://assets/ui/art/phase2/tank_light.png")
const KIND_LADDER: String = "ladder"
const KIND_POOL: String = "pool_tableau"
const KIND_EFFECT: String = "effect_replay"
const KEY_PREVIEW: String = "preview"
const KEY_RESET: String = "reset_key"
const KEY_ZOOM: String = "zoom_key"
## The crabs rest on screen this long before each merge (inside the replay period,
## never added to it), so every replay reads as "two crabs, then the splash".
const REPLAY_HOLD_S: float = 0.25
## The creature grid (SOU-212): rows of 4, 4 and 3, every creature the same size.
const GRID_ROWS: Array[int] = [4, 4, 3]
## A tapped creature grows to this scale (it stays inside its cell).
const GRID_ENLARGE: float = SkinsTokens.GRID_ENLARGE
const GRID_ENLARGE_S: float = 0.18
const META_ENLARGE_TWEEN: StringName = &"skin_preview_enlarge"
## The pool frame is drawn to the stage's width; its lowest drawn y (the glass outline
## under the floor).
const FRAME_BOTTOM: float = 1858.0
## A fixed seed for the pool's swimmers so two runs show the same picture.
const SWIMMER_SEED: int = 7

var _skins: Skins = null
var _catalog: SkinCatalog = null
var _balance: Balance = null
var _stage: Control = null
var _art: TextureRect = null
var _light: TextureRect = null
var _clip: Control = null
var _content: Node2D = null
var _lens_outline: Panel = null
var _frame_art: NinePatchRect = null
var _art_category: String = ""
var _clip_radius: int = SkinsTokens.STAGE_RADIUS
var _shown_id: String = ""
var _kind: String = ""
var _ladder: Array[PieceVisual] = []
## The body of each grid creature relative to its texture's centre, at scale 1 of the
## view (pixels), and its cell in the stage.
var _bodies: Array[Rect2] = []
var _cells: Array[Rect2] = []
var _frame: Node2D = null
var _pieces: Array[PieceVisual] = []
var _background: PoolBackground = null
var _effects: Effects = null
var _crabs: Array[PieceVisual] = []
var _result: PieceVisual = null
var _replay: Tween = null
var _merged: bool = false
var _merge_count: int = 0
var _zoom: float = 1.0
## Read from the system in `setup`; a test may set it (`set_reduce_motion`).
var reduce_motion: bool = false
var _preview_rows: Dictionary = {}
var _enlarged: PieceVisual = null
var _time: float = 0.0
var _light_drift: Tween = null
var _light_breath: Tween = null
var _light_shift: float = 0.0
var _fade: Tween = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Layers 1 and 2, clipped to the stage's rounded rectangle (radius 48).
	_stage = _masked("Stage", SkinsTokens.STAGE_RADIUS)
	add_child(_stage)
	_art = TextureRect.new()
	_art.name = "Art"
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_SCALE
	_stage.add_child(_art)
	_light = TextureRect.new()
	_light.name = "Light"
	_light.texture = LIGHT_ART
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_light.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_light.modulate.a = SkinsTokens.LIGHT_ALPHA_MAX
	_light.visible = false
	_stage.add_child(_light)
	# Layer 3: the content, clipped to its window (the stage, or the lens on Effects).
	_clip = _masked("Clip", SkinsTokens.STAGE_RADIUS)
	_clip.set_anchors_preset(Control.PRESET_TOP_LEFT)
	add_child(_clip)
	_content = Node2D.new()
	_content.name = "Content"
	_clip.add_child(_content)
	_lens_outline = Panel.new()
	_lens_outline.name = "LensOutline"
	_lens_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring: StyleBoxFlat = StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = UiTokens.NAVY
	ring.set_border_width_all(SkinsTokens.LENS_OUTLINE)
	ring.set_corner_radius_all(SkinsTokens.LENS_RADIUS)
	ring.anti_aliasing = true
	_lens_outline.add_theme_stylebox_override("panel", ring)
	_lens_outline.visible = false
	add_child(_lens_outline)
	# Layer 4: the glass frame over everything, transparent in the middle.
	_frame_art = NinePatchRect.new()
	_frame_art.name = "Frame"
	_frame_art.texture = FRAME_ART
	_frame_art.patch_margin_left = int(SkinsTokens.FRAME_MARGINS.x)
	_frame_art.patch_margin_top = int(SkinsTokens.FRAME_MARGINS.y)
	_frame_art.patch_margin_right = int(SkinsTokens.FRAME_MARGINS.z)
	_frame_art.patch_margin_bottom = int(SkinsTokens.FRAME_MARGINS.w)
	_frame_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_frame_art)
	resized.connect(_place)
	visibility_changed.connect(_update_motion)
	set_process(false)


## A Control that masks its children with a rounded rectangle of `radius` (drawn again
## only when it is resized).
func _masked(node_name: String, radius: int) -> Control:
	var mask: Control = Control.new()
	mask.name = node_name
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	mask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mask.set_meta(&"radius", radius)
	mask.draw.connect(_draw_mask.bind(mask))
	mask.resized.connect(mask.queue_redraw)
	return mask


func _draw_mask(mask: Control) -> void:
	var shape: StyleBoxFlat = StyleBoxFlat.new()
	shape.bg_color = Color.WHITE
	shape.set_corner_radius_all(int(mask.get_meta(&"radius", 0)))
	shape.anti_aliasing = true
	mask.draw_style_box(shape, Rect2(Vector2.ZERO, mask.size))


## Binds the stage to the skin rules (the catalogue, the equipped skins).
func setup(skins: Skins) -> void:
	_skins = skins
	_catalog = skins.catalog
	_balance = Balance.load_default()
	_preview_rows = _read_preview_rows()
	reduce_motion = CurrentView.system_reduce_motion()


## Shows the picture of `skin_id` (any card of any category); nothing for an unknown id.
func show_skin(skin_id: String) -> void:
	if _skins == null or not _catalog.has(skin_id):
		return
	_clear()
	_shown_id = skin_id
	var category: String = _catalog.category_of(skin_id)
	_show_stage_art(category)
	var row: Dictionary = _row_of(category)
	_kind = str(row.get("kind", ""))
	match _kind:
		KIND_LADDER:
			_build_ladder(skin_id)
		KIND_POOL:
			_build_pool(skin_id, row)
		KIND_EFFECT:
			_build_effect(skin_id, row)
	_place()
	_update_motion()
	if _kind == KIND_EFFECT:
		# The crabs rest a moment, then merge by themselves (with the cue).
		_schedule_merge(_hold_s(), true)


## Frees the picture (the screen closed): the pool's layers leave memory, the replay
## stops, the stage picture is let go.
func release() -> void:
	_clear()
	_art.texture = null
	_art_category = ""
	_update_motion()


## Reduce Motion on or off now: the bob, the blink and the light follow at once.
func set_reduce_motion(on: bool) -> void:
	reduce_motion = on
	for view: PieceVisual in _ladder:
		view.blink_enabled = not on
		view.set_eyes_closed(false)
	if on:
		_time = 0.0
	_place()
	_update_motion()


## The content fades in over 0.15 s (a card was selected, 8); a cut under Reduce Motion.
func fade_in() -> void:
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_fade = null
	_clip.modulate.a = 1.0
	if reduce_motion or not is_visible_in_tree():
		return
	_clip.modulate.a = 0.0
	_fade = create_tween()
	_fade.tween_property(_clip, "modulate:a", 1.0, SkinsTokens.CONTENT_FADE_S)


func shown_id() -> String:
	return _shown_id


func kind() -> String:
	return _kind


## The 11 creature views of the grid, in size order (1 to 11).
func ladder_views() -> Array[PieceVisual]:
	return _ladder


## The creatures resting in the pool tableau and the effect preview (the three specials
## last in the pool tableau).
func pool_pieces() -> Array[PieceVisual]:
	return _pieces


func pool_background() -> PoolBackground:
	return _background


func effects() -> Effects:
	return _effects


func crabs() -> Array[PieceVisual]:
	return _crabs


func result_piece() -> PieceVisual:
	return _result


func has_merged() -> bool:
	return _merged


## True while a merge or a reset of the effect preview is scheduled.
func is_replaying() -> bool:
	return _replay != null and _replay.is_valid()


## How many times the crabs have merged since the card was shown.
func merge_count() -> int:
	return _merge_count


## The close-up factor of the effect preview (`skin_preview_zoom`), 1 otherwise.
func zoom() -> float:
	return _zoom


## The pool frame of the pool and effect previews (scaled and placed in the window).
func frame() -> Node2D:
	return _frame


## The content's window in the stage's coordinates: the whole stage, or the lens on
## Effects (3.3). The close-up's clamp rule uses it.
func window_rect() -> Rect2:
	return Rect2(_clip.position, _clip.size)


## The radius the content is clipped to (48 on the stage, 40 in the lens).
func window_radius() -> int:
	return _clip_radius


func lens_outline() -> Panel:
	return _lens_outline


## Where the merge happens (the clownfish's spot) in the stage's own coordinates.
func merge_point() -> Vector2:
	if _frame == null or _result == null:
		return Vector2.ZERO
	return _clip.position + _frame.transform * _result.position


## The radius in px of the grid creature of `creature_size` (its bubble's radius: the
## body inside it fills the 136 px box).
func ladder_radius(creature_size: int) -> float:
	return _ladder[creature_size - 1].radius_px if creature_size >= 1 and creature_size <= _ladder.size() else 0.0


## The visible body of the grid creature of `creature_size` in the stage's coordinates,
## with its scale (enlarged or not) and its bob.
func body_rect(creature_size: int) -> Rect2:
	if creature_size < 1 or creature_size > _ladder.size():
		return Rect2()
	var view: PieceVisual = _ladder[creature_size - 1]
	var body: Rect2 = _bodies[creature_size - 1]
	var factor: Vector2 = view.scale * CreatureTextures.scale_for_radius(view.radius_px)
	return Rect2(_clip.position + view.position + body.position * factor, body.size * factor)


## The cell of the grid creature of `creature_size` in the stage's coordinates.
func cell_rect(creature_size: int) -> Rect2:
	if creature_size < 1 or creature_size > _cells.size():
		return Rect2()
	return Rect2(_clip.position + _cells[creature_size - 1].position, _cells[creature_size - 1].size)


## The enlarged creature of the grid (its size 1 to 11), or 0 when none is.
func enlarged_size() -> int:
	return _ladder.find(_enlarged) + 1 if _enlarged != null else 0


## The stage picture now (layer 1).
func stage_art() -> TextureRect:
	return _art


## The drift light (layer 2).
func light() -> TextureRect:
	return _light


## The glass frame (layer 4).
func frame_art() -> NinePatchRect:
	return _frame_art


func content_window() -> Control:
	return _clip


## True while the light's tweens run.
func is_light_moving() -> bool:
	return _light_drift != null and _light_drift.is_valid()


## The looping tweens of the stage (the light's), for the hidden-screen checks.
func looping_tweens() -> Array[Tween]:
	var tweens: Array[Tween] = []
	for tween: Tween in [_light_drift, _light_breath]:
		if tween != null:
			tweens.append(tween)
	return tweens


## True while the creatures bob (the stage processes).
func is_bobbing() -> bool:
	return _kind == KIND_LADDER and is_processing() and can_process() and not reduce_motion


# --- Building ----------------------------------------------------------------------

func _clear() -> void:
	_kill_replay()
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_fade = null
	_clip.modulate.a = 1.0
	for child: Node in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	_ladder.clear()
	_bodies.clear()
	_cells.clear()
	_enlarged = null
	_pieces.clear()
	_crabs.clear()
	_result = null
	_frame = null
	_background = null
	_effects = null
	_merged = false
	_merge_count = 0
	_zoom = 1.0
	_shown_id = ""
	_kind = ""
	_time = 0.0


## Layer 1: the tab's picture; only the selected tab's file is loaded (3.4).
func _show_stage_art(category: String) -> void:
	if category == _art_category and _art.texture != null:
		return
	_art_category = category
	var path: String = str(STAGE_ART.get(category, ""))
	_art.texture = load(path) as Texture2D if not path.is_empty() else null


func _build_ladder(skin_id: String) -> void:
	var textures: CreatureTextures = CreatureTextures.for_set(skin_id, _catalog)
	for creature_size: int in range(1, _balance.max_size() + 1):
		var view: PieceVisual = PieceVisual.new()
		view.setup(creature_size, _balance, textures, 1.0)
		# No bubble (3.1): only the base and the eyes are drawn, as on Home and in the tank.
		for layer: String in ["Squash/BubbleBack", "Squash/BubbleFront"]:
			(view.get_node(layer) as CanvasItem).visible = false
		view.blink_enabled = not reduce_motion
		var base: Texture2D = textures.get_layer(view.creature_id, CreatureTextures.LAYER_BASE)
		var body: Rect2 = Rect2(Vector2.ONE * -CreatureTextures.BUBBLE_RADIUS, Vector2.ONE * CreatureTextures.BUBBLE_RADIUS * 2.0)
		if base != null:
			var used: Rect2 = MenuOceanLife.opaque_rect(base)
			body = Rect2(used.position - base.get_size() * 0.5, used.size)
		# The body's size is set by `_fit_bodies` once the cells are known.
		_content.add_child(view)
		_ladder.append(view)
		_bodies.append(body)
	# Smaller creatures are drawn in front of larger ones (3.1).
	for index: int in range(_ladder.size() - 1, -1, -1):
		_content.move_child(_ladder[index], _ladder.size() - 1 - index)


func _build_pool(skin_id: String, row: Dictionary) -> void:
	_build_frame(skin_id)
	var textures: CreatureTextures = _skins.creature_textures()
	for piece: Variant in row.get("pieces", []):
		_make_piece(piece as Dictionary, textures)
	for special: Variant in row.get("specials", []):
		_make_piece(special as Dictionary, textures)


func _build_effect(skin_id: String, row: Dictionary) -> void:
	var equipped_theme: String = _skins.equipped(SkinCatalog.CATEGORY_POOL_THEME)
	_build_frame(equipped_theme)
	var textures: CreatureTextures = _skins.creature_textures()
	for piece: Variant in row.get("pieces", []):
		var view: PieceVisual = _make_piece(piece as Dictionary, textures)
		_crabs.append(view)
	_effects = Effects.new()
	_effects.name = "Effects"
	_effects.reduce_motion = reduce_motion
	_frame.add_child(_effects)
	_effects.setup(_balance, PoolLayout.new(_balance, UiTokens.SKIN_FRAME_SIZE))
	_effects.set_merge_effect(skin_id, _catalog)
	var result_row: Dictionary = row.get("result", {}) as Dictionary
	_result = _make_piece(result_row, textures)
	_result.visible = false
	_pieces.erase(_result)
	var zoom_key: String = str(row.get(KEY_ZOOM, ""))
	_zoom = _balance.get_float(zoom_key) if not zoom_key.is_empty() else 1.0
	if _zoom < 1.0:
		_zoom = 1.0


## The pool of the 1080 x 1920 frame: the scene of `theme_id` (the standard scene for
## Classic), Classic's glass frame over it, the limit line and the tide indicator.
func _build_frame(theme_id: String) -> void:
	var layout: PoolLayout = PoolLayout.new(_balance, UiTokens.SKIN_FRAME_SIZE)
	_frame = Node2D.new()
	_frame.name = "Frame"
	_content.add_child(_frame)
	var scene: PackedScene = load(POOL_BACKGROUND_SCENE) as PackedScene
	_background = scene.instantiate() as PoolBackground
	_background.name = "PoolBackground"
	_frame.add_child(_background)
	_background.rng.seed = SWIMMER_SEED
	_background.reduce_motion = CurrentView.system_reduce_motion()
	_background.setup(layout)
	_background.show_theme(theme_id, _catalog)
	var pool: PoolView = PoolView.new()
	pool.name = "PoolView"
	pool.draws_scene = false
	_frame.add_child(pool)
	pool.setup(layout, _balance)
	var limit: LimitLineView = LimitLineView.new()
	limit.name = "LimitLine"
	_frame.add_child(limit)
	limit.setup(layout, _balance)
	limit.set_height(_balance.get_float("limit_line_height"))
	limit.set_tide(true, 0.0, false)


func _make_piece(row: Dictionary, textures: CreatureTextures) -> PieceVisual:
	var view: PieceVisual = PieceVisual.new()
	var creature_id: String = str(row.get("id", ""))
	var radius: float = float(row.get("r", 0.0))
	var creature_size: int = _size_of(creature_id)
	if creature_size > 0:
		view.setup(creature_size, _balance, textures, radius)
	else:
		view.setup_special(_special_code(creature_id), _balance, textures, radius)
	view.blink_enabled = false
	view.position = Vector2(float(row.get("x", 0.0)), float(row.get("y", 0.0)))
	_frame.add_child(view)
	_pieces.append(view)
	return view


func _size_of(creature_id: String) -> int:
	for creature_size: int in range(1, _balance.max_size() + 1):
		if _balance.creature_id(creature_size) == creature_id:
			return creature_size
	return 0


func _special_code(creature_id: String) -> int:
	for code: int in SpecialPieces.KINDS:
		if SpecialPieces.id(code) == creature_id:
			return code
	return SpecialPieces.NONE


# --- Layout ------------------------------------------------------------------------

func _place() -> void:
	_place_stage_art()
	_place_window()
	if _kind == KIND_LADDER:
		_place_ladder()
	elif _kind == KIND_EFFECT and _frame != null and _result != null:
		_place_close_up()
	elif _frame != null:
		var k: float = _clip.size.x / UiTokens.SKIN_FRAME_SIZE.x
		_frame.scale = Vector2(k, k)
		_frame.position = Vector2(0.0, _clip.size.y - FRAME_BOTTOM * k)


## Layer 1 covers the stage: aspect kept, bottom-anchored, centred across (the top and
## the sides are cropped by the stage's clip). Layer 2 is a 952 x 600 box at the top.
func _place_stage_art() -> void:
	var file: Vector2 = SkinsTokens.STAGE_ART_SIZE
	var texture: Texture2D = _art.texture
	if texture != null:
		file = texture.get_size()
	var factor: float = maxf(size.x / maxf(file.x, 1.0), size.y / maxf(file.y, 1.0))
	var drawn: Vector2 = file * factor
	_art.size = drawn
	_art.position = Vector2((size.x - drawn.x) * 0.5, size.y - drawn.y)
	var box: Vector2 = SkinsTokens.LIGHT_BOX * (size.x / SkinsTokens.CONTENT_WIDTH)
	_light.size = box
	_light.position = Vector2((size.x - box.x) * 0.5 + _light_shift, 0.0)


## The content's window: the whole stage, or the lens on Effects (3.3).
func _place_window() -> void:
	var lens: bool = _kind == KIND_EFFECT
	var height: float = minf(size.y, SkinsTokens.LENS_MAX_HEIGHT) if lens else size.y
	_clip.position = Vector2(0.0, (size.y - height) * 0.5)
	_clip.size = Vector2(size.x, height)
	_clip_radius = SkinsTokens.LENS_RADIUS if lens else SkinsTokens.STAGE_RADIUS
	_clip.set_meta(&"radius", _clip_radius)
	_clip.queue_redraw()
	_lens_outline.visible = lens
	_lens_outline.position = _clip.position
	_lens_outline.size = _clip.size


## The close-up of 7.1: the frame drawn `_zoom` times the window's width, the view
## centred on the merge point and shifted only as far as it must to stay inside the
## drawn frame (x 0 to its width, y 0 to `FRAME_BOTTOM`).
func _place_close_up() -> void:
	var window: Vector2 = _clip.size
	if window.x < 8.0 or window.y < 8.0:
		return
	var k: float = window.x / UiTokens.SKIN_FRAME_SIZE.x * _zoom
	var half: Vector2 = window / (2.0 * k)
	var focus: Vector2 = _result.position
	var centre: Vector2 = Vector2(
		_clamp_centre(focus.x, half.x, UiTokens.SKIN_FRAME_SIZE.x),
		_clamp_centre(focus.y, half.y, FRAME_BOTTOM))
	_frame.scale = Vector2(k, k)
	_frame.position = window * 0.5 - centre * k


## `value` kept so that a window of half-size `half` around it stays in 0..`limit` (the
## middle when the window is larger than that).
func _clamp_centre(value: float, half: float, limit: float) -> float:
	if half * 2.0 >= limit:
		return limit * 0.5
	return clampf(value, half, limit - half)


## The 4-4-3 grid of 3.1 spread over the water (Board on SOU-235): four columns of
## (width - 64) / 4, three rows of (sand top - 64) / 3 from y 32, so the block fills the
## water above the sand; a row of 4 starts at x 32, the row of 3 is centred. Each
## creature's body fills 70 % of its cell's shorter side and sits at the cell's centre.
func _place_ladder() -> void:
	if _ladder.is_empty() or _clip.size.x < 8.0 or _clip.size.y < 8.0:
		return
	var window: Vector2 = _clip.size
	var pad: float = SkinsTokens.GRID_PAD
	var water: float = clampf(sand_top() - _clip.position.y, pad * 2.0 + 3.0, window.y)
	var cell_w: float = (window.x - pad * 2.0) / float(SkinsTokens.GRID_COLUMNS)
	var cell_h: float = (water - pad * 2.0) / float(GRID_ROWS.size())
	_cells.clear()
	for row: int in range(GRID_ROWS.size()):
		var count: int = GRID_ROWS[row]
		var left: float = (window.x - cell_w * float(count)) * 0.5
		for column: int in range(count):
			_cells.append(Rect2(left + cell_w * float(column), pad + cell_h * float(row), cell_w, cell_h))
	_fit_bodies(minf(cell_w, cell_h) * SkinsTokens.GRID_BODY_FILL)
	_place_views()


## The top of the sand in the stage's coordinates: y 850 of the 1000 px stage picture as
## drawn (bottom-anchored, aspect kept).
func sand_top() -> float:
	var file_height: float = _art.texture.get_size().y if _art.texture != null else SkinsTokens.STAGE_ART_SIZE.y
	return _art.position.y + _art.size.y * SkinsTokens.STAGE_SAND_Y / maxf(file_height, 1.0)


## Each grid creature's visible body fills a `box` x `box` square (aspect kept): its
## radius is scaled as Home's creatures. Only on a layout change, never per frame.
func _fit_bodies(box: float) -> void:
	for index: int in range(_ladder.size()):
		var body: Rect2 = _bodies[index]
		var side: float = maxf(maxf(body.size.x, body.size.y), 1.0)
		var radius: float = box / side * CreatureTextures.BUBBLE_RADIUS
		if not is_equal_approx(_ladder[index].radius_px, radius):
			_ladder[index].set_radius(radius)


## The side of the square each grid creature's body fills now (70 % of its cell's
## shorter side), 0 before the grid is placed.
func body_box() -> float:
	if _cells.is_empty():
		return 0.0
	return minf(_cells[0].size.x, _cells[0].size.y) * SkinsTokens.GRID_BODY_FILL


## Each creature at its cell's centre (its body's centre, with its scale), plus the bob.
func _place_views() -> void:
	for index: int in range(mini(_ladder.size(), _cells.size())):
		var view: PieceVisual = _ladder[index]
		var factor: Vector2 = view.scale * CreatureTextures.scale_for_radius(view.radius_px)
		var centre: Vector2 = _cells[index].get_center() + Vector2(0.0, bob_offset(index + 1))
		view.position = centre - _bodies[index].get_center() * factor


## The bob of 3.1 now: +/- 6 px, period 2.6 + 0.12 x (size - 1) s, phase size x 0.5 rad;
## 0 under Reduce Motion.
func bob_offset(creature_size: int) -> float:
	if reduce_motion:
		return 0.0
	var period: float = SkinsTokens.BOB_PERIOD_S + SkinsTokens.BOB_PERIOD_PER_SIZE_S * float(creature_size - 1)
	return SkinsTokens.BOB_PX * sin(TAU * _time / period + float(creature_size) * SkinsTokens.BOB_PHASE_PER_SIZE)


func _process(delta: float) -> void:
	if _kind != KIND_LADDER or reduce_motion:
		return
	_time += delta
	_place_views()


# --- Motion while shown --------------------------------------------------------------------

## Shown: the grid bobs and blinks, the light drifts (Creatures, no Reduce Motion).
## Hidden: nothing processes and the light's tweens are killed.
func _update_motion() -> void:
	var on: bool = is_visible_in_tree()
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	set_process(on and _kind == KIND_LADDER and not reduce_motion)
	_light.visible = _art_category == SkinCatalog.CATEGORY_CREATURE_SET
	if on and _light.visible and not reduce_motion:
		_start_light()
	else:
		_stop_light()


## The light drifts +/- 16 px sideways over 7 s and its alpha moves 0.5 to 0.8 over 5 s
## (Phase 2's tank light).
func _start_light() -> void:
	if is_light_moving():
		return
	_stop_light()
	var quarter: float = SkinsTokens.LIGHT_DRIFT_S * 0.25
	var px: float = SkinsTokens.LIGHT_DRIFT_PX
	_light_drift = create_tween().set_loops()
	_light_drift.tween_method(_set_light_shift, 0.0, px, quarter).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_light_drift.tween_method(_set_light_shift, px, -px, quarter * 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_light_drift.tween_method(_set_light_shift, -px, 0.0, quarter).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var half: float = SkinsTokens.LIGHT_ALPHA_S * 0.5
	_light_breath = create_tween().set_loops()
	_light_breath.tween_property(_light, "modulate:a", SkinsTokens.LIGHT_ALPHA_MIN, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_light_breath.tween_property(_light, "modulate:a", SkinsTokens.LIGHT_ALPHA_MAX, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _stop_light() -> void:
	for tween: Tween in [_light_drift, _light_breath]:
		if tween != null and tween.is_valid():
			tween.kill()
	_light_drift = null
	_light_breath = null
	_set_light_shift(0.0)
	_light.modulate.a = SkinsTokens.LIGHT_ALPHA_MAX


func _set_light_shift(shift: float) -> void:
	_light_shift = shift
	_light.position.x = (size.x - _light.size.x) * 0.5 + shift


# --- Taps (the stage ignores everything but one tap) ------------------------------------

func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		tap_at(button.position)
		accept_event()


## A tap at `local_position` (the stage's own coordinates): the grid squashes and
## enlarges the creature whose cell is under it (a second tap sets it back); the effect
## preview merges the two crabs; the pool does nothing.
func tap_at(local_position: Vector2) -> void:
	match _kind:
		KIND_LADDER:
			var point: Vector2 = local_position - _clip.position
			for index: int in range(mini(_ladder.size(), _cells.size())):
				if _cells[index].has_point(point):
					var view: PieceVisual = _ladder[index]
					view.play_squash()
					_toggle_enlarge(view)
					creature_tapped.emit(index + 1)
					return
		KIND_EFFECT:
			replay()


## Enlarges `view` (drawn above its neighbours) and sets the one enlarged before back; a
## second tap on the enlarged creature sets it back. Under Reduce Motion the size changes
## at once.
func _toggle_enlarge(view: PieceVisual) -> void:
	var previous: PieceVisual = _enlarged
	_enlarged = null if previous == view else view
	if previous != null:
		_scale_view(previous, 1.0)
		previous.z_index = 0
	if _enlarged != null:
		_enlarged.z_index = 1
		_scale_view(_enlarged, GRID_ENLARGE)


func _scale_view(view: PieceVisual, target: float) -> void:
	# One size tween per creature: a quick second tap replaces the running one.
	if view.has_meta(META_ENLARGE_TWEEN):
		var running: Tween = view.get_meta(META_ENLARGE_TWEEN) as Tween
		if running != null and running.is_valid():
			running.kill()
		view.remove_meta(META_ENLARGE_TWEEN)
	if reduce_motion:
		view.scale = Vector2(target, target)
		_place_views()
		return
	var tween: Tween = view.create_tween()
	view.set_meta(META_ENLARGE_TWEEN, tween)
	tween.tween_property(view, "scale", Vector2(target, target), GRID_ENLARGE_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A tap on the effect preview (7.1): the merge replays at once (a tap during a replay
## restarts it), with the `merge` cue; the automatic cycle goes on from it.
func replay() -> void:
	if _kind != KIND_EFFECT:
		return
	_merge(true)


## The replay period (`skin_preview_replay_reset_s`): one merge per period.
func replay_period_s() -> float:
	return maxf(_balance.get_float(str(_row_of(SkinCatalog.CATEGORY_MERGE_EFFECT).get(KEY_RESET, ""))), 0.0)


## The crabs merge into the clownfish with the selected effect. The crabs are back
## `REPLAY_HOLD_S` before the period ends and merge again when it does; under Reduce
## Motion they are back at the end of the period and wait for a tap.
func _merge(with_cue: bool) -> void:
	_kill_replay()
	if _result == null or _crabs.size() < 2 or _effects == null:
		return
	_merged = true
	_merge_count += 1
	for crab: PieceVisual in _crabs:
		crab.visible = false
	_result.visible = true
	_result.play_pop()
	_effects.merge_splash(_result.position, _result.radius_px)
	merged.emit(with_cue)
	var period: float = replay_period_s()
	var hold: float = _hold_s()
	_replay = create_tween()
	if reduce_motion:
		_replay.tween_interval(period)
		_replay.tween_callback(_reset_merge)
		return
	_replay.tween_interval(period - hold)
	_replay.tween_callback(_reset_merge)
	_replay.tween_interval(hold)
	_replay.tween_callback(_merge.bind(false))


## The resting time of the crabs before a merge: `REPLAY_HOLD_S`, at most half the period.
func _hold_s() -> float:
	return minf(REPLAY_HOLD_S, replay_period_s() * 0.5)


## A merge `delay_s` from now (the first one after selecting a card).
func _schedule_merge(delay_s: float, with_cue: bool) -> void:
	_kill_replay()
	_replay = create_tween()
	_replay.tween_interval(maxf(delay_s, 0.0))
	_replay.tween_callback(_merge.bind(with_cue))


func _reset_merge() -> void:
	_merged = false
	for crab: PieceVisual in _crabs:
		crab.visible = true
	if _result != null:
		_result.visible = false


func _kill_replay() -> void:
	if _replay != null and _replay.is_valid():
		_replay.kill()
	_replay = null


# --- Data --------------------------------------------------------------------------

## The `preview` block of each category of the catalogue file (7.1): the lists of
## positions, kept as data.
func _read_preview_rows() -> Dictionary:
	var rows: Dictionary = {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_catalog.path))
	if parsed is Dictionary:
		for category: Variant in (parsed as Dictionary).get("categories", []):
			var entry: Dictionary = category as Dictionary
			rows[str(entry.get("id", ""))] = entry.get(KEY_PREVIEW, {})
	return rows


func _row_of(category: String) -> Dictionary:
	return _preview_rows.get(category, {}) as Dictionary
