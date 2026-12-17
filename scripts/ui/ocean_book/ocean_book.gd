class_name OceanBookScreen
extends UiScreen
## The Ocean Book (docs/design/phase2-revamp/phase2-design.md 5 and 6; m2-design.md 4 and
## 8.4): a list of the 11 creatures as cards in chain order under a progress header, and
## a page for one creature. Opened from the menu's Book button by `UiRoot`, which also
## routes Back. The screen only reads the saved progress (`ProgressStore`: unlocked,
## date, count, seen) and the reward of each entry (`Economy.book_reward`); it writes one
## thing: an entry whose page is shown is marked seen, and the progress is saved when the
## book closes (10.1). It draws Home's deep water behind it (`DeepBackdrop`), so it covers
## the menu beneath it. It never starts a game or a clock.
##
## Back is one step per press: page to list (`step_back`), list to menu
## (`back_pressed`, which `UiRoot` answers by closing the book).
##
## Locked pages open too (4.1): the silhouette, "???", the size chip, the hint and the
## small reward. The arrows and a horizontal swipe go to the neighbour (locked ones
## included); the arrows are the complete control. The first and last page have one arrow
## dimmed.
##
## Layout (5.1, 5.2 and the Board's notes on the mock): everything is placed from S_top =
## T + 24 and S_bot = H - B - 56, centred on cx; sizes are `BookTokens`. The size group of
## a creature is derived from its number (`BookEntries.group_of`), never saved.
##
## Motion (6): the page sparkle when a page is seen for the first time, the gold shine of
## the header once per opening at 11 / 11, the page slide on a page change. None runs
## while the screen is hidden or under Reduce Motion; the rays are the backdrop's.

## Back from the list: leave the book (to the menu).
signal back_pressed
## A page is shown (opened from the list or reached by an arrow or a swipe).
signal page_shown(number: int)
## An entry was marked seen by showing its page.
signal entry_seen(number: int)

const BACK_ART: Texture2D = preload("res://assets/ui/art/phase2/button_back.png")
const BACK_ART_PRESSED: Texture2D = preload("res://assets/ui/art/phase2/button_back_pressed.png")
const PANEL_ART: Texture2D = preload("res://assets/ui/art/phase2/panel_cream.png")
const NOTE_ART: Texture2D = preload("res://assets/ui/art/phase2/book_note.png")
const TILE_ART: Texture2D = preload("res://assets/ui/art/phase2/book_stat_tile.png")
const SPARKLE_ART: Texture2D = preload("res://assets/ui/art/phase2/sparkle.png")
const OWNED_ICON: Texture2D = preload("res://assets/ui/art/phase2/state_owned.png")
const COIN_ICON: Texture2D = preload("res://assets/ui/icons/m2/coin_small.svg")
const STAGES: Array[Texture2D] = [
	preload("res://assets/ui/art/phase2/book_stage_small.png"),
	preload("res://assets/ui/art/phase2/book_stage_medium.png"),
	preload("res://assets/ui/art/phase2/book_stage_big.png"),
	preload("res://assets/ui/art/phase2/book_stage_giant.png"),
]
const LIST_TITLE: String = "Ocean Book"
const CAPTIONS: Array[String] = ["First reached", "Made", "Reward"]

enum View { LIST, PAGE }

@onready var _backdrop: DeepBackdrop = %Backdrop
@onready var _layout: Control = %Layout

var _economy: Economy = null
var _store: ProgressStore = null
var _balance: Balance = null
## The equipped creature set (m6 7.3), read each time the book opens.
var _textures: CreatureTextures = CreatureTextures.new()
var _view: View = View.LIST
var _page_size: int = 1
## An entry was marked seen since the last save.
var _dirty: bool = false
var _swipe_from: float = 0.0
var _swiping: bool = false
var _reduce_motion: bool = false
## The gold shine has not played yet in this opening of the book (6, milestone 2).
var _shine_due: bool = false

# List
var _list: Control = null
var _list_ribbon: BookRibbon = null
var _header: BookHeader = null
var _scroll: ScrollContainer = null
var _grid: GridContainer = null
var _cards: Array[BookCard] = []
var _drag: DragScroll = null
var _list_back: HomeArtButton = null
# Page
var _page: Control = null
var _page_ribbon: BookRibbon = null
var _panel: Panel = null
var _content: Control = null
var _stage: Control = null
var _stage_art: TextureRect = null
var _page_picture: BookPicture = null
var _size_chip: BookChip = null
var _note: TextureRect = null
var _fact_label: Label = null
var _tiles: Array[Panel] = []
var _tile_captions: Array[Label] = []
var _tile_values: Array[HBoxContainer] = []
var _tile_labels: Array[Label] = []
var _reward_check: TextureRect = null
var _reward_coin: TextureRect = null
var _sparkle_layer: Control = null
var _sparkles: Array[TextureRect] = []
var _sparkle_tween: Tween = null
var _slide_tween: Tween = null
var _nav: Control = null
var _prev_button: BookArrowButton = null
var _next_button: BookArrowButton = null
var _page_back: HomeArtButton = null
var _date_shown: String = ""
var _count_shown: String = ""
var _creature_radius: float = 0.0


