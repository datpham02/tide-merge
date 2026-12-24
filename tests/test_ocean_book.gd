extends TestCase
## M2-11 (SOU-147, m2-design.md 4, 8.4, 8.5, 9.1; AC-24, AC-30, AC-31): the Ocean Book
## list and page, the locked silhouette, the seen marking and the menu dot, page
## navigation (arrows, swipe), Back routing, the layout at the three sizes, and the
## HUD's `show_book_toast`. `UiRoot` runs on its own with a temporary progress file
## (never the player's `user://progress.cfg`).

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]

## Per-run test files (SOU-168): every checkout shares one `user://` folder.
var SETTINGS_PATH: String = unique_user_path("test_ocean_book_settings.cfg")
var PROGRESS_PATH: String = unique_user_path("test_ocean_book_progress.cfg")

const FACTS: Array[String] = [
	"Plankton are tiny drifters, and the ocean's food starts with them.",
	"Shrimp flick their tails to zip backwards.",
	"Crabs walk sideways, and they are very good at it.",
	"Clownfish hide in anemones that would sting other fish.",
	"A startled puffer gulps water and puffs up like a ball.",
	"A resting sea turtle can hold its breath for hours.",
	"An octopus has three hearts and eight clever arms.",
	"Each dolphin has its own whistle, a bit like a name.",
	"Sharks are older than trees, and most are shy of people.",
	"A whale's song can travel for many miles underwater.",
	"The blue whale is the biggest animal that has ever lived.",
]
const NAMES: Array[String] = [
	"Plankton", "Shrimp", "Crab", "Clownfish", "Puffer", "Turtle",
	"Octopus", "Dolphin", "Shark", "Whale", "Blue whale",
]

var _ui: UiRoot = null
var _economy: Economy = null
var _original_size: Vector2i = Vector2i.ZERO


## The menu entry, the book's pop (the arrow's global size includes its scale)
## and the toast's rise and fade are sampled over process frames or short
## timers (see TestCase.real_time_tests).
func real_time_tests() -> Array[String]:
	return [
		"test_the_menu_book_button_opens_a_list_of_eleven_locked_cards_on_a_new_install",
		"test_the_book_button_is_lost_during_the_menu_entry",
		"test_the_toast_rises_holds_fades_and_is_freed",
		"test_the_arrows_go_to_the_neighbour_locked_pages_included_and_stop_at_the_ends",
	]


