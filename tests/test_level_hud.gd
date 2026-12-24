extends TestCase
## The level HUD and the level win and fail overlays (m3-design.md 7.4 to 7.6,
## 13 M3-AC-6, 48, 49, 50; SOU-162): in level mode one goal pill takes the Best
## pill's place, with the goal on the left, a thin divider and the drops left on
## the right (Board decision 2026-12-06: no separate chip); it clears Pause, the
## Next porthole, the hint pill and the tray; the endless HUD is as it was; the win
## overlay fills the stars 0.3 s apart with the coin cue at 1.0, 1.25, 1.5, counts
## the coins up (grey "+0" on a replay), shows the tier row only on a tier clear;
## the fail overlay shows the cause and the goal progress; the buttons are in
## the order of the design and emit their signals. Geometry is read from the real
## nodes at 1080 x 1920, 2400 and 2640.

const HUD_SCENE: String = "res://scenes/ui/hud/hud.tscn"
const WIN_SCENE: String = "res://scenes/ui/level_result/level_win.tscn"
const FAIL_SCENE: String = "res://scenes/ui/level_result/level_fail.tscn"
const OVER_SCENE: String = "res://scenes/ui/game_over/game_over.tscn"
const GAME_SCENE: String = "res://scenes/game/game.tscn"
const PHONE_SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]
## The drop timer ring's left edge at 1080 px wide (the widest ring, 416 + margin).
const TIMER_RING_LEFT_X: float = 419.0
const CHIP_BOTTOM_MAX: float = 350.0
const MAX_FRAMES: int = 600
## The shared names (a unique name inside the scene).
const SETTLE_S: float = 0.35

var _progress_path: String = "user://test_level_hud_progress_%d.cfg" % OS.get_process_id()
var _log_path: String = "user://test_level_hud_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_level_hud_best_%d.cfg" % OS.get_process_id()
var _real_economy: Economy = null


# --- Helpers -----------------------------------------------------------------

func _frames(count: int) -> void:
	for _index: int in count:
		await tree().process_frame


func _wait_s(seconds: float) -> void:
	await tree().create_timer(seconds).timeout


func _resize(size: Vector2i) -> void:
	tree().root.size = size
	await _frames(4)


func _hud() -> HudScreen:
	var hud: HudScreen = (load(HUD_SCENE) as PackedScene).instantiate() as HudScreen
	tree().root.add_child(hud)
	await _frames(3)
	return hud


func _free(node: Node) -> void:
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.free()


func _control(hud: HudScreen, unique_name: String) -> Control:
	return hud.get_node("%" + unique_name) as Control


## Puts the HUD in level mode with a Score goal of `target` at `value`.
func _score_level(hud: HudScreen, value: int, target: int, drops: int, warning: bool) -> void:
	hud.on_level_started("1-2")
	hud.on_level_goal_progress("score", value, target)
	hud.on_level_drops_changed(drops, warning)
	hud.on_score_changed(value, 0)
	await _frames(3)


## The score's drawn digits at the peak of their bump (as test_hud_ring_clearance).
func _score_peak_box(hud: HudScreen) -> Rect2:
	var label: ScoreDisplay = _control(hud, "ScoreLabel") as ScoreDisplay
	var rect: Rect2 = label.get_global_rect()
	var font: Font = label.get_theme_font("font")
	var font_size: int = label.get_theme_font_size("font_size")
	var outline: float = float(label.get_theme_constant("outline_size"))
	var line_top: float = rect.get_center().y - font.get_height(font_size) * 0.5
	var baseline: float = line_top + font.get_ascent(font_size) + baseline_drop(font, font_size)
	var width: float = label.visual_width()
	# A Baloo 2 digit, generous (SOU-269; 0.75 for Fredoka).
	var height: float = 0.68 * float(font_size) + outline
	var box: Rect2 = Rect2(rect.get_center().x - width * 0.5, baseline - height + outline * 0.5, width, height)
	var pivot: Vector2 = rect.get_center()
	return Rect2(pivot + (box.position - pivot) * UiMotion.BUMP_PEAK, box.size * UiMotion.BUMP_PEAK)


# --- The HUD ---------------------------------------------------------------------

