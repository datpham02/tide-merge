class_name TodayCard
extends PanelContainer
## The Today card of the level map (m3-design.md 7.2, 12.1): 952 x 150, pinned under the
## top bar, shown only once the daily challenge is open. Left: "Today", the day's level,
## then its goal and drops and the rules (or "No rules"). Right: Play. When today's
## daily is cleared the card says "Cleared today" with the reward it paid ("+40") and
## Play becomes a secondary "Replay" (a replay pays 0).
##
## Phase 4 (phase4-screens.md 7.1 item 3; SOU-249): the `today_card` plate (nine-patch
## 48 / 48 / 48 / 56, cream with a gold edge); line 1 "Today" 44 `GOLD_DARK` and the status
## 36 navy (the reward `coin_small` + "+40" 36 `GOLD_DARK`, 16 apart), line 2 the goal and
## drops (icon 48 + number 36, 16 apart) and one `rule_plate` disc 48 per rule (the Timer's
## seconds beside its disc; the discs one group, `TODAY_RULE_GAP` apart, SOU-273); Play on
## `home_play` (`icon_play` + "Play") or Replay on `button_back`, 248 x 120 at the right,
## both plates drawn whole and scaled to 120.
##
## The map owns the data: `show_daily` only draws what it is given. Play emits
## `play_pressed(level_id)` with the `ui_tap` cue.

signal play_pressed(level_id: String)

const CARD_ART: Texture2D = preload("res://assets/ui/art/phase4/today_card.png")
const PLAY_ICON: Texture2D = preload("res://assets/ui/art/phase4/icon_play.png")
const COIN_ICON: Texture2D = preload("res://assets/ui/icons/m2/coin_small.svg")
const DROPS_ICON: Texture2D = preload("res://assets/ui/art/levels/goal_drops.svg")
const RULE_PLATE_ART: Texture2D = preload("res://assets/ui/art/phase4/rule_plate.png")
const GOAL_ICONS: Dictionary = {
	"score": preload("res://assets/ui/art/levels/goal_score.svg"),
	"survive": preload("res://assets/ui/art/levels/goal_survive.svg"),
}
const RULE_ICONS: Dictionary = {
	"tide": preload("res://assets/ui/art/levels/rule_tide.svg"),
	"current": preload("res://assets/ui/art/levels/rule_current.svg"),
	"tilt": preload("res://assets/ui/art/levels/rule_tilt.svg"),
	"timer": preload("res://assets/ui/art/levels/rule_timer.svg"),
	"shark": preload("res://assets/ui/art/levels/rule_shark.svg"),
	"gift": preload("res://assets/ui/art/levels/gift_ribbon.svg"),
}

const TITLE_WORD: String = "Today"
const CLEARED_WORDS: String = "Cleared today"
const PLAY_WORD: String = "Play"
const REPLAY_WORD: String = "Replay"
const NO_RULES_WORDS: String = "No rules"

## The card's size (7.1: 952 x 150).
const HEIGHT: int = 150
## The content of the 120 px buttons (the scaled plates' lips: 12 on gold, 10 on cream).
const PLAY_CONTENT: Vector4 = Vector4(16.0, 0.0, 16.0, 12.0)
const REPLAY_CONTENT: Vector4 = Vector4(16.0, 0.0, 16.0, 10.0)

var level_id: String = ""
var cleared: bool = false
var reward: int = 0

var _body: Control = null
var _top: HBoxContainer = null
var _title: Label = null
var _status: Label = null
var _reward_box: HBoxContainer = null
var _reward_label: Label = null
var _info_row: HBoxContainer = null
var _rules: HBoxContainer = null
var _play: ScaledPlateButton = null
var _replay: ScaledPlateButton = null
var _balance: Balance = null
var _textures: CreatureTextures = null


func _init() -> void:
	name = "TodayCard"
	custom_minimum_size = Vector2(float(UiTokens.LEVEL_PANEL_WIDTH), float(HEIGHT))
	mouse_filter = Control.MOUSE_FILTER_PASS
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = CARD_ART
	style.texture_margin_left = 48.0
	style.texture_margin_top = 48.0
	style.texture_margin_right = 48.0
	style.texture_margin_bottom = 56.0
	style.set_content_margin_all(0.0)
	add_theme_stylebox_override("panel", style)
	_build()


