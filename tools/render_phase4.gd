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
## The HUD and the power-up tray (phase4-screens.md part 4, C32; SOU-247), into
## `art_src/review/SOU-247/`:
## - `hud_endless`: Best 48 210, the score 12 840, a Clownfish in Next, the meter half full,
##   Pop x2, Shrink x1, Wave x3 owned;
## - `hud_toast`: the same with the Ocean Book toast of the Puffer (taken fully shown,
##   before it rises);
## - `hud_level`: 3-5 with a Score goal 410 / 460 on the goal pill, 12 drops, both event
##   chips (the Bloom telegraph and the Slack effect);
## - `hud_level_amber`: a Make goal (the Turtle, not made yet) with 4 drops left: the amber
##   drops part (Reduce Motion on, so the frame is still);
## - `hud_fan_armed`: the fan open with Pop armed (the gold ring, the 12 px lift, the
##   "Tap a piece" hint pill);
## - `hud_assist`: a level with the free assist Pop in the open fan and the meter full
##   (the gold halo, steady under Reduce Motion);
## - `hud_hint_level`: the "Tap again for wave" hint pill beside the goal pill (the narrow
##   slot, 248 wide).
## The HUD is drawn alone over the background: the pool, the waiting piece and its timer
## ring are game-layer draws and are not part of this tool.
## Pause and Settings (phase4-screens.md parts 5 and 6, C32; SOU-248), into
## `art_src/review/SOU-248/`:
## - `pause_endless`: Resume, Restart, Settings, Home;
## - `pause_level`: level mode (Levels last, no Home);
## - `pause_level_tilt`: level mode with Recalibrate tilt (the 944 panel);
## - `pause_over_hud`: `pause_endless` over the endless HUD, its tray greyed as in a
##   paused game;
## - `settings_release`: a release build (no Developer section), the Leaderboard switch,
##   both Privacy buttons; Sound on, Music off; the panel as tall as its sections, the
##   title, panel and Back centred as one group;
## - `settings_debug_bottom`: a debug build scrolled to the bottom of the Developer section;
## - `settings_confirm`: a release build with Reset best score's confirm open.
## Pause is drawn over the game's background (the frozen pool is not part of this tool);
## Settings over its own deep water. The rays stand still (Reduce Motion) so a frame is
## the same on every run.
##
## Needs a renderer (not --headless). Run from the repository root, muted:
##   godot --path . --audio-driver Dummy --script res://tools/render_phase4.gd
## One group only (over, clear, fail, hud, pause or settings):
##   godot --path . --audio-driver Dummy --script res://tools/render_phase4.gd -- --screen=over
##   godot --path . --audio-driver Dummy --script res://tools/render_phase4.gd -- --screen=hud
##   godot --path . --audio-driver Dummy --script res://tools/render_phase4.gd -- --screen=pause
##   godot --path . --audio-driver Dummy --script res://tools/render_phase4.gd -- --screen=settings
## Each frame is drawn in a SubViewport of exactly that size (1 px = 1 base px) over the
## game's sky and sea background (the frozen pool is not part of this tool).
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
	print("render_phase4: %d files written to %s, %d failures" % [renderer.written.size(), ", ".join(renderer.written_dirs()), renderer.failures])
	for path: String in renderer.written:
		print("  " + path)
	quit(1 if renderer.failures > 0 else 0)


