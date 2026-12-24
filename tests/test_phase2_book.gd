extends TestCase
## SOU-232: the Phase 2 Ocean Book (docs/design/phase2-revamp/phase2-design.md 5, 6 and
## part 9, P19 to P27; the Board's notes on the mock and the Director's decisions on the
## art win over the spec). The list and the page at the four sizes with and without
## insets, the header and its bar, the gold 11 / 11, the cards of every group, the page's
## stage (the creature at most 70 % of its height), chip, note and tiles, the milestones
## (page sparkle, gold shine), the page slide, the motion stopping while the screen is
## hidden, and the render tool's Book cases. Rectangles are the real `get_global_rect()`
## of the nodes after the screen opened and settled. `UiRoot` runs on its own with
## temporary files.

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]
const INSETS: Array[Vector2] = [Vector2.ZERO, Vector2(120.0, 60.0)]
const GROUP_PLATES: Array[String] = ["book_card_small", "book_card_medium", "book_card_big", "book_card_giant"]
const GROUP_WORDS: Array[String] = ["Small", "Medium", "Big", "Giant"]

var SETTINGS_PATH: String = unique_user_path("test_phase2_book_settings.cfg")
var PROGRESS_PATH: String = unique_user_path("test_phase2_book_progress.cfg")

var _ui: UiRoot = null
var _economy: Economy = null
var _original_size: Vector2i = Vector2i.ZERO


func _remove_files() -> void:
	for path: String in [SETTINGS_PATH, PROGRESS_PATH, PROGRESS_PATH + ".bak", PROGRESS_PATH + ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## A UiRoot with a fresh progress file: `unlocked` entries have a date and a count;
## those in `unseen` are not yet opened, the others are.
func _start(unlocked: Array[int], unseen: Array[int] = []) -> UiRoot:
	_remove_files()
	var balance: Balance = Balance.load_default()
	_economy = Economy.new(ProgressStore.load_from(balance, PROGRESS_PATH), balance)
	_economy.grant_start_inventory()
	for size: int in unlocked:
		_economy.store.book_dates[size - 1] = "2026-12-05"
		_economy.store.book_counts[size - 1] = 10 * size + 3
		_economy.store.book_seen[size - 1] = not unseen.has(size)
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


## The book at `size` with `insets`, opened (or kept open) and settled (the pop is over).
func _open_at(size: Vector2i, insets: Vector2) -> OceanBookScreen:
	tree().root.size = size
	await step_physics(4)
	var book: OceanBookScreen = _ui.book_screen
	book.set_insets(insets.x, insets.y)
	if not _ui.book_open():
		_ui.open_book()
	await step_physics(30)
	await tree().process_frame
	await tree().process_frame
	return book


func _settle() -> void:
	await step_physics(4)
	await tree().process_frame
	await tree().process_frame


func _all() -> Array[int]:
	var all: Array[int] = []
	for size: int in range(1, 12):
		all.append(size)
	return all


func _tag(size: Vector2i, insets: Vector2) -> String:
	return "%dx%d T%d/B%d" % [size.x, size.y, int(insets.x), int(insets.y)]


func _near(actual: float, expected: float, tolerance: float = 2.0) -> bool:
	return absf(actual - expected) <= tolerance


## The control's rectangle at rest (a press scales a button about its pivot).
func _rect(control: Control) -> Rect2:
	var origin: Vector2 = control.get_global_transform().origin - control.pivot_offset * (Vector2.ONE - control.scale)
	return Rect2(origin, control.size * control.get_global_transform().get_scale())


func _inside(outer: Rect2, inner: Rect2, slack: float = 0.5) -> bool:
	return outer.grow(slack).encloses(inner)


## The words of a label as drawn (font size and outline included).
func _words(label: Label) -> float:
	var font: Font = label.get_theme_font("font")
	return font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label.get_theme_font_size("font_size")).x


## The title sits on its ribbon between the stars, 14 px from each (the Board's rule).
func _check_ribbon(ribbon: BookRibbon, title: String, what: String) -> void:
	var box: Rect2 = ribbon.get_global_rect()
	var label: Label = ribbon.title_label()
	var rect: Rect2 = label.get_global_rect()
	assert_eq(label.text, title, "%s: the ribbon reads %s" % [what, title])
	var factor: float = box.size.x / BookTokens.RIBBON_FILE.x
	var left_star: float = box.position.x + BookTokens.RIBBON_STAR_LEFT_END * factor
	var right_star: float = box.position.x + BookTokens.RIBBON_STAR_RIGHT_START * factor
	assert_true(_inside(box, rect), "%s: the title lies on the ribbon (%s in %s)" % [what, rect, box])
	assert_true(rect.size.x >= _words(label) - 0.5, "%s: the label holds its words" % what)
	assert_true(rect.position.x - left_star >= 14.0 - 0.5 and right_star - rect.end.x >= 14.0 - 0.5, "%s: 14 px between the stars and the title (%.1f, %.1f)" % [what, rect.position.x - left_star, right_star - rect.end.x])
	assert_true(_near(rect.get_center().x, box.get_center().x, 1.0), "%s: the title is centred on the ribbon" % what)


# --- P19, P20: the list ---------------------------------------------------------------------

