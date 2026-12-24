extends SceneTree
## The SOU-264 review renderer (phase4-effects.md parts 3 and 10, Phase 4 B5): the four painted merge effects of the
## Skins in the real game scene with its HUD and a full pile, the Skins screen's Effects tab and previews, the Ocean
## Book toast's sparkles and the coin sparkles of Game Over's and the level results' count-up. It builds on the
## SOU-262 renderer (tools/render_events_review.gd, its off-screen stage and full pile). It needs a window:
##
##   godot --path . --audio-driver Dummy --fixed-fps 60 --script res://tools/render_b5_review.gd -- art_src/review/SOU-264
##
## It writes into the folder and nothing else that stays (in-memory settings and progress; the game is prepared,
## never in play, never ended). About a minute. Exit code 0 when every file was written, 1 otherwise, 2 for a bad
## argument.
##
## Written (1080 x 1920):
##   1. merge_<effect>.png             a merge of the effect at a Pufferfish of the full pile (the film's merge point):
##                                     rows standard, Kelp Reef, Abyss Gate; columns MOMENTS (shares of the effect's own
##                                     lifetime), each cell CROP px around the merge point
##      frames/<effect>/NNN.jpg        the same merge on standard at 60 fps from its first frame to its end, CROP px
##   2. skins_effects.png              the Skins screen, the Effects tab, every card (all owned, Classic equipped)
##      preview_<effect>.png           the Skins screen with that effect selected, its preview PREVIEW_AT of its lifetime
##                                     after the merge (Classic too)
##   3. toast_<t>.png                  the Ocean Book toast at TOAST_TIMES s after it appeared (its 6 sparkles)
##      toast_closeup_2x.png           the toast at CLOSEUP_TOAST_AT s, CLOSEUP_PAD px around it, 2x
##      game_over_<n>.png              Game Over's coin count-up of OVER_COINS at COUNT_MOMENTS of its length
##      coin_row_closeup_2x.png        Game Over's coin row at the second moment, CLOSEUP_PAD px around it, 2x
##      level_clear_<n>.png            the level results' count-up of WIN_COINS at COUNT_MOMENTS of its length
##   4. perf.txt                       draw calls (RenderingServer.get_rendering_info), objects and the mean frame time
##                                     with the full pile and no effect, then at the peak of a merge (PEAK_AT s, every
##                                     particle alive) with Classic and with each effect
##   index.txt                         what each file shows
##
## Every clock is driven here (the effects' `advance_fx`, the UI tweens paused and stepped with `custom_step`), so
## every frame is the same on every run; Reduce Motion is off; the pool background is still.

const OUT_ARG_HELP: String = "usage: godot --path . --audio-driver Dummy --fixed-fps 60 --script res://tools/render_b5_review.gd -- <out_dir>"


func _initialize() -> void:
	_main()


func _main() -> void:
	await process_frame
	var folder: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if not arg.strip_edges().is_empty() and folder.is_empty():
			folder = arg.strip_edges()
	if folder.is_empty():
		push_error("render_b5_review: the output folder is missing. " + OUT_ARG_HELP)
		quit(2)
		return
	var job: B5Review = B5Review.new(self, B5Review.resolve_out_dir(folder))
	quit(await job.run_b5())


