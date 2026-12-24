extends TestCase
## SOU-251, phase4-effects.md Track B Task B2 (parts 4 and 5; part 15 B13 to B16 and the common rows B2, B3, B5, B6,
## B8 for these effects): the score pop's combo sizes and captions, Pop's burst ring and ghost bump, Shrink's inward
## ring, the sweep's crest foam and its "WAVE" total, the target ring's colours, and the strips of
## `tools/render_fx_strip.gd` (`--effect=combo`, `pop`, `shrink`, `sweep`). Real values, headless.

const StripTool: GDScript = preload("res://tools/render_fx_strip.gd")
const GAME_SCENE: String = "res://scenes/game/game.tscn"
const HUD_SCENE: String = "res://scenes/ui/hud/hud.tscn"
## The strips are written here by the strip test: the project's own cache folder (`.godot/`, never committed), not
## the shared `user://` of every worktree.
const STRIP_OUT: String = "res://.godot/fx_strips/SOU-251/"
const AT: Vector2 = Vector2(540.0, 1200.0)
const EPS: float = 0.01
const MAX_FRAMES: int = 600

var LOG_PATH: String = unique_user_path("test_phase4_effects_b2_log.csv")
var BEST_PATH: String = unique_user_path("test_phase4_effects_b2_best.json")


# --- Helpers -----------------------------------------------------------------

func _balance() -> Balance:
	return Balance.load_default()


## A bare Effects node on a 1080 x 1920 layout, in the tree, motion on, Classic equipped.
func _effects(still: bool = false) -> Effects:
	var balance: Balance = _balance()
	var effects: Effects = Effects.new()
	tree().root.add_child(effects)
	effects.setup(balance, PoolLayout.new(balance, Vector2(1080.0, 1920.0)))
	effects.set_merge_effect("fx_classic", SkinCatalog.load_default())
	effects.reduce_motion = still
	return effects


func _free_effects(effects: Effects) -> void:
	tree().root.remove_child(effects)
	effects.free()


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


func _side(sprite: Sprite2D) -> float:
	return float(maxi(sprite.texture.get_width(), sprite.texture.get_height())) * sprite.scale.x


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
	# The system's Reduce Motion may read on in a headless run: set it here.
	game._effects.reduce_motion = false
	return game


func _shut_down(game: Node2D) -> void:
	await step_physics(2)
	tree().paused = false
	tree().root.remove_child(game)
	game.free()
	_remove_files()


func _wait_until(condition: Callable) -> int:
	var frames: int = 0
	while frames < MAX_FRAMES and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


## A piece of `size` resting on the floor at `x_units`.
func _on_floor(game: Node2D, size: int, x_units: float) -> Piece:
	var layout: PoolLayout = game.layout
	return game._create_pool_piece(size, Vector2(layout.units_to_x(x_units), layout.height_to_y(game.balance.radius_units(size))), Vector2.ZERO)


## The score pops alive in `effects` (its direct Label children), oldest first.
func _pops(effects: Effects) -> Array[Label]:
	var result: Array[Label] = []
	for child: Node in effects.get_children():
		if child is Label and child.has_meta(Effects.META_BLOOM_POP) and not child.is_queued_for_deletion():
			result.append(child as Label)
	return result


func _caption_of(pop: Label) -> Label:
	for child: Node in pop.get_children():
		if child is Label and child.has_meta(Effects.META_POP_CAPTION):
			return child as Label
	return null


## A merge of two pieces of `size` in the game, through the game's own merge path.
func _merge(game: Node2D, size: int, x_units: float) -> void:
	var a: Piece = _on_floor(game, size, x_units)
	var b: Piece = _on_floor(game, size, x_units + 12.0)
	game._complete_merge(a, b, size + 1)


func _hud(machine: PowerUps) -> HudScreen:
	var hud: HudScreen = (load(HUD_SCENE) as PackedScene).instantiate() as HudScreen
	tree().root.add_child(hud)
	hud.bind_power_ups(machine)
	await tree().process_frame
	return hud


# --- B13: the combo ----------------------------------------------------------------

