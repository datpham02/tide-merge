extends TestCase
## Power-ups (m2-design.md section 3; acceptance AC-8 to AC-20, AC-52 and
## AC-55 as far as they run headless): arming, cancelling, the timeout, the
## target rules and picking, Pop, Shrink, Wave now and the free meter wave,
## and when nothing works. The state machine runs on its own with a test
## save file; the effects run on the game scene under real physics. Every
## wait is a bounded number of physics ticks; the save, the best score and the
## playtest log go to test files.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const MAX_FRAMES: int = 400
const VARIANTS: Array[String] = [
	SettingsStore.VARIANT_NONE, SettingsStore.VARIANT_TILT,
	SettingsStore.VARIANT_TIDE, SettingsStore.VARIANT_BOTH,
]
const POP: String = PowerUps.POP
const SHRINK: String = PowerUps.SHRINK
const WAVE: String = PowerUps.WAVE

## Per-run test files (SOU-168): every checkout shares one `user://` folder.
var PROGRESS_PATH: String = unique_user_path("test_power_ups_progress.cfg")
var LOG_PATH: String = unique_user_path("test_power_ups_log.csv")
var BEST_PATH: String = unique_user_path("test_power_ups_best.cfg")

## The shared instance's own economy, put back after each game test.
var _real_economy: Economy = null
## Listeners a test put on a shared signal, removed again in `_shut_down`.
var _listeners: Array[Dictionary] = []


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for path: String in [PROGRESS_PATH, PROGRESS_PATH + ".bak", PROGRESS_PATH + ".tmp", LOG_PATH, BEST_PATH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _ticks(seconds: float) -> int:
	return int(ceil(seconds * physics_hz()))


func _wait_until(condition: Callable, limit: int = MAX_FRAMES) -> int:
	var frames: int = 0
	while frames < limit and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


## An economy on the test file holding `pop`, `shrink` and `wave` items.
func _economy(pop: int, shrink: int, wave: int) -> Economy:
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, PROGRESS_PATH)
	store.starter_granted = true
	store.power_ups[POP] = pop
	store.power_ups[SHRINK] = shrink
	store.power_ups[WAVE] = wave
	store.save()
	return Economy.new(store, balance)


## The count of `kind` as saved in the test file (a fresh read).
func _saved(kind: String) -> int:
	return ProgressStore.load_from(Balance.load_default(), PROGRESS_PATH).power_up_count(kind)


## A state machine on its own, enabled, with its own meter.
func _machine(pop: int = 1, shrink: int = 1, wave: int = 1) -> PowerUps:
	_remove_files()
	var balance: Balance = Balance.load_default()
	var machine: PowerUps = PowerUps.new(balance, _economy(pop, shrink, wave), WaveMeter.new(balance))
	machine.set_enabled(true)
	return machine


func _boot(variant: String = SettingsStore.VARIANT_NONE, pop: int = 1, shrink: int = 1, wave: int = 1) -> Node2D:
	_remove_files()
	SettingsStore.shared().set_variant(variant)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	tree().root.add_child(game)
	game.playtest_log = PlaytestLog.new(LOG_PATH)
	game.score.path = BEST_PATH
	game.score.load_best()
	_real_economy = game.power_ups.economy
	game.power_ups.economy = _economy(pop, shrink, wave)
	game._start_game()
	await step_physics(2)
	game.sound.reset_counts()
	return game


func _shut_down(game: Node2D) -> void:
	await step_physics(2)
	tree().paused = false
	Input.action_release(HudScreen.ACTION_TILT_RIGHT)
	game._set_lateral(0.0)
	tree().root.remove_child(game)
	for entry: Dictionary in _listeners:
		var source: Signal = entry["signal"]
		if source.is_connected(entry["callable"]):
			source.disconnect(entry["callable"])
	_listeners.clear()
	game.power_ups.new_game()
	game.power_ups.economy = _real_economy
	game.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


## The Tilt force in every variant (the right tilt button in Tilt and Both).
func _push_sideways(game: Node2D, variant: String) -> void:
	if variant == SettingsStore.VARIANT_TILT or variant == SettingsStore.VARIANT_BOTH:
		Input.action_press(HudScreen.ACTION_TILT_RIGHT)
	else:
		game._set_lateral(game.balance.get_float("tilt_max_lateral_g"))


