extends TestCase
## SOU-273, Board self-test of main `ad62b83` at 1080 x 1920: three texts that touched,
## overlapped or were cut. The Board's rules for text: in proportion to its plate,
## nothing touches or overlaps, balanced groups.
##  1. The Today card: every daily level's goal, drops and rules end a clear 16 px before
##     Play (or Replay); 6-4's "5.5 s" was under Play.
##  2. "Clear 3-5 to open" (locked Events): readable navy on its own plate, on screen,
##     off the tabs. (SOU-274: it is now the message toast, which may cover the nodes
##     for its short life; tests/test_levels_lock_toast.gd checks its motion.)
##  3. My Aquarium: every item name of data/aquarium.json fits its card uncut, drawn the
##     same way on every card of a tab; "Sandbar lighthouse" was cut at both ends.

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const MAP_SCENE: String = "res://scenes/ui/levels/level_map.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400)]
## The Board's clear gap between a text and the plate or button beside it.
const GAP: float = 16.0

var _map_path: String = TestCase.unique_user_path("test_text_fit_sou273.cfg")
var SETTINGS_PATH: String = unique_user_path("test_text_fit_sou273_settings.cfg")
var PROGRESS_PATH: String = unique_user_path("test_text_fit_sou273_progress.cfg")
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
	for path: String in [_map_path, SETTINGS_PATH, PROGRESS_PATH]:
		for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))


func _frames(count: int) -> void:
	for _i: int in count:
		await tree().process_frame


func _settle() -> void:
	await tree().create_timer(UiMotion.POP_TIME + 0.16).timeout
	await _frames(8)


## The ink of a label: its text's width where the label aligns it, its rect's height.
func _ink(label: Label) -> Rect2:
	var rect: Rect2 = label.get_global_rect()
	var width: float = label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label.get_theme_font_size("font_size")).x
	var left: float = rect.position.x
	if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		left += (rect.size.x - width) * 0.5
	return Rect2(left, rect.position.y, width, rect.size.y)


## The WCAG contrast ratio of two colours.
func _contrast(a: Color, b: Color) -> float:
	var la: float = _luminance(a)
	var lb: float = _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _luminance(color: Color) -> float:
	var channels: Array[float] = []
	for value: float in [color.r, color.g, color.b]:
		channels.append(value / 12.92 if value <= 0.03928 else pow((value + 0.055) / 1.055, 2.4))
	return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2]


# --- 1. The Today card ---------------------------------------------------------------------

func test_every_daily_level_fits_the_today_card_with_a_clear_gap_to_play() -> bool:
	_begin()
	var book: LevelBook = LevelBook.load_default()
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels.json"))
	var daily: Array = file["daily"]
	assert_true(daily.size() >= 12, "the daily list is read from data/levels.json (%d ids)" % daily.size())
	var card: TodayCard = TodayCard.new()
	tree().root.add_child(card)
	_nodes.append(card)
	for id: Variant in daily:
		for cleared: bool in [false, true]:
			card.show_daily(str(id), book.level(str(id)), cleared, 40, Balance.load_default())
			await _frames(2)
			var tag: String = "%s %s" % [id, "cleared" if cleared else "open"]
			var button: Rect2 = card.play_button().get_global_rect()
			var plate: Rect2 = card.get_global_rect()
			var drawn: int = 0
			for line: Control in card.lines():
				for item: Node in line.find_children("*", "Control", true, false):
					var control: Control = item as Control
					if not control.is_visible_in_tree() or control is Container:
						continue
					var rect: Rect2 = _ink(control as Label) if control is Label else control.get_global_rect()
					drawn += 1
					assert_true(rect.end.x <= button.position.x - GAP + 0.5, "%s: %s '%s' ends %.0f px before %s (16 needed)" % [tag, control.name, (control as Label).text if control is Label else "", button.position.x - rect.end.x, card.play_button().text])
					assert_true(plate.grow(0.5).encloses(rect), "%s: %s is inside the card" % [tag, control.name])
			assert_true(drawn >= 4, "%s: the lines were read (%d items)" % [tag, drawn])
			if str(id) == "6-4" and not cleared:
				assert_true(card.chip_rules().has(ProgressStore.RULE_TIMER), "6-4 shows the Timer chip")
	return _end()


