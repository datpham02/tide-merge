extends TestCase
## SOU-235: the Phase 3 Skins screen (docs/design/phase3-revamp/phase3-design.md parts 2
## to 5 and 8, R1 to R11, R27, R29, R31; the Board's notes on the Task win over the
## spec). The layout at the four sizes with and without insets, the stage's layers, the
## creature grid, the pool and the effect lens, the tabs, the card states, the action
## button, the text sizes, the motion and the motion stopping while the screen is
## hidden, the art budget and the render tool. Rectangles are the real
## `get_global_rect()` of the nodes after the screen opened and settled. `UiRoot` runs
## on its own with temporary files.

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]
const INSETS: Array[Vector2] = [Vector2.ZERO, Vector2(120.0, 60.0)]
## 2.2: the stage's height by screen height and top inset.
const STAGE_HEIGHTS: Dictionary = {"1920/0": 1076.0, "1920/120": 896.0, "2400/0": 1556.0, "2400/120": 1376.0, "2640/0": 1796.0, "2640/120": 1616.0}
const PHASE3_ART: String = "res://assets/ui/art/phase3/"
const CANDY: String = "cs_candy_shore"
const NEON: String = "cs_neon_reef"
const PEARL: String = "fx_pearl_shimmer"
const SETS: String = SkinCatalog.CATEGORY_CREATURE_SET
const POOLS: String = SkinCatalog.CATEGORY_POOL_THEME
const EFFECTS: String = SkinCatalog.CATEGORY_MERGE_EFFECT

var SETTINGS_PATH: String = unique_user_path("test_phase3_skins_settings.cfg")
var PROGRESS_PATH: String = unique_user_path("test_phase3_skins_progress.cfg")

var _ui: UiRoot = null
var _economy: Economy = null
var _original_size: Vector2i = Vector2i.ZERO


## These sample tweens over process frames (see TestCase.real_time_tests).
func real_time_tests() -> Array[String]:
	return [
		"test_r4_the_creatures_bob_at_most_6_px_and_stand_still_under_reduce_motion",
		"test_r27_select_bounce_seal_pop_and_sparkles",
	]


func _remove_files() -> void:
	for path: String in [SETTINGS_PATH, PROGRESS_PATH, PROGRESS_PATH + ".bak", PROGRESS_PATH + ".tmp"]:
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
		_ui.skins_screen.set_insets(0.0, 0.0)
		tree().root.remove_child(_ui)
		_ui.free()
		_ui = null
	_remove_files()
	return true


## The screen at `size` with `insets`, opened (or kept open) and settled (the 0.24 s pop
## is over).
func _open_at(size: Vector2i, insets: Vector2) -> SkinsScreen:
	tree().root.size = size
	await step_physics(4)
	var screen: SkinsScreen = _ui.skins_screen
	screen.set_insets(insets.x, insets.y)
	if not _ui.skins_open():
		_ui.open_skins()
	await step_physics(30)
	await tree().process_frame
	await tree().process_frame
	return screen


func _tag(size: Vector2i, insets: Vector2) -> String:
	return "%dx%d T%d/B%d" % [size.x, size.y, int(insets.x), int(insets.y)]


func _near(actual: float, expected: float, tolerance: float = 2.0) -> bool:
	return absf(actual - expected) <= tolerance


## The control's rectangle at rest (a press or a bounce scales a button about its pivot).
func _rect(control: Control) -> Rect2:
	var origin: Vector2 = control.get_global_transform().origin - control.pivot_offset * (Vector2.ONE - control.scale)
	return Rect2(origin, control.size)


## A card's part in the card's own coordinates (the card at rest).
func _local(card: SkinCard, part: Control) -> Rect2:
	var rect: Rect2 = part.get_global_rect()
	var origin: Vector2 = card.get_global_rect().position
	return Rect2(rect.position - origin, rect.size)


func _select(screen: SkinsScreen, category: String, skin_id: String) -> SkinCard:
	screen.select_category(category)
	var card: SkinCard = screen.card_for(skin_id)
	if card != null:
		card.pressed.emit()
	return card


# --- R1, R2: the layout -------------------------------------------------------------------

func test_r1_r2_every_rectangle_of_2_2_holds_at_the_eight_sizes_and_nothing_overlaps() -> bool:
	await _start(1000)
	var by_size: Dictionary = {}
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var screen: SkinsScreen = await _open_at(size, insets)
			var tag: String = _tag(size, insets)
			var cx: float = float(size.x) * 0.5
			var s_top: float = insets.x + 24.0
			var s_bot: float = float(size.y) - insets.y - 56.0
			var title: Rect2 = _rect(screen.title_ribbon())
			var pill: Rect2 = _rect(screen.pill_holder())
			var stage: Rect2 = _rect(screen.preview())
			var tabs: Rect2 = _rect(screen.chips_row())
			var strip: Rect2 = _rect(screen.strip())
			var back: Rect2 = _rect(screen.back_button())
			var action: Rect2 = _rect(screen.action_button())
			assert_true(_near(title.position.x, cx - 500.0) and title.position.y >= s_top - 2.0 and title.end.y <= s_top + 122.0, "%s: the ribbon is in its box at cx - 500, S_top (%s)" % [tag, title])
			assert_true(_near(pill.end.x, cx + 500.0) and _near(pill.get_center().y, s_top + 60.0) and _near(pill.size.x, 400.0) and _near(pill.size.y, 96.0), "%s: the pill is 400 x 96 at cx + 500, centred on S_top + 60 (%s)" % [tag, pill])
			var expected_height: float = float(STAGE_HEIGHTS["%d/%d" % [size.y, int(insets.x)]])
			assert_true(_near(stage.position.x, cx - 476.0) and _near(stage.size.x, 952.0) and _near(stage.position.y, s_top + 144.0) and _near(stage.size.y, expected_height), "%s: the stage is 952 x %d at S_top + 144 (%s)" % [tag, int(expected_height), stage])
			assert_true(_near(tabs.position.x, cx - 224.0) and _near(tabs.position.y, s_bot - 596.0) and _near(tabs.size.x, 448.0) and _near(tabs.size.y, 136.0), "%s: the tabs are 448 x 136 at cx - 224, S_bot - 596 (%s)" % [tag, tabs])
			assert_true(_near(strip.position.x, cx - 476.0) and _near(strip.position.y, s_bot - 440.0) and _near(strip.size.x, 952.0) and _near(strip.size.y, 280.0), "%s: the strip (%s)" % [tag, strip])
			assert_true(_near(back.position.x, cx - 476.0) and _near(back.position.y, s_bot - 136.0) and _near(back.size.x, 300.0) and _near(back.size.y, 136.0), "%s: Back 300 x 136 (%s)" % [tag, back])
			assert_true(_near(action.position.x, cx - 152.0) and _near(action.position.y, s_bot - 136.0) and _near(action.size.x, 628.0) and _near(action.size.y, 136.0), "%s: the action 628 x 136, 24 right of Back (%s)" % [tag, action])
			assert_true(_near(back.end.y - tabs.position.y, 596.0) and _near(back.end.y, s_bot), "%s: the stack is 596 tall and ends at S_bot" % tag)
			for other: Rect2 in [title, pill, tabs, strip, back, action]:
				assert_true(stage.get_area() > other.get_area(), "%s: the stage is the largest element" % tag)
			var named: Dictionary = {"title": title, "pill": pill, "stage": stage, "strip": strip, "back": back, "action": action}
			for index: int in range(screen.chip_buttons().size()):
				var tab_rect: Rect2 = _rect(screen.chip_buttons()[index])
				named["tab%d" % index] = tab_rect
				assert_true(_near(tab_rect.size.x, 136.0, 0.5) and _near(tab_rect.size.y, 136.0, 0.5), "%s: tab %d is 136 x 136 (%s)" % [tag, index, tab_rect.size])
			var keys: Array = named.keys()
			for a: int in range(keys.size()):
				for b: int in range(a + 1, keys.size()):
					assert_true(not (named[keys[a]] as Rect2).intersects(named[keys[b]] as Rect2), "%s: %s and %s do not overlap" % [tag, keys[a], keys[b]])
			for rect: Rect2 in [back, action]:
				assert_true(rect.size.x >= 136.0 and rect.size.y >= 136.0, "%s: a bar button is at least 136 px" % tag)
			for card: SkinCard in screen.cards():
				var card_rect: Rect2 = _rect(card)
				assert_true(_near(card_rect.size.x, 232.0, 0.5) and _near(card_rect.size.y, 280.0, 0.5), "%s: a card is 232 x 280 (%s)" % [tag, card_rect.size])
			by_size["%d/%d/%d" % [size.x, size.y, int(insets.x)]] = named
	# The stage grows by 480 at 2400 and 720 at 2640.
	for top: int in [0, 120]:
		var base: float = (by_size["1080/1920/%d" % top]["stage"] as Rect2).size.y
		assert_true(_near((by_size["1080/2400/%d" % top]["stage"] as Rect2).size.y - base, 480.0) and _near((by_size["1080/2640/%d" % top]["stage"] as Rect2).size.y - base, 720.0), "T%d: the stage grows by 480 and 720" % top)
		var narrow: Dictionary = by_size["1080/1920/%d" % top]
		var wide: Dictionary = by_size["1440/1920/%d" % top]
		for key: String in narrow.keys():
			var a: Rect2 = narrow[key]
			var b: Rect2 = wide[key]
			assert_true(_near(b.position.x - a.position.x, 180.0) and _near(b.position.y, a.position.y) and _near(b.size.x, a.size.x) and _near(b.size.y, a.size.y), "T%d: %s at 1440 is the 1080 one + 180 (%s vs %s)" % [top, key, a, b])
	return _stop()


