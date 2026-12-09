class_name MainMenuScreen
extends UiScreen
## The main menu (Board decision 2026-12-04, SOU-122): the Splash Merge logo, the
## best score, a big Play button in the lower half and a Settings button. It holds
## no game logic: it emits `play_pressed` and `settings_pressed`, and the owner
## pushes the best score in with `set_best_score`. Opened and closed like every
## screen (`open()` / `close()`); it paints its own ocean, so it covers the game.

signal play_pressed
signal settings_pressed
## The Shop and Ocean Book buttons of the row (m2-design.md 8.1).
signal shop_pressed
signal book_pressed
## The Aquarium button of the row of four (m4-design.md 3.2).
signal aquarium_pressed
## The Skins button of the row of five (m6-design.md 3.2).
signal skins_pressed
## The Levels button above Play (m3-design.md 7.1).
signal levels_pressed
## The round leaderboard button right of the best score (m4-design.md 5.4).
signal leaderboard_pressed
## The last entry element (the button row) is in place; the menu may take input.
signal entry_finished

@onready var _best_label: Label = %BestLabel
@onready var _logo_holder: Control = $Safe/Layout/LogoHolder
@onready var _best_center: Control = $Safe/Layout/BestCenter
@onready var _play_button: Button = %PlayButton
@onready var _shop_button: Button = %ShopButton
@onready var _book_button: Button = %BookButton
@onready var _settings_button: Button = %SettingsButton
@onready var _aquarium_button: Button = %AquariumButton
@onready var _aquarium_dot: Control = %AquariumDot
@onready var _skins_button: Button = %SkinsButton
@onready var _skins_dot: Control = %SkinsDot
@onready var _row: Control = %Row
@onready var _new_dot: Control = %NewDot
@onready var _fill: Control = %Fill
@onready var _life: MenuOceanLife = %Life
@onready var _ribbon: Control = %Ribbon
@onready var _chest_band: Control = %ChestBand
@onready var _levels_button: Button = %LevelsButton
@onready var _star_total: Label = %TotalLabel
@onready var _daily_dot: Control = %DailyDot
@onready var _layout: Control = $Safe/Layout

## The "Ocean Animals" ribbon is wider than the modal title banner.
const RIBBON_SIZE: Vector2 = Vector2(900.0, 170.0)
## The decorative creatures are drawn this many times larger than in SOU-122.
const CREATURE_SCALE: float = 1.5

## The Book button's label when "Ocean Book" does not fit its width.
const BOOK_LABEL_FULL: String = "Ocean Book"
const BOOK_LABEL_SHORT: String = "Book"
## The Aquarium button's label when "Aquarium" does not fit (m4-design.md 3.2).
const AQUARIUM_LABEL_FULL: String = "Aquarium"
const AQUARIUM_LABEL_SHORT: String = "Tank"

## The leaderboard button's art: the round cream plate with the navy cup (SOU-175).
const LEADERBOARD_ART: String = "res://assets/ui/art/m4/leaderboard_button.png"
## The best score's font may shrink to this size so a 9-digit best never meets
## the leaderboard button (AC-48).
const BEST_FONT_MIN: int = 28

## The round leaderboard button (m4-design.md 5.4). Built here, not in the scene: it
## is a child of the menu itself, not of the layout, placed each frame right of the
## best score and faded with it, so the entry keeps its five steps and its locks.
var _leaderboard_button: Button = null
## Full-screen, touch-ignoring layer the message toast plays on (4.4).
var _toast_layer: Control = null
var _last_message: String = ""
var _best_font_default: int = 0

## The entry groups, in order: title (logo and ribbon), best score, Levels, Play, the
## row of three buttons (m3-design.md 7.1: five steps of 0.25 s, 0.06 s apart, 0.49 s).
var _groups: Array[Array] = []
## Layout position and the rise currently added to it, per group (see `_apply_rise`).
var _rise: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _base: Dictionary = {}
var _applied: Dictionary = {}
var _entry_tween: Tween = null
var _breath_tween: Tween = null
var _entering: bool = false


