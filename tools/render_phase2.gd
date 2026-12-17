extends SceneTree
## Renders the Phase 2 screens (docs/design/phase2-revamp/phase2-design.md P30) into
## `art_src/review/SOU-231/`. My Aquarium (SOU-231), at the four sizes (1080 x 1920,
## 1080 x 2400, 1080 x 2640, 1440 x 1920), each without and with insets (T 120 / B 60):
## - `empty`: a new player, no resident, no decor;
## - `residents`: the 11 creatures, no decor;
## - `full`: 16 decor items and the 8 trophies with the 11 creatures;
## - `selected`: a few items, the treasure chest selected (outline and landing mark);
## - `drag`: the glow jelly lamp held in a drag (in front, mark under it).
## At 1080 x 1920 without insets, each of the six tabs of a save that shows a card of
## every state of 4.3 (buyable, can't afford, in storage, owned, backdrop active and
## owned, trophy locked, placed and in storage).
##
## The Ocean Book (SOU-232) into `art_src/review/SOU-232/`, at the same eight sizes:
## - `list_new`: a new player, 0 / 11;
## - `list_half`: 6 / 11, sizes 4 to 6 not yet opened (the NEW seals);
## - `list_full`: 11 / 11, the gold header with the crown (after the shine ended);
## - `page_small`, `page_medium`, `page_big`, `page_giant`: an unlocked page of each size
##   group (clownfish, turtle, shark, blue whale);
## - `page_locked_hint`: the octopus locked with the turtle unlocked ("Merge two Turtles.");
## - `page_locked_nohint`: the dolphin locked with the octopus locked ("Keep merging!").
##
## Needs a renderer (not --headless). Run from the repository root:
##   godot --path . --script res://tools/render_phase2.gd
## Each frame is drawn in a SubViewport of exactly that size (1 px = 1 base px). Every
## save lives in memory only: the stores are a subclass whose `save()` writes nothing,
## and the settings point into `user://render_phase2_memory/`, a folder the tool never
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
	print("render_phase2: %d files written to %s and %s, %d failures" % [renderer.written.size(), Renderer.OUT_DIR, Renderer.BOOK_DIR, renderer.failures])
	for path: String in renderer.written:
		print("  " + path)
	quit(1 if renderer.failures > 0 else 0)