# --- 2. "Clear 3-5 to open" ------------------------------------------------------------------

## SOU-274 replaced the fixed plate (and the list that shrank for it) with the game's
## message toast, which may cover the list for its short life (Board 2026-12-25). What
## stays: readable words in proportion to their plate, on screen, off the tabs.
func test_the_locked_events_reason_is_readable_on_screen_and_touches_no_tab() -> bool:
	_begin()
	var store: ProgressStore = ProgressStore.load_from(Balance.load_default(), _map_path)
	store.starter_granted = true
	store.unlocked = 8
	store.level_stars = {"1-1": 7, "1-2": 3, "1-3": 1, "1-4": 5, "1-5": 7, "2-1": 1, "2-2": 3}
	for rule: String in ProgressStore.RULES:
		store.rules_seen[rule] = true
	var map: LevelMapScreen = (load(MAP_SCENE) as PackedScene).instantiate() as LevelMapScreen
	tree().root.add_child(map)
	_nodes.append(map)
	map.setup(store, LevelBook.load_default())
	map.open_on(LevelMapScreen.Tab.CLIMB)
	for size: Vector2i in SIZES:
		tree().root.size = size
		await _frames(4)
		map.set_insets(0.0, 0.0)
		await _settle()
		var tag: String = "%dx%d" % [size.x, size.y]
		var list_before: Rect2 = map.scroll().get_global_rect()
		map.events_tab_button().pressed.emit()
		await _frames(4)
		assert_eq(map.lock_line_text(), "Clear 3-5 to open", "%s: the reason shows" % tag)
		var toast: MessageToast = map.lock_toast()
		# Measured while fully shown (held after its fade-in).
		await tree().create_timer(BookToast.FADE_IN_S + 0.05).timeout
		map.lock_toast_tween().pause()
		toast.modulate.a = 1.0
		await _frames(2)
		var label: Label = toast.get_node("Message") as Label
		var plate: Rect2 = toast.get_global_rect()
		var ink: Rect2 = _ink(label)
		var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(size))
		var style: StyleBoxFlat = toast.get_theme_stylebox("panel") as StyleBoxFlat
		assert_eq(label.get_theme_color("font_color"), UiTokens.NAVY, "%s: navy words" % tag)
		assert_true(_contrast(UiTokens.NAVY, style.bg_color) >= 7.0, "%s: navy on the cream plate reads easily (contrast %.1f : 1)" % [tag, _contrast(UiTokens.NAVY, style.bg_color)])
		# The pale list panel: the plate stands off it by its navy rim and its shadow.
		assert_true(style.border_color == UiTokens.NAVY and style.border_width_top >= UiTokens.BORDER_THIN and style.shadow_size > 0, "%s: a navy rim and a shadow set the plate off the pale list panel" % tag)
		assert_true(screen.encloses(toast.drawn_global_rect()), "%s: the plate is on screen (%s)" % [tag, plate])
		assert_true(ink.position.x >= plate.position.x + 32.0 - 0.5 and ink.end.x <= plate.end.x - 32.0 + 0.5, "%s: the words keep 32 px from the plate's round ends (%s in %s)" % [tag, ink, plate])
		assert_true(absf(ink.get_center().x - plate.get_center().x) <= 1.0, "%s: the words are centred on the plate" % tag)
		var text_size: int = label.get_theme_font_size("font_size")
		# 0.35 to 0.6: the toast's flat plate is all face (the hud_pill's 96 had a lip and
		# round ends, hence 0.55 there); the toast is the same as every other message toast.
		assert_true(float(text_size) / plate.size.y >= 0.35 and float(text_size) / plate.size.y <= 0.6, "%s: the words in proportion to the plate (%d on %.0f)" % [tag, text_size, plate.size.y])
		for tab: Control in [map.climb_tab_button(), map.events_tab_button()]:
			var rect: Rect2 = tab.get_global_rect()
			assert_true(toast.drawn_global_rect().end.y <= rect.position.y - GAP + 0.5, "%s: the plate keeps 16 px above %s (%.0f)" % [tag, tab.name, rect.position.y - toast.drawn_global_rect().end.y])
		assert_true(map.scroll().get_global_rect().is_equal_approx(list_before), "%s: the list keeps its size under the message" % tag)
		# A tab change removes it.
		map.show_tab(LevelMapScreen.Tab.CLIMB)
		await _frames(2)
		assert_true(map.lock_toast() == null and map.lock_line_text() == "", "%s: Climb removes the reason" % tag)
		assert_true(map.scroll().get_global_rect().is_equal_approx(list_before), "%s: and the list is unchanged" % tag)
	return _end()


