extends Node2D
## The Tide Merge M1 game core (m1-design.md sections 2 to 8 and 11):
## pool, drop queue, tap to drop, the drop timer, merging, scoring, loss rule,
## blue whale clear, the Tilt and Tide twists, feel effects and the playtest
## log. Every number comes from `data/balance.json` through `Balance`.
## Screens talk to this scene only through the `GameEvents` autoload; the
## flow owner (`main.gd`) calls `prepare_game()`, `begin_play()` and
## `abandon_game()` for the main menu (section 10, revision 4).

## MENU: no game exists (section 10, "Nothing runs on the menu"): no pieces,
## no timers, the world hidden. STARTING: a fresh game is built but the first
## waiting piece has not appeared yet (the 0.2 s menu-to-game transition);
## touches are ignored, nothing is stepped.
enum State { MENU, STARTING, PLAYING, CELEBRATING, SINKING, GAME_OVER }

## Thickness of the invisible static pool shapes (pixels).
const WALL_THICKNESS: float = 200.0
## Pointer id of the desktop mouse in the finger count (touches use their index).
const MOUSE_POINTER: int = -1
## The Wave sweep's look (section 9, M2): a band of water this many pool units
## wide trails the wave front, with a bright foam line at the front; it fades
## out over WAVE_FADE_S once the front reaches the right wall. Cosmetic only.
const WAVE_BAND_UNITS: float = 30.0
const WAVE_FOAM_UNITS: float = 1.2
const WAVE_FOAM_COLOUR: Color = Color(1, 1, 1, 0.75)
const WAVE_FADE_S: float = 0.15

## True when the scene runs on its own (`scenes/game/game.tscn` with its
## placeholder HUD): a game starts in `_ready`. The flow owner sets it false
## before `_ready` (in its `_enter_tree`), so under `main.tscn` the scene waits
## on the menu until Play.
@export var autostart: bool = true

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
var drop_timer: DropTimer
var playtest_log: PlaytestLog = PlaytestLog.new()
## The wave meter (section 9, M2), shared with the HUD's meter and Wave button.
var wave: WaveMeter

var state: State = State.MENU
var merges: int = 0
var drops: int = 0
## Drop timer swaps this game (section 4: a swap is not a drop).
var drop_timer_swaps: int = 0
var whale_clears: int = 0
var tilt_seconds: float = 0.0
var play_time: float = 0.0
var tide_time: float = 0.0
var line_height: float = 0.0

var _held: Piece = null
var _cooldown: float = 0.0
## Waiting pieces that appeared this game; the first `opening_sequence`
## pieces have no drop timer (section 4).
var _spawned: int = 0
## A tap came during the cooldown (`drop_buffer_release`): the next waiting
## piece appears and drops at `_queued_drop_x` in the same frame.
var _drop_queued: bool = false
var _queued_drop_x: float = 0.0
## Pointer ids (touch index or MOUSE_POINTER) that are down and count for the
## one-finger rule. A finger that began on a control (Pause, a tilt button, an
## overlay button) is consumed by that control and never reaches this list.
var _counted_fingers: Array[int] = []
var _tilt_enabled: bool = false
var _tide_enabled: bool = false
var _tilt_control: String = SettingsStore.TILT_BUTTONS
var _stamina: float = 0.0
var _lateral_g: float = 0.0
var _default_gravity: float = 980.0
var _game_id: int = 0
var _shake_amplitude: float = 0.0
## Waves swept this game, and the pool x of every piece the last sweep removed,
## in the order it removed them (for tests).
var wave_sweeps: int = 0
var wave_pop_xs: Array[float] = []
## A Wave sweep is running: drops are locked and the drop timer is frozen.
var _sweeping: bool = false
var _sweep_time: float = 0.0
var _sweep_view: ColorRect = null

