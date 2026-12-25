extends TestCase
## M4 ad screens (m4-design.md 6.3 to 6.7, 6.9, 8.1, 13.2 items 7 to 9, 11, 12;
## AC-25, AC-27, AC-28, AC-32, AC-36, AC-38, AC-39, AC-41, AC-44; SOU-180): the
## Watch button (arm delay, late show, expiry, size, label), the Revive row on
## Game Over and the rows of the level fail overlay (the other buttons never
## move) at 1080 × 1920, 2400 and 2640, the Shop's daily chest strip, the
## Settings privacy and test-ad rows, and the whole revive through the main
## scene with the debug test ad. Every save and log is a per-process test file.

const WATCH_SCENE: String = "res://scenes/ui/components/watch_button.tscn"
const OVER_SCENE: String = "res://scenes/ui/game_over/game_over.tscn"
const FAIL_SCENE: String = "res://scenes/ui/level_result/level_fail.tscn"
const SHOP_SCENE: String = "res://scenes/ui/shop/shop.tscn"
const SETTINGS_SCENE: String = "res://scenes/ui/settings/settings.tscn"
const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const PHONE_SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]
const DAY: String = "2026-12-07"
const MAX_FRAMES: int = 900
const SECONDARY_HEIGHT: float = 140.0

var _progress_path: String = TestCase.unique_user_path("test_ads_ui_progress.cfg")
var _log_path: String = TestCase.unique_user_path("test_ads_ui_log.csv")
var _best_path: String = TestCase.unique_user_path("test_ads_ui_best.cfg")
var _real_economy: Economy = null


## Stands for the game behind an end screen (`Revive.host`).
class FakeHost:
	extends Node
	var eligible: bool = true
	var offers_noted: int = 0
	var taps_noted: int = 0
	var granted: Array[String] = []
	var settled: Array[bool] = []

	func ad_context(_placement: String) -> Dictionary:
		return {AdOffers.CONTEXT_ELIGIBLE: eligible, AdOffers.CONTEXT_USED: 0}

	func note_ad_offer(_placement: String) -> void:
		offers_noted += 1

	func note_ad_tap(_placement: String) -> void:
		taps_noted += 1

	func end_offer_settled(drawn: bool) -> void:
		settled.append(drawn)

	func grant_ad_reward(placement: String) -> bool:
		granted.append(placement)
		return true


# --- Helpers -----------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	for path: String in [_log_path, _best_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _economy() -> Economy:
	_remove_files()
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
	store.starter_granted = true
	store.coins = 100
	for index: int in store.size_count():
		store.book_dates[index] = "2026-12-01"
		store.book_seen[index] = true
	store.save()
	return Economy.new(store, balance)


func _saved() -> ProgressStore:
	return ProgressStore.load_from(Balance.load_default(), _progress_path)


## The stub on `mode` and the shared offers on `economy`.
func _ads(economy: Economy, mode: AdServiceDebugStub.Mode = AdServiceDebugStub.Mode.AVAILABLE) -> AdServiceDebugStub:
	var stub: AdServiceDebugStub = AdServiceDebugStub.new()
	stub.countdown_s = 0.3
	stub.set_mode(mode)
	AdService.set_shared(stub)
	var offers: AdOffers = AdOffers.new(stub, economy, economy.balance)
	offers.today_override = DAY
	AdOffers.set_shared(offers)
	return stub


func _host() -> FakeHost:
	var host: FakeHost = FakeHost.new()
	tree().root.add_child(host)
	Revive.host = host
	return host


func _clean_up(nodes: Array[Node]) -> void:
	for node: Node in nodes:
		if is_instance_valid(node):
			if node.get_parent() != null:
				node.get_parent().remove_child(node)
			node.free()
	Revive.host = null
	AdService.set_shared(null)
	AdOffers.set_shared(null)
	var audio: AudioDirector = tree().root.get_node_or_null("Audio") as AudioDirector
	if audio != null:
		audio.set_ad_mute(false)
	_remove_files()


func _frames(count: int) -> void:
	for _i: int in count:
		await tree().process_frame


