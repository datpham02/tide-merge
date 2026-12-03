class_name SectionHeader
extends HBoxContainer
## A section title with an icon ("Audio", "Controls", "Developer"), in the
## deep ocean blue of the reference, followed by a thin divider line.

@export var text: String = "":
	set(value):
		text = value
		if is_node_ready():
			$Label.text = value
@export var icon: Texture2D:
	set(value):
		icon = value
		if is_node_ready():
			$Icon.texture = value


func _ready() -> void:
	$Label.text = text
	$Icon.texture = icon
