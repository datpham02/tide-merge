extends TestCase
## Scene smoke tests: the main scene instances the game scene (and opens on
## the main menu, see test_menu_flow.gd), and the game scene has the nodes
## the core reaches into. No ad code anywhere.

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const GAME_SCENE: String = "res://scenes/game/game.tscn"

## Per-process test files (SOU-145): every checkout shares one `user://` folder.
var _log_path: String = "user://test_main_scene_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_main_scene_best_%d.cfg" % OS.get_process_id()


func test_sanity() -> bool:
	assert_eq(2 + 2, 4, "arithmetic")
	return true


func test_main_scene_instances_the_game() -> bool:
	var packed: PackedScene = load(MAIN_SCENE) as PackedScene
	assert_not_null(packed, "main.tscn loads")
	if packed == null:
		return true
	var root: Node = packed.instantiate()
	var game: Node = root.get_node_or_null("Game")
	assert_not_null(game, "Game child exists")
	if game != null:
		assert_true(game is Node2D, "game root is a Node2D")
		assert_not_null(game.get_node_or_null("World/Pieces"), "pieces container")
		assert_not_null(game.get_node_or_null("World/LimitLine"), "limit line")
		assert_not_null(game.get_node_or_null("World/DropTimerRing"), "drop timer ring")
		assert_eq(game.get_node_or_null("World/GuideLine"), null, "no guide line (revision 3)")
		assert_not_null(game.get_node_or_null("HUD/PauseButton"), "pause button")
		assert_not_null(game.get_node_or_null("HUD/TiltLeftButton"), "tilt button")
	root.free()
	return true


func test_main_scene_hides_the_placeholder_hud_in_code() -> bool:
	# Board, 2026-12-04: the SOU-110 placeholder HUD of game.tscn showed on top
	# of the real HUD on Android, because main.tscn hid it with a scene
	# override that the export's text-to-binary conversion dropped. It is
	# hidden by main.gd now; main.tscn carries no override for it at all.
	var text: String = FileAccess.get_file_as_string(MAIN_SCENE)
	assert_true(not text.contains("parent=\"Game\""), "main.tscn has no override on the game scene's children")
	assert_true(not text.contains("[editable"), "main.tscn has no editable-children instance")
	# On its own, the game scene shows its placeholder (that is what it is for).
	var alone: Node = (load(GAME_SCENE) as PackedScene).instantiate()
	assert_true((alone.get_node("HUD") as CanvasLayer).visible, "game.tscn alone shows the placeholder HUD")
	alone.free()
	# Under main, it is hidden once main is ready, with no help from the scene
	# file. (One frame first: the runner starts in _initialize, before the
	# root has entered the tree, and _ready only fires in a live tree.)
	await tree().process_frame
	var root: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	tree().root.add_child(root)
	# The playtest log and the best score go to test files (SOU-144).
	var game_node: Node2D = root.get_node("Game") as Node2D
	game_node.playtest_log = PlaytestLog.new(_log_path)
	game_node.score.path = _best_path
	var placeholder: CanvasLayer = root.get_node("Game/HUD") as CanvasLayer
	assert_true(not placeholder.visible, "main.gd hides the placeholder HUD")
	for path: String in ["Game/HUD/PauseButton", "Game/HUD/InfoLabel", "Game/HUD/ScoreLabel", "Game/HUD/BestLabel", "Game/HUD/NextLabel"]:
		var control: Control = root.get_node(path) as Control
		assert_not_null(control, path)
		if control != null:
			assert_true(not control.is_visible_in_tree(), "%s is not visible" % path)
	await step_physics(2)
	await tree().process_frame
	assert_true(not placeholder.visible, "still hidden after the first frames")
	# The desktop keyboard stand-ins live on the hidden layer and still work:
	# P pauses and resumes through the real UI. A game must be running first:
	# the app opens on the menu (test_menu_flow.gd), so press Play.
	var game: Node2D = root.get_node("Game") as Node2D
	var ui: UiRoot = root.get_node("Ui") as UiRoot
	assert_true(game.on_menu(), "the main scene opens on the menu, not in a game")
	var frames: int = 0
	while frames < 200 and not ui.menu_accepts_input():
		await step_physics(1)
		frames += 1
	ui.menu_screen.play_button().pressed.emit()
	frames = 0
	while frames < 200 and game.state != game.State.PLAYING:
		await step_physics(1)
		frames += 1
	assert_eq(game.state, game.State.PLAYING, "Play started a game")
	assert_true(not tree().paused, "not paused before the key")
	_press_key(game.get_viewport(), KEY_P)
	assert_true(tree().paused, "P pauses with the placeholder HUD hidden")
	_press_key(game.get_viewport(), KEY_P)
	assert_true(not tree().paused, "P resumes")
	await step_physics(2)
	tree().root.remove_child(root)
	root.free()
	return true


func _press_key(viewport: Viewport, keycode: Key) -> void:
	for pressed: bool in [true, false]:
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = keycode
		key.keycode = keycode
		key.pressed = pressed
		viewport.push_input(key, true)


