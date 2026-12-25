# Tide Merge: M2 design (coins, power-ups, Ocean Book, special pieces, wave meter)

Status: draft for `director` review, then Board approval. Task SOU-132 (2026-12-05). Follows the Board decision of 2026-12-05 and `docs/vision.md`. Owner: `game-designer`.

**What this file is.** The one design reference for the M2 features the Board chose on 2026-12-05: **coins, power-ups, the Ocean Book, special pieces and the wave meter**. The programmer, UI and art Tasks are written from it (section 15). The numbers are starting values and are expected to change after the playtest, like the M1 numbers.

**What it overrides.** `docs/design/m1-design.md` is not edited by this Task. Where this file differs from it, **this file wins** for the items below, and the M1 file is brought in line by a later wording-only Task (section 15, task M2-02):
- Section 9 of M1 ("Special pieces", "Wave meter"): replaced by sections 5 and 6 here. The wave meter numbers are **unchanged except `wave_meter_max`, 20 to 40** (Board decision 2026-12-05, section 6.1); the Buoy is corrected (section 5.1).
- M1 acceptance item 36 (menu contents): replaced by AC-48 (section 13). The menu now also shows the Shop, Ocean Book and Settings buttons (no coin balance: Board decision 2026-12-06: no coin balance on the menu).
- M1 open question 18 (tapping the Buoy): closed by section 5.1 (there is no tap on the Buoy any more).
- M1 acceptance item 3 (drop shares over 500 drops): holds for the normal pieces; with specials on, measure it over the non-special draws or with `specials_enabled` false.
- **The drop timer is off in M2** (M1 revision 6, Board decision 2026-12-05, SOU-141): `drop_timer_enabled` is false, so an M2 game has no ring, no warning and no auto-drop. Every line below about the timer is conditional: it describes what happens **when the timer is on**, which only an M3 level that turns it on (M1 section 4.1) or a QA setting does. M2 has no selectable Hard mode.
- M1 acceptance item 17 ("Tapping beside the pool or below the floor drops a piece"): narrowed. A touch that starts on a tray slot or on the hint pill drops nothing (8.2, AC-50). Every other tap beside the pool or below the floor still drops.
- The M1 rewarded-ad placement map: **unchanged and still a stub** (section 1). One placement text changes: Revive in the M1 section 9 table sits "next to Play again"; it is now "its own row above Play again" (section 1). It is still a stub and draws nothing. **(Replaced by the M4 map: see "M4 overrides" below.)**

**M3 overrides (M3, Board 2026-12-06, `docs/design/m3-design.md`, wording-only Task SOU-157).** Where `docs/design/m3-design.md` differs from this file, **it wins**. The places it changes:
- **The drop timer (the bullet above).** An M3 level turns the timer on in **tiers 5 and 6** only (m3-design 3.4). The normal (endless) game and every endless game after M3 have no timer.
- **Settings (section 10.3): the Twist variant selector.** Removed from release builds; kept in debug builds for the endless game only. The endless game is always the plain game (variant None) in a release build (m3-design 6.3). "Every feature works with every twist variant" below is therefore checked in debug builds.
- **Main menu (section 8.1).** One button is added, **Levels**, in the band reserved for the daily chest; Play and the row do not move (m3-design 7.1).
- **Game Over (section 8.6) and Pause.** In **level mode only**, Game Over becomes the level win and level fail overlays and Pause gets a **Levels** button in place of Home. Endless Game Over and Pause are unchanged (m3-design 7.8, 7.9).
- **`progress.cfg` (section 10.1).** `version` becomes 2 and the file gets new sections; old files load unchanged (m3-design 9).
- **Coins from levels.** The M2 rule "coins are earned only by playing" holds. Levels pay coins by their own rules (first clear, first star, first tier; m3-design 2.6), never for waiting and never for ads; the M2 formula of 2.1 is not used in levels.

**Wording brought in line with the Board decisions taken while M3 was built (Board 2026-12-06, wording-only Task SOU-169).** The build already follows them; no rule or number beyond them changes. Where an older line below still describes the old behaviour, **this list wins**:
- **No tilt buttons (Board 2026-12-06).** Tilt is phone motion only; there is no "Buttons mode" and no tilt finger (m3-design 4.6, 6.3). Changed: 3.1 (the tray note), 3.3 item 7, 7.2 (Tilt row), 8.2 (the two rows that name the tilt buttons), AC-15 and AC-49.
- **The Ocean Book toast (Board 2026-12-06).** It is no longer in the top-centre slot. It appears at the **centre of the screen** and floats up about 200 px while fading, about 1.2 s in all, in the endless game and in levels; with Reduce Motion it is a plain fade in the centre. The hint pill keeps the top-centre slot. Changed: 4.4, 8.2 (the pill and toast row), 9.1, 11 (`book_toast_s`), AC-25 and AC-49.
- **The wave sweep (Board 2026-12-06, SOU-154).** 6.2 already says it: the sweep does not lock input, it shows one score pop with the total at the end, and a piece dropped behind the front stays. Marked there. The tunable `wave_sweep_time_s` is renamed **`wave_sweep_s`** to match `data/balance.json` and the code (QA report `docs/qa/m2-acceptance.md`, observation O1); the value 0.8 is unchanged.
- **Main menu (8.1, AC-48).** No coin balance on the menu (Board 2026-12-06, already recorded). The **Levels** button sits above Play (m3-design 7.1; AC-48 reads "Levels, Play, row" since M3).

**M4 overrides (M4, Board 2026-12-07, `docs/design/m4-design.md`, wording-only Task SOU-176).** The Board approved the M4 design on 2026-12-07 (all decisions D1 to D20 as recommended). Where `docs/design/m4-design.md` differs from this file, **it wins**. The places it changes (each is also marked where it stands):
- **Ads (section 1 "Not in", the rule below, AC-51).** The "no ads of any kind" rule of this round ends with M4. Rewarded ads exist in M4 through AdMob and the `AdService` interface (m4-design 6): every ad is behind a "Watch" button the player taps, with the ad icon and the reward; none appears by itself; no button is drawn when no ad is loaded. Placements: **Revive** (endless Game Over and level fail "Pile too high"), **+5 drops** (level fail "Out of drops") and the **daily chest** of 40 coins in the Shop (m4-design 6.2). **Extra moves / Skip tokens, the Free power-up and Double coins are cut** (m4-design 6.2, decision D8). No in-app purchase and no real-money price: unchanged.
- **Coins (the rule below).** "Coins are earned only by playing" keeps one exception: the daily chest, a fixed 40 coins once a day with an ad, sized in m4-design 7. There is still no free daily gift and no coin pack. The first-time rewards of M2 4.3 and the formula of 2.1 are unchanged; a revived endless game pays the formula on its final score minus the coins already paid (m4-design 6.4).
- **Main menu (8.1, AC-48).** The row of three becomes a **row of four: Shop, Book, Aquarium, Settings**, each 220 × 140 px with 24 px gaps (m4-design 3.2). A leaderboard button may sit beside the best score where the leaderboard is available (m4-design 5.4). The daily chest is **not** on the menu: it is a strip in the Shop (m4-design 6.7), so the band stays as M3 left it.
- **Game Over (8.6).** Gets its **Revive row** above Play again when the rules of m4-design 6.4 allow it. Double coins is cut and has no place under the coin total.
- **Cosmetics and the leaderboard (section 1 "Not in").** My Aquarium and the Google Play Games leaderboard are built in M4 (m4-design 2 and 5).

**Rules for this round (Board, 2026-12-05).**
- **No ads and no in-app purchases.** Every ad placement of M1 section 9 (Revive, Extra moves, Free power-up, Double coins, Daily chest) stays a stub: no button, no empty slot, no "coming soon". The ad-service interface is not in this round. **(M2 round only. Ads are built in M4 on the map of m4-design 6.2; in-app purchases stay out. M4, Board 2026-12-07.)**
- **Coins are earned only by playing.** No coin pack, no timer that gives coins, no daily gift, no "watch for coins". The daily chest (including the free 30-coin version of M1 section 9) is **not** part of this round, because it is a coin source that is not play. **(M2 round only. M4 adds the daily chest of 40 coins in the Shop, with an ad and no free version; M4, Board 2026-12-07.)**
- **No energy, no lives, no gacha** (`docs/vision.md`, "What the game is not"). Power-ups are bought at a fixed, visible price; nothing is random.
- **One thumb.** Every new control sits in the lower half of the screen or at the top-centre read-only slot, and every use is one tap or two taps.
- **Every feature works with every twist variant** (None, Tilt, Tide, Both). Section 7 lists the interaction per variant.

**Pillar check.** Pillar 1 (instantly readable): the tray shows what you own and the wave meter at a glance, and the only mode (armed) is visible and times out. Pillar 2: each new effect has its own splash and sound (section 9). Pillar 3: no new randomness is added to the twist; the specials are the only random pieces and are telegraphed in Next. Pillar 4 ("never sells anything"): the shop sells only for coins earned by playing, never for money. `director` to confirm that reading (section 16, decision 9).

---

## 1. Scope of this round

In: coins (2), power-ups and the Shop (3), the Ocean Book (4), special pieces (5), the wave meter (6), the screens (8), feel and sound (9), one local save (10), tunables (11).

Not in: ads of any kind, the ad-service interface, Revive, Extra moves / Skip tokens, Double coins, the daily chest, real-money purchases, cosmetics, the leaderboard, level mode. Their M1 placements stay as written and must not move any button added here (Game Over: Revive would go above Play again as its own row, so Play again keeps its place). **(M4, Board 2026-12-07: ads, Revive, the daily chest, the cosmetics and the leaderboard are built in M4; Extra moves / Skip tokens and Double coins are cut. See "M4 overrides" above and `docs/design/m4-design.md`.)**

---

## 2. Coins

### 2.1 What a game gives

```
coins = floor(score / coins_score_divisor)
      + coins_creature_bonus[largest_size]
      + coins_per_whale_clear * blue_whale_clears
```

- `score` is the score of the game at the moment it ends (the HUD number, wave points included, whale bonus included once it has been added).
- `largest_size` is the largest creature reached in the game (1 to 11, the value Game Over already shows as "largest creature").
- Starting values: `coins_score_divisor` = 40, `coins_creature_bonus` = [0, 0, 1, 2, 3, 5, 8, 12, 18, 25, 40] (entry *n* is the bonus for largest size *n*, plankton first), `coins_per_whale_clear` = 15.
- **No flat bonus and no minimum.** A game that scores under 40 and stops at a shrimp gives 0. Reason: a floor would make "start, drop ten pieces, quit" a coin farm that pays as much per minute as a real game.
- Result is an integer, never negative. The balance is capped at `coins_max` = 99999 (shown with 5 digits); coins above the cap are lost, with no message.

### 2.2 Worked examples

The scores below are **designer estimates, not measurements** (no M2 data exists; the M1 playtest log has `score`, `largest creature`, `merges`, `drops`, `duration` for the real medians, see 2.6). They come from the M1 score table: a typical 2 to 5 minute game of about 100 drops brings roughly 400 plankton-equivalents of mass into the pool (the mean drop is 4.06 of them) and ends on an octopus or a dolphin.

| Game | Score | Largest | Whale clears | From score | Creature bonus | Whale | **Coins** |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Short (about 45 s, 25 drops, ends early) | 180 | 5 Puffer | 0 | 4 | 3 | 0 | **7** |
| Typical (about 3.5 min, 100 drops) | 1,200 | 7 Octopus | 0 | 30 | 8 | 0 | **38** |
| Great (about 5 min, one blue whale clear) | 4,500 | 11 Blue whale | 1 | 112 | 40 | 15 | **167** |

Check of the whale line: one clear adds 500 + 10 per piece (about 30 pieces) = about 800 score = 20 coins, plus 15 plus the size 11 bonus 40 = about 75 coins from the clear itself. It is the best moment of the game and pays like it, but it is not a jackpot: a typical game's 38 coins is half of it.

### 2.3 When coins are added

