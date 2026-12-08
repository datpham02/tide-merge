class_name LeaderboardSync
extends Node
## The leaderboard rules (m4-design.md 5.2, 5.3; AC-47 to AC-55): when the
## service starts, when a value is submitted, what a tap on the menu button
## does. It listens to `GameEvents.best_saved` and `GameEvents.level_won`, and
## `UiRoot` (its owner) tells it when the app starts, the menu opens, the
## button is tapped and the Settings switch changes. It never shows anything
## itself except the two one-line messages it asks for (`message_requested`).
##
## - **Lazy start (D14).** The service is started only while the Settings
##   switch is on and the player has opted in, or on the first tap. No sign-in
##   prompt ever, except the one the tap starts.
## - **Submission.** Only while the switch is on, opted in, the service is
##   available and signed in; only a value at least `lb_min_submit_score` and
##   above the last accepted `submitted_*`. A batch within
##   `lb_submit_cooldown_s` of the last one waits for the end of the cooldown.
##   `submitted_*` is written (one save) only on a success callback. A failed,
##   offline or signed-out submission shows nothing and is not queued: it is
##   tried again at the next app start, menu open or score event, because the
##   local value is still above `submitted_*`.
## - **Boards.** Best score: the saved endless best (`best_saved`, the menu's
##   best). Total stars: `ProgressStore.total_stars()`, at a level win that
##   earned new stars. A level's score, the daily challenge and the aquarium
##   submit nothing; "Reset best score" never lowers the board.

## Show the one-line message toast with `text` (the menu does).
signal message_requested(text: String)

const MSG_NOT_SIGNED_IN: String = "Not signed in"
const MSG_NO_CONNECTION: String = "No connection"

## Null: `LeaderboardService.shared()` (tests give their own).
var service_override: LeaderboardService = null
## Seconds now; tests replace it to step over the cooldown.
var clock: Callable = func() -> float: return float(Time.get_ticks_msec()) / 1000.0

var _settings: SettingsStore = null
## Returns the `ProgressStore` (the game's, through the economy).
var _store_source: Callable = Callable()
var _min_score: int = 1
var _cooldown_s: float = 5.0
## The saved endless best the sync knows (from the menu and `best_saved`).
var _best: int = 0
## When the last batch was sent (seconds of `clock`).
var _last_batch_s: float = -1.0e9
## A batch waits for the end of the cooldown.
var _waiting: bool = false
## Value sent and not answered yet, per board.
var _in_flight: Dictionary = {}
## A sign-in started by a tap is running.
var _tap_sign_in: bool = false
## The service this sync started and connected (one start per service).
var _started: LeaderboardService = null
var _connected: LeaderboardService = null


## Binds the settings (the switch), the progress (the opt-in and the
## `submitted_*` values, through `store_source`) and the tunables.
func setup(settings: SettingsStore, store_source: Callable, balance: Balance = null) -> void:
	_settings = settings
	_store_source = store_source
	if balance == null:
		balance = Balance.load_default()
	_min_score = maxi(balance.get_int("lb_min_submit_score"), 1)
	_cooldown_s = maxf(balance.get_float("lb_submit_cooldown_s"), 0.0)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	GameEvents.best_saved.connect(_on_best_saved)
	GameEvents.level_won.connect(_on_level_won)


func service() -> LeaderboardService:
	var current: LeaderboardService = service_override if service_override != null else LeaderboardService.shared()
	if current != _connected:
		if _connected != null:
			_connected.sign_in_finished.disconnect(_on_sign_in_finished)
			_connected.submit_finished.disconnect(_on_submit_finished)
		_connected = current
		_in_flight.clear()
		current.sign_in_finished.connect(_on_sign_in_finished)
		current.submit_finished.connect(_on_submit_finished)
	return current


func store() -> ProgressStore:
	return _store_source.call() as ProgressStore if _store_source.is_valid() else null


## The Settings switch (5.3): default on.
func is_enabled() -> bool:
	return _settings == null or _settings.leaderboard_enabled


## The menu draws the leaderboard button (5.4, AC-48, AC-54).
func button_visible() -> bool:
	return is_enabled() and service().is_available()


## Opted in and allowed: the service may start and submit.
func is_active() -> bool:
	var progress: ProgressStore = store()
	return button_visible() and progress != null and progress.leaderboard_opted_in


## The saved best score the sync submits.
func best() -> int:
	return _best


# --- The moments of 5.2 ---------------------------------------------------------

## The app started: with the switch on and opted in, the service starts
## silently (no prompt); its sign-in answer retries the submissions.
func begin() -> void:
	if is_active():
		_ensure_started()
		_flush()


