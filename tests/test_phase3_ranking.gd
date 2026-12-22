extends TestCase
## SOU-237: the Phase 3 Ranking screen (docs/design/phase3-revamp/phase3-design.md part 7
## and 8, R18 to R29; the Board's notes on the Task win over the spec: the podium steps are
## the art as drawn, fitted to the 288 px columns by their aspect, with the name and the
## value on the step's own plates and the medal above; the empty state keeps its texts).
## The podium's parts at the four sizes with and without insets, the player on the podium,
## the 2- and 3-row answers, the state scenes, the real rectangles of the labels, the
## podium entry and the motion stopping while the screen is hidden, Reduce Motion and the
## render tool. Rectangles are the real `get_global_rect()` of the nodes after the screen
## opened and settled. Every save is a per-process test file.

const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]
const INSETS: Array[Vector2] = [Vector2.ZERO, Vector2(120.0, 60.0)]
const OWN_ART: String = "res://assets/ui/art/phase3/rank_own.png"
const STEP_ARTS: Array[String] = ["res://assets/ui/art/phase3/podium_1.png", "res://assets/ui/art/phase3/podium_2.png", "res://assets/ui/art/phase3/podium_3.png"]
const MEDAL_ARTS: Array[String] = ["res://assets/ui/art/phase3/medal_1.png", "res://assets/ui/art/phase3/medal_2.png", "res://assets/ui/art/phase3/medal_3.png"]
const STAR_ART: String = "res://assets/ui/art/star.svg"
## podium_n drawn at 288 wide: 300 / 250 / 220 x 288 / 304.
const STEP_HEIGHTS: Array[float] = [284.2105, 236.8421, 208.4211]
## The podium entry (0.6 s) and the row fade are over after this.
const ENTRY_DONE_S: float = 0.8

var _progress_path: String = TestCase.unique_user_path("test_phase3_ranking_progress.cfg")
var _settings_path: String = TestCase.unique_user_path("test_phase3_ranking_settings.cfg")
var _ui: UiRoot = null
var _stub: LeaderboardServiceStub = null
var _original_size: Vector2i = Vector2i.ZERO


## These sample tweens over process frames (see TestCase.real_time_tests).
func real_time_tests() -> Array[String]:
	return [
		"test_r28_the_podium_rises_once_per_opening",
		"test_r29_close_stops_every_tween_and_reduce_motion_stands_still",
	]


# --- Helpers ---------------------------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_settings_path))


## The UI root on a test progress file with the debug stub signed in (opted in unless
## `opted_in` is false); `best` is the stub's accepted best (0: no entry).
func _start(best: int = 0, opted_in: bool = true) -> UiRoot:
	_remove_files()
	_stub = LeaderboardServiceStub.new()
	_stub.open_panel = false
	_stub.set_mode(LeaderboardServiceStub.Mode.SIGNED_IN)
	if best > 0:
		_stub.accepted[LeaderboardService.BOARD_BEST] = best
	LeaderboardService.set_shared(_stub)
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
	store.starter_granted = true
	store.leaderboard_opted_in = opted_in
	store.save()
	_ui = (load(UI_SCENE) as PackedScene).instantiate() as UiRoot
	_ui.setup(SettingsStore.load_from(_settings_path), null, Economy.new(store, balance))
	_original_size = tree().root.size
	tree().root.add_child(_ui)
	_ui.ranking_screen.follow_system_motion = false
	_ui.ranking_screen.reduce_motion = false
	await _frames(2)
	return _ui


func _stop() -> bool:
	tree().root.size = _original_size
	if _ui != null:
		_ui.ranking_screen.close()
		tree().root.remove_child(_ui)
		_ui.free()
		_ui = null
	await _frames(2)
	LeaderboardService.set_shared(null)
	_stub = null
	_remove_files()
	return true


func _frames(count: int) -> void:
	for _frame: int in count:
		await tree().process_frame


## The Ranking at `size` with `insets` (after the resize, which re-pushes 0 / 0), opened
## from the menu and settled past the podium's entry.
func _open_at(size: Vector2i, insets: Vector2) -> RankingScreen:
	tree().root.size = size
	await _frames(4)
	var screen: RankingScreen = _ui.ranking_screen
	screen.set_insets(insets.x, insets.y)
	_ui.show_menu(0, false)
	for _frame: int in range(90):
		if _ui.menu_accepts_input():
			break
		await step_physics(1)
	await _frames(3)
	_ui.menu_screen.leaderboard_button().pressed.emit()
	await tree().create_timer(ENTRY_DONE_S).timeout
	await _frames(2)
	return screen


