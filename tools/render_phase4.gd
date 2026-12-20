extends SceneTree
## Renders the Phase 4 pilot screens (docs/design/phase4-revamp/phase4-screens.md C32;
## SOU-245) at the four sizes (1080 x 1920, 1080 x 2400, 1080 x 2640, 1440 x 1920), each
## without and with insets (T 120 / B 60), into `art_src/review/SOU-245/`:
##
## Game Over:
## - `over_new_best_revive`: 48 210, a new best, the shark, +64 coins, 7 Book entries and
##   the Revive row in its arm delay (dimmed; the debug ad stub has an ad);
## - `over_revive_armed`: the same, after the row armed (full colour);
## - `over_plain`: 1 284 under a best of 2 450, no Revive, no Book row;
## - `over_nine_digits`: a 9-digit new best (987 654 321; the number shrinks to stay 16 px
##   clear of its stars);
## - `over_book_seven`: 7 Book entries (5 pictures and "+2"), no Revive.
## Level clear:
## - `clear_three_stars`: 3-5 with three new stars, Tier clear +40 with its Trophy and a
##   Book entry (the frame is taken after the stars landed and the coins counted);
## - `clear_replay`: a replay of 3-5 (the stars as saved, a grey "+0");
## - `clear_climb`: 8-5, Climb complete (no Next level);
## - `clear_event`: an Event Map's first clear (no stars, no Next level).
## Not this time:
## - `fail_pile_ad` / `fail_pile_no_ad`: the pile, with and without "Watch: Revive";
## - `fail_drops_ad` / `fail_drops_no_ad`: out of drops, with and without "Watch: +5 drops";
## - `fail_drops_ad_armed`: "Watch: +5 drops" after it armed (full colour).
## The `_ad` frames show the row in its arm delay (dimmed 0.45), the `_armed` ones live.
## Every other frame is taken once nothing moves: the score counted, the stars landed, the
## coins counted and no sparkle left (`_wait_still`).
##
## Needs a renderer (not --headless). Run from the repository root, muted:
##   godot --path . --audio-driver Dummy --script res://tools/render_phase4.gd
## One group only (over, clear or fail):
##   godot --path . --audio-driver Dummy --script res://tools/render_phase4.gd -- --screen=over
## Each frame is drawn in a SubViewport of exactly that size (1 px = 1 base px) over the
## game's sky and sea background (the frozen pool and the HUD are not part of this tool).
## Every save lives in memory only: the progress store is a subclass whose `save()` writes
## nothing, at a path in `user://render_phase4_memory/`, a folder the tool never creates.
## Exit code 1 on any failure.
##
## The screens and the Revive autoload stay untyped (Variant) here: a `--script` main
## script is compiled before the autoloads exist, and naming those classes as types pulls
## in scripts that use autoloads, which then fail to compile. Their methods are called
## dynamically. The work is done by `Renderer` so a test can drive it without a window
## (`capture = false`).


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var renderer: Renderer = Renderer.new()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--screen="):
			renderer.cases = Renderer.cases_of(arg.trim_prefix("--screen="))
	await renderer.render_all(root)
	print("render_phase4: %d files written to %s, %d failures" % [renderer.written.size(), Renderer.OUT_DIR, renderer.failures])
	for path: String in renderer.written:
		print("  " + path)
	quit(1 if renderer.failures > 0 else 0)


