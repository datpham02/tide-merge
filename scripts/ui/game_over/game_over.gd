class_name GameOverScreen
extends UiScreen
## Game Over (phase4-screens.md part 2, the Phase 4 pilot; SOU-245; data and buttons of
## m1-design.md 10 and m2-design.md 8.6): a modal over the frozen pool. The cream panel
## `panel_cream` is 952 wide with its bottom on S_bot (H - B - 56) and the `banner_blue`
## "Game Over" over its top edge (the three gold stars are in the art). Inside, at the
## boxes of 2.1 measured from the panel's top: the caption "SCORE", the score 176 between
## two stars (shrinking to 58 so it stays 16 px clear of them), the New best pill's slot,
## the Best line, a divider, two cells side by side (the largest creature on its scene,
## the coins), then the Ocean Book row and the Revive row when drawn, then Play again
## (gold), Home and Shop (cream), 16 apart, the last 48 above the panel's bottom. The
## panel fits what it shows (`_fit_panel`; Board, SOU-245 render review): 1560 tall with
## both rows, shorter without, its top and banner coming down while the buttons stay.
## One layout at every size (the compact mode of before is retired).
##
## Motion (2.4): the panel pops (UiScreen.open), the score counts up over 0.8 s then
## bumps, and 12 sparkles leave the banner's centre once per opening. Under Reduce Motion
## (read on opening) there are no sparkles and no bump, and the score is cut to its end.
## The coins count up as before (`show_coins`, its `animate` flag decides). Each step of
## the count-up sends 2 gold sparkles from the coin icon (phase4-effects.md 10.2,
## SOU-264; ResultKit.coin_sparkles): none under Reduce Motion, none left after a skip.
##
## M4 Revive row (m4-design.md 6.3, 6.4; SOU-180): "Watch: Revive" in its own slot, 48 px
## above Play again. The slot is always kept, so Play again, Home and Shop never move.
## A granted revive closes this screen over REVIVE_CLOSE_S and the game brings the pool
## back.

## Back to the main menu (a secondary Home button below Play again).
signal home_pressed
## The Shop button below Home: `UiRoot` opens the Shop over this screen.
signal shop_pressed
## One step of the coin count-up: its index (0 based), the number of steps and the
## pitch of the `coin` cue (1.0 rising to 1.5).
signal coin_stepped(index: int, steps: int, pitch: float)
## The coin count-up reached its end (or was skipped by a tap on the panel).
signal coin_countup_finished

const COUNT_UP_SECONDS: float = 0.8
## The book row shows this many entry pictures, then "+n".
const BOOK_ROW_MAX: int = BookRowView.MAX_PICTURES
const COIN_CUE: String = "coin"
const COIN_PITCH_FROM: float = 1.0
const COIN_PITCH_TO: float = 1.5
## A granted revive closes the screen over this long (m4 6.4 step 2).
const REVIVE_CLOSE_S: float = 0.2

const STAR_ART: Texture2D = preload("res://assets/ui/art/star.svg")
const CROWN_ART: Texture2D = preload("res://assets/ui/art/home/icon_crown.png")
const PILL_ART: Texture2D = preload("res://assets/ui/art/phase4/new_best_pill.png")
const BADGE_ART: Texture2D = preload("res://assets/ui/art/phase4/badge_new_best.png")
const SCENE_ART: Texture2D = preload("res://assets/ui/art/phase3/state_scene.png")
const COIN_ART: Texture2D = preload("res://assets/ui/icons/m2/coin.svg")
const COIN_SMALL_ART: Texture2D = preload("res://assets/ui/icons/m2/coin_small.svg")
const RESTART_ART: Texture2D = preload("res://assets/ui/art/phase4/icon_restart.png")
const HOME_ART: Texture2D = preload("res://assets/ui/art/phase4/icon_home.png")
const SHOP_ART: Texture2D = preload("res://assets/ui/art/home/icon_shop.png")
const SCORE_SCENE: PackedScene = preload("res://scenes/ui/components/score_display.tscn")

const SCORE_CAPTION: String = "SCORE"
const NEW_BEST_TEXT: String = "New best!"

