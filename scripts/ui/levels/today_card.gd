class_name TodayCard
extends PanelContainer
## The Today card of the level map (m3-design.md 7.2, 12.1): 952 px wide, about
## 150 px tall, at the top of the list (it scrolls away with it), shown only
## once the daily challenge is open. Left: "Today", the day's level, its goal
## and drops, and one small chip per rule (or "No rules"). Right: Play.
## When today's daily is cleared the card says "Cleared today" with the reward
## it paid ("+40") and Play becomes a secondary "Replay" (a replay pays 0).
##
## The map owns the data: `show_daily` only draws what it is given. Play emits
## `play_pressed(level_id)` with the `ui_tap` cue.

signal play_pressed(level_id: String)

const PRIMARY_BUTTON: PackedScene = preload("res://scenes/ui/components/primary_button.tscn")
const SECONDARY_BUTTON: PackedScene = preload("res://scenes/ui/components/secondary_button.tscn")
const PLAY_ICON: Texture2D = preload("res://assets/icons/play.svg")
const COIN_ICON: Texture2D = preload("res://assets/ui/icons/m2/coin_small.svg")
const DROPS_ICON: Texture2D = preload("res://assets/ui/art/levels/goal_drops.svg")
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

## The card's size (7.2: 952 × 150).
const HEIGHT: int = 150
const PAD_X: int = 24
const PAD_Y: int = 12
const TITLE_FONT: int = 46
const INFO_FONT: int = 38
const INFO_ICON: int = 48
const CHIP_HEIGHT: int = 52
const CHIP_ICON: int = 40
const CHIP_FONT: int = 30
const PLAY_SIZE: Vector2 = Vector2(248.0, 120.0)
const PLAY_FONT: int = 48

var level_id: String = ""
var cleared: bool = false
var reward: int = 0

var _title: Label = null
var _status: Label = null
var _reward_box: HBoxContainer = null
var _reward_label: Label = null
var _info_row: HBoxContainer = null
var _play: Button = null
var _replay: Button = null
var _balance: Balance = null
var _textures: CreatureTextures = null


func _init() -> void:
	name = "TodayCard"
	custom_minimum_size = Vector2(float(UiTokens.LEVEL_PANEL_WIDTH), float(HEIGHT))
	mouse_filter = Control.MOUSE_FILTER_PASS
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = UiTokens.CREAM
	style.set_border_width_all(UiTokens.BORDER)
	style.border_color = UiTokens.GOLD_DARK
	style.set_corner_radius_all(UiTokens.RADIUS_M)
	style.shadow_color = UiTokens.SHADOW
	style.shadow_size = UiTokens.SHADOW_SOFT_SIZE
	style.shadow_offset = Vector2(0.0, float(UiTokens.SHADOW_OFFSET_Y))
	style.content_margin_left = float(PAD_X)
	style.content_margin_right = float(PAD_X)
	style.content_margin_top = float(PAD_Y)
	style.content_margin_bottom = float(PAD_Y)
	add_theme_stylebox_override("panel", style)
	_build()


func _build() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("separation", UiTokens.SPACE_3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	var left: VBoxContainer = VBoxContainer.new()
	left.name = "Info"
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", UiTokens.SPACE_1)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(left)
	var top: HBoxContainer = HBoxContainer.new()
	top.name = "Top"
	top.add_theme_constant_override("separation", UiTokens.SPACE_2)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(top)
	_title = _label("Title", TITLE_WORD, TITLE_FONT, UiTokens.GOLD_DARK, &"SectionLabel")
	top.add_child(_title)
	_status = _label("Status", "", INFO_FONT, UiTokens.NAVY, &"SectionLabel")
	top.add_child(_status)
	_reward_box = HBoxContainer.new()
	_reward_box.name = "Reward"
	_reward_box.add_theme_constant_override("separation", 4)
	_reward_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_reward_box)
	_reward_box.add_child(_icon(COIN_ICON, INFO_ICON))
	_reward_label = _label("RewardValue", "", INFO_FONT, UiTokens.GOLD_DARK, &"SectionLabel")
	_reward_box.add_child(_reward_label)
	_info_row = HBoxContainer.new()
	_info_row.name = "Goal"
	_info_row.add_theme_constant_override("separation", UiTokens.SPACE_2)
	_info_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(_info_row)
	_play = PRIMARY_BUTTON.instantiate() as Button
	_play.name = "PlayButton"
	_play.text = PLAY_WORD
	_play.icon = PLAY_ICON
	_setup_button(_play)
	row.add_child(_play)
	_replay = SECONDARY_BUTTON.instantiate() as Button
	_replay.name = "ReplayButton"
	_replay.text = REPLAY_WORD
	_setup_button(_replay)
	row.add_child(_replay)


func _setup_button(button: Button) -> void:
	button.custom_minimum_size = PLAY_SIZE
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", PLAY_FONT)
	button.pressed.connect(_on_play)


