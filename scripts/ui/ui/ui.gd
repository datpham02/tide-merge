class_name UiRoot
extends CanvasLayer
## Root of the M1 screens (Main menu, HUD, Pause, Game Over, Settings). It
## listens to `GameEvents` and opens and closes the screens; it never reaches
## into the game scene except for the two things the core exposes no request
## for: "Reset best score" (`game.score.reset_best()`) and "Export playtest
## log" (`game.export_log()`). Keeps processing while the tree is paused.
##
## The menu flow (m1-design.md section 10, revision 4) is owned by `main.gd`:
## it calls `show_menu()` and `hide_menu_for_play()` and reacts to the three
## re-emitted signals below. This node only connects the screens.
##
## Must come BEFORE the `Game` node in `main.tscn`, so it is ready (and
## connected) before the game emits its first `score_changed`, `next_changed`
## and `game_started`.

## The player asked for the main menu's Play / Settings, or Home from Pause or
## Game Over. `UiRoot` only re-emits them; the owner of the game flow reacts.
## Play and Settings are not re-emitted while the menu ignores input
## (`menu_accepts_input()`), so a press during the transition or the entry is
## lost, not queued (section 10, "When the menu accepts input").
signal menu_play_pressed
signal menu_settings_pressed
signal home_pressed
## The menu's Ocean Book button (m2-design.md 8.1), re-emitted while the menu
## accepts input; `UiRoot` itself opens the Ocean Book (`open_book`).
signal menu_book_pressed
## The menu's Aquarium button (m4-design.md 3.2), re-emitted while the menu accepts
## input; `UiRoot` itself opens My Aquarium (`open_aquarium`).
signal menu_aquarium_pressed
## The menu's Skins button (m6-design.md 3.2), re-emitted while the menu accepts
## input; `UiRoot` itself opens the Skins screen (`open_skins`).
signal menu_skins_pressed
## The menu's Levels button (m3-design.md 7.1), re-emitted while the menu accepts input;
## `UiRoot` itself opens the level map (`open_levels`).
signal menu_levels_pressed
## A node of the map was chosen (an open or cleared level): the start card opens.
signal level_chosen(level_id: String)
## A node of the Events tab was chosen (an Event Map id "E-01", m5 6.3). The flow owner
## starts it in level mode with that id (`level_start_pressed` carries the same id from
## the start card once the card shows maps); no climb star is involved.
signal event_map_chosen(map_id: String)
## Start on the start card. The flow owner (`main.gd`, M3-10) starts the level
## (`start_level`): the map and the card close when the level's game starts.
signal level_start_pressed(level_id: String)
## Pause in level mode: Levels (abandon the attempt and go to the map, m3-design.md 7.8).
## The owner logs `quit`, pays nothing and calls `open_levels`.
signal levels_pressed
## The win and fail overlays' buttons (m3-design.md 7.5, 7.6; SOU-166), re-emitted
## for the flow owner. Their Levels button is `levels_pressed` above. Next level
## (win only), Try again, Home, and Shop (fail only).
signal level_next_pressed
signal level_retry_pressed
signal level_home_pressed
signal level_shop_pressed
## `show_menu()` finished: the cross-fade and the entry are over and the menu
## accepts input.
signal menu_entered
## `hide_menu_for_play()` finished: the menu is gone and the game may show
## its first waiting piece.
signal menu_hidden

## Menu to game and Home to menu: a 0.2 s cross-fade (section 11). The menu
## paints its own ocean, so fading it out over the game and the HUD is the
## cross-fade; the reverse for Home.
const MENU_FADE_S: float = 0.2
## Length of the menu's entry (section 11: four elements of 0.25 s, 0.06 s
## apart). The menu's buttons and Back ignore input until it has finished.
const MENU_ENTRY_S: float = UiMotion.MENU_ENTRY_TOTAL_S

