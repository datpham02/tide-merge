class_name SkinPreview
extends Control
## The preview panel of the Skins screen (m6-design.md 3.3, 7.1): a rounded glass
## panel that shows the **selected** card, never the equipped one. It is not
## physics: no engine run and no random number. It draws a fixed picture from
## the position lists of `data/skins.json` (`preview`, the coordinates of
## `art_src/mockups/game-screen.svg`), so it is the same on every device.
##
## - **Creature set:** the size ladder, all 11 creatures of the set at their true
##   relative sizes on two rows (sizes 1 to 7 above, 8 to 11 below), scaled so
##   the wider row fits the panel, bubbles touching. A tap on a creature squashes
##   it (`land_squash`).
## - **Pool theme:** the pool with the theme's scene (its water, far, mid,
##   swimmers, rays, sand, caustics and near plants) under Classic's glass frame,
##   the limit line and the tide indicator, seven resting pieces in the equipped
##   set and one Buoy, one Pearl and one Jellyfish.
## - **Merge effect:** the same pool (the equipped theme) with two resting crabs;
##   a tap anywhere merges them into a clownfish with the selected effect and
##   they come back after `skin_preview_replay_reset_s`. Under Reduce Motion the
##   Classic fade of E6 plays.
##
## The picture holds no rule and changes nothing: a tap on it never buys or
## equips.

## A creature of the ladder was tapped (its size 1 to 11).
signal creature_tapped(creature_size: int)
## The two crabs merged (the effect preview played once).
signal merged

const POOL_BACKGROUND_SCENE: String = "res://scenes/game/pool_background.tscn"
const KIND_LADDER: String = "ladder"
const KIND_POOL: String = "pool_tableau"
const KIND_EFFECT: String = "effect_replay"
const KEY_PREVIEW: String = "preview"
const KEY_RESET: String = "reset_key"
## The ladder: air round the picture, and between the two rows (base px).
const LADDER_PAD: float = 36.0
const LADDER_ROW_GAP: float = 28.0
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
var _preview_rows: Dictionary = {}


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


func is_replaying() -> bool:
	return _replay != null and _replay.is_valid()


## The radius in px of the ladder creature of `creature_size` at the current panel size.
func ladder_radius(creature_size: int) -> float:
	return _ladder[creature_size - 1].radius_px if creature_size >= 1 and creature_size <= _ladder.size() else 0.0


# --- Building ----------------------------------------------------------------------

func _clear() -> void:
	_kill_replay()
	for child: Node in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	_ladder.clear()
	_pieces.clear()
	_crabs.clear()
	_result = null
	_frame = null
	_background = null
	_effects = null
	_merged = false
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
	_effects.reduce_motion = CurrentView.system_reduce_motion()
	_frame.add_child(_effects)
	_effects.setup(_balance, PoolLayout.new(_balance, UiTokens.SKIN_FRAME_SIZE))
	_effects.set_merge_effect(skin_id, _catalog)
	var result_row: Dictionary = row.get("result", {}) as Dictionary
	_result = _make_piece(result_row, textures)
	_result.visible = false
	_pieces.erase(_result)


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
	elif _frame != null:
		var k: float = size.x / UiTokens.SKIN_FRAME_SIZE.x
		_frame.scale = Vector2(k, k)
		_frame.position = Vector2(0.0, size.y - FRAME_BOTTOM * k)


## Two rows on a shared base line each, the wider row (sizes 8 to 11) filling the
## panel's width with the bubbles touching; one scale for both rows.
func _place_ladder() -> void:
	if _ladder.is_empty() or size.x < 8.0 or size.y < 8.0:
		return
	var rows: Array = (_row_of(SkinCatalog.CATEGORY_CREATURE_SET)).get("rows", [])
	if rows.size() < 2:
		return
	var row_a: Array = rows[0]
	var row_b: Array = rows[1]
	var widest: float = 0.0
	for line: Array in rows:
		var sum: float = 0.0
		for creature_size: Variant in line:
			sum += _balance.radius_units(int(creature_size)) * 2.0
		widest = maxf(widest, sum)
	var tallest_a: float = _tallest(row_a)
	var tallest_b: float = _tallest(row_b)
	var by_width: float = (size.x - LADDER_PAD * 2.0) / widest
	var by_height: float = (size.y - LADDER_PAD * 2.0 - LADDER_ROW_GAP) / (tallest_a + tallest_b)
	var scale_px: float = minf(by_width, by_height)
	var total: float = (tallest_a + tallest_b) * scale_px + LADDER_ROW_GAP
	var top: float = (size.y - total) * 0.5
	_place_row(row_a, scale_px, top + tallest_a * scale_px)
	_place_row(row_b, scale_px, top + tallest_a * scale_px + LADDER_ROW_GAP + tallest_b * scale_px)


## The tallest diameter (units) of a row.
func _tallest(line: Array) -> float:
	var tallest: float = 0.0
	for creature_size: Variant in line:
		tallest = maxf(tallest, _balance.radius_units(int(creature_size)) * 2.0)
	return tallest


func _place_row(line: Array, scale_px: float, base_y: float) -> void:
	var width: float = 0.0
	for creature_size: Variant in line:
		width += _balance.radius_units(int(creature_size)) * 2.0 * scale_px
	var cursor: float = (size.x - width) * 0.5
	for creature_size: Variant in line:
		var radius: float = _balance.radius_units(int(creature_size)) * scale_px
		var view: PieceVisual = _ladder[int(creature_size) - 1]
		view.set_radius(radius)
		view.position = Vector2(cursor + radius, base_y - radius)
		cursor += radius * 2.0


# --- Taps (the panel ignores everything but one tap) ------------------------------------

func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		tap_at(button.position)
		accept_event()


## A tap at `local_position` (the panel's own coordinates): the ladder squashes
## the creature under it; the effect preview merges the two crabs.
func tap_at(local_position: Vector2) -> void:
	match _kind:
		KIND_LADDER:
			for index: int in range(_ladder.size() - 1, -1, -1):
				var view: PieceVisual = _ladder[index]
				if local_position.distance_to(view.position) <= view.radius_px:
					view.play_squash()
					creature_tapped.emit(index + 1)
					return
		KIND_EFFECT:
			_merge()


## The two crabs merge into the clownfish with the selected effect (once); they are
## back `skin_preview_replay_reset_s` later. A second tap while it plays does nothing.
func _merge() -> void:
	if _merged or _result == null or _crabs.size() < 2:
		return
	_merged = true
	for crab: PieceVisual in _crabs:
		crab.visible = false
	_result.visible = true
	_result.play_pop()
	_effects.merge_splash(_result.position, _result.radius_px)
	merged.emit()
	var reset_s: float = _balance.get_float(str(_row_of(SkinCatalog.CATEGORY_MERGE_EFFECT).get(KEY_RESET, "")))
	_replay = create_tween()
	_replay.tween_interval(maxf(reset_s, 0.0))
	_replay.tween_callback(_reset_merge)


func _reset_merge() -> void:
	_merged = false
	_replay = null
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