func test_b13_the_number_grows_with_the_combo_and_the_caption_reads_combo_n() -> bool:
	# SOU-269: about 1.08x for Baloo 2 (44, 52, 56, 60 and a 28 px caption in Fredoka).
	var expected_px: Dictionary = {1: 48, 2: 56, 3: 60, 4: 64, 7: 64}
	for combo: int in expected_px:
		assert_eq(Effects.score_font_px(combo), expected_px[combo], "combo %d: %d px" % [combo, expected_px[combo]])
		assert_eq(Effects.combo_caption(combo), "" if combo < 2 else "COMBO %d" % combo, "combo %d: the caption" % combo)
	assert_eq(Effects.score_font_px(0), 48, "no combo (a frozen meter): 48")
	var effects: Effects = _effects()
	for combo: int in expected_px:
		var pop: Label = effects.score_pop(AT, 12, false, Effects.combo_caption(combo), Effects.score_font_px(combo))
		assert_eq(pop.text, "+12", "combo %d: the number" % combo)
		assert_eq(pop.get_theme_font_size("font_size"), expected_px[combo], "combo %d: the number's size" % combo)
		assert_eq(pop.get_theme_color("font_color"), Effects.SCORE_COLOUR, "combo %d: #FFF8EA as today" % combo)
		assert_eq(pop.get_theme_color("font_outline_color"), Effects.SCORE_OUTLINE, "combo %d: the navy outline" % combo)
		assert_eq(pop.get_theme_constant("outline_size"), 8, "combo %d: outline 8" % combo)
		var caption: Label = _caption_of(pop)
		if combo < 2:
			assert_eq(caption, null, "combo 1: no caption")
			continue
		assert_not_null(caption, "combo %d: a caption" % combo)
		if caption == null:
			continue
		assert_eq(caption.text, "COMBO %d" % combo, "combo %d: COMBO n" % combo)
		assert_eq(caption.get_theme_color("font_color"), Color("#6FE3EF"), "combo %d: FX_CYAN" % combo)
		assert_eq(caption.get_theme_font_size("font_size"), 30, "combo %d: 30 px" % combo)
		assert_eq(caption.get_theme_color("font_outline_color"), Effects.SCORE_OUTLINE, "combo %d: navy outline" % combo)
		assert_eq(caption.get_theme_constant("outline_size"), 6, "combo %d: outline 6" % combo)
		assert_eq(caption.mouse_filter, Control.MOUSE_FILTER_IGNORE, "combo %d: the caption catches no touch (B8)" % combo)
		# Centred under the number, its ink 4 px under the number's ink: the two never touch.
		assert_true(absf(caption.position.x + caption.size.x * 0.5 - pop.size.x * 0.5) < EPS, "combo %d: centred" % combo)
		var number_centre: float = pop.size.y * 0.5
		var caption_centre: float = caption.position.y + caption.size.y * 0.5
		var number_bottom: float = number_centre + Effects.number_ink(expected_px[combo]).y
		var caption_top: float = caption_centre + Effects.caption_ink().x
		assert_true(absf(caption_top - number_bottom - 4.0) < EPS, "combo %d: 4 px between the inks (%.2f)" % [combo, caption_top - number_bottom])
	assert_eq(pop_mouse(effects), Control.MOUSE_FILTER_IGNORE, "the number catches no touch (B8)")
	_free_effects(effects)
	return true


func pop_mouse(effects: Effects) -> int:
	var pops: Array[Label] = _pops(effects)
	return pops[-1].mouse_filter if not pops.is_empty() else -1


func test_b13_a_blooms_doubled_pop_never_carries_a_caption() -> bool:
	var effects: Effects = _effects()
	var pop: Label = effects.score_pop(AT, 24, true, "COMBO 3", 56)
	assert_eq(pop.text, "+24 " + Effects.BLOOM_MARK, "the doubled number with the mark")
	assert_eq(pop.get_theme_color("font_color"), Effects.BLOOM_GOLD, "in the bloom's gold")
	assert_eq(_caption_of(pop), null, "no caption: the bloom wins (E4)")
	assert_eq(pop.get_theme_font_size("font_size"), 48, "the bloom's pop keeps 48 px (SOU-269; 44 in Fredoka)")
	_free_effects(effects)
	return true


func test_b13_combo_in_the_game_and_no_caption_while_the_meter_is_frozen() -> bool:
	var game: Node2D = await _boot()
	var effects: Effects = game._effects
	# Merges one after another on the same frame (no physics step in between, so the pile cannot merge on its own):
	# each within the combo window.
	var expected: Array[int] = [48, 56, 60, 64, 64, 64, 64]
	for k: int in expected.size():
		_merge(game, 1, 10.0 + 11.0 * float(k % 6))
		var pop: Label = _pops(effects)[-1]
		assert_eq(game.wave.combo, k + 1, "merge %d: combo %d" % [k + 1, k + 1])
		assert_eq(pop.get_theme_font_size("font_size"), expected[k], "combo %d: the number at %d" % [k + 1, expected[k]])
		var caption: Label = _caption_of(pop)
		if k == 0:
			assert_eq(caption, null, "combo 1: no caption")
		else:
			assert_true(caption != null and caption.text == "COMBO %d" % (k + 1), "combo %d: COMBO %d" % [k + 1, k + 1])
	game.wave.set_frozen(true)
	_merge(game, 1, 50.0)
	var frozen_pop: Label = _pops(effects)[-1]
	assert_eq(_caption_of(frozen_pop), null, "frozen meter: no caption")
	assert_eq(frozen_pop.get_theme_font_size("font_size"), 48, "frozen meter: 48 px (SOU-269; 44 in Fredoka)")
	game.wave.set_frozen(false)
	await _shut_down(game)
	return true