# --- The boxes of 2.1 (x from cx, y from p) ------------------------------------------
const CAPTION_Y: float = 104.0
const CAPTION_FONT: int = 32
const SCORE_Y: float = 144.0
const SCORE_STAR_SIDE: float = 64.0
const SCORE_STAR_CENTRE_Y: float = 234.0
const SCORE_STAR_LEFT_X: float = -376.0
const SCORE_STAR_RIGHT_X: float = 312.0
## The drawn number keeps at least this far from each star (Board, SOU-245 render review):
## it fits 2 x (312 - 16) = 592 inside its 640 box, at every step of the count-up.
const SCORE_STAR_GAP: float = 16.0
const SCORE_ROOM: float = (SCORE_STAR_RIGHT_X - SCORE_STAR_GAP) * 2.0
const PILL_BOX: Vector2 = Vector2(440.0, 72.0)
const PILL_Y: float = 332.0
## new_best_pill: nine-patch 36 / 30 / 36 / 36 (README: 30 on top keeps a stretch row);
## its text row's centre is at y 33.
const PILL_MARGINS: Vector4 = Vector4(36.0, 30.0, 36.0, 36.0)
const PILL_TEXT_CENTRE_Y: float = 33.0
const PILL_BADGE: float = 56.0
const PILL_FONT: int = 48
const PILL_GAP: int = 12
const BEST_Y: float = 420.0
const BEST_HEIGHT: float = 48.0
const BEST_ICON: float = 48.0
const BEST_FONT: int = 44
const BEST_GAP: int = 12
const DIVIDER_Y: float = 484.0
const CELL_Y: float = 504.0
const CELL_SIZE: Vector2 = Vector2(400.0, 232.0)
const CREATURE_X: float = -428.0
const COINS_X: float = 28.0
const SCENE_HEIGHT: float = 176.0
const CREATURE_ANCHOR_Y: float = 0.52
const NAME_Y: float = 184.0
const NAME_HEIGHT: float = 44.0
const NAME_FONT: int = 40
const COIN_ROW_Y: float = 36.0
const COIN_ROW_HEIGHT: float = 96.0
const COIN_ICON: float = 72.0
const COIN_GAP: int = 16
const TOTAL_ROW_Y: float = 148.0
const TOTAL_ROW_HEIGHT: float = 40.0
const TOTAL_ICON: float = 36.0
const TOTAL_FONT: int = 36
const TOTAL_GAP: int = 12
const BOOK_Y: float = 752.0
const BOOK_HEIGHT: float = 64.0
const AD_Y: float = 840.0
const AD_HEIGHT: float = 136.0
const PLAY_Y: float = 1024.0
const HOME_Y: float = 1224.0
const SHOP_Y: float = 1376.0
const PRIMARY_HEIGHT: float = 184.0
const SECONDARY_HEIGHT: float = 136.0
## The fitted panel (ResultKit.CONTENT_TO_BUTTONS): the cells always end the fixed part;
## the Book row comes 16 under them, the Revive row 24 under what is above it. With both
## drawn the panel is the spec's 1560 (2.1); the button column is Play again to the
## panel's bottom (PLAY_Y to 1560: 536).
const CELLS_END: float = CELL_Y + 232.0
const BOOK_GAP: float = BOOK_Y - CELLS_END
const AD_GAP: float = AD_Y - BOOK_Y - BOOK_HEIGHT
const COLUMN_HEIGHT: float = UiTokens.GAME_OVER_PANEL_HEIGHT - PLAY_Y

## Read from the system on every opening unless `follow_system_motion` is false (tests).
var reduce_motion: bool = false
var follow_system_motion: bool = true

var _balance: Balance
var _textures: CreatureTextures
var _panel: Control
var _content: Control
var _banner: TitleBanner
var _score_label: ScoreDisplay
var _star_left: TextureRect
var _star_right: TextureRect
var _new_best_badge: NinePatchRect
var _best_row: HBoxContainer
var _best_label: Label
var _divider: ColorRect
var _creature_box: Control
var _scene_art: TextureRect
var _creature_view: ResultCreature
var _creature_name: Label
var _coin_box: Control
var _coin_row: HBoxContainer
var _coin_icon: TextureRect
var _coin_label: Label
var _total_row: HBoxContainer
var _total_label: Label
var _book_row: BookRowView
var _play_again_button: HomeArtButton
var _home_button: HomeArtButton
var _shop_button: HomeArtButton
var _ad_slot: Control
var _revive_button: WatchButton
var _dim: Control
var _coin_tween: Tween = null
var _bounce_tween: Tween = null
var _coin_target: int = 0
var _total_target: int = 0
var _steps_done: int = 0
var _steps_total: int = 0
var _close_tween: Tween = null
var _shown_score: int = 0


