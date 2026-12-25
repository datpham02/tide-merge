extends TestCase
## Phase 4 Pause and Settings (docs/design/phase4-revamp/phase4-screens.md parts 5 and 6,
## C18 to C23, C29, C32; SOU-248). The screens run alone (as today's tests do) with the
## m4 stubs; rectangles are global, read after the pop, at the four sizes with and without
## insets (T 120 / B 60).

const PAUSE_SCENE: String = "res://scenes/ui/pause/pause.tscn"
const SETTINGS_SCENE: String = "res://scenes/ui/settings/settings.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]
const INSETS: Array[Vector2] = [Vector2.ZERO, Vector2(120.0, 60.0)]
const PLAY_ART: String = "res://assets/ui/art/home/home_play.png"
const BACK_ART: String = "res://assets/ui/art/phase2/button_back.png"
const BANNER_WOOD: String = "res://assets/ui/art/phase4/banner_wood.png"
const SECTION_ART: String = "res://assets/ui/art/phase4/settings_section.png"
const DEV_SECTION_ART: String = "res://assets/ui/art/phase2/card_plate_locked.png"
const ROW_ART: String = "res://assets/ui/art/phase4/settings_row.png"
const TRACK_OFF: String = "res://assets/ui/art/phase4/switch_track_off.png"
const TRACK_ON: String = "res://assets/ui/art/phase4/switch_track_on.png"
const TAB_PLATE: String = "res://assets/ui/art/phase2/tab_plate.png"
const TAB_PLATE_ON: String = "res://assets/ui/art/phase2/tab_plate_on.png"
const OCEAN_BACKGROUND_SCRIPT: String = "res://scripts/ui/background/ocean_background.gd"
const PRIVACY_URL: String = "https://example.org/privacy"

var _settings_path: String = TestCase.unique_user_path("test_phase4_settings.cfg")
var _original_size: Vector2i = Vector2i.ZERO
var _nodes: Array[Node] = []


func _begin() -> void:
	_original_size = tree().root.size
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_settings_path))


func _end() -> bool:
	tree().root.size = _original_size
	for node: Node in _nodes:
		if is_instance_valid(node):
			if node.has_method("close"):
				node.call("close")
			if node.get_parent() != null:
				node.get_parent().remove_child(node)
			node.free()
	_nodes.clear()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_settings_path))
	return true


func _frames(count: int) -> void:
	for _i: int in count:
		await tree().process_frame


## Past the pop (UiMotion.POP_TIME), so the rectangles are final.
func _settle() -> void:
	await tree().create_timer(UiMotion.POP_TIME + 0.16).timeout
	await _frames(2)


func _resize(size: Vector2i, insets: Vector2, screen: UiScreen) -> void:
	tree().root.size = size
	await _frames(4)
	screen.set_insets(insets.x, insets.y)
	await _frames(3)


func _tag(size: Vector2i, insets: Vector2) -> String:
	return "%dx%d T%d/B%d" % [size.x, size.y, int(insets.x), int(insets.y)]


func _near(actual: float, expected: float, tolerance: float = 2.0) -> bool:
	return absf(actual - expected) <= tolerance


func _rect_near(actual: Rect2, expected: Rect2, tolerance: float = 2.0) -> bool:
	return _near(actual.position.x, expected.position.x, tolerance) and _near(actual.position.y, expected.position.y, tolerance) \
			and _near(actual.size.x, expected.size.x, tolerance) and _near(actual.size.y, expected.size.y, tolerance)


func _plate(control: Control, stylebox: String = "normal") -> String:
	var box: StyleBoxTexture = control.get_theme_stylebox(stylebox) as StyleBoxTexture
	return box.texture.resource_path if box != null and box.texture != null else ""


func _pause() -> PauseScreen:
	var screen: PauseScreen = (load(PAUSE_SCENE) as PackedScene).instantiate() as PauseScreen
	tree().root.add_child(screen)
	_nodes.append(screen)
	return screen


## A Settings screen alone: release or debug, the debug ad stub (asking for the privacy
## options) and the leaderboard stub, a privacy URL, a store on the test file.
func _settings(debug: bool) -> SettingsScreen:
	var screen: SettingsScreen = (load(SETTINGS_SCENE) as PackedScene).instantiate() as SettingsScreen
	screen.debug_build = debug
	var ads: AdServiceDebugStub = AdServiceDebugStub.new()
	ads.privacy_required = true
	screen.ad_service_override = ads
	screen.leaderboard_service_override = LeaderboardServiceStub.new()
	screen.privacy_url = PRIVACY_URL
	screen.setup(SettingsStore.load_from(_settings_path))
	tree().root.add_child(screen)
	_nodes.append(screen)
	return screen


# --- C18: Pause ------------------------------------------------------------------------------------