func test_p19_the_list_rectangles_hold_at_the_eight_sizes_and_only_1920_with_insets_scrolls() -> bool:
	await _start([1, 2, 3])
	var by_size: Dictionary = {}
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var book: OceanBookScreen = await _open_at(size, insets)
			var tag: String = _tag(size, insets)
			var cx: float = float(size.x) * 0.5
			var s_top: float = insets.x + 24.0
			var s_bot: float = float(size.y) - insets.y - 56.0
			var ribbon: Rect2 = _rect(book.list_ribbon())
			var header: Rect2 = _rect(book.header())
			var scroll: Rect2 = _rect(book.scroll())
			var back: Rect2 = _rect(book.list_back_button())
			assert_true(_near(ribbon.get_center().x, cx) and ribbon.position.y >= s_top - 2.0 and ribbon.end.y <= s_top + 132.0, "%s: the ribbon is centred in its box at S_top (%s)" % [tag, ribbon])
			assert_true(ribbon.size.x <= 642.0 and ribbon.size.y <= 132.0, "%s: the ribbon fits 640 x 130 (%s)" % [tag, ribbon.size])
			assert_true(_near(header.position.x, cx - 476.0) and _near(header.position.y, s_top + 146.0) and _near(header.size.x, 952.0) and _near(header.size.y, 120.0), "%s: the header is 952 x 120 at S_top + 146 (%s)" % [tag, header])
			var room: float = float(size.y) - insets.x - insets.y - 530.0
			assert_true(_near(scroll.position.x, cx - 476.0) and _near(scroll.position.y, s_top + 290.0) and _near(scroll.size.x, 952.0) and _near(scroll.size.y, minf(1280.0, room)), "%s: the grid area is 952 x min(1280, %.0f) at S_top + 290 (%s)" % [tag, room, scroll])
			assert_true(_near(back.position.x, cx - 476.0) and _near(back.position.y, s_bot - 136.0) and _near(back.size.x, 952.0) and _near(back.size.y, 136.0), "%s: Back is 952 x 136 at S_bot - 136 (%s)" % [tag, back])
			var named: Dictionary = {"ribbon": ribbon, "header": header, "scroll": scroll, "back": back}
			var keys: Array = named.keys()
			for a: int in range(keys.size()):
				for b: int in range(a + 1, keys.size()):
					assert_true(not (named[keys[a]] as Rect2).intersects(named[keys[b]] as Rect2), "%s: %s and %s do not overlap" % [tag, keys[a], keys[b]])
			var scrolls: bool = book.grid().size.y > book.scroll().size.y + 1.0
			var short: bool = size.y == 1920 and insets.y > 0.0
			assert_eq(scrolls, short, "%s: the grid scrolls only at 1920 with insets (grid %.0f, area %.0f)" % [tag, book.grid().size.y, book.scroll().size.y])
			_check_ribbon(book.list_ribbon(), "Ocean Book", tag)
			# The header's number and bar inside the header (real rectangles).
			var count: Rect2 = book.header().count_label().get_global_rect()
			var track: Rect2 = book.header().track().get_global_rect()
			assert_true(_inside(header, count) and _near(count.position.x, header.position.x + 32.0) and _near(count.get_center().y, header.position.y + 54.0, 4.0), "%s: n / 11 at x + 32 on the cream row (%s)" % [tag, count])
			assert_true(count.size.x >= _words(book.header().count_label()) - 0.5, "%s: the number's label holds its words" % tag)
			assert_true(_near(track.size.x, 520.0) and _near(track.size.y, 36.0) and _near(track.end.x, header.position.x + 920.0) and _near(track.get_center().y, header.position.y + 54.0), "%s: the bar is 520 x 36, right at x + 920 (%s)" % [tag, track])
			assert_true(not count.intersects(track), "%s: the number and the bar do not touch" % tag)
			for index: int in range(11):
				var card: Rect2 = book.card_at(index + 1).get_global_rect()
				assert_true(_near(card.size.x, 296.0, 1.0) and _near(card.size.y, 296.0, 1.0), "%s: card %d is 296 x 296" % [tag, index + 1])
			by_size["%d/%d/%d" % [size.x, size.y, int(insets.x)]] = named
	# The eleventh card is reachable where the grid scrolls (1920 with insets).
	var short_book: OceanBookScreen = await _open_at(Vector2i(1080, 1920), INSETS[1])
	short_book.scroll().scroll_vertical = 100000
	await _settle()
	var area: Rect2 = short_book.scroll().get_global_rect()
	assert_true(_inside(area, short_book.card_at(11).get_global_rect(), 1.0), "the eleventh card scrolls fully into view")
	# P5-like: 1440 x 1920 equals 1080 x 1920 shifted by 180.
	for top: int in [0, 120]:
		var narrow: Dictionary = by_size["1080/1920/%d" % top]
		var wide: Dictionary = by_size["1440/1920/%d" % top]
		for key: String in narrow.keys():
			var a: Rect2 = narrow[key]
			var b: Rect2 = wide[key]
			assert_true(_near(b.position.x - a.position.x, 180.0) and _near(b.position.y, a.position.y) and _near(b.size.x, a.size.x) and _near(b.size.y, a.size.y), "T%d: %s at 1440 is the 1080 one + 180" % [top, key])
	return _stop()


func test_p19_p20_the_header_shows_n_of_11_with_a_fill_of_n_elevenths_and_gold_only_at_11() -> bool:
	for unlocked_count: int in [0, 3, 11]:
		var unlocked: Array[int] = []
		for size: int in range(1, unlocked_count + 1):
			unlocked.append(size)
		await _start(unlocked)
		var book: OceanBookScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
		var header: BookHeader = book.header()
		assert_eq(book.progress_text(), "%d / 11" % unlocked_count, "the number for %d" % unlocked_count)
		var fill: Rect2 = header.fill_clip().get_global_rect()
		var track: Rect2 = header.track().get_global_rect()
		if unlocked_count == 0:
			assert_true(not header.fill_clip().visible or fill.size.x < 0.5, "0 / 11: no fill")
		else:
			assert_true(header.fill_clip().visible and _near(fill.size.x, 520.0 * float(unlocked_count) / 11.0, 1.0) and _near(fill.position.x, track.position.x, 0.5), "%d / 11: the fill is %d / 11 of the track from its left (%.1f)" % [unlocked_count, unlocked_count, fill.size.x])
		var gold: bool = unlocked_count == 11
		assert_eq(header.is_gold(), gold, "%d / 11: gold only at 11" % unlocked_count)
		assert_true(header.plate().resource_path.ends_with("book_header_gold.png" if gold else "book_header.png"), "%d / 11: the plate is %s" % [unlocked_count, header.plate().resource_path.get_file()])
		assert_eq(header.crown().visible, gold, "%d / 11: the crown only at 11" % unlocked_count)
		if gold:
			var crown: Rect2 = header.crown().get_global_rect()
			var count: Rect2 = header.count_label().get_global_rect()
			assert_true(_near(crown.size.x, 40.0) and crown.end.x <= count.position.x and _inside(header.get_global_rect(), crown), "11 / 11: the 40 px crown before the number, in the header (%s, %s)" % [crown, count])
			assert_true(_near(fill.size.x, 520.0, 0.5), "11 / 11: the bar is full")
		var texts: Array[String] = []
		for node: Node in header.find_children("*", "Label", true, false):
			texts.append((node as Label).text)
		assert_eq(texts, ["%d / 11" % unlocked_count] as Array[String], "%d / 11: the number is the header's only text" % unlocked_count)
		_stop()
	return true


# --- P21: the cards ---------------------------------------------------------------------------

