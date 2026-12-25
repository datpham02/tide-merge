class_name LevelMapScreen
extends UiScreen
## The level map (m3-design.md 7.2): a full screen opened by the menu's Levels button
## (a screen like the Shop: no game, no clock, no log line). A top bar with the star
## total ("n / 3 × level_count()", 120 with the M5 data), the tier panels scrolling
## vertically with tier 1 at the bottom and the last tier (8, m5 2.1) at the top (the
## climb goes up), the Climb | Events tabs and Back at the bottom, always visible.
##
## It only reads: levels from `LevelBook`, progress from `ProgressStore`. It writes
## nothing but the Events "seen" flag. A tap on an open or cleared node emits
## `level_chosen(id)` (the owner opens the start card); a tap on a locked node shakes it
## and does nothing. Back is `back_pressed`; `UiRoot` routes Android Back to it (7.7).
##
## On opening the list scrolls so that the first uncleared level is centred in the
## lower half (`LEVEL_SCROLL_FOCUS` of the list height).
##
## Once the daily challenge is open (12.1, `Daily`), the **Today** card is pinned under
## the top bar (Board 2026-12-07): it stays fixed while the tier list scrolls below it,
## and the list starts under it. Its Play emits `daily_play_pressed(id)`; the flow owner
## starts the daily.
##
## Phase 4 (phase4-screens.md 7.1; SOU-249): a full screen over Home's water
## (`DeepBackdrop`, the rays drifting as on Home; no `OceanBackground`). From S_top: the
## `title_ribbon` "Levels" / "Events" in a 560 x 120 box at cx - 500 and the total pill
## (`hud_pill` 400 x 96, `star` 48 or `icon_events` 48 + "0 / 120" 44 navy) ending at
## cx + 500; the Today card 952 x 150 at S_top + 144; the list 952 wide from S_top + 144
## (S_top + 318 with the card) to S_bot - 320; the tabs (`LevelsTab`, 468 x 136, 16 apart)
## at S_bot - 296; Back (`button_back` 952 x 136) on S_bot. The selected tab is the gold
## `tab_plate_on`, the other the blue `tab_plate`, both words 52 navy (Board: never white
## on light blue); the locked Events tab shows `state_lock` before its word and shakes its
## face (its rectangle never moves); the "new" mark is Home's `badge_alert` 48 inside the
## Events tab. "Clear 3-5 to open" (38 navy on a `hud_pill` plate, SOU-273) shows 16 above
## the tabs, and the list ends 16 above it while it shows. A tab change swaps the plates
## at once and cross-fades the list in 0.15 s (a cut under Reduce Motion). While hidden nothing runs: the rays stop, the fade and the shake end.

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
const PANEL_SCENE: PackedScene = preload("res://scenes/ui/levels/tier_panel.tscn")
const RIBBON_ART: Texture2D = preload("res://assets/ui/art/phase2/title_ribbon.png")
const PILL_ART: Texture2D = preload("res://assets/ui/art/phase4/hud_pill.png")
const STAR_ICON: Texture2D = preload("res://assets/ui/art/star.svg")
const EVENTS_ICON: Texture2D = preload("res://assets/ui/art/phase4/icon_events.png")
const BADGE_ART: Texture2D = preload("res://assets/ui/art/home/badge_alert.png")
const TAB_WIDTH: int = 468
const TAB_HEIGHT: int = 136
const TAB_GAP: int = 16
const NEW_DOT: int = 48
const SCROLL_SETTLE_FRAMES: int = 6

var _store: ProgressStore = null
var _book: LevelBook = null

var _backdrop: DeepBackdrop = null
var _layout: Control = null
var _header: Control = null
var _ribbon: TextureRect = null
var _title: Label = null
var _pill: NinePatchRect = null
var _pill_group: HBoxContainer = null
var _star_icon: TextureRect = null
var _star_label: Label = null
var _scroll: ScrollContainer = null
var _drag: DragScroll = null
var _content: VBoxContainer = null
var _back: HomeArtButton = null
var _panels: Array[TierPanel] = []
var _today: TodayCard = null
var _nodes: Dictionary = {}
var _settle_frames: int = 0
var _tab: Tab = Tab.CLIMB
var _events: EventsPanel = null
var _tab_strip: HBoxContainer = null
var _climb_tab: LevelsTab = null
var _events_tab: LevelsTab = null
var _events_dot: TextureRect = null
var _lock_line: Label = null
var _lock_plate: NinePatchRect = null
var _fade: Tween = null
var _reduce_motion: bool = false


