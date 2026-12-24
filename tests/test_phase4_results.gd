extends TestCase
## SOU-245: the Phase 4 pilot, Game Over and the level results
## (docs/design/phase4-revamp/phase4-screens.md parts 1.1, 1.2, 2, 3; acceptance C1 to
## C12, C29). The fixed panels and banners at the four sizes with and without insets
## (C1, C3), the one gold button and the cream ones 16 apart (C2), the boxes of 2.1 / 3.1 /
## 3.2 and the computed values of 2.2 / 3.3 (C5, C10, C11), the texts, the pill slot, the
## creature without its bubble and the 9-digit score (C6), the Book row (C7), the
## celebration sparkles and Reduce Motion (C8, C12), the banner's text fit (C4), the
## Board's note that labels never touch, and nothing left running after `close()` (C29).
## Rectangles are the real `get_global_rect()` after the pop settled. The screens run
## alone with the m4 ad stub; every save is a per-process test file.

const OVER_SCENE: String = "res://scenes/ui/game_over/game_over.tscn"
const WIN_SCENE: String = "res://scenes/ui/level_result/level_win.tscn"
const FAIL_SCENE: String = "res://scenes/ui/level_result/level_fail.tscn"
const BANNER_SCRIPT: String = "res://scripts/ui/components/title_banner.gd"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]
const INSETS: Array[Vector2] = [Vector2.ZERO, Vector2(120.0, 60.0)]
const DAY: String = "2026-12-07"
const PLAY_ART: String = "res://assets/ui/art/home/home_play.png"
const BACK_ART: String = "res://assets/ui/art/phase2/button_back.png"
const WATCH_PLATE: String = "res://assets/ui/art/phase4/watch_plate.png"
const BANNER_BLUE: String = "res://assets/ui/art/phase4/banner_blue.png"
const BANNER_GOLD: String = "res://assets/ui/art/phase4/banner_gold.png"
const BANNER_WOOD: String = "res://assets/ui/art/phase4/banner_wood.png"

var _progress_path: String = TestCase.unique_user_path("test_phase4_results_progress.cfg")
var _original_size: Vector2i = Vector2i.ZERO
var _nodes: Array[Node] = []
var _stub: AdServiceDebugStub = null


## These sample tweens over process frames (see TestCase.real_time_tests).
func real_time_tests() -> Array[String]:
	return [
		"test_c8_the_celebration_spawns_twelve_sparkles_and_none_under_reduce_motion",
		"test_c12_each_new_star_lands_with_at_most_six_sparkles",
		"test_board_the_score_keeps_16_px_from_its_stars",
	]


## Stands for the game behind an end screen (`Revive.host`).
class FakeHost:
	extends Node
	var eligible: bool = true

	func ad_context(_placement: String) -> Dictionary:
		return {AdOffers.CONTEXT_ELIGIBLE: eligible, AdOffers.CONTEXT_USED: 0}

	func note_ad_offer(_placement: String) -> void:
		pass

	func note_ad_tap(_placement: String) -> void:
		pass

	func end_offer_settled(_drawn: bool) -> void:
		pass

	func grant_ad_reward(_placement: String) -> bool:
		return true


# --- Helpers -----------------------------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))


## The ad stub (an ad loaded unless `available` is false), the shared offers and a host.
func _begin(available: bool = true) -> FakeHost:
	_remove_files()
	_original_size = tree().root.size
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
	store.starter_granted = true
	store.coins = 100
	store.save()
	var economy: Economy = Economy.new(store, balance)
	_stub = AdServiceDebugStub.new()
	_stub.countdown_s = 0.3
	_stub.set_mode(AdServiceDebugStub.Mode.AVAILABLE if available else AdServiceDebugStub.Mode.UNAVAILABLE)
	AdService.set_shared(_stub)
	var offers: AdOffers = AdOffers.new(_stub, economy, balance)
	offers.today_override = DAY
	AdOffers.set_shared(offers)
	var host: FakeHost = FakeHost.new()
	tree().root.add_child(host)
	Revive.host = host
	_nodes.append(host)
	return host


func _add(scene_path: String) -> Node:
	var node: Node = (load(scene_path) as PackedScene).instantiate()
	tree().root.add_child(node)
	_nodes.append(node)
	await _frames(2)
	return node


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
	Revive.host = null
	AdService.set_shared(null)
	AdOffers.set_shared(null)
	_remove_files()
	return true


func _frames(count: int) -> void:
	for _i: int in count:
		await tree().process_frame


## Past the pop (UiMotion.POP_TIME), so the rectangles are final.
func _settle() -> void:
	await tree().create_timer(UiMotion.POP_TIME + 0.16).timeout
	await _frames(2)


func _resize(size: Vector2i, insets: Vector2, screens: Array[UiScreen]) -> void:
	tree().root.size = size
	await _frames(4)
	for screen: UiScreen in screens:
		screen.set_insets(insets.x, insets.y)
	await _frames(2)


func _tag(size: Vector2i, insets: Vector2) -> String:
	return "%dx%d T%d/B%d" % [size.x, size.y, int(insets.x), int(insets.y)]


func _near(actual: float, expected: float, tolerance: float = 2.0) -> bool:
	return absf(actual - expected) <= tolerance


func _rect_near(actual: Rect2, expected: Rect2, tolerance: float = 2.0) -> bool:
	return _near(actual.position.x, expected.position.x, tolerance) and _near(actual.position.y, expected.position.y, tolerance) \
			and _near(actual.size.x, expected.size.x, tolerance) and _near(actual.size.y, expected.size.y, tolerance)


## S_bot = H - B - 56 (part 1).
static func _s_bot(size: Vector2i, insets: Vector2) -> float:
	return float(size.y) - insets.y - 56.0


## A row of the inner column (856 at cx - 428), `y` from p.
static func _row(size: Vector2i, p: float, y: float, height: float, width: float = 856.0) -> Rect2:
	return Rect2(float(size.x) * 0.5 - width * 0.5, p + y, width, height)


func _plate(button: Button) -> String:
	var box: StyleBoxTexture = button.get_theme_stylebox("normal") as StyleBoxTexture
	return box.texture.resource_path if box != null and box.texture != null else ""


## C1: the panel 952 wide at cx - 476, `height` tall, bottom on S_bot; the banner 720 x 160
## centred on cx at p - 80 and inside the viewport; returns p.
func _check_panel(panel: Control, banner: TitleBanner, size: Vector2i, insets: Vector2, height: float, art: String, tag: String) -> float:
	var p: float = _s_bot(size, insets) - height
	var cx: float = float(size.x) * 0.5
	assert_true(_rect_near(panel.get_global_rect(), Rect2(cx - 476.0, p, 952.0, height)), "%s: the panel is 952 x %.0f at (cx - 476, %.0f) (%s)" % [tag, height, p, panel.get_global_rect()])
	var band: Rect2 = banner.get_global_rect()
	assert_true(_rect_near(band, Rect2(cx - 360.0, p - 80.0, 720.0, 160.0)), "%s: the banner is 720 x 160 centred on cx at p - 80 (%s)" % [tag, band])
	assert_true(Rect2(Vector2.ZERO, Vector2(size)).encloses(band), "%s: the banner lies inside the viewport" % tag)
	assert_eq(banner.art().resource_path, art, "%s: the banner's plate" % tag)
	return p