class Renderer:
	extends RefCounted

	const OUT_DIR: String = "res://art_src/review/SOU-245/"
	const HUD_OUT_DIR: String = "res://art_src/review/SOU-247/"
	const MENU_OUT_DIR: String = "res://art_src/review/SOU-248/"
	const PAUSE_SCENE: String = "res://scenes/ui/pause/pause.tscn"
	const SETTINGS_SCENE: String = "res://scenes/ui/settings/settings.tscn"
	const PAUSE_CASES: Array[String] = ["pause_endless", "pause_level", "pause_level_tilt", "pause_over_hud"]
	const SETTINGS_CASES: Array[String] = ["settings_release", "settings_debug_bottom", "settings_confirm"]
	const PRIVACY_URL: String = "https://example.org/privacy"
	const MEMORY_DIR: String = "user://render_phase4_memory/"
	const HUD_SCENE: String = "res://scenes/ui/hud/hud.tscn"
	const HUD_CASES: Array[String] = ["hud_endless", "hud_toast", "hud_level", "hud_level_amber", "hud_fan_armed", "hud_assist", "hud_hint_level"]
	## The HUD cases in a level; the ones with Reduce Motion on (a still amber part, a
	## steady halo).
	const HUD_LEVEL_CASES: Array[String] = ["hud_level", "hud_level_amber", "hud_assist", "hud_hint_level"]
	const HUD_STILL_CASES: Array[String] = ["hud_level_amber", "hud_assist"]
	## The toast is taken fully shown, before it rises (0.15 s in, 0.35 s held).
	const TOAST_WAIT_S: float = 0.3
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
	var cases: Array[String] = OVER_CASES + CLEAR_CASES + FAIL_CASES + HUD_CASES + PAUSE_CASES + SETTINGS_CASES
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
			"hud":
				return HUD_CASES
			"pause":
				return PAUSE_CASES
			"settings":
				return SETTINGS_CASES
		return OVER_CASES + CLEAR_CASES + FAIL_CASES + HUD_CASES + PAUSE_CASES + SETTINGS_CASES

	## The folders the frames of this run went to, in order (the message names them; it
	## named SOU-245 for every run before, SOU-248 render review).
	func written_dirs() -> PackedStringArray:
		var dirs: PackedStringArray = PackedStringArray()
		for case_name: String in cases:
			if not dirs.has(out_dir(case_name)):
				dirs.append(out_dir(case_name))
		return dirs

	## The review folder of the case's Task: SOU-245 for the results, SOU-247 for the HUD,
	## SOU-248 for Pause and Settings.
	static func out_dir(case_name: String) -> String:
		if HUD_CASES.has(case_name):
			return HUD_OUT_DIR
		if PAUSE_CASES.has(case_name) or SETTINGS_CASES.has(case_name):
			return MENU_OUT_DIR
		return OUT_DIR

	func render_all(root: Window) -> void:
		_tree = root.get_tree()
		if capture:
			for case_name: String in cases:
				DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir(case_name)))
		for size: Vector2i in sizes:
			for insets: Vector2 in INSETS:
				for case_name: String in cases:
					var inset_tag: String = "insets" if insets.y > 0.0 else "noinsets"
					var file_name: String = "%s_%dx%d_%s.png" % [case_name, size.x, size.y, inset_tag]
					if HUD_CASES.has(case_name):
						await _render_hud(root, file_name, size, insets, case_name)
					elif PAUSE_CASES.has(case_name):
						await _render_pause(root, file_name, size, insets, case_name)
					elif SETTINGS_CASES.has(case_name):
						await _render_settings(root, file_name, size, insets, case_name)
					else:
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

	## A HUD frame: the HUD alone over the background, bound to its own power-ups (on a
	## store in memory) and, in a level, to a stand-in game that carries the two events.
	func _render_hud(root: Window, file_name: String, size: Vector2i, insets: Vector2, case_name: String) -> void:
		var viewport: SubViewport = _viewport(root, size)
		var balance: Balance = Balance.load_default()
		var store: MemoryStore = MemoryStore.new(balance, MEMORY_DIR + "progress_%s.cfg" % case_name)
		store.starter_granted = true
		store.power_ups[PowerUps.POP] = 2
		store.power_ups[PowerUps.SHRINK] = 1
		store.power_ups[PowerUps.WAVE] = 3
		var economy: Economy = Economy.new(store, balance)
		var machine: PowerUps = PowerUps.new(balance, economy, WaveMeter.new(balance))
		machine.set_enabled(true)
		# The HUD binds the shared power-ups when it is ready; the shared one would read
		# (and grant into) the player's own save, so this run's machine stands in for it.
		var shared_before: PowerUps = PowerUps._shared
		PowerUps._shared = machine
		var background: Node = (load(BACKGROUND_SCENE) as PackedScene).instantiate()
		viewport.add_child(background)
		var hud: Variant = (load(HUD_SCENE) as PackedScene).instantiate()
		viewport.add_child(hud)
		var game: RenderGame = RenderGame.new()
		root.add_child(game)
		await _tree.process_frame
		hud.set_insets(insets.x, insets.y)
		hud.bind_power_ups(machine)
		hud.set("reduce_motion", HUD_STILL_CASES.has(case_name))
		_show_hud(hud, game, machine, case_name)
		for _frame: int in range(SETTLE_FRAMES):
			await _tree.process_frame
		await _tree.create_timer(SETTLE_S).timeout
		if case_name == "hud_toast":
			if not hud.show_book_toast(5):
				_fail("%s: the Book toast did not show" % file_name)
			await _tree.create_timer(TOAST_WAIT_S).timeout
		await _tree.process_frame
		_check_hud(hud, game, file_name, case_name)
		await _capture(viewport, out_dir(case_name) + file_name, size)
		hud.clear_toast()
		hud.bind_game(null)
		viewport.remove_child(hud)
		hud.free()
		viewport.remove_child(background)
		background.free()
		root.remove_child(viewport)
		viewport.free()
		root.remove_child(game)
		game.free()
		PowerUps._shared = shared_before
		await _tree.process_frame

	## A Pause frame (part 5): the screen over the game's background; `pause_over_hud` also
	## has the endless HUD under the dim, its tray greyed as a paused game greys it (the game
	## turns its power-ups off while the tree is paused).
	func _render_pause(root: Window, file_name: String, size: Vector2i, insets: Vector2, case_name: String) -> void:
		var viewport: SubViewport = _viewport(root, size)
		var background: Node = (load(BACKGROUND_SCENE) as PackedScene).instantiate()
		viewport.add_child(background)
		var hud: Variant = null
		var machine: PowerUps = null
		var shared_before: PowerUps = PowerUps._shared
		if case_name == "pause_over_hud":
			var balance: Balance = Balance.load_default()
			var store: MemoryStore = MemoryStore.new(balance, MEMORY_DIR + "progress_%s.cfg" % case_name)
			store.starter_granted = true
			store.power_ups[PowerUps.POP] = 2
			store.power_ups[PowerUps.SHRINK] = 1
			store.power_ups[PowerUps.WAVE] = 3
			machine = PowerUps.new(balance, Economy.new(store, balance), WaveMeter.new(balance))
			machine.set_enabled(true)
			PowerUps._shared = machine
			hud = (load(HUD_SCENE) as PackedScene).instantiate()
			viewport.add_child(hud)
		var screen: Variant = (load(PAUSE_SCENE) as PackedScene).instantiate()
		viewport.add_child(screen)
		await _tree.process_frame
		if hud != null:
			hud.set_insets(insets.x, insets.y)
			hud.bind_power_ups(machine)
			hud.set("reduce_motion", true)
			_show_hud(hud, null, machine, "hud_endless")
			machine.set_enabled(false)
		screen.set_insets(insets.x, insets.y)
		screen.set_level_mode(not _pause_endless(case_name))
		screen.show_recalibrate(case_name == "pause_level_tilt")
		screen.open()
		for _frame: int in range(SETTLE_FRAMES):
			await _tree.process_frame
		await _tree.create_timer(SETTLE_S).timeout
		_check_pause(screen, file_name, size, insets, case_name)
		if hud != null and machine.is_slot_enabled(PowerUps.POP):
			_fail("%s: the tray under Pause is not greyed" % file_name)
		await _capture(viewport, out_dir(case_name) + file_name, size)
		screen.close()
		viewport.remove_child(screen)
		screen.free()
		if hud != null:
			viewport.remove_child(hud)
			hud.free()
		PowerUps._shared = shared_before
		viewport.remove_child(background)
		background.free()
		root.remove_child(viewport)
		viewport.free()
		await _tree.process_frame

	static func _pause_endless(case_name: String) -> bool:
		return case_name == "pause_endless" or case_name == "pause_over_hud"

	## The panel of part 5 at its rectangle; the last button is Home or Levels.
	func _check_pause(screen: Variant, file_name: String, size: Vector2i, insets: Vector2, case_name: String) -> void:
		if not screen.is_open():
			_fail("%s: Pause did not open" % file_name)
			return
		var tilt: bool = case_name == "pause_level_tilt"
		var height: float = 944.0 if tilt else 792.0
		var bottom: float = float(size.y) - insets.y - 56.0 - 96.0
		var expected: Rect2 = Rect2(float(size.x) * 0.5 - 476.0, bottom - height, 952.0, height)
		var panel: Rect2 = (screen.panel() as Control).get_global_rect()
		if not _near(panel, expected):
			_fail("%s: the panel is %s, not %s" % [file_name, panel, expected])
		var last: Control = screen.home_button() if _pause_endless(case_name) else screen.levels_button()
		if not last.visible or absf(last.get_global_rect().end.y - (bottom - 48.0)) > 2.0:
			_fail("%s: the last button does not end 48 above the panel's bottom" % file_name)
		var banner: Rect2 = (screen.banner() as Control).get_global_rect()
		if not Rect2(Vector2.ZERO, Vector2(size)).encloses(banner) or absf(banner.position.y - (expected.position.y - 80.0)) > 2.0:
			_fail("%s: the banner is not at p - 80 inside the screen" % file_name)

	## A Settings frame (part 6): the screen over its own deep water, the store and the
	## progress in memory, the debug ad and leaderboard stubs behind it.
	func _render_settings(root: Window, file_name: String, size: Vector2i, insets: Vector2, case_name: String) -> void:
		var viewport: SubViewport = _viewport(root, size)
		var balance: Balance = Balance.load_default()
		var store: MemoryStore = MemoryStore.new(balance, MEMORY_DIR + "progress_%s.cfg" % case_name)
		store.starter_granted = true
		var economy: Economy = Economy.new(store, balance)
		var ads: AdServiceDebugStub = AdServiceDebugStub.new()
		ads.privacy_required = true
		var board: LeaderboardServiceStub = LeaderboardServiceStub.new()
		var settings: SettingsStore = SettingsStore.load_from(MEMORY_DIR + "settings_%s.cfg" % case_name)
		settings.set_music(false)
		var screen: Variant = (load(SETTINGS_SCENE) as PackedScene).instantiate()
		screen.set("debug_build", case_name == "settings_debug_bottom")
		screen.set("ad_service_override", ads)
		screen.set("leaderboard_service_override", board)
		screen.set("privacy_url", PRIVACY_URL)
		screen.set_economy(economy)
		screen.setup(settings)
		viewport.add_child(screen)
		await _tree.process_frame
		screen.set_insets(insets.x, insets.y)
		screen.open()
		screen.set_reduce_motion(true)
		for _frame: int in range(SETTLE_FRAMES):
			await _tree.process_frame
		await _tree.create_timer(SETTLE_S).timeout
		if case_name == "settings_confirm":
			screen.reset_best_button().pressed.emit()
		if case_name == "settings_debug_bottom":
			var scroll: ScrollContainer = screen.scroll()
			scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
		for _frame: int in range(SETTLE_FRAMES):
			await _tree.process_frame
		_check_settings(screen, file_name, size, insets, case_name)
		await _capture(viewport, out_dir(case_name) + file_name, size)
		screen.close()
		viewport.remove_child(screen)
		screen.free()
		root.remove_child(viewport)
		viewport.free()
		await _tree.process_frame

	## The rectangles of 6.1, the Developer section only in the debug build, the release
	## content without a scroll, and every row label clear of its switch.
	func _check_settings(screen: Variant, file_name: String, size: Vector2i, insets: Vector2, case_name: String) -> void:
		if not screen.is_open():
			_fail("%s: Settings did not open" % file_name)
			return
		var cx: float = float(size.x) * 0.5
		var s_top: float = insets.x + 24.0
		var s_bot: float = float(size.y) - insets.y - 56.0
		# Debug: the full panel, Back on S_bot. Release: the panel fits the content (and its
		# 48 px insets) and the title, panel and Back are one group centred in S_top..S_bot.
		var full: float = s_bot - s_top - 304.0
		var fit: float = float(screen.fit_height())
		var height: float = full if fit < 0.0 else minf(ceilf(fit + 96.0), full)
		var top: float = s_top + roundf((full - height) * 0.5)
		var expected_panel: Rect2 = Rect2(cx - 476.0, top + 144.0, 952.0, height)
		var panel: Rect2 = (screen.panel() as Control).get_global_rect()
		if not _near(panel, expected_panel):
			_fail("%s: the panel is %s, not %s" % [file_name, panel, expected_panel])
		var back: Rect2 = (screen.back_button() as Control).get_global_rect()
		if not _near(back, Rect2(cx - 476.0, expected_panel.end.y + 24.0, 952.0, 136.0)):
			_fail("%s: Back is %s, not 24 under the panel" % [file_name, back])
		var ribbon: Rect2 = (screen.title_ribbon() as Control).get_global_rect()
		if ribbon.position.y < top - 0.5 or ribbon.end.y > top + 120.5:
			_fail("%s: the ribbon %s is not in its box at y %.0f" % [file_name, ribbon, top])
		if absf((top - s_top) - (s_bot - back.end.y)) > 2.0:
			_fail("%s: the group is not centred (%.0f above, %.0f below)" % [file_name, top - s_top, s_bot - back.end.y])
		var debug: bool = case_name == "settings_debug_bottom"
		var dev: Node = screen.dev_section()
		if (dev.is_inside_tree()) != debug:
			_fail("%s: the Developer section %s" % [file_name, "is missing" if debug else "is in a release screen"])
		var scroll: ScrollContainer = screen.scroll()
		var bar: ScrollBar = scroll.get_v_scroll_bar()
		var room: float = bar.max_value - bar.page
		if not debug and case_name == "settings_release" and room > 0.5:
			_fail("%s: the release content scrolls (%.0f px)" % [file_name, room])
		if debug and (room < 1.0 or float(scroll.scroll_vertical) < room - 1.0):
			_fail("%s: not scrolled to the bottom (%d of %.0f)" % [file_name, scroll.scroll_vertical, room])
		if case_name == "settings_confirm" and not screen.confirm_visible():
			_fail("%s: the confirm is not open" % file_name)
		for toggle: Variant in [screen.sound_toggle(), screen.music_toggle(), screen.haptics_toggle(), screen.leaderboard_toggle()]:
			if toggle.label_width() > toggle.label_room() + 0.5:
				_fail("%s: \"%s\" (%.0f px) meets its switch (room %.0f px)" % [file_name, toggle.text, toggle.label_width(), toggle.label_room()])

	func _near(actual: Rect2, expected: Rect2) -> bool:
		return actual.position.distance_to(expected.position) <= 2.0 and absf(actual.size.x - expected.size.x) <= 2.0 and absf(actual.size.y - expected.size.y) <= 2.0

	## Fills the HUD for its case (dynamically: the HUD is a screen class).
	func _show_hud(hud: Variant, game: RenderGame, machine: PowerUps, case_name: String) -> void:
		hud.on_next_changed(4)
		hud.on_wave_changed(20, 40, false)
		if not HUD_LEVEL_CASES.has(case_name):
			hud.on_score_changed(12840, 48210)
			if case_name == "hud_fan_armed":
				hud.open_fan()
				machine.tap_slot(PowerUps.POP)
			return
		game.level_mode = true
		hud.bind_game(game)
		hud.on_level_started("3-5")
		hud.on_score_changed(410, 0)
		match case_name:
			"hud_level":
				hud.on_level_goal_progress("score", 410, 460)
				hud.on_level_drops_changed(12, false)
				game.bloom.phase_warning = true
				game.bloom.warning_left = 1.0
				game.slack.phase_active = true
				game.slack.effect_left = 6.5
			"hud_level_amber":
				hud.on_level_goal_progress("make", 0, 9)
				hud.on_level_drops_changed(4, true)
			"hud_assist":
				hud.on_level_goal_progress("survive", 18, 60)
				hud.on_level_drops_changed(42, false)
				hud.on_wave_changed(40, 40, true)
				hud.on_level_assist_changed(true)
				hud.open_fan()
			"hud_hint_level":
				hud.on_level_goal_progress("score", 410, 460)
				hud.on_level_drops_changed(12, false)
				hud.call("_show_hint", "Tap again for wave")

	## The HUD case is on screen as it should be.
	func _check_hud(hud: Variant, game: RenderGame, file_name: String, case_name: String) -> void:
		var level: bool = HUD_LEVEL_CASES.has(case_name)
		if hud.goal_pill_visible() != level or hud.best_pill_visible() == level:
			_fail("%s: the %s pill is not the one shown" % [file_name, "goal" if level else "Best"])
		if hud.next_size() != 4:
			_fail("%s: Next does not show the Clownfish" % file_name)
		if hud.hint_visible() and hud.hint_text_width() > hud.hint_text_room() + 0.5:
			_fail("%s: the hint text (%.0f px) is wider than its room (%.0f px)" % [file_name, hud.hint_text_width(), hud.hint_text_room()])
		match case_name:
			"hud_toast":
				if not hud.toast_showing():
					_fail("%s: no Book toast" % file_name)
			"hud_level":
				if not hud.bloom_chip().visible or not hud.slack_chip().visible:
					_fail("%s: the two event chips do not show" % file_name)
			"hud_level_amber":
				if not hud.drops_amber() or hud.drops_plate() == null:
					_fail("%s: the drops part is not on its amber plate" % file_name)
			"hud_fan_armed":
				if not hud.fan_open() or not hud.slot(PowerUps.POP).is_armed() or not hud.hint_visible():
					_fail("%s: the fan is not open with Pop armed and the hint pill" % file_name)
			"hud_assist":
				if not hud.fan_open() or not hud.assist_slot_visible() or not hud.power_button().is_glowing():
					_fail("%s: the fan is not open with the assist slot and the full meter" % file_name)
			"hud_hint_level":
				if not hud.hint_visible() or hud.hint_text() != "Tap again for wave":
					_fail("%s: the wave hint does not show" % file_name)
		if game.level_mode != level:
			_fail("%s: the stand-in game is in the wrong mode" % file_name)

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


