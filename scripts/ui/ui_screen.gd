class_name UiScreen
extends Control
## Base of every M1 screen. A screen is a full-rect Control with a `%Safe`
## MarginContainer that holds its content. `UiRoot` pushes the device safe-area
## insets into it, so content stays clear of notches and gesture bars while a
## dim or background layer can still cover the whole screen.

## Default gap kept to the top and bottom screen edge before the safe-area
## inset is added (base px); a screen can override it in its scene.
const EDGE_MARGIN: int = 32

@export var edge_top: int = EDGE_MARGIN
@export var edge_bottom: int = EDGE_MARGIN

@onready var _safe: MarginContainer = %Safe


## Insets are in base-viewport pixels.
func set_insets(top: float, bottom: float) -> void:
	_safe.add_theme_constant_override("margin_top", edge_top + int(top))
	_safe.add_theme_constant_override("margin_bottom", edge_bottom + int(bottom))


func open() -> void:
	var was_open: bool = visible
	visible = true
	if not was_open and _safe != null:
		UiMotion.pop(_safe)


func close() -> void:
	visible = false


func is_open() -> bool:
	return visible