## R2, R11: inside every card the picture (14 to 146), the name (150 to 190) and the state
## line (196 to 244) or the locked condition (189 to 245) do not overlap (SOU-275: moved
## up off the rim; tests/test_skin_card_text_clear.gd measures the ink); the labels are
## measured as placed after the screen opened (after their font size changed), at the
## eight sizes; the title words sit between the ribbon's stars and the action's group
## inside its plate.
func test_r2_r11_the_parts_of_every_card_and_every_label_sit_in_their_boxes() -> bool:
	await _start(1000)
	_economy.store.unlock_all_earned_skins()
	_economy.store.coins = 900
	_economy.store.save()
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var screen: SkinsScreen = await _open_at(size, insets)
			var tag: String = _tag(size, insets)
			for category: String in screen.rules().categories():
				screen.select_category(category)
				await tree().process_frame
				for card: SkinCard in screen.cards():
					var what: String = "%s %s" % [tag, card.skin_id]
					var picture: Rect2 = _local(card, card.picture_box())
					var name_box: Rect2 = _local(card, card.name_label())
					assert_true(_near(picture.position.y, 14.0, 0.5) and _near(picture.end.y, 146.0, 0.5) and _near(picture.size.x, 176.0, 0.5), "%s: the picture is 176 x 132 at y 14 (%s)" % [what, picture])
					# The name row is y 150 to 190; the label's real box is its font's line,
					# centred on the row (y 170). Its box may reach into the picture's last
					# px (a 36 px line is 43 tall); its ink is clear of it
					# (tests/test_skin_card_text_clear.gd).
					assert_true(_near(name_box.get_center().y, 170.0, 0.5) and name_box.position.y >= picture.end.y - 2.0 and name_box.size.y <= 48.0 and name_box.position.x >= 11.5 and name_box.end.x <= 220.5, "%s: the name is centred on y 170 inside the inner width (%s)" % [what, name_box])
					var font: Font = card.name_label().get_theme_font("font")
					var name_size: int = card.name_label().get_theme_font_size("font_size")
					assert_true(font.get_string_size(card.name_text(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, name_size).x <= 208.5 and name_size >= 24, "%s: the name fits one line at %d" % [what, name_size])
					if card.condition_text().is_empty():
						# The Board on SOU-235: the icon and the word keep at least 12 px to
						# each side of the cream area (x 15 to 217), so x 27 to 205.
						var line: Rect2 = _local(card, card.state_line())
						assert_true(line.position.y >= 196.0 - 0.5 and line.end.y <= 244.0 + 0.5 and line.position.x >= 26.5 and line.end.x <= 205.5, "%s: the state line is in y 196 to 244 and x 27 to 205 (%s)" % [what, line])
						assert_true(not line.intersects(name_box) and not line.intersects(picture), "%s: the state line overlaps nothing" % what)
						if card.state_icon_texture() != null:
							var icon: Rect2 = _local(card, card.state_icon())
							assert_true(_near(icon.size.x, 44.0, 0.5) and _near(icon.size.y, 44.0, 0.5), "%s: the state icon is 44 (%s)" % [what, icon.size])
							assert_true(icon.position.x >= 26.5 and icon.end.x <= 205.5, "%s: the icon keeps 12 px inside the cream (%s)" % [what, icon])
						var label: Label = card.state_label()
						var word: Rect2 = _local(card, label)
						var text_size: int = label.get_theme_font_size("font_size")
						var text_width: float = label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, text_size).x
						assert_true(word.position.x >= 26.5 and word.end.x <= 205.5, "%s: \"%s\" keeps 12 px inside the cream (%s)" % [what, label.text, word])
						assert_true(text_size >= 24 and text_size <= 40 and text_width <= label.size.x + 0.5, "%s: the state text is 24 to 40 px and not clipped (%d)" % [what, text_size])
					else:
						_check_condition(card, what)
						assert_true(_local(card, card.condition_label()).position.y >= name_box.end.y, "%s: below the name" % what)
			# The title and the action's label.
			var ribbon: Rect2 = screen.title_ribbon().get_global_rect()
			var words: Rect2 = screen.title_label().get_global_rect()
			assert_true(ribbon.encloses(words), "%s: the title words are inside the ribbon (%s in %s)" % [tag, words, ribbon])
			assert_eq(screen.title_label().text, "Skins", "the title reads Skins")
			var action: SkinActionButton = screen.action_button()
			for skin_id: String in [CANDY, NEON, "cs_classic"]:
				screen.select_category(SETS)
				screen.select_skin(skin_id)
				await tree().process_frame
				var plate: Rect2 = _rect(action)
				var group: Rect2 = action.word_label().get_global_rect()
				assert_true(plate.grow(0.5).encloses(group), "%s %s: the action's label is inside its plate (%s in %s)" % [tag, skin_id, group, plate])
				assert_true(action.label_font_size() >= 26 and action.label_font_size() <= 60, "%s: the action's label is 26 to 60 px (SOU-269; 56 in Fredoka)" % tag)
	return _stop()


