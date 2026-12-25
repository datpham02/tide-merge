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
## - `settings_confirm`: a debug build with the developer "Reset progress" confirm open,
##   scrolled to it (SOU-272: the release build has no confirm any more).
## Pause is drawn over the game's background (the frozen pool is not part of this tool);
## Settings over its own deep water. The rays stand still (Reduce Motion) so a frame is
## the same on every run.
## Levels and the start card (phase4-screens.md part 7, C32; SOU-249), into
## `art_src/review/SOU-249/`:
## - `levels_climb`: unlocked 8 (2-3 next and pulsing, 2-4 and 2-5 locked, tier 1 cleared
##   with mixed stars, tiers 3 to 8 locked), no Today card;
## - `levels_today`: unlocked 38 (tier 8 reached: 8-3 next), the Today card with Play;
## - `levels_today_cleared`: the same, today's daily cleared (Replay and "+40");
## - `levels_events`: the Events tab, E-01 to E-03 cleared, the list on E-04;
## - `levels_events_dot`: Climb with the "new" badge on the Events tab (never opened);
## - `levels_events_locked`: unlocked 15 after a tap on the locked Events tab (the lock and
##   "Clear 3-5 to open", the message toast held fully shown, SOU-274);
## - `card_1_1`: the start card of 1-1 (a Make goal, No rules, three earned stars);
## - `card_5_4`: 5-4 (C28 names it; its three chips fit one line) with its first-time line;
## - `card_8_5`: 8-5, the two-line chips case (five hazards, Bloom and Slack: seven chips),
##   its first-time line on one line at 604 and the 80 px sockets;
## - `card_e_01`: Event Map 1 (First clear +40).
## The cards are drawn over the map, as in the game. The node pulse is stopped on its rest
## size so a frame is the same on every run.
##
## Needs a renderer (not --headless). Run from the repository root, muted:
##   godot --path . --audio-driver Dummy --script res://tools/render_phase4.gd
## One group only (over, clear, fail, hud, pause, settings or levels):
##   godot --path . --audio-driver Dummy --script res://tools/render_phase4.gd -- --screen=over
##   godot --path . --audio-driver Dummy --script res://tools/render_phase4.gd -- --screen=hud
##   godot --path . --audio-driver Dummy --script res://tools/render_phase4.gd -- --screen=pause
##   godot --path . --audio-driver Dummy --script res://tools/render_phase4.gd -- --screen=settings
##   godot --path . --audio-driver Dummy --script res://tools/render_phase4.gd -- --screen=levels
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
	const LEVELS_OUT_DIR: String = "res://art_src/review/SOU-249/"
	const MAP_SCENE: String = "res://scenes/ui/levels/level_map.tscn"
	const CARD_SCENE: String = "res://scenes/ui/levels/level_start_card.tscn"
	const DAILY_SCRIPT: String = "res://scripts/common/daily.gd"
	const LEVELS_CASES: Array[String] = ["levels_climb", "levels_today", "levels_today_cleared", "levels_events", "levels_events_dot", "levels_events_locked", "card_1_1", "card_5_4", "card_8_5", "card_e_01"]
	const CARD_CASES: Array[String] = ["card_1_1", "card_5_4", "card_8_5", "card_e_01"]
	## The Today cases' date (any date: the day's level follows the rotation).
	const LEVELS_DAY: String = "2026-12-07"
	## The stars of the cleared levels (the masks cycle so the frames show every mix).
	const STAR_MASKS: Array[int] = [7, 3, 1, 5, 7, 3]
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
	var cases: Array[String] = OVER_CASES + CLEAR_CASES + FAIL_CASES + HUD_CASES + PAUSE_CASES + SETTINGS_CASES + LEVELS_CASES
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
			"levels":
				return LEVELS_CASES
		return OVER_CASES + CLEAR_CASES + FAIL_CASES + HUD_CASES + PAUSE_CASES + SETTINGS_CASES + LEVELS_CASES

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
		if LEVELS_CASES.has(case_name):
			return LEVELS_OUT_DIR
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
					elif LEVELS_CASES.has(case_name):
						await _render_levels(root, file_name, size, insets, case_name)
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
		screen.set("debug_build", _settings_debug(case_name))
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
			screen.reset_progress_button().pressed.emit()
		if case_name == "settings_debug_bottom":
			var scroll: ScrollContainer = screen.scroll()
			scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
		for _frame: int in range(SETTLE_FRAMES):
			await _tree.process_frame
		if case_name == "settings_confirm":
			(screen.scroll() as ScrollContainer).ensure_control_visible(screen.progress_confirm_button())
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

	## The Settings cases drawn as a debug build (the Developer section in the screen).
	static func _settings_debug(case_name: String) -> bool:
		return case_name == "settings_debug_bottom" or case_name == "settings_confirm"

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
		var debug: bool = _settings_debug(case_name)
		var dev: Node = screen.dev_section()
		if (dev.is_inside_tree()) != debug:
			_fail("%s: the Developer section %s" % [file_name, "is missing" if debug else "is in a release screen"])
		var scroll: ScrollContainer = screen.scroll()
		var bar: ScrollBar = scroll.get_v_scroll_bar()
		var room: float = bar.max_value - bar.page
		if not debug and case_name == "settings_release" and room > 0.5:
			_fail("%s: the release content scrolls (%.0f px)" % [file_name, room])
		if case_name == "settings_debug_bottom" and (room < 1.0 or float(scroll.scroll_vertical) < room - 1.0):
			_fail("%s: not scrolled to the bottom (%d of %.0f)" % [file_name, scroll.scroll_vertical, room])
		if case_name == "settings_confirm":
			if not screen.progress_confirm_visible():
				_fail("%s: the confirm is not open" % file_name)
			elif not scroll.get_global_rect().grow(0.5).encloses((screen.progress_confirm_button() as Control).get_global_rect()):
				_fail("%s: the confirm is not in view" % file_name)
		for toggle: Variant in [screen.sound_toggle(), screen.music_toggle(), screen.haptics_toggle(), screen.leaderboard_toggle()]:
			if toggle.label_width() > toggle.label_room() + 0.5:
				_fail("%s: \"%s\" (%.0f px) meets its switch (room %.0f px)" % [file_name, toggle.text, toggle.label_width(), toggle.label_room()])

	## A Levels frame (part 7): the map over its own deep water, the progress in memory; the
	## card cases open the start card over it.
	func _render_levels(root: Window, file_name: String, size: Vector2i, insets: Vector2, case_name: String) -> void:
		var viewport: SubViewport = _viewport(root, size)
		var balance: Balance = Balance.load_default()
		var book: LevelBook = LevelBook.load_default(balance)
		var store: MemoryStore = MemoryStore.new(balance, MEMORY_DIR + "progress_%s.cfg" % case_name)
		store.starter_granted = true
		_fill_levels_store(store, book, case_name)
		var daily: GDScript = load(DAILY_SCRIPT) as GDScript
		daily.set("date_override", LEVELS_DAY)
		var map: Variant = (load(MAP_SCENE) as PackedScene).instantiate()
		viewport.add_child(map)
		var card: Variant = null
		if CARD_CASES.has(case_name):
			card = (load(CARD_SCENE) as PackedScene).instantiate()
			viewport.add_child(card)
		await _tree.process_frame
		map.set_insets(insets.x, insets.y)
		map.setup(store, book)
		map.open_on(1 if case_name == "levels_events" else 0)
		map.set_reduce_motion(true)
		if case_name == "levels_events_locked":
			map.events_tab_button().pressed.emit()
			# The message (SOU-274) held fully shown where it starts, so every run draws it alike.
			map.lock_toast_tween().pause()
			map.lock_toast().modulate.a = 1.0
		if card != null:
			card.set_insets(insets.x, insets.y)
			card.setup(store, book, balance)
			match case_name:
				"card_1_1":
					card.show_level("1-1")
				"card_5_4":
					card.show_level("5-4")
				"card_8_5":
					card.show_level("8-5")
				"card_e_01":
					card.show_map("E-01")
		for _frame: int in range(SETTLE_FRAMES):
			await _tree.process_frame
		await _tree.create_timer(SETTLE_S).timeout
		# The next node's pulse rests at 1.0, so every run draws the same frame.
		for panel: Variant in map.panels():
			for node: Variant in panel.nodes():
				node.set("is_next", false)
				node.call("_update_pulse")
		await _tree.process_frame
		_check_levels(map, card, file_name, size, insets, case_name)
		await _capture(viewport, out_dir(case_name) + file_name, size)
		if card != null:
			card.close()
			viewport.remove_child(card)
			card.free()
		map.close()
		viewport.remove_child(map)
		map.free()
		root.remove_child(viewport)
		viewport.free()
		daily.set("date_override", "")
		await _tree.process_frame

	## The progress of each Levels case (in memory).
	func _fill_levels_store(store: ProgressStore, book: LevelBook, case_name: String) -> void:
		var unlocked: int = 8
		match case_name:
			"levels_today", "levels_today_cleared":
				unlocked = 38
			"levels_events", "levels_events_dot", "card_e_01":
				unlocked = 16
			"levels_events_locked":
				unlocked = 15
			"card_5_4":
				unlocked = 30
			"card_8_5":
				unlocked = 40
		store.unlocked = unlocked
		var ids: Array[String] = book.ids()
		for index: int in range(unlocked - 1):
			# 3-2 opens the daily: the Climb and card frames keep it closed (no Today card).
			if not case_name.begins_with("levels_today") and ids[index] == book.daily[0]:
				continue
			store.level_stars[ids[index]] = STAR_MASKS[index % STAR_MASKS.size()]
		if case_name == "card_5_4" or case_name == "card_8_5":
			store.rules_seen.clear()
		else:
			for rule: String in ProgressStore.RULES:
				store.rules_seen[rule] = true
		store.events_seen = case_name != "levels_events_dot"
		if case_name == "levels_events":
			for map_id: String in ["E-01", "E-02", "E-03"]:
				store.record_event_clear(map_id)
		if case_name == "levels_today_cleared":
			store.daily_last_cleared = LEVELS_DAY

	## The rectangles of 7.1 (and 7.4 for a card) and the Board's checks: the tab words navy,
	## labels inside their plates and never touching, the star captions apart, a number 16 px
	## from its icon.
	func _check_levels(map: Variant, card: Variant, file_name: String, size: Vector2i, insets: Vector2, case_name: String) -> void:
		if not map.is_open():
			_fail("%s: the map did not open" % file_name)
			return
		var cx: float = float(size.x) * 0.5
		var s_top: float = insets.x + 24.0
		var s_bot: float = float(size.y) - insets.y - 56.0
		var today: bool = case_name.begins_with("levels_today")
		if (map.today_card() != null and map.today_card().is_visible_in_tree()) != today:
			_fail("%s: the Today card %s" % [file_name, "is missing" if today else "shows"])
		var list_top: float = s_top + (318.0 if today else 144.0)
		var expected: Dictionary = {
			"header": Rect2(cx - 500.0, s_top, 1000.0, 120.0),
			"pill": Rect2(cx + 100.0, s_top + 12.0, 400.0, 96.0),
			"tabs": Rect2(cx - 476.0, s_bot - 296.0, 952.0, 136.0),
			"back": Rect2(cx - 476.0, s_bot - 136.0, 952.0, 136.0),
		}
		var actual: Dictionary = {
			"header": (map.header() as Control).get_global_rect(),
			"pill": (map.total_pill() as Control).get_global_rect(),
			"tabs": (map.tab_strip() as Control).get_global_rect(),
			"back": (map.back_button() as Control).get_global_rect(),
		}
		var list: Control = map.events_panel() if case_name == "levels_events" else map.scroll()
		expected["list"] = Rect2(cx - 476.0, list_top if case_name != "levels_events" else s_top + 144.0, 952.0, s_bot - 320.0 - (list_top if case_name != "levels_events" else s_top + 144.0))
		# SOU-274: the locked reason floats over the list as a message; the list keeps its size.
		actual["list"] = list.get_global_rect()
		for key: String in expected:
			if not _near(actual[key], expected[key]):
				_fail("%s: %s is %s, not %s" % [file_name, key, actual[key], expected[key]])
		for tab: Variant in [map.climb_tab_button(), map.events_tab_button()]:
			if tab.word_label().get_theme_color("font_color") != UiTokens.NAVY:
				_fail("%s: the %s tab's word is not navy" % [file_name, tab.text])
		var events_selected: bool = case_name == "levels_events"
		if map.events_tab_button().is_selected() != events_selected or map.climb_tab_button().is_selected() == events_selected:
			_fail("%s: the wrong tab is selected" % file_name)
		_inside(file_name, "the total", (map.star_total_label() as Control).get_global_rect(), (map.total_pill() as Control).get_global_rect())
		if case_name == "levels_events_dot" and not map.events_dot_visible():
			_fail("%s: no badge on the Events tab" % file_name)
		if case_name == "levels_events_locked" and (map.lock_line_text() != "Clear 3-5 to open" or not map.events_tab_button().is_locked()):
			_fail("%s: the locked tab's lock and reason do not show" % file_name)
		for panel: Variant in map.panels():
			var emblem: Rect2 = (panel.emblem() as Control).get_global_rect()
			if _text_rect(panel.name_label()).end.x > emblem.position.x - 16.0 + 0.5:
				_fail("%s: tier %d's name meets its emblem" % [file_name, panel.tier])
			_check_tier_ring(panel, file_name)
		if case_name == "levels_events":
			_check_events(map.events_panel(), file_name)
		if today:
			var card_today: Variant = map.today_card()
			var button: Rect2 = (card_today.play_button() as Control).get_global_rect()
			for line: Variant in card_today.lines():
				if (line as Control).get_global_rect().end.x > button.position.x - 16.0 + 0.5:
					_fail("%s: a Today line runs into its button" % file_name)
			if (case_name == "levels_today_cleared") != (card_today.play_button().text == "Replay"):
				_fail("%s: the Today button is not %s" % [file_name, "Replay" if case_name == "levels_today_cleared" else "Play"])
		if card != null:
			_check_card(card, file_name, size, insets, case_name)

	## Board (SOU-249 render): node 5's finale ring, with its dots and at the pulse's peak,
	## keeps 16 px from the star rows above it and (at rest) from its own row's sockets; no
	## path dot is drawn.
	func _check_tier_ring(panel: Variant, file_name: String) -> void:
		for node: Node in (panel as Node).find_children("*", "TextureRect", true, false):
			var art: Texture2D = (node as TextureRect).texture
			if art != null and art.resource_path.get_file().begins_with("map_dot"):
				_fail("%s: tier %d draws a path dot" % [file_name, panel.tier])
				break
		if panel.tier_locked or (panel.nodes() as Array).size() < 5:
			return
		var origin: Vector2 = (panel as Control).get_global_rect().position
		var peak: Rect2 = TierPanel.finale_ring_rect(UiTokens.LEVEL_PULSE_PEAK)
		var rest: Rect2 = TierPanel.finale_ring_rect()
		for number: int in [1, 2, 3]:
			var stars: Rect2 = (panel.stars_of(panel.nodes()[number - 1].level_id) as Control).get_global_rect()
			if origin.y + peak.position.y - stars.end.y < 16.0 - 0.5:
				_fail("%s: tier %d's ring is %.0f px from node %d's stars" % [file_name, panel.tier, origin.y + peak.position.y - stars.end.y, number])
		for number: int in [4, 5]:
			var own: Rect2 = (panel.stars_of(panel.nodes()[number - 1].level_id) as Control).get_global_rect()
			if own.position.y - (origin.y + rest.end.y) < 16.0 - 0.5:
				_fail("%s: tier %d's node %d stars are %.0f px under the ring" % [file_name, panel.tier, number, own.position.y - (origin.y + rest.end.y)])

	## Board (SOU-249 render): the coins' numbers at most 60 % of the face, one size; the three
	## bands centred in the list.
	func _check_events(panel: Variant, file_name: String) -> void:
		var bands: Array = panel.bands()
		var list: Rect2 = (panel as Control).get_global_rect()
		var top: float = (bands[0] as Control).get_global_rect().position.y
		var bottom: float = (bands[bands.size() - 1] as Control).get_global_rect().end.y
		if bottom - top < list.size.y and absf((top - list.position.y) - (list.end.y - bottom)) > 2.0:
			_fail("%s: the bands are not centred (%.0f above, %.0f below)" % [file_name, top - list.position.y, list.end.y - bottom])
		for index: int in 12:
			var node: Variant = panel.node_for("E-%02d" % (index + 1))
			var label: Label = node.number_label()
			if label.get_theme_font_size("font_size") != int(panel.number_font_size()):
				_fail("%s: %s's number has its own size" % [file_name, node.level_id])
			if _text_rect(label).size.x > UiTokens.LEVEL_NODE_FACE * 0.6 + 0.5:
				_fail("%s: %s's number is %.0f px on an %.0f face" % [file_name, node.level_id, _text_rect(label).size.x, UiTokens.LEVEL_NODE_FACE])

	## The start card (7.4, C28) and the Board's notes.
	func _check_card(card: Variant, file_name: String, size: Vector2i, insets: Vector2, case_name: String) -> void:
		if not card.is_open():
			_fail("%s: the card did not open" % file_name)
			return
		var cx: float = float(size.x) * 0.5
		var s_bot: float = float(size.y) - insets.y - 56.0
		var two_lines: bool = case_name == "card_8_5"
		# Board (SOU-249 render): the card fits its content (no explainer: its slot is out).
		var shift: float = 0.0 if card.explainer_text() != "" else (44.0 if two_lines else 112.0)
		if absf(float(card.fit_shift()) - shift) > 0.5:
			_fail("%s: the card is %.0f shorter, not %.0f" % [file_name, float(card.fit_shift()), shift])
		var p: float = s_bot - (1212.0 - shift)
		if bool(card.chips_two_lines()) != two_lines:
			_fail("%s: the chips take %s" % [file_name, "one line" if two_lines else "two lines"])
		var expected: Dictionary = {
			"panel": Rect2(cx - 476.0, p, 952.0, 1212.0 - shift),
			"banner": Rect2(cx - 360.0, p - 80.0, 720.0, 160.0),
			"tier": Rect2(cx - 428.0, p + 104.0, 856.0, 48.0),
			"goal": Rect2(cx - 428.0, p + 168.0, 400.0, 200.0),
			"drops": Rect2(cx + 28.0, p + 168.0, 400.0, 200.0),
			"start": Rect2(cx - 428.0, p + 792.0 - shift, 856.0, 220.0),
			"back": Rect2(cx - 428.0, p + 1028.0 - shift, 856.0, 136.0),
		}
		var actual: Dictionary = {
			"panel": (card.panel() as Control).get_global_rect(),
			"banner": (card.banner() as Control).get_global_rect(),
			"tier": (card.tier_label() as Control).get_global_rect(),
			"goal": (card.goal_tile() as Control).get_global_rect(),
			"drops": (card.drops_tile() as Control).get_global_rect(),
			"start": (card.start_button() as Control).get_global_rect(),
			"back": (card.back_button() as Control).get_global_rect(),
		}
		for key: String in expected:
			if not _near(actual[key], expected[key]):
				_fail("%s: %s is %s, not %s" % [file_name, key, actual[key], expected[key]])
		var chips: Rect2 = (card.rules_row() as Control).get_global_rect()
		var chips_end: float = p + (592.0 if two_lines else 480.0)
		if absf(chips.position.y - (p + 384.0)) > 2.0 or absf(chips.end.y - chips_end) > 2.0:
			_fail("%s: the chips are %s, not %.0f to %.0f" % [file_name, chips, p + 384.0, chips_end])
		for chip: Variant in card.chips():
			var rect: Rect2 = (chip as Control).get_global_rect()
			var words: Rect2 = _text_rect(chip.find_child("Words", true, false))
			if words.end.x > rect.end.x - 16.0 or words.position.x < rect.position.x + 16.0 or rect.end.y > chips.end.y + 0.5:
				_fail("%s: a chip's words leave its plate (%s in %s)" % [file_name, words, rect])
		if card.is_map():
			var row: Rect2 = ((card.first_clear_row() as Control).get_child(0) as Control).get_global_rect()
			if row.position.y < chips.end.y or row.end.y > actual["start"].position.y:
				_fail("%s: the First clear chip is not between the chips and Start" % file_name)
			else:
				# Midway between the block above it (the explainer's box, else the chips) and Start.
				var above: float = chips.end.y
				if card.explainer_text() != "":
					above = p + (644.0 if two_lines else 592.0)
				if absf((actual["start"].position.y - row.end.y) - (row.position.y - above)) > 16.0:
					_fail("%s: the First clear chip is not midway (%.0f above, %.0f below)" % [file_name, row.position.y - above, actual["start"].position.y - row.end.y])
		else:
			var stars: Variant = card.stars()
			var side: float = 80.0 if two_lines else 96.0
			var top: float = p + (652.0 if two_lines else 608.0) - shift
			if card.explainer_text() == "" and top - chips.end.y > 16.0 + 2.0:
				_fail("%s: %.0f px empty between the chips and the stars" % [file_name, top - chips.end.y])
			var last_end: float = -INF
			for slot: int in 3:
				var socket: Rect2 = (stars.slot_icon(slot) as Control).get_global_rect()
				if absf(socket.size.x - side) > 0.5 or absf(socket.position.y - top) > 2.0:
					_fail("%s: socket %d is %s, not %.0f at %.0f" % [file_name, slot, socket, side, top])
				var caption: Rect2 = _text_rect(stars.captions()[slot])
				# Board (SOU-249): the captions never touch (16 px at least between them).
				if caption.position.x < last_end + 16.0:
					_fail("%s: caption %d is %.0f px from the one before" % [file_name, slot, caption.position.x - last_end])
				last_end = caption.end.x
				if caption.end.y > actual["start"].position.y:
					_fail("%s: caption %d reaches Start" % [file_name, slot])
		for tile: String in ["goal", "drops"]:
			var group: Control = (card.goal_tile() if tile == "goal" else card.drops_tile()).get_node("Top") as Control
			if group.get_child_count() == 2:
				var icon: Rect2 = (group.get_child(0) as Control).get_global_rect()
				var number: Rect2 = _text_rect(group.get_child(1))
				if number.position.x - icon.end.x < 16.0 - 0.5:
					_fail("%s: the %s number is %.0f px from its icon" % [file_name, tile, number.position.x - icon.end.x])
			_inside(file_name, "the %s word" % tile, _text_rect((card.goal_tile() if tile == "goal" else card.drops_tile()).get_node("Word")), actual[tile])
		var explainer: Label = card.explainer_label()
		if explainer.visible:
			var box_top: float = p + (604.0 if two_lines else 496.0) - shift
			if explainer.get_global_rect().get_center().y < box_top or explainer.get_line_count() > (1 if two_lines else 2):
				_fail("%s: the explainer is out of its box" % file_name)

	## The ink of a label's text: its width centred in the label as it is aligned.
	func _text_rect(label: Variant) -> Rect2:
		var control: Label = label as Label
		var rect: Rect2 = control.get_global_rect()
		var font: Font = control.get_theme_font("font")
		var width: float = font.get_string_size(control.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, control.get_theme_font_size("font_size")).x
		width = minf(width, rect.size.x)
		var left: float = rect.position.x
		if control.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
			left += (rect.size.x - width) * 0.5
		elif control.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
			left += rect.size.x - width
		return Rect2(left, rect.position.y, width, rect.size.y)

	func _inside(file_name: String, what: String, inner: Rect2, outer: Rect2) -> void:
		if inner.position.x < outer.position.x - 0.5 or inner.end.x > outer.end.x + 0.5:
			_fail("%s: %s (%s) leaves its plate (%s)" % [file_name, what, inner, outer])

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
