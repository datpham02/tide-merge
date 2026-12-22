extends TestCase
## The Ocean Current on screen and its sound (SOU-163 round 2; m3-design.md
## 4.2, 7.4, 8.1, 13 M3-AC-25 and 34; docs/audio/m3-audio-spec.md 3.1, 3.2,
## 6): the arrow band's place, chevron count and direction, its pulse in the
## warning, solid gust and 0.3 s fade; no touch capture; Reduce Motion; the
## stream streaks; the two cues, their files and the `current_gust` stop
## rules (Pause, the whale). Every wait is bounded.

const GAME_SCENE: String = "res://scenes/game/game.tscn"
const VIEW_SCENE: String = "res://scenes/game/current_view.tscn"
const SFX_DIR: String = "res://assets/audio/sfx/"
const MAX_FRAMES: int = 600
## The view is stepped in this many seconds per call in the pure tests.
const STEP_S: float = 0.01

var _progress_path: String = "user://test_current_view_progress_%d.cfg" % OS.get_process_id()
var _log_path: String = "user://test_current_view_log_%d.csv" % OS.get_process_id()
var _best_path: String = "user://test_current_view_best_%d.cfg" % OS.get_process_id()
var _real_economy: Economy = null


# --- Helpers -----------------------------------------------------------------

func _near(actual: float, expected: float, slack: float) -> bool:
	return absf(actual - expected) <= slack


## A view on its own at the base 1080 x 1920 layout (or `viewport`), with its
## own clock stopped so the test steps it.
func _view(viewport: Vector2 = Vector2(1080.0, 1920.0)) -> CurrentView:
	var view: CurrentView = (load(VIEW_SCENE) as PackedScene).instantiate() as CurrentView
	tree().root.add_child(view)
	view.set_process(false)
	var balance: Balance = Balance.load_default()
	view.setup(PoolLayout.new(balance, viewport), balance)
	return view


func _free_view(view: CurrentView) -> void:
	tree().root.remove_child(view)
	view.free()


func _advance(view: CurrentView, seconds: float) -> void:
	var left: float = seconds
	while left > 0.0000001:
		var step: float = minf(STEP_S, left)
		view.advance(step)
		left -= step


