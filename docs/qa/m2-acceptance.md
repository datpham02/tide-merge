# Tide Merge M2 acceptance check (QA report)

Task: SOU-152 (M2-14). Build: `main` at `ffb9210` (all M2 tasks merged, 345 tests). Checked against `docs/design/m2-design.md` section 13 (AC-1 to AC-56) with the section 7.2 variant rules, the Board's 2026-12-05 and 2026-12-06 wording changes and `docs/audio/m2-audio-spec.md`. Run on the studio machine, Godot 4.6.3 stable, Windows, headless. No phone was used. No product code was changed.

## Verdict

**The M2 rules hold, with one failing criterion (AC-43, defect D1) and one design deviation outside section 13 (D2).** Both are small and neither blocks the phone checks: D1 is a 0.8 s drop lock during a wave, D2 is three small "+2" labels instead of one "+6". The Board decides whether to fix them before the final APK. Five criteria cannot be settled without a phone, a screen or ears (section 5).

Summary line: **56 criteria: 50 PASS, 1 FAIL, 5 UNVERIFIED.**

| Result | Criteria |
| --- | --- |
| PASS (50) | AC-1 to AC-42, AC-44 to AC-47, AC-50, AC-51, AC-53, AC-56 |
| FAIL (1) | AC-43 (D1) |
| UNVERIFIED (5) | AC-48, AC-49, AC-52, AC-54, AC-55 |

How to read a result. **PASS**: every clause was checked by a test (named), by a search, or by both, and held. **FAIL**: a clause does not hold; the defect is in section 3. **UNVERIFIED**: no clause failed, but at least one needs a phone, a live screen or audio; the Board check is in section 5. "Existing test" means a test in the repository before this task; I read the names and the clauses cited and ran them. "New test" means a check in `tests/test_acceptance_m2.gd`, added here.

## 1. Commands and outputs

Run from the repository root, the commands of `AGENTS.md`.

- `godot --headless --path . --import`: ran to the end.
- `godot --headless --path . --script res://tests/run_tests.gd` on `main` before any change: `Results: 345 passed, 0 failed`, exit 0.
- Same command with `tests/test_acceptance_m2.gd` added: `Results: 350 passed, 2 failed`, exit 1. The two failures are the two new checks that assert designed behaviour the build does not have (D1, D2); no other test fails. Lines of the new file:

```
PASS test_acceptance_m2.gd.test_ac4_the_balance_stays_between_0_and_the_cap_and_shows_as_an_integer
PASS test_acceptance_m2.gd.test_ac2_ac29_coins_and_book_entries_are_saved_at_the_start_of_the_sink_and_survive_a_relaunch
PASS test_acceptance_m2.gd.test_ac15_a_held_tilt_button_does_not_stop_arming_or_picking
PASS test_acceptance_m2.gd.test_ac20_ac44_what_feeds_the_wave_meter_and_what_does_not_in_every_variant
PASS test_acceptance_m2.gd.test_ac25_ac26_ac52_book_unlocks_follow_the_rules_in_every_variant
FAIL test_acceptance_m2.gd.test_known_defect_d1_a_sweep_does_not_lock_drops_in_any_variant
FAIL test_acceptance_m2.gd.test_known_defect_d2_a_sweep_shows_one_score_pop_with_the_total
Results: 350 passed, 2 failed
```

  Failure messages (each variant fails the same way):
  `a tap during the sweep drops the waiting piece (AC-43): expected 1, got 0` and
  `one score pop with the total, not one per piece: expected ["+6"], got ["+2", "+2", "+2"]`.
- The exit is 1 only because of those two checks. When D1 and D2 are fixed the suite exits 0. The existing test `test_wave_meter.gd.test_the_sweep_removes_exactly_plankton_and_shrimp_left_to_right_for_2_each` asserts "drops are locked during the sweep" (line 227); the D1 fix task must change that line, because it pins the behaviour AC-43 forbids.
- The new tests use `user://test_acceptance_m2_*_<pid>.cfg/csv` only. `test_player_files_untouched.gd` still passes. The Godot import left two untracked `.uid` files (`tests/test_m2_wiring.gd.uid`, `tests/test_ocean_book.gd.uid`) outside this task's write set; they are not committed here.

