class_name LevelRunner
extends RefCounted
## One attempt of one level (m3-design.md sections 2.2 to 2.7 and 9.2): the
## goal (Score, Make, Survive), the drop budget and its end window, the win
## and fail rules, the stars, the first-time coins and the save writes. A
## plain object with no node and no scene: the game (task M3-07) calls it.
##
## How the game drives it, in the frame order of 2.2:
## 1. `start()` once, when the attempt starts (attempt count, rule flags).
##    `configure_queue()` gives the queue the level's seed, mix and gifts.
## 2. During play: `record_drop()` for every tap or auto-drop (`can_drop()`
##    first: after the last drop a tap drops nothing), `report_score()`,
##    `report_created()` for a creature made by a merge or a Pearl,
##    `report_power_up_used()`, `report_warning_started()`, and
##    `cooldown_ended()` when the cooldown after a drop ends.
## 3. `step(delta, pile_lost)` once per frame after taps and power-ups: the
##    goal check, then the loss, then the end window. The first outcome is
##    final and is saved at once (the win at the start of the celebration,
##    the fail at the start of the sink). A paused game does not call it, so
##    the end window freezes with the game.
## `quit()` abandons the attempt (Restart or Levels from Pause): no write.
##
## A **daily** attempt (m3-design.md 12.1, `Daily`) is a runner made while a
## daily session of its level runs (`daily_date` is that session's date): the
## queue uses the date seed; a win pays the daily reward once a day and nothing
## else (no stars, no level coins, no unlock); a fail writes nothing (no
## penalty, no assist); the start touches only the rule flags. `mode()` is the
## log's `mode` column.
##
## An **Event Map** attempt (m5-design.md 6, 7.2; ids `E-01` to `E-12`) is a
## runner made with a map id: the map's row from the `events` list, its seed,
## rules, goal and drops, played like a level. Its writes go through the
## `[events]` API of `ProgressStore`: the start raises `t_E_nn` (and the rule
## flags), a fail raises `f_E_nn`, a clear sets `c_E_nn`, clears `f_E_nn` and
## pays the band's first-clear coins once, in one write. No stars, no climb
## coins, no `unlocked`, no `tiers_paid`. The assist uses `f_E_nn` as a level
## uses `f_<id>`. `mode()` is `event`.
##
## Every number comes from `data/levels.json` (through `LevelBook`) and
## `data/balance.json` (group `levels`).

enum Outcome { PLAYING, WON, FAILED_PILE, FAILED_OUT_OF_DROPS, QUIT }

var book: LevelBook
var store: ProgressStore
var economy: Economy
var balance: Balance

## The level: its id, data (`{}` when unknown or rejected), index 1 to 30,
## tier, goal type and number, and drop budget.
var level_id: String = ""
var row: Dictionary = {}
var index: int = 0
var tier: int = 0
var goal_type: String = ""
var goal_value: int = 0
var drops_max: int = 0

## This attempt.
var outcome: Outcome = Outcome.PLAYING
var started: bool = false
## This attempt's number (`t_<id>` after the start write).
var attempt_no: int = 0
## Pieces dropped (a piece a Buoy returned is not counted again, 2.3).
var drops: int = 0
## The HUD score last reported.
var score: int = 0
## The largest creature made by a merge or a Pearl.
var largest_made: int = 0
## True once the goal is met (Score and Make; Survive at the window's end).
var goal_met: bool = false
## Seconds left in the end window of 2.3; negative while it is not running.
var end_window_left: float = -1.0
## An inventory power-up or the assist Pop was used (★ No power-ups lost).
var power_up_used: bool = false
## A limit-line warning started (★ Calm water lost).
var warning_started: bool = false
## This attempt starts with the free assist Pop (2.5), and whether it is used.
var assist_active: bool = false
var assist_used: bool = false
## The rules whose explainer is shown for the first time on this start card.
var new_rules: Array[String] = []
## `f_<id>` went up for this attempt (once per attempt, m4-design.md 6.5).
var fail_counted: bool = false
## Rewarded-ad help taken in this attempt (m4 6.5, 6.6).
var revives: int = 0
var extra_drops_taken: int = 0