func test_p21_each_card_has_its_group_plate_chip_and_radius_and_a_locked_card_its_marks() -> bool:
	await _start([1, 2, 5, 8, 10, 11], [2, 8])
	var book: OceanBookScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	for number: int in range(1, 12):
		var card: BookCard = book.card_at(number)
		var group: int = BookEntries.group_of(number)
		var expected_group: int = 0 if number <= 4 else (1 if number <= 7 else (2 if number <= 9 else 3))
		assert_eq(group, expected_group, "size %d is in group %d (derived from the number)" % [number, expected_group])
		assert_eq(card.chip_text(), GROUP_WORDS[group], "card %d: the chip names its group, locked or not" % number)
		assert_true(card.chip().visible, "card %d: the chip shows" % number)
		var unlocked: bool = _economy.store.is_unlocked(number)
		var plate: String = card.plate().resource_path.get_file().get_basename()
		if unlocked:
			assert_eq(plate, GROUP_PLATES[group], "card %d: its group's plate" % number)
			assert_eq(card.chip().tint(), BookTokens.GROUP_COLOURS[group], "card %d: the chip is tinted in its group's colour" % number)
			assert_eq(card.name_text(), BookEntries.creature_name(number), "card %d: the name" % number)
			assert_true(not card.picture().is_silhouette() and not card.lock_visible(), "card %d: the art, no lock" % number)
			assert_eq(card.new_visible(), [2, 8].has(number), "card %d: the seal only while not yet opened" % number)
		else:
			assert_eq(plate, "book_card_locked", "card %d: the locked plate whatever the group" % number)
			assert_true(card.picture().is_silhouette() and card.lock_visible() and card.name_text() == "???", "card %d: silhouette, lock and ???" % number)
			assert_true(not card.new_visible(), "card %d: a locked card has no seal" % number)
		assert_eq(card.picture().radius_px, [80.0, 88.0, 92.0, 94.0][group], "card %d: the picture radius of its group (Director decision 1)" % number)
		_check_card_parts(card, "card %d" % number)
	return _stop()


## The chip, the name, the seal, the lock and the picture of a card: inside the card, the
## chip fully inside its rounded body and no deeper into the round window than the round
## 1 mock; the words inside their plates (real rectangles after the font sizes were set).
func _check_card_parts(card: BookCard, what: String) -> void:
	var box: Rect2 = card.get_global_rect()
	var origin: Vector2 = box.position
	var chip: Rect2 = card.chip().get_global_rect()
	var local: Rect2 = Rect2(chip.position - origin, chip.size)
	var body: Rect2 = BookTokens.CARD_BODY
	assert_true(_inside(body, local, 0.0), "%s: the chip lies inside the card's body (%s)" % [what, local])
	# The chip's round ends stay inside the body's rounded corner.
	var cap: float = local.size.y * 0.5
	var corner: Vector2 = body.position + Vector2.ONE * BookTokens.CARD_BODY_RADIUS
	var left_cap: Vector2 = local.position + Vector2.ONE * cap
	if left_cap.x < corner.x and left_cap.y < corner.y:
		assert_true(left_cap.distance_to(corner) + cap <= BookTokens.CARD_BODY_RADIUS + 0.5, "%s: the chip's left end is inside the card's corner (%.1f)" % [what, left_cap.distance_to(corner) + cap])
	# How deep the chip's pill reaches into the window disc (its outline 2 px included).
	var right_cap: Vector2 = Vector2(local.end.x - cap, local.position.y + cap)
	var depth: float = 0.0
	for step: int in range(0, 101):
		var along: Vector2 = left_cap.lerp(right_cap, float(step) / 100.0)
		depth = maxf(depth, BookTokens.WINDOW_RADIUS + 2.0 + cap - along.distance_to(BookTokens.WINDOW_CENTRE))
	assert_true(depth <= BookTokens.CHIP_RIM_DEPTH_MAX + 0.5, "%s: the chip reaches %.1f px into the window (round 1: %.0f)" % [what, depth, BookTokens.CHIP_RIM_DEPTH_MAX])
	var word: Label = card.chip().word_label()
	var word_rect: Rect2 = word.get_global_rect()
	assert_true(word_rect.position.x >= chip.position.x - 0.5 and word_rect.end.x <= chip.end.x + 0.5 and _near(word_rect.get_center().y, chip.position.y + chip.size.y * 22.0 / 48.0, 2.0), "%s: the chip's word lies on the chip (%s in %s)" % [what, word_rect, chip])
	# Board round 2: the titles' bold weight, a 4 px navy outline, and the word with its
	# outline at least 6 px from each end of the chip (real rectangle, real font).
	var chip_font: int = word.get_theme_font_size("font_size")
	assert_true((chip_font == 24 or chip_font == 22) and word.get_theme_color("font_color") == UiTokens.WHITE and word.get_theme_constant("outline_size") == 4 and word.get_theme_color("font_outline_color") == UiTokens.NAVY, "%s: the chip's word is white, 24 px (22 if it needs the room), 4 px navy outline" % what)
	if word.text != "Medium":
		assert_eq(chip_font, 24, "%s: only Medium needs the smaller size" % what)
	var title_font: Font = card.get_theme_font("font", &"TitleLabel")
	assert_true(title_font != card.get_theme_font("font", &"Label") and word.get_theme_font("font") == title_font, "%s: the chip's word uses the titles' bold font" % what)
	var ink: float = _words(word) + 2.0 * float(word.get_theme_constant("outline_size"))
	var ink_left: float = word_rect.get_center().x - ink * 0.5
	var ink_right: float = word_rect.get_center().x + ink * 0.5
	assert_true(ink_left >= chip.position.x + 6.0 - 0.5 and ink_right <= chip.end.x - 6.0 + 0.5, "%s: the chip's word and outline keep 6 px to each end (%.1f..%.1f in %.1f..%.1f)" % [what, ink_left, ink_right, chip.position.x, chip.end.x])
	var name_label: Label = card.name_label()
	var name_rect: Rect2 = name_label.get_global_rect()
	var row: Rect2 = Rect2(origin + BookTokens.PLATE_ROW.position, BookTokens.PLATE_ROW.size)
	assert_true(_inside(box, name_rect) and _near(name_rect.get_center().y, row.get_center().y, 1.0), "%s: the name is on the plate row (%s)" % [what, name_rect])
	assert_true(_words(name_label) <= row.size.x - 2.0 * BookTokens.NAME_PAD + 0.5, "%s: the name fits the plate (%.0f)" % [what, _words(name_label)])
	var name_font: int = name_label.get_theme_font_size("font_size")
	assert_true(name_font >= 30 and name_font <= 42, "%s: the name is 30 to 42 px (%d)" % [what, name_font])
	var picture: Rect2 = card.picture().get_global_rect()
	assert_true(_near(picture.get_center().x, origin.x + 148.0, 0.5) and _near(picture.get_center().y, origin.y + 118.0, 0.5), "%s: the picture is centred in the round window" % what)
	if card.new_visible():
		var seal: Rect2 = card.seal_rect()
		assert_true(_near(seal.size.x, 64.0) and _near(seal.end.x, box.end.x - 6.0) and _near(seal.position.y, box.position.y + 6.0), "%s: the seal is 64 px, 6 px in from the top right (%s)" % [what, seal])
	if card.lock_visible():
		assert_true(_inside(box, card.lock_rect()), "%s: the lock is inside the card" % what)