func _close() -> void:
	_ui.ranking_screen.back_button().pressed.emit()
	await _frames(2)


func _tag(size: Vector2i, insets: Vector2) -> String:
	return "%dx%d T%d/B%d" % [size.x, size.y, int(insets.x), int(insets.y)]


func _rect(control: Control) -> Rect2:
	return control.get_global_rect()


func _near(actual: float, expected: float, tolerance: float = 2.0) -> bool:
	return absf(actual - expected) <= tolerance


func _font(label: Label) -> int:
	return label.get_theme_font_size("font_size")


## The width of the label's text at its font size.
func _text_width(label: Label) -> float:
	return label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _font(label)).x


## Every TextureRect and NinePatchRect texture under `node` that is drawn.
func _drawn_textures(node: Node) -> Array[String]:
	var out: Array[String] = []
	for child: Node in node.find_children("*", "", true, false):
		if child is CanvasItem and not (child as CanvasItem).is_visible_in_tree():
			continue
		if child is TextureRect and (child as TextureRect).texture != null:
			out.append((child as TextureRect).texture.resource_path)
		elif child is NinePatchRect and (child as NinePatchRect).texture != null:
			out.append((child as NinePatchRect).texture.resource_path)
	return out


# --- R20, R21: the podium --------------------------------------------------------------------