func _wait_until(condition: Callable, limit: int = MAX_FRAMES) -> int:
	var frames: int = 0
	while frames < limit and not condition.call():
		await tree().process_frame
		frames += 1
	return frames


## Past a screen's pop-in (UiMotion.POP_TIME), so its rects are final.
func _settle() -> void:
	await tree().create_timer(UiMotion.POP_TIME + 0.15).timeout
	await _frames(2)


func _resize(size: Vector2i) -> void:
	tree().root.size = size
	await _frames(4)


func _add(scene_path: String) -> Node:
	var node: Node = (load(scene_path) as PackedScene).instantiate()
	tree().root.add_child(node)
	await _frames(2)
	return node


# --- AC-28: the Watch button ----------------------------------------------------

func test_the_watch_button_arms_after_the_delay_and_a_tap_before_starts_nothing() -> bool:
	var economy: Economy = _economy()
	var stub: AdServiceDebugStub = _ads(economy)
	var button: WatchButton = await _add(WATCH_SCENE) as WatchButton
	button.set_process(false)
	button.set_placement(AdService.PLACEMENT_CHEST)
	assert_eq(button.text, "Watch: +40 coins", "the ad icon, Watch and the reward")
	assert_not_null(button.icon, "the film-frame ad icon")
	button.set_placement(AdService.PLACEMENT_EXTRA_DROPS)
	assert_eq(button.text, "Watch: +5 drops", "+5 drops label")
	button.set_placement(AdService.PLACEMENT_REVIVE)
	assert_eq(button.text, "Watch: Revive", "Revive label")
	button.set_placement(AdService.PLACEMENT_CHEST)
	var minimum: Vector2 = button.get_combined_minimum_size()
	assert_true(minimum.y >= 136.0 and minimum.y <= SECONDARY_HEIGHT, "136 px tall, never taller than a secondary button (%.0f)" % minimum.y)
	button.begin()
	assert_true(button.is_drawn(), "an ad is loaded: drawn at once")
	assert_true(not button.is_tappable() and button.disabled and button.modulate.a < 0.6, "dimmed and not tappable at first")
	button._process(0.5)
	button.pressed.emit()
	assert_true(not AdOffers.shared().is_watching() and stub.show_calls == 0, "a tap within the arm delay starts nothing")
	button._process(0.6)
	assert_true(button.is_tappable(), "tappable after 0.8 s from the end of the screen's entry")
	button.pressed.emit()
	assert_eq(stub.show_calls, 1, "a tap after it starts the ad")
	button._process(0.02)
	assert_true(button.disabled, "disabled while the ad runs")
	stub.panel().close_early()
	await _frames(1)
	button._process(0.02)
	assert_true(button.is_tappable(), "closed early: the button is there again, no second arm delay")
	assert_eq(_saved().ads_total_on(DAY), 0, "nothing used")
	# SOU-275: the arm started the BRIGHTEN_S tween, and while it runs `_check` leaves the
	# alpha to it. How many frames have passed since depends on the files run before this
	# one, so the brighten is let end (game time, like the tween) before the dim is read.
	await tree().create_timer(WatchButton.BRIGHTEN_S * 2.0).timeout
	await _frames(2)
	button._process(0.02)
	assert_true(is_equal_approx(button.modulate.a, 1.0), "the brighten ended: full alpha (%.2f)" % button.modulate.a)
	# Expiry: a drawn button whose ad goes away is dimmed and disabled, never removed.
	stub.set_mode(AdServiceDebugStub.Mode.UNAVAILABLE)
	button._process(0.02)
	assert_true(button.visible and button.disabled and button.modulate.a < 0.6, "expired: dimmed and disabled, still drawn")
	button.end()
	assert_true(not button.visible, "the screen closed: hidden")
	_clean_up([button])
	return true


