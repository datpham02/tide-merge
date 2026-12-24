extends TestCase
## M4-B2 part 1 (SOU-265): `AdServiceAdMob` in test mode, driven by fakes of the
## AdMob plugin's two Android singletons (never the plugin's editor mock, never
## the network) and by the test's own clock. The factory in every case, the
## configuration (Google's test ids only), init and the request configuration,
## load / show / reward / close, closed early, failed loads and the backoff, a
## failed show, late and repeated callbacks, the one-hour expiry, the caps and
## `AdOffers` with this service (the audio hold, an app pause during the ad),
## the debug log, the Settings developer line and switch, and the reduced
## plugin (nothing downloads, no mock, iOS and mediation off).

const DAY: String = "2026-12-24"
const TEST_UNIT: String = "ca-app-pub-3940256099942544/5224354917"
const SAMPLE_APP_ID: String = "ca-app-pub-3940256099942544~3347511713"
const SETTINGS_SCENE: String = "res://scenes/ui/settings/settings.tscn"
const MAX_FRAMES: int = 600
## A made-up publisher for "real" ids: never sent anywhere, the fakes only.
const FAKE_REAL_UNIT: String = "ca-app-pub-1111111111111111/2222222222"

var _progress_path: String = TestCase.unique_user_path("test_ads_admob_progress.cfg")
## The test's clock (seconds), read by the service through `clock`.
var _now: float = 1000.0


## The plugin's `PoingGodotAdMob` singleton: the calls MobileAds.gd makes.
class FakeCore:
	extends RefCounted
	signal on_initialization_complete(status: Dictionary)
	var initialize_calls: int = 0
	var configurations: Array = []
	## Every call of both fakes in order ("initialize", "configure", "load").
	var calls: Array[String] = []

	func initialize() -> void:
		initialize_calls += 1
		calls.append("initialize")

	func set_request_configuration(configuration: Dictionary, test_device_ids: Array) -> void:
		configurations.append([configuration, test_device_ids])
		calls.append("configure")


## The plugin's `PoingGodotAdMobRewardedAd` singleton: the calls and signals of
## RewardedAdLoader.gd and RewardedAd.gd.
class FakeRewarded:
	extends RefCounted
	signal on_rewarded_ad_loaded(uid: int)
	signal on_rewarded_ad_failed_to_load(uid: int, error: Dictionary)
	signal on_rewarded_ad_showed_full_screen_content(uid: int)
	signal on_rewarded_ad_user_earned_reward(uid: int, item: Dictionary)
	signal on_rewarded_ad_dismissed_full_screen_content(uid: int)
	signal on_rewarded_ad_failed_to_show_full_screen_content(uid: int, error: Dictionary)
	signal on_rewarded_ad_impression(uid: int)
	var core: FakeCore = null
	var next_uid: int = 100
	## [unit id, request dictionary, keywords, uid] per load.
	var loads: Array = []
	var shows: Array[int] = []
	var destroyed: Array[int] = []

	func create() -> int:
		next_uid += 1
		return next_uid

	func load(unit_id: String, request: Dictionary, keywords: Array, uid: int) -> void:
		loads.append([unit_id, request, keywords, uid])
		if core != null:
			core.calls.append("load")

	func show(uid: int) -> void:
		shows.append(uid)

	func destroy(uid: int) -> void:
		destroyed.append(uid)

	func last_uid() -> int:
		return int(loads[-1][3]) if not loads.is_empty() else -1

	static func error(code: int) -> Dictionary:
		return {"code": code, "domain": "com.google.android.gms.ads", "message": "fake %d" % code, "cause": {}, "response_info": {}}


# --- Helpers -----------------------------------------------------------------------

func _config() -> Dictionary:
	return AdService.load_config()


## A service on fresh fakes, started or not, with the test's clock and no
## frame polling. Returns [service, core, rewarded].
func _make(started: bool = true, initialized: bool = true) -> Array:
	var core: FakeCore = FakeCore.new()
	var rewarded: FakeRewarded = FakeRewarded.new()
	rewarded.core = core
	var service: AdServiceAdMob = AdServiceAdMob.new(core, rewarded, AdService.unit_ids(_config(), true), _config())
	service.auto_poll = false
	service.log_enabled = false
	service.clock = func() -> float: return _now
	if started:
		service.start()
		if initialized:
			core.on_initialization_complete.emit({})
	return [service, core, rewarded]


## Lets the deferred plugin callbacks run.
func _flush() -> void:
	await tree().process_frame
	await tree().process_frame


## Records the service's signals in order as "name:placement[:arg]".
func _record(service: AdService) -> Array[String]:
	var events: Array[String] = []
	service.ad_opened.connect(func(p: String) -> void: events.append("opened:%s" % p))
	service.reward_earned.connect(func(p: String) -> void: events.append("reward:%s" % p))
	service.ad_closed.connect(func(p: String, r: bool) -> void: events.append("closed:%s:%s" % [p, r]))
	service.ad_failed.connect(func(p: String, why: String) -> void: events.append("failed:%s:%s" % [p, why]))
	return events


