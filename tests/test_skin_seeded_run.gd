extends TestCase
## SOU-216 D5 (m6-design.md AC-30, 4.8 S20): a skin has no effect on play. The
## same seeded endless game, played with the same taps at the same physics
## ticks, gives the same result with Classic and with each creature set, each
## pool theme and each merge effect equipped: score, merges, drops, the
## largest creature, the pieces left, whether it was lost, and the resting
## place of every piece. Classic is played twice first, so the comparison is
## known to be exact before a skin is compared with it. Endless is the mode
## where every skin applies (a level keeps its tier scene, P8).
##
## What makes the run repeatable: each run is a fresh game in its own
## viewport with its own `World2D` (an empty physics space); the queue's random
## stream is seeded after `prepare_game`, and so is the engine's own; the run
## steps exactly one physics tick per frame (a merge is a deferred call, so
## when one frame runs several ticks, as after a scene load, a merge lands a
## varying number of ticks late); and the seed is the first one from
## QUEUE_SEED whose pieces for the whole run hold no special (a Buoy's or a
## Jellyfish's exit is a tween on frame time, not on physics ticks). The
## specials' look under every skin is test_skin_specials_identical.gd.
## Uses its own files in `user://`, never the player's.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const SKINS: Array[String] = [
	"cs_candy_shore", "cs_neon_reef",
	"pt_twilight_reef", "pt_emerald_cove",
	"fx_sparkle_burst", "fx_confetti_pop", "fx_pearl_shimmer", "fx_tide_ribbons",
]
const QUEUE_SEED: int = 20261210
const SEED_SEARCH: int = 2000
const ENGINE_SEED: int = 216
## Drop x of each tap, in pool units (0 = left wall, pool_width = right wall).
const TAPS: Array[float] = [
	50.0, 20.0, 80.0, 35.0, 65.0, 50.0, 10.0, 90.0, 42.0, 58.0,
	25.0, 75.0, 50.0, 15.0, 85.0, 38.0, 62.0, 50.0, 30.0, 70.0,
	45.0, 55.0, 20.0, 80.0, 50.0, 33.0, 67.0, 50.0,
]
## Ticks between a waiting piece appearing and its tap: the same every run.
const AIM_TICKS: int = 6
## A waiting piece appears within this many ticks of the previous drop.
const MAX_WAIT_TICKS: int = 240
## Ticks the pile settles for after the last tap.
const SETTLE_TICKS: int = 180

var _progress_path: String = unique_user_path("test_skin_seeded_progress.cfg")
var _log_path: String = unique_user_path("test_skin_seeded_log.csv")
var _best_path: String = unique_user_path("test_skin_seeded_best.cfg")
var _real_economy: Economy = null
var _queue_seed: int = -1


## The ten seeded games step one tick per frame anyway (see _play); the runner
## runs them with no sleep between frames (SOU-253; TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return ["test_a_seeded_run_gives_the_same_result_with_every_skin"]


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	for file_path: String in [_log_path, _best_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file_path))


## The first seed from QUEUE_SEED whose stream, with the data file's specials
## on, gives every piece of the run (the taps plus the queue's look-ahead) as a
## creature. -1 if none in SEED_SEARCH seeds.
static func _special_free_seed(balance: Balance) -> int:
	for candidate: int in range(QUEUE_SEED, QUEUE_SEED + SEED_SEARCH):
		# Exactly what `_play` does to the game's queue: specials as in the data
		# file, then the seed, then a refill.
		var queue: PieceQueue = PieceQueue.new(balance)
		queue.set_specials_enabled(balance.get_bool("specials_enabled"))
		queue._rng.seed = candidate
		queue.reset()
		var clean: bool = true
		for _piece: int in range(TAPS.size() + balance.get_int("queue_depth") + 1):
			if SpecialPieces.is_special(queue.take()):
				clean = false
				break
		if clean:
			return candidate
	return -1


## A fresh game in its own 1080 x 1920 viewport with its own `World2D`, so
## every run starts from an empty physics space.
func _boot() -> Node2D:
	_remove_files()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	var holder: SubViewport = SubViewport.new()
	holder.size = Vector2i(1080, 1920)
	holder.world_2d = World2D.new()
	holder.render_target_update_mode = SubViewport.UPDATE_DISABLED
	tree().root.add_child(holder)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	holder.add_child(game)
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	var store: ProgressStore = ProgressStore.load_from(Balance.load_default(), _progress_path)
	store.starter_granted = true
	store.own_all_skins()
	store.unlock_all_earned_skins()
	store.save()
	_real_economy = game.power_ups.economy
	game.power_ups.economy = Economy.new(store, Balance.load_default())
	await step_physics(1)
	return game


