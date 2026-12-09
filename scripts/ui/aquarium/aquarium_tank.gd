class_name AquariumTank
extends Control
## The tank of My Aquarium (m4-design.md 2.2, 2.3, 2.6, 4.2, 11.1): the backdrop,
## the residents of the Ocean Book, the water decor, the floor decor and the
## trophies, a gold outline on the selected item, and the one-finger touch rules:
## touch-down on a placed item selects it, a drag moves it (drawn 60 px above the
## finger at 1.08 times while held), a tap on empty water slides the selected item
## there in 0.2 s, a tap on a resident (nothing selected) squashes it and blows
## bubbles. It reads and writes the rules through `Aquarium`; it plays no sound
## (it emits what happened, the screen plays the cues).
##
## Layers back to front: backdrop, residents, decor (water, floor, trophies),
## effects, frame. Touches are read as mouse events (a phone's first finger is
## emulated as the left button; a second finger is ignored by construction).

## The selection changed to placement `index` (-1: nothing selected).
signal selection_changed(index: int)
## A drag ended on placement `index` at its new place (saved).
signal item_dropped(index: int)
## A tap on empty water slid the selected placement `index` (saved).
signal item_slid(index: int)
## A tap on a resident of this size (nothing was selected).
signal resident_tapped(size: int)

const FRAME: Texture2D = preload("res://assets/aquarium/frame/tank_frame.png")
const OUTLINE_STEPS: int = 8
const OUTLINE_PX: float = 6.0
const GLOW_PULSE_S: float = 2.0
const BUBBLE_RISE_S: float = 2.4
const STREAM_BUBBLES: int = 4
const HIT_MIN_PX: float = 96.0

var aquarium: Aquarium = null
## Reduce Motion: no pop scale, residents still, no bobbing, a still stream and lamp.
var reduce_motion: bool = false

var _balance: Balance = null
var _textures: CreatureTextures = null
var _backdrop: TankBackdrop = null
var _fading: TankBackdrop = null
var _residents: Control = null
var _items: Control = null
var _fx: Control = null
var _frame: NinePatchRect = null
var _item_nodes: Dictionary = {}
var _resident_nodes: Array[PieceVisual] = []
var _resident_sizes: Array[int] = []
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


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop = TankBackdrop.new()
	_backdrop.name = "Backdrop"
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)
	_residents = _layer("Residents")
	_items = _layer("Items")
	_fx = _layer("Effects")
	_frame = NinePatchRect.new()
	_frame.name = "Frame"
	_frame.texture = FRAME
	_frame.patch_margin_left = 64
	_frame.patch_margin_top = 64
	_frame.patch_margin_right = 64
	_frame.patch_margin_bottom = 64
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_frame)
	resized.connect(_on_resized)


func _layer(layer_name: String) -> Control:
	var layer: Control = Control.new()
	layer.name = layer_name
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	return layer


## Binds the tank to the rules and builds everything it shows.
func setup(rules: Aquarium) -> void:
	aquarium = rules
	_balance = rules.balance
	# The residents swim in the equipped creature set (m6 7.4), read at each open.
	_textures = SkinTextures.equipped(rules.store)
	_time = 0.0
	_selected = -1
	_backdrop.set_art(aquarium.texture(aquarium.active_backdrop()))
	refresh()


func _process(delta: float) -> void:
	if aquarium == null or not is_visible_in_tree():
		return
	if not reduce_motion:
		_time += delta
	_place_residents()


func _on_resized() -> void:
	if aquarium != null:
		refresh()


# --- Geometry -------------------------------------------------------------------------

## Scale from the 512 px canvas of a decor PNG to the tank's pixels (style sheet 22.2).
func canvas_scale() -> float:
	return size.x * UiTokens.AQUA_DECOR_SCALE / DecorArt.CANVAS


## Where the sand starts, from the top of the tank, in pixels.
func sand_top() -> float:
	return _backdrop.sand_top()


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


# --- Backdrop -----------------------------------------------------------------------------

## Shows `item_id` as the backdrop; `animate` cross-fades over 0.3 s (2.6).
func set_backdrop(item_id: String, animate: bool = true) -> void:
	var texture: Texture2D = aquarium.texture(item_id)
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	if _fading != null:
		_fading.queue_free()
		_fading = null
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


func _finish_fade(texture: Texture2D) -> void:
	_backdrop.set_art(texture)
	if _fading != null:
		_fading.queue_free()
		_fading = null


func is_fading() -> bool:
	return _fade_tween != null and _fade_tween.is_valid()


func backdrop_texture() -> Texture2D:
	return _fading.texture() if _fading != null else _backdrop.texture()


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
	var scale_now: float = canvas_scale()
	var pivot: Vector2 = DecorArt.WATER_PIVOT if aquarium.item_kind(item_id) == Aquarium.KIND_WATER else DecorArt.FLOOR_BASE
	var origin: Vector2 = -pivot * scale_now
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
	root.add_child(_picture("Shadow", texture, origin + Vector2(0.0, 10.0), scale_now, Color(UiTokens.NAVY, 0.3)))
	var outline: Control = Control.new()
	outline.name = "Outline"
	outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outline.visible = false
	for step: int in range(OUTLINE_STEPS):
		var angle: float = TAU * float(step) / float(OUTLINE_STEPS)
		outline.add_child(_picture("O%d" % step, texture, origin + Vector2(cos(angle), sin(angle)) * OUTLINE_PX, scale_now, UiTokens.GOLD))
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


