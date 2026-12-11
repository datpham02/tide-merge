class_name LevelMapScreen
extends UiScreen
## The level map (m3-design.md 7.2): a full screen opened by the menu's Levels button
## (a screen like the Shop: no game, no clock, no log line). A header with the star
## total ("n / 3 × level_count()", 120 with the M5 data), the tier panels scrolling
## vertically with tier 1 at the bottom and the last tier (8, m5 2.1) at the top (the
## climb goes up), and Back at the bottom, always visible.
##
## It only reads: levels from `LevelBook`, progress from `ProgressStore`. It writes
## nothing. A tap on an open or cleared node emits `level_chosen(id)` (the owner opens
## the start card); a tap on a locked node shakes it and does nothing. Back is
## `back_pressed`; `UiRoot` routes Android Back to it (7.7).
##
## On opening the list scrolls so that the first uncleared level is centred in the
## lower half (`LEVEL_SCROLL_FOCUS` of the list height).
##
## Once the daily challenge is open (12.1, `Daily`), the **Today** card is pinned under
## the header (Board 2026-12-07): it stays fixed at the top of the screen while the tier
## list scrolls below it, and the list starts under it (under the header while the card
## is not shown). It holds the day's level and Play, or "Cleared today" with the reward. Its Play emits `daily_play_pressed(id)`; the flow owner
## starts the daily.

signal level_chosen(level_id: String)
signal back_pressed
signal daily_play_pressed(level_id: String)
## A tap on an Event Map node (m5 6.3); the owner opens the start card.
signal map_chosen(map_id: String)
## The tab changed (user tap or `show_tab`).
signal tab_changed(tab: Tab)

## The two tabs of the Levels screen (m5 6.3). The screen opens on Climb.
enum Tab { CLIMB, EVENTS }

const EVENTS_PANEL_SCENE: PackedScene = preload("res://scenes/ui/levels/events_panel.tscn")
const LOCK_ICON: Texture2D = preload("res://assets/ui/icons/m2/lock.svg")
const TAB_WIDTH: int = 468
const TAB_HEIGHT: int = 136
const TAB_GAP: int = 16
const NEW_DOT: int = 28
const SECONDARY_BUTTON: PackedScene = preload("res://scenes/ui/components/secondary_button.tscn")
const PANEL_SCENE: PackedScene = preload("res://scenes/ui/levels/tier_panel.tscn")
const STAR_ICON: Texture2D = preload("res://assets/ui/art/star.svg")
const SCROLL_SETTLE_FRAMES: int = 6

var _store: ProgressStore = null
var _book: LevelBook = null

var _layout: VBoxContainer = null
var _header: HBoxContainer = null
var _title: Label = null
var _star_label: Label = null
var _scroll: ScrollContainer = null
var _drag: DragScroll = null
var _content: VBoxContainer = null
var _back: Button = null
var _panels: Array[TierPanel] = []
var _today: TodayCard = null
var _nodes: Dictionary = {}
var _settle_frames: int = 0
var _tab: Tab = Tab.CLIMB
var _events: EventsPanel = null
var _tab_strip: HBoxContainer = null
var _climb_tab: Button = null
var _events_tab: Button = null
var _events_dot: Panel = null
var _lock_line: Label = null
var _star_icon: TextureRect = null


func _ready() -> void:
	edge_bottom = UiTokens.SPACE_5
	_build()
	resized.connect(_queue_scroll)
	set_process(false)
	if _store != null:
		refresh()


## Binds the map to the progress and the levels it shows.
func setup(store: ProgressStore, book: LevelBook) -> void:
	_store = store
	_book = book
	if is_node_ready():
		refresh()


## Opens the map as it is now, scrolled to the first uncleared level.
func open() -> void:
	open_on(Tab.CLIMB)


## Opens on `tab` (m5 6.3: Climb by default, Events when coming back from a map).
## Events falls back to Climb while it is locked.
func open_on(tab: Tab) -> void:
	_tab = Tab.CLIMB
	refresh()
	show_tab(tab)
	if tab == Tab.EVENTS and _tab != Tab.EVENTS:
		_tab = Tab.CLIMB
	super.open()
	_queue_scroll()


# --- Build ---------------------------------------------------------------------------------

