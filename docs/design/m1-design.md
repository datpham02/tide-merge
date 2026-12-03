# Tide Merge: M1 design (first playable)

Status: draft for Director review. Follows the Board decisions of 2026-12-03 (SOU-105) and `docs/vision.md`. Revision 2 (2026-12-03, SOU-114): wording only for the creature bubble (section 11), the M2 special piece "Bubble" renamed "Buoy" (section 9), and open questions 12 to 15 added. No M1 rule, number or tunable changed.
Every number in this document is a starting value and is expected to change after the M1 playtest. All tunables should live in one data file that the designer can edit (see "Tunables file").

## 1. M1 scope

In M1:
- Core loop: aim, drop, merge, score, lose.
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
| `drop_height` | 160 units | Centre of the held piece above the floor. |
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

- **Aim.** Touch and drag anywhere on the screen. The held piece follows the finger's x, clamped so the piece stays `drop_wall_margin` = 1 unit inside the walls. The finger's y is ignored. The piece does not move from a tap without a drag.
- **Release.** Lifting the finger drops the piece straight down from its current x with zero initial velocity. There is no cancel in M1 (open question 3).
- **Guide line.** While dragging, a dashed vertical line from the held piece to the pile shows where the piece will fall. `guide_line_enabled` = true.
- **Cooldown.** The next piece appears when the dropped piece has made its first contact with anything, or after `drop_cooldown_max` = 0.6 s, whichever is first. The player can start dragging during the cooldown; the piece just does not appear until it ends.
- **Next-piece preview.** The HUD shows one piece ahead ("Next"). The queue is two deep: current held piece and one preview.
- **Which sizes drop.** Sizes 1 to 5 only, drawn independently with the weights below. No bad-luck protection in M1 (open question 4).

| Size | Weight |
| --- | --- |
| 1 Plankton | 30 |
| 2 Shrimp | 28 |
| 3 Crab | 20 |
| 4 Clownfish | 14 |
| 5 Puffer | 8 |

- **First drop.** The first three pieces of a game are always sizes 1, 1, 2 (tunable `opening_sequence`), so the first merge is on screen within seconds.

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

**Button fallback.** Settings has "Tilt control: Motion / Buttons". With Buttons, two large translucent arrow buttons sit at the bottom-left and bottom-right of the screen, outside the pool. Holding one applies the maximum lateral force (`tilt_max_lateral_g`) in that direction; releasing it stops. Dragging to aim still works above the buttons. Buttons are also the default on devices without an accelerometer.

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

**Logging.** Each game appends one line to `user://playtest_log.csv`: date-time, variant, tilt control mode, game duration in seconds, score, largest creature reached, merges, drops, seconds spent tilting beyond the deadzone, number of blue whale clears, how the game ended (loss, quit). The file is exported by the tester with the share sheet (M1 settings has "Export log"). No analytics SDK in M1.

**Protocol.**
- 6 to 10 testers who play casual mobile games. Each tester plays all four variants.
- Order is counterbalanced (Latin square over the four variants) so order effects do not favour one twist.
- Each variant: at least 3 games or 10 minutes, whichever is longer.
- After each variant, the tester answers on a 1 to 5 scale: "I understood what the twist did", "I felt in control", "I enjoyed it", "I would play this again". Plus one free-text line.
- The facilitator notes whether the tester tilted on purpose (Tilt), and whether they waited for high tide on purpose (Tide).

**Decision inputs (reported to the Board).**

| Measure | What it tells us |
| --- | --- |
| Median game duration per variant | Must land in 2 to 5 minutes. Tilt may lengthen games by rescuing piles; Tide may shorten them. |
| Largest creature reached (median) | Whether the twist helps the chain progress. |
| "Would play again" and "Enjoyed" means | The main preference signal. |
| "In control" mean | Tilt fails if below 3.0 even with buttons. |
| Seconds tilting per minute | If near zero, players ignore tilt and it should be cut. |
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

