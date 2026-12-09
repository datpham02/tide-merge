class_name LeaderboardSync
extends Node
## The leaderboard rules (m4-design.md 5.2, 5.3, 5.8; AC-47 to AC-55, AC-69 to
## AC-72): when the service starts, when a value is submitted, what the Ranking
## screen's Sign in does, and the `RankingModel` the screen draws. It listens to
## `GameEvents.best_saved`, `score_changed`, `game_started` and `level_won`, and
## `UiRoot` (its owner) tells it when the app starts, the menu opens, the
## Ranking screen opens or closes, Sign in is tapped and the Settings switch
## changes. It never shows anything itself except the two one-line messages it
## asks for (`message_requested`).
##
## - **Lazy start (D14, amended).** The service is started only while the
##   Settings switch is on and the player has opted in, or on the tap of the
##   Ranking screen's Sign in. Opening the screen starts nothing; no sign-in
##   prompt ever, except the one Sign in starts.
## - **Submission.** Only while the switch is on, opted in, the service is
##   available and signed in, and only a value of at least
##   `lb_min_submit_score`. Best score: with `lb_submit_every_game` = 1 every
##   final endless score is sent at the moments of 5.2 (`best_saved`), even
##   below the best (D22); besides, the saved best is sent while above the last
##   accepted `submitted_best` (with 0, only that). Total stars: when above
##   `submitted_stars`. A batch within `lb_submit_cooldown_s` of the last one
##   waits for the end of the cooldown. `submitted_*` is written (one save) only
##   on a success callback, and an accepted value clears that board's ranking
##   cache. A failed, offline or signed-out submission shows nothing and is not
##   queued: the best and the stars are tried again at the next app start, menu
##   open or score event (the local value is still above `submitted_*`); a
##   per-game score that is not a new best is lost (5.8.4).
## - **Boards.** Best score: the saved endless best (`best_saved`, the menu's
##   best) and the score of the game that just ended (`score_changed`). Total
##   stars: `ProgressStore.total_stars()`, at a level win that earned new stars.
##   A level's score, the daily challenge and the aquarium submit nothing;
##   "Reset best score" never lowers the all-time board.

## Show the one-line message toast with `text` (the Ranking screen does).
signal message_requested(text: String)
## The Sign in button's sign-in started or ended (the button dims and reads
## "Signing in…" while it runs).
signal sign_in_state_changed

const MSG_NOT_SIGNED_IN: String = "Not signed in"
const MSG_NO_CONNECTION: String = "No connection"

## The steps of a sign-in started by the Ranking screen's button (5.8.8).
enum SignInStep { NONE, STARTING, SIGNING }

## Null: `LeaderboardService.shared()` (tests give their own).
var service_override: LeaderboardService = null
## Seconds now; tests replace it to step over the cooldown.
var clock: Callable = func() -> float: return float(Time.get_ticks_msec()) / 1000.0
## The Ranking screen's model (5.8.7): one for the process, so its cache
## outlives the screen.
var ranking: RankingModel = RankingModel.new()

var _settings: SettingsStore = null
## Returns the `ProgressStore` (the game's, through the economy).
var _store_source: Callable = Callable()
var _min_score: int = 1
var _cooldown_s: float = 5.0
var _every_game: bool = true
## The saved endless best the sync knows (from the menu and `best_saved`).
var _best: int = 0
## The score of the running or last endless game (`score_changed`).
var _game_score: int = 0
## The game's score already handed to a batch (one game, one value, once).
var _game_score_taken: int = -1
## A game's final score waiting to be sent (0: none).
var _game_score_due: int = 0
## When the last batch was sent (seconds of `clock`).
var _last_batch_s: float = -1.0e9
## A batch waits for the end of the cooldown.
var _waiting: bool = false
## Value sent and not answered yet, per board.
var _in_flight: Dictionary = {}
## The sign-in started by the Ranking screen's button.
var _button_step: SignInStep = SignInStep.NONE
## The silent sign-in of a `start()` has not answered yet.
var _silent_pending: bool = false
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
	_every_game = balance.get_int("lb_submit_every_game") != 0
	ranking.setup(balance)
	ranking.clock = func() -> float: return float(clock.call())


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)


## The game's events, while in the tree.
func _game_events() -> Array[Array]:
	return [[GameEvents.best_saved, _on_best_saved], [GameEvents.level_won, _on_level_won],
			[GameEvents.score_changed, _on_score_changed], [GameEvents.game_started, _on_game_started]]


func _enter_tree() -> void:
	for pair: Array in _game_events():
		var event: Signal = pair[0]
		if not event.is_connected(pair[1]):
			event.connect(pair[1])


func _exit_tree() -> void:
	for pair: Array in _game_events():
		var event: Signal = pair[0]
		if event.is_connected(pair[1]):
			event.disconnect(pair[1])


func service() -> LeaderboardService:
	var current: LeaderboardService = service_override if service_override != null else LeaderboardService.shared()
	if current != _connected:
		if _connected != null:
			_connected.sign_in_finished.disconnect(_on_sign_in_finished)
			_connected.submit_finished.disconnect(_on_submit_finished)
		_connected = current
		_in_flight.clear()
		_silent_pending = false
		_button_step = SignInStep.NONE
		current.sign_in_finished.connect(_on_sign_in_finished)
		current.submit_finished.connect(_on_submit_finished)
	ranking.set_service(current)
	return current


func store() -> ProgressStore:
	return _store_source.call() as ProgressStore if _store_source.is_valid() else null


## The Settings switch (5.3): default on.
func is_enabled() -> bool:
	return _settings == null or _settings.leaderboard_enabled