func _build() -> void:
	var layout: VBoxContainer = %Layout as VBoxContainer
	_layout = layout
	layout.add_theme_constant_override("separation", UiTokens.SPACE_3)
	var header: HBoxContainer = HBoxContainer.new()
	_header = header
	header.name = "Header"
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", UiTokens.SPACE_3)
	layout.add_child(header)
	_title = Label.new()
	_title.name = "Title"
	_title.text = "Levels"
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", UiTokens.LEVEL_MAP_HEADER_FONT)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_title)
	var pill: PanelContainer = PanelContainer.new()
	pill.name = "StarPill"
	pill.theme_type_variation = &"HudPanel"
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(pill)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", UiTokens.SPACE_1)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(row)
	var star: TextureRect = TextureRect.new()
	_star_icon = star
	star.texture = STAR_ICON
	star.custom_minimum_size = Vector2.ONE * float(UiTokens.ICON_S)
	star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(star)
	_star_label = Label.new()
	_star_label.name = "StarTotal"
	_star_label.theme_type_variation = &"SectionLabel"
	_star_label.add_theme_color_override("font_color", UiTokens.NAVY)
	# No literal maximum (m5 7.4): `refresh()` writes "n / 3 × level_count()".
	_star_label.text = "0 / %d" % _star_max() if _book != null else ""
	_star_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_star_label)
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.name = "Tiers"
	_content.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_content.add_theme_constant_override("separation", UiTokens.LEVEL_PANEL_GAP)
	_scroll.add_child(_content)
	# Finger drag scrolling (SOU-219): 1:1 under the finger and a glide per drawn
	# frame (the engine's own fling steps on physics ticks and stutters on 90 and
	# 120 Hz phones). A swipe that starts on a node scrolls; a tap still opens it.
	_scroll.scroll_deadzone = DragScroll.TAP_DEADZONE
	_drag = DragScroll.attach(_scroll)
	_events =EVENTS_PANEL_SCENE.instantiate() as EventsPanel
	_events.name = "EventsPanel"
	_events.visible = false
	_events.map_chosen.connect(func(map_id: String) -> void: map_chosen.emit(map_id))
	layout.add_child(_events)
	_build_tab_strip(layout)
	_back = SECONDARY_BUTTON.instantiate() as Button
	_back.name = "BackButton"
	_back.text = "Back"
	_back.custom_minimum_size = Vector2(0.0, float(UiTokens.LEVEL_BACK_HEIGHT))
	_back.pressed.connect(func() -> void: back_pressed.emit())
	layout.add_child(_back)


## "Clear 3-5 to open" under the tab strip's reason, then the Climb | Events strip
## (two 468 x 136 buttons, directly above Back so it is in thumb reach, m5 6.3).
func _build_tab_strip(layout: VBoxContainer) -> void:
	_lock_line = Label.new()
	_lock_line.name = "EventsLockLine"
	_lock_line.theme_type_variation = &"CaptionLabel"
	_lock_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lock_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lock_line.visible = false
	layout.add_child(_lock_line)
	_tab_strip = HBoxContainer.new()
	_tab_strip.name = "TabStrip"
	_tab_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	_tab_strip.add_theme_constant_override("separation", TAB_GAP)
	layout.add_child(_tab_strip)
	_climb_tab = _tab_button("ClimbTab", "Climb")
	_climb_tab.pressed.connect(func() -> void: show_tab(Tab.CLIMB))
	_events_tab = _tab_button("EventsTab", "Events")
	_events_tab.pressed.connect(_on_events_tab_pressed)
	_events_dot = Panel.new()
	_events_dot.name = "NewDot"
	_events_dot.custom_minimum_size = Vector2.ONE * float(NEW_DOT)
	_events_dot.size = Vector2.ONE * float(NEW_DOT)
	# Right-anchored offsets: a `position` set after a right anchor lands off screen.
	_events_dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_events_dot.offset_left = -float(NEW_DOT) - 20.0
	_events_dot.offset_right = -20.0
	_events_dot.offset_top = 14.0
	_events_dot.offset_bottom = 14.0 + float(NEW_DOT)
	_events_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dot_style: StyleBoxFlat = StyleBoxFlat.new()
	dot_style.bg_color = UiTokens.GOLD
	dot_style.set_border_width_all(UiTokens.BORDER_THIN)
	dot_style.border_color = UiTokens.NAVY
	dot_style.set_corner_radius_all(UiTokens.RADIUS_PILL)
	_events_dot.add_theme_stylebox_override("panel", dot_style)
	_events_dot.visible = false
	_events_tab.add_child(_events_dot)
	_style_tabs()


func _tab_button(button_name: String, words: String) -> Button:
	var button: Button = Button.new()
	button.name = button_name
	button.text = words
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(float(TAB_WIDTH), float(TAB_HEIGHT))
	button.add_theme_font_size_override("font_size", UiTokens.LEVEL_NAME_FONT)
	_tab_strip.add_child(button)
	# `UiRoot` wires the press scale of every button already in its tree.
	return button


