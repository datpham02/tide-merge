extends TestCase
## The gift ring and the assist Pop in the HUD (m3-design.md 2.5, 8.1, 13
## M3-AC-43 and M3-AC-16; SOU-171). In `2-2` the 12th piece is a Pearl: when it
## becomes Next the game fires `gift_in_next` and plays `ui_tap` at pitch 1.4,
## and the HUD shows a ring and sparkles round the Next porthole for 1.0 s
## (Reduce Motion: the plain ring). After 3 fails in a row the fan shows one
## free Pop marked with the gift ribbon: it arms, pops a piece, spends nothing
## from the inventory, and is gone after use and at the end of the attempt.
## Geometry is read from the real nodes at 1080 x 1920, 2400 and 2640.

const HUD_SCENE: String = "res://scenes/ui/hud/hud.tscn"
const GAME_SCENE: String = "res://scenes/game/game.tscn"
const PHONE_SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]
const MAX_FRAMES: int = 600

var _progress_path: String = "user://test_gift_assist_progress_%d.cfg" % OS.get_process_id()
var _log_path: String = "user://test_gift_assist_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_gift_assist_best_%d.cfg" % OS.get_process_id()
var _real_economy: Economy = null


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	for path: String in [_log_path, _best_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _wait_until(condition: Callable, limit: int = MAX_FRAMES) -> int:
	var frames: int = 0
	while frames < limit and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


func _frames(count: int) -> void:
	for _index: int in count:
		await tree().process_frame


## An economy on the test file: 0 coins, `pops` Pops, every book entry unlocked,
## `fails` failed attempts in a row on `level_id`.
func _economy(level_id: String, fails: int, pops: int = 0) -> Economy:
	_remove_files()
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
	store.starter_granted = true
	for kind: String in ProgressStore.POWER_UPS:
		store.power_ups[kind] = 0
	store.power_ups[PowerUps.POP] = pops
	for index: int in store.size_count():
		store.book_dates[index] = "2026-12-01"
		store.book_seen[index] = true
	if fails > 0:
		store.level_fails[level_id] = fails
	store.save()
	return Economy.new(store, balance)


## The game scene on its own, on `economy` and test files, and a HUD bound to it.
func _boot(economy: Economy) -> Array:
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	tree().root.add_child(game)
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	_real_economy = game.power_ups.economy
	game.power_ups.economy = economy
	var hud: HudScreen = (load(HUD_SCENE) as PackedScene).instantiate() as HudScreen
	tree().root.add_child(hud)
	hud.bind_game(game)
	game.power_ups.refresh_counts()
	await _frames(3)
	return [game, hud]


func _start_level(game: Node2D, id: String) -> bool:
	if not game.prepare_level(id):
		return false
	game.begin_play()
	await step_physics(1)
	return true


func _shut_down(game: Node2D, hud: HudScreen) -> void:
	await step_physics(2)
	tree().paused = false
	hud.bind_game(null)
	if hud.get_parent() != null:
		hud.get_parent().remove_child(hud)
	hud.free()
	game._set_lateral(0.0)
	if game.get_parent() != null:
		game.get_parent().remove_child(game)
	game.power_ups.new_game()
	game.power_ups.economy = _real_economy
	game.free()
	tree().root.size = PHONE_SIZES[0]
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


func _tap(game: Node2D, x_units: float) -> void:
	var layout: PoolLayout = game.layout
	game.pointer_pressed(Vector2(layout.units_to_x(x_units), layout.floor_y - 1.0), 0)
	game.pointer_released(0)


func _clear_pool(game: Node2D) -> void:
	for piece: Piece in game._pool_pieces():
		game._remove_piece(piece)


func _on_floor(game: Node2D, size: int, x_units: float) -> Piece:
	var at: Vector2 = Vector2(game.layout.units_to_x(x_units), game.layout.height_to_y(game.balance.radius_units(size)))
	return game._create_pool_piece(size, at, Vector2.ZERO)


## Drops pieces into an empty pool until `stop` returns true (or `limit` drops).
func _drop_until(game: Node2D, stop: Callable, limit: int) -> int:
	var drops: int = 0
	while drops < limit:
		await _wait_until(func() -> bool: return game._held != null or game.state != game.State.PLAYING, 120)
		# The stop is checked with the new waiting piece in place.
		if game._held == null or stop.call():
			break
		_tap(game, 50.0)
		_clear_pool(game)
		game._cooldown = 0.0
		drops += 1
	return drops


func _resize(size: Vector2i) -> void:
	tree().root.size = size
	await _frames(4)


# --- Gift ring ---------------------------------------------------------------

## `2-2`: the 12th piece is a Pearl and becomes Next when the 11th waits. The
## game fires `gift_in_next(PEARL)` once, with `ui_tap` at pitch 1.4; the HUD
## shows the ring and the sparkles for 1.0 s, and the next piece clears them.
func test_gift_ring_in_level_2_2() -> bool:
	var economy: Economy = _economy("2-2", 0)
	var booted: Array = await _boot(economy)
	var game: Node2D = booted[0]
	var hud: HudScreen = booted[1]
	var seen: Array = []
	game.gift_in_next.connect(func(code: int) -> void: seen.append([code, game._spawned, game.sound.last_cue, game.sound.last_pitch]))
	assert_true(await _start_level(game, "2-2"), "2-2 starts")
	assert_true(not hud.gift_ring_visible(), "no ring at the start")
	await _drop_until(game, func() -> bool: return not seen.is_empty(), 14)
	assert_eq(seen.size(), 1, "one gift announced")
	if seen.size() == 1:
		assert_eq(seen[0][0], SpecialPieces.PEARL, "a Pearl")
		assert_eq(seen[0][1], 11, "when the 11th piece waits, one drop before")
		assert_eq(seen[0][2], SoundStub.CUE_UI_TAP, "ui_tap")
		assert_true(is_equal_approx(float(seen[0][3]), 1.4), "at pitch 1.4")
	assert_eq(hud.next_special(), SpecialPieces.PEARL, "Next shows the Pearl")
	assert_true(hud.gift_ring_visible(), "the ring shows")
	# The sparkles follow the OS "remove animations" switch (a headless display
	# server may report it on), so the check is against that same switch.
	assert_eq(hud.gift_sparkles_visible(), not CurrentView.system_reduce_motion(), "with sparkles unless the OS reduces motion")
	assert_true(is_equal_approx(hud.gift_ring_left(), game.balance.get_float("gift_ring_s")), "for gift_ring_s (1.0 s)")
	assert_true(hud.gift_ring_rect().size.x > 100.0, "round the porthole")
	# The ring runs out after 1.0 s of HUD time.
	hud._process(0.6)
	assert_true(hud.gift_ring_visible(), "still there at 0.6 s")
	hud._process(0.5)
	assert_true(not hud.gift_ring_visible(), "gone after 1.0 s")
	# The Pearl is a normal waiting piece on the next drop.
	_tap(game, 50.0)
	_clear_pool(game)
	game._cooldown = 0.0
	await _wait_until(func() -> bool: return game._held != null and game._spawned == 12, 120)
	assert_true(game._held != null and game._held.is_special() and game._held.special == SpecialPieces.PEARL, "the Pearl waits as a normal piece (spawned %d, held %s, state %d)" % [game._spawned, game._held, game.state])
	assert_eq(seen.size(), 1, "no second ring")
	await _shut_down(game, hud)
	return true


## The ring ends when the next piece arrives, and Reduce Motion keeps the plain
## ring: no sparkles.
func test_gift_ring_reduce_motion_and_cleared_by_next() -> bool:
	var economy: Economy = _economy("2-2", 0)
	var booted: Array = await _boot(economy)
	var game: Node2D = booted[0]
	var hud: HudScreen = booted[1]
	hud.reduce_motion = true
	assert_true(await _start_level(game, "2-2"), "2-2 starts")
	var seen: Array[int] = []
	game.gift_in_next.connect(func(code: int) -> void: seen.append(code))
	await _drop_until(game, func() -> bool: return not seen.is_empty(), 14)
	assert_true(hud.gift_ring_visible(), "the plain ring shows")
	assert_true(not hud.gift_sparkles_visible(), "no sparkles with Reduce Motion")
	hud.on_next_changed(3)
	assert_true(not hud.gift_ring_visible(), "a new Next clears the ring")
	await _shut_down(game, hud)
	return true


## The ring is visible at the three phone sizes: round the Next porthole, inside
## the screen and clear of the Pause button.
func test_gift_ring_at_phone_sizes() -> bool:
	var economy: Economy = _economy("2-2", 0)
	var booted: Array = await _boot(economy)
	var game: Node2D = booted[0]
	var hud: HudScreen = booted[1]
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		hud.on_gift_in_next(SpecialPieces.PEARL)
		await _frames(2)
		var ring: Rect2 = hud.gift_ring_rect().grow(8.0)
		var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(size))
		assert_true(hud.gift_ring_visible(), "ring shows at %s" % size)
		assert_true(screen.encloses(ring), "ring is on screen at %s" % size)
		assert_true(not ring.intersects(hud.pause_button().get_global_rect()), "ring clears Pause at %s" % size)
	await _shut_down(game, hud)
	return true