## With the stub's 20 rows: a podium block as wide as the panel's inner width at scroll 0,
## columns 2, 1, 3 at x 0..288, 308..596, 616..904, the steps as drawn (288 wide, by their
## aspect) bottom-aligned, medals 112 / 96 / 96 (no numeral: Board) above the steps, each
## name on its step's name plate and each value on its value band (real label rectangles,
## after their font sizes changed), 17 rows from rank 4 under it, the last row reachable.
func test_r20_the_podium_block_columns_steps_medals_and_plates_at_every_size() -> bool:
	await _start()
	var factor: float = 288.0 / 304.0
	for insets: Vector2 in INSETS:
		for size: Vector2i in SIZES:
			var tag: String = _tag(size, insets)
			var screen: RankingScreen = await _open_at(size, insets)
			screen.list().scroll_vertical = 0
			await _frames(2)
			var podium: RankingPodium = screen.podium()
			assert_true(screen.podium_visible(), "%s: the podium" % tag)
			var panel: Rect2 = _rect(screen.list_panel())
			var inner_left: float = panel.position.x + 24.0
			var block: Rect2 = _rect(podium)
			assert_true(_near(block.position.x, inner_left) and _near(block.size.x, 904.0), "%s: the block is the inner width, 904 (%s)" % [tag, block])
			assert_true(_near(block.position.y, panel.position.y + 24.0), "%s: the head of the list at scroll 0" % tag)
			assert_true(_near(block.size.y, RankingTokens.podium_height(), 0.5), "%s: the block's height" % tag)
			assert_true(_rect(screen.list()).grow(0.5).encloses(block), "%s: fully visible at scroll 0" % tag)
			var floor_y: float = block.end.y
			var lefts: Array[float] = [0.0, 308.0, 616.0]
			for slot: int in range(3):
				var rank: int = [2, 1, 3][slot]
				var column: Rect2 = _rect(podium.column(rank))
				assert_true(_near(column.position.x - inner_left, lefts[slot]) and _near(column.size.x, 288.0), "%s: column %d at x %d..%d (%s)" % [tag, rank, int(lefts[slot]), int(lefts[slot]) + 288, column])
				var step: TextureRect = podium.step(rank)
				var step_rect: Rect2 = _rect(step)
				assert_eq(step.texture.resource_path, STEP_ARTS[rank - 1], "%s: step %d is podium_%d" % [tag, rank, rank])
				assert_true(_near(step_rect.size.x, 288.0, 0.5) and _near(step_rect.size.y, STEP_HEIGHTS[rank - 1], 0.5), "%s: step %d drawn 288 x %.1f by its aspect (%s)" % [tag, rank, STEP_HEIGHTS[rank - 1], step_rect.size])
				assert_true(_near(step_rect.end.y, floor_y, 0.5), "%s: step %d on the floor line" % [tag, rank])
				var medal: RankingMedal = podium.medal(rank)
				var medal_rect: Rect2 = _rect(medal)
				var side: float = 112.0 if rank == 1 else 96.0
				assert_true(_near(medal_rect.size.x, side, 0.5) and _near(medal_rect.size.y, side, 0.5), "%s: medal %d is %d" % [tag, rank, int(side)])
				assert_eq(medal.art().texture.resource_path, MEDAL_ARTS[rank - 1], "%s: medal_%d" % [tag, rank])
				# Board, SOU-237 (was "the numeral %d inside its medal"): no numeral on the medal;
				# the picture is its only child, the rank is read out by name.
				assert_true(_no_numeral(medal), "%s: no numeral drawn on medal %d" % [tag, rank])
				assert_eq(String(medal.accessibility_name), "Rank %d" % rank, "%s: medal %d reads Rank %d" % [tag, rank, rank])
				assert_true(_near(medal_rect.get_center().y, step_rect.position.y - 52.0 * factor, 0.5), "%s: medal %d centred 52 file px above its step" % [tag, rank])
				assert_true(block.grow(0.5).encloses(medal_rect), "%s: medal %d inside the block" % [tag, rank])
				# The name on the step's name plate, the value on its value band.
				var name_plate: Rect2 = Rect2(step_rect.position + Vector2(24.0, 70.0) * factor, Vector2(256.0, 56.0) * factor)
				var band: Rect2 = Rect2(step_rect.position + Vector2(44.0, 146.0) * factor, Vector2(216.0, 54.0) * factor)
				var name_label: Label = podium.name_label(rank)
				assert_eq(name_label.text, LeaderboardServiceStub.fake_name(rank), "%s: the name of rank %d" % [tag, rank])
				assert_true(name_plate.grow(0.5).encloses(_rect(name_label)), "%s: name %d on its plate (%s in %s)" % [tag, rank, _rect(name_label), name_plate])
				assert_eq(_font(name_label), 36, "%s: name %d at 36" % [tag, rank])
				var value: Label = podium.value_label(rank)
				assert_eq(value.text, UiFormat.score(LeaderboardServiceStub.fake_value(LeaderboardService.BOARD_BEST, LeaderboardService.WINDOW_ALL, rank)), "%s: the value of rank %d" % [tag, rank])
				assert_true(band.grow(0.5).encloses(_rect(value)), "%s: value %d on its band (%s in %s)" % [tag, rank, _rect(value), band])
				assert_true(_text_width(value) <= _rect(value).size.x + 0.5, "%s: value %d fully drawn at %d" % [tag, rank, _font(value)])
				assert_true(_font(value) >= 30 and _font(value) <= 40, "%s: value %d between 30 and 40" % [tag, rank])
				assert_true(_rect(value).get_center().y > _rect(name_label).get_center().y, "%s: the value under the name" % tag)
			# 1st stands highest.
			assert_true(_rect(podium.step(1)).position.y < _rect(podium.step(2)).position.y and _rect(podium.step(2)).position.y < _rect(podium.step(3)).position.y, "%s: 1st highest, then 2nd, then 3rd" % tag)
			# 17 rows from rank 4 under the podium, the last one reachable.
			var rows: Array[RankingRow] = screen.list_rows()
			assert_true(rows.size() == 17 and rows[0].rank == 4, "%s: 17 rows from rank 4" % tag)
			assert_true(_rect(rows[0]).position.y >= block.end.y - 0.5, "%s: the rows under the podium" % tag)
			screen.list().scroll_vertical = 100000
			await _frames(2)
			assert_true(_rect(screen.list()).grow(0.5).encloses(_rect(rows[16])), "%s: the last row is reachable" % tag)
			assert_true(_rect(podium).end.y <= _rect(screen.list()).position.y + 0.5, "%s: the podium scrolls with the rows" % tag)
			await _close()
	return await _stop()


