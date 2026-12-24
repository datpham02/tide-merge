extends TestCase
## SOU-247: the Phase 4 HUD and power-up tray (docs/design/phase4-revamp/phase4-screens.md
## part 4; acceptance C13 to C17, C29, C32). Today's rectangles on the Phase 4 art at the
## four sizes with and without insets (C13, C14), the plates and their 70 % ceiling over the
## water (C13), the Phase 3 icons, the badges and the armed ring (C15), the goal pill's one
## width, the hint text in its real room and the amber plate (C16), the pool below the wall
## top (C17), the Board's 16 px between a number and its icon, Reduce Motion and nothing
## looping while hidden (4.3, part 8), and the render tool's HUD cases. Rectangles are the
## real `get_global_rect()` of a stand-alone HUD bound to a test `PowerUps` and, in a level,
## to a stand-in game. The save is a per-process test file.

const HUD_SCENE: String = "res://scenes/ui/hud/hud.tscn"
const ART: String = "res://assets/ui/art/phase4/"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640), Vector2i(1440, 1920)]
const PHONE_SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1080, 2640)]
const INSETS: Array[Vector2] = [Vector2.ZERO, Vector2(120.0, 60.0)]
## The highest tide line at T = 0 (part 9), by screen height.
const TIDE_TOP: Dictionary = {1920: 560.0, 2400: 1040.0, 2640: 1280.0}
const POP: String = PowerUps.POP
const SHRINK: String = PowerUps.SHRINK
const WAVE: String = PowerUps.WAVE

var _progress_path: String = TestCase.unique_user_path("test_phase4_hud_progress.cfg")
var _original_size: Vector2i = Vector2i.ZERO
var _nodes: Array[Node] = []


## These sample tweens over process frames (see TestCase.real_time_tests).
func real_time_tests() -> Array[String]:
	return ["test_reduce_motion_stops_the_drops_pulse_and_the_halo_pulse"]


## Stands for the game behind the HUD in a level: the signals the HUD binds to, the mode
## and the two boon events.
class FakeGame:
	extends Node

	signal level_started(level_id: String)
	signal level_drops_changed(drops_left: int, warning: bool)
	signal level_end_window_changed(seconds_left: float, total: float)
	signal level_goal_progress(goal_type: String, value: int, target: int)
	signal level_won(level_id: String, stars: int, new_stars: int, coins: int)
	signal level_failed(level_id: String, reason: String)
	signal gift_in_next(special: int)
	signal level_assist_changed(available: bool)
	signal assist_armed_changed(armed: bool)

	var bloom: FakeEvent = FakeEvent.new()
	var slack: FakeEvent = FakeEvent.new()
	var textures: Variant = null

	func in_level_mode() -> bool:
		return true

	func tap_assist_slot() -> void:
		pass

	func power_up_targets(_kind: String) -> Array[Piece]:
		return []


class FakeEvent:
	extends RefCounted

	var enabled: bool = true
	var warning: bool = false
	var active: bool = false
	var warning_left: float = 1.0
	var effect_left: float = 6.0
	var warn_s: float = 2.0
	var duration_s: float = 10.0
	var end_warn_s: float = 1.0

	func is_warning() -> bool:
		return warning

	func is_active() -> bool:
		return active


# --- Helpers -------------------------------------------------------------------------------------

func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))


func _machine(pop: int = 2, shrink: int = 1, wave: int = 3) -> PowerUps:
	_remove_files()
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
	store.starter_granted = true
	store.power_ups[POP] = pop
	store.power_ups[SHRINK] = shrink
	store.power_ups[WAVE] = wave
	store.save()
	var machine: PowerUps = PowerUps.new(balance, Economy.new(store, balance), WaveMeter.new(balance))
	machine.set_enabled(true)
	return machine


func _hud(machine: PowerUps = null) -> HudScreen:
	_original_size = tree().root.size
	var hud: HudScreen = (load(HUD_SCENE) as PackedScene).instantiate() as HudScreen
	tree().root.add_child(hud)
	_nodes.append(hud)
	hud.bind_power_ups(machine if machine != null else _machine())
	await _frames(3)
	return hud


## Level mode on a stand-in game, a Score goal, both chips showing.
func _level(hud: HudScreen) -> FakeGame:
	var game: FakeGame = FakeGame.new()
	tree().root.add_child(game)
	_nodes.append(game)
	hud.bind_game(game)
	hud.on_level_started("3-5")
	hud.on_level_goal_progress("score", 410, 460)
	hud.on_level_drops_changed(12, false)
	hud.on_score_changed(410, 0)
	game.bloom.warning = true
	game.slack.active = true
	await _frames(3)
	return game


func _end() -> bool:
	tree().root.size = _original_size
	for node: Node in _nodes:
		if is_instance_valid(node):
			if node is HudScreen:
				(node as HudScreen).clear_toast()
				(node as HudScreen).bind_game(null)
			if node.get_parent() != null:
				node.get_parent().remove_child(node)
			node.free()
	_nodes.clear()
	_remove_files()
	return true


func _frames(count: int) -> void:
	for _i: int in count:
		await tree().process_frame


func _seconds(seconds: float) -> void:
	await tree().create_timer(seconds).timeout


func _layout(hud: HudScreen, size: Vector2i, insets: Vector2) -> void:
	tree().root.size = size
	await _frames(3)
	hud.set_insets(insets.x, insets.y)
	await _frames(4)


