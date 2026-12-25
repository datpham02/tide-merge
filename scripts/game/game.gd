extends Node2D
## The Tide Merge M1 game core (m1-design.md sections 2 to 8 and 11):
## pool, drop queue, tap to drop, the drop timer, merging, scoring, loss rule,
## blue whale clear, the Tilt and Tide twists, feel effects and the playtest
## log, and the M2 wave meter and special pieces (m2-design.md sections 5 and
## 6). Every number comes from `data/balance.json` through `Balance`.
## Screens talk to this scene only through the `GameEvents` autoload; the
## flow owner (`main.gd`) calls `prepare_game()`, `begin_play()` and
## `abandon_game()` for the main menu (section 10, revision 4).
## The M2 wiring (m2-design.md 2.3, 4.3, 4.4, 10.2 and 12, SOU-151): a lost or
## abandoned game pays its coins once through the power-ups' `Economy`, every
## creature entering the pool feeds the Ocean Book, a new entry queues its
## toast and `book_unlock`, and the log gets the M2 columns.
## Level mode (m3-design.md sections 2, 3.1, 4.3; SOU-160): `prepare_level()`
## starts an attempt of one level with its seed, mix, tide, tilt and drop
## timer, drives its `LevelRunner` (goal, drop budget, end window, win and
## fail, stars and coins) and the level clock, and emits the `level_*`
## signals below for the level HUD and overlays. The endless game
## (`prepare_game()`) is unchanged and puts back every endless value.

## MENU: no game exists (section 10, "Nothing runs on the menu"): no pieces,
## no timers, the world hidden. STARTING: a fresh game is built but the first
## waiting piece has not appeared yet (the 0.2 s menu-to-game transition);
## touches are ignored, nothing is stepped. LEVEL_CLEAR: the level win
## celebration (m3-design.md 7.5); input is locked and the level clock frozen.
## A finished level attempt (won or failed) then waits in GAME_OVER.
## REVIVING: a granted Revive or +5 drops brings the pool back (m4-design.md
## 6.4 to 6.6); input is locked and nothing is stepped until play resumes.
enum State { MENU, STARTING, PLAYING, CELEBRATING, SINKING, GAME_OVER, LEVEL_CLEAR, REVIVING }

## Level mode signals (m3-design.md 7.4 to 7.6), for the level HUD and the
## win and fail overlays (M3-09). None is emitted in the endless game.
## An attempt of `level_id` started (also on Try again and Restart).
signal level_started(level_id: String)
## The drops chip (2.3): drops left, and whether the chip is amber.
signal level_drops_changed(drops_left: int, warning: bool)
## The end window of 2.3 after the last drop: seconds left of `total`.
## Emitted when it starts and every play tick while it runs.
signal level_end_window_changed(seconds_left: float, total: float)
## The goal pill: Score gives the score, Make the largest creature made by a
## merge or a Pearl, Survive the drops made; `target` is the goal's number.
signal level_goal_progress(goal_type: String, value: int, target: int)
## The win celebration ended: the stars mask of this attempt, the bits saved
## for the first time, and the coins paid (saved at the start of the
## celebration). The runner (`level_runner`) holds the rest of 2.6.
signal level_won(level_id: String, stars: int, new_stars: int, coins: int)
## The fail sink or fade ended; `reason` is FAIL_PILE or FAIL_OUT_OF_DROPS.
signal level_failed(level_id: String, reason: String)
## The free assist Pop of 2.5 is (still) available in this attempt.
signal level_assist_changed(available: bool)
## The assist Pop was armed or disarmed by a tap on its slot (it is not a
## `PowerUps` arm: nothing is owned or spent).
signal assist_armed_changed(armed: bool)
## A level's gift piece (Pearl or Buoy, `special` is its code) just became the
## Next piece (m3-design.md 8.1): the HUD draws the ring and sparkle.
signal gift_in_next(special: int)
## The Ocean Current (m3-design.md section 4; SOU-163), for the arrow, the
## stream and the cues (M3-12, M3-14): the arrow appears (`direction` +1
## right, -1 left; `strength` 1 to 3; the gust starts in `seconds` of level
## time), the gust starts and ends, or a pending arrow or an active gust is
## cut (blue whale celebration, win, fail, Restart, leaving the level).
signal current_warning(direction: int, strength: int, seconds: float)
signal current_gust_started(direction: int, strength: int)
signal current_gust_ended
signal current_cancelled
## The hungry shark (m3-design.md 5.2; SOU-164): a visit's warning starts on
## `target` from `side` (-1 left wall, +1 right wall); the bite removed a
## piece at `at`; the visit was denied (the target was gone); the visit ended
## by itself or was cut (blue whale celebration, win, fail, Restart, leaving).
signal shark_warning(target: Piece, side: int, seconds: float)
signal shark_bit(at: Vector2)
signal shark_denied(at: Vector2)
signal shark_left
signal shark_cancelled
## E4 Plankton bloom (m5-design.md 3; SOU-184), for the chip, the glow and the
## cues (M5-11, M5-12): the glow starts (the effect in `seconds` of level
## time), the effect starts (for `seconds`), its last second begins, it ends.
## A merge scored the multiple: `points` (already multiplied) at `at`.
signal bloom_warning(seconds: float)
signal bloom_started(seconds: float)
signal bloom_ending(seconds: float)
signal bloom_ended
signal bloom_merge_scored(at: Vector2, points: int)
## E5 Slack water (m5-design.md 4; SOU-184), for the chip, the flat surface
## and the cue: the same four moments as the bloom. The tide line simply stops
## (no pause mark, Board 2026-12-09).
signal slack_warning(seconds: float)
signal slack_started(seconds: float)
signal slack_ending(seconds: float)
signal slack_ended

const FAIL_PILE: String = "pile"
const FAIL_OUT_OF_DROPS: String = "out_of_drops"

## Thickness of the invisible static pool shapes (pixels).
const WALL_THICKNESS: float = 200.0
## Pointer id of the desktop mouse in the finger count (touches use their index).
const MOUSE_POINTER: int = -1
## The Wave sweep's look (section 9, M2; SOU-149): a block of water inside the
## tank (`WaveSweepView`). Its front is the wave front; its trailing edge stays
## on the left wall until the block is WAVE_BAND_FRACTION of the pool's inner
## width wide (the first 30 % of the sweep), then trails the front at that
## width, so the block reaches the right wall as the sweep ends. It fades out
## over WAVE_FADE_S there. Cosmetic only.
const WAVE_BAND_FRACTION: float = 0.3
const WAVE_FADE_S: float = 0.15
const WAVE_SWEEP_VIEW_SCENE: PackedScene = preload("res://scenes/game/wave_sweep_view.tscn")
const CURRENT_VIEW_SCENE: PackedScene = preload("res://scenes/game/current_view.tscn")
const SHARK_VIEW_SCENE: PackedScene = preload("res://scenes/game/shark_view.tscn")
## The Buoy hop's arc (m2-design.md 9.1, cosmetic): the lifted piece's picture
## flies to the Next porthole, at the top right of the screen (fractions of the
## viewport width and of the HUD band height), over a curve that rises
## HOP_LIFT_UNITS above its start, and ends at HOP_END_SCALE of its size.
const HOP_TARGET_X: float = 0.86
const HOP_TARGET_Y: float = 0.5
const HOP_CONTROL_X: float = 0.3
const HOP_LIFT_UNITS: float = 10.0
const HOP_END_SCALE: float = 0.4
## The book unlock toast and its cue start this long after the merge's own
## sound (m2-design.md 4.4), in play time.
const BOOK_TOAST_DELAY_S: float = 0.25
## A second toast waits for the first to rise (0.25 s) and fade (0.2 s) on top
## of its `book_toast_s` hold (9.1), so a new one never cuts it short.
const BOOK_TOAST_IN_OUT_S: float = 0.45
## Under the test runner the shared economy uses this file instead of the
## player's `progress.cfg` (see `_isolate_progress_in_tests`).
const TEST_PROGRESS_PATH: String = "user://test_run_progress.cfg"

## True when the scene runs on its own (`scenes/game/game.tscn` with its
## placeholder HUD): a game starts in `_ready`. The flow owner sets it false
## before `_ready` (in its `_enter_tree`), so under `main.tscn` the scene waits
## on the menu until Play.
@export var autostart: bool = true

var balance: Balance
var settings: SettingsStore
var layout: PoolLayout
## The creature set the pieces draw: the equipped one, read again at every
## game and level start (m6-design.md 7.2, AC-18; never during a game, AC-13),
## Classic where its art is missing. Classic until the first start.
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
## The power-up tray's logic (m2-design.md section 3), shared with the tray.
var power_ups: PowerUps

var state: State = State.MENU
var merges: int = 0
var drops: int = 0
## Drop timer auto-drops this game (section 4, revision 6). An auto-drop is a
## drop, so it is in `drops` too. Always 0 with the timer off.
var auto_drops: int = 0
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
## Play time of the last auto-drop; a touch-down within
## `auto_drop_tap_guard_s` after it drops nothing and is not kept.
var _auto_drop_time: float = -INF
## The running mode's or level's drop timer override (section 4.1); empty for
## the normal game. Restart and Play again keep it; `prepare_game` sets it.
var _drop_timer_overrides: Dictionary = {}
## Pointer ids (touch index or MOUSE_POINTER) that are down and count for the
## one-finger rule. A finger that began on a control (Pause, a tilt button, an
## overlay button) is consumed by that control and never reaches this list.
var _counted_fingers: Array[int] = []
var _tilt_enabled: bool = false
var _tide_enabled: bool = false
var _stamina: float = 0.0
var _lateral_g: float = 0.0
var _default_gravity: float = 980.0
var _game_id: int = 0
var _shake_amplitude: float = 0.0
var _shake_tween: Tween = null
## How far the big merge shake draws the world from its nodes right now (px;
## zero when no shake runs). Only the picture moves (SOU-273); for tests.
var shake_offset: Vector2 = Vector2.ZERO
## Waves swept this game, and the pool x of every piece the last sweep removed,
## in the order it removed them (for tests).
var wave_sweeps: int = 0
var wave_pop_xs: Array[float] = []
## Special pieces (m2-design.md section 5) that entered the pool this game, by
## `SpecialPieces` code, and the pieces Buoys returned to the queue.
var specials_dropped: Dictionary = {}
var buoy_returns: int = 0
## A Wave sweep is running. It does not lock input or the drop timer (6.2).
var _sweeping: bool = false
## The running sweep is a bought Wave now: it leaves the meter alone (3.2).
var _sweep_bought: bool = false
var _sweep_time: float = 0.0
## The running sweep's points so far, and the sum of the spots above the
## removed pieces, for its one score pop with the total at the end (6.2, 9.1).
var _sweep_points: int = 0
var _sweep_pop_sum: Vector2 = Vector2.ZERO
## Instance ids of the pool pieces ahead of the front on the last sweep tick,
## and of every pool piece then: the front removes only pieces it passes, so
## one dropped behind it stays (6.2).
var _sweep_ahead: Dictionary = {}
var _sweep_seen: Dictionary = {}
var _sweep_view: WaveSweepView = null
## Shows the Ocean Book toast of a size: `func(size: int) -> bool`, false when
## it cannot show now (the hint pill wins, 4.4) so the toast waits. The flow
## owner binds the HUD's `show_book_toast`; unbound (the scene on its own),
## the cue plays without a toast.
var book_toast: Callable = Callable()
## The M2 results of this game (SOU-151): the coins paid for it (2.1, the
## Game Over "+N"), the book entries it unlocked in order and their coins
## (the Game Over book row), and the sweeps fired by the full meter.
var coins_earned: int = 0
var book_unlocks: Array[int] = []
var book_coins: int = 0
var waves_meter: int = 0
## The game's coins were paid (once per game: the loss pays at the start of
## the sink, so a Restart or Home in the sink pays nothing more).
var _coins_awarded: bool = false
## Toasts not shown yet, oldest first: {"size": int, "wait": float seconds}.
var _pending_toasts: Array[Dictionary] = []

## Level mode (m3-design.md). The levels (loaded on first use; tests may set
## their own), the running attempt (null in the endless game; kept after the
## attempt ends so the overlays can read it, until the menu or the next game),
## and the level clock of 4.3: play time since the attempt started, frozen
## in Pause, the background, every celebration and every sink.
var level_book: LevelBook = null
var level_runner: LevelRunner = null
var level_time: float = 0.0
## The M1 loss rule fired in this tick; the runner decides (a win beats it).
var _level_pile_lost: bool = false
## The last goal progress sent, so `level_goal_progress` fires on change only.
var _level_goal_sent: int = -1
## The level's events on the level clock (5.4) and its Ocean Current (4);
## the current is off in the endless game and in a level without one.
var events: EventScheduler
var current: CurrentField
## Some pool piece may still hold a current push (cleared once at gust end).
var _current_pushing: bool = false
## The arrow band and the stream on screen (7.4, 8.1), driven by `current`.
var current_view: CurrentView = null
## The level's hungry shark (5.2), off in the endless game and in a level
## without one, and its silhouette, marker and bite on screen.
var shark: SharkEvent
var shark_view: SharkView = null
## The level's Plankton bloom and Slack water (m5-design.md 3 to 5), off in
## the endless game and in a level without them. `_bloom_doubles` is the
## bloom effect as it was at the start of this physics frame (the state of
## the previous events step): the merges resolved in the frame use it (3.2).
var bloom: BloomEvent
var slack: SlackEvent
var _bloom_doubles: bool = false
## The bloom glow and motes on screen (8.1), under the pieces; the slack's
## flat surface and calm wash are drawn by the pool view.
var bloom_view: BloomView = null
## Level time of the last `bloom_merge` cue: at most one per 0.1 s (8.3).
var _bloom_merge_cue_at: float = -INF

## Limit-line warnings that started in this game or attempt (m3 11.1).
var warnings: int = 0
## The win's `level_clear` and its haptic wait while `whale_chord` sounds
## (m3-audio-spec 4.3); dropped when the attempt is left first.
var _level_clear_cue_pending: bool = false
## The finished attempt (won or failed), for the overlays (`level_result()`).
var _level_result: Dictionary = {}
## The ids that M3 log rows list in `rules` (11.1): the rules of 3.1, not a gift.
const LOG_RULES: Array[String] = [ProgressStore.RULE_TIDE, ProgressStore.RULE_CURRENT, ProgressStore.RULE_TILT, ProgressStore.RULE_TIMER, ProgressStore.RULE_SHARK]

## M4 Revive and +5 drops (m4-design.md 6.4 to 6.6, 10; SOU-180).
## The end screen closes over this long before the pieces float back (6.4 step 2).
const REVIVE_SCREEN_CLOSE_S: float = 0.2
## Under Reduce Motion the float-back is a plain fade of this long (11.1).
const REVIVE_REDUCED_FADE_S: float = 0.2
## +5 drops: the overlay fades out and the pool fades back in over this long (6.6).
const EXTRA_DROPS_FADE_S: float = 0.3
## The `ui_tap` pitch of a granted +5 drops (m4 audio spec 4.1).
const EXTRA_DROPS_CUE_PITCH: float = 1.4

## Revives and +5 drops taken in this game or attempt (the log's `revives`,
## `extra_drops`; 6.2 caps of 1 per game / attempt).
var revives: int = 0
var extra_drops_used: int = 0
## Watch buttons drawn on this game's end screens, taps on them that started an
## ad, and rewards granted (the log's `ad_offers`, `ad_taps`, `ad_rewards`).
var ad_offers: int = 0
var ad_taps: int = 0
var ad_rewards: int = 0
## Coins of the M2 formula already paid for this endless game (a revived game
## pays only the difference at its final end, 6.4).
var coins_paid: int = 0
## How the game or attempt ended now (`FAIL_PILE`, `FAIL_OUT_OF_DROPS`, "").
var _end_cause: String = ""
## The end screen may draw a Revive or +5 drops row: the log line waits and
## the pool is kept (hidden) for the reward.
var _end_offer_open: bool = false
## The `ended` value of the log line held back by the log rule of 6.4 ("" none).
var _log_pending: String = ""
## The best saved at a Game Over with a row possible waits to be announced to
## the leaderboard (`GameEvents.best_saved`) until the screen is left (m4 5.2).
var _best_submit_pending: bool = false
## Each piece's physics at the loss, by instance id, to bring it back as it was.
var _retired_state: Dictionary = {}
## SOU-252 (phase4-effects.md part 9): the sink wash's fade on the pool view.
var _sink_wash_tween: Tween = null
## SOU-252 (part 12): the drop trail's layer, under `%Pieces`.
var _trail_layer: Node2D = null