| Event | When the coins are added to the balance and saved |
| --- | --- |
| Game lost | At the start of the Game Over sink (the same moment `game_over` starts), in one save. The count-up on the Game Over screen (9.1) is only a picture of a balance that is already saved. |
| Game abandoned: Restart, or Home from Pause | At that moment, from the score and the largest creature of that moment (a blue whale clear whose bonus is not yet added counts as not happened). Same rule as the best score ("an abandoned game counts", M1 section 10). |
| App killed or sent to the background mid-game | **Nothing** (M1 has no saved game; the coins of a game that never ends are not paid). The best score is still saved on background; the coins are not. |
| Ocean Book first unlock | Immediately, at the moment the entry unlocks, in the same save write as the unlock flag (section 4.3). |
| Buying a power-up | Subtracted at the moment of the tap, saved at once (section 3.6). |

No coin is added while the game is paused, on the menu, or by a power-up.

### 2.4 Where the balance is shown

| Place | Shown? | How |
| --- | --- | --- |
| Main menu | **No** *(replaced: Yes, `home-revamp/home-design.md` 5, Board 2026-12-17)* | Board decision 2026-12-06: no coin balance on the menu. The balance is seen in the Shop (while buying) and on Game Over (coins earned). |
| Shop | Yes | The same pill at the top right (8.3). |
| Game Over | Yes | "+N coins" with a count-up, and the new total under it (9.1). |
| Game HUD | **No** | The HUD is full (Pause, Best, Score, Next) and the balance cannot change during a game except by a book unlock, which has its own toast (4.4). A number that never moves in play is noise. Pillar 1. |
| Pause | No | No shop in Pause (3.6). |
| Ocean Book | No | Not related. The book shows unlock coins on the toast and on Game Over only. |

Numbers in the pill and the Shop use the full form with the thin grouping (`UiFormat.score`, for example `1 240`), at most 6 characters because of the 99999 cap.

### 2.5 How coins are saved

`user://progress.cfg`, section 10. The balance is the integer `coins/balance`. A write happens at each event of 2.3. Nothing is derived from a log. Reset best score does **not** touch it (section 10.3).

### 2.6 Economy check: games needed to afford one power-up

Prices (3.2): Pop 90, Shrink 60, Wave now 45.

| Player | Coins per game | Games to afford Wave now (45) | Shrink (60) | Pop (90) |
| --- | --- | --- | --- | --- |
| Short games only | 7 | 7 | 9 | 13 |
| **Typical** | **38** | **2** (1.2) | **2** (1.6) | **3** (2.4) |
| Great game | 167 | 1 | 1 | 1 (and 77 left over) |

Plus a one-time **Ocean Book** income of up to 328 coins over a lifetime (section 4.3), most of it for the big creatures, so a new player's first typical game (unlocks 1 to 7 = 2+3+5+8+12+18+25 = 73 coins) adds about 2 games' worth once.

Reading it: a typical player buys about one power-up every 2 to 3 games (7 to 10 minutes), which is the intended rhythm: power-ups are a treat, not the way to play. A player who only has short games waits 7 to 13 games, which is slow, but the player starts with one of each (3.5) so the feature is learned in the first game, and the better the player gets the faster it pays.

**No coin loop.** One power-up use extends a game by about 20 to 40 seconds, which at the typical rate is 5 to 10 coins, against a price of 45 to 90. Using power-ups always costs more coins than it earns, so there is no farm.

**Recalibration after the playtest** (the log has the medians). Set `coins_score_divisor` = round(median score / 30), so the median game gives about 30 coins from score plus about 8 from the creature, and re-read the table above. If the median game gives under 25 or over 55 coins in total, change the divisor first and the prices second.

---

## 3. Power-ups

### 3.1 The M2 set

| Power-up | Price | In one line |
| --- | --- | --- |
| **Pop** | 90 | Remove one piece you tap. |
| **Shrink** | 60 | Make one piece you tap one size smaller. |
| **Wave now** | 45 | Sweep the wave now, without waiting for the meter. |

**Added or cut, with reasons.**
- **Kept the three of the brief.** They answer the three ways a pile goes wrong: a piece in the way (Pop), a piece one size too big to merge (Shrink), too many small pieces (Wave now).
- **Cut: Swap the waiting piece with Next / Skip token.** It is a free re-roll, which the Board refused in M1 (open question 20: waiting must never make the game easier), and it devalues the drop timer. It also belongs to the "Extra moves" ad placement, which is out of this round.
- **Cut: freeze the drop timer, calm the tide, steady the tilt.** Each helps only one twist variant, and the first one removes the pressure the Board wants. Power-ups must work in every variant.
- **Cut: Revive.** It is an ad placement (stub). **(M4, Board 2026-12-07: Revive is built in M4 as an ad placement, not a power-up: m4-design 6.4. It is still not in the tray or the Shop.)**
- **No fourth power-up.** Three slots fit the fan (8.2; the tilt buttons the old tray sat between are removed, Board 2026-12-06) at the touch minimum. A fourth would need a second row or smaller slots.

### 3.2 Effects and exact rules

**Targets.** A *pool piece* is a creature (size 1 to 11) or a special (Pearl, Jellyfish) that is in the pool. These are **not** pool pieces and can never be targeted: the waiting piece, the Next piece, a Buoy, a piece being lifted by a Buoy, a piece in its merge shrink (`merge_shrink_time`), a piece that is already being removed.

| | Pop | Shrink | Wave now |
| --- | --- | --- | --- |
| Valid targets | Creatures of size 1 to `powerup_max_target_size` = 9, a Pearl, a Jellyfish | Creatures of size `shrink_min_size` = 2 to 9 | none (no target) |
| Never | **Size 10 (whale) and size 11 (blue whale)**, any special except Pearl and Jellyfish, the waiting piece | Size 1 (nothing smaller), size 10 and 11, any special | n/a |
| Effect | The piece shrinks to 0 over 0.08 s with the merge bubble ring (`merge_particles` = 12). No score, no merge, no combo, no coins, no book count. | The piece becomes size *s* − 1 **at the same centre and with the same velocity**: its picture scales from the old to the new radius over 0.25 s, with the swap ring (`drop_swap_particles` = 6); the collider takes the new radius at once. No score, no coins, no book count, and it never unlocks an entry, by rule (a player can be dealt a puffer, size 5, before ever making a clownfish, size 4, so size *s* − 1 may not have been reached yet; the entry still waits for a real merge or a drop of that size, see 4.3). | The wave of 6.3 with the meter's numbers: removes every piece of size `wave_clears_sizes` = [1, 2] as the front passes, 2 points each. |
| Meter | No effect | No effect | **Does not fill, reset or change the meter or the combo** |

Why the whale and the blue whale are never targets: they are the player's near-goal and the goal. A Pop on a whale would erase minutes of play for a rescue the player should make with a smaller piece. The blue whale is also never in the pool outside the 1.2 s celebration, in which input is locked, so the rule costs nothing.

**Shrink and merges.** A shrunk piece is a normal piece of its new size. If it touches a piece of that new size (now or on any later physics step), they merge with every normal rule: score, combo, wave meter, coins, book. This is the point of Shrink: turn the turtle beside a puffer into a puffer. Shrink does **not** restart `drop_exempt_time`: the piece keeps its old drop age, so a shrunk piece that is over the line still counts for the loss rule.

**When a power-up cannot be used (the tray slot is greyed and a tap does nothing, and nothing is spent):**
- Pause, Settings, the menu, Shop, the Ocean Book, Game Over (the sink and the screen).
- The **blue whale celebration** (1.2 s, input locked, section 3 of M1). An armed slot is cancelled when it starts (no cost).
- The wave sweep itself, for the Wave slot only (so the wave cannot be re-fired during its 0.8 s).

Power-ups **do** work from the first frame of a game, including the opening sequence, and during the cooldown and the drop timer warning.

### 3.3 One-thumb use: arm, then tap

The tray (section 8.2) has three slots at the bottom centre, left to right **Pop, Shrink, Wave**. A slot shows its icon and the number owned (`×2`), and is dimmed with `×0` when empty.

**Pop and Shrink: tap the slot, then tap the piece.**
1. Tap the slot: it is **armed**. The slot lifts 12 px with a gold outline, every valid target pulses a soft white ring (scale 1.00 to 1.08 over 0.6 s), and the top-centre hint pill shows "Tap a piece". Cue `ui_tap`.
2. Tap a valid piece (the touch-down decides, like a drop): the effect happens at once, one item is used (saved at once), the armed state ends. The tap drops nothing.
3. **Cancel**: tap the armed slot again, or tap **empty water** (a touch-down that is not on a valid piece, a control or an invalid piece), or Android Back, or Pause, or the 8 s timeout. Nothing is spent. A tap on empty water that cancels drops **no** piece (it was the cancel).
4. A tap on a piece that is **not** a valid target (a plankton for Shrink, a whale) shakes that piece for 0.15 s, keeps the slot armed and spends nothing.
5. Tapping the other slot while armed moves the armed state to it.
6. Target picking: the touch point selects the valid piece whose bubble contains it; if none, the valid piece whose bubble edge is nearest within `powerup_target_slop_units` = 2 units (20 px); bubbles do not overlap, so the choice is unique except at a tie, where the smaller piece wins. A piece whose centre lies under a tray slot cannot be picked by touch (the slot takes the touch); the bottom 11 units of the pool are the least needed.
7. **One finger (M1 section 4).** Only one finger arms or picks; a second finger is ignored. There are no tilt buttons and so no tilt finger (Board 2026-12-06): every finger counts.
8. **Arming is not a drop.** It does not start the cooldown, does not count as a drop, and a tap kept during the cooldown (M1 section 4) is **discarded** when a slot is armed. **When the drop timer is on (M3 levels; it is off in M2, M1 section 4),** it keeps running while armed: arming is not a free pause, or the timer would be useless (a player could stand in the armed state for ever). If the timer runs out while a slot is armed, the waiting piece is auto-dropped at the pool centre as usual (M1 section 4, revision 6); the slot stays armed, its 8 s timeout is not changed, and the auto-drop's cooldown starts normally. In M2 there is no timer, so there is nothing to keep running.

**Wave slot.** The Wave slot has the meter ring (6.4). One slot, two sources:
- **Meter full** (the ring is full and glowing): **one tap** sweeps the wave, free. Owned Wave-nows are not used and the meter resets.
- **Meter not full and Wave-nows owned (×1 or more)**: tap to arm (hint pill "Tap again for wave"), tap the slot **again** to sweep; one Wave now is used and the meter is untouched. Cancel as above (taps elsewhere in the pool cancel it and drop nothing). Two taps because a single tap near the bottom centre is a place a thumb lands by habit, and this one costs coins.
- **Meter not full and ×0**: the slot shakes and nothing else happens.
- **Nothing to sweep** (no piece of size 1 or 2 in the pool when the sweep would start): the slot shakes with no sound, the meter and the count stay as they are, nothing is spent. (An empty sweep is never a waste.)

### 3.4 Limits

| Limit | Value | Reason |
| --- | --- | --- |
| Held | `powerup_max_held` = 3 of each kind (9 in all) | A cap that the Shop shows as "Owned 2/3" and that stops hoarding. |
| Per game | **No separate cap.** The most a game can use is what is held (up to 9), because nothing can be bought during a game. | One number is easier to read than two. 9 power-ups cost 585 coins, about 15 typical games. |
| Per target | A piece can be shrunk again (Shrink on the result), up to size 2 | No rule needed. |
| Arm timeout | `powerup_arm_timeout_s` = 8 | A player who forgets they are armed is not stuck. |
| Start | 1 of each on the first launch (`powerup_start_count` = 1) | The feature is met in the first game (3.5). |

### 3.5 Interaction with the other rules

