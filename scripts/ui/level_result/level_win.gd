class_name LevelWinScreen
extends UiScreen
## Level clear, also Climb complete, Daily clear and Event clear (phase4-screens.md 3.1;
## SOU-245; the data of m3-design.md 7.5, 12.1 and m5 6.3): a modal over the frozen pool.
## `panel_cream` 952 wide (at most 1360 tall) with its bottom on S_bot and the `banner_gold`
## over its top edge (the burst is in the art). Inside, from the panel's top: the three
## star sockets (`star_socket` / `star_gold` 112, the condition glyphs at their lower
## right) with their captions, a divider, the coin row ("+N" counting up, a grey "+0" on
## a replay, the word "Daily" / "Cleared" before it), the total, the rows slot (Tier clear
## with the Trophy, Events open, the Ocean Book row, each in its own line), then Next
## level (gold, absent on Climb complete, a daily and an event: its slot stays empty),
## Try again, Levels and Home (cream).
##
## Motion (3.4): stars earned before are filled at once; new ones fill 0.3 s apart from
## 0.25 s, popping from 1.5 with the `coin` cue at 1.0 / 1.25 / 1.5 and 6 sparkles each,
## then the coins count up, each step sending 2 gold sparkles from the coin icon
## (phase4-effects.md 10.2, SOU-264; ResultKit.coin_sparkles). Under Reduce Motion (read
## on opening) the stars are filled at once with no sparkle and the coins show their end
## value. A tap on the panel skips (and frees the coin sparkles).
##
## The panel fits what it shows (`_fit_panel`; Board, SOU-245 render review): the stars
## and the divider only on a level win, the total and the rows' lines only when shown, Next
## only when it applies. The buttons keep their places on screen; the panel's top and the
## banner come down.
##
## It only draws and emits; the wiring Task (M3-10) calls `show_win` from the game's
## `level_won` and connects the signals. The coins, the stars and the open next level
## are already saved when this opens. Android Back goes to the map (7.7).

## Open the next level's start card.
signal next_level
## Replay the level for stars (same seed).
signal try_again
## Back to the level map.
signal levels
## Back to the main menu (the wiring Task, M3-10, connects it).
signal home
## A new star filled: its slot (0 Clear, 1 No power-ups, 2 Calm water) and the
## pitch of the `coin` cue. The wiring Task adds the 20 ms haptic (8.3).
signal star_filled(slot: int, pitch: float)
## One step of the coin count-up: its index, the number of steps, the cue pitch.
signal coin_stepped(index: int, steps: int, pitch: float)
## The coin count-up reached its end (or was skipped).
signal coin_countup_finished

const SOCKET_ART: Texture2D = preload("res://assets/ui/art/phase4/star_socket.png")
const STAR_GOLD_ART: Texture2D = preload("res://assets/ui/art/phase4/star_gold.png")
## The condition glyph of each slot (Clear has none).
const STAR_GLYPHS: Array[Texture2D] = [
	null,
	preload("res://assets/ui/art/phase4/star_glyph_no_powerups.png"),
	preload("res://assets/ui/art/phase4/star_glyph_calm.png"),
]
const COIN_ART: Texture2D = preload("res://assets/ui/icons/m2/coin.svg")
const COIN_SMALL_ART: Texture2D = preload("res://assets/ui/icons/m2/coin_small.svg")
const TIER_STAR_ART: Texture2D = preload("res://assets/ui/art/star.svg")
const PLAY_ART: Texture2D = preload("res://assets/ui/art/phase4/icon_play.png")
const RESTART_ART: Texture2D = preload("res://assets/ui/art/phase4/icon_restart.png")
const LEVELS_ART: Texture2D = preload("res://assets/ui/art/phase4/icon_levels.png")
const HOME_ART: Texture2D = preload("res://assets/ui/art/phase4/icon_home.png")
const STAR_CAPTIONS: PackedStringArray = ["Clear", "No power-ups", "Calm water"]
## Star slot bits, as `ProgressStore` saves them.
const STAR_BITS: Array[int] = [ProgressStore.STAR_CLEAR, ProgressStore.STAR_NO_POWER_UPS, ProgressStore.STAR_CALM_WATER]
const STAR_PITCHES: Array[float] = [1.0, 1.25, 1.5]
const STAR_SIZE: float = 112.0
const STAR_APART_S: float = 0.3
const STAR_FIRST_S: float = 0.25
## Pause between the last star and the coin count-up.
const COIN_AFTER_STARS_S: float = 0.2
const STAR_POP_FROM: float = 1.5
const STAR_POP_S: float = 0.22
const CAPTION_FONT: int = 36
const CAPTION_FONT_MIN: int = 28
const COIN_FONT: int = UiTokens.RESULT_COIN_FONT
const TITLE_CLEAR: String = "Level clear"
const TITLE_CLIMB: String = "Climb complete"
const TITLE_DAILY: String = "Daily clear"
## The word before the daily reward ("Daily +40").
const DAILY_WORD: String = "Daily"
## The Event Map win (m5 6.3): its banner, and the word before a replay's grey "+0".
const TITLE_EVENT: String = "Event clear"
const EVENT_REPLAY_WORD: String = "Cleared"
const DAILY_WORD_FONT: int = 70
## The "Events open" row of the clear that unlocks the Events tab (m5 6.3).
const EVENTS_OPEN_TEXT: String = "Events open"
const TIER_CLEAR_TEXT: String = "Tier clear"
const TROPHY_TEXT: String = "Trophy"
## "+0" on a replay: a dark grey that keeps 4.5:1 on the cream card.
const REPLAY_GREY: Color = Color("#6B6D80")
const COIN_CUE: String = "coin"
const COIN_PITCH_FROM: float = 1.0
const COIN_PITCH_TO: float = 1.5

