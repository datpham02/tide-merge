extends Node2D
## The Tide Merge M1 game core (m1-design.md sections 2 to 8 and 11):
## pool, drop queue, merging, scoring, loss rule, blue whale clear, the Tilt
## and Tide twists, feel effects and the playtest log. Every number comes
## from `data/balance.json` through `Balance`. Screens talk to this scene
## only through the `GameEvents` autoload.

enum State { PLAYING, CELEBRATING, SINKING, GAME_OVER }

## Thickness of the invisible static pool shapes (pixels).
const WALL_THICKNESS: float = 200.0

var balance: Balance
var settings: SettingsStore
var layout: PoolLayout
var textures: CreatureTextures = CreatureTextures.new()
var queue: PieceQueue
var merge_rules: MergeRules
var loss: LossTracker
var tide: Tide
var tilt: TiltController
var score: ScoreKeeper
var sound: SoundStub
var playtest_log: PlaytestLog = PlaytestLog.new()

var state: State = State.GAME_OVER
var merges: int = 0
var drops: int = 0
var whale_clears: int = 0
var tilt_seconds: float = 0.0
var play_time: float = 0.0
var tide_time: float = 0.0
var line_height: float = 0.0

var _held: Piece = null
var _cooldown: float = 0.0
var _aim_x: float = 0.0
var _pointer_down: bool = false
var _dragging: bool = false
var _pointer_x: float = 0.0
## The press that is down began while the game accepted drops. A press that
## started during the whale celebration or the sink never drops on release.
var _press_in_play: bool = false
## A release came during the cooldown (`drop_buffer_release`): the next held
## piece appears at `_queued_drop_x` and drops at once.
var _drop_queued: bool = false
var _queued_drop_x: float = 0.0
var _tilt_enabled: bool = false
var _tide_enabled: bool = false
var _tilt_control: String = SettingsStore.TILT_BUTTONS
var _stamina: float = 0.0
var _lateral_g: float = 0.0
var _default_gravity: float = 980.0
var _game_id: int = 0
var _shake_amplitude: float = 0.0

@onready var _world: Node2D = %World
@onready var _pool_view: PoolView = %PoolView
@onready var _pool_body: StaticBody2D = %PoolBody
@onready var _pieces: Node2D = %Pieces
@onready var _limit_line: LimitLineView = %LimitLine
@onready var _guide_line: GuideLineView = %GuideLine
@onready var _effects: Effects = %Effects
@onready var _hud: Hud = %HUD


func _ready() -> void:
	balance = Balance.load_default()
	settings = SettingsStore.shared()
	_default_gravity = float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))
	queue = PieceQueue.new(balance)
	merge_rules = MergeRules.new(balance)
	loss = LossTracker.new(balance)
	tide = Tide.new(balance)
	tilt = TiltController.new(balance)
	score = ScoreKeeper.new()
	sound = SoundStub.new(settings)
	score.score_changed.connect(func(current: int, best: int) -> void: GameEvents.score_changed.emit(current, best))
	get_tree().debug_collisions_hint = settings.debug_physics
	_apply_layout()
	get_viewport().size_changed.connect(_on_viewport_resized)
	_limit_line.pulsed.connect(func() -> void: sound.play(SoundStub.CUE_PULSE))
	_hud.setup(balance, textures, layout, settings)
	_hud.export_log_requested.connect(export_log)
	settings.changed.connect(_on_setting_changed)
	GameEvents.pause_requested.connect(func() -> void: _set_paused(true))
	GameEvents.resume_requested.connect(func() -> void: _set_paused(false))
	GameEvents.restart_requested.connect(restart)
	GameEvents.recalibrate_requested.connect(_calibrate)
	_start_game()


