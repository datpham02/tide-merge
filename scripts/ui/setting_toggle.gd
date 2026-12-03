class_name SettingToggle
extends Button
## One on/off setting as a wide toggle button: "Sound: On" with the matching
## on/off icon. Pressed (accent colour) means on. `set_value` updates it
## without firing `toggled`, so loading the store never writes it back.

@export var label_text: String = ""
@export var icon_on: Texture2D
@export var icon_off: Texture2D


func _ready() -> void:
	toggle_mode = true
	toggled.connect(_refresh)
	_refresh(button_pressed)


func set_value(on: bool) -> void:
	set_pressed_no_signal(on)
	_refresh(on)


func _refresh(on: bool) -> void:
	text = "%s: %s" % [label_text, "On" if on else "Off"]
	if icon_on != null and icon_off != null:
		icon = icon_on if on else icon_off
