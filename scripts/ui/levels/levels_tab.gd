class_name LevelsTab
extends Button
## A tab of the Levels screen (phase4-screens.md 7.1 item 5; SOU-249): 468 x 136, the
## selected one on the raised gold `tab_plate_on`, the other on the light blue `tab_plate`;
## the word 52 navy on both (Board: unselected tab words are navy, never white on light
## blue). A locked tab (Events before 3-5) shows `state_lock` 44 before its word, the two
## centred as one group. The plate, the lock and the word are on an inner **face**, so the
## locked shake moves the face and never the tab's rectangle (part 8: today's tween of
## `position:x` is the defect this fixes). The button keeps its `text` (focus, tests and
## screen readers) and draws nothing itself but the theme's focus ring.

const PLATE: Texture2D = preload("res://assets/ui/art/phase2/tab_plate.png")
const PLATE_ON: Texture2D = preload("res://assets/ui/art/phase2/tab_plate_on.png")
const LOCK_ART: Texture2D = preload("res://assets/ui/art/phase2/state_lock.png")
const FONT_STATES: Array[String] = ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color", "font_outline_color"]
const PLATE_STATES: Array[String] = ["normal", "hover", "pressed", "hover_pressed", "disabled"]

var _selected: bool = false
var _locked: bool = false
var _face: Control = null
var _plate: NinePatchRect = null
var _group: HBoxContainer = null
var _lock: TextureRect = null
var _word: Label = null
var _shake: Tween = null


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = UiTokens.LEVELS_TAB
	var empty: StyleBoxEmpty = StyleBoxEmpty.new()
	for state: String in PLATE_STATES:
		add_theme_stylebox_override(state, empty)
	for state: String in FONT_STATES:
		add_theme_color_override(state, Color(0.0, 0.0, 0.0, 0.0))
	_face = Control.new()
	_face.name = "Face"
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.show_behind_parent = true
	add_child(_face)
	_plate = NinePatchRect.new()
	_plate.name = "Plate"
	_plate.texture = PLATE
	_plate.patch_margin_left = int(UiTokens.SEGMENT_MARGINS.x)
	_plate.patch_margin_top = int(UiTokens.SEGMENT_MARGINS.y)
	_plate.patch_margin_right = int(UiTokens.SEGMENT_MARGINS.z)
	_plate.patch_margin_bottom = int(UiTokens.SEGMENT_MARGINS.w)
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.add_child(_plate)
	_group = ResultKit.make_group("Group", UiTokens.LEVELS_TAB_LOCK_GAP)
	_face.add_child(_group)
	_lock = ResultKit.make_icon("Lock", LOCK_ART, float(UiTokens.LEVELS_TAB_LOCK))
	_lock.visible = false
	_group.add_child(_lock)
	_word = ResultKit.make_label("Word", "", UiTokens.LEVELS_TAB_FONT)
	_group.add_child(_word)
	resized.connect(_place)


## `words` on the tab (the word is drawn by the face).
func setup(words: String) -> void:
	text = words
	_word.text = words
	_place()


func set_selected(on: bool) -> void:
	_selected = on
	_plate.texture = PLATE_ON if on else PLATE


func is_selected() -> bool:
	return _selected


## The plate's picture: `tab_plate_on` when selected, else `tab_plate`.
func plate_texture() -> Texture2D:
	return _plate.texture


func set_locked(on: bool) -> void:
	_locked = on
	_lock.visible = on
	_place()


func is_locked() -> bool:
	return _locked


func lock_icon() -> TextureRect:
	return _lock


func word_label() -> Label:
	return _word


## The inner face (the plate, the lock and the word) that the shake moves.
func face() -> Control:
	return _face


## 0.15 s sideways shake of the face (12 px), as a locked node's.
func shake() -> void:
	if _shake != null and _shake.is_valid():
		_shake.kill()
	_face.position.x = 0.0
	_shake = create_tween()
	var step: float = UiTokens.LEVEL_SHAKE_S / 4.0
	_shake.tween_property(_face, "position:x", UiTokens.LEVEL_SHAKE_PX, step)
	_shake.tween_property(_face, "position:x", -UiTokens.LEVEL_SHAKE_PX, step * 2.0)
	_shake.tween_property(_face, "position:x", 0.0, step)


func is_shaking() -> bool:
	return _shake != null and _shake.is_valid()


## Ends the shake at once (the screen closes).
func stop_shake() -> void:
	if _shake != null and _shake.is_valid():
		_shake.kill()
	_shake = null
	_face.position.x = 0.0


## The face fills the tab; the group is centred on the plates' text line (y 60 of 136: the
## blue face's centre is 62, the raised gold one's 58).
func _place() -> void:
	_face.size = size
	_plate.position = Vector2.ZERO
	_plate.size = size
	var line: float = UiTokens.SEGMENT_TEXT_Y * size.y / UiTokens.SEGMENT_HEIGHT if size.y > 0.0 else UiTokens.SEGMENT_TEXT_Y
	ResultKit.refresh_group(_group, Rect2(0.0, line - size.y * 0.5, size.x, size.y))