func test_a_late_ad_is_drawn_only_within_three_seconds_of_the_screen() -> bool:
	var economy: Economy = _economy()
	var stub: AdServiceDebugStub = _ads(economy, AdServiceDebugStub.Mode.UNAVAILABLE)
	var button: WatchButton = await _add(WATCH_SCENE) as WatchButton
	button.set_process(false)
	button.set_placement(AdService.PLACEMENT_CHEST)
	var settled: Array[bool] = []
	button.offer_settled.connect(func(drawn: bool) -> void: settled.append(drawn))
	button.begin()
	assert_true(not button.visible, "no ad: not drawn, no message, no spinner")
	button._process(1.0)
	stub.set_mode(AdServiceDebugStub.Mode.AVAILABLE)
	button._process(0.1)
	assert_true(button.is_drawn(), "an ad loaded 1.1 s after the screen: drawn")
	assert_eq(settled, [true] as Array[bool], "settled as drawn")
	button._process(0.75)
	assert_true(not button.is_tappable(), "a late button also waits its own arm delay")
	button._process(0.1)
	assert_true(button.is_tappable(), "then it is tappable")
	# A second screen: the ad arrives after the late window.
	stub.set_mode(AdServiceDebugStub.Mode.UNAVAILABLE)
	settled.clear()
	button.begin()
	button._process(3.3)
	assert_eq(settled, [false] as Array[bool], "the window ended with nothing drawn")
	stub.set_mode(AdServiceDebugStub.Mode.AVAILABLE)
	button._process(0.1)
	assert_true(not button.visible, "an ad loaded after 3.0 s is not drawn on this screen")
	_clean_up([button])
	return true


# --- AC-32, AC-38: the Revive row on Game Over ----------------------------------------

func test_the_revive_row_sits_above_play_again_and_the_other_buttons_never_move() -> bool:
	var economy: Economy = _economy()
	var stub: AdServiceDebugStub = _ads(economy)
	var host: FakeHost = _host()
	var over: GameOverScreen = await _add(OVER_SCENE) as GameOverScreen
	var original: Vector2i = tree().root.size
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		stub.set_mode(AdServiceDebugStub.Mode.AVAILABLE)
		over.show_result(1240, 1500, 6, false)
		over.show_coins(38, 138, false)
		await _settle()
		var row: WatchButton = over.revive_button()
		assert_true(row.is_drawn(), "%s: the Revive row is drawn" % tag)
		assert_eq(row.text, "Watch: Revive", "%s: Watch: Revive" % tag)
		var screen: Rect2 = over.get_viewport().get_visible_rect()
		var row_rect: Rect2 = row.get_global_rect()
		var again: Rect2 = over.play_again_button().get_global_rect()
		var home: Rect2 = over.home_button().get_global_rect()
		var shop: Rect2 = over.shop_button().get_global_rect()
		assert_true(row_rect.end.y <= again.position.y, "%s: the row is above Play again" % tag)
		# Phase 4 (SOU-245, phase4-screens.md 1.2): exactly 48 px, on `watch_plate` 856 x 136.
		assert_true(absf(again.position.y - row_rect.end.y - 48.0) <= 1.0, "%s: 48 px to Play again (%.0f)" % [tag, again.position.y - row_rect.end.y])
		assert_true(absf(row_rect.size.x - 856.0) <= 1.0 and absf(row_rect.size.y - 136.0) <= 1.0, "%s: the row is 856 x 136 (%s)" % [tag, row_rect.size])
		var plate: StyleBoxTexture = row.get_theme_stylebox("normal") as StyleBoxTexture
		assert_true(plate != null and plate.texture.resource_path.ends_with("phase4/watch_plate.png"), "%s: the row is on watch_plate" % tag)
		assert_true(row_rect.size.y <= home.size.y + 0.5, "%s: never taller than Home" % tag)
		assert_true(screen.encloses(row_rect) and screen.encloses(shop), "%s: all on screen" % tag)
		var banner: Rect2 = (over.get_node("Safe/Layout/Panel/Banner") as Control).get_global_rect()
		assert_true(banner.position.y >= 0.0, "%s: the title stays on screen (%.0f)" % [tag, banner.position.y])
		# Without the row (no ad): every other button keeps its place.
		over.close()
		stub.set_mode(AdServiceDebugStub.Mode.UNAVAILABLE)
		over.show_result(1240, 1500, 6, false)
		over.show_coins(38, 138, false)
		await _settle()
		assert_true(not over.revive_button().visible, "%s: no ad: no row, no message" % tag)
		assert_true(over.play_again_button().get_global_rect().is_equal_approx(again), "%s: Play again does not move" % tag)
		assert_true(over.home_button().get_global_rect().is_equal_approx(home), "%s: Home does not move" % tag)
		assert_true(over.shop_button().get_global_rect().is_equal_approx(shop), "%s: Shop does not move" % tag)
		over.close()
	await _resize(original)
	assert_true(host.offers_noted >= 3, "each drawn row is counted for the log")
	_clean_up([over, host])
	return true