# --- The boxes of 3.1 (x from cx, y from p) -----------------------------------------
## The sockets' centres are a column (242) apart: cx - 242, cx, cx + 242.
const STAR_COLUMN: float = 242.0
const STAR_Y: float = 104.0
const CAPTION_Y: float = 224.0
const CAPTION_HEIGHT: float = 40.0
## Captions never touch: each fits its column less this gap.
const CAPTION_GAP: float = 16.0
## The glyph (44) centred at the socket's (90, 90) of 112 (the art handoff's mock).
const GLYPH_SIDE: float = 44.0
const GLYPH_CENTRE: Vector2 = Vector2(90.0, 90.0)
const DIVIDER_Y: float = 280.0
const COIN_ROW_Y: float = 296.0
const COIN_ROW_HEIGHT: float = 96.0
const COIN_ICON: float = 72.0
const COIN_GAP: int = 16
const TOTAL_Y: float = 396.0
const TOTAL_HEIGHT: float = 40.0
const TOTAL_ICON: float = 36.0
const TOTAL_FONT: int = 38
const ROW_FONT: int = 34
const ROW_ICON: float = 40.0
const TROPHY_SIDE: float = 64.0
const ROW_GAP: int = 12
const TIER_Y: float = 452.0
const EVENTS_Y: float = 508.0
const LINE_HEIGHT: float = 40.0
const BOOK_Y: float = 564.0
const BOOK_HEIGHT: float = 64.0
const NEXT_Y: float = 672.0
const TRY_AGAIN_Y: float = 872.0
const LEVELS_Y: float = 1024.0
const HOME_Y: float = 1176.0
const PRIMARY_HEIGHT: float = 184.0
const SECONDARY_HEIGHT: float = 136.0
## The fitted panel (ResultKit.CONTENT_TO_BUTTONS). The first row starts at STAR_Y; on a
## level win the stars and the divider take it and the coin row starts at COIN_ROW_Y. The
## total is 4 under the coins, each line of the rows slot 16 under what is above it. The
## button column: Next to the bottom 688, Try again to the bottom 488.
const TOTAL_GAP: float = TOTAL_Y - COIN_ROW_Y - COIN_ROW_HEIGHT
const LINE_GAP: float = EVENTS_Y - TIER_Y - LINE_HEIGHT
const COLUMN_WITH_NEXT: float = UiTokens.LEVEL_CLEAR_PANEL_HEIGHT - NEXT_Y
const COLUMN_FROM_TRY_AGAIN: float = UiTokens.LEVEL_CLEAR_PANEL_HEIGHT - TRY_AGAIN_Y

## Read from the system on every opening unless `follow_system_motion` is false (tests).
var reduce_motion: bool = false
var follow_system_motion: bool = true

var _panel: Control
var _content: Control
var _banner: TitleBanner
var _stars_row: Control
var _divider: ColorRect
var _coin_box: HBoxContainer
var _coin_icon: TextureRect
var _coin_label: Label
var _daily_label: Label
var _total_row: HBoxContainer
var _total_label: Label
var _tier_line: HBoxContainer
var _tier_row: HBoxContainer
var _tier_coins: Label
var _trophy_row: HBoxContainer
var _trophy_picture: TextureRect
var _trophy_caption: Label
var _events_row: HBoxContainer
var _book_row: BookRowView
var _next_button: HomeArtButton
var _try_again_button: HomeArtButton
var _levels_button: HomeArtButton
var _home_button: HomeArtButton
var _dim: Control

var _balance: Balance
var _textures: CreatureTextures
var _star_icons: Array[TextureRect] = []
var _star_captions: Array[Label] = []
var _star_shown: Array[bool] = [false, false, false]
var _sequence: Tween = null
var _coin_tween: Tween = null
var _bounce_tween: Tween = null
var _pending_stars: Array[int] = []
var _coin_target: int = 0
var _total_target: int = 0
var _steps_done: int = 0
var _steps_total: int = 0
var _is_climb_complete: bool = false
## The coin count-up is waiting for the stars to finish.
var _coin_pending: bool = false
## The shown win is a daily (12.1); its "Daily" word in the coin row.
var _is_daily: bool = false
## The shown win is an Event Map (m5 6.3); it shares the daily look.
var _is_event: bool = false


