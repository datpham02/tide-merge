extends TestCase
## M4 rewarded ads, the core (m4-design.md 6.1, 6.2, 6.8, 6.10, 8.1; SOU-180):
## the `AdService` interface and its factory, the debug stub's four modes and
## its test ad, `AdOffers` (caps per game, per day, global, the day roll, the
## grant written in one save, close early / error / timeout use nothing), the
## audio hold during an ad, "nothing auto-plays" (AC-27) and the two M4 cues.
## Every save is a per-process test file.

const DAY: String = "2026-12-07"
const MAX_FRAMES: int = 600
const SFX_DIR: String = "res://assets/audio/sfx/"
## The Board's files as committed (SOU-180 hand-off records the same values).
const M4_FILE_SHA256: Dictionary = {
	"revive.ogg": "b263e339562d67f0a20515ed68701a8740190836e28b5c4d1e361838282ae0d9",
	"decor_place.ogg": "33072b72161c992f3eb1c3ded428e8828c1deabbcd5db53bfabbac1c27fa0caa",
}

var _progress_path: String = TestCase.unique_user_path("test_ads_progress.cfg")


## An ad service whose ad never opens (the 8 s show timeout of 6.8).
class SilentService:
	extends AdService
	var shows: int = 0

	func is_ad_available(_placement: String = "") -> bool:
		return true

	func show_rewarded(_placement: String) -> void:
		shows += 1


# --- Helpers -----------------------------------------------------------------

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


func _stub(mode: AdServiceDebugStub.Mode = AdServiceDebugStub.Mode.AVAILABLE) -> AdServiceDebugStub:
	var stub: AdServiceDebugStub = AdServiceDebugStub.new()
	stub.countdown_s = 0.2
	stub.closed_early_after_s = 0.05
	stub.set_mode(mode)
	return stub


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


static func _eligible(used: int = 0) -> Dictionary:
	return {AdOffers.CONTEXT_ELIGIBLE: true, AdOffers.CONTEXT_USED: used}


## Watches `placement` and waits for its end; returns [ended, rewarded].
func _watch_to_end(offers: AdOffers, placement: String, context: Dictionary = {}) -> Array:
	var result: Array = [false, false]
	var on_end: Callable = func(_p: String, rewarded: bool) -> void:
		result[0] = true
		result[1] = rewarded
	offers.watch_ended.connect(on_end)
	if offers.watch(placement, context):
		await _wait_until(func() -> bool: return bool(result[0]))
	offers.watch_ended.disconnect(on_end)
	return result


# --- AC-24, AC-26, AC-58: the interface and the factory -------------------------

func test_the_factory_gives_the_debug_stub_only_in_a_debug_build() -> bool:
	var release_plain: AdService = AdService.create(false, false)
	var release_plugin: AdService = AdService.create(false, true)
	var debug_plain: AdService = AdService.create(true, false)
	var debug_plugin: AdService = AdService.create(true, true)
	assert_eq(release_plain.kind(), AdService.KIND_NONE, "release without the plugin: AdServiceNone")
	assert_eq(release_plugin.kind(), AdService.KIND_NONE, "release with the plugin but no real unit ids (SOU-265): none, never the stub")
	assert_true(not (release_plain is AdServiceDebugStub) and not (release_plugin is AdServiceDebugStub), "a release build never has the debug stub")
	assert_eq(debug_plain.kind(), AdService.KIND_DEBUG_STUB, "debug without the plugin: the debug stub")
	# SOU-265: debug with the plugin is AdMob with Google's test ids (test_ads_admob.gd has every case).
	assert_eq(debug_plugin.kind(), AdService.KIND_ADMOB, "debug with the plugin: Google test ads")
	for service: AdService in [release_plain, release_plugin]:
		assert_true(not service.is_ad_available() and not service.is_ad_available(AdService.PLACEMENT_REVIVE), "the none service never has an ad")
		assert_true(not service.privacy_options_required(), "no privacy options without a consent SDK")
	# The stub starts Unavailable: a plain debug run draws no button (6.8).
	assert_true(not debug_plain.is_ad_available(), "the stub starts Unavailable")
	# The M1 alias: no argument still works.
	assert_true(not AdService.new().is_ad_available(), "is_ad_available() with no argument")
	for method: String in ["start", "is_ad_available", "show_rewarded", "privacy_options_required", "show_privacy_options"]:
		assert_true(AdService.new().has_method(method), "AdService has %s (6.8)" % method)
	for sig: String in ["availability_changed", "reward_earned", "ad_closed", "ad_failed"]:
		assert_true(AdService.new().has_signal(sig), "AdService has the signal %s (6.8)" % sig)
	assert_eq(AdService.PLACEMENTS, ["revive", "extra_drops", "chest"] as Array[String], "the three placements")
	return true


