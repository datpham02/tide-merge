extends TestCase
## M1 cleanup (SOU-129): the HUD shows a score of 0 (design section 10), its
## top bar keeps the score clear of the Best pill and the Next porthole at the
## three phone sizes, and the Next porthole owns its touches without eating a
## tap below the HUD band (design section 4, "Play area"). Touches go through
## `Input.parse_input_event` as real `InputEventScreenTouch` events on the live
## main scene. Also checks the test runner's file discovery and that
## `art_src/` is kept out of the import while its sources stay readable.

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const RUNNER: String = "res://tests/run_tests.gd"
const MAX_FRAMES: int = 500
const PHONE_SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]
## Short to long scores and bests; a long best widens the Best pill. A merge
## scores 1 to 55, so seven digits is far beyond a real game; eight digits
## with an eight-digit best no longer fit at 1080 px, because ScoreDisplay
## never shrinks below UiTokens.FONT_BODY.
const SCORES: Array[Vector2i] = [
	Vector2i(0, 0), Vector2i(7, 0), Vector2i(12480, 48210),
	Vector2i(999999, 0), Vector2i(1234567, 1234567),
]
## Height of a digit in Baloo 2 ExtraBold, as a fraction of the font size (generous;
## measured 0.639 with the overshoot, SOU-269; it was 0.75 for Fredoka).
const DIGIT_HEIGHT_EM: float = 0.68

