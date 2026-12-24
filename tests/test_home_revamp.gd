extends TestCase
## SOU-228: the Home revamp (docs/design/home-revamp/home-design.md; part 0 wins over
## the rest). The layout table of 2.3, no overlap and nothing off-screen at the four
## sizes with and without insets and with the Ranking button shown and hidden, the
## creatures' keep-out, real touches on every control, the badges following the store,
## no profile card, the Ranking button top left, the coin pill and the Best panel, the
## motion stopping while Home is hidden, the focus order and the decoration budget.
## `UiRoot` runs on its own with temporary progress and settings files.

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const MENU_SCENE: String = "res://scenes/ui/main_menu/main_menu.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]
## (top, bottom) insets of the checks (1): none, and 120 / 60.
const INSETS: Array[Vector2] = [Vector2.ZERO, Vector2(120.0, 60.0)]
const OTHER_SET: String = "cs_candy_shore"

var SETTINGS_PATH: String = unique_user_path("test_home_revamp_settings.cfg")
var PROGRESS_PATH: String = unique_user_path("test_home_revamp_progress.cfg")

var _ui: UiRoot = null
var _economy: Economy = null
var _original_size: Vector2i = Vector2i.ZERO


func real_time_tests() -> Array[String]:
	return [
		"test_the_entry_has_five_groups_in_order_and_locks_the_plus_and_ranking",
		"test_after_an_abandoned_game_the_pill_counts_up_in_0_6_s",
	]