## A piece of `code` resting on the floor at pool x `x_units`.
func _on_floor(game: Node2D, code: int, x_units: float) -> Piece:
	var radius: float = SpecialPieces.radius_units(code, game.balance) if SpecialPieces.is_special(code) else game.balance.radius_units(code)
	var at: Vector2 = Vector2(game.layout.units_to_x(x_units), game.layout.height_to_y(radius))
	return game._create_pool_piece(code, at, Vector2.ZERO)


## A counted tap at pool point `point`, the way a finger does it.
func _tap(game: Node2D, point: Vector2, pointer_id: int = 0) -> void:
	game.pointer_pressed(game._world.get_global_transform() * point, pointer_id)
	game.pointer_released(pointer_id)


## Connects `callable` to a shared signal for this test only.
func _listen(source: Signal, callable: Callable) -> void:
	source.connect(callable)
	_listeners.append({ "signal": source, "callable": callable })


func _gone(piece: Variant) -> bool:
	return not is_instance_valid(piece) or (piece as Node).is_queued_for_deletion() or (piece as Node).get_parent() == null


func _cue(game: Node2D, cue: String) -> int:
	return game.sound.count(cue)


# --- Target rules (3.2) ------------------------------------------------------

func test_the_design_values_are_in_the_data_file() -> bool:
	var balance: Balance = Balance.load_default()
	assert_eq(balance.get_int("powerup_max_target_size"), 9, "powerup_max_target_size")
	assert_eq(balance.get_int("shrink_min_size"), 2, "shrink_min_size")
	assert_eq(balance.get_float("powerup_arm_timeout_s"), 8.0, "powerup_arm_timeout_s")
	assert_eq(balance.get_float("powerup_target_slop_units"), 2.0, "powerup_target_slop_units")
	assert_eq(balance.get_int("haptic_powerup_ms"), 30, "haptic_powerup_ms")
	return true


func test_valid_targets_per_size_and_special() -> bool:
	# AC-9, AC-10, AC-39 and the 7.1 table: Pop 1..9, a Pearl, a Jellyfish;
	# Shrink 2..9; never a whale, a blue whale, a Buoy or a special for Shrink.
	var game: Node2D = await _boot()
	var balance: Balance = game.balance
	for size: int in range(1, 12):
		var piece: Piece = Piece.create(size, balance, game.layout, game.textures)
		piece.enter_pool(Vector2.ZERO)
		assert_eq(PowerUps.is_valid_target(POP, piece, balance), size <= 9, "Pop on size %d" % size)
		assert_eq(PowerUps.is_valid_target(SHRINK, piece, balance), size >= 2 and size <= 9, "Shrink on size %d" % size)
		assert_true(not PowerUps.is_valid_target(WAVE, piece, balance), "Wave now has no target (size %d)" % size)
		piece.free()
	for code: int in SpecialPieces.KINDS:
		var special: Piece = Piece.create_special(code, balance, game.layout, game.textures)
		special.enter_pool(Vector2.ZERO)
		var poppable: bool = code == SpecialPieces.PEARL or code == SpecialPieces.JELLYFISH
		assert_eq(PowerUps.is_valid_target(POP, special, balance), poppable, "Pop on a %s" % SpecialPieces.display_name(code))
		assert_true(not PowerUps.is_valid_target(SHRINK, special, balance), "Shrink never on a %s" % SpecialPieces.display_name(code))
		special.free()
	# Not pool pieces: the waiting piece, a lifted piece, a piece in a merge,
	# a piece going away.
	var held: Piece = Piece.create(4, balance, game.layout, game.textures)
	held.hold()
	assert_true(not PowerUps.is_valid_target(POP, held, balance), "never the waiting piece")
	held.free()
	var lifted: Piece = _on_floor(game, 3, 20.0)
	var buoy: Piece = _on_floor(game, SpecialPieces.BUOY, 60.0)
	game._clip_buoy(buoy, lifted)
	assert_true(not game.is_power_up_target(POP, lifted), "never a lifted piece")
	assert_true(not game.is_power_up_target(POP, buoy), "never a Buoy")
	var claimed: Piece = _on_floor(game, 4, 85.0)
	assert_true(not PowerUps.is_valid_target(POP, claimed, balance, true), "never a piece in a merge")
	claimed.is_fading = true
	assert_true(not PowerUps.is_valid_target(POP, claimed, balance), "never a piece going away")
	await _shut_down(game)
	return true