func test_a_revive_watched_to_the_end_closes_game_over_and_hands_the_reward_to_the_game() -> bool:
	var economy: Economy = _economy()
	var stub: AdServiceDebugStub = _ads(economy)
	var host: FakeHost = _host()
	var over: GameOverScreen = await _add(OVER_SCENE) as GameOverScreen
	over.show_result(500, 500, 4, false)
	var row: WatchButton = over.revive_button()
	await _wait_until(func() -> bool: return row.is_tappable())
	assert_eq(stub.show_calls, 0, "nothing plays by itself (AC-27)")
	# Closed early: the screen stays as it was, the button too.
	stub.countdown_s = 10.0
	row.pressed.emit()
	assert_eq(host.taps_noted, 1, "the tap is counted for the log")
	await _frames(2)
	stub.panel().close_early()
	await _wait_until(func() -> bool: return row.is_tappable())
	assert_true(over.is_open() and row.is_tappable() and host.granted.is_empty(), "closed early: Game Over unchanged, nothing granted (AC-38)")
	assert_eq(_saved().ads_granted_on(AdService.PLACEMENT_REVIVE, DAY), 0, "no cap used")
	# To the end: granted, the screen closes.
	stub.countdown_s = 0.2
	row.pressed.emit()
	await _wait_until(func() -> bool: return not over.is_open())
	assert_eq(host.granted, ["revive"] as Array[String], "the game gets the revive")
	assert_true(not over.is_open(), "Game Over closed")
	assert_eq(_saved().ads_granted_on(AdService.PLACEMENT_REVIVE, DAY), 1, "the revive counted in the save")
	_clean_up([over, host])
	return true


# --- Board 2026-12-07 round 2: the whole panel and its banner in the safe area -------------
# Phase 4 (SOU-245, phase4-screens.md 1.1, 2.2, C1): the banner is a 720 x 160 picture at
# p - 80 with Game Over's stars inside its art, so the old check on the drawn ribbon's
# 61 px star reach becomes: the banner box lies inside the viewport, below the safe top,
# at the eight sizes. The tallest content fits because the panel has a fixed height.

const SIZES_8: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]
const PHASE4_INSETS: Array[Vector2] = [Vector2.ZERO, Vector2(120.0, 60.0)]


static func _insets_for(_size: Vector2i) -> Array[Vector2]:
	return PHASE4_INSETS


## The top of `screen`'s banner box, and the top of its safe area (the inset).
static func _drawn_top_and_safe_top(screen: UiScreen, insets: Vector2) -> Vector2:
	var banner: TitleBanner = screen.get_node("Safe/Layout/Panel/Banner") as TitleBanner
	return Vector2(banner.get_global_rect().position.y, insets.x)