## Filled at a win (2.4, 2.6, 9.2).
## Stars mask earned by this attempt, and the bits saved for the first time.
var stars_earned: int = 0
var new_stars: int = 0
var coins_clear: int = 0
var coins_stars: int = 0
var coins_tier: int = 0
## Sum of the three, before the `coins_max` cap (the "+N" of the overlay).
var coins_earned: int = 0
## This clear completed its tier for the first time (the tier row).
var tier_completed: bool = false

## The daily (12.1): the ISO date of the daily session this attempt belongs
## to, "" for a normal level attempt; the reward this win paid (0 on a replay
## of the day).
var daily_date: String = ""
var coins_daily: int = 0

## An Event Map attempt (m5 6): the map's number (1 to 12) and band; the
## first-clear coins this win paid (0 on a replay).
var is_event: bool = false
var map_number: int = 0
var band: int = 0
var coins_event: int = 0


func _init(levels: LevelBook, id: String, progress: ProgressStore, coins: Economy = null, tunables: Balance = null) -> void:
	book = levels
	store = progress
	balance = tunables if tunables != null else Balance.load_default()
	economy = coins if coins != null else Economy.new(progress, balance)
	level_id = id
	is_event = is_map_id(id)
	if is_event:
		row = book.map(id)
		index = 0
		map_number = int(row.get("number", 0))
		band = int(row.get("band", 0))
	else:
		row = book.level(id)
		index = book.level_index(id)
	tier = int(row.get("tier", 0))
	goal_type = LevelBook.goal_type(row)
	goal_value = LevelBook.goal_value(row)
	drops_max = int(row.get("drops_max", 0))
	if Daily.is_active_for(id):
		daily_date = Daily.session_date()


## True for an attempt of the daily challenge (12.1).
func is_daily() -> bool:
	return not daily_date.is_empty()


## The log's `mode` column (11.1, m5 10.1): `event`, `daily` or `level`.
func mode() -> String:
	if is_event:
		return PlaytestLog.MODE_EVENT
	return PlaytestLog.MODE_DAILY if is_daily() else PlaytestLog.MODE_LEVEL


## The queue's seed: the level's own, or the date (YYYYMMDD) for a daily.
func queue_seed() -> int:
	return Daily.seed_for(daily_date) if is_daily() else int(row.get("seed", 0))


## True when the level (or map) exists and passed the data checks.
func is_valid() -> bool:
	if is_event:
		return not row.is_empty() and map_number > 0
	return not row.is_empty() and index > 0


## True for an Event Map id ("E-01"), by its prefix.
static func is_map_id(id: String) -> bool:
	return id.begins_with(LevelBook.MAP_PREFIX)


## True when the level is open in `store` (2.1: its index is at most
## `unlocked`), so the map lets it start. An Event Map is open when it exists
## and the Events tab is open (m5 6.2: all 12 at once).
static func is_level_open(levels: LevelBook, progress: ProgressStore, id: String) -> bool:
	if is_map_id(id):
		return not levels.map(id).is_empty() and progress.events_unlocked()
	var at: int = levels.level_index(id)
	return levels.has_level(id) and at >= 1 and at <= progress.unlocked


## The level start write of 9.2: `t_<id>` + 1 and the `rules_seen` flags of
## the level's rules, in one save. Decides the assist (2.5). Call once.
func start() -> void:
	if started or not is_valid():
		return
	started = true
	if is_daily():
		# A daily keeps the level's counts and fail streak as they are.
		assist_active = false
		attempt_no = Daily.note_attempt()
	elif is_event:
		# m5 7.2: `t_E_nn` + 1; the assist from `f_E_nn` (6.3).
		var map_after_fails: int = balance.get_int("level_assist_after_fails")
		assist_active = map_after_fails > 0 and store.event_fails_in_a_row(level_id) >= map_after_fails
		store.record_event_start(level_id)
		attempt_no = store.event_attempts_of(level_id)
	else:
		var after_fails: int = balance.get_int("level_assist_after_fails")
		assist_active = after_fails > 0 and store.fails_in_a_row(level_id) >= after_fails
		store.level_attempts[level_id] = mini(store.attempts(level_id) + 1, ProgressStore.COUNT_MAX)
		attempt_no = store.attempts(level_id)
	new_rules = []
	for rule: String in LevelBook.rules(row):
		if not store.is_rule_seen(rule):
			new_rules.append(rule)
			store.rules_seen[rule] = true
	store.save()


