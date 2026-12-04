# Tide Merge: M1 design (first playable)

Status: draft for Director review. Follows the Board decisions of 2026-12-03 (SOU-105) and `docs/vision.md`.

**Revision 3 (2026-12-04, SOU-117): tap to drop and the drop timer.** Changes from the Board's playtest on a real phone. This revision changes M1 rules, so it overrides older wording anywhere in this document.
- **Tap to drop replaces drag and release.** The current piece waits at the top centre. A tap anywhere in the play area drops it straight down at the tap's x, on touch-down. There is no aim step, no drag and no guide line. Open question 3 (drop cancel) is closed because there is nothing to cancel. Sections 1, 4, 6, 10, 11, 12, 13 and 14 changed; `docs/vision.md` pillar 1 changed to match.
- **The drop timer is new.** A waiting piece that is not dropped within `drop_timer_s` = 5 s is replaced by a random **larger** size from the drop pool (a puffer does not swap), and the timer restarts. A ring around the piece shows the time. Section 4 has the rule and every edge case; sections 8, 10, 11, 12 and 13 follow it.
- **Name.** The 0.6 s wait before the next piece appears stays "Cooldown" (`drop_cooldown_max`). The new rule is "drop timer" everywhere, never "cooldown".
- **Board decisions of 2026-12-04 (same revision).** (a) **Never smaller (open question 20, closed):** a swap draws only from sizes larger than the waiting piece, weights renormalised; the puffer does not swap. Changed: sections 4, 8, 10, 13, 14. (b) **Two thumbs in Buttons mode (open question 17, closed):** a finger that began on a tilt button is not counted by the one-finger rule. Changed: sections 4, 6, 13, 14. (c) **Timer accessibility (open question 19):** stays open, "Board: decide before M2"; M1 keeps the timer on for everyone. No new key and no change to `data/balance.json`.
- **Data file.** New keys: `drop_timer_enabled`, `drop_timer_s`, `drop_timer_warn_s`, `drop_snap_visual_s`, `drop_timer_shake_units`, `drop_timer_shake_hz`, `drop_timer_tick_s`, `drop_swap_particles`, `haptic_swap_ms`. `guide_line_enabled` is set to false (see section 12 for why it is not removed).

Revision 2 (2026-12-03, SOU-114): wording only for the creature bubble (section 11), the M2 special piece "Bubble" renamed "Buoy" (section 9), and open questions 12 to 15 added. No M1 rule, number or tunable changed.

Every number in this document is a starting value and is expected to change after the M1 playtest. All tunables should live in one data file that the designer can edit (see "Tunables file").

## 1. M1 scope

In M1:
- Core loop: tap to drop, merge, score, lose, with a drop timer that swaps a piece the player leaves waiting too long.
- Both twist prototypes behind a settings toggle: **Tilt the pool** and **Tide line**.
- Screens: Game, Pause, Game Over, Settings.
- Ad interface as a no-op stub (the rewarded-ad placement map below is for M2; in M1 no ad button is visible).
- Local playtest logging to a file.

Not in M1 (specified here, marked M2 or later): special pieces, wave meter, coins, power-ups, revive, Ocean Book, real ads, level mode, daily challenge, aquarium, leaderboard.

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

The HUD (score, best, next-piece preview, pause button) sits above the pool. Nothing overlaps the pool except the limit line and, in the Tilt variant with buttons, the two tilt buttons at the bottom corners.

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

