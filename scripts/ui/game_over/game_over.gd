class_name GameOverScreen
extends UiScreen
## Game Over (m1-design.md section 10, m2-design.md 8.6): final score, best
## score with the "New best" badge when beaten, the largest creature reached with
## its picture and name, the coin row (the "+N" that counts up, the coin icon,
## the new total under it), an Ocean Book row when the game unlocked entries, and
## three buttons in one column: Play again (primary), Home directly below it, then
## Shop below Home. The panel pops in, the ribbon stars twinkle and the score
## counts up. The wiring Task (M2-12) calls `show_coins` and `show_book_unlocks`
## after `show_result`; the coins are already saved, the count-up is only a picture.
##
## M4 Revive row (m4-design.md 6.3, 6.4; SOU-180): a "Watch: Revive" button in its
## own row above Play again, 48 px above it. The row's place is always kept, so
## Play again, Home and Shop never move whether it is drawn or not. The button
## asks the game through `Revive` whether it may be drawn; a granted revive closes
## this screen over REVIVE_CLOSE_S and the game brings the pool back.

## Back to the main menu (a secondary Home button below Play again).
signal home_pressed
## The Shop button below Home: `UiRoot` opens the Shop over this screen.
signal shop_pressed
## One step of the coin count-up: its index (0 based), the number of steps and the
## pitch of the `coin` cue (1.0 rising to 1.5).
signal coin_stepped(index: int, steps: int, pitch: float)
## The coin count-up reached its end (or was skipped by a tap on the panel).
signal coin_countup_finished

const CREATURE_RADIUS_PX: float = 74.0
const COUNT_UP_SECONDS: float = 0.8
## The book row shows this many entry pictures, then "+n".
const BOOK_ROW_MAX: int = 5
const BOOK_PICTURE_RADIUS_PX: float = 30.0
const COIN_CUE: String = "coin"
const COIN_PITCH_FROM: float = 1.0
const COIN_PITCH_TO: float = 1.5
## A granted revive closes the screen over this long (m4 6.4 step 2).
const REVIVE_CLOSE_S: float = 0.2
## Compact layout (Board 2026-12-07): with the Revive row's place kept, the
## tallest Game Over (new best, coin row, book row) does not fit a safe height
## under COMPACT_BELOW_PX (1080 × 1920): the ribbon's stars went off the top.
## Then the two captions hide, the creature picture, the coin number and the
## inner gaps shrink. The panel grows upward from the bottom, so Play again,
## Home, Shop and the Revive row keep their place; taller screens are unchanged.
const COMPACT_BELOW_PX: float = 2200.0
const BODY_PATH: String = "Safe/Layout/Panel/Card/Margin/Body"
const BODY_SEPARATION: int = 10
const BODY_SEPARATION_COMPACT: int = 4
const CREATURE_BOX_PX: float = 148.0
const CREATURE_BOX_COMPACT_PX: float = 104.0
const CREATURE_RADIUS_COMPACT_PX: float = 50.0
const COIN_FONT_PX: int = 104
const COIN_FONT_COMPACT_PX: int = 80
const COIN_ICON_PX: float = 84.0
const COIN_ICON_COMPACT_PX: float = 68.0

@onready var _score_label: ScoreDisplay = %FinalScoreLabel
@onready var _best_label: Label = %BestLabel
@onready var _new_best_badge: Control = %NewBestBadge
@onready var _creature_box: Control = %CreatureBox
@onready var _creature_view: CreaturePreview = %CreatureView
@onready var _creature_name: Label = %CreatureName
@onready var _coin_box: Control = %CoinBox
@onready var _coin_icon: TextureRect = %CoinIcon
@onready var _coin_label: Label = %CoinLabel
@onready var _total_label: Label = %TotalLabel
@onready var _book_row: Control = %BookRow
@onready var _book_pictures: HBoxContainer = %BookPictures
@onready var _book_more: Label = %BookMore
@onready var _book_coins: Label = %BookCoins
@onready var _play_again_button: Button = %PlayAgainButton
@onready var _home_button: Button = %HomeButton
@onready var _shop_button: Button = %ShopButton
@onready var _dim: Control = $Dim
@onready var _revive_button: WatchButton = %ReviveButton
@onready var _ad_slot: Control = %AdSlot

