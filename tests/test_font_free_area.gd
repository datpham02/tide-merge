extends TestCase
## SOU-269 (Board on PR #159): with Baloo 2 a word keeps a clear gap to the FREE area of
## its plate, not only to the plate's outer rectangle. Measured on the drawn ink of the
## text (the white glyphs with their navy outline), at 1080 wide (design pixels):
## - a banner title keeps 12 px each side to the free area of its art: on `banner_wood`
##   between the two nail bars, on `banner_blue` / `banner_gold` inside the ribbon's
##   outline; every title each banner shows is checked ("Not this time" was over the bars);
## - a screen title on `title_ribbon` keeps 12 px each side to the two stars;
## - every Skins card name (all three tabs) and every Aquarium card name keeps 10 px each
##   side inside the card's inner border, the cream area x 15 to 217 of the 232 card
##   ("Candy Shore" touched it).
## The free areas are measured on the art's pixels (the dark outline along the text row):
## banner_wood 720 x 160: bars x 116..141 and 578..603, free x 142..577;
## banner_blue / banner_gold 720 x 160: outline x 93..98 and 621..626, free x 99..620;
## title_ribbon 728 x 180: stars end at x 136 and start at x 591, free x 137..590.
## Each measured gap is printed ("GAP ...") for art_src/review/SOU-269/text_checks.txt.

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const WOOD_FREE: Vector2 = Vector2(142.0, 578.0)
const RIBBON_FREE: Vector2 = Vector2(99.0, 621.0)
const STARS_FREE: Vector2 = Vector2(137.0, 591.0)
const BANNER_FILE: Vector2 = Vector2(720.0, 160.0)
const THEME: Theme = preload("res://assets/ui/theme.tres")
const TITLE_RIBBON_ART: Texture2D = preload("res://assets/ui/art/phase2/title_ribbon.png")
const TITLE_GAP: float = 12.0
const CARD_GAP: float = 10.0
## The card plate's cream area (Phase 2 art README), in the card's coordinates.
const CARD_INNER: Vector2 = Vector2(15.0, 217.0)
const BANNER_TITLES: Dictionary = {
	TitleBanner.Kind.WOOD: ["Not this time", "Paused"],
	TitleBanner.Kind.BLUE: ["Game Over", "Level 40", "Map 40"],
	TitleBanner.Kind.GOLD: ["Level clear", "Climb complete", "Daily clear", "Event clear"],
}

var SETTINGS_PATH: String = unique_user_path("test_font_free_area_settings.cfg")
var PROGRESS_PATH: String = unique_user_path("test_font_free_area_progress.cfg")

var _ui: UiRoot = null
var _economy: Economy = null
var _original_size: Vector2i = Vector2i.ZERO