func _remove_files() -> void:
	for path: String in [SETTINGS_PATH, PROGRESS_PATH, PROGRESS_PATH + ".bak", PROGRESS_PATH + ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## A UiRoot with a fresh progress file. `unlocked` maps size to its ISO date; every
## listed entry is unlocked and unseen with a count of 10 x size.
func _start(unlocked: Dictionary = {}) -> UiRoot:
	_remove_files()
	var balance: Balance = Balance.load_default()
	_economy = Economy.new(ProgressStore.load_from(balance, PROGRESS_PATH), balance)
	_economy.grant_start_inventory()
	for size: int in unlocked:
		_economy.store.book_dates[size - 1] = String(unlocked[size])
		_economy.store.book_counts[size - 1] = 10 * size + 3
		_economy.store.book_seen[size - 1] = false
	_economy.store.save()
	_ui = (load(UI_SCENE) as PackedScene).instantiate() as UiRoot
	_ui.setup(SettingsStore.load_from(SETTINGS_PATH), null, _economy)
	_original_size = tree().root.size
	tree().root.add_child(_ui)
	await tree().process_frame
	return _ui


func _stop() -> void:
	tree().root.size = _original_size
	if _ui != null:
		tree().root.remove_child(_ui)
		_ui.free()
		_ui = null
	_remove_files()


func _resize(size: Vector2i) -> void:
	tree().root.size = size
	await step_physics(24)
	await tree().process_frame
	await tree().process_frame


func _open_menu() -> void:
	_ui.show_menu(0, false)
	for _frame: int in range(60):
		if _ui.menu_accepts_input():
			break
		await step_physics(1)
	await tree().process_frame


## Opens the book from the menu's Book button and waits for the pop.
func _open_book() -> void:
	await _open_menu()
	_ui.menu_screen.book_button().pressed.emit()
	await step_physics(24)
	await tree().process_frame


func _finish() -> void:
	await tree().process_frame
	_stop()


func _swipe(book: OceanBookScreen, from_x: float, to_x: float) -> void:
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(from_x, 600.0)
	book.swipe_area().gui_input.emit(press)
	var release: InputEventMouseButton = InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = Vector2(to_x, 600.0)
	book.swipe_area().gui_input.emit(release)


# --- The words (4.2, 4.5) ----------------------------------------------------------------------

func test_the_eleven_names_and_facts_are_the_design_text_and_fit_two_lines() -> bool:
	assert_eq(BookEntries.count(), 11, "eleven entries")
	for index: int in range(11):
		assert_eq(BookEntries.creature_name(index + 1), NAMES[index], "name of size %d" % (index + 1))
		assert_eq(BookEntries.fact(index + 1), FACTS[index], "fact of size %d is the exact text" % (index + 1))
		assert_true(FACTS[index].length() <= 70, "fact %d is at most 70 characters (%d)" % [index + 1, FACTS[index].length()])
	assert_eq(BookEntries.creature_name(0), "", "no entry 0")
	assert_eq(BookEntries.creature_name(12), "", "no entry 12: the book is the 11 creatures only (4.6)")
	assert_eq(BookEntries.size_text(7), "Size 7 of 11", "the size line")
	assert_eq(BookEntries.shown_name(7, false), "???", "a locked name")
	assert_eq(BookEntries.shown_name(7, true), "Octopus", "an unlocked name")
	return true


func test_the_hint_of_a_locked_page_names_the_previous_creature_only_when_it_is_unlocked() -> bool:
	assert_eq(BookEntries.hint(7, true), "Merge two Turtles.", "the previous creature, plural")
	assert_eq(BookEntries.hint(7, false), "Keep merging!", "else keep merging")
	assert_eq(BookEntries.hint(1, false), "Keep merging!", "plankton has no previous creature")
	assert_eq(BookEntries.hint(3, true), "Merge two Shrimp.", "Shrimp stays Shrimp")
	assert_eq(BookEntries.hint(11, true), "Merge two Whales.", "the blue whale needs two whales")
	return true


func test_the_date_and_the_count_text() -> bool:
	assert_eq(BookEntries.date_text("2026-12-05"), "5 Dec 2026", "the local date, 5 Dec 2026")
	assert_eq(BookEntries.date_text("2027-01-31"), "31 Jan 2027", "31 Jan 2027")
	assert_eq(BookEntries.date_text("garbage"), "", "an unreadable date shows nothing")
	assert_eq(BookEntries.date_text("2026-13-01"), "", "a month outside 1 to 12 shows nothing")
	assert_eq(BookEntries.first_reached_text("2026-12-05"), "First reached: 5 Dec 2026", "the page line")
	assert_eq(BookEntries.made_text(23), "Made 23 times", "Made 23 times")
	assert_eq(BookEntries.made_text(1), "Made 1 time", "Made 1 time")
	assert_eq(BookEntries.made_text(1200), "Made 1 200 times", "the thin grouping")
	return true


# --- Opening, the list (4.1, 8.4, AC-24) -----------------------------------------------------------

func test_the_menu_book_button_opens_a_list_of_eleven_locked_cards_on_a_new_install() -> bool:
	await _start()
	await _open_menu()
	var book: OceanBookScreen = _ui.book_screen
	assert_true(not _ui.book_open(), "the book is closed on the menu")
	var presses: Array[int] = [0]
	_ui.menu_book_pressed.connect(func() -> void: presses[0] += 1)
	_ui.menu_screen.book_button().pressed.emit()
	await step_physics(24)
	assert_eq(presses[0], 1, "menu_book_pressed is still emitted once")
	assert_true(_ui.book_open() and book.is_list_shown(), "the Book button opens the list")
	assert_true(not _ui.menu_accepts_input(), "the menu ignores input under the book")
	assert_eq(book.progress_text(), "0 / 11", "a new install shows 0 / 11")
	assert_eq(book.cards().size(), 11, "eleven cards")
	for index: int in range(11):
		var card: BookCard = book.cards()[index]
		assert_eq(card.creature_size, index + 1, "card %d is size %d: chain order" % [index, index + 1])
		assert_true(not card.is_unlocked() and card.lock_visible(), "card %d is locked with a lock" % (index + 1))
		assert_eq(card.name_text(), "???", "card %d shows ???" % (index + 1))
		assert_true(card.picture().is_silhouette(), "card %d shows the flat silhouette" % (index + 1))
		assert_true(not card.new_visible(), "a locked card has no new seal")
	await _finish()
	return true


func test_unlocked_cards_show_the_creature_name_and_the_new_seal_until_opened() -> bool:
	await _start({1: "2026-12-05", 3: "2026-12-06", 11: "2026-12-07"})
	await _open_book()
	var book: OceanBookScreen = _ui.book_screen
	assert_eq(book.progress_text(), "3 / 11", "three unlocked")
	var unlocked: Array[int] = [1, 3, 11]
	for number: int in range(1, 12):
		var card: BookCard = book.card_at(number)
		if unlocked.has(number):
			assert_true(card.is_unlocked() and not card.lock_visible(), "card %d is unlocked, no lock" % number)
			assert_eq(card.name_text(), NAMES[number - 1], "card %d shows its name" % number)
			assert_true(not card.picture().is_silhouette() and card.picture().eyes_shown(), "card %d shows the full art with eyes" % number)
			assert_true(card.new_visible(), "card %d has the new seal: not yet opened" % number)
		else:
			assert_true(not card.is_unlocked() and card.lock_visible(), "card %d is locked" % number)
			assert_eq(card.name_text(), "???", "card %d shows ???" % number)
	await _finish()
	return true


func test_a_locked_card_is_a_flat_navy_silhouette_in_its_bubble_with_no_eyes() -> bool:
	await _start({2: "2026-12-05"})
	await _open_book()
	var locked: BookPicture = _ui.book_screen.card_at(5).picture()
	var open: BookPicture = _ui.book_screen.card_at(2).picture()
	assert_true(locked.is_silhouette(), "locked: a silhouette")
	assert_eq(locked.silhouette_colour(), UiTokens.NAVY, "tinted with the navy of the outline #2B2D42")
	assert_true(locked.base_sprite().material is ShaderMaterial, "a shader sets the colour and keeps the alpha, not a modulate")
	assert_true(locked.base_sprite().modulate == Color.WHITE, "no modulate is used")
	assert_true(not locked.eyes_shown(), "no eyes on a locked picture")
	assert_true(locked.layers().get_node_or_null("BubbleBack") != null and locked.layers().get_node_or_null("BubbleFront") != null, "it keeps its normal bubble")
	assert_true(not open.is_silhouette() and open.base_sprite().material == null, "unlocked: the art as it is")
	assert_true(open.eyes_shown(), "unlocked: open eyes")
	await _finish()
	return true


func test_specials_have_no_page_and_the_book_has_exactly_eleven() -> bool:
	await _start()
	await _open_book()
	assert_eq(_ui.book_screen.cards().size(), 11, "11 cards (AC-31)")
	var texts: Array[String] = []
	for node: Node in _ui.book_screen.find_children("*", "Label", true, false):
		texts.append((node as Label).text.to_lower())
	for text: String in texts:
		for special: String in ["buoy", "pearl", "jellyfish"]:
			assert_true(not text.contains(special), "no %s in the book (%s)" % [special, text])
	_ui.book_screen.show_page(12)
	assert_true(_ui.book_screen.is_list_shown(), "there is no page 12")
	_ui.book_screen.show_page(0)
	assert_true(_ui.book_screen.is_list_shown(), "and no page 0")
	await _finish()
	return true


func test_the_list_layout_at_the_three_sizes() -> bool:
	await _start({1: "2026-12-05", 2: "2026-12-05", 3: "2026-12-05"})
	await _open_book()
	for size: Vector2i in SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(1080.0, float(size.y)))
		var book: OceanBookScreen = _ui.book_screen
		var cards: Array[BookCard] = book.cards()
		for index: int in range(11):
			var rect: Rect2 = cards[index].get_global_rect()
			assert_true(absf(rect.size.x - 296.0) <= 2.0 and absf(rect.size.y - 296.0) <= 2.0, "%s: card %d is 296 x 296 (%s)" % [tag, index + 1, rect.size])
			assert_true(screen.encloses(rect), "%s: card %d is on screen (%s)" % [tag, index + 1, rect])
			if index % 3 != 0:
				var left: Rect2 = cards[index - 1].get_global_rect()
				assert_true(absf((rect.position.x - left.end.x) - 32.0) <= 2.0, "%s: a 32 px gap between columns (card %d)" % [tag, index + 1])
				assert_true(absf(rect.position.y - left.position.y) <= 1.0, "%s: card %d shares its row" % [tag, index + 1])
			if index >= 3:
				var above: Rect2 = cards[index - 3].get_global_rect()
				assert_true(absf((rect.position.y - above.end.y) - 32.0) <= 2.0, "%s: a 32 px gap between rows (card %d)" % [tag, index + 1])
		assert_true(absf(cards[8].get_global_rect().end.x - cards[0].get_global_rect().position.x - 952.0) <= 4.0, "%s: three columns of 952 px" % tag)
		assert_eq(book.grid().columns, 3, "%s: three columns" % tag)
		assert_true(book.scroll().size.y >= book.grid().size.y - 1.0, "%s: the grid fits without scrolling" % tag)
		var back: Rect2 = book.list_back_button().get_global_rect()
		assert_true(back.size.y >= 136.0 - 0.5, "%s: Back is at least 136 px tall (%.0f)" % [tag, back.size.y])
		assert_true(back.position.y >= cards[10].get_global_rect().end.y, "%s: Back is under the grid" % tag)
		assert_true(back.get_center().y > screen.size.y * 0.5 and screen.size.y - back.end.y >= 32.0, "%s: Back is at the bottom, clear of the edge" % tag)
		var banner: Rect2 = (book.list_panel().get_node("Banner") as Control).get_global_rect()
		assert_true(banner.position.y >= 0.0 and screen.encloses(banner), "%s: the title banner is on screen (top %.0f)" % [tag, banner.position.y])
		assert_true(banner.end.y <= cards[0].get_global_rect().position.y + 120.0, "%s: the header and cards sit under the banner" % tag)
		for index: int in range(3):
			var card: BookCard = cards[index]
			assert_true(card.get_global_rect().encloses(card.seal_rect().intersection(card.get_global_rect())), "%s: the seal stays on its card" % tag)
			assert_true(card.new_visible() and card.seal_rect().size.x >= 56.0, "%s: the seal is large enough to read (%.0f px)" % [tag, card.seal_rect().size.x])
		var locked: BookCard = cards[5]
		assert_true(locked.get_global_rect().encloses(locked.lock_rect()), "%s: the lock plate is inside its card" % tag)
	await _finish()
	return true


