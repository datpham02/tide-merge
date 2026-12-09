class_name AudioDirector
extends Node
## Plays the sound effects and the music (docs/audio/m1-audio-spec.md
## sections 2, 5 and 6; the M2 cues of docs/audio/m2-audio-spec.md section
## 6). Registered as the `Audio` autoload, so it lives above
## the scenes: the music starts at launch on the menu, loops, and is never
## restarted or cut by Play, Home, Restart or Play again.
##
## - Two buses from `default_bus_layout.tres`: `SFX` (every cue) and `Music`.
##   The Sound switch mutes `SFX`, the Music switch mutes `Music` and stops the
##   track (switching it on again starts it from the top).
## - Effects: a fixed pool of TOTAL_VOICES players. Each cue has a voice limit;
##   at the limit the oldest copy of that cue fades out over STEAL_FADE_S. Two
##   or more `merge` of the same size in the same frame play once. When every
##   player is busy, the oldest `drop`, `merge`, `ui_tap`, `timer_tick` or
##   `coin` is taken first; `whale_chord` and `game_over` are never taken.
## - `book_unlock` never sounds with `whale_chord`: asked while the chord
##   sounds, it waits and plays once the chord has stopped (m2-audio-spec 3.3).
## - The music ducks by DUCK_DB while a `whale_chord` or a `game_over` plays.
## - `stop_game_effects()` (going to the menu, a new game) fades every game
##   effect out over MENU_FADE_S, drops a waiting `book_unlock` and leaves the
##   music and the UI cues (`ui_tap`, `coin`) alone.
## Keeps processing while the tree is paused: Pause is a paused tree, and its
## buttons tap and the music keeps playing there.

const CUE_DROP: String = "drop"
const CUE_MERGE: String = "merge"
const CUE_PULSE: String = "pulse"
const CUE_WHALE: String = "whale_chord"
const CUE_TIDE_TURN: String = "tide_turn"
const CUE_GAME_OVER: String = "game_over"
const CUE_DROP_SWAP: String = "drop_swap"
const CUE_TIMER_TICK: String = "timer_tick"
const CUE_UI_TAP: String = "ui_tap"
## M2 cues (m2-audio-spec section 6).
const CUE_COIN: String = "coin"
const CUE_WAVE_SWEEP: String = "wave_sweep"
const CUE_BOOK_UNLOCK: String = "book_unlock"
const CUES: Array[String] = [
	CUE_DROP, CUE_MERGE, CUE_PULSE, CUE_WHALE, CUE_TIDE_TURN,
	CUE_GAME_OVER, CUE_DROP_SWAP, CUE_TIMER_TICK, CUE_UI_TAP,
	CUE_COIN, CUE_WAVE_SWEEP, CUE_BOOK_UNLOCK,
]
## M3 Ocean Current cues (m3-audio-spec 3.1, 3.2 and 6): ordinary game
## effects on `SFX`, 1 voice each, not taken first, not ducking. Kept in their
## own list until the M3 audio task folds the five M3 cues into CUES.
const CUE_CURRENT_WARN: String = "current_warn"
const CUE_CURRENT_GUST: String = "current_gust"
const CURRENT_CUES: Array[String] = [CUE_CURRENT_WARN, CUE_CURRENT_GUST]
## M3 hungry shark cues (m3-audio-spec 3.3, 3.4 and 6), the same kind of
## ordinary game effects: the warning starts; the bite.
const CUE_SHARK_WARN: String = "shark_warn"
const CUE_SHARK_GULP: String = "shark_gulp"
const SHARK_CUES: Array[String] = [CUE_SHARK_WARN, CUE_SHARK_GULP]
## M3 level win (m3-audio-spec 3.5, 4.3, 6): the goal met (pitch 1.0) and the
## tier clear (pitch 1.15). An ordinary game effect: 1 voice, not taken
## first, no duck, cut by going to the menu. The game holds it while
## `whale_chord` sounds.
const CUE_LEVEL_CLEAR: String = "level_clear"
const LEVEL_CUES: Array[String] = [CUE_LEVEL_CLEAR]
## M4 cues (docs/audio/m4-audio-spec.md 3, 6): `decor_place` (2 voices, a UI cue
## of the aquarium, taken first, not cut by going to the menu) and `revive`
## (1 voice, an ordinary game effect). Kept in their own list like the M3 cues.
## With a file missing, the fallback of spec 3.3 plays: `decor_place` as
## `drop_swap` at 1.1, `revive` as `wave_sweep` at 0.9, the call site's pitch
## multiplied in, with the voices and rules of the cue it stands for.
const CUE_DECOR_PLACE: String = "decor_place"
const CUE_REVIVE: String = "revive"
const M4_CUES: Array[String] = [CUE_DECOR_PLACE, CUE_REVIVE]
const M4_UI_CUES: Array[String] = [CUE_DECOR_PLACE]
## M5 cues (docs/design/m5-design.md 8.3): the bloom glow appears; a merge
## during a bloom (layered on `merge`, at most one per 0.1 s, the game's
## rule); the slack telegraph appears. Ordinary game effects on `SFX`: 1 voice
## each, not taken first, no duck, cut by going to the menu. With a file
## missing, the reuse fallback of 8.3 plays (cue, pitch, volume in dB).
const CUE_BLOOM_WARN: String = "bloom_warn"
const CUE_BLOOM_MERGE: String = "bloom_merge"
const CUE_SLACK_WARN: String = "slack_warn"
const M5_CUES: Array[String] = [CUE_BLOOM_WARN, CUE_BLOOM_MERGE, CUE_SLACK_WARN]
const FALLBACKS: Dictionary = {
	CUE_DECOR_PLACE: [CUE_DROP_SWAP, 1.1],
	CUE_REVIVE: [CUE_WAVE_SWEEP, 0.9],
	CUE_BLOOM_WARN: [CUE_BOOK_UNLOCK, 1.2, -4.0],
	CUE_BLOOM_MERGE: [CUE_COIN, 1.5, -6.0],
	CUE_SLACK_WARN: [CUE_TIDE_TURN, 0.9, -3.0],
}