func test_c18_pause_panel_banner_and_column_at_every_size() -> bool:
	_begin()
	var pause: PauseScreen = _pause()
	await _frames(2)
	pause.open()
	await _settle()
	for mode: String in ["endless", "level", "level_tilt"]:
		pause.set_level_mode(mode != "endless")
		pause.show_recalibrate(mode == "level_tilt")
		var height: float = 944.0 if mode == "level_tilt" else 792.0
		var last_y: float = 760.0 if mode == "level_tilt" else 608.0
		var column: Array[Button] = pause.buttons()
		if mode == "endless":
			column.append(pause.home_button())
		for size: Vector2i in SIZES:
			for insets: Vector2 in INSETS:
				await _resize(size, insets, pause)
				var tag: String = "%s %s" % [mode, _tag(size, insets)]
				var bottom: float = float(size.y) - insets.y - 56.0 - 96.0
				var p: float = bottom - height
				var cx: float = float(size.x) * 0.5
				var panel: Rect2 = pause.panel().get_global_rect()
				assert_true(_rect_near(panel, Rect2(cx - 476.0, p, 952.0, height)), "%s: the panel is 952 x %.0f, its bottom 96 above S_bot (%s)" % [tag, height, panel])
				var band: Rect2 = pause.banner().get_global_rect()
				assert_true(_rect_near(band, Rect2(cx - 360.0, p - 80.0, 720.0, 160.0)), "%s: the banner is 720 x 160 at p - 80 (%s)" % [tag, band])
				assert_true(Rect2(Vector2.ZERO, Vector2(size)).encloses(band), "%s: the banner lies inside the viewport" % tag)
				var rows: Array[float] = [104.0, 304.0, 456.0]
				if mode == "level_tilt":
					rows.append(608.0)
				rows.append(last_y)
				assert_eq(column.size(), rows.size(), "%s: the column's buttons" % tag)
				for index: int in column.size():
					var rect: Rect2 = column[index].get_global_rect()
					var tall: float = 184.0 if index == 0 else 136.0
					assert_true(_rect_near(rect, Rect2(cx - 428.0, p + rows[index], 856.0, tall)), "%s: %s at p + %.0f, 856 x %.0f (%s)" % [tag, column[index].text, rows[index], tall, rect])
					assert_eq(_plate(column[index]), PLAY_ART if index == 0 else BACK_ART, "%s: %s's plate" % [tag, column[index].text])
					if index > 0:
						assert_true(_near(rect.position.y - column[index - 1].get_global_rect().end.y, 16.0, 1.0), "%s: %s is 16 below the one above" % [tag, column[index].text])
				var last: Rect2 = column[column.size() - 1].get_global_rect()
				assert_true(_near(panel.end.y - last.end.y, 48.0, 1.0), "%s: the last button ends 48 above the panel's bottom" % tag)
	assert_eq(pause.banner().title_label().text, "Paused", "the banner reads Paused")
	assert_eq(pause.banner().art().resource_path, BANNER_WOOD, "on banner_wood")
	return _end()


func test_c18_pause_home_is_last_and_never_in_buttons() -> bool:
	_begin()
	var pause: PauseScreen = _pause()
	await _frames(2)
	var names: Array[String] = []
	for button: Button in pause.buttons():
		names.append(button.text)
	assert_eq(names, ["Resume", "Restart", "Settings"] as Array[String], "endless: Resume, Restart, Settings")
	assert_true(not pause.buttons().has(pause.home_button()), "Home is not in buttons()")
	assert_eq(pause.home_button().text, "Home", "Home reads Home")
	assert_true(pause.home_button().get_index() > pause.buttons()[-1].get_index(), "Home comes after the others")
	pause.set_level_mode(true)
	pause.show_recalibrate(true)
	names.clear()
	for button: Button in pause.buttons():
		names.append(button.text)
	assert_eq(names, ["Resume", "Restart", "Settings", "Recalibrate tilt", "Levels"] as Array[String], "level mode with Recalibrate")
	assert_true(not pause.home_button().visible, "no Home in level mode")
	assert_true(_near(pause.panel_height(), 944.0, 0.5), "the 944 panel with Recalibrate")
	pause.show_recalibrate(false)
	assert_true(_near(pause.panel_height(), 792.0, 0.5), "the 792 panel without")
	return _end()


# --- C19: Settings rectangles, backdrop, scrolling ----------------------------------------------------

