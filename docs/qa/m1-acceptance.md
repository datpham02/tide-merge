# Tide Merge M1 acceptance check (QA report)

Task: SOU-113. Build: `main` at `e0bf03b` merged into this branch (first run was on `09df4b1`; SOU-120 added the swaps column) (core, UI, Android build, tap to drop and the drop timer, main menu flow). Checked against `docs/design/m1-design.md` section 13 as revised up to revision 4 (47 items). Run on the studio machine, Godot 4.6.3 stable, Windows. No phone was used.

## Verdict

**Not ready for playtest until D4 is fixed.** D1 (the missing `drop_timer_swaps` column) is already fixed on `main` (SOU-120) and re-checked here: items 31 and 41 now PASS. The only fix needed before the playtest is **D4** (the ring's warning red equals the limit line's red), plus the Board's phone checks in section 6. The rules of the game themselves hold: of the 47 items, 37 PASS, 3 FAIL (D3, D4, D5), 7 UNVERIFIED (they need a phone, a screen or audio).

Board decisions of 2026-12-04:
- **D4: fix before the playtest.** A separate `ui-designer` task changes the ring's warning colour to a warm amber or orange and flips the D4 pin. Item 23 stays FAIL: fix in a follow-up task, Board 2026-12-04.
- **D3 and D5: accepted for the playtest, fixed later** in SOU-125 (menu animation and the Home placement). Items 42 and 47 stay FAIL, accepted by the Board for the playtest; the pins stay.
- **D2:** the designer's ruling stands (accepted, no fix).

| Result | Items |
| --- | --- |
| PASS (37) | 1 to 6, 8 to 10, 12, 13, 15 to 22, 24 to 29, 31 to 35, 37 to 41, 43, 44 |
| FAIL (3) | 23 (D4, fix in a follow-up task, Board 2026-12-04), 42 (D5, FAIL, accepted by the Board for the playtest), 47 (D3, FAIL, accepted by the Board for the playtest) |
| UNVERIFIED (7) | 7, 11, 14, 30, 36, 45, 46 |

How to read a result. **PASS**: every clause of the item was checked by a test, by frames, or by a search, and held. **FAIL**: a clause does not hold; the defect is listed below. **UNVERIFIED**: no clause failed, but at least one clause needs something this run does not have (a phone, a pair of eyes on a live screen, audio). The "Evidence" column says which. "Dev test" means a test that already existed in the repository; I read it and ran it, I did not write it. "Acc. test" means a test I added in `tests/test_acceptance_*.gd`.

## 1. Commands and outputs (`main` plus this branch's new tests)

The commands are the ones in `AGENTS.md`, run from the repository root.

`godot --headless --path . --import` ran to the end (scanned the project, registered 66 global classes, "DONE" on every step). It leaves 60 untracked `*.svg.import` and `*.png.import` files under `art_src/` (see observation O4); they are not part of this change.

`godot --headless --path . --quit` (smoke check), before and after the new tests. The whole output:

```
Godot Engine v4.6.3.stable.official.7d41c59c4 - https://godotengine.org
```

No error, no warning, exit 0.

`godot --headless --path . --script res://tests/run_tests.gd`

- On `main`, before any change: `Results: 113 passed, 0 failed`, exit 0.
- With the two new test files registered: `Results: 138 passed, 0 failed`, exit 0 (no failing tests; 25 new tests, 16 in `test_acceptance_core.gd` and 9 in `test_acceptance_touch.gd`). The new lines of the final run:

```
PASS test_acceptance_core.gd.test_design_chain_and_tunables_match_the_data_file
PASS test_acceptance_core.gd.test_a_changed_value_in_the_file_changes_the_live_game
PASS test_acceptance_core.gd.test_drop_sizes_shares_and_the_opening_sequence
PASS test_acceptance_core.gd.test_swap_draw_is_never_equal_or_smaller_and_matches_the_section_4_table
PASS test_acceptance_core.gd.test_creating_a_blue_whale_clears_the_pool_and_scores_500_plus_10_per_piece
PASS test_acceptance_core.gd.test_settled_piece_over_the_line_ends_the_game_after_2_seconds_and_warns_from_half_a_second
PASS test_acceptance_core.gd.test_a_piece_passing_the_line_while_falling_does_not_end_the_game
PASS test_acceptance_core.gd.test_tilt_buttons_slide_pieces_and_motion_obeys_the_deadzone_and_full_angle
PASS test_acceptance_core.gd.test_variant_none_has_a_static_line_at_115_and_no_tilt_effect
PASS test_acceptance_core.gd.test_tide_line_follows_the_45_second_sine_from_high_tide_and_the_loss_rule_follows_it
PASS test_acceptance_core.gd.test_pause_freezes_physics_loss_timer_and_tide_and_resume_changes_nothing
PASS test_acceptance_core.gd.test_a_lost_game_appends_one_correct_line_to_the_playtest_log
PASS test_acceptance_core.gd.test_drop_timer_on_the_real_clock_ring_warning_swap_and_the_idle_climb_to_a_puffer
PASS test_acceptance_core.gd.test_drop_timer_is_frozen_not_reset_in_pause_background_celebration_and_game_over
PASS test_acceptance_core.gd.test_known_defect_d4_the_drop_timer_warning_red_is_the_limit_line_red
PASS test_acceptance_core.gd.test_playtest_log_has_the_drop_timer_swaps_column_after_drops_and_a_swap_is_not_a_drop
PASS test_acceptance_touch.gd.test_a_real_tap_drops_at_the_touch_x_clamped_and_straight_down
PASS test_acceptance_touch.gd.test_controls_and_the_hud_band_drop_nothing_by_real_touch
PASS test_acceptance_touch.gd.test_one_finger_rule_and_two_thumbs_by_real_touch
PASS test_acceptance_touch.gd.test_touches_in_pause_settings_the_sink_and_game_over_drop_nothing
PASS test_acceptance_touch.gd.test_a_real_tap_in_the_cooldown_is_kept_and_the_latest_x_wins
PASS test_acceptance_touch.gd.test_a_tap_kept_in_the_cooldown_is_discarded_when_pause_opens
PASS test_acceptance_touch.gd.test_menu_play_settings_pause_and_home_by_real_touch
PASS test_acceptance_touch.gd.test_known_defect_d3_menu_entry_is_one_pop_and_play_neither_fades_in_nor_breathes
PASS test_acceptance_touch.gd.test_menu_layout_at_the_three_phone_sizes
Results: 139 passed, 0 failed
```