@onready var _world: Node2D = %World
@onready var _pool_view: PoolView = %PoolView
@onready var _pool_body: StaticBody2D = %PoolBody
@onready var _pieces: Node2D = %Pieces
@onready var _limit_line: LimitLineView = %LimitLine
@onready var _timer_ring: DropTimerRing = %DropTimerRing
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
	drop_timer = DropTimer.new(balance)
	wave = WaveMeter.shared()
	wave.wave_requested.connect(request_wave)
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
	if autostart:
		_start_game()
	else:
		_enter_menu()


func _exit_tree() -> void:
	_set_lateral(0.0)


## The app went to the background: a running game pauses; the menu stays as
## it is (no Pause overlay, section 10). The best score is saved so Android
## killing the app never loses it. Closing the app mid-game logs a `quit`.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		if state == State.PLAYING or state == State.CELEBRATING:
			_set_paused(true)
		if score != null:
			score.save_best()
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
	_timer_ring.setup(drop_timer, balance, layout)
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
## units, so the pile and the waiting piece keep their place at the new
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
		piece.reset_physics_interpolation()
		piece.linear_velocity *= scale_ratio
	_queued_drop_x = layout.units_to_x(old.x_to_units(_queued_drop_x))
	_update_line_height()


# --- Game flow ---------------------------------------------------------------

## A full fresh game that starts at once (standalone scene, Restart, Play again).
func _start_game() -> void:
	prepare_game()
	begin_play()


## Builds a fresh game (section 10, "Play": the same as Restart, a full reset)
## without its first waiting piece: score 0, opening sequence, full timers,
## tide at its start, the settings as they are now. The flow owner calls this
## when Play is pressed and `begin_play()` when the 0.2 s transition ends; in
## between the state is STARTING and touches drop nothing.
func prepare_game() -> void:
	_game_id += 1
	get_tree().paused = false
	sound.stop_game_effects()
	_clear_pieces()
	_end_sweep()
	for child: Node in _effects.get_children():
		child.queue_free()
	wave.reset()
	wave_sweeps = 0
	state = State.STARTING
	_world.visible = true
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
	drop_timer_swaps = 0
	whale_clears = 0
	tilt_seconds = 0.0
	_cooldown = 0.0
	_spawned = 0
	_drop_queued = false
	_counted_fingers.clear()
	_queued_drop_x = layout.centre_x
	_stamina = balance.get_float("tilt_stamina_s")
	_world.position = Vector2.ZERO
	_world.reset_physics_interpolation()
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
	# The HUD shows the piece after the first waiting one from the first frame.
	GameEvents.next_changed.emit(queue.after_next())


## The prepared game goes live: the first waiting piece appears and the game
## accepts taps from this frame on (section 10, "Play").
func begin_play() -> void:
	if state != State.STARTING:
		return
	state = State.PLAYING
	_spawn_held()


## Restart from any game state (Pause "Restart", Game Over "Play again", key
## R). On the menu there is no game to restart and nothing starts: a game is
## created only by Play (section 10, "Launch"); during the Play transition a
## game is already starting.
func restart() -> void:
	if state == State.MENU or state == State.STARTING:
		return
	if state == State.PLAYING or state == State.CELEBRATING:
		_log_game(PlaytestLog.END_QUIT)
		score.save_best()
	elif state == State.SINKING:
		# The loss is certain; the sink animation is just cut short.
		score.save_best()
		_log_game(PlaytestLog.END_LOSS)
	_start_game()


## Home (section 10, "Pause" and "Game Over"): ends the game, whatever its
## state, and goes to the menu state. A running game (also a paused one, or
## one in the blue whale celebration) is abandoned: it is logged as `quit`
## with the play time up to now (paused time is not play time, because the
## tree stops in Pause), its score at this moment counts toward the best score
## and the best is saved at once. A game in the sink is a certain loss and is
## logged as one. After Game Over nothing is logged or saved again. Then every
## piece is removed, every timer reset and the paused state cleared, so the
## menu is no game at all and the next Play starts from zero.
func abandon_game() -> void:
	if state == State.MENU:
		return
	if state == State.PLAYING or state == State.CELEBRATING:
		_log_game(PlaytestLog.END_QUIT)
		score.save_best()
	elif state == State.SINKING:
		score.save_best()
		_log_game(PlaytestLog.END_LOSS)
	_enter_menu()