func test_the_endless_hud_has_no_level_elements() -> bool:
	var hud: HudScreen = await _hud()
	assert_true(not hud.in_level_mode(), "endless: not in level mode")
	assert_true(hud.best_pill_visible(), "endless: the Best pill shows")
	assert_true(not hud.goal_pill_visible(), "endless: no goal pill")
	assert_true(not hud.drops_chip_visible(), "endless: no drops chip")
	hud.on_score_changed(1234, 5678)
	await _frames(3)
	assert_eq(hud.best_text(), "Best 5 678", "endless: the Best text is as before")
	# Leaving level mode brings the endless HUD back exactly.
	await _score_level(hud, 10, 100, 12, false)
	assert_true(hud.goal_pill_visible() and not hud.best_pill_visible(), "level: goal pill instead of Best")
	hud.set_level_mode(false)
	await _frames(3)
	assert_true(hud.best_pill_visible() and not hud.goal_pill_visible() and not hud.drops_chip_visible(), "back to endless: Best pill only")
	_free(hud)
	return true


func test_the_goal_pill_takes_the_best_pills_place_at_the_three_sizes() -> bool:
	var hud: HudScreen = await _hud()
	var original: Vector2i = tree().root.size
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		hud.set_level_mode(false)
		await _frames(3)
		var best: Rect2 = hud.best_pill_rect()
		await _score_level(hud, 410, 460, 12, false)
		var pill: Rect2 = hud.goal_pill_rect()
		assert_true(pill.position.is_equal_approx(best.position) and is_equal_approx(pill.size.y, best.size.y), "%s: the goal pill %s starts where the Best pill was %s, same height" % [tag, pill, best])
		assert_true(pill.size.x >= best.size.x, "%s: the pill carries the drops too, so it is at least as wide" % tag)
		assert_true(not pill.intersects(hud.hint_rect()) and not pill.intersects(hud.toast_rect()), "%s: the pill %s clears the hint pill %s and the toast slot %s" % [tag, pill, hud.hint_rect(), hud.toast_rect()])
		assert_true(not pill.intersects(hud.tray().get_global_rect()), "%s: the pill clears the power-up button and its fan" % tag)
		var pause: Rect2 = hud.pause_button().get_global_rect()
		assert_true(not pill.intersects(pause), "%s: the pill clears Pause" % tag)
		assert_true(not hud.best_pill_visible(), "%s: the Best pill is absent in a level" % tag)
		assert_true(_control(hud, "NextHolder").get_global_rect().position.x > pill.end.x, "%s: the pill ends before the Next porthole" % tag)
	await _resize(original)
	_free(hud)
	return true


func test_the_goal_pill_shows_each_goal() -> bool:
	var hud: HudScreen = await _hud()
	# Score: the target number and a thin bar (score / target).
	await _score_level(hud, 230, 460, 20, false)
	assert_eq(hud.goal_text(), "460", "Score: the target number")
	assert_true(is_equal_approx(hud.goal_fraction(), 0.5), "Score: the bar is score / target")
	hud.on_level_goal_progress("score", 9999, 460)
	assert_true(is_equal_approx(hud.goal_fraction(), 1.0), "Score: the bar stops at full")
	# Make: the creature's picture, dim until made, then lit with a check.
	hud.on_level_goal_progress("make", 0, 4)
	await _frames(2)
	assert_eq(hud.goal_creature_size(), 4, "Make: the Clownfish's picture")
	assert_true(not hud.goal_made(), "Make: dim, no check, until it is made")
	assert_eq(hud.goal_text(), "", "Make: no number")
	hud.on_level_goal_progress("make", 4, 4)
	await _frames(2)
	assert_true(hud.goal_made(), "Make: lit with a check once made")
	hud.on_level_goal_progress("make", 5, 4)
	assert_true(hud.goal_made(), "Make: a larger creature keeps it lit")
	# Survive: the drops made and a ring that fills.
	hud.on_level_goal_progress("survive", 15, 60)
	await _frames(2)
	assert_eq(hud.goal_text(), "15/60", "Survive: drops made / N")
	assert_true(is_equal_approx(hud.goal_fraction(), 0.25), "Survive: the ring fills with drops / N")
	assert_eq(hud.goal_creature_size(), 0, "Survive: no creature picture")
	_free(hud)
	return true


