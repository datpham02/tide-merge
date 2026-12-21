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
##
## Phase 4 (phase4-screens.md 7.4; SOU-249): `panel_cream` 952 x 1212 on S_bot with the
## `banner_blue` "Level 5" / "Map 1" over its top edge (p - 80). Every element sits at the
## fixed box of 7.4 (y from p): the tier line; two `book_stat_tile` tiles (goal: the
## creature's body or `goal_score` / `goal_survive` 112 + the number 88; drops: `goal_drops`
## + the number), each with its word 36 under it; the chips (`rule_chip` for hazards,
## `rule_chip_calm` for No rules, Bloom, Slack, First clear and Cleared), wrapping to a
## second line when they do not fit 856; the explainer; the star sockets with captions (or
## a map's First clear / Cleared chip); Start (gold, 856 x 220) and Back (cream, 856 x 136).
## In the two-line chips case the explainer is one line at 604 and the sockets are 80 at
## 652. Board (SOU-249): the star captions never touch (each socket and caption centred in
## a 242 px column), and the card fits its content: with no explainer, everything under the
## chips moves up into its slot and the panel is that much shorter (`fit_shift`).

signal start_pressed(level_id: String)
signal back_pressed

const PLAY_ICON: Texture2D = preload("res://assets/ui/art/phase4/icon_play.png")
const TILE_ART: Texture2D = preload("res://assets/ui/art/phase2/book_stat_tile.png")
const CHIP_ART: Texture2D = preload("res://assets/ui/art/phase4/rule_chip.png")
const CHIP_CALM_ART: Texture2D = preload("res://assets/ui/art/phase4/rule_chip_calm.png")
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

var _store: ProgressStore = null
var _book: LevelBook = null
var _balance: Balance = null
var _textures: CreatureTextures = CreatureTextures.new()
var _level_id: String = ""
## The card shows an Event Map (m5 6.3), not a climb level.
var _is_map: bool = false
var _explainer_rule: String = ""
## True when the chips take two lines (7.4's second table).
var _two_lines: bool = false

var _content: Control = null
var _tier_label: Label = null
var _goal_tile: NinePatchRect = null
var _drops_tile: NinePatchRect = null
var _rules_row: HFlowContainer = null
var _explainer: Label = null
var _stars: LevelStars = null
## The map card's "First clear +N" / "Cleared" chip, in the star row's place.
var _first_clear_row: CenterContainer = null
var _start: HomeArtButton = null
var _back: HomeArtButton = null


func _ready() -> void:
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
	_content = %Content as Control
	_tier_label = _add(ResultKit.make_label("TierLabel", "", UiTokens.CARD_TIER_FONT)) as Label
	_goal_tile = _add(_tile("GoalTile")) as NinePatchRect
	_drops_tile = _add(_tile("DropsTile")) as NinePatchRect
	_rules_row = HFlowContainer.new()
	_rules_row.name = "RulesRow"
	_rules_row.alignment = FlowContainer.ALIGNMENT_CENTER
	_rules_row.add_theme_constant_override("h_separation", UiTokens.CARD_CHIP_GAP)
	_rules_row.add_theme_constant_override("v_separation", UiTokens.CARD_CHIP_GAP)
	_rules_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(_rules_row)
	_rules_row.minimum_size_changed.connect(_place_chips)
	_explainer = ResultKit.make_label("Explainer", "", UiTokens.CARD_EXPLAINER_FONT)
	_explainer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_explainer.max_lines_visible = 2
	_add(_explainer)
	_stars = LevelStars.new(UiTokens.LEVEL_CARD_STAR, true, UiTokens.LEVEL_CARD_STAR_COLUMN, UiTokens.LEVEL_CARD_STAR_GLYPH)
	_stars.name = "Stars"
	_add(_stars)
	_first_clear_row = CenterContainer.new()
	# Not "Reward…": the no-ad guard (test_level_map_ui) bans that word in node names.
	_first_clear_row.name = "FirstClearRow"
	_first_clear_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_first_clear_row.visible = false
	_add(_first_clear_row)
	_start = _add(ResultKit.make_primary("StartButton", "Start", PLAY_ICON)) as HomeArtButton
	_start.custom_minimum_size.y = float(UiTokens.MENU_PLAY_HEIGHT)
	_start.pressed.connect(func() -> void: start_pressed.emit(_level_id))
	_back = ResultKit.make_secondary("BackButton", "Back", null)
	# The word alone, centred (a centred group would keep room for an icon).
	_back.centred_group = false
	_add(_back)
	_back.pressed.connect(func() -> void: back_pressed.emit())
	_layout()


