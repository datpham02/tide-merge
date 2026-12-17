extends SceneTree
## Renders Home (SOU-228, docs/design/home-revamp/home-design.md 10 H31) into
## `art_src/review/SOU-home-build/`:
## - the four sizes (1080 x 1920, 1080 x 2400, 1080 x 2640, 1440 x 1920), each without
##   and with insets (T 120 / B 60), for a mid-progress save and a new-player save;
## - one 1080 x 1920 frame with the other creature set, all four badges on, a best of
##   999 999 999 and a balance of 9 999 999;
## - one 1080 x 1920 frame with the creature boxes of part 0.4 outlined (H11).
##
## Needs a renderer (not --headless). Run from the repository root:
##   godot --path . --script res://tools/render_home.gd
## Each frame is drawn in a SubViewport of exactly that size (1 px = 1 base px), so the
## desktop's screen size does not matter. Both saves live in memory only: the stores'
## paths point into `user://render_home_memory/`, a folder the tool never creates, so
## nothing can be written over the real `user://` files. Exit code 1 on any failure.

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const OUT_DIR: String = "res://art_src/review/SOU-home-build/"
const MEMORY_DIR: String = "user://render_home_memory/"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]
const INSETS: Array[Vector2] = [Vector2.ZERO, Vector2(120.0, 60.0)]
const OTHER_SET: String = "cs_candy_shore"
## Frames waited after the menu opens: the 0.49 s entry and a settle.
const SETTLE_FRAMES: int = 60

var _failures: int = 0
var _written: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var stub: LeaderboardServiceStub = LeaderboardServiceStub.new()
	stub.set_mode(LeaderboardServiceStub.Mode.SIGNED_IN)
	LeaderboardService.set_shared(stub)
	for save: String in ["mid", "new"]:
		for size: Vector2i in SIZES:
			for insets: Vector2 in INSETS:
				var name: String = "home_%dx%d_%s_%s.png" % [size.x, size.y, "insets" if insets.y > 0.0 else "noinsets", save]
				await _render(name, size, insets, save, false, false)
	await _render("home_1080x1920_extremes_other_set_all_badges.png", Vector2i(1080, 1920), Vector2.ZERO, "mid", true, false)
	await _render("home_1080x1920_creature_boxes.png", Vector2i(1080, 1920), Vector2.ZERO, "mid", false, true)
	LeaderboardService.set_shared(null)
	print("render_home: %d files written to %s, %d failures" % [_written.size(), OUT_DIR, _failures])
	for path: String in _written:
		print("  " + path)
	quit(1 if _failures > 0 else 0)


## A progress store that never reads or writes a file: `mid` is a player part-way up
## the climb, `new` the first launch.
func _store(save: String) -> ProgressStore:
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.new(balance, MEMORY_DIR + "progress_%s.cfg" % save)
	store.starter_granted = true
	if save == "mid":
		store.coins = 2450
		store.unlocked = 17
		var index: int = 0
		for id: String in store.level_ids():
			if index >= 16:
				break
			store.level_stars[id] = 7 if index % 3 != 2 else 3
			index += 1
		for size_index: int in range(7):
			store.book_dates[size_index] = "2026-12-01"
			store.book_seen[size_index] = size_index != 6
	return store


func _render(file_name: String, size: Vector2i, insets: Vector2, save: String, extremes: bool, boxes: bool) -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = size
	viewport.disable_3d = true
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var store: ProgressStore = _store(save)
	var economy: Economy = Economy.new(store, Balance.load_default())
	var settings: SettingsStore = SettingsStore.new()
	settings.path = MEMORY_DIR + "settings.cfg"
	# UiRoot, MainMenuScreen and MenuOceanLife stay untyped (Variant) in this tool: a
	# `--script` main script is compiled before the autoloads exist, and naming those
	# classes as types pulls in scripts that use autoloads (GameEvents), which then fail
	# to compile ("Identifier not found: GameEvents"). Their methods are called dynamically.
	var ui: Variant = (load(UI_SCENE) as PackedScene).instantiate()
	ui.setup(settings, null, economy)
	viewport.add_child(ui)
	await process_frame
	var best: int = 581 if save == "mid" else 0
	if extremes:
		store.coins = 9999999
		best = 999999999
	ui.menu_screen.set_insets(insets.x, insets.y)
	ui.show_menu(best, false)
	var menu: Variant = ui.menu_screen
	# The creatures of this save's equipped set (the menu reads the real save by default).
	menu.refresh_skin(CreatureTextures.for_set(OTHER_SET) if extremes else Skins.new(store).creature_textures())
	if extremes:
		menu.set_daily_dot(true)
		menu.set_book_new(true)
		menu.set_aquarium_new(true)
		menu.set_skins_new(true)
	for _frame: int in range(SETTLE_FRAMES):
		await process_frame
	if not menu.is_open() or menu.is_entering():
		_fail("%s: Home did not finish its entry" % file_name)
	# A still frame: the creatures at a fixed time.
	menu.ocean_life().set_process(false)
	menu.ocean_life().set_time(0.6)
	if boxes:
		var overlay: BoxOverlay = BoxOverlay.new()
		overlay.life = menu.ocean_life()
		menu.add_child(overlay)
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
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
			_written.append(OUT_DIR + file_name)
	viewport.remove_child(ui)
	ui.free()
	root.remove_child(viewport)
	viewport.free()
	await process_frame


func _fail(message: String) -> void:
	_failures += 1
	push_error("render_home: " + message)


## Outlines each creature's box (part 0.4) in white and its visible body in gold, so a
## reviewer can see the body fill its box (H11).
class BoxOverlay:
	extends Control

	## The menu's MenuOceanLife, untyped for the reason given in `_render`.
	var life: Variant = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if life == null:
			return
		for index: int in range(life.views().size()):
			draw_rect(life.box(index), Color(1.0, 1.0, 1.0, 0.9), false, 3.0)
			draw_rect(life.body_rect(index), Color(1.0, 0.77, 0.19, 0.9), false, 2.0)
