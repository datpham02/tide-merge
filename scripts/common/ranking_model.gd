class_name RankingModel
extends RefCounted
## The logic of the Ranking screen (m4-design.md 5.8.6, 5.8.7): the state machine
## of 5.8.6, the board and window selected, the in-memory cache, the request ids
## and the timeout. The screen only draws this model's state and forwards taps,
## so the whole screen logic is testable with the stub and no scene.
## `LeaderboardSync` owns one model for the process, so the cache outlives the
## screen (opening it again within `rank_cache_s` makes no request) and is
## cleared by the sync's rules (an accepted submission, a sign-in, the switch).
##
## - **States.** `STATE_LOADING` (a request is on its way and nothing usable is
##   cached), `STATE_LIST`, `STATE_EMPTY`, `STATE_SIGNED_OUT`, `STATE_OFFLINE`,
##   `STATE_ERROR`. "Not up to date" is `STATE_LIST` with `stale` true: an older
##   list of the same board and window shown after a failed reload.
## - **Requests** only on: the open (signed in, online), a selection with no
##   usable cache entry, Try again (or the selected tab or chip while stale),
##   and a successful sign-in. Never twice for the same selection while one is
##   pending, never while the screen is closed, never on a timer.
## - **Request ids.** Only the answer to the latest request is drawn; an older
##   one is still cached. No answer within `rank_load_timeout_s` is an error and
##   a later answer is dropped (not cached).
## - **Cache.** One entry per board and window, in memory only (names are never
##   saved): younger than `rank_cache_s` it is shown at once with no request.
##   Only `ok` answers are cached.

## The picture changed (state, rows, selection, a pending Try again).
signal changed

const STATE_LOADING: String = "loading"
const STATE_LIST: String = "list"
const STATE_EMPTY: String = "empty"
const STATE_SIGNED_OUT: String = "signed_out"
const STATE_OFFLINE: String = "offline"
const STATE_ERROR: String = "error"

## A rank above this reads "1M+" (5.8.5).
const RANK_MAX_SHOWN: int = 999999
const RANK_OVERFLOW: String = "1M+"
## No rank or no value (an entry with no score).
const DASH: String = "–"

## Seconds now; tests replace it.
var clock: Callable = func() -> float: return float(Time.get_ticks_msec()) / 1000.0

var board: String = LeaderboardService.BOARD_BEST
var window: String = LeaderboardService.WINDOW_ALL
var state: String = STATE_SIGNED_OUT
## The list shown is an older one (the caption "Not up to date").
var stale: bool = false
## The rows shown (`STATE_LIST`), in rank order.
var rows: Array[Dictionary] = []
## The player's own entry shown ({} none, else "rank" and "value").
var player: Dictionary = {}

var top_rows: int = 20
var cache_s: float = 120.0
var timeout_s: float = 8.0
var windows_enabled: bool = true

var _service: LeaderboardService = null
var _open: bool = false
## The request whose answer is drawn (0: none).
var _current_id: int = 0
## A Try again (or a stale retry) keeps the picture until its answer.
var _retry_id: int = 0
## Pending requests: id -> {"board", "window", "time"}.
var _pending: Dictionary = {}
## Cache: "board|window" -> {"result": Dictionary, "time": float}.
var _cache: Dictionary = {}
## Waiting for the silent sign-in of the start (5.8.6, rules): since when.
var _waiting_sign_in: bool = false
var _wait_started: float = 0.0


## Reads the `rank_*` tunables (section 9).
func setup(balance: Balance = null) -> void:
	if balance == null:
		balance = Balance.load_default()
	top_rows = maxi(balance.get_int("rank_top_rows"), 1)
	cache_s = maxf(balance.get_float("rank_cache_s"), 0.0)
	timeout_s = maxf(balance.get_float("rank_load_timeout_s"), 0.0)
	windows_enabled = balance.get_int("rank_windows_enabled") != 0


## The service whose answers count; a new one drops what the old one owed.
func set_service(service: LeaderboardService) -> void:
	if service == _service:
		return
	if _service != null and _service.scores_loaded.is_connected(_on_scores_loaded):
		_service.scores_loaded.disconnect(_on_scores_loaded)
	_service = service
	_pending.clear()
	_cache.clear()
	_current_id = 0
	_retry_id = 0
	if _service != null:
		_service.scores_loaded.connect(_on_scores_loaded)


func service() -> LeaderboardService:
	return _service


# --- Open and close --------------------------------------------------------------