func test_the_drops_part_is_in_the_goal_pill_and_clears_everything_at_the_three_sizes() -> bool:
	var hud: HudScreen = await _hud()
	var original: Vector2i = tree().root.size
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		for score: int in [0, 5, 88888, 123456]:
			await _score_level(hud, score, 460, 56, false)
			await _frames(2)
			var chip: Rect2 = hud.drops_chip_rect()
			var pill: Rect2 = hud.goal_pill_rect()
			var where: String = "%s, score %d" % [tag, score]
			var pause: Rect2 = hud.pause_button().get_global_rect()
			var peak: Rect2 = _score_peak_box(hud)
			assert_true(hud.goal_pill_visible() and hud.drops_chip_visible(), "%s: the drops part shows in the pill" % where)
			assert_eq(hud.drops_text(), "56", "%s: the number of drops left" % where)
			assert_true(pill.encloses(chip), "%s: the drops part is inside the one pill (%s in %s)" % [where, chip, pill])
			var divider: Rect2 = _control(hud, "GoalDivider").get_global_rect()
			assert_true(divider.end.x <= chip.position.x and pill.encloses(divider), "%s: a thin divider between the goal and the drops" % where)
			assert_true(divider.size.x <= 6.0, "%s: the divider is thin (%.0f px)" % [where, divider.size.x])
			var number: Rect2 = _control(hud, "DropsLabel").get_global_rect()
			var digit_px: float = 0.75 * float(_control(hud, "DropsLabel").get_theme_font_size("font_size"))
			assert_true(digit_px >= 0.35 * float(_control(hud, "ScoreLabel").get_theme_font_size("font_size")), "%s: a big bold number (digits %.0f px)" % [where, digit_px])
			var ring: Rect2 = _control(hud, "DropsRing").get_global_rect()
			assert_true(chip.encloses(ring) and ring.size.y >= 52.0, "%s: a clear drop icon inside the part (%s)" % [where, ring])
			assert_true(ring.end.x <= number.position.x + 6.0, "%s: the icon is left of the number" % where)
			var mid_y: float = number.position.y + number.size.y * 0.5
			assert_true(absf(mid_y - pill.get_center().y) <= pill.size.y * 0.25, "%s: the number sits mid-pill" % where)
			assert_true(pill.end.y <= 160.0, "%s: the pill stays in the top bar (%s)" % [where, pill])
			assert_true(not pill.intersects(peak), "%s: clears the score" % where)
			assert_true(not pill.intersects(pause), "%s: clears Pause" % where)
			assert_true(not pill.intersects(hud.hint_rect()), "%s: clears the hint pill" % where)
			assert_true(not pill.intersects(hud.toast_rect()), "%s: clears the toast slot" % where)
			assert_true(not pill.intersects(_control(hud, "NextHolder").get_global_rect()), "%s: clears the Next porthole" % where)
			assert_true(not pill.intersects(hud.tray().get_global_rect()), "%s: clears the power-up button and its fan" % where)
			assert_eq(_control(hud, "DropsChip").mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s: the drops part takes no touch" % where)
	# Three digits of drops, at the widest: the number stays inside its part.
	hud.on_level_drops_changed(120, false)
	await _frames(3)
	var wide: Rect2 = _control(hud, "DropsLabel").get_global_rect()
	assert_true(hud.drops_chip_rect().grow(2.0).encloses(wide), "120 drops: the number %s stays inside the pill's drops part %s" % [wide, hud.drops_chip_rect()])
	await _resize(original)
	_free(hud)
	return true


func test_the_pill_never_resizes_across_goals_and_numbers() -> bool:
	var hud: HudScreen = await _hud()
	var original: Vector2i = tree().root.size
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		hud.on_level_started("1-1")
		await _frames(3)
		var widths: Array[float] = []
		var dividers: Array[float] = []
		var drops_x: Array[float] = []
		var goals: Array = [["score", 0, 460], ["score", 1680, 1680], ["make", 0, 4], ["make", 4, 4], ["survive", 6, 60], ["survive", 90, 90]]
		for goal: Array in goals:
			for drops: int in [0, 5, 9, 10, 56, 99, 120]:
				hud.on_level_goal_progress(goal[0], goal[1], goal[2])
				hud.on_level_drops_changed(drops, drops <= 5)
				await _frames(2)
				var pill: Rect2 = hud.goal_pill_rect()
				var divider: Rect2 = _control(hud, "GoalDivider").get_global_rect()
				widths.append(pill.size.x)
				dividers.append(divider.position.x - pill.position.x)
				# The unscaled size: the amber pulse scales the part for a moment.
				drops_x.append(_control(hud, "DropsChip").size.x)
				assert_true(pill.grow(4.0).encloses(hud.drops_chip_rect()), "%s %s drops %d: the drops part stays inside the pill" % [tag, goal, drops])
		for index: int in widths.size():
			assert_true(is_equal_approx(widths[index], widths[0]), "%s: pill width fixed (%.1f vs %.1f at case %d)" % [tag, widths[index], widths[0], index])
			assert_true(is_equal_approx(dividers[index], dividers[0]), "%s: divider x fixed (%.1f vs %.1f at case %d)" % [tag, dividers[index], dividers[0], index])
			assert_true(is_equal_approx(drops_x[index], drops_x[0]), "%s: drops part width fixed at case %d" % [tag, index])
	await _resize(original)
	_free(hud)
	return true


func test_the_book_toast_shows_the_full_name_beside_the_goal_pill() -> bool:
	var hud: HudScreen = await _hud()
	var original: Vector2i = tree().root.size
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		await _score_level(hud, 0, 460, 20, false)
		for creature: int in range(1, 12):
			assert_true(hud.show_book_toast(creature), "%s: toast %d shows" % [tag, creature])
			await _frames(3)
			var toast: BookToast = hud.toast_slot_child()
			var label: Label = toast.get_node("Row/Middle/NameLabel") as Label
			var font: Font = label.get_theme_font("font")
			var drawn: float = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label.get_theme_font_size("font_size")).x
			assert_true(drawn <= label.size.x + 0.5, "%s: '%s' (%.0f px) fits its label (%.0f px)" % [tag, label.text, drawn, label.size.x])
			var rect: Rect2 = toast.get_global_rect()
			assert_true(absf(rect.get_center().x - float(size.x) * 0.5) < 2.0, "%s: toast is horizontally centred" % tag)
			assert_true(not hud.goal_pill_rect().intersects(rect), "%s: toast clears the pill" % tag)
			hud.clear_toast()
			await _frames(2)
	await _resize(original)
	_free(hud)
	return true


