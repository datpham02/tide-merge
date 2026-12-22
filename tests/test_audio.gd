extends TestCase
## The audio player (`AudioDirector`) against docs/audio/m1-audio-spec.md
## sections 4, 5 and 6 and the headless parts of section 7.B (items 7, 8, 12,
## 13, 14 and 15). Most tests run a fresh director with silent generated
## streams of known length, so they do not depend on the files' timing; the
## asset tests check the delivered files themselves. Every director here uses
## its own settings store; the shared buses are put back after each test.

const SFX_DIR: String = "res://assets/audio/sfx/"
const MUSIC_PATH: String = "res://assets/audio/music/main_theme.ogg"
const AUDIO_DIR: String = "res://assets/audio/"
## Spec 7.B item 15: the whole folder.
const MAX_FOLDER_BYTES: int = 3 * 1024 * 1024
## The lengths the Board measured (s), SOU-128.
const FILE_LENGTHS: Dictionary = {
	"drop": 0.150, "merge": 0.300, "pulse": 0.350, "whale_chord": 2.480,
	"tide_turn": 1.474, "game_over": 1.600, "drop_swap": 0.350,
	"timer_tick": 0.100, "ui_tap": 0.120,
	# M2 (SOU-148), measured on the Board's files.
	"coin": 0.350, "wave_sweep": 1.000, "book_unlock": 0.880,
}
const MUSIC_LENGTH_S: float = 40.0
## SHA-256 of the files as the Board delivered them (`SHA256SUMS`, SOU-128):
## the files are final and are never re-encoded, trimmed or normalised.
const FILE_SHA256: Dictionary = {
	"music/main_theme.ogg": "acb142bc6e1deb987354b1ee81714918dd788a481598cc359b89f067246eef16",
	"sfx/drop.ogg": "54218de49b9b5275ce1444fe8ccebb8d8819dbc439704ef748897bcab773cec7",
	"sfx/drop_swap.ogg": "8f0d4600995fe4432e5d268cad37bf7afc8e408a1c7fb560a6e996f8cf6cc6a0",
	"sfx/game_over.ogg": "e079de1f656f20af426723e3b8e2669f3981aa3f40c56e4b7c683db0a63a47ff",
	"sfx/merge.ogg": "25282097c25a8abf7cd11bef5d489db4bef0bb59db30c5fd4b0ee72156292b0a",
	"sfx/pulse.ogg": "f44e6ed482689e98bd3996e9c70d37445dd3025667e56b63bba2a1cac4ec5840",
	"sfx/tide_turn.ogg": "6b55b7fed22c60530c311cafd633827bb560a1bcb29b81e788052c59c15742e0",
	"sfx/timer_tick.ogg": "70e9ff67f0571062f4ac434dc20214fc0ed2656dc17337d7fd36da1d03419ec9",
	"sfx/ui_tap.ogg": "d7e122c43728cbce3c739bb6a373d6e623a170708d6c3f12e42f8f32c8d494d4",
	"sfx/whale_chord.ogg": "c2c63ef22acde4d55272b457f892725bdee5a989f7eaa900d2bbc627b5f2415a",
	# M2 files (Board, ElevenLabs, 2026-12-06; `SHA256SUMS`, SOU-148).
	"sfx/book_unlock.ogg": "d631e865962eb449869ba7dfaf4da97f6f9ee90250b39a23315575f52d470b84",
	"sfx/coin.ogg": "8b2f475db6c0db355c6be281f424f1934299fd6980bd7b01b9596efe55961a91",
	"sfx/wave_sweep.ogg": "6237f2011730ffbee992a02d8213291d57f60db652f757c5f5cddba08138c243",
}
## Spec section 4, typed in from the table: size created -> pitch_scale.
const SPEC_PITCH: Dictionary = {
	2: 0.561, 3: 0.630, 4: 0.749, 5: 0.841, 6: 1.000,
	7: 1.122, 8: 1.260, 9: 1.498, 10: 1.682, 11: 2.000,
}


## The duck's release is timed against real audio playback (see
## TestCase.real_time_tests).
func real_time_tests() -> Array[String]:
	return ["test_music_ducks_6_db_under_the_whale_chord_and_game_over_and_comes_back_in_0_4_s"]


# --- Helpers -----------------------------------------------------------------

