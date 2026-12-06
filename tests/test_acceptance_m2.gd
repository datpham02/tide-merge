extends TestCase
## M2 acceptance checks (SOU-152, docs/qa/m2-acceptance.md): the criteria of
## m2-design.md section 13 that no existing test covers, or covers in one
## variant only. Every check that section 7.2 lets differ by variant runs in
## None, Tilt, Tide and Both. Every save, best score, log and settings file is
## a per-process test file (never the player's `progress.cfg`, `best_score.cfg`,
## `playtest_log.csv` or `settings.cfg`); every wait is a bounded number of
## physics ticks.
##
## Two checks assert the DESIGNED behaviour and fail today because the build
## differs from the design (defects D1 and D2 in the report). They are named
## `test_known_defect_*`. Do not weaken or delete them: fix the product and
## they pass.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const MAX_FRAMES: int = 400
const VARIANTS: Array[String] = [
	SettingsStore.VARIANT_NONE, SettingsStore.VARIANT_TILT,
	SettingsStore.VARIANT_TIDE, SettingsStore.VARIANT_BOTH,
]
const POP: String = PowerUps.POP
const SHRINK: String = PowerUps.SHRINK
const WAVE: String = PowerUps.WAVE

var _progress_path: String = "user://test_acceptance_m2_progress_%d.cfg" % OS.get_process_id()
var _log_path: String = "user://test_acceptance_m2_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_acceptance_m2_best_%d.cfg" % OS.get_process_id()
## The shared power-ups' own economy, put back after each game test.
var _real_economy: Economy = null


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	for path: String in [_log_path, _best_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _ticks(seconds: float) -> int:
	return int(ceil(seconds * Engine.physics_ticks_per_second))


func _wait_until(condition: Callable, limit: int = MAX_FRAMES) -> int:
	var frames: int = 0
	while frames < limit and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


## An economy on the test file: the starter given (so nothing is a first
## launch), `owned` of each power-up, `coins` coins and no book entry.
func _economy(owned: int, coins: int = 0) -> Economy:
	_remove_files()
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
	store.starter_granted = true
	for kind: String in PowerUps.KINDS:
		store.power_ups[kind] = owned
	store.coins = coins
	store.save()
	return Economy.new(store, balance)


## The test file as a fresh read from disk (what a relaunch would load).
func _relaunch() -> ProgressStore:
	return ProgressStore.load_from(Balance.load_default(), _progress_path)


func _boot(variant: String, owned: int = 1) -> Node2D:
	SettingsStore.shared().set_variant(variant)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	tree().root.add_child(game)
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	_real_economy = game.power_ups.economy
	game.power_ups.economy = _economy(owned)
	game._start_game()
	await step_physics(2)
	game.sound.reset_counts()
	return game


func _shut_down(game: Node2D) -> void:
	await step_physics(2)
	tree().paused = false
	Input.action_release(HudScreen.ACTION_TILT_RIGHT)
	game._set_lateral(0.0)
	if game.get_parent() != null:
		game.get_parent().remove_child(game)
	game.power_ups.new_game()
	game.power_ups.economy = _real_economy
	game.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


## A creature or special of `code` resting on the floor at pool x `x_units`.
func _on_floor(game: Node2D, code: int, x_units: float) -> Piece:
	var radius: float = SpecialPieces.radius_units(code, game.balance) if SpecialPieces.is_special(code) else game.balance.radius_units(code)
	var at: Vector2 = Vector2(game.layout.units_to_x(x_units), game.layout.height_to_y(radius))
	return game._create_pool_piece(code, at, Vector2.ZERO)


func _clear_pool(game: Node2D) -> void:
	for piece: Piece in game._pool_pieces():
		game._remove_piece(piece)


## A counted tap at pool point `point`, the way a finger does it.
func _tap(game: Node2D, point: Vector2, pointer_id: int = 0) -> void:
	game.pointer_pressed(game._world.get_global_transform() * point, pointer_id)
	game.pointer_released(pointer_id)


func _gone(piece: Variant) -> bool:
	return not is_instance_valid(piece) or (piece as Node).is_queued_for_deletion() or (piece as Node).get_parent() == null


## A full meter: nine merges inside one combo window add 45, capped at 40.
func _fill_meter(game: Node2D) -> void:
	for _merge: int in 9:
		game.wave.record_merge()


## The sideways force of the Tilt twist in every variant (the right tilt
## button is held in Tilt and Both; the others get the same force directly).
func _push_sideways(game: Node2D, variant: String) -> void:
	if variant == SettingsStore.VARIANT_TILT or variant == SettingsStore.VARIANT_BOTH:
		Input.action_press(HudScreen.ACTION_TILT_RIGHT)
	else:
		game._set_lateral(game.balance.get_float("tilt_max_lateral_g"))


# --- Coins (AC-1, AC-2, AC-4, AC-29) -----------------------------------------

func test_ac4_the_balance_stays_between_0_and_the_cap_and_shows_as_an_integer() -> bool:
	var economy: Economy = _economy(1, 0)
	var cap: int = economy.balance.get_int("coins_max")
	assert_eq(cap, 99999, "coins_max is 99999")
	assert_eq(economy.add_coins(-500), 0, "a negative amount adds nothing")
	assert_eq(economy.coins(), 0, "the balance never goes below 0")
	economy.store.coins = cap - 10
	assert_eq(economy.add_coins(50), 10, "only what fits is added")
	assert_eq(economy.coins(), cap, "the balance stops at the cap")
	assert_eq(economy.award_game(1200, 7, 0), 38, "the game still reports its own earnings")
	assert_eq(economy.coins(), cap, "coins above the cap are lost")
	assert_eq(_relaunch().coins, cap, "the capped balance is what is saved")
	# A game worth nothing pays nothing (AC-1: score 39, largest 2 adds 0).
	assert_eq(economy.coins_for_game(39, 2, 0), 0, "39 points and a shrimp give 0")
	# The shown form is an integer with thin grouping, never a fraction or a sign.
	for value: int in [0, 7, 38, 1240, cap]:
		var text: String = UiFormat.score(value)
		assert_true(not text.contains(".") and not text.contains("-") and not text.contains(","), "'%s' is an integer form" % text)
	_remove_files()
	return true


func test_ac2_ac29_coins_and_book_entries_are_saved_at_the_start_of_the_sink_and_survive_a_relaunch() -> bool:
	for variant: String in VARIANTS:
		var game: Node2D = await _boot(variant)
		# A game of 1,200 points ending on an octopus: 30 + 8 = 38 coins. Two
		# book entries unlock in it (size 1: +2, size 7: +25).
		game._enter_pool(1)
		game._enter_pool(7)
		game.score.add(1200)
		game.score.record_size(7)
		assert_eq(_relaunch().coins, 27, "%s: the unlock coins are in the file at once" % variant)
		game._start_game_over()
		assert_eq(game.state, game.State.SINKING, "%s: the sink has started" % variant)
		assert_eq(game.coins_earned, 38, "%s: the game earned 38" % variant)
		# Kill the app now (during the count-up): a relaunch reads the file.
		var killed: ProgressStore = _relaunch()
		assert_eq(killed.coins, 27 + 38, "%s: the new balance is already saved" % variant)
		assert_true(killed.is_unlocked(1) and killed.is_unlocked(7), "%s: the entries are saved" % variant)
		assert_true(not killed.is_unlocked(2), "%s: and only those" % variant)
		assert_eq(killed.power_up_count(POP) + killed.power_up_count(SHRINK) + killed.power_up_count(WAVE), 3, "%s: the items are saved" % variant)
		assert_eq(game.book_unlocks, [1, 7] as Array[int], "%s: Game Over lists the game's unlocks" % variant)
		assert_eq(game.book_coins, 27, "%s: with their coins" % variant)
		await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)
		assert_eq(_relaunch().coins, 27 + 38, "%s: nothing is paid twice" % variant)
		await _shut_down(game)
	return true


