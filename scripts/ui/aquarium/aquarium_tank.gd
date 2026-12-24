class_name AquariumTank
extends Control
## The tank of My Aquarium (phase2-design.md 2.3, 3, 4.2; m4-design.md 2.6, 11.1):
## the backdrop, the light, the residents of the Ocean Book, the front plants, the
## water decor, the trophies (smaller, on the back row) and the floor decor, one gold outline and the landing
## mark on the selected item, and the one-finger touch rules: touch-down on a placed
## item selects it, a drag moves it (drawn 60 px above the finger at 1.08 times and in
## front of every other item while held), a tap on empty water slides the selected
## item there in 0.2 s, a tap on a resident (nothing selected) squashes it and blows
## bubbles. It reads and writes the rules through `Aquarium`; it plays no sound (it
## emits what happened, the screen plays the cues).
##
## Layers back to front (2.3): Backdrop, Light, Residents, Front (the two plants),
## Items (decor and trophies in `draw_order()`, the landing mark just under the
## selected item, the held item on top), Effects, Frame. The tank clips everything
## to the rounded glass (radius 48). Only Items and the residents take touches; the
## touches are read as mouse events (a phone's first finger is emulated as the left
## button; a second finger is ignored by construction). While the tank is hidden it
## does not process: no swim, no blink, no light, no item animation.

## The selection changed to placement `index` (-1: nothing selected).
signal selection_changed(index: int)
## A drag ended on placement `index` at its new place (saved).
signal item_dropped(index: int)
## A tap on empty water slid the selected placement `index` (saved).
signal item_slid(index: int)
## A tap on a resident of this size (nothing was selected).
signal resident_tapped(size: int)

const FRAME: Texture2D = preload("res://assets/ui/art/phase2/tank_frame2.png")
const LIGHT: Texture2D = preload("res://assets/ui/art/phase2/tank_light.png")
const FRONT_LEFT: Texture2D = preload("res://assets/ui/art/phase2/tank_front_left.png")
const FRONT_RIGHT: Texture2D = preload("res://assets/ui/art/phase2/tank_front_right.png")
const MARK: Texture2D = preload("res://assets/ui/art/phase2/select_mark.png")
const OUTLINE_STEPS: int = 8
## Board on SOU-231: the outline is a flat gold silhouette about 7 px wide (a
## multiplying modulate kept the art's navy outline dark).
const OUTLINE_PX: float = 7.0
const GLOW_PULSE_S: float = 2.0
const BUBBLE_RISE_S: float = 2.4
const STREAM_BUBBLES: int = 4
const HIT_MIN_PX: float = 96.0
const SHADOW_DROP: float = 10.0
const SHADOW_ALPHA: float = 0.3

var aquarium: Aquarium = null
## Reduce Motion: no pop scale, residents still, no bobbing, a still stream, lamp and
## light, no mark pulse.
var reduce_motion: bool = false

var _balance: Balance = null
var _textures: CreatureTextures = null
var _backdrop: TankBackdrop = null
var _fading: TankBackdrop = null
var _light: TextureRect = null
var _residents: Control = null
var _front: Control = null
var _front_left: TextureRect = null
var _front_right: TextureRect = null
var _items: Control = null
var _fx: Control = null
var _frame: NinePatchRect = null
var _mark: TextureRect = null
var _outline_material: ShaderMaterial = null
var _item_nodes: Dictionary = {}
var _resident_nodes: Array[PieceVisual] = []
var _resident_sizes: Array[int] = []
## size -> the visible body of its base texture, relative to the texture's centre, in
## texture pixels (`MenuOceanLife.opaque_rect`).
var _bodies: Dictionary = {}
## size -> the row's low turn point in percent of the tank width.
var _row_low: Dictionary = {}
## size -> `Aquarium.resident_layout(size)`, read once per open.
var _layouts: Dictionary = {}
var _selected: int = -1
var _time: float = 0.0
## Touch state.
var _down: bool = false
var _down_pos: Vector2 = Vector2.ZERO
var _press_item: int = -1
var _grab_dx: float = 0.0
var _dragging: bool = false
var _drag_th: Vector2i = Vector2i.ZERO
var _fade_tween: Tween = null
var _shake_tween: Tween = null
var _mark_tween: Tween = null
var _light_drift: Tween = null
var _light_breath: Tween = null
var _light_base_x: float = 0.0
var _light_shift: float = 0.0