const SFX_DIR: String = "res://assets/audio/sfx/"
const MUSIC_PATH: String = "res://assets/audio/music/main_theme.ogg"
const BUS_SFX: StringName = &"SFX"
const BUS_MUSIC: StringName = &"Music"

## M1 spec section 6, "Voice limits"; the last three from M2 spec section 6.
const VOICE_LIMITS: Dictionary = {
	CUE_DROP: 2,
	CUE_MERGE: 4,
	CUE_PULSE: 1,
	CUE_WHALE: 1,
	CUE_TIDE_TURN: 1,
	CUE_GAME_OVER: 1,
	CUE_DROP_SWAP: 1,
	CUE_TIMER_TICK: 1,
	CUE_UI_TAP: 2,
	CUE_COIN: 2,
	CUE_WAVE_SWEEP: 1,
	CUE_BOOK_UNLOCK: 1,
	CUE_CURRENT_WARN: 1,
	CUE_CURRENT_GUST: 1,
	CUE_SHARK_WARN: 1,
	CUE_SHARK_GULP: 1,
	CUE_LEVEL_CLEAR: 1,
	CUE_DECOR_PLACE: 2,
	CUE_REVIVE: 1,
	CUE_BLOOM_WARN: 1,
	CUE_BLOOM_MERGE: 1,
	CUE_SLACK_WARN: 1,
}
## At most this many effect players exist, so at most this many play at once.
const TOTAL_VOICES: int = 12
## Taken first when every player is busy (spec section 6, "Total").
const TAKEN_FIRST: Array[String] = [CUE_DROP, CUE_MERGE, CUE_UI_TAP, CUE_TIMER_TICK, CUE_COIN, CUE_DECOR_PLACE]
## Never stopped to make room for another cue.
const NEVER_TAKEN: Array[String] = [CUE_WHALE, CUE_GAME_OVER]
## The cues the music ducks under.
const DUCK_CUES: Array[String] = [CUE_WHALE, CUE_GAME_OVER]
## UI cues are not game effects: going to the menu does not stop them (a
## purchase's `coin` in the Shop is never cut).
const UI_CUES: Array[String] = [CUE_UI_TAP, CUE_COIN]

## Fade of the oldest copy of a cue at its voice limit.
const STEAL_FADE_S: float = 0.01
## Fade of the game effects when going to the menu (within 30 ms).
const MENU_FADE_S: float = 0.03
const DUCK_DB: float = -6.0
const DUCK_ATTACK_S: float = 0.05
const DUCK_RELEASE_S: float = 0.4
const SILENT_DB: float = -80.0
## Frames after launch before the music starts (see `_start_music_soon`).
const MUSIC_START_FRAMES: int = 2


## One effect player and what it is playing.
class Voice:
	var player: AudioStreamPlayer
	var cue: String = ""
	var size: int = 0
	## Start order; a higher number started later.
	var order: int = 0
	## Playing and counted against the limits.
	var active: bool = false
	## Fading out after a stop; still sounding, no longer counted.
	var fading: bool = false
	var tween: Tween = null

	func is_free() -> bool:
		return not active and not fading