- **Waiting piece.** The current piece waits at the top centre of the pool, at `drop_height`, with its physics frozen. It does not follow the finger and does not move until it is dropped or swapped (see "Drop timer"). It does not remember the x of the previous drop: every new waiting piece appears at the top centre.
- **Tap.** A touch-down (the frame a finger first touches the screen) in the play area drops the waiting piece. The drop happens on touch-down, not on release. Lifting the finger, or moving it after touch-down, does nothing.
- **Where it falls.** The piece is placed at the tap's x and falls straight down with zero initial velocity. The x is clamped so the piece stays `drop_wall_margin` = 1 unit inside the walls, using the piece's own radius (a puffer tapped at the wall sits 11.5 + 1 units from it). The tap's y is ignored. The collider is at the tap's x from the frame of the touch; only the picture slides there, over `drop_snap_visual_s` = 0.08 s (section 11), and that slide has no effect on play.
- **Play area.** The whole screen except two things. (a) Every control: Pause, the tilt buttons, every button of an overlay (Pause, Settings, Game Over). A touch that starts on a control belongs to that control and never drops a piece. (b) The HUD band above the pool (`hud_band_height`), so a tap that narrowly misses Pause or Next cannot drop a piece by accident. A tap beside the pool (in the screen margin) or below the floor does count, with its x clamped as above, because the thumb of the holding hand rests there.
- **No aiming.** There is no drag, no hold, no cancel and no guide line (`guide_line_enabled` = false). A tap cannot be taken back, because a tap is the drop. Open question 3 is closed by this.
- **Taps are accepted only in play.** A touch-down while the game is paused, in Settings, in the blue whale celebration, in the Game Over sink or on the Game Over screen is ignored. A finger that touched down in one of those states and is still down when play resumes does not drop a piece later, because the drop is decided on touch-down.
- **One finger (a tilt-button finger does not count).** Only a touch that starts while no other *counted* finger is down can drop a piece. A finger is **counted** unless its touch-down was on a tilt button (Buttons mode); a finger that began on a tilt button is a **tilt finger** and stays a tilt finger until it lifts, even if it slides off the button. A second counted finger that touches while the first counted finger is still down is ignored: it does not drop, it does not move anything and it does not cancel anything. When the first finger lifts, the second one still does nothing; the player lifts it and taps again. So the player can hold a tilt button with one thumb and tap to drop with the other (open question 17, closed by the Board on 2026-12-04). Details: (a) a tap while a tilt finger is down drops normally; (b) a tilt finger down plus one counted finger down: a third finger is ignored, because a counted finger is down; (c) a touch on a second tilt button is a control touch and drops nothing; (d) in Motion mode there are no tilt buttons and every finger is counted.
- **Cooldown.** The next waiting piece appears when the dropped piece has made its first contact with anything, or after `drop_cooldown_max` = 0.6 s, whichever is first. Because a piece falls from `drop_height` for well over 0.6 s in a normal pool, the cooldown almost always lasts the full 0.6 s; it is the only limit on how fast the player can drop.
- **A tap during the cooldown is kept, not ignored (`drop_buffer_release` = true).** There is no waiting piece yet, so the game keeps the tap: the next piece appears at the tapped x (clamped) and drops in that same frame. This keeps today's behaviour of not losing input, now for taps. Details: (a) only one tap is kept; a later tap in the same cooldown replaces the earlier one (the latest x wins), so two taps in one cooldown drop one piece; (b) a kept tap is dropped by the frame the cooldown ends and the drop timer never visibly starts for that piece; (c) the kept tap is thrown away if the game pauses, a celebration starts or the game ends before the piece appears; (d) the player sees the piece in Next during the cooldown, so the choice is informed. The setting keeps its old key name `drop_buffer_release`; it now means "keep a tap that arrives during the cooldown" (section 12).
- **Next-piece preview.** The HUD shows one piece ahead ("Next"). The queue is two deep: the waiting piece and one preview. The preview is the piece that will wait next. It never changes when the drop timer swaps the waiting piece.
- **Which sizes drop.** Sizes 1 to 5 only, drawn independently with the weights below. No bad-luck protection in M1 (open question 4).

| Size | Weight |
| --- | --- |
| 1 Plankton | 30 |
| 2 Shrimp | 28 |
| 3 Crab | 20 |
| 4 Clownfish | 14 |
| 5 Puffer | 8 |

- **First drop.** The first three pieces of a game are always sizes 1, 1, 2 (tunable `opening_sequence`), so the first merge is on screen within seconds. The drop timer does not change them (see below).

### Drop timer

A piece that waits too long is swapped for a **bigger** one. This raises the difficulty: a plan built around "I am waiting for a plankton" breaks if the player hesitates, and waiting can never make the game easier, because a swap never gives a smaller piece (Board decision 2026-12-04, open question 20). It is never a surprise, because a ring shows the time (section 10) and the swap is the only thing that happens when time runs out. The game never drops a piece for the player.

- **Length.** `drop_timer_s` = 5.0 s per waiting piece. `drop_timer_enabled` = true; set it to false and no ring, no warning and no swap exist (for QA and tuning).
- **When it starts.** The timer starts at full the moment a waiting piece appears, which is the moment the cooldown ends. It does not run during the cooldown, because there is no waiting piece then. A kept tap (above) drops the new piece in the frame it appears, so for that piece the timer never visibly runs.
- **Opening pieces.** The timer does not run for the pieces of the opening sequence: the first `opening_sequence` length = 3 pieces of a game. No ring is shown for them and they can never be swapped, so the first three pieces are always plankton, plankton, shrimp, even if the player does nothing for a minute. The ring first appears on the fourth waiting piece. The Next piece is not a waiting piece, so it has no timer.
- **When it counts.** It counts down in play time, only while the game is in play with a waiting piece. It is **frozen, not reset**, in Pause, in Settings opened from Pause, when the app goes to the background, during the blue whale celebration, during the Game Over sink and on the Game Over screen. When play resumes it continues from the remaining time; it is not refilled. Restart or Play again resets everything.
- **Warning.** In the last `drop_timer_warn_s` = 1.5 s the ring turns to the warning colour, the waiting piece shakes lightly and a tick sounds (section 11). Dropping the piece or swapping it ends the warning at once.
- **Tap and expiry in the same frame.** The tap wins: the piece drops and no swap happens.
- **What happens at zero: the swap.**
  1. The waiting piece of size *s* (1 to 4) is replaced by a new waiting piece of a **larger** size, at the same place (top centre).
  2. The new size is drawn from the drop-pool sizes **larger than s** (sizes *s*+1 to 5) with the weights of the table above, renormalised over those sizes: each size's chance is its weight divided by the sum of the weights of the sizes *s*+1 to 5. It is never the same size and never a smaller size than the piece it replaces. It may be the same size as the Next piece. The full table:

     | Waiting piece | Swap draw (size: chance) |
     | --- | --- |
     | 1 Plankton | 2 Shrimp 28/70 (40%), 3 Crab 20/70 (28.6%), 4 Clownfish 14/70 (20%), 5 Puffer 8/70 (11.4%) |
     | 2 Shrimp | 3 Crab 20/42 (47.6%), 4 Clownfish 14/42 (33.3%), 5 Puffer 8/42 (19.0%) |
     | 3 Crab | 4 Clownfish 14/22 (63.6%), 5 Puffer 8/22 (36.4%) |
     | 4 Clownfish | 5 Puffer 8/8 (100%) |
     | 5 Puffer | no swap (step 5) |
  3. The draw is separate from the queue. It does not take a piece from the queue, does not change Next and does not use up any of the opening sequence.
  4. The timer restarts at full for the new piece. If the player still does nothing, it swaps again after another 5.0 s, again to a larger size, with no limit on how many times; the piece can only climb, so an idle player ends on a puffer within at most 4 swaps (plankton to shrimp to crab to clownfish to puffer). The pile does not change while the player waits, so in the None and Tilt variants idling cannot end the game; in the Tide variant the line still moves, and the normal loss rule applies.
  5. **The puffer does not swap.** Size 5 is the largest droppable size, so there is no larger size to draw. When the timer of a puffer reaches zero, nothing is replaced: the timer restarts at full, with no swap, no swap animation, no `drop_swap` cue, no haptic and no `drop_timer_swaps` count. Reason: the puffer is the largest piece in the drop pool, so a swap could only make it smaller, which would turn waiting into an escape from the hardest piece and break the "never smaller" rule. (A swap to a size 6 would put a piece in play that the drop pool never gives; the designer does not propose it for M1.) Because a restart with no effect is not a threat, the ring, the warning shake and the `timer_tick` sounds are also not shown for a puffer (section 10): the player is not warned of something that cannot happen. A tap still drops the puffer as usual.
  6. The swap is logical and instant. The animation (section 11) is cosmetic and never blocks input: a tap during it drops the new piece, and the animation is cancelled with the piece shown at full size.