## The menu state: no pieces, no timers, no warning, no tilt, the world
## hidden. Any sink or celebration still awaiting its timer sees a new game
## id and stops. Resumes the tree if it was paused and tells the screens.
func _enter_menu() -> void:
	_game_id += 1
	var was_paused: bool = get_tree().paused
	get_tree().paused = false
	sound.stop_game_effects()
	_clear_pieces()
	_end_sweep()
	for child: Node in _effects.get_children():
		child.queue_free()
	wave.reset()
	state = State.MENU
	_drop_queued = false
	_counted_fingers.clear()
	_cooldown = 0.0
	loss.reset()
	_limit_line.set_warning(false)
	GameEvents.warning_changed.emit(false)
	_set_lateral(0.0)
	_pool_view.set_tilt(0.0)
	_world.position = Vector2.ZERO
	_hud.show_tilt_buttons(false)
	_world.visible = false
	if was_paused:
		GameEvents.pause_state_changed.emit(false)


## True while no game exists (the main menu is up).
func on_menu() -> bool:
	return state == State.MENU


## The best score as saved in storage, for the menu (section 10, "Best
## score": read every time the menu opens).
func best_score() -> int:
	return score.load_best()


func _resolve_tilt_control() -> String:
	if settings.tilt_control == SettingsStore.TILT_MOTION and OS.has_feature("mobile"):
		return SettingsStore.TILT_MOTION
	return SettingsStore.TILT_BUTTONS


## Pause freezes physics, the loss timer, the tide and the drop timer (the
## whole tree stops). A tap kept during the cooldown is thrown away; fingers
## down at that moment are forgotten, because their lifts are never seen.
func _set_paused(paused: bool) -> void:
	if state == State.GAME_OVER or state == State.MENU or state == State.STARTING:
		return
	_drop_queued = false
	_counted_fingers.clear()
	if get_tree().paused == paused:
		return
	get_tree().paused = paused
	if not paused and _tilt_enabled and _tilt_control == SettingsStore.TILT_MOTION and balance.get_bool("tilt_calibrate_on_start"):
		_calibrate()
	GameEvents.pause_state_changed.emit(paused)


func _calibrate() -> void:
	tilt.calibrate(TiltController.roll_from_accelerometer(Input.get_accelerometer()))


## The twist variant and the tilt control restart the running game (Pause >
## Settings). From the menu there is no game: nothing starts, the next Play
## uses the new value (section 10, "Settings from the menu").
func _on_setting_changed(key: String) -> void:
	if key == SettingsStore.KEY_VARIANT or key == SettingsStore.KEY_TILT_CONTROL:
		restart()
	elif key == SettingsStore.KEY_DEBUG_PHYSICS:
		get_tree().debug_collisions_hint = settings.debug_physics


# --- Per-frame ---------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state == State.PLAYING:
		play_time += delta
		wave.step(delta)
		_update_wave_sweep(delta)
		_update_tilt(delta)
		_update_tide(delta)
		# The timer steps before the cooldown, so a piece that appears in this
		# tick starts its timer at full and loses nothing in the same tick.
		_update_drop_timer(delta)
		_update_cooldown(delta)
		_scan_resting_contacts()
		_update_loss(delta)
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
## pool space; the waiting piece is frozen and ignores it.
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