func test_physics_interpolation_is_on() -> bool:
	# Board approval 2026-12-04: pieces stuttered while falling on a 90/120 Hz
	# phone screen with 60 Hz physics. Every place that teleports a piece calls
	# reset_physics_interpolation() (covered in test_tap_to_drop).
	assert_eq(ProjectSettings.get_setting("physics/common/physics_interpolation"), true, "physics/common/physics_interpolation")
	return true


func test_game_scene_builds_a_piece_with_one_circle_collider() -> bool:
	var balance: Balance = Balance.load_default()
	var layout: PoolLayout = PoolLayout.new(balance, Vector2(1080, 1920))
	var textures: CreatureTextures = CreatureTextures.new()
	for size: int in range(1, 12):
		var piece: Piece = Piece.create(size, balance, layout, textures)
		var shapes: int = 0
		for child: Node in piece.get_children():
			if child is CollisionShape2D:
				shapes += 1
				var circle: CircleShape2D = (child as CollisionShape2D).shape as CircleShape2D
				assert_not_null(circle, "size %d uses a circle" % size)
				if circle != null:
					assert_eq(circle.radius, layout.px(balance.radius_units(size)), "size %d radius" % size)
		assert_eq(shapes, 1, "size %d has one collider" % size)
		assert_not_null(piece.visual, "size %d has a visual" % size)
		piece.free()
	return true


func test_rotated_piece_keeps_its_visual_upright() -> bool:
	# Design section 6 / Pillar 1: the body may roll, the creature never does.
	var balance: Balance = Balance.load_default()
	assert_true(balance.get_bool("piece_keep_upright"), "piece_keep_upright is on by default")
	var layout: PoolLayout = PoolLayout.new(balance, Vector2(1080, 1920))
	var textures: CreatureTextures = CreatureTextures.new()
	var root: Node = (Engine.get_main_loop() as SceneTree).root
	var piece: Piece = Piece.create(3, balance, layout, textures)
	root.add_child(piece)
	piece.rotation = 1.0
	piece.keep_visual_upright()  # what _process does once per frame
	assert_true(is_equal_approx(piece.visual.global_rotation, 0.0), "visual is upright after a frame")
	assert_true(is_equal_approx(piece.visual.rotation, -1.0), "visual counter-rotates the body")
	piece.rotation = -2.5
	piece.keep_visual_upright()
	assert_true(is_equal_approx(piece.visual.global_rotation, 0.0), "visual stays upright as the body rolls on")
	assert_true(is_equal_approx(piece.rotation, -2.5), "the body itself is not touched")
	root.remove_child(piece)
	piece.free()

	# With the tunable off the drawing rolls with the body.
	balance.values["piece_keep_upright"] = false
	var rolling: Piece = Piece.create(3, balance, layout, textures)
	root.add_child(rolling)
	rolling.rotation = 1.0
	rolling.keep_visual_upright()
	assert_true(is_equal_approx(rolling.visual.global_rotation, 1.0), "visual rolls when piece_keep_upright is off")
	root.remove_child(rolling)
	rolling.free()
	return true


func test_sprite_scale_puts_the_bubble_edge_at_the_radius() -> bool:
	# Bubble outer edge r 200 on the 512 canvas (style sheet 2a).
	assert_eq(CreatureTextures.scale_for_radius(200.0), 1.0, "r 200 px is scale 1")
	assert_eq(CreatureTextures.scale_for_radius(45.0), 0.225, "plankton at 10 px per unit")
	return true


func test_project_is_portrait() -> bool:
	var width: int = ProjectSettings.get_setting("display/window/size/viewport_width")
	var height: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	assert_eq(width, 1080, "viewport width")
	assert_eq(height, 1920, "viewport height")
	assert_true(height > width, "portrait viewport")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/mode"), "canvas_items", "stretch mode")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/aspect"), "expand", "stretch aspect")
	# The desktop dev window opens in portrait at half scale (not the base viewport).
	var window_width: int = ProjectSettings.get_setting("display/window/size/window_width_override")
	var window_height: int = ProjectSettings.get_setting("display/window/size/window_height_override")
	assert_eq(window_width, 540, "desktop window width override")
	assert_eq(window_height, 960, "desktop window height override")
	assert_eq(window_width * height, window_height * width, "the desktop window keeps the 9:16 aspect")
	return true


func test_game_events_autoload_contract() -> bool:
	var script: GDScript = load("res://scripts/common/game_events.gd") as GDScript
	assert_not_null(script, "game_events.gd loads")
	if script == null:
		return true
	var events: Node = script.new()
	for signal_name: String in ["score_changed", "next_changed", "game_over", "tide_changed", "warning_changed"]:
		assert_true(events.has_signal(signal_name), "signal %s" % signal_name)
	assert_true(not events.has_signal("drop_timer_swapped"), "the dead drop_timer_swapped signal is gone")
	for method_name: String in ["request_pause", "request_resume", "request_restart", "request_recalibrate"]:
		assert_true(events.has_method(method_name), "method %s" % method_name)
	assert_eq(ProjectSettings.get_setting("autoload/GameEvents"), "*res://scripts/common/game_events.gd", "autoload registered")
	events.free()
	return true


func test_ad_service_stub_never_has_an_ad() -> bool:
	var ads: AdService = AdService.new()
	assert_true(not ads.is_ad_available(), "is_ad_available() is false")
	return true