## Loads every placement (after init) and returns the uid of `placement`.
func _ready_ad(service: AdServiceAdMob, rewarded: FakeRewarded, placement: String) -> int:
	for entry: Array in rewarded.loads.duplicate():
		rewarded.on_rewarded_ad_loaded.emit(int(entry[3]))
	await _flush()
	return service.uid_of(placement)


func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))


func _economy() -> Economy:
	_remove_files()
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
	store.starter_granted = true
	store.coins = 100
	store.save()
	return Economy.new(store, balance)


func _saved() -> ProgressStore:
	return ProgressStore.load_from(Balance.load_default(), _progress_path)


func _offers(service: AdService, economy: Economy) -> AdOffers:
	var offers: AdOffers = AdOffers.new(service, economy, economy.balance)
	offers.today_override = DAY
	return offers


func _wait_until(condition: Callable, limit: int = MAX_FRAMES) -> int:
	var frames: int = 0
	while frames < limit and not condition.call():
		await tree().process_frame
		frames += 1
	return frames


# --- The factory (6.8, AC-26, AC-58) ------------------------------------------------

func test_the_factory_in_every_case() -> bool:
	var config: Dictionary = _config()
	var real: Dictionary = config.duplicate(true)
	for placement: String in AdService.PLACEMENTS:
		real["placements"][placement]["unit_id"] = FAKE_REAL_UNIT
	var no_test_ids: Dictionary = config.duplicate(true)
	no_test_ids["placements"]["chest"]["test_unit_id"] = ""
	var test_as_real: Dictionary = config.duplicate(true)
	for placement: String in AdService.PLACEMENTS:
		test_as_real["placements"][placement]["unit_id"] = TEST_UNIT
	var cases: Array = [
		# [debug, plugin, config, simulated, kind, why]
		[true, true, config, false, AdService.KIND_ADMOB, "debug, plugin, test ids: Google test ads"],
		[true, true, config, true, AdService.KIND_DEBUG_STUB, "debug, plugin, switched to Simulated: the stub"],
		[true, false, config, false, AdService.KIND_DEBUG_STUB, "debug without the plugin (desktop): the stub"],
		[true, true, no_test_ids, false, AdService.KIND_DEBUG_STUB, "debug, plugin, a placement without a test id: the stub"],
		[true, true, real, false, AdService.KIND_ADMOB, "debug with real ids configured still uses the test ids"],
		[false, true, config, false, AdService.KIND_NONE, "release, plugin, no real ids (today): none"],
		[false, false, config, false, AdService.KIND_NONE, "release without the plugin: none"],
		[false, true, real, false, AdService.KIND_ADMOB, "release, plugin, real ids: AdMob"],
		[false, false, real, false, AdService.KIND_NONE, "release, real ids, no plugin: none"],
		[false, true, test_as_real, false, AdService.KIND_NONE, "release whose 'real' ids are test ids: none"],
		[false, true, real, true, AdService.KIND_ADMOB, "release ignores the developer switch"],
	]
	for entry: Array in cases:
		var service: AdService = AdService.create(entry[0], entry[1], entry[2], entry[3])
		assert_eq(service.kind(), entry[4], entry[5])
		if not bool(entry[0]):
			assert_true(not (service is AdServiceDebugStub), "%s: never the stub in a release build" % entry[5])
		if service is AdServiceAdMob:
			var admob: AdServiceAdMob = service as AdServiceAdMob
			assert_eq(admob.test_ads, bool(entry[0]), "%s: test ads exactly in a debug build" % entry[5])
			for placement: String in AdService.PLACEMENTS:
				var id: String = str(admob.placement_units[placement])
				if bool(entry[0]):
					assert_eq(id, TEST_UNIT, "%s: %s uses Google's test unit" % [entry[5], placement])
				else:
					assert_true(AdService.is_real_unit_id(id) and not AdService.is_test_unit_id(id), "%s: %s never a test unit (%s)" % [entry[5], placement, id])
	# On a desktop the plugin is never "present", whatever the build.
	assert_true(OS.get_name() == "Android" or not AdService.plugin_present(), "no plugin off Android")
	assert_true(not AdService.switch_available(true, false) and not AdService.switch_available(false, true) and AdService.switch_available(true, true), "the switch: debug with the plugin only")
	# The defaults of this run (a desktop debug run): the simulated stub.
	assert_eq(AdService.create().kind(), AdService.KIND_DEBUG_STUB if OS.is_debug_build() else AdService.KIND_NONE, "this desktop run keeps the simulated stub")
	# A phone service made without the singletons fails every placement, quietly.
	var orphan: AdServiceAdMob = AdServiceAdMob.from_plugin(AdService.unit_ids(config, true), config, true)
	orphan.auto_poll = false
	orphan.log_enabled = false
	orphan.start()
	assert_true(not orphan.is_ad_available() and not orphan.is_loading(), "no plugin: no ad, nothing loading")
	assert_eq(orphan.error_code(AdService.PLACEMENT_REVIVE), AdServiceAdMob.FAIL_NO_PLUGIN, "no plugin: failed with -1")
	assert_eq(orphan.backoff_s, [15.0, 30.0, 60.0] as Array[float], "the backoff comes from the balance (6.8)")
	return true