## Per-process test files (SOU-145): every checkout shares one `user://` folder.
var _log_path: String = "user://test_cleanup_m1_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_cleanup_m1_best_%d.cfg" % OS.get_process_id()


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for path: String in [_log_path, _best_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _wait_until(condition: Callable) -> int:
	var frames: int = 0
	while frames < MAX_FRAMES and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


func _game(main: Node) -> Node2D:
	return main.get_node("Game") as Node2D


func _ui(main: Node) -> UiRoot:
	return main.get_node("Ui") as UiRoot


## The app as launched, log and best redirected, then Play by a real tap.
## Nothing resizes the window first: the HUD lays out as it does at launch.
func _boot_game() -> Node:
	_remove_files()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	await tree().process_frame
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	main.quits_app = false
	tree().root.add_child(main)
	var game: Node2D = _game(main)
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	_ui(main).show_menu(game.best_score(), false)
	await step_physics(2)
	await _wait_until(func() -> bool: return _ui(main).menu_accepts_input() and not main.transitioning())
	await _tap(game.get_viewport(), _ui(main).menu_screen.play_button().get_global_rect().get_center())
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


func _touch(viewport: Viewport, at: Vector2, pressed: bool) -> void:
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.position = viewport.get_final_transform() * at
	touch.index = 0
	touch.pressed = pressed
	Input.parse_input_event(touch)
	await tree().process_frame
	await tree().process_frame


func _tap(viewport: Viewport, at: Vector2) -> void:
	await _touch(viewport, at, true)
	await _touch(viewport, at, false)


## Resizes the window and lets the stretch, the game's relayout and the HUD's
## deferred refit run.
func _resize(size: Vector2i) -> void:
	tree().root.size = size
	await step_physics(4)
	await tree().process_frame
	await tree().process_frame


func _effective_alpha(node: CanvasItem) -> float:
	var alpha: float = node.self_modulate.a
	var current: Node = node
	while current != null:
		var item: CanvasItem = current as CanvasItem
		if item != null:
			alpha *= item.modulate.a
		current = current.get_parent()
	return alpha


func _hud_control(hud: HudScreen, unique_name: String) -> Control:
	return hud.get_node("%" + unique_name) as Control


## The drawn digits, at rest or at the peak of their bump. Width: the number's
## width (outline included), centred on the label. Height: from the baseline
## up by DIGIT_HEIGHT_EM of the font size, plus the outline; the label centres
## its one line vertically and the font moves its glyphs down by its baseline
## offset (SOU-269). The bump scales by UiMotion.BUMP_PEAK around the
## label's centre (UiMotion.bump puts the pivot there).
func _score_box(hud: HudScreen, at_peak: bool) -> Rect2:
	var label: ScoreDisplay = _hud_control(hud, "ScoreLabel") as ScoreDisplay
	var rect: Rect2 = label.get_global_rect()
	var font: Font = label.get_theme_font("font")
	var font_size: int = label.get_theme_font_size("font_size")
	var outline: float = float(label.get_theme_constant("outline_size"))
	var line_top: float = rect.get_center().y - font.get_height(font_size) * 0.5
	var baseline: float = line_top + font.get_ascent(font_size) + baseline_drop(font, font_size)
	var width: float = label.visual_width()
	var height: float = DIGIT_HEIGHT_EM * float(font_size) + outline
	var box: Rect2 = Rect2(rect.get_center().x - width * 0.5, baseline - height + outline * 0.5, width, height)
	if not at_peak:
		return box
	var pivot: Vector2 = rect.get_center()
	return Rect2(pivot + (box.position - pivot) * UiMotion.BUMP_PEAK, box.size * UiMotion.BUMP_PEAK)


## The Next porthole with its NEXT tag.
func _porthole_rect(hud: HudScreen) -> Rect2:
	return _hud_control(hud, "NextHolder").get_global_rect().merge(_hud_control(hud, "NextTag").get_global_rect())


# --- Item 1: the HUD shows 0 --------------------------------------------------

func test_the_hud_shows_a_score_of_0_on_screen_when_a_game_starts() -> bool:
	var main: Node = await _boot_game()
	var game: Node2D = _game(main)
	var hud: HudScreen = _ui(main).hud
	var screen: Rect2 = game.get_viewport().get_visible_rect()
	assert_eq(game.score.score, 0, "a new game scores 0")
	assert_eq(hud.score_text(), "0", "the HUD score reads 0")
	var label: ScoreDisplay = _hud_control(hud, "ScoreLabel") as ScoreDisplay
	assert_true(label.is_visible_in_tree(), "the score is visible")
	assert_true(_effective_alpha(label) > 0.99, "the score is opaque (alpha %.2f)" % _effective_alpha(label))
	assert_eq(label.get_theme_font_size("font_size"), label.fixed_font_size, "a 0 is shown at the HUD slot's fixed size (SOU-131), never shrunk")
	var box: Rect2 = _score_box(hud, false)
	assert_true(screen.encloses(box), "the 0 is on screen (%s in %s)" % [box, screen])
	var pause_left: float = hud.pause_button().get_global_rect().position.x
	var best_bottom: float = _hud_control(hud, "BestPanel").get_global_rect().end.y
	assert_true(box.position.x >= pause_left - 1.0 and box.position.x <= pause_left + 40.0, "the 0 is at the top left, from the Pause button's left edge (x %.0f, Pause %.0f)" % [box.position.x, pause_left])
	assert_true(box.position.y >= best_bottom, "the 0 is under the Best pill (y %.0f, pill bottom %.0f)" % [box.position.y, best_bottom])
	await _shut_down(main)
	return true


# --- Item 2: no overlap in the top bar ---------------------------------------

func test_the_top_bar_never_overlaps_at_the_three_phone_sizes() -> bool:
	var main: Node = await _boot_game()
	var game: Node2D = _game(main)
	var hud: HudScreen = _ui(main).hud
	var original: Vector2i = tree().root.size
	# Back to the first size at the end: a shrink after a grow must refit too.
	var sizes: Array[Vector2i] = PHONE_SIZES.duplicate()
	sizes.append(PHONE_SIZES[0])
	for size: Vector2i in sizes:
		await _resize(size)
		var screen: Rect2 = game.get_viewport().get_visible_rect()
		var tag: String = "%dx%d" % [size.x, size.y]
		assert_eq(screen.size, Vector2(size), "%s: the viewport" % tag)
		for pair: Vector2i in SCORES:
			hud.on_score_changed(pair.x, pair.y)
			await tree().process_frame
			var pause: Rect2 = hud.pause_button().get_global_rect()
			var best: Rect2 = _hud_control(hud, "BestPanel").get_global_rect()
			var next: Rect2 = _porthole_rect(hud)
			# Neighbours are checked at the bump's peak, the screen edge at rest.
			var box: Rect2 = _score_box(hud, true)
			var rest: Rect2 = _score_box(hud, false)
			var where: String = "%s, score %s, best %s" % [tag, UiFormat.score(pair.x), UiFormat.score(pair.y)]
			assert_eq(hud.score_text(), UiFormat.score_compact(pair.x), "%s: the score text (short form, SOU-131)" % where)
			assert_true(not pause.intersects(best) and not best.intersects(next) and not pause.intersects(next), "%s: Pause, Best and Next are apart" % where)
			assert_true(not box.intersects(best), "%s: the score (%s) clears the Best pill (%s)" % [where, box, best])
			assert_true(not box.intersects(next), "%s: the score (%s) clears the Next porthole (%s)" % [where, box, next])
			assert_true(not box.intersects(pause), "%s: the score clears Pause" % where)
			assert_true(screen.encloses(rest), "%s: the score is on screen (%s)" % [where, rest])
			assert_true(box.position.x >= 0.0 and box.end.x <= screen.end.x, "%s: and stays inside the screen's width at the bump's peak" % where)
			for control: Rect2 in [pause, best, next]:
				assert_true(screen.encloses(control), "%s: the top bar is on screen (%s)" % [where, control])
	tree().root.size = original
	await _shut_down(main)
	return true


# --- Item 3: the Next porthole and touches -----------------------------------

func test_a_tap_on_the_next_porthole_never_drops_and_a_tap_just_below_it_does() -> bool:
	var main: Node = await _boot_game()
	var game: Node2D = _game(main)
	var hud: HudScreen = _ui(main).hud
	var viewport: Viewport = game.get_viewport()
	var original: Vector2i = tree().root.size
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		await _wait_until(func() -> bool: return game._held != null)
		var porthole: Rect2 = _hud_control(hud, "NextHolder").get_global_rect()
		var next_tag: Rect2 = _hud_control(hud, "NextTag").get_global_rect()
		var whole: Rect2 = porthole.merge(next_tag)
		var band_end: float = game.layout.playfield_top_y
		var drops: int = game.drops
		# The porthole and its tag own their touches, wherever the band ends.
		for point: Vector2 in [porthole.get_center(), Vector2(porthole.get_center().x, porthole.end.y - 4.0), next_tag.get_center()]:
			await _tap(viewport, point)
			assert_eq(game.drops, drops, "%s: a tap on the porthole at %s drops nothing" % [tag, point])
			assert_true(game._held != null, "%s: the piece still waits" % tag)
		assert_true(game.control_under(porthole.get_center()), "%s: the game sees the porthole as a control" % tag)
		# Just below the band and below the porthole, at the porthole's x: a drop.
		var below: Vector2 = Vector2(whole.get_center().x, maxf(band_end, whole.end.y) + 4.0)
		assert_true(not game.control_under(below), "%s: nothing of the HUD stops a touch at %s" % [tag, below])
		assert_true(game.in_play_area(below), "%s: %s is in the play area" % [tag, below])
		await _tap(viewport, below)
		assert_eq(game.drops, drops + 1, "%s: a tap just below the band under the porthole drops" % tag)
		# The porthole never reaches below the band where the screen leaves room for it.
		if band_end >= whole.end.y:
			var just_below_band: Vector2 = Vector2(whole.get_center().x, band_end + 1.0)
			assert_true(not game.control_under(just_below_band), "%s: the porthole stops nothing below the HUD band" % tag)
	tree().root.size = original
	await _shut_down(main)
	return true


# --- Item 6: the runner finds every test file ---------------------------------

func test_the_runner_finds_every_test_file_in_a_stable_order() -> bool:
	var runner: GDScript = load(RUNNER) as GDScript
	var found: Array[String] = runner.call("test_scripts")
	var expected: Array[String] = []
	for file_name: String in DirAccess.get_files_at("res://tests/"):
		if file_name.begins_with("test_") and file_name.ends_with(".gd") and file_name != "test_case.gd":
			expected.append("res://tests/" + file_name)
	expected.sort()
	assert_eq(found, expected, "every tests/test_*.gd but the base class, sorted")
	assert_true(found.has("res://tests/test_cleanup_m1.gd"), "this file is found without being listed")
	assert_true(not found.has("res://tests/test_case.gd"), "the TestCase base class is not run as a test file")
	var sorted: Array[String] = found.duplicate()
	sorted.sort()
	assert_eq(found, sorted, "the order is by file name")
	return true


# --- Item 5: art_src is not imported, its sources stay readable ----------------

func test_art_src_is_ignored_by_the_import_but_its_sources_stay_readable() -> bool:
	assert_true(FileAccess.file_exists("res://art_src/.gdignore"), "art_src/.gdignore exists")
	# tools/export_creatures.gd reads the SVG text, never an imported resource.
	var svgs: PackedStringArray = DirAccess.get_files_at("res://art_src/creatures/")
	assert_true(svgs.has("whale.svg"), "the export tool can list art_src/creatures/")
	assert_true(FileAccess.get_file_as_string("res://art_src/creatures/whale.svg").contains("<svg"), "and read a source")
	return true