## Silent mono 16-bit stream of `seconds`.
static func _wav(seconds: float) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 44100
	wav.stereo = false
	var data: PackedByteArray = PackedByteArray()
	data.resize(int(seconds * 44100.0) * 2)
	wav.data = data
	return wav


## A director with every cue `seconds` long (long enough to still play when
## the test looks) and its own store with Sound and Music on. A frame passes
## first, so the tree is running; returns once the music has started (the
## frames of MUSIC_START_FRAMES after the node is added).
func _director(seconds: float = 5.0, overrides: Dictionary = {}) -> AudioDirector:
	await tree().process_frame
	var store: SettingsStore = SettingsStore.new()
	store.path = unique_user_path("test_audio_settings.cfg")
	var streams: Dictionary = {"music": _wav(10.0)}
	for cue: String in AudioDirector.CUES:
		streams[cue] = _wav(seconds)
	for key: String in overrides:
		streams[key] = overrides[key]
	var director: AudioDirector = AudioDirector.new()
	director.setup(store, streams)
	tree().root.add_child(director)
	for _frame: int in AudioDirector.MUSIC_START_FRAMES + 1:
		await tree().process_frame
	return director


func _store(director: AudioDirector) -> SettingsStore:
	return director._settings


func _free(director: AudioDirector) -> void:
	tree().root.remove_child(director)
	director.free()
	var shared: SettingsStore = SettingsStore.shared()
	AudioServer.set_bus_mute(AudioServer.get_bus_index(AudioDirector.BUS_SFX), not shared.sound)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(AudioDirector.BUS_MUSIC), not shared.music)


func _wait(seconds: float) -> void:
	await tree().create_timer(seconds, true, false, true).timeout


func _near(actual: float, expected: float, tolerance: float) -> bool:
	return absf(actual - expected) <= tolerance


# --- Section 6: buses ----------------------------------------------------------

func test_two_buses_sfx_and_music_go_to_master() -> bool:
	var sfx: int = AudioServer.get_bus_index(AudioDirector.BUS_SFX)
	var music: int = AudioServer.get_bus_index(AudioDirector.BUS_MUSIC)
	assert_true(sfx > 0, "an SFX bus exists")
	assert_true(music > 0, "a Music bus exists")
	assert_eq(AudioServer.bus_count, 3, "Master, SFX and Music, no other bus")
	for bus: int in [sfx, music]:
		assert_eq(AudioServer.get_bus_send(bus), &"Master", "%s sends to Master" % AudioServer.get_bus_name(bus))
		assert_eq(AudioServer.get_bus_effect_count(bus), 0, "%s has no effect in M1" % AudioServer.get_bus_name(bus))
		assert_true(is_zero_approx(AudioServer.get_bus_volume_db(bus)), "%s plays at 0 dB" % AudioServer.get_bus_name(bus))
	var director: AudioDirector = await _director()
	assert_eq(director.music_player().bus, AudioDirector.BUS_MUSIC, "the music plays on Music")
	director.play_cue(AudioDirector.CUE_DROP)
	var on_sfx: bool = true
	for child: Node in director.get_children():
		if child != director.music_player():
			on_sfx = on_sfx and (child as AudioStreamPlayer).bus == AudioDirector.BUS_SFX
	assert_true(on_sfx, "every effect player plays on SFX")
	assert_eq(director.get_child_count() - 1, AudioDirector.TOTAL_VOICES, "12 effect players in all")
	_free(director)
	return true


## Board fix 2026-12-05: merges stacked on the music clipped at 0 dBFS, so the
## Master bus holds the sum under -1 dBFS with a hard limiter.
func test_master_bus_has_a_hard_limiter_at_minus_1_db() -> bool:
	var master: int = AudioServer.get_bus_index(&"Master")
	assert_eq(master, 0, "Master is bus 0")
	assert_eq(AudioServer.get_bus_effect_count(master), 1, "Master has one effect")
	var limiter: AudioEffectHardLimiter = AudioServer.get_bus_effect(master, 0) as AudioEffectHardLimiter
	assert_not_null(limiter, "the Master effect is an AudioEffectHardLimiter")
	if limiter != null:
		assert_true(is_equal_approx(limiter.ceiling_db, -1.0), "ceiling -1 dB (got %s)" % limiter.ceiling_db)
		assert_true(is_zero_approx(limiter.pre_gain_db), "pre-gain 0 dB (got %s)" % limiter.pre_gain_db)
	assert_true(AudioServer.is_bus_effect_enabled(master, 0), "the limiter is on")
	assert_true(is_zero_approx(AudioServer.get_bus_volume_db(master)), "Master plays at 0 dB")
	return true


