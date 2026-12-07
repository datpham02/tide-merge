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
## - `AdServiceAdMob` (release on Android with the plugin): added by M4-B2 after
##   Board approval. Until then a build with the plugin gets the other two.
## - `AdServiceDebugStub` (`ad_service_stub.gd`): debug builds only. Its mode is
##   set from the developer section of Settings; it starts *Unavailable*.
## - `AdService` itself (= AdServiceNone): every other build.
## A release build never creates the debug stub (AC-26).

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
## The Android plugin singleton M4-B2 will look for.
const ADMOB_SINGLETON: String = "AdMob"
const STUB_SCRIPT: String = "res://scripts/common/ad_service_stub.gd"

const FAIL_UNAVAILABLE: String = "unavailable"
## The ad configuration of 6.9 (unit ids, rating, tags, the privacy policy URL),
## added with the Board's ids by M4-B2. Missing: no URL, so no policy button.
const CONFIG_PATH: String = "res://data/ad_config.json"
const KEY_PRIVACY_URL: String = "privacy_policy_url"

static var _shared: AdService = null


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


## The one service of the process, made by `create()` on first use.
static func shared() -> AdService:
	if _shared == null:
		_shared = create()
	return _shared


## Tests and the developer tools replace the shared service (null: made again
## on the next `shared()`).
static func set_shared(service: AdService) -> void:
	_shared = service


## The factory of 6.8 (AC-26, AC-58). `debug_build` and `plugin_present` stand
## for the build; tests pass all four cases. No adapter for the plugin exists
## before M4-B2, so the plugin changes nothing yet.
static func create(debug_build: bool = OS.is_debug_build(), _plugin_present: bool = Engine.has_singleton(ADMOB_SINGLETON)) -> AdService:
	if debug_build:
		var stub: Script = load(STUB_SCRIPT) as Script
		if stub != null:
			return stub.new() as AdService
	return AdService.new()


## Which implementation this is (`KIND_NONE`, `KIND_DEBUG_STUB`).
func kind() -> String:
	return KIND_NONE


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
