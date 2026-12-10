# Tide Merge M6 acceptance (QA pass, M6-12)

Task: SOU-215. Source: `docs/design/m6-design.md` section 13 (AC-1 to AC-32) and 4.8 (S1 to S21). Build: `main` at 776c15e (SOU-201 to SOU-214). Run on 2026-12-10, Godot 4.6.3, headless.

## 1. Verdict

**changes_requested.** No code defect was found: the smoke check is clean, the full suite is 856 passed, 0 failed, and `check_skin` reports 53 PASS, 0 FAIL, 0 SKIP. The pass is blocked by **missing evidence** that AC-23 and checklist rows S8, S10, S11, S14 and S16 require (D1, D2, D3 below), and by two tests the design asks for that do not exist (D4, D5). S12 (human test) is pending the Board phone test.

## 2. Commands run and results

| Command | Result |
| --- | --- |
| `godot --headless --path . --import` | exit 0; rewrote `default_bus_layout.tres` (known, not committed) |
| `godot --headless --path . --quit` | prints only the version line, no errors or warnings |
| `godot --headless --path . --script res://tests/run_tests.gd` | `Results: 856 passed, 0 failed`. Two `ERROR:` lines are expected (a test that loads a missing file on purpose, `Balance: user://does_not_exist.json`; "7 resources still in use at exit") |
| `check_skin` | the permission layer refused running `tools/check_skin.gd` on its own. Its full report is printed by `test_check_skin.gd.test_shipped_skins_pass` inside the suite: **`check_skin: 53 PASS, 0 FAIL, 0 SKIP`** (21.0 s) |

Calibration lines from that report: C5 adjacent dE Classic min 16.3 (file 13.0 holds); all-pairs min 16.3 (file 12.0 holds); P3 min 10.5 (file 8.4 holds); P2 floor `#164695` (lum 0.067) holds on the standard and all 8 tier scenes. Note: `data/balance.json` now holds `#164695`, not the `#1257B3` that 4.8 S13 and AC-20 still print; the design text should be updated (D6).

## 3. Acceptance criteria (section 13)

