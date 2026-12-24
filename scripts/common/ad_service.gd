class_name AdService
extends RefCounted
## The rewarded-ad interface (m4-design.md 6.8; AGENTS.md product rule 2). Every
## ad call of the game goes through this class: gameplay and UI code never call
## an ad SDK. Screens do not call it either: they ask `AdOffers` ("may I draw
## this button?", "start it"), and `AdOffers` is the one caller of
## `show_rewarded()`.
##
## This base class is also **AdServiceNone**: the service of every build that has
## no ad, so it is never available and shows nothing. Three implementations,
## chosen by `create()`:
## - `AdServiceAdMob` (`ad_service_admob.gd`, SOU-265): Android with the AdMob
##   plugin's singletons. A **debug** build uses Google's public test unit ids of
##   `data/ad_config.json`; a **release** build only the real ids, and only when
##   all three are configured (none today, so a release build has no ad).
##   On Android debug builds the developer section of Settings switches between
##   it ("Google test ads", the default) and the simulated stub.
## - `AdServiceDebugStub` (`ad_service_stub.gd`): debug builds without the
##   plugin (desktop). Its mode is set from the developer section of Settings;
##   it starts *Unavailable*. The plugin's own editor mock is never used.
## - `AdService` itself (= AdServiceNone): every other build.
## A release build never creates the debug stub and never gets a test unit id
## (AC-26).

## A placement's "is an ad loaded" may have changed (a load, an expiry).
signal availability_changed(placement: String)
## The ad of `placement` opened on screen (the 8 s show timeout stops here).
signal ad_opened(placement: String)
## The player earned the reward of `placement` (before `ad_closed`).
signal reward_earned(placement: String)
## The ad of `placement` closed; `rewarded` when `reward_earned` came first.
signal ad_closed(placement: String, rewarded: bool)
## The ad of `placement` could not be shown (no fill, an error, a timeout).
signal ad_failed(placement: String, reason: String)

const PLACEMENT_REVIVE: String = ProgressStore.AD_REVIVE
const PLACEMENT_EXTRA_DROPS: String = ProgressStore.AD_EXTRA_DROPS
const PLACEMENT_CHEST: String = ProgressStore.AD_CHEST
const PLACEMENTS: Array[String] = ProgressStore.AD_PLACEMENTS

const KIND_NONE: String = "none"
const KIND_DEBUG_STUB: String = "debug_stub"
const KIND_ADMOB: String = "admob"
## The Android singletons of the Poing Studios AdMob plugin v5.1.0 (the names its
## `MobileAds.gd` and `RewardedAd.gd` look up). Both must be there.
const ADMOB_SINGLETON: String = "PoingGodotAdMob"
const ADMOB_REWARDED_SINGLETON: String = "PoingGodotAdMobRewardedAd"
const STUB_SCRIPT: String = "res://scripts/common/ad_service_stub.gd"
const ADMOB_SCRIPT: String = "res://scripts/common/ad_service_admob.gd"

const FAIL_UNAVAILABLE: String = "unavailable"
## The ad configuration of 6.9 (unit ids, rating, tags, the privacy policy URL).
## No URL: no policy button.
const CONFIG_PATH: String = "res://data/ad_config.json"
const KEY_PRIVACY_URL: String = "privacy_policy_url"
const KEY_PLACEMENTS: String = "placements"
const KEY_TEST_UNIT_ID: String = "test_unit_id"
const KEY_UNIT_ID: String = "unit_id"
## Google's publisher id of its public test ads and sample app. A unit id of
## this publisher is a test id; a release build never uses one.
const GOOGLE_TEST_PUBLISHER: String = "ca-app-pub-3940256099942544"

static var _shared: AdService = null
## The developer switch (Settings, Android debug builds): the service that is
## not in use, kept so switching back does not start the SDK again.
static var _parked: AdService = null