func test_the_list_scrolls_on_a_short_screen_and_every_card_stays_reachable() -> bool:
	await _start()
	await _open_book()
	# A window shorter than 9:16 gets wider, not shorter (stretch "expand"), so the
	# short screen is made with a big top inset, as a tall notch would.
	await _resize(SIZES[0])
	var book: OceanBookScreen = _ui.book_screen
	book.set_insets(560.0, 0.0)
	await step_physics(4)
	await tree().process_frame
	assert_true(book.scroll().size.y < book.grid().size.y - 1.0, "the grid is taller than its scroll area on a short screen")
	var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(1080.0, 1920.0))
	assert_true(screen.encloses(book.list_back_button().get_global_rect()), "Back stays on screen")
	assert_true(screen.encloses((book.list_panel().get_node("Banner") as Control).get_global_rect()), "the title stays on screen")
	book.scroll().scroll_vertical = 100000
	await tree().process_frame
	assert_true(book.scroll().get_global_rect().encloses(book.cards()[10].get_global_rect().intersection(book.scroll().get_global_rect())), "the last card scrolls into view")
	await _finish()
	return true


# --- The page (4.2) ---------------------------------------------------------------------------------

func test_an_unlocked_page_shows_art_name_size_fact_date_count_and_the_earned_reward() -> bool:
	await _start({6: "2026-12-05"})
	await _open_book()
	var book: OceanBookScreen = _ui.book_screen
	book.cards()[5].pressed.emit()
	await tree().process_frame
	assert_true(book.is_page_shown() and not book.is_list_shown(), "a tap on a card opens its page")
	assert_eq(book.page_size(), 6, "page 6")
	assert_eq(book.page_name(), "Turtle", "the name")
	assert_eq(book.size_text(), "Size 6 of 11", "the size line")
	assert_eq(book.fact_text(), FACTS[5], "the exact fact")
	# phase2-design.md 5.2: the date and the count are the values of the "First reached"
	# and "Made" tiles (the captions are the tiles'); the words are unchanged.
	assert_eq(book.date_text(), "5 Dec 2026", "the first-reached date")
	assert_eq(book.count_text(), "63 times", "the count")
	assert_true(book.date_visible() and book.count_visible(), "date and count are shown")
	assert_eq(book.reward_text(), "+18", "the reward of size 6 (book_unlock_coins)")
	assert_true(book.reward_check_visible(), "earned: a check mark")
	assert_true(not book.page_picture().is_silhouette() and book.page_picture().eyes_shown(), "the full art")
	await _finish()
	return true


