extends TestCase
## SOU-250, phase4-effects.md Track B pilot (parts 1.1, 2 and 6; part 15 B1 to B12): the Classic merge splash on
## `fx_bubble.png` with its burst ring, the pool and the live cap of Effects, and the blue whale celebration (the
## whale-mode WaveSweepView, its foam, the rising sparkles, the whale's double ring and the caption). Real values,
## headless. B9 (60 fps on the phone) cannot be measured here.

const StripTool: GDScript = preload("res://tools/render_fx_strip.gd")
const GAME_SCENE: String = "res://scenes/game/game.tscn"
const LOG_PATH: String = "user://test_phase4_effects_pilot_log.csv"
const BEST_PATH: String = "user://test_phase4_effects_pilot_best.json"
const AT: Vector2 = Vector2(540.0, 900.0)
const EPS: float = 0.01
const MAX_FRAMES: int = 600


# --- Helpers -----------------------------------------------------------------

func _balance() -> Balance:
	return Balance.load_default()


## A bare Effects node on a 1080 x 1920 layout, in the tree, motion on, Classic equipped.
func _effects(skin_id: String = "fx_classic") -> Effects:
	var balance: Balance = _balance()
	var effects: Effects = Effects.new()
	tree().root.add_child(effects)
	effects.setup(balance, PoolLayout.new(balance, Vector2(1080.0, 1920.0)))
	effects.reduce_motion = false
	effects.set_merge_effect(skin_id, SkinCatalog.load_default())
	return effects


func _side(sprite: Sprite2D) -> float:
	return float(maxi(sprite.texture.get_width(), sprite.texture.get_height())) * sprite.scale.x


func _rings(effects: Effects) -> Array[Sprite2D]:
	var result: Array[Sprite2D] = []
	for sprite: Sprite2D in effects.classic_particles():
		if sprite.has_meta(Effects.META_BURST_RING):
			result.append(sprite)
	return result


func _bubbles(effects: Effects) -> Array[Sprite2D]:
	var result: Array[Sprite2D] = []
	for sprite: Sprite2D in effects.classic_particles():
		if not sprite.has_meta(Effects.META_BURST_RING) and not sprite.has_meta(Effects.META_RISING_SPARKLE):
			result.append(sprite)
	return result


func _ring_diameter(sprite: Sprite2D) -> float:
	return sprite.scale.x * Effects.BURST_RING_CANVAS_DIAMETER * float(sprite.texture.get_width()) / Effects.BURST_RING_CANVAS_PX


