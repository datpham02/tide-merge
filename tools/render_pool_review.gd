extends SceneTree
## The SOU-260 review renderer: the painted pool scenes in the real game scene with its HUD, in an off-screen
## viewport (the machinery of tools/render_skin_evidence.gd, whose pile it reuses). It needs a window:
##
##   godot --path . --audio-driver Dummy --script res://tools/render_pool_review.gd -- art_src/review/SOU-260
##
## It writes PNG files and perf.txt into the folder and nothing else that stays (in-memory settings; the progress
## store saves only to a throwaway user:// file, deleted at the end; the game is never ended). Exit code 0 when every file was written, 1 otherwise, 2 for a bad argument.
##
## Written:
##   1. scene_<id>_1080x1920.png     the 11 scenes (standard, t1..t8, the 2 themes) in play with a full pile (the
##                                   pile below, Classic) and the limit line; contact_sheet.png, the 11 side by side;
##                                   empty_sheet.png, the 11 with no piece (to judge the plants)
##   2. standard_1080x2640.png, standard_1440x1920.png
##   3. pile_<scene>_<set>.png       The Deep and Abyss Gate with Classic, Candy Shore and Neon Reef
##   4. motion_strip_standard.png    4 frames of the standard scene 2 s apart (motion on, a swimmer crossing): sway,
##                                   light and the swimmer
##   5. tray_closed.png, tray_open.png (the HUD's power-up fan), shop.png, skins_<theme>.png (the Skins screen with
##                                   each pool theme selected)
##   perf.txt                        draw calls and texture memory of the standard scene with the full pile (the
##                                   renderer's own counters, RenderingServer.get_rendering_info), the mean frame time
##                                   over PERF_FRAMES frames, and the time of a scene switch (standard to Abyss Gate)
##
## The full pile: FULL_PILE sizes dropped one at a time into the empty pool, largest first, at spread x, no merges
## (the game is prepared, never in play), then placed frozen at the same pool-unit spots in every shot.

const OUT_ARG_HELP: String = "usage: godot --path . --audio-driver Dummy --script res://tools/render_pool_review.gd -- <out_dir>"


func _initialize() -> void:
	_main()


func _main() -> void:
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1 or args[0].strip_edges().is_empty():
		push_error("render_pool_review: one argument, the output folder. " + OUT_ARG_HELP)
		quit(2)
		return
	var job: Review = Review.new(self, Review.resolve_out_dir(args[0].strip_edges()))
	quit(await job.run_review())


