extends TestCase
## docs/audio/m1-audio-spec.md section 7.B items 7, 9 to 14 and the `ui_tap`
## cue (m1-design.md section 13 item 46) on the live game and main scenes,
## through the `Audio` autoload with the delivered files. What can only be
## heard (the loop seam, the balance) is for the Board. Every wait is bounded;
## the best score and the playtest log go to test files. The player's Sound
## and Music settings are switched on for the test and put back after it.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const MAX_FRAMES: int = 400

## Per-process test files (SOU-145): every checkout shares one `user://`
## folder, so a fixed name could be written by another checkout's suite.
var _log_path: String = "user://test_audio_flow_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_audio_flow_best_%d.cfg" % OS.get_process_id()
var _sound_was: bool = true
var _music_was: bool = true


## The duck ends when the chord's real stream finishes; the pulses are counted
## at the physics tick of the loss, against cues played in process steps (see
## TestCase.real_time_tests).
func real_time_tests() -> Array[String]:
	return [
		"test_the_blue_whale_plays_merge_11_and_whale_chord_once_and_ducks_the_music",
		"test_a_pile_over_the_line_plays_pulse_every_half_second_then_game_over_once",
	]


# --- Helpers -----------------------------------------------------------------

func _audio() -> AudioDirector:
	return tree().root.get_node("Audio") as AudioDirector


func _remove_files() -> void:
	for path: String in [_log_path, _best_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _ticks(seconds: float) -> int:
	return int(ceil(seconds * physics_hz()))


func _wait_until(condition: Callable, max_frames: int = MAX_FRAMES) -> int:
	var frames: int = 0
	while frames < max_frames and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


func _wait(seconds: float) -> void:
	await tree().create_timer(seconds, true, false, true).timeout


func _switches_on() -> void:
	var store: SettingsStore = SettingsStore.shared()
	_sound_was = store.sound
	_music_was = store.music
	store.set_sound(true)
	store.set_music(true)


func _switches_back() -> void:
	SettingsStore.shared().set_sound(_sound_was)
	SettingsStore.shared().set_music(_music_was)


## The standalone game scene in `variant`, a game running.
func _boot_game(variant: String) -> Node2D:
	await tree().process_frame
	_switches_on()
	_remove_files()
	SettingsStore.shared().set_variant(variant)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	tree().root.add_child(game)
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	game._start_game()
	await step_physics(2)
	_audio().reset_started()
	return game


func _shut_down_game(game: Node2D) -> void:
	await step_physics(2)
	tree().root.remove_child(game)
	game.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_audio().stop_game_effects()
	_remove_files()
	_switches_back()


## The main scene as the app launches it, on the menu.
func _boot_main() -> Node:
	await tree().process_frame
	_switches_on()
	_remove_files()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	main.quits_app = false
	tree().root.add_child(main)
	var game: Node2D = main.get_node("Game") as Node2D
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	await step_physics(2)
	return main


func _shut_down_main(main: Node) -> void:
	await step_physics(2)
	tree().paused = false
	tree().root.remove_child(main)
	main.free()
	_audio().stop_game_effects()
	_remove_files()
	_switches_back()


func _ui(main: Node) -> UiRoot:
	return main.get_node("Ui") as UiRoot


func _game(main: Node) -> Node2D:
	return main.get_node("Game") as Node2D


func _wait_menu_ready(main: Node) -> void:
	var ui: UiRoot = _ui(main)
	await _wait_until(func() -> bool: return ui.menu_accepts_input() and not main.transitioning())


## Play pressed on the menu; returns when the first waiting piece is there.
func _press_play(main: Node) -> void:
	await _wait_menu_ready(main)
	var game: Node2D = _game(main)
	_ui(main).menu_screen.play_button().pressed.emit()
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING and game._held != null)


## A real touch through the Input singleton, in viewport coordinates.
func _touch(viewport: Viewport, at: Vector2, pressed: bool) -> void:
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.position = viewport.get_final_transform() * at
	touch.index = 0
	touch.pressed = pressed
	Input.parse_input_event(touch)
	await tree().process_frame
	await tree().process_frame


## Two equal pieces side by side on the floor around `x`, overlapping a
## little, so they merge into `size + 1` on the first physics step.
func _merge_pair(game: Node2D, size: int, radius_units: float, x: float) -> void:
	var layout: PoolLayout = game.layout
	var y: float = layout.floor_y - layout.px(radius_units)
	game._create_pool_piece(size, Vector2(x - layout.px(radius_units - 0.8), y), Vector2.ZERO)
	game._create_pool_piece(size, Vector2(x + layout.px(radius_units - 0.8), y), Vector2.ZERO)


