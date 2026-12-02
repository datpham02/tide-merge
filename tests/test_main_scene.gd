extends TestCase
## M0 smoke tests: the main scene loads and shows the title centred.

const MAIN_SCENE: String = "res://scenes/main/main.tscn"


func test_sanity() -> bool:
	assert_eq(2 + 2, 4, "arithmetic")
	return true


func test_main_scene_loads_with_centred_title() -> bool:
	var packed: PackedScene = load(MAIN_SCENE) as PackedScene
	assert_not_null(packed, "main.tscn loads")
	if packed == null:
		return true
	var root: Node = packed.instantiate()
	assert_true(root is Control, "root is a Control")
	var label: Label = root.find_child("TitleLabel") as Label
	assert_not_null(label, "TitleLabel exists")
	if label != null:
		assert_eq(label.text, "Tide Merge", "title text")
		assert_eq(label.horizontal_alignment, HORIZONTAL_ALIGNMENT_CENTER, "horizontal alignment")
		assert_eq(label.vertical_alignment, VERTICAL_ALIGNMENT_CENTER, "vertical alignment")
		assert_eq(label.anchor_left, 0.0, "anchor_left")
		assert_eq(label.anchor_right, 1.0, "anchor_right")
		assert_eq(label.anchor_top, 0.0, "anchor_top")
		assert_eq(label.anchor_bottom, 1.0, "anchor_bottom")
	root.free()
	return true


func test_project_is_portrait() -> bool:
	var width: int = ProjectSettings.get_setting("display/window/size/viewport_width")
	var height: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	assert_eq(width, 1080, "viewport width")
	assert_eq(height, 1920, "viewport height")
	assert_true(height > width, "portrait viewport")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/mode"), "canvas_items", "stretch mode")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/aspect"), "expand", "stretch aspect")
	return true