func _ready() -> void:
	_balance = Balance.load_default()
	_textures = CreatureTextures.new()
	_dim = $Dim
	_panel = %Panel
	_content = $Safe/Layout/Panel/Content
	_banner = $Safe/Layout/Panel/Banner as TitleBanner
	_ad_slot = %AdSlot
	_revive_button = %ReviveButton
	_build()
	_revive_button.set_placement(AdService.PLACEMENT_REVIVE)
	_revive_button.context_source = func() -> Dictionary: return Revive.context(AdService.PLACEMENT_REVIVE)
	_revive_button.offer_settled.connect(_on_revive_offer_settled)
	_revive_button.watch_started.connect(func(placement: String) -> void: Revive.note_tap(placement))
	_revive_button.rewarded.connect(_on_revive_rewarded)
	_play_again_button.pressed.connect(GameEvents.request_restart)
	_home_button.pressed.connect(func() -> void: home_pressed.emit())
	_shop_button.pressed.connect(func() -> void: shop_pressed.emit())
	# A tap on the card or the dim (not on a button) skips the coin count-up (9.1).
	_dim.gui_input.connect(_on_panel_input)
	(get_node("Safe/Layout/Panel/Card") as Control).gui_input.connect(_on_panel_input)
	visibility_changed.connect(_on_visibility_changed)
	_coin_box.visible = false
	_book_row.visible = false
	_fit_panel()


# --- Build (2.1) ---------------------------------------------------------------------