## 2. Criteria

Variant column: the section 7.2 variants the criterion was checked in (N = None, Ti = Tilt, Td = Tide, B = Both; "any" = the rule cannot differ by variant, checked in None).

### Coins

| ID | Result | Evidence | Variants |
| --- | --- | --- | --- |
| AC-1 | PASS | `test_economy.test_worked_examples_of_2_2` (38, 7, 167), `test_formula_reads_every_term_from_the_data_file` (divisor 20 gives 68, no code change), new `test_ac4_...` (39 points and a shrimp give 0) | any |
| AC-2 | PASS | `test_m2_wiring.test_a_lost_game_pays_its_coins_once_at_the_start_of_the_sink` (file has the balance before the sink ends); new `test_ac2_ac29_...` reads the file during the sink (a kill) and "relaunches" it | N Ti Td B |
| AC-3 | PASS | `test_m2_wiring.test_restart_and_home_pay_once_and_a_game_the_system_ends_pays_nothing` (Restart, Home from Pause, background and close pay nothing) | any |
| AC-4 | PASS | new `test_ac4_...` (never below 0, stops at 99999, coins above are lost, saved capped, integer text), `test_progress_store.test_out_of_range_values_are_clamped`, `test_economy.test_coins_are_capped_and_saved_with_the_game` | any |
| AC-5 | PASS | `test_shop_and_menu_m2.test_the_coin_countup_method_counts_bounces_and_skips` (clamp(0.02 x N, 0.4, 1.2)), `test_m2_wiring.test_a_game_from_the_menu_earns_unlocks_and_shows_its_coins_with_the_coin_cue` (at most 8 `coin` cues, a tap on the panel skips, saved balance unchanged at the skip) | any |
| AC-6 | PASS | `test_shop_and_menu_m2.test_shop_opened_from_pause_does_not_exist_and_the_hud_shows_no_coins`, `test_menu_has_no_coin_pill_...`, `test_the_menu_shows_no_coin_balance_on_launch_or_on_the_return_from_a_game`; Shop pill: `test_the_shop_has_three_cards_...` | any |

### Power-ups