## R21: a column holds only its step, its medal and the `rank_own` mark (and the star icon
## on Total stars, 7.3); no avatar or image URL is requested (the service interface is the
## stub's own: names, ranks, values).
func test_r21_a_column_draws_only_its_step_medal_mark_and_star() -> bool:
	await _start(100000)
	var screen: RankingScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	var podium: RankingPodium = screen.podium()
	for rank: int in range(1, 4):
		var allowed: Array[String] = [STEP_ARTS[rank - 1], MEDAL_ARTS[rank - 1], OWN_ART, STAR_ART]
		for path: String in _drawn_textures(podium.column(rank)):
			assert_true(allowed.has(path), "column %d draws only its own parts (%s)" % [rank, path])
	for row: Dictionary in screen.model().rows:
		for key: String in row.keys():
			assert_true(["rank", "name", "value", "is_player"].has(key), "a row holds no picture (%s)" % key)
	# Total stars: the star after each podium value.
	screen.tab_button(LeaderboardService.BOARD_STARS).pressed.emit()
	await tree().create_timer(0.3).timeout
	for rank: int in range(1, 4):
		assert_true(podium.star(rank).is_visible_in_tree(), "Total stars: the star on column %d" % rank)
		assert_true(_rect(podium.step(rank)).encloses(_rect(podium.star(rank))), "inside its step")
	await _close()
	return await _stop()


## R22: the player at rank 2 carries `rank_own` on the podium (over the step's plates, the
## name and value on it); the pinned row shows rank 2 and the same value; no list row and
## no other column carries the mark.
func test_r22_the_player_on_the_podium_carries_the_own_mark() -> bool:
	await _start(100000)
	for insets: Vector2 in INSETS:
		for size: Vector2i in SIZES:
			var tag: String = _tag(size, insets)
			var screen: RankingScreen = await _open_at(size, insets)
			var podium: RankingPodium = screen.podium()
			for rank: int in range(1, 4):
				assert_eq(podium.outlined(rank), rank == 2, "%s: the mark on column %d %s" % [tag, rank, rank == 2])
			var mark: NinePatchRect = podium.own_mark(2)
			assert_eq(mark.texture.resource_path, OWN_ART, "%s: rank_own" % tag)
			var mark_rect: Rect2 = _rect(mark)
			assert_true(_rect(podium.column(2)).grow(0.5).encloses(mark_rect), "%s: the mark inside its column" % tag)
			assert_true(mark_rect.encloses(_rect(podium.name_label(2))) and mark_rect.encloses(_rect(podium.value_label(2))), "%s: the name and value on the mark" % tag)
			assert_eq(podium.name_label(2).text, "Player", "%s: the service's display name stays (the stub's player has none)" % tag)
			assert_eq(podium.value_label(2).text, "100 000", "%s: the player's value" % tag)
			assert_true(screen.own_row().rank_text() == "2" and screen.own_row().value_text() == "100 000", "%s: the pinned row agrees" % tag)
			for row: RankingRow in screen.list_rows():
				assert_true(not row.outlined() and row.plate_texture().resource_path != OWN_ART, "%s: no list row carries the mark" % tag)
			await _close()
	return await _stop()


## R20: with a 3-row answer, a podium and an empty list; with a 2-row answer, no podium and
## the medals in the rows (the rows on their own plates), the number beside each medal.
func test_r20_three_rows_are_a_podium_and_two_rows_are_medal_rows() -> bool:
	await _start()
	_ui.leaderboard.ranking.top_rows = 3
	var screen: RankingScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	assert_true(screen.podium_visible() and screen.list_rows().is_empty(), "3 rows: a podium and an empty list")
	await _close()
	_ui.leaderboard.ranking.top_rows = 2
	_ui.leaderboard.ranking.clear_cache()
	screen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	var rows: Array[RankingRow] = screen.list_rows()
	assert_true(not screen.podium_visible() and rows.size() == 2, "2 rows: no podium")
	for index: int in range(rows.size()):
		var row: RankingRow = rows[index]
		var tag: String = "rank %d" % (index + 1)
		assert_true(row.has_medal(), "%s: its medal" % tag)
		assert_eq(row.medal().art().texture.resource_path, MEDAL_ARTS[index], "medal_%d" % (index + 1))
		# Board, SOU-237 (was "its medal with the numeral", the numeral inside the medal): no
		# numeral on the medal; the rank column shows the number beside it (and screen readers
		# read the row's rank text).
		assert_true(_no_numeral(row.medal()), "%s: no numeral drawn on the medal" % tag)
		var number: Label = row.rank_label()
		assert_true(number.is_visible_in_tree() and row.rank_text() == str(index + 1), "%s: the rank text reads %d (%s)" % [tag, index + 1, row.rank_text()])
		var number_rect: Rect2 = _rect(number)
		var medal_rect: Rect2 = _rect(row.medal())
		assert_true(number_rect.end.x <= medal_rect.position.x + 0.5, "%s: the number left of the medal, not over it (%s, %s)" % [tag, number_rect, medal_rect])
		assert_true(_text_width(number) <= number_rect.size.x + 0.5, "%s: the number fully drawn at %d" % [tag, _font(number)])
		assert_true(_rect(row).grow(0.5).encloses(number_rect) and _rect(row).grow(0.5).encloses(medal_rect), "%s: the number and the medal inside the row" % tag)
	await _close()
	return await _stop()