- **A swap is not a drop.** It does not start the cooldown, does not add to `drops` or to the playtest log's drops column, does not update the largest-creature statistic, and does not start the loss rule's `drop_exempt_time` for any piece. It is counted separately as `drop_timer_swaps` in the playtest log (section 8).
- **Why these numbers.** 5 s is the Board's default and is kept. A casual player decides in about 1 to 3 s, so 5 s does not punish a normal turn but does punish stopping to think over a full pool, which is the difficulty the Board wants. The 1.5 s warning is 30% of the timer: long enough to see it, react and tap with a thumb (about 0.3 to 0.5 s), short enough that the calm part of the timer is untouched. Both numbers are tuned from the playtest by the swap rate (swaps divided by drops plus swaps): aim for 2% to 10% for the median tester, which is about 1 to 7 swaps in a 2 to 5 minute game. Above 10%, raise `drop_timer_s` (try 6 to 8); below 2%, lower it (try 4). A swap never gives a smaller piece (open question 20, closed), so waiting cannot be used as a free re-roll to make the game easier; a high swap rate is then a sign that the timer is short or that testers wait on purpose to get a bigger piece. Read the facilitator's note before changing `drop_timer_s`: if testers let the timer run out on purpose, do not raise `drop_timer_s` for it. Because a puffer never swaps, the swap rate is counted over all drops, and a high puffer share lowers it a little; that is accepted.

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

**Button fallback.** Settings has "Tilt control: Motion / Buttons". With Buttons, two large translucent arrow buttons sit at the bottom-left and bottom-right of the screen, outside the pool. Holding one applies the maximum lateral force (`tilt_max_lateral_g`) in that direction; releasing it stops. Tapping to drop works everywhere else on the screen, also while a tilt button is held: a finger that began on a tilt button is not counted by the one-finger rule, so the player can hold a tilt button with one thumb and tap to drop with the other (section 4, "One finger", and open question 17, closed). A second counted finger is still ignored. Buttons are also the default on devices without an accelerometer.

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

**Build.** Settings (M1 developer section) has "Twist variant: None / Tilt / Tide / Both". The default for the playtest is set per session by the facilitator. Settings also exposes the tilt control mode. No other difference between variants.

**Logging.** Each game appends one line to `user://playtest_log.csv`: date-time, variant, tilt control mode, game duration in seconds, score, largest creature reached, merges, drops, seconds spent tilting beyond the deadzone, number of drop timer swaps (revision 3, written after drops), number of blue whale clears, how the game ended (loss, quit). Swaps are not drops and are not in the drops column. A log file written before revision 3 has one column fewer. The file is exported by the tester with the share sheet (M1 settings has "Export log"). No analytics SDK in M1.

**Protocol.**
- 6 to 10 testers who play casual mobile games. Each tester plays all four variants.
- Order is counterbalanced (Latin square over the four variants) so order effects do not favour one twist.
- Each variant: at least 3 games or 10 minutes, whichever is longer.
- After each variant, the tester answers on a 1 to 5 scale: "I understood what the twist did", "I felt in control", "I enjoyed it", "I would play this again". Plus one free-text line.
- The facilitator notes whether the tester tilted on purpose (Tilt), and whether they waited for high tide on purpose (Tide), and whether they let the drop timer run out on purpose to change the piece (drop timer).

**Decision inputs (reported to the Board).**