| Rule | What happens |
| --- | --- |
| Drop timer (only when on; off in M2) | Keeps running while armed and when a power-up resolves. A use never resets, pauses or refills it. |
| Cooldown | A use does not start one and works during one. A kept tap is discarded when a slot is armed. |
| Next / waiting piece | Never changed by a power-up. |
| Loss rule | Evaluated on the next frame. A Pop or a wave that removes the last settled piece over the line resets the loss timer to 0 at once (the existing rule). A power-up used in the same frame the loss timer reaches 2.0 s wins (the use is processed before the loss check, like "the tap wins" for the drop timer). Shrink does not give a piece a new `drop_exempt_time`. |
| Blue whale | Cannot be a target. No power-up works during the celebration. |
| Game Over sink | No power-up works. Items still held stay held. |
| Pause | An armed slot is cancelled when Pause opens. The tray is shown dimmed under the overlay and does nothing. |
| Wave meter | Only the meter's own wave resets it. Pop, Shrink, Wave now and the wave's points never fill it. |
| Score and coins | No power-up gives score except the wave (2 per piece, the meter's rule). Coins follow the score. |
| Ocean Book | No power-up unlocks an entry. |
| Merges after a use | A removal or a shrink can make pieces fall or touch and merge. Those merges are normal merges. |

### 3.6 Where players buy: the Shop

*(The look of the Buy button's three states: replaced by `phase3-revamp/phase3-design.md` 6.5, Board 2026-12-19; the one-tap purchase, the cap and what a tap on each state does stay.)*

- **From the main menu (the Shop button) and from Game Over (a Shop button below Home, 8.6).** Not from Pause.
- Why Game Over: the coins have just been counted, it is the moment of "I can afford one now", and it is one tap, with no trip through the menu. Why not Pause: Pause is a quick stop with five buttons and Home last; a shop inside a running game is a panic purchase and a long screen in the one place that must stay quick, and the balance is not on the HUD. Why not both menu and Pause: two entry points to maintain for no gain. The player who has coins and no power-up mid-game buys one next time.
- **Purchase flow: one tap, no confirm.** The Buy button shows a coin icon and the price. A tap buys one: the balance drops, the owned count rises, the card bounces. Reasons for no confirm: the prices are small, no real money is involved, the cap is 3, and a confirm is an extra screen. The mistake costs at most 90 coins and can be undone by simply playing. States of the Buy button: **normal** (affordable, below the cap), **can't afford** (greyed, the price in the "short" colour; a tap shakes the button and does nothing), **full** (owned 3/3: greyed, a check mark in place of the price; a tap does nothing). No refunds, no selling back.
- No text beyond the names and a one-line effect per card (8.3).

---

## 4. Ocean Book

### 4.1 Entry point and structure

*(The look of the list and the page of 4.1, 4.2 and 8.4, the header and the card looks: replaced by `phase2-revamp/phase2-design.md` 5, Board 2026-12-17; the data, texts, unlock rules and navigation stay.)*

- **Entry:** the **Book** button on the main menu (8.1). It opens the book **list**.
- **List:** 11 cards, one per creature, in chain order (plankton first), in a grid of 3 columns, scrolling if the screen is short. A header shows progress as "n / 11" with a small star. A card is tapped to open its page.
- **Page:** one page per creature (11 pages) with a left and a right arrow and a horizontal swipe to go to the neighbour (locked pages included), and Back to return to the list. Android Back closes the page, then the list (8.5).

### 4.2 What a page shows

| | Locked | Unlocked |
| --- | --- | --- |
| Picture | The creature as a **flat silhouette** in the outline colour `#2B2D42`, inside its normal bubble (so the shape reads and the size ladder stays clear) | The creature in full art, in its bubble **(M6: the creature in the equipped creature set, m6-design.md 7.3; Classic until a set is equipped. The locked silhouette is unchanged.)** |
| Name | "???" | The creature's name |
| Size | "Size 7 of 11" (always shown: it tells where the creature is in the chain) | "Size 7 of 11" |
| Fact | A hint line instead: "Merge two Turtles." (the previous creature's name, only if that creature is unlocked; otherwise "Keep merging!") | The fact (4.5) |
| First reached | none | "First reached: 5 Dec 2026" (the local date) |
| Count | none | "Made 23 times" |
| Reward | The unlock coins are shown small on the locked page ("+25"), so the player knows there is a reward | Shown as earned (a check mark) |

The count is the number of times a piece of that size entered the pool or was created by a merge, over all games (a plankton counts when dropped). The list card shows the same picture and name, with a gold dot when the entry is new and not yet opened (`seen`, section 10).

### 4.3 When an entry unlocks, and the coin reward

- **Unlock moment.** The first time a piece of that size **enters the pool**: dropped (sizes 1 to 5; a piece dropped by the drop timer counts like one dropped by a tap), created by a merge, or created by a Pearl. Not when it is only the waiting piece or the Next piece; not by Shrink; not by the Pearl or any special itself.
- **A second unlock of the same size gives nothing.** Entries never lock again (not even on Reset best score, 10.3).
- **Reward: coins on the first unlock, once per entry** (`book_unlock_coins`, index = size): **2, 3, 5, 8, 12, 18, 25, 35, 50, 70, 100** (plankton first), total **328** over a lifetime. It is added to the balance in the same save write as the unlock flag. The reward is added when the entry unlocks, mid-game; the Game Over screen lists it under the Ocean Book row.
- Why a reward: the book is a goal that exists beside the score; a small coin reward makes the first whale and blue whale a milestone. Why small: 328 in total is about 9 typical games' income, so the book can never replace playing.

### 4.4 Feedback during a game

- A **toast** (Board 2026-12-06: no longer in the top bar): the creature's small picture, "NEW" and its name, plus "+N" with a coin icon. It appears at the **centre of the screen** (8.2) and floats up about 200 px while it fades out, about 1.2 s in all (9.1), in the endless game and in levels; with Reduce Motion it is a plain fade in the centre, with no rise. It never blocks touches. It appears from size `book_toast_min_size` = 3 up; sizes 1 and 2 unlock silently (they would fire in the first seconds of the first game and make the first game read as a tutorial) and are listed on Game Over.
- Cue `book_unlock` (9.2) starts 0.25 s after the merge's own sound, so the merge is heard first. For size 11 the toast and the cue wait until the whale celebration has ended (the chord is the sound of the moment).
- If the armed hint pill is showing, the toast waits (up to the 8 s timeout) and is discarded if the game ends first. It is never lost: Game Over lists all unlocks of the game.
- The **menu Book button** shows a gold dot while any unlocked entry has not been opened.

### 4.5 The 11 entries (name, size, one friendly fact)

The facts are short, true and child-safe. No real names of brands, shows or games.

| # | Name | Fact |
| --- | --- | --- |
| 1 | Plankton | Plankton are tiny drifters, and the ocean's food starts with them. |
| 2 | Shrimp | Shrimp flick their tails to zip backwards. |
| 3 | Crab | Crabs walk sideways, and they are very good at it. |
| 4 | Clownfish | Clownfish hide in anemones that would sting other fish. |
| 5 | Puffer | A startled puffer gulps water and puffs up like a ball. |
| 6 | Turtle | A resting sea turtle can hold its breath for hours. |
| 7 | Octopus | An octopus has three hearts and eight clever arms. |
| 8 | Dolphin | Each dolphin has its own whistle, a bit like a name. |
| 9 | Shark | Sharks are older than trees, and most are shy of people. |
| 10 | Whale | A whale's song can travel for many miles underwater. |
| 11 | Blue whale | The blue whale is the biggest animal that has ever lived. |

Each fact is at most 70 characters, one sentence, and fits two lines on a page at the body size.

### 4.6 Do specials appear in the book? No.

The book is the 11 creatures. A Buoy, Pearl or Jellyfish has no page in M2: they are tools, not creatures, and they have no place in the chain. A "Specials" page group can be added later without changing the save layout (section 10 stores the book by size only). The Pearl **does** unlock entries, because the creature it makes is a creature.

---

## 5. Special pieces (M2 reference, with corrections)

Copied from M1 section 9 with the corrections of 5.1. Chances and radii are the Board-approved M1 numbers and are unchanged.

### 5.1 Rolling and queue rules

- A special replaces a normal piece when the piece **enters the queue**: one roll in [0, 1): below `buoy_chance` = 0.04 a Buoy, below 0.06 a Pearl (`pearl_chance` = 0.02), below 0.09 a Jellyfish (`jellyfish_chance` = 0.03), else a normal piece. So 9% of pieces are specials before the next rule.
- **At most one special among the waiting piece and Next at a time**: if one is there, the roll is skipped.
- **Never in the first 3 pieces** of a game (the opening sequence of M1 is unchanged: 1, 1, 2).
- `specials_enabled` = false turns all of this off (for QA, and for the M1 item 3 share test).
- A special shows in the Next porthole like any piece (its own art). With 9% and the one-at-a-time rule a 100-drop game sees about 8 specials. That may be too many; the target is **4 to 8 per game**, tuned by lowering the three chances in proportion if the log shows more (12).
- **Specials have no drop timer** (M1 section 4, revision 6). In M2 no piece has a timer, because the timer is off. In a level where the timer is on (M3), a special still has no ring, no warning and no auto-drop while it waits, however long it waits. Reason: an auto-drop would throw away the player's tool (a Pearl, a Buoy or a Jellyfish dropped at the pool centre is not where the player wanted it), and specials are rare (9% of draws), so the free thinking time is accepted. The tap drops it at the tapped x, clamped with its own radius, like any piece.
- A special is dropped like any piece, so a tap during the cooldown is kept for it too, and `drop_exempt_time` (1.0 s) applies to it for the loss rule.
- Mass of the Buoy and the Pearl follows the piece formula with their radius (`piece_mass_exponent`).

### 5.2 Buoy

| | |
| --- | --- |
| Chance, radius | 4%, 6 units |
| Look | As the M1 rules: opaque, dark outline, red and white bands, a ring on top, **no bubble**, never see-through (`docs/art/style-sheet.md` will carry the art in the art Task) |

**Behaviour (corrected).**
1. Dropped like any piece. On its **first contact** with a creature of size 1 to 5 that is in the pool and not in a merge in that step, it **clips on**: the Buoy sits against the outside of that piece and the piece becomes **lifted**.
2. A lifted piece rises **straight up at `buoy_rise_speed` = 60 units/s, passing through every other piece** (no collision with pieces, so the pile above it is not pushed out of shape; it still stays inside the walls). It cannot merge, be targeted by a power-up or count for the loss rule while lifted. Pieces that rested on it fall.
3. When its centre reaches `buoy_float_height` = 132 units (above the highest tide line, 130, and below the wall top, 150), the Buoy pops with a small bubble ring and the piece **hops into the queue**: it becomes the **next waiting piece** (it goes to the front of the queue, so the **Next preview shows it at once**; the piece that was Next moves back one place). It is a normal piece of its size from then on, with its drop timer when it waits. It plays `drop_swap` once and the 25 ms swap haptic.
4. On contact with a creature of size 6 or larger, with a Pearl, a Jellyfish, another Buoy, or the floor, the Buoy **lets go with no effect**: it fades in 0.3 s and is removed. A wall contact does nothing (it slides down).
5. At most **one returned piece waits in the queue**: if a returned piece is already waiting or in Next, a second Buoy that clips and rises lets go at the top with no effect (the piece falls back from where it is; it is a normal piece again with `drop_exempt_time`).
6. A Buoy that is in the pool for any reason is removed by the blue whale celebration like any piece, and a lifted piece is removed with it (no hop).

**Why corrected.** M1 section 9 has the piece rise, bob at the drop height, and fall again when the player taps the Buoy or after 8 s. Four problems: (a) the piece falls from the same x, so it lands on top of the same column and the "re-place it" use does not work; (b) a piece bobbing at `drop_height` (160) is above the limit line, and the loss rule would end the game 2 s after it settles there; (c) with a gravity scale of −0.3 a small piece cannot rise through a pile whose weight is far larger; (d) a tap on the Buoy needs an exception to "a tap anywhere drops the waiting piece" (open question 18). Returning the piece to the queue fixes all four: the player chooses the new x with the normal tap, the preview tells what is coming, and no rule about taps is added. The numbers `buoy_gravity_scale` = −0.3 and `buoy_lifetime_s` = 8 are no longer used. **Board decision 1 (section 16)**: if the Board wants the M1 behaviour back, only 5.2 changes.

### 5.3 Pearl

| | |
| --- | --- |
| Chance, radius | 2%, 5 units |

1. Dropped like any piece. It merges with the **first creature it touches** (any size 1 to 10, in the pool, not lifted, not in a merge that step), making the **next size of that creature**, at the midpoint, with the normal score of that size and the normal merge feedback. Both pieces are removed. A Pearl that touches the floor or a wall first does nothing and waits for a piece to touch it.
2. A Pearl never merges with another Pearl, a Buoy or a Jellyfish; it just touches them.
3. A Pearl on a **whale** (size 10) makes a blue whale: the normal clear. (It is rare and intended; it is a great-game moment.)
4. The new piece may touch an equal piece and chain; each merge scores separately, as in M1.
5. If a Pearl and two equal pieces touch in the same step, the normal merge wins (one merge per piece per step): the Pearl keeps waiting.
6. A Pearl counts for the loss rule like any piece (dropped less than 1.0 s ago is exempt).
7. A Pearl merge **counts as a merge** for the wave combo and for the Ocean Book unlock, because it creates a creature.

### 5.4 Jellyfish

| | |
| --- | --- |
| Chance, radius | 3%, 8 units |

1. Dropped like any piece. On its **first contact** with anything (a piece, the floor or a wall) it becomes a **static body** where it is, for `jellyfish_lifetime_s` = 12 s. It does not merge.
2. **Warning:** for the last `jellyfish_warn_s` = 2 s it pulses (scale 1.0 to 1.1, twice a second), so the player sees the shelf is about to go (pillar 1).
3. It then dissolves (0.3 s, a bubble ring, no score, no sound). Pieces resting on it fall.
4. It counts for the loss rule like any piece. A Jellyfish that sticks above the line starts the 2.0 s loss timer like any piece would; this is the same risk as any drop, accepted.
5. It does not tilt with the pool (it is static in world space); the Tilt variant's lateral force does not move it.
6. It can be removed early with Pop (it is a valid target, 3.2). It cannot be shrunk.
7. The blue whale celebration removes it with the other pieces. Pause freezes its 12 s.

### 5.5 What the specials do not do

They give no coins and no score by themselves, have no book page, are not affected by the drop timer, and are not touched by Wave (a Jellyfish and a Pearl are not size 1 or 2).

---

## 6. Wave meter (M2 reference)

**All M1 numbers are kept except one**: `combo_window_s` = 1.5, `wave_meter_max` = **40** (M1: 20; changed by the Board on 2026-12-05, see 6.1), `wave_clears_sizes` = [1, 2], `wave_score_per_piece` = 2, sweep 0.8 s (`wave_sweep_s`; named `wave_sweep_time_s` before SOU-169). Two clarifications are added (6.2 and 6.3) and one risk is reported (6.5).

### 6.1 The meter

- A **combo** is a run of merges, each within `combo_window_s` of the previous one. The combo level starts at 1 and rises by 1 per merge in the run. Each merge adds its combo level to the meter. A merge outside the window adds 1 and resets the level to 1. A run of N merges adds N(N+1)/2: 3 → 6, 4 → 10, 5 → 15, 6 → 21, 8 → 36, 9 → 45 (full). The meter is capped at `wave_meter_max` = **40** and the extra is lost.
- **Why 40, not 20 (Board decision 2026-12-05, after the Board's engine recording of the SOU-133 build).** With 20 the meter filled after about 24 drops, so free waves came too often and would make the bought Wave now pointless. 40 doubles the merges needed per free wave. This is a start value like the others; open question 1 of section 16 (wave meter speed) stays open for the playtest log, and 6.5 gives the target.
- **What counts as a merge:** any normal merge, a Pearl merge, and a merge caused by a Shrink. **Not:** a wave removal, a Pop, a Buoy hop, a blue whale clear.
- Merges in the same physics step count one after the other (by piece id) in the same run.
- The window and the meter run in play time: frozen in Pause, Settings, background and the celebration, and the meter **does not fill during the blue whale celebration** (M1 rule).
- The meter starts at 0 and the combo at none in every game, and is not saved between games. Restart and Home clear it.
- When the meter is full, the Wave slot's ring is full and glowing (8.2). It stays full until the player taps; **it never triggers on its own.**

### 6.2 The sweep

(Board 2026-12-06, SOU-154: the three rules marked below are the built behaviour, and the QA defects D1 (input lock) and D2 (one pop per piece) of `docs/qa/m2-acceptance.md` are closed by them.)

- A tap on the Wave slot (3.3) starts a sweep from the left wall to the right wall over `wave_sweep_s` = 0.8 s.
- A piece is removed **when the front passes its x**, if it is then a creature of size 1 or 2 in the pool (so a piece that merged into size 3 in the meantime is safe). **A piece dropped behind the front stays** (Board 2026-12-06): a plankton dropped in the first half of the sweep lands behind the front, which only removes the pieces it passes, so it is never removed. Removal is the Pop effect (0.08 s shrink, bubble ring) without a score pop per piece; **the points (2 each) show as one score pop at the end with the total** (Board 2026-12-06), not one pop per piece. Pieces are not lifted pieces, specials, or the waiting piece.
- **Nothing to sweep** (no piece of size 1 or 2 when the tap happens): nothing is spent and the meter stays full (3.3).
- **The sweep does not lock input** (Board 2026-12-06). Drops, the drop timer, the cooldown and the other power-ups keep working. The Wave slot is greyed for the 0.8 s.
- The sweep resets the meter only when the meter's own wave was used (not a Wave now).
- Sweep score counts toward the score, the best score and the coins like any score. It adds nothing to the meter or the combo.

### 6.3 Interactions

| With | Rule |
| --- | --- |
| Coins | Coins come from the score and the largest creature; the wave's points count in the score, but a sweep is not a merge and has no coin of its own. |
| Ocean Book | A sweep unlocks nothing and counts nothing. |
| Power-ups | Wave now is the same sweep, bought, and leaves the meter alone. |
| Specials | A sweep never touches a Pearl, a Jellyfish or a Buoy. |
| Twists | Same in all four variants; Tilt's lateral force and the Tide line do not change the sweep. |

### 6.4 Where the meter is shown

Board decision 2026-12-05: fan button replaces the three-slot tray; power-up button under the Next porthole; exception to the lower-half rule because the area above the limit line is always empty. On the round power-up button under the Next porthole, as a ring inside its edge (8.2): the ring fills clockwise from the top, in 20 steps, no digits. At full it pulses gold twice a second and the button wobbles every 3 s; a full meter keeps the button lit even with no power-up owned. A tap on the button opens the fan and the Wave slot in it sweeps (3.3). This puts the meter and its control in one place, at the thumb, with no collision with the HUD.

### 6.5 Risk to watch (not changed)

The meter may fill too fast. A typical game has about 70 merges; if most come in runs of 2 to 3, the meter fills every 15 to 25 merges, which is **3 to 5 free waves per game**, and the bought Wave now (45 coins) would then be nearly worthless. The M1 log has `merges` per game, so the analyst can compute waves per game before the build is final. **Target: 1 to 3 free waves per typical game.** The Board raised `wave_meter_max` from 20 to 40 on 2026-12-05 (6.1), which roughly halves these counts; if the playtest still shows more than 3, raise it again (try 60), and if the free wave then feels too rare, lower the Wave now price instead of touching the meter. Open question 10 of M1 (any merge vs combos only) stays open for the same playtest.

---

## 7. How the features fit together

### 7.1 Interaction table

| | Coins | Power-ups | Ocean Book |
| --- | --- | --- | --- |
| **Buoy** | none | The lifted piece and the Buoy cannot be targeted | The returned piece unlocks nothing new (it already exists) |
| **Pearl** | Its merge raises the score, so the coins | A valid Pop target. Not shrinkable | Unlocks the size it makes, if new |
| **Jellyfish** | none | A valid Pop target. Not shrinkable | none |
| **Wave sweep** | Points 2 each count in the score | The Wave slot; Wave now | none |
| **Merge** | Score | Shrink can cause one | Unlocks, if new |
| **Blue whale clear** | `coins_per_whale_clear` + the size 11 bonus + the whale score | No power-up during it | Unlocks entry 11 (toast after) |

### 7.2 Twist variants

| Variant | Effect on the M2 features |
| --- | --- |
| **None** | Static line at 115. All features as written. |
| **Tilt** | The lateral force acts on every free piece, a Pearl and a Buoy included. A lifted piece rises straight (not affected). A Jellyfish is static and is not pushed. Tilt is phone motion only (Board 2026-12-06): there is no tilt button, so nothing can be held while a slot is armed. The Wave sweep is not affected by the tilt. |
| **Tide** | The line moves between 100 and 130. A Buoy's float height (132) is above it. A power-up used in the same frame as a low-tide loss follows 3.5. Nothing changes the tide. |
| **Both** | The sum of the two; no extra rule. |

---

## 8. Screens and layout

All pixel numbers are for the 1080 × 1920 base and are **limits for `ui-designer`**, who fixes exact sizes within them, as for M1. Every screen is checked at 1080 × 1920, 1080 × 2400 and 1080 × 2640, with the safe-area insets. Components to reuse are named per screen; the full list is in 14.3.

### 8.1 Main menu (replaces M1 acceptance item 36)

*(Layout, coin pill, row and focus order: replaced by `home-revamp/home-design.md` 2, 5 and 8, Board 2026-12-17.)*

Top to bottom:
**No coin balance on the menu** (Board decision 2026-12-06: no coin balance on the menu). Item 1, the coin pill, is removed; the balance stays in the Shop (8.3) and on Game Over (9.1). Nothing else moves.
1. Title / logo (unchanged).
2. Best score (unchanged).
3. The reserved chest band (unchanged, still empty: the daily chest is out of this round, section 1). **(M4, Board 2026-12-07: the daily chest is built in M4 as a strip in the Shop, never on the menu, m4-design 6.7; this band holds Levels only. The Shop button gets a gold dot while the strip is drawn.)**
3b. **Levels** (added by M3, Board 2026-12-06; m3-design 7.1): a wide secondary button **above Play**, in the band of item 3, centre at about 56% of the height. Play and the row do not move.
4. **Play** (unchanged: primary, full width, 220 px, centre at 70% of the height).
5. **One row of three secondary buttons, centre at 82% of the height (where Settings is)**: **Shop**, **Ocean Book** ("Book" if the label does not fit), **Settings**, each about 296 × 140 px (952 content width, 32 px gaps), icon above a short label. Each is at least 136 px tall, below the middle of the screen, in thumb reach. The Book button carries the gold "new" dot (4.4). Play and the row do not move when the chest is added later. **(M4, Board 2026-12-07: the row becomes four buttons, in the order Shop, Book, Aquarium, Settings, each 220 × 140 px with 24 px gaps (4 × 220 + 3 × 24 = 952), still centred at 82% and at least 136 px tall. The third label is "Aquarium", or "Tank" if it does not fit. The Aquarium button carries a gold dot while an earned trophy is unseen. m4-design 3.2.)**

Focus order: Play, Shop, Book, Settings. Play is the default focus. (M3: Levels comes first in the focus order and Play is still the default focus, m3-design 7.1.) **(M4, Board 2026-12-07: Levels, Play, Shop, Book, Aquarium, Settings; Play stays the default focus. m4-design 3.2.)**

**Entry animation** (M1 section 11): the three-button row enters as one element, so the four steps (title, best score, Play, row) and the total of 0.43 s do not change, and neither do the input-lock times (Home 0.63 s, launch 0.43 s). **(M4, Board 2026-12-07: the row of four still enters as one element, so the step count, the total and the locks do not change; the total is 0.49 s since M3, m3-design 7.1. The leaderboard button enters with the best score, m4-design 5.4.)**

The menu still runs nothing: the Shop and the Ocean Book open over it and do not start a game or a clock.

### 8.2 Game screen

*(The plates and icons of the power-up button, the fan slots and the hint pill: replaced by `phase4-revamp/phase4-screens.md` 4.2, Board 2026-12-19; every place, size and rule below stays.)*

Everything of M1 stays. New, with the places named so they cannot collide:

| Element | Place and limits at 1080 × 1920 | Why it does not collide |
| --- | --- | --- |
| **Power-up button** (Board decision 2026-12-05: fan button replaces the three-slot tray; power-up button under the Next porthole; exception to the lower-half rule because the area above the limit line is always empty) | Closed, in normal play: **one round button of 132 px** (the touch minimum) **directly under the Next porthole, centred on it** (x 886 to 1018, y 236 to 368 at 1080 × 1920: 12 px under the NEXT tag), a glass plate (plate opacity at most 70%) with a gold sparkle. This is the place the temporary wave bar and Wave button of M2-02 used to take. A small gold dot shows when the player owns any power-up; the button dims to 40% when they own none and the meter is not full. | The pool's pile is never up here: a piece above the limit line loses, and the line is at y 710 at 1920 (y 560 at the highest tide), so the button, which ends at y 368, never hides the pile. It clears the Next porthole and tag, the hint pill (ends x 832), the Best pill, Pause, the score (ends x 412) and the drop timer ring (ends x 661). It may overlap the pool's top-right corner (the wall top is at y 360 at 1920), above the line. The bottom of the screen has no control (the tilt buttons are removed, Board 2026-12-06). |
| **Fan** | A tap on the button fans **three slots of 132 px** out **downward and to the left** of it in 0.15 s, into the water above the limit line: **Pop** level with the button on its left, **Shrink** down-left, **Wave** straight below (slot centres 205 px left; 150 px left and 140 px down; 185 px down, from the button's centre). Each slot is a glass plate with its icon opaque, a count badge `×n` at the top right and `×0` dims it to 40%. A tap on a slot is `PowerUps.tap_slot` (3.3). While the fan is open and nothing is armed, a tap anywhere else (outside the slots) **closes the fan and drops nothing**. The fan closes after a use, a cancel, the arm timeout, Android Back (a Back closes an open fan first, or cancels an arm; one press is one step, the next opens Pause), Pause, the celebration, Game Over, Home, and when the free wave starts. It stays open while a slot is armed. | The slots span x 681 to 1018 and y 236 to 553 at 1080 × 1920 (the same at 2400 and 2640, the HUD is at the top): never off screen, never over Pause, Best, the score, Next, the hint pill or the timer ring, and above y 560, the highest the limit line reaches. The pieces under the fan cannot be touched for a power-up while it is open. |
| **Wave meter** | A ring of 12 px inside the edge of the power-up button, filling clockwise from the top in 20 steps. Full = gold glow, pulsing 2 times a second, and the button stays lit. | One place for the meter and its control (6.4). |
| **Armed state** | The armed slot lifts 12 px with a gold outline (only the armed slot, never another, never when nothing is armed); valid targets pulse a white ring; the hint pill appears **only while something is armed** (it is hidden at the start of a game and after a cancel, a use, a new game or Home). A tap on the button while armed cancels the arm. | Visible on its own without colour: the lift and the pulse. |
| **Hint pill** and the **NEW toast** | The **hint pill** keeps the top-centre slot: x 462 to 832 (370 px) and y 24 to 130 (106 px tall), between the Best pill (ends x 446) and the Next porthole (starts x 848); it says "Tap a piece" or "Tap again for wave". The **toast** (Board 2026-12-06) is no longer in that slot: it is drawn at the **centre of the screen** (the same 370 × 106 px plate: a creature, "NEW", the name and "+N"), starts there and floats up about 200 px (at 1920) while it fades out (9.1). They never show together (the pill wins, 4.4). They ignore touches. | The score is at the top left under Pause and Best (x 24 to 412, y 144 down); the drop timer ring's top for a clownfish is about y 139 and its x range is 419 to 661, so the slot's lower edge is held at y 130, 9 px above it. |
| **Drop timer ring, Next, Pause, Best, Score** | Unchanged (the tilt buttons are removed, Board 2026-12-06) | The new elements are placed around them, not over them. |

Touches: the power-up button, the open fan's slots and the open fan's scrim are controls; the hint pill and toast ignore touches. A touch that starts on the button or a slot never drops a piece (M1 section 4: every control). With the fan shut, a tap beside the button (the rest of the top area follows the HUD band rule, M1 section 4) behaves as before; below the floor, the bottom of the screen is free of any power-up control and a tap there drops. **No new HUD element ignores the "Pause hides it" rule:** in Pause the tray is under the overlay, dimmed, and the fan is closed.

### 8.3 Shop

*(Layout, card size and the owned line: replaced by `phase3-revamp/phase3-design.md` 6, Board 2026-12-19; the three cards in order, the texts, Back and Android Back stay.)*

A modal screen (`UiScreen`, opened over the menu or over Game Over). Top to bottom:
1. Header "Shop" and the coin pill (top right).
2. **Three cards**, one per power-up, each about 952 × 270 px: the icon (150 px), the name, a one-line effect ("Remove one piece." / "Make one piece smaller." / "Sweep the small ones away."), "Owned 2/3", and the **Buy button** (coin icon and price) at the right, at least 260 × 136 px. The order top to bottom is Pop, Shrink, Wave, as in the tray, and the three cards plus the header and Back fill the screen, so every Buy button is within thumb reach of the lower 70% of the screen at 1920 (`ui-designer` checks the taller screens).
3. **Back** (secondary, bottom, at least 136 px tall).

Back returns to the screen that opened it (the menu, or Game Over with its count-up already finished, not replayed). Android Back is Back. The Shop shows no ad, no real-money price and no text beyond the above. States of Buy: 3.6.

### 8.4 Ocean Book

*(Layout replaced by `phase2-revamp/phase2-design.md` 5.1 and 5.2, Board 2026-12-17; the 296 px cards, 32 px gaps, arrows and swipe stay.)*

- **List screen:** header "Ocean Book" and "n / 11". A 3-column grid of 296 × 296 px cards with 32 px gaps (3 + 3 + 3 + 2), scrolling vertically when the screen is short; Back at the bottom. The grid fits at 1920 without scrolling (4 rows = 1,280 px + header + Back).
- **Page screen:** the picture at about 560 px **(M6: an unlocked page and a list card draw the creature in the equipped creature set; a locked page keeps the silhouette, m6-design.md 7.3)**, the name, "Size n of 11", the fact (two lines at most), "First reached" and "Made n times" (locked: the hint and the reward), the arrows left and right (each at least 136 px, in the lower half) and Back. A horizontal swipe changes page; the swipe is a convenience, the arrows are the complete control.
- Android Back: page to list, list to menu.

### 8.5 Android Back and input rules (additions to the M1 table)

| Screen | Back does |
| --- | --- |
| Shop (from the menu) | Returns to the menu |
| Shop (from Game Over) | Returns to Game Over |
| Ocean Book list | Returns to the menu |
| Ocean Book page | Returns to the list |
| Game, a slot armed | **Cancels the arm** (one step). The next Back opens Pause (M1 rule). |

The menu's input lock (M1 section 10) applies to the Shop and Book buttons. The Shop and the Book are not a game: no timer, no physics, no log line.

### 8.6 Game Over

*(The layout of the coin and book rows: replaced by `phase4-revamp/phase4-screens.md` 2.1 (the coins beside the largest creature), Board 2026-12-19; the data, the count-up and the button order stay.)*

M1 content stays (final score, best with "New best", largest creature, Play again, Home). New:
- A **coin row** under the largest creature: coin icon, "+38" at the hero size (the number counts up, 9.1), and the new total small beneath it ("1 240").
- An **Ocean Book row** only when the game unlocked entries: the small pictures of the entries (at most 5 shown, then "+n"), and "+N" coins for them. The book coins were already added to the balance mid-game, so the coin row counts only the 2.1 formula and the book row shows its own "+N"; the total line under the coin row is the balance after both.
- Buttons, **top to bottom in one column (Board decision 2026-12-05: Home stays below Play again, M1 acceptance item 42 stands)**: **Play again** (primary, the gold button, unchanged place and size), **Home** (secondary, directly below Play again, nothing between them), then **Shop** (secondary, the last button, below Home, no larger than Home). Each secondary button is at least 136 px tall and in the lower half of the screen. Nothing sits beside Play again or between it and Home. Revive would be its own row above Play again and Double coins stays under the coin total; both stay stubs with no place drawn. **(M4, Board 2026-12-07: Revive is built as its own "Watch: Revive" row above Play again, drawn only when m4-design 6.4 allows it (the game was lost to the loss rule, the caps allow it, an ad is loaded), dimmed for 0.8 s after the screen is shown, with at least 48 px to Play again; Play again, Home and Shop keep their places with or without the row. Double coins is cut, so nothing is under the coin total. A revived game counts up only the coins not yet paid, m4-design 6.4.)**

---

## 9. Feel and sound

### 9.1 Feedback

*(Phase 4 Track B, Board 2026-12-19: the look of Pop, Shrink, the wave sweep, the combo, the coin count-up and the book toast is respecified in `phase4-revamp/phase4-effects.md`; every number, cue and timing here stays.)*

| Event | Feedback | Tunables |
| --- | --- | --- |
| **Coin gain** (Game Over) | The "+N" counts from 0 to N in `clamp(0.02 s × N, 0.4, 1.2)` s; the coin icon bounces (scale 1.15 and back, 0.1 s) on each of up to 8 steps, each with cue `coin`, whose pitch climbs from 1.0 to 1.5 across the steps; a tap on the panel (not a button) skips to the end. Then the total updates. Under Reduce Motion: no bounce, the number just appears. | `coin_countup_min_s` = 0.4, `coin_countup_max_s` = 1.2, `coin_countup_per_coin_s` = 0.02, `coin_countup_steps` = 8 |
| **Purchase** | The balance in the pill counts down in 0.3 s, the owned count rises with a bounce of the card (scale 1.06, 0.15 s), cue `coin` at pitch 1.25, **no haptic** (it is a UI action). | |
| **Arm a slot** | The slot lifts 12 px over 0.1 s, valid targets start their ring pulse, cue `ui_tap`. | `powerup_arm_timeout_s` |
| **Pop** | The piece shrinks to 0 over 0.08 s with the 12-bubble ring; cue `drop_swap`; haptic `haptic_powerup_ms` = 30; no score pop, no shake. | |
| **Shrink** | The piece scales to the smaller size over 0.25 s with the 6-bubble ring; cue `drop_swap` at pitch 0.8 (lower = smaller); haptic 30 ms. | |
| **Wave sweep** | A translucent white band with a foam edge crosses the pool left to right in 0.8 s; each removed piece pops as the front passes; one score pop with the total at the end; input is never locked (6.2); cue `wave_sweep`; haptic `haptic_wave_ms` = 60. | `wave_sweep_s`, `haptic_wave_ms` |
| **Wave meter full** | The ring flashes white once and starts the gold pulse; cue `ui_tap` once at pitch 1.4 (a soft "ready"). | |
| **Nothing to use** (`×0`, nothing to sweep, invalid target) | The slot or the piece shakes for 0.15 s. No sound, no haptic. | |
| **Book unlock** | The toast (Board 2026-12-06) appears at the **centre of the screen**: it fades in over 0.15 s, holds 0.35 s, then floats up about 200 px (at 1920) while fading out over 0.7 s, about 1.2 s in all; cue `book_unlock` starts with it. The same in the endless game and in levels. Reduce Motion: no rise, a plain fade in the centre (the same 1.2 s). The menu Book dot is lit. | `book_toast_s` = 1.6 (now only the spacing of two queued toasts, with 0.45 s; 11) |
| **Buoy lifts a piece** | The Buoy's ring clips with a small squash; the piece rises with the Buoy beside it; at the top the Buoy pops (small ring) and the piece arcs to the Next porthole in 0.3 s; cue `drop_swap`; haptic `haptic_swap_ms`. | `buoy_rise_speed` |
| **Pearl merges** | The normal merge feedback (shrink, pop, ring, `merge` at the new size's pitch). | |
| **Jellyfish** | Sticks with one wobble (scale 1.0 to 1.15 and back, 0.2 s); pulses in the last 2 s; dissolves in 0.3 s with a ring. No cue. | `jellyfish_warn_s` |

### 9.2 Audio cues

**Reused, no new file:** `ui_tap` (arm, cancel, meter-full "ready" at pitch 1.4; it is a required cue now, Board decision 2026-12-05), `drop_swap` (Pop; Shrink at pitch 0.8; Buoy hop), `merge` (Pearl, with the normal pitch ladder).

**New: three cues**, in `docs/audio` M2 spec (task M2-03). Format, buses, loudness and voice rules follow `docs/audio/m1-audio-spec.md`; each new cue plays on `SFX`.

| Cue | When | Length | Peak | Voices | ElevenLabs prompt |
| --- | --- | --- | --- | --- | --- |
| `coin` | Each count-up step on Game Over and each purchase | 0.25 s max | −8 dBFS | 2 | `One tiny bright glassy coin ding, a soft round chime with a short sparkle. Cute and very short, no echo, no music.` |
| `wave_sweep` | Wave sweep (meter or Wave now) | 1.0 s max | −6 dBFS | 1 | `A fast rising bubbly water wash, a bright fizzing wave sweeping past from left to right. Playful and airy, no crash, no music.` |
| `book_unlock` | A new Ocean Book entry | 0.9 s max | −3 dBFS | 1 | `Short magical sparkle jingle, three soft glassy rising notes with a twinkle. Cute and rewarding, major key, no echo.` |

Must clearly differ from: `wave_sweep` from `tide_turn` (the tide is slow, calm and soft; the sweep is quick, bright and fizzy, so the two are never taken for each other in the Tide variant); `book_unlock` from `merge` and `whale_chord` (three notes, not one; not a chord); `coin` from `drop` and `ui_tap` (higher, with a chime). `book_unlock` never plays while `whale_chord` plays (4.4). `coin` and `book_unlock` never play on the menu except the purchase `coin` in the Shop (the M1 rule "nothing runs on the menu" is about game cues; these are UI cues, like `ui_tap`).

### 9.3 Haptics

`haptic_powerup_ms` = 30 (Pop, Shrink), `haptic_wave_ms` = 60 (sweep). Nothing for coins, purchases, unlocks or the book. Haptics follow the Settings switch.

---

## 10. Save data

### 10.1 File and layout

One new file, **`user://progress.cfg`** (`ConfigFile`, the same format as `user://settings.cfg` and `user://best_score.cfg`, which are **not** moved or changed). All progress is in it:

```ini
[meta]
version=1
starter_granted=true

[coins]
balance=0          ; 0 to coins_max
lifetime=0         ; total earned, for stats only

[powerups]
pop=1              ; 0 to powerup_max_held
shrink=1
wave=1

[book]
date_1=""          ; ISO local date of the first unlock, "" = locked
count_1=0          ; times a piece of this size entered the pool
seen_1=false       ; opened in the book since it unlocked
; ... the same three keys for sizes 2 to 11
```

- First launch (no file): the file is created with `starter_granted=true`, `powerups` = `powerup_start_count` each, and everything else 0 / empty. If the file exists, `starter_granted` is never granted again, so spending the starter items does not give new ones.
- **Writes** (each is one synchronous save, the file is under 2 KB): at each event of 2.3, at each purchase, at each power-up use (before the effect, so a kill cannot refund it), at each book unlock (flag and coins together), when the book is closed (the `seen` flags) and once at the end of a game for the counts. A write is `progress.cfg.tmp` renamed over `progress.cfg`; the last good file is kept as `progress.cfg.bak`.
- **Bad file:** if the file cannot be read or has no `[meta] version`, the game loads `progress.cfg.bak`; if that fails too, it starts from the first-launch state. It never crashes and never writes an error to the screen. A value outside its range is clamped (coins 0 to `coins_max`, a power-up count 0 to `powerup_max_held`).
- **Version:** `version=1` for M2. A later version migrates by adding keys; unknown keys are kept.

### 10.2 What the count means

`count_n` is saved at the end of the game (and on Home, Restart and background), not on every merge, so the book page shows the number as of the last finished or abandoned game. The unlock itself (`date_n`) and its coins are saved at the moment of the unlock.

### 10.3 Reset best score

*Note (SOU-272, Board 2026-12-25): "Reset best score" is removed from Settings in every build: no row, no confirm, no "Best score reset." line, no request. The best score is still saved and shown and only a game raises it. Text in this document that still names the button is superseded.*

**"Reset best score" resets only the best score.** It does **not** reset coins, owned power-ups or the Ocean Book. Reason: the coins and the book were earned and the power-ups were bought; the button's name and confirm text say "best score" and a player who taps it wants a lower bar, not to lose a purchase. The confirm text stays as in M1. A separate **"Reset progress"** exists **only in the M1 developer section of Settings** (removed or hidden before release, like the rest of that section), with its own confirm; it deletes `progress.cfg` and its `.bak`. The developer section also gets a **"Grant 500 coins"** button for QA (also removed before release). Neither is a player feature.

---

## 11. Tunables for `data/balance.json`

Added by task M2-02 (the designer; the Write set of this Task is the design file only). Group, name, start value, reason. The names of the wave and special keys keep the M1 section 9 names; if the wave-meter Task has already added them, M2-02 only adds the rest. Lengths in pool units, times in seconds.

| Group | Key | Start | Reason |
| --- | --- | --- | --- |
| `economy` | `coins_score_divisor` | 40 | 2.1. Recalibrate to median score / 30 after the playtest. |
| `economy` | `coins_creature_bonus` | [0,0,1,2,3,5,8,12,18,25,40] | 2.1. Index = size. |
| `economy` | `coins_per_whale_clear` | 15 | 2.2. |
| `economy` | `coins_max` | 99999 | Fits a 5-digit pill. |
| `economy` | `book_unlock_coins` | [2,3,5,8,12,18,25,35,50,70,100] | 4.3. Index = size. Sum 328. |
| `economy` | `book_toast_min_size` | 3 | Sizes 1 and 2 unlock silently. |
| `powerups` | `powerup_pop_price` | 90 | 2.6: 3 typical games. |
| `powerups` | `powerup_shrink_price` | 60 | 2.6: 2 typical games. |
| `powerups` | `powerup_wave_price` | 45 | 2.6: 2 typical games; weakest effect, cheapest. |
| `powerups` | `powerup_max_held` | 3 | 3.4. |
| `powerups` | `powerup_start_count` | 1 | 3.4. |
| `powerups` | `powerup_max_target_size` | 9 | Whale and blue whale never targeted. |
| `powerups` | `shrink_min_size` | 2 | Nothing is smaller than a plankton. |
| `powerups` | `powerup_arm_timeout_s` | 8 | 3.3. |
| `powerups` | `powerup_target_slop_units` | 2 | 3.3: a thumb is wider than a bubble edge. |
| `wave` | `combo_window_s` | 1.5 | M1 number, unchanged. |
| `wave` | `wave_meter_max` | 40 | M1 number 20, **raised by the Board on 2026-12-05**: with 20 the meter filled after about 24 drops (SOU-133 recording), so free waves came too often (6.1, 6.5). |
| `wave` | `wave_clears_sizes` | [1, 2] | M1 number, unchanged. |
| `wave` | `wave_score_per_piece` | 2 | M1 number, unchanged. |
| `wave` | `wave_sweep_s` | 0.8 | M1 number, unchanged (was in the prose). Named `wave_sweep_time_s` here until SOU-169; the data file and the code always used `wave_sweep_s` (QA observation O1). |
| `specials` | `specials_enabled` | true | 5.1. |
| `specials` | `special_first_piece` | 4 | The first 3 pieces are never special. |
| `specials` | `buoy_chance` / `pearl_chance` / `jellyfish_chance` | 0.04 / 0.02 / 0.03 | M1 numbers (as fractions). |
| `specials` | `buoy_radius` / `pearl_radius` / `jellyfish_radius` | 6 / 5 / 8 | M1 numbers. |
| `specials` | `buoy_rise_speed` | 60 | 5.2: 132 units in 2.2 s at most. |
| `specials` | `buoy_float_height` | 132 | 5.2: above the high tide line (130). |
| `specials` | `jellyfish_lifetime_s` | 12 | M1 number. |
| `specials` | `jellyfish_warn_s` | 2 | 5.4 (new). |
| `feel` | `coin_countup_min_s` / `_max_s` / `_per_coin_s` / `_steps` | 0.4 / 1.2 / 0.02 / 8 | 9.1. |
| `feel` | `book_toast_s` | 1.6 | 9.1. Since Board 2026-12-06 the toast lasts about 1.2 s (centre of the screen, floats up); this key now only spaces two queued toasts (1.6 s plus 0.45 s). A cleanup of the key is a later Task. |
| `haptics` | `haptic_powerup_ms` / `haptic_wave_ms` | 30 / 60 | Between the swap (25) and the merge (40), and below the whale (120). |

**Keys that M1 section 9 names and that are no longer used:** `buoy_gravity_scale` (-0.3) and `buoy_lifetime_s` (8) were never in the data file, so nothing is deleted.

---

## 12. Playtest log additions

Append these columns **after the existing ones** (older files simply have fewer columns): `coins_earned` (the 2.1 value of the game), `book_unlocks` (entries unlocked in the game), `pops`, `shrinks`, `waves_meter`, `waves_bought`, `specials_buoy`, `specials_pearl`, `specials_jellyfish` (specials that **entered the pool**), `arms_cancelled` (power-up arms that ended by a cancel tap, Back, or the arm timeout without a use). They give the analyst what 2.6, 6.5, 5.1 and 8.2 need: coins per game, waves per game, specials per game and how often the tray is armed by mistake. Nothing else is logged, and there is no analytics SDK.

---

## 13. Acceptance criteria (QA)

Numbered M2-n. "Dev" means using the developer section (Grant 500 coins, Reset progress) and `data/balance.json` values.

**Coins**
- AC-1. A game ending with score 1,200 and largest creature 7, no whale clear, adds **38** coins (30 + 8). Score 180 and largest 5 adds 7. Score 4,500, largest 11 and one clear adds 167. A score of 39 with largest 2 adds 0. Changing `coins_score_divisor` in the file to 20 changes the first result to 68 without a code change.
- AC-2. The coins are in the saved balance at the start of the Game Over sink: killing the app during the count-up and relaunching shows the new balance on the menu.
- AC-3. A game abandoned with Home from Pause or Restart adds the coins of its score and largest creature at that moment, once. A game killed by the system adds none.
- AC-4. The balance never goes below 0 or above 99999 and shows as an integer.
- AC-5. The Game Over "+N" counts up in `clamp(0.02 × N, 0.4, 1.2)` s with at most 8 `coin` cues; a tap on the panel (not a button) skips it; the saved balance does not change at the skip.
- AC-6. The HUD shows no coin number at any time. The Shop shows the balance and Game Over the coins earned; the menu shows none (Board decision 2026-12-06: no coin balance on the menu). Pause shows no Shop.

**Power-ups: arming and use**
- AC-7. A new install starts with Pop ×1, Shrink ×1, Wave ×1 and 0 coins. After the counts are used and the app restarted, the starter items are **not** given again.
- AC-8. Tapping the power-up button opens the fan; tapping the Pop slot arms it (slot lifted, valid targets pulse, hint "Tap a piece"). Tapping a piece of size 4 removes it with the shrink and ring, uses one Pop (×1 to ×0), adds no score and no coins, and drops no piece. The count is saved before the next frame.
- AC-9. Pop cannot target a whale (size 10), a blue whale, the waiting piece, the Next piece or a Buoy: tapping a whale shakes it, the slot stays armed and nothing is spent. A Pearl and a Jellyfish are valid.
- AC-10. Shrink on a size 7 piece makes it size 6 at the same centre and velocity; a size 1 piece and sizes 10 and 11 are invalid (shake, nothing spent). Shrink adds no score, no coins and no book count and never unlocks an entry.
- AC-11. A turtle shrunk to a puffer that touches a puffer merges with them with the normal score and counts toward the combo and the coins.
- AC-12. Tapping the armed slot again, tapping empty water, pressing Android Back, opening Pause, or waiting 8 s each cancels the arm and spends nothing. A tap on empty water that cancels drops no piece; the next tap drops normally.
- AC-13. A tap on the power-up button or on a slot never drops a piece. With the fan open and nothing armed, a tap outside the slots closes the fan and drops nothing; with the fan shut, a tap at the bottom of the screen and in the pool still drops (no power-up control is down there; the button is at the top right). The fan closes after a use, a cancel, the arm timeout, Pause, Game Over and Home; Android Back closes an open fan (or cancels an arm) first, and the next Back opens Pause. At the start of a game and after any cancel, use, new game or Home, no hint pill shows and no slot looks armed. A tap kept during the cooldown is discarded when a slot is armed.
- AC-14. With the drop timer on (`drop_timer_enabled` = true: the QA flag or an M3 level; M1 AC 48), while armed the drop timer keeps running and auto-drops the waiting piece at 5.0 s as usual; the slot stays armed. With the shipped data (timer off) a slot armed for its full 8 s timeout shows no ring and causes no auto-drop. A power-up use does not start the cooldown, does not change Next and does not reset the drop timer (when on).
- AC-15. A second finger does not arm or pick. (The case "with a tilt button held a slot can still be armed" is removed, Board 2026-12-06: there is no tilt button.)
- AC-16. A power-up used in the frame the loss timer would reach 2.0 s prevents the loss if it removes the last settled piece over the line; a Pop of the only over-the-line piece resets the loss timer to 0. A shrunk piece over the line still counts (no new exempt time).
- AC-17. No power-up works, nothing is spent and nothing is queued in Pause, Settings, the menu, the Shop, the Book, the blue whale celebration, the Game Over sink and Game Over. An armed slot is cancelled at the start of the celebration.
- AC-18. Wave slot, meter full: one tap sweeps free, the meter resets, owned Wave count unchanged. Meter not full, Wave ×1: the first tap arms, a second tap on the slot sweeps, Wave goes to ×0, the meter is unchanged. Meter not full, Wave ×0: the slot shakes, nothing happens.
- AC-19. A sweep (either source) with no piece of size 1 or 2 in the pool spends nothing and leaves the meter full.
- AC-20. Pop, Shrink and Wave now never change the wave meter or the combo.

**Shop**
- AC-21. The Shop opens from the menu and from Game Over, not from Pause. Back returns to the screen that opened it; the Game Over count-up is not replayed.
- AC-22. With 100 coins, one tap on Pop's Buy makes the balance 10 and Pop ×n+1, with no confirm; the balance and count are in the file at once. With 59 coins Shrink's Buy is greyed, a tap shakes it and nothing changes. With ×3 owned the button is greyed with a check; the count stays 3.
- AC-23. Prices are read from the data file (changing `powerup_pop_price` to 50 changes the button and the charge).

**Ocean Book**
- AC-24. The menu Book button opens the list of 11 cards in chain order with "n / 11". A new install shows 0 / 11 and 11 locked silhouettes.
- AC-25. The first plankton drop unlocks entry 1 and the first shrimp unlocks entry 2, silently (no toast), +2 and +3 coins, saved at once. A first creation of size 3 or higher shows the toast (picture, "NEW", name, "+N") at the centre of the screen, floating up about 200 px while it fades, about 1.2 s in all (Board 2026-12-06; with Reduce Motion a plain fade with no rise), and plays `book_unlock` 0.25 s after the merge cue. The same holds in a level.
- AC-26. An entry unlocks the first time a piece of that size is dropped or created by a merge or a Pearl; **not** when it is only the waiting or Next piece, or a Shrink result. A second creation adds no coins.
- AC-27. A locked page shows the silhouette, "???", "Size n of 11", the hint "Merge two <Name>s." (or "Keep merging!") and the reward; an unlocked page shows the art, the name, the fact of 4.5, "First reached: <date>" and "Made n times".
- AC-28. The page arrows and a horizontal swipe change page; Android Back closes the page, then the list.
- AC-29. The unlock coins are on the balance at once and the Game Over screen shows an Ocean Book row with the game's unlocks and "+N". Entries and coins survive an app restart.
- AC-30. An entry unlocked and not yet opened shows a gold dot on its card and on the menu Book button; opening it clears its dot, and the menu dot clears when none are left.
- AC-31. The book has exactly 11 pages and no page for a special piece. A Pearl that makes a new size unlocks that size.
- AC-32. The blue whale unlock's toast and cue appear after the celebration ends, not during `whale_chord`.

**Special pieces**
- AC-33. Over 1,000 pieces with specials on, about 9% (between 7% and 11%) of pieces that enter the queue are specials, split about 4 : 2 : 3, never in the first 3 pieces of a game, never two among the waiting piece and Next. With `specials_enabled` false there are none.
- AC-34. A waiting special has no ring, no warning, no tick and no auto-drop, however long it waits, with the timer off (shipped data) and with it on (`drop_timer_enabled` = true).
- AC-35. A Buoy that touches a size 3 piece clips on; the piece rises straight at 60 units/s through other pieces without moving them sideways, cannot merge, be picked by a power-up or count for the loss rule, and at 132 units the Buoy pops and the piece becomes the next waiting piece with the Next preview showing it at once (the old Next moves back). The Buoy plays `drop_swap` once.
- AC-36. A Buoy that touches a size 6 or larger piece, a Pearl, a Jellyfish, another Buoy or the floor fades and does nothing. With a returned piece already waiting, a second Buoy's lifted piece falls back at the top with `drop_exempt_time` and the Buoy is removed.
- AC-37. A lifted piece high over the line never starts the loss timer.
- AC-38. A Pearl that touches a size 4 piece makes a size 5 at the midpoint with the size 5 score, the merge effects and a combo step; touching only the floor or a wall does nothing; two Pearls just touch; a Pearl and a whale make a blue whale clear.
- AC-39. A Jellyfish becomes static at its first contact, pulses during its last 2 s, dissolves at 12 s with a bubble ring and no score, and counts for the loss rule while it lives. Tilt does not move it. Pop can remove it; Shrink cannot target it.
- AC-40. The blue whale celebration removes Buoys, Pearls, Jellyfish and lifted pieces with the rest and gives no extra score for them.

**Wave meter**
- AC-41. A run of merges 1 s apart adds 1, 2, 3, 4, 5 (15 in all); a merge more than 1.5 s after the previous one adds 1 and resets the level; the meter caps at `wave_meter_max` (40) and the extra is lost.
- AC-42. At full the power-up button's ring is full and pulses gold; the sweep does not fire by itself, takes 0.8 s left to right, removes every size 1 and 2 piece as the front passes (a piece that has merged into size 3 stays), gives 2 points each, plays `wave_sweep` once and resets the meter. The meter does not fill during the celebration and a sweep adds nothing to it.
- AC-43. A sweep during the cooldown, with the waiting piece present, or while dropping does not lock input, the drop timer or the cooldown; the Wave slot is greyed for the 0.8 s.
- AC-44. A Pearl merge and a Shrink-caused merge feed the meter; a wave removal, a Pop and a Buoy hop do not.

**Save, reset, screens**
- AC-45. "Reset best score" with confirm sets the best score to 0 and changes **nothing** in coins, power-up counts or book. The developer "Reset progress" (with confirm) deletes the progress; "Grant 500 coins" adds 500.
- AC-46. A missing, corrupt or empty `progress.cfg` loads the `.bak` or the first-launch state without a crash or an on-screen error, and out-of-range values are clamped.
- AC-47. The playtest log lines have the 10 new columns of section 12 (the last is `arms_cancelled`) after the old ones, and an old log's lines are not rewritten.
- AC-48. **Menu (replaces M1 item 36).** The menu shows, in this order: the title, the best score (no coin balance, Board decision 2026-12-06: no coin balance on the menu), **Levels** (added by M3, above Play: m3-design 7.1 and M3-AC-45), Play and the row **Shop, Ocean Book, Settings**; no daily chest, ad button, Continue button or placeholder (**M4, Board 2026-12-07:** the row is **Shop, Book, Aquarium, Settings**, four buttons of 220 × 140 px with 24 px gaps, focus order Levels, Play, Shop, Book, Aquarium, Settings, as M4-AC-1; a round 136 px leaderboard button right of the best score appears only when `LeaderboardService.is_available()` is true, as M4-AC-48; the daily chest is never on the menu; there is still no ad button on the menu, and the Shop button's gold dot is not a button). Play's centre is at about 70% of the height (unchanged, at least two thirds of the width and 200 px tall), the row's centre is at about 82%, each button is at least 136 px tall, nothing is under the gesture bar or the notch at 1080 × 1920, 2400 and 2640. The entry total is 0.43 s and Home still locks the menu for 0.63 s.
- AC-49. **Game screen.** At 1080 × 1920, 2400 and 2640 the closed power-up button (132 px, under the Next porthole, above the limit line) and the open fan (three slots at least 132 px, on screen, above the limit line) do not overlap Next and its tag, the hint pill, the score, the Best pill, Pause or the drop timer ring; the top-centre hint pill stays inside x 462 to 832 and y 24 to 130; the Ocean Book toast is at the centre of the screen (its plate centred on the screen at the start, then floating up about 200 px at 1920) and catches no touch; there is no tilt button (Board 2026-12-06); the Pause overlay covers the tray.
- AC-50. A tap on the power-up button, on a slot or on the hint pill drops nothing; with the fan shut, a tap on the water or below the floor drops a piece.
- AC-51. **(Replaced, M4, Board 2026-12-07: M4-AC-24 to AC-31 and AC-59.)** No real-money price or purchase of coins exists anywhere in the build. Rewarded ads exist only through `AdService` and only behind a "Watch" button the player taps, on the three placements of m4-design 6.2 (Revive, +5 drops, daily chest); no ad appears by itself (M4-AC-27); a build without the ad plugin draws no ad button (M4-AC-26); a button is not drawn when no ad is loaded (M4-AC-25). The double-coins, extra-moves and free-power-up placements are cut and are never drawn. *The M2 text read: "No ad, ad button, ad SDK call, real-money price or purchase of coins exists anywhere in the build; the revive, double-coins and daily-chest placements are not drawn."*

**Twists**
- AC-52. In each of None, Tilt (Motion and Buttons), Tide and Both: a Pop, a Shrink, a Wave now and a book unlock each work as above; a Buoy's float height of 132 is above the line at its highest (130) in Tide.
- AC-53. In Tilt a lifted piece rises straight and a Jellyfish does not slide.

**Audio and feel**
- AC-54. The three new cues exist with the names `coin`, `wave_sweep`, `book_unlock`; they obey Sound off and play no game cue on the menu. `coin` plays at most 8 times in a count-up and once per purchase; `book_unlock` never plays while `whale_chord` plays.
- AC-55. Pop and Shrink use `drop_swap` (Shrink at pitch 0.8), arm and cancel use `ui_tap`; haptics of 30 ms (Pop, Shrink) and 60 ms (sweep) fire only with Haptics on.

**Game Over layout**
- AC-56. **Keeps M1 item 42 (Board decision 2026-12-05).** Game Over shows, top to bottom, Play again (primary), Home (secondary, directly below Play again, no button between them) and Shop (secondary, below Home, last). Play again is the largest and the highest of the three; Home and Shop are at least 136 px tall, in the lower half, and Shop is not larger than Home. Home goes to the menu in one tap and the menu's best score equals the Game Over best. Play again starts a game without showing the menu. Shop opens the Shop in one tap and Back returns to Game Over (AC-21).

---

## 14. Art list and UI list

### 14.1 For `game-artist`

Style: the existing sheet (`docs/art/style-sheet.md`): flat vector, thick navy `#2B2D42` outline, round, two tones. **Specials are not creatures and must not look like one: opaque, dark outline, no bubble** (the Buoy rule of M1 section 9, applied to all three).

| # | Asset | Notes |
| --- | --- | --- |
| 1 | **Buoy** (radius 6 units = 120 px) | Opaque, red and white bands, a ring on top, no bubble, no gloss arc. One 512 PNG, no bubble layers. A "clipped" pose is the same art placed against the piece by the engine. |
| 2 | **Pearl** (radius 5 = 100 px) | An opaque glossy pearl, white with a faint pink and blue tint, a small highlight, the navy outline, no bubble, no face. |
| 3 | **Jellyfish** (radius 8 = 160 px) | An opaque pastel dome with short tentacles that stay inside the collider circle, a face with the standard eye rule (the only special with eyes), the navy outline, no bubble. A second "warning" tint is done in the engine. |
| 4 | **Coin icon** | A round gold coin with a wave or a small shell in relief and no number, no "$"; 128 px canvas, colour (like `pause_button.svg`, not the one-colour icon rule), also a small 48 px version. |
| 5 | **Power-up icons** (3) | **Pop**: a bubble with a small burst. **Shrink**: two nested circles with inward arrows. **Wave**: a wave crest. Colour glyphs on the glass plate; one version each, with a one-colour navy variant for the Shop cards if the UI needs it. |
| 6 | **Menu icons** (3) | Shop (a small shell or a bag), Book (a closed book with a wave cover), and the existing gear. One-colour navy, the M1 icon rule. |
| 7 | **Ocean Book frame** | A page frame for the card and the page: a rounded panel with a ribbon for the name, a star for "n / 11". Can be built from the UI panel and ribbon already in the theme if the artist agrees. |
| 8 | **Locked silhouette treatment** | **No new art.** The engine tints the creature's `<species>_base.png` to flat `#2B2D42` (modulate) inside its normal bubble. The artist confirms the 11 shapes read (the silhouette sheet already tests this) and may ask for a flat export if a tint leaves an edge. |
| 9 | **"NEW" tag, lock and check icons** | Small, for the toast, the cards and the Shop's "full" state. |
| 10 | **Wave sweep band** | A translucent white band with a foam edge (one SVG, tiled vertically by the engine). |

### 14.2 For `ui-designer`

| # | Item | Notes |
| --- | --- | --- |
| 1 | **Power-up slot** (new component, `scenes/ui/components/power_up_slot.tscn`) | The glass plate, icon, count badge, armed lift, dim, shake, and the meter ring (used by the Wave slot only). |
| 2 | **Tray** | Three slots in the place of 8.2, in `hud.tscn`, as a child of the bottom layer (the tilt buttons it once shared are removed, Board 2026-12-06), so the Pause overlay covers it. |
| 3 | **Hint pill and toast** | The hint pill is a top-centre component (8.2). The toast is a separate plate at the centre of the screen that floats up while it fades (Board 2026-12-06; 8.2, 9.1). |
| 4 | **Coin pill** (new) | Used in the Shop (and Game Over); not on the menu (Board decision 2026-12-06: no coin balance on the menu). |
| 5 | **Menu row** | The three-button row; the Book dot. (M4, Board 2026-12-07: a row of four with the Aquarium button and its dot, m4-design 3.2.) |
| 6 | **Shop screen** | Three cards and the Buy button states of 3.6. |
| 7 | **Ocean Book list and page** | Cards, page, arrows, swipe; silhouette via a shader or modulate. |
| 8 | **Game Over additions** | The coin row, the book row, the Shop button below Home (8.6). |
| 9 | **Settings** | The two developer buttons (Reset progress, Grant 500 coins), hidden outside debug. |

**Existing components to reuse:** `PrimaryButton` (Play, Play again), `SecondaryButton` (the menu row, Back, Shop and Book as needed, and Home and Shop on Game Over), `IconButton` (the arrows), `ModalPanel` (the Shop, the page), `SectionHeader` (the Shop and book headers), `CreaturePreview` (the book art, the Next porthole, the toast picture), `ScoreDisplay` (the coin and "n / 11" numbers), the `HudPanel` and the Best pill language (the coin pill), the `TiltButton` glass look (the slots), the theme's gold (`GOLD`, `GOLD_DARK`) and navy tokens in `scripts/ui/ui_tokens.gd`, and `UiMotion` for press scale and entry. `SegmentedControl` and `ToggleSwitch` are not needed.

---

## 15. Task split proposal

In order. "After" is a dependency (a Paperclip blocker relation). **Parallel** tasks do not share files.

| # | Task | Owner | After | Rough Write set |
| --- | --- | --- | --- | --- |
| M2-01 | This design | `game-designer` | none | `docs/design/m2-design.md` |
| M2-02 | Add the M2 keys to `data/balance.json` (section 11) and a wording-only update of `docs/design/m1-design.md` for the overrides at the top of this file (section 9, items 17, 36 and 42, open question 18, the Revive placement text) | `game-designer` | M2-01 approved | `data/balance.json`, `docs/design/m1-design.md` |
| M2-03 | M2 audio spec for `coin`, `wave_sweep`, `book_unlock` and the changes of 9.2 | `game-designer` | M2-01 approved. **Parallel** with M2-02 | `docs/audio/m2-audio-spec.md` (new) |
| M2-04 | Art: the list of 14.1 and a style-sheet section | `game-artist` | M2-01 approved. **Parallel** | `art_src/**`, `assets/specials/**`, `assets/ui/art/**`, `docs/art/style-sheet.md` |
| M2-05 | Progress save and economy core: `progress.cfg` (10), the coin formula (2.1), the purchase, the book unlock rules (4.3), with tests. Pure scripts, no scene | `gameplay-programmer` | M2-02 | `scripts/common/progress_store.gd`, `scripts/common/economy.gd`, `tests/test_progress_store.gd`, `tests/test_economy.gd` |
| M2-06 | **Wave meter** (already running from M1 section 9; this file adds only the clarifications of 6.2 and 6.3: nothing-to-sweep, removal at the front, sources of merges) | `gameplay-programmer` | in progress | its own Task: `scripts/game/wave_meter.gd`, `scripts/game/game.gd`, its tests |
| M2-07 | Special pieces (5): queue roll, Buoy lift and hop, Pearl, Jellyfish, no timer for specials, loss rule exclusions | `gameplay-programmer` | M2-02, M2-04 (art), **M2-06** (both change `game.gd`) | `scripts/game/special_*.gd` (new), `scripts/game/piece.gd`, `piece_queue.gd`, `merge_rules.gd`, `loss_tracker.gd`, `drop_timer.gd`, `scripts/game/game.gd`, `tests/test_specials.gd` |
| M2-08 | Power-ups logic (3): arming, targeting, Pop, Shrink, Wave now, inventory use, no UI beyond a hook | `gameplay-programmer` | M2-05, M2-07 | `scripts/game/power_ups.gd` (new), `scripts/game/piece.gd`, `scripts/game/game.gd`, `tests/test_power_ups.gd` |
| M2-09 | Game screen UI: tray, slot, meter ring, hint pill and toast | `ui-designer` | M2-08, M2-04 | `scenes/ui/components/power_up_slot.tscn`, `scenes/ui/hud/hud.tscn`, `scripts/ui/hud/*`, `scripts/ui/components/*`, `scripts/ui/ui_tokens.gd` |
| M2-10 | Menu row, coin pill, Shop screen and the Game Over additions | `ui-designer` | M2-05, M2-09 (shared `ui_tokens.gd` and `ui.tscn`), M2-04 | `scenes/ui/main_menu/*`, `scenes/ui/shop/*` (new), `scenes/ui/game_over/*`, `scripts/ui/*`, `scenes/ui/ui/ui.tscn` |
| M2-11 | Ocean Book screens | `ui-designer` | M2-10 (shared `ui.tscn`), M2-05 | `scenes/ui/ocean_book/*` (new), `scripts/ui/ocean_book/*` |
| M2-12 | Wire it together: coins at game end and on abandon, book unlock hook and toast feed, Game Over earnings, the playtest log columns (12), the two developer buttons, audio cue names | `gameplay-programmer` | M2-08, M2-10, M2-11 | `scripts/game/game.gd`, `scripts/main/main.gd`, `scripts/common/playtest_log.gd`, `scripts/game/sound_stub.gd`, `scripts/ui/settings/*`, `tests/*` |
| M2-13 | Audio files into the build | `gameplay-programmer` | the Board's files, M2-12 | `assets/audio/**`, `scripts/game/sound_stub.gd` |
| M2-14 | QA pass on the acceptance list of section 13 in all four variants | `qa` | M2-12 | `docs/qa/**` |

Why this order: the **save and economy core (M2-05)** has no scene, so it runs beside the art and the specials. `game.gd` is touched by the wave meter, the specials, the power-ups and the wiring, so those four go **one after the other**. `ui.tscn` and `ui_tokens.gd` are touched by the three UI Tasks, so they go one after the other too. The Board's audio generation (plan ends 2026-12-09) needs M2-03 early; it is parallel and blocks nothing before M2-13.

---

## 16. Decisions for the Board, and open questions

**Board to confirm** (each has a proposal written into this file; change it and only the cited place changes):
1. **Buoy corrected (5.2).** The lifted piece hops to the queue (Next shows it) instead of bobbing and falling at the same x. Reason: four defects of the M1 text. If the Board wants the M1 behaviour, 5.2 returns to it and the loss-rule exclusion is still needed.
2. **The tray overlays the lowest 11 units of the pool (8.2).** The pool and the floor margin are the final Board layout of SOU-131 and there is no free band under the floor at 1080 × 1920.
3. **Starting inventory of 1 Pop, 1 Shrink, 1 Wave now (3.4)**, free, once. They are items, not coins. The alternative is none.
4. **Shop only from the menu and Game Over, not Pause (3.6).**
5. **One-tap purchase with no confirm (3.6).**
6. **Reset best score does not reset coins, power-ups or the book (10.3).**
7. **Coins are added when a game is abandoned too, and nothing is paid for a game killed by the system (2.3).**
8. **The daily chest, including its free 30 coins, is not in this round (1).** The menu band stays empty. **(M4, Board 2026-12-07: the chest ships in M4 as a 40-coin strip in the Shop, with an ad and no free version, decisions D7 and D19 of m4-design; the menu band still holds no chest.)**
9. **Director: pillar 4 reading.** "Never sells anything" is read as "never for money". The shop sells only for earned coins. If `director` or the Board reads it as "no shop at all", power-ups would have to be given instead of sold and sections 2, 3.6 and 8.3 change.
10. **Whale and blue whale are never power-up targets (3.2).**
11. **Specials roll at 9% (5.1).** Tuned by the log, target 4 to 8 per game.

**Open questions**
1. **Wave meter speed (6.5).** May give too many free waves. Decide with the M1 log `merges` column. Same as M1 question 10.
2. **Accessibility of the drop timer (M1 question 19).** **Closed by the Board on 2026-12-05:** the timer is off by default (and off in all of M2), so no relaxed mode is needed. Where a later M3 level turns the timer on, an armed power-up does not pause it on purpose (3.3).
3. **The book date format.** "5 Dec 2026" is shown in the local format; `ui-designer` decides the exact pattern once localisation exists.
4. **Fact text language.** English only in M2, like the rest of the UI.
5. **Menu Book label.** "Ocean Book" may not fit a 296 px button at the label size; "Book" is the fallback and is allowed.
6. **Coins for abandoned games and quit-farming.** A player can quit a good game at its peak with Home and still get the coins. This is intended (the score counted for the best too). The log has `quit` games with `coins_earned`; if it shows farming through Restart, add a minimum of `coins_min_drops` drops before a game pays.
7. **Stray arms at the tray (8.2).** The tray sits in the bottom centre, where a thumb lands by habit. A stray arm costs a drop tap and the cancel tap after it costs another. If the log shows more than 1 in 3 arms ending in `arms_cancelled`, move the tray or shrink the slots before the final test build.