func test_b13_the_pop_rises_60_px_and_fades_and_stays_inside_the_tank() -> bool:
	var effects: Effects = _effects()
	var layout: PoolLayout = PoolLayout.new(_balance(), Vector2(1080.0, 1920.0))
	var pop: Label = effects.score_pop(AT, 12, false, "COMBO 4", 60)
	var start: float = pop.position.y
	await step_physics(int(0.35 * float(physics_hz())))
	assert_true(pop.position.y < start - 20.0, "rising (%.1f px)" % (start - pop.position.y))
	assert_true(pop.modulate.a < 1.0, "fading")
	await step_physics(int(0.45 * float(physics_hz())))
	assert_true(not is_instance_valid(pop) or pop.is_queued_for_deletion(), "gone after 0.7 s")
	# By the wall: moved in so its widest line stays inside the inner walls; at the top: under the wall top.
	for at: Vector2 in [Vector2(layout.left_x + 5.0, AT.y), Vector2(layout.right_x - 5.0, AT.y), Vector2(AT.x, layout.wall_top_y + 10.0)]:
		var edge: Label = effects.score_pop(at, 1234, false, "COMBO 7", 60)
		var centre: Vector2 = edge.position + edge.size * 0.5
		var half: float = Effects.pop_half_width(edge.text, 60, "COMBO 7")
		assert_true(centre.x - half >= layout.left_x - EPS and centre.x + half <= layout.right_x + EPS, "%s: inside the walls" % at)
		var rise: float = layout.px(_balance().get_float("score_pop_rise"))
		assert_true(centre.y - rise + Effects.number_ink(60).x >= layout.wall_top_y - EPS, "%s: under the wall top at the end of its rise" % at)
	_free_effects(effects)
	return true


func test_b5_reduce_motion_the_pop_fades_in_place() -> bool:
	var effects: Effects = _effects(true)
	var pop: Label = effects.score_pop(AT, 12, false, "COMBO 2", 52)
	var start: float = pop.position.y
	await step_physics(int(0.35 * float(physics_hz())))
	assert_eq(pop.position.y, start, "no rise")
	assert_true(pop.modulate.a < 1.0 and pop.modulate.a > 0.0, "a plain fade")
	await step_physics(int(0.45 * float(physics_hz())))
	assert_true(not is_instance_valid(pop) or pop.is_queued_for_deletion(), "gone after the same 0.7 s")
	_free_effects(effects)
	return true


## True if the circle (x, y, r) and `rect` overlap or come closer than `gap`.
func _touches(circle: Vector3, rect: Rect2, gap: float) -> bool:
	var nearest: Vector2 = Vector2(clampf(circle.x, rect.position.x, rect.end.x), clampf(circle.y, rect.position.y, rect.end.y))
	return nearest.distance_to(Vector2(circle.x, circle.y)) < circle.z + gap - EPS


## The bounding box of a circle (x, y, r).
func _circle_box(circle: Vector3) -> Rect2:
	return Rect2(circle.x - circle.z, circle.y - circle.z, circle.z * 2.0, circle.z * 2.0)


func test_b13_a_pop_keeps_clear_of_the_merged_piece_and_its_neighbours() -> bool:
	var layout: PoolLayout = PoolLayout.new(_balance(), Vector2(1080.0, 1920.0))
	var rise: float = layout.px(_balance().get_float("score_pop_rise"))
	var merged: Vector3 = Vector3(AT.x, AT.y + 60.0, 60.0 * 1.15)
	var top: Vector2 = Vector2(AT.x, AT.y + 60.0 - 60.0)
	# No pieces: the place is the one of before (pop_anchor kept inside the tank).
	var plain: Vector2 = Effects.pop_clear_centre(layout, top, "+12", 52, "COMBO 2", rise)
	var before: Vector2 = Effects.pop_centre(layout, Effects.pop_anchor(top, 52, "COMBO 2"), Effects.pop_half_width("+12", 52, "COMBO 2"), Effects.number_ink(52).x, rise)
	assert_true(plain.is_equal_approx(before), "no pieces: unmoved")
	# A neighbour right where the caption would sit (the strip's shrimp): the block moves off it, never down.
	var unmoved: Rect2 = Effects.pop_caption_rect(before, 52, "COMBO 2")
	var neighbour: Vector3 = Vector3(unmoved.end.x, unmoved.get_center().y, 28.0)
	for combo: int in [2, 3, 4, 7]:
		var px: int = Effects.score_font_px(combo)
		var caption: String = Effects.combo_caption(combo)
		var circles: PackedVector3Array = PackedVector3Array([merged, neighbour])
		var centre: Vector2 = Effects.pop_clear_centre(layout, top, "+12", px, caption, rise, circles)
		var block: Rect2 = Effects.pop_block_rect(centre, "+12", px, caption)
		var caption_rect: Rect2 = Effects.pop_caption_rect(centre, px, caption)
		assert_true(not caption_rect.intersects(_circle_box(merged)), "combo %d: the caption's box clear of the merged piece's box" % combo)
		for circle: Vector3 in circles:
			assert_true(not _touches(circle, block.grow_side(SIDE_TOP, rise), Effects.POP_CLEAR_GAP_PX), "combo %d: the block (over its rise) keeps 4 px from %s" % [combo, circle])
		assert_true(centre.y <= Effects.pop_anchor(top, px, caption).y + EPS, "combo %d: never moved down" % combo)
	# The pop the game draws sits at that place.
	var effects: Effects = _effects()
	var circles2: PackedVector3Array = PackedVector3Array([merged, neighbour])
	var pop: Label = effects.score_pop(top, 12, false, "COMBO 3", 56, circles2)
	var expected: Vector2 = Effects.pop_clear_centre(layout, top, "+12", 56, "COMBO 3", rise, circles2)
	assert_true((pop.position + pop.size * 0.5).is_equal_approx(expected), "score_pop starts at pop_clear_centre")
	_free_effects(effects)
	return true


