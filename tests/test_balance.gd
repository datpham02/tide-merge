extends TestCase
## The tunables loader reads `data/balance.json` (section 12, acceptance 13).


func test_default_file_loads() -> bool:
	var balance: Balance = Balance.load_default()
	assert_true(balance.is_loaded(), "balance.json loads")
	assert_eq(balance.source_path, Balance.DEFAULT_PATH, "source path")
	assert_eq(balance.max_size(), 11, "eleven creatures")
	return true


func test_design_values_are_read_from_file() -> bool:
	var balance: Balance = Balance.load_default()
	assert_eq(balance.get_float("pool_width"), 100.0, "pool_width")
	assert_eq(balance.get_float("limit_line_height"), 115.0, "limit_line_height")
	assert_eq(balance.get_float("drop_cooldown_max"), 0.6, "drop_cooldown_max")
	assert_eq(balance.get_bool("drop_buffer_release"), true, "drop_buffer_release")
	assert_eq(balance.get_float("pool_top_margin"), 12.0, "pool_top_margin")
	assert_eq(balance.get_float("hud_band_height"), 12.0, "hud_band_height")
	assert_eq(balance.get_float("loss_grace_seconds"), 2.0, "loss_grace_seconds")
	assert_eq(balance.get_float("tilt_deadzone_deg"), 4.0, "tilt_deadzone_deg")
	assert_eq(balance.get_float("tide_period_s"), 45.0, "tide_period_s")
	assert_eq(balance.get_int("merge_particles"), 12, "merge_particles")
	assert_eq(balance.get_bool("guide_line_enabled"), false, "guide_line_enabled (off since revision 3; the key stays until the designer deletes it)")
	assert_eq(balance.get_string("tide_curve"), "sine", "tide_curve")
	assert_eq(balance.get_int_array("opening_sequence"), PackedInt32Array([1, 1, 2]), "opening_sequence")
	return true


func test_drop_timer_values_are_read_from_file() -> bool:
	# Revision 3 keys (section 12).
	var balance: Balance = Balance.load_default()
	# Revision 6: off in the normal game; a mode or level turns it on (4.1).
	assert_eq(balance.get_bool("drop_timer_enabled"), false, "drop_timer_enabled is off in the shipped data")
	assert_eq(balance.get_float("auto_drop_tap_guard_s"), 0.3, "auto_drop_tap_guard_s")
	assert_eq(balance.get_float("auto_drop_resume_min_s"), 1.0, "auto_drop_resume_min_s")
	assert_true(balance.get_float("auto_drop_tap_guard_s") < balance.get_float("drop_cooldown_max"), "the tap guard is shorter than the cooldown")
	assert_true(balance.get_float("auto_drop_resume_min_s") < balance.get_float("drop_timer_s"), "the resume minimum is shorter than the timer")
	assert_eq(balance.get_float("drop_timer_s"), 5.0, "drop_timer_s")
	assert_eq(balance.get_float("drop_timer_warn_s"), 1.5, "drop_timer_warn_s")
	assert_true(balance.get_float("drop_timer_warn_s") < balance.get_float("drop_timer_s"), "the warning is shorter than the timer")
	assert_eq(balance.get_float("drop_snap_visual_s"), 0.0, "drop_snap_visual_s (0: no slide, Board decision 2026-12-04)")
	assert_eq(balance.get_float("drop_timer_shake_units"), 0.6, "drop_timer_shake_units")
	assert_eq(balance.get_float("drop_timer_shake_hz"), 14.0, "drop_timer_shake_hz")
	assert_eq(balance.get_float("drop_timer_tick_s"), 0.5, "drop_timer_tick_s")
	assert_eq(balance.get_int("drop_swap_particles"), 6, "drop_swap_particles")
	assert_eq(balance.get_int("haptic_swap_ms"), 25, "haptic_swap_ms")
	return true


func test_creature_table() -> bool:
	var balance: Balance = Balance.load_default()
	assert_eq(balance.creature_id(1), "plankton", "size 1 id")
	assert_eq(balance.creature_id(11), "blue_whale", "size 11 id")
	assert_eq(balance.creature_name(11), "Blue whale", "size 11 name")
	assert_eq(balance.radius_units(1), 4.5, "plankton radius")
	assert_eq(balance.radius_units(10), 24.3, "whale radius")
	assert_eq(balance.radius_units(11), 27.5, "blue whale radius")
	assert_eq(balance.droppable_sizes(), PackedInt32Array([1, 2, 3, 4, 5]), "droppable sizes")
	assert_true(balance.can_drop(5), "puffer can drop")
	assert_true(not balance.can_drop(6), "turtle cannot drop")
	var previous: float = 0.0
	for size: int in range(1, 12):
		assert_true(balance.radius_units(size) > previous, "radius grows at size %d" % size)
		previous = balance.radius_units(size)
	return true


func test_a_changed_value_changes_behaviour() -> bool:
	# Acceptance 13: the same code with another file gives another result.
	var path: String = unique_user_path("test_balance_override.json")
	var text: String = FileAccess.get_file_as_string(Balance.DEFAULT_PATH)
	text = text.replace('"limit_line_height": 115', '"limit_line_height": 90')
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	assert_not_null(file, "override file opens")
	if file == null:
		return true
	file.store_string(text)
	file.close()
	var balance: Balance = Balance.load_from(path)
	assert_eq(balance.get_float("limit_line_height"), 90.0, "overridden limit line")
	var layout: PoolLayout = PoolLayout.new(balance, Vector2(1080, 1920))
	assert_eq(layout.y_to_height(layout.height_to_y(90.0)), 90.0, "round trip through the layout")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true


func test_missing_file_is_not_loaded() -> bool:
	var balance: Balance = Balance.load_from("user://does_not_exist.json")
	assert_true(not balance.is_loaded(), "missing file gives an empty balance")
	return true
