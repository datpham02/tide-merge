class_name SegmentedControl
extends HBoxContainer
## A row of mutually exclusive options (Motion / Buttons, None / Tilt / Tide /
## Both). Exactly one is selected. `select` updates it without a signal, so
## showing a stored value never writes it back; touching a segment emits
## `selection_changed(id)`.

signal selection_changed(id: String)

## Option ids (the values stored) and the labels shown, in order.
@export var option_ids: PackedStringArray = PackedStringArray()
@export var option_labels: PackedStringArray = PackedStringArray()

var selected_id: String = ""

var _buttons: Dictionary = {}
var _group: ButtonGroup = ButtonGroup.new()


## Padding between the rounded container and the segments (px).
const TROUGH_PAD: int = 14


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	custom_minimum_size.y = float(UiTokens.TOUCH_MIN + TROUGH_PAD * 2)
	_add_spacer()
	for index: int in range(option_ids.size()):
		var id: String = option_ids[index]
		var button: Button = Button.new()
		button.name = id.capitalize().replace(" ", "")
		button.theme_type_variation = &"SegmentButton"
		button.toggle_mode = true
		button.button_group = _group
		button.text = option_labels[index] if index < option_labels.size() else id
		button.custom_minimum_size = Vector2(0.0, float(UiTokens.TOUCH_MIN))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.size_flags_stretch_ratio = 1.0
		button.toggled.connect(_on_toggled.bind(id))
		add_child(button)
		_buttons[id] = button
	_add_spacer()
	if selected_id != "":
		select(selected_id)


## One rounded container behind all segments (equal widths come from the
## expand-fill flags above).
func _draw() -> void:
	var trough: StyleBoxFlat = StyleBoxFlat.new()
	trough.bg_color = UiTokens.CREAM_SHADE
	trough.border_color = UiTokens.NAVY
	trough.set_border_width_all(UiTokens.BORDER_THIN)
	trough.set_corner_radius_all(UiTokens.RADIUS_M + 8)
	draw_style_box(trough, Rect2(Vector2.ZERO, size))


func _add_spacer() -> void:
	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(2.0, 0.0)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(spacer)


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


func _on_toggled(on: bool, id: String) -> void:
	if not on:
		return
	selected_id = id
	selection_changed.emit(id)