## C2: one gold button (856 x 184), every other cream (856 x 136), 16 apart, the last
## ending 48 above the panel's bottom.
func _check_column(buttons: Array[Button], panel: Rect2, tag: String) -> void:
	var gold: int = 0
	for index: int in buttons.size():
		var button: Button = buttons[index]
		var rect: Rect2 = button.get_global_rect()
		if _plate(button) == PLAY_ART:
			gold += 1
			assert_true(_near(rect.size.x, 856.0) and _near(rect.size.y, 184.0), "%s: %s is 856 x 184 (%s)" % [tag, button.text, rect.size])
		else:
			assert_eq(_plate(button), BACK_ART, "%s: %s is on button_back" % [tag, button.text])
			assert_true(_near(rect.size.x, 856.0) and _near(rect.size.y, 136.0), "%s: %s is 856 x 136 (%s)" % [tag, button.text, rect.size])
		assert_true(_near(rect.get_center().x, panel.get_center().x, 1.0), "%s: %s is centred in the panel" % [tag, button.text])
		if index > 0:
			var gap: float = rect.position.y - buttons[index - 1].get_global_rect().end.y
			assert_true(_near(gap, 16.0, 1.0), "%s: %s is 16 below the button above (%.1f)" % [tag, button.text, gap])
	assert_eq(gold, 1, "%s: exactly one gold button" % tag)
	var last: Rect2 = buttons[buttons.size() - 1].get_global_rect()
	assert_true(_near(panel.end.y - last.end.y, 48.0, 1.0), "%s: the last button ends 48 above the panel's bottom (%.1f)" % [tag, panel.end.y - last.end.y])


## No two rectangles of `named` intersect (C2: a part's table).
func _check_apart(named: Dictionary, tag: String) -> void:
	var names: Array = named.keys()
	for a: int in names.size():
		for b: int in range(a + 1, names.size()):
			var first: Rect2 = named[names[a]]
			var second: Rect2 = named[names[b]]
			assert_true(not first.grow(-0.5).intersects(second.grow(-0.5)), "%s: %s and %s do not intersect (%s, %s)" % [tag, names[a], names[b], first, second])


## The drawn text of `label` (its font's width at its size, centred in the label).
func _text_rect(label: Label) -> Rect2:
	var font: Font = label.get_theme_font("font")
	var font_size: int = label.get_theme_font_size("font_size")
	var text_size: Vector2 = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
	var rect: Rect2 = label.get_global_rect()
	return Rect2(Vector2(rect.get_center().x - text_size.x * 0.5, rect.get_center().y - text_size.y * 0.5), text_size)


# --- Game Over (part 2) ------------------------------------------------------------------------

func test_c1_c2_c5_game_over_panel_banner_and_buttons_at_every_size() -> bool:
	var _host: FakeHost = _begin()
	var over: GameOverScreen = await _add(OVER_SCENE) as GameOverScreen
	over.follow_system_motion = false
	over.reduce_motion = true
	# 2.2 at 1920 without insets, the spec's own numbers (C3: the tablet is +180 in x).
	var table: Dictionary = {
		"1080x1920 T0": [304.0, 1144.0, 1328.0, 1528.0, 1680.0],
		"1080x1920 T120": [244.0, 1084.0, 1268.0, 1468.0, 1620.0],
		"1080x2400 T0": [784.0, 1624.0, 1808.0, 2008.0, 2160.0],
		"1080x2400 T120": [724.0, 1564.0, 1748.0, 1948.0, 2100.0],
		"1080x2640 T0": [1024.0, 1864.0, 2048.0, 2248.0, 2400.0],
		"1080x2640 T120": [964.0, 1804.0, 1988.0, 2188.0, 2340.0],
		"1440x1920 T0": [304.0, 1144.0, 1328.0, 1528.0, 1680.0],
		"1440x1920 T120": [244.0, 1084.0, 1268.0, 1468.0, 1620.0],
	}
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var tag: String = _tag(size, insets)
			await _resize(size, insets, [over])
			_stub.set_mode(AdServiceDebugStub.Mode.AVAILABLE)
			over.show_result(48210, 48210, 9, true)
			over.show_coins(64, 2450, false)
			over.show_book_unlocks([1, 2, 3, 4, 5, 6, 7] as Array[int], 140)
			await _settle()
			var p: float = _check_panel(over.panel(), over.banner(), size, insets, 1560.0, BANNER_BLUE, tag)
			var expected: Array = table["%dx%d T%d" % [size.x, size.y, int(insets.x)]]
			assert_true(_near(p, expected[0]), "%s: p = %.0f (2.2: %.0f)" % [tag, p, expected[0]])
			var revive: Rect2 = over.revive_button().get_global_rect()
			var again: Rect2 = over.play_again_button().get_global_rect()
			var home: Rect2 = over.home_button().get_global_rect()
			var shop: Rect2 = over.shop_button().get_global_rect()
			assert_true(over.revive_button().is_drawn(), "%s: the Revive row is drawn" % tag)
			assert_true(_rect_near(revive, _row(size, p, 840.0, 136.0)) and _near(revive.position.y, expected[1]), "%s: Revive 856 x 136 at %.0f (%s)" % [tag, expected[1], revive])
			assert_true(_near(again.position.y, expected[2]) and _near(home.position.y, expected[3]) and _near(shop.position.y, expected[4]), "%s: Play again, Home, Shop at 2.2's tops (%.0f, %.0f, %.0f)" % [tag, again.position.y, home.position.y, shop.position.y])
			assert_true(_near(again.position.y - revive.end.y, 48.0, 1.0), "%s: the Revive row is 48 above Play again" % tag)
			assert_true(_near(shop.end.y, _s_bot(size, insets) - 48.0, 1.0), "%s: Shop ends at S_bot - 48" % tag)
			_check_column(over.buttons(), over.panel().get_global_rect(), tag)
			assert_eq(_plate(over.play_again_button()), PLAY_ART, "%s: Play again is the gold one" % tag)
			# The boxes of 2.1.
			var pill: Rect2 = over.new_best_pill().get_global_rect()
			assert_true(_rect_near(pill, _row(size, p, 332.0, 72.0, 440.0)), "%s: the New best pill is 440 x 72 at p + 332 (%s)" % [tag, pill])
			var divider: Rect2 = (over.get_node("%Divider") as Control).get_global_rect()
			assert_true(_rect_near(divider, _row(size, p, 484.0, 4.0, 760.0)), "%s: the divider is 760 x 4 at p + 484" % tag)
			var cell_a: Rect2 = (over.get_node("%CreatureBox") as Control).get_global_rect()
			var cell_b: Rect2 = (over.get_node("%CoinBox") as Control).get_global_rect()
			var cx: float = float(size.x) * 0.5
			assert_true(_rect_near(cell_a, Rect2(cx - 428.0, p + 504.0, 400.0, 232.0)), "%s: the creature cell is cx - 428 .. cx - 28, p + 504 .. 736 (%s)" % [tag, cell_a])
			assert_true(_rect_near(cell_b, Rect2(cx + 28.0, p + 504.0, 400.0, 232.0)), "%s: the coins cell is cx + 28 .. cx + 428 (%s)" % [tag, cell_b])
			assert_true(_near(cell_b.position.x - cell_a.end.x, 56.0, 1.0) and _near(cell_a.position.y, cell_b.position.y, 0.5), "%s: the cells are side by side, 56 apart" % tag)
			var book: Rect2 = over.book_row().get_global_rect()
			assert_true(_near(book.get_center().y, p + 784.0) and book.position.y >= cell_a.end.y and book.end.y <= revive.position.y, "%s: the book row is under both cells and above the Revive slot (%s)" % [tag, book])
			var score: Rect2 = over.score_label().get_global_rect()
			assert_true(_near(score.get_center().y, p + 234.0) and _near(score.size.x, 640.0) and _near(score.get_center().x, cx), "%s: the score's 640 box is centred on y p + 234 (%s)" % [tag, score])
			var star_l: Rect2 = (over.get_node("%StarLeft") as Control).get_global_rect()
			var star_r: Rect2 = (over.get_node("%StarRight") as Control).get_global_rect()
			assert_true(_rect_near(star_l, Rect2(cx - 376.0, p + 202.0, 64.0, 64.0)) and _rect_near(star_r, Rect2(cx + 312.0, p + 202.0, 64.0, 64.0)), "%s: the score's stars (%s, %s)" % [tag, star_l, star_r])
			var number: Rect2 = _text_rect(over.score_label())
			assert_true(number.position.x >= star_l.end.x and number.end.x <= star_r.position.x, "%s: the number stays between its stars (%s)" % [tag, number])
			_check_apart({
				"caption": (over.get_node("%ScoreCaption") as Control).get_global_rect(),
				"pill": pill, "best": _text_rect(over.get_node("%BestLabel") as Label), "divider": divider,
				"creature cell": cell_a, "coins cell": cell_b, "book row": Rect2(book.position.x, p + 752.0, book.size.x, 64.0),
				"revive": revive, "play again": again, "home": home, "shop": shop,
			}, tag)
			# C5: the three buttons are identical without the Revive row.
			over.close()
			_stub.set_mode(AdServiceDebugStub.Mode.UNAVAILABLE)
			over.show_result(100, 500, 2, false)
			await _settle()
			assert_true(not over.revive_button().visible, "%s: no ad: no row" % tag)
			assert_true(over.play_again_button().get_global_rect().is_equal_approx(again) and over.home_button().get_global_rect().is_equal_approx(home) \
					and over.shop_button().get_global_rect().is_equal_approx(shop), "%s: Play again, Home and Shop do not move without the row" % tag)
			over.close()
	return _end()