func _add(node: Control) -> Control:
	_content.add_child(node)
	return node


## A `book_stat_tile` (400 x 200): the icon and number group and the word under it.
func _tile(tile_name: String) -> NinePatchRect:
	var tile: NinePatchRect = NinePatchRect.new()
	tile.name = tile_name
	tile.texture = TILE_ART
	tile.patch_margin_left = int(UiTokens.CARD_TILE_MARGINS.x)
	tile.patch_margin_top = int(UiTokens.CARD_TILE_MARGINS.y)
	tile.patch_margin_right = int(UiTokens.CARD_TILE_MARGINS.z)
	tile.patch_margin_bottom = int(UiTokens.CARD_TILE_MARGINS.w)
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var group: HBoxContainer = ResultKit.make_group("Top", UiTokens.CARD_NUMBER_ICON_GAP)
	tile.add_child(group)
	var word: Label = ResultKit.make_label("Word", "", UiTokens.CARD_TILE_WORD_FONT)
	tile.add_child(word)
	return tile


# --- Layout (7.4) ---------------------------------------------------------------------------

## The boxes of 7.4 in the panel (y from p). The chips take one or two lines.
func _layout() -> void:
	ResultKit.place_label(_tier_label, ResultKit.row(UiTokens.CARD_TIER_Y, UiTokens.CARD_TIER_HEIGHT))
	var tiles_left: float = (UiTokens.MODAL_PANEL_WIDTH - UiTokens.CARD_TILE.x * 2.0 - UiTokens.CARD_TILE_GAP) * 0.5
	ResultKit.place(_goal_tile, Rect2(Vector2(tiles_left, UiTokens.CARD_TILE_Y), UiTokens.CARD_TILE))
	ResultKit.place(_drops_tile, Rect2(Vector2(tiles_left + UiTokens.CARD_TILE.x + UiTokens.CARD_TILE_GAP, UiTokens.CARD_TILE_Y), UiTokens.CARD_TILE))
	for tile: NinePatchRect in [_goal_tile, _drops_tile]:
		_place_tile(tile)
	_place_chips()
	if _two_lines:
		ResultKit.place_label(_explainer, ResultKit.row(UiTokens.CARD_EXPLAINER_Y_TWO_LINES, UiTokens.CARD_EXPLAINER_HEIGHT_TWO_LINES))
	else:
		ResultKit.place_label(_explainer, ResultKit.row(UiTokens.CARD_EXPLAINER_Y, UiTokens.CARD_EXPLAINER_HEIGHT))
	var socket: int = UiTokens.LEVEL_CARD_STAR_SMALL if _two_lines else UiTokens.LEVEL_CARD_STAR
	_stars.set_slot_size(socket, UiTokens.LEVEL_CARD_STAR_SMALL_GLYPH if _two_lines else UiTokens.LEVEL_CARD_STAR_GLYPH)
	var shift: float = fit_shift()
	var stars_top: float = (UiTokens.CARD_STARS_Y_TWO_LINES if _two_lines else UiTokens.CARD_STARS_Y) - shift
	var stars_width: float = UiTokens.LEVEL_CARD_STAR_COLUMN * 3.0
	_stars.size = Vector2.ZERO
	var stars_size: Vector2 = _stars.get_combined_minimum_size()
	ResultKit.place(_stars, Rect2((UiTokens.MODAL_PANEL_WIDTH - stars_width) * 0.5, stars_top, stars_width, stars_size.y))
	# A map's chip: centred on the star slot (96 at 640), or at 652 under two chip lines.
	var chip_top: float = UiTokens.CARD_STARS_Y_TWO_LINES if _two_lines else (UiTokens.CARD_STARS_Y + UiTokens.CARD_STARS_BOTTOM - UiTokens.CARD_CHIP_HEIGHT) * 0.5
	ResultKit.place(_first_clear_row, ResultKit.row(chip_top - shift, UiTokens.CARD_CHIP_HEIGHT))
	ResultKit.place(_start, ResultKit.row(UiTokens.CARD_START_Y - shift, float(UiTokens.MENU_PLAY_HEIGHT)))
	ResultKit.place(_back, ResultKit.row(UiTokens.CARD_BACK_Y - shift, float(UiTokens.ICON_BUTTON)))
	(%Panel as Control).offset_top = -panel_height()