@onready var _world: Node2D = %World
@onready var _pool_view: PoolView = %PoolView
## The living background behind the pool drawing (SOU-194): the scene of the
## running tier, the standard scene in the endless game and the menu.
@onready var _pool_background: PoolBackground = %PoolBackground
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
	events = EventScheduler.new(balance)
	current = CurrentField.new(balance)
	current.current_warning.connect(current_warning.emit)
	current.current_gust_started.connect(current_gust_started.emit)
	current.current_gust_ended.connect(current_gust_ended.emit)
	current.current_cancelled.connect(current_cancelled.emit)
	_add_current_view()
	shark = SharkEvent.new(balance)
	shark.is_claimed = func(piece: Piece) -> bool: return merge_rules.is_consumed(piece.get_instance_id())
	_add_shark_view()
	bloom = BloomEvent.new(balance)
	bloom.bloom_warning.connect(_on_bloom_warning)
	bloom.bloom_started.connect(bloom_started.emit)
	bloom.bloom_ending.connect(bloom_ending.emit)
	bloom.bloom_ended.connect(bloom_ended.emit)
	slack = SlackEvent.new(balance)
	_add_m5_views()
	slack.slack_warning.connect(_on_slack_warning)
	slack.slack_started.connect(slack_started.emit)
	slack.slack_ending.connect(slack_ending.emit)
	slack.slack_ended.connect(slack_ended.emit)
	wave = WaveMeter.shared()
	wave.wave_requested.connect(request_wave)
	power_ups = PowerUps.shared()
	_isolate_progress_in_tests()
	power_ups.meter = wave
	power_ups.can_sweep = has_sweep_targets
	power_ups.armed.connect(_on_power_up_armed)
	power_ups.cancelled.connect(_on_power_up_cancelled)
	power_ups.target_rejected.connect(_on_power_up_target_rejected)
	power_ups.wave_now_requested.connect(start_wave_now)
	power_ups.used.connect(_on_power_up_used)
	score.score_changed.connect(_on_score_changed)
	get_tree().debug_collisions_hint = settings.debug_physics
	_add_trail_layer()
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
	# The end screens hand a granted Revive or +5 drops to this game (6.4).
	Revive.host = self
	if autostart:
		_start_game()
	else:
		_enter_menu()


func _exit_tree() -> void:
	if Revive.host == self:
		Revive.host = null
	_set_lateral(0.0)
	if power_ups != null:
		power_ups.set_enabled(false)
		power_ups.set_sweeping(false)


## The app went to the background: a running game pauses; the menu stays as
## it is (no Pause overlay, section 10). The best score is saved so Android
## killing the app never loses it. Closing the app mid-game logs a `quit`.
## Neither pays coins: a game the system ends pays nothing (m2-design.md 2.3);
## the book counts so far are saved (10.2).
func _notification(what: int) -> void:
	# A level attempt never changes the endless best (m3-design.md 2.6); one
	# running when the app closes is logged `quit` like an endless game.
	if what == NOTIFICATION_APPLICATION_PAUSED:
		if state == State.PLAYING or state == State.CELEBRATING:
			_set_paused(true)
		if score != null and not in_level_mode():
			score.save_best()
			# The leaderboard submits at the background too (m4 5.2), but a game
			# rescued by a revive submits at its final end only (AC-51).
			if not (revives > 0 and _is_running()):
				_best_saved()
		_save_book_counts()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		if _is_running():
			_log_game(PlaytestLog.END_QUIT)
		if not in_level_mode():
			score.save_best()
		_save_book_counts()


## The drop trail's layer (part 12): a Node2D right under `%Pieces`, so the
## trail is drawn behind every piece and over the water.
func _add_trail_layer() -> void:
	_trail_layer = Node2D.new()
	_trail_layer.name = "DropTrail"
	_world.add_child(_trail_layer)
	_world.move_child(_trail_layer, _pieces.get_index())
	_effects.trail_layer = _trail_layer


## The sink wash (part 9) goes to `to` over `seconds` (at once when 0).
func _fade_sink_wash(to: float, seconds: float) -> void:
	if _sink_wash_tween != null and _sink_wash_tween.is_valid():
		_sink_wash_tween.kill()
	_sink_wash_tween = null
	if seconds <= 0.0:
		_pool_view.set_sink_wash(to)
		return
	_sink_wash_tween = create_tween()
	_sink_wash_tween.tween_method(_pool_view.set_sink_wash, _pool_view.sink_wash(), to, seconds)


# --- Layout ------------------------------------------------------------------

func _apply_layout() -> void:
	_build_layout(get_viewport_rect().size)


func _build_layout(viewport_size: Vector2) -> void:
	layout = PoolLayout.new(balance, viewport_size)
	_pool_background.setup(layout)
	_pool_background.surface_source = _pool_view.surface_angle_deg
	_pool_view.draws_scene = false
	_pool_view.setup(layout, balance)
	_limit_line.setup(layout, balance)
	_timer_ring.setup(drop_timer, balance, layout)
	_effects.setup(balance, layout)
	if current_view != null:
		current_view.setup(layout, balance)
	if shark_view != null:
		shark_view.setup(layout, balance)
	if bloom_view != null:
		bloom_view.setup(layout, balance)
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

## A full fresh game that starts at once (standalone scene, Restart, Play
## again). Restart keeps the running mode's drop timer override. In level
## mode it is a new attempt of the same level, with the same seed (2.5).
func _start_game() -> void:
	if in_level_mode():
		if not prepare_level(level_runner.level_id):
			return
	else:
		prepare_game(_drop_timer_overrides)
	begin_play()


## Builds a fresh game (section 10, "Play": the same as Restart, a full reset)
## without its first waiting piece: score 0, opening sequence, full timers,
## tide at its start, the settings as they are now. The flow owner calls this
## when Play is pressed and `begin_play()` when the 0.2 s transition ends; in
## between the state is STARTING and touches drop nothing.
##
## `drop_timer_overrides` is the one place a mode or level turns the drop
## timer on (m1-design.md section 4.1): `{"drop_timer_enabled": true}` and
## optionally `"drop_timer_s": 4.0`. Empty (the default, the normal game)
## uses `data/balance.json`, where the timer is off, so a normal game never
## inherits a level's timer. A rejected override (unknown key, or a
## `drop_timer_s` not above `drop_timer_warn_s` and `auto_drop_resume_min_s`)
## is reported and the game runs with the data file's values.
func prepare_game(drop_timer_overrides: Dictionary = {}) -> void:
	_leave_level_mode()
	_pool_background.set_tier(PoolBackground.STANDARD)
	_apply_drop_timer_overrides(drop_timer_overrides)
	_drop_timer_overrides = drop_timer.get_overrides()
	# A release build plays the endless game as variant None (m3 6.3).
	_tilt_enabled = settings.tilt_enabled()
	_tide_enabled = settings.tide_enabled()
	_reset_game(settings.effective_variant())


## Builds an attempt of level `id` like `prepare_game()` builds a game (the
## flow owner then calls `begin_play()`): the level's seeded queue with its
## mix and gifts, its tide preset, Tilt on or off, its drop timer (or none),
## then the runner's start write (attempt count, rule flags, the assist).
## The Settings variant is ignored. Does not check that the level is open
## (the flow owner does). False, with an error, for an unknown or rejected
## level or with no economy; nothing changes then.
func prepare_level(id: String) -> bool:
	var bank: Economy = economy()
	if bank == null:
		push_error("Game: no economy, level %s cannot start" % id)
		return false
	var runner: LevelRunner = LevelRunner.new(levels(), id, bank.store, bank, balance)
	if not runner.is_valid():
		push_error("Game: level %s is unknown or rejected by the data checks" % id)
		return false
	_leave_level_mode()
	level_runner = runner
	_pool_background.set_tier(PoolBackground.tier_for(runner.is_event, runner.tier, runner.band))
	var row: Dictionary = runner.row
	tide.configure(level_book.tide_preset(row))
	_apply_drop_timer_overrides(DropTimer.level_overrides(LevelBook.timer_s(row)))
	_tilt_enabled = LevelBook.has_tilt(row)
	_tide_enabled = LevelBook.has_tide(row)
	current.configure(row.get("current"))
	shark.configure(row.get("shark"))
	bloom.configure(row.get("bloom"))
	slack.configure(row.get("slack"))
	_reset_game(level_variant())
	runner.start()
	level_started.emit(id)
	_emit_level_drops()
	_level_goal_sent = -1
	_emit_level_goal()
	_set_assist_available(runner.assist_available())
	return true


## The levels, loaded from `data/levels.json` on first use.
func levels() -> LevelBook:
	if level_book == null:
		level_book = LevelBook.load_default(balance)
	return level_book


## True while the game is a level attempt (also in its celebration, sink and
## after it ended, until the menu or an endless game).
func in_level_mode() -> bool:
	return level_runner != null


## True when a level attempt has ended (won or failed) and its result waits.
func level_over() -> bool:
	return in_level_mode() and state == State.GAME_OVER


## The twist variant a level amounts to (Tilt, Tide, both or none), for
## `game_started` and the screens; levels ignore the Settings variant (6.3).
func level_variant() -> String:
	if _tilt_enabled and _tide_enabled:
		return SettingsStore.VARIANT_BOTH
	if _tilt_enabled:
		return SettingsStore.VARIANT_TILT
	if _tide_enabled:
		return SettingsStore.VARIANT_TIDE
	return SettingsStore.VARIANT_NONE


## Try again (fail overlay), Restart (Pause in a level): a new attempt of the
## same level, at once, with the same seed. Does nothing outside level mode.
func retry_level() -> void:
	if in_level_mode():
		restart()


## Back to the endless values after a level (3.1, 2.9): the data file's tide,
## the endless drop timer override, the unseeded queue with the data file's
## weights, the saved best score. An attempt still running is abandoned with
## no write (`LevelRunner.quit`).
func _leave_level_mode() -> void:
	if level_runner == null:
		return
	level_runner.quit()
	level_runner = null
	level_time = 0.0
	_level_pile_lost = false
	_cancel_events()
	current.configure(null)
	shark.configure(null)
	bloom.configure(null)
	slack.configure(null)
	_bloom_doubles = false
	events.clear()
	tide.configure()
	queue.clear_level_stream()
	_apply_drop_timer_overrides(_drop_timer_overrides)
	score.load_best()


func _apply_drop_timer_overrides(overrides: Dictionary) -> void:
	var problem: String = drop_timer.set_overrides(overrides)
	if not problem.is_empty():
		push_error("Game: drop timer override rejected: %s" % problem)
		drop_timer.set_overrides({})


## The full reset shared by a game and a level attempt; `_tilt_enabled` and
## `_tide_enabled` are already set, and `variant` goes to `game_started`.
## Reads the equipped creature set (every mode, m6 7.2) from the game's
## progress store, else the saved file, for the pieces of the game starting
## now and the Next preview. Keeps the loader, and its cache (AC-32), when the
## set is unchanged.
func _refresh_creature_set() -> void:
	var bank: Economy = economy()
	var store: ProgressStore = bank.store if bank != null and bank.store != null else Skins.from_saved_progress().store
	var equipped: CreatureTextures = CreatureTextures.for_set(store.equipped_skin(SkinCatalog.CATEGORY_CREATURE_SET), store.skin_catalog())
	if equipped.set_id == textures.set_id:
		return
	textures = equipped
	_hud.setup(balance, textures, layout, settings)


func _reset_game(variant: String) -> void:
	_game_id += 1
	get_tree().paused = false
	sound.stop_game_effects()
	_clear_pieces()
	_refresh_creature_set()
	_end_sweep()
	for child: Node in _effects.get_children():
		child.queue_free()
	_effects.stop_trail()
	_fade_sink_wash(0.0, 0.0)
	_limit_line.reduce_motion = CurrentView.system_reduce_motion()
	wave.reset()
	wave_sweeps = 0
	state = State.STARTING
	power_ups.new_game()
	_sync_power_ups()
	_world.visible = true
	_level_clear_cue_pending = false
	_level_result = {}
	warnings = 0
	if in_level_mode():
		# The level's seed, mix, gifts and specials switch (2.7, 2.8).
		level_runner.configure_queue(queue)
	else:
		queue.set_specials_enabled(balance.get_bool("specials_enabled"))
		queue.reset()
	specials_dropped.clear()
	buoy_returns = 0
	_reset_m2_results()
	_reset_m4_results()
	merge_rules.clear()
	loss.reset()
	tilt.reset()
	score.start_game()
	play_time = 0.0
	tide_time = 0.0
	level_time = 0.0
	_level_pile_lost = false
	# A gust of the previous attempt is cut; the level's grid starts again.
	_cancel_events()
	current.reset()
	current_view.clear()
	shark.reset()
	shark_view.clear()
	# A bloom or slack of the previous attempt ends with no signal (m5 3.3).
	bloom.reset()
	slack.reset()
	_bloom_doubles = false
	_bloom_merge_cue_at = -INF
	events.clear()
	current.schedule_on(events)
	shark.schedule_on(events)
	bloom.schedule_on(events)
	slack.schedule_on(events)
	merges = 0
	drops = 0
	auto_drops = 0
	whale_clears = 0
	tilt_seconds = 0.0
	_cooldown = 0.0
	_spawned = 0
	_drop_queued = false
	_auto_drop_time = -INF
	_counted_fingers.clear()
	_queued_drop_x = layout.centre_x
	_stamina = balance.get_float("tilt_stamina_s")
	# The world node never moves (SOU-273); a shake of the last game ends here.
	_stop_shake()
	_world.reset_physics_interpolation()
	_update_line_height()
	_limit_line.set_warning(false)
	GameEvents.warning_changed.emit(false)
	_set_lateral(0.0)
	_pool_view.set_tilt(0.0)
	# Tilt is phone motion only (Board 2026-12-06): no tilt buttons anywhere.
	if _tilt_enabled and balance.get_bool("tilt_calibrate_on_start"):
		_calibrate()
	_hud.show_recalibrate(_tilt_enabled)
	GameEvents.game_started.emit(variant, SettingsStore.TILT_MOTION)
	# The HUD shows the piece after the first waiting one from the first frame.
	GameEvents.next_changed.emit(queue.after_next())


## The prepared game goes live: the first waiting piece appears and the game
## accepts taps from this frame on (section 10, "Play").
func begin_play() -> void:
	if state != State.STARTING:
		return
	state = State.PLAYING
	# Power-ups work from the first frame of a game (3.2); the counts are read
	# again in case the Shop changed them.
	_sync_power_ups()
	power_ups.refresh_counts()
	_spawn_held()