func _ready() -> void:
	_balance = Balance.load_default()
	_textures = CreatureTextures.new()
	_dim = $Dim
	_panel = %Panel
	_content = $Safe/Layout/Panel/Content
	_banner = %Banner as TitleBanner
	_build()
	_next_button.pressed.connect(func() -> void: next_level.emit())
	_try_again_button.pressed.connect(func() -> void: try_again.emit())
	_levels_button.pressed.connect(func() -> void: levels.emit())
	_home_button.pressed.connect(func() -> void: home.emit())
	# A tap on the panel (not on a button) skips the animation (as Game Over 9.1).
	_dim.gui_input.connect(_on_panel_input)
	(get_node("Safe/Layout/Panel/Card") as Control).gui_input.connect(_on_panel_input)
	visibility_changed.connect(_on_visibility_changed)
	_coin_box.visible = false
	_tier_row.visible = false
	_trophy_row.visible = false
	_events_row.visible = false
	_book_row.visible = false
	_fit_panel()


# --- Build (3.1) ---------------------------------------------------------------------

func _build() -> void:
	_build_star_slots()
	_divider = ResultKit.make_divider("Divider")
	_add(_divider)
	ResultKit.place(_divider, ResultKit.row(DIVIDER_Y, UiTokens.RESULT_DIVIDER.y, UiTokens.RESULT_DIVIDER.x))
	# Coin row (item 3): [word] coin + "+N".
	_coin_box = ResultKit.make_group("CoinBox", COIN_GAP)
	_daily_label = ResultKit.make_label("DailyWord", DAILY_WORD, DAILY_WORD_FONT)
	_daily_label.visible = false
	_coin_box.add_child(_daily_label)
	_coin_icon = ResultKit.make_icon("CoinIcon", COIN_ART, COIN_ICON)
	_coin_box.add_child(_coin_icon)
	_coin_label = ResultKit.make_label("CoinLabel", "+0", COIN_FONT, UiTokens.GOLD_DARK)
	_coin_box.add_child(_coin_label)
	_add(_coin_box)
	_own(_coin_icon)
	_own(_coin_label)
	ResultKit.refresh_group(_coin_box, ResultKit.row(COIN_ROW_Y, COIN_ROW_HEIGHT))
	# Total line (item 4).
	_total_row = ResultKit.make_group("TotalRow", ROW_GAP)
	_total_row.add_child(ResultKit.make_icon("TotalIcon", COIN_SMALL_ART, TOTAL_ICON))
	_total_label = ResultKit.make_label("TotalLabel", "0", TOTAL_FONT)
	_total_row.add_child(_total_label)
	_add(_total_row)
	_own(_total_label)
	ResultKit.refresh_group(_total_row, ResultKit.row(TOTAL_Y, TOTAL_HEIGHT))
	# Rows slot (item 5): (a) Tier clear + Trophy, (b) Events open, (c) the Book row.
	_tier_line = ResultKit.make_group("TierLine", ROW_GAP * 2)
	_tier_row = ResultKit.make_group("TierRow", ROW_GAP)
	_tier_row.add_child(ResultKit.make_icon("TierIcon", TIER_STAR_ART, ROW_ICON))
	_tier_row.add_child(ResultKit.make_label("TierCaption", TIER_CLEAR_TEXT, ROW_FONT))
	_tier_coins = ResultKit.make_label("TierCoins", "+0", ROW_FONT, UiTokens.GOLD_DARK)
	_tier_row.add_child(_tier_coins)
	_tier_line.add_child(_tier_row)
	_trophy_row = ResultKit.make_group("TrophyRow", ROW_GAP)
	_trophy_picture = ResultKit.make_icon("TrophyPicture", null, TROPHY_SIDE)
	_trophy_row.add_child(_trophy_picture)
	_trophy_caption = ResultKit.make_label("TrophyCaption", "", ROW_FONT)
	_trophy_row.add_child(_trophy_caption)
	_tier_line.add_child(_trophy_row)
	_add(_tier_line)
	for node: Node in [_tier_row, _tier_coins, _trophy_row, _trophy_picture, _trophy_caption]:
		_own(node)
	ResultKit.refresh_group(_tier_line, ResultKit.row(TIER_Y, LINE_HEIGHT))
	_events_row = ResultKit.make_group("EventsOpenRow", ROW_GAP)
	_events_row.add_child(ResultKit.make_icon("EventsOpenIcon", LEVELS_ART, ROW_ICON))
	_events_row.add_child(ResultKit.make_label("EventsOpenCaption", EVENTS_OPEN_TEXT, ROW_FONT))
	_add(_events_row)
	ResultKit.refresh_group(_events_row, ResultKit.row(EVENTS_Y, LINE_HEIGHT))
	_book_row = BookRowView.new()
	_book_row.name = "BookRow"
	_add(_book_row)
	ResultKit.refresh_group(_book_row, ResultKit.row(BOOK_Y, BOOK_HEIGHT))
	# Buttons (items 6 to 9).
	_next_button = ResultKit.make_primary("NextButton", "Next level", PLAY_ART)
	_add(_next_button)
	ResultKit.place(_next_button, ResultKit.row(NEXT_Y, PRIMARY_HEIGHT))
	_try_again_button = ResultKit.make_secondary("TryAgainButton", "Try again", RESTART_ART)
	_add(_try_again_button)
	ResultKit.place(_try_again_button, ResultKit.row(TRY_AGAIN_Y, SECONDARY_HEIGHT))
	_levels_button = ResultKit.make_secondary("LevelsButton", "Levels", LEVELS_ART)
	_add(_levels_button)
	ResultKit.place(_levels_button, ResultKit.row(LEVELS_Y, SECONDARY_HEIGHT))
	_home_button = ResultKit.make_secondary("HomeButton", "Home", HOME_ART)
	_add(_home_button)
	ResultKit.place(_home_button, ResultKit.row(HOME_Y, SECONDARY_HEIGHT))


