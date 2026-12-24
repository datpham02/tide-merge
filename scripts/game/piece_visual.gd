class_name PieceVisual
extends Node2D
## The drawn creature: the four texture layers in the style-sheet order
## (bubble_back, base, bubble_front, eyes), scaled so the bubble's outer edge
## equals the piece radius. Owns the feel tweens (section 11): landing
## squash, merge pop, sink, bubble wobble, blink, the tilt eye shift, the tap
## drop slide and the drop timer warning shake.
## Used by the piece in the pool and by the HUD's Next preview.

## Placeholder colours (style sheet section 7) used only while a creature's
## PNG layers are missing; the real art replaces them.
const PLACEHOLDER_COLOURS: Dictionary = {
	"plankton": Color("#9BE564"), "shrimp": Color("#FF8A73"), "crab": Color("#F0533A"),
	"clownfish": Color("#FF9F1C"), "puffer": Color("#FFD23F"), "turtle": Color("#4CBB6C"),
	"octopus": Color("#9B5DE5"), "dolphin": Color("#86C5F0"), "shark": Color("#8E9AAF"),
	"whale": Color("#6577D8"), "blue_whale": Color("#1E88E5"),
	"buoy": Color("#EC3B4C"), "pearl": Color("#F4DDEC"), "jellyfish": Color("#F38BC8"),
}
const OUTLINE_COLOUR: Color = Color("#2B2D42")

var size: int = 0
## The `SpecialPieces` code of a special piece's picture (NONE for a creature).
var special: int = SpecialPieces.NONE
var creature_id: String = ""
var radius_px: float = 0.0
var blink_enabled: bool = true

var _balance: Balance
var _squash: Node2D
var _bubble_back: Sprite2D
var _base: Sprite2D
var _bubble_front: Sprite2D
var _eyes_open: Sprite2D
var _eyes_closed: Sprite2D
var _eyes: Node2D
var _has_textures: bool = false
var _blink_timer: float = 0.0
var _blink_closed_for: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _pop_tween: Tween = null
var _snap_tween: Tween = null


func setup(piece_size: int, balance: Balance, textures: CreatureTextures, piece_radius_px: float) -> void:
	size = piece_size
	_balance = balance
	creature_id = balance.creature_id(piece_size)
	_build(piece_radius_px,
		textures.get_layer(creature_id, CreatureTextures.LAYER_BUBBLE_BACK),
		textures.get_layer(creature_id, CreatureTextures.LAYER_BASE),
		textures.get_layer(creature_id, CreatureTextures.LAYER_BUBBLE_FRONT),
		textures.get_layer(creature_id, CreatureTextures.LAYER_EYES_OPEN),
		textures.get_layer(creature_id, CreatureTextures.LAYER_EYES_CLOSED))


## A special piece (m2-design.md section 5): its one opaque picture (style
## sheet section 19: no bubble layers, no blink), scaled like a creature of
## the same radius so the disc's outline sits on the collider. `code` is a
## `SpecialPieces` code.
func setup_special(code: int, balance: Balance, textures: CreatureTextures, piece_radius_px: float) -> void:
	size = 0
	special = code
	_balance = balance
	creature_id = SpecialPieces.id(code)
	blink_enabled = false
	_build(piece_radius_px, null, textures.get_special(creature_id), null, null, null)


func _build(piece_radius_px: float, bubble_back: Texture2D, base: Texture2D, bubble_front: Texture2D, eyes_open: Texture2D, eyes_closed: Texture2D) -> void:
	radius_px = piece_radius_px
	_rng.randomize()
	_squash = Node2D.new()
	_squash.name = "Squash"
	add_child(_squash)
	var sprite_scale: float = CreatureTextures.scale_for_radius(piece_radius_px)
	_bubble_back = _make_layer("BubbleBack", bubble_back, sprite_scale)
	_base = _make_layer("Base", base, sprite_scale)
	_bubble_front = _make_layer("BubbleFront", bubble_front, sprite_scale)
	_eyes = Node2D.new()
	_eyes.name = "Eyes"
	_squash.add_child(_eyes)
	_eyes_open = _make_layer("EyesOpen", eyes_open, sprite_scale, _eyes)
	_eyes_closed = _make_layer("EyesClosed", eyes_closed, sprite_scale, _eyes)
	_eyes_closed.visible = false
	_has_textures = _base.texture != null
	_schedule_blink()
	queue_redraw()