## The menu opened with `best` in its badge: a retry.
func on_menu_opened(best_now: int) -> void:
	_note_best(best_now)
	retry()


## Tries every board whose local value is above the accepted one.
func retry() -> void:
	if not is_active():
		return
	_ensure_started()
	_flush()


## The Settings switch changed. On again with `opted_in`: the service starts
## silently and the waiting values are sent; no prompt.
func on_switch_changed() -> void:
	if is_active():
		retry()
	else:
		_waiting = false
		set_process(false)


func _on_best_saved(best_now: int) -> void:
	_note_best(best_now)
	retry()


## A level win: only a win that earned new stars (the total rose) submits;
## a replay that earns nothing and the daily challenge (no stars) submit nothing.
func _on_level_won(_level_id: String, _stars: int, new_stars: int) -> void:
	if new_stars == 0:
		return
	retry()


func _note_best(best_now: int) -> void:
	_best = maxi(best_now, 0)


# --- Tap (5.3, 5.4; AC-49, AC-50) -----------------------------------------------

## The menu button was tapped. Offline: "No connection". Signed in: the boards
## open. Otherwise the sign-in starts; success saves the opt-in, submits the
## best and the star total (if above 0) and opens the boards; a decline or a
## failure shows "Not signed in" and saves nothing.
func tap() -> void:
	if not button_visible() or _tap_sign_in:
		return
	var current: LeaderboardService = service()
	if not current.has_connection():
		message_requested.emit(MSG_NO_CONNECTION)
		return
	_ensure_started()
	if current.is_signed_in():
		_signed_in_by_tap()
		return
	_tap_sign_in = true
	current.sign_in()


func _on_sign_in_finished(success: bool) -> void:
	if _tap_sign_in:
		_tap_sign_in = false
		if success:
			_signed_in_by_tap()
		else:
			message_requested.emit(MSG_NOT_SIGNED_IN)
		return
	# The silent sign-in of a start ("after sign-in is ready").
	if success:
		_flush()


## Signed in from a tap: the opt-in is saved once, the values at sign-in are
## sent at once (no cooldown) and the boards open.
func _signed_in_by_tap() -> void:
	var progress: ProgressStore = store()
	if progress != null and not progress.leaderboard_opted_in:
		progress.leaderboard_opted_in = true
		progress.save()
	_flush(true)
	service().show_leaderboards()


func _ensure_started() -> void:
	var current: LeaderboardService = service()
	if _started != current:
		_started = current
		current.start()


# --- Submission -------------------------------------------------------------------

## The local value of `board`.
func local_value(board: String) -> int:
	if board == LeaderboardService.BOARD_BEST:
		return _best
	var progress: ProgressStore = store()
	return progress.total_stars() if progress != null else 0


## The boards to send now: value at least the minimum, above the accepted one
## and not already on its way. Board id to value.
func due() -> Dictionary:
	var out: Dictionary = {}
	var progress: ProgressStore = store()
	if progress == null:
		return out
	for board: String in LeaderboardService.BOARDS:
		var value: int = local_value(board)
		if value < _min_score or value <= progress.submitted_value(board):
			continue
		if _in_flight.has(board) and int(_in_flight[board]) >= value:
			continue
		out[board] = value
	return out


## True while a batch waits for the cooldown.
func is_waiting() -> bool:
	return _waiting


func _flush(skip_cooldown: bool = false) -> void:
	if not is_active():
		return
	var current: LeaderboardService = service()
	if not current.is_signed_in():
		return
	var batch: Dictionary = due()
	if batch.is_empty():
		_waiting = false
		set_process(false)
		return
	var now: float = float(clock.call())
	if not skip_cooldown and now - _last_batch_s < _cooldown_s:
		_waiting = true
		set_process(true)
		return
	_waiting = false
	set_process(false)
	_last_batch_s = now
	for board: String in batch:
		_in_flight[board] = int(batch[board])
		current.submit(board, int(batch[board]))


## The waiting batch is sent when the cooldown is over.
func _process(_delta: float) -> void:
	poll()


## Sends the waiting batch once the cooldown is over (tests call it directly).
func poll() -> void:
	if _waiting and float(clock.call()) - _last_batch_s >= _cooldown_s:
		_flush()


func _on_submit_finished(board: String, value: int, success: bool) -> void:
	if _in_flight.has(board) and int(_in_flight[board]) == value:
		_in_flight.erase(board)
	if not success:
		return
	var progress: ProgressStore = store()
	if progress != null and value > progress.submitted_value(board):
		progress.set_submitted_value(board, value)
		progress.save()