# --- Power-ups (AC-15, AC-20, AC-44) -----------------------------------------

func test_ac15_a_held_tilt_button_does_not_stop_arming_or_picking() -> bool:
	for variant: String in VARIANTS:
		var game: Node2D = await _boot(variant)
		var crab: Piece = _on_floor(game, 3, 30.0)
		await step_physics(5)
		Input.action_press(HudScreen.ACTION_TILT_RIGHT)
		assert_eq(game.counted_fingers(), 0, "%s: a held tilt button is not a counted finger" % variant)
		game.power_ups.tap_slot(POP)
		assert_eq(game.power_ups.armed_kind, POP, "%s: the slot arms with a tilt button held" % variant)
		_tap(game, crab.position)
		assert_true(_gone(crab), "%s: and the piece is picked" % variant)
		assert_eq(game.power_ups.count(POP), 0, "%s: one Pop used" % variant)
		await _shut_down(game)
	return true


func test_ac20_ac44_what_feeds_the_wave_meter_and_what_does_not_in_every_variant() -> bool:
	for variant: String in VARIANTS:
		var game: Node2D = await _boot(variant, 2)
		# A Pearl merge is a merge: the meter and the combo take a step (AC-44).
		var fish: Piece = _on_floor(game, 4, 30.0)
		var pearl: Piece = _on_floor(game, SpecialPieces.PEARL, 31.0)
		var score: int = game.score.score
		game._pearl_merge(pearl, fish)
		assert_eq(game.merges, 1, "%s: a Pearl merge counts as a merge" % variant)
		assert_eq(game.wave.value, 1, "%s: and feeds the meter" % variant)
		assert_eq(game.wave.combo, 1, "%s: with a combo step" % variant)
		assert_eq(game.score.score - score, game.merge_rules.score_for(5), "%s: for the size 5 score" % variant)
		# AC-31: the creature a Pearl makes unlocks its entry (the puffer, size 5).
		assert_true(game.economy().store.is_unlocked(5), "%s: a Pearl that makes a new size unlocks that size" % variant)
		_clear_pool(game)
		var meter: int = game.wave.value
		var combo: int = game.wave.combo
		var merges: int = game.merges
		# Pop never touches the meter or the combo (AC-20).
		var crab: Piece = _on_floor(game, 3, 20.0)
		await step_physics(3)
		game.power_ups.tap_slot(POP)
		_tap(game, crab.position)
		assert_true(_gone(crab), "%s: Pop removed the crab" % variant)
		assert_eq([game.wave.value, game.wave.combo, game.merges], [meter, combo, merges], "%s: Pop leaves the meter, the combo and the merge count" % variant)
		# Shrink never touches them either.
		var shark: Piece = _on_floor(game, 9, 60.0)
		await step_physics(3)
		game.power_ups.tap_slot(SHRINK)
		_tap(game, shark.position)
		assert_eq(shark.size, 8, "%s: Shrink made the shark a whale" % variant)
		assert_eq([game.wave.value, game.wave.combo, game.merges], [meter, combo, merges], "%s: Shrink leaves them" % variant)
		_clear_pool(game)
		# A Buoy hop is not a merge (AC-44).
		var buoy: Piece = _on_floor(game, SpecialPieces.BUOY, 20.0)
		var lifted: Piece = _on_floor(game, 3, 70.0)
		game._buoy_hop(buoy, lifted)
		assert_eq([game.wave.value, game.wave.combo, game.merges], [meter, combo, merges], "%s: a Buoy hop leaves them" % variant)
		_clear_pool(game)
		# Wave now (bought) removes pieces and adds nothing, does not freeze or
		# reset the meter (AC-20, AC-44: a wave removal feeds nothing).
		_on_floor(game, 1, 25.0)
		_on_floor(game, 2, 75.0)
		await step_physics(3)
		game.power_ups.tap_slot(WAVE)
		game.power_ups.tap_slot(WAVE)
		assert_true(game.is_sweeping(), "%s: Wave now sweeps" % variant)
		await _wait_until(func() -> bool: return not game.is_sweeping())
		assert_eq(game.wave_pop_xs.size(), 2, "%s: it removed the two small pieces" % variant)
		assert_eq([game.wave.value, game.wave.combo, game.merges], [meter, combo, merges], "%s: the wave's removals feed nothing and Wave now leaves the meter" % variant)
		await _shut_down(game)
	return true