func _make_layer(layer_name: String, texture: Texture2D, sprite_scale: float, parent: Node2D = null) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = layer_name
	sprite.texture = texture
	sprite.scale = Vector2(sprite_scale, sprite_scale)
	# Drawn at a small part of the 512 px art: the import's mipmaps keep the outline
	# smooth (Board 2026-12-24, SOU-264). The project's default filter is not changed.
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.visible = texture != null
	if parent == null:
		parent = _squash
	parent.add_child(sprite)
	return sprite


func _process(delta: float) -> void:
	if not blink_enabled or _eyes_closed.texture == null:
		return
	if _blink_closed_for > 0.0:
		_blink_closed_for -= delta
		if _blink_closed_for <= 0.0:
			set_eyes_closed(false)
		return
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		set_eyes_closed(true)
		_blink_closed_for = _balance.get_float("blink_duration")
		_schedule_blink()


func _schedule_blink() -> void:
	_blink_timer = _rng.randf_range(
		_balance.get_float("blink_interval_min"), _balance.get_float("blink_interval_max"))


func set_eyes_closed(closed: bool) -> void:
	if _eyes_closed.texture == null:
		return
	_eyes_open.visible = not closed
	_eyes_closed.visible = closed


## Shifts the eyes sideways (pixels) so the creature looks where it slides.
func set_eye_shift(pixels: float) -> void:
	_eyes.position.x = pixels


## Rescales every layer so the bubble edge sits at a new radius (viewport
## resized). Running wobble tweens finish on the old scale; that is harmless.
func set_radius(piece_radius_px: float) -> void:
	radius_px = piece_radius_px
	var sprite_scale: float = CreatureTextures.scale_for_radius(piece_radius_px)
	for sprite: Sprite2D in [_bubble_back, _base, _bubble_front, _eyes_open, _eyes_closed]:
		sprite.scale = Vector2(sprite_scale, sprite_scale)
	queue_redraw()


## Piece lands: squash to `land_squash` and back over `land_squash_time`.
func play_squash() -> void:
	var squash: PackedFloat64Array = _balance.get_float_array("land_squash")
	var total: float = _balance.get_float("land_squash_time")
	if squash.size() < 2:
		return
	var tween: Tween = _squash.create_tween()
	tween.tween_property(_squash, "scale", Vector2(squash[0], squash[1]), total * 0.5)
	tween.tween_property(_squash, "scale", Vector2.ONE, total * 0.5)


## The bubble wobbles on impact (scale tween on the bubble layers only).
func play_wobble() -> void:
	var peak: float = _balance.get_float("bubble_wobble_scale")
	var total: float = _balance.get_float("bubble_wobble_time")
	for sprite: Sprite2D in [_bubble_back, _bubble_front]:
		if sprite.texture == null:
			continue
		var base_scale: Vector2 = sprite.scale
		var tween: Tween = sprite.create_tween()
		tween.tween_property(sprite, "scale", base_scale * peak, total * 0.5)
		tween.tween_property(sprite, "scale", base_scale, total * 0.5)


## Merge (and a drop timer swap): the new piece pops from 0 to
## `merge_pop_peak` to 1 over `merge_pop_time`.
func play_pop() -> void:
	var peak: float = _balance.get_float("merge_pop_peak")
	var total: float = _balance.get_float("merge_pop_time")
	finish_pop()
	scale = Vector2.ZERO
	_pop_tween = create_tween()
	_pop_tween.tween_property(self, "scale", Vector2(peak, peak), total * 0.6)
	_pop_tween.tween_property(self, "scale", Vector2.ONE, total * 0.4)