## Restart from any game state (Pause "Restart", Game Over "Play again", key
## R). On the menu there is no game to restart and nothing starts: a game is
## created only by Play (section 10, "Launch"); during the Play transition a
## game is already starting.
func restart() -> void:
	if state == State.MENU or state == State.STARTING:
		return
	# Play again / Try again leave the end screen: a held log line is written (6.4).
	if state == State.GAME_OVER or state == State.SINKING:
		_flush_end_log()
	if in_level_mode():
		# A level is restarted with its seed: a running attempt is abandoned
		# with no write and no coins, a finished one keeps its result (2.5).
		# The abandoned one is logged `quit` (7.8, 11.1); a finished one was
		# logged when it ended. A revive on its way counts as running.
		if _is_running():
			_log_game(PlaytestLog.END_QUIT)
		level_runner.quit()
		_start_game()
		return
	if _is_running():
		# An abandoned game pays its coins of this moment (m2-design.md 2.3).
		_award_coins()
		_log_game(PlaytestLog.END_QUIT)
		score.save_best()
		_best_saved()
	elif state == State.SINKING:
		# The loss is certain (and already paid); the sink is just cut short.
		score.save_best()
		_best_saved()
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
	# Home, Levels or Back leave the end screen: a held log line is written (6.4).
	if state == State.GAME_OVER or state == State.SINKING:
		_flush_end_log()
	if in_level_mode():
		# Leaving a level (Levels from Pause, or from an overlay): no coins, no
		# best score, no write for a running attempt (2.5, 7.8); a running one
		# is logged `quit` (11.1), a finished one was logged when it ended.
		if _is_running():
			_log_game(PlaytestLog.END_QUIT)
		level_runner.quit()
	elif _is_running():
		# Home pays the coins of this moment, once (m2-design.md 2.3).
		_award_coins()
		_log_game(PlaytestLog.END_QUIT)
		score.save_best()
		_best_saved()
	elif state == State.SINKING:
		score.save_best()
		_best_saved()
		_log_game(PlaytestLog.END_LOSS)
	_enter_menu()


## The menu state: no pieces, no timers, no warning, no tilt, the world
## hidden. Any sink or celebration still awaiting its timer sees a new game
## id and stops. Resumes the tree if it was paused and tells the screens.
func _enter_menu() -> void:
	_leave_level_mode()
	_pool_background.set_tier(PoolBackground.STANDARD)
	_game_id += 1
	var was_paused: bool = get_tree().paused
	get_tree().paused = false
	sound.stop_game_effects()
	_clear_pieces()
	_end_sweep()
	for child: Node in _effects.get_children():
		child.queue_free()
	_effects.stop_trail()
	_fade_sink_wash(0.0, 0.0)
	wave.reset()
	state = State.MENU
	# A toast still waiting is dropped with its game (4.4).
	_pending_toasts.clear()
	power_ups.new_game()
	_sync_power_ups()
	_drop_queued = false
	_counted_fingers.clear()
	_cooldown = 0.0
	loss.reset()
	_limit_line.set_warning(false)
	GameEvents.warning_changed.emit(false)
	_set_lateral(0.0)
	_pool_view.set_tilt(0.0)
	_stop_shake()
	_level_clear_cue_pending = false
	_level_result = {}
	current_view.clear()
	shark_view.clear()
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


## Pause freezes physics, the loss timer, the tide and the drop timer (the
## whole tree stops). A tap kept during the cooldown is thrown away; fingers
## down at that moment are forgotten, because their lifts are never seen.
func _set_paused(paused: bool) -> void:
	# The short revive sequence (m4 6.4: about 1.4 s, input locked) is not paused:
	# its end screen is still fading out, so Pause would have no screen.
	if state == State.GAME_OVER or state == State.MENU or state == State.STARTING or state == State.REVIVING:
		return
	_drop_queued = false
	_counted_fingers.clear()
	if get_tree().paused == paused:
		return
	get_tree().paused = paused
	# The Pause screen covers a still world: a running shake ends (SOU-273).
	if paused:
		_stop_shake()
	# A sounding gust stops at once and is not resumed (m3-audio-spec 3.2);
	# the arrow and the gust freeze with the tree.
	if paused and current.enabled:
		sound.stop(SoundStub.CUE_CURRENT_GUST)
	# Pause cancels an arm (3.5); the tray does nothing under the overlay.
	_sync_power_ups(PowerUps.CancelReason.PAUSE)
	if not paused and _tilt_enabled and balance.get_bool("tilt_calibrate_on_start"):
		_calibrate()
	# Resume (also after the background or Settings from Pause): the waiting
	# piece gets at least `auto_drop_resume_min_s` (section 4).
	if not paused:
		drop_timer.resume()
	GameEvents.pause_state_changed.emit(paused)


func _calibrate() -> void:
	tilt.calibrate(TiltController.roll_from_accelerometer(Input.get_accelerometer()))


## The twist variant restarts the running endless game (Pause > Settings, a
## debug build). From the menu there is no game: nothing starts, the next Play
## uses the new value (section 10, "Settings from the menu").
## In a level the variant has no effect (m3-design.md 6.3); in a release build
## it never reaches the game (the endless game is always None).
func _on_setting_changed(key: String) -> void:
	if key == SettingsStore.KEY_VARIANT:
		if not in_level_mode() and settings.debug_build:
			restart()
	elif key == SettingsStore.KEY_DEBUG_PHYSICS:
		get_tree().debug_collisions_hint = settings.debug_physics


# --- Per-frame ---------------------------------------------------------------

func _physics_process(delta: float) -> void:
	# A win's `level_clear` waiting for `whale_chord` to stop (m3-audio-spec 4.3).
	if _level_clear_cue_pending:
		_play_level_clear_when_free()
	# The merges of this frame double when it starts with the effect on (m5 3.2).
	_bloom_doubles = bloom.is_active()
	if state == State.PLAYING:
		play_time += delta
		# The level clock runs in play only (4.3).
		if in_level_mode():
			level_time += delta
		wave.step(delta)
		_update_power_ups(delta)
		_update_wave_sweep(delta)
		_update_tilt(delta)
		_update_tide(delta)
		_scan_resting_contacts()
		# After the normal merges, so a normal merge claimed in this step wins
		# over a Pearl (5.3 rule 5).
		_update_specials(delta)
		# Section 4 frame order: taps and power-up use (input, before this
		# step), then the loss check, then the drop timer. A loss in this tick
		# ends the game and no auto-drop follows.
		_update_loss(delta)
		if state != State.PLAYING:
			return
		# A level: the goal, then the loss, then the end window (m3 2.2).
		if in_level_mode():
			_step_level(delta)
			if state != State.PLAYING:
				return
			# Events come after the goal and loss checks (5.4 frame order).
			_update_events(delta)
		# The timer steps before the cooldown, so a piece that appears in this
		# tick starts its timer at full and loses nothing in the same tick.
		_update_drop_timer(delta)
		_update_cooldown(delta)
		_update_book_toasts(delta)
	elif state == State.CELEBRATING:
		play_time += delta
		_set_lateral(0.0)
		_pool_view.set_tilt(0.0)


## Tilt is phone motion only (Board 2026-12-06): the accelerometer's roll is
## the only tilt input; there is no button or key path.
func _update_tilt(delta: float) -> void:
	if not _tilt_enabled:
		return
	var raw: float = TiltController.roll_from_accelerometer(Input.get_accelerometer())
	var fraction: float = tilt.step_motion(raw, delta)
	if tilt.is_tilting(raw - tilt.calibration_deg):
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


## The tide clock runs in play, except during a Slack water effect (m5 4.2):
## the line then holds the height it had at the effect's start and goes on
## from the same phase after it, with no jump.
func _update_tide(delta: float) -> void:
	if not _tide_enabled or slack.holds_tide():
		return
	var previous: float = tide_time
	tide_time += delta
	_update_line_height()
	if tide.turned_between(previous, tide_time):
		sound.play(SoundStub.CUE_TIDE_TURN)
		# Part 7.3: the indicator's accent (the arrow already flipped above).
		_limit_line.turned()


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
	# A level out of drops: no new waiting piece; the end of this cooldown
	# starts the end window (m3 2.3).
	if in_level_mode() and not level_runner.can_drop():
		var was_running: bool = level_runner.end_window_running()
		level_runner.cooldown_ended()
		if not was_running and level_runner.end_window_running():
			_emit_level_end_window()
		return
	_spawn_held()


## The drop timer counts only here: in play, with a waiting piece. Pause,
## Settings, the app background, the celebration and the sink never reach
## this, so the timer freezes and continues from the remaining time (at
## least `auto_drop_resume_min_s`, see `DropTimer.resume`). A Wave sweep and
## an armed power-up do not touch it (section 4, "Other states"). With the
## timer off (the shipped data) it never runs, so nothing happens here.
func _update_drop_timer(delta: float) -> void:
	if _held == null or not drop_timer.is_running():
		return
	var ticks: int = drop_timer.step(delta)
	for _tick: int in ticks:
		sound.play(SoundStub.CUE_TIMER_TICK)
	if drop_timer.is_warning():
		var amplitude: float = layout.px(balance.get_float("drop_timer_shake_units"))
		var hz: float = balance.get_float("drop_timer_shake_hz")
		_held.visual.set_shake(amplitude * sin(TAU * hz * drop_timer.warning_elapsed()))
	if drop_timer.is_expired():
		_auto_drop_held()


func _update_loss(delta: float) -> void:
	var any_counted: bool = false
	for piece: Piece in _pool_pieces():
		if loss.counts(piece.centre_height(layout), piece.speed_units(layout), piece.seconds_since_drop(play_time), line_height, _loss_excluded(piece)):
			any_counted = true
			break
	var was_warning: bool = loss.warning_active
	# A current gust and its settle grace freeze the timer (m3 4.2).
	var lost: bool = loss.step(delta, any_counted, current.freezes_loss())
	if loss.warning_active != was_warning:
		_limit_line.set_warning(loss.warning_active)
		GameEvents.warning_changed.emit(loss.warning_active)
		# The first pulse sounds when the warning starts (0.5 s over the line);
		# the line's `pulsed` adds one every 0.5 s after it (audio spec 3.3).
		if loss.warning_active:
			sound.play(SoundStub.CUE_PULSE)
			warnings += 1
			# ★ Calm water is lost once a warning starts (m3 2.4).
			if in_level_mode():
				level_runner.report_warning_started()
	if lost:
		if in_level_mode():
			# The runner decides in `_step_level`: a goal met this frame wins.
			_level_pile_lost = true
		else:
			_start_game_over()


## The loss rule never counts a lifted piece, the Buoy riding with it, or a
## special that is going away (m2-design.md 5.2, AC-37).
static func _loss_excluded(piece: Piece) -> bool:
	return piece.is_lifted or piece.buoy_target != null or piece.is_fading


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
## in this same frame, so its drop timer never visibly runs. A special piece
## (m2-design.md 5.1) waits with no drop timer at all.
func _spawn_held() -> void:
	var code: int = queue.take()
	_spawned += 1
	var piece: Piece = _place_held(code)
	piece.is_returned = queue.took_returned()
	# The HUD previews the piece after the waiting one (section 4). In a level
	# whose budget ends with this piece Next is an empty porthole (m3 2.3).
	GameEvents.next_changed.emit(SpecialPieces.NONE if _level_last_piece(piece) else queue.next())
	if not _level_last_piece(piece):
		_announce_gift_in_next()
	var past_opening: bool = _spawned > balance.get_int_array("opening_sequence").size()
	_start_drop_timer(piece.size, past_opening)
	if _drop_queued:
		_drop_queued = false
		_drop_held(_queued_drop_x)


## Creates the waiting piece of queue `code` (a creature size or a special's
## code) at the top centre, frozen. Placed, not moved: with physics
## interpolation on, the interpolation is reset so the piece shows at the top
## centre at once instead of gliding there.
func _place_held(code: int) -> Piece:
	var piece: Piece = Piece.create_from_code(code, balance, layout, textures)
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
	if in_level_mode() and not level_runner.record_drop(_held.is_returned):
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
	# Part 12: the Classic drop trail while a creature falls (never a special).
	if not piece.is_special():
		_effects.start_trail(piece, piece.radius_px)
	drops += 1
	if piece.is_special():
		specials_dropped[piece.special] = int(specials_dropped.get(piece.special, 0)) + 1
	else:
		score.record_size(piece.size)
		# A dropped creature enters the pool (4.3); a special never counts.
		_enter_pool(piece.size)
	_cooldown = balance.get_float("drop_cooldown_max")
	sound.play(SoundStub.CUE_DROP)
	_haptic(balance.get_int("haptic_drop_ms"))
	if in_level_mode():
		_emit_level_drops()
		_emit_level_goal()


func _on_dropped_landed(piece: Piece) -> void:
	# The next piece appears on first contact or after the cooldown, whichever is first.
	_cooldown = 0.0
	# Part 12: the trail stops and the landing bubbles leave the contact.
	_effects.stop_trail(piece)
	if state == State.PLAYING and is_instance_valid(piece) and not piece.is_queued_for_deletion():
		_effects.landing_bubbles(piece.position, piece.radius_px)


## The drop timer ran out (section 4, "What happens at zero", revision 6):
## the game drops the waiting piece at the pool centre (`pool_width` / 2,
## through the same wall clamp as a tap). It is a normal drop in every way:
## `_drop_held` gives it the cooldown, `drops`, the largest-creature update,
## `drop_exempt_time`, the `drop` cue and the 15 ms drop haptic. On top: the
## ring flashes white for 0.1 s and hides, `auto_drops` rises, and the tap
## guard starts. The piece is never changed.
func _auto_drop_held() -> void:
	if _held == null or state != State.PLAYING:
		return
	var piece: Piece = _held
	_drop_held(layout.units_to_x(balance.get_float("pool_width") * 0.5))
	if _held != null:
		return
	_timer_ring.flash_and_hide(piece)
	auto_drops += 1
	_auto_drop_time = play_time


## A piece born in the pool (a merge): placed at `at`, so the interpolation is
## reset and it appears there instead of gliding in from the origin. `code` is
## a creature size, or a special's code (tests place specials this way).
func _create_pool_piece(code: int, at: Vector2, velocity: Vector2) -> Piece:
	var piece: Piece = Piece.create_from_code(code, balance, layout, textures)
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
		if not piece.contact_monitor or piece.is_special() or merge_rules.is_consumed(piece.get_instance_id()):
			continue
		for body: Node2D in piece.get_colliding_bodies():
			if _try_merge_pair(piece, body as Piece):
				break


## Claims the pair for one merge when both are equal free creatures in the
## pool (not waiting, not lifted by a Buoy, not going away; a special never
## merges this way) and neither is already part of a merge; the merge itself
## runs deferred, after the physics callback.
func _try_merge_pair(piece: Piece, partner: Piece) -> bool:
	if partner == null or not piece.is_free_creature() or not partner.is_free_creature():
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
	if state != State.PLAYING or not a.is_free_creature() or not b.is_free_creature():
		return
	_complete_merge(a, b, merge_rules.result_size(a.size))


## A Pearl merge (m2-design.md 5.3), claimed in `_update_pearl`: the Pearl and
## the creature become the creature's next size, exactly like a normal merge.
func _pearl_merge(pearl: Piece, creature: Piece) -> void:
	if not is_instance_valid(pearl) or not is_instance_valid(creature):
		return
	merge_rules.release(pearl.get_instance_id())
	merge_rules.release(creature.get_instance_id())
	if state != State.PLAYING or pearl.is_fading or pearl.is_queued_for_deletion() or not creature.is_free_creature():
		return
	_complete_merge(pearl, creature, merge_rules.result_size(creature.size))


## Removes `a` and `b` and creates `new_size` at their midpoint with the
## normal score, feedback, combo step and, for a blue whale, the clear. Used by
## a normal merge and a Pearl merge alike (5.3 rules 1, 3, 4 and 7).
func _complete_merge(a: Piece, b: Piece, new_size: int) -> void:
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
	# Part 4: the combo level this merge shows (none while the meter is frozen:
	# `record_merge` adds nothing then).
	var combo: int = 0 if wave.frozen else 1
	wave.record_merge()
	if combo > 0:
		combo = wave.combo
	var piece: Piece = _create_pool_piece(new_size, at, velocity)
	piece.visual.play_pop()
	# A merge in a frame that started with the bloom on scores the multiple
	# (m5 3.2); a merge by a Pearl too (3.4).
	var points: int = bloom.merge_points(merge_rules.score_for(new_size), _bloom_doubles)
	score.record_size(new_size)
	score.add(points)
	_effects.merge_splash(at, piece.radius_px)
	var bloom_merge: bool = _bloom_doubles and points > 0
	if points > 0:
		_effects.score_pop(at + Vector2(0.0, -piece.radius_px), points, bloom_merge,
			Effects.combo_caption(combo), Effects.score_font_px(combo), _pop_obstacles(piece))
	sound.play_merge(new_size, balance.max_size())
	if bloom_merge:
		_on_bloom_merge(at, piece.radius_px, points)
	# The created creature enters the pool (a merge or a Pearl, 4.3), after its
	# merge cue, so the unlock's toast and cue follow it.
	_enter_pool(new_size)
	# A creature made by a merge or a Pearl counts for a Make goal (m3 2.2).
	if in_level_mode():
		level_runner.report_created(new_size)
		_emit_level_goal()
	_haptic(balance.get_int("haptic_merge_ms"))
	if new_size >= balance.get_int("big_merge_min_size"):
		_shake(layout.px(balance.get_float("big_merge_shake")), balance.get_float("big_merge_shake_time"))
	if merge_rules.is_clear_size(new_size):
		_start_whale_clear()


