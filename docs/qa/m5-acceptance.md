# Tide Merge M5 acceptance check (QA report)

Task: SOU-188 (M5-13). Build: `main` at `6ae3b6f` (all M5 work merged: SOU-183 data, 185 climb to 40 levels, 184 bloom and slack, 187 art, 186 Events tab, 189 play Event Maps). Checked against `docs/design/m5-design.md` section 11 (M5-AC-1 to M5-AC-55), `data/levels.json` and `data/balance.json`. Run on the studio machine, Godot 4.6.3 stable, Windows, headless. No phone, no ears, no screen capture. No product code was changed.

## Verdict

**Do not release yet: 2 criteria FAIL and both are small.** The 40 levels and 12 maps match the design tables exactly, the climb, save migration, bloom, slack, scheduler, Event Maps and log all hold, and the full suite is green. Two defects block a clean release:

1. **D1, the Events tab "new" dot is drawn off screen** (M5-AC-37). This is why the Board did not see it. One-line fix, below.
2. **D2, the "Events open" row on the `3-5` win overlay does not exist** (M5-AC-38). Never built; no Task owned it after SOU-186.

Summary line: **55 criteria: 47 PASS, 2 FAIL, 6 UNVERIFIED.**

| Result | Criteria |
| --- | --- |
| PASS (47) | 1 to 5, 7, 8, 10 to 19, 21, 23 to 31, 33 to 36, 39 to 49, 51 to 55 |
| FAIL (2) | 37, 38 |
| UNVERIFIED (6) | 6, 9, 20, 22, 32, 50 |

How to read a result. **PASS**: every clause was checked by a named test (run green), by reading data or code (said so), or both. **FAIL**: a clause does not hold. **UNVERIFIED**: no clause failed, but at least one was not checked; the missing clause is named. Evidence is cited by test file and name. I ran the whole suite and read the data and the code named below; I did **not** re-read the body of every cited test, so a PASS rests on the test name matching the clause plus a green run, except where a row says "read".

## 1. Commands and outputs

Run from the repository root, the commands of `AGENTS.md`, on branch `SOU-188-tide-merge-m5-qa-acceptance-report` (identical to `main` `6ae3b6f` plus this file).

- `godot --headless --path . --import`: ran to the end.
- `godot --headless --path . --quit`: exit 0, output only the version line (no error, no warning).
- `godot --headless --path . --script res://tests/run_tests.gd`: **`Results: 702 passed, 0 failed`**, 220.23 s in total (M3 report: 510 passed; M4 and M5 added 192).
- The Godot lines `Condition "p_elem->_root" is true`, `Balance: user://does_not_exist.json does not exist` (an on-purpose negative test), `ObjectDB instances leaked at exit` and `7 resources still in use at exit` appear as in earlier reports; they are not failures.
- `git status --short` after the run: clean.
- **One extra run with a temporary probe test** (`tests/test_zz_qa_probe.gd`, 703 passed) printed the on-screen rectangles used in D1 and observation O1. The probe was deleted; it is not in this PR.

## 2. The 10 new levels and 12 maps (read from `data/levels.json`)

I read the word-level diff of the data commit (`af423af`) against the tables of m5-design 2.4 and 6.4, field by field (goal, drops, mix, tide, current, shark, timer, gifts, bloom, slack, seed, tilt, band, name). **All 22 rows match.** The rows `1-1` to `6-5` are untouched; the only change near them is the trailing comma added to the `6-5` line so the new rows can follow. Coin arrays in `balance.json`: clear [15, 20, 25, 30, 40, 50, 55, 60], star [5, 5, 8, 8, 10, 12, 13, 14], tier [25, 30, 40, 50, 60, 100, 120, 150], `event_clear_coins` 40 x4, 60 x4, 80 x4, `tier_hazard_cap` [0, 1, 1, 2, 3, 4, 3, 4], `event_unlock_level` "3-5". The climb pays 5 x 295 + 10 x 75 + 575 = **2,800** coins; the maps pay 720.

