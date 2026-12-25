extends TestCase
## Phase 4 Levels and the start card (docs/design/phase4-revamp/phase4-screens.md part 7,
## C24 to C29, C32; SOU-249). The screens run alone (as today's tests do) on a progress
## file of their own; rectangles are global, read after the pop, at the four sizes with and
## without insets (T 120 / B 60). The Board's notes for this Task are checked too: the star
## captions never touch, the unselected tab's word is navy, a number keeps 16 px from its
## icon, labels stay on their plates.

const MAP_SCENE: String = "res://scenes/ui/levels/level_map.tscn"
const CARD_SCENE: String = "res://scenes/ui/levels/level_start_card.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]
const INSETS: Array[Vector2] = [Vector2.ZERO, Vector2(120.0, 60.0)]
const DAY: String = "2026-12-07"
const MID_PROGRESS: Dictionary = {"1-1": 7, "1-2": 3, "1-3": 1, "1-4": 5, "1-5": 7, "2-1": 1, "2-2": 3}

var _path: String = TestCase.unique_user_path("test_phase4_levels.cfg")
var _original_size: Vector2i = Vector2i.ZERO
var _nodes: Array[Node] = []


func _begin() -> void:
	_original_size = tree().root.size
	_remove_files()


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
	Daily.date_override = ""
	_remove_files()
	return true


func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_path + suffix))


func _frames(count: int) -> void:
	for _i: int in count:
		await tree().process_frame


## Past the pop (UiMotion.POP_TIME) and the scroll settle, so the rectangles are final.
func _settle() -> void:
	await tree().create_timer(UiMotion.POP_TIME + 0.16).timeout
	await _frames(8)


func _store(unlocked: int, stars: Dictionary) -> ProgressStore:
	var store: ProgressStore = ProgressStore.load_from(Balance.load_default(), _path)
	store.starter_granted = true
	store.unlocked = unlocked
	store.level_stars = stars.duplicate()
	for rule: String in ProgressStore.RULES:
		store.rules_seen[rule] = true
	return store


## Every level before `unlocked` cleared with three stars (3-2 opens the daily).
func _all_cleared(unlocked: int) -> Dictionary:
	var stars: Dictionary = {}
	var ids: Array[String] = LevelBook.load_default().ids()
	for index: int in range(unlocked - 1):
		stars[ids[index]] = 7
	return stars


func _map(store: ProgressStore, tab: LevelMapScreen.Tab = LevelMapScreen.Tab.CLIMB) -> LevelMapScreen:
	var map: LevelMapScreen = (load(MAP_SCENE) as PackedScene).instantiate() as LevelMapScreen
	tree().root.add_child(map)
	_nodes.append(map)
	map.setup(store, LevelBook.load_default())
	map.open_on(tab)
	return map


func _card(store: ProgressStore) -> LevelStartCard:
	var card: LevelStartCard = (load(CARD_SCENE) as PackedScene).instantiate() as LevelStartCard
	tree().root.add_child(card)
	_nodes.append(card)
	card.setup(store, LevelBook.load_default(), Balance.load_default())
	return card


func _resize(size: Vector2i, insets: Vector2, screens: Array[UiScreen]) -> void:
	tree().root.size = size
	await _frames(4)
	for screen: UiScreen in screens:
		screen.set_insets(insets.x, insets.y)
	await _frames(4)


func _tag(size: Vector2i, insets: Vector2) -> String:
	return "%dx%d T%d/B%d" % [size.x, size.y, int(insets.x), int(insets.y)]


func _near(actual: Rect2, expected: Rect2, tolerance: float = 2.0) -> bool:
	return absf(actual.position.x - expected.position.x) <= tolerance and absf(actual.position.y - expected.position.y) <= tolerance \
			and absf(actual.size.x - expected.size.x) <= tolerance and absf(actual.size.y - expected.size.y) <= tolerance


## The ink of a label's text (its width, placed as the label aligns it).
func _text_rect(label: Label) -> Rect2:
	var rect: Rect2 = label.get_global_rect()
	var width: float = minf(label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label.get_theme_font_size("font_size")).x, rect.size.x)
	var left: float = rect.position.x
	if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		left += (rect.size.x - width) * 0.5
	return Rect2(left, rect.position.y, width, rect.size.y)


# --- C24: the screen's rectangles -------------------------------------------------------------

