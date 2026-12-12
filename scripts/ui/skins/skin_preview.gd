class_name SkinPreview
extends Control
## The preview panel of the Skins screen (m6-design.md 3.3, 7.1): a rounded glass
## panel that shows the **selected** card, never the equipped one. It is not
## physics: no engine run and no random number. It draws a fixed picture from
## the position lists of `data/skins.json` (`preview`, the coordinates of
## `art_src/mockups/game-screen.svg`), so it is the same on every device.
##
## - **Creature set:** all 11 creatures of the set at the SAME display size, in
##   bubbles, in a 4-4-3 grid in size order (plankton to blue whale), so the small
##   ones read as well as the big ones (Board change, SOU-212, replacing the true
##   relative size ladder of 7.1). A tap on a creature squashes it (`land_squash`)
##   and enlarges it; a second tap, or a tap on another creature, sets it back.
## - **Pool theme:** the pool with the theme's scene (its water, far, mid,
##   swimmers, rays, sand, caustics and near plants) under Classic's glass frame,
##   the limit line and the tide indicator, seven resting pieces in the equipped
##   set and one Buoy, one Pearl and one Jellyfish.
## - **Merge effect** (SOU-220/SOU-223): a **close-up** of the same pool (the
##   equipped theme) with two resting crabs, zoomed `skin_preview_zoom` times on
##   the clownfish's spot: the window is centred on that spot and shifted only as
##   far as it must to stay inside the frame. The crabs merge into the clownfish
##   with the selected effect **by themselves** and the merge replays every
##   `skin_preview_replay_reset_s` while the card is shown; a tap replays it at
##   once. Under Reduce Motion the Classic fade of E6 plays once on selecting the
##   card and on a tap, with no automatic replay. Changing the chip or leaving the
##   screen (`release`) frees the picture, and its replay with it.
##
## The picture holds no rule and changes nothing: a tap on it never buys or
## equips.

## A creature of the ladder was tapped (its size 1 to 11).
signal creature_tapped(creature_size: int)
## The two crabs merged (the effect preview played once). `with_cue` is true for
## a tap and for the first merge after selecting a card, false for an automatic
## replay (m6-design.md 12.1: the `merge` cue never plays on automatic replays).
signal merged(with_cue: bool)

const POOL_BACKGROUND_SCENE: String = "res://scenes/game/pool_background.tscn"
const KIND_LADDER: String = "ladder"
const KIND_POOL: String = "pool_tableau"
const KIND_EFFECT: String = "effect_replay"
const KEY_PREVIEW: String = "preview"
const KEY_RESET: String = "reset_key"
const KEY_ZOOM: String = "zoom_key"
## The crabs rest on screen this long before each merge (inside the replay
## period, never added to it), so every replay reads as "two crabs, then the
## splash" and not as a splash on a loop.
const REPLAY_HOLD_S: float = 0.25
## The creature grid (SOU-212): rows of 4, 4 and 3, every creature the same size.
const GRID_ROWS: Array[int] = [4, 4, 3]
## Air round the grid (base px).
const GRID_PAD: float = 32.0
## The bubble diameter: at most this (base px, the Board's 110 to 130 px at 1080
## width), smaller only when the panel is too short for three rows.
const GRID_DIAMETER_MAX: float = 128.0
## A tapped creature grows to this scale (it stays inside its cell).
const GRID_ENLARGE: float = 1.6
const GRID_ENLARGE_S: float = 0.18
const META_ENLARGE_TWEEN: StringName = &"skin_preview_enlarge"
## The pool frame is drawn to the panel's width; its lowest drawn y (the glass
## outline under the floor).
const FRAME_BOTTOM: float = 1858.0
## A fixed seed for the pool's swimmers so two runs show the same picture.
const SWIMMER_SEED: int = 7

var _skins: Skins = null
var _catalog: SkinCatalog = null
var _balance: Balance = null
var _clip: Control = null
var _content: Node2D = null
var _border: Control = null
var _wash: TextureRect = null
var _shown_id: String = ""
var _kind: String = ""
var _ladder: Array[PieceVisual] = []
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
## Read from the system in `setup`; a test may set it before showing a card.
var reduce_motion: bool = false
var _preview_rows: Dictionary = {}
var _enlarged: PieceVisual = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(0.0, float(UiTokens.SKIN_PREVIEW_MIN_HEIGHT))
	_clip = Control.new()
	_clip.name = "Clip"
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_clip.draw.connect(_draw_plate)
	add_child(_clip)
	# The ladder stands in open water: a soft light-to-deep wash under the creatures
	# (a child of the clipped plate, so the rounded corners cut it).
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gradient.colors = PackedColorArray([Color("#BDF3F8"), UiTokens.OCEAN_CYAN, UiTokens.OCEAN_BLUE])
	var wash_texture: GradientTexture2D = GradientTexture2D.new()
	wash_texture.gradient = gradient
	wash_texture.fill_from = Vector2(0.0, 0.0)
	wash_texture.fill_to = Vector2(0.0, 1.0)
	_wash = TextureRect.new()
	_wash.name = "Wash"
	_wash.texture = wash_texture
	_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wash.stretch_mode = TextureRect.STRETCH_SCALE
	_wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wash.visible = false
	_clip.add_child(_wash)
	_content = Node2D.new()
	_content.name = "Content"
	_clip.add_child(_content)
	_border = Control.new()
	_border.name = "Border"
	_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_border.draw.connect(_draw_border)
	add_child(_border)
	resized.connect(_place)