# --- Item 7: drop and merge ---------------------------------------------------

func test_a_tap_drop_plays_drop_and_merges_play_merge_at_the_pitch_of_their_size() -> bool:
	var game: Node2D = await _boot_game(SettingsStore.VARIANT_NONE)
	var audio: AudioDirector = _audio()
	game.pointer_pressed(Vector2(game.layout.left_x + game.layout.px(10.0), game.layout.drop_y))
	game.pointer_released()
	assert_eq(audio.started_count(AudioDirector.CUE_DROP), 1, "a tap drop plays drop")
	assert_eq(audio.started_count(AudioDirector.CUE_MERGE), 0, "a drop is not a merge")
	var width: float = game.layout.right_x - game.layout.left_x
	for case: Array in [[1, 4.5, 2, 0.561, 0.35], [5, 11.5, 6, 1.0, 0.7]]:
		var merges: int = game.merges
		audio.reset_started()
		_merge_pair(game, case[0], case[1], game.layout.left_x + width * float(case[4]))
		await _wait_until(func() -> bool: return game.merges > merges)
		assert_eq(audio.started_count(AudioDirector.CUE_MERGE), 1, "a merge into size %d plays merge once" % case[2])
		var expected: float = case[3]
		assert_true(absf(game.sound.last_pitch / expected - 1.0) <= 0.01, "size %d plays at pitch_scale %.3f (got %.4f)" % [case[2], expected, game.sound.last_pitch])
		await step_physics(_ticks(0.5))
	await _shut_down_game(game)
	return true


# --- Item 9: pulse, then game_over ------------------------------------------------

func test_a_pile_over_the_line_plays_pulse_every_half_second_then_game_over_once() -> bool:
	var game: Node2D = await _boot_game(SettingsStore.VARIANT_NONE)
	var audio: AudioDirector = _audio()
	var piece: Piece = game._create_pool_piece(1, Vector2(game.layout.centre_x, game.layout.height_to_y(120.0)), Vector2.ZERO)
	piece.freeze = true
	await step_physics(_ticks(0.4))
	assert_eq(audio.started_count(AudioDirector.CUE_PULSE), 0, "no pulse before 0.5 s")
	await _wait_until(func() -> bool: return game.state != game.State.PLAYING, _ticks(2.5))
	var pulses: int = audio.started_count(AudioDirector.CUE_PULSE)
	assert_true(pulses >= 3 and pulses <= 4, "3 to 4 pulses before the loss (got %d)" % pulses)
	await _wait_until(func() -> bool: return game.state == game.State.GAME_OVER)
	assert_eq(audio.started_count(AudioDirector.CUE_GAME_OVER), 1, "then game_over once")
	assert_eq(audio.started_count(AudioDirector.CUE_PULSE), pulses, "no pulse after the loss")
	await _shut_down_game(game)
	# The pulse stops when the pile goes under the line.
	game = await _boot_game(SettingsStore.VARIANT_NONE)
	audio = _audio()
	piece = game._create_pool_piece(1, Vector2(game.layout.centre_x, game.layout.height_to_y(120.0)), Vector2.ZERO)
	piece.freeze = true
	await step_physics(_ticks(1.2))
	var before: int = audio.started_count(AudioDirector.CUE_PULSE)
	assert_true(before >= 2, "pulsing at 1.2 s (got %d)" % before)
	piece.position = Vector2(game.layout.centre_x, game.layout.height_to_y(20.0))
	await step_physics(_ticks(1.5))
	assert_eq(audio.started_count(AudioDirector.CUE_PULSE), before, "no pulse once the pile is under the line")
	assert_eq(game.state, game.State.PLAYING, "and no loss")
	await _shut_down_game(game)
	return true


# --- Item 11: tide_turn ------------------------------------------------------------