# --- Item 7: merge pitch ---------------------------------------------------------

func test_merge_pitch_follows_the_spec_table_d5_c6_c7() -> bool:
	for size: int in SPEC_PITCH:
		var expected: float = SPEC_PITCH[size]
		var actual: float = SoundStub.merge_pitch(size)
		assert_true(_near(actual, expected, 0.001), "size %d: pitch_scale %.3f (got %.4f)" % [size, expected, actual])
	# Item 7: sizes 2, 6 and 11 within 1 %.
	assert_true(absf(SoundStub.merge_pitch(2) / 0.561 - 1.0) <= 0.01, "size 2 is D5 (0.561)")
	assert_true(absf(SoundStub.merge_pitch(6) - 1.0) <= 0.01, "size 6 is the C6 reference (1.0)")
	assert_true(absf(SoundStub.merge_pitch(11) / 2.0 - 1.0) <= 0.01, "size 11 is C7 (2.0)")
	assert_eq(SoundStub.MERGE_BASE_OFFSET_ST, 0.0, "the file is on the C6 reference, no offset")
	var steps: Array[float] = []
	for size: int in range(3, 12):
		steps.append(SoundStub.MERGE_SEMITONES[size - 1] - SoundStub.MERGE_SEMITONES[size - 2])
	# D E G A C D E G A C: the steps of the section 4 table.
	assert_eq(steps, [2.0, 3.0, 2.0, 3.0, 2.0, 2.0, 3.0, 2.0, 3.0] as Array[float], "one C major pentatonic step per size")
	# The game's call reaches the player with that pitch.
	var director: AudioDirector = await _director()
	var sound: SoundStub = SoundStub.new(_store(director), director)
	sound.play_merge(2, 11)
	sound.play_merge(6, 11)
	sound.play_merge(11, 11)
	var pitches: Array[float] = director.active_pitches(AudioDirector.CUE_MERGE)
	assert_eq(pitches.size(), 3, "three merge voices")
	if pitches.size() == 3:
		assert_true(_near(pitches[0], 0.561, 0.006) and _near(pitches[1], 1.0, 0.01) and _near(pitches[2], 2.0, 0.02), "played at 0.561, 1.0, 2.0 (got %s)" % [pitches])
	assert_true(_near(sound.last_pitch, 2.0, 0.001), "last_pitch is the size 11 pitch")
	_free(director)
	return true


# --- Item 8 and section 6: voices ------------------------------------------------

func test_ten_merges_in_one_frame_play_four_voices_and_the_same_size_twice_plays_once() -> bool:
	var director: AudioDirector = await _director()
	for size: int in range(2, 12):
		director.play_cue(AudioDirector.CUE_MERGE, SoundStub.merge_pitch(size), size)
	assert_eq(director.active_voice_count(AudioDirector.CUE_MERGE), 4, "ten merges in one frame: four merge voices at once")
	var pitches: Array[float] = director.active_pitches(AudioDirector.CUE_MERGE)
	assert_true(pitches.size() == 4 and _near(pitches[0], SoundStub.merge_pitch(8), 0.001), "the oldest were stopped: sizes 8 to 11 play")
	await tree().process_frame
	director.reset_started()
	var first: bool = director.play_cue(AudioDirector.CUE_MERGE, SoundStub.merge_pitch(3), 3)
	var second: bool = director.play_cue(AudioDirector.CUE_MERGE, SoundStub.merge_pitch(3), 3)
	assert_true(first and not second, "two merges of the same size in one frame: the second is dropped")
	assert_eq(director.started_count(AudioDirector.CUE_MERGE), 1, "one merge voice started")
	assert_true(director.play_cue(AudioDirector.CUE_MERGE, SoundStub.merge_pitch(4), 4), "a different size in the same frame plays")
	await tree().process_frame
	assert_true(director.play_cue(AudioDirector.CUE_MERGE, SoundStub.merge_pitch(3), 3), "the same size in the next frame plays")
	_free(director)
	return true