var _balance: Balance
var _textures: CreatureTextures
var _coin_tween: Tween = null
var _bounce_tween: Tween = null
var _coin_target: int = 0
var _total_target: int = 0
var _steps_done: int = 0
var _steps_total: int = 0
var _close_tween: Tween = null
var _inset_top: float = 0.0
var _inset_bottom: float = 0.0
var _compact: bool = false


func _ready() -> void:
	_balance = Balance.load_default()
	_textures = CreatureTextures.new()
	_revive_button.set_placement(AdService.PLACEMENT_REVIVE)
	_revive_button.context_source = func() -> Dictionary: return Revive.context(AdService.PLACEMENT_REVIVE)
	_revive_button.offer_settled.connect(_on_revive_offer_settled)
	_revive_button.watch_started.connect(func(placement: String) -> void: Revive.note_tap(placement))
	_revive_button.rewarded.connect(_on_revive_rewarded)
	get_viewport().size_changed.connect(_update_compact)
	_update_compact()
	_play_again_button.pressed.connect(GameEvents.request_restart)
	_home_button.pressed.connect(func() -> void: home_pressed.emit())
	_shop_button.pressed.connect(func() -> void: shop_pressed.emit())
	# A tap on the panel (not on a button) skips the coin count-up (9.1).
	_dim.gui_input.connect(_on_panel_input)
	(get_node("Safe/Layout/Panel/Card") as Control).gui_input.connect(_on_panel_input)
	_coin_box.visible = false
	_book_row.visible = false


## Fills the screen from the `game_over` signal arguments and opens it. The coin
## row and the book row stay hidden until `show_coins` / `show_book_unlocks`.
func show_result(score: int, best: int, largest_size: int, is_new_best: bool) -> void:
	_stop_coin_countup()
	# The largest creature is drawn in the equipped set (m6 7.2).
	_textures = SkinTextures.equipped()
	_coin_box.visible = false
	_book_row.visible = false
	_best_label.text = "Best %s" % UiFormat.score(best)
	_new_best_badge.visible = is_new_best
	_update_compact()
	var has_creature: bool = largest_size >= 1 and largest_size <= _balance.max_size()
	_creature_box.visible = has_creature
	if has_creature:
		_creature_view.show_creature(largest_size, _balance, _textures, _creature_radius())
		_creature_name.text = _balance.creature_name(largest_size)
	else:
		_creature_view.show_creature(0, _balance, _textures, _creature_radius())
	_kill_close_tween()
	modulate.a = 1.0
	open()
	_score_label.count_to(score, COUNT_UP_SECONDS)
	(get_node("Safe/Layout/Panel") as ModalPanel).celebrate()
	# The Revive row: drawn only when an offer is possible (6.4); never auto-plays.
	_revive_button.begin()


func close() -> void:
	_kill_close_tween()
	modulate.a = 1.0
	if _revive_button != null:
		_revive_button.end()
	super.close()


# --- Compact layout (Board 2026-12-07) ------------------------------------------

func set_insets(top: float, bottom: float) -> void:
	super.set_insets(top, bottom)
	_inset_top = top
	_inset_bottom = bottom
	_update_compact()


## True while the compact layout is used (a safe height under COMPACT_BELOW_PX).
func is_compact() -> bool:
	return _compact


func _creature_radius() -> float:
	return CREATURE_RADIUS_COMPACT_PX if _compact else CREATURE_RADIUS_PX