func _ready() -> void:
	edge_top = BookTokens.EDGE_TOP
	edge_bottom = BookTokens.EDGE_BOTTOM
	_build_list()
	_build_page()
	_page.visible = false
	_layout.resized.connect(_apply_layout)
	_apply_layout()
	if _economy != null:
		refresh()


## Binds the book to the economy that holds the progress (and the rewards).
func setup(economy: Economy) -> void:
	_economy = economy
	_store = economy.store
	_balance = economy.balance
	_textures = SkinTextures.equipped(_store)
	if is_node_ready():
		refresh()


## The list first, as it is now. At 11 / 11 the header's shine plays once (6).
func open() -> void:
	_view = View.LIST
	_list.visible = true
	_page.visible = false
	_textures = SkinTextures.equipped(_store)
	_reduce_motion = CurrentView.system_reduce_motion()
	_backdrop.reduce_motion = _reduce_motion
	refresh()
	super.open()
	_apply_layout()
	_shine_due = _store != null and _header.is_gold()
	_play_shine_if_due()


## The shine plays once per opening of the book, on the list, at 11 / 11, with motion on.
func _play_shine_if_due() -> void:
	if not _shine_due or _reduce_motion or _view != View.LIST or not is_visible_in_tree():
		return
	_shine_due = false
	_header.play_shine()


## Closing the book saves what was marked seen (10.1: "when the book is closed"); every
## effect stops at once.
func close() -> void:
	save_if_dirty()
	_shine_due = false
	_stop_effects()
	_view = View.LIST
	_swiping = false
	super.close()


## Reduce Motion for this screen (the sparkles, the shine, the slide and the rays): the
## screen reads the system setting on opening; a check may set it after.
func set_reduce_motion(on: bool) -> void:
	_reduce_motion = on
	_backdrop.set_reduce_motion(on)
	if on:
		_stop_effects()
	else:
		_play_shine_if_due()


func _stop_effects() -> void:
	_header.stop_shine()
	_stop_sparkles()
	_stop_slide()


## Writes the progress when an entry was marked seen. Returns true if it wrote.
func save_if_dirty() -> bool:
	if not _dirty or _store == null:
		return false
	_dirty = false
	_store.save()
	return true


## Re-reads the progress: the header, every card, the page when it is shown.
func refresh() -> void:
	if _store == null or _cards.is_empty():
		return
	_header.show_progress(_store.unlocked_count(), _store.size_count())
	for card: BookCard in _cards:
		_refresh_card(card)
	if _view == View.PAGE:
		_render_page()


func _refresh_card(card: BookCard) -> void:
	var number: int = card.creature_size
	card.show_entry(number, _store.is_unlocked(number), _store.is_unlocked(number) and not _store.is_seen(number), _balance, _textures)


# --- Back ----------------------------------------------------------------------------------

## One step of Back: a page returns to the list, the list leaves the book
## (`back_pressed`). Always true: the press is taken.
func step_back() -> bool:
	if _view == View.PAGE:
		show_list()
		return true
	back_pressed.emit()
	return true


# --- Layout --------------------------------------------------------------------------------

## The rectangles of the list (5.1) in the layout's coordinates (y 0 is S_top, the
## layout's height is S_bot - S_top) for a layout of `width` x `height`. By name: ribbon,
## header, scroll, back.
static func list_rects(width: float, height: float) -> Dictionary:
	var cx: float = width * 0.5
	var left: float = cx - BookTokens.CONTENT_WIDTH * 0.5
	var room: float = height - BookTokens.GRID_BOTTOM_FROM_SBOT - BookTokens.GRID_TOP
	return {
		"ribbon": Rect2(cx - BookTokens.RIBBON_BOX.x * 0.5, 0.0, BookTokens.RIBBON_BOX.x, BookTokens.RIBBON_BOX.y),
		"header": Rect2(left, BookTokens.HEADER_TOP, BookTokens.HEADER_SIZE.x, BookTokens.HEADER_SIZE.y),
		"scroll": Rect2(left, BookTokens.GRID_TOP, BookTokens.CONTENT_WIDTH, clampf(room, BookTokens.CARD, BookTokens.GRID_MAX_HEIGHT)),
		"back": Rect2(left, height - BookTokens.BACK_HEIGHT, BookTokens.CONTENT_WIDTH, BookTokens.BACK_HEIGHT),
	}