func _init() -> void:
	clip_contents = true
	# Every layer is clipped to the rounded glass this control draws (2.1): no
	# backdrop pixel shows outside the radius 48 corners.
	clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop = TankBackdrop.new()
	_backdrop.name = "Backdrop"
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)
	_light = TextureRect.new()
	_light.name = "Light"
	_light.texture = LIGHT
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_light.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_light.modulate.a = AquariumTokens.LIGHT_ALPHA_MAX
	add_child(_light)
	_residents = _layer("Residents")
	_front = _layer("Front")
	_front_left = _front_plant("FrontLeft", FRONT_LEFT)
	_front_right = _front_plant("FrontRight", FRONT_RIGHT)
	_items = _layer("Items")
	_mark = TextureRect.new()
	_mark.name = "LandingMark"
	_mark.texture = MARK
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mark.stretch_mode = TextureRect.STRETCH_SCALE
	_mark.modulate.a = AquariumTokens.MARK_ALPHA
	_mark.visible = false
	_items.add_child(_mark)
	_fx = _layer("Effects")
	_frame = NinePatchRect.new()
	_frame.name = "Frame"
	_frame.texture = FRAME
	_frame.patch_margin_left = int(AquariumTokens.FRAME_MARGINS.x)
	_frame.patch_margin_top = int(AquariumTokens.FRAME_MARGINS.y)
	_frame.patch_margin_right = int(AquariumTokens.FRAME_MARGINS.z)
	_frame.patch_margin_bottom = int(AquariumTokens.FRAME_MARGINS.w)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_frame)
	resized.connect(_on_resized)
	visibility_changed.connect(_on_visibility_changed)


func _layer(layer_name: String) -> Control:
	var layer: Control = Control.new()
	layer.name = layer_name
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	return layer


func _front_plant(node_name: String, texture: Texture2D) -> TextureRect:
	var plant: TextureRect = TextureRect.new()
	plant.name = node_name
	plant.texture = texture
	plant.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plant.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plant.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	plant.size = AquariumTokens.FRONT_BOX
	_front.add_child(plant)
	return plant


## The glass: the mask every layer is clipped to. Drawn again only on a resize.
func _draw() -> void:
	var glass: StyleBoxFlat = StyleBoxFlat.new()
	glass.bg_color = Color.WHITE
	glass.set_corner_radius_all(AquariumTokens.TANK_RADIUS)
	glass.anti_aliasing = true
	draw_style_box(glass, Rect2(Vector2.ZERO, size))


## The radius of the rounded glass the layers are clipped to.
func glass_radius() -> int:
	return AquariumTokens.TANK_RADIUS


## Binds the tank to the rules and builds everything it shows.
func setup(rules: Aquarium) -> void:
	aquarium = rules
	_balance = rules.balance
	# The residents swim in the equipped creature set (m6 7.4), read at each open.
	_textures = SkinTextures.equipped(rules.store)
	_time = 0.0
	_selected = -1
	_end_fade()
	_backdrop.set_art(aquarium.texture(aquarium.active_backdrop()))
	_measure_bodies()
	_place_static()
	refresh()
	_update_motion()


func _process(delta: float) -> void:
	if aquarium == null or not is_visible_in_tree():
		return
	if not reduce_motion:
		_time += delta
	_place_residents()


func _on_resized() -> void:
	queue_redraw()
	_place_static()
	if aquarium != null:
		refresh()


## Hidden: nothing processes (the swim, the blink, the item animations pause with the
## tank) and the light's tweens and the mark's pulse are killed. Shown: they run again.
func _on_visibility_changed() -> void:
	_update_motion()


## Reduce Motion on or off now: the items are built again (the stream and the lamp
## stand still) and the light stops or runs.
func set_reduce_motion(on: bool) -> void:
	reduce_motion = on
	if aquarium != null:
		refresh()
	_update_motion()


func _update_motion() -> void:
	var on: bool = is_visible_in_tree()
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	if on and not reduce_motion:
		_start_light()
	else:
		_stop_light()
	if not on:
		_stop_mark_pulse()


# --- Geometry -------------------------------------------------------------------------

## Scale from the 512 px canvas of a decor PNG to the tank's pixels (style sheet 22.2).
func canvas_scale() -> float:
	return size.x * UiTokens.AQUA_DECOR_SCALE / DecorArt.CANVAS


## The canvas scale of one item in the tank: a trophy is drawn smaller
## (`Aquarium.draw_scale`, SOU-267); its picture, shadow, outline, hit area and
## landing mark all use this.
func item_scale(item_id: String) -> float:
	return canvas_scale() * aquarium.draw_scale(item_id)


## Where the sand starts, from the top of the tank, in pixels.
func sand_top() -> float:
	return _backdrop.sand_top()


## The water's height: the tank above the sand band.
func water_height() -> float:
	return maxf(sand_top(), 1.0)


func to_pixels(th: Vector2) -> Vector2:
	return Vector2(th.x * size.x / 1000.0, th.y * size.y / 1000.0)


func to_thousandths(px: Vector2) -> Vector2:
	return Vector2(px.x * 1000.0 / maxf(size.x, 1.0), px.y * 1000.0 / maxf(size.y, 1.0))


## The legal place nearest to a wish, in thousandths: the rules' clamp, and a
## water item also stays above the sand as this tank draws it.
func clamp_th(item_id: String, wish: Vector2) -> Vector2i:
	var spot: Vector2i = aquarium.clamp_position(item_id, roundi(wish.x), roundi(wish.y))
	if aquarium.item_kind(item_id) == Aquarium.KIND_WATER:
		var half: int = roundi(aquarium.width_percent(item_id) * Aquarium.WATER_HALF_HEIGHT_PER_WIDTH)
		var limit: int = floori(sand_top() * 1000.0 / maxf(size.y, 1.0)) - half
		spot.y = mini(spot.y, maxi(limit, half))
	return spot