func _build_star_slots() -> void:
	_stars_row = Control.new()
	_stars_row.name = "StarsRow"
	_stars_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(_stars_row)
	ResultKit.place(_stars_row, ResultKit.row(STAR_Y, CAPTION_Y + CAPTION_HEIGHT - STAR_Y, STAR_COLUMN * 3.0))
	for slot: int in range(3):
		var column_left: float = STAR_COLUMN * float(slot)
		var icon: TextureRect = ResultKit.make_icon("Star%d" % slot, SOCKET_ART, STAR_SIZE)
		_stars_row.add_child(icon)
		ResultKit.place(icon, Rect2(column_left + (STAR_COLUMN - STAR_SIZE) * 0.5, 0.0, STAR_SIZE, STAR_SIZE))
		icon.pivot_offset = Vector2.ONE * STAR_SIZE * 0.5
		if STAR_GLYPHS[slot] != null:
			var glyph: TextureRect = ResultKit.make_icon("Glyph", STAR_GLYPHS[slot], GLYPH_SIDE)
			icon.add_child(glyph)
			ResultKit.place(glyph, Rect2(GLYPH_CENTRE - Vector2.ONE * GLYPH_SIDE * 0.5, Vector2.ONE * GLYPH_SIDE))
		var caption: Label = ResultKit.make_label("Caption%d" % slot, STAR_CAPTIONS[slot], CAPTION_FONT)
		_stars_row.add_child(caption)
		var fitted: int = ResultKit.fit_font(caption, caption.text, CAPTION_FONT, CAPTION_FONT_MIN, STAR_COLUMN - CAPTION_GAP)
		caption.add_theme_font_size_override("font_size", fitted)
		# Placed again after the font size changed.
		ResultKit.place_label(caption, Rect2(column_left, CAPTION_Y - STAR_Y, STAR_COLUMN, CAPTION_HEIGHT))
		_star_icons.append(icon)
		_star_captions.append(caption)


## The panel fits what it shows (ResultKit.CONTENT_TO_BUTTONS): rows that are not shown
## are taken out (no empty space for the stars on a daily or event win, none for an absent
## total, Tier, Events or Book line), and the content ends 32 above the first button
## (Next, or Try again when Next is absent). The buttons keep their places on screen; the
## panel's top and the banner come down.
func _fit_panel() -> void:
	var y: float = COIN_ROW_Y if _stars_row.visible else STAR_Y
	ResultKit.refresh_group(_coin_box, ResultKit.row(y, COIN_ROW_HEIGHT))
	y += COIN_ROW_HEIGHT
	if _total_row.visible:
		y += TOTAL_GAP
		ResultKit.refresh_group(_total_row, ResultKit.row(y, TOTAL_HEIGHT))
		y += TOTAL_HEIGHT
	var lines: Array = [
		[_tier_line, _tier_row.visible or _trophy_row.visible, LINE_HEIGHT],
		[_events_row, _events_row.visible, LINE_HEIGHT],
		[_book_row, _book_row.visible, BOOK_HEIGHT],
	]
	for line: Array in lines:
		if not bool(line[1]):
			continue
		y += LINE_GAP
		ResultKit.refresh_group(line[0] as Container, ResultKit.row(y, float(line[2])))
		y += float(line[2])
	y += ResultKit.CONTENT_TO_BUTTONS
	var height: float = 0.0
	if _next_button.visible:
		ResultKit.place(_next_button, ResultKit.row(y, PRIMARY_HEIGHT))
		height = y + COLUMN_WITH_NEXT
		y += TRY_AGAIN_Y - NEXT_Y
	else:
		height = y + COLUMN_FROM_TRY_AGAIN
	ResultKit.place(_try_again_button, ResultKit.row(y, SECONDARY_HEIGHT))
	ResultKit.place(_levels_button, ResultKit.row(y + LEVELS_Y - TRY_AGAIN_Y, SECONDARY_HEIGHT))
	ResultKit.place(_home_button, ResultKit.row(y + HOME_Y - TRY_AGAIN_Y, SECONDARY_HEIGHT))
	ResultKit.set_panel_height(_panel, height)


