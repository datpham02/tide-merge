extends SceneTree
## Renders the Phase 3 screens (docs/design/phase3-revamp/phase3-design.md R32) into
## `art_src/review/SOU-235/`. Skins (SOU-235), at the four sizes (1080 x 1920,
## 1080 x 2400, 1080 x 2640, 1440 x 1920), each without and with insets (T 120 / B 60):
## - `creatures`, `pools`, `effects`: each tab with Classic selected (and equipped);
## - `buy`: Candy Shore selected with coins for it (the gold Buy);
## - `cant_afford`: Candy Shore selected with 799 coins (the hatched card and button);
## - `owned`: every skin owned, Neon Reef selected (Owned card, gold Equip);
## - `locked`: the earned Pearl Shimmer selected while locked (silhouette, lock, chip);
## - `new`: the earned skins just unlocked, the Effects tab (the NEW ribbons).
##
## Needs a renderer (not --headless). Run from the repository root, muted:
##   godot --path . --audio-driver Dummy --script res://tools/render_phase3.gd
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
	await renderer.render_all(root)
	print("render_phase3: %d files written to %s, %d failures" % [renderer.written.size(), Renderer.SKINS_DIR, renderer.failures])
	for path: String in renderer.written:
		print("  " + path)
	quit(1 if renderer.failures > 0 else 0)


class Renderer:
	extends RefCounted

	const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
	const SKINS_DIR: String = "res://art_src/review/SOU-235/"
	const MEMORY_DIR: String = "user://render_phase3_memory/"
	const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]
	const INSETS: Array[Vector2] = [Vector2.ZERO, Vector2(120.0, 60.0)]
	const SKINS_CASES: Array[String] = ["creatures", "pools", "effects", "buy", "cant_afford", "owned", "locked", "new"]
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
	var cases: Array[String] = SKINS_CASES
	var failures: int = 0
	var written: Array[String] = []
	var _tree: SceneTree = null

	func render_all(root: Window) -> void:
		_tree = root.get_tree()
		if capture:
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SKINS_DIR))
		for size: Vector2i in sizes:
			for insets: Vector2 in INSETS:
				for case_name: String in cases:
					var file_name: String = "skins_%dx%d_%s_%s.png" % [size.x, size.y, "insets" if insets.y > 0.0 else "noinsets", case_name]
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
		await _capture(viewport, file_name, size)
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

	## Reads the viewport's picture and writes it to the review folder (only with
	## `capture`).
	func _capture(viewport: SubViewport, file_name: String, size: Vector2i) -> void:
		await _tree.process_frame
		if not capture:
			written.append(SKINS_DIR + file_name)
			return
		await RenderingServer.frame_post_draw
		var image: Image = viewport.get_texture().get_image()
		if image == null or image.is_empty() or image.get_size() != size:
			_fail("%s: no image of %s" % [file_name, size])
			return
		var error: Error = image.save_png(ProjectSettings.globalize_path(SKINS_DIR + file_name))
		if error != OK:
			_fail("%s: save failed (%s)" % [file_name, error_string(error)])
		else:
			written.append(SKINS_DIR + file_name)

	func _fail(message: String) -> void:
		failures += 1
		push_error("render_phase3: " + message)


## A progress store that keeps everything in memory: `save()` writes nothing.
class MemoryStore:
	extends ProgressStore

	func save() -> Error:
		return OK