func test_target_picking_inside_then_slop_and_the_smaller_wins_a_tie() -> bool:
	# 3.3 item 6.
	var game: Node2D = await _boot()
	var crab: Piece = _on_floor(game, 3, 20.0)
	var puffer: Piece = _on_floor(game, 5, 60.0)
	var pieces: Array[Piece] = [crab, puffer]
	var slop: float = game.layout.px(game.balance.get_float("powerup_target_slop_units"))
	assert_eq(PowerUps.pick_target(pieces, crab.position, slop), crab, "the bubble that contains the point")
	var near: Vector2 = puffer.position + Vector2(puffer.radius_px + slop * 0.5, 0.0)
	assert_eq(PowerUps.pick_target(pieces, near, slop), puffer, "a point just outside a bubble picks it within the slop")
	var far: Vector2 = puffer.position + Vector2(puffer.radius_px + slop * 1.5, 0.0)
	assert_eq(PowerUps.pick_target(pieces, far, slop), null, "beyond the slop nothing is picked")
	# A point exactly as far from both edges: the smaller piece wins.
	var gap: float = slop * 0.5
	var a: Piece = _on_floor(game, 2, 40.0)
	var b: Piece = _on_floor(game, 4, 40.0)
	var point: Vector2 = Vector2(500.0, 500.0)
	a.position = point + Vector2(-(a.radius_px + gap), 0.0)
	b.position = point + Vector2(b.radius_px + gap, 0.0)
	var tie: Array[Piece] = [b, a]
	assert_eq(PowerUps.pick_target(tie, point, slop), a, "at a tie the smaller piece wins")
	await _shut_down(game)
	return true


# --- Arming and cancelling (3.3, AC-12) --------------------------------------

func test_arm_only_when_owned_and_cancel_by_slot_back_and_timeout() -> bool:
	var machine: PowerUps = _machine(1, 0, 1)
	var events: Array[String] = []
	machine.armed.connect(func(kind: String) -> void: events.append("armed " + kind))
	machine.cancelled.connect(func(kind: String, _reason: PowerUps.CancelReason) -> void: events.append("cancelled " + kind))
	machine.slot_rejected.connect(func(kind: String) -> void: events.append("rejected " + kind))
	machine.tap_slot(SHRINK)
	assert_true(not machine.is_armed(), "×0 does not arm")
	assert_eq(events, ["rejected shrink"], "×0 shakes the slot")
	events.clear()
	machine.tap_slot(POP)
	assert_eq(machine.armed_kind, POP, "a tap arms")
	machine.tap_slot(POP)
	assert_true(not machine.is_armed(), "a second tap on the armed slot cancels")
	assert_eq(events, ["armed pop", "cancelled pop"], "armed then cancelled")
	assert_eq(machine.arms_cancelled, 1, "a slot cancel is logged")
	machine.tap_slot(POP)
	assert_true(machine.handle_back(), "Back cancels an arm and is used up")
	assert_true(not machine.handle_back(), "a Back with nothing armed is left for Pause")
	assert_eq(machine.arms_cancelled, 2, "a Back cancel is logged")
	machine.tap_slot(POP)
	var timeout: float = machine.balance.get_float("powerup_arm_timeout_s")
	machine.step(timeout - 0.1)
	assert_true(machine.is_armed(), "still armed before the timeout")
	machine.step(0.1)
	assert_true(not machine.is_armed(), "the timeout cancels")
	assert_eq(machine.arms_cancelled, 3, "a timeout is logged")
	# The arm moves to another slot (3.3 item 5), not a logged cancel.
	machine.tap_slot(POP)
	machine.tap_slot(WAVE)
	assert_eq(machine.armed_kind, WAVE, "tapping the other slot moves the arm")
	assert_eq(machine.arms_cancelled, 3, "a move is not a logged cancel")
	machine.set_enabled(false, PowerUps.CancelReason.PAUSE)
	assert_true(not machine.is_armed(), "turning the tray off cancels")
	assert_eq(machine.arms_cancelled, 3, "a Pause cancel is not logged")
	machine.tap_slot(POP)
	assert_true(not machine.is_armed(), "a disabled tray does nothing")
	assert_eq(machine.count(POP), 1, "nothing was spent")
	assert_eq(machine.count(WAVE), 1, "nothing was spent")
	assert_eq(_saved(POP), 1, "nothing was saved as spent")
	_remove_files()
	return true