func test_a_locked_page_shows_the_silhouette_a_hint_and_the_small_reward_only() -> bool:
	await _start({5: "2026-12-05"})
	await _open_book()
	var book: OceanBookScreen = _ui.book_screen
	book.cards()[5].pressed.emit()
	await tree().process_frame
	assert_true(book.is_page_shown(), "a locked card opens its page too (4.1)")
	assert_eq(book.page_name(), "???", "the name is ???")
	assert_eq(book.size_text(), "Size 6 of 11", "the size is always shown")
	assert_eq(book.fact_text(), "Merge two Puffers.", "the hint names the previous creature when it is unlocked")
	assert_true(not book.date_visible() and not book.count_visible(), "no date and no count")
	assert_eq(book.reward_text(), "+18", "the unlock coins are shown small")
	assert_true(not book.reward_check_visible(), "not earned: no check mark")
	assert_true(book.page_picture().is_silhouette() and not book.page_picture().eyes_shown(), "the flat silhouette, no eyes")
	book.show_page(8)
	assert_eq(book.fact_text(), "Keep merging!", "a hint without an unlocked previous creature")
	assert_true(not _economy.store.is_seen(8), "a locked entry is never marked seen")
	await _finish()
	return true


func test_every_fact_fits_two_lines_on_the_page_at_the_three_sizes() -> bool:
	var all: Dictionary = {}
	for number: int in range(1, 12):
		all[number] = "2026-12-05"
	await _start(all)
	await _open_book()
	var book: OceanBookScreen = _ui.book_screen
	book.show_page(1)
	for size: Vector2i in SIZES:
		await _resize(size)
		for number: int in range(1, 12):
			book.show_page(number)
			await tree().process_frame
			await tree().process_frame
			var label: Label = book.fact_label()
			assert_true(label.get_line_count() <= 2, "%dx%d: fact %d takes at most two lines (%d)" % [size.x, size.y, number, label.get_line_count()])
			# phase2-design.md 5.2 / P22: the fact is 42 px shrinking to 34 (was the caption size, 42).
			assert_true(label.get_theme_font_size("font_size") >= BookTokens.FACT_FONT_MIN, "fact %d is not below 34 px" % number)
	await _finish()
	return true


