extends SceneTree
## Renders the Phase 3 screens (docs/design/phase3-revamp/phase3-design.md R32) at the
## four sizes (1080 x 1920, 1080 x 2400, 1080 x 2640, 1440 x 1920), each without and with
## insets (T 120 / B 60).
##
## Shop (SOU-236) into `art_src/review/SOU-236/`:
## - `shop_open`: 500 coins, one of each (three gold Buy buttons), no chest strip;
## - `shop_strip`: the daily chest strip drawn (the debug ad stub has an ad); the strip is
##   the Watch button (SOU-244), armed (after the arm delay and the shine);
## - `shop_strip_unarmed`: the same within the arm delay (the strip at 0.6 alpha);
## - `shop_strip_pressed`: the same armed and held (0.95, the darker pressed plate);
##   the three strip cases go to `art_src/review/SOU-244/` (the Board's strip feedback);
## - `shop_short_full`: 59 coins, Pop 3 / 3 (Full), Shrink 60 (Can't afford), Wave 45 (Buy);
## - `shop_empty`: 0 coins and none owned (three Can't afford, every pip off).
##
## Skins (SOU-235) into `art_src/review/SOU-235/`:
## - `creatures`, `pools`, `effects`: each tab with Classic selected (and equipped);
## - `buy`: Candy Shore selected with coins for it (the gold Buy);
## - `cant_afford`: Candy Shore selected with 799 coins (the hatched card and button);
## - `owned`: every skin owned, Neon Reef selected (Owned card, gold Equip);
## - `locked`: the earned Pearl Shimmer selected while locked (silhouette, lock, chip);
## - `new`: the earned skins just unlocked, the Effects tab (the NEW ribbons).
##
## Ranking (SOU-237) into `art_src/review/SOU-237/`, on the debug leaderboard stub:
## - `rank_list`: Best score, All time, the player at rank 6 (the podium and 17 rows);
## - `rank_player2`: the player at rank 2 (the player's mark on the podium);
## - `rank_two_rows`: a two-row answer (no podium, medals in the rows);
## - `rank_stars`: Total stars (no chips, the star icons);
## - `rank_signed_out`, `rank_empty`, `rank_offline`, `rank_error`: the states and their scene;
## - `rank_loading`: the skeleton (a slow answer).
##
## Needs a renderer (not --headless). Run from the repository root, muted:
##   godot --path . --audio-driver Dummy --script res://tools/render_phase3.gd
## One screen only (skins, shop or ranking):
##   godot --path . --audio-driver Dummy --script res://tools/render_phase3.gd -- --screen=ranking
## Each frame is drawn in a SubViewport of exactly that size (1 px = 1 base px). Every
## save lives in memory only: the stores are a subclass whose `save()` writes nothing,
## and the settings point into `user://render_phase3_memory/`, a folder the tool never
## creates. Exit code 1 on any failure.
##
## UiRoot and the screens stay untyped (Variant) here: a `--script` main script is
## compiled before the autoloads exist, and naming those classes as types pulls in
## scripts that use autoloads, which then fail to compile. Their methods are called
## dynamically. The work is done by `Renderer` so a test can drive it without a window
## (`capture = false`).


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var renderer: Renderer = Renderer.new()
	# `-- --screen=ranking` (or skins, shop) renders one screen's cases only.
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--screen="):
			renderer.cases = Renderer.cases_of(arg.trim_prefix("--screen="))
	await renderer.render_all(root)
	print("render_phase3: %d files written to %s, %s and %s, %d failures" % [renderer.written.size(), Renderer.SKINS_DIR, Renderer.SHOP_DIR, Renderer.RANKING_DIR, renderer.failures])
	for path: String in renderer.written:
		print("  " + path)
	quit(1 if renderer.failures > 0 else 0)


