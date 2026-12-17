class_name AquariumScreen
extends UiScreen
## My Aquarium (docs/design/phase2-revamp/phase2-design.md 2, 4; m4-design.md 4): the
## title ribbon and the coin pill, the tank, six tab chips, the strip of cards and the
## bottom bar (Back, or Put away and Done while an item is selected), over Home's deep
## water (`DeepBackdrop`). It is a screen like the Shop: no game, no clock, no log
## line; it covers the menu beneath it. `UiRoot` opens it from the menu and returns to
## the menu when `back_pressed` is emitted.
##
## Layout (2.1, 2.2): everything is placed from S_top = T + 24 and S_bot = H - B - 56
## and centred on cx with a 952 px content width; the bottom stack (596 px) hangs from
## S_bot and every extra pixel of height goes to the tank. Sizes are `AquariumTokens`.
##
## The rules are `Aquarium`; the tank is `AquariumTank`; a card is `DecorCard`. This
## script wires them: a tap on a card does what `Aquarium.tap_card` says and the
## screen shows it (pop-in, coin count-down, shake, toast) and plays the cues of
## docs/audio/m4-audio-spec.md through the `SoundStub` (`decor_place` on a place, a
## buy and, at pitch 0.9, after a drag; `drop_swap` at 1.1 on a put away; `ui_tap`
## on a backdrop and on a resident; `coin` at 1.25 on a purchase).

signal back_pressed
## A tap on a card bought, placed or took away something (the cards are refreshed).
signal card_tapped(item_id: String, tap: Aquarium.Tap)

const CUE_DECOR_PLACE: String = "decor_place"
const CUE_PUT_AWAY: String = SoundStub.CUE_DROP_SWAP
const CUE_COIN: String = SoundStub.CUE_COIN
const CUE_TAP: String = SoundStub.CUE_UI_TAP
const PITCH_PLACE: float = 1.0
const PITCH_DROP: float = 0.9
const PITCH_PUT_AWAY: float = 1.1
const PITCH_PURCHASE: float = 1.25
const PITCH_RESIDENT_BASE: float = 1.0
const PITCH_RESIDENT_PER_SIZE: float = 0.04
const TAB_ICONS: Dictionary = {
	"plants": "res://assets/ui/art/phase2/tab_plants.png",
	"coral": "res://assets/ui/art/phase2/tab_coral.png",
	"shells_rocks": "res://assets/ui/art/phase2/tab_shells.png",
	"fun": "res://assets/ui/art/phase2/tab_fun.png",
	"backdrops": "res://assets/ui/art/phase2/tab_backdrops.png",
	"trophies": "res://assets/ui/art/phase2/tab_trophies.png",
}
const TAB_PLATE: Texture2D = preload("res://assets/ui/art/phase2/tab_plate.png")
const TAB_PLATE_ON: Texture2D = preload("res://assets/ui/art/phase2/tab_plate_on.png")
const MESSAGE_FULL: String = "Tank is full"

@onready var _backdrop: DeepBackdrop = %Backdrop
@onready var _layout: Control = %Layout
@onready var _title: TextureRect = %Title
@onready var _title_text: Label = %TitleText
@onready var _pill: AquariumCoinPill = %CoinPill
@onready var _tank: AquariumTank = %Tank
@onready var _tabs: HBoxContainer = %Tabs
@onready var _strip: ScrollContainer = %Strip
@onready var _cards: HBoxContainer = %Cards
@onready var _bar: Control = %Bar
@onready var _back_button: Button = %BackButton
@onready var _put_away_button: Button = %PutAwayButton
@onready var _done_button: Button = %DoneButton
@onready var _toast_layer: Control = %ToastLayer

var _economy: Economy = null
var _rules: Aquarium = null
var _settings: SettingsStore = null
var _sound: SoundStub = null
var _tab_buttons: Array[Button] = []
var _tab: int = 0
var _card_nodes: Array[DecorCard] = []
var _drag: DragScroll = null


