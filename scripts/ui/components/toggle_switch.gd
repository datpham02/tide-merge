class_name ToggleSwitch
extends Button
## One on/off setting as a labelled row with a switch at its right (phase4-screens.md
## 6.2; SOU-248): the row is drawn on `settings_row` (nine-patch 40 / 40 / 40 / 48), the
## on/off icon 56 and the label 44 navy at the left, the switch at the right 24 in. The
## switch is two pictures: the track (`switch_track_off` grey / `switch_track_on` green,
## 144 x 80) and the knob (`switch_knob` 68), which slides 64 px in SWITCH_SLIDE_S. The
## state is told three ways: the knob's side, the track's colour and the icon.
##
## The whole row is the touch target. `set_value` jumps with no `toggled`, so loading
## the store never writes it back. Emits the stock `toggled(bool)` signal. The label
## shrinks in steps of 2 down to 30 so it never meets the switch (Board, SOU-245), and
## is placed again after its font size changes. Nothing runs while it is hidden: a slide
## in progress jumps to its end.

const ROW_ART: Texture2D = preload("res://assets/ui/art/phase4/settings_row.png")
const TRACK_OFF: Texture2D = preload("res://assets/ui/art/phase4/switch_track_off.png")
const TRACK_ON: Texture2D = preload("res://assets/ui/art/phase4/switch_track_on.png")
const KNOB_ART: Texture2D = preload("res://assets/ui/art/phase4/switch_knob.png")
const PLATE_STATES: Array[String] = ["normal", "hover", "pressed", "hover_pressed", "disabled"]
const FONT_STATES: Array[String] = ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]

@export var label_text: String = ""
@export var icon_on: Texture2D
@export var icon_off: Texture2D
## When false the text is just the label (no ": On" suffix).
@export var show_state_text: bool = true

## 0 (off) .. 1 (on): the knob position, tweened when the value changes.
var _knob: float = 0.0
var _tween: Tween
var _track: TextureRect = null
var _knob_art: TextureRect = null


func _ready() -> void:
	toggle_mode = true
	# The row's width comes from its column (808 or 396), not from its words: the label is
	# fitted to the room left (it never needs clipping after the fit).
	clip_text = true
	_style_row()
	_track = _picture("Track", UiTokens.SWITCH_TRACK)
	_knob_art = _picture("Knob", Vector2.ONE * UiTokens.SWITCH_KNOB)
	_knob_art.texture = KNOB_ART
	toggled.connect(_on_toggled)
	resized.connect(_place)
	_knob = 1.0 if button_pressed else 0.0
	_refresh(button_pressed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_finish_slide()


func set_value(on: bool) -> void:
	set_pressed_no_signal(on)
	_kill_tween()
	_knob = 1.0 if on else 0.0
	_refresh(on)


## The track's picture now: `switch_track_on` when on.
func track_texture() -> Texture2D:
	return _track.texture if _track != null else null


## The track and the knob (tests).
func track() -> TextureRect:
	return _track


func knob() -> TextureRect:
	return _knob_art


## True while the knob slides.
func is_sliding() -> bool:
	return _tween != null and _tween.is_valid()


## The label's font size after the fit (44 down to 30).
func label_font_size() -> int:
	return get_theme_font_size("font_size")


## The room the label has: the row less its left inset, the icon and its gap, and the
## switch with its inset and the Board's gap.
func label_room() -> float:
	var left: float = UiTokens.SETTINGS_ROW_INSET
	if icon != null:
		left += float(UiTokens.SETTINGS_ROW_ICON + UiTokens.SETTINGS_ROW_ICON_GAP)
	return size.x - left - _switch_reserve()


## The label's width at its fitted size.
func label_width() -> float:
	var font: Font = get_theme_font("font")
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label_font_size()).x


func _on_toggled(on: bool) -> void:
	_refresh(on)
	_kill_tween()
	var target: float = 1.0 if on else 0.0
	if not is_inside_tree() or not is_visible_in_tree():
		_knob = target
		_place()
		return
	_tween = create_tween()
	_tween.tween_method(_set_knob, _knob, target, UiTokens.SWITCH_SLIDE_S)