func _shut_down(game: Node2D) -> void:
	await step_physics(2)
	tree().paused = false
	game._set_lateral(0.0)
	var holder: Node = game.get_parent()
	if holder != null:
		holder.remove_child(game)
	game.power_ups.new_game()
	game.power_ups.economy = _real_economy
	game.free()
	if holder != null:
		holder.get_parent().remove_child(holder)
		holder.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


## Equips Classic in every category, then `skin_id` (if any).
func _equip(game: Node2D, skin_id: String) -> void:
	var store: ProgressStore = (game.economy() as Economy).store
	for category: String in store.skin_catalog().category_ids():
		store.equip_skin(store.skin_catalog().default_of(category))
	if not skin_id.is_empty():
		assert_true(store.equip_skin(skin_id), "%s equips" % skin_id)


## One seeded game with `skin_id` equipped ("" = Classic), played with TAPS in
## a fresh game and physics space. Returns what the game ended with.
func _play(skin_id: String) -> Dictionary:
	var game: Node2D = await _boot()
	_equip(game, skin_id)
	game.prepare_game()
	# Same pieces every run: the endless queue draws from a fresh random stream
	# at every game, so it is seeded here and refilled from the seed.
	game.queue._rng.seed = _queue_seed
	game.queue.reset()
	seed(ENGINE_SEED)
	game.begin_play()
	_assert_skin_on(game, skin_id)
	var layout: PoolLayout = game.layout
	var taps_made: int = 0
	for x_units: float in TAPS:
		var waited: int = 0
		while game.state == game.State.PLAYING and game._held == null and waited < MAX_WAIT_TICKS:
			await step_physics(1)
			waited += 1
		if game.state != game.State.PLAYING or game._held == null:
			break
		await step_physics(AIM_TICKS)
		if game.state != game.State.PLAYING or game._held == null:
			break
		game._drop_held(layout.units_to_x(x_units))
		taps_made += 1
	await step_physics(SETTLE_TICKS)
	var places: Array[String] = []
	for piece: Piece in game._pool_pieces():
		places.append("%d@%.2f,%.2f" % [piece.special if piece.is_special() else piece.size,
				layout.x_to_units(piece.position.x), layout.y_to_height(piece.position.y)])
	var result: Dictionary = {
		"taps": taps_made,
		"score": game.score.score,
		"merges": game.merges,
		"drops": game.drops,
		"largest": game.score.largest_size,
		"lost": game.state == game.State.GAME_OVER or game.state == game.State.SINKING,
		"wave_sweeps": game.wave_sweeps,
		"specials": game.specials_dropped.size(),
		"pieces": places.size(),
		"places": places,
	}
	await _shut_down(game)
	return result


## The skin really is on in this game, so a pass never compares Classic with Classic.
func _assert_skin_on(game: Node2D, skin_id: String) -> void:
	if skin_id.begins_with("cs_"):
		assert_eq((game.textures as CreatureTextures).set_id, skin_id, "%s: the pieces draw the set" % skin_id)
	elif skin_id.begins_with("pt_"):
		assert_eq((game.get_node("%PoolBackground") as PoolBackground).scene_id(), skin_id, "%s: the pool shows the theme" % skin_id)
	elif skin_id.begins_with("fx_"):
		assert_eq((game.get_node("%Effects") as Effects).merge_effect_id(), skin_id, "%s: the merge splash is the effect" % skin_id)


func _compare(result: Dictionary, classic: Dictionary, what: String) -> void:
	for key: String in ["taps", "score", "merges", "drops", "largest", "lost", "wave_sweeps", "specials", "pieces"]:
		assert_eq(result[key], classic[key], "%s: %s as with Classic" % [what, key])
	assert_eq(result["places"], classic["places"], "%s: every piece rests where it did with Classic" % what)


# --- Tests -------------------------------------------------------------------

func test_a_seeded_run_gives_the_same_result_with_every_skin() -> bool:
	_queue_seed = _special_free_seed(Balance.load_default())
	assert_true(_queue_seed >= 0, "a seed with no special in the run exists")
	if _queue_seed < 0:
		return true
	# One physics tick per frame for the whole run (the runner sets it back
	# before the next test).
	var steps_before: int = Engine.max_physics_steps_per_frame
	Engine.max_physics_steps_per_frame = 1
	var classic: Dictionary = await _play("")
	assert_eq(classic["taps"], TAPS.size(), "Classic: every tap was made (the run never ended early)")
	assert_eq(classic["specials"], 0, "Classic: no special in the run")
	assert_true(int(classic["merges"]) >= 5 and int(classic["score"]) > 0, "Classic: the run merges and scores (%s merges, %s points)" % [classic["merges"], classic["score"]])
	var again: Dictionary = await _play("")
	_compare(again, classic, "Classic again (the run is repeatable)")
	for skin_id: String in SKINS:
		_compare(await _play(skin_id), classic, skin_id)
	Engine.max_physics_steps_per_frame = steps_before
	return true