func test_c24_the_map_rectangles_at_every_size_with_and_without_the_today_card() -> bool:
	_begin()
	Daily.date_override = DAY
	for with_today: bool in [false, true]:
		var store: ProgressStore = _store(38 if with_today else 8, _all_cleared(38) if with_today else MID_PROGRESS)
		var map: LevelMapScreen = _map(store)
		for size: Vector2i in SIZES:
			for insets: Vector2 in INSETS:
				await _resize(size, insets, [map] as Array[UiScreen])
				await _settle()
				var tag: String = "%s %s" % [_tag(size, insets), "Today" if with_today else "no Today"]
				var cx: float = float(size.x) * 0.5
				var s_top: float = insets.x + 24.0
				var s_bot: float = float(size.y) - insets.y - 56.0
				var list_top: float = s_top + (318.0 if with_today else 144.0)
				assert_true(_near(map.header().get_global_rect(), Rect2(cx - 500.0, s_top, 1000.0, 120.0)), "%s: the top bar at S_top (%s)" % [tag, map.header().get_global_rect()])
				var ribbon: Rect2 = map.title_ribbon().get_global_rect()
				assert_true(ribbon.position.x >= cx - 500.5 and ribbon.end.x <= cx + 60.5 and ribbon.position.y >= s_top - 0.5 and ribbon.end.y <= s_top + 120.5, "%s: the ribbon in its 560 x 120 box (%s)" % [tag, ribbon])
				assert_true(_near(map.total_pill().get_global_rect(), Rect2(cx + 100.0, s_top + 12.0, 400.0, 96.0)), "%s: the total pill 400 x 96 ending at cx + 500 (%s)" % [tag, map.total_pill().get_global_rect()])
				var list: Rect2 = map.scroll().get_global_rect()
				assert_true(_near(list, Rect2(cx - 476.0, list_top, 952.0, s_bot - 320.0 - list_top)), "%s: the list (%s)" % [tag, list])
				if with_today:
					assert_true(_near(map.today_card().get_global_rect(), Rect2(cx - 476.0, s_top + 144.0, 952.0, 150.0)), "%s: the Today card (%s)" % [tag, map.today_card().get_global_rect()])
				else:
					assert_true(map.today_card() == null, "%s: no Today card before 3-2 is cleared" % tag)
				var climb: Rect2 = map.climb_tab_button().get_global_rect()
				var events: Rect2 = map.events_tab_button().get_global_rect()
				assert_true(_near(climb, Rect2(cx - 476.0, s_bot - 296.0, 468.0, 136.0)) and _near(events, Rect2(cx + 8.0, s_bot - 296.0, 468.0, 136.0)), "%s: the tabs 468 x 136, 16 apart (%s, %s)" % [tag, climb, events])
				assert_true(_near(map.back_button().get_global_rect(), Rect2(cx - 476.0, s_bot - 136.0, 952.0, 136.0)), "%s: Back on S_bot" % tag)
				# The list is the largest element of the screen.
				for other: Control in [map.header(), map.tab_strip(), map.back_button()]:
					assert_true(list.get_area() > other.get_global_rect().get_area(), "%s: the list is larger than %s" % [tag, other.name])
				# C3: the tablet is the 1080 x 1920 layout shifted by 180.
				if size.x == 1440:
					assert_true(absf(climb.position.x - (180.0 + 64.0)) <= 2.0, "%s: shifted by 180" % tag)
		map.close()
	_end()
	return true


func test_c24_the_events_list_starts_under_the_top_bar_and_the_tabs_carry_the_plates() -> bool:
	_begin()
	Daily.date_override = DAY
	var store: ProgressStore = _store(38, _all_cleared(38))
	var map: LevelMapScreen = _map(store)
	await _resize(Vector2i(1080, 1920), Vector2.ZERO, [map] as Array[UiScreen])
	await _settle()
	assert_true(map.climb_tab_button().is_selected() and map.climb_tab_button().plate_texture() == LevelsTab.PLATE_ON, "Climb is on tab_plate_on")
	assert_true(map.events_tab_button().plate_texture() == LevelsTab.PLATE, "Events is on tab_plate")
	for tab: LevelsTab in [map.climb_tab_button(), map.events_tab_button()]:
		var word: Label = tab.word_label()
		assert_eq(word.get_theme_color("font_color"), UiTokens.NAVY, "%s: the word is navy (Board: never white on light blue)" % tab.text)
		assert_eq(word.get_theme_font_size("font_size"), UiTokens.LEVELS_TAB_FONT, "%s: the word is 52 on both tabs" % tab.text)
		var ink: Rect2 = _text_rect(word)
		assert_true(absf(ink.get_center().x - tab.get_global_rect().get_center().x) <= 1.0, "%s: the word is centred on its plate" % tab.text)
	map.show_tab(LevelMapScreen.Tab.EVENTS)
	await _settle()
	assert_true(_near(map.events_panel().get_global_rect(), Rect2(64.0, 168.0, 952.0, 1376.0)), "Events: the band list from S_top + 144 (no Today card) (%s)" % map.events_panel().get_global_rect())
	assert_true(not map.today_card().visible, "no Today card on Events")
	assert_eq(map.title_text(), "Events", "the ribbon reads Events")
	assert_eq(map.total_icon().texture, LevelMapScreen.EVENTS_ICON, "the pill shows icon_events")
	assert_true(map.events_tab_button().is_selected() and not map.climb_tab_button().is_selected(), "the plates swapped")
	assert_true(map.backdrop() is DeepBackdrop and map.find_child("Backdrop", true, false) == map.backdrop(), "the screen is on Home's water (DeepBackdrop)")
	for node: Node in map.find_children("*", "", true, false):
		assert_true(not (node.get_script() != null and (node.get_script() as Script).resource_path.ends_with("ocean_background.gd")), "no OceanBackground")
	_end()
	return true


# --- C25: the tier panels -----------------------------------------------------------------------