## Draws the day's level `id` (`row` is its data): the goal, the drops, the rule
## chips; `is_cleared` with the `paid` reward shows the cleared state.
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


func _fill_info(row: Dictionary) -> void:
	for child: Node in _info_row.get_children():
		_info_row.remove_child(child)
		child.queue_free()
	var kind: String = LevelBook.goal_type(row)
	var value: int = LevelBook.goal_value(row)
	if kind == LevelBook.GOAL_MAKE:
		# The goal creature is drawn in the equipped set (m6 7.2).
		_textures = SkinTextures.equipped()
		var preview: CreaturePreview = CreaturePreview.new()
		preview.name = "GoalCreature"
		preview.custom_minimum_size = Vector2.ONE * float(INFO_ICON + 8)
		preview.size = preview.custom_minimum_size
		preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tunables: Balance = _balance if _balance != null else Balance.load_default()
		preview.show_creature(value, tunables, _textures, float(INFO_ICON) * 0.5)
		_info_row.add_child(preview)
	elif GOAL_ICONS.has(kind):
		_info_row.add_child(_icon(GOAL_ICONS[kind], INFO_ICON))
		_info_row.add_child(_label("GoalValue", str(value), INFO_FONT, UiTokens.NAVY, &"SectionLabel"))
	_info_row.add_child(_icon(DROPS_ICON, INFO_ICON))
	_info_row.add_child(_label("DropsValue", str(int(row.get("drops_max", 0))), INFO_FONT, UiTokens.NAVY, &"SectionLabel"))
	var chips: int = 0
	for rule: String in LevelBook.rules(row):
		if not RULE_ICONS.has(rule):
			continue
		var words: String = ""
		if rule == ProgressStore.RULE_TIMER:
			words = "%s s" % LevelStartCard._seconds(LevelBook.timer_s(row))
		_info_row.add_child(_chip(rule, words, RULE_ICONS[rule]))
		chips += 1
	if chips == 0:
		_info_row.add_child(_chip("none", NO_RULES_WORDS, null))


func _on_play() -> void:
	var audio: AudioDirector = get_node_or_null("/root/Audio") as AudioDirector
	if audio != null:
		audio.play_ui_tap()
	play_pressed.emit(level_id)


func _label(label_name: String, words: String, font: int, color: Color, variation: StringName) -> Label:
	var label: Label = Label.new()
	label.name = label_name
	label.text = words
	label.theme_type_variation = variation
	label.add_theme_font_size_override("font_size", font)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _icon(texture: Texture2D, px: int) -> TextureRect:
	var icon: TextureRect = TextureRect.new()
	icon.texture = texture
	icon.custom_minimum_size = Vector2.ONE * float(px)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


## A small rule chip: the rule's icon (and the Timer's seconds), or a calm
## "No rules" chip.
func _chip(rule: String, words: String, icon: Texture2D) -> PanelContainer:
	var chip: PanelContainer = PanelContainer.new()
	chip.name = "Chip_%s" % rule
	chip.custom_minimum_size = Vector2(float(CHIP_HEIGHT), float(CHIP_HEIGHT))
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.set_meta("rule", rule)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = UiTokens.SKY_LIGHT if icon == null else Color.WHITE
	style.set_border_width_all(UiTokens.BORDER_THIN)
	style.border_color = UiTokens.NAVY
	style.set_corner_radius_all(UiTokens.RADIUS_PILL)
	style.content_margin_left = float(UiTokens.SPACE_1)
	style.content_margin_right = float(UiTokens.SPACE_1)
	chip.add_theme_stylebox_override("panel", style)
	var inner: HBoxContainer = HBoxContainer.new()
	inner.add_theme_constant_override("separation", 4)
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(inner)
	if icon != null:
		inner.add_child(_icon(icon, CHIP_ICON))
	if not words.is_empty():
		inner.add_child(_label("Words", words, CHIP_FONT, UiTokens.NAVY, &"SectionLabel"))
	return chip


# --- Reading the card (tests) --------------------------------------------------------------

func play_button() -> Button:
	return _play if _play.visible else _replay


func status_text() -> String:
	return _status.text


## The reward shown in the cleared state ("" while not cleared).
func reward_text() -> String:
	return _reward_label.text if _reward_box.visible else ""


## The rule ids of the chips, in order ("none" for the calm "No rules" chip).
func chip_rules() -> Array[String]:
	var rules: Array[String] = []
	for child: Node in _info_row.get_children():
		if child.has_meta("rule"):
			rules.append(str(child.get_meta("rule")))
	return rules


func goal_texts() -> Array[String]:
	var texts: Array[String] = []
	for child: Node in _info_row.get_children():
		if child is Label and (child.name == "GoalValue" or child.name == "DropsValue"):
			texts.append((child as Label).text)
	return texts