var _settings: SettingsStore = null
var _streams: Dictionary = {}
var _voices: Array[Voice] = []
var _order: int = 0
var _music: AudioStreamPlayer
var _music_starts: int = 0
var _duck_tween: Tween = null
var _ducked: bool = false
var _started: Dictionary = {}
## Frame of the last `merge` request and the sizes asked in it.
var _merge_frame: String = ""
var _merge_sizes: Array[int] = []
## A `book_unlock` asked while `whale_chord` sounds, held until it stops.
var _book_unlock_waiting: bool = false
## A rewarded ad is on screen: both buses are held muted (m4 audio spec 6.1).
var _ad_mute: bool = false
## M4 and M5 cues playing their fallback file (m4 spec 3.3, m5-design 8.3):
## cue -> pitch factor, and cue -> volume in dB (M5 only).
var _fallback_pitch: Dictionary = {}
var _fallback_db: Dictionary = {}


## Optional: tests bind a store and their own streams before adding the node.
## `streams` maps a cue (or "music") to a stream; missing ones load from disk.
func setup(settings: SettingsStore, streams: Dictionary = {}) -> void:
	_settings = settings
	_streams = streams.duplicate()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _settings == null:
		_settings = SettingsStore.shared()
	for cue: String in CUES + CURRENT_CUES + SHARK_CUES + LEVEL_CUES:
		if not _streams.has(cue):
			_streams[cue] = _load_stream(SFX_DIR + cue + ".ogg")
	for cue: String in M4_CUES + M5_CUES:
		if _streams.has(cue):
			continue
		var path: String = SFX_DIR + cue + ".ogg"
		if ResourceLoader.exists(path):
			_streams[cue] = load(path) as AudioStream
		else:
			var fallback: Array = FALLBACKS[cue]
			_streams[cue] = _streams.get(str(fallback[0]))
			_fallback_pitch[cue] = float(fallback[1])
			if fallback.size() > 2:
				_fallback_db[cue] = float(fallback[2])
	if not _streams.has("music"):
		_streams["music"] = _load_stream(MUSIC_PATH)
	for index: int in TOTAL_VOICES:
		var voice: Voice = Voice.new()
		voice.player = AudioStreamPlayer.new()
		voice.player.name = "Sfx%d" % index
		voice.player.bus = BUS_SFX
		voice.player.finished.connect(_on_voice_finished.bind(voice))
		add_child(voice.player)
		_voices.append(voice)
	_music = AudioStreamPlayer.new()
	_music.name = "Music"
	_music.bus = BUS_MUSIC
	_music.stream = _streams["music"]
	add_child(_music)
	_settings.changed.connect(_on_setting_changed)
	_apply_sound()
	AudioServer.set_bus_mute(AudioServer.get_bus_index(BUS_MUSIC), not _settings.music)
	_start_music_soon()


## The music starts MUSIC_START_FRAMES frames after launch, on the menu, not
## in `_ready`: Godot 4.6.3 reports a playback that is still listed in the
## audio server when the engine shuts down as leaked at exit, and the
## one-frame smoke check (`--quit`) would end with the track just started.
func _start_music_soon() -> void:
	for _frame: int in MUSIC_START_FRAMES:
		await get_tree().process_frame
	if is_inside_tree():
		_apply_music()


## On the way out (the app quits, a test frees a player): a fading voice and
## its tween hold each other, so they are parted here.
func _exit_tree() -> void:
	for voice: Voice in _voices:
		_kill_tween(voice)
	_voices.clear()
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()