func _tag(size: Vector2i, insets: Vector2) -> String:
	return "%dx%d T%d" % [size.x, size.y, int(insets.x)]


func _rect(hud: HudScreen, unique_name: String) -> Rect2:
	return (hud.get_node("%" + unique_name) as Control).get_global_rect()


func _near_rect(actual: Rect2, expected: Rect2, tolerance: float = 1.0) -> bool:
	return absf(actual.position.x - expected.position.x) <= tolerance and absf(actual.position.y - expected.position.y) <= tolerance \
			and absf(actual.size.x - expected.size.x) <= tolerance and absf(actual.size.y - expected.size.y) <= tolerance


## The score's drawn digits at the peak of their bump (as test_level_hud).
func _score_peak_box(hud: HudScreen) -> Rect2:
	var label: ScoreDisplay = hud.get_node("%ScoreLabel") as ScoreDisplay
	var rect: Rect2 = label.get_global_rect()
	var font: Font = label.get_theme_font("font")
	var font_size: int = label.get_theme_font_size("font_size")
	var outline: float = float(label.get_theme_constant("outline_size"))
	var line_top: float = rect.get_center().y - font.get_height(font_size) * 0.5
	var baseline: float = line_top + font.get_ascent(font_size) + baseline_drop(font, font_size)
	var width: float = label.visual_width()
	# A Baloo 2 digit, generous (SOU-269; 0.75 for Fredoka).
	var height: float = 0.68 * float(font_size) + outline
	var box: Rect2 = Rect2(rect.get_center().x - width * 0.5, baseline - height + outline * 0.5, width, height)
	var pivot: Vector2 = rect.get_center()
	return Rect2(pivot + (box.position - pivot) * UiMotion.BUMP_PEAK, box.size * UiMotion.BUMP_PEAK)


## The rectangles of 4.2 at width `w` and top inset `t` (the Next side keeps its distance
## to the right edge, as the top bar's HBox does).
func _expected(w: float, t: float) -> Dictionary:
	var next_left: float = w - 24.0 - 208.0
	return {
		"PauseButton": Rect2(24.0, t + 8.0, 136.0, 136.0),
		"BestPanel": Rect2(Vector2(176.0, t + 8.0), UiTokens.HUD_BEST_PILL),
		"Porthole": Rect2(next_left, t + 8.0, 208.0, 208.0),
		"NextTag": Rect2(next_left + 104.0 - 68.0, t + 168.0, 136.0, 56.0),
		"PowerButton": Rect2(next_left + 38.0, t + 236.0, 132.0, 132.0),
		"HintPill": Rect2(462.0, t + 24.0, next_left - 16.0 - 462.0, 106.0),
	}


func _texture_path(texture: Texture2D) -> String:
	return texture.resource_path if texture != null else ""


func _style_path(control: Control, style_name: String) -> String:
	var style: StyleBoxTexture = control.get_theme_stylebox(style_name) as StyleBoxTexture
	return _texture_path(style.texture) if style != null else ""


# --- C13: today's rectangles on the Phase 4 art ----------------------------------------------------

func test_c13_the_hud_keeps_todays_rectangles_at_every_size() -> bool:
	var hud: HudScreen = await _hud()
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			await _layout(hud, size, insets)
			var tag: String = _tag(size, insets)
			hud.call("_show_hint", "Tap a piece")
			await _frames(2)
			var expected: Dictionary = _expected(float(size.x), insets.x)
			for unique_name: String in expected:
				var actual: Rect2 = _rect(hud, unique_name)
				assert_true(_near_rect(actual, expected[unique_name]), "%s: %s at %s (%s)" % [tag, unique_name, expected[unique_name], actual])
			assert_eq(_rect(hud, "NextHolder"), _rect(hud, "Porthole"), "%s: the porthole fills the Next box" % tag)
			hud.call("_hide_hint")
			hud.open_fan()
			await _seconds(UiTokens.FAN_OPEN_S + 0.15)
			var centre: Vector2 = hud.power_button().get_global_rect().get_center()
			for index: int in 3:
				var kind: String = [POP, SHRINK, WAVE][index]
				var slot_rect: Rect2 = hud.slot(kind).get_global_rect()
				assert_true(slot_rect.get_center().distance_to(centre + UiTokens.FAN_OFFSETS[index]) <= 1.0, "%s: %s at the button + %s (%s)" % [tag, kind, UiTokens.FAN_OFFSETS[index], slot_rect])
				assert_true(is_equal_approx(slot_rect.size.x, 132.0) and is_equal_approx(slot_rect.size.y, 132.0), "%s: %s is 132" % [tag, kind])
			hud.close_fan()
			await _seconds(UiTokens.FAN_OPEN_S + 0.1)
	return _end()