## Binds the panel to the skin rules (the catalogue, the equipped skins).
func setup(skins: Skins) -> void:
	_skins = skins
	_catalog = skins.catalog
	_balance = Balance.load_default()
	_preview_rows = _read_preview_rows()
	reduce_motion = CurrentView.system_reduce_motion()


## Shows the picture of `skin_id` (any card of any category); nothing for an
## unknown id.
func show_skin(skin_id: String) -> void:
	if _skins == null or not _catalog.has(skin_id):
		return
	_clear()
	_shown_id = skin_id
	var category: String = _catalog.category_of(skin_id)
	var row: Dictionary = _row_of(category)
	_kind = str(row.get("kind", ""))
	match _kind:
		KIND_LADDER:
			_build_ladder(skin_id)
		KIND_POOL:
			_build_pool(skin_id, row)
		KIND_EFFECT:
			_build_effect(skin_id, row)
	_wash.visible = _kind == KIND_LADDER
	_place()
	_clip.queue_redraw()
	if _kind == KIND_EFFECT:
		# The crabs rest a moment, then merge by themselves (with the cue).
		_schedule_merge(_hold_s(), true)


## Frees the picture (the screen closed): the pool's layers leave memory.
func release() -> void:
	_clear()


func shown_id() -> String:
	return _shown_id


func kind() -> String:
	return _kind


## The 11 creature views of the ladder, in size order (1 to 11).
func ladder_views() -> Array[PieceVisual]:
	return _ladder


## The creatures resting in the pool tableau and the effect preview (the
## three specials last in the pool tableau).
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


## The pool frame of the pool and effect previews (scaled and placed in the panel).
func frame() -> Node2D:
	return _frame


## Where the merge happens (the clownfish's spot) in the panel's own coordinates.
func merge_point() -> Vector2:
	if _frame == null or _result == null:
		return Vector2.ZERO
	return _frame.transform * _result.position


## The radius in px of the ladder creature of `creature_size` at the current panel size.
func ladder_radius(creature_size: int) -> float:
	return _ladder[creature_size - 1].radius_px if creature_size >= 1 and creature_size <= _ladder.size() else 0.0


## The enlarged creature of the grid (its size 1 to 11), or 0 when none is.
func enlarged_size() -> int:
	return _ladder.find(_enlarged) + 1 if _enlarged != null else 0


# --- Building ----------------------------------------------------------------------

func _clear() -> void:
	_kill_replay()
	for child: Node in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	_ladder.clear()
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


func _build_ladder(skin_id: String) -> void:
	var textures: CreatureTextures = CreatureTextures.for_set(skin_id, _catalog)
	for creature_size: int in range(1, _balance.max_size() + 1):
		var view: PieceVisual = PieceVisual.new()
		view.setup(creature_size, _balance, textures, 1.0)
		view.blink_enabled = false
		_content.add_child(view)
		_ladder.append(view)


func _build_pool(skin_id: String, row: Dictionary) -> void:
	_build_frame(skin_id)
	var textures: CreatureTextures = _skins.creature_textures()
	for piece: Variant in row.get("pieces", []):
		_add_piece(piece as Dictionary, textures)
	for special: Variant in row.get("specials", []):
		_add_special(special as Dictionary, textures)


func _build_effect(skin_id: String, row: Dictionary) -> void:
	var equipped_theme: String = _skins.equipped(SkinCatalog.CATEGORY_POOL_THEME)
	_build_frame(equipped_theme)
	var textures: CreatureTextures = _skins.creature_textures()
	for piece: Variant in row.get("pieces", []):
		var view: PieceVisual = _add_piece(piece as Dictionary, textures)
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


## The pool of the 1080 x 1920 frame: the scene of `theme_id` (the standard
## scene for Classic), Classic's glass frame over it, the limit line and the
## tide indicator.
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


func _add_piece(row: Dictionary, textures: CreatureTextures) -> PieceVisual:
	return _make_piece(row, textures)


func _add_special(row: Dictionary, textures: CreatureTextures) -> PieceVisual:
	return _make_piece(row, textures)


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
	if _kind == KIND_LADDER:
		_place_ladder()
	elif _kind == KIND_EFFECT and _frame != null and _result != null:
		_place_close_up()
	elif _frame != null:
		var k: float = size.x / UiTokens.SKIN_FRAME_SIZE.x
		_frame.scale = Vector2(k, k)
		_frame.position = Vector2(0.0, size.y - FRAME_BOTTOM * k)