func test_each_cue_keeps_its_voice_limit_and_the_oldest_copy_fades_out() -> bool:
	var director: AudioDirector = await _director()
	for cue: String in AudioDirector.CUES:
		var limit: int = int(AudioDirector.VOICE_LIMITS[cue])
		for index: int in limit + 2:
			director.play_cue(cue, 1.0, index + 2)
		assert_eq(director.active_voice_count(cue), limit, "%s: %d voice(s) at most" % [cue, limit])
		await tree().process_frame
		director.stop_game_effects()
		for voice: AudioDirector.Voice in director._voices:
			director._release(voice)
	# The copy over the limit is not cut but faded (10 ms) and then freed.
	director.play_cue(AudioDirector.CUE_PULSE)
	director.play_cue(AudioDirector.CUE_PULSE)
	assert_eq(director.active_voice_count(AudioDirector.CUE_PULSE), 1, "a new pulse replaces the previous one")
	assert_eq(director.sounding_voice_count(AudioDirector.CUE_PULSE), 2, "the previous pulse is still fading out")
	await _wait(0.06)
	assert_eq(director.sounding_voice_count(AudioDirector.CUE_PULSE), 1, "after the fade only the new pulse sounds")
	_free(director)
	return true


func test_at_most_twelve_players_and_the_whale_chord_and_game_over_are_never_taken() -> bool:
	var director: AudioDirector = await _director()
	var order: Array[String] = [
		AudioDirector.CUE_WHALE, AudioDirector.CUE_GAME_OVER, AudioDirector.CUE_PULSE,
		AudioDirector.CUE_TIDE_TURN, AudioDirector.CUE_DROP_SWAP,
	]
	for cue: String in order:
		director.play_cue(cue)
	for size: int in range(2, 6):
		director.play_cue(AudioDirector.CUE_MERGE, 1.0, size)
	director.play_cue(AudioDirector.CUE_DROP)
	director.play_cue(AudioDirector.CUE_DROP)
	director.play_cue(AudioDirector.CUE_TIMER_TICK)
	assert_eq(director.active_voice_count(), 12, "twelve players busy")
	director.play_cue(AudioDirector.CUE_UI_TAP)
	director.play_cue(AudioDirector.CUE_UI_TAP)
	assert_eq(director.active_voice_count(), 12, "still twelve: never more")
	assert_eq(director.sounding_voice_count(), 12, "no thirteenth player sounds")
	assert_eq(director.active_voice_count(AudioDirector.CUE_UI_TAP), 2, "the new taps play")
	assert_eq(director.active_voice_count(AudioDirector.CUE_MERGE), 2, "the two oldest merges made room")
	assert_eq(director.active_voice_count(AudioDirector.CUE_WHALE), 1, "the whale chord is not taken")
	assert_eq(director.active_voice_count(AudioDirector.CUE_GAME_OVER), 1, "game_over is not taken")
	for _index: int in 12:
		await tree().process_frame
		director.play_cue(AudioDirector.CUE_MERGE, 1.0, 2)
		director.play_cue(AudioDirector.CUE_DROP)
	assert_eq(director.active_voice_count(AudioDirector.CUE_WHALE) + director.active_voice_count(AudioDirector.CUE_GAME_OVER), 2, "after many more cues the whale chord and game_over still play")
	_free(director)
	return true


# --- Item 14: going to the menu ---------------------------------------------------

func test_stop_game_effects_fades_them_out_within_30_ms_and_keeps_the_music_and_ui_tap() -> bool:
	var director: AudioDirector = await _director()
	for cue: String in [AudioDirector.CUE_PULSE, AudioDirector.CUE_TIMER_TICK, AudioDirector.CUE_WHALE, AudioDirector.CUE_UI_TAP]:
		director.play_cue(cue)
	var starts: int = director.music_starts()
	director.stop_game_effects()
	assert_eq(director.active_voice_count() - director.active_voice_count(AudioDirector.CUE_UI_TAP), 0, "no game effect counts as playing")
	assert_true(AudioDirector.MENU_FADE_S <= 0.03, "the fade is 30 ms or shorter")
	await _wait(0.05)
	for cue: String in [AudioDirector.CUE_PULSE, AudioDirector.CUE_TIMER_TICK, AudioDirector.CUE_WHALE]:
		assert_eq(director.sounding_voice_count(cue), 0, "%s has stopped" % cue)
	assert_eq(director.sounding_voice_count(AudioDirector.CUE_UI_TAP), 1, "the button's tap goes on")
	assert_true(director.music_playing(), "the music keeps playing")
	assert_eq(director.music_starts(), starts, "the music was not restarted")
	_free(director)
	return true