func test_the_drops_chip_turns_amber_and_pulses_from_five_left() -> bool:
	var hud: HudScreen = await _hud()
	await _score_level(hud, 0, 100, 6, false)
	var chip: Control = _control(hud, "DropsChip")
	assert_true(not hud.drops_amber(), "6 left: calm")
	hud.on_level_drops_changed(5, true)
	assert_true(hud.drops_amber(), "5 left: amber")
	assert_eq(hud.drops_text(), "5", "5 left: the number")
	var largest: float = 1.0
	for _index: int in 60:
		await tree().process_frame
		largest = maxf(largest, chip.scale.x)
	assert_true(largest > 1.02, "5 left: the chip pulses (peak scale %.3f)" % largest)
	hud.on_level_drops_changed(6, false)
	await _frames(2)
	assert_true(not hud.drops_amber() and chip.scale.is_equal_approx(Vector2.ONE), "back above 5: calm and still")
	_free(hud)
	return true


func test_after_the_last_drop_the_chip_shows_zero_with_a_draining_ring() -> bool:
	var hud: HudScreen = await _hud()
	await _score_level(hud, 0, 100, 1, true)
	assert_true(not hud.drops_ring_visible(), "before the last drop: no ring")
	hud.on_level_drops_changed(0, true)
	hud.on_level_end_window_changed(3.0, 3.0)
	assert_eq(hud.drops_text(), "0", "after the last drop: 0")
	assert_true(hud.drops_ring_visible() and hud.drops_amber(), "the end window: a ring, amber")
	assert_true(is_equal_approx(hud.drops_ring_fraction(), 1.0), "the ring starts full")
	hud.on_level_end_window_changed(1.5, 3.0)
	assert_true(is_equal_approx(hud.drops_ring_fraction(), 0.5), "halfway through the 3.0 s the ring is half")
	hud.on_level_end_window_changed(0.0, 3.0)
	assert_true(is_equal_approx(hud.drops_ring_fraction(), 0.0), "it drains to empty")
	hud.on_level_failed("1-2", "out_of_drops")
	assert_true(not hud.drops_amber(), "the attempt over: the chip stops pulsing")
	# A new attempt starts clean.
	hud.on_level_started("1-2")
	assert_true(not hud.drops_ring_visible(), "a new attempt: no ring")
	_free(hud)
	return true