## The big merge shake (m1-design.md section 9) moves only the picture of the
## world, never a node: `_world` is the parent of every piece body and of the
## pool walls, and moving it teleported every body in the physics server at
## each step of the shake, which could throw creatures out of the pool
## (SOU-273). The offset is set on the world's canvas item in the
## RenderingServer, so every node, body and wall keeps its transform. A second
## big merge restarts the shake; Pause, Restart, Home and a new game end it.
func _shake(amplitude_px: float, seconds: float) -> void:
	_stop_shake()
	_shake_amplitude = amplitude_px
	_shake_tween = create_tween()
	_shake_tween.tween_method(_apply_shake, 1.0, 0.0, seconds)
	_shake_tween.tween_callback(_stop_shake)


func _apply_shake(strength: float) -> void:
	_set_shake_offset(Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake_amplitude * strength)


## Draws the world `offset` px away from where its nodes are (zero: in place).
func _set_shake_offset(offset: Vector2) -> void:
	shake_offset = offset
	RenderingServer.canvas_item_set_transform(_world.get_canvas_item(),
		Transform2D(0.0, offset) * _world.get_transform())


## Ends a running shake and draws the world where its nodes are.
func _stop_shake() -> void:
	if _shake_tween != null:
		_shake_tween.kill()
		_shake_tween = null
	_set_shake_offset(Vector2.ZERO)


# --- Special pieces (m2-design.md section 5) ---------------------------------

## Every physics tick in play, after the normal merges: each special in the
## pool resolves its contacts (the touches its body reported since the last
## tick, then its current contacts, so a short bounce is never missed), a
## clipped Buoy rises, a stuck Jellyfish ages. Runs in play time only, so
## Pause, the celebration and the sink freeze all of it.
func _update_specials(delta: float) -> void:
	for piece: Piece in _pool_pieces():
		if not is_instance_valid(piece) or piece.is_queued_for_deletion() or not piece.is_special() or piece.is_fading:
			continue
		if piece.is_buoy():
			_update_buoy(piece, delta)
		elif piece.is_pearl():
			_update_pearl(piece)
		elif piece.is_jellyfish():
			_update_jellyfish(piece, delta)


## What a special touched: the bodies its `body_entered` reported since the
## last tick (oldest first), then the bodies it touches now.
static func _special_contacts(piece: Piece) -> Array[Node]:
	var contacts: Array[Node] = piece.take_touches()
	if piece.contact_monitor and not piece.freeze:
		for body: Node2D in piece.get_colliding_bodies():
			contacts.append(body)
	return contacts


## The Buoy (5.2). Free: its first deciding contact clips it onto a small
## creature or makes it let go. Clipped: it rises with its piece.
func _update_buoy(buoy: Piece, delta: float) -> void:
	if buoy.buoy_target != null:
		_rise_buoy(buoy, delta)
		return
	for body: Node in _special_contacts(buoy):
		if not is_instance_valid(body):
			continue
		if body == _pool_body:
			# The floor makes it let go; a wall does nothing (rule 4).
			if _touches_floor(buoy):
				_buoy_let_go(buoy)
				return
			continue
		var other: Piece = body as Piece
		if other == null or other == buoy or other.is_held or other.is_lifted:
			continue
		if other.is_special() or other.size > SpecialPieces.BUOY_MAX_LIFT_SIZE:
			# A Pearl, a Jellyfish, another Buoy or a creature of size 6 or
			# larger: it lets go with no effect (rule 4).
			_buoy_let_go(buoy)
			return
		if other.is_fading or other.is_queued_for_deletion() or merge_rules.is_consumed(other.get_instance_id()):
			# In a merge in this step: no clip (rule 1); the next contact decides.
			continue
		_clip_buoy(buoy, other)
		return


func _touches_floor(piece: Piece) -> bool:
	return piece.position.y + piece.radius_px >= layout.floor_y - layout.px(SpecialPieces.FLOOR_CONTACT_UNITS)


## Rule 1: the Buoy sits against the outside of the piece, on the side it
## touched, and the piece becomes lifted (rule 2).
func _clip_buoy(buoy: Piece, target: Piece) -> void:
	var side: Vector2 = buoy.position - target.position
	buoy.buoy_side = side.normalized() if side.length() > 0.001 else Vector2.UP
	buoy.buoy_target = target
	buoy.ride()
	target.lift()
	_place_buoy(buoy)
	buoy.visual.play_squash()


func _place_buoy(buoy: Piece) -> void:
	var target: Piece = buoy.buoy_target
	buoy.position = target.position + buoy.buoy_side * (target.radius_px + buoy.radius_px)


## Rule 2: straight up at `buoy_rise_speed`, through every other piece; at
## `buoy_float_height` the piece hops into the queue (rule 3), or falls back
## when a returned piece already waits (rule 5).
func _rise_buoy(buoy: Piece, delta: float) -> void:
	var target: Piece = buoy.buoy_target
	if not is_instance_valid(target) or target.is_queued_for_deletion():
		buoy.buoy_target = null
		_buoy_let_go(buoy)
		return
	target.position.y -= layout.px(balance.get_float("buoy_rise_speed")) * delta
	_place_buoy(buoy)
	if target.centre_height(layout) < balance.get_float("buoy_float_height"):
		return
	buoy.buoy_target = null
	if queue.has_returned() or (_held != null and _held.is_returned):
		target.release_lift(play_time)
		_buoy_let_go(buoy)
		return
	_buoy_hop(buoy, target)


## Rule 3: the Buoy pops with a small bubble ring and the piece hops into the
## queue as the next waiting piece; Next shows it at once (9.1: it arcs to the
## Next porthole in 0.3 s, `drop_swap`, the swap haptic).
func _buoy_hop(buoy: Piece, target: Piece) -> void:
	var size: int = target.size
	buoy_returns += 1
	queue.push_returned(size)
	GameEvents.next_changed.emit(queue.next())
	_effects.swap_burst(buoy.position, buoy.radius_px)
	buoy.begin_fade()
	_effects.shrink_ghost(buoy.visual, buoy.position, balance.get_float("merge_shrink_time"))
	_remove_piece(buoy)
	_hop_ghost(target)
	_remove_piece(target)
	sound.play(SoundStub.CUE_DROP_SWAP)
	_haptic(balance.get_int("haptic_swap_ms"))


## The lifted piece's picture arcs up toward the Next porthole (top right)
## and shrinks away over `SpecialPieces.HOP_ARC_S`. Cosmetic only.
func _hop_ghost(target: Piece) -> void:
	var ghost: PieceVisual = target.visual
	var start: Vector2 = target.position
	target.remove_child(ghost)
	ghost.blink_enabled = false
	ghost.position = start
	_effects.add_child(ghost)
	ghost.reset_physics_interpolation()
	var viewport: Vector2 = get_viewport_rect().size
	var finish: Vector2 = _to_world(Vector2(viewport.x * HOP_TARGET_X, layout.playfield_top_y * HOP_TARGET_Y))
	var control: Vector2 = Vector2(lerpf(start.x, finish.x, HOP_CONTROL_X), minf(start.y, finish.y) - layout.px(HOP_LIFT_UNITS))
	var arc: Callable = func(t: float) -> void:
		ghost.position = start.lerp(control, t).lerp(control.lerp(finish, t), t)
	var tween: Tween = ghost.create_tween().set_parallel(true)
	tween.tween_method(arc, 0.0, 1.0, SpecialPieces.HOP_ARC_S).set_trans(Tween.TRANS_SINE)
	tween.tween_property(ghost, "scale", Vector2(HOP_END_SCALE, HOP_END_SCALE), SpecialPieces.HOP_ARC_S)
	tween.chain().tween_callback(ghost.queue_free)


## Rule 4 (and rule 5 at the top): the Buoy lets go with no effect; it fades
## in 0.3 s and is removed.
func _buoy_let_go(buoy: Piece) -> void:
	_fade_away(buoy, SpecialPieces.BUOY_FADE_S)


## A special goes away: no collisions at once (pieces resting on it fall), its
## picture fades over `seconds`, then it is removed.
func _fade_away(piece: Piece, seconds: float) -> void:
	piece.begin_fade()
	var tween: Tween = piece.visual.play_fade(seconds)
	tween.tween_callback(_remove_piece.bind(piece))


func _remove_piece(piece: Piece) -> void:
	if not is_instance_valid(piece) or piece.is_queued_for_deletion():
		return
	if piece.get_parent() == _pieces:
		_pieces.remove_child(piece)
	piece.queue_free()


## The Pearl (5.3): it merges with the first free creature it touches (sizes
## 1 to 10); the floor, a wall and another special do nothing. A creature
## already claimed by a normal merge in this step is skipped (rule 5).
func _update_pearl(pearl: Piece) -> void:
	if merge_rules.is_consumed(pearl.get_instance_id()):
		return
	for body: Node in _special_contacts(pearl):
		if not is_instance_valid(body):
			continue
		var other: Piece = body as Piece
		if other == null or not other.is_free_creature():
			continue
		if merge_rules.try_pearl_merge(pearl.get_instance_id(), other.get_instance_id(), other.size):
			_pearl_merge.call_deferred(pearl, other)
			return


## The Jellyfish (5.4): static where it first touched anything, for
## `jellyfish_lifetime_s` of play time, pulsing in the last
## `jellyfish_warn_s`, then it dissolves.
func _update_jellyfish(jelly: Piece, delta: float) -> void:
	if not jelly.is_stuck:
		jelly.take_touches()
		if jelly.has_landed or jelly.get_contact_count() > 0:
			jelly.stick()
			jelly.visual.play_stick_wobble(SpecialPieces.JELLYFISH_STICK_WOBBLE, SpecialPieces.JELLYFISH_STICK_WOBBLE_S)
		return
	jelly.stuck_age += delta
	var lifetime: float = balance.get_float("jellyfish_lifetime_s")
	if jelly.stuck_age >= lifetime:
		_dissolve_jellyfish(jelly)
		return
	var into_warning: float = jelly.stuck_age - (lifetime - balance.get_float("jellyfish_warn_s"))
	if into_warning >= 0.0:
		jelly.visual.set_warning_pulse(SpecialPieces.pulse_scale(into_warning), SpecialPieces.pulse_phase(into_warning), SpecialPieces.JELLYFISH_WARN_GLOW)


## Rule 3: 0.3 s with a bubble ring, no score, no sound; pieces on it fall.
func _dissolve_jellyfish(jelly: Piece) -> void:
	jelly.visual.set_warning_pulse(1.0, 0.0, SpecialPieces.JELLYFISH_WARN_GLOW)
	_effects.merge_burst(jelly.position, jelly.radius_px)
	_fade_away(jelly, SpecialPieces.JELLYFISH_DISSOLVE_S)


# --- Blue whale clear --------------------------------------------------------

## Input is locked and the drop timer is frozen (not stepped) for the
## celebration; the ring stays on screen at its fill.
func _start_whale_clear() -> void:
	state = State.CELEBRATING
	whale_clears += 1
	_drop_queued = false
	_effects.stop_trail()
	# A sweep cut short by a blue whale still used the meter; the meter does
	# not fill during the celebration (section 9).
	_end_sweep()
	wave.set_frozen(true)
	# The celebration cancels an active gust and a pending arrow (m3 4.5).
	_cancel_events()
	# No power-up works in the celebration; an armed slot is cancelled (3.2).
	_sync_power_ups()
	var pieces: Array[Piece] = _pool_pieces()
	pieces.sort_custom(_smaller_then_lower)
	var count: int = pieces.size()
	# Buoys, Pearls, Jellyfish and lifted pieces go with the rest but give no
	# per-piece bonus (m2-design.md AC-40).
	var scored: int = 0
	for piece: Piece in pieces:
		if not piece.is_special() and not piece.is_lifted:
			scored += 1
	var bonus: int = balance.get_int("whale_clear_bonus") + balance.get_int("whale_clear_per_piece") * scored
	score.add(bonus)
	var duration: float = balance.get_float("whale_clear_duration")
	# Part 6 (phase4-effects.md): the caption and bonus at today's place, the
	# whale-mode wave in the tank (a still wash under Reduce Motion) and the
	# rising sparkles. All cosmetic; the timings below are unchanged.
	_effects.whale_caption(whale_caption_point(), bonus, duration)
	_start_whale_wave()
	var sparkle_margin: float = Effects.SPARKLE_BOX_MAX_PX * 0.5 * _effects.size_scale()
	_effects.rising_sparkles(layout.left_x, layout.right_x, layout.floor_y - sparkle_margin,
		layout.wall_top_y + sparkle_margin, duration, Effects.GOLD_LIGHT)
	sound.play(SoundStub.CUE_WHALE)
	_haptic(balance.get_int("haptic_whale_ms"))
	var shrink: float = balance.get_float("merge_shrink_time")
	for index: int in count:
		var piece: Piece = pieces[index]
		piece.retire()
		var delay: float = duration * float(index) / float(maxi(count, 1))
		get_tree().create_timer(delay, false).timeout.connect(_pop_piece.bind(piece, shrink, true))
	var game_id: int = _game_id
	await get_tree().create_timer(duration, false).timeout
	if game_id != _game_id or state != State.CELEBRATING:
		return
	loss.reset()
	_limit_line.set_warning(false)
	GameEvents.warning_changed.emit(false)
	state = State.PLAYING
	# Play resumes: the waiting piece gets at least `auto_drop_resume_min_s`.
	drop_timer.resume()
	wave.set_frozen(false)
	_sync_power_ups()


## Whale clear order: smallest first; among equals the lower piece first.
func _smaller_then_lower(x: Piece, y: Piece) -> bool:
	if x.size != y.size:
		return x.size < y.size
	return x.position.y > y.position.y


## Where the whale clear's caption and bonus are centred (today's place of
## its score pop: the pool's middle).
func whale_caption_point() -> Vector2:
	return Vector2(layout.centre_x, layout.wall_top_y + layout.wall_height_px * 0.5)


## The whale wave (part 6): a `WaveSweepView` in whale mode in `%Effects`,
## clipped to the tank, crossing it over `whale_wave_sweep_time` and fading;
## under Reduce Motion a still wash of the water over the celebration.
func _start_whale_wave() -> WaveSweepView:
	var view: WaveSweepView = WAVE_SWEEP_VIEW_SCENE.instantiate() as WaveSweepView
	view.name = "WhaleWave"
	_effects.add_child(view)
	# Under every other effect: the caption, the sparkles and the bubbles read
	# over the water.
	_effects.move_child(view, 0)
	view.setup(layout, balance.get_float("tilt_visual_max_deg"), _sweep_surface_tilt)
	if _effects.reduce_motion:
		view.start_wash(balance.get_float("whale_clear_duration"))
	else:
		view.start_whale(balance.get_float("whale_wave_sweep_time"), _effects.size_scale())
	view.reset_physics_interpolation()
	return view


## `in_whale_clear`: a pop of the blue whale celebration. Its bubbles are
## clipped to the tank's water body, and the blue whale gets its own splash.
## `clipped`: the bubbles are clipped too (the level clear's pops, part 11).
func _pop_piece(piece: Piece, shrink: float, in_whale_clear: bool = false, clipped: bool = false) -> void:
	if not is_instance_valid(piece) or piece.is_queued_for_deletion():
		return
	# The blue whale (the largest, so the last) gets its own splash (part 6).
	if in_whale_clear and not piece.is_special() and piece.size == balance.max_size():
		_effects.whale_splash(piece.position, piece.radius_px)
	else:
		_effects.merge_burst(piece.position, piece.radius_px, in_whale_clear or clipped)
	_effects.shrink_ghost(piece.visual, piece.position, shrink)
	_pieces.remove_child(piece)
	piece.queue_free()


