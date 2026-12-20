class_name ModalPanel
extends VBoxContainer
## A warm cream rounded panel with a title banner overlapping its top edge.
## The banner is a `TitleBanner` (phase4-screens.md 1.1: a 720 x 160 picture,
## overlapping the card by BANNER_OVERLAP 80). Screens put their content in
## `Card/Margin/Body` through the scene's editable children. Pause, Settings and the
## level start card still use this stacked panel until their Phase 4 Tasks; Game Over
## and the level results place their own fixed panel (part 2, 3).

@export var title: String = "":
	set(value):
		title = value
		if is_node_ready():
			$Banner.title = value
@export var banner_kind: TitleBanner.Kind = TitleBanner.Kind.WOOD:
	set(value):
		banner_kind = value
		if is_node_ready():
			$Banner.kind = value
## When true the card grows to fill the height it is given (Settings).
@export var fill_height: bool = false


func _ready() -> void:
	add_theme_constant_override("separation", -UiTokens.BANNER_OVERLAP)
	$Banner.title = title
	$Banner.kind = banner_kind
	$Card.size_flags_vertical = Control.SIZE_EXPAND_FILL if fill_height else Control.SIZE_FILL


func banner() -> TitleBanner:
	return $Banner as TitleBanner


func body() -> VBoxContainer:
	return $Card/Margin/Body as VBoxContainer