func test_c19_settings_rectangles_backdrop_and_release_fit_at_every_size() -> bool:
	_begin()
	var screen: SettingsScreen = _settings(false)
	await _frames(2)
	screen.open()
	await _settle()
	assert_true(screen.backdrop() is DeepBackdrop and screen.backdrop().is_inside_tree(), "Home's deep water behind it")
	assert_true(screen.get_node_or_null("Dim") == null, "no Dim")
	for node: Node in screen.find_children("*", "", true, false):
		var script: Script = node.get_script() as Script
		assert_true(script == null or script.resource_path != OCEAN_BACKGROUND_SCRIPT, "no OceanBackground (%s)" % node.name)
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			await _resize(size, insets, screen)
			var tag: String = _tag(size, insets)
			var cx: float = float(size.x) * 0.5
			var s_top: float = insets.x + 24.0
			var s_bot: float = float(size.y) - insets.y - 56.0
			# Board, SOU-248 render review: a release panel is as tall as its sections and the
			# title, panel and Back (144 and 24 apart as before) are one group centred
			# between S_top and S_bot; never taller than the full panel of 6.1.
			var panel: Rect2 = screen.panel().get_global_rect()
			var full: float = float(size.y) - insets.x - insets.y - 384.0
			var content: float = screen.fit_height()
			assert_true(content > 0.0, "%s: a release panel fits its content" % tag)
			var height: float = minf(ceilf(content + 96.0), full)
			var top: float = s_top + roundf((full - height) * 0.5)
			assert_true(_rect_near(panel, Rect2(cx - 476.0, top + 144.0, 952.0, height)), "%s: the panel is 952 x %.0f, the content and its 48 px insets (%s)" % [tag, height, panel])
			assert_true(_near(top - s_top, s_bot - (panel.end.y + 160.0)), "%s: the group is centred (%.0f above, %.0f below)" % [tag, top - s_top, s_bot - panel.end.y - 160.0])
			if size.y >= 2400:
				assert_true(height < full - 300.0, "%s: no empty cream under the sections (%.0f of %.0f)" % [tag, height, full])
			assert_eq(_plate_texture(screen.panel()), "res://assets/ui/art/phase2/panel_cream.png", "%s: on panel_cream" % tag)
			var back: Rect2 = screen.back_button().get_global_rect()
			assert_true(_rect_near(back, Rect2(cx - 476.0, panel.end.y + 24.0, 952.0, 136.0)), "%s: Back is 952 x 136, 24 under the panel (%s)" % [tag, back])
			assert_eq(_plate(screen.back_button()), BACK_ART, "%s: Back on button_back" % tag)
			assert_true(screen.back_button().icon == null, "%s: Back has the word only" % tag)
			var box: Rect2 = Rect2(cx - 500.0, top, 560.0, 120.0)
			var ribbon: Rect2 = screen.title_ribbon().get_global_rect()
			assert_true(box.grow(0.5).encloses(ribbon) and _near(ribbon.position.x, box.position.x, 0.5), "%s: the ribbon is fitted left-aligned in its 560 x 120 box (%s)" % [tag, ribbon])
			assert_eq(screen.title_label().text, "Settings", "%s: the title" % tag)
			var scroll: ScrollContainer = screen.scroll()
			assert_true(panel.grow(0.5).encloses(scroll.get_global_rect()), "%s: the scroll is inside the panel" % tag)
			assert_true(_near(scroll.get_global_rect().size.x, 856.0, 0.5), "%s: the inner column is 856" % tag)
			var bar: ScrollBar = scroll.get_v_scroll_bar()
			assert_true(bar.max_value - bar.page <= 0.5, "%s: the release content does not scroll (%.0f over)" % [tag, bar.max_value - bar.page])
			for section: Control in screen.sections():
				assert_true(scroll.get_global_rect().grow(0.5).encloses(section.get_global_rect()), "%s: %s is in view" % [tag, section.name])
	return _end()


func test_c19_debug_content_scrolls_and_its_lowest_control_is_reachable() -> bool:
	_begin()
	tree().root.size = Vector2i(1080, 1920)
	var screen: SettingsScreen = _settings(true)
	await _frames(2)
	screen.open()
	await _settle()
	screen.set_insets(120.0, 60.0)
	await _frames(3)
	# A debug build keeps the full panel of 6.1 (S_top + 144 to S_bot - 160), Back on S_bot.
	var s_top: float = 120.0 + 24.0
	var s_bot: float = 1920.0 - 60.0 - 56.0
	assert_true(screen.fit_height() < 0.0, "debug: the full panel, not fitted")
	assert_true(_rect_near(screen.panel().get_global_rect(), Rect2(64.0, s_top + 144.0, 952.0, s_bot - 160.0 - s_top - 144.0)), "debug: the full-height panel (%s)" % screen.panel().get_global_rect())
	assert_true(_near(screen.back_button().get_global_rect().end.y, s_bot), "debug: Back on S_bot")
	var scroll: ScrollContainer = screen.scroll()
	assert_eq(scroll.scroll_deadzone, 40, "the dead zone stays 40")
	assert_true(DragScroll.of(scroll) == screen.scroll_drag() and screen.scroll_drag() != null, "DragScroll is attached")
	var bar: ScrollBar = scroll.get_v_scroll_bar()
	assert_true(bar.max_value - bar.page > 240.0, "the debug content overflows (%.0f)" % (bar.max_value - bar.page))
	scroll.scroll_vertical = int(bar.max_value)
	await _frames(3)
	var lowest: Control = screen.leaderboard_mode_control_more()
	assert_true(scroll.get_global_rect().grow(0.5).encloses(lowest.get_global_rect()), "the lowest control is in view at the bottom")
	return _end()