| ID | Result | Evidence | Variants |
| --- | --- | --- | --- |
| AC-7 | PASS | `test_economy.test_start_inventory_is_granted_once`, `test_progress_store.test_existing_file_without_the_flag_never_grants_again`, `test_m2_wiring.test_the_start_inventory_is_given_once_and_tests_never_use_the_players_file` | any |
| AC-8 | PASS | `test_power_ups.test_pop_removes_a_clownfish_spends_one_and_gives_nothing` (x1 to x0, saved at once, no score, no drop, no coin path), `test_power_up_tray.test_the_fan_opens_above_the_button_in_order_and_closes_again`, `test_arming_lifts_only_that_slot_12_px_...`, `test_valid_targets_pulse_a_white_ring_while_pop_or_shrink_is_armed` | N Ti Td B via `test_pop_shrink_and_wave_now_in_every_twist_variant` |
| AC-9 | PASS | `test_power_ups.test_valid_targets_per_size_and_special`, `test_pop_on_a_whale_shakes_and_spends_nothing_pearl_and_jellyfish_are_valid` (whale, waiting piece, Buoy refused; Pearl and Jellyfish valid) | any |
| AC-10 | PASS | `test_power_ups.test_shrink_makes_an_octopus_a_turtle_at_the_same_centre_and_velocity` (size 7 to 6, centre, velocity, size 1 / 10 refused, no score, no largest-size count); new `test_ac25_ac26_ac52_...` (the turtle stays locked, no coins) | N Ti Td B for the unlock rule |
| AC-11 | PASS | `test_power_ups.test_a_turtle_shrunk_to_a_puffer_merges_with_a_puffer` (normal score, feeds the meter) | any |
| AC-12 | PASS | `test_power_ups.test_arm_only_when_owned_and_cancel_by_slot_back_and_timeout`, `test_empty_water_cancels_and_drops_nothing_then_the_next_tap_drops`, `test_no_power_up_in_pause_...` (Pause cancels) | any |
| AC-13 | PASS | `test_power_up_tray.test_touches_on_the_button_and_slots_never_drop_and_an_outside_tap_only_closes_the_fan`, `test_android_back_closes_the_fan_before_it_opens_pause`, `test_pause_closes_an_open_fan`, `test_a_use_or_the_free_wave_or_a_timeout_closes_the_fan`, `test_at_rest_the_fan_is_shut_nothing_is_armed_and_no_pill_shows`, `test_a_cancelled_arm_hides_the_pill_and_closes_the_fan`; `test_power_ups.test_a_tap_kept_during_the_cooldown_is_discarded_when_a_slot_is_armed`; taps in the pool and below the floor: `test_acceptance_touch.test_a_real_tap_drops_at_the_touch_x_clamped_and_straight_down` | any |
| AC-14 | PASS | `test_power_ups.test_the_drop_timer_runs_while_armed_and_a_use_keeps_next_and_the_cooldown` (timer on: keeps running while armed; a use starts no cooldown, leaves Next alone and does not reset the timer), `test_auto_drop.test_an_armed_slot_and_a_sweep_do_not_stop_the_timer_or_the_auto_drop` (by its name: the auto-drop still fires while a slot is armed; I did not re-read its body), `test_acceptance_core.test_shipped_game_logs_auto_drops_zero` (shipped data: no auto-drop) | any |
| AC-15 | PASS | `test_power_ups.test_a_second_finger_does_not_pick`; new `test_ac15_a_held_tilt_button_does_not_stop_arming_or_picking` (the held tilt button is not a counted finger; arm and pick still work) | N Ti Td B |
| AC-16 | PASS | `test_power_ups.test_a_pop_in_the_last_frame_of_the_loss_timer_wins` (the timer resets to 0; a shrunk piece over the line still counts, no new exempt time) | any |
| AC-17 | PASS | `test_power_ups.test_no_power_up_in_pause_the_celebration_the_sink_or_on_the_menu` (Pause, celebration cancels an arm, sink, Game Over, menu: nothing arms, nothing spent); Shop and Book run no game: `test_ocean_book.test_the_book_runs_no_game_and_opens_no_other_screen`, `test_shop_and_menu_m2.test_the_menu_lock_applies_to_the_shop_and_book_buttons`; the tray is off under Pause: `test_power_up_tray.test_android_back_closes_the_fan_before_it_opens_pause` | any |
| AC-18 | PASS | `test_power_ups.test_wave_slot_full_meter_is_free_and_wave_now_takes_two_taps` | N Ti Td B via `test_pop_shrink_and_wave_now_in_every_twist_variant` and `test_wave_meter.test_the_wave_works_in_every_twist_variant` |
| AC-19 | PASS | `test_power_ups.test_nothing_to_sweep_spends_nothing_and_leaves_the_meter_full` (both sources) | any |
| AC-20 | PASS | `test_power_ups.test_pop_removes_a_clownfish_...` and the Shrink test (meter and combo unchanged); new `test_ac20_ac44_...` (Pop, Shrink, Buoy hop and Wave now leave meter, combo and merge count) | N Ti Td B |

### Shop

| ID | Result | Evidence | Variants |
| --- | --- | --- | --- |
| AC-21 | PASS | `test_shop_and_menu_m2.test_shop_back_and_close_return_to_the_menu`, `test_shop_from_game_over_returns_to_game_over_without_a_replay`, `test_shop_opened_from_pause_does_not_exist_...` | any |
| AC-22 | PASS | `test_shop_and_menu_m2.test_buy_with_enough_coins_charges_adds_one_saves_and_asks_no_confirm` (100 coins: balance 10, x+1, file at once), `test_buy_states_not_enough_coins_and_full` (59 coins greyed and shakes, x3 greyed with a check) | any |
| AC-23 | PASS | `test_shop_and_menu_m2.test_prices_follow_the_data_file`, `test_economy.test_price_change_in_the_file_changes_the_charge` | any |

### Ocean Book