## The locked condition of `card` (the Board on SOU-235): its real label box is the 56 px
## row at y 189 (SOU-275; was 60 at y 212, over the rim), 12 px inside each side of the
## cream area and inside the card; it is one or two lines, 22 to 26 px, every line as
## wide as the box at most and the lines' real height (with the theme's spacing) inside
## the 56 px; it reads the unchanged text.
func _check_condition(card: SkinCard, what: String) -> void:
	var label: Label = card.condition_label()
	var box: Rect2 = _local(card, label)
	assert_true(_near(box.position.y, 189.0, 0.5) and _near(box.end.y, 245.0, 0.5) and box.position.x >= 26.5 and box.end.x <= 205.5, "%s: the condition's box is y 189 to 245, x 27 to 205 (%s)" % [what, box])
	assert_true(Rect2(Vector2.ZERO, SkinsTokens.CARD).encloses(box), "%s: the condition is inside the card (%s)" % [what, box])
	var lines: PackedStringArray = card.condition_lines_shown()
	var font_size: int = label.get_theme_font_size("font_size")
	var font: Font = label.get_theme_font("font")
	assert_true(lines.size() >= 1 and lines.size() <= 2, "%s: one or two lines (%s)" % [what, lines])
	assert_true(font_size >= 22 and font_size <= 26, "%s: 22 to 26 px (%d)" % [what, font_size])
	for line: String in lines:
		var width: float = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		assert_true(width <= box.size.x + 0.5, "%s: \"%s\" fits the box's width (%s of %s)" % [what, line, width, box.size.x])
	var tall: float = label.get_minimum_size().y
	assert_true(label.get_line_count() == lines.size() and tall <= box.size.y + 0.5, "%s: the %d lines are %s tall, inside the 60 px row" % [what, label.get_line_count(), tall])
	assert_eq(card.condition_text(), card.condition_text().strip_edges(), "%s: no stray space" % what)
	assert_true(card.condition_text().length() <= 24, "%s: 24 characters at most" % what)


## The Board on SOU-235: every earned skin's locked condition fits inside its card ("Finish
## the Ocean Book" spilled a third line under the Pearl Shimmer card), measured on the
## real label box at the four sizes with and without insets.
func test_every_locked_condition_fits_its_card_at_the_eight_sizes() -> bool:
	await _start(0)
	var checked: int = 0
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var screen: SkinsScreen = await _open_at(size, insets)
			var catalog: SkinCatalog = screen.rules().catalog
			var tag: String = _tag(size, insets)
			for category: String in screen.rules().categories():
				screen.select_category(category)
				await tree().process_frame
				for card: SkinCard in screen.cards():
					if not catalog.is_earned(card.skin_id):
						continue
					var what: String = "%s %s" % [tag, card.skin_id]
					assert_true(card.is_locked and card.condition_text() == catalog.unlock_text(card.skin_id), "%s: locked with its condition" % what)
					_check_condition(card, what)
					checked += 1
	assert_true(checked >= 8, "every earned skin with art was checked at the eight sizes (%d)" % checked)
	assert_eq(_ui.skins_screen.card_for(PEARL).condition_text() if _ui.skins_screen.card_for(PEARL) != null else "Finish the Ocean Book", "Finish the Ocean Book", "the Pearl Shimmer condition is unchanged")
	return _stop()


## R11 with the Board's 12 px on SOU-235: the state text starts at 40 and shrinks in
## steps of 2 (to 24 at most) only as far as icon 44 + 8 + text must to fit the 178 px
## between 12 px inside each side of the cream area; every state word fits.
func test_r11_the_state_line_fit_rule() -> bool:
	await _start(0)
	var screen: SkinsScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	var card: SkinCard = screen.cards()[0]
	var font: Font = card.state_label().get_theme_font("font")
	assert_eq(card.state_text(), "Equipped", "the Classic card is equipped")
	assert_eq(card.state_label().get_theme_font_size("font_size"), SkinCard.state_font_size(font, "Equipped", true), "the label uses the fit rule")
	assert_true(_near(SkinsTokens.CARD_TEXT_ROOM, 178.0, 0.01), "the room is 202 - 2 x 12")
	var words: Array[String] = ["Owned", "Equipped"]
	for price: int in [0, 9, 99, 999, 9999, 99999]:
		words.append(UiFormat.score(price))
	for word: String in words:
		var fitted: int = SkinCard.state_font_size(font, word, true)
		var width: float = 52.0 + font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x
		assert_true(fitted >= 24 and fitted <= 40 and fitted % 2 == 0, "%s: a size of the steps (%d)" % [word, fitted])
		assert_true(width <= 178.0, "%s fits 178 px at %d (%s)" % [word, fitted, width])
		if fitted < 40:
			var wider: float = 52.0 + font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted + 2).x
			assert_true(wider > 178.0, "%s is shrunk no further than it must (%s at %d)" % [word, wider, fitted + 2])
	assert_true(SkinCard.state_font_size(font, "Equipped", true) < 40, "Equipped shrinks (%d)" % SkinCard.state_font_size(font, "Equipped", true))
	return _stop()


# --- R3: the stage's layers -----------------------------------------------------------------