func _ready() -> void:
	edge_top = AquariumTokens.EDGE_TOP
	edge_bottom = AquariumTokens.EDGE_BOTTOM
	_layout.resized.connect(_apply_layout)
	_cards.add_theme_constant_override("separation", AquariumTokens.CARD_GAP)
	_tabs.add_theme_constant_override("separation", int(AquariumTokens.TAB_GAP))
	_back_button.pressed.connect(func() -> void: back_pressed.emit())
	_done_button.pressed.connect(_on_done_pressed)
	_put_away_button.pressed.connect(_on_put_away_pressed)
	_put_away_button.set_meta("silent_tap", true)
	_strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	# A finger always moves a pixel or two during a tap. With a dead zone of 0 the strip
	# took that jitter for the start of a swipe and cancelled the card's press (a short
	# tap on a decor card did nothing on a phone). A swipe still starts past 40 px.
	_strip.scroll_deadzone = UiTokens.AQUA_SWIPE_DEADZONE
	# Finger drag scrolling (SOU-219): the cards pass the drag to the strip, the
	# content follows the finger 1:1 and glides per drawn frame.
	_drag = DragScroll.attach(_strip)
	_tank.selection_changed.connect(_on_selection_changed)
	_tank.item_dropped.connect(_on_item_dropped)
	_tank.resident_tapped.connect(_on_resident_tapped)
	_show_bar()
	_apply_layout()


## Binds the screen to the economy that owns the coins and the save. `settings`
## gates the sounds (the Sound switch); it defaults to the shared one.
func setup(economy: Economy, settings: SettingsStore = null) -> void:
	_economy = economy
	_settings = settings if settings != null else SettingsStore.shared()
	_sound = SoundStub.new(_settings)
	_rules = Aquarium.new(economy)


## The rules this screen shows (the `Aquarium` of its economy).
func rules() -> Aquarium:
	return _rules


func sound() -> SoundStub:
	return _sound


func tank() -> AquariumTank:
	return _tank


## Opens the screen: an earned trophy that was never placed goes on the sand now
## (2.5, no cue), the tab is the first, the balance shows without a count-up.
func open() -> void:
	if _rules == null:
		return
	_rules.place_new_trophies()
	var still: bool = CurrentView.system_reduce_motion()
	_tank.reduce_motion = still
	_backdrop.reduce_motion = still
	_pill.show_balance(_economy.coins())
	super.open()
	_tank.setup(_rules)
	_build_tabs()
	select_tab(0)
	_show_bar()
	_apply_layout()


## Reduce Motion for this screen's ambient motion (the tank's light and residents, the
## rays): the screen reads the system setting on opening; a check may set it after.
func set_reduce_motion(on: bool) -> void:
	_tank.set_reduce_motion(on)
	_backdrop.set_reduce_motion(on)


func backdrop() -> DeepBackdrop:
	return _backdrop


## Leaving the screen is a write (8.1): the tab and everything placed are saved.
func close() -> void:
	if _rules != null and visible:
		_tank.deselect()
		_economy.store.aquarium_tab = _tab
		_economy.store.save()
	super.close()


# --- Layout (2.1, 2.2) -------------------------------------------------------------------

## The rectangles of 2.1 in the layout's coordinates (y 0 is S_top, the layout's
## height is S_bot - S_top), for a layout of `width` x `height`. By name: title, pill,
## tank, tabs, strip, bar, back, put_away, done.
static func layout_rects(width: float, height: float) -> Dictionary:
	var cx: float = width * 0.5
	var left: float = cx - AquariumTokens.CONTENT_WIDTH * 0.5
	var content: float = AquariumTokens.CONTENT_WIDTH
	var tank_top: float = AquariumTokens.TANK_TOP
	var tank_bottom: float = height - AquariumTokens.TANK_BOTTOM_FROM_SBOT
	var tabs_width: float = AquariumTokens.TAB * 6.0 + AquariumTokens.TAB_GAP * 5.0
	var bar_top: float = height - AquariumTokens.BAR_HEIGHT
	var pill: Vector2 = AquariumTokens.PILL_SIZE
	return {
		"title": Rect2(cx - AquariumTokens.TITLE_LEFT_FROM_CX, 0.0, AquariumTokens.TITLE_BOX.x, AquariumTokens.TITLE_BOX.y),
		"pill": Rect2(cx + AquariumTokens.PILL_RIGHT_FROM_CX - pill.x, AquariumTokens.PILL_CENTRE_Y - pill.y * 0.5, pill.x, pill.y),
		"tank": Rect2(left, tank_top, content, maxf(tank_bottom - tank_top, 0.0)),
		"tabs": Rect2(cx - tabs_width * 0.5, height - AquariumTokens.TABS_TOP_FROM_SBOT, tabs_width, AquariumTokens.TAB),
		"strip": Rect2(left, height - AquariumTokens.STRIP_TOP_FROM_SBOT, content, AquariumTokens.STRIP_HEIGHT),
		"bar": Rect2(left, bar_top, content, AquariumTokens.BAR_HEIGHT),
		"back": Rect2(0.0, 0.0, content, AquariumTokens.BAR_HEIGHT),
		"put_away": Rect2(0.0, 0.0, AquariumTokens.BAR_HALF, AquariumTokens.BAR_HEIGHT),
		"done": Rect2(AquariumTokens.BAR_HALF + AquariumTokens.BAR_GAP, 0.0, AquariumTokens.BAR_HALF, AquariumTokens.BAR_HEIGHT),
	}