| ID | Result | Evidence | Variants |
| --- | --- | --- | --- |
| AC-24 | PASS | `test_ocean_book.test_the_menu_book_button_opens_a_list_of_eleven_locked_cards_on_a_new_install`, `test_a_locked_card_is_a_flat_navy_silhouette_in_its_bubble_with_no_eyes` | any |
| AC-25 | PASS | `test_m2_wiring.test_a_first_size_unlocks_with_its_toast_and_cue_0_25_s_after_the_merge`; new `test_ac25_ac26_ac52_...` (plankton drop +2 and shrimp +3 silent and saved at once, crab queues the toast, `book_unlock` not before 0.25 s) | N Ti Td B |
| AC-26 | PASS | new `test_ac25_ac26_ac52_...` (the waiting piece unlocks nothing, a second crab pays nothing, Shrink unlocks nothing), `test_economy.test_piece_entered_pool_counts_and_unlocks_first_time`, `test_m2_wiring.test_specials_and_shrink_never_unlock_or_count` | N Ti Td B |
| AC-27 | PASS | `test_ocean_book.test_a_locked_page_shows_the_silhouette_a_hint_and_the_small_reward_only`, `test_an_unlocked_page_shows_art_name_size_fact_date_count_and_the_earned_reward`, `test_the_eleven_names_and_facts_are_the_design_text_and_fit_two_lines`, `test_the_hint_of_a_locked_page_names_the_previous_creature_only_when_it_is_unlocked` | any |
| AC-28 | PASS | `test_ocean_book.test_the_arrows_go_to_the_neighbour_locked_pages_included_and_stop_at_the_ends`, `test_a_horizontal_swipe_changes_the_page_and_a_short_drag_does_not`, `test_back_goes_page_to_list_to_menu_one_step_per_press` | any |
| AC-29 | PASS | `test_m2_wiring.test_a_game_from_the_menu_earns_unlocks_...` (unlocks saved at once, Game Over book row); new `test_ac2_ac29_...` (entries and coins read back from the file) | N Ti Td B |
| AC-30 | PASS | `test_ocean_book.test_unlocked_cards_show_the_creature_name_and_the_new_seal_until_opened`, `test_opening_a_page_marks_it_seen_...`, `test_the_menu_dot_follows_has_unseen`, `test_a_locked_entry_never_lights_the_dot` | any |
| AC-31 | PASS | `test_ocean_book.test_specials_have_no_page_and_the_book_has_exactly_eleven`; new `test_ac20_ac44_...` (a Pearl that makes a puffer unlocks size 5) | N Ti Td B for the Pearl |
| AC-32 | PASS | `test_m2_wiring.test_book_unlock_waits_for_the_whale_chord_and_the_celebration`, `test_audio.test_book_unlock_waits_until_the_whale_chord_has_stopped` | any |

### Special pieces

| ID | Result | Evidence | Variants |
| --- | --- | --- | --- |
| AC-33 | PASS | `test_specials.test_about_9_percent_of_1000_pieces_are_specials`, `test_specials_split_about_4_2_3`, `test_never_in_the_opening_and_the_first_special_can_be_piece_4`, `test_never_two_specials_among_the_waiting_piece_and_next`, `test_specials_off_draws_none` | any |
| AC-34 | PASS | `test_specials.test_a_waiting_special_has_no_drop_timer` (timer off and `drop_timer_enabled` = true) | any |
| AC-35 | PASS | `test_specials.test_buoy_clips_onto_a_crab_rises_and_hops_to_the_queue` (60 units/s, straight, shrimp beside it not pushed, no merge or target, Next shows it at once, one `drop_swap`), `test_a_buoy_return_goes_to_the_front_and_nothing_is_lost` | N, plus `test_tilt_does_not_bend_the_rise_...` N Ti Td B |
| AC-36 | PASS | `test_specials.test_buoy_lets_go_on_a_large_creature_a_special_or_the_floor`, `test_a_second_returned_piece_falls_back_at_the_top` | any |
| AC-37 | PASS | `test_specials.test_buoy_clips_onto_a_crab_...` (loss timer stays 0 high over the line), `test_loss_exclusion_is_only_for_lifted_and_going_pieces` | any |
| AC-38 | PASS | `test_specials.test_a_pearl_on_a_clownfish_makes_a_puffer`, `test_a_pearl_on_the_floor_or_on_a_special_waits` (floor, wall, two Pearls), `test_a_pearl_on_a_whale_makes_a_blue_whale_clear`, `test_a_normal_merge_wins_over_a_pearl_in_the_same_step`; new `test_ac20_ac44_...` (combo step, size 5 score) | N Ti Td B for the new check |
| AC-39 | PASS | `test_specials.test_jellyfish_shelf_pulse_and_dissolve`, `test_jellyfish_sticks_on_a_piece_in_every_variant`, `test_a_piece_resting_on_a_jellyfish_is_still`; counts for the loss rule and Pop: `test_power_ups.test_a_pop_in_the_last_frame_...`; Shrink refused: `test_valid_targets_per_size_and_special` | N Ti Td B |
| AC-40 | PASS | `test_specials.test_the_whale_celebration_removes_specials_without_bonus` | any |