func _plate_texture(rect: NinePatchRect) -> String:
	return rect.texture.resource_path if rect.texture != null else ""


# --- C20: rows and switches ----------------------------------------------------------------------------

func test_c20_every_row_shows_its_plate_and_the_switches_tell_their_state() -> bool:
	_begin()
	tree().root.size = Vector2i(1080, 1920)
	var screen: SettingsScreen = _settings(true)
	await _frames(2)
	screen.open()
	await _settle()
	var sections: Array[Control] = screen.sections()
	assert_eq(sections.size(), 4, "Audio, Controls, Privacy, Developer")
	for index: int in sections.size():
		var section: Control = sections[index]
		assert_eq(_plate(section, "panel"), DEV_SECTION_ART if section == screen.dev_section() else SECTION_ART, "%s's plate" % section.name)
		assert_true(_near(section.size.x, 856.0, 0.5), "%s is 856 wide (%.1f)" % [section.name, section.size.x])
		if index > 0:
			var gap: float = section.get_global_rect().position.y - sections[index - 1].get_global_rect().end.y
			assert_true(_near(gap, 24.0, 0.5), "%s is 24 below the section above (%.1f)" % [section.name, gap])
	var audio: Control = sections[0]
	assert_true(_near(audio.size.y, 264.0, 1.0), "Audio is 264 tall (%.1f)" % audio.size.y)
	for toggle: ToggleSwitch in [screen.sound_toggle(), screen.music_toggle()]:
		assert_true(_near(toggle.size.x, 396.0, 0.5) and _near(toggle.size.y, 136.0, 0.5), "%s is 396 x 136 two-up (%s)" % [toggle.text, toggle.size])
	for toggle: ToggleSwitch in [screen.haptics_toggle(), screen.leaderboard_toggle(), screen.debug_physics_toggle()]:
		assert_true(_near(toggle.size.x, 808.0, 0.5) and _near(toggle.size.y, 136.0, 0.5), "%s is 808 x 136 (%s)" % [toggle.text, toggle.size])
	for toggle: ToggleSwitch in [screen.sound_toggle(), screen.music_toggle(), screen.haptics_toggle(), screen.leaderboard_toggle(), screen.debug_physics_toggle()]:
		assert_eq(_plate(toggle), ROW_ART, "%s on settings_row" % toggle.text)
		assert_true(toggle.label_width() <= toggle.label_room() + 0.5, "%s: the label (%.0f) stays clear of its switch (room %.0f)" % [toggle.text, toggle.label_width(), toggle.label_room()])
		# SOU-269: up to 48 in Baloo 2 (44 in Fredoka).
		assert_true(toggle.label_font_size() >= 30 and toggle.label_font_size() <= 48, "%s: the label is 30 to 48 (%d)" % [toggle.text, toggle.label_font_size()])
		var track: Rect2 = toggle.track().get_global_rect()
		var row: Rect2 = toggle.get_global_rect()
		assert_true(_near(track.size.x, 144.0, 0.5) and _near(track.size.y, 80.0, 0.5), "%s: the switch is 144 x 80" % toggle.text)
		assert_true(_near(row.end.x - track.end.x, 24.0, 0.5), "%s: the switch is 24 in from the right" % toggle.text)
		_check_switch(toggle)
	# SOU-272: "Unlock all earned skins" stands for the full-width row that "Reset best
	# score" was; Privacy options keeps an icon row in the list.
	for button: Button in [screen.unlock_earned_skins_button(), screen.export_log_button(), screen.reset_progress_button(), screen.privacy_options_button()]:
		assert_eq(_plate(button), BACK_ART, "%s on button_back" % button.text)
		assert_true(_near(button.size.y, 136.0, 0.5), "%s is 136 tall" % button.text)
		var font_size: int = button.get_theme_font_size("font_size")
		assert_true(font_size >= 30 and font_size <= 48, "%s: the label is 30 to 48 (%d)" % [button.text, font_size])
		var word: Label = (button as HomeArtButton).group().get_node("Word") as Label if (button as HomeArtButton).group() != null else null
		var width: float = button.get_theme_font("font").get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		var room: float = button.size.x - 80.0 - (76.0 if word != null else 0.0)
		assert_true(width <= room + 0.5, "%s fits one line (%.0f of %.0f)" % [button.text, width, room])
	assert_true(_near(screen.privacy_options_button().size.x, 396.0, 0.5), "Privacy options is two-up at 396")
	# Off, then on by a tap: the knob slides right in 0.12 s and the icon swaps.
	var sound: ToggleSwitch = screen.sound_toggle()
	sound.set_value(false)
	var toggles: Array[bool] = []
	sound.toggled.connect(func(on: bool) -> void: toggles.append(on))
	assert_eq(sound.track_texture().resource_path, TRACK_OFF, "off: the grey track")
	assert_true(sound.icon == sound.icon_off, "off: the off icon")
	sound.button_pressed = true
	assert_true(sound.is_sliding(), "a tap slides the knob")
	assert_eq(sound.track_texture().resource_path, TRACK_ON, "on: the green track")
	assert_true(sound.icon == sound.icon_on, "on: the on icon")
	await tree().create_timer(UiTokens.SWITCH_SLIDE_S + 0.05).timeout
	await _frames(1)
	assert_true(not sound.is_sliding(), "the slide ended within 0.12 s")
	_check_switch(sound)
	assert_eq(toggles, [true] as Array[bool], "the tap emits toggled once")
	sound.set_value(false)
	assert_true(not sound.is_sliding(), "set_value jumps")
	assert_eq(toggles, [true] as Array[bool], "set_value emits nothing")
	_check_switch(sound)
	return _end()