func test_tide_turn_plays_at_each_turn_in_the_tide_variant_only() -> bool:
	for variant: String in [SettingsStore.VARIANT_TIDE, SettingsStore.VARIANT_NONE, SettingsStore.VARIANT_TILT]:
		var game: Node2D = await _boot_game(variant)
		var audio: AudioDirector = _audio()
		var expected: int = 1 if variant == SettingsStore.VARIANT_TIDE else 0
		for turn_at: float in [22.5, 45.0]:
			game.tide_time = turn_at - 0.1
			await step_physics(_ticks(0.25))
			assert_eq(audio.started_count(AudioDirector.CUE_TIDE_TURN), expected, "%s: %d tide_turn at the %.1f s turn" % [variant, expected, turn_at])
			audio.reset_started()
		await step_physics(_ticks(0.3))
		assert_eq(audio.started_count(AudioDirector.CUE_TIDE_TURN), 0, "%s: none between turns" % variant)
		await _shut_down_game(game)
	return true


# --- M2 spec 7.B items 11 and 12: the wave sweep plays wave_sweep (SOU-148) ---------

## Two plankton on the floor, so a sweep has something to remove.
func _lay_plankton(game: Node2D) -> void:
	var layout: PoolLayout = game.layout
	var radius: float = game.balance.radius_units(1)
	for x_units: float in [10.0, 80.0]:
		game._create_pool_piece(1, Vector2(layout.units_to_x(x_units), layout.height_to_y(radius)), Vector2.ZERO)
	await step_physics(4)


func test_the_wave_sweep_plays_wave_sweep_never_tide_turn_and_the_tide_turn_keeps_tide_turn() -> bool:
	for variant: String in [SettingsStore.VARIANT_NONE, SettingsStore.VARIANT_TIDE]:
		var game: Node2D = await _boot_game(variant)
		var audio: AudioDirector = _audio()
		# From the full meter.
		await _lay_plankton(game)
		for _merge: int in 9:
			game.wave.record_merge()
		audio.reset_started()
		game.request_wave()
		assert_true(game.is_sweeping(), "%s: the full meter starts the sweep" % variant)
		assert_eq(audio.started_count(AudioDirector.CUE_WAVE_SWEEP), 1, "%s: the meter's sweep plays wave_sweep once" % variant)
		assert_eq(audio.started_count(AudioDirector.CUE_TIDE_TURN), 0, "%s: and no tide_turn" % variant)
		await _wait_until(func() -> bool: return not game.is_sweeping())
		# A bought Wave now.
		await _lay_plankton(game)
		audio.reset_started()
		game.start_wave_now()
		assert_true(game.is_sweeping(), "%s: Wave now starts the sweep" % variant)
		assert_eq(audio.started_count(AudioDirector.CUE_WAVE_SWEEP), 1, "%s: Wave now plays wave_sweep once" % variant)
		assert_eq(audio.started_count(AudioDirector.CUE_TIDE_TURN), 0, "%s: and no tide_turn" % variant)
		await _wait_until(func() -> bool: return not game.is_sweeping())
		# The Tide variant's turn still plays tide_turn, never wave_sweep, after the wave was used.
		audio.reset_started()
		game.tide_time = 22.4
		await step_physics(_ticks(0.25))
		var expected: int = 1 if variant == SettingsStore.VARIANT_TIDE else 0
		assert_eq(audio.started_count(AudioDirector.CUE_TIDE_TURN), expected, "%s: %d tide_turn at the turn" % [variant, expected])
		assert_eq(audio.started_count(AudioDirector.CUE_WAVE_SWEEP), 0, "%s: the turn plays no wave_sweep" % variant)
		await _shut_down_game(game)
	return true


# --- Item 12: the blue whale -------------------------------------------------------