func test_c6_c7_game_over_texts_pill_creature_and_book_row() -> bool:
	var _host: FakeHost = _begin(false)
	var over: GameOverScreen = await _add(OVER_SCENE) as GameOverScreen
	over.follow_system_motion = false
	over.reduce_motion = true
	await _resize(Vector2i(1080, 1920), Vector2.ZERO, [over])
	var balance: Balance = Balance.load_default()
	over.show_result(48210, 48210, 9, true)
	await _settle()
	assert_eq(over.score_text(), "48 210", "the score")
	assert_eq(over.score_label().text, "48 210", "Reduce Motion: the score is at its end value at once")
	assert_eq(over.best_text(), "Best 48 210", "the Best line shows the new best")
	assert_true(over.new_best_visible(), "the New best pill is drawn")
	assert_eq(over.creature_name_text(), balance.creature_name(9), "the largest creature's name")
	assert_eq(over.creature_name_text(), "Shark", "size 9 is the shark")
	var view: ResultCreature = over.creature_view()
	assert_true(view.visual() != null, "the creature is drawn")
	for layer: String in ["Squash/BubbleBack", "Squash/BubbleFront"]:
		assert_true(not (view.visual().get_node(layer) as CanvasItem).visible, "%s hidden" % layer)
	var body: Rect2 = view.body_rect()
	assert_true(_near(maxf(body.size.x, body.size.y), 136.0, 1.0), "the body fits the 136 box (%s)" % body.size)
	assert_true(_near(body.get_center().x, 200.0, 1.0) and _near(body.get_center().y, 176.0 * 0.52, 1.0), "centred on the scene's x and 52 %% of its height (%s)" % body.get_center())
	# Fonts (C4), about 1.08x for Baloo 2 (SOU-269: 32, 44, 40, 96 and 36 in Fredoka; the
	# score keeps 176, its stars leave it no more room).
	assert_eq((over.get_node("%ScoreCaption") as Label).get_theme_font_size("font_size"), 34, "SCORE 34")
	assert_eq((over.get_node("%BestLabel") as Label).get_theme_font_size("font_size"), 48, "Best 48")
	assert_eq((over.get_node("%CreatureName") as Label).get_theme_font_size("font_size"), 44, "the name 44")
	assert_eq((over.get_node("%CoinLabel") as Label).get_theme_font_size("font_size"), 104, "+N 104")
	assert_eq((over.get_node("%CoinLabel") as Label).get_theme_color("font_color"), UiTokens.GOLD_DARK, "+N in GOLD_DARK")
	assert_eq((over.get_node("%TotalLabel") as Label).get_theme_font_size("font_size"), 38, "the total 38")
	assert_eq(over.score_label().get_theme_font_size("font_size"), 176, "the score at 176")
	assert_eq(over.score_label().get_theme_color("font_color"), UiTokens.SCORE_OUTLINE, "in SCORE_OUTLINE")
	over.close()
	# Not a new best: the pill's slot is empty, nothing moves.
	var pill_rect: Rect2 = over.new_best_pill().get_global_rect()
	over.show_result(100, 500, 2, false)
	await _settle()
	assert_true(not over.new_best_visible(), "not a new best: no pill")
	assert_eq(over.creature_name_text(), "Shrimp", "size 2 is the shrimp")
	assert_true(over.new_best_pill().get_global_rect().is_equal_approx(pill_rect), "the pill's slot keeps its place")
	over.close()
	# A 9-digit score fits the 640 box at a font of at least 58.
	over.show_result(987654321, 987654321, 11, true)
	await _settle()
	var font_size: int = over.score_label().get_theme_font_size("font_size")
	var width: float = _text_rect(over.score_label()).size.x
	assert_true(font_size >= 58 and font_size < 176 and width <= 640.0 + 0.5, "9 digits: %d px, %.0f wide" % [font_size, width])
	assert_true(_near(over.score_label().get_global_rect().get_center().y, over.panel().get_global_rect().position.y + 234.0), "placed again on its box after the font change")
	# C7: the book row.
	over.show_book_unlocks([1, 2, 3, 4, 5, 6, 7] as Array[int], 140)
	assert_true(over.book_row_visible(), "the book row is drawn")
	assert_eq(over.book_picture_count(), 5, "five pictures")
	assert_eq(over.book_more_text(), "+2", "+2 from the sixth")
	assert_eq(over.book_coins_text(), "+140", "the book coins")
	await _frames(2)
	for picture: ResultCreature in over.book_row().pictures():
		assert_true(not (picture.visual().get_node("Squash/BubbleBack") as CanvasItem).visible, "a book picture has no bubble")
		assert_true(_near(maxf(picture.body_rect().size.x, picture.body_rect().size.y), 64.0, 1.0), "a book picture's body fits 64")
	var row_rect: Rect2 = over.book_row().get_global_rect()
	var p: float = over.panel().get_global_rect().position.y
	var drawn: Rect2 = Rect2()
	for child: Node in over.book_row().get_children():
		var control: Control = child as Control
		if control.visible:
			drawn = control.get_global_rect() if drawn.size == Vector2.ZERO else drawn.merge(control.get_global_rect())
	assert_true(_near(drawn.get_center().x, 540.0, 1.0) and drawn.size.x <= 856.0 and _near(row_rect.get_center().y, p + 784.0), "the row is one centred group in its 856 x 64 slot (%s)" % drawn)
	over.show_book_unlocks([] as Array[int], 0)
	assert_true(not over.book_row_visible(), "nothing unlocked: no row")
	over.show_book_unlocks([4, 5] as Array[int], 30)
	assert_eq(over.book_picture_count(), 2, "two entries: two pictures")
	assert_eq(over.book_more_text(), "", "and no +n")
	# No largest creature: cell 6a hidden, the coins cell stays.
	over.close()
	over.show_result(0, 500, 0, false)
	over.show_coins(0, 100, false)
	await _settle()
	assert_true(not (over.get_node("%CreatureBox") as Control).visible, "no largest creature: the cell is hidden")
	assert_true(over.coin_row_visible() and _near((over.get_node("%CoinBox") as Control).get_global_rect().position.x, 540.0 + 28.0), "the coins cell stays in place")
	return _end()


