class_name MainMenuScreen
extends UiScreen
## Home (docs/design/home-revamp/home-design.md, part 0 wins; SOU-228). Top bar: the
## Ranking button left, the coin pill and its "+" right. The logo block, the creature
## zone, then the bottom stack hanging from the gesture bar: Best, Play, Levels and the
## row of five. It holds no game logic: it emits the button signals and the owner pushes
## the best score, the coins, the star total and the badges in. Every rectangle comes
## from `HomeLayout`; the still art is in `HomeDecor`, the creatures in `MenuOceanLife`.

signal play_pressed
signal settings_pressed
## The Shop tile and the "+" of the coin pill (5).
signal shop_pressed
signal book_pressed
signal aquarium_pressed
signal skins_pressed
signal levels_pressed
## The Ranking button, top left (part 0.2).
signal leaderboard_pressed
## The last entry group (the row) is in place; the menu may take input.
signal entry_finished

@onready var _layout: Control = $Safe/Layout
@onready var _decor: HomeDecor = $Decor
@onready var _life: MenuOceanLife = %Life
@onready var _splash: Control = $Splash
@onready var _logo_holder: Control = $Safe/Layout/LogoHolder
@onready var _logo_art: Control = $Safe/Layout/LogoHolder/LogoArt
@onready var _fill: Control = %Fill
@onready var _leaderboard_button: Button = %LeaderboardButton
@onready var _ranking_art: TextureRect = %RankingArt
@onready var _coin_pill: HomeCoinPill = %CoinPill
@onready var _plus_button: Button = %PlusButton
@onready var _best_center: Control = $Safe/Layout/BestCenter
@onready var _best_panel: Control = $Safe/Layout/BestCenter/BestPanel
@onready var _best_row: Control = %BestRow
@onready var _best_label: Label = %BestLabel
@onready var _laurel_left: Control = %LaurelLeft
@onready var _laurel_right: Control = %LaurelRight
@onready var _play_button: HomeArtButton = %PlayButton
@onready var _levels_button: HomeArtButton = %LevelsButton
@onready var _star_total: Label = %TotalLabel
@onready var _daily_dot: Control = %DailyDot
@onready var _row: Control = %Row
@onready var _shop_button: HomeNavTile = %ShopButton
@onready var _book_button: HomeNavTile = %BookButton
@onready var _aquarium_button: HomeNavTile = %AquariumButton
@onready var _skins_button: HomeNavTile = %SkinsButton
@onready var _settings_button: HomeNavTile = %SettingsButton
@onready var _new_dot: Control = %NewDot
@onready var _aquarium_dot: Control = %AquariumDot
@onready var _skins_dot: Control = %SkinsDot

## Room kept between the best number and each laurel.
const BEST_TEXT_PAD: float = 8.0

## Full-screen, touch-ignoring layer the message toast plays on (m4 4.4).
var _toast_layer: Control = null
var _last_message: String = ""
var _home: HomeLayout = null
## The entry groups in order (7): top bar and logo; creatures and Best; Play; Levels; row.
var _groups: Array[Array] = []
## The rise (px) each group adds to its layout place during the entry.
var _rise: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _entry_tween: Tween = null
var _breath_tween: Tween = null
var _float_tween: Tween = null
var _entering: bool = false