func test_the_blue_whale_plays_merge_11_and_whale_chord_once_and_ducks_the_music() -> bool:
	var game: Node2D = await _boot_game(SettingsStore.VARIANT_NONE)
	var audio: AudioDirector = _audio()
	var music: AudioStreamPlayer = audio.music_player()
	var layout: PoolLayout = game.layout
	for index: int in 3:
		game._create_pool_piece(1, Vector2(layout.left_x + layout.px(20.0 + float(index) * 30.0), layout.drop_y), Vector2.ZERO)
	await step_physics(2)
	audio.reset_started()
	_merge_pair(game, 10, 24.3, layout.centre_x)
	await _wait_until(func() -> bool: return game.state == game.State.CELEBRATING)
	assert_eq(audio.started_count(AudioDirector.CUE_MERGE), 1, "the blue whale plays merge")
	var pitches: Array[float] = audio.active_pitches(AudioDirector.CUE_MERGE)
	assert_true(not pitches.is_empty() and absf(pitches.back() - 2.0) <= 0.02, "at size 11's pitch, 2.0 (got %s)" % [pitches])
	assert_eq(audio.started_count(AudioDirector.CUE_WHALE), 1, "and whale_chord once")
	assert_true(audio.music_ducked(), "the music ducks from the chord's start")
	var chord: AudioDirector.Voice = _active_voice(audio, AudioDirector.CUE_WHALE)
	assert_not_null(chord, "the whale chord has a voice")
	if chord == null:
		await _shut_down_game(game)
		return true
	var chord_length: float = audio.stream_for(AudioDirector.CUE_WHALE).get_length()
	assert_true(chord_length > 0.0, "the chord has a length (%.2f s)" % chord_length)
	# SOU-145: no wall clock. The chord's length is the audio's own clock: the
	# music must stay ducked for as long as the chord's player plays, and come
	# back only when that player stopped by itself at the end of its stream
	# (never cut or faded). The 0.4 s release is the release tween's own clock.
	await _wait_until(func() -> bool: return absf(music.volume_db - AudioDirector.DUCK_DB) <= 0.05, _ticks(1.0))
	assert_true(absf(music.volume_db + 6.0) <= 0.05, "6 dB lower (got %.2f)" % music.volume_db)
	var held_frames: int = 0
	var broke_early: bool = false
	while audio.music_ducked() and held_frames < _ticks(chord_length + 2.0):
		if not chord.active or chord.fading:
			broke_early = true
		await step_physics(1)
		held_frames += 1
	assert_true(not broke_early, "the music stays ducked only while the chord is playing")
	assert_true(not audio.music_ducked(), "the music comes back after the chord (%d ticks)" % held_frames)
	assert_true(not chord.active and not chord.fading and not chord.player.playing, "it comes back because the chord's player finished its %.2f s stream, not because it was stopped or faded" % chord_length)
	# The release: from the duck level back to 0 dB, linear over DUCK_RELEASE_S
	# of the tween's own elapsed time, whatever the frame rate.
	var release: Tween = audio._duck_tween
	assert_not_null(release, "a release tween runs")
	var worst: float = 0.0
	var release_frames: int = 0
	while release != null and release.is_valid() and release.is_running() and release_frames < _ticks(4.0):
		var elapsed: float = release.get_total_elapsed_time()
		var expected_db: float = AudioDirector.DUCK_DB * (1.0 - clampf(elapsed / AudioDirector.DUCK_RELEASE_S, 0.0, 1.0))
		worst = maxf(worst, absf(music.volume_db - expected_db))
		await step_physics(1)
		release_frames += 1
	assert_true(worst <= 0.05, "the release follows %.1f s of the tween's clock linearly (worst %.3f dB off)" % [AudioDirector.DUCK_RELEASE_S, worst])
	assert_true(release != null and release.get_total_elapsed_time() >= AudioDirector.DUCK_RELEASE_S - 0.001, "the release took %.1f s of game time (%.3f s)" % [AudioDirector.DUCK_RELEASE_S, release.get_total_elapsed_time() if release != null else -1.0])
	assert_true(music.volume_db > -0.01, "the music is back at 0 dB (got %.2f)" % music.volume_db)
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING)
	assert_eq(audio.started_count(AudioDirector.CUE_MERGE), 1, "the popping pieces play no merge")
	assert_eq(audio.started_count(AudioDirector.CUE_WHALE), 1, "whale_chord once")
	await _shut_down_game(game)
	return true


## The active voice playing `cue`, or null.
func _active_voice(audio: AudioDirector, cue: String) -> AudioDirector.Voice:
	for voice: AudioDirector.Voice in audio._voices:
		if voice.active and voice.cue == cue:
			return voice
	return null


# --- Item 13 and item 46: music through the flow, ui_tap -------------------------------