## The knob at the left of the track when off, at the right when on (centre x 38 / 102).
## Read in the row's own coordinates (the screen may still be popping in).
func _check_switch(toggle: ToggleSwitch) -> void:
	var track: Rect2 = toggle.track().get_rect()
	var knob: Rect2 = toggle.knob().get_rect()
	var expected: float = track.position.x + (102.0 if toggle.button_pressed else 38.0)
	assert_true(_near(knob.get_center().x, expected, 0.5) and _near(knob.size.x, 68.0, 0.5), "%s: the knob is at the %s (%.1f, expected %.1f)" % [toggle.text, "right" if toggle.button_pressed else "left", knob.get_center().x, expected])
	assert_eq(toggle.track_texture().resource_path, TRACK_ON if toggle.button_pressed else TRACK_OFF, "%s: the track's colour" % toggle.text)


# --- C21: segmented choices -----------------------------------------------------------------------------

func test_c21_one_chip_on_tab_plate_on_and_navy_words_on_both() -> bool:
	_begin()
	tree().root.size = Vector2i(1080, 1920)
	var screen: SettingsScreen = _settings(true)
	await _frames(2)
	screen.open()
	await _settle()
	for control: SegmentedControl in [screen.variant_control(), screen.ad_mode_control(), screen.leaderboard_mode_control()]:
		var on: int = 0
		var chips: Array[Button] = control.buttons()
		for chip: Button in chips:
			if _plate(chip, "pressed" if chip.button_pressed else "normal") == TAB_PLATE_ON:
				on += 1
			assert_eq(_plate(chip, "normal"), TAB_PLATE, "%s: the blue plate at rest" % chip.text)
			assert_eq(_plate(chip, "pressed"), TAB_PLATE_ON, "%s: the gold plate when selected" % chip.text)
			assert_true(chip.get_theme_color("font_color").is_equal_approx(UiTokens.NAVY), "%s: navy words, never white" % chip.text)
			assert_eq(chip.get_theme_font_size("font_size"), 40, "%s: 40" % chip.text)
			# Equal shares of the row, give or take the whole pixel the container hands out.
			assert_true(_near(chip.size.y, 136.0, 0.5) and _near(chip.size.x, chips[0].size.x, 1.0), "%s: equal widths, 136 tall (%s)" % [chip.text, chip.size])
		assert_eq(on, 1, "%s: exactly one chip on tab_plate_on" % control.name)
		# Board, SOU-248 render review: the selected word sat higher. Each word's line is
		# centred (within 2 px) on its plate's face as drawn on the 136 px chip, and
		# both plates put it on the same line.
		var off_style: StyleBoxTexture = chips[0].get_theme_stylebox("normal") as StyleBoxTexture
		var on_style: StyleBoxTexture = chips[0].get_theme_stylebox("pressed") as StyleBoxTexture
		for style: StyleBoxTexture in [off_style, on_style]:
			var text_y: float = (style.content_margin_top + chips[0].size.y - style.content_margin_bottom) * 0.5
			var face: Vector2 = _chip_face(style.texture, chips[0].size.y)
			assert_true(_near(text_y, (face.x + face.y) * 0.5, 2.0), "%s: the word's line (y %.1f) is centred on the %s face (y %.1f to %.1f)" % [control.name, text_y, style.texture.resource_path.get_file(), face.x, face.y])
		assert_true(_near(off_style.content_margin_top, on_style.content_margin_top, 0.1) and _near(off_style.content_margin_bottom, on_style.content_margin_bottom, 0.1), "%s: the selected word is on the others' line" % control.name)
		assert_true(_near(chips[1].position.x - chips[0].get_rect().end.x, 12.0, 0.5), "%s: chips 12 apart" % control.name)
	var variants: SegmentedControl = screen.variant_control()
	var picks: Array[String] = []
	variants.selection_changed.connect(func(id: String) -> void: picks.append(id))
	variants.select(SettingsStore.VARIANT_TILT)
	assert_eq(picks.size(), 0, "select is silent")
	assert_eq(variants.plate_of(SettingsStore.VARIANT_TILT).resource_path, TAB_PLATE_ON, "the selected chip shows tab_plate_on")
	variants.button_for(SettingsStore.VARIANT_TIDE).button_pressed = true
	assert_eq(picks, [SettingsStore.VARIANT_TIDE] as Array[String], "a tap emits once")
	assert_eq(SettingsStore.load_from(_settings_path).variant, SettingsStore.VARIANT_TIDE, "the variant writes what it writes today")
	return _end()