### Wave meter

| ID | Result | Evidence | Variants |
| --- | --- | --- | --- |
| AC-41 | PASS | `test_wave_meter.test_combo_levels_and_meter_values_for_a_scripted_run_of_merges` (1..5 = 15, a merge after more than 1.5 s adds 1 and resets, cap 40), `test_real_merges_feed_the_meter_with_their_combo_level` | any |
| AC-42 | PASS | `test_wave_meter.test_a_full_meter_holds_until_tapped_and_never_fires_by_itself`, `test_the_sweep_removes_exactly_plankton_and_shrimp_left_to_right_for_2_each` (0.8 s, left to right, 2 each, `wave_sweep` once, meter resets), `test_the_meter_does_not_fill_during_the_celebration_and_no_wave_starts`, `test_power_up_tray.test_the_button_ring_fills_in_twenty_steps_and_glows_gold_when_full`, `test_wave_sweep_view.*`. See D2 for a design 6.2 deviation outside this criterion | N Ti Td B via `test_the_wave_works_in_every_twist_variant`; `wave_sweep` once per variant in `test_audio_flow` |
| AC-43 | **FAIL** | D1: a tap while a sweep runs drops nothing. New `test_known_defect_d1_...` fails in all four variants; the cooldown and the drop timer clauses hold (`test_auto_drop.test_an_armed_slot_and_a_sweep_do_not_stop_the_timer_or_the_auto_drop`), the Wave slot greys for the sweep (`test_power_ups.test_wave_slot_full_meter_...`) | N Ti Td B (all fail) |
| AC-44 | PASS | new `test_ac20_ac44_...` (a Pearl merge feeds; a wave removal, Pop and a Buoy hop do not), `test_power_ups.test_a_turtle_shrunk_to_a_puffer_merges_with_a_puffer` (a Shrink-caused merge feeds) | N Ti Td B |

### Save, reset, screens

