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
##
## SOU-222 (m6-design.md 4.5, SOU-220 rule change): an equipped effect draws
## with its own motion profile (the `fx` block of its `data/skins.json` row:
## count, lifetime, size range, speed and one of four motions, `FxProfile`).
## Its particles are pooled Sprite2D children that are hidden and reused when
## a splash ends (no allocation per merge), moved each frame by `advance_fx`.
## Classic, and every splash under Reduce Motion (E6), is the Classic ring.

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
## Classic's particle scale is clamp(radius / CLASSIC_SCALE_RADIUS,
## CLASSIC_SCALE_MIN, CLASSIC_SCALE_MAX) (section 11). Its two lower ends (a
## radius of 42 px and of 120 px) are also the ends of an effect's merge-size
## factor (m6 4.5 E3).
const CLASSIC_SCALE_RADIUS: float = 120.0
const CLASSIC_SCALE_MIN: float = 0.35
const CLASSIC_SCALE_MAX: float = 1.2
## Classic's rise: 40 % of its outward travel (also `burst_twinkle`'s, 4.5).
const CLASSIC_RISE: float = 0.4
## Classic's shrink: a particle ends at this share of its size.
const CLASSIC_SHRINK: float = 0.4
## The screen the `size_px` of an effect is given at (m6 4.5: "pixels at
## 1080 px screen width"): the project's base viewport.
const REFERENCE_VIEWPORT: Vector2 = Vector2(1080.0, 1920.0)
## The deterministic size spread of 4.5: particle `i` takes
## min + (max - min) * frac(i * SIZE_SPREAD).
const SIZE_SPREAD: float = 0.618034
## The four motion kinds of an effect's `fx` block (m6 4.5).
const MOTION_BURST_TWINKLE: String = "burst_twinkle"
const MOTION_POP_FALL: String = "pop_fall"
const MOTION_RISE_FLOAT: String = "rise_float"
const MOTION_ORBIT_SWIRL: String = "orbit_swirl"
const MOTIONS: Array[String] = [MOTION_BURST_TWINKLE, MOTION_POP_FALL, MOTION_RISE_FLOAT, MOTION_ORBIT_SWIRL]
## The reach of a profile (m6 4.5 "Reach") is sampled at this many steps of
## its lifetime and every REACH_ANGLE_STEP_DEG of start angle.
const REACH_STEPS: int = 60
const REACH_ANGLE_STEP_DEG: int = 5
## Hidden particles kept for reuse: this many splashes of the equipped count.
const POOL_SPLASHES: int = 4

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
## The equipped effect's motion profile (null for Classic).
var _fx_profile: FxProfile = null
## Screen px per pool unit, and the share of the reference screen's
## (`size_px` is given at 1080 px width and scales with the screen).
var _px_per_unit: float = 1.0
var _size_scale: float = 1.0
## Hidden particles ready for reuse, and the splashes on screen.
var _fx_free: Array[Sprite2D] = []
var _fx_splashes: Array[FxSplash] = []