func test_the_none_service_fails_a_show_at_once_and_never_shows_anything() -> bool:
	var service: AdService = AdService.new()
	var failed: Array[String] = []
	service.ad_failed.connect(func(placement: String, _reason: String) -> void: failed.append(placement))
	service.show_rewarded(AdService.PLACEMENT_CHEST)
	assert_eq(failed, ["chest"] as Array[String], "show_rewarded fails")
	assert_true(not service.is_showing(), "nothing is on screen")
	assert_true(tree().root.find_children("*", "TestAdPanel", true, false).is_empty(), "no test ad panel")
	return true


# --- The debug stub's modes (6.8) ----------------------------------------------

func test_the_stub_test_ad_counts_down_then_grants_and_close_before_the_end_grants_nothing() -> bool:
	var stub: AdServiceDebugStub = _stub()
	var events: Array[String] = []
	stub.ad_opened.connect(func(p: String) -> void: events.append("opened:" + p))
	stub.reward_earned.connect(func(p: String) -> void: events.append("reward:" + p))
	stub.ad_closed.connect(func(p: String, r: bool) -> void: events.append("closed:%s:%s" % [p, r]))
	stub.ad_failed.connect(func(p: String, why: String) -> void: events.append("failed:%s:%s" % [p, why]))
	stub.countdown_s = AdServiceDebugStub.COUNTDOWN_S
	stub.show_rewarded(AdService.PLACEMENT_REVIVE)
	var panel: TestAdPanel = stub.panel()
	assert_not_null(panel, "the full-screen test ad opens")
	if panel != null:
		await tree().process_frame
		assert_eq(panel.countdown_text(), "3", "a 3 s countdown")
		assert_true(panel.layer >= 100, "it covers every screen")
		assert_true(panel.close_button() != null and panel.close_button().visible, "with a Close button")
		assert_true(stub.is_showing() and not stub.is_ad_available(), "busy while it shows")
		panel.close_button().pressed.emit()
	await tree().process_frame
	assert_eq(events, ["opened:revive", "closed:revive:false"] as Array[String], "Close before the end: no reward")
	assert_true(stub.panel() == null and not stub.is_showing(), "the panel is gone")
	# Waiting to the end grants the reward, then closes.
	events.clear()
	stub.countdown_s = 0.2
	stub.show_rewarded(AdService.PLACEMENT_CHEST)
	await _wait_until(func() -> bool: return not stub.is_showing())
	assert_eq(events, ["opened:chest", "reward:chest", "closed:chest:true"] as Array[String], "the end of the countdown grants, then closes")
	# Closed early: the panel closes by itself before the end.
	events.clear()
	stub.set_mode(AdServiceDebugStub.Mode.CLOSED_EARLY)
	stub.countdown_s = 5.0
	assert_true(stub.is_ad_available(), "Closed early still has an ad loaded")
	stub.show_rewarded(AdService.PLACEMENT_EXTRA_DROPS)
	await _wait_until(func() -> bool: return not stub.is_showing())
	assert_eq(events, ["opened:extra_drops", "closed:extra_drops:false"] as Array[String], "Closed early: no reward")
	# Error: showing fails at once.
	events.clear()
	stub.set_mode(AdServiceDebugStub.Mode.ERROR)
	assert_true(stub.is_ad_available(), "Error: an ad looks loaded")
	stub.show_rewarded(AdService.PLACEMENT_REVIVE)
	await tree().process_frame
	assert_eq(events, ["failed:revive:error"] as Array[String], "Error: the show fails")
	assert_true(tree().root.find_children("*", "TestAdPanel", true, false).is_empty(), "no panel on an error")
	# Unavailable: no ad.
	stub.set_mode(AdServiceDebugStub.Mode.UNAVAILABLE)
	assert_true(not stub.is_ad_available(AdService.PLACEMENT_CHEST), "Unavailable: no ad")
	return true