## The drop timer counts only here: in play, with a waiting piece. Pause,
## Settings, the app background, the celebration and the sink never reach
## this, so the timer freezes and continues from the remaining time. A Wave
## sweep locks drops, so it freezes the timer too.
func _update_drop_timer(delta: float) -> void:
	if _held == null or not drop_timer.is_running() or _sweeping:
		return
	var ticks: int = drop_timer.step(delta)
	for _tick: int in ticks:
		sound.play(SoundStub.CUE_TIMER_TICK)
	if drop_timer.is_warning():
		var amplitude: float = layout.px(balance.get_float("drop_timer_shake_units"))
		var hz: float = balance.get_float("drop_timer_shake_hz")
		_held.visual.set_shake(amplitude * sin(TAU * hz * drop_timer.warning_elapsed()))
	if drop_timer.is_expired():
		_swap_held()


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
		# The first pulse sounds when the warning starts (0.5 s over the line);
		# the line's `pulsed` adds one every 0.5 s after it (audio spec 3.3).
		if loss.warning_active:
			sound.play(SoundStub.CUE_PULSE)
	if lost:
		_start_game_over()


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
	drop_timer.stop()
	_timer_ring.detach()


## The next waiting piece appears at the top centre (section 4: it never
## remembers the previous drop's x). A tap kept during the cooldown drops it
## in this same frame, so its drop timer never visibly runs.
func _spawn_held() -> void:
	var size: int = queue.take()
	_spawned += 1
	_place_held(size)
	# The HUD previews the piece after the waiting one (section 4).
	GameEvents.next_changed.emit(queue.next())
	var past_opening: bool = _spawned > balance.get_int_array("opening_sequence").size()
	_start_drop_timer(size, past_opening)
	if _drop_queued:
		_drop_queued = false
		_drop_held(_queued_drop_x)


## Creates the waiting piece of `size` at the top centre, frozen. Placed, not
## moved: with physics interpolation on, the interpolation is reset so the
## piece shows at the top centre at once instead of gliding there.
func _place_held(size: int) -> Piece:
	var piece: Piece = Piece.create(size, balance, layout, textures)
	piece.hold()
	piece.position = Vector2(layout.centre_x, layout.drop_y)
	_pieces.add_child(piece, true)
	piece.reset_physics_interpolation()
	piece.touched.connect(_on_piece_touched)
	_held = piece
	return piece


func _start_drop_timer(size: int, counts: bool) -> void:
	drop_timer.start(size, counts)
	_timer_ring.attach(_held if drop_timer.is_running() else null)


func _clamp_piece_x(x: float, piece: Piece) -> float:
	return layout.clamp_x(x, piece.radius_units, balance.get_float("drop_wall_margin"))


## Drops the waiting piece at world `x` (clamped to the wall margin), straight
## down with zero velocity. The collider is at `x` from this frame; the
## picture slides there over `drop_snap_visual_s` (section 11), or appears
## there at once when that is 0 (Board decision, 2026-12-04). The move to `x`
## is a teleport, so the physics interpolation is reset: the piece is drawn at
## `x` in the same frame and never glides over from the top centre. Ends the
## drop timer and its warning.
func _drop_held(x: float) -> void:
	if _held == null or state != State.PLAYING:
		return
	var piece: Piece = _held
	_held = null
	drop_timer.stop()
	_timer_ring.detach()
	piece.visual.set_shake(0.0)
	piece.visual.finish_pop()
	var target_x: float = _clamp_piece_x(x, piece)
	var slide: float = piece.position.x - target_x
	piece.position.x = target_x
	piece.drop(play_time)
	piece.visual.play_snap(slide, balance.get_float("drop_snap_visual_s"))
	piece.reset_physics_interpolation()
	piece.landed.connect(_on_dropped_landed, CONNECT_ONE_SHOT)
	drops += 1
	score.record_size(piece.size)
	_cooldown = balance.get_float("drop_cooldown_max")
	sound.play(SoundStub.CUE_DROP)
	_haptic(balance.get_int("haptic_drop_ms"))


func _on_dropped_landed(_piece: Piece) -> void:
	# The next piece appears on first contact or after the cooldown, whichever is first.
	_cooldown = 0.0