@onready var hud: HudScreen = %Hud
@onready var menu_screen: MainMenuScreen = %MainMenu
@onready var pause_screen: PauseScreen = %Pause
@onready var game_over_screen: GameOverScreen = %GameOver
@onready var settings_screen: SettingsScreen = %Settings
@onready var shop_screen: ShopScreen = %Shop
@onready var book_screen: OceanBookScreen = %OceanBook
@onready var aquarium_screen: AquariumScreen = %Aquarium
@onready var skins_screen: SkinsScreen = %Skins
@onready var ranking_screen: RankingScreen = %Ranking
@onready var level_map_screen: LevelMapScreen = %LevelMap
@onready var level_start_screen: LevelStartCard = %LevelStart
@onready var level_win_screen: LevelWinScreen = %LevelWin
@onready var level_fail_screen: LevelFailScreen = %LevelFail

## Which screen opened the Shop (Back returns to it, m2-design.md 8.5).
enum ShopOrigin { NONE, MENU, GAME_OVER }

var _game: Node
var _settings: SettingsStore
var _economy: Economy
## The levels of the map and the start card, loaded on first use.
var _level_book: LevelBook
var _shop_origin: ShopOrigin = ShopOrigin.NONE
var _levels_return_tab: LevelMapScreen.Tab = LevelMapScreen.Tab.CLIMB
## Process frame of the last Back this node handled (one press, one step).
var _last_back_frame: int = -1
## Settings was opened from the menu (Back returns there), not from Pause.
var _settings_from_menu: bool = false
## From the start of the cross-fade to the end of the entry (section 10).
var _menu_locked: bool = false
## The running menu transition, if any (a new one replaces it).
var _menu_tween: Tween = null
## The leaderboard rules (m4-design.md 5; SOU-181): made in `_ready`, a child of
## this node. Tests may give their service through `LeaderboardService.set_shared`.
var leaderboard: LeaderboardSync = null


## Optional: tests bind a store and a game stand-in before adding the node, and
## the economy (coins and inventory) the menu pill and the Shop show; by default
## it is the one the game's power-ups use.
func setup(settings: SettingsStore, game: Node, economy: Economy = null) -> void:
	_settings = settings
	_game = game
	_economy = economy


## The economy behind the coin pill and the Shop, opened on first use.
func economy() -> Economy:
	if _economy == null:
		_economy = PowerUps.shared().economy
	return _economy


## The flow owner passes the game's economy (M2-12), so the screens and the
## game read and write the same coins, inventory and book; Settings' developer
## buttons use it too.
func set_economy(economy_now: Economy) -> void:
	_economy = economy_now
	settings_screen.set_economy(economy_now)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _settings == null:
		_settings = SettingsStore.shared()
	if _game == null:
		_game = get_node_or_null("../Game")
	UiMotion.wire_buttons(self)
	_wire_ui_taps()
	settings_screen.setup(_settings)
	pause_screen.close()
	game_over_screen.close()
	settings_screen.close()
	shop_screen.close()
	book_screen.close()
	aquarium_screen.close()
	skins_screen.close()
	ranking_screen.close()
	level_map_screen.close()
	level_start_screen.close()
	level_win_screen.close()
	level_fail_screen.close()
	menu_screen.close()
	menu_screen.levels_pressed.connect(_on_menu_levels_pressed)
	menu_screen.aquarium_pressed.connect(_on_menu_aquarium_pressed)
	menu_screen.skins_pressed.connect(_on_menu_skins_pressed)
	aquarium_screen.back_pressed.connect(close_aquarium)
	skins_screen.back_pressed.connect(close_skins)
	level_win_screen.next_level.connect(func() -> void: level_next_pressed.emit())
	level_win_screen.try_again.connect(func() -> void: level_retry_pressed.emit())
	level_win_screen.levels.connect(func() -> void: levels_pressed.emit())
	level_win_screen.home.connect(func() -> void: level_home_pressed.emit())
	level_fail_screen.try_again.connect(func() -> void: level_retry_pressed.emit())
	level_fail_screen.levels.connect(func() -> void: levels_pressed.emit())
	level_fail_screen.home.connect(func() -> void: level_home_pressed.emit())
	level_fail_screen.shop.connect(func() -> void: level_shop_pressed.emit())
	level_map_screen.back_pressed.connect(close_levels)
	level_map_screen.level_chosen.connect(_on_level_chosen)
	level_map_screen.map_chosen.connect(_on_map_chosen)
	level_start_screen.back_pressed.connect(close_level_card)
	level_start_screen.start_pressed.connect(func(level_id: String) -> void: level_start_pressed.emit(level_id))
	pause_screen.levels_pressed.connect(func() -> void: levels_pressed.emit())
	menu_screen.play_pressed.connect(_on_menu_play_pressed)
	menu_screen.settings_pressed.connect(_on_menu_settings_pressed)
	menu_screen.shop_pressed.connect(_on_menu_shop_pressed)
	menu_screen.book_pressed.connect(_on_menu_book_pressed)
	game_over_screen.shop_pressed.connect(open_shop_from_game_over)
	shop_screen.back_pressed.connect(close_shop)
	book_screen.back_pressed.connect(close_book)
	menu_screen.entry_finished.connect(_finish_menu_entry)
	pause_screen.home_pressed.connect(func() -> void: home_pressed.emit())
	game_over_screen.home_pressed.connect(func() -> void: home_pressed.emit())
	GameEvents.score_changed.connect(_on_score_changed)
	GameEvents.game_started.connect(_on_game_started)
	GameEvents.pause_state_changed.connect(_on_pause_state_changed)
	GameEvents.game_over.connect(_on_game_over)
	pause_screen.settings_pressed.connect(open_settings)
	settings_screen.back_pressed.connect(close_settings)
	settings_screen.reset_best_requested.connect(_on_reset_best_requested)
	settings_screen.export_log_requested.connect(_on_export_log_requested)
	settings_screen.progress_changed.connect(_refresh_book_dot)
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	_setup_leaderboard()