func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress_path + suffix))
	for path: String in [_log_path, _best_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _wait_until(condition: Callable, limit: int = MAX_FRAMES) -> int:
	var frames: int = 0
	while frames < limit and not condition.call():
		await step_physics(1)
		frames += 1
	return frames


func _economy() -> Economy:
	_remove_files()
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
	store.starter_granted = true
	for kind: String in ProgressStore.POWER_UPS:
		store.power_ups[kind] = 0
	for index: int in store.size_count():
		store.book_dates[index] = "2026-12-01"
		store.book_seen[index] = true
	store.save()
	return Economy.new(store, balance)


func _boot() -> Node2D:
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	var game: Node2D = (load(GAME_SCENE) as PackedScene).instantiate() as Node2D
	game.set("autostart", false)
	tree().root.add_child(game)
	game.playtest_log = PlaytestLog.new(_log_path)
	game.score.path = _best_path
	game.score.load_best()
	_real_economy = game.power_ups.economy
	game.power_ups.economy = _economy()
	await step_physics(1)
	return game


func _start_level(game: Node2D, id: String) -> bool:
	if not game.prepare_level(id):
		return false
	game.begin_play()
	await step_physics(1)
	return true


func _shut_down(game: Node2D) -> void:
	await step_physics(2)
	tree().paused = false
	game._set_lateral(0.0)
	if game.get_parent() != null:
		game.get_parent().remove_child(game)
	game.power_ups.new_game()
	game.power_ups.economy = _real_economy
	game.free()
	SettingsStore.shared().set_variant(SettingsStore.VARIANT_NONE)
	_remove_files()


func _clear_pool(game: Node2D) -> void:
	for piece: Piece in game._pool_pieces():
		game._remove_piece(piece)


## The opening pieces dropped with real taps, each removed at once.
func _drop_opening(game: Node2D) -> void:
	var layout: PoolLayout = game.layout
	for _index: int in game.balance.get_int_array("opening_sequence").size():
		await _wait_until(func() -> bool: return game._held != null, 120)
		game.pointer_pressed(Vector2(layout.units_to_x(50.0), layout.floor_y - 1.0), 0)
		game.pointer_released(0)
		_clear_pool(game)
		game._cooldown = 0.0
	await _wait_until(func() -> bool: return game._held != null, 120)


## Every Control of `node` and below, `node` included.
func _controls(node: Node) -> Array[Control]:
	var result: Array[Control] = []
	if node is Control:
		result.append(node as Control)
	for child: Node in node.get_children():
		result.append_array(_controls(child))
	return result


## A director with silent streams of `seconds` for every cue and its own
## store with Sound on (as `test_audio.gd` builds one).
func _director(seconds: float = 3.0) -> AudioDirector:
	await tree().process_frame
	var store: SettingsStore = SettingsStore.new()
	store.path = unique_user_path("test_current_view_settings.cfg")
	var streams: Dictionary = {"music": _silent(4.0)}
	for cue: String in AudioDirector.CUES + AudioDirector.CURRENT_CUES:
		streams[cue] = _silent(seconds)
	var director: AudioDirector = AudioDirector.new()
	director.setup(store, streams)
	tree().root.add_child(director)
	for _frame: int in AudioDirector.MUSIC_START_FRAMES + 1:
		await tree().process_frame
	return director


func _free_director(director: AudioDirector) -> void:
	tree().root.remove_child(director)
	director.free()
	var shared: SettingsStore = SettingsStore.shared()
	AudioServer.set_bus_mute(AudioServer.get_bus_index(AudioDirector.BUS_SFX), not shared.sound)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(AudioDirector.BUS_MUSIC), not shared.music)


static func _silent(seconds: float) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 44100
	wav.stereo = false
	var data: PackedByteArray = PackedByteArray()
	data.resize(int(seconds * 44100.0) * 2)
	wav.data = data
	return wav


# --- The arrow band ----------------------------------------------------------

## 7.4: across the pool width, y 380 to 550 at 1920, scaled with the layout.
func test_band_place_and_scale() -> bool:
	var balance: Balance = Balance.load_default()
	var view: CurrentView = _view()
	var layout: PoolLayout = PoolLayout.new(balance, Vector2(1080.0, 1920.0))
	var band: Rect2 = view.band_rect()
	assert_true(_near(band.position.y, 380.0, 0.5), "band top at y 380 (got %.2f)" % band.position.y)
	assert_true(_near(band.end.y, 550.0, 0.5), "band bottom at y 550 (got %.2f)" % band.end.y)
	assert_true(_near(band.position.x, layout.left_x, 0.5) and _near(band.end.x, layout.right_x, 0.5), "across the pool width")
	assert_true(_near(band.get_center().x, layout.centre_x, 0.5), "centred on the pool")
	_free_view(view)
	var half: CurrentView = _view(Vector2(540.0, 960.0))
	var small: Rect2 = half.band_rect()
	assert_true(_near(small.position.y, 190.0, 0.5) and _near(small.end.y, 275.0, 0.5), "half size: y 190 to 275 (got %s)" % small)
	_free_view(half)
	return true