func test_the_config_holds_only_google_test_ids() -> bool:
	var config: Dictionary = _config()
	assert_true(not config.is_empty(), "data/ad_config.json parses")
	assert_eq(str(config.get("max_ad_content_rating")), "G", "rating G (6.9, D13)")
	assert_eq(config.get("tag_for_child_directed_treatment"), false, "child-directed tag false")
	assert_eq(config.get("tag_for_under_age_of_consent"), false, "under-age tag false")
	var placements: Dictionary = config.get("placements", {}) as Dictionary
	assert_eq(placements.keys().size(), 3, "three placements")
	for placement: String in AdService.PLACEMENTS:
		var entry: Dictionary = placements.get(placement, {}) as Dictionary
		assert_eq(str(entry.get("test_unit_id")), TEST_UNIT, "%s: Google's rewarded test unit" % placement)
		assert_true(AdService.is_test_unit_id(str(entry.get("test_unit_id"))), "%s: a test id" % placement)
		assert_eq(str(entry.get("unit_id")), "", "%s: no real id" % placement)
	# Nowhere in the file is an id of any other publisher.
	var text: String = FileAccess.get_file_as_string(AdService.CONFIG_PATH)
	var regex: RegEx = RegEx.create_from_string("ca-app-pub-\\d+")
	for found: RegExMatch in regex.search_all(text):
		assert_eq(found.get_string(), AdService.GOOGLE_TEST_PUBLISHER, "only Google's test publisher in the config")
	assert_eq(AdService.unit_ids(config, false), {}, "a release build finds no ids")
	assert_eq(str(ProjectSettings.get_setting("admob/general/android/app_id", "")), SAMPLE_APP_ID, "the app id is Google's sample app")
	assert_true(not AdService.is_real_unit_id(TEST_UNIT) and AdService.is_real_unit_id(FAKE_REAL_UNIT), "the real-id check")
	assert_true(not AdService.is_real_unit_id("ca-app-pub-123") and not AdService.is_test_unit_id(AdService.GOOGLE_TEST_PUBLISHER + "/"), "malformed ids are neither")
	return true


# --- Init, request configuration, preloading ------------------------------------------

func test_start_initialises_once_and_configures_before_the_first_request() -> bool:
	var made: Array = _make(false)
	var service: AdServiceAdMob = made[0]
	var core: FakeCore = made[1]
	var rewarded: FakeRewarded = made[2]
	assert_eq(core.initialize_calls, 0, "nothing before start")
	service.start()
	service.start()
	assert_eq(core.initialize_calls, 1, "the SDK is initialised once")
	assert_true(rewarded.loads.is_empty() and service.describe().contains("revive starting"), "no request before the SDK is ready")
	core.on_initialization_complete.emit({})
	assert_true(rewarded.loads.is_empty(), "callbacks are deferred to the main loop")
	await _flush()
	assert_eq(core.calls, ["initialize", "configure", "load", "load", "load"] as Array[String], "the request configuration comes before the first request")
	var expected: Dictionary = {"max_ad_content_rating": "G", "tag_for_child_directed_treatment": 0, "tag_for_under_age_of_consent": 0}
	assert_eq(core.configurations[0][0], expected, "rating G, both tags false (6.9)")
	assert_eq(core.configurations[0][1], [], "no test device ids")
	var uids: Array[int] = []
	for entry: Array in rewarded.loads:
		assert_eq(entry[0], TEST_UNIT, "each placement loads the test unit")
		assert_eq((entry[1] as Dictionary).get("google_request_agent"), "Godot-PoingStudios-5.1.0", "the plugin's own request dictionary")
		uids.append(int(entry[3]))
	assert_eq(uids, [101, 102, 103] as Array[int], "one new ad object per placement")
	for placement: String in AdService.PLACEMENTS:
		assert_true(service.is_loading(placement) and not service.is_ad_available(placement), "%s loading" % placement)
	# A second init callback changes nothing.
	core.on_initialization_complete.emit({})
	await _flush()
	assert_eq(rewarded.loads.size(), 3, "a repeated init loads nothing more")
	assert_eq(core.configurations.size(), 1, "and configures once")
	return true


# --- Load, show, reward, close --------------------------------------------------------