# --- Assist Pop --------------------------------------------------------------

## After 3 fails in a row the fan has the free Pop with the ribbon, next to the
## bought Pops; arm it, tap a piece: it pops, the inventory is unchanged, the
## slot is gone and it cannot be used twice.
func test_assist_slot_arms_pops_and_leaves_inventory() -> bool:
	var economy: Economy = _economy("1-1", 3, 2)
	var booted: Array = await _boot(economy)
	var game: Node2D = booted[0]
	var hud: HudScreen = booted[1]
	var assist: Array[bool] = []
	game.level_assist_changed.connect(func(on: bool) -> void: assist.append(on))
	assert_true(await _start_level(game, "1-1"), "1-1 starts")
	assert_true(game.assist_pop_available(), "the game has the assist")
	assert_true(hud.assist_available(), "the HUD knows")
	assert_true(hud.power_button().dot_visible(), "the button shows its dot")
	assert_true(hud.power_button().gift_dot_visible(), "the closed button shows the gift dot")
	hud.reduce_motion = false
	hud.open_fan()
	await _frames(20)
	var slot: PowerUpSlot = hud.slot(PowerUpSlot.ASSIST)
	assert_true(hud.assist_slot_visible(), "the assist slot is in the fan")
	assert_true(slot.ribbon_visible(), "marked with the gift ribbon")
	assert_true(slot.glow_visible(), "with a gold outline and glow")
	assert_true(slot.free_label_visible(), "and a FREE label")
	assert_eq(slot.badge_text(), "FREE", "where the count sits")
	assert_true(PowerUpSlot.RIBBON_SIDE >= 90.0, "the ribbon is large")
	assert_true(not hud.slot(PowerUps.POP).free_label_visible(), "no FREE on a bought Pop")
	assert_true(not hud.slot(PowerUps.POP).glow_visible(), "no glow on a bought Pop")
	assert_eq(slot.pulse_count(), 1 if not CurrentView.system_reduce_motion() else 0, "one pulse when the fan opens")
	assert_true(not slot.is_dimmed(), "never dimmed")
	assert_eq(hud.slot(PowerUps.POP).badge_text(), "×2", "the bought Pops show their count")
	assert_true(not hud.slot(PowerUps.POP).ribbon_visible(), "only the assist has a ribbon")
	# Arm it with a tap on the slot.
	slot.pressed.emit()
	assert_true(game.assist_armed(), "the tap arms the free Pop")
	assert_true(slot.is_armed(), "the slot looks armed")
	assert_true(not hud.slot(PowerUps.POP).is_armed(), "the bought Pop is not armed")
	assert_true(hud.hint_visible(), "the hint shows")
	var piece: Piece = _on_floor(game, 2, 30.0)
	await _frames(2)
	assert_true(hud.target_ring_pieces().has(piece), "the piece carries a target ring")
	# A tap on the piece pops it.
	var screen_point: Vector2 = game._world.get_global_transform() * piece.position
	game.pointer_pressed(screen_point, 0)
	game.pointer_released(0)
	assert_true(not game._pool_pieces().has(piece), "the piece is popped")
	assert_eq(economy.owned(PowerUps.POP), 2, "the bought Pops are unchanged")
	assert_eq(game.power_ups.pops, 0, "no bought Pop counted")
	assert_true(game.level_runner.power_up_used, "it costs ★ No power-ups")
	assert_true(not game.assist_armed(), "disarmed")
	assert_true(not game.assist_pop_available(), "gone")
	assert_eq(assist.back(), false, "the assist is announced gone")
	await _frames(2)
	assert_true(not hud.fan_open() or not hud.assist_slot_visible(), "no assist slot left")
	hud.open_fan()
	await _frames(20)
	assert_true(not hud.assist_slot_visible(), "the fan no longer has it")
	assert_eq(hud.slot(PowerUps.POP).badge_text(), "×2", "the count is still 2")
	assert_true(not game.use_assist_pop(_on_floor(game, 2, 70.0)), "only one")
	await _shut_down(game, hud)
	return true