func _build() -> void:
	var caption: Label = ResultKit.make_label("ScoreCaption", SCORE_CAPTION, CAPTION_FONT)
	_add(caption)
	ResultKit.place_label(caption, ResultKit.row(CAPTION_Y, 36.0))
	_star_left = ResultKit.make_icon("StarLeft", STAR_ART, SCORE_STAR_SIDE)
	_add(_star_left)
	ResultKit.place(_star_left, ResultKit.box(SCORE_STAR_LEFT_X, SCORE_STAR_CENTRE_Y - SCORE_STAR_SIDE * 0.5, SCORE_STAR_SIDE, SCORE_STAR_SIDE))
	_star_right = ResultKit.make_icon("StarRight", STAR_ART, SCORE_STAR_SIDE)
	_add(_star_right)
	ResultKit.place(_star_right, ResultKit.box(SCORE_STAR_RIGHT_X, SCORE_STAR_CENTRE_Y - SCORE_STAR_SIDE * 0.5, SCORE_STAR_SIDE, SCORE_STAR_SIDE))
	_score_label = SCORE_SCENE.instantiate() as ScoreDisplay
	_score_label.name = "FinalScoreLabel"
	_score_label.add_theme_color_override("font_color", UiTokens.SCORE_OUTLINE)
	_score_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.0))
	_score_label.add_theme_constant_override("outline_size", 0)
	_score_label.add_theme_constant_override("shadow_offset_y", 0)
	_score_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_add(_score_label)
	_fit_score(0)
	# New best pill (item 3): the slot is always kept; the pill is drawn on a new best.
	_new_best_badge = NinePatchRect.new()
	_new_best_badge.name = "NewBestBadge"
	_new_best_badge.texture = PILL_ART
	_new_best_badge.patch_margin_left = int(PILL_MARGINS.x)
	_new_best_badge.patch_margin_top = int(PILL_MARGINS.y)
	_new_best_badge.patch_margin_right = int(PILL_MARGINS.z)
	_new_best_badge.patch_margin_bottom = int(PILL_MARGINS.w)
	_new_best_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_new_best_badge.visible = false
	_add(_new_best_badge)
	ResultKit.place(_new_best_badge, ResultKit.row(PILL_Y, PILL_BOX.y, PILL_BOX.x))
	var pill_row: HBoxContainer = ResultKit.make_group("BadgeRow", PILL_GAP)
	pill_row.add_child(ResultKit.make_icon("BadgeIcon", BADGE_ART, PILL_BADGE))
	pill_row.add_child(ResultKit.make_label("BadgeText", NEW_BEST_TEXT, PILL_FONT))
	_new_best_badge.add_child(pill_row)
	ResultKit.refresh_group(pill_row, Rect2(0.0, PILL_TEXT_CENTRE_Y - PILL_BOX.y * 0.5, PILL_BOX.x, PILL_BOX.y))
	# Best line (item 4).
	_best_row = ResultKit.make_group("BestRow", BEST_GAP)
	_best_row.add_child(ResultKit.make_icon("CrownIcon", CROWN_ART, BEST_ICON))
	_best_label = ResultKit.make_label("BestLabel", "Best 0", BEST_FONT)
	_best_row.add_child(_best_label)
	_add(_best_row)
	_own(_best_label)
	ResultKit.refresh_group(_best_row, ResultKit.row(BEST_Y, BEST_HEIGHT))
	_divider = ResultKit.make_divider("Divider")
	_add(_divider)
	ResultKit.place(_divider, ResultKit.row(DIVIDER_Y, UiTokens.RESULT_DIVIDER.y, UiTokens.RESULT_DIVIDER.x))
	_build_creature_cell()
	_build_coin_cell()
	_book_row = BookRowView.new()
	_book_row.name = "BookRow"
	_add(_book_row)
	ResultKit.refresh_group(_book_row, ResultKit.row(BOOK_Y, BOOK_HEIGHT))
	ResultKit.place(_ad_slot, ResultKit.row(AD_Y, AD_HEIGHT))
	_play_again_button = ResultKit.make_primary("PlayAgainButton", "Play again", RESTART_ART)
	_add(_play_again_button)
	ResultKit.place(_play_again_button, ResultKit.row(PLAY_Y, PRIMARY_HEIGHT))
	_home_button = ResultKit.make_secondary("HomeButton", "Home", HOME_ART)
	_add(_home_button)
	ResultKit.place(_home_button, ResultKit.row(HOME_Y, SECONDARY_HEIGHT))
	_shop_button = ResultKit.make_secondary("ShopButton", "Shop", SHOP_ART)
	_add(_shop_button)
	ResultKit.place(_shop_button, ResultKit.row(SHOP_Y, SECONDARY_HEIGHT))
	# The focus order is the column's: Revive (when drawn), Play again, Home, Shop.
	_play_again_button.focus_neighbor_bottom = _play_again_button.get_path_to(_home_button)
	_home_button.focus_neighbor_top = _home_button.get_path_to(_play_again_button)
	_home_button.focus_neighbor_bottom = _home_button.get_path_to(_shop_button)
	_shop_button.focus_neighbor_top = _shop_button.get_path_to(_home_button)


func _build_creature_cell() -> void:
	_creature_box = Control.new()
	_creature_box.name = "CreatureBox"
	_creature_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(_creature_box)
	ResultKit.place(_creature_box, ResultKit.box(CREATURE_X, CELL_Y, CELL_SIZE.x, CELL_SIZE.y))
	_scene_art = ResultKit.make_icon("SceneArt", SCENE_ART, SCENE_HEIGHT)
	_creature_box.add_child(_scene_art)
	ResultKit.place(_scene_art, Rect2(0.0, 0.0, CELL_SIZE.x, SCENE_HEIGHT))
	_creature_view = ResultCreature.new()
	_creature_view.name = "CreatureView"
	_creature_view.body_side = UiTokens.RESULT_CREATURE_BODY
	_creature_view.anchor = Vector2(0.5, CREATURE_ANCHOR_Y)
	_creature_box.add_child(_creature_view)
	_own(_creature_view)
	ResultKit.place(_creature_view, Rect2(0.0, 0.0, CELL_SIZE.x, SCENE_HEIGHT))
	_creature_name = ResultKit.make_label("CreatureName", "", NAME_FONT)
	_creature_box.add_child(_creature_name)
	_own(_creature_name)
	ResultKit.place_label(_creature_name, Rect2(0.0, NAME_Y, CELL_SIZE.x, NAME_HEIGHT))