# --- Item 12: ducking -------------------------------------------------------------

func test_music_ducks_6_db_under_the_whale_chord_and_game_over_and_comes_back_in_0_4_s() -> bool:
	var director: AudioDirector = await _director(5.0, {AudioDirector.CUE_GAME_OVER: _wav(0.3)})
	var music: AudioStreamPlayer = director.music_player()
	director.play_cue(AudioDirector.CUE_MERGE, 2.0, 11)
	director.play_cue(AudioDirector.CUE_PULSE)
	assert_true(not director.music_ducked() and is_zero_approx(music.volume_db), "other cues never duck")
	director.play_cue(AudioDirector.CUE_WHALE)
	assert_true(director.music_ducked(), "the whale chord ducks the music")
	await _wait(0.1)
	assert_true(_near(music.volume_db, -6.0, 0.01), "6 dB lower after the 0.05 s attack (got %.2f)" % music.volume_db)
	await _wait(0.3)
	assert_true(_near(music.volume_db, -6.0, 0.01), "held while the chord plays")
	director.stop_game_effects()
	await _wait(0.2)
	assert_true(music.volume_db > -6.0 and music.volume_db < -0.5, "releasing over 0.4 s (got %.2f)" % music.volume_db)
	await _wait(0.35)
	assert_true(_near(music.volume_db, 0.0, 0.01), "back to 0 dB (got %.2f)" % music.volume_db)
	# game_over ducks too, and the release starts when its sound ends.
	director.play_cue(AudioDirector.CUE_GAME_OVER)
	await _wait(0.15)
	assert_true(_near(music.volume_db, -6.0, 0.01), "game_over ducks the music")
	await _wait(0.3 + 0.4 + 0.25)
	assert_true(not director.music_ducked() and _near(music.volume_db, 0.0, 0.01), "the music is back after game_over ended (got %.2f)" % music.volume_db)
	_free(director)
	return true


# --- Item 13: the switches ----------------------------------------------------------

func test_sound_off_mutes_sfx_and_starts_no_effect_while_the_music_plays() -> bool:
	var director: AudioDirector = await _director()
	var store: SettingsStore = _store(director)
	var sfx: int = AudioServer.get_bus_index(AudioDirector.BUS_SFX)
	director.play_cue(AudioDirector.CUE_PULSE)
	store.set_sound(false)
	assert_true(AudioServer.is_bus_mute(sfx), "Sound off mutes SFX")
	assert_eq(director.sounding_voice_count(), 0, "the effect playing stops")
	for cue: String in AudioDirector.CUES:
		assert_true(not director.play_cue(cue), "%s does not start with Sound off" % cue)
	var sound: SoundStub = SoundStub.new(store, director)
	sound.play(SoundStub.CUE_DROP)
	assert_eq(director.active_voice_count(), 0, "nor through the game's calls")
	assert_true(director.music_playing(), "the music still plays")
	assert_true(not AudioServer.is_bus_mute(AudioServer.get_bus_index(AudioDirector.BUS_MUSIC)), "Music is not muted")
	store.set_sound(true)
	assert_true(not AudioServer.is_bus_mute(sfx) and director.play_cue(AudioDirector.CUE_DROP), "Sound on: effects play again")
	_free(director)
	return true


func test_music_off_stops_the_music_and_on_starts_it_again_while_effects_play() -> bool:
	var director: AudioDirector = await _director()
	var store: SettingsStore = _store(director)
	var music_bus: int = AudioServer.get_bus_index(AudioDirector.BUS_MUSIC)
	assert_true(director.music_playing(), "the music starts when the player is created")
	assert_eq(director.music_starts(), 1, "started once")
	store.set_music(false)
	assert_true(AudioServer.is_bus_mute(music_bus) and not director.music_playing(), "Music off: muted and stopped")
	assert_true(director.play_cue(AudioDirector.CUE_DROP), "effects still play")
	store.set_music(true)
	assert_true(not AudioServer.is_bus_mute(music_bus) and director.music_playing(), "Music on: plays again")
	assert_eq(director.music_starts(), 2, "from the start of the track")
	_free(director)
	return true