func test_the_hud_follows_the_games_level_signals() -> bool:
	var game: Node2D = await _boot_game()
	var hud: HudScreen = await _hud()
	hud.bind_game(game)
	assert_true(game.prepare_level("1-1"), "1-1 prepares")
	game.begin_play()
	await step_physics(2)
	await _frames(3)
	assert_true(hud.in_level_mode() and hud.goal_pill_visible() and hud.drops_chip_visible(), "level_started turns level mode on")
	assert_eq(hud.drops_text(), "15", "the first level has 15 drops")
	assert_eq(hud.goal_creature_size(), 4, "1-1 is Make the Clownfish")
	assert_true(not hud.goal_made(), "not made yet")
	var a: Piece = game._create_pool_piece(3, Vector2(game.layout.units_to_x(15.0), game.layout.height_to_y(game.balance.radius_units(3))), Vector2.ZERO)
	var b: Piece = game._create_pool_piece(3, Vector2(game.layout.units_to_x(85.0), game.layout.height_to_y(game.balance.radius_units(3))), Vector2.ZERO)
	game._complete_merge(a, b, 4)
	await _frames(2)
	assert_true(hud.goal_made(), "the merge lights the Clownfish with a check")
	hud.bind_game(null)
	_free(hud)
	await _shut_down_game(game)
	return true


# --- The win overlay -------------------------------------------------------------

func _win() -> LevelWinScreen:
	var win: LevelWinScreen = (load(WIN_SCENE) as PackedScene).instantiate() as LevelWinScreen
	tree().root.add_child(win)
	await _frames(2)
	return win


func test_the_win_overlay_shows_a_first_clear() -> bool:
	var win: LevelWinScreen = await _win()
	var book_stars: Array[int] = []
	win.show_win("1-1", ProgressStore.STARS_MASK_MAX, ProgressStore.STARS_MASK_MAX, 25, 0, -1, 125, false)
	assert_eq(win.ribbon_text(), "Level clear", "the ribbon")
	assert_eq(win.stars_shown(), 7, "all three stars filled (no animation)")
	assert_true(win.coin_row_visible(), "the coin row")
	assert_eq(win.coin_text(), "+25", "+N")
	assert_true(not win.coin_is_grey(), "a first clear is not grey")
	assert_eq(win.total_text(), "125", "the balance under it")
	assert_true(not win.tier_row_visible(), "no tier row without a tier clear")
	assert_true(not win.book_row().visible, "no Ocean Book row without entries")
	var names: Array[String] = []
	for button: Button in win.buttons():
		names.append(button.text)
	assert_eq(names, ["Next level", "Try again", "Levels", "Home"], "buttons top to bottom")
	book_stars.append(3)
	book_stars.append(7)
	win.show_book_unlocks(book_stars, 12)
	assert_true(win.book_row().visible and win.book_row().picture_count() == 2, "the Book row shows the entries")
	assert_eq(win.book_row().coins_text(), "+12", "and their coins")
	_free(win)
	return true


func test_the_win_overlay_on_a_replay_tier_clear_and_the_last_level() -> bool:
	var win: LevelWinScreen = await _win()
	# A replay: nothing new, "+0" in grey, no count-up, the stars earned before filled.
	win.show_win("1-1", 1, 0, 0, 0, 7, 40, true)
	assert_eq(win.coin_text(), "+0", "a replay pays +0")
	assert_true(win.coin_is_grey(), "in grey")
	assert_true(not win.is_coin_counting(), "with no count-up")
	assert_eq(win.stars_shown(), 7, "stars earned before are shown filled")
	assert_true(not win.is_animating(), "and nothing animates on a replay")
	# A tier clear: 15 clear + 40 tier.
	win.show_win("1-5", 1, 1, 55, 40, -1, 80, false)
	assert_true(win.tier_row_visible(), "the tier row on a tier completion")
	assert_eq(win.tier_text(), "+40", "its coins")
	assert_eq(win.coin_text(), "+15", "the coin row counts the clear only")
	# SOU-185 (M5-AC-8): `6-5` was the last level ("Climb complete", no Next level); with
	# 8 tiers it is an ordinary finale and `8-5` is the last level.
	win.show_win("6-5", 7, 7, 100, 0, -1, 500, false)
	assert_eq(win.ribbon_text(), "Level clear", "6-5: an ordinary ribbon")
	assert_true(not win.climb_complete() and win.next_button().visible, "6-5: Next level")
	# The last level: Climb complete, no Next level.
	win.show_win("8-5", 7, 7, 100, 0, -1, 500, false)
	assert_eq(win.ribbon_text(), "Climb complete", "8-5: the climb ribbon")
	assert_true(win.climb_complete() and not win.next_button().visible, "8-5: no Next level")
	var names: Array[String] = []
	for button: Button in win.buttons():
		names.append(button.text)
	assert_eq(names, ["Try again", "Levels", "Home"], "8-5: Try again, Levels, Home")
	_free(win)
	return true


