extends TestCase
## M1-20 (SOU-131): the HUD score never sits on the drop timer ring. Worst
## case at each phone size: a 4-digit score at the peak of its bump over the
## largest ring the layout can draw (a waiting puffer, ring at the peak of its
## warning pulse). Both rectangles come from the real nodes of the live main
## scene: the score label, and the ring's own width and gap for the puffer on
## `PoolLayout`'s waiting position.

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const LOG_PATH: String = "user://test_hud_ring_log.csv"
const BEST_PATH: String = "user://test_hud_ring_best.cfg"
const MAX_FRAMES: int = 500
const PHONE_SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]
const WORST_SCORES: Array[int] = [1000, 9999]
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


## The outer rectangle of the ring around a waiting puffer at the warning's
## pulse peak: the track (width plus its outline on both sides) out to the
## centre line, around the waiting position.
func _ring_outer_rect(game: Node2D) -> Rect2:
	var ring: DropTimerRing = game._timer_ring
	var balance: Balance = game.balance
	var layout: PoolLayout = game.layout
	var puffer_units: float = balance.radius_units(5)
	var puffer_px: float = layout.px(puffer_units)
	var base_width: float = ring.width_for(puffer_units)
	var peak_width: float = base_width * (1.0 + UiTokens.RING_PULSE_GROW)
	var outline: float = float(UiTokens.RING_OUTLINE) * ring._px_scale
	var centre_radius: float = puffer_px + ring.gap_for(puffer_units) + peak_width * 0.5
	var outer: float = centre_radius + (peak_width + 2.0 * outline) * 0.5
	return Rect2(layout.centre_x - outer, layout.drop_y - outer, outer * 2.0, outer * 2.0)


func test_the_score_clears_the_drop_timer_ring_at_the_three_phone_sizes() -> bool:
	var main: Node = await _boot_game()
	var game: Node2D = main.get_node("Game") as Node2D
	var hud: HudScreen = (main.get_node("Ui") as UiRoot).hud
	var original: Vector2i = tree().root.size
	var label: ScoreDisplay = hud.get_node("%ScoreLabel") as ScoreDisplay
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		var ring_rect: Rect2 = _ring_outer_rect(game)
		for value: int in WORST_SCORES:
			hud.on_score_changed(value, 0)
			await tree().process_frame
			await tree().process_frame
			var box: Rect2 = _score_peak_box(label)
			assert_true(not box.intersects(ring_rect), "%s, score %d: the score at its bump peak %s clears the ring %s" % [tag, value, box, ring_rect])
			assert_true(box.position.y >= 0.0, "%s, score %d: the score stays on screen (top %.0f)" % [tag, value, box.position.y])
			if size.y > 1920:
				# Taller screens have room: the score keeps its scene position and
				# the size the width fit gives it, nothing capped.
				var shown: int = label.get_theme_font_size("font_size")
				label.set_max_width(label.max_text_width)
				assert_eq(shown, label.get_theme_font_size("font_size"), "%s, score %d: no height cap where there is room" % [tag, value])
				assert_eq(label.offset_top, hud._score_base_top, "%s, score %d: the score stays at the scene's position" % [tag, value])
			else:
				assert_true(label.get_theme_font_size("font_size") >= UiTokens.FONT_BODY, "%s, score %d: still at least the body size" % [tag, value])
	tree().root.size = original
	await _shut_down(main)
	return true