## 3. Criteria

Files: `levels` = `test_levels`, `store` = `test_progress_store`, `map` = `test_level_map_ui`, `evui` = `test_events_ui`, `maps` = `test_event_maps`, `bloom` = `test_bloom_event`, `slack` = `test_slack_event`, `hud` = `test_level_hud`, `aq` = `test_aquarium`, `aqui` = `test_aquarium_ui`, `flow` = `test_level_flow`, `m3` = `test_acceptance_m3`.

### Climb, tiers 7 and 8

| ID | Result | Evidence |
| --- | --- | --- |
| M5-AC-1 | PASS | Data read (section 2): 8 tiers, names "Storm Shelf" and "Abyss Gate", old rows unchanged. `levels.test_the_rows_of_tiers_7_and_8`, `test_check_17_count`; `map` "eight tier panels", tier 7 is Storm Shelf. Unlock chain (`7-1` after `6-5`) by `store.test_a_finished_six_tier_climb_opens_7_1_on_load` and the unlock tests, indexed by `level_count()` |
| M5-AC-2 | PASS | Data read (section 2): every field of the 10 rows, seeds 7010 to 8050; tilt on in all of tiers 5 to 8. `levels.test_the_rows_of_tiers_7_and_8`; `m3` still passes over the 30 old rows |
| M5-AC-3 | PASS | `levels.test_check_2_goal_against_budget`, `test_the_bloom_credit_of_2_5`, `test_check_4_hazard_cap_of_tiers_7_and_8`, `test_check_12_bloom`, `test_check_13_slack`, `test_check_14_duty` (names `8-5`), `test_check_15_event_maps`, `test_check_16_coins_and_caps`, `test_check_17_count` (each reject test names the id) |
| M5-AC-4 | PASS | `levels.test_check_4_hazard_cap_of_tiers_7_and_8`; data read: `7-5` has tide, current, shark = 3, `8-5` has tide, current, shark, timer = 4, every other row 1 to 3 within the cap; bloom and slack are not counted |
| M5-AC-5 | PASS | `map` "0 / 120", "5 / 120", "3 / 120", "6 / 120" (menu button and map header), `evui` "0 / 120". Observation O4: the scene `main_menu.tscn` still holds the placeholder text "0 / 90"; code overwrites it in `_ready` (`main_menu.gd:112`) so no screen shows it |
| M5-AC-6 | UNVERIFIED | The values are right (section 2, 2,800 total by arithmetic) and the payout code is indexed by tier, but **no test pays a tier 7 or 8 first clear** (55, 13, 13, 120; 60, 14, 14, 150). `levels.test_stars_and_first_time_coins_of_1_1` and the tier-1 bonus test cover the same path for tier 1 |
| M5-AC-7 | PASS | `aq` "eight trophies", `test_a_trophy_is_owned_if_and_only_if_its_tier_bit_is_set`, first-open placement; `aqui` "eight trophy cards", `test_the_win_overlay_shows_the_trophy_row_only_when_a_tier_was_just_completed`; `store` clamp to 255. Trophy art for 7 and 8 is in (SOU-187) |
| M5-AC-8 | PASS | `hud.test_the_win_overlay_on_a_replay_tier_clear_and_the_last_level` (read): `6-5` ribbon "Level clear" with Next level; `8-5` "Climb complete", no Next level, buttons Try again, Levels, Home |
| M5-AC-9 | UNVERIFIED | Needs a phone and a thumb. Each of the 10 levels is reachable in engine play (the `m3` bot test covers three levels; bloom and slack have timed engine tests, AC-14, 23). Not done by hand: Board |

### Save and migration