| ID | Result | Evidence | Variants |
| --- | --- | --- | --- |
| AC-45 | PASS | `test_m2_wiring.test_the_developer_buttons_grant_coins_and_reset_progress_in_a_debug_build` (Grant 500, Reset progress with confirm), the Reset best score lines (coins and book kept), `test_economy.test_reset_best_score_leaves_progress_alone`, `test_ui_settings.test_reset_best_score_needs_a_confirm` | any |
| AC-46 | PASS | `test_progress_store.test_corrupt_empty_or_versionless_file_loads_the_backup`, `test_bad_file_and_bad_backup_give_the_first_launch_state`, `test_out_of_range_values_are_clamped`, `test_missing_file_is_the_first_launch_state` | any |
| AC-47 | PASS | `test_m2_wiring.test_the_log_has_the_ten_m2_columns_with_the_games_values`, `test_playtest_log.test_columns_match_the_design`, `test_an_old_shorter_log_is_appended_to_not_rewritten` | any |
| AC-48 | UNVERIFIED | Order, 70% and 82% centres, 136 px, no coin pill, 0.43 s entry at the three sizes: `test_shop_and_menu_m2.test_menu_has_no_coin_pill_and_the_row_in_order_at_the_three_sizes`, `test_menu_buttons_are_the_four_in_focus_order_and_nothing_else`, `test_the_entry_is_still_four_steps_of_0_43_s_...`; Home lock 0.63 s: `test_menu_flow` / `test_acceptance_touch`. "Nothing under the gesture bar or the notch" needs real insets (section 5, P1) | at the three sizes |
| AC-49 | UNVERIFIED | Button, fan, hint pill and toast clearances at 1080 x 1920, 2400, 2640: `test_power_up_tray.test_the_button_the_fan_and_the_hint_pill_fit_at_the_three_phone_sizes`, `test_hud_ring_clearance.*`, `test_ocean_book.test_the_longest_name_fits_the_toast_slot`. "The Pause overlay covers the tray" is a draw-order look; the tests only prove the tray does nothing under Pause (section 5, P2) | at the three sizes |
| AC-50 | PASS | `test_power_up_tray.test_touches_on_the_button_and_slots_never_drop_and_an_outside_tap_only_closes_the_fan`, `test_power_ups.test_empty_water_cancels_...`; the hint pill is drawn only while a slot is armed and an armed tap never drops (`game.gd` `pointer_pressed`); a tap on water or below the floor drops: `test_acceptance_touch.test_a_real_tap_drops_at_the_touch_x_clamped_and_straight_down` | any |
| AC-51 | PASS | `test_shop_and_menu_m2.test_the_shop_sells_for_coins_only_with_no_ad_or_money_price`, `test_main_scene.test_ad_service_stub_never_has_an_ad`, `test_ui_screens.test_every_button_is_big_enough_and_no_ad_ui_exists`; a search of `scripts/` for admob, interstitial, rewarded, billing, in_app and `has_singleton` finds nothing but the stub's comment; no `addons/` folder. The tree holds an `export_presets.cfg` (see O2) | any |

### Twists, audio, Game Over