func _ready() -> void:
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
	_reduce_motion = CurrentView.system_reduce_motion()
	_tab = Tab.CLIMB
	refresh()
	# Opening shows the list at once (no cross-fade).
	var opening: bool = not visible
	show_tab(tab)
	if opening:
		_end_fade()
	if tab == Tab.EVENTS and _tab != Tab.EVENTS:
		_tab = Tab.CLIMB
	_show_lock_reason(false)
	super.open()
	_backdrop.set_reduce_motion(_reduce_motion)
	_queue_scroll()


## Every tween ends (the rays stop with the screen, the fade and the tab shake end).
func close() -> void:
	_end_fade()
	_events_tab.stop_shake()
	super.close()


## Reduce Motion: the rays stand still and a tab change is a cut.
func set_reduce_motion(on: bool) -> void:
	_reduce_motion = on
	_backdrop.set_reduce_motion(on)


# --- Build ---------------------------------------------------------------------------------

func _build() -> void:
	_backdrop = %Backdrop as DeepBackdrop
	_layout = %Layout as Control
	_header = Control.new()
	_header.name = "Header"
	_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layout.add_child(_header)
	_ribbon = ResultKit.make_icon("Title", RIBBON_ART, 0.0)
	_ribbon.custom_minimum_size = Vector2.ZERO
	_ribbon.stretch_mode = TextureRect.STRETCH_SCALE
	_header.add_child(_ribbon)
	_title = Label.new()
	_title.name = "TitleText"
	_title.text = "Levels"
	_title.theme_type_variation = &"TitleLabel"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_theme_constant_override("shadow_offset_y", 0)
	_ribbon.add_child(_title)
	_pill = NinePatchRect.new()
	_pill.name = "StarPill"
	_pill.texture = PILL_ART
	_pill.patch_margin_left = int(UiTokens.HUD_PILL_MARGINS.x)
	_pill.patch_margin_top = int(UiTokens.HUD_PILL_MARGINS.y)
	_pill.patch_margin_right = int(UiTokens.HUD_PILL_MARGINS.z)
	_pill.patch_margin_bottom = int(UiTokens.HUD_PILL_MARGINS.w)
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_child(_pill)
	_pill_group = ResultKit.make_group("Group", UiTokens.HUD_NUMBER_ICON_GAP)
	_pill.add_child(_pill_group)
	_star_icon = ResultKit.make_icon("Icon", STAR_ICON, float(UiTokens.LEVELS_PILL_ICON))
	_pill_group.add_child(_star_icon)
	# No literal maximum (m5 7.4): `refresh()` writes "n / 3 × level_count()".
	_star_label = ResultKit.make_label("StarTotal", "0 / %d" % _star_max() if _book != null else "", UiTokens.LEVELS_PILL_FONT)
	_pill_group.add_child(_star_label)
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# No bar: the 952 panels keep the list's whole width; a finger scrolls (as Settings).
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_layout.add_child(_scroll)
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
	_events = EVENTS_PANEL_SCENE.instantiate() as EventsPanel
	_events.name = "EventsPanel"
	_events.visible = false
	_events.map_chosen.connect(func(map_id: String) -> void: map_chosen.emit(map_id))
	_layout.add_child(_events)
	_build_tab_strip()
	_back = HomeArtButton.new()
	_back.name = "BackButton"
	_back.text = "Back"
	_back.normal_art = ResultKit.BACK_ART
	_back.pressed_art = ResultKit.BACK_PRESSED_ART
	_back.art_margins = UiTokens.BACK_PLATE_MARGINS
	_back.content_margins = UiTokens.BACK_PLATE_CONTENT
	_back.custom_minimum_size = Vector2(132.0, UiTokens.SETTINGS_BACK.y)
	_back.add_theme_font_size_override("font_size", UiTokens.SETTINGS_BACK_FONT)
	_back.add_theme_color_override("font_color", UiTokens.NAVY)
	_back.add_theme_constant_override("outline_size", 0)
	_back.set_meta("plate", "button_back")
	_back.pressed.connect(func() -> void: back_pressed.emit())
	_layout.add_child(_back)
	_layout.resized.connect(_apply_layout)
	_apply_layout()