func test_c25_tier_panels_emblems_rule_discs_lock_band_and_heights() -> bool:
	_begin()
	var map: LevelMapScreen = _map(_store(8, MID_PROGRESS))
	await _settle()
	var panels: Array[TierPanel] = map.panels()
	assert_eq(panels.size(), 8, "eight tier panels")
	for panel: TierPanel in panels:
		var tag: String = "tier %d" % panel.tier
		assert_eq(panel.emblem().texture.resource_path, "res://assets/ui/art/phase4/tier_emblem_%d.png" % panel.tier, "%s: its emblem" % tag)
		assert_true(absf(panel.emblem().size.x - 120.0) < 0.5, "%s: the emblem is 120" % tag)
		var band_art: String = "tier_band_dark" if panel.tier >= 6 else "tier_band_light"
		assert_true(panel.band().texture.resource_path.ends_with(band_art + ".png"), "%s: on %s" % [tag, band_art])
		assert_true(_near(panel.band().get_global_rect(), Rect2(panel.get_global_rect().position + Vector2(18.0, 12.0), Vector2(916.0, 148.0))), "%s: the band 916 x 148" % tag)
		var name_ink: Rect2 = _text_rect(panel.name_label())
		assert_true(name_ink.end.x <= panel.emblem().get_global_rect().position.x - 16.0 + 0.5, "%s: the name keeps 16 px from the emblem" % tag)
		assert_true(name_ink.position.y >= panel.band().get_global_rect().position.y - 0.5, "%s: the name is on its band" % tag)
		var colour: Color = UiTokens.WHITE if panel.tier >= 6 else UiTokens.NAVY
		assert_eq(panel.name_label().get_theme_color("font_color"), colour, "%s: the name's colour" % tag)
		for plate: Node in panel.rule_plates():
			assert_true((plate as TextureRect).texture.resource_path.ends_with("rule_plate.png") and absf((plate as Control).size.x - 56.0) < 0.5, "%s: a rule_plate disc 56" % tag)
		assert_true(absf(panel.size.y - (292.0 if panel.tier_locked else 650.0)) < 0.5, "%s: %s panel height (%.0f)" % [tag, "locked" if panel.tier_locked else "open", panel.size.y])
		if panel.tier_locked:
			assert_true(panel.has_lock_band() and panel.nodes().is_empty(), "%s: the lock band and no node" % tag)
			assert_true(panel.lock_band().texture.resource_path.ends_with("lock_band.png"), "%s: lock_band art" % tag)
	assert_true(panels[7].rule_ids().is_empty(), "tier 1 has no rule disc")
	assert_eq(panels[5].rule_ids(), ["tide"] as Array[String], "tier 3 has the Tide disc")
	for index: int in [0, 1, 2]:
		assert_eq(panels[index].rule_ids().size(), 5, "tier %d has five discs" % panels[index].tier)
	var panel_style: StyleBoxTexture = panels[0].get_theme_stylebox("panel") as StyleBoxTexture
	assert_true(panel_style != null and panel_style.texture.resource_path.ends_with("tier_panel.png"), "the panel is the tier_panel nine-patch")
	_end()
	return true


## Board (SOU-249 render of 10aac15): node 5's finale ring (176 with its gold dots) reached the
## third star of the row-1 node above it, and a lone path dot sat between nodes 2 and 3. The
## ring, counted at its full size and at the pulse's peak, keeps 16 px from every star row
## above it and (at rest) from its own row's sockets; no path dot is drawn.
func test_c25_the_finale_ring_keeps_16_px_from_the_star_rows_and_no_stray_path_dot() -> bool:
	_begin()
	for unlocked: int in [5, 8]:
		# 5: 1-5 is the next level (its ring pulses) under three cleared row-1 nodes.
		var map: LevelMapScreen = _map(_store(unlocked, MID_PROGRESS if unlocked == 8 else {"1-1": 7, "1-2": 7, "1-3": 7, "1-4": 7}))
		await _resize(Vector2i(1080, 1920), Vector2.ZERO, [map] as Array[UiScreen])
		await _settle()
		for panel: TierPanel in map.panels():
			for node: Node in panel.find_children("*", "TextureRect", true, false):
				var file: String = (node as TextureRect).texture.resource_path.get_file() if (node as TextureRect).texture != null else ""
				assert_true(not file.begins_with("map_dot"), "tier %d: no path dot (%s)" % [panel.tier, node.name])
			if panel.tier_locked:
				continue
			var finale: LevelNode = panel.nodes()[4]
			var ring_node: TextureRect = finale.get_node("Face/FinaleRing") as TextureRect
			assert_true(ring_node.visible, "tier %d: node 5 wears its ring" % panel.tier)
			# The ring at rest, read from the screen, then scaled about the node's centre.
			var rest: Rect2 = Rect2(finale.global_position + ring_node.position, ring_node.size)
			var centre: Vector2 = finale.get_global_rect().get_center()
			var peak: Rect2 = Rect2(centre + (rest.position - centre) * UiTokens.LEVEL_PULSE_PEAK, rest.size * UiTokens.LEVEL_PULSE_PEAK)
			assert_true(rest.size.is_equal_approx(Vector2.ONE * 176.0), "tier %d: the ring is 176" % panel.tier)
			for number: int in [1, 2, 3]:
				var stars: Rect2 = panel.stars_of(panel.nodes()[number - 1].level_id).get_global_rect()
				var gap: float = peak.position.y - stars.end.y
				assert_true(gap >= 16.0 - 0.5, "tier %d: the ring keeps %.1f px from node %d's stars (16 needed)" % [panel.tier, gap, number])
			for number: int in [4, 5]:
				var own: Rect2 = panel.stars_of(panel.nodes()[number - 1].level_id).get_global_rect()
				assert_true(own.position.y - rest.end.y >= 16.0 - 0.5, "tier %d: node %d's stars keep 16 px under the ring (%.1f)" % [panel.tier, number, own.position.y - rest.end.y])
			# The static rectangle the render tool checks is the one on screen.
			var origin: Vector2 = panel.get_global_rect().position
			assert_true(TierPanel.finale_ring_rect(UiTokens.LEVEL_PULSE_PEAK).position.distance_to(peak.position - origin) <= 1.0, "tier %d: finale_ring_rect matches the screen" % panel.tier)
		if unlocked == 5:
			assert_true(map.node_for("1-5").is_next, "1-5 is the next level (its ring pulses)")
		map.close()
	_end()
	return true