func test_the_stars_fill_0_3_s_apart_with_the_coin_cue_then_the_coins_count_up() -> bool:
	var win: LevelWinScreen = await _win()
	# Phase 4 (SOU-245, phase4-screens.md 3.4): the screen reads Reduce Motion on opening;
	# this test sets it, so it does not depend on the machine's setting.
	win.follow_system_motion = false
	win.reduce_motion = false
	var fills: Array = []
	var sparkles: Array[int] = []
	# Game seconds, not wall-clock ones: the runner speeds the simulation up.
	var start: float = game_seconds()
	win.star_filled.connect(func(slot: int, pitch: float) -> void:
		fills.append([slot, pitch, game_seconds() - start])
		sparkles.append(UiMotion.live_sparkles(win)))
	var finished: Array[bool] = [false]
	win.coin_countup_finished.connect(func() -> void: finished[0] = true)
	# The Clear star was earned before; the other two are new.
	win.show_win("1-2", 7, 6, 10, 0, 7, 60, true)
	assert_eq(win.stars_shown(), 1, "only the star earned before is filled at the start")
	assert_true(win.is_animating(), "the new stars animate")
	var waited: float = 0.0
	while waited < 5.0 and not finished[0]:
		await _wait_s(0.05)
		waited += 0.05
	assert_true(finished[0], "the coin count-up finishes")
	assert_eq(fills.size(), 2, "two new stars filled")
	if fills.size() == 2:
		assert_eq(fills[0][0], 1, "No power-ups first")
		assert_eq(fills[1][0], 2, "Calm water second")
		assert_true(is_equal_approx(float(fills[0][1]), 1.25) and is_equal_approx(float(fills[1][1]), 1.5), "coin pitch 1.25 then 1.5")
		var gap: float = float(fills[1][2]) - float(fills[0][2])
		assert_true(gap >= 0.2 and gap <= 0.45, "0.3 s apart (%.2f s)" % gap)
	assert_eq(win.stars_shown(), 7, "all filled at the end")
	assert_eq(win.coin_text(), "+10", "the count-up ends on +10")
	assert_eq(win.total_text(), "60", "and shows the balance")
	# Phase 4 3.4: each landing star brings at most 6 sparkles.
	assert_eq(sparkles.size(), 2, "a burst per new star")
	for index: int in sparkles.size():
		var before: int = sparkles[index - 1] if index > 0 else 0
		assert_true(sparkles[index] - before <= 6, "at most 6 sparkles per star (%s)" % [sparkles])
	# A tap on the panel skips straight to the end.
	win.show_win("1-2", 7, 7, 25, 0, -1, 80, true)
	assert_true(win.is_animating(), "a new run animates")
	win.skip()
	assert_true(not win.is_animating(), "skip ends the animation")
	assert_eq(win.stars_shown(), 7, "skip fills every star")
	assert_eq(win.coin_text(), "+25", "skip shows the full +N")
	# Under Reduce Motion: no star waits and no sparkle.
	win.close()
	win.reduce_motion = true
	fills.clear()
	win.show_win("1-2", 7, 6, 10, 0, 7, 60, true)
	assert_eq(win.stars_shown(), 7, "Reduce Motion: every star filled at once")
	assert_eq(UiMotion.live_sparkles(win), 0, "Reduce Motion: no sparkle")
	win.skip()
	assert_true(fills.is_empty(), "Reduce Motion: no star lands later")
	_free(win)
	return true


func test_the_win_buttons_emit_and_back_goes_to_the_map() -> bool:
	var win: LevelWinScreen = await _win()
	win.show_win("2-3", 1, 1, 15, 0, -1, -1, false)
	var seen: Array[String] = []
	win.next_level.connect(func() -> void: seen.append("next"))
	win.try_again.connect(func() -> void: seen.append("again"))
	win.levels.connect(func() -> void: seen.append("levels"))
	win.next_button().pressed.emit()
	win.try_again_button().pressed.emit()
	win.home.connect(func() -> void: seen.append("home"))
	win.levels_button().pressed.emit()
	win.home_button().pressed.emit()
	assert_eq(seen, ["next", "again", "levels", "home"], "the four button signals")
	seen.clear()
	win.show_win("2-3", 1, 1, 15, 0, -1, -1, false)
	var names: Array[String] = []
	for button: Button in win.buttons():
		names.append(button.text)
	assert_eq(names, ["Next level", "Try again", "Levels", "Home"], "win buttons top to bottom")
	seen.append("levels")
	assert_true(win.handle_back(), "Back is handled")
	assert_eq(seen.back(), "levels", "Back goes to the map and starts nothing")
	assert_eq(win.total_text(), "", "no total line when none is given")
	_free(win)
	return true