func test_load_show_reward_close_in_the_interface_order() -> bool:
	var made: Array = _make()
	var service: AdServiceAdMob = made[0]
	var rewarded: FakeRewarded = made[2]
	await _flush()
	var changes: Array[String] = []
	service.availability_changed.connect(func(p: String) -> void: changes.append(p))
	var uid: int = await _ready_ad(service, rewarded, AdService.PLACEMENT_REVIVE)
	assert_true(service.is_ad_available(AdService.PLACEMENT_REVIVE) and service.is_ad_available(), "revive is ready")
	assert_eq(changes.size(), 3, "every loaded ad is announced")
	assert_eq(service.describe(), "Google test ads: revive ready, extra_drops ready, chest ready", "the developer line")
	var events: Array[String] = _record(service)
	service.show_rewarded(AdService.PLACEMENT_REVIVE)
	assert_eq(rewarded.shows, [uid] as Array[int], "the loaded ad is shown")
	assert_true(service.is_showing() and not service.is_ad_available(AdService.PLACEMENT_CHEST), "nothing else is offered while an ad is on screen")
	rewarded.on_rewarded_ad_showed_full_screen_content.emit(uid)
	rewarded.on_rewarded_ad_impression.emit(uid)
	rewarded.on_rewarded_ad_user_earned_reward.emit(uid, {"amount": 1, "type": "reward"})
	rewarded.on_rewarded_ad_dismissed_full_screen_content.emit(uid)
	await _flush()
	assert_eq(events, ["opened:revive", "reward:revive", "closed:revive:true"] as Array[String], "opened, reward_earned before ad_closed(true)")
	assert_eq(rewarded.destroyed, [uid] as Array[int], "the ad object is destroyed after use")
	assert_true(not service.is_showing(), "nothing on screen")
	assert_eq(rewarded.loads.size(), 4, "the next revive ad loads at once")
	assert_true(service.is_loading(AdService.PLACEMENT_REVIVE) and service.uid_of(AdService.PLACEMENT_REVIVE) != uid, "with a new ad object")
	assert_true(service.is_ad_available(AdService.PLACEMENT_CHEST), "the others stay ready")
	return true


func test_closed_early_gives_no_reward() -> bool:
	var made: Array = _make()
	var service: AdServiceAdMob = made[0]
	var rewarded: FakeRewarded = made[2]
	await _flush()
	var uid: int = await _ready_ad(service, rewarded, AdService.PLACEMENT_CHEST)
	var events: Array[String] = _record(service)
	service.show_rewarded(AdService.PLACEMENT_CHEST)
	rewarded.on_rewarded_ad_showed_full_screen_content.emit(uid)
	rewarded.on_rewarded_ad_dismissed_full_screen_content.emit(uid)
	await _flush()
	assert_eq(events, ["opened:chest", "closed:chest:false"] as Array[String], "closed early: ad_closed(false), no reward")
	assert_eq(rewarded.destroyed, [uid] as Array[int], "destroyed")
	assert_true(service.is_loading(AdService.PLACEMENT_CHEST), "the next loads")
	return true


func test_a_failed_load_retries_after_15_30_60_then_60_seconds() -> bool:
	var made: Array = _make()
	var service: AdServiceAdMob = made[0]
	var rewarded: FakeRewarded = made[2]
	service.backoff_s = [15.0, 30.0, 60.0] as Array[float]
	await _flush()
	var loads_before: int = rewarded.loads.size()
	var waits: Array[float] = [15.0, 30.0, 60.0, 60.0]
	for wait: float in waits:
		var uid: int = service.uid_of(AdService.PLACEMENT_EXTRA_DROPS)
		rewarded.on_rewarded_ad_failed_to_load.emit(uid, FakeRewarded.error(3))
		await _flush()
		assert_eq(service.placement_state(AdService.PLACEMENT_EXTRA_DROPS), "failed", "failed after a load error")
		assert_eq(service.error_code(AdService.PLACEMENT_EXTRA_DROPS), 3, "with its code")
		assert_true(service.describe().contains("extra_drops failed (code 3)"), "the developer line shows the code")
		assert_true(not service.is_loading(AdService.PLACEMENT_EXTRA_DROPS) and not service.is_ad_available(AdService.PLACEMENT_EXTRA_DROPS), "neither loading nor ready")
		_now += wait - 0.1
		service.poll()
		assert_eq(rewarded.loads.size(), loads_before, "no retry before %.0f s" % wait)
		_now += 0.1
		service.poll()
		assert_eq(rewarded.loads.size(), loads_before + 1, "a retry at %.0f s" % wait)
		loads_before += 1
	assert_true(rewarded.destroyed.is_empty(), "a failed load leaves no ad object to destroy")
	# A success resets the steps: the next failure waits 15 s again.
	rewarded.on_rewarded_ad_loaded.emit(service.uid_of(AdService.PLACEMENT_EXTRA_DROPS))
	await _flush()
	assert_true(service.is_ad_available(AdService.PLACEMENT_EXTRA_DROPS), "loaded at last")
	var uid_ready: int = service.uid_of(AdService.PLACEMENT_EXTRA_DROPS)
	service.show_rewarded(AdService.PLACEMENT_EXTRA_DROPS)
	rewarded.on_rewarded_ad_dismissed_full_screen_content.emit(uid_ready)
	await _flush()
	rewarded.on_rewarded_ad_failed_to_load.emit(service.uid_of(AdService.PLACEMENT_EXTRA_DROPS), FakeRewarded.error(2))
	await _flush()
	var count: int = rewarded.loads.size()
	_now += 15.0
	service.poll()
	assert_eq(rewarded.loads.size(), count + 1, "after a success the backoff starts again at 15 s")
	return true


