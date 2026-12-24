class_name AdServiceAdMob
extends AdService
## Rewarded ads through Google AdMob (m4-design.md 6.8, 6.9; SOU-265), behind
## the `AdService` interface: the screens and `AdOffers` see no difference.
## `AdService.create()` makes it on Android when the Poing Studios plugin's two
## singletons are there: a debug build with Google's public **test** unit ids,
## a release build only with real ids (none are configured yet).
##
## It talks to the plugin's Android singletons directly, with the calls and
## signals the plugin's own `MobileAds.gd`, `RewardedAdLoader.gd` and
## `RewardedAd.gd` use. Tests give it fakes of those two objects; nothing here
## loads the plugin's editor mock or touches the network itself.
##
## - `start()` initialises the SDK once. When the SDK is ready it sets the
##   request configuration of 6.9 (rating G, both tags false), then loads one
##   ad per placement.
## - After an ad closes, or fails to show, the next one is loaded at once.
##   A failed load is retried after `ad_reload_backoff_s` (15, 30, 60, then 60 s).
## - An ad loaded `AD_MAX_AGE_S` ago (Google's one-hour limit) is thrown away
##   and loaded again.
## - Signals as in `ad_service.gd`: `ad_opened`, `reward_earned` before
##   `ad_closed(placement, true)`; closed early: `ad_closed(placement, false)`;
##   a failed show: `ad_failed`. Each ad object (uid) is destroyed after use.
##   A callback for an ad that is no longer the one in that state (late, or a
##   second time) is ignored, so a reward is never paid twice.
## - The 8 s show timeout, the muting and the counters stay in `AdOffers`.
## - Debug builds log one line per step with the prefix `[ads]`.

## The plugin's rewarded-ad uid states of one placement.
enum State { IDLE, LOADING, READY, FAILED, SHOWING }
const STATE_IDS: Array[String] = ["idle", "loading", "ready", "failed", "showing"]

const LOG_PREFIX: String = "[ads]"
## Google: a loaded rewarded ad may be shown for one hour.
const AD_MAX_AGE_S: float = 3600.0
## Used when the balance has no `ad_reload_backoff_s` (6.8).
const DEFAULT_BACKOFF_S: Array[float] = [15.0, 30.0, 60.0]
const FAIL_NOT_LOADED: String = "not_loaded"
const FAIL_BUSY: String = "busy"
const FAIL_SHOW: String = "show_failed"
const FAIL_NO_PLUGIN: int = -1

## The plugin's signals and the handler of each (all connected deferred, so
## a callback from the Android thread runs on the main loop).
const CORE_SIGNALS: Dictionary = {
	"on_initialization_complete": "_on_initialization_complete",
}
const REWARDED_SIGNALS: Dictionary = {
	"on_rewarded_ad_loaded": "_on_loaded",
	"on_rewarded_ad_failed_to_load": "_on_failed_to_load",
	"on_rewarded_ad_showed_full_screen_content": "_on_showed",
	"on_rewarded_ad_user_earned_reward": "_on_user_earned_reward",
	"on_rewarded_ad_dismissed_full_screen_content": "_on_dismissed",
	"on_rewarded_ad_failed_to_show_full_screen_content": "_on_failed_to_show",
}


## One placement's ad.
class Slot:
	extends RefCounted
	var placement: String = ""
	var unit_id: String = ""
	## A `State` of the outer class.
	var state: int = 0
	## The plugin's uid of the ad being loaded, ready or on screen; -1: none.
	var uid: int = -1
	var loaded_at: float = 0.0
	## The last load or show error code (0: none).
	var error_code: int = 0
	## Failed loads in a row (the backoff step).
	var failures: int = 0
	## When the next load is due after a failure; < 0: none due.
	var retry_at: float = -1.0
	var opened: bool = false
	var rewarded: bool = false


## The plugin's `PoingGodotAdMob` and `PoingGodotAdMobRewardedAd` (fakes in tests).
var core: Object = null
var rewarded_plugin: Object = null
## placement -> unit id (`AdService.unit_ids`).
var placement_units: Dictionary = {}
## The request configuration of 6.9 as the plugin takes it.
var request_configuration: Dictionary = {}
## True when the unit ids are Google's test ids (a debug build).
var test_ads: bool = true
## Seconds between retries of a failed load (the last one repeats).
var backoff_s: Array[float] = DEFAULT_BACKOFF_S.duplicate()
## Seconds, monotonic. Tests drive their own clock; null: the engine's ticks.
var clock: Callable = Callable()
## Log lines with `LOG_PREFIX` (debug builds). Tests read `log_lines`.
var log_enabled: bool = OS.is_debug_build()
var log_lines: Array[String] = []
## Poll the retries and the expiry once a frame (tests call `poll()` themselves).
var auto_poll: bool = true

