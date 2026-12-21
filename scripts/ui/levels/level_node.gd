class_name LevelNode
extends Button
## One level on the map (m3-design.md 7.2): a round 136 px button with its number and
## one of three states: locked (grey, a lock, no number), open (gold ring; the first
## uncleared one pulses) or cleared (blue ring). The 5th level of a tier wears the
## finale ring, a larger purple ring around the node. The three star slots of a
## cleared node are drawn by the map under it (`LevelStars`), not here.
##
## A tap on a locked node shakes it for `LEVEL_SHAKE_S` and does nothing else: the
## map decides, this node only shows (`shake`).

enum State { LOCKED, OPEN, CLEARED }

## Phase 4 (phase4-screens.md 7.2; SOU-249): `node_locked`, `node_open`, `node_cleared`
## (pictures 136, the number 68 navy centred on the art's (68, 66)) and `node_finale_ring`
## 176 behind node 5. The pulse and the shake are unchanged (part 8).
const ART_LOCKED: Texture2D = preload("res://assets/ui/art/phase4/node_locked.png")
const ART_OPEN: Texture2D = preload("res://assets/ui/art/phase4/node_open.png")
const ART_CLEARED: Texture2D = preload("res://assets/ui/art/phase4/node_cleared.png")
const ART_FINALE_RING: Texture2D = preload("res://assets/ui/art/phase4/node_finale_ring.png")

var level_id: String = ""
var state: State = State.LOCKED
var is_finale: bool = false
## The first uncleared level: its ring pulses.
var is_next: bool = false

var _face: Control = null
var _art: TextureRect = null
var _ring: TextureRect = null
var _number: Label = null
var _pulse_tween: Tween = null
var _shake_tween: Tween = null


func _init() -> void:
	custom_minimum_size = Vector2.ONE * float(UiTokens.LEVEL_NODE)
	flat = true
	focus_mode = Control.FOCUS_ALL
	# A swipe that starts on a node scrolls the map (SOU-219): the press and the drag
	# go on to the list, and `DragScroll` drops the press when a swipe starts.
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_stylebox_override("focus", _focus_style())
	_face = Control.new()
	_face.name = "Face"
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_face)
	_ring = TextureRect.new()
	_ring.name = "FinaleRing"
	_ring.texture = ART_FINALE_RING
	_ring.position = UiTokens.LEVEL_FINALE_OFFSET
	_ring.size = Vector2.ONE * float(UiTokens.LEVEL_FINALE_RING)
	_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ring.stretch_mode = TextureRect.STRETCH_SCALE
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.visible = false
	_face.add_child(_ring)
	_art = TextureRect.new()
	_art.name = "Art"
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_SCALE
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.add_child(_art)
	_number = Label.new()
	_number.name = "Number"
	_number.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The label's centre on y 66 of the 136 art.
	_number.offset_bottom = -(float(UiTokens.LEVEL_NODE) - UiTokens.LEVEL_NODE_NUMBER_Y * 2.0)
	_number.theme_type_variation = &"SectionLabel"
	_number.add_theme_font_size_override("font_size", UiTokens.LEVEL_NODE_FONT)
	_number.add_theme_color_override("font_color", UiTokens.NAVY)
	_number.add_theme_constant_override("outline_size", 0)
	_number.add_theme_constant_override("shadow_offset_y", 0)
	_number.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.0))
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.add_child(_number)
	resized.connect(_centre_pivot)
	visibility_changed.connect(_update_pulse)
	# Nodes are made after `UiRoot` wired its buttons, so each wires its own press scale.
	UiMotion.wire_button(self)


func _centre_pivot() -> void:
	_face.pivot_offset = size * 0.5


## `number` is the level's number inside its tier (1 to 5). The ring pulses while the
## node is the open one the player should play next.
func setup(id: String, number: int, finale: bool, node_state: State, next: bool) -> void:
	level_id = id
	state = node_state
	is_finale = finale
	is_next = next and node_state == State.OPEN
	_art.texture = [ART_LOCKED, ART_OPEN, ART_CLEARED][node_state]
	_number.text = str(number)
	_number.visible = node_state != State.LOCKED
	_ring.visible = finale
	var words: String = ["locked", "open", "cleared"][node_state]
	accessibility_name = "Level %s, %s" % [id, words]
	_centre_pivot()
	_update_pulse()


## The three states by `ProgressStore` (the map decides which a level has).
static func state_for(index: int, cleared: bool, unlocked_index: int) -> State:
	if index > unlocked_index:
		return State.LOCKED
	return State.CLEARED if cleared else State.OPEN


func is_pulsing() -> bool:
	return _pulse_tween != null and _pulse_tween.is_valid()


func is_shaking() -> bool:
	return _shake_tween != null and _shake_tween.is_valid()


## The finale ring is shown.
func finale_ring_visible() -> bool:
	return _ring.visible


func number_text() -> String:
	return _number.text


func number_visible() -> bool:
	return _number.visible


## The number's label (the Events coins set their own text and size).
func number_label() -> Label:
	return _number


## 0.15 s sideways shake of the face for a tap on a locked node (the button itself
## stays where its container put it).
func shake() -> void:
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_face.position.x = 0.0
	var tween: Tween = create_tween()
	_shake_tween = tween
	var step: float = UiTokens.LEVEL_SHAKE_S / 4.0
	tween.tween_property(_face, "position:x", UiTokens.LEVEL_SHAKE_PX, step)
	tween.tween_property(_face, "position:x", -UiTokens.LEVEL_SHAKE_PX, step * 2.0)
	tween.tween_property(_face, "position:x", 0.0, step)


func _update_pulse() -> void:
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	_pulse_tween = null
	_face.scale = Vector2.ONE
	if not is_next or not is_visible_in_tree():
		return
	var half: float = UiTokens.LEVEL_PULSE_S * 0.5
	var tween: Tween = create_tween().set_loops()
	_pulse_tween = tween
	tween.tween_property(_face, "scale", Vector2.ONE * UiTokens.LEVEL_PULSE_PEAK, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_face, "scale", Vector2.ONE, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## A gold ring around the whole node for keyboard focus (no touch effect).
static func _focus_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	style.set_border_width_all(UiTokens.BORDER)
	style.border_color = UiTokens.GOLD
	style.set_corner_radius_all(UiTokens.RADIUS_PILL)
	style.set_expand_margin_all(6.0)
	return style