func test_c13_c14_the_goal_pill_and_the_chips_at_every_size() -> bool:
	var hud: HudScreen = await _hud()
	var game: FakeGame = await _level(hud)
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			await _layout(hud, size, insets)
			var tag: String = _tag(size, insets)
			var t: float = insets.x
			assert_true(_near_rect(hud.goal_pill_rect(), Rect2(176.0, t + 8.0, 392.0, 144.0)), "%s: the goal pill is 392 x 144 at (176, T + 8) (%s)" % [tag, hud.goal_pill_rect()])
			var bloom: Rect2 = hud.bloom_chip().get_global_rect()
			var slack: Rect2 = hud.slack_chip().get_global_rect()
			assert_true(hud.bloom_chip().visible and hud.slack_chip().visible, "%s: both chips show" % tag)
			assert_true(_near_rect(bloom, Rect2(24.0, t + 278.0, 152.0, 96.0)), "%s: Bloom at (24, T + 278), 152 x 96 (%s)" % [tag, bloom])
			assert_true(_near_rect(slack, Rect2(186.0, t + 278.0, 200.0, 96.0)), "%s: Slack at (186, T + 278), 200 x 96 (%s)" % [tag, slack])
			# C14: the chips meet neither the score, the goal pill nor the tray.
			var score: Rect2 = _score_peak_box(hud)
			for chip: Rect2 in [bloom, slack]:
				assert_true(not chip.intersects(score), "%s: chip %s clears the score %s" % [tag, chip, score])
				assert_true(not chip.intersects(hud.goal_pill_rect()), "%s: chip %s clears the goal pill" % [tag, chip])
				assert_true(not chip.intersects(hud.tray().get_global_rect()), "%s: chip %s clears the tray" % [tag, chip])
			# The level hint slot: from the goal pill's right + 16 to the Next side - 16.
			var slot: Rect2 = hud.toast_rect()
			assert_true(absf(slot.position.x - 584.0) <= 1.0 and absf(slot.end.x - (float(size.x) - 248.0)) <= 1.0, "%s: the level hint slot is x 584 to W - 248 (%s)" % [tag, slot])
	# Slack alone sits at (24, T + 278).
	game.bloom.warning = false
	await _frames(2)
	assert_true(not hud.bloom_chip().visible and hud.slack_chip().visible, "Slack alone")
	assert_true(absf(hud.slack_chip().get_global_rect().position.x - 24.0) <= 1.0, "Slack alone at x 24")
	return _end()


func test_c14_a_top_inset_moves_the_top_bar_the_tray_and_the_chips_by_120() -> bool:
	var hud: HudScreen = await _hud()
	await _level(hud)
	for size: Vector2i in SIZES:
		await _layout(hud, size, Vector2.ZERO)
		# The score's bump of the last change has ended.
		await _seconds(0.5)
		var names: Array[String] = ["PauseButton", "GoalPanel", "Porthole", "NextTag", "PowerButton", "ToastSlot", "ScoreLabel"]
		var before: Dictionary = {}
		for unique_name: String in names:
			before[unique_name] = _rect(hud, unique_name)
		before["Bloom"] = hud.bloom_chip().get_global_rect()
		before["Slack"] = hud.slack_chip().get_global_rect()
		await _layout(hud, size, Vector2(120.0, 60.0))
		var after: Dictionary = {}
		for unique_name: String in names:
			after[unique_name] = _rect(hud, unique_name)
		after["Bloom"] = hud.bloom_chip().get_global_rect()
		after["Slack"] = hud.slack_chip().get_global_rect()
		for key: String in before:
			var moved: Rect2 = (before[key] as Rect2)
			moved.position.y += 120.0
			assert_true(_near_rect(after[key], moved), "%dx%d: %s moves down 120 and nothing else (%s -> %s)" % [size.x, size.y, key, before[key], after[key]])
	return _end()


func test_c13_the_plates_are_the_phase4_art() -> bool:
	var hud: HudScreen = await _hud()
	var pause: Button = hud.pause_button()
	assert_eq(_style_path(pause, "normal"), ART + "hud_pause.png", "Pause is hud_pause")
	assert_eq(_style_path(pause, "pressed"), ART + "hud_pause_pressed.png", "pressed: hud_pause_pressed")
	assert_true(pause.icon == null and pause.text == "", "the bars are in the art")
	for unique_name: String in ["BestPanel", "GoalPanel", "HintPill"]:
		assert_eq(_style_path(hud.get_node("%" + unique_name) as Control, "panel"), ART + "hud_pill.png", "%s is on hud_pill" % unique_name)
	assert_eq(_style_path(hud.get_node("%NextTag") as Control, "panel"), ART + "hud_next_tag.png", "the NEXT tag")
	assert_eq(_texture_path((hud.get_node("%Porthole") as TextureRect).texture), ART + "hud_porthole.png", "the porthole picture")
	assert_true(not (hud.get_node("%NextView") as CreaturePreview).porthole, "the code-drawn porthole is retired")
	var tag_label: Label = hud.get_node("%NextCaption") as Label
	assert_eq(tag_label.text, "NEXT", "the tag reads NEXT")
	assert_eq(tag_label.get_theme_font_size("font_size"), 42, "NEXT at 42")
	assert_true(_rect(hud, "NextTag").encloses(tag_label.get_global_rect().grow(-0.5)), "NEXT fits its tag")
	assert_eq(_texture_path(hud.power_button().plate().texture), ART + "tray_button.png", "the button's plate")
	for kind: String in [POP, SHRINK, WAVE, PowerUpSlot.ASSIST]:
		assert_eq(_texture_path(hud.slot(kind).plate().texture), ART + "tray_slot.png", "%s slot plate" % kind)
	assert_eq(_texture_path(hud.bloom_chip().plate().texture), ART + "hud_chip.png", "the Bloom chip plate")
	assert_eq(_texture_path(hud.slack_chip().plate().texture), ART + "hud_chip.png", "the Slack chip plate")
	assert_true(hud.bloom_chip().plate().show_behind_parent, "the chip's plate is behind its ring")
	assert_true(hud.show_book_toast(5), "the Book toast shows")
	var toast: BookToast = hud.toast_slot_child()
	assert_eq(_style_path(toast, "panel"), ART + "hud_toast.png", "the toast is on hud_toast")
	await _frames(3)
	assert_true(toast.size.x <= 371.0 and toast.size.y <= 107.0, "the toast keeps its 370 x 106 (%s)" % toast.size)
	var best_caption: Label = hud.get_node("%BestPanel").find_child("BestCaption", true, false) as Label
	assert_eq(best_caption.get_theme_font_size("font_size"), UiTokens.HUD_BEST_CAPTION_FONT, "BEST at 36")
	assert_eq((hud.get_node("%BestLabel") as Label).get_theme_font_size("font_size"), UiTokens.HUD_BEST_VALUE_FONT, "the Best value at 52")
	return _end()