func test_the_page_layout_at_the_three_sizes() -> bool:
	await _start({4: "2026-12-05"})
	await _open_book()
	var book: OceanBookScreen = _ui.book_screen
	book.cards()[3].pressed.emit()
	for size: Vector2i in SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(1080.0, float(size.y)))
		var banner: Rect2 = (book.page_panel().get_node("Banner") as Control).get_global_rect()
		var picture: Rect2 = book.page_picture().get_global_rect()
		var prev: Rect2 = book.prev_button().get_global_rect()
		var next: Rect2 = book.next_button().get_global_rect()
		var back: Rect2 = book.page_back_button().get_global_rect()
		assert_true(banner.position.y >= 0.0, "%s: the name ribbon is on screen (top %.0f)" % [tag, banner.position.y])
		# phase2-design.md 5.2 with the Board's note: the picture is the stage, 560 to 780 tall
		# (was a 560 px picture box).
		var stage: Rect2 = book.stage().get_global_rect()
		assert_true(stage.size.y >= 560.0 - 0.5 and stage.size.y <= 780.0 + 0.5, "%s: the stage is 560 to 780 px tall (%.0f)" % [tag, stage.size.y])
		assert_true(picture.position.y >= banner.end.y - 90.0, "%s: the picture is under the ribbon" % tag)
		assert_true(prev.size.x >= 136.0 - 0.5 and prev.size.y >= 136.0 - 0.5, "%s: the left arrow is at least 136 px (%s)" % [tag, prev.size])
		assert_true(next.size.x >= 136.0 - 0.5 and next.size.y >= 136.0 - 0.5, "%s: the right arrow is at least 136 px (%s)" % [tag, next.size])
		assert_true(back.size.y >= 136.0 - 0.5, "%s: Back is at least 136 px tall" % tag)
		for rect: Rect2 in [prev, next, back]:
			assert_true(rect.get_center().y > screen.size.y * 0.5, "%s: the arrows and Back are in the lower half" % tag)
			assert_true(screen.encloses(rect) and screen.size.y - rect.end.y >= 32.0, "%s: they are on screen, clear of the bottom edge" % tag)
		assert_true(prev.end.x <= back.position.x and back.end.x <= next.position.x, "%s: left arrow, Back, right arrow from left to right" % tag)
		assert_true(back.position.y >= picture.end.y, "%s: the controls are under the picture" % tag)
		for label_rect: Rect2 in [book.fact_label().get_global_rect()]:
			assert_true(screen.encloses(label_rect), "%s: the fact is on screen" % tag)
	await _finish()
	return true


# --- Seen marking and the dot (4.4, AC-30) -------------------------------------------------------------

func test_opening_a_page_marks_it_seen_and_the_save_waits_for_the_book_to_close() -> bool:
	await _start({2: "2026-12-05", 4: "2026-12-05"})
	await _open_book()
	var book: OceanBookScreen = _ui.book_screen
	var seen: Array[int] = []
	book.entry_seen.connect(func(number: int) -> void: seen.append(number))
	assert_true(book.card_at(2).new_visible() and book.card_at(4).new_visible(), "both cards are new")
	book.card_at(2).pressed.emit()
	assert_eq(seen, [2], "entry_seen reports size 2")
	assert_true(_economy.store.is_seen(2) and not _economy.store.is_seen(4), "only the opened entry is seen")
	assert_true(book.is_dirty(), "the change is waiting for the save")
	var on_disk: ProgressStore = ProgressStore.load_from(Balance.load_default(), PROGRESS_PATH)
	assert_true(not on_disk.is_seen(2), "nothing is written while the book is open")
	book.card_at(2).pressed.emit()
	assert_eq(seen, [2], "opening the same page again marks nothing more")
	book.step_back()
	assert_true(not book.card_at(2).new_visible() and book.card_at(4).new_visible(), "on the list, card 2 lost its seal and card 4 kept it")
	_ui.close_book()
	assert_true(not book.is_dirty(), "closing the book saved")
	on_disk = ProgressStore.load_from(Balance.load_default(), PROGRESS_PATH)
	assert_true(on_disk.is_seen(2) and not on_disk.is_seen(4), "the file has entry 2 seen and entry 4 still new")
	await _finish()
	return true