func test_c8_the_celebration_spawns_twelve_sparkles_and_none_under_reduce_motion() -> bool:
	var _host: FakeHost = _begin(false)
	var over: GameOverScreen = await _add(OVER_SCENE) as GameOverScreen
	over.follow_system_motion = false
	over.reduce_motion = false
	await _resize(Vector2i(1080, 1920), Vector2.ZERO, [over])
	over.show_result(48210, 48210, 9, true)
	var peak: int = UiMotion.live_sparkles(over)
	assert_eq(peak, 12, "12 sparkles leave the banner")
	assert_true(over.score_label().text != "48 210", "the score counts up")
	var start: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 800:
		peak = maxi(peak, UiMotion.live_sparkles(over))
		await tree().process_frame
	assert_true(peak <= 16, "never more than 16 sparkles (%d)" % peak)
	await _frames(2)
	assert_eq(UiMotion.live_sparkles(over), 0, "all gone by 0.8 s")
	assert_eq(over.score_label().text, "48 210", "the count ended")
	over.close()
	# Reduce Motion: no sparkle, no bump, the score at once.
	over.reduce_motion = true
	over.show_result(48210, 48210, 9, true)
	assert_eq(UiMotion.live_sparkles(over), 0, "Reduce Motion: no sparkle")
	assert_eq(over.score_label().text, "48 210", "Reduce Motion: the score within one frame")
	await _frames(2)
	assert_true(over.score_label().scale.is_equal_approx(Vector2.ONE), "and no bump")
	# C29: closing frees every sparkle.
	over.close()
	over.reduce_motion = false
	over.show_result(10, 10, 1, false)
	assert_true(UiMotion.live_sparkles(over) > 0, "a new opening celebrates again")
	over.close()
	await _frames(1)
	assert_eq(UiMotion.live_sparkles(over), 0, "closed: no sparkle stays")
	return _end()


func test_c9_the_revive_row_is_on_the_watch_plate() -> bool:
	var _host: FakeHost = _begin()
	var over: GameOverScreen = await _add(OVER_SCENE) as GameOverScreen
	over.follow_system_motion = false
	over.reduce_motion = true
	await _resize(Vector2i(1080, 1920), Vector2.ZERO, [over])
	over.show_result(1240, 1500, 6, false)
	await _settle()
	var row: WatchButton = over.revive_button()
	assert_true(row.is_drawn() and not row.is_tappable() and row.modulate.a < 0.6, "drawn, dimmed for the arm delay")
	assert_eq(_plate(row), WATCH_PLATE, "on watch_plate")
	var rect: Rect2 = row.get_global_rect()
	assert_true(_near(rect.size.x, 856.0) and _near(rect.size.y, 136.0), "856 x 136 (%s)" % rect.size)
	assert_eq(row.get_theme_font_size("font_size"), 60, "the label 60 (SOU-269; 56 in Fredoka)")
	assert_eq(row.get_theme_constant("icon_max_width"), 72, "the ad icon 72")
	var reward: Control = row.get_node("RewardIcon") as Control
	assert_true(_near(reward.size.x, 88.0) and reward.get_global_rect().end.x <= rect.end.x, "the reward picture 88 at the right")
	over.close()
	return _end()


# --- Level clear (3.1) -------------------------------------------------------------------------