## The light at the top and the two front plants in the bottom corners (2.3).
func _place_static() -> void:
	var box: Vector2 = AquariumTokens.LIGHT_BOX * (size.x / AquariumTokens.CONTENT_WIDTH)
	_light.size = box
	_light_base_x = (size.x - box.x) * 0.5
	_light.position = Vector2(_light_base_x + _light_shift, 0.0)
	var inset: float = AquariumTokens.FRONT_INSET
	var plant: Vector2 = AquariumTokens.FRONT_BOX
	_front_left.size = plant
	_front_left.position = Vector2(inset, size.y - inset - plant.y)
	_front_right.size = plant
	_front_right.position = Vector2(size.x - inset - plant.x, size.y - inset - plant.y)


# --- Light (2.3 layer 2, part 6) -----------------------------------------------------------

## The light drifts +/- 16 px sideways over 7 s and its alpha moves 0.5 to 0.8 over
## 5 s: two looping tweens on one node, no redraw.
func _start_light() -> void:
	if is_light_moving():
		return
	_stop_light()
	var quarter: float = AquariumTokens.LIGHT_DRIFT_S * 0.25
	var px: float = AquariumTokens.LIGHT_DRIFT_PX
	_light_drift = create_tween().set_loops()
	_light_drift.tween_method(_set_light_shift, 0.0, px, quarter).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_light_drift.tween_method(_set_light_shift, px, -px, quarter * 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_light_drift.tween_method(_set_light_shift, -px, 0.0, quarter).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var half: float = AquariumTokens.LIGHT_ALPHA_S * 0.5
	_light_breath = create_tween().set_loops()
	_light_breath.tween_property(_light, "modulate:a", AquariumTokens.LIGHT_ALPHA_MIN, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_light_breath.tween_property(_light, "modulate:a", AquariumTokens.LIGHT_ALPHA_MAX, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _stop_light() -> void:
	for tween: Tween in [_light_drift, _light_breath]:
		if tween != null and tween.is_valid():
			tween.kill()
	_light_drift = null
	_light_breath = null
	_set_light_shift(0.0)
	_light.modulate.a = AquariumTokens.LIGHT_ALPHA_MAX


func _set_light_shift(shift: float) -> void:
	_light_shift = shift
	_light.position.x = _light_base_x + shift


## True while the light's tweens run.
func is_light_moving() -> bool:
	return _light_drift != null and _light_drift.is_valid()


## The looping tweens of the tank (the light's), for the hidden-screen checks.
func looping_tweens() -> Array[Tween]:
	var tweens: Array[Tween] = []
	for tween: Tween in [_light_drift, _light_breath]:
		if tween != null:
			tweens.append(tween)
	return tweens


# --- Backdrop -----------------------------------------------------------------------------

## Shows `item_id` as the backdrop; `animate` cross-fades over 0.3 s (2.6).
func set_backdrop(item_id: String, animate: bool = true) -> void:
	var texture: Texture2D = aquarium.texture(item_id)
	_end_fade()
	if not animate or not is_visible_in_tree():
		_backdrop.set_art(texture)
		return
	_fading = TankBackdrop.new()
	_fading.name = "BackdropFade"
	_fading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fading.set_art(texture)
	_fading.modulate.a = 0.0
	add_child(_fading)
	move_child(_fading, _backdrop.get_index() + 1)
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fading, "modulate:a", 1.0, UiTokens.AQUA_BACKDROP_FADE_S)
	_fade_tween.tween_callback(_finish_fade.bind(texture))


func _end_fade() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null
	if _fading != null:
		_fading.queue_free()
		_fading = null


func _finish_fade(texture: Texture2D) -> void:
	_backdrop.set_art(texture)
	if _fading != null:
		_fading.queue_free()
		_fading = null


func is_fading() -> bool:
	return _fade_tween != null and _fade_tween.is_valid()


func backdrop_texture() -> Texture2D:
	return _fading.texture() if _fading != null else _backdrop.texture()


func backdrop() -> TankBackdrop:
	return _backdrop


# --- Items ---------------------------------------------------------------------------------

## Rebuilds the residents and every placed item from the rules (after a purchase,
## a put-away, a resize). The selection stays on its placement index.
func refresh() -> void:
	_build_items()
	_build_residents()
	if _selected >= aquarium.placement_count():
		_selected = -1
	_apply_selection()


func _build_items() -> void:
	_item_nodes.clear()
	for child: Node in _items.get_children():
		if child == _mark:
			continue
		_items.remove_child(child)
		child.queue_free()
	var placements: Array[Dictionary] = aquarium.placements()
	for index: int in aquarium.draw_order():
		var node: Control = _build_item(placements[index])
		node.name = "Item%d" % index
		node.position = to_pixels(Vector2(float(placements[index]["x"]), float(placements[index]["y"])))
		_items.add_child(node)
		_item_nodes[index] = node


func _build_item(placement: Dictionary) -> Control:
	var item_id: String = String(placement["id"])
	var texture: Texture2D = aquarium.texture(item_id)
	var scale_now: float = item_scale(item_id)
	var origin: Vector2 = -_pivot(item_id) * scale_now
	var root: Control = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size = Vector2.ZERO
	var animation: String = aquarium.anim(item_id)
	var body: Texture2D = texture
	var path: String = aquarium.art_path(item_id)
	if animation == "bubbles" and not reduce_motion:
		var vent: Texture2D = _sibling(path, "_vent")
		if vent != null:
			body = vent
	# A soft shadow, then the gold outline (hidden until selected), the glow, the art.
	root.add_child(_picture("Shadow", texture, origin + Vector2(0.0, SHADOW_DROP), scale_now, Color(UiTokens.NAVY, SHADOW_ALPHA)))
	var outline: Control = Control.new()
	outline.name = "Outline"
	outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outline.visible = false
	for step: int in range(OUTLINE_STEPS):
		var angle: float = TAU * float(step) / float(OUTLINE_STEPS)
		var copy: TextureRect = _picture("O%d" % step, texture, origin + Vector2(cos(angle), sin(angle)) * OUTLINE_PX, scale_now, Color.WHITE)
		copy.material = outline_material()
		outline.add_child(copy)
	root.add_child(outline)
	if animation == "pulse":
		var glow: Texture2D = _sibling(path, "_glow")
		if glow != null:
			var glow_layer: TextureRect = _picture("Glow", glow, origin, scale_now, Color.WHITE)
			glow_layer.modulate.a = 0.75
			root.add_child(glow_layer)
			if not reduce_motion:
				var pulse: Tween = glow_layer.create_tween().set_loops()
				pulse.tween_property(glow_layer, "modulate:a", 1.0, GLOW_PULSE_S * 0.5).set_trans(Tween.TRANS_SINE)
				pulse.tween_property(glow_layer, "modulate:a", 0.45, GLOW_PULSE_S * 0.5).set_trans(Tween.TRANS_SINE)
	var art: TextureRect = _picture("Art", body, origin, scale_now, Color.WHITE)
	root.add_child(art)
	if animation == "bubbles" and not reduce_motion:
		_add_stream_bubbles(root, _sibling(path, "_bubble"), origin, scale_now)
	return root


## The outline copies' material: the item's picture as a flat gold shape (RGB set to
## gold, the picture's own alpha kept: the locked silhouette's shader with a gold
## tint), so the selected item glows gold on every backdrop. One for every copy.
func outline_material() -> ShaderMaterial:
	if _outline_material == null:
		var shader: Shader = Shader.new()
		shader.code = BookPicture.SILHOUETTE_CODE
		_outline_material = ShaderMaterial.new()
		_outline_material.shader = shader
		_outline_material.set_shader_parameter("tint", UiTokens.GOLD)
	return _outline_material


func _pivot(item_id: String) -> Vector2:
	return DecorArt.WATER_PIVOT if aquarium.item_kind(item_id) == Aquarium.KIND_WATER else DecorArt.FLOOR_BASE


## The picture next to `path` with `suffix` before the extension, null when it is not there.
func _sibling(path: String, suffix: String) -> Texture2D:
	if path.is_empty():
		return null
	var other: String = "%s/%s%s.png" % [path.get_base_dir(), path.get_file().get_basename(), suffix]
	return load(other) as Texture2D if ResourceLoader.exists(other) else null


func _picture(node_name: String, texture: Texture2D, at: Vector2, scale_now: float, colour: Color) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.name = node_name
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.position = at
	rect.size = Vector2.ONE * DecorArt.CANVAS * scale_now
	rect.modulate = colour
	return rect


## The Bubble stream's bubbles rise from the nozzle (canvas (256, 276)), copies of
## the 64 px bubble picture, staggered so there is always one on the way up.
func _add_stream_bubbles(root: Control, bubble: Texture2D, origin: Vector2, scale_now: float) -> void:
	if bubble == null:
		return
	var nozzle: Vector2 = origin + Vector2(256.0, 276.0) * scale_now
	var bubble_size: float = float(bubble.get_width()) * scale_now
	for index: int in range(STREAM_BUBBLES):
		var rect: TextureRect = TextureRect.new()
		rect.name = "Bubble%d" % index
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.texture = bubble
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		rect.size = Vector2.ONE * bubble_size
		rect.position = nozzle - Vector2(bubble_size * 0.5, bubble_size)
		rect.modulate.a = 0.0
		root.add_child(rect)
		var rise: float = 300.0 * scale_now * 2.2
		var tween: Tween = rect.create_tween().set_loops()
		tween.tween_interval(BUBBLE_RISE_S * float(index) / float(STREAM_BUBBLES))
		tween.tween_property(rect, "modulate:a", 0.9, 0.2)
		tween.parallel().tween_property(rect, "position:y", rect.position.y - rise, BUBBLE_RISE_S)
		tween.tween_property(rect, "modulate:a", 0.0, 0.3)
		tween.tween_callback(func() -> void: rect.position.y = nozzle.y - bubble_size)


## Puts the item nodes back in `draw_order()` (after a drop moved one to the front).
func _reorder() -> void:
	var at: int = 0
	for index: int in aquarium.draw_order():
		var node: Control = item_node(index)
		if node == null:
			continue
		_items.move_child(node, at)
		at += 1
	_items.move_child(_mark, 0)


# --- Residents (part 3) --------------------------------------------------------------------

## Reads the visible body of every size's base texture in the equipped set (the
## opaque rectangle, as Home uses it) and each row's turn points.
func _measure_bodies() -> void:
	_bodies.clear()
	for creature_size: int in range(1, aquarium.store.size_count() + 1):
		var base: Texture2D = _textures.get_layer(_balance.creature_id(creature_size), CreatureTextures.LAYER_BASE)
		if base == null:
			var side: float = CreatureTextures.BUBBLE_RADIUS * 2.0
			_bodies[creature_size] = Rect2(Vector2.ONE * -side * 0.5, Vector2.ONE * side)
			continue
		var used: Rect2 = MenuOceanLife.opaque_rect(base)
		_bodies[creature_size] = Rect2(used.position - base.get_size() * 0.5, used.size)
	_layouts.clear()
	for creature_size: int in _bodies.keys():
		_layouts[creature_size] = aquarium.resident_layout(creature_size)
	_row_low.clear()
	var widths: Dictionary = body_width_percents()
	for creature_size: int in _bodies.keys():
		_row_low[creature_size] = aquarium.row_turn_low(creature_size, widths)


## size -> the body's width in percent of the tank width. It does not depend on the
## tank's size: body px = texture px x radius / 200, radius = units x width / 100 x scale.
func body_width_percents() -> Dictionary:
	var widths: Dictionary = {}
	for creature_size: int in _bodies.keys():
		var body: Rect2 = _bodies[creature_size] as Rect2
		widths[creature_size] = body.size.x / CreatureTextures.BUBBLE_RADIUS * _balance.radius_units(creature_size) \
				* _layout_value(creature_size, "scale") * 100.0 / AquariumTokens.POOL_UNITS
	return widths


func _layout_value(creature_size: int, key: String) -> float:
	if not _layouts.has(creature_size):
		_layouts[creature_size] = aquarium.resident_layout(creature_size)
	return float((_layouts[creature_size] as Dictionary)[key])


func _build_residents() -> void:
	for node: PieceVisual in _resident_nodes:
		_residents.remove_child(node)
		node.queue_free()
	_resident_nodes.clear()
	_resident_sizes.clear()
	for creature_size: int in aquarium.residents():
		var visual: PieceVisual = PieceVisual.new()
		visual.setup(creature_size, _balance, _textures, resident_radius(creature_size))
		visual.blink_enabled = true
		# No bubble in the tank (part 3): only Base and the eyes are drawn.
		for layer: String in ["Squash/BubbleBack", "Squash/BubbleFront"]:
			(visual.get_node(layer) as CanvasItem).visible = false
		_residents.add_child(visual)
		_resident_nodes.append(visual)
		_resident_sizes.append(creature_size)
	_place_residents()


## A resident's radius (3.1): its pool radius at its group's scale, the pool being
## 100 units wide and the tank as wide as the pool.
func resident_radius(creature_size: int) -> float:
	return _balance.radius_units(creature_size) * size.x / AquariumTokens.POOL_UNITS * _layout_value(creature_size, "scale")


## The visible body's size in pixels at `radius` (the resident's radius by default).
func body_size(creature_size: int, radius: float = -1.0) -> Vector2:
	var used: float = radius if radius >= 0.0 else resident_radius(creature_size)
	var body: Rect2 = _bodies.get(creature_size, Rect2()) as Rect2
	return body.size * CreatureTextures.scale_for_radius(used)


## The low turn point of a size's row (percent of the tank width).
func row_low(creature_size: int) -> float:
	return float(_row_low.get(creature_size, 0.0))


func _place_residents() -> void:
	for index: int in range(_resident_nodes.size()):
		var creature_size: int = _resident_sizes[index]
		var visual: PieceVisual = _resident_nodes[index]
		var radius: float = resident_radius(creature_size)
		var state: Dictionary = aquarium.resident_state(creature_size, _time, row_low(creature_size), reduce_motion)
		var lane: float = _layout_value(creature_size, "lane")
		var centre: Vector2 = Vector2(float(state["x"]) / 100.0 * size.x, (lane + float(state["bob"])) * water_height())
		var body: Rect2 = _bodies.get(creature_size, Rect2()) as Rect2
		# The body's centre (not the texture's) is on the lane (3.1).
		visual.position = centre - body.get_center() * CreatureTextures.scale_for_radius(radius)
		var heading: float = float(state["direction"])
		var turn: float = float(state["turn"])
		var look: float = heading if turn >= Aquarium.TURN_S else lerpf(-heading, heading, turn / Aquarium.TURN_S)
		visual.set_eye_shift(look * radius * 0.14)


## The creature sizes drawn, largest (back) first.
func resident_sizes() -> Array[int]:
	return _resident_sizes.duplicate()


## The drawn creature of one size (tests), null when it is not in the tank.
func resident_node(creature_size: int) -> PieceVisual:
	var at: int = _resident_sizes.find(creature_size)
	return _resident_nodes[at] if at >= 0 else null


## The visible body of a drawn resident now, in tank pixels (bob included).
func resident_body_rect(creature_size: int) -> Rect2:
	var visual: PieceVisual = resident_node(creature_size)
	if visual == null:
		return Rect2()
	var scale_now: float = CreatureTextures.scale_for_radius(visual.radius_px)
	var body: Rect2 = _bodies.get(creature_size, Rect2()) as Rect2
	return Rect2(visual.position + body.position * scale_now, body.size * scale_now)


# --- Selection (4.2) --------------------------------------------------------------------------

func selected_index() -> int:
	return _selected


func select(index: int) -> void:
	var wanted: int = index if index >= 0 and index < aquarium.placement_count() else -1
	if wanted == _selected:
		return
	_selected = wanted
	_apply_selection()
	selection_changed.emit(_selected)


func deselect() -> void:
	select(-1)


## One outline (on the selected item) and the landing mark just under it.
func _apply_selection() -> void:
	for index: Variant in _item_nodes.keys():
		var node: Control = _item_nodes[index] as Control
		node.get_node("Outline").visible = int(index) == _selected
	var selected: Control = item_node(_selected)
	_mark.visible = selected != null
	if selected == null:
		_stop_mark_pulse()
		return
	_items.move_child(_mark, 0)
	_items.move_child(_mark, maxi(selected.get_index() - 1, 0))
	var rect: Rect2 = mark_rect_for(_selected, selected.position.x)
	_mark.size = rect.size
	_mark.position = rect.position
	_mark.pivot_offset = rect.size * 0.5


## The landing mark's rectangle for placement `index` with its centre at `x`: 1.4 x the
## item's width by 0.25 x that (at least 120 x 30), on the sand at a floor item's base
## point, or on the sand line (sand top + 12) under a water item.
func mark_rect_for(index: int, x: float) -> Rect2:
	var placement: Dictionary = aquarium.placement_at(index)
	if placement.is_empty():
		return Rect2()
	var item_id: String = String(placement["id"])
	var used: Rect2i = DecorArt.used_rect(aquarium.texture(item_id))
	var width: float = float(used.size.x) * item_scale(item_id) if used.size.x > 0 else aquarium.width_percent(item_id) * aquarium.draw_scale(item_id) * size.x / 100.0
	var mark: Vector2 = Vector2(maxf(width * AquariumTokens.MARK_WIDTH_FACTOR, AquariumTokens.MARK_MIN.x), 0.0)
	mark.y = maxf(mark.x * AquariumTokens.MARK_HEIGHT_FACTOR, AquariumTokens.MARK_MIN.y)
	var y: float = sand_top() + AquariumTokens.MARK_SAND_OFFSET
	if aquarium.item_kind(item_id) != Aquarium.KIND_WATER:
		y = to_pixels(Vector2(float(placement["x"]), float(placement["y"]))).y
	return Rect2(Vector2(x - mark.x * 0.5, y - mark.y * 0.5), mark)


func landing_mark() -> TextureRect:
	return _mark


func items_layer() -> Control:
	return _items


## The node of a placement (tests, the screen's animations).
func item_node(index: int) -> Control:
	return _item_nodes.get(index) as Control


func outline_visible(index: int) -> bool:
	var node: Control = item_node(index)
	return node != null and (node.get_node("Outline") as Control).visible


## The mark pulses 1.0 to 1.15 to 1.0 in 0.2 s on a drop (Reduce Motion: none).
func _pulse_mark() -> void:
	_stop_mark_pulse()
	if reduce_motion or not _mark.visible:
		return
	var half: float = AquariumTokens.MARK_PULSE_S * 0.5
	_mark_tween = _mark.create_tween()
	_mark_tween.tween_property(_mark, "scale", Vector2.ONE * AquariumTokens.MARK_PULSE_PEAK, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_mark_tween.tween_property(_mark, "scale", Vector2.ONE, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func _stop_mark_pulse() -> void:
	if _mark_tween != null and _mark_tween.is_valid():
		_mark_tween.kill()
	_mark_tween = null
	_mark.scale = Vector2.ONE


func is_mark_pulsing() -> bool:
	return _mark_tween != null and _mark_tween.is_valid()


# --- Effects the screen asks for -------------------------------------------------------------

## The pop-in of a placed or bought item: 0 to 1.15 to 1 over 0.25 s with 6 bubbles
## (11.1). Reduce Motion: a plain fade.
func pop(index: int) -> void:
	var node: Control = item_node(index)
	if node == null:
		return
	var at: Vector2 = node.position + Vector2(0.0, -canvas_scale() * 120.0)
	if reduce_motion:
		node.modulate.a = 0.0
		node.create_tween().tween_property(node, "modulate:a", 1.0, UiTokens.AQUA_POP_S)
	else:
		node.scale = Vector2.ZERO
		var tween: Tween = node.create_tween()
		tween.tween_property(node, "scale", Vector2.ONE * UiTokens.AQUA_POP_PEAK, UiTokens.AQUA_POP_S * 0.6).set_trans(Tween.TRANS_SINE)
		tween.tween_property(node, "scale", Vector2.ONE, UiTokens.AQUA_POP_S * 0.4)
	BubbleBurst.spawn(_fx, at, UiTokens.AQUA_BUBBLES_PLACE)


## The squash at a new place (`land_squash`, 0.15 s).
func squash(index: int) -> void:
	var node: Control = item_node(index)
	if node == null:
		return
	var squash_scale: PackedFloat64Array = _balance.get_float_array("land_squash")
	var total: float = _balance.get_float("land_squash_time")
	node.scale = Vector2.ONE
	if squash_scale.size() < 2:
		return
	var tween: Tween = node.create_tween()
	tween.tween_property(node, "scale", Vector2(squash_scale[0], squash_scale[1]), total * 0.5)
	tween.tween_property(node, "scale", Vector2.ONE, total * 0.5)


## Puts the selected item away: the rules take it out at once, the picture shrinks
## over 0.15 s with a small bubble ring. Returns true when something was put away.
func put_away_selected() -> bool:
	var index: int = _selected
	var node: Control = item_node(index)
	if node == null or not aquarium.put_away(index):
		return false
	_selected = -1
	_item_nodes.erase(index)
	_items.remove_child(node)
	_fx.add_child(node)
	node.get_node("Outline").visible = false
	var tween: Tween = node.create_tween()
	if reduce_motion:
		tween.tween_property(node, "modulate:a", 0.0, UiTokens.AQUA_PUT_AWAY_S)
	else:
		tween.tween_property(node, "scale", Vector2.ZERO, UiTokens.AQUA_PUT_AWAY_S)
	tween.tween_callback(node.queue_free)
	BubbleBurst.spawn(_fx, node.position + Vector2(0.0, -canvas_scale() * 80.0), 6, true)
	refresh()
	selection_changed.emit(-1)
	return true


## A refused buy because the tank is full: the whole tank shakes 0.15 s (2.6).
func shake() -> void:
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_shake_tween = create_tween()
	_shake_tween.tween_method(_set_shake, 0.0, 1.0, UiTokens.SHOP_SHAKE_S)
	_shake_tween.tween_callback(_set_shake.bind(1.0))


func is_shaking() -> bool:
	return _shake_tween != null and _shake_tween.is_valid()


## One left-right-back swing over `progress` 0 to 1; 1 is at rest.
func _set_shake(progress: float) -> void:
	var offset: float = sin(progress * TAU) * UiTokens.SHOP_SHAKE_PX * (1.0 - progress)
	for layer: Control in [_residents, _front, _items, _fx]:
		layer.position.x = offset


# --- Touch ---------------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if aquarium == null:
		return
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		if button.button_index != MOUSE_BUTTON_LEFT:
			return
		if button.pressed:
			touch_down(button.position)
		else:
			touch_up(button.position)
		accept_event()
	elif event is InputEventMouseMotion and _down:
		touch_move((event as InputEventMouseMotion).position)
		accept_event()


## The placement drawn in front at `point` (tank pixels), -1 for empty water. A
## hit box is the picture's opaque area, at least 96 px a side. The front plants,
## the light and the frame are never hit: they ignore touches (2.3).
func item_at(point: Vector2) -> int:
	var order: Array[int] = aquarium.draw_order()
	order.reverse()
	for index: int in order:
		if _item_rect(index).has_point(point):
			return index
	return -1


func _item_rect(index: int) -> Rect2:
	var rect: Rect2 = picture_rect(index)
	if rect.size == Vector2.ZERO:
		return Rect2()
	var grow: Vector2 = Vector2(maxf(HIT_MIN_PX - rect.size.x, 0.0), maxf(HIT_MIN_PX - rect.size.y, 0.0)) * 0.5
	return rect.grow_individual(grow.x, grow.y, grow.x, grow.y)


## The opaque area of placement `index`'s picture as drawn now, in tank pixels
## (at its item scale); empty when it is not drawn.
func picture_rect(index: int) -> Rect2:
	var node: Control = item_node(index)
	var placement: Dictionary = aquarium.placement_at(index)
	if node == null or placement.is_empty():
		return Rect2()
	var item_id: String = String(placement["id"])
	var used: Rect2i = DecorArt.used_rect(aquarium.texture(item_id))
	var scale_now: float = item_scale(item_id)
	var top_left: Vector2 = node.position + (Vector2(used.position) - _pivot(item_id)) * scale_now
	return Rect2(top_left, Vector2(used.size) * scale_now)


## The resident under `point`: its hit circle is centred on the body and as large as
## the body's larger half side, at least 48 px (3.4). Smaller sizes are in front.
func _resident_at(point: Vector2) -> int:
	for index: int in range(_resident_nodes.size() - 1, -1, -1):
		var creature_size: int = _resident_sizes[index]
		var body: Rect2 = resident_body_rect(creature_size)
		var reach: float = maxf(maxf(body.size.x, body.size.y) * 0.5, AquariumTokens.RESIDENT_HIT_MIN)
		if body.get_center().distance_to(point) <= reach:
			return creature_size
	return 0


func touch_down(point: Vector2) -> void:
	if _down:
		return
	_down = true
	_down_pos = point
	_dragging = false
	_press_item = item_at(point)
	if _press_item >= 0:
		select(_press_item)
		var node: Control = item_node(_press_item)
		_grab_dx = node.position.x - point.x


func touch_move(point: Vector2) -> void:
	if not _down or _press_item < 0:
		return
	var held: Control = item_node(_press_item)
	if held == null:
		return
	if not _dragging:
		if point.distance_to(_down_pos) < UiTokens.AQUA_DRAG_START_PX:
			return
		_dragging = true
		held.scale = Vector2.ONE * UiTokens.AQUA_DRAG_SCALE
		# Held: in front of every other item, its shadow drops to 24 px at 0.5 (4.2).
		_items.move_child(held, -1)
		_set_shadow(held, AquariumTokens.HELD_SHADOW_DROP, AquariumTokens.HELD_SHADOW_ALPHA)
	var placement: Dictionary = aquarium.placement_at(_press_item)
	var item_id: String = String(placement["id"])
	_drag_th = clamp_th(item_id, to_thousandths(Vector2(point.x + _grab_dx, point.y - UiTokens.AQUA_DRAG_LIFT)))
	var spot: Vector2 = to_pixels(Vector2(_drag_th))
	# A floor item stays on the sand; only its picture rides above the finger.
	var lift: float = UiTokens.AQUA_DRAG_LIFT if aquarium.item_kind(item_id) != Aquarium.KIND_WATER else 0.0
	held.position = Vector2(spot.x, spot.y - lift)
	# The mark follows the x it will keep.
	_mark.position.x = spot.x - _mark.size.x * 0.5


func touch_up(point: Vector2) -> void:
	if not _down:
		return
	_down = false
	var index: int = _press_item
	_press_item = -1
	if _dragging:
		_dragging = false
		var node: Control = item_node(index)
		var placement: Dictionary = aquarium.placement_at(index)
		if node != null and not placement.is_empty():
			aquarium.move(index, _drag_th.x, _drag_th.y)
			var saved: Dictionary = aquarium.placement_at(index)
			node.position = to_pixels(Vector2(float(saved["x"]), float(saved["y"])))
			_set_shadow(node, SHADOW_DROP, SHADOW_ALPHA)
			_reorder()
			_apply_selection()
			squash(index)
			_pulse_mark()
			item_dropped.emit(index)
		return
	if index >= 0:
		return
	# A tap on empty water.
	if _selected >= 0:
		slide_selected_to(point)
		return
	var creature_size: int = _resident_at(point)
	if creature_size > 0:
		_tap_resident(creature_size)


func _set_shadow(node: Control, drop: float, alpha: float) -> void:
	var shadow: TextureRect = node.get_node_or_null("Shadow") as TextureRect
	var art: TextureRect = node.get_node_or_null("Art") as TextureRect
	if shadow == null or art == null:
		return
	shadow.position = art.position + Vector2(0.0, drop)
	shadow.modulate.a = alpha


## Slides the selected item to a tapped spot over 0.2 s (2.6), the mark with it;
## saved at once.
func slide_selected_to(point: Vector2) -> void:
	var index: int = _selected
	var node: Control = item_node(index)
	var placement: Dictionary = aquarium.placement_at(index)
	if node == null or placement.is_empty():
		return
	var item_id: String = String(placement["id"])
	var target: Vector2i = clamp_th(item_id, to_thousandths(point))
	aquarium.move(index, target.x, target.y)
	var saved: Dictionary = aquarium.placement_at(index)
	var end: Vector2 = to_pixels(Vector2(float(saved["x"]), float(saved["y"])))
	var mark_end: Rect2 = mark_rect_for(index, end.x)
	var tween: Tween = node.create_tween().set_parallel(true)
	tween.tween_property(node, "position", end, UiTokens.AQUA_SLIDE_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_mark, "position", mark_end.position, UiTokens.AQUA_SLIDE_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	item_slid.emit(index)


func _tap_resident(creature_size: int) -> void:
	var visual: PieceVisual = resident_node(creature_size)
	if visual != null:
		visual.play_squash()
		var body: Rect2 = resident_body_rect(creature_size)
		BubbleBurst.spawn(_fx, Vector2(body.get_center().x, body.position.y), UiTokens.AQUA_BUBBLES_TAP)
	resident_tapped.emit(creature_size)


func is_dragging() -> bool:
	return _dragging


# --- Read-outs for the layer checks ------------------------------------------------------------

## The tank's layers back to front (2.3), by name.
func layer_names() -> Array[String]:
	var names: Array[String] = []
	for child: Node in get_children():
		names.append(String(child.name))
	return names


func light() -> TextureRect:
	return _light


func front_plants() -> Array[TextureRect]:
	return [_front_left, _front_right]


func frame() -> NinePatchRect:
	return _frame