func test_r3_the_stage_layers_follow_the_tab_and_only_the_content_takes_the_tap() -> bool:
	await _start(0)
	var art: Dictionary = {SETS: "stage_creatures.png", POOLS: "stage_pools.png", EFFECTS: "stage_effects.png"}
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var screen: SkinsScreen = await _open_at(size, insets)
			var tag: String = _tag(size, insets)
			var stage: SkinPreview = screen.preview()
			for category: String in [SETS, POOLS, EFFECTS]:
				screen.select_category(category)
				await tree().process_frame
				var picture: TextureRect = stage.stage_art()
				assert_true(picture.texture != null and picture.texture.resource_path == PHASE3_ART + str(art[category]), "%s: the %s tab shows %s" % [tag, category, art[category]])
				var drawn: Rect2 = Rect2(picture.position, picture.size)
				var file: Vector2 = picture.texture.get_size()
				assert_true(_near(drawn.end.y, stage.size.y, 0.5), "%s: the picture is anchored to the stage's bottom" % tag)
				assert_true(absf(drawn.size.x / drawn.size.y - file.x / file.y) < 0.01, "%s: never stretched (aspect kept)" % tag)
				assert_true(drawn.position.x <= 0.5 and drawn.end.x >= stage.size.x - 0.5 and drawn.position.y <= 0.5, "%s: it covers the stage" % tag)
				assert_eq(stage.light().visible, category == SETS, "%s: tank_light on Creatures only (%s)" % [tag, category])
			var frame: NinePatchRect = stage.frame_art()
			assert_true(frame.texture.resource_path.ends_with("phase2/tank_frame2.png") and _near(frame.size.x, stage.size.x, 0.5) and _near(frame.size.y, stage.size.y, 0.5), "%s: tank_frame2 over the whole stage" % tag)
			assert_true(frame.get_index() == stage.get_child_count() - 1, "%s: the frame is the top layer" % tag)
	var screen: SkinsScreen = _ui.skins_screen
	var stage: SkinPreview = screen.preview()
	assert_eq(stage.mouse_filter, Control.MOUSE_FILTER_STOP, "the stage takes the tap")
	for layer: Control in [stage.get_node("Stage") as Control, stage.stage_art(), stage.light(), stage.frame_art(), stage.content_window(), stage.lens_outline()]:
		assert_eq(layer.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s ignores the mouse" % layer.name)
	# A real finger on a creature reaches the content.
	screen.select_category(SETS)
	await tree().process_frame
	assert_eq(stage.window_radius(), 48, "the content is clipped to radius 48 on Creatures")
	var tapped: Array[int] = [0]
	stage.creature_tapped.connect(func(creature_size: int) -> void: tapped[0] = creature_size)
	await _finger(stage.get_global_transform() * stage.body_rect(3).get_center())
	assert_eq(tapped[0], 3, "a tap on the crab reaches the stage's content")
	return _stop()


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


# --- R4: the creatures ---------------------------------------------------------------------------

func test_r4_the_grid_is_the_set_without_bubbles_at_the_cell_centres_of_3_1() -> bool:
	await _start(0)
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var screen: SkinsScreen = await _open_at(size, insets)
			var tag: String = _tag(size, insets)
			var stage: SkinPreview = screen.preview()
			screen.select_category(SETS)
			stage.set_reduce_motion(true)
			await tree().process_frame
			var views: Array[PieceVisual] = stage.ladder_views()
			assert_eq(views.size(), 11, "%s: all 11 creatures" % tag)
			# The Board on SOU-235: the grid spreads over the water above the sand (y 850
			# of the 1000 px picture, drawn bottom-anchored at max(1, stage / 1000) times),
			# each body about 70 % of its cell (155 px of the 222 px column).
			var sand: float = stage.size.y - 150.0 * maxf(1.0, stage.size.y / 1000.0)
			assert_true(_near(stage.sand_top(), sand, 1.0), "%s: the sand starts at %s (%s)" % [tag, sand, stage.sand_top()])
			var row_h: float = (sand - 64.0) / 3.0
			var top: float = 32.0
			assert_true(_near(stage.cell_rect(1).position.y, top, 0.5) and _near(stage.cell_rect(11).end.y, sand - 32.0, 0.5), "%s: the rows span the water, 32 to the sand - 32 (%s to %s)" % [tag, stage.cell_rect(1).position.y, stage.cell_rect(11).end.y])
			for index: int in range(views.size()):
				var creature_size: int = index + 1
				var view: PieceVisual = views[index]
				assert_true(not (view.get_node("Squash/BubbleBack") as CanvasItem).visible and not (view.get_node("Squash/BubbleFront") as CanvasItem).visible, "%s: no bubble on %s" % [tag, view.creature_id])
				var body: Rect2 = stage.body_rect(creature_size)
				var cell: Rect2 = stage.cell_rect(creature_size)
				var box: float = minf(cell.size.x, cell.size.y) * 0.7
				assert_true(_near(maxf(body.size.x, body.size.y), box, 1.0) and box >= 150.0 and body.size.x <= box + 0.5 and body.size.y <= box + 0.5, "%s: %s's body fills 70 %% of its cell, at least 150 px (%s, box %s)" % [tag, view.creature_id, body.size, box])
				var row: int = 0 if index < 4 else (1 if index < 8 else 2)
				var column: int = index - [0, 4, 8][row]
				var left: float = 32.0 if row < 2 else 143.0
				var centre: Vector2 = Vector2(left + 222.0 * (float(column) + 0.5), top + row_h * (float(row) + 0.5))
				assert_true(_near(body.get_center().x, centre.x, 1.0) and _near(body.get_center().y, centre.y, 1.0), "%s: %s at the cell centre %s (%s)" % [tag, view.creature_id, centre, body.get_center()])
			# A tap enlarges (1.35, the Board kept the enlargement) inside its cell, with
			# room for the 6 px bob; a second tap sets it back.
			var whale: Rect2 = stage.body_rect(11)
			stage.tap_at(whale.get_center())
			assert_eq(stage.enlarged_size(), 11, "%s: the blue whale is enlarged" % tag)
			var grown: Rect2 = stage.body_rect(11)
			assert_true(_near(grown.size.x, whale.size.x * SkinsTokens.GRID_ENLARGE, 1.0) and stage.cell_rect(11).grow_individual(0.5, -5.5, 0.5, -5.5).encloses(grown), "%s: 1.35x, inside its cell with the bob (%s in %s)" % [tag, grown, stage.cell_rect(11)])
			stage.tap_at(whale.get_center())
			assert_eq(stage.enlarged_size(), 0, "%s: a second tap sets it back" % tag)
			stage.set_reduce_motion(false)
	return _stop()


func test_r4_the_creatures_bob_at_most_6_px_and_stand_still_under_reduce_motion() -> bool:
	await _start(0)
	var screen: SkinsScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	var stage: SkinPreview = screen.preview()
	screen.set_reduce_motion(false)
	await tree().process_frame
	var rest: Array[float] = []
	for creature_size: int in range(1, 12):
		rest.append(stage.cell_rect(creature_size).get_center().y)
	var lowest: Array[float] = []
	var highest: Array[float] = []
	for _index: int in range(11):
		lowest.append(INF)
		highest.append(-INF)
	assert_true(stage.is_bobbing(), "the creatures bob")
	assert_true(stage.ladder_views()[4].blink_enabled, "and blink")
	var started: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < 5000:
		await tree().process_frame
		for index: int in range(11):
			var offset: float = stage.body_rect(index + 1).get_center().y - rest[index]
			lowest[index] = minf(lowest[index], offset)
			highest[index] = maxf(highest[index], offset)
	for index: int in range(11):
		assert_true(lowest[index] >= -6.05 and highest[index] <= 6.05, "size %d bobs at most 6 px (%s to %s)" % [index + 1, lowest[index], highest[index]])
		assert_true(highest[index] - lowest[index] > 4.0, "size %d does move (%s)" % [index + 1, highest[index] - lowest[index]])
	# Reduce Motion: no bob, no blink.
	screen.set_reduce_motion(true)
	await tree().process_frame
	var still: Array[Rect2] = []
	for creature_size: int in range(1, 12):
		still.append(stage.body_rect(creature_size))
	for _frame: int in range(30):
		await tree().process_frame
	for creature_size: int in range(1, 12):
		assert_eq(stage.body_rect(creature_size), still[creature_size - 1], "Reduce Motion: size %d stands still" % creature_size)
		assert_true(not stage.ladder_views()[creature_size - 1].blink_enabled, "Reduce Motion: size %d does not blink" % creature_size)
	assert_true(not stage.is_bobbing(), "Reduce Motion: no bob")
	screen.set_reduce_motion(false)
	return _stop()


# --- R5: the pool and the effect lens ---------------------------------------------------------------

func test_r5_the_pool_sits_on_the_stage_bottom_and_the_effect_plays_in_the_lens() -> bool:
	await _start(0)
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var screen: SkinsScreen = await _open_at(size, insets)
			var tag: String = _tag(size, insets)
			var stage: SkinPreview = screen.preview()
			screen.select_category(POOLS)
			await tree().process_frame
			var k: float = 952.0 / 1080.0
			assert_eq(stage.pool_pieces().size(), 10, "%s: seven pieces and three specials" % tag)
			assert_true(_near(stage.frame().scale.x, k, 0.001), "%s: the pool is drawn at k = 952 / 1080" % tag)
			assert_true(_near(stage.frame().position.y + SkinPreview.FRAME_BOTTOM * k, stage.size.y, 0.5), "%s: anchored to the stage's bottom" % tag)
			assert_true(stage.stage_art().texture.resource_path.ends_with("stage_pools.png"), "%s: stage_pools behind it" % tag)
			assert_true(not stage.lens_outline().visible and stage.window_rect() == Rect2(Vector2.ZERO, stage.size), "%s: the pool's window is the whole stage" % tag)
			stage.reduce_motion = false
			screen.select_category(EFFECTS)
			await tree().process_frame
			var lens: Rect2 = stage.window_rect()
			var tall: float = minf(stage.size.y, 1100.0)
			assert_true(_near(lens.size.x, 952.0, 0.5) and _near(lens.size.y, tall, 0.5) and _near(lens.get_center().y, stage.size.y * 0.5, 0.5), "%s: the lens is 952 x %d, centred (%s)" % [tag, int(tall), lens])
			var outline: Panel = stage.lens_outline()
			var ring: StyleBoxFlat = outline.get_theme_stylebox("panel") as StyleBoxFlat
			assert_true(outline.visible and ring != null and ring.border_width_top == 6 and ring.border_color == UiTokens.NAVY and ring.corner_radius_top_left == 40, "%s: the 6 px navy outline, radius 40" % tag)
			assert_eq(stage.window_radius(), 40, "%s: the close-up is clipped to the lens" % tag)
			assert_true(Rect2(outline.position, outline.size) == lens, "%s: the outline is on the lens" % tag)
			var point: Vector2 = stage.merge_point()
			assert_true(lens.has_point(point), "%s: the merge point is inside the lens" % tag)
	return _stop()


# --- R6: equipping changes what the stage draws ------------------------------------------------------

func test_r6_equipping_another_set_changes_the_stage_and_pool_textures() -> bool:
	await _start(0)
	_economy.store.own_all_skins()
	_economy.store.save()
	var screen: SkinsScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	_select(screen, SETS, CANDY)
	var candy: CreatureTextures = CreatureTextures.for_set(CANDY, screen.rules().catalog)
	var whale: PieceVisual = screen.preview().ladder_views()[9]
	assert_true((whale.get_node("Squash/Base") as Sprite2D).texture == candy.get_layer(whale.creature_id, CreatureTextures.LAYER_BASE), "the stage draws the selected set")
	screen.action_button().pressed.emit()
	assert_eq(screen.rules().equipped(SETS), CANDY, "Candy Shore is equipped")
	screen.select_category(POOLS)
	var drawn: Texture2D = null
	var expected: Texture2D = null
	var equipped: CreatureTextures = SkinTextures.equipped(_economy.store)
	for piece: PieceVisual in screen.preview().pool_pieces():
		if piece.size > 0:
			drawn = (piece.get_node("Squash/Base") as Sprite2D).texture
			expected = equipped.get_layer(piece.creature_id, CreatureTextures.LAYER_BASE)
			break
	assert_true(drawn != null and drawn == expected, "the pool's pieces are drawn in the equipped set")
	return _stop()


# --- R7: tabs ----------------------------------------------------------------------------------------

func test_r7_the_selected_tab_alone_is_gold_with_the_full_size_icon() -> bool:
	await _start(0)
	var screen: SkinsScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	var icons: Array[String] = ["tab_creatures.png", "tab_pools.png", "tab_effects.png"]
	var names: Array[String] = ["Creatures", "Pools", "Effects"]
	assert_eq(screen.current_category(), SETS, "the first tab on opening")
	for selected: int in range(3):
		screen.chip_buttons()[selected].pressed.emit()
		await tree().process_frame
		for index: int in range(3):
			var button: Button = screen.chip_buttons()[index]
			var on: bool = index == selected
			var style: StyleBoxTexture = button.get_theme_stylebox("pressed" if button.button_pressed else "normal") as StyleBoxTexture
			assert_eq(button.button_pressed, on, "tab %d pressed only when selected" % index)
			assert_true(style != null and style.texture.resource_path.ends_with("tab_plate_on.png" if on else "tab_plate.png"), "tab %d draws %s" % [index, "tab_plate_on" if on else "tab_plate"])
			var icon: TextureRect = screen.tab_icon(index)
			assert_true(icon.texture.resource_path == PHASE3_ART + icons[index], "tab %d shows %s" % [index, icons[index]])
			assert_true(_near(icon.scale.x, 1.0 if on else 0.85, 0.001), "tab %d's icon at %s" % [index, "1.0" if on else "0.85"])
			assert_true(_near(icon.size.x, 80.0, 0.5), "the icon box is 80")
			assert_eq(button.tooltip_text, names[index], "the name is the tooltip")
			assert_eq(button.text, "", "icon only")
	return _stop()


# --- R8, R9: the cards ---------------------------------------------------------------------------

func test_r8_each_card_state_shows_its_plate_corner_and_state_line() -> bool:
	await _start(800)
	var screen: SkinsScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	screen.select_category(SETS)
	var classic: SkinCard = screen.card_for("cs_classic")
	assert_true(classic.plate() == SkinCard.PLATE_SELECTED, "Equipped and selected: card_plate_selected")
	assert_true(classic.seal_visible() and classic.state_icon_texture() == SkinCard.EQUIPPED_ART and classic.state_text() == "Equipped", "Equipped: the seal and badge_equipped + Equipped")
	var seal: Rect2 = _local(classic, classic.seal())
	assert_true(_near(seal.size.x, 64.0, 0.5) and _near(seal.end.x, 226.0, 0.5) and _near(seal.position.y, 6.0, 0.5), "the seal is 64 at the top right, 6 in (%s)" % seal)
	var candy: SkinCard = screen.card_for(CANDY)
	assert_true(candy.plate() == SkinCard.PLATE and not candy.seal_visible() and candy.coin_visible() and candy.state_text() == "800" and candy.price_colour() == UiTokens.NAVY, "For sale: card_plate, coin + 800 in navy")
	assert_true(_near(candy.picture_alpha(), 1.0, 0.001), "For sale: the full picture")
	_economy.store.coins = 799
	screen.select_category(SETS)
	candy = screen.card_for(CANDY)
	assert_true(candy.plate() == SkinCard.PLATE_LOCKED and _near(candy.picture_alpha(), 0.78, 0.001) and candy.coin_visible() and candy.price_colour() == UiTokens.COIN_SHORT, "Can't afford: the hatched plate, 0.78 alpha, the price in COIN_SHORT")
	# Owned and New.
	_economy.store.own_all_skins()
	_economy.store.unlock_all_earned_skins()
	_economy.store.save()
	_ui.close_skins()
	screen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	screen.select_category(SETS)
	var neon: SkinCard = screen.card_for(NEON)
	assert_true(neon.plate() == SkinCard.PLATE and not neon.seal_visible() and neon.state_icon_texture() == SkinCard.OWNED_ART and neon.state_text() == "Owned", "Owned: badge_owned + Owned, no seal")
	screen.select_category(EFFECTS)
	var pearl: SkinCard = screen.card_for(PEARL)
	if pearl != null:
		assert_true(pearl.new_mark_visible() and pearl.state_text() == "Owned", "New: badge_new and Owned")
		var ribbon: Rect2 = _local(pearl, pearl.new_mark())
		assert_true(_near(ribbon.position.x, 8.0, 0.5) and _near(ribbon.position.y, 8.0, 0.5) and _near(ribbon.size.x, 96.0, 0.5) and _near(ribbon.size.y, 40.0, 0.5), "badge_new is a 96 x 40 box at the top left, 8 in (%s)" % ribbon)
		pearl.pressed.emit()
		assert_true(not screen.card_for(PEARL).new_mark_visible(), "the ribbon clears once selected")
	return _stop()


func test_r8_a_locked_earned_card_shows_the_silhouette_lock_chip_and_condition() -> bool:
	await _start(99999)
	var screen: SkinsScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	screen.select_category(EFFECTS)
	var card: SkinCard = screen.card_for(PEARL)
	if card == null:
		assert_true(not screen.rules().catalog.has_art(PEARL), "its card is missing only because its art is")
		return _stop()
	assert_true(card.plate() == SkinCard.PLATE_LOCKED and card.is_silhouette() and card.lock_visible(), "card_plate_locked, the silhouette, the lock")
	assert_eq(card.progress_text(), "0 / 11", "the book_chip reads 0 / 11")
	var chip: Rect2 = _local(card, card.progress_chip())
	assert_true(_near(chip.position.x, 12.0, 0.5) and _near(chip.position.y, 12.0, 0.5) and _near(chip.size.x, 112.0, 0.5) and _near(chip.size.y, 36.0, 0.5), "the chip is 112 x 36 at (12, 12) (%s)" % chip)
	var lock: Rect2 = _local(card, card.lock_plate())
	assert_true(_near(lock.position.x, 146.0, 0.5) and _near(lock.position.y, 80.0, 0.5) and _near(lock.size.x, 68.0, 0.5), "the lock plate is 68 at (146, 80) (%s)" % lock)
	assert_eq(card.condition_text(), "Finish the Ocean Book", "the condition")
	assert_true(not card.seal_visible() and not card.new_mark_visible(), "no seal and no ribbon with the lock")
	card.pressed.emit()
	assert_true(card.selection_outline_visible() and card.plate() == SkinCard.PLATE_LOCKED, "selected: the gold outline over the hatched plate")
	return _stop()


func test_r9_exactly_one_card_shows_the_selected_look_and_a_tap_only_selects() -> bool:
	await _start(799)
	_economy.store.save()
	var screen: SkinsScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	for category: String in [SETS, POOLS, EFFECTS]:
		screen.select_category(category)
		for target: SkinCard in screen.cards().duplicate():
			var target_id: String = target.skin_id
			screen.card_for(target_id).pressed.emit()
			var selected: int = 0
			for card: SkinCard in screen.cards():
				selected += int(card.shows_selected())
				if card.shows_selected():
					assert_eq(card.skin_id, screen.preview().shown_id(), "the selected card is the stage's")
			assert_eq(selected, 1, "exactly one card looks selected (%s)" % target_id)
			# No card carries two of the seal, the ribbon and the lock.
			for card: SkinCard in screen.cards():
				assert_true(int(card.seal_visible()) + int(card.new_mark_visible()) + int(card.lock_visible()) <= 1, "%s shows one corner at most" % card.skin_id)
	assert_eq(_economy.coins(), 799, "a tap on a card buys nothing")
	return _stop()


# --- R10: the action button ------------------------------------------------------------------------

func test_r10_the_action_button_state_table_of_part_5() -> bool:
	await _start(800)
	var screen: SkinsScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	var action: SkinActionButton = screen.action_button()
	# Equipped: cream, badge_equipped, disabled, full alpha.
	assert_eq(action.action, Skins.Action.EQUIPPED, "Classic is equipped")
	assert_true(action.plate().texture.resource_path.ends_with("phase2/panel_cream.png") and action.disabled and action.icon_texture() == SkinActionButton.EQUIPPED_ICON, "Equipped: panel_cream, badge_equipped, disabled")
	assert_true(_near(action.plate().modulate.a, 1.0, 0.001) and _near(action.modulate.a, 1.0, 0.001) and _near(action.word_label().modulate.a, 1.0, 0.001), "a done state at full alpha")
	assert_true(not action.is_gold(), "not gold")
	# Buy: gold, the coin, pressable.
	_select(screen, SETS, CANDY)
	assert_true(action.plate().texture.resource_path.ends_with("home/home_play.png") and action.is_gold() and not action.disabled and action.icon_texture() == SkinActionButton.COIN_ICON, "Buy: home_play, the coin, pressable")
	assert_eq(action.text, "Buy  800", "Buy and the price")
	# Can't afford: the hatched plate, the coin, COIN_SHORT, pressable; a tap explains.
	_economy.store.coins = 799
	_select(screen, SETS, CANDY)
	assert_true(action.plate().texture.resource_path.ends_with("phase2/card_plate_locked.png") and action.is_cant_afford() and not action.disabled and action.price_colour() == UiTokens.COIN_SHORT, "Can't afford: card_plate_locked, COIN_SHORT, pressable")
	assert_true(not action.is_gold(), "not gold")
	action.pressed.emit()
	assert_eq(screen.last_message(), "Not enough coins", "the toast")
	assert_true(screen.is_pill_shaking(), "the pill shakes")
	assert_eq(_economy.coins(), 799, "nothing spent")
	# Locked: hatched, the lock, disabled, the condition.
	screen.select_category(EFFECTS)
	if screen.card_for(PEARL) != null:
		assert_eq(screen.rules().action_for(PEARL), Skins.Action.LOCKED, "Pearl Shimmer is locked")
		screen.card_for(PEARL).pressed.emit()
		assert_true(action.plate().texture.resource_path.ends_with("phase2/card_plate_locked.png") and action.disabled and action.icon_texture() == SkinActionButton.LOCK_ICON, "Locked: card_plate_locked, state_lock, disabled")
		assert_true(action.text.length() <= 24 and action.text == screen.rules().catalog.unlock_text(PEARL), "the condition, 24 characters at most")
		assert_true(not action.is_gold(), "not gold")
	# Equip: gold.
	_economy.store.own_all_skins()
	_select(screen, SETS, NEON)
	assert_true(action.plate().texture.resource_path.ends_with("home/home_play.png") and action.is_gold() and action.text == "Equip", "Equip: home_play")
	# Equip and Buy are the only gold controls of the screen.
	for node: Node in screen.find_children("*", "NinePatchRect", true, false):
		var patch: NinePatchRect = node as NinePatchRect
		if patch.texture != null and patch.texture.resource_path.ends_with("home_play.png"):
			assert_true(patch.get_parent() == action and action.is_gold(), "home_play only on the action while it is Equip or Buy")
	return _stop()


# --- R11: text sizes and contrast -----------------------------------------------------------------

func _luminance(colour: Color) -> float:
	var channels: Array[float] = []
	for value: float in [colour.r, colour.g, colour.b]:
		channels.append(value / 12.92 if value <= 0.03928 else pow((value + 0.055) / 1.055, 2.4))
	return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2]