## A motion profile of m6-design.md 4.5: the `fx` block of an effect's row and
## the per-kind constants of `skin_fx_motion_params` (balance.json). Every
## function is a pure function of the particle index and the time share `t`
## (0 at the first frame, 1 at `lifetime`), so a test, the check tool and a
## strip render see exactly what the game draws. Positions are relative to the
## merge point, in px; `px_per_unit` is the screen's pool unit.
class FxProfile:
	extends RefCounted

	var motion: String = ""
	var count: int = 0
	var lifetime: float = 0.0
	var size_min: float = 0.0
	var size_max: float = 0.0
	## Pool units per second (what it drives depends on `motion`, 4.5).
	var speed: float = 0.0
	var fade_start: float = 1.0
	var twinkle_min: float = 1.0
	var twinkle_max: float = 1.0
	var twinkle_cycles: float = 0.0
	var spread: float = 0.0
	var apex_t: float = 0.5
	var spin_turns: float = 0.0
	var sway_units: float = 0.0
	var sway_cycles: float = 0.0
	var shimmer_min: float = 1.0
	var shimmer_cycles: float = 0.0
	var orbit_turns: float = 0.0

	## The profile of an `fx` block, or null when the block is not a
	## well-formed profile (missing field, unknown motion, no count, lifetime,
	## speed or size). The data check (SkinCatalog.fx_profile_errors) says why.
	static func from_data(fx: Variant, motion_params: Variant) -> FxProfile:
		if not fx is Dictionary:
			return null
		var block: Dictionary = fx
		var motion_name: String = str(block.get("motion", ""))
		var sizes: Variant = block.get("size_px", null)
		if not MOTIONS.has(motion_name) or not sizes is Array or (sizes as Array).size() != 2:
			return null
		for key: String in ["count", "lifetime_s", "speed"]:
			if not (block.get(key) is int or block.get(key) is float):
				return null
		for value: Variant in sizes:
			if not (value is int or value is float):
				return null
		var profile: FxProfile = FxProfile.new()
		profile.motion = motion_name
		profile.count = int(block["count"])
		profile.lifetime = float(block["lifetime_s"])
		profile.speed = float(block["speed"])
		profile.size_min = float(sizes[0])
		profile.size_max = float(sizes[1])
		if profile.count < 1 or profile.lifetime <= 0.0 or profile.speed <= 0.0 or profile.size_min <= 0.0:
			return null
		var all_params: Dictionary = motion_params if motion_params is Dictionary else {}
		var params: Dictionary = all_params.get(motion_name, {}) if all_params.get(motion_name) is Dictionary else {}
		profile.fade_start = clampf(float(params.get("fade_start", 1.0)), 0.0, 1.0)
		profile.twinkle_min = float(params.get("twinkle_scale_min", 1.0))
		profile.twinkle_max = float(params.get("twinkle_scale_max", 1.0))
		profile.twinkle_cycles = float(params.get("twinkle_cycles", 0.0))
		profile.spread = deg_to_rad(float(params.get("launch_spread_deg", 0.0)))
		profile.apex_t = maxf(float(params.get("apex_t", 0.5)), 0.01)
		profile.spin_turns = float(params.get("spin_turns", 0.0))
		profile.sway_units = float(params.get("sway_units", 0.0))
		profile.sway_cycles = float(params.get("sway_cycles", 0.0))
		profile.shimmer_min = float(params.get("shimmer_alpha_min", 1.0))
		profile.shimmer_cycles = float(params.get("shimmer_cycles", 0.0))
		profile.orbit_turns = float(params.get("orbit_turns", 0.0))
		return profile

	## The start angle of particle `index`: Classic's ring of `count`.
	func angle_of(index: int) -> float:
		return TAU * float(index) / float(count)

	## The displayed side of particle `index` at 1080 px width and merge-size
	## factor 1.0 (4.5: evenly and deterministically spread, no random number).
	func size_of(index: int) -> float:
		return size_min + (size_max - size_min) * fposmod(float(index) * SIZE_SPREAD, 1.0)

	## Position of particle `index` at time share `t`, relative to the merge
	## point: it starts on the ring of `ring_px` at `angle` (E5).
	func position_at(index: int, angle: float, ring_px: float, px_per_unit: float, t: float) -> Vector2:
		var direction: Vector2 = Vector2.from_angle(angle)
		var start: Vector2 = direction * ring_px
		var v: float = speed * px_per_unit
		var seconds: float = t * lifetime
		match motion:
			MOTION_BURST_TWINKLE:
				# Classic's path: straight out (ease out) with a 40 % rise.
				var travel: float = v * lifetime
				var eased: float = 1.0 - (1.0 - t) * (1.0 - t)
				return start + (direction * travel + Vector2(0.0, -travel * CLASSIC_RISE)) * eased
			MOTION_POP_FALL:
				# Launched up, spread by the side of the ring it starts on, then
				# falling with its highest point at apex_t of the lifetime.
				var launch: float = spread * direction.x
				var up: float = v * cos(launch)
				var gravity: float = up / (apex_t * lifetime)
				return start + Vector2(v * sin(launch) * seconds, -up * seconds + 0.5 * gravity * seconds * seconds)
			MOTION_RISE_FLOAT:
				# Straight up at a constant speed, swaying (the side alternates by index).
				var side: float = 1.0 if index % 2 == 0 else -1.0
				var sway: float = sway_units * px_per_unit * sin(TAU * sway_cycles * t) * side
				return start + Vector2(sway, -v * seconds)
			MOTION_ORBIT_SWIRL:
				# Around the merge point while the radius grows from the ring.
				var radius: float = ring_px + v * seconds
				return Vector2.from_angle(angle + TAU * orbit_turns * t) * radius
		return start

	## The size multiplier of the motion at `t` (burst_twinkle pulses).
	func scale_at(_index: int, t: float) -> float:
		if motion == MOTION_BURST_TWINKLE:
			var mid: float = (twinkle_min + twinkle_max) * 0.5
			return mid + (twinkle_max - twinkle_min) * 0.5 * sin(TAU * twinkle_cycles * t)
		return 1.0

	## The largest size multiplier the motion reaches (for the peak area, E2).
	func peak_scale() -> float:
		return maxf(twinkle_max, 1.0) if motion == MOTION_BURST_TWINKLE else 1.0

	## The rotation of particle `index` at `t`: pop_fall spins (the direction
	## alternates by index), orbit_swirl faces along its path.
	func rotation_at(index: int, angle: float, ring_px: float, px_per_unit: float, t: float) -> float:
		match motion:
			MOTION_POP_FALL:
				return (1.0 if index % 2 == 0 else -1.0) * TAU * spin_turns * t
			MOTION_ORBIT_SWIRL:
				var phi: float = angle + TAU * orbit_turns * t
				var radius: float = ring_px + speed * px_per_unit * t * lifetime
				# d/dt of the position: outward growth plus the turn.
				var velocity: Vector2 = Vector2.from_angle(phi) * speed * px_per_unit * lifetime \
					+ Vector2.from_angle(phi + PI * 0.5) * radius * TAU * orbit_turns
				return velocity.angle()
		return 0.0

	## The alpha of particle `index` at `t` (a share of its texture's): 1, or
	## the rise_float shimmer, until fade_start, then down to 0 at t = 1.
	func alpha_at(_index: int, t: float) -> float:
		var alpha: float = 1.0
		if motion == MOTION_RISE_FLOAT:
			alpha = lerpf(shimmer_min, 1.0, 0.5 + 0.5 * cos(TAU * shimmer_cycles * t))
		if t > fade_start:
			alpha *= clampf((1.0 - t) / maxf(1.0 - fade_start, 0.0001), 0.0, 1.0)
		return alpha

	## The reach of 4.5: the largest distance from the merge point, minus the
	## ring, that a particle reaches along its path, at factor 1.0 and the worst
	## start angle. Sampled at REACH_STEPS steps on a ring of 0 (the distance
	## from the start point, at least the distance from the merge point minus
	## the ring, so a safe upper bound, exact for burst_twinkle and orbit_swirl).
	func reach_px(px_per_unit: float) -> float:
		var reach: float = 0.0
		for degrees: int in range(0, 360, REACH_ANGLE_STEP_DEG):
			for index: int in 2:
				for step: int in REACH_STEPS + 1:
					var t: float = float(step) / float(REACH_STEPS)
					reach = maxf(reach, position_at(index, deg_to_rad(float(degrees)), 0.0, px_per_unit, t).length())
		return reach