## Gives the queue this level's piece stream (2.7): the seed, the mix, the
## gifts and the specials switch, then resets it to the opening.
func configure_queue(queue: PieceQueue) -> void:
	queue.set_specials_enabled(bool(row.get("specials", true)) and balance.get_bool("specials_enabled"))
	queue.set_level_stream(queue_seed(), book.mix_weights(str(row.get("mix", ""))), LevelBook.queue_gifts(row))
	queue.reset()


func is_over() -> bool:
	return outcome != Outcome.PLAYING


## The drops chip (2.3): `drops_max − drops`.
func drops_left() -> int:
	return maxi(drops_max - drops, 0)


## True while the chip shows `drops_warn_at` or fewer (amber, pulsing).
func drops_warning() -> bool:
	return drops_left() <= balance.get_int("drops_warn_at")


func is_out_of_drops() -> bool:
	return drops >= drops_max


## False once the budget is spent or the attempt is over: a tap then drops
## nothing and is not kept (2.3), and no new waiting piece appears.
func can_drop() -> bool:
	return not is_over() and not is_out_of_drops()


## A tap drop or an auto-drop was made. `returned` is a piece a Buoy gave
## back: it was counted when it first dropped (2.3). Returns false (and
## counts nothing) when no drop is allowed.
func record_drop(returned: bool = false) -> bool:
	if not can_drop():
		return false
	if not returned:
		drops += 1
	return true


## The cooldown after a drop ended (first contact or `drop_cooldown_max`).
## After the last drop this starts the end window of `level_end_window_s`.
func cooldown_ended() -> void:
	if is_over() or not is_out_of_drops() or end_window_left >= 0.0:
		return
	end_window_left = balance.get_float("level_end_window_s")


func end_window_running() -> bool:
	return end_window_left >= 0.0 and not is_over()


## The HUD score (wave points and the whale bonus included, 2.2).
func report_score(total: int) -> void:
	if is_over():
		return
	score = maxi(score, total)
	if goal_type == LevelBook.GOAL_SCORE and score >= goal_value:
		goal_met = true


## A creature of `size` was created by a merge or a Pearl (not by Shrink, not
## a drop: the game does not report those). Making the goal size or larger
## meets a Make goal; the creature need not stay.
func report_created(size: int) -> void:
	if is_over():
		return
	largest_made = maxi(largest_made, size)
	if goal_type == LevelBook.GOAL_MAKE and size >= goal_value:
		goal_met = true


## A Pop, Shrink or Wave now from the inventory was used. The free wave of a
## full meter is not reported (2.4).
func report_power_up_used() -> void:
	if not is_over():
		power_up_used = true


## True while the attempt has the free assist Pop and it is unused.
func assist_available() -> bool:
	return assist_active and not assist_used and not is_over()


## The free assist Pop was used: it counts as a power-up use (2.4, 2.5).
## False (nothing changes) when there was none to use.
func use_assist_pop() -> bool:
	if not assist_available():
		return false
	assist_used = true
	power_up_used = true
	return true


## A limit-line warning started (M1 section 5).
func report_warning_started() -> void:
	if not is_over():
		warning_started = true


## One frame after taps and power-ups: the goal, then the loss (`pile_lost`
## is the M1 loss rule firing this frame), then the end window. A win and a
## loss in the same frame is a win (2.2). Returns the outcome; a finished
## attempt keeps its first outcome.
func step(delta: float, pile_lost: bool = false) -> Outcome:
	if is_over() or not started:
		return outcome
	if goal_met:
		_win()
	elif pile_lost:
		_fail(Outcome.FAILED_PILE)
	elif end_window_left >= 0.0:
		end_window_left = maxf(end_window_left - maxf(delta, 0.0), 0.0)
		if end_window_left <= 0.0:
			if goal_type == LevelBook.GOAL_SURVIVE:
				goal_met = true
				_win()
			else:
				_fail(Outcome.FAILED_OUT_OF_DROPS)
	return outcome


## Abandons the attempt (Restart or Levels from Pause, 2.5, 9.2): nothing is
## written and the fail streak is unchanged.
func quit() -> void:
	if not is_over():
		outcome = Outcome.QUIT


## The stars this attempt earns if it is won now (2.4).
func stars_now() -> int:
	var mask: int = ProgressStore.STAR_CLEAR
	if not power_up_used:
		mask |= ProgressStore.STAR_NO_POWER_UPS
	if not warning_started:
		mask |= ProgressStore.STAR_CALM_WATER
	return mask