## M3-AC-25 (picture): the arrow shows with the level's chevron count and
## direction in the warning; 1 to 3 chevrons, flipped for the left.
func test_warning_chevrons_and_direction() -> bool:
	var view: CurrentView = _view()
	assert_true(not view.is_arrow_visible(), "hidden at rest")
	assert_eq(view.chevron_count(), 0, "no chevron at rest")
	for strength: int in [1, 2, 3]:
		for direction: int in [1, -1]:
			view.show_warning(direction, strength, 2.0)
			_advance(view, 0.3)
			assert_true(view.is_arrow_visible(), "visible in the warning (%d, %d)" % [direction, strength])
			assert_eq(view.chevron_count(), strength, "%d chevrons" % strength)
			assert_eq(view.arrow_direction(), direction, "points %d" % direction)
			var rects: Array[Rect2] = view.chevron_rects_local()
			assert_eq(rects.size(), strength, "%d chevron rects" % strength)
			for rect: Rect2 in rects:
				assert_true(_near(rect.size.y, 128.0, 0.5), "a chevron is 128 px at 1920, as in round 2 (got %.1f)" % rect.size.y)
				assert_true(absf(rect.position.y) <= view.band_rect().size.y * 0.5 + 0.5, "inside the band's height")
			if strength > 1:
				assert_true(_near(rects[1].position.x - rects[0].position.x, 96.0, 0.5), "96 px apart")
			view.clear()
	_free_view(view)
	return true


## 7.4: pulses at 2 Hz in the warning, solid in the gust, fades out in 0.3 s
## and is gone after.
func test_pulse_solid_fade_and_gone() -> bool:
	var view: CurrentView = _view()
	view.show_warning(1, 2, 2.0)
	assert_true(view.arrow_alpha() < 0.05, "fades in from nothing")
	_advance(view, 0.5)
	var peak: float = view.arrow_alpha()
	_advance(view, 0.25)
	var low: float = view.arrow_alpha()
	_advance(view, 0.25)
	var peak_again: float = view.arrow_alpha()
	assert_true(_near(peak, 1.0, 0.02), "pulse peak at 0.5 s (got %.3f)" % peak)
	assert_true(_near(low, CurrentView.PULSE_LOW, 0.02), "pulse low at 0.75 s (got %.3f)" % low)
	assert_true(_near(peak_again, 1.0, 0.02), "peak again at 1.0 s: 2 Hz (got %.3f)" % peak_again)
	_advance(view, 0.875)
	view.show_gust(1, 2)
	var gust_alphas: Array[float] = []
	for _index: int in 20:
		_advance(view, 0.1)
		gust_alphas.append(view.arrow_alpha())
	assert_true(gust_alphas.min() > 0.999, "solid in the gust (min %.3f)" % gust_alphas.min())
	assert_eq(view.chevron_count(), 2, "the chevrons stay in the gust")
	view.end_gust()
	_advance(view, 0.15)
	assert_true(_near(view.arrow_alpha(), 0.5, 0.06), "half way through the fade at 0.15 s (got %.3f)" % view.arrow_alpha())
	_advance(view, 0.16)
	assert_true(not view.is_arrow_visible(), "gone after 0.3 s")
	assert_eq(view.chevron_count(), 0, "no chevron after")
	assert_eq(view.phase(), CurrentView.Phase.HIDDEN, "hidden after")
	_free_view(view)
	return true


