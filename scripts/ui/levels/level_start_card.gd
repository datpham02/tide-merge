class_name LevelStartCard
extends UiScreen
## The level start card (m3-design.md 7.3): a modal panel over the map with the tier
## and level, the goal and the drop budget, one chip per rule the level has, the three
## star slots (filled for the ones already earned), the one-line explainer for a rule
## the player meets for the first time, Start and Back.
##
## It reads the level from `LevelBook` and the progress from `ProgressStore`; it writes
## one thing: the rule of the explainer it shows is marked in `rules_seen` (and saved),
## so each rule explains itself once per install (9, `Reset progress` clears it).
## Start emits `start_pressed(id)`; the owner starts the level (M3-10) and does the
## 0.2 s cross-fade. Back emits `back_pressed`. The dim under the panel catches touches,
## so nothing on the map is pressed through the card.

signal start_pressed(level_id: String)
signal back_pressed

const PRIMARY_BUTTON: PackedScene = preload("res://scenes/ui/components/primary_button.tscn")
const SECONDARY_BUTTON: PackedScene = preload("res://scenes/ui/components/secondary_button.tscn")
const PLAY_ICON: Texture2D = preload("res://assets/icons/play.svg")
const GOAL_ICONS: Dictionary = {
	"score": preload("res://assets/ui/art/levels/goal_score.svg"),
	"survive": preload("res://assets/ui/art/levels/goal_survive.svg"),
}
const DROPS_ICON: Texture2D = preload("res://assets/ui/art/levels/goal_drops.svg")
const GIFT_ICON: Texture2D = preload("res://assets/ui/art/levels/gift_ribbon.svg")
## The chip of each rule: its icon (the one-colour art of the map's panels).
const RULE_ICONS: Dictionary = {
	"tide": preload("res://assets/ui/art/levels/rule_tide.svg"),
	"current": preload("res://assets/ui/art/levels/rule_current.svg"),
	"tilt": preload("res://assets/ui/art/levels/rule_tilt.svg"),
	"timer": preload("res://assets/ui/art/levels/rule_timer.svg"),
	"shark": preload("res://assets/ui/art/levels/rule_shark.svg"),
}
## The chip words. The visitor is the "hungry shark" in every text a person reads (the
## size-9 piece is the Shark creature). The Timer chip adds the level's seconds.
const RULE_WORDS: Dictionary = {
	"tide": "Tide",
	"current": "Current",
	"tilt": "Tilt",
	"timer": "Timer",
	"shark": "Hungry shark",
}
## The first-time lines of 7.3, one per rule. `%s` in the Timer line is the seconds.
const EXPLAINERS: Dictionary = {
	"tide": "The tide moves the line.",
	"current": "A current pushes the pool. Watch the arrow.",
	"tilt": "Tilt your phone to slide pieces.",
	"timer": "Drop in %s s or it falls on its own.",
	"shark": "A hungry shark may eat a small friend. Watch the ring.",
	"gift": "A gift is coming: look at Next.",
}
const NO_RULES_WORDS: String = "No rules"
## M5 (m5-design.md 8.1; SOU-184): the two boons get calm chips (not hazard chips)
## with the SOU-187 rule icons, after the M3 rules, and their first-time lines. A
## boon is the newest rule of a level, so its line wins when both are unseen.
const BOON_ICONS: Dictionary = {
	"bloom": preload("res://assets/ui/art/m5/rule_bloom.svg"),
	"slack": preload("res://assets/ui/art/m5/rule_slack.svg"),
}
const BOON_WORDS: Dictionary = {
	"bloom": "Bloom",
	"slack": "Slack",
}
const BOON_EXPLAINERS: Dictionary = {
	"bloom": "Bloom! Merges score double while it glows.",
	"slack": "Slack water: the tide holds, nothing new starts.",
}

@onready var _panel: ModalPanel = %Panel

var _store: ProgressStore = null
var _book: LevelBook = null
var _balance: Balance = null
var _textures: CreatureTextures = CreatureTextures.new()
var _level_id: String = ""
## The card shows an Event Map (m5 6.3), not a climb level.
var _is_map: bool = false
var _explainer_rule: String = ""
## The map card's "First clear +N" / "Cleared" chip, in the star row's place.
var _first_clear_row: CenterContainer = null

