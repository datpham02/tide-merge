extends Node
## Main scene root. M1 launches straight into a new game (m1-design.md
## section 10, open question 1: no title screen). The game scene is instanced
## as the child `Game`; the real screens (`Ui`, SOU-111) sit beside it and
## listen to `GameEvents`.

const GAME_NODE: String = "Game"
## The SOU-110 placeholder HUD inside the game scene (`scenes/game/game.tscn`).
## It is only for running the game scene on its own.
const PLACEHOLDER_HUD: String = "Game/HUD"


func _ready() -> void:
	if not has_node(GAME_NODE):
		push_error("Main: the game scene is missing")
		return
	_hide_placeholder_hud()


## The real UI replaces the placeholder HUD, so the placeholder is hidden here,
## in code. A `visible = false` override in `main.tscn` is not enough: the
## Android export converts the text scene to binary and dropped that override,
## so the placeholder showed on top of the real HUD on the phone. The layer is
## hidden, not removed: its script keeps the desktop keyboard stand-ins (P, R,
## M, A/D, 1-4, C, F3, L) and the Buttons-mode tilt reading, which do not
## depend on it being visible.
func _hide_placeholder_hud() -> void:
	var placeholder: CanvasLayer = get_node_or_null(PLACEHOLDER_HUD) as CanvasLayer
	if placeholder == null:
		push_error("Main: the placeholder HUD is missing at %s" % PLACEHOLDER_HUD)
		return
	placeholder.visible = false