## The close-up of 7.1: the frame drawn `_zoom` times the panel's width, the
## window it shows centred on the merge point and shifted only as far as it must
## to stay inside the drawn frame (x 0 to its width, y 0 to `FRAME_BOTTOM`).
func _place_close_up() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var k: float = size.x / UiTokens.SKIN_FRAME_SIZE.x * _zoom
	var half: Vector2 = size / (2.0 * k)
	var focus: Vector2 = _result.position
	var centre: Vector2 = Vector2(
		_clamp_centre(focus.x, half.x, UiTokens.SKIN_FRAME_SIZE.x),
		_clamp_centre(focus.y, half.y, FRAME_BOTTOM))
	_frame.scale = Vector2(k, k)
	_frame.position = size * 0.5 - centre * k


## `value` kept so that a window of half-size `half` around it stays in 0..`limit`
## (the middle when the window is larger than that).
func _clamp_centre(value: float, half: float, limit: float) -> float:
	if half * 2.0 >= limit:
		return limit * 0.5
	return clampf(value, half, limit - half)


## The 4-4-3 grid: equal cells (four columns, three rows, a cell never taller than
## wide), the block centred in the panel; each creature sits at the centre of its
## cell, the last row of three centred under the others. Every bubble has the same diameter: `GRID_DIAMETER_MAX`, or
## less when the cells are smaller (with room left for the enlarged creature).
func _place_ladder() -> void:
	if _ladder.is_empty() or size.x < 8.0 or size.y < 8.0:
		return
	var columns: int = 0
	for count: int in GRID_ROWS:
		columns = maxi(columns, count)
	var cell: Vector2 = Vector2(
		(size.x - GRID_PAD * 2.0) / float(columns),
		(size.y - GRID_PAD * 2.0) / float(GRID_ROWS.size()))
	# A tall panel keeps the rows together (no taller than wide cells), centred.
	cell.y = minf(cell.y, cell.x)
	var top: float = (size.y - cell.y * float(GRID_ROWS.size())) * 0.5
	var diameter: float = minf(GRID_DIAMETER_MAX, minf(cell.x, cell.y) / GRID_ENLARGE)
	var index: int = 0
	for row: int in range(GRID_ROWS.size()):
		var count: int = GRID_ROWS[row]
		var left: float = (size.x - cell.x * float(count)) * 0.5
		for column: int in range(count):
			if index >= _ladder.size():
				return
			var view: PieceVisual = _ladder[index]
			view.set_radius(diameter * 0.5)
			view.position = Vector2(left + cell.x * (float(column) + 0.5), top + cell.y * (float(row) + 0.5))
			index += 1


# --- Taps (the panel ignores everything but one tap) ------------------------------------

func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		tap_at(button.position)
		accept_event()


## A tap at `local_position` (the panel's own coordinates): the grid squashes and
## enlarges the creature under it (a second tap sets it back); the effect preview
## merges the two crabs.
func tap_at(local_position: Vector2) -> void:
	match _kind:
		KIND_LADDER:
			for index: int in range(_ladder.size() - 1, -1, -1):
				var view: PieceVisual = _ladder[index]
				if local_position.distance_to(view.position) <= view.radius_px * view.scale.x:
					view.play_squash()
					_toggle_enlarge(view)
					creature_tapped.emit(index + 1)
					return
		KIND_EFFECT:
			replay()


## Enlarges `view` (drawn above its neighbours) and sets the one enlarged before
## back; a second tap on the enlarged creature sets it back. Under Reduce Motion
## the size changes at once.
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
	if CurrentView.system_reduce_motion():
		view.scale = Vector2(target, target)
		return
	var tween: Tween = view.create_tween()
	view.set_meta(META_ENLARGE_TWEEN, tween)
	tween.tween_property(view, "scale", Vector2(target, target), GRID_ENLARGE_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A tap on the effect preview (7.1): the merge replays at once (a tap during a
## replay restarts it), with the `merge` cue; the automatic cycle goes on from it.
func replay() -> void:
	if _kind != KIND_EFFECT:
		return
	_merge(true)


## The replay period (`skin_preview_replay_reset_s`): one merge per period.
func replay_period_s() -> float:
	return maxf(_balance.get_float(str(_row_of(SkinCatalog.CATEGORY_MERGE_EFFECT).get(KEY_RESET, ""))), 0.0)


## The crabs merge into the clownfish with the selected effect. The crabs are back
## `REPLAY_HOLD_S` before the period ends and merge again when it does; under
## Reduce Motion they are back at the end of the period and wait for a tap.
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


## The resting time of the crabs before a merge: `REPLAY_HOLD_S`, at most half
## the period.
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


# --- Drawing -----------------------------------------------------------------------

func _draw_plate() -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = UiTokens.SKY if _kind != KIND_LADDER else UiTokens.OCEAN_CYAN
	style.set_corner_radius_all(UiTokens.SKIN_PREVIEW_RADIUS)
	_clip.draw_style_box(style, Rect2(Vector2.ZERO, _clip.size))


func _draw_border() -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	style.border_color = UiTokens.NAVY
	style.set_border_width_all(UiTokens.BORDER)
	style.set_corner_radius_all(UiTokens.SKIN_PREVIEW_RADIUS)
	_border.draw_style_box(style, Rect2(Vector2.ZERO, _border.size))
