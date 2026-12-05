extends TestCase
## M1-20 (SOU-131): the HUD shows scores in the short form (`score_compact`),
## on its own row below the top bar, at a large font that never changes with the
## value. At each phone size and for scores of 1 to 8 digits, at the peak of the
## bump: the score fits its row with padding, the row is below the top bar and
## inside the HUD band, and the waiting piece's ring (clownfish, the real worst
## case, at its warning peak) is below the score. The drop height is unchanged.
## Every rectangle comes from the real nodes of the live main scene.

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const LOG_PATH: String = "user://test_hud_ring_log.csv"
const BEST_PATH: String = "user://test_hud_ring_best.cfg"
const MAX_FRAMES: int = 500
const PHONE_SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]
## 1, 4, 5, 6, 7 and 8 digits, then the widest-looking short forms (888,8K; 88 888).
const SCORES: Array[int] = [5, 1234, 12345, 123456, 1234567, 12345678, 888888, 88888]
## The widest Best values: six characters.
const BESTS: Array[int] = [0, 581, 99999, 888888, 999999, 12345678]
## Height of a digit in Fredoka bold, as a fraction of the font size (generous).
const DIGIT_HEIGHT_EM: float = 0.75


func _remove_files() -> void:
	for path: String in [LOG_PATH, BEST_PATH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _wait_until(condition: Callable) -> int:
	var frames: int = 0
	while frames < MAX_FRAMES and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


func _touch(viewport: Viewport, at: Vector2, pressed: bool) -> void:
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.position = viewport.get_final_transform() * at
	touch.index = 0
	touch.pressed = pressed
	Input.parse_input_event(touch)
	await tree().process_frame
	await tree().process_frame


func _boot_game() -> Node:
	_remove_files()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	await tree().process_frame
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	main.quits_app = false
	tree().root.add_child(main)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	game.playtest_log = PlaytestLog.new(LOG_PATH)
	game.score.path = BEST_PATH
	game.score.load_best()
	ui.show_menu(game.best_score(), false)
	await step_physics(2)
	await _wait_until(func() -> bool: return ui.menu_accepts_input() and not main.transitioning())
	await _touch(game.get_viewport(), ui.menu_screen.play_button().get_global_rect().get_center(), true)
	await _touch(game.get_viewport(), ui.menu_screen.play_button().get_global_rect().get_center(), false)
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and game._held != null)
	await tree().process_frame
	await tree().process_frame
	return main


func _shut_down(main: Node) -> void:
	await step_physics(2)
	tree().paused = false
	tree().root.remove_child(main)
	main.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


func _resize(size: Vector2i) -> void:
	tree().root.size = size
	await step_physics(4)
	await tree().process_frame
	await tree().process_frame


## The drawn digits at the peak of their bump (same model as test_cleanup_m1).
func _score_peak_box(label: ScoreDisplay) -> Rect2:
	var rect: Rect2 = label.get_global_rect()
	var font: Font = label.get_theme_font("font")
	var font_size: int = label.get_theme_font_size("font_size")
	var outline: float = float(label.get_theme_constant("outline_size"))
	var line_top: float = rect.get_center().y - font.get_height(font_size) * 0.5
	var baseline: float = line_top + font.get_ascent(font_size)
	var width: float = label.visual_width()
	var height: float = DIGIT_HEIGHT_EM * float(font_size) + outline
	var box: Rect2 = Rect2(rect.get_center().x - width * 0.5, baseline - height + outline * 0.5, width, height)
	var pivot: Vector2 = rect.get_center()
	return Rect2(pivot + (box.position - pivot) * UiMotion.BUMP_PEAK, box.size * UiMotion.BUMP_PEAK)


## The outer rectangle of the ring around a waiting piece of `piece_size` at the
## warning's pulse peak: the track (width plus its outline on both sides) out
## to the centre line, around the waiting position.
func _ring_outer_rect(game: Node2D, piece_size: int) -> Rect2:
	var ring: DropTimerRing = game._timer_ring
	var balance: Balance = game.balance
	var layout: PoolLayout = game.layout
	var units: float = balance.radius_units(piece_size)
	var base_width: float = ring.width_for(units)
	var peak_width: float = base_width * (1.0 + UiTokens.RING_PULSE_GROW)
	var outline: float = float(UiTokens.RING_OUTLINE) * ring._px_scale
	var centre_radius: float = layout.px(units) + ring.gap_for(units) + peak_width * 0.5
	var outer: float = centre_radius + (peak_width + 2.0 * outline) * 0.5
	return Rect2(layout.centre_x - outer, layout.drop_y - outer, outer * 2.0, outer * 2.0)


func _control(hud: HudScreen, unique_name: String) -> Control:
	return hud.get_node("%" + unique_name) as Control


func test_score_compact_is_short_truncated_and_leaves_score_alone() -> bool:
	var table: Dictionary = {
		0: "0", 9: "9", 99999: "99 999", 100000: "100,0K", 100049: "100,0K",
		123456: "123,4K", 999999: "999,9K", 1000000: "1,00M", 1234567: "1,23M",
		12345678: "12,3M", 123456789: "123M", 999999999: "999M",
		1000000000: "1,00B", 1234567890: "1,23B",
	}
	for value: int in table:
		assert_eq(UiFormat.score_compact(value), table[value], "score_compact(%d)" % value)
		assert_true(UiFormat.score_compact(value).length() <= 6, "%d: at most 6 characters" % value)
	assert_eq(UiFormat.score(123456), "123 456", "score() keeps the full number")
	assert_eq(UiFormat.score(1234567890), "1 234 567 890", "score() is unchanged for a billion")
	return true