## One splash on screen: its particles, where and when it started.
class FxSplash:
	extends RefCounted

	var profile: FxProfile = null
	var at: Vector2 = Vector2.ZERO
	var ring: float = 0.0
	var factor: float = 1.0
	var elapsed: float = 0.0
	var sprites: Array[Sprite2D] = []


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
	_px_per_unit = layout.pixels_per_unit
	_size_scale = layout.pixels_per_unit / reference_px_per_unit(balance)
	set_process(not _fx_splashes.is_empty())


## Pool px per unit on the reference screen (1080 px wide), the screen an
## effect's `size_px` and reach are given at (m6 4.5: 10 px per unit).
static func reference_px_per_unit(balance: Balance) -> float:
	return PoolLayout.new(balance, REFERENCE_VIEWPORT).pixels_per_unit


## E3: the merge-size factor of a piece of `radius_ref_px` (px at 1080 width):
## `small_x` up to a radius of 42 px, 1.0 from 120 px, linear in between (the
## two ends of Classic's own scale clamp).
static func merge_size_factor(radius_ref_px: float, small_x: float) -> float:
	var low: float = CLASSIC_SCALE_MIN * CLASSIC_SCALE_RADIUS
	var share: float = clampf((radius_ref_px - low) / (CLASSIC_SCALE_RADIUS - low), 0.0, 1.0)
	return lerpf(small_x, 1.0, share)


## Ring of `merge_particles` Classic bubbles leaving a piece of `radius_px` at
## `at`. Never skinned: the jellyfish dissolve, the blue whale clear, the wave
## sweep, the Pop power-up and the revive pop use it (m6 4.5 E4, D13).
func merge_burst(at: Vector2, radius_px: float) -> void:
	bubble_ring(at, radius_px, _balance.get_int("merge_particles"))