func test_c10_level_clear_rectangles_kinds_and_rows() -> bool:
	var _host: FakeHost = _begin(false)
	var win: LevelWinScreen = await _add(WIN_SCENE) as LevelWinScreen
	win.follow_system_motion = false
	win.reduce_motion = true
	# 3.3: Next / Try again / Levels / Home tops (unchanged). p: the panel fits what it
	# shows (Board, SOU-245 render review): with every row (3-5's first clear opens the
	# Events tab) the Book row ends at p + 628 and Next is 32 under it, so the panel is
	# 628 + 32 + 688 = 1348 tall, not 1360; p is 12 lower than 3.3's.
	var table: Dictionary = {
		"1080x1920 T0": [516.0, 1176.0, 1376.0, 1528.0, 1680.0],
		"1080x1920 T120": [456.0, 1116.0, 1316.0, 1468.0, 1620.0],
		"1080x2400 T0": [996.0, 1656.0, 1856.0, 2008.0, 2160.0],
		"1080x2400 T120": [936.0, 1596.0, 1796.0, 1948.0, 2100.0],
		"1080x2640 T0": [1236.0, 1896.0, 2096.0, 2248.0, 2400.0],
		"1080x2640 T120": [1176.0, 1836.0, 2036.0, 2188.0, 2340.0],
		"1440x1920 T0": [516.0, 1176.0, 1376.0, 1528.0, 1680.0],
		"1440x1920 T120": [456.0, 1116.0, 1316.0, 1468.0, 1620.0],
	}
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var tag: String = _tag(size, insets)
			await _resize(size, insets, [win])
			win.show_win("3-5", 7, 7, 85, 40, 7, 2495)
			win.show_book_unlocks([4] as Array[int], 20)
			await _settle()
			var p: float = _check_panel(win.panel(), win.banner(), size, insets, 1348.0, BANNER_GOLD, tag)
			var expected: Array = table["%dx%d T%d" % [size.x, size.y, int(insets.x)]]
			assert_true(_near(p, expected[0]), "%s: p = %.0f (3.3: %.0f)" % [tag, p, expected[0]])
			var tops: Array[float] = []
			for button: Button in win.buttons():
				tops.append(button.get_global_rect().position.y)
			assert_eq(tops.size(), 4, "%s: Next, Try again, Levels, Home" % tag)
			for index: int in tops.size():
				assert_true(_near(tops[index], expected[index + 1]), "%s: %s at %.0f (3.3: %.0f)" % [tag, win.buttons()[index].text, tops[index], expected[index + 1]])
				assert_true(tops[index] >= float(size.y) * 0.5, "%s: %s below half the screen" % [tag, win.buttons()[index].text])
			_check_column(win.buttons(), win.panel().get_global_rect(), tag)
			assert_eq(_plate(win.next_button()), PLAY_ART, "%s: Next level is the gold one" % tag)
			# Stars row: sockets 112, 242 apart, the captions under them, never touching.
			var cx: float = float(size.x) * 0.5
			var caption_rects: Array[Rect2] = []
			for slot: int in 3:
				var star: Rect2 = win.star_icon(slot).get_global_rect()
				assert_true(_rect_near(star, Rect2(cx + 242.0 * float(slot - 1) - 56.0, p + 104.0, 112.0, 112.0)), "%s: socket %d is 112 at p + 104 (%s)" % [tag, slot, star])
				var caption: Label = win.star_caption(slot)
				assert_true(_near(caption.get_global_rect().get_center().y, p + 244.0) and caption.get_theme_font_size("font_size") >= 28, "%s: caption %d at p + 224 .. 264" % [tag, slot])
				caption_rects.append(_text_rect(caption))
			for slot: int in 2:
				var gap: float = caption_rects[slot + 1].position.x - caption_rects[slot].end.x
				assert_true(gap >= 12.0, "%s: captions %d and %d do not touch (%.0f px apart)" % [tag, slot, slot + 1, gap])
			assert_true(win.star_icon(0).get_node_or_null("Glyph") == null and win.star_icon(1).get_node_or_null("Glyph") != null and win.star_icon(2).get_node_or_null("Glyph") != null, "%s: the glyphs on No power-ups and Calm water only" % tag)
			var glyph: Rect2 = (win.star_icon(1).get_node("Glyph") as Control).get_global_rect()
			var socket: Rect2 = win.star_icon(1).get_global_rect()
			assert_true(_near(glyph.size.x, 44.0) and glyph.get_center().x > socket.get_center().x and glyph.get_center().y > socket.get_center().y, "%s: the glyph 44 at the socket's lower right" % tag)
			var divider: Rect2 = (win.get_node("%Divider") as Control).get_global_rect()
			assert_true(_rect_near(divider, _row(size, p, 280.0, 4.0, 760.0)), "%s: the divider at p + 280" % tag)
			var coin_row: Rect2 = (win.get_node("%CoinBox") as Control).get_global_rect()
			assert_true(_near(coin_row.get_center().y, p + 344.0), "%s: the coin row at p + 296 .. 392" % tag)
			var total: Rect2 = (win.get_node("%TotalRow") as Control).get_global_rect()
			assert_true(_near(total.get_center().y, p + 416.0), "%s: the total at p + 396 .. 436" % tag)
			var tier_line: Rect2 = (win.get_node("%TierLine") as Control).get_global_rect()
			assert_true(_near(tier_line.get_center().y, p + 472.0), "%s: Tier clear and Trophy on line (a), p + 452 .. 492" % tag)
			var book: Rect2 = win.book_row().get_global_rect()
			assert_true(win.events_open_visible(), "%s: 3-5's first clear shows Events open" % tag)
			assert_true(_near(book.get_center().y, p + 596.0), "%s: the book row on line (c), p + 564 .. 628" % tag)
			assert_true(_near(win.next_button().get_global_rect().position.y - book.end.y, 32.0, 1.0), "%s: the rows end 32 above Next" % tag)
			win.close()
	# Kinds (C10): texts, the absent Next with the others unmoved, no stars on daily / event.
	await _resize(Vector2i(1080, 1920), Vector2.ZERO, [win])
	win.show_win("3-5", 1, 1, 20)
	await _settle()
	var rects: Array[Rect2] = []
	for button: Button in [win.try_again_button(), win.levels_button(), win.home_button()]:
		rects.append(button.get_global_rect())
	assert_eq(win.ribbon_text(), "Level clear", "Level clear")
	win.close()
	# 8-5 is the Climb's last level (test_level_hud: "8-5: the climb ribbon").
	var last_id: String = "8-5"
	var cases: Array = [["daily", "Daily clear"], ["event", "Event clear"], ["climb", "Climb complete"]]
	for case: Array in cases:
		match str(case[0]):
			"daily":
				win.show_daily_win("2-1", 40, 140)
			"event":
				win.show_event_win("E-01", 0, 140)
			"climb":
				win.show_win(last_id, 1, 1, 20)
		await _settle()
		assert_eq(win.ribbon_text(), str(case[1]), "%s: the banner reads %s" % [case[0], case[1]])
		# SOU-269: 78 when it fits (72 in Fredoka); "Climb complete" shrinks to 68 to keep
		# 12 px inside the gold ribbon's outline (test_font_free_area).
		assert_eq(win.banner().font_size(), 68 if str(case[0]) == "climb" else 78, "%s: the banner text size" % case[0])
		assert_true(not win.next_button().visible, "%s: no Next level" % case[0])
		for index: int in rects.size():
			var button: Button = [win.try_again_button(), win.levels_button(), win.home_button()][index]
			assert_true(button.get_global_rect().is_equal_approx(rects[index]), "%s: %s does not move" % [case[0], button.text])
		if str(case[0]) != "climb":
			assert_true(not win.stars_row_visible() and not (win.get_node("%Divider") as Control).visible, "%s: no stars, no divider" % case[0])
		win.close()
	return _end()