func test_empty_water_cancels_and_drops_nothing_then_the_next_tap_drops() -> bool:
	# AC-12, AC-55: ui_tap for the arm and the cancel.
	var game: Node2D = await _boot()
	await _wait_until(func() -> bool: return game._held != null)
	var drops: int = game.drops
	game.power_ups.tap_slot(POP)
	assert_true(game.power_ups.is_armed(), "armed")
	if game.settings.sound:
		assert_eq(_cue(game, SoundStub.CUE_UI_TAP), 1, "ui_tap on arm")
	_tap(game, Vector2(game.layout.units_to_x(50.0), game.layout.height_to_y(60.0)))
	assert_true(not game.power_ups.is_armed(), "a tap on empty water cancels")
	assert_eq(game.drops, drops, "and drops nothing")
	if game.settings.sound:
		assert_eq(_cue(game, SoundStub.CUE_UI_TAP), 2, "ui_tap on cancel")
	assert_eq(game.power_ups.count(POP), 1, "nothing spent")
	_tap(game, Vector2(game.layout.units_to_x(50.0), game.layout.height_to_y(60.0)))
	assert_eq(game.drops, drops + 1, "the next tap drops normally")
	await _shut_down(game)
	return true


func test_a_tap_kept_during_the_cooldown_is_discarded_when_a_slot_is_armed() -> bool:
	# AC-13.
	var game: Node2D = await _boot()
	await _wait_until(func() -> bool: return game._held != null)
	var water: Vector2 = Vector2(game.layout.units_to_x(30.0), game.layout.height_to_y(60.0))
	_tap(game, water)
	var drops: int = game.drops
	assert_true(game._held == null, "in the cooldown")
	_tap(game, water)
	assert_true(game._drop_queued, "a tap during the cooldown is kept")
	game.power_ups.tap_slot(POP)
	assert_true(not game._drop_queued, "arming discards it")
	await step_physics(_ticks(game.balance.get_float("drop_cooldown_max")) + 2)
	assert_eq(game.drops, drops, "the kept tap never drops")
	await _shut_down(game)
	return true


func test_a_second_finger_does_not_pick() -> bool:
	# AC-15: only the first counted finger picks.
	var game: Node2D = await _boot()
	var crab: Piece = _on_floor(game, 3, 30.0)
	await step_physics(5)
	game.power_ups.tap_slot(POP)
	game.pointer_pressed(game._world.get_global_transform() * Vector2(game.layout.units_to_x(80.0), game.layout.height_to_y(80.0)), 0)
	assert_true(not game.power_ups.is_armed(), "the first finger on water cancels")
	game.power_ups.tap_slot(POP)
	game.pointer_pressed(game._world.get_global_transform() * crab.position, 1)
	assert_true(game.power_ups.is_armed(), "a second finger does not pick")
	assert_true(not _gone(crab), "the crab stays")
	game.pointer_released(1)
	game.pointer_released(0)
	_tap(game, crab.position)
	assert_true(_gone(crab), "once every finger lifted, a tap picks")
	await _shut_down(game)
	return true


# --- Pop (AC-8, AC-9, AC-20) -------------------------------------------------

func test_pop_removes_a_clownfish_spends_one_and_gives_nothing() -> bool:
	var game: Node2D = await _boot()
	var clownfish: Piece = _on_floor(game, 4, 30.0)
	await step_physics(10)
	game.wave.record_merge()
	var meter: int = game.wave.value
	var combo: int = game.wave.combo
	var score: int = game.score.score
	var drops: int = game.drops
	var merges: int = game.merges
	var used: Array[String] = []
	_listen(game.power_ups.used, func(kind: String) -> void: used.append(kind))
	game.power_ups.tap_slot(POP)
	assert_true(game.power_ups.valid_targets.is_empty(), "targets are reported on the next physics tick")
	await step_physics(1)
	assert_true(game.power_ups.valid_targets.has(clownfish), "the clownfish pulses as a valid target")
	_tap(game, clownfish.position)
	assert_true(_gone(clownfish), "the clownfish is removed")
	assert_eq(used, [POP], "one Pop used")
	assert_eq(game.power_ups.count(POP), 0, "×1 to ×0")
	assert_eq(_saved(POP), 0, "saved at once")
	assert_true(not game.power_ups.is_armed(), "the arm ends")
	assert_eq(game.score.score, score, "no score")
	assert_eq(game.drops, drops, "no drop")
	assert_eq(game.merges, merges, "no merge")
	assert_eq(game.wave.value, meter, "the meter is unchanged")
	assert_eq(game.wave.combo, combo, "the combo is unchanged")
	assert_eq(game.power_ups.pops, 1, "counted for the log")
	if game.settings.sound:
		assert_eq(_cue(game, SoundStub.CUE_DROP_SWAP), 1, "drop_swap for Pop")
		assert_eq(game.sound.last_pitch, 1.0, "at pitch 1.0")
	await _shut_down(game)
	return true