## The rectangles of the page (5.2 with the Board's notes) in the layout's coordinates.
## The column inside the panel (pad, stage, gap, size chip, gap, note, gap, tiles, pad)
## grows from the spec's minimum (P 1050: stage 560, tiles 150) to the Board's maximum
## (stage 780 tall, tiles 190, gaps 36, 40 px margins), every part in step. Room left
## over the maximum, up to `REST_FILL_MAX`, is split above and below inside the panel;
## more than that and the panel ends 40 px under the tiles and is centred between the
## ribbon and the nav row. The stage keeps its art's aspect (never stretched). By name:
## ribbon, panel, stage, chip, note, tile0 to tile2, prev, back, next, nav.
static func page_rects(width: float, height: float) -> Dictionary:
	var cx: float = width * 0.5
	var left: float = cx - BookTokens.CONTENT_WIDTH * 0.5
	var room: float = height - BookTokens.PANEL_BOTTOM_FROM_SBOT - BookTokens.PANEL_TOP
	var low: float = column_height(0.0)
	var high: float = column_height(1.0)
	var grow: float = clampf((room - low) / (high - low), 0.0, 1.0)
	var pad: float = lerpf(BookTokens.PAD_MIN, BookTokens.PAD_MAX, grow)
	var stage_h: float = lerpf(BookTokens.STAGE_HEIGHT_MIN, BookTokens.STAGE_HEIGHT_MAX, grow)
	var stage_w: float = minf(stage_h * BookTokens.STAGE_FILE.x / BookTokens.STAGE_FILE.y, BookTokens.STAGE_WIDTH_MAX)
	stage_h = stage_w * BookTokens.STAGE_FILE.y / BookTokens.STAGE_FILE.x
	var gap_chip: float = lerpf(BookTokens.GAP_CHIP_MIN, BookTokens.GAP_MAX, grow)
	var gap_note: float = lerpf(BookTokens.GAP_NOTE_MIN, BookTokens.GAP_MAX, grow)
	var gap_tiles: float = lerpf(BookTokens.GAP_TILES_MIN, BookTokens.GAP_MAX, grow)
	var tile_h: float = lerpf(BookTokens.TILE_HEIGHT_MIN, BookTokens.TILE_HEIGHT_MAX, grow)
	var column: float = pad * 2.0 + stage_h + gap_chip + BookTokens.SIZE_CHIP.y + gap_note + BookTokens.NOTE_SIZE.y + gap_tiles + tile_h
	var panel_top: float = BookTokens.PANEL_TOP
	var panel_h: float = maxf(room, column)
	var top_pad: float = pad
	var rest: float = room - column
	if rest > BookTokens.REST_FILL_MAX:
		# Tall screens: the panel hugs the column and is centred between the ribbon and
		# the nav row.
		panel_h = column
		var band_top: float = BookTokens.RIBBON_BOX.y
		var band_bottom: float = height - BookTokens.ARROW
		panel_top = band_top + (band_bottom - band_top - panel_h) * 0.5
	elif rest > 0.0:
		top_pad += rest * 0.5
	var stage_top: float = panel_top + top_pad
	var chip_top: float = stage_top + stage_h + gap_chip
	var note_top: float = chip_top + BookTokens.SIZE_CHIP.y + gap_note
	var tiles_top: float = note_top + BookTokens.NOTE_SIZE.y + gap_tiles
	var nav_top: float = height - BookTokens.ARROW
	var rects: Dictionary = {
		"ribbon": Rect2(cx - BookTokens.RIBBON_BOX.x * 0.5, 0.0, BookTokens.RIBBON_BOX.x, BookTokens.RIBBON_BOX.y),
		"panel": Rect2(cx - BookTokens.PANEL_WIDTH * 0.5, panel_top, BookTokens.PANEL_WIDTH, panel_h),
		"stage": Rect2(cx - stage_w * 0.5, stage_top, stage_w, stage_h),
		"chip": Rect2(cx - BookTokens.SIZE_CHIP.x * 0.5, chip_top, BookTokens.SIZE_CHIP.x, BookTokens.SIZE_CHIP.y),
		"note": Rect2(cx - BookTokens.NOTE_SIZE.x * 0.5, note_top, BookTokens.NOTE_SIZE.x, BookTokens.NOTE_SIZE.y),
		"nav": Rect2(left, nav_top, BookTokens.CONTENT_WIDTH, BookTokens.ARROW),
		"prev": Rect2(left, nav_top, BookTokens.ARROW, BookTokens.ARROW),
		"back": Rect2(cx - BookTokens.PAGE_BACK_WIDTH * 0.5, nav_top, BookTokens.PAGE_BACK_WIDTH, BookTokens.ARROW),
		"next": Rect2(left + BookTokens.CONTENT_WIDTH - BookTokens.ARROW, nav_top, BookTokens.ARROW, BookTokens.ARROW),
	}
	for index: int in range(3):
		rects["tile%d" % index] = Rect2(left + (BookTokens.TILE_WIDTH + BookTokens.TILE_GAP) * float(index), tiles_top, BookTokens.TILE_WIDTH, tile_h)
	return rects