**Game.** Pool, limit line (or tide line with indicator), held piece, guide line, HUD: score (top-left), best score (top-left, smaller), Next preview (top-right), Pause button (top-right corner, outside the pool, at least 48 dp). Tilt buttons at the bottom corners in Buttons mode. On launch the game goes straight to a new Game (no title screen in M1, open question 1).

**Pause.** Overlay on the frozen pool. Buttons: Resume, Restart, Settings, Recalibrate tilt (Tilt variant, Motion mode only). The physics, loss timer and tide stop while paused. Opening Settings from here returns to Pause.

**Game Over.** Final score, best score (with a "New best" badge when beaten), largest creature reached with its name, and the button "Play again". In M2 the Revive and Double coins ad buttons are added as described above. In M1 no ad button is shown.

**Settings.** Sound on/off, Music on/off, Haptics on/off, Tilt control: Motion / Buttons, Reset best score (with confirm). M1 developer section (removed or hidden before M2 release): Twist variant selector, Export playtest log, Show physics debug.

All buttons are at least 48 dp and reachable with the thumb of the holding hand; primary buttons sit in the lower half of the screen.

## 11. Feel (M1 minimum)

Pillar 2 needs these in M1, not later.

| Event | Feedback | Tunable |
| --- | --- | --- |
| Piece lands | Squash to (1.15, 0.85) and back over 0.15 s | `land_squash` |
| Merge | Both pieces shrink to 0 over 0.08 s; new piece pops from 0 to 1.2 to 1.0 over 0.25 s; ring of `merge_particles` = 12 bubbles; score pop text; pitch of the merge sound rises with size | `merge_pop_time` |
| Size 8 and above merge | Add a 0.2 s screen shake of 2 units | `big_merge_shake` |
| Blue whale clear | Celebration 1.2 s, full-screen wave sweep, all pieces pop in size order, long chord | `whale_clear_duration` |
| Over the line | Limit line flashes red, low pulse each 0.5 s | |
| Haptics | Light tick on drop, medium on merge, heavy on blue whale clear | |

**Bubbles (art decision of 2026-12-03, `docs/art/style-sheet.md` section 2a).** Every piece is drawn inside its bubble, and the bubble is the collider: same circle, same radius as in section 3, nothing added to the physics. "Touching" in the merge rules therefore also reads on screen as two bubbles touching, and a pile never looks like it hangs in the water. For feel this means three things, none of which is a rule or a number: (1) the bubble may wobble briefly on impact, as a purely visual effect inside the existing "Piece lands" timing; it never changes the collider; (2) on a merge the two bubbles burst as part of the existing shrink and bubble ring, and the new piece's bubble pops in with the new creature, so no new effect or timing is needed; (3) in the blue whale clear and the Game Over sink, each piece's bubble bursts or sinks with its creature. The creature and its bubble are separate art layers so the engine can animate them independently. All of this is cosmetic and may be cut for performance without changing the game (open question 15).

## 12. Tunables file

All values marked as tunables in this document belong in one data file (for example `data/balance.json` or a Godot resource) that `AGENTS.md` designates as editable by the designer. Code must read values from it and must not duplicate them as literals.

## 13. Acceptance criteria for the M1 build (QA)

1. Dragging anywhere moves the held piece horizontally; it never leaves the walls; releasing drops it straight down.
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

## 14. Open questions

Deviations from the Board text are listed here, not changed silently.

1. **Title screen in M1?** The task lists Game, Game Over, Pause and Settings. This design launches straight into a game. M2 needs a menu for the daily chest; should M1 already have a minimal title screen?
2. **Size chain names.** Kept the Board's draft chain unchanged. "Puffer" as the largest droppable piece reads well; "shark" before "whale" is kept for size, though a real orca would fit between. No change proposed.
3. **Drop cancel.** No cancel gesture in M1. If testers release by accident, add "drag up past the drop height to cancel".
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