## Without 3 fails there is no assist slot; an unused assist is gone at the end
## of the attempt; a tap on empty water or a second tap on the slot disarms it.
func test_assist_absent_disarms_and_ends_with_the_attempt() -> bool:
	var economy: Economy = _economy("1-1", 2)
	var booted: Array = await _boot(economy)
	var game: Node2D = booted[0]
	var hud: HudScreen = booted[1]
	assert_true(await _start_level(game, "1-1"), "1-1 starts")
	assert_true(not hud.assist_available(), "2 fails: no assist")
	hud.open_fan()
	await _frames(20)
	assert_true(not hud.assist_slot_visible(), "no assist slot in the fan")
	game.tap_assist_slot()
	assert_true(not game.assist_armed(), "nothing arms without an assist")
	await _shut_down(game, hud)

	economy = _economy("1-1", 3)
	booted = await _boot(economy)
	game = booted[0]
	hud = booted[1]
	assert_true(await _start_level(game, "1-1"), "1-1 starts again")
	game.tap_assist_slot()
	assert_true(game.assist_armed(), "armed")
	game.tap_assist_slot()
	assert_true(not game.assist_armed(), "a second tap disarms")
	game.tap_assist_slot()
	game.pointer_pressed(Vector2(game.layout.units_to_x(50.0), game.layout.floor_y - 1.0), 0)
	game.pointer_released(0)
	assert_true(not game.assist_armed(), "a tap on empty water disarms")
	assert_true(game.assist_pop_available(), "the free Pop is still there")
	# An armed assist is disarmed by Pause (the tray goes off).
	game.tap_assist_slot()
	game._set_paused(true)
	assert_true(not game.assist_armed(), "Pause disarms it")
	game._set_paused(false)
	# The attempt ends unused: the assist is gone.
	game._level_pile_lost = true
	await step_physics(1)
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER, 200)
	assert_true(not hud.assist_available(), "gone at the end of the attempt")
	assert_true(not game.assist_pop_available(), "the game agrees")
	assert_true(not hud.power_button().gift_dot_visible(), "the gift dot goes with it")
	await _shut_down(game, hud)
	return true