func test_pop_on_a_whale_shakes_and_spends_nothing_pearl_and_jellyfish_are_valid() -> bool:
	var game: Node2D = await _boot(SettingsStore.VARIANT_NONE, 3, 1, 1)
	var whale: Piece = _on_floor(game, 10, 28.0)
	var pearl: Piece = _on_floor(game, SpecialPieces.PEARL, 70.0)
	var jelly: Piece = _on_floor(game, SpecialPieces.JELLYFISH, 88.0)
	await step_physics(5)
	var rejected: Array[Piece] = []
	_listen(game.power_ups.target_rejected, func(piece: Piece) -> void: rejected.append(piece))
	game.power_ups.tap_slot(POP)
	_tap(game, whale.position)
	assert_true(not _gone(whale), "a whale is never popped")
	assert_eq(rejected, [whale], "the whale shakes")
	assert_true(game.power_ups.is_armed(), "the slot stays armed")
	assert_eq(game.power_ups.count(POP), 3, "nothing spent")
	# The waiting piece is no target either.
	await _wait_until(func() -> bool: return game._held != null)
	var held: Piece = game._held
	_tap(game, held.position)
	assert_true(game._held == held and not _gone(held), "the waiting piece stays and does not drop")
	assert_true(game.power_ups.is_armed(), "still armed")
	if is_instance_valid(pearl) and not pearl.is_queued_for_deletion():
		_tap(game, pearl.position)
		assert_true(_gone(pearl), "a Pearl is popped")
	else:
		assert_true(false, "the Pearl was still there to pop")
	game.power_ups.tap_slot(POP)
	_tap(game, jelly.position)
	assert_true(_gone(jelly), "a Jellyfish is popped")
	assert_eq(game.power_ups.count(POP), 1, "two Pops used")
	await _shut_down(game)
	return true


# --- Shrink (AC-10, AC-11) ---------------------------------------------------

func test_shrink_makes_an_octopus_a_turtle_at_the_same_centre_and_velocity() -> bool:
	var game: Node2D = await _boot()
	var octopus: Piece = _on_floor(game, 7, 30.0)
	var plankton: Piece = _on_floor(game, 1, 70.0)
	var whale: Piece = _on_floor(game, 10, 80.0)
	await step_physics(5)
	game.power_ups.tap_slot(SHRINK)
	_tap(game, plankton.position)
	assert_eq(plankton.size, 1, "a plankton cannot be shrunk")
	assert_true(game.power_ups.is_armed(), "still armed after an invalid target")
	_tap(game, whale.position)
	assert_eq(whale.size, 10, "a whale cannot be shrunk")
	assert_eq(game.power_ups.count(SHRINK), 1, "nothing spent")
	octopus.linear_velocity = Vector2(30.0, -20.0)
	var centre: Vector2 = octopus.position
	var velocity: Vector2 = octopus.linear_velocity
	var dropped_at: float = octopus.dropped_at
	var score: int = game.score.score
	var meter: int = game.wave.value
	game.score.largest_size = 0
	_tap(game, centre)
	assert_eq(octopus.size, 6, "size 7 becomes size 6")
	assert_eq(octopus.position, centre, "at the same centre")
	assert_eq(octopus.linear_velocity, velocity, "with the same velocity")
	assert_true(is_equal_approx(octopus.circle_shape.radius, game.layout.px(game.balance.radius_units(6))), "the collider takes the new radius at once")
	assert_eq(octopus.visual.size, 6, "the picture is the turtle's")
	assert_eq(octopus.dropped_at, dropped_at, "no new drop_exempt_time")
	assert_eq(game.score.score, score, "no score")
	assert_eq(game.score.largest_size, 0, "no largest-creature (book) count")
	assert_eq(game.wave.value, meter, "the meter is unchanged")
	assert_eq(game.power_ups.count(SHRINK), 0, "one Shrink used")
	assert_eq(_saved(SHRINK), 0, "saved")
	if game.settings.sound:
		assert_eq(game.sound.last_cue, SoundStub.CUE_DROP_SWAP, "drop_swap for Shrink")
		assert_eq(game.sound.last_pitch, PowerUps.SHRINK_CUE_PITCH, "at pitch 0.8")
	await _shut_down(game)
	return true