| ID | Result | Evidence |
| --- | --- | --- |
| M5-AC-10 | PASS | `store.test_a_finished_six_tier_climb_opens_7_1_on_load` (a v3 file with `c_6_5` and `unlocked=30` gives 31, stars, coins, `tiers_paid` 63 kept), `test_level_values_out_of_range_are_clamped` (`unlocked` 40 and 1, `tiers_paid` 255, counts 9999), `test_m4_values_out_of_range_are_clamped` (`trophy_seen`), the corrupt-file and v1/v2 tests, `evui.test_an_older_file_loads_with_the_events_defaults_and_writes_the_events_section` |
| M5-AC-11 | PASS | `store.test_clear_level_progress_and_unlock_all` (`unlocked` 40, no stars, no coins); the clamp test |
| M5-AC-12 | PASS | `evui.test_event_attempts_fails_and_clear_level_progress` (`[events]` reset); `store.test_clear_level_progress_and_unlock_all`; `test_economy.test_reset_best_score_leaves_progress_alone`; reset-progress file deletion is the M2 test |
| M5-AC-13 | PASS | `maps.test_the_first_clear_pays_once...` line 343: a map clear raises no leaderboard event; `test_leaderboard.test_the_star_total_is_sent_only_when_a_level_win_earned_stars`; `store.test_leaderboard_values`. Play Console board maximum (Board step O1) is outside the build |

### E4 Plankton bloom

| ID | Result | Evidence |
| --- | --- | --- |
| M5-AC-14 | PASS | `bloom.test_grid_glow_and_effect_length`, `test_level_7_1_timing` (glows at 13 s, 43 s on the grid, effect 10.0 s), `test_opening_delays_then_skips`, `test_bloom_warn_cue_and_sound_off`, `test_hud_chips_place_and_state` |
| M5-AC-15 | PASS | `bloom.test_merge_points` (3 + 10 extra), `test_merge_doubles_by_frame_start` (frame-start rule), `test_doubled_score_pop_and_golden_pop` |
| M5-AC-16 | PASS | `bloom.test_pearl_doubles_wave_does_not`, `test_merge_points`; the coin, meter and book code is untouched by the bloom (log counters in `test_rules_word_and_log_values`) |
| M5-AC-17 | PASS | `bloom.test_pearl_doubles_wave_does_not` (Pearl doubles); a Buoy lift is not a merge (`levels` gift tests, no merge path) |
| M5-AC-18 | PASS | `bloom.test_pause_and_whale_do_not_cancel`, `test_cancel_never_ends_a_glow`, `test_end_blink_and_hold` |
| M5-AC-19 | PASS | `bloom.test_end_window` |
| M5-AC-20 | UNVERIFIED | Chip place is asserted (`bloom.test_hud_chips_place_and_state`, `test_hud_ring_clearance`). **Not checked:** the glow at most 25% opacity against a real arrow and shark marker, the look at the three sizes (a look: Board) |
| M5-AC-21 | PASS | `levels.test_check_12_bloom` (a bloom on a Make or Survive row is rejected) |
| M5-AC-22 | UNVERIFIED | Passed: `bloom` mote cap `bloom_mote_max` (24) and "Reduce Motion: no motes", chip blink under Reduce Motion, Sound off still shows the glow. **Not checked: 60 fps with 80 pieces during a bloom (needs a phone)** |

### E5 Slack water

