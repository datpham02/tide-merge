class_name LevelWinScreen
extends UiScreen
## The level win overlay (m3-design.md 7.5), shown after the 1.0 s win
## celebration: the ribbon "Level clear" ("Climb complete" on 6-5), the three
## star slots (stars earned before are filled at once, new ones fill 0.3 s apart
## with the `coin` cue at pitch 1.0, 1.25, 1.5), the coin row with the M2
## count-up ("+0" in grey on a replay), a tier row only when a tier was just
## completed, an Ocean Book row when entries unlocked, and three buttons in one
## column: Next level (primary, absent on 6-5), Try again, Levels.
##
## It only draws and emits; the wiring Task (M3-10) calls `show_win` from the
## game's `level_won` and connects the signals. The coins, the stars and the
## open next level are already saved when this opens. Android Back goes to the
## map (7.7): `handle_back()` emits `levels`.
##
## A daily win (m3-design.md 12.1, `show_daily_win`) shows the ribbon "Daily
## clear", no star slots, the daily reward row "Daily +40" counting up with the
## `coin` cue ("+0" in grey and silent on a replay of the day), and no Next
## level.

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

const RIBBON_CLEAR: Texture2D = preload("res://assets/ui/art/levels/ribbon_level_clear.svg")
const RIBBON_CLIMB: Texture2D = preload("res://assets/ui/art/levels/ribbon_climb_complete.svg")
const STAR_FILLED: Array[Texture2D] = [
	preload("res://assets/ui/art/levels/star_clear_filled_96.svg"),
	preload("res://assets/ui/art/levels/star_no_powerups_filled_96.svg"),
	preload("res://assets/ui/art/levels/star_calm_water_filled_96.svg"),
]
const STAR_EMPTY: Array[Texture2D] = [
	preload("res://assets/ui/art/levels/star_clear_empty_96.svg"),
	preload("res://assets/ui/art/levels/star_no_powerups_empty_96.svg"),
	preload("res://assets/ui/art/levels/star_calm_water_empty_96.svg"),
]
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
const CAPTION_FONT: int = 34
const COIN_FONT: int = 104
## The ribbon text's room (the art's text area is x 140..580) and its font range.
const RIBBON_TEXT_ROOM: float = 440.0
const RIBBON_FONT_MAX: int = 72
const RIBBON_FONT_MIN: int = 44
const TITLE_CLEAR: String = "Level clear"
const TITLE_CLIMB: String = "Climb complete"
const TITLE_DAILY: String = "Daily clear"
## The word before the daily reward ("Daily +40").
const DAILY_WORD: String = "Daily"
## The Event Map win (m5 6.3): its ribbon, and the word before a replay's grey "+0".
const TITLE_EVENT: String = "Event clear"
const EVENT_REPLAY_WORD: String = "Cleared"
const DAILY_WORD_FONT: int = 72
## The "Events open" row of the clear that unlocks the Events tab (m5 6.3).
const EVENTS_OPEN_TEXT: String = "Events open"
const EVENTS_OPEN_ICON: Texture2D = preload("res://assets/ui/art/star.svg")
## "+0" on a replay: a dark grey that keeps 4.5:1 on the cream card.
const REPLAY_GREY: Color = Color("#6B6D80")
const COIN_CUE: String = "coin"
const COIN_PITCH_FROM: float = 1.0
const COIN_PITCH_TO: float = 1.5

@onready var _ribbon_art: TextureRect = %RibbonArt
@onready var _ribbon_label: Label = %RibbonLabel
@onready var _stars_row: HBoxContainer = %StarsRow
@onready var _coin_box: Control = %CoinBox
@onready var _coin_icon: TextureRect = %CoinIcon
@onready var _coin_label: Label = %CoinLabel
@onready var _total_row: Control = %TotalRow
@onready var _total_label: Label = %TotalLabel
@onready var _tier_row: Control = %TierRow
@onready var _tier_coins: Label = %TierCoins
@onready var _trophy_row: Control = %TrophyRow
@onready var _trophy_picture: TextureRect = %TrophyPicture
@onready var _trophy_caption: Label = %TrophyCaption
@onready var _book_row: BookRowView = %BookRow
@onready var _next_button: Button = %NextButton
@onready var _try_again_button: Button = %TryAgainButton
@onready var _levels_button: Button = %LevelsButton
@onready var _home_button: Button = %HomeButton
@onready var _dim: Control = $Dim
@onready var _divider: Control = get_node("Safe/Layout/Panel/Card/Margin/Body/Divider") as Control