var _slots: Dictionary = {}
var _started: bool = false
var _initialized: bool = false
var _showing: String = ""


## The service on a phone: the plugin's real singletons, the unit ids of the
## build and the configuration of `data/ad_config.json`.
static func from_plugin(ids: Dictionary, config: Dictionary, debug_build: bool) -> AdServiceAdMob:
	var core_singleton: Object = Engine.get_singleton(AdService.ADMOB_SINGLETON) if Engine.has_singleton(AdService.ADMOB_SINGLETON) else null
	var rewarded_singleton: Object = Engine.get_singleton(AdService.ADMOB_REWARDED_SINGLETON) if Engine.has_singleton(AdService.ADMOB_REWARDED_SINGLETON) else null
	var service: AdServiceAdMob = AdServiceAdMob.new(core_singleton, rewarded_singleton, ids, config)
	service.test_ads = debug_build
	var balance: Balance = Balance.load_default()
	if balance != null:
		var steps: PackedFloat64Array = balance.get_float_array("ad_reload_backoff_s")
		if not steps.is_empty():
			service.backoff_s.clear()
			for step: float in steps:
				service.backoff_s.append(step)
	return service


## The request configuration of 6.9 from `data/ad_config.json`, in the
## dictionary the plugin's `RequestConfiguration.convert_to_dictionary()` makes.
static func request_configuration_from(config: Dictionary) -> Dictionary:
	var request: RequestConfiguration = RequestConfiguration.new()
	var rating: Variant = config.get("max_ad_content_rating", RequestConfiguration.MAX_AD_CONTENT_RATING_G)
	request.max_ad_content_rating = str(rating) if rating is String else RequestConfiguration.MAX_AD_CONTENT_RATING_G
	request.tag_for_child_directed_treatment = RequestConfiguration.TagForChildDirectedTreatment.TRUE \
			if bool(config.get("tag_for_child_directed_treatment", false)) else RequestConfiguration.TagForChildDirectedTreatment.FALSE
	request.tag_for_under_age_of_consent = RequestConfiguration.TagForUnderAgeOfConsent.TRUE \
			if bool(config.get("tag_for_under_age_of_consent", false)) else RequestConfiguration.TagForUnderAgeOfConsent.FALSE
	return request.convert_to_dictionary()


func _init(core_singleton: Object = null, rewarded_singleton: Object = null, ids: Dictionary = {}, config: Dictionary = {}) -> void:
	core = core_singleton
	rewarded_plugin = rewarded_singleton
	placement_units = ids.duplicate()
	request_configuration = request_configuration_from(config)
	for placement: String in AdService.PLACEMENTS:
		var slot: Slot = Slot.new()
		slot.placement = placement
		slot.unit_id = str(placement_units.get(placement, ""))
		_slots[placement] = slot


func kind() -> String:
	return AdService.KIND_ADMOB


## Initialises the SDK once (a second call does nothing).
func start() -> void:
	if _started:
		return
	_started = true
	if core == null or rewarded_plugin == null:
		_log("init: the plugin is missing, no ads")
		for slot: Slot in _slots.values():
			slot.state = State.FAILED
			slot.error_code = FAIL_NO_PLUGIN
		return
	for signal_name: String in CORE_SIGNALS:
		_connect(core, signal_name, Callable(self, CORE_SIGNALS[signal_name]))
	for signal_name: String in REWARDED_SIGNALS:
		_connect(rewarded_plugin, signal_name, Callable(self, REWARDED_SIGNALS[signal_name]))
	if auto_poll:
		var tree: SceneTree = Engine.get_main_loop() as SceneTree
		if tree != null and not tree.process_frame.is_connected(poll):
			tree.process_frame.connect(poll)
	_log("init (%s ids)" % ("test" if test_ads else "real"))
	core.call("initialize")


func is_started() -> bool:
	return _started


func is_initialized() -> bool:
	return _initialized


func is_ad_available(placement: String = "") -> bool:
	if not _showing.is_empty():
		return false
	if placement.is_empty():
		for slot: Slot in _slots.values():
			if _is_ready(slot):
				return true
		return false
	var slot: Slot = _slots.get(placement) as Slot
	return slot != null and _is_ready(slot)


func is_loading(placement: String = "") -> bool:
	if placement.is_empty():
		for slot: Slot in _slots.values():
			if slot.state == State.LOADING:
				return true
		return false
	var slot: Slot = _slots.get(placement) as Slot
	return slot != null and slot.state == State.LOADING