## The panel's height now (fitted; 1360 at most).
func panel_height() -> float:
	return -_panel.offset_top


func _add(node: Control) -> void:
	_content.add_child(node)
	_own(node)


func _own(node: Node) -> void:
	node.owner = self
	node.unique_name_in_owner = true


# --- Show ------------------------------------------------------------------------------

## Fills the overlay for the win of `level_id` and opens it. `stars` and
## `new_stars` are the `level_won` masks; `coins` is its coin total (the clear,
## the new stars and the tier bonus); `tier_coins` is the tier bonus inside it
## (0 unless this clear completed its tier); `saved_stars` is the level's saved
## mask after the win (`-1`: only `stars`, so a star earned on an older attempt
## shows only if it is passed here); `total` is the balance after the win (-1
## hides the line). `animate` false (Reduce Motion, tests) shows the end state.
func show_win(level_id: String, stars: int, new_stars: int, coins: int, tier_coins: int = 0, saved_stars: int = -1, total: int = -1, animate: bool = true) -> void:
	_stop_animation()
	_read_motion()
	_set_daily_look(false)
	var levels_book: LevelBook = LevelBook.load_default(_balance)
	_is_climb_complete = levels_book.level_index(level_id) >= levels_book.level_count()
	_banner.title = TITLE_CLIMB if _is_climb_complete else TITLE_CLEAR
	_next_button.visible = not _is_climb_complete
	# Reduce Motion: the stars are filled at once with no sparkle and the coins are cut to
	# their end (3.4).
	var stars_move: bool = animate and is_inside_tree() and not reduce_motion
	var animating: bool = _coins_move(animate)
	var earned: int = (maxi(saved_stars, 0) | stars) & ProgressStore.STARS_MASK_MAX
	var fresh: int = new_stars & earned
	_pending_stars = []
	for slot: int in range(3):
		var bit: int = STAR_BITS[slot]
		var is_new: bool = (fresh & bit) != 0
		_set_star(slot, (earned & bit) != 0 and not (is_new and stars_move))
		if is_new and stars_move:
			_pending_stars.append(slot)
	# The coin row counts the clear and the new stars; the tier bonus has its line.
	var tier: int = clampi(tier_coins, 0, maxi(coins, 0))
	_tier_row.visible = tier > 0
	_tier_coins.text = "+%s" % UiFormat.score(tier)
	_show_trophy(level_id, tier > 0)
	# The first clear of the unlock level opens the Events tab (m5 6.3); a replay does not.
	_events_row.visible = (fresh & ProgressStore.STAR_CLEAR) != 0 and level_id == _balance.get_string("event_unlock_level")
	_total_target = total
	_total_row.visible = total >= 0
	_start_coins(maxi(coins - tier, 0), animating)
	_book_row.show_unlocks([] as Array[int], 0, _balance, _textures)
	_fit_panel()
	_open_fresh()
	if animating and (not _pending_stars.is_empty() or _coin_pending):
		_run_sequence()
	else:
		_pending_stars = []
		for slot: int in range(3):
			_set_star(slot, (earned & STAR_BITS[slot]) != 0)
		_finish_coin_countup()


## Fills the overlay for a daily win (12.1) and opens it: "Daily clear", the
## reward row "Daily +N" (`coins` is the daily reward this clear paid, 0 on a
## replay of the day: "+0" in grey, no count-up, no cue), the balance `total`
## (-1 hides it), and Try again, Levels, Home (no Next level, no stars).
func show_daily_win(_level_id: String, coins: int, total: int = -1, animate: bool = true) -> void:
	_stop_animation()
	_read_motion()
	_set_daily_look(true)
	_is_climb_complete = false
	_banner.title = TITLE_DAILY
	_next_button.visible = false
	var animating: bool = _coins_move(animate)
	_pending_stars = []
	for slot: int in range(3):
		_set_star(slot, false)
	_tier_row.visible = false
	_trophy_row.visible = false
	_total_target = total
	_total_row.visible = total >= 0
	_start_coins(maxi(coins, 0), animating)
	_book_row.show_unlocks([] as Array[int], 0, _balance, _textures)
	_fit_panel()
	_open_fresh()
	if animating and _coin_pending:
		_run_sequence()
	else:
		_finish_coin_countup()