## The drop timer ran out (section 4, "What happens at zero"): the waiting
## piece is replaced by a strictly larger size at the same place, Next is
## untouched, the timer restarts. Not a drop: no cooldown, no `drops`, no
## largest-creature update. A puffer never reaches this (no timer runs for it).
func _swap_held() -> void:
	if _held == null or state != State.PLAYING:
		return
	var old: Piece = _held
	var new_size: int = drop_timer.draw_swap(old.size)
	if new_size <= 0:
		_start_drop_timer(old.size, true)
		return
	var old_size: int = old.size
	_held = null
	old.visual.set_shake(0.0)
	old.visual.finish_pop()
	_effects.shrink_ghost(old.visual, old.position, balance.get_float("merge_shrink_time"))
	_pieces.remove_child(old)
	old.queue_free()
	var piece: Piece = _place_held(new_size)
	piece.visual.play_pop()
	_effects.swap_burst(piece.position, piece.radius_px)
	sound.play(SoundStub.CUE_DROP_SWAP)
	_haptic(balance.get_int("haptic_swap_ms"))
	drop_timer_swaps += 1
	_start_drop_timer(new_size, true)
	_timer_ring.flash()
	GameEvents.drop_timer_swapped.emit(old_size, new_size)


## A piece born in the pool (a merge): placed at `at`, so the interpolation is
## reset and it appears there instead of gliding in from the origin.
func _create_pool_piece(size: int, at: Vector2, velocity: Vector2) -> Piece:
	var piece: Piece = Piece.create(size, balance, layout, textures)
	piece.position = at
	_pieces.add_child(piece, true)
	piece.reset_physics_interpolation()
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
	# Every player merge feeds the wave meter; it adds nothing while frozen
	# (a sweep running). The merge that makes a blue whale is a player merge
	# and counts; the celebration it starts then freezes the meter.
	wave.record_merge()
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

## Input is locked and the drop timer is frozen (not stepped) for the
## celebration; the ring stays on screen at its fill.
func _start_whale_clear() -> void:
	state = State.CELEBRATING
	whale_clears += 1
	_drop_queued = false
	# A sweep cut short by a blue whale still used the meter; the meter does
	# not fill during the celebration (section 9).
	_end_sweep()
	wave.set_frozen(true)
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
	wave.set_frozen(false)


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


# --- Wave sweep (section 9, M2) ----------------------------------------------

## The Wave button was tapped. Only in play, not paused, not during a sweep,
## and only with a full meter. The wave runs left to right across the pool
## over `wave_sweep_s`; every plankton and shrimp (`wave_clears_sizes`) pops
## as the front passes its centre, for `wave_score_per_piece` each; then the
## meter resets. Drops are locked and the drop timer frozen meanwhile; the
## physics, the cooldown and the loss rule run as usual.
func request_wave() -> void:
	if state != State.PLAYING or _sweeping or get_tree().paused:
		return
	if not wave.begin_wave():
		return
	_sweeping = true
	_sweep_time = 0.0
	_drop_queued = false
	wave_sweeps += 1
	wave_pop_xs.clear()
	_sweep_view = ColorRect.new()
	_sweep_view.color = Effects.WAVE_COLOUR
	_sweep_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var foam: ColorRect = ColorRect.new()
	foam.color = WAVE_FOAM_COLOUR
	foam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sweep_view.add_child(foam)
	_effects.add_child(_sweep_view)
	_place_sweep_view()
	_sweep_view.reset_physics_interpolation()
	sound.play(SoundStub.CUE_TIDE_TURN)
	_haptic(balance.get_int("haptic_merge_ms"))


## True while a Wave sweep runs.
func is_sweeping() -> bool:
	return _sweeping


## The wave front's x in the pool, from the left wall to the right wall.
func _sweep_front_x() -> float:
	var progress: float = clampf(_sweep_time / balance.get_float("wave_sweep_s"), 0.0, 1.0)
	return lerpf(layout.left_x, layout.right_x, progress)


