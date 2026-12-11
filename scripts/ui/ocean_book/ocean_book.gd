class_name OceanBookScreen
extends UiScreen
## The Ocean Book (m2-design.md 4 and 8.4): a list of the 11 creatures as cards in
## chain order with "n / 11", and a page for one creature. Opened from the menu's
## Book button by `UiRoot`, which also routes Back. The screen only reads the
## saved progress (`ProgressStore`: unlocked, date, count, seen) and the reward of
## each entry (`Economy.book_reward`); it writes one thing: an entry whose page is
## shown is marked seen, and the progress is saved when the book closes (10.1).
## It paints its own ocean, so it covers the menu beneath it. It never starts a
## game or a clock.
##
## Back is one step per press: page to list (`step_back`), list to menu
## (`back_pressed`, which `UiRoot` answers by closing the book).
##
## Locked pages open too (4.1): the silhouette, "???", the size line, a hint and
## the small reward. The arrows and a horizontal swipe go to the neighbour (locked
## ones included); the arrows are the complete control. The first and last page
## have one arrow dimmed.

## Back from the list: leave the book (to the menu).
signal back_pressed
## A page is shown (opened from the list or reached by an arrow or a swipe).
signal page_shown(number: int)
## An entry was marked seen by showing its page.
signal entry_seen(number: int)

const SECONDARY_BUTTON: PackedScene = preload("res://scenes/ui/components/secondary_button.tscn")
const STAR_ICON: Texture2D = preload("res://assets/ui/art/star.svg")
const CHECK_ICON: Texture2D = preload("res://assets/ui/icons/powerups/check.svg")
const COIN_ICON: Texture2D = preload("res://assets/ui/icons/m2/coin_small.svg")

enum View { LIST, PAGE }

@onready var _list_panel: ModalPanel = %ListPanel
@onready var _page_panel: ModalPanel = %PagePanel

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

# List
var _progress_label: Label = null
var _scroll: ScrollContainer = null
var _grid: GridContainer = null
var _cards: Array[BookCard] = []
var _drag: DragScroll = null
var _list_back: Button = null
# Page
var _swipe_area: VBoxContainer = null
var _page_picture: BookPicture = null
var _size_label: Label = null
var _fact_label: Label = null
var _date_label: Label = null
var _count_label: Label = null
var _reward_row: HBoxContainer = null
var _reward_check: TextureRect = null
var _reward_label: Label = null
var _prev_button: ArrowButton = null
var _next_button: ArrowButton = null
var _page_back: Button = null


func _ready() -> void:
	_list_panel.title = "Ocean Book"
	_build_list()
	_build_page()
	_page_panel.visible = false
	resized.connect(_queue_fit_scroll)
	visibility_changed.connect(_queue_fit_scroll)
	if _economy != null:
		refresh()


## A notch or gesture bar takes room from the list: the scroll area is fitted again.
func set_insets(top: float, bottom: float) -> void:
	super.set_insets(top, bottom)
	_queue_fit_scroll()


## Binds the book to the economy that holds the progress (and the rewards).
func setup(economy: Economy) -> void:
	_economy = economy
	_store = economy.store
	_balance = economy.balance
	_textures = SkinTextures.equipped(_store)
	if is_node_ready():
		refresh()


## The list first, as it is now.
func open() -> void:
	_view = View.LIST
	_list_panel.visible = true
	_page_panel.visible = false
	_textures = SkinTextures.equipped(_store)
	refresh()
	super.open()


## Closing the book saves what was marked seen (10.1: "when the book is closed").
func close() -> void:
	save_if_dirty()
	_view = View.LIST
	_swiping = false
	super.close()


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
	_progress_label.text = "%d / %d" % [_store.unlocked_count(), _store.size_count()]
	for card: BookCard in _cards:
		_refresh_card(card)
	if _view == View.PAGE:
		_render_page()
	_queue_fit_scroll()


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


# --- List ------------------------------------------------------------------------------------

func show_list() -> void:
	var from_size: int = _page_size
	_view = View.LIST
	_swiping = false
	_page_panel.visible = false
	_list_panel.visible = true
	refresh()
	_scroll_to_card.call_deferred(from_size)


func _scroll_to_card(number: int) -> void:
	if number >= 1 and number <= _cards.size() and _scroll != null and is_instance_valid(_cards[number - 1]):
		_scroll.ensure_control_visible(_cards[number - 1])