## The page column's height with every part at `grow` (0 the spec's minimum, 1 the
## Board's maximum).
static func column_height(grow: float) -> float:
	return lerpf(BookTokens.PAD_MIN, BookTokens.PAD_MAX, grow) * 2.0 \
			+ lerpf(BookTokens.STAGE_HEIGHT_MIN, BookTokens.STAGE_HEIGHT_MAX, grow) \
			+ lerpf(BookTokens.GAP_CHIP_MIN, BookTokens.GAP_MAX, grow) + BookTokens.SIZE_CHIP.y \
			+ lerpf(BookTokens.GAP_NOTE_MIN, BookTokens.GAP_MAX, grow) + BookTokens.NOTE_SIZE.y \
			+ lerpf(BookTokens.GAP_TILES_MIN, BookTokens.GAP_MAX, grow) \
			+ lerpf(BookTokens.TILE_HEIGHT_MIN, BookTokens.TILE_HEIGHT_MAX, grow)


func _apply_layout() -> void:
	if _layout == null or _list == null or _layout.size.x < 1.0:
		return
	var width: float = _layout.size.x
	var height: float = _layout.size.y
	_put(_list, Rect2(Vector2.ZERO, _layout.size))
	_put(_page, Rect2(Vector2.ZERO, _layout.size))
	var list: Dictionary = list_rects(width, height)
	_list_ribbon.show_title(LIST_TITLE, list["ribbon"] as Rect2)
	_header.position = (list["header"] as Rect2).position
	_put(_scroll, list["scroll"] as Rect2)
	_put(_list_back, list["back"] as Rect2)
	var page: Dictionary = page_rects(width, height)
	_page_ribbon.show_title(_page_ribbon.title(), page["ribbon"] as Rect2)
	_put(_panel, page["panel"] as Rect2)
	_content.position = Vector2(_content.position.x, 0.0)
	_content.size = _layout.size
	_put(_stage, page["stage"] as Rect2)
	_put(_size_chip, page["chip"] as Rect2)
	_size_chip.show_word(_size_chip.word(), BookTokens.SIZE_CHIP, UiTokens.CREAM, UiTokens.NAVY, 0, BookTokens.SIZE_CHIP_FONT, BookTokens.FACT_FONT_MIN - 8)
	_put(_note, page["note"] as Rect2)
	for index: int in range(3):
		_put(_tiles[index], page["tile%d" % index] as Rect2)
	_put(_nav, page["nav"] as Rect2)
	var nav_origin: Vector2 = (page["nav"] as Rect2).position
	for pair: Array in [[_prev_button, "prev"], [_page_back, "back"], [_next_button, "next"]]:
		var rect: Rect2 = page[pair[1]] as Rect2
		_put(pair[0] as Control, Rect2(rect.position - nav_origin, rect.size))
	_place_tiles()
	_place_creature()
	_sparkle_layer.position = _stage.position + _stage.size * 0.5