| Measure | What it tells us |
| --- | --- |
| Median game duration per variant | Must land in 2 to 5 minutes. Tilt may lengthen games by rescuing piles; Tide may shorten them. |
| Largest creature reached (median) | Whether the twist helps the chain progress. |
| "Would play again" and "Enjoyed" means | The main preference signal. |
| "In control" mean | Tilt fails if below 3.0 even with buttons. |
| Seconds tilting per minute | If near zero, players ignore tilt and it should be cut. |
| Drop timer swap rate (swaps / (drops + swaps)) | Tunes `drop_timer_s`. Aim for 2% to 10% for the median tester (section 4). The timer is the same in every variant, so this is read across all variants, not compared between them. A swap never gives a smaller piece (open question 20, closed), so waiting cannot make the game easier. If the facilitator saw testers let the timer run out on purpose to get a bigger piece, note it, but do not raise `drop_timer_s` for it. A puffer never swaps, so it adds drops and no swaps. |
| Free text themes | Confusion, motion discomfort, boredom. |

**Recommendation rule.** The designer recommends the single twist with the higher "Would play again" mean, unless its median game duration is outside 2 to 5 minutes or its "In control" mean is below 3.0. "Both" is recommended only if it beats each single twist on "Would play again" by at least 0.5. "None" is reported as the baseline. The Board decides.

## 9. Extras (M2 unless marked)

### Special pieces (M2)

A special piece replaces a normal drop with the chance below, rolled when the piece enters the queue. Specials show in the next-piece preview like any piece. At most one special in the queue at a time.

| Piece | Chance per drop | Radius | Behaviour |
| --- | --- | --- | --- |
| Buoy (M2; was "Bubble" until revision 2) | 4% (`buoy_chance`) | 6 | Dropped like any piece. On first contact with a piece of size 1 to 5, it clips onto that piece: the piece becomes buoyant (`buoy_gravity_scale` = -0.3) and rises to the surface, pushing through the pile, then bobs at the drop height. The player taps the buoy to release it and the piece falls from there, or it lets go on its own after `buoy_lifetime_s` = 8. On contact with a piece of size 6 or larger, or with the floor, the buoy lets go with no effect (it drops off and fades). Use: pull a small piece out of a bad spot and re-place it. Only the names and the wording changed from "Bubble"; the chance, radius, gravity scale and lifetime are the same numbers. |
| Pearl | 2% (`pearl_chance`) | 5 | Merges with the first piece it touches, of any size, producing the next size of that piece, with the normal score. Touching the floor or a wall first does nothing; the pearl then waits until a piece touches it. A pearl never merges with another pearl (they just touch). |
| Jellyfish | 3% (`jellyfish_chance`) | 8 | Sticks where it lands: on first contact it becomes a static body for `jellyfish_lifetime_s` = 12, then dissolves with a particle and no score. It does not merge. Use: a temporary shelf that can save a pile or block a gap. Jellyfish count for the loss rule like any piece. |