func test_the_stub_mode_change_announces_every_placement() -> bool:
	var stub: AdServiceDebugStub = _stub(AdServiceDebugStub.Mode.UNAVAILABLE)
	var seen: Array[String] = []
	stub.availability_changed.connect(func(p: String) -> void: seen.append(p))
	stub.set_mode_id("available")
	assert_eq(stub.mode_id(), "available", "set by id")
	assert_eq(seen, AdService.PLACEMENTS, "each placement may have changed")
	stub.set_mode_id("nonsense")
	assert_eq(stub.mode_id(), "available", "an unknown id changes nothing")
	return true


# --- AC-24, AC-25, AC-30: can_offer and the caps --------------------------------

func test_can_offer_needs_a_loaded_ad_the_caps_and_the_context() -> bool:
	var economy: Economy = _economy()
	var stub: AdServiceDebugStub = _stub(AdServiceDebugStub.Mode.UNAVAILABLE)
	var offers: AdOffers = _offers(stub, economy)
	assert_true(not offers.can_offer(AdService.PLACEMENT_CHEST), "no ad loaded: no button")
	stub.set_mode(AdServiceDebugStub.Mode.AVAILABLE)
	assert_true(offers.can_offer(AdService.PLACEMENT_CHEST), "the chest needs no context")
	assert_true(not offers.can_offer(AdService.PLACEMENT_REVIVE), "Revive needs its context")
	assert_true(not offers.can_offer(AdService.PLACEMENT_REVIVE, {AdOffers.CONTEXT_ELIGIBLE: false}), "not the loss rule / pile: no Revive")
	assert_true(offers.can_offer(AdService.PLACEMENT_REVIVE, _eligible(0)), "the loss, unused: Revive")
	assert_true(not offers.can_offer(AdService.PLACEMENT_REVIVE, _eligible(1)), "1 per game (revive_per_game)")
	assert_true(not offers.can_offer(AdService.PLACEMENT_EXTRA_DROPS, _eligible(1)), "1 per attempt (extra_drops_per_attempt)")
	assert_true(not offers.can_offer("double_coins"), "a cut placement is never offered (6.2)")
	var store: ProgressStore = economy.store
	# Per day: 5 revives, shared by endless and levels.
	for _i: int in economy.balance.get_int("revive_per_day"):
		store.record_ad_reward(AdService.PLACEMENT_REVIVE, DAY)
	assert_true(not offers.can_offer(AdService.PLACEMENT_REVIVE, _eligible(0)), "the 5th revive of the day hides the button")
	assert_true(offers.can_offer(AdService.PLACEMENT_EXTRA_DROPS, _eligible(0)), "+5 drops has its own day cap")
	# The chest: once a day.
	store.record_ad_reward(AdService.PLACEMENT_CHEST, DAY)
	assert_true(not offers.can_offer(AdService.PLACEMENT_CHEST), "the chest once a day")
	# The global cap of 10.
	for _i: int in 4:
		store.record_ad_reward(AdService.PLACEMENT_EXTRA_DROPS, DAY)
	assert_eq(store.ads_total_on(DAY), 10, "10 rewards today")
	assert_true(not offers.can_offer(AdService.PLACEMENT_EXTRA_DROPS, _eligible(0)), "after the 10th reward every button is hidden")
	# The next local day resets the counters; so does a day in the past (clock set back).
	offers.today_override = "2026-12-08"
	assert_true(offers.can_offer(AdService.PLACEMENT_REVIVE, _eligible(0)) and offers.can_offer(AdService.PLACEMENT_CHEST), "a new day: the caps are free")
	offers.today_override = "2026-12-01"
	assert_true(offers.can_offer(AdService.PLACEMENT_CHEST), "a saved day in the future resets too")
	_remove_files()
	return true


