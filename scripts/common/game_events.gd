extends Node
## `GameEvents` autoload (registered in `project.godot`): the stable contract
## between the game core and the UI screens (`ui-designer` task).
##
## The game emits the state signals below; screens connect to them and never
## reach into the game scene. Screens call the `request_*` methods; the game
## connects to the matching `*_requested` signals and decides what to do.
##
## Stable signals (keep names and argument lists):
##   score_changed(score: int, best: int)
##       After every score change, and once at the start of a game.
##   next_changed(size: int)
##       The size (1..11) of the piece shown in the Next preview.
##   game_over(score: int, best: int, largest_size: int, is_new_best: bool)
##       After the game-over sink finished; the Game Over screen opens on it.
##   tide_changed(height: float, rising: bool)
##       The current limit-line height in pool units and the tide direction.
##       Emitted every physics frame while the Tide variant is active, and once
##       at game start with the static height for the other variants.
##   warning_changed(active: bool)
##       The loss warning (timer at 0.5 s or more) started or stopped.
##
## Extra signals the game also emits (stable, optional to use):
##   game_started(variant: String, tilt_control: String)
##       A new game began (also after restart); carries the settings used.
##   pause_state_changed(paused: bool)
##       The game actually paused or resumed (after a request or a system event).
##   drop_timer_swapped(old_size: int, new_size: int)
##       The drop timer ran out and swapped the waiting piece (design section 4).
##       Never for a puffer, which does not swap. The Next piece is unchanged.
##
## Request methods (screens call these):
##   request_pause(), request_resume(), request_restart(), request_recalibrate()
## Each one emits the `*_requested` signal the game listens to.

signal score_changed(score: int, best: int)
signal next_changed(size: int)
signal game_over(score: int, best: int, largest_size: int, is_new_best: bool)
signal tide_changed(height: float, rising: bool)
signal warning_changed(active: bool)

signal game_started(variant: String, tilt_control: String)
signal pause_state_changed(paused: bool)
signal drop_timer_swapped(old_size: int, new_size: int)

signal pause_requested
signal resume_requested
signal restart_requested
signal recalibrate_requested


func request_pause() -> void:
	pause_requested.emit()


func request_resume() -> void:
	resume_requested.emit()


func request_restart() -> void:
	restart_requested.emit()


func request_recalibrate() -> void:
	recalibrate_requested.emit()