func test_the_score_row_keeps_a_large_fixed_font_and_clears_everything_at_the_three_phone_sizes() -> bool:
	var main: Node = await _boot_game()
	var game: Node2D = main.get_node("Game") as Node2D
	var hud: HudScreen = (main.get_node("Ui") as UiRoot).hud
	var original: Vector2i = tree().root.size
	var label: ScoreDisplay = _control(hud, "ScoreLabel") as ScoreDisplay
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		var screen: Rect2 = game.get_viewport().get_visible_rect()
		var layout: PoolLayout = game.layout
		var clownfish: Rect2 = _ring_outer_rect(game, 4)
		var band: float = layout.hud_band_px
		# The tall phones keep main's scale: 10 px per unit (only 9:16 scales down).
		if size.y >= 2400:
			assert_eq(layout.pixels_per_unit, 10.0, "%s: px per unit is main's 10" % tag)
			assert_eq(layout.right_x - layout.left_x, 1000.0, "%s: the pool is 1000 px wide as on main" % tag)
		# The drop height is unchanged: 160 units above the floor, at this scale.
		assert_eq(game.balance.get_float("drop_height"), 160.0, "%s: drop_height is still 160 units" % tag)
		assert_true(is_equal_approx(layout.floor_y - layout.drop_y, 160.0 * layout.pixels_per_unit), "%s: the waiting piece is 160 units above the floor" % tag)
		# Taps: the score row is HUD band (drops nothing); just below the band drops.
		var score_row: Rect2 = _control(hud, "ScoreRow").get_global_rect()
		assert_true(not game.in_play_area(score_row.get_center()), "%s: a tap on the score row is not in the play area" % tag)
		assert_true(score_row.end.y <= layout.playfield_top_y + 0.5, "%s: the row ends where the play area begins" % tag)
		assert_true(game.in_play_area(Vector2(layout.centre_x, layout.playfield_top_y + 1.0)), "%s: a tap just below the band is in the play area" % tag)
		var fixed_size: int = -1
		for value: int in SCORES:
			hud.on_score_changed(value, 0)
			await tree().process_frame
			await tree().process_frame
			var where: String = "%s, score %d (%s)" % [tag, value, hud.score_text()]
			var row: Rect2 = _control(hud, "ScoreRow").get_global_rect()
			var best: Rect2 = _control(hud, "BestPanel").get_global_rect()
			var next: Rect2 = _control(hud, "NextHolder").get_global_rect().merge(_control(hud, "NextTag").get_global_rect())
			var pause: Rect2 = hud.pause_button().get_global_rect()
			var box: Rect2 = _score_peak_box(label)
			assert_eq(hud.score_text(), UiFormat.score_compact(value), "%s: the short form" % where)
			var font_size: int = label.get_theme_font_size("font_size")
			if fixed_size < 0:
				fixed_size = font_size
			assert_eq(font_size, fixed_size, "%s: the font size is fixed (never shrinks with the value)" % where)
			assert_true(box.position.x >= row.position.x + HudScreen.SCORE_PADDING - 0.5 and box.end.x <= row.end.x - HudScreen.SCORE_PADDING + 0.5, "%s: the score at its peak %s fits its row %s with padding" % [where, box, row])
			assert_true(box.position.y >= row.position.y - 0.5 and box.end.y <= row.end.y + 0.5, "%s: the score at its peak %s stays inside its row %s" % [where, box, row])
			assert_true(box.end.y <= band + 0.5, "%s: the row's score (%s) is inside the HUD band (%.0f px)" % [where, box, band])
			assert_true(not box.intersects(best), "%s: clears the Best pill %s" % [where, best])
			assert_true(not box.intersects(next), "%s: clears the Next porthole %s" % [where, next])
			assert_true(not box.intersects(pause), "%s: clears Pause" % where)
			assert_true(box.position.y >= maxf(best.end.y, maxf(next.end.y, pause.end.y)), "%s: the row is below the whole top bar" % where)
			assert_true(not box.intersects(clownfish), "%s: clears the clownfish ring %s" % [where, clownfish])
			assert_true(clownfish.position.y >= box.end.y, "%s: the waiting clownfish's ring (top %.0f) is below the score (bottom %.0f)" % [where, clownfish.position.y, box.end.y])
			assert_true(screen.encloses(box), "%s: on screen" % where)
		assert_true(fixed_size >= 130, "%s: the fixed size (%d) keeps the large score (130 px at least)" % [tag, fixed_size])
		# The Best pill: each widest value fits with padding.
		for best_value: int in BESTS:
			hud.on_score_changed(0, best_value)
			await tree().process_frame
			await tree().process_frame
			var panel: Rect2 = _control(hud, "BestPanel").get_global_rect()
			var best_label: Label = _control(hud, "BestLabel") as Label
			var text_width: float = best_label.get_theme_font("font").get_string_size(best_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, best_label.get_theme_font_size("font_size")).x
			assert_eq(best_label.text, UiFormat.score_compact(best_value), "%s: the Best pill uses the short form" % tag)
			assert_true(text_width + 48.0 <= panel.size.x, "%s: best %s (%.0f px) fits the pill (%.0f px wide) with padding" % [tag, best_label.text, text_width, panel.size.x])
	tree().root.size = original
	await _shut_down(main)
	return true