## 7.4: the band never catches a touch: every Control of the view ignores the
## mouse, also in the game scene.
func test_never_catches_touches() -> bool:
	var view: CurrentView = _view()
	for control: Control in _controls(view):
		assert_eq(control.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s ignores touches" % control.name)
	_free_view(view)
	var game: Node2D = await _boot()
	var in_game: CurrentView = game.current_view
	assert_not_null(in_game, "the game has a current view")
	if in_game != null:
		for control: Control in _controls(in_game):
			assert_eq(control.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s ignores touches in the game" % control.name)
		var world: Node = game.get_node("World")
		assert_true(in_game.get_parent() == world, "drawn in the world, under the UI layer and its power-up fan")
		assert_true(in_game.get_index() < game.get_node("World/Pieces").get_index(), "the streaks are under the pieces")
	await _shut_down(game)
	return true


# --- Streaks and Reduce Motion -----------------------------------------------

## 8.1: streaks drift the push direction during the gust, at most
## `current_streak_max` alive, none outside a gust.
func test_streaks_in_the_gust() -> bool:
	var balance: Balance = Balance.load_default()
	var cap: int = balance.get_int("current_streak_max")
	var view: CurrentView = _view()
	view.show_warning(-1, 1, 2.0)
	_advance(view, 2.0)
	assert_eq(view.streak_count(), 0, "no streaks in the warning")
	view.show_gust(-1, 1)
	var most: int = 0
	for _index: int in 200:
		view.advance(STEP_S)
		most = maxi(most, view.streak_count())
	assert_true(most > 0, "streaks in the gust")
	assert_true(most <= cap, "at most %d alive (got %d)" % [cap, most])
	var before: Array[Vector2] = view.streak_positions()
	view.advance(0.05)
	var after: Array[Vector2] = view.streak_positions()
	if not before.is_empty() and not after.is_empty():
		# Ageing removes from the front; the newest kept streak is compared.
		var last: Vector2 = before[before.size() - 1]
		var moved: bool = false
		for point: Vector2 in after:
			if _near(point.y, last.y, 0.001):
				moved = point.x < last.x
		assert_true(moved, "a streak drifts left with a left push")
	view.end_gust()
	_advance(view, CurrentView.STREAK_LIFE_S + 0.05)
	assert_eq(view.streak_count(), 0, "the streaks die out after the gust")
	_free_view(view)
	return true


## Round 3: the wash is clearly visible (twice round 2's 0.12) in the warning
## and the gust, it does not pulse with the arrow, and its stripes move with
## the push; it fades with the arrow and is gone after.
func test_wash_visible_and_moving() -> bool:
	assert_true(CurrentView.BAND_TINT.a >= 0.24 - 0.001, "wash opacity about twice 0.12 (got %.2f)" % CurrentView.BAND_TINT.a)
	var view: CurrentView = _view()
	view.show_warning(1, 1, 2.0)
	_advance(view, 0.75)
	assert_true(_near(view.wash_alpha(), 1.0, 0.001), "the wash is full in the warning, also at the pulse low (got %.3f)" % view.wash_alpha())
	assert_true(view.arrow_alpha() < 0.6, "while the arrow is at its pulse low")
	var offset: float = view._wash_offset
	_advance(view, 0.1)
	assert_true(not _near(view._wash_offset, offset, 0.001), "the wash moves")
	view.show_gust(1, 1)
	_advance(view, 1.0)
	assert_true(_near(view.wash_alpha(), 1.0, 0.001), "the wash is full in the gust")
	view.end_gust()
	_advance(view, 0.15)
	assert_true(view.wash_alpha() > 0.3 and view.wash_alpha() < 0.7, "it fades with the arrow (got %.3f)" % view.wash_alpha())
	_advance(view, 0.2)
	assert_eq(view.wash_alpha(), 0.0, "gone after")
	view.reduce_motion = true
	view.show_warning(1, 1, 2.0)
	offset = view._wash_offset
	_advance(view, 0.5)
	assert_true(_near(view._wash_offset, offset, 0.0001), "a still wash with Reduce Motion")
	_free_view(view)
	return true


## Round 3: a 0.2 s surge at the gust start: the band flashes (falling from 1
## to 0) and half of `current_streak_max` streaks burst in at once; none with
## Reduce Motion. The arrow itself stays solid.
func test_surge_at_gust_start() -> bool:
	var cap: int = Balance.load_default().get_int("current_streak_max")
	var view: CurrentView = _view()
	view.show_warning(1, 2, 2.0)
	_advance(view, 2.0)
	assert_eq(view.surge_level(), 0.0, "no surge in the warning")
	view.show_gust(1, 2)
	assert_true(_near(view.surge_level(), 1.0, 0.001), "the surge starts with the gust")
	assert_eq(view.streak_count(), roundi(float(cap) * CurrentView.SURGE_BURST_SHARE), "half the streaks burst in at once")
	_advance(view, 0.1)
	assert_true(_near(view.surge_level(), 0.5, 0.06), "half way at 0.1 s (got %.3f)" % view.surge_level())
	assert_true(view.arrow_alpha() > 0.999, "the arrow stays solid in the surge")
	_advance(view, 0.11)
	assert_eq(view.surge_level(), 0.0, "over after 0.2 s")
	view.clear()
	view.reduce_motion = true
	view.show_gust(1, 2)
	assert_eq(view.surge_level(), 0.0, "no surge with Reduce Motion")
	assert_eq(view.streak_count(), 0, "no burst with Reduce Motion")
	_free_view(view)
	return true


## Round 3: the streaks are longer (96-192 px at 1920, stretched along the
## push), faster (80 units/s), and spread over the whole water height.
func test_streaks_long_fast_and_spread() -> bool:
	var balance: Balance = Balance.load_default()
	var layout: PoolLayout = PoolLayout.new(balance, Vector2(1080.0, 1920.0))
	assert_eq(CurrentView.STREAK_SPEED_UNITS, 80.0, "80 units/s")
	assert_true(CurrentView.STREAK_MIN_PX >= 96.0 and CurrentView.STREAK_MAX_PX >= 192.0, "twice as long as round 2")
	assert_true(CurrentView.STREAK_HEIGHT_PX * 3.0 < CurrentView.STREAK_MIN_PX, "stretched along the push")
	var view: CurrentView = _view()
	view.show_gust(1, 1)
	_advance(view, 0.5)
	var before: Array[Vector2] = view.streak_positions()
	view.advance(0.1)
	var after: Array[Vector2] = view.streak_positions()
	var expected: float = 80.0 * layout.pixels_per_unit * 0.1
	var checked: bool = false
	for index: int in mini(before.size(), after.size()):
		for point: Vector2 in after:
			if _near(point.y, before[index].y, 0.0001):
				assert_true(_near(point.x - before[index].x, expected, 0.5), "moves %.1f px in 0.1 s (got %.1f)" % [expected, point.x - before[index].x])
				checked = true
				break
		if checked:
			break
	assert_true(checked, "a streak was followed")
	var top: float = INF
	var bottom: float = -INF
	for _index: int in 300:
		view.advance(STEP_S)
		for point: Vector2 in view.streak_positions():
			top = minf(top, point.y)
			bottom = maxf(bottom, point.y)
	var height: float = view.size.y
	assert_true(top < height * 0.15 and bottom > height * 0.85, "over the whole water height (%.0f to %.0f of %.0f)" % [top, bottom, height])
	assert_true(view.streak_alpha(0.5) <= CurrentView.STREAK_ALPHA and view.streak_alpha(0.0) == 0.0, "light: fades in from nothing")
	_free_view(view)
	return true


## M3-AC-34: with Reduce Motion the arrow and its chevrons show with a plain
## fade (no pulse) and there are no streaks.
func test_reduce_motion() -> bool:
	var view: CurrentView = _view()
	view.reduce_motion = true
	view.show_warning(1, 3, 2.0)
	_advance(view, 0.75)
	assert_true(_near(view.arrow_alpha(), 1.0, 0.001), "no pulse: solid at 0.75 s (got %.3f)" % view.arrow_alpha())
	assert_eq(view.chevron_count(), 3, "the chevrons still show")
	_advance(view, 1.25)
	view.show_gust(1, 3)
	var most: int = 0
	for _index: int in 200:
		view.advance(STEP_S)
		most = maxi(most, view.streak_count())
	assert_eq(most, 0, "no streaks with Reduce Motion")
	view.end_gust()
	_advance(view, 0.31)
	assert_true(not view.is_arrow_visible(), "a plain fade out")
	# Switched on during a gust: the live streaks go at once.
	view.reduce_motion = false
	view.show_gust(1, 1)
	_advance(view, 0.5)
	assert_true(view.streak_count() > 0, "streaks without Reduce Motion")
	view.reduce_motion = true
	assert_eq(view.streak_count(), 0, "Reduce Motion clears them")
	_free_view(view)
	return true


# --- In the game: the view and the cues --------------------------------------

## The game drives the view and the cues from the field: `current_warn` when
## the arrow appears (once, not on the pulse), `current_gust` at the gust;
## the arrow follows the level's strength and pattern and is gone after.
func test_game_arrow_and_cues() -> bool:
	var game: Node2D = await _boot()
	var view: CurrentView = game.current_view
	assert_true(await _start_level(game, "4-3"), "4-3 starts")
	await _drop_opening(game)
	game.sound.reset_counts()
	game.level_time = 9.9
	await _wait_until(func() -> bool: return game.current.is_warning(), 60)
	assert_eq(game.sound.count(SoundStub.CUE_CURRENT_WARN), 1, "current_warn when the arrow appears")
	assert_eq(view.phase(), CurrentView.Phase.WARNING, "the arrow is up")
	assert_eq(view.chevron_count(), 2, "4-3: strength 2, two chevrons")
	assert_eq(view.arrow_direction(), 1, "the first gust pushes right")
	await _wait_until(func() -> bool: return game.current.is_gusting(), 200)
	assert_eq(game.sound.count(SoundStub.CUE_CURRENT_WARN), 1, "current_warn not repeated by the pulse")
	assert_eq(game.sound.count(SoundStub.CUE_CURRENT_GUST), 1, "current_gust at the gust")
	assert_eq(view.phase(), CurrentView.Phase.GUST, "solid in the gust")
	await _wait_until(func() -> bool: return not game.current.is_gusting(), 200)
	await _wait_until(func() -> bool: return view.phase() == CurrentView.Phase.HIDDEN, 60)
	assert_true(not view.is_arrow_visible(), "gone after the gust")
	assert_eq(game.sound.stop_count(SoundStub.CUE_CURRENT_GUST), 0, "a gust that ends by itself rings out")
	# 4-3: every 18 s, so the second arrow is at 28 s.
	game.level_time = 27.9
	await _wait_until(func() -> bool: return game.current.is_warning(), 60)
	assert_eq(view.phase(), CurrentView.Phase.WARNING, "the second arrow is up")
	assert_eq(view.arrow_direction(), -1, "the second gust points left")
	await _shut_down(game)
	return true


## m3-audio-spec 3.2 item 1: `current_gust` stops at once on Pause and is not
## resumed; the arrow freezes with the game. Checked on the game's calls and
## on a real director's voices.
func test_gust_stops_on_pause() -> bool:
	var director: AudioDirector = await _director()
	var game: Node2D = await _boot()
	game.sound = SoundStub.new(director._settings, director)
	var view: CurrentView = game.current_view
	assert_true(await _start_level(game, "4-1"), "4-1 starts")
	await _drop_opening(game)
	# The level start already stopped any gust of a previous attempt.
	game.sound.reset_counts()
	game.level_time = 9.9
	await _wait_until(func() -> bool: return game.current.is_gusting(), 300)
	await step_physics(3)
	assert_eq(director.active_voice_count(AudioDirector.CUE_CURRENT_GUST), 1, "current_gust plays in the gust")
	game._set_paused(true)
	assert_eq(game.sound.stop_count(SoundStub.CUE_CURRENT_GUST), 1, "Pause stops current_gust")
	assert_eq(director.active_voice_count(AudioDirector.CUE_CURRENT_GUST), 0, "no gust voice in Pause")
	var alpha: float = view.arrow_alpha()
	var phase: CurrentView.Phase = view.phase()
	await tree().process_frame
	await tree().process_frame
	assert_eq(view.phase(), phase, "the arrow is frozen in Pause")
	assert_eq(view.arrow_alpha(), alpha, "its alpha too")
	game._set_paused(false)
	await step_physics(5)
	assert_eq(director.active_voice_count(AudioDirector.CUE_CURRENT_GUST), 0, "not resumed after Pause")
	await _shut_down(game)
	_free_director(director)
	return true


## 4.5 and m3-audio-spec 6: the whale celebration cancels the arrow (it fades
## out), the streaks and both cues.
func test_whale_cancels_arrow_and_sound() -> bool:
	var director: AudioDirector = await _director()
	var game: Node2D = await _boot()
	game.sound = SoundStub.new(director._settings, director)
	var view: CurrentView = game.current_view
	view.reduce_motion = false
	assert_true(await _start_level(game, "4-1"), "4-1 starts")
	await _drop_opening(game)
	game.sound.reset_counts()
	game.level_time = 9.9
	await _wait_until(func() -> bool: return game.current.is_warning(), 60)
	await step_physics(2)
	assert_eq(director.active_voice_count(AudioDirector.CUE_CURRENT_WARN), 1, "current_warn sounds")
	game._start_whale_clear()
	assert_eq(view.phase(), CurrentView.Phase.FADING, "the arrow fades out with the cancel")
	assert_eq(director.active_voice_count(AudioDirector.CUE_CURRENT_WARN), 0, "the whale stops current_warn")
	assert_eq(game.sound.stop_count(SoundStub.CUE_CURRENT_GUST), 1, "and current_gust")
	await _wait_until(func() -> bool: return view.phase() == CurrentView.Phase.HIDDEN, 60)
	assert_true(not view.is_arrow_visible(), "the arrow is gone")
	assert_eq(view.streak_count(), 0, "no streaks")
	await _wait_until(func() -> bool: return game.state == game.State.PLAYING, 200)
	await _shut_down(game)
	_free_director(director)
	return true


## A Restart and leaving the level clear the arrow at once; the endless game
## never shows it.
func test_restart_and_endless_clear_the_arrow() -> bool:
	var game: Node2D = await _boot()
	var view: CurrentView = game.current_view
	assert_true(await _start_level(game, "4-1"), "4-1 starts")
	await _drop_opening(game)
	game.level_time = 9.9
	await _wait_until(func() -> bool: return game.current.is_warning(), 60)
	game.sound.reset_counts()
	game.restart()
	await step_physics(1)
	assert_eq(view.phase(), CurrentView.Phase.HIDDEN, "Restart clears the arrow")
	assert_true(game.sound.stop_count(SoundStub.CUE_CURRENT_GUST) >= 1, "Restart stops current_gust")
	game.prepare_game()
	game.begin_play()
	await step_physics(1)
	await _drop_opening(game)
	game.level_time = 20.0
	await step_physics(60)
	assert_eq(view.phase(), CurrentView.Phase.HIDDEN, "no arrow in the endless game")
	assert_eq(game.sound.count(SoundStub.CUE_CURRENT_WARN), 0, "no current cue in the endless game")
	await _shut_down(game)
	return true


# --- The files ---------------------------------------------------------------

## m3-audio-spec 3.1, 3.2, 6: the two files exist, import, and are within
## their lengths; each cue has one voice on SFX.
func test_current_cue_files() -> bool:
	var lengths: Dictionary = {AudioDirector.CUE_CURRENT_WARN: 0.80, AudioDirector.CUE_CURRENT_GUST: 2.20}
	for cue: String in lengths:
		var path: String = SFX_DIR + cue + ".ogg"
		assert_true(ResourceLoader.exists(path), "%s exists" % path)
		var stream: AudioStream = load(path) as AudioStream
		assert_not_null(stream, "%s loads" % cue)
		if stream != null:
			assert_true(stream.get_length() <= float(lengths[cue]) + 0.02, "%s at most %.2f s (got %.3f)" % [cue, lengths[cue], stream.get_length()])
			assert_true(stream.get_length() >= float(lengths[cue]) - 0.1, "%s about %.2f s (got %.3f)" % [cue, lengths[cue], stream.get_length()])
		assert_eq(int(AudioDirector.VOICE_LIMITS[cue]), 1, "%s: 1 voice" % cue)
		assert_true(not AudioDirector.TAKEN_FIRST.has(cue) and not AudioDirector.DUCK_CUES.has(cue) and not AudioDirector.UI_CUES.has(cue), "%s is an ordinary game effect" % cue)
	return true


## SOU-253: every test of this file but the real-time ones runs one physics
## tick per frame, as fast as the machine runs (see TestCase.tick_per_frame_tests).
func tick_per_frame_tests() -> Array[String]:
	return [EVERY_TEST]