func is_showing() -> bool:
	return not _showing.is_empty()


## Shows the loaded ad of `placement`. Only `AdOffers.watch` calls this. With
## no ready ad, or another ad on screen, `ad_failed` comes on the next frame.
func show_rewarded(placement: String) -> void:
	if not _showing.is_empty():
		_log("show %s refused: %s is on screen" % [placement, _showing])
		ad_failed.emit.call_deferred(placement, FAIL_BUSY)
		return
	var slot: Slot = _slots.get(placement) as Slot
	if slot == null or not _is_ready(slot):
		_log("show %s refused: no ad loaded" % placement)
		ad_failed.emit.call_deferred(placement, FAIL_NOT_LOADED)
		return
	slot.state = State.SHOWING
	slot.opened = false
	slot.rewarded = false
	_showing = placement
	_log("show %s (uid %d)" % [placement, slot.uid])
	availability_changed.emit(placement)
	rewarded_plugin.call("show", slot.uid)


## The state of `placement`: "idle", "loading", "ready", "failed", "showing".
func placement_state(placement: String) -> String:
	var slot: Slot = _slots.get(placement) as Slot
	return STATE_IDS[slot.state] if slot != null else "unknown"


## The last error code of `placement` (0: none; -1: no plugin).
func error_code(placement: String) -> int:
	var slot: Slot = _slots.get(placement) as Slot
	return slot.error_code if slot != null else 0


## The uid of `placement`'s current ad (-1: none). Tests use it.
func uid_of(placement: String) -> int:
	var slot: Slot = _slots.get(placement) as Slot
	return slot.uid if slot != null else -1


func describe() -> String:
	var words: PackedStringArray = PackedStringArray()
	for placement: String in AdService.PLACEMENTS:
		var slot: Slot = _slots[placement] as Slot
		var state: String = STATE_IDS[slot.state]
		if not _initialized and slot.state == State.IDLE:
			state = "starting"
		elif slot.state == State.FAILED:
			state = "failed (code %d)" % slot.error_code
		words.append("%s %s" % [placement, state])
	return "%s: %s" % ["Google test ads" if test_ads else "AdMob", ", ".join(words)]


## Runs the retries that are due and throws away expired ads (once a frame,
## or from tests with their own clock).
func poll() -> void:
	if not _initialized:
		return
	var now: float = _now()
	for slot: Slot in _slots.values():
		if slot.state == State.FAILED and slot.retry_at >= 0.0 and now >= slot.retry_at:
			_load(slot)
		elif slot.state == State.READY and now - slot.loaded_at >= AD_MAX_AGE_S:
			_log("expired %s (uid %d, loaded %.0f s ago)" % [slot.placement, slot.uid, now - slot.loaded_at])
			_retire(slot)
			availability_changed.emit(slot.placement)
			_load(slot)


## Stops polling (tests, and a service the developer switch let go of for good).
func stop_polling() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null and tree.process_frame.is_connected(poll):
		tree.process_frame.disconnect(poll)


# --- The plugin's callbacks ------------------------------------------------------

func _on_initialization_complete(_status: Variant = null) -> void:
	if _initialized:
		_log("init complete again: ignored")
		return
	_initialized = true
	_log("init complete; request configuration %s" % JSON.stringify(request_configuration))
	# Before the first request (6.9). The plugin takes the test device ids apart.
	var no_test_devices: Array[String] = []
	core.call("set_request_configuration", request_configuration, no_test_devices)
	for placement: String in AdService.PLACEMENTS:
		_load(_slots[placement] as Slot)


func _on_loaded(uid: int) -> void:
	var slot: Slot = _slot_for(uid, State.LOADING)
	if slot == null:
		_log("loaded uid %d: late or repeated, ignored" % uid)
		return
	slot.state = State.READY
	slot.loaded_at = _now()
	slot.failures = 0
	slot.error_code = 0
	slot.retry_at = -1.0
	_log("loaded %s (uid %d)" % [slot.placement, uid])
	availability_changed.emit(slot.placement)


func _on_failed_to_load(uid: int, error: Variant = null) -> void:
	var slot: Slot = _slot_for(uid, State.LOADING)
	if slot == null:
		_log("load failure uid %d: late or repeated, ignored" % uid)
		return
	var wait: float = backoff_s[mini(slot.failures, backoff_s.size() - 1)] if not backoff_s.is_empty() else DEFAULT_BACKOFF_S[-1]
	slot.failures += 1
	slot.state = State.FAILED
	slot.error_code = _code(error)
	# No ad object came of it: the uid is only forgotten (the plugin's own
	# loader does not destroy it either).
	slot.uid = -1
	slot.retry_at = _now() + wait
	_log("load failed %s (uid %d) code %d: %s; retry in %.0f s" % [slot.placement, uid, slot.error_code, _message(error), wait])
	availability_changed.emit(slot.placement)