func _ready() -> void:
	# UiScreen.set_insets() rebuilds the bottom margin from edge_bottom, so the menu's
	# gap must live there (the scene sets 56 too; this keeps it tied to the token).
	edge_bottom = UiTokens.MENU_BOTTOM_GAP
	_ribbon.custom_minimum_size = RIBBON_SIZE
	_groups = [[_logo_holder, _ribbon], [_best_center], [_levels_button], [_play_button], [_row]]
	_levels_button.pressed.connect(func() -> void: levels_pressed.emit())
	_play_button.pressed.connect(func() -> void: play_pressed.emit())
	_shop_button.pressed.connect(func() -> void: shop_pressed.emit())
	_book_button.pressed.connect(func() -> void: book_pressed.emit())
	_aquarium_button.pressed.connect(func() -> void: aquarium_pressed.emit())
	_skins_button.pressed.connect(func() -> void: skins_pressed.emit())
	_settings_button.pressed.connect(func() -> void: settings_pressed.emit())
	# Focus order: Levels, Play, Shop, Book, Aquarium, Skins, Settings (m6 3.2). Play stays the
	# default focus.
	var order: Array[Button] = focus_order()
	for index: int in range(order.size()):
		order[index].focus_next = order[(index + 1) % order.size()].get_path()
		order[index].focus_previous = order[(index + order.size() - 1) % order.size()].get_path()
	# The five labels are fitted whenever any button of the row changes size (m6 3.2).
	for button: Button in row_buttons():
		button.resized.connect(_fit_row_labels)
	_fit_row_labels()
	_build_leaderboard_button()
	_build_toast_layer()
	# Play breathes while idle and holds still while it is pressed.
	_play_button.button_down.connect(_stop_breathing)
	_play_button.button_up.connect(_resume_breathing, CONNECT_DEFERRED)
	set_best_score(0)
	# The scene's placeholder "0 / 90" is never shown (m5 7.4): until the owner sets the
	# saved total, the button reads 0 over the climb's maximum from the balance.
	set_star_total(0, climb_star_max(Balance.load_default()))
	set_process(false)
	visibility_changed.connect(func() -> void: set_process(is_visible_in_tree()))


## The creatures follow the free space between the logo and the Best badge. The
## container lays out over a few frames, so the area is read again each frame
## while the menu is on screen (a rectangle copy, nothing more).
func _process(_delta: float) -> void:
	_update_chest_band()
	_place_life()
	_apply_rise()
	_place_leaderboard_button()


## Shows the menu with no pop (the entry animates the content instead).
func open() -> void:
	visible = true


func close() -> void:
	_kill_entry()
	_stop_breathing()
	_play_button.scale = Vector2.ONE
	visible = false


## Hides the four entry elements and parks them 24 px low; the ocean stays.
func prepare_entry() -> void:
	_kill_entry()
	_stop_breathing()
	_entering = true
	for index: int in range(_groups.size()):
		_set_group(index, 0.0)
	_apply_rise()


## The entry (section 11): title, best score, Play and Settings each rise 24 px
## into place while fading in over 0.25 s, 0.06 s apart, in that order. Emits
## `entry_finished` when Settings is in place, then Play starts to breathe.
func play_entry() -> void:
	prepare_entry()
	var tween: Tween = create_tween()
	_entry_tween = tween
	var total: float = entry_total_s()
	tween.tween_method(_set_entry_time, 0.0, total, total)
	tween.tween_callback(_finish_entry)


## Length of the entry: one 0.25 s element per group, each 0.06 s after the one before
## (0.49 s with the Levels step; `UiMotion` still counts the four M2 groups).
func entry_total_s() -> float:
	return UiMotion.MENU_ELEMENT_S + UiMotion.MENU_STAGGER_S * float(_groups.size() - 1)


## True while the entry animation runs (not while it only waits for the cross-fade).
func is_entering() -> bool:
	return _entry_tween != null and _entry_tween.is_valid()


## True while Play's breathing tween runs.
func is_breathing() -> bool:
	return _breath_tween != null and _breath_tween.is_valid()


func _set_entry_time(time: float) -> void:
	for index: int in range(_groups.size()):
		var progress: float = clampf((time - UiMotion.MENU_STAGGER_S * float(index)) / UiMotion.MENU_ELEMENT_S, 0.0, 1.0)
		_set_group(index, 1.0 - pow(1.0 - progress, 3.0))
	_apply_rise()


## `eased` 0 = hidden and low, 1 = in place and opaque.
func _set_group(index: int, eased: float) -> void:
	_rise[index] = UiMotion.MENU_RISE_PX * (1.0 - eased)
	for node: Variant in _groups[index]:
		(node as Control).modulate.a = eased


func _finish_entry() -> void:
	_entry_tween = null
	_entering = false
	for index: int in range(_groups.size()):
		_set_group(index, 1.0)
	_apply_rise()
	_resume_breathing()
	entry_finished.emit()


func _kill_entry() -> void:
	if _entry_tween != null and _entry_tween.is_valid():
		_entry_tween.kill()
	_entry_tween = null
	_entering = false