# --- M2 cues (docs/audio/m2-audio-spec.md section 6, SOU-148) ---------------------

func test_m2_cues_are_registered_with_the_voice_limits_and_lists_of_the_m2_spec() -> bool:
	for cue: String in ["coin", "wave_sweep", "book_unlock"]:
		assert_true(AudioDirector.CUES.has(cue), "%s is a cue" % cue)
	assert_eq(AudioDirector.CUES.size(), 12, "nine M1 cues and three M2 cues")
	assert_eq([AudioDirector.CUE_COIN, AudioDirector.CUE_WAVE_SWEEP, AudioDirector.CUE_BOOK_UNLOCK], ["coin", "wave_sweep", "book_unlock"], "the cue names of spec 5.1")
	assert_eq([SoundStub.CUE_COIN, SoundStub.CUE_WAVE_SWEEP, SoundStub.CUE_BOOK_UNLOCK], ["coin", "wave_sweep", "book_unlock"], "the game's names for them")
	assert_eq(int(AudioDirector.VOICE_LIMITS[AudioDirector.CUE_COIN]), 2, "coin: 2 voices")
	assert_eq(int(AudioDirector.VOICE_LIMITS[AudioDirector.CUE_WAVE_SWEEP]), 1, "wave_sweep: 1 voice")
	assert_eq(int(AudioDirector.VOICE_LIMITS[AudioDirector.CUE_BOOK_UNLOCK]), 1, "book_unlock: 1 voice")
	assert_true(AudioDirector.TAKEN_FIRST.has(AudioDirector.CUE_COIN), "coin is taken first")
	assert_true(not AudioDirector.TAKEN_FIRST.has(AudioDirector.CUE_WAVE_SWEEP) and not AudioDirector.TAKEN_FIRST.has(AudioDirector.CUE_BOOK_UNLOCK), "wave_sweep and book_unlock are not taken first")
	assert_eq(AudioDirector.UI_CUES, [AudioDirector.CUE_UI_TAP, AudioDirector.CUE_COIN] as Array[String], "coin is a UI cue")
	assert_eq(AudioDirector.DUCK_CUES, [AudioDirector.CUE_WHALE, AudioDirector.CUE_GAME_OVER] as Array[String], "the duck cues do not change")
	assert_eq(AudioDirector.NEVER_TAKEN, [AudioDirector.CUE_WHALE, AudioDirector.CUE_GAME_OVER] as Array[String], "the never-taken cues do not change")
	assert_eq(AudioDirector.TOTAL_VOICES, 12, "still 12 players")
	var director: AudioDirector = await _director()
	# A fast coin run: never a third voice.
	for step: int in 8:
		director.play_cue(AudioDirector.CUE_COIN, 1.0 + 0.5 * float(step) / 7.0)
		assert_true(director.active_voice_count(AudioDirector.CUE_COIN) <= 2, "coin step %d: 2 voices at most" % step)
	var pitches: Array[float] = director.active_pitches(AudioDirector.CUE_COIN)
	assert_true(pitches.size() == 2 and _near(pitches[1], 1.5, 0.001), "the two newest coins play (got %s)" % [pitches])
	director.play_cue(AudioDirector.CUE_WAVE_SWEEP)
	director.play_cue(AudioDirector.CUE_BOOK_UNLOCK)
	assert_true(not director.music_ducked(), "no new cue ducks the music")
	# Going to the menu: the coins go on, the game cues stop.
	director.stop_game_effects()
	await _wait(0.05)
	assert_eq(director.sounding_voice_count(AudioDirector.CUE_COIN), 2, "going to the menu cuts no coin")
	assert_eq(director.sounding_voice_count(AudioDirector.CUE_WAVE_SWEEP) + director.sounding_voice_count(AudioDirector.CUE_BOOK_UNLOCK), 0, "wave_sweep and book_unlock are game effects and stop")
	_free(director)
	return true


