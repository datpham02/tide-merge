class_name TestLeaderboardPanel
extends CanvasLayer
## The debug stub's full-screen "Test leaderboard" (m4-design.md 5.6; SOU-181):
## debug builds only, the stand-in for the Play Games window a desktop cannot
## open, the same way the stub ad is "Test ad". It lists the two boards with the
## values the stub last accepted and has a Close button. Close (the button, Esc
## on the desktop, Android Back) frees it. It covers everything, takes every
## touch and keeps running while the tree is paused.

## The panel was closed.
signal closed

const LAYER: int = 120

@onready var _title: Label = %TitleLabel
@onready var _best: Label = %BestValue
@onready var _stars: Label = %StarsValue
@onready var _close_button: Button = %CloseButton

var _best_value: int = 0
var _stars_value: int = 0
var _done: bool = false


func setup(best: int, stars: int) -> void:
	_best_value = best
	_stars_value = stars


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_title.text = "Test leaderboard"
	_best.text = UiFormat.score(_best_value)
	_stars.text = str(_stars_value)
	_close_button.pressed.connect(close)
	UiMotion.wire_button(_close_button)


func close() -> void:
	if _done:
		return
	_done = true
	visible = false
	closed.emit()


func title_text() -> String:
	return _title.text


func best_text() -> String:
	return _best.text


func stars_text() -> String:
	return _stars.text


func close_button() -> Button:
	return _close_button


## Esc on the desktop closes the panel; nothing under it sees the key.
func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or _done:
		return
	if key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not _done:
		close()