# --- Wave sweep (section 9, M2) ----------------------------------------------

## The Wave button was tapped. Only in play, not paused, not during a sweep,
## and only with a full meter. The wave runs left to right across the pool
## over `wave_sweep_s`; every plankton and shrimp (`wave_clears_sizes`) pops
## as the front passes its centre, for `wave_score_per_piece` each, shown as
## one score pop with the total at the end; then the meter resets. Input is
## not locked: taps, the physics, the cooldown, the loss rule and the drop
## timer (when on, with its auto-drop) run as usual.
func request_wave() -> void:
	if state != State.PLAYING or _sweeping or get_tree().paused:
		return
	if not wave.begin_wave():
		return
	_begin_sweep(false)


## Wave now (m2-design.md 3.2 and 3.3), already paid for by `PowerUps`: the
## same sweep as the meter's, but it does not fill, freeze or reset the meter
## or the combo. `PowerUps` checks first that there is something to sweep and
## that no sweep runs.
func start_wave_now() -> void:
	if state != State.PLAYING or _sweeping or get_tree().paused:
		return
	_begin_sweep(true)


## True when a sweep would remove a piece now: a free creature of a
## `wave_clears_sizes` size in the pool (3.3 "Nothing to sweep").
func has_sweep_targets() -> bool:
	var clears: PackedInt32Array = balance.get_int_array("wave_clears_sizes")
	for piece: Piece in _pool_pieces():
		if clears.has(piece.size) and piece.is_free_creature():
			return true
	return false


func _begin_sweep(bought: bool) -> void:
	_sweeping = true
	_sweep_bought = bought
	power_ups.set_sweeping(true)
	_sweep_time = 0.0
	_sweep_points = 0
	_sweep_pop_sum = Vector2.ZERO
	_sweep_ahead.clear()
	_sweep_seen.clear()
	wave_sweeps += 1
	if not bought:
		waves_meter += 1
	wave_pop_xs.clear()
	_sweep_view = WAVE_SWEEP_VIEW_SCENE.instantiate() as WaveSweepView
	_effects.add_child(_sweep_view)
	_place_sweep_view()
	# Part 5.3: foam on the crest (none under Reduce Motion: the block alone
	# is the rule's signal).
	if not _effects.reduce_motion:
		_sweep_view.start_sweep_foam(_effects.size_scale())
	_sweep_view.reset_physics_interpolation()
	sound.play(SoundStub.CUE_WAVE_SWEEP)
	_haptic(balance.get_int("haptic_wave_ms"))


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
	var prev_front: float = _sweep_front_x()
	_sweep_time = minf(_sweep_time + delta, duration)
	var front: float = _sweep_front_x()
	var clears: PackedInt32Array = balance.get_int_array("wave_clears_sizes")
	var passed: Array[Piece] = []
	var ahead_now: Dictionary = {}
	for piece: Piece in _pool_pieces():
		var id: int = piece.get_instance_id()
		var x: float = piece.position.x
		if x > front:
			ahead_now[id] = true
			continue
		# The front passes a piece only if it was ahead of it: seen ahead on the
		# last tick, or new since then (a drop or a merge) and ahead of where the
		# front was. A piece that lands behind the front stays (6.2).
		var was_ahead: bool = _sweep_ahead.has(id) or (not _sweep_seen.has(id) and x > prev_front)
		# Never a special (size 0) or a piece a Buoy lifts (m2-design.md 6.2).
		if was_ahead and clears.has(piece.size) and piece.is_free_creature():
			passed.append(piece)
	_sweep_seen.clear()
	for piece: Piece in _pool_pieces():
		_sweep_seen[piece.get_instance_id()] = true
	_sweep_ahead = ahead_now
	passed.sort_custom(func(x: Piece, y: Piece) -> bool: return x.position.x < y.position.x)
	for piece: Piece in passed:
		_wave_pop(piece)
	_place_sweep_view()
	if _sweep_time >= duration:
		_show_sweep_total()
		_end_sweep()


## Removes one plankton or shrimp with the merge pop effect. Its points count
## at once; they show in the sweep's one total pop at the end (6.2, 9.1).
func _wave_pop(piece: Piece) -> void:
	var points: int = balance.get_int("wave_score_per_piece")
	var at: Vector2 = piece.position
	wave_pop_xs.append(at.x)
	piece.retire()
	# Part 5.3: Classic's ring (E1, E4), drawn inside the tank's water body.
	_effects.merge_burst(at, piece.radius_px, true)
	_effects.shrink_ghost(piece.visual, at, balance.get_float("merge_shrink_time"))
	_sweep_points += points
	_sweep_pop_sum += at + Vector2(0.0, -piece.radius_px)
	sound.play_merge(piece.size, balance.max_size())
	_pieces.remove_child(piece)
	piece.queue_free()
	score.add(points)


## The sweep reached the right wall: one score pop with its total, at the
## middle of the spots above the removed pieces (6.2, 9.1). None when the
## sweep removed nothing.
func _show_sweep_total() -> void:
	if _sweep_points <= 0 or wave_pop_xs.is_empty():
		return
	# Part 5.3: the total carries "WAVE", its number at 56 px.
	_effects.score_pop(_sweep_pop_sum / float(wave_pop_xs.size()), _sweep_points, false,
		Effects.WAVE_CAPTION, Effects.WAVE_NUMBER_FONT_PX, _pop_obstacles())


## The pieces in the tank as circles (x, y, radius) for a score pop to keep
## clear of (the Board's pilot rule: nothing touches anything else); `grown`
## is drawn at its pop's peak scale, as it is while the score pop is fresh.
func _pop_obstacles(grown: Piece = null) -> PackedVector3Array:
	var circles: PackedVector3Array = PackedVector3Array()
	var peak: float = maxf(1.0, balance.get_float("merge_pop_peak"))
	for child: Node in _pieces.get_children():
		var piece: Piece = child as Piece
		if piece == null or piece.is_queued_for_deletion():
			continue
		var r: float = piece.radius_px * (peak if piece == grown else 1.0)
		circles.append(Vector3(piece.position.x, piece.position.y, r))
	return circles


## The water block's trailing x: on the left wall while the block expands,
## then WAVE_BAND_FRACTION of the inner width behind the front. The front
## moves at one speed for the whole sweep, so the expansion takes the first
## 30 % of `wave_sweep_s` (0.24 s of 0.8 s) and the translation the rest.
func _sweep_trail_x() -> float:
	var band: float = (layout.right_x - layout.left_x) * WAVE_BAND_FRACTION
	return maxf(layout.left_x, _sweep_front_x() - band)


## The Tilt twist's surface tilt as `PoolView` draws it, for the block's top.
func _sweep_surface_tilt() -> float:
	return tilt.value if _tilt_enabled and tilt != null else 0.0


## The water block from its trailing x to the wave front (the same x the
## sweep removes pieces at), inside the tank's water.
func _place_sweep_view() -> void:
	if _sweep_view == null or not is_instance_valid(_sweep_view):
		return
	_sweep_view.setup(layout, balance.get_float("tilt_visual_max_deg"), _sweep_surface_tilt)
	_sweep_view.set_sweep_time(_sweep_time)
	_sweep_view.set_band(_sweep_trail_x(), _sweep_front_x())


## Ends a sweep (finished, or cut short by a blue whale, the loss, Restart or
## Home): the meter resets, unless the sweep was a bought Wave now, and the
## Wave slot is live again. The water band fades out.
func _end_sweep() -> void:
	if not _sweeping:
		return
	_sweeping = false
	if not _sweep_bought:
		wave.finish_wave()
	_sweep_bought = false
	power_ups.set_sweeping(false)
	var view: WaveSweepView = _sweep_view
	_sweep_view = null
	if view != null and is_instance_valid(view) and not view.is_queued_for_deletion():
		var tween: Tween = view.create_tween()
		tween.tween_property(view, "modulate:a", 0.0, WAVE_FADE_S)
		tween.tween_callback(view.queue_free)


# --- Power-ups (m2-design.md section 3) --------------------------------------

## The tray works only in play and not paused: not in the STARTING
## transition, the celebration, the sink, Game Over or on the menu (3.2).
## Turning it off cancels an arm for `reason` (nothing is spent).
func _sync_power_ups(reason: PowerUps.CancelReason = PowerUps.CancelReason.BLOCKED) -> void:
	power_ups.set_enabled(state == State.PLAYING and not get_tree().paused, reason)
	if not power_ups.is_enabled():
		_set_assist_armed(false)


## In play: the arm timeout runs in play time, and the valid targets are
## reported for their pulse while Pop or Shrink is armed.
func _update_power_ups(delta: float) -> void:
	power_ups.step(delta)
	if _assist_armed:
		_assist_armed_time += delta
		if not assist_pop_available() or _assist_armed_time >= balance.get_float("powerup_arm_timeout_s"):
			_set_assist_armed(false)
	if power_ups.is_targeting():
		power_ups.set_valid_targets(power_up_targets(power_ups.armed_kind))


## The pool pieces `kind` can target now (3.2).
func power_up_targets(kind: String) -> Array[Piece]:
	var result: Array[Piece] = []
	for piece: Piece in _pool_pieces():
		if is_power_up_target(kind, piece):
			result.append(piece)
	return result


func is_power_up_target(kind: String, piece: Piece) -> bool:
	return PowerUps.is_valid_target(kind, piece, balance, merge_rules.is_consumed(piece.get_instance_id()))


## A counted tap in the play area while a slot is armed, at pool point
## `point` (3.3). Wave now armed: any tap in the pool cancels it. Pop or
## Shrink: a valid piece under the finger is used; another piece under the
## finger (an invalid target, the waiting piece, a Buoy) shakes and the arm
## stays; else the valid piece nearest within `powerup_target_slop_units`;
## else the tap was on empty water and cancels. Nothing drops in any case.
func _power_up_tap(point: Vector2) -> void:
	if not power_ups.is_targeting():
		power_ups.cancel(PowerUps.CancelReason.WATER)
		return
	var kind: String = power_ups.armed_kind
	var targets: Array[Piece] = power_up_targets(kind)
	var picked: Piece = PowerUps.pick_target(targets, point, 0.0)
	if picked == null:
		var under: Piece = PowerUps.pick_target(_all_pieces(), point, 0.0)
		if under != null:
			power_ups.reject_target(under)
			return
		picked = PowerUps.pick_target(targets, point, layout.px(balance.get_float("powerup_target_slop_units")))
	if picked == null:
		power_ups.cancel(PowerUps.CancelReason.WATER)
		return
	# Spent and saved first (10.1), then the effect.
	if not power_ups.use_on(picked):
		return
	if kind == PowerUps.POP:
		_pop_piece_by_power_up(picked)
	else:
		_shrink_piece_by_power_up(picked)


## Pop (3.2): the piece shrinks to 0 over `merge_shrink_time` with the merge
## bubble ring. No score, no merge, no combo, no meter, no coins, no book
## count. Pieces resting on it fall; the loss rule sees it gone next frame.
func _pop_piece_by_power_up(piece: Piece) -> void:
	var at: Vector2 = piece.position
	piece.retire()
	# Part 5.1: Classic's ring plus the burst ring, and the ghost's 1.12 bump
	# before its shrink (the body goes at once, as before).
	_effects.pop_burst(at, piece.radius_px)
	_effects.pop_ghost(piece.visual, at, balance.get_float("merge_shrink_time"))
	_remove_piece(piece)
	sound.play(SoundStub.CUE_DROP_SWAP)
	_haptic(balance.get_int("haptic_powerup_ms"))


## Shrink (3.2): one size smaller at the same centre and velocity, with the
## swap ring. No score, no coins, no book count; the drop age is kept. A
## merge it then causes is a normal merge.
func _shrink_piece_by_power_up(piece: Piece) -> void:
	var old_radius: float = piece.radius_px
	if not piece.shrink_one_size(balance, layout, textures, PowerUps.SHRINK_VISUAL_S):
		return
	# Part 5.2: the bubbles move inward onto the smaller piece (Reduce Motion:
	# today's outward swap ring).
	_effects.shrink_burst(piece.position, old_radius, piece.radius_px)
	sound.play(SoundStub.CUE_DROP_SWAP, PowerUps.SHRINK_CUE_PITCH)
	_haptic(balance.get_int("haptic_powerup_ms"))


## Arming is not a drop: a tap kept during the cooldown is discarded (3.3
## item 8). Cue `ui_tap`.
func _on_power_up_armed(_kind: String) -> void:
	_set_assist_armed(false)
	_drop_queued = false
	sound.play(SoundStub.CUE_UI_TAP)


## A cancel by a second tap on the slot, empty water or Back plays `ui_tap`
## (audio spec section 4); the timeout, Pause and the rest are silent.
func _on_power_up_cancelled(_kind: String, reason: PowerUps.CancelReason) -> void:
	if PowerUps.plays_cancel_cue(reason):
		sound.play(SoundStub.CUE_UI_TAP)


## An invalid target shakes for `PowerUps.REJECT_SHAKE_S` (3.3 item 4), with
## the drop timer warning's sideways shake; no sound, no haptic.
func _on_power_up_target_rejected(piece: Piece) -> void:
	if not is_instance_valid(piece) or piece.visual == null:
		return
	var target: PieceVisual = piece.visual
	var amplitude: float = layout.px(balance.get_float("drop_timer_shake_units"))
	var hz: float = balance.get_float("drop_timer_shake_hz")
	var shake: Callable = func(t: float) -> void:
		if is_instance_valid(target):
			target.set_shake(amplitude * sin(TAU * hz * t))
	var tween: Tween = target.create_tween()
	tween.tween_method(shake, 0.0, PowerUps.REJECT_SHAKE_S, PowerUps.REJECT_SHAKE_S)
	tween.tween_callback(target.set_shake.bind(0.0))


# --- Level mode (m3-design.md sections 2 and 4.3) ----------------------------

## Every score change goes to the screens; in a level it feeds a Score goal.
func _on_score_changed(current: int, best: int) -> void:
	GameEvents.score_changed.emit(current, best)
	if in_level_mode():
		level_runner.report_score(current)
		_emit_level_goal()


## A Pop, Shrink or Wave now from the inventory was used (the full meter's
## free wave never comes here): ★ No power-ups is lost (2.4).
func _on_power_up_used(_kind: String) -> void:
	if in_level_mode() and state == State.PLAYING:
		level_runner.report_power_up_used()


## One play tick of the attempt, after taps, power-ups and the loss check:
## the runner checks the goal, then the loss, then the end window (2.2), and
## the first outcome starts the win celebration or the fail.
func _step_level(delta: float) -> void:
	var pile_lost: bool = _level_pile_lost
	_level_pile_lost = false
	var window_was_running: bool = level_runner.end_window_running()
	var outcome: LevelRunner.Outcome = level_runner.step(delta, pile_lost)
	if window_was_running:
		_emit_level_end_window()
	if outcome == LevelRunner.Outcome.WON:
		_emit_level_goal()
		_start_level_clear()
	elif outcome == LevelRunner.Outcome.FAILED_PILE:
		_start_game_over()
	elif outcome == LevelRunner.Outcome.FAILED_OUT_OF_DROPS:
		_start_game_over(true)