func _remove_files() -> void:
	for path: String in [LOG_PATH, BEST_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _boot() -> Node2D:
	_remove_files()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	tree().root.add_child(game)
	game.playtest_log = PlaytestLog.new(LOG_PATH)
	game.score.path = BEST_PATH
	game.score.load_best()
	game._start_game()
	await step_physics(2)
	return game


func _shut_down(game: Node2D) -> void:
	await step_physics(2)
	tree().paused = false
	tree().root.remove_child(game)
	game.free()
	_remove_files()


## A small pile and a blue whale on the floor, then the whale clear.
func _pile_and_clear(game: Node2D, still: bool) -> Piece:
	var layout: PoolLayout = game.layout
	var effects: Effects = game._effects
	effects.reduce_motion = still
	var whale_size: int = game.balance.max_size()
	var whale_r: float = game.balance.radius_units(whale_size)
	var whale: Piece = game._create_pool_piece(whale_size, Vector2(layout.centre_x, layout.height_to_y(whale_r)), Vector2.ZERO)
	var xs: Array[float] = [8.0, 20.0, 80.0, 92.0]
	for index: int in xs.size():
		var size: int = index + 2
		game._create_pool_piece(size, Vector2(layout.units_to_x(xs[index]), layout.height_to_y(game.balance.radius_units(size))), Vector2.ZERO)
	game._start_whale_clear()
	return whale


func _whale_view(effects: Effects) -> WaveSweepView:
	for child: Node in effects.get_children():
		if child is WaveSweepView and not child.is_queued_for_deletion() and (child as WaveSweepView).mode() != WaveSweepView.Mode.SWEEP:
			return child as WaveSweepView
	return null


func _wait_until(condition: Callable) -> int:
	var frames: int = 0
	while frames < MAX_FRAMES and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


# --- B1: no data changes --------------------------------------------------------

func test_b1_the_waits_and_classic_numbers_are_the_datas() -> bool:
	var balance: Balance = _balance()
	assert_eq(balance.get_float("whale_clear_duration"), 1.2, "whale_clear_duration 1.2 s")
	assert_eq(balance.get_float("whale_wave_sweep_time"), 1.2, "whale_wave_sweep_time 1.2 s")
	assert_eq(balance.get_int("merge_particles"), 12, "merge_particles 12 (E1)")
	assert_eq(balance.get_float("merge_particle_lifetime"), 0.6, "merge_particle_lifetime 0.6 s (E1)")
	assert_eq(balance.get_float("merge_particle_speed"), 18.0, "merge_particle_speed 18 (E1)")
	assert_eq(balance.get_float("merge_shrink_time"), 0.08, "merge_shrink_time 0.08 s")
	return true


# --- B10: the Classic merge splash -----------------------------------------------

func test_b10_classic_splash_has_12_new_bubbles_and_one_burst_ring_on_the_merge_frame() -> bool:
	var effects: Effects = _effects()
	assert_true(not effects.is_skinned(), "Classic equipped")
	assert_eq(effects.bubble_texture().get_width(), 64, "fx_bubble.png (64 px), not the procedural 32 px disc")
	# r 45: a plankton merge; 58: shrimp; 93: clownfish; 275: blue whale (balance radii at 1080 width).
	var boxes: Dictionary = {45.0: 18.0, 58.0: 18.0, 93.0: 24.8, 275.0: 38.4}
	for radius: float in boxes:
		effects.merge_splash(AT, radius)
		var bubbles: Array[Sprite2D] = _bubbles(effects)
		var rings: Array[Sprite2D] = _rings(effects)
		assert_eq(bubbles.size(), 12, "r %d: 12 bubbles on the merge's frame" % int(radius))
		assert_eq(rings.size(), 1, "r %d: one burst ring on the merge's frame" % int(radius))
		for index: int in bubbles.size():
			var bubble: Sprite2D = bubbles[index]
			assert_true(bubble.visible, "r %d #%d: visible" % [int(radius), index])
			assert_true(absf(_side(bubble) - float(boxes[radius])) < EPS, "r %d #%d: drawn %.2f px, the spec's %.1f" % [int(radius), index, _side(bubble), boxes[radius]])
			assert_eq(bubble.modulate, Color(1, 1, 1, 1), "r %d #%d: white 1.0 (BUBBLE_COLOUR 0.8 retired)" % [int(radius), index])
			var on_ring: Vector2 = AT + Vector2.from_angle(TAU * float(index) / 12.0) * radius
			assert_true(bubble.position.distance_to(on_ring) < EPS, "r %d #%d: on Classic's ring" % [int(radius), index])
		if rings.size() == 1:
			var ring: Sprite2D = rings[0]
			assert_true(absf(_ring_diameter(ring) - 1.8 * radius) < EPS, "r %d: ring diameter 1.8 r at the start" % int(radius))
			assert_true(absf(ring.modulate.a - 0.7) < EPS, "r %d: ring alpha 0.7 at the start" % int(radius))
			for bubble: Sprite2D in bubbles:
				assert_true(ring.get_index() < bubble.get_index(), "r %d: the ring is drawn under the bubbles" % int(radius))
		effects.advance_fx(0.125)
		if not _rings(effects).is_empty():
			var mid: Sprite2D = _rings(effects)[0]
			var expected: float = radius * lerpf(1.8, 3.0, 0.75)
			assert_true(absf(_ring_diameter(mid) - expected) < EPS, "r %d: ring grows with an ease out (%.1f, %.1f)" % [int(radius), _ring_diameter(mid), expected])
			assert_true(absf(mid.modulate.a - 0.35) < EPS, "r %d: alpha halfway to 0" % int(radius))
		effects.advance_fx(0.12)
		assert_eq(_rings(effects).size(), 1, "r %d: the ring lasts until 0.25 s" % int(radius))
		effects.advance_fx(0.01)
		assert_eq(_rings(effects).size(), 0, "r %d: the ring is gone at 0.25 s" % int(radius))
		effects.advance_fx(0.34)
		assert_eq(_bubbles(effects).size(), 12, "r %d: bubbles still up just before 0.6 s" % int(radius))
		effects.advance_fx(0.01)
		assert_eq(effects.classic_particles().size(), 0, "r %d: nothing left at 0.6 s" % int(radius))
	effects.queue_free()
	return true


func test_b10_the_fade_is_linear_from_1_and_the_bubbles_shrink_to_0_4() -> bool:
	var effects: Effects = _effects()
	effects.merge_burst(AT, 93.0)
	var bubble: Sprite2D = _bubbles(effects)[0]
	var start: float = _side(bubble)
	for step: int in range(1, 6):
		effects.advance_fx(0.1)
		var t: float = float(step) / 6.0
		assert_true(absf(bubble.modulate.a - (1.0 - t)) < EPS, "t %.2f: alpha %.3f is 1 - t" % [t, bubble.modulate.a])
		assert_true(absf(_side(bubble) - start * lerpf(1.0, 0.4, t)) < EPS, "t %.2f: shrinks linearly to 0.4" % t)
	effects.queue_free()
	return true


func test_b10_the_game_draws_the_strip_tools_classic_frame_for_frame() -> bool:
	var effects: Effects = _effects()
	var balance: Balance = _balance()
	var ppu: float = Effects.reference_px_per_unit(balance)
	var radius: float = 54.0
	effects.merge_splash(AT, radius)
	var elapsed: float = 0.0
	for step: int in 6:
		var drawn: Array[Dictionary] = StripTool.Strip.classic_splash(balance, ppu, AT, radius, elapsed, true)
		var shown: Array[Sprite2D] = _rings(effects) + _bubbles(effects)
		assert_eq(shown.size(), drawn.size(), "%.1f s: the strip draws as many particles as the game (%d)" % [elapsed, shown.size()])
		for index: int in mini(shown.size(), drawn.size()):
			var sprite: Sprite2D = shown[index]
			var p: Dictionary = drawn[index]
			assert_true(sprite.position.distance_to(p["position"]) < EPS, "%.1f s #%d: same place" % [elapsed, index])
			assert_true(absf(_side(sprite) - float(p["side"])) < 0.05, "%.1f s #%d: same box (%.2f, %.2f)" % [elapsed, index, _side(sprite), p["side"]])
			assert_true(absf(sprite.modulate.a - (p["colour"] as Color).a) < EPS, "%.1f s #%d: same alpha" % [elapsed, index])
		effects.advance_fx(0.1)
		elapsed += 0.1
	effects.queue_free()
	return true


func test_b5_b10_reduce_motion_and_skins_draw_no_burst_ring() -> bool:
	var effects: Effects = _effects()
	effects.reduce_motion = true
	effects.merge_splash(AT, 93.0)
	assert_eq(_bubbles(effects).size(), 12, "Reduce Motion: Classic's 12 bubbles (E6)")
	assert_eq(_rings(effects).size(), 0, "Reduce Motion: no burst ring")
	effects.whale_splash(AT, 275.0)
	assert_eq(_rings(effects).size(), 0, "Reduce Motion: the whale pops with Classic's ring, no burst ring")
	assert_eq(_bubbles(effects).size(), 24, "Reduce Motion: the whale's ring is Classic's 12")
	assert_eq(effects.rising_sparkles(40.0, 1040.0, 1840.0, 380.0, 1.2, Effects.GOLD_LIGHT).size(), 0, "Reduce Motion: no rising sparkles")
	effects.queue_free()
	var skinned: Effects = _effects("fx_confetti_pop")
	if skinned.is_skinned():
		skinned.merge_splash(AT, 93.0)
		assert_eq(_rings(skinned).size(), 0, "a skinned splash has no burst ring (E7)")
		assert_eq(skinned.classic_particles().size(), 0, "a skinned splash draws its own particles only")
	skinned.queue_free()
	return true


func test_part2_every_non_skinned_burst_takes_the_new_texture_and_floor() -> bool:
	var effects: Effects = _effects()
	effects.swap_burst(AT, 45.0)
	effects.sink_bubble(AT, 45.0)
	effects.golden_pop(AT, 45.0)
	var shown: Array[Sprite2D] = effects.classic_particles()
	# SOU-252 (part 9, 15 B23): was `+ 1` (one sink bubble); the sink draws 3 bubbles per piece.
	# SOU-262 (part 8.2, B20): was `+ 12` (a Classic ring); the golden pop is 8 gold sparkles.
	assert_eq(shown.size(), _balance().get_int("drop_swap_particles") + 3 + Effects.GOLDEN_SPARKLES, "swap ring, sink bubbles and golden pop drawn")
	for sprite: Sprite2D in shown:
		if sprite.has_meta(Effects.META_GOLDEN_POP):
			assert_eq(sprite.texture.resource_path, Effects.SPARKLE_TEXTURE_PATH, "%s: a golden pop sparkle" % sprite.name)
			continue
		assert_eq(sprite.texture, effects.bubble_texture(), "%s: fx_bubble" % sprite.name)
		# SOU-252 (part 1.1 and 9, 15 B23): the sink bubbles are small ambient particles, box 12 to 20 px.
		if sprite.has_meta(Effects.META_SINK_BUBBLE):
			assert_true(_side(sprite) >= 12.0 - EPS and _side(sprite) <= 20.0 + EPS, "%s: a sink bubble, 12 to 20 px" % sprite.name)
			continue
		assert_true(_side(sprite) >= 18.0 - EPS, "%s: at least the 18 px floor" % sprite.name)
	assert_eq(_rings(effects).size(), 0, "no burst ring on a swap, sink or golden pop")
	effects.queue_free()
	return true


# --- B2 and B3: the pool and the live cap -----------------------------------------

func test_b3_after_warm_up_a_merge_creates_no_new_sprite() -> bool:
	var effects: Effects = _effects()
	# Warm-up: one splash of every kind, and a run of overlapping merges.
	effects.whale_splash(AT, 275.0)
	effects.sink_bubble(AT, 60.0)
	effects.golden_pop(AT, 60.0)
	effects.rising_sparkles(40.0, 1040.0, 1840.0, 380.0, 1.2, Effects.GOLD_LIGHT)
	for merge: int in 20:
		effects.merge_splash(AT, 60.0)
		effects.advance_fx(0.1)
	effects.advance_fx(2.0)
	var children: int = effects.get_child_count()
	var pool: int = effects.fx_pool_size()
	assert_true(pool >= 13, "the pool holds the warmed-up sprites (%d)" % pool)
	for merge: int in 20:
		effects.merge_splash(AT, 60.0)
		assert_eq(effects.fx_pool_size(), pool - 13, "merge %d: the pool falls by the 13 drawn" % merge)
		assert_eq(effects.get_child_count(), children, "merge %d: no new node" % merge)
		effects.advance_fx(0.7)
		assert_eq(effects.fx_pool_size(), pool, "merge %d: the 13 come back to the pool" % merge)
	for merge: int in 20:
		effects.merge_splash(AT, 60.0)
		effects.advance_fx(0.1)
	assert_eq(effects.get_child_count(), children, "overlapping merges: the node count stays constant")
	assert_true(not effects.is_processing() or effects.classic_burst_count() > 0, "processing only while something is on screen")
	effects.advance_fx(2.0)
	assert_true(not effects.is_processing(), "idle: the node stops processing")
	effects.queue_free()
	return true


func test_b2_the_live_cap_halves_then_skips_unprotected_effects() -> bool:
	var effects: Effects = _effects()
	var live: Array[int] = []
	for call: int in 20:
		var before: int = effects.live_fx_count()
		var drawn: int = effects.bubble_ring(AT, 60.0, 12).size()
		if before < Effects.LIVE_HALF_FROM:
			assert_eq(drawn, mini(12, Effects.LIVE_CAP - before), "call %d at %d live: all 12" % [call, before])
		elif before < Effects.LIVE_CAP:
			assert_eq(drawn, mini(6, Effects.LIVE_CAP - before), "call %d at %d live: half (6), never past 160" % [call, before])
		else:
			assert_eq(drawn, 0, "call %d at %d live: nothing" % [call, before])
		live.append(effects.live_fx_count())
	assert_eq(live.max(), Effects.LIVE_CAP, "the live count stops at 160")
	assert_eq(effects.burst_ring(AT, 60.0, 1.8, 3.0, 0.25, 0.7), null, "at 160 an unprotected burst ring is skipped")
	# Protected: the whale's own double ring and burst ring are drawn in full past the cap.
	effects.whale_splash(AT, 275.0)
	assert_eq(effects.live_fx_count(), Effects.LIVE_CAP + 21, "the whale's 20 bubbles and its ring are drawn at the cap")
	assert_true(effects.live_unprotected_count() <= Effects.LIVE_CAP, "unprotected sprites never pass 160")
	effects.queue_free()
	return true


func test_b2_an_80_piece_sink_and_whale_clear_stay_under_the_cap() -> bool:
	var effects: Effects = _effects()
	# SOU-252 (part 9, 15 B23): was three `sink_bubble` calls of one bubble per piece; one call now draws the 3.
	for piece: int in 80:
		effects.sink_bubble(Vector2(60.0 + float(piece) * 12.0, 1500.0), 45.0)
	assert_eq(effects.live_unprotected_count(), Effects.LIVE_CAP, "240 sink bubbles asked: 160 drawn")
	effects.advance_fx(1.0)
	# A whale clear of an 80-piece pile: the pops come 1.2 / 80 s apart, the whale last.
	var peak: int = 0
	for piece: int in 79:
		effects.merge_burst(Vector2(60.0 + float(piece) * 12.0, 1500.0), 45.0)
		effects.advance_fx(1.2 / 80.0)
		peak = maxi(peak, effects.live_unprotected_count())
	var before: int = effects.live_fx_count()
	effects.whale_splash(AT, 275.0)
	assert_true(peak <= Effects.LIVE_CAP, "the pops never pass 160 (%d)" % peak)
	assert_eq(effects.live_fx_count() - before, 21, "the whale's own splash is never cut")
	effects.queue_free()
	# A 20-merge chain with Confetti Pop: profile splashes are protected, Classic sprites stay under the cap.
	var confetti: Effects = _effects("fx_confetti_pop")
	if confetti.is_skinned():
		var count: int = confetti.effect_profile().count
		for merge: int in 20:
			confetti.merge_splash(AT, 60.0)
			assert_true(count <= 20, "a profile splash is at most 20 particles (E2)")
		assert_eq(confetti.fx_particles().size(), 20 * count, "every profile splash is drawn in full")
		assert_true(confetti.live_unprotected_count() <= Effects.LIVE_CAP, "unprotected under 160")
	confetti.queue_free()
	return true


# --- The whale's own splash, sparkles and caption (bare Effects) -------------------

func test_b12_the_whale_pop_is_a_double_ring_of_20_and_a_burst_ring_to_3_4_r() -> bool:
	var effects: Effects = _effects()
	var radius: float = 275.0
	effects.whale_splash(AT, radius)
	var bubbles: Array[Sprite2D] = _bubbles(effects)
	var rings: Array[Sprite2D] = _rings(effects)
	assert_eq(bubbles.size(), 20, "20 bubbles (10 + 10)")
	assert_eq(rings.size(), 1, "one burst ring")
	var starts: Array[Vector2] = []
	for index: int in bubbles.size():
		starts.append(bubbles[index].position)
		var outer: bool = index < 10
		var ring_r: float = radius if outer else radius * 0.7
		var angle: float = TAU * (float(index % 10) + (0.0 if outer else 0.5)) / 10.0
		assert_true(bubbles[index].position.distance_to(AT + Vector2.from_angle(angle) * ring_r) < EPS, "#%d: starts on its ring" % index)
	effects.advance_fx(0.15)
	assert_true(absf(_ring_diameter(rings[0]) - radius * lerpf(1.8, 3.4, 0.75)) < EPS, "the ring grows 1.8 r to 3.4 r (ease out)")
	effects.advance_fx(0.16)
	assert_eq(_rings(effects).size(), 0, "the burst ring is gone at 0.3 s")
	effects.advance_fx(0.48)
	assert_eq(_bubbles(effects).size(), 20, "the bubbles last until 0.8 s")
	var limit: float = _balance().get_float("skin_fx_reach_max_px")
	for index: int in bubbles.size():
		var travel_px: float = 160.0 if index < 10 else 110.0
		var outward: Vector2 = Vector2.from_angle(TAU * (float(index % 10) + (0.0 if index < 10 else 0.5)) / 10.0)
		var moved: Vector2 = bubbles[index].position - starts[index]
		var t: float = 0.79 / 0.8
		var eased: float = 1.0 - (1.0 - t) * (1.0 - t)
		var along: float = (moved - Vector2(0.0, -travel_px * Effects.CLASSIC_RISE) * eased).dot(outward)
		assert_true(along <= travel_px + EPS, "#%d: travels at most %d px along its direction (%.1f)" % [index, int(travel_px), along])
		assert_true(bubbles[index].position.distance_to(AT) - radius <= limit, "#%d: within the 300 px reach past the radius (E2)" % index)
	effects.advance_fx(0.02)
	assert_eq(effects.classic_particles().size(), 0, "all gone at 0.8 s")
	effects.queue_free()
	return true


## Board operator's review (SOU-250, 2026-12-21): the 12 sparkles rise as a scattered shower, each with its own
## delay (0 to 0.3 s), speed (+- 20 %) and sideways drift; still 12, still gone at 1.2 s, still GOLD_LIGHT.
func test_b12_twelve_gold_sparkles_rise_from_the_floor_as_a_scattered_shower() -> bool:
	var effects: Effects = _effects()
	var left: float = 40.0
	var spread: float = 1000.0
	var floor_y: float = 1840.0
	var surface_y: float = 380.0
	var sparkles: Array[Sprite2D] = effects.rising_sparkles(left, left + spread, floor_y, surface_y, 1.2, Effects.GOLD_LIGHT)
	assert_eq(sparkles.size(), 12, "12 sparkles")
	var xs: Dictionary = {}
	var delays: Array[float] = []
	var speeds: Array[float] = []
	for index: int in sparkles.size():
		var sprite: Sprite2D = sparkles[index]
		assert_true(absf(sprite.position.y - floor_y) < EPS, "#%d: starts on the floor line" % index)
		assert_eq(Color(sprite.modulate, 1.0), Effects.GOLD_LIGHT, "#%d: GOLD_LIGHT" % index)
		assert_true(sprite.modulate != Effects.LIMIT_RED and Color(sprite.modulate, 1.0) != Effects.BLOOM_GOLD, "#%d: never the limit red or the bloom gold (B6)" % index)
		var side: float = _side(sprite)
		assert_true(side >= 24.0 * 0.7 - EPS and side <= 40.0 * 1.2 + EPS, "#%d: box 24 to 40 px, twinkling 0.7 to 1.2" % index)
		xs[int(sprite.position.x)] = true
		delays.append(Effects.sparkle_delay(index, 1.2))
		speeds.append(Effects.sparkle_speed(index))
		assert_true(delays[index] >= 0.0 and delays[index] <= 0.3 + EPS, "#%d: delay %.3f s within 0 to 0.3 s" % [index, delays[index]])
		assert_true(speeds[index] >= 0.8 - EPS and speeds[index] <= 1.2 + EPS, "#%d: speed x%.3f within +- 20 %%" % [index, speeds[index]])
		var waiting: bool = delays[index] > 0.0
		assert_eq(sprite.modulate.a, 0.0 if waiting else 1.0, "#%d: hidden until its delay is over" % index)
	assert_eq(xs.size(), 12, "12 different x positions")
	assert_true(delays.min() < 0.05 and delays.max() > 0.25, "the delays spread over 0 to 0.3 s (%.2f to %.2f)" % [delays.min(), delays.max()])
	assert_true(speeds.min() < 0.9 and speeds.max() > 1.1, "the speeds spread over +- 20 %% (%.2f to %.2f)" % [speeds.min(), speeds.max()])
	var starts: Array[float] = []
	for sprite: Sprite2D in sparkles:
		starts.append(sprite.position.x)
	var elapsed: float = 0.0
	for moment: float in [0.3, 0.6, 0.9]:
		effects.advance_fx(moment - elapsed)
		elapsed = moment
		var low: float = INF
		var high: float = -INF
		for index: int in sparkles.size():
			var sprite: Sprite2D = sparkles[index]
			var expected: Vector2 = Vector2(left, floor_y) + Effects.sparkle_offset(index, 12, spread, floor_y - surface_y, moment, 1.2)
			assert_true(sprite.position.distance_to(expected) < EPS, "%.1f s #%d: a pure function of the time" % [moment, index])
			assert_true(sprite.position.y >= surface_y - EPS and sprite.position.y <= floor_y + EPS, "%.1f s #%d: between the floor and the surface" % [moment, index])
			assert_true(sprite.position.x >= left - EPS and sprite.position.x <= left + spread + EPS, "%.1f s #%d: between the walls" % [moment, index])
			low = minf(low, sprite.position.y)
			high = maxf(high, sprite.position.y)
		assert_true(high - low > 150.0, "%.1f s: not one level row (heights span %.0f px)" % [moment, high - low])
	var drifted: int = 0
	for index: int in sparkles.size():
		if absf(sparkles[index].position.x - starts[index]) > 4.0:
			drifted += 1
	assert_true(drifted >= 10, "they drift sideways (%d of 12 moved more than 4 px)" % drifted)
	effects.advance_fx(1.15 - elapsed)
	for index: int in sparkles.size():
		assert_true(sparkles[index].modulate.a < 1.0, "#%d: fading at 1.15 s" % index)
	effects.advance_fx(0.06)
	assert_eq(effects.classic_particles().size(), 0, "gone at 1.2 s")
	effects.queue_free()
	return true


## Board operator's review (SOU-250, 2026-12-21): every effect of the celebration is clipped to the water body.
func test_b12_the_celebrations_effects_are_clipped_to_the_water_body() -> bool:
	var effects: Effects = _effects()
	var layout: PoolLayout = PoolLayout.new(_balance(), Vector2(1080.0, 1920.0))
	var floor_at: Vector2 = Vector2(layout.centre_x, layout.floor_y - 275.0)
	effects.merge_splash(AT, 93.0)
	var in_play: Array[Sprite2D] = effects.classic_particles()
	effects.whale_splash(floor_at, 275.0)
	effects.merge_burst(floor_at, 60.0, true)
	effects.rising_sparkles(layout.left_x, layout.right_x, layout.floor_y - 20.0, layout.wall_top_y + 20.0, 1.2, Effects.GOLD_LIGHT)
	var clip: Polygon2D = effects.tank_clip()
	assert_eq(clip.clip_children, CanvasItem.CLIP_CHILDREN_ONLY, "the clip masks its children and draws nothing itself")
	assert_eq(clip.get_parent(), effects, "the clip is a child of Effects")
	assert_eq(clip.position, Vector2.ZERO, "in the pool's coordinates")
	var polygon: PackedVector2Array = clip.polygon
	assert_eq(polygon, Effects.water_body_polygon(layout), "the water body's polygon")
	for point: Vector2 in polygon:
		assert_true(point.x >= layout.left_x - EPS and point.x <= layout.right_x + EPS, "%s: inside the walls" % point)
		assert_true(point.y >= layout.wall_top_y - EPS and point.y <= layout.floor_y + EPS, "%s: between the wall top and the floor" % point)
	var corner: Vector2 = Vector2(layout.left_x + 2.0, layout.floor_y - 2.0)
	assert_true(not Geometry2D.is_point_in_polygon(corner, polygon), "the rounded bottom corner is outside the clip")
	assert_true(Geometry2D.is_point_in_polygon(Vector2(layout.centre_x, layout.floor_y - 2.0), polygon), "the floor's middle is inside")
	var clipped: int = 0
	for sprite: Sprite2D in effects.classic_particles():
		if in_play.has(sprite):
			assert_eq(sprite.get_parent(), effects, "a merge splash in play is not clipped")
		else:
			assert_eq(sprite.get_parent(), clip, "a celebration sprite is drawn in the clip")
			clipped += 1
	assert_eq(clipped, 21 + 12 + 12, "the whale's 20 + 1, a pop's 12 and the 12 sparkles are clipped")
	# The clip has its own pool: after warm-up nothing changes parent and no node is made.
	effects.advance_fx(2.0)
	var nodes: int = effects.get_child_count()
	var clip_nodes: int = clip.get_child_count()
	effects.whale_splash(floor_at, 275.0)
	effects.merge_splash(AT, 93.0)
	assert_eq(effects.get_child_count(), nodes, "no new node in Effects")
	assert_eq(clip.get_child_count(), clip_nodes, "no new node in the clip")
	effects.queue_free()
	return true


func test_b12_the_caption_pops_in_holds_and_is_gone_at_1_2_s_and_never_crowds() -> bool:
	var effects: Effects = _effects()
	var box: Control = effects.whale_caption(AT, 570, 1.2)
	var caption: Label = box.get_node("Caption") as Label
	var number: Label = box.get_node("Number") as Label
	assert_eq(caption.text, "BLUE WHALE!", "the caption's words (D1)")
	assert_eq(number.text, "+570", "the bonus")
	# Board-operator change of part 6 (SOU-250, 2026-12-21): the caption is the headline at 72 px with the big
	# numbers' 10 px navy outline, the bonus 56 px under it (part 6 had 36 over 72).
	# SOU-269: about 1.08x for Baloo 2 (72 and 56 in Fredoka).
	assert_eq(caption.get_theme_font_size("font_size"), 78, "caption 78 px, the headline")
	assert_eq(number.get_theme_font_size("font_size"), 60, "number 60 px under it")
	assert_eq(caption.get_theme_color("font_color"), Effects.GOLD_LIGHT, "caption GOLD_LIGHT")
	assert_eq(number.get_theme_color("font_color"), Effects.GOLD, "number GOLD")
	assert_eq(caption.get_theme_color("font_outline_color"), Effects.SCORE_OUTLINE, "caption navy outline")
	assert_eq(number.get_theme_color("font_outline_color"), Effects.SCORE_OUTLINE, "number navy outline")
	assert_eq(caption.get_theme_constant("outline_size"), 10, "caption outline 10 (the big numbers')")
	assert_eq(number.get_theme_constant("outline_size"), 8, "number outline 8")
	assert_true(caption.get_theme_font_size("font_size") > number.get_theme_font_size("font_size"), "the caption is the larger line")
	assert_true(caption.position.y + caption.size.y + 8.0 <= number.position.y, "the caption is above the number with a gap (no crowding)")
	var font: Font = Effects.caption_font()
	var caption_w: float = font.get_string_size(caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x + 20.0
	var number_w: float = font.get_string_size(number.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 56).x + 16.0
	assert_true(caption_w <= caption.size.x and number_w <= number.size.x, "both lines fit their boxes (%.0f, %.0f)" % [caption_w, number_w])
	assert_eq(box.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the caption box catches no touch (B8)")
	assert_eq(caption.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the caption catches no touch (B8)")
	assert_eq(number.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the number catches no touch (B8)")
	assert_true(box.get_rect().get_center().distance_to(AT) < EPS, "centred on the caption point")
	assert_true(absf(box.scale.x - 0.6) < EPS, "pops in from 0.6")
	assert_eq(box.modulate.a, 1.0, "fully visible as it pops")
	effects.advance_fx(0.15)
	assert_true(absf(box.scale.x - 1.0) < EPS, "1.0 at 0.15 s")
	var peak: float = 0.0
	for step: int in 15:
		peak = maxf(peak, Effects.whale_caption_scale(float(step) * 0.01, false))
	assert_true(peak > 1.0, "the ease out back overshoots a little (%.3f)" % peak)
	effects.advance_fx(0.64)
	assert_eq(box.modulate.a, 1.0, "holds until the last 0.4 s")
	effects.advance_fx(0.21)
	assert_true(absf(box.modulate.a - 0.5) < 0.02, "fading over the last 0.4 s (%.3f at 1.0 s)" % box.modulate.a)
	effects.advance_fx(0.21)
	assert_eq(effects.captions().size(), 0, "gone at 1.2 s")
	assert_true(not is_instance_valid(box) or box.is_queued_for_deletion(), "the node is freed")
	effects.queue_free()
	return true


func test_b5_reduce_motion_caption_fades_without_scale() -> bool:
	var effects: Effects = _effects()
	effects.reduce_motion = true
	var box: Control = effects.whale_caption(AT, 570, 1.2)
	assert_eq(box.scale, Vector2.ONE, "no scale")
	assert_eq(box.modulate.a, 0.0, "fades in from 0")
	effects.advance_fx(0.15)
	assert_eq(box.scale, Vector2.ONE, "still no scale")
	assert_true(absf(box.modulate.a - 1.0) < EPS, "in at 0.15 s")
	effects.queue_free()
	return true


# --- The whale wave (WaveSweepView in whale mode) ------------------------------------

func test_b12_whale_mode_crosses_the_tank_in_its_time_with_a_45_percent_band_and_16_foam() -> bool:
	var balance: Balance = _balance()
	for viewport: Vector2 in [Vector2(1080, 1920), Vector2(1080, 2400), Vector2(1080, 2640), Vector2(1440, 1920)]:
		var layout: PoolLayout = PoolLayout.new(balance, viewport)
		var view: WaveSweepView = (load("res://scenes/game/wave_sweep_view.tscn") as PackedScene).instantiate() as WaveSweepView
		view.setup(layout, 0.0, Callable())
		var travel: float = balance.get_float("whale_wave_sweep_time")
		view.start_whale(travel, layout.pixels_per_unit / Effects.reference_px_per_unit(balance))
		assert_eq(view.mode(), WaveSweepView.Mode.WHALE, "%s: whale mode" % viewport)
		# The first row's last column (the rim's edge, 0.9 white, not varied): the lifted top colour toward white.
		var rim: Color = view.colours()[WaveSweepView.COLUMNS.size() - 1]
		var expected_rim: Color = WaveSweepView.WHALE_BODY_TOP.lerp(WaveSweepView.WHALE_HIGHLIGHT, 0.9)
		assert_true(Color(rim, 1.0).is_equal_approx(Color(expected_rim, 1.0)), "%s: the lifted colours and the white rim (%s)" % [viewport, rim])
		assert_eq(view.whale_lifetime(), travel + 0.15, "%s: the travel and the 0.15 s fade" % viewport)
		for step: int in 13:
			var seconds: float = travel * float(step) / 12.0
			view.set_whale_time(seconds)
			var band: Vector2 = view.band()
			assert_true(absf(band.y - WaveSweepView.whale_front_share(seconds, travel) * view.size.x) < 0.5, "%s %.2f s: the front" % [viewport, seconds])
			assert_true(band.y - band.x <= view.size.x * 0.45 + 0.5, "%s %.2f s: the band is at most 45 %% of the inner width" % [viewport, seconds])
			for point: Vector2 in view.points():
				assert_true(view.is_inside(point), "%s %.2f s: every vertex in the water body" % [viewport, seconds])
			var foam: Array[Rect2] = view.foam_rects()
			if band.y > band.x:
				assert_eq(foam.size(), 16, "%s %.2f s: 16 foam bubbles" % [viewport, seconds])
			var scale: float = layout.pixels_per_unit / Effects.reference_px_per_unit(balance)
			for rect: Rect2 in foam:
				assert_true(rect.size.x >= 20.0 * scale - EPS and rect.size.x <= 36.0 * scale + EPS, "%s: foam box 20 to 36 px" % viewport)
				for corner: Vector2 in [rect.position, rect.end, Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.position.y)]:
					assert_true(view.is_inside(corner, 0.5), "%s %.2f s: the foam stays in the water" % [viewport, seconds])
		assert_true(absf(view.band().y - view.size.x) < 0.5, "%s: the front reaches the far wall at %.1f s" % [viewport, travel])
		assert_eq(view.modulate.a, 1.0, "%s: no fade before the far wall" % viewport)
		view.set_whale_time(travel + 0.075)
		assert_true(absf(view.modulate.a - 0.5) < EPS, "%s: fading over 0.15 s" % viewport)
		view.set_whale_time(travel + 0.15)
		assert_true(view.modulate.a < EPS, "%s: faded out" % viewport)
		assert_eq(view.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s: catches no touch (B8)" % viewport)
		view.free()
	return true


func test_b5_reduce_motion_whale_wave_is_a_still_wash() -> bool:
	var balance: Balance = _balance()
	var layout: PoolLayout = PoolLayout.new(balance, Vector2(1080, 1920))
	var view: WaveSweepView = (load("res://scenes/game/wave_sweep_view.tscn") as PackedScene).instantiate() as WaveSweepView
	view.setup(layout, 0.0, Callable())
	view.start_wash(1.2)
	assert_eq(view.mode(), WaveSweepView.Mode.WASH, "the wash")
	assert_eq(view.wash_alpha(), 0.0, "fades in from 0")
	view.set_whale_time(0.3)
	assert_true(absf(view.wash_alpha() - 0.35) < EPS, "0.35 after 0.3 s")
	view.set_whale_time(0.75)
	assert_true(absf(view.wash_alpha() - 0.35) < EPS, "holds")
	view.set_whale_time(1.05)
	assert_true(absf(view.wash_alpha() - 0.175) < EPS, "fades over the last 0.3 s")
	view.set_whale_time(1.2)
	assert_eq(view.wash_alpha(), 0.0, "gone at 1.2 s")
	assert_eq(view.foam_rects().size(), 0, "no foam")
	for point: Vector2 in view.water_polygon():
		assert_true(view.is_inside(point, 0.5), "the wash covers the water only")
	view.free()
	return true


# --- B12, B7, B8 in the game ---------------------------------------------------------

func test_b12_the_celebration_in_the_game() -> bool:
	var game: Node2D = await _boot()
	var effects: Effects = game._effects
	var hz: float = float(physics_hz())
	# SOU-252: start the celebration on the first tick of a frame. Its `create_timer` runs on process time, and
	# a timer made on a later tick of a multi-tick frame (the boot's frame runs 8) is credited with the whole
	# frame, ticks before it existed included; `game_seconds()` would then read it up to 7 ticks early. Which tick
	# the boot ends on depends on the test run before this one (main's code gives 1.117 s after a game booted and
	# freed at once), so the start is aligned here. The 1.2 s and the 3-tick tolerance are unchanged.
	await tree().process_frame
	await step_physics(1)
	var whale: Piece = _pile_and_clear(game, false)
	assert_eq(game.state, game.State.CELEBRATING, "the celebration runs")
	var started: float = game_seconds()
	for child: Node in effects.get_children():
		assert_true(not child is ColorRect, "the full-screen ColorRect wave is gone")
	var view: WaveSweepView = _whale_view(effects)
	assert_not_null(view, "a whale-mode WaveSweepView in %Effects")
	if view != null:
		assert_eq(view.mode(), WaveSweepView.Mode.WHALE, "whale mode")
		assert_eq(view.get_index(), 0, "under every other effect")
		assert_eq(view.position, Vector2(game.layout.left_x, game.layout.wall_top_y), "fitted to the tank")
	var sparkles: int = 0
	for sprite: Sprite2D in effects.classic_particles():
		if sprite.has_meta(Effects.META_RISING_SPARKLE):
			sparkles += 1
	assert_eq(sparkles, 12, "12 rising sparkles")
	assert_eq(effects.captions().size(), 1, "the caption")
	var whale_at: Vector2 = whale.position
	var whale_r: float = whale.radius_px
	var whale_popped: bool = false
	var frames: int = 0
	while game.state == game.State.CELEBRATING and frames < MAX_FRAMES:
		await step_physics(1)
		frames += 1
		if not whale_popped and not is_instance_valid(whale):
			whale_popped = true
			var at_whale: int = 0
			var ring: int = 0
			for sprite: Sprite2D in effects.classic_particles():
				if sprite.has_meta(Effects.META_BURST_RING) and sprite.position.distance_to(whale_at) < 1.0:
					ring += 1
				elif not sprite.has_meta(Effects.META_RISING_SPARKLE) and sprite.position.distance_to(whale_at) <= whale_r + 1.0 + 200.0:
					at_whale += 1
			assert_eq(ring, 1, "the whale's burst ring")
			assert_true(at_whale >= 20, "the whale's double ring of 20 (%d near it)" % at_whale)
			var outside: int = 0
			for sprite: Sprite2D in effects.classic_particles():
				if sprite.get_parent() != effects.tank_clip():
					outside += 1
			assert_eq(outside, 0, "every pop, ring and sparkle of the celebration is drawn in the tank's clip")
	var took: float = game_seconds() - started
	assert_eq(game.state, game.State.PLAYING, "play resumes")
	assert_true(absf(took - 1.2) <= 3.0 / hz, "PLAYING again at 1.2 s (%.3f s)" % took)
	assert_true(whale_popped, "the whale popped (last)")
	await step_physics(1)
	assert_eq(effects.captions().size(), 0, "the caption is gone at 1.2 s")
	await step_physics(int(0.25 * hz))
	assert_eq(_whale_view(effects), null, "the wave has faded out and is freed")
	await _shut_down(game)
	return true


func test_b5_the_celebration_under_reduce_motion() -> bool:
	var game: Node2D = await _boot()
	var effects: Effects = game._effects
	_pile_and_clear(game, true)
	var view: WaveSweepView = _whale_view(effects)
	assert_not_null(view, "a view for the wash")
	if view != null:
		assert_eq(view.mode(), WaveSweepView.Mode.WASH, "a still wash, not the moving block")
	for sprite: Sprite2D in effects.classic_particles():
		assert_true(not sprite.has_meta(Effects.META_RISING_SPARKLE), "no sparkles")
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING)
	assert_eq(_rings(effects).size(), 0, "no burst ring anywhere (the whale pops with Classic's ring)")
	await _shut_down(game)
	return true


func test_b7_b8_effects_are_drawn_over_the_pieces_and_catch_no_touch() -> bool:
	var game: Node2D = await _boot()
	var effects: Effects = game._effects
	var pieces: Node = game._pieces
	assert_eq(effects.get_parent(), pieces.get_parent(), "%Effects and %Pieces share a parent")
	assert_true(effects.get_index() > pieces.get_index(), "%Effects is drawn over %Pieces")
	_pile_and_clear(game, false)
	for child: Node in effects.get_children():
		if child is Control:
			assert_eq((child as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s catches no touch" % child.name)
		if child is CanvasItem:
			assert_eq((child as CanvasItem).z_index, 0, "%s keeps the layer's z (B7)" % child.name)
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING)
	var drops: int = game.drops
	effects.merge_splash(Vector2(game.layout.centre_x, game.layout.drop_y + 40.0), 60.0)
	await step_physics(int(0.4 * float(physics_hz())))
	game.pointer_pressed(Vector2(game.layout.centre_x, game.layout.drop_y))
	game.pointer_released()
	assert_eq(game.drops, drops + 1, "a tap on a live effect drops a piece")
	await _shut_down(game)
	return true


# --- B4: the art ------------------------------------------------------------------------

func test_b4_the_pilot_textures_and_the_fx_folder_budget() -> bool:
	for path: String in [Effects.BUBBLE_TEXTURE_PATH, Effects.BURST_RING_TEXTURE_PATH]:
		var image: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
		assert_not_null(image, "%s loads" % path)
		if image == null:
			continue
		image.convert(Image.FORMAT_RGBA8)
		assert_true(image.get_width() <= 128 and image.get_height() <= 128, "%s: at most 128 x 128" % path)
		var top: float = 0.0
		var x0: int = image.get_width()
		var x1: int = -1
		for y: int in image.get_height():
			for x: int in image.get_width():
				var a: float = image.get_pixel(x, y).a
				top = maxf(top, a)
				if a > 0.05:
					x0 = mini(x0, x)
					x1 = maxi(x1, x)
		assert_true(top <= 0.9 + 1.0 / 255.0, "%s: no pixel above alpha 0.9 (%.3f)" % [path, top])
		assert_true(float(x1 - x0 + 1) >= 0.85 * float(image.get_width()), "%s: the shape fills at least 85 %%" % path)
	var total: int = 0
	for file_name: String in DirAccess.get_files_at("res://assets/fx/"):
		var file: FileAccess = FileAccess.open("res://assets/fx/" + file_name, FileAccess.READ)
		if file != null:
			total += file.get_length()
	assert_true(total <= 1024 * 1024, "assets/fx/ at most 1 MB (%d bytes)" % total)
	return true


# --- B11: the strip tool ------------------------------------------------------------------

func test_b11_the_whale_strip_composes_the_celebration() -> bool:
	var whale: Variant = StripTool.Whale.new()
	assert_eq(whale.errors, PackedStringArray(), "no error")
	assert_eq(whale.pile.size(), 7, "the pool tableau's 7 pieces")
	assert_eq(str(whale.pile[-1]["id"]), "blue_whale", "the blue whale pops last")
	var moments: Array[float] = whale.frame_seconds()
	assert_eq(moments.size(), 6, "6 frames")
	for k: int in moments.size():
		assert_true(is_equal_approx(moments[k], 0.3 * float(k)), "frame %d at %.1f s" % [k, 0.3 * float(k)])
	var first: Image = whale.render_frame(0.0)
	assert_eq(first.get_size(), Vector2i(1080, 1920), "1080 x 1920")
	assert_true(whale.glyphs_drawn > 0, "the caption is drawn with the game's font")
	var glyphs: int = whale.glyphs_drawn
	var last: Image = whale.render_frame(1.5)
	assert_eq(whale.glyphs_drawn, glyphs, "no caption after 1.2 s")
	var backdrop: Image = whale._make_backdrop()
	var changed: int = 0
	for y: int in range(0, 1920, 16):
		for x: int in range(0, 1080, 16):
			if not first.get_pixel(x, y).is_equal_approx(backdrop.get_pixel(x, y)):
				changed += 1
	assert_true(changed > 100, "frame 0 draws the pile, the caption and the sparkles (%d samples)" % changed)
	assert_true(not last.get_pixel(540, 1100).is_equal_approx(Color.BLACK), "the last frame is drawn")
	# Board operator's review: at 1.2 s the whale's double ring and burst ring are live at the floor; the strip clips
	# them to the water body as the game does, so nothing changes below the floor or in the rounded corners.
	var at_pop: Image = whale.render_frame(1.2)
	var mask: Image = whale.water_mask()
	var layout: PoolLayout = whale.layout
	var drawn_outside: int = 0
	for y: int in range(int(layout.wall_top_y) + 2, 1920, 2):
		for x: int in range(0, 1080, 2):
			if mask.get_pixel(x, y).a > 0.0:
				continue
			if not at_pop.get_pixel(x, y).is_equal_approx(backdrop.get_pixel(x, y)):
				drawn_outside += 1
	assert_eq(drawn_outside, 0, "1.2 s: no effect pixel outside the water body under the wall top")
	var whale_at: Vector2 = whale.pile[-1]["at"]
	assert_true(whale_at.y + float(whale.pile[-1]["r"]) > layout.floor_y - 2.0, "the whale sits on the floor (its ring would hang below it)")
	return true
