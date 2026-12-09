class_name LeaderboardServiceStub
extends LeaderboardService
## The debug leaderboard (m4-design.md 5.6, 5.8.7): debug builds only, never in a
## release build (`LeaderboardService.create`). It never touches a network and
## never submits anywhere real (AC-55): an accepted value is only kept in
## memory. It records every `start()`, `sign_in()`, `submit()` and `load_scores()`
## for tests. The developer section of Settings sets its mode:
## - *Signed in* (the default): the device has a signed-in account. `start()`
##   signs in silently, `sign_in()` succeeds, submissions are accepted and
##   `load_scores` answers with the fixed test rows below.
## - *Signed out*: no account; the silent sign-in of `start()` and `sign_in()`
##   fail (the player declined), and `load_scores` answers `signed_out`.
## - *Offline*: no connection; `has_connection()` is false, sign-in, every
##   submission and every load fail (`offline`).
## - *Error*: the service answers every request with an error: sign-in, every
##   submission and every load fail (`error`). A session signed in before stays
##   signed in, so the failed paths can be tested.
## - *Empty* (5.8.7): as Signed in, but a load answers `ok` with no rows and no
##   player entry (nobody scored in the window).
## - *Slow* (5.8.7): as Signed in, but a load answers after `slow_s` (3 s), so
##   the Loading state can be looked at.
## Answers come one frame later (deferred), like the platform's callbacks.
##
## The test rows (5.8.7, a test specification, the same on every run): 20 rows
## named "Tester 01" to "Tester 20"; rank 7 has an empty name and rank 9 a
## 40-character name. Best score, all time: rank 1 is 999 999 999, then 60 000
## at rank 2 and 2 900 less per rank (rank 20 is 7 800); this week and today are
## those values times 0.5 and 0.2, rounded to tens. Total stars: 90 at rank 1,
## one less per rank (71 at rank 20). The player's value is the highest the stub
## accepted for the board in this session (none accepted: no entry). At or above
## the 20th row the player is inserted at their rank and the last row drops out;
## below it only the own entry is given, ranked 21 + (20th value - value) / 10
## for a score or 21 + (20th value - value) for stars, at most `FAR_RANK_MAX`.

enum Mode { SIGNED_IN, SIGNED_OUT, OFFLINE, ERROR, EMPTY, SLOW }

const MODE_IDS: Array[String] = ["signed_in", "signed_out", "offline", "error", "empty", "slow"]
const MODE_LABELS: Array[String] = ["Signed in", "Signed out", "Offline", "Error", "Empty", "Slow"]
const PANEL_SCENE: String = "res://scenes/ui/leaderboard/test_leaderboard_panel.tscn"

## The fixed test data (5.8.7).
const ROW_COUNT: int = 20
const NAME_FORMAT: String = "Tester %02d"
const EMPTY_NAME_RANK: int = 7
const LONG_NAME_RANK: int = 9
## 40 characters: "Tester 09 " and 30 more.
const LONG_NAME: String = "Tester 09 Has A Really Long Display Name"
const BEST_TOP: int = 999999999
const BEST_SECOND: int = 60000
const BEST_STEP: int = 2900
const WEEK_FACTOR: float = 0.5
const DAY_FACTOR: float = 0.2
const STARS_TOP: int = 90
const FAR_RANK_MAX: int = 480
const FAR_RANK_SCORE_STEP: int = 10
## Seconds before a load answers in *Slow* mode.
const SLOW_S: float = 3.0

var mode: Mode = Mode.SIGNED_IN
## Calls of `start` / `sign_in` / `show_leaderboards` (tests).
var starts: int = 0
var sign_ins: int = 0
var shows: int = 0
## Every `submit()` call in order: {"board": String, "value": int} (tests).
var submissions: Array[Dictionary] = []
## Every `load_scores()` call in order: {"board", "window", "max_rows"} (tests).
var loads: Array[Dictionary] = []
## The highest value accepted per board (the player's own entry).
var accepted: Dictionary = {}
## False: the boards are only counted, no panel is opened (tests).
var open_panel: bool = true
## Seconds a *Slow* load takes (tests make it shorter).
var slow_s: float = SLOW_S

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


## Signed in, Empty and Slow: the account and the service work.
func _answers_ok() -> bool:
	return mode == Mode.SIGNED_IN or mode == Mode.EMPTY or mode == Mode.SLOW


## The silent sign-in of a started Play Games client: it signs in when the device
## has a signed-in account and answers either way.
func start() -> void:
	starts += 1
	if _started:
		sign_in_finished.emit.call_deferred(is_signed_in())
		return
	_started = true
	var success: bool = _answers_ok()
	if success:
		_signed_in = true
	sign_in_finished.emit.call_deferred(success)


func sign_in() -> void:
	sign_ins += 1
	var success: bool = _started and _answers_ok()
	if success:
		_signed_in = true
	sign_in_finished.emit.call_deferred(success)