func test_the_size_group_is_derived_from_the_number_and_never_saved() -> bool:
	assert_eq(BookEntries.group_of(0), -1, "no group outside the book")
	assert_eq(BookEntries.group_of(12), -1, "no group outside the book")
	var names: Array[String] = []
	for number: int in range(1, 12):
		names.append(BookEntries.group_name(number))
	assert_eq(names, ["Small", "Small", "Small", "Small", "Medium", "Medium", "Medium", "Big", "Big", "Giant", "Giant"] as Array[String], "the groups of 5.1")
	await _start(_all())
	await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	_ui.book_screen.show_page(10)
	_ui.close_book()
	var saved: String = FileAccess.get_file_as_string(PROGRESS_PATH).to_lower()
	assert_true(not saved.is_empty(), "the progress was saved")
	# ("giant" is in the aquarium's giant clam, so the group words are looked up as values.)
	for word: String in ["group", "\"small\"", "\"medium\"", "\"big\"", "\"giant\""]:
		assert_true(not saved.contains(word), "the save holds no size group (%s)" % word)
	# The word for how scarce a creature is appears nowhere in the Book's code.
	var banned: String = "rar" + "ity"
	for folder: String in ["res://scripts/ui/ocean_book/", "res://scenes/ui/ocean_book/"]:
		for file_name: String in DirAccess.get_files_at(folder):
			if file_name.ends_with(".gd") or file_name.ends_with(".tscn"):
				assert_true(not FileAccess.get_file_as_string(folder + file_name).to_lower().contains(banned), "%s has no %s" % [file_name, banned])
	return _stop()


# --- P22: the page ----------------------------------------------------------------------------

func test_p22_the_page_rectangles_follow_the_boards_notes_at_the_eight_sizes() -> bool:
	await _start([4])
	var by_size: Dictionary = {}
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var book: OceanBookScreen = await _open_at(size, insets)
			book.show_page(4)
			await _settle()
			var tag: String = _tag(size, insets)
			var cx: float = float(size.x) * 0.5
			var s_top: float = insets.x + 24.0
			var s_bot: float = float(size.y) - insets.y - 56.0
			var ribbon: Rect2 = _rect(book.page_ribbon())
			var panel: Rect2 = _rect(book.swipe_area())
			var stage: Rect2 = _rect(book.stage())
			var chip: Rect2 = _rect(book.size_chip())
			var note: Rect2 = _rect(book.note())
			var tiles: Array[Rect2] = []
			for tile: Panel in book.tiles():
				tiles.append(_rect(tile))
			var prev: Rect2 = _rect(book.prev_button())
			var back: Rect2 = _rect(book.page_back_button())
			var next: Rect2 = _rect(book.next_button())
			assert_true(_near(ribbon.get_center().x, cx) and ribbon.position.y >= s_top - 2.0 and ribbon.size.y <= 132.0, "%s: the ribbon is centred at S_top (%s)" % [tag, ribbon])
			assert_true(_near(panel.size.x, 1000.0) and _near(panel.get_center().x, cx), "%s: the panel is 1000 wide, centred (%s)" % [tag, panel])
			# The stage: up to 880 x 780, its art's aspect (never stretched), centred.
			assert_true(stage.size.x <= 880.5 and stage.size.y <= 780.5 and _near(stage.size.x / stage.size.y, 760.0 / 700.0, 0.01) and _near(stage.get_center().x, cx), "%s: the stage keeps its art's aspect within 880 x 780 (%s)" % [tag, stage])
			assert_true(_near(chip.size.x, 320.0) and _near(chip.size.y, 56.0) and _near(chip.get_center().x, cx), "%s: the size chip is 320 x 56, centred" % tag)
			assert_true(_near(note.size.x, 952.0) and _near(note.size.y, 180.0) and _near(note.get_center().x, cx), "%s: the note is 952 x 180, centred" % tag)
			var gap_chip: float = chip.position.y - stage.end.y
			var gap_note: float = note.position.y - chip.end.y
			var gap_tiles: float = tiles[0].position.y - note.end.y
			for gap: float in [gap_chip, gap_note, gap_tiles]:
				assert_true(gap >= 16.0 - 0.5 and gap <= 36.5, "%s: the gaps are 16 to 36 (%.1f)" % [tag, gap])
			for index: int in range(3):
				assert_true(_near(tiles[index].size.x, 296.0) and tiles[index].size.y >= 149.5 and tiles[index].size.y <= 190.5 and _near(tiles[index].position.y, tiles[0].position.y), "%s: tile %d is 296 x 150..190 on one row (%s)" % [tag, index, tiles[index]])
				assert_true(_near(tiles[index].position.x, cx - 476.0 + 328.0 * float(index)), "%s: tile %d at cx - 476 + %d" % [tag, index, 328 * index])
			for part: Rect2 in [stage, chip, note, tiles[0], tiles[1], tiles[2]]:
				assert_true(_inside(panel, part), "%s: %s is inside the panel" % [tag, part])
			# The nav row.
			assert_true(_near(prev.position.x, cx - 476.0) and _near(prev.position.y, s_bot - 136.0) and _near(prev.size.x, 136.0) and _near(prev.size.y, 136.0), "%s: Prev 136 x 136 at the left of the nav row (%s)" % [tag, prev])
			# 136 + 24 + 608 + 24 + 136 is 928, not the row's 952: Back keeps 608 and is
			# centred, the arrows at the row's ends (gaps 36, as in the mock).
			assert_true(_near(back.get_center().x, cx) and _near(back.size.x, 608.0) and _near(back.size.y, 136.0) and _near(next.end.x, cx + 476.0) and _near(back.position.x - prev.end.x, next.position.x - back.end.x), "%s: Back 608 centred between the arrows (%s)" % [tag, back])
			var named: Dictionary = {"ribbon": ribbon, "panel": panel, "prev": prev, "back": back, "next": next}
			var keys: Array = named.keys()
			for a: int in range(keys.size()):
				for b: int in range(a + 1, keys.size()):
					assert_true(not (named[keys[a]] as Rect2).intersects(named[keys[b]] as Rect2), "%s: %s and %s do not overlap" % [tag, keys[a], keys[b]])
			var above: float = stage.position.y - panel.position.y
			var below: float = panel.end.y - tiles[0].end.y
			if size.y == 1920:
				# Use the height: the panel fills the room, the rest is split above and below.
				assert_true(_near(panel.position.y, s_top + 146.0) and _near(panel.end.y, s_bot - 160.0), "%s: the panel is S_top + 146 to S_bot - 160 (%s)" % [tag, panel])
				assert_true(_near(above, below, 2.0) and above >= 24.0 - 0.5, "%s: the room is split above and below (%.1f, %.1f)" % [tag, above, below])
				if insets.y == 0.0:
					assert_true(_near(stage.size.y, 780.0, 0.5) and _near(tiles[0].size.y, 190.0, 0.5) and _near(gap_chip, 36.0, 0.5), "%s: the largest stage, tiles and gaps (%s, %.0f)" % [tag, stage.size, tiles[0].size.y])
			else:
				# Tall screens: the panel ends 40 px under the tiles and the block is centred
				# between the ribbon and the nav row.
				assert_true(_near(below, 40.0) and _near(above, 40.0), "%s: 40 px of margin above the stage and under the tiles (%.1f, %.1f)" % [tag, above, below])
				var over: float = panel.position.y - ribbon.end.y
				var under: float = prev.position.y - panel.end.y
				assert_true(_near(over, under, 2.0), "%s: the panel is centred between the ribbon and the nav row (%.1f, %.1f)" % [tag, over, under])
				assert_true(_near(stage.size.y, 780.0, 0.5), "%s: the largest stage" % tag)
			by_size["%d/%d/%d" % [size.x, size.y, int(insets.x)]] = named
	for top: int in [0, 120]:
		var narrow: Dictionary = by_size["1080/1920/%d" % top]
		var wide: Dictionary = by_size["1440/1920/%d" % top]
		for key: String in narrow.keys():
			var a: Rect2 = narrow[key]
			var b: Rect2 = wide[key]
			assert_true(_near(b.position.x - a.position.x, 180.0) and _near(b.position.y, a.position.y) and _near(b.size.x, a.size.x), "T%d: %s at 1440 is the 1080 one + 180" % [top, key])
	return _stop()


