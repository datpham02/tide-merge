# Tide Merge: M1 design (first playable)

Status: draft for Director review. Follows the Board decisions of 2026-12-03 (SOU-105) and `docs/vision.md`.

**Revision 9 (2026-12-07, SOU-176): wording brought in line with the M4 design (M4, Board 2026-12-07).** Wording only; no rule, number or file value changes here beyond what `docs/design/m4-design.md` decided. The Board approved that file on 2026-12-07 (all decisions D1 to D20 as recommended); where it differs from this one, **it wins**. Only the places below change.
- **Section 9, rewarded-ad placement map:** replaced by m4-design section 6 and marked in place. Revive is kept (endless Game Over, and now also the level fail "Pile too high"; 1 per game, 5 a day shared); **Extra moves / Skip tokens, the Free power-up and Double coins are cut** (m4-design 6.2, decision D8); the Daily chest is kept with new numbers and a new place, the Shop (40 coins, once a day, no free version; m4-design 6.7, decisions D7 and D19); **+5 drops** is a new placement (m4-design 6.6). `ads_per_day_max` = 10 and "no button when no ad" are kept. The ad interface is built in M4, not M2 (m4-design 6.8).
- **Wherever an older revision or section below still says** "the daily chest on the main menu", "a free 30-coin chest" or "Skip tokens" as a reward, **this revision wins**: the chest is a strip in the Shop, with no free version, and the Skip token is not a reward. Open questions 7 and 8 are closed by it.

**Revision 8 (2026-12-07, SOU-169): wording brought in line with the Board decisions taken while M3 was built.** Wording only; no rule, number or file value changes here (the build already follows them). Only the decision below touches this file.
- **No tilt buttons (Board 2026-12-06).** Tilt is phone motion only. The two on-screen tilt buttons and the Settings choice "Tilt control: Motion / Buttons" are removed; the Board accepted that a player who cannot tilt finds tiers 5 and 6 harder (m3-design 4.6). Changed: section 2 (the HUD line), section 4 ("Play area", "One finger"), section 6 ("Button fallback"), section 8 (build and logging), section 10 (menu, Game, Settings), acceptance items 7, 17, 18 and 43, and open question 17 (void). Wherever an older revision above or a section below still says "tilt button", "Buttons mode" or "Tilt control", **this revision wins**. The playtest log keeps its `tilt_control` column; it always reads `motion`. Recalibrate in Pause stays.

**Revision 7 (2026-12-06, SOU-157): wording brought in line with the M3 design.** Wording only; no rule, number or file value changes. The Board approved `docs/design/m3-design.md` on 2026-12-06 (SOU-153, all 19 decisions as recommended); where that file differs from this one, **it wins**, and the places below say so.
- **Section 4.1 (hand-over of the drop timer): closed.** The M3 design decided it: the timer is used in tiers 5 and 6 with the seconds of m3-design 3.4, through the per-level override of the existing keys, with no new key (M3, Board 2026-12-06).
- **Section 10, Settings:** the "Twist variant" selector is removed from release builds and stays in debug builds, where it sets the variant of the endless game only; the endless game is always variant None in a release build (m3-design 6.3; M3, Board 2026-12-06).

**Revision 6 (2026-12-05, SOU-141): the drop timer auto-drops at the centre (replaces the swap), and it is a challenge modifier, off in the normal game.** Board decision 2026-12-05 (option 1 of four shown), after the Board played the game: when the timer ran out the piece only changed into a larger one, which cost the player almost nothing, so thinking for a long time carried no pressure. This revision changes an M1 rule, so it overrides older wording anywhere in this document and in `docs/design/m2-design.md`. Sections 1, 4, 8, 10, 11, 12, 13 and 14 changed.
- **Scope decision (Board, same day, after the first draft).** **The normal (endless) game has no drop timer, and neither has any M2 game.** `drop_timer_enabled` becomes **false** in `data/balance.json` (line 50 is `true` today; the implementing Task changes it). With it false there is no ring, no warning, no tick and no auto-drop. The timer is a **challenge modifier**: a harder mode, and later the higher tiers of the M3 level mode (goal-based levels, `docs/vision.md` roadmap), turn it on. There is **no selectable Hard mode in M2** ("Later, with levels"), and the normal levels have no timer. There is **no relaxed mode**: open question 19 is closed. The code path stays behind the flag so M3 can switch it on per level. Section 4 therefore describes the rule **when a mode or level turns the timer on**, and a new section 4.1 hands the timer to the M3 level design. The older revisions below (3 and the Board decision (c)) say "M1 keeps the timer on for everyone": that is history, superseded by this scope decision.
- **The rule when the timer is on (section 4, "Drop timer").** When the 5.0 s timer ends, the game drops the waiting piece **at the centre of the pool** (x = 50 units, the place the piece already waits, through the same wall clamp as a tap). It is a normal drop in every way: cooldown, `drops`, `drop_exempt_time`, the loss rule, merges. The piece is never changed; the swap, its draw table and the "never smaller" rule are gone.
- **How a mode or level turns it on.** By a per-mode or per-level override of the existing keys `drop_timer_enabled` (and optionally `drop_timer_s`), section 4.1. No new key.
- **Decisions the Board should confirm (all for the timer when it is on):** (1) the **puffer auto-drops too** (no exemption: it would be a loophole); (2) **no new sound**: the auto-drop plays the normal `drop` cue and the 15 ms drop haptic (`drop_swap` is no longer used by the timer); (3) **specials and the opening pieces still have no timer**; (4) **two small fairness rules**: a touch-down within 0.3 s after an auto-drop is ignored (`auto_drop_tap_guard_s`), and a resume gives the piece at least 1.0 s (`auto_drop_resume_min_s`); (5) no tunable is removed, because the Shrink and the Buoy hop still use `drop_swap_particles` and `haptic_swap_ms` (section 12).
- **Numbers.** `drop_timer_s` = 5.0 and `drop_timer_warn_s` = 1.5 are kept (reasons in section 4). Two new keys (section 12) are added to `data/balance.json` by the implementing Task; the file is not changed here.
- **Playtest.** The log column `drop_timer_swaps` becomes `auto_drops`, and the tuning rule is the auto-drop rate, 2% to 8%; both apply only to sessions with the timer on. A normal session logs `auto_drops` = 0 (sections 4 and 8).
- **Open questions.** 20 no longer applies and 16 (randomness) is closed, both because nothing is random any more. **19 (accessibility) is closed** by the Board on 2026-12-05: the timer is off by default, so a relaxed setting is not needed.
- **Other documents that still describe the swap and are outside this Task's write set:** `docs/art/style-sheet.md` section 17 (the ring's expiry look and the "swap on expiry" wording) and `docs/audio/m1-audio-spec.md` (`drop_swap` as the "drop timer swap" cue). This file rules where they differ.