# --- Main menu ---------------------------------------------------------------

## Opens the main menu over everything with `best` in its badge. With `fade`
## (Home) the menu cross-fades in over the game for MENU_FADE_S first; on
## launch it is simply there. Then the entry plays and the menu ignores input
## until it has finished; `menu_entered` is emitted then. Every overlay closes
## at once and the HUD is hidden under the menu. Driven by a tween with
## callbacks, not a coroutine, so nothing is left pending at exit.
func show_menu(best: int, fade: bool) -> void:
	_menu_locked = true
	_settings_from_menu = false
	_close_overlays()
	hud.release_tilt()
	menu_screen.set_best_score(best)
	_refresh_book_dot()
	_refresh_aquarium_dot()
	_refresh_skins_dot()
	# The menu creatures draw the equipped creature set, read when the menu opens (m6 6.2).
	menu_screen.refresh_skin()
	_refresh_star_total()
	# The menu opening is a leaderboard retry (5.2); the button follows the switch.
	_refresh_leaderboard_button()
	leaderboard.on_menu_opened(best)
	# The balance: shown as it was on launch; on the return from a game (Home) the
	# pill counts to the new balance when the entry starts (2.4).
	if not fade:
		menu_screen.set_coins(economy().coins())
	_kill_menu_tween()
	# The four entry elements are invisible until their turn; the ocean is there.
	menu_screen.prepare_entry()
	if fade:
		var tween: Tween = create_tween()
		_menu_tween = tween
		menu_screen.modulate.a = 0.0
		menu_screen.visible = true
		tween.tween_property(menu_screen, "modulate:a", 1.0, MENU_FADE_S)
		# The entry starts when the cross-fade ends.
		tween.tween_callback(_start_menu_entry)
	else:
		_start_menu_entry()


func _start_menu_entry() -> void:
	hud.visible = false
	menu_screen.open()
	menu_screen.play_entry()
	menu_screen.count_coins_to(economy().coins(), UiTokens.COIN_RETURN_COUNT_S)


func _finish_menu_entry() -> void:
	_menu_locked = false
	menu_entered.emit()


## Play: the menu fades out over the game and the HUD for MENU_FADE_S; the
## HUD is shown under it from the first frame. `menu_hidden` is emitted when
## the menu is gone and the game may show its first waiting piece.
func hide_menu_for_play() -> void:
	_menu_locked = true
	settings_screen.close()
	_sync_hud()
	hud.visible = true
	_kill_menu_tween()
	var tween: Tween = create_tween()
	_menu_tween = tween
	tween.tween_property(menu_screen, "modulate:a", 0.0, MENU_FADE_S)
	tween.tween_callback(_finish_menu_hide)


