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
## Tag of a particle of a skinned merge splash (m6-design.md 4.5; tests, QA).
const META_SKIN_SPLASH: StringName = &"skin_splash"
## An effect folder holds at most this many particle textures (m6 9.2, E2).
const FX_TEXTURES_MAX: int = 2
## E4: a tint never takes the limit-line red.
const LIMIT_RED: Color = Color("#FF5C5C")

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
	_bubble_texture = _make_bubble_texture()


## Ring of `merge_particles` Classic bubbles leaving a piece of `radius_px` at
## `at`. Never skinned: the jellyfish dissolve, the blue whale clear, the wave
## sweep, the Pop power-up and the revive pop use it (m6 4.5 E4, D13).
func merge_burst(at: Vector2, radius_px: float) -> void:
	bubble_ring(at, radius_px, _balance.get_int("merge_particles"))


## The splash of a merge (m6-design.md 4.5): Classic's ring of
## `merge_particles`, drawn with the equipped effect's textures and tints.
## Only the look changes (E1): the count, lifetime, speed, travel, ease, fade,
## shrink and the first frame are Classic's. Under Reduce Motion, or with
## Classic equipped, it is exactly `merge_burst` (E6).
func merge_splash(at: Vector2, radius_px: float) -> void:
	_ring(at, radius_px, _balance.get_int("merge_particles"), not reduce_motion and is_skinned())


## The equipped merge effect's id, after the fallback: the Classic effect's
## own id when it is equipped or its art is missing ("" before any read).
func merge_effect_id() -> String:
	return _fx_id


## True when merge splashes draw the equipped effect's textures (not Classic).
func is_skinned() -> bool:
	return not _fx_textures.is_empty()


## The particle textures and tints of the equipped effect (empty for Classic).
func effect_textures() -> Array[Texture2D]:
	return _fx_textures


func effect_tints() -> Array[Color]:
	return _fx_tints


## Uses `skin_id` of `catalog` for the merge splash: its 1 or 2 PNG particle
## textures (at most `skin_particle_texture_max_px`), in file-name order, and
## its 1 to 3 tints. A default, unknown or non-effect id, or one whose art is
## not in the build, gives Classic.
func set_merge_effect(skin_id: String, catalog: SkinCatalog) -> void:
	_fx_textures.clear()
	_fx_tints.clear()
	_fx_id = skin_id
	if catalog == null or not catalog.has(skin_id) or catalog.category_of(skin_id) != SkinCatalog.CATEGORY_MERGE_EFFECT:
		_fx_id = catalog.default_of(SkinCatalog.CATEGORY_MERGE_EFFECT) if catalog != null else ""
		return
	if catalog.is_default(skin_id):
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


## Ring of `count` Classic bubbles leaving a piece of `radius_px` at `at`.
func bubble_ring(at: Vector2, radius_px: float, count: int) -> void:
	_ring(at, radius_px, count, false)


## The ring of `bubble_ring`. `skinned`: particle `i` takes the equipped
## effect's texture `i % textures` and tint `i % tints` (modulate alpha 1: the
## texture carries the E2 alpha cap), drawn in the Classic bubble's on-screen
## box (a 64 px texture at half the Classic scale). The rest is Classic's.
func _ring(at: Vector2, radius_px: float, count: int, skinned: bool) -> void:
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
		if skinned:
			var texture: Texture2D = _fx_textures[index % _fx_textures.size()]
			bubble.texture = texture
			bubble.modulate = _fx_tints[index % _fx_tints.size()] if not _fx_tints.is_empty() else Color.WHITE
			bubble_scale *= float(BUBBLE_TEXTURE_SIZE) / float(maxi(texture.get_width(), texture.get_height()))
			bubble.set_meta(META_SKIN_SPLASH, true)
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