**Revision 5 (2026-12-05, SOU-135): wording brought in line with the M2 design.** Wording only. The Board approved `docs/design/m2-design.md` on 2026-12-05 (SOU-132, PR #27); where that file differs from this one, **it wins**, and the places below now say so and point to the section that rules. No M1 rule or number changes here, with one exception that is data, not wording: `wave_meter_max` is 40 (was 20), a Board decision of 2026-12-05 recorded in m2-design section 6.1.
- **Section 9, special pieces:** replaced by m2-design section 5 (the Buoy has no tap and is corrected in 5.1 and 5.2; the Pearl and the Jellyfish are in 5.3 and 5.4).
- **Section 9, wave meter:** replaced by m2-design section 6 (numbers unchanged except `wave_meter_max` = 40).
- **Section 9, rewarded-ad placement map:** unchanged and still a stub. Only the Revive text changes: its button is "its own row above Play again" (m2-design section 1), not "next to" it.
- **Acceptance item 3** (drop shares): measure over the non-special draws, or with `specials_enabled` false (m2-design header).
- **Acceptance item 17** (controls never drop): narrowed by m2-design 8.2 and AC-50: a touch that starts on a power-up tray slot or on the hint pill drops nothing.
- **Acceptance item 36** (menu contents): replaced by m2-design 8.1 and AC-48.
- **Acceptance item 42** (Home from Game Over): **unchanged.** Board decision 2026-12-05: Home stays directly below Play again on Game Over (the D5 fix of SOU-125). The Shop button goes below Home (m2-design 8.6, AC-56).
- **Open question 18** (tapping the Buoy): closed by m2-design 5.1: there is no tap on the Buoy any more.

**Revision 4.1 (2026-12-05, SOU-130): documents match two Board decisions.** Wording only; no rule, number or file value changes (QA report SOU-113, observations O1 and O2).
- **Store name (O1).** The Board chose **"Splash Merge: Ocean Animals"** on 2026-12-03 (`docs/design/naming.md`, option 2); the menu logo shows it (SOU-122). Section 10 (menu title / logo) now says so. "Tide Merge" remains only the internal project name: the repository, the project id and the titles of the internal documents; it is not shown to the player.
- **`drop_snap_visual_s` = 0 (O2).** Board decision 2026-12-04: the collider and the picture are at the tapped x at once, with no slide. `data/balance.json` already has 0; sections 4, 11 and 12 said 0.08 s and now say 0.

**Revision 4 (2026-12-04, SOU-121): main menu.** Board decision of 2026-12-04, after playing the tap-to-drop build: M1 gets a main menu now, and open question 1 ("Title screen in M1?") is closed. This revision changes M1 flow, so it overrides older wording anywhere in this document. Sections 1, 4, 8, 9, 10, 11, 12, 13 and 14 changed.
- **The game opens on the menu, not in a game.** The menu shows the title, the best score, a big **Play** button and a **Settings** button, and nothing else. No daily chest, collection, coins or ads in M1 (the M2 daily chest goes on this menu later; section 10 reserves its place and shows nothing for it).
- **Pause and Game Over each get a Home button** back to the menu. Home from Pause abandons the running game with **no confirm step**, and the abandoned game's score **counts toward the best score**. Home is logged as `quit`. The edge cases (Android Back on every screen, best score 0, nothing running on the menu, music, Settings from the menu) are all answered in section 10, "Main menu".
- **Fixed while here:** section 10 said Pause is at the top-right corner. The approved HUD (SOU-111, `docs/art/style-sheet.md` section 17.1) has it at the **top left**. Section 10 now says top left.
- **Data file.** No new key and no change to `data/balance.json`. The menu has no balance numbers; its few timings are UI constants (section 11).
- **Review fixes (director, same day).** Section 10 now states exactly when the menu takes input: the entry animation starts when the cross-fade ends, and menu buttons and Back are ignored until the whole entry has finished (items 45 and 47). Home on Pause is a secondary button no larger than Restart (item 39, question 21). Settings' offset below Play is centre to centre.
- **Open questions.** 1 closed. 21 (Home without a confirm) and 22 (Back on Game Over) added, both "watch in the playtest". Acceptance items 35 to 47 are new.

**Revision 3 (2026-12-04, SOU-117): tap to drop and the drop timer.** Changes from the Board's playtest on a real phone. This revision changes M1 rules, so it overrides older wording anywhere in this document.
- **Tap to drop replaces drag and release.** The current piece waits at the top centre. A tap anywhere in the play area drops it straight down at the tap's x, on touch-down. There is no aim step, no drag and no guide line. Open question 3 (drop cancel) is closed because there is nothing to cancel. Sections 1, 4, 6, 10, 11, 12, 13 and 14 changed; `docs/vision.md` pillar 1 changed to match.
- **The drop timer is new.** A waiting piece that is not dropped within `drop_timer_s` = 5 s is acted on by the game, and a ring around the piece shows the time. (Revision 3 changed the piece to a larger one, for every game; **revision 6 replaced that with an automatic drop at the pool centre and made the timer a challenge modifier that is off in the normal game**. Section 4 has the current rule and every edge case; sections 8, 10, 11, 12 and 13 follow it.)
- **Name.** The 0.6 s wait before the next piece appears stays "Cooldown" (`drop_cooldown_max`). The new rule is "drop timer" everywhere, never "cooldown".
- **Board decisions of 2026-12-04 (same revision).** (a) **Never smaller (open question 20):** a rule of the old size change; it no longer applies since revision 6. (b) **Two thumbs in Buttons mode (open question 17, closed):** a finger that began on a tilt button is not counted by the one-finger rule. Changed: sections 4, 6, 13, 14. (**Void since the Board decision of 2026-12-06: the tilt buttons are removed, see revision 8.**) (c) **Timer accessibility (open question 19):** stayed open in revision 3 ("Board: decide before M2"; M1 kept the timer on for everyone). **Closed by the Board on 2026-12-05 (revision 6):** the timer is off by default, so no relaxed mode is needed. No new key and no change to `data/balance.json` in revision 3.
- **Data file.** New keys: `drop_timer_enabled`, `drop_timer_s`, `drop_timer_warn_s`, `drop_snap_visual_s`, `drop_timer_shake_units`, `drop_timer_shake_hz`, `drop_timer_tick_s`, `drop_swap_particles`, `haptic_swap_ms`. `guide_line_enabled` is set to false (see section 12 for why it is not removed).

Revision 2 (2026-12-03, SOU-114): wording only for the creature bubble (section 11), the M2 special piece "Bubble" renamed "Buoy" (section 9), and open questions 12 to 15 added. No M1 rule, number or tunable changed.

Every number in this document is a starting value and is expected to change after the M1 playtest. All tunables should live in one data file that the designer can edit (see "Tunables file").

## 1. M1 scope

In M1:
- Core loop: tap to drop, merge, score, lose. The normal game has no time pressure on the waiting piece. A drop timer that drops a piece the player leaves waiting too long, automatically, at the centre of the pool, is built behind a flag (`drop_timer_enabled`, false by default) as a challenge modifier for later modes and M3 levels (section 4.1).
- Both twist prototypes behind a settings toggle: **Tilt the pool** and **Tide line**.
- Screens: Main menu (the first screen of the app), Game, Pause, Game Over, Settings. Pause and Game Over have a Home button back to the menu.
- Ad interface as a no-op stub (the rewarded-ad placement map below is for M2; in M1 no ad button is visible).
- Local playtest logging to a file.

Not in M1 (specified here, marked M2 or later): special pieces, wave meter, coins, power-ups, revive, Ocean Book, real ads, level mode, daily challenge, aquarium, leaderboard. Also not on the M1 main menu: the daily chest, a creature collection, coins, ads and a "Continue" button (an abandoned game cannot be resumed).

## 2. Playfield

Portrait. The pool is a rectangle with a floor and two walls, open at the top.

| Tunable | Start value | Note |
| --- | --- | --- |
| `pool_width` | 100 units | All sizes below are in these units (1 unit = 1% of pool width). The pool fills the screen width minus a 4-unit margin per side. |
| `pool_wall_height` | 150 units | From floor to the top of the walls. |
| `limit_line_height` | 115 units | Base height of the loss line above the floor. Replaced by the tide in the Tide variant. |
| `drop_height` | 160 units | Centre of the waiting piece above the floor. |
| `gravity_scale` | 1.0 | Godot default 2D gravity (980 px/s²) scaled by this. |
| `piece_friction` | 0.5 | Physics material. |
| `piece_bounce` | 0.1 | Physics material. Low bounce keeps the pile readable. |
| `piece_linear_damp` | 0.3 | Prevents endless jitter. |
| `piece_mass_exponent` | 2.0 | Mass = (radius / plankton radius) ^ exponent. Area-proportional. |

The HUD (score, best, next-piece preview, pause button) sits above the pool. Nothing overlaps the pool except the limit line. There are no tilt buttons: Tilt is phone motion only (Board 2026-12-06, section 6).

## 3. Size chain

Eleven creatures. Two equal creatures that touch merge into the next one. The new piece appears at the midpoint of the two with the same velocity average. Two blue whales never meet: creating a blue whale clears the pool.

| # | Creature | Radius (units) | Can drop | Score on creation | Note |
| --- | --- | --- | --- | --- | --- |
| 1 | Plankton | 4.5 | yes | 0 | Only enters by drop. |
| 2 | Shrimp | 5.8 | yes | 1 | |
| 3 | Crab | 7.4 | yes | 3 | |
| 4 | Clownfish | 9.3 | yes | 6 | |
| 5 | Puffer | 11.5 | yes | 10 | Largest droppable. |
| 6 | Turtle | 13.8 | no | 15 | |
| 7 | Octopus | 16.2 | no | 21 | |
| 8 | Dolphin | 18.8 | no | 28 | |
| 9 | Shark | 21.5 | no | 36 | |
| 10 | Whale | 24.3 | no | 45 | Two whales side by side are 97.2 wide and fit the pool. |
| 11 | Blue whale | 27.5 | no | 55 | Clears the pool, see below. |

Radius ratios step from 1.29 (plankton to shrimp) down to 1.13 (whale to blue whale), so the pile grows with each merge and the top of the chain is heavy and large. Scores are the triangular numbers, so a long chain is worth far more than many small merges.

**Blue whale clear.** When a blue whale is created it plays a 1.2 s celebration (tunable `whale_clear_duration`), then every piece in the pool including the blue whale is removed. Score: `whale_clear_bonus` = 500, plus `whale_clear_per_piece` = 10 per piece removed. Pieces are removed in order from smallest to largest over the celebration, each with its merge pop effect. Input is locked during the celebration. The limit line and loss timer are paused during it.

**Merge rules.**
- A merge happens on the first physics contact between two pieces of the same size, both of which are in the pool (not the held piece).
- If one piece is already part of a merge this frame, the second contact is ignored (no triple merges from one contact).
- A chain: the new piece may immediately contact another equal piece and merge again. Each merge scores separately.
- `merge_min_overlap` = 0 units. Any contact counts. Raise if false merges from grazing contact appear.

## 4. Drop rules

Words used here. The **waiting piece** is the current piece, the one the player can drop (the code calls it the held piece). The **cooldown** is the short wait before the next waiting piece appears. The **drop timer** is the countdown on the waiting piece. The two are different rules and never share a name.

### Tap to drop

- **Waiting piece.** The current piece waits at the top centre of the pool, at `drop_height`, with its physics frozen. It does not follow the finger and does not move until it is dropped, by a tap or, only when a mode or level turns the drop timer on, by the drop timer (see "Drop timer"). It does not remember the x of the previous drop: every new waiting piece appears at the top centre.
- **Tap.** A touch-down (the frame a finger first touches the screen) in the play area drops the waiting piece. The drop happens on touch-down, not on release. Lifting the finger, or moving it after touch-down, does nothing.
- **Where it falls.** The piece is placed at the tap's x and falls straight down with zero initial velocity. The x is clamped so the piece stays `drop_wall_margin` = 1 unit inside the walls, using the piece's own radius (a puffer tapped at the wall sits 11.5 + 1 units from it). The tap's y is ignored. The collider and the picture are both at the tap's x from the frame of the touch; `drop_snap_visual_s` = 0 (Board decision 2026-12-04, section 11), so there is no slide.
- **Play area.** The whole screen except two things. (a) Every control: Pause, every button of an overlay (Pause, Settings, Game Over). (The two tilt buttons of earlier revisions are removed, Board 2026-12-06.) A touch that starts on a control belongs to that control and never drops a piece. (b) The HUD band above the pool (`hud_band_height`), so a tap that narrowly misses Pause or Next cannot drop a piece by accident. A tap beside the pool (in the screen margin) or below the floor does count, with its x clamped as above, because the thumb of the holding hand rests there.
- **No aiming.** There is no drag, no hold, no cancel and no guide line (`guide_line_enabled` = false). A tap cannot be taken back, because a tap is the drop. Open question 3 is closed by this.
- **Taps are accepted only in play.** A touch-down on the main menu, during the 0.2 s menu-to-game transition (section 10), while the game is paused, in Settings, in the blue whale celebration, in the Game Over sink or on the Game Over screen is ignored. (The tap on Play is a control touch and never drops a piece either.) A finger that touched down in one of those states and is still down when play resumes does not drop a piece later, because the drop is decided on touch-down.
- **One finger.** Only a touch that starts while no other finger is down can drop a piece. A second finger that touches while the first is still down is ignored: it does not drop, it does not move anything and it does not cancel anything. When the first finger lifts, the second one still does nothing; the player lifts it and taps again. (Board 2026-12-06: there are no tilt buttons, so there is no "tilt finger" and no two-thumbs case; every finger counts. The rule of earlier revisions, that a finger that began on a tilt button was not counted, and open question 17, are void.)
- **Cooldown.** The next waiting piece appears when the dropped piece has made its first contact with anything, or after `drop_cooldown_max` = 0.6 s, whichever is first. Because a piece falls from `drop_height` for well over 0.6 s in a normal pool, the cooldown almost always lasts the full 0.6 s; it is the only limit on how fast the player can drop.
- **A tap during the cooldown is kept, not ignored (`drop_buffer_release` = true).** There is no waiting piece yet, so the game keeps the tap: the next piece appears at the tapped x (clamped) and drops in that same frame. This keeps today's behaviour of not losing input, now for taps. Details: (a) only one tap is kept; a later tap in the same cooldown replaces the earlier one (the latest x wins), so two taps in one cooldown drop one piece; (b) a kept tap is dropped by the frame the cooldown ends and the drop timer never visibly starts for that piece; (c) the kept tap is thrown away if the game pauses, a celebration starts or the game ends before the piece appears; (d) the player sees the piece in Next during the cooldown, so the choice is informed; (e) after an auto-drop by the drop timer, a touch-down in the first `auto_drop_tap_guard_s` = 0.3 s is not kept (see "Drop timer"). The setting keeps its old key name `drop_buffer_release`; it now means "keep a tap that arrives during the cooldown" (section 12).
- **Next-piece preview.** The HUD shows one piece ahead ("Next"). The queue is two deep: the waiting piece and one preview. The preview is the piece that will wait next. When the drop timer (if on) drops the waiting piece, the queue advances as after any drop (Next becomes the waiting piece when the cooldown ends).
- **Which sizes drop.** Sizes 1 to 5 only, drawn independently with the weights below. No bad-luck protection in M1 (open question 4).

| Size | Weight |
| --- | --- |
| 1 Plankton | 30 |
| 2 Shrimp | 28 |
| 3 Crab | 20 |
| 4 Clownfish | 14 |
| 5 Puffer | 8 |

- **First drop.** The first three pieces of a game are always sizes 1, 1, 2 (tunable `opening_sequence`), so the first merge is on screen within seconds. The drop timer, when on, does not run for them (see below).

### Drop timer

**Scope (Board decision 2026-12-05).** The drop timer is a **challenge modifier, not a rule of every game.** In the normal (endless) game and in every M2 game it is **off**: no ring, no warning, no tick and no auto-drop, however long the piece waits. Everything below is the rule **when a mode or level turns the timer on** (section 4.1). It is written in full so that the implementation exists, tested, behind the flag, and M3 can switch it on per level.

When the timer is on, a waiting piece that is not dropped within `drop_timer_s` is **dropped by the game, automatically, at the centre of the pool** (revision 6, Board decision 2026-12-05). The game never changes the piece. This is a real cost, because the piece lands where the player did not choose; it is a fair cost, because the player can always predict where: the place is fixed and the same for every piece, and a ring shows the time and warns before it happens (section 10). Thinking for a long time now has a price, which the old rule (a change of the piece to a larger size) did not give.

- **Length and the flag.** `drop_timer_s` = 5.0 s per waiting piece when the timer is on. **`drop_timer_enabled` = false in the shipped data (`data/balance.json`)**: the normal game and every M2 game run with the timer off. The implementing Task changes line 50 of `data/balance.json` from `true` to `false`; the code path (ring, warning, auto-drop) stays in the build behind the flag. With the flag false nothing of the timer exists on screen or in the log (`auto_drops` = 0). A mode or level turns the timer on as in section 4.1; QA turns it on by setting the flag to true in the data file.
- **When it starts.** The timer starts at full the moment a waiting piece appears, which is the moment the cooldown ends. It does not run during the cooldown, because there is no waiting piece then. A kept tap (above) drops the new piece in the frame it appears, so for that piece the timer never visibly runs.
- **Opening pieces.** The timer does not run for the pieces of the opening sequence: the first `opening_sequence` length = 3 pieces of a game. No ring is shown for them and they are never auto-dropped: each waits until the player taps, even for a minute, so the first three pieces are always plankton, plankton, shrimp and the first merge is never taken out of the player's hands. The ring first appears on the fourth waiting piece. The Next piece is not a waiting piece, so it has no timer.
- **Specials (M2) have no timer.** A waiting special (Buoy, Pearl, Jellyfish; m2-design section 5) shows no ring, gives no warning and is never auto-dropped, however long it waits. Reason: an auto-drop would throw away the player's tool (a Pearl or a Jellyfish dropped at the centre is almost never where the player wanted it), and specials are rare (9% of draws, m2-design 5), so the free thinking time is accepted. A piece that a Buoy returns to the queue is a normal piece and has the timer when it waits.
- **When it counts.** It counts down in play time, only while the game is in play with a waiting piece. It is **frozen, not reset**, in Pause, in Settings opened from Pause, when the app goes to the background, during the blue whale celebration, during the Game Over sink and on the Game Over screen, so **no auto-drop can happen in any of those states**. Home (Pause or Game Over) and the main menu have no timer at all: the game is over or abandoned, and the next Play starts a new game with a full reset. Restart or Play again resets everything.
- **Resuming gives at least `auto_drop_resume_min_s` = 1.0 s.** When play resumes (Resume from Pause, return from the background, the end of the blue whale celebration), the remaining time is the time left when play stopped, but never less than `auto_drop_resume_min_s`; if more than that was left, it is unchanged. The ring jumps to the new fill. The `timer_tick` sounds of the warning play once per waiting piece, so a lifted time never repeats a tick that already sounded. Reason: the cost must come from waiting, not from pressing Pause: a player who pauses with 0.1 s left must not come back to a piece that falls before the thumb can move. It is not an exploit: the pool is visible under the Pause overlay, so thinking time in Pause was always free, and the floor adds at most 1.0 s.
- **Warning.** In the last `drop_timer_warn_s` = 1.5 s the ring turns to the warning colour, the waiting piece shakes lightly and a tick sounds (section 11). Dropping the piece ends the warning at once. It is the same for all five droppable sizes, the puffer included.
- **Tap and expiry in the same frame.** The tap wins: the piece drops at the tap's x and no auto-drop happens. A waiting piece is dropped once, never twice. Per frame the order is: taps and power-up use first, then the loss check, then the drop timer. So if the loss timer also reaches `loss_grace_seconds` in that frame, the game ends and no auto-drop happens (the game's `drops` do not include it).
- **What happens at zero: the auto-drop.**
  1. **Where it lands.** At x = the pool's centre (`pool_width` / 2 = 50 units from the left wall). The waiting piece already sits there, so its picture does not move: it stops shaking and falls straight down with zero initial velocity. The x goes through the same clamp as a tap (the piece stays `drop_wall_margin` = 1 unit inside the walls, using its own radius). At M1 numbers the clamp never moves it, because the centre is inside the range of every droppable size (the puffer's range is 12.5 to 87.5 units); the rule is stated so that a changed pool width keeps working. The y is `drop_height`, as for a tap.
  2. **It is a normal drop in every way.** It starts the cooldown (`drop_cooldown_max`, or the first contact), and the next waiting piece is the piece that was in Next, as after any drop; Next is refilled from the queue. It adds 1 to `drops` (and to the log's drops column) and to the new `auto_drops` count (section 8). It updates the largest-creature statistic like a tap drop. It awards no score by itself (a drop never does; a piece scores when it merges). It starts `drop_exempt_time` = 1.0 s for that piece in the loss rule, so a piece that falls onto a high pile is not counted for 1.0 s, and after that it counts like any piece: an auto-drop onto a pile that is already high can end the game, which is the cost of waiting. It unlocks the Ocean Book entry of its size like a tap drop (m2-design 4.3), and it takes part in merges, combos and the wave meter like any piece.
  3. **Feedback.** Section 11, "Drop timer auto-drop".
- **The puffer auto-drops too.** The puffer is a normal waiting piece for the timer: ring, warning, ticks and auto-drop, as for every other size. Reason: the old exemption existed only because a swap could never make a puffer larger (the "never smaller" rule). An auto-drop has no such limit, and an exemption would now be a loophole, because the largest and hardest piece would be the one the player could think about for ever. It also keeps one simple rule for the player: every piece that has a ring is dropped when the ring ends. The puffer lands at the centre like any piece; that is the same cost.
- **A tap just after an auto-drop is ignored.** A touch-down in the `auto_drop_tap_guard_s` = 0.3 s after an auto-drop drops nothing and is **not kept** (it is not buffered as a cooldown tap). A touch-down from 0.3 s on, during the rest of the cooldown, is kept as usual. The guard follows an auto-drop only, never a tap drop. Reason: the warning invites a last-moment tap. A player who taps 50 ms late would otherwise drop the next piece, which they have not planned yet, at that tap's x. 0.3 s is shorter than the time a player needs to see that the piece fell and react, so a touch-down in that window answers the old piece, not the new one.
- **Other states and rules.**
  - **Wave sweep (m2-design 6.2).** It does not lock input and does not touch the timer; an auto-drop during a sweep is a normal drop and is treated by the sweep like any piece dropped during it.
  - **Armed power-up (m2-design 3.3).** The timer keeps running while a slot is armed. The auto-drop happens as usual; the slot stays armed and its 8 s timeout is unchanged.
  - **Idle player.** After the opening pieces, a player who never touches the screen has a piece dropped at the centre every 5.0 s plus the cooldown. The pile grows at one spot and the normal loss rule ends the game, in every variant, so idling is never safe.
  - **Tilt and Tide.** The waiting piece ignores tilt and the tide; the auto-drop is the same in every variant.
- **Why these numbers.** `drop_timer_s` = 5.0 and `drop_timer_warn_s` = 1.5 are kept. Reason: the Board asked for the rule to change, not for a shorter time, and the earlier reasons still hold. A casual player decides in about 1 to 3 s, so 5 s does not punish a normal turn but does punish stopping to think over a full pool. The 1.5 s warning is 30% of the timer: long enough to see it, react and tap with a thumb (about 0.3 to 0.5 s), short enough that the calm part of the timer is untouched. The cost of running out is higher than before (a drop in a place the player did not choose, not a change of size), so the playtest, not a guess, decides whether 5.0 s is still right. Both numbers are tuned by the auto-drop rate, which is `auto_drops` divided by `drops` (auto-drops are drops, so they are in both): **aim for 2% to 8% for the median tester**, about 1 to 6 in a game of 70 drops (2 to 5 minutes). Above 8%, raise `drop_timer_s` (try 6 to 8); below 2%, lower it (try 4). A second check, read by the facilitator: if more than 1 loss in 5 comes within 10 s after an auto-drop, the rule feels unfair even when the rate is in range, so raise `drop_timer_s` by 1 s. Read the facilitator's note before changing `drop_timer_s`: if testers let the timer run out on purpose (for example to have the piece placed at the centre without a tap), do not raise `drop_timer_s` for it; that use costs nothing and is not a problem.

### 4.1 Drop timer as a challenge modifier (hand-over to the M3 level design)

**Closed by the M3 design (M3, Board 2026-12-06).** The hand-over below is answered in `docs/design/m3-design.md`: the timer is used in **tiers 5 and 6**, with the seconds of m3-design 3.4 (8.0 s down to 5.0 s, floor 5.0), through the per-level override of the existing keys `drop_timer_enabled` and `drop_timer_s`. No new key. The rule "a level that has the timer must show it before the level starts" is met by the level start card (m3-design 7.3). The text below is kept as the rule the levels use.

The timer is a modifier that makes a mode or a level harder. It is **not used in M2**, and it is not part of the normal game.

- **How a mode or level turns it on.** Each mode or level may carry an **override of the existing keys** `drop_timer_enabled` (true turns the timer on) and, optionally, `drop_timer_s` (a shorter or longer time for that level). When a mode or level has no override, the value in `data/balance.json` applies, which is `drop_timer_enabled` = false. **No new key is added.** Reason: the rule, its tests and its two fairness keys (`auto_drop_tap_guard_s`, `auto_drop_resume_min_s`) already hang on these keys; one more key would only say the same thing twice. `drop_timer_warn_s` and the two fairness keys stay global, so a player meets the same warning and the same guard in every level. A level's `drop_timer_s` must be greater than `drop_timer_warn_s` and than `auto_drop_resume_min_s` (the same limits as in section 12); a data check rejects a level that breaks this.
- **Who uses it.** Only the **higher tiers of the M3 level mode** (goal-based levels, `docs/vision.md` roadmap): tiers 5 and 6 (M3, Board 2026-12-06; seconds per level in m3-design 3.4). The normal levels have no timer.
- **No selectable Hard mode in M2** (Board, 2026-12-05: "Later, with levels"). No setting in M2 turns the timer on; only QA does, through the data file.
- **No relaxed mode.** A player who does not want time pressure plays the normal game or a level with no timer; no setting is needed (open question 19, closed).
- **What M3 must tell the player.** A level that has the timer must show it before the level starts (in its goal card or start screen), because the ring appears from the fourth piece on and the first auto-drop must not be a surprise. The M3 level start card does this (m3-design 7.3; M3, Board 2026-12-06).
- **What does not change.** The whole rule of section 4 (the auto-drop at the centre, the warning, the freezes, the frame order, the puffer, the opening pieces and specials with no timer, the two fairness keys, the feedback of section 11) is the same in every level that turns the timer on. A level changes only `drop_timer_s`.

## 5. Loss rule

The game ends when the pile stays above the limit line.

- A piece is **over the line** when its centre is above the current limit line height.
- A piece is **settled** when its speed is below `settle_speed` = 10 units/s.
- A piece that was dropped less than `drop_exempt_time` = 1.0 s ago is never counted, so a falling piece passing the line does not end the game.
- When any settled piece is over the line, a loss timer runs. It resets to zero whenever no settled piece is over the line. When it reaches `loss_grace_seconds` = 2.0 s, the game is over.
- **Warning.** From 0.5 s on the timer, the limit line flashes red and a low pulse sound plays; the warning stops when the timer resets.
- At game over: input is locked, every piece does a 0.4 s sink tween (scale to 0 with a bubble particle), then the Game Over screen opens. No ad is shown. In M2 the Game Over screen will offer revive as a button (see section 9).

## 6. Twist A: Tilt the pool

Tilting the phone slides the pieces sideways so the player can push equal pieces together.

- The tilt applies a horizontal gravity component to every piece in the pool. It does not move the walls or the held piece.
- Input source is the accelerometer. Angle is measured around the phone's vertical axis in portrait (roll).

| Tunable | Start value | Note |
| --- | --- | --- |
| `tilt_deadzone_deg` | 4 | Below this angle, no effect. Prevents drift from a hand at rest. |
| `tilt_full_deg` | 20 | At this angle the lateral force is at maximum. Linear between deadzone and full. |
| `tilt_max_lateral_g` | 0.35 | Maximum horizontal gravity as a fraction of normal gravity. |
| `tilt_smoothing_s` | 0.15 | Exponential smoothing of the input so a jerk is not a shove. |
| `tilt_calibrate_on_start` | true | The angle at game start (and at Resume) is treated as zero. A "Recalibrate" button exists in Pause. |
| `tilt_stamina_enabled` | false | If true, tilting drains a meter of `tilt_stamina_s` = 3.0 s that refills at 1 s per s when level. Off for the first playtest (open question 5). |

**No button fallback (Board 2026-12-06).** Tilt is phone motion only. The Settings choice "Tilt control: Motion / Buttons" and the two on-screen tilt buttons are removed, and no key or button path applies a lateral force. A player who cannot tilt, or a phone with no accelerometer, plays a Tilt level without the push of Tilt; the Board accepted that tiers 5 and 6 are then harder for them (m3-design 4.6). Recalibrate in Pause stays (only in a Tilt level, m3-design 7.8).

**Visual.** The water background shifts its surface line with the tilt (a cosmetic 2 D rotation of the surface sprite, up to 6°), and the pieces' eyes look in the slide direction. The pool itself does not rotate.

## 7. Twist B: Tide line

The limit line rises and falls on a slow timer. High tide gives a safe window to build tall; low tide forces the player to merge down.

| Tunable | Start value | Note |
| --- | --- | --- |
| `tide_enabled` | per variant | |
| `tide_period_s` | 45 | One full rise and fall. |
| `tide_high` | 130 units | Line height at high tide. |
| `tide_low` | 100 units | Line height at low tide. The mean is the base `limit_line_height` of 115. |
| `tide_curve` | sine | Smooth. Alternatives: triangle (linear). |
| `tide_start_phase` | high | A game starts at high tide so the first 20 s are safe. |
| `tide_indicator` | ring | A small ring next to the line fills with the tide phase, and an arrow shows the direction (rising or falling). The line itself moves visibly every frame. |

- The loss rule uses the current line height. A pile that was safe at high tide becomes a 2 s countdown when the line drops below it.
- The line's movement is paused in Pause, during the blue whale celebration and during the Game Over sink.
- Audio: a soft wave sound at the turn of each tide (top and bottom).

## 8. The M1 playtest: comparing the twists

**Build.** Settings (M1 developer section) has "Twist variant: None / Tilt / Tide / Both". The default for the playtest is set per session by the facilitator. (Board 2026-12-06: Settings no longer has a tilt control mode; Tilt is phone motion only.) No other difference between variants.

**Logging.** Each game appends one line to `user://playtest_log.csv`: date-time, variant, tilt control mode (the column stays; since Board 2026-12-06 it always reads `motion`), game duration in seconds, score, largest creature reached, merges, drops, seconds spent tilting beyond the deadzone, number of auto-drops (column `auto_drops`, written after drops; revision 6 replaced the column `drop_timer_swaps` of revision 3 at the same place; **it is 0 in every game with the timer off, which is every normal game and every M2 game**, and the tuning rule of the table below applies only to sessions with the timer on), number of blue whale clears, how the game ended (loss, quit). `quit` means a game abandoned before it was lost: Restart, **Home from Pause** (revision 4), or the app closing mid-game. Home from Game Over logs nothing (that game is already logged as `loss`), and the menu, and Settings opened from the menu, log nothing. An auto-drop is a drop: it is counted in the drops column **and** in `auto_drops`. A file written before revision 6 has `drop_timer_swaps` in that column, with another meaning; do not pool its rows with newer ones (start a new file for the playtest). A log file written before revision 3 has one column fewer. The file is exported by the tester with the share sheet (M1 settings has "Export log"). No analytics SDK in M1.

**Protocol.**
- 6 to 10 testers who play casual mobile games. Each tester plays all four variants.
- Order is counterbalanced (Latin square over the four variants) so order effects do not favour one twist.
- Each variant: at least 3 games or 10 minutes, whichever is longer.
- After each variant, the tester answers on a 1 to 5 scale: "I understood what the twist did", "I felt in control", "I enjoyed it", "I would play this again". Plus one free-text line.
- The facilitator notes whether the tester tilted on purpose (Tilt), and whether they waited for high tide on purpose (Tide), whether they let the drop timer run out on purpose, for example to have the piece placed at the centre without a tap (drop timer), and, after each loss, whether it came within 10 s after an auto-drop (drop timer).

**Decision inputs (reported to the Board).**

| Measure | What it tells us |
| --- | --- |
| Median game duration per variant | Must land in 2 to 5 minutes. Tilt may lengthen games by rescuing piles; Tide may shorten them. |
| Largest creature reached (median) | Whether the twist helps the chain progress. |
| "Would play again" and "Enjoyed" means | The main preference signal. |
| "In control" mean | Tilt fails if below 3.0 even with buttons. |
| Seconds tilting per minute | If near zero, players ignore tilt and it should be cut. |
| Drop timer auto-drop rate (`auto_drops` / `drops`) | **Only for sessions with the timer on** (`drop_timer_enabled` true, which is a QA session or, later, an M3 timer level). A normal session has the timer off and logs `auto_drops` = 0; leave it out of the report. Tunes `drop_timer_s`. Aim for 2% to 8% for the median tester (section 4); above 8% raise `drop_timer_s`, below 2% lower it. The timer is the same in every variant, so this is read across all variants, not compared between them. Also read the facilitator's count of losses that came within 10 s after an auto-drop: more than 1 in 5 means the rule is too harsh. If testers let the timer run out on purpose, note it, but do not raise `drop_timer_s` for it. |
| Free text themes | Confusion, motion discomfort, boredom. |

**Recommendation rule.** The designer recommends the single twist with the higher "Would play again" mean, unless its median game duration is outside 2 to 5 minutes or its "In control" mean is below 3.0. "Both" is recommended only if it beats each single twist on "Would play again" by at least 0.5. "None" is reported as the baseline. The Board decides.

## 9. Extras (M2 unless marked)

### Special pieces (M2)

> **Revision 5: replaced by `docs/design/m2-design.md` section 5, which rules wherever it differs from this text.** The Buoy is corrected there (5.1 and 5.2: no tap, and the lifted piece goes back to the queue); the Pearl is 5.3, the Jellyfish 5.4. The text below is kept as the M1 record.

A special piece replaces a normal drop with the chance below, rolled when the piece enters the queue. Specials show in the next-piece preview like any piece. At most one special in the queue at a time.

| Piece | Chance per drop | Radius | Behaviour |
| --- | --- | --- | --- |
| Buoy (M2; was "Bubble" until revision 2) | 4% (`buoy_chance`) | 6 | Dropped like any piece. On first contact with a piece of size 1 to 5, it clips onto that piece: the piece becomes buoyant (`buoy_gravity_scale` = -0.3) and rises to the surface, pushing through the pile, then bobs at the drop height. The player taps the buoy to release it and the piece falls from there, or it lets go on its own after `buoy_lifetime_s` = 8. On contact with a piece of size 6 or larger, or with the floor, the buoy lets go with no effect (it drops off and fades). Use: pull a small piece out of a bad spot and re-place it. Only the names and the wording changed from "Bubble"; the chance, radius, gravity scale and lifetime are the same numbers. |
| Pearl | 2% (`pearl_chance`) | 5 | Merges with the first piece it touches, of any size, producing the next size of that piece, with the normal score. Touching the floor or a wall first does nothing; the pearl then waits until a piece touches it. A pearl never merges with another pearl (they just touch). |
| Jellyfish | 3% (`jellyfish_chance`) | 8 | Sticks where it lands: on first contact it becomes a static body for `jellyfish_lifetime_s` = 12, then dissolves with a particle and no score. It does not merge. Use: a temporary shelf that can save a pile or block a gap. Jellyfish count for the loss rule like any piece. |

**Look of the Buoy (so it cannot be mistaken for a creature's bubble).** Every creature is drawn inside a translucent white bubble with a thin white rim and no dark outline (section 11; `docs/art/style-sheet.md` section 2a). The Buoy is the opposite: a solid, opaque, hard-looking object with the creature family's dark outline, in two flat colours (red and white horizontal bands, like a harbour buoy) with a small ring on top for the clip. It has no bubble: its drawn disc fills its own collider, so it is the only piece in the pool without a translucent shell. It is never see-through, never has a gloss arc, and it does not wobble like a bubble; it bobs rigidly. When it is clipped onto a piece, that piece keeps its own bubble and the Buoy sits against the outside of it. Exact palette and art are for `game-artist` and the style sheet; the two rules the art must keep are "opaque with a dark outline" and "no bubble". The tunables use the prefix `buoy_` everywhere, so a search for "bubble" finds only the creature bubble.

### Wave meter (M2)

> **Revision 5: replaced by `docs/design/m2-design.md` section 6, which rules wherever it differs from this text.** The numbers are the same except `wave_meter_max`, now 40 (Board decision 2026-12-05, m2-design 6.1). The Wave button is the Wave slot of the power-up tray, with the meter as a ring around it (m2-design 6.4 and 8.2). The sweep clarifications are in 6.2 and 6.3.

A combo meter that, when full, clears the smallest pieces.

- A **combo** is a run of merges where each merge happens within `combo_window_s` = 1.5 s of the previous one. The combo level starts at 1 and rises by 1 per merge in the run.
- Each merge adds its combo level to the meter (`wave_meter_max` = 40 points since revision 5; it was 20). A merge outside the window adds 1 and resets the combo to 1.
- When the meter is full, a Wave button lights up next to it. The meter stays full until the player taps the button; it does not trigger on its own.
- Tapping it sweeps a wave across the pool from left to right over 0.8 s, removing every plankton and shrimp (`wave_clears_sizes` = [1, 2]) for `wave_score_per_piece` = 2 each, then resets the meter.
- The meter does not fill during the blue whale celebration.

### Rewarded-ad placement map (M4, Board 2026-12-07: replaces the M2 map; the full rules are in m4-design section 6)

Rules that apply to every placement (kept; tightened in m4-design 6.1, M4, Board 2026-12-07):
- An ad plays only after the player taps a button labelled with the ad icon, the word "Watch" and the reward. Nothing plays on its own, at game over or anywhere else.
- Declining (not tapping, or closing the dialog) costs nothing and does not block play.
- If no ad is available, the button is hidden. The game never shows a button that leads to nothing.
- Caps are per game (per attempt in a level) and per calendar day on the device, and are used when the reward is granted. When a cap is reached the button is hidden.
- A global cap: `ads_per_day_max` = 10 rewarded ads per day across all placements. (The per-placement day caps below add up to 11, so on a very busy day the global cap decides: m4-design 6.1.)
- The ad interface (`AdService`) was **not** built in M1 or M2; the M1 stub's "is ad available" answer is always false, so no button appeared. It is built in M4 (m4-design 6.8; M4, Board 2026-12-07).

| Reward | Where the button appears | When it is offered | Cap per game | Cap per day | Reward detail |
| --- | --- | --- | --- | --- | --- |
| Revive (kept; M4, Board 2026-12-07) | Endless Game Over: its own row above "Play again" (revision 5; m2-design section 1). Level fail overlay, cause "Pile too high": its own row above "Try again" (m4-design 6.5) | At the end screen, as a button after a 0.8 s arm delay, no countdown and no auto-play | 1 (per attempt in a level) | 5, shared by endless and levels | Removes every piece over the line plus the `revive_extra_pieces` = 5 smallest remaining pieces, then resumes the same game with the loss timer reset (m4-design 6.4). |
| +5 drops (new; M4, Board 2026-12-07) | Level fail overlay, cause "Out of drops": its own row above "Try again" | At the end screen, after the arm delay | 1 per attempt | 5 | Raises `drops_max` by `extra_drops_amount` = 5 for that attempt and resumes the level (m4-design 6.6). |
| Daily chest (kept, changed; M4, Board 2026-12-07) | A strip at the top of the **Shop**, not the main menu (m4-design 6.7); a gold dot on the menu's Shop button while the strip is drawn | Once per day, strip drawn while unclaimed, an ad is loaded and the global cap is not reached | n/a | 1 | A fixed `chest_coins` = 40 coins. No power-up, no randomness, and **no free version**: the 100 coins, the random power-up and the `daily_chest_free_coins` = 30 version of the M1 plan are not built (decisions D7 and D19). |
| Extra moves / Skip tokens | | | | | **Cut** (M4, Board 2026-12-07, decision D8). The in-level "extra moves" are the +5 drops. Open question 7 is closed. |
| Free power-up | | | | | **Cut** (M4, Board 2026-12-07, decision D8). |
| Double coins | | | | | **Cut** (M4, Board 2026-12-07, decision D8). The alternative the Board did not pick is m4-design 7.4. |

## 10. Screens (M1)

### Screen flow (revision 4)

```
launch -> Main menu --Play--> Game --Pause button / Back--> Pause --Resume--> Game
              |  ^                                            |  ^
              |  |                                            |  +-- Back from Settings
          Settings                                       Settings (from Pause)
          (back to menu)
Pause --Home--> Main menu          Game --loss--> Game Over --Play again--> Game
                                                       +--Home--> Main menu
```

- **Launch.** The app opens on the **Main menu**. No game exists yet: no pieces, no HUD, no timers. A game is created only when the player taps **Play** (or **Play again**, or **Restart**). There is no title screen before the menu and no splash screen of our own beyond the engine's.
- **One menu, three ways in:** the launch, **Home** from Pause, **Home** from Game Over. All three show the same menu. Home never shows a Game Over screen and never shows a "New best" badge.
- **No saved game.** M1 does not save a game in progress. There is no Continue button. A game abandoned with Home, or killed by Android in the background, is gone; the next launch is the menu with the saved best score.
- **Where Settings returns.** Settings opened from the menu returns to the menu. Settings opened from Pause returns to Pause (unchanged). The screen that opened Settings is the screen Back goes to.

### Main menu

*(Layout, Play's place and the button order below: replaced by `home-revamp/home-design.md` 2.1 to 2.3, 6.3 and 8, Board 2026-12-17.)*

**What it shows, top to bottom** (all centred; `ui-designer` fixes exact sizes and art, within the limits below):
1. **Title / logo.** The game's title as one image or text asset, in the upper third of the screen. It shows the store name the Board chose on 2026-12-03, **"Splash Merge: Ocean Animals"** (`docs/design/naming.md`, option 2; the logo is in SOU-122); it stays one swappable asset, so a later rename changes one file. "Tide Merge" is not shown on screen. No version number, no subtitle.
2. **Best score.** The saved best score, with the same star icon and caption as the Best pill on the HUD, larger. See "Best score" below for the value and for 0.
3. **Reserved slot, empty in M1.** A band between the best score and Play is reserved for the M2 daily chest. In M1 nothing is drawn in it and no disabled, locked or "coming soon" element is shown. The M1 layout must still look balanced without it (the title, best score and Play are spaced to fill the screen), and adding the chest in M2 must not move Play or Settings.
4. **Play.** The primary button. The biggest control in the game: at least two thirds of the screen width and at least 200 px tall at the 1080 px base width. Its centre is in the **lower half** of the screen, at about 70% of the screen height from the top, which is the natural reach of the thumb of the holding hand; the whole button is at least `8%` of the screen height above the bottom edge, plus the safe-area inset, so it is clear of the gesture bar. The label is the word "Play" with a play-arrow icon.
5. **Settings.** A secondary button directly below Play, with its centre about 12% of the screen height below Play's centre (centre to centre, not the gap between the buttons; the buttons must not overlap), smaller than Play and visibly less prominent (at least 136 px tall at the 1080 base width, the repo's touch minimum), with a gear icon and the label "Settings". It is below Play, not in a corner, so it is also in thumb reach and a thumb going for Play does not land on it by mistake.

**Button order** (top to bottom, for focus order, screen readers and tests): Play, then Settings. Play is the default focus.

**When the menu accepts input (exact rule).**
- **Entry.** The menu's entry animation (section 11: title, best score, Play and Settings each 0.25 s, 0.06 s apart, 0.43 s in total) **starts when the cross-fade ends**, never at the same time. On Home (from Pause or Game Over) the 0.2 s cross-fade runs first (the background is visible, the four elements are still invisible), then the entry runs. On launch there is no cross-fade: the entry starts on the first frame the menu is drawn.
- **Input lock.** From the start of the cross-fade until the **whole entry has finished** (the last element, Settings, is fully in place), taps on the menu's buttons and Back presses are **ignored, not queued**. So Home takes 0.2 s + 0.43 s = about 0.63 s before the menu responds, and a launch takes 0.43 s. If the entry is shortened (Reduce Motion or a slow device, section 11), the lock ends when that shortened entry ends. A press during the lock is lost; the player presses again.
- **What this prevents.** A tap on a Play that is still invisible, and two quick Back presses on Game Over going Home and then straight out of the app: the second press falls inside the lock and does nothing.
- **Settings.** When Settings opened from the menu returns to the menu, the entry does **not** play again and there is no lock: the menu was never hidden, only covered, so Play, Settings and Back work at once.

**What is behind it.** *(The backdrop is replaced by Home's own, `home-revamp/home-design.md` 2.5; the rest stays.)* The same ocean background as the game screen (sky and water, `scenes/ui/background`), full screen. **No pool, no pieces, no limit line or tide line, no HUD and no waiting piece.** Purely cosmetic motion is allowed (a gently moving water surface, rising bubbles) as long as it has no physics bodies, takes no input and costs nothing at 60 fps; it must not show anything that looks like a playable creature in a pool. A tap on the background, or anywhere that is not a button, does nothing (it never drops a piece, because there is no game).

**Best score.**
- It is the same saved value as the Best pill on the HUD and the "best" on Game Over (`user://best_score.cfg`).
- **It is shown when it is 0.** On the first launch, and after "Reset best score", the menu shows the star, the caption and **0**. Reason: the best score is the target of the "one more try" loop (`docs/vision.md`, target player), a visible 0 reads as "your first score sets the bar", and hiding it would make the layout jump when the first score is saved. The HUD already shows 0 in the same case.
- It is read from storage every time the menu opens (launch, Home from Pause, Home from Game Over), so it is always current. It also refreshes at once when "Reset best score" is confirmed in Settings opened from the menu, so the player sees 0 on returning.
- **An abandoned game counts.** When a game is abandoned with Home or Restart, its score at that moment is compared with the best score like any score, and if it is higher it becomes the new best and is **saved to storage in that moment** (not only at Game Over), so the menu shows it. Reason: the score was earned; the HUD best already rose while the player played; refusing it would show a best on the HUD that the menu then forgets. It cannot be exploited, because the best score gives no reward in M1. The score is the one on the HUD at that moment (a blue whale clear whose bonus has not yet been added by the celebration is not counted until it is). The best score is also saved when the app goes to the background, so Android killing the app never loses it. There is no "New best" badge for an abandoned game; the badge belongs to Game Over only.

**Nothing runs on the menu.** The menu is not a paused game, it is no game at all. While it is showing: no drop timer, no cooldown, no tide, no loss timer, no physics, no tilt input read (the accelerometer is not sampled and tilt is not calibrated), no playtest clock, no `timer_tick`, `pulse` or `tide_turn` sound and no haptic. The only things that move are the cosmetic background and the menu's own entry animation (section 11). Reaching the menu with Home ends the game first: pieces are cleared and every game timer is reset, so nothing carries over and a Play always starts from zero (opening sequence 1, 1, 2; full tide cycle start; full drop timer).

**Play.**
- Tapping Play starts a new game: the same as Restart, with a full reset. The menu is covered by a 0.2 s transition (section 11); the HUD appears with it. The first waiting piece appears when the transition ends, and the game accepts taps from that moment. Touches during the transition are ignored (not kept), so the tap that pressed Play can never drop a piece; this also holds for a finger still down after the transition, because the drop is decided on touch-down (section 4).
- Play accepts one press. A second tap on Play during the transition does nothing, so a double-tap starts one game, not two.
- The game uses the current settings (twist variant, sound, haptics) as set at that moment.

**Settings from the menu.**
- Settings opens over the menu with the same screen as from Pause (section 10, "Settings"), and its Back button returns to the menu. The menu's buttons are not tappable while Settings is open.
- **No game starts or restarts because of a setting changed from the menu.** Changing "Twist variant" while no game exists must not create a game. (Today that setting restarts the running game when changed from Pause; from the menu there is nothing to restart, so the new value is simply used by the next Play.) Changing it from Pause keeps restarting the game, as today. ("Tilt control" is gone, Board 2026-12-06.)
- "Reset best score" works from the menu, with its confirm, and the menu shows 0 on return.

**Android Back button (and the desktop Esc key as the same action).** One press is one step; a Back press never both closes and reopens a screen. For each screen:

| Screen | Back does | Why |
| --- | --- | --- |
| Main menu | **Exits the app** (no confirm). The best score is already saved. | The menu is the root screen; Android's convention is that Back at the root leaves the app. There is nothing to lose: no game is running and nothing is unsaved. |
| Settings, opened from the menu | Returns to the menu (same as the on-screen Back button). | Back goes to the screen that opened Settings. |
| Game (playing, or in the blue whale celebration) | **Opens Pause**, exactly as the Pause button does, and nothing else. It never exits the app and never goes Home. | A stray Back while playing must not lose a game, and the game already pauses when the app goes to the background. |
| Game, during the Game Over sink (before the Game Over screen shows) | Ignored. | The loss is already certain and input is locked (section 4); Game Over opens in 0.4 s. |
| Pause | **Resumes** the game (same as Resume). | Back closes the overlay it is on. It never abandons the game, because Home is a button, not a Back. |
| Settings, opened from Pause | Returns to Pause (same as the on-screen Back button). | Back goes to the screen that opened Settings. |
| Game Over | **Goes Home** (same as the Home button). | The game is already over and logged and the best saved, so nothing is lost, and the menu is the screen "above" Game Over. It does not start a new game: Back never starts a game. |
| During a 0.2 s menu transition, and during the menu entry animation (see "When the menu accepts input") | Ignored. | Avoids a half-built screen, and a double Back going Home and then out of the app. |

**Sound and music on the menu.**
- The Sound and Music switches in Settings apply to the menu like anywhere else. M1 has no menu-only sound: the one new sound cue is **`ui_tap`**, played on every UI button press (menu, Pause, Settings, Game Over and the HUD Pause button) and never on a tap that drops a piece (Board decision 2026-12-05). The menu has no theme of its own.
- The game has no music asset yet. When there is one, there is one music track for the menu and the game: it plays on the menu, it **does not restart or cut** when Play or Home is used, and it follows the Music switch. Pause does what it does today. Pressing a menu button uses the same UI tap sound as every other button if one exists.
- No haptic on menu buttons; haptics are for play (section 11).
- Going to the menu stops game sounds that are still playing (a `pulse` loop from the limit line, a `timer_tick`, the end of a `whale_chord`) at once; the menu is silent apart from the music and a button tap.

**Playtest log.** See section 8: a game abandoned with Home from Pause is logged as `quit` (one line, with the play time, score, merges, drops and auto-drops up to the moment Home was pressed; time spent paused is not play time). Home from Game Over adds no line. Time on the menu and Settings opened from the menu are not logged. A game abandoned before the first drop is still logged (a `quit` with 0 drops), so the number of lines equals the number of games started; the analyst filters on drops if wanted.

*(The look of the HUD's plates, Pause, Game Over and Settings below: replaced by `phase4-revamp/phase4-screens.md` 4, 5, 2 and 6, Board 2026-12-19; every rectangle, rule, text and flow stays.)*

**Game.** Pool, limit line (or tide line with indicator), the waiting piece at the top centre (with its drop timer ring only when a mode or level turns the timer on; there is none in the normal game). HUD, the approved layout of SOU-111 (`docs/art/style-sheet.md` section 17): a top bar with the **Pause button at the top left** (first in the bar, gold plate, 136 px, outside the pool, at least 48 dp), the Best pill next to it, and the Next preview at the top right; the current score is in the **top-left corner, directly under the Pause button and the Best pill**, left-aligned at the Pause button's left edge, at a moderate fixed size (Board decision 2026-12-05, final layout). It ignores touches, so a tap on it still drops a piece, and `hud_band_height` stays 12 (section 12). At 1080 × 1920 its lower part may lie over the top of the pool area, but it never touches the Next preview or the drop timer ring around the waiting piece. **Short numbers in the HUD (Board decision 2026-12-05).** The HUD score and the HUD Best pill show a number in the short form (`UiFormat.score_compact`): below 100 000 the full number with the thin grouping (`12 480`); from 100 000 one decimal and a suffix (`123,4K`), then `1,23M`, `12,3M`, `123M`, and `B` the same way; never more than 6 characters; truncated, never rounded up (99 999 stays `99 999`, 100 049 is `100,0K`); the comma is the decimal mark. The score's font size is fixed and never shrinks, and its room (Pause + gap + Best pill, 388 px) fits the widest 6-character value at the score's 1.15× bump. The Best pill is wide enough for its widest value. Game Over and the menu keep the full number (`UiFormat.score`). Row and pill sizes: `docs/art/style-sheet.md` section 17.3. There are no tilt buttons (Board 2026-12-06). There is no guide line. The game is entered only from the main menu (Play), from Play again or from Restart; it never opens by itself on launch.

**Drop timer ring (only when the timer is on).** In the normal game and in M2 the ring does not exist (`drop_timer_enabled` false, section 4); the layout reserves its room anyway, because M3 levels can turn it on. `ui-designer` designs the look (SOU-118). What the ring must communicate, so that a player reads it at a glance with no text:
1. **How much time is left.** A ring drawn around the waiting piece, full when the piece appears and emptying smoothly and continuously at a constant rate to empty at `drop_timer_s`. Its filled share equals remaining time divided by `drop_timer_s`, so a half-full ring means 2.5 s. No digits.
2. **That time is nearly out, and that the piece will drop at the centre.** In the last `drop_timer_warn_s` = 1.5 s the ring changes to a warning colour, and the waiting piece shakes (section 11). The waiting piece is already at the top centre, which is where it will fall, so the ring needs no extra marker for the place. The warning must not depend on colour alone (the piece shake and, for example, a change of ring width or a pulse carry it too), and the warning colour must not be the red of the limit line, which means "the pile is too high". The two warnings can be on screen at the same time and must not be mistaken for each other.
3. **That it belongs to the waiting piece and not to Next.** The ring is centred on the waiting piece and sized from its radius plus a gap, so it reads the same for all five droppable sizes, including the puffer. It does not draw over the Next preview or the Pause button and never catches a touch.
4. **When there is no timer.** No ring in any game where the timer is off (`drop_timer_enabled` false: the normal game and M2). Where it is on: no ring during the cooldown (no waiting piece), none for the first three pieces of a game (opening sequence) and none while the waiting piece is a special (M2, section 4). The puffer has a ring like every other size (revision 6). A new ring starts full each time a waiting piece appears.
5. **That it is paused when the game is.** In Pause, Settings and the celebration the ring stays on screen, frozen at its current fill, and does not run on. It is not hidden, so the player sees the time they have when they resume. On resume the ring shows the remaining time raised to at least `auto_drop_resume_min_s` (section 4), so it may jump up by a little.
6. **At the end.** The ring flashes white for 0.1 s as the piece drops, then it is hidden while the piece falls and during the cooldown (section 11, "Drop timer auto-drop").
It is a view only. The game logic owns the remaining time and the view reads it.

**Pause.** Overlay on the frozen pool. Buttons, top to bottom: **Resume** (primary, the largest), **Restart**, **Settings**, **Recalibrate tilt** (Tilt variant only; there is no Motion / Buttons mode since Board 2026-12-06), **Home** (revision 4; always last, so it is the furthest from the primary button and the least likely to be tapped by mistake; a **secondary button, no larger than Restart** and never larger than any other Pause button, at least 48 dp; icon and the label "Home"). The physics, loss timer, drop timer and tide stop while paused. Opening Settings from here returns to Pause.
- **Home abandons the running game, with no confirm step.** One tap on Home goes to the main menu. Reasons: Pause is already a deliberate stop; Restart, which also throws the game away, has no confirm either; the score is not lost (it counts toward the best score, see "Best score" above); and a confirm adds a screen in the one place that must stay quick. The risk is a player who loses a good pile by mistake; the mitigation is the position and size of Home, and open question 21 watches it in the playtest.
- On Home the game is ended and cleared (pieces removed, every timer reset), the abandoned game is logged as `quit`, its score counts toward the best score and is saved, and the main menu opens. The paused state is cleared, so the menu is not a paused game. The pile cannot be recovered (no Continue).
- Home works the same in every state in which Pause can be open, including a pause in the middle of the blue whale celebration (the celebration is cancelled and the game is abandoned; the whale bonus not yet added is not counted).

**Game Over.** Final score, best score (with a "New best" badge when beaten), largest creature reached with its name, and the buttons **Play again** (primary, lower half of the screen) and **Home** (secondary, below Play again; revision 4). Play again starts a new game at once, without the menu, as today. Home opens the main menu: no confirm, nothing to abandon, no extra log line and no change to the best score, which was settled at Game Over. In M2 the Revive and Double coins ad buttons are added as described above. In M1 no ad button is shown.

**Settings.** Sound on/off, Music on/off, Haptics on/off, Reset best score (with confirm). ("Tilt control: Motion / Buttons" is removed, Board 2026-12-06: Tilt is phone motion only.) M1 developer section (removed or hidden before M2 release): Twist variant selector, Export playtest log, Show physics debug. **M3 (Board 2026-12-06, m3-design 6.3):** the Twist variant selector is **removed from release builds** and stays in the developer section of debug builds, where it sets the variant of the endless game only; in a release build the endless game is always variant None, whatever an old `settings.cfg` holds. **Board 2026-12-06 (m3-design 4.6, 6.3):** there is no "Tilt control" choice any more, so release Settings has Sound, Music, Haptics and Reset best score. Settings opens from the main menu or from Pause and returns to the screen that opened it.

*Note (SOU-272, Board 2026-12-25): "Reset best score" is removed from Settings in every build: no row, no confirm, no "Best score reset." line, no request. The best score is still saved and shown and only a game raises it. Text in this document that still names the button is superseded.*

All buttons are at least 48 dp and reachable with the thumb of the holding hand; primary buttons sit in the lower half of the screen.

## 11. Feel (M1 minimum)

*(Phase 4 Track B, Board 2026-12-19: the look of the merge splash, the blue whale clear, the limit line and its warning, the drop and the Game Over sink is respecified in `phase4-revamp/phase4-effects.md`; every number and timing here stays.)*

Pillar 2 needs these in M1, not later.

| Event | Feedback | Tunable |
| --- | --- | --- |
| Menu entry (revision 4) | On launch and on every return to the menu by Home (not on return from Settings), starting when the cross-fade ends (on launch, on the first frame), the title, the best score, Play and Settings each rise 24 px into place while fading in from 0 to 1 over 0.25 s, one after another 0.06 s apart, in that order. The ocean background is already there, not animated in. Under Reduce Motion or on a slow device it may be cut to a plain 0.1 s fade; nothing depends on it. *(The groups are replaced by `home-revamp/home-design.md` 7; the 0.25 s, 0.06 s and 24 px do not change.)* | UI constants (`UiMotion`), not in the data file |
| Menu buttons (revision 4) | The same press feedback as every other button (`UiMotion`: scale to 0.95 on press and back). Play also breathes while idle, scaling from 1.0 to 1.04 and back over 1.6 s, and stops while it is pressed. No haptic; the sound is the `ui_tap` cue of every button (Board decision 2026-12-05). | UI constants |
| Menu to game, and Home to menu (revision 4) | A 0.2 s cross-fade: the menu fades out and the HUD and pool fade in for Play; the reverse for Home. Touches are ignored during it (section 10). The first waiting piece appears when it ends. For Home, the menu entry above starts when this cross-fade ends (not during it), and the menu's buttons and Back ignore input until the whole entry has finished (section 10, "When the menu accepts input"). | UI constant |
| Tap drop | The picture of the piece appears at the tapped x at once, with the collider, and falls; no slide (`drop_snap_visual_s` = 0, Board decision 2026-12-04); sound `drop`, light haptic | `drop_snap_visual_s` |
| Drop timer warning (last 1.5 s; only when the timer is on) | Ring in the warning colour; the piece's picture shakes by 0.6 units sideways at 14 Hz (the collider and the drop position do not move); a soft tick, cue `timer_tick`, every 0.5 s from the start of the warning (3 ticks, at 1.5, 1.0 and 0.5 s left); no haptic. The tick is a different sound from the limit line's low pulse. Everything stops when the piece is dropped (by a tap or by the timer). The warning is the same for all five droppable sizes, the puffer included | `drop_timer_warn_s`, `drop_timer_shake_units`, `drop_timer_shake_hz`, `drop_timer_tick_s` |
| Drop timer auto-drop (revision 6; only when the timer is on) | When the timer reaches zero the ring flashes white for 0.1 s and is then hidden; the shake and ticks stop; the piece falls from the top centre exactly like a tap drop (picture and collider at x = the pool centre, no slide). **Sound: cue `drop`, the same cue at the same pitch as a tap drop** (no new file, and not `drop_swap`, which now belongs to the player's own power-ups and the Buoy hop). **Haptic: `haptic_drop_ms` = 15 ms** (only with Haptics on), the same tick as a tap. Then the normal "Piece lands" squash. No score pop, no screen shake, no bubble ring, no new effect. Why no separate sound: the three `timer_tick` sounds just before (1.5, 1.0 and 0.5 s left) and the ring's white flash already tell the player that the game dropped it, and a second drop sound would add a cue to learn for no gain. The alternative the Board may prefer is `drop` at pitch_scale 0.85 (a heavier thud); it needs no new file either. | `haptic_drop_ms`, `land_squash` |
| Piece lands | Squash to (1.15, 0.85) and back over 0.15 s | `land_squash` |
| Merge | Both pieces shrink to 0 over 0.08 s; new piece pops from 0 to 1.2 to 1.0 over 0.25 s; ring of `merge_particles` = 12 bubbles; score pop text; pitch of the merge sound rises with size | `merge_pop_time` |
| Size 8 and above merge | Add a 0.2 s screen shake of 2 units. *(2026-12-25, SOU-273: only the picture shakes; no piece, wall or other physics body moves. Moving the pool's node teleported every body and could throw creatures out of the pool. The look is unchanged.)* | `big_merge_shake` |
| Blue whale clear | Celebration 1.2 s, full-screen wave sweep, all pieces pop in size order, long chord | `whale_clear_duration` |
| Over the line | Limit line flashes red, low pulse each 0.5 s | |
| Haptics | Light tick on drop (15 ms; also for a drop by the drop timer), medium on merge (40 ms), heavy on blue whale clear (120 ms). `haptic_swap_ms` (25 ms) is no longer used by the drop timer; the M2 Buoy hop still uses it (m2-design 9.1) | `haptic_drop_ms`, `haptic_swap_ms`, `haptic_merge_ms`, `haptic_whale_ms` |

**Bubbles (art decision of 2026-12-03, `docs/art/style-sheet.md` section 2a).** Every piece is drawn inside its bubble, and the bubble is the collider: same circle, same radius as in section 3, nothing added to the physics. "Touching" in the merge rules therefore also reads on screen as two bubbles touching, and a pile never looks like it hangs in the water. For feel this means three things, none of which is a rule or a number: (1) the bubble may wobble briefly on impact, as a purely visual effect inside the existing "Piece lands" timing; it never changes the collider; (2) on a merge the two bubbles burst as part of the existing shrink and bubble ring, and the new piece's bubble pops in with the new creature, so no new effect or timing is needed; (3) in the blue whale clear and the Game Over sink, each piece's bubble bursts or sinks with its creature. The creature and its bubble are separate art layers so the engine can animate them independently. All of this is cosmetic and may be cut for performance without changing the game (open question 15).

## 12. Tunables file

All values marked as tunables in this document belong in one data file (for example `data/balance.json` or a Godot resource) that `AGENTS.md` designates as editable by the designer. Code must read values from it and must not duplicate them as literals.

**Added by revision 3** (group in `data/balance.json`; the numbers here and in the file are the same):

| Tunable | Group | Start value | Note |
| --- | --- | --- | --- |
| `drop_timer_enabled` | `drop` | **false** (was true in revisions 3 to 5; the implementing Task changes line 50 of `data/balance.json`) | The default for every game. false: no ring, no warning, no tick and no auto-drop (the normal game and every M2 game). A mode or level may override it with true (section 4.1); QA sets it to true in the file. |
| `drop_timer_s` | `drop` | 5.0 | Seconds a waiting piece may wait before the game drops it at the pool centre, **when the timer is on**. A level may override it (section 4.1). Kept in revision 6; reason in section 4. Playtest range 4 to 8. |
| `drop_timer_warn_s` | `drop` | 1.5 | Warning at the end of the timer. Must be less than `drop_timer_s`. |
| `drop_snap_visual_s` | `drop` | 0 | Board decision 2026-12-04: 0 means no slide. The collider and the picture are at the tapped x at once. A value above 0 would slide only the picture (cosmetic, no effect on play); the file's value is 0. |
| `drop_timer_shake_units` | `feel` | 0.6 | Sideways shake amplitude of the waiting piece's picture in the warning, in units. |
| `drop_timer_shake_hz` | `feel` | 14 | Shake frequency. |
| `drop_timer_tick_s` | `feel` | 0.5 | Interval of the `timer_tick` sound in the warning. |
| `drop_swap_particles` | `feel` | 6 | **Kept, no longer used by the drop timer.** The 6-bubble ring is still used by the M2 Shrink effect (m2-design 3.2). The name is a legacy name for "the small ring"; it may be renamed later only together with the code. |
| `haptic_swap_ms` | `haptics` | 25 | **Kept, no longer used by the drop timer.** The M2 Buoy hop still uses this pulse (m2-design 9.1). Same note on the name. |

| `hud_band_height` | `pool` | 12 | Units reserved above the playfield for the HUD. **Unchanged by SOU-131** (Board decision 2026-12-05, final layout): the score is in the top-left corner under Pause and the Best pill, so the band, the pool (10 px per unit, 1000 px wide at 1080 × 1920, 2400 and 2640), the waiting piece and the limit line are exactly as before. |

**Added by revision 6** (SOU-141; keys to be added to `data/balance.json` by the implementing Task or a designer Task, because the file was outside the write set of this design Task):

| Tunable | Group | Start value | Note |
| --- | --- | --- | --- |
| `auto_drop_tap_guard_s` | `drop` | 0.3 | A touch-down within this time after an auto-drop drops nothing and is not kept (section 4). 0 turns the guard off. Must be less than `drop_cooldown_max`. |
| `auto_drop_resume_min_s` | `drop` | 1.0 | The least time a waiting piece has left after a resume from Pause, the background or the celebration (section 4). 0 gives the old "continue from what was left". Must be less than `drop_timer_s`. |

**Revision 6 changes one value: `drop_timer_enabled` becomes `false`** (scope decision, section 4). The implementing Task makes that change in `data/balance.json` and adds the two keys above; the per-mode or per-level override of section 4.1 lives in the mode's or level's own data, not in this file.

**Revision 6 removes nothing from the file.** No key served only the swap: `drop_timer_enabled`, `drop_timer_s`, `drop_timer_warn_s`, `drop_timer_shake_units`, `drop_timer_shake_hz` and `drop_timer_tick_s` are all still used; `drop_swap_particles` and `haptic_swap_ms` are used by the M2 Shrink and Buoy hop (see their rows). The swap's own numbers (the draw table and the "never smaller" rule) were in this document and in `drop_weight`, which the normal draw still uses. So no later Task needs to delete a key. The code that drew a swap and the `drop_timer_swaps` counter are deleted by the implementing Task.

**Revision 4 adds nothing here.** The main menu has no balance number. Its timings (0.25 s entry, 0.06 s stagger, 24 px rise, 0.2 s transition, 1.6 s Play breathing) are UI constants in `UiMotion` and the menu scene, and its sizes are layout limits for `ui-designer` (section 10). `data/balance.json` is unchanged. If the Board or the playtest later asks to tune one of them, move it into the data file in that change.

**Two keys keep an old name or value on purpose.** `data/balance.json` is edited by the designer, and this task may only add keys, so nothing is renamed or deleted here.
- `guide_line_enabled` is set to **false**, not removed. Existing code that reads it keeps working. The programmer removes the guide line code in the implementing task; a later designer task then deletes the key.
- `drop_buffer_release` keeps its name and stays true. It now means "keep a tap that arrives during the cooldown" (section 4). The programmer may rename it in code only if the designer renames the key in the same change.

Scene and cue names for the programmer: sound cues `drop_swap` and `timer_tick` join the existing `drop`, `merge`, `pulse`, `whale_chord`, `tide_turn` and `game_over`. No other cue is needed. Since revision 6 the drop timer plays `timer_tick` (warning) and `drop` (the auto-drop) and never `drop_swap`; `drop_swap` stays as a cue for the M2 Pop, Shrink and Buoy hop (`docs/audio/m2-audio-spec.md`), so its file is kept.

## 13. Acceptance criteria for the M1 build (QA)

1. Tapping in the play area drops the waiting piece at the tap's x, straight down with zero initial velocity: a tap at the far left or far right of the screen puts the piece's edge `drop_wall_margin` = 1 unit from the wall, so it never leaves the pool; a tap at the centre drops it at the centre; the piece's x does not change before its first contact.
2. Two equal pieces that touch merge into the next size at their midpoint and award the score in the table; a plankton never scores on drop.
3. Only sizes 1 to 5 appear in the preview or as a held piece; over 500 drops the observed shares are within 5 points of the weights. (Revision 5: with specials on, measure over the non-special draws, or with `specials_enabled` false; m2-design header.)
4. The first three pieces of every game are plankton, plankton, shrimp.
5. Creating a blue whale clears every piece from the pool and awards 500 plus 10 per piece.
6. A settled piece with its centre above the line for 2.0 s ends the game; a piece passing the line while falling does not; the line flashes from 0.5 s.
7. Tilt variant: tilting 20° or more slides pieces sideways; under 4° nothing moves. There is no Buttons mode and no tilt button, and no key applies a force (Board 2026-12-06).
8. Tide variant: the line moves between 100 and 130 units over 45 s starting at high tide, with a visible indicator, and the loss rule follows the moving line.
9. Variant "None" shows a static line at 115 units with no tilt effect.
10. Pause freezes physics, loss timer and tide; Resume continues with no state change.
11. Each finished game appends one correct line to the playtest log; Export log opens the share sheet.
12. No ad, ad button or ad SDK call exists anywhere in the M1 build.
13. All tunables above are read from the data file; changing a value in the file changes the behaviour without a code change.
14. Runs in portrait only at 60 fps on a mid-range 2022 Android phone with 80 pieces in the pool.

Tap to drop (revision 3):

15. **Touch-down drops.** With the finger kept down after the tap, the piece is already falling; lifting the finger or moving it changes nothing and drops nothing. A touch that starts and moves without lifting still drops exactly one piece, at the touch-down x.
16. **No aiming.** The waiting piece is at the top centre when it appears, every time (not at the previous drop's x), and does not move when a finger moves or presses. No guide line is drawn at any time.
17. **Controls never drop.** Tapping Pause or any button on Pause, Settings or Game Over does not change the drop count and drops no piece. Tapping in the HUD band above the pool drops no piece. Tapping beside the pool or below the floor drops a piece with x clamped to the wall margin. (Revision 5, narrowed by m2-design 8.2 and AC-50: a touch that starts on a power-up tray slot or on the hint pill drops nothing; every other tap beside the pool or below the floor still drops.)
18. **One finger.** With one finger down in the play area, a second finger that touches in the play area does not drop a piece. After both lift, the next touch drops. (The "two thumbs" case with a held tilt button is removed, Board 2026-12-06: there is no tilt button. Every finger counts, and a second or third finger drops nothing while one is down.)
19. **Input states.** Touches that start in Pause, Settings, the whale celebration, the Game Over sink or the Game Over screen drop nothing, and a finger that started in one of them and is still down on resume drops nothing.
20. **Cooldown tap.** A tap during the 0.6 s cooldown causes exactly one drop, at the tapped x, in the frame the next piece appears. Two taps in one cooldown cause one drop, at the second tap's x. A tap kept during the cooldown is discarded if Pause opens before the piece appears.

Drop timer (revision 3, rewritten by revision 6). **Items 21 to 34 and 48 to 50 are testable only with `drop_timer_enabled` = true** (the QA flag in the data file, or an M3 level that turns the timer on, section 4.1). They are not part of the normal game or of M2. The shipped default, the timer off, is item 51.

21. **Start.** The ring is full when a waiting piece appears and not before; it is not shown during the cooldown, and not for the first three pieces of a game. It first appears on the fourth waiting piece, whatever its size (the puffer included, item 33); it never appears for a special (m2-design AC-34).
22. **Ring.** The ring's filled share equals remaining time divided by `drop_timer_s`: half full at 2.5 s, empty at 5.0 s, emptying continuously (no steps).
23. **Warning.** For a waiting piece of any size 1 to 5, at 1.5 s remaining the ring turns to the warning colour and the piece shakes; three `timer_tick` sounds play at 1.5, 1.0 and 0.5 s remaining; the warning is not the limit line's red. Dropping the piece ends it at once, with no leftover shake or ring.
24. **Auto-drop.** If a waiting piece (fourth piece or later, not a special) is not dropped within 5.0 s of appearing, the game drops it by itself: the piece is not replaced or changed, it falls with zero initial velocity, the cooldown starts, the piece that was Next becomes the next waiting piece, `drops` rises by 1, the largest-creature statistic and `drop_exempt_time` (1.0 s) apply to it like to a tap drop, and `auto_drops` rises by 1. It awards no score by itself.
25. **Where it lands.** For each size 1 to 5 (50 forced auto-drops each), the piece's centre x at the moment it is released is the pool centre (50 units from the left wall, within 0.01 unit), whatever the x of the previous tap, whether the previous drop was a tap or an auto-drop, and in every variant; the picture and the collider are at that x in the same frame (no slide). A puffer (the widest) is not moved by the wall clamp.
26. **Opening.** Waiting 20 s on each of the first three pieces drops none of them; the first three pieces are plankton, plankton, shrimp, and no ring is shown for them.
27. **Freeze and resume.** With 2.0 s remaining, open Pause and wait 10 s, then Resume: 2.0 s remain (within one frame) and no auto-drop happened. With 0.1 s remaining, Pause then Resume leaves exactly `auto_drop_resume_min_s` = 1.0 s, so the piece does not fall for about 1.0 s; the ring is at the new fill. The same holds for Settings opened from Pause, an app background and resume, and the end of the blue whale celebration. No auto-drop happens in Pause, Settings, the background, the celebration, the Game Over sink, on Game Over or on the menu. Restart resets the timer.
28. **Idle.** After the three opening pieces are dropped, a player who never touches the screen sees a piece dropped at the centre every 5.0 s plus the cooldown, in every variant, until the loss rule ends the game, which is logged as `loss`. Auto-drops give no size change: the sizes dropped follow the normal draw.
29. **Same frame.** A tap in the frame the timer reaches zero drops the piece at the tap's x and causes no auto-drop: exactly one drop, `auto_drops` unchanged. If the loss timer reaches 2.0 s in the frame the timer reaches zero, the game ends and no auto-drop happens.
30. **Auto-drop feedback.** An auto-drop plays: the ring's white flash (0.1 s) and then no ring; the cue `drop` once, at the same pitch as a tap drop; the 15 ms haptic (`haptic_drop_ms`, only with Haptics on); the normal landing squash. It plays no `drop_swap` cue, no score pop, no screen shake and no bubble ring. The three `timer_tick` sounds play before it (1.5, 1.0, 0.5 s left) and only once per waiting piece.
31. **Log.** Each logged game has an `auto_drops` column after drops (the column that held `drop_timer_swaps` before revision 6); it equals the number of auto-drops in that game and the drops column includes them. A game with no auto-drop has 0.
32. **Tunables.** With `drop_timer_s` changed to 3.0 in the file the auto-drop happens at 3.0 s; with `drop_timer_enabled` set back to false there is no ring, no warning and no auto-drop, however long the piece waits (item 51). With `auto_drop_resume_min_s` = 0 a resume continues from the exact time that was left; with `auto_drop_tap_guard_s` = 0 a touch-down right after an auto-drop is kept as a cooldown tap.
33. **The puffer auto-drops.** A waiting puffer left alone is dropped at the centre after 5.0 s like any other piece, and it shows the ring, the warning shake and the three `timer_tick` sounds first. A waiting special (m2-design AC-34) waits 30 s with no ring, no warning and no auto-drop. A piece returned to the queue by a Buoy has the timer when it waits.
34. **Tap just after an auto-drop.** A touch-down 0.1 s after an auto-drop drops nothing and nothing is kept: the next piece appears at the top centre and waits (its ring starts). A touch-down at 0.4 s after an auto-drop (inside the cooldown, after the guard) is kept and drops the next piece at that x in the frame it appears. A touch-down 0.1 s after a **tap** drop is kept as usual (the guard follows auto-drops only).

Main menu (revision 4):

35. **Launch.** A cold start opens the main menu, not a game: no pieces, no pool, no HUD, no waiting piece and no ring are on screen. After 30 s untouched on the menu: no piece exists, no auto-drop, tide movement, loss warning or sound from the game occurred, and the playtest log has no new line. A tap on the menu background drops nothing.
36. **Contents and order.** (Revision 5: replaced by m2-design 8.1 and AC-48, which add the coin pill and the Shop, Ocean Book and Settings row. The text below is the M1 record.) The menu shows exactly: the title, the best score, Play and Settings, in that order top to bottom, over the ocean background. It shows no daily chest, collection, coin count, ad button, Continue button or placeholder for them. Play's centre is below the middle of the screen (about 70% of the height), Play is at least two thirds of the screen width and 200 px tall at 1080 px width, and Settings is below Play and at least 136 px tall. Nothing is under the gesture bar or the notch, at 1080×1920, 1080×2400 and 1080×2640.
37. **Best score 0.** On a first launch (no saved file) and after "Reset best score", the menu shows the best score as 0, with the star and caption, in the same place. After a first game ends with a score above 0 and a Home, it shows that score.
38. **Play.** Tapping Play opens the game within 0.2 s of transition with the HUD visible, the first three pieces plankton, plankton, shrimp, (with the timer on, a full drop timer later), score 0, and the tide at its start phase. The tap that pressed Play drops no piece, also if the finger stays down; touches during the transition drop nothing. Double-tapping Play starts one game (one log line when it later ends), not two.
39. **Home from Pause.** In a game with score above 0, Pause then Home goes to the menu in one tap, with no confirm dialog. The menu is not a paused game: the Pause overlay is gone, no pieces exist, and the next Play starts a fresh game (score 0, opening sequence, full timers, no leftover warning, shake, ring or sound). Home is the last button of Pause, below Resume, Restart, Settings and (when shown) Recalibrate tilt, and is a secondary button, at least 48 dp and no larger than Restart (Resume is the largest). Home also works after Pause is opened in the middle of the blue whale celebration.
40. **Abandoned score counts.** With a saved best of 100, a game that reaches 120 and is left with Home shows 120 as the best on the menu, with no "New best" badge anywhere, and 120 is still the best after the app is killed and restarted. With a saved best of 100, a game left at 80 leaves the best at 100.
41. **Abandoned game is logged.** Home from Pause adds exactly one line to the playtest log with the end reason `quit`, the play time up to the tap (paused time excluded) and the score, merges, drops and auto-drops of that game. Home from Game Over adds no line (the game's line already says `loss`). Opening the menu, or Settings from the menu, adds none.
42. **Home from Game Over.** On Game Over, Home goes to the menu in one tap; the menu's best score equals the best shown on Game Over; Play again still starts a game without showing the menu. Home is below Play again.
43. **Settings from the menu.** Settings opens over the menu and its Back returns to the menu. While it is open the menu's buttons do nothing. Changing "Twist variant" from the menu does not create a game, move any piece or add a log line; the next Play uses the new value. Changing it from Pause still restarts the game, as before. ("Tilt control" is gone, Board 2026-12-06.) "Reset best score" with confirm from the menu makes the menu show 0 on return. Settings from Pause returns to Pause.
44. **Nothing runs on the menu.** While the menu shows (including after Home from a game with 1.5 s left on the drop timer when the timer is on, a limit-line warning or a running tide), the drop timer, cooldown, tide, loss timer, physics, playtest clock and tilt sampling do not run, no `timer_tick`, `pulse` or `tide_turn` sound plays and no haptic fires. Sending the app to the background and back while on the menu leaves the menu as it was, with no Pause overlay.
45. **Android Back.** On the menu, Back exits the app with no dialog. From the menu, Settings and then Back returns to the menu. In a game (also in the blue whale celebration), Back opens Pause, and the game does not exit or go Home. During the Game Over sink, Back does nothing. In Pause, Back resumes. In Settings opened from Pause, Back returns to Pause. On Game Over, Back goes to the menu and starts no game. During a menu transition or the menu entry animation (until the whole entry has finished, about 0.63 s after Home and 0.43 s after launch), Back does nothing, and so do taps on Play and Settings. **Double Back:** on Game Over, pressing Back twice quickly ends on the menu and does not exit the app (the second press falls inside the lock); a third press after the entry has finished exits the app. One press is one step on every screen: a single press never opens Pause and closes it, nor goes through two screens.
46. **Sound and music.** With Sound and Music on, the menu plays no game cue; its buttons play `ui_tap`, the only new cue (Board decision 2026-12-05). The music track (when the build has one) is not restarted or cut by Play or Home. With the switches off, the menu is silent. Going Home while a `pulse`, `timer_tick` or `whale_chord` is playing stops it at once.
47. **Menu feel.** On launch and on return to the menu by Home, the title, best score, Play and Settings fade and rise in that order, in about 0.25 s each, 0.06 s apart. The entry starts when the cross-fade ends (on launch, on the first frame); before it starts the four elements are invisible. Taps on Play and Settings and Back presses are ignored until the whole entry has finished (a tap on Play at 0.3 s after Home starts no game; the same tap at 0.7 s does). Returning from Settings does not replay the entry and the buttons work at once; Play and Settings shrink to 0.95 while pressed; Play breathes (1.0 to 1.04 over 1.6 s) while idle and does not while pressed; the Play and Home transitions take 0.2 s; none of it gives a haptic.

Drop timer, other states (revision 6). Items 48 to 50 need `drop_timer_enabled` = true (see the note above item 21); item 51 needs the shipped data.

48. **Power-ups and the sweep.** With a Pop or Shrink slot armed, the timer runs out: the waiting piece is auto-dropped at the pool centre, the slot is still armed afterwards and its 8 s timeout is unchanged, and the armed state does not stop or reset the timer. A sweep in progress does not stop or reset the timer, and an auto-drop during it is a normal drop (m2-design AC-14, AC-43).
49. **Home, Restart, Game Over.** After Home from Pause with 1.5 s left (or after Game Over), no auto-drop happens, no piece is dropped on the menu and no `timer_tick` plays. After Restart or Play again the first three pieces are plankton, plankton, shrimp with no ring, and the first auto-drop is at 5.0 s of the fourth piece. `auto_drops` of the next game starts at 0.
50. **Order in one frame.** In one frame the order is: taps and power-up use, then the loss check, then the drop timer. A tap or a power-up use in the frame the timer reaches zero wins over the auto-drop (item 29), and a power-up use wins over the loss in the same frame (m2-design AC-16); a loss in the frame the timer reaches zero ends the game with no auto-drop and the game's `drops` and `auto_drops` do not include it.
51. **No timer in the normal game (shipped data).** With `data/balance.json` as shipped (`drop_timer_enabled` = false), in a normal game and in every M2 game: no ring is ever drawn, no warning shake, no `timer_tick`, and no auto-drop happens, however long the waiting piece waits (test with 60 s on the fourth piece, on a size 1 and on a puffer, and in each twist variant); the piece is dropped only by a tap, `auto_drops` is 0 in every logged line, and the playtest log has no timer-related value other than that 0. A level or mode with an override `drop_timer_enabled` = true turns the whole rule of items 21 to 34 on for that level only, and the next normal game has no timer again.

## 14. Open questions

Deviations from the Board text are listed here, not changed silently.

1. **Title screen in M1?** Closed by the Board on 2026-12-04 (SOU-121): yes, M1 has a main menu now. After playing the tap-to-drop build, the Board chose its contents (the title / logo, a big Play button, the best score, a Settings button) and the flow: the game opens on the menu, and Pause and Game Over each have a Home button back to it. Not in M1: the daily chest (M2, in the reserved slot), a creature collection, coins, ads. The earlier text "launches straight into a game" is removed. See section 10 ("Screen flow", "Main menu", "Pause", "Game Over") and acceptance items 35 to 47. The edge cases the designer settled, within the Board's decision: Home from Pause has no confirm and the abandoned score counts toward the best; Back on the menu exits the app, in a game it opens Pause, in Pause it resumes, on Game Over it goes Home; the menu shows a best score of 0; nothing runs on the menu; settings changed from the menu never start a game; an abandoned game is logged as `quit`.
2. **Size chain names.** Kept the Board's draft chain unchanged. "Puffer" as the largest droppable piece reads well; "shark" before "whale" is kept for size, though a real orca would fit between. No change proposed.
3. **Drop cancel.** Closed by revision 3 (2026-12-04). Tap to drop has no aim step, so there is nothing to cancel and no cancel gesture. The risk that replaces it is an accidental tap. The design reduces it with the HUD-band and control exclusions and the one-finger rule (section 4). If testers still drop pieces by accident, the next options are a minimum time between a touch-down and the previous drop, or a larger HUD band; neither is proposed now.
4. **Bad-luck protection.** None in M1. Consider "no size appears four times in a row" if testers complain about streaks.
5. **Tilt stamina.** The Board text says tilt slides the pieces; it does not limit it. The design ships tilt unlimited with a stamina option off. If playtest shows shaking the phone to solve everything, turn stamina on.
6. **Tilt and the held piece.** The held piece ignores tilt. Alternative: tilt also drifts the aim. Not proposed.
7. **"Extra moves" meaning.** In a drop game there are no moves to run out of. This design interprets the reward as Skip tokens (swap the held piece for the next). The alternative is "undo last drop". Board to confirm. **Closed (M4, Board 2026-12-07):** the Extra moves / Skip tokens placement is cut (section 9; m4-design 6.2, decision D8).
8. **Daily chest without an ad.** The design proposes the chest can also be opened for a smaller free amount so that no reward is ad-only. Board to confirm, since the Board text lists the daily chest only as a rewarded placement. **Closed (M4, Board 2026-12-07):** the chest has no free version, and it is in the Shop (section 9; m4-design 6.7, decision D19).
9. **Menu banner.** Left out per the Board. Nothing in this design depends on it.
10. **Combo counting for the wave meter.** Any merge fills the meter slowly, combos fill it fast. Alternative: combos only. Decide after M2 prototype.
11. **Loss grace during low tide.** The 2.0 s grace is the same at all tide heights. If low tide feels unfair, add `tide_low_grace_bonus_s` = 1.0.
12. **Food chain (M2+ idea, not chosen for M1).** An earlier Board idea: sometimes a large piece (for example the shark) eats a small neighbour. It was a candidate core mechanic and was not chosen; nothing in M1 depends on it, and this design adds no rule or tunable for it. With bubbles it can be shown as "the small piece's bubble pops" instead of any eating. Points to settle if it is ever prototyped: (a) the "cute, no violence" pillar (vision, target player): no biting, no blood, no death animation; the small creature is startled, its bubble pops and it swims off the screen unharmed; (b) pillar 1 (no hidden rules) and pillar 3 (decisions, not randomness): a random eat would be randomness, so it would need to be telegraphed (the big piece's eyes turn to the target for a moment) or deterministic, for example "a piece three sizes smaller touching a shark or larger for 1 s"; (c) it would be a second way to remove pieces next to the wave meter and the blue whale clear, so it needs a score and balance review; (d) today a touch between different sizes does nothing, so it adds a new contact rule that QA must test. Board to decide whether it stays an idea, becomes a special piece or a twist for M2, or is dropped.
13. **Name and look of the Buoy.** "Buoy" is proposed for the renamed special piece because it is a solid, striped object that cannot be read as a bubble, and it describes the job: it floats a piece to the top. The word may be hard for young or non-native players; the alternative is "Float". Board to confirm the name; `game-artist` to confirm the look rules in section 9 against the style sheet palette. No behaviour change is proposed, so the numbers stay as in the old Bubble row.
14. **Loss line and bubbles.** The loss rule (section 5) uses the piece centre, but the player now sees the bubble. A bubble whose top edge is above the line but whose centre is below it can sit there with no timer running, and the player may read that as "the line does not count". In M1 the rule is unchanged. If testers report this, consider using the bubble's top edge (centre plus radius) for the loss rule, with a matching change to `limit_line_height`; that would change M1 numbers, so it is not proposed now.
15. **Cost of bubbles.** Each piece is now three drawn layers (bubble back, creature, bubble front) plus an optional wobble. Acceptance criterion 14 (60 fps with 80 pieces on a mid-range 2022 phone) must still hold with them. If it does not, drop the wobble first, then the separate layers (one pre-composed sprite per piece), and keep the bubble itself, since it carries the art decision.
16. **Drop timer and pillar 3 (randomness).** **Closed by revision 6 (2026-12-05).** The concern was that the old swap drew a random size. The auto-drop has no random element: the piece is the piece the player already sees, and it lands at a fixed, known place (the pool centre), after a ring and a warning. The cost is a decision the player can plan around, not luck, so the question no longer applies.
17. **Two thumbs in Buttons mode.** **Void since the Board decision of 2026-12-06: the tilt buttons and Buttons mode are removed, so the case no longer exists** (revision 8). History: closed by the Board on 2026-12-04: allowed. A finger that began on a tilt button is not counted when counting fingers, so the player can hold a tilt button with one thumb and tap to drop with the other. Any other second finger is still ignored. See section 4 ("One finger"), section 6 ("Button fallback") and acceptance item 18. Note: tap to drop still needs one thumb only; the second thumb is optional and only for tilting.
18. **M2: tapping the Buoy.** Section 9 says the player taps the Buoy to release the piece. With tap to drop, a tap anywhere drops the waiting piece. Before M2, decide that a touch that starts on a Buoy is consumed by it and drops nothing (the same rule as for controls). M1 has no Buoy, so nothing changes now. **Closed by revision 5 (2026-12-05):** m2-design 5.1 decides it the other way: there is no tap on the Buoy at all. The Buoy lifts the piece and returns it to the queue by itself, so there is no touch to consume.
19. **Accessibility of the timer.** **Closed by the Board on 2026-12-05 (revision 6): the timer is off by default, so no relaxed mode is needed.** History: on 2026-12-04 the Board said M1 keeps the timer on for everyone, as a data-file tunable only, and the question stayed open for M2; the auto-drop of revision 6 made it more important, and the Board answered by turning the timer off in the normal game and making it a challenge modifier (section 4.1). No "On / Long / Off" setting is built. A player who needs more time plays the normal game or a level with no timer. M3, which will turn the timer on for its higher tiers, must say before the level starts that the level has a timer (section 4.1); that is the only accessibility rule left.
20. **Waiting as a free re-roll.** Closed by the Board on 2026-12-04 ("never smaller", so that waiting never helps), and **no longer applies since revision 6 (2026-12-05)**: the timer no longer changes the piece, so there is nothing to re-roll (and the timer is off in the normal game). The draw table and the "never smaller" rule are removed from section 4. The thought behind it (waiting must never make the game easier) still holds and is why the M2 design cut the Skip token (m2-design 3.1). Nothing remains to watch for it in the playtest.
21. **Home without a confirm (watch in the playtest).** Revision 4 (SOU-121) lets Home from Pause abandon the running game in one tap, with no confirm step, as Restart already does. The abandoned score still counts toward the best, so the cost of a mistake is the pile, not the score. Home is the last Pause button and a secondary button, no larger than Restart (section 10, "Pause"), to make a mistaken tap unlikely. In the M1 playtest, the facilitator notes whether a tester lost a game by tapping Home by mistake, and the log shows `quit` games with a high score. If it happens more than once in the session, add a confirm ("Leave this game?" with Leave and Keep playing, Keep playing as the primary button, Back = Keep playing) in a later revision. It is not proposed now because it would also make Restart look inconsistent.
22. **Back on Game Over (watch in the playtest).** Back on Game Over goes Home, because the game is over and nothing is lost. An alternative some players expect is "Back does nothing" or "Back plays again". Home was chosen because Back must never start a game and must not trap the player on a screen. If testers report that Back "kicks me out", consider ignoring Back on Game Over; no number depends on it.