func test_b13_the_combo_strips_pops_touch_no_piece() -> bool:
	var power: Variant = StripTool.Power.new()
	var rise: float = power.layout.px(_balance().get_float("score_pop_rise"))
	var piece: Dictionary = power._piece(power.COMBO_PIECE)
	var top: Vector2 = (piece["at"] as Vector2) + Vector2(0.0, -float(piece["r"]))
	var peak: float = maxf(1.0, _balance().get_float("merge_pop_peak"))
	var circles: PackedVector3Array = power.pile_circles(power.COMBO_PIECE, peak)
	var merged: Vector3 = Vector3((piece["at"] as Vector2).x, (piece["at"] as Vector2).y, float(piece["r"]) * peak)
	for combo: int in power.COMBO_LEVELS:
		var px: int = Effects.score_font_px(combo)
		var caption: String = Effects.combo_caption(combo)
		var centre: Vector2 = Effects.pop_clear_centre(power.layout, top, "+12", px, caption, rise, circles)
		var block: Rect2 = Effects.pop_block_rect(centre, "+12", px, caption)
		if not caption.is_empty():
			assert_true(not Effects.pop_caption_rect(centre, px, caption).intersects(_circle_box(merged)), "combo %d: the caption clear of the merged piece's box" % combo)
		for circle: Vector3 in circles:
			assert_true(not _touches(circle, block, Effects.POP_CLEAR_GAP_PX), "combo %d: the pop keeps 4 px from the piece at %s" % [combo, circle])
	var bloom: String = "+24 " + Effects.BLOOM_MARK
	var bloom_block: Rect2 = Effects.pop_block_rect(Effects.pop_clear_centre(power.layout, top, bloom, 44, "", rise, circles), bloom, 44, "")
	for circle: Vector3 in circles:
		assert_true(not _touches(circle, bloom_block, Effects.POP_CLEAR_GAP_PX), "the bloom's pop keeps 4 px from %s" % circle)
	return true


func test_b13_the_games_merge_pop_keeps_clear_of_the_pieces() -> bool:
	var game: Node2D = await _boot()
	var effects: Effects = game._effects
	# A neighbour beside the merge spot, then two merges (the second with a caption).
	var neighbour: Piece = _on_floor(game, 3, 40.0)
	_merge(game, 1, 20.0)
	_merge(game, 1, 50.0)
	var pop: Label = _pops(effects)[-1]
	var caption: String = _caption_of(pop).text if _caption_of(pop) != null else ""
	var px: int = pop.get_theme_font_size("font_size")
	var centre: Vector2 = pop.position + pop.size * 0.5
	var block: Rect2 = Effects.pop_block_rect(centre, pop.text, px, caption)
	assert_true(caption == "COMBO 2", "the second merge carries COMBO 2")
	var touching: int = 0
	for circle: Vector3 in game._pop_obstacles():
		if _touches(circle, block, 0.0):
			touching += 1
	assert_eq(touching, 0, "the pop touches no piece in the tank")
	assert_true(is_instance_valid(neighbour), "the neighbour still there")
	await _shut_down(game)
	return true


# --- B14: Pop ------------------------------------------------------------------------