func _build_list() -> void:
	_margins(_list_panel, 20, 104, 20, 40)
	var body: VBoxContainer = _list_panel.body()
	body.add_theme_constant_override("separation", 24)
	var header: HBoxContainer = HBoxContainer.new()
	header.name = "Header"
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 14)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(header)
	var star: TextureRect = TextureRect.new()
	star.name = "Star"
	star.texture = STAR_ICON
	star.custom_minimum_size = Vector2.ONE * 64.0
	star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(star)
	_progress_label = Label.new()
	_progress_label.name = "Progress"
	_progress_label.theme_type_variation = &"SectionLabel"
	_progress_label.text = "0 / %d" % BookEntries.count()
	_progress_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_progress_label)
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.name = "Grid"
	_grid.columns = UiTokens.BOOK_COLUMNS
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grid.add_theme_constant_override("h_separation", UiTokens.BOOK_GAP)
	_grid.add_theme_constant_override("v_separation", UiTokens.BOOK_GAP)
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
	_list_back = SECONDARY_BUTTON.instantiate() as Button
	_list_back.name = "ListBack"
	_list_back.text = "Back"
	_list_back.pressed.connect(step_back)
	body.add_child(_list_back)


## The grid scrolls only when the screen is too short: the scroll area is as tall
## as the grid, or as the room the rest of the screen leaves, whichever is less.
func _queue_fit_scroll() -> void:
	_fit_scroll.call_deferred()


func _fit_scroll() -> void:
	if not is_node_ready() or _scroll == null or not is_visible_in_tree():
		return
	_scroll.custom_minimum_size.y = 0.0
	var grid_height: float = _grid.get_combined_minimum_size().y
	var overhead: float = _safe.get_combined_minimum_size().y
	var room: float = maxf(size.y - overhead, 240.0)
	_scroll.custom_minimum_size.y = minf(grid_height, room)


func _margins(panel: ModalPanel, left: int, top: int, right: int, bottom: int) -> void:
	var margin: MarginContainer = panel.get_node("Card/Margin") as MarginContainer
	margin.add_theme_constant_override("margin_left", left)
	margin.add_theme_constant_override("margin_top", top)
	margin.add_theme_constant_override("margin_right", right)
	margin.add_theme_constant_override("margin_bottom", bottom)


# --- Page ------------------------------------------------------------------------------------

## Shows the page of `size` (locked pages included) and marks the entry seen. Does
## nothing for a size outside the book.
func show_page(number: int) -> void:
	if _store == null or not BookEntries.has(number):
		return
	_page_size = number
	_view = View.PAGE
	_swiping = false
	_list_panel.visible = false
	_page_panel.visible = true
	if _store.mark_seen(number):
		_dirty = true
		entry_seen.emit(number)
		# The list's card follows at once (the "new" seal is gone when the list shows again).
		if _cards.size() >= number:
			_cards[number - 1].set_new(false)
	_render_page()
	page_shown.emit(number)


## The neighbour page: `step` -1 is the left arrow, +1 the right. Stops at the ends.
func go_page(step: int) -> void:
	if _view != View.PAGE:
		return
	var target: int = _page_size + step
	if BookEntries.has(target):
		show_page(target)


func _build_page() -> void:
	_margins(_page_panel, 20, 104, 20, 40)
	_page_panel.banner_kind = TitleBanner.Kind.RIBBON
	var body: VBoxContainer = _page_panel.body()
	body.add_theme_constant_override("separation", 24)
	_swipe_area = VBoxContainer.new()
	_swipe_area.name = "SwipeArea"
	_swipe_area.mouse_filter = Control.MOUSE_FILTER_STOP
	_swipe_area.add_theme_constant_override("separation", 12)
	_swipe_area.gui_input.connect(_on_swipe_input)
	body.add_child(_swipe_area)
	var picture_box: Control = Control.new()
	picture_box.name = "PictureBox"
	picture_box.custom_minimum_size = Vector2(0.0, float(UiTokens.BOOK_PAGE_PICTURE))
	picture_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_swipe_area.add_child(picture_box)
	_page_picture = BookPicture.new()
	_page_picture.name = "Picture"
	_page_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture_box.add_child(_page_picture)
	_size_label = _page_label("SizeLabel", &"SectionLabel")
	_fact_label = _page_label("FactLabel", &"")
	_fact_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_date_label = _page_label("DateLabel", &"CaptionLabel")
	_count_label = _page_label("CountLabel", &"CaptionLabel")
	_reward_row = HBoxContainer.new()
	_reward_row.name = "RewardRow"
	_reward_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_reward_row.add_theme_constant_override("separation", 10)
	_reward_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_swipe_area.add_child(_reward_row)
	_reward_check = _page_icon("RewardCheck", CHECK_ICON)
	_reward_row.add_child(_reward_check)
	_reward_row.add_child(_page_icon("RewardCoin", COIN_ICON))
	_reward_label = Label.new()
	_reward_label.name = "RewardLabel"
	_reward_label.theme_type_variation = &"CaptionLabel"
	_reward_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reward_row.add_child(_reward_label)
	var nav: HBoxContainer = HBoxContainer.new()
	nav.name = "NavRow"
	nav.add_theme_constant_override("separation", 20)
	nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(nav)
	_prev_button = ArrowButton.new(-1)
	_prev_button.name = "PrevButton"
	_prev_button.pressed.connect(go_page.bind(-1))
	nav.add_child(_prev_button)
	_page_back = SECONDARY_BUTTON.instantiate() as Button
	_page_back.name = "PageBack"
	_page_back.text = "Back"
	_page_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_back.custom_minimum_size = Vector2(0.0, float(UiTokens.BOOK_ARROW))
	_page_back.pressed.connect(step_back)
	nav.add_child(_page_back)
	_next_button = ArrowButton.new(1)
	_next_button.name = "NextButton"
	_next_button.pressed.connect(go_page.bind(1))
	nav.add_child(_next_button)