func _set_knob(value: float) -> void:
	_knob = value
	_place()


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


## A slide in progress jumps to the end (the screen was hidden).
func _finish_slide() -> void:
	if not is_sliding():
		return
	_kill_tween()
	_knob = 1.0 if button_pressed else 0.0
	_place()


func _refresh(on: bool) -> void:
	text = ("%s: %s" % [label_text, "On" if on else "Off"]) if show_state_text else label_text
	if icon_on != null and icon_off != null:
		icon = icon_on if on else icon_off
	if _track != null:
		_track.texture = TRACK_ON if on else TRACK_OFF
	_fit_label()
	_place()


## The label shrinks in steps of 2 from 44 to 30 to fit its room.
func _fit_label() -> void:
	if not is_inside_tree():
		return
	var font: Font = get_theme_font("font")
	var room: float = label_room()
	var fitted: int = UiTokens.SETTINGS_ROW_FONT
	while fitted > UiTokens.SETTINGS_ROW_FONT_MIN and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > room:
		fitted -= UiTokens.SETTINGS_ROW_FONT_STEP
	if fitted != label_font_size():
		add_theme_font_size_override("font_size", fitted)


## The track at the right 24 in, centred on the plate's label row; the knob on it.
func _place() -> void:
	if _track == null:
		return
	var track_size: Vector2 = UiTokens.SWITCH_TRACK
	var centre_y: float = UiTokens.SETTINGS_ROW_TEXT_Y if size.y >= UiTokens.SETTINGS_ROW_HEIGHT - 0.5 else size.y * 0.5
	_track.size = track_size
	_track.position = Vector2(size.x - UiTokens.SETTINGS_ROW_INSET - track_size.x, centre_y - track_size.y * 0.5)
	var side: float = UiTokens.SWITCH_KNOB
	var knob_centre_x: float = UiTokens.SWITCH_KNOB_OFF_X + UiTokens.SWITCH_KNOB_TRAVEL * _knob
	_knob_art.size = Vector2.ONE * side
	_knob_art.position = _track.position + Vector2(knob_centre_x - side * 0.5, (track_size.y - side) * 0.5)
	_fit_label()


func _switch_reserve() -> float:
	return UiTokens.SWITCH_TRACK.x + UiTokens.SETTINGS_ROW_INSET + UiTokens.SETTINGS_LABEL_GAP


func _picture(node_name: String, box: Vector2) -> TextureRect:
	var picture: TextureRect = TextureRect.new()
	picture.name = node_name
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.size = box
	add_child(picture, false, Node.INTERNAL_MODE_BACK)
	return picture


## The row plate for every state (the state is the switch, not the plate); the icon 56
## and the label 44 navy at the left, centred on the plate's label row (y 64 of 136).
func _style_row() -> void:
	var plate: StyleBoxTexture = StyleBoxTexture.new()
	plate.texture = ROW_ART
	plate.texture_margin_left = UiTokens.SETTINGS_ROW_MARGINS.x
	plate.texture_margin_top = UiTokens.SETTINGS_ROW_MARGINS.y
	plate.texture_margin_right = UiTokens.SETTINGS_ROW_MARGINS.z
	plate.texture_margin_bottom = UiTokens.SETTINGS_ROW_MARGINS.w
	plate.content_margin_left = UiTokens.SETTINGS_ROW_INSET
	plate.content_margin_right = _switch_reserve()
	plate.content_margin_top = 0.0
	plate.content_margin_bottom = maxf(UiTokens.SETTINGS_ROW_HEIGHT - UiTokens.SETTINGS_ROW_TEXT_Y * 2.0, 0.0)
	for state: String in PLATE_STATES:
		add_theme_stylebox_override(state, plate)
	for state: String in FONT_STATES:
		add_theme_color_override(state, UiTokens.NAVY)
	add_theme_constant_override("outline_size", 0)
	add_theme_constant_override("icon_max_width", UiTokens.SETTINGS_ROW_ICON)
	add_theme_constant_override("h_separation", UiTokens.SETTINGS_ROW_ICON_GAP)
	add_theme_font_size_override("font_size", UiTokens.SETTINGS_ROW_FONT)
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	expand_icon = false