## C13: no pixel of a glass plate over the water above alpha 0.7 in its middle region (the
## stretch cell of a nine-patch, the central half of a picture).
func test_c13_the_glass_plates_are_at_most_70_percent_opaque() -> bool:
	var regions: Dictionary = {
		"hud_pill.png": UiTokens.HUD_PILL_MARGINS,
		"hud_chip.png": UiTokens.HUD_CHIP_MARGINS,
		"hud_toast.png": UiTokens.HUD_TOAST_MARGINS,
		"tray_button.png": Vector4(-1.0, 0.0, 0.0, 0.0),
		"tray_slot.png": Vector4(-1.0, 0.0, 0.0, 0.0),
	}
	for file: String in regions:
		var texture: Texture2D = load(ART + file) as Texture2D
		var image: Image = texture.get_image()
		assert_true(image != null and not image.is_empty(), "%s reads" % file)
		if image == null or image.is_empty():
			continue
		image.decompress()
		var margins: Vector4 = regions[file]
		var area: Rect2i
		if margins.x < 0.0:
			area = Rect2i(image.get_width() / 4, image.get_height() / 4, image.get_width() / 2, image.get_height() / 2)
		else:
			area = Rect2i(int(margins.x), int(margins.y), image.get_width() - int(margins.x + margins.z), image.get_height() - int(margins.y + margins.w))
		var highest: float = 0.0
		for y: int in range(area.position.y, area.end.y):
			for x: int in range(area.position.x, area.end.x):
				highest = maxf(highest, image.get_pixel(x, y).a)
		assert_true(highest <= UiTokens.SLOT_PLATE_ALPHA + 1.0 / 255.0, "%s: the middle is at most 70 %% opaque (%.3f)" % [file, highest])
	return true


# --- C15: icons, badges, armed -------------------------------------------------------------------

func test_c15_slot_icons_badges_and_the_armed_ring() -> bool:
	var machine: PowerUps = _machine(2, 0, 3)
	var hud: HudScreen = await _hud(machine)
	assert_eq(PowerUpButton.ICON_PATH, "res://assets/icons/powerup_button/powerup_button_b_shell.svg", "the button's icon file is unchanged")
	var icons: Dictionary = {POP: "shop_icon_pop.png", SHRINK: "shop_icon_shrink.png", WAVE: "shop_icon_wave.png", PowerUpSlot.ASSIST: "shop_icon_pop.png"}
	hud.on_level_assist_changed(true)
	hud.open_fan()
	await _seconds(UiTokens.FAN_OPEN_S + 0.15)
	for kind: String in icons:
		var slot: PowerUpSlot = hud.slot(kind)
		assert_eq(_texture_path(slot.icon_rect().texture), "res://assets/ui/art/phase3/" + icons[kind], "%s: the Phase 3 Shop icon" % kind)
		assert_true(is_equal_approx(slot.icon_rect().size.x, 104.0) and is_equal_approx(slot.icon_rect().size.y, 104.0), "%s: the icon box is 104" % kind)
	for kind: String in [POP, SHRINK, WAVE]:
		var slot: PowerUpSlot = hud.slot(kind)
		var badge: NinePatchRect = slot.badge()
		assert_eq(_texture_path(badge.texture), ART + "tray_badge.png", "%s: the count on tray_badge" % kind)
		assert_true(is_equal_approx(badge.size.y, 44.0) and badge.size.x >= 60.0, "%s: the badge is 60 x 44 at least (%s)" % [kind, badge.size])
		var slot_rect: Rect2 = slot.get_global_rect()
		var badge_rect: Rect2 = badge.get_global_rect()
		assert_true(absf(badge_rect.end.x - (slot_rect.end.x - 4.0)) <= 1.0 and absf(badge_rect.position.y - (slot_rect.position.y + 4.0)) <= 1.0, "%s: the badge sits 4 px in at the top right (%s in %s)" % [kind, badge_rect, slot_rect])
		var label: Label = slot.badge_label()
		assert_eq(label.get_theme_color("font_color"), UiTokens.WHITE, "%s: white on navy" % kind)
		assert_eq(label.get_theme_font_size("font_size"), 38, "%s: 38 px" % kind)
		var font: Font = label.get_theme_font("font")
		assert_true(font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 38).x <= badge.size.x, "%s: the count fits its badge" % kind)
	assert_eq(hud.slot(POP).badge_text(), "×2", "Pop x2")
	assert_eq(hud.slot(SHRINK).badge_text(), "×0", "Shrink x0")
	assert_true(is_equal_approx(hud.slot(SHRINK).slot_alpha(), UiTokens.SLOT_DIM_ALPHA), "none left: the slot at 0.4")
	var assist: PowerUpSlot = hud.slot(PowerUpSlot.ASSIST)
	assert_eq(_texture_path(assist.badge().texture), ART + "tray_badge_free.png", "FREE on tray_badge_free")
	assert_true(is_equal_approx(assist.badge().size.y, 44.0), "the FREE tag is 44 tall, as the x2 badge (Board review 2)")
	assert_eq(assist.badge_label().get_theme_color("font_color"), UiTokens.NAVY, "FREE is navy")
	assert_eq(assist.badge_label().get_theme_font_size("font_size"), 25, "FREE at 25")
	assert_true(assist.ribbon_visible() and assist.free_label_visible() and assist.glow_visible(), "the assist keeps its ribbon, FREE and gold outline")
	# Armed: the gold ring behind the slot, 148 centred, and the 12 px lift.
	for kind: String in [POP, SHRINK, WAVE]:
		assert_true(not hud.slot(kind).armed_ring().visible, "%s: no ring at rest" % kind)
	machine.tap_slot(POP)
	await _seconds(UiTokens.SLOT_LIFT_S + 0.1)
	var pop: PowerUpSlot = hud.slot(POP)
	assert_true(pop.is_armed(), "Pop is armed")
	var ring: TextureRect = pop.armed_ring()
	assert_true(ring.visible and is_equal_approx(ring.modulate.a, 1.0), "the armed ring shows in full")
	assert_eq(_texture_path(ring.texture), ART + "tray_slot_armed.png", "tray_slot_armed")
	assert_true(is_equal_approx(ring.size.x, 148.0) and is_equal_approx(ring.size.y, 148.0), "the ring is 148")
	var body: Rect2 = pop.plate().get_global_rect()
	assert_true(ring.get_global_rect().get_center().distance_to(body.get_center()) <= 0.5, "centred on the slot")
	assert_true(is_equal_approx(pop.body_offset().y, -12.0), "lifted 12 px (%s)" % pop.body_offset())
	assert_true(hud.hint_visible() and hud.hint_text() == "Tap a piece", "the hint pill")
	for kind: String in [SHRINK, WAVE]:
		assert_true(not hud.slot(kind).armed_ring().visible, "%s: only the armed slot has the ring" % kind)
	return _end()