func _update_wave_sweep(delta: float) -> void:
	if not _sweeping:
		return
	var duration: float = balance.get_float("wave_sweep_s")
	_sweep_time = minf(_sweep_time + delta, duration)
	var front: float = _sweep_front_x()
	var clears: PackedInt32Array = balance.get_int_array("wave_clears_sizes")
	var passed: Array[Piece] = []
	for piece: Piece in _pool_pieces():
		if clears.has(piece.size) and piece.position.x <= front:
			passed.append(piece)
	passed.sort_custom(func(x: Piece, y: Piece) -> bool: return x.position.x < y.position.x)
	for piece: Piece in passed:
		_wave_pop(piece)
	_place_sweep_view()
	if _sweep_time >= duration:
		_end_sweep()


## Removes one plankton or shrimp with the merge pop effect and a score pop.
func _wave_pop(piece: Piece) -> void:
	var points: int = balance.get_int("wave_score_per_piece")
	var at: Vector2 = piece.position
	wave_pop_xs.append(at.x)
	piece.retire()
	_effects.merge_burst(at, piece.radius_px)
	_effects.shrink_ghost(piece.visual, at, balance.get_float("merge_shrink_time"))
	_effects.score_pop(at + Vector2(0.0, -piece.radius_px), points)
	sound.play_merge(piece.size, balance.max_size())
	_pieces.remove_child(piece)
	piece.queue_free()
	score.add(points)


## The water band trailing the front, from the left wall, over the pool walls.
func _place_sweep_view() -> void:
	if _sweep_view == null or not is_instance_valid(_sweep_view):
		return
	var front: float = _sweep_front_x()
	var left: float = maxf(layout.left_x, front - layout.px(WAVE_BAND_UNITS))
	_sweep_view.position = Vector2(left, layout.wall_top_y)
	_sweep_view.size = Vector2(maxf(front - left, 0.0), layout.floor_y - layout.wall_top_y)
	var foam: ColorRect = _sweep_view.get_child(0) as ColorRect
	var foam_width: float = minf(layout.px(WAVE_FOAM_UNITS), _sweep_view.size.x)
	foam.position = Vector2(_sweep_view.size.x - foam_width, 0.0)
	foam.size = Vector2(foam_width, _sweep_view.size.y)


## Ends a sweep (finished, or cut short by a blue whale, the loss, Restart or
## Home): the meter resets and drops unlock. The water band fades out.
func _end_sweep() -> void:
	if not _sweeping:
		return
	_sweeping = false
	wave.finish_wave()
	var view: ColorRect = _sweep_view
	_sweep_view = null
	if view != null and is_instance_valid(view) and not view.is_queued_for_deletion():
		var tween: Tween = view.create_tween()
		tween.tween_property(view, "modulate:a", 0.0, WAVE_FADE_S)
		tween.tween_callback(view.queue_free)


# --- Game over ---------------------------------------------------------------

func _start_game_over() -> void:
	state = State.SINKING
	_drop_queued = false
	_end_sweep()
	wave.set_frozen(true)
	drop_timer.stop()
	_timer_ring.detach()
	_set_lateral(0.0)
	_pool_view.set_tilt(0.0)
	_hud.show_tilt_buttons(false)
	sound.play(SoundStub.CUE_GAME_OVER)
	var sink: float = balance.get_float("game_over_sink_time")
	for piece: Piece in _all_pieces():
		piece.retire()
		piece.visual.set_shake(0.0)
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
		score.score, largest, merges, drops, drop_timer_swaps, tilt_seconds, whale_clears, ended)


## "Export log" (Settings, M1 developer section).
func export_log() -> void:
	playtest_log.export_log()


# --- Input -------------------------------------------------------------------