func _contrast(a: Color, b: Color) -> float:
	var la: float = _luminance(a)
	var lb: float = _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func test_r11_no_text_on_the_screen_is_under_24_px_and_coin_short_reads_on_cream() -> bool:
	await _start(799)
	_economy.store.unlock_all_earned_skins()
	_economy.store.save()
	var screen: SkinsScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	for category: String in [SETS, POOLS, EFFECTS]:
		screen.select_category(category)
		for card: SkinCard in screen.cards():
			card.pressed.emit()
			await tree().process_frame
			for node: Node in screen.find_children("*", "Label", true, false):
				var label: Label = node as Label
				if label.is_visible_in_tree() and not label.text.is_empty():
					assert_true(label.get_theme_font_size("font_size") >= 24, "%s (%s) is at least 24 px" % [label.name, label.text])
	assert_true(_contrast(UiTokens.COIN_SHORT, UiTokens.CREAM) >= 4.5, "COIN_SHORT on cream is at least 4.5 : 1 (%s)" % _contrast(UiTokens.COIN_SHORT, UiTokens.CREAM))
	assert_true(_contrast(UiTokens.NAVY, UiTokens.CREAM) >= 7.0, "navy on cream")
	return _stop()


# --- R27: motion -----------------------------------------------------------------------------------