## Board (SOU-249 render): the card fits its content. Without an explainer its slot is
## taken out: the stars (or a map's chip), Start and Back move up to keep CARD_CHIP_GAP
## under the chips, and the panel (on S_bot) is that much shorter. 0 with an explainer.
func fit_shift() -> float:
	if _explainer != null and _explainer.visible:
		return 0.0
	var lines: int = 2 if _two_lines else 1
	var chips_end: float = UiTokens.CARD_CHIPS_Y + UiTokens.CARD_CHIP_HEIGHT * lines + float(UiTokens.CARD_CHIP_GAP) * (lines - 1)
	var stars_top: float = UiTokens.CARD_STARS_Y_TWO_LINES if _two_lines else UiTokens.CARD_STARS_Y
	return maxf(stars_top - chips_end - float(UiTokens.CARD_CHIP_GAP), 0.0)


## The panel's height: 1212 (7.4) less the explainer's slot when there is none.
func panel_height() -> float:
	return UiTokens.START_CARD_PANEL_HEIGHT - fit_shift()


## The chips' box: one line (384 to 480) or two (384 to 592). Placed again when the flow's
## minimum size changes (its old chips counted until it measured the new ones).
func _place_chips() -> void:
	var lines: int = 2 if _two_lines else 1
	var chips_height: float = UiTokens.CARD_CHIP_HEIGHT * lines + float(UiTokens.CARD_CHIP_GAP) * (lines - 1)
	var rect: Rect2 = ResultKit.row(UiTokens.CARD_CHIPS_Y, chips_height)
	if _rules_row.position.is_equal_approx(rect.position) and _rules_row.size.is_equal_approx(rect.size):
		return
	ResultKit.place(_rules_row, rect)
	_rules_row.queue_sort()


## A tile's group centred on y 78 (76 for the creature's taller body) and its word on y 164.
func _place_tile(tile: NinePatchRect) -> void:
	var group: HBoxContainer = tile.get_node("Top") as HBoxContainer
	var word: Label = tile.get_node("Word") as Label
	var centre: float = UiTokens.CARD_TILE_GROUP_Y
	if group.get_child_count() > 0 and group.get_child(0) is ResultCreature:
		centre -= 2.0
	var group_height: float = maxf(group.get_combined_minimum_size().y, UiTokens.CARD_GOAL_ICON)
	ResultKit.refresh_group(group, Rect2(0.0, centre - group_height * 0.5, UiTokens.CARD_TILE.x, group_height))
	var word_height: float = 44.0
	ResultKit.place_label(word, Rect2(0.0, UiTokens.CARD_TILE_WORD_Y - word_height * 0.5, UiTokens.CARD_TILE.x, word_height))


# --- Content -------------------------------------------------------------------------------

func _fill() -> void:
	if _is_map:
		_fill_map()
		return
	var row: Dictionary = _book.level(_level_id)
	var tier: int = int(row.get("tier", 0))
	banner().title = "Level %d" % int(row.get("number", 0))
	_tier_label.text = "Tier %d · %s" % [tier, _book.tier_name(tier)]
	_fill_goal(row)
	_fill_rules(row)
	_stars.visible = true
	_first_clear_row.visible = false
	_stars.show_mask(_store.stars_mask(_level_id))
	_start.accessibility_name = "Start level %s" % _level_id
	_layout()


## The map card (m5 6.3): the star row is replaced by the reward chip.
func _fill_map() -> void:
	var row: Dictionary = _book.map(_level_id)
	banner().title = "Map %d" % int(row.get("number", 0))
	_tier_label.text = "Event · %s" % str(row.get("name", ""))
	_fill_goal(row)
	_fill_rules(row)
	_stars.visible = false
	_clear(_first_clear_row)
	_first_clear_row.add_child(_chip(first_clear_words(), null, true, UiTokens.CARD_CHIP_FONT))
	_first_clear_row.visible = true
	_start.accessibility_name = "Start map %s" % _level_id
	_layout()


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