func test_coin_is_taken_first_when_every_player_is_busy() -> bool:
	var director: AudioDirector = await _director()
	for cue: String in [
		AudioDirector.CUE_WHALE, AudioDirector.CUE_GAME_OVER, AudioDirector.CUE_PULSE,
		AudioDirector.CUE_TIDE_TURN, AudioDirector.CUE_DROP_SWAP,
		AudioDirector.CUE_WAVE_SWEEP,
		AudioDirector.CUE_COIN, AudioDirector.CUE_COIN,
	]:
		director.play_cue(cue)
	for size: int in range(2, 6):
		director.play_cue(AudioDirector.CUE_MERGE, 1.0, size)
	assert_eq(director.active_voice_count(), 12, "twelve players busy")
	director.play_cue(AudioDirector.CUE_UI_TAP)
	assert_eq(director.active_voice_count(), 12, "still twelve")
	assert_eq(director.active_voice_count(AudioDirector.CUE_COIN), 1, "the oldest coin made room (it started before the merges)")
	assert_eq(director.active_voice_count(AudioDirector.CUE_MERGE), 4, "the merges go on")
	assert_eq(director.active_voice_count(AudioDirector.CUE_WAVE_SWEEP), 1, "wave_sweep is not taken first")
	_free(director)
	# book_unlock is not taken first either (no whale chord here, so it plays).
	director = await _director()
	for cue: String in [
		AudioDirector.CUE_GAME_OVER, AudioDirector.CUE_PULSE, AudioDirector.CUE_TIDE_TURN,
		AudioDirector.CUE_DROP_SWAP, AudioDirector.CUE_WAVE_SWEEP, AudioDirector.CUE_BOOK_UNLOCK,
		AudioDirector.CUE_COIN, AudioDirector.CUE_COIN,
	]:
		director.play_cue(cue)
	for size: int in range(2, 6):
		director.play_cue(AudioDirector.CUE_MERGE, 1.0, size)
	assert_eq(director.active_voice_count(), 12, "twelve players busy again")
	director.play_cue(AudioDirector.CUE_UI_TAP)
	director.play_cue(AudioDirector.CUE_UI_TAP)
	assert_eq(director.active_voice_count(AudioDirector.CUE_COIN), 0, "both coins made room")
	assert_eq(director.active_voice_count(AudioDirector.CUE_BOOK_UNLOCK) + director.active_voice_count(AudioDirector.CUE_WAVE_SWEEP), 2, "book_unlock and wave_sweep go on")
	_free(director)
	return true


## m2-audio-spec 3.3 and 6, AC-54: `book_unlock` never sounds with
## `whale_chord`; it waits for the chord to stop, and is dropped by going to
## the menu or by Sound off.
func test_book_unlock_waits_until_the_whale_chord_has_stopped() -> bool:
	var director: AudioDirector = await _director(5.0, {AudioDirector.CUE_WHALE: _wav(0.3), AudioDirector.CUE_BOOK_UNLOCK: _wav(0.3)})
	assert_true(director.play_cue(AudioDirector.CUE_BOOK_UNLOCK), "with no chord it plays at once")
	await _wait(0.4)
	# SOU-253: the 0.3 s stream ends on the audio thread; on a loaded machine it
	# can still be active after 0.4 s, and the check below would count it.
	var ended_by: int = Time.get_ticks_msec() + 2000
	while director.active_voice_count(AudioDirector.CUE_BOOK_UNLOCK) > 0 and Time.get_ticks_msec() < ended_by:
		await tree().process_frame
	assert_eq(director.active_voice_count(AudioDirector.CUE_BOOK_UNLOCK), 0, "the first book_unlock has ended")
	director.reset_started()
	director.play_cue(AudioDirector.CUE_WHALE)
	assert_true(not director.play_cue(AudioDirector.CUE_BOOK_UNLOCK), "asked while the chord sounds: it does not start")
	assert_true(director.book_unlock_waiting(), "it waits")
	assert_eq(director.active_voice_count(AudioDirector.CUE_BOOK_UNLOCK), 0, "no book_unlock voice yet")
	var together: bool = false
	# Bounded by the clock, not frames: headless frames can be much shorter
	# than the 0.3 s chord.
	var deadline: int = Time.get_ticks_msec() + 2000
	while director.started_count(AudioDirector.CUE_BOOK_UNLOCK) == 0 and Time.get_ticks_msec() < deadline:
		together = together or (director.sounding_voice_count(AudioDirector.CUE_WHALE) > 0 and director.sounding_voice_count(AudioDirector.CUE_BOOK_UNLOCK) > 0)
		await tree().process_frame
	assert_eq(director.started_count(AudioDirector.CUE_BOOK_UNLOCK), 1, "it plays once the chord has stopped")
	assert_eq(director.sounding_voice_count(AudioDirector.CUE_WHALE), 0, "the chord is silent when it starts")
	assert_true(not together, "the two never sound together")
	assert_true(not director.book_unlock_waiting(), "nothing waits any more")
	# While the chord fades out (going to the menu), it still waits, and going
	# to the menu drops it.
	await _wait(0.4)
	director.reset_started()
	director.play_cue(AudioDirector.CUE_WHALE)
	director.play_cue(AudioDirector.CUE_BOOK_UNLOCK)
	director.stop_game_effects()
	assert_true(not director.book_unlock_waiting(), "going to the menu drops the waiting book_unlock")
	await _wait(0.45)
	assert_eq(director.started_count(AudioDirector.CUE_BOOK_UNLOCK), 0, "and it never plays")
	# Sound off drops it too, and nothing starts later.
	director.play_cue(AudioDirector.CUE_WHALE)
	director.play_cue(AudioDirector.CUE_BOOK_UNLOCK)
	_store(director).set_sound(false)
	assert_true(not director.book_unlock_waiting(), "Sound off drops it")
	_store(director).set_sound(true)
	await _wait(0.45)
	assert_eq(director.started_count(AudioDirector.CUE_BOOK_UNLOCK), 0, "nothing starts after Sound on")
	_free(director)
	return true