## The screen opened: Best score, All time, every time (5.8.2). With
## `waiting_for_sign_in` (opted in, the silent sign-in of the start has not
## answered) it shows Loading until `sign_in_answered`, or Signed out after
## `rank_load_timeout_s`.
func open(waiting_for_sign_in: bool = false) -> void:
	_open = true
	board = LeaderboardService.BOARD_BEST
	window = LeaderboardService.WINDOW_ALL
	_current_id = 0
	_retry_id = 0
	_waiting_sign_in = false
	if waiting_for_sign_in and (_service == null or not _service.is_signed_in()):
		_waiting_sign_in = true
		_wait_started = _now()
		_set_loading()
		return
	_resolve(false)


## The screen closed: nothing more is drawn; a pending answer is still cached.
func close() -> void:
	_open = false
	_waiting_sign_in = false
	_current_id = 0
	_retry_id = 0


func is_open() -> bool:
	return _open


## The silent sign-in of the start answered while the screen waited for it.
func sign_in_answered(_success: bool) -> void:
	if not _open or not _waiting_sign_in:
		return
	_waiting_sign_in = false
	_resolve(false)


## The Sign in button's sign-in succeeded (5.8.8): the cache is cleared and the
## screen loads Best score, All time.
func signed_in() -> void:
	clear_cache()
	if not _open:
		return
	_waiting_sign_in = false
	board = LeaderboardService.BOARD_BEST
	window = LeaderboardService.WINDOW_ALL
	_resolve(false)


# --- Selection and Try again --------------------------------------------------------

## The windows of the selected board: Best score has All time, This week and
## Today (only All time with `rank_windows_enabled` 0); Total stars All time only.
func windows() -> Array[String]:
	return windows_for(board)


func windows_for(for_board: String) -> Array[String]:
	if for_board == LeaderboardService.BOARD_BEST and windows_enabled:
		return LeaderboardService.WINDOWS.duplicate()
	return [LeaderboardService.WINDOW_ALL] as Array[String]


## The chip row is drawn (Best score with the windows on).
func shows_windows() -> bool:
	return windows().size() > 1


## A board tab was tapped. The selected one while stale tries again.
func select_board(new_board: String) -> void:
	if not _open or not LeaderboardService.BOARDS.has(new_board) or state == STATE_SIGNED_OUT or _waiting_sign_in:
		return
	if new_board == board:
		if stale:
			try_again()
		return
	board = new_board
	if not windows().has(window):
		window = LeaderboardService.WINDOW_ALL
	_retry_id = 0
	_resolve(false)


## A window chip was tapped. The selected one while stale tries again.
func select_window(new_window: String) -> void:
	if not _open or not windows().has(new_window) or state == STATE_SIGNED_OUT or _waiting_sign_in:
		return
	if new_window == window:
		if stale:
			try_again()
		return
	window = new_window
	_retry_id = 0
	_resolve(false)


## Try again (Offline, Error) or a tap on the selected tab or chip while stale:
## the request of the current board and window, the picture kept until it
## answers. Nothing while its own request is pending.
func try_again() -> void:
	if not _open or retry_pending():
		return
	if state != STATE_OFFLINE and state != STATE_ERROR and not stale:
		return
	_resolve(true)


## True while Try again's own request is on its way (the button is dimmed).
func retry_pending() -> bool:
	return _retry_id != 0 and _pending.has(_retry_id)


# --- Cache -------------------------------------------------------------------------------

## Clears the cache of `for_board`, or of every board when empty.
func clear_cache(for_board: String = "") -> void:
	if for_board.is_empty():
		_cache.clear()
		return
	for key: String in _cache.keys():
		if key.begins_with(for_board + "|"):
			_cache.erase(key)


func has_cached(for_board: String, for_window: String) -> bool:
	return _cache.has(_key(for_board, for_window))


func is_fresh(for_board: String, for_window: String) -> bool:
	var entry: Dictionary = _cache.get(_key(for_board, for_window), {})
	return not entry.is_empty() and _now() - float(entry["time"]) < cache_s


## Requests on their way (tests).
func pending_count() -> int:
	return _pending.size()


# --- Timeout -----------------------------------------------------------------------------

## Checks the timeouts (the screen calls it every frame while open): a request
## older than `rank_load_timeout_s` is an error and its late answer is dropped;
## a silent sign-in not answered by then shows Signed out.
func poll() -> void:
	var now: float = _now()
	if _open and _waiting_sign_in and now - _wait_started >= timeout_s:
		_waiting_sign_in = false
		_show_state(STATE_SIGNED_OUT)
	for id: int in _pending.keys():
		var request: Dictionary = _pending[id]
		if now - float(request["time"]) < timeout_s:
			continue
		_pending.erase(id)
		if _open and (id == _current_id or id == _retry_id):
			_failed(LeaderboardService.STATUS_ERROR, String(request["board"]), String(request["window"]))