func test_a_failed_show_is_ad_failed_and_the_next_ad_loads() -> bool:
	var made: Array = _make()
	var service: AdServiceAdMob = made[0]
	var rewarded: FakeRewarded = made[2]
	await _flush()
	var uid: int = await _ready_ad(service, rewarded, AdService.PLACEMENT_REVIVE)
	var events: Array[String] = _record(service)
	service.show_rewarded(AdService.PLACEMENT_REVIVE)
	rewarded.on_rewarded_ad_failed_to_show_full_screen_content.emit(uid, FakeRewarded.error(1))
	await _flush()
	assert_eq(events, ["failed:revive:show_failed:1"] as Array[String], "a failed show gives ad_failed, no reward, no close")
	assert_eq(rewarded.destroyed, [uid] as Array[int], "the ad object is destroyed")
	assert_true(not service.is_showing() and service.is_loading(AdService.PLACEMENT_REVIVE), "the next one loads")
	# Showing with no ready ad, or while another is on screen, fails on the next frame.
	events.clear()
	service.show_rewarded(AdService.PLACEMENT_REVIVE)
	assert_true(events.is_empty(), "the failure is not emitted inside the call")
	await _flush()
	assert_eq(events, ["failed:revive:not_loaded"] as Array[String], "no ad loaded: ad_failed")
	var chest_uid: int = service.uid_of(AdService.PLACEMENT_CHEST)
	service.show_rewarded(AdService.PLACEMENT_CHEST)
	events.clear()
	service.show_rewarded(AdService.PLACEMENT_EXTRA_DROPS)
	await _flush()
	assert_eq(events, ["failed:extra_drops:busy"] as Array[String], "another ad on screen: busy")
	assert_eq(rewarded.shows.size(), 2, "only two real shows")
	rewarded.on_rewarded_ad_dismissed_full_screen_content.emit(chest_uid)
	await _flush()
	return true


func test_late_and_repeated_callbacks_never_pay_twice() -> bool:
	var made: Array = _make()
	var service: AdServiceAdMob = made[0]
	var rewarded: FakeRewarded = made[2]
	await _flush()
	var uid: int = await _ready_ad(service, rewarded, AdService.PLACEMENT_REVIVE)
	# A second "loaded" for a ready ad changes nothing.
	rewarded.on_rewarded_ad_loaded.emit(uid)
	await _flush()
	var events: Array[String] = _record(service)
	service.show_rewarded(AdService.PLACEMENT_REVIVE)
	rewarded.on_rewarded_ad_showed_full_screen_content.emit(uid)
	rewarded.on_rewarded_ad_showed_full_screen_content.emit(uid)
	rewarded.on_rewarded_ad_user_earned_reward.emit(uid, {})
	rewarded.on_rewarded_ad_user_earned_reward.emit(uid, {})
	rewarded.on_rewarded_ad_dismissed_full_screen_content.emit(uid)
	rewarded.on_rewarded_ad_dismissed_full_screen_content.emit(uid)
	# Late: after the close, for the old ad object.
	rewarded.on_rewarded_ad_user_earned_reward.emit(uid, {})
	rewarded.on_rewarded_ad_failed_to_show_full_screen_content.emit(uid, FakeRewarded.error(0))
	rewarded.on_rewarded_ad_loaded.emit(uid)
	# An ad object this service never made.
	rewarded.on_rewarded_ad_user_earned_reward.emit(9999, {})
	rewarded.on_rewarded_ad_dismissed_full_screen_content.emit(9999)
	await _flush()
	assert_eq(events, ["opened:revive", "reward:revive", "closed:revive:true"] as Array[String], "one open, one reward, one close")
	assert_eq(rewarded.destroyed, [uid] as Array[int], "destroyed once")
	assert_true(service.is_loading(AdService.PLACEMENT_REVIVE) and not service.is_ad_available(AdService.PLACEMENT_REVIVE), "the late 'loaded' of the old ad does not make the new one ready")
	# A late load failure for an old object does not touch the new load.
	rewarded.on_rewarded_ad_failed_to_load.emit(uid, FakeRewarded.error(3))
	await _flush()
	assert_true(service.is_loading(AdService.PLACEMENT_REVIVE), "still loading the new one")
	return true


func test_an_ad_older_than_an_hour_is_thrown_away_and_loaded_again() -> bool:
	var made: Array = _make()
	var service: AdServiceAdMob = made[0]
	var rewarded: FakeRewarded = made[2]
	await _flush()
	var uid: int = await _ready_ad(service, rewarded, AdService.PLACEMENT_CHEST)
	_now += AdServiceAdMob.AD_MAX_AGE_S - 1.0
	service.poll()
	assert_true(service.is_ad_available(AdService.PLACEMENT_CHEST), "ready just under an hour")
	_now += 1.0
	assert_true(not service.is_ad_available(AdService.PLACEMENT_CHEST), "never offered at an hour, even before the next poll")
	var loads: int = rewarded.loads.size()
	service.poll()
	assert_true(rewarded.destroyed.has(uid), "the expired ad is destroyed")
	assert_eq(rewarded.loads.size(), loads + 3, "and loaded again (the other two expired with it)")
	assert_true(service.is_loading(AdService.PLACEMENT_CHEST), "loading a fresh one")
	return true


# --- With AdOffers: caps, audio, an app pause ---------------------------------------------