# --- AC-29: the grant, in one save, and nothing for an early close, an error, a timeout ---

func test_a_granted_reward_writes_the_counters_once_and_an_early_close_or_error_uses_nothing() -> bool:
	var economy: Economy = _economy()
	var stub: AdServiceDebugStub = _stub()
	var offers: AdOffers = _offers(stub, economy)
	var granted: Array[String] = []
	offers.reward_granted.connect(func(p: String) -> void: granted.append(p))
	# Close early: nothing used, no message.
	stub.countdown_s = 5.0
	assert_true(offers.watch(AdService.PLACEMENT_REVIVE, _eligible(0)), "a tap starts the ad")
	assert_true(offers.is_watching(), "watching")
	assert_true(not offers.watch(AdService.PLACEMENT_CHEST), "a second ad cannot start meanwhile")
	await tree().process_frame
	assert_eq(_saved().ads_total_on(DAY), 0, "nothing written while the ad runs")
	stub.panel().close_early()
	await tree().process_frame
	assert_true(not offers.is_watching(), "the watch ended")
	assert_eq(_saved().ads_granted_on(AdService.PLACEMENT_REVIVE, DAY), 0, "closed early: no cap used")
	assert_true(granted.is_empty(), "no reward")
	# Error: nothing used.
	stub.set_mode(AdServiceDebugStub.Mode.ERROR)
	var errored: Array = await _watch_to_end(offers, AdService.PLACEMENT_REVIVE, _eligible(0))
	assert_true(bool(errored[0]) and not bool(errored[1]), "an error ends the watch with no reward")
	assert_eq(_saved().ads_total_on(DAY), 0, "an error uses no cap")
	# The reward: the counters in one save.
	stub.set_mode(AdServiceDebugStub.Mode.AVAILABLE)
	stub.countdown_s = 0.1
	var done: Array = await _watch_to_end(offers, AdService.PLACEMENT_REVIVE, _eligible(0))
	assert_true(bool(done[1]), "the reward was granted")
	assert_eq(granted, ["revive"] as Array[String], "reward_granted once")
	var saved: ProgressStore = _saved()
	assert_eq(saved.ads_granted_on(AdService.PLACEMENT_REVIVE, DAY), 1, "revive counted in the file")
	assert_eq(saved.ads_total_on(DAY), 1, "the day total in the file")
	assert_eq(saved.ads_lifetime, 1, "the lifetime count")
	assert_eq(saved.ads_day, DAY, "on today's date")
	_remove_files()
	return true


func test_the_chest_adds_40_coins_in_the_same_write_as_the_claim() -> bool:
	var economy: Economy = _economy()
	var stub: AdServiceDebugStub = _stub()
	stub.countdown_s = 0.1
	var offers: AdOffers = _offers(stub, economy)
	var before: int = economy.coins()
	var done: Array = await _watch_to_end(offers, AdService.PLACEMENT_CHEST)
	assert_true(bool(done[1]), "the chest was granted")
	var saved: ProgressStore = _saved()
	assert_eq(economy.balance.get_int("chest_coins"), 40, "chest_coins is 40")
	assert_eq(saved.coins, before + 40, "+40 coins in the file")
	assert_eq(saved.ads_granted_on(AdService.PLACEMENT_CHEST, DAY), 1, "the claim in the same file")
	assert_true(not offers.can_offer(AdService.PLACEMENT_CHEST), "no second chest today")
	_remove_files()
	return true


