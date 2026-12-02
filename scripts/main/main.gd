extends Control
## Main scene root. M0: shows the game title centred in a portrait window.
## No gameplay lives here yet.

## Title shown on the main screen.
const TITLE: String = "Tide Merge"

@onready var title_label: Label = %TitleLabel


func _ready() -> void:
	title_label.text = TITLE