## "Clear 3-5 to open" on the water above the strip, then the Climb | Events strip (two
## 468 x 136 tabs, directly above Back so it is in thumb reach, m5 6.3).
func _build_tab_strip() -> void:
	_lock_plate = NinePatchRect.new()
	_lock_plate.name = "EventsLockPlate"
	_lock_plate.texture = PILL_ART
	_lock_plate.patch_margin_left = int(UiTokens.HUD_PILL_MARGINS.x)
	_lock_plate.patch_margin_top = int(UiTokens.HUD_PILL_MARGINS.y)
	_lock_plate.patch_margin_right = int(UiTokens.HUD_PILL_MARGINS.z)
	_lock_plate.patch_margin_bottom = int(UiTokens.HUD_PILL_MARGINS.w)
	_lock_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lock_plate.visible = false
	_layout.add_child(_lock_plate)
	_lock_line = ResultKit.make_label("EventsLockLine", "", UiTokens.LEVELS_LOCK_LINE_FONT, UiTokens.NAVY)
	_lock_line.visible = false
	_lock_plate.add_child(_lock_line)
	_tab_strip = HBoxContainer.new()
	_tab_strip.name = "TabStrip"
	_tab_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	_tab_strip.add_theme_constant_override("separation", TAB_GAP)
	_layout.add_child(_tab_strip)
	_climb_tab = _tab_button("ClimbTab", "Climb")
	_climb_tab.pressed.connect(func() -> void: show_tab(Tab.CLIMB))
	_events_tab = _tab_button("EventsTab", "Events")
	_events_tab.pressed.connect(_on_events_tab_pressed)
	_events_dot = ResultKit.make_icon("NewDot", BADGE_ART, float(NEW_DOT))
	# Right-anchored offsets: a `position` set after a right anchor lands off screen.
	_events_dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	var inset: float = UiTokens.LEVELS_TAB_BADGE_INSET
	_events_dot.offset_left = -inset - float(NEW_DOT) * 0.5
	_events_dot.offset_right = -inset + float(NEW_DOT) * 0.5
	_events_dot.offset_top = inset - float(NEW_DOT) * 0.5
	_events_dot.offset_bottom = inset + float(NEW_DOT) * 0.5
	_events_dot.visible = false
	_events_tab.add_child(_events_dot)
	_style_tabs()


func _tab_button(button_name: String, words: String) -> LevelsTab:
	var button: LevelsTab = LevelsTab.new()
	button.name = button_name
	button.setup(words)
	_tab_strip.add_child(button)
	# `UiRoot` wires the press scale of every button already in its tree.
	return button


## The active tab is the gold `tab_plate_on`, the other the blue `tab_plate` (7.1 item 5).
func _style_tabs() -> void:
	_climb_tab.set_selected(_tab == Tab.CLIMB)
	_events_tab.set_selected(_tab == Tab.EVENTS)
	var locked: bool = _store != null and not _store.events_unlocked()
	_events_tab.set_locked(locked)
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
	_show_lock_reason(false)
	var on_events: bool = tab == Tab.EVENTS
	_scroll.visible = not on_events
	_events.visible = on_events
	if _today != null:
		_today.visible = not on_events
	_title.text = "Events" if on_events else "Levels"
	_star_icon.texture = EVENTS_ICON if on_events else STAR_ICON
	if on_events and _store != null:
		if _store.mark_events_seen():
			_store.save()
		_events.queue_scroll()
	_refresh_count()
	_style_tabs()
	_apply_layout()
	if on_events:
		_queue_scroll()
	if changed:
		_cross_fade(_events if on_events else _scroll)
		tab_changed.emit(tab)
	return true


func current_tab() -> Tab:
	return _tab


func _on_events_tab_pressed() -> void:
	show_tab(Tab.EVENTS)


## A locked tab shakes its face for `LEVEL_SHAKE_S` and the line "Clear 3-5 to open" shows.
func _show_locked_reason() -> void:
	var level_name: String = Balance.load_default().get_string("event_unlock_level")
	_lock_line.text = "Clear %s to open" % level_name
	_show_lock_reason(true)
	_events_tab.shake()


## Shows or hides the locked reason's plate; the list makes room for it (SOU-273).
func _show_lock_reason(shown: bool) -> void:
	_lock_plate.visible = shown
	_lock_line.visible = shown
	_apply_layout()


## The list that comes in fades from 0 to 1 in 0.15 s (part 8); a cut under Reduce Motion.
func _cross_fade(list: Control) -> void:
	_end_fade()
	if _reduce_motion or not is_visible_in_tree():
		return
	list.modulate.a = 0.0
	_fade = create_tween()
	_fade.tween_property(list, "modulate:a", 1.0, UiTokens.LEVELS_TAB_FADE_S)


func _end_fade() -> void:
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_fade = null
	_scroll.modulate.a = 1.0
	_events.modulate.a = 1.0


## True while the list cross-fades (tests).
func is_fading() -> bool:
	return _fade != null and _fade.is_valid()