func test_c12_each_new_star_lands_with_at_most_six_sparkles() -> bool:
	var _host: FakeHost = _begin(false)
	var win: LevelWinScreen = await _add(WIN_SCENE) as LevelWinScreen
	win.follow_system_motion = false
	win.reduce_motion = false
	await _resize(Vector2i(1080, 1920), Vector2.ZERO, [win])
	var fills: Array[int] = []
	var bursts: Array[int] = []
	win.star_filled.connect(func(slot: int, _pitch: float) -> void:
		fills.append(slot)
		bursts.append(UiMotion.live_sparkles(win)))
	win.show_win("3-5", 7, 7, 85, 0, 7, 500)
	assert_true(win.is_animating() and win.stars_shown() == 0, "the new stars wait to land")
	var peak: int = 0
	var start: int = Time.get_ticks_msec()
	while win.is_animating() and Time.get_ticks_msec() - start < 4000:
		peak = maxi(peak, UiMotion.live_sparkles(win))
		await tree().process_frame
	assert_eq(fills, [0, 1, 2] as Array[int], "three stars landed in order")
	assert_true(peak <= 16, "never more than 16 sparkles (%d)" % peak)
	assert_true(not bursts.is_empty() and bursts[0] == 6, "the first star lands with 6 sparkles (%s)" % [bursts])
	for index: int in range(1, bursts.size()):
		assert_true(bursts[index] - bursts[index - 1] <= 6, "at most 6 more per star (%s)" % [bursts])
	assert_eq(win.coin_text(), "+85", "then the coins counted up")
	win.close()
	await _frames(1)
	assert_eq(UiMotion.live_sparkles(win), 0, "closed: no sparkle stays")
	# Reduce Motion: the stars at once, no sparkle, no star cue. (The coins follow the
	# caller's `animate`: with it off they are at their end at once.)
	win.reduce_motion = true
	fills.clear()
	win.show_win("3-5", 7, 7, 85, 0, 7, 500)
	assert_eq(win.stars_shown(), 7, "Reduce Motion: the stars are filled at once")
	assert_true(fills.is_empty(), "no star lands later")
	assert_eq(UiMotion.live_sparkles(win), 0, "no sparkle")
	win.close()
	win.show_win("3-5", 7, 7, 85, 0, 7, 500, false)
	assert_true(not win.is_animating() and win.coin_text() == "+85" and win.stars_shown() == 7, "not animated: the end state at once")
	# skip() fills all (animated case).
	win.close()
	win.reduce_motion = false
	win.show_win("3-5", 7, 7, 85, 0, 7, 500)
	win.skip()
	assert_true(win.stars_shown() == 7 and not win.is_animating(), "skip() fills every star and ends the count")
	win.close()
	assert_true(not win.is_animating(), "closed: nothing animates")
	return _end()


# --- Not this time (3.2) -----------------------------------------------------------------------

func test_c11_not_this_time_rectangles_texts_and_ad_slot() -> bool:
	var host: FakeHost = _begin()
	var fail: LevelFailScreen = await _add(FAIL_SCENE) as LevelFailScreen
	var over: GameOverScreen = await _add(OVER_SCENE) as GameOverScreen
	over.follow_system_motion = false
	over.reduce_motion = true
	var table: Dictionary = {
		"1080x1920 T0": [584.0, 992.0, 1176.0, 1376.0, 1528.0, 1680.0],
		"1080x1920 T120": [524.0, 932.0, 1116.0, 1316.0, 1468.0, 1620.0],
		"1080x2400 T0": [1064.0, 1472.0, 1656.0, 1856.0, 2008.0, 2160.0],
		"1080x2400 T120": [1004.0, 1412.0, 1596.0, 1796.0, 1948.0, 2100.0],
		"1080x2640 T0": [1304.0, 1712.0, 1896.0, 2096.0, 2248.0, 2400.0],
		"1080x2640 T120": [1244.0, 1652.0, 1836.0, 2036.0, 2188.0, 2340.0],
		"1440x1920 T0": [584.0, 992.0, 1176.0, 1376.0, 1528.0, 1680.0],
		"1440x1920 T120": [524.0, 932.0, 1116.0, 1316.0, 1468.0, 1620.0],
	}
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			var tag: String = _tag(size, insets)
			await _resize(size, insets, [fail, over])
			host.eligible = true
			fail.show_fail("pile", "score", 410, 460)
			fail.show_book_unlocks([3, 4] as Array[int], 30)
			await _settle()
			var p: float = _check_panel(fail.panel(), fail.banner(), size, insets, 1280.0, BANNER_WOOD, tag)
			var expected: Array = table["%dx%d T%d" % [size.x, size.y, int(insets.x)]]
			assert_true(_near(p, expected[0]), "%s: p = %.0f (3.3: %.0f)" % [tag, p, expected[0]])
			var ad: Rect2 = fail.ad_button().get_global_rect()
			assert_true(fail.ad_button().is_drawn() and fail.ad_button().text == "Watch: Revive", "%s: the pile offers Watch: Revive" % tag)
			assert_true(_rect_near(ad, _row(size, p, 408.0, 136.0)) and _near(ad.position.y, expected[1]), "%s: the ad slot at %.0f (%s)" % [tag, expected[1], ad])
			for index: int in fail.buttons().size():
				var top: float = fail.buttons()[index].get_global_rect().position.y
				assert_true(_near(top, expected[index + 2]), "%s: %s at %.0f (3.3: %.0f)" % [tag, fail.buttons()[index].text, top, expected[index + 2]])
			assert_true(_near(fail.try_again_button().get_global_rect().position.y - ad.end.y, 48.0, 1.0), "%s: the ad row is 48 above Try again" % tag)
			_check_column(fail.buttons(), fail.panel().get_global_rect(), tag)
			# The cause and the progress inside the book_chip.
			var cause: Rect2 = (fail.get_node("%CauseLabel") as Control).get_global_rect()
			assert_true(_near(cause.get_center().y, p + 132.0), "%s: the cause line at p + 104 .. 160" % tag)
			var chip: Rect2 = fail.progress_chip().get_global_rect()
			assert_true(_rect_near(chip, _row(size, p, 176.0, 96.0, 760.0)), "%s: the progress chip 760 x 96 at p + 176 (%s)" % [tag, chip])
			assert_true(chip.encloses(_text_rect(fail.progress_label())), "%s: the progress words lie inside the chip" % tag)
			var book: Rect2 = fail.book_row().get_global_rect()
			assert_true(_near(book.get_center().y, p + 328.0) and book.end.y <= ad.position.y, "%s: the book row at p + 296 .. 360" % tag)
			# Try again equals Game Over's Play again in size and x.
			over.show_result(100, 100, 2, false)
			await _settle()
			var again: Rect2 = over.play_again_button().get_global_rect()
			var retry: Rect2 = fail.try_again_button().get_global_rect()
			assert_true(_near(retry.position.x, again.position.x, 0.5) and retry.size.is_equal_approx(again.size), "%s: Try again is Play again's size and x" % tag)
			over.close()
			fail.close()
			fail.show_fail("out_of_drops", "survive", 41, 60)
			await _settle()
			assert_eq(fail.ad_button().text, "Watch: +5 drops", "%s: out of drops offers Watch: +5 drops" % tag)
			assert_eq(fail.cause_text(), "Out of drops.", "%s: the cause" % tag)
			assert_eq(fail.progress_text(), "Drops 41 / 60", "%s: the progress" % tag)
			fail.close()
	# SOU-269: about 1.08x for Baloo 2 (48 and 52 in Fredoka).
	assert_eq(fail.progress_label().get_theme_font_size("font_size"), 52, "the progress 52")
	assert_eq((fail.get_node("%CauseLabel") as Label).get_theme_font_size("font_size"), 56, "the cause 56")
	assert_true(fail.get_node_or_null("%CoinBox") == null, "no coin row")
	return _end()


# --- Board render review (SOU-245, 2026-12-20) -------------------------------------------------

## The drawn number's gaps to the left and right stars (px).
func _score_gaps(over: GameOverScreen) -> Vector2:
	var number: Rect2 = _text_rect(over.score_label())
	var star_l: Rect2 = (over.get_node("%StarLeft") as Control).get_global_rect()
	var star_r: Rect2 = (over.get_node("%StarRight") as Control).get_global_rect()
	return Vector2(number.position.x - star_l.end.x, star_r.position.x - number.end.x)