## The level's events, one play tick of level time (m3-design.md 4, 5.2 and
## 5.4), after the taps, the power-ups, the goal and the loss checks: the
## arrow's countdown and the gust advance, a shark visit advances (its bite
## lands here, so a tap, a power-up or a loss of this frame comes first),
## the scheduler may start the next telegraph (never before the opening
## pieces are dropped, never after the last drop; a shark with no eligible
## target retries after `shark_retry_s`), and the gust's push is set on
## every free pool piece. Pause, the celebrations and the sinks never reach
## this, so all of it freezes there. M5 (SOU-184): a bloom glow or effect and
## a slack telegraph or effect advance here too; the scheduler starts their
## telegraphs by the same rules (m5 5.1, 5.2), and the end window stops new
## ones while an effect in progress goes on.
func _update_events(delta: float) -> void:
	if not current.enabled and not shark.enabled and not bloom.enabled and not slack.enabled:
		return
	if current.enabled:
		current.step(delta)
	if shark.enabled:
		shark.step(delta)
	if bloom.enabled:
		bloom.step(delta)
	if slack.enabled:
		slack.step(delta)
	var opening_done: bool = drops >= balance.get_int_array("opening_sequence").size()
	var may_start: bool = opening_done and not level_runner.is_out_of_drops()
	var started: Dictionary = events.step(level_time, may_start)
	var kind: String = started.get("kind", "")
	if kind == CurrentField.KIND:
		current.start_warning(int(started["index"]))
	elif kind == SharkEvent.KIND and not shark.start_visit(_pool_pieces()):
		events.retry_active(level_time, shark.retry_s)
	elif kind == BloomEvent.KIND:
		bloom.start_warning()
	elif kind == SlackEvent.KIND:
		slack.start_warning()
	if current.enabled:
		_apply_current_push()


## The gust's sideways acceleration on every free pool piece (4.2), as a
## per-piece force, so it never reaches the waiting piece, a falling piece, a
## Jellyfish, a lifted piece or a piece in a merge. It adds to Tilt's lateral
## gravity, which uses the same scale (`× gravity × gravity_scale`).
func _apply_current_push() -> void:
	var accel: float = current.acceleration_g() * _default_gravity * balance.get_float("gravity_scale")
	var pushing: bool = not is_zero_approx(accel)
	if not pushing and not _current_pushing:
		return
	for piece: Piece in _pool_pieces():
		var pushed: bool = pushing and piece.current_pushes() and not merge_rules.is_consumed(piece.get_instance_id())
		piece.set_current_push(accel if pushed else 0.0)
	_current_pushing = pushing


## The Current on screen and its sound (7.4, 8.1, m3-audio-spec 3.1 and 3.2):
## the view sits in the world just above the water (its streaks under the
## pieces, its band above them; the UI layer and the power-up fan are drawn
## over it) and follows the field's signals; `current_warn` plays when the
## arrow appears, `current_gust` and its haptic when the gust starts.
func _add_current_view() -> void:
	current_view = CURRENT_VIEW_SCENE.instantiate() as CurrentView
	current_view.name = "CurrentView"
	_world.add_child(current_view)
	_world.move_child(current_view, _pool_view.get_index() + 1)
	current_view.reduce_motion = CurrentView.system_reduce_motion()
	current.current_warning.connect(_on_current_warning)
	current.current_gust_started.connect(_on_current_gust_started)
	current.current_gust_ended.connect(current_view.end_gust)
	current.current_cancelled.connect(current_view.cancel)


func _on_current_warning(direction: int, strength: int, seconds: float) -> void:
	current_view.show_warning(direction, strength, seconds)
	sound.play(SoundStub.CUE_CURRENT_WARN)


func _on_current_gust_started(direction: int, strength: int) -> void:
	current_view.show_gust(direction, strength)
	sound.play(SoundStub.CUE_CURRENT_GUST)
	_haptic(balance.get_int("haptic_gust_ms"))


## Cuts a pending arrow or an active gust (`current_cancelled`) and frees the
## scheduler; the schedule goes on after, on the level clock (5.4). Every
## caller is a stop rule of `current_gust` (the whale, the goal, a fail,
## Restart, leaving the level), and the whale also cuts a sounding
## `current_warn` (m3-audio-spec 3.2 and 6), so both stop here at once.
func _cancel_events() -> void:
	if current == null:
		return
	var was_on: bool = current.cancel()
	if was_on or current.enabled:
		sound.stop(SoundStub.CUE_CURRENT_GUST)
		sound.stop(SoundStub.CUE_CURRENT_WARN)
	# A shark visit is cut with its view and a sounding `shark_warn`; a
	# `shark_gulp` already started is not cut (m3-audio-spec 6).
	if shark != null and shark.cancel():
		sound.stop(SoundStub.CUE_SHARK_WARN)
	events.cancel_active(level_time)
	for piece: Piece in _pool_pieces():
		piece.set_current_push(0.0)
	_current_pushing = false


## The Plankton bloom and Slack water on screen and their sound (m5-design.md
## 8.1 to 8.3): the glow view sits in the world just above the pool drawing,
## under the pieces and the current's band; the pool view reads the slack for
## its flat surface. Both read the events' `presence()` every frame, so they
## freeze with the level clock and are gone after any reset. No haptic (8.4).
func _add_m5_views() -> void:
	bloom_view = BloomView.new()
	bloom_view.name = "BloomView"
	_world.add_child(bloom_view)
	_world.move_child(bloom_view, _pool_view.get_index() + 1)
	bloom_view.reduce_motion = CurrentView.system_reduce_motion()
	bloom_view.presence_source = bloom.presence
	_pool_view.calm_source = slack.presence
	# Reduce Motion (Board, 2026-12-09): no fade; the calm and its tint are on
	# for the whole telegraph and effect.
	_pool_view.reduce_motion = CurrentView.system_reduce_motion()
	_pool_background.reduce_motion = CurrentView.system_reduce_motion()


## The glow appears: `bloom_warn` (8.3); the view fades in by itself.
func _on_bloom_warning(seconds: float) -> void:
	sound.play(SoundStub.CUE_BLOOM_WARN)
	bloom_warning.emit(seconds)


## The slack telegraph appears: `slack_warn` (8.3); the surface calms by itself.
func _on_slack_warning(seconds: float) -> void:
	sound.play(SoundStub.CUE_SLACK_WARN)
	slack_warning.emit(seconds)


## A merge scored the bloom multiple (3.2, 8.1, 8.2): the golden pop (cut with
## Reduce Motion) and `bloom_merge` layered on the merge cue, at most once per
## BLOOM_MERGE_MIN_GAP_S of level time (8.3), so a chain plays it once.
func _on_bloom_merge(at: Vector2, radius_px: float, points: int) -> void:
	if not bloom_view.reduce_motion:
		_effects.golden_pop(at, radius_px)
	if level_time - _bloom_merge_cue_at >= SoundStub.BLOOM_MERGE_MIN_GAP_S:
		_bloom_merge_cue_at = level_time
		sound.play(SoundStub.CUE_BLOOM_MERGE)
	bloom_merge_scored.emit(at, points)


## The hungry shark on screen and its sound (5.2, 7.4, 8.1, m3-audio-spec
## 3.3, 3.4, 4.1): the view sits in the world above the pieces and the
## effects (its marker, the bite pose and the bite effect; nothing that
## catches a touch) and follows the visit's signals; its swimming shark is
## drawn behind the pieces and over the pool background (phase4-effects.md
## 8.1, SOU-262). `shark_warn` plays when the warning starts, `shark_gulp` and
## the bite haptic at the bite, `ui_tap` at 1.4 when denied.
func _add_shark_view() -> void:
	shark_view = SHARK_VIEW_SCENE.instantiate() as SharkView
	shark_view.name = "SharkView"
	_world.add_child(shark_view)
	shark_view.attach_swim_layer(_world, _pieces.get_index())
	shark_view.reduce_motion = CurrentView.system_reduce_motion()
	shark_view.target_source = shark.target
	shark.shark_warning.connect(_on_shark_warning)
	shark.shark_bit.connect(_on_shark_bit)
	shark.shark_denied.connect(_on_shark_denied)
	shark.shark_leaving.connect(shark_view.show_leave)
	shark.shark_left.connect(_on_shark_left)
	shark.shark_cancelled.connect(_on_shark_cancelled)


func _on_shark_warning(target: Piece, side: int, seconds: float) -> void:
	shark_view.show_warning(target, side, seconds)
	sound.play(SoundStub.CUE_SHARK_WARN)
	shark_warning.emit(target, side, seconds)


## The bite (5.2 step 2): the piece is removed at once, like a Pop: no
## score, no merge, no combo step, no meter, no coins, no book count. Pieces
## resting on it fall; the loss rule sees it gone next frame. Only its picture
## is handed to the view, which shows it in the shark's open mouth and frees
## it at the snap (phase4-effects.md 8.1).
func _on_shark_bit(target: Piece, at: Vector2) -> void:
	var picture: PieceVisual = null
	if is_instance_valid(target) and not target.is_queued_for_deletion():
		target.retire()
		picture = target.visual
		if picture != null:
			picture.blink_enabled = false
			picture.rotation = target.rotation
		_remove_piece(target)
	shark_view.show_bite(at, picture)
	sound.play(SoundStub.CUE_SHARK_GULP)
	_haptic(balance.get_int("haptic_bite_ms"))
	shark_bit.emit(at)


## Denied (5.2 step 4): nothing is removed; the shark shrugs; `ui_tap` at 1.4.
func _on_shark_denied(at: Vector2) -> void:
	shark_view.show_denied(at)
	sound.play(SoundStub.CUE_UI_TAP, SoundStub.SHARK_DENIED_PITCH)
	shark_denied.emit(at)


func _on_shark_left() -> void:
	shark_view.end_visit()
	shark_left.emit()


func _on_shark_cancelled() -> void:
	shark_view.cancel()
	shark_cancelled.emit()


## The win (7.5): the runner saved the stars, coins and unlock at this moment.
## Input locks, the level clock freezes, and every piece pops smallest first
## over `level_win_celebration_s`, like a short whale clear; then the attempt
## waits in GAME_OVER and `level_won` fires for the overlay.
## `level_clear` and its haptic start with the celebration (8.1), unless
## `whale_chord` still sounds: then they wait until it has stopped (8.2,
## m3-audio-spec 4.3) while the pops already run. The attempt is logged
## `clear` here (11.1), and `level_result()` holds what the overlay shows.
func _start_level_clear() -> void:
	state = State.LEVEL_CLEAR
	_drop_queued = false
	_pending_toasts.clear()
	_sync_power_ups()
	_end_sweep()
	wave.set_frozen(true)
	_cancel_events()
	drop_timer.stop()
	_timer_ring.detach()
	loss.reset()
	_limit_line.set_warning(false)
	GameEvents.warning_changed.emit(false)
	_set_lateral(0.0)
	_pool_view.set_tilt(0.0)
	_set_assist_available(false)
	_level_result = _make_level_result(true, "")
	_log_game(PlaytestLog.END_CLEAR)
	_level_clear_cue_pending = true
	_play_level_clear_when_free()
	var pieces: Array[Piece] = _all_pieces()
	_held = null
	pieces.sort_custom(_smaller_then_lower)
	var duration: float = balance.get_float("level_win_celebration_s")
	var shrink: float = balance.get_float("merge_shrink_time")
	_effects.stop_trail()
	# Part 11 (phase4-effects.md): white sparkles rise from the floor over the
	# celebration, as the whale's (none under Reduce Motion); the pops are
	# Classic rings with no burst ring, clipped to the tank.
	var sparkle_margin: float = Effects.SPARKLE_BOX_MAX_PX * 0.5 * _effects.size_scale()
	_effects.rising_sparkles(layout.left_x, layout.right_x, layout.floor_y - sparkle_margin,
		layout.wall_top_y + sparkle_margin, duration, Effects.FX_WHITE)
	for index: int in pieces.size():
		var piece: Piece = pieces[index]
		piece.retire()
		piece.visual.set_shake(0.0)
		var delay: float = duration * float(index) / float(maxi(pieces.size(), 1))
		get_tree().create_timer(delay, false).timeout.connect(_pop_celebrated.bind(piece, shrink))
	var game_id: int = _game_id
	await get_tree().create_timer(duration, false).timeout
	if game_id != _game_id or state != State.LEVEL_CLEAR:
		return
	_clear_pieces()
	state = State.GAME_OVER
	level_won.emit(level_runner.level_id, level_runner.stars_earned, level_runner.new_stars, level_runner.coins_earned)
	# A map clear feeds no leaderboard (m5 6.5, 7.4, AC-42).
	if level_runner.is_event:
		return
	# The leaderboard's star total (m4 5.2): it submits only when stars were earned.
	GameEvents.level_won.emit(level_runner.level_id, level_runner.stars_earned, level_runner.new_stars)


## Plays the waiting `level_clear` (pitch 1.0) with `haptic_level_clear_ms`
## once `whale_chord` is silent; called at the win and every tick after it.
func _play_level_clear_when_free() -> void:
	if not _level_clear_cue_pending or sound.is_sounding(SoundStub.CUE_WHALE):
		return
	_level_clear_cue_pending = false
	sound.play(SoundStub.CUE_LEVEL_CLEAR)
	_haptic(balance.get_int("haptic_level_clear_ms"))


## True while the win's `level_clear` still waits for `whale_chord` (tests).
func level_clear_cue_pending() -> bool:
	return _level_clear_cue_pending


## The finished attempt for the win and fail overlays (7.5, 7.6), `{}` while
## none has ended: `level_id`, `won`, `reason` (`FAIL_PILE`,
## `FAIL_OUT_OF_DROPS` or ""), `stars` (the mask this attempt earned),
## `stars_saved` (the union now saved), `new_stars` (bits saved for the first
## time: these fill with a cue), `coins` (the "+N", 0 on a replay),
## `coins_clear`, `coins_stars`, `coins_tier`, `tier_completed` (the tier
## row), `tier`, `book_unlocks` (sizes, in order) and `book_coins`,
## `goal_type`, `goal_value`, `goal_target`, `drops`, `drops_max`, and
## `next_level_id` ("" after the last level and for an Event Map); `event`
## (an Event Map attempt, m5 6) and `coins_event` (its first-clear coins, 0
## on a replay).
func level_result() -> Dictionary:
	return _level_result.duplicate(true)


func _make_level_result(won: bool, reason: String) -> Dictionary:
	var runner: LevelRunner = level_runner
	var next_index: int = runner.index + 1
	var next_id: String = ""
	if not runner.is_event and next_index <= levels().level_count():
		next_id = levels().id_at(next_index)
	return {
		"event": runner.is_event,
		"coins_event": runner.coins_event,
		"level_id": runner.level_id,
		"won": won,
		"reason": reason,
		"stars": runner.stars_earned,
		"stars_saved": runner.store.stars_mask(runner.level_id),
		"new_stars": runner.new_stars,
		"coins": runner.coins_earned,
		"coins_clear": runner.coins_clear,
		"coins_stars": runner.coins_stars,
		"coins_tier": runner.coins_tier,
		"tier_completed": runner.tier_completed,
		"tier": runner.tier,
		"book_unlocks": book_unlocks.duplicate(),
		"book_coins": book_coins,
		"goal_type": runner.goal_type,
		"goal_value": level_goal_value(),
		"goal_target": runner.goal_value,
		"drops": runner.drops,
		"drops_max": runner.drops_max,
		"next_level_id": next_id,
	}


## The win overlay's star cue (7.5, 8.1, m3-audio-spec 4.2): the `order`-th
## star filled in the animation (0, 1, 2) plays `coin` at 1.0, 1.25 or 1.5
## with `haptic_star_ms`. A star shown filled without animation calls nothing.
func play_star_cue(order: int) -> void:
	sound.play_star(order)
	_haptic(balance.get_int("haptic_star_ms"))


## The win overlay's tier row slid in (8.1, M3-AC-61): `level_clear` at 1.15,
## then `book_unlock` 0.25 s later (m3-audio-spec 4.4).
func play_tier_clear_cue() -> void:
	sound.play_tier_clear()


## A celebration pop; the piece may be gone already (Try again or Levels in
## the celebration freed it), so it is taken as a Variant and checked first.
func _pop_celebrated(piece: Variant, shrink: float) -> void:
	if is_instance_valid(piece):
		_pop_piece(piece as Piece, shrink, false, true)


## True when `piece` (the new waiting piece) is the last one the budget lets
## drop: Next then shows nothing. A piece a Buoy returned costs no drop.
func _level_last_piece(piece: Piece) -> bool:
	if not in_level_mode():
		return false
	return level_runner.drops_left() - (0 if piece.is_returned else 1) <= 0


