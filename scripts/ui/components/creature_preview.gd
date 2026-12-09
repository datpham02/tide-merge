class_name CreaturePreview
extends Control
## Shows one creature in its bubble, centred in this Control, using the game's
## own `PieceVisual` (same art layers as the pieces in the pool). With
## `porthole` on it sits in a round window with a blue rim (the HUD's Next
## badge); off, it is just the creature (Game Over).

@export var porthole: bool = false:
	set(value):
		porthole = value
		queue_redraw()

## A soft circular spotlight behind the creature (Game Over).
@export var plate: bool = false:
	set(value):
		plate = value
		queue_redraw()

var shown_size: int = 0

var _visual: PieceVisual


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_on_resized)


## `creature_size` is the creature size 1..11; 0 clears the view.
func show_creature(creature_size: int, balance: Balance, textures: CreatureTextures, radius_px: float) -> void:
	if _visual != null:
		remove_child(_visual)
		_visual.queue_free()
		_visual = null
	shown_size = 0
	if creature_size < 1 or balance == null or creature_size > balance.max_size():
		return
	shown_size = creature_size
	_visual = PieceVisual.new()
	_visual.setup(creature_size, balance, textures, radius_px)
	add_child(_visual)
	_recentre()


func _on_resized() -> void:
	_recentre()
	queue_redraw()


func _recentre() -> void:
	if _visual != null:
		_visual.position = size * 0.5


func _draw() -> void:
	if plate and shown_size > 0:
		var middle: Vector2 = size * 0.5
		var reach: float = minf(size.x, size.y) * 0.5
		for ring: int in range(4):
			draw_circle(middle, reach - float(ring) * 14.0, Color(UiTokens.GOLD_LIGHT, 0.12 + 0.07 * float(ring)), true, -1.0, true)
	if not porthole:
		return
	var centre: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5 - 6.0
	draw_circle(centre + Vector2(0.0, float(UiTokens.SHADOW_OFFSET_Y)), radius, UiTokens.SHADOW, true, -1.0, true)
	draw_circle(centre, radius, UiTokens.NAVY, true, -1.0, true)
	draw_circle(centre, radius - float(UiTokens.BORDER), UiTokens.BLUE_BUTTON_DARK, true, -1.0, true)
	draw_circle(centre, radius - 18.0, UiTokens.NAVY, true, -1.0, true)
	draw_circle(centre, radius - 18.0 - float(UiTokens.BORDER_THIN), UiTokens.SKY_LIGHT, true, -1.0, true)
	draw_arc(centre, radius - 12.0, deg_to_rad(200.0), deg_to_rad(250.0), 24, Color(1.0, 1.0, 1.0, 0.7), 6.0, true)