## Board: the creature fills at most 70 % of the stage's height, so the stage is seen; its
## bubble is hidden on the page and its body centred on the stage.
func test_the_creature_fills_at_most_70_percent_of_the_stage_without_its_bubble() -> bool:
	await _start([1, 2, 3, 4, 5, 6, 9, 11])
	for size: Vector2i in [Vector2i(1080, 1920), Vector2i(1080, 2640)]:
		for insets: Vector2 in INSETS:
			var book: OceanBookScreen = await _open_at(size, insets)
			var tag: String = _tag(size, insets)
			for number: int in range(1, 12):
				book.show_page(number)
				await tree().process_frame
				var stage: Rect2 = book.stage().get_global_rect()
				var picture: BookPicture = book.page_picture()
				var base: Sprite2D = picture.base_sprite()
				assert_true(base != null and base.texture != null and base.visible, "%s: page %d draws its base" % [tag, number])
				for layer_name: String in ["BubbleBack", "BubbleFront"]:
					var bubble: Node2D = picture.layers().get_node_or_null(layer_name) as Node2D
					assert_true(bubble == null or not bubble.visible, "%s: page %d hides %s" % [tag, number, layer_name])
				var body: Rect2 = MenuOceanLife.opaque_rect(base.texture)
				var scale: float = base.get_global_transform().get_scale().x
				var centre: Vector2 = base.get_global_transform() * (body.get_center() - base.texture.get_size() * 0.5)
				var drawn: Vector2 = body.size * scale
				assert_true(drawn.y <= stage.size.y * 0.70 + 0.5, "%s: page %d's body is at most 70 %% of the stage's height (%.0f of %.0f)" % [tag, number, drawn.y, stage.size.y])
				assert_true(drawn.x <= stage.size.x * 0.90 + 0.5, "%s: page %d's body is at most 90 %% of the stage's width" % [tag, number])
				assert_true(centre.distance_to(stage.get_center()) <= 1.5, "%s: page %d's body is centred on the stage (%s vs %s)" % [tag, number, centre, stage.get_center()])
				assert_true(book.creature_radius() <= 312.0 + 0.01, "%s: page %d's radius is at most 312" % [tag, number])
				assert_eq(picture.is_silhouette(), not _economy.store.is_unlocked(number), "%s: page %d is a silhouette only while locked" % [tag, number])
				var stage_name: String = book.stage_art().texture.resource_path.get_file().get_basename()
				assert_eq(stage_name, ["book_stage_small", "book_stage_medium", "book_stage_big", "book_stage_giant"][BookEntries.group_of(number)], "%s: page %d shows its group's stage" % [tag, number])
	return _stop()