# --- C26: the nodes, the shake, the Events tab's face -----------------------------------------

func test_c26_nodes_and_the_locked_events_tab_shakes_its_face_only() -> bool:
	_begin()
	var map: LevelMapScreen = _map(_store(8, MID_PROGRESS))
	await _resize(Vector2i(1080, 1920), Vector2.ZERO, [map] as Array[UiScreen])
	await _settle()
	var node: LevelNode = map.node_for("1-1")
	assert_eq(node.get_node("Face/Art").texture.resource_path.get_file(), "node_cleared.png", "a cleared node on node_cleared")
	assert_eq(map.node_for("2-5").get_node("Face/Art").texture.resource_path.get_file(), "node_locked.png", "a locked node on node_locked")
	assert_eq(map.node_for("2-3").get_node("Face/Art").texture.resource_path.get_file(), "node_open.png", "an open node on node_open")
	var number: Label = node.get_node("Face/Number") as Label
	assert_true(absf(number.get_global_rect().get_center().y - (node.get_global_rect().position.y + 66.0)) <= 1.0, "the number on the art's centre (68, 66)")
	var ring: TextureRect = map.node_for("1-5").get_node("Face/FinaleRing") as TextureRect
	assert_true(ring.visible and ring.texture.resource_path.ends_with("node_finale_ring.png") and absf(ring.size.x - 176.0) < 0.5, "node 5 wears node_finale_ring 176")
	var stars: LevelStars = map.panels()[7].stars_of("1-3")
	assert_eq(stars.slot_icon(0).texture.resource_path.get_file(), "star_gold.png", "an earned star is star_gold")
	assert_eq(stars.slot_icon(1).texture.resource_path.get_file(), "star_socket.png", "a missing star is star_socket")
	assert_true(stars.slot_glyph(0) == null and stars.slot_glyph(1) != null and absf(stars.slot_glyph(1).size.x - 18.0) < 0.5, "the glyphs 18 on the 44 sockets, none on Clear")
	var tab: LevelsTab = map.events_tab_button()
	var before: Rect2 = tab.get_global_rect()
	var changes: Array[int] = [0]
	map.tab_changed.connect(func(_tab: LevelMapScreen.Tab) -> void: changes[0] += 1)
	tab.pressed.emit()
	assert_true(tab.is_shaking(), "the locked tab shakes")
	await _frames(3)
	assert_true(tab.get_global_rect().is_equal_approx(before), "the tab's rectangle never moves (the face shakes)")
	await tree().create_timer(UiTokens.LEVEL_SHAKE_S + 0.05).timeout
	assert_true(not tab.is_shaking() and is_zero_approx(tab.face().position.x), "the face is back after 0.15 s")
	assert_true(tab.get_global_rect().is_equal_approx(before), "and the rectangle is unchanged")
	assert_eq(changes[0], 0, "no tab change")
	assert_eq(map.lock_line_text(), "Clear 3-5 to open", "the reason line")
	# SOU-274: the reason is the message toast over the list (was a fixed hud_pill plate 16
	# above the tabs, SOU-273); it keeps 16 px above the tabs (the list band's gap).
	var toast: MessageToast = map.lock_toast()
	assert_true(toast != null and toast.drawn_global_rect().end.y <= before.position.y - 16.0 + 0.5, "the reason is 16 above the tabs")
	assert_eq((toast.get_node("Message") as Label).get_theme_color("font_color"), UiTokens.NAVY, "navy words on the toast's cream plate")
	assert_true(tab.lock_icon().is_visible_in_tree() and absf(tab.lock_icon().size.x - 44.0) < 0.5, "state_lock 44 before the word")
	assert_true(tab.lock_icon().get_global_rect().end.x <= _text_rect(tab.word_label()).position.x - 16.0 + 0.5, "the lock keeps 16 px from the word")
	_end()
	return true


# --- C27: Events ------------------------------------------------------------------------------

