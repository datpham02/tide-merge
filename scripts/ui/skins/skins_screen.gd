class_name SkinsScreen
extends UiScreen
## The Skins screen (docs/design/phase3-revamp/phase3-design.md 2 to 5 and 8;
## m6-design.md 3.3, 6): the title ribbon and the coin pill, the stage, one tab per
## category with content, the strip of cards and the bottom bar (Back and the one
## action button), over Home's deep water (`DeepBackdrop`). It is a screen like My
## Aquarium: no game, no clock, no log line; it covers the menu beneath it. `UiRoot`
## opens it from the menu only (3.1) and returns to the menu when `back_pressed` is
## emitted.
##
## Layout (2.1, 2.2): everything is placed from S_top = T + 24 and S_bot = H - B - 56
## and centred on cx with a 952 px content width; the bottom stack (596 px) hangs from
## S_bot and every extra pixel of height goes to the stage. Sizes are `SkinsTokens`.
##
## The rules are `Skins` (own, buy, equip, the earned skins); the stage is
## `SkinPreview`; a card is `SkinCard`; the action is `SkinActionButton`. This script
## wires them: **a tap on a card only selects it** and shows it on the stage (6.1,
## AC-6); buying and equipping are the action button's, with no confirm and no refund
## (6.2). A purchase equips (the coins, `own_<id>` and the equip are one write in
## `Skins.buy`), counts the coin pill down in 0.3 s, plays `coin` at pitch 1.25, pops
## the stage, pops the card's seal and sends 8 sparkles off the card. A tap on the
## Can't-afford button shows the message toast "Not enough coins" and shakes the coin
## pill; nothing is spent.

signal back_pressed
## A card was selected (the stage shows it); nothing was bought or equipped.
signal skin_selected(skin_id: String)
## The action button was pressed for `skin_id`; `result` is what `Skins` did.
signal action_done(skin_id: String, result: Skins.Result)

const CUE_COIN: String = SoundStub.CUE_COIN
const CUE_TAP: String = SoundStub.CUE_UI_TAP
const PITCH_PURCHASE: float = 1.25
const PITCH_EQUIP: float = 1.0
const MESSAGE_SHORT: String = "Not enough coins"
## The tab icons (2.3), full colour, on the Phase 2 tab plates.
const TAB_ICONS: Dictionary = {
	SkinCatalog.CATEGORY_CREATURE_SET: "res://assets/ui/art/phase3/tab_creatures.png",
	SkinCatalog.CATEGORY_POOL_THEME: "res://assets/ui/art/phase3/tab_pools.png",
	SkinCatalog.CATEGORY_MERGE_EFFECT: "res://assets/ui/art/phase3/tab_effects.png",
}
## The tabs are icon only (2.3): the name is the tooltip and the accessible label.
const CHIP_NAMES: Dictionary = {
	SkinCatalog.CATEGORY_CREATURE_SET: "Creatures",
	SkinCatalog.CATEGORY_POOL_THEME: "Pools",
	SkinCatalog.CATEGORY_MERGE_EFFECT: "Effects",
}
const TAB_PLATE: Texture2D = preload("res://assets/ui/art/phase2/tab_plate.png")
const TAB_PLATE_ON: Texture2D = preload("res://assets/ui/art/phase2/tab_plate_on.png")
const SPARKLE_ART: Texture2D = preload("res://assets/ui/art/phase2/sparkle.png")

@onready var _backdrop: DeepBackdrop = %Backdrop
@onready var _layout: Control = %Layout
@onready var _title: TextureRect = %Title
@onready var _title_text: Label = %TitleText
@onready var _pill: CoinPill = %CoinPill
@onready var _preview: SkinPreview = %Preview
@onready var _chips: HBoxContainer = %Chips
@onready var _strip: ScrollContainer = %Strip
@onready var _cards: HBoxContainer = %Cards
@onready var _bar: Control = %Bar
@onready var _back_button: Button = %BackButton
@onready var _action: SkinActionButton = %Action
@onready var _toast_layer: Control = %ToastLayer