func _emit_level_drops() -> void:
	level_drops_changed.emit(level_runner.drops_left(), level_runner.drops_warning())


func _emit_level_end_window() -> void:
	level_end_window_changed.emit(maxf(level_runner.end_window_left, 0.0), balance.get_float("level_end_window_s"))


## The goal pill's number now (Score: the score, Make: the largest creature
## made, Survive: the drops made), sent when it changed.
func _emit_level_goal() -> void:
	var value: int = level_goal_value()
	if value == _level_goal_sent:
		return
	_level_goal_sent = value
	level_goal_progress.emit(level_runner.goal_type, value, level_runner.goal_value)


## The goal progress of the running attempt (0 outside level mode).
func level_goal_value() -> int:
	if not in_level_mode():
		return 0
	match level_runner.goal_type:
		LevelBook.GOAL_SCORE:
			return level_runner.score
		LevelBook.GOAL_MAKE:
			return level_runner.largest_made
		LevelBook.GOAL_SURVIVE:
			return level_runner.drops
	return 0


## True while the attempt has its unused free assist Pop (2.5) and the tray
## works (in play, not paused).
func assist_pop_available() -> bool:
	return in_level_mode() and level_runner.assist_available() and power_ups.is_enabled()


## The free assist Pop (2.5) on `piece`: the same effect as a Pop from the
## inventory, but it spends no item; it counts as a power-up use for the
## stars. The level HUD (M3-09/M3-10) arms it and calls this with the picked
## piece. False (nothing happens) without an assist or on an invalid target.
func use_assist_pop(piece: Piece) -> bool:
	if not assist_pop_available() or piece == null or not is_instance_valid(piece):
		return false
	if not is_power_up_target(PowerUps.POP, piece):
		return false
	if not level_runner.use_assist_pop():
		return false
	_pop_piece_by_power_up(piece)
	_set_assist_available(false)
	return true


# --- Gift ring and assist slot (m3-design.md 2.5, 8.1) ------------------------

## `ui_tap` pitch of a gift piece arriving in Next (8.1).
const GIFT_CUE_PITCH: float = 1.4

## The assist Pop is armed (waiting for a tap on a piece), and for how long.
var _assist_armed: bool = false
var _assist_armed_time: float = 0.0


## After a piece is taken, Next shows piece number `_spawned + 1`. When the
## level lists a gift at that number the gift just became Next: the ring cue
## plays and `gift_in_next` fires. No haptic. A returned piece in front means
## Next is not that gift yet.
func _announce_gift_in_next() -> void:
	if not in_level_mode() or queue.has_returned():
		return
	var code: int = queue.next()
	if not SpecialPieces.is_special(code):
		return
	if int(LevelBook.queue_gifts(level_runner.row).get(_spawned + 1, SpecialPieces.NONE)) != code:
		return
	sound.play(SoundStub.CUE_UI_TAP, GIFT_CUE_PITCH)
	gift_in_next.emit(code)


## True while the assist Pop is armed.
func assist_armed() -> bool:
	return _assist_armed


## A tap on the assist slot in the fan: arms the free Pop (an arm of another
## slot moves here), or disarms it. Nothing is owned, bought or spent.
func tap_assist_slot() -> void:
	if not assist_pop_available():
		return
	if _assist_armed:
		_set_assist_armed(false)
		sound.play(SoundStub.CUE_UI_TAP)
		return
	power_ups.cancel(PowerUps.CancelReason.MOVED)
	_drop_queued = false
	_set_assist_armed(true)
	sound.play(SoundStub.CUE_UI_TAP)


func _set_assist_armed(on: bool) -> void:
	_assist_armed_time = 0.0
	if on == _assist_armed:
		return
	_assist_armed = on
	assist_armed_changed.emit(on)


## Announces whether the free Pop is there; gone means no arm either.
func _set_assist_available(available: bool) -> void:
	if not available:
		_set_assist_armed(false)
	level_assist_changed.emit(available)


## A counted tap in the play area while the assist Pop is armed (like
## `_power_up_tap` for a Pop): a valid piece under the finger, else the nearest
## within the slop, is popped; another piece shakes and the arm stays; empty
## water disarms. Nothing drops in any case.
func _assist_tap(point: Vector2) -> void:
	var targets: Array[Piece] = power_up_targets(PowerUps.POP)
	var picked: Piece = PowerUps.pick_target(targets, point, 0.0)
	if picked == null:
		var under: Piece = PowerUps.pick_target(_all_pieces(), point, 0.0)
		if under != null:
			power_ups.reject_target(under)
			return
		picked = PowerUps.pick_target(targets, point, layout.px(balance.get_float("powerup_target_slop_units")))
	if picked == null:
		_set_assist_armed(false)
		sound.play(SoundStub.CUE_UI_TAP)
		return
	use_assist_pop(picked)


# --- Game over ---------------------------------------------------------------

## The M1 loss: the sink, then Game Over. In a level the runner has already
## saved the fail (m3 9.2) and this is the fail sink: "Pile too high" sinks
## like M1, "Out of drops" (`fade`) fades the pieces over the same time; no
## coin, no best score, no Game Over screen, `level_failed` at the end.
func _start_game_over(fade: bool = false) -> void:
	state = State.SINKING
	_end_cause = FAIL_OUT_OF_DROPS if fade else FAIL_PILE
	_end_offer_open = false
	# Each piece's physics as it is now, so a revive brings it back (m4 6.4).
	_capture_pool()
	# The coins are paid and saved at the start of the sink (m2-design.md 2.3,
	# AC-2); a book toast still waiting is dropped, Game Over lists it (4.4).
	_award_coins()
	_pending_toasts.clear()
	# No power-up in the sink or after; items held stay held (3.5).
	_sync_power_ups()
	_drop_queued = false
	_end_sweep()
	wave.set_frozen(true)
	_cancel_events()
	drop_timer.stop()
	_timer_ring.detach()
	_set_lateral(0.0)
	_pool_view.set_tilt(0.0)
	sound.play(SoundStub.CUE_GAME_OVER)
	var sink: float = balance.get_float("game_over_sink_time")
	_effects.stop_trail()
	# Part 9 (phase4-effects.md): the pile sinks (down 0.6 r, to 0.8, fading;
	# 3 bubbles each); out of drops and under Reduce Motion a plain fade. The
	# sink wash fades in over the tank's water either way.
	var still: bool = _effects.reduce_motion
	for piece: Piece in _all_pieces():
		piece.retire()
		piece.visual.set_shake(0.0)
		if fade or still:
			piece.visual.play_fade(sink)
		else:
			_effects.sink_piece(piece.visual, piece.radius_px, sink)
			_effects.sink_bubble(piece.position, piece.radius_px, sink)
	_fade_sink_wash(PoolView.SINK_WASH_ALPHA, sink)
	if in_level_mode():
		_set_assist_available(false)
		# The fail is saved now (9.2) and logged once, here (11.1), unless the
		# overlay may draw a Revive or +5 drops row: then the line waits (m4 6.4).
		var reason: String = FAIL_OUT_OF_DROPS if fade else FAIL_PILE
		_level_result = _make_level_result(false, reason)
		_end_offer_open = _row_possible()
		_hold_or_log(PlaytestLog.END_OUT_OF_DROPS if fade else PlaytestLog.END_LOSS)
	var game_id: int = _game_id
	await get_tree().create_timer(sink, false).timeout
	if game_id != _game_id:
		return
	# The sink's end pose and the full wash on this frame (a tween's last step
	# may come after the timer in the same frame).
	_fade_sink_wash(PoolView.SINK_WASH_ALPHA, 0.0)
	if not fade and not still:
		for piece: Piece in _all_pieces():
			Effects.apply_sink(1.0, piece.visual, piece.radius_px)
	if not in_level_mode():
		_end_offer_open = _row_possible()
	# With a row possible the pool is kept, hidden and still, for the reward.
	if not _end_offer_open:
		_clear_pieces()
	state = State.GAME_OVER
	if in_level_mode():
		level_failed.emit(level_runner.level_id, FAIL_OUT_OF_DROPS if fade else FAIL_PILE)
		return
	score.save_best()
	# The leaderboard (m4 5.2, AC-51): at once with no row possible; with one the
	# submission waits for the player to leave Game Over (or the final end).
	if _end_offer_open:
		_best_submit_pending = true
	else:
		_best_saved()
	_hold_or_log(PlaytestLog.END_LOSS)
	GameEvents.game_over.emit(score.score, score.best, score.largest_size, score.is_new_best())


## The log rule of m4 6.4: with a row possible on the end screen the line waits
## for the player to leave it (or for the final end after a reward); else it is
## written now, as before.
func _hold_or_log(ended: String) -> void:
	if _end_offer_open:
		_log_pending = ended
	else:
		_log_game(ended)


## Writes the log line held by the log rule (the end screen was left, or its
## row was not drawn after all). Nothing when none is held.
func _flush_end_log() -> void:
	_end_offer_open = false
	# The best score saved at this Game Over goes to the leaderboard now (5.2).
	if _best_submit_pending:
		_best_saved()
	if _log_pending.is_empty():
		return
	var ended: String = _log_pending
	_log_pending = ""
	_log_game(ended)


## True while the log line of the game waits for the end screen (tests).
func log_line_pending() -> bool:
	return not _log_pending.is_empty()


## A game or attempt still in progress, for Restart, Home and the app closing:
## play, the blue whale celebration, or a revive on its way.
## Tells the leaderboard the endless best was saved at one of its moments
## (`GameEvents.best_saved`, m4 5.2). No play rule depends on it.
func _best_saved() -> void:
	_best_submit_pending = false
	GameEvents.best_saved.emit(score.best)


func _is_running() -> bool:
	return state == State.PLAYING or state == State.CELEBRATING or state == State.REVIVING


# --- Revive and +5 drops (m4-design.md 6.4 to 6.6; SOU-180) ------------------

## The placement the end screen of this game may offer: Revive after the pile
## (the endless loss rule, a level's "Pile too high"), +5 drops after "Out of drops".
func _end_placement() -> String:
	return AdService.PLACEMENT_EXTRA_DROPS if _end_cause == FAIL_OUT_OF_DROPS else AdService.PLACEMENT_REVIVE


## The `AdOffers` context of `placement` from how the game ended and what it
## already took (6.2: once per game or attempt). A Survive level never offers
## +5 drops (it cannot fail out of drops).
func _ad_context_base(placement: String) -> Dictionary:
	var eligible: bool = false
	var used: int = 0
	if placement == AdService.PLACEMENT_REVIVE:
		eligible = _end_cause == FAIL_PILE
		used = revives
	elif placement == AdService.PLACEMENT_EXTRA_DROPS:
		eligible = _end_cause == FAIL_OUT_OF_DROPS and in_level_mode() \
				and level_runner.goal_type != LevelBook.GOAL_SURVIVE
		used = extra_drops_used
	return {AdOffers.CONTEXT_ELIGIBLE: eligible, AdOffers.CONTEXT_USED: used}


## What the end screen's Watch button asks (`Revive.context`): the context of
## `placement`, eligible only while this end screen is up and still may offer
## it (the log line still waits). A row is never drawn once the line is written.
func ad_context(placement: String) -> Dictionary:
	var context: Dictionary = _ad_context_base(placement)
	context[AdOffers.CONTEXT_ELIGIBLE] = bool(context[AdOffers.CONTEXT_ELIGIBLE]) \
			and state == State.GAME_OVER and _end_offer_open
	return context


## True when the end screen may draw its row: the caps and the context allow it
## and an ad is loaded, or is loading and may still arrive (the late show, 6.3).
func _row_possible() -> bool:
	var placement: String = _end_placement()
	var offers: AdOffers = AdOffers.shared()
	if not offers.caps_allow(placement, _ad_context_base(placement)):
		return false
	var service: AdService = offers.ad_service()
	return service.is_ad_available(placement) or service.is_loading(placement)


## The end screen drew a Watch button (counted for the log, section 10).
func note_ad_offer(placement: String) -> void:
	if placement != AdService.PLACEMENT_CHEST and state == State.GAME_OVER:
		ad_offers += 1


## A tap on the end screen's Watch button started an ad.
func note_ad_tap(placement: String) -> void:
	if placement != AdService.PLACEMENT_CHEST and state == State.GAME_OVER:
		ad_taps += 1


## The end screen knows whether its row is drawn; none drawn: the held line is
## written now and no row can appear any more.
func end_offer_settled(drawn: bool) -> void:
	if not drawn and state == State.GAME_OVER:
		_flush_end_log()


## A granted Revive or +5 drops from the end screen (`Revive.grant`). The line
## that waited is not written now: it is written at the final end (6.4). False
## (nothing happens) when this game's end screen does not offer `placement`.
func grant_ad_reward(placement: String) -> bool:
	if state != State.GAME_OVER or not _end_offer_open or placement != _end_placement():
		return false
	if not bool(_ad_context_base(placement)[AdOffers.CONTEXT_ELIGIBLE]):
		return false
	if placement == AdService.PLACEMENT_REVIVE:
		if in_level_mode() and not level_runner.revive():
			return false
		revives += 1
	else:
		if not level_runner.add_extra_drops(balance.get_int("extra_drops_amount")):
			return false
		extra_drops_used += 1
	ad_rewards += 1
	_log_pending = ""
	_end_offer_open = false
	# A rescued game submits its best at its final end only (m4 5.2, AC-51).
	_best_submit_pending = false
	sound.stop(SoundStub.CUE_GAME_OVER)
	state = State.REVIVING
	if placement == AdService.PLACEMENT_REVIVE:
		_start_revive()
	else:
		_start_extra_drops()
	return true


## The physics of every piece at the loss, by instance id.
func _capture_pool() -> void:
	_retired_state.clear()
	for piece: Piece in _all_pieces():
		_retired_state[piece.get_instance_id()] = {
			"freeze": piece.freeze,
			"freeze_mode": piece.freeze_mode,
			"layer": piece.collision_layer,
			"mask": piece.collision_mask,
		}


## A kept piece takes its physics of the loss back (at rest).
func _restore_physics(piece: Piece) -> void:
	var saved: Dictionary = _retired_state.get(piece.get_instance_id(), {})
	piece.freeze_mode = saved.get("freeze_mode", RigidBody2D.FREEZE_MODE_KINEMATIC)
	piece.collision_layer = int(saved.get("layer", Piece.LAYER_POOL))
	piece.collision_mask = int(saved.get("mask", Piece.LAYER_POOL))
	piece.contact_monitor = true
	piece.linear_velocity = Vector2.ZERO
	piece.angular_velocity = 0.0
	piece.freeze = bool(saved.get("freeze", false))


## 6.4 steps 2 to 4: the screen closes (REVIVE_SCREEN_CLOSE_S), the pieces float
## back (`revive_unsink_s`; Reduce Motion: a REVIVE_REDUCED_FADE_S fade), then
## the pieces to remove pop `revive_pop_stagger_s` apart and play resumes
## `revive_resume_delay_s` after the first pop.
func _start_revive() -> void:
	var game_id: int = _game_id
	var tween: Tween = create_tween()
	tween.tween_interval(REVIVE_SCREEN_CLOSE_S)
	tween.tween_callback(_revive_unsink.bind(game_id))


func _revive_unsink(game_id: int) -> void:
	if game_id != _game_id or state != State.REVIVING:
		return
	var reduce: bool = CurrentView.system_reduce_motion()
	var seconds: float = REVIVE_REDUCED_FADE_S if reduce else balance.get_float("revive_unsink_s")
	for piece: Piece in _all_pieces():
		_bring_back(piece, seconds, reduce)
	# Part 9: the sink wash fades out with the pictures' return.
	_fade_sink_wash(0.0, seconds)
	var tween: Tween = create_tween()
	tween.tween_interval(seconds)
	tween.tween_callback(_revive_pops.bind(game_id))