func test_r27_select_bounce_seal_pop_and_sparkles() -> bool:
	await _start(800)
	var screen: SkinsScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	screen.set_reduce_motion(false)
	screen.select_category(SETS)
	var candy: SkinCard = screen.card_for(CANDY)
	candy.pressed.emit()
	assert_true(candy.is_bouncing(), "the selected card bounces")
	var peak: float = 1.0
	var started: int = Time.get_ticks_msec()
	while candy.is_bouncing() and Time.get_ticks_msec() - started < 1000:
		await tree().process_frame
		peak = maxf(peak, candy.scale.x)
	var took: float = float(Time.get_ticks_msec() - started) / 1000.0
	assert_true(peak > 1.02 and peak <= 1.0601, "it scales up to 1.06 (%s)" % peak)
	assert_true(took <= 0.15 + 0.1 and _near(candy.scale.x, 1.0, 0.001), "and back to 1.0 within 0.15 s (%s s)" % took)
	# Buy: the seal pops on the new card, the old one fades, 8 sparkles leave the card.
	var classic: SkinCard = screen.card_for("cs_classic")
	screen.action_button().pressed.emit()
	candy = screen.card_for(CANDY)
	assert_true(candy.is_seal_moving() and candy.seal().scale.x < 0.5, "the new seal pops from 0")
	assert_true(classic.is_seal_moving() and classic.seal_visible(), "the old seal fades out")
	assert_eq(screen.sparkles().size(), 8, "8 sparkles")
	var most: int = 0
	started = Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < 700:
		await tree().process_frame
		most = maxi(most, screen.sparkles().size())
	assert_true(most <= 16, "at most 16 particle nodes at a time")
	assert_true(screen.sparkles().is_empty(), "the sparkles are gone within 0.6 s")
	assert_true(not candy.is_seal_moving() and _near(candy.seal().scale.x, 1.0, 0.001) and candy.seal_visible(), "the seal settles at 1.0")
	assert_true(not classic.seal_visible(), "the old seal is gone")
	# Reduce Motion: no bounce, no pop, no sparkle.
	_economy.store.own_all_skins()
	screen.set_reduce_motion(true)
	screen.select_category(SETS)
	var neon: SkinCard = screen.card_for(NEON)
	neon.pressed.emit()
	assert_true(not neon.is_bouncing(), "Reduce Motion: no bounce")
	screen.action_button().pressed.emit()
	assert_true(not screen.card_for(NEON).is_seal_moving() and screen.sparkles().is_empty(), "Reduce Motion: no pop, no sparkle")
	screen.set_reduce_motion(false)
	return _stop()