var _economy: Economy = null
var _skins: Skins = null
var _settings: SettingsStore = null
var _sound: SoundStub = null
var _category: String = ""
var _selected: String = ""
## Earned skins unlocked since the screen was last opened: their "New" ribbon stays
## until the card is selected once (6.1).
var _fresh: Array[String] = []
var _chip_buttons: Array[Button] = []
var _chip_categories: Array[String] = []
var _card_nodes: Array[SkinCard] = []
var _pill_tween: Tween = null
## The coin pill's x as placed (2.1); the shake moves it around this.
var _pill_x: float = 0.0
var _last_message: String = ""
var _drag: DragScroll = null
var _reduce_motion: bool = false
var _sparkles: Array[TextureRect] = []
var _sparkle_tween: Tween = null
var _sparkles_from_frame: int = 0


func _ready() -> void:
	edge_top = SkinsTokens.EDGE_TOP
	edge_bottom = SkinsTokens.EDGE_BOTTOM
	_layout.resized.connect(_apply_layout)
	_cards.add_theme_constant_override("separation", SkinsTokens.CARD_GAP)
	_chips.add_theme_constant_override("separation", int(SkinsTokens.TAB_GAP))
	_back_button.pressed.connect(func() -> void: back_pressed.emit())
	_action.pressed.connect(_on_action_pressed)
	# The purchase has its own cue (`coin`), an equip its own tap: no second ui_tap.
	_action.set_meta("silent_tap", true)
	_strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	# A finger moves a pixel or two during a tap: a swipe starts only past 40 px, so a
	# short tap on a card is never taken for the start of a swipe.
	_strip.scroll_deadzone = UiTokens.AQUA_SWIPE_DEADZONE
	# The cards are buttons: they let the drag through (`SkinCard`) and the strip
	# scrolls it itself, 1:1 with a glide (SOU-218).
	_drag = DragScroll.attach(_strip)
	_apply_layout()


## Binds the screen to the economy that owns the coins and the save. `settings` gates
## the sounds (the Sound switch); it defaults to the shared one.
func setup(economy: Economy, settings: SettingsStore = null) -> void:
	_economy = economy
	_settings = settings if settings != null else SettingsStore.shared()
	_sound = SoundStub.new(_settings)
	_skins = Skins.new(economy.store)


## The rules this screen shows (the `Skins` of its economy's progress).
func rules() -> Skins:
	return _skins


func sound() -> SoundStub:
	return _sound


## Opens the screen (3.2): the earned skins unlocked since it was last opened are
## marked seen (the menu's gold dot goes out) and keep their "New" ribbon here; the
## first tab is selected, showing the equipped card of its category.
func open() -> void:
	if _skins == null:
		return
	_fresh = _skins.open_screen()
	_reduce_motion = CurrentView.system_reduce_motion()
	_backdrop.reduce_motion = _reduce_motion
	_pill.show_balance(_economy.coins())
	super.open()
	_preview.setup(_skins)
	_build_chips()
	select_category(_chip_categories[0] if not _chip_categories.is_empty() else "")
	_apply_layout()
	_backdrop.set_reduce_motion(_reduce_motion)


## Leaving the screen changes nothing (6.2 step 1): a skin selected but not equipped
## is simply forgotten. The stage frees its picture; every tween of the screen ends.
func close() -> void:
	_preview.release()
	_selected = ""
	if _drag != null:
		_drag.stop()
	_stop_motion()
	super.close()
	_backdrop.stop_motion()


## Reduce Motion for this screen (the rays, the stage's light, bob and blink, the
## pops): the screen reads the system setting on opening; a check may set it after.
func set_reduce_motion(on: bool) -> void:
	_reduce_motion = on
	_backdrop.set_reduce_motion(on)
	_preview.set_reduce_motion(on)


func reduce_motion() -> bool:
	return _reduce_motion


func _stop_motion() -> void:
	if _pill_tween != null and _pill_tween.is_valid():
		_pill_tween.kill()
	_pill_tween = null
	_pill.position.x = _pill_x
	_clear_sparkles()
	for card: SkinCard in _card_nodes:
		card.stop_motion()


# --- Layout (2.1, 2.2) -------------------------------------------------------------------