func _finish_menu_hide() -> void:
	menu_screen.close()
	menu_screen.modulate.a = 1.0
	menu_hidden.emit()


func _kill_menu_tween() -> void:
	if _menu_tween != null and _menu_tween.is_valid():
		_menu_tween.kill()
	_menu_tween = null


## True while the main menu is showing (also under Settings or mid-fade).
func menu_open() -> bool:
	return menu_screen.is_open()


## True when the menu is up and its buttons and Back respond (section 10):
## not during the cross-fade or the entry, and not under Settings.
func menu_accepts_input() -> bool:
	return menu_screen.is_open() and not _menu_locked and not settings_screen.is_open() \
			and not shop_screen.is_open() and not book_screen.is_open() and not level_map_screen.is_open() \
			and not aquarium_screen.is_open() and not skins_screen.is_open() and not ranking_screen.is_open() \
			and not leaderboard_window_open()


## `ui_tap` on every button press of the screens (Board decision 2026-12-05).
## In the HUD only Pause: the tilt buttons are play controls, not UI, and a
## tap that drops a piece is no button at all. Gated by Sound in `Audio`.
func _wire_ui_taps() -> void:
	var audio: AudioDirector = get_node_or_null("/root/Audio") as AudioDirector
	if audio == null:
		return
	for node: Node in find_children("*", "BaseButton", true, false):
		if hud.is_ancestor_of(node) and node != hud.pause_button():
			continue
		# A purchase has its own cue (`coin`), a refused tap is silent (9.1).
		if node is BuyButton:
			continue
		# Put away has its own cue (`drop_swap` at 1.1, m4 audio spec 4.2).
		if node.has_meta("silent_tap"):
			continue
		(node as BaseButton).pressed.connect(audio.play_ui_tap)


func _on_menu_play_pressed() -> void:
	if menu_accepts_input():
		menu_play_pressed.emit()


func _on_menu_settings_pressed() -> void:
	if menu_accepts_input():
		menu_settings_pressed.emit()


func _on_menu_book_pressed() -> void:
	if menu_accepts_input():
		menu_book_pressed.emit()
		open_book()


func _on_menu_aquarium_pressed() -> void:
	if menu_accepts_input():
		menu_aquarium_pressed.emit()
		open_aquarium()


func _on_menu_skins_pressed() -> void:
	if menu_accepts_input():
		menu_skins_pressed.emit()
		open_skins()


func _on_menu_levels_pressed() -> void:
	if menu_accepts_input():
		menu_levels_pressed.emit()
		open_levels()


func _on_menu_shop_pressed() -> void:
	if menu_accepts_input():
		open_shop_from_menu()


# --- Shop --------------------------------------------------------------------

## The Shop over the menu (the menu's lock applies: not during the entry).
func open_shop_from_menu() -> void:
	_open_shop(ShopOrigin.MENU)


## The Shop over Game Over. Game Over is hidden, not closed, while the Shop is up:
## Back shows it again as it was, with its count-up not replayed, and a Back press
## that the flow owner handles in the same frame finds no open Game Over.
func open_shop_from_game_over() -> void:
	if not game_over_screen.is_open():
		return
	_open_shop(ShopOrigin.GAME_OVER)
	game_over_screen.visible = false


func _open_shop(origin: ShopOrigin) -> void:
	if shop_screen.is_open():
		return
	_shop_origin = origin
	shop_screen.setup(economy())
	shop_screen.open()


## Back from the Shop (Back, the close button, Android Back) returns to the screen
## that opened it. The balance on that screen follows what was bought.
func close_shop() -> void:
	if not shop_screen.is_open():
		return
	var origin: ShopOrigin = _shop_origin
	_shop_origin = ShopOrigin.NONE
	shop_screen.close()
	match origin:
		ShopOrigin.MENU:
			menu_screen.set_coins(economy().coins())
		ShopOrigin.GAME_OVER:
			game_over_screen.visible = true
			game_over_screen.set_total(economy().coins())


func shop_open() -> bool:
	return shop_screen.is_open()