func _build_coin_cell() -> void:
	_coin_box = Control.new()
	_coin_box.name = "CoinBox"
	_coin_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(_coin_box)
	ResultKit.place(_coin_box, ResultKit.box(COINS_X, CELL_Y, CELL_SIZE.x, CELL_SIZE.y))
	_coin_row = ResultKit.make_group("CoinRow", COIN_GAP)
	_coin_icon = ResultKit.make_icon("CoinIcon", COIN_ART, COIN_ICON)
	_coin_row.add_child(_coin_icon)
	_coin_label = ResultKit.make_label("CoinLabel", "+0", UiTokens.RESULT_COIN_FONT, UiTokens.GOLD_DARK)
	_coin_row.add_child(_coin_label)
	_coin_box.add_child(_coin_row)
	_own(_coin_icon)
	_own(_coin_label)
	ResultKit.refresh_group(_coin_row, Rect2(0.0, COIN_ROW_Y, CELL_SIZE.x, COIN_ROW_HEIGHT))
	_total_row = ResultKit.make_group("TotalRow", TOTAL_GAP)
	_total_row.add_child(ResultKit.make_icon("TotalIcon", COIN_SMALL_ART, TOTAL_ICON))
	_total_label = ResultKit.make_label("TotalLabel", "0", TOTAL_FONT)
	_total_row.add_child(_total_label)
	_coin_box.add_child(_total_row)
	_own(_total_label)
	ResultKit.refresh_group(_total_row, Rect2(0.0, TOTAL_ROW_Y, CELL_SIZE.x, TOTAL_ROW_HEIGHT))


## The panel fits what it shows (ResultKit.CONTENT_TO_BUTTONS). Fixed from the top: the
## caption to the two cells (the pill's slot is kept, 2.3). Then the Book row (when
## drawn) and the Revive row (when drawn), each taken out when absent, then Play again,
## Home and Shop. The buttons' places on screen never change (the panel's bottom is
## S_bot); the panel's top and the banner come down instead. A drawn Revive row is 48
## above Play again; a late offer (m4 6.3) lays the panel out again around it.
func _fit_panel() -> void:
	var y: float = CELLS_END
	if _book_row.visible:
		y += BOOK_GAP
		ResultKit.refresh_group(_book_row, ResultKit.row(y, BOOK_HEIGHT))
		y += BOOK_HEIGHT
	else:
		ResultKit.refresh_group(_book_row, ResultKit.row(CELLS_END + BOOK_GAP, BOOK_HEIGHT))
	if _revive_button.is_drawn():
		y += AD_GAP
		ResultKit.place(_ad_slot, ResultKit.row(y, AD_HEIGHT))
		y += AD_HEIGHT + ResultKit.AD_TO_BUTTONS
	else:
		# Taken out: an empty slot at the content's end (a late offer fits it again).
		ResultKit.place(_ad_slot, ResultKit.row(y, 0.0))
		y += ResultKit.CONTENT_TO_BUTTONS
	ResultKit.place(_play_again_button, ResultKit.row(y, PRIMARY_HEIGHT))
	ResultKit.place(_home_button, ResultKit.row(y + HOME_Y - PLAY_Y, SECONDARY_HEIGHT))
	ResultKit.place(_shop_button, ResultKit.row(y + SHOP_Y - PLAY_Y, SECONDARY_HEIGHT))
	ResultKit.set_panel_height(_panel, y + COLUMN_HEIGHT)


## The panel's height now (fitted to what it shows; 1560 with the Book and Revive rows).
func panel_height() -> float:
	return -_panel.offset_top


## Adds `node` to the panel's content (behind the banner) with a unique name.
func _add(node: Control) -> void:
	_content.add_child(node)
	_own(node)


func _own(node: Node) -> void:
	node.owner = self
	node.unique_name_in_owner = true