## Stands for the game behind the HUD in a level: the signals the HUD binds to, the
## mode, and the two boon events the chips follow (m5 8.1).
class RenderGame:
	extends Node

	signal level_started(level_id: String)
	signal level_drops_changed(drops_left: int, warning: bool)
	signal level_end_window_changed(seconds_left: float, total: float)
	signal level_goal_progress(goal_type: String, value: int, target: int)
	signal level_won(level_id: String, stars: int, new_stars: int, coins: int)
	signal level_failed(level_id: String, reason: String)
	signal gift_in_next(special: int)
	signal level_assist_changed(available: bool)
	signal assist_armed_changed(armed: bool)

	var level_mode: bool = false
	var bloom: RenderEvent = RenderEvent.new()
	var slack: RenderEvent = RenderEvent.new()
	var textures: Variant = null

	func in_level_mode() -> bool:
		return level_mode

	func tap_assist_slot() -> void:
		pass


## A boon event's state as the HUD reads it (`BloomEvent` / `SlackEvent`).
class RenderEvent:
	extends RefCounted

	var enabled: bool = true
	var phase_warning: bool = false
	var phase_active: bool = false
	var warning_left: float = 0.0
	var effect_left: float = 0.0
	var warn_s: float = 2.0
	var duration_s: float = 10.0
	var end_warn_s: float = 1.0

	func is_warning() -> bool:
		return phase_warning

	func is_active() -> bool:
		return phase_active