## Reduce Motion: the fan opens with no pulse; the gold outline, FREE label and
## the button's gift dot stay. Without an assist there is no gift dot.
func test_assist_no_pulse_with_reduce_motion() -> bool:
	var economy: Economy = _economy("1-1", 3)
	var booted: Array = await _boot(economy)
	var game: Node2D = booted[0]
	var hud: HudScreen = booted[1]
	hud.reduce_motion = true
	assert_true(await _start_level(game, "1-1"), "1-1 starts")
	hud.open_fan()
	await _frames(20)
	var slot: PowerUpSlot = hud.slot(PowerUpSlot.ASSIST)
	assert_eq(slot.pulse_count(), 0, "no pulse with Reduce Motion")
	assert_true(slot.glow_visible() and slot.free_label_visible(), "outline and FREE stay")
	assert_true(hud.power_button().gift_dot_visible(), "the gift dot stays")
	await _shut_down(game, hud)

	economy = _economy("1-1", 0)
	booted = await _boot(economy)
	game = booted[0]
	hud = booted[1]
	assert_true(await _start_level(game, "1-1"), "1-1 starts again")
	assert_true(not hud.power_button().gift_dot_visible(), "no assist, no gift dot")
	await _shut_down(game, hud)
	return true


## The open fan with the assist slot fits the screen at the three phone sizes
## and its slots do not overlap each other.
func test_assist_fan_at_phone_sizes() -> bool:
	var economy: Economy = _economy("1-1", 3, 1)
	var booted: Array = await _boot(economy)
	var game: Node2D = booted[0]
	var hud: HudScreen = booted[1]
	assert_true(await _start_level(game, "1-1"), "1-1 starts")
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		hud.close_fan()
		await _frames(20)
		hud.open_fan()
		await _frames(20)
		var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(size))
		var rects: Array[Rect2] = []
		for kind: String in [PowerUps.POP, PowerUps.SHRINK, PowerUps.WAVE, PowerUpSlot.ASSIST]:
			var rect: Rect2 = hud.slot(kind).get_global_rect()
			assert_true(hud.slot(kind).visible, "%s is in the fan at %s" % [kind, size])
			assert_true(screen.encloses(rect), "%s is on screen at %s" % [kind, size])
			for other: Rect2 in rects:
				assert_true(not other.intersects(rect), "%s overlaps no slot at %s" % [kind, size])
			rects.append(rect)
		assert_true(not hud.slot(PowerUpSlot.ASSIST).get_global_rect().intersects(hud.pause_button().get_global_rect()), "assist clears Pause at %s" % size)
	await _shut_down(game, hud)
	return true
