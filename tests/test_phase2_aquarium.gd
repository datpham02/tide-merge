extends TestCase
## SOU-231: the Phase 2 My Aquarium (docs/design/phase2-revamp/phase2-design.md part 9,
## P1 to P18, P27, P29; the Board's notes on the mock win over the spec). The layout at
## the four sizes with and without insets, the tank's layers, the backdrop, the
## residents (the 120 s simulation of P9 to P12 runs on `Aquarium.resident_state` and the
## real body rectangles of every shipped creature set, no scene), selection and drag,
## the cards of every state, the tabs, the bar, the motion stopping while the screen is
## hidden and the art budget. Rectangles are the real `get_global_rect()` of the nodes
## after the screen opened and settled. `UiRoot` runs on its own with temporary files.

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]
const INSETS: Array[Vector2] = [Vector2.ZERO, Vector2(120.0, 60.0)]
const TANK_WIDTH: float = 952.0
## The six water heights of 2.2.
const WATERS: Array[float] = [929.0, 749.0, 1409.0, 1229.0, 1649.0, 1469.0]
const STEPS: int = 1200
const STEP_S: float = 0.1
const PHASE2_ART: String = "res://assets/ui/art/phase2/"

var SETTINGS_PATH: String = unique_user_path("test_phase2_aquarium_settings.cfg")
var PROGRESS_PATH: String = unique_user_path("test_phase2_aquarium_progress.cfg")
var BALANCE_COPY: String = unique_user_path("test_phase2_aquarium_balance.json")

var _ui: UiRoot = null
var _economy: Economy = null
var _original_size: Vector2i = Vector2i.ZERO


func _remove_files() -> void:
	for path: String in [SETTINGS_PATH, PROGRESS_PATH, PROGRESS_PATH + ".bak", PROGRESS_PATH + ".tmp", BALANCE_COPY]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _start(coins: int) -> UiRoot:
	_remove_files()
	var balance: Balance = Balance.load_default()
	_economy = Economy.new(ProgressStore.load_from(balance, PROGRESS_PATH), balance)
	_economy.grant_start_inventory()
	_economy.store.coins = coins
	_economy.store.save()
	_ui = (load(UI_SCENE) as PackedScene).instantiate() as UiRoot
	_ui.setup(SettingsStore.load_from(SETTINGS_PATH), null, _economy)
	_original_size = tree().root.size
	tree().root.add_child(_ui)
	await tree().process_frame
	return _ui


func _stop() -> bool:
	tree().root.size = _original_size
	if _ui != null:
		tree().root.remove_child(_ui)
		_ui.free()
		_ui = null
	_remove_files()
	return true


## The screen at `size` with `insets`, opened (or kept open) and settled (the 0.24 s pop
## is over).
func _open_at(size: Vector2i, insets: Vector2) -> AquariumScreen:
	tree().root.size = size
	await step_physics(4)
	var screen: AquariumScreen = _ui.aquarium_screen
	screen.set_insets(insets.x, insets.y)
	if not _ui.aquarium_open():
		_ui.open_aquarium()
	await step_physics(30)
	await tree().process_frame
	await tree().process_frame
	return screen


func _tag(size: Vector2i, insets: Vector2) -> String:
	return "%dx%d T%d/B%d" % [size.x, size.y, int(insets.x), int(insets.y)]


func _near(actual: float, expected: float, tolerance: float = 2.0) -> bool:
	return absf(actual - expected) <= tolerance


func _card(screen: AquariumScreen, item_id: String, tab: int) -> DecorCard:
	screen.select_tab(tab)
	return screen.card_for(item_id)


## The control's rectangle at rest (a press scales a button about its pivot).
func _rect(control: Control) -> Rect2:
	var origin: Vector2 = control.get_global_transform().origin - control.pivot_offset * (Vector2.ONE - control.scale)
	return Rect2(origin, control.size)


# --- P1, P2, P5: the layout -------------------------------------------------------------------

func test_p1_p2_p5_every_rectangle_of_2_1_holds_at_the_eight_sizes_and_nothing_overlaps() -> bool:
	await _start(1000)
	var by_size: Dictionary = {}
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var screen: AquariumScreen = await _open_at(size, insets)
			var tag: String = _tag(size, insets)
			var cx: float = float(size.x) * 0.5
			var s_top: float = insets.x + 24.0
			var s_bot: float = float(size.y) - insets.y - 56.0
			var title: Rect2 = _rect(screen.title_ribbon())
			var pill: Rect2 = _rect(screen.coin_pill())
			var tank: Rect2 = _rect(screen.tank())
			var tabs: Rect2 = _rect(screen.tabs_row())
			var strip: Rect2 = _rect(screen.strip())
			var back: Rect2 = _rect(screen.back_button())
			# P1: the rectangles of 2.1 / 2.2.
			assert_true(_near(title.position.x, cx - 500.0) and title.position.y >= s_top - 2.0 and title.end.y <= s_top + 122.0, "%s: the ribbon is in its box at cx - 500, S_top (%s)" % [tag, title])
			assert_true(title.size.x <= 562.0 and title.size.y <= 122.0, "%s: the ribbon fits 560 x 120 (%s)" % [tag, title.size])
			assert_true(_near(pill.end.x, cx + 500.0) and _near(pill.get_center().y, s_top + 60.0) and _near(pill.size.x, 400.0) and _near(pill.size.y, 96.0), "%s: the coin pill is 400 x 96, right at cx + 500, centred on S_top + 60 (%s)" % [tag, pill])
			assert_true(_near(tank.position.x, cx - 476.0) and _near(tank.size.x, 952.0), "%s: the tank is 952 wide at cx - 476 (%s)" % [tag, tank])
			assert_true(_near(tank.position.y, s_top + 144.0) and _near(tank.end.y, s_bot - 620.0), "%s: the tank is S_top + 144 to S_bot - 620 (%s)" % [tag, tank])
			assert_true(_near(tabs.position.y, s_bot - 596.0) and _near(tabs.size.x, 916.0) and _near(tabs.get_center().x, cx), "%s: the tabs are 916 wide, centred, at S_bot - 596 (%s)" % [tag, tabs])
			assert_true(_near(strip.position.x, cx - 476.0) and _near(strip.position.y, s_bot - 440.0) and _near(strip.size.x, 952.0) and _near(strip.size.y, 280.0), "%s: the strip is 952 x 280 at S_bot - 440 (%s)" % [tag, strip])
			assert_true(_near(back.position.x, cx - 476.0) and _near(back.position.y, s_bot - 136.0) and _near(back.size.x, 952.0) and _near(back.size.y, 136.0), "%s: Back is 952 x 136 at S_bot - 136 (%s)" % [tag, back])
			assert_true(_near(back.end.y - tabs.position.y, 596.0) and _near(back.end.y, s_bot), "%s: the stack is 596 tall and ends at S_bot" % tag)
			var tank_area: float = tank.get_area()
			for other: Rect2 in [title, pill, tabs, strip, back]:
				assert_true(tank_area > other.get_area(), "%s: the tank is the largest element" % tag)
			# Put away and Done (an item selected).
			if screen.tank().selected_index() < 0:
				_select_something(screen)
			await step_physics(2)
			await tree().process_frame
			var put_away: Rect2 = _rect(screen.put_away_button())
			var done: Rect2 = _rect(screen.done_button())
			assert_true(screen.put_away_button().visible and screen.done_button().visible, "%s: Put away and Done show with an item selected" % tag)
			assert_true(_near(put_away.position.x, cx - 476.0) and _near(put_away.size.x, 464.0) and _near(put_away.size.y, 136.0) and _near(put_away.position.y, s_bot - 136.0), "%s: Put away is 464 x 136 on the left (%s)" % [tag, put_away])
			assert_true(_near(done.end.x, cx + 476.0) and _near(done.size.x, 464.0) and _near(done.size.y, 136.0) and _near(done.position.x - put_away.end.x, 24.0), "%s: Done is 464 x 136 on the right, 24 apart (%s)" % [tag, done])
			# P2: no two intersect; every control at least 132 px; cards 232 x 280.
			var named: Dictionary = {"title": title, "pill": pill, "tank": tank, "strip": strip, "back": back, "put_away": put_away, "done": done}
			for index: int in range(screen.tab_buttons().size()):
				var tab_rect: Rect2 = _rect(screen.tab_buttons()[index])
				named["tab%d" % index] = tab_rect
				assert_true(tab_rect.size.x >= 132.0 and tab_rect.size.y >= 132.0, "%s: tab %d is at least 132 px (%s)" % [tag, index, tab_rect.size])
			var keys: Array = named.keys()
			for a: int in range(keys.size()):
				for b: int in range(a + 1, keys.size()):
					if (keys[a] == "back" and (keys[b] == "put_away" or keys[b] == "done")) or (keys[b] == "back" and (keys[a] == "put_away" or keys[a] == "done")):
						continue
					assert_true(not (named[keys[a]] as Rect2).intersects(named[keys[b]] as Rect2), "%s: %s and %s do not overlap" % [tag, keys[a], keys[b]])
			for rect: Rect2 in [back, put_away, done]:
				assert_true(rect.size.x >= 132.0 and rect.size.y >= 132.0, "%s: a bar button is at least 132 px" % tag)
			for card: DecorCard in screen.cards():
				var card_rect: Rect2 = card.get_global_rect()
				assert_true(_near(card_rect.size.x, 232.0, 1.0) and _near(card_rect.size.y, 280.0, 1.0), "%s: a card is 232 x 280 (%s)" % [tag, card_rect.size])
			screen.tank().deselect()
			by_size["%d/%d/%d" % [size.x, size.y, int(insets.x)]] = named
	# P5: 1440 x 1920 equals 1080 x 1920 shifted by 180.
	for top: int in [0, 120]:
		var narrow: Dictionary = by_size["1080/1920/%d" % top]
		var wide: Dictionary = by_size["1440/1920/%d" % top]
		for key: String in narrow.keys():
			var a: Rect2 = narrow[key]
			var b: Rect2 = wide[key]
			assert_true(_near(b.position.x - a.position.x, 180.0) and _near(b.position.y, a.position.y) and _near(b.size.x, a.size.x) and _near(b.size.y, a.size.y), "T%d: %s at 1440 is the 1080 one + 180 (%s vs %s)" % [top, key, a, b])
	return _stop()