| ID | Result | Evidence |
| --- | --- | --- |
| M5-AC-23 | PASS | `slack.test_grid_telegraph_and_effect`, `test_level_8_1_no_gust_in_slack`, `test_slack_cue_surface_and_tide_stop` |
| M5-AC-24 | PASS | `slack.test_level_8_1_tide_holds`, `test_level_8_5_tide_stops_visibly`, `test_slack_without_tide_and_sound_off` |
| M5-AC-25 | PASS | `slack.test_hazard_slots_inside_are_skipped`, `test_hazard_in_progress_and_gap`, `test_level_8_5_bloom_inside_slack` |
| M5-AC-26 | PASS | `slack.test_drop_timer_runs_in_slack` |
| M5-AC-27 | PASS | `slack.test_pause_and_whale_do_not_cancel`, `test_cancel_never_ends_a_slack` |
| M5-AC-28 | PASS | `slack.test_level_8_5_bloom_inside_slack` (glows at 142 and 182 s start on time, both chips) |
| M5-AC-29 | PASS | `levels.test_check_13_slack` (no tide, current or shark; interval under 40 s) |
| M5-AC-30 | PASS | `slack.test_slack_reduce_motion_keeps_the_tint`, `test_slack_without_tide_and_sound_off`. Note O3: the Board dropped the tide pause mark (`13e6683`) and made the slack tint stronger (`3811503`); the design text (4.2, 8.1) still says "pause mark" |

### Scheduler

| ID | Result | Evidence |
| --- | --- | --- |
| M5-AC-31 | PASS | `bloom.test_glow_holds_2s_effect_does_not`; `slack.test_hazard_in_progress_and_gap`; the M3 `cur`/`shark` scheduler tests (6.0 s deferral) |
| M5-AC-32 | UNVERIFIED | No test compares two runs of one seed (same slots, same skips). The fixed grid is asserted per event, not as a replay |
| M5-AC-33 | PASS | `m3` (all 30 old levels load, start, apply their rules, win and fail) green; `test_current`, `test_shark`, `test_current_view`, `test_shark_view` green; the 30 old data rows are unchanged (section 2) |

### Event Maps and the Events tab

| ID | Result | Evidence |
| --- | --- | --- |
| M5-AC-34 | PASS | `evui.test_events_is_locked_until_3_5_is_cleared_and_a_tap_shows_the_reason` (lock icon, "Clear 3-5 to open", stays on Climb), `test_events_opens_after_3_5_and_after_unlock_all_and_saves_no_flag`. Look of the line: observation O1 |
| M5-AC-35 | PASS | `evui.test_the_tab_strip_sits_above_back_at_the_three_sizes`, `test_the_screen_opens_on_climb_and_the_active_tab_changes_the_header`; `maps.test_events_tab_to_a_won_map_and_back` (Levels returns to Events). Measured in the probe: tabs 468 x 136, strip y 1572 to 1708, Back y 1732 to 1872 at 1920; the same gaps at 2400 and 2640 |
| M5-AC-36 | PASS | `evui.test_the_events_tab_shows_three_bands_and_twelve_open_nodes` (band order, 1 to 3 dots, 952 px, 12 nodes, no star slots), `test_a_cleared_map_shows_cleared_and_the_count_and_the_list_scrolls_to_the_next` |
| M5-AC-37 | **FAIL** | The dot's state logic holds (`evui.test_the_new_dot_shows_until_the_tab_is_opened_once`: shows at unlock, gone after one open, saved, does not return; `NewDot.visible` is true). **But it is drawn outside the screen.** See D1: at 1080 x 1920 the tab is x 548 to 1016 and the dot x 1436 to 1464, 356 px past the screen edge (same at 2400). The test asserts only `visible` |
| M5-AC-38 | **FAIL** | The "Events open" row is **not built**: no code, scene or test contains it (search of `scripts/`, `scenes/`, `tests/`; only the design text names it). See D2 |
| M5-AC-39 | PASS | Data read (section 2): 12 maps, names, seeds 9010 to 9120, tilt on exactly with a current; `levels.test_check_15_event_maps`; `maps.test_a_map_runner_reads_the_map_row_and_its_seed` |
| M5-AC-40 | PASS | `maps.test_the_map_start_card` (header, goal, drops, chips, no stars row, "First clear +N", Start, Back); `bloom.test_start_card_bloom_chip_and_line` |
| M5-AC-41 | PASS | `maps.test_the_first_clear_pays_once_and_touches_no_climb_value`, `test_each_band_pays_its_coins` (40, 60, 80), `evui.test_first_clear_pays_once_and_adds_no_star_trophy_or_unlock`; no all-clear bonus in the data |
| M5-AC-42 | PASS | `maps` and `evui` first-clear tests (no star, trophy, `tiers_paid`, `unlocked`; no leaderboard event, line 343); endless best untouched by the runner |
| M5-AC-43 | PASS | `maps.test_events_tab_to_a_won_map_and_back`, `test_a_failed_map_try_again_and_home`; `hud` and `level_win.gd` (read): ribbon "Event clear" (`TITLE_EVENT`) |
| M5-AC-44 | PASS | `maps.test_a_fail_counts_and_a_quit_writes_nothing_and_the_assist_follows`, `test_a_failed_map_try_again_and_home` (same map, same seed) |
| M5-AC-45 | PASS | `maps.test_events_tab_to_a_won_map_and_back`, `test_a_failed_map_try_again_and_home`; `map.test_android_back_steps_card_to_map_to_menu` |
| M5-AC-46 | PASS | `maps.test_ad_help_on_a_map_pays_only_the_first_clear` |
| M5-AC-47 | PASS | `levels.test_check_15_event_maps`, `test_check_12_bloom`, `test_check_2_goal_against_budget` run on the shipped file; data read |
| M5-AC-48 | PASS | `test_daily` green (12 ids of M3 unchanged; data read); `evui.test_the_screen_opens_on_climb_and_the_active_tab_changes_the_header` (Today card on Climb only) |