class Renderer:
	extends RefCounted

	const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
	const SKINS_DIR: String = "res://art_src/review/SOU-235/"
	const SHOP_DIR: String = "res://art_src/review/SOU-236/"
	const MEMORY_DIR: String = "user://render_phase3_memory/"
	const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]
	const INSETS: Array[Vector2] = [Vector2.ZERO, Vector2(120.0, 60.0)]
	const SKINS_CASES: Array[String] = ["creatures", "pools", "effects", "buy", "cant_afford", "owned", "locked", "new"]
	const SHOP_CASES: Array[String] = ["shop_open", "shop_strip", "shop_strip_unarmed", "shop_strip_pressed", "shop_short_full", "shop_empty"]
	## The strip cases (SOU-238, SOU-244): armed, within the arm delay, armed and held.
	const STRIP_CASES: Array[String] = ["shop_strip", "shop_strip_unarmed", "shop_strip_pressed"]
	const STRIP_DIR: String = "res://art_src/review/SOU-244/"
	const PRESS_SCALE: float = 0.95
	## The press tween is 0.06 s; the held frame is taken after this.
	const STRIP_PRESS_S: float = 0.15
	## The arm delay ends POP_TIME + ad_button_arm_delay_s (about 1.04 s) after the Shop
	## opened; the armed case waits until the button is armed and its shine is over.
	const STRIP_ARMED_WAIT_S: float = 3.0
	const STRIP_SHINE_S: float = 0.6
	const RANKING_DIR: String = "res://art_src/review/SOU-237/"
	const RANKING_CASES: Array[String] = ["rank_list", "rank_player2", "rank_two_rows", "rank_stars", "rank_signed_out", "rank_empty", "rank_offline", "rank_error", "rank_loading"]
	## RankingModel's states and LeaderboardServiceStub.Mode, written out (see the note above).
	const STATE_LIST: String = "list"
	const STATE_LOADING: String = "loading"
	const STUB_MODES: Dictionary = {
		"rank_signed_out": "signed_out",
		"rank_empty": "empty",
		"rank_offline": "offline",
		"rank_error": "error",
		"rank_loading": "slow",
	}
	const STUB_STATES: Dictionary = {
		"rank_list": "list",
		"rank_player2": "list",
		"rank_two_rows": "list",
		"rank_stars": "list",
		"rank_signed_out": "signed_out",
		"rank_empty": "empty",
		"rank_offline": "offline",
		"rank_error": "error",
		"rank_loading": "loading",
	}
	## The player's accepted best: rank 6 of the stub's rows, and rank 2.
	const PLAYER_RANK_6: int = 50000
	const PLAYER_RANK_2: int = 100000
	## The podium entry (0.6 s) and the row fade are over after this.
	const RANKING_SETTLE_S: float = 1.0
	## Economy.BuyResult, written out (see the note above): OK, NOT_ENOUGH_COINS, INVENTORY_FULL.
	const BUY_OK: int = 0
	const BUY_SHORT: int = 1
	const BUY_FULL: int = 2
	const AD_DAY: String = "2026-12-07"
	const CANDY: String = "cs_candy_shore"
	const NEON: String = "cs_neon_reef"
	const PEARL: String = "fx_pearl_shimmer"
	## The skins screen's categories (SkinCatalog's ids, written out: see the note above).
	const CATEGORY_SETS: String = "creature_set"
	const CATEGORY_POOLS: String = "pool_theme"
	const CATEGORY_EFFECTS: String = "merge_effect"
	## Frames waited after the screen opens, then the 0.24 s pop and a settle.
	const SETTLE_FRAMES: int = 40
	const SETTLE_S: float = 0.5

	## False: everything is built and checked but no picture is read or written (a
	## headless test drives the tool this way).
	var capture: bool = true
	## Only these sizes and cases (all by default); a test may shorten the lists.
	var sizes: Array[Vector2i] = SIZES
	var cases: Array[String] = SKINS_CASES + SHOP_CASES + RANKING_CASES
	var failures: int = 0
	var written: Array[String] = []
	var _tree: SceneTree = null

	## The cases of one screen: "skins", "shop" or "ranking" (every case otherwise).
	static func cases_of(screen_name: String) -> Array[String]:
		match screen_name:
			"skins":
				return SKINS_CASES
			"shop":
				return SHOP_CASES
			"ranking":
				return RANKING_CASES
		return SKINS_CASES + SHOP_CASES + RANKING_CASES

	func render_all(root: Window) -> void:
		_tree = root.get_tree()
		if capture:
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SKINS_DIR))
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOP_DIR))
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(STRIP_DIR))
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(RANKING_DIR))
		for size: Vector2i in sizes:
			for insets: Vector2 in INSETS:
				for case_name: String in cases:
					var inset_tag: String = "insets" if insets.y > 0.0 else "noinsets"
					if RANKING_CASES.has(case_name):
						var ranking_file: String = "%dx%d_%s_%s.png" % [size.x, size.y, inset_tag, case_name]
						await _render_ranking(root, ranking_file, size, insets, case_name)
					elif SHOP_CASES.has(case_name):
						var shop_file: String = "%dx%d_%s_%s.png" % [size.x, size.y, inset_tag, case_name]
						await _render_shop(root, shop_file, size, insets, case_name)
					else:
						var file_name: String = "skins_%dx%d_%s_%s.png" % [size.x, size.y, inset_tag, case_name]
						await _render_skins(root, file_name, size, insets, case_name)

	## A progress store for a Skins case; it never reads or writes a file.
	func _store(case_name: String) -> ProgressStore:
		var balance: Balance = Balance.load_default()
		var store: MemoryStore = MemoryStore.new(balance, MEMORY_DIR + "skins_%s.cfg" % case_name)
		store.starter_granted = true
		store.coins = 2450
		match case_name:
			"cant_afford":
				store.coins = 799
			"owned":
				store.own_all_skins()
			"locked":
				store.coins = 99999
			"new":
				store.unlock_all_earned_skins()
		return store

	func _render_skins(root: Window, file_name: String, size: Vector2i, insets: Vector2, case_name: String) -> void:
		var viewport: SubViewport = _viewport(root, size)
		var store: ProgressStore = _store(case_name)
		var economy: Economy = Economy.new(store, Balance.load_default())
		var settings: SettingsStore = SettingsStore.new()
		settings.path = MEMORY_DIR + "settings.cfg"
		var ui: Variant = (load(UI_SCENE) as PackedScene).instantiate()
		ui.setup(settings, null, economy)
		viewport.add_child(ui)
		await _tree.process_frame
		var screen: Variant = ui.skins_screen
		screen.set_insets(insets.x, insets.y)
		ui.open_skins()
		screen.set_reduce_motion(false)
		match case_name:
			"pools":
				screen.select_category(CATEGORY_POOLS)
			"effects", "new":
				screen.select_category(CATEGORY_EFFECTS)
			"buy", "cant_afford":
				screen.select_category(CATEGORY_SETS)
				screen.select_skin(CANDY)
			"owned":
				screen.select_category(CATEGORY_SETS)
				screen.select_skin(NEON)
			"locked":
				screen.select_category(CATEGORY_EFFECTS)
				screen.select_skin(PEARL)
		for _frame: int in range(SETTLE_FRAMES):
			await _tree.process_frame
		# Frames are not time (a headless run draws them unthrottled): wait for the pop.
		await _tree.create_timer(SETTLE_S).timeout
		_check(screen, file_name, case_name)
		await _capture(viewport, SKINS_DIR + file_name, size)
		viewport.remove_child(ui)
		ui.free()
		root.remove_child(viewport)
		viewport.free()
		await _tree.process_frame

	## The case is on screen as it should be (dynamically: the screen is `SkinsScreen`).
	func _check(screen: Variant, file_name: String, case_name: String) -> void:
		if not screen.is_open():
			_fail("%s: the screen did not open" % file_name)
			return
		var action: Variant = screen.action_button()
		match case_name:
			"creatures":
				if screen.preview().ladder_views().size() != 11:
					_fail("%s: the stage does not show 11 creatures" % file_name)
			"pools":
				if screen.preview().pool_pieces().size() != 10:
					_fail("%s: the pool does not show 10 pieces" % file_name)
			"buy":
				if not action.is_gold() or action.text.find("800") < 0:
					_fail("%s: the action is not Buy 800 (%s)" % [file_name, action.text])
			"cant_afford":
				if not action.is_cant_afford():
					_fail("%s: the action is not Can't afford" % file_name)
			"owned":
				if action.text != "Equip":
					_fail("%s: the action is not Equip (%s)" % [file_name, action.text])
			"locked":
				var card: Variant = screen.card_for(PEARL)
				if card != null and not card.lock_visible():
					_fail("%s: Pearl Shimmer is not locked" % file_name)
			"new":
				var fresh: Variant = screen.card_for(PEARL)
				if fresh != null and not fresh.new_mark_visible():
					_fail("%s: Pearl Shimmer shows no NEW ribbon" % file_name)

	func _viewport(root: Window, size: Vector2i) -> SubViewport:
		var viewport: SubViewport = SubViewport.new()
		viewport.size = size
		viewport.disable_3d = true
		viewport.transparent_bg = false
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(viewport)
		return viewport

	## A progress store for a Shop case; it never reads or writes a file.
	func _shop_store(case_name: String) -> ProgressStore:
		var balance: Balance = Balance.load_default()
		var store: MemoryStore = MemoryStore.new(balance, MEMORY_DIR + "shop_%s.cfg" % case_name)
		store.coins = 500
		match case_name:
			"shop_strip", "shop_strip_unarmed", "shop_strip_pressed":
				store.coins = 100
			"shop_short_full":
				store.coins = 59
		return store

	func _render_shop(root: Window, file_name: String, size: Vector2i, insets: Vector2, case_name: String) -> void:
		var viewport: SubViewport = _viewport(root, size)
		var store: ProgressStore = _shop_store(case_name)
		var economy: Economy = Economy.new(store, Balance.load_default())
		economy.grant_start_inventory()
		match case_name:
			"shop_short_full":
				store.power_ups["pop"] = economy.max_held()
			"shop_empty":
				store.coins = 0
				for power_up: String in store.power_ups.keys():
					store.power_ups[power_up] = 0
		# The chest strip reads the shared ad offers: the debug stub, with an ad only for
		# the strip cases. Both are reset after the frame.
		var stub: AdServiceDebugStub = AdServiceDebugStub.new()
		stub.set_mode(AdServiceDebugStub.Mode.AVAILABLE if STRIP_CASES.has(case_name) else AdServiceDebugStub.Mode.UNAVAILABLE)
		AdService.set_shared(stub)
		var offers: AdOffers = AdOffers.new(stub, economy, economy.balance)
		offers.today_override = AD_DAY
		AdOffers.set_shared(offers)
		var settings: SettingsStore = SettingsStore.new()
		settings.path = MEMORY_DIR + "settings.cfg"
		var ui: Variant = (load(UI_SCENE) as PackedScene).instantiate()
		ui.setup(settings, null, economy)
		viewport.add_child(ui)
		await _tree.process_frame
		ui.show_menu(0, false)
		var screen: Variant = ui.shop_screen
		screen.set_insets(insets.x, insets.y)
		ui.open_shop_from_menu()
		screen.set_reduce_motion(false)
		var out_dir: String = SHOP_DIR
		if case_name == "shop_strip_unarmed":
			# Within the arm delay: the frame is taken as soon as the strip is drawn and laid
			# out (the screen's first layout pass may come a frame after it opened).
			out_dir = STRIP_DIR
			for _frame: int in range(SETTLE_FRAMES):
				if screen.chest_visible() and screen.chest_strip().size.x >= 1.0 and screen.chest_button().size.is_equal_approx(screen.chest_strip().size):
					break
				await _tree.process_frame
		elif case_name == "shop_strip" or case_name == "shop_strip_pressed":
			# Armed: wait for the arm delay, then let the brighten and the shine end.
			out_dir = STRIP_DIR
			var started: int = Time.get_ticks_msec()
			while not (screen.chest_visible() and screen.chest_button().is_armed()) and Time.get_ticks_msec() - started < int(STRIP_ARMED_WAIT_S * 1000.0):
				await _tree.process_frame
			await _tree.create_timer(STRIP_SHINE_S).timeout
			if case_name == "shop_strip_pressed":
				# Held: the press the strip shows while a finger is on it (no release, no ad).
				screen.chest_button().button_down.emit()
				await _tree.create_timer(STRIP_PRESS_S).timeout
		else:
			for _frame: int in range(SETTLE_FRAMES):
				await _tree.process_frame
			await _tree.create_timer(SETTLE_S).timeout
		_check_shop(screen, file_name, case_name)
		await _capture(viewport, out_dir + file_name, size)
		viewport.remove_child(ui)
		ui.free()
		root.remove_child(viewport)
		viewport.free()
		AdService.set_shared(null)
		AdOffers.set_shared(null)
		await _tree.process_frame

	## The Shop case is on screen as it should be (dynamically: the screen is the Shop).
	func _check_shop(screen: Variant, file_name: String, case_name: String) -> void:
		if not screen.is_open():
			_fail("%s: the Shop did not open" % file_name)
			return
		var states: Array[int] = []
		for card: Variant in screen.cards():
			states.append(int(card.buy_button().state))
		var strip_case: bool = STRIP_CASES.has(case_name)
		if screen.chest_visible() != strip_case:
			_fail("%s: the chest strip is %s" % [file_name, "missing" if strip_case else "drawn"])
		if strip_case:
			var watch: Variant = screen.chest_button()
			var armed: bool = case_name != "shop_strip_unarmed"
			var held: bool = case_name == "shop_strip_pressed"
			if bool(watch.is_armed()) != armed:
				_fail("%s: the Watch button is %s" % [file_name, "not armed" if armed else "already armed"])
			elif armed and not (watch.is_tappable() and is_equal_approx(float(watch.modulate.a), 1.0)):
				_fail("%s: the armed button is not tappable at full alpha (%.2f)" % [file_name, float(watch.modulate.a)])
			elif not armed and float(watch.modulate.a) >= 1.0:
				_fail("%s: the unarmed button is not dimmed" % file_name)
			# SOU-244: the strip is the button, one gold plate filling it.
			# Local sizes: the unarmed frame may be taken while the screen still pops in.
			var strip_size: Vector2 = screen.chest_strip().size
			if not ((watch.size as Vector2).is_equal_approx(strip_size) and (watch.position as Vector2).is_zero_approx()):
				_fail("%s: the Watch button is not the whole strip (%s, %s)" % [file_name, watch.position, watch.size])
			var plate_path: String = "res://assets/ui/art/home/home_play_pressed.png" if held else "res://assets/ui/art/home/home_play.png"
			if watch.plate().texture.resource_path != plate_path:
				_fail("%s: the strip's plate is not %s" % [file_name, plate_path.get_file()])
			if bool(watch.is_held()) != held or not is_equal_approx(float(watch.scale.x), PRESS_SCALE if held else 1.0):
				_fail("%s: the strip is %s (scale %.3f)" % [file_name, "not held" if held else "held", float(watch.scale.x)])
		match case_name:
			"shop_open", "shop_strip", "shop_strip_unarmed", "shop_strip_pressed":
				if states != [BUY_OK, BUY_OK, BUY_OK]:
					_fail("%s: not three Buy buttons (%s)" % [file_name, states])
			"shop_short_full":
				if states != [BUY_FULL, BUY_SHORT, BUY_OK]:
					_fail("%s: not Full, Can't afford, Buy (%s)" % [file_name, states])
			"shop_empty":
				if states != [BUY_SHORT, BUY_SHORT, BUY_SHORT]:
					_fail("%s: not three Can't afford (%s)" % [file_name, states])
				for card: Variant in screen.cards():
					if int(card.pips_on()) != 0:
						_fail("%s: a pip is on" % file_name)

	## A Ranking case on the debug leaderboard stub (the service the screen reads through the
	## sync); the stub, its accepted score and its mode are set before the screen opens.
	func _render_ranking(root: Window, file_name: String, size: Vector2i, insets: Vector2, case_name: String) -> void:
		var viewport: SubViewport = _viewport(root, size)
		var balance: Balance = Balance.load_default()
		var store: MemoryStore = MemoryStore.new(balance, MEMORY_DIR + "ranking_%s.cfg" % case_name)
		store.starter_granted = true
		store.leaderboard_opted_in = case_name != "rank_signed_out"
		var stub: LeaderboardServiceStub = LeaderboardServiceStub.new()
		stub.open_panel = false
		stub.set_mode_id("signed_in")
		match case_name:
			"rank_list", "rank_two_rows", "rank_stars":
				stub.accepted[LeaderboardService.BOARD_BEST] = PLAYER_RANK_6
			"rank_player2":
				stub.accepted[LeaderboardService.BOARD_BEST] = PLAYER_RANK_2
		LeaderboardService.set_shared(stub)
		var economy: Economy = Economy.new(store, balance)
		var settings: SettingsStore = SettingsStore.new()
		settings.path = MEMORY_DIR + "settings.cfg"
		var ui: Variant = (load(UI_SCENE) as PackedScene).instantiate()
		ui.setup(settings, null, economy)
		viewport.add_child(ui)
		for _frame: int in range(4):
			await _tree.process_frame
		# The sync signed in with the stub; now the case's own mode (signed out keeps its own).
		if STUB_MODES.has(case_name) and case_name != "rank_signed_out":
			stub.set_mode_id(String(STUB_MODES[case_name]))
		elif case_name == "rank_signed_out":
			stub.set_mode_id("signed_out")
		ui.show_menu(0, false)
		for _frame: int in range(SETTLE_FRAMES):
			await _tree.process_frame
		var screen: Variant = ui.ranking_screen
		screen.follow_system_motion = false
		screen.reduce_motion = false
		screen.set_insets(insets.x, insets.y)
		if case_name == "rank_two_rows":
			screen.model().top_rows = 2
		ui.open_ranking()
		if case_name == "rank_stars":
			screen.tab_button(LeaderboardService.BOARD_STARS).pressed.emit()
		for _frame: int in range(SETTLE_FRAMES):
			await _tree.process_frame
		await _tree.create_timer(RANKING_SETTLE_S if case_name != "rank_loading" else SETTLE_S).timeout
		_check_ranking(screen, file_name, case_name)
		await _capture(viewport, RANKING_DIR + file_name, size)
		screen.close()
		viewport.remove_child(ui)
		ui.free()
		root.remove_child(viewport)
		viewport.free()
		LeaderboardService.set_shared(null)
		await _tree.process_frame

	## The Ranking case is on screen as it should be (dynamically: the screen is the Ranking).
	func _check_ranking(screen: Variant, file_name: String, case_name: String) -> void:
		if not screen.is_open():
			_fail("%s: the Ranking did not open" % file_name)
			return
		var expected: String = String(STUB_STATES.get(case_name, STATE_LIST))
		if screen.state() != expected:
			_fail("%s: the state is %s, not %s" % [file_name, screen.state(), expected])
			return
		var rows: Array = screen.list_rows()
		match case_name:
			"rank_list":
				if not screen.podium_visible() or rows.size() != 17:
					_fail("%s: not the podium and 17 rows (%d)" % [file_name, rows.size()])
				elif not (rows[2].is_player and rows[2].outlined()) or screen.own_row().rank_text() != "6":
					_fail("%s: the player is not rank 6 with the mark" % file_name)
			"rank_player2":
				if not screen.podium_visible() or not screen.podium().outlined(2):
					_fail("%s: the player's mark is not on the 2nd column" % file_name)
			"rank_two_rows":
				if screen.podium_visible() or rows.size() != 2 or not rows[0].has_medal():
					_fail("%s: not two rows with medals and no podium" % file_name)
			"rank_stars":
				if screen.chips_row().visible or not screen.podium().star(1).visible:
					_fail("%s: not Total stars (chips drawn or no star)" % file_name)
			"rank_signed_out", "rank_empty", "rank_offline", "rank_error":
				if not screen.state_scene().is_visible_in_tree() or screen.state_message().is_empty():
					_fail("%s: no state scene or message" % file_name)
			"rank_loading":
				if not screen.skeleton().is_visible_in_tree() or screen.state_box().visible:
					_fail("%s: not the skeleton" % file_name)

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
		push_error("render_phase3: " + message)


## A progress store that keeps everything in memory: `save()` writes nothing.
class MemoryStore:
	extends ProgressStore

	func save() -> Error:
		return OK