## A kept piece's picture comes back over `seconds`: it rises back from the sink
## (part 9: from 0.6 r below and 0.8, the sink's ease in reversed) as it fades
## in (or, with `fade`, fades in at full size and in place).
func _bring_back(piece: Piece, seconds: float, fade: bool) -> void:
	var visual: PieceVisual = piece.visual
	if fade:
		visual.scale = Vector2.ONE
		visual.position.y = 0.0
		visual.modulate.a = 0.0
	var tween: Tween = visual.create_tween().set_parallel(true)
	tween.tween_property(visual, "scale", Vector2.ONE, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(visual, "position:y", 0.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(visual, "modulate:a", 1.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


## Step 3: the pieces over the line (the line where it is now) and the
## `revive_extra_pieces` smallest others pop one by one; the rest of the pool
## gets its physics back. Pieces still to pop hold their place until their turn.
func _revive_pops(game_id: int) -> void:
	if game_id != _game_id or state != State.REVIVING:
		return
	var pool: Array[Piece] = _pool_pieces()
	var targets: Array[Piece] = Revive.pieces_to_remove(pool, layout, line_height, balance.get_int("revive_extra_pieces"))
	for piece: Piece in pool:
		if targets.has(piece):
			piece.freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
			piece.freeze = true
			piece.collision_layer = Piece.LAYER_POOL
			piece.collision_mask = Piece.LAYER_POOL
		else:
			_restore_physics(piece)
	if targets.is_empty():
		_revive_feedback()
	else:
		var stagger: float = balance.get_float("revive_pop_stagger_s")
		var pops: Tween = create_tween()
		for index: int in targets.size():
			if index > 0:
				pops.tween_interval(stagger)
			pops.tween_callback(_revive_pop.bind(targets[index], index == 0))
	var resume: Tween = create_tween()
	resume.tween_interval(balance.get_float("revive_resume_delay_s"))
	resume.tween_callback(_revive_resume.bind(game_id))


## One pop of a revive: the Pop effect (shrink, bubble ring); no score, no
## coins, no book count, no merge. The first plays the feedback.
func _revive_pop(piece: Variant, first: bool) -> void:
	if first:
		_revive_feedback()
	if not is_instance_valid(piece) or not (piece is Piece):
		return
	var target: Piece = piece as Piece
	if target.is_queued_for_deletion():
		return
	target.retire()
	_effects.merge_burst(target.position, target.radius_px)
	_effects.shrink_ghost(target.visual, target.position, balance.get_float("merge_shrink_time"))
	_remove_piece(target)


## At the first pop: `revive` and `drop_swap` once, and `haptic_revive_ms`.
func _revive_feedback() -> void:
	sound.play(SoundStub.CUE_REVIVE)
	sound.play(SoundStub.CUE_DROP_SWAP)
	_haptic(balance.get_int("haptic_revive_ms"))


## Step 4: play resumes. The loss timer is 0, the cooldown is reset (the waiting
## piece is back, or the next one appears), the wave meter, the held power-ups,
## Next and the best score are as they were. A level goes on as 6.5 says: its
## events restart after `event_gap_s`, the end window (if it was running) is
## full again (`LevelRunner.revive`).
func _revive_resume(game_id: int) -> void:
	if game_id != _game_id or state != State.REVIVING:
		return
	_resume_after_reward()


## 6.6: the pool fades back in while the overlay fades out, then play goes on
## with the bigger budget; the next waiting piece is the next of the stream.
func _start_extra_drops() -> void:
	sound.play(SoundStub.CUE_UI_TAP, EXTRA_DROPS_CUE_PITCH)
	for piece: Piece in _all_pieces():
		_bring_back(piece, EXTRA_DROPS_FADE_S, false)
	_fade_sink_wash(0.0, EXTRA_DROPS_FADE_S)
	var game_id: int = _game_id
	var tween: Tween = create_tween()
	tween.tween_interval(EXTRA_DROPS_FADE_S)
	tween.tween_callback(_extra_drops_resume.bind(game_id))


func _extra_drops_resume(game_id: int) -> void:
	if game_id != _game_id or state != State.REVIVING:
		return
	for piece: Piece in _pool_pieces():
		_restore_physics(piece)
	_resume_after_reward()


func _resume_after_reward() -> void:
	_end_cause = ""
	_retired_state.clear()
	# The final end of this game pays again, only its difference (6.4).
	_coins_awarded = false
	loss.reset()
	_limit_line.set_warning(false)
	GameEvents.warning_changed.emit(false)
	merge_rules.clear()
	_drop_queued = false
	state = State.PLAYING
	wave.set_frozen(false)
	if in_level_mode():
		_cancel_events()
		_set_assist_available(level_runner.assist_available())
		_emit_level_drops()
		_emit_level_goal()
		if level_runner.end_window_running():
			_emit_level_end_window()
	if _held != null and is_instance_valid(_held) and not _held.is_queued_for_deletion():
		_held.hold()
		_held.visual.scale = Vector2.ONE
		_held.visual.modulate.a = 1.0
		_start_drop_timer(_held.size, _spawned > balance.get_int_array("opening_sequence").size())
		GameEvents.next_changed.emit(queue.next())
	else:
		_held = null
		_cooldown = 0.0
	_sync_power_ups()
	power_ups.refresh_counts()


## One log line for the game or level attempt that ended as `ended`. The
## `variant` column is the effective variant (the endless game's, None in a
## release build; a level's from its rules); `tilt_control` is `motion` when
## Tilt is on, else `off` (m3 11.1).
func _log_game(ended: String) -> void:
	var largest: String = balance.creature_id(score.largest_size) if score.largest_size > 0 else "none"
	var tilt_mode: String = SettingsStore.TILT_MOTION if _tilt_enabled else "off"
	var variant: String = level_variant() if in_level_mode() else settings.effective_variant()
	var values: Dictionary = m2_log_values()
	# A level's `coins_earned` replaces the M2 one (11.1).
	values.merge(m3_log_values(), true)
	values.merge(m4_log_values(), true)
	values.merge(m5_log_values(), true)
	playtest_log.append_game(
		Time.get_datetime_string_from_system(), variant, tilt_mode, play_time,
		score.score, largest, merges, drops, auto_drops, tilt_seconds, whale_clears, ended,
		values)


## The 11.1 columns of the game or attempt so far, by `PlaytestLog.M3_COLUMNS`
## name. In a level `coins_earned` is the 2.6 sum of the attempt (0 unless it
## was won); an endless row has `mode` `endless` and empty level columns.
func m3_log_values() -> Dictionary:
	if not in_level_mode():
		return {"mode": PlaytestLog.MODE_ENDLESS}
	var row: Dictionary = level_runner.row
	var rule_names: PackedStringArray = []
	for rule: String in LevelBook.rules(row):
		if LOG_RULES.has(rule):
			rule_names.append(rule)
	# m5 10.1: the `rules` column gets the words `bloom` and `slack`.
	if bloom.enabled:
		rule_names.append(BloomEvent.KIND)
	if slack.enabled:
		rule_names.append(SlackEvent.KIND)
	return {
		# `event` for an Event Map (m5 10.1); a level of the running daily
		# becomes `daily` in `PlaytestLog.append_game`.
		"mode": PlaytestLog.MODE_EVENT if level_runner.is_event else PlaytestLog.MODE_LEVEL,
		"level_id": level_runner.level_id,
		"attempt_no": level_runner.attempt_no,
		"stars": level_runner.stars_earned,
		"drops_left": level_runner.drops_left(),
		"warnings": warnings,
		"gusts": current.gusts,
		"shark_visits": shark.visits,
		"shark_bites": shark.bites,
		"shark_denied": shark.denied,
		"rules": "+".join(rule_names),
		"coins_earned": level_runner.coins_earned,
	}


## The m4 section 10 columns of the game or attempt so far, by
## `PlaytestLog.M4_COLUMNS` name; `extra_drops` only on a level line.
func m4_log_values() -> Dictionary:
	var values: Dictionary = {
		"revives": revives,
		"ad_offers": ad_offers,
		"ad_taps": ad_taps,
		"ad_rewards": ad_rewards,
	}
	if in_level_mode():
		values["extra_drops"] = extra_drops_used
	return values


## The m5 10.1 counters of the game or attempt so far, by their column name:
## bloom effects started, merges that scored the multiple, the extra points
## it added, slack effects started, and every grid slot the scheduler skipped
## (all kinds). All 0 in the endless game. They fill `PlaytestLog.M5_COLUMNS`.
func m5_log_values() -> Dictionary:
	return {
		"blooms": bloom.blooms,
		"bloom_merges": bloom.bloom_merges,
		"bloom_bonus": bloom.bloom_bonus,
		"slacks": slack.slacks,
		"events_skipped": events.skipped_total(),
	}


## The section 12 columns of the game so far, by `PlaytestLog.M2_COLUMNS` name.
## `coins_earned` is everything this game paid (a revived game: both ends).
func m2_log_values() -> Dictionary:
	return {
		"coins_earned": coins_paid,
		"book_unlocks": book_unlocks.size(),
		"pops": power_ups.pops,
		"shrinks": power_ups.shrinks,
		"waves_meter": waves_meter,
		"waves_bought": power_ups.waves_bought,
		"specials_buoy": int(specials_dropped.get(SpecialPieces.BUOY, 0)),
		"specials_pearl": int(specials_dropped.get(SpecialPieces.PEARL, 0)),
		"specials_jellyfish": int(specials_dropped.get(SpecialPieces.JELLYFISH, 0)),
		"arms_cancelled": power_ups.arms_cancelled,
	}


## "Export log" (Settings, M1 developer section).
func export_log() -> void:
	playtest_log.export_log()


# --- Coins and the Ocean Book (m2-design.md 2.3, 4.3, 4.4, 10.2) -------------

## The economy the power-ups spend from (one per process, `PowerUps.shared`;
## tests may give their own). Null only in a bare test set-up.
func economy() -> Economy:
	return power_ups.economy if power_ups != null else null


func _reset_m4_results() -> void:
	revives = 0
	extra_drops_used = 0
	ad_offers = 0
	ad_taps = 0
	ad_rewards = 0
	coins_paid = 0
	_end_cause = ""
	_end_offer_open = false
	_log_pending = ""
	_best_submit_pending = false
	_retired_state.clear()


func _reset_m2_results() -> void:
	coins_earned = 0
	book_unlocks.clear()
	book_coins = 0
	waves_meter = 0
	_coins_awarded = false
	_pending_toasts.clear()


## Pays the game's coins (2.1) and saves them with the book counts, once per
## game: at the start of the sink, or at Restart / Home from a running game.
## The app closing or going to the background never calls this. A revived
## game (m4 6.4) pays again at its final end, only the difference from what it
## already paid; `coins_earned` is what this end paid (the Game Over "+N").
func _award_coins() -> void:
	# A level never pays the M2 formula (m3 2.6); its coins come from the runner.
	if _coins_awarded or in_level_mode():
		return
	_coins_awarded = true
	var bank: Economy = economy()
	if bank == null:
		return
	coins_earned = bank.award_game_rest(score.score, score.largest_size, whale_clears, coins_paid)
	coins_paid += coins_earned


## The book counts are saved at the end of a game; this saves them when the
## app goes to the background or closes (10.2). It adds no coin.
func _save_book_counts() -> void:
	var bank: Economy = economy()
	if bank != null and state != State.MENU:
		bank.store.save()


## A creature of `size` entered the pool (dropped, merged or made by a Pearl;
## never a special, a Shrink or a waiting piece, 4.3): it is counted, and the
## first one unlocks its entry with its coins (saved at once by `Economy`).
## From `book_toast_min_size` up the unlock queues its toast and cue.
func _enter_pool(size: int) -> void:
	var bank: Economy = economy()
	if bank == null:
		return
	var was_unlocked: bool = bank.store.is_unlocked(size)
	bank.piece_entered_pool(size)
	if was_unlocked or not bank.store.is_unlocked(size):
		return
	book_unlocks.append(size)
	book_coins += bank.book_reward(size)
	if bank.shows_book_toast(size):
		_pending_toasts.append({"size": size, "wait": BOOK_TOAST_DELAY_S})


## In play only (Pause, the celebration and the sink hold it): the oldest
## waiting toast shows BOOK_TOAST_DELAY_S after its merge, never while
## `whale_chord` sounds (the blue whale's toast waits for the celebration and
## the chord, m2-audio-spec 3.3), and not while the hint pill is up (the
## pill wins; it is tried again next tick, for up to `powerup_arm_timeout_s`,
## then the toast and its cue are dropped: Game Over still lists the entry).
## `book_unlock` starts with the toast.
func _update_book_toasts(delta: float) -> void:
	if _pending_toasts.is_empty():
		return
	for entry: Dictionary in _pending_toasts:
		entry["wait"] = maxf(0.0, float(entry["wait"]) - delta)
	var first: Dictionary = _pending_toasts[0]
	if float(first["wait"]) > 0.0 or sound.is_sounding(SoundStub.CUE_WHALE):
		return
	var size: int = int(first["size"])
	if book_toast.is_valid() and not bool(book_toast.call(size)):
		first["refused"] = float(first.get("refused", 0.0)) + delta
		if float(first["refused"]) > balance.get_float("powerup_arm_timeout_s"):
			_pending_toasts.pop_front()
		return
	_pending_toasts.pop_front()
	sound.play(SoundStub.CUE_BOOK_UNLOCK)
	if not _pending_toasts.is_empty():
		var hold: float = balance.get_float("book_toast_s") + BOOK_TOAST_IN_OUT_S
		_pending_toasts[0]["wait"] = maxf(float(_pending_toasts[0]["wait"]), hold)


## Toasts queued and not shown yet (for tests).
func pending_book_toasts() -> int:
	return _pending_toasts.size()


## Test isolation (like `PlaytestLog`, SOU-144): under the headless test
## runner the shared economy on the player's `progress.cfg` is replaced, once,
## by one on TEST_PROGRESS_PATH, so no test game pays coins into or unlocks
## entries in the player's real file.
func _isolate_progress_in_tests() -> void:
	if not PlaytestLog.is_test_run() or power_ups.economy == null:
		return
	if power_ups.economy.store.path != ProgressStore.SAVE_PATH:
		return
	var tunables: Balance = power_ups.balance
	var stand_in: Economy = Economy.new(ProgressStore.load_from(tunables, TEST_PROGRESS_PATH), tunables)
	stand_in.grant_start_inventory()
	power_ups.economy = stand_in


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
## - A Wave sweep does not lock input (m2-design.md 6.2, AC-43): a tap during
##   it drops or is kept like any other tap.
## - Taps are accepted only in play: in the celebration, the sink and after
##   Game Over nothing happens, now or on resume.
## - The HUD band above the playfield never drops; beside the pool or below
##   the floor does, with the x clamped.
## - During the cooldown the tap is kept and the latest x wins, except in the
##   `auto_drop_tap_guard_s` after an auto-drop: then it drops nothing and is
##   not kept (section 4). A tap drop never starts the guard.
## - With a power-up armed the tap picks a target or cancels, and never drops
##   (m2-design.md 3.3); this works during a sweep too.
func pointer_pressed(screen_position: Vector2, pointer_id: int = 0) -> void:
	var first: bool = _counted_fingers.is_empty()
	_counted_fingers.erase(pointer_id)
	_counted_fingers.append(pointer_id)
	if not first:
		return
	if state != State.PLAYING:
		return
	if _assist_armed:
		if in_play_area(screen_position):
			_assist_tap(_to_world(screen_position))
		return
	if power_ups.is_armed():
		if in_play_area(screen_position):
			_power_up_tap(_to_world(screen_position))
		return
	if not in_play_area(screen_position):
		return
	# A level out of drops: a tap drops nothing and is not kept (m3 2.3).
	if in_level_mode() and not level_runner.can_drop():
		return
	if in_auto_drop_guard():
		return
	var x: float = _to_world(screen_position).x
	if _held != null:
		_drop_held(x)
	elif balance.get_bool("drop_buffer_release"):
		_drop_queued = true
		_queued_drop_x = x


## True within `auto_drop_tap_guard_s` of play time after an auto-drop.
func in_auto_drop_guard() -> bool:
	return play_time - _auto_drop_time < drop_timer.tap_guard_s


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