### Screens and layout

| ID | Result | Evidence |
| --- | --- | --- |
| M5-AC-49 | PASS | `map` "eight tier panels", tier 7 "Storm Shelf", locked tiers show name and lock; `bloom.test_start_card_bloom_chip_and_line`. Tier 7 and 8 headers reuse the tier 6 art: observation O2 (art, not a clause of this criterion) |
| M5-AC-50 | UNVERIFIED | Height, place and the clear-of-everything checks at the three sizes are asserted (`bloom.test_hud_chips_place_and_state`, `test_hud_ring_clearance`). **Not checked:** the colour clauses (not white, not the limit line's red, not the timer's warning colour, not the shark marker's colour): no test; a look: Board |
| M5-AC-51 | PASS | `bloom.test_start_card_bloom_chip_and_line`; `map.test_the_first_time_line_shows_once_per_rule...`; `rules_seen` cleared by Clear level progress (`evui`) |

### Log and audio

| ID | Result | Evidence |
| --- | --- | --- |
| M5-AC-52 | PASS | `maps.test_...` lines 346 to 394 (43 columns, `mode` event, `level_id` `E-nn`, a fail logged as event); `flow.test_log_has_the_11_1_columns` (43, an endless line has every column); `bloom.test_rules_word_and_log_values`, `slack.test_rules_word`; `test_playtest_log` (an older log is appended to) |
| M5-AC-53 | PASS | `bloom.test_m5_cue_table_and_files`, `test_bloom_warn_cue_and_sound_off`, `test_bloom_merge_cue_once_per_tenth`; `slack.test_slack_cue_surface_and_tide_stop`. The Board's own audio files are committed (`dc59c36`). How they sound: Board |

### No regression

| ID | Result | Evidence |
| --- | --- | --- |
| M5-AC-54 | PASS | The whole M1 to M4 suite is green (702 passed): `test_acceptance_core`, `_m2`, `_m3`, `_touch`, `test_economy`, `test_menu_flow`. The old assertions changed only in the numbers of m5 7.4 (30 to 40 levels, 90 to 120, 63 to 255, six to eight trophies), each with a `SOU-185` comment |
| M5-AC-55 | PASS | Read: no `AdService`, `AdOffers` or ad call in `scripts/ui/levels/` or `level_win.gd` (search finds none); the ad rows are on the fail overlay only (`maps.test_ad_help_on_a_map_pays_only_the_first_clear`) |

## 4. The three things the Board asked about

### (1) Events tab "new" dot not visible in a touch check: **confirmed defect, D1**

Cause, `scripts/ui/levels/level_map.gd:193-207`: the dot is a child of the Events tab, set to `PRESET_TOP_RIGHT` (both anchors at the right edge) and then given `position = Vector2(TAB_WIDTH - NEW_DOT - 20, 14)` = x 420. A position under a right anchor is an offset **from the right edge**, so the dot sits 420 px to the right of the tab instead of 48 px inside it. Measured with a probe at the three sizes (global rects):

| Size | Events tab | Dot | State |
| --- | --- | --- | --- |
| 1080 x 1920 | x 548 to 1016, y 1572 to 1708 | x 1436 to 1464, y 1586 to 1614 | `visible` true, off screen |
| 1080 x 2400 | x 548 to 1016, y 2052 to 2188 | x 1436 to 1464, y 2066 to 2094 | `visible` true, off screen |

The screen is 1080 wide, so the dot is never on screen. The existing test asserts `events_dot_visible()` (the `visible` flag) only. **Fix (author):** give the dot right-anchored offsets instead of a position, for example after `set_anchors_preset(Control.PRESET_TOP_RIGHT)` set `offset_left = -(NEW_DOT + 20)`, `offset_right = -20`, `offset_top = 14`, `offset_bottom = 14 + NEW_DOT`; and add an assertion in `test_the_new_dot_shows_until_the_tab_is_opened_once` that the dot's global rect is inside the tab's rect. The **menu Levels button** dot is a different node (`DailyDot` in the menu scene, set by `ui.gd:633`, which includes `has_new_events()`); its state logic is wired, its on-screen place was not measured here.

### (2) "Clear 3-5 to open" looks faint and clipped: **faint is plausible, clipped not reproduced**

Measured (probe, after a tap on the locked tab, 1080 x 1920, 2400 and 2640): the line exists, 331 px wide, 51 px tall, in a 952 px wide label centred over the tab strip, directly above it (y 1497 to 1548, strip from 1572), in bounds at all three sizes, `clip_text` off. So the headless layout does not clip it. Why it may look faint: it uses the theme `CaptionLabel` at **42 px, navy at 85% opacity** (`theme.tres:449`), plain on the screen background, while the tab buttons beside it use `LEVEL_NAME_FONT` on plates. What a phone shows (a notch or gesture inset, scaling, text over the water art) is a look: **UNVERIFIED, needs a screenshot from the phone**. Suggestion for the owner: full navy with the white outline used elsewhere, or a small glass pill behind it, and a larger font.

### (3) Tier 7 and 8 map headers reuse the tier 6 art: **confirmed, art not delivered**

`scripts/ui/levels/tier_panel.gd:11-18` lists six header textures and `build` picks `HEADERS[clampi(tier_number - 1, 0, 5)]`, so tiers 7 and 8 show the tier 6 "The Deep" header; the white-on-navy name (`DARK_HEADER_TIER` 6) matches it. This is **m5-design 12.1 item 10** (tier headers 7 and 8), which SOU-187 left out ("Items 7 to 10 ... need their own Task", `docs/art/style-sheet.md:928`). The same Task list also leaves the Events tab icon, band panel headers and map node art (items 7 to 9). The three bands and nodes work with code-drawn styling today. Not an AC failure (AC-49 asks for panels, names and a lock), but the art is missing.

## 5. Defects and observations

### Defects

| Id | Criterion | Defect | Severity | Fix owner |
| --- | --- | --- | --- | --- |
| D1 | M5-AC-37 | The Events tab "new" dot is placed 420 px right of its tab and is off screen at every size. Repro: new save, `Unlock all levels` (or clear `3-5`), open Levels: the dot is expected at the tab's top-right corner and is not there. Expected: gold dot inside the tab, gone after the first open. Actual: `visible` is true, x 1436 to 1464 on a 1080 wide screen. Fix in section 4 (1) | medium (the unlock hint of a whole track is invisible) | `ui-designer` / author of SOU-186 |
| D2 | M5-AC-38 | The "Events open" row on the `3-5` win overlay is not built. Repro: clear `3-5` for the first time: the overlay has no Events row. Expected (design 6.3): an Events icon and the words "Events open" on that clear only, none on a replay. Actual: no such code, scene or test. The design task split (13, M5-10) lists it for the Events UI Task (SOU-186) | medium (with D1 the player has no cue that Events opened) | `ui-designer`, or the Board cuts it |

### Observations (not defects)

| Id | Item | Observation | Severity |
| --- | --- | --- | --- |
| O1 | M5-AC-34 | The lock line is 42 px at 85% opacity (section 4 (2)); check on the phone | low |
| O2 | M5-AC-49 | Tier 7 and 8 headers, Events tab icon, band headers and map node art are not delivered (section 4 (3)) | low |
| O3 | M5-AC-24, 30 | Board changes of 2026-12-09 (`13e6683` no tide pause mark, `3811503` stronger slack) differ from the design text 4.2 and 8.1. The design file should say so | info |
| O4 | M5-AC-5 | `scenes/ui/main_menu/main_menu.tscn:272` still holds the placeholder `"0 / 90"`, never shown (code overwrites it). m5 7.4 asked for it to go | info |
| O5 | M5-AC-6 | A first-clear payout test for a tier 7 and a tier 8 level is cheap and missing | info |
| O6 | M5-AC-32 | A replay test (same seed, same slots, same skips) is cheap and missing | info |
| O7 | playtest | `aq` carries `ART_PENDING = ["trophy_7", "trophy_8"]` although the PNGs landed with SOU-187; check the constant is still needed | info |

## 6. Board checks (phone, sound, feel)

1. **The three items above** on the phone: the dot (after D1), the lock line, the tier 7 and 8 headers (screenshots at 1920, 2400, 2640).
2. **One tilt run of each of the 10 new levels** with one thumb (AC-9), notably `7-5`, `8-4` and `8-5` (three to four hazards).
3. **One bloom level (`7-1`) and one slack level (`8-1`) by hand:** the glow and the chip read without sound; the doubled "×2" pop; the flat surface and the held tide; no gust or visit starts during a slack; the drop timer keeps running (AC-20, 22, 23 to 26, 30). The Board already changed the slack look once; judge the final one.
4. **60 fps with 80 pieces during a bloom** (AC-22).
5. **Sounds:** `bloom_warn`, `bloom_merge` (twinkle above the merge, not a coin) and `slack_warn` against `book_unlock`, `coin` and `tide_turn`; none on the menu or map; Sound off mutes them (AC-53).
6. **Chip colours** (AC-50) and the glow against an arrow and a shark marker (AC-20).
7. **Play Console:** if the Total stars board has a maximum of 90, raise it to at least 120 before a Play Games test (design 14.2, step O1).

## 7. Playtest plan (design 10.2)

Unchanged from the design: 6 to 10 testers, 30 min on the climb from `7-1` and 20 min on the Events tab from `E-01`; targets T7 35%, T8 30%, bands 70, 45 and 30%; bloom merge share against coverage between 1.0 and 1.6; slack followed by a loss within 8 s at most 10%; 60% open the Events tab within a session. **Two things this QA pass changes about the plan:** the "share who open the Events tab" measure is meaningless until D1 is fixed (no tester can see the dot), and the log columns `blooms`, `bloom_merges`, `bloom_bonus`, `slacks`, `events_skipped` and `mode` = `event` exist and are tested (43 columns). **Where to look first:** `7-1` (teaches the bloom, ratio 0.95), `8-1` (teaches the slack), `8-5` (four hazards, bloom and slack, duty 0.54, first lever if under 20%), `E-12`, and band 1 against its 70% target.