## Where the open Shop came from (`ShopOrigin`).
func shop_origin() -> ShopOrigin:
	return _shop_origin


## Android Back (and Esc) while the Shop or the Ocean Book is up: takes the press
## (one step) and returns true. The flow owner (`main.gd`) ignores Back while one of
## them is open (the menu does not accept input then), so this node takes it itself,
## after the owner has had its turn in the same frame.
func handle_back() -> bool:
	# Levels (7.7): the start card returns to the map, the map to the menu.
	if level_start_screen.is_open():
		close_level_card()
		return true
	if level_map_screen.is_open():
		close_levels()
		return true
	if book_screen.is_open():
		book_screen.step_back()
		return true
	# My Aquarium (m4 4.5): an item selected deselects first, then it leaves.
	if aquarium_screen.is_open():
		return aquarium_screen.step_back()
	# Skins (m6 3.3): one press, one step, back to the menu.
	if skins_screen.is_open():
		return skins_screen.step_back()
	# The Ranking screen (m4 5.8.12): one step back to the menu, in any state.
	if ranking_screen.is_open():
		close_ranking()
		return true
	if not shop_screen.is_open():
		return false
	close_shop()
	return true


# --- Ocean Book --------------------------------------------------------------

## The Ocean Book over the menu (the menu's lock applies: not during the entry).
## It shows the list; Back goes page to list, list to menu (m2-design.md 8.5).
func open_book() -> void:
	if book_screen.is_open():
		return
	book_screen.setup(economy())
	book_screen.open()


## Leaves the book (the list's Back): the entries opened are saved and the menu's
## gold dot follows what is still unseen.
func close_book() -> void:
	if not book_screen.is_open():
		return
	book_screen.close()
	_refresh_book_dot()
	_refresh_menu_coins()


## Home revamp 5: after a screen opened from Home closes, the pill shows the current
## balance at once (no count; a purchase counted only inside its own screen).
func _refresh_menu_coins() -> void:
	if menu_screen.is_open():
		menu_screen.set_coins(economy().coins())


func book_open() -> bool:
	return book_screen.is_open()


## The menu's gold "new" dot is lit while an unlocked entry has not been opened (4.4).
func _refresh_book_dot() -> void:
	menu_screen.set_book_new(economy().store.has_unseen())


# --- My Aquarium (m4-design.md 3, 4) -------------------------------------------------

## My Aquarium over the menu (the menu's lock applies: not during the entry). It is a
## screen like the Shop: no game, no clock, no log line.
func open_aquarium() -> void:
	if aquarium_screen.is_open():
		return
	aquarium_screen.setup(economy(), _settings)
	aquarium_screen.open()
	_refresh_aquarium_dot()


## Leaves the aquarium (Back, Android Back): everything is saved and the menu's gold
## dot follows whether an earned trophy is still unseen.
func close_aquarium() -> void:
	if not aquarium_screen.is_open():
		return
	aquarium_screen.close()
	_refresh_aquarium_dot()
	_refresh_menu_coins()


func aquarium_open() -> bool:
	return aquarium_screen.is_open()


## The gold dot on the Aquarium button while an earned trophy was never seen (2.5).
func _refresh_aquarium_dot() -> void:
	menu_screen.set_aquarium_new(Aquarium.new(economy()).has_unseen_trophy())


# --- Skins (m6-design.md 3, 6) ---------------------------------------------------

## The Skins screen over the menu (the menu's lock applies: not during the entry). It is
## reached only from the menu (3.1): not from Pause, Game Over, the map or the Shop. It is
## a screen like My Aquarium: no game, no clock, no log line.
func open_skins() -> void:
	if skins_screen.is_open():
		return
	skins_screen.setup(economy(), _settings)
	skins_screen.open()
	_refresh_skins_dot()


## Leaves Skins (Back, Android Back): the menu's gold dot follows whether an earned skin is
## still unseen, and its creatures draw the set that is equipped now.
func close_skins() -> void:
	if not skins_screen.is_open():
		return
	skins_screen.close()
	_refresh_skins_dot()
	menu_screen.refresh_skin()
	_refresh_menu_coins()