# --- Ocean Book (AC-25, AC-26, AC-52) ----------------------------------------

func test_ac25_ac26_ac52_book_unlocks_follow_the_rules_in_every_variant() -> bool:
	for variant: String in VARIANTS:
		var game: Node2D = await _boot(variant)
		var bank: Economy = game.economy()
		# The waiting piece and the Next piece unlock nothing (AC-26).
		await _wait_until(func() -> bool: return game._held != null)
		assert_true(game._held != null, "%s: a piece waits" % variant)
		assert_true(not bank.store.is_unlocked(1), "%s: a waiting plankton is not an unlock" % variant)
		# The first plankton drop unlocks entry 1, silently, +2, saved at once.
		_tap(game, Vector2(game.layout.units_to_x(50.0), game.layout.height_to_y(60.0)))
		assert_eq(game.drops, 1, "%s: the plankton dropped" % variant)
		assert_true(bank.store.is_unlocked(1), "%s: the drop unlocks entry 1" % variant)
		assert_eq(bank.coins(), 2, "%s: +2 coins" % variant)
		assert_eq(_relaunch().coins, 2, "%s: saved at once" % variant)
		assert_true(_relaunch().is_unlocked(1), "%s: the entry too" % variant)
		assert_eq(game.pending_book_toasts(), 0, "%s: size 1 unlocks silently" % variant)
		# Size 2 (a merge result): silent, +3.
		game._enter_pool(2)
		assert_eq(bank.coins(), 5, "%s: +3 coins for the shrimp" % variant)
		assert_eq(game.pending_book_toasts(), 0, "%s: size 2 unlocks silently" % variant)
		# Size 3 or more: the toast and the cue 0.25 s after.
		game.sound.reset_counts()
		game._enter_pool(3)
		assert_eq(bank.coins(), 10, "%s: +5 coins for the crab" % variant)
		assert_eq(game.pending_book_toasts(), 1, "%s: size 3 queues its toast" % variant)
		assert_eq(game.sound.count(SoundStub.CUE_BOOK_UNLOCK), 0, "%s: the cue is not at once" % variant)
		await step_physics(_ticks(0.15))
		assert_eq(game.sound.count(SoundStub.CUE_BOOK_UNLOCK), 0, "%s: not before 0.25 s" % variant)
		await step_physics(_ticks(0.2))
		assert_eq(game.pending_book_toasts(), 0, "%s: the toast has shown" % variant)
		assert_eq(game.sound.count(SoundStub.CUE_BOOK_UNLOCK), 1 if game.settings.sound else 0, "%s: book_unlock played once" % variant)
		# A second creation adds nothing (AC-26).
		game._enter_pool(3)
		assert_eq(bank.coins(), 10, "%s: a second crab adds no coins" % variant)
		assert_eq(game.pending_book_toasts(), 0, "%s: and no toast" % variant)
		# A Shrink result unlocks nothing (AC-10, AC-26): the turtle stays locked.
		var octopus: Piece = _on_floor(game, 7, 30.0)
		await step_physics(3)
		game.power_ups.tap_slot(SHRINK)
		_tap(game, octopus.position)
		assert_eq(octopus.size, 6, "%s: the octopus became a turtle" % variant)
		assert_true(not bank.store.is_unlocked(6), "%s: Shrink never unlocks the turtle" % variant)
		assert_true(not bank.store.is_unlocked(7), "%s: nor the octopus" % variant)
		assert_eq(bank.coins(), 10, "%s: and pays nothing" % variant)
		await _shut_down(game)
	return true