var _tier_label: Label = null
var _goal_row: HBoxContainer = null
var _rules_row: HFlowContainer = null
var _explainer: Label = null
var _stars: LevelStars = null
var _start: Button = null
var _back: Button = null


func _ready() -> void:
	edge_bottom = UiTokens.SPACE_4
	_build()
	if _store != null and _level_id != "":
		_fill()


func setup(store: ProgressStore, book: LevelBook, balance: Balance) -> void:
	_store = store
	_book = book
	_balance = balance
	# The goal creature is drawn in the equipped set (m6 7.2), read at each open.
	_textures = SkinTextures.equipped(store)


## Shows the card of `level_id`. Does nothing for an unknown or locked level. The rule of
## its explainer is marked seen at once (the card has now said it).
func show_level(level_id: String) -> void:
	if _store == null or _book == null or not _book.has_level(level_id):
		return
	if _book.level_index(level_id) > _store.unlocked:
		return
	_level_id = level_id
	_is_map = false
	if is_node_ready():
		_fill()
	open()


## Shows the card of Event Map `map_id` (m5 6.3): "Event · <name>" and "Map n", the goal,
## drops, rule chips and first-time line as a level, no star row, and one calm chip
## "First clear +N" (or "Cleared"). Start emits `start_pressed(map_id)`. Does nothing for
## an unknown map or while the Events tab is locked.
func show_map(map_id: String) -> void:
	if _store == null or _book == null or _book.map(map_id).is_empty() or not _store.events_unlocked():
		return
	_level_id = map_id
	_is_map = true
	if is_node_ready():
		_fill()
	open()


func close() -> void:
	_level_id = ""
	_is_map = false
	super.close()


# --- Build ---------------------------------------------------------------------------------

func _build() -> void:
	var body: VBoxContainer = _panel.body()
	body.add_theme_constant_override("separation", UiTokens.SPACE_3)
	_tier_label = _label("TierLabel", &"CaptionLabel")
	body.add_child(_tier_label)
	_goal_row = HBoxContainer.new()
	_goal_row.name = "GoalRow"
	_goal_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_goal_row.add_theme_constant_override("separation", UiTokens.SPACE_5)
	_goal_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_goal_row)
	_rules_row = HFlowContainer.new()
	_rules_row.name = "RulesRow"
	_rules_row.alignment = FlowContainer.ALIGNMENT_CENTER
	_rules_row.add_theme_constant_override("h_separation", UiTokens.SPACE_2)
	_rules_row.add_theme_constant_override("v_separation", UiTokens.SPACE_2)
	_rules_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_rules_row)
	_explainer = _label("Explainer", &"")
	_explainer.add_theme_font_size_override("font_size", UiTokens.LEVEL_EXPLAINER_FONT)
	_explainer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_explainer)
	_stars = LevelStars.new(UiTokens.LEVEL_CARD_STAR, true)
	_stars.name = "Stars"
	body.add_child(_stars)
	_first_clear_row = CenterContainer.new()
	# Not "Reward…": the no-ad guard (test_level_map_ui) bans that word in node names.
	_first_clear_row.name = "FirstClearRow"
	_first_clear_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_first_clear_row.visible = false
	body.add_child(_first_clear_row)
	_start = PRIMARY_BUTTON.instantiate() as Button
	_start.name = "StartButton"
	_start.text = "Start"
	_start.icon = PLAY_ICON
	# As large as Play on the menu (7.3).
	_start.custom_minimum_size.y = float(UiTokens.MENU_PLAY_HEIGHT)
	_start.pressed.connect(func() -> void: start_pressed.emit(_level_id))
	body.add_child(_start)
	_back = SECONDARY_BUTTON.instantiate() as Button
	_back.name = "BackButton"
	_back.text = "Back"
	_back.pressed.connect(func() -> void: back_pressed.emit())
	body.add_child(_back)


func _label(label_name: String, variation: StringName) -> Label:
	var label: Label = Label.new()
	label.name = label_name
	if variation != &"":
		label.theme_type_variation = variation
	label.add_theme_color_override("font_color", UiTokens.NAVY)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


# --- Content -------------------------------------------------------------------------------

