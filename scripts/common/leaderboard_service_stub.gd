class_name LeaderboardServiceStub
extends LeaderboardService
## The debug leaderboard (m4-design.md 5.6): debug builds only, never in a
## release build (`LeaderboardService.create`). It never touches a network and
## never submits anywhere real (AC-55): an accepted value is only kept in
## memory. It records every `start()`, `sign_in()` and `submit()` for tests.
## The developer section of Settings sets its mode:
## - *Signed in* (the default): the device has a signed-in account. `start()`
##   signs in silently, `sign_in()` succeeds, submissions are accepted, and the
##   boards open the full-screen "Test leaderboard" panel (a desktop cannot open
##   the Play Games window), which lists the values the stub last accepted.
## - *Signed out*: no account; `start()` signs nothing in and `sign_in()` fails
##   (the player declined), so a tap shows "Not signed in".
## - *Offline*: no connection; `has_connection()` is false, sign-in and every
##   submission fail.
## - *Error*: the service answers every request with an error: sign-in and
##   every submission fail, the boards do not open. A session signed in before
##   stays signed in, so the failed submission path can be tested.
## Answers come one frame later (deferred), like the platform's callbacks.

enum Mode { SIGNED_IN, SIGNED_OUT, OFFLINE, ERROR }

const MODE_IDS: Array[String] = ["signed_in", "signed_out", "offline", "error"]
const MODE_LABELS: Array[String] = ["Signed in", "Signed out", "Offline", "Error"]
const PANEL_SCENE: String = "res://scenes/ui/leaderboard/test_leaderboard_panel.tscn"

var mode: Mode = Mode.SIGNED_IN
## Calls of `start` / `sign_in` / `show_leaderboards` (tests).
var starts: int = 0
var sign_ins: int = 0
var shows: int = 0
## Every `submit()` call in order: {"board": String, "value": int} (tests).
var submissions: Array[Dictionary] = []
## The last value accepted per board (what the test panel lists).
var accepted: Dictionary = {}
## False: the boards are only counted, no panel is opened (tests).
var open_panel: bool = true

var _started: bool = false
var _signed_in: bool = false
var _panel: TestLeaderboardPanel = null


func kind() -> String:
	return LeaderboardService.KIND_STUB


func is_available() -> bool:
	return true


## Sets the mode. *Signed out* ends the session; the others keep it.
func set_mode(new_mode: Mode) -> void:
	mode = new_mode
	if mode == Mode.SIGNED_OUT:
		_signed_in = false


## The mode by its id (`MODE_IDS`); an unknown id changes nothing.
func set_mode_id(id: String) -> void:
	var index: int = MODE_IDS.find(id)
	if index >= 0:
		set_mode(index as Mode)


func mode_id() -> String:
	return MODE_IDS[mode]


func is_started() -> bool:
	return _started


func start() -> void:
	starts += 1
	if _started:
		return
	_started = true
	# The silent sign-in of a started Play Games client with a signed-in account.
	if mode == Mode.SIGNED_IN:
		_signed_in = true
		sign_in_finished.emit.call_deferred(true)


func sign_in() -> void:
	sign_ins += 1
	var success: bool = _started and mode == Mode.SIGNED_IN
	if success:
		_signed_in = true
	sign_in_finished.emit.call_deferred(success)


func is_signed_in() -> bool:
	return _started and _signed_in and mode != Mode.SIGNED_OUT


func has_connection() -> bool:
	return mode != Mode.OFFLINE


func submit(board: String, value: int) -> void:
	submissions.append({"board": board, "value": value})
	var success: bool = is_signed_in() and mode == Mode.SIGNED_IN and LeaderboardService.BOARDS.has(board)
	if success:
		accepted[board] = maxi(int(accepted.get(board, 0)), value)
	submit_finished.emit.call_deferred(board, value, success)


## The value the stub last accepted for `board`, 0 when none.
func accepted_value(board: String) -> int:
	return int(accepted.get(board, 0))


## Opens the "Test leaderboard" panel over everything (signed in and online
## only). One panel at a time.
func show_leaderboards() -> void:
	shows += 1
	if not is_signed_in() or mode != Mode.SIGNED_IN or not open_panel or panel() != null:
		return
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var scene: PackedScene = load(PANEL_SCENE) as PackedScene
	if tree == null or tree.root == null or scene == null:
		return
	_panel = scene.instantiate() as TestLeaderboardPanel
	_panel.setup(accepted_value(LeaderboardService.BOARD_BEST), accepted_value(LeaderboardService.BOARD_STARS))
	_panel.closed.connect(_on_panel_closed)
	tree.root.add_child(_panel)


func is_window_open() -> bool:
	return panel() != null


## The test panel on screen, or null (tests press its Close).
func panel() -> TestLeaderboardPanel:
	return _panel if _panel != null and is_instance_valid(_panel) and not _panel.is_queued_for_deletion() else null


func _on_panel_closed() -> void:
	if _panel != null and is_instance_valid(_panel):
		_panel.queue_free()
	_panel = null