## The contents of `path` (CONFIG_PATH), {} when it is missing or not JSON.
static func load_config(path: String = CONFIG_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


## The privacy policy page (6.11), "" while the configuration has none: then
## Settings draws no "Privacy policy" button (AC-44).
static func privacy_policy_url(path: String = CONFIG_PATH) -> String:
	var url: Variant = load_config(path).get(KEY_PRIVACY_URL, "")
	return str(url).strip_edges() if url is String else ""


## The one service of the process, made by `create()` and started on first use.
## The Settings screen is built at boot (`ui.tscn`) and asks for it in its
## `_ready`, so the AdMob service loads its first ads at launch (6.8).
static func shared() -> AdService:
	if _shared == null:
		_shared = create()
		_shared.start()
	return _shared


## Tests and the developer tools replace the shared service (null: made again
## on the next `shared()`). Forgets the service the developer switch parked.
static func set_shared(service: AdService) -> void:
	_shared = service
	_parked = null


## True on Android when both singletons of the AdMob plugin are there. Off
## Android it is always false, whatever registered a singleton.
static func plugin_present() -> bool:
	return OS.get_name() == "Android" and Engine.has_singleton(ADMOB_SINGLETON) \
			and Engine.has_singleton(ADMOB_REWARDED_SINGLETON)


## The factory of 6.8 (AC-26, AC-58). `debug_build`, `plugin` and `config`
## stand for the build; tests pass every case. `simulated`: the developer
## switch of an Android debug build chose the stub.
## - The plugin and the unit ids of the build (`unit_ids`): `AdServiceAdMob`.
## - Otherwise a debug build: the debug stub. Otherwise: AdServiceNone.
static func create(debug_build: bool = OS.is_debug_build(), plugin: bool = plugin_present(), config: Dictionary = load_config(), simulated: bool = false) -> AdService:
	if plugin and not (debug_build and simulated):
		var ids: Dictionary = unit_ids(config, debug_build)
		if not ids.is_empty():
			var admob: Script = load(ADMOB_SCRIPT) as Script
			if admob != null:
				return admob.call("from_plugin", ids, config, debug_build) as AdService
	if debug_build:
		var stub: Script = load(STUB_SCRIPT) as Script
		if stub != null:
			return stub.new() as AdService
	return AdService.new()


## The unit id of each placement for a build: a debug build takes the
## `test_unit_id`s, which must all be Google's test ids; a release build the
## `unit_id`s, which must all be real ids (never Google's test publisher).
## {} when any placement has none, so the factory gives no AdMob service.
static func unit_ids(config: Dictionary, debug_build: bool) -> Dictionary:
	var placements: Variant = config.get(KEY_PLACEMENTS, {})
	if not placements is Dictionary:
		return {}
	var ids: Dictionary = {}
	for placement: String in PLACEMENTS:
		var entry: Variant = (placements as Dictionary).get(placement, {})
		if not entry is Dictionary:
			return {}
		var raw: Variant = (entry as Dictionary).get(KEY_TEST_UNIT_ID if debug_build else KEY_UNIT_ID, "")
		var id: String = str(raw).strip_edges() if raw is String else ""
		if not (is_test_unit_id(id) if debug_build else is_real_unit_id(id)):
			return {}
		ids[placement] = id
	return ids


## Google's public test unit ids ("ca-app-pub-3940256099942544/...").
static func is_test_unit_id(id: String) -> bool:
	return id.begins_with(GOOGLE_TEST_PUBLISHER + "/") and id.length() > GOOGLE_TEST_PUBLISHER.length() + 1


## A real ad unit id: "ca-app-pub-<publisher>/<unit>" of another publisher.
static func is_real_unit_id(id: String) -> bool:
	if not id.begins_with("ca-app-pub-") or id.begins_with(GOOGLE_TEST_PUBLISHER):
		return false
	var parts: PackedStringArray = id.split("/")
	return parts.size() == 2 and parts[0].length() > "ca-app-pub-".length() and not parts[1].is_empty()


## The developer switch is offered: an Android debug build with the plugin.
static func switch_available(debug_build: bool = OS.is_debug_build(), plugin: bool = plugin_present()) -> bool:
	return debug_build and plugin


## The developer switch (Settings): `simulated` true puts the debug stub in
## use, false the AdMob service ("Google test ads"). The other one is parked
## and comes back unchanged on the next switch, so the SDK starts once.
static func use_simulated(simulated: bool, debug_build: bool = OS.is_debug_build(), plugin: bool = plugin_present(), config: Dictionary = load_config()) -> void:
	var want: String = KIND_DEBUG_STUB if simulated else KIND_ADMOB
	var current: AdService = shared()
	if current.kind() == want:
		return
	var next: AdService = _parked
	if next == null or next.kind() != want:
		next = create(debug_build, plugin, config, simulated)
	if next.kind() != want:
		return
	_parked = current
	_shared = next
	next.start()


## Which implementation this is (`KIND_NONE`, `KIND_DEBUG_STUB`, `KIND_ADMOB`).
func kind() -> String:
	return KIND_NONE


## One line for the developer section of Settings: the service in use and,
## for the AdMob service, each placement's state.
func describe() -> String:
	return "None (no ads in this build)"


## Starts the service after consent (6.9): the adapter loads its first ads.
func start() -> void:
	pass


## True when a rewarded ad of `placement` is loaded; "" asks for any placement
## (the M1 alias). The none service never has one.
func is_ad_available(_placement: String = "") -> bool:
	return false


## True while an ad of `placement` is being loaded, so it may still arrive
## within the late-show window of 6.3 ("" = any). The none service and the
## debug stub never load.
func is_loading(_placement: String = "") -> bool:
	return false


## Shows the rewarded ad of `placement`. Only `AdOffers.watch` calls this, and
## only from a Watch button's tap (AC-27). The none service fails at once.
func show_rewarded(placement: String) -> void:
	ad_failed.emit(placement, FAIL_UNAVAILABLE)


## True while an ad is on screen.
func is_showing() -> bool:
	return false


## True when the consent SDK asks for a "Privacy options" entry in Settings (6.9).
func privacy_options_required() -> bool:
	return false


## Opens the consent form again (the Settings button).
func show_privacy_options() -> void:
	pass