## The menu draws the leaderboard button (5.4, AC-48, AC-54): the only way into
## the Ranking screen.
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
		_game_score_due = 0
		return
	_ensure_started()
	_flush()


## The Settings switch changed. On again with `opted_in`: the service starts
## silently and the waiting values are sent; no prompt. Off: the ranking cache
## is cleared (5.8.7).
func on_switch_changed() -> void:
	if not is_enabled():
		ranking.clear_cache()
	if is_active():
		retry()
	else:
		_waiting = false
		_game_score_due = 0
		set_process(false)


func _on_score_changed(score: int, _best_now: int) -> void:
	_game_score = maxi(score, 0)


func _on_game_started(_variant: String, _tilt_control: String) -> void:
	_game_score = 0
	_game_score_taken = -1


## The endless best was saved at a moment of 5.2: the game's final score is
## sent with `lb_submit_every_game` (D22), and the best if above the accepted.
func _on_best_saved(best_now: int) -> void:
	_note_best(best_now)
	if _every_game and _game_score >= _min_score and _game_score != _game_score_taken:
		_game_score_due = _game_score
		_game_score_taken = _game_score
	retry()


## A level win: only a win that earned new stars (the total rose) submits;
## a replay that earns nothing and the daily challenge (no stars) submit nothing.
func _on_level_won(_level_id: String, _stars: int, new_stars: int) -> void:
	if new_stars == 0:
		return
	retry()


func _note_best(best_now: int) -> void:
	_best = maxi(best_now, 0)


# --- The Ranking screen (5.8; AC-61, AC-69) ---------------------------------------

## The Ranking screen opened (only through the cup, so the service is available
## and the switch on). Starts nothing: signed out shows Signed out; opted in
## with the silent sign-in still on its way shows Loading until it answers.
func open_ranking() -> RankingModel:
	var current: LeaderboardService = service()
	ranking.open(_silent_pending and not current.is_signed_in())
	return ranking


## The Ranking screen closed (Back). A pending sign-in or request goes on and
## shows nothing.
func close_ranking() -> void:
	ranking.close()


## True while the Sign in button's sign-in runs.
func sign_in_pending() -> bool:
	return _button_step != SignInStep.NONE


## The Ranking screen's Sign in (5.8.8), the only way into a sign-in. Offline:
## the toast "No connection" and nothing starts. Otherwise the service starts
## (if it was not) and the platform is asked; success saves the opt-in (one
## write), sends the best and the star total (each if above 0) at once, clears
## the cache and loads Best score, All time; a decline or a failure shows "Not
## signed in" and saves nothing. The system window is never opened.
func sign_in_from_screen() -> void:
	if not button_visible() or sign_in_pending():
		return
	var current: LeaderboardService = service()
	if not current.has_connection():
		message_requested.emit(MSG_NO_CONNECTION)
		return
	if _started != current:
		_button_step = SignInStep.STARTING
		_ensure_started()
	elif _silent_pending:
		_button_step = SignInStep.STARTING
	else:
		_button_step = SignInStep.SIGNING
		current.sign_in()
	sign_in_state_changed.emit()


func _on_sign_in_finished(success: bool) -> void:
	var current: LeaderboardService = service()
	if _silent_pending:
		_silent_pending = false
		if _button_step == SignInStep.STARTING:
			if success:
				_signed_in_by_button()
			else:
				# The silent start found no account: the platform is asked now.
				_button_step = SignInStep.SIGNING
				current.sign_in()
			return
		# The silent sign-in of a start ("after sign-in is ready").
		if success:
			_flush()
		ranking.sign_in_answered(success)
		return
	if _button_step == SignInStep.SIGNING:
		if success:
			_signed_in_by_button()
		else:
			_button_step = SignInStep.NONE
			sign_in_state_changed.emit()
			message_requested.emit(MSG_NOT_SIGNED_IN)
		return
	if success:
		_flush()


## Signed in from the button: the opt-in is saved once, the values at sign-in
## are sent at once (no cooldown), the cache is cleared and the screen (if still
## open) loads Best score, All time. Nothing opens.
func _signed_in_by_button() -> void:
	_button_step = SignInStep.NONE
	var progress: ProgressStore = store()
	if progress != null and not progress.leaderboard_opted_in:
		progress.leaderboard_opted_in = true
		progress.save()
	_flush(true)
	ranking.signed_in()
	sign_in_state_changed.emit()


func _ensure_started() -> void:
	var current: LeaderboardService = service()
	if _started != current:
		_started = current
		_silent_pending = true
		current.start()


# --- Submission -------------------------------------------------------------------

## The local value of `board`.
func local_value(board: String) -> int:
	if board == LeaderboardService.BOARD_BEST:
		return _best
	var progress: ProgressStore = store()
	return progress.total_stars() if progress != null else 0


## The boards to send now: Best score gets a game's final score when one waits
## (D22), else the best when above the accepted one; Total stars when above the
## accepted one. Each at least the minimum and not already on its way. Board id
## to value.
func due() -> Dictionary:
	var out: Dictionary = {}
	var progress: ProgressStore = store()
	if progress == null:
		return out
	for board: String in LeaderboardService.BOARDS:
		if board == LeaderboardService.BOARD_BEST and _game_score_due >= _min_score:
			out[board] = _game_score_due
			continue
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
		_game_score_due = 0
		return
	var current: LeaderboardService = service()
	if not current.is_signed_in():
		# Not queued (5.2): a per-game score that cannot go now is lost.
		_game_score_due = 0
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
	_game_score_due = 0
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
	# The player sees the new score on the next open (5.8.7).
	ranking.clear_cache(board)
	var progress: ProgressStore = store()
	if progress != null and value > progress.submitted_value(board):
		progress.set_submitted_value(board, value)
		progress.save()
