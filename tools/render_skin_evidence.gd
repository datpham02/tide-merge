extends SceneTree
## The M6 skin evidence renderer (SOU-216; docs/qa/m6-acceptance.md section 5,
## defects D1, D2, D3; m6-design.md 4.8 S8, S10, S11, S14 and AC-23). It runs
## the real game scene and its HUD in an off-screen viewport and saves what the
## renderer draws, so it needs a window (it cannot run headless):
##
##   godot --path . --script res://tools/render_skin_evidence.gd -- art_src/review/SOU-M6-evidence
##
## The one argument is the output folder (relative to the project, `res://...`
## or absolute). The tool writes PNG files into that folder and nothing else:
## no settings, progress, best score, log or any other file, and no system
## call (the game runs on in-memory stand-ins for the settings, the progress
## and the power-ups, and is never ended, so it never saves). It reads the
## project's own scenes, art and data. It creates the folder if it is missing.
## Exit code 0 when every PNG was written, 1 otherwise, 2 for a bad argument.
##
## Written (`<h>` is 1920, 2400 or 2640; sets cs_classic, cs_candy_shore,
## cs_neon_reef; themes pt_classic, pt_twilight_reef, pt_emerald_cove):
##   D1  ladder64_<set>_<theme>.png       the 11 creatures at 64 px (bubble
##       diameter) over the pool of the theme at 1080 x 1920, one row near the
##       water's top and one at 40 % of its depth (S8); the pool rectangle only.
##   D1  ladder_game_<set>.png            the size ladder at game size on
##       Classic water: sizes 1-6 then 7-11, bubbles touching (S10).
##   D1  ladder_game_<set>_grey.png       its greyscale copy (S10).
##   D2  overlays_1080x<h>_<theme>_tide_<low|high>.png  the Classic pile on the
##       theme with every S14 overlay on: the limit line with its tide mark at
##       the lowest and the highest tide, the Current's arrow band, the shark's
##       marker (on the clownfish) and silhouette, the bloom glow, the slack
##       calm, the drop timer ring on a waiting crab, and the HUD's meter ring.
##   D2, D3  pile_1080x<h>_<set>_<theme>.png  the pile test of S11: the seven
##       pieces of the mock pile plus Buoy, Pearl and Jellyfish (the pool
##       tableau of data/skins.json) at rest, with the full HUD. The cs_classic
##       files are the plain pile screenshots of D2.
## SOU-270 adds:
##   blink_<set>.png                       every creature large in its bubble,
##       eyes open then closed (the game's PieceVisual), on Classic water.
##   skins_1080x1920_cs_neon_reef.png      the Skins screen, creature sets, Neon
##       Reef selected; home_1080x1920_cs_neon_reef.png  Home with it equipped.
##   pool_1080x1920_<set>_pt_classic_dolphin_whale.png  the dolphin and the whale
##       near the top, at 40 % and on the floor of the standard water (round 2).
##
## The pile is dropped once into an empty pool (sizes from the data file, x
## from the mock, largest first, no merges: the game is prepared but never in
## play) and then placed, frozen, at the same pool-unit spots in every shot,
## so every set, theme and screen size shows the same pile.

const OUT_ARG_HELP: String = "usage: godot --path . --script res://tools/render_skin_evidence.gd -- <out_dir>"


func _initialize() -> void:
	_main()


func _main() -> void:
	# Nodes added before the first frame never get `_ready`.
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1 or args[0].strip_edges().is_empty():
		push_error("render_skin_evidence: one argument, the output folder. " + OUT_ARG_HELP)
		quit(2)
		return
	var job: Evidence = Evidence.new(self, Evidence.resolve_out_dir(args[0].strip_edges()))
	var code: int = await job.run()
	quit(code)