class B5Review:
	extends "res://tools/render_events_review.gd".Review

	const EFFECTS: Array[String] = ["fx_sparkle_burst", "fx_confetti_pop", "fx_pearl_shimmer", "fx_tide_ribbons"]
	const CLASSIC_FX: String = "fx_classic"
	## The sheets' scenes: [name, tier (0: standard)].
	const MERGE_SCENES: Array[Array] = [["standard", 0], ["kelp_reef", 5], ["abyss_gate", 8]]
	## The 6 moments of a sheet, as shares of the effect's lifetime (fade_start is 0.7).
	const MOMENTS: Array[float] = [0.0, 0.1, 0.25, 0.45, 0.7, 0.9]
	const CROP: int = 540
	const JPG_QUALITY: float = 0.92
	## The merge point: the film's (a Pufferfish in the left half of the pile).
	const MERGE_CREATURE: String = "puffer"
	## Every particle of every effect is alive here (its first frame is at 0).
	const PEAK_AT: float = 0.05
	const PREVIEW_AT: float = 0.25
	const TOAST_SIZE: int = 4
	const TOAST_TIMES: Array[float] = [0.1, 0.2, 0.3]
	const OVER_COINS: int = 64
	const WIN_COINS: int = 85
	const COUNT_MOMENTS: Array[float] = [0.3, 0.6, 0.9]
	const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
	const OVER_SCENE: String = "res://scenes/ui/game_over/game_over.tscn"
	const WIN_SCENE: String = "res://scenes/ui/level_result/level_win.tscn"
	const BACKGROUND_SCENE: String = "res://scenes/ui/background/background.tscn"
	const RESULT_KIT_SCRIPT: String = "res://scripts/ui/game_over/result_kit.gd"
	const MEMORY_DIR: String = "user://render_b5_review_memory/"
	const CATEGORY_EFFECTS: String = "merge_effect"
	const TOAST_SPARKLE_TAG: StringName = &"toast_sparkles"
	const COIN_SPARKLE_TAG: StringName = &"coin_sparkles"
	const UI_SETTLE_FRAMES: int = 40
	## The close-ups (Board 2026-12-24): the toast at CLOSEUP_TOAST_AT s and Game Over's coin row at the
	## second count moment, CLOSEUP_PAD px around them, CLOSEUP_SCALE times larger.
	const CLOSEUP_TOAST_AT: float = 0.2
	const CLOSEUP_PAD: float = 110.0
	const CLOSEUP_SCALE: int = 2

	var _b5_index: PackedStringArray = []
	var _jpgs: int = 0

	func expected_b5_count() -> int:
		return EFFECTS.size() + 1 + EFFECTS.size() + 1 + TOAST_TIMES.size() + 2 * COUNT_MOMENTS.size() + 2

	## `rect` (viewport pixels) of the last frame of `viewport`, CLOSEUP_SCALE times larger (nearest: the pixels as drawn).
	func _save_closeup(viewport: SubViewport, rect: Rect2, file_name: String) -> void:
		await _frames(1)
		var image: Image = await _grab(viewport)
		if image != null:
			var region: Rect2i = Rect2i(rect.position.floor(), rect.size.ceil()).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
			image = image.get_region(region)
			image.resize(region.size.x * CLOSEUP_SCALE, region.size.y * CLOSEUP_SCALE, Image.INTERPOLATE_NEAREST)
		_save(image, file_name)

	## `control`'s rectangle in its viewport's pixels.
	static func _view_rect(control: Control) -> Rect2:
		return control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)

	func run_b5() -> int:
		if capture:
			var made: Error = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
			if made != OK:
				push_error("render_b5_review: cannot make %s (%s)" % [out_dir, error_string(made)])
				return 1
		_stand_ins()
		if not await _build_stage(Vector2i(WIDTH, 1920)):
			_tear_down()
			return 1
		print("render_b5_review: settling the pile")
		var scale_before: float = Engine.time_scale
		Engine.time_scale = SETTLE_TIME_SCALE
		await _settle_pile()
		Engine.time_scale = scale_before
		var expected_jpgs: int = 0
		for fx_id: String in EFFECTS:
			print("render_b5_review: ", fx_id)
			await _merge_sheet(fx_id)
			expected_jpgs += await _merge_frames(fx_id)
		print("render_b5_review: the toast")
		await _toast_shots()
		print("render_b5_review: perf")
		var perf: String = await _b5_perf()
		_tear_down()
		print("render_b5_review: the Skins screen")
		await _skins_shots()
		print("render_b5_review: the count-ups")
		await _count_shots(false)
		await _count_shots(true)
		if capture:
			_write_text("perf.txt", perf)
			_write_text("index.txt", "\n".join(_b5_index) + "\n")
		print(perf)
		var expected: int = expected_b5_count()
		if written.size() != expected:
			push_error("render_b5_review: %d of %d PNG written" % [written.size(), expected])
			errors += 1
		if capture and _jpgs != expected_jpgs:
			push_error("render_b5_review: %d of %d frames written" % [_jpgs, expected_jpgs])
			errors += 1
		print("render_b5_review: %d of %d PNG and %d frames written to %s, %d error(s)" % [written.size(), expected,
			_jpgs, out_dir, errors])
		return 1 if errors > 0 else 0

	# --- 1. The merges --------------------------------------------------------------------------

	## The standard scene (or `tier`) with the full pile and `fx_id` equipped on the game's Effects (frozen clock).
	func _fx_scene(fx_id: String, tier: int) -> Array[Piece]:
		var placed: Array[Piece] = _scene(tier)
		var effects: Effects = _game._effects
		effects.reduce_motion = false
		effects.set_merge_effect(fx_id, _store.skin_catalog())
		effects.set_process(false)
		if fx_id != CLASSIC_FX and not effects.is_skinned():
			push_error("render_b5_review: %s is not drawn (art or data missing)" % fx_id)
			errors += 1
		return placed

	## The merge point and radius: a Pufferfish in the left half, else the piece nearest the middle.
	func _merge_point(placed: Array[Piece]) -> Array:
		var best: Piece = null
		for piece: Piece in placed:
			if not is_instance_valid(piece) or piece.is_special():
				continue
			if _balance.creature_id(piece.size) == MERGE_CREATURE and piece.position.x < float(WIDTH) * 0.5:
				best = piece
				break
			if best == null or absf(piece.position.x - float(WIDTH) * 0.5) < absf(best.position.x - float(WIDTH) * 0.5):
				best = piece
		if best == null:
			return [Vector2(540.0, 1300.0), 60.0]
		return [best.position, best.radius_px]

	func _crop_rect(at: Vector2) -> Rect2i:
		var x: int = clampi(int(at.x) - CROP / 2, 0, WIDTH - CROP)
		var y: int = clampi(int(at.y) - CROP / 2, 0, 1920 - CROP)
		return Rect2i(x, y, CROP, CROP)

	func _cropped(image: Image, at: Vector2) -> Image:
		if image == null or image.is_empty():
			return null
		return image.get_region(_crop_rect(at).intersection(Rect2i(Vector2i.ZERO, image.get_size())))

	func _merge_sheet(fx_id: String) -> void:
		var cells: Array[Image] = []
		for scene: Array in MERGE_SCENES:
			var placed: Array[Piece] = _fx_scene(fx_id, int(scene[1]))
			var point: Array = _merge_point(placed)
			var effects: Effects = _game._effects
			await _frames(SETTLE_FRAMES)
			var lifetime: float = effects.effect_profile().lifetime if effects.effect_profile() != null else 0.6
			effects.merge_splash(point[0], point[1])
			var clock: float = 0.0
			for share: float in MOMENTS:
				var t: float = share * lifetime
				if t > clock:
					effects.advance_fx(t - clock)
					clock = t
				await _frames(1)
				cells.append(_cropped(await _grab(_stage), point[0]))
			effects.advance_fx(2.0)
			_release_views()
		var file_name: String = "merge_%s.png" % fx_id
		_save(_grid(cells, MOMENTS.size()), file_name)
		var scene_names: PackedStringArray = []
		for scene: Array in MERGE_SCENES:
			scene_names.append(str(scene[0]))
		_b5_index.append("%s: a merge of %s at the film's merge point (a %s); rows %s; columns at %s of its lifetime; %d px around the merge point" % [
			file_name, fx_id, MERGE_CREATURE, ", ".join(scene_names), MOMENTS, CROP])

	## The merge on standard at 60 fps, every frame from the first to the end. Returns the frames it should write.
	func _merge_frames(fx_id: String) -> int:
		var placed: Array[Piece] = _fx_scene(fx_id, 0)
		var point: Array = _merge_point(placed)
		var effects: Effects = _game._effects
		await _frames(SETTLE_FRAMES)
		var lifetime: float = effects.effect_profile().lifetime if effects.effect_profile() != null else 0.6
		var count: int = ceili(lifetime * FRAME_HZ) + 6
		var folder: String = out_dir.path_join("frames/" + fx_id)
		if capture:
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
		effects.merge_splash(point[0], point[1])
		for index: int in count:
			if index > 0:
				effects.advance_fx(1.0 / FRAME_HZ)
			await _frames(1)
			var image: Image = _cropped(await _grab(_stage), point[0])
			if not capture:
				continue
			if image == null:
				push_error("render_b5_review: no frame %d of %s (run it with a window)" % [index, fx_id])
				errors += 1
				continue
			image.convert(Image.FORMAT_RGB8)
			var err: Error = image.save_jpg(ProjectSettings.globalize_path(folder.path_join("%03d.jpg" % index)), JPG_QUALITY)
			if err != OK:
				push_error("render_b5_review: cannot write a frame of %s (%s)" % [fx_id, error_string(err)])
				errors += 1
			else:
				_jpgs += 1
		effects.advance_fx(2.0)
		_release_views()
		_b5_index.append("frames/%s/NNN.jpg: the merge on standard at %d fps, %d frames from its first frame (lifetime %.1f s), %d px" % [
			fx_id, int(FRAME_HZ), count, lifetime, CROP])
		return count

	func _grid(images: Array[Image], columns: int) -> Image:
		if not capture:
			return null
		var rows: int = ceili(float(images.size()) / float(columns))
		var sheet: Image = Image.create_empty(columns * CROP, rows * CROP, false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0.1, 0.1, 0.12))
		for index: int in images.size():
			if images[index] == null:
				continue
			var cell: Image = images[index].duplicate() as Image
			cell.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), Vector2i((index % columns) * CROP, (index / columns) * CROP))
		return sheet

	# --- 3. The toast (on the game's HUD) ---------------------------------------------------------

	func _toast_shots() -> void:
		_scene()
		_hud.reduce_motion = false
		if not bool(_hud.show_book_toast(TOAST_SIZE)):
			push_error("render_b5_review: the HUD did not show the Book toast")
			errors += 1
			_release_views()
			return
		var tweens: Array[Tween] = []
		var toast_tween: Variant = _hud.get("_toast_tween")
		if toast_tween is Tween:
			tweens.append(toast_tween as Tween)
		var kit: GDScript = load(RESULT_KIT_SCRIPT) as GDScript
		for spray: Variant in kit.call("sprays", _hud, TOAST_SPARKLE_TAG):
			var tween: Variant = (spray as Node).get_meta("tween", null)
			if tween is Tween:
				tweens.append(tween as Tween)
		for tween: Tween in tweens:
			tween.pause()
		var clock: float = 0.0
		for t: float in TOAST_TIMES:
			while clock < t - 0.0001:
				for tween: Tween in tweens:
					if tween.is_valid():
						tween.custom_step(1.0 / FRAME_HZ)
				clock += 1.0 / FRAME_HZ
			await _frames(1)
			var file_name: String = "toast_%.1f.png" % t
			await _save_stage(file_name)
			_b5_index.append("%s: the Ocean Book toast (creature %d) %.1f s after it appeared, its 6 sparkles" % [file_name, TOAST_SIZE, t])
			if is_equal_approx(t, CLOSEUP_TOAST_AT):
				var toast: Variant = _hud.call("toast_slot_child")
				if toast is Control:
					await _save_closeup(_stage, _view_rect(toast as Control).grow(CLOSEUP_PAD), "toast_closeup_2x.png")
				else:
					push_error("render_b5_review: no toast for the close-up")
					errors += 1
				_b5_index.append("toast_closeup_2x.png: the toast at %.1f s, %d px around it, 2x (nearest)" % [t, int(CLOSEUP_PAD)])
		for tween: Tween in tweens:
			if tween.is_valid():
				tween.custom_step(2.0)
		_hud.clear_toast()
		_release_views()

	# --- 4. Perf ------------------------------------------------------------------------------------

	func _b5_perf() -> String:
		var text: String = "SOU-264 perf, standard scene, full pile (%d pieces), 1080 x 1920, motion on (vsync may cap the frame time):\n" % FULL_PILE.size()
		_fx_scene(CLASSIC_FX, 0)
		text += await _measure("no merge")
		for fx_id: String in [CLASSIC_FX] + EFFECTS:
			var placed: Array[Piece] = _fx_scene(fx_id, 0)
			var point: Array = _merge_point(placed)
			var effects: Effects = _game._effects
			effects.merge_splash(point[0], point[1])
			effects.advance_fx(PEAK_AT)
			var count: int = effects.fx_particles().size() + effects.classic_particles().size()
			text += await _measure("merge peak %s (%d particles, %.2f s)" % [fx_id, count, PEAK_AT])
			effects.advance_fx(2.0)
			_release_views()
		text += "The textures and node counts per effect are those of main (2 textures of 128 px each, the same particle counts); only the pixels changed (and mipmaps).\n"
		return text

	# --- 2. The Skins screen --------------------------------------------------------------------------

	func _skins_shots() -> void:
		var viewport: SubViewport = _ui_viewport()
		var store: ProgressStore = MemoryStore.new(_balance, MEMORY_DIR + "skins.cfg")
		store.starter_granted = true
		store.coins = 2450
		store.own_all_skins()
		store.unlock_all_earned_skins("2026-12-10")
		var economy: Economy = Economy.new(store, _balance)
		var settings: SettingsStore = SettingsStore.new()
		settings.path = MEMORY_DIR + "settings.cfg"
		var ui: Variant = (load(UI_SCENE) as PackedScene).instantiate()
		ui.setup(settings, null, economy)
		viewport.add_child(ui)
		await _frames(1)
		var screen: Variant = ui.skins_screen
		screen.set_insets(0.0, 0.0)
		ui.open_skins()
		screen.set_reduce_motion(false)
		screen.select_category(CATEGORY_EFFECTS)
		await _frames(UI_SETTLE_FRAMES)
		await tree.create_timer(0.5).timeout
		await _save_view(viewport, "skins_effects.png")
		_b5_index.append("skins_effects.png: the Skins screen, the Effects tab, every card (all owned, Classic equipped)")
		for fx_id: String in [CLASSIC_FX] + EFFECTS:
			screen.select_skin(fx_id)
			await _frames(UI_SETTLE_FRAMES)
			var preview: Variant = screen.preview()
			preview.replay()
			var replay: Variant = preview.get("_replay")
			if replay is Tween:
				(replay as Tween).pause()
			var effects: Variant = preview.effects()
			if effects == null:
				push_error("render_b5_review: no preview effect for %s" % fx_id)
				errors += 1
				continue
			effects.set_process(false)
			var profile: Variant = effects.effect_profile()
			var lifetime: float = float(profile.lifetime) if profile != null else 0.6
			effects.advance_fx(PREVIEW_AT * lifetime)
			await _frames(20)
			var file_name: String = "preview_%s.png" % fx_id
			await _save_view(viewport, file_name)
			_b5_index.append("%s: the Skins screen with %s selected, its preview %.2f of its lifetime after the merge" % [file_name, fx_id, PREVIEW_AT])
			effects.advance_fx(2.0)
			effects.set_process(true)
		viewport.remove_child(ui)
		ui.free()
		tree.root.remove_child(viewport)
		viewport.free()
		await _frames(1)

	# --- 3. The count-ups -----------------------------------------------------------------------------

	func _count_shots(level: bool) -> void:
		var viewport: SubViewport = _ui_viewport()
		var store: ProgressStore = MemoryStore.new(_balance, MEMORY_DIR + "count.cfg")
		store.starter_granted = true
		store.coins = 2450
		var economy: Economy = Economy.new(store, _balance)
		var stub: AdServiceDebugStub = AdServiceDebugStub.new()
		stub.set_mode(AdServiceDebugStub.Mode.UNAVAILABLE)
		AdService.set_shared(stub)
		AdOffers.set_shared(AdOffers.new(stub, economy, _balance))
		var background: Node = (load(BACKGROUND_SCENE) as PackedScene).instantiate()
		viewport.add_child(background)
		var screen: Variant = (load(WIN_SCENE if level else OVER_SCENE) as PackedScene).instantiate()
		viewport.add_child(screen)
		await _frames(1)
		screen.set_insets(0.0, 0.0)
		screen.set("follow_system_motion", false)
		var coins: int = WIN_COINS if level else OVER_COINS
		var count: Variant = null
		if level:
			screen.set("reduce_motion", false)
			screen.show_win("3-5", 7, 0, coins, 0, 7, 2495)
			var sequence: Variant = screen.get("_sequence")
			if sequence is Tween:
				(sequence as Tween).pause()
				var guard: int = 0
				while (sequence as Tween).is_valid() and not (screen.get("_coin_tween") is Tween and (screen.get("_coin_tween") as Tween).is_valid()) and guard < 600:
					(sequence as Tween).custom_step(1.0 / FRAME_HZ)
					guard += 1
		else:
			# Opened without the celebration (its own clock), then the count-up on this tool's clock.
			screen.set("reduce_motion", true)
			screen.show_result(48210, 50000, 9, false)
			screen.set("reduce_motion", false)
			screen.show_coins(coins, 2450, true)
		count = screen.get("_coin_tween")
		if not count is Tween or not (count as Tween).is_valid():
			push_error("render_b5_review: the %s count-up did not start" % ("level" if level else "Game Over"))
			errors += 1
		else:
			(count as Tween).pause()
		var seconds: float = clampf(_balance.get_float("coin_countup_per_coin_s") * float(coins),
			_balance.get_float("coin_countup_min_s"), _balance.get_float("coin_countup_max_s"))
		var kit: GDScript = load(RESULT_KIT_SCRIPT) as GDScript
		var known: Array[Tween] = []
		var clock: float = 0.0
		var shot: int = 0
		for share: float in COUNT_MOMENTS:
			var t: float = share * seconds
			while clock < t - 0.0001:
				if count is Tween and (count as Tween).is_valid():
					(count as Tween).custom_step(1.0 / FRAME_HZ)
				for spray: Variant in kit.call("sprays", screen, COIN_SPARKLE_TAG):
					var tween: Variant = (spray as Node).get_meta("tween", null)
					if tween is Tween and not known.has(tween):
						(tween as Tween).pause()
						known.append(tween as Tween)
				for tween: Tween in known:
					if tween.is_valid():
						tween.custom_step(1.0 / FRAME_HZ)
				clock += 1.0 / FRAME_HZ
				await _frames(1)
			shot += 1
			var file_name: String = "%s_%d.png" % ["level_clear" if level else "game_over", shot]
			await _save_view(viewport, file_name)
			_b5_index.append("%s: the %s coin count-up of %d at %.2f s of %.2f s (%s)" % [file_name, "level results'" if level else "Game Over's",
				coins, t, seconds, screen.call("coin_text") if screen.has_method("coin_text") else ""])
			if not level and shot == 2:
				var icon: Variant = screen.get("_coin_icon")
				var label: Variant = screen.get("_coin_label")
				if icon is Control and label is Control:
					var row: Rect2 = _view_rect(icon as Control).merge(_view_rect(label as Control))
					await _save_closeup(viewport, row.grow(CLOSEUP_PAD), "coin_row_closeup_2x.png")
				else:
					push_error("render_b5_review: no coin row for the close-up")
					errors += 1
				_b5_index.append("coin_row_closeup_2x.png: Game Over's coin row at %.2f s, %d px around it, 2x (nearest)" % [t, int(CLOSEUP_PAD)])
		screen.close()
		viewport.remove_child(screen)
		screen.free()
		viewport.remove_child(background)
		background.free()
		tree.root.remove_child(viewport)
		viewport.free()
		AdService.set_shared(null)
		AdOffers.set_shared(null)
		await _frames(1)

	func _ui_viewport() -> SubViewport:
		var viewport: SubViewport = SubViewport.new()
		viewport.size = Vector2i(WIDTH, 1920)
		viewport.disable_3d = true
		viewport.transparent_bg = false
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		tree.root.add_child(viewport)
		return viewport

	func _save_view(viewport: SubViewport, file_name: String) -> void:
		await _frames(1)
		_save(await _grab(viewport), file_name)


## A progress store that keeps everything in memory: `save()` writes nothing (the folder is never made).
class MemoryStore:
	extends ProgressStore

	func save() -> Error:
		return OK