## The score's font for `score`: 176, shrunk to fit SCORE_ROOM (592: 16 px clear of each
## star), never under 58. The fit is for the widest number with as many digits, so no step
## of the count-up is wider. The label is placed again on its 640 box after the change.
func _fit_score(score: int) -> void:
	var font: Font = _score_label.get_theme_font("font")
	var base: int = UiTokens.GAME_OVER_SCORE_FONT
	var text: String = ResultKit.widest_digits(UiFormat.score(score), font, base)
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, base).x
	var fitted: int = base
	if width > SCORE_ROOM:
		fitted = maxi(int(floor(float(base) * SCORE_ROOM / width)), UiTokens.GAME_OVER_SCORE_FONT_MIN)
		# Glyph widths do not scale exactly with the size: step down until it fits.
		while fitted > UiTokens.GAME_OVER_SCORE_FONT_MIN and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > SCORE_ROOM:
			fitted -= 1
	_score_label.set_fixed_font_size(fitted)
	ResultKit.place_label(_score_label, ResultKit.row(SCORE_Y, UiTokens.GAME_OVER_SCORE_BOX.y, UiTokens.GAME_OVER_SCORE_BOX.x))


# --- Show -----------------------------------------------------------------------------

## Fills the screen from the `game_over` signal arguments and opens it. The coin
## cell and the book row stay hidden until `show_coins` / `show_book_unlocks`.
func show_result(score: int, best: int, largest_size: int, is_new_best: bool) -> void:
	_stop_coin_countup()
	if follow_system_motion:
		reduce_motion = CurrentView.system_reduce_motion()
	# The largest creature is drawn in the equipped set (m6 7.2).
	_textures = SkinTextures.equipped()
	_coin_box.visible = false
	_book_row.visible = false
	_best_label.text = "Best %s" % UiFormat.score(best)
	_new_best_badge.visible = is_new_best
	var has_creature: bool = largest_size >= 1 and largest_size <= _balance.max_size()
	_creature_box.visible = has_creature
	if has_creature:
		_creature_view.show_creature(largest_size, _balance, _textures)
		_creature_name.text = _balance.creature_name(largest_size)
	else:
		_creature_view.show_creature(0, _balance, _textures)
		_creature_name.text = ""
	_kill_close_tween()
	modulate.a = 1.0
	var was_open: bool = visible
	UiMotion.free_sparkles(self)
	open()
	_stop_score_bump()
	_shown_score = score
	_fit_score(score)
	_score_label.count_to(score, 0.0 if reduce_motion else COUNT_UP_SECONDS)
	if not reduce_motion and not was_open:
		_celebrate()
	# The Revive row: drawn only when an offer is possible (6.4); never auto-plays.
	_revive_button.begin()
	_fit_panel()


## A bump left from an earlier opening ends at once (the score stands at 1.0).
func _stop_score_bump() -> void:
	if _score_label.has_meta("bump_tween"):
		var old: Variant = _score_label.get_meta("bump_tween")
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
	_score_label.scale = Vector2.ONE


## The celebration (2.4): 12 sparkles leave the banner's centre over 220 px in 0.7 s.
func _celebrate() -> void:
	var centre: Vector2 = _banner.position + _banner.size * 0.5
	UiMotion.sparkle_burst(_panel, centre, UiTokens.GAME_OVER_SPARKLES, UiTokens.GAME_OVER_SPARKLE_REACH,
			UiTokens.GAME_OVER_SPARKLE_S, ResultKit.SPARKLE_ART, UiTokens.SPARKLE_BOX)


func close() -> void:
	_kill_close_tween()
	modulate.a = 1.0
	if _revive_button != null:
		_revive_button.end()
	super.close()
	# Nothing runs while hidden (part 8): the score and the coins stand at their end.
	if _score_label != null:
		_score_label.show_score(_shown_score)
		_stop_score_bump()
	if is_coin_counting():
		_stop_coin_countup()
		_set_coin_value(_coin_target)
		_total_label.text = UiFormat.score(_total_target)
		_coin_icon.scale = Vector2.ONE
	UiMotion.free_sparkles(self)


## Hidden (closed, or covered by the Shop): no sparkle stays alive.
func _on_visibility_changed() -> void:
	if not visible:
		UiMotion.free_sparkles(self)


