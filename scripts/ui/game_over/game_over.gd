class_name GameOverScreen
extends UiScreen
## Game Over (m1-design.md section 10): final score, best score with the "New
## best" badge when beaten, the largest creature reached with its picture and
## name, and one button, "Play again". No ad button in M1.

const CREATURE_RADIUS_PX: float = 110.0

@onready var _score_label: Label = %FinalScoreLabel
@onready var _best_label: Label = %BestLabel
@onready var _new_best_badge: Control = %NewBestBadge
@onready var _creature_box: Control = %CreatureBox
@onready var _creature_view: CreatureView = %CreatureView
@onready var _creature_name: Label = %CreatureName
@onready var _play_again_button: Button = %PlayAgainButton

var _balance: Balance
var _textures: CreatureTextures


func _ready() -> void:
	_balance = Balance.load_default()
	_textures = CreatureTextures.new()
	_play_again_button.pressed.connect(GameEvents.request_restart)


## Fills the screen from the `game_over` signal arguments and opens it.
func show_result(score: int, best: int, largest_size: int, is_new_best: bool) -> void:
	_score_label.text = UiFormat.score(score)
	_best_label.text = "Best %s" % UiFormat.score(best)
	_new_best_badge.visible = is_new_best
	var has_creature: bool = largest_size >= 1 and largest_size <= _balance.max_size()
	_creature_box.visible = has_creature
	if has_creature:
		_creature_view.show_creature(largest_size, _balance, _textures, CREATURE_RADIUS_PX)
		_creature_name.text = _balance.creature_name(largest_size)
	else:
		_creature_view.show_creature(0, _balance, _textures, CREATURE_RADIUS_PX)
	open()


func score_text() -> String:
	return _score_label.text


func best_text() -> String:
	return _best_label.text


func new_best_visible() -> bool:
	return _new_best_badge.visible


func creature_name_text() -> String:
	return _creature_name.text if _creature_box.visible else ""


func play_again_button() -> Button:
	return _play_again_button