func test_the_menu_dot_follows_has_unseen() -> bool:
	await _start({3: "2026-12-05", 5: "2026-12-05"})
	await _open_menu()
	assert_true(_ui.menu_screen.book_new_visible(), "the dot is lit on the menu while entries are unseen")
	_ui.menu_screen.book_button().pressed.emit()
	await step_physics(24)
	_ui.book_screen.show_page(3)
	_ui.book_screen.step_back()
	_ui.close_book()
	assert_true(_ui.menu_screen.book_new_visible(), "one entry is still unseen: the dot stays")
	_ui.menu_screen.book_button().pressed.emit()
	await step_physics(24)
	_ui.book_screen.show_page(5)
	_ui.book_screen.step_back()
	_ui.close_book()
	assert_true(not _ui.menu_screen.book_new_visible(), "none left: the dot is gone")
	assert_true(not _economy.store.has_unseen(), "the saved state agrees")
	_ui.show_menu(0, false)
	assert_true(not _ui.menu_screen.book_new_visible(), "and a new menu entry keeps it off")
	_economy.unlock_book_entry(7, "2026-12-08")
	_ui.show_menu(0, false)
	assert_true(_ui.menu_screen.book_new_visible(), "a new unlock lights it again at the next menu")
	await _finish()
	return true


func test_a_locked_entry_never_lights_the_dot() -> bool:
	await _start()
	await _open_menu()
	assert_true(not _ui.menu_screen.book_new_visible(), "no dot on a new install")
	await _finish()
	return true


# --- Navigation (4.1, 8.4) ---------------------------------------------------------------------------------

func test_the_arrows_go_to_the_neighbour_locked_pages_included_and_stop_at_the_ends() -> bool:
	await _start({1: "2026-12-05", 3: "2026-12-05"})
	await _open_book()
	var book: OceanBookScreen = _ui.book_screen
	book.card_at(1).pressed.emit()
	assert_true(book.prev_button().disabled and not book.next_button().disabled, "page 1: no left arrow")
	book.next_button().pressed.emit()
	assert_eq(book.page_size(), 2, "the right arrow goes to page 2")
	assert_eq(book.page_name(), "???", "a locked neighbour is shown (4.1)")
	book.next_button().pressed.emit()
	assert_eq(book.page_name(), "Crab", "page 3 is unlocked")
	book.prev_button().pressed.emit()
	book.prev_button().pressed.emit()
	assert_eq(book.page_size(), 1, "two left arrows go back to page 1")
	book.prev_button().pressed.emit()
	assert_eq(book.page_size(), 1, "the left arrow does nothing on page 1")
	book.show_page(11)
	assert_true(book.next_button().disabled and not book.prev_button().disabled, "page 11: no right arrow")
	book.go_page(1)
	assert_eq(book.page_size(), 11, "nothing after page 11")
	assert_true(book.prev_button().get_global_rect().size.x >= 136.0 - 0.5, "an arrow is at least 136 px wide")
	await _finish()
	return true


func test_a_horizontal_swipe_changes_the_page_and_a_short_drag_does_not() -> bool:
	await _start({4: "2026-12-05"})
	await _open_book()
	var book: OceanBookScreen = _ui.book_screen
	book.show_page(4)
	_swipe(book, 800.0, 300.0)
	assert_eq(book.page_size(), 5, "a swipe left goes to the next page")
	_swipe(book, 300.0, 800.0)
	assert_eq(book.page_size(), 4, "a swipe right goes to the previous page")
	_swipe(book, 500.0, 460.0)
	assert_eq(book.page_size(), 4, "a drag of 40 px is a tap, not a swipe")
	book.show_page(1)
	_swipe(book, 300.0, 800.0)
	assert_eq(book.page_size(), 1, "a swipe right on page 1 stops at the end")
	book.step_back()
	_swipe(book, 800.0, 300.0)
	assert_true(book.is_list_shown(), "a swipe on the list does nothing")
	await _finish()
	return true


# --- Back (8.5) ----------------------------------------------------------------------------------------------

func test_back_goes_page_to_list_to_menu_one_step_per_press() -> bool:
	await _start({1: "2026-12-05"})
	await _open_book()
	var book: OceanBookScreen = _ui.book_screen
	book.card_at(1).pressed.emit()
	assert_true(book.is_page_shown(), "on the page")
	assert_true(_ui.handle_back(), "Android Back is taken on the page")
	assert_true(book.is_list_shown() and _ui.book_open(), "page to list: the book stays open")
	assert_true(not _ui.menu_accepts_input(), "the menu still waits")
	assert_true(_ui.handle_back(), "Android Back is taken on the list")
	assert_true(not _ui.book_open() and _ui.menu_open(), "list to menu")
	assert_true(_ui.menu_accepts_input(), "the menu answers at once")
	assert_true(not _ui.handle_back(), "a Back with nothing open is not taken (the flow owner exits the app)")
	await _finish()
	return true


