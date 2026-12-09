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
## M3 level win (m3-audio-spec 3.5, 4.2 to 4.4): `level_clear` at 1.0 when the
## goal is met; the win overlay's stars play `coin` at STAR_PITCHES by the
## order they fill in; a tier clear plays `level_clear` at TIER_CLEAR_PITCH,
## then `book_unlock` TIER_BOOK_DELAY_S later.
const CUE_LEVEL_CLEAR: String = AudioDirector.CUE_LEVEL_CLEAR
const STAR_PITCHES: Array[float] = [1.0, 1.25, 1.5]
const TIER_CLEAR_PITCH: float = 1.15
const TIER_BOOK_DELAY_S: float = 0.25
## M4 (docs/audio/m4-audio-spec.md 3): the first pop of a granted revive plays
## `revive` (with `drop_swap` once); a decor item placed in the aquarium plays
## `decor_place` (1.0, or DECOR_DROP_PITCH at the end of a drag).
const CUE_REVIVE: String = AudioDirector.CUE_REVIVE
const CUE_DECOR_PLACE: String = AudioDirector.CUE_DECOR_PLACE
const DECOR_DROP_PITCH: float = 0.9
## M5 (m5-design.md 8.3): the bloom glow appears; a merge during a bloom (the
## game plays it at most once per BLOOM_MERGE_MIN_GAP_S); the slack telegraph.
const CUE_BLOOM_WARN: String = AudioDirector.CUE_BLOOM_WARN
const CUE_BLOOM_MERGE: String = AudioDirector.CUE_BLOOM_MERGE
const CUE_SLACK_WARN: String = AudioDirector.CUE_SLACK_WARN
const BLOOM_MERGE_MIN_GAP_S: float = 0.1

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
## Raised by `stop_game_effects()`: a tier clear's `book_unlock` still waiting
## for its 0.25 s is dropped when the player leaves.
var _tier_token: int = 0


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


## The win overlay's star cue (m3-audio-spec 4.2): the `order`-th star filled
## in the animation (0, 1, 2) plays `coin` at 1.0, 1.25 or 1.5; past the
## table it uses the last pitch.
func play_star(order: int) -> void:
	play(CUE_COIN, STAR_PITCHES[clampi(order, 0, STAR_PITCHES.size() - 1)])


## The tier clear (m3-audio-spec 4.4, M3-AC-61): `level_clear` at 1.15 now,
## `book_unlock` at 1.0 TIER_BOOK_DELAY_S later (dropped if the game effects
## are stopped first: the player left).
func play_tier_clear() -> void:
	play(CUE_LEVEL_CLEAR, TIER_CLEAR_PITCH)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		play(CUE_BOOK_UNLOCK)
		return
	_tier_token += 1
	var token: int = _tier_token
	tree.create_timer(TIER_BOOK_DELAY_S).timeout.connect(func() -> void:
		if token == _tier_token:
			play(CUE_BOOK_UNLOCK))


## Going to the menu or into a new game: the game effects still playing fade
## out within 30 ms; the music and UI taps go on (spec section 6).
func stop_game_effects() -> void:
	_tier_token += 1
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