# --- C16: the goal pill, the hint text, the amber plate --------------------------------------------

func test_c16_the_goal_pill_keeps_392_by_144_for_every_goal_and_drops() -> bool:
	var hud: HudScreen = await _hud()
	await _level(hud)
	for size: Vector2i in PHONE_SIZES:
		await _layout(hud, size, Vector2.ZERO)
		var goals: Array = [["score", 0, 460], ["score", 1680, 1680], ["make", 0, 9], ["make", 9, 9], ["survive", 6, 60], ["survive", 90, 90]]
		for goal: Array in goals:
			for drops: int in [0, 5, 9, 10, 56, 99, 120]:
				hud.on_level_goal_progress(goal[0], goal[1], goal[2])
				hud.on_level_drops_changed(drops, drops <= 5)
				await _frames(2)
				var pill: Rect2 = hud.goal_pill_rect()
				var where: String = "%dx%d %s drops %d" % [size.x, size.y, goal, drops]
				assert_true(_near_rect(pill, Rect2(176.0, 8.0, 392.0, 144.0)), "%s: 392 x 144 at (176, 8) (%s)" % [where, pill])
				assert_eq(hud.drops_plate() != null, hud.drops_amber(), "%s: hud_chip_amber exactly when amber" % where)
				if hud.drops_amber():
					assert_eq(_texture_path(hud.drops_plate()), ART + "hud_chip_amber.png", "%s: the amber plate" % where)
	return _end()


func test_c16_the_hint_text_fits_its_real_room_in_both_modes() -> bool:
	var hud: HudScreen = await _hud()
	for size: Vector2i in SIZES:
		for level: bool in [false, true]:
			if level:
				await _level(hud)
			else:
				hud.set_level_mode(false)
			await _layout(hud, size, Vector2.ZERO)
			for text: String in [HudScreen.HINT_TARGET, HudScreen.HINT_WAVE]:
				hud.call("_show_hint", text)
				await _frames(3)
				var where: String = "%dx%d %s '%s'" % [size.x, size.y, "level" if level else "endless", text]
				var slot_width: float = hud.toast_rect().size.x
				assert_true(is_equal_approx(hud.hint_text_room(), slot_width - 48.0), "%s: the room is the slot's real width - 48 (%.0f)" % [where, hud.hint_text_room()])
				assert_true(hud.hint_text_width() <= hud.hint_text_room() + 0.5, "%s: the text (%.0f) fits the room (%.0f)" % [where, hud.hint_text_width(), hud.hint_text_room()])
				assert_true(hud.hint_font_size() >= UiTokens.HINT_FONT_MIN and hud.hint_font_size() <= UiTokens.FONT_CAPTION, "%s: 42 down to 30 (%d)" % [where, hud.hint_font_size()])
				var pill: Rect2 = hud.hint_rect()
				assert_true(pill.grow(0.5).encloses(hud.get_node("%HintLabel").get_global_rect()), "%s: the words stay in the pill" % where)
				assert_true(_near_rect(pill, hud.toast_rect()), "%s: the pill fills its slot (%s vs %s)" % [where, pill, hud.toast_rect()])
				assert_true(hud.hint_line_count() <= 2, "%s: at most two lines" % where)
				hud.call("_hide_hint")
	return _end()


# --- C17: the pool below the wall top ----------------------------------------------------------------