func test_music_is_never_restarted_by_play_restart_home_or_play_again_and_buttons_tap() -> bool:
	var main: Node = await _boot_main()
	var audio: AudioDirector = _audio()
	var ui: UiRoot = _ui(main)
	var game: Node2D = _game(main)
	var starts: int = audio.music_starts()
	assert_true(audio.music_playing(), "the music plays on the menu")
	await _wait_menu_ready(main)
	audio.reset_started()
	await _press_play(main)
	assert_eq(audio.started_count(AudioDirector.CUE_UI_TAP), 1, "Play taps")
	# A tap in the play area drops: drop, never ui_tap.
	await _touch(main.get_viewport(), Vector2(game.layout.centre_x, game.layout.drop_y + game.layout.px(30.0)), true)
	await _touch(main.get_viewport(), Vector2(game.layout.centre_x, game.layout.drop_y + game.layout.px(30.0)), false)
	assert_eq(game.drops, 1, "the touch dropped a piece")
	assert_eq(audio.started_count(AudioDirector.CUE_DROP), 1, "the drop played drop")
	assert_eq(audio.started_count(AudioDirector.CUE_UI_TAP), 1, "and no ui_tap")
	# HUD Pause, then Restart.
	ui.hud.pause_button().pressed.emit()
	assert_eq(audio.started_count(AudioDirector.CUE_UI_TAP), 2, "the HUD Pause button taps")
	await step_physics(2)
	(ui.pause_screen.get_node("%RestartButton") as Button).pressed.emit()
	assert_eq(audio.started_count(AudioDirector.CUE_UI_TAP), 3, "Restart taps")
	await step_physics(_ticks(0.3))
	assert_true(audio.music_playing() and audio.music_starts() == starts, "Restart does not restart the music")
	# Settings from Pause and its Back.
	ui.hud.pause_button().pressed.emit()
	await step_physics(2)
	(ui.pause_screen.get_node("%SettingsButton") as Button).pressed.emit()
	await step_physics(2)
	(ui.settings_screen.get_node("%BackButton") as Button).pressed.emit()
	assert_eq(audio.started_count(AudioDirector.CUE_UI_TAP), 6, "Pause, Settings and Back tap")
	# Home.
	ui.pause_screen.home_button().pressed.emit()
	await _wait_menu_ready(main)
	assert_eq(audio.started_count(AudioDirector.CUE_UI_TAP), 7, "Home taps")
	assert_true(audio.music_playing() and audio.music_starts() == starts, "Home does not restart the music")
	# Play, lose, Play again.
	await _press_play(main)
	game._start_game_over()
	await _wait_until(func() -> bool: return ui.game_over_screen.is_open())
	ui.game_over_screen.play_again_button().pressed.emit()
	assert_eq(audio.started_count(AudioDirector.CUE_UI_TAP), 9, "Play and Play again tap")
	await step_physics(_ticks(0.3))
	assert_true(audio.music_playing() and audio.music_starts() == starts, "Play and Play again do not restart the music")
	# With Sound off a button press is silent; the music goes on.
	SettingsStore.shared().set_sound(false)
	ui.hud.pause_button().pressed.emit()
	assert_eq(audio.started_count(AudioDirector.CUE_UI_TAP), 9, "Sound off: no ui_tap")
	assert_true(audio.music_playing(), "Sound off: the music still plays")
	SettingsStore.shared().set_sound(true)
	await _shut_down_main(main)
	return true


# --- Item 14: Home stops the effects ---------------------------------------------------

func test_home_stops_pulse_timer_tick_and_whale_chord_within_30_ms_and_keeps_the_music() -> bool:
	var main: Node = await _boot_main()
	var audio: AudioDirector = _audio()
	var ui: UiRoot = _ui(main)
	var game: Node2D = _game(main)
	await _press_play(main)
	var starts: int = audio.music_starts()
	game.sound.play(SoundStub.CUE_WHALE)
	game.sound.play(SoundStub.CUE_PULSE)
	game.sound.play(SoundStub.CUE_TIMER_TICK)
	assert_eq(audio.sounding_voice_count(AudioDirector.CUE_WHALE) + audio.sounding_voice_count(AudioDirector.CUE_PULSE) + audio.sounding_voice_count(AudioDirector.CUE_TIMER_TICK), 3, "three game effects playing")
	ui.hud.pause_button().pressed.emit()
	await step_physics(2)
	ui.pause_screen.home_button().pressed.emit()
	assert_eq(audio.active_voice_count(AudioDirector.CUE_WHALE) + audio.active_voice_count(AudioDirector.CUE_PULSE) + audio.active_voice_count(AudioDirector.CUE_TIMER_TICK), 0, "Home starts their fade at once")
	# The fade is MENU_FADE_S (30 ms, test_audio.gd); a timer can fire before
	# the tween steps in the same frame, so one more frame passes.
	await _wait(0.04)
	await tree().process_frame
	for cue: String in [AudioDirector.CUE_WHALE, AudioDirector.CUE_PULSE, AudioDirector.CUE_TIMER_TICK]:
		assert_eq(audio.sounding_voice_count(cue), 0, "%s stopped within 30 ms of Home (plus a frame)" % cue)
	assert_true(audio.music_playing() and audio.music_starts() == starts, "the music keeps playing")
	await _shut_down_main(main)
	return true
