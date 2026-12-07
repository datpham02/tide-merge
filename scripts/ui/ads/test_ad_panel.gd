class_name TestAdPanel
extends CanvasLayer
## The debug stub's full-screen "Test ad" (m4-design.md 6.8, 13.2 item 12):
## debug builds only. It covers everything and takes every touch, counts down
## from the stub's countdown and then grants the reward and closes. Close (the
## button, Esc on the desktop, Android Back) before the end closes it with no
## reward. In *Closed early* mode it closes by itself before the end. It keeps
## running while the tree is paused, like a real ad over the game.

## The test ad ended: `rewarded` when the countdown reached its end.
signal finished(rewarded: bool)

const LAYER: int = 120
const REWARD_TEXT: Dictionary = {
	AdService.PLACEMENT_REVIVE: "Revive",
	AdService.PLACEMENT_EXTRA_DROPS: "+5 drops",
	AdService.PLACEMENT_CHEST: "+40 coins",
}

@onready var _title: Label = %TitleLabel
@onready var _reward: Label = %RewardLabel
@onready var _countdown: Label = %CountdownLabel
@onready var _close_button: Button = %CloseButton

var placement: String = ""
var _seconds: float = 3.0
var _close_early_at: float = -1.0
var _elapsed: float = 0.0
var _done: bool = false


## `close_early_after_s` below 0: the panel waits for the end or a Close.
func setup(ad_placement: String, seconds: float, close_early_after_s: float = -1.0) -> void:
	placement = ad_placement
	_seconds = maxf(seconds, 0.0)
	_close_early_at = close_early_after_s


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_title.text = "Test ad"
	_reward.text = "Reward: %s" % str(REWARD_TEXT.get(placement, placement))
	_close_button.pressed.connect(close_early)
	_show_countdown()


func _process(delta: float) -> void:
	if _done:
		return
	_elapsed += delta
	if _close_early_at >= 0.0 and _elapsed >= _close_early_at and _elapsed < _seconds:
		close_early()
		return
	if _elapsed >= _seconds:
		_finish(true)
		return
	_show_countdown()


## Close before the end: no reward.
func close_early() -> void:
	_finish(_elapsed >= _seconds)


## Seconds left, rounded up (what the label shows).
func seconds_left() -> int:
	return ceili(maxf(_seconds - _elapsed, 0.0))


func countdown_text() -> String:
	return _countdown.text


func close_button() -> Button:
	return _close_button


func _show_countdown() -> void:
	if _countdown != null:
		_countdown.text = str(seconds_left())


func _finish(rewarded: bool) -> void:
	if _done:
		return
	_done = true
	visible = false
	finished.emit(rewarded)


## Esc on the desktop is the ad's Close; nothing under the ad sees it.
func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or _done:
		return
	if key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close_early()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not _done:
		close_early()