## The face of a chip plate (its fill inside the dark outline) on the centre column, as
## y from and to on a chip `height` tall: the nine-patch keeps the top 44 and bottom 60
## rows of the file and stretches the middle.
func _chip_face(art: Texture2D, height: float) -> Vector2:
	var image: Image = art.get_image()
	if image.is_compressed():
		image.decompress()
	var x: int = int(image.get_width() * 0.5)
	var outline: Color = Color("#2b2d42")
	var first: int = -1
	var last: int = -1
	var seen_outline: bool = false
	for y: int in range(image.get_height()):
		var pixel: Color = image.get_pixel(x, y)
		var dark: bool = pixel.a > 0.9 and Color(pixel, 1.0).is_equal_approx(outline)
		if not seen_outline:
			seen_outline = dark
		elif not dark and pixel.a > 0.9:
			if first < 0:
				first = y
			last = y
		elif dark and first >= 0:
			break
	var top: float = UiTokens.SEGMENT_MARGINS.y
	var bottom: float = UiTokens.SEGMENT_MARGINS.w
	var file_height: float = float(image.get_height())
	var scale: float = (height - top - bottom) / (file_height - top - bottom)
	var place: Callable = func(row: float) -> float:
		if row <= top:
			return row
		if row >= file_height - bottom:
			return height - (file_height - row)
		return top + (row - top) * scale
	return Vector2(place.call(float(first)), place.call(float(last + 1)))


# --- C22: the Developer section only in a debug build -------------------------------------------------

func test_c22_a_release_build_has_no_developer_node_and_a_debug_build_has_all() -> bool:
	_begin()
	var release: SettingsScreen = _settings(false)
	await _frames(2)
	release.open()
	await _frames(2)
	assert_true(not release.dev_section().is_inside_tree(), "release: the Developer section is not in the screen")
	assert_true(release.get_node_or_null("%DevCard") == null, "release: no DevCard")
	var texts: Array[String] = []
	for node: Node in release.find_children("*", "", true, false):
		if node is Button:
			texts.append((node as Button).text)
		elif node is Label:
			texts.append((node as Label).text)
	for gone: String in ["Export log", "Physics debug", "Reset progress", "Grant 500 coins", "Unlock all levels", "Clear level progress", "Own all skins", "Reset skins", "Unlock all earned skins", "Reset ad counters", "Developer (M1 playtest)", "None", "In"]:
		assert_true(not texts.has(gone), "release: no \"%s\"" % gone)
	assert_eq(release.sections().size(), 3, "release: Audio, Controls, Privacy")
	# SOU-272: a release screen has no status line (its only one was "Best score reset.").
	assert_eq(release.status_text(), "", "release: no status")
	assert_true(not release.dev_status_label().is_inside_tree(), "release: the status line left with the Developer section")
	var debug: SettingsScreen = _settings(true)
	await _frames(2)
	debug.open()
	await _frames(2)
	assert_true(debug.dev_section().is_inside_tree() and debug.get_node_or_null("%DevCard") != null, "debug: the Developer section")
	var order: Array[Node] = [debug.variant_control(), debug.export_log_button(), debug.debug_physics_toggle(), debug.reset_progress_button(), debug.unlock_levels_button(), debug.own_all_skins_button(), debug.unlock_earned_skins_button(), debug.ad_mode_control(), debug.reset_ad_counters_button(), debug.leaderboard_mode_control(), debug.leaderboard_mode_control_more()]
	var last_y: float = -1.0
	for node: Node in order:
		var control: Control = node as Control
		assert_true(debug.dev_section().is_ancestor_of(control), "debug: %s is in the Developer section" % control.name)
		assert_true(control.get_global_rect().position.y >= last_y, "debug: %s keeps today's order" % control.name)
		last_y = control.get_global_rect().position.y
	debug.unlock_levels_button().pressed.emit()
	assert_eq(debug.status_text(), "All levels unlocked.", "debug: a developer message")
	assert_true(debug.dev_status_label().visible and debug.dev_section().is_ancestor_of(debug.dev_status_label()), "debug: at the end of the Developer section")
	return _end()