func _update_compact() -> void:
	if not is_inside_tree():
		return
	var safe_height: float = get_viewport_rect().size.y - _inset_top - _inset_bottom
	var compact: bool = safe_height < COMPACT_BELOW_PX
	if compact == _compact and is_node_ready():
		return
	_compact = compact
	var body: VBoxContainer = get_node(BODY_PATH) as VBoxContainer
	body.add_theme_constant_override("separation", BODY_SEPARATION_COMPACT if compact else BODY_SEPARATION)
	(get_node(BODY_PATH + "/ScoreCaption") as Control).visible = not compact
	(get_node(BODY_PATH + "/CreatureBox/CreatureCaption") as Control).visible = not compact
	_creature_view.custom_minimum_size.y = CREATURE_BOX_COMPACT_PX if compact else CREATURE_BOX_PX
	_coin_label.add_theme_font_size_override("font_size", COIN_FONT_COMPACT_PX if compact else COIN_FONT_PX)
	_coin_icon.custom_minimum_size = Vector2.ONE * (COIN_ICON_COMPACT_PX if compact else COIN_ICON_PX)
	# A creature already shown takes the new picture size at once.
	if _balance != null and _creature_view.shown_size > 0:
		_creature_view.show_creature(_creature_view.shown_size, _balance, _textures, _creature_radius())


# --- Revive row (m4 6.3, 6.4) -------------------------------------------------

func revive_button() -> WatchButton:
	return _revive_button


## The row's reserved place (drawn or not).
func ad_slot() -> Control:
	return _ad_slot


func _on_revive_offer_settled(drawn: bool) -> void:
	if drawn:
		Revive.note_offer(AdService.PLACEMENT_REVIVE)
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


## Shows the coin row and starts the count-up of "+N" from 0 to `earned` (the
## wiring Task calls this once per game, right after `show_result`). `total` is
## the balance after the game (and after any book coins); it is shown under the
## number once the count ends. The coins are already saved: this only draws.
## `animate` false (Reduce Motion, tests) shows the end state at once.
func show_coins(earned: int, total: int, animate: bool = true) -> void:
	_stop_coin_countup()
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
## "+N" coins for them. An empty list hides the row. These coins were added to the
## balance mid-game; the coin row counts only the game's own coins.
func show_book_unlocks(sizes: Array[int], book_coins: int) -> void:
	for child: Node in _book_pictures.get_children():
		_book_pictures.remove_child(child)
		child.queue_free()
	_book_row.visible = not sizes.is_empty()
	if sizes.is_empty():
		return
	for index: int in range(mini(sizes.size(), BOOK_ROW_MAX)):
		var picture: CreaturePreview = CreaturePreview.new()
		picture.custom_minimum_size = Vector2.ONE * (BOOK_PICTURE_RADIUS_PX * 2.0 + 8.0)
		_book_pictures.add_child(picture)
		picture.show_creature(sizes[index], _balance, _textures, BOOK_PICTURE_RADIUS_PX)
	var extra: int = sizes.size() - BOOK_ROW_MAX
	_book_more.visible = extra > 0
	_book_more.text = "+%d" % extra if extra > 0 else ""
	_book_coins.text = "+%s" % UiFormat.score(book_coins)


## The final score, even while the count-up is still running.
func score_text() -> String:
	return _score_label.final_text()


func best_text() -> String:
	return _best_label.text


func new_best_visible() -> bool:
	return _new_best_badge.visible


func creature_name_text() -> String:
	return _creature_name.text if _creature_box.visible else ""


func coin_row_visible() -> bool:
	return _coin_box.visible


## The "+N" text on screen now ("+38", or "+7" mid count-up).
func coin_text() -> String:
	return _coin_label.text


func total_text() -> String:
	return _total_label.text


func book_row_visible() -> bool:
	return _book_row.visible


func book_picture_count() -> int:
	return _book_pictures.get_child_count()


func book_more_text() -> String:
	return _book_more.text if _book_more.visible else ""


func book_coins_text() -> String:
	return _book_coins.text


func play_again_button() -> Button:
	return _play_again_button


func home_button() -> Button:
	return _home_button


func shop_button() -> Button:
	return _shop_button


## The three buttons top to bottom: Play again, Home, Shop.
func buttons() -> Array[Button]:
	return [_play_again_button, _home_button, _shop_button]