func test_b14_the_target_ring_peaks_gold_for_pop_and_the_assist_and_cyan_for_shrink() -> bool:
	assert_true(HudScreen.target_ring_colour(UiTokens.GOLD_LIGHT, 1.0).is_equal_approx(Color(UiTokens.GOLD_LIGHT, 1.0)), "Pop's peak: GOLD_LIGHT")
	assert_true(HudScreen.target_ring_colour(UiTokens.OCEAN_CYAN, 1.0).is_equal_approx(Color(Color("#6FE3EF"), 1.0)), "Shrink's peak: FX_CYAN")
	assert_true(HudScreen.target_ring_colour(UiTokens.GOLD_LIGHT, 0.0).is_equal_approx(Color(UiTokens.WHITE, 0.65)), "white at the trough, alpha 0.65 as before")
	var balance: Balance = _balance()
	var machine: PowerUps = PowerUps.new(balance, null, WaveMeter.new(balance))
	var hud: HudScreen = await _hud(machine)
	assert_eq(hud.target_ring_peak(), UiTokens.WHITE, "nothing armed: white")
	machine.armed_kind = PowerUps.POP
	assert_eq(hud.target_ring_peak(), UiTokens.GOLD_LIGHT, "Pop armed: gold")
	machine.armed_kind = PowerUps.SHRINK
	assert_eq(hud.target_ring_peak(), UiTokens.OCEAN_CYAN, "Shrink armed: cyan")
	machine.armed_kind = PowerUps.NONE
	hud.on_assist_armed_changed(true)
	assert_eq(hud.target_ring_peak(), UiTokens.GOLD_LIGHT, "the assist Pop armed: gold")
	hud.on_assist_armed_changed(false)
	tree().root.remove_child(hud)
	hud.free()
	return true


func test_b14_pop_draws_the_classic_ring_and_a_burst_ring_and_bumps_the_ghost() -> bool:
	var game: Node2D = await _boot()
	var effects: Effects = game._effects
	var piece: Piece = _on_floor(game, 4, 50.0)
	await step_physics(2)
	var at: Vector2 = piece.position
	var radius: float = piece.radius_px
	var visual: PieceVisual = piece.visual
	game._pop_piece_by_power_up(piece)
	assert_true(not is_instance_valid(piece) or piece.is_queued_for_deletion(), "the body is removed on the tap's frame")
	var rings: Array[Sprite2D] = _rings(effects)
	assert_eq(rings.size(), 1, "one burst ring")
	if rings.size() == 1:
		assert_true(rings[0].position.distance_to(at) < EPS, "at the popped piece")
		assert_true(absf(_ring_diameter(rings[0]) - 1.8 * radius) < 0.5, "1.8 r at the start")
		assert_true(absf(rings[0].modulate.a - 0.7) < EPS, "alpha 0.7")
	assert_eq(_bubbles(effects).size(), game.balance.get_int("merge_particles"), "Classic's 12 bubbles")
	for sprite: Sprite2D in effects.classic_particles():
		assert_eq(sprite.get_parent(), effects.tank_clip(), "drawn inside the tank's water body")
	assert_eq(visual.get_parent(), effects, "the ghost is detached into %Effects")
	assert_true(absf(Effects.pop_ghost_scale(0.04, 0.08) - 1.12) < EPS, "the ghost reaches 1.12 at 0.04 s")
	assert_true(Effects.pop_ghost_scale(0.12, 0.08) < EPS, "and 0 at 0.12 s")
	# The ghost moves on the Effects clock (advance_fx): step it by hand on this frame.
	assert_true(absf(visual.scale.x - 1.0) < EPS, "the ghost starts at 1.0")
	effects.advance_fx(0.02)
	assert_true(absf(visual.scale.x - 1.06) < EPS, "1.06 at 0.02 s")
	effects.advance_fx(0.02)
	assert_true(absf(visual.scale.x - 1.12) < EPS, "1.12 at 0.04 s, before it shrinks")
	effects.advance_fx(0.04)
	assert_true(absf(visual.scale.x - 0.56) < EPS, "0.56 at 0.08 s")
	effects.advance_fx(0.04)
	assert_true(not is_instance_valid(visual) or visual.is_queued_for_deletion(), "gone at 0.12 s")
	assert_eq(effects.pop_ghost_count(), 0, "no ghost left")
	var hz: float = float(physics_hz())
	await step_physics(int(0.7 * hz))
	assert_eq(effects.classic_particles().size(), 0, "the ring and the bubbles are gone by 0.6 s")
	await _shut_down(game)
	return true


func test_b5_b14_pop_under_reduce_motion_is_todays() -> bool:
	var game: Node2D = await _boot()
	var effects: Effects = game._effects
	effects.reduce_motion = true
	var piece: Piece = _on_floor(game, 4, 50.0)
	await step_physics(2)
	var visual: PieceVisual = piece.visual
	game._pop_piece_by_power_up(piece)
	assert_eq(_rings(effects).size(), 0, "no burst ring")
	assert_eq(_bubbles(effects).size(), game.balance.get_int("merge_particles"), "Classic's ring")
	assert_eq(effects.pop_ghost_count(), 0, "no 1.12 bump: today's 0.08 s shrink")
	var peak: float = 0.0
	var frames: int = 0
	while is_instance_valid(visual) and not visual.is_queued_for_deletion() and frames < 30:
		peak = maxf(peak, visual.scale.x)
		await step_physics(1)
		frames += 1
	assert_true(peak <= 1.0 + EPS, "the scale never passes 1 (%.3f)" % peak)
	await _shut_down(game)
	return true