func test_a_turtle_shrunk_to_a_puffer_merges_with_a_puffer() -> bool:
	# AC-11 and AC-44: a Shrink-caused merge is a normal merge and feeds the meter.
	var game: Node2D = await _boot()
	var puffer: Piece = _on_floor(game, 5, 30.0)
	var gap: float = game.balance.radius_units(5) + game.balance.radius_units(5) + 0.5
	var turtle: Piece = _on_floor(game, 6, 30.0 + gap + 2.0)
	await step_physics(10)
	var merges: int = game.merges
	var score: int = game.score.score
	game.power_ups.tap_slot(SHRINK)
	_tap(game, turtle.position)
	assert_eq(turtle.size, 5, "the turtle is a puffer now")
	# The two puffers touch once the smaller one settles; push them together.
	turtle.linear_velocity = Vector2(-200.0, 0.0)
	await _wait_until(func() -> bool: return game.merges > merges, 200)
	assert_eq(game.merges, merges + 1, "they merge")
	assert_eq(game.score.score - score, game.merge_rules.score_for(6), "with the normal turtle score")
	assert_true(game.wave.value > 0, "the merge feeds the meter")
	assert_true(_gone(puffer), "the old puffer is gone")
	await _shut_down(game)
	return true


# --- Loss rule (AC-16) -------------------------------------------------------

func test_a_pop_in_the_last_frame_of_the_loss_timer_wins() -> bool:
	var game: Node2D = await _boot()
	var line: float = game.line_height
	var jelly: Piece = game._create_pool_piece(SpecialPieces.JELLYFISH, Vector2(game.layout.units_to_x(50.0), game.layout.height_to_y(line + 10.0)), Vector2.ZERO)
	jelly.stick()
	await step_physics(2)
	assert_true(game.loss.timer > 0.0, "the stuck Jellyfish over the line runs the loss timer")
	var grace: float = game.balance.get_float("loss_grace_seconds")
	game.loss.timer = grace - 0.5 / float(physics_hz())
	game.power_ups.tap_slot(POP)
	_tap(game, jelly.position)
	assert_true(_gone(jelly), "popped before the loss check")
	await step_physics(1)
	assert_eq(game.state, game.State.PLAYING, "no loss")
	assert_eq(game.loss.timer, 0.0, "the loss timer is back at 0")
	# A shrunk piece over the line still counts (no new exempt time).
	var shark: Piece = game._create_pool_piece(9, Vector2(game.layout.units_to_x(50.0), game.layout.height_to_y(line + 25.0)), Vector2.ZERO)
	shark.freeze = true
	shark.dropped_at = game.play_time - 5.0
	game.power_ups.tap_slot(SHRINK)
	_tap(game, shark.position)
	assert_eq(shark.size, 8, "shrunk")
	assert_true(game.loss.counts(shark.centre_height(game.layout), 0.0, shark.seconds_since_drop(game.play_time), line, false), "it still counts for the loss rule")
	await _shut_down(game)
	return true


# --- When nothing works (AC-14, AC-17) ---------------------------------------

func test_the_drop_timer_runs_while_armed_and_a_use_keeps_next_and_the_cooldown() -> bool:
	var game: Node2D = await _boot()
	await _wait_until(func() -> bool: return game._held != null)
	# The drop timer on for this game, whatever the data file says (SOU-141).
	game.balance.values["drop_timer_enabled"] = true
	game._start_drop_timer(game._held.size, true)
	assert_true(game.drop_timer.is_running(), "the drop timer runs")
	var crab: Piece = _on_floor(game, 3, 30.0)
	await step_physics(3)
	var remaining: float = game.drop_timer.remaining
	game.power_ups.tap_slot(POP)
	await step_physics(10)
	assert_true(game.drop_timer.remaining < remaining, "the drop timer keeps running while armed")
	var next: int = game.queue.next()
	var timer_now: float = game.drop_timer.remaining
	var cooldown: float = game._cooldown
	_tap(game, crab.position)
	assert_true(_gone(crab), "popped")
	assert_eq(game.queue.next(), next, "Next is unchanged")
	assert_eq(game.drop_timer.remaining, timer_now, "the drop timer is not reset")
	assert_eq(game._cooldown, cooldown, "no cooldown starts")
	await _shut_down(game)
	return true


