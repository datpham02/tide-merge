extends Node
## Main scene root. M1 launches straight into a new game (m1-design.md
## section 10, open question 1: no title screen). The game scene is instanced
## as the child `Game`; screens built later by `ui-designer` attach here.

const GAME_NODE: String = "Game"


func _ready() -> void:
	if not has_node(GAME_NODE):
		push_error("Main: the game scene is missing")