# --- C23: the confirm swap -------------------------------------------------------------------------------

## SOU-272: the confirm swap is now only the developer ones (Reset progress, Clear level
## progress), in a debug build. Their look is checked here as "Reset best score"'s was.
func test_c23_the_confirm_swap_shows_cancel_and_the_gold_action() -> bool:
	_begin()
	tree().root.size = Vector2i(1080, 1920)
	var screen: SettingsScreen = _settings(true)
	await _frames(2)
	screen.open()
	await _settle()
	var confirms: Array[Array] = [
		[screen.reset_progress_button(), "%ProgressCancelButton", "%ProgressConfirmButton", "Reset"],
		[screen.clear_levels_button(), "%LevelCancelButton", "%LevelConfirmButton", "Clear"],
	]
	for entry: Array in confirms:
		var opener: Button = entry[0]
		var cancel_button: Button = screen.get_node(str(entry[1])) as Button
		var action_button: Button = screen.get_node(str(entry[2])) as Button
		opener.pressed.emit()
		await _frames(2)
		screen.scroll().ensure_control_visible(action_button)
		await _frames(2)
		assert_true(not opener.is_visible_in_tree() and action_button.is_visible_in_tree(), "%s: the row swaps to the confirm" % opener.text)
		# Board, SOU-248 render review: Cancel and the action at the row label size (44 to
		# 30), the same size as a full-width row ("Export log"), not 64.
		for button: Button in [cancel_button, action_button]:
			var font_size: int = button.get_theme_font_size("font_size")
			assert_true(font_size >= UiTokens.SETTINGS_ROW_FONT_MIN and font_size <= UiTokens.SETTINGS_ROW_FONT, "%s: %s is at the row label size (%d)" % [opener.text, button.text, font_size])
			assert_eq(font_size, screen.export_log_button().get_theme_font_size("font_size"), "%s: %s reads as a full-width row" % [opener.text, button.text])
		var cancel: Rect2 = cancel_button.get_global_rect()
		var action: Rect2 = action_button.get_global_rect()
		assert_true(_near(cancel.size.x, 396.0, 0.5) and _near(cancel.size.y, 136.0, 0.5), "%s: Cancel is 396 x 136 (%s)" % [opener.text, cancel.size])
		assert_true(_near(action.size.x, 396.0, 0.5) and _near(action.size.y, 136.0, 0.5), "%s: the action is 396 x 136 (%s)" % [opener.text, action.size])
		assert_eq(_plate(cancel_button), BACK_ART, "%s: Cancel on button_back" % opener.text)
		assert_eq(str(action_button.get_meta("plate", "")), "home_play", "%s: the action on home_play" % opener.text)
		assert_eq(action_button.text, str(entry[3]), "%s: today's text" % opener.text)
		cancel_button.pressed.emit()
		await _frames(1)
		assert_true(opener.is_visible_in_tree() and not action_button.is_visible_in_tree(), "%s: Cancel goes back" % opener.text)
	return _end()


## The release panel follows its content (Board, SOU-248 render review). Its confirm used
## to show this; with no confirm in a release build (SOU-272), the Privacy section leaving
## does: the panel shrinks, Back stays 24 under it and the group stays centred.
func test_c23_the_release_panel_refits_when_its_content_changes() -> bool:
	_begin()
	tree().root.size = Vector2i(1080, 1920)
	var screen: SettingsScreen = _settings(false)
	await _frames(2)
	screen.open()
	await _settle()
	var before: Rect2 = screen.panel().get_global_rect()
	assert_true(screen.privacy_card_visible(), "the Privacy section shows at first")
	(screen.ad_service_override as AdServiceDebugStub).privacy_required = false
	screen.privacy_url = ""
	screen.refresh()
	await _frames(3)
	assert_true(not screen.privacy_card_visible(), "no Privacy section now")
	var after: Rect2 = screen.panel().get_global_rect()
	assert_true(after.size.y < before.size.y - 100.0, "the panel shrinks with its content (%.0f -> %.0f)" % [before.size.y, after.size.y])
	assert_true(_near(after.size.y, ceilf(screen.fit_height() + 96.0)), "it fits the content")
	assert_true(_near(screen.back_button().get_global_rect().position.y, after.end.y + 24.0), "Back stays 24 under the panel")
	var s_top: float = 24.0
	var s_bot: float = 1920.0 - 56.0
	var top: float = screen.title_ribbon().get_global_rect().position.y
	assert_true(_near(after.position.y - 144.0 - s_top, s_bot - screen.back_button().get_global_rect().end.y), "the group stays centred")
	var bar: ScrollBar = screen.scroll().get_v_scroll_bar()
	assert_true(bar.max_value - bar.page <= 0.5, "the release content still fits")
	assert_true(top >= s_top - 0.5, "the title stays below S_top")
	return _end()