func _put(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


## S_top and S_bot in this screen's coordinates.
func s_top() -> float:
	return _layout.position.y + (_safe as Control).position.y


func s_bot() -> float:
	return s_top() + _layout.size.y


# --- List ------------------------------------------------------------------------------------

func show_list() -> void:
	var from_size: int = _page_size
	_stop_sparkles()
	_stop_slide()
	_view = View.LIST
	_swiping = false
	_page.visible = false
	_list.visible = true
	refresh()
	_scroll_to_card.call_deferred(from_size)


func _scroll_to_card(number: int) -> void:
	if number >= 1 and number <= _cards.size() and _scroll != null and is_instance_valid(_cards[number - 1]):
		_scroll.ensure_control_visible(_cards[number - 1])


func _build_list() -> void:
	_list = _layer("List")
	_list_ribbon = BookRibbon.new()
	_list_ribbon.name = "Banner"
	_list.add_child(_list_ribbon)
	_header = BookHeader.new()
	_list.add_child(_header)
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_list.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.name = "Grid"
	_grid.columns = BookTokens.COLUMNS
	_grid.add_theme_constant_override("h_separation", BookTokens.GAP)
	_grid.add_theme_constant_override("v_separation", BookTokens.GAP)
	_scroll.add_child(_grid)
	for number: int in range(1, BookEntries.count() + 1):
		var entry_card: BookCard = BookCard.new()
		entry_card.name = "Card%d" % number
		entry_card.creature_size = number
		entry_card.pressed.connect(show_page.bind(number))
		_grid.add_child(entry_card)
		_cards.append(entry_card)
	# Finger drag scrolling (SOU-219) for a full book on a short screen: a swipe on
	# the cards scrolls 1:1 and glides per drawn frame; a tap still opens a page.
	_scroll.scroll_deadzone = DragScroll.TAP_DEADZONE
	_drag = DragScroll.attach(_scroll)
	_list_back = _back_button("ListBack")
	_list.add_child(_list_back)


func _layer(layer_name: String) -> Control:
	var layer: Control = Control.new()
	layer.name = layer_name
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layout.add_child(layer)
	return layer


## Home's cream `button_back` (nine-patch 72 / 56 / 72 / 74), "Back" 64 px.
func _back_button(button_name: String) -> HomeArtButton:
	var button: HomeArtButton = HomeArtButton.new()
	button.name = button_name
	button.text = "Back"
	button.normal_art = BACK_ART
	button.pressed_art = BACK_ART_PRESSED
	button.art_margins = BookTokens.BUTTON_MARGINS
	button.content_margins = BookTokens.BUTTON_CONTENT
	button.custom_minimum_size = Vector2(BookTokens.ARROW, BookTokens.BACK_HEIGHT)
	button.add_theme_font_size_override("font_size", BookTokens.BACK_FONT)
	button.focus_mode = Control.FOCUS_ALL
	button.pressed.connect(step_back)
	return button


# --- Page ------------------------------------------------------------------------------------

## Shows the page of `number` (locked pages included) and marks the entry seen; the first
## time ever, the page sparkles (6). Does nothing for a size outside the book.
func show_page(number: int) -> void:
	if _store == null or not BookEntries.has(number):
		return
	# The list's shine and any page effect stop (at most 16 particles at a time); the
	# shine does not replay when the list shows again.
	_shine_due = false
	_header.stop_shine()
	_stop_sparkles()
	_page_size = number
	_view = View.PAGE
	_swiping = false
	_list.visible = false
	_page.visible = true
	var first_time: bool = false
	if _store.mark_seen(number):
		_dirty = true
		first_time = true
		entry_seen.emit(number)
		# The list's card follows at once (the "new" seal is gone when the list shows again).
		if _cards.size() >= number:
			_cards[number - 1].set_new(false)
	_render_page()
	if first_time and not _reduce_motion and is_visible_in_tree():
		_play_sparkles()
	page_shown.emit(number)


## The neighbour page: `step` -1 is the left arrow, +1 the right. Stops at the ends. The
## content slides in from the side the page comes from (6).
func go_page(step: int) -> void:
	if _view != View.PAGE:
		return
	var target: int = _page_size + step
	if BookEntries.has(target):
		show_page(target)
		_play_slide(step)


func _build_page() -> void:
	_page = _layer("Page")
	_page_ribbon = BookRibbon.new()
	_page_ribbon.name = "Banner"
	_page.add_child(_page_ribbon)
	_panel = Panel.new()
	_panel.name = "Panel"
	# The panel takes the swipes (5.2: swipe unchanged).
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", _nine_patch(PANEL_ART, BookTokens.PANEL_MARGINS))
	_panel.gui_input.connect(_on_swipe_input)
	_page.add_child(_panel)
	_content = Control.new()
	_content.name = "Content"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(_content)
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_stage)
	_stage_art = TextureRect.new()
	_stage_art.name = "Art"
	_stage_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stage_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_stage_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(_stage_art)
	_page_picture = BookPicture.new()
	_page_picture.name = "Picture"
	_stage.add_child(_page_picture)
	_size_chip = BookChip.new()
	_size_chip.name = "SizeChip"
	_content.add_child(_size_chip)
	_note = TextureRect.new()
	_note.name = "Note"
	_note.texture = NOTE_ART
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_note.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_content.add_child(_note)
	_fact_label = Label.new()
	_fact_label.name = "FactLabel"
	_fact_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fact_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fact_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fact_label.add_theme_color_override("font_color", UiTokens.NAVY)
	_plain_text(_fact_label)
	_note.add_child(_fact_label)
	for index: int in range(3):
		_build_tile(index)
	_sparkle_layer = Control.new()
	_sparkle_layer.name = "Sparkles"
	_sparkle_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_sparkle_layer)
	_nav = Control.new()
	_nav.name = "NavRow"
	_nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(_nav)
	_prev_button = BookArrowButton.new(-1)
	_prev_button.name = "PrevButton"
	_prev_button.pressed.connect(go_page.bind(-1))
	_nav.add_child(_prev_button)
	_page_back = _back_button("PageBack")
	_nav.add_child(_page_back)
	_next_button = BookArrowButton.new(1)
	_next_button.name = "NextButton"
	_next_button.pressed.connect(go_page.bind(1))
	_nav.add_child(_next_button)


func _nine_patch(texture: Texture2D, margins: Vector4) -> StyleBoxTexture:
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = texture
	style.texture_margin_left = margins.x
	style.texture_margin_top = margins.y
	style.texture_margin_right = margins.z
	style.texture_margin_bottom = margins.w
	return style


## Navy text on cream: no outline, no shadow.
func _plain_text(label: Label) -> void:
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_constant_override("shadow_offset_y", 0)
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.0))


