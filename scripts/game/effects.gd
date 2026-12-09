class_name Effects
extends Node2D
## Short-lived feel effects (section 11): the merge bubble burst, the score
## pop text, the detached shrink of merged pieces and the whale wave sweep.
## Every effect is a node that frees itself when its tween ends, so they
## pause with the tree. Each one is placed where it starts, so its physics
## interpolation is reset on entry: it appears there instead of gliding in.

const BUBBLE_COLOUR: Color = Color(1, 1, 1, 0.8)
const SCORE_COLOUR: Color = Color("#FFF8EA")
const SCORE_OUTLINE: Color = Color("#2B2D42")
const WAVE_COLOUR: Color = Color("#7EE0DB", 0.55)
const BUBBLE_TEXTURE_SIZE: int = 32
## The bloom's doubled score pop and golden pop (m5-design.md 8.1).
const BLOOM_GOLD: Color = Color("#FFD35C")
const BLOOM_MARK: String = "×2"
## Tags for tests and QA: a score pop (true when a bloom pop) and a golden
## pop bubble.
const META_BLOOM_POP: StringName = &"bloom_pop"
const META_GOLDEN_POP: StringName = &"golden_pop"

var _balance: Balance
var _layout: PoolLayout
var _bubble_texture: Texture2D


func setup(balance: Balance, layout: PoolLayout) -> void:
	_balance = balance
	_layout = layout
	_bubble_texture = _make_bubble_texture()


## Ring of `merge_particles` bubbles leaving a piece of `radius_px` at `at`.
func merge_burst(at: Vector2, radius_px: float) -> void:
	bubble_ring(at, radius_px, _balance.get_int("merge_particles"))


## The smaller ring of `drop_swap_particles` bubbles of a drop timer swap
## (section 11), so it reads as the game changing the piece, not as a merge.
func swap_burst(at: Vector2, radius_px: float) -> void:
	bubble_ring(at, radius_px, _balance.get_int("drop_swap_particles"))


## Ring of `count` bubbles leaving a piece of `radius_px` at `at`.
func bubble_ring(at: Vector2, radius_px: float, count: int) -> void:
	var lifetime: float = _balance.get_float("merge_particle_lifetime")
	var travel: float = _layout.px(_balance.get_float("merge_particle_speed")) * lifetime
	for index: int in count:
		var angle: float = TAU * float(index) / float(count)
		var direction: Vector2 = Vector2.from_angle(angle)
		var bubble: Sprite2D = Sprite2D.new()
		bubble.texture = _bubble_texture
		bubble.modulate = BUBBLE_COLOUR
		bubble.position = at + direction * radius_px
		var bubble_scale: float = clampf(radius_px / 120.0, 0.35, 1.2)
		bubble.scale = Vector2(bubble_scale, bubble_scale)
		add_child(bubble)
		bubble.reset_physics_interpolation()
		var target: Vector2 = bubble.position + direction * travel + Vector2(0, -travel * 0.4)
		var tween: Tween = bubble.create_tween().set_parallel(true)
		tween.tween_property(bubble, "position", target, lifetime).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(bubble, "modulate:a", 0.0, lifetime).set_ease(Tween.EASE_IN)
		tween.tween_property(bubble, "scale", bubble.scale * 0.4, lifetime)
		tween.chain().tween_callback(bubble.queue_free)


## One bubble leaving a sinking piece (game over).
func sink_bubble(at: Vector2, radius_px: float) -> void:
	var bubble: Sprite2D = Sprite2D.new()
	bubble.texture = _bubble_texture
	bubble.modulate = BUBBLE_COLOUR
	bubble.position = at
	var bubble_scale: float = clampf(radius_px / 120.0, 0.35, 1.2)
	bubble.scale = Vector2(bubble_scale, bubble_scale)
	add_child(bubble)
	bubble.reset_physics_interpolation()
	var lifetime: float = _balance.get_float("merge_particle_lifetime")
	var tween: Tween = bubble.create_tween().set_parallel(true)
	tween.tween_property(bubble, "position:y", at.y - radius_px * 2.0, lifetime)
	tween.tween_property(bubble, "modulate:a", 0.0, lifetime)
	tween.chain().tween_callback(bubble.queue_free)


## Floating "+N" text. A bloom merge (m5-design.md 3.2, 8.1) is `doubled`:
## gold, with a small "×2" mark after the (already doubled) number.
func score_pop(at: Vector2, points: int, doubled: bool = false) -> Label:
	var label: Label = Label.new()
	label.set_meta(META_BLOOM_POP, doubled)
	label.text = ("+%d " + BLOOM_MARK) % points if doubled else "+%d" % points
	label.add_theme_font_size_override("font_size", 44)
	label.add_theme_color_override("font_color", BLOOM_GOLD if doubled else SCORE_COLOUR)
	label.add_theme_color_override("font_outline_color", SCORE_OUTLINE)
	label.add_theme_constant_override("outline_size", 8)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(200, 60)
	label.position = at - label.size * 0.5
	add_child(label)
	label.reset_physics_interpolation()
	var rise: float = _layout.px(_balance.get_float("score_pop_rise"))
	var seconds: float = _balance.get_float("score_pop_time")
	var tween: Tween = label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - rise, seconds).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, seconds).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(label.queue_free)
	return label


## The golden pop of a bloom merge (m5-design.md 8.1): one extra ring of
## gold bubbles, at most one per merge. Cut with Reduce Motion by the caller.
func golden_pop(at: Vector2, radius_px: float) -> void:
	var before: int = get_child_count()
	bubble_ring(at, radius_px, _balance.get_int("merge_particles"))
	for index: int in range(before, get_child_count()):
		var bubble: Sprite2D = get_child(index) as Sprite2D
		if bubble != null:
			bubble.set_meta(META_GOLDEN_POP, true)
			bubble.modulate = BLOOM_GOLD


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


## Full-screen wave sweeping left to right over the blue whale celebration.
func wave_sweep(seconds: float, viewport_size: Vector2) -> void:
	var wave: ColorRect = ColorRect.new()
	wave.color = WAVE_COLOUR
	wave.size = Vector2(viewport_size.x * 0.6, viewport_size.y)
	wave.position = Vector2(-wave.size.x, 0)
	wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wave)
	wave.reset_physics_interpolation()
	var tween: Tween = wave.create_tween()
	tween.tween_property(wave, "position:x", viewport_size.x, seconds).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(wave.queue_free)


func _make_bubble_texture() -> Texture2D:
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