## Cuts a running pop short and shows the piece at full size (a tap during
## the swap animation drops the new piece at once, section 4).
func finish_pop() -> void:
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.kill()
	_pop_tween = null
	scale = Vector2.ONE


## True while the pop animation is still running (for tests).
func is_popping() -> bool:
	return _pop_tween != null and _pop_tween.is_valid() and _pop_tween.is_running()


## Tap drop (section 11): the collider is already at the tapped x; only the
## picture slides there from `offset_px` to the side over `seconds`. Cosmetic.
## With `seconds` 0 (`drop_snap_visual_s`, Board decision 2026-12-04) there is
## no slide and no tween: the picture sits on the collider at once.
func play_snap(offset_px: float, seconds: float) -> void:
	if _snap_tween != null and _snap_tween.is_valid():
		_snap_tween.kill()
	_snap_tween = null
	if seconds <= 0.0 or is_zero_approx(offset_px):
		position.x = 0.0
		return
	position.x = offset_px
	_snap_tween = create_tween()
	_snap_tween.tween_property(self, "position:x", 0.0, seconds)


## True while the picture is still sliding onto the collider (for tests).
func is_snapping() -> bool:
	return _snap_tween != null and _snap_tween.is_valid() and _snap_tween.is_running()


## Drop timer warning (section 11): the picture, not the collider, is shifted
## sideways by `pixels`; 0 ends the shake.
func set_shake(pixels: float) -> void:
	_squash.position.x = pixels


## The current sideways shake of the picture in px (for tests).
func shake_offset() -> float:
	return _squash.position.x


## Shrinks to nothing over `seconds` (merge partners, game-over sink, whale
## clear) and returns the tween so the caller can await or chain it.
func play_shrink(seconds: float) -> Tween:
	if _snap_tween != null and _snap_tween.is_valid():
		_snap_tween.kill()
	_snap_tween = null
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector2.ZERO, seconds)
	return tween


## The Jellyfish sticks (m2-design.md 9.1): one wobble of the whole picture to
## `peak` and back over `seconds`.
func play_stick_wobble(peak: float, seconds: float) -> void:
	var tween: Tween = _squash.create_tween()
	tween.tween_property(_squash, "scale", Vector2(peak, peak), seconds * 0.5)
	tween.tween_property(_squash, "scale", Vector2.ONE, seconds * 0.5)


## The Jellyfish warning (5.4 rule 2), set every physics frame by the game
## from play time, so Pause freezes it: the picture is scaled by `pulse` and
## brightened toward `tint` by `phase` (0 at rest, 1 at the peak).
func set_warning_pulse(pulse: float, phase: float, tint: Color) -> void:
	_squash.scale = Vector2(pulse, pulse)
	_squash.modulate = Color.WHITE.lerp(tint, clampf(phase, 0.0, 1.0))


## The picture's warning scale (1 at rest; for tests).
func warning_scale() -> float:
	return _squash.scale.x


## The picture's squash scale: the landing squash, the stick wobble and the
## warning pulse all scale it (Vector2.ONE at rest; for tests).
func squash_scale() -> Vector2:
	return _squash.scale


## Fades the whole picture out over `seconds` (a Buoy that lets go, a Jellyfish
## that dissolves) and returns the tween so the caller can chain the removal.
func play_fade(seconds: float) -> Tween:
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, seconds)
	return tween


func _draw() -> void:
	if _has_textures:
		return
	var colour: Color = PLACEHOLDER_COLOURS.get(creature_id, Color.WHITE)
	draw_circle(Vector2.ZERO, radius_px, colour)
	draw_arc(Vector2.ZERO, radius_px - 2.0, 0.0, TAU, 48, OUTLINE_COLOUR, 4.0)
	if special == SpecialPieces.NONE:
		draw_arc(Vector2.ZERO, radius_px * 0.98, 0.0, TAU, 48, Color(1, 1, 1, 0.6), 2.0)