func test_c17_below_the_wall_top_only_todays_hud_parts_and_all_above_the_tide() -> bool:
	var hud: HudScreen = await _hud()
	await _level(hud)
	hud.on_level_assist_changed(true)
	for size: Vector2i in PHONE_SIZES:
		await _layout(hud, size, Vector2.ZERO)
		hud.call("_show_hint", "Tap a piece")
		await _frames(2)
		var tag: String = "%dx%d" % [size.x, size.y]
		for unique_name: String in ["PauseButton", "GoalPanel", "HintPill", "Porthole", "NextTag"]:
			assert_true(_rect(hud, unique_name).end.y <= 300.0, "%s: %s ends above y 300 (%s)" % [tag, unique_name, _rect(hud, unique_name)])
		assert_true(_score_peak_box(hud).end.y <= 300.0, "%s: the score ends above y 300" % tag)
		assert_true(absf(hud.power_button().get_global_rect().end.y - 368.0) <= 1.0, "%s: only the button's bottom 8 px pass y 360" % tag)
		for chip: EventChip in [hud.bloom_chip(), hud.slack_chip()]:
			assert_true(absf(chip.get_global_rect().end.y - 374.0) <= 1.0, "%s: %s ends at 374 (14 px past 360)" % [tag, chip.name])
		hud.call("_hide_hint")
		hud.open_fan()
		await _seconds(UiTokens.FAN_OPEN_S + 0.15)
		var tide: float = TIDE_TOP[size.y]
		var bottoms: Dictionary = {POP: 368.0, PowerUpSlot.ASSIST: 368.0, SHRINK: 508.0, WAVE: 553.0}
		for kind: String in bottoms:
			var rect: Rect2 = hud.slot(kind).get_global_rect()
			assert_true(absf(rect.end.y - bottoms[kind]) <= 1.0, "%s: %s ends at %.0f (%s)" % [tag, kind, bottoms[kind], rect])
			assert_true(rect.end.y < tide, "%s: %s above the highest tide line %.0f" % [tag, kind, tide])
		for control: Control in hud.find_children("*", "Control", true, false):
			if control.is_visible_in_tree() and control.mouse_filter == Control.MOUSE_FILTER_STOP and control != hud.get_node("%FanScrim"):
				assert_true(control.get_global_rect().end.y < tide, "%s: %s above the tide line (%s)" % [tag, control.name, control.get_global_rect()])
		hud.close_fan()
		await _seconds(UiTokens.FAN_OPEN_S + 0.1)
	return _end()


# --- The Board's notes: numbers and icons 16 apart ---------------------------------------------

func test_board_a_number_and_the_icon_beside_it_are_16_px_apart() -> bool:
	var hud: HudScreen = await _hud()
	var game: FakeGame = await _level(hud)
	for drops: int in [0, 9, 56, 120]:
		hud.on_level_drops_changed(drops, false)
		await _frames(2)
		var label: Label = hud.get_node("%DropsLabel") as Label
		var font: Font = label.get_theme_font("font")
		var text_width: float = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label.get_theme_font_size("font_size")).x
		var rect: Rect2 = label.get_global_rect()
		var text_left: float = rect.get_center().x - text_width * 0.5
		var ring: Rect2 = _rect(hud, "DropsRing")
		assert_true(text_left - ring.end.x >= 16.0 - 0.5, "drops %d: the number is %.1f px from the drop icon" % [drops, text_left - ring.end.x])
	for goal: Array in [["score", 0, 460], ["score", 0, 1680], ["survive", 6, 60], ["survive", 90, 90]]:
		hud.on_level_goal_progress(goal[0], goal[1], goal[2])
		await _frames(2)
		var label: Label = hud.get_node("%GoalLabel") as Label
		var font: Font = label.get_theme_font("font")
		var text_width: float = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label.get_theme_font_size("font_size")).x
		var text_left: float = label.get_global_rect().get_center().x - text_width * 0.5
		var icon: Rect2 = _rect(hud, "GoalIcon") if goal[0] == "score" else _rect(hud, "GoalRing")
		assert_true(text_left - icon.end.x >= 16.0 - 0.5, "%s: the goal number is %.1f px from its icon" % [goal, text_left - icon.end.x])
		assert_true(text_left + text_width <= hud.get_node("%GoalDivider").get_global_rect().position.x, "%s: the number ends before the divider" % [goal])
	for chip: EventChip in [hud.bloom_chip(), hud.slack_chip()]:
		assert_true(chip.text_left() - chip.ring_right() >= 16.0 - 0.5, "%s: the text is %.1f px from the ring" % [chip.name, chip.text_left() - chip.ring_right()])
		assert_true(chip.text_fits() and chip.text_font_size() >= 36, "%s: its text still fits at 36 or more" % chip.name)
	assert_true(game != null, "the level ran on the stand-in game")
	return _end()


