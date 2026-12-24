extends TestCase
## SOU-269 local probe (not a gate): renders every screen of the font review as CPU composites
## (tests/ui_composite.gd) at three sizes and writes a text report per screen.

const Composite = preload("res://tests/ui_composite.gd")
const PHASE: String = "after"
const OUT_DIR: String = "res://.godot/sou269/"
const UI_SCENE: String = "res://scenes/ui/ui/ui.tscn"
const HUD_SCENE: String = "res://scenes/ui/hud/hud.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1440, 1920)]
const BACKGROUND: Color = Color("#0E4FA6")

var _settings_path: String = TestCase.unique_user_path("probe269_settings.cfg")
var _progress_path: String = TestCase.unique_user_path("probe269_progress.cfg")
var _ui: UiRoot = null
var _economy: Economy = null
var _original_size: Vector2i = Vector2i.ZERO
var _report: PackedStringArray = []
## Screens to render again ("" = all). A partial run writes report_ui_rerun.txt, which the
## summary reads after report_ui.txt, so its shots replace the earlier ones.
var _only: Array[String] = ["level_fail", "skins", "aquarium"]


func real_time_tests() -> Array[String]:
	return []


func _remove_files() -> void:
	for path: String in [_settings_path, _progress_path, _progress_path + ".bak", _progress_path + ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _frames(count: int) -> void:
	for _i: int in count:
		await tree().process_frame


func _settle() -> void:
	await step_physics(40)
	await _frames(3)


func _start() -> void:
	_remove_files()
	var stub: LeaderboardServiceStub = LeaderboardServiceStub.new()
	stub.set_mode(LeaderboardServiceStub.Mode.SIGNED_IN)
	LeaderboardService.set_shared(stub)
	var balance: Balance = Balance.load_default()
	_economy = Economy.new(ProgressStore.load_from(balance, _progress_path), balance)
	_economy.grant_start_inventory()
	_economy.store.coins = 12480
	for size: int in range(1, 8):
		_economy.store.book_dates[size - 1] = "2026-12-05"
		_economy.store.book_counts[size - 1] = 10 * size + 3
		_economy.store.book_seen[size - 1] = true
	# Climb cleared to 6-1 with three stars (Events open), every rule seen.
	_economy.store.unlocked = 26
	var ids: Array[String] = LevelBook.load_default().ids()
	for index: int in range(25):
		_economy.store.level_stars[ids[index]] = 7
	for rule: String in ProgressStore.RULES:
		_economy.store.rules_seen[rule] = true
	_economy.store.save()
	_ui = (load(UI_SCENE) as PackedScene).instantiate() as UiRoot
	_ui.setup(SettingsStore.load_from(_settings_path), null, _economy)
	_original_size = tree().root.size
	tree().root.add_child(_ui)
	await tree().process_frame


func _stop() -> void:
	tree().root.size = _original_size
	await tree().process_frame
	var stub: LeaderboardServiceStub = LeaderboardService.shared() as LeaderboardServiceStub
	if stub != null and stub.panel() != null:
		stub.panel().close()
	if _ui != null:
		tree().root.remove_child(_ui)
		_ui.free()
		_ui = null
	await tree().process_frame
	LeaderboardService.set_shared(null)
	_remove_files()


func _capture(name: String, root: Node, size: Vector2i) -> void:
	var c: Composite = Composite.new(size, BACKGROUND)
	c.draw_tree(root)
	var dir: String = OUT_DIR + PHASE + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var file: String = "%s_%dx%d" % [name, size.x, size.y]
	c.image.save_png(ProjectSettings.globalize_path(dir + file + ".png"))
	_report.append_array(c.report(file))


func _write_report(name: String) -> void:
	var f: FileAccess = FileAccess.open(ProjectSettings.globalize_path(OUT_DIR + PHASE + "/" + name + ".txt"), FileAccess.WRITE)
	f.store_string("\n".join(_report) + "\n")
	f.close()
	_report.clear()


class FakeHost:
	extends Node
	var eligible: bool = true

	func ad_context(_placement: String) -> Dictionary:
		return {AdOffers.CONTEXT_ELIGIBLE: eligible, AdOffers.CONTEXT_USED: 0}

	func note_ad_offer(_placement: String) -> void:
		pass

	func note_ad_tap(_placement: String) -> void:
		pass

	func end_offer_settled(_drawn: bool) -> void:
		pass

	func grant_ad_reward(_placement: String) -> bool:
		return true


class FakeGame:
	extends Node

	signal level_started(level_id: String)
	signal level_drops_changed(drops_left: int, warning: bool)
	signal level_end_window_changed(seconds_left: float, total: float)
	signal level_goal_progress(goal_type: String, value: int, target: int)
	signal level_won(level_id: String, stars: int, new_stars: int, coins: int)
	signal level_failed(level_id: String, reason: String)
	signal gift_in_next(special: int)
	signal level_assist_changed(available: bool)
	signal assist_armed_changed(armed: bool)

	var bloom: FakeEvent = FakeEvent.new()
	var slack: FakeEvent = FakeEvent.new()
	var textures: Variant = null

	func in_level_mode() -> bool:
		return true

	func tap_assist_slot() -> void:
		pass

	func power_up_targets(_kind: String) -> Array[Piece]:
		return []


class FakeEvent:
	extends RefCounted

	var enabled: bool = true
	var warning: bool = false
	var active: bool = false
	var warning_left: float = 1.0
	var effect_left: float = 6.0
	var warn_s: float = 2.0
	var duration_s: float = 10.0
	var end_warn_s: float = 1.0

	func is_warning() -> bool:
		return warning

	func is_active() -> bool:
		return active


func _ads() -> FakeHost:
	var stub: AdServiceDebugStub = AdServiceDebugStub.new()
	stub.set_mode(AdServiceDebugStub.Mode.AVAILABLE)
	AdService.set_shared(stub)
	var offers: AdOffers = AdOffers.new(stub, _economy, _economy.balance)
	offers.today_override = "2026-12-07"
	AdOffers.set_shared(offers)
	var host: FakeHost = FakeHost.new()
	tree().root.add_child(host)
	Revive.host = host
	return host


func _wanted(name: String) -> bool:
	return _only.is_empty() or _only.has(name)


func test_probe_render_ui_root_screens() -> bool:
	if not _only.is_empty() and _only.all(func(n: String) -> bool: return n == "hud" or n == "captions"):
		return true
	await _start()
	var host: FakeHost = _ads()
	for size: Vector2i in SIZES:
		tree().root.size = size
		await step_physics(4)
		_ui.show_menu(48210, false)
		await _settle()
		if _wanted("menu"):
			await _capture("menu", _ui, size)
		if _wanted("settings"):
			_ui.open_settings_from_menu()
			await _settle()
			await _capture("settings", _ui, size)
			_ui.close_settings()
			await _settle()
		if _wanted("shop"):
			_ui.open_shop_from_menu()
			await _settle()
			await _capture("shop", _ui, size)
			_ui.close_shop()
			await _settle()
		if _wanted("book"):
			_ui.open_book()
			await _settle()
			await _capture("book_list", _ui, size)
			_ui.book_screen.show_page(7)
			await _settle()
			await _capture("book_page", _ui, size)
			_ui.close_book()
			await _settle()
		if _wanted("aquarium"):
			_ui.open_aquarium()
			await _settle()
			await _capture("aquarium", _ui, size)
			_ui.close_aquarium()
			await _settle()
		if _wanted("skins"):
			_ui.open_skins()
			await _settle()
			await _capture("skins", _ui, size)
			_ui.close_skins()
			await _settle()
		if _wanted("ranking"):
			_ui.open_ranking()
			await _settle()
			await step_physics(60)
			await _capture("ranking", _ui, size)
			_ui.close_ranking()
			await _settle()
		if _wanted("levels"):
			_ui.open_levels()
			await _settle()
			await _capture("levels", _ui, size)
			_ui.level_map_screen.show_tab(LevelMapScreen.Tab.EVENTS)
			await _settle()
			await _capture("events", _ui, size)
			_ui.level_map_screen.show_tab(LevelMapScreen.Tab.CLIMB)
			await _settle()
			_ui.open_level_card("5-4")
			await _settle()
			await _capture("start_card", _ui, size)
			_ui.close_level_card()
			_ui.close_levels()
			await _settle()
		_ui.hide_menu_for_play()
		await _settle()
		if _wanted("pause"):
			_ui.pause_screen.open()
			await _settle()
			await _capture("pause", _ui, size)
			_ui.pause_screen.close()
			await _settle()
		if _wanted("game_over"):
			_ui.game_over_screen.show_result(48210, 48210, 9, true)
			_ui.game_over_screen.show_coins(64, 2450, false)
			_ui.game_over_screen.show_book_unlocks([1, 2, 3, 4, 5, 6, 7] as Array[int], 140)
			await _settle()
			await _capture("game_over", _ui, size)
			_ui.game_over_screen.close()
			await _settle()
		if _wanted("level_win"):
			_ui.level_win_screen.show_win("3-5", 7, 7, 85, 40, 7, 2495)
			_ui.level_win_screen.show_book_unlocks([4] as Array[int], 20)
			await _settle()
			_ui.level_win_screen.skip()
			await _settle()
			await _capture("level_win", _ui, size)
			_ui.level_win_screen.close()
			await _settle()
		if _wanted("level_fail"):
			_ui.level_fail_screen.show_fail("out_of_drops", "score", 410, 460)
			await _settle()
			await _capture("level_fail", _ui, size)
			_ui.level_fail_screen.close()
			await _settle()
	Revive.host = null
	AdService.set_shared(null)
	AdOffers.set_shared(null)
	host.queue_free()
	await _stop()
	_write_report("report_ui" if _only.is_empty() else "report_ui_rerun")
	return true


func _machine() -> PowerUps:
	var balance: Balance = Balance.load_default()
	var store: ProgressStore = ProgressStore.load_from(balance, _progress_path)
	store.starter_granted = true
	store.power_ups[PowerUps.POP] = 2
	store.power_ups[PowerUps.SHRINK] = 1
	store.power_ups[PowerUps.WAVE] = 3
	store.save()
	var machine: PowerUps = PowerUps.new(balance, Economy.new(store, balance), WaveMeter.new(balance))
	machine.set_enabled(true)
	return machine


func test_probe_render_hud_and_captions() -> bool:
	_remove_files()
	_original_size = tree().root.size
	for size: Vector2i in SIZES:
		if not (_wanted("hud") or _wanted("captions")):
			break
		tree().root.size = size
		await _frames(3)
		var hud: HudScreen = (load(HUD_SCENE) as PackedScene).instantiate() as HudScreen
		tree().root.add_child(hud)
		hud.bind_power_ups(_machine())
		await _frames(3)
		hud.on_score_changed(1234567, 48210)
		hud.on_next_changed(3)
		await step_physics(30)
		await _capture("hud_endless", hud, size)
		hud.open_fan()
		await step_physics(30)
		await _capture("hud_endless_fan", hud, size)
		hud.close_fan()
		var game: FakeGame = FakeGame.new()
		tree().root.add_child(game)
		hud.bind_game(game)
		hud.on_level_started("3-5")
		hud.on_level_goal_progress("score", 410, 460)
		hud.on_level_drops_changed(12, false)
		hud.on_score_changed(410, 0)
		game.bloom.warning = true
		game.slack.active = true
		await step_physics(30)
		await _capture("hud_level", hud, size)
		hud.clear_toast()
		hud.bind_game(null)
		tree().root.remove_child(hud)
		hud.free()
		tree().root.remove_child(game)
		game.free()
		# Captions on a bare Effects layer.
		var balance: Balance = Balance.load_default()
		for which: String in ["captions_combo", "captions_whale"]:
			var effects: Effects = Effects.new()
			tree().root.add_child(effects)
			effects.setup(balance, PoolLayout.new(balance, Vector2(size)))
			effects.set_merge_effect("fx_classic", SkinCatalog.load_default())
			effects.reduce_motion = false
			if which == "captions_combo":
				effects.score_pop(Vector2(size.x * 0.3, 700.0), 24, true, "COMBO 3", Effects.score_font_px(3))
				effects.score_pop(Vector2(size.x * 0.7, 700.0), 1234, false, "COMBO 12", Effects.score_font_px(12))
				effects.score_pop(Vector2(size.x * 0.5, 1000.0), 55, false, "WAVE", Effects.score_font_px(1))
				await _frames(3)
			else:
				effects.whale_caption(Vector2(size.x * 0.5, 1100.0), 570, 1.2)
				await tree().create_timer(0.25).timeout
				await _frames(2)
			await _capture(which, effects, size)
			tree().root.remove_child(effects)
			effects.free()
	tree().root.size = _original_size
	await _frames(2)
	_remove_files()
	if _wanted("hud") or _wanted("captions"):
		_write_report("report_hud")
	return true