## Touch-down in the play area drops (section 4, "Tap to drop"). Drags and
## lifts do nothing: the drop is decided on touch-down.
##
## A touch that began on a control (Pause, a tilt button, an overlay button)
## belongs to that control. Godot's buttons take only the mouse event that is
## emulated from the first finger; the raw touch of every finger still falls
## through to here, so a raw touch is first checked against the touch-stopping
## controls on screen. A real mouse press (desktop) arrives here only when no
## control took it.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed and not control_under(touch.position):
			pointer_pressed(touch.position, touch.index)
	elif event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		if button.device == InputEvent.DEVICE_ID_EMULATION or button.button_index != MOUSE_BUTTON_LEFT:
			return
		if button.pressed:
			pointer_pressed(button.position, MOUSE_POINTER)


## A lift ends a finger wherever it is handled (a control may consume it
## before `_unhandled_input`), so the finger count is read here, before the GUI.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if not touch.pressed:
			pointer_released(touch.index)
	elif event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		if button.device == InputEvent.DEVICE_ID_EMULATION or button.button_index != MOUSE_BUTTON_LEFT:
			return
		if not button.pressed:
			pointer_released(MOUSE_POINTER)


## A counted finger touched down at `screen_position` (viewport coordinates).
## Public so a test or a harness can drive the game the way the touch events
## do. `pointer_id` is the touch index (the mouse is MOUSE_POINTER).
## - Only the first counted finger down can drop; a second one is ignored
##   until every counted finger has lifted (one-finger rule).
## - A Wave sweep locks drops: a tap during it drops nothing, now or later.
## - Taps are accepted only in play: in the celebration, the sink and after
##   Game Over nothing happens, now or on resume.
## - The HUD band above the playfield never drops; beside the pool or below
##   the floor does, with the x clamped.
## - During the cooldown the tap is kept and the latest x wins.
func pointer_pressed(screen_position: Vector2, pointer_id: int = 0) -> void:
	var first: bool = _counted_fingers.is_empty()
	_counted_fingers.erase(pointer_id)
	_counted_fingers.append(pointer_id)
	if not first:
		return
	if state != State.PLAYING or _sweeping:
		return
	if not in_play_area(screen_position):
		return
	var x: float = _to_world(screen_position).x
	if _held != null:
		_drop_held(x)
	elif balance.get_bool("drop_buffer_release"):
		_drop_queued = true
		_queued_drop_x = x


## The finger `pointer_id` lifted. Nothing drops on a lift.
func pointer_released(pointer_id: int = 0) -> void:
	_counted_fingers.erase(pointer_id)


## Counted fingers down right now (for tests).
func counted_fingers() -> int:
	return _counted_fingers.size()


## The play area is the whole screen below the HUD band (`hud_band_height`
## and the margin above the waiting piece); controls are excluded before a
## touch gets here (`control_under`).
func in_play_area(screen_position: Vector2) -> bool:
	return screen_position.y >= layout.playfield_top_y


## True when a visible control that stops the mouse (a button, an overlay's
## dim or panel) lies under `screen_position`, in viewport coordinates: the
## same test the GUI applies to a mouse press.
func control_under(screen_position: Vector2) -> bool:
	return _stopping_control_in(get_tree().root, screen_position)


static func _stopping_control_in(node: Node, point: Vector2) -> bool:
	var control: Control = node as Control
	if control != null:
		if not control.is_visible_in_tree():
			return false
		if control.mouse_filter == Control.MOUSE_FILTER_STOP and control.get_global_rect().has_point(point):
			return true
	elif node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return false
	elif node is CanvasLayer and not (node as CanvasLayer).visible:
		return false
	for child: Node in node.get_children():
		if _stopping_control_in(child, point):
			return true
	return false


func _to_world(screen_position: Vector2) -> Vector2:
	return _world.get_global_transform().affine_inverse() * screen_position


func _haptic(milliseconds: int) -> void:
	if settings.haptics and milliseconds > 0:
		Input.vibrate_handheld(milliseconds)