## The clear write of 9.2: stars (union), `f_<id>` = 0, `unlocked`,
## `tiers_paid` and every coin of 2.6 for bits that were 0, in one save.
func _win() -> void:
	outcome = Outcome.WON
	if is_daily():
		_win_daily()
		return
	if is_event:
		_win_event()
		return
	stars_earned = stars_now()
	var before: int = store.stars_mask(level_id)
	new_stars = stars_earned & ~before
	store.level_stars[level_id] = before | stars_earned
	store.level_fails[level_id] = 0
	store.unlocked = clampi(maxi(store.unlocked, index + 1), 1, maxi(store.level_count(), 1))
	if (new_stars & ProgressStore.STAR_CLEAR) != 0:
		coins_clear = _by_tier("level_clear_coins")
	var bonus_count: int = int((new_stars & ProgressStore.STAR_NO_POWER_UPS) != 0) + int((new_stars & ProgressStore.STAR_CALM_WATER) != 0)
	coins_stars = bonus_count * _by_tier("level_star_coins")
	if not store.is_tier_paid(tier) and _tier_cleared():
		store.tiers_paid |= 1 << (tier - 1)
		coins_tier = _by_tier("tier_clear_coins")
		tier_completed = true
	coins_earned = coins_clear + coins_stars + coins_tier
	economy.add_coins(coins_earned)
	store.save()


## The fail write of 9.2: `f_<id>` + 1, at the start of the sink. Once per
## attempt: a revived attempt that fails again adds nothing (m4 6.5).
func _fail(kind: Outcome) -> void:
	outcome = kind
	if is_daily() or fail_counted:
		# No penalty in a daily (12.1): nothing is written.
		return
	fail_counted = true
	if is_event:
		store.record_event_fail(level_id)
	else:
		store.level_fails[level_id] = mini(store.fails_in_a_row(level_id) + 1, ProgressStore.COUNT_MAX)
	store.save()


## A granted Revive after "Pile too high" (m4 6.5): the attempt goes on with
## its goal progress, score, drops and seed stream as they were; the end
## window, if it was running, starts again at its full length. Decision D10:
## a revived attempt earns neither ★ No power-ups nor ★ Calm water. Nothing is
## written (no coins for a revive). False unless the attempt failed by the pile.
func revive() -> bool:
	if outcome != Outcome.FAILED_PILE:
		return false
	outcome = Outcome.PLAYING
	revives += 1
	power_up_used = true
	warning_started = true
	if end_window_left >= 0.0:
		end_window_left = balance.get_float("level_end_window_s")
	return true


## A granted +5 drops after "Out of drops" (m4 6.6): the budget grows by
## `amount` for this attempt and the end window waits for the new last drop.
## It counts as help for ★ No power-ups only. False unless the attempt failed
## out of drops (a Survive level never does).
func add_extra_drops(amount: int) -> bool:
	if outcome != Outcome.FAILED_OUT_OF_DROPS or amount <= 0:
		return false
	outcome = Outcome.PLAYING
	extra_drops_taken += 1
	drops_max += amount
	end_window_left = -1.0
	power_up_used = true
	return true


## The daily clear (12.1): `daily_clear_coins` and `[daily] last_cleared` the
## first time on its date, nothing on a replay; no stars, no level coins, no
## unlock. One save, at the start of the celebration like a level clear.
func _win_daily() -> void:
	stars_earned = 0
	new_stars = 0
	coins_daily = Daily.pay_clear(store, economy, balance, daily_date)
	coins_earned = coins_daily
	store.save()


## The map clear (m5 6.5, 7.2): `c_E_nn`, `f_E_nn` = 0 and the first-clear
## coins in one write (`ProgressStore.record_event_clear` saves), at the start
## of the celebration; a replay pays 0. No stars, climb coins or unlock.
func _win_event() -> void:
	stars_earned = 0
	new_stars = 0
	coins_event = store.record_event_clear(level_id)
	coins_earned = coins_event


func _tier_cleared() -> bool:
	for id: String in book.tier_ids(tier):
		if not store.is_cleared(id):
			return false
	return true


func _by_tier(key: String) -> int:
	var values: PackedInt32Array = balance.get_int_array(key)
	return values[tier - 1] if tier >= 1 and tier <= values.size() else 0