## Fix 1: the drawn number and each star are at least 16 px apart, at the end value and
## at every frame of the count-up (the font fits the widest number with as many digits).
func test_board_the_score_keeps_16_px_from_its_stars() -> bool:
	var _host: FakeHost = _begin(false)
	var over: GameOverScreen = await _add(OVER_SCENE) as GameOverScreen
	over.follow_system_motion = false
	over.reduce_motion = true
	await _resize(Vector2i(1080, 1920), Vector2.ZERO, [over])
	for score: int in [987654321, 999999999, 888888888, 111111111, 48210, 1234567, 0]:
		over.show_result(score, score, 9, true)
		await _frames(2)
		var gaps: Vector2 = _score_gaps(over)
		assert_true(gaps.x >= 16.0 and gaps.y >= 16.0, "%d: the number is at least 16 px from each star (%.1f, %.1f)" % [score, gaps.x, gaps.y])
		assert_true(over.score_label().get_theme_font_size("font_size") >= 58, "%d: never under 58" % score)
		over.close()
	over.show_result(1284, 1284, 9, true)
	await _frames(2)
	assert_eq(over.score_label().get_theme_font_size("font_size"), 176, "a short score keeps 176")
	over.close()
	# The count-up: every frame keeps the gap.
	over.reduce_motion = false
	over.show_result(987654321, 987654321, 11, true)
	var smallest: float = 1000.0
	var start: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 1200:
		var step: Vector2 = _score_gaps(over)
		smallest = minf(smallest, minf(step.x, step.y))
		await tree().process_frame
	assert_eq(over.score_label().text, "987 654 321", "the count ended")
	assert_true(smallest >= 16.0, "every step of the count-up stays 16 px clear (smallest %.1f)" % smallest)
	over.close()
	return _end()


## Fix 3 helper: the panel's bottom is on S_bot, the banner at p - 80, the buttons as in
## C2; returns p.
func _check_fitted(panel: Control, banner: TitleBanner, height: float, tag: String) -> float:
	var rect: Rect2 = panel.get_global_rect()
	assert_true(_near(rect.size.y, height, 1.0), "%s: the panel is %.0f tall (%.0f)" % [tag, height, rect.size.y])
	assert_true(_near(rect.end.y, _s_bot(Vector2i(1080, 1920), Vector2.ZERO), 1.0), "%s: its bottom stays on S_bot (%.0f)" % [tag, rect.end.y])
	assert_true(_near(banner.get_global_rect().position.y, rect.position.y - 80.0, 1.0), "%s: the banner follows the top" % tag)
	return rect.position.y


## Fix 3: each panel fits what it shows. Rows that are not shown are taken out; the content
## ends 32 above the first button (48 under an ad row); the buttons keep their places on
## screen; the panel's bottom stays on S_bot and its top (with the banner) comes down.
func test_board_the_panels_fit_what_they_show() -> bool:
	var _host: FakeHost = _begin(false)
	var over: GameOverScreen = await _add(OVER_SCENE) as GameOverScreen
	var win: LevelWinScreen = await _add(WIN_SCENE) as LevelWinScreen
	var fail: LevelFailScreen = await _add(FAIL_SCENE) as LevelFailScreen
	over.follow_system_motion = false
	over.reduce_motion = true
	win.follow_system_motion = false
	win.reduce_motion = true
	await _resize(Vector2i(1080, 1920), Vector2.ZERO, [over, win, fail])
	var s_bot: float = _s_bot(Vector2i(1080, 1920), Vector2.ZERO)
	# Game Over, plain: the cells end at p + 736; Play again 32 under them.
	over.show_result(1284, 2450, 6, false)
	over.show_coins(26, 2450, false)
	await _settle()
	var p: float = _check_fitted(over.panel(), over.banner(), 736.0 + 32.0 + 536.0, "Game Over plain")
	var again: Rect2 = over.play_again_button().get_global_rect()
	assert_true(_near(again.position.y, s_bot - 536.0, 1.0), "Play again keeps its place (%.0f)" % again.position.y)
	var cells_end: float = (over.get_node("%CreatureBox") as Control).get_global_rect().end.y
	assert_true(_near(again.position.y - cells_end, 32.0, 1.0), "the cells end 32 above Play again (%.0f)" % (again.position.y - cells_end))
	assert_true(_near(cells_end, p + 736.0, 1.0), "the content keeps its boxes from the top")
	_check_column(over.buttons(), over.panel().get_global_rect(), "Game Over plain")
	# The Book row only.
	over.show_book_unlocks([3, 4] as Array[int], 30)
	await _frames(2)
	_check_fitted(over.panel(), over.banner(), 736.0 + 16.0 + 64.0 + 32.0 + 536.0, "Game Over with the Book row")
	var book: Rect2 = over.book_row().get_global_rect()
	assert_true(_near(over.play_again_button().get_global_rect().position.y - book.end.y, 32.0, 1.0), "the Book row ends 32 above Play again")
	assert_true(over.play_again_button().get_global_rect().is_equal_approx(again), "Play again does not move")
	over.close()
	# A late Revive offer (m4 6.3): the row takes its slot 48 above Play again and the
	# content above it moves up; the buttons do not move.
	over.show_result(1284, 2450, 6, false)
	await _settle()
	assert_true(not over.revive_button().is_drawn(), "no ad yet: no row")
	_stub.set_mode(AdServiceDebugStub.Mode.AVAILABLE)
	await _frames(3)
	assert_true(over.revive_button().is_drawn(), "the late offer is drawn")
	await _frames(2)
	_check_fitted(over.panel(), over.banner(), 736.0 + 24.0 + 136.0 + 48.0 + 536.0, "Game Over with a late Revive")
	var revive: Rect2 = over.revive_button().get_global_rect()
	assert_true(_near(over.play_again_button().get_global_rect().position.y - revive.end.y, 48.0, 1.0), "the Revive row is 48 above Play again")
	assert_true(_near(revive.position.y - (over.get_node("%CreatureBox") as Control).get_global_rect().end.y, 24.0, 1.0), "and 24 under the cells")
	assert_true(over.play_again_button().get_global_rect().is_equal_approx(again), "Play again still does not move")
	over.close()
	_stub.set_mode(AdServiceDebugStub.Mode.UNAVAILABLE)
	# Event clear: no stars and no divider, and no empty space for them: the coin row is
	# the first row, at p + 104 (as Game Over's first row).
	win.show_event_win("E-01", 40, 2490)
	await _settle()
	p = _check_fitted(win.panel(), win.banner(), 104.0 + 96.0 + 4.0 + 40.0 + 32.0 + 488.0, "Event clear")
	var coin_row: Rect2 = (win.get_node("%CoinBox") as Control).get_global_rect()
	assert_true(_near(coin_row.get_center().y, p + 152.0, 1.0), "Event clear: the coin row starts at p + 104 (%.0f)" % (coin_row.get_center().y - p))
	# The total's 40 box (its group is centred on it) ends 32 above Try again.
	var total: Rect2 = (win.get_node("%TotalRow") as Control).get_global_rect()
	var retry: Rect2 = win.try_again_button().get_global_rect()
	assert_true(_near(retry.position.y - (total.get_center().y + 20.0), 32.0, 1.0), "the total ends 32 above Try again")
	assert_true(_near(win.panel().get_global_rect().end.y - win.home_button().get_global_rect().end.y, 48.0, 1.0), "Home ends 48 above the panel's bottom")
	win.close()
	# Climb complete (no Next): the stars, the coins and the total, then Try again.
	win.show_win("8-5", 3, 3, 45, 0, 3, 2495)
	await _settle()
	_check_fitted(win.panel(), win.banner(), 436.0 + 32.0 + 488.0, "Climb complete")
	assert_true(win.try_again_button().get_global_rect().is_equal_approx(retry), "Try again keeps its place")
	win.close()
	# Level clear without the rows: the total ends 32 above Next.
	win.show_win("3-2", 1, 1, 20, 0, -1, 500)
	await _settle()
	_check_fitted(win.panel(), win.banner(), 436.0 + 32.0 + 688.0, "Level clear")
	var next: Rect2 = win.next_button().get_global_rect()
	assert_true(_near(next.position.y - ((win.get_node("%TotalRow") as Control).get_global_rect().get_center().y + 20.0), 32.0, 1.0), "the total ends 32 above Next")
	assert_true(win.try_again_button().get_global_rect().is_equal_approx(retry), "Try again keeps its place with Next")
	win.close()
	# Not this time without the ad and the Book rows: the chip ends 32 above Try again.
	fail.show_fail("pile", "score", 410, 460)
	await _settle()
	p = _check_fitted(fail.panel(), fail.banner(), 272.0 + 32.0 + 688.0, "Not this time plain")
	var chip: Rect2 = fail.progress_chip().get_global_rect()
	assert_true(_near(fail.try_again_button().get_global_rect().position.y - chip.end.y, 32.0, 1.0), "the chip ends 32 above Try again")
	assert_true(_near(fail.try_again_button().get_global_rect().position.y, s_bot - 688.0, 1.0), "Try again keeps its place")
	_check_column(fail.buttons(), fail.panel().get_global_rect(), "Not this time plain")
	fail.close()
	return _end()