| AC | Result | Evidence |
| --- | --- | --- |
| 1 | PASS | `test_skins_screen`: `test_the_menu_row_is_shop_book_aquarium_skins_settings_of_168_by_140`, `test_the_focus_order_has_skins_between_aquarium_and_settings`, `test_the_skins_dot_lights_only_for_an_unseen_earned_skin`, `test_the_menu_button_opens_skins_after_the_entry_and_back_returns`. The gesture-bar clearance of the menu row at 2400 and 2640 is not shown by a named test: see D7 |
| 2 | PASS | `test_the_menu_button_opens_skins_after_the_entry_and_back_returns`, `test_skins_is_not_reachable_from_pause_game_over_the_map_or_the_shop` |
| 3 | PASS | `test_the_screen_layout_at_three_sizes`, `test_the_extra_height_of_a_taller_screen_goes_to_the_preview` |
| 4 | PASS | `test_the_chips_show_only_categories_with_content` (one-finger by design, no multi-touch input in the scripts) |
| 5 | PASS | `test_skins.test_a_new_install_has_the_defaults_equipped`, `test_progress_store.test_a_new_install_owns_and_equips_the_three_default_skins`, `test_the_default_is_the_first_card_and_is_equipped_on_a_new_install` |
| 6 | PASS | `test_a_tap_on_a_card_only_selects_it`, `test_the_preview_of_a_selected_skin_never_changes_the_equipped_one` |
| 7 | PASS (partial) | `test_the_creature_set_preview_is_a_same_size_4_4_3_grid`, `test_the_pool_theme_preview_is_the_pool_with_pieces_and_specials`, `test_the_effect_preview_merges_two_crabs_and_resets`. No test runs a preview twice and compares ("two runs show the same picture"); the previews use a fixed list, so low risk |
| 8 | PASS | `test_buying_candy_shore_spends_800_and_equips_it_in_one_write`, `test_skins.test_buying_a_set_spends_owns_and_equips_in_one_write` |
| 9 | PASS | `test_with_799_coins_the_button_is_greyed_and_a_tap_buys_nothing`, `test_too_few_coins_spend_nothing` |
| 10 | PASS | `test_equipping_an_owned_skin_is_one_tap_and_classic_is_the_unequip`, `test_equip_saves_at_once_and_classic_unequips` |
| 11 | PASS | `test_an_earned_skin_is_locked_with_its_condition_and_progress` (7 / 11, "Finish the Ocean Book"), `test_meeting_the_condition_makes_the_skin_owned_with_a_new_mark` |
| 12 | PASS | `test_skins.test_earned_skins_lock_unlock_and_mark_new` (Tide Ribbons un-owned after `clear_level_progress`, Pearl Shimmer stays with the book; both `NOT_FOR_SALE`, price 0), `test_progress_store.test_earned_skins_follow_the_book_and_the_event_maps` |
| 13 | PASS | `test_skin_creatures_in_game.test_the_set_is_read_at_game_start_never_during_a_game`, `test_skin_pool_fx.test_the_theme_is_read_at_game_start_never_during_a_game`, `test_the_effect_is_read_at_game_and_level_start_never_during_a_game` |
| 14 | PASS | `test_progress_store.test_version_3_and_4_files_keep_everything_and_gain_skins`, `test_a_version_1_file_loads_unchanged_and_gains_empty_level_data`, `test_a_version_2_file_loads_unchanged_and_gains_empty_m4_sections`, `test_owned_and_equipped_skins_survive_a_reload`, `test_bad_skin_keys_are_clamped_and_unknown_ones_kept`, `test_corrupt_empty_or_versionless_file_loads_the_backup`. A version 3 or 4 file is covered; version 1 and 2 are covered by the M1/M4 tests (they do not assert `[skins]` defaults) |
| 15 | PASS | `test_settings_skin_dev`: `test_own_all_skins_sets_every_own_and_no_earned_condition`, `test_reset_skins_clears_the_skins_section_only_and_the_dot_follows`; `test_progress_store.test_skin_developer_buttons_and_reset_progress`. "Reset best score leaves `[skins]`" has no test of its own: D8 (minor) |
| 16 | PASS | `test_the_coin_pill_counts_down_and_the_toast_shows`; balance cap by `test_acceptance_m2.test_ac4_the_balance_stays_between_0_and_the_cap_and_shows_as_an_integer` |
| 17 | PASS | `test_skins.test_the_skins_group_changes_no_other_tunable`, `test_the_charge_is_the_data_price`, `test_acceptance_core.test_design_chain_and_tunables_match_the_data_file` |
| 18 | PASS (code) | `test_skin_creatures_in_game`: `test_endless_pieces_draw_the_equipped_set`, `test_the_screen_huds_next_porthole_and_goal_pill_draw_the_equipped_set`, `test_levels_event_maps_and_the_daily_draw_the_equipped_set`, `test_skins_screen.test_the_equipped_creature_set_is_what_the_screens_read`. Book, aquarium and menu creatures are covered by the last one; the locked Book silhouette stays Classic (no separate test): see D8 |
| 19 | PENDING | No pixel diff of the specials exists. By eye, `art_src/review/SOU-M6-fix1/pile_1080x1920.png` shows the Buoy, Pearl and Jellyfish identical across Classic, Candy Shore and Neon Reef. D4 |
| 20 | PASS (code), eye PENDING | `test_skin_pool_fx`: `test_endless_shows_the_equipped_theme_and_levels_maps_daily_keep_their_tier`, `test_theme_scene_data_is_the_data_row_over_the_shared_art`, `test_theme_tint_row_swimmers_and_near_placement_apply`, `test_reduce_motion_keeps_the_theme_and_stops_its_motion`, `test_a_theme_without_its_art_shows_the_standard_scene`. No screenshot of a theme in game exists (D2) |
| 21 | PASS | `test_skin_pool_fx`: `test_merge_splash_changes_only_the_texture_and_tints`, `test_never_skinned_effects_stay_classic`, `test_reduce_motion_shows_the_classic_splash`, `test_a_player_merge_in_play_shows_the_equipped_splash`, `test_the_pop_power_up_stays_classic_in_play`, `test_classic_missing_art_and_forbidden_tints_fall_back` |
| 22 | PASS | `check_skin`: Classic, 8 tier scenes (S13 PASS each) and every shipped set, theme and effect: 53 PASS, 0 FAIL, 0 SKIP (section 4) |
| 23 | **FAIL** | The filled checklist per skin and the S8, S10, S11, S14 screenshots at 1080 x 1920, 2400 and 2640 are not all in `art_src/review/`. D1, D2, D3 |
| 24 | PASS | S5: Candy Shore adjacent min dE 22.9, Neon Reef 36.1 (both over 13.0; the design's 20 is the file value before M6-09 calibrated Classic itself, whose minimum is 16.3). Greyscale ladder: no greyscale copy exists, see S10 |
| 25 | PASS | `test_skins.test_an_incomplete_set_fails_the_check_and_draws_classic`, `test_a_set_without_art_draws_classic`, `test_skin_creatures_in_game.test_the_set_art_is_in_the_build` |
| 26 | PASS | `test_skins.test_the_shipped_catalogue_passes_the_data_checks`, `test_the_charge_is_the_data_price` |
| 27 | PASS | `test_skins.test_the_shipped_catalogue_passes_the_data_checks`, `test_the_data_checks_catch_each_broken_rule` |
| 28 | PASS | `test_skins_screen.test_no_ad_no_money_and_only_the_allowed_words_on_the_screen` |
| 29 | PASS | Grep of `scripts/common/skins.gd` and `scripts/**/skins*/**` for `AdService`, `ad_service`, `rewarded`, `admob`: no match; `NOT_FOR_SALE` for the earned skins |
| 30 | PASS (partial) | `test_skins.test_every_set_keeps_the_colliders_and_radii`. The design also asks for a scripted run of the same seeded level with the same taps under every skin; no such test exists. D5 |
| 31 | PASS | `test_skins.test_the_log_gets_the_three_skin_columns_last`, `test_an_older_log_with_fewer_columns_still_reads` |
| 32 | PASS (size), PENDING (device) | On disk (includes `.import` sidecars): `cs_candy_shore` 596 KB, `cs_neon_reef` 580 KB (budget 3 MB each), each effect 20 KB (0.2 MB), both themes together 60 KB for the whole `themes` folder (budget 150 KB each). The sum is far under 9 MB. Frame time on the phone needs the device |

## 4. Checklist 4.8 by skin

`check_skin` rows come from the report of section 2. A: all 11 creatures pass. The pattern and spot rows quote the worst creature.

### cs_candy_shore (creature set)

| # | Result | Evidence |
| --- | --- | --- |
| S1 | PASS | 11 of 11, worst plankton xor 0.0000 |
| S2 | PASS | 11 of 11, beyond r 190: 0 px, overlay near eyes: 0 px |
| S3 | PASS (tool); eye at 400 % UNVERIFIED | worst octopus navy xor 0.0044, edge ring 1.000. `art_src/review/SOU-M6-fix1/closeup_192.png` is at 192, not 400 % |
| S4 | PASS | worst plankton hue +23.5, lum +0.113, contrast 10.3:1 |
| S5 | PASS | adjacent min 22.9, all pairs min 22.9 |
| S6 | PASS | worst whale: 9 marks, max mark dE 25.9, smallest free mark 15.4 |
| S7 | PASS | red 0.00, white 0.06, translucent 0 |
| S8 | UNVERIFIED | `SOU-M6-fix1/ladder_small.png` (row 2, 64 px and smaller, on Classic water at the top and the 40 % colour) read by eye: all 11 species are distinct in shape. No owned-theme backgrounds are in it (D1) and nobody other than QA named them |
| S9 | PASS | 11 of 11, 64 px filled xor 0.0000 |
| S10 | UNVERIFIED | `ladder_game_size.png` exists. There is no greyscale copy (D1) |
| S11 | UNVERIFIED | `SOU-M6-fix1/pile_1080x1920.png` (middle panel): every piece and the three specials are findable. 2400 and 2640 are missing (D3) |
| S12 | PENDING | Board phone test, section 6 |
| S20 | PARTIAL | colliders and radii (AC-30); no seeded run (D5) |
| S21 | PASS | 596 KB for 3 MB |

### cs_neon_reef (creature set)

| # | Result | Evidence |
| --- | --- | --- |
| S1 | PASS | 11 of 11, xor 0.0000 |
| S2 | PASS | 0 px beyond r 190, 0 px near eyes |
| S3 | PASS (tool); eye at 400 % UNVERIFIED | worst turtle navy xor 0.0055; `SOU-M6-fix1/before_after_dolphin_eye_x4.png` shows the dolphin eye at 4x only |
| S4 | PASS | worst shrimp hue -22.0, lum -0.059, contrast 5.1:1 |
| S5 | PASS | adjacent min 36.1, all pairs min 28.1 |
| S6 | PASS | worst plankton: 0 marks, 1 light-edge part |
| S7 | PASS | clownfish red 0.00 white 0.06 |
| S8, S10, S11 | UNVERIFIED | `ladder_small.png` row 3 and the right panel of `pile_1080x1920.png`: readable by eye, same gaps as Candy Shore |
| S9 | PASS | 64 px xor 0.0000 |
| S12, S20, S21 | PENDING, PARTIAL, PASS | as above; 580 KB |

### cs_classic

S1 to S7 and S9: PASS (calibration baseline).

### pt_twilight_reef, pt_emerald_cove (pool themes)

| # | Twilight Reef | Emerald Cove |
| --- | --- | --- |
| S13 | PASS: darkest lum 0.159 (floor 0.067), brightest 0.587, hue 233..241, creature dE min 13.1 | PASS: darkest 0.205, brightest 0.827, hue 164..175, dE min 14.5 |
| S15 | PASS: warm shape 0 x 0, far tints [0.22 0.32], 1 swimmer at 0.18, rays 0.90, 5 near plants | PASS: warm 0 x 0, far [0.18 0.24 0.32], 1 swimmer at 0.16, 6 near plants |
| S11, S14, S16 | UNVERIFIED: no theme screenshot of any size exists (D2) | same |
| S12 | PENDING | PENDING |
| S20 | covered by AC-30 colliders only | same |
| S21 | PASS (60 KB for both) | |

Note for the eye: `check_skin` says the water floor of `pt_classic` and the tier scenes is untouched, and the floor in `balance.json` is the calibrated `#164695` (D6).

### Merge effects

| # | Sparkle Burst | Confetti Pop | Pearl Shimmer | Tide Ribbons |
| --- | --- | --- | --- | --- |
| S17 | PASS: 12 / 0.60 s / 18, drawn area 136 (Classic 208) | PASS: 180 | PASS: 170 | PASS: 165 |
| S18 | PASS: closest signal dE 36.3, alpha max 0.88 | 31.3, 0.88 | 64.7, 0.85 | 58.0, 0.88 |
| S19 | PASS (tool and `test_reduce_motion_shows_the_classic_splash`) | same | same | same |
| S18 eye | UNVERIFIED: `SOU-M6-fix2/fx_splash.png` exists; see the open question in `SOU-M6-05/README.md` whether Sparkle Burst reads apart from the bloom golden pop (needs the engine, with a bloom) | | | |
| S20 | covered by AC-21 tests | | | |
| S21 | PASS: 20 KB | 20 KB | 20 KB | 20 KB |

## 5. Defects

Nothing here is a code defect. None is fixed in this Task (QA does not change code or art). Each needs a Task before M6 can be called accepted.

- **D1 (AC-23, S8, S10): the review evidence is incomplete.** Steps: open `art_src/review/` for every M6 key (SOU-202, SOU-M6-fix1). Expected: a filled 4.8 checklist per skin, a 64 px ladder on Classic water **and on each owned theme**, and a greyscale copy of the size ladder. Actual: no filled checklist, no greyscale ladder, and the 64 px ladder is on Classic water only. Severity: medium. Owner: `game-artist`.
- **D2 (AC-23, S11, S14, S16, AC-20): no pool theme screenshot exists.** Steps: search `art_src/review/` for Twilight Reef or Emerald Cove. Expected: a pile screenshot and the S14 overlays (limit line, tide indicator, current, shark marker, bloom, slack, timer ring, meter ring) at lowest and highest tide, at three sizes. Actual: none. The tool and the tests pass but the design makes this an eye check. Severity: medium. Needs a windowed run; QA's permission layer allows only the Deckbound screenshot runner, so the author or the Board must produce the frames.
- **D3 (AC-23, S11): the pile test exists at 1080 x 1920 only.** Expected: 1080 x 1920, 2400 and 2640 for each set and theme. Severity: medium.
- **D4 (AC-19): no test or diff that the Buoy, Pearl and Jellyfish are pixel-identical in every skin.** Only the by-eye pile panel. Severity: low; suggested: a test that renders the specials with each set and compares the texture hashes.
- **D5 (AC-30, S20): no scripted seeded-level run.** Only colliders and radii are compared. Severity: low to medium; suggested: a test that replays the same seed and taps under Classic, each set, theme and effect and compares score, merges, drops and loss.
- **D6 (docs): m6-design 4.4 S13, AC-20 and 4.8 still say the water floor is `#1257B3`; `data/balance.json` and the tool use the calibrated `#164695`.** Owner: `game-designer` (design decision recorded in `docs/qa/skin-checklist.md`, section 1).
- **D7 (AC-1): no named test checks the menu row against the gesture bar and notch at 2400 and 2640** (the Skins screen has one). Severity: low.
- **D8 (AC-15, AC-18): no test of its own for "Reset best score leaves `[skins]`" or for the locked Book page keeping the Classic silhouette under a set.** Severity: low.

## 6. Pending Board phone test (S12, and the AC-32 frame time)

An APK is built only on the Board's word. When it exists, on the phone (portrait):

1. Install it on the studio phone, open the Skins screen from the menu, buy Candy Shore with the dev button "Grant 500 coins" plus play, or use "Own all skins" (Settings, developer).
2. **S12 for each creature set (first set: Candy Shore) and each theme (Twilight Reef, Emerald Cove):** equip it, start an endless game, play until about seven pieces rest with a Buoy, Pearl and Jellyfish among them. Show the screen to five testers for five seconds each, then hide it. Each tester must name the largest piece and the Buoy. Record "n of 5" per skin. The bar is 5 of 5.
3. **AC-32:** start a game with Candy Shore, Neon Reef, each theme and each effect equipped and note any visible hitch at the start (the bar is no frame over 50 ms).
4. Check the menu row of five buttons clears the gesture bar and notch, and the Skins button gold dot appears after "Unlock all earned skins" and goes after opening the screen.
5. Report the tester counts and any skin where the Buoy was not found.