# --- Known defects: the designed behaviour, failing today --------------------

func test_known_defect_d1_a_sweep_does_not_lock_drops_in_any_variant() -> bool:
	# AC-43 and design 6.2: "The sweep does not lock input. Drops, the drop
	# timer, the cooldown and the other power-ups keep working." The build
	# drops nothing while a sweep runs (`game.gd` `pointer_pressed`:
	# `if _sweeping: return`), and test_wave_meter pins that.
	for variant: String in VARIANTS:
		var game: Node2D = await _boot(variant)
		_on_floor(game, 1, 20.0)
		_on_floor(game, 2, 60.0)
		await step_physics(5)
		await _wait_until(func() -> bool: return game._held != null)
		assert_true(game._held != null, "%s: a piece waits" % variant)
		_fill_meter(game)
		game.request_wave()
		assert_true(game.is_sweeping(), "%s: the sweep runs" % variant)
		var drops: int = game.drops
		_tap(game, Vector2(game.layout.units_to_x(50.0), game.layout.height_to_y(60.0)))
		assert_eq(game.drops, drops + 1, "%s: a tap during the sweep drops the waiting piece (AC-43)" % variant)
		await _shut_down(game)
	return true


func test_known_defect_d2_a_sweep_shows_one_score_pop_with_the_total() -> bool:
	# Design 6.2 and 9.1: "Removal is the Pop effect without a score pop per
	# piece; the points (2 each) show as one score pop at the end with the
	# total." The build pops a "+2" over every removed piece.
	for variant: String in VARIANTS:
		var game: Node2D = await _boot(variant)
		_on_floor(game, 1, 15.0)
		_on_floor(game, 2, 45.0)
		_on_floor(game, 1, 75.0)
		await step_physics(5)
		var points: int = game.balance.get_int("wave_score_per_piece")
		var seen: Dictionary = {}
		game.start_wave_now()
		var frames: int = 0
		while frames < MAX_FRAMES and (game.is_sweeping() or frames < 3):
			for child: Node in game._effects.get_children():
				if child is Label and (child as Label).text.begins_with("+"):
					seen[child.get_instance_id()] = (child as Label).text
			await step_physics(1)
			frames += 1
		for child: Node in game._effects.get_children():
			if child is Label and (child as Label).text.begins_with("+"):
				seen[child.get_instance_id()] = (child as Label).text
		assert_eq(game.wave_pop_xs.size(), 3, "%s: three pieces were swept" % variant)
		assert_eq(seen.values(), ["+%d" % (3 * points)], "%s: one score pop with the total, not one per piece" % variant)
		await _shut_down(game)
	return true