func test_game_over_and_the_fail_overlay_fit_in_the_safe_area_with_the_ad_row() -> bool:
	var economy: Economy = _economy()
	var _stub: AdServiceDebugStub = _ads(economy)
	var host: FakeHost = _host()
	var over: GameOverScreen = await _add(OVER_SCENE) as GameOverScreen
	var fail: LevelFailScreen = await _add(FAIL_SCENE) as LevelFailScreen
	var original: Vector2i = tree().root.size
	var balance: Balance = Balance.load_default()
	for size: Vector2i in SIZES_8:
		await _resize(size)
		for insets: Vector2 in _insets_for(size):
			var tag: String = "%dx%d, insets %d/%d" % [size.x, size.y, int(insets.x), int(insets.y)]
			var screen: Rect2 = over.get_viewport().get_visible_rect()
			var safe_bottom: float = screen.size.y - insets.y
			# Game Over at its tallest: new best, a largest creature, the coin row, a
			# full book row, the Revive row.
			over.set_insets(insets.x, insets.y)
			over.show_result(123456, 123456, balance.max_size(), true)
			over.show_coins(167, 1407, false)
			over.show_book_unlocks([3, 4, 5, 6, 7, 8, 9] as Array[int], 30)
			await _settle()
			assert_true(over.revive_button().is_drawn(), "%s: the Revive row is shown" % tag)
			var tops: Vector2 = _drawn_top_and_safe_top(over, insets)
			assert_true(tops.x >= tops.y - 0.5, "%s: Game Over's banner (its stars in the art) is inside the safe area (top %.0f, safe top %.0f)" % [tag, tops.x, tops.y])
			var band: Rect2 = (over.get_node("Safe/Layout/Panel/Banner") as Control).get_global_rect()
			var p: float = float(size.y) - insets.y - 56.0 - 1560.0
			assert_true(screen.encloses(band) and absf(band.position.y - (p - 80.0)) <= 2.0 and absf(band.size.x - 720.0) <= 1.0 and absf(band.size.y - 160.0) <= 1.0, "%s: the banner is 720 x 160 at p - 80 inside the viewport (%s)" % [tag, band])
			for button: Button in [over.revive_button(), over.play_again_button(), over.home_button(), over.shop_button()]:
				var rect: Rect2 = button.get_global_rect()
				assert_true(rect.size.y >= 136.0 - 0.5, "%s: %s is at least 136 px tall" % [tag, button.text])
				assert_true(rect.position.y >= screen.size.y * 0.5 and rect.end.y <= safe_bottom, "%s: %s is in the lower half, above the safe bottom" % [tag, button.text])
			over.close()
			# The fail overlay, with each of its two rows.
			fail.set_insets(insets.x, insets.y)
			for reason: String in ["pile", "out_of_drops"]:
				fail.show_fail(reason, "score", 410, 460)
				fail.show_book_unlocks([3, 4, 5, 6, 7, 8, 9] as Array[int], 30)
				await _settle()
				var row_tag: String = "%s, fail %s" % [tag, reason]
				assert_true(fail.ad_button().is_drawn(), "%s: the row is shown" % row_tag)
				var fail_tops: Vector2 = _drawn_top_and_safe_top(fail, insets)
				assert_true(fail_tops.x >= fail_tops.y - 0.5, "%s: the fail overlay's banner is inside the safe area (top %.0f, safe top %.0f)" % [row_tag, fail_tops.x, fail_tops.y])
				for button: Button in [fail.ad_button()] + fail.buttons():
					var rect: Rect2 = button.get_global_rect()
					assert_true(rect.size.y >= 136.0 - 0.5, "%s: %s is at least 136 px tall" % [row_tag, button.text])
					assert_true(rect.end.y <= safe_bottom, "%s: %s is above the safe bottom" % [row_tag, button.text])
					# Phase 4 3.3: every button's top is below half the screen; the ad row's
					# slot is p + 408 (932 at 1080 x 1920 with insets 120 / 60, the spec's own
					# value), so the half-screen rule is the buttons'.
					if button != fail.ad_button():
						assert_true(rect.position.y >= screen.size.y * 0.5, "%s: %s is in the lower half" % [row_tag, button.text])
				fail.close()
	await _resize(original)
	_clean_up([over, fail, host])
	return true


# --- AC-36, AC-39: the level fail overlay's rows -----------------------------------------

