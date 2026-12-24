class_name LevelFailScreen
extends UiScreen
## Not this time (phase4-screens.md 3.2; SOU-245; the data of m3-design.md 7.6): a modal
## over the frozen pool. `panel_cream` 952 wide (1280 tall with every row; it fits what it
## shows, `_fit_panel`) with its bottom on S_bot and the `banner_wood` "Not this time" over
## its top edge. Inside, from the panel's top: the cause line ("The pile got too high." / "Out of drops."), the goal
## progress on a cream `book_chip` ("Score 410 / 460", "Octopus: not yet", "Drops 60 / 60"),
## the Ocean Book row's slot, the ad row's slot, then Try again (gold, the size and x of
## Game Over's Play again), Levels, Home and Shop (cream). No coin row: nothing is paid
## for a fail.
##
## It only draws and emits; the wiring Task (M3-10) connects the signals to `main.gd`.
## Android Back goes to the map (7.7): `handle_back()` emits `levels`.
##
## M4 ad rows (m4-design.md 6.5, 6.6; SOU-180): one row 48 px above Try again, "Watch:
## Revive" for "Pile too high" or "Watch: +5 drops" for "Out of drops". Its slot is always
## kept, so the four buttons never move. A granted Revive closes the overlay over
## REVIVE_CLOSE_S, a granted +5 drops fades it out over EXTRA_DROPS_CLOSE_S; the game
## (through `Revive`) continues the attempt.

## Replay the level at once (same seed).
signal try_again
## Back to the level map.
signal levels
## Back to the main menu (the wiring Task, M3-10, connects it).
signal home
## The Shop button: `UiRoot` opens the Shop over this screen (7.7: it returns here).
signal shop

const FAIL_PILE: String = "pile"
const FAIL_OUT_OF_DROPS: String = "out_of_drops"
const CAUSE_PILE: String = "The pile got too high."
const CAUSE_OUT_OF_DROPS: String = "Out of drops."
const REVIVE_CLOSE_S: float = 0.2
const EXTRA_DROPS_CLOSE_S: float = 0.3

const CHIP_ART: Texture2D = preload("res://assets/ui/art/phase2/book_chip.png")
const RESTART_ART: Texture2D = preload("res://assets/ui/art/phase4/icon_restart.png")
const LEVELS_ART: Texture2D = preload("res://assets/ui/art/phase4/icon_levels.png")
const HOME_ART: Texture2D = preload("res://assets/ui/art/phase4/icon_home.png")
const SHOP_ART: Texture2D = preload("res://assets/ui/art/home/icon_shop.png")

# --- The boxes of 3.2 (y from p) -------------------------------------------------------
const CAUSE_Y: float = 104.0
const CAUSE_HEIGHT: float = 56.0
const CAUSE_FONT: int = 56
const CHIP_Y: float = 176.0
const CHIP_BOX: Vector2 = Vector2(760.0, 96.0)
## book_chip: white, tinted cream in code (Phase 2 README), nine-patch 24 / 20 / 24 / 26.
const CHIP_MARGINS: Vector4 = Vector4(24.0, 20.0, 24.0, 26.0)
const CHIP_TINT: Color = Color("#FFF3D6")
const CHIP_TEXT_INSET: float = 24.0
const PROGRESS_FONT: int = 52
const PROGRESS_FONT_MIN: int = 36
const BOOK_Y: float = 296.0
const BOOK_HEIGHT: float = 64.0
const AD_Y: float = 408.0
const AD_HEIGHT: float = 136.0
const TRY_AGAIN_Y: float = 592.0
const LEVELS_Y: float = 792.0
const HOME_Y: float = 944.0
const SHOP_Y: float = 1096.0
const PRIMARY_HEIGHT: float = 184.0
const SECONDARY_HEIGHT: float = 136.0
## The fitted panel (ResultKit.CONTENT_TO_BUTTONS): the chip always ends the fixed part;
## the Book row comes 24 under it, the ad row 48 under what is above it. With both drawn
## the panel is the spec's 1280 (3.2); the button column is Try again to the bottom (688).
const CHIP_END: float = CHIP_Y + 96.0
const BOOK_GAP: float = BOOK_Y - CHIP_END
const AD_GAP: float = AD_Y - BOOK_Y - BOOK_HEIGHT
const COLUMN_HEIGHT: float = UiTokens.LEVEL_FAIL_PANEL_HEIGHT - TRY_AGAIN_Y

var _ad_button: WatchButton
var _ad_slot: Control
var _content: Control
var _cause_label: Label
var _progress_chip: NinePatchRect
var _progress_label: Label
var _book_row: BookRowView
var _try_again_button: HomeArtButton
var _levels_button: HomeArtButton
var _home_button: HomeArtButton
var _shop_button: HomeArtButton

var _balance: Balance
var _textures: CreatureTextures
var _close_tween: Tween = null


