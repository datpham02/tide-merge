class_name UiMotion
extends RefCounted
## Light UI motion shared by all four screens: a button press scales to 0.95,
## a panel opens with a 0.24 s pop (POP_TIME), and the score bumps to 1.15 and back
## over 0.15 s. Phase 4 (phase4-screens.md 2.4, 3.4, 8) adds the sparkle burst of the
## results. Nothing here touches gameplay or blocks input.

const PRESS_SCALE: float = 0.95
const PRESS_TIME: float = 0.06
const POP_TIME: float = 0.24
const POP_FROM: float = 0.92
const BUMP_PEAK: float = 1.15
const BUMP_TIME: float = 0.15
## Main menu entry (section 11): four elements, each rising MENU_RISE_PX into place
## while fading in over MENU_ELEMENT_S, one MENU_STAGGER_S after the other.
const MENU_ELEMENT_COUNT: int = 4
const MENU_RISE_PX: float = 24.0
const MENU_ELEMENT_S: float = 0.25
const MENU_STAGGER_S: float = 0.06
const MENU_ENTRY_TOTAL_S: float = MENU_ELEMENT_S + MENU_STAGGER_S * float(MENU_ELEMENT_COUNT - 1)
## Play breathes while idle: 1.0 to MENU_BREATH_PEAK and back over MENU_BREATH_S.
const MENU_BREATH_PEAK: float = 1.04
const MENU_BREATH_S: float = 1.6


## Gives every button under `root` the press-scale feedback.
static func wire_buttons(root: Node) -> void:
	for node: Node in root.find_children("*", "BaseButton", true, false):
		wire_button(node as BaseButton)


static func wire_button(button: BaseButton) -> void:
	button.pivot_offset = button.size * 0.5
	button.resized.connect(func() -> void: button.pivot_offset = button.size * 0.5)
	button.button_down.connect(_scale_to.bind(button, PRESS_SCALE))
	button.button_up.connect(_scale_to.bind(button, 1.0))


## Panel-open pop: scales up from 0.92 and fades in over POP_TIME (0.24 s).
static func pop(control: Control) -> void:
	if control == null or not control.is_inside_tree():
		return
	control.pivot_offset = Vector2(control.size.x * 0.5, control.size.y * 0.7)
	control.scale = Vector2.ONE * POP_FROM
	control.modulate.a = 0.0
	var tween: Tween = control.create_tween().set_parallel(true)
	tween.tween_property(control, "scale", Vector2.ONE, POP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "modulate:a", 1.0, POP_TIME)


## Score bump: up to 1.15 and back over 0.15 s in total.
static func bump(control: Control) -> void:
	if control == null or not control.is_inside_tree():
		return
	if control.has_meta("bump_tween"):
		var old: Variant = control.get_meta("bump_tween")
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
	control.pivot_offset = control.size * 0.5
	control.scale = Vector2.ONE
	var tween: Tween = control.create_tween()
	tween.tween_property(control, "scale", Vector2.ONE * BUMP_PEAK, BUMP_TIME * 0.5).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "scale", Vector2.ONE, BUMP_TIME * 0.5).set_ease(Tween.EASE_IN)
	control.set_meta("bump_tween", tween)


## One sparkle burst (phase4-screens.md 2.4, 3.4): `count` copies of `texture` in a
## `box` px square leave `centre` (in `layer`'s coordinates) at evenly spaced angles,
## travel `reach` px over `seconds` while fading out, and are freed at the end. The
## burst is one Control tagged with the meta "sparkle_burst"; freeing it (a screen's
## close) stops its tween with it.
static func sparkle_burst(layer: Control, centre: Vector2, count: int, reach: float, seconds: float, texture: Texture2D, box: float) -> Control:
	var burst: Control = Control.new()
	burst.name = "SparkleBurst"
	burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	burst.set_meta("sparkle_burst", true)
	layer.add_child(burst)
	var pieces: Array[TextureRect] = []
	var directions: Array[Vector2] = []
	for index: int in range(count):
		var angle: float = TAU * float(index) / float(maxi(count, 1))
		var piece: TextureRect = TextureRect.new()
		piece.name = "Sparkle%d" % index
		piece.texture = texture
		piece.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		piece.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
		piece.size = Vector2.ONE * box
		piece.pivot_offset = Vector2.ONE * box * 0.5
		piece.rotation = angle
		piece.position = centre - Vector2.ONE * box * 0.5
		burst.add_child(piece)
		pieces.append(piece)
		directions.append(Vector2.from_angle(angle))
	var step: Callable = func(progress: float) -> void:
		var travelled: float = reach * (1.0 - pow(1.0 - progress, 2.0))
		for index: int in range(pieces.size()):
			pieces[index].position = centre + directions[index] * travelled - Vector2.ONE * box * 0.5
			pieces[index].modulate.a = 1.0 - progress
	var tween: Tween = burst.create_tween()
	tween.tween_method(step, 0.0, 1.0, seconds)
	tween.tween_callback(burst.queue_free)
	return burst


## The sparkle nodes alive under `root` now (bursts not yet freed).
static func live_sparkles(root: Node) -> int:
	var count: int = 0
	# Found by meta, not by name: a second burst under the same parent is renamed.
	for node: Node in root.find_children("*", "Control", true, false):
		if node.has_meta("sparkle_burst") and not node.is_queued_for_deletion():
			count += node.get_child_count()
	return count


## Frees every sparkle burst under `root` at once (a screen closing).
static func free_sparkles(root: Node) -> void:
	for node: Node in root.find_children("*", "Control", true, false):
		if node.has_meta("sparkle_burst"):
			node.get_parent().remove_child(node)
			node.queue_free()


static func _scale_to(button: Control, factor: float) -> void:
	if not button.is_inside_tree():
		return
	var tween: Tween = button.create_tween()
	tween.tween_property(button, "scale", Vector2.ONE * factor, PRESS_TIME)