static func _load_stream(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		push_error("AudioDirector: missing audio file %s" % path)
		return null
	return load(path) as AudioStream


# --- Effects -----------------------------------------------------------------

## Plays `cue` at `pitch` (pitch_scale). `size` is the merge size (the same
## size twice in one frame plays once). Returns true when a voice started.
## Gated by the Sound switch: with Sound off nothing starts.
func play_cue(cue: String, pitch: float = 1.0, size: int = 0) -> bool:
	if not _settings.sound:
		return false
	var stream: AudioStream = _streams.get(cue) as AudioStream
	if stream == null:
		return false
	_reap()
	if cue == CUE_BOOK_UNLOCK and _whale_sounding():
		_book_unlock_waiting = true
		return false
	if cue == CUE_MERGE:
		var frame: String = "%d:%d" % [Engine.get_process_frames(), Engine.get_physics_frames()]
		if frame != _merge_frame:
			_merge_frame = frame
			_merge_sizes.clear()
		if _merge_sizes.has(size):
			return false
	var same: Array[Voice] = _active_voices(cue)
	if same.size() >= int(VOICE_LIMITS.get(cue, 1)):
		_fade_out(_oldest(same), STEAL_FADE_S)
	var voice: Voice = _free_voice()
	if voice == null:
		return false
	_start(voice, cue, stream, pitch * float(_fallback_pitch.get(cue, 1.0)), size)
	if cue == CUE_MERGE:
		_merge_sizes.append(size)
	return true


func play_ui_tap() -> void:
	play_cue(CUE_UI_TAP)


## Going to the menu or into a new game: every game effect still playing (a
## pulse, a timer tick, the tail of a whale chord) fades out over MENU_FADE_S.
## UI cues and the music are not touched. A waiting `book_unlock` is dropped.
func stop_game_effects() -> void:
	_book_unlock_waiting = false
	for voice: Voice in _voices:
		if voice.active and not UI_CUES.has(voice.cue) and not M4_UI_CUES.has(voice.cue):
			_fade_out(voice, MENU_FADE_S)


## Stops every voice of `cue` with a fade of `seconds` (default the 30 ms of
## MENU_FADE_S). The stop rules of `current_gust` (m3-audio-spec 3.2: Pause,
## Levels, the level fail, Restart, the whale celebration, the goal met) and
## of a `current_warn` the whale cancels (section 6).
func stop_cue(cue: String, seconds: float = MENU_FADE_S) -> void:
	for voice: Voice in _voices:
		if voice.active and voice.cue == cue:
			_fade_out(voice, seconds)


func _start(voice: Voice, cue: String, stream: AudioStream, pitch: float, size: int) -> void:
	_kill_tween(voice)
	voice.player.stop()
	voice.player.stream = stream
	voice.player.pitch_scale = pitch
	voice.player.volume_db = float(_fallback_db.get(cue, 0.0))
	voice.cue = cue
	voice.size = size
	_order += 1
	voice.order = _order
	voice.active = true
	voice.fading = false
	voice.player.play()
	_started[cue] = int(_started.get(cue, 0)) + 1
	if DUCK_CUES.has(cue):
		_update_duck()


## A free player; else one that is only fading (cut now); else the oldest of
## the cues taken first; else the oldest cue that may be taken at all.
func _free_voice() -> Voice:
	for voice: Voice in _voices:
		if voice.is_free():
			return voice
	for voice: Voice in _voices:
		if voice.fading:
			_release(voice)
			return voice
	var candidates: Array[Voice] = []
	for voice: Voice in _voices:
		if TAKEN_FIRST.has(voice.cue):
			candidates.append(voice)
	if candidates.is_empty():
		for voice: Voice in _voices:
			if not NEVER_TAKEN.has(voice.cue):
				candidates.append(voice)
	if candidates.is_empty():
		return null
	var taken: Voice = _oldest(candidates)
	_release(taken)
	return taken


func _fade_out(voice: Voice, seconds: float) -> void:
	if voice == null or not voice.active:
		return
	voice.active = false
	voice.fading = true
	_kill_tween(voice)
	var tween: Tween = create_tween()
	voice.tween = tween
	tween.tween_property(voice.player, "volume_db", SILENT_DB, seconds)
	tween.tween_callback(_release.bind(voice))
	if DUCK_CUES.has(voice.cue):
		_update_duck()


## Stops the voice at once and frees its player.
func _release(voice: Voice) -> void:
	_kill_tween(voice)
	var was_duck: bool = DUCK_CUES.has(voice.cue)
	voice.player.stop()
	voice.player.volume_db = 0.0
	voice.active = false
	voice.fading = false
	if was_duck:
		_update_duck()
	if voice.cue == CUE_WHALE and _book_unlock_waiting and not _whale_sounding():
		# Deferred: a release can happen inside `play_cue` (a fading voice is
		# taken), which must finish before another cue starts.
		_play_waiting_book_unlock.call_deferred()


## The `book_unlock` that waited for the whale chord, once it has stopped.
func _play_waiting_book_unlock() -> void:
	if not _book_unlock_waiting or not is_inside_tree() or _whale_sounding():
		return
	_book_unlock_waiting = false
	play_cue(CUE_BOOK_UNLOCK)


## A `whale_chord` voice is playing or still fading out.
func _whale_sounding() -> bool:
	for voice: Voice in _voices:
		if voice.cue == CUE_WHALE and (voice.active or voice.fading) and voice.player.playing:
			return true
	return false


func _on_voice_finished(voice: Voice) -> void:
	_release(voice)


## Frees voices whose player stopped on its own without the signal reaching
## us yet (the stream ended in the mixer this frame).
func _reap() -> void:
	for voice: Voice in _voices:
		if (voice.active or voice.fading) and not voice.player.playing:
			_release(voice)


func _kill_tween(voice: Voice) -> void:
	if voice.tween != null and voice.tween.is_valid():
		voice.tween.kill()
	voice.tween = null


func _active_voices(cue: String) -> Array[Voice]:
	var result: Array[Voice] = []
	for voice: Voice in _voices:
		if voice.active and voice.cue == cue:
			result.append(voice)
	return result


static func _oldest(voices: Array[Voice]) -> Voice:
	var oldest: Voice = null
	for voice: Voice in voices:
		if oldest == null or voice.order < oldest.order:
			oldest = voice
	return oldest


# --- Music -------------------------------------------------------------------

func _apply_music() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(BUS_MUSIC), not _settings.music or _ad_mute)
	if _settings.music:
		if not _music.playing and _music.stream != null:
			_music.play()
			_music_starts += 1
	else:
		_music.stop()