func test_ad_offers_with_admob_pays_once_and_keeps_the_caps() -> bool:
	var economy: Economy = _economy()
	var made: Array = _make()
	var service: AdServiceAdMob = made[0]
	var rewarded: FakeRewarded = made[2]
	await _flush()
	var uid: int = await _ready_ad(service, rewarded, AdService.PLACEMENT_CHEST)
	var offers: AdOffers = _offers(service, economy)
	assert_true(offers.can_offer(AdService.PLACEMENT_CHEST), "the chest is offered with a loaded ad")
	var ended: Array = []
	offers.watch_ended.connect(func(p: String, r: bool) -> void: ended.append([p, r]))
	assert_true(offers.watch(AdService.PLACEMENT_CHEST), "a tap starts the ad")
	rewarded.on_rewarded_ad_showed_full_screen_content.emit(uid)
	rewarded.on_rewarded_ad_user_earned_reward.emit(uid, {})
	rewarded.on_rewarded_ad_user_earned_reward.emit(uid, {})
	rewarded.on_rewarded_ad_dismissed_full_screen_content.emit(uid)
	await _flush()
	assert_eq(ended, [["chest", true]], "one rewarded end")
	var saved: ProgressStore = _saved()
	assert_eq(saved.ads_granted_on(AdService.PLACEMENT_CHEST, DAY), 1, "counted once")
	assert_eq(saved.coins, 140, "40 coins once")
	# The chest's daily cap (1) is unchanged: with a fresh ad loaded it is still not offered.
	rewarded.on_rewarded_ad_loaded.emit(service.uid_of(AdService.PLACEMENT_CHEST))
	await _flush()
	assert_true(service.is_ad_available(AdService.PLACEMENT_CHEST), "a fresh chest ad is loaded")
	assert_true(not offers.can_offer(AdService.PLACEMENT_CHEST), "but the daily cap of 1 hides it")
	assert_eq(economy.balance.get_int("chest_per_day"), 1, "chest_per_day stays 1")
	assert_eq(economy.balance.get_int("ads_per_day_max"), 10, "ads_per_day_max stays 10")
	# Closed early through AdOffers uses nothing.
	var context: Dictionary = {AdOffers.CONTEXT_ELIGIBLE: true, AdOffers.CONTEXT_USED: 0}
	var revive_uid: int = service.uid_of(AdService.PLACEMENT_REVIVE)
	assert_true(offers.watch(AdService.PLACEMENT_REVIVE, context), "a revive starts")
	rewarded.on_rewarded_ad_showed_full_screen_content.emit(revive_uid)
	rewarded.on_rewarded_ad_dismissed_full_screen_content.emit(revive_uid)
	await _flush()
	assert_eq(ended[-1], ["revive", false], "closed early: no reward")
	assert_eq(_saved().ads_granted_on(AdService.PLACEMENT_REVIVE, DAY), 0, "nothing used")
	_remove_files()
	return true


## The ad covers the whole activity: Android pauses the app and resumes it.
## The sound is held off through it, nothing ends the watch, the reward that
## comes after the resume is paid, and the sound comes back.
func test_an_app_pause_during_the_ad_loses_no_reward_and_brings_the_music_back() -> bool:
	var audio: AudioDirector = tree().root.get_node_or_null("Audio") as AudioDirector
	assert_not_null(audio, "the Audio autoload")
	var settings: SettingsStore = SettingsStore.shared()
	var music_was: bool = settings.music
	settings.set_music(true)
	var music_bus: int = AudioServer.get_bus_index(AudioDirector.BUS_MUSIC)
	var economy: Economy = _economy()
	var made: Array = _make()
	var service: AdServiceAdMob = made[0]
	var rewarded: FakeRewarded = made[2]
	await _flush()
	var uid: int = await _ready_ad(service, rewarded, AdService.PLACEMENT_CHEST)
	var offers: AdOffers = _offers(service, economy)
	offers.balance = Balance.load_default()
	offers.balance.values["ad_show_timeout_s"] = 0.3
	var ended: Array = []
	offers.watch_ended.connect(func(p: String, r: bool) -> void: ended.append([p, r]))
	assert_true(offers.watch(AdService.PLACEMENT_CHEST), "the ad starts")
	rewarded.on_rewarded_ad_showed_full_screen_content.emit(uid)
	await _flush()
	tree().root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	tree().root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	if audio != null:
		assert_true(audio.ad_muted() and AudioServer.is_bus_mute(music_bus), "the music is held off during the ad")
	# Longer than the show timeout: an opened ad is never timed out.
	var frames: int = await _wait_until(func() -> bool: return not ended.is_empty(), 60)
	assert_true(ended.is_empty() and offers.is_watching(), "the watch is still running after %d frames" % frames)
	tree().root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	tree().root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	rewarded.on_rewarded_ad_user_earned_reward.emit(uid, {})
	rewarded.on_rewarded_ad_dismissed_full_screen_content.emit(uid)
	await _flush()
	assert_eq(ended, [["chest", true]], "the reward after the resume is paid")
	assert_eq(_saved().coins, 140, "40 coins")
	if audio != null:
		assert_true(not audio.ad_muted() and not AudioServer.is_bus_mute(music_bus), "the music comes back")
	settings.set_music(music_was)
	_remove_files()
	return true


# --- The debug log ------------------------------------------------------------------------