func _page_label(label_name: String, variation: StringName) -> Label:
	var label: Label = Label.new()
	label.name = label_name
	if variation != &"":
		label.theme_type_variation = variation
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_swipe_area.add_child(label)
	return label


func _page_icon(icon_name: String, texture: Texture2D) -> TextureRect:
	var icon: TextureRect = TextureRect.new()
	icon.name = icon_name
	icon.texture = texture
	icon.custom_minimum_size = Vector2.ONE * float(UiTokens.BOOK_PAGE_ICON)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _render_page() -> void:
	var number: int = _page_size
	var unlocked: bool = _store.is_unlocked(number)
	_page_panel.title = BookEntries.shown_name(number, unlocked)
	_page_picture.show_creature(number, _balance, _textures, UiTokens.BOOK_PAGE_RADIUS_PX, not unlocked)
	_size_label.text = BookEntries.size_text(number)
	if unlocked:
		_fact_label.text = BookEntries.fact(number)
	else:
		_fact_label.text = BookEntries.hint(number, number > 1 and _store.is_unlocked(number - 1))
	_fit_fact()
	_date_label.visible = unlocked
	_count_label.visible = unlocked
	_date_label.text = BookEntries.first_reached_text(_store.unlock_date(number)) if unlocked else ""
	_count_label.text = BookEntries.made_text(_store.book_count(number)) if unlocked else ""
	_reward_label.text = "+%d" % _economy.book_reward(number)
	# Earned: a check mark beside the coins; locked: the coins small, so the player
	# knows there is a reward.
	_reward_check.visible = unlocked
	_reward_row.modulate.a = 1.0 if unlocked else 0.85
	_prev_button.disabled = number <= 1
	_next_button.disabled = number >= BookEntries.count()
	_prev_button.queue_redraw()
	_next_button.queue_redraw()


## The fact is at most two lines: the body size, smaller when two lines are not enough.
func _fit_fact() -> void:
	var font: Font = _fact_label.get_theme_font("font")
	var width: float = float(UiTokens.BOOK_CARD * UiTokens.BOOK_COLUMNS + UiTokens.BOOK_GAP * (UiTokens.BOOK_COLUMNS - 1)) - 24.0
	var fitted: int = UiTokens.FONT_BODY
	while fitted > UiTokens.FONT_CAPTION:
		var lines: int = roundi(font.get_multiline_string_size(_fact_label.text, HORIZONTAL_ALIGNMENT_LEFT, width, fitted).y / font.get_height(fitted))
		if lines <= UiTokens.BOOK_FACT_MAX_LINES:
			break
		fitted -= 2
	_fact_label.add_theme_font_size_override("font_size", fitted)
	# Two lines of height are kept, so the labels under it do not jump between pages.
	_fact_label.custom_minimum_size.y = font.get_height(fitted) * float(UiTokens.BOOK_FACT_MAX_LINES)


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
	return _progress_label.text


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


func list_panel() -> ModalPanel:
	return _list_panel


func page_panel() -> ModalPanel:
	return _page_panel


func list_back_button() -> Button:
	return _list_back


func page_back_button() -> Button:
	return _page_back


func prev_button() -> ArrowButton:
	return _prev_button


func next_button() -> ArrowButton:
	return _next_button


func page_picture() -> BookPicture:
	return _page_picture


func page_name() -> String:
	return _page_panel.title


func size_text() -> String:
	return _size_label.text


func fact_text() -> String:
	return _fact_label.text


func fact_label() -> Label:
	return _fact_label


func date_text() -> String:
	return _date_label.text


func count_text() -> String:
	return _count_label.text


func date_visible() -> bool:
	return _date_label.visible


func count_visible() -> bool:
	return _count_label.visible


func reward_text() -> String:
	return _reward_label.text


func reward_check_visible() -> bool:
	return _reward_check.visible


func swipe_area() -> Control:
	return _swipe_area