func _build() -> void:
	_body = Control.new()
	_body.name = "Row"
	_body.mouse_filter = Control.MOUSE_FILTER_PASS
	_body.custom_minimum_size = Vector2(float(UiTokens.LEVEL_PANEL_WIDTH), float(HEIGHT))
	add_child(_body)
	_top = _row("Top", UiTokens.SPACE_2)
	_title = _label("Title", TITLE_WORD, UiTokens.TODAY_TITLE_FONT, UiTokens.GOLD_DARK)
	_top.add_child(_title)
	_status = _label("Status", "", UiTokens.TODAY_INFO_FONT, UiTokens.NAVY)
	_top.add_child(_status)
	_reward_box = _row("Reward", UiTokens.HUD_NUMBER_ICON_GAP)
	_reward_box.get_parent().remove_child(_reward_box)
	_top.add_child(_reward_box)
	_reward_box.add_child(ResultKit.make_icon("Coin", COIN_ICON, float(UiTokens.TODAY_INFO_FONT)))
	_reward_label = _label("RewardValue", "", UiTokens.TODAY_INFO_FONT, UiTokens.GOLD_DARK)
	_reward_box.add_child(_reward_label)
	_info_row = _row("Goal", UiTokens.TODAY_GROUP_GAP)
	_play = _button("PlayButton", PLAY_WORD, true)
	_replay = _button("ReplayButton", REPLAY_WORD, false)
	_place()


func _row(row_name: String, gap: int) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = row_name
	row.add_theme_constant_override("separation", gap)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(row)
	return row


## Play (gold, `icon_play` + the word) or Replay (cream, the word), 248 x 120.
func _button(button_name: String, words: String, gold: bool) -> ScaledPlateButton:
	var button: ScaledPlateButton = ScaledPlateButton.new()
	button.name = button_name
	button.text = words
	button.normal_art = ResultKit.PLAY_ART if gold else ResultKit.BACK_ART
	button.pressed_art = ResultKit.PLAY_PRESSED_ART if gold else ResultKit.BACK_PRESSED_ART
	button.art_margins = UiTokens.PLAY_PLATE_MARGINS if gold else UiTokens.BACK_PLATE_MARGINS
	button.content_margins = PLAY_CONTENT if gold else REPLAY_CONTENT
	button.file_height = UiTokens.PLAY_PLATE_FILE_HEIGHT if gold else UiTokens.BACK_PLATE_FILE_HEIGHT
	button.pressed_brightness = UiTokens.HOME_PRESSED_PLAY if gold else UiTokens.HOME_PRESSED
	button.sink_px = 4
	button.gold_focus = false
	button.centred_group = gold
	if gold:
		button.icon = PLAY_ICON
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", UiTokens.TODAY_BUTTON_ICON)
		button.add_theme_constant_override("h_separation", UiTokens.SPACE_2)
	button.custom_minimum_size = UiTokens.TODAY_BUTTON
	button.add_theme_font_size_override("font_size", UiTokens.TODAY_BUTTON_FONT)
	button.add_theme_color_override("font_color", UiTokens.NAVY)
	button.add_theme_constant_override("outline_size", 0)
	button.set_meta("plate", "home_play" if gold else "button_back")
	button.pressed.connect(_on_play)
	_body.add_child(button)
	UiMotion.wire_button(button)
	return button


## Line 1 and line 2 at the left (32 in), centred on y 44 and 104; the button at the right,
## 24 in, centred on the plate's face.
func _place() -> void:
	var width: float = float(UiTokens.LEVEL_PANEL_WIDTH)
	var button_rect: Rect2 = Rect2(width - UiTokens.TODAY_BUTTON_RIGHT - UiTokens.TODAY_BUTTON.x, (UiTokens.TODAY_FACE - UiTokens.TODAY_BUTTON.y) * 0.5, UiTokens.TODAY_BUTTON.x, UiTokens.TODAY_BUTTON.y)
	for button: Button in [_play, _replay]:
		ResultKit.place(button, button_rect)
	for pair: Array in [[_top, UiTokens.TODAY_LINE_1_Y], [_info_row, UiTokens.TODAY_LINE_2_Y]]:
		var row: HBoxContainer = pair[0]
		var line: float = pair[1]
		var row_size: Vector2 = row.get_combined_minimum_size()
		# Its true width (SOU-273: a row clamped to the room drew its last chip under Play);
		# test_text_fit_sou273 checks every daily level ends 16 before the button.
		row.size = row_size
		row.position = Vector2(UiTokens.TODAY_PAD, line - row_size.y * 0.5)
		row.queue_sort()


## Draws the day's level `id` (`row` is its data): the goal, the drops, the rules;
## `is_cleared` with the `paid` reward shows the cleared state.
func show_daily(id: String, row: Dictionary, is_cleared: bool, paid: int, balance: Balance) -> void:
	level_id = id
	cleared = is_cleared
	reward = maxi(paid, 0)
	_balance = balance
	_status.text = CLEARED_WORDS if cleared else "Level %s" % id
	_reward_box.visible = cleared
	_reward_label.text = "+%s" % UiFormat.score(reward)
	_play.visible = not cleared
	_replay.visible = cleared
	var label: String = "%s level %s" % [TITLE_WORD, id]
	_play.accessibility_name = "Play %s" % label
	_replay.accessibility_name = "Replay %s" % label
	_fill_info(row)
	_place()