func is_signed_in() -> bool:
	return _started and _signed_in and mode != Mode.SIGNED_OUT


func has_connection() -> bool:
	return mode != Mode.OFFLINE


func submit(board: String, value: int) -> void:
	submissions.append({"board": board, "value": value})
	var success: bool = is_signed_in() and _answers_ok() and LeaderboardService.BOARDS.has(board)
	if success:
		accepted[board] = maxi(int(accepted.get(board, 0)), value)
	submit_finished.emit.call_deferred(board, value, success)


## The value the stub accepted for `board` (the highest), 0 when none.
func accepted_value(board: String) -> int:
	return int(accepted.get(board, 0))


# --- Ranking rows (5.8.7) -------------------------------------------------------------

func load_scores(board: String, window: String, max_rows: int) -> int:
	var id: int = next_request_id()
	loads.append({"board": board, "window": window, "max_rows": max_rows})
	var result: Dictionary = answer_for(board, window, max_rows)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if mode == Mode.SLOW and tree != null and slow_s > 0.0:
		tree.create_timer(slow_s, true).timeout.connect(_answer.bind(id, board, window, result))
	else:
		_answer.call_deferred(id, board, window, result)
	return id


func _answer(id: int, board: String, window: String, result: Dictionary) -> void:
	scores_loaded.emit(id, board, window, result)


## The answer of a load in the current mode (the same on every run).
func answer_for(board: String, window: String, max_rows: int) -> Dictionary:
	if mode == Mode.OFFLINE:
		return LeaderboardService.empty_result(LeaderboardService.STATUS_OFFLINE)
	if not is_signed_in():
		return LeaderboardService.empty_result(LeaderboardService.STATUS_SIGNED_OUT)
	if mode == Mode.ERROR or not LeaderboardService.BOARDS.has(board) or not LeaderboardService.WINDOWS.has(window):
		return LeaderboardService.empty_result(LeaderboardService.STATUS_ERROR)
	if mode == Mode.EMPTY:
		return LeaderboardService.empty_result(LeaderboardService.STATUS_OK)
	var rows: Array[Dictionary] = fake_rows(board, window)
	var player: Dictionary = {}
	var value: int = accepted_value(board)
	if value > 0:
		var last: int = int(rows[rows.size() - 1]["value"])
		if value >= last:
			var at: int = rows.size() - 1
			for index: int in range(rows.size()):
				if int(rows[index]["value"]) < value:
					at = index
					break
			rows.insert(at, {"rank": 0, "name": "", "value": value, "is_player": true})
			rows.resize(ROW_COUNT)
			for index: int in range(rows.size()):
				rows[index]["rank"] = index + 1
			player = {"rank": at + 1, "value": value}
		else:
			var gap: int = last - value
			@warning_ignore("integer_division")
			var behind: int = gap / FAR_RANK_SCORE_STEP if board == LeaderboardService.BOARD_BEST else gap
			player = {"rank": mini(ROW_COUNT + 1 + behind, FAR_RANK_MAX), "value": value}
	var out: Array[Dictionary] = []
	for index: int in range(mini(rows.size(), maxi(max_rows, 0))):
		out.append(rows[index])
	return {"status": LeaderboardService.STATUS_OK, "rows": out, "player": player}


## The 20 fixed rows of `board` in `window`, without the player.
static func fake_rows(board: String, window: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for rank: int in range(1, ROW_COUNT + 1):
		rows.append({"rank": rank, "name": fake_name(rank), "value": fake_value(board, window, rank), "is_player": false})
	return rows


static func fake_name(rank: int) -> String:
	if rank == EMPTY_NAME_RANK:
		return ""
	if rank == LONG_NAME_RANK:
		return LONG_NAME
	return NAME_FORMAT % rank


static func fake_value(board: String, window: String, rank: int) -> int:
	if board == LeaderboardService.BOARD_STARS:
		return STARS_TOP - (rank - 1)
	var value: int = BEST_TOP if rank == 1 else BEST_SECOND - BEST_STEP * (rank - 2)
	var factor: float = 1.0
	if window == LeaderboardService.WINDOW_WEEK:
		factor = WEEK_FACTOR
	elif window == LeaderboardService.WINDOW_DAY:
		factor = DAY_FACTOR
	if factor == 1.0:
		return value
	return int(roundf(float(value) * factor / 10.0)) * 10


# --- The SOU-181 test panel (no screen opens it any more, 5.8.7) ---------------------------

## Opens the "Test leaderboard" panel over everything (signed in and online
## only). One panel at a time. Kept for the interface; the Ranking screen
## replaced it as the way to see the values.
func show_leaderboards() -> void:
	shows += 1
	if not is_signed_in() or not _answers_ok() or not open_panel or panel() != null:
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