# --- The render tool (C32) ---------------------------------------------------------------------

func test_c32_the_render_tool_covers_every_case_and_runs_headless() -> bool:
	var path: String = "res://tools/render_phase4.gd"
	var source: String = FileAccess.get_file_as_string(path)
	var code: String = ""
	for line: String in source.split("\n"):
		var cut: int = line.find("#")
		code += (line if cut < 0 else line.substr(0, cut)) + "\n"
	for name: String in ["UiRoot", "GameOverScreen", "LevelWinScreen", "LevelFailScreen"]:
		assert_true(not code.contains(name), "the tool's code does not name %s" % name)
	assert_true(source.contains("--audio-driver Dummy"), "the run command is muted")
	var script: GDScript = load(path) as GDScript
	assert_true(script != null and script.can_instantiate(), "the tool's script loads")
	var renderer_script: GDScript = script.get_script_constant_map().get("Renderer") as GDScript if script != null else null
	assert_true(renderer_script != null, "the tool has its Renderer")
	if renderer_script == null:
		return true
	var constants: Dictionary = renderer_script.get_script_constant_map()
	var all_cases: Array = (constants.get("OVER_CASES", []) as Array) + (constants.get("CLEAR_CASES", []) as Array) + (constants.get("FAIL_CASES", []) as Array)
	for case_name: String in ["over_new_best_revive", "over_revive_armed", "over_plain", "over_nine_digits", "over_book_seven", "clear_three_stars", "clear_replay", "clear_climb", "clear_event", "fail_pile_ad", "fail_pile_no_ad", "fail_drops_ad", "fail_drops_ad_armed", "fail_drops_no_ad"]:
		assert_true(all_cases.has(case_name), "the tool renders %s" % case_name)
	assert_eq((constants.get("SIZES", []) as Array).size(), 4, "at the four sizes")
	var renderer: Object = renderer_script.new()
	renderer.set("capture", false)
	var only: Array[Vector2i] = [Vector2i(1080, 1920)]
	renderer.set("sizes", only)
	var cases: Array[String] = ["over_new_best_revive", "over_revive_armed", "over_nine_digits", "clear_three_stars", "clear_climb", "fail_pile_ad", "fail_drops_ad_armed", "fail_drops_no_ad"]
	renderer.set("cases", cases)
	await renderer.call("render_all", tree().root)
	assert_eq(int(renderer.get("failures")), 0, "every case shows what it should")
	assert_eq((renderer.get("written") as Array).size(), cases.size() * 2, "one frame per case and inset")
	for written: String in renderer.get("written") as Array:
		assert_true(written.begins_with("res://art_src/review/SOU-245/"), "frames go to the Task's review folder (%s)" % written)
	assert_true(not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("user://render_phase4_memory/")), "nothing was saved")
	return true


# --- Banner (1.1) ------------------------------------------------------------------------------

func test_c4_the_banner_text_fits_its_box_from_72_down_to_52() -> bool:
	var banner: TitleBanner = (load(BANNER_SCRIPT) as GDScript).new() as TitleBanner
	banner.kind = TitleBanner.Kind.BLUE
	banner.title = "Game Over"
	tree().root.add_child(banner)
	banner.size = UiTokens.BANNER_BOX
	await _frames(1)
	assert_eq(banner.art().resource_path, BANNER_BLUE, "the blue plate")
	# SOU-269: 78 in Baloo 2 (72 in Fredoka), still shrinking to 52.
	assert_eq(banner.font_size(), 78, "Game Over fits at 78")
	var label: Label = banner.title_label()
	assert_true(_near(label.get_global_rect().get_center().x, banner.get_global_rect().get_center().x, 0.5) and _near(label.get_global_rect().get_center().y, banner.get_global_rect().get_center().y, 0.5), "centred on the banner")
	assert_eq(label.get_theme_constant("outline_size"), 6, "a 6 px navy outline")
	assert_eq(label.get_theme_color("font_outline_color"), UiTokens.NAVY, "navy")
	banner.title = "Climb complete and more words"
	await _frames(1)
	assert_true(banner.font_size() >= 52 and banner.font_size() < 78, "a long title shrinks, never under 52 (%d)" % banner.font_size())
	assert_true(_near(label.get_global_rect().get_center().y, banner.get_global_rect().get_center().y, 0.5), "placed again after the font change")
	banner.title = "Climb complete"
	await _frames(1)
	var font: Font = label.get_theme_font("font")
	assert_true(font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, banner.font_size()).x <= 560.0, "Climb complete fits 560 at %d" % banner.font_size())
	banner.kind = TitleBanner.Kind.WOOD
	assert_eq(banner.art().resource_path, BANNER_WOOD, "the wood plate")
	assert_eq(banner.get_child_count(), 2, "the banner is a picture and a label, nothing drawn")
	assert_true(not banner.is_processing(), "nothing runs: no twinkle")
	tree().root.remove_child(banner)
	banner.free()
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