## One stat tile (`book_stat_tile`, nine-patch 40 / 36 / 40 / 44): the caption above the
## value (a row: the check and the coin only on the Reward tile).
func _build_tile(index: int) -> void:
	var tile: Panel = Panel.new()
	tile.name = "Tile%d" % index
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_theme_stylebox_override("panel", _nine_patch(TILE_ART, BookTokens.TILE_MARGINS))
	_content.add_child(tile)
	_tiles.append(tile)
	var caption: Label = Label.new()
	caption.name = "Caption"
	caption.text = CAPTIONS[index]
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_color_override("font_color", UiTokens.NAVY)
	caption.add_theme_font_size_override("font_size", BookTokens.TILE_CAPTION_FONT)
	_plain_text(caption)
	tile.add_child(caption)
	_tile_captions.append(caption)
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Value"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", BookTokens.REWARD_GAP)
	tile.add_child(row)
	_tile_values.append(row)
	if index == 2:
		_reward_check = _row_icon("RewardCheck", OWNED_ICON, BookTokens.REWARD_CHECK)
		row.add_child(_reward_check)
		_reward_coin = _row_icon("RewardCoin", COIN_ICON, BookTokens.REWARD_COIN)
		row.add_child(_reward_coin)
	var value: Label = Label.new()
	value.name = ["DateLabel", "CountLabel", "RewardLabel"][index]
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	value.add_theme_color_override("font_color", UiTokens.NAVY)
	_plain_text(value)
	row.add_child(value)
	_tile_labels.append(value)


func _row_icon(icon_name: String, texture: Texture2D, side: float) -> TextureRect:
	var icon: TextureRect = TextureRect.new()
	icon.name = icon_name
	icon.texture = texture
	icon.custom_minimum_size = Vector2.ONE * side
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _render_page() -> void:
	var number: int = _page_size
	var unlocked: bool = _store.is_unlocked(number)
	_page_ribbon.show_title(BookEntries.shown_name(number, unlocked))
	_stage_art.texture = STAGES[BookEntries.group_of(number)]
	_page_picture.show_creature(number, _balance, _textures, BookTokens.PAGE_RADIUS_MAX, not unlocked)
	_place_creature()
	_size_chip.show_word(BookEntries.size_text(number), BookTokens.SIZE_CHIP, UiTokens.CREAM, UiTokens.NAVY, 0, BookTokens.SIZE_CHIP_FONT, BookTokens.FACT_FONT_MIN - 8)
	# A locked page shows one hint line, as today (Board).
	if unlocked:
		_fact_label.text = BookEntries.fact(number)
	else:
		_fact_label.text = BookEntries.hint(number, number > 1 and _store.is_unlocked(number - 1))
	_fit_fact()
	_date_shown = BookEntries.date_text(_store.unlock_date(number)) if unlocked else BookTokens.NO_VALUE
	_count_shown = BookEntries.times_text(_store.book_count(number)) if unlocked else BookTokens.NO_VALUE
	_tile_labels[0].text = _date_shown
	_tile_labels[1].text = _count_shown
	_tile_labels[2].text = "+%d" % _economy.book_reward(number)
	# Earned: the check before the coin; locked: the coins without it, a little faded, so
	# the player knows there is a reward.
	_reward_check.visible = unlocked
	_tile_values[2].modulate.a = 1.0 if unlocked else BookTokens.LOCKED_REWARD_ALPHA
	_place_tiles()
	_prev_button.set_enabled(number > 1)
	_next_button.set_enabled(number < BookEntries.count())


## The creature on the stage without its bubble (the art's mock): its body centred on
## the stage, its body at most 70 % of the stage's height (Board) and 90 % of its width,
## the picture radius at most 312 (5.2). Measured on the base picture's opaque rectangle.
func _place_creature() -> void:
	if _page_picture == null or _page_picture.layers() == null:
		return
	for layer_name: String in ["BubbleBack", "BubbleFront"]:
		var bubble: Node2D = _page_picture.layers().get_node_or_null(layer_name) as Node2D
		if bubble != null:
			bubble.visible = false
	var stage: Vector2 = _stage.size
	if stage.x < 1.0:
		stage = Vector2(BookTokens.STAGE_HEIGHT_MAX * BookTokens.STAGE_FILE.x / BookTokens.STAGE_FILE.y, BookTokens.STAGE_HEIGHT_MAX)
	var base: Sprite2D = _page_picture.base_sprite()
	var radius: float = BookTokens.PAGE_RADIUS_MAX
	var offset: Vector2 = Vector2.ZERO
	if base != null and base.texture != null:
		var body: Rect2 = MenuOceanLife.opaque_rect(base.texture)
		var bubble_radius: float = CreatureTextures.BUBBLE_RADIUS
		if body.size.y > 0.0 and body.size.x > 0.0:
			radius = minf(radius, BookTokens.CREATURE_HEIGHT_SHARE * stage.y * bubble_radius / body.size.y)
			radius = minf(radius, BookTokens.CREATURE_WIDTH_SHARE * stage.x * bubble_radius / body.size.x)
		var factor: float = radius / bubble_radius
		offset = (body.get_center() - base.texture.get_size() * 0.5) * factor
	_creature_radius = radius
	var factor_all: float = CreatureTextures.scale_for_radius(radius)
	for sprite: Node in _page_picture.layers().get_children():
		(sprite as Node2D).scale = Vector2.ONE * factor_all
	_page_picture.radius_px = radius
	_page_picture.position = -offset
	_page_picture.size = stage