var _balance: Balance
var _textures: CreatureTextures
var _star_icons: Array[TextureRect] = []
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
var _daily_label: Label = null
## The shown win is an Event Map (m5 6.3); it shares the daily look.
var _is_event: bool = false
var _events_row: HBoxContainer = null


func _ready() -> void:
	_balance = Balance.load_default()
	_textures = CreatureTextures.new()
	_build_star_slots()
	_build_daily_word()
	_build_events_row()
	_next_button.pressed.connect(func() -> void: next_level.emit())
	_try_again_button.pressed.connect(func() -> void: try_again.emit())
	_levels_button.pressed.connect(func() -> void: levels.emit())
	_home_button.pressed.connect(func() -> void: home.emit())
	# A tap on the panel (not on a button) skips the animation (as Game Over 9.1).
	_dim.gui_input.connect(_on_panel_input)
	(get_node("Safe/Layout/Panel/Card") as Control).gui_input.connect(_on_panel_input)
	_coin_box.visible = false
	_tier_row.visible = false
	_trophy_row.visible = false
	_book_row.visible = false


func _build_star_slots() -> void:
	for slot: int in range(3):
		var column: VBoxContainer = VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_theme_constant_override("separation", 0)
		column.custom_minimum_size = Vector2(STAR_SIZE + 130.0, 0.0)
		var icon: TextureRect = TextureRect.new()
		icon.custom_minimum_size = Vector2.ONE * STAR_SIZE
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture = STAR_EMPTY[slot]
		column.add_child(icon)
		var caption: Label = Label.new()
		caption.theme_type_variation = &"CaptionLabel"
		caption.add_theme_font_size_override("font_size", CAPTION_FONT)
		caption.text = STAR_CAPTIONS[slot]
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(caption)
		_stars_row.add_child(column)
		_star_icons.append(icon)


## Fills the overlay for the win of `level_id` and opens it. `stars` and
## `new_stars` are the `level_won` masks; `coins` is its coin total (the clear,
## the new stars and the tier bonus); `tier_coins` is the tier bonus inside it
## (0 unless this clear completed its tier); `saved_stars` is the level's saved
## mask after the win (`-1`: only `stars`, so a star earned on an older attempt
## shows only if it is passed here); `total` is the balance after the win (-1
## hides the line). `animate` false (Reduce Motion, tests) shows the end state.
func show_win(level_id: String, stars: int, new_stars: int, coins: int, tier_coins: int = 0, saved_stars: int = -1, total: int = -1, animate: bool = true) -> void:
	_stop_animation()
	_set_daily_look(false)
	var levels_book: LevelBook = LevelBook.load_default(_balance)
	_is_climb_complete = levels_book.level_index(level_id) >= levels_book.level_count()
	_ribbon_art.texture = RIBBON_CLIMB if _is_climb_complete else RIBBON_CLEAR
	_ribbon_label.text = TITLE_CLIMB if _is_climb_complete else TITLE_CLEAR
	_fit_ribbon_font()
	_next_button.visible = not _is_climb_complete
	var animating: bool = animate and is_inside_tree()
	var earned: int = (maxi(saved_stars, 0) | stars) & ProgressStore.STARS_MASK_MAX
	var fresh: int = new_stars & earned
	_pending_stars = []
	for slot: int in range(3):
		var bit: int = STAR_BITS[slot]
		var is_new: bool = (fresh & bit) != 0
		_set_star(slot, (earned & bit) != 0 and not (is_new and animating))
		if is_new:
			_pending_stars.append(slot)
	# The coin row counts the clear and the new stars; the tier bonus has its row.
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
	open()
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
	_set_daily_look(true)
	_is_climb_complete = false
	_ribbon_art.texture = RIBBON_CLEAR
	_ribbon_label.text = TITLE_DAILY
	_fit_ribbon_font()
	_next_button.visible = false
	var animating: bool = animate and is_inside_tree()
	_pending_stars = []
	for slot: int in range(3):
		_set_star(slot, false)
	_tier_row.visible = false
	_trophy_row.visible = false
	_total_target = total
	_total_row.visible = total >= 0
	_start_coins(maxi(coins, 0), animating)
	_book_row.show_unlocks([] as Array[int], 0, _balance, _textures)
	open()
	if animating and _coin_pending:
		_run_sequence()
	else:
		_finish_coin_countup()