func test_an_ad_that_does_not_open_in_time_is_a_failure_that_uses_nothing() -> bool:
	var economy: Economy = _economy()
	var silent: SilentService = SilentService.new()
	var offers: AdOffers = _offers(silent, economy)
	offers.balance = Balance.load_default()
	offers.balance.values["ad_show_timeout_s"] = 0.3
	assert_eq(Balance.load_default().get_float("ad_show_timeout_s"), 8.0, "the data says 8 s")
	var done: Array = await _watch_to_end(offers, AdService.PLACEMENT_CHEST)
	assert_eq(silent.shows, 1, "the ad was asked for once")
	assert_true(bool(done[0]) and not bool(done[1]), "the timeout ends the watch with no reward")
	assert_true(not offers.is_watching(), "the button may be used again")
	assert_eq(_saved().ads_total_on(DAY), 0, "nothing used")
	_remove_files()
	return true


# --- AC-31: the audio hold during an ad ------------------------------------------

func test_music_and_sfx_are_muted_during_an_ad_and_restored_to_the_switches() -> bool:
	var audio: AudioDirector = tree().root.get_node_or_null("Audio") as AudioDirector
	assert_not_null(audio, "the Audio autoload")
	if audio == null:
		return true
	var settings: SettingsStore = SettingsStore.shared()
	var sound_was: bool = settings.sound
	var music_was: bool = settings.music
	settings.set_sound(true)
	settings.set_music(true)
	var sfx: int = AudioServer.get_bus_index(AudioDirector.BUS_SFX)
	var music: int = AudioServer.get_bus_index(AudioDirector.BUS_MUSIC)
	var economy: Economy = _economy()
	var stub: AdServiceDebugStub = _stub()
	stub.countdown_s = 5.0
	var offers: AdOffers = _offers(stub, economy)
	assert_true(offers.watch(AdService.PLACEMENT_CHEST), "the ad starts")
	assert_true(audio.ad_muted() and AudioServer.is_bus_mute(sfx) and AudioServer.is_bus_mute(music), "both buses are muted from the tap")
	stub.panel().close_early()
	await tree().process_frame
	assert_true(not audio.ad_muted() and not AudioServer.is_bus_mute(sfx) and not AudioServer.is_bus_mute(music), "restored when it closes")
	# With Sound off before the ad, SFX stays off after it (a hold, not a replacement).
	settings.set_sound(false)
	stub.set_mode(AdServiceDebugStub.Mode.ERROR)
	var _ended: Array = await _watch_to_end(offers, AdService.PLACEMENT_CHEST)
	assert_true(AudioServer.is_bus_mute(sfx) and not AudioServer.is_bus_mute(music), "after a failed ad: Sound off stays off, Music on is back")
	settings.set_sound(sound_was)
	settings.set_music(music_was)
	audio.set_ad_mute(false)
	_remove_files()
	return true


# --- AC-27: nothing auto-plays --------------------------------------------------

func test_show_rewarded_is_called_only_by_ad_offers_and_watch_only_by_the_watch_button() -> bool:
	var show_callers: Array[String] = []
	var watch_callers: Array[String] = []
	for path: String in _scripts("res://scripts"):
		var text: String = FileAccess.get_file_as_string(path)
		for line: String in text.split("\n"):
			var code: String = line.strip_edges()
			if code.begins_with("#") or code.begins_with("func "):
				continue
			if code.contains("show_rewarded(") and not show_callers.has(path):
				show_callers.append(path)
			if code.contains(".watch(") and not watch_callers.has(path):
				watch_callers.append(path)
	show_callers.sort()
	assert_eq(show_callers, ["res://scripts/common/ad_offers.gd"] as Array[String], "show_rewarded( is called only in AdOffers.watch (the adapters define it)")
	assert_eq(watch_callers, ["res://scripts/ui/components/watch_button.gd"] as Array[String], "AdOffers.watch is called only by the Watch button's tap")
	var source: String = FileAccess.get_file_as_string("res://scripts/ui/components/watch_button.gd")
	assert_true(source.contains("func _on_pressed() -> void:\n\tif not _active or not _drawn or not _armed or disabled:\n\t\treturn\n\tif ad_offers().watch("), "watch() is in the button's pressed handler, after the arm check")
	return true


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


# --- The two M4 cues (m4 audio spec 3, 6, 10) -------------------------------------