func test_the_fail_overlay_shows_the_row_of_its_cause_and_keeps_its_four_buttons() -> bool:
	var economy: Economy = _economy()
	var stub: AdServiceDebugStub = _ads(economy)
	var host: FakeHost = _host()
	var fail: LevelFailScreen = await _add(FAIL_SCENE) as LevelFailScreen
	var original: Vector2i = tree().root.size
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		host.eligible = true
		fail.show_fail("pile", "score", 410, 460)
		await _settle()
		assert_true(fail.ad_button().is_drawn() and fail.ad_button().text == "Watch: Revive", "%s: Pile too high: Watch: Revive" % tag)
		var screen: Rect2 = fail.get_viewport().get_visible_rect()
		var row: Rect2 = fail.ad_button().get_global_rect()
		var again: Rect2 = fail.try_again_button().get_global_rect()
		assert_true(again.position.y - row.end.y >= 48.0 - 0.5, "%s: 48 px to Try again" % tag)
		var rects: Array[Rect2] = []
		for button: Button in fail.buttons():
			rects.append(button.get_global_rect())
			assert_true(screen.encloses(button.get_global_rect()) and button.get_global_rect().position.y >= screen.size.y * 0.5, "%s: %s on screen, in the lower half" % [tag, button.text])
		fail.close()
		fail.show_fail("out_of_drops", "score", 410, 460)
		await _settle()
		assert_true(fail.ad_button().is_drawn() and fail.ad_button().text == "Watch: +5 drops", "%s: Out of drops: Watch: +5 drops" % tag)
		fail.close()
		# A Survive level, or the caps used: no row; the buttons do not move.
		host.eligible = false
		fail.show_fail("out_of_drops", "survive", 41, 60)
		await _settle()
		assert_true(not fail.ad_button().visible, "%s: no row when the game offers none" % tag)
		for index: int in fail.buttons().size():
			assert_true(fail.buttons()[index].get_global_rect().is_equal_approx(rects[index]), "%s: %s keeps its place" % [tag, fail.buttons()[index].text])
		fail.close()
	await _resize(original)
	# The +5 drops reward fades the overlay out and goes to the game.
	host.eligible = true
	stub.countdown_s = 0.2
	fail.show_fail("out_of_drops", "score", 410, 460)
	await _wait_until(func() -> bool: return fail.ad_button().is_tappable())
	fail.ad_button().pressed.emit()
	await _wait_until(func() -> bool: return not fail.is_open())
	assert_eq(host.granted, ["extra_drops"] as Array[String], "+5 drops granted to the game")
	_clean_up([fail, host])
	return true


# --- AC-41: the daily chest in the Shop ----------------------------------------------------

func test_the_chest_strip_shows_only_while_claimable_and_pays_40_coins_once() -> bool:
	var economy: Economy = _economy()
	var stub: AdServiceDebugStub = _ads(economy, AdServiceDebugStub.Mode.UNAVAILABLE)
	var shop: ShopScreen = await _add(SHOP_SCENE) as ShopScreen
	shop.setup(economy)
	var original: Vector2i = tree().root.size
	for size: Vector2i in PHONE_SIZES:
		await _resize(size)
		var tag: String = "%dx%d" % [size.x, size.y]
		stub.set_mode(AdServiceDebugStub.Mode.UNAVAILABLE)
		shop.open()
		await _settle()
		assert_true(not shop.chest_visible(), "%s: no ad: no strip, nothing in its place" % tag)
		var cards: Array[Rect2] = []
		for card: ShopCard in shop.cards():
			cards.append(card.get_global_rect())
		shop.close()
		stub.set_mode(AdServiceDebugStub.Mode.AVAILABLE)
		shop.open()
		await _settle()
		assert_true(shop.chest_visible(), "%s: an unclaimed chest and an ad: the strip" % tag)
		var strip: Rect2 = shop.chest_strip().get_global_rect()
		var screen: Rect2 = shop.get_viewport().get_visible_rect()
		var panel: Rect2 = (shop.get_node("Safe/Layout/Panel") as Control).get_global_rect()
		var pill: Rect2 = shop.coin_pill().get_global_rect()
		assert_true(strip.size.is_equal_approx(Vector2(952.0, 150.0)), "%s: 952 x 150 (%s)" % [tag, strip.size])
		assert_true(screen.encloses(strip), "%s: on screen" % tag)
		assert_true(strip.position.y >= pill.end.y and strip.end.y <= panel.position.y, "%s: under the top row, above the cards" % tag)
		var button: Rect2 = shop.chest_button().get_global_rect()
		assert_true(strip.encloses(button), "%s: the Watch button fits in the strip" % tag)
		assert_eq(shop.chest_button().text, "Watch: +40 coins", "%s: Watch: +40 coins" % tag)
		for index: int in shop.cards().size():
			assert_true(shop.cards()[index].get_global_rect().is_equal_approx(cards[index]), "%s: card %d keeps its place" % [tag, index + 1])
		shop.close()
	await _resize(original)
	# Claim it.
	stub.countdown_s = 0.2
	shop.open()
	await _wait_until(func() -> bool: return shop.chest_button().is_tappable())
	var claimed: Array[int] = []
	shop.chest_claimed.connect(func(coins: int) -> void: claimed.append(coins))
	shop.chest_button().pressed.emit()
	await _wait_until(func() -> bool: return not claimed.is_empty())
	assert_eq(claimed, [40] as Array[int], "40 coins")
	assert_eq(economy.coins(), 140, "the balance rose by 40")
	var saved: ProgressStore = _saved()
	assert_eq(saved.coins, 140, "the coins are saved")
	assert_eq(saved.ads_granted_on(AdService.PLACEMENT_CHEST, DAY), 1, "with the claim, in the same file")
	await _wait_until(func() -> bool: return not shop.chest_visible())
	assert_true(not shop.chest_visible(), "the strip goes")
	shop.close()
	shop.open()
	await _settle()
	assert_true(not shop.chest_visible(), "and is not drawn again today")
	shop.close()
	_clean_up([shop])
	return true