## The rectangles of 2.1 in the layout's coordinates (y 0 is S_top, the layout's height
## is S_bot - S_top), for a layout of `width` x `height`. By name: title, pill, stage,
## tabs, strip, bar, back, action (back and action in the bar's coordinates).
static func layout_rects(width: float, height: float, tab_count: int = SkinsTokens.TAB_COUNT_MAX) -> Dictionary:
	var cx: float = width * 0.5
	var content: float = SkinsTokens.CONTENT_WIDTH
	var left: float = cx - content * 0.5
	var stage_top: float = SkinsTokens.STAGE_TOP
	var stage_bottom: float = height - SkinsTokens.STAGE_BOTTOM_FROM_SBOT
	var count: int = maxi(tab_count, 1)
	var tabs_width: float = SkinsTokens.TAB * float(count) + SkinsTokens.TAB_GAP * float(count - 1)
	var pill: Vector2 = SkinsTokens.PILL_SIZE
	return {
		"title": Rect2(cx - SkinsTokens.TITLE_LEFT_FROM_CX, 0.0, SkinsTokens.TITLE_BOX.x, SkinsTokens.TITLE_BOX.y),
		"pill": Rect2(cx + SkinsTokens.PILL_RIGHT_FROM_CX - pill.x, SkinsTokens.PILL_CENTRE_Y - pill.y * 0.5, pill.x, pill.y),
		"stage": Rect2(left, stage_top, content, maxf(stage_bottom - stage_top, 0.0)),
		"tabs": Rect2(cx - tabs_width * 0.5, height - SkinsTokens.TABS_TOP_FROM_SBOT, tabs_width, SkinsTokens.TAB),
		"strip": Rect2(left, height - SkinsTokens.STRIP_TOP_FROM_SBOT, content, SkinsTokens.STRIP_HEIGHT),
		"bar": Rect2(left, height - SkinsTokens.BAR_HEIGHT, content, SkinsTokens.BAR_HEIGHT),
		"back": Rect2(0.0, 0.0, SkinsTokens.BACK_WIDTH, SkinsTokens.BAR_HEIGHT),
		"action": Rect2(SkinsTokens.BACK_WIDTH + SkinsTokens.BAR_GAP, 0.0, SkinsTokens.ACTION_WIDTH, SkinsTokens.BAR_HEIGHT),
	}


func _apply_layout() -> void:
	if _layout == null or _layout.size.x < 1.0:
		return
	var count: int = _chip_buttons.size() if not _chip_buttons.is_empty() else SkinsTokens.TAB_COUNT_MAX
	var rects: Dictionary = layout_rects(_layout.size.x, _layout.size.y, count)
	_place_title(rects["title"] as Rect2)
	if _pill_tween != null and _pill_tween.is_valid():
		_pill_tween.kill()
	_pill_tween = null
	_put(_pill, rects["pill"] as Rect2)
	_pill_x = _pill.position.x
	_put(_preview, rects["stage"] as Rect2)
	_put(_chips, rects["tabs"] as Rect2)
	_put(_strip, rects["strip"] as Rect2)
	_put(_bar, rects["bar"] as Rect2)
	_put(_back_button, rects["back"] as Rect2)
	_put(_action, rects["action"] as Rect2)