func _fill() -> void:
	if _is_map:
		_fill_map()
		return
	var row: Dictionary = _book.level(_level_id)
	var tier: int = int(row.get("tier", 0))
	_panel.title = "Level %d" % int(row.get("number", 0))
	_tier_label.text = "Tier %d · %s" % [tier, _book.tier_name(tier)]
	_fill_goal(row)
	_fill_rules(row)
	_stars.visible = true
	_first_clear_row.visible = false
	_stars.show_mask(_store.stars_mask(_level_id))
	_start.accessibility_name = "Start level %s" % _level_id


## The map card (m5 6.3): the star row is replaced by the reward chip.
func _fill_map() -> void:
	var row: Dictionary = _book.map(_level_id)
	_panel.title = "Map %d" % int(row.get("number", 0))
	_tier_label.text = "Event · %s" % str(row.get("name", ""))
	_fill_goal(row)
	_fill_rules(row)
	_stars.visible = false
	_clear(_first_clear_row)
	_first_clear_row.add_child(_chip(first_clear_words(), null, true))
	_first_clear_row.visible = true
	_start.accessibility_name = "Start map %s" % _level_id


## The map card's reward line: "First clear +N", or "Cleared" once the map is cleared
## ("" on a level card).
func first_clear_words() -> String:
	if not _is_map or _store == null:
		return ""
	if _store.is_event_cleared(_level_id):
		return "Cleared"
	return "First clear +%d" % _store.event_clear_coins(_level_id)


func _clear(container: Node) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()


## Goal cell and drops cell (7.3 row 2): an icon and a number, the creature's picture
## for Make, each with its word under it.
func _fill_goal(row: Dictionary) -> void:
	_clear(_goal_row)
	var kind: String = LevelBook.goal_type(row)
	var value: int = LevelBook.goal_value(row)
	if kind == LevelBook.GOAL_MAKE:
		var preview: CreaturePreview = CreaturePreview.new()
		preview.custom_minimum_size = Vector2.ONE * float(UiTokens.LEVEL_CARD_GOAL_ICON + 28)
		# A Control outside the tree has no size yet: the picture centres in this one.
		preview.size = preview.custom_minimum_size
		preview.show_creature(value, _balance, _textures, float(UiTokens.LEVEL_CARD_GOAL_ICON) * 0.5)
		_goal_row.add_child(_cell(preview, "", "Make %s" % BookEntries.creature_name(value)))
	else:
		var icon: Control = _icon(GOAL_ICONS[kind], UiTokens.LEVEL_CARD_GOAL_ICON)
		var word: String = "Score" if kind == LevelBook.GOAL_SCORE else "Survive"
		_goal_row.add_child(_cell(icon, str(value), word))
	var drops: Control = _icon(DROPS_ICON, UiTokens.LEVEL_CARD_GOAL_ICON)
	_goal_row.add_child(_cell(drops, str(int(row.get("drops_max", 0))), "Drops"))


func _cell(visual: Control, value: String, word: String) -> VBoxContainer:
	var cell: VBoxContainer = VBoxContainer.new()
	cell.add_theme_constant_override("separation", 0)
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top: HBoxContainer = HBoxContainer.new()
	top.name = "Top"
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", UiTokens.SPACE_2)
	top.custom_minimum_size.y = float(UiTokens.LEVEL_CARD_GOAL_ICON + 28)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(top)
	visual.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(visual)
	var number: Label = _label("Value", &"SectionLabel")
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.add_theme_font_size_override("font_size", UiTokens.LEVEL_CARD_GOAL_FONT)
	number.text = value
	number.visible = value != ""
	top.add_child(number)
	var caption: Label = _label("Word", &"CaptionLabel")
	caption.text = word
	cell.add_child(caption)
	return cell


func _icon(texture: Texture2D, px: int) -> TextureRect:
	var icon: TextureRect = TextureRect.new()
	icon.texture = texture
	icon.custom_minimum_size = Vector2.ONE * float(px)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