## The fact (or hint) fills the note's text area: 42 px shrinking in steps of 2 to 34
## until it takes at most two lines. The label is placed again after its size changed.
func _fit_fact() -> void:
	var font: Font = _fact_label.get_theme_font("font")
	var area: Rect2 = BookTokens.NOTE_TEXT
	var fitted: int = BookTokens.FACT_FONT
	while fitted > BookTokens.FACT_FONT_MIN:
		var lines: int = roundi(font.get_multiline_string_size(_fact_label.text, HORIZONTAL_ALIGNMENT_LEFT, area.size.x, fitted).y / font.get_height(fitted))
		if lines <= BookTokens.FACT_MAX_LINES:
			break
		fitted -= 2
	_fact_label.add_theme_font_size_override("font_size", fitted)
	# The height from the font at the area's width (the label's own minimum size follows
	# its width only after the next layout pass).
	var height: float = maxf(area.size.y, font.get_multiline_string_size(_fact_label.text, HORIZONTAL_ALIGNMENT_LEFT, area.size.x, fitted).y)
	_fact_label.custom_minimum_size = Vector2(0.0, height)
	# The first resize may clamp to a minimum shaped at the old width (and cached): the
	# width is set first, the minimum recomputed at it, then the height.
	_fact_label.size = Vector2(area.size.x, height)
	_fact_label.update_minimum_size()
	_fact_label.size = Vector2(area.size.x, height)
	_fact_label.position = Vector2(area.position.x, area.get_center().y - height * 0.5)


## The tiles' caption and value rows centred on their lines (a share of the tile's
## height); the value shrinks to fit the tile. Placed again after the texts changed.
func _place_tiles() -> void:
	for index: int in range(_tiles.size()):
		var tile: Panel = _tiles[index]
		var room: float = tile.size.x - BookTokens.TILE_TEXT_PAD * 2.0
		var caption: Label = _tile_captions[index]
		caption.reset_size()
		var words: Vector2 = caption.get_combined_minimum_size()
		caption.size = words
		caption.position = Vector2((tile.size.x - words.x) * 0.5, tile.size.y * BookTokens.TILE_CAPTION_Y - words.y * 0.5)
		var label: Label = _tile_labels[index]
		var font: Font = label.get_theme_font("font")
		var icons: float = 0.0
		if index == 2:
			icons = BookTokens.REWARD_COIN + float(BookTokens.REWARD_GAP)
			if _reward_check != null and _reward_check.visible:
				icons += BookTokens.REWARD_CHECK + float(BookTokens.REWARD_GAP)
		var fitted: int = BookTokens.TILE_VALUE_FONT
		while fitted > BookTokens.TILE_FONT_MIN and icons + font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > room:
			fitted -= 2
		label.add_theme_font_size_override("font_size", fitted)
		var row: HBoxContainer = _tile_values[index]
		row.reset_size()
		var group: Vector2 = row.get_combined_minimum_size()
		row.size = group
		row.position = Vector2((tile.size.x - group.x) * 0.5, tile.size.y * BookTokens.TILE_VALUE_Y - group.y * 0.5)


## A horizontal drag of at least `BOOK_SWIPE_MIN_PX` changes the page: left goes to
## the next page, right to the previous one.
func _on_swipe_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT or _view != View.PAGE:
		return
	if button.pressed:
		_swipe_from = button.position.x
		_swiping = true
		return
	if not _swiping:
		return
	_swiping = false
	var travelled: float = button.position.x - _swipe_from
	if absf(travelled) >= UiTokens.BOOK_SWIPE_MIN_PX:
		go_page(1 if travelled < 0.0 else -1)


# --- Motion (6) ------------------------------------------------------------------------------

