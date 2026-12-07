# Tide Merge M3 acceptance check (QA report)

Task: SOU-170 (M3-15). Build: `main` at `12dc9d9` (stages A to C merged: levels, map, HUD, overlays, Ocean Current, hungry shark, gifts, assist, Settings, log, fast test suite). Checked against `docs/design/m3-design.md` section 13 (M3-AC-1 to M3-AC-63), `docs/audio/m3-audio-spec.md` and `data/levels.json`. Run on the studio machine, Godot 4.6.3 stable, Windows, headless. No phone, no ears, no screen capture. No product code was changed.

## Verdict

**No criterion fails.** The 30 levels all load, start, apply the rules of their row and can be won and failed the way their goal says. 16 criteria stay UNVERIFIED because a clause needs a phone, ears, a look, a feature another Task is building, or has no test yet; the Board checks are in section 5.

Summary line: **63 criteria: 47 PASS, 0 FAIL, 16 UNVERIFIED.**

| Result | Criteria |
| --- | --- |
| PASS (47) | 1 to 15, 17 to 33, 36, 37, 39, 41, 42, 46, 49 to 51, 53 to 57, 61 |
| FAIL (0) | none |
| UNVERIFIED (16) | 16, 34, 35, 38, 40, 43, 44, 45, 47, 48, 52, 58, 59, 60, 62, 63 |

How to read a result. **PASS**: every clause was checked by a named test, by reading the code (said so), or both, and held. **FAIL**: a clause does not hold (none). **UNVERIFIED**: no clause failed, but at least one was not checked; the missing clause is named in the row. `*` after PASS: the criterion text of section 13 is older than a Board decision, and the row was checked against the Board's wording (section 2).

## 1. Commands and outputs

Run from the repository root, the commands of `AGENTS.md`, on the branch `SOU-170-tide-merge-m3-15-m3-qa-pass` (main `12dc9d9` plus the two new files).

- `godot --headless --path . --import`: ran to the end.
- `godot --headless --path . --quit`: exit 0, output only the version line (no error, no warning).
- `godot --headless --path . --script res://tests/run_tests.gd`: **`Results: 510 passed, 0 failed`**, exit 0, 185.6 s in total. Without the new file the suite is 506 tests (an earlier run with three of the four new tests gave 509, 174.6 s). The new file `tests/test_acceptance_m3.gd` has 4 tests and takes 35.5 s of those 185.6 s.
- The end-of-run Godot lines `ObjectDB instances leaked at exit` and `7 resources still in use at exit` appear as before; they are not test failures.
- The new tests use `user://test_acceptance_m3_*_<pid>.cfg/csv` only. `git status --short` after the run: only `tests/test_acceptance_m3.gd` and its `.uid` file.

New tests (all PASS):

```
PASS test_acceptance_m3.gd.test_every_level_loads_starts_and_applies_its_rules
PASS test_acceptance_m3.gd.test_every_level_can_be_won_and_fails_out_of_drops
BOT 1-1: won, 11 of 15 drops, score 14, largest made 4, 22 s of play
BOT 1-2: not won (outcome 3), 20 of 20 drops, score 26, largest made 4, 39 s of play
BOT 2-2: won, 26 of 28 drops, score 69, largest made 6, 47 s of play
BOT cleared 2 of 3 levels
PASS test_acceptance_m3.gd.test_a_greedy_scripted_player_plays_three_levels_with_real_taps
PASS test_acceptance_m3.gd.test_pop_shrink_and_wave_now_work_during_a_gust
```

## 2. Board decisions newer than the design text

Section 13 still reads as the 2026-12-06 design. The rows marked `*` were checked against these decisions instead (the designer Task is updating the text):

| Decision | Criteria affected | How it was checked |
| --- | --- | --- |
| Drops count merged into the goal pill (fixed width); no separate drops chip | 6, 48 | `test_level_hud`: the pill never resizes, clears score, Pause, hint pill, toast, Next, power-up button and fan at the three sizes; amber and draining ring still tested. The "chip bottom edge at most y 350" and "clear of the timer ring" clauses no longer exist as written. |
| Home on both level overlays | 49, 50 | `test_level_flow_ui.test_home_from_both_overlays`; the win buttons are Next level, Try again, Levels, Home (6-5: no Next level); the fail buttons are Try again, Levels, Home, Shop. |
| Ocean Book toast centred, floating up | 47 area | `test_level_hud.test_the_book_toast_shows_the_full_name_beside_the_goal_pill` (centred within 2 px, clear of the pill). "Floating up" is not asserted by a level test (the rise is in `test_ocean_book`, body not read): Board check. |
| No tilt buttons, motion only, no Tilt control setting | 20, 21, 54, 62 | `test_level_flow.test_tilt_is_motion_only_in_a_tilt_level`, `test_settings_has_no_tilt_control_and_debug_only_developer_controls`. The Buttons-mode clauses of AC-21 and AC-62 no longer apply. |
| Stronger current visuals | 34 | `test_current_view` (band, chevrons, streaks, wash, surge); the look is a Board check. |