func _apply_layout() -> void:
	if _layout == null or _layout.size.x < 1.0:
		return
	var rects: Dictionary = layout_rects(_layout.size.x, _layout.size.y)
	_place_title(rects["title"] as Rect2)
	_put(_pill, rects["pill"] as Rect2)
	_put(_tank, rects["tank"] as Rect2)
	_put(_tabs, rects["tabs"] as Rect2)
	_put(_strip, rects["strip"] as Rect2)
	_put(_bar, rects["bar"] as Rect2)
	_put(_back_button, rects["back"] as Rect2)
	_put(_put_away_button, rects["put_away"] as Rect2)
	_put(_done_button, rects["done"] as Rect2)


func _put(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


## The ribbon keeps its aspect inside its 560 x 120 box, left-aligned; the title sits
## on the arch's middle (file y 75) between the two stars with at least 14 px to each
## (Board): 46 px, shrinking in steps of 2 to fit. The label is as wide as its words
## and their outline, and is placed again after its font size changed.
func _place_title(box: Rect2) -> void:
	var file: Vector2 = AquariumTokens.RIBBON_FILE
	var factor: float = minf(box.size.x / file.x, box.size.y / file.y)
	var drawn: Vector2 = file * factor
	_title.stretch_mode = TextureRect.STRETCH_SCALE
	_title.position = Vector2(box.position.x, box.position.y + (box.size.y - drawn.y) * 0.5)
	_title.size = drawn
	var left: float = AquariumTokens.RIBBON_STAR_LEFT_END * factor + AquariumTokens.TITLE_STAR_GAP
	var right: float = AquariumTokens.RIBBON_STAR_RIGHT_START * factor - AquariumTokens.TITLE_STAR_GAP
	var outline: float = float(AquariumTokens.TITLE_OUTLINE)
	var band: float = right - left - outline
	var font: Font = _title_text.get_theme_font("font")
	var font_size: int = AquariumTokens.TITLE_FONT
	while font_size > AquariumTokens.TITLE_FONT_MIN and font.get_string_size(_title_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x > band:
		font_size -= 2
	_title_text.add_theme_font_size_override("font_size", font_size)
	_title_text.add_theme_constant_override("outline_size", AquariumTokens.TITLE_OUTLINE)
	_title_text.reset_size()
	var words: Vector2 = _title_text.get_combined_minimum_size()
	var width: float = font.get_string_size(_title_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x + outline
	_title_text.size = Vector2(maxf(width, words.x), words.y)
	_title_text.position = Vector2((left + right - _title_text.size.x) * 0.5, AquariumTokens.RIBBON_TEXT_Y * factor - words.y * 0.5)


func title_label() -> Label:
	return _title_text


func title_ribbon() -> TextureRect:
	return _title


## S_top and S_bot in this screen's coordinates.
func s_top() -> float:
	return _layout.position.y + (_safe as Control).position.y


func s_bot() -> float:
	return s_top() + _layout.size.y


# --- Tabs and cards ----------------------------------------------------------------------

func _build_tabs() -> void:
	for button: Button in _tab_buttons:
		_tabs.remove_child(button)
		button.queue_free()
	_tab_buttons.clear()
	var group: ButtonGroup = ButtonGroup.new()
	var tabs: Array[Dictionary] = _rules.groups()
	for index: int in range(tabs.size()):
		var button: Button = Button.new()
		button.name = "Tab%d" % index
		button.custom_minimum_size = Vector2.ONE * AquariumTokens.TAB
		button.toggle_mode = true
		button.button_group = group
		button.text = ""
		# 4.1: the blue `tab_plate` at rest, the gold `tab_plate_on` when selected (the
		# toggle's pressed state); the theme's focus ring stays.
		for style_name: String in ["normal", "hover", "disabled"]:
			button.add_theme_stylebox_override(style_name, _tab_style(TAB_PLATE))
		for style_name: String in ["pressed", "hover_pressed"]:
			button.add_theme_stylebox_override(style_name, _tab_style(TAB_PLATE_ON))
		var art: TextureRect = TextureRect.new()
		art.name = "Icon"
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.size = Vector2.ONE * AquariumTokens.TAB_ICON
		art.pivot_offset = art.size * 0.5
		var icon_path: String = String(TAB_ICONS.get(String(tabs[index]["id"]), ""))
		if not icon_path.is_empty():
			art.texture = load(icon_path) as Texture2D
		button.add_child(art)
		button.tooltip_text = String(tabs[index]["name"])
		button.focus_mode = Control.FOCUS_ALL
		button.pressed.connect(_on_tab_pressed.bind(index))
		_tabs.add_child(button)
		UiMotion.wire_button(button)
		_tab_buttons.append(button)


func _tab_style(texture: Texture2D) -> StyleBoxTexture:
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = texture
	style.texture_margin_left = AquariumTokens.TAB_MARGINS.x
	style.texture_margin_top = AquariumTokens.TAB_MARGINS.y
	style.texture_margin_right = AquariumTokens.TAB_MARGINS.z
	style.texture_margin_bottom = AquariumTokens.TAB_MARGINS.w
	return style


## The selected tab's icon at 1.0 on the raised gold plate (centre y 56); the others at
## 0.85 on the blue plate (centre y 60): the state is told by the plate and the icon's
## size, not by colour alone (4.1).
func _show_tab_states() -> void:
	for position: int in range(_tab_buttons.size()):
		var button: Button = _tab_buttons[position]
		var on: bool = position == _tab
		button.set_pressed_no_signal(on)
		var art: TextureRect = tab_icon(position)
		if art == null:
			continue
		var centre_y: float = AquariumTokens.TAB_ICON_Y_ON if on else AquariumTokens.TAB_ICON_Y
		art.size = Vector2.ONE * AquariumTokens.TAB_ICON
		art.pivot_offset = art.size * 0.5
		art.position = Vector2((AquariumTokens.TAB - AquariumTokens.TAB_ICON) * 0.5, centre_y - AquariumTokens.TAB_ICON * 0.5)
		art.scale = Vector2.ONE * (1.0 if on else AquariumTokens.TAB_ICON_OFF_SCALE)


## The icon node of tab `index`.
func tab_icon(index: int) -> TextureRect:
	if index < 0 or index >= _tab_buttons.size():
		return null
	return _tab_buttons[index].get_node_or_null("Icon") as TextureRect


func _on_tab_pressed(index: int) -> void:
	select_tab(index)
	_cue(CUE_TAP)


## Shows the cards of tab `index` (0 to 5) and remembers it while the screen is open.
func select_tab(index: int) -> void:
	var tabs: Array[Dictionary] = _rules.groups()
	if tabs.is_empty():
		return
	_tab = clampi(index, 0, tabs.size() - 1)
	_economy.store.aquarium_tab = _tab
	_show_tab_states()
	for card: DecorCard in _card_nodes:
		_cards.remove_child(card)
		card.queue_free()
	_card_nodes.clear()
	for item_id: String in _rules.cards_in_group(String(tabs[_tab]["id"])):
		var card: DecorCard = DecorCard.new()
		card.name = "Card_%s" % item_id
		card.pressed.connect(_on_card_pressed.bind(item_id))
		_cards.add_child(card)
		UiMotion.wire_button(card)
		card.show_item(_rules, item_id)
		_card_nodes.append(card)
	_drag.stop()
	_strip.scroll_horizontal = 0


func current_tab() -> int:
	return _tab


func _refresh_cards() -> void:
	for card: DecorCard in _card_nodes:
		card.show_item(_rules, card.item_id)


func card_for(item_id: String) -> DecorCard:
	for card: DecorCard in _card_nodes:
		if card.item_id == item_id:
			return card
	return null


func cards() -> Array[DecorCard]:
	return _card_nodes


func tab_buttons() -> Array[Button]:
	return _tab_buttons


# --- A tap on a card (2.6, 4.2, 4.3) --------------------------------------------------------

func _on_card_pressed(item_id: String) -> void:
	var before: int = _economy.coins()
	var result: Dictionary = _rules.tap_card(item_id)
	var tap: Aquarium.Tap = int(result["tap"]) as Aquarium.Tap
	var index: int = int(result["index"])
	var card: DecorCard = card_for(item_id)
	match tap:
		Aquarium.Tap.BOUGHT_AND_PLACED:
			_tank.refresh()
			_tank.select(index)
			_tank.pop(index)
			_pay(before)
			_cue(CUE_DECOR_PLACE, PITCH_PLACE)
			_cue(CUE_COIN, PITCH_PURCHASE)
		Aquarium.Tap.PLACED, Aquarium.Tap.TROPHY_PLACED:
			_tank.refresh()
			_tank.select(index)
			_tank.pop(index)
			_cue(CUE_DECOR_PLACE, PITCH_PLACE)
		Aquarium.Tap.TROPHY_PUT_AWAY:
			_tank.deselect()
			_tank.refresh()
			_cue(CUE_PUT_AWAY, PITCH_PUT_AWAY)
		Aquarium.Tap.BACKDROP_BOUGHT:
			_tank.deselect()
			_tank.set_backdrop(item_id)
			_pay(before)
			_cue(CUE_TAP, PITCH_PLACE)
			_cue(CUE_COIN, PITCH_PURCHASE)
		Aquarium.Tap.BACKDROP_SET:
			_tank.deselect()
			_tank.set_backdrop(item_id)
			_cue(CUE_TAP, PITCH_PLACE)
		Aquarium.Tap.TOO_POOR, Aquarium.Tap.LOCKED:
			if card != null:
				card.shake()
		Aquarium.Tap.TANK_IS_FULL:
			_tank.shake()
			show_message(MESSAGE_FULL)
	_refresh_cards()
	card_tapped.emit(item_id, tap)


## The coin pill counts down to the new balance in 0.3 s (11.1).
func _pay(coins_before: int) -> void:
	if _economy.coins() != coins_before:
		_pill.count_to(_economy.coins(), UiTokens.COIN_PURCHASE_COUNT_S)


## The one-line message toast (4.4): the book toast's place and motion.
func show_message(text: String) -> void:
	var toast: MessageToast = MessageToast.new()
	toast.setup(text)
	toast.play(_toast_layer, CurrentView.system_reduce_motion())


# --- Tank events ------------------------------------------------------------------------------

func _on_item_dropped(_index: int) -> void:
	_cue(CUE_DECOR_PLACE, PITCH_DROP)


func _on_resident_tapped(creature_size: int) -> void:
	_cue(CUE_TAP, PITCH_RESIDENT_BASE + float(creature_size) * PITCH_RESIDENT_PER_SIZE)


func _on_selection_changed(_index: int) -> void:
	_show_bar()


## Back shows while nothing is selected; Put away and Done replace it while an item is.
func _show_bar() -> void:
	var selected: bool = _tank != null and _tank.selected_index() >= 0
	_back_button.visible = not selected
	_put_away_button.visible = selected
	_done_button.visible = selected


func _on_done_pressed() -> void:
	_tank.deselect()


func _on_put_away_pressed() -> void:
	if _tank.put_away_selected():
		_cue(CUE_PUT_AWAY, PITCH_PUT_AWAY)
		_refresh_cards()


## Android Back (and Esc): an item selected deselects (one step); otherwise the
## screen asks to close (4.5). Returns true: the press was taken.
func step_back() -> bool:
	if _tank.selected_index() >= 0:
		_tank.deselect()
		return true
	back_pressed.emit()
	return true


func _cue(cue: String, pitch: float = 1.0) -> void:
	if _sound != null:
		_sound.play(cue, pitch)


# --- Read-outs --------------------------------------------------------------------------------

func coin_pill() -> CoinPill:
	return _pill


func back_button() -> Button:
	return _back_button


func put_away_button() -> Button:
	return _put_away_button


func done_button() -> Button:
	return _done_button


func strip() -> ScrollContainer:
	return _strip


func strip_drag() -> DragScroll:
	return _drag


func tabs_row() -> HBoxContainer:
	return _tabs