## Board 2026-12-24 (SOU-264): a frame that loads a skin's pictures (50 to 80 ms headless, more on a phone) must not
## eat the select bounce, the seal's pop or the sparkles. A 200 ms stall in the frame of the press: all are still
## seen whole.
func test_r27_a_stall_in_the_frame_of_the_press_does_not_eat_the_bounce_the_pop_or_the_sparkles() -> bool:
	await _start(800)
	var screen: SkinsScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	screen.set_reduce_motion(false)
	screen.select_category(SETS)
	await tree().process_frame
	var candy: SkinCard = screen.card_for(CANDY)
	candy.pressed.emit()
	OS.delay_msec(200)
	assert_true(candy.is_bouncing(), "bouncing from the press on")
	assert_true(_near(candy.scale.x, 1.0, 0.001), "not started in the frame of the press")
	var peak: float = 1.0
	var started: int = Time.get_ticks_msec()
	while candy.is_bouncing() and Time.get_ticks_msec() - started < 1000:
		await tree().process_frame
		peak = maxf(peak, candy.scale.x)
	assert_true(peak > 1.05 and peak <= 1.0601, "after a 200 ms stall it still scales up to 1.06 (%s)" % peak)
	assert_true(_near(candy.scale.x, 1.0, 0.001), "and back to 1.0")
	# Buy, with the same stall: the seal still pops to its peak and the sparkles start from the card.
	screen.action_button().pressed.emit()
	OS.delay_msec(200)
	candy = screen.card_for(CANDY)
	assert_true(candy.is_seal_moving() and candy.seal().scale.x < 0.01, "the seal has not started in the frame of the purchase")
	assert_eq(screen.sparkles().size(), 8, "8 sparkles")
	var seal_peak: float = 0.0
	var first_alpha: float = -1.0
	started = Time.get_ticks_msec()
	while candy.is_seal_moving() and Time.get_ticks_msec() - started < 1000:
		await tree().process_frame
		seal_peak = maxf(seal_peak, candy.seal().scale.x)
		if first_alpha < 0.0 and not screen.sparkles().is_empty() and screen.sparkles()[0].modulate.a < 1.0:
			first_alpha = screen.sparkles()[0].modulate.a
	assert_true(seal_peak > 1.1 and seal_peak <= SkinsTokens.SEAL_POP_PEAK + 0.001, "after a 200 ms stall the seal still pops to 1.15 (%s)" % seal_peak)
	# (A linear fade over 0.5 s: a step of at most 1/30 s leaves 0.93 or more; the stall's would leave about 0.57.)
	assert_true(first_alpha > 0.9, "the sparkles' first step is a short one, not the stall (alpha %s)" % first_alpha)
	started = Time.get_ticks_msec()
	while not screen.sparkles().is_empty() and Time.get_ticks_msec() - started < 1000:
		await tree().process_frame
	assert_true(screen.sparkles().is_empty(), "the sparkles still end")
	return _stop()