## Fills the overlay for an Event Map win (m5 6.3, AC-43) and opens it: the banner
## "Event clear", no star slots, the coin row (`coins` is the first-clear reward this
## clear paid, counting up as M2; 0 on a replay: a grey "+0" and the word "Cleared"
## before it), the balance `total` (-1 hides it), and Try again, Levels, Home. Next is
## absent (SOU-189).
func show_event_win(_map_id: String, coins: int, total: int = -1, animate: bool = true) -> void:
	_stop_animation()
	_read_motion()
	_set_daily_look(true)
	_is_event = true
	_daily_label.text = EVENT_REPLAY_WORD
	_daily_label.visible = coins <= 0
	_is_climb_complete = false
	_banner.title = TITLE_EVENT
	_next_button.visible = false
	var animating: bool = _coins_move(animate)
	_pending_stars = []
	for slot: int in range(3):
		_set_star(slot, false)
	_tier_row.visible = false
	_trophy_row.visible = false
	_total_target = total
	_total_row.visible = total >= 0
	_start_coins(maxi(coins, 0), animating)
	_book_row.show_unlocks([] as Array[int], 0, _balance, _textures)
	_fit_panel()
	_open_fresh()
	if animating and _coin_pending:
		_run_sequence()
	else:
		_finish_coin_countup()


func _read_motion() -> void:
	if follow_system_motion:
		reduce_motion = CurrentView.system_reduce_motion()


## Whether the coins count up: the caller's `animate`, and never under Reduce Motion (3.4:
## the count-up is a cut to the end value).
func _coins_move(animate: bool) -> bool:
	return animate and is_inside_tree() and not reduce_motion


func _open_fresh() -> void:
	UiMotion.free_sparkles(self)
	open()


func close() -> void:
	_stop_animation()
	UiMotion.free_sparkles(self)
	super.close()


## Hidden (closed, or covered by the Shop): no sparkle stays alive.
func _on_visibility_changed() -> void:
	if not visible:
		UiMotion.free_sparkles(self)


## The Trophy (m4-design.md 2.5), shown with the tier line of the clear that just
## finished a tier: the trophy's small picture and the word "Trophy". The tier is the
## first number of `level_id` ("3-5"). It plays no cue of its own: the win's existing
## `level_clear` and `book_unlock` cover it.
func _show_trophy(level_id: String, tier_completed: bool) -> void:
	_trophy_row.visible = false
	if not tier_completed:
		return
	var trophy: Dictionary = Aquarium.trophy_for_tier(int(level_id.get_slice("-", 0)))
	if trophy.is_empty():
		return
	var texture: Texture2D = load(String(trophy.get("art", ""))) as Texture2D if ResourceLoader.exists(String(trophy.get("art", ""))) else null
	if texture == null:
		return
	_trophy_picture.texture = DecorArt.cropped(texture)
	_trophy_caption.text = TROPHY_TEXT
	_trophy_row.visible = true


## The daily and event wins have no star slots (and no divider under them) and a word
## before their reward; a level win has the stars and no word. The Event win
## (`show_event_win`) uses the same look, then sets its own word.
func _set_daily_look(daily: bool) -> void:
	_is_daily = daily
	_is_event = false
	_events_row.visible = false
	_stars_row.visible = not daily
	_divider.visible = not daily
	_daily_label.text = DAILY_WORD
	_daily_label.visible = daily


## The entries this attempt unlocked and the coins paid at the unlock.
func show_book_unlocks(sizes: Array[int], book_coins: int) -> void:
	# The unlocked creatures are drawn in the equipped set (m6 7.2).
	_textures = SkinTextures.equipped()
	_book_row.show_unlocks(sizes, book_coins, _balance, _textures)
	_fit_panel()


func _set_star(slot: int, filled: bool) -> void:
	_star_shown[slot] = filled
	_star_icons[slot].texture = STAR_GOLD_ART if filled else SOCKET_ART
	_star_icons[slot].scale = Vector2.ONE


# --- Stars, then coins -------------------------------------------------------------

## The new stars fill one after another, 0.3 s apart, then the coins count up.
func _run_sequence() -> void:
	_sequence = create_tween()
	_sequence.tween_interval(STAR_FIRST_S)
	for index: int in range(_pending_stars.size()):
		if index > 0:
			_sequence.tween_interval(STAR_APART_S)
		_sequence.tween_callback(_fill_next_star)
	if not _pending_stars.is_empty():
		_sequence.tween_interval(COIN_AFTER_STARS_S)
	_sequence.tween_callback(_begin_coin_countup)


