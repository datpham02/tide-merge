class_name AdOffers
extends RefCounted
## The one place the screens ask "may I draw this Watch button?" and "start it"
## (m4-design.md 6.1, 6.8). `can_offer` is true only when the service has an ad
## loaded **and** the caps allow it **and** the context holds (the cause of the
## end, once per game or attempt). `watch` is the only caller of
## `AdService.show_rewarded` and is only ever called from a Watch button's tap
## (AC-27). The day counters of `[ads]` are written here, in one save, when the
## reward is granted and not before (6.1 rule 4, AC-29); the chest's coins are
## in that same save (6.7). Screens never touch the service or the counters.
##
## While an ad runs the Music and SFX buses are held muted (6.8, m4 audio spec
## 6.1); they come back to the player's switches when the ad closes or fails.
## If the ad has not opened `ad_show_timeout_s` after the tap, the attempt is
## treated as failed (nothing used, no message).

## A Watch button of `placement` was drawn (the log's `ad_offers`).
signal offered(placement: String)
## A Watch tap started an ad (the log's `ad_taps`).
signal tapped(placement: String)
## The ad closed with its reward; the counters (and the chest's coins) are saved.
## Emitted after `watch_ended` and after the buses are restored.
signal reward_granted(placement: String)
## Every end of a watch: closed (with or without the reward), failed, timed out.
signal watch_ended(placement: String, rewarded: bool)

## Context keys for the game and the level placements: `eligible` is the
## context rule (the endless loss rule, "Pile too high", "Out of drops" outside
## a Survive level), `used` the rewards of this placement in this game/attempt.
const CONTEXT_ELIGIBLE: String = "eligible"
const CONTEXT_USED: String = "used"

static var _shared: AdOffers = null

## Null: `AdService.shared()`, the game's economy (`PowerUps.shared()`) and the
## data file. Tests give their own.
var service: AdService = null
var economy_override: Economy = null
var balance: Balance = null
## A fixed "today" for tests ("YYYY-MM-DD"); empty: the device's local date.
var today_override: String = ""

var _watching: String = ""
var _watch_service: AdService = null
var _opened: bool = false
var _rewarded: bool = false
var _token: int = 0
## The show timeout of the running watch; released when the watch ends, so no
## timer is left pending (a pending timer at exit is reported as a leak).
var _timer: SceneTreeTimer = null


static func shared() -> AdOffers:
	if _shared == null:
		_shared = AdOffers.new()
	return _shared


static func set_shared(offers: AdOffers) -> void:
	_shared = offers


func _init(ad_service: AdService = null, bank: Economy = null, tunables: Balance = null) -> void:
	service = ad_service
	economy_override = bank
	balance = tunables


func ad_service() -> AdService:
	return service if service != null else AdService.shared()


func economy() -> Economy:
	if economy_override != null:
		return economy_override
	return PowerUps.shared().economy


func tunables() -> Balance:
	if balance == null:
		var bank: Economy = economy()
		balance = bank.balance if bank != null else Balance.load_default()
	return balance


## The local calendar day the caps count on (6.1 rule 7).
func today() -> String:
	return today_override if not today_override.is_empty() else Time.get_date_string_from_system()


## Rewards a game or attempt may take of `placement` (1 for Revive and +5
## drops); the chest has no per-game cap.
func per_game_cap(placement: String) -> int:
	match placement:
		AdService.PLACEMENT_REVIVE:
			return tunables().get_int("revive_per_game")
		AdService.PLACEMENT_EXTRA_DROPS:
			return tunables().get_int("extra_drops_per_attempt")
	return 1 << 30