## The splash of a merge (m6-design.md 4.5). With an effect equipped: its own
## `count` particles, textures and tints, each starting on Classic's ring
## (the piece's radius) on this very frame at full alpha (E5), moved by the
## effect's motion and gone after its `lifetime_s` (E1, E2). Its size grows
## with the merge (E3). Under Reduce Motion, or with Classic equipped, it is
## exactly `merge_burst` (E6): the profile is not used at all.
func merge_splash(at: Vector2, radius_px: float) -> void:
	if reduce_motion or not is_skinned():
		merge_burst(at, radius_px)
		return
	_profile_splash(at, radius_px)


## The equipped merge effect's id, after the fallback: the Classic effect's
## own id when it is equipped or its art is missing ("" before any read).
func merge_effect_id() -> String:
	return _fx_id


## True when merge splashes draw the equipped effect (not Classic).
func is_skinned() -> bool:
	return not _fx_textures.is_empty() and _fx_profile != null


## The equipped effect's motion profile (null for Classic).
func effect_profile() -> FxProfile:
	return _fx_profile


## The particle textures and tints of the equipped effect (empty for Classic).
func effect_textures() -> Array[Texture2D]:
	return _fx_textures


func effect_tints() -> Array[Color]:
	return _fx_tints


## Uses `skin_id` of `catalog` for the merge splash: its 1 or 2 PNG particle
## textures (at most `skin_particle_texture_max_px`), in file-name order, its
## 1 to 3 tints and its motion profile (`fx`). A default, unknown or
## non-effect id, one whose art is not in the build, or one whose `fx` block
## fails the data check (SkinCatalog.fx_profile_errors) gives Classic.
func set_merge_effect(skin_id: String, catalog: SkinCatalog) -> void:
	_fx_textures.clear()
	_fx_tints.clear()
	_fx_profile = null
	_fx_id = skin_id
	if catalog == null or not catalog.has(skin_id) or catalog.category_of(skin_id) != SkinCatalog.CATEGORY_MERGE_EFFECT:
		_fx_id = catalog.default_of(SkinCatalog.CATEGORY_MERGE_EFFECT) if catalog != null else ""
		return
	if catalog.is_default(skin_id):
		return
	var balance: Balance = _balance if _balance != null else Balance.load_default()
	if not SkinCatalog.fx_profile_errors(catalog.fx_block(skin_id), balance).is_empty():
		_fx_id = catalog.default_of(SkinCatalog.CATEGORY_MERGE_EFFECT)
		return
	var profile: FxProfile = FxProfile.from_data(catalog.fx_block(skin_id), balance.values.get("skin_fx_motion_params", {}))
	if profile == null:
		_fx_id = catalog.default_of(SkinCatalog.CATEGORY_MERGE_EFFECT)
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
	_fx_profile = profile
	# The first splash of the game takes ready particles, not new ones.
	_prune_free()
	while _fx_free.size() < profile.count:
		_fx_free.append(_new_particle())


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


## Ring of `count` Classic bubbles leaving a piece of `radius_px` at `at`:
## straight out (ease out) with a rise, fading and shrinking over
## `merge_particle_lifetime` (Classic's numbers of balance.json, E1).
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
		var bubble_scale: float = clampf(radius_px / CLASSIC_SCALE_RADIUS, CLASSIC_SCALE_MIN, CLASSIC_SCALE_MAX)
		bubble.scale = Vector2(bubble_scale, bubble_scale)
		add_child(bubble)
		bubble.reset_physics_interpolation()
		var target: Vector2 = bubble.position + direction * travel + Vector2(0, -travel * CLASSIC_RISE)
		var tween: Tween = bubble.create_tween().set_parallel(true)
		tween.tween_property(bubble, "position", target, lifetime).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(bubble, "modulate:a", 0.0, lifetime).set_ease(Tween.EASE_IN)
		tween.tween_property(bubble, "scale", bubble.scale * CLASSIC_SHRINK, lifetime)
		tween.chain().tween_callback(bubble.queue_free)