func _put(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


## The ribbon keeps its aspect inside its 560 x 120 box, left-aligned; the title sits on
## the arch's middle between the two stars with at least 14 px to each (the Aquarium's
## Board rule): 46 px, shrinking in steps of 2 to fit. The label is placed again after
## its font size changed.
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


## S_top and S_bot in this screen's coordinates.
func s_top() -> float:
	return _layout.position.y + (_safe as Control).position.y


func s_bot() -> float:
	return s_top() + _layout.size.y


# --- Tabs and cards ------------------------------------------------------------------

func _build_chips() -> void:
	for button: Button in _chip_buttons:
		_chips.remove_child(button)
		button.queue_free()
	_chip_buttons.clear()
	_chip_categories = _skins.categories()
	var group: ButtonGroup = ButtonGroup.new()
	for index: int in range(_chip_categories.size()):
		var category: String = _chip_categories[index]
		var button: Button = Button.new()
		button.name = "Chip%d" % index
		button.custom_minimum_size = Vector2.ONE * SkinsTokens.TAB
		button.toggle_mode = true
		button.button_group = group
		button.text = ""
		# 2.3: the blue `tab_plate` at rest, the gold `tab_plate_on` when selected (the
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
		art.size = Vector2.ONE * SkinsTokens.TAB_ICON
		art.pivot_offset = art.size * 0.5
		var icon_path: String = str(TAB_ICONS.get(category, ""))
		if not icon_path.is_empty():
			art.texture = load(icon_path) as Texture2D
		button.add_child(art)
		button.tooltip_text = str(CHIP_NAMES.get(category, category))
		button.focus_mode = Control.FOCUS_ALL
		button.pressed.connect(_on_chip_pressed.bind(category))
		_chips.add_child(button)
		UiMotion.wire_button(button)
		_chip_buttons.append(button)


func _tab_style(texture: Texture2D) -> StyleBoxTexture:
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = texture
	style.texture_margin_left = SkinsTokens.TAB_MARGINS.x
	style.texture_margin_top = SkinsTokens.TAB_MARGINS.y
	style.texture_margin_right = SkinsTokens.TAB_MARGINS.z
	style.texture_margin_bottom = SkinsTokens.TAB_MARGINS.w
	return style


## The selected tab's icon at 1.0 on the raised gold plate; the others at 0.85 on the
## blue plate: the state is told by the plate and the icon's size, not by colour alone.
func _show_tab_states() -> void:
	for index: int in range(_chip_buttons.size()):
		var on: bool = _chip_categories[index] == _category
		_chip_buttons[index].set_pressed_no_signal(on)
		var art: TextureRect = tab_icon(index)
		if art == null:
			continue
		var centre_y: float = SkinsTokens.TAB_ICON_Y_ON if on else SkinsTokens.TAB_ICON_Y
		art.size = Vector2.ONE * SkinsTokens.TAB_ICON
		art.pivot_offset = art.size * 0.5
		art.position = Vector2((SkinsTokens.TAB - SkinsTokens.TAB_ICON) * 0.5, centre_y - SkinsTokens.TAB_ICON * 0.5)
		art.scale = Vector2.ONE * (1.0 if on else SkinsTokens.TAB_ICON_OFF_SCALE)


## The icon node of tab `index`.
func tab_icon(index: int) -> TextureRect:
	if index < 0 or index >= _chip_buttons.size():
		return null
	return _chip_buttons[index].get_node_or_null("Icon") as TextureRect


func _on_chip_pressed(category: String) -> void:
	select_category(category)
	_cue(CUE_TAP)


## Shows the cards of `category` and selects the one equipped now (the stage shows it at
## once). The tab is remembered while the screen is open.
func select_category(category: String) -> void:
	if _skins == null or not _chip_categories.has(category):
		return
	_category = category
	_show_tab_states()
	for card: SkinCard in _card_nodes:
		_cards.remove_child(card)
		card.queue_free()
	_card_nodes.clear()
	for skin_id: String in _skins.cards(category):
		var card: SkinCard = SkinCard.new()
		card.name = "Card_%s" % skin_id
		card.skin_id = skin_id
		card.pressed.connect(_on_card_pressed.bind(skin_id))
		_cards.add_child(card)
		_card_nodes.append(card)
	_drag.stop()
	_strip.scroll_horizontal = 0
	select_skin(_skins.equipped(category))


func current_category() -> String:
	return _category


## A tap on a card (6.1): selects it and shows it on the stage. **Never buys and never
## equips** (AC-6). The card bounces and the stage's content fades in (8).
func _on_card_pressed(skin_id: String) -> void:
	select_skin(skin_id)
	_cue(CUE_TAP)
	var card: SkinCard = card_for(skin_id)
	if card != null and not _reduce_motion:
		card.bounce()
	_preview.fade_in()


## Selects `skin_id` (a card of the current tab): the stage shows it, its "New" ribbon
## clears and the action button reads its state.
func select_skin(skin_id: String) -> void:
	if _skins == null or not _skins.cards(_category).has(skin_id):
		return
	_selected = skin_id
	_fresh.erase(skin_id)
	_preview.show_skin(skin_id)
	_refresh()
	skin_selected.emit(skin_id)


func selected_skin() -> String:
	return _selected


## Both the cards and the action button follow what `Skins` says now.
func _refresh() -> void:
	for card: SkinCard in _card_nodes:
		card.show_skin(_skins, card.skin_id, card.skin_id == _selected, _fresh.has(card.skin_id))
	_update_action()


func _update_action() -> void:
	if _selected.is_empty():
		return
	_action.show_action(_skins.action_for(_selected), _skins.price(_selected), _skins.catalog.unlock_text(_selected))


# --- The action button (6.2) -----------------------------------------------------------

func _on_action_pressed() -> void:
	if _selected.is_empty():
		return
	if _skins.action_for(_selected) == Skins.Action.CANT_AFFORD:
		# 6.2 step 3: the toast and the pill shake; nothing is spent.
		show_message(MESSAGE_SHORT)
		_shake_pill()
		return
	var coins_before: int = _economy.coins()
	var equipped_before: String = _skins.equipped(_category)
	var result: Skins.Result = _skins.press_action(_selected)
	match result:
		Skins.Result.BOUGHT:
			_pay(coins_before)
			_cue(CUE_COIN, PITCH_PURCHASE)
			if not _reduce_motion:
				UiMotion.pop(_preview)
		Skins.Result.EQUIPPED:
			_cue(CUE_TAP, PITCH_EQUIP)
	_refresh()
	if result == Skins.Result.BOUGHT or result == Skins.Result.EQUIPPED:
		_show_equip(equipped_before, result == Skins.Result.BOUGHT)
	action_done.emit(_selected, result)


## Part 8: the newly equipped card's seal pops, the previous card's seal fades out; a
## purchase also sends the sparkles off the card. None of it under Reduce Motion.
func _show_equip(equipped_before: String, bought: bool) -> void:
	if _reduce_motion:
		return
	var card: SkinCard = card_for(_selected)
	if card != null:
		card.pop_seal()
		if bought:
			_spawn_sparkles(card)
	var previous: SkinCard = card_for(equipped_before)
	if previous != null and equipped_before != _selected:
		previous.fade_seal()


## 8 `sparkle` sprites (48 px box, scale 0.6 to 1.0) leave the card's centre at 8 evenly
## spaced angles over 140 px in 0.5 s while fading; freed at the end.
func _spawn_sparkles(card: SkinCard) -> void:
	_clear_sparkles()
	var to_layer: Transform2D = _toast_layer.get_global_transform().affine_inverse()
	var centre: Vector2 = to_layer * card.get_global_rect().get_center()
	var box: Vector2 = Vector2.ONE * SkinsTokens.SPARKLE_BOX
	_sparkle_tween = create_tween().set_parallel(true)
	for index: int in range(SkinsTokens.SPARKLES):
		var sparkle: TextureRect = TextureRect.new()
		sparkle.name = "Sparkle%d" % index
		sparkle.texture = SPARKLE_ART
		sparkle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sparkle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sparkle.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sparkle.size = box
		sparkle.pivot_offset = box * 0.5
		sparkle.scale = Vector2.ONE * SkinsTokens.SPARKLE_FROM
		sparkle.position = centre - box * 0.5
		_toast_layer.add_child(sparkle)
		_sparkles.append(sparkle)
		var direction: Vector2 = Vector2.from_angle(TAU * float(index) / float(SkinsTokens.SPARKLES))
		_sparkle_tween.tween_property(sparkle, "position", sparkle.position + direction * SkinsTokens.SPARKLE_TRAVEL, SkinsTokens.SPARKLE_S).set_ease(Tween.EASE_OUT)
		_sparkle_tween.tween_property(sparkle, "scale", Vector2.ONE, SkinsTokens.SPARKLE_S)
		_sparkle_tween.tween_property(sparkle, "modulate:a", 0.0, SkinsTokens.SPARKLE_S).set_ease(Tween.EASE_IN)
	_sparkle_tween.chain().tween_callback(_clear_sparkles)
	# Held like the card's bounce and seal (SkinCard._held): a purchase may load pictures in this frame.
	_sparkle_tween.pause()
	_sparkles_from_frame = Engine.get_process_frames() + 2
	set_process(true)


## Steps the held sparkle tween: not in the frame of the purchase nor the next one, then
## by each frame's delta, at most SkinCard.HELD_MAX_STEP_S.
func _process(delta: float) -> void:
	if _sparkle_tween == null or not _sparkle_tween.is_valid():
		set_process(false)
		return
	if Engine.get_process_frames() < _sparkles_from_frame:
		return
	_sparkle_tween.custom_step(minf(delta, SkinCard.HELD_MAX_STEP_S))


func _clear_sparkles() -> void:
	if _sparkle_tween != null and _sparkle_tween.is_valid():
		_sparkle_tween.kill()
	_sparkle_tween = null
	for sparkle: TextureRect in _sparkles:
		if is_instance_valid(sparkle):
			sparkle.queue_free()
	_sparkles.clear()


## The sparkles of the last purchase still on screen.
func sparkles() -> Array[TextureRect]:
	return _sparkles


## The coin pill counts down to the new balance in 0.3 s (AC-16).
func _pay(coins_before: int) -> void:
	if _economy.coins() != coins_before:
		_pill.count_to(_economy.coins(), UiTokens.COIN_PURCHASE_COUNT_S)


## The one-line message toast of 4.4, reused ("Not enough coins").
func show_message(text: String) -> void:
	_last_message = text
	var toast: MessageToast = MessageToast.new()
	toast.setup(text)
	toast.play(_toast_layer, CurrentView.system_reduce_motion())


func last_message() -> String:
	return _last_message


func _shake_pill() -> void:
	if _pill_tween != null and _pill_tween.is_valid():
		_pill_tween.kill()
	_pill.position.x = _pill_x
	var step: float = UiTokens.SHOP_SHAKE_S / 4.0
	_pill_tween = create_tween()
	_pill_tween.tween_property(_pill, "position:x", _pill_x + UiTokens.SHOP_SHAKE_PX, step)
	_pill_tween.tween_property(_pill, "position:x", _pill_x - UiTokens.SHOP_SHAKE_PX, step * 2.0)
	_pill_tween.tween_property(_pill, "position:x", _pill_x, step)


func is_pill_shaking() -> bool:
	return _pill_tween != null and _pill_tween.is_valid()


## Android Back (and Esc): one press, one step, back to the menu (3.3).
func step_back() -> bool:
	back_pressed.emit()
	return true


func _cue(cue: String, pitch: float = 1.0) -> void:
	if _sound != null:
		_sound.play(cue, pitch)


# --- Read-outs ---------------------------------------------------------------------------

func coin_pill() -> CoinPill:
	return _pill


func back_button() -> Button:
	return _back_button


func action_button() -> SkinActionButton:
	return _action


## The stage (it is still the `SkinPreview`, 3).
func preview() -> SkinPreview:
	return _preview


func strip() -> ScrollContainer:
	return _strip


func strip_drag() -> DragScroll:
	return _drag


func chips_row() -> HBoxContainer:
	return _chips


func chip_buttons() -> Array[Button]:
	return _chip_buttons


func cards() -> Array[SkinCard]:
	return _card_nodes


func card_for(skin_id: String) -> SkinCard:
	for card: SkinCard in _card_nodes:
		if card.skin_id == skin_id:
			return card
	return null


## The coin pill's box (the pill itself since Phase 3: it is placed in the layout).
func pill_holder() -> Control:
	return _pill


func title_ribbon() -> TextureRect:
	return _title


func title_label() -> Label:
	return _title_text


func backdrop() -> DeepBackdrop:
	return _backdrop


## Every looping tween of the screen (the rays, the stage's light), for the
## hidden-screen checks.
func looping_tweens() -> Array[Tween]:
	return _backdrop.looping_tweens() + _preview.looping_tweens()