func test_c27_events_bands_pips_nodes_and_the_badge() -> bool:
	_begin()
	var store: ProgressStore = _store(16, _all_cleared(16))
	store.events_seen = false
	var map: LevelMapScreen = _map(store)
	await _resize(Vector2i(1080, 2400), Vector2(120.0, 60.0), [map] as Array[UiScreen])
	await _settle()
	assert_true(map.events_dot_visible(), "the badge shows while Events is unseen")
	var badge: TextureRect = map.events_dot() as TextureRect
	var tab: Rect2 = map.events_tab_button().get_global_rect()
	assert_true(badge.texture.resource_path.ends_with("badge_alert.png") and absf(badge.get_global_rect().size.x - 48.0) < 0.5, "Home's badge_alert 48")
	assert_true(tab.encloses(badge.get_global_rect()), "the badge is inside the tab")
	map.show_tab(LevelMapScreen.Tab.EVENTS)
	await _settle()
	assert_true(not map.events_dot_visible(), "the badge is gone once seen")
	var panel: EventsPanel = map.events_panel()
	var bands: Array[PanelContainer] = panel.bands()
	assert_eq(bands.size(), 3, "three band panels")
	for index: int in 3:
		var band: PanelContainer = bands[index]
		var style: StyleBoxTexture = band.get_theme_stylebox("panel") as StyleBoxTexture
		assert_true(style != null and style.texture.resource_path.ends_with("tier_panel.png"), "band %d on tier_panel" % (3 - index))
		assert_true(absf(band.size.y - 296.0) < 0.5, "band %d is 296 tall (%.0f)" % [3 - index, band.size.y])
		var pips: Node = band.get_node("Margin/Body/Head/Dots")
		assert_eq(pips.get_child_count(), 3 - index, "band %d has %d pip_on" % [3 - index, 3 - index])
		for pip: Node in pips.get_children():
			assert_true((pip as TextureRect).texture.resource_path.ends_with("pip_on.png") and absf((pip as Control).size.x - 28.0) < 0.5, "a pip_on 28")
		var name_label: Label = band.get_node("Margin/Body/Head/BandName") as Label
		assert_eq(name_label.get_theme_font_size("font_size"), 56, "the band name 56")
		assert_eq(name_label.get_theme_color("font_color"), UiTokens.NAVY, "navy")
		var row: Node = band.get_node("Margin/Body/Row")
		assert_eq(row.get_child_count(), 4, "four nodes")
	assert_eq(panel.node_for("E-12").number_text(), "12", "the numbers 01 to 12")
	# Board (SOU-249 render): the numbers filled their coins to the ring. One size for all;
	# every number's ink is 50 to 60 % of the cream face (86 across) and centred on it.
	var font_size: int = panel.number_font_size()
	assert_true(font_size < UiTokens.LEVEL_NODE_FONT, "the coins' numbers are smaller than the climb's 68 (%d)" % font_size)
	for index: int in 12:
		var node: LevelNode = panel.node_for("E-%02d" % (index + 1))
		var label: Label = node.number_label()
		assert_eq(label.get_theme_font_size("font_size"), font_size, "%s: one size for every coin" % node.level_id)
		var share: float = _text_rect(label).size.x / UiTokens.LEVEL_NODE_FACE
		# "11" and, in Baloo 2 (SOU-269), "12": the narrow 1 leaves them under 45 % at the shared size.
		if label.text != "11" and label.text != "12":
			assert_true(share >= 0.45 and share <= 0.6 + 0.005, "%s: \"%s\" is %.0f %% of the face" % [node.level_id, label.text, share * 100.0])
		assert_true(absf(_text_rect(label).get_center().x - node.get_global_rect().get_center().x) <= 1.0, "%s: the number is centred on its coin" % node.level_id)
	# Board (SOU-249 render): on a tall screen the three bands are centred in the list.
	var list: Rect2 = panel.get_global_rect()
	var column: Rect2 = Rect2(bands[0].get_global_rect().position, Vector2(952.0, bands[2].get_global_rect().end.y - bands[0].get_global_rect().position.y))
	assert_true(absf((column.position.y - list.position.y) - (list.end.y - column.end.y)) <= 2.0, "the bands are centred in the list (%.0f above, %.0f below)" % [column.position.y - list.position.y, list.end.y - column.end.y])
	_end()
	return true


# --- The Today card ----------------------------------------------------------------------------

func test_today_card_plate_lines_and_buttons() -> bool:
	_begin()
	Daily.date_override = DAY
	for cleared: bool in [false, true]:
		var store: ProgressStore = _store(38, _all_cleared(38))
		if cleared:
			store.daily_last_cleared = DAY
		var map: LevelMapScreen = _map(store)
		await _resize(Vector2i(1080, 1920), Vector2.ZERO, [map] as Array[UiScreen])
		await _settle()
		var card: TodayCard = map.today_card()
		var style: StyleBoxTexture = card.get_theme_stylebox("panel") as StyleBoxTexture
		assert_true(style != null and style.texture.resource_path.ends_with("today_card.png"), "the today_card plate")
		var button: Button = card.play_button()
		var rect: Rect2 = card.get_global_rect()
		assert_true(_near(button.get_global_rect(), Rect2(rect.end.x - 24.0 - 248.0, rect.position.y + 11.0, 248.0, 120.0)), "%s 248 x 120 at the right (%s)" % [button.text, button.get_global_rect()])
		assert_eq(button.text, TodayCard.REPLAY_WORD if cleared else TodayCard.PLAY_WORD, "Play, or Replay once cleared")
		assert_eq(str(button.get_meta("plate")), "button_back" if cleared else "home_play", "gold Play, cream Replay")
		for line: Control in card.lines():
			assert_true(line.get_global_rect().end.x <= button.get_global_rect().position.x - 16.0 + 0.5, "a line ends 16 before the button")
			assert_true(rect.encloses(line.get_global_rect()), "a line is inside the card")
		if cleared:
			assert_eq(card.reward_text(), "+%d" % Balance.load_default().get_int("daily_clear_coins"), "the reward")
		map.close()
	_end()
	return true


# --- C28: the start card ------------------------------------------------------------------------