func _on_showed(uid: int) -> void:
	var slot: Slot = _slot_for(uid, State.SHOWING)
	if slot == null or slot.opened:
		_log("opened uid %d: late or repeated, ignored" % uid)
		return
	slot.opened = true
	_log("opened %s (uid %d)" % [slot.placement, uid])
	ad_opened.emit(slot.placement)


func _on_user_earned_reward(uid: int, _item: Variant = null) -> void:
	var slot: Slot = _slot_for(uid, State.SHOWING)
	if slot == null or slot.rewarded:
		_log("reward uid %d: late or repeated, ignored" % uid)
		return
	slot.rewarded = true
	_log("reward %s (uid %d)" % [slot.placement, uid])
	reward_earned.emit(slot.placement)


func _on_dismissed(uid: int) -> void:
	var slot: Slot = _slot_for(uid, State.SHOWING)
	if slot == null:
		_log("close uid %d: late or repeated, ignored" % uid)
		return
	var rewarded: bool = slot.rewarded
	_retire(slot)
	_log("close %s (uid %d) rewarded %s" % [slot.placement, uid, rewarded])
	ad_closed.emit(slot.placement, rewarded)
	_load(slot)


func _on_failed_to_show(uid: int, error: Variant = null) -> void:
	var slot: Slot = _slot_for(uid, State.SHOWING)
	if slot == null:
		_log("show failure uid %d: late or repeated, ignored" % uid)
		return
	_retire(slot)
	slot.error_code = _code(error)
	_log("show failed %s (uid %d) code %d: %s" % [slot.placement, uid, slot.error_code, _message(error)])
	ad_failed.emit(slot.placement, "%s:%d" % [FAIL_SHOW, slot.error_code])
	_load(slot)


# --- Inside ------------------------------------------------------------------

func _is_ready(slot: Slot) -> bool:
	return slot.state == State.READY and _now() - slot.loaded_at < AD_MAX_AGE_S


## Starts loading `slot`'s next ad with a new plugin uid.
func _load(slot: Slot) -> void:
	if not _initialized or rewarded_plugin == null:
		return
	if slot.state == State.LOADING or slot.state == State.READY or slot.state == State.SHOWING:
		return
	if slot.unit_id.is_empty():
		return
	var uid: int = int(rewarded_plugin.call("create"))
	slot.uid = uid
	slot.state = State.LOADING
	slot.retry_at = -1.0
	slot.opened = false
	slot.rewarded = false
	_log("load %s (uid %d, %s)" % [slot.placement, uid, slot.unit_id])
	availability_changed.emit(slot.placement)
	# As the plugin's RewardedAdLoader.load: the request dictionary and keywords.
	var request: AdRequest = AdRequest.new()
	rewarded_plugin.call("load", slot.unit_id, request.convert_to_dictionary(), request.keywords, uid)


## Destroys `slot`'s ad object and leaves the slot idle.
func _retire(slot: Slot) -> void:
	if slot.uid >= 0 and rewarded_plugin != null:
		rewarded_plugin.call("destroy", slot.uid)
	if _showing == slot.placement:
		_showing = ""
	slot.uid = -1
	slot.state = State.IDLE
	slot.opened = false


## The slot whose current ad is `uid` and in `state`, or null.
func _slot_for(uid: int, state: State) -> Slot:
	for slot: Slot in _slots.values():
		if slot.uid == uid and slot.uid >= 0 and slot.state == state:
			return slot
	return null


func _connect(source: Object, signal_name: String, callable: Callable) -> void:
	if not source.is_connected(signal_name, callable):
		source.connect(signal_name, callable, CONNECT_DEFERRED)


func _now() -> float:
	if clock.is_valid():
		return float(clock.call())
	return Time.get_ticks_msec() / 1000.0


static func _code(error: Variant) -> int:
	if error is Dictionary:
		return int((error as Dictionary).get("code", -1))
	return -1


static func _message(error: Variant) -> String:
	if error is Dictionary:
		return str((error as Dictionary).get("message", ""))
	return ""


func _log(line: String) -> void:
	if not log_enabled:
		return
	var text: String = "%s %s" % [LOG_PREFIX, line]
	log_lines.append(text)
	print(text)