## Fills the overlay for an Event Map win (m5 6.3, AC-43) and opens it: the ribbon
## "Event clear", no star slots, the coin row (`coins` is the first-clear reward this
## clear paid, counting up as M2; 0 on a replay: a grey "+0" and the word "Cleared"
## before it), the balance `total` (-1 hides it), and Try again, Levels, Home. Next is
## absent (SOU-189).
func show_event_win(_map_id: String, coins: int, total: int = -1, animate: bool = true) -> void:
	_stop_animation()
	_set_daily_look(true)
	_is_event = true
	_daily_label.text = EVENT_REPLAY_WORD
	_daily_label.visible = coins <= 0
	_is_climb_complete = false
	_ribbon_art.texture = RIBBON_CLEAR
	_ribbon_label.text = TITLE_EVENT
	_fit_ribbon_font()
	_next_button.visible = false
	var animating: bool = animate and is_inside_tree()
	_pending_stars = []
	for slot: int in range(3):
		_set_star(slot, false)
	_tier_row.visible = false
	_trophy_row.visible = false
	_total_target = total
	_total_row.visible = total >= 0
	_start_coins(maxi(coins, 0), animating)
	_book_row.show_unlocks([] as Array[int], 0, _balance, _textures)
	open()
	if animating and _coin_pending:
		_run_sequence()
	else:
		_finish_coin_countup()


## The Trophy row (m4-design.md 2.5), shown with the tier row of the clear that just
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
	_trophy_caption.text = "Trophy"
	_trophy_row.visible = true


func _build_events_row() -> void:
	_events_row = HBoxContainer.new()
	_events_row.name = "EventsOpenRow"
	_events_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_events_row.add_theme_constant_override("separation", 12)
	_events_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_events_row.visible = false
	var icon: TextureRect = TextureRect.new()
	icon.custom_minimum_size = Vector2(48, 48)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = EVENTS_OPEN_ICON
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_events_row.add_child(icon)
	var caption: Label = Label.new()
	caption.name = "EventsOpenCaption"
	caption.text = EVENTS_OPEN_TEXT
	caption.theme_type_variation = &"CaptionLabel"
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_events_row.add_child(caption)
	var body: Node = _tier_row.get_parent()
	body.add_child(_events_row)
	body.move_child(_events_row, _trophy_row.get_index() + 1)


func _build_daily_word() -> void:
	_daily_label = Label.new()
	_daily_label.name = "DailyWord"
	_daily_label.text = DAILY_WORD
	_daily_label.theme_type_variation = &"SectionLabel"
	_daily_label.add_theme_font_size_override("font_size", DAILY_WORD_FONT)
	_daily_label.add_theme_color_override("font_color", UiTokens.NAVY)
	_daily_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_daily_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_daily_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_daily_label.visible = false
	var row: Node = _coin_icon.get_parent()
	row.add_child(_daily_label)
	row.move_child(_daily_label, 0)


## The daily win has no star slots (and no divider under them) and the
## "Daily" word before its reward; a level win has the stars and no word.
## The Event win (`show_event_win`) uses the same look, then sets its own word.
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


func _set_star(slot: int, filled: bool) -> void:
	_star_shown[slot] = filled
	_star_icons[slot].texture = STAR_FILLED[slot] if filled else STAR_EMPTY[slot]
	_star_icons[slot].scale = Vector2.ONE


func _fit_ribbon_font() -> void:
	var font: Font = _ribbon_label.get_theme_font("font")
	var fitted: int = RIBBON_FONT_MAX
	while fitted > RIBBON_FONT_MIN and font.get_string_size(_ribbon_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > RIBBON_TEXT_ROOM:
		fitted -= 2
	_ribbon_label.add_theme_font_size_override("font_size", fitted)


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
	_play_coin_cue(STAR_PITCHES[slot])
	star_filled.emit(slot, STAR_PITCHES[slot])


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

func ribbon_text() -> String:
	return _ribbon_label.text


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


## True when the Trophy row shows (a tier was just completed, m4-design.md 2.5).
func trophy_row_visible() -> bool:
	return _trophy_row.visible


func trophy_text() -> String:
	return _trophy_caption.text if _trophy_row.visible else ""


func trophy_picture() -> TextureRect:
	return _trophy_picture


## True when the "Events open" row shows (the clear that unlocks the Events tab).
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


## The visible buttons top to bottom: Next level (not on 6-5), Try again, Levels, Home.
func buttons() -> Array[Button]:
	var list: Array[Button] = []
	if _next_button.visible:
		list.append(_next_button)
	list.append(_try_again_button)
	list.append(_levels_button)
	list.append(_home_button)
	return list