class Renderer:
	extends RefCounted

	const OUT_DIR: String = "res://art_src/review/SOU-245/"
	const MEMORY_DIR: String = "user://render_phase4_memory/"
	const OVER_SCENE: String = "res://scenes/ui/game_over/game_over.tscn"
	const WIN_SCENE: String = "res://scenes/ui/level_result/level_win.tscn"
	const FAIL_SCENE: String = "res://scenes/ui/level_result/level_fail.tscn"
	const BACKGROUND_SCENE: String = "res://scenes/ui/background/background.tscn"
	const REVIVE_SCRIPT: String = "res://scripts/game/revive.gd"
	const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]
	const INSETS: Array[Vector2] = [Vector2.ZERO, Vector2(120.0, 60.0)]
	const OVER_CASES: Array[String] = ["over_new_best_revive", "over_revive_armed", "over_plain", "over_nine_digits", "over_book_seven"]
	const CLEAR_CASES: Array[String] = ["clear_three_stars", "clear_replay", "clear_climb", "clear_event"]
	const FAIL_CASES: Array[String] = ["fail_pile_ad", "fail_pile_no_ad", "fail_drops_ad", "fail_drops_ad_armed", "fail_drops_no_ad"]
	## The cases that offer an ad (the debug stub has one loaded).
	const AD_CASES: Array[String] = ["over_new_best_revive", "over_revive_armed", "fail_pile_ad", "fail_drops_ad", "fail_drops_ad_armed"]
	## The ad row in its arm delay (dimmed 0.45, m4 6.3): taken right after the pop, before
	## the row arms 0.8 s later. Game Over's runs under Reduce Motion here, so its score is
	## at its end and no sparkle is in the air that early.
	const DIM_CASES: Array[String] = ["over_new_best_revive", "fail_pile_ad", "fail_drops_ad"]
	## The ad row armed, at full colour (Board, SOU-245 render review): one per button.
	const ARMED_CASES: Array[String] = ["over_revive_armed", "fail_drops_ad_armed"]
	const AD_DAY: String = "2026-12-07"
	## Frames, then seconds, for the pop to end and the layout to settle.
	const SETTLE_FRAMES: int = 6
	const SETTLE_S: float = 0.45
	## The pop (0.24 s) and a little more: the dim frames are taken then.
	const POP_WAIT_S: float = 0.3
	## The longest wait for a motion to end: the score's count-up and bump, the stars and
	## the coins, the sparkles, the ad row arming and brightening.
	const MOTION_WAIT_S: float = 4.0

	## False: everything but the picture (tests run it headless).
	var capture: bool = true
	var sizes: Array[Vector2i] = SIZES
	var cases: Array[String] = OVER_CASES + CLEAR_CASES + FAIL_CASES
	var written: Array[String] = []
	var failures: int = 0
	var _tree: SceneTree = null

	static func cases_of(screen_name: String) -> Array[String]:
		match screen_name:
			"over":
				return OVER_CASES
			"clear":
				return CLEAR_CASES
			"fail":
				return FAIL_CASES
		return OVER_CASES + CLEAR_CASES + FAIL_CASES

	func render_all(root: Window) -> void:
		_tree = root.get_tree()
		if capture:
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
		for size: Vector2i in sizes:
			for insets: Vector2 in INSETS:
				for case_name: String in cases:
					var inset_tag: String = "insets" if insets.y > 0.0 else "noinsets"
					var file_name: String = "%s_%dx%d_%s.png" % [case_name, size.x, size.y, inset_tag]
					await _render(root, file_name, size, insets, case_name)

	func _render(root: Window, file_name: String, size: Vector2i, insets: Vector2, case_name: String) -> void:
		var viewport: SubViewport = _viewport(root, size)
		var balance: Balance = Balance.load_default()
		var store: MemoryStore = MemoryStore.new(balance, MEMORY_DIR + "progress_%s.cfg" % case_name)
		store.starter_granted = true
		store.coins = 2450
		var economy: Economy = Economy.new(store, balance)
		var stub: AdServiceDebugStub = AdServiceDebugStub.new()
		stub.set_mode(AdServiceDebugStub.Mode.AVAILABLE if AD_CASES.has(case_name) else AdServiceDebugStub.Mode.UNAVAILABLE)
		AdService.set_shared(stub)
		var offers: AdOffers = AdOffers.new(stub, economy, balance)
		offers.today_override = AD_DAY
		AdOffers.set_shared(offers)
		# `Revive.host` is a static of the game's Revive script, set through the script
		# resource so this tool never names the class (see the header).
		var revive: GDScript = load(REVIVE_SCRIPT) as GDScript
		var host: RenderHost = RenderHost.new()
		root.add_child(host)
		revive.set("host", host)
		var background: Node = (load(BACKGROUND_SCENE) as PackedScene).instantiate()
		viewport.add_child(background)
		var scene_path: String = OVER_SCENE
		if CLEAR_CASES.has(case_name):
			scene_path = WIN_SCENE
		elif FAIL_CASES.has(case_name):
			scene_path = FAIL_SCENE
		var screen: Variant = (load(scene_path) as PackedScene).instantiate()
		viewport.add_child(screen)
		await _tree.process_frame
		screen.set_insets(insets.x, insets.y)
		if OVER_CASES.has(case_name) or CLEAR_CASES.has(case_name):
			screen.set("follow_system_motion", false)
			screen.set("reduce_motion", DIM_CASES.has(case_name))
		_show(screen, case_name)
		for _frame: int in range(SETTLE_FRAMES):
			await _tree.process_frame
		if DIM_CASES.has(case_name):
			await _tree.create_timer(POP_WAIT_S).timeout
		else:
			await _tree.create_timer(SETTLE_S).timeout
			await _wait_still(screen, case_name)
		_check(screen, file_name, case_name)
		await _capture(viewport, OUT_DIR + file_name, size)
		screen.close()
		viewport.remove_child(screen)
		screen.free()
		viewport.remove_child(background)
		background.free()
		root.remove_child(viewport)
		viewport.free()
		revive.set("host", null)
		root.remove_child(host)
		host.free()
		AdService.set_shared(null)
		AdOffers.set_shared(null)
		await _tree.process_frame

	## Fills the screen for its case (dynamically: Game Over, Level clear, Not this time).
	func _show(screen: Variant, case_name: String) -> void:
		match case_name:
			"over_new_best_revive", "over_revive_armed":
				screen.show_result(48210, 48210, 9, true)
				screen.show_coins(64, 2450, false)
				screen.show_book_unlocks([1, 2, 3, 4, 5, 6, 7] as Array[int], 140)
			"over_plain":
				screen.show_result(1284, 2450, 6, false)
				screen.show_coins(26, 2450, false)
			"over_nine_digits":
				screen.show_result(987654321, 987654321, 11, true)
				screen.show_coins(500, 2450, false)
			"over_book_seven":
				screen.show_result(12840, 48210, 8, false)
				screen.show_coins(48, 2450, false)
				screen.show_book_unlocks([3, 4, 5, 6, 7, 8, 9] as Array[int], 140)
			"clear_three_stars":
				screen.show_win("3-5", 7, 7, 85, 40, 7, 2495)
				screen.show_book_unlocks([4] as Array[int], 20)
			"clear_replay":
				screen.show_win("3-5", 1, 0, 0, 0, 3, 2495)
			"clear_climb":
				screen.show_win("8-5", 3, 3, 45, 0, 3, 2495)
			"clear_event":
				screen.show_event_win("E-01", 40, 2490)
			"fail_pile_ad", "fail_pile_no_ad":
				screen.show_fail("pile", "score", 410, 460)
			"fail_drops_ad", "fail_drops_ad_armed", "fail_drops_no_ad":
				screen.show_fail("out_of_drops", "survive", 41, 60)

	## Waits (at most MOTION_WAIT_S) until nothing moves: the score counted and bumped,
	## the stars landed and the coins counted, no sparkle left, and on an armed case the
	## ad row armed and fully bright.
	func _wait_still(screen: Variant, case_name: String) -> void:
		var started: int = Time.get_ticks_msec()
		while not _is_still(screen, case_name) and Time.get_ticks_msec() - started < int(MOTION_WAIT_S * 1000.0):
			await _tree.process_frame
		# One more frame so the last change is drawn.
		await _tree.process_frame

	func _is_still(screen: Variant, case_name: String) -> bool:
		if _sparkles(screen) > 0:
			return false
		if OVER_CASES.has(case_name):
			var score: Variant = screen.score_label()
			if score.text != screen.score_text() or not score.scale.is_equal_approx(Vector2.ONE):
				return false
		if CLEAR_CASES.has(case_name) and screen.is_animating():
			return false
		if ARMED_CASES.has(case_name):
			var row: Variant = _ad_row(screen, case_name)
			if not row.is_tappable() or row.modulate.a < 0.999:
				return false
		return true

	## The live sparkles under `screen` (UiMotion's bursts carry the meta "sparkle_burst").
	func _sparkles(screen: Node) -> int:
		var count: int = 0
		for node: Node in screen.find_children("*", "Control", true, false):
			if node.has_meta("sparkle_burst") and not node.is_queued_for_deletion():
				count += node.get_child_count()
		return count

	func _ad_row(screen: Variant, case_name: String) -> Variant:
		return screen.revive_button() if OVER_CASES.has(case_name) else screen.ad_button()

	## The case is on screen as it should be.
	func _check(screen: Variant, file_name: String, case_name: String) -> void:
		if not screen.is_open():
			_fail("%s: the screen did not open" % file_name)
			return
		if OVER_CASES.has(case_name):
			if screen.score_label().text != screen.score_text():
				_fail("%s: the score is still counting (%s of %s)" % [file_name, screen.score_label().text, screen.score_text()])
			if screen.new_best_visible() and screen.best_text() != "Best " + screen.score_text():
				_fail("%s: New best shows with a Best (%s) that is not the score" % [file_name, screen.best_text()])
		if _sparkles(screen) > 0 and not DIM_CASES.has(case_name):
			_fail("%s: sparkles are still in the air" % file_name)
		if DIM_CASES.has(case_name):
			var dim_row: Variant = _ad_row(screen, case_name)
			if not dim_row.is_drawn() or dim_row.is_armed() or dim_row.modulate.a > 0.6:
				_fail("%s: the ad row is not in its dimmed arm delay" % file_name)
		if ARMED_CASES.has(case_name):
			var armed_row: Variant = _ad_row(screen, case_name)
			if not armed_row.is_tappable() or armed_row.modulate.a < 0.999:
				_fail("%s: the ad row is not armed at full colour (alpha %.2f)" % [file_name, armed_row.modulate.a])
		match case_name:
			"over_new_best_revive", "over_revive_armed":
				if not screen.new_best_visible() or not screen.revive_button().is_drawn() or screen.book_picture_count() != 5:
					_fail("%s: not a new best with the Revive row and five Book pictures" % file_name)
			"over_plain":
				if screen.new_best_visible() or screen.revive_button().visible or screen.book_row_visible():
					_fail("%s: the plain Game Over shows a pill, a Revive row or a Book row" % file_name)
			"over_nine_digits":
				if screen.score_label().get_theme_font_size("font_size") < 58:
					_fail("%s: the 9-digit score is under 58 px" % file_name)
			"over_book_seven":
				if screen.book_more_text() != "+2":
					_fail("%s: the Book row does not end in +2" % file_name)
			"clear_three_stars":
				if screen.stars_shown() != 7 or not screen.tier_row_visible() or screen.is_animating():
					_fail("%s: the three stars, the tier line or the count-up did not end" % file_name)
			"clear_replay":
				if not screen.coin_is_grey():
					_fail("%s: the replay's +0 is not grey" % file_name)
			"clear_climb":
				if screen.next_button().visible or screen.ribbon_text() != "Climb complete":
					_fail("%s: not Climb complete without Next" % file_name)
			"clear_event":
				if screen.stars_row_visible() or screen.ribbon_text() != "Event clear":
					_fail("%s: not Event clear without stars" % file_name)
			"fail_pile_ad", "fail_drops_ad", "fail_drops_ad_armed":
				if not screen.ad_button().is_drawn():
					_fail("%s: the ad row is not drawn" % file_name)
			"fail_pile_no_ad", "fail_drops_no_ad":
				if screen.ad_button().visible:
					_fail("%s: an ad row is drawn without an ad" % file_name)

	func _viewport(root: Window, size: Vector2i) -> SubViewport:
		var viewport: SubViewport = SubViewport.new()
		viewport.size = size
		viewport.disable_3d = true
		viewport.transparent_bg = false
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(viewport)
		return viewport

	## Reads the viewport's picture and writes it to `path` (only with `capture`).
	func _capture(viewport: SubViewport, path: String, size: Vector2i) -> void:
		await _tree.process_frame
		if not capture:
			written.append(path)
			return
		await RenderingServer.frame_post_draw
		var image: Image = viewport.get_texture().get_image()
		if image == null or image.is_empty() or image.get_size() != size:
			_fail("%s: no image of %s" % [path.get_file(), size])
			return
		var error: Error = image.save_png(ProjectSettings.globalize_path(path))
		if error != OK:
			_fail("%s: save failed (%s)" % [path.get_file(), error_string(error)])
		else:
			written.append(path)

	func _fail(message: String) -> void:
		failures += 1
		push_error("render_phase4: " + message)


## Stands for the game behind an end screen (`Revive.host`): an ad may be offered.
class RenderHost:
	extends Node

	func ad_context(_placement: String) -> Dictionary:
		return {AdOffers.CONTEXT_ELIGIBLE: true, AdOffers.CONTEXT_USED: 0}

	func note_ad_offer(_placement: String) -> void:
		pass

	func note_ad_tap(_placement: String) -> void:
		pass

	func end_offer_settled(_drawn: bool) -> void:
		pass

	func grant_ad_reward(_placement: String) -> bool:
		return false


## A progress store that keeps everything in memory: `save()` writes nothing.
class MemoryStore:
	extends ProgressStore

	func save() -> Error:
		return OK