## Goal tile and drops tile (7.4 item 2): an icon 112 and a number 88 (16 apart), the
## creature's body 136 for Make, each with its word under it.
func _fill_goal(row: Dictionary) -> void:
	var kind: String = LevelBook.goal_type(row)
	var value: int = LevelBook.goal_value(row)
	var goal_group: HBoxContainer = _goal_tile.get_node("Top") as HBoxContainer
	_clear(goal_group)
	if kind == LevelBook.GOAL_MAKE:
		var creature: ResultCreature = ResultCreature.new()
		creature.name = "Creature"
		creature.body_side = UiTokens.CARD_GOAL_BODY
		creature.custom_minimum_size = Vector2.ONE * UiTokens.CARD_GOAL_BODY
		creature.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		goal_group.add_child(creature)
		creature.show_creature(value, _balance if _balance != null else Balance.load_default(), _textures)
		(_goal_tile.get_node("Word") as Label).text = "Make %s" % BookEntries.creature_name(value)
	else:
		goal_group.add_child(ResultKit.make_icon("Icon", GOAL_ICONS[kind], UiTokens.CARD_GOAL_ICON))
		goal_group.add_child(_number(str(value)))
		(_goal_tile.get_node("Word") as Label).text = "Score" if kind == LevelBook.GOAL_SCORE else "Survive"
	var drops_group: HBoxContainer = _drops_tile.get_node("Top") as HBoxContainer
	_clear(drops_group)
	drops_group.add_child(ResultKit.make_icon("Icon", DROPS_ICON, UiTokens.CARD_GOAL_ICON))
	drops_group.add_child(_number(str(int(row.get("drops_max", 0)))))
	(_drops_tile.get_node("Word") as Label).text = "Drops"


func _number(text: String) -> Label:
	var number: Label = ResultKit.make_label("Value", text, UiTokens.CARD_GOAL_FONT)
	number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return number


## The chips (7.4 item 3) and the first-time line. A level with no rule shows one calm
## "No rules" chip. A level with a timer always shows its Timer chip with the seconds.
func _fill_rules(row: Dictionary) -> void:
	_clear(_rules_row)
	var rules: Array[String] = LevelBook.rules(row)
	var chip_specs: Array[Array] = []
	for rule: String in rules:
		if not RULE_ICONS.has(rule):
			continue
		var words: String = str(RULE_WORDS[rule])
		if rule == ProgressStore.RULE_TIMER:
			words = "%s %s s" % [words, seconds_text(LevelBook.timer_s(row))]
		chip_specs.append([words, RULE_ICONS[rule], false])
	# The boons (m5 8.1): calm chips, after the hazards.
	for boon: String in boon_rules(row):
		chip_specs.append([str(BOON_WORDS[boon]), BOON_ICONS[boon], true])
		rules.append(boon)
	if chip_specs.is_empty():
		chip_specs.append([NO_RULES_WORDS, null, true])
	# 40 px words; when they would need a third line (8-5's seven chips), every chip of the
	# card is compact: 32 px words, the icon 48, 20 px sides (part 14: "the words shrink to
	# 32 before a third line is allowed"; at 32 with the full chip 8-5 still took three).
	var lines: int = _build_chips(chip_specs, false)
	if lines > 2:
		lines = _build_chips(chip_specs, true)
	_two_lines = lines >= 2
	_fill_explainer(row, rules)


## Builds the chips (compact or not) and returns how many lines of 856 they take, measured
## on the built chips as the flow wraps them (16 apart).
func _build_chips(specs: Array[Array], compact: bool) -> int:
	for child: Node in _rules_row.get_children():
		_rules_row.remove_child(child)
		child.free()
	for spec: Array in specs:
		_rules_row.add_child(_chip(str(spec[0]), spec[1] as Texture2D, bool(spec[2]), UiTokens.CARD_CHIP_FONT_SMALL if compact else UiTokens.CARD_CHIP_FONT, compact))
	var lines: int = 1
	var used: float = 0.0
	for chip: Node in _rules_row.get_children():
		var width: float = (chip as Control).get_combined_minimum_size().x
		var needed: float = width if used == 0.0 else used + float(UiTokens.CARD_CHIP_GAP) + width
		if needed > UiTokens.MODAL_INNER and used > 0.0:
			lines += 1
			used = width
		else:
			used = needed
	return lines


## The first-time line: the newest unseen rule's (at most one), two lines at most; one line
## (shrinking by 2 to 30) under two lines of chips.
func _fill_explainer(row: Dictionary, rules: Array[String]) -> void:
	_explainer_rule = ""
	for rule: String in rules:
		if not _store.is_rule_seen(rule):
			_explainer_rule = rule
	_explainer.visible = _explainer_rule != ""
	if _explainer_rule == "":
		_explainer.text = ""
		return
	var line: String = str(BOON_EXPLAINERS[_explainer_rule]) if BOON_EXPLAINERS.has(_explainer_rule) else str(EXPLAINERS[_explainer_rule])
	_explainer.text = line % seconds_text(LevelBook.timer_s(row)) if _explainer_rule == ProgressStore.RULE_TIMER else line
	var font_size: int = UiTokens.CARD_EXPLAINER_FONT
	if _two_lines:
		_explainer.autowrap_mode = TextServer.AUTOWRAP_OFF
		font_size = ResultKit.fit_font(_explainer, _explainer.text, UiTokens.CARD_EXPLAINER_FONT, UiTokens.CARD_EXPLAINER_FONT_MIN, UiTokens.MODAL_INNER)
	else:
		_explainer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_explainer.add_theme_font_size_override("font_size", font_size)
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