## The Board's render reviews (hud_assist). 1: the gift bow lay over the FREE pill ("EREE").
## 2: the word filled its pill and the pill sat off-centre, touching the Pop icon's spark.
## FREE is now a gift tag in the x2 badge's family: as tall as x2 (4 px), the text 50 to 65 %
## of the pill's height, 8 px or more at each end and 3 px above and below the word, centred
## on the slot (2 px) across its top edge, half above and half below, 4 px or more from the
## icon's drawn pixels. The bow is tied on its left end (a third of the bow's ink over the
## pill) and stays 4 px from the word and the icon's drawn pixels. Nothing touches another
## slot. At the four sizes with and without insets, fan open.
func test_board_the_free_tag_is_an_x2_badge_with_the_bow_on_its_end() -> bool:
	var hud: HudScreen = await _hud()
	await _level(hud)
	hud.on_level_assist_changed(true)
	var assist: PowerUpSlot = hud.slot(PowerUpSlot.ASSIST)
	var bow_image: Image = _image(assist.ribbon().texture)
	var icon_image: Image = _image(assist.icon_rect().texture)
	assert_true(not bow_image.is_empty() and not icon_image.is_empty(), "the bow's and the icon's pictures read")
	if bow_image.is_empty() or icon_image.is_empty():
		return _end()
	for size: Vector2i in SIZES:
		for insets: Vector2 in INSETS:
			await _layout(hud, size, insets)
			hud.open_fan()
			await _seconds(UiTokens.FAN_OPEN_S + PowerUpSlot.PULSE_S + 0.2)
			var tag: String = _tag(size, insets)
			assert_true(assist.ribbon_visible() and assist.free_label_visible(), "%s: the bow and FREE show" % tag)
			var slot_rect: Rect2 = assist.plate().get_global_rect()
			var pill: Rect2 = assist.badge().get_global_rect()
			var x2: Rect2 = hud.slot(POP).badge().get_global_rect()
			var bow: Rect2 = _ink(assist.ribbon(), bow_image)
			var icon: Rect2 = _ink(assist.icon_rect(), icon_image)
			var label: Label = assist.badge_label()
			var font: Font = label.get_theme_font("font")
			var font_size: int = label.get_theme_font_size("font_size")
			# The word's glyph box: its advance less the trailing letter space, ascent to descent.
			var text_width: float = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x - float(UiTokens.TRAY_FREE_SPACING)
			var line: Rect2 = label.get_global_rect()
			var top: float = line.get_center().y - font.get_height(font_size) * 0.5
			var word: Rect2 = Rect2(line.get_center().x - (text_width + float(UiTokens.TRAY_FREE_SPACING)) * 0.5, top, text_width, font.get_ascent(font_size) + font.get_descent(font_size))
			assert_eq(label.text, "FREE", "%s: uppercase FREE" % tag)
			# 1. The x2 badge's family.
			assert_true(absf(pill.size.y - x2.size.y) <= 4.0, "%s: the FREE tag is %.0f tall, the x2 badge %.0f (4 px)" % [tag, pill.size.y, x2.size.y])
			var ratio: float = float(font_size) / pill.size.y
			assert_true(ratio >= 0.5 and ratio <= 0.65, "%s: the text is %.2f of the pill's height (0.5 to 0.65)" % [tag, ratio])
			assert_true(word.position.x - pill.position.x >= 8.0 and pill.end.x - word.end.x >= 8.0, "%s: 8 px or more at each end (word %s, pill %s)" % [tag, word, pill])
			assert_true(word.position.y - pill.position.y >= 3.0 and pill.end.y - word.end.y >= 3.0, "%s: 3 px or more above and below the word (word %s, pill %s)" % [tag, word, pill])
			# 2. Balance.
			assert_true(absf(pill.get_center().x - slot_rect.get_center().x) <= 2.0, "%s: the pill is centred on the slot (%s, slot %s)" % [tag, pill, slot_rect])
			assert_true(absf(pill.get_center().y - slot_rect.position.y) <= 0.5, "%s: the pill straddles the top edge, half above and half below (%s, slot %s)" % [tag, pill, slot_rect])
			assert_true(not pill.grow(4.0).intersects(icon), "%s: the pill %s is 4 px or more from the Pop icon and its spark %s" % [tag, pill, icon])
			# 3. The bow on the pill's left end.
			assert_true(absf((bow.end.x - pill.position.x) - bow.size.x / 3.0) <= 2.0, "%s: a third of the bow lies over the pill (bow %s, pill %s)" % [tag, bow, pill])
			assert_true(absf(bow.get_center().y - pill.get_center().y) <= 2.0, "%s: the bow is centred on the pill's middle line (bow %s, pill %s)" % [tag, bow, pill])
			assert_true(not bow.grow(4.0).intersects(word), "%s: the bow %s is 4 px or more from the word %s" % [tag, bow, word])
			assert_eq(_ink_pixels(assist.icon_rect(), icon_image, bow.grow(4.0)), 0, "%s: no drawn icon pixel within 4 px of the bow %s" % [tag, bow])
			# 4. Nothing touches another slot or leaves the screen.
			for kind: String in [POP, SHRINK, WAVE]:
				var other: Rect2 = hud.slot(kind).get_global_rect()
				assert_true(not bow.intersects(other) and not pill.intersects(other), "%s: the bow and the tag clear the %s slot" % [tag, kind])
			var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(size))
			assert_true(screen.encloses(bow) and screen.encloses(pill), "%s: the bow and the tag are on screen" % tag)
			hud.close_fan()
			await _seconds(UiTokens.FAN_OPEN_S + 0.1)
	return _end()


func _image(texture: Texture2D) -> Image:
	var image: Image = texture.get_image() if texture != null else null
	if image == null:
		return Image.new()
	image.decompress()
	return image