func _remove_files() -> void:
	for path: String in [SETTINGS_PATH, PROGRESS_PATH, PROGRESS_PATH + ".bak", PROGRESS_PATH + ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _start() -> void:
	_remove_files()
	var stub: LeaderboardServiceStub = LeaderboardServiceStub.new()
	stub.set_mode(LeaderboardServiceStub.Mode.SIGNED_IN)
	LeaderboardService.set_shared(stub)
	var balance: Balance = Balance.load_default()
	_economy = Economy.new(ProgressStore.load_from(balance, PROGRESS_PATH), balance)
	_economy.grant_start_inventory()
	_economy.store.coins = 12480
	# The Climb cleared to 6-1 with three stars, so the Events tab is open.
	_economy.store.unlocked = 26
	var ids: Array[String] = LevelBook.load_default().ids()
	for index: int in range(25):
		_economy.store.level_stars[ids[index]] = 7
	_economy.store.save()
	_ui = (load(UI_SCENE) as PackedScene).instantiate() as UiRoot
	_ui.setup(SettingsStore.load_from(SETTINGS_PATH), null, _economy)
	_original_size = tree().root.size
	tree().root.add_child(_ui)
	tree().root.size = Vector2i(1080, 1920)
	await step_physics(4)
	_ui.show_menu(0, false)
	await _settle()


func _stop() -> void:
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


func _settle() -> void:
	await step_physics(30)
	await tree().process_frame
	await tree().process_frame


## The x span (global) of the drawn ink of a one-line label: every glyph's bitmap with
## the label's outline, laid out as the label lays it out (centred in its content box).
static func ink_x(label: Label) -> Vector2:
	var font: Font = label.get_theme_font("font")
	var font_size: int = label.get_theme_font_size("font_size")
	var outline: int = label.get_theme_constant("outline_size")
	var line: TextLine = TextLine.new()
	line.add_string(label.text, font, font_size)
	var box: StyleBox = label.get_theme_stylebox("normal")
	var left: float = box.get_margin(SIDE_LEFT) if box != null else 0.0
	var right: float = box.get_margin(SIDE_RIGHT) if box != null else 0.0
	var room: float = label.size.x - left - right
	var x: float = left
	match label.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER:
			x += (room - line.get_size().x) * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT:
			x += room - line.get_size().x
	var ts: TextServer = TextServerManager.get_primary_interface()
	var lo: float = INF
	var hi: float = -INF
	var pen: float = x
	for glyph: Dictionary in ts.shaped_text_get_glyphs(line.get_rid()):
		var rid: RID = glyph.get("font_rid", RID())
		var index: int = int(glyph.get("index", 0))
		var key: Vector2i = Vector2i(int(glyph.get("font_size", font_size)), outline)
		for _r: int in int(glyph.get("repeat", 1)):
			if rid.is_valid() and index != 0:
				ts.font_render_glyph(rid, key, index)
				var size: Vector2 = ts.font_get_glyph_size(rid, key, index)
				if size.x > 0.0:
					var start: float = pen + (glyph.get("offset", Vector2.ZERO) as Vector2).x + ts.font_get_glyph_offset(rid, key, index).x
					lo = minf(lo, start)
					hi = maxf(hi, start + size.x)
			pen += float(glyph.get("advance", 0.0))
	var xf: Transform2D = label.get_global_transform()
	return Vector2((xf * Vector2(lo, 0.0)).x, (xf * Vector2(hi, 0.0)).x)


## The picture's drawn rectangle (global) in a TextureRect.
static func drawn_rect(art: TextureRect) -> Rect2:
	var size: Vector2 = art.size
	var file: Vector2 = art.texture.get_size()
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	if art.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED or art.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT:
		var factor: float = minf(size.x / file.x, size.y / file.y)
		var drawn: Vector2 = file * factor
		var at: Vector2 = (size - drawn) * 0.5 if art.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED else Vector2.ZERO
		rect = Rect2(at, drawn)
	var xf: Transform2D = art.get_global_transform()
	return Rect2(xf * rect.position, rect.size * xf.get_scale())


## The free span (global x) of `free` (file pixels) in the art as drawn.
static func free_span(art: TextureRect, free: Vector2) -> Vector2:
	var rect: Rect2 = drawn_rect(art)
	var factor: float = rect.size.x / art.texture.get_size().x
	return Vector2(rect.position.x + free.x * factor, rect.position.x + free.y * factor)


func _gaps(tag: String, ink: Vector2, free: Vector2, need: float) -> void:
	var gap_l: float = ink.x - free.x
	var gap_r: float = free.y - ink.y
	print("GAP %s | ink x %.1f..%.1f | free x %.1f..%.1f | left %.1f right %.1f (need %d)" % [tag, ink.x, ink.y, free.x, free.y, gap_l, gap_r, int(need)])
	assert_true(gap_l >= need and gap_r >= need,
			"%s: %.1f / %.1f px to the free area, at least %d each side" % [tag, gap_l, gap_r, int(need)])


## Each banner gets the game's theme (font and sizes), as the screens give it.
func test_every_banner_title_keeps_12_px_to_the_free_area_of_its_art() -> bool:
	for kind: int in BANNER_TITLES:
		for title: String in BANNER_TITLES[kind]:
			var banner: TitleBanner = TitleBanner.new()
			banner.theme = THEME
			tree().root.add_child(banner)
			banner.size = BANNER_FILE
			banner.kind = kind as TitleBanner.Kind
			banner.title = title
			await tree().process_frame
			var art: TextureRect = banner.get_node("Art") as TextureRect
			var free: Vector2 = free_span(art, WOOD_FREE if kind == TitleBanner.Kind.WOOD else RIBBON_FREE)
			_gaps("banner %s '%s' size %d" % [TitleBanner.Kind.keys()[kind], title, banner.font_size()],
					ink_x(banner.title_label()), free, TITLE_GAP)
			tree().root.remove_child(banner)
			banner.free()
	return true


## The real Not this time board on the level fail screen.
func test_level_fail_title_stands_between_the_nail_bars_with_12_px() -> bool:
	await _start()
	_ui.hide_menu_for_play()
	await _settle()
	_ui.level_fail_screen.show_fail("out_of_drops", "score", 410, 460)
	await _settle()
	var banner: TitleBanner = _ui.level_fail_screen.banner()
	assert_eq(banner.title, "Not this time", "the fail title")
	var art: TextureRect = banner.get_node("Art") as TextureRect
	_gaps("level_fail '%s' size %d" % [banner.title, banner.font_size()], ink_x(banner.title_label()), free_span(art, WOOD_FREE), TITLE_GAP)
	_ui.level_fail_screen.close()
	await _settle()
	await _stop()
	return true


func _name_label(card: Control) -> Label:
	return card.find_child("Name", true, false) as Label


func _card_inner(card: Control) -> Vector2:
	var xf: Transform2D = card.get_global_transform()
	return Vector2((xf * Vector2(CARD_INNER.x, 0.0)).x, (xf * Vector2(CARD_INNER.y, 0.0)).x)


func test_every_skins_card_name_keeps_10_px_inside_the_inner_border() -> bool:
	await _start()
	_ui.open_skins()
	await _settle()
	var screen: SkinsScreen = _ui.skins_screen
	var seen: int = 0
	for category: String in [SkinCatalog.CATEGORY_CREATURE_SET, SkinCatalog.CATEGORY_POOL_THEME, SkinCatalog.CATEGORY_MERGE_EFFECT]:
		screen.select_category(category)
		await _settle()
		for card: SkinCard in screen.cards():
			# Measured at rest: a bounce scales the card about its pivot.
			card.stop_motion()
			card.scale = Vector2.ONE
			var label: Label = _name_label(card)
			_gaps("skins card '%s' size %d" % [label.text, label.get_theme_font_size("font_size")], ink_x(label), _card_inner(card), CARD_GAP)
			seen += 1
	assert_true(seen >= 10, "Skins cards checked: %d" % seen)
	_ui.close_skins()
	await _settle()
	await _stop()
	return true


## The lines a card's name is drawn on: the whole name on a one-line tab, else the name
## wrapped at spaces into the label's width (as its word wrap does).
func _name_lines(card: DecorCard, label: Label) -> PackedStringArray:
	if card.name_lines == 1:
		return [label.text]
	var font: Font = label.get_theme_font("font")
	var font_size: int = label.get_theme_font_size("font_size")
	var result: PackedStringArray = []
	var current: String = ""
	for word: String in label.text.split(" ", false):
		if current.is_empty():
			current = word
		elif font.get_string_size(current + " " + word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x <= label.size.x:
			current += " " + word
		else:
			result.append(current)
			current = word
	if not current.is_empty():
		result.append(current)
	return result


func test_every_aquarium_card_name_keeps_10_px_inside_the_inner_border() -> bool:
	await _start()
	_ui.open_aquarium()
	await _settle()
	var screen: AquariumScreen = _ui.aquarium_screen
	var seen: int = 0
	for index: int in screen.tab_buttons().size():
		screen.select_tab(index)
		await _settle()
		for card: DecorCard in screen.cards():
			card.scale = Vector2.ONE
			var label: Label = _name_label(card)
			# SOU-273: a tab of long names draws them on up to two lines; each line is checked.
			var whole: String = label.text
			for line_text: String in _name_lines(card, label):
				label.text = line_text
				_gaps("aquarium card '%s' size %d" % [line_text, label.get_theme_font_size("font_size")], ink_x(label), _card_inner(card), CARD_GAP)
			label.text = whole
			seen += 1
	assert_true(seen >= 6, "Aquarium cards checked: %d" % seen)
	_ui.close_aquarium()
	await _settle()
	await _stop()
	return true


## The ribbon's title: a visible label inside the `title_ribbon` picture or next to it
## (same parent), centred on the picture (a list row scrolled under the header is not).
func _ribbon_titles(root: Node, out: Array) -> void:
	for art: TextureRect in _visible_ribbons(root):
		var rect: Rect2 = drawn_rect(art)
		for label: Label in _visible_labels(art.get_parent()):
			var own: bool = art.is_ancestor_of(label) or label.get_parent() == art.get_parent()
			if own and not label.text.is_empty() and rect.has_point(label.get_global_rect().get_center()):
				out.append([art, label])


func _visible_ribbons(node: Node) -> Array[TextureRect]:
	var found: Array[TextureRect] = []
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return found
	if node is TextureRect and (node as TextureRect).texture == TITLE_RIBBON_ART:
		found.append(node as TextureRect)
	for child: Node in node.get_children():
		found.append_array(_visible_ribbons(child))
	return found


func _visible_labels(node: Node) -> Array[Label]:
	var found: Array[Label] = []
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return found
	if node is Label:
		found.append(node as Label)
	for child: Node in node.get_children():
		found.append_array(_visible_labels(child))
	return found


func _check_ribbons(tag: String, screen: Node) -> int:
	var pairs: Array = []
	_ribbon_titles(screen, pairs)
	for pair: Array in pairs:
		var label: Label = pair[1]
		_gaps("%s ribbon '%s' size %d" % [tag, label.text, label.get_theme_font_size("font_size")], ink_x(label), free_span(pair[0], STARS_FREE), TITLE_GAP)
	return pairs.size()


func test_every_screen_title_keeps_12_px_to_the_stars_of_its_ribbon() -> bool:
	await _start()
	var checked: int = 0
	_ui.open_settings_from_menu()
	await _settle()
	checked += _check_ribbons("settings", _ui.settings_screen)
	_ui.close_settings()
	await _settle()
	_ui.open_shop_from_menu()
	await _settle()
	checked += _check_ribbons("shop", _ui.shop_screen)
	_ui.close_shop()
	await _settle()
	_ui.open_book()
	await _settle()
	checked += _check_ribbons("book", _ui.book_screen)
	_ui.close_book()
	await _settle()
	_ui.open_aquarium()
	await _settle()
	checked += _check_ribbons("aquarium", _ui.aquarium_screen)
	_ui.close_aquarium()
	await _settle()
	_ui.open_skins()
	await _settle()
	checked += _check_ribbons("skins", _ui.skins_screen)
	_ui.close_skins()
	await _settle()
	_ui.open_ranking()
	await _settle()
	await step_physics(60)
	checked += _check_ribbons("ranking", _ui.ranking_screen)
	_ui.close_ranking()
	await _settle()
	_ui.open_levels()
	await _settle()
	checked += _check_ribbons("levels", _ui.level_map_screen)
	_ui.level_map_screen.show_tab(LevelMapScreen.Tab.EVENTS)
	await _settle()
	checked += _check_ribbons("events", _ui.level_map_screen)
	_ui.level_map_screen.show_tab(LevelMapScreen.Tab.CLIMB)
	_ui.close_levels()
	await _settle()
	assert_true(checked >= 8, "screen titles checked: %d" % checked)
	await _stop()
	return true