func _select_something(screen: AquariumScreen) -> void:
	var rules: Aquarium = screen.rules()
	if rules.placement_count() == 0:
		rules.tap_card("seagrass")
		screen.tank().refresh()
	screen.tank().select(0)


## Labels and icons sit inside their plates (the real rectangles, after the font sizes
## were set): the title on the ribbon, the number between the coin and the pill's end.
func test_the_title_and_the_coin_number_sit_inside_their_art_at_every_size() -> bool:
	await _start(0)
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var screen: AquariumScreen = await _open_at(size, insets)
			var tag: String = _tag(size, insets)
			var ribbon: Rect2 = screen.title_ribbon().get_global_rect()
			var label: Rect2 = screen.title_label().get_global_rect()
			assert_true(ribbon.grow(0.5).encloses(label), "%s: the title label lies on the ribbon (%s in %s)" % [tag, label, ribbon])
			assert_true(screen.title_label().text == "My Aquarium", "%s: the title reads My Aquarium" % tag)
			# Board on SOU-231: the words stay between the two stars, 14 px from each. The
			# label is as wide as its words and their outline.
			var factor: float = ribbon.size.x / AquariumTokens.RIBBON_FILE.x
			var left_star_end: float = ribbon.position.x + AquariumTokens.RIBBON_STAR_LEFT_END * factor
			var right_star_start: float = ribbon.position.x + AquariumTokens.RIBBON_STAR_RIGHT_START * factor
			var font_size: int = screen.title_label().get_theme_font_size("font_size")
			var words: float = screen.title_label().get_theme_font("font").get_string_size("My Aquarium", HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
			assert_true(label.size.x >= words - 0.5, "%s: the label holds its words (%.1f >= %.1f)" % [tag, label.size.x, words])
			assert_true(label.position.x - left_star_end >= 14.0 - 0.5, "%s: 14 px between the left star and the title (%.1f)" % [tag, label.position.x - left_star_end])
			assert_true(right_star_start - label.end.x >= 14.0 - 0.5, "%s: 14 px between the title and the right star (%.1f)" % [tag, right_star_start - label.end.x])
			assert_true(font_size >= 40 and font_size <= 46, "%s: the title is about 46 px (%d)" % [tag, font_size])
			for balance: int in [0, 2450, 9999999]:
				screen.coin_pill().show_balance(balance)
				await tree().process_frame
				var pill: Rect2 = screen.coin_pill().get_global_rect()
				var number: Rect2 = (screen.coin_pill() as AquariumCoinPill).number_label().get_global_rect()
				assert_true(_near(pill.size.x, 400.0) and _near(pill.size.y, 96.0), "%s: the pill stays 400 x 96 for %d (%s)" % [tag, balance, pill.size])
				assert_true(number.position.x >= pill.position.x + 100.0 - 0.5 and number.end.x <= pill.position.x + 376.0 + 0.5, "%s: %d sits between the coin and the right end (%s in %s)" % [tag, balance, number, pill])
				assert_true(_near(number.get_center().x, pill.position.x + 238.0), "%s: %d is centred between the coin and the right end" % [tag, balance])
			assert_true(screen.find_children("*", "TextureButton", true, false).is_empty() and not _has_plus(screen), "%s: no + on the coin pill" % tag)
	return _stop()


func _has_plus(screen: AquariumScreen) -> bool:
	for node: Node in screen.find_children("*", "Button", true, false):
		if (node as Button).text == "+" or String(node.name).contains("Plus"):
			return true
	return false


# --- P3, P4: the tank's layers and the backdrop ---------------------------------------------

func test_p3_the_tank_layers_are_in_the_order_of_2_3_and_only_items_take_touches() -> bool:
	await _start(1000)
	var screen: AquariumScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	var tank: AquariumTank = screen.tank()
	assert_eq(tank.layer_names(), ["Backdrop", "Light", "Residents", "Front", "Items", "Effects", "Frame"], "the layers back to front")
	assert_true(tank.get_node("Front").get_index() < tank.get_node("Items").get_index(), "the front plants are behind the Items layer")
	assert_true(tank.get_node("Residents").get_index() < tank.get_node("Front").get_index(), "and in front of the residents")
	for layer: Control in [tank.backdrop(), tank.light(), tank.get_node("Front") as Control, tank.frame()]:
		assert_eq(layer.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s ignores the mouse" % layer.name)
	for plant: TextureRect in tank.front_plants():
		assert_eq(plant.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s ignores the mouse" % plant.name)
		# Board note: about 200 x 323, in the bottom corners.
		assert_true(_near(plant.size.x, 200.0) and _near(plant.size.y, 323.0), "%s is 200 x 323 (%s)" % [plant.name, plant.size])
		assert_true(_near(plant.position.y + plant.size.y, tank.size.y - 16.0), "%s stands 16 px above the glass's bottom" % plant.name)
	assert_true(_near(tank.front_plants()[0].position.x, 16.0) and _near(tank.front_plants()[1].position.x + 200.0, tank.size.x - 16.0), "the plants are in the left and right corners, 16 px in")
	assert_eq(tank.frame().texture.resource_path, PHASE2_ART + "tank_frame2.png", "the frame is tank_frame2")
	assert_true(tank.frame().patch_margin_left == 96 and tank.frame().patch_margin_top == 96 and tank.frame().patch_margin_right == 96 and tank.frame().patch_margin_bottom == 104, "its nine-patch is 96 / 96 / 96 / 104 (README, Director decision 2)")
	# A tap on a front plant over empty water does nothing; over a placed item it selects it.
	var plant_rect: Rect2 = Rect2(tank.front_plants()[0].position, tank.front_plants()[0].size)
	var over_plant: Vector2 = tank.global_position + plant_rect.position + Vector2(plant_rect.size.x * 0.5, plant_rect.size.y * 0.3)
	await _finger(over_plant)
	assert_eq(tank.selected_index(), -1, "a tap on a front plant over empty water selects nothing")
	assert_eq(screen.rules().placement_count(), 0, "and places nothing")
	screen.rules().tap_card("pebbles")
	tank.refresh()
	screen.rules().move(0, 120, Aquarium.FLOOR_Y)
	tank.refresh()
	tank.deselect()
	var item: Control = tank.item_node(0)
	var on_item: Vector2 = item.position - Vector2(0.0, tank.canvas_scale() * 30.0)
	assert_true(plant_rect.has_point(on_item), "the test point is on the plant (%s in %s)" % [on_item, plant_rect])
	await _finger(tank.global_position + on_item)
	assert_eq(tank.selected_index(), 0, "a tap on a front plant over a placed item selects the item")
	return _stop()


func test_p4_the_backdrop_is_bottom_anchored_never_stretched_and_clipped_to_the_glass() -> bool:
	await _start(0)
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var screen: AquariumScreen = await _open_at(size, insets)
			var tag: String = _tag(size, insets)
			var tank: AquariumTank = screen.tank()
			var art: Rect2 = tank.backdrop().art_rect()
			assert_true(_near(art.size.x, 952.0, 0.5) and _near(art.size.y, 1800.0, 0.5), "%s: the backdrop is drawn 952 x 1800, never stretched (%s)" % [tag, art.size])
			assert_true(_near(art.end.y, tank.size.y, 0.5), "%s: anchored to the tank's bottom" % tag)
			assert_true(_near(-art.position.y, 1800.0 - tank.size.y, 0.5), "%s: the top %.0f px are cropped" % [tag, 1800.0 - tank.size.y])
			assert_true(_near(tank.size.y - tank.sand_top(), 147.0, 0.5), "%s: the sand top is 147 px above the tank's bottom" % tag)
			assert_eq(tank.clip_children, CanvasItem.CLIP_CHILDREN_ONLY, "%s: every layer is clipped to the glass" % tag)
			assert_eq(tank.glass_radius(), 48, "%s: the glass has radius 48" % tag)
	var rules: Aquarium = _ui.aquarium_screen.rules()
	for item_id: String in ["blue_lagoon", "sunset_reef", "deep_blue", "kelp_forest"]:
		assert_eq(rules.art_path(item_id), PHASE2_ART + "tank_back_%s.png" % item_id, "%s loads from assets/ui/art/phase2" % item_id)
		var texture: Texture2D = rules.texture(item_id)
		assert_true(texture != null and texture.get_size() == Vector2(952.0, 1800.0), "%s is 952 x 1800" % item_id)
	return _stop()


# --- P6 to P8, P13: residents in the scene ------------------------------------------------------

func test_p6_p8_p13_residents_have_no_bubble_follow_their_row_and_larger_sizes_are_behind() -> bool:
	await _start(0)
	for creature_size: int in range(1, 12):
		_economy.unlock_book_entry(creature_size)
	var screen: AquariumScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	var tank: AquariumTank = screen.tank()
	assert_eq(tank.resident_sizes(), [11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1], "larger sizes first (drawn behind)")
	var last_diameter: float = 0.0
	for creature_size: int in range(1, 12):
		var visual: PieceVisual = tank.resident_node(creature_size)
		assert_true(not (visual.get_node("Squash/BubbleBack") as CanvasItem).visible and not (visual.get_node("Squash/BubbleFront") as CanvasItem).visible, "size %d: no bubble" % creature_size)
		assert_true((visual.get_node("Squash/Base") as CanvasItem).visible, "size %d: the body shows" % creature_size)
		var diameter: float = tank.resident_radius(creature_size) * 2.0
		assert_true(diameter >= last_diameter - 2.0, "size %d: the bubble diameters do not decrease (%.1f after %.1f)" % [creature_size, diameter, last_diameter])
		last_diameter = maxf(last_diameter, diameter)
	var blue: Vector2 = tank.resident_body_rect(11).size
	# SOU-246: the AI blue whale's body measures 208.3 x 101.2 here (Board run 2); was 219 x 116 with the old SVG art.
	assert_true(absf(blue.x - 208.0) <= 20.8 and absf(blue.y - 101.0) <= 10.1, "the blue whale's body is 208 x 101 (+/- 10 %%): %s" % blue)
	# P8: each row turns at its widest body / 2 + 1 %.
	for creature_size: int in range(1, 12):
		var widest: float = 0.0
		for other: int in screen.rules().resident_row(creature_size):
			widest = maxf(widest, tank.body_size(other).x)
		var expected: float = widest / tank.size.x * 100.0 * 0.5 + 1.0
		assert_true(absf(tank.row_low(creature_size) - expected) <= 0.05, "size %d turns at %.2f %% (%.2f)" % [creature_size, expected, tank.row_low(creature_size)])
	assert_eq(screen.rules().resident_row(1), [1, 3], "R1 is {1, 3}")
	assert_eq(screen.rules().resident_row(9), [9, 10], "R5 is {9, 10}")
	assert_eq(screen.rules().resident_row(11), [11], "R6 is {11}")
	# P13: the hit circle is the body's larger half side (at least 48), centred on the body.
	tank.set_reduce_motion(true)
	await tree().process_frame
	var body: Rect2 = tank.resident_body_rect(11)
	var reach: float = maxf(body.size.x, body.size.y) * 0.5
	var taps: int = screen.sound().count("ui_tap")
	var point: Vector2 = body.get_center() + Vector2(-(reach - 3.0), 0.0)
	tank.touch_down(point)
	tank.touch_up(point)
	assert_eq(screen.sound().count("ui_tap"), taps + 1, "a tap inside the blue whale's hit circle plays ui_tap")
	assert_true(is_equal_approx(screen.sound().last_pitch, 1.0 + 11.0 * 0.04), "at 1.0 + size x 0.04")
	tank.set_reduce_motion(false)
	return _stop()


# --- P7 to P12: the resident rules and the simulation -------------------------------------------

func _rules_with(balance: Balance) -> Aquarium:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PROGRESS_PATH))
	var economy: Economy = Economy.new(ProgressStore.load_from(balance, PROGRESS_PATH), balance)
	return Aquarium.new(economy)


func test_p7_the_resident_layout_is_the_table_of_3_2_read_from_the_balance_file() -> bool:
	var rules: Aquarium = _rules_with(Balance.load_default())
	var table: Dictionary = {
		"lane": [0.100, 0.207, 0.100, 0.207, 0.345, 0.345, 0.500, 0.500, 0.695, 0.695, 0.880],
		"start_x": [20, 45, 70, 90, 15, 62, 40, 85, 20, 62, 41],
		"direction": [1, -1, 1, -1, 1, 1, -1, -1, 1, 1, -1],
		"speed": [6, 5.5, 6, 5.5, 5, 5, 4.5, 4.5, 4, 4, 3],
		"scale": [0.75, 0.75, 0.75, 0.75, 0.6, 0.6, 0.6, 0.52, 0.52, 0.46, 0.46],
	}
	for creature_size: int in range(1, 12):
		var layout: Dictionary = rules.resident_layout(creature_size)
		for key: String in table.keys():
			assert_true(is_equal_approx(float(layout[key]), float((table[key] as Array)[creature_size - 1])), "size %d: %s is %s (%s)" % [creature_size, key, (table[key] as Array)[creature_size - 1], layout[key]])
	assert_eq(rules.resident_layout(7), _rules_with(Balance.load_default()).resident_layout(7), "two runs give the same layout")
	# A value changed in a copy of the balance file changes the result.
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json")) as Dictionary
	var group: Dictionary = data["aquarium"] as Dictionary
	var starts: Array = group["aquarium_start_x"] as Array
	starts[0] = 33
	var file: FileAccess = FileAccess.open(BALANCE_COPY, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var copy: Aquarium = _rules_with(Balance.load_from(BALANCE_COPY))
	assert_true(is_equal_approx(float(copy.resident_layout(1)["start_x"]), 33.0), "the copy's start_x 33 is read (%s)" % copy.resident_layout(1)["start_x"])
	_remove_files()
	return true


## The body box size (px, tank 952 wide) of every size in a creature set: the opaque
## rectangle of its base texture at the resident radius.
func _bodies_of(textures: CreatureTextures, balance: Balance, rules: Aquarium) -> Dictionary:
	var bodies: Dictionary = {}
	for creature_size: int in range(1, 12):
		var base: Texture2D = textures.get_layer(balance.creature_id(creature_size), CreatureTextures.LAYER_BASE)
		var radius: float = balance.radius_units(creature_size) * TANK_WIDTH / 100.0 * float(rules.resident_layout(creature_size)["scale"])
		bodies[creature_size] = MenuOceanLife.opaque_rect(base).size * CreatureTextures.scale_for_radius(radius)
	return bodies


func _sets() -> Array[String]:
	var sets: Array[String] = [""]
	var catalog: SkinCatalog = SkinCatalog.load_default()
	for set_id: String in catalog.ids_in(SkinCatalog.CATEGORY_CREATURE_SET):
		if not catalog.is_default(set_id):
			sets.append(set_id)
	return sets


func _overlap(a: Rect2, b: Rect2) -> float:
	var cut: Rect2 = a.intersection(b)
	if cut.size.x <= 0.0 or cut.size.y <= 0.0:
		return 0.0
	return cut.get_area() / minf(a.get_area(), b.get_area())


func test_p8_to_p12_the_120_s_simulation_meets_the_rules_for_every_set_and_water_height() -> bool:
	var balance: Balance = Balance.load_default()
	var rules: Aquarium = _rules_with(balance)
	var summary: PackedStringArray = []
	for set_id: String in _sets():
		var tag_set: String = "Classic" if set_id.is_empty() else set_id
		var bodies: Dictionary = _bodies_of(CreatureTextures.for_set(set_id), balance, rules)
		var widths: Dictionary = {}
		for creature_size: int in range(1, 12):
			widths[creature_size] = (bodies[creature_size] as Vector2).x / TANK_WIDTH * 100.0
		var lows: Dictionary = {}
		for creature_size: int in range(1, 12):
			lows[creature_size] = rules.row_turn_low(creature_size, widths)
		# x and the bob do not depend on the water height: sample them once.
		var xs: Array[PackedFloat64Array] = []
		var bobs: Array[PackedFloat64Array] = []
		for creature_size: int in range(1, 12):
			var x_line: PackedFloat64Array = []
			var bob_line: PackedFloat64Array = []
			var low: float = float(lows[creature_size])
			var half: float = float(widths[creature_size]) * 0.5
			for step: int in range(STEPS):
				var state: Dictionary = rules.resident_state(creature_size, float(step) * STEP_S, low)
				var x: float = float(state["x"])
				x_line.append(x)
				bob_line.append(float(state["bob"]))
				# P8: never outside [low, high]; the body inside the tank by the margin.
				if x < low - 0.001 or x > 100.0 - low + 0.001:
					assert_true(false, "%s size %d leaves its row span at %.1f s (%.2f)" % [tag_set, creature_size, float(step) * STEP_S, x])
				if x - half < 1.0 - 0.001 or x + half > 99.0 + 0.001:
					assert_true(false, "%s size %d's body leaves the margin at %.1f s" % [tag_set, creature_size, float(step) * STEP_S])
			xs.append(x_line)
			bobs.append(bob_line)
		for water: float in WATERS:
			var tag: String = "%s, water %.0f" % [tag_set, water]
			var longest: float = 0.0
			var longest_pair: String = ""
			var whale_max: float = 0.0
			var runs: Dictionary = {}
			var left_most: float = TANK_WIDTH
			var right_most: float = 0.0
			var top_gap: float = water
			var sand_gap: float = water
			for step: int in range(STEPS):
				var boxes: Array[Rect2] = []
				for creature_size: int in range(1, 12):
					var body: Vector2 = bodies[creature_size]
					var lane: float = _lane(rules, creature_size)
					var centre: Vector2 = Vector2(xs[creature_size - 1][step] / 100.0 * TANK_WIDTH, (lane + bobs[creature_size - 1][step]) * water)
					var box: Rect2 = Rect2(centre - body * 0.5, body)
					boxes.append(box)
					left_most = minf(left_most, box.position.x)
					right_most = maxf(right_most, box.end.x)
				top_gap = minf(top_gap, minf(boxes[0].position.y, boxes[2].position.y))
				sand_gap = minf(sand_gap, water - boxes[10].end.y)
				for a: int in range(11):
					for b: int in range(a + 1, 11):
						var share: float = _overlap(boxes[a], boxes[b])
						if step == 0:
							# P9: no two bodies intersect at opening.
							assert_true(share <= 0.0, "%s: sizes %d and %d overlap at opening (%.2f)" % [tag, a + 1, b + 1, share])
						var key: int = a * 11 + b
						if share > 0.35:
							runs[key] = float(runs.get(key, 0.0)) + STEP_S
							if float(runs[key]) > longest:
								longest = float(runs[key])
								longest_pair = "%d/%d" % [a + 1, b + 1]
						else:
							runs[key] = 0.0
						if a == 9 and b == 10:
							whale_max = maxf(whale_max, share)
			# P10, P11, P12.
			assert_true(longest <= 4.0, "%s: no pair over 35 %% for more than 4.0 s (longest %.1f s, %s)" % [tag, longest, longest_pair])
			assert_true(whale_max <= 0.35, "%s: whale and blue whale never over 35 %% (%.0f %%)" % [tag, whale_max * 100.0])
			assert_true(left_most <= 0.06 * TANK_WIDTH and right_most >= 0.94 * TANK_WIDTH, "%s: the fish reach within 6 %% of each wall (%.0f, %.0f)" % [tag, left_most, right_most])
			assert_true(top_gap <= 0.07 * water and top_gap >= 0.0, "%s: the top row reaches within 7 %% of the water's top (%.1f %%)" % [tag, top_gap / water * 100.0])
			assert_true(sand_gap <= 0.07 * water and sand_gap >= 0.0, "%s: the bottom row reaches within 7 %% of the sand (%.1f %%)" % [tag, sand_gap / water * 100.0])
			summary.append("%s: longest %.1f s (%s), whale %.0f %%, top %.1f %%, sand %.1f %%" % [tag, longest, longest_pair, whale_max * 100.0, top_gap / water * 100.0, sand_gap / water * 100.0])
		# P9 under Reduce Motion: every creature at its start, no bob.
		for water: float in WATERS:
			var still: Array[Rect2] = []
			for creature_size: int in range(1, 12):
				var state: Dictionary = rules.resident_state(creature_size, 30.0, float(lows[creature_size]), true)
				var body: Vector2 = bodies[creature_size]
				var centre: Vector2 = Vector2(float(state["x"]) / 100.0 * TANK_WIDTH, (_lane(rules, creature_size) + float(state["bob"])) * water)
				still.append(Rect2(centre - body * 0.5, body))
			for a: int in range(11):
				for b: int in range(a + 1, 11):
					assert_true(_overlap(still[a], still[b]) <= 0.0, "%s water %.0f, Reduce Motion: sizes %d and %d do not overlap" % [tag_set, water, a + 1, b + 1])
	print("  P10-P12 simulation:\n    " + "\n    ".join(summary))
	_remove_files()
	return true


var _lane_cache: Dictionary = {}


func _lane(rules: Aquarium, creature_size: int) -> float:
	if not _lane_cache.has(creature_size):
		_lane_cache[creature_size] = float(rules.resident_layout(creature_size)["lane"])
	return float(_lane_cache[creature_size])


# --- P14, P15: selection and drag -----------------------------------------------------------------

func _visible_outlines(tank: AquariumTank) -> int:
	var count: int = 0
	for node: Node in tank.find_children("Outline", "Control", true, false):
		if (node as Control).is_visible_in_tree():
			count += 1
	return count


func test_p14_selecting_shows_one_outline_and_one_landing_mark_under_the_item() -> bool:
	await _start(2000)
	for creature_size: int in [3, 7, 11]:
		_economy.unlock_book_entry(creature_size)
	var screen: AquariumScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	var tank: AquariumTank = screen.tank()
	_card(screen, "mossy_rock", 2).pressed.emit()
	var rock: int = tank.selected_index()
	_card(screen, "glow_jelly", 3).pressed.emit()
	var jelly: int = tank.selected_index()
	tank.deselect()
	assert_eq(_visible_outlines(tank), 0, "nothing selected: no outline")
	assert_true(not tank.landing_mark().visible, "and no mark")
	for index: int in [rock, jelly]:
		tank.select(index)
		await tree().process_frame
		assert_eq(_visible_outlines(tank), 1, "exactly one outline in the tank")
		assert_true(tank.outline_visible(index), "on the selected item")
		var mark: TextureRect = tank.landing_mark()
		assert_true(mark.visible, "one landing mark")
		var node: Control = tank.item_node(index)
		assert_eq(mark.get_index(), node.get_index() - 1, "the mark is just under the item in the Items layer")
		assert_eq(mark.get_parent(), tank.items_layer(), "in the Items layer")
		assert_eq(mark.mouse_filter, Control.MOUSE_FILTER_IGNORE, "it ignores touches")
		# Board on SOU-231: was 0.7 and 1.4 x (hardly visible).
		assert_true(is_equal_approx(mark.modulate.a, 1.0), "at full alpha")
		var centre: Vector2 = mark.position + mark.size * 0.5
		assert_true(_near(centre.x, node.position.x, 1.0), "the mark is under the item's x")
		assert_true(mark.size.x >= 120.0 - 0.5 and mark.size.y >= 30.0 - 0.5, "at least 120 x 30 (%s)" % mark.size)
		var item_id: String = String(screen.rules().placement_at(index)["id"])
		var item_width: float = float(DecorArt.used_rect(screen.rules().texture(item_id)).size.x) * tank.canvas_scale()
		assert_true(_near(mark.size.x, maxf(item_width * 1.9, 120.0), 0.5), "1.9 x the item's width (%.1f vs %.1f)" % [mark.size.x, item_width])
		assert_true(_near(mark.size.y, maxf(mark.size.x * 0.25, 30.0), 0.5), "0.25 x its width tall")
		if index == rock:
			assert_true(_near(centre.y, node.position.y, 1.0), "a floor item's mark lies at its base point (%.1f vs %.1f)" % [centre.y, node.position.y])
		else:
			assert_true(_near(centre.y, tank.sand_top() + 12.0, 1.0), "a water item's mark lies on the sand line (%.1f)" % centre.y)
	# Residents have no ring at all.
	for creature_size: int in [3, 7, 11]:
		assert_true(tank.resident_node(creature_size).find_children("Outline", "", true, false).is_empty(), "size %d has no ring" % creature_size)
	tank.deselect()
	assert_true(not tank.landing_mark().visible and _visible_outlines(tank) == 0, "deselect: outline and mark gone")
	return _stop()


func test_p15_the_held_item_is_in_front_the_order_is_rebuilt_and_the_mark_pulses() -> bool:
	await _start(2000)
	var screen: AquariumScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	var tank: AquariumTank = screen.tank()
	tank.set_reduce_motion(false)
	_card(screen, "glow_jelly", 3).pressed.emit()
	var jelly: int = tank.selected_index()
	_card(screen, "mossy_rock", 2).pressed.emit()
	_card(screen, "giant_clam", 2).pressed.emit()
	tank.deselect()
	await tree().process_frame
	var start: Vector2 = tank.item_node(jelly).position
	tank.touch_down(start)
	tank.touch_move(start + Vector2(120.0, 60.0))
	assert_true(tank.is_dragging(), "a drag")
	var held: Control = tank.item_node(jelly)
	assert_eq(held.get_index(), tank.items_layer().get_child_count() - 1, "while held the item is the last child of the Items layer")
	var shadow: TextureRect = held.get_node("Shadow") as TextureRect
	var art: TextureRect = held.get_node("Art") as TextureRect
	assert_true(_near(shadow.position.y - art.position.y, 24.0, 0.5) and is_equal_approx(shadow.modulate.a, 0.5), "its shadow drops to 24 px at 0.5")
	var mark: TextureRect = tank.landing_mark()
	assert_true(_near(mark.position.x + mark.size.x * 0.5, held.position.x, 1.0), "the mark follows its x")
	tank.touch_up(start + Vector2(120.0, 60.0))
	var order: Array[int] = []
	for child: Node in tank.items_layer().get_children():
		if child == mark:
			continue
		order.append(int(String(child.name).trim_prefix("Item")))
	assert_eq(order, screen.rules().draw_order(), "after the drop the order is draw_order()")
	assert_true(tank.is_mark_pulsing(), "the mark pulses")
	await step_physics(18)
	await tree().process_frame
	assert_true(not tank.is_mark_pulsing() and is_equal_approx(mark.scale.x, 1.0), "and is back at 1.0 within 0.2 s")
	assert_true(_near(shadow.position.y - art.position.y, 10.0, 0.5), "the shadow is back")
	# Reduce Motion: no pulse.
	tank.set_reduce_motion(true)
	var again: int = tank.selected_index()
	var at: Vector2 = tank.item_node(again).position
	tank.touch_down(at)
	tank.touch_move(at + Vector2(-100.0, 40.0))
	tank.touch_up(at + Vector2(-100.0, 40.0))
	assert_true(not tank.is_mark_pulsing(), "Reduce Motion: no pulse")
	tank.set_reduce_motion(false)
	return _stop()


func test_a_slide_moves_the_mark_with_the_item() -> bool:
	await _start(500)
	var screen: AquariumScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	var tank: AquariumTank = screen.tank()
	_card(screen, "fan_coral", 1).pressed.emit()
	var index: int = tank.selected_index()
	var target: Vector2 = Vector2(tank.size.x * 0.8, tank.size.y * 0.3)
	tank.touch_down(target)
	tank.touch_up(target)
	await step_physics(20)
	await tree().process_frame
	var mark: TextureRect = tank.landing_mark()
	assert_true(_near(mark.position.x + mark.size.x * 0.5, tank.item_node(index).position.x, 1.0), "the mark slid with the item")
	return _stop()


## The image of a texture, decompressed, for the pixel checks below.
func _image_of(texture: Texture2D) -> Image:
	var image: Image = texture.get_image()
	if image != null and image.is_compressed():
		image.decompress()
	return image


## The colour of a TextureRect's picture at a point of its parent (nearest texel; its
## material is the silhouette shader when it has one: RGB = tint, alpha = the texel's).
func _layer_colour(layer: TextureRect, image: Image, at: Vector2) -> Color:
	var uv: Vector2 = (at - layer.position) / layer.size
	if uv.x < 0.0 or uv.y < 0.0 or uv.x >= 1.0 or uv.y >= 1.0:
		return Color(0.0, 0.0, 0.0, 0.0)
	var texel: Color = image.get_pixel(int(uv.x * image.get_width()), int(uv.y * image.get_height()))
	var material: ShaderMaterial = layer.material as ShaderMaterial
	if material != null:
		var tint: Color = material.get_shader_parameter("tint") as Color
		texel = Color(tint.r, tint.g, tint.b, texel.a)
	return texel * layer.modulate


## The item's layers (shadow, outline copies, art) composited over `backdrop` at a
## point of the item node, in the order Godot draws them, with the canvas shaders the
## copies carry (the headless run has no renderer to read back).
func _composite(node: Control, image: Image, at: Vector2, backdrop: Color) -> Color:
	var layers: Array[TextureRect] = [node.get_node("Shadow") as TextureRect]
	var outline: Control = node.get_node("Outline") as Control
	if outline.visible:
		for copy: Node in outline.get_children():
			layers.append(copy as TextureRect)
	layers.append(node.get_node("Art") as TextureRect)
	var result: Color = backdrop
	for layer: TextureRect in layers:
		var colour: Color = _layer_colour(layer, image, at)
		result = Color(lerpf(result.r, colour.r, colour.a), lerpf(result.g, colour.g, colour.a), lerpf(result.b, colour.b, colour.a), 1.0)
	return result


func _gold_near(colour: Color) -> bool:
	var gold: Color = UiTokens.GOLD
	return absf(colour.r - gold.r) <= 0.06 and absf(colour.g - gold.g) <= 0.06 and absf(colour.b - gold.b) <= 0.06


## Board on SOU-231: the outline was a GOLD modulate (it multiplies, the navy rim of the
## art stayed dark). Now every copy is the picture as a flat gold shape, 7 px out: a
## pixel 3 px outside the item's left and right edge is gold on a dark and on a light
## backdrop, while selected and while held.
func test_the_selection_outline_is_flat_gold_just_outside_the_item_edge() -> bool:
	await _start(5000)
	var screen: AquariumScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	var tank: AquariumTank = screen.tank()
	tank.set_reduce_motion(true)
	var checked: int = 0
	# Items with no glow layer (a glow drawn over the outline is meant to tint it).
	for entry: Array in [["treasure_chest", 3], ["mossy_rock", 2], ["fan_coral", 1]]:
		_card(screen, String(entry[0]), int(entry[1])).pressed.emit()
		var index: int = tank.selected_index()
		assert_true(index >= 0, "%s placed and selected" % entry[0])
		var grab: Vector2 = Vector2.ZERO
		for held: bool in [false, true]:
			var node: Control = tank.item_node(index)
			if held:
				var picture: TextureRect = node.get_node("Art") as TextureRect
				var middle: Vector2 = Vector2(DecorArt.used_rect(picture.texture).get_center()) * picture.size.x / DecorArt.CANVAS
				grab = node.position + picture.position + middle
				tank.touch_down(grab)
				tank.touch_move(grab + Vector2(60.0, -40.0))
				assert_true(tank.is_dragging(), "%s: held" % entry[0])
				node = tank.item_node(index)
			await tree().process_frame
			assert_true(tank.outline_visible(index), "%s: the outline shows (held %s)" % [entry[0], held])
			var outline: Control = node.get_node("Outline") as Control
			assert_eq(outline.get_child_count(), 8, "eight copies")
			var art: TextureRect = node.get_node("Art") as TextureRect
			for copy: Node in outline.get_children():
				var material: ShaderMaterial = (copy as TextureRect).material as ShaderMaterial
				assert_true(material != null and material.shader.code == BookPicture.SILHOUETTE_CODE, "%s: a copy draws the flat silhouette" % entry[0])
				assert_eq(material.get_shader_parameter("tint") as Color, UiTokens.GOLD, "in gold")
				assert_eq((copy as TextureRect).modulate, Color.WHITE, "with no multiplying tint")
				assert_true(_near(((copy as TextureRect).position - art.position).length(), 7.0, 0.01), "7 px out")
			var image: Image = _image_of(art.texture)
			var scale_now: float = art.size.x / float(image.get_width())
			var used: Rect2i = DecorArt.used_rect(art.texture)
			var row: int = used.position.y + used.size.y / 2
			var first: int = -1
			var last: int = -1
			for x: int in range(used.position.x, used.end.x):
				if image.get_pixel(x, row).a > 0.5:
					if first < 0:
						first = x
					last = x
			assert_true(first >= 0, "%s has an opaque middle row" % entry[0])
			for side: Vector2 in [Vector2(art.position.x + float(first) * scale_now - 3.0, art.position.y + float(row) * scale_now), Vector2(art.position.x + float(last + 1) * scale_now + 3.0, art.position.y + float(row) * scale_now)]:
				assert_true(_layer_colour(art, image, side).a < 0.05, "%s: the point %s is outside the art" % [entry[0], side])
				for backdrop: Color in [Color("#0B2A4A"), Color("#F3E2B5")]:
					var seen: Color = _composite(node, image, side, backdrop)
					assert_true(_gold_near(seen), "%s (held %s): just outside the edge is gold on %s (%s vs %s)" % [entry[0], held, backdrop.to_html(false), seen.to_html(false), UiTokens.GOLD.to_html(false)])
					checked += 1
			if held:
				tank.touch_up(grab + Vector2(60.0, -40.0))
				await tree().process_frame
	assert_eq(checked, 24, "3 items x 2 states x 2 sides x 2 backdrops")
	tank.set_reduce_motion(false)
	return _stop()


## Board on SOU-231: the landing mark shows on both sides of a chest-sized item: its
## ring (select_mark's opaque part) reaches past the chest's own picture on the left and
## on the right, at full alpha.
func test_the_landing_mark_shows_on_both_sides_of_the_treasure_chest() -> bool:
	await _start(5000)
	for size: Vector2i in SIZES:
		var screen: AquariumScreen = await _open_at(size, Vector2.ZERO)
		var tank: AquariumTank = screen.tank()
		if screen.rules().placed_count("treasure_chest") == 0:
			_card(screen, "treasure_chest", 3).pressed.emit()
		var index: int = -1
		for at: int in range(screen.rules().placement_count()):
			if String(screen.rules().placement_at(at)["id"]) == "treasure_chest":
				index = at
		assert_true(index >= 0, "the chest is placed")
		tank.select(index)
		await tree().process_frame
		var node: Control = tank.item_node(index)
		var art: TextureRect = node.get_node("Art") as TextureRect
		var scale_now: float = art.size.x / DecorArt.CANVAS
		var used: Rect2i = DecorArt.used_rect(art.texture)
		var chest: Rect2 = Rect2(node.position + art.position + Vector2(used.position) * scale_now, Vector2(used.size) * scale_now)
		var mark: TextureRect = tank.landing_mark()
		var ring_px: Rect2 = MenuOceanLife.opaque_rect(mark.texture)
		var factor: Vector2 = mark.size / mark.texture.get_size()
		var ring: Rect2 = Rect2(mark.position + ring_px.position * factor, ring_px.size * factor)
		var tag: String = "%dx%d" % [size.x, size.y]
		assert_true(mark.visible and is_equal_approx(mark.modulate.a, 1.0), "%s: the mark shows at full alpha" % tag)
		assert_true(chest.position.x - ring.position.x >= 24.0, "%s: the ring shows left of the chest (%.0f px)" % [tag, chest.position.x - ring.position.x])
		assert_true(ring.end.x - chest.end.x >= 24.0, "%s: and right of it (%.0f px)" % [tag, ring.end.x - chest.end.x])
		tank.deselect()
	return _stop()


## Board on SOU-231: the blue whale opens clear of both front plants (start_x 41), at
## every size, its real body rectangle against the plants' drawn art.
func test_the_blue_whale_opens_clear_of_both_front_plants() -> bool:
	await _start(0)
	_economy.unlock_book_entry(11)
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var screen: AquariumScreen = await _open_at(size, insets)
			var tank: AquariumTank = screen.tank()
			tank.set_reduce_motion(true)
			await tree().process_frame
			var whale: Rect2 = tank.resident_body_rect(11)
			assert_true(whale.size.x > 0.0, "%s: the blue whale is in the tank" % _tag(size, insets))
			for plant: TextureRect in tank.front_plants():
				var texture_size: Vector2 = plant.texture.get_size()
				var factor: float = minf(plant.size.x / texture_size.x, plant.size.y / texture_size.y)
				var drawn_at: Vector2 = plant.position + (plant.size - texture_size * factor) * 0.5
				var opaque: Rect2 = MenuOceanLife.opaque_rect(plant.texture)
				var art: Rect2 = Rect2(drawn_at + opaque.position * factor, opaque.size * factor)
				assert_true(whale.position.x >= art.end.x or whale.end.x <= art.position.x, "%s: the blue whale (%s) opens clear of %s (%s)" % [_tag(size, insets), whale, plant.name, art])
			tank.set_reduce_motion(false)
	return _stop()


## Board on SOU-231: a backdrop card shows the picture's lower part (sand, plants and
## rocks), not its plain top.
func test_a_backdrop_card_shows_the_lower_part_of_its_picture() -> bool:
	await _start(0)
	var screen: AquariumScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	screen.select_tab(4)
	await tree().process_frame
	var seen: int = 0
	for card: DecorCard in screen.cards():
		var full: Texture2D = screen.rules().texture(card.item_id)
		var shown: AtlasTexture = card.picture_texture() as AtlasTexture
		assert_true(shown != null and shown.atlas == full, "%s: the card draws a part of the backdrop picture" % card.item_id)
		var region: Rect2 = shown.region
		var box: Vector2 = AquariumTokens.CARD_PICTURE.size
		assert_true(_near(region.end.y, full.get_size().y, 0.5) and _near(region.size.x, full.get_size().x, 0.5), "%s: the part is the full width at the bottom (%s)" % [card.item_id, region])
		assert_true(_near(region.size.x / region.size.y, box.x / box.y, 0.01), "%s: with the picture box's aspect" % card.item_id)
		assert_true(region.position.y >= full.get_size().y * 0.5, "%s: the lower part, not the top" % card.item_id)
		seen += 1
	assert_eq(seen, 4, "the four backdrops")
	return _stop()


# --- P16: the cards of every state ------------------------------------------------------------------

## The card's real rectangles: the state line inside the cream area with 14 px to its
## edges, the count chip inside the picture box's lower right and the card, the in-tank
## mark in the card's corner beside the picture box.
func _check_card_layout(card: DecorCard, tag: String) -> void:
	var origin: Vector2 = card.get_global_rect().position
	var cream: Rect2 = Rect2(origin + AquariumTokens.CARD_CREAM.position, AquariumTokens.CARD_CREAM.size)
	var inner: Rect2 = cream.grow_individual(-14.0, 0.0, -14.0, 0.0)
	var line: Rect2 = card.state_line().get_global_rect()
	assert_true(line.position.x >= inner.position.x - 0.5 and line.end.x <= inner.end.x + 0.5, "%s: the state line keeps 14 px to the cream area's edges (%s in %s)" % [tag, line, inner])
	assert_true(_near(line.get_center().x, cream.get_center().x, 1.0), "%s: the state line is centred" % tag)
	assert_true(_near(line.get_center().y, origin.y + 232.0, 1.0), "%s: the state line is centred at y 232, between the name and the cream's bottom" % tag)
	if card.state_icon().visible:
		var icon: Rect2 = card.state_icon().get_global_rect()
		assert_true(inner.grow(0.5).encloses(icon), "%s: the icon lies inside the cream area (%s)" % [tag, icon])
		assert_true(_near(icon.size.x, 44.0, 0.5), "%s: the icon is 44 px" % tag)
	if card.state_label().visible:
		var text: Rect2 = card.state_label().get_global_rect()
		assert_true(text.position.x >= inner.position.x - 0.5 and text.end.x <= inner.end.x + 0.5, "%s: the text keeps 14 px to the edge (%s)" % [tag, text])
		assert_true(cream.has_point(text.get_center()), "%s: the text is centred inside the cream area (%s)" % [tag, text])
	var name_rect: Rect2 = card.name_label().get_global_rect()
	assert_true(cream.grow(0.5).encloses(name_rect), "%s: the name lies in the cream area (%s)" % [tag, name_rect])
	var picture: Rect2 = card.picture_box().get_global_rect()
	# SOU-273: a tab of long names (two-line names) has the 176 x 118 box.
	var box_height: float = 148.0 if card.name_lines == 1 else AquariumTokens.CARD_PICTURE_SHORT.size.y
	assert_true(_near(picture.size.x, 176.0, 0.5) and _near(picture.size.y, box_height, 0.5) and _near(picture.position.y - origin.y, 14.0, 0.5), "%s: the picture box is 176 x %.0f at top 14" % [tag, box_height])
	if card.count_chip().visible:
		var chip: Rect2 = card.count_chip().get_global_rect()
		assert_true(picture.grow(0.5).encloses(chip) and _near(chip.end.x, picture.end.x, 0.5) and _near(chip.end.y, picture.end.y, 0.5), "%s: the count chip lies in the picture box's lower right (%s)" % [tag, chip])
		assert_true(card.get_global_rect().encloses(chip), "%s: the count chip stays inside the card" % tag)
		var count_rect: Rect2 = card.count_chip().get_child(0).get_global_rect() if card.count_chip().get_child_count() > 0 else chip
		assert_true(chip.grow(0.5).encloses(count_rect), "%s: the count lies inside its chip" % tag)
	if card.in_tank_mark().visible:
		var mark: Rect2 = card.in_tank_mark().get_global_rect()
		assert_true(card.get_global_rect().encloses(mark), "%s: the in-tank mark stays inside the card" % tag)
		assert_true(not picture.has_point(mark.get_center()), "%s: the in-tank mark sits in the corner, not over the picture (%s)" % [tag, mark])
		assert_true(_near(mark.size.x, 36.0, 0.5), "%s: the in-tank mark is 36 px" % tag)


func test_p16_each_card_state_shows_its_plate_icon_and_text() -> bool:
	await _start(29)
	var screen: AquariumScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	var plate: String = PHASE2_ART + "card_plate.png"
	var locked_plate: String = PHASE2_ART + "card_plate_locked.png"
	var selected_plate: String = PHASE2_ART + "card_plate_selected.png"
	# Can't afford.
	var poor: DecorCard = _card(screen, "seagrass", 0)
	await tree().process_frame
	assert_eq(poor.state, Aquarium.CardState.CANT_AFFORD, "can't afford")
	assert_eq(poor.plate().resource_path, locked_plate, "can't afford: the hatched plate")
	assert_true(poor.coin_visible() and poor.price_colour() == UiTokens.COIN_SHORT, "the coin and the price in COIN_SHORT")
	assert_true(is_equal_approx(poor.picture_modulate().r, 0.78), "the picture at 0.78")
	assert_true(not poor.lock_visible() and not poor.silhouette_shown(), "no lock and no silhouette (that is the locked trophy)")
	_check_card_layout(poor, "can't afford")
	var poor_plate: String = poor.plate().resource_path
	# Buyable, with the count chip.
	_economy.store.coins = 5000
	screen.select_tab(0)
	await tree().process_frame
	var buy: DecorCard = screen.card_for("seagrass")
	assert_eq(buy.state, Aquarium.CardState.BUYABLE, "buyable")
	assert_true(buy.plate().resource_path == plate and buy.coin_visible() and buy.bottom_text() == "30" and buy.price_colour() == UiTokens.NAVY, "buyable: the plate, the coin and the price in navy")
	assert_eq(buy.count_text(), "0/3", "the count n/max on decor with max > 1")
	assert_true(not buy.dot_visible(), "no in-tank mark before a copy is placed")
	_check_card_layout(buy, "buyable")
	# One placed: the in-tank mark; all three owned: "Owned".
	for _copy: int in range(3):
		screen.card_for("seagrass").pressed.emit()
	await tree().process_frame
	var owned: DecorCard = screen.card_for("seagrass")
	assert_eq(owned.state, Aquarium.CardState.ALL_OWNED, "all copies owned")
	assert_true(owned.check_visible() and owned.bottom_text() == "Owned" and owned.plate().resource_path == plate, "state_owned + Owned on card_plate")
	assert_true(owned.dot_visible(), "the in-tank mark while a copy is placed")
	assert_eq(owned.count_text(), "3/3", "3/3")
	_check_card_layout(owned, "owned")
	# In storage: "Place".
	screen.tank().select(screen.rules().placement_count() - 1)
	screen.put_away_button().pressed.emit()
	await tree().process_frame
	var stored: DecorCard = screen.card_for("seagrass")
	assert_true(stored.place_badge_visible() and stored.bottom_text() == "Place" and stored.plate().resource_path == plate, "in storage: state_place + Place")
	_check_card_layout(stored, "in storage")
	# A max-1 item has no count chip.
	screen.select_tab(1)
	await tree().process_frame
	assert_eq(screen.card_for("fan_coral").count_text(), "", "no count on an item of max 1")
	# Backdrops: active ("In use", gold plate) and owned ("Owned").
	screen.select_tab(4)
	await tree().process_frame
	screen.card_for("sunset_reef").pressed.emit()
	await tree().process_frame
	var active: DecorCard = screen.card_for("sunset_reef")
	var lagoon: DecorCard = screen.card_for("blue_lagoon")
	assert_true(active.plate().resource_path == selected_plate and active.bottom_text() == "In use" and active.line_icon().resource_path == PHASE2_ART + "state_in_tank.png", "backdrop active: the gold plate, state_in_tank + In use")
	assert_true(lagoon.plate().resource_path == plate and lagoon.check_visible() and lagoon.bottom_text() == "Owned", "backdrop owned: state_owned + Owned")
	assert_true(not active.dot_visible() and active.count_text() == "", "a backdrop has no in-tank mark or count")
	_check_card_layout(active, "backdrop active")
	_check_card_layout(lagoon, "backdrop owned")
	# Trophies: locked (hatched plate, silhouette, lock, tier name) and placed ("Placed").
	_economy.store.tiers_paid = 1
	screen.rules().place_new_trophies()
	screen.tank().refresh()
	screen.select_tab(5)
	await tree().process_frame
	var locked: DecorCard = screen.card_for("trophy_2")
	assert_true(locked.plate().resource_path == locked_plate and locked.silhouette_shown() and locked.lock_visible(), "locked trophy: the hatched plate, the silhouette and the lock")
	assert_true(locked.name_text() == "Tier 2" and locked.bottom_text() == "Sandbar", "the name Tier n and the tier name")
	_check_card_layout(locked, "locked trophy")
	var placed: DecorCard = screen.card_for("trophy_1")
	assert_true(placed.plate().resource_path == plate and placed.bottom_text() == "Placed" and placed.line_icon().resource_path == PHASE2_ART + "state_in_tank.png", "trophy placed: state_in_tank + Placed")
	assert_true(placed.dot_visible(), "with the in-tank mark")
	_check_card_layout(placed, "trophy placed")
	placed.pressed.emit()
	await tree().process_frame
	var trophy_stored: DecorCard = screen.card_for("trophy_1")
	assert_true(trophy_stored.place_badge_visible() and trophy_stored.bottom_text() == "Place", "trophy in storage: state_place + Place")
	# Can't afford and Locked trophy share the plate and differ by the lock and the silhouette.
	assert_true(poor_plate == locked_plate and locked_plate == PHASE2_ART + "card_plate_locked.png", "both use card_plate_locked")
	return _stop()


## Board note: the text shrinks for "Owned" and every state line keeps 14 px to the edge,
## at every size of the screen (the card's inside does not change with the screen).
func test_the_state_line_fits_with_14_px_at_every_size() -> bool:
	await _start(99999)
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var screen: AquariumScreen = await _open_at(size, insets)
			for tab: int in range(6):
				screen.select_tab(tab)
				await tree().process_frame
				for card: DecorCard in screen.cards():
					if card.get_global_rect().end.x > screen.strip().get_global_rect().end.x:
						continue
					_check_card_layout(card, "%s %s" % [_tag(size, insets), card.item_id])
	return _stop()


# --- P17, P18: tabs and the bar ---------------------------------------------------------------------

func test_p17_the_selected_tab_alone_is_gold_with_the_full_size_icon() -> bool:
	await _start(0)
	var screen: AquariumScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	assert_eq(screen.current_tab(), 0, "the first tab on opening")
	for chosen: int in range(6):
		screen.select_tab(chosen)
		await tree().process_frame
		for index: int in range(6):
			var button: Button = screen.tab_buttons()[index]
			var on: bool = index == chosen
			var drawn: StyleBoxTexture = button.get_theme_stylebox("pressed" if button.button_pressed else "normal") as StyleBoxTexture
			assert_eq(button.button_pressed, on, "tab %d pressed only when chosen (%d)" % [index, chosen])
			assert_eq(drawn.texture.resource_path, PHASE2_ART + ("tab_plate_on.png" if on else "tab_plate.png"), "tab %d draws %s" % [index, "tab_plate_on" if on else "tab_plate"])
			var icon: TextureRect = screen.tab_icon(index)
			assert_true(is_equal_approx(icon.scale.x, 1.0 if on else 0.85), "tab %d's icon at %s" % [index, "1.0" if on else "0.85"])
			var icon_rect: Rect2 = icon.get_global_rect()
			assert_true(button.get_global_rect().grow(0.5).encloses(icon_rect), "tab %d's icon lies on its plate" % index)
			assert_true(_near(icon_rect.get_center().x, button.get_global_rect().get_center().x, 1.0), "tab %d's icon is centred" % index)
	assert_eq(screen.tab_icon(0).texture.resource_path, PHASE2_ART + "tab_plants.png", "the Plants tab uses the phase 2 icon")
	screen.select_tab(3)
	_ui.close_aquarium()
	assert_eq(_economy.store.aquarium_tab, 3, "the tab is saved on close")
	_ui.open_aquarium()
	await step_physics(4)
	assert_eq(_ui.aquarium_screen.current_tab(), 0, "the first tab on the next opening")
	return _stop()


func test_p18_done_is_the_only_gold_button_and_the_bar_keeps_its_rule() -> bool:
	await _start(500)
	var screen: AquariumScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	var gold: Array[String] = []
	for node: Node in screen.find_children("*", "Button", true, false):
		var button: Button = node as Button
		var normal: StyleBoxTexture = button.get_theme_stylebox("normal") as StyleBoxTexture
		if normal != null and normal.texture != null and normal.texture.resource_path.ends_with("home_play.png"):
			gold.append(String(button.name))
		if button is AquariumDoneButton and (button as AquariumDoneButton).plate().texture.resource_path.ends_with("home_play.png"):
			gold.append(String(button.name))
	assert_eq(gold, ["DoneButton"], "Done is the only control on the gold home_play plate")
	for button: Button in [screen.back_button(), screen.put_away_button()]:
		var style: StyleBoxTexture = button.get_theme_stylebox("normal") as StyleBoxTexture
		assert_eq(style.texture.resource_path, PHASE2_ART + "button_back.png", "%s uses button_back" % button.name)
	var left: Array[int] = [0]
	screen.back_pressed.connect(func() -> void: left[0] += 1)
	screen.back_button().pressed.emit()
	assert_eq(left[0], 1, "Back emits back_pressed")
	_ui.open_aquarium()
	await step_physics(4)
	_card(screen, "fan_coral", 1).pressed.emit()
	assert_true(not screen.back_button().visible and screen.put_away_button().visible and screen.done_button().visible, "selected: Put away and Done")
	screen.done_button().pressed.emit()
	assert_true(screen.back_button().visible and not screen.put_away_button().visible and not screen.done_button().visible, "Done: Back alone")
	return _stop()


func test_a_card_press_scales_to_0_95() -> bool:
	await _start(0)
	var screen: AquariumScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	var card: DecorCard = screen.cards()[0]
	card.button_down.emit()
	await step_physics(8)
	await tree().process_frame
	assert_true(is_equal_approx(card.scale.x, UiMotion.PRESS_SCALE), "a card press scales to 0.95 (%.3f)" % card.scale.x)
	card.button_up.emit()
	await step_physics(8)
	return _stop()


# --- P27: nothing moves while the screen is hidden ------------------------------------------------

func test_p27_after_close_no_looping_tween_runs_and_nothing_processes() -> bool:
	await _start(500)
	for creature_size: int in [2, 5, 9]:
		_economy.unlock_book_entry(creature_size)
	var screen: AquariumScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	screen.set_reduce_motion(false)
	await tree().process_frame
	var tank: AquariumTank = screen.tank()
	assert_true(tank.is_light_moving(), "open: the light drifts")
	assert_true(screen.backdrop().is_moving(), "open: the rays drift")
	assert_true(tank.can_process(), "open: the tank processes")
	assert_true(tank.resident_node(5).can_process(), "open: the residents blink")
	var light: Array[Tween] = tank.looping_tweens()
	var rays: Array[Tween] = screen.backdrop().looping_tweens()
	_ui.close_aquarium()
	await tree().process_frame
	for tween: Tween in light + rays:
		assert_true(not tween.is_valid(), "after close no looping tween is valid")
	assert_true(not tank.is_light_moving() and not screen.backdrop().is_moving(), "the light and the rays stand still")
	assert_true(not tank.can_process(), "the tank does not process")
	assert_true(not tank.resident_node(5).can_process(), "the residents do not blink")
	_ui.open_aquarium()
	await step_physics(4)
	screen.set_reduce_motion(false)
	await tree().process_frame
	assert_true(tank.is_light_moving() and screen.backdrop().is_moving() and tank.can_process(), "after open the ambient motion runs again")
	# Reduce Motion: no light, no rays, the residents stand still.
	screen.set_reduce_motion(true)
	await tree().process_frame
	assert_true(not tank.is_light_moving() and not screen.backdrop().is_moving(), "Reduce Motion: the light and the rays stand still")
	var body: Rect2 = tank.resident_body_rect(9)
	await step_physics(30)
	await tree().process_frame
	assert_eq(tank.resident_body_rect(9), body, "Reduce Motion: the residents stand still")
	screen.set_reduce_motion(false)
	return _stop()


# --- P29: the art budget --------------------------------------------------------------------------

func test_p29_the_phase_art_is_at_most_4_mb_and_no_texture_is_over_2048() -> bool:
	var total: int = 0
	for file_name: String in DirAccess.get_files_at(PHASE2_ART):
		if not file_name.ends_with(".png"):
			continue
		var path: String = PHASE2_ART + file_name
		total += FileAccess.get_file_as_bytes(path).size()
		var texture: Texture2D = load(path) as Texture2D
		assert_true(texture != null and texture.get_width() <= 2048 and texture.get_height() <= 2048, "%s is at most 2048 px a side" % file_name)
	assert_true(total <= 4 * 1024 * 1024, "the phase's art is at most 4 MB on disk (%d bytes)" % total)
	return true


# --- The render tool ------------------------------------------------------------------------------

## A `--script` main script is compiled before the autoloads exist, so the render tool must
## not name UiRoot or a screen class as a type; it must load.
func test_the_render_tool_loads_and_names_no_screen_class() -> bool:
	var path: String = "res://tools/render_phase2.gd"
	var source: String = FileAccess.get_file_as_string(path)
	assert_true(not source.is_empty(), "the tool is there")
	var code: String = ""
	for line: String in source.split("\n"):
		var cut: int = line.find("#")
		code += (line if cut < 0 else line.substr(0, cut)) + "\n"
	for name: String in ["UiRoot", "AquariumScreen", "OceanBookScreen", "MainMenuScreen", "AquariumTank", "MenuOceanLife"]:
		assert_true(not code.contains(name), "the tool's code does not name %s" % name)
	var script: GDScript = load(path) as GDScript
	assert_true(script != null and script.can_instantiate(), "the tool's script loads")
	return true


# --- Real touches ---------------------------------------------------------------------------------

## A real finger on `at` (canvas pixels): press and release through the engine's input path.
func _finger(at: Vector2) -> void:
	var viewport: Viewport = tree().root
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.position = viewport.get_final_transform() * at
	touch.index = 0
	touch.pressed = true
	Input.parse_input_event(touch)
	await tree().process_frame
	await tree().process_frame
	var lift: InputEventScreenTouch = InputEventScreenTouch.new()
	lift.position = viewport.get_final_transform() * at
	lift.index = 0
	lift.pressed = false
	Input.parse_input_event(lift)
	await tree().process_frame
	await tree().process_frame


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