func _ready() -> void:
	edge_top = UiTokens.HOME_EDGE_TOP
	edge_bottom = UiTokens.MENU_BOTTOM_GAP
	_groups = [[_logo_holder, _leaderboard_button, _coin_pill, _plus_button], [_life, _splash, _best_center], [_play_button], [_levels_button], [_row]]
	_levels_button.pressed.connect(func() -> void: levels_pressed.emit())
	_play_button.pressed.connect(func() -> void: play_pressed.emit())
	_shop_button.pressed.connect(func() -> void: shop_pressed.emit())
	_plus_button.pressed.connect(func() -> void: shop_pressed.emit())
	_book_button.pressed.connect(func() -> void: book_pressed.emit())
	_aquarium_button.pressed.connect(func() -> void: aquarium_pressed.emit())
	_skins_button.pressed.connect(func() -> void: skins_pressed.emit())
	_settings_button.pressed.connect(func() -> void: settings_pressed.emit())
	_leaderboard_button.pressed.connect(func() -> void: leaderboard_pressed.emit())
	# Focus order (8): Play, Levels, Shop, Book, Tank, Skins, Settings, wrapping. The "+"
	# and the Ranking button take the focus on click only.
	var order: Array[Button] = focus_order()
	for index: int in range(order.size()):
		order[index].focus_next = order[(index + 1) % order.size()].get_path()
		order[index].focus_previous = order[(index + order.size() - 1) % order.size()].get_path()
	_fit_row_labels()
	_place_ranking_art()
	_build_toast_layer()
	_play_button.button_down.connect(_stop_breathing)
	_play_button.button_up.connect(_resume_breathing, CONNECT_DEFERRED)
	set_best_score(0)
	# The placeholder total is never shown (m5 7.4): 0 over the climb's maximum.
	set_star_total(0, climb_star_max(Balance.load_default()))
	set_process(false)
	visibility_changed.connect(_on_visibility_changed)
	_layout.resized.connect(_apply_layout)
	resized.connect(_apply_layout)
	_apply_layout()


## Shows Home with no pop (the entry animates the content instead). The ambient
## motion starts at the entry's end, or now when no entry is due.
func open() -> void:
	visible = true
	if not _entering:
		_start_ambient()


func close() -> void:
	_kill_entry()
	_stop_ambient()
	_play_button.scale = Vector2.ONE
	_coin_pill.show_balance(_coin_pill.balance_value())
	visible = false


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		if not _entering:
			_start_ambient()
	else:
		_stop_ambient()


## Hides the entry groups and parks the risers 24 px low; the sea stays.
func prepare_entry() -> void:
	_kill_entry()
	_stop_ambient()
	_entering = true
	for index: int in range(_groups.size()):
		_set_group(index, 0.0)
	_apply_layout()


## The entry (7): five groups, each rising 24 px into place while fading in over
## 0.25 s, 0.06 s apart (0.49 s). Emits `entry_finished` when the row is in place; then
## Play breathes, the logo floats and the rays drift.
func play_entry() -> void:
	prepare_entry()
	var tween: Tween = create_tween()
	_entry_tween = tween
	var total: float = entry_total_s()
	tween.tween_method(_set_entry_time, 0.0, total, total)
	tween.tween_callback(_finish_entry)


## One 0.25 s step per group, each 0.06 s after the one before (0.49 s).
func entry_total_s() -> float:
	return UiMotion.MENU_ELEMENT_S + UiMotion.MENU_STAGGER_S * float(_groups.size() - 1)


## The entry groups in order (for tests): each an array of Controls.
func entry_groups() -> Array[Array]:
	return _groups


func is_entering() -> bool:
	return _entry_tween != null and _entry_tween.is_valid()


func is_breathing() -> bool:
	return _breath_tween != null and _breath_tween.is_valid()


## True while the logo block's art floats (7).
func is_floating() -> bool:
	return _float_tween != null and _float_tween.is_valid()


func decor() -> HomeDecor:
	return _decor


func ocean_life() -> MenuOceanLife:
	return _life


func _set_entry_time(time: float) -> void:
	for index: int in range(_groups.size()):
		var progress: float = clampf((time - UiMotion.MENU_STAGGER_S * float(index)) / UiMotion.MENU_ELEMENT_S, 0.0, 1.0)
		_set_group(index, 1.0 - pow(1.0 - progress, 3.0))
	_apply_layout()


## `eased` 0 = hidden and low, 1 = in place and opaque. The creatures only fade.
func _set_group(index: int, eased: float) -> void:
	_rise[index] = UiMotion.MENU_RISE_PX * (1.0 - eased)
	for node: Variant in _groups[index]:
		(node as CanvasItem).modulate.a = eased