# --- B15: Shrink -------------------------------------------------------------------------

func test_b15_shrink_draws_6_bubbles_inward_and_a_shrinking_burst_ring() -> bool:
	var effects: Effects = _effects()
	var old_r: float = 68.0
	var new_r: float = 54.0
	effects.shrink_burst(AT, old_r, new_r)
	var bubbles: Array[Sprite2D] = _bubbles(effects)
	var rings: Array[Sprite2D] = _rings(effects)
	assert_eq(bubbles.size(), 6, "6 bubbles")
	assert_eq(rings.size(), 1, "one burst ring")
	for sprite: Sprite2D in bubbles:
		assert_true(absf(sprite.position.distance_to(AT) - 1.6 * old_r) < 0.5, "start at 1.6 x the old radius")
		assert_true(absf(sprite.modulate.a - 1.0) < EPS, "alpha 1.0")
		assert_eq(sprite.get_parent(), effects.tank_clip(), "inside the tank's water body")
	var start_side: float = _side(bubbles[0])
	if rings.size() == 1:
		assert_true(absf(_ring_diameter(rings[0]) - 2.4 * old_r) < 0.5, "the ring from 2.4 r(old)")
		assert_true(absf(rings[0].modulate.a - 0.5) < EPS, "alpha 0.5")
	var previous: float = 1.6 * old_r
	for step: int in 4:
		effects.advance_fx(0.05)
		var distance: float = _bubbles(effects)[0].position.distance_to(AT)
		assert_true(distance < previous, "moving inward (%.1f)" % distance)
		previous = distance
	effects.advance_fx(0.0499)
	assert_true(absf(_bubbles(effects)[0].position.distance_to(AT) - new_r) < 0.5, "at the new radius at 0.25 s")
	assert_true(absf(_side(_bubbles(effects)[0]) - 0.6 * start_side) < 0.5, "shrunk to 0.6 of the box")
	assert_true(_bubbles(effects)[0].modulate.a < 0.01, "faded out")
	if not _rings(effects).is_empty():
		assert_true(absf(_ring_diameter(_rings(effects)[0]) - 1.8 * new_r) < 0.5, "the ring at 1.8 r(new)")
	effects.advance_fx(0.002)
	assert_eq(effects.classic_particles().size(), 0, "gone at 0.25 s")
	# The fade: 1.0 until 60 % of the time, then down to 0.
	assert_eq(Effects.ring_in_alpha_at(0.6), 1.0, "full until 60 %")
	assert_true(absf(Effects.ring_in_alpha_at(0.8) - 0.5) < EPS, "half at 80 %")
	_free_effects(effects)
	return true


func test_b15_the_buoy_hop_still_draws_the_outward_ring_and_reduce_motion_too() -> bool:
	for still: bool in [false, true]:
		var effects: Effects = _effects(still)
		if still:
			effects.shrink_burst(AT, 68.0, 54.0)
		else:
			effects.swap_burst(AT, 54.0)
		assert_eq(_rings(effects).size(), 0, "%s: no burst ring" % ("Reduce Motion Shrink" if still else "the Buoy hop"))
		var bubbles: Array[Sprite2D] = _bubbles(effects)
		assert_eq(bubbles.size(), 6, "6 bubbles")
		var start: float = bubbles[0].position.distance_to(AT)
		effects.advance_fx(0.3)
		assert_true(_bubbles(effects)[0].position.distance_to(AT) > start + 20.0, "leaving outward")
		_free_effects(effects)
	return true


func test_b15_shrink_in_the_game() -> bool:
	var game: Node2D = await _boot()
	var effects: Effects = game._effects
	var piece: Piece = _on_floor(game, 5, 70.0)
	await step_physics(2)
	var old_r: float = piece.radius_px
	game._shrink_piece_by_power_up(piece)
	assert_true(piece.radius_px < old_r, "one size smaller")
	var bubbles: Array[Sprite2D] = _bubbles(effects)
	assert_eq(bubbles.size(), 6, "the inward ring")
	assert_eq(_rings(effects).size(), 1, "the shrinking burst ring")
	for sprite: Sprite2D in bubbles:
		assert_true(absf(sprite.position.distance_to(piece.position) - 1.6 * old_r) < 1.0, "at 1.6 r(old) round the piece")
	await step_physics(int(0.3 * float(physics_hz())))
	assert_eq(effects.classic_particles().size(), 0, "gone after 0.25 s")
	await _shut_down(game)
	return true


# --- B16: the sweep ----------------------------------------------------------------------