Re-run on 2026-12-04 after merging `origin/main` (`e0bf03b`) and replacing the D1 pin with a real check: `Results: 139 passed, 0 failed`, exit 0 (the Board's run of the merged branch before this change had 138 passed and 1 failed, the D1 pin, as designed).

The same run prints two engine messages that are not test failures: the expected `Balance: user://does_not_exist.json does not exist` (a test that loads a missing file on purpose) and, once, `Condition "p_elem->_root" is true. at: add (./core/templates/self_list.h:46)` (observation O3).

Run time matters: the suite takes about 3 min 10 s (Board run), most of it in the real-clock drop timer and tide tests. The watchdog in `tests/run_tests.gd` was 300 s; the Board approved raising `WATCHDOG_SECONDS` to 600 on 2026-12-04 (the one line outside the registration-only rule), done in this change.

Visual check: `godot --path . --write-movie .godot/m1menu.png --quit-after 60` wrote 60 frames (540x960, the movie size; the engine scaled the 1080x1920 viewport). Frames 0, 6, 15 and 59 were opened (the other frames were not); they back items 35, 36 and 47 below. `.godot/` is not committed.

Real touches. The new touch tests send `InputEventScreenTouch` and `InputEventScreenDrag` through `Input.parse_input_event`, then wait two process frames, the same way `test_menu_flow.gd` does. Direct handler calls are used only for one clause, noted in item 5 and 19.

## 2. The 47 items

| # | Item (short) | Result | How checked | Evidence |
| --- | --- | --- | --- | --- |
| 1 | Tap drops at the tap's x, zero velocity, clamped, straight down | PASS | Acc. test, real touches | `test_a_real_tap_drops_at_the_touch_x_clamped_and_straight_down`: far left tap puts the edge 1 unit from the left wall, centre tap at the centre, a tap in the right screen margin 1 unit from the right wall; velocity is zero at the drop; the largest sideways drift before the first contact was under 0.5 px. Note O2: `drop_snap_visual_s` is 0 in the data file (design says 0.08); the collider behaviour in the item is unaffected. |
| 2 | Equal pieces merge at the midpoint, score as the table, plankton scores 0 | PASS | Acc. + dev tests | `test_design_chain_and_tunables_match_the_data_file` (the design table typed in: radii, scores 0,1,3,6,10,15,21,28,36,45,55, weights); dev `test_game_physics` and `test_merge_rules` (merge, midpoint, no triple); `test_a_lost_game_appends_one_correct_line_to_the_playtest_log` (two dropped plankton merge, score 1). |
| 3 | Only sizes 1 to 5 appear; shares within 5 points over 500 drops | PASS | Acc. test | `test_drop_sizes_shares_and_the_opening_sequence`: 8 live drops, every waiting and Next piece in 1 to 5; 5000 queue draws, each share within 5 points of 30/28/20/14/8, no other size. |
| 4 | First three pieces are plankton, plankton, shrimp, every game | PASS | Acc. test | Same test: seen live in a fresh game and again after Restart. |
| 5 | Blue whale clears the pool, 500 plus 10 per piece | PASS | Acc. test | `test_creating_a_blue_whale_clears_the_pool...`: two whales merge with 3 plankton in the pool; score is 55 + 500 + 10 x 4 = 595 (the blue whale counts as a piece); the pool is empty after the 1.2 s celebration and play resumes. Input lock during it: direct pointer call in this test, real touch for the other locked states (item 19), dev test `test_touch_down_during_whale_celebration_never_drops`. |
| 6 | Settled piece over the line 2.0 s ends the game; falling piece does not; flash from 0.5 s | PASS | Acc. tests | `test_settled_piece_over_the_line_ends_the_game...`: no warning at 0.4 s, warning at 0.6 s, still playing at 1.8 s, sinking by 2.2 s, Game Over, one log line. `test_a_piece_passing_the_line_while_falling...`: the loss timer stays 0 while a piece falls from 160 units. The drawing of the flash was not looked at on a live screen; the test reads the loss state that drives it. |
| 7 | Tilt: 20 degrees or more slides; under 4 degrees nothing; Buttons the same force | UNVERIFIED | Acc. test (desktop) | `test_tilt_buttons_slide_pieces_and_motion_obeys...`: a held right button gives lateral 0.35 g and slides a resting piece; in Motion mode (accelerometer injected with `Input.set_accelerometer`) 3 degrees moves nothing (under 0.5 px in 1 s) and 25 degrees reaches the full force and slides. The real phone sensor and its sign are not checked: needs the Board on a phone. |
| 8 | Tide: 100 to 130 over 45 s from high tide, indicator, loss follows the line | PASS | Acc. + dev tests | `test_tide_line_follows_the_45_second_sine...`: the game starts at 130 and the live line matches 115 + 15 cos(2 pi t / 45) within 0.05 units every tick; a piece pinned at 126 units ends the game at 7.4 s (5.36 s crossing + 2 s grace). Dev `test_tide` covers the 100 and 130 extremes and the full period. The tide indicator is switched on for the line (asserted); its drawing was not looked at on a live screen. |
| 9 | None: static line at 115, no tilt effect | PASS | Acc. test | `test_variant_none_has_a_static_line_at_115...`: 3 s at 115.0, tide time 0, no indicator, a held tilt button moves a resting piece by under 0.5 px. |
| 10 | Pause freezes physics, loss timer, tide; Resume changes nothing | PASS | Acc. test | `test_pause_freezes_physics_loss_timer_and_tide...`: 3 s paused, loss timer, tide time, line height, play time and a falling piece's y are all unchanged; after Resume they continue from the same values. |
| 11 | Each finished game appends one correct line; Export log opens the share sheet | UNVERIFIED | Acc. test; code read | The line: `test_a_lost_game_appends_one_correct_line...` checks every column (variant, tilt `off` for Tide, duration, score, largest, merges, drops, ended `loss`) and that there is one line; it passes, including the swaps column (D1, fixed by SOU-120). Export: on Android the code calls `OS.shell_open` on the file, not a share sheet (code comment: M1 fallback); that is a phone check (O6). |
| 12 | No ad, ad button or ad SDK call | PASS | Repository search | Section 3 below. |
| 13 | Every tunable is read from the data file | PASS | Acc. + dev tests | `test_design_chain_and_tunables_match_the_data_file` (21 numbers typed from the design equal the file) and `test_a_changed_value_in_the_file_changes_the_live_game` (`limit_line_height` 90 moves the live line to 90; `drop_cooldown_max` 0.2 brings the next piece up after 0.2 s, the default does not); dev `test_balance`. |
| 14 | Portrait only, 60 fps on a mid-range 2022 phone with 80 pieces | UNVERIFIED | Config read | Portrait: `project.godot` has `window/handheld/orientation=1`, dev `test_project_is_portrait` passes. 60 fps with 80 pieces needs a phone: `docs/build/android.md` section "Performance check" says how. |
| 15 | Touch-down drops; lifting or moving drops nothing | PASS | Acc. test, real touches | Same test as item 1: a finger moved with no press moves and drops nothing; after the touch-down the piece is falling with the finger still down; moving the finger and lifting it drop nothing more (drops stays 1). |
| 16 | No aiming: waiting piece at the top centre every time; no guide line | PASS | Acc. test; search | Same test: the first piece and the next piece after a far-left drop are at the centre x; a finger move does not move the waiting piece; the game scene has no node with "guide" in its name and no script mentions a guide line. |
| 17 | Controls and the HUD band never drop; the margin and below the floor do | PASS | Acc. test, real touches | `test_controls_and_the_hud_band_drop_nothing_by_real_touch`: a real tap on Pause opens Pause and drops nothing; a tap on Resume resumes and drops nothing; a held tilt button (Tilt variant, Buttons) presses `tilt_right`, is not counted as a finger and drops nothing, also on release; a tap in the HUD band drops nothing; a tap in the left margin and a tap below the floor each drop, clamped. Settings and Game Over buttons: item 19's test. |
| 18 | One finger; two thumbs in Buttons mode | PASS | Acc. test, real touches | `test_one_finger_rule_and_two_thumbs_by_real_touch`: second finger while the first is down drops nothing and keeps nothing; it stays dead after the first lifts; after both lift the next touch drops; with a tilt button held a tap elsewhere drops one piece at the tapped x while `tilt_right` stays pressed; a third finger drops nothing; the other tilt button drops nothing; a finger that began on a tilt button and slides into the play area drops nothing and is not counted. |
| 19 | Touches in Pause, Settings, celebration, sink, Game Over drop nothing, also when still down on resume | PASS | Acc. tests | `test_touches_in_pause_settings_the_sink_and_game_over_drop_nothing` (real touches): a finger down in Pause and still down through Resume drops nothing, then lifting drops nothing; a tap in Settings (opened from Pause) drops nothing; a touch in the sink and taps on Game Over drop nothing; Play again by real tap starts a game with 0 drops. Celebration: direct pointer call in the item 5 test and dev test. |
| 20 | Cooldown tap: one drop at the tapped x; two taps one drop at the second x; Pause discards | PASS | Acc. tests, real touches | `test_a_real_tap_in_the_cooldown_is_kept_and_the_latest_x_wins` (two taps in one cooldown give exactly one more drop, at the second tap's x, and no third) and `test_a_tap_kept_in_the_cooldown_is_discarded_when_pause_opens` (nothing drops by itself after the pause). |
| 21 | Ring full when the piece appears, not in the cooldown, not for the first three; first on the fourth | PASS | Acc. test | `test_drop_timer_on_the_real_clock...`: opening pieces have no timer and no ring; the fourth piece has a running timer, a shown ring, fraction above 0.97 at the first frame. |
| 22 | Ring share = remaining / 5.0, half at 2.5 s, no steps | PASS | Acc. test | Same test, every tick of one full timer: worst difference between the ring fraction and (5 - elapsed) / 5 was under 0.02, and the fraction never grew. |
| 23 | Warning at 1.5 s: colour, shake, three ticks at 1.5/1.0/0.5, not the limit line's red | FAIL | Acc. tests | Warning starts at 3.5 s in (1.5 s left) and exactly three `timer_tick` cues played (same test). But the ring's warning colour `#FF4D5E` and the limit line's `#FF5C5C` are the same red to the eye: **D4** (fix in a follow-up task, Board 2026-12-04). The ticks are silent stub cues (O5), so "sounds play" is only that the cue fired. |
| 24 | Swap: larger size, top centre, Next unchanged, ring refills, `drops`/largest/cooldown unchanged, swaps +1 | PASS | Acc. test | Same test, at 5.0 s (measured 5.00 +/- 0.05): the piece was replaced by a larger one at the top centre, Next unchanged, `drops` unchanged, largest creature unchanged, `drop_timer_swaps` 1, one `drop_swap` cue, the game dropped nothing for the player. |
| 25 | Swap draw: never equal or smaller; shares within 5 points of the table | PASS | Acc. test | `test_swap_draw_is_never_equal_or_smaller...`: 1000 swaps from each of sizes 1 to 4, the table typed in from the design; every draw is larger than the old size and at most 5; every share within 5 points (design asks 500 draws); from a clownfish every draw is a puffer; a puffer has no swap. |
| 26 | Waiting on each of the first three pieces swaps none; they are 1, 1, 2 | PASS | Acc. test | Each of the three opening pieces waited 5.5 s with the file's 5.0 s timer (a swap would have come at 5.0 s) and stayed the same piece and size; no timer, no ring. The design says 20 s; not run, to stay under the suite watchdog (section 1). |
| 27 | Freeze: Pause, Settings, background, celebration, Game Over; Restart resets | PASS | Acc. test; dev test | `test_drop_timer_is_frozen_not_reset...`: at 2.0 s left, a 4 s pause, a 4 s app background (`NOTIFICATION_APPLICATION_PAUSED`) and a real blue whale celebration leave the remaining time identical (celebration within 0.1 s) with no swap; no timer runs in the sink or on Game Over; Restart leaves the first piece without a timer and swaps 0. The design says 10 s; 4 s is twice the time left, which is what the freeze must survive. Settings opened from Pause is the same paused tree (dev `test_pause_freezes_the_timer_and_resume_continues`). |
| 28 | Idle: swap every 5.0 s, climbs to a puffer in at most 4 swaps, then nothing | PASS | Acc. test | Same real-clock test: first swap after 5.0 s, then the climb on a 1.0 s timer (to keep the suite short); sizes strictly rose to 5; at most 4 swaps; each swap came after its timer; nothing dropped for the player. |
| 29 | Tap in the frame the timer reaches zero drops the old piece, no swap | PASS | Dev test | `test_tap_in_the_frame_of_expiry_drops_and_never_swaps`. Read and run; not re-written. |
| 30 | Swap feedback: shrink and pop, 6 bubbles, `drop_swap`, 25 ms haptic, no score pop or shake; a tap during the swap drops the new piece at full size | UNVERIFIED | Code read; acc. test (cue only) | The cue count is asserted (item 24). The animation, the 6-bubble ring and the haptic (`Input.vibrate_handheld`, a no-op on desktop) were read in `Game._swap_held` and `_drop_held` (`finish_pop`) and match the item, but were not seen or felt: needs a screen and a phone. |
| 31 | Log has a `drop_timer_swaps` column after `drops`, equal to the swaps | PASS | Acc. test; dev tests (re-checked on merged `e0bf03b`) | `test_playtest_log_has_the_drop_timer_swaps_column_after_drops...`: 12 columns, `drop_timer_swaps` right after `drops`, a swap adds 1 to the swap count and 0 to `drops`. Dev `test_logged_game_carries_the_swap_count_and_drops_exclude_swaps` and `test_header_and_one_line_per_game` check the written line. Was **D1**, fixed by SOU-120. |
| 32 | `drop_timer_s` 3.0 swaps at 3.0 s; `drop_timer_enabled` false: no ring, warning or swap | PASS | Dev tests; acc. test | Dev `test_changed_drop_timer_s_changes_the_expiry`, `test_timer_disabled_in_the_file_removes_ring_warning_and_swap`; the acc. real-clock test also ran a 1.0 s file value and got a swap every 1.0 s. |
| 33 | A waiting puffer is never replaced; no ring, warning, tick, cue; a tap drops it; a swap to a puffer plays feedback and the ring goes | PASS | Acc. test | A puffer waited 6 s on a 1.0 s timer (six timer lengths): same piece, no swap counted, no `drop_swap` or `timer_tick`, no shake, no ring; a tap dropped it. The ring was gone after the swap that made it a puffer. The design says 30 s on the 5.0 s timer; same length in timer units was not repeated at 5.0 s. |
| 34 | Never smaller over 1000 swaps from every size 1 to 4, any variant | PASS | Acc. test; dev test | Item 25's test (1000 each); dev `test_never_smaller_over_1000_forced_swaps`. The swap draw does not read the variant. |
| 35 | Launch opens the menu, not a game; 30 s untouched: nothing happens; a background tap drops nothing | PASS | Dev + acc. tests; frames | Dev `test_app_starts_on_the_menu_with_no_game_running` (no pieces, no pool, no HUD, no ring, no clocks, no sound, no log line after 1 s; a real tap on the background drops nothing). Frames 0 to 59 show the menu only. Not run for 30 s: with state MENU `_physics_process` does nothing (code read), and the dev test checks the same after 1 s. |
| 36 | Menu contents, order, sizes at three screens; nothing under the gesture bar or notch | UNVERIFIED | Acc. test; frames | `test_menu_layout_at_the_three_phone_sizes` at 1080x1920, 2400, 2640: order title, best, Play, Settings; Play 952 px wide (at least 720), 220 px tall, centre at 70.0% of the height, 466 / 610 / 682 px above the bottom edge (at least 8% of the height); Settings 140 px tall, centre 12.0% below Play's, smaller than Play, no overlap; exactly two buttons; the chest band draws nothing. Frame 59 shows no chest, coins, ad or Continue. Safe-area insets (notch, gesture bar) cannot be set headless: phone check. Note D2 (title position at 1920). |
| 37 | Best score 0 on first launch and after reset; shows the score after a game and Home | PASS | Dev + acc. tests | Dev `test_app_starts_on_the_menu...` (0 on first launch), `test_menu_best_score_is_current_after_every_game_and_after_reset` (250 after a game; 0 after Reset from the menu). Acc. `test_menu_play_settings_pause_and_home_by_real_touch`: after a game left with 37, the menu shows 37. |
| 38 | Play: game within the 0.2 s transition, HUD, first three pieces, full timer later, score 0, tide at start; the Play tap drops nothing; double tap is one game | PASS | Acc. + dev tests | Real touch on Play: no piece dropped by the Play tap; Next is a plankton then a shrimp; score 0; HUD visible; a tap on Play during the entry starts nothing. Dev `test_play_through_a_real_touch...` adds: finger kept down through the transition drops nothing, double tap on Play is one game, tide time 0. |
| 39 | Home from Pause: one tap, no confirm, clean menu, fresh next game; Home last, secondary, no larger than Restart; also in the celebration | PASS | Acc. + dev tests | Acc. real-touch test: Pause then Home by real taps goes to the menu in one tap; no Pause overlay, no pieces, one log line; Home's area is at most Restart's and Resume's height is greater; the next Play starts from score 0 with a plankton. Dev: Home is the last button; fresh timers and no leftover warning; Home after the celebration (`test_home_in_the_blue_whale_celebration...`). |
| 40 | Abandoned score counts: best 100, left at 120 shows 120 with no badge, kept after a restart; left at 80 keeps 100 | PASS | Dev test | `test_home_from_pause_returns_to_the_menu_and_counts_the_abandoned_score`: the best is read back from a new `ScoreKeeper` on the file (which is what a restart does), 120 for a game left at 120 and 100 for a game left at 80; no Game Over, no badge. Acc. test confirms the menu shows the abandoned 37. |
| 41 | Abandoned game logged once as `quit` with time, score, merges, drops and swaps; Home from Game Over adds none | PASS | Dev + acc. tests (re-checked on merged `e0bf03b`) | `quit` line, play time without paused time, score, merges and drops are right (dev test), Home from Game Over and menu/Settings add no line. The swaps column now exists (item 31) and the written count is checked by the dev logged-game test. Was **D1**, fixed by SOU-120. |
| 42 | Home from Game Over: one tap to the menu, same best, Play again starts a game without the menu; Home is below Play again | FAIL | Dev + acc. tests | One tap, same best, no new log line and Play again without the menu all hold (dev test). In the layout at 1080x1920, Home's top (1536) is above Play again's bottom (1732): they sit side by side in one row, not Home below Play again. **D5.** FAIL, accepted by the Board for the playtest; fixed later in SOU-125. |
| 43 | Settings from the menu: opens over it, Back returns, menu dead under it, setting changes start no game, Reset best works, Settings from Pause returns to Pause | PASS | Acc. + dev tests | Acc.: a real tap on Settings opens it, a tap where Play is does nothing, a real tap on Back returns with no entry replay and the menu answers at once. Dev: variant change from the menu creates no game and the next Play uses it; Reset from the menu gives 0; Settings from Pause returns to Pause. Changing "Tilt control" from Pause restarts the game by the same code path as the variant (`Game._on_setting_changed`). |
| 44 | Nothing runs on the menu; background and back leaves the menu as it was | PASS | Dev tests | `test_the_drop_timer_and_the_game_clocks_do_not_run_on_the_menu`: Home with the timer in its warning, then 2 s on the menu: no swap, no piece, no tick/swap/pulse cue, play time and tide time frozen, no loss warning, no cooldown; the app background on the menu leaves no Pause overlay. Tilt sampling: `_update_tilt` is only called in `PLAYING` (code read). |
| 45 | Android Back on every screen, double Back | UNVERIFIED | Dev test (desktop) | Dev `test_back_does_one_step_on_every_screen` exercises the Esc key and the `NOTIFICATION_WM_GO_BACK_REQUEST` go-back request through every row of the section 10 table, double Back included; it passes. The real Android Back button and gesture were not pressed: phone check. |
| 46 | Sound and music: no new cue; music not cut; Home stops a playing pulse/tick/chord | UNVERIFIED | Code read | `SoundStub` is silent: there are no audio files in the repository (O5). The cue list is the design's list (drop, merge, pulse, whale_chord, tide_turn, game_over, drop_swap, timer_tick) and the menu fires none (dev test). Nothing plays, so there is nothing to stop and no music track to keep: this item cannot be passed until audio exists. |
| 47 | Menu feel: staggered fade-and-rise entry, locks until done, no replay from Settings, press 0.95, Play breathes, 0.2 s transitions, no haptic | FAIL | Acc. test; frames | The lock timing and the 0.2 s transitions pass (dev tests), the Settings return does not replay the entry (dev), buttons press to 0.95 (`UiMotion`). But the entry is one pop of the title and best score (0.24 s, scale 0.92 to 1) while Play and Settings are outside that container and fully opaque from frame 0, and Play never breathes: **D3**. FAIL, accepted by the Board for the playtest; fixed later in SOU-125. |

## 3. Item 12: no ads

- Search of the repository (every file outside `docs/`, `art_src/`, `.git/` and `.godot/`) for `AdService`, `admob`, `ads`, `interstitial`, `banner`, `rewarded`, `AD_ID`, `ADSERVICES` (case-insensitive): the only code hit is `scripts/common/ad_service.gd`, the stub (`is_ad_available()` always false), and its one caller is the test `test_ad_service_stub_never_has_an_ad`. No script or scene calls `AdService`. The other hits are `banner` as the title banner of screens (`title_banner.gd`, `modal_panel`), the word "reads" in comments, and policy text in `AGENTS.md` and `README.md`.
- `export_presets.cfg`: `permissions/internet=false`, `permissions/vibrate=true`, `custom_permissions` empty, `gradle_build/use_gradle_build=false`. No ad or Play services permission.
- No `addons/` folder, no plugin entry in `project.godot`, no `android/` template folder.
- Dev `test_every_button_is_big_enough_and_no_ad_ui_exists` finds no ad button on any screen.
- The APK itself was not unpacked here; `docs/build/android.md` records the Board's `aapt2` check of the first build (only `VIBRATE`).

## 4. Defects

Defects are fixed in separate tasks. D3, D4 and D5 each have a pinned test in `tests/test_acceptance_*.gd`: a test that **passes while the defect exists and fails the day it is fixed**, so the fixing task must change that one assertion (the test's comment says to what). They must not be deleted. D1 was fixed on `main` by SOU-120; its pin is now a real check.

### D1. The playtest log has no `drop_timer_swaps` column (items 31, 41). Severity: high. **FIXED on `main` by SOU-120 (PR #18, `e0bf03b`); re-checked, items 31 and 41 PASS.** The text below is the original finding, kept for the record. The pin was replaced by `test_playtest_log_has_the_drop_timer_swaps_column_after_drops_and_a_swap_is_not_a_drop`.

- Steps: start a game (any variant), leave the first four pieces, let the fourth piece (not a puffer) swap, lose or leave with Home from Pause, then open `user://playtest_log.csv`.
- Expected (section 8, items 31 and 41): a `drop_timer_swaps` column right after `drops`, equal to the swaps in that game; the drops column does not include them; 12 fields per line.
- Actual: the header is `date_time,variant,tilt_control,duration_s,score,largest_creature,merges,drops,tilt_seconds,blue_whale_clears,ended` (11 columns). `Game.drop_timer_swaps` is counted but never written (`Game._log_game` and `PlaytestLog.append_game` have no parameter for it).
- Impact: the playtest cannot compute the swap rate, the Board's input for tuning `drop_timer_s` (section 8, "Decision inputs"). Blocks the playtest.
- Was pinned by `test_known_defect_d1_...` (replaced, see above).

### D3. The menu entry and Play's breathing are not as designed (item 47). Severity: low

- Steps: launch the app (or `godot --path . --write-movie .godot/m1menu.png --quit-after 60`) and look at frames 0 to 15, or press Home from Pause and watch the menu come in.
- Expected (section 11 and item 47): title, best score, Play and Settings each rise 24 px and fade from 0 to 1 over 0.25 s, 0.06 s apart, in that order, invisible until their turn; Play scales 1.0 to 1.04 and back over 1.6 s while idle.
- Actual: `UiScreen.open()` pops the whole `Safe` container once (0.24 s, scale 0.92 to 1, fade). Play and Settings sit in a separate `Buttons` node outside it and are fully opaque from the first frame (frame 0 shows Play and Settings solid and the title half faded). No rise, no stagger. A search for "breath" finds nothing, and Play's scale never exceeds 1.0 in 1.7 s of idle. The 0.43 s input lock still runs as designed.
- Impact: feel only; no rule is affected.
- Pinned by: `test_known_defect_d3_menu_entry_is_one_pop_and_play_neither_fades_in_nor_breathes`.

### D4. The drop timer's warning red is the limit line's red (item 23). Severity: medium

- Steps: reach a fourth piece, wait until 1.5 s are left (ring turns red) with a pile close to the line (or compare the two constants).
- Expected (section 10, ring, point 2, and item 23): the warning colour must not be the red of the limit line, so the two warnings are not mistaken for each other.
- Actual: `UiTokens.RING_WARNING` is `#FF4D5E` and `LimitLineView.LINE_COLOUR` is `#FF5C5C`: 0.06 apart in RGB, the same red. The ring still has the pulse, the extra width and the piece shake, so the warning does not depend on colour alone, but the two reds can be confused when both show. `docs/art/style-sheet.md` section 17.2 fixed `#FF4D5E` for the ring, so the art and the design disagree: a ruling from `game-designer` and `ui-designer` is needed (change the ring colour, for example to orange, or accept it).
- Pinned by: `test_known_defect_d4_the_drop_timer_warning_red_is_the_limit_line_red` (passes while the distance is under 0.1).

### D5. Home on Game Over sits beside Play again, not below it (item 42). Severity: low

- Steps: lose a game; look at Game Over (1080x1920).
- Expected (section 10, "Game Over", and item 42): Play again is the primary button in the lower half; Home is the secondary button **below** it.
- Actual: Home's rectangle starts at y 1536 and Play again's ends at y 1732; they do not overlap, so they are in one row. Play again is in the lower half and Home is the smaller button (as designed).
- Impact: placement only; the one-tap behaviour is right.
- Pinned by an assertion inside `test_touches_in_pause_settings_the_sink_and_game_over_drop_nothing`.

### D2. The title is just below the upper third at 1080x1920 (item 36). Severity: low (for `game-designer` to rule)

- Steps: launch at 1080x1920 and measure the title ribbon.
- Expected (section 10, "What it shows"): the title is in the upper third of the screen.
- Actual: the ribbon runs from y 598 to 768, so it starts in the upper third (640 px) and its centre is at 683 px, 35.6% of the height. At 2400 and 2640 px tall its centre is at 28.5% and 25.9%. It looks fine in the frames.
- Not a failure by itself: item 36 does not repeat the "upper third" rule. Not pinned; the layout test asserts the top edge.

## 5. Other observations (not defects against section 13)

- **O1. Title.** The menu shows the "Splash Merge: Ocean Animals" logo; the design still says the working title is "Tide Merge" (`docs/design/naming.md` option 2 is the designer's recommendation; the menu script says "Board decision 2026-12-04, SOU-122"). If the Board did pick it, `m1-design.md` section 10 is out of date.
- **O2. `drop_snap_visual_s` is 0** in `data/balance.json`; the design (sections 4, 11, 12) says 0.08. Code comments say "Board decision, 2026-12-04". The design text is out of date or the file is wrong; the picture appears at the tapped x at once.
- **O3. One engine error.** `Condition "p_elem->_root" is true. at: add (./core/templates/self_list.h:46)` is printed once per run, during `test_a_tap_kept_in_the_cooldown_is_discarded_when_pause_opens` (a dropped piece in flight, a tap kept in the cooldown, then Pause for 1 s and Resume). Nothing fails and the baseline run does not print it. I could not tell whether it is a game bug or a Godot 4.6.3 physics message; a developer should try the same sequence in the editor.
- **O4. `godot --headless --path . --import` leaves 60 untracked `.import` files** under `art_src/` (SVG and PNG sources). `AGENTS.md` says to commit `.import` sidecars; either they should be committed or `art_src/` should be ignored. Not touched here (outside the write set).
- **O5. All sounds are silent stubs** and there are no audio files. Sound items 23 (ticks), 46 and the cues of section 11 are checked only as cue counts.
- **O6. Export log on Android** opens the file with `OS.shell_open`, not a share sheet (the code says a share plugin is later work). Item 11 asks for the share sheet.
- **O7. Opening idle in the acceptance tests.** To keep the suite under the suite watchdog (300 s then, 600 s now) some waits are shorter than the design's (items 26, 27, 33; see the table). The numbers they prove are the same; the dev drop timer tests also cover them with shortened tunables.

## 6. What the Board must check on a phone

Paste the results on SOU-113 and the UNVERIFIED items can be closed:

| Item | Check |
| --- | --- |
| 7 | Motion mode: tilt 20 degrees or more and see the pieces slide the right way; under 4 degrees nothing moves. |
| 11 | Settings, Export log: what opens (the share sheet, or the file viewer). |
| 14 | 60 fps with about 80 pieces (`docs/build/android.md`, "Performance check"). |
| 30 | A swap: the shrink and pop, the 6 bubbles, the short buzz (Haptics on), no score pop or shake. |
| 36 | The menu under the notch and the gesture bar at the phone's real resolution. |
| 45 | The Android Back button (and the gesture) on every screen of the section 10 table, double Back on Game Over. |
| 46 | Cannot be passed until audio exists (O5). |

## 7. Files in this change

- `docs/qa/m1-acceptance.md` (this report).
- `tests/test_acceptance_core.gd`, `tests/test_acceptance_touch.gd` and their `.uid` files.
- `tests/run_tests.gd`: the two new files added to `TEST_SCRIPTS`. Nothing else changed in the runner.