class Renderer:
	extends RefCounted

	const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
	const OUT_DIR: String = "res://art_src/review/SOU-231/"
	const MEMORY_DIR: String = "user://render_phase2_memory/"
	const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]
	const INSETS: Array[Vector2] = [Vector2.ZERO, Vector2(120.0, 60.0)]
	const CASES: Array[String] = ["empty", "residents", "full", "selected", "drag"]
	const BOOK_DIR: String = "res://art_src/review/SOU-232/"
	const BOOK_CASES: Array[String] = ["list_new", "list_half", "list_full", "page_small", "page_medium", "page_big", "page_giant", "page_locked_hint", "page_locked_nohint"]
	## The page each page case shows.
	const BOOK_PAGES: Dictionary = {"page_small": 4, "page_medium": 6, "page_big": 9, "page_giant": 11, "page_locked_hint": 7, "page_locked_nohint": 8}
	## Frames waited after the screen opens: the 0.24 s pop and a settle.
	const SETTLE_FRAMES: int = 40
	## The Book waits for its pop (0.24 s); the list at 11 / 11 for the gold shine to end
	## (1.5 s).
	const SETTLE_S: float = 0.4
	const SHINE_WAIT_S: float = 1.7

	## False: everything is built and checked but no picture is read or written (a
	## headless test drives the tool this way).
	var capture: bool = true
	## Only these sizes (all by default); a test may shorten the list.
	var sizes: Array[Vector2i] = SIZES
	## Which screens to render (both by default; a test may pick one).
	var aquarium: bool = true
	var book: bool = true
	var failures: int = 0
	var written: Array[String] = []
	var _tree: SceneTree = null

	func render_all(root: Window) -> void:
		_tree = root.get_tree()
		if capture:
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BOOK_DIR))
		if aquarium:
			for size: Vector2i in sizes:
				for insets: Vector2 in INSETS:
					for case_name: String in CASES:
						var file_name: String = "aquarium_%dx%d_%s_%s.png" % [size.x, size.y, "insets" if insets.y > 0.0 else "noinsets", case_name]
						await _render(root, file_name, size, insets, case_name, -1)
			for tab: int in range(6):
				await _render(root, "aquarium_1080x1920_states_tab%d.png" % tab, Vector2i(1080, 1920), Vector2.ZERO, "states", tab)
		if book:
			for size: Vector2i in sizes:
				for insets: Vector2 in INSETS:
					for case_name: String in BOOK_CASES:
						var file_name: String = "book_%dx%d_%s_%s.png" % [size.x, size.y, "insets" if insets.y > 0.0 else "noinsets", case_name]
						await _render_book(root, file_name, size, insets, case_name)

	## A progress store for an Ocean Book case; it never reads or writes a file. Unlocked
	## entries carry a date and a count; only `list_half` has entries not yet opened.
	func _book_store(case_name: String) -> ProgressStore:
		var balance: Balance = Balance.load_default()
		var store: MemoryStore = MemoryStore.new(balance, MEMORY_DIR + "book_%s.cfg" % case_name)
		store.starter_granted = true
		var unlocked: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]
		match case_name:
			"list_new":
				unlocked = []
			"list_half", "page_locked_hint", "page_locked_nohint":
				unlocked = [1, 2, 3, 4, 5, 6]
		for size: int in unlocked:
			store.book_dates[size - 1] = "2026-12-%02d" % (size + 1)
			store.book_counts[size - 1] = 3 + size * 7
			store.book_seen[size - 1] = not (case_name == "list_half" and size >= 4)
		return store

	func _render_book(root: Window, file_name: String, size: Vector2i, insets: Vector2, case_name: String) -> void:
		var viewport: SubViewport = _viewport(root, size)
		var store: ProgressStore = _book_store(case_name)
		var economy: Economy = Economy.new(store, Balance.load_default())
		var settings: SettingsStore = SettingsStore.new()
		settings.path = MEMORY_DIR + "settings.cfg"
		var ui: Variant = (load(UI_SCENE) as PackedScene).instantiate()
		ui.setup(settings, null, economy)
		viewport.add_child(ui)
		await _tree.process_frame
		var screen: Variant = ui.book_screen
		screen.set_insets(insets.x, insets.y)
		ui.open_book()
		screen.set_reduce_motion(false)
		var page: int = int(BOOK_PAGES.get(case_name, 0))
		if page > 0:
			screen.show_page(page)
		for _frame: int in range(SETTLE_FRAMES):
			await _tree.process_frame
		# Frames are not time (a headless run draws them unthrottled): wait for the pop
		# and, at 11 / 11, for the shine to end.
		await _tree.create_timer(SHINE_WAIT_S if case_name == "list_full" else SETTLE_S).timeout
		if not ui.book_open():
			_fail("%s: the book did not open" % file_name)
		var expected: Dictionary = {"list_new": "0 / 11", "list_half": "6 / 11", "list_full": "11 / 11"}
		if expected.has(case_name) and (not screen.is_list_shown() or screen.progress_text() != expected[case_name]):
			_fail("%s: the list does not show %s" % [file_name, expected[case_name]])
		if case_name == "list_full" and (not screen.header().is_gold() or screen.header().is_shining()):
			_fail("%s: the header is not gold and still" % file_name)
		if page > 0 and (not screen.is_page_shown() or screen.page_size() != page):
			_fail("%s: page %d is not shown" % [file_name, page])
		match case_name:
			"page_locked_hint":
				if screen.fact_text() != "Merge two Turtles.":
					_fail("%s: the hint names the turtle (%s)" % [file_name, screen.fact_text()])
			"page_locked_nohint":
				if screen.fact_text() != "Keep merging!":
					_fail("%s: the hint is Keep merging! (%s)" % [file_name, screen.fact_text()])
		await _capture(viewport, file_name, size, BOOK_DIR)
		viewport.remove_child(ui)
		ui.free()
		root.remove_child(viewport)
		viewport.free()
		await _tree.process_frame

	func _viewport(root: Window, size: Vector2i) -> SubViewport:
		var viewport: SubViewport = SubViewport.new()
		viewport.size = size
		viewport.disable_3d = true
		viewport.transparent_bg = false
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(viewport)
		return viewport

	## Reads the viewport's picture and writes it to `folder` (only with `capture`).
	func _capture(viewport: SubViewport, file_name: String, size: Vector2i, folder: String) -> void:
		await _tree.process_frame
		if not capture:
			written.append(folder + file_name)
			return
		await RenderingServer.frame_post_draw
		var image: Image = viewport.get_texture().get_image()
		if image == null or image.is_empty() or image.get_size() != size:
			_fail("%s: no image of %s" % [file_name, size])
			return
		var error: Error = image.save_png(ProjectSettings.globalize_path(folder + file_name))
		if error != OK:
			_fail("%s: save failed (%s)" % [file_name, error_string(error)])
		else:
			written.append(folder + file_name)

	## A progress store for a case; it never reads or writes a file.
	func _store(case_name: String) -> ProgressStore:
		var balance: Balance = Balance.load_default()
		var store: MemoryStore = MemoryStore.new(balance, MEMORY_DIR + "progress_%s.cfg" % case_name)
		store.starter_granted = true
		store.coins = 2450
		if case_name != "empty":
			for size_index: int in range(store.size_count()):
				store.book_dates[size_index] = "2026-12-01"
				store.book_seen[size_index] = true
		return store

	## Fills the tank of a case through the rules (dynamically: the rules are `Aquarium`).
	func _fill(screen: Variant, case_name: String) -> void:
		var rules: Variant = screen.rules()
		var store: ProgressStore = rules.store
		match case_name:
			"full":
				store.coins = 99999
				store.tiers_paid = 255
				rules.place_new_trophies()
				var placed: int = 0
				for item_id: String in ["coral_castle", "sea_arch", "treasure_chest", "giant_clam", "anchor", "glow_jelly", "mossy_rock", "brain_coral", "fan_coral", "bubble_stream", "kelp", "spiral_shell", "starfish", "seagrass", "pebbles", "kelp"]:
					# Tap 0 is Aquarium.Tap.BOUGHT_AND_PLACED (left untyped here, as above).
					if placed < 16 and int(rules.tap_card(item_id)["tap"]) == 0:
						placed += 1
				store.coins = 2450
			"selected", "drag":
				for item_id: String in ["coral_castle", "treasure_chest", "kelp", "glow_jelly", "starfish"]:
					rules.tap_card(item_id)
			"states":
				# Seagrass all owned and placed, kelp in storage, Sunset Reef bought and
				# active, Blue Lagoon owned; then 30 coins: pebbles (25) buyable, the rest
				# can't be afforded; trophy 1 placed, trophy 2 in storage, the rest locked.
				store.coins = 1000
				for _copy: int in range(3):
					rules.tap_card("seagrass")
				rules.tap_card("kelp")
				rules.put_away(rules.placement_count() - 1)
				rules.tap_card("sunset_reef")
				store.coins = 30
				store.tiers_paid = 3
				rules.place_new_trophies()
				for index: int in range(rules.placement_count() - 1, -1, -1):
					if rules.placement_at(index)["id"] == "trophy_2":
						rules.put_away(index)
		screen.tank().refresh()
		screen.coin_pill().show_balance(store.coins)

	func _render(root: Window, file_name: String, size: Vector2i, insets: Vector2, case_name: String, tab: int) -> void:
		var viewport: SubViewport = SubViewport.new()
		viewport.size = size
		viewport.disable_3d = true
		viewport.transparent_bg = false
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(viewport)
		var store: ProgressStore = _store(case_name)
		var economy: Economy = Economy.new(store, Balance.load_default())
		var settings: SettingsStore = SettingsStore.new()
		settings.path = MEMORY_DIR + "settings.cfg"
		var ui: Variant = (load(UI_SCENE) as PackedScene).instantiate()
		ui.setup(settings, null, economy)
		viewport.add_child(ui)
		await _tree.process_frame
		var screen: Variant = ui.aquarium_screen
		screen.set_insets(insets.x, insets.y)
		ui.open_aquarium()
		screen.set_reduce_motion(false)
		_fill(screen, case_name)
		if tab >= 0:
			screen.select_tab(tab)
		else:
			screen.select_tab(2 if case_name == "selected" else 0)
		for _frame: int in range(SETTLE_FRAMES):
			await _tree.process_frame
		if not ui.aquarium_open():
			_fail("%s: the aquarium did not open" % file_name)
		var tank: Variant = screen.tank()
		match case_name:
			"selected":
				var chest: int = _index_of(screen.rules(), "treasure_chest")
				tank.select(chest)
				if tank.selected_index() != chest or not tank.landing_mark().visible:
					_fail("%s: the chest is not selected with its mark" % file_name)
			"drag":
				var jelly: int = _index_of(screen.rules(), "glow_jelly")
				var at: Vector2 = tank.item_node(jelly).position
				tank.touch_down(at)
				tank.touch_move(at + Vector2(-180.0, 140.0))
				if not tank.is_dragging():
					_fail("%s: no drag in progress" % file_name)
			"residents", "full":
				if tank.resident_sizes().size() != 11:
					_fail("%s: %d residents, not 11" % [file_name, tank.resident_sizes().size()])
			"empty":
				if not tank.resident_sizes().is_empty() or screen.rules().placement_count() != 0:
					_fail("%s: the tank is not empty" % file_name)
		if case_name == "full" and screen.rules().placed_decor_count() != 16:
			_fail("%s: %d decor placed, not 16" % [file_name, screen.rules().placed_decor_count()])
		# A still frame: the residents stop where they are.
		tank.set_process(false)
		await _tree.process_frame
		if capture:
			await RenderingServer.frame_post_draw
			var image: Image = viewport.get_texture().get_image()
			if image == null or image.is_empty() or image.get_size() != size:
				_fail("%s: no image of %s" % [file_name, size])
			else:
				var path: String = ProjectSettings.globalize_path(OUT_DIR + file_name)
				var error: Error = image.save_png(path)
				if error != OK:
					_fail("%s: save failed (%s)" % [file_name, error_string(error)])
				else:
					written.append(OUT_DIR + file_name)
		else:
			written.append(OUT_DIR + file_name)
		viewport.remove_child(ui)
		ui.free()
		root.remove_child(viewport)
		viewport.free()
		await _tree.process_frame

	func _index_of(rules: Variant, item_id: String) -> int:
		for index: int in range(rules.placement_count()):
			if rules.placement_at(index)["id"] == item_id:
				return index
		return -1

	func _fail(message: String) -> void:
		failures += 1
		push_error("render_phase2: " + message)


## A progress store that keeps everything in memory: `save()` writes nothing.
class MemoryStore:
	extends ProgressStore

	func save() -> Error:
		return OK