func _exit_tree() -> void:
	_set_lateral(0.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		if state == State.PLAYING or state == State.CELEBRATING:
			_set_paused(true)
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		if state == State.PLAYING or state == State.CELEBRATING:
			_log_game(PlaytestLog.END_QUIT)
		score.save_best()


# --- Layout ------------------------------------------------------------------

func _apply_layout() -> void:
	_build_layout(get_viewport_rect().size)


func _build_layout(viewport_size: Vector2) -> void:
	layout = PoolLayout.new(balance, viewport_size)
	_pool_view.setup(layout, balance)
	_limit_line.setup(layout, balance)
	_effects.setup(balance, layout)
	for child: Node in _pool_body.get_children():
		child.queue_free()
	var width: float = layout.right_x - layout.left_x
	_add_wall(Vector2(layout.centre_x, layout.floor_y + WALL_THICKNESS * 0.5), Vector2(width + 2.0 * WALL_THICKNESS, WALL_THICKNESS))
	_add_wall(Vector2(layout.left_x - WALL_THICKNESS * 0.5, layout.floor_y * 0.5), Vector2(WALL_THICKNESS, layout.floor_y + WALL_THICKNESS))
	_add_wall(Vector2(layout.right_x + WALL_THICKNESS * 0.5, layout.floor_y * 0.5), Vector2(WALL_THICKNESS, layout.floor_y + WALL_THICKNESS))
	_pool_body.collision_layer = Piece.LAYER_POOL
	_pool_body.collision_mask = Piece.LAYER_POOL
	var material: PhysicsMaterial = PhysicsMaterial.new()
	material.friction = balance.get_float("piece_friction")
	material.bounce = balance.get_float("piece_bounce")
	_pool_body.physics_material_override = material


func _add_wall(centre: Vector2, size: Vector2) -> void:
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = size
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = rect
	shape.position = centre
	_pool_body.add_child(shape)


func _on_viewport_resized() -> void:
	relayout(get_viewport_rect().size)


## The viewport changed size (desktop window resized, split screen, foldable):
## rebuild the layout for `viewport_size` and carry every piece over in pool
## units, so the pile, the held piece and the aim keep their place at the new
## scale. Public so a test can drive it with a chosen size.
func relayout(viewport_size: Vector2) -> void:
	var old: PoolLayout = layout
	_build_layout(viewport_size)
	_hud.setup(balance, textures, layout, settings)
	if old == null:
		return
	var scale_ratio: float = layout.pixels_per_unit / old.pixels_per_unit
	for piece: Piece in _all_pieces():
		var x_units: float = old.x_to_units(piece.position.x)
		var height: float = old.y_to_height(piece.position.y)
		piece.apply_layout(layout)
		piece.position = Vector2(layout.units_to_x(x_units), layout.height_to_y(height))
		piece.linear_velocity *= scale_ratio
	_aim_x = layout.units_to_x(old.x_to_units(_aim_x))
	_queued_drop_x = layout.units_to_x(old.x_to_units(_queued_drop_x))
	_pointer_x = layout.units_to_x(old.x_to_units(_pointer_x))
	_update_line_height()


# --- Game flow ---------------------------------------------------------------

func _start_game() -> void:
	_game_id += 1
	get_tree().paused = false
	_clear_pieces()
	for child: Node in _effects.get_children():
		child.queue_free()
	state = State.PLAYING
	_tilt_enabled = settings.tilt_enabled()
	_tide_enabled = settings.tide_enabled()
	_tilt_control = _resolve_tilt_control()
	queue.reset()
	merge_rules.clear()
	loss.reset()
	tilt.reset()
	score.start_game()
	play_time = 0.0
	tide_time = 0.0
	merges = 0
	drops = 0
	whale_clears = 0
	tilt_seconds = 0.0
	_cooldown = 0.0
	_pointer_down = false
	_dragging = false
	_press_in_play = false
	_drop_queued = false
	_aim_x = layout.centre_x
	_queued_drop_x = layout.centre_x
	_stamina = balance.get_float("tilt_stamina_s")
	_world.position = Vector2.ZERO
	_guide_line.hide_guide()
	_update_line_height()
	_limit_line.set_warning(false)
	GameEvents.warning_changed.emit(false)
	_set_lateral(0.0)
	_pool_view.set_tilt(0.0)
	if _tilt_enabled and _tilt_control == SettingsStore.TILT_MOTION and balance.get_bool("tilt_calibrate_on_start"):
		_calibrate()
	_hud.show_tilt_buttons(_tilt_enabled and _tilt_control == SettingsStore.TILT_BUTTONS)
	_hud.show_recalibrate(_tilt_enabled and _tilt_control == SettingsStore.TILT_MOTION)
	GameEvents.game_started.emit(settings.variant, _tilt_control)
	_spawn_held()


## Restart from any state (Pause "Restart", Game Over "Play again", key R).
func restart() -> void:
	if state == State.PLAYING or state == State.CELEBRATING:
		_log_game(PlaytestLog.END_QUIT)
	elif state == State.SINKING:
		# The loss is certain; the sink animation is just cut short.
		score.save_best()
		_log_game(PlaytestLog.END_LOSS)
	_start_game()


func _resolve_tilt_control() -> String:
	if settings.tilt_control == SettingsStore.TILT_MOTION and OS.has_feature("mobile"):
		return SettingsStore.TILT_MOTION
	return SettingsStore.TILT_BUTTONS


func _set_paused(paused: bool) -> void:
	if state == State.GAME_OVER:
		return
	if get_tree().paused == paused:
		return
	get_tree().paused = paused
	if paused:
		_pointer_down = false
		_dragging = false
		_drop_queued = false
		_guide_line.hide_guide()
	elif _tilt_enabled and _tilt_control == SettingsStore.TILT_MOTION and balance.get_bool("tilt_calibrate_on_start"):
		_calibrate()
	GameEvents.pause_state_changed.emit(paused)


func _calibrate() -> void:
	tilt.calibrate(TiltController.roll_from_accelerometer(Input.get_accelerometer()))


func _on_setting_changed(key: String) -> void:
	if key == SettingsStore.KEY_VARIANT or key == SettingsStore.KEY_TILT_CONTROL:
		restart()
	elif key == SettingsStore.KEY_DEBUG_PHYSICS:
		get_tree().debug_collisions_hint = settings.debug_physics


# --- Per-frame ---------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state == State.PLAYING:
		play_time += delta
		_update_tilt(delta)
		_update_tide(delta)
		_update_cooldown(delta)
		_scan_resting_contacts()
		_update_loss(delta)
		_update_guide()
	elif state == State.CELEBRATING:
		play_time += delta
		_set_lateral(0.0)
		_pool_view.set_tilt(0.0)


func _update_tilt(delta: float) -> void:
	if not _tilt_enabled:
		return
	var fraction: float
	if _tilt_control == SettingsStore.TILT_MOTION:
		var raw: float = TiltController.roll_from_accelerometer(Input.get_accelerometer())
		fraction = tilt.step_motion(raw, delta)
		if tilt.is_tilting(raw - tilt.calibration_deg):
			tilt_seconds += delta
	else:
		var direction: int = _hud.tilt_direction()
		fraction = tilt.step_buttons(direction, delta)
		if direction != 0:
			tilt_seconds += delta
	if balance.get_bool("tilt_stamina_enabled"):
		if is_zero_approx(fraction):
			_stamina = minf(balance.get_float("tilt_stamina_s"), _stamina + balance.get_float("tilt_stamina_refill_per_s") * delta)
		else:
			_stamina = maxf(0.0, _stamina - delta)
			if _stamina <= 0.0:
				fraction = 0.0
	_set_lateral(fraction * balance.get_float("tilt_max_lateral_g"))
	_pool_view.set_tilt(fraction)
	var eye_shift: float = fraction * layout.px(balance.get_float("tilt_eye_shift_units"))
	for piece: Piece in _pool_pieces():
		piece.visual.set_eye_shift(eye_shift)


## Horizontal gravity as a fraction of normal gravity, applied to the whole
## pool space; the held piece is frozen and ignores it.
func _set_lateral(lateral_g: float) -> void:
	if is_equal_approx(lateral_g, _lateral_g):
		return
	_lateral_g = lateral_g
	var space: RID = get_world_2d().space
	var direction: Vector2 = Vector2(lateral_g, 1.0)
	PhysicsServer2D.area_set_param(space, PhysicsServer2D.AREA_PARAM_GRAVITY_VECTOR, direction.normalized())
	PhysicsServer2D.area_set_param(space, PhysicsServer2D.AREA_PARAM_GRAVITY, _default_gravity * direction.length())


func _update_tide(delta: float) -> void:
	if not _tide_enabled:
		return
	var previous: float = tide_time
	tide_time += delta
	_update_line_height()
	if tide.turned_between(previous, tide_time):
		sound.play(SoundStub.CUE_TIDE_TURN)


func _update_line_height() -> void:
	var rising: bool = false
	if _tide_enabled:
		line_height = tide.height_at(tide_time)
		rising = tide.rising_at(tide_time)
		_limit_line.set_tide(true, tide.phase_at(tide_time), rising)
	else:
		line_height = balance.get_float("limit_line_height")
		_limit_line.set_tide(false, 0.0, false)
	_limit_line.set_height(line_height)
	GameEvents.tide_changed.emit(line_height, rising)


func _update_cooldown(delta: float) -> void:
	if _held != null:
		return
	if _cooldown > 0.0:
		_cooldown -= delta
		if _cooldown > 0.0:
			return
	_spawn_held()


func _update_loss(delta: float) -> void:
	var any_counted: bool = false
	for piece: Piece in _pool_pieces():
		if loss.counts(piece.centre_height(layout), piece.speed_units(layout), piece.seconds_since_drop(play_time), line_height):
			any_counted = true
			break
	var was_warning: bool = loss.warning_active
	var lost: bool = loss.step(delta, any_counted)
	if loss.warning_active != was_warning:
		_limit_line.set_warning(loss.warning_active)
		GameEvents.warning_changed.emit(loss.warning_active)
	if lost:
		_start_game_over()


func _update_guide() -> void:
	if _held == null or not _dragging or not balance.get_bool("guide_line_enabled"):
		_guide_line.hide_guide()
		return
	var params: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	params.shape = _held.circle_shape
	params.transform = Transform2D(0.0, _held.position)
	params.motion = Vector2(0.0, layout.floor_y - _held.position.y)
	params.collision_mask = Piece.LAYER_POOL
	var exclude: Array[RID] = [_held.get_rid()]
	params.exclude = exclude
	var hit: PackedFloat32Array = get_world_2d().direct_space_state.cast_motion(params)
	var safe: float = hit[0] if hit.size() > 0 else 1.0
	var land_y: float = _held.position.y + params.motion.y * safe
	var bottom: Vector2 = _held.position + Vector2(0.0, _held.radius_px)
	_guide_line.show_guide(bottom, Vector2(_held.position.x, land_y + _held.radius_px))


# --- Pieces ------------------------------------------------------------------

func _pool_pieces() -> Array[Piece]:
	var result: Array[Piece] = []
	for child: Node in _pieces.get_children():
		var piece: Piece = child as Piece
		if piece != null and not piece.is_held and not piece.is_queued_for_deletion():
			result.append(piece)
	return result


func _all_pieces() -> Array[Piece]:
	var result: Array[Piece] = _pool_pieces()
	if _held != null:
		result.append(_held)
	return result


func _clear_pieces() -> void:
	for child: Node in _pieces.get_children():
		_pieces.remove_child(child)
		child.queue_free()
	_held = null


func _spawn_held() -> void:
	var size: int = queue.take()
	var piece: Piece = Piece.create(size, balance, layout, textures)
	piece.hold()
	var x: float = _aim_x
	if _drop_queued:
		x = _queued_drop_x
	elif _dragging:
		x = _pointer_x
	piece.position = Vector2(_clamp_piece_x(x, piece), layout.drop_y)
	_pieces.add_child(piece, true)
	piece.touched.connect(_on_piece_touched)
	_held = piece
	# The HUD previews the piece after the held one (section 4).
	GameEvents.next_changed.emit(queue.next())
	if _drop_queued:
		_drop_queued = false
		_drop_held()


func _clamp_piece_x(x: float, piece: Piece) -> float:
	return layout.clamp_x(x, piece.radius_units, balance.get_float("drop_wall_margin"))


func _move_held(x: float) -> void:
	if _held == null:
		return
	_held.position.x = _clamp_piece_x(x, _held)


func _drop_held() -> void:
	if _held == null or state != State.PLAYING:
		return
	var piece: Piece = _held
	_held = null
	_aim_x = piece.position.x
	piece.drop(play_time)
	piece.landed.connect(_on_dropped_landed, CONNECT_ONE_SHOT)
	drops += 1
	score.record_size(piece.size)
	_cooldown = balance.get_float("drop_cooldown_max")
	_guide_line.hide_guide()
	sound.play(SoundStub.CUE_DROP)
	_haptic(balance.get_int("haptic_drop_ms"))


func _on_dropped_landed(_piece: Piece) -> void:
	# The next piece appears on first contact or after the cooldown, whichever is first.
	_cooldown = 0.0


func _create_pool_piece(size: int, at: Vector2, velocity: Vector2) -> Piece:
	var piece: Piece = Piece.create(size, balance, layout, textures)
	piece.position = at
	_pieces.add_child(piece, true)
	piece.enter_pool(velocity)
	piece.touched.connect(_on_piece_touched)
	return piece


# --- Merging -----------------------------------------------------------------

## First contact (the piece's `body_entered`): the design's merge trigger.
func _on_piece_touched(piece: Piece, other: Node) -> void:
	if state != State.PLAYING:
		return
	_try_merge_pair(piece, other as Piece)


## Every physics tick: two equal pieces resting against each other also
## merge, so a merge never depends on catching the one `body_entered` edge
## (a contact that began while a piece was claimed, held or retired has no
## later edge). `get_colliding_bodies` reads the contact monitor the pieces
## already keep for `body_entered`.
func _scan_resting_contacts() -> void:
	for piece: Piece in _pool_pieces():
		if not piece.contact_monitor or merge_rules.is_consumed(piece.get_instance_id()):
			continue
		for body: Node2D in piece.get_colliding_bodies():
			if _try_merge_pair(piece, body as Piece):
				break


## Claims the pair for one merge when both are equal pieces in the pool and
## neither is already part of a merge; the merge itself runs deferred, after
## the physics callback.
func _try_merge_pair(piece: Piece, partner: Piece) -> bool:
	if partner == null or partner.is_held or piece.is_held:
		return false
	if piece.is_queued_for_deletion() or partner.is_queued_for_deletion():
		return false
	if not merge_rules.try_merge(piece.get_instance_id(), piece.size, partner.get_instance_id(), partner.size):
		return false
	_merge.call_deferred(piece, partner)
	return true


func _merge(a: Piece, b: Piece) -> void:
	if not is_instance_valid(a) or not is_instance_valid(b):
		return
	merge_rules.release(a.get_instance_id())
	merge_rules.release(b.get_instance_id())
	if state != State.PLAYING or a.is_queued_for_deletion() or b.is_queued_for_deletion():
		return
	var new_size: int = merge_rules.result_size(a.size)
	var at: Vector2 = MergeRules.midpoint(a.position, b.position)
	var velocity: Vector2 = MergeRules.average_velocity(a.linear_velocity, b.linear_velocity)
	var shrink: float = balance.get_float("merge_shrink_time")
	for old: Piece in [a, b]:
		old.retire()
		_effects.shrink_ghost(old.visual, old.position, shrink)
		_pieces.remove_child(old)
		old.queue_free()
	merges += 1
	var piece: Piece = _create_pool_piece(new_size, at, velocity)
	piece.visual.play_pop()
	var points: int = merge_rules.score_for(new_size)
	score.record_size(new_size)
	score.add(points)
	_effects.merge_burst(at, piece.radius_px)
	if points > 0:
		_effects.score_pop(at + Vector2(0.0, -piece.radius_px), points)
	sound.play_merge(new_size, balance.max_size())
	_haptic(balance.get_int("haptic_merge_ms"))
	if new_size >= balance.get_int("big_merge_min_size"):
		_shake(layout.px(balance.get_float("big_merge_shake")), balance.get_float("big_merge_shake_time"))
	if merge_rules.is_clear_size(new_size):
		_start_whale_clear()


func _shake(amplitude_px: float, seconds: float) -> void:
	_shake_amplitude = amplitude_px
	var tween: Tween = create_tween()
	tween.tween_method(_apply_shake, 1.0, 0.0, seconds)
	tween.tween_callback(func() -> void: _world.position = Vector2.ZERO)


func _apply_shake(strength: float) -> void:
	_world.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake_amplitude * strength


# --- Blue whale clear --------------------------------------------------------

func _start_whale_clear() -> void:
	state = State.CELEBRATING
	whale_clears += 1
	_drop_queued = false
	_guide_line.hide_guide()
	var pieces: Array[Piece] = _pool_pieces()
	pieces.sort_custom(_smaller_then_lower)
	var count: int = pieces.size()
	var bonus: int = balance.get_int("whale_clear_bonus") + balance.get_int("whale_clear_per_piece") * count
	score.add(bonus)
	_effects.score_pop(Vector2(layout.centre_x, layout.wall_top_y + layout.wall_height_px * 0.5), bonus)
	var duration: float = balance.get_float("whale_clear_duration")
	_effects.wave_sweep(balance.get_float("whale_wave_sweep_time"), get_viewport_rect().size)
	sound.play(SoundStub.CUE_WHALE)
	_haptic(balance.get_int("haptic_whale_ms"))
	var shrink: float = balance.get_float("merge_shrink_time")
	for index: int in count:
		var piece: Piece = pieces[index]
		piece.retire()
		var delay: float = duration * float(index) / float(maxi(count, 1))
		get_tree().create_timer(delay, false).timeout.connect(_pop_piece.bind(piece, shrink))
	var game_id: int = _game_id
	await get_tree().create_timer(duration, false).timeout
	if game_id != _game_id or state != State.CELEBRATING:
		return
	loss.reset()
	_limit_line.set_warning(false)
	GameEvents.warning_changed.emit(false)
	state = State.PLAYING


## Whale clear order: smallest first; among equals the lower piece first.
func _smaller_then_lower(x: Piece, y: Piece) -> bool:
	if x.size != y.size:
		return x.size < y.size
	return x.position.y > y.position.y


func _pop_piece(piece: Piece, shrink: float) -> void:
	if not is_instance_valid(piece) or piece.is_queued_for_deletion():
		return
	_effects.merge_burst(piece.position, piece.radius_px)
	_effects.shrink_ghost(piece.visual, piece.position, shrink)
	_pieces.remove_child(piece)
	piece.queue_free()


# --- Game over ---------------------------------------------------------------

func _start_game_over() -> void:
	state = State.SINKING
	_pointer_down = false
	_dragging = false
	_drop_queued = false
	_guide_line.hide_guide()
	_set_lateral(0.0)
	_pool_view.set_tilt(0.0)
	_hud.show_tilt_buttons(false)
	sound.play(SoundStub.CUE_GAME_OVER)
	var sink: float = balance.get_float("game_over_sink_time")
	for piece: Piece in _all_pieces():
		piece.retire()
		piece.visual.play_shrink(sink)
		_effects.sink_bubble(piece.position, piece.radius_px)
	var game_id: int = _game_id
	await get_tree().create_timer(sink, false).timeout
	if game_id != _game_id:
		return
	_clear_pieces()
	state = State.GAME_OVER
	score.save_best()
	_log_game(PlaytestLog.END_LOSS)
	GameEvents.game_over.emit(score.score, score.best, score.largest_size, score.is_new_best())


func _log_game(ended: String) -> void:
	var largest: String = balance.creature_id(score.largest_size) if score.largest_size > 0 else "none"
	var tilt_mode: String = _tilt_control if _tilt_enabled else "off"
	playtest_log.append_game(
		Time.get_datetime_string_from_system(), settings.variant, tilt_mode, play_time,
		score.score, largest, merges, drops, tilt_seconds, whale_clears, ended)


## "Export log" (Settings, M1 developer section).
func export_log() -> void:
	playtest_log.export_log()


# --- Input -------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.index != 0:
			return
		if touch.pressed:
			pointer_pressed(touch.position)
		else:
			pointer_released(touch.position)
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if drag.index == 0:
			pointer_moved(drag.position)
	elif event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		if button.device == InputEvent.DEVICE_ID_EMULATION or button.button_index != MOUSE_BUTTON_LEFT:
			return
		if button.pressed:
			pointer_pressed(button.position)
		else:
			pointer_released(button.position)
	elif event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		if motion.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
			pointer_moved(motion.position)


## The one-thumb input (section 4), in viewport coordinates. Public so a test
## or a harness can drive the game the way the touch events do.
func pointer_pressed(screen_position: Vector2) -> void:
	_pointer_down = true
	_dragging = false
	_pointer_x = _to_world(screen_position).x
	_press_in_play = state == State.PLAYING


func pointer_moved(screen_position: Vector2) -> void:
	if not _pointer_down:
		return
	_pointer_x = _to_world(screen_position).x
	_dragging = true
	if state == State.PLAYING and _press_in_play:
		_move_held(_pointer_x)


## Lifting the finger drops the held piece. During the cooldown there is no
## held piece yet; with `drop_buffer_release` the release is kept and the
## next piece drops the moment it appears, so no input is lost.
func pointer_released(_screen_position: Vector2) -> void:
	if not _pointer_down:
		return
	_pointer_down = false
	var dragged: bool = _dragging
	_dragging = false
	if state != State.PLAYING or not _press_in_play:
		return
	if _held != null:
		_drop_held()
	elif balance.get_bool("drop_buffer_release"):
		_drop_queued = true
		# A tap without a drag keeps the previous aim (section 4).
		_queued_drop_x = _pointer_x if dragged else _aim_x


func _to_world(screen_position: Vector2) -> Vector2:
	return _world.get_global_transform().affine_inverse() * screen_position


func _haptic(milliseconds: int) -> void:
	if settings.haptics and milliseconds > 0:
		Input.vibrate_handheld(milliseconds)