# --- R29: nothing moves while the screen is hidden --------------------------------------------------

func test_r29_after_close_no_looping_tween_runs_and_the_stage_does_not_process() -> bool:
	await _start(800)
	var screen: SkinsScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	screen.set_reduce_motion(false)
	await tree().process_frame
	var stage: SkinPreview = screen.preview()
	assert_true(stage.is_light_moving() and screen.backdrop().is_moving() and stage.is_bobbing(), "open: the light, the rays and the bob run")
	assert_true(stage.ladder_views()[3].can_process(), "open: the creatures blink")
	var loops: Array[Tween] = screen.looping_tweens()
	assert_true(loops.size() >= 4, "the rays' and the light's loops")
	_select(screen, SETS, CANDY)
	screen.action_button().pressed.emit()
	var card: SkinCard = screen.card_for(CANDY)
	var card_tweens: Array[Tween] = card.tweens()
	_ui.close_skins()
	await tree().process_frame
	for tween: Tween in loops + card_tweens:
		assert_true(not tween.is_valid(), "after close no tween of the screen is valid")
	assert_true(screen.sparkles().is_empty(), "no sparkle left")
	assert_true(not stage.is_light_moving() and not screen.backdrop().is_moving(), "the light and the rays stand still")
	assert_true(not stage.can_process() and not stage.is_bobbing(), "the stage does not process")
	assert_true(not stage.is_replaying(), "no effect replay")
	_ui.open_skins()
	await step_physics(4)
	screen.set_reduce_motion(false)
	await tree().process_frame
	assert_true(stage.is_light_moving() and screen.backdrop().is_moving() and stage.is_bobbing(), "after open the ambient motion runs again")
	screen.set_reduce_motion(true)
	await tree().process_frame
	assert_true(not stage.is_light_moving() and not screen.backdrop().is_moving() and not stage.is_bobbing(), "Reduce Motion: no light, no rays, no bob")
	screen.set_reduce_motion(false)
	return _stop()


# --- R31: art ----------------------------------------------------------------------------------------

func test_r31_the_old_skins_art_is_gone_and_the_phase_art_fits_its_budget() -> bool:
	for path: String in ["res://scripts/ui/skins/skins_screen.gd", "res://scripts/ui/skins/skin_card.gd", "res://scripts/ui/skins/skin_action_button.gd", "res://scripts/ui/skins/skin_preview.gd", "res://scenes/ui/skins/skins.tscn"]:
		var source: String = FileAccess.get_file_as_string(path)
		for old: String in ["m6/chip_", "card_equipped_ring", "card_equipped_check", "OceanBackground", "ocean_background"]:
			assert_true(not source.contains(old), "%s no longer uses %s" % [path.get_file(), old])
	var total: int = 0
	for file_name: String in DirAccess.get_files_at(PHASE3_ART):
		if not file_name.ends_with(".png"):
			continue
		var path: String = PHASE3_ART + file_name
		total += FileAccess.get_file_as_bytes(path).size()
		var texture: Texture2D = load(path) as Texture2D
		assert_true(texture != null and texture.get_width() <= 2048 and texture.get_height() <= 2048, "%s is at most 2048 px a side" % file_name)
	assert_true(total <= 4 * 1024 * 1024, "the phase's art is at most 4 MB on disk (%d bytes)" % total)
	return true


# --- The render tool -------------------------------------------------------------------------------

## A `--script` main script is compiled before the autoloads exist, so the render tool must
## not name UiRoot or a screen class as a type; it must load, and its renderer builds and
## checks two cases headless (no picture is read or written).
func test_the_render_tool_loads_names_no_screen_class_and_builds_its_cases() -> bool:
	var path: String = "res://tools/render_phase3.gd"
	var source: String = FileAccess.get_file_as_string(path)
	assert_true(not source.is_empty(), "the tool is there")
	var code: String = ""
	for line: String in source.split("\n"):
		var cut: int = line.find("#")
		code += (line if cut < 0 else line.substr(0, cut)) + "\n"
	for name: String in ["UiRoot", "SkinsScreen", "SkinPreview", "SkinCard", "SkinActionButton", "MainMenuScreen", "MenuOceanLife"]:
		assert_true(not code.contains(name), "the tool's code does not name %s" % name)
	assert_true(code.contains("--audio-driver Dummy") or source.contains("--audio-driver Dummy"), "the run command is muted")
	var script: GDScript = load(path) as GDScript
	assert_true(script != null and script.can_instantiate(), "the tool's script loads")
	var renderer_script: GDScript = null
	if script != null:
		renderer_script = script.get_script_constant_map().get("Renderer") as GDScript
	assert_true(renderer_script != null, "the tool has its Renderer")
	if renderer_script != null:
		var renderer: Object = renderer_script.new()
		renderer.set("capture", false)
		var only: Array[Vector2i] = [Vector2i(1080, 1920)]
		renderer.set("sizes", only)
		var cases: Array[String] = ["creatures", "locked"]
		renderer.set("cases", cases)
		await renderer.call("render_all", tree().root)
		assert_eq(int(renderer.get("failures")), 0, "the tool's checks pass headless")
		assert_eq((renderer.get("written") as Array).size(), 4, "two cases at one size, without and with insets")
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