func test_b16_ten_foam_bubbles_ride_the_front_at_fixed_heights() -> bool:
	var balance: Balance = _balance()
	for viewport: Vector2 in [Vector2(1080, 1920), Vector2(1080, 2400), Vector2(1080, 2640), Vector2(1440, 1920)]:
		var layout: PoolLayout = PoolLayout.new(balance, viewport)
		var scale: float = layout.pixels_per_unit / Effects.reference_px_per_unit(balance)
		var view: WaveSweepView = (load("res://scenes/game/wave_sweep_view.tscn") as PackedScene).instantiate() as WaveSweepView
		view.setup(layout, 0.0, Callable())
		assert_eq(view.foam_rects().size(), 0, "%s: no foam before it is asked" % viewport)
		view.start_sweep_foam(scale)
		assert_eq(view.mode(), WaveSweepView.Mode.SWEEP, "%s: the sweep's mode" % viewport)
		var width: float = layout.right_x - layout.left_x
		var duration: float = balance.get_float("wave_sweep_s")
		var heights: Array[float] = []
		for step: int in 17:
			var seconds: float = duration * float(step) / 16.0
			var front: float = lerpf(layout.left_x, layout.right_x, seconds / duration)
			view.set_sweep_time(seconds)
			view.set_band(maxf(layout.left_x, front - width * 0.3), front)
			var band: Vector2 = view.band()
			var foam: Array[Rect2] = view.foam_rects()
			if band.y <= band.x:
				continue
			assert_eq(foam.size(), 10, "%s %.2f s: 10 foam bubbles" % [viewport, seconds])
			for index: int in foam.size():
				var rect: Rect2 = foam[index]
				assert_true(rect.size.x >= 16.0 * scale - EPS and rect.size.x <= 28.0 * scale + EPS, "%s: box 16 to 28 px" % viewport)
				for corner: Vector2 in [rect.position, rect.end, Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.position.y)]:
					assert_true(view.is_inside(corner, 0.5), "%s %.2f s: the foam stays in the water" % [viewport, seconds])
				var centre: Vector2 = rect.get_center()
				var fixed: float = view.size.y * lerpf(0.02, 0.98, float(index) / 9.0)
				assert_true(absf(centre.y - fixed) <= 3.0 + rect.size.y * 0.5 + 0.5, "%s: at its fixed height, bobbing" % viewport)
				# Mid-tank (away from the walls' clamp): within 2 px ahead of the leading edge at that height.
				if band.y > view.size.x * 0.2 and band.y < view.size.x * 0.8 and centre.y > view.size.y * 0.1 and centre.y < view.size.y * 0.9:
					var ahead: float = centre.x - view._lead_at(centre.y)
					assert_true(ahead >= 0.0 and ahead <= 2.0 + EPS, "%s %.2f s: within 2 px of the front (%.2f)" % [viewport, seconds, ahead])
				if step == 8:
					heights.append(centre.y)
			# Nothing touches anything else: the foam boxes never overlap.
			for i: int in foam.size():
				for j: int in range(i + 1, foam.size()):
					assert_true(not foam[i].intersects(foam[j]), "%s: foam %d and %d apart" % [viewport, i, j])
		# Each bubble bobs on its own phase (not a rigid row).
		view.set_sweep_time(0.4)
		var a: Array[Rect2] = view.foam_rects()
		view.set_sweep_time(0.45)
		var b: Array[Rect2] = view.foam_rects()
		var moves: Dictionary = {}
		for index: int in a.size():
			moves[snappedf(b[index].position.y - a[index].position.y, 0.01)] = true
		assert_true(moves.size() > 3, "%s: the bubbles bob on their own phases" % viewport)
		view.free()
	return true


func test_b16_the_sweep_in_the_game_foam_wave_total_and_classic_pops() -> bool:
	var game: Node2D = await _boot()
	var effects: Effects = game._effects
	_on_floor(game, 1, 15.0)
	_on_floor(game, 2, 45.0)
	_on_floor(game, 1, 75.0)
	await step_physics(5)
	var hz: float = float(physics_hz())
	game.start_wave_now()
	var view: WaveSweepView = game._sweep_view
	assert_not_null(view, "the sweep's block")
	var total: Label = null
	var frames: int = 0
	var foam_seen: int = 0
	while frames < MAX_FRAMES and (game.is_sweeping() or frames < 3):
		await step_physics(1)
		frames += 1
		if game.is_sweeping() and is_instance_valid(view):
			foam_seen = maxi(foam_seen, view.foam_rects().size())
		assert_eq(_rings(effects).size(), 0, "the sweep's pops are Classic rings (no burst ring)")
	assert_eq(foam_seen, 10, "10 foam bubbles on the crest")
	for pop: Label in _pops(effects):
		total = pop
	assert_not_null(total, "the total pop")
	if total != null:
		assert_eq(total.text, "+%d" % (3 * game.balance.get_int("wave_score_per_piece")), "the total")
		assert_eq(total.get_theme_font_size("font_size"), 60, "the number at 60 (SOU-269; 56 in Fredoka)")
		var caption: Label = _caption_of(total)
		assert_true(caption != null and caption.text == "WAVE", "the caption WAVE")
		if caption != null:
			assert_eq(caption.get_theme_color("font_color"), Color("#6FE3EF"), "in FX_CYAN")
	await step_physics(int(0.15 * hz) + 3)
	assert_true(not is_instance_valid(view) or view.is_queued_for_deletion(), "the block and its foam are gone after the 0.15 s fade")
	await _shut_down(game)
	return true