## True when the medal draws only its picture: no Label (or any other node) on it.
func _no_numeral(medal: RankingMedal) -> bool:
	for child: Node in medal.find_children("*", "", true, false):
		if child != medal.art():
			return false
	return true


# --- R18, R19, R24: labels, the caption and the state scenes at every size -----------------------

## The real rectangles of the header's labels and the own row's labels at every size: the
## title inside the ribbon, the caption and "Not up to date" inside the caption line, the
## chip's word inside the chip, the own row's rank, "You" and value inside the own row.
func test_r19_the_header_and_own_row_labels_sit_inside_their_plates_at_every_size() -> bool:
	await _start(50000)
	for insets: Vector2 in INSETS:
		for size: Vector2i in SIZES:
			var tag: String = _tag(size, insets)
			var screen: RankingScreen = await _open_at(size, insets)
			assert_eq(screen.title_label().text, "Ranking", "%s: the ribbon reads Ranking" % tag)
			assert_true(_rect(screen.title_ribbon()).encloses(_rect(screen.title_label())), "%s: the title inside the ribbon" % tag)
			assert_true(_text_width(screen.title_label()) <= _rect(screen.title_label()).size.x + 0.5, "%s: the title fully drawn" % tag)
			# The 40 px outlined line is 49 px tall in the font: inside the 48 px line within 7.2's 2 px.
			assert_true(_rect(screen.caption_line()).grow(2.0).encloses(_rect(screen.caption_label())), "%s: the caption inside its line (%s in %s)" % [tag, _rect(screen.caption_label()), _rect(screen.caption_line())])
			assert_true(_text_width(screen.caption_label()) <= _rect(screen.caption_label()).size.x, "%s: the caption fits" % tag)
			assert_eq(_font(screen.caption_label()), 40, "%s: caption 40" % tag)
			var chip: BookChip = screen.test_chip()
			assert_true(_rect(chip).grow(0.5).encloses(_rect(chip.word_label())), "%s: Test data inside its chip" % tag)
			assert_true(_rect(chip).position.x > _rect(screen.title_ribbon()).end.x, "%s: the chip right of the ribbon" % tag)
			var own: RankingRow = screen.own_row()
			for label: Label in [own.rank_label(), own.name_label(), own.value_label()]:
				assert_true(_rect(own).grow(0.5).encloses(_rect(label)), "%s: own row %s inside the row" % [tag, label.name])
			assert_eq(own.plate_texture().resource_path, OWN_ART, "%s: the own row on rank_own" % tag)
			var row: RankingRow = screen.list_rows()[0]
			for label: Label in [row.rank_label(), row.name_label(), row.value_label()]:
				assert_true(_rect(row).grow(0.5).encloses(_rect(label)), "%s: row %s inside the row" % [tag, label.name])
			await _close()
	# Stale: "Not up to date" on the right of the line.
	var screen: RankingScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	screen.model().stale = true
	screen.model().changed.emit()
	await _frames(2)
	assert_true(screen.stale_label().is_visible_in_tree() and screen.stale_label().text == "Not up to date", "stale: Not up to date")
	assert_true(_rect(screen.caption_line()).grow(2.0).encloses(_rect(screen.stale_label())), "inside the caption line")
	await _close()
	return await _stop()


