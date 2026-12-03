class_name CreatureView
extends Control
## Shows one creature in its bubble, centred in this Control, using the game's
## own `PieceVisual` (same art layers as the pieces in the pool). Used by the
## HUD's Next preview and by the Game Over screen.

var shown_size: int = 0

var _visual: PieceVisual


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_recentre)


## `size` is the creature size 1..11; 0 clears the view.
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


func _recentre() -> void:
	if _visual != null:
		_visual.position = size * 0.5