func _finish_entry() -> void:
	_entry_tween = null
	_entering = false
	for index: int in range(_groups.size()):
		_set_group(index, 1.0)
	_apply_layout()
	_start_ambient()
	entry_finished.emit()


func _kill_entry() -> void:
	if _entry_tween != null and _entry_tween.is_valid():
		_entry_tween.kill()
	_entry_tween = null
	_entering = false


# --- Ambient motion (7): Play's breath, the logo float, the rays ----------------------

func _start_ambient() -> void:
	if not is_visible_in_tree():
		return
	_resume_breathing()
	if not is_floating():
		var quarter: float = UiTokens.HOME_LOGO_FLOAT_S * 0.25
		var px: float = UiTokens.HOME_LOGO_FLOAT_PX
		_float_tween = create_tween().set_loops()
		_float_tween.tween_property(_logo_art, "position:y", -px, quarter).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_float_tween.tween_property(_logo_art, "position:y", px, quarter * 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_float_tween.tween_property(_logo_art, "position:y", 0.0, quarter).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not _decor.is_moving():
		_decor.start_motion()


func _stop_ambient() -> void:
	_stop_breathing()
	if _float_tween != null and _float_tween.is_valid():
		_float_tween.kill()
	_float_tween = null
	_logo_art.position.y = 0.0
	_decor.stop_motion()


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


# --- Layout -----------------------------------------------------------------------

## The layout now (layout coordinates: y from S_top).
func home_layout() -> HomeLayout:
	return _home


## S_top in the menu's coordinates (the top of `Safe/Layout`).
func s_top() -> float:
	return _layout.position.y + ($Safe as Control).position.y


func _apply_layout() -> void:
	if _layout == null or _layout.size.x < 1.0:
		return
	_home = HomeLayout.compute(_layout.size.x, _layout.size.y)
	_put(_leaderboard_button, _home.ranking, _rise[0])
	_put(_coin_pill, _home.coin_pill, _rise[0])
	_put(_plus_button, _home.plus, _rise[0])
	_put(_logo_holder, _home.logo, _rise[0])
	_put(_fill, _home.zone, 0.0)
	var best_box: float = float(UiTokens.HOME_BEST_MAX_WIDTH)
	_put(_best_center, Rect2(_home.cx - best_box * 0.5, _home.best.position.y, best_box, _home.best.size.y), _rise[1])
	_place_best_panel()
	_put(_play_button, _home.play, _rise[2])
	_put(_levels_button, _home.levels, _rise[3])
	_put(_row, _home.row, _rise[4])
	var buttons_in_row: Array[Button] = row_buttons()
	for index: int in range(buttons_in_row.size()):
		var tile: Rect2 = _home.tiles[index]
		_put(buttons_in_row[index], Rect2(tile.position - _home.row.position, tile.size), 0.0)
	var top: float = s_top()
	_decor.place(size, Rect2(_home.splash.position + Vector2(0.0, top), _home.splash.size), top + _home.levels.position.y, top + _home.logo.position.y)
	var boxes: Array[Rect2] = []
	for body: Rect2 in _home.creatures:
		boxes.append(Rect2(body.position + Vector2(0.0, top), body.size))
	_life.set_boxes(boxes)


func _put(control: Control, rect: Rect2, rise: float) -> void:
	control.position = rect.position + Vector2(0.0, rise)
	control.size = rect.size


# --- Best score (6.2, part 0.3) -----------------------------------------------------

## Shows the best score in the Best panel (`UiFormat.score`, never the short form).
func set_best_score(best: int) -> void:
	_best_label.text = UiFormat.score(best)
	_place_best_panel()


func best_text() -> String:
	return _best_label.text


## The panel is 600 wide and grows (never past 880) until the number fits between the
## laurels; past that the number shrinks in steps of 2 to 44.
func _place_best_panel() -> void:
	var font: Font = _best_label.get_theme_font("font")
	var side: float = float(UiTokens.HOME_LAUREL_INSET) + UiTokens.HOME_LAUREL.x + BEST_TEXT_PAD
	var widest: float = float(UiTokens.HOME_BEST_MAX_WIDTH)
	var font_size: int = UiTokens.HOME_BEST_FONT
	while font_size > UiTokens.HOME_BEST_FONT_MIN and font.get_string_size(_best_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x > widest - 2.0 * side:
		font_size -= 2
	_best_label.add_theme_font_size_override("font_size", font_size)
	var text_width: float = font.get_string_size(_best_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var width: float = clampf(text_width + 2.0 * side, UiTokens.HOME_BEST.x, widest)
	var height: float = UiTokens.HOME_BEST.y
	_best_panel.size = Vector2(width, height)
	_best_panel.position = Vector2((_best_center.size.x - width) * 0.5, 0.0)
	var laurel: Vector2 = UiTokens.HOME_LAUREL
	var middle: float = (float(UiTokens.HOME_BEST_CAPTION_Y) + float(UiTokens.HOME_BEST_NUMBER_Y)) * 0.5
	_laurel_left.size = laurel
	_laurel_left.position = Vector2(float(UiTokens.HOME_LAUREL_INSET), middle - laurel.y * 0.5)
	_laurel_right.size = laurel
	_laurel_right.position = Vector2(width - float(UiTokens.HOME_LAUREL_INSET) - laurel.x, middle - laurel.y * 0.5)
	var row_size: Vector2 = _best_row.get_combined_minimum_size()
	_best_row.size = row_size
	_best_row.position = Vector2((width - row_size.x) * 0.5, float(UiTokens.HOME_BEST_CAPTION_Y) - row_size.y * 0.5)
	var label_height: float = _best_label.get_combined_minimum_size().y
	_best_label.size = Vector2(width - 2.0 * side, label_height)
	_best_label.position = Vector2(side, float(UiTokens.HOME_BEST_NUMBER_Y) - label_height * 0.5)


## The Best panel's rectangle in the menu.
func best_badge_rect() -> Rect2:
	return Rect2(_best_panel.global_position - global_position, _best_panel.size)


# --- Ranking button and message toast (part 0.2; m4 4.4, 5.4) ------------------------

func _build_toast_layer() -> void:
	var layer: Control = Control.new()
	layer.name = "ToastLayer"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_toast_layer = layer


func leaderboard_button() -> Button:
	return _leaderboard_button


## Part 0.2: the art's visible disc (not its file square, which has a margin) is 120 px
## wide from the button's top left corner. The opaque area is a little taller than wide
## (the rim's shadow), which reaches into the 132 px touch area below the disc.
func _place_ranking_art() -> void:
	var texture: Texture2D = _ranking_art.texture
	var used: Rect2 = MenuOceanLife.opaque_rect(texture)
	var fit: float = float(UiTokens.HOME_RANKING) / used.size.x
	_ranking_art.size = texture.get_size() * fit
	_ranking_art.position = -used.position * fit


## Shown only when the service is available and the Settings switch is on (m4 5.4).
## Hidden, its place in the top bar stays empty.
func set_leaderboard_visible(on: bool) -> void:
	_leaderboard_button.visible = on


func leaderboard_visible() -> bool:
	return _leaderboard_button.visible


## The Ranking screen closed: the focus goes back to the button (m4 5.8.12).
func focus_leaderboard_button() -> void:
	if _leaderboard_button.is_visible_in_tree():
		_leaderboard_button.grab_focus()


## The Ranking button's place in the menu (part 0.2): its 120 x 120 art at cx - 500,
## S_top, in a TOUCH_MIN (132) touch area from the same corner.
func leaderboard_rect() -> Rect2:
	if _home == null:
		return Rect2()
	return Rect2(_home.ranking.position + Vector2(0.0, s_top()), _home.ranking.size)


## The one-line message toast ("Not signed in", "No connection") over the menu.
func show_message(text: String) -> void:
	_last_message = text
	var toast: MessageToast = MessageToast.new()
	toast.setup(text)
	toast.play(_toast_layer)


func last_message() -> String:
	return _last_message


# --- Coins (5) ----------------------------------------------------------------------

## Shows `balance` in the pill at once (launch, and after a screen opened from Home closes).
func set_coins(balance: int) -> void:
	_coin_pill.show_balance(balance)


## Counts the pill to `balance` over `seconds` (the return from an abandoned game).
func count_coins_to(balance: int, seconds: float) -> void:
	_coin_pill.count_to(balance, seconds)


func coin_pill() -> HomeCoinPill:
	return _coin_pill


func coin_text() -> String:
	return _coin_pill.text()


## The "+" at the pill's right end: emits `shop_pressed` (5).
func plus_button() -> Button:
	return _plus_button


# --- Buttons ------------------------------------------------------------------------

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


func levels_button() -> Button:
	return _levels_button


## Play and the row of five (Shop, Book, Tank, Skins, Settings).
func buttons() -> Array[Button]:
	return [_play_button, _shop_button, _book_button, _aquarium_button, _skins_button, _settings_button]


## The five tiles of the row, in on-screen order.
func row_buttons() -> Array[Button]:
	return [_shop_button, _book_button, _aquarium_button, _skins_button, _settings_button]


## The focus order (8): Play, Levels, Shop, Book, Tank, Skins, Settings.
func focus_order() -> Array[Button]:
	return [_play_button, _levels_button, _shop_button, _book_button, _aquarium_button, _skins_button, _settings_button]


## The five labels share one size (6.1): from 32 down in steps of 2 to 26 until every
## label, "Settings" the longest, fits its tile's cream strip without touching its ends.
func _fit_row_labels() -> void:
	var fitted: int = UiTokens.MENU_ROW_FONT - 2
	while fitted > UiTokens.MENU_ROW_FONT_MIN and not _row_fits(fitted):
		fitted -= 2
	for button: Button in row_buttons():
		(button as HomeNavTile).set_label_size(fitted)


func _row_fits(font_size: int) -> bool:
	for button: Button in row_buttons():
		var tile: HomeNavTile = button as HomeNavTile
		if tile.label_width(font_size) > tile.label_room():
			return false
	return true


## The row's shared label size.
func row_font_size() -> int:
	return _settings_button.get_theme_font_size("font_size")


# --- Badges (6.5): the same setters and conditions as the old gold dots ---------------

func set_skins_new(visible_dot: bool) -> void:
	_skins_dot.visible = visible_dot


func skins_new_visible() -> bool:
	return _skins_dot.visible


func set_aquarium_new(visible_dot: bool) -> void:
	_aquarium_dot.visible = visible_dot


func aquarium_new_visible() -> bool:
	return _aquarium_dot.visible


func set_daily_dot(visible_dot: bool) -> void:
	_daily_dot.visible = visible_dot


func daily_dot_visible() -> bool:
	return _daily_dot.visible


func set_book_new(visible_dot: bool) -> void:
	_new_dot.visible = visible_dot


func book_new_visible() -> bool:
	return _new_dot.visible


## The four badges: Levels, Book, Tank, Skins.
func badges() -> Array[HomeAlertBadge]:
	return [_daily_dot as HomeAlertBadge, _new_dot as HomeAlertBadge, _aquarium_dot as HomeAlertBadge, _skins_dot as HomeAlertBadge]


# --- Creatures and the Levels total ----------------------------------------------------

## The five creatures draw the equipped creature set again (m6 7.2), or `textures`.
func refresh_skin(textures: CreatureTextures = null) -> void:
	if _life != null:
		_life.refresh_skin(textures)


## The "n / max" of the Levels button (m5 7.2: n / 3 x `level_count()`).
func set_star_total(stars: int, stars_max: int) -> void:
	_star_total.text = "%d / %d" % [stars, stars_max]


static func climb_star_max(balance: Balance) -> int:
	return 3 * maxi(balance.get_int("level_tiers"), 0) * maxi(balance.get_int("levels_per_tier"), 0)


func star_total_text() -> String:
	return _star_total.text
