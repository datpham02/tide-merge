extends SceneTree
## The SOU-262 review renderer (phase4-effects.md 8.1 to 8.4): the hungry shark's bite, the painted current, the
## bloom and slack water in the real game scene with its HUD and a full pile, in an off-screen viewport (the
## machinery of tools/render_skin_evidence.gd, as tools/render_pool_review.gd uses it). It needs a window:
##
##   godot --path . --audio-driver Dummy --script res://tools/render_events_review.gd -- art_src/review/SOU-262
##   godot --path . --audio-driver Dummy --script res://tools/render_events_review.gd -- art_src/review/SOU-262 --frames
##
## It writes into the folder and nothing else that stays (in-memory settings and progress; the game is prepared,
## never in play, never ended). Exit code 0 when every file was written, 1 otherwise, 2 for a bad argument.
##
## Written (1080 x 1920, the standard scene unless named):
##   1. bite_left.png, bite_right.png  the bite on a Clownfish of the full pile as KEY_TIMES (10 frames, s from the
##                                     bite) on one sheet (5 x 2, left to right, top to bottom), the shark entering
##                                     from the left wall, then from the right wall
##      bite_wall.png, bite_floor.png  the same for the biteable pile piece nearest a wall, and for a biteable
##                                     creature put on the floor in place of the pile's lowest piece
##   2. with --frames: frames/visit_0000.jpg ...  the whole visit from the left (warning, bite, leave and the last
##                                     burp) at 60 fps, 720 px wide
##   3. current_<scene>_<right|left>.png  the gust 0.6 s in (after the surge), strength 2, on standard, Shallows,
##                                     Kelp Reef and Abyss Gate, pushing right and left
##      bloom.png, bloom_merge.png     the bloom at full presence; and a bloom merge 0.15 s in (the doubled pop and
##                                     the golden pop of 8 sparkles)
##      slack.png                      slack water at full calm (the calm line and the 5 glints)
##   4. perf.txt                       draw calls (RenderingServer.get_rendering_info), objects and the mean frame
##                                     time over PERF_FRAMES frames for the standard scene with the full pile and no
##                                     event, then at the peak of each event (the frame held there)
##   index.txt                         what each file shows and the sheets' times
##
## The events' clocks are driven by this tool (`advance`), not by the frame rate, so every frame is the same on
## every run; Reduce Motion is off; the pool background is still (its own Reduce Motion) so only the events move.
## The pile settles once (physics sped up) and is placed frozen in every shot.

const OUT_ARG_HELP: String = "usage: godot --path . --audio-driver Dummy --script res://tools/render_events_review.gd -- <out_dir> [--frames]"


func _initialize() -> void:
	_main()


func _main() -> void:
	await process_frame
	var folder: String = ""
	var frames: bool = false
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--frames":
			frames = true
		elif not arg.strip_edges().is_empty() and folder.is_empty():
			folder = arg.strip_edges()
	if folder.is_empty():
		push_error("render_events_review: the output folder is missing. " + OUT_ARG_HELP)
		quit(2)
		return
	var job: Review = Review.new(self, Review.resolve_out_dir(folder))
	job.frames = frames
	quit(await job.run_review())