## The header count: "n / 120" stars on Climb, "n / 12" maps cleared on Events.
func _refresh_count() -> void:
	if _store == null or _book == null:
		return
	if _tab == Tab.EVENTS:
		_star_label.text = "%d / %d" % [_store.events_cleared_count(), _book.map_ids().size()]
	else:
		_star_label.text = "%d / %d" % [_store.total_stars(), _star_max()]
	_place_pill()


# --- Layout (7.1) --------------------------------------------------------------------------

## The rectangles of 7.1 in the layout's coordinates (y 0 is S_top, the layout's height is
## S_bot - S_top) for a layout of `width` x `height`, with or without the Today card. By
## name: header, title, pill, today, list, lock_line, tabs, back.
static func layout_rects(width: float, height: float, with_today: bool) -> Dictionary:
	var cx: float = width * 0.5
	var left: float = cx - UiTokens.SETTINGS_PANEL_WIDTH * 0.5
	var list_top: float = UiTokens.LEVELS_LIST_TOP
	if with_today:
		list_top += UiTokens.LEVELS_TODAY_HEIGHT + UiTokens.LEVELS_TODAY_GAP
	var tabs_top: float = height - UiTokens.LEVELS_TABS_TOP
	var bar: float = UiTokens.LEVELS_TOP_BAR
	var pill: Vector2 = UiTokens.LEVELS_PILL
	return {
		"header": Rect2(cx - UiTokens.SETTINGS_TITLE_LEFT_FROM_CX, 0.0, UiTokens.SETTINGS_TITLE_LEFT_FROM_CX * 2.0, bar),
		"title": Rect2(cx - UiTokens.SETTINGS_TITLE_LEFT_FROM_CX, 0.0, UiTokens.SETTINGS_TITLE_BOX.x, UiTokens.SETTINGS_TITLE_BOX.y),
		"pill": Rect2(cx + UiTokens.SETTINGS_TITLE_LEFT_FROM_CX - pill.x, (bar - pill.y) * 0.5, pill.x, pill.y),
		"today": Rect2(left, UiTokens.LEVELS_LIST_TOP, UiTokens.SETTINGS_PANEL_WIDTH, UiTokens.LEVELS_TODAY_HEIGHT),
		"list": Rect2(left, list_top, UiTokens.SETTINGS_PANEL_WIDTH, height - UiTokens.LEVELS_LIST_BOTTOM - list_top),
		"lock_line": Rect2(left, tabs_top - UiTokens.LEVELS_LOCK_LINE_GAP - UiTokens.LEVELS_PILL.y, UiTokens.SETTINGS_PANEL_WIDTH, UiTokens.LEVELS_PILL.y),
		"tabs": Rect2(left, tabs_top, UiTokens.SETTINGS_PANEL_WIDTH, UiTokens.LEVELS_TAB.y),
		"back": Rect2(left, height - UiTokens.SETTINGS_BACK.y, UiTokens.SETTINGS_BACK.x, UiTokens.SETTINGS_BACK.y),
	}


func _apply_layout() -> void:
	if _layout == null or _layout.size.x < 1.0:
		return
	var with_today: bool = _today != null and _tab == Tab.CLIMB
	var rects: Dictionary = layout_rects(_layout.size.x, _layout.size.y, with_today)
	var header: Rect2 = rects["header"] as Rect2
	ResultKit.place(_header, header)
	var title: Rect2 = rects["title"] as Rect2
	_place_title(Rect2(title.position - header.position, title.size))
	var pill: Rect2 = rects["pill"] as Rect2
	ResultKit.place(_pill, Rect2(pill.position - header.position, pill.size))
	_place_pill()
	if _today != null:
		ResultKit.place(_today, rects["today"] as Rect2)
	var list: Rect2 = rects["list"] as Rect2
	var lock: Rect2 = rects["lock_line"] as Rect2
	if _lock_plate.visible:
		# The list ends 16 above the reason's plate: no node under it at any scroll.
		list.size.y = minf(list.size.y, lock.position.y - UiTokens.LEVELS_LOCK_LINE_GAP - list.position.y)
	ResultKit.place(_scroll, list)
	ResultKit.place(_events, layout_rects(_layout.size.x, _layout.size.y, false)["list"] as Rect2)
	_place_lock_plate(lock)
	ResultKit.place(_tab_strip, rects["tabs"] as Rect2)
	ResultKit.place(_back, rects["back"] as Rect2)


