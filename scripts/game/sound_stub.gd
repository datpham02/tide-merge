class_name SoundStub
extends RefCounted
## Silent placeholder for the M1 sounds (section 11). The calls are in place
## with their pitch and timing so the audio task only swaps the body. The
## Sound setting gates every call; `last_cue` and `count()` let tests see
## what fired.

const CUE_DROP: String = "drop"
const CUE_MERGE: String = "merge"
const CUE_PULSE: String = "pulse"
const CUE_WHALE: String = "whale_chord"
const CUE_TIDE_TURN: String = "tide_turn"
const CUE_GAME_OVER: String = "game_over"
## Drop timer swap: a short "swoosh-pop", different from `merge` (section 11).
const CUE_DROP_SWAP: String = "drop_swap"
## Drop timer warning tick, different from the limit line's low `pulse`.
const CUE_TIMER_TICK: String = "timer_tick"

var last_cue: String = ""
var last_pitch: float = 1.0
var _settings: SettingsStore
var _counts: Dictionary = {}


func _init(settings: SettingsStore) -> void:
	_settings = settings


func play(cue: String, pitch: float = 1.0) -> void:
	if not _settings.sound:
		return
	last_cue = cue
	last_pitch = pitch
	_counts[cue] = int(_counts.get(cue, 0)) + 1


## Merge sound pitch rises with the size created.
func play_merge(size: int, max_size: int) -> void:
	var fraction: float = float(size - 1) / float(maxi(1, max_size - 1))
	play(CUE_MERGE, 1.0 + fraction)


## How often `cue` played since the last `reset_counts()` (for tests).
func count(cue: String) -> int:
	return int(_counts.get(cue, 0))


func reset_counts() -> void:
	_counts.clear()
	last_cue = ""