# --- Residents -----------------------------------------------------------------------------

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
		_residents.add_child(visual)
		_resident_nodes.append(visual)
		_resident_sizes.append(creature_size)
	_place_residents()


## A resident's radius: its pool radius at `aquarium_resident_scale`, the pool
## being 100 units wide and the tank as wide as the pool (2.3).
func resident_radius(creature_size: int) -> float:
	return _balance.radius_units(creature_size) * size.x / 100.0 * _balance.get_float("aquarium_resident_scale")


func _water_height() -> float:
	return maxf(sand_top(), 1.0)


func _place_residents() -> void:
	for index: int in range(_resident_nodes.size()):
		var creature_size: int = _resident_sizes[index]
		var visual: PieceVisual = _resident_nodes[index]
		var radius: float = resident_radius(creature_size)
		var half_percent: float = radius / maxf(size.x, 1.0) * 100.0
		var state: Dictionary = aquarium.resident_state(creature_size, _time, half_percent, reduce_motion)
		var lane: float = float(aquarium.resident_layout(creature_size)["lane"])
		visual.position = Vector2(float(state["x"]) / 100.0 * size.x, (lane + float(state["bob"])) * _water_height())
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


# --- Selection ------------------------------------------------------------------------------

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


func _apply_selection() -> void:
	for index: Variant in _item_nodes.keys():
		var node: Control = _item_nodes[index] as Control
		node.get_node("Outline").visible = int(index) == _selected


## The node of a placement (tests, the screen's animations).
func item_node(index: int) -> Control:
	return _item_nodes.get(index) as Control


func outline_visible(index: int) -> bool:
	var node: Control = item_node(index)
	return node != null and (node.get_node("Outline") as Control).visible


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
	if squash_scale.size() < 2:
		return
	node.scale = Vector2.ONE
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
	for layer: Control in [_residents, _items, _fx]:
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
## hit box is the picture's opaque area, at least 96 px a side.
func item_at(point: Vector2) -> int:
	var order: Array[int] = aquarium.draw_order()
	order.reverse()
	for index: int in order:
		if _item_rect(index).has_point(point):
			return index
	return -1


func _item_rect(index: int) -> Rect2:
	var node: Control = item_node(index)
	var placement: Dictionary = aquarium.placement_at(index)
	if node == null or placement.is_empty():
		return Rect2()
	var item_id: String = String(placement["id"])
	var used: Rect2i = DecorArt.used_rect(aquarium.texture(item_id))
	var pivot: Vector2 = DecorArt.WATER_PIVOT if aquarium.item_kind(item_id) == Aquarium.KIND_WATER else DecorArt.FLOOR_BASE
	var scale_now: float = canvas_scale()
	var top_left: Vector2 = node.position + (Vector2(used.position) - pivot) * scale_now
	var rect: Rect2 = Rect2(top_left, Vector2(used.size) * scale_now)
	var grow: Vector2 = Vector2(maxf(HIT_MIN_PX - rect.size.x, 0.0), maxf(HIT_MIN_PX - rect.size.y, 0.0)) * 0.5
	return rect.grow_individual(grow.x, grow.y, grow.x, grow.y)


func _resident_at(point: Vector2) -> int:
	for index: int in range(_resident_nodes.size() - 1, -1, -1):
		var radius: float = resident_radius(_resident_sizes[index])
		if _resident_nodes[index].position.distance_to(point) <= maxf(radius, HIT_MIN_PX * 0.5):
			return _resident_sizes[index]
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
	if not _dragging:
		if point.distance_to(_down_pos) < UiTokens.AQUA_DRAG_START_PX:
			return
		_dragging = true
		var held: Control = item_node(_press_item)
		held.scale = Vector2.ONE * UiTokens.AQUA_DRAG_SCALE
	var placement: Dictionary = aquarium.placement_at(_press_item)
	var item_id: String = String(placement["id"])
	_drag_th = clamp_th(item_id, to_thousandths(Vector2(point.x + _grab_dx, point.y - UiTokens.AQUA_DRAG_LIFT)))
	var spot: Vector2 = to_pixels(Vector2(_drag_th))
	# A floor item stays on the sand; only its picture rides above the finger.
	var lift: float = UiTokens.AQUA_DRAG_LIFT if aquarium.item_kind(item_id) != Aquarium.KIND_WATER else 0.0
	item_node(_press_item).position = Vector2(spot.x, spot.y - lift)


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
			squash(index)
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


## Slides the selected item to a tapped spot over 0.2 s (2.6); saved at once.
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
	var tween: Tween = node.create_tween()
	tween.tween_property(node, "position", end, UiTokens.AQUA_SLIDE_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	item_slid.emit(index)


func _tap_resident(creature_size: int) -> void:
	var visual: PieceVisual = resident_node(creature_size)
	if visual != null:
		visual.play_squash()
		BubbleBurst.spawn(_fx, visual.position + Vector2(0.0, -visual.radius_px), UiTokens.AQUA_BUBBLES_TAP)
	resident_tapped.emit(creature_size)


func is_dragging() -> bool:
	return _dragging