## Milestone 1: 12 sparkles leave the stage's centre at 12 evenly spaced angles, travel
## 220 px in 0.7 s (ease-out) while fading 1 to 0; freed at the end. Input is never
## blocked.
func _play_sparkles() -> void:
	_stop_sparkles()
	_sparkle_layer.position = _stage.position + _stage.size * 0.5
	_sparkle_tween = create_tween().set_parallel(true)
	for index: int in range(BookTokens.PAGE_SPARKLES):
		var sparkle: TextureRect = TextureRect.new()
		sparkle.name = "PageSparkle%d" % index
		sparkle.texture = SPARKLE_ART
		sparkle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sparkle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sparkle.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sparkle.size = Vector2.ONE * BookTokens.SPARKLE
		sparkle.pivot_offset = sparkle.size * 0.5
		var share: float = float(index % 3) / 2.0
		sparkle.scale = Vector2.ONE * lerpf(BookTokens.PAGE_SPARKLE_SCALE_MIN, BookTokens.PAGE_SPARKLE_SCALE_MAX, share)
		sparkle.position = -sparkle.size * 0.5
		sparkle.set_meta("particle", true)
		_sparkle_layer.add_child(sparkle)
		_sparkles.append(sparkle)
		var angle: float = TAU * float(index) / float(BookTokens.PAGE_SPARKLES)
		var end: Vector2 = sparkle.position + Vector2.from_angle(angle) * BookTokens.PAGE_SPARKLE_TRAVEL
		_sparkle_tween.tween_property(sparkle, "position", end, BookTokens.PAGE_SPARKLE_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_sparkle_tween.tween_property(sparkle, "modulate:a", 0.0, BookTokens.PAGE_SPARKLE_S)
	_sparkle_tween.tween_callback(_stop_sparkles).set_delay(BookTokens.PAGE_SPARKLE_S)


func _stop_sparkles() -> void:
	if _sparkle_tween != null and _sparkle_tween.is_valid():
		_sparkle_tween.kill()
	_sparkle_tween = null
	for sparkle: TextureRect in _sparkles:
		if is_instance_valid(sparkle):
			_sparkle_layer.remove_child(sparkle)
			sparkle.queue_free()
	_sparkles.clear()


## A page change: the stage, chip, note and tiles slide 40 px from the side the page
## comes from (next: from the right) and fade in over 0.16 s, ease-out; a change during
## a change restarts it. Reduce Motion: a cut.
func _play_slide(step: int) -> void:
	_stop_slide()
	if _reduce_motion or not is_visible_in_tree():
		return
	_content.position.x = BookTokens.SLIDE_PX * float(signi(step))
	_content.modulate.a = 0.0
	_slide_tween = create_tween().set_parallel(true)
	_slide_tween.tween_property(_content, "position:x", 0.0, BookTokens.SLIDE_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slide_tween.tween_property(_content, "modulate:a", 1.0, BookTokens.SLIDE_S).set_ease(Tween.EASE_OUT)


func _stop_slide() -> void:
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()
	_slide_tween = null
	if _content != null:
		_content.position.x = 0.0
		_content.modulate.a = 1.0


# --- Reading the screen (tests, UiRoot) ------------------------------------------------------

func is_list_shown() -> bool:
	return is_open() and _view == View.LIST


func is_page_shown() -> bool:
	return is_open() and _view == View.PAGE


func is_dirty() -> bool:
	return _dirty


func page_size() -> int:
	return _page_size


func progress_text() -> String:
	return _header.count_text()


func cards() -> Array[BookCard]:
	return _cards


func card_at(number: int) -> BookCard:
	return _cards[number - 1]


func grid() -> GridContainer:
	return _grid


func scroll() -> ScrollContainer:
	return _scroll


func scroll_drag() -> DragScroll:
	return _drag


## The list's layer (its ribbon is the child "Banner").
func list_panel() -> Control:
	return _list


## The page's layer (its ribbon is the child "Banner").
func page_panel() -> Control:
	return _page


func list_back_button() -> Button:
	return _list_back


func page_back_button() -> Button:
	return _page_back


func prev_button() -> BookArrowButton:
	return _prev_button


func next_button() -> BookArrowButton:
	return _next_button


func page_picture() -> BookPicture:
	return _page_picture


func page_name() -> String:
	return _page_ribbon.title()


func size_text() -> String:
	return _size_chip.word()


func fact_text() -> String:
	return _fact_label.text


func fact_label() -> Label:
	return _fact_label


## The value of the "First reached" tile ("5 Dec 2026"; "---" while locked).
func date_text() -> String:
	return _date_shown


## The value of the "Made" tile ("63 times"; "---" while locked).
func count_text() -> String:
	return _count_shown


## The date is shown (not "---").
func date_visible() -> bool:
	return _date_shown != BookTokens.NO_VALUE


func count_visible() -> bool:
	return _count_shown != BookTokens.NO_VALUE


func reward_text() -> String:
	return _tile_labels[2].text


func reward_check_visible() -> bool:
	return _reward_check.visible


## The page's swipe area (the cream panel).
func swipe_area() -> Control:
	return _panel


func backdrop() -> DeepBackdrop:
	return _backdrop


func header() -> BookHeader:
	return _header


func list_ribbon() -> BookRibbon:
	return _list_ribbon


func page_ribbon() -> BookRibbon:
	return _page_ribbon


func page_content() -> Control:
	return _content


func stage() -> Control:
	return _stage


func stage_art() -> TextureRect:
	return _stage_art


func size_chip() -> BookChip:
	return _size_chip


func note() -> TextureRect:
	return _note


func tiles() -> Array[Panel]:
	return _tiles


func tile_caption(index: int) -> Label:
	return _tile_captions[index]


func tile_value(index: int) -> Control:
	return _tile_values[index]


func reward_coin() -> TextureRect:
	return _reward_coin


func reward_check() -> TextureRect:
	return _reward_check


## The page sparkles alive now.
func page_sparkles() -> Array[TextureRect]:
	return _sparkles


func sparkle_tween() -> Tween:
	return _sparkle_tween


func slide_tween() -> Tween:
	return _slide_tween


## The picture radius of the page's creature now (its bubble is hidden).
func creature_radius() -> float:
	return _creature_radius