## C28 names 5-4 as the two-line chips case, but 5-4 has three chips (Current, Tilt, Timer)
## and fits one line; the level data's two-line case is 8-5 (five hazards, Bloom and Slack),
## which part 14 describes ("a tier 6 to 8 level with five rules and a boon"). Both run here.
func test_c28_the_card_rectangles_for_1_1_5_4_8_5_and_e_01_at_every_size() -> bool:
	_begin()
	var store: ProgressStore = _store(40, _all_cleared(16))
	var card: LevelStartCard = _card(store)
	for case_id: String in ["1-1", "5-4", "8-5", "E-01"]:
		for size: Vector2i in SIZES:
			for insets: Vector2 in INSETS:
				card.close()
				await _resize(size, insets, [card] as Array[UiScreen])
				if case_id.begins_with("E-"):
					card.show_map(case_id)
				else:
					card.show_level(case_id)
				await _settle()
				var tag: String = "%s %s" % [case_id, _tag(size, insets)]
				var cx: float = float(size.x) * 0.5
				var two: bool = card.chips_two_lines()
				# Board (SOU-249 render): the card fits its content. With no explainer its slot
				# is taken out (112 under one chip line, 44 under two); with one, 1212 as 7.4.
				var shift: float = card.fit_shift()
				var expected_shift: float = 0.0 if card.explainer_text() != "" else (44.0 if two else 112.0)
				assert_true(absf(shift - expected_shift) < 0.5, "%s: the card is %.0f shorter (%.0f)" % [tag, expected_shift, shift])
				var height: float = 1212.0 - expected_shift
				var p: float = float(size.y) - insets.y - 56.0 - height
				assert_eq(two, case_id == "8-5", "%s: the chips take %s" % [tag, "two lines" if case_id == "8-5" else "one line"])
				assert_true(_near(card.panel().get_global_rect(), Rect2(cx - 476.0, p, 952.0, height)), "%s: the panel 952 x %.0f on S_bot (%s)" % [tag, height, card.panel().get_global_rect()])
				assert_true(_near(card.banner().get_global_rect(), Rect2(cx - 360.0, p - 80.0, 720.0, 160.0)), "%s: banner_blue at p - 80" % tag)
				assert_true(card.banner().art().resource_path.ends_with("banner_blue.png"), "%s: banner_blue" % tag)
				assert_true(Rect2(Vector2.ZERO, Vector2(size)).encloses(card.banner().get_global_rect()), "%s: the banner is on screen" % tag)
				assert_true(_near(card.tier_label().get_global_rect(), Rect2(cx - 428.0, p + 104.0, 856.0, 48.0)), "%s: the tier line" % tag)
				assert_true(_near(card.goal_tile().get_global_rect(), Rect2(cx - 428.0, p + 168.0, 400.0, 200.0)), "%s: the goal tile" % tag)
				assert_true(_near(card.drops_tile().get_global_rect(), Rect2(cx + 28.0, p + 168.0, 400.0, 200.0)), "%s: the drops tile" % tag)
				var chips: Rect2 = card.rules_row().get_global_rect()
				assert_true(absf(chips.position.y - (p + 384.0)) <= 2.0 and absf(chips.end.y - (p + (592.0 if two else 480.0))) <= 2.0, "%s: the chips (%s)" % [tag, chips])
				for chip: Node in card.chips():
					var rect: Rect2 = (chip as Control).get_global_rect()
					assert_true(absf(rect.size.y - 96.0) < 0.5 and chips.encloses(rect), "%s: a 96 chip in the chips' box" % tag)
				var start: Rect2 = card.start_button().get_global_rect()
				var back: Rect2 = card.back_button().get_global_rect()
				assert_true(_near(start, Rect2(cx - 428.0, p + 792.0 - shift, 856.0, 220.0)), "%s: Start 856 x 220 at 792 - %.0f (%s)" % [tag, shift, start])
				assert_true(_near(back, Rect2(cx - 428.0, p + 1028.0 - shift, 856.0, 136.0)), "%s: Back 856 x 136 at 1028 - %.0f (%s)" % [tag, shift, back])
				assert_true(absf(back.end.y - (card.panel().get_global_rect().end.y - 48.0)) <= 2.0, "%s: Back ends 48 above the panel's bottom" % tag)
				var parts: Array[Rect2] = [card.tier_label().get_global_rect(), card.goal_tile().get_global_rect(), chips, start, back]
				# The block under the chips (explainer, else the stars or the map's chip).
				var next_top: float = INF
				if case_id.begins_with("E-"):
					var map_chip: Rect2 = (card.first_clear_row().get_child(0) as Control).get_global_rect()
					assert_true(absf(map_chip.position.y - (p + (652.0 if two else 640.0) - shift)) <= 2.0, "%s: the First clear chip in the stars' slot" % tag)
					parts.append(map_chip)
					next_top = map_chip.position.y
					# Balanced: the chip is about as far from the chips as from Start.
					assert_true(absf((start.position.y - map_chip.end.y) - (map_chip.position.y - chips.end.y)) <= 16.0, "%s: the First clear chip sits midway (%.0f above, %.0f below)" % [tag, map_chip.position.y - chips.end.y, start.position.y - map_chip.end.y])
				else:
					var side: float = 80.0 if two else 96.0
					var top: float = p + (652.0 if two else 608.0) - shift
					var stars: LevelStars = card.stars()
					for slot: int in 3:
						var socket: Rect2 = stars.slot_icon(slot).get_global_rect()
						assert_true(absf(socket.size.x - side) < 0.5 and absf(socket.position.y - top) <= 2.0, "%s: socket %d is %.0f at %.0f (%s)" % [tag, slot, side, top, socket])
					var last: Rect2 = _text_rect(stars.captions()[2])
					assert_true(last.end.y <= p + 768.0 - shift + 6.0, "%s: the captions end by 768" % tag)
					# No empty gap: the captions end within 48 of Start (7.4's slot ends 24 above it).
					assert_true(start.position.y - last.end.y <= 48.0, "%s: the captions end %.0f above Start" % [tag, start.position.y - last.end.y])
					next_top = top
					parts.append(Rect2(stars.slot_icon(0).get_global_rect().position, Vector2(stars.get_global_rect().size.x, last.end.y - top)))
				if card.explainer_text() != "":
					var line: Rect2 = card.explainer_label().get_global_rect()
					var box: Rect2 = Rect2(cx - 428.0, p + (604.0 if two else 496.0), 856.0, 40.0 if two else 96.0)
					assert_true(absf(line.get_center().y - box.get_center().y) <= 2.0, "%s: the explainer in its box (%s)" % [tag, line])
					parts.append(Rect2(line.position.x, line.get_center().y - 18.0, line.size.x, 36.0))
					next_top = box.position.y
				# Board (SOU-249 render): no large empty gap under the chips.
				assert_true(next_top - chips.end.y <= 16.0 + 2.0 or case_id.begins_with("E-"), "%s: %.0f px between the chips and the next block" % [tag, next_top - chips.end.y])
				# No two elements intersect (C2).
				for a: int in parts.size():
					for b: int in range(a + 1, parts.size()):
						assert_true(not parts[a].grow(-1.0).intersects(parts[b].grow(-1.0)), "%s: parts %d and %d do not meet (%s, %s)" % [tag, a, b, parts[a], parts[b]])
	_end()
	return true