func _ready() -> void:
	_balance = Balance.load_default()
	_textures = CreatureTextures.new()
	_content = $Safe/Layout/Panel/Content
	_ad_slot = %AdSlot
	_ad_button = %AdButton
	_build()
	_ad_button.context_source = func() -> Dictionary: return Revive.context(_ad_button.placement)
	_ad_button.offer_settled.connect(_on_ad_offer_settled)
	_ad_button.watch_started.connect(func(placement: String) -> void: Revive.note_tap(placement))
	_ad_button.rewarded.connect(_on_ad_rewarded)
	_try_again_button.pressed.connect(func() -> void: try_again.emit())
	_levels_button.pressed.connect(func() -> void: levels.emit())
	_home_button.pressed.connect(func() -> void: home.emit())
	_shop_button.pressed.connect(func() -> void: shop.emit())
	_fit_panel()


func _build() -> void:
	_cause_label = ResultKit.make_label("CauseLabel", CAUSE_PILE, CAUSE_FONT)
	_add(_cause_label)
	ResultKit.place_label(_cause_label, ResultKit.row(CAUSE_Y, CAUSE_HEIGHT))
	_progress_chip = NinePatchRect.new()
	_progress_chip.name = "ProgressCard"
	_progress_chip.texture = CHIP_ART
	_progress_chip.patch_margin_left = int(CHIP_MARGINS.x)
	_progress_chip.patch_margin_top = int(CHIP_MARGINS.y)
	_progress_chip.patch_margin_right = int(CHIP_MARGINS.z)
	_progress_chip.patch_margin_bottom = int(CHIP_MARGINS.w)
	# The tint is the chip's own (self_modulate), so the navy words keep their colour.
	_progress_chip.self_modulate = CHIP_TINT
	_progress_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(_progress_chip)
	ResultKit.place(_progress_chip, ResultKit.row(CHIP_Y, CHIP_BOX.y, CHIP_BOX.x))
	_progress_label = ResultKit.make_label("ProgressLabel", "", PROGRESS_FONT)
	_progress_chip.add_child(_progress_label)
	_own(_progress_label)
	_place_progress()
	_book_row = BookRowView.new()
	_book_row.name = "BookRow"
	_add(_book_row)
	ResultKit.refresh_group(_book_row, ResultKit.row(BOOK_Y, BOOK_HEIGHT))
	ResultKit.place(_ad_slot, ResultKit.row(AD_Y, AD_HEIGHT))
	_try_again_button = ResultKit.make_primary("TryAgainButton", "Try again", RESTART_ART)
	_add(_try_again_button)
	ResultKit.place(_try_again_button, ResultKit.row(TRY_AGAIN_Y, PRIMARY_HEIGHT))
	_levels_button = ResultKit.make_secondary("LevelsButton", "Levels", LEVELS_ART)
	_add(_levels_button)
	ResultKit.place(_levels_button, ResultKit.row(LEVELS_Y, SECONDARY_HEIGHT))
	_home_button = ResultKit.make_secondary("HomeButton", "Home", HOME_ART)
	_add(_home_button)
	ResultKit.place(_home_button, ResultKit.row(HOME_Y, SECONDARY_HEIGHT))
	_shop_button = ResultKit.make_secondary("ShopButton", "Shop", SHOP_ART)
	_add(_shop_button)
	ResultKit.place(_shop_button, ResultKit.row(SHOP_Y, SECONDARY_HEIGHT))


## The panel fits what it shows (ResultKit.CONTENT_TO_BUTTONS): the cause and the chip,
## then the Book row and the ad row only when drawn, then the four buttons. The buttons
## keep their places on screen; the panel's top and the banner come down. A drawn ad row
## is 48 above Try again; a late offer (m4 6.3) lays the panel out again around it.
func _fit_panel() -> void:
	var y: float = CHIP_END
	if _book_row.visible:
		y += BOOK_GAP
		ResultKit.refresh_group(_book_row, ResultKit.row(y, BOOK_HEIGHT))
		y += BOOK_HEIGHT
	else:
		ResultKit.refresh_group(_book_row, ResultKit.row(CHIP_END + BOOK_GAP, BOOK_HEIGHT))
	if _ad_button.is_drawn():
		y += AD_GAP
		ResultKit.place(_ad_slot, ResultKit.row(y, AD_HEIGHT))
		y += AD_HEIGHT + ResultKit.AD_TO_BUTTONS
	else:
		# Taken out: an empty slot at the content's end (a late offer fits it again).
		ResultKit.place(_ad_slot, ResultKit.row(y, 0.0))
		y += ResultKit.CONTENT_TO_BUTTONS
	ResultKit.place(_try_again_button, ResultKit.row(y, PRIMARY_HEIGHT))
	ResultKit.place(_levels_button, ResultKit.row(y + LEVELS_Y - TRY_AGAIN_Y, SECONDARY_HEIGHT))
	ResultKit.place(_home_button, ResultKit.row(y + HOME_Y - TRY_AGAIN_Y, SECONDARY_HEIGHT))
	ResultKit.place(_shop_button, ResultKit.row(y + SHOP_Y - TRY_AGAIN_Y, SECONDARY_HEIGHT))
	ResultKit.set_panel_height(%Panel as Control, y + COLUMN_HEIGHT)