func _fill_info(row: Dictionary) -> void:
	for child: Node in _info_row.get_children():
		_info_row.remove_child(child)
		child.queue_free()
	var kind: String = LevelBook.goal_type(row)
	var value: int = LevelBook.goal_value(row)
	if kind == LevelBook.GOAL_MAKE:
		# The goal creature is drawn in the equipped set (m6 7.2), without its bubble.
		_textures = SkinTextures.equipped()
		var creature: ResultCreature = ResultCreature.new()
		creature.name = "GoalCreature"
		creature.body_side = float(UiTokens.TODAY_INFO_ICON)
		creature.custom_minimum_size = Vector2.ONE * float(UiTokens.TODAY_INFO_ICON)
		creature.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_info_row.add_child(creature)
		creature.show_creature(value, _balance if _balance != null else Balance.load_default(), _textures)
	elif GOAL_ICONS.has(kind):
		_info_row.add_child(_pair(GOAL_ICONS[kind], "GoalValue", str(value)))
	_info_row.add_child(_pair(DROPS_ICON, "DropsValue", str(int(row.get("drops_max", 0)))))
	# The rules are one group, their discs TODAY_RULE_GAP apart (SOU-273: six chips 24 apart
	# ran under Play on 5-5, 6-4 and 6-5).
	_rules = HBoxContainer.new()
	_rules.name = "Rules"
	_rules.add_theme_constant_override("separation", UiTokens.TODAY_RULE_GAP)
	_rules.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rules.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_info_row.add_child(_rules)
	for rule: String in LevelBook.rules(row):
		if not RULE_ICONS.has(rule):
			continue
		var words: String = ""
		if rule == ProgressStore.RULE_TIMER:
			words = "%s s" % LevelStartCard.seconds_text(LevelBook.timer_s(row))
		_rules.add_child(_chip(rule, words, RULE_ICONS[rule]))
	if _rules.get_child_count() == 0:
		_rules.add_child(_chip("none", NO_RULES_WORDS, null))


## An icon 48 and its number 36, 16 apart (Board: a number keeps 16 px from its icon).
func _pair(texture: Texture2D, value_name: String, value: String) -> HBoxContainer:
	var pair: HBoxContainer = HBoxContainer.new()
	pair.name = value_name + "Pair"
	pair.add_theme_constant_override("separation", UiTokens.HUD_NUMBER_ICON_GAP)
	pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pair.add_child(ResultKit.make_icon("Icon", texture, float(UiTokens.TODAY_INFO_ICON)))
	pair.add_child(_label(value_name, value, UiTokens.TODAY_INFO_FONT, UiTokens.NAVY))
	return pair


func _on_play() -> void:
	var audio: AudioDirector = get_node_or_null("/root/Audio") as AudioDirector
	if audio != null:
		audio.play_ui_tap()
	play_pressed.emit(level_id)


func _label(label_name: String, words: String, font: int, color: Color) -> Label:
	var label: Label = ResultKit.make_label(label_name, words, font, color)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return label


## One rule: its icon on a `rule_plate` disc 48 (and the Timer's seconds beside it), or the
## words "No rules".
func _chip(rule: String, words: String, icon: Texture2D) -> Control:
	var chip: HBoxContainer = HBoxContainer.new()
	chip.name = "Chip_%s" % rule
	chip.add_theme_constant_override("separation", UiTokens.SPACE_1)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.set_meta("rule", rule)
	if icon != null:
		var disc: TextureRect = ResultKit.make_icon("Disc", RULE_PLATE_ART, float(UiTokens.TODAY_RULE_DISC))
		var glyph: TextureRect = ResultKit.make_icon("Icon", icon, float(UiTokens.TODAY_RULE_ICON))
		glyph.position = Vector2.ONE * float(UiTokens.TODAY_RULE_DISC - UiTokens.TODAY_RULE_ICON) * 0.5
		disc.add_child(glyph)
		chip.add_child(disc)
	if not words.is_empty():
		chip.add_child(_label("Words", words, UiTokens.TODAY_INFO_FONT, UiTokens.NAVY))
	return chip


# --- Reading the card (tests) --------------------------------------------------------------

func play_button() -> Button:
	return _play if _play.visible else _replay


func status_text() -> String:
	return _status.text


## The reward shown in the cleared state ("" while not cleared).
func reward_text() -> String:
	return _reward_label.text if _reward_box.visible else ""


## The rule ids of the chips, in order ("none" for the "No rules" words).
func chip_rules() -> Array[String]:
	var rules: Array[String] = []
	if _rules == null:
		return rules
	for child: Node in _rules.get_children():
		if child.has_meta("rule"):
			rules.append(str(child.get_meta("rule")))
	return rules


func goal_texts() -> Array[String]:
	var texts: Array[String] = []
	for label: Node in _info_row.find_children("*", "Label", true, false):
		if label.name == "GoalValue" or label.name == "DropsValue":
			texts.append((label as Label).text)
	return texts


## The two lines (tests: they end before the button).
func lines() -> Array[Control]:
	return [_top, _info_row]