# --- 3. My Aquarium: every item name -------------------------------------------------------------

func test_every_aquarium_name_fits_its_card_uncut_and_each_tab_draws_its_names_alike() -> bool:
	_begin()
	var balance: Balance = Balance.load_default()
	var economy: Economy = Economy.new(ProgressStore.load_from(balance, PROGRESS_PATH), balance)
	economy.grant_start_inventory()
	economy.store.coins = 100000
	# Every tier paid: the trophies show their names, not "Tier n".
	economy.store.tiers_paid = 255
	economy.store.save()
	var ui: UiRoot = (load(UI_SCENE) as PackedScene).instantiate() as UiRoot
	ui.setup(SettingsStore.load_from(SETTINGS_PATH), null, economy)
	tree().root.add_child(ui)
	_nodes.append(ui)
	tree().root.size = Vector2i(1080, 1920)
	await step_physics(4)
	ui.open_aquarium()
	await step_physics(30)
	await _frames(2)
	var screen: AquariumScreen = ui.aquarium_screen
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/aquarium.json"))
	var wanted: Dictionary = {}
	for item: Variant in file["items"]:
		wanted[str((item as Dictionary)["id"])] = str((item as Dictionary)["name"])
	var seen: Dictionary = {}
	for tab: int in (file["groups"] as Array).size():
		screen.select_tab(tab)
		await _frames(2)
		var sizes: Dictionary = {}
		var lines: Dictionary = {}
		var boxes: Dictionary = {}
		for card: DecorCard in screen.cards():
			var label: Label = card.name_label()
			var tag: String = "tab %d %s '%s'" % [tab, card.item_id, label.text]
			if wanted.has(card.item_id):
				assert_eq(label.text, wanted[card.item_id], "%s: the card shows the data's name" % tag)
				seen[card.item_id] = true
			sizes[label.get_theme_font_size("font_size")] = true
			lines[card.name_lines] = true
			boxes[card.picture_box().size] = true
			var origin: Vector2 = card.get_global_rect().position
			var cream: Rect2 = Rect2(origin + AquariumTokens.CARD_CREAM.position, AquariumTokens.CARD_CREAM.size)
			var room: Rect2 = cream.grow_individual(-10.0, 0.0, -10.0, 0.0)
			var font: Font = label.get_theme_font("font")
			var font_size: int = label.get_theme_font_size("font_size")
			assert_true(label.get_line_count() <= card.name_lines and label.get_visible_line_count() == label.get_line_count(), "%s: every line shows (%d of %d, %d allowed)" % [tag, label.get_visible_line_count(), label.get_line_count(), card.name_lines])
			# Each line of the name (wrapped at spaces as the label does) fits the room.
			var text_lines: PackedStringArray = [label.text] if card.name_lines == 1 else _wrap(label.text, font, font_size, room.size.x)
			assert_true(text_lines.size() <= card.name_lines, "%s: %d lines" % [tag, text_lines.size()])
			for text_line: String in text_lines:
				var width: float = font.get_string_size(text_line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
				assert_true(width <= room.size.x + 0.5, "%s: '%s' fits the 182 px room (%.0f)" % [tag, text_line, width])
			var name_rect: Rect2 = label.get_global_rect()
			assert_true(name_rect.position.x >= room.position.x - 0.5 and name_rect.end.x <= room.end.x + 0.5, "%s: the name is in the cream area, 10 px from its sides (%s)" % [tag, name_rect])
			var picture_end: float = card.picture_box().get_global_rect().end.y
			assert_true(name_rect.position.y >= picture_end - 0.5, "%s: the name is under the picture" % tag)
			if card.name_lines == 1:
				# One line: the row of main (y 170, 40 tall) as before.
				assert_true(absf(name_rect.position.y - (origin.y + AquariumTokens.CARD_NAME_Y)) <= 0.5, "%s: the one-line row at y 170" % tag)
			else:
				# Two lines: the whole text box (both lines with their leading) lies between
				# the picture and the state line's icon.
				# The glyphs' own ink, line by line (an autowrapped label's minimum size is 1 px,
				# and this font draws taller than its line height).
				var ink: Vector2 = _ink_rows(label, text_lines)
				assert_true(ink.y - ink.x > float(font_size) * 0.5, "%s: the ink was measured (%.0f to %.0f)" % [tag, ink.x, ink.y])
				var top: float = ink.x
				var bottom: float = ink.y
				var icon_top: float = card.state_icon().get_global_rect().position.y if card.state_icon().visible else card.state_line().get_global_rect().position.y
				assert_true(top >= picture_end - 0.5 and bottom <= icon_top + 0.5, "%s: both lines sit between the picture (%.0f) and the state line (%.0f): %.0f to %.0f" % [tag, picture_end, icon_top, top, bottom])
		if not screen.cards().is_empty():
			assert_eq(sizes.size(), 1, "tab %d: one name size on every card (%s)" % [tab, sizes.keys()])
			assert_eq(lines.size(), 1, "tab %d: the same lines on every card" % tab)
			assert_eq(boxes.size(), 1, "tab %d: the same picture box on every card" % tab)
	for id: String in wanted:
		assert_true(seen.has(id), "%s ('%s') has a card that was checked" % [id, wanted[id]])
	assert_true(seen.has("trophy_2"), "Sandbar lighthouse was checked")
	return _end()


## The global y span (top, bottom) of the glyphs' ink of `lines` drawn by `label`, placed as a
## vertically centred Label places them (each line's ascent and descent from its shaped
## text, `line_spacing` between lines). Also checks two lines never touch each other.
func _ink_rows(label: Label, lines: PackedStringArray) -> Vector2:
	var font: Font = label.get_theme_font("font")
	var font_size: int = label.get_theme_font_size("font_size")
	var spacing: float = float(label.get_theme_constant("line_spacing"))
	var ts: TextServer = TextServerManager.get_primary_interface()
	var shaped: Array[TextLine] = []
	var total: float = 0.0
	for text: String in lines:
		var line: TextLine = TextLine.new()
		line.add_string(text, font, font_size)
		shaped.append(line)
		total += line.get_line_ascent() + line.get_line_descent()
	total += spacing * float(maxi(lines.size() - 1, 0))
	var rect: Rect2 = label.get_global_rect()
	var y: float = rect.position.y + (rect.size.y - total) * 0.5
	var top: float = INF
	var bottom: float = -INF
	var last_bottom: float = -INF
	for line: TextLine in shaped:
		var baseline: float = y + line.get_line_ascent()
		var line_top: float = INF
		var line_bottom: float = -INF
		for glyph: Dictionary in ts.shaped_text_get_glyphs(line.get_rid()):
			var rid: RID = glyph.get("font_rid", RID())
			if not rid.is_valid():
				continue
			var key: Vector2i = Vector2i(int(glyph.get("font_size", font_size)), 0)
			var index: int = int(glyph.get("index", 0))
			var offset: Vector2 = ts.font_get_glyph_offset(rid, key, index)
			var size: Vector2 = ts.font_get_glyph_size(rid, key, index)
			if size.y <= 0.0:
				continue
			var glyph_top: float = baseline + (glyph.get("offset", Vector2.ZERO) as Vector2).y + offset.y
			line_top = minf(line_top, glyph_top)
			line_bottom = maxf(line_bottom, glyph_top + size.y)
		assert_true(line_top >= last_bottom + 2.0, "'%s': two lines of a name never touch (%.1f after %.1f)" % [label.text, line_top, last_bottom])
		last_bottom = line_bottom
		top = minf(top, line_top)
		bottom = maxf(bottom, line_bottom)
		y += line.get_line_ascent() + line.get_line_descent() + spacing
	return Vector2(top, bottom)


## `text` wrapped at spaces into `room` px, as the name label's smart word wrap does.
func _wrap(text: String, font: Font, size: int, room: float) -> PackedStringArray:
	var result: PackedStringArray = []
	var current: String = ""
	for word: String in text.split(" ", false):
		if current.is_empty():
			current = word
		elif font.get_string_size(current + " " + word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x <= room:
			current += " " + word
		else:
			result.append(current)
			current = word
	if not current.is_empty():
		result.append(current)
	return result


func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