## The active tab is a filled gold plate, the other a glass button (m5 6.3).
func _style_tabs() -> void:
	_climb_tab.theme_type_variation = &"PrimaryButton" if _tab == Tab.CLIMB else &"SecondaryButton"
	_events_tab.theme_type_variation = &"PrimaryButton" if _tab == Tab.EVENTS else &"SecondaryButton"
	_climb_tab.add_theme_font_size_override("font_size", UiTokens.LEVEL_NAME_FONT)
	_events_tab.add_theme_font_size_override("font_size", UiTokens.LEVEL_NAME_FONT)
	var locked: bool = _store != null and not _store.events_unlocked()
	_events_tab.icon = LOCK_ICON if locked else null
	_events_tab.accessibility_name = "Events, locked" if locked else "Events"
	_events_dot.visible = _store != null and _store.has_new_events()


## Switches tab. Events while locked shakes the tab and shows the reason instead.
## Returns false when the switch did not happen.
func show_tab(tab: Tab) -> bool:
	if tab == Tab.EVENTS and (_store == null or not _store.events_unlocked()):
		_show_locked_reason()
		return false
	var changed: bool = tab != _tab
	_tab = tab
	_lock_line.visible = false
	var on_events: bool = tab == Tab.EVENTS
	_scroll.visible = not on_events
	_events.visible = on_events
	if _today != null:
		_today.visible = not on_events
	_title.text = "Events" if on_events else "Levels"
	_star_icon.visible = not on_events
	if on_events and _store != null:
		if _store.mark_events_seen():
			_store.save()
		_events.queue_scroll()
	_refresh_count()
	_style_tabs()
	if on_events:
		_queue_scroll()
	if changed:
		tab_changed.emit(tab)
	return true


func current_tab() -> Tab:
	return _tab


func _on_events_tab_pressed() -> void:
	show_tab(Tab.EVENTS)


## A locked tab shakes for `LEVEL_SHAKE_S` and the line "Clear 3-5 to open" shows.
func _show_locked_reason() -> void:
	var level_name: String = Balance.load_default().get_string("event_unlock_level")
	_lock_line.text = "Clear %s to open" % level_name
	_lock_line.visible = true
	var tween: Tween = create_tween()
	var step: float = UiTokens.LEVEL_SHAKE_S / 4.0
	tween.tween_property(_events_tab, "position:x", UiTokens.LEVEL_SHAKE_PX, step)
	tween.tween_property(_events_tab, "position:x", -UiTokens.LEVEL_SHAKE_PX, step * 2.0)
	tween.tween_property(_events_tab, "position:x", 0.0, step)


## The header count: "n / 120" stars on Climb, "n / 12" maps cleared on Events.
func _refresh_count() -> void:
	if _store == null or _book == null:
		return
	if _tab == Tab.EVENTS:
		_star_label.text = "%d / %d" % [_store.events_cleared_count(), _book.map_ids().size()]
	else:
		_star_label.text = "%d / %d" % [_store.total_stars(), _star_max()]


# --- Data ----------------------------------------------------------------------------------

## Draws every tier panel again from the book and the saved progress.
func refresh() -> void:
	if _store == null or _book == null or _content == null:
		return
	for panel: TierPanel in _panels:
		_content.remove_child(panel)
		panel.queue_free()
	_panels.clear()
	_nodes.clear()
	_refresh_today()
	_events.setup(_store, _book)
	_events.refresh()
	_refresh_count()
	_style_tabs()
	if _today != null:
		_today.visible = _tab == Tab.CLIMB
	var unlocked_index: int = clampi(_store.unlocked, 1, maxi(_book.level_count(), 1))
	var next_id: String = current_level_id()
	# The top tier first (tier 8 with the M5 data): the climb goes up.
	for tier: int in range(_book.tier_count(), 0, -1):
		var panel: TierPanel = PANEL_SCENE.instantiate() as TierPanel
		panel.name = "Tier%d" % tier
		_content.add_child(panel)
		var first_index: int = (tier - 1) * _book.per_tier() + 1
		panel.build(tier, _book.tier_name(tier), _tier_rules(tier), first_index > unlocked_index)
		_panels.append(panel)
		for number: int in range(1, _book.per_tier() + 1):
			var id: String = "%d-%d" % [tier, number]
			var index: int = first_index + number - 1
			var state: LevelNode.State = LevelNode.state_for(index, _store.is_cleared(id), unlocked_index)
			var node: LevelNode = panel.add_node(id, number, number == _book.per_tier(), state, id == next_id, _store.stars_mask(id))
			if node == null:
				continue
			node.pressed.connect(_on_node_pressed.bind(node))
			_nodes[id] = node
	_drag.stop()
	DragScroll.pass_drag(_content)
	_queue_scroll()


