class_name SoundStub
extends RefCounted
## The game's sound calls (m1-design.md section 11, docs/audio/m1-audio-spec.md).
## Each call goes to the `Audio` autoload (`AudioDirector`), which plays the
## file with the voice limits of the spec; this front keeps the merge pitch
## table and lets tests see what fired (`last_cue`, `last_pitch`, `count()`).
## The Sound setting gates every call. The name is kept from the silent M1
## placeholder so the game and the tests keep their calls.

const CUE_DROP: String = AudioDirector.CUE_DROP
const CUE_MERGE: String = AudioDirector.CUE_MERGE
const CUE_PULSE: String = AudioDirector.CUE_PULSE
const CUE_WHALE: String = AudioDirector.CUE_WHALE
const CUE_TIDE_TURN: String = AudioDirector.CUE_TIDE_TURN
const CUE_GAME_OVER: String = AudioDirector.CUE_GAME_OVER
## Drop timer swap: a short "swoosh-pop", different from `merge` (section 11).
const CUE_DROP_SWAP: String = AudioDirector.CUE_DROP_SWAP
## Drop timer warning tick, different from the limit line's low `pulse`.
const CUE_TIMER_TICK: String = AudioDirector.CUE_TIMER_TICK
## Every UI button press (Board decision 2026-12-05); played by the UI.
const CUE_UI_TAP: String = AudioDirector.CUE_UI_TAP
## M2 (docs/audio/m2-audio-spec.md): coins gained or spent (a UI cue), the
## wave sweep, and a new Ocean Book entry (waits for the whale chord).
const CUE_COIN: String = AudioDirector.CUE_COIN
const CUE_WAVE_SWEEP: String = AudioDirector.CUE_WAVE_SWEEP
const CUE_BOOK_UNLOCK: String = AudioDirector.CUE_BOOK_UNLOCK
## M3 Ocean Current (docs/audio/m3-audio-spec.md 3.1, 3.2): the arrow appears;
## a gust starts.
const CUE_CURRENT_WARN: String = AudioDirector.CUE_CURRENT_WARN
const CUE_CURRENT_GUST: String = AudioDirector.CUE_CURRENT_GUST
## M3 hungry shark (m3-audio-spec 3.3, 3.4, 4.1): the warning starts; the
## bite. A denied visit plays `ui_tap` at SHARK_DENIED_PITCH instead.
const CUE_SHARK_WARN: String = AudioDirector.CUE_SHARK_WARN
const CUE_SHARK_GULP: String = AudioDirector.CUE_SHARK_GULP
const SHARK_DENIED_PITCH: float = 1.4

## Merge pitch (spec section 4): semitones from the reference note of the
## `merge` file for the size created, index = size - 1. One step of the C
## major pentatonic per size: shrimp (2) -10 ... turtle (6) 0 ... blue whale
## (11) +12. Size 1 is never created by a merge; it gets C an octave down.
const MERGE_SEMITONES: Array[float] = [-12.0, -10.0, -8.0, -5.0, -3.0, 0.0, 2.0, 4.0, 7.0, 9.0, 12.0]
## Semitones added to every row when the file's note is off the reference.
## The file is C6, the reference note (Board decision 2026-12-05).
const MERGE_BASE_OFFSET_ST: float = 0.0

var last_cue: String = ""
var last_pitch: float = 1.0
var _settings: SettingsStore
var _counts: Dictionary = {}
var _stops: Dictionary = {}
var _director: AudioDirector


## `director` defaults to the `Audio` autoload; without one (a bare test
## tree) the calls are only recorded.
func _init(settings: SettingsStore, director: AudioDirector = null) -> void:
	_settings = settings
	_director = director
	if _director == null:
		var tree: SceneTree = Engine.get_main_loop() as SceneTree
		if tree != null and tree.root != null:
			_director = tree.root.get_node_or_null("Audio") as AudioDirector


func play(cue: String, pitch: float = 1.0) -> void:
	_play(cue, pitch, 0)


## Merge sound: the pitch rises with the size created along the table above.
## `max_size` is the largest size; sizes past the table use its ends.
func play_merge(size: int, max_size: int) -> void:
	_play(CUE_MERGE, merge_pitch(mini(size, max_size)), size)


## `pitch_scale` for a merge that creates `size` (2^(st / 12)).
static func merge_pitch(size: int) -> float:
	var index: int = clampi(size - 1, 0, MERGE_SEMITONES.size() - 1)
	return pow(2.0, (MERGE_SEMITONES[index] + MERGE_BASE_OFFSET_ST) / 12.0)


## Going to the menu or into a new game: the game effects still playing fade
## out within 30 ms; the music and UI taps go on (spec section 6).
func stop_game_effects() -> void:
	if _director != null and is_instance_valid(_director):
		_director.stop_game_effects()


## Stops `cue` now with the 30 ms fade (the `current_gust` stop rules).
func stop(cue: String) -> void:
	_stops[cue] = int(_stops.get(cue, 0)) + 1
	if _director != null and is_instance_valid(_director):
		_director.stop_cue(cue)


## How often `stop(cue)` was called since the last `reset_counts()` (tests).
func stop_count(cue: String) -> int:
	return int(_stops.get(cue, 0))


## True while a voice of `cue` still sounds (playing or fading out). The game
## holds the book unlock toast and its `book_unlock` while `whale_chord`
## sounds (m2-audio-spec 3.3). False without a director.
func is_sounding(cue: String) -> bool:
	if _director == null or not is_instance_valid(_director):
		return false
	return _director.sounding_voice_count(cue) > 0


## How often `cue` played since the last `reset_counts()` (for tests).
func count(cue: String) -> int:
	return int(_counts.get(cue, 0))


func reset_counts() -> void:
	_counts.clear()
	_stops.clear()
	last_cue = ""


func _play(cue: String, pitch: float, size: int) -> void:
	if not _settings.sound:
		return
	last_cue = cue
	last_pitch = pitch
	_counts[cue] = int(_counts.get(cue, 0)) + 1
	if _director != null and is_instance_valid(_director):
		_director.play_cue(cue, pitch, size)