class Review:
	extends "res://tools/render_skin_evidence.gd".Evidence

	## The scenes of shot 1: [file id, theme to equip, tier (0: the theme's scene)].
	const SCENES: Array[Array] = [
		["standard", "pt_classic", 0], ["t1_shallows", "pt_classic", 1], ["t2_sandbar", "pt_classic", 2],
		["t3_tide_pools", "pt_classic", 3], ["t4_open_water", "pt_classic", 4], ["t5_kelp_reef", "pt_classic", 5],
		["t6_the_deep", "pt_classic", 6], ["t7_storm_shelf", "pt_classic", 7], ["t8_abyss_gate", "pt_classic", 8],
		["pt_twilight_reef", "pt_twilight_reef", 0], ["pt_emerald_cove", "pt_emerald_cove", 0],
	]
	## The full pile: sizes largest first and their x (fractions of the pool's width).
	const FULL_PILE: Array[Array] = [
		[10, 0.25], [9, 0.75], [8, 0.5], [8, 0.12], [7, 0.88], [7, 0.4], [6, 0.62], [6, 0.2], [5, 0.8], [5, 0.5],
		[4, 0.3], [4, 0.7], [3, 0.1], [3, 0.9], [3, 0.55], [2, 0.35], [2, 0.65], [1, 0.45], [1, 0.15], [1, 0.85],
	]
	const STRIP_FRAMES: int = 4
	const STRIP_GAP_S: float = 2.0
	const SHEET_COLUMNS: int = 4
	const SHEET_CELL: Vector2i = Vector2i(360, 640)
	const PERF_FRAMES: int = 120
	## A screen's pop-in (UiMotion.POP_TIME, 0.24 s) and the fan's opening end well within this: frames alone end
	## too early at a high frame rate (the Board's shop.png was caught mid fade-in).
	const SCREEN_WAIT_S: float = 1.0
	const SHOTS_EXPECTED: int = 11 + 1 + 1 + 2 + 6 + 1 + 2 + 1 + 3

	## The in-memory store saves when a skin is equipped or a screen opens; with no path that writes `.tmp` into the
	## project. It saves to a throwaway user:// file instead, deleted at the end (`_drop_store`).
	func _stand_ins() -> void:
		super._stand_ins()
		_store.path = "user://sou260_review_progress_%d.cfg" % OS.get_process_id()

	func _drop_store() -> void:
		for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
			if FileAccess.file_exists(_store.path + suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(_store.path + suffix))

	func _tableau() -> Array[Dictionary]:
		var result: Array[Dictionary] = []
		for entry: Array in FULL_PILE:
			result.append({"code": int(entry[0]), "fx": float(entry[1])})
		return result

	func run_review() -> int:
		if capture:
			var made: Error = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
			if made != OK:
				push_error("render_pool_review: cannot make %s (%s)" % [out_dir, error_string(made)])
				return 1
		_stand_ins()
		if not await _build_stage(Vector2i(WIDTH, 1920)):
			_tear_down()
			return 1
		print("render_pool_review: settling the pile")
		await _settle_pile()
		print("render_pool_review: the 11 scenes")
		var sheet: Array[Image] = []
		for scene: Array in SCENES:
			var image: Image = await _scene_shot(str(scene[0]), str(scene[1]), int(scene[2]), "cs_classic",
				"scene_%s_1080x1920.png" % scene[0])
			sheet.append(image)
		_save(_contact_sheet(sheet), "contact_sheet.png")
		print("render_pool_review: the 11 empty pools")
		var empty: Array[Image] = []
		for scene: Array in SCENES:
			empty.append(await _empty_shot(str(scene[1]), int(scene[2])))
		_save(_contact_sheet(empty), "empty_sheet.png")
		await _resize(2640)
		await _scene_shot("standard", "pt_classic", 0, "cs_classic", "standard_1080x2640.png")
		_stage.size = Vector2i(1440, 1920)
		await _frames(SETTLE_FRAMES)
		await _scene_shot("standard", "pt_classic", 0, "cs_classic", "standard_1440x1920.png")
		await _resize(1920)
		for tier: int in [6, 8]:
			for set_id: String in SETS:
				await _scene_shot(str(SCENES[tier][0]), "pt_classic", tier, set_id, "pile_%s_%s.png" % [SCENES[tier][0], set_id])
		print("render_pool_review: motion strip")
		await _motion_strip()
		print("render_pool_review: tray")
		await _tray_shots()
		print("render_pool_review: perf")
		var perf: String = await _perf()
		print("render_pool_review: Shop and Skins")
		await _screens()
		_tear_down()
		_drop_store()
		if capture:
			var file: FileAccess = FileAccess.open(out_dir.path_join("perf.txt"), FileAccess.WRITE)
			if file != null:
				file.store_string(perf)
				file.close()
		print(perf)
		if written.size() != SHOTS_EXPECTED:
			push_error("render_pool_review: %d of %d PNG written" % [written.size(), SHOTS_EXPECTED])
			errors += 1
		print("render_pool_review: %d of %d PNG written to %s, %d error(s)" % [written.size(), SHOTS_EXPECTED, out_dir, errors])
		return 1 if errors > 0 else 0

	func _background() -> PoolBackground:
		return _game.get_node("%PoolBackground") as PoolBackground

	## Prepares the game with `set_id` and `theme_id`, shows tier `tier` (0: the theme's scene), places the pile,
	## motion off (a still frame), and saves the stage. Returns the frame.
	func _scene_shot(_id: String, theme_id: String, tier: int, set_id: String, file_name: String) -> Image:
		_prepare(set_id, theme_id)
		if tier > 0:
			_background().set_tier(tier)
		_background().reduce_motion = true
		_place_pile()
		await _frames(SETTLE_FRAMES)
		var image: Image = await _grab(_stage)
		_save(image, file_name)
		return image

	## The scene of `theme_id` / `tier` with no piece (so the plants can be judged), motion off. Not saved alone:
	## it goes on empty_sheet.png.
	func _empty_shot(theme_id: String, tier: int) -> Image:
		_prepare("cs_classic", theme_id)
		if tier > 0:
			_background().set_tier(tier)
		_background().reduce_motion = true
		await _frames(SETTLE_FRAMES)
		return await _grab(_stage)

	func _contact_sheet(images: Array[Image]) -> Image:
		if not capture:
			return null
		var rows: int = ceili(float(images.size()) / float(SHEET_COLUMNS))
		var sheet: Image = Image.create_empty(SHEET_COLUMNS * SHEET_CELL.x, rows * SHEET_CELL.y, false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0.1, 0.1, 0.12))
		for index: int in images.size():
			if images[index] == null:
				continue
			var cell: Image = images[index].duplicate() as Image
			cell.convert(Image.FORMAT_RGBA8)
			cell.resize(SHEET_CELL.x, SHEET_CELL.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(cell, Rect2i(Vector2i.ZERO, SHEET_CELL), Vector2i((index % SHEET_COLUMNS) * SHEET_CELL.x,
				(index / SHEET_COLUMNS) * SHEET_CELL.y))
		return sheet

	## Shot 4: the standard scene with motion on and a swimmer crossing, STRIP_FRAMES frames STRIP_GAP_S apart.
	func _motion_strip() -> void:
		_prepare("cs_classic", "pt_classic")
		_place_pile()
		var bg: PoolBackground = _background()
		bg.reduce_motion = false
		bg.rng.seed = 260
		bg.spawn_swimmer_now()
		var frames: Array[Image] = []
		for index: int in STRIP_FRAMES:
			if index > 0:
				await tree.create_timer(STRIP_GAP_S).timeout
			frames.append(await _grab(_stage))
		if not capture:
			_save(null, "motion_strip_standard.png")
			return
		var w: int = frames[0].get_width() / 2
		var h: int = frames[0].get_height() / 2
		var strip: Image = Image.create_empty(w * STRIP_FRAMES, h, false, Image.FORMAT_RGBA8)
		for index: int in frames.size():
			var frame: Image = frames[index].duplicate() as Image
			frame.convert(Image.FORMAT_RGBA8)
			frame.resize(w, h, Image.INTERPOLATE_LANCZOS)
			strip.blit_rect(frame, Rect2i(0, 0, w, h), Vector2i(index * w, 0))
		_save(strip, "motion_strip_standard.png")
		bg.reduce_motion = true

	## Shot 5: the HUD's power-up fan closed and open over the standard scene.
	func _tray_shots() -> void:
		_prepare("cs_classic", "pt_classic")
		_place_pile()
		await _frames(SETTLE_FRAMES)
		await _save_stage("tray_closed.png")
		# The game is prepared, never in play, so its tray is off and the fan would not open: switch the tray on for
		# the shot (as render_phase4.gd's hud_fan_armed sees it in play), then off again.
		_game.power_ups.set_enabled(true)
		_hud.open_fan()
		await tree.create_timer(SCREEN_WAIT_S).timeout
		if not _hud.fan_open():
			push_error("render_pool_review: the power-up fan did not open")
			errors += 1
		await _save_stage("tray_open.png")
		_hud.close_fan()
		_game.power_ups.set_enabled(false)
		await _frames(SETTLE_FRAMES)

	## Shot 5: the Shop and the Skins screen with each pool theme selected, each in its own 1080 x 1920 viewport.
	func _screens() -> void:
		var economy: Economy = Economy.new(_store, _balance)
		var shop: Control = await _screen_stage("res://scenes/ui/shop/shop.tscn")
		if shop != null:
			shop.call("setup", economy)
			shop.call("open")
			await tree.create_timer(SCREEN_WAIT_S).timeout
			_save(await _grab(shop.get_parent() as SubViewport), "shop.png")
			_drop_screen(shop)
		for theme_id: String in THEMES:
			var skins: Control = await _screen_stage("res://scenes/ui/skins/skins.tscn")
			if skins == null:
				continue
			skins.call("setup", economy)
			skins.call("open")
			skins.call("select_category", SkinCatalog.CATEGORY_POOL_THEME)
			skins.call("select_skin", theme_id)
			await tree.create_timer(SCREEN_WAIT_S).timeout
			_save(await _grab(skins.get_parent() as SubViewport), "skins_%s.png" % theme_id)
			_drop_screen(skins)

	func _screen_stage(path: String) -> Control:
		var scene: PackedScene = load(path) as PackedScene
		if scene == null:
			push_error("render_pool_review: %s did not load" % path)
			errors += 1
			return null
		var view: SubViewport = SubViewport.new()
		view.size = Vector2i(WIDTH, 1920)
		view.transparent_bg = false
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		tree.root.add_child(view)
		var screen: Control = scene.instantiate() as Control
		# The screens anchor to the full rect, so they fill the viewport themselves.
		view.add_child(screen)
		await _frames(SETTLE_FRAMES)
		return screen

	func _drop_screen(screen: Control) -> void:
		var view: Node = screen.get_parent()
		tree.root.remove_child(view)
		view.free()

	## Draw calls, texture memory and frame time of the standard scene with the full pile, and the switch time.
	func _perf() -> String:
		_prepare("cs_classic", "pt_classic")
		_place_pile()
		_background().reduce_motion = false
		await _frames(SETTLE_FRAMES)
		var started: int = Time.get_ticks_usec()
		await _frames(PERF_FRAMES)
		var frame_ms: float = float(Time.get_ticks_usec() - started) / 1000.0 / float(PERF_FRAMES)
		if capture:
			await RenderingServer.frame_post_draw
		var draws: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var objects: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
		var texture_mb: float = float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)) / 1048576.0
		var video_mb: float = float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)) / 1048576.0
		var switch_started: int = Time.get_ticks_usec()
		_background().set_tier(8)
		var switch_ms: float = float(Time.get_ticks_usec() - switch_started) / 1000.0
		await _frames(2)
		_background().set_tier(0)
		return ("SOU-260 perf, standard scene, full pile (%d pieces), 1080 x 1920, motion on:\n"
			+ "  draw calls in frame: %d\n  objects in frame: %d\n  texture memory: %.1f MB\n  video memory: %.1f MB\n"
			+ "  mean frame time over %d frames: %.2f ms (vsync may cap it)\n  scene switch standard -> Abyss Gate: %.2f ms\n") % [
			FULL_PILE.size(), draws, objects, texture_mb, video_mb, PERF_FRAMES, frame_ms, switch_ms]
