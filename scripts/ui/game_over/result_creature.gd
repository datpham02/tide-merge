class_name ResultCreature
extends Control
## One creature on Game Over and the level results (phase4-screens.md 2.1 items 6a and
## 7): the game's own `PieceVisual` in the equipped set, without its bubble (`BubbleBack`
## and `BubbleFront` hidden, as Home and Phases 2 and 3), scaled so its visible body fits
## a `body_side` square centred at `anchor` (fractions of this Control's size). The
## blink runs only while the creature is on screen.

## The body box side in px (136 for the largest creature, 64 in the Book row).
@export var body_side: float = UiTokens.RESULT_CREATURE_BODY
## Where the body's centre sits, as fractions of this Control's size.
@export var anchor: Vector2 = Vector2(0.5, 0.5)

var shown_size: int = 0

var _visual: PieceVisual = null
var _body: Rect2 = Rect2()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_place)
	visibility_changed.connect(_update_processing)


## `creature_size` 1..max_size draws that creature; anything else clears the view.
func show_creature(creature_size: int, balance: Balance, textures: CreatureTextures) -> void:
	if _visual != null:
		remove_child(_visual)
		_visual.queue_free()
		_visual = null
	shown_size = 0
	if balance == null or creature_size < 1 or creature_size > balance.max_size():
		return
	shown_size = creature_size
	_visual = PieceVisual.new()
	_visual.name = "Creature"
	_visual.setup(creature_size, balance, textures, CreatureTextures.BUBBLE_RADIUS)
	for layer: String in ["Squash/BubbleBack", "Squash/BubbleFront"]:
		var node: CanvasItem = _visual.get_node_or_null(layer) as CanvasItem
		if node != null:
			node.visible = false
	add_child(_visual)
	var base: Sprite2D = _visual.get_node_or_null("Squash/Base") as Sprite2D
	if base != null and base.texture != null:
		var used: Rect2 = MenuOceanLife.opaque_rect(base.texture)
		_body = Rect2(used.position - base.texture.get_size() * 0.5, used.size)
	else:
		_body = Rect2(-Vector2.ONE * CreatureTextures.BUBBLE_RADIUS, Vector2.ONE * CreatureTextures.BUBBLE_RADIUS * 2.0)
	_place()
	_update_processing()


## The drawn creature (tests), null when none is shown.
func visual() -> PieceVisual:
	return _visual


## The visible body's rectangle in this Control's coordinates (tests).
func body_rect() -> Rect2:
	if _visual == null:
		return Rect2()
	var factor: float = CreatureTextures.scale_for_radius(_visual.radius_px)
	return Rect2(_visual.position + _body.position * factor, _body.size * factor)


func _place() -> void:
	if _visual == null or _body.size.x <= 0.0 or _body.size.y <= 0.0:
		return
	var fit: float = body_side / maxf(_body.size.x, _body.size.y)
	_visual.set_radius(CreatureTextures.BUBBLE_RADIUS * fit)
	# The body's centre (not the texture's) lands on the anchor point.
	_visual.position = size * anchor - _body.get_center() * fit


func _update_processing() -> void:
	if _visual != null:
		_visual.process_mode = Node.PROCESS_MODE_INHERIT if is_visible_in_tree() else Node.PROCESS_MODE_DISABLED