## The splash of the equipped profile (see `merge_splash`): `count`
## particles from the pool, placed at t = 0 on this frame.
func _profile_splash(at: Vector2, radius_px: float) -> void:
	var profile: FxProfile = _fx_profile
	var splash: FxSplash = FxSplash.new()
	splash.profile = profile
	splash.at = at
	splash.ring = radius_px
	var small_x: float = _balance.get_float("skin_fx_size_small_merge_x") if _balance.has("skin_fx_size_small_merge_x") else 1.0
	splash.factor = merge_size_factor(radius_px / _size_scale, small_x)
	for index: int in profile.count:
		var particle: Sprite2D = _take_particle()
		particle.texture = _fx_textures[index % _fx_textures.size()]
		particle.modulate = _fx_tints[index % _fx_tints.size()] if not _fx_tints.is_empty() else Color.WHITE
		splash.sprites.append(particle)
	_fx_splashes.append(splash)
	_place(splash)
	for particle: Sprite2D in splash.sprites:
		particle.visible = true
		particle.reset_physics_interpolation()
	set_process(true)


## Moves every profile splash on by `seconds` (the frame's delta; tests call
## it directly). A splash whose lifetime is over hides its particles and gives
## them back to the pool on that same call: nothing outlives `lifetime_s`.
func advance_fx(seconds: float) -> void:
	var index: int = 0
	while index < _fx_splashes.size():
		var splash: FxSplash = _fx_splashes[index]
		splash.elapsed += seconds
		if splash.elapsed >= splash.profile.lifetime:
			for particle: Variant in splash.sprites:
				_release(particle)
			_fx_splashes.remove_at(index)
			continue
		_place(splash)
		index += 1
	if _fx_splashes.is_empty():
		set_process(false)


## The profile splashes on screen (tests, QA).
func fx_splash_count() -> int:
	return _fx_splashes.size()


## The particles of the profile splashes on screen, oldest splash first.
func fx_particles() -> Array[Sprite2D]:
	var result: Array[Sprite2D] = []
	for splash: FxSplash in _fx_splashes:
		for particle: Variant in splash.sprites:
			if _alive(particle):
				result.append(particle as Sprite2D)
	return result


## The hidden particles waiting for reuse.
func fx_pool_size() -> int:
	_prune_free()
	return _fx_free.size()


func _process(delta: float) -> void:
	advance_fx(delta)


## Puts each particle of `splash` where its motion is at its elapsed time.
func _place(splash: FxSplash) -> void:
	var profile: FxProfile = splash.profile
	var t: float = clampf(splash.elapsed / profile.lifetime, 0.0, 1.0)
	for index: int in splash.sprites.size():
		var entry: Variant = splash.sprites[index]
		if not _alive(entry):
			continue
		var particle: Sprite2D = entry as Sprite2D
		var angle: float = profile.angle_of(index)
		particle.position = splash.at + profile.position_at(index, angle, splash.ring, _px_per_unit, t)
		particle.rotation = profile.rotation_at(index, angle, splash.ring, _px_per_unit, t)
		var side: float = float(maxi(particle.texture.get_width(), particle.texture.get_height()))
		var drawn: float = profile.size_of(index) * _size_scale * splash.factor * profile.scale_at(index, t)
		particle.scale = Vector2.ONE * (drawn / side)
		particle.modulate.a = profile.alpha_at(index, t)


func _new_particle() -> Sprite2D:
	var particle: Sprite2D = Sprite2D.new()
	particle.set_meta(META_SKIN_SPLASH, true)
	particle.visible = false
	add_child(particle)
	return particle


## A hidden particle from the pool, or a new one when the pool is empty.
## (The game frees every child of this node at a new game or the menu.)
func _take_particle() -> Sprite2D:
	while not _fx_free.is_empty():
		var entry: Variant = _fx_free.pop_back()
		if _alive(entry):
			return entry as Sprite2D
	return _new_particle()


## Hides a particle and keeps it for the next splash (up to POOL_SPLASHES
## splashes of the equipped count; more are freed).
func _release(entry: Variant) -> void:
	if not _alive(entry):
		return
	var particle: Sprite2D = entry as Sprite2D
	var keep: int = POOL_SPLASHES * (_fx_profile.count if _fx_profile != null else 0)
	if _fx_free.size() >= keep:
		particle.queue_free()
		return
	particle.visible = false
	_fx_free.append(particle)


func _prune_free() -> void:
	var index: int = _fx_free.size() - 1
	while index >= 0:
		if not _alive(_fx_free[index]):
			_fx_free.remove_at(index)
		index -= 1


## A particle that is still a live child (not freed or about to be).
static func _alive(entry: Variant) -> bool:
	return is_instance_valid(entry) and not (entry as Node).is_queued_for_deletion()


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