## Phase 4 (SOU-245, phase4-screens.md 3.3): the rectangles of 3.3 (+/- 2) at the eight
## sizes (four screens, with and without insets T 120 / B 60); the banner above the stars.
func test_the_win_overlay_layout_at_the_three_sizes() -> bool:
	var win: LevelWinScreen = await _win()
	var original: Vector2i = tree().root.size
	var sizes: Array[Vector2i] = PHONE_SIZES + ([Vector2i(1440, 1920)] as Array[Vector2i])
	for size: Vector2i in sizes:
		for insets: Vector2 in [Vector2.ZERO, Vector2(120.0, 60.0)]:
			await _resize(size)
			win.set_insets(insets.x, insets.y)
			win.show_win("3-2", 7, 7, 40, 40, -1, 300, false)
			win.show_book_unlocks([3, 4, 5, 6, 7, 8, 9] as Array[int], 30)
			await _wait_s(SETTLE_S)
			var tag: String = "%dx%d T%d" % [size.x, size.y, int(insets.x)]
			var screen: Rect2 = win.get_viewport().get_visible_rect()
			var p: float = float(size.y) - insets.y - 56.0 - 1360.0
			var tops: Array[float] = [p + 672.0, p + 872.0, p + 1024.0, p + 1176.0]
			var buttons: Array[Button] = win.buttons()
			var previous_bottom: float = -1.0
			for index: int in buttons.size():
				var button: Button = buttons[index]
				var rect: Rect2 = button.get_global_rect()
				assert_true(screen.encloses(rect), "%s: %s is on screen" % [tag, button.text])
				assert_true(rect.position.y >= screen.size.y * 0.5, "%s: %s is in the lower half" % [tag, button.text])
				assert_true(rect.position.y >= previous_bottom, "%s: %s is under the one before it" % [tag, button.text])
				previous_bottom = rect.end.y
				assert_true(absf(rect.position.y - tops[index]) <= 2.0 and absf(rect.position.x - (float(size.x) * 0.5 - 428.0)) <= 2.0, "%s: %s at 3.3's top %.0f (%s)" % [tag, button.text, tops[index], rect])
				assert_true(absf(rect.size.y - (184.0 if button == win.next_button() else 136.0)) <= 2.0, "%s: %s is %.0f tall" % [tag, button.text, rect.size.y])
			for slot: int in range(3):
				assert_true(screen.encloses(win.star_icon(slot).get_global_rect()), "%s: star slot %d is on screen" % [tag, slot])
			var banner: Rect2 = win.banner().get_global_rect()
			assert_true(screen.encloses(banner), "%s: the banner is on screen (%s)" % [tag, banner])
			assert_true(banner.end.y <= win.star_icon(0).get_global_rect().position.y, "%s: the banner is above the stars" % tag)
			assert_true((win.get_node("%TierRow") as Control).get_global_rect().end.y <= buttons[0].get_global_rect().position.y, "%s: the tier row is above the buttons" % tag)
			assert_true((win.get_node("%BookRow") as Control).get_global_rect().end.y <= buttons[0].get_global_rect().position.y, "%s: the Book row is above the buttons" % tag)
			win.close()
	await _resize(original)
	_free(win)
	return true


# --- The fail overlay ------------------------------------------------------------

func _fail() -> LevelFailScreen:
	var fail: LevelFailScreen = (load(FAIL_SCENE) as PackedScene).instantiate() as LevelFailScreen
	tree().root.add_child(fail)
	await _frames(2)
	return fail