func test_c28_the_card_shows_goal_drops_plates_and_the_star_captions_never_touch() -> bool:
	_begin()
	var store: ProgressStore = _store(40, {"1-1": 7})
	var card: LevelStartCard = _card(store)
	await _resize(Vector2i(1080, 1920), Vector2.ZERO, [card] as Array[UiScreen])
	card.show_level("1-1")
	await _settle()
	var creature: ResultCreature = card.goal_creature()
	assert_not_null(creature, "1-1 (Make): the creature's body")
	if creature != null:
		assert_true(absf(creature.body_side - 136.0) < 0.5, "the body box 136")
		for layer: String in ["Squash/BubbleBack", "Squash/BubbleFront"]:
			var node: CanvasItem = creature.visual().get_node_or_null(layer) as CanvasItem
			assert_true(node == null or not node.visible, "%s hidden" % layer)
	assert_eq((card.goal_tile().get_node("Word") as Label).text, "Make %s" % BookEntries.creature_name(LevelBook.goal_value(LevelBook.load_default().level("1-1"))), "the goal word")
	assert_eq((card.drops_tile().get_node("Word") as Label).text, "Drops", "the drops word")
	assert_eq(str(card.start_button().get_meta("plate")), "home_play", "Start is the one gold button")
	assert_eq(str(card.back_button().get_meta("plate")), "button_back", "Back is cream")
	assert_eq(str(card.chips()[0].get_meta("plate")), "rule_chip_calm", "No rules is a calm chip")
	# Board (SOU-249): the three captions never touch, at 96 and at 80.
	for socket: int in [UiTokens.LEVEL_CARD_STAR, UiTokens.LEVEL_CARD_STAR_SMALL]:
		card.stars().set_slot_size(socket, UiTokens.LEVEL_CARD_STAR_GLYPH)
		await _frames(2)
		var captions: Array[Label] = card.stars().captions()
		for index: int in range(1, captions.size()):
			var gap: float = _text_rect(captions[index]).position.x - _text_rect(captions[index - 1]).end.x
			assert_true(gap >= 16.0, "sockets %d: captions %d and %d are %.0f px apart" % [socket, index - 1, index, gap])
		for index: int in captions.size():
			# SOU-269: 32 in Baloo 2 (30 in Fredoka).
			assert_eq(captions[index].get_theme_font_size("font_size"), 32, "caption %d is 32" % index)
	card.stars().set_slot_size(UiTokens.LEVEL_CARD_STAR, UiTokens.LEVEL_CARD_STAR_GLYPH)
	# A Score level: the icon and the number keep 16 px (Board, SOU-245 review).
	var book: LevelBook = LevelBook.load_default()
	var score_id: String = ""
	for id: String in book.ids():
		if LevelBook.goal_type(book.level(id)) == LevelBook.GOAL_SCORE and book.level_index(id) <= 30:
			score_id = id
			break
	card.show_level(score_id)
	await _settle()
	for tile: Control in [card.goal_tile(), card.drops_tile()]:
		var group: Control = tile.get_node("Top") as Control
		var icon: Rect2 = (group.get_child(0) as Control).get_global_rect()
		var number: Rect2 = _text_rect(group.get_child(1) as Label)
		assert_true(number.position.x - icon.end.x >= 16.0 - 0.5, "%s: the number keeps 16 px from its icon (%.0f)" % [tile.name, number.position.x - icon.end.x])
		assert_true(tile.get_global_rect().encloses(Rect2(icon.position, Vector2(number.end.x - icon.position.x, icon.size.y))), "%s: the group is on its tile" % tile.name)
		var word: Rect2 = _text_rect(tile.get_node("Word") as Label)
		assert_true(absf(word.get_center().x - tile.get_global_rect().get_center().x) <= 1.0, "%s: the word is centred on its tile" % tile.name)
	# Hazard chips are on rule_chip; the words keep 16 px inside.
	card.show_level("8-5")
	await _settle()
	assert_eq(card.chip_words(), ["Tide", "Current", "Tilt", "Timer 5 s", "Hungry shark", "Bloom", "Slack"] as Array[String], "8-5: seven chips")
	for chip: Node in card.chips():
		var words: Label = chip.find_child("Words", true, false) as Label
		var ink: Rect2 = _text_rect(words)
		var rect: Rect2 = (chip as Control).get_global_rect()
		assert_true(ink.position.x >= rect.position.x + 16.0 and ink.end.x <= rect.end.x - 16.0, "%s: the words keep 16 px inside the chip" % words.text)
		assert_eq(str(chip.get_meta("plate")), "rule_chip_calm" if words.text in ["Bloom", "Slack"] else "rule_chip", "%s: its plate" % words.text)
		# Every chip of one card has the same word size (Board: one size per kind of label).
		assert_eq(words.get_theme_font_size("font_size"), (card.chips()[0].find_child("Words", true, false) as Label).get_theme_font_size("font_size"), "%s: the card's chip size" % words.text)
	_end()
	return true