## The Today card (7.2, 12.1): pinned between the header and the list while the daily
## is open, for the level of today's date; gone while it is closed.
func _refresh_today() -> void:
	if _today != null:
		_layout.remove_child(_today)
		_today.queue_free()
		_today = null
	var date: String = Daily.today()
	var id: String = Daily.level_for(_book, _store, date)
	if id.is_empty():
		return
	_today = TodayCard.new()
	_today.play_pressed.connect(func(level_id: String) -> void: daily_play_pressed.emit(level_id))
	_today.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_layout.add_child(_today)
	_layout.move_child(_today, _header.get_index() + 1)
	var balance: Balance = Balance.load_default()
	_today.show_daily(id, _book.level(id), Daily.is_cleared_on(_store, date), balance.get_int("daily_clear_coins"), balance)


## The Today card, or null while the daily is closed.
func today_card() -> TodayCard:
	return _today


## Stars the climb can give: three per level.
func _star_max() -> int:
	return 3 * _book.level_count()


## The rule ids a tier uses: the union over its levels, in the order of the five icons.
func _tier_rules(tier: int) -> Array[String]:
	var used: Dictionary = {}
	for id: String in _book.tier_ids(tier):
		for rule: String in LevelBook.rules(_book.level(id)):
			used[rule] = true
	var rules: Array[String] = []
	for rule: String in ProgressStore.RULES:
		if used.has(rule) and TierPanel.RULE_ICONS.has(rule):
			rules.append(rule)
	return rules


## The first open level that is not cleared (the one the list scrolls to and whose ring
## pulses); the last level when the whole climb is cleared.
func current_level_id() -> String:
	if _store == null or _book == null:
		return ""
	return _book.id_at(clampi(_store.unlocked, 1, maxi(_book.level_count(), 1)))


## The Events panel (tests).
func events_panel() -> EventsPanel:
	return _events


func climb_tab_button() -> Button:
	return _climb_tab


func events_tab_button() -> Button:
	return _events_tab


func tab_strip() -> Control:
	return _tab_strip


func events_dot_visible() -> bool:
	return _events_dot.visible


func lock_line_text() -> String:
	return _lock_line.text if _lock_line.visible else ""


func _on_node_pressed(node: LevelNode) -> void:
	if node.state == LevelNode.State.LOCKED:
		node.shake()
		return
	level_chosen.emit(node.level_id)


# --- Scrolling -----------------------------------------------------------------------------

## The containers lay the panels out over a few frames, so the target is applied again
## for `SCROLL_SETTLE_FRAMES` frames after opening or refreshing; a finger drag that
## starts that early wins (the list stays under the finger).
func _queue_scroll() -> void:
	_settle_frames = SCROLL_SETTLE_FRAMES
	set_process(true)


func _process(_delta: float) -> void:
	if _drag.is_dragging() or _drag.is_gliding():
		_settle_frames = 0
	if _settle_frames <= 0 or not is_visible_in_tree():
		set_process(false)
		return
	_settle_frames -= 1
	if _scroll.size.y >= 1.0 and _content.size.y >= 1.0:
		scroll_to_current()


## Scrolls so that the current level's node is centred at `LEVEL_SCROLL_FOCUS` of the list.
func scroll_to_current() -> void:
	var node: LevelNode = _nodes.get(current_level_id()) as LevelNode
	if node == null:
		return
	var centre: float = node.global_position.y - _content.global_position.y + node.size.y * 0.5
	_scroll.scroll_vertical = maxi(int(centre - _scroll.size.y * UiTokens.LEVEL_SCROLL_FOCUS), 0)


# --- Reading the screen (tests, UiRoot) ----------------------------------------------------

func scroll() -> ScrollContainer:
	return _scroll


func scroll_drag() -> DragScroll:
	return _drag


func header() -> Control:
	return _header


func back_button() -> Button:
	return _back


func panels() -> Array[TierPanel]:
	return _panels


func node_for(level_id: String) -> LevelNode:
	return _nodes.get(level_id) as LevelNode


func star_total_text() -> String:
	return _star_label.text


func title_text() -> String:
	return _title.text