func test_the_back_buttons_do_the_same_steps() -> bool:
	await _start({1: "2026-12-05"})
	await _open_book()
	var book: OceanBookScreen = _ui.book_screen
	book.card_at(1).pressed.emit()
	book.page_back_button().pressed.emit()
	assert_true(book.is_list_shown(), "the page's Back returns to the list")
	book.list_back_button().pressed.emit()
	assert_true(not _ui.book_open() and _ui.menu_open(), "the list's Back returns to the menu")
	await _finish()
	return true


func test_the_book_opens_on_the_list_again_and_home_closes_it() -> bool:
	await _start({1: "2026-12-05"})
	await _open_book()
	_ui.book_screen.show_page(1)
	_ui.show_menu(0, false)
	assert_true(not _ui.book_open(), "showing the menu closes the book")
	assert_true(not _ui.book_screen.visible, "and hides it")
	await _open_menu()
	_ui.menu_screen.book_button().pressed.emit()
	assert_true(_ui.book_screen.is_list_shown(), "it opens on the list, not on the last page")
	await _finish()
	return true


func test_the_book_button_is_lost_during_the_menu_entry() -> bool:
	await _start()
	_ui.show_menu(0, false)
	await step_physics(2)
	_ui.menu_screen.book_button().pressed.emit()
	assert_true(not _ui.book_open(), "a press during the entry opens nothing")
	await _finish()
	return true


func test_the_book_runs_no_game_and_opens_no_other_screen() -> bool:
	await _start()
	await _open_book()
	assert_true(not _ui.shop_open() and not _ui.settings_screen.is_open() and not _ui.pause_screen.is_open() and not _ui.game_over_screen.is_open(), "only the book is open")
	assert_true(_ui.menu_open(), "the menu is the screen beneath")
	await _finish()
	return true


# --- The toast (4.4, 8.2, 9.1) ---------------------------------------------------------------------------------

func _toast(hud: HudScreen) -> BookToast:
	var layer: Control = hud.get_node_or_null("BookToastLayer") as Control
	if layer == null:
		return null
	for child: Node in layer.get_children():
		if child is BookToast and not child.is_queued_for_deletion():
			return child as BookToast
	return null