func skins_open() -> bool:
	return skins_screen.is_open()


## The gold dot on the Skins button while an earned skin is unlocked and the screen has
## not been opened since (3.2). A skin becoming affordable never lights it.
func _refresh_skins_dot() -> void:
	menu_screen.set_skins_new(Skins.new(economy().store).has_unseen_earned())


# --- Leaderboard (m4-design.md 5; SOU-181) ---------------------------------------

## The sync listens to the game's events; the app start starts the service only
## when the switch is on and the player opted in (no prompt at launch, AC-47).
func _setup_leaderboard() -> void:
	leaderboard = LeaderboardSync.new()
	leaderboard.name = "LeaderboardSync"
	leaderboard.setup(_settings, func() -> ProgressStore: return economy().store)
	add_child(leaderboard)
	leaderboard.message_requested.connect(_on_leaderboard_message)
	menu_screen.leaderboard_pressed.connect(_on_menu_leaderboard_pressed)
	ranking_screen.setup(leaderboard)
	ranking_screen.back_pressed.connect(close_ranking)
	_settings.changed.connect(_on_setting_changed)
	_refresh_leaderboard_button()
	leaderboard.begin()


## The button only while the service is available and the switch is on (5.4).
func _refresh_leaderboard_button() -> void:
	if leaderboard != null:
		menu_screen.set_leaderboard_visible(leaderboard.button_visible())


## The boards window (the debug stub's test panel) is up: the menu takes no input,
## so Back closes the window and does not leave the app.
func leaderboard_window_open() -> bool:
	return leaderboard != null and leaderboard.service().is_window_open()


## The cup opens the Ranking screen in every state (m4 5.8.2; AC-61): no sign-in,
## no toast, no system window.
func _on_menu_leaderboard_pressed() -> void:
	if menu_accepts_input():
		open_ranking()


## The Ranking screen over the menu (only while the cup is drawn: the service is
## available and the switch on). No game, no clock, no log line, no save.
func open_ranking() -> void:
	if ranking_screen.is_open() or leaderboard == null or not leaderboard.button_visible():
		return
	ranking_screen.open()


## Back from the Ranking screen (its Back, Android Back): the menu, focus on the cup.
func close_ranking() -> void:
	if not ranking_screen.is_open():
		return
	ranking_screen.close()
	_refresh_menu_coins()
	menu_screen.focus_leaderboard_button()


func ranking_open() -> bool:
	return ranking_screen.is_open()


## "No connection" and "Not signed in" come from the Ranking screen's Sign in;
## shown there, and nowhere when the player has left it (5.8.8).
func _on_leaderboard_message(text: String) -> void:
	if ranking_screen.is_open():
		ranking_screen.show_message(text)


func _on_setting_changed(key: String) -> void:
	if key != SettingsStore.KEY_LEADERBOARD:
		return
	_refresh_leaderboard_button()
	leaderboard.on_switch_changed()
	if not leaderboard.button_visible():
		ranking_screen.close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_take_back.call_deferred()


## Esc on the desktop: UiRoot sees it before the flow owner and takes it when the
## Shop or the Ocean Book is open (an owner that sees Esc first would find no Game
## Over to leave).
func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or OS.has_feature("android"):
		return
	if (key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE) and (shop_screen.is_open() or book_screen.is_open() \
			or level_map_screen.is_open() or aquarium_screen.is_open() or skins_screen.is_open() or ranking_screen.is_open()):
		get_viewport().set_input_as_handled()
		_take_back()


func _take_back() -> void:
	var frame: int = Engine.get_process_frames()
	if frame == _last_back_frame:
		return
	if handle_back():
		_last_back_frame = frame


## Shows the coins of a finished game on Game Over (m2-design.md 8.6, 9.1): the
## "+N" counts up, the new total shows under it. The wiring Task (M2-12) calls it
## right after `game_over`, with the coins it just saved (`Economy.award_game`).
func show_game_over_coins(earned: int, animate: bool = true) -> void:
	game_over_screen.show_coins(earned, economy().coins(), animate)