func test_no_power_up_in_pause_the_celebration_the_sink_or_on_the_menu() -> bool:
	var game: Node2D = await _boot()
	var crab: Piece = _on_floor(game, 3, 30.0)
	await step_physics(3)
	# Pause cancels an arm and blocks the tray.
	game.power_ups.tap_slot(POP)
	game._set_paused(true)
	assert_true(not game.power_ups.is_armed(), "Pause cancels the arm")
	game.power_ups.tap_slot(POP)
	assert_true(not game.power_ups.is_armed(), "nothing arms in Pause")
	game._set_paused(false)
	await step_physics(1)
	# The celebration cancels an arm, and nothing arms during it.
	game.power_ups.tap_slot(POP)
	game._start_whale_clear()
	assert_true(not game.power_ups.is_armed(), "the celebration cancels the arm")
	game.power_ups.tap_slot(SHRINK)
	game.power_ups.tap_slot(WAVE)
	assert_true(not game.power_ups.is_armed(), "nothing arms in the celebration")
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING)
	assert_true(game.power_ups.is_enabled(), "the tray works again after it")
	# The sink.
	game.power_ups.tap_slot(POP)
	game._start_game_over()
	assert_true(not game.power_ups.is_armed(), "the sink cancels the arm")
	game.power_ups.tap_slot(POP)
	assert_true(not game.power_ups.is_armed(), "nothing arms in the sink")
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)
	game.power_ups.tap_slot(POP)
	assert_true(not game.power_ups.is_armed(), "nothing arms on Game Over")
	game.abandon_game()
	game.power_ups.tap_slot(POP)
	assert_true(not game.power_ups.is_armed(), "nothing arms on the menu")
	assert_eq(game.power_ups.count(POP), 1, "nothing was spent")
	assert_eq(game.power_ups.count(SHRINK), 1, "nothing was spent")
	assert_eq(game.power_ups.count(WAVE), 1, "nothing was spent")
	assert_eq(game.power_ups.arms_cancelled, 0, "Pause and the rest are no logged cancels")
	await _shut_down(game)
	return true


# --- Wave slot (AC-18, AC-19, AC-20) -----------------------------------------

func test_wave_slot_full_meter_is_free_and_wave_now_takes_two_taps() -> bool:
	var game: Node2D = await _boot()
	_on_floor(game, 1, 20.0)
	_on_floor(game, 2, 40.0)
	_on_floor(game, 1, 60.0)
	_on_floor(game, 2, 80.0)
	await step_physics(5)
	# Meter full: one tap sweeps free; the meter resets; Wave count unchanged.
	for _merge: int in 9:
		game.wave.record_merge()
	assert_true(game.wave.is_ready(), "the meter is full")
	game.power_ups.tap_slot(WAVE)
	assert_true(game.is_sweeping(), "one tap sweeps")
	assert_true(not game.power_ups.is_slot_enabled(WAVE), "the Wave slot is greyed during the sweep")
	assert_true(game.power_ups.is_slot_enabled(POP), "the others are not")
	await _wait_until(func() -> bool: return not game.is_sweeping())
	assert_eq(game.wave.value, 0, "the meter resets")
	assert_eq(game.power_ups.count(WAVE), 1, "owned Wave count unchanged")
	# Meter not full, ×1: the first tap arms, the second sweeps and spends one.
	_on_floor(game, 1, 30.0)
	_on_floor(game, 2, 70.0)
	await step_physics(5)
	game.wave.record_merge()
	game.wave.record_merge()
	var meter: int = game.wave.value
	var combo: int = game.wave.combo
	game.power_ups.tap_slot(WAVE)
	assert_eq(game.power_ups.armed_kind, WAVE, "the first tap arms Wave now")
	assert_true(not game.is_sweeping(), "and does not sweep yet")
	game.power_ups.tap_slot(WAVE)
	assert_true(game.is_sweeping(), "the second tap sweeps")
	assert_eq(game.power_ups.count(WAVE), 0, "Wave goes to ×0")
	assert_eq(_saved(WAVE), 0, "saved")
	assert_true(not game.wave.frozen, "Wave now does not freeze the meter")
	await _wait_until(func() -> bool: return not game.is_sweeping())
	assert_true(game.wave_pop_xs.size() >= 2, "it removed the plankton and the shrimp")
	assert_eq(game.wave.value, meter, "the meter is unchanged")
	assert_eq(game.wave.combo, combo, "the combo is unchanged")
	assert_eq(game.power_ups.waves_bought, 1, "counted for the log")
	# Meter not full, ×0: the slot shakes.
	var rejected: Array[String] = []
	_listen(game.power_ups.slot_rejected, func(kind: String) -> void: rejected.append(kind))
	game.power_ups.tap_slot(WAVE)
	assert_eq(rejected, [WAVE], "×0 shakes the slot")
	assert_true(not game.power_ups.is_armed() and not game.is_sweeping(), "and nothing happens")
	await _shut_down(game)
	return true