# --- Revive row (m4 6.3, 6.4) -------------------------------------------------

func revive_button() -> WatchButton:
	return _revive_button


## The row's reserved place (drawn or not).
func ad_slot() -> Control:
	return _ad_slot


func _on_revive_offer_settled(drawn: bool) -> void:
	if drawn:
		Revive.note_offer(AdService.PLACEMENT_REVIVE)
		# A late offer: the row takes its slot and the content above it moves up.
		_fit_panel()
	else:
		Revive.settle(false)


## The revive was granted: the game brings the pool back while this screen
## fades out over REVIVE_CLOSE_S and closes.
func _on_revive_rewarded(_placement: String) -> void:
	if not Revive.grant(AdService.PLACEMENT_REVIVE):
		return
	_revive_button.end()
	_kill_close_tween()
	_close_tween = create_tween()
	_close_tween.tween_property(self, "modulate:a", 0.0, REVIVE_CLOSE_S)
	_close_tween.tween_callback(close)


func _kill_close_tween() -> void:
	if _close_tween != null and _close_tween.is_valid():
		_close_tween.kill()
	_close_tween = null


# --- Coins (8.6, 9.1) --------------------------------------------------------

## Seconds of the count-up for `earned` coins: `clamp(per_coin * N, min, max)`.
static func countup_seconds(earned: int, tunables: Balance) -> float:
	return clampf(tunables.get_float("coin_countup_per_coin_s") * float(earned),
			tunables.get_float("coin_countup_min_s"), tunables.get_float("coin_countup_max_s"))


## Shows the coin cell and starts the count-up of "+N" from 0 to `earned` (the
## wiring Task calls this once per game, right after `show_result`). `total` is
## the balance after the game (and after any book coins); it is shown under the
## number once the count ends. The coins are already saved: this only draws.
## `animate` false (Reduce Motion, tests) shows the end state at once.
func show_coins(earned: int, total: int, animate: bool = true) -> void:
	_stop_coin_countup()
	ResultKit.free_sprays(self, ResultKit.COIN_SPARKLE_TAG)
	_coin_target = maxi(earned, 0)
	_total_target = maxi(total, 0)
	_coin_box.visible = true
	_coin_icon.pivot_offset = _coin_icon.size * 0.5
	_coin_icon.scale = Vector2.ONE
	_steps_done = 0
	_steps_total = mini(_coin_target, _balance.get_int("coin_countup_steps"))
	if not animate or _coin_target <= 0 or not is_inside_tree():
		_finish_coin_countup()
		return
	_set_coin_value(0)
	_total_label.text = UiFormat.score(maxi(_total_target - _coin_target, 0))
	var seconds: float = countup_seconds(_coin_target, _balance)
	_coin_tween = create_tween()
	_coin_tween.tween_method(_on_coin_progress, 0.0, 1.0, seconds)
	_coin_tween.tween_callback(_finish_coin_countup)


## True while the "+N" counts up.
func is_coin_counting() -> bool:
	return _coin_tween != null and _coin_tween.is_valid()


## Jumps the count-up to its end (the tap on the panel). The saved balance is not
## touched: nothing here writes it.
func skip_coin_countup() -> void:
	if is_coin_counting():
		_finish_coin_countup()
		# A skipped count leaves no coin sparkle behind (B25).
		ResultKit.free_sprays(self, ResultKit.COIN_SPARKLE_TAG)


## Puts the total line to `total` at once (the balance changed in the Shop). The
## count-up is not replayed.
func set_total(total: int) -> void:
	_total_target = maxi(total, 0)
	if not is_coin_counting():
		_total_label.text = UiFormat.score(_total_target)


func _on_coin_progress(progress: float) -> void:
	_set_coin_value(roundi(float(_coin_target) * progress))
	var due: int = mini(int(floor(progress * float(_steps_total))), _steps_total)
	while _steps_done < due:
		_coin_step(_steps_done)
		_steps_done += 1


