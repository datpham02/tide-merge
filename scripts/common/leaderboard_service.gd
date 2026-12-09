class_name LeaderboardService
extends RefCounted
## The leaderboard interface (m4-design.md 5.6, 5.8.7). Every leaderboard call of
## the game goes through this class: gameplay and UI code never call a Play Games
## method. Screens do not call it either: `LeaderboardSync` decides when to
## start, sign in and submit, and its `RankingModel` loads the Ranking screen's
## rows (`load_scores`).
##
## Three implementations, chosen by `create()` exactly as `AdService.create`:
## - `LeaderboardServicePlayGames` (release on Android with the plugin): added by
##   M4-C3 after Board approval. Until then a build with the plugin gets the
##   other two.
## - `LeaderboardServiceStub` (`leaderboard_service_stub.gd`): debug builds only.
##   No network; its mode is set from the developer section of Settings.
## - `LeaderboardServiceNone` (`leaderboard_service_none.gd`): every other build.
##   Never available, does nothing, never emits.
## A release build never creates the stub, so it never uses the stub's fake
## "signed in" or its fake rows (AC-55, AC-58, AC-74). A debug build never
## submits to the real service.
##
## This base class is the contract only: it is never returned by `create()`.

## The platform answered a `sign_in()`, or the silent sign-in of a `start()`.
signal sign_in_finished(success: bool)
## The platform answered a `submit()` of `value` to `board`.
signal submit_finished(board: String, value: int, success: bool)
## The answer to `load_scores` number `request_id` (5.8.7), always one frame or
## more after the call. `result` holds "status" (`STATUS_*`), "rows" (at most
## the `max_rows` asked for, in rank order, each with "rank", "name", "value"
## and "is_player") and "player" (empty: no entry, which is not an error; else
## "rank" and "value").
signal scores_loaded(request_id: int, board: String, window: String, result: Dictionary)

## The two boards (5.1).
const BOARD_BEST: String = ProgressStore.BOARD_BEST
const BOARD_STARS: String = ProgressStore.BOARD_STARS
const BOARDS: Array[String] = ProgressStore.BOARDS

## The time windows of a board (5.8.4): the platform's own spans.
const WINDOW_ALL: String = "all"
const WINDOW_WEEK: String = "week"
const WINDOW_DAY: String = "day"
const WINDOWS: Array[String] = [WINDOW_ALL, WINDOW_WEEK, WINDOW_DAY]

## The status of a `scores_loaded` answer (5.8.7).
const STATUS_OK: String = "ok"
const STATUS_OFFLINE: String = "offline"
const STATUS_SIGNED_OUT: String = "signed_out"
const STATUS_ERROR: String = "error"

const KIND_NONE: String = "none"
const KIND_STUB: String = "stub"
## The Android plugin singleton M4-C3 will look for.
const PLAY_GAMES_SINGLETON: String = "GodotPlayGameServices"
const STUB_SCRIPT: String = "res://scripts/common/leaderboard_service_stub.gd"

static var _shared: LeaderboardService = null

## The last request id given out by `load_scores` (ids start at 1).
var _last_request_id: int = 0


## The one service of the process, made by `create()` on first use.
static func shared() -> LeaderboardService:
	if _shared == null:
		_shared = create()
	return _shared


## Tests and the developer tools replace the shared service (null: made again
## on the next `shared()`).
static func set_shared(service: LeaderboardService) -> void:
	_shared = service


## The factory of 5.6 (AC-58). `debug_build` and `plugin_present` stand for the
## build; tests pass every case. No adapter for the plugin exists before M4-C3,
## so the plugin changes nothing yet: a release build is always the none service.
static func create(debug_build: bool = OS.is_debug_build(), _plugin_present: bool = Engine.has_singleton(PLAY_GAMES_SINGLETON)) -> LeaderboardService:
	if debug_build:
		var stub: Script = load(STUB_SCRIPT) as Script
		if stub != null:
			return stub.new() as LeaderboardService
	return LeaderboardServiceNone.new()


## A `load_scores` result with no rows and no player entry.
static func empty_result(status: String) -> Dictionary:
	return {"status": status, "rows": [], "player": {}}


## Which implementation this is (`KIND_NONE`, `KIND_STUB`).
func kind() -> String:
	return KIND_NONE


## True when this build can show a leaderboard (the menu button may be drawn).
func is_available() -> bool:
	return false


## Initialises the platform service: only when opted in, or on the tap of the
## Ranking screen's Sign in (5.3, 5.8.8, lazy start). Its silent sign-in
## answers through `sign_in_finished`.
func start() -> void:
	pass


## Asks the platform to sign in; emits `sign_in_finished`.
func sign_in() -> void:
	pass


func is_signed_in() -> bool:
	return false


## False when the device has no connection (the screen shows Offline).
func has_connection() -> bool:
	return true


## Sends `value` to `board` ("best" or "stars"); emits `submit_finished`.
func submit(_board: String, _value: int) -> void:
	pass


## Asks for the top `max_rows` rows of `board` in `window` (`WINDOW_*`, public
## collection) and the player's own entry in it. Returns the request id (1 or
## more); the answer comes through `scores_loaded`, never within this call.
func load_scores(_board: String, _window: String, _max_rows: int) -> int:
	return next_request_id()


## A new request id (1, 2, 3, ...).
func next_request_id() -> int:
	_last_request_id += 1
	return _last_request_id


## Opens the platform's own boards window. Kept in the interface (5.8.7), but no
## screen calls it any more: the cup opens the Ranking screen.
func show_leaderboards() -> void:
	pass


## True while the boards window is on screen (the menu then ignores Back).
func is_window_open() -> bool:
	return false