## 3. The 30-level check (task item 2)

`tests/test_acceptance_m3.gd`, read straight from `data/levels.json` (not through `LevelBook`, so the loader is not trusted by the check that covers it), against `data/balance.json` for the mixes, tide presets, current strengths and hazard caps.

**Test 1, `test_every_level_loads_starts_and_applies_its_rules`**: for every level, `prepare_level` + `begin_play` succeed and the game is playing in level mode; and:

- goal type and number, `drops_max` (at most 120; Survive: goal drops equal the budget);
- a seeded queue with the row's mix weights; the first three pieces are 1, 1, 2; two builds of the same seed give the same 30 pieces; every gift is the stated special at exactly its piece number and after the opening;
- tide: on only when the row has one; `tide_low`, `tide_high`, `tide_period_s` equal the preset; start at high tide; the line stays inside 100 to 130 over 24 samples of the period;
- Tilt on only where the row says (all of tiers 5 and 6); drop timer on only where the row says, with its seconds; after the three opening drops the ring runs on the fourth piece only in a Timer level;
- Current: strength, `current_strength_g`, interval, first time and pattern from the row; at most 0.35 g;
- shark: interval and first time from the row;
- hazards per level at most `tier_hazard_cap` of its tier; the effective variant (None, Tilt, Tide, Both) from the rules;
- the events really run on the row's grid: with the level clock set 0.1 s before the due time, the Current's first arrow starts 2.0 s before `first_s`, pushes right, with the row's strength and a 2.0 s countdown; the shark's first visit starts at its `first_s` from the left with a 3.0 s warning and marks the plankton (levels with both a Current and a shark are restarted between the two checks so the scheduler's slots do not mix);
- 6 tiers of 5.

**Test 2, `test_every_level_can_be_won_and_fails_out_of_drops`**: for every level, a scripted player wins it as its goal says: Make, two pieces of size - 1 merged through the game's own merge path; Score, the goal added through the score keeper (the path a merge uses); Survive, every drop made with a real tap, then the 3.0 s end window runs out. In each case the win celebration starts, the outcome is WON, the file holds three stars and the next level open (`unlocked` = index + 1, capped at 30), and the attempt waits on its overlay. Then **Try again** restarts at once and all `drops_max` drops are made with real taps with the goal unmet: Make and Score levels fail "Out of drops" (the end window runs, the fail sink, `level_failed` with the reason); Survive levels fail "Pile too high" when the loss rule fires in the end window.

**Test 3, the scripted player with real taps** (1-1, 1-2 and the gift level 2-2): a greedy bot waits for the pile to settle and drops each piece on the lowest resting piece of the same size, otherwise at the left (small) or right (large). Result: **1-1 won, 2-2 won, 1-2 not won** (20 of 20 drops, score 26 of 100, out of drops). The bot is crude and is **not** evidence of difficulty: it does not plan a pile. It shows only that the levels are reachable with taps in the real physics and the goal is met there. Reaching a goal with a human's play is what the playtest (section 6) measures.

**What this does not show.** For Make and Score levels the win is scripted through the merge and score code, so it proves the wiring of the goal, the saves and the overlays for all 30 levels, not that a person can reach a Make 9 in 100 drops at crowded mix with a timer of 5.0 s. Survive levels are won by really dropping the budget, but into an empty pool, so the pile and the hazards do not play a part. Those are the playtest's questions.

Per tier (all 5 levels of a tier pass both tests):

| Tier | Levels, goals (drops) | Rules applied and checked |
| --- | --- | --- |
| 1 Shallows | 1-1 Make 4 (15), 1-2 Score 100 (20), 1-3 Make 5 (20), 1-4 Score 230 (30), 1-5 Make 6 (36) | gentle mix, no rule |
| 2 Sandbar | 2-1 Score 460 (45), 2-2 Make 6 (28, Pearl@12), 2-3 Make 7 (56), 2-4 Score 540 (50), 2-5 Make 7 (44) | base mix; shark 30 / 28 / 25 s from 20 s on 2-3 to 2-5 |
| 3 Tide Pools | 3-1 Score 490 (45), 3-2 Make 7 (52), 3-3 Score 680 (60), 3-4 Make 8 (80), 3-5 Score 900 (75, Pearl@40) | gentle tide (107 to 123 over 60 s) on 3-1, 3-2; standard (100 to 130 over 45 s) on 3-3 to 3-5 |
| 4 Open Water | 4-1 Make 7 (56), 4-2 Score 660 (55), 4-3 Make 8 (85), 4-4 Survive 60 (60), 4-5 Make 8 (76, Buoy@30) | lively mix; Current 1/20, 1/18, 2/18, 2/16, 2/16 from 12 s; gentle tide on 4-5 |
| 5 Kelp Reef | 5-1 Score 840 (60), 5-2 Make 8 (80), 5-3 Survive 70 (70), 5-4 Make 8 (70), 5-5 Score 1180 (80, Pearl@50) | heavy mix; Tilt; Current 2/18, 3/20, 2/14, 2/16, 3/18; shark on 5-3 and 5-5 (30 s); timer 8.0 s on 5-4, 7.0 s on 5-5 |
| 6 The Deep | 6-1 Make 8 (66), 6-2 Survive 90 (90), 6-3 Make 9 (120), 6-4 Score 1680 (100), 6-5 Make 9 (100, Pearl@45, Buoy@70) | crowded mix; Tilt; Current 2/18, 2/14, 1/20, 2/14, 3/12; tide S, none, G, F, S; shark on 6-2 (28 s) and 6-5 (25 s); timer 7.0, 6.5, 6.0, 5.5, 5.0 s |

## 4. Criteria

"Existing" means a test in the repository before this task (read, cited by file and name, and run). "New" means `tests/test_acceptance_m3.gd`. Files: `levels` = `test_levels`, `mode` = `test_level_mode`, `flow` = `test_level_flow`, `flow_ui` = `test_level_flow_ui`, `hud` = `test_level_hud`, `map` = `test_level_map_ui`, `cur` = `test_current`, `curv` = `test_current_view`, `shark` = `test_shark`, `sharkv` = `test_shark_view`, `prog` = `test_progress_store`.

### Levels, goals, budget

| ID | Result | Evidence |
| --- | --- | --- |
| M3-AC-1 | PASS | New test 1 (30 levels, 6 tiers of 5); `levels.test_the_levels_file_passes_every_check`, `test_unlocks_and_the_tier_bonus` (only 1-1 open on a new store, n opens n+1, an older clear changes nothing); `mode.test_main_starts_open_levels_only`; new test 2 (Try again after a win replays a cleared level) |
| M3-AC-2 | PASS | `levels.test_make_goal_wins_when_the_size_is_created` (a smaller one does not, size 4 wins, a larger one afterwards stays won); `mode.test_level_1_1_played_to_a_win`. Pearl and Shrink clauses by reading `game.gd`: `_pearl_merge` ends in `_complete_merge`, which calls `report_created` (line 1181); `_shrink_piece_by_power_up` never does |
| M3-AC-3 | PASS | `levels.test_score_goal_wins_at_the_target` (99 plays on, 100 wins); new test 2 (Score goals through the score keeper, the path wave points and the whale bonus use, `_on_score_changed` to `report_score`) |
| M3-AC-4 | PASS | `levels.test_survive_wins_when_the_end_window_ends` (60 drops, 3.0 s, a loss in the window fails); new test 2 (all Survive levels, win and pile fail in the window) |
| M3-AC-5 | PASS | `mode.test_level_1_1_out_of_drops` (Next empty, no new waiting piece, a tap drops nothing and is not kept, the window drains from 3.0 to 0, "out_of_drops"); `levels.test_out_of_drops_and_a_goal_met_in_the_window`; new test 2 (all 30 levels) |
| M3-AC-6 | PASS | `hud.test_the_drops_chip_turns_amber_and_pulses_from_five_left`, `test_after_the_last_drop_the_chip_shows_zero_with_a_draining_ring`; `levels.test_the_budget_counts_drops_not_buoy_returns`. Auto-drops count: `_auto_drop_held` goes through `_drop_held`, which calls `record_drop`. Chip is now in the goal pill (section 2) |
| M3-AC-7 | PASS | `mode.test_win_beats_loss_and_pile_fail` (pile fail sinks, "pile"); M1 loss tests unchanged and green (`test_loss_tracker`, `test_acceptance_core`) |
| M3-AC-8 | PASS | `levels.test_a_win_beats_a_loss_in_the_same_frame`; `mode.test_win_beats_loss_and_pile_fail` |
| M3-AC-9 | PASS | `levels.test_same_seed_same_pieces_every_attempt`, `test_a_buoy_return_does_not_shift_the_order`, `test_the_endless_queue_stays_unseeded` (two endless games differ); `mode.test_retry_gives_the_same_pieces`; new test 1 (opening 1, 1, 2 and the same 30 pieces for every level) |
| M3-AC-10 | PASS | `levels.test_a_level_mix_sets_the_draw_shares` (500 draws, within 5 points); new test 1 (each level's queue carries its mix's weights) |
| M3-AC-11 | PASS | `levels.test_check_1` to `test_check_9`, `test_checks_10_and_11_daily_list` (each names the id); `test_the_levels_file_passes_every_check`; new test 1 (budget at most 120 on all 30) |

### Stars, rewards, retry

| ID | Result | Evidence |
| --- | --- | --- |
| M3-AC-12 | PASS | `levels.test_stars_and_first_time_coins_of_1_1` (mask is a union), `test_assist_pop_counts_as_a_power_up`; `mode.test_assist_pop_and_power_up_star`; new `test_pop_shrink_and_wave_now_work_during_a_gust` (Pop, Shrink and Wave now each set `power_up_used`). The meter's free wave never reaches `_on_power_up_used` (`request_wave` is a different path); the Calm water link is `game.gd:930` (`report_warning_started`), read, and covered by `levels` through the runner |
| M3-AC-13 | PASS | `levels.test_stars_and_first_time_coins_of_1_1` (15, +5, +5, replay 0, fail 0), `test_unlocks_and_the_tier_bonus` (tier 1 pays 25 once); `mode.test_win_beats_loss_and_pile_fail` (only the first win paid) |
| M3-AC-14 | PASS | `levels.test_the_clear_is_saved_in_one_write_at_the_win`; `mode.test_level_1_1_played_to_a_win` (saved at the start of the celebration); new test 2 (every level's stars and `unlocked` read from the file at the win) |
| M3-AC-15 | PASS | `mode.test_retry_gives_the_same_pieces`; `flow.test_fail_shop_retry_same_pieces_and_home`; `levels.test_start_counts_attempts`; new test 2 (Try again is playing at once, on all 30). No life, energy or heart exists: a search of `scripts/`, `scenes/` and `data/` finds none |
| M3-AC-16 | UNVERIFIED | Headless clauses pass: `levels.test_assist_pop_counts_as_a_power_up` (after 3 fails, a quit does not raise the count, a clear clears it, `level_assist_after_fails` 0 gives none), `mode.test_assist_pop_and_power_up_star` (spends no item, removes ★ No power-ups). The **gift ribbon on the fan slot is built by another Task**: not checked |
| M3-AC-17 | PASS | `mode.test_level_1_1_played_to_a_win` (best stays 0, no M2 coin), `flow.test_pause_levels_and_back_go_to_the_map` (Levels logs `quit`, pays nothing, no fail), `test_fail_shop_retry_same_pieces_and_home`, `mode.test_retry_gives_the_same_pieces` (Restart: no fail) |

### The endless game

| ID | Result | Evidence |
| --- | --- | --- |
| M3-AC-18 | PASS | `hud.test_the_endless_hud_has_no_level_elements`; `flow_ui.test_home_from_both_overlays` (endless after levels has the Best pill and no goal pill); `mode.test_level_overrides_and_endless_restore` (no seed, tide and timer from the data file); `flow.test_log_has_the_11_1_columns` (`mode` endless); the whole M2 suite (`test_economy`, `test_m2_wiring`, `test_acceptance_m2`) green |
| M3-AC-19 | PASS | `flow.test_release_endless_is_always_variant_none`, `test_settings_has_no_tilt_control_and_debug_only_developer_controls`; `test_settings_store.test_a_release_build_ignores_the_saved_variant`; `mode.test_level_overrides_and_endless_restore` (the selector has no effect in a level) |

### Rules and the curve

| ID | Result | Evidence |
| --- | --- | --- |
| M3-AC-20 | PASS* | New test 1, all 30 rows (tier 1 no hazard; 3-1 gentle 107 to 123 over 60 s from high tide; tiers 5 and 6 Tilt; 5-4 timer 8.0 s). `levels.test_the_rows_of_3_4_carry_their_rules`. "No tilt buttons" now holds everywhere (section 2) |
| M3-AC-21 | PASS* | `flow.test_tilt_is_motion_only_in_a_tilt_level` (Motion, no button, an old Buttons value is ignored); `map.test_pause_in_level_mode_has_levels_last_and_no_home` (Recalibrate offered only in a Tilt level); new test 1 (Tilt on only in the rows that say so). The Buttons-mode clauses are obsolete (section 2) |
| M3-AC-22 | PASS | New test 1 (the ring runs on the fourth piece with the level's seconds, in every Timer level, and not elsewhere); `test_drop_timer.test_level_override_turns_the_timer_on_and_sets_its_length`, `test_opening_pieces_and_specials_have_no_timer` and the M1 timer tests (auto-drop at the centre, warning, freeze, resume minimum); `map.test_the_start_card_shows_tier_level_goal_drops_chips_and_star_slots` (Timer chip with seconds); `mode.test_level_overrides_and_endless_restore` (endless has no timer after a level) |
| M3-AC-23 | PASS | New test 1 (preset values, start at high tide, the line inside 100 to 130 over the period, on all 10 levels with a tide: 3-1 to 3-5, 4-5, 6-1, 6-3, 6-4, 6-5); `levels.test_check_8_tide`; `test_specials` (Buoy float 132 above the 130 high tide) |
| M3-AC-24 | PASS | `levels.test_check_4_hazard_cap` (a tier-1 shark is rejected); new test 1 (all 30 within the cap) |

### Ocean Current

| ID | Result | Evidence |
| --- | --- | --- |
| M3-AC-25 | PASS | `cur.test_grid_telegraph_lead_and_pattern`, `test_level_4_1_timing` (arrow at 10 s, gust at 12 s), `test_opening_delays_then_skips`, `test_opening_and_out_of_drops_block`; `curv.test_warning_chevrons_and_direction`, `test_game_arrow_and_cues` (`current_warn`); new test 1 (the first arrow of every Current level, 2.0 s ahead, direction and strength) |
| M3-AC-26 | PASS | `cur.test_gust_shape_and_strengths` (2.0 s, 0.3 s ramps), `test_push_and_immune_pieces` (plankton pushed and keeps its place), `test_stronger_pushes_further` |
| M3-AC-27 | PASS | `cur.test_push_and_immune_pieces` (a falling piece lands at the tapped x within 0.01 in a gust), `test_level_4_1_timing` (the waiting piece is not pushed). Next is a preview, not a pool piece: no force reaches it |
| M3-AC-28 | PASS | `cur.test_push_and_immune_pieces` (Jellyfish still, lifted piece straight, Pearl pushed) |
| M3-AC-29 | PASS | `cur.test_loss_freeze_and_grace`, `test_loss_timer_frozen_in_game` (frozen, not reset, 1.5 s grace) |
| M3-AC-30 | PASS | `cur.test_grid_telegraph_lead_and_pattern` (every 20 s, right then left), `test_pause_freezes_the_arrow` (clock and countdown frozen, a full 2.0 s arrow after Resume); `curv.test_gust_stops_on_pause`. The gust advances only in play ticks (`_update_events`, `game.gd:1808`) |
| M3-AC-31 | PASS | `cur.test_whale_cancels_the_gust` (the schedule goes on); `curv.test_whale_cancels_arrow_and_sound` |
| M3-AC-32 | PASS | `cur.test_tilt_sum` (net 0.07 g against strength 3, additive along, ratio within 0.05), `test_gust_shape_and_strengths`; new test 1 (every level's strength at most 0.35 g) |
| M3-AC-33 | PASS | New `test_pop_shrink_and_wave_now_work_during_a_gust` (in 4-1 with a gust running: Pop, Shrink and Wave now each work and spend one item, the gust goes on, the sweep starts); the sweep itself is the M2 sweep (`test_wave_meter`, `test_wave_sweep_view`) and is not touched by the gust code |
| M3-AC-34 | UNVERIFIED | `curv.test_reduce_motion` (arrow and chevrons stay, streaks off), `test_streaks_in_the_gust` (at most 30 alive). **Not checked:** the arrow with Sound off (no test), and **60 fps with 80 pieces in a gust (needs a phone)** |

### Hungry shark and events

| ID | Result | Evidence |
| --- | --- | --- |
| M3-AC-35 | UNVERIFIED | `shark.test_visit_timing_and_bite` (3.0 s warning, first visit from the left, target marked, `shark_warn`), `test_entry_walls_alternate`; `sharkv.test_warning_from_the_left`, `test_warning_from_the_right`, `test_marker_size_and_pulse`, `test_marker_goes_with_the_target`; new test 1 (the first visit of all 7 shark levels). **Not checked:** the marker is "not white, not the limit line's red" and the ring-with-fin look (a look: Board) |
| M3-AC-36 | PASS | `shark.test_target_rule_and_immunities` (plankton from the left, crab from the right, puffer, specials, falling, held, lifted and claimed pieces immune), `test_target_ties`. The waiting and Next pieces are not pool pieces |
| M3-AC-37 | PASS | `shark.test_visit_timing_and_bite` (removed at 3.0 s, `shark_gulp` once, no score, coins, combo, meter, merge, book count or goal change, nothing else touched); `sharkv.test_bite_pose_and_burps` (8 bubbles). The 40 ms haptic: see M3-AC-59 |
| M3-AC-38 | UNVERIFIED | `shark.test_pop_denies` (`ui_tap` at 1.4, nothing removed, `shark_denied` counted), `test_merge_denies`. **No test:** a Shrink or a growth past size 4, and a Wave sweep, taking the target |
| M3-AC-39 | PASS | `shark.test_no_target_retries` (no visit, retry at 26 s) |
| M3-AC-40 | UNVERIFIED | `shark.test_visit_never_locks_input`, `test_loss_before_the_bite` (a loss in the bite frame ends the game before the bite). **No test:** a tap or power-up in the bite frame winning, and the bite never causing a loss in its own frame |
| M3-AC-41 | PASS | `shark.test_scheduler_shares_with_the_current`, `test_no_frame_with_arrow_and_marker` (5-3), `test_opening_blocks_the_visit`; `cur.test_one_telegraph_at_a_time` (gap 1.0 s, at most 6.0 s, then skipped) |
| M3-AC-42 | PASS | `shark.test_whale_cancels_the_visit`, `test_pause_freezes_the_warning`; `sharkv.test_pause_freezes_the_view` |
| M3-AC-43 | UNVERIFIED | `levels.test_gifts_arrive_at_their_piece_number` (2-2 piece 12 is a Pearl), `test_check_9_gifts`; new test 1 (all 6 gifts of 5 levels at their piece number, none in the opening). **The ring and sparkle around Next are built by another Task: not checked** |
| M3-AC-44 | UNVERIFIED | `sharkv.test_bite_pose_and_burps` shows a popped bubble and 8 bubbles only. "No bite mark, blood, remains or death animation" is a visual check: Board |

### Screens

| ID | Result | Evidence |
| --- | --- | --- |
| M3-AC-45 | UNVERIFIED | `map.test_the_menu_has_levels_above_play_at_the_three_sizes` (952 px, 170 to 190 px tall, centre 56%, Play 70% and at least 200 px, row 82%, gap at least 48 px at 1920, 2400 and 2640), `test_the_levels_button_shows_the_star_total_the_focus_order_and_the_entry_time` (focus order, "n / 90", entry 0.49 s, a press during the entry is lost). **Not asserted:** the 0.69 s lock after Home (no constant or test named 0.69), and the notch and gesture-bar insets (only the row margin is checked) |
| M3-AC-46 | PASS | `map.test_the_map_has_six_tier_panels_tier_one_at_the_bottom`, `test_a_reached_tier_has_five_136_px_nodes_in_two_rows...`, `test_nodes_show_locked_open_cleared_and_finale...`, `test_the_map_opens_with_the_first_uncleared_level_in_the_lower_half...`, `test_a_locked_node_shakes_and_does_nothing...`, `test_android_back_steps_card_to_map_to_menu` |
| M3-AC-47 | UNVERIFIED | `map.test_the_start_card_shows_tier_level_goal_drops_chips_and_star_slots`, `test_the_first_time_line_shows_once_per_rule...` (cleared by Reset progress), `test_start_and_back_on_the_card...`; `flow.test_map_start_win_and_next_level_opens_the_next_card` (the 0.2 s cross-fade). **No test:** a touch during the fade drops nothing |
| M3-AC-48 | UNVERIFIED | `hud.test_the_goal_pill_takes_the_best_pills_place_at_the_three_sizes`, `test_the_drops_part_is_in_the_goal_pill_and_clears_everything_at_the_three_sizes`; `curv.test_band_place_and_scale` (band y 380 to 550, pool width), `test_never_catches_touches`. **Not asserted:** the drops part against the drop timer ring, and the band "above the highest line and below the waiting puffer" (a look on a phone: Board). The separate chip of the criterion no longer exists (section 2) |
| M3-AC-49 | PASS* | `flow.test_win_celebration_locks_input_and_pops_smallest_first` (1.0 s), `test_star_and_tier_clear_cues`; `hud.test_the_stars_fill_0_3_s_apart_with_the_coin_cue_then_the_coins_count_up`, `test_the_win_overlay_on_a_replay_tier_clear_and_the_last_level` ("+0", tier row only on a tier clear, no Next level on 6-5), `test_the_win_buttons_emit_and_back_goes_to_the_map`; `flow.test_map_start_win...` (Next level opens the next card). Home added (section 2) |
| M3-AC-50 | PASS* | `hud.test_the_fail_overlay_shows_the_cause_and_the_goal_progress` (cause lines, no coin row), `test_the_fail_overlay_layout_matches_game_over_at_the_three_sizes`; `flow_ui.test_fail_overlay_shop_and_try_again` (Shop returns to the overlay). Order is Try again, Levels, Home, Shop (section 2) |
| M3-AC-51 | PASS | `map.test_pause_in_level_mode_has_levels_last_and_no_home`; `flow.test_pause_levels_and_back_go_to_the_map` (Levels abandons, `quit`, no coins); `mode.test_level_clock_freezes`; `cur.test_pause_freezes_the_arrow`, `shark.test_pause_freezes_the_warning`; tide, timer and physics freeze with the tree pause (M1 tests) |
| M3-AC-52 | UNVERIFIED | `map.test_android_back_steps_card_to_map_to_menu`; `flow_ui.test_back_on_both_overlays_goes_to_the_map`; `flow.test_pause_levels_and_back_go_to_the_map` (ignored in the celebration and the sink). **No test:** Back in a level game opens Pause and Back in Pause resumes |
| M3-AC-53 | PASS | `map.test_no_level_screen_has_an_ad_and_the_map_takes_no_game_input`; a search of `scripts/` finds `AdService` only in its own file (no caller) |

### Settings, save, log

| ID | Result | Evidence |
| --- | --- | --- |
| M3-AC-54 | PASS* | `flow.test_settings_has_no_tilt_control_and_debug_only_developer_controls` (release: no variant selector or level buttons; debug: selector, Unlock all, Clear level progress with confirm); `test_economy.test_reset_best_score_leaves_progress_alone`. The Tilt control is gone (section 2) |
| M3-AC-55 | PASS | `prog.test_a_version_1_file_loads_unchanged_and_gains_empty_level_data` (next write is version 2), `test_corrupt_empty_or_versionless_file_loads_the_backup`, `test_bad_file_and_bad_backup_give_the_first_launch_state`, `test_level_values_out_of_range_are_clamped` |
| M3-AC-56 | PASS | `prog.test_level_sections_round_trip` (levels, unlocked, tiers_paid, rules_seen, daily date), `test_clear_level_progress_and_unlock_all`; `map.test_the_first_time_line_shows_once_per_rule...` |
| M3-AC-57 | PASS | `flow.test_log_has_the_11_1_columns` (22 + 11 in order, `ended` clear, out_of_drops, quit; endless row has `mode` endless and empty level columns; effective variant); `test_playtest_log.test_an_old_shorter_log_is_appended_to_not_rewritten`; `flow.test_fail_shop_retry...` (`loss`) |

### Audio, feel, haptics

| ID | Result | Evidence |
| --- | --- | --- |
| M3-AC-58 | UNVERIFIED | `flow.test_level_clear_is_a_loaded_cue`, `test_level_clear_waits_for_the_whale_chord`; `shark.test_cues_registered`; `curv.test_current_cue_files`, `test_gust_stops_on_pause`, `test_restart_and_endless_clear_the_arrow`; `flow.test_star_and_tier_clear_cues` (Sound off plays nothing). **No test:** `current_gust` stopping on Levels and Game Over, Sound off for `current_*` and `shark_*`, and no game cue on the menu or map. **How they sound is a Board check** |
| M3-AC-59 | UNVERIFIED | Data values match: `haptic_gust_ms` 30, `haptic_bite_ms` 40, `haptic_level_clear_ms` 120, `haptic_star_ms` 20; `game.gd` `_haptic` calls them under `settings.haptics`. `Input.vibrate_handheld` is not observed by any test; a phone is needed |

### Twists with the M2 features

| ID | Result | Evidence |
| --- | --- | --- |
| M3-AC-60 | UNVERIFIED | Run: Pop, Shrink and Wave now in a gust (new test); a Pop and a merge against the shark (`shark.test_pop_denies`, `test_merge_denies`); the book unlocks in levels (the `mode`, `levels` and `flow` tests pay no book coin because the entries are pre-unlocked, so the unlock **in a level** is not asserted). **Not run in a level with each hazard:** a Buoy lift and hop, a Jellyfish, the wave meter, a book unlock. The 56 M2 criteria in the endless game: the whole M2 suite is green |
| M3-AC-61 | PASS | `flow.test_star_and_tier_clear_cues` (`level_clear` at 1.15, `book_unlock` 0.25 s later); `flow_ui.test_tiers_one_to_three_play_end_to_end` |
| M3-AC-62 | UNVERIFIED | Needs a phone and a thumb. Buttons mode no longer exists (section 2), so the run is now "each level of tiers 5 and 6 with the phone motion, one thumb": Board |

### Daily challenge (if built)

| ID | Result | Evidence |
| --- | --- | --- |
| M3-AC-63 | UNVERIFIED | **Not built** (Stage D, optional). Only the hooks exist: the `daily` list and checks 10 and 11 (`levels.test_checks_10_and_11_daily_list`), `daily_last_cleared` in the save (`prog.test_level_sections_round_trip`), `daily_clear_coins` 40 in the data, the log's `daily` mode value, a menu dot hook that a test asserts stays off. No Today card, date picker, date seed or payout exists |

## 5. Defects and Board checks

### Defects

**None.** No criterion fails and none of the new tests fails because of a product defect. Observations for the Board (not defects):

| Id | Criterion | Observation | Severity |
| --- | --- | --- | --- |
| O1 | all | Section 13 text is older than five Board decisions (section 2). A row such as AC-6, AC-21, AC-48 and AC-62 cannot be read as written until the designer Task lands. | info |
| O2 | 38, 40, 45, 47, 52, 58, 60 | Clauses with no automated test (named in the rows). They are cheap headless checks; a follow-up Task can add them. | info |
| O3 | 63 | The daily challenge is not built. If the Board wants it in M3, it is a Stage D Task; if not, the criterion is out of scope. | info |
| O4 | playtest | The crude bot clears 1-1 and 2-2 and not 1-2 (score 26 of 100 in 20 drops, out of drops). That says nothing about a person, but 1-2 (Score 100 in 20 drops, gentle mix) is the level to watch first in the playtest. | info |

### Board checks (phone, sound, feel)

1. **60 fps with 80 pieces in a gust** on the target phone (AC-34); the gust streaks and wash read well at the stronger current look.
2. **Reduce Motion and Sound off** during a gust: the arrow and chevrons carry the warning alone (AC-34).
3. **Shark look:** marker ring with fin icon (not white, not the limit line's red), silhouette entry from the left then the right, the gulp as a popped bubble with no bite mark, no remains (AC-35, 44).
4. **Sounds:** `current_warn`, `current_gust`, `shark_warn`, `shark_gulp`, `level_clear` (and its 1.15 pitch with `book_unlock` on a tier clear); `current_gust` stops on Pause, Levels and Game Over; nothing plays on the menu or map (AC-58, 61).
5. **Haptics:** 30 ms gust start, 40 ms bite, 120 ms goal met, 20 ms each star, none with Haptics off (AC-59).
6. **Menu and screens at 1080 x 1920, 2400 and 2640 with a notch and a gesture bar:** Levels and Play, the map, the start card, the goal pill with the drops part clear of the timer ring, the arrow band between the waiting puffer and the highest line (AC-45, 48).
7. **Ocean Book toast** centred and floating up; **Home** on both overlays (section 2).
8. **Tilt with one thumb:** each level of tiers 5 and 6 once with phone motion, one thumb (AC-62); whether the Current can be answered with the tilt as designed.
9. **A touch during the 0.2 s fade after Start** drops nothing; **Android Back** opens and closes Pause in a level (AC-47, 52).
10. **The gift ring around Next and the assist Pop slot ribbon**, when the parallel Task lands (AC-16, 43).

## 6. Level playtest plan (design 11.2)

**Who and how.** 6 to 10 testers who play casual mobile games. Each plays the climb from `1-1` for 30 minutes on a phone build, then any tier they reached again on request. The order is fixed, so no counterbalancing. A facilitator watches and does not coach. Testers who reach `6-5` stop there. Each tester starts from a new install (Settings, Reset progress between testers on a shared phone).

**What the log measures.** The playtest log (design 11.1) appends 11 columns after the 22 old ones: `mode` (endless, level, daily), `level_id`, `attempt_no`, `stars` (mask earned this attempt, 0 to 7), `drops_left`, `warnings`, `gusts`, `shark_visits`, `shark_bites`, `shark_denied`, `rules`. `ended` is `clear`, `loss` (pile), `out_of_drops` or `quit`; `variant` is the effective variant; `auto_drops` counts only in Timer levels; `coins_earned` is the level coins. Each tester exports the log (Settings, Export log) at the end; the analysis reads one row per attempt.

**Targets and what to do when a level misses** (from 11.2):

| Measure | Target | If it misses |
| --- | --- | --- |
| First-try clear rate per tier | **T1 85% · T2 70% · T3 65% · T4 55% · T5 45% · T6 35%** | Under target by more than 10 points on a level: raise `drops_max` by 10% (Make) or lower `score` by 10% (Score). Over target by 20 points: tighten the same way. |
| Attempts to clear (median) | 1 to 4 on every level | Above 4: the level is a wall; ease it first, then the tier. |
| Level duration (median) | 0.5 to 4.2 minutes | Outside: change `drops_max`. |
| Failures by cause | Pile and out of drops both present in every tier | Only out of drops: the pile never threatens, the level is a count; raise the goal. Only pile: the budget is not a pressure; lower `drops_max`. |
| Gusts followed by a loss within 5 s | At most 10% | Above 10%: lower the strength one step or lengthen `interval_s` by 4 s. |
| Shark visits denied | 20% to 60% | Above 60%: the marker is too easy to answer; below 20%: lengthen `shark_warn_s` to 4.0. Losses within 10 s of a bite above 1 in 5: raise the shark interval by 5 s. |
| Auto-drop rate in Timer levels | 2% to 8% | Above 8%: raise `drop_timer_s` by 1 s for that level. |
| Share of clears with ★★★ | 5% to 40% | Outside: too hard or too easy to keep a pile calm; check the tide line and the grace. |
| Tilt use in Tilt levels | The facilitator notes whether testers tilt on purpose in 5-1 and 5-2 | Nobody tilts: the current is too weak in tier 5, or Tilt is not understood; add the Tilt explainer to 5-1 and re-test. |

**The facilitator also notes:** whether a tester understood a rule from its start card alone; whether a tester let the shark take a piece on purpose; whether a tester asked for a "continue" after a fail (input for 12.4).

**Where to look first** (from this QA pass): `1-2` (the crude bot failed it; Score 100 in 20 drops); the first level of each new rule (`2-3`, `3-1`, `4-1`, `5-1`, which are meant to be the easiest of their tier); the timer tier (`5-4`, `5-5`, `6-x`: 5.0 s is the floor); `6-3` (120 drops, about 4.2 minutes, the longest). The Make goals of tiers 5 and 6 are the least certain, because no one has played them: the numbers are estimates from the mass arithmetic, not measurements.
