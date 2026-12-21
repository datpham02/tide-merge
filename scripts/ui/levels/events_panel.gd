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

##
## Phase 4 (phase4-screens.md 7.3; SOU-249): each band is a `tier_panel` plate, its
## difficulty dots Phase 3's `pip_on`; the nodes `node_open` / `node_cleared` with "01" to
## "12" (one size, at most 58 % of the coin's face); no stars, no finale ring, no path.
## The bands are centred in the list when they are shorter than it.

const NODE_SCENE: PackedScene = preload("res://scenes/ui/levels/level_node.tscn")
const PIP_ART: Texture2D = preload("res://assets/ui/art/phase3/pip_on.png")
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
	# As the Climb list: no bar, the 952 panels keep the whole width; a finger scrolls.
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_deadzone = DragScroll.TAP_DEADZONE
	_content = VBoxContainer.new()
	_content.name = "Bands"
	_content.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# Board (SOU-249 render): on a tall screen the three bands are centred in the list, not
	# left at its top over an empty half (the list fills the scroll when shorter than it).
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.alignment = BoxContainer.ALIGNMENT_CENTER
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
			node.number_label().text = "%02d" % (index + 1)
			node.pressed.connect(func() -> void: map_chosen.emit(id))
			_nodes[id] = node
	_size_numbers()
	_drag.stop()
	DragScroll.pass_drag(_content)
	queue_scroll()


## Board (SOU-249 render): two digits at the node's 68 filled the coin to its ring. Every
## coin's number takes one size, the largest at which the widest number is at most
## EVENT_NUMBER_SHARE of the cream face.
func _size_numbers() -> void:
	var room: float = UiTokens.LEVEL_NODE_FACE * UiTokens.EVENT_NUMBER_SHARE
	var font_size: int = UiTokens.LEVEL_NODE_FONT
	for node: LevelNode in _nodes.values():
		var label: Label = node.number_label()
		font_size = mini(font_size, ResultKit.fit_font(label, label.text, UiTokens.LEVEL_NODE_FONT, UiTokens.EVENT_NUMBER_FONT_MIN, room))
	for node: LevelNode in _nodes.values():
		node.number_label().add_theme_font_size_override("font_size", font_size)


## The size of the coins' numbers (tests and the render tool).
func number_font_size() -> int:
	for node: LevelNode in _nodes.values():
		return node.number_label().get_theme_font_size("font_size")
	return 0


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


## A band panel (7.3): `tier_panel` with a 24 inset; the header 72 tall (the band name 56
## navy at the left, band-number `pip_on` dots 28 at the right), 40, one row of four nodes.
## 24 + 72 + 40 + 136 + 24 = 296 (the art README's band panel).
func _band_panel(band_number: int) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "Band%d" % band_number
	panel.custom_minimum_size.x = float(UiTokens.LEVEL_PANEL_WIDTH)
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = TierPanel.PANEL_ART
	style.texture_margin_left = UiTokens.TIER_PANEL_MARGINS.x
	style.texture_margin_top = UiTokens.TIER_PANEL_MARGINS.y
	style.texture_margin_right = UiTokens.TIER_PANEL_MARGINS.z
	style.texture_margin_bottom = UiTokens.TIER_PANEL_MARGINS.w
	style.set_content_margin_all(0.0)
	panel.add_theme_stylebox_override("panel", style)
	var margin: MarginContainer = MarginContainer.new()
	margin.name = "Margin"
	margin.mouse_filter = Control.MOUSE_FILTER_PASS
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, UiTokens.BAND_PANEL_INSET)
	panel.add_child(margin)
	var body: VBoxContainer = VBoxContainer.new()
	body.name = "Body"
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_theme_constant_override("separation", UiTokens.BAND_HEADER_GAP)
	margin.add_child(body)
	var head: HBoxContainer = HBoxContainer.new()
	head.name = "Head"
	head.custom_minimum_size.y = UiTokens.BAND_HEADER
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", UiTokens.SPACE_3)
	body.add_child(head)
	var title: Label = ResultKit.make_label("BandName", str(_book.band_names.get(band_number, "Band %d" % band_number)), UiTokens.TIER_NAME_FONT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	var dots: HBoxContainer = HBoxContainer.new()
	dots.name = "Dots"
	dots.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dots.add_theme_constant_override("separation", UiTokens.BAND_PIP_GAP)
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(dots)
	for _i: int in band_number:
		dots.add_child(ResultKit.make_icon("Pip", PIP_ART, float(UiTokens.BAND_PIP)))
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Row"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", UiTokens.LEVEL_NODE_GAP)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_child(row)
	return panel


# --- Reading the panel (tests, the Levels screen) --------------------------------------------

func bands() -> Array[PanelContainer]:
	return _bands


## The column of bands (centred in the list when shorter than it).
func bands_column() -> Control:
	return _content


func scroll_drag() -> DragScroll:
	return _drag


func node_for(map_id: String) -> LevelNode:
	return _nodes.get(map_id) as LevelNode


func band_name_text(band: PanelContainer) -> String:
	return (band.get_node("Margin/Body/Head/BandName") as Label).text


func band_dot_count(band: PanelContainer) -> int:
	return band.get_node("Margin/Body/Head/Dots").get_child_count()