func test_nothing_to_sweep_spends_nothing_and_leaves_the_meter_full() -> bool:
	# AC-19, both sources.
	var game: Node2D = await _boot()
	_on_floor(game, 3, 30.0)
	await step_physics(5)
	var rejected: Array[String] = []
	_listen(game.power_ups.slot_rejected, func(kind: String) -> void: rejected.append(kind))
	game.power_ups.tap_slot(WAVE)
	assert_eq(game.power_ups.armed_kind, WAVE, "Wave now arms")
	game.power_ups.tap_slot(WAVE)
	assert_true(not game.is_sweeping(), "no sweep with nothing to sweep")
	assert_eq(game.power_ups.count(WAVE), 1, "nothing spent")
	game.power_ups.cancel(PowerUps.CancelReason.SLOT)
	for _merge: int in 9:
		game.wave.record_merge()
	game.power_ups.tap_slot(WAVE)
	assert_true(not game.is_sweeping(), "a full meter with nothing to sweep does not sweep")
	assert_true(game.wave.is_full(), "and stays full")
	assert_eq(rejected, [WAVE, WAVE], "the slot shakes each time")
	await _shut_down(game)
	return true


func test_pop_and_shrink_work_during_a_sweep() -> bool:
	# 3.2: the sweep greys only the Wave slot.
	var game: Node2D = await _boot()
	_on_floor(game, 1, 10.0)
	var crab: Piece = _on_floor(game, 3, 85.0)
	await step_physics(5)
	for _merge: int in 9:
		game.wave.record_merge()
	game.power_ups.tap_slot(WAVE)
	assert_true(game.is_sweeping(), "a sweep runs")
	game.power_ups.tap_slot(POP)
	_tap(game, crab.position)
	assert_true(_gone(crab), "Pop works during the sweep")
	await _shut_down(game)
	return true


# --- Twist variants (AC-52) --------------------------------------------------

func test_pop_shrink_and_wave_now_in_every_twist_variant() -> bool:
	for variant: String in VARIANTS:
		var game: Node2D = await _boot(variant)
		var crab: Piece = _on_floor(game, 3, 20.0)
		var shark: Piece = _on_floor(game, 9, 60.0)
		_on_floor(game, 1, 90.0)
		_push_sideways(game, variant)
		await step_physics(10)
		game.power_ups.tap_slot(POP)
		_tap(game, crab.position)
		assert_true(_gone(crab), "%s: Pop" % variant)
		game.power_ups.tap_slot(SHRINK)
		_tap(game, shark.position)
		assert_eq(shark.size, 8, "%s: Shrink" % variant)
		assert_true(game.power_ups.is_slot_enabled(WAVE), "%s: the Wave slot works" % variant)
		game.power_ups.tap_slot(WAVE)
		assert_eq(game.power_ups.armed_kind, WAVE, "%s: Wave now arms" % variant)
		game.power_ups.tap_slot(WAVE)
		assert_true(game.is_sweeping(), "%s: Wave now" % variant)
		await _wait_until(func() -> bool: return not game.is_sweeping())
		assert_eq(game.power_ups.count(POP) + game.power_ups.count(SHRINK) + game.power_ups.count(WAVE), 0, "%s: one of each used" % variant)
		await _shut_down(game)
	return true