## All of the work, in a class so a test can drive it (`capture = false`
## skips the frame grab and the file writes; headless there is no frame).
class Evidence:
	extends RefCounted

	const GAME_SCENE: String = "res://scenes/game/game.tscn"
	const HUD_SCENE: String = "res://scenes/ui/hud/hud.tscn"
	const WIDTH: int = 1080
	const HEIGHTS: Array[int] = [1920, 2400, 2640]
	const SETS: Array[String] = ["cs_classic", "cs_candy_shore", "cs_neon_reef"]
	const THEMES: Array[String] = ["pt_classic", "pt_twilight_reef", "pt_emerald_cove"]
	## S8: bubble diameter of the small ladder, and its two rows (fractions of
	## the water's depth from its top).
	const LADDER_SMALL_PX: float = 64.0
	const LADDER_SMALL_ROWS: Array[float] = [0.06, 0.40]
	## S10: the game-size ladder's rows (sizes), its margin and its gap between rows.
	const LADDER_ROWS: Array[Array] = [[1, 2, 3, 4, 5, 6], [7, 8, 9, 10, 11]]
	const LADDER_MARGIN: int = 40
	## The Classic water behind the game-size ladder (the standard scene's painted picture since SOU-260).
	const CLASSIC_WATER: String = "res://assets/pool_bg/standard/scene.webp"
	## The mock frame of data/skins.json `preview_frame`: walls and floor.
	const MOCK_LEFT: float = 70.0
	const MOCK_RIGHT: float = 1010.0
	## Physics ticks a dropped piece gets to come to rest, and the final settle.
	const DROP_TICKS: int = 75
	const SETTLE_TICKS: int = 150
	## Frames an overlay needs to fade in (the arrow, the shark, the glow), and
	## frames before any grab (layout, textures).
	const OVERLAY_FRAMES: int = 75
	const SETTLE_FRAMES: int = 6
	## The S14 overlays' choices: the Current's direction and strength, the
	## shark's entry side and target, the waiting piece, the timer and meter fill.
	const CURRENT_DIRECTION: int = 1
	const CURRENT_STRENGTH: int = 2
	const SHARK_SIDE: int = -1
	const SHARK_TARGET: String = "clownfish"
	const WAITING_SIZE: int = 3
	const TIMER_LEFT: float = 0.6
	const METER_FILL: float = 0.6
	## SOU-270: the blink sheet (each creature with its eyes open, then closed,
	## large, on Classic water) and the Skins and Home shots of UI_SET.
	const SKIN_UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
	const UI_SET: String = "cs_neon_reef"
	const LEADERBOARD_SERVICE: String = "res://scripts/common/leaderboard_service.gd"
	const LEADERBOARD_STUB: String = "res://scripts/common/leaderboard_service_stub.gd"
	## LeaderboardServiceStub.Mode.SIGNED_OUT
	const LEADERBOARD_SIGNED_OUT: int = 1
	const BLINK_RADIUS: float = 120.0
	const BLINK_COLUMNS: int = 3
	const BLINK_GAP: int = 32
	const BLINK_LABEL_H: int = 56
	const BLINK_LABEL_COLOUR: Color = Color("#2B2D42")
	## Frames for a screen's pop and the menu's entry to finish (about 2.5 s).
	const UI_FRAMES: int = 150
	## SOU-270 round 2: the dolphin and the whale on the standard water, each near the top, at 40 % of the
	## water's depth and on the floor ({id, x as a fraction of the pool width, y as a fraction of its depth}).
	const PAIR_PIECES: Array[Dictionary] = [
		{"id": "whale", "fx": 0.27, "fy": 0.16}, {"id": "dolphin", "fx": 0.75, "fy": 0.12},
		{"id": "dolphin", "fx": 0.22, "fy": 0.45}, {"id": "whale", "fx": 0.70, "fy": 0.45},
		{"id": "whale", "fx": 0.27, "fy": 0.84}, {"id": "dolphin", "fx": 0.76, "fy": 0.88},
	]

	var tree: SceneTree
	var out_dir: String
	## False: run everything but grab no frame and write no file (tests).
	var capture: bool = true
	## Optional narrower runs (tests): heights, sets and themes to render.
	var heights: Array[int] = HEIGHTS.duplicate()
	var sets: Array[String] = SETS.duplicate()
	var themes: Array[String] = THEMES.duplicate()
	var written: Array[String] = []
	var errors: int = 0

	var _balance: Balance
	var _store: ProgressStore
	var _stage: SubViewport
	var _game: Node2D
	var _hud: HudScreen
	## [{code, x_units, height}] of the settled pile.
	var _pile: Array[Dictionary] = []

	func _init(scene_tree: SceneTree, folder: String) -> void:
		tree = scene_tree
		out_dir = folder

	## `res://` for a project-relative folder, unchanged for `res://` or absolute.
	static func resolve_out_dir(arg: String) -> String:
		var folder: String = arg.replace("\\", "/")
		if not folder.begins_with("res://") and not folder.is_absolute_path():
			folder = "res://" + folder.trim_prefix("./")
		return folder.trim_suffix("/")

	func run() -> int:
		if capture:
			var made: Error = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
			if made != OK:
				push_error("render_skin_evidence: cannot make %s (%s)" % [out_dir, error_string(made)])
				return 1
		_stand_ins()
		if not await _build_stage(Vector2i(WIDTH, HEIGHTS[0])):
			_tear_down()
			print("render_skin_evidence: 0 PNG written to %s; the game or the HUD did not load (see the errors above)" % out_dir)
			return 1
		await _settle_pile()
		await _small_ladders()
		await _game_size_ladders()
		await _blink_sheets()
		for height: int in heights:
			await _resize(height)
			for set_id: String in sets:
				for theme_id: String in themes:
					await _pile_shot(height, set_id, theme_id)
			for theme_id: String in themes:
				for high: bool in [false, true]:
					await _overlay_shot(height, theme_id, high)
		await _resize(HEIGHTS[0])
		for set_id: String in sets:
			await _pair_shot(set_id)
		await _ui_shots()
		_tear_down()
		# A shot that stops on a script error never reaches `_save`, so the
		# count is checked too: any skipped shot fails the run.
		var expected: int = expected_count()
		if written.size() != expected:
			push_error("render_skin_evidence: %d of %d PNG written; %d shot(s) skipped" % [written.size(), expected, expected - written.size()])
			errors += 1
		print("render_skin_evidence: %d of %d PNG written to %s, %d error(s)" % [written.size(), expected, out_dir, errors])
		return 1 if errors > 0 else 0

	## The PNG files a full run writes: the small ladders, the game-size ladders
	## and their grey copies, the blink sheets, then per height the piles and the
	## overlay shots, and last the Skins and Home shots at the first height.
	func expected_count() -> int:
		var ladders: int = sets.size() * themes.size() + sets.size() * 3
		var per_height: int = sets.size() * themes.size() + themes.size() * 2
		return ladders + heights.size() * per_height + sets.size() + 2

	# --- Stand-ins: nothing the game reads or writes is the player's ----------

	func _stand_ins() -> void:
		_balance = Balance.load_default()
		# Settings: defaults in memory (never saved).
		if SettingsStore._shared == null:
			SettingsStore._shared = SettingsStore.new()
		# Progress: in memory, every skin owned, nothing saved (no path).
		_store = ProgressStore.new(_balance, "")
		_store.starter_granted = true
		_store.own_all_skins()
		_store.unlock_all_earned_skins("2026-12-10")
		var economy: Economy = Economy.new(_store, _balance)
		if PowerUps._shared == null:
			PowerUps._shared = PowerUps.new(_balance, economy, WaveMeter.shared())
		else:
			PowerUps._shared.economy = economy

	## Builds the off-screen stage with the game and the HUD. False (with an
	## error) when either scene does not load.
	func _build_stage(size: Vector2i) -> bool:
		_stage = SubViewport.new()
		_stage.name = "EvidenceStage"
		_stage.size = size
		_stage.world_2d = World2D.new()
		_stage.transparent_bg = false
		_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		tree.root.add_child(_stage)
		var game_scene: PackedScene = load(GAME_SCENE) as PackedScene
		_game = game_scene.instantiate() as Node2D if game_scene != null else null
		if _game == null:
			push_error("render_skin_evidence: %s did not load" % GAME_SCENE)
			errors += 1
			return false
		_game.set("autostart", false)
		_stage.add_child(_game)
		# The real HUD replaces the placeholder, as main.gd does.
		var placeholder: CanvasLayer = _game.get_node_or_null("HUD") as CanvasLayer
		if placeholder != null:
			placeholder.visible = false
		_game.power_ups.economy = Economy.new(_store, _balance)
		# Never saved: the game is never ended, and a save would find no file.
		_game.score.path = ""
		_game.score.best = 0
		var hud_scene: PackedScene = load(HUD_SCENE) as PackedScene
		_hud = hud_scene.instantiate() as HudScreen if hud_scene != null else null
		if _hud == null:
			push_error("render_skin_evidence: %s did not load" % HUD_SCENE)
			errors += 1
			return false
		_stage.add_child(_hud)
		await tree.process_frame
		_hud.bind_game(_game)
		await _frames(SETTLE_FRAMES)
		return true

	func _tear_down() -> void:
		if _hud != null:
			_hud.bind_game(null)
		if _stage != null:
			tree.root.remove_child(_stage)
			_stage.free()

	func _resize(height: int) -> void:
		_stage.size = Vector2i(WIDTH, height)
		await _frames(SETTLE_FRAMES)

	func _frames(count: int) -> void:
		for _frame: int in count:
			await tree.process_frame

	# --- The game prepared with skins ---------------------------------------

	## Equips `set_id` and `theme_id` (Classic effect) and prepares a fresh
	## endless game, which reads them (AC-13). The game stays prepared, never
	## in play: no merge, no special rule, no end, no save.
	func _prepare(set_id: String, theme_id: String) -> void:
		for category: String in _store.skin_catalog().category_ids():
			_store.equip_skin(_store.skin_catalog().default_of(category))
		_store.equip_skin(set_id)
		_store.equip_skin(theme_id)
		_restore_sources()
		_game.prepare_game()
		_game.current_view.reduce_motion = false
		_game.bloom_view.reduce_motion = false

	func _restore_sources() -> void:
		_game.bloom_view.presence_source = _game.bloom.presence
		_game._pool_view.calm_source = _game.slack.presence
		_game.shark_view.target_source = _game.shark.target

	func _layout() -> PoolLayout:
		return _game.layout

	# --- The pile (S11): settled once, placed frozen in every shot ------------

	func _size_of(creature_id: String) -> int:
		for size: int in range(1, _balance.max_size() + 1):
			if _balance.creature_id(size) == creature_id:
				return size
		return 0

	func _special_code(special_id: String) -> int:
		for code: int in SpecialPieces.KINDS:
			if SpecialPieces.id(code) == special_id:
				return code
		return 0

	## The pool tableau of data/skins.json: [{code, fx}], the creatures largest
	## first (so the pile builds from the floor up), then the specials.
	func _tableau() -> Array[Dictionary]:
		var root: Variant = JSON.parse_string(FileAccess.get_file_as_string(SkinCatalog.PATH))
		var result: Array[Dictionary] = []
		if not root is Dictionary:
			push_error("render_skin_evidence: cannot read %s" % SkinCatalog.PATH)
			errors += 1
			return result
		for category: Variant in (root as Dictionary).get("categories", []):
			if str((category as Dictionary).get("id", "")) != SkinCatalog.CATEGORY_POOL_THEME:
				continue
			var preview: Dictionary = (category as Dictionary).get("preview", {})
			var pieces: Array = (preview.get("pieces", []) as Array).duplicate()
			pieces.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["r"]) > float(b["r"]))
			for entry: Dictionary in pieces:
				result.append({"code": _size_of(str(entry["id"])), "fx": _mock_fraction(float(entry["x"]))})
			var specials: Array = (preview.get("specials", []) as Array).duplicate()
			specials.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["r"]) > float(b["r"]))
			for entry: Dictionary in specials:
				result.append({"code": _special_code(str(entry["id"])), "fx": _mock_fraction(float(entry["x"]))})
		return result

	static func _mock_fraction(x: float) -> float:
		return clampf((x - MOCK_LEFT) / (MOCK_RIGHT - MOCK_LEFT), 0.0, 1.0)

	## Drops the tableau into the empty Classic pool, one piece at a time,
	## largest first, and records where each comes to rest (pool units).
	func _settle_pile() -> void:
		_prepare("cs_classic", "pt_classic")
		var layout: PoolLayout = _layout()
		var width_units: float = _balance.get_float("pool_width")
		var pieces: Array[Piece] = []
		for entry: Dictionary in _tableau():
			var code: int = int(entry["code"])
			if code == 0:
				push_error("render_skin_evidence: a tableau id is not a creature or special")
				errors += 1
				continue
			var radius_units: float = SpecialPieces.radius_units(code, _balance) if SpecialPieces.is_special(code) else _balance.radius_units(code)
			var x_units: float = clampf(float(entry["fx"]) * width_units, radius_units, width_units - radius_units)
			var piece: Piece = _game._create_pool_piece(code, Vector2(layout.units_to_x(x_units), layout.drop_y), Vector2.ZERO)
			pieces.append(piece)
			for _tick: int in DROP_TICKS:
				await tree.physics_frame
		for _tick: int in SETTLE_TICKS:
			await tree.physics_frame
		_pile.clear()
		for piece: Piece in pieces:
			if not is_instance_valid(piece):
				continue
			_pile.append({
				"code": piece.special if piece.is_special() else piece.size,
				"x_units": layout.x_to_units(piece.position.x),
				"height": layout.y_to_height(piece.position.y),
			})

	## The recorded pile, frozen, on the current layout. Returns the pieces.
	func _place_pile() -> Array[Piece]:
		var layout: PoolLayout = _layout()
		var placed: Array[Piece] = []
		for entry: Dictionary in _pile:
			var at: Vector2 = Vector2(layout.units_to_x(float(entry["x_units"])), layout.height_to_y(float(entry["height"])))
			var piece: Piece = _game._create_pool_piece(int(entry["code"]), at, Vector2.ZERO)
			piece.freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
			piece.freeze = true
			placed.append(piece)
		return placed

	# --- D2, D3: pile and overlay shots ---------------------------------------

	func _pile_shot(height: int, set_id: String, theme_id: String) -> void:
		_prepare(set_id, theme_id)
		_place_pile()
		await _frames(SETTLE_FRAMES)
		await _save_stage("pile_%dx%d_%s_%s.png" % [WIDTH, height, set_id, theme_id])

	## SOU-270 round 2: pool_1080x1920_<set>_pt_classic_dolphin_whale.png, the dolphin and the whale (PAIR_PIECES)
	## frozen on the standard water with the full HUD, so their contrast to that water can be seen.
	func _pair_shot(set_id: String) -> void:
		_prepare(set_id, "pt_classic")
		var layout: PoolLayout = _layout()
		var depth: float = layout.floor_y - layout.wall_top_y
		var width: float = layout.right_x - layout.left_x
		for entry: Dictionary in PAIR_PIECES:
			var code: int = _size_of(str(entry["id"]))
			var radius: float = layout.pixels_per_unit * _balance.radius_units(code)
			var at: Vector2 = Vector2(clampf(layout.left_x + width * float(entry["fx"]), layout.left_x + radius, layout.right_x - radius),
				clampf(layout.wall_top_y + depth * float(entry["fy"]), layout.wall_top_y + radius, layout.floor_y - radius))
			var piece: Piece = _game._create_pool_piece(code, at, Vector2.ZERO)
			piece.freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
			piece.freeze = true
		await _frames(SETTLE_FRAMES)
		await _save_stage("pool_%dx%d_%s_pt_classic_dolphin_whale.png" % [WIDTH, HEIGHTS[0], set_id])

	## The tide time of the lowest (`high` false) or highest limit line of the
	## endless tide, sampled over a long stretch.
	func _tide_time(high: bool) -> float:
		var tide: Tide = _game.tide
		var best_time: float = 0.0
		var best_height: float = tide.height_at(0.0)
		var time: float = 0.0
		while time <= 600.0:
			var h: float = tide.height_at(time)
			if (high and h > best_height) or (not high and h < best_height):
				best_height = h
				best_time = time
			time += 0.05
		return best_time

	func _overlay_shot(height: int, theme_id: String, high: bool) -> void:
		_prepare("cs_classic", theme_id)
		var placed: Array[Piece] = _place_pile()
		# Tide: the limit line and its mark at the lowest or highest tide.
		_game._tide_enabled = true
		_game.tide_time = _tide_time(high)
		_game._update_line_height()
		# The drop timer ring on a waiting crab, part run.
		var waiting: Piece = _game._place_held(WAITING_SIZE)
		_game.drop_timer.set_overrides({DropTimer.OVERRIDE_ENABLED: true})
		_game.drop_timer.start(WAITING_SIZE, true)
		_game.drop_timer.step(_game.drop_timer.total * (1.0 - TIMER_LEFT))
		_game._timer_ring.attach(waiting)
		# The Current's arrow band.
		_game.current_view.show_warning(CURRENT_DIRECTION, CURRENT_STRENGTH)
		# The shark's marker and silhouette on a pile piece.
		var target: Piece = null
		for piece: Piece in placed:
			if not piece.is_special() and _balance.creature_id(piece.size) == SHARK_TARGET:
				target = piece
		if target != null:
			_game.shark_view.target_source = func() -> Piece: return target
			_game.shark_view.show_warning(target, SHARK_SIDE)
		else:
			push_error("render_skin_evidence: no %s in the pile for the shark marker" % SHARK_TARGET)
			errors += 1
		# The bloom glow and the slack calm, fully on.
		_game.bloom_view.presence_source = func() -> float: return 1.0
		_game._pool_view.calm_source = func() -> float: return 1.0
		# The HUD's meter ring, part full.
		var maximum: int = WaveMeter.shared().maximum
		_hud.on_wave_changed(roundi(maximum * METER_FILL), maximum, false)
		await _frames(OVERLAY_FRAMES)
		_game._tide_enabled = true
		_game.tide_time = _tide_time(high)
		_game._update_line_height()
		await _frames(SETTLE_FRAMES)
		await _save_stage("overlays_%dx%d_%s_tide_%s.png" % [WIDTH, height, theme_id, "high" if high else "low"])
		_game._tide_enabled = false
		_restore_sources()

	# --- D1: ladders ---------------------------------------------------------------

	## S8: the 11 creatures at 64 px over the theme's pool (1080 x 1920), two rows.
	func _small_ladders() -> void:
		for set_id: String in sets:
			for theme_id: String in themes:
				_prepare(set_id, theme_id)
				var layout: PoolLayout = _layout()
				var textures: CreatureTextures = _game.textures
				var holder: Node2D = Node2D.new()
				holder.name = "Ladder64"
				_game.add_child(holder)
				var count: int = _balance.max_size()
				var step: float = (layout.right_x - layout.left_x) / float(count)
				var depth: float = layout.floor_y - layout.wall_top_y
				for row: float in LADDER_SMALL_ROWS:
					var y: float = layout.wall_top_y + depth * row + LADDER_SMALL_PX * 0.5
					for size: int in range(1, count + 1):
						var visual: PieceVisual = PieceVisual.new()
						visual.blink_enabled = false
						holder.add_child(visual)
						visual.setup(size, _balance, textures, LADDER_SMALL_PX * 0.5)
						visual.position = Vector2(layout.left_x + step * (float(size) - 0.5), y)
				await _frames(SETTLE_FRAMES)
				var pool: Rect2i = Rect2i(int(layout.left_x), int(layout.wall_top_y), int(layout.right_x - layout.left_x), int(layout.floor_y - layout.wall_top_y))
				await _save_stage("ladder64_%s_%s.png" % [set_id, theme_id], pool)
				_game.remove_child(holder)
				holder.free()

	## S10: sizes 1-6 then 7-11 at game size, bubbles touching, on Classic water,
	## and a greyscale copy. Drawn in a viewport of its own.
	func _game_size_ladders() -> void:
		var ppu: float = _layout().pixels_per_unit
		var row_sizes: Array[Vector2] = []
		var canvas_w: float = 0.0
		var canvas_h: float = float(LADDER_MARGIN)
		for row: Array in LADDER_ROWS:
			var width: float = 0.0
			var tallest: float = 0.0
			for size: int in row:
				var diameter: float = 2.0 * ppu * _balance.radius_units(size)
				width += diameter
				tallest = maxf(tallest, diameter)
			row_sizes.append(Vector2(width, tallest))
			canvas_w = maxf(canvas_w, width)
			canvas_h += tallest
		var size_px: Vector2i = Vector2i(ceili(canvas_w) + 2 * LADDER_MARGIN, ceili(canvas_h) + LADDER_MARGIN)
		for set_id: String in sets:
			_prepare(set_id, "pt_classic")
			var textures: CreatureTextures = _game.textures
			var view: SubViewport = SubViewport.new()
			view.size = size_px
			view.transparent_bg = false
			view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			tree.root.add_child(view)
			var water: TextureRect = TextureRect.new()
			water.texture = load(CLASSIC_WATER) as Texture2D
			water.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			water.stretch_mode = TextureRect.STRETCH_SCALE
			water.size = Vector2(size_px)
			view.add_child(water)
			var top: float = float(LADDER_MARGIN)
			for row_index: int in LADDER_ROWS.size():
				var row: Array = LADDER_ROWS[row_index]
				var extent: Vector2 = row_sizes[row_index]
				var x: float = (float(size_px.x) - extent.x) * 0.5
				for size: int in row:
					var radius: float = ppu * _balance.radius_units(size)
					var visual: PieceVisual = PieceVisual.new()
					visual.blink_enabled = false
					view.add_child(visual)
					visual.setup(size, _balance, textures, radius)
					# Bubbles touching, bottoms on one line.
					visual.position = Vector2(x + radius, top + extent.y - radius)
					x += 2.0 * radius
				top += extent.y
			await _frames(SETTLE_FRAMES)
			var image: Image = await _grab(view)
			_save(image, "ladder_game_%s.png" % set_id)
			_save(_greyscale(image), "ladder_game_%s_grey.png" % set_id)
			tree.root.remove_child(view)
			view.free()

	## SOU-270: blink_<set>.png, every creature large in its bubble (the game's
	## PieceVisual), eyes open on the left and closed on the right, on Classic water.
	func _blink_sheets() -> void:
		var count: int = _balance.max_size()
		var cell: Vector2i = Vector2i(int(4.0 * BLINK_RADIUS) + BLINK_GAP, int(2.0 * BLINK_RADIUS) + BLINK_LABEL_H + BLINK_GAP)
		var rows: int = ceili(float(count) / float(BLINK_COLUMNS))
		var size_px: Vector2i = Vector2i(cell.x * BLINK_COLUMNS + BLINK_GAP, cell.y * rows + BLINK_GAP)
		for set_id: String in sets:
			_prepare(set_id, "pt_classic")
			var textures: CreatureTextures = _game.textures
			var view: SubViewport = SubViewport.new()
			view.size = size_px
			view.transparent_bg = false
			view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			tree.root.add_child(view)
			var water: TextureRect = TextureRect.new()
			water.texture = load(CLASSIC_WATER) as Texture2D
			water.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			water.stretch_mode = TextureRect.STRETCH_SCALE
			water.size = Vector2(size_px)
			view.add_child(water)
			for size: int in range(1, count + 1):
				var origin: Vector2 = Vector2(BLINK_GAP + ((size - 1) % BLINK_COLUMNS) * cell.x, BLINK_GAP + ((size - 1) / BLINK_COLUMNS) * cell.y)
				for closed: bool in [false, true]:
					var visual: PieceVisual = PieceVisual.new()
					visual.blink_enabled = false
					view.add_child(visual)
					visual.setup(size, _balance, textures, BLINK_RADIUS)
					visual.position = origin + Vector2(BLINK_RADIUS * (3.0 if closed else 1.0), BLINK_RADIUS)
					visual.set_eyes_closed(closed)
				var label: Label = Label.new()
				label.text = "%d %s: open | closed" % [size, _balance.creature_id(size)]
				label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				label.add_theme_font_size_override("font_size", 30)
				label.add_theme_color_override("font_color", BLINK_LABEL_COLOUR)
				label.position = origin + Vector2(0.0, 2.0 * BLINK_RADIUS + 4.0)
				label.size = Vector2(4.0 * BLINK_RADIUS, float(BLINK_LABEL_H) - 8.0)
				view.add_child(label)
			await _frames(SETTLE_FRAMES)
			_save(await _grab(view), "blink_%s.png" % set_id)
			tree.root.remove_child(view)
			view.free()

	## SOU-270: the real UI at 1080 x the first height, on the in-memory store:
	## skins_<w>x<h>_<UI_SET>.png (Skins, creature sets, UI_SET selected while
	## Classic is equipped) and home_<w>x<h>_<UI_SET>.png (Home with UI_SET equipped).
	func _ui_shots() -> void:
		var height: int = heights[0]
		for category: String in _store.skin_catalog().category_ids():
			_store.equip_skin(_store.skin_catalog().default_of(category))
		# Opening Skins saves the store when an earned skin is unseen; with every
		# one seen it writes nothing (the store has no file).
		for skin_id: String in _store.skin_catalog().earned_ids():
			_store.mark_skin_seen(skin_id)
		# The UI and the leaderboard scripts use the GameEvents autoload, which a
		# --script tool does not know when it is compiled: they are loaded and
		# called at run time, untyped. The leaderboard is an offline stand-in.
		var service: GDScript = load(LEADERBOARD_SERVICE) as GDScript
		var stub: Object = (load(LEADERBOARD_STUB) as GDScript).new()
		stub.call("set_mode", LEADERBOARD_SIGNED_OUT)
		service.call("set_shared", stub)
		var view: SubViewport = SubViewport.new()
		view.size = Vector2i(WIDTH, height)
		view.transparent_bg = false
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		tree.root.add_child(view)
		var ui_scene: PackedScene = load(SKIN_UI_SCENE) as PackedScene
		var ui: Node = ui_scene.instantiate() if ui_scene != null else null
		if ui == null:
			push_error("render_skin_evidence: %s did not load" % SKIN_UI_SCENE)
			errors += 1
		else:
			ui.call("setup", SettingsStore._shared, null, Economy.new(_store, _balance))
			view.add_child(ui)
			await _frames(SETTLE_FRAMES)
			ui.call("show_menu", 0, false)
			await _frames(UI_FRAMES)
			ui.call("open_skins")
			var skins: Node = ui.get("skins_screen")
			skins.call("select_category", SkinCatalog.CATEGORY_CREATURE_SET)
			skins.call("select_skin", UI_SET)
			await _frames(UI_FRAMES)
			_save(await _grab(view), "skins_%dx%d_%s.png" % [WIDTH, height, UI_SET])
			ui.call("close_skins")
			_store.equip_skin(UI_SET)
			ui.call("show_menu", 0, false)
			# Home reads the equipped set from the saved progress file; the tool's
			# store is in memory, so Home gets that store's textures.
			(ui.get("menu_screen") as Node).call("refresh_skin", Skins.new(_store).creature_textures())
			await _frames(UI_FRAMES)
			_save(await _grab(view), "home_%dx%d_%s.png" % [WIDTH, height, UI_SET])
		tree.root.remove_child(view)
		view.free()
		service.call("set_shared", null)

	static func _greyscale(image: Image) -> Image:
		if image == null:
			return null
		var grey: Image = image.duplicate() as Image
		grey.convert(Image.FORMAT_RGBA8)
		for y: int in grey.get_height():
			for x: int in grey.get_width():
				var c: Color = grey.get_pixel(x, y)
				var l: float = c.get_luminance()
				grey.set_pixel(x, y, Color(l, l, l, c.a))
		return grey

	# --- Frames and files ------------------------------------------------------------

	func _grab(view: SubViewport) -> Image:
		if not capture:
			return null
		await RenderingServer.frame_post_draw
		return view.get_texture().get_image()

	func _save_stage(file_name: String, region: Rect2i = Rect2i()) -> void:
		var image: Image = await _grab(_stage)
		if image != null and region.has_area():
			image = image.get_region(region.intersection(Rect2i(Vector2i.ZERO, image.get_size())))
		_save(image, file_name)

	## Writes `image` as `out_dir/file_name` (PNG only). Without capture, only
	## counts the name.
	func _save(image: Image, file_name: String) -> void:
		if not capture:
			written.append(file_name)
			return
		if image == null or image.is_empty():
			push_error("render_skin_evidence: no frame for %s (run it with a window, not --headless)" % file_name)
			errors += 1
			return
		var target: String = ProjectSettings.globalize_path(out_dir.path_join(file_name))
		var err: Error = image.save_png(target)
		if err != OK:
			push_error("render_skin_evidence: cannot write %s (%s)" % [target, error_string(err)])
			errors += 1
			return
		written.append(file_name)