## The chips (7.3 row 3) and the first-time line. A level with no rule shows one calm
## "No rules" chip. A level with a timer always shows its Timer chip with the seconds.
func _fill_rules(row: Dictionary) -> void:
	_clear(_rules_row)
	var rules: Array[String] = LevelBook.rules(row)
	var chips: int = 0
	for rule: String in rules:
		if not RULE_ICONS.has(rule):
			continue
		var words: String = str(RULE_WORDS[rule])
		if rule == ProgressStore.RULE_TIMER:
			words = "%s %s s" % [words, _seconds(LevelBook.timer_s(row))]
		_rules_row.add_child(_chip(words, RULE_ICONS[rule], false))
		chips += 1
	# The boons (m5 8.1): calm chips, after the hazards.
	for boon: String in boon_rules(row):
		_rules_row.add_child(_chip(str(BOON_WORDS[boon]), BOON_ICONS[boon], true))
		rules.append(boon)
		chips += 1
	if chips == 0:
		_rules_row.add_child(_chip(NO_RULES_WORDS, null, true))
	_explainer_rule = ""
	for rule: String in rules:
		if not _store.is_rule_seen(rule):
			_explainer_rule = rule
	_explainer.visible = _explainer_rule != ""
	if _explainer_rule == "":
		_explainer.text = ""
		return
	var line: String = str(BOON_EXPLAINERS[_explainer_rule]) if BOON_EXPLAINERS.has(_explainer_rule) else str(EXPLAINERS[_explainer_rule])
	_explainer.text = line % _seconds(LevelBook.timer_s(row)) if _explainer_rule == ProgressStore.RULE_TIMER else line
	# The card has said it: once per rule per install.
	_store.rules_seen[_explainer_rule] = true
	_store.save()


## The boons a level row has, in chip order: `bloom`, then `slack` (m5 3.2, 4.2;
## null or absent: none).
static func boon_rules(row: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for boon: String in ["bloom", "slack"]:
		if row.get(boon) is Dictionary:
			result.append(boon)
	return result


static func _seconds(value: float) -> String:
	return str(int(value)) if is_equal_approx(value, roundf(value)) else "%.1f" % value


func _chip(words: String, icon: Texture2D, calm: bool) -> PanelContainer:
	var chip: PanelContainer = PanelContainer.new()
	chip.name = "Chip"
	chip.custom_minimum_size = Vector2(0.0, float(UiTokens.LEVEL_CHIP_HEIGHT))
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = UiTokens.SKY_LIGHT if calm else UiTokens.CREAM
	style.set_border_width_all(UiTokens.BORDER_THIN)
	style.border_color = UiTokens.NAVY
	style.set_corner_radius_all(UiTokens.RADIUS_PILL)
	style.content_margin_left = float(UiTokens.SPACE_3)
	style.content_margin_right = float(UiTokens.SPACE_3)
	chip.add_theme_stylebox_override("panel", style)
	var inner: HBoxContainer = HBoxContainer.new()
	inner.add_theme_constant_override("separation", UiTokens.SPACE_1)
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(inner)
	if icon != null:
		inner.add_child(_icon(icon, UiTokens.LEVEL_CHIP_ICON))
	var label: Label = Label.new()
	label.name = "Words"
	label.text = words
	label.theme_type_variation = &"SectionLabel"
	label.add_theme_font_size_override("font_size", UiTokens.LEVEL_CHIP_FONT)
	label.add_theme_color_override("font_color", UiTokens.NAVY)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(label)
	return chip


# --- Reading the card (tests, UiRoot) ------------------------------------------------------

func level_id() -> String:
	return _level_id


## True while the card shows an Event Map (m5 6.3).
func is_map() -> bool:
	return _is_map


## True when the map card's reward chip shows.
func first_clear_visible() -> bool:
	return _first_clear_row != null and _first_clear_row.visible


func start_button() -> Button:
	return _start


func back_button() -> Button:
	return _back


func panel() -> ModalPanel:
	return _panel


func tier_text() -> String:
	return _tier_label.text


func level_text() -> String:
	return _panel.title


## The goal and drops cells' numbers, in order (Make shows its picture and no number).
func goal_texts() -> Array[String]:
	var texts: Array[String] = []
	for cell: Node in _goal_row.get_children():
		var number: Label = cell.get_node("Top/Value") as Label
		if number.visible:
			texts.append(number.text)
	return texts


func chip_words() -> Array[String]:
	var words: Array[String] = []
	for chip: Node in _rules_row.get_children():
		words.append((chip.find_child("Words", true, false) as Label).text)
	return words


func chips() -> Array[Node]:
	return _rules_row.get_children()


func explainer_text() -> String:
	return _explainer.text if _explainer.visible else ""


## The rule the explainer is about ("" when none is shown).
func explainer_rule() -> String:
	return _explainer_rule


func stars() -> LevelStars:
	return _stars