## The Game Over Ocean Book row: the entries the game unlocked and their coins.
func show_game_over_book(sizes: Array[int], book_coins: int) -> void:
	game_over_screen.show_book_unlocks(sizes, book_coins)


## The in-game book unlock toast (4.4) for the game's `book_toast` hook: false
## while the hint pill shows, so the game keeps it waiting.
func show_book_toast(creature_size: int) -> bool:
	return hud.show_book_toast(creature_size)


# --- Level map and start card -------------------------------------------------

## The levels the map and the start card show (`data/levels.json`), loaded on first use.
func level_book() -> LevelBook:
	if _level_book == null:
		_level_book = LevelBook.load_default()
	return _level_book


## Tests and the flow owner may bind a book before the first use.
func set_level_book(book: LevelBook) -> void:
	_level_book = book


## The level map over the menu or the game (a screen like the Shop: no game, no clock;
## the menu's lock applies, so not during the entry). Opens scrolled to the first
## uncleared level.
func open_levels() -> void:
	if level_map_screen.is_open():
		return
	level_map_screen.setup(economy().store, level_book())
	# The map opens on Climb, except right after a map was played (m5 6.3).
	var tab: LevelMapScreen.Tab = _levels_return_tab
	_levels_return_tab = LevelMapScreen.Tab.CLIMB
	level_map_screen.open_on(tab)


## The tab the next `open_levels` opens on, once: the owner sets Events when it starts an
## Event Map so that Levels (overlays, Pause) and Android Back return there.
func set_levels_return_tab(tab: LevelMapScreen.Tab) -> void:
	_levels_return_tab = tab


## Back from the map (its Back button, Android Back): leaves the map for the screen
## beneath it and refreshes the star total of the Levels button.
func close_levels() -> void:
	level_start_screen.close()
	if not level_map_screen.is_open():
		return
	level_map_screen.close()
	_refresh_star_total()
	_refresh_menu_coins()


func levels_open() -> bool:
	return level_map_screen.is_open()


## The start card of `level_id` over the map (7.3); nothing for a locked or unknown level.
func open_level_card(level_id: String) -> void:
	level_start_screen.setup(economy().store, level_book(), economy().balance)
	level_start_screen.show_level(level_id)


## Back from the start card returns to the map, as it was.
func close_level_card() -> void:
	level_start_screen.close()


func level_card_open() -> bool:
	return level_start_screen.is_open()


func _on_map_chosen(map_id: String) -> void:
	var audio: AudioDirector = get_node_or_null("/root/Audio") as AudioDirector
	if audio != null:
		audio.play_ui_tap()
	event_map_chosen.emit(map_id)


func _on_level_chosen(level_id: String) -> void:
	var audio: AudioDirector = get_node_or_null("/root/Audio") as AudioDirector
	if audio != null:
		audio.play_ui_tap()
	open_level_card(level_id)
	level_chosen.emit(level_id)


## The Levels button's "n / 3 × level_count()" (120 with the M5 data) follows the
## saved stars.
func _refresh_star_total() -> void:
	var book: LevelBook = level_book()
	menu_screen.set_star_total(economy().store.total_stars(), 3 * book.level_count())
	# The Events "new" dot is a second reason for the Levels button's daily dot (m5 6.3).
	var store: ProgressStore = economy().store
	menu_screen.set_daily_dot(store.has_new_events() or Daily.dot_visible(book, store, Daily.today()))


## Level mode for Pause (7.8: Levels instead of Home) and the HUD (7.4: the goal pill and
## the drops chip instead of the Best pill). The flow owner sets it when a level starts
## and clears it when the endless game starts.
func set_level_mode(on: bool) -> void:
	pause_screen.set_level_mode(on)
	hud.set_level_mode(on)


## True while the level win or fail overlay is showing.
func level_overlay_open() -> bool:
	return level_win_screen.is_open() or level_fail_screen.is_open()


# --- Settings ----------------------------------------------------------------

## Settings from Pause: Back returns to Pause.
func open_settings() -> void:
	_settings_from_menu = false
	pause_screen.close()
	settings_screen.open()
	_sync_hud()


## Settings from the menu: it opens over the menu, which is only covered, so
## Back returns to the menu with no entry and no lock.
func open_settings_from_menu() -> void:
	_settings_from_menu = true
	settings_screen.open()
	_sync_hud()


