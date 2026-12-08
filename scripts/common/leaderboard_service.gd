class_name LeaderboardService
extends RefCounted
## The leaderboard interface (m4-design.md 5.6). Every leaderboard call of the
## game goes through this class: gameplay and UI code never call a Play Games
## method. Screens do not call it either: `LeaderboardSync` decides when to
## start, sign in, submit and open the boards.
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
## "signed in" (AC-55, AC-58). A debug build never submits to the real service.
##
## This base class is the contract only: it is never returned by `create()`.

## The platform answered a `sign_in()`.
signal sign_in_finished(success: bool)
## The platform answered a `submit()` of `value` to `board`.
signal submit_finished(board: String, value: int, success: bool)

## The two boards (5.1).
const BOARD_BEST: String = ProgressStore.BOARD_BEST
const BOARD_STARS: String = ProgressStore.BOARD_STARS
const BOARDS: Array[String] = ProgressStore.BOARDS

const KIND_NONE: String = "none"
const KIND_STUB: String = "stub"
## The Android plugin singleton M4-C3 will look for.
const PLAY_GAMES_SINGLETON: String = "GodotPlayGameServices"
const STUB_SCRIPT: String = "res://scripts/common/leaderboard_service_stub.gd"

static var _shared: LeaderboardService = null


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


## Which implementation this is (`KIND_NONE`, `KIND_STUB`).
func kind() -> String:
	return KIND_NONE


## True when this build can show a leaderboard (the menu button may be drawn).
func is_available() -> bool:
	return false


## Initialises the platform service: only when opted in, or on the first tap
## (5.3, lazy start). May sign in silently and then emit `sign_in_finished`.
func start() -> void:
	pass


## Asks the platform to sign in; emits `sign_in_finished`.
func sign_in() -> void:
	pass


func is_signed_in() -> bool:
	return false


## False when the device has no connection (the tap shows "No connection").
func has_connection() -> bool:
	return true


## Sends `value` to `board` ("best" or "stars"); emits `submit_finished`.
func submit(_board: String, _value: int) -> void:
	pass


## Opens the boards (the platform's own window).
func show_leaderboards() -> void:
	pass


## True while the boards window is on screen (the menu then ignores Back).
func is_window_open() -> bool:
	return false