# --- Section 5, items 13 and 15: the delivered files -----------------------------------

func test_audio_files_are_in_place_with_the_import_the_spec_asks() -> bool:
	for cue: String in AudioDirector.CUES:
		var path: String = SFX_DIR + cue + ".ogg"
		var stream: AudioStreamOggVorbis = load(path) as AudioStreamOggVorbis if ResourceLoader.exists(path) else null
		assert_not_null(stream, "%s is an imported OGG Vorbis file" % path)
		if stream == null:
			continue
		assert_true(not stream.loop, "%s does not loop" % cue)
		var expected: float = FILE_LENGTHS[cue]
		assert_true(_near(stream.get_length(), expected, 0.01), "%s is %.3f s (got %.3f)" % [cue, expected, stream.get_length()])
	var music: AudioStreamOggVorbis = load(MUSIC_PATH) as AudioStreamOggVorbis if ResourceLoader.exists(MUSIC_PATH) else null
	assert_not_null(music, "the music is an imported OGG Vorbis file")
	if music != null:
		assert_true(music.loop, "the music loops")
		assert_true(is_zero_approx(music.loop_offset), "from offset 0")
		assert_true(_near(music.get_length(), MUSIC_LENGTH_S, 0.05), "the music is 40.0 s (got %.3f)" % music.get_length())
	var director: Node = tree().root.get_node_or_null("Audio")
	assert_true(director is AudioDirector, "the `Audio` autoload is the player")
	if director is AudioDirector:
		for cue: String in AudioDirector.CUES:
			assert_not_null((director as AudioDirector).stream_for(cue), "the player has the %s file" % cue)
		assert_not_null((director as AudioDirector).music_player().stream, "the player has the music")
	return true


func test_audio_files_are_exactly_as_delivered() -> bool:
	for relative: String in FILE_SHA256:
		var path: String = AUDIO_DIR + relative
		assert_eq(FileAccess.get_sha256(path), FILE_SHA256[relative], "%s has the delivered SHA-256" % relative)
	return true


func test_the_audio_folder_is_3_mb_or_less() -> bool:
	var total: int = _folder_bytes(AUDIO_DIR)
	assert_true(total > 0, "the audio folder has files")
	assert_true(total <= MAX_FOLDER_BYTES, "assets/audio/ is %d bytes, 3.0 MB or less" % total)
	return true


static func _folder_bytes(dir_path: String) -> int:
	var total: int = 0
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return 0
	for file_name: String in dir.get_files():
		var file: FileAccess = FileAccess.open(dir_path.path_join(file_name), FileAccess.READ)
		if file != null:
			total += file.get_length()
	for sub: String in dir.get_directories():
		total += _folder_bytes(dir_path.path_join(sub))
	return total