## Back from Settings returns to the screen that opened it.
func close_settings() -> void:
	settings_screen.close()
	if not _settings_from_menu:
		pause_screen.open()
	else:
		_refresh_menu_coins()
	_sync_hud()


## True while Settings is open over the menu rather than over Pause.
func settings_opened_from_menu() -> bool:
	return settings_screen.is_open() and _settings_from_menu


## The Settings panel covers the top of the screen, so the HUD fades out while
## it is open (its banner never sits on the score or the Best pill).
func _sync_hud() -> void:
	hud.modulate.a = 0.0 if settings_screen.is_open() else 1.0


## True when any overlay (Pause, Settings, Game Over) is showing.
func overlay_open() -> bool:
	return pause_screen.is_open() or settings_screen.is_open() or game_over_screen.is_open()


func _close_overlays() -> void:
	pause_screen.close()
	settings_screen.close()
	game_over_screen.close()
	shop_screen.close()
	_shop_origin = ShopOrigin.NONE
	book_screen.close()
	aquarium_screen.close()
	skins_screen.close()
	ranking_screen.close()
	level_map_screen.close()
	level_start_screen.close()
	# A win overlay left mid count-up stops its cues (nothing is paid here).
	if level_win_screen.is_animating():
		level_win_screen.skip()
	level_win_screen.close()
	level_fail_screen.close()
	_sync_hud()


# --- Game events -------------------------------------------------------------

## The menu's best score follows the saved best: it shows the new value at
## once when "Reset best score" is confirmed from the menu.
func _on_score_changed(_score: int, best: int) -> void:
	menu_screen.set_best_score(best)


func _on_game_started(variant: String, tilt_control: String) -> void:
	_close_overlays()
	var tilt_on: bool = variant == SettingsStore.VARIANT_TILT or variant == SettingsStore.VARIANT_BOTH
	hud.show_tilt_buttons(tilt_on and tilt_control == SettingsStore.TILT_BUTTONS)
	pause_screen.show_recalibrate(tilt_on and tilt_control == SettingsStore.TILT_MOTION)
	hud.release_tilt()


func _on_pause_state_changed(paused: bool) -> void:
	hud.release_tilt()
	if paused:
		if not game_over_screen.is_open():
			pause_screen.open()
	else:
		pause_screen.close()
		settings_screen.close()
		_sync_hud()


func _on_game_over(score: int, best: int, largest_size: int, is_new_best: bool) -> void:
	hud.release_tilt()
	pause_screen.close()
	settings_screen.close()
	_sync_hud()
	game_over_screen.show_result(score, best, largest_size, is_new_best)


func _on_reset_best_requested() -> void:
	if _game != null and _game.get("score") != null:
		var keeper: Variant = _game.get("score")
		if keeper is ScoreKeeper:
			(keeper as ScoreKeeper).reset_best()


func _on_export_log_requested() -> void:
	if _game != null and _game.has_method("export_log"):
		_game.call("export_log")


## Pushes the phone's safe area (notch, gesture bar) into every screen. Only
## on a phone: on desktop the safe area is the whole display, not the window.
func _apply_safe_area() -> void:
	var top: float = 0.0
	var bottom: float = 0.0
	if OS.has_feature("mobile"):
		var window_size: Vector2 = Vector2(DisplayServer.window_get_size())
		var screen_size: Vector2 = Vector2(DisplayServer.screen_get_size())
		var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
		var viewport_size: Vector2 = get_viewport().get_visible_rect().size
		if window_size.x > 0.0 and screen_size.y > 0.0:
			var factor: float = viewport_size.x / window_size.x
			top = maxf(safe.position.y, 0.0) * factor
			bottom = maxf(screen_size.y - safe.end.y, 0.0) * factor
	for screen: UiScreen in [hud, menu_screen, pause_screen, game_over_screen, settings_screen, shop_screen, book_screen, aquarium_screen, skins_screen, ranking_screen, level_map_screen, level_start_screen, level_win_screen, level_fail_screen]:
		screen.set_insets(top, bottom)