## R24 (7.6): Empty, Signed out, Offline and Error show `state_scene` inside the panel, the
## state's creature on the scene (no bubble: only its base and eyes), and the message and the
## second line inside the scene, under the creature, not overlapping; texts unchanged.
func test_r24_each_state_shows_its_scene_creature_and_texts_inside_the_panel() -> bool:
	var cases: Array[Array] = [
		["empty", LeaderboardServiceStub.Mode.EMPTY, "octopus", "No scores yet", "Be the first!"],
		["signed_out", LeaderboardServiceStub.Mode.SIGNED_OUT, "turtle", "Sign in with Google Play Games to see the ranking.", "Signing in is optional."],
		["offline", LeaderboardServiceStub.Mode.OFFLINE, "crab", "No connection", ""],
		["error", LeaderboardServiceStub.Mode.ERROR, "puffer", "Can't load the ranking", ""],
	]
	for case: Array in cases:
		await _start(0, case[0] != "signed_out")
		await _frames(2)
		_stub.set_mode(case[1] as LeaderboardServiceStub.Mode)
		for insets: Vector2 in INSETS:
			for size: Vector2i in SIZES:
				var tag: String = "%s %s" % [case[0], _tag(size, insets)]
				var screen: RankingScreen = await _open_at(size, insets)
				assert_eq(screen.state(), String(case[0]), "%s: the state" % tag)
				var scene: Rect2 = _rect(screen.state_scene())
				var panel: Rect2 = _rect(screen.list_panel())
				assert_true(screen.state_scene().is_visible_in_tree(), "%s: the scene is drawn" % tag)
				assert_true(panel.grow(-23.5).encloses(scene), "%s: the scene inside the panel's inner area (%s in %s)" % [tag, scene, panel])
				assert_true(_near(scene.size.x / scene.size.y, 952.0 / 1000.0, 0.01), "%s: the scene keeps its aspect" % tag)
				assert_true(_near(scene.get_center().x, panel.get_center().x, 1.0), "%s: centred" % tag)
				var picture: Control = screen.state_picture()
				assert_true(scene.encloses(_rect(picture)), "%s: the creature on the scene" % tag)
				assert_true(_rect(picture).size.x <= 260.5, "%s: the body box at most 260" % tag)
				assert_eq(screen.state_creature_texture().resource_path, RankingScreen.CREATURE_ART % [case[2], "base"], "%s: the %s" % [tag, case[2]])
				assert_true(picture.find_children("Bubble*", "", true, false).is_empty(), "%s: no bubble" % tag)
				var message: Label = screen.state_message_label()
				assert_eq(message.text, String(case[3]), "%s: the message" % tag)
				assert_true(scene.encloses(_rect(message)), "%s: the message on the scene (%s in %s)" % [tag, _rect(message), scene])
				assert_true(_rect(message).position.y >= _rect(picture).end.y + 6.0, "%s: under the creature and its bob" % tag)
				assert_eq(screen.state_sub(), String(case[4]), "%s: the second line" % tag)
				if not String(case[4]).is_empty():
					var sub: Rect2 = _rect(screen.state_sub_label())
					assert_true(scene.encloses(sub), "%s: the second line on the scene" % tag)
					assert_true(sub.position.y >= _rect(message).end.y + 11.5, "%s: 12 under the message" % tag)
				await _close()
		await _stop()
	# Loading: the skeleton and no scene; List: neither.
	await _start()
	await _frames(2)
	_stub.slow_s = 5.0
	_stub.set_mode(LeaderboardServiceStub.Mode.SLOW)
	_ui.show_menu(0, false)
	for _frame: int in range(90):
		if _ui.menu_accepts_input():
			break
		await step_physics(1)
	_ui.menu_screen.leaderboard_button().pressed.emit()
	await _frames(2)
	var loading: RankingScreen = _ui.ranking_screen
	assert_true(loading.skeleton().is_visible_in_tree() and not loading.state_scene().is_visible_in_tree(), "Loading: the skeleton, no scene")
	for row: Node in loading.skeleton().get_children():
		assert_eq((row as RankingRow).plate_texture().resource_path, "res://assets/ui/art/phase3/rank_row.png", "a skeleton row on rank_row")
	await _close()
	return await _stop()