func test_debug_builds_log_each_step_with_one_prefix() -> bool:
	var made: Array = _make(false)
	var service: AdServiceAdMob = made[0]
	var core: FakeCore = made[1]
	var rewarded: FakeRewarded = made[2]
	service.log_enabled = true
	service.start()
	core.on_initialization_complete.emit({})
	await _flush()
	rewarded.on_rewarded_ad_failed_to_load.emit(service.uid_of(AdService.PLACEMENT_EXTRA_DROPS), FakeRewarded.error(3))
	var uid: int = await _ready_ad(service, rewarded, AdService.PLACEMENT_REVIVE)
	service.show_rewarded(AdService.PLACEMENT_REVIVE)
	rewarded.on_rewarded_ad_user_earned_reward.emit(uid, {})
	rewarded.on_rewarded_ad_dismissed_full_screen_content.emit(uid)
	await _flush()
	var text: String = "\n".join(service.log_lines)
	for line: String in service.log_lines:
		assert_true(line.begins_with("[ads] "), "every line has the prefix: %s" % line)
	for step: String in ["[ads] init", "[ads] load revive", "[ads] load failed extra_drops (uid 102) code 3", "[ads] loaded revive", "[ads] show revive", "[ads] reward revive", "[ads] close revive"]:
		assert_true(text.contains(step), "the log has \"%s\"" % step)
	var quiet: AdServiceAdMob = _make()[0]
	await _flush()
	assert_true(quiet.log_lines.is_empty(), "no log when logging is off (a release build)")
	return true


# --- Settings: the developer line and the switch ------------------------------------------

func test_settings_shows_the_service_line_and_switches_google_test_ads_and_simulated() -> bool:
	var previous: AdService = AdService._shared
	var made: Array = _make()
	var service: AdServiceAdMob = made[0]
	var rewarded: FakeRewarded = made[2]
	await _flush()
	AdService.set_shared(service)
	var settings: SettingsScreen = (load(SETTINGS_SCENE) as PackedScene).instantiate() as SettingsScreen
	settings.admob_switch = true
	tree().root.add_child(settings)
	await _flush()
	settings.open()
	assert_true(settings.ad_status_label().visible and settings.ad_source_control().visible, "debug with the plugin: the line and the switch")
	assert_eq(settings.ad_source_control().selected_id, "admob", "Google test ads is the default")
	assert_eq(settings.ad_status_label().text, "Ad service: Google test ads: revive loading, extra_drops loading, chest loading", "each placement's state")
	assert_true(not settings.dev_ads_visible(), "no simulated ad mode while Google test ads are in use")
	rewarded.on_rewarded_ad_loaded.emit(service.uid_of(AdService.PLACEMENT_REVIVE))
	rewarded.on_rewarded_ad_failed_to_load.emit(service.uid_of(AdService.PLACEMENT_CHEST), FakeRewarded.error(3))
	await _flush()
	assert_eq(settings.ad_status_label().text, "Ad service: Google test ads: revive ready, extra_drops loading, chest failed (code 3)", "kept current: ready, failed with its code")
	settings.ad_source_control().selection_changed.emit("simulated")
	var stub: AdServiceDebugStub = AdService.shared() as AdServiceDebugStub
	assert_not_null(stub, "Simulated: the debug stub is in use")
	assert_true(settings.dev_ads_visible(), "with its ad mode")
	assert_eq(settings.ad_status_label().text, "Ad service: Simulated: Unavailable", "the line follows")
	settings.ad_source_control().selection_changed.emit("admob")
	assert_true(AdService.shared() == service, "back to the same AdMob service (the SDK is not started again)")
	assert_eq((made[1] as FakeCore).initialize_calls, 1, "initialised once")
	settings.ad_source_control().selection_changed.emit("simulated")
	assert_true(AdService.shared() == stub, "and the same stub")
	settings.queue_free()
	await _flush()
	# Desktop debug (no plugin): the line, no switch.
	AdService.set_shared(AdServiceDebugStub.new())
	settings = (load(SETTINGS_SCENE) as PackedScene).instantiate() as SettingsScreen
	settings.admob_switch = false
	tree().root.add_child(settings)
	await _flush()
	settings.open()
	assert_true(settings.ad_status_label().visible and not settings.ad_source_control().visible, "desktop debug: the line only")
	assert_eq(settings.ad_status_label().text, "Ad service: Simulated: Unavailable", "the stub's line")
	settings.queue_free()
	await _flush()
	# Release: none of it.
	settings = (load(SETTINGS_SCENE) as PackedScene).instantiate() as SettingsScreen
	settings.debug_build = false
	settings.admob_switch = true
	tree().root.add_child(settings)
	await _flush()
	settings.open()
	assert_true(not settings.ad_status_label().is_inside_tree() and not settings.ad_source_control().is_visible_in_tree(), "release: no line, no switch")
	settings.queue_free()
	await _flush()
	AdService.set_shared(previous)
	return true


# --- The plugin as committed ---------------------------------------------------------------