func test_the_book_toast_shows_the_creature_new_the_name_and_the_coins() -> bool:
	await _start()
	await _resize(SIZES[0])
	var hud: HudScreen = _ui.hud
	assert_true(hud.show_book_toast(5), "the toast shows")
	var toast: BookToast = _toast(hud)
	assert_not_null(toast, "it is in the toast slot")
	assert_true(hud.toast_showing(), "the HUD reports a toast")
	assert_eq(toast.name_text(), "Puffer", "the creature's name")
	assert_eq(toast.new_text(), "NEW", "NEW")
	assert_eq(toast.coins_text(), "+12", "+N is the unlock reward of size 5 (12)")
	assert_eq(toast.picture().shown_size, 5, "the creature's picture")
	assert_true(toast.picture().eyes_shown() and not toast.picture().is_silhouette(), "in full art")
	await step_physics(4)
	var rect: Rect2 = toast.get_global_rect()
	var view: Vector2 = hud.get_global_rect().size
	assert_true(absf(rect.get_center().x - view.x * 0.5) < 2.0, "the toast is horizontally centred (%s)" % rect)
	assert_true(absf(rect.get_center().y - view.y * 0.5) < 2.0 + 200.0 * view.y / 1920.0, "the toast starts at the centre of the screen (%s)" % rect)
	assert_true(rect.size.x <= 371.0 and rect.size.y <= 107.0, "the toast keeps its normal size (%s)" % rect.size)
	assert_true(toast.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the toast ignores touches")
	for node: Node in toast.find_children("*", "Control", true, false):
		assert_true((node as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s ignores touches" % node.name)
	await _finish()
	return true


func test_the_longest_name_fits_the_toast_slot() -> bool:
	await _start()
	await _resize(SIZES[0])
	var hud: HudScreen = _ui.hud
	for number: int in range(1, 12):
		assert_true(hud.show_book_toast(number), "toast %d shows" % number)
		var toast: BookToast = _toast(hud)
		await step_physics(3)
		var name_label: Label = toast.find_child("NameLabel", true, false) as Label
		var font: Font = name_label.get_theme_font("font")
		var wide: float = font.get_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, name_label.get_theme_font_size("font_size")).x
		assert_true(wide <= name_label.size.x + 1.0, "the name %s fits its space (%.0f of %.0f px)" % [name_label.text, wide, name_label.size.x])
		assert_true(name_label.get_theme_font_size("font_size") >= UiTokens.BOOK_TOAST_NAME_FONT_MIN, "the name is not below the minimum size")
		assert_eq(toast.coins_text(), "+%d" % _economy.book_reward(number), "the coins of size %d" % number)
		var rect: Rect2 = toast.get_global_rect()
		assert_true(rect.size.x <= 371.0 and rect.size.y <= 107.0, "toast %d is not larger than the slot (%s)" % [number, rect.size])
	await _finish()
	return true


func test_the_hint_pill_wins_over_the_toast() -> bool:
	await _start()
	var hud: HudScreen = _ui.hud
	hud.call("_show_hint", "Tap a piece")
	assert_true(hud.hint_visible(), "the pill is showing")
	assert_true(not hud.show_book_toast(4), "the toast is refused while the pill shows")
	assert_true(not hud.toast_showing() and _toast(hud) == null, "nothing is shown, so the two are never together")
	hud.call("_hide_hint")
	assert_true(hud.show_book_toast(4), "after the pill the toast shows")
	assert_true(not hud.hint_visible(), "the pill is gone")
	await _finish()
	return true


## SOU-264 (Board 2026-12-24): the creature sits in the middle of its picture (the layers at half the
## picture's size) in the toast, a Book card and the Book page, and its layers sample their mipmaps.
func test_the_creature_is_centred_in_its_picture_in_the_toast_a_card_and_the_page() -> bool:
	await _start({2: "2026-12-01", 6: "2026-12-05"})
	var hud: HudScreen = _ui.hud
	assert_true(hud.show_book_toast(4), "the toast shows")
	await tree().process_frame
	await tree().process_frame
	_assert_centred("toast", _toast(hud).picture())
	hud.clear_toast()
	await _open_book()
	var book: OceanBookScreen = _ui.book_screen
	_assert_centred("card", book.card_at(2).picture())
	_assert_centred("locked card", book.card_at(5).picture())
	book.cards()[5].pressed.emit()
	await tree().process_frame
	await tree().process_frame
	_assert_centred("page", book.page_picture())
	await _finish()
	return true


func _assert_centred(where: String, picture: BookPicture) -> void:
	assert_true(picture != null and picture.size.x > 1.0 and picture.layers() != null, "%s: a laid-out picture with layers" % where)
	if picture == null or picture.layers() == null:
		return
	assert_true(picture.layers().position.distance_to(picture.size * 0.5) < 0.5, "%s: the layers at half the size (%s of %s)" % [where, picture.layers().position, picture.size])
	assert_true(picture.layers().texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "%s: the layers sample their mipmaps" % where)
	for sprite: Node in picture.layers().get_children():
		assert_true((sprite as CanvasItem).texture_filter == CanvasItem.TEXTURE_FILTER_PARENT_NODE, "%s %s: inherits it" % [where, sprite.name])


func test_the_toast_rises_holds_fades_and_is_freed() -> bool:
	await _start()
	var hud: HudScreen = _ui.hud
	hud.show_book_toast(3)
	var toast: BookToast = _toast(hud)
	# SOU-264: the fade-in is the plate's and the row's (the sparkles between them are not dimmed).
	assert_true(toast.shown_alpha() < 0.5 and toast.row().modulate.a < 0.5, "it starts transparent")
	var start_y: float = toast.position.y
	await tree().create_timer(0.3).timeout
	assert_true(toast.shown_alpha() > 0.99 and toast.row().modulate.a > 0.99 and absf(toast.position.y - start_y) < 1.0, "it is fully shown after 0.15 s, not risen yet (a %.2f, y %.1f from %.1f)" % [toast.shown_alpha(), toast.position.y, start_y])
	await tree().create_timer(0.4).timeout
	assert_true(hud.toast_showing(), "it is still on screen after 0.7 s")
	assert_true(toast.position.y < start_y - 10.0, "it floats up")
	await tree().create_timer(0.8).timeout
	assert_true(not hud.toast_showing(), "it is gone after about 1.2 s")
	assert_true(_toast(hud) == null, "and freed")
	assert_true(not hud.show_book_toast(0) and not hud.show_book_toast(12), "a size outside the book shows nothing")
	await _finish()
	return true


func test_a_new_toast_replaces_the_one_on_screen() -> bool:
	await _start()
	var hud: HudScreen = _ui.hud
	hud.show_book_toast(3)
	await step_physics(5)
	hud.show_book_toast(4)
	await step_physics(2)
	var layer: Control = hud.get_node("BookToastLayer") as Control
	var count: int = 0
	for child: Node in layer.get_children():
		if child is BookToast and not child.is_queued_for_deletion():
			count += 1
			assert_eq((child as BookToast).name_text(), "Clownfish", "the newer toast")
	assert_eq(count, 1, "one toast at a time")
	await _finish()
	return true


func test_a_temporary_progress_path_is_used() -> bool:
	await _start({1: "2026-12-05"})
	assert_eq(_economy.store.path, PROGRESS_PATH, "the tests use their own file")
	assert_true(_economy.store.path != ProgressStore.SAVE_PATH, "never the player's file")
	await _finish()
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