func test_p22_the_page_texts_tiles_and_labels_at_every_size() -> bool:
	await _start([2, 3, 6, 10, 11])
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var book: OceanBookScreen = await _open_at(size, insets)
			var tag: String = _tag(size, insets)
			for number: int in range(1, 12):
				book.show_page(number)
				await tree().process_frame
				var unlocked: bool = _economy.store.is_unlocked(number)
				var what: String = "%s page %d" % [tag, number]
				_check_ribbon(book.page_ribbon(), BookEntries.shown_name(number, unlocked), what)
				assert_eq(book.size_text(), "Size %d of 11" % number, "%s: the size chip" % what)
				var chip: Rect2 = book.size_chip().get_global_rect()
				var chip_word: Rect2 = book.size_chip().word_label().get_global_rect()
				assert_true(chip_word.position.x >= chip.position.x and chip_word.end.x <= chip.end.x and _near(chip_word.get_center().x, chip.get_center().x, 1.0), "%s: the size words lie on the chip" % what)
				assert_eq(book.size_chip().word_label().get_theme_font_size("font_size"), 38, "%s: the size chip's words are 38 px (SOU-269; 36 in Fredoka)" % what)
				var fact: Label = book.fact_label()
				var note: Rect2 = book.note().get_global_rect()
				var text_area: Rect2 = Rect2(note.position + BookTokens.NOTE_TEXT.position, BookTokens.NOTE_TEXT.size)
				assert_true(fact.get_line_count() <= 2 and fact.get_theme_font_size("font_size") >= 34, "%s: the text fits two lines at 34 px or more (%d lines, %d px)" % [what, fact.get_line_count(), fact.get_theme_font_size("font_size")])
				var fact_rect: Rect2 = fact.get_global_rect()
				assert_true(_near(fact_rect.position.x, text_area.position.x, 0.5) and _near(fact_rect.size.x, text_area.size.x, 0.5) and _near(fact_rect.get_center().y, text_area.get_center().y, 1.0), "%s: the text is in the note's text area (%s)" % [what, fact_rect])
				var drawn_lines: float = float(fact.get_line_count()) * fact.get_theme_font("font").get_height(fact.get_theme_font_size("font_size"))
				assert_true(drawn_lines <= text_area.size.y + 2.0, "%s: the lines fit the note's height (%.0f)" % [what, drawn_lines])
				if unlocked:
					assert_eq(book.fact_text(), BookEntries.fact(number), "%s: the fact's exact text" % what)
					assert_eq(book.date_text(), "5 Dec 2026", "%s: the date" % what)
					assert_eq(book.count_text(), "%d times" % (10 * number + 3), "%s: the count" % what)
				else:
					assert_eq(book.fact_text(), BookEntries.hint(number, number > 1 and _economy.store.is_unlocked(number - 1)), "%s: the hint's exact text" % what)
					assert_eq(fact.get_line_count(), 1, "%s: a locked page shows one hint line (Board)" % what)
					assert_true(book.date_text() == "---" and book.count_text() == "---", "%s: --- on both data tiles" % what)
				assert_eq(book.reward_text(), "+%d" % _economy.book_reward(number), "%s: the reward" % what)
				assert_eq(book.reward_check_visible(), unlocked, "%s: the check only when unlocked" % what)
				assert_true(_near(book.tile_value(2).modulate.a, 1.0 if unlocked else 0.85, 0.001), "%s: the locked reward at 0.85" % what)
				for index: int in range(3):
					var tile: Rect2 = book.tiles()[index].get_global_rect()
					var caption: Label = book.tile_caption(index)
					assert_eq(caption.text, ["First reached", "Made", "Reward"][index], "%s: tile %d's caption" % [what, index])
					var caption_rect: Rect2 = caption.get_global_rect()
					var value_rect: Rect2 = book.tile_value(index).get_global_rect()
					assert_true(_inside(tile, caption_rect) and _inside(tile, value_rect), "%s: tile %d's caption and value are inside it (%s, %s in %s)" % [what, index, caption_rect, value_rect, tile])
					assert_true(caption_rect.end.y <= value_rect.position.y + 1.0, "%s: tile %d's caption above its value" % [what, index])
					assert_true(caption_rect.size.x >= _words(caption) - 0.5 and _near(caption_rect.get_center().x, tile.get_center().x, 1.0) and _near(value_rect.get_center().x, tile.get_center().x, 1.0), "%s: tile %d's rows are centred" % [what, index])
				var coin: Rect2 = book.reward_coin().get_global_rect()
				assert_true(_near(coin.size.x, 40.0), "%s: the reward coin is 40 px" % what)
				if unlocked:
					var check: Rect2 = book.reward_check().get_global_rect()
					assert_true(_near(check.size.x, 36.0) and check.end.x <= coin.position.x, "%s: the 36 px check before the coin" % what)
	return _stop()


# --- P24 to P27: motion -------------------------------------------------------------------------

func _particles(book: OceanBookScreen) -> int:
	var count: int = 0
	for node: Node in book.find_children("*", "TextureRect", true, false):
		if node.has_meta("particle") and not node.is_queued_for_deletion():
			count += 1
	return count


func test_p24_an_unseen_page_sparkles_once_and_never_more_than_16_particles() -> bool:
	await _start([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], [3, 4])
	var book: OceanBookScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	book.set_reduce_motion(false)
	book.show_page(3)
	assert_eq(book.page_sparkles().size(), 12, "the first opening of page 3 spawns 12 sparkles")
	assert_eq(_particles(book), 12, "12 particle nodes in the book")
	var most: int = 0
	var gone_at: float = -1.0
	var elapsed: float = 0.0
	for _frame: int in range(200):
		await tree().process_frame
		elapsed += _delta()
		most = maxi(most, _particles(book))
		if gone_at < 0.0 and _particles(book) == 0:
			gone_at = elapsed
			break
	assert_true(gone_at > 0.0 and gone_at <= 0.8 + 0.05, "the sparkles are gone within 0.8 s (%.2f s)" % gone_at)
	assert_true(most <= 16, "at most 16 particles at a time (%d)" % most)
	book.show_list()
	book.show_page(3)
	assert_eq(book.page_sparkles().size(), 0, "opening page 3 again spawns none")
	# A page change during the sparkle kills it.
	book.show_page(4)
	assert_eq(book.page_sparkles().size(), 12, "page 4 sparkles")
	book.go_page(1)
	await tree().process_frame
	assert_eq(_particles(book), 0, "an arrow during the sparkle kills it (page 5 was seen)")
	assert_true(book.sparkle_tween() == null, "and its tween")
	return _stop()


## The last frame's game time (scaled like the tweens).
func _delta() -> float:
	return tree().root.get_process_delta_time()


func test_p25_the_gold_shine_plays_once_per_opening_at_11_and_never_below() -> bool:
	await _start(_all())
	var book: OceanBookScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	_ui.close_book()
	_ui.open_book()
	book.set_reduce_motion(false)
	var header: BookHeader = book.header()
	assert_true(header.is_shining(), "the list at 11 / 11 shines on opening")
	assert_eq(header.sparkles().size(), 8, "8 sparkles")
	for index: int in range(8):
		var sparkle: TextureRect = header.sparkles()[index]
		var centre: Vector2 = sparkle.position + sparkle.size * 0.5
		assert_true(_near(centre.x, 60.0 + 120.0 * float(index), 0.5) and _near(centre.y, [30.0, 90.0][index % 2], 0.5), "sparkle %d at its fixed point (%s)" % [index, centre])
	assert_true(header.band().visible and header.shine_mask().clip_children == CanvasItem.CLIP_CHILDREN_ONLY, "the band sweeps, masked by the header")
	var most: int = 0
	var elapsed: float = 0.0
	while elapsed < 1.6:
		await tree().process_frame
		elapsed += _delta()
		most = maxi(most, _particles(book))
	assert_true(most <= 16, "at most 16 particles (%d)" % most)
	assert_true(not header.is_shining() and header.sparkles().is_empty() and not header.band().visible, "everything is gone after 1.5 s")
	assert_true(header.is_gold(), "the header stays gold")
	book.show_page(2)
	book.show_list()
	await tree().process_frame
	assert_true(not header.is_shining(), "returning from a page does not replay it")
	book.set_reduce_motion(false)
	assert_true(not header.is_shining(), "nor does a later Reduce Motion change")
	_stop()
	await _start([1, 2, 3])
	book = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	_ui.close_book()
	_ui.open_book()
	book.set_reduce_motion(false)
	assert_true(not book.header().is_shining() and book.header().sparkles().is_empty(), "below 11 it never plays")
	return _stop()