func test_revive_and_decor_place_are_registered_with_the_spec_rules() -> bool:
	assert_eq(AudioDirector.CUE_REVIVE, "revive", "the revive cue")
	assert_eq(AudioDirector.CUE_DECOR_PLACE, "decor_place", "the decor_place cue")
	assert_eq(SoundStub.CUE_REVIVE, "revive", "the game's name for revive")
	assert_eq(SoundStub.CUE_DECOR_PLACE, "decor_place", "the name the aquarium calls")
	assert_eq(int(AudioDirector.VOICE_LIMITS[AudioDirector.CUE_DECOR_PLACE]), 2, "decor_place: 2 voices")
	assert_eq(int(AudioDirector.VOICE_LIMITS[AudioDirector.CUE_REVIVE]), 1, "revive: 1 voice")
	assert_true(AudioDirector.TAKEN_FIRST.has(AudioDirector.CUE_DECOR_PLACE), "decor_place is taken first")
	assert_true(not AudioDirector.TAKEN_FIRST.has(AudioDirector.CUE_REVIVE), "revive is not")
	assert_true(AudioDirector.M4_UI_CUES.has(AudioDirector.CUE_DECOR_PLACE) and not AudioDirector.M4_UI_CUES.has(AudioDirector.CUE_REVIVE), "decor_place is a UI cue, revive a game effect")
	assert_true(not AudioDirector.NEVER_TAKEN.has(AudioDirector.CUE_REVIVE) and not AudioDirector.DUCK_CUES.has(AudioDirector.CUE_REVIVE), "revive neither never-taken nor ducking")
	assert_eq(AudioDirector.FALLBACKS[AudioDirector.CUE_DECOR_PLACE], [AudioDirector.CUE_DROP_SWAP, 1.1], "fallback of decor_place (spec 3.3)")
	assert_eq(AudioDirector.FALLBACKS[AudioDirector.CUE_REVIVE], [AudioDirector.CUE_WAVE_SWEEP, 0.9], "fallback of revive (spec 3.3)")
	for cue: String in AudioDirector.M4_CUES:
		var stream: AudioStreamOggVorbis = load(SFX_DIR + cue + ".ogg") as AudioStreamOggVorbis
		assert_not_null(stream, "%s.ogg is an imported OGG Vorbis file" % cue)
		if stream != null:
			assert_true(not stream.loop, "%s does not loop" % cue)
	for file_name: String in M4_FILE_SHA256:
		assert_eq(FileAccess.get_sha256(SFX_DIR + file_name), M4_FILE_SHA256[file_name], "%s is the file as delivered" % file_name)
	var revive: AudioStream = load(SFX_DIR + "revive.ogg") as AudioStream
	var decor: AudioStream = load(SFX_DIR + "decor_place.ogg") as AudioStream
	assert_true(revive != null and absf(revive.get_length() - 1.0) <= 0.02, "revive is 1.0 s")
	assert_true(decor != null and absf(decor.get_length() - 0.4) <= 0.02, "decor_place is 0.4 s")
	var audio: AudioDirector = tree().root.get_node_or_null("Audio") as AudioDirector
	if audio != null:
		for cue: String in AudioDirector.M4_CUES:
			assert_true(audio.stream_for(cue) != null and not audio.uses_fallback(cue), "the player has the real %s file, not the fallback" % cue)
		# decor_place survives going to the menu (a UI cue); revive is cut (a game effect).
		audio.play_cue(AudioDirector.CUE_DECOR_PLACE)
		audio.play_cue(AudioDirector.CUE_REVIVE)
		audio.stop_game_effects()
		assert_eq(audio.active_voice_count(AudioDirector.CUE_DECOR_PLACE), 1 if SettingsStore.shared().sound else 0, "going to the menu does not cut decor_place")
		assert_eq(audio.active_voice_count(AudioDirector.CUE_REVIVE), 0, "going to the menu cuts revive")
		audio.stop_cue(AudioDirector.CUE_DECOR_PLACE)
	return true