## Ducks the music while a duck cue plays (0.05 s attack), and lets it back
## up over 0.4 s once none does.
func _update_duck() -> void:
	var want: bool = false
	for voice: Voice in _voices:
		if voice.active and DUCK_CUES.has(voice.cue):
			want = true
			break
	if want == _ducked:
		return
	_ducked = want
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = create_tween()
	if want:
		_duck_tween.tween_property(_music, "volume_db", DUCK_DB, DUCK_ATTACK_S)
	else:
		_duck_tween.tween_property(_music, "volume_db", 0.0, DUCK_RELEASE_S)


# --- Settings ----------------------------------------------------------------

## The rewarded-ad hold (m4-design.md 6.8, m4 audio spec 6.1): from the Watch
## tap until the ad closes or fails, `Music` and `SFX` are muted on top of the
## two switches; a cue still sounding keeps playing unheard and the music runs
## on (no restart). Released, each bus is audible if and only if its switch is on.
func set_ad_mute(on: bool) -> void:
	_ad_mute = on
	AudioServer.set_bus_mute(AudioServer.get_bus_index(BUS_SFX), not _settings.sound or _ad_mute)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(BUS_MUSIC), not _settings.music or _ad_mute)


func ad_muted() -> bool:
	return _ad_mute


## True when `cue` plays its fallback file (spec 3.3, AC-23).
func uses_fallback(cue: String) -> bool:
	return _fallback_pitch.has(cue)


func _apply_sound() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(BUS_SFX), not _settings.sound or _ad_mute)
	if not _settings.sound:
		_book_unlock_waiting = false
		for voice: Voice in _voices:
			if voice.active or voice.fading:
				_release(voice)


func _on_setting_changed(key: String) -> void:
	if key == SettingsStore.KEY_SOUND:
		_apply_sound()
	elif key == SettingsStore.KEY_MUSIC:
		_apply_music()


# --- Queries (tests, QA) -----------------------------------------------------

## Effect players playing and counted against the limits (fades excluded).
func active_voice_count(cue: String = "") -> int:
	var count: int = 0
	for voice: Voice in _voices:
		if voice.active and (cue == "" or voice.cue == cue):
			count += 1
	return count


## Effect players still making sound (playing or fading out), of `cue` or all.
func sounding_voice_count(cue: String = "") -> int:
	var count: int = 0
	for voice: Voice in _voices:
		if (voice.active or voice.fading) and voice.player.playing and (cue == "" or voice.cue == cue):
			count += 1
	return count


## Pitch scales of the `cue` voices playing now, oldest first.
func active_pitches(cue: String) -> Array[float]:
	var voices: Array[Voice] = _active_voices(cue)
	voices.sort_custom(func(a: Voice, b: Voice) -> bool: return a.order < b.order)
	var result: Array[float] = []
	for voice: Voice in voices:
		result.append(voice.player.pitch_scale)
	return result


## Voices of `cue` started since launch (or the last `reset_started()`).
func started_count(cue: String) -> int:
	return int(_started.get(cue, 0))


func reset_started() -> void:
	_started.clear()


## A `book_unlock` is waiting for the whale chord to stop.
func book_unlock_waiting() -> bool:
	return _book_unlock_waiting


func stream_for(cue: String) -> AudioStream:
	return _streams.get(cue) as AudioStream


func music_player() -> AudioStreamPlayer:
	return _music


func music_playing() -> bool:
	return _music.playing


## Times the music track was started from the top since launch.
func music_starts() -> int:
	return _music_starts


func music_ducked() -> bool:
	return _ducked