## A timer's seconds as the chips write them ("12", "7.5").
static func seconds_text(value: float) -> String:
	return str(int(value)) if is_equal_approx(value, roundf(value)) else "%.1f" % value


static func _seconds(value: float) -> String:
	return seconds_text(value)


## A chip (7.4 item 3): `rule_chip` (a hazard) or `rule_chip_calm`, 96 tall, the icon 56 and
## the words navy as one group on the plate's text line (y 44); compact: the icon 48, 20 px
## sides.
func _chip(words: String, icon: Texture2D, calm: bool, font_size: int, compact: bool = false) -> PanelContainer:
	var chip: PanelContainer = PanelContainer.new()
	chip.name = "Chip"
	chip.custom_minimum_size = Vector2(0.0, UiTokens.CARD_CHIP_HEIGHT)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.set_meta("plate", "rule_chip_calm" if calm else "rule_chip")
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = CHIP_CALM_ART if calm else CHIP_ART
	style.texture_margin_left = UiTokens.CARD_CHIP_MARGINS.x
	style.texture_margin_top = UiTokens.CARD_CHIP_MARGINS.y
	style.texture_margin_right = UiTokens.CARD_CHIP_MARGINS.z
	style.texture_margin_bottom = UiTokens.CARD_CHIP_MARGINS.w
	var side: float = UiTokens.CARD_CHIP_SIDE_SMALL if compact else UiTokens.CARD_CHIP_SIDE
	style.content_margin_left = side
	style.content_margin_right = side
	style.content_margin_top = 0.0
	style.content_margin_bottom = UiTokens.CARD_CHIP_HEIGHT - UiTokens.CARD_CHIP_TEXT_Y * 2.0
	chip.add_theme_stylebox_override("panel", style)
	var inner: HBoxContainer = HBoxContainer.new()
	inner.name = "Group"
	inner.add_theme_constant_override("separation", UiTokens.CARD_CHIP_ICON_GAP_SMALL if compact else UiTokens.CARD_CHIP_ICON_GAP)
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(inner)
	if icon != null:
		inner.add_child(ResultKit.make_icon("Icon", icon, float(UiTokens.CARD_CHIP_ICON_SMALL if compact else UiTokens.CARD_CHIP_ICON)))
	var label: Label = ResultKit.make_label("Words", words, font_size)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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


func first_clear_row() -> Control:
	return _first_clear_row


func start_button() -> Button:
	return _start


func back_button() -> Button:
	return _back


## The panel (952 x `panel_height()` on S_bot).
func panel() -> Control:
	return %Panel as Control


func banner() -> TitleBanner:
	return %Banner as TitleBanner


func tier_text() -> String:
	return _tier_label.text


func tier_label() -> Label:
	return _tier_label


func level_text() -> String:
	return banner().title


func goal_tile() -> Control:
	return _goal_tile


func drops_tile() -> Control:
	return _drops_tile


## The goal and drops tiles' numbers, in order (Make shows its picture and no number).
func goal_texts() -> Array[String]:
	var texts: Array[String] = []
	for tile: NinePatchRect in [_goal_tile, _drops_tile]:
		var number: Label = tile.get_node_or_null("Top/Value") as Label
		if number != null and not number.is_queued_for_deletion():
			texts.append(number.text)
	return texts


## The goal tile's creature (Make), or null.
func goal_creature() -> ResultCreature:
	for child: Node in _goal_tile.get_node("Top").get_children():
		if child is ResultCreature and not child.is_queued_for_deletion():
			return child as ResultCreature
	return null


func chip_words() -> Array[String]:
	var words: Array[String] = []
	for chip: Node in chips():
		words.append((chip.find_child("Words", true, false) as Label).text)
	return words


func chips() -> Array[Node]:
	var list: Array[Node] = []
	for chip: Node in _rules_row.get_children():
		if not chip.is_queued_for_deletion():
			list.append(chip)
	return list


## True when the chips take two lines (7.4's second table).
func chips_two_lines() -> bool:
	return _two_lines


func rules_row() -> Control:
	return _rules_row


func explainer_text() -> String:
	return _explainer.text if _explainer.visible else ""


func explainer_label() -> Label:
	return _explainer


## The rule the explainer is about ("" when none is shown).
func explainer_rule() -> String:
	return _explainer_rule


func stars() -> LevelStars:
	return _stars