func _fill_next_star() -> void:
	if _pending_stars.is_empty():
		return
	var slot: int = _pending_stars.pop_front()
	_set_star(slot, true)
	var icon: TextureRect = _star_icons[slot]
	icon.pivot_offset = icon.size * 0.5
	icon.scale = Vector2.ONE * STAR_POP_FROM
	var pop: Tween = icon.create_tween()
	pop.tween_property(icon, "scale", Vector2.ONE, STAR_POP_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_star_sparkles(slot)
	_play_coin_cue(STAR_PITCHES[slot])
	star_filled.emit(slot, STAR_PITCHES[slot])


## 3.4: 6 sparkles leave the landed star's centre over 90 px in 0.4 s; never more than
## 16 sparkles alive at once.
func _star_sparkles(slot: int) -> void:
	if reduce_motion:
		return
	if UiMotion.live_sparkles(self) + UiTokens.STAR_SPARKLES > UiTokens.SPARKLE_MAX_LIVE:
		return
	var icon: TextureRect = _star_icons[slot]
	var centre: Vector2 = _stars_row.position + icon.position + Vector2.ONE * STAR_SIZE * 0.5
	UiMotion.sparkle_burst(_panel, centre, UiTokens.STAR_SPARKLES, UiTokens.STAR_SPARKLE_REACH,
			UiTokens.STAR_SPARKLE_S, ResultKit.SPARKLE_ART, UiTokens.SPARKLE_BOX)


## True while the stars fill or the coins count up.
func is_animating() -> bool:
	return (_sequence != null and _sequence.is_valid()) or is_coin_counting()


## Jumps to the end state (the tap on the panel). Nothing is saved or paid here.
func skip() -> void:
	if _sequence != null and _sequence.is_valid():
		_sequence.kill()
	_sequence = null
	while not _pending_stars.is_empty():
		_set_star(_pending_stars.pop_front(), true)
	if is_coin_counting() or _coin_pending:
		_finish_coin_countup()
	# A skipped count leaves no coin sparkle behind (B25).
	ResultKit.free_sprays(self, ResultKit.COIN_SPARKLE_TAG)


func _stop_animation() -> void:
	if _sequence != null and _sequence.is_valid():
		_sequence.kill()
	_sequence = null
	_stop_coin_tweens()
	_coin_pending = false


## The coin row: "+N" (grey "+0" on a replay). With `animating` the count-up
## waits for the stars (`_begin_coin_countup`).
func _start_coins(earned: int, animating: bool) -> void:
	_coin_target = maxi(earned, 0)
	_coin_box.visible = true
	_coin_icon.pivot_offset = _coin_icon.size * 0.5
	_coin_icon.scale = Vector2.ONE
	_coin_label.add_theme_color_override("font_color", REPLAY_GREY if _coin_target <= 0 else UiTokens.GOLD_DARK)
	_steps_done = 0
	_steps_total = mini(_coin_target, _balance.get_int("coin_countup_steps"))
	if animating and _coin_target > 0:
		_coin_pending = true
		_set_coin_value(0)
		_total_label.text = UiFormat.score(maxi(_total_target - _coin_target, 0))
	else:
		_coin_pending = false
		_set_coin_value(_coin_target)
		_total_label.text = UiFormat.score(maxi(_total_target, 0))


func _begin_coin_countup() -> void:
	_sequence = null
	if not _coin_pending:
		return
	_coin_pending = false
	var seconds: float = GameOverScreen.countup_seconds(_coin_target, _balance)
	_coin_tween = create_tween()
	_coin_tween.tween_method(_on_coin_progress, 0.0, 1.0, seconds)
	_coin_tween.tween_callback(_finish_coin_countup)


func is_coin_counting() -> bool:
	return _coin_tween != null and _coin_tween.is_valid()


func _on_coin_progress(progress: float) -> void:
	_set_coin_value(roundi(float(_coin_target) * progress))
	var due: int = mini(int(floor(progress * float(_steps_total))), _steps_total)
	while _steps_done < due:
		var pitch: float = COIN_PITCH_FROM
		if _steps_total > 1:
			pitch = lerpf(COIN_PITCH_FROM, COIN_PITCH_TO, float(_steps_done) / float(_steps_total - 1))
		_bounce_coin()
		# Phase 4 10.2 (SOU-264): 2 gold sparkles leave the coin icon per step.
		# The daily row has "Daily" left of the coin: one star straight up (Board 2026-12-24).
		var step_s: float = GameOverScreen.countup_seconds(_coin_target, _balance) / float(maxi(_steps_total, 1))
		ResultKit.coin_sparkles(self, _coin_icon, _steps_done, reduce_motion, step_s, _daily_label.visible)
		_play_coin_cue(pitch)
		coin_stepped.emit(_steps_done, _steps_total, pitch)
		_steps_done += 1


func _bounce_coin() -> void:
	if _bounce_tween != null and _bounce_tween.is_valid():
		_bounce_tween.kill()
	_coin_icon.pivot_offset = _coin_icon.size * 0.5
	_bounce_tween = create_tween()
	_bounce_tween.tween_property(_coin_icon, "scale", Vector2.ONE * UiTokens.COIN_ICON_BOUNCE, UiTokens.COIN_ICON_BOUNCE_S * 0.5)
	_bounce_tween.tween_property(_coin_icon, "scale", Vector2.ONE, UiTokens.COIN_ICON_BOUNCE_S * 0.5)


func _finish_coin_countup() -> void:
	_coin_pending = false
	_stop_coin_tweens()
	_set_coin_value(_coin_target)
	_total_label.text = UiFormat.score(maxi(_total_target, 0))
	_coin_icon.scale = Vector2.ONE
	coin_countup_finished.emit()


func _stop_coin_tweens() -> void:
	if _coin_tween != null and _coin_tween.is_valid():
		_coin_tween.kill()
	_coin_tween = null
	if _bounce_tween != null and _bounce_tween.is_valid():
		_bounce_tween.kill()
	_bounce_tween = null


func _set_coin_value(value: int) -> void:
	_coin_label.text = "+%s" % UiFormat.score(value)


func _play_coin_cue(pitch: float) -> void:
	var audio: AudioDirector = get_node_or_null("/root/Audio") as AudioDirector
	if audio != null and AudioDirector.CUES.has(COIN_CUE):
		audio.play_cue(COIN_CUE, pitch)


func _on_panel_input(event: InputEvent) -> void:
	var pressed: bool = false
	if event is InputEventMouseButton:
		pressed = (event as InputEventMouseButton).pressed
	elif event is InputEventScreenTouch:
		pressed = (event as InputEventScreenTouch).pressed
	if pressed:
		skip()


## Android Back: to the map (7.7); starts nothing.
func handle_back() -> bool:
	if not visible:
		return false
	levels.emit()
	return true


# --- Read-outs ---------------------------------------------------------------------

## The banner's words ("Level clear", "Climb complete", "Daily clear", "Event clear").
func ribbon_text() -> String:
	return _banner.title_label().text


func banner() -> TitleBanner:
	return _banner


func panel() -> Control:
	return _panel


func climb_complete() -> bool:
	return _is_climb_complete


## True while the shown win is a daily (12.1).
func is_daily() -> bool:
	return _is_daily and not _is_event


## True while the shown win is an Event Map (m5 6.3).
func is_event() -> bool:
	return _is_event


## The Event win's "Cleared" word (a replay), "" when it does not show.
func event_word() -> String:
	return _daily_label.text if _is_event and _daily_label.visible else ""


## True when the daily reward row ("Daily +N") shows.
func daily_row_visible() -> bool:
	return is_daily() and _coin_box.visible and _daily_label.visible


## The daily reward row as read: "Daily +40" ("" on a level win).
func daily_text() -> String:
	return "%s %s" % [_daily_label.text, _coin_label.text] if daily_row_visible() else ""


func stars_row_visible() -> bool:
	return _stars_row.visible


## Which star slots are filled now: bit 1 Clear, 2 No power-ups, 4 Calm water.
func stars_shown() -> int:
	var mask: int = 0
	for slot: int in range(3):
		if _star_shown[slot]:
			mask |= STAR_BITS[slot]
	return mask


func star_icon(slot: int) -> TextureRect:
	return _star_icons[slot]


func star_caption(slot: int) -> Label:
	return _star_captions[slot]


func coin_row_visible() -> bool:
	return _coin_box.visible


func coin_text() -> String:
	return _coin_label.text


## True when the "+N" is the grey replay "+0".
func coin_is_grey() -> bool:
	return _coin_label.get_theme_color("font_color") == REPLAY_GREY


func total_text() -> String:
	return _total_label.text if _total_row.visible else ""


func tier_row_visible() -> bool:
	return _tier_row.visible


func tier_text() -> String:
	return _tier_coins.text


## True when the Trophy shows (a tier was just completed, m4-design.md 2.5).
func trophy_row_visible() -> bool:
	return _trophy_row.visible


func trophy_text() -> String:
	return _trophy_caption.text if _trophy_row.visible else ""


func trophy_picture() -> TextureRect:
	return _trophy_picture


## True when the "Events open" line shows (the clear that unlocks the Events tab).
func events_open_visible() -> bool:
	return _events_row.visible


func events_open_text() -> String:
	return EVENTS_OPEN_TEXT if _events_row.visible else ""


func book_row() -> BookRowView:
	return _book_row


func next_button() -> Button:
	return _next_button


func try_again_button() -> Button:
	return _try_again_button


func levels_button() -> Button:
	return _levels_button


func home_button() -> Button:
	return _home_button


## The visible buttons top to bottom: Next level (not on Climb complete, a daily or an
## event), Try again, Levels, Home.
func buttons() -> Array[Button]:
	var list: Array[Button] = []
	if _next_button.visible:
		list.append(_next_button)
	list.append(_try_again_button)
	list.append(_levels_button)
	list.append(_home_button)
	return list