# --- AC-44, 8.1: Settings -------------------------------------------------------------

func test_settings_shows_the_privacy_rows_only_when_needed_and_the_test_ad_rows_in_debug() -> bool:
	var economy: Economy = _economy()
	var stub: AdServiceDebugStub = _ads(economy)
	var settings: SettingsScreen = (load(SETTINGS_SCENE) as PackedScene).instantiate() as SettingsScreen
	settings.ad_service_override = stub
	settings.privacy_url = ""
	settings.set_economy(economy)
	tree().root.add_child(settings)
	await _frames(2)
	settings.open()
	assert_eq(AdService.privacy_policy_url("res://data/no_such_ad_config.json"), "", "no configuration: no URL")
	assert_true(not settings.privacy_policy_button().visible, "no URL: no Privacy policy button")
	assert_true(not settings.privacy_options_button().visible and not settings.privacy_card_visible(), "no consent entry: no Privacy options, no card")
	settings.privacy_url = "https://example.org/privacy"
	stub.privacy_required = true
	settings.open()
	assert_true(settings.privacy_policy_button().visible and settings.privacy_options_button().visible and settings.privacy_card_visible(), "both when needed")
	settings.privacy_options_button().pressed.emit()
	assert_eq(stub.privacy_shows, 1, "Privacy options reopens the consent form")
	assert_true(settings.is_open(), "and Settings stays")
	# The developer rows (debug, the stub).
	assert_true(settings.dev_ads_visible() and settings.reset_ad_counters_button().visible, "the ad mode and the reset in a debug build")
	settings.ad_mode_control().selection_changed.emit("unavailable")
	assert_eq(stub.mode_id(), "unavailable", "the ad mode sets the stub")
	settings.ad_mode_control().selection_changed.emit("closed_early")
	assert_eq(stub.mode_id(), "closed_early", "Closed early")
	economy.store.record_ad_reward(AdService.PLACEMENT_REVIVE, DAY)
	economy.store.save()
	settings.reset_ad_counters_button().pressed.emit()
	assert_eq(_saved().ads_total_on(DAY), 0, "Reset ad counters clears [ads], saved")
	_clean_up([settings])
	# A release build: no test-ad rows.
	economy = _economy()
	stub = _ads(economy)
	settings = (load(SETTINGS_SCENE) as PackedScene).instantiate() as SettingsScreen
	settings.debug_build = false
	settings.ad_service_override = stub
	settings.privacy_url = ""
	tree().root.add_child(settings)
	await _frames(2)
	settings.open()
	assert_true(not settings.dev_ads_visible() and not settings.reset_ad_counters_button().visible, "a release build hides the test-ad rows")
	# Phase 4 (phase4-screens.md 6.2, part 10, C22; SOU-248): no Developer section at all in
	# a release build (its header and Export log / Physics debug showed before).
	assert_true(settings.get_node_or_null("%DevCard") == null, "release: no DevCard")
	for node: Node in settings.find_children("*", "Button", true, false):
		assert_true(not ["Export log", "Physics debug"].has((node as Button).text), "release: no %s" % (node as Button).text)
	_clean_up([settings])
	return true