func test_the_plugin_downloads_nothing_has_no_mock_and_is_android_only() -> bool:
	for gone: String in ["res://addons/admob/internal/services/network/binary_installer.gd", "res://addons/admob/internal/services/network/download_service.gd", "res://addons/admob/internal/mock/mock_admob_factory.gd", "res://addons/admob/internal/editor/editor_menu.gd", "res://addons/admob/internal/exporters/ios/export_plugin.gd", "res://addons/admob/csharp", "res://addons/admob/gdscript/sample", "res://addons/admob/assets/music.ogg"]:
		assert_true(not FileAccess.file_exists(gone) and not DirAccess.dir_exists_absolute(gone), "removed: %s" % gone)
	for kept: String in ["res://addons/admob/LICENSE", "res://addons/admob/LOCAL_CHANGES.md", "res://addons/admob/plugin.cfg", "res://addons/admob/android/bin/package.gd", "res://addons/admob/android/bin/ads/poing_godot_admob_ads.gd", "res://addons/admob/android/bin/ads/libs/poing-godot-admob-ads-debug.aar", "res://addons/admob/android/bin/ads/libs/poing-godot-admob-ads-release.aar", "res://addons/admob/android/bin/ads/libs/poing-godot-admob-core-debug.aar", "res://addons/admob/android/bin/ads/libs/poing-godot-admob-core-release.aar"]:
		assert_true(FileAccess.file_exists(kept), "kept: %s" % kept)
	# No code path that fetches or runs anything.
	for path: String in _scripts("res://addons/admob"):
		var text: String = _code(path)
		for word: String in ["HTTPRequest", "HTTPClient", "OS.execute", "OS.create_process", "powershell", "install_missing_binaries", "BinaryInstaller", "DownloadService", "mock_admob_factory"]:
			assert_true(not text.contains(word), "%s has no %s" % [path.get_file(), word])
	var notes: String = FileAccess.get_file_as_string("res://addons/admob/LOCAL_CHANGES.md")
	for sha: String in ["8c53ff52719edf6a81cc7d32a9cdaad2d9e11693c85faca25008a1c19355726f", "f7fdf644d50c0e231d8f02ae044057e489d0bcafcf50e908a4858477e7ee05ee"]:
		assert_true(notes.contains(sha), "LOCAL_CHANGES.md records %s" % sha)
	assert_true(notes.contains("v5.1.0"), "and the version")
	var cfg: ConfigFile = ConfigFile.new()
	assert_eq(cfg.load("res://addons/admob/plugin.cfg"), OK, "plugin.cfg parses")
	assert_eq(str(cfg.get_value("plugin", "version", "")), "5.1.0", "plugin 5.1.0")
	assert_eq(ProjectSettings.get_setting("admob/general/ios/enabled", true), false, "iOS off")
	assert_eq(ProjectSettings.get_setting("admob/general/android/enabled", false), true, "Android on")
	for setting: Dictionary in ProjectSettings.get_property_list():
		var setting_name: String = setting["name"]
		if setting_name.begins_with("admob/mediation/"):
			assert_eq(ProjectSettings.get_setting(setting_name), false, "%s off" % setting_name)
	var enabled: PackedStringArray = ProjectSettings.get_setting("editor_plugins/enabled", PackedStringArray())
	assert_true(enabled.has("res://addons/admob/plugin.cfg"), "the plugin is switched on")
	# The game calls the plugin only through AdServiceAdMob (product rule 2).
	for path: String in _scripts("res://scripts"):
		if path == "res://scripts/common/ad_service_admob.gd":
			continue
		var text: String = _code(path)
		for word: String in ["PoingGodotAdMob\"", "MobileAds.", "RewardedAdLoader", "RewardedAd.new"]:
			if path == "res://scripts/common/ad_service.gd" and word == "PoingGodotAdMob\"":
				continue
			assert_true(not text.contains(word), "%s does not call the plugin (%s)" % [path.get_file(), word])
	# The debug preset builds with Gradle (the plugin needs it), APK, ARM64.
	var presets: ConfigFile = ConfigFile.new()
	assert_eq(presets.load("res://export_presets.cfg"), OK, "export_presets.cfg parses")
	assert_eq(presets.get_value("preset.0", "name"), "Android", "preset 0 is the debug preset")
	assert_eq(presets.get_value("preset.0.options", "gradle_build/use_gradle_build"), true, "debug: Gradle build")
	assert_eq(presets.get_value("preset.0.options", "gradle_build/export_format"), 0, "debug: APK")
	assert_eq(presets.get_value("preset.0.options", "architectures/arm64-v8a"), true, "debug: ARM64")
	assert_eq(presets.get_value("preset.0.options", "architectures/armeabi-v7a"), false, "debug: no 32-bit ARM")
	return true


## The code lines of a script (comment lines left out).
static func _code(path: String) -> String:
	var lines: PackedStringArray = PackedStringArray()
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		if not line.strip_edges().begins_with("#"):
			lines.append(line)
	return "\n".join(lines)


static func _scripts(dir_path: String) -> Array[String]:
	var found: Array[String] = []
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return found
	for file_name: String in dir.get_files():
		if file_name.ends_with(".gd"):
			found.append(dir_path.path_join(file_name))
	for sub: String in dir.get_directories():
		found.append_array(_scripts(dir_path.path_join(sub)))
	return found
