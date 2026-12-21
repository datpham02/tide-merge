class_name SegmentedControl
extends HBoxContainer
## A row of mutually exclusive options (None / Tilt / Tide / Both, the test ad and
## leaderboard modes). Exactly one is selected. `select` updates it without a signal, so
## showing a stored value never writes it back; touching a segment emits
## `selection_changed(id)` once.
##
## Phase 4 (phase4-screens.md 6.2; SOU-248): the segments are Phase 2 `tab_plate` chips
## of equal width, 12 apart, 136 tall (the trough is gone); the selected one is on the
## raised gold `tab_plate_on`. The label is 40 navy on both plates (Board: never white on
## light blue), its line at y 60 on both plates: centred on each face within 2 px and on
## one line across the row (Board, SOU-248 render review). A toggled button shows its
## pressed style, so the plate follows the selection with no code.

signal selection_changed(id: String)

const PLATE: Texture2D = preload("res://assets/ui/art/phase2/tab_plate.png")
const PLATE_ON: Texture2D = preload("res://assets/ui/art/phase2/tab_plate_on.png")
const FONT_STATES: Array[String] = ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]

## Option ids (the values stored) and the labels shown, in order.
@export var option_ids: PackedStringArray = PackedStringArray()
@export var option_labels: PackedStringArray = PackedStringArray()

var selected_id: String = ""

var _buttons: Dictionary = {}
var _group: ButtonGroup = ButtonGroup.new()


func _ready() -> void:
	add_theme_constant_override("separation", UiTokens.SEGMENT_GAP)
	custom_minimum_size.y = UiTokens.SEGMENT_HEIGHT
	_group.allow_unpress = false
	var off: StyleBoxTexture = _plate(PLATE, UiTokens.SEGMENT_TEXT_Y)
	var on: StyleBoxTexture = _plate(PLATE_ON, UiTokens.SEGMENT_TEXT_Y)
	for index: int in range(option_ids.size()):
		var id: String = option_ids[index]
		var button: Button = Button.new()
		button.name = id.capitalize().replace(" ", "")
		button.toggle_mode = true
		button.button_group = _group
		button.text = option_labels[index] if index < option_labels.size() else id
		button.clip_text = true
		button.custom_minimum_size = Vector2(0.0, UiTokens.SEGMENT_HEIGHT)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.size_flags_stretch_ratio = 1.0
		for state: String in ["normal", "hover", "disabled"]:
			button.add_theme_stylebox_override(state, off)
		for state: String in ["pressed", "hover_pressed"]:
			button.add_theme_stylebox_override(state, on)
		for state: String in FONT_STATES:
			button.add_theme_color_override(state, UiTokens.NAVY)
		button.add_theme_constant_override("outline_size", 0)
		button.add_theme_font_size_override("font_size", UiTokens.SEGMENT_FONT)
		button.toggled.connect(_on_toggled.bind(id))
		add_child(button)
		_buttons[id] = button
	if selected_id != "":
		select(selected_id)


## Selects `id` without emitting `selection_changed`. An unknown id clears it.
func select(id: String) -> void:
	selected_id = id
	for key: String in _buttons.keys():
		(_buttons[key] as Button).set_pressed_no_signal(key == id)


func button_for(id: String) -> Button:
	return _buttons.get(id) as Button


func buttons() -> Array[Button]:
	var list: Array[Button] = []
	for key: String in _buttons.keys():
		list.append(_buttons[key] as Button)
	return list


## The plate the chip of `id` shows now: `tab_plate_on` when selected, else `tab_plate`.
func plate_of(id: String) -> Texture2D:
	var button: Button = button_for(id)
	if button == null:
		return null
	return PLATE_ON if button.button_pressed else PLATE


func _on_toggled(on: bool, id: String) -> void:
	if not on:
		return
	selected_id = id
	selection_changed.emit(id)


## A nine-patch chip whose content area is centred on `text_y` of the 136 px chip.
func _plate(art: Texture2D, text_y: float) -> StyleBoxTexture:
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = art
	style.texture_margin_left = UiTokens.SEGMENT_MARGINS.x
	style.texture_margin_top = UiTokens.SEGMENT_MARGINS.y
	style.texture_margin_right = UiTokens.SEGMENT_MARGINS.z
	style.texture_margin_bottom = UiTokens.SEGMENT_MARGINS.w
	style.content_margin_left = UiTokens.SEGMENT_SIDE
	style.content_margin_right = UiTokens.SEGMENT_SIDE
	style.content_margin_top = 0.0
	style.content_margin_bottom = maxf(UiTokens.SEGMENT_HEIGHT - text_y * 2.0, 0.0)
	return style