func test_b5_the_sweep_under_reduce_motion_has_no_foam_and_a_still_total() -> bool:
	var game: Node2D = await _boot()
	var effects: Effects = game._effects
	effects.reduce_motion = true
	_on_floor(game, 1, 30.0)
	await step_physics(5)
	game.start_wave_now()
	var view: WaveSweepView = game._sweep_view
	await step_physics(5)
	assert_eq(view.foam_rects().size(), 0, "no foam")
	await _wait_until(func() -> bool: return not game.is_sweeping())
	var pops: Array[Label] = _pops(effects)
	assert_eq(pops.size(), 1, "the total pop")
	if pops.size() == 1:
		var y: float = pops[0].position.y
		await step_physics(10)
		assert_eq(pops[0].position.y, y, "no rise")
		assert_true(_caption_of(pops[0]) != null, "the caption WAVE still shows")
	await _shut_down(game)
	return true


# --- B2, B3, B6: the cap, the pool, the colours --------------------------------------------

func test_b2_b3_the_new_rings_are_capped_and_pooled() -> bool:
	var effects: Effects = _effects()
	# Warm-up: one of each.
	effects.pop_burst(AT, 54.0)
	effects.shrink_burst(AT, 68.0, 54.0)
	effects.advance_fx(1.0)
	var children: int = effects.get_child_count() + effects.tank_clip().get_child_count()
	var pool: int = effects.fx_pool_size()
	for k: int in 10:
		effects.pop_burst(AT, 54.0)
		effects.shrink_burst(AT, 68.0, 54.0)
		effects.advance_fx(1.0)
	assert_eq(effects.get_child_count() + effects.tank_clip().get_child_count(), children, "no new Sprite2D after warm-up")
	assert_eq(effects.fx_pool_size(), pool, "every sprite back in the pool")
	# The cap: fill to 160 live with unprotected rings; then an inward ring draws nothing.
	while effects.live_fx_count() < Effects.LIVE_CAP:
		effects.bubble_ring(AT, 54.0, 12)
	assert_eq(effects.bubble_ring_in(AT, 100.0, 54.0, 6).size(), 0, "at 160 live: nothing")
	assert_true(effects.live_fx_count() <= Effects.LIVE_CAP, "never past 160")
	_free_effects(effects)
	return true


func test_b6_the_new_colours_are_not_the_reserved_ones() -> bool:
	for colour: Color in [Effects.FX_CYAN, UiTokens.GOLD_LIGHT, UiTokens.OCEAN_CYAN]:
		for reserved: String in ["#FF5C5C", "#D8F06A", "#FFD35C", "#2B2D42"]:
			assert_true(not colour.is_equal_approx(Color(reserved)), "%s is not %s" % [colour.to_html(false), reserved])
	return true


# --- The strips (B13 to B16 for the Board) --------------------------------------------------

func test_the_four_strips_compose_6_frames_each() -> bool:
	var power: Variant = StripTool.Power.new()
	assert_eq(power.errors, PackedStringArray(), "no error")
	for effect: String in ["combo", "pop", "shrink", "sweep"]:
		var glyphs: int = power.glyphs_drawn
		var written: PackedStringArray = power.render_effect_to(effect, STRIP_OUT)
		assert_eq(written.size(), 1, "%s: one strip written" % effect)
		if written.is_empty():
			continue
		var strip: Image = Image.load_from_file(written[0])
		var frame: Vector2i = Vector2i(1080, 1920) if effect == "sweep" else Vector2i(720, 720)
		assert_eq(strip.get_size(), Vector2i(6 * (frame.x + 6) - 6, frame.y), "%s: 6 frames of %s" % [effect, frame])
		if effect == "combo" or effect == "sweep":
			assert_true(power.glyphs_drawn > glyphs, "%s: the pop is drawn with the game's font" % effect)
	assert_eq(power.errors, PackedStringArray(), "no error after the renders")
	# The sweep: the foam rides the front and no pixel is drawn outside the water body under the wall top.
	var mid: Image = power.sweep_frame(0.4)
	var backdrop: Image = power._make_backdrop()
	var mask: Image = power.water_mask()
	var outside: int = 0
	for y: int in range(int(power.layout.wall_top_y) + 4, 1920, 3):
		for x: int in range(0, 1080, 3):
			if mask.get_pixel(x, y).a > 0.0:
				continue
			if not mid.get_pixel(x, y).is_equal_approx(backdrop.get_pixel(x, y)):
				outside += 1
	assert_eq(outside, 0, "0.4 s: nothing drawn outside the water body below the wall top")
	return true