## The containers set the groups' positions whenever they sort, so the rise is
## added on top each frame: if a group is where this function left it, its layout
## position is unchanged; otherwise the container moved it and that is the new base.
func _apply_rise() -> void:
	for index: int in range(_groups.size()):
		for member: Variant in _groups[index]:
			var control: Control = member as Control
			var applied: float = float(_applied.get(control, NAN))
			if not is_equal_approx(control.position.y, applied):
				_base[control] = control.position.y
			var target: float = float(_base[control]) + _rise[index]
			control.position.y = target
			_applied[control] = target


func _stop_breathing() -> void:
	if _breath_tween != null and _breath_tween.is_valid():
		_breath_tween.kill()
	_breath_tween = null


func _resume_breathing() -> void:
	if _entering or not is_visible_in_tree() or _play_button.button_pressed or _play_button.is_pressed():
		return
	_stop_breathing()
	var half: float = UiMotion.MENU_BREATH_S * 0.5
	var tween: Tween = create_tween().set_loops()
	_breath_tween = tween
	tween.tween_property(_play_button, "scale", Vector2.ONE * UiMotion.MENU_BREATH_PEAK, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_play_button, "scale", Vector2.ONE, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Shows the best score in the Best badge (the same look as the HUD's).
func set_best_score(best: int) -> void:
	_best_label.text = UiFormat.score(best)
	_fit_best_label()


func best_text() -> String:
	return _best_label.text


# --- Leaderboard button and message toast (m4-design.md 4.4, 5.4; SOU-181) ---------

func _build_leaderboard_button() -> void:
	var button: Button = Button.new()
	button.name = "LeaderboardButton"
	var side: float = float(UiTokens.MENU_LEADERBOARD_BUTTON)
	button.custom_minimum_size = Vector2(side, side)
	button.size = Vector2(side, side)
	button.icon = load(LEADERBOARD_ART) as Texture2D
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	for style: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		button.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	# Not in the focus chain: the focus order stays Levels, Play, Shop, Book,
	# Aquarium, Settings (m4 3.2), as no focus test asks for the button. It can
	# still hold the focus: the menu regains it on the cup when the Ranking
	# screen closes (m4 5.8.12).
	button.focus_mode = Control.FOCUS_CLICK
	button.visible = false
	button.pressed.connect(func() -> void: leaderboard_pressed.emit())
	add_child(button)
	_leaderboard_button = button
	_best_center.resized.connect(_fit_best_label)
	resized.connect(_fit_best_label)


func _build_toast_layer() -> void:
	var layer: Control = Control.new()
	layer.name = "ToastLayer"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_toast_layer = layer


func leaderboard_button() -> Button:
	return _leaderboard_button


## Shown only when the service is available and the Settings switch is on (5.4).
func set_leaderboard_visible(on: bool) -> void:
	_leaderboard_button.visible = on
	_place_leaderboard_button()


func leaderboard_visible() -> bool:
	return _leaderboard_button.visible


## The Ranking screen closed: the focus goes back to the cup (m4 5.8.12).
func focus_leaderboard_button() -> void:
	if _leaderboard_button.is_visible_in_tree():
		_leaderboard_button.grab_focus()


## The button's rectangle in the menu: 136 px, its right edge MENU_LEADERBOARD_RIGHT
## from the right edge, vertically centred on the best score badge. The badge is
## read where it is now, so the button rises and fades with it in the entry.
func leaderboard_rect() -> Rect2:
	var side: float = float(UiTokens.MENU_LEADERBOARD_BUTTON)
	var panel: Control = _best_panel()
	var centre_y: float = panel.global_position.y - global_position.y + panel.size.y * 0.5
	return Rect2(Vector2(_width() - float(UiTokens.MENU_LEADERBOARD_RIGHT) - side, centre_y - side * 0.5), Vector2(side, side))


## The best score badge's rectangle in the menu.
func best_badge_rect() -> Rect2:
	var panel: Control = _best_panel()
	return Rect2(panel.global_position - global_position, panel.size)


func _place_leaderboard_button() -> void:
	if _leaderboard_button == null:
		return
	var rect: Rect2 = leaderboard_rect()
	_leaderboard_button.position = rect.position
	_leaderboard_button.size = rect.size
	_leaderboard_button.modulate.a = _best_center.modulate.a


## The one-line message toast ("Not signed in", "No connection") over the menu.
func show_message(text: String) -> void:
	_last_message = text
	var toast: MessageToast = MessageToast.new()
	toast.setup(text)
	toast.play(_toast_layer)


## The text of the last message toast ("" when none was shown).
func last_message() -> String:
	return _last_message


func _best_panel() -> Control:
	return _best_center.get_child(0) as Control


func _width() -> float:
	return size.x if size.x > 1.0 else get_viewport_rect().size.x


## The best score stays centred under the logo; the widest number (9 digits) must
## not meet the leaderboard button (AC-48): the font shrinks only when the badge
## would come closer than MENU_LEADERBOARD_GAP to it.
func _fit_best_label() -> void:
	if _leaderboard_button == null:
		return
	if _best_font_default == 0:
		_best_font_default = _best_label.get_theme_font_size("font_size")
	var room: float = 2.0 * (leaderboard_rect().position.x - float(UiTokens.MENU_LEADERBOARD_GAP) - _width() * 0.5)
	var fitted: int = _best_font_default
	_best_label.add_theme_font_size_override("font_size", fitted)
	while fitted > BEST_FONT_MIN and _best_panel().get_combined_minimum_size().x > room:
		fitted -= 2
		_best_label.add_theme_font_size_override("font_size", fitted)


func play_button() -> Button:
	return _play_button


func settings_button() -> Button:
	return _settings_button


func shop_button() -> Button:
	return _shop_button


func book_button() -> Button:
	return _book_button


func aquarium_button() -> Button:
	return _aquarium_button


func skins_button() -> Button:
	return _skins_button


## Play and the row of five (Shop, Book, Aquarium, Skins, Settings).
func buttons() -> Array[Button]:
	return [_play_button, _shop_button, _book_button, _aquarium_button, _skins_button, _settings_button]


## The five buttons of the row, in on-screen order (m6 3.2).
func row_buttons() -> Array[Button]:
	return [_shop_button, _book_button, _aquarium_button, _skins_button, _settings_button]


## Every button in on-screen and focus order (Levels, Play, Shop, Book, Aquarium,
## Skins, Settings).
func focus_order() -> Array[Button]:
	return [_levels_button, _play_button, _shop_button, _book_button, _aquarium_button, _skins_button, _settings_button]


## The gold dot on the Skins button while an earned skin is unlocked and the
## Skins screen has not been opened since (m6 3.2). `UiRoot` drives it from
## `Skins.has_unseen_earned()`. A skin becoming affordable never lights it.
func set_skins_new(visible_dot: bool) -> void:
	_skins_dot.visible = visible_dot


func skins_new_visible() -> bool:
	return _skins_dot.visible


## The three menu creatures draw the equipped creature set again (m6 7.2): the
## menu reads it each time it opens.
func refresh_skin() -> void:
	if _life != null:
		_life.refresh_skin()


## The gold dot on the Aquarium button while an earned trophy has not been seen
## (m4-design.md 2.5, 3.2). `UiRoot` drives it from `Aquarium.has_unseen_trophy()`.
func set_aquarium_new(visible_dot: bool) -> void:
	_aquarium_dot.visible = visible_dot


func aquarium_new_visible() -> bool:
	return _aquarium_dot.visible


func levels_button() -> Button:
	return _levels_button


## The "n / max" of the Levels button (7.1): the stars earned over the climb out of
## 3 × `level_count()` ("n / 120" with the M5 data, m5 7.2).
func set_star_total(stars: int, stars_max: int) -> void:
	_star_total.text = "%d / %d" % [stars, stars_max]


## Climb stars available: three per level, `level_tiers` × `levels_per_tier` levels.
static func climb_star_max(balance: Balance) -> int:
	return 3 * maxi(balance.get_int("level_tiers"), 0) * maxi(balance.get_int("levels_per_tier"), 0)


func star_total_text() -> String:
	return _star_total.text


## The gold dot on the Levels button while today's daily challenge is unplayed (12.1).
func set_daily_dot(visible_dot: bool) -> void:
	_daily_dot.visible = visible_dot


func daily_dot_visible() -> bool:
	return _daily_dot.visible


## No-op. Board decision 2026-12-06: no coin balance on the menu. Kept only because
## `ui.gd` (outside this task's write set) still calls it; remove with those calls.
func set_coins(_balance: int) -> void:
	pass


## No-op, see `set_coins`.
func count_coins_to(_balance: int, _seconds: float) -> void:
	pass


## The gold "new" dot on the Book button (an Ocean Book entry not yet opened, 4.4).
## The Ocean Book screen (M2-11) drives it from `ProgressStore.has_unseen()`.
func set_book_new(visible_dot: bool) -> void:
	_new_dot.visible = visible_dot


func book_new_visible() -> bool:
	return _new_dot.visible


func _fit_row_labels() -> void:
	_fit_book_label()
	_fit_aquarium_label()


## "Ocean Book" if it fits the button, else "Book" (8.1).
func _fit_book_label() -> void:
	var font: Font = _book_button.get_theme_font("font")
	var font_size: int = _book_button.get_theme_font_size("font_size")
	var room: float = _book_button.size.x - 48.0
	var wide: float = font.get_string_size(BOOK_LABEL_FULL, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	_book_button.text = BOOK_LABEL_FULL if wide <= room else BOOK_LABEL_SHORT


## "Aquarium" if it fits the button, else "Tank" (m4-design.md 3.2).
func _fit_aquarium_label() -> void:
	var font: Font = _aquarium_button.get_theme_font("font")
	var font_size: int = _aquarium_button.get_theme_font_size("font_size")
	# The button's own content margins (and a little air) are not label room: the
	# first build measured against the whole width and clipped "Aquariu".
	var room: float = _label_room(_aquarium_button)
	var wide: float = font.get_string_size(AQUARIUM_LABEL_FULL, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	_aquarium_button.text = AQUARIUM_LABEL_FULL if wide <= room else AQUARIUM_LABEL_SHORT
	_fit_row_font()


## Width the label of `button` really has: its size less the theme's content margins.
func _label_room(button: Button) -> float:
	var style: StyleBox = button.get_theme_stylebox("normal")
	var margins: float = style.get_margin(SIDE_LEFT) + style.get_margin(SIDE_RIGHT) if style != null else 48.0
	return button.size.x - margins - 16.0


## The five labels of the row share one size (m6 3.2: one step smaller on all five,
## never a different row): the longest label that cannot be shortened ("Settings",
## "Shop", "Skins") shrinks until it fits its button, and every button takes that size.
func _fit_row_font() -> void:
	var fitted: int = UiTokens.MENU_ROW_FONT - 2
	for button: Button in [_settings_button, _shop_button, _skins_button]:
		var font: Font = button.get_theme_font("font")
		var room: float = _label_room(button)
		var size_now: int = UiTokens.MENU_ROW_FONT - 2
		while size_now > UiTokens.MENU_ROW_FONT_MIN and font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size_now).x > room:
			size_now -= 2
		fitted = mini(fitted, size_now)
	for button: Button in row_buttons():
		button.add_theme_font_size_override("font_size", fitted)


## Section 10: Play's centre sits at 70% of the height and Settings' centre 12% of
## the height lower (both are anchored in the scene; the tokens say the same). The
## spacer at the end of the layout pushes the Best score up so that the band of the
## Levels button (m3-design.md 7.1: centre at 56%, in the old chest slot) stays free
## above Play; the Best score ends `LEVELS_BEST_GAP` above the Levels button.
func _update_chest_band() -> void:
	# From the anchor, not the node: the entry's rise moves the button for 0.49 s.
	var levels_top: float = size.y * UiTokens.LEVELS_BUTTON_CENTER - _levels_button.size.y * 0.5
	var layout_bottom: float = size.y - float(_safe.get_theme_constant("margin_bottom"))
	var band_top: float = levels_top - UiTokens.LEVELS_BEST_GAP
	var wanted: float = maxf(0.0, layout_bottom - band_top)
	# On a short screen the band gives way (it is empty), so the logo, ribbon and
	# Best badge are never pushed over Play: the top block keeps at least what it needs.
	var top_need: float = _layout.get_combined_minimum_size().y - _chest_band.custom_minimum_size.y
	var avail: float = size.y - float(_safe.get_theme_constant("margin_top")) \
			- float(_safe.get_theme_constant("margin_bottom")) - top_need
	_chest_band.custom_minimum_size.y = minf(wanted, maxf(0.0, avail))


func _place_life() -> void:
	if _life == null or _fill == null:
		return
	# The ocean life draws its creatures at a size from the free height; the layer is
	# scaled up around the centre creature so they read CREATURE_SCALE times larger
	# (SOU-125), and the area is narrowed by the same factor so the left and right
	# creatures land where they did. Purely visual: the layer takes no input.
	var area: Rect2 = Rect2(_fill.global_position - global_position, _fill.size)
	var centre: Vector2 = Vector2(area.get_center().x, area.position.y + area.size.y * MenuOceanLife.SLOTS[1].y)
	_life.pivot_offset = centre
	_life.scale = Vector2.ONE * CREATURE_SCALE
	var narrow: float = area.size.x / CREATURE_SCALE
	_life.set_area(Rect2(Vector2(centre.x - narrow * 0.5, area.position.y), Vector2(narrow, area.size.y)))