## The global rectangle of the picture's drawn (used) pixels, fitted into its box by aspect.
func _ink(picture: TextureRect, image: Image) -> Rect2:
	var box: Rect2 = picture.get_global_rect()
	var factor: float = minf(box.size.x / float(image.get_width()), box.size.y / float(image.get_height()))
	var offset: Vector2 = box.position + (box.size - Vector2(image.get_size()) * factor) * 0.5
	var used: Rect2 = Rect2(image.get_used_rect())
	return Rect2(offset + used.position * factor, used.size * factor)


## How many of the picture's drawn pixels (alpha over 0.1) fall inside `area` (global).
func _ink_pixels(picture: TextureRect, image: Image, area: Rect2) -> int:
	var box: Rect2 = picture.get_global_rect()
	var factor: float = minf(box.size.x / float(image.get_width()), box.size.y / float(image.get_height()))
	var offset: Vector2 = box.position + (box.size - Vector2(image.get_size()) * factor) * 0.5
	var from: Vector2i = Vector2i(((area.position - offset) / factor).floor()).clamp(Vector2i.ZERO, image.get_size())
	var to: Vector2i = Vector2i(((area.end - offset) / factor).ceil()).clamp(Vector2i.ZERO, image.get_size())
	var count: int = 0
	for y: int in range(from.y, to.y):
		for x: int in range(from.x, to.x):
			if image.get_pixel(x, y).a > 0.1:
				count += 1
	return count


# --- 4.3 and part 8: Reduce Motion, nothing running while hidden ----------------------------------------

func test_reduce_motion_stops_the_drops_pulse_and_the_halo_pulse() -> bool:
	var hud: HudScreen = await _hud()
	await _level(hud)
	hud.reduce_motion = true
	hud.on_level_drops_changed(4, true)
	hud.on_wave_changed(40, 40, true)
	var chip: Control = hud.get_node("%DropsChip") as Control
	var largest: float = 1.0
	for _i: int in 40:
		await tree().process_frame
		largest = maxf(largest, chip.scale.x)
	assert_true(hud.drops_amber() and is_equal_approx(largest, 1.0), "Reduce Motion: amber with no pulse (peak %.3f)" % largest)
	var button: PowerUpButton = hud.power_button()
	assert_true(button.is_glowing() and not button.is_pulsing(), "Reduce Motion: the halo shows steady, no pulse")
	assert_true(is_equal_approx(button.get_node("Body").rotation, 0.0), "no wobble")
	hud.reduce_motion = false
	await _frames(2)
	assert_true(button.is_glowing() and button.is_pulsing(), "motion on: the halo pulses again")
	largest = 1.0
	for _i: int in 40:
		await tree().process_frame
		largest = maxf(largest, chip.scale.x)
	assert_true(largest > 1.02, "motion on: the drops part pulses (peak %.3f)" % largest)
	# Part 8: nothing loops while the HUD is hidden; it starts again when shown.
	hud.close()
	await _frames(2)
	assert_true(button.is_glowing() and not button.is_pulsing(), "hidden: no looping tween")
	assert_true(chip.scale.is_equal_approx(Vector2.ONE), "hidden: the drops part rests")
	hud.visible = true
	await _frames(2)
	assert_true(button.is_pulsing(), "shown again: the pulse runs")
	return _end()


# --- C32: the render tool -------------------------------------------------------------------------------

func test_c32_the_render_tool_renders_every_hud_case_headless() -> bool:
	var path: String = "res://tools/render_phase4.gd"
	var source: String = FileAccess.get_file_as_string(path)
	var code: String = ""
	for line: String in source.split("\n"):
		var cut: int = line.find("#")
		code += (line if cut < 0 else line.substr(0, cut)) + "\n"
	for name: String in ["UiRoot", "HudScreen"]:
		assert_true(not code.contains(name), "the tool's code does not name %s" % name)
	assert_true(source.contains("--screen=hud") and source.contains("--audio-driver Dummy"), "the HUD run command is documented, muted")
	var script: GDScript = load(path) as GDScript
	var renderer_script: GDScript = script.get_script_constant_map().get("Renderer") as GDScript if script != null else null
	assert_true(renderer_script != null, "the tool has its Renderer")
	if renderer_script == null:
		return true
	var constants: Dictionary = renderer_script.get_script_constant_map()
	var hud_cases: Array = constants.get("HUD_CASES", []) as Array
	for case_name: String in ["hud_endless", "hud_toast", "hud_level", "hud_level_amber", "hud_fan_armed", "hud_assist", "hud_hint_level"]:
		assert_true(hud_cases.has(case_name), "the tool renders %s" % case_name)
	assert_eq(renderer_script.call("cases_of", "hud"), hud_cases, "--screen=hud renders the HUD cases")
	var renderer: Object = renderer_script.new()
	renderer.set("capture", false)
	var sizes: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1440, 1920)]
	renderer.set("sizes", sizes)
	var cases: Array[String] = []
	for case_name: String in hud_cases:
		cases.append(case_name)
	renderer.set("cases", cases)
	var shared_before: PowerUps = PowerUps._shared
	await renderer.call("render_all", tree().root)
	assert_eq(int(renderer.get("failures")), 0, "every HUD case shows what it should")
	assert_eq((renderer.get("written") as Array).size(), cases.size() * 2 * sizes.size(), "one frame per case, inset and size")
	for written: String in renderer.get("written") as Array:
		assert_true(written.begins_with("res://art_src/review/SOU-247/"), "HUD frames go to SOU-247's review folder (%s)" % written)
	assert_true(PowerUps._shared == shared_before, "the shared power-ups are restored")
	assert_true(not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("user://render_phase4_memory/")), "nothing was saved")
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