**Look of the Buoy (so it cannot be mistaken for a creature's bubble).** Every creature is drawn inside a translucent white bubble with a thin white rim and no dark outline (section 11; `docs/art/style-sheet.md` section 2a). The Buoy is the opposite: a solid, opaque, hard-looking object with the creature family's dark outline, in two flat colours (red and white horizontal bands, like a harbour buoy) with a small ring on top for the clip. It has no bubble: its drawn disc fills its own collider, so it is the only piece in the pool without a translucent shell. It is never see-through, never has a gloss arc, and it does not wobble like a bubble; it bobs rigidly. When it is clipped onto a piece, that piece keeps its own bubble and the Buoy sits against the outside of it. Exact palette and art are for `game-artist` and the style sheet; the two rules the art must keep are "opaque with a dark outline" and "no bubble". The tunables use the prefix `buoy_` everywhere, so a search for "bubble" finds only the creature bubble.

### Wave meter (M2)

A combo meter that, when full, clears the smallest pieces.

- A **combo** is a run of merges where each merge happens within `combo_window_s` = 1.5 s of the previous one. The combo level starts at 1 and rises by 1 per merge in the run.
- Each merge adds its combo level to the meter (`wave_meter_max` = 20 points). A merge outside the window adds 1 and resets the combo to 1.
- When the meter is full, a Wave button lights up next to it. The meter stays full until the player taps the button; it does not trigger on its own.
- Tapping it sweeps a wave across the pool from left to right over 0.8 s, removing every plankton and shrimp (`wave_clears_sizes` = [1, 2]) for `wave_score_per_piece` = 2 each, then resets the meter.
- The meter does not fill during the blue whale celebration.

### Rewarded-ad placement map (M2)

Rules that apply to every placement:
- An ad plays only after the player taps a button labelled with the ad icon, the word "Watch" and the reward. Nothing plays on its own, at game over or anywhere else.
- Declining (not tapping, or closing the dialog) costs nothing and does not block play.
- If no ad is available, the button is hidden. The game never shows a button that leads to nothing.
- Caps are per game and per calendar day on the device. When a cap is reached the button is hidden.
- A global cap: `ads_per_day_max` = 10 rewarded ads per day across all placements.
- In M1 the ad service is a stub whose "is ad available" answer is always false, so no button appears.

| Reward | Where the button appears | When it is offered | Cap per game | Cap per day | Reward detail |
| --- | --- | --- | --- | --- | --- |
| Revive | Game Over screen, next to "Play again" | Immediately at game over, as a button, no countdown and no auto-play | 1 | 5 | Removes every piece over the line plus the `revive_extra_pieces` = 5 smallest remaining pieces, then resumes the same game with the loss timer reset. |
| Extra moves | Game HUD, on the "Skip" slot when it is empty | Any time during play after the first skip token is used | 2 | 6 | Grants `extra_moves_tokens` = 3 Skip tokens. A Skip swaps the held piece for the next in the queue. Interpretation of "extra moves" is open question 7. |
| Free power-up | Pause screen and Game HUD power-up tray (when a slot is empty) | Any time during play | 1 | 3 | One random power-up from the M2 set (e.g. "Pop one piece", "Shrink one piece", "Wave now"). |
| Double coins | Game Over screen, under the coin total | After the coin total has finished counting up | 1 | 5 | Doubles the coins earned in that game. The base coins are awarded whether or not the player watches. |
| Daily chest | Main menu (M2 adds a title/menu screen) | Once per day, button visible while unclaimed | n/a | 1 | A fixed coin amount `daily_chest_coins` = 100 plus one random power-up. The chest is also openable without an ad for a smaller `daily_chest_free_coins` = 30 (open question 8). |

## 10. Screens (M1)

**Game.** Pool, limit line (or tide line with indicator), the waiting piece at the top centre with its drop timer ring, HUD: score (top-left), best score (top-left, smaller), Next preview (top-right), Pause button (top-right corner, outside the pool, at least 48 dp). Tilt buttons at the bottom corners in Buttons mode. There is no guide line. On launch the game goes straight to a new Game (no title screen in M1, open question 1).

**Drop timer ring.** `ui-designer` designs the look (SOU-118). What the ring must communicate, so that a player reads it at a glance with no text:
1. **How much time is left.** A ring drawn around the waiting piece, full when the piece appears and emptying smoothly and continuously at a constant rate to empty at `drop_timer_s`. Its filled share equals remaining time divided by `drop_timer_s`, so a half-full ring means 2.5 s. No digits.
2. **That time is nearly out.** In the last `drop_timer_warn_s` = 1.5 s the ring changes to a warning colour, and the waiting piece shakes (section 11). The warning must not depend on colour alone (the piece shake and, for example, a change of ring width or a pulse carry it too), and the warning colour must not be the red of the limit line, which means "the pile is too high". The two warnings can be on screen at the same time and must not be mistaken for each other.
3. **That it belongs to the waiting piece and not to Next.** The ring is centred on the waiting piece and sized from its radius plus a gap, so it reads the same for all five droppable sizes, including the puffer at the wall. It does not draw over the Next preview or the Pause button and never catches a touch.
4. **When there is no timer.** No ring during the cooldown (no waiting piece), none for the first three pieces of a game (opening sequence), none while the waiting piece is a puffer (it cannot be swapped, section 4, so there is nothing to warn about) and none when `drop_timer_enabled` is false. A new ring starts full each time a piece appears and after a swap.
5. **That it is paused when the game is.** In Pause, Settings and the celebration the ring stays on screen, frozen at its current fill, and does not run on. It is not hidden, so the player sees the time they have when they resume.
It is a view only. The game logic owns the remaining time and the view reads it.

**Pause.** Overlay on the frozen pool. Buttons: Resume, Restart, Settings, Recalibrate tilt (Tilt variant, Motion mode only). The physics, loss timer and tide stop while paused. Opening Settings from here returns to Pause.

**Game Over.** Final score, best score (with a "New best" badge when beaten), largest creature reached with its name, and the button "Play again". In M2 the Revive and Double coins ad buttons are added as described above. In M1 no ad button is shown.

**Settings.** Sound on/off, Music on/off, Haptics on/off, Tilt control: Motion / Buttons, Reset best score (with confirm). M1 developer section (removed or hidden before M2 release): Twist variant selector, Export playtest log, Show physics debug.

All buttons are at least 48 dp and reachable with the thumb of the holding hand; primary buttons sit in the lower half of the screen.

## 11. Feel (M1 minimum)

Pillar 2 needs these in M1, not later.

| Event | Feedback | Tunable |
| --- | --- | --- |
| Tap drop | The picture of the piece slides from the top centre to the tapped x over 0.08 s while the collider is already there and falling; sound `drop`, light haptic | `drop_snap_visual_s` |
| Drop timer warning (last 1.5 s) | Ring in the warning colour; the piece's picture shakes by 0.6 units sideways at 14 Hz (the collider and the drop position do not move); a soft tick, cue `timer_tick`, every 0.5 s from the start of the warning (3 ticks, at 1.5, 1.0 and 0.5 s left); no haptic. The tick is a different sound from the limit line's low pulse. Everything stops when the piece is dropped or swapped | `drop_timer_warn_s`, `drop_timer_shake_units`, `drop_timer_shake_hz`, `drop_timer_tick_s` |
| Drop timer swap | The old piece shrinks to 0 over 0.08 s and the new piece pops from 0 to 1.2 to 1.0 over 0.25 s (the merge timings), with a small ring of 6 bubbles (half of a merge's 12) so it reads as the game changing the piece and not as a merge; ring refills; sound cue `drop_swap` (a short "swoosh-pop", different from `merge`); haptic `haptic_swap_ms` = 25 ms, between the drop tick and the merge tick; no score pop, no screen shake | `drop_swap_particles`, `haptic_swap_ms` |
| Piece lands | Squash to (1.15, 0.85) and back over 0.15 s | `land_squash` |
| Merge | Both pieces shrink to 0 over 0.08 s; new piece pops from 0 to 1.2 to 1.0 over 0.25 s; ring of `merge_particles` = 12 bubbles; score pop text; pitch of the merge sound rises with size | `merge_pop_time` |
| Size 8 and above merge | Add a 0.2 s screen shake of 2 units | `big_merge_shake` |
| Blue whale clear | Celebration 1.2 s, full-screen wave sweep, all pieces pop in size order, long chord | `whale_clear_duration` |
| Over the line | Limit line flashes red, low pulse each 0.5 s | |
| Haptics | Light tick on drop (15 ms), short pulse on a drop timer swap (25 ms), medium on merge (40 ms), heavy on blue whale clear (120 ms) | `haptic_drop_ms`, `haptic_swap_ms`, `haptic_merge_ms`, `haptic_whale_ms` |

**Bubbles (art decision of 2026-12-03, `docs/art/style-sheet.md` section 2a).** Every piece is drawn inside its bubble, and the bubble is the collider: same circle, same radius as in section 3, nothing added to the physics. "Touching" in the merge rules therefore also reads on screen as two bubbles touching, and a pile never looks like it hangs in the water. For feel this means three things, none of which is a rule or a number: (1) the bubble may wobble briefly on impact, as a purely visual effect inside the existing "Piece lands" timing; it never changes the collider; (2) on a merge the two bubbles burst as part of the existing shrink and bubble ring, and the new piece's bubble pops in with the new creature, so no new effect or timing is needed; (3) in the blue whale clear and the Game Over sink, each piece's bubble bursts or sinks with its creature. The creature and its bubble are separate art layers so the engine can animate them independently. All of this is cosmetic and may be cut for performance without changing the game (open question 15).

## 12. Tunables file

All values marked as tunables in this document belong in one data file (for example `data/balance.json` or a Godot resource) that `AGENTS.md` designates as editable by the designer. Code must read values from it and must not duplicate them as literals.

**Added by revision 3** (group in `data/balance.json`; the numbers here and in the file are the same):

| Tunable | Group | Start value | Note |
| --- | --- | --- | --- |
| `drop_timer_enabled` | `drop` | true | false removes the ring, the warning and the swap. |
| `drop_timer_s` | `drop` | 5.0 | Seconds a waiting piece may wait. Reason in section 4. Playtest range 4 to 8. |
| `drop_timer_warn_s` | `drop` | 1.5 | Warning at the end of the timer. Must be less than `drop_timer_s`. |
| `drop_snap_visual_s` | `drop` | 0.08 | Cosmetic slide of the picture to the tapped x. No effect on play. |
| `drop_timer_shake_units` | `feel` | 0.6 | Sideways shake amplitude of the waiting piece's picture in the warning, in units. |
| `drop_timer_shake_hz` | `feel` | 14 | Shake frequency. |
| `drop_timer_tick_s` | `feel` | 0.5 | Interval of the `timer_tick` sound in the warning. |
| `drop_swap_particles` | `feel` | 6 | Bubbles in the swap ring. |
| `haptic_swap_ms` | `haptics` | 25 | Haptic pulse on a swap. |

**Two keys keep an old name or value on purpose.** `data/balance.json` is edited by the designer, and this task may only add keys, so nothing is renamed or deleted here.
- `guide_line_enabled` is set to **false**, not removed. Existing code that reads it keeps working. The programmer removes the guide line code in the implementing task; a later designer task then deletes the key.
- `drop_buffer_release` keeps its name and stays true. It now means "keep a tap that arrives during the cooldown" (section 4). The programmer may rename it in code only if the designer renames the key in the same change.

Scene and cue names for the programmer: sound cues `drop_swap` and `timer_tick` join the existing `drop`, `merge`, `pulse`, `whale_chord`, `tide_turn` and `game_over`. No other cue is needed.

## 13. Acceptance criteria for the M1 build (QA)

1. Tapping in the play area drops the waiting piece at the tap's x, straight down with zero initial velocity: a tap at the far left or far right of the screen puts the piece's edge `drop_wall_margin` = 1 unit from the wall, so it never leaves the pool; a tap at the centre drops it at the centre; the piece's x does not change before its first contact.
2. Two equal pieces that touch merge into the next size at their midpoint and award the score in the table; a plankton never scores on drop.
3. Only sizes 1 to 5 appear in the preview or as a held piece; over 500 drops the observed shares are within 5 points of the weights.
4. The first three pieces of every game are plankton, plankton, shrimp.
5. Creating a blue whale clears every piece from the pool and awards 500 plus 10 per piece.
6. A settled piece with its centre above the line for 2.0 s ends the game; a piece passing the line while falling does not; the line flashes from 0.5 s.
7. Tilt variant, Motion: tilting 20° or more slides pieces sideways; under 4° nothing moves; Buttons mode gives the same force without tilting.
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
17. **Controls never drop.** Tapping Pause, a tilt button (Buttons mode) or any button on Pause, Settings or Game Over does not change the drop count and drops no piece. Tapping in the HUD band above the pool drops no piece. Tapping beside the pool or below the floor drops a piece with x clamped to the wall margin.
18. **One finger.** With one finger down in the play area, a second finger that touches in the play area does not drop a piece. After both lift, the next touch drops. **Two thumbs (Buttons mode):** with a tilt button held, a tap elsewhere drops one piece at the tapped x while the tilt keeps applying; a finger that began on a tilt button and slides into the play area drops nothing and stays a tilt finger; with a tilt button held and one finger down in the play area, a third finger drops nothing; touching a second tilt button drops nothing.
19. **Input states.** Touches that start in Pause, Settings, the whale celebration, the Game Over sink or the Game Over screen drop nothing, and a finger that started in one of them and is still down on resume drops nothing.
20. **Cooldown tap.** A tap during the 0.6 s cooldown causes exactly one drop, at the tapped x, in the frame the next piece appears. Two taps in one cooldown cause one drop, at the second tap's x. A tap kept during the cooldown is discarded if Pause opens before the piece appears.

Drop timer (revision 3):

21. **Start.** The ring is full when a waiting piece appears and not before; it is not shown during the cooldown, and not for the first three pieces of a game. It first appears on the fourth waiting piece (unless that piece is a puffer: item 33).
22. **Ring.** The ring's filled share equals remaining time divided by `drop_timer_s`: half full at 2.5 s, empty at 5.0 s, emptying continuously (no steps).
23. **Warning.** For a piece that can swap (not a puffer, item 33), at 1.5 s remaining the ring turns to the warning colour and the piece shakes; three `timer_tick` sounds play at 1.5, 1.0 and 0.5 s remaining; the warning is not the limit line's red. Dropping the piece ends it at once, with no leftover shake or ring.
24. **Swap.** If a piece of size 1 to 4 is not dropped within 5.0 s it is replaced by a piece of a strictly larger size (up to 5), at the top centre; Next is unchanged; the ring refills; `drops`, the largest-creature value and the cooldown are unchanged; `drop_timer_swaps` rises by 1. The piece is never dropped by the game.
25. **Swap draw.** Over 500 forced swaps from each size 1 to 4, the new size is never equal to or smaller than the old size, and each observed share is within 5 points of its chance in the section 4 table (for example from a plankton: shrimp 40%, crab 28.6%, clownfish 20%, puffer 11.4%). From a clownfish, all 500 swaps give a puffer.
26. **Opening.** Waiting 20 s on each of the first three pieces swaps none of them; the first three pieces are plankton, plankton, shrimp.
27. **Freeze.** With 2.0 s remaining, open Pause and wait 10 s, then Resume: about 2.0 s remain (within one frame) and no swap happened. The same holds for Settings opened from Pause, an app background and resume, and the blue whale celebration. After Game Over the timer does not run. Restart resets the timer.
28. **Idle.** A player who never touches the screen sees a swap every 5.0 s and no drop until the waiting piece is a puffer, which takes at most 4 swaps from a plankton; sizes only rise, and once the puffer is waiting no further swap, ring or sound happens; the pile does not change.
29. **Same frame.** A tap in the frame the timer reaches zero drops the old piece and causes no swap.
30. **Swap feedback.** A swap plays the shrink and pop, the 6-bubble ring, cue `drop_swap` and the 25 ms haptic (when Haptics is on), and no score pop or screen shake. A tap during the swap animation drops the new piece at full size.
31. **Log.** Each logged game has a `drop_timer_swaps` column after drops; it equals the number of swaps in that game and the drops column does not include them.
32. **Tunables.** With `drop_timer_s` changed to 3.0 in the file the swap happens at 3.0 s; with `drop_timer_enabled` false there is no ring, no warning and no swap.
33. **Puffer does not swap.** A waiting puffer left alone for 30 s is never replaced: no swap animation, no `drop_swap` cue, no haptic, `drop_timer_swaps` unchanged, no ring, no warning shake and no `timer_tick`. Tapping drops it normally. When a smaller piece is swapped to a puffer, the swap plays its feedback (item 30) and the ring then disappears.
34. **Never smaller.** Over a forced run of 1000 swaps from every size 1 to 4, no swap produces a piece smaller than or equal to the one it replaces, in any variant.

## 14. Open questions

Deviations from the Board text are listed here, not changed silently.

1. **Title screen in M1?** The task lists Game, Game Over, Pause and Settings. This design launches straight into a game. M2 needs a menu for the daily chest; should M1 already have a minimal title screen?
2. **Size chain names.** Kept the Board's draft chain unchanged. "Puffer" as the largest droppable piece reads well; "shark" before "whale" is kept for size, though a real orca would fit between. No change proposed.
3. **Drop cancel.** Closed by revision 3 (2026-12-04). Tap to drop has no aim step, so there is nothing to cancel and no cancel gesture. The risk that replaces it is an accidental tap. The design reduces it with the HUD-band and control exclusions and the one-finger rule (section 4). If testers still drop pieces by accident, the next options are a minimum time between a touch-down and the previous drop, or a larger HUD band; neither is proposed now.
4. **Bad-luck protection.** None in M1. Consider "no size appears four times in a row" if testers complain about streaks.
5. **Tilt stamina.** The Board text says tilt slides the pieces; it does not limit it. The design ships tilt unlimited with a stamina option off. If playtest shows shaking the phone to solve everything, turn stamina on.
6. **Tilt and the held piece.** The held piece ignores tilt. Alternative: tilt also drifts the aim. Not proposed.
7. **"Extra moves" meaning.** In a drop game there are no moves to run out of. This design interprets the reward as Skip tokens (swap the held piece for the next). The alternative is "undo last drop". Board to confirm.
8. **Daily chest without an ad.** The design proposes the chest can also be opened for a smaller free amount so that no reward is ad-only. Board to confirm, since the Board text lists the daily chest only as a rewarded placement.
9. **Menu banner.** Left out per the Board. Nothing in this design depends on it.
10. **Combo counting for the wave meter.** Any merge fills the meter slowly, combos fill it fast. Alternative: combos only. Decide after M2 prototype.
11. **Loss grace during low tide.** The 2.0 s grace is the same at all tide heights. If low tide feels unfair, add `tide_low_grace_bonus_s` = 1.0.
12. **Food chain (M2+ idea, not chosen for M1).** An earlier Board idea: sometimes a large piece (for example the shark) eats a small neighbour. It was a candidate core mechanic and was not chosen; nothing in M1 depends on it, and this design adds no rule or tunable for it. With bubbles it can be shown as "the small piece's bubble pops" instead of any eating. Points to settle if it is ever prototyped: (a) the "cute, no violence" pillar (vision, target player): no biting, no blood, no death animation; the small creature is startled, its bubble pops and it swims off the screen unharmed; (b) pillar 1 (no hidden rules) and pillar 3 (decisions, not randomness): a random eat would be randomness, so it would need to be telegraphed (the big piece's eyes turn to the target for a moment) or deterministic, for example "a piece three sizes smaller touching a shark or larger for 1 s"; (c) it would be a second way to remove pieces next to the wave meter and the blue whale clear, so it needs a score and balance review; (d) today a touch between different sizes does nothing, so it adds a new contact rule that QA must test. Board to decide whether it stays an idea, becomes a special piece or a twist for M2, or is dropped.
13. **Name and look of the Buoy.** "Buoy" is proposed for the renamed special piece because it is a solid, striped object that cannot be read as a bubble, and it describes the job: it floats a piece to the top. The word may be hard for young or non-native players; the alternative is "Float". Board to confirm the name; `game-artist` to confirm the look rules in section 9 against the style sheet palette. No behaviour change is proposed, so the numbers stay as in the old Bubble row.
14. **Loss line and bubbles.** The loss rule (section 5) uses the piece centre, but the player now sees the bubble. A bubble whose top edge is above the line but whose centre is below it can sit there with no timer running, and the player may read that as "the line does not count". In M1 the rule is unchanged. If testers report this, consider using the bubble's top edge (centre plus radius) for the loss rule, with a matching change to `limit_line_height`; that would change M1 numbers, so it is not proposed now.
15. **Cost of bubbles.** Each piece is now three drawn layers (bubble back, creature, bubble front) plus an optional wobble. Acceptance criterion 14 (60 fps with 80 pieces on a mid-range 2022 phone) must still hold with them. If it does not, drop the wobble first, then the separate layers (one pre-composed sprite per piece), and keep the bubble itself, since it carries the art decision.
16. **Drop timer and pillar 3 (randomness).** Pillar 3 says the twist must create decisions, not randomness, and the swap picks a random size. The drop timer is not a twist, and the swap is fully telegraphed (a ring, then a warning in the last 1.5 s) and avoidable by tapping, which is the standard open question 12(b) sets for a random event. Director to confirm that this reading of the pillar is acceptable. If not, the fallback is a swap to the next-larger or next-smaller size, which is a rule instead of a draw.
17. **Two thumbs in Buttons mode.** Closed by the Board on 2026-12-04: allowed. A finger that began on a tilt button is not counted when counting fingers, so the player can hold a tilt button with one thumb and tap to drop with the other. Any other second finger is still ignored. See section 4 ("One finger"), section 6 ("Button fallback") and acceptance item 18. Note: tap to drop still needs one thumb only; the second thumb is optional and only for tilting.
18. **M2: tapping the Buoy.** Section 9 says the player taps the Buoy to release the piece. With tap to drop, a tap anywhere drops the waiting piece. Before M2, decide that a touch that starts on a Buoy is consumed by it and drops nothing (the same rule as for controls). M1 has no Buoy, so nothing changes now.
19. **Accessibility of the timer. Board: decide before M2.** (Board, 2026-12-04: M1 keeps the timer on for everyone; it is a data-file tunable only.) A countdown can exclude players who need more time. M1 has the timer as a data-file tunable only. For release, consider a Settings option "Drop timer: On / Long / Off". Board to decide before M2; it would also need a decision on whether the score or the leaderboard (M3) separates the modes.
20. **Waiting as a free re-roll.** Closed by the Board on 2026-12-04: option (a), "never smaller", in M1 now. The Board wants the timer to raise the difficulty, so waiting must never help. A swap draws only from sizes larger than the waiting piece, with the section 4 weights renormalised over those sizes, and the puffer (size 5, no larger droppable size) does not swap: its timer restarts with no swap and no cue, and the ring is not shown for it. See section 4 ("Drop timer", steps 1, 2 and 5) and acceptance items 24, 25, 28, 33 and 34. The earlier concern (re-rolling lowers difficulty, lengthens games, devalues the M2 Skip token) no longer applies to the swap. What remains to watch in the playtest: whether testers wait on purpose to get a bigger piece, and whether a size 1 to 4 piece that climbs to a puffer feels unfair. Proposal for the Board, not written into the rules: for a puffer, a swap to a size 6 is the only other rule that keeps "never smaller"; it is not proposed because the pool never gives size 6.