func _remove_files() -> void:
	for path: String in [SETTINGS_PATH, PROGRESS_PATH, PROGRESS_PATH + ".bak", PROGRESS_PATH + ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## A UiRoot with a fresh progress file holding `coins`, the leaderboard stub (the
## Ranking button shows) unless `ranking` is false.
func _start(coins: int, ranking: bool = true) -> UiRoot:
	_remove_files()
	if ranking:
		var stub: LeaderboardServiceStub = LeaderboardServiceStub.new()
		stub.set_mode(LeaderboardServiceStub.Mode.SIGNED_IN)
		LeaderboardService.set_shared(stub)
	else:
		LeaderboardService.set_shared(LeaderboardService.create(false, false))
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
	await tree().process_frame
	var stub: LeaderboardServiceStub = LeaderboardService.shared() as LeaderboardServiceStub
	if stub != null and stub.panel() != null:
		stub.panel().close()
	if _ui != null:
		tree().root.remove_child(_ui)
		_ui.free()
		_ui = null
	await tree().process_frame
	LeaderboardService.set_shared(null)
	_remove_files()
	return true


## Opens Home at `size` with `insets` and waits until the entry is over and the
## layout has settled.
func _home_at(size: Vector2i, insets: Vector2, best: int = 0) -> MainMenuScreen:
	tree().root.size = size
	await step_physics(4)
	_ui.menu_screen.set_insets(insets.x, insets.y)
	_ui.show_menu(best, false)
	await _wait_entry()
	return _ui.menu_screen


func _wait_entry() -> void:
	for _frame: int in range(120):
		if _ui.menu_accepts_input():
			break
		await step_physics(1)
	await tree().process_frame
	await tree().process_frame


func _tag(size: Vector2i, insets: Vector2) -> String:
	return "%dx%d T%d/B%d" % [size.x, size.y, int(insets.x), int(insets.y)]


## The control's rectangle at rest: Play's breath, a press or a badge's pulse scale it
## about its pivot; the layout rectangle is the unscaled one.
func _rect(control: Control) -> Rect2:
	var origin: Vector2 = control.get_global_transform().origin - control.pivot_offset * (Vector2.ONE - control.scale)
	return Rect2(origin, control.size)


## The element rectangles of 2.6 (part 0: no profile card), by name.
func _elements(menu: MainMenuScreen) -> Dictionary:
	var elements: Dictionary = {}
	if menu.leaderboard_button().is_visible_in_tree():
		elements["ranking"] = _rect(menu.leaderboard_button())
	elements["coins"] = _rect(menu.coin_pill()).merge(_rect(menu.plus_button()))
	elements["logo"] = _rect(menu.get_node("Safe/Layout/LogoHolder") as Control)
	elements["best"] = _rect(menu.get_node("Safe/Layout/BestCenter/BestPanel") as Control)
	elements["play"] = _rect(menu.play_button())
	elements["levels"] = _rect(menu.levels_button())
	for button: Button in menu.row_buttons():
		elements[String(button.name)] = _rect(button)
	return elements


func _near(actual: float, expected: float, tolerance: float = 2.0) -> bool:
	return absf(actual - expected) <= tolerance


# --- 2.3: the table ----------------------------------------------------------------------

## H1, H7 on the layout alone: every row of the table of 2.3 (+/- 2 px), with the Board
## changes of part 0.5 (whale box 340 x 290 tucked 40 px behind the panel: whale scale
## 0.807 at 1920 with insets) and 0.6 (tall screens: the rows of 2400 and 2640).
func test_the_layout_matches_the_table_of_2_3() -> bool:
	# W, H, T, B, Play top, Best top, M, g_top, zone, logo top, logo bottom, whale scale, logo scale
	var rows: Array[Array] = [
		[1080, 1920, 0, 0, 1228, 1036, 892, 50, 322, 194, 714, 1.0, 1.0],
		[1080, 1920, 120, 60, 1168, 976, 712, 12, 210, 276, 766, 0.807, 0.942],
		[1080, 2400, 0, 0, 1708, 1516, 1372, 206.5, 515.5, 350.5, 1000.5, 1.3, 1.25],
		[1080, 2400, 120, 60, 1648, 1456, 1192, 40, 515.5, 304, 940.5, 1.3, 1.224],
		[1080, 2640, 0, 0, 1948, 1756, 1612, 446.5, 515.5, 590.5, 1240.5, 1.3, 1.25],
		[1080, 2640, 120, 60, 1888, 1696, 1432, 266.5, 515.5, 530.5, 1180.5, 1.3, 1.25],
		[1440, 1920, 0, 0, 1228, 1036, 892, 50, 322, 194, 714, 1.0, 1.0],
		[1440, 1920, 120, 60, 1168, 976, 712, 12, 210, 276, 766, 0.807, 0.942],
	]
	for row: Array in rows:
		var s_top: float = float(row[2]) + float(UiTokens.HOME_EDGE_TOP)
		var s_bot: float = float(row[1]) - float(row[3]) - float(UiTokens.MENU_BOTTOM_GAP)
		var home: HomeLayout = HomeLayout.compute(float(row[0]), s_bot - s_top)
		var tag: String = "%dx%d T%d/B%d" % [row[0], row[1], row[2], row[3]]
		assert_true(_near(home.play.position.y + s_top, float(row[4])), "%s: Play top %.1f" % [tag, home.play.position.y + s_top])
		assert_true(_near(home.play.end.y + s_top, float(row[4]) + 240.0), "%s: Play bottom" % tag)
		assert_true(_near(home.levels.position.y + s_top, float(row[4]) + 272.0), "%s: Levels top" % tag)
		assert_true(_near(home.row.position.y + s_top, float(row[4]) + 460.0), "%s: row top" % tag)
		assert_true(_near(home.row.end.y + s_top, s_bot), "%s: the row ends on S_bot" % tag)
		assert_true(_near(home.best.position.y + s_top, float(row[5])), "%s: Best top %.1f" % [tag, home.best.position.y + s_top])
		assert_true(_near(home.middle, float(row[6])), "%s: M %.1f" % [tag, home.middle])
		assert_true(_near(home.g_top, float(row[7]), 0.6), "%s: g_top %.1f" % [tag, home.g_top])
		assert_true(_near(home.zone_height, float(row[8]), 0.6), "%s: zone %.1f" % [tag, home.zone_height])
		assert_true(_near(home.logo.position.y + s_top, float(row[9])), "%s: logo top %.1f" % [tag, home.logo.position.y + s_top])
		assert_true(_near(home.logo.end.y + s_top, float(row[10])), "%s: logo bottom %.1f" % [tag, home.logo.end.y + s_top])
		assert_true(absf(home.whale_scale - float(row[11])) < 0.01, "%s: whale scale %.3f" % [tag, home.whale_scale])
		assert_true(absf(home.logo_scale - float(row[12])) < 0.002, "%s: logo scale %.3f" % [tag, home.logo_scale])
		assert_true(home.whale_scale >= UiTokens.HOME_WHALE_SCALE_MIN, "%s: whale scale at least 0.75" % tag)
		# Part 0.5: the whale's box is 340 x 290 x scale, its bottom 40 px under the panel's top.
		var whale: Rect2 = home.creatures[4]
		assert_true(whale.size.is_equal_approx(Vector2(340.0, 290.0) * home.whale_scale), "%s: whale box 340 x 290 x scale" % tag)
		assert_true(_near(whale.end.y, home.best.position.y + 40.0, 0.01), "%s: the whale tucks 40 px behind the Best panel" % tag)
		assert_true(whale.position.y >= home.logo.end.y + 16.0 - 0.01, "%s: the whale's top stays 16 px under the logo" % tag)
		# Part 0.6: the tall layout from 2400; 1920 and the tablet keep the rule of 2.2.
		assert_eq(home.tall, int(row[1]) >= 2400, "%s: tall layout" % tag)
		if home.tall:
			assert_true(home.water() <= float(UiTokens.HOME_WATER_MAX), "%s: water between the ribbon and the whale %.1f <= 200" % [tag, home.water()])
			assert_true(home.creatures[0].position.y >= home.logo.end.y and home.creatures[2].position.y >= home.logo.end.y, "%s: shark and puffer in the creature zone" % tag)
			assert_true(home.creatures[0].end.y < home.creatures[1].position.y and home.creatures[2].end.y < home.creatures[3].position.y, "%s: shark above the crab, puffer above the octopus" % tag)
		else:
			assert_true(home.g_top <= float(UiTokens.HOME_G_TOP_MAX), "%s: g_top at most 160" % tag)
		# Part 0.2: the Ranking button and the pill in the 1000 px column.
		var cx: float = float(row[0]) * 0.5
		# The art is the spec's 120 x 120; the touch areas keep the 48 dp minimum (132).
		assert_true(home.ranking_art == Rect2(cx - 500.0, 0.0, 120.0, 120.0), "%s: Ranking art 120 x 120 at cx - 500, S_top" % tag)
		assert_true(home.ranking == Rect2(cx - 500.0, 0.0, 132.0, 132.0), "%s: its touch area from the same corner, 132 px" % tag)
		assert_true(_near(home.coin_pill.end.x, cx + 500.0, 0.01) and _near(home.coin_pill.get_center().y, 60.0, 0.01), "%s: the pill's right edge at cx + 500, centred on S_top + 60" % tag)
		assert_true(home.plus == Rect2(cx + 368.0, 0.0, 132.0, 132.0), "%s: the + hit area at the pill's right end, from S_top" % tag)
		assert_true(home.plus.encloses(Rect2(cx + 380.0, 0.0, 120.0, 120.0)), "%s: it holds the spec's 120 x 120" % tag)
	var short: HomeLayout = HomeLayout.compute(1080.0, 1920.0 - 180.0 - 80.0)
	assert_true(absf(short.logo_scale - 490.0 / 520.0) < 0.002, "1920 with insets: logo scale 0.942 (%.3f)" % short.logo_scale)
	return true


# --- H1 to H6, H9, H23: the screen at every size -------------------------------------------

func test_nothing_overlaps_or_leaves_the_screen_at_every_size_with_and_without_insets() -> bool:
	await _start(9999999)
	var reference: Dictionary = {}
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			for ranking: bool in [true, false]:
				var menu: MainMenuScreen = await _home_at(size, insets, 999999999)
				# The opening applies the service's rule; the check then forces each state.
				menu.set_leaderboard_visible(ranking)
				for setter: String in ["set_daily_dot", "set_book_new", "set_aquarium_new", "set_skins_new"]:
					menu.call(setter, true)
				await tree().process_frame
				var tag: String = "%s, Ranking %s" % [_tag(size, insets), "shown" if ranking else "hidden"]
				var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(size))
				assert_eq(menu.get_viewport().get_visible_rect().size, Vector2(size), "%s: the viewport is the size asked for" % tag)
				assert_eq(menu.best_text(), "999 999 999", "%s: a 9-digit best" % tag)
				assert_eq(menu.coin_text(), "9 999 999", "%s: a 7-digit balance" % tag)
				var elements: Dictionary = _elements(menu)
				assert_eq(elements.has("ranking"), ranking, "%s: the Ranking button follows the visibility rule" % tag)
				var names: Array = elements.keys()
				var cx: float = float(size.x) * 0.5
				for index: int in range(names.size()):
					var rect: Rect2 = elements[names[index]]
					assert_true(screen.encloses(rect), "%s: %s is on screen (%s)" % [tag, names[index], rect])
					assert_true(rect.position.x >= cx - 500.0 - 0.5 and rect.end.x <= cx + 500.0 + 0.5, "%s: %s lies in the 1000 px column" % [tag, names[index]])
					for other: int in range(index + 1, names.size()):
						assert_true(not rect.intersects(elements[names[other]]), "%s: %s and %s do not overlap" % [tag, names[index], names[other]])
				# H3: the top bar below the notch, the row above the gesture bar.
				var s_top: float = insets.x + float(UiTokens.HOME_EDGE_TOP)
				var s_bot: float = float(size.y) - insets.y - float(UiTokens.MENU_BOTTOM_GAP)
				assert_true(_near(_rect(menu.coin_pill()).get_center().y, s_top + 60.0, 0.5), "%s: the pill is centred on S_top + 60" % tag)
				for button: Button in menu.row_buttons():
					assert_true(_rect(button).end.y <= s_bot + 0.5, "%s: %s keeps the 56 px above the gesture bar" % [tag, button.name])
				# H1, H6: the bottom stack hangs from S_bot with its fixed gaps.
				var play: Rect2 = elements["play"]
				var levels: Rect2 = elements["levels"]
				var best: Rect2 = elements["best"]
				assert_true(_near(play.position.y, s_bot - 636.0, 0.5) and play.size.is_equal_approx(Vector2(880.0, 240.0)), "%s: Play 880 x 240 at S_bot - 636 (%s)" % [tag, play])
				assert_true(_near(levels.position.y - play.end.y, 32.0, 1.0) and levels.size.is_equal_approx(Vector2(880.0, 152.0)), "%s: Levels 880 x 152, 32 under Play" % tag)
				assert_true(_near(play.position.y - best.end.y, 32.0, 1.0), "%s: Best to Play 32" % tag)
				assert_true(_near(_rect(menu.shop_button()).position.y - levels.end.y, 36.0, 1.0), "%s: Levels to row 36" % tag)
				var play_centre: float = play.get_center().y / float(size.y) * 100.0
				assert_true(play_centre >= 67.0 and play_centre <= 79.0, "%s: Play's centre at 67 to 79 %% of H (%.1f)" % [tag, play_centre])
				# H4: every control at least 120 px; nothing else meets the "+".
				var plus: Rect2 = _rect(menu.plus_button())
				var controls: Array[Control] = [menu.play_button(), menu.levels_button(), menu.plus_button()]
				controls.append_array(menu.row_buttons())
				if ranking:
					controls.append(menu.leaderboard_button())
				for control: Control in controls:
					assert_true(control.size.x >= 120.0 - 0.5 and control.size.y >= 120.0 - 0.5, "%s: %s is at least 120 x 120" % [tag, control.name])
					if control != menu.plus_button():
						assert_true(not _rect(control).intersects(plus), "%s: %s does not meet the + hit area" % [tag, control.name])
				# H23: the badges stay in the gaps beside their buttons.
				_check_badges(menu, elements, tag)
				# H9: the creatures keep out of every element but the logo's outer parts.
				_check_creatures(menu, elements, screen, tag)
				# H5: the tablet equals the 1080 x 1920 layout shifted by 180 px.
				var key: String = "%d/%d/%s" % [size.y, int(insets.x), ranking]
				if size.x == 1080 and size.y == 1920:
					reference[key] = elements
				elif size.x == 1440 and reference.has(key):
					var phone: Dictionary = reference[key]
					for name: Variant in elements.keys():
						var shifted: Rect2 = (phone[name] as Rect2)
						shifted.position.x += 180.0
						assert_true((elements[name] as Rect2).is_equal_approx(shifted), "%s: %s is the 1080 rectangle shifted by 180" % [tag, name])
	_ui.menu_screen.set_leaderboard_visible(true)
	return await _stop()