func _coin_step(index: int) -> void:
	var pitch: float = COIN_PITCH_FROM
	if _steps_total > 1:
		pitch = lerpf(COIN_PITCH_FROM, COIN_PITCH_TO, float(index) / float(_steps_total - 1))
	_bounce_coin()
	# Phase 4 10.2 (SOU-264): 2 gold sparkles leave the coin icon per step.
	ResultKit.coin_sparkles(self, _coin_icon, index, reduce_motion,
			countup_seconds(_coin_target, _balance) / float(maxi(_steps_total, 1)))
	var audio: AudioDirector = get_node_or_null("/root/Audio") as AudioDirector
	if audio != null and AudioDirector.CUES.has(COIN_CUE):
		audio.play_cue(COIN_CUE, pitch)
	coin_stepped.emit(index, _steps_total, pitch)


## The coin icon scales to 1.15 and back in 0.1 s.
func _bounce_coin() -> void:
	if _bounce_tween != null and _bounce_tween.is_valid():
		_bounce_tween.kill()
	_coin_icon.pivot_offset = _coin_icon.size * 0.5
	_bounce_tween = create_tween()
	_bounce_tween.tween_property(_coin_icon, "scale", Vector2.ONE * UiTokens.COIN_ICON_BOUNCE, UiTokens.COIN_ICON_BOUNCE_S * 0.5)
	_bounce_tween.tween_property(_coin_icon, "scale", Vector2.ONE, UiTokens.COIN_ICON_BOUNCE_S * 0.5)


func _finish_coin_countup() -> void:
	_stop_coin_countup()
	_set_coin_value(_coin_target)
	_total_label.text = UiFormat.score(_total_target)
	_coin_icon.scale = Vector2.ONE
	coin_countup_finished.emit()


func _stop_coin_countup() -> void:
	if _coin_tween != null and _coin_tween.is_valid():
		_coin_tween.kill()
	_coin_tween = null
	if _bounce_tween != null and _bounce_tween.is_valid():
		_bounce_tween.kill()
	_bounce_tween = null


func _set_coin_value(value: int) -> void:
	_coin_label.text = "+%s" % UiFormat.score(value)


func _on_panel_input(event: InputEvent) -> void:
	var pressed: bool = false
	if event is InputEventMouseButton:
		pressed = (event as InputEventMouseButton).pressed
	elif event is InputEventScreenTouch:
		pressed = (event as InputEventScreenTouch).pressed
	if pressed:
		skip_coin_countup()


# --- Ocean Book row (8.6) ----------------------------------------------------

## The entries this game unlocked: their pictures (at most 5, then "+n") and the
## "+N" coins for them. An empty list hides the row (its slot stays). These coins were
## added to the balance mid-game; the coin cell counts only the game's own coins.
func show_book_unlocks(sizes: Array[int], book_coins: int) -> void:
	_book_row.show_unlocks(sizes, book_coins, _balance, _textures)
	_fit_panel()


# --- Read-outs (tests, QA) -------------------------------------------------------

## The final score, even while the count-up is still running.
func score_text() -> String:
	return _score_label.final_text()


func score_label() -> ScoreDisplay:
	return _score_label


func best_text() -> String:
	return _best_label.text


func new_best_visible() -> bool:
	return _new_best_badge.visible


func new_best_pill() -> Control:
	return _new_best_badge


func creature_name_text() -> String:
	return _creature_name.text if _creature_box.visible else ""


func creature_view() -> ResultCreature:
	return _creature_view


func banner() -> TitleBanner:
	return _banner


func panel() -> Control:
	return _panel


func coin_row_visible() -> bool:
	return _coin_box.visible


## The "+N" text on screen now ("+38", or "+7" mid count-up).
func coin_text() -> String:
	return _coin_label.text


func total_text() -> String:
	return _total_label.text


func book_row() -> BookRowView:
	return _book_row


func book_row_visible() -> bool:
	return _book_row.visible


func book_picture_count() -> int:
	return _book_row.picture_count()


func book_more_text() -> String:
	return _book_row.more_text()


func book_coins_text() -> String:
	return _book_row.coins_text()


func play_again_button() -> Button:
	return _play_again_button


func home_button() -> Button:
	return _home_button


func shop_button() -> Button:
	return _shop_button


## The three buttons top to bottom: Play again, Home, Shop.
func buttons() -> Array[Button]:
	return [_play_again_button, _home_button, _shop_button]