class Review:
	extends "res://tools/render_skin_evidence.gd".Evidence

	## The full pile of tools/render_pool_review.gd: sizes largest first and their x (fractions of the width).
	const FULL_PILE: Array[Array] = [
		[10, 0.25], [9, 0.75], [8, 0.5], [8, 0.12], [7, 0.88], [7, 0.4], [6, 0.62], [6, 0.2], [5, 0.8], [5, 0.5],
		[4, 0.3], [4, 0.7], [3, 0.1], [3, 0.9], [3, 0.55], [2, 0.35], [2, 0.65], [1, 0.45], [1, 0.15], [1, 0.85],
	]
	## The current's scenes: [file id, tier (0: standard)].
	const CURRENT_SCENES: Array[Array] = [["standard", 0], ["shallows", 1], ["kelp_reef", 5], ["abyss_gate", 8]]
	## The bite's key frames, seconds from the bite: the glide in, following, the dive, the open pop, the creature
	## in the mouth, the snap, the splash, the chew, the swim out (the pose gone at 0.67), leaving.
	const KEY_TIMES: Array[float] = [-2.4, -1.0, -0.12, 0.03, 0.12, 0.15, 0.24, 0.45, 0.70, 0.86]
	const KEY_COLUMNS: int = 5
	const KEY_CELL: Vector2i = Vector2i(360, 640)
	## The visit's frames: from the warning's start to the last burp, at FRAME_HZ, FRAME_WIDTH wide.
	const FRAME_HZ: float = 60.0
	const FRAME_WIDTH: int = 720
	const FRAME_END: float = 1.25
	## `shark_warn_s` (a play timing, data/balance.json).
	const WARNING_S: float = 3.0
	const GUST_STRENGTH: int = 2
	const GUST_AT_S: float = 0.6
	const BLOOM_MERGE_AT_S: float = 0.15
	const PERF_FRAMES: int = 60
	## Physics speed while the pile settles (the drop ticks run faster; nothing is captured then).
	const SETTLE_TIME_SCALE: float = 6.0

	## Write the visit's 60 fps frames too.
	var frames: bool = false
	var _index: PackedStringArray = []

	func _tableau() -> Array[Dictionary]:
		var result: Array[Dictionary] = []
		for entry: Array in FULL_PILE:
			result.append({"code": int(entry[0]), "fx": float(entry[1])})
		return result

	func expected_count() -> int:
		return 4 + CURRENT_SCENES.size() * 2 + 3

	func run_review() -> int:
		if capture:
			var made: Error = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
			if made != OK:
				push_error("render_events_review: cannot make %s (%s)" % [out_dir, error_string(made)])
				return 1
			if frames:
				DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir.path_join("frames")))
		_stand_ins()
		if not await _build_stage(Vector2i(WIDTH, 1920)):
			_tear_down()
			return 1
		print("render_events_review: settling the pile")
		var scale_before: float = Engine.time_scale
		Engine.time_scale = SETTLE_TIME_SCALE
		await _settle_pile()
		Engine.time_scale = scale_before
		print("render_events_review: the bite")
		await _bite_sheet("bite_left.png", -1, "clownfish")
		await _bite_sheet("bite_right.png", 1, "clownfish")
		await _bite_sheet("bite_wall.png", -1, "wall")
		await _bite_sheet("bite_floor.png", -1, "floor")
		var frame_count: int = 0
		if frames:
			print("render_events_review: the visit at 60 fps")
			frame_count = await _visit_frames()
		print("render_events_review: the current")
		for scene: Array in CURRENT_SCENES:
			for direction: int in [1, -1]:
				await _current_shot(str(scene[0]), int(scene[1]), direction)
		print("render_events_review: bloom and slack")
		await _bloom_shots()
		await _slack_shot()
		print("render_events_review: perf")
		var perf: String = await _perf()
		_tear_down()
		if capture:
			_write_text("perf.txt", perf)
			_write_text("index.txt", "\n".join(_index) + "\n")
		print(perf)
		var expected: int = expected_count()
		if written.size() != expected:
			push_error("render_events_review: %d of %d PNG written" % [written.size(), expected])
			errors += 1
		if frames and frame_count != _visit_times().size():
			push_error("render_events_review: %d of %d frames written" % [frame_count, _visit_times().size()])
			errors += 1
		print("render_events_review: %d of %d PNG and %d frames written to %s, %d error(s)" % [written.size(), expected,
			frame_count, out_dir, errors])
		return 1 if errors > 0 else 0

	func _background() -> PoolBackground:
		return _game.get_node("%PoolBackground") as PoolBackground

	## The standard scene (or `tier`) with the full pile, still, every event's view with motion on and driven here.
	func _scene(tier: int = 0) -> Array[Piece]:
		_prepare("cs_classic", "pt_classic")
		if tier > 0:
			_background().set_tier(tier)
		_background().reduce_motion = true
		var placed: Array[Piece] = _place_pile()
		var shark: SharkView = _game.shark_view
		shark.reduce_motion = false
		shark.set_process(false)
		var current: CurrentView = _game.current_view
		current.reduce_motion = false
		current.set_process(false)
		_game._pool_view.reduce_motion = false
		_game._effects.reduce_motion = false
		_game.bloom_view.reduce_motion = false
		return placed

	## Gives every view its own clock back.
	func _release_views() -> void:
		_game.shark_view.set_process(true)
		_game.current_view.set_process(true)
		_game._effects.set_process(true)
		_restore_sources()

	## The pile piece the bite takes, always one the game can bite (size 1 to `shark_target_max_size`): a
	## Clownfish nearest the middle, the one nearest a wall, or (`floor`) one put on the floor by `_floor_target`.
	func _target(placed: Array[Piece], which: String) -> Piece:
		if which == "floor":
			return _floor_target(placed)
		var layout: PoolLayout = _layout()
		var max_size: int = _balance.get_int("shark_target_max_size")
		var best: Piece = null
		var best_score: float = INF
		for piece: Piece in placed:
			if not is_instance_valid(piece) or piece.is_special() or piece.size < 1 or piece.size > max_size:
				continue
			var score: float = INF
			match which:
				"clownfish":
					if _balance.creature_id(piece.size) == "clownfish":
						score = absf(piece.position.x - (layout.left_x + layout.right_x) * 0.5)
				"wall":
					score = minf(piece.position.x - piece.radius_px - layout.left_x, layout.right_x - piece.position.x - piece.radius_px)
			if score < best_score:
				best_score = score
				best = piece
		return best

	## The floor's target: the full pile has only big creatures on the floor, which the shark never bites. So the
	## lowest pile piece is taken out and a `shark_target_max_size` creature is put resting on the floor at its x
	## (frozen like the pile); it is added to `placed`.
	func _floor_target(placed: Array[Piece]) -> Piece:
		var lowest: Piece = null
		for piece: Piece in placed:
			if is_instance_valid(piece) and (lowest == null or piece.position.y > lowest.position.y):
				lowest = piece
		if lowest == null:
			return null
		var layout: PoolLayout = _layout()
		var size: int = _balance.get_int("shark_target_max_size")
		var x: float = lowest.position.x
		placed.erase(lowest)
		_game._remove_piece(lowest)
		var at: Vector2 = Vector2(x, layout.height_to_y(_balance.radius_units(size)))
		var piece: Piece = _game._create_pool_piece(size, at, Vector2.ZERO)
		piece.freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
		piece.freeze = true
		placed.append(piece)
		return piece

	## Runs a visit on `target` from `side` and calls `sink(image, t)` at each of `times` (s from the bite,
	## ascending). The game's own bite handler takes the piece and hands its picture to the view.
	func _visit(target: Piece, side: int, times: Array[float], sink: Callable) -> void:
		var view: SharkView = _game.shark_view
		var bite_s: float = _balance.get_float("shark_bite_s")
		var leave_s: float = _balance.get_float("shark_leave_s")
		view.target_source = func() -> Variant:
			return target if is_instance_valid(target) and not target.is_queued_for_deletion() else null
		view.show_warning(target, side, WARNING_S)
		var events: Array[float] = [0.0, bite_s, bite_s + leave_s]
		var done: Array[bool] = [false, false, false]
		var clock: float = -WARNING_S
		for t: float in times:
			while clock < t - 0.000001:
				var step: float = minf(1.0 / FRAME_HZ, t - clock)
				for index: int in events.size():
					if not done[index] and clock < events[index] and clock + step > events[index]:
						step = events[index] - clock
				view.advance(step)
				clock += step
				for index: int in events.size():
					if not done[index] and clock >= events[index] - 0.000001:
						done[index] = true
						match index:
							0:
								_game._on_shark_bit(target, target.position)
							1:
								view.show_leave(side)
							2:
								view.end_visit()
			await _frames(1)
			sink.call(await _grab(_stage), t)

	func _bite_sheet(file_name: String, side: int, which: String) -> void:
		var placed: Array[Piece] = _scene()
		var target: Piece = _target(placed, which)
		if target == null:
			push_error("render_events_review: no %s target in the pile" % which)
			errors += 1
			return
		if target.size > _balance.get_int("shark_target_max_size"):
			push_error("render_events_review: the %s target (size %d) is not one the shark can bite" % [which, target.size])
			errors += 1
		if which == "floor" and absf(target.position.y + target.radius_px - _layout().floor_y) > 1.0:
			push_error("render_events_review: the floor target does not rest on the floor")
			errors += 1
		await _frames(SETTLE_FRAMES)
		var cells: Array[Image] = []
		await _visit(target, side, KEY_TIMES, func(image: Image, _t: float) -> void: cells.append(image))
		_save(_sheet(cells), file_name)
		_index.append("%s: the bite on the %s (%s), entering from the %s wall; cells left to right, top to bottom, at %s s from the bite" % [
			file_name, _balance.creature_id(target.size) if is_instance_valid(target) else which, which,
			"left" if side < 0 else "right", KEY_TIMES])
		_game.shark_view.clear()
		_release_views()

	func _sheet(images: Array[Image]) -> Image:
		if not capture:
			return null
		var rows: int = ceili(float(images.size()) / float(KEY_COLUMNS))
		var sheet: Image = Image.create_empty(KEY_COLUMNS * KEY_CELL.x, rows * KEY_CELL.y, false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0.1, 0.1, 0.12))
		for index: int in images.size():
			if images[index] == null:
				continue
			var cell: Image = images[index].duplicate() as Image
			cell.convert(Image.FORMAT_RGBA8)
			cell.resize(KEY_CELL.x, KEY_CELL.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(cell, Rect2i(Vector2i.ZERO, KEY_CELL), Vector2i((index % KEY_COLUMNS) * KEY_CELL.x,
				(index / KEY_COLUMNS) * KEY_CELL.y))
		return sheet

	func _visit_times() -> Array[float]:
		var times: Array[float] = []
		var count: int = roundi((WARNING_S + FRAME_END) * FRAME_HZ)
		for index: int in count + 1:
			times.append(-WARNING_S + float(index) / FRAME_HZ)
		return times

	## The whole visit from the left as JPG frames, FRAME_WIDTH wide. Returns how many were written.
	func _visit_frames() -> int:
		var placed: Array[Piece] = _scene()
		var target: Piece = _target(placed, "clownfish")
		if target == null:
			push_error("render_events_review: no clownfish in the pile")
			errors += 1
			return 0
		await _frames(SETTLE_FRAMES)
		var count: Array[int] = [0]
		var sink: Callable = func(image: Image, _t: float) -> void:
			var path: String = out_dir.path_join("frames/visit_%04d.jpg" % count[0])
			count[0] += 1
			if not capture:
				return
			if image == null or image.is_empty():
				push_error("render_events_review: no frame for %s (run it with a window)" % path)
				errors += 1
				count[0] -= 1
				return
			var frame: Image = image.duplicate() as Image
			frame.convert(Image.FORMAT_RGB8)
			frame.resize(FRAME_WIDTH, roundi(float(frame.get_height()) * float(FRAME_WIDTH) / float(frame.get_width())), Image.INTERPOLATE_LANCZOS)
			var err: Error = frame.save_jpg(ProjectSettings.globalize_path(path), 0.9)
			if err != OK:
				push_error("render_events_review: cannot write %s (%s)" % [path, error_string(err)])
				errors += 1
				count[0] -= 1
		await _visit(target, -1, _visit_times(), sink)
		_index.append("frames/visit_NNNN.jpg: the visit from the left at %d fps, %d px wide, frame 0 = the warning's start, the bite at frame %d" % [
			int(FRAME_HZ), FRAME_WIDTH, roundi(WARNING_S * FRAME_HZ)])
		_game.shark_view.clear()
		_release_views()
		return count[0]

	## The gust GUST_AT_S in, after its warning, strength GUST_STRENGTH, pushing `direction`.
	func _current_shot(scene_id: String, tier: int, direction: int) -> void:
		_scene(tier)
		var view: CurrentView = _game.current_view
		_drive_current(view, direction)
		await _frames(SETTLE_FRAMES)
		var file_name: String = "current_%s_%s.png" % [scene_id, "right" if direction > 0 else "left"]
		await _save_stage(file_name)
		_index.append("%s: the current on %s, pushing %s, strength %d, %.1f s into the gust" % [file_name, scene_id,
			"right" if direction > 0 else "left", GUST_STRENGTH, GUST_AT_S])
		view.clear()
		_release_views()

	func _drive_current(view: CurrentView, direction: int) -> void:
		view.show_warning(direction, GUST_STRENGTH)
		for _step: int in roundi(_balance.get_float("current_warn_s") * FRAME_HZ):
			view.advance(1.0 / FRAME_HZ)
		view.show_gust(direction, GUST_STRENGTH)
		for _step: int in roundi(GUST_AT_S * FRAME_HZ):
			view.advance(1.0 / FRAME_HZ)

	func _bloom_shots() -> void:
		var placed: Array[Piece] = _scene()
		_game.bloom_view.presence_source = func() -> float: return 1.0
		for _step: int in 90:
			_game.bloom_view.advance(1.0 / FRAME_HZ)
		await _frames(SETTLE_FRAMES)
		await _save_stage("bloom.png")
		_index.append("bloom.png: the plankton bloom at full presence (the wash and %d motes)" % _game.bloom_view.mote_count())
		var target: Piece = _target(placed, "clownfish")
		var at: Vector2 = target.position if target != null else Vector2(540.0, 1200.0)
		var radius: float = target.radius_px if target != null else 60.0
		var effects: Effects = _game._effects
		effects.set_process(false)
		effects.merge_burst(at, radius)
		effects.score_pop(at, 2 * 4, true)
		effects.golden_pop(at, radius)
		effects.advance_fx(BLOOM_MERGE_AT_S)
		await _frames(2)
		await _save_stage("bloom_merge.png")
		_index.append("bloom_merge.png: a bloom merge %.2f s in: the merge splash, the doubled pop and the golden pop of 8 sparkles" % BLOOM_MERGE_AT_S)
		effects.advance_fx(2.0)
		_release_views()

	func _slack_shot() -> void:
		_scene()
		_game._pool_view.calm_source = func() -> float: return 1.0
		# The glints twinkle on the pool view's own clock; a few frames let it run.
		await _frames(SETTLE_FRAMES + 20)
		await _save_stage("slack.png")
		_index.append("slack.png: slack water at full calm (the calm line, 8 px at 0.8, and the 5 glints)")
		_release_views()

	## Draw calls, objects and mean frame time over PERF_FRAMES of the frame held as it is now.
	func _measure(label: String) -> String:
		await _frames(SETTLE_FRAMES)
		var started: int = Time.get_ticks_usec()
		await _frames(PERF_FRAMES)
		var frame_ms: float = float(Time.get_ticks_usec() - started) / 1000.0 / float(PERF_FRAMES)
		if capture:
			await RenderingServer.frame_post_draw
		var draws: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var objects: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
		return "  %-44s draw calls %4d, objects %4d, mean frame %.2f ms\n" % [label, draws, objects, frame_ms]

	func _perf() -> String:
		var text: String = "SOU-262 perf, standard scene, full pile (%d pieces), 1080 x 1920, motion on (vsync may cap the frame time):\n" % FULL_PILE.size()
		_scene()
		text += await _measure("no event")
		# The bite's peak: the snap's splash, 0.05 s after the snap (ring, strokes, droplets, burps, closed pose).
		var placed: Array[Piece] = _place_pile_again()
		var target: Piece = _target(placed, "clownfish")
		if target != null:
			await _visit(target, -1, [SharkView.SNAP_AT + 0.05], func(_image: Image, _t: float) -> void: pass)
			text += await _measure("shark bite peak (snap + 0.05 s)")
			_game.shark_view.clear()
		# The warning's peak: the swimming shark and the marker.
		placed = _place_pile_again()
		target = _target(placed, "clownfish")
		if target != null:
			_game.shark_view.target_source = func() -> Variant: return target
			_game.shark_view.show_warning(target, -1, WARNING_S)
			for _step: int in 90:
				_game.shark_view.advance(1.0 / FRAME_HZ)
			text += await _measure("shark warning (swimming shark, marker)")
			_game.shark_view.clear()
		_drive_current(_game.current_view, 1)
		for _step: int in roundi((1.0 - GUST_AT_S) * FRAME_HZ):
			_game.current_view.advance(1.0 / FRAME_HZ)
		text += await _measure("current gust (%d streaks)" % _game.current_view.streak_count())
		_game.current_view.clear()
		_game.bloom_view.presence_source = func() -> float: return 1.0
		text += await _measure("bloom (wash, %d motes)" % _game.bloom_view.mote_count())
		var effects: Effects = _game._effects
		effects.set_process(false)
		var at: Vector2 = Vector2(540.0, 1100.0)
		effects.golden_pop(at, 60.0)
		effects.advance_fx(BLOOM_MERGE_AT_S)
		text += await _measure("bloom + golden pop (8 sparkles)")
		effects.advance_fx(2.0)
		effects.set_process(true)
		_game.bloom_view.presence_source = _game.bloom.presence
		_game._pool_view.calm_source = func() -> float: return 1.0
		text += await _measure("slack full calm (5 glints)")
		_release_views()
		return text

	## The pile again on the prepared scene (after a bite took a piece).
	func _place_pile_again() -> Array[Piece]:
		return _scene()

	func _write_text(file_name: String, text: String) -> void:
		var file: FileAccess = FileAccess.open(out_dir.path_join(file_name), FileAccess.WRITE)
		if file == null:
			push_error("render_events_review: cannot write %s" % file_name)
			errors += 1
			return
		file.store_string(text)
		file.close()