## The reason's plate: as wide as its words plus LEVELS_LOCK_LINE_PAD at each end (never
## wider than the band), centred in `band`; the words centred on the pill's face.
func _place_lock_plate(band: Rect2) -> void:
	var font: Font = _lock_line.get_theme_font("font")
	var words: float = font.get_string_size(_lock_line.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, UiTokens.LEVELS_LOCK_LINE_FONT).x
	var width: float = minf(ceilf(words) + UiTokens.LEVELS_LOCK_LINE_PAD * 2.0, band.size.x)
	ResultKit.place(_lock_plate, Rect2(band.get_center().x - width * 0.5, band.position.y, width, band.size.y))
	var face: float = UiTokens.LEVELS_PILL_TEXT_Y
	ResultKit.place_label(_lock_line, Rect2(0.0, face - band.size.y * 0.5, width, band.size.y))


## The pill's group (icon 48 + the count 44, 16 apart) centred on the pill's face.
func _place_pill() -> void:
	if _pill == null:
		return
	ResultKit.refresh_group(_pill_group, Rect2(0.0, UiTokens.LEVELS_PILL_TEXT_Y - UiTokens.LEVELS_PILL.y * 0.5, UiTokens.LEVELS_PILL.x, UiTokens.LEVELS_PILL.y))


## The ribbon as on Settings, the Shop and the Skins screen: aspect kept in its 560 x 120
## box, left-aligned; the title between the two stars with 14 px to each, 46 shrinking in
## steps of 2 (the Board's rule on SOU-231), placed again after its font size changed.
func _place_title(box: Rect2) -> void:
	var file: Vector2 = AquariumTokens.RIBBON_FILE
	var factor: float = minf(box.size.x / file.x, box.size.y / file.y)
	var drawn: Vector2 = file * factor
	_ribbon.position = Vector2(box.position.x, box.position.y + (box.size.y - drawn.y) * 0.5)
	_ribbon.size = drawn
	var left: float = AquariumTokens.RIBBON_STAR_LEFT_END * factor + AquariumTokens.TITLE_STAR_GAP
	var right: float = AquariumTokens.RIBBON_STAR_RIGHT_START * factor - AquariumTokens.TITLE_STAR_GAP
	var outline: float = float(AquariumTokens.TITLE_OUTLINE)
	var band: float = right - left - outline
	var font: Font = _title.get_theme_font("font")
	var font_size: int = AquariumTokens.TITLE_FONT
	while font_size > AquariumTokens.TITLE_FONT_MIN and font.get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x > band:
		font_size -= 2
	_title.add_theme_font_size_override("font_size", font_size)
	_title.add_theme_constant_override("outline_size", AquariumTokens.TITLE_OUTLINE)
	_title.reset_size()
	var words: Vector2 = _title.get_combined_minimum_size()
	var width: float = font.get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x + outline
	_title.size = Vector2(maxf(width, words.x), words.y)
	_title.position = Vector2((left + right - _title.size.x) * 0.5, AquariumTokens.RIBBON_TEXT_Y * factor - words.y * 0.5)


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
	_apply_layout()
	_queue_scroll()


## The Today card (7.1 item 3, 12.1): pinned between the top bar and the list while the
## daily is open, for the level of today's date; gone while it is closed.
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


func climb_tab_button() -> LevelsTab:
	return _climb_tab


func events_tab_button() -> LevelsTab:
	return _events_tab


func tab_strip() -> Control:
	return _tab_strip


func events_dot_visible() -> bool:
	return _events_dot.visible


func events_dot() -> Control:
	return _events_dot


func lock_line_text() -> String:
	return _lock_line.text if _lock_line.visible else ""


func lock_line() -> Label:
	return _lock_line


## The plate the reason is drawn on (SOU-273).
func lock_plate() -> Control:
	return _lock_plate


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


# --- Reading the screen (tests, UiRoot, the render tool) -----------------------------------

func scroll() -> ScrollContainer:
	return _scroll


func scroll_drag() -> DragScroll:
	return _drag


## The top bar (the ribbon's box and the pill), S_top to S_top + 120.
func header() -> Control:
	return _header


func title_ribbon() -> TextureRect:
	return _ribbon


func title_label() -> Label:
	return _title


func total_pill() -> Control:
	return _pill


func total_icon() -> TextureRect:
	return _star_icon


func backdrop() -> DeepBackdrop:
	return _backdrop


func back_button() -> Button:
	return _back


func panels() -> Array[TierPanel]:
	return _panels


func node_for(level_id: String) -> LevelNode:
	return _nodes.get(level_id) as LevelNode


func star_total_text() -> String:
	return _star_label.text


func star_total_label() -> Label:
	return _star_label


func title_text() -> String:
	return _title.text


## S_top and S_bot in this screen's coordinates.
func s_top() -> float:
	return _layout.position.y + (_safe as Control).position.y


func s_bot() -> float:
	return s_top() + _layout.size.y