## Sign in reads "Signing in…" at 0.7 alpha while it is pending, and is back at 1 after.
func test_sign_in_is_dimmed_to_0_7_while_pending() -> bool:
	await _start(0, false)
	_stub.set_mode(LeaderboardServiceStub.Mode.SIGNED_OUT)
	var screen: RankingScreen = await _open_at(Vector2i(1080, 1920), Vector2.ZERO)
	screen.sign_in_button().pressed.emit()
	assert_true(screen.sign_in_button().text == "Signing in…" and is_equal_approx(screen.sign_in_button().modulate.a, 0.7), "pending: Signing in… at 0.7")
	await _frames(5)
	assert_true(screen.sign_in_button().text == "Sign in" and is_equal_approx(screen.sign_in_button().modulate.a, 1.0), "answered: Sign in at 1")
	await _close()
	return await _stop()


# --- R28, R29: motion ------------------------------------------------------------------------------

## The podium entry once per opening: the columns' alpha goes 0 to 1 and they move up 40 px,
## 3rd first, 1st last; the medals pop; all settled within 0.7 s. Another chip and back
## shows the podium with no rise; reopening plays it again.
func test_r28_the_podium_rises_once_per_opening() -> bool:
	await _start()
	tree().root.size = Vector2i(1080, 1920)
	await _frames(4)
	_ui.show_menu(0, false)
	for _frame: int in range(90):
		if _ui.menu_accepts_input():
			break
		await step_physics(1)
	var screen: RankingScreen = _ui.ranking_screen
	_ui.menu_screen.leaderboard_button().pressed.emit()
	var podium: RankingPodium = screen.podium()
	for _frame: int in range(30):
		if podium.is_animating():
			break
		await tree().process_frame
	assert_true(podium.is_animating(), "the entry runs on the first list")
	var final_y: float = 0.0
	# Early in the entry: the 3rd column is ahead of the 1st.
	await tree().create_timer(0.1).timeout
	var third: Control = podium.column(3)
	var first: Control = podium.column(1)
	assert_true(third.modulate.a > first.modulate.a, "3rd first (%.2f > %.2f)" % [third.modulate.a, first.modulate.a])
	assert_true(first.position.y > final_y + 20.0, "the 1st still low (%.1f)" % first.position.y)
	await tree().create_timer(0.7).timeout
	assert_true(not podium.is_animating(), "settled within 0.7 s")
	for rank: int in range(1, 4):
		assert_true(is_equal_approx(podium.column(rank).modulate.a, 1.0) and is_equal_approx(podium.column(rank).position.y, final_y), "column %d in place" % rank)
		assert_true(podium.medal(rank).scale.is_equal_approx(Vector2.ONE), "medal %d at 1" % rank)
	# Another chip and back: no rise.
	screen.chip_button(LeaderboardService.WINDOW_WEEK).pressed.emit()
	await _frames(3)
	screen.chip_button(LeaderboardService.WINDOW_ALL).pressed.emit()
	await _frames(3)
	assert_true(not podium.is_animating(), "a later list: no rise")
	assert_true(is_equal_approx(podium.column(1).position.y, final_y), "the columns stay in place")
	await _close()
	# Reopening plays it again.
	_ui.menu_screen.leaderboard_button().pressed.emit()
	for _frame: int in range(30):
		if podium.is_animating():
			break
		await tree().process_frame
	assert_true(podium.is_animating(), "reopening plays the entry again")
	await tree().create_timer(ENTRY_DONE_S).timeout
	await _close()
	return await _stop()