## The panel's height now (fitted; 1280 with the Book and ad rows).
func panel_height() -> float:
	return -(%Panel as Control).offset_top


func _add(node: Control) -> void:
	_content.add_child(node)
	_own(node)


func _own(node: Node) -> void:
	node.owner = self
	node.unique_name_in_owner = true


## The progress words fit the chip less its insets (48, down to 36), then are placed
## again on the chip.
func _place_progress() -> void:
	var room: float = CHIP_BOX.x - CHIP_TEXT_INSET * 2.0
	var fitted: int = ResultKit.fit_font(_progress_label, _progress_label.text, PROGRESS_FONT, PROGRESS_FONT_MIN, room)
	_progress_label.add_theme_font_size_override("font_size", fitted)
	ResultKit.place_label(_progress_label, Rect2(CHIP_TEXT_INSET, 0.0, room, CHIP_BOX.y - 6.0))


## Fills the overlay and opens it. `reason` is the game's `FAIL_PILE` or
## `FAIL_OUT_OF_DROPS`; `goal_type`, `value` and `target` are the last
## `level_goal_progress` (Score: the score; Make: the largest creature made;
## Survive: the drops made).
func show_fail(reason: String, goal_type: String, value: int, target: int) -> void:
	_cause_label.text = CAUSE_OUT_OF_DROPS if reason == FAIL_OUT_OF_DROPS else CAUSE_PILE
	_progress_label.text = progress_line(goal_type, value, target, _balance)
	_place_progress()
	_book_row.show_unlocks([] as Array[int], 0, _balance, _textures)
	_kill_close_tween()
	modulate.a = 1.0
	open()
	# The row of the cause (6.5, 6.6): drawn only when an offer is possible.
	_ad_button.set_placement(AdService.PLACEMENT_EXTRA_DROPS if reason == FAIL_OUT_OF_DROPS else AdService.PLACEMENT_REVIVE)
	_ad_button.begin()
	_fit_panel()


func close() -> void:
	_kill_close_tween()
	modulate.a = 1.0
	if _ad_button != null:
		_ad_button.end()
	super.close()


# --- Ad row (m4 6.5, 6.6) --------------------------------------------------------

func ad_button() -> WatchButton:
	return _ad_button


## The row's reserved place (drawn or not).
func ad_slot() -> Control:
	return _ad_slot


func _on_ad_offer_settled(drawn: bool) -> void:
	if drawn:
		Revive.note_offer(_ad_button.placement)
		# A late offer: the row takes its slot and the content above it moves up.
		_fit_panel()
	else:
		Revive.settle(false)


## The reward was granted: the game continues the attempt while the overlay
## closes (Revive 0.2 s) or fades out (+5 drops 0.3 s).
func _on_ad_rewarded(placement: String) -> void:
	if not Revive.grant(placement):
		return
	_ad_button.end()
	_kill_close_tween()
	var seconds: float = EXTRA_DROPS_CLOSE_S if placement == AdService.PLACEMENT_EXTRA_DROPS else REVIVE_CLOSE_S
	_close_tween = create_tween()
	_close_tween.tween_property(self, "modulate:a", 0.0, seconds)
	_close_tween.tween_callback(close)


func _kill_close_tween() -> void:
	if _close_tween != null and _close_tween.is_valid():
		_close_tween.kill()
	_close_tween = null


## The goal progress line of 7.6.
static func progress_line(goal_type: String, value: int, target: int, tunables: Balance) -> String:
	match goal_type:
		LevelBook.GOAL_SCORE:
			return "Score %s / %s" % [UiFormat.score(value), UiFormat.score(target)]
		LevelBook.GOAL_MAKE:
			var creature: String = tunables.creature_name(target) if tunables != null else "Creature"
			return "%s: %s" % [creature, "done" if value >= target else "not yet"]
		LevelBook.GOAL_SURVIVE:
			return "Drops %d / %d" % [value, target]
	return ""


## The entries this attempt unlocked and the coins paid at the unlock.
func show_book_unlocks(sizes: Array[int], book_coins: int) -> void:
	# The unlocked creatures are drawn in the equipped set (m6 7.2).
	_textures = SkinTextures.equipped()
	_book_row.show_unlocks(sizes, book_coins, _balance, _textures)
	_fit_panel()


## Android Back: to the map (7.7).
func handle_back() -> bool:
	if not visible:
		return false
	levels.emit()
	return true


func cause_text() -> String:
	return _cause_label.text


func progress_text() -> String:
	return _progress_label.text


func progress_label() -> Label:
	return _progress_label


func progress_chip() -> NinePatchRect:
	return _progress_chip


func banner() -> TitleBanner:
	return %Banner as TitleBanner


func panel() -> Control:
	return %Panel


func book_row() -> BookRowView:
	return _book_row


func try_again_button() -> Button:
	return _try_again_button


func levels_button() -> Button:
	return _levels_button


func home_button() -> Button:
	return _home_button


func shop_button() -> Button:
	return _shop_button


## The four buttons top to bottom: Try again, Levels, Home, Shop.
func buttons() -> Array[Button]:
	return [_try_again_button, _levels_button, _home_button, _shop_button]