## The caps of 6.1 and the context, without asking the service (the game uses
## this to know whether an end screen could draw a row at all).
func caps_allow(placement: String, context: Dictionary = {}) -> bool:
	if not AdService.PLACEMENTS.has(placement):
		return false
	var bank: Economy = economy()
	if bank == null or bank.store == null:
		return false
	var store: ProgressStore = bank.store
	var day: String = today()
	if store.ads_total_on(day) >= store.ads_cap():
		return false
	if store.ads_granted_on(placement, day) >= store.ad_cap(placement):
		return false
	if placement == AdService.PLACEMENT_CHEST:
		return true
	if not bool(context.get(CONTEXT_ELIGIBLE, false)):
		return false
	return int(context.get(CONTEXT_USED, 0)) < per_game_cap(placement)


## May a Watch button of `placement` be drawn now (AC-24, AC-25)?
func can_offer(placement: String, context: Dictionary = {}) -> bool:
	return caps_allow(placement, context) and ad_service().is_ad_available(placement)


## True from a Watch tap until its ad closed or failed.
func is_watching() -> bool:
	return not _watching.is_empty()


func watching_placement() -> String:
	return _watching


## A Watch button was drawn (counted for the log, 10).
func note_offer(placement: String) -> void:
	offered.emit(placement)


## Starts the rewarded ad of `placement`. Only a Watch button's tap calls this.
## False (nothing happens) when another ad runs or `can_offer` is false.
func watch(placement: String, context: Dictionary = {}) -> bool:
	if is_watching() or not can_offer(placement, context):
		return false
	var svc: AdService = ad_service()
	_watching = placement
	_watch_service = svc
	_opened = false
	_rewarded = false
	_token += 1
	svc.ad_opened.connect(_on_opened)
	svc.reward_earned.connect(_on_reward_earned)
	svc.ad_closed.connect(_on_closed)
	svc.ad_failed.connect(_on_failed)
	_set_ad_mute(true)
	tapped.emit(placement)
	_start_timeout(_token)
	svc.show_rewarded(placement)
	return true


func _start_timeout(token: int) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var seconds: float = tunables().get_float("ad_show_timeout_s")
	if tree == null or seconds <= 0.0:
		return
	_timer = tree.create_timer(seconds, true, false, true)
	_timer.timeout.connect(_on_timeout.bind(token))


func _on_opened(placement: String) -> void:
	if placement == _watching:
		_opened = true


## The grant (6.1 rule 4): the counters, and for the chest its coins, in one save.
func _on_reward_earned(placement: String) -> void:
	if placement != _watching or _rewarded:
		return
	_rewarded = true
	var bank: Economy = economy()
	if bank == null or bank.store == null:
		return
	bank.store.record_ad_reward(placement, today())
	if placement == AdService.PLACEMENT_CHEST:
		bank.add_coins(tunables().get_int("chest_coins"))
	bank.store.save()


func _on_closed(placement: String, _rewarded_by_sdk: bool) -> void:
	if placement == _watching:
		_end(_rewarded)


func _on_failed(placement: String, _reason: String) -> void:
	if placement == _watching:
		_end(_rewarded)


## 6.8: the SDK did not open the ad in time: failed, nothing used.
func _on_timeout(token: int) -> void:
	if token == _token and is_watching() and not _opened:
		_end(false)


func _end(rewarded: bool) -> void:
	var placement: String = _watching
	var svc: AdService = _watch_service
	_watching = ""
	_watch_service = null
	if _timer != null:
		# Ends the timer now; its stale token is ignored.
		_timer.time_left = 0.0
		_timer = null
	if svc != null:
		for pair: Array in [[svc.ad_opened, _on_opened], [svc.reward_earned, _on_reward_earned], [svc.ad_closed, _on_closed], [svc.ad_failed, _on_failed]]:
			var sig: Signal = pair[0]
			var callable: Callable = pair[1]
			if sig.is_connected(callable):
				sig.disconnect(callable)
	_set_ad_mute(false)
	watch_ended.emit(placement, rewarded)
	if rewarded:
		reward_granted.emit(placement)


func _set_ad_mute(on: bool) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	var audio: AudioDirector = tree.root.get_node_or_null("Audio") as AudioDirector
	if audio != null:
		audio.set_ad_mute(on)