func _check_badges(menu: MainMenuScreen, elements: Dictionary, tag: String) -> void:
	var owners: Array[Control] = [menu.levels_button(), menu.book_button(), menu.aquarium_button(), menu.skins_button()]
	var badges: Array[HomeAlertBadge] = menu.badges()
	for index: int in range(badges.size()):
		var badge: HomeAlertBadge = badges[index]
		var owner_rect: Rect2 = _rect(owners[index])
		assert_true(badge.is_visible_in_tree(), "%s: badge %d is shown" % [tag, index])
		assert_true(badge.size.is_equal_approx(Vector2(48.0, 48.0)), "%s: badge %d is 48 x 48" % [tag, index])
		assert_eq(badge.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s: badge %d ignores touches" % [tag, index])
		# Measured at rest (the pulse scales it about its centre).
		var rest: Rect2 = _rect(badge)
		assert_true(_near(rest.get_center().x, owner_rect.end.x - 12.0, 1.0) and _near(rest.get_center().y, owner_rect.position.y + 12.0, 1.0), "%s: badge %d's centre is 12 px inside its button's corner" % [tag, index])
		for name: Variant in elements.keys():
			var other: Rect2 = elements[name]
			if other.is_equal_approx(owner_rect):
				continue
			assert_true(not rest.intersects(other), "%s: badge %d meets no other element (%s)" % [tag, index, name])


func _check_creatures(menu: MainMenuScreen, elements: Dictionary, screen: Rect2, tag: String) -> void:
	var life: MenuOceanLife = menu.ocean_life()
	var logo: Rect2 = elements["logo"]
	var cx: float = screen.size.x * 0.5
	# The words and the ribbon text: the central 520 px of the block, scaled with it.
	var words_width: float = 520.0 * menu.home_layout().logo_scale
	var words: Rect2 = Rect2(cx - words_width * 0.5, logo.position.y, words_width, logo.size.y)
	var margin: float = float(UiTokens.HOME_CREATURE_MARGIN)
	var grown: Array[Rect2] = []
	for index: int in range(5):
		grown.append(life.box(index).grow(margin))
	# Part 0.5: the whale's bottom tucks 40 px behind the Best panel, which is drawn over it
	# (the creature layer comes before the UI), so the panel's text stays clear.
	var best: Rect2 = elements["best"]
	assert_true(_near(life.box(4).end.y, best.position.y + 40.0, 0.5), "%s: the whale's box ends 40 px under the panel's top" % tag)
	assert_true(life.get_index() < (menu.get_node("Safe") as Node).get_index(), "%s: the creatures are drawn behind the UI" % tag)
	# Part 0.6: on the tall screens the water between the ribbon and the whale is at most 200.
	if screen.size.y >= 2400.0:
		var water: float = life.box(4).position.y - logo.end.y
		assert_true(water <= 200.0, "%s: %.1f px of water between the ribbon and the whale (at most 200)" % [tag, water])
	for index: int in range(5):
		var box: Rect2 = grown[index]
		assert_true(screen.encloses(box), "%s: creature %d's grown box is on screen (%s)" % [tag, index, box])
		assert_true(not box.intersects(words), "%s: creature %d clears the logo's words (%.0f px)" % [tag, index, words_width])
		for name: Variant in elements.keys():
			if name == "logo" or (index == 4 and name == "best"):
				continue
			assert_true(not box.intersects(elements[name]), "%s: creature %d clears %s" % [tag, index, name])
		for other: int in range(index + 1, 5):
			assert_true(not box.intersects(grown[other]), "%s: creatures %d and %d keep apart" % [tag, index, other])
	# Over one bob period, the drawn bodies stay inside their grown boxes.
	for step: int in range(12):
		life.set_time(3.8 * float(step) / 12.0)
		for index: int in range(5):
			assert_true(grown[index].encloses(life.body_rect(index)), "%s: creature %d stays in its box at step %d" % [tag, index, step])


# --- H9 to H11: the creatures -----------------------------------------------------------------

func test_five_creatures_fill_their_boxes_without_bubbles_and_follow_the_set() -> bool:
	await _start(0)
	var menu: MainMenuScreen = await _home_at(Vector2i(1080, 1920), Vector2.ZERO)
	var life: MenuOceanLife = menu.ocean_life()
	var views: Array[PieceVisual] = life.views()
	assert_eq(views.size(), 5, "five creatures")
	var sizes: Array[int] = []
	for view: PieceVisual in views:
		sizes.append(view.size)
	assert_eq(sizes, [9, 3, 5, 7, 10] as Array[int], "shark, crab, puffer, octopus, whale")
	assert_eq(life.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the creature layer takes no input")
	life.set_time(0.0)
	var boxes: Array[Vector2] = [Vector2(220.0, 200.0), Vector2(170.0, 150.0), Vector2(190.0, 190.0), Vector2(190.0, 190.0)]
	for index: int in range(5):
		var view: PieceVisual = views[index]
		assert_true(not (view.get_node("Squash/BubbleBack") as CanvasItem).visible and not (view.get_node("Squash/BubbleFront") as CanvasItem).visible, "creature %d has no bubble" % index)
		assert_true((view.get_node("Squash/Base") as CanvasItem).visible, "creature %d shows its body" % index)
		var box: Rect2 = life.box(index)
		if index < 4:
			assert_true(box.size.is_equal_approx(boxes[index]), "creature %d's box is the part 0 box (%s)" % [index, box.size])
		# The body without its bob (time 0 is not the rest of every creature).
		var body: Rect2 = life.body_rect(index)
		body.position.y -= MenuOceanLife.bob_at(index, 0.0)
		var fill: float = maxf(body.size.x / box.size.x, body.size.y / box.size.y)
		assert_true(absf(fill - 1.0) < 0.02, "creature %d's visible body fills its box (%.3f)" % [index, fill])
		assert_true(box.grow(0.5).encloses(body), "creature %d's body is inside its box" % index)
		assert_true(_near(body.get_center().x, box.get_center().x, 1.0) and _near(body.get_center().y, box.get_center().y, 1.0), "creature %d's body is centred in its box" % index)
	# Part 0.5: the whale's box is 340 x 290 (scale 1 here) and tucks 40 px behind the
	# Best panel; the splash crosses its lower body, under the mouth (the art's waterline
	# lies at 85 % of the splash's height).
	var whale: Rect2 = life.box(4)
	var best: Rect2 = _rect(menu.get_node("Safe/Layout/BestCenter/BestPanel") as Control)
	assert_true(whale.size.is_equal_approx(Vector2(340.0, 290.0)), "the whale's box is 340 x 290 (%s)" % whale.size)
	assert_true(_near(whale.end.y - best.position.y, 40.0, 0.5), "the whale's bottom is 40 px behind the Best panel")
	var splash: Rect2 = _rect(menu.decor().splash)
	var waterline: float = splash.position.y + 0.85 * splash.size.y
	assert_true(_near(splash.get_center().x, whale.get_center().x, 0.5), "the splash is centred on the whale")
	assert_true(waterline > whale.position.y + 0.7 * whale.size.y and waterline < best.position.y, "the splash crosses the whale's lower body above the panel (%.0f)" % waterline)
	assert_true(menu.decor().splash.get_index() > life.get_index(), "the splash is drawn in front of the whale")
	# H10: another set changes every creature's texture.
	var before: Array[Texture2D] = []
	for view: PieceVisual in views:
		before.append((view.get_node("Squash/Base") as Sprite2D).texture)
	menu.refresh_skin(CreatureTextures.for_set(OTHER_SET))
	await tree().process_frame
	var after: Array[PieceVisual] = life.views()
	assert_eq(after.size(), 5, "still five creatures")
	for index: int in range(after.size()):
		var texture: Texture2D = (after[index].get_node("Squash/Base") as Sprite2D).texture
		assert_true(texture != null and texture != before[index], "creature %d draws the other set" % index)
	return await _stop()


# --- Real touches ----------------------------------------------------------------------

func _touch(at: Vector2, pressed: bool) -> void:
	var viewport: Viewport = _ui.get_viewport()
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.position = viewport.get_final_transform() * at
	touch.index = 0
	touch.pressed = pressed
	Input.parse_input_event(touch)
	await tree().process_frame
	await tree().process_frame


func _tap(control: Control) -> void:
	var at: Vector2 = control.get_global_rect().get_center()
	await _touch(at, true)
	await _touch(at, false)
	await step_physics(2)


func test_each_control_opens_its_screen_by_a_real_touch() -> bool:
	await _start(500)
	var menu: MainMenuScreen = await _home_at(Vector2i(1080, 1920), Vector2.ZERO)
	var plays: Array[int] = [0]
	_ui.menu_play_pressed.connect(func() -> void: plays[0] += 1)
	var checks: Array[Array] = [
		[menu.levels_button(), "levels_open", "close_levels"],
		[menu.shop_button(), "shop_open", "close_shop"],
		[menu.plus_button(), "shop_open", "close_shop"],
		[menu.book_button(), "book_open", "close_book"],
		[menu.aquarium_button(), "aquarium_open", "close_aquarium"],
		[menu.skins_button(), "skins_open", "close_skins"],
		[menu.leaderboard_button(), "ranking_open", "close_ranking"],
	]
	for check: Array in checks:
		var control: Control = check[0]
		assert_true(control.is_visible_in_tree(), "%s is shown" % control.name)
		await _tap(control)
		assert_true(_ui.call(check[1]), "a touch on %s opens its screen (%s)" % [control.name, check[1]])
		_ui.call(check[2])
		await step_physics(24)
		assert_true(_ui.menu_accepts_input(), "Back from %s returns to Home" % control.name)
	# Settings and Play are re-emitted for the flow owner (main.gd opens Settings and
	# starts the game; test_menu_flow covers that part).
	var settings: Array[int] = [0]
	_ui.menu_settings_pressed.connect(func() -> void: settings[0] += 1)
	await _tap(menu.settings_button())
	assert_eq(settings[0], 1, "a touch on Settings asks for Settings")
	await _tap(menu.play_button())
	assert_eq(plays[0], 1, "a touch on Play asks for a game")
	return await _stop()


# --- H12, H13 (part 0): no profile card; part 0.2: the Ranking button ------------------------

func test_there_is_no_profile_card_and_the_ranking_button_is_top_left() -> bool:
	await _start(0)
	var menu: MainMenuScreen = await _home_at(Vector2i(1080, 1920), Vector2(120.0, 60.0))
	for node: Node in menu.find_children("*", "", true, false):
		var lowered: String = String(node.name).to_lower()
		assert_true(not lowered.contains("profile") and not lowered.contains("avatar"), "no profile node (%s)" % node.name)
		if node is Label:
			assert_true((node as Label).text != "Player", "no player name on Home")
	var button: Button = menu.leaderboard_button()
	assert_true(button.is_visible_in_tree(), "the stub shows the Ranking button")
	var rect: Rect2 = _rect(button)
	assert_true(rect.is_equal_approx(Rect2(40.0, 144.0, 132.0, 132.0)), "Ranking's touch area at cx - 500, S_top, 132 px (%s)" % rect)
	var style: StyleBox = button.get_theme_stylebox("normal")
	var art: Rect2 = Rect2(rect.position, rect.size - Vector2(style.get_margin(SIDE_RIGHT), style.get_margin(SIDE_BOTTOM)))
	assert_true(art.is_equal_approx(Rect2(40.0, 144.0, 120.0, 120.0)), "its art 120 x 120 at cx - 500, S_top (%s)" % art)
	assert_true(menu.leaderboard_rect().is_equal_approx(rect), "leaderboard_rect() is the same rectangle")
	assert_eq(button.focus_mode, Control.FOCUS_CLICK, "focus on click only")
	assert_true(not menu.focus_order().has(button) and not menu.buttons().has(button), "not in the focus chain")
	var others: Dictionary = _elements(menu)
	menu.set_leaderboard_visible(false)
	await tree().process_frame
	assert_true(not button.is_visible_in_tree(), "hidden by the visibility rule")
	var without: Dictionary = _elements(menu)
	for name: Variant in without.keys():
		assert_true((without[name] as Rect2).is_equal_approx(others[name]), "%s does not move when the Ranking button hides" % name)
	menu.set_leaderboard_visible(true)
	await tree().process_frame
	assert_true(button.is_visible_in_tree(), "shown again")
	var seen: Array[int] = [0]
	menu.leaderboard_pressed.connect(func() -> void: seen[0] += 1)
	button.pressed.emit()
	assert_eq(seen[0], 1, "same signal: leaderboard_pressed")
	_ui.close_ranking()
	return await _stop()


# --- Board review of the renders (2026-12-17), points 1 to 3 and 6 ------------------------------

## 1: every row label's real rectangle (not the computed text width) lies inside its
## tile's cream strip and is centred on it; its minimum size does not force it larger.
## 2: Play's icon and word are one group centred on the button. 3: the Ranking art's
## visible disc fills its 120 px box.
func test_row_labels_play_group_and_ranking_art_sit_where_the_mock_has_them() -> bool:
	await _start(0)
	for size: Vector2i in [Vector2i(1080, 1920), Vector2i(1440, 1920)]:
		var menu: MainMenuScreen = await _home_at(size, Vector2(120.0, 60.0))
		var tag: String = "%dx%d" % [size.x, size.y]
		for button: Button in menu.row_buttons():
			var tile: HomeNavTile = button as HomeNavTile
			var label: Label = tile.label()
			var strip: Rect2 = tile.strip_rect()
			var real: Rect2 = Rect2(label.position, label.size)
			assert_true(strip.grow(0.5).encloses(real), "%s %s: the label %s lies inside its strip %s" % [tag, button.name, real, strip])
			assert_true(_near(real.get_center().x, strip.get_center().x, 2.0) and _near(real.get_center().y, strip.get_center().y, 2.0), "%s %s: the label is centred on its strip" % [tag, button.name])
			var least: Vector2 = label.get_combined_minimum_size()
			assert_true(least.x <= strip.size.x + 0.5 and least.y <= strip.size.y + 0.5, "%s %s: its text fits the strip (minimum %s)" % [tag, button.name, least])
		var play: HomeArtButton = menu.play_button() as HomeArtButton
		var group: HBoxContainer = play.group()
		assert_true(group != null and group.get_child_count() == 2, "%s: Play draws its icon and word as one group" % tag)
		var icon: Control = group.get_node("Icon") as Control
		var word: Label = group.get_node("Word") as Label
		assert_eq(word.text, "Play", "%s: the word is Play" % tag)
		assert_eq(word.get_theme_font_size("font_size"), 120, "%s: at 120 (SOU-269; 112 in Fredoka)" % tag)
		assert_true(play.icon == null and play.get_theme_color("font_color").a == 0.0, "%s: the button draws neither its own icon nor its text" % tag)
		# In Play's own coordinates, so the breath's scale does not matter.
		var both: Rect2 = Rect2(group.position + icon.position, icon.size).merge(Rect2(group.position + word.position, word.size))
		assert_true(_near(both.get_center().x, play.size.x * 0.5, 4.0), "%s: the icon and the word are centred on Play (%.1f vs %.1f)" % [tag, both.get_center().x, play.size.x * 0.5])
		assert_true(Rect2(Vector2.ZERO, play.size).encloses(both), "%s: the group lies inside Play" % tag)
		assert_true(icon.size.x >= 80.0, "%s: the icon is not shrunk (%.0f)" % [tag, icon.size.x])
		var art: TextureRect = menu.get_node("%RankingArt") as TextureRect
		var used: Rect2 = MenuOceanLife.opaque_rect(art.texture)
		var fit: float = art.size.x / float(art.texture.get_width())
		var disc: Rect2 = Rect2(art.position + used.position * fit, used.size * fit)
		assert_true(disc.size.x >= 112.0 and disc.size.y >= 112.0, "%s: the visible Ranking art is %s (at least 112)" % [tag, disc.size])
		assert_true(_near(disc.position.x, 0.0, 0.5) and _near(disc.end.x, 120.0, 0.5) and _near(disc.position.y, 0.0, 0.5), "%s: it spans its 120 px box from the top left corner (%s)" % [tag, disc])
		var hit: Vector2 = menu.leaderboard_button().size
		assert_true(Rect2(Vector2.ZERO, hit).grow(0.5).encloses(disc), "%s: its rim's shadow stays in the 132 px touch area (%s)" % [tag, disc])
	return await _stop()


## 6: a `--script` main script is compiled before the autoloads exist, so the render tool
## must not name the classes whose scripts use them (UiRoot, MainMenuScreen, MenuOceanLife).
func test_the_render_tool_does_not_type_nodes_by_classes_that_need_autoloads() -> bool:
	var source: String = FileAccess.get_file_as_string("res://tools/render_home.gd")
	assert_true(not source.is_empty(), "the tool is there")
	var code: String = ""
	for line: String in source.split("\n"):
		var cut: int = line.find("#")
		code += (line if cut < 0 else line.substr(0, cut)) + "\n"
	for name: String in ["UiRoot", "MainMenuScreen", "MenuOceanLife"]:
		assert_true(not code.contains(name), "the tool's code does not name %s" % name)
	return true


# --- H14, H18: the coin pill and the Best panel --------------------------------------------

func test_the_coin_and_score_numbers_are_large_and_stay_inside_their_plates() -> bool:
	await _start(0)
	var menu: MainMenuScreen = await _home_at(Vector2i(1080, 1920), Vector2.ZERO)
	var pill: HomeCoinPill = menu.coin_pill()
	assert_eq(menu.find_children("*", "CoinPill", true, false).size(), 1, "exactly one CoinPill on Home")
	for balance: int in [0, 1240, 99999, 9999999]:
		menu.set_coins(balance)
		await tree().process_frame
		assert_eq(menu.coin_text(), UiFormat.score(balance), "the pill reads %s" % UiFormat.score(balance))
		var label: Label = pill.number_label()
		var font: Font = label.get_theme_font("font")
		var text_width: float = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, pill.number_font_size()).x
		var pill_rect: Rect2 = _rect(pill)
		var text_rect: Rect2 = Rect2(label.get_global_rect().get_center() - Vector2(text_width * 0.5, 0.0), Vector2(text_width, 1.0))
		assert_true(pill_rect.encloses(_rect(label)), "%d: the number's rectangle is inside the pill" % balance)
		assert_true(text_rect.position.x >= pill_rect.position.x + 96.0 and text_rect.end.x <= pill_rect.position.x + 304.0, "%d: the digits stay between the coin and the +" % balance)
		assert_true(pill.number_font_size() >= UiTokens.HOME_COIN_FONT_MIN, "%d: the number is at least 36" % balance)
	menu.set_coins(2450)
	assert_eq(pill.number_font_size(), 56, "a short balance shows at 56 (SOU-269; 52 in Fredoka)")
	for best: int in [0, 581, 999999999]:
		menu.set_best_score(best)
		await tree().process_frame
		assert_eq(menu.best_text(), UiFormat.score(best), "Best reads %s" % UiFormat.score(best))
		var panel: Rect2 = _rect(menu.get_node("Safe/Layout/BestCenter/BestPanel") as Control)
		var number: Label = menu.get_node("%BestLabel") as Label
		var size: int = number.get_theme_font_size("font_size")
		var width: float = number.get_theme_font("font").get_string_size(number.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
		var laurels: float = float(UiTokens.HOME_LAUREL_INSET) + UiTokens.HOME_LAUREL.x
		assert_true(width <= panel.size.x - 2.0 * laurels, "%d: the number fits between the laurels" % best)
		assert_true(panel.encloses(_rect(number)), "%d: the number lies inside the panel" % best)
		assert_true(panel.size.x >= 600.0 - 0.5 and panel.size.x <= float(UiTokens.HOME_BEST_MAX_WIDTH) + 0.5, "%d: the panel is 600 to 880 wide (%.0f)" % [best, panel.size.x])
		assert_true(_near(panel.get_center().x, 540.0, 1.0), "%d: the panel is centred" % best)
		assert_true(size >= UiTokens.HOME_BEST_FONT_MIN, "%d: the number is at least 44" % best)
	menu.set_best_score(581)
	assert_eq((menu.get_node("%BestLabel") as Label).get_theme_font_size("font_size"), 82, "a short best shows at 82 (SOU-269; 76 in Fredoka)")
	return await _stop()


func test_after_an_abandoned_game_the_pill_counts_up_in_0_6_s() -> bool:
	await _start(100)
	var menu: MainMenuScreen = await _home_at(Vector2i(1080, 1920), Vector2.ZERO)
	assert_eq(menu.coin_text(), "100", "launch: the saved balance at once")
	assert_true(not menu.coin_pill().is_counting(), "no count on launch")
	_ui.hide_menu_for_play()
	await step_physics(30)
	_economy.grant_coins(50)
	_ui.show_menu(0, true)
	await step_physics(4)
	assert_eq(menu.coin_text(), "100", "the old balance during the cross-fade")
	for _frame: int in range(30):
		if menu.is_entering():
			break
		await tree().process_frame
	assert_true(menu.coin_pill().is_counting(), "it counts during the entry")
	await step_physics(int(0.7 * float(physics_hz())))
	assert_eq(menu.coin_text(), "150", "it ends on the new balance")
	return await _stop()


func test_the_plus_obeys_the_lock_and_the_pill_follows_purchases_elsewhere() -> bool:
	await _start(100)
	_ui.show_menu(0, false)
	await step_physics(2)
	_ui.menu_screen.plus_button().pressed.emit()
	assert_true(not _ui.shop_open(), "the + during the entry opens nothing")
	await _wait_entry()
	assert_true(not _ui.shop_open(), "and is not queued")
	_ui.menu_screen.plus_button().pressed.emit()
	assert_true(_ui.shop_open() and _ui.shop_origin() == UiRoot.ShopOrigin.MENU, "after the entry the + opens the Shop from Home")
	_ui.menu_screen.plus_button().pressed.emit()
	_economy.grant_coins(25)
	_ui.close_shop()
	assert_eq(_ui.menu_screen.coin_text(), "125", "Back from the Shop: the pill shows the new balance")
	for pair: Array in [["open_aquarium", "close_aquarium"], ["open_skins", "close_skins"], ["open_book", "close_book"]]:
		_ui.call(pair[0])
		await step_physics(2)
		_economy.store.coins -= 5
		_ui.call(pair[1])
		assert_eq(_ui.menu_screen.coin_text(), UiFormat.score(_economy.coins()), "after %s the pill shows the current balance" % pair[1])
	return await _stop()


# --- H23: the badges follow the store -------------------------------------------------------

func test_the_badges_follow_the_store() -> bool:
	await _start(0)
	var menu: MainMenuScreen = await _home_at(Vector2i(1080, 1920), Vector2.ZERO)
	var store: ProgressStore = _economy.store
	var book: LevelBook = _ui.level_book()
	for stage: int in range(2):
		if stage == 1:
			store.book_dates[2] = "2026-12-17"
			store.book_seen[2] = false
			store.unlock_all_earned_skins("2026-12-17")
			_ui.show_menu(0, false)
			await _wait_entry()
		assert_eq(menu.book_new_visible(), store.has_unseen(), "stage %d: the Book badge follows has_unseen()" % stage)
		assert_eq(menu.aquarium_new_visible(), Aquarium.new(_economy).has_unseen_trophy(), "stage %d: the Tank badge follows has_unseen_trophy()" % stage)
		assert_eq(menu.skins_new_visible(), Skins.new(store).has_unseen_earned(), "stage %d: the Skins badge follows has_unseen_earned()" % stage)
		assert_eq(menu.daily_dot_visible(), store.has_new_events() or Daily.dot_visible(book, store, Daily.today()), "stage %d: the Levels badge follows the daily rule" % stage)
	assert_true(menu.book_new_visible(), "an unseen entry lights the Book badge")
	for index: int in range(store.book_seen.size()):
		store.book_seen[index] = true
	_ui.show_menu(0, false)
	await _wait_entry()
	assert_true(not store.has_unseen() and not menu.book_new_visible(), "and seeing it clears it on the next opening")
	for button: Button in [menu.shop_button(), menu.settings_button(), menu.play_button()]:
		assert_true(button.find_children("*", "HomeAlertBadge", true, false).is_empty(), "no badge on %s" % button.name)
	return await _stop()


# --- H24 to H26: motion -------------------------------------------------------------------

func test_the_entry_has_five_groups_in_order_and_locks_the_plus_and_ranking() -> bool:
	await _start(0)
	var menu: MainMenuScreen = await _home_at(Vector2i(1080, 1920), Vector2.ZERO)
	assert_true(is_equal_approx(menu.entry_total_s(), 0.49), "the entry is 0.49 s")
	var groups: Array[Array] = menu.entry_groups()
	assert_eq(groups.size(), 5, "five groups")
	assert_true(groups[0].has(menu.get_node("Safe/Layout/LogoHolder")) and groups[0].has(menu.leaderboard_button()) and groups[0].has(menu.coin_pill()), "1: the top bar and the logo")
	assert_true(groups[1].has(menu.ocean_life()) and groups[1].has(menu.get_node("Safe/Layout/BestCenter")), "2: the creatures and the Best panel")
	assert_true(groups[2].has(menu.play_button()) and groups[3].has(menu.levels_button()) and groups[4].has(menu.get_node("%Row")), "3 to 5: Play, Levels, the row")
	_ui.show_menu(0, false)
	await step_physics(3)
	assert_true(not _ui.menu_accepts_input(), "locked during the entry")
	menu.leaderboard_button().pressed.emit()
	menu.plus_button().pressed.emit()
	await tree().process_frame
	assert_true(not _ui.ranking_open() and not _ui.shop_open(), "the Ranking button and the + do nothing in the entry")
	var started: float = game_seconds()
	await _wait_entry()
	assert_true(game_seconds() - started <= 0.49 + 0.15, "Home responds about 0.49 s after launch")
	return await _stop()


func test_the_motion_stops_while_home_is_hidden_and_runs_again_when_it_opens() -> bool:
	await _start(0)
	var menu: MainMenuScreen = await _home_at(Vector2i(1080, 1920), Vector2.ZERO)
	menu.set_book_new(true)
	await tree().process_frame
	var badge: HomeAlertBadge = menu.badges()[1]
	var life: MenuOceanLife = menu.ocean_life()
	assert_true(menu.is_breathing() and menu.is_floating() and menu.decor().is_moving() and badge.is_pulsing(), "after the entry: Play breathes, the logo floats, the rays move, the badge pulses")
	assert_true(life.is_processing(), "the creatures move")
	assert_true(not menu.is_processing(), "the menu itself has no per-frame work")
	_ui.open_settings_from_menu()
	await step_physics(2)
	_ui.close_settings()
	await step_physics(2)
	assert_true(not menu.is_entering() and menu.is_breathing(), "Back from Settings replays nothing and keeps the motion")
	menu.close()
	await tree().process_frame
	assert_true(not menu.is_breathing() and not menu.is_floating() and not menu.decor().is_moving() and not badge.is_pulsing(), "closed: every looping tween is stopped")
	assert_true(not life.is_processing() and not menu.is_processing(), "closed: no _process runs")
	for view: PieceVisual in life.views():
		assert_true(not view.is_processing(), "closed: no creature blinks")
	assert_true(not menu.coin_pill().is_counting(), "closed: no coin count")
	menu.open()
	await tree().process_frame
	assert_true(menu.is_breathing() and menu.is_floating() and menu.decor().is_moving() and badge.is_pulsing() and life.is_processing(), "open again: the ambient motion runs")
	# H25: the constants of part 7.
	assert_true(is_equal_approx(UiMotion.MENU_BREATH_PEAK, 1.04) and is_equal_approx(UiMotion.MENU_BREATH_S, 1.6), "breath 1.00 to 1.04 in 1.6 s")
	assert_true(is_equal_approx(UiTokens.HOME_LOGO_FLOAT_PX, 8.0) and is_equal_approx(UiTokens.HOME_LOGO_FLOAT_S, 4.0), "logo float 8 px, 4.0 s")
	assert_true(is_equal_approx(UiTokens.HOME_RAYS_DRIFT_PX, 24.0) and is_equal_approx(UiTokens.HOME_RAYS_ALPHA_MIN, 0.55) and is_equal_approx(UiTokens.HOME_RAYS_ALPHA_MAX, 0.8), "rays 24 px, alpha 0.55 to 0.80")
	assert_true(UiTokens.MENU_BUBBLES <= 14, "at most 14 bubbles")
	var largest_bob: float = 0.0
	var largest_tilt: float = 0.0
	for frame: int in range(300):
		for index: int in range(5):
			largest_bob = maxf(largest_bob, absf(MenuOceanLife.bob_at(index, float(frame) / 60.0)))
			largest_tilt = maxf(largest_tilt, absf(MenuOceanLife.tilt_at(index, float(frame) / 60.0)))
	assert_true(largest_bob <= 10.0 + 0.001 and largest_tilt <= 0.04 + 0.0001, "bob at most 10 px, tilt at most 0.04 rad over 5 s")
	return await _stop()


# --- H20 to H22, H27, H28: text, contrast, press, budget, focus ------------------------------

static func _luminance(colour: Color) -> float:
	var channels: Array[float] = []
	for value: float in [colour.r, colour.g, colour.b]:
		channels.append(value / 12.92 if value <= 0.03928 else pow((value + 0.055) / 1.055, 2.4))
	return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2]


static func _contrast(a: Color, b: Color) -> float:
	var la: float = _luminance(a)
	var lb: float = _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func test_text_sizes_contrast_press_focus_and_budget() -> bool:
	await _start(0)
	var menu: MainMenuScreen = await _home_at(Vector2i(1080, 1920), Vector2.ZERO)
	# H20: the type table of 6.1 (no profile rows: part 0), about 1.08x for Baloo 2 (SOU-269:
	# 112, 64, 44 and 36 in Fredoka).
	assert_eq(menu.play_button().get_theme_font_size("font_size"), 120, "Play 120")
	assert_eq(menu.levels_button().get_theme_font_size("font_size"), 70, "Levels 70")
	assert_eq((menu.get_node("%TotalLabel") as Label).get_theme_font_size("font_size"), 48, "the star total 48")
	assert_eq((menu.get_node("Safe/Layout/BestCenter/BestPanel/BestRow/BestCaption") as Label).get_theme_font_size("font_size"), 38, "BEST SCORE 38")
	var row_size: int = menu.row_font_size()
	assert_true(row_size >= 26 and row_size <= 32, "row labels 26 to 32 (%d)" % row_size)
	for button: Button in menu.row_buttons():
		var tile: HomeNavTile = button as HomeNavTile
		assert_eq(tile.label().get_theme_font_size("font_size"), row_size, "%s shares the row's size" % button.name)
		assert_true(tile.label_width(row_size) <= tile.label_room(), "%s fits its strip with 8 px at each end (%.1f of %.1f)" % [button.name, tile.label_width(row_size), tile.label_room()])
	print("  row label size %d, Settings %.1f px in %.1f px" % [row_size, (menu.settings_button() as HomeNavTile).label_width(row_size), (menu.settings_button() as HomeNavTile).label_room()])
	var levels: Button = menu.levels_button()
	var pill: Rect2 = _rect(menu.get_node("Safe/Layout/LevelsButton/StarPill") as Control)
	var chevron: Rect2 = _rect(menu.get_node("Safe/Layout/LevelsButton/Chevron") as Control)
	menu.set_star_total(120, 120)
	await tree().process_frame
	pill = _rect(menu.get_node("Safe/Layout/LevelsButton/StarPill") as Control)
	var label_end: float = _rect(levels).position.x + 40.0 + 100.0 + 24.0 + levels.get_theme_font("font").get_string_size("Levels", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 70).x
	assert_true(label_end < pill.position.x and pill.end.x < chevron.position.x, "Levels, 120 / 120 and the chevron do not touch")
	assert_true(_rect(levels).encloses(pill) and _rect(levels).encloses(chevron), "the pill and the chevron are inside Levels")
	# H21: every text and plate pair of 6.1 from the tokens.
	var pairs: Array[Array] = [
		[UiTokens.WHITE, UiTokens.DEEP_OCEAN_DARK], [UiTokens.NAVY, UiTokens.CREAM],
		[UiTokens.NAVY, UiTokens.GOLD], [UiTokens.NAVY, UiTokens.CREAM_SHADE], [UiTokens.WHITE, UiTokens.BADGE_RED],
	]
	for pair: Array in pairs:
		assert_true(_contrast(pair[0], pair[1]) >= 4.5, "contrast %s on %s is %.2f" % [pair[0], pair[1], _contrast(pair[0], pair[1])])
	# H22: the focus styles and the press scale.
	for button: Button in menu.focus_order():
		var focus: StyleBox = button.get_theme_stylebox("focus")
		assert_true(focus != null and not focus is StyleBoxEmpty, "%s has a focus style" % button.name)
	for button: Button in [menu.play_button(), menu.levels_button(), menu.shop_button()]:
		button.button_down.emit()
		await step_physics(int(0.1 * float(physics_hz())))
		assert_true(absf(button.scale.x - UiMotion.PRESS_SCALE) < 0.001, "%s scales to 0.95 when pressed" % button.name)
		if button == menu.play_button():
			assert_true(not menu.is_breathing(), "Play does not breathe while down")
		button.button_up.emit()
		await step_physics(int(0.1 * float(physics_hz())))
	# H8: Play is the largest and tallest control.
	var play_area: float = menu.play_button().size.x * menu.play_button().size.y
	for button: Button in [menu.levels_button(), menu.shop_button(), menu.leaderboard_button(), menu.plus_button()]:
		assert_true(button.size.x * button.size.y < play_area and button.size.y < menu.play_button().size.y, "Play is larger and taller than %s" % button.name)
	# H28: the focus order, wrapping; Play holds the default focus.
	var order: Array[Button] = menu.focus_order()
	var names: Array[String] = []
	for button: Button in order:
		names.append(button.text)
	assert_eq(names, ["Play", "Levels", "Shop", "Book", "Tank", "Skins", "Settings"] as Array[String], "focus order of part 8")
	for index: int in range(order.size()):
		assert_eq(order[index].get_node(order[index].focus_next), order[(index + 1) % order.size()], "focus %d -> next" % index)
		assert_eq(order[index].get_node(order[index].focus_previous), order[(index + order.size() - 1) % order.size()], "focus %d -> previous" % index)
	assert_eq(menu.plus_button().focus_mode, Control.FOCUS_CLICK, "the + takes the focus on click only")
	var visible_buttons: int = 0
	for node: Node in menu.find_children("*", "BaseButton", true, false):
		if (node as BaseButton).is_visible_in_tree():
			visible_buttons += 1
	assert_eq(visible_buttons, 9, "Play, Levels, five tiles, the + and the Ranking button")
	# H27: the decoration budget.
	assert_true(menu.find_children("*", "OceanBackground", true, false).is_empty(), "no OceanBackground on Home")
	var decor: HomeDecor = menu.decor()
	for layer: TextureRect in [decor.backdrop, decor.rays, decor.reef_left, decor.reef_right, decor.splash, decor.seabed]:
		assert_true(layer.get_script() == null, "%s is a plain TextureRect (no _draw)" % layer.name)
	var screen_area: float = 1080.0 * 1920.0
	var big_alpha_layers: int = 0
	for layer: Control in [decor.rays, decor.reef_left, decor.reef_right, decor.splash, decor.seabed, menu.ocean_life()]:
		var shown: Rect2 = _rect(layer).intersection(Rect2(0.0, 0.0, 1080.0, 1920.0))
		if shown.get_area() >= 0.4 * screen_area:
			big_alpha_layers += 1
	assert_true(big_alpha_layers <= 2, "at most two large alpha layers (%d)" % big_alpha_layers)
	var bytes: int = 0
	var textures: Dictionary = {}
	for node: Node in menu.find_children("*", "", true, false):
		for property: String in ["texture", "icon", "tile_icon"]:
			var value: Variant = node.get(property)
			if value is Texture2D:
				textures[(value as Texture2D).resource_path] = value
		if node is Control:
			for state: String in ["normal", "pressed", "panel"]:
				if (node as Control).has_theme_stylebox_override(state):
					var box: StyleBox = (node as Control).get_theme_stylebox(state)
					if box is StyleBoxTexture and (box as StyleBoxTexture).texture != null:
						textures[(box as StyleBoxTexture).texture.resource_path] = (box as StyleBoxTexture).texture
	# H27 as the Board decided it (part 0.7, 2026-12-17): the 32 MB counts the textures
	# only Home uses; the creature set is shared with the game and does not count. Both
	# sums are printed.
	var shared_bytes: int = 0
	var home_files: int = 0
	for path: Variant in textures.keys():
		var texture: Texture2D = textures[path]
		var weight: int = texture.get_width() * texture.get_height() * 4
		assert_true(maxi(texture.get_width(), texture.get_height()) <= 2048, "%s is at most 2048 px" % path)
		if String(path).begins_with("res://assets/creatures/") or String(path).begins_with("res://assets/skins/"):
			shared_bytes += weight
		else:
			bytes += weight
			home_files += 1
	print("  Home textures: %d files, %.2f MB uncompressed; shared creature layers %.2f MB" % [home_files, float(bytes) / 1048576.0, float(shared_bytes) / 1048576.0])
	assert_true(bytes <= 32 * 1048576, "the Home textures weigh at most 32 MB (%.2f MB)" % (float(bytes) / 1048576.0))
	return await _stop()


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