## After `close()` no tween of the screen is valid (rays, podium, fade, pulse) and `_process`
## is off; after `open()` the rays run. Under Reduce Motion the podium does not rise, and the
## state creature stands still; without it the creature bobs at most 6 px.
func test_r29_close_stops_every_tween_and_reduce_motion_stands_still() -> bool:
	await _start()
	tree().root.size = Vector2i(1080, 1920)
	await _frames(4)
	_ui.show_menu(0, false)
	for _frame: int in range(90):
		if _ui.menu_accepts_input():
			break
		await step_physics(1)
	var screen: RankingScreen = _ui.ranking_screen
	_ui.menu_screen.leaderboard_button().pressed.emit()
	await _frames(4)
	assert_true(screen.backdrop().is_moving(), "open: the rays drift")
	assert_true(screen.is_processing(), "open: the screen polls")
	await _close()
	for tween: Tween in screen.motion_tweens():
		assert_true(not tween.is_valid(), "closed: no tween runs")
	assert_true(not screen.podium().is_animating(), "closed: the podium stands")
	assert_true(not screen.backdrop().is_moving() and not screen.is_processing(), "closed: no rays, no _process")
	# Reduce Motion: no rise.
	screen.follow_system_motion = false
	screen.reduce_motion = true
	_ui.leaderboard.ranking.clear_cache()
	_ui.menu_screen.leaderboard_button().pressed.emit()
	await _frames(4)
	screen.reduce_motion = true
	assert_true(not screen.podium().is_animating(), "Reduce Motion: no rise")
	assert_true(not screen.backdrop().is_moving(), "Reduce Motion: the rays stand")
	await _close()
	# The state creature: bobs within 6 px, stands under Reduce Motion.
	_stub.set_mode(LeaderboardServiceStub.Mode.EMPTY)
	_ui.leaderboard.ranking.clear_cache()
	screen.reduce_motion = false
	_ui.menu_screen.leaderboard_button().pressed.emit()
	await _frames(4)
	var picture: Control = screen.state_picture()
	var ys: Array[float] = []
	for _step: int in range(12):
		await tree().create_timer(0.1).timeout
		ys.append(picture.position.y)
	var spread: float = ys.max() - ys.min()
	assert_true(spread > 1.0 and spread <= 12.5, "the creature bobs, at most +/- 6 px (%.1f)" % spread)
	await _close()
	assert_true(not screen.is_processing(), "closed: the bob stops")
	_ui.leaderboard.ranking.clear_cache()
	_ui.menu_screen.leaderboard_button().pressed.emit()
	await _frames(2)
	screen.reduce_motion = true
	var still: float = picture.position.y
	await tree().create_timer(0.5).timeout
	assert_true(absf(picture.position.y - still) < 0.01 or screen.state() != RankingModel.STATE_EMPTY, "Reduce Motion: the creature stands")
	await _close()
	return await _stop()


# --- The render tool -----------------------------------------------------------------------------

## The render tool's Ranking cases build and check headless (no picture is read or written);
## its code names no screen class (a `--script` main script is compiled before the autoloads).
func test_the_render_tool_builds_and_checks_the_ranking_cases() -> bool:
	var path: String = "res://tools/render_phase3.gd"
	var source: String = FileAccess.get_file_as_string(path)
	var code: String = ""
	for line: String in source.split("\n"):
		var cut: int = line.find("#")
		code += (line if cut < 0 else line.substr(0, cut)) + "\n"
	for name: String in ["UiRoot", "RankingScreen", "RankingRow", "RankingPodium", "RankingMedal", "RankingChoiceButton"]:
		assert_true(not code.contains(name), "the tool's code does not name %s" % name)
	assert_true(source.contains("--audio-driver Dummy"), "the run command is muted")
	var script: GDScript = load(path) as GDScript
	assert_true(script != null and script.can_instantiate(), "the tool's script loads")
	var renderer_script: GDScript = script.get_script_constant_map().get("Renderer") as GDScript if script != null else null
	assert_true(renderer_script != null, "the tool has its Renderer")
	if renderer_script == null:
		return true
	var all_cases: Array = renderer_script.get_script_constant_map().get("RANKING_CASES", []) as Array
	for case_name: String in ["rank_list", "rank_player2", "rank_two_rows", "rank_stars", "rank_signed_out", "rank_empty", "rank_offline", "rank_error", "rank_loading"]:
		assert_true(all_cases.has(case_name), "the tool renders %s" % case_name)
	var renderer: Object = renderer_script.new()
	renderer.set("capture", false)
	var only: Array[Vector2i] = [Vector2i(1080, 1920)]
	renderer.set("sizes", only)
	var cases: Array[String] = ["rank_list", "rank_player2", "rank_empty"]
	renderer.set("cases", cases)
	await renderer.call("render_all", tree().root)
	assert_eq(int(renderer.get("failures")), 0, "the tool's checks pass headless")
	assert_eq((renderer.get("written") as Array).size(), 6, "three cases at one size, without and with insets")
	LeaderboardService.set_shared(null)
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