# --- C29: nothing runs while hidden ---------------------------------------------------------------------

func test_c29_close_stops_the_rays_and_ends_a_slide() -> bool:
	_begin()
	var screen: SettingsScreen = _settings(false)
	await _frames(2)
	screen.open()
	screen.set_reduce_motion(false)
	await _frames(2)
	assert_true(screen.backdrop().is_moving(), "open: the rays drift")
	var sound: ToggleSwitch = screen.sound_toggle()
	sound.set_value(false)
	sound.button_pressed = true
	assert_true(sound.is_sliding(), "a slide runs")
	screen.close()
	assert_true(not sound.is_sliding(), "closed: the slide ended")
	_check_switch(sound)
	for tween: Tween in screen.backdrop().looping_tweens():
		assert_true(not tween.is_valid(), "closed: no looping tween is valid")
	assert_true(not screen.backdrop().is_moving(), "closed: the rays stand")
	screen.open()
	screen.set_reduce_motion(true)
	await _frames(1)
	assert_true(not screen.backdrop().is_moving(), "Reduce Motion: the rays stand")
	return _end()


# --- C32: the render tool --------------------------------------------------------------------------------

func test_c32_the_render_tool_renders_pause_and_settings_headless() -> bool:
	var path: String = "res://tools/render_phase4.gd"
	var source: String = FileAccess.get_file_as_string(path)
	var code: String = ""
	for line: String in source.split("\n"):
		var cut: int = line.find("#")
		code += (line if cut < 0 else line.substr(0, cut)) + "\n"
	for name: String in ["UiRoot", "PauseScreen", "SettingsScreen"]:
		assert_true(not code.contains(name), "the tool's code does not name %s" % name)
	assert_true(source.contains("--screen=pause") and source.contains("--screen=settings") and source.contains("--audio-driver Dummy"), "the run commands are documented, muted")
	var script: GDScript = load(path) as GDScript
	var renderer_script: GDScript = script.get_script_constant_map().get("Renderer") as GDScript if script != null else null
	assert_true(renderer_script != null, "the tool has its Renderer")
	if renderer_script == null:
		return true
	var constants: Dictionary = renderer_script.get_script_constant_map()
	var pause_cases: Array = constants.get("PAUSE_CASES", []) as Array
	var settings_cases: Array = constants.get("SETTINGS_CASES", []) as Array
	assert_eq(renderer_script.call("cases_of", "pause"), pause_cases, "--screen=pause renders the Pause cases")
	assert_eq(renderer_script.call("cases_of", "settings"), settings_cases, "--screen=settings renders the Settings cases")
	for case_name: String in ["pause_endless", "pause_level_tilt", "pause_over_hud"]:
		assert_true(pause_cases.has(case_name), "the tool renders %s" % case_name)
	for case_name: String in ["settings_release", "settings_debug_bottom", "settings_confirm"]:
		assert_true(settings_cases.has(case_name), "the tool renders %s" % case_name)
	var original: Vector2i = tree().root.size
	var renderer: Object = renderer_script.new()
	renderer.set("capture", false)
	var sizes: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1440, 1920)]
	renderer.set("sizes", sizes)
	var cases: Array[String] = []
	for case_name: String in pause_cases + settings_cases:
		cases.append(case_name)
	renderer.set("cases", cases)
	await renderer.call("render_all", tree().root)
	tree().root.size = original
	assert_eq(int(renderer.get("failures")), 0, "every Pause and Settings case shows what it should")
	assert_eq((renderer.get("written") as Array).size(), cases.size() * 2 * sizes.size(), "one frame per case, inset and size")
	for written: String in renderer.get("written") as Array:
		assert_true(written.begins_with("res://art_src/review/SOU-248/"), "frames go to SOU-248's review folder (%s)" % written)
	# Board, SOU-248 render review: the closing message named SOU-245 for these frames.
	assert_eq(renderer.call("written_dirs"), PackedStringArray(["res://art_src/review/SOU-248/"]), "the message names the folder the frames went to")
	assert_true(source.contains("renderer.written_dirs()"), "the message prints the folders written")
	assert_true(not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("user://render_phase4_memory/")), "nothing was saved")
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