## Board round 2: the shine is a slanted band with soft edges (transparent, white 0.35,
## transparent), masked by the gold pill's alpha. The mask is a clip-only parent that
## draws the gold plate in the header's box, so what shows of the band at a point is the
## band's alpha there times the plate's alpha there. At the start, mid-sweep and end,
## nothing shows outside the pill's opaque area: not at the four corners, not above or
## below the header; and the band does show inside the pill at mid-sweep.
func test_p25_the_gold_shine_is_a_soft_slanted_band_masked_by_the_pill() -> bool:
	await _start(_all())
	var book: OceanBookScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	_ui.close_book()
	_ui.open_book()
	book.set_reduce_motion(false)
	var header: BookHeader = book.header()
	assert_true(header.is_shining(), "the list at 11 / 11 shines")
	var mask: Panel = header.shine_mask()
	var band: TextureRect = header.band()
	assert_true(mask.clip_children == CanvasItem.CLIP_CHILDREN_ONLY and band.get_parent() == mask, "the band is drawn only through the mask (clip children only)")
	var style: StyleBoxTexture = mask.get_theme_stylebox("panel") as StyleBoxTexture
	assert_true(style != null and style.texture == BookHeader.PLATE_GOLD, "the mask is the gold plate")
	assert_true(style.texture_margin_left == BookTokens.HEADER_MARGINS.x and style.texture_margin_top == BookTokens.HEADER_MARGINS.y and style.texture_margin_right == BookTokens.HEADER_MARGINS.z and style.texture_margin_bottom == BookTokens.HEADER_MARGINS.w, "the mask uses the plate's nine-patch margins")
	assert_true(mask.position == Vector2.ZERO and mask.size == header.size and mask.scale == Vector2.ONE, "the mask covers exactly the header's box")
	assert_true(not is_zero_approx(fmod(band.rotation_degrees, 90.0)), "the band is slanted (%.0f deg)" % band.rotation_degrees)
	# Soft edges: transparent at both ends of the band's width, 0.35 in the middle.
	var gradient: Gradient = (band.texture as GradientTexture2D).gradient
	assert_true(is_zero_approx(gradient.sample(0.0).a) and is_zero_approx(gradient.sample(1.0).a) and _near(gradient.sample(0.5).a, 0.35, 0.001), "the band fades in and out (transparent, white 0.35, transparent)")
	assert_true(gradient.sample(0.5).r == 1.0 and gradient.sample(0.5).g == 1.0 and gradient.sample(0.5).b == 1.0, "the band is white")
	var plate: Image = BookHeader.PLATE_GOLD.get_image()
	if plate.is_compressed():
		plate.decompress()
	var box: Vector2 = header.size
	var corners: Array[Vector2] = [Vector2(1.0, 1.0), Vector2(box.x - 1.0, 1.0), Vector2(1.0, box.y - 1.0), Vector2(box.x - 1.0, box.y - 1.0)]
	for corner: Vector2 in corners:
		assert_true(is_zero_approx(_plate_alpha(plate, corner, box)), "the pill is transparent at the header's corner %s" % corner)
	# Where the band itself reaches past the pill (above, below, the rounded ends): the
	# mask has real work to do there; without it the old hard band showed.
	var unmasked: float = 0.0
	for share: float in [0.0, 0.13, 0.5, 0.83, 1.0]:
		band.position.x = lerpf(BookHeader.band_start_x(), BookHeader.band_end_x(), share)
		var outside: int = 0
		var inside_shown: float = 0.0
		var y: float = -40.0
		while y <= box.y + 40.0:
			var x: float = -40.0
			while x <= box.x + 40.0:
				var point: Vector2 = Vector2(x, y)
				var own: float = _band_alpha(band, point)
				var pill: float = _plate_alpha(plate, point, box)
				# Outside the pill: the plate's alpha is 0 there (its soft rim counts as
				# the pill and lets the band fade with it).
				if is_zero_approx(pill):
					unmasked = maxf(unmasked, own)
					if own * pill > 0.0:
						outside += 1
				inside_shown = maxf(inside_shown, own * pill)
				x += 4.0
			y += 4.0
		assert_eq(outside, 0, "sweep %.0f %%: nothing of the band shows outside the pill's opaque area" % (share * 100.0))
		for corner: Vector2 in corners:
			assert_true(is_zero_approx(_band_alpha(band, corner) * _plate_alpha(plate, corner, box)), "sweep %.0f %%: nothing shows at the corner %s" % [share * 100.0, corner])
		if share == 0.5:
			assert_true(inside_shown > 0.3, "mid-sweep: the band shows inside the pill (%.2f)" % inside_shown)
		if share == 0.0 or share == 1.0:
			assert_true(is_zero_approx(inside_shown), "sweep %.0f %%: the band is wholly off the pill" % (share * 100.0))
	assert_true(unmasked > 0.1, "the band itself reaches past the pill, so the mask is what hides it (%.2f)" % unmasked)
	header.stop_shine()
	return _stop()


## The band's own alpha at header point `point` (0 outside its rectangle): the point in
## the band's local frame, the gradient across its width.
func _band_alpha(band: TextureRect, point: Vector2) -> float:
	var local: Vector2 = band.get_transform().affine_inverse() * point
	if local.x < 0.0 or local.y < 0.0 or local.x > band.size.x or local.y > band.size.y:
		return 0.0
	return (band.texture as GradientTexture2D).gradient.sample(local.x / band.size.x).a


## The gold plate's alpha at header point `point` as the nine-patch draws it in `box`
## (0 outside the box).
func _plate_alpha(plate: Image, point: Vector2, box: Vector2) -> float:
	if point.x < 0.0 or point.y < 0.0 or point.x >= box.x or point.y >= box.y:
		return 0.0
	var margins: Vector4 = BookTokens.HEADER_MARGINS
	var tx: float = _nine_axis(point.x, box.x, float(plate.get_width()), margins.x, margins.z)
	var ty: float = _nine_axis(point.y, box.y, float(plate.get_height()), margins.y, margins.w)
	return plate.get_pixel(clampi(int(tx), 0, plate.get_width() - 1), clampi(int(ty), 0, plate.get_height() - 1)).a


func _nine_axis(at: float, length: float, file: float, start: float, end: float) -> float:
	if at < start:
		return at
	if at >= length - end:
		return file - (length - at)
	return start + (at - start) / (length - start - end) * (file - start - end)