# --- The whole revive through the main scene (the Board's check) ---------------------------

func test_the_board_flow_a_revive_with_the_test_ad_in_the_main_scene() -> bool:
	var economy: Economy = _economy()
	var stub: AdServiceDebugStub = _ads(economy)
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	await _frames(1)
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	main.quits_app = false
	tree().root.add_child(main)
	var game: Node2D = main.get_node("Game") as Node2D
	var ui: UiRoot = main.get_node("Ui") as UiRoot
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	_real_economy = game.power_ups.economy
	game.power_ups.economy = economy
	ui.set_economy(economy)
	ui.show_menu(game.best_score(), false)
	await _wait_until(func() -> bool: return ui.menu_accepts_input() and not main.transitioning())
	assert_eq(stub.show_calls, 0, "no ad at launch")
	ui.menu_play_pressed.emit()
	await _wait_until(func() -> bool: return game._held != null and game.state == game.State.PLAYING)
	game.score.add(1200)
	game.score.record_size(7)
	game._start_game_over()
	await _wait_until(func() -> bool: return ui.game_over_screen.is_open())
	var row: WatchButton = ui.game_over_screen.revive_button()
	await _wait_until(func() -> bool: return row.is_tappable())
	assert_true(row.is_drawn(), "Game Over shows Watch: Revive")
	assert_eq(stub.show_calls, 0, "no ad at Game Over until the tap (AC-27)")
	assert_eq(economy.coins(), 138, "the first Game Over paid 38")
	row.pressed.emit()
	await _frames(1)
	assert_not_null(stub.panel(), "the full-screen test ad")
	var audio: AudioDirector = tree().root.get_node_or_null("Audio") as AudioDirector
	if audio != null:
		assert_true(audio.ad_muted(), "the game audio is muted during the ad")
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING)
	assert_true(not ui.game_over_screen.is_open(), "Game Over closed")
	if audio != null:
		assert_true(not audio.ad_muted(), "the audio is back")
	assert_eq(game.revives, 1, "revived")
	assert_eq(_saved().ads_granted_on(AdService.PLACEMENT_REVIVE, DAY), 1, "the revive counted for today")
	# The final end: +10, no second row, one log line.
	game.score.add(400)
	game._start_game_over()
	await _wait_until(func() -> bool: return ui.game_over_screen.is_open())
	await _settle()
	ui.game_over_screen.skip_coin_countup()
	assert_eq(ui.game_over_screen.coin_text(), "+10", "the second Game Over counts +10")
	assert_eq(economy.coins(), 148, "48 in all")
	assert_true(not row.visible, "no second Revive row")
	var lines: PackedStringArray = (game.playtest_log as PlaytestLog).read_lines()
	assert_eq(lines.size(), 2, "one log line for the revived game")
	if lines.size() == 2:
		var fields: PackedStringArray = lines[1].split(",")
		assert_eq(fields[PlaytestLog.COLUMNS.find("revives")], "1", "revives 1")
		assert_eq(fields[PlaytestLog.COLUMNS.find("ad_offers")], "1", "ad_offers 1")
		assert_eq(fields[PlaytestLog.COLUMNS.find("ad_taps")], "1", "ad_taps 1")
		assert_eq(fields[PlaytestLog.COLUMNS.find("ad_rewards")], "1", "ad_rewards 1")
	assert_eq(stub.show_calls, 1, "exactly one ad, the one tapped")
	await step_physics(2)
	tree().paused = false
	tree().root.remove_child(main)
	game.power_ups.new_game()
	game.power_ups.economy = _real_economy
	main.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_clean_up([])
	return true
