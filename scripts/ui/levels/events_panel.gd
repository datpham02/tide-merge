class_name EventsPanel
extends ScrollContainer
## The Events tab of the Levels screen (m5-design.md 6.3): three band panels (band 1,
## Lagoon, at the bottom; band 3, Riptide, at the top), each 952 px wide with the band
## name, one to three difficulty dots and four 136 px map nodes in one row. A node has
## two states only, open or cleared (no star slots, no lock: all 12 maps open at once).
##
## It only draws what it is given and reads `ProgressStore` and `LevelBook`. A tap on
## a node emits `map_chosen(id)`; the Levels screen owns the rest. Scrolls on opening
## so the first uncleared map is centred at `LEVEL_SCROLL_FOCUS` of the list.

signal map_chosen(map_id: String)

const NODE_SCENE: PackedScene = preload("res://scenes/ui/levels/level_node.tscn")
const PAD: int = 12
const DOT_SIZE: int = 28
const SETTLE_FRAMES: int = 6

var _store: ProgressStore = null
var _book: LevelBook = null
var _content: VBoxContainer = null
var _bands: Array[PanelContainer] = []
var _nodes: Dictionary = {}
var _settle: int = 0
## Finger drag scrolling (SOU-219), as on the Climb list.
var _drag: DragScroll = null


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_deadzone = DragScroll.TAP_DEADZONE
	_content = VBoxContainer.new()
	_content.name = "Bands"
	_content.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_content.add_theme_constant_override("separation", UiTokens.LEVEL_PANEL_GAP)
	add_child(_content)
	_drag = DragScroll.attach(self)
	set_process(false)


func setup(store: ProgressStore, book: LevelBook) -> void:
	_store = store
	_book = book


## Draws the bands again from the book and the saved progress.
func refresh() -> void:
	if _store == null or _book == null:
		return
	for band: PanelContainer in _bands:
		_content.remove_child(band)
		band.queue_free()
	_bands.clear()
	_nodes.clear()
	var ids: Array[String] = _book.map_ids()
	var band_count: int = _book.band_of(maxi(ids.size(), 1))
	# Band 3 first: the list is drawn top-down and band 1 sits at the bottom.
	for band_number: int in range(band_count, 0, -1):
		var band: PanelContainer = _band_panel(band_number)
		_content.add_child(band)
		_bands.append(band)
		var row: HBoxContainer = band.get_node("Margin/Body/Row") as HBoxContainer
		for index: int in ids.size():
			if _book.band_of(index + 1) != band_number:
				continue
			var id: String = ids[index]
			var node: LevelNode = NODE_SCENE.instantiate() as LevelNode
			node.name = "Node%02d" % (index + 1)
			row.add_child(node)
			var state: LevelNode.State = LevelNode.State.CLEARED if _store.is_event_cleared(id) else LevelNode.State.OPEN
			node.setup(id, index + 1, false, state, id == current_map_id())
			node.accessibility_name = "%s, %s, %s" % [id, str(_book.map(id).get("name", "")), "cleared" if state == LevelNode.State.CLEARED else "open"]
			# A node shows its number "01" to "12" (m5 6.3).
			(node.get_node("Face/Number") as Label).text = "%02d" % (index + 1)
			node.pressed.connect(func() -> void: map_chosen.emit(id))
			_nodes[id] = node
	_drag.stop()
	DragScroll.pass_drag(_content)
	queue_scroll()


## The first map not cleared yet, the last map when all are cleared, "" without data.
func current_map_id() -> String:
	if _book == null or _store == null:
		return ""
	var ids: Array[String] = _book.map_ids()
	for id: String in ids:
		if not _store.is_event_cleared(id):
			return id
	return ids[ids.size() - 1] if not ids.is_empty() else ""


func queue_scroll() -> void:
	_settle = SETTLE_FRAMES
	set_process(true)


func _process(_delta: float) -> void:
	if _drag.is_dragging() or _drag.is_gliding():
		_settle = 0
	if _settle <= 0 or not is_visible_in_tree():
		set_process(false)
		return
	_settle -= 1
	if size.y >= 1.0 and _content.size.y >= 1.0:
		scroll_to_current()


func scroll_to_current() -> void:
	var node: LevelNode = _nodes.get(current_map_id()) as LevelNode
	if node == null:
		return
	var centre: float = node.global_position.y - _content.global_position.y + node.size.y * 0.5
	scroll_vertical = maxi(int(centre - size.y * UiTokens.LEVEL_SCROLL_FOCUS), 0)


func _band_panel(band_number: int) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "Band%d" % band_number
	panel.custom_minimum_size.x = float(UiTokens.LEVEL_PANEL_WIDTH)
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = UiTokens.SKY_LIGHT
	style.set_border_width_all(UiTokens.BORDER)
	style.border_color = UiTokens.NAVY
	style.set_corner_radius_all(UiTokens.RADIUS_M)
	style.shadow_color = UiTokens.SHADOW
	style.shadow_size = UiTokens.SHADOW_SOFT_SIZE
	style.shadow_offset = Vector2(0.0, float(UiTokens.SHADOW_OFFSET_Y))
	panel.add_theme_stylebox_override("panel", style)
	var margin: MarginContainer = MarginContainer.new()
	margin.name = "Margin"
	margin.mouse_filter = Control.MOUSE_FILTER_PASS
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, PAD * 2)
	panel.add_child(margin)
	var body: VBoxContainer = VBoxContainer.new()
	body.name = "Body"
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_theme_constant_override("separation", UiTokens.SPACE_3)
	margin.add_child(body)
	var head: HBoxContainer = HBoxContainer.new()
	head.name = "Head"
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", UiTokens.SPACE_3)
	body.add_child(head)
	var title: Label = Label.new()
	title.name = "BandName"
	title.text = str(_book.band_names.get(band_number, "Band %d" % band_number))
	title.theme_type_variation = &"SectionLabel"
	title.add_theme_font_size_override("font_size", UiTokens.LEVEL_NAME_FONT)
	title.add_theme_color_override("font_color", UiTokens.NAVY)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(title)
	var dots: HBoxContainer = HBoxContainer.new()
	dots.name = "Dots"
	dots.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dots.add_theme_constant_override("separation", UiTokens.SPACE_1)
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(dots)
	for _i: int in band_number:
		dots.add_child(_dot())
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Row"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", UiTokens.LEVEL_NODE_GAP)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_child(row)
	return panel


## One gold difficulty dot with the navy border.
func _dot() -> Control:
	var dot: Panel = Panel.new()
	dot.custom_minimum_size = Vector2.ONE * float(DOT_SIZE)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = UiTokens.GOLD
	style.set_border_width_all(UiTokens.BORDER_THIN)
	style.border_color = UiTokens.NAVY
	style.set_corner_radius_all(UiTokens.RADIUS_PILL)
	dot.add_theme_stylebox_override("panel", style)
	return dot


# --- Reading the panel (tests, the Levels screen) --------------------------------------------

func bands() -> Array[PanelContainer]:
	return _bands


func scroll_drag() -> DragScroll:
	return _drag


func node_for(map_id: String) -> LevelNode:
	return _nodes.get(map_id) as LevelNode


func band_name_text(band: PanelContainer) -> String:
	return (band.get_node("Margin/Body/Head/BandName") as Label).text


func band_dot_count(band: PanelContainer) -> int:
	return band.get_node("Margin/Body/Head/Dots").get_child_count()