func test_the_fail_overlay_shows_the_cause_and_the_goal_progress() -> bool:
	var fail: LevelFailScreen = await _fail()
	var balance: Balance = Balance.load_default()
	fail.show_fail("pile", "score", 410, 460)
	assert_eq(fail.cause_text(), "The pile got too high.", "Pile too high")
	assert_eq(fail.progress_text(), "Score 410 / 460", "Score progress")
	fail.show_fail("out_of_drops", "make", 3, 8)
	assert_eq(fail.cause_text(), "Out of drops.", "Out of drops")
	assert_eq(fail.progress_text(), "%s: not yet" % balance.creature_name(8), "Make progress")
	fail.show_fail("pile", "survive", 41, 60)
	assert_eq(fail.progress_text(), "Drops 41 / 60", "Survive progress")
	# Phase 4 (3.2): the progress words sit on the cream `book_chip`.
	assert_true(fail.progress_label().get_parent() == fail.progress_chip() and fail.progress_chip().texture.resource_path.ends_with("phase2/book_chip.png"), "the progress is on the book_chip")
	var names: Array[String] = []
	for button: Button in fail.buttons():
		names.append(button.text)
	assert_eq(names, ["Try again", "Levels", "Home", "Shop"], "buttons top to bottom (Shop last)")
	assert_true(fail.get_node_or_null("%CoinBox") == null and fail.get_node_or_null("%CoinLabel") == null, "no coin row on a fail")
	assert_true(not fail.book_row().visible, "no Book row without entries")
	fail.show_book_unlocks([5, 6] as Array[int], 20)
	assert_true(fail.book_row().visible and fail.book_row().picture_count() == 2, "the Book row when entries unlocked")
	fail.show_fail("pile", "score", 1, 2)
	assert_true(not fail.book_row().visible, "a new fail clears the Book row")
	var seen: Array[String] = []
	fail.try_again.connect(func() -> void: seen.append("again"))
	fail.levels.connect(func() -> void: seen.append("levels"))
	fail.shop.connect(func() -> void: seen.append("shop"))
	fail.try_again_button().pressed.emit()
	fail.home.connect(func() -> void: seen.append("home"))
	fail.levels_button().pressed.emit()
	fail.home_button().pressed.emit()
	fail.shop_button().pressed.emit()
	assert_true(fail.handle_back(), "Back is handled")
	assert_eq(seen, ["again", "levels", "home", "shop", "levels"], "the button signals; Back goes to the map")
	_free(fail)
	return true


func test_the_fail_overlay_layout_matches_game_over_at_the_three_sizes() -> bool:
	var fail: LevelFailScreen = await _fail()
	var over: GameOverScreen = (load(OVER_SCENE) as PackedScene).instantiate() as GameOverScreen
	tree().root.add_child(over)
	await _frames(2)
	var original: Vector2i = tree().root.size
	fail.show_fail("pile", "score", 410, 460)
	over.show_result(500, 500, 4, false)
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		await _wait_s(SETTLE_S)
		var tag: String = "%dx%d" % [size.x, size.y]
		var screen: Rect2 = fail.get_viewport().get_visible_rect()
		var again: Rect2 = fail.try_again_button().get_global_rect()
		var play_again: Rect2 = over.play_again_button().get_global_rect()
		# The Home button (Board, 2026-12-06) lengthens the column, so Try again sits
		# higher than Play again; it keeps the width, the height and the left edge.
		assert_true(again.size.is_equal_approx(play_again.size) and is_equal_approx(again.position.x, play_again.position.x), "%s: Try again is the size of Play again (%s vs %s)" % [tag, again, play_again])
		assert_true(again.size.y >= 184.0, "%s: Try again is as tall as the primary button" % tag)
		var previous_bottom: float = -1.0
		for button: Button in fail.buttons():
			var rect: Rect2 = button.get_global_rect()
			assert_true(screen.encloses(rect), "%s: %s is on screen" % [tag, button.text])
			assert_true(rect.position.y >= screen.size.y * 0.5, "%s: %s is in the lower half" % [tag, button.text])
			assert_true(rect.position.y >= previous_bottom, "%s: %s is under the one before it" % [tag, button.text])
			previous_bottom = rect.end.y
			if button != fail.try_again_button():
				assert_true(rect.size.y >= 136.0, "%s: %s is at least 136 px tall" % [tag, button.text])
	await _resize(original)
	_free(over)
	_free(fail)
	return true


# --- A game for the signal test --------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	for path: String in [_log_path, _best_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _boot_game() -> Node2D:
	_remove_files()
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
	store.starter_granted = true
	for kind: String in ProgressStore.POWER_UPS:
		store.power_ups[kind] = 0
	for index: int in store.size_count():
		store.book_dates[index] = "2026-12-01"
		store.book_seen[index] = true
	store.save()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	tree().root.add_child(game)
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	_real_economy = game.power_ups.economy
	game.power_ups.economy = Economy.new(store, balance)
	await step_physics(1)
	return game


func _shut_down_game(game: Node2D) -> void:
	await step_physics(2)
	tree().paused = false
	game._set_lateral(0.0)
	if game.get_parent() != null:
		game.get_parent().remove_child(game)
	game.power_ups.new_game()
	game.power_ups.economy = _real_economy
	game.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()
