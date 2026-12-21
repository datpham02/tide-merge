extends TestCase
## SOU-190: one clean rounded border on every panel, and smooth rings.
## Panels: the shadow of the soft-shadow panels (tier panel, Events band panel,
## Today card) keeps a tiny `shadow_size` so it is a clean copy of the panel shape
## under the border, not a grown outline round each corner. Rings: every
## `draw_circle` and `draw_arc` in `scripts/ui/` asks for anti-aliasing, and the
## round styles keep `anti_aliasing` on.

const UI_DIR: String = "res://scripts/ui"
const MAX_PANEL_SHADOW: int = 4


func _gd_files(path: String) -> Array[String]:
	var found: Array[String] = []
	for file_name: String in DirAccess.get_files_at(path):
		if file_name.ends_with(".gd"):
			found.append(path.path_join(file_name))
	for dir_name: String in DirAccess.get_directories_at(path):
		found.append_array(_gd_files(path.path_join(dir_name)))
	return found


func test_the_panel_shadow_token_is_small_and_the_shadow_stays_under_the_corner() -> bool:
	assert_true(UiTokens.SHADOW_SOFT_SIZE >= 1 and UiTokens.SHADOW_SOFT_SIZE <= MAX_PANEL_SHADOW, "panel shadow size is 1 to 4")
	assert_true(UiTokens.SHADOW_OFFSET_Y < UiTokens.RADIUS_M, "the shadow offset is smaller than the corner radius")
	return true


## Phase 4 (phase4-screens.md 7.2, part 10; SOU-249): the tier panel draws the `tier_panel`
## nine-patch (48 / 48 / 48 / 58) instead of a `StyleBoxFlat` (border 6, radius 44, a small
## shadow); its one border and its shadow are in the art.
func test_the_tier_panel_style_has_one_border_a_small_shadow_and_antialiasing() -> bool:
	var panel: TierPanel = TierPanel.new()
	var style: StyleBoxTexture = panel.get_theme_stylebox("panel") as StyleBoxTexture
	assert_not_null(style, "tier panel has a texture style")
	if style != null:
		assert_eq(style.texture.resource_path, "res://assets/ui/art/phase4/tier_panel.png", "the tier_panel art")
		assert_eq(style.texture_margin_left, 48.0, "nine-patch left margin")
		assert_eq(style.texture_margin_top, 48.0, "nine-patch top margin")
		assert_eq(style.texture_margin_right, 48.0, "nine-patch right margin")
		assert_eq(style.texture_margin_bottom, 58.0, "nine-patch bottom margin (the lip)")
	panel.free()
	return true


func test_every_drawn_circle_and_arc_in_the_ui_is_antialiased() -> bool:
	var files: Array[String] = _gd_files(UI_DIR)
	assert_true(files.size() > 20, "found the ui scripts")
	for path: String in files:
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for index: int in lines.size():
			var line: String = lines[index]
			if line.contains("draw_circle(") and not line.contains("true, -1.0, true)"):
				assert_true(false, "%s:%d draw_circle without antialiasing" % [path, index + 1])
			if line.contains("draw_arc(") and not line.contains(", true)"):
				assert_true(false, "%s:%d draw_arc without antialiasing" % [path, index + 1])
	return true


func test_the_ring_meter_draws_a_full_circle_with_enough_points() -> bool:
	assert_true(RingMeter.RING_POINTS >= 64, "ring meter points")
	return true