| ID | Result | Evidence | Variants |
| --- | --- | --- | --- |
| AC-52 | UNVERIFIED | Pop, Shrink, Wave now and a book unlock work in each variant (Tilt with its buttons held): `test_power_ups.test_pop_shrink_and_wave_now_in_every_twist_variant`, new `test_ac25_ac26_ac52_...`, `test_ac20_ac44_...`; the Buoy's 132 above the 130 high tide: `test_specials.test_tilt_does_not_bend_the_rise_and_the_float_height_clears_high_tide`. Tilt in **Motion** mode needs a gyroscope (section 5, P3) | N Ti(Buttons) Td B pass; Ti(Motion) open |
| AC-53 | PASS | `test_specials.test_tilt_does_not_bend_the_rise_and_the_float_height_clears_high_tide`, `test_jellyfish_sticks_on_a_piece_in_every_variant` | N Ti Td B |
| AC-54 | UNVERIFIED | Names, voices, Sound off, no game cue on the menu, `book_unlock` never over `whale_chord`, at most 8 `coin` per count-up: `test_audio.test_m2_cues_are_registered_with_the_voice_limits_and_lists_of_the_m2_spec`, `test_coin_is_taken_first_when_every_player_is_busy`, `test_book_unlock_waits_until_the_whale_chord_has_stopped`, `test_sound_off_mutes_sfx_and_starts_no_effect_while_the_music_plays`, `test_audio_flow.*`, `test_m2_wiring`. "`coin` once per purchase" is not covered by any test (the Shop calls the `Audio` autoload, which reads the player's settings) and how the cues sound is for ears (section 5, P4) | any |
| AC-55 | UNVERIFIED | Cues and pitches: `drop_swap` for Pop, Shrink at 0.8, `ui_tap` for arm and cancel (`test_power_ups.*`); 30 ms and 60 ms in the data file (`test_power_ups.test_the_design_values_are_in_the_data_file`, `test_balance`). That the phone vibrates only with Haptics on cannot be observed headless (section 5, P5) | any |
| AC-56 | PASS | `test_shop_and_menu_m2.test_game_over_order_play_again_home_shop_in_one_column`, `test_game_over_with_the_coin_and_book_rows_still_fits_the_screen`, `test_shop_from_game_over_returns_to_game_over_without_a_replay`, `test_ui_screens.test_game_over_shows_the_result_and_play_again_restarts`, `test_menu_flow.test_menu_best_score_is_current_after_every_game_and_after_reset` | any |

## 3. Defects

| ID | Criterion | Severity | Steps | Expected | Actual |
| --- | --- | --- | --- | --- | --- |
| D1 | AC-43 (design 6.2: "The sweep does not lock input. Drops ... keep working") | Medium | Fill the meter (or buy Wave now), start a sweep with a piece waiting, tap the pool during the 0.8 s. Test: `test_known_defect_d1_a_sweep_does_not_lock_drops_in_any_variant`. | The tap drops the waiting piece (or is kept for the cooldown). | Nothing drops while `_sweeping` is true (`scripts/game/game.gd` `pointer_pressed`, `if _sweeping: return`; the doc comment on `pointer_pressed` states the lock). A tap in those 0.8 s is lost, in all four variants. The test `test_wave_meter.test_the_sweep_removes_exactly_...` (line 227) pins the locked behaviour and must change with the fix. |
| D2 | Design 6.2 and 9.1 (not a section 13 item; AC-42 still passes) | Low | Sweep three plankton and shrimp (Wave now). Test: `test_known_defect_d2_a_sweep_shows_one_score_pop_with_the_total`. | One score pop with the total ("+6") at the end, no pop per piece. | A "+2" pops over every removed piece (`game.gd` `_wave_pop` calls `_effects.score_pop` per piece). The score added is right. |

D1 is a clear design/build mismatch the Board may also choose to accept (a 0.8 s lock is hard to feel); if accepted, change AC-43 and design 6.2 and drop the pin. Neither defect affects coins, saves or the book.

## 4. Observations (no criterion fails)

- **O1.** The sweep time key is `wave_sweep_s` in `data/balance.json` and the code, `wave_sweep_time_s` in design section 11. A naming difference only; the value is 0.8 as designed. The designer may change the document.
- **O2.** `export_presets.cfg` is present in the tree. This task did not add it and builds no APK. It is outside what AC-51 checks (no ad SDK, none found); the Board may confirm it is the approved M1 preset.
- **O3.** A piece a Buoy returned counts again in the book's "Made n times" when it is dropped (`_drop_held` calls `_enter_pool`). Design 4.2 says "entered the pool or was created by a merge": arguably it entered once. No unlock or coin is affected. Left as is; the analyst should know the count can be one high per Buoy return.
- **O4.** The headless run prints two engine messages in every run, on `main` too (an `ObjectDB instances leaked` warning and a `Condition "p_elem->_root" is true` error from `self_list.h`) and the expected `Balance: user://does_not_exist.json` error from a negative test. None come from the new file.

## 5. Board phone checks (for the UNVERIFIED items)

Use the final APK on a real phone, with Sound and Haptics on unless a step says otherwise.

- **P1 (AC-48).** Open the menu on a phone with a notch or a gesture bar: Play, then the row Shop, Book (or "Ocean Book"), Settings. Nothing is under the notch or the gesture bar; each button is easy to hit with the thumb. Tap Home from Pause, then try to tap the menu at once: it ignores taps for about 0.6 s.
- **P2 (AC-49).** In a game, tap the power-up button under Next and open the fan: Pop, Shrink and Wave sit in the water above the limit line, over nothing. Open Pause: the button and fan are under the dim overlay and cannot be tapped. Repeat on a tall phone (2400 or 2640 high).
- **P3 (AC-52).** In Tilt with **Motion** control (and in Both), use a Pop, a Shrink, a Wave now and see a new book entry; tilt the phone while arming a slot. They work as in the other variants.
- **P4 (AC-54).** Listen for `coin` (a soft chime) in the Game Over count-up: it ticks up to 8 times, higher each time. Buy one power-up in the Shop: exactly one `coin`. The Wave sweep sounds quick and fizzy, unlike the slow Tide turn (play a Tide game). A new Ocean Book entry plays three rising notes after the merge sound, never over the whale chord. With Sound off, none of these play. Nothing but a purchase makes a sound on the menu.
- **P5 (AC-55).** With Haptics on, a Pop and a Shrink give a short buzz, a wave a longer one; with Haptics off, none. No buzz for a purchase, a coin count-up or a book unlock.
- **Also, for D1.** During a wave, tap the pool: today the tap does nothing. Decide whether to fix D1 or to accept it and change AC-43.
