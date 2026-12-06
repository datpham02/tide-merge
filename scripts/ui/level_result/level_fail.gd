class_name LevelFailScreen
extends UiScreen
## The level fail overlay (m3-design.md 7.6), after the M1 sink ("Pile too high")
## or the 0.4 s fade ("Out of drops"): the ribbon "Not this time", one cause
## line, the goal progress ("Score 410 / 460", "Octopus: not yet", "Drops 60 / 60"),
## an Ocean Book row when entries unlocked (their coins were paid at unlock), and
## three buttons in one column: Try again (primary, the size of Play again),
## Levels, Shop. No coin row: nothing is paid for a fail.
##
## It only draws and emits; the wiring Task (M3-10) connects the signals to
## `main.gd`. Android Back goes to the map (7.7): `handle_back()` emits `levels`.

## Replay the level at once (same seed).
signal try_again
## Back to the level map.
signal levels
## Back to the main menu (the wiring Task, M3-10, connects it).
signal home
## The Shop button: `UiRoot` opens the Shop over this screen (7.7: it returns here).
signal shop

const FAIL_PILE: String = "pile"
const FAIL_OUT_OF_DROPS: String = "out_of_drops"
const CAUSE_PILE: String = "The pile got too high."
const CAUSE_OUT_OF_DROPS: String = "Out of drops."

@onready var _cause_label: Label = %CauseLabel
@onready var _progress_label: Label = %ProgressLabel
@onready var _book_row: BookRowView = %BookRow
@onready var _try_again_button: Button = %TryAgainButton
@onready var _levels_button: Button = %LevelsButton
@onready var _home_button: Button = %HomeButton
@onready var _shop_button: Button = %ShopButton

var _balance: Balance
var _textures: CreatureTextures


func _ready() -> void:
	_balance = Balance.load_default()
	_textures = CreatureTextures.new()
	_try_again_button.pressed.connect(func() -> void: try_again.emit())
	_levels_button.pressed.connect(func() -> void: levels.emit())
	_home_button.pressed.connect(func() -> void: home.emit())
	_shop_button.pressed.connect(func() -> void: shop.emit())


## Fills the overlay and opens it. `reason` is the game's `FAIL_PILE` or
## `FAIL_OUT_OF_DROPS`; `goal_type`, `value` and `target` are the last
## `level_goal_progress` (Score: the score; Make: the largest creature made;
## Survive: the drops made).
func show_fail(reason: String, goal_type: String, value: int, target: int) -> void:
	_cause_label.text = CAUSE_OUT_OF_DROPS if reason == FAIL_OUT_OF_DROPS else CAUSE_PILE
	_progress_label.text = progress_line(goal_type, value, target, _balance)
	_book_row.show_unlocks([] as Array[int], 0, _balance, _textures)
	open()


## The goal progress line of 7.6.
static func progress_line(goal_type: String, value: int, target: int, tunables: Balance) -> String:
	match goal_type:
		LevelBook.GOAL_SCORE:
			return "Score %s / %s" % [UiFormat.score(value), UiFormat.score(target)]
		LevelBook.GOAL_MAKE:
			var creature: String = tunables.creature_name(target) if tunables != null else "Creature"
			return "%s: %s" % [creature, "done" if value >= target else "not yet"]
		LevelBook.GOAL_SURVIVE:
			return "Drops %d / %d" % [value, target]
	return ""


## The entries this attempt unlocked and the coins paid at the unlock.
func show_book_unlocks(sizes: Array[int], book_coins: int) -> void:
	_book_row.show_unlocks(sizes, book_coins, _balance, _textures)


## Android Back: to the map (7.7).
func handle_back() -> bool:
	if not visible:
		return false
	levels.emit()
	return true


func cause_text() -> String:
	return _cause_label.text


func progress_text() -> String:
	return _progress_label.text


func book_row() -> BookRowView:
	return _book_row


func try_again_button() -> Button:
	return _try_again_button


func levels_button() -> Button:
	return _levels_button


func home_button() -> Button:
	return _home_button


func shop_button() -> Button:
	return _shop_button


## The four buttons top to bottom: Try again, Levels, Home, Shop.
func buttons() -> Array[Button]:
	return [_try_again_button, _levels_button, _home_button, _shop_button]