func test_p26_a_page_change_slides_40_px_in_0_16_s_and_a_card_press_scales_to_0_95() -> bool:
	await _start([1, 2, 3, 4, 5])
	var book: OceanBookScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	book.set_reduce_motion(false)
	book.show_page(2)
	await tree().process_frame
	var resting: Rect2 = book.stage().get_global_rect()
	book.go_page(1)
	assert_true(_near(book.page_content().position.x, 40.0, 0.01) and book.page_content().modulate.a < 0.01, "next: the content starts 40 px to the right, transparent")
	assert_true(_near(book.stage().get_global_rect().position.x - resting.position.x, 40.0, 0.5), "the stage moved with it")
	await tree().create_timer(0.2).timeout
	assert_true(_near(book.page_content().position.x, 0.0, 0.01) and _near(book.page_content().modulate.a, 1.0, 0.01), "it ends within 0.16 s")
	assert_true(book.slide_tween() == null or not book.slide_tween().is_valid(), "the slide is over")
	book.go_page(-1)
	assert_true(_near(book.page_content().position.x, -40.0, 0.01), "previous: from the left")
	book.go_page(1)
	assert_true(_near(book.page_content().position.x, 40.0, 0.01), "a change during a change restarts it")
	book.set_reduce_motion(true)
	book.go_page(1)
	assert_true(_near(book.page_content().position.x, 0.0, 0.01) and book.page_content().modulate.a > 0.99, "Reduce Motion: a cut")
	book.set_reduce_motion(false)
	book.show_list()
	await tree().process_frame
	var card: BookCard = book.card_at(1)
	card.button_down.emit()
	# Frames, not a timer: the suite runs at 8x, and a 0.1 s timer can fire in the same
	# frame before that frame's tweens are applied.
	var pressed_for: float = 0.0
	while pressed_for < 0.06:
		await tree().process_frame
		pressed_for += _delta()
	await tree().process_frame
	assert_true(_near(card.scale.x, 0.95, 0.005), "a card press scales to 0.95 within 0.06 s (%.3f)" % card.scale.x)
	card.button_up.emit()
	await tree().create_timer(0.1).timeout
	return _stop()


func test_p27_after_close_nothing_moves_and_reduce_motion_stops_every_effect() -> bool:
	await _start(_all(), [5])
	var book: OceanBookScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	_ui.close_book()
	_ui.open_book()
	book.set_reduce_motion(false)
	await tree().process_frame
	var shine: Tween = book.header().shine_tween()
	var rays: Array[Tween] = book.backdrop().looping_tweens()
	assert_true(shine != null and shine.is_valid(), "the shine runs")
	assert_true(not rays.is_empty() and book.backdrop().is_moving(), "the rays drift while the book is open")
	_ui.close_book()
	await tree().process_frame
	assert_true(not shine.is_valid(), "after close the shine is killed")
	for tween: Tween in rays:
		assert_true(not tween.is_valid(), "after close the rays are killed")
	assert_true(not book.backdrop().is_moving(), "the backdrop does not move while hidden")
	assert_eq(_particles(book), 0, "no particle is left")
	_ui.open_book()
	book.set_reduce_motion(false)
	book.show_page(5)
	var sparkle: Tween = book.sparkle_tween()
	book.go_page(1)
	var slide: Tween = book.slide_tween()
	assert_true(slide != null and slide.is_valid(), "the slide runs")
	_ui.close_book()
	await tree().process_frame
	assert_true(not slide.is_valid() and (sparkle == null or not sparkle.is_valid()), "after close the slide and the sparkles are killed")
	_ui.open_book()
	book.set_reduce_motion(false)
	await tree().process_frame
	assert_true(book.backdrop().is_moving(), "after open the rays drift again")
	# Reduce Motion: no sparkle, no shine, no slide; the rays stand still.
	_ui.close_book()
	_economy.store.book_seen[7] = false
	_ui.open_book()
	book.set_reduce_motion(true)
	assert_true(not book.header().is_shining() and not book.backdrop().is_moving(), "Reduce Motion: no shine, still rays")
	book.show_page(8)
	assert_eq(book.page_sparkles().size(), 0, "Reduce Motion: no sparkle on a first opening")
	assert_true(_economy.store.is_seen(8), "the page is still marked seen")
	book.go_page(1)
	assert_true(book.slide_tween() == null, "Reduce Motion: no slide")
	return _stop()


# --- Navigation is unchanged (P23) --------------------------------------------------------------

func test_p23_arrows_swipe_and_back_work_on_the_new_page() -> bool:
	await _start([1, 2])
	var book: OceanBookScreen = await _open_at(Vector2i(1080, 2400), INSETS[1])
	book.card_at(1).pressed.emit()
	assert_true(book.is_page_shown() and book.prev_button().disabled and not book.next_button().disabled, "page 1: Prev dimmed")
	assert_true(book.prev_button().art().modulate.a < 0.5 and book.prev_button().art().flip_h, "the dimmed Prev is the mirrored arrow")
	book.next_button().pressed.emit()
	assert_eq(book.page_size(), 2, "Next goes to page 2")
	book.show_page(11)
	assert_true(book.next_button().disabled and book.next_button().art().modulate.a < 0.5, "page 11: Next dimmed")
	assert_true(book.swipe_area().mouse_filter == Control.MOUSE_FILTER_STOP, "the panel takes swipes")
	for node: Node in book.page_content().find_children("*", "Control", true, false):
		assert_true((node as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s lets the swipe through" % node.name)
	book.page_back_button().pressed.emit()
	assert_true(book.is_list_shown(), "Back returns to the list")
	return _stop()


# --- The render tool ----------------------------------------------------------------------------

## The tool's Book cases build and check every state headless (no picture is read).
func test_the_render_tool_builds_every_book_case() -> bool:
	var tool_script: GDScript = load("res://tools/render_phase2.gd") as GDScript
	assert_true(tool_script != null, "the tool loads")
	var renderer: Variant = tool_script.Renderer.new()
	renderer.capture = false
	renderer.aquarium = false
	var sizes: Array[Vector2i] = [Vector2i(1080, 1920)]
	renderer.sizes = sizes
	await renderer.render_all(tree().root)
	assert_eq(renderer.failures, 0, "no case failed")
	var written: Array[String] = renderer.written
	assert_eq(written.size(), 18, "9 cases at 1080 x 1920, with and without insets")
	for path: String in written:
		assert_true(path.begins_with("res://art_src/review/SOU-232/book_1080x1920_"), "%s is a Book render" % path)
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