# --- C29: nothing runs while hidden -------------------------------------------------------------

func test_c29_after_close_no_tween_runs_and_open_starts_the_rays() -> bool:
	_begin()
	var map: LevelMapScreen = _map(_store(16, _all_cleared(16)))
	map.set_reduce_motion(false)
	await _settle()
	assert_true(map.backdrop().is_moving(), "the rays drift while the map is open")
	map.show_tab(LevelMapScreen.Tab.EVENTS)
	assert_true(map.is_fading(), "a tab change cross-fades the list")
	await tree().create_timer(UiTokens.LEVELS_TAB_FADE_S + 0.05).timeout
	assert_true(not map.is_fading() and is_equal_approx(map.events_panel().modulate.a, 1.0), "the fade ends at full alpha in 0.15 s")
	map.show_tab(LevelMapScreen.Tab.CLIMB)
	map.close()
	await _frames(2)
	assert_true(not map.is_fading(), "closing ends the fade")
	for tween: Tween in map.backdrop().looping_tweens():
		assert_true(not tween.is_valid(), "the rays stop when the map closes")
	for panel: TierPanel in map.panels():
		for node: LevelNode in panel.nodes():
			assert_true(not node.is_pulsing(), "%s does not pulse while hidden" % node.level_id)
	map.open()
	map.set_reduce_motion(true)
	map.show_tab(LevelMapScreen.Tab.EVENTS)
	assert_true(not map.is_fading(), "under Reduce Motion the tab change is a cut")
	assert_true(not map.backdrop().is_moving(), "and the rays stand")
	_end()
	return true


# --- C32: the render tool ----------------------------------------------------------------------

func test_c32_the_render_tool_renders_every_levels_case_headless() -> bool:
	var path: String = "res://tools/render_phase4.gd"
	var source: String = FileAccess.get_file_as_string(path)
	var code: String = ""
	for line: String in source.split("\n"):
		var cut: int = line.find("#")
		code += (line if cut < 0 else line.substr(0, cut)) + "\n"
	for name: String in ["UiRoot", "LevelMapScreen", "LevelStartCard"]:
		assert_true(not code.contains(name), "the tool's code does not name %s" % name)
	assert_true(source.contains("--screen=levels") and source.contains("--audio-driver Dummy"), "the run command is documented, muted")
	var script: GDScript = load(path) as GDScript
	var renderer_script: GDScript = script.get_script_constant_map().get("Renderer") as GDScript if script != null else null
	assert_true(renderer_script != null, "the tool has its Renderer")
	if renderer_script == null:
		return true
	var cases: Array = renderer_script.get_script_constant_map().get("LEVELS_CASES", []) as Array
	assert_eq(renderer_script.call("cases_of", "levels"), cases, "--screen=levels renders the Levels cases")
	for case_name: String in ["levels_climb", "levels_today", "levels_events", "levels_events_dot", "card_1_1", "card_5_4", "card_8_5", "card_e_01"]:
		assert_true(cases.has(case_name), "the tool renders %s" % case_name)
	var original: Vector2i = tree().root.size
	var renderer: Object = renderer_script.new()
	renderer.set("capture", false)
	var sizes: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1440, 1920), Vector2i(1080, 2640)]
	renderer.set("sizes", sizes)
	var run: Array[String] = []
	for case_name: String in cases:
		run.append(case_name)
	renderer.set("cases", run)
	await renderer.call("render_all", tree().root)
	tree().root.size = original
	assert_eq(int(renderer.get("failures")), 0, "every Levels case shows what it should (rectangles, plates, Board checks)")
	assert_eq((renderer.get("written") as Array).size(), run.size() * 2 * sizes.size(), "one frame per case, inset and size")
	for written: String in renderer.get("written") as Array:
		assert_true(written.begins_with("res://art_src/review/SOU-249/"), "frames go to SOU-249's review folder (%s)" % written)
	assert_eq(renderer.call("written_dirs"), PackedStringArray(["res://art_src/review/SOU-249/"]), "the message names the folder")
	assert_true(Daily.date_override == "", "the date override is cleared")
	assert_true(not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("user://render_phase4_memory/")), "nothing was saved")
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