# --- Inside ---------------------------------------------------------------------------------

## Decides what the current selection shows; `force` asks again even when a
## fresh entry is cached (Try again).
func _resolve(force: bool) -> void:
	_current_id = 0
	if _service == null or not _service.is_signed_in():
		_show_state(STATE_SIGNED_OUT)
		return
	var key: String = _key(board, window)
	var entry: Dictionary = _cache.get(key, {})
	if not force and not entry.is_empty() and is_fresh(board, window):
		_show_result(entry["result"] as Dictionary, false)
		return
	if not _service.has_connection():
		# Offline: no request; an older list of this selection is shown stale.
		if not entry.is_empty():
			_show_result(entry["result"] as Dictionary, true)
		else:
			_show_state(STATE_OFFLINE)
		return
	# A request for this selection already on its way is not repeated.
	for id: int in _pending.keys():
		var request: Dictionary = _pending[id]
		if String(request["board"]) == board and String(request["window"]) == window:
			_current_id = id
			if force:
				_retry_id = id
				changed.emit()
			else:
				_set_loading()
			return
	var new_id: int = _service.load_scores(board, window, top_rows)
	_pending[new_id] = {"board": board, "window": window, "time": _now()}
	_current_id = new_id
	if force:
		_retry_id = new_id
		changed.emit()
	else:
		_set_loading()


func _on_scores_loaded(request_id: int, for_board: String, for_window: String, result: Dictionary) -> void:
	if not _pending.has(request_id):
		return
	var request: Dictionary = _pending[request_id]
	_pending.erase(request_id)
	if _now() - float(request["time"]) >= timeout_s:
		# Late: dropped, as if it never came.
		if _open and (request_id == _current_id or request_id == _retry_id):
			_failed(LeaderboardService.STATUS_ERROR, for_board, for_window)
		return
	var status: String = String(result.get("status", LeaderboardService.STATUS_ERROR))
	if status == LeaderboardService.STATUS_OK:
		_cache[_key(for_board, for_window)] = {"result": result, "time": _now()}
	if not _open or (request_id != _current_id and request_id != _retry_id):
		return
	if for_board != board or for_window != window:
		return
	_retry_id = 0
	if status == LeaderboardService.STATUS_OK:
		_show_result(result, false)
	else:
		_failed(status, for_board, for_window)


## A request of the selection failed: the older list stale, else the state.
func _failed(status: String, for_board: String, for_window: String) -> void:
	_retry_id = 0
	_current_id = 0
	if for_board != board or for_window != window:
		return
	if status == LeaderboardService.STATUS_SIGNED_OUT:
		_show_state(STATE_SIGNED_OUT)
		return
	var entry: Dictionary = _cache.get(_key(board, window), {})
	if not entry.is_empty():
		_show_result(entry["result"] as Dictionary, true)
		return
	_show_state(STATE_OFFLINE if status == LeaderboardService.STATUS_OFFLINE else STATE_ERROR)


func _show_result(result: Dictionary, is_stale: bool) -> void:
	rows.clear()
	for row: Variant in result.get("rows", []):
		if row is Dictionary:
			rows.append(row as Dictionary)
	var entry: Variant = result.get("player", {})
	player = (entry as Dictionary).duplicate() if entry is Dictionary else {}
	stale = is_stale
	state = STATE_LIST if not rows.is_empty() else STATE_EMPTY
	changed.emit()


func _show_state(new_state: String) -> void:
	state = new_state
	stale = false
	rows.clear()
	player = {}
	changed.emit()


func _set_loading() -> void:
	_show_state(STATE_LOADING)


func _key(for_board: String, for_window: String) -> String:
	return "%s|%s" % [for_board, for_window]


func _now() -> float:
	return float(clock.call())


# --- Formats (5.8.5) ----------------------------------------------------------------------

## A rank as the screen shows it: "1 234", "1M+" above 999 999, "–" for none.
static func format_rank(rank: int) -> String:
	if rank <= 0:
		return DASH
	if rank > RANK_MAX_SHOWN:
		return RANK_OVERFLOW
	return UiFormat.score(rank)


## A value as the screen shows it ("–" for no entry).
static func format_value(value: int, has_entry: bool = true) -> String:
	return UiFormat.score(value) if has_entry else DASH


## A row's name: the display name, or "Player" when it is missing or empty.
static func display_name(row: Dictionary) -> String:
	var name: String = String(row.get("name", "")).strip_edges()
	return name if not name.is_empty() else "Player"
