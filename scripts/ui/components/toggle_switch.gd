class_name ToggleSwitch
extends Button
## One on/off setting as a labelled row with a switch on the right: "Sound: On",
## the matching on/off icon, and a green track when on. The whole row is the
## touch target. `set_value` updates it without firing `toggled`, so loading
## the store never writes it back. Emits the stock `toggled(bool)` signal.

@export var label_text: String = ""
@export var icon_on: Texture2D
@export var icon_off: Texture2D
## When false the text is just the label (no ": On" suffix).
@export var show_state_text: bool = true

## 0 (off) .. 1 (on): the knob position, tweened when the value changes.
var _knob: float = 0.0
var _tween: Tween


func _ready() -> void:
	toggle_mode = true
	toggled.connect(_on_toggled)
	_knob = 1.0 if button_pressed else 0.0
	_refresh(button_pressed)


func set_value(on: bool) -> void:
	set_pressed_no_signal(on)
	_knob = 1.0 if on else 0.0
	_refresh(on)
	queue_redraw()


func _on_toggled(on: bool) -> void:
	_refresh(on)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if not is_inside_tree():
		_knob = 1.0 if on else 0.0
		return
	_tween = create_tween()
	_tween.tween_method(_set_knob, _knob, 1.0 if on else 0.0, 0.12)


func _set_knob(value: float) -> void:
	_knob = value
	queue_redraw()


func _refresh(on: bool) -> void:
	text = ("%s: %s" % [label_text, "On" if on else "Off"]) if show_state_text else label_text
	if icon_on != null and icon_off != null:
		icon = icon_on if on else icon_off


func _draw() -> void:
	var track_size: Vector2 = UiTokens.TOGGLE_TRACK
	var track: Rect2 = Rect2(size.x - track_size.x - UiTokens.SPACE_3, (size.y - track_size.y) * 0.5, track_size.x, track_size.y)
	var radius: float = track_size.y * 0.5
	var track_style: StyleBoxFlat = StyleBoxFlat.new()
	track_style.bg_color = UiTokens.GREY_OFF.lerp(UiTokens.SOFT_GREEN, _knob)
	track_style.border_color = UiTokens.NAVY
	track_style.set_border_width_all(UiTokens.BORDER_THIN)
	track_style.set_corner_radius_all(int(radius))
	# Soft shadow under the track, then the track with a darker inner top edge.
	track_style.shadow_color = Color(UiTokens.NAVY, 0.3)
	track_style.shadow_size = 1
	track_style.shadow_offset = Vector2(0.0, 6.0)
	draw_style_box(track_style, track)
	var inner: StyleBoxFlat = StyleBoxFlat.new()
	inner.bg_color = UiTokens.GREY_OFF.lerp(UiTokens.SOFT_GREEN_DARK, _knob)
	inner.bg_color.a = 0.5
	inner.set_corner_radius_all(int(radius))
	draw_style_box(inner, Rect2(track.position + Vector2(8.0, 8.0), Vector2(track.size.x - 16.0, 14.0)))
	var knob_radius: float = radius - 9.0
	var knob_x: float = lerpf(track.position.x + radius, track.end.x - radius, _knob)
	var centre: Vector2 = Vector2(knob_x, track.position.y + radius)
	# White knob with its own shadow.
	draw_circle(centre + Vector2(0.0, 7.0), knob_radius + 2.0, Color(UiTokens.NAVY, 0.28), true, -1.0, true)
	draw_circle(centre, knob_radius, UiTokens.NAVY, true, -1.0, true)
	draw_circle(centre, knob_radius - UiTokens.BORDER_THIN, UiTokens.WHITE, true, -1.0, true)
	draw_circle(centre + Vector2(0.0, 5.0), knob_radius - UiTokens.BORDER_THIN - 6.0, Color(UiTokens.CREAM_SHADE, 0.55), true, -1.0, true)
	draw_circle(centre - Vector2(0.0, 3.0), knob_radius - UiTokens.BORDER_THIN - 7.0, UiTokens.WHITE, true, -1.0, true)
