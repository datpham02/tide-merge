# Tide Merge: M3 design (level mode, difficulty, in-game events)

Status: draft for `director` review, then Board approval. Task SOU-153 (2026-12-06). Follows the Board request of 2026-12-06, `docs/vision.md`, `docs/design/m1-design.md` and `docs/design/m2-design.md`. Owner: `game-designer`.

**Wording update (2026-12-07, Task SOU-169): the Board decisions taken while M3 was built.** Wording only. Every rule below was decided and built before this update; this file now records it, and each changed place carries "(Board 2026-12-06)". No other rule or number changes. The eight decisions and the places they touch:
1. **No tilt buttons.** Tilt is phone motion only; the Settings choice "Tilt control: Motion / Buttons" is removed. The Board accepted that players who cannot tilt find tiers 5 and 6 harder. Rules list above (one thumb), sections 3.1, 4.6, 6.1, 6.3, 7.4, 7.8, 7.9, 17 (decision 13, question 2); criteria AC-20, AC-21, AC-54, AC-62.
2. **Level HUD.** The drops count is merged into the goal pill (one fixed width for every goal type and number); there is no separate drops chip. Sections 2.3, 7.4, 8.1, 14.2, 16 (M3-09); criteria AC-6, AC-18, AC-48.
3. **Home on both overlays.** Win: Next level, Try again, Levels, Home. Fail: Try again, Levels, Home, Shop. Sections 7.5 to 7.8, 14.2; criteria AC-49, AC-50, AC-51, AC-52.
4. **The Ocean Book toast** appears at the centre of the screen and floats up about 200 px while it fades (about 1.2 s); Reduce Motion is a plain fade. Sections 2.6, 7.4, 8.1; M2 4.4, 9.1 and their criteria (`docs/design/m2-design.md`).
5. **Ocean Current visuals.** The arrow band as built, plus a moving water band, streaks and a short surge at the gust start; force and timings unchanged. Sections 4.2, 7.4, 8.1; criteria AC-34, AC-34b (new), AC-48.
6. **Hungry shark and gifts as built.** Sections 2.7 (gift order), 5.2 (the denied visit); criterion AC-38. The rest of 5.2 and 5.3 already matches the build.
7. **Wave meter (M2).** Recorded in M2 6.2: a sweep does not lock input, one total score pop, a piece dropped behind the front stays. `wave_sweep_time_s` is `wave_sweep_s`. Nothing in this file changes.
8. **Main menu.** No coin balance (M2 8.1) and **Levels above Play** (already 7.1).

**M4 overrides (M4, Board 2026-12-07, `docs/design/m4-design.md`, wording-only Task SOU-176).** The Board approved the M4 design on 2026-12-07 (all decisions D1 to D20 as recommended). Where `docs/design/m4-design.md` differs from this file, **it wins**. The places it changes, each marked "(M4, Board 2026-12-07)" where it stands:
- **12.2 My Aquarium, 12.3 Leaderboard, 12.4 Rewarded ads and revive:** replaced by m4-design sections 2, 5 and 6. The reserved `[aquarium]` section and the ids `trophy_1` to `trophy_6` are used as m4-design 2.5 and 8.1 say; a tier trophy is owned if and only if its `tiers_paid` bit is set (m4-design 2.5).
- **7.6 Level fail overlay:** gets the two ad rows of m4-design 6.5 and 6.6: **Revive** (cause "Pile too high") and **+5 drops** (cause "Out of drops"), each its own row above Try again, drawn only when an ad is loaded and the caps allow it.
- **7.5 Level win overlay:** the clear that finishes a tier also shows a **Trophy row** next to the tier row (m4-design 2.5); the cues are the existing ones.
- **The "no ads" rule of this round (Rules, Section 1 "Not in"):** ends with M4. M3 as built still draws nothing for ads.
- **Decisions 16 to 18 (section 17):** all three are decided by the M4 design.

**What this file is.** The one design reference for the M3 core the Board asked for on 2026-12-06: a **challenge climb** (levels grouped in tiers), the **difficulty curve** that carries it, and the **in-game events** (the Ocean Current and the Food chain, the two mechanics never built). The twist mechanics already built (Tide, Tilt, the drop timer) become **level rules**. The rest of the M3 row of the vision (daily challenge, "My Aquarium", leaderboard) has short sections (12) that say how each connects to levels and whether it ships in M3. The programmer, UI, art and audio Tasks are written from it (section 16). Every number is a **starting value** and is expected to change after the playtest, like the M1 and M2 numbers. Numbers marked "estimate" come from the score and mass arithmetic of section 2.3 and from the M2 design's typical game; **no M1 or M2 playtest data was in the read set of this Task**, so nothing here is a measurement.

**What it overrides.** Where this file differs from M1 or M2 it wins for the items below; a wording-only Task brings those files in line (section 16, task M3-03).
- **M1 section 4.1 (hand-over of the drop timer).** Closed here: the timer is used in tiers 5 and 6, with the seconds of section 3.4, through the per-level override of the existing keys `drop_timer_enabled` / `drop_timer_s`. No new key. The "must be shown before the level starts" rule is met by the level start card (7.3).
- **M1 section 10 and M2 section 10.3 (Settings).** The player-facing "Twist variant" selector is **removed from release builds** and stays in debug builds (6.3). The normal (endless) game is always the plain game (variant None) in a release build.
- **M1 open question 12 (Food chain).** Answered here: it ships as a visitor **event**, not as a rule of the size chain (5.1).
- **M2 section 8.1 (main menu).** One button is added, **Levels**, in the band that M2 kept for the daily chest (7.1). Play and the row do not move.
- **M2 section 10.1 (`progress.cfg`).** `version` becomes 2 and the file gets new sections (9). Old files load unchanged.
- **M2 section 8.6 and the Pause overlay.** In **level mode only**, Game Over becomes the level win and level fail overlays and Pause gets a **Levels** button in place of Home (7.8, 7.9). Endless Game Over and Pause are unchanged.
- **`docs/vision.md` pillar 3** ("the water itself changes the situation ... whichever twist survives the M1 playtest") and the roadmap row M3 need a wording update after approval, because the twist now lives in levels and not in the endless game (decision 14, task M3-03). `director` to confirm the reading (section 17, decision 14).

**Rules for this round (Board, 2026-12-06, and the product rules that still bind).**
- **Difficulty comes from the levels, not from a mode switch.** No relaxed mode, no selectable Hard mode. The normal (endless) game has no drop timer (M1 revision 6) and **stays in the game**.
- **No energy, no lives, no gacha** (`docs/vision.md`). A failed level costs nothing and is retried at once.
- **Coins are earned only by playing** (M2). Levels pay coins for clearing and for stars, never for waiting, never for ads.
- **No ads, no ad-service code, no real-money purchase** in this round (`AGENTS.md` product rules 1 to 3). Two places where a later rewarded ad could attach are listed as an open question (12.4) and **nothing is drawn for them**. **(M3 only. M4, Board 2026-12-07: ads are built in M4, m4-design 6.)**
- **One thumb.** Every control is one tap or one hold; nothing needs a second hand. Tilt is the phone's own motion, with no button (4.6 note; Board 2026-12-06).
- **No copied references.** Every rule, level and name below is original; nothing is taken from another game's levels, art or look.
- **No violence** (vision, target player). The Food chain is a cartoon gulp of a bubble (5.2), with no bite marks, no remains and no death.

**Pillar check.**
1. *One thumb, instantly readable.* Every hazard is telegraphed with a shape that does not depend on colour or sound (arrow with chevrons; a silhouette and a marker on the target); the goal and the drops left are on the HUD; the rules of a level are on its start card, with a one-line explainer the first time each rule appears.
2. *Merges feel like a splash.* Merging is unchanged and is still the way to win; each new effect has its own splash and cue (section 8).
3. *The water moves, the player answers.* In levels the water moves in three ways (tide, current, a visiting shark) and the player answers each. Nothing is random: the piece order of a level is fixed by a seed (2.7) and every event runs on a fixed schedule with a telegraph. **Consequence for `director`:** the endless game is the plain game, so pillar 3 is carried by the levels (decision 14).
4. *Respect the session.* A level lasts 0.5 to 4.2 minutes by its drop budget (2.3); a failed level restarts in one tap; the timer exists only in tiers 5 and 6 and is announced before the level starts; nothing is sold for money.

---

## 1. Scope of this round

In: levels, tiers, goals, stars, rewards and progress (2), the difficulty curve and the 30 levels (3), the Ocean Current (4), the Food chain and the events (5), how it fits together and the Settings change (6), screens (7), feel and sound (8), save data (9), tunables (10), playtest log additions and the level playtest (11), short sections for the daily challenge, My Aquarium, the leaderboard and the ad hooks (12).

Not in (M3 only; ads, Revive, extra drops, the Aquarium and the leaderboard are built in M4, Board 2026-12-07, and a rewarded double-coins is cut there, m4-design 6.2): ads of any kind, the ad-service interface, Revive, extra drops, a rewarded double-coins, real-money purchases, a level editor, a story, a blue-whale-clear goal (2.2), new power-ups, new creatures, new special pieces, music.

**Recommended build order** (so the producer can cut by stage; the tasks are in section 16):
- **Stage A, the climb (tiers 1 to 3):** goals, drop budgets, stars, rewards, map, start card, level HUD, win and fail, Tide rule. No new mechanic: Tide and the timer code already exist. Playable end to end.
- **Stage B, the Current (tiers 4 and 5):** the Ocean Current, Tilt as a level rule, the drop timer in levels.
- **Stage C, the Food chain and tier 6:** the hungry shark, gift pieces, the combined tier.
- **Stage D (optional in M3):** the daily challenge. My Aquarium and the leaderboard are **after** M3 (section 12).

---

## 2. Levels

### 2.1 Shape of the climb

- **6 tiers of 5 levels = 30 levels** in M3 (decision 1). A level has an id `T-N` (tier, then number: `1-1` to `6-5`).
- **Linear.** A level opens when the one before it is cleared. The 5th level of a tier is its **finale** and opens the next tier. At first launch only `1-1` is open. A cleared level can be replayed at any time.
- **Stars never gate.** No star wall: a player who clears every level with one star reaches the end (2.4). Stars and coins are the reason to replay, not a price.
- **The endless game stays** exactly as it is (2.9). Levels are a second way to play, not a replacement.
- **Names of the tiers** (shown on the map and the start card): 1 Shallows, 2 Sandbar, 3 Tide Pools, 4 Open Water, 5 Kelp Reef, 6 The Deep.

### 2.2 Goals

A level has **one goal** and a **drop budget** (2.3). The goal is shown on the HUD (7.4) and on the start card (7.3).

| Goal | Data | Wins at the moment | Notes |
| --- | --- | --- | --- |
| **Score** | `score` = N | The score (the HUD number, wave points and whale bonus included) first reaches N. | The score counts merges as in M1. |
| **Make** | `size` = S (4 to 9; 4 and 5 only in tier 1) | A creature of size S is **created by a merge or by a Pearl**. | A Shrink result or a drop does not count. The creature does not have to stay. |
| **Survive** | `drops` = N (also the budget) | The N-th drop has been made and the pile is still legal when the end window (2.3) ends. | Used from tier 4, where the rules are the challenge. |
| *Clear whales* | not used in M3 | n/a | **Not shipped.** One blue whale needs at least 1,024 plankton-equivalents of mass, which is 253 drops at the base mix (2.3), about 9 minutes, past the 2 to 5 minute session. A whale (size 10) needs 127 drops, 4.4 minutes of perfect play. The goal type is not built; open question 1. |

Win order inside a frame: taps and power-ups, then the goal check, then the loss check, then the drop timer and the events. **A win beats a loss in the same frame** (a merge that makes the goal piece is processed with the tap that caused it).

### 2.3 Drop budget and the end of a level

- **Every level has `drops_max`.** A drop is a tap drop or an auto-drop (M1 section 4). A piece that a Buoy returns to the queue is not a new drop; the budget counts pieces dropped.
- The **drops count** in the goal pill (7.4; Board 2026-12-06: no separate drops chip) shows `drops_max − drops`. At `drops_warn_at` = 5 or fewer the drops part turns to the amber of the HUD (not the red of the limit line) and pulses (a gentle grow at 2 Hz, so it does not rely on colour alone).
- **Out of drops.** When the last drop is made, no new waiting piece appears and Next shows an empty porthole. After the cooldown that follows that last drop ends (its first contact or `drop_cooldown_max` = 0.6 s) an **end window** of `level_end_window_s` = 3.0 s runs. In the window the game goes on as usual (merges, power-ups, the loss rule, the tide). A tap drops nothing and is not kept.
  - Goal met during the window: **win** (Score and Make win at once; Survive wins when the window ends).
  - The window ends with the goal unmet: **fail, "Out of drops"** (Survive cannot fail this way: it wins).
  - The loss rule can end the window earlier: **fail, "Pile too high"**.
- **Why a budget.** (a) It bounds a level to a known length (pillar 4). (b) It is the pressure of a level with no timer: the player has a fixed number of moves, so a careless drop costs a move. (c) It makes retries comparable.
- **Length.** About 2.1 s per drop for a typical player (M2 section 2.2: 100 drops in 3.5 minutes) and about 1.2 s for a fast one. `level_drops_max_limit` = 120, so the longest level is about 4.2 minutes, inside 2 to 5. Level 1-1 (15 drops) is about 30 seconds.
- **Mass arithmetic used to set budgets** (estimate, from the M1 numbers). A creature of size *s* holds 2^(*s*−1) plankton-equivalents of mass; merges keep mass. The mean mass of one drop at the base weights (30, 28, 20, 14, 8) is 4.06. So making size *s* needs at least ceil(2^(*s*−1) / mean mass) drops with perfect play: size 6: 8, size 7: 16, size 8: 32, size 9: 64, size 10: 127, size 11: 253. The typical player yields about **2.96 score per mass unit** (the M2 typical game: 1,200 score from 406 mass); the most any play can yield is 3.92. So a typical player scores about 12 per drop at the base mix and the cap is 13.8 per drop (3.4 per unit).
- **Authoring rule (data check, 3.5).** For a Make level: `drops_max` ≥ 1.8 × minimum drops at the level's own mix. For a Score level: `score` ≤ 3.4 × mean mass × `drops_max`. These are floors for the data, not targets; the targets are the first-try clear rates of 11.2.

### 2.4 Stars

Three **independent badges** per level (decision 2). Each is earned on any attempt, saved as the best over all attempts (a union), and shown on the map.

| Star | Condition | How the player sees it |
| --- | --- | --- |
| ★ **Clear** | The level is won. | A gold star on the card and the node. |
| ★ **No power-ups** | The winning attempt used no item from the inventory: no Pop, no Shrink, no Wave now, and not the free assist Pop (2.6). The **free wave of the full meter is allowed** (it is earned by merging). | A star with a crossed power-up icon. |
| ★ **Calm water** | The limit-line warning (M1 section 5, the red flash from 0.5 s of the loss timer) **never started** during the winning attempt. | A star with a small wave icon. |

Why these two: both are readable without text and both are skill, not luck. "No power-ups" asks for restraint without forbidding a tool the player bought; "Calm water" asks for a pile that is never in danger. Neither depends on a number the player cannot see. The three slots are shown on the start card with their icons, so the conditions are known before play.

### 2.5 Failing and retrying

- A level fails in exactly two ways: **the pile stays above the line** (the M1 loss rule, unchanged) or **out of drops with the goal unmet** (2.3). Nothing else fails a level: not the timer, not an event, not time.
- **Retry is free and instant.** The fail overlay's primary button, **Try again**, restarts the level at once with the **same seed** (2.7), so the same pieces come in the same order and the player can learn the level. No lives, no energy, no wait, no limit. Restart in Pause does the same.
- **Attempts are counted** (`t_<id>`, section 9) for the log and for the assist.
- **The assist (decision 6).** After `level_assist_after_fails` = 3 failed attempts in a row on the same level (`f_<id>`), every next attempt starts with **one free Pop** in the fan, marked with a small gift ribbon. It is **not** added to the inventory; it is gone at the end of the attempt, used or not. Using it counts as a power-up use for the ★ No power-ups. The counter clears on a clear of that level. The start card says nothing about it; the fan shows it. Why: a casual player stuck on one level is told by the game that help exists, without lives and without a gift of coins. No other help is given.
- A level abandoned from Pause (Restart or Levels) is logged `quit` and counts as no fail for the assist (the player chose to leave).

### 2.6 Rewards in coins

Coins from levels are **first-time rewards only** (decision 5). They are paid once, at the moment the matching bit is first saved, in the same write (9.2).

| Event | Coins | Starting values |
| --- | --- | --- |
| First clear of a level | `level_clear_coins[tier]` | 15, 20, 25, 30, 40, 50 |
| Each bonus star earned for the first time (★ No power-ups, ★ Calm water) | `level_star_coins[tier]` each | 5, 5, 8, 8, 10, 12 |
| First time all 5 levels of a tier are cleared (paid with the 5th clear) | `tier_clear_coins[tier]` | 25, 30, 40, 50, 60, 100 |

- **Replays pay nothing.** A failed attempt pays nothing. The M2 formula (score, creature bonus, whale clears; M2 2.1) is **not** used in level mode. So there is no coin farm: the only repeatable coin source stays the endless game, whose rate is unchanged.
- **Sizing.** The whole climb pays 5 × (15+20+25+30+40+50) = 900 for clears, 10 × (5+5+8+8+10+12) = 480 for stars, 305 for tiers: **1,685 coins**, about 44 typical endless games (estimate: 38 coins a game, M2 2.2). All nine power-ups at the cap cost 585 (M2 3.4), so the climb funds the shop several times over without making endless pointless. A clear takes 0.5 to 4 minutes and pays 15 to 50 coins, in line with the endless rate of about 11 coins a minute.
- **Ocean Book** unlocks work in levels as in endless (the same rule, the same toast, M2 4.3): a creature that enters the pool for the first time unlocks its entry and pays its coins. The toast is the one of M2 4.4 (Board 2026-12-06): at the centre of the screen, floating up about 200 px while it fades, about 1.2 s; with Reduce Motion a plain fade. It is not in the top bar, so it does not meet the goal pill (7.4).
- The best score (menu and HUD "Best") is the endless best. Level attempts never change it.

### 2.7 One seed per level: the same pieces every attempt

- Each level carries an integer `seed`. A level's pieces come from one random stream started with that seed: the n-th piece to enter the queue is always the same, specials included (the roll of M2 5.1 and the weighted draw of M1 section 4 use this stream). The opening is still 1, 1, 2. A piece a Buoy returns to the queue does not use the stream.
- **Why (pillar 3).** The level is a puzzle with a known order, so a loss teaches something. The physics is not deterministic (taps and timing differ), only the order of the pieces is. The endless game is **not seeded** (it stays random, as today).
- **Gift pieces.** A level may list `gifts`: at the n-th piece to enter the queue, the piece is the stated special (Pearl or Buoy) instead of the draw (5.3). It shows in Next like any piece. As built (Board 2026-12-06): a gift uses no random number, so it never shifts the order of the other pieces; the piece just before a gift is never rolled special, so Next and the waiting piece are never two specials (the M2 5.1 rule holds).

### 2.8 Specials, power-ups and the wave meter in levels

- **Specials** are on in every level with the endless chances (M2 5.1), from the seeded stream, unless a level sets `specials` false. The 3.5 data check does not count them in the budgets, so the slack of 1.8 is the margin.
- **Power-ups, the Shop and the inventory** are shared with the endless game. Every power-up works in every level as in M2 (arm, then tap). Power-ups do not work during the level win celebration, in Pause, and on the overlays. They **do** work in the end window of 2.3.
- **The wave meter** starts at 0 in every attempt, as in every game (M2 6.1).
- **Coins from the formula** are not paid (2.6). The score still counts, for Score goals and for the HUD.

### 2.9 What the endless game keeps

Tap **Play** on the menu: exactly the M2 game. No goal, no drop budget, no seed, no rules (variant None in a release build), no timer, the best score, the coins of M2 2.1, the Game Over screen of M2 8.6, the Pause of M1. The endless game is where a player earns coins at a steady rate, practises, and chases a high score. **Nothing in M3 changes its numbers.**

---

## 3. Rules, the difficulty curve, and the 30 levels

### 3.1 The rules a level can turn on

A level's **rules** are data. A rule is a condition of the whole level; an **event** is something that happens at a moment (section 5). The six:

| Rule | State today | In a level |
| --- | --- | --- |
| **Tide** (M1 section 7) | Built | `tide`: a preset of 3.3 (low, high, period). The line follows it; start phase high. |
| **Tilt** (M1 section 6) | Built | `tilt` true: tilting by the phone's motion is on (Board 2026-12-06: there are no tilt buttons and no Setting for them). False: no sampling. |
| **Drop timer** (M1 section 4) | Built behind the flag | `drop_timer_s` > 0 turns it on with that many seconds (the override of M1 4.1). 0 or absent: off. |
| **Ocean Current** (new) | New | `current`: strength, interval, first time, pattern (section 4). |
| **Hungry shark** (new, the Food chain event) | New | `shark`: interval and first time (section 5). |
| **Spawn mix** | Weights exist | `mix`: a named set of the five drop weights (3.3). |

Tilt is a **tool, not a hazard**: it gives the player a way to push the pool, and from tier 5 it is the answer to the Current. The hazards are Tide, Current, shark and the timer; the **hazard cap** per tier limits how many a level may combine (3.5).

### 3.2 The tiers

| Tier | Name | New in this tier | Hazards in its levels | Goals | Mix | Timer |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Shallows | Goals and drop budgets | none (cap 0) | Make 4 to 6, Score | gentle | off |
| 2 | Sandbar | The hungry shark; gift pieces | shark only (cap 1) | Make 6 to 7, Score | base | off |
| 3 | Tide Pools | The tide | Tide only (cap 1) | Make 7 to 8, Score | base | off |
| 4 | Open Water | The Ocean Current; Survive | Current, and Tide with it in the finale (cap 2) | Make 7 to 8, Score, Survive | lively | off |
| 5 | Kelp Reef | Tilt as the answer to the current; the timer | Current, shark, timer (cap 3, only the finale reaches 3) | Make 8, Score, Survive | heavy | 5-4: 8.0 s, 5-5: 7.0 s |
| 6 | The Deep | All rules together | Tide, Current, shark, timer (cap 4, only the finale reaches 4) | Make 8 to 9, Score, Survive | crowded | 7.0 s down to 5.0 s |

**One new thing per tier.** Tier 1 teaches goals; tier 2 the hungry shark; tier 3 the tide; tier 4 the current; tier 5 the tilt answer and the timer; tier 6 the combination. A rule appears on a start card with a one-line explainer the first time (7.3).

### 3.3 The numbers that rise

| Tier | Timer s | Current strength (g) and interval s | Tide (low to high, period s) | Tide peak speed (units per s) | Shark interval s | Mix (mean mass per drop) | Budget slack on Make goals (drops over perfect) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | off | none | none | none | none | gentle (3.34) | 3.6 to 5.0 |
| 2 | off | none | none | none | 30, 28, 25 | base (4.06) | 2.8 to 3.5 |
| 3 | off | none | gentle 107 to 123, 60; standard 100 to 130, 45 | 0.84; 2.09 | none | base (4.06) | 2.5 to 3.3 |
| 4 | off | 1 (0.10 g) at 20 and 18; 2 (0.18 g) at 18, 16 | gentle in 4-5 | 0.84 | none | lively (4.48) | 2.6 to 3.7 |
| 5 | 8.0, 7.0 | 2 and 3 (0.28 g) at 14 to 20 | none | none | 30 | heavy (4.98) | 2.7 to 3.1 |
| 6 | 7.0, 6.5, 6.0, 5.5, 5.0 | 1 to 3 at 12 to 20 | gentle, standard, fast (100 to 130, 36) | 0.84; 2.09; 2.62 | 25 and 28 | crowded (5.40) | 2.1 to 2.8 |

- **Tide peak speed** = (high − low) / 2 × 2π / period, in units per second.
- **Spawn mixes** (weights of sizes 1 to 5): **gentle** 34, 30, 20, 12, 4 · **base** 30, 28, 20, 14, 8 (the file's `drop_weight`s) · **lively** 28, 26, 20, 16, 10 · **heavy** 26, 24, 20, 17, 13 · **crowded** 24, 22, 20, 19, 15. A later mix gives larger pieces more often: more mass per drop, and pieces that are harder to place. Score targets in 3.4 are set from the mix's mean mass, so a heavier mix does not make a score goal easier.
- **Timer** values are chosen against the M1 playtest range (4 to 8 s, M1 section 4). The floor in M3 is 5.0 s, the M1 default; 4.5 or lower needs the playtest (decision 11).
- **Current strength** never exceeds the Tilt's own maximum 0.35 g, so a player who tilts the full way can always overpower the current (data check, 3.5).

### 3.4 The 30 levels

All values are **starting values**. Drops are `drops_max`. "Timer" is `drop_timer_s` (a dash is off). Current is "strength / interval s" with the pattern right, left, right, left, ... unless stated. Shark is the hungry shark's visit interval in seconds (first visit at 20 s); it is not the size-9 Shark creature, which appears only in the Goal column of `6-3` and `6-5`. Tide: **G** gentle, **S** standard, **F** fast (3.3). **Tilt** is on in every level of tiers 5 and 6. Gifts are "piece@n" (the n-th piece to enter the queue). `seed` = 1000 × tier + 10 × number (so `3-2` is 3020).

| Id | Goal | Drops | Mix | Tide | Current | Shark | Timer | Gifts |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1-1 | Make 4 (Clownfish) | 15 | gentle | – | – | – | – | – |
| 1-2 | Score 100 | 20 | gentle | – | – | – | – | – |
| 1-3 | Make 5 (Puffer) | 20 | gentle | – | – | – | – | – |
| 1-4 | Score 230 | 30 | gentle | – | – | – | – | – |
| 1-5 | Make 6 (Turtle) | 36 | gentle | – | – | – | – | – |
| 2-1 | Score 460 | 45 | base | – | – | – | – | – |
| 2-2 | Make 6 (Turtle) | 28 | base | – | – | – | – | Pearl@12 |
| 2-3 | Make 7 (Octopus) | 56 | base | – | – | 30 | – | – |
| 2-4 | Score 540 | 50 | base | – | – | 28 | – | – |
| 2-5 | Make 7 (Octopus) | 44 | base | – | – | 25 | – | – |
| 3-1 | Score 490 | 45 | base | G | – | – | – | – |
| 3-2 | Make 7 (Octopus) | 52 | base | G | – | – | – | – |
| 3-3 | Score 680 | 60 | base | S | – | – | – | – |
| 3-4 | Make 8 (Dolphin) | 80 | base | S | – | – | – | – |
| 3-5 | Score 900 | 75 | base | S | – | – | – | Pearl@40 |
| 4-1 | Make 7 (Octopus) | 56 | lively | – | 1 / 20 | – | – | – |
| 4-2 | Score 660 | 55 | lively | – | 1 / 18 | – | – | – |
| 4-3 | Make 8 (Dolphin) | 85 | lively | – | 2 / 18 | – | – | – |
| 4-4 | Survive 60 | 60 | lively | – | 2 / 16 | – | – | – |
| 4-5 | Make 8 (Dolphin) | 76 | lively | G | 2 / 16 | – | – | Buoy@30 |
| 5-1 | Score 840 | 60 | heavy | – | 2 / 18 | – | – | – |
| 5-2 | Make 8 (Dolphin) | 80 | heavy | – | 3 / 20 | – | – | – |
| 5-3 | Survive 70 | 70 | heavy | – | 2 / 14 | 30 | – | – |
| 5-4 | Make 8 (Dolphin) | 70 | heavy | – | 2 / 16 | – | 8.0 | – |
| 5-5 | Score 1180 | 80 | heavy | – | 3 / 18 | 30 | 7.0 | Pearl@50 |
| 6-1 | Make 8 (Dolphin) | 66 | crowded | S | 2 / 18 | – | 7.0 | – |
| 6-2 | Survive 90 | 90 | crowded | – | 2 / 14 | 28 | 6.5 | – |
| 6-3 | Make 9 (Shark) | 120 | crowded | G | 1 / 20 | – | 6.0 | – |
| 6-4 | Score 1680 | 100 | crowded | F | 2 / 14 | – | 5.5 | – |
| 6-5 | Make 9 (Shark) | 100 | crowded | S | 3 / 12 | 25 | 5.0 | Pearl@45, Buoy@70 |

**Read it as.** Time per level: 1-1 about 30 s; a tier 3 level 1.6 to 2.8 minutes; 6-3 about 4.2 minutes. Score goals are set from the mix: ratio = score / (2.96 × mean mass × drops): 1-2: 0.51, 1-4: 0.77, 2-1: 0.85, 2-4: 0.90, 3-1: 0.90, 3-3: 0.95, 3-5: 1.00, 4-2: 0.90, 5-1: 0.95, 5-5: 1.00, 6-4: 1.05 (a ratio of 1.0 is a typical player's yield with no loss). Make goals have slack k = drops / perfect drops (3.3 table). **The level that teaches a rule is the first one in its tier with that rule and is the easiest of the tier on goal ratio** (1-1, 2-3, 3-1, 4-1, 5-1).

### 3.5 Data checks (a test, run on `data/levels.json`)

A level that breaks one is rejected; the test names the id.
1. Ids are unique, `1-1` to `6-5`, five per tier, `seed` unique.
2. Make: `drops_max` ≥ `level_min_slack_make` (1.8) × ceil(2^(size−1) / mean mass of its mix). Score: `score` ≤ `level_max_score_per_unit` (3.4) × mean mass × `drops_max`. Survive: `drops_max` = `drops`.
3. `drops_max` ≤ `level_drops_max_limit` (120).
4. Hazards (Tide, Current, shark, timer) per level ≤ `tier_hazard_cap[tier]` = 0, 1, 1, 2, 3, 4.
5. Current: strength in 1 to 3, `current_strength_g[strength]` ≤ `tilt_max_lateral_g`, `interval_s` ≥ `current_interval_min_s` (8), `first_s` ≥ `current_first_delay_s` (12).
6. Shark: `interval_s` ≥ `shark_interval_min_s` (20), `first_s` ≥ `shark_first_delay_s` (20).
7. Timer: `drop_timer_s` > `drop_timer_warn_s` (1.5) and > `auto_drop_resume_min_s` (1.0), and ≥ `level_timer_min_s` (5.0).
8. Tide: `tide_low` < `tide_high`, both inside 100 to 130 (the `buoy_float_height` of 132 must stay above the high tide).
9. A gift's piece is `pearl` or `buoy`, and its index is ≥ 4 (never in the opening) and ≤ `drops_max`.
10. The `daily` list names existing level ids only (12.1).
11. The first id of the `daily` list is the level that opens the daily challenge (12.1): its level index is the lowest index in the list. Then at least one id is eligible whenever the card shows.

---

## 4. Ocean Current (new)

### 4.1 What it is

At set intervals a **current** pushes the whole pool to the left or to the right for two seconds. An **arrow** announces each gust two seconds ahead, with its direction and its strength. The player answers by moving the pile first (merging down, placing a piece against the wall that will hold it), or by tilting against it (tier 5 on).

### 4.2 Exact rules

| Rule | Value |
| --- | --- |
| Level data | `current`: `strength` (1 to 3), `interval_s`, `first_s` (default `current_first_delay_s` = 12), `pattern` (default right, left, right, left, ...). |
| Gust k starts at | `first_s` + (k−1) × `interval_s` of **level time** (4.3). |
| Telegraph | The arrow is shown from `current_warn_s` = 2.0 s **before** the gust starts, with `current_warn` (cue) at its start. The arrow points the way the pool will be pushed; 1, 2 or 3 chevrons show the strength. |
| Gust | Lasts `current_duration_s` = 2.0 s: a ramp up over `current_ramp_s` = 0.3 s, a hold, a ramp down over 0.3 s. |
| Force | A sideways acceleration of `current_strength_g[strength]` × the vertical gravity, applied to every **free pool piece**: 0.10, 0.18 or 0.28 of gravity for strength 1, 2, 3 (Tilt's maximum is 0.35). The same force as Tilt's lateral gravity (M1 section 6), so it rolls pieces along the floor and into each other. |
| Direction | Positive is to the right. After a gust the pool is not pulled back; the pieces stay where they came to rest. |
| What it never pushes | The **waiting piece** and the **Next piece**; a piece that has **not yet made its first contact** (a falling piece: so **a tap always lands at the tapped x**); a **Jellyfish** (it is a static body); a piece **lifted by a Buoy** (it rises straight); a piece in its merge shrink. |
| What it pushes | Every other piece in the pool, including a **Pearl** and a **Buoy** that has not clipped on. |
| Loss rule | **The loss timer does not advance** while a gust is active and for `current_settle_grace_s` = 1.5 s after it ends (it is frozen, **not reset**). A pile pushed against a wall stands higher than a spread one; the grace gives the player the moment to answer. No other loss rule changes: a piece the gust is moving is faster than `settle_speed` and is not counted anyway. |
| With Tilt | The two forces **add**. A full tilt against strength 3 leaves 0.07 g, so the player can always win against the current; with the tilt the same way it doubles. |
| With the Tide | Independent. The line moves, the pool moves. |
| On screen (Board 2026-12-06) | The arrow band as in 7.4, **plus** a visible **moving water band** (a light sea-white wash over the band's whole width, with brighter stripes that drift the push direction), **bubble streaks** that cross the water in the push direction during the gust, and a **short surge** at the gust start (the band flashes brighter for about 0.2 s and half of the streaks burst in at once). It is cosmetic: the force (`current_strength_g`) and every timing of this table are **unchanged**. Details and limits in 7.4 and 8.1. |

### 4.3 The level clock

Current, shark and gift timing run on the **level clock**: play time since the level started, in seconds. It is **frozen** in Pause, in Settings opened from Pause, in the background, in the blue whale celebration, in the level win celebration and in the Game Over and fail sinks. It does not run on the menu or the map. Restart resets it. (The tide keeps its own phase as in M1.)

### 4.4 Fairness

- **Always telegraphed.** No gust starts without its arrow for the full 2.0 s, even after a pause: the arrow's remaining time freezes with the clock.
- **Not at the start.** No telegraph starts until the opening pieces (the first 3) have been dropped, and none before `first_s` of level time.
- **One telegraph at a time** (5.4): a gust that would warn while a shark warns, or the other way round, is delayed.
- **A gust never ends a game by itself.** The loss grace above plus the settled-speed rule make it so: the worst a gust does is leave the pile in a worse shape and give the player a 2.0 s loss timer after the grace.
- **A tap lands where it is tapped**, always (no push before first contact).
- **Readable without sound or colour.** The arrow and its chevrons carry direction and strength; the cue helps and is not needed.

### 4.5 Interaction with everything else

| With | What happens |
| --- | --- |
| **Pop, Shrink, Wave now** | Work as usual during a gust. An armed slot stays armed. A moving piece is harder to hit; the touch point picks as in M2 3.3. |
| **Wave sweep** | Unaffected by the gust; the sweep removes pieces as its front passes. |
| **Blue whale celebration** | Cancels an active gust and a pending arrow. The schedule goes on after, on the level clock. |
| **Drop timer** | Runs on. A gust and the timer's warning can be on screen together; that is a level's design (tier 5 and 6), not a bug. |
| **Specials** | Pearl and unclipped Buoy are pushed; Jellyfish is not; a lifted piece is not. |
| **Coins, book, score** | Nothing: a gust gives and takes nothing. |

### 4.6 Note: Tilt is phone motion only (Board 2026-12-06)

There are **no tilt buttons** and no "Tilt control: Motion / Buttons" choice. In a Tilt level the player tilts the phone, with the same hand that holds it, between and during drops; every tap is one thumb. The Board accepted the cost: **a player who cannot tilt (a phone with no accelerometer, or a player who cannot tilt it) finds the levels of tiers 5 and 6 harder**, because they lose the answer to the Current (3.5 check 5 only guarantees that a full tilt overpowers a gust; without a tilt the pile is moved by the gust alone). Nothing is added for them: no tilt button, no easier level, no skip. QA clears each level of tiers 5 and 6 once by tilting the phone (AC-62).

---

## 5. Food chain and events

### 5.1 Permanent rule or event? (decision 7)

The Board asked to compare. The Food chain idea: now and then the shark eats a small creature next to it; it clears space but can eat the pair you were about to merge.

| | **Permanent rule** (the size-9 shark in the pool eats a smaller neighbour) | **Event** (a hungry shark visits the pool) |
| --- | --- | --- |
| When it happens | Whenever a Shark piece is in the pool. A Shark needs 64 drops of mass: rare, or absent, in a 2 to 4 minute level. | On a schedule the level sets: every 25 to 30 s from the first visit. |
| Telegraph | Needs one added for every shark piece, every time; hard to make clear. | One telegraph of 3.0 s with a marker on the target. |
| Randomness | Which neighbour, when: random or a hidden rule. | None: a fixed schedule and a visible target rule. |
| Effect on the chain | Gives the size-9 piece a second behaviour and a new contact rule (today a touch between different sizes does nothing, M1 section 3). | None: the size chain is untouched. |
| Readability (pillar 1) | Poor: a hidden rule on one creature. | Good: a silhouette, a marker, a countdown. |
| Control for the player | Low. | High: merge the marked piece first, or let it go. |
| Build cost | A contact rule, a state per shark, tests for every pairing. | One scheduler entry, one target query, one removal, one animation. |

**Recommendation: ship it as an event.** The shark is a **visitor**, not the size-9 creature. A permanent rule is rejected (hidden, rare, random), and the size-9 creature keeps its role as a step in the chain.

### 5.2 The hungry shark

A visit has four steps.

1. **Warning, 3.0 s** (`shark_warn_s`). At the start the game picks the **target** (5.2 target rule) and shows: a dark shark **silhouette** gliding in over the pool from the entry wall, a **marker** (a ring and a small fin icon) on the target, and the cue `shark_warn`. The silhouette follows the target's x for the 3.0 s. The marker follows the piece if it moves.
2. **Bite** (`shark_bite_s` = 0.35 s). At 3.0 s the shark surges to the target; the piece is **gulped**: its bubble pops with a small burp of 8 bubbles, the cue `shark_gulp` plays, and the haptic `haptic_bite_ms` = 40 ms fires. The piece is removed. It gives **no score, no coins, no combo step, no meter, no book count** (like Pop, M2 3.2).
3. **Leave** (`shark_leave_s` = 0.6 s). The shark swims out through the far wall. Nothing locks: input, physics, the timer and the loss rule run all through the visit.
4. **Denied.** If the target is gone before the bite (it merged, was popped, swept, or grew past the size limit) the shark still arrives, finds nothing, shrugs and leaves (0.6 s) with `ui_tap` at pitch 1.4, and the visit counts as **denied**. No penalty and no bonus. As built (Board 2026-12-06): the arrival takes the same 0.35 s as a bite (the round pose with its mouth **closed**, a small tilt to each side, no burp bubbles), then the 0.6 s leave of step 3; the cue plays at the arrival. The visit holds the scheduler for the same 3.0 + 0.35 + 0.6 s whether it bit or was denied (5.4).

**Target rule (deterministic, visible).** The entry wall alternates left, right, left, ... (the first visit from the left). Among the pieces in the pool that are eligible, the target is the one whose **centre is nearest to the entry wall** (ties: the lower piece, then the lower id). Eligible: a creature of size 1 to `shark_target_max_size` = 4 that is in the pool, **has made first contact** (not falling), is not lifted, is not in its merge shrink and is not being removed. **Immune, never targeted:** every special (Pearl, Buoy, Jellyfish), the waiting piece, the Next piece, any creature of size 5 or more (the puffer and everything larger: too big to swallow, and the whale is the player's goal), a falling piece. **No eligible piece:** no visit starts; the schedule retries after `shark_retry_s` = 6.0 s.

**The marker is a decision.** The player sees the piece that will be eaten 3.0 s ahead. They can **merge it** (the best answer when it has a partner: both become one bigger piece and the shark leaves hungry), **ignore it** (a free tidy-up when it is a plankton lying in a bad place), or **move the nearest-to-the-wall piece** by placing others, which is a puzzle of its own. The cost the Board described is real (the shark can take half of a pair), and it is fair because it is telegraphed and answerable.

**Look.** Cute: the shark is a soft navy silhouette in the water, then, for the bite, a round shark with its mouth open in a big "O". The eaten piece pops like a bubble. No teeth, no bite marks, no remains, no blood.

### 5.3 The event list (decision 8)

| # | Event | Rule in one line | Frequency | Warning | Ship in M3? |
| --- | --- | --- | --- | --- | --- |
| E1 | **Hungry shark** | Eats one small piece, 5.2. | Every 25 to 30 s from 20 s, from tier 2. | 3.0 s: silhouette and marker | **Yes** |
| E2 | **Current gust** | One gust of the Current, section 4. It is the same system: a level's `current` schedules gusts; there is no second implementation. | Every 12 to 20 s from 12 s, from tier 4. | 2.0 s arrow | **Yes** (as the Current rule) |
| E3 | **Gift piece** | The n-th piece to enter the queue is a Pearl or a Buoy chosen by the level. | 1 or 2 per level, in 6 levels. | It shows in Next, one drop ahead, with a short sparkle and a ring around Next (1.0 s). | **Yes** |
| E4 | **Plankton bloom** | For 10 s the water glows and every merge scores double. | Not scheduled. | A glow 2 s ahead. | **No, later.** It changes score goals, which the budgets of 3.4 assume. |
| E5 | **Slack water** | For 10 s the tide and the current pause and the surface goes flat (a breather in tier 6). | Not scheduled. | A flat-water cue 2 s ahead. | **No, later.** Only worth building if tier 6 tests too hard. |

E3 is the Board's "bonus moment": a scripted rescue the player sees coming. E4 and E5 are written here so a later round can pick them up; no tunable is added for them.

### 5.4 The scheduler and the fairness rules (all events)

- **Level data** gives each event a first time and an interval of level time (4.3). The k-th gust or visit is on the original grid even if an earlier one was delayed.
- **One telegraph at a time.** If a telegraph would start while another is warning or active (a gust: its 2.0 s of arrow plus 2.0 s of gust; a visit: its 3.0 s plus the bite and leave), the later one is **delayed** until the first has ended plus `event_gap_s` = 1.0 s, at most `event_defer_max_s` = 6.0 s; past that it is **skipped**, never shown late and never doubled.
- **Not in the opening.** No telegraph starts until the first 3 pieces have been dropped.
- **Never during** Pause, the whale celebration, the win celebration, the end window of a fail, or a sink. An event in progress at the start of the whale celebration is cancelled; the schedule goes on after, on the level clock.
- **Order in a frame:** taps and power-ups, the goal check, the loss check, then events (so a bite never "wins" against a power-up used in the same frame, and never causes a loss in that frame).
- **A target is never taken without its full 3.0 s warning**, including after a pause (the warning freezes).
- **No event moves a falling piece, the waiting piece or Next.** A tap lands where it is tapped, in every level.
- **Telegraph shapes are not colours.** Marker: a ring with a fin icon, **not white** (the armed-power-up ring is white), **not the limit line's red**, not the timer's warning colour. Arrow: direction and chevrons.
- **Reduce Motion** (the M1 setting): the arrow and the marker stay; the stream particles of the gust and the shark's glide are cut to a plain fade.

---

## 6. How it fits together

### 6.1 Interaction table (rules and events against the M2 features)

| | Power-ups | Specials | Wave sweep and meter | Blue whale celebration | Loss rule | Coins and book |
| --- | --- | --- | --- | --- | --- | --- |
| **Tide** | Work. Same-frame rule of M2 3.5. | Buoy float 132 stays above the high tide (check 8). | Unchanged. | Line paused (M1). | Uses the current line. | Unchanged. |
| **Tilt** | Work (M2 3.3). There is no tilt button to hold (Board 2026-12-06). | Jellyfish not pushed; lifted piece rises straight. | Unchanged. | Unchanged. | Unchanged. | Unchanged. |
| **Drop timer** | Keeps running while armed (M2 3.3). | No ring for a waiting special (M1 4). | A sweep does not stop it. | Frozen, resume gives at least 1.0 s. | Frame order of M1 4. | Auto-drop unlocks like a tap drop. |
| **Current** | Work. | Pearl and unclipped Buoy pushed. | Unchanged. | Cancels an active gust. | Timer frozen during and 1.5 s after (4.2). | None. |
| **Shark** | A marked piece is a valid Pop or Shrink target. Pop on it denies the shark. | Immune. | A sweep that removes the target denies it; a bite adds nothing to the meter. | Cancels a visit. | Events come after the loss check. | A bite gives nothing. |
| **Gift piece** | n/a | A normal special from the queue. | n/a | n/a | n/a | n/a |
| **Drop budget** | Work in the end window. | A Buoy return does not consume a drop. | n/a | n/a | End window of 3.0 s (2.3). | n/a |

### 6.2 What a level can combine

A level may combine any rules up to its tier's hazard cap (3.5). The combinations that exist in M3 are the ones in 3.4. Tilt and Current are meant to be met together from tier 5.

### 6.3 What happens to the Settings variant switch (decision 13)

- **Release builds:** the "Twist variant: None / Tilt / Tide / Both" selector is **removed** from Settings. The endless game is **always variant None**, whatever an old `settings.cfg` holds (the saved value is ignored in a release build, not deleted). Levels ignore it and use their own rules.
- **Debug builds:** the selector stays in the developer section and still sets the variant of the **endless** game only, so QA and the designer can run the old four-variant comparison. The developer section gets two more buttons: **Unlock all levels** and **Clear level progress** (with confirm), next to **Reset progress** and **Grant 500 coins**.
- **No "Tilt control: Motion / Buttons"** (Board 2026-12-06): the choice is removed from Settings in every build. Tilt is phone motion only (4.6). An old `settings.cfg` that holds a tilt control value is ignored and the value is dropped at the next save. Recalibrate tilt stays in Pause in a Tilt level (7.8).
- Why remove it: the Board decided the twists are level rules (2026-12-06), and a switch that makes every game harder would be the "mode switch" the Board refused.

---

## 7. Screens and layout

All pixel numbers are for the 1080 × 1920 base and are **limits for `ui-designer`**, who fixes exact sizes within them. Every screen is checked at 1080 × 1920, 1080 × 2400 and 1080 × 2640 with the safe-area insets. The components to reuse are in 14.2.

### 7.1 Main menu (adds one button to M2 8.1)

*(Levels' place, size, entry step and focus order: replaced by `home-revamp/home-design.md` 2.1, 6.4, 7 and 8, Board 2026-12-17.)*

Top to bottom: title, best score, **Levels** (new), **Play** (unchanged), the row Shop, Ocean Book, Settings (unchanged).
- **Levels** is a wide secondary button of the content width (952 px), 170 to 190 px tall, **centre at about 56% of the height**, in the band that M2 reserved for the daily chest (the chest is not planned; decision 12). Icon on the left (a small path with a flag), the label "Levels", and on the right the star total "★ 24 / 90" small. A **gold dot** appears on it while today's daily challenge is unplayed (12.1).
- **Play** stays the primary gold button, centre 70%, at least 200 px tall, **and is not moved**. The gap between the Levels button and Play is at least 48 px at every screen size. The endless game keeps the headline button (decision 12).
- Focus order: Levels, Play, Shop, Book, Settings. Play is still the default focus.
- The entry animation gains one step for the Levels button (0.25 s rise and fade, 0.06 s after the best score; the total becomes 0.49 s and the input lock after launch 0.49 s, after Home 0.69 s). UI constants, not in the data file.

### 7.2 Level map

*(The header, panels, nodes and Back look: replaced by `phase4-revamp/phase4-screens.md` 7.1 to 7.3, Board 2026-12-19; the states, the scroll rule and Android Back stay.)*

A full screen opened by Levels (a screen like the Shop: no game, no clock, no log line). Top to bottom:
1. **Header**: "Levels" and the star total "★ n / 90" (top right). If the daily challenge is unlocked (after `3-2` is cleared, 12.1), a **Today** card under the header (952 × 150 px) that scrolls away with the list.
2. **Tier panels**, scrolling vertically, **tier 1 at the bottom, tier 6 at the top** (the climb goes up). Each panel is 952 px wide, about 520 px tall: the tier name, its **rule icons** (Tide, Current, Tilt, Timer, shark) in a row, and **five level nodes** in two rows (3 + 2) of **136 px round buttons** with 32 px gaps. A node shows its number and one of four states: **locked** (grey, a lock), **open** (gold ring, the first uncleared one pulses), **cleared** (the three star slots under the node: filled, empty or crossed icons), **finale** (a larger ring on the 5th node). A locked tier panel shows its name and a lock.
3. On opening, the list **scrolls so that the first uncleared level is centred in the lower half**. A tap on an open or cleared node opens the level start card (7.3). A tap on a locked node shakes it for 0.15 s and does nothing.
4. **Back** at the bottom (secondary, at least 136 px tall), always visible.

At 1080 × 1920 about 3 tier panels are visible at once. Android Back returns to the menu.

### 7.3 Level start card

*(The panel's layout: replaced by `phase4-revamp/phase4-screens.md` 7.4, Board 2026-12-19; the contents, chips, first-time lines and Start rule stay.)*

A modal panel (`ModalPanel`) over the map, about 952 px wide, content top to bottom:
1. **Header:** "Tier 2 · Sandbar" and "Level 3".
2. **Goal row:** the goal as an icon and a number: Score a target flag and "460"; Make the creature's picture in its bubble; Survive a bubble stack icon and "60". Beside it the drops: a drop icon and "56".
3. **Rules row:** one chip (at least 96 px tall) per rule the level has: **Tide**, **Current** (arrow icon), **Tilt**, **Timer** (the chip shows the seconds, "8 s"), **Shark**. A level with no rule shows "No rules" in a calm chip. **A level with a timer always shows its Timer chip with the seconds** (M1 4.1).
4. **Stars row:** the three slots with the three condition icons (check, crossed power-up, wave), filled for the ones already earned.
5. **First-time line.** The first time in the player's life that a rule appears (Tide, Current, Tilt, Timer, shark, gift piece) one **short line** is shown under the rules row, once per rule (`rules_seen`, 9): "The tide moves the line." · "A current pushes the pool. Watch the arrow." · "Tilt your phone to slide pieces." · "Drop in 8 s or it falls on its own." · "A shark may eat a small friend. Watch the ring." · "A gift is coming: look at Next." At most one line is shown (the newest rule); no other text.
6. **Start** (primary, as large as Play, in the lower half) and **Back** (secondary).

Tap Start: the same 0.2 s cross-fade as Play (M1 section 10); the level opens with the first waiting piece at its end. A touch during the fade drops nothing.

### 7.4 The level HUD

*(The goal pill's plate and its real width 392 x 144: `phase4-revamp/phase4-screens.md` 4.2 item 2b, Board 2026-12-19; its contents and rules stay.)*

M2 8.2 stays, with these changes in level mode only:

| Element | Place | Notes |
| --- | --- | --- |
| **Goal pill, with the drops count** (Board 2026-12-06) | **Replaces the Best pill**: the same place (next to Pause, ends at x 446 at 1920), **one fixed width for every goal type and every number** (about 270 px at 1920; the pill never grows or shrinks). Left of a thin **divider**: the goal. Right of it: the drops. | **Goal (left).** Score: a target-flag icon and the target number, with a thin progress bar under it (score / target). Make: the creature's small picture, dim until made, then lit with a check. Survive: a bubble-stack icon, "n/N", and a ring that fills with drops / N. The goal's number shrinks its font to fit its room and never changes the pill's width. **Drops (right).** A drop icon (blue) and a big number, `drops_max − drops` (2.3), in a holder always as wide as three digits ("000", the number is capped at 999), so the divider never moves. Amber and pulsing from 5 left (2.3). After the last drop it shows 0, stays amber, and a ring around the drops part drains over the 3.0 s end window. |
| **Drops chip** | **Removed** (Board 2026-12-06): there is no separate drops chip under the score. | The score keeps its place under Pause and the pill, with nothing between them. |
| **Current arrow, water band and streaks** (Board 2026-12-06) | A band across the pool width, **y 380 to 550 at 1920** (between the lowest edge of the waiting puffer, y 375, and the highest limit line, y 560), centred on the pool. Translucent, never catches a touch. The **streaks** cross the whole water height under the pieces. | The **arrow**: chevrons point the push, 1 to 3 of them (one chevron 128 px, the next 96 px further, as built; the Board kept this size). Pulses at 2 Hz during the 2.0 s warning; solid during the gust; fades 0.3 s. The **water band**: a light sea-white wash over the band's whole width with brighter stripes that drift the push direction (about 60 units/s); it fades in with the warning but does not pulse, so the water keeps moving; it fades with the arrow. The **streaks**: long bubbles, 96 to 192 px at 1920, drifting the push direction at about 80 units/s during the gust (8.1). The **surge**: for about 0.2 s at the gust start the band flashes brighter and half of the streaks burst in at once. Force and timings are unchanged (4.2). The power-up fan may be drawn over the band. Reduce Motion: no streaks, no pulse, no surge and no drift (a still wash); the arrow shows with a plain fade. |
| **Shark silhouette and marker** | The silhouette glides in the same band; the marker (ring and fin icon) is on the target piece. | The marker never catches a touch; a Pop tap on the marked piece works as on any piece. |
| **Tilt buttons** | **None** (Board 2026-12-06). | Tilt is phone motion only (4.6). The bottom corners stay empty, as in the endless game. |
| **Ocean Book toast** (Board 2026-12-06) | At the **centre of the screen**, not in the top bar (M2 4.4, 8.2). | It floats up about 200 px at 1920 while it fades out, about 1.2 s; with Reduce Motion a plain fade. It catches no touch and never shows with the hint pill. |
| **Everything else** | Unchanged: Pause, score, Next, the power-up button and fan, the hint pill, the drop timer ring (only in a Timer level), the tide indicator (only in a Tide level), the limit line. | |

The Best pill is **absent** in level mode (the endless best does not apply). The score stays (Score goals need it).

### 7.5 Level win overlay

*(The panel's layout and art: replaced by `phase4-revamp/phase4-screens.md` 3.1, Board 2026-12-19; the celebration, stars, coins, rows and buttons stay.)*

When the goal is met: input locks, the **win celebration** runs `level_win_celebration_s` = 1.0 s (every piece pops from smallest to largest with the merge pop effect, like a short whale clear), then a `ModalPanel` over the dimmed pool:
- A ribbon "Level clear" (tier 6 level 5: "Climb complete").
- The three **star slots**: earned stars fill one after another, 0.3 s apart, each with `coin` at pitch 1.0, 1.25, 1.5. Stars earned before are shown filled without animation.
- A **coin row** like M2 8.6: icon, "+N" counting up (the M2 count-up rules) for the clear and the new stars; a **tier row** ("Tier clear +40") only when a tier was just completed; an **Ocean Book row** when the attempt unlocked entries. A replay shows "+0" in grey with no count-up. **(M4, Board 2026-12-07: the clear that finishes a tier also shows a Trophy row next to the tier row, the trophy's small picture and the word "Trophy"; it plays the existing cues, no new cue; m4-design 2.5.)**
- Buttons, one column, top to bottom (Board 2026-12-06: Home added): **Next level** (primary; opens the next level's start card; absent on 6-5), **Try again** (secondary: replay for stars), **Levels** (secondary, back to the map), **Home** (secondary, last: goes to the main menu). Each secondary at least 136 px tall, in the lower half. Home leaves the finished attempt exactly as **Levels** does (the level is already won and saved, 9.2; no coins, no extra log line) and shows the menu, not the map.

### 7.6 Level fail overlay

*(The panel's layout and art: replaced by `phase4-revamp/phase4-screens.md` 3.2, Board 2026-12-19; the texts, the ad rows and the buttons stay.)*

On fail, the M1 sink (0.4 s of the pieces sinking) for **Pile too high**, a 0.4 s fade for **Out of drops**, then a panel:
- A ribbon "Not this time" and one cause line: "The pile got too high." or "Out of drops."
- The goal progress: "Score 410 / 460", "Octopus: not yet", "Drops 60 / 60". An **Ocean Book row** if entries unlocked (their coins were paid at unlock).
- Buttons, one column, top to bottom (Board 2026-12-06: Home added): **Try again** (primary, the gold button, same place and size as Play again), **Levels** (secondary), **Home** (secondary: goes to the main menu), **Shop** (secondary, last; the moment of "I can afford one now", M2 3.6). Each secondary at least 136 px tall, in the lower half. Home leaves the finished attempt exactly as **Levels** does (no coins, no extra log line, `f_<id>` unchanged by the leaving) and shows the menu, not the map.

No coins row (nothing is paid for a fail).

**Ad rows (M4, Board 2026-12-07; m4-design 6.5, 6.6 and 6.3).** Two rows may be drawn **above Try again**, each at most one per attempt and only when an ad is loaded and the caps of m4-design 6.1 allow it; otherwise nothing is drawn and the space stays empty:
- Cause **"Pile too high":** **Watch: Revive** (5 a day, shared with the endless game). A granted revive closes the overlay and the level continues (m4-design 6.5).
- Cause **"Out of drops":** **Watch: +5 drops** (5 a day). A granted reward fades the overlay out and the level continues with 5 more drops (m4-design 6.6). A Survive level cannot fail this way, so it never shows it.
- Each ad row is a glass button in a gold outline, never larger than a secondary button (at least 136 px tall), dimmed and not tappable for 0.8 s after the overlay is fully shown, with **at least 48 px** between it and Try again. **Try again, Levels, Home and Shop keep their places** whether or not an ad row is drawn. Closing the ad early or an error leaves the overlay unchanged.
- The attempt's one log line is written when the player leaves the overlay (Try again, Levels, Home), or at the final end of a revived attempt (m4-design 6.4, section 10). "Home leaves the finished attempt exactly as Levels does ... no extra log line" above holds: no second line is ever written.

### 7.7 Where each screen returns (Android Back)

| Screen | Back does |
| --- | --- |
| Level map | Returns to the menu |
| Level start card | Returns to the map |
| Game, level mode | Opens Pause (M1 rule) |
| Pause, level mode | Resumes |
| Level win overlay | Goes to the map (starts nothing) |
| Level fail overlay | Goes to the map |
| **Home** on the win or fail overlay (Board 2026-12-06) | Goes to the main menu, with no map in between |
| Shop from the fail overlay | Returns to the fail overlay (the panel is not replayed) |

During the win celebration and the fail sink Back is ignored (as the M1 Game Over sink). The menu input lock of M1 applies to the new Levels button, and also after Home from an overlay (the same 0.69 s as after Home, 7.1).

### 7.8 Pause in level mode

*(The panel's look: `phase4-revamp/phase4-screens.md` 5, Board 2026-12-19; the buttons and rules stay.)*

**Resume** (primary), **Restart** (restarts the level, same seed, logged `quit`), **Settings**, **Recalibrate tilt** (only in a Tilt level; there is no Motion / Buttons mode, Board 2026-12-06), **Levels** (last, secondary; abandons the attempt, logged `quit`, no coins, goes to the map). There is **no Home** in the Pause of level mode (the map's Back reaches the menu; Home is on the two overlays only, 7.5, 7.6, Board 2026-12-06). The level clock, the tide, the timer, the events and the physics are frozen.

### 7.9 Settings

*(The screen's layout, and the whole developer section hidden in release builds: `phase4-revamp/phase4-screens.md` 6, Board 2026-12-19; the controls and keys stay.)*

*Note (SOU-272, Board 2026-12-25): "Reset best score" is removed from Settings in every build: no row, no confirm, no "Best score reset." line, no request. The best score is still saved and shown and only a game raises it. Text in this document that still names the button is superseded.*

Release: Sound, Music, Haptics, Reset best score (Board 2026-12-06: no Tilt control, 6.3). Debug: the developer section of 6.3. "Reset best score" touches only the endless best score (it never touches level progress, coins, power-ups or the book).

---

## 8. Feel and sound

### 8.1 Feedback

*(Phase 4 Track B, Board 2026-12-19: the look of the shark, the current and the level clear's pool celebration is respecified in `phase4-revamp/phase4-effects.md`; every number, cue and timing here stays; the stars are `phase4-screens.md` 3.4.)*

| Event | Feedback | Tunables |
| --- | --- | --- |
| **Gust warning** | The arrow fades in and pulses at `current_arrow_pulse_hz` = 2; cue `current_warn`; no haptic. | `current_warn_s` |
| **Gust** | Cue `current_gust` for the 2.0 s; haptic `haptic_gust_ms` = 30 ms at the start. On screen (Board 2026-12-06): the **surge** at the start (the band flashes brighter for about 0.2 s and half of the streaks burst in at once); the **moving water band** (4.2, 7.4); **bubble streaks** cross the whole water in the push direction (at most `current_streak_max` = 30 alive, each 1.0 s, 96 to 192 px long, at **80 units/s**: twice the earlier 40 units/s and twice the earlier length, made stronger at the Board's request); the water surface scrolls with it; every piece's eyes look the push direction (as Tilt). Reduce Motion: no surge, no streaks, no drift. | `current_duration_s`, `haptic_gust_ms`, `current_streak_max` |
| **Shark warning** | The silhouette glides in, the marker pulses at `shark_ring_pulse_hz` = 2; cue `shark_warn`; no haptic. | `shark_warn_s` |
| **Bite** | The shark surges (0.35 s), the target pops with 8 bubbles, cue `shark_gulp`, haptic `haptic_bite_ms` = 40 ms; a short burp bubble rises from the shark's mouth. | `shark_bite_s`, `shark_gulp_particles` |
| **Denied** | The shark shrugs and leaves in 0.6 s; cue `ui_tap` at pitch 1.4; no haptic. | `shark_leave_s` |
| **Gift piece** | In Next: a sparkle and a ring around the porthole for 1.0 s; cue `ui_tap` at pitch 1.4; no haptic. | `gift_ring_s` = 1.0 |
| **Drops low** | The drops part of the goal pill (7.4) turns amber and pulses (a gentle grow at 2 Hz) from 5 left. No sound. | `drops_warn_at` |
| **Book unlock** (Board 2026-12-06) | The toast appears at the centre of the screen and floats up about 200 px while it fades, about 1.2 s; cue `book_unlock` (M2 9.1). Reduce Motion: a plain fade. | none new |
| **Goal met** | The win celebration (1.0 s) and cue `level_clear` at its start; haptic `haptic_level_clear_ms` = 120 ms. | `level_win_celebration_s` |
| **Star** | Each star fills with a pop (scale 1.2 and back, 0.15 s) and `coin` at pitch 1.0, 1.25, 1.5; haptic `haptic_star_ms` = 20 ms each. | |
| **Tier clear** | The tier row slides in; `level_clear` at pitch 1.15 with `book_unlock` 0.25 s later. | |
| **Level fail** | The M1 Game Over sink and the cue `game_over` (reused); no haptic. | |
| **Locked node** | Shakes 0.15 s; no sound. | |
| **Level start** | `ui_tap` on the Start button as every button. | |

### 8.2 Audio cues

**Reused, no new file:** `game_over` (level fail), `ui_tap` (every button, shark denied and gift at pitch 1.4), `coin` (stars, at pitch 1.0 to 1.5), `book_unlock` (tier clear), `merge`, `whale_chord`, `timer_tick`, `drop`.

**New, five cues** in an M3 audio spec (task M3-04). Format, buses, loudness and voice rules follow `docs/audio/m1-audio-spec.md` and `docs/audio/m2-audio-spec.md`; each plays on `SFX`. Prompts are given so the Board can generate them in one session; **the ElevenLabs plan mentioned in the M2 design ends 2026-12-09, so the audio Task must be done and the prompts passed to the Board before then, or another source chosen** (decision 19).

| Cue | When | Length | Peak | Voices | ElevenLabs prompt |
| --- | --- | --- | --- | --- | --- |
| `current_warn` | The arrow appears | 0.8 s max | −10 dBFS | 1 | `A soft airy rising whoosh, a gentle breath of water starting to move. Calm and short, no splash, no music.` |
| `current_gust` | Gust start, tail over the 2.0 s | 2.2 s max | −8 dBFS | 1 | `A smooth flowing underwater push, a wide soft sweep of moving water that swells and fades. Cute and gentle, no crash, no music.` |
| `shark_warn` | The silhouette and marker appear | 1.0 s max | −10 dBFS | 1 | `Two soft low cartoon notes going dun dun, playful and a little sneaky, not scary. Gentle bass bubbles, no music.` |
| `shark_gulp` | The bite | 0.6 s max | −6 dBFS | 1 | `One cute round gulp with a tiny bubble burp, a silly bloop and a gulp. Playful, very short, no echo.` |
| `level_clear` | Goal met | 1.6 s max | −3 dBFS | 1 | `A short cheerful victory jingle, four bright glassy rising notes ending on a sparkle. Cute, major key, no echo.` |

Must clearly differ from: `current_warn` and `current_gust` from `tide_turn` and `wave_sweep` (the current is wide and smooth; the tide is slow and soft; the sweep is quick and fizzy); `shark_warn` from `timer_tick` and the limit line's `pulse` (two low notes, not a tick or a heartbeat); `shark_gulp` from `drop_swap` and `merge` (a gulp, not a pop or a chime); `level_clear` from `book_unlock` and `whale_chord` (four notes; not three, not a chord). `level_clear` never plays while `whale_chord` plays: the win celebration waits for the whale celebration if both occur. `current_gust` stops at once on Pause, Home, Levels and Game Over, like `pulse`.

### 8.3 Haptics

New: `haptic_gust_ms` = 30, `haptic_bite_ms` = 40, `haptic_level_clear_ms` = 120, `haptic_star_ms` = 20. Nothing for the warnings, the fail or the map. Haptics follow the Settings switch.

---

## 9. Save data

### 9.1 File and layout

The M2 file `user://progress.cfg` gets `version=2` and new sections. A version 1 file loads as is: coins, power-ups and book are kept, the new sections default, and the next write saves version 2. Unknown keys are kept (M2 10.1).

```ini
[meta]
version=2
starter_granted=true

[levels]
c_1_1=0            ; stars mask, 0 to 7: bit 0 clear, bit 1 no power-ups, bit 2 calm water
t_1_1=0            ; attempts started
f_1_1=0            ; failed attempts in a row (for the assist), 0 on a clear
; ... the same three keys for every level id 1_1 to 6_5

[climb]
unlocked=1         ; index 1 to 30 of the highest open level (1-1 is 1, 6-5 is 30)
tiers_paid=0       ; bit mask of tiers whose clear bonus has been paid

[rules_seen]
tide=false
current=false
tilt=false
timer=false
shark=false
gift=false

[daily]
last_cleared=""    ; ISO local date of the last cleared daily challenge

[aquarium]         ; reserved, not written in M3 (12.2); written from M4 (M4, Board 2026-12-07; m4-design 8.1)
```

### 9.2 Writes

- **Level start:** `t_<id>` + 1 and the `rules_seen` flags of the rules on the start card (one write), so a kill does not lose the attempt count or show the explainer twice.
- **Level clear:** the stars mask, `unlocked`, `tiers_paid`, `f_<id>` = 0 and **all coins of 2.6 in one write**, at the start of the win celebration, so a kill during the overlay changes nothing. Coins are paid only for bits that were 0 before.
- **Level fail:** `f_<id>` + 1 at the start of the sink.
- **Quit** (Restart, Levels, the app closing): no change to `f_<id>`.
- A write is the M2 write (`.tmp` renamed over the file, last good kept as `.bak`). Out-of-range values are clamped (`unlocked` 1 to 30, masks 0 to 7, counts 0 to 9999). `coins_max` still caps the balance.

### 9.3 Reset

"Reset best score" does not touch level progress. The developer "Reset progress" deletes the file and its `.bak`, so levels, coins, power-ups, the book and `rules_seen` are all reset. The developer "Clear level progress" resets only `[levels]`, `[climb]`, `[daily]` and `[rules_seen]`. "Unlock all levels" sets `unlocked` = 30 and nothing else (no stars, no coins).

---

## 10. Tunables

Added to `data/balance.json` and `data/levels.json` by task M3-02 (this Task does not touch the data). Groups are new or existing; lengths in pool units, times in seconds.

| Group | Key | Start | Reason |
| --- | --- | --- | --- |
| `levels` | `level_tiers` / `levels_per_tier` | 6 / 5 | 2.1. |
| `levels` | `level_clear_coins` | [15, 20, 25, 30, 40, 50] | 2.6, per tier. |
| `levels` | `level_star_coins` | [5, 5, 8, 8, 10, 12] | 2.6, per bonus star. |
| `levels` | `tier_clear_coins` | [25, 30, 40, 50, 60, 100] | 2.6. |
| `levels` | `level_assist_after_fails` | 3 | 2.5. 0 turns the assist off. |
| `levels` | `level_end_window_s` | 3.0 | 2.3. |
| `levels` | `level_win_celebration_s` | 1.0 | 7.5. |
| `levels` | `drops_warn_at` | 5 | 2.3. |
| `levels` | `level_drops_max_limit` | 120 | 3.5 check 3. |
| `levels` | `level_min_slack_make` | 1.8 | 3.5 check 2. |
| `levels` | `level_max_score_per_unit` | 3.4 | 3.5 check 2 (the theoretical 3.92, typical 2.96). |
| `levels` | `level_timer_min_s` | 5.0 | 3.5 check 7; lower only after the playtest (decision 11). |
| `levels` | `tier_hazard_cap` | [0, 1, 1, 2, 3, 4] | 3.5 check 4. |
| `levels` | `mixes` | gentle, base, lively, heavy, crowded (5 weights each) | 3.3. `base` repeats the `drop_weight`s of the creatures. |
| `levels` | `tide_presets` | gentle (107, 123, 60), standard (100, 130, 45), fast (100, 130, 36) | 3.3. Overrides `tide_low`, `tide_high`, `tide_period_s`. |
| `current` | `current_strength_g` | [0.10, 0.18, 0.28] (index 1 to 3) | 4.2; below `tilt_max_lateral_g` = 0.35. |
| `current` | `current_duration_s` / `current_ramp_s` | 2.0 / 0.3 | 4.2. |
| `current` | `current_warn_s` | 2.0 | 4.2: a thumb needs 0.3 to 0.5 s to answer. |
| `current` | `current_first_delay_s` | 12 | 4.4. |
| `current` | `current_interval_min_s` | 8 | 3.5 check 5. |
| `current` | `current_settle_grace_s` | 1.5 | 4.2. |
| `shark` | `shark_warn_s` | 3.0 | 5.2: long enough to merge the target. |
| `shark` | `shark_bite_s` / `shark_leave_s` | 0.35 / 0.6 | 5.2. |
| `shark` | `shark_target_max_size` | 4 | 5.2: small creatures only (clownfish and below). |
| `shark` | `shark_first_delay_s` / `shark_interval_min_s` | 20 / 20 | 3.5 check 6. |
| `shark` | `shark_retry_s` | 6.0 | 5.2. |
| `shark` | `event_gap_s` / `event_defer_max_s` | 1.0 / 6.0 | 5.4. |
| `feel` | `current_arrow_pulse_hz` / `shark_ring_pulse_hz` | 2 / 2 | 8.1. |
| `feel` | `current_streak_max` | 30 | 8.1: a particle cap for 60 fps. |
| `feel` | `shark_gulp_particles` / `gift_ring_s` | 8 / 1.0 | 8.1. |
| `haptics` | `haptic_gust_ms` / `haptic_bite_ms` / `haptic_level_clear_ms` / `haptic_star_ms` | 30 / 40 / 120 / 20 | 8.3. |
| `daily` | `daily_clear_coins` | 40 | 12.1. |

**Per-level overrides** use the existing keys `drop_timer_enabled`, `drop_timer_s`, `tide_low`, `tide_high`, `tide_period_s` (M1 4.1) and never change a global value. `drop_timer_warn_s`, `auto_drop_tap_guard_s` and `auto_drop_resume_min_s` stay global.

**`data/levels.json` layout** (one file, owned by `game-designer`):

```json
{
  "version": 1,
  "tiers": [ { "tier": 1, "name": "Shallows" } ],
  "levels": [
    { "id": "3-2", "tier": 3, "number": 2, "seed": 3020,
      "goal": { "type": "make", "size": 7 },
      "drops_max": 52, "mix": "base",
      "tide": "gentle", "tilt": false,
      "current": null, "shark": null, "drop_timer_s": 0,
      "gifts": [], "specials": true }
  ],
  "daily": ["3-2", "3-5", "4-1", "4-3", "4-5", "5-1", "5-3", "5-5", "6-1", "6-2", "6-4", "6-5"]
}
```

A `current` is `{ "strength": 2, "interval_s": 16, "first_s": 12, "pattern": [1, -1] }`; a `shark` is `{ "interval_s": 30, "first_s": 20 }`; a goal is `{ "type": "score", "score": 460 }`, `{ "type": "make", "size": 7 }` or `{ "type": "survive", "drops": 60 }`; a gift is `{ "piece": "pearl", "at": 12 }`. The 30 levels are transcribed from 3.4.

---

## 11. Playtest log additions and the level playtest

### 11.1 Log

Append these columns **after the existing 22** (older files simply have fewer; a file is never rewritten): `mode` (`endless`, `level`, `daily`), `level_id` (empty in endless), `attempt_no` (this attempt's number for the level, from `t_<id>`), `stars` (the mask earned **this attempt**, 0 to 7), `drops_left`, `warnings` (limit-line warnings that started), `gusts`, `shark_visits`, `shark_bites`, `shark_denied`, `rules` (a short list such as `tide+current+tilt+timer+shark`, empty when none).

The existing `variant` column carries the **effective** variant of the game (None, Tilt, Tide or Both, from the level's rules), so older analysis still reads. The existing `ended` column gets two new values for levels: **`clear`** and **`out_of_drops`**; `loss` (pile) and `quit` keep their meaning. `auto_drops` is non-zero only in Timer levels. `coins_earned` is the sum of 2.6 for the attempt (0 in endless fail rows as before).

### 11.2 The level playtest

6 to 10 testers who play casual mobile games, each plays the climb from `1-1` for 30 minutes, then any tier they reached again on request. Counterbalancing is not needed (the order is fixed).

| Measure | Target | If it misses |
| --- | --- | --- |
| First-try clear rate per tier | T1 85% · T2 70% · T3 65% · T4 55% · T5 45% · T6 35% | Under target by more than 10 points on a level: raise `drops_max` by 10% (Make) or lower `score` by 10% (Score). Over target by 20 points: tighten the same way. |
| Attempts to clear (median) | 1 to 4 on every level | Above 4: the level is a wall; ease it first, then the tier. |
| Level duration (median) | 0.5 to 4.2 minutes | Outside: change `drops_max`. |
| Failures by cause | Pile and out of drops both present in every tier | Only out of drops: the pile never threatens, so the level is a count; raise the goal. Only pile: the budget is not a pressure; lower `drops_max`. |
| Gusts followed by a loss within 5 s | At most 10% | Above 10%: lower the strength by one step or lengthen `interval_s` by 4 s. |
| Shark visits denied | 20% to 60% | Above 60%: the marker is too easy to answer or the target too often a mergeable piece (the player hardly loses anything); below 20%: lengthen `shark_warn_s` to 4.0. Losses within 10 s of a bite above 1 in 5: raise `shark_interval` by 5 s. |
| Auto-drop rate in Timer levels | 2% to 8% (the M1 rule) | Above 8%: raise `drop_timer_s` by 1 s for that level. |
| Stars: share of clears that earn ★★★ | 5% to 40% | Outside: it is too hard or too easy to keep a pile calm; check the line's tide and the grace. |
| Tilt use in Tilt levels | The facilitator notes whether testers tilt on purpose in 5-1 and 5-2 | Nobody tilts: the current is too weak in tier 5, or Tilt is not understood; add the Tilt explainer to 5-1 (already planned) and re-test. |

The facilitator also notes: whether a tester understood a rule from its start card alone, whether a tester let the shark take a piece on purpose, and whether any tester asked for a "continue" after a fail (input for 12.4).

---

## 12. Daily challenge, My Aquarium, leaderboard, rewarded-ad hooks

These four are short on purpose. Each says how it connects to levels and whether it ships in M3.

### 12.1 Daily challenge: recommendation, ship in M3 as the last task (decision 15)

- **What.** One level a day, picked from the `daily` list (3.5, 10) by the local date, played once for a coin reward. It reuses the whole level machinery, so it is small: one more start card and one more reward row.
- **Which level.** **Eligible = the `daily` ids whose level index (1 to 30, 3.4: `1-1` is 1, `3-2` is 12, `6-5` is 30) is at most `unlocked`** (9.1). So only levels the player has already reached are picked and nothing ahead is spoiled. The day's level is the eligible id at position (days since 2026-01-01) mod (how many are eligible), counting from 0 in `daily` order. The count is never 0 (next bullet). The **seed is the date** (YYYYMMDD) so the piece order is the same on a replay of the day. No server, no leaderboard.
- **When it opens.** After level `3-2` is cleared (the first id of the `daily` list). Clearing `3-2` sets `unlocked` to at least 13, so at least one id is eligible whenever the card shows. Until then the Today card is hidden and the Levels button shows no daily dot. Data check 11 (3.5) keeps this true if the list changes.
- **Reward.** `daily_clear_coins` = 40 for the first clear of the day, once. A retry the same day is free and pays nothing again. No stars, no streak, no penalty for a missed day (no pressure; pillar 4), no "login reward".
- **Where.** The **Today** card on the level map (7.2) and a gold dot on the menu Levels button while it is unplayed.
- **Known limit.** The date is the device date; changing the clock gives another reward. Accepted: 40 coins is small and the player must clear a level for each.
- **Save:** `[daily] last_cleared` (9.1). **Log:** `mode` = `daily`.

### 12.2 My Aquarium: built in M4 (M4, Board 2026-12-07; was "after M3", decision 16)

Replaced by `docs/design/m4-design.md` section 2 (the tank), 3 (the menu entry), 4 (the screen) and 8 (save data). What connects it to levels:
- **Cosmetic only**, bought with coins from play: 15 decor items and 3 paid backdrops, 2,800 coins in all, with fixed prices and nothing random. No effect on play, no real money (m4-design 2.1, 2.4, AC-20).
- **The tier trophies.** Clearing all five levels of a tier for the first time grants that tier's trophy (`trophy_1` to `trophy_6`), **free**, in the same write that sets the tier's bit in `[climb] tiers_paid` (9.2). A trophy is owned if and only if its tier's bit is set, so players who cleared tiers before M4 get them the first time the aquarium opens. Stars give nothing. The win overlay of a tier clear shows a Trophy row (7.5; m4-design 2.5). (This replaces the M3 text "clearing a tier gives one free decor item".)
- **The coins from levels** (2.6) are the money the aquarium spends, next to the power-up shop.
- **The `[aquarium]` section** reserved in 9.1 and the six trophy ids are used as m4-design 2.5 and 8.1 say (`progress.cfg` version 3).

### 12.3 Leaderboard (Google Play Games): built in M4 (M4, Board 2026-12-07; was "after M3", decision 17)

Replaced by `docs/design/m4-design.md` section 5.
- **What it ranks.** Two boards: the **endless best score** (the only score that is comparable) and **total stars** (0 to 90, the "★ n / 90" of 7.1). A level score, the daily challenge and the Aquarium are not ranked.
- **Sign-in is optional and never asked for.** The game plays fully without it; the only way into sign-in is the player's tap on the leaderboard button on the menu (lazy start, decision D14); nothing is shown to a player who declines; no chat, no friends list, no ranking screen of our own (the system window of Google Play Games is used).
- **What it needs.** The Play Games plugin, an Android export preset and a signed build in the Play Console. `AGENTS.md` product rule 3 still applies: the Tasks M4-C3 and M4-X1 name them and need **Board approval** (m4-design 14 and 15).

### 12.4 Rewarded ads and revive: built in M4 (M4, Board 2026-12-07; was "undecided, hooks only", decision 18)

Replaced by `docs/design/m4-design.md` section 6. The two hooks of M3 are now placements on the level fail overlay (7.6):
- **Revive** on the cause "Pile too high": the effect of m4-design 6.4 (remove the pieces over the line plus the 5 smallest, resume with the loss timer reset), once per attempt, 5 a day shared with the endless game, from the overlay's own row above Try again (6.5). The level continues with its goal progress, score, drops and seed stream unchanged; active events are cancelled and restart after `event_gap_s`.
- **+5 drops** on the cause "Out of drops": `extra_drops_amount` = 5 for that attempt, once per attempt, 5 a day, from its own row above Try again (6.6).
- A revived or +5-drops attempt cannot earn **★ No power-ups** (decision D10); a revive also loses ★ Calm water; the first clear after a revive pays the first-time rewards only, nothing more (m4-design 6.5).
- The rules of m4-design 6.1 apply to both: a button only after the player taps it, hidden when no ad is loaded, never shown by itself, an arm delay of 0.8 s, caps used when the reward is granted. All ad calls go through `AdService`, built in M4 (`AGENTS.md` rules 1 to 3).

---

## 13. Acceptance criteria (QA)

Numbered M3-AC-n. "Dev" means the developer section. Values are read from the data files (a change in the file changes the behaviour with no code change).

**Levels, goals, budget**
- M3-AC-1. A new install has **30 levels in 6 tiers of 5** (`1-1` to `6-5`); only `1-1` is open; clearing level n opens n+1; a cleared level can be replayed; clearing an older level changes nothing.
- M3-AC-2. **Make:** `1-1` is won at the moment a Clownfish (size 4) is created by a merge or a Pearl; a Clownfish made by Shrink does not win; a Clownfish stays or merges on, the win is already recorded.
- M3-AC-3. **Score:** `1-2` is won when the HUD score first reaches 100, wave points and the whale bonus included.
- M3-AC-4. **Survive:** `4-4` is won when the 60th drop has been made and 3.0 s after its cooldown ended the pile is legal; a loss inside that window fails the level.
- M3-AC-5. **Out of drops:** after the last drop no new waiting piece appears, Next is empty, a tap drops nothing and is not kept; for 3.0 s after the last cooldown merges, power-ups and the loss rule run; a goal met in the window wins; with the goal unmet the level fails with "Out of drops".
- M3-AC-6. The drops count in the goal pill (right of the divider, Board 2026-12-06) shows `drops_max − drops`, counts auto-drops, does not count a piece a Buoy returns, turns amber and pulses from 5 left, and after the last drop shows 0, stays amber, and a ring around it drains over the 3.0 s end window. No separate drops chip exists anywhere.
- M3-AC-7. A pile above the line for 2.0 s fails the level ("Pile too high") with the M1 sink; the M1 loss rule is unchanged.
- M3-AC-8. A win and a loss in the same frame is a win.
- M3-AC-9. **Seed:** two attempts of `3-2` give the same first 30 pieces (sizes and specials) in the same order, after the opening 1, 1, 2; a Buoy return does not shift the order; the endless game's order differs between games.
- M3-AC-10. A level's `mix` changes the draws: over 500 non-special drops the shares are within 5 points of the mix's weights.
- M3-AC-11. No level has `drops_max` above 120; the data check of 3.5 fails on a level that breaks any of its 10 checks and names its id.

**Stars, rewards, retry**
- M3-AC-12. ★ Clear is earned by any win. ★ No power-ups only if no Pop, Shrink, Wave now or assist Pop was used in the winning attempt (the meter's free wave is allowed). ★ Calm water only if no limit-line warning started in the winning attempt. The mask is saved as the union over attempts.
- M3-AC-13. First clear of `1-1` adds 15 coins; a first ★ No power-ups adds 5 and a first ★ Calm water adds 5 more; the same stars on a replay add 0; the 5th clear of tier 1 adds 25 once; a replay of a cleared level adds 0; a failed attempt adds 0; the M2 coin formula is never applied to a level.
- M3-AC-14. The coins, the stars mask, `unlocked` and `tiers_paid` are in the saved file at the start of the win celebration: killing the app during the overlay and relaunching shows the stars, the open next level and the new balance.
- M3-AC-15. **Try again** restarts the level at once with the same seed, no limit and no wait; the attempt counter rises; no life or energy exists anywhere.
- M3-AC-16. After 3 failed attempts in a row on a level the next attempt starts with one free Pop marked as a gift; using it spends no inventory and removes ★ No power-ups for that attempt; unused it is gone at the end; the counter clears on a clear and is not raised by a quit; with `level_assist_after_fails` = 0 there is no assist.
- M3-AC-17. A level attempt never changes the endless best score; Restart and Levels from Pause log `quit` and pay nothing.

**The endless game**
- M3-AC-18. **Play** starts the M2 endless game: no goal pill (and so no drops count), level rule, seed or timer (release data), the Best pill, the M2 coin formula and the M2 Game Over. Its log row has `mode` = `endless`.
- M3-AC-19. In a release build the endless game is variant None whatever `settings.cfg` holds; in a debug build the selector changes the endless variant; in a level the selector has no effect.

**Rules and the curve**
- M3-AC-20. Each level has exactly the rules of its row in 3.4: tier 1 has no hazard; `3-1` has the gentle tide (107 to 123 over 60 s, starting at high tide) and no Tilt (no tilt sampling); tier 5 and 6 levels have Tilt (by phone motion, there is no tilt button anywhere); `5-4` has a timer of 8.0 s.
- M3-AC-21. **Tilt (Board 2026-12-06):** in a Tilt level the phone's roll applies the lateral force (the M1 numbers) and nothing else does: **no tilt button, key or on-screen control exists in any level, in the endless game or in Settings**; in a level without Tilt no tilt is sampled; an old `settings.cfg` that holds a tilt control value changes nothing; **Recalibrate tilt** is in Pause only in a Tilt level.
- M3-AC-22. **Timer:** in a Timer level the ring appears on the fourth waiting piece with the level's `drop_timer_s` and the M1 rules of 4 (auto-drop at the centre, warning, freezes, resume minimum); the start card shows the Timer chip with the seconds; the next endless game has no timer.
- M3-AC-23. **Tide in a level** reads `tide_low`, `tide_high` and `tide_period_s` from the level; the line never leaves 100 to 130; a Buoy's float height 132 is above it.
- M3-AC-24. The hazard counts of 3.4 respect `tier_hazard_cap`; the test fails on a tier-1 level with a shark.

**Ocean Current**
- M3-AC-25. The arrow appears 2.0 s before every gust with the direction and chevron count of the level and plays `current_warn`; the first gust of `4-1` starts at 12 s of level time (its arrow at 10 s) and not before the 3 opening pieces have been dropped.
- M3-AC-26. A gust lasts 2.0 s with 0.3 s ramps; a free plankton at rest on the floor accelerates sideways in the arrow's direction, more at strength 3 than 2 than 1, and keeps its place after the gust.
- M3-AC-27. **A tap lands where it is tapped:** a piece dropped before and during a gust lands at the tapped x (within 0.01 unit) until its first contact; the waiting piece and Next never move in a gust.
- M3-AC-28. A Jellyfish does not move in a gust; a lifted piece rises straight; a Pearl is pushed.
- M3-AC-29. The loss timer does not advance while a gust is active nor for 1.5 s after, and is not reset by it; with a settled piece over the line when the gust starts the timer resumes from its value.
- M3-AC-30. Gusts follow the interval (`4-1`: every 20 s) and the pattern (right, left, ...); Pause freezes the schedule, the arrow's countdown and an active gust; Resume continues, and a gust never starts without its full 2.0 s arrow.
- M3-AC-31. The blue whale celebration cancels an active gust and a pending arrow; the schedule continues afterwards.
- M3-AC-32. With Tilt at full against strength 3 the pile moves with a net 0.07 g; with the tilt the same way the force adds; the strengths never exceed 0.35 g.
- M3-AC-33. Pop, Shrink and Wave now work during a gust; an armed slot stays armed; the wave sweep is not changed by the gust.
- M3-AC-34. With Reduce Motion on, the arrow and chevrons show (a plain fade, no pulse) and the stream particles, the surge and the drift of the water band are off (the wash stays, still); with Sound off the arrow, chevrons and water band still show; at most 30 stream particles live and the game holds 60 fps with 80 pieces during a gust.
- M3-AC-34b. **Current on screen (Board 2026-12-06).** During the 2.0 s warning the arrow band shows its chevrons (1 to 3, pointing the push) pulsing at 2 Hz and the water band fades in without pulsing; at the gust start the band flashes brighter for about 0.2 s and about half of the 30 streaks appear at once; during the gust the streaks, 96 to 192 px long at 1920, drift the push direction across the whole water height under the pieces, and the water band's stripes drift the same way; the band, wash, streaks and surge together catch no touch. The force (0.10, 0.18, 0.28 g) and the timings (2.0 s warning, 2.0 s gust, 0.3 s ramps and fade) are the same as before this change (AC-26, AC-30).

**Hungry shark and events**
- M3-AC-35. The warning lasts 3.0 s: the silhouette enters from the entry wall (left on the first visit, then alternating), the marker (a ring with a fin icon, not white, not the limit line's red) is on the target, `shark_warn` plays; the silhouette and marker follow a moving target.
- M3-AC-36. **Target:** with a plankton at x 20, a crab at x 60 and a puffer at x 10, a visit from the left marks the plankton (nearest to the left wall among sizes 1 to 4), never the puffer; a visit from the right marks the crab. A special, the waiting piece, Next, a size 5 or larger piece and a piece still falling are never marked.
- M3-AC-37. At 3.0 s the marked piece is removed with a burp of 8 bubbles, `shark_gulp` and a 40 ms haptic; **no score, no coins, no combo step, no meter change and no book count** result; nothing else is touched.
- M3-AC-38. **Denied:** merging, popping or sweeping the target (or growing it past size 4) before the bite makes the shark arrive (mouth closed, 0.35 s), find nothing and leave in 0.6 s, with `ui_tap` at pitch 1.4 at the arrival (Board 2026-12-06: as built); nothing is removed; `shark_denied` rises.
- M3-AC-39. With no eligible piece no visit starts and the schedule retries after 6.0 s.
- M3-AC-40. A visit never locks input; a tap or a power-up in the frame of the bite wins over it; a loss in that frame ends the game before the bite; a bite never causes a loss in its own frame.
- M3-AC-41. **One telegraph at a time:** with a gust and a visit due together the later one is delayed until the first has ended plus 1.0 s, at most 6.0 s, otherwise skipped; no frame shows both an arrow and a marker; no telegraph starts before the opening pieces are dropped.
- M3-AC-42. The blue whale celebration cancels a visit; Pause freezes the warning.
- M3-AC-43. **Gift piece:** in `2-2` the 12th piece to enter the queue is a Pearl, shown in Next one drop before with a ring and a sparkle; it is a normal waiting piece; a gift is never within the first 3 pieces.
- M3-AC-44. No bite mark, blood, remains or death animation exists: the eaten piece is shown only as a popped bubble (visual check).

**Screens**
- M3-AC-45. **Menu:** the Levels button (952 px wide, 170 to 190 px tall) has its centre at about 56% of the height, Play is unchanged at 70% (at least 200 px tall), the row at 82%, the gap between Levels and Play is at least 48 px, nothing sits under the gesture bar or the notch at 1080 × 1920, 2400 and 2640; focus order is Levels, Play, Shop, Book, Settings; the button shows "★ n / 90"; the entry total is 0.49 s and the lock after Home 0.69 s.
- M3-AC-46. **Map:** tier panels with name, rule icons and five 136 px nodes in two rows; tier 1 at the bottom; locked, open (first uncleared pulses), cleared (stars) and finale states; the list opens scrolled to the first uncleared level; a locked node shakes and does nothing; the header shows the star total; Back returns to the menu.
- M3-AC-47. **Start card:** shows tier and level, the goal, the drops, one chip per rule (a Timer chip with the seconds), the three star slots with their icons, Start and Back; the one-line explainer shows once per rule per install (cleared by Reset progress); Start starts the level after a 0.2 s fade and a touch during it drops nothing.
- M3-AC-48. **Level HUD (Board 2026-12-06):** the goal pill replaces the Best pill in the same place (ends at x 446 at 1080 × 1920) with the goal on the left, a thin divider, and the drop icon and the drops number on the right; **the pill has one fixed width** (the same pixel width for Score, Make and Survive, and for every goal number and every drops number from 0 to 999: the divider never moves); **there is no separate drops chip**, and nothing sits between the score and the pill; the pill is clear of the timer ring, the power-up button and fan, the hint pill and Pause; the arrow band is inside y 380 to 550, full pool width, above the highest line and below the waiting puffer, and catches no touch; the water band, the streaks and the surge catch no touch either.
- M3-AC-49. **Win overlay:** the celebration lasts 1.0 s; stars fill 0.3 s apart with `coin` at pitch 1.0, 1.25, 1.5; the coin count-up follows M2 AC-5; a replay shows "+0"; a tier row appears only on a tier completion; buttons top to bottom **Next level, Try again, Levels, Home** (Board 2026-12-06); Next level opens the next start card and is absent on `6-5` (the other three stay); Home goes to the main menu with no map in between and pays and logs nothing more.
- M3-AC-50. **Fail overlay:** ribbon, one cause line ("The pile got too high." or "Out of drops."), the goal progress, no coin row, buttons top to bottom **Try again** (primary, as Play again), **Levels, Home, Shop** (Board 2026-12-06); Home goes to the main menu with no map in between; Shop returns to the overlay.
- M3-AC-51. **Pause in a level** shows Resume, Restart, Settings, Recalibrate tilt (conditional) and Levels, with no Home (Home is on the two overlays only, AC-49, AC-50); Levels abandons the attempt, logs `quit`, pays nothing; the level clock, tide, timer, events and physics are frozen.
- M3-AC-52. **Android Back** follows 7.7: map to menu, start card to map, game opens Pause, Pause resumes, win and fail overlays go to the map (Home on either overlay goes to the menu, Board 2026-12-06), ignored during the win celebration and the fail sink.
- M3-AC-53. No ad, ad button, ad placeholder or ad SDK call exists in any level screen (M2 AC-51 extends to M3).

**Settings and save**
- M3-AC-54. In a release build Settings has no Twist variant selector and no Tilt control (Board 2026-12-06: Sound, Music, Haptics and Reset best score only); a debug build has the selector (endless only), **Unlock all levels** and **Clear level progress** with confirm; "Reset best score" changes no level, coin, power-up or book value.
- M3-AC-55. A version 1 `progress.cfg` loads with coins, power-ups and book intact and level sections at their defaults, and the next write is version 2; a corrupt or empty file loads the `.bak` or the first-launch state without a crash or an on-screen error; out-of-range values are clamped.
- M3-AC-56. Level progress, the explainer flags and the daily date survive an app restart; "Reset progress" clears them.

**Log**
- M3-AC-57. A level attempt appends one line with the 11 new columns of 11.1 after the old 22; `ended` is `clear`, `loss`, `out_of_drops` or `quit`; `variant` shows the effective variant; an endless line has `mode` = `endless` and empty level columns; an old log's lines are not rewritten.

**Audio, feel, haptics**
- M3-AC-58. The five new cues exist with the names `current_warn`, `current_gust`, `shark_warn`, `shark_gulp`, `level_clear`, obey Sound off, and play no game cue on the menu or the map; `current_gust` stops at once on Pause, Levels and Game Over; `level_clear` never plays while `whale_chord` plays.
- M3-AC-59. Haptics of 30 ms (gust start), 40 ms (bite), 120 ms (goal met) and 20 ms (each star) fire only with Haptics on.

**Twists with the M2 features**
- M3-AC-60. In a level with each of Tide, Tilt, Current, Timer and shark: a Pop, a Shrink, a Wave now and a book unlock each work as in M2; a Buoy's lift and hop work; a Jellyfish static; the wave meter works; none of M2's acceptance criteria 1 to 56 changes in the endless game.
- M3-AC-61. The tier clear shows `level_clear` at pitch 1.15 then `book_unlock` 0.25 s later.
- M3-AC-62. Each level of tiers 5 and 6 can be completed once by tilting the phone (motion only, one thumb for the taps; a manual QA run on a phone, noted in the report). There is no run with tilt buttons: they do not exist (Board 2026-12-06). The Board accepted that a player who cannot tilt finds these tiers harder (4.6); QA does not test for them.

**Daily challenge (if built)**
- M3-AC-63. The Today card shows only after `3-2` is cleared; the day's level is chosen by the local date from the `daily` ids whose level index is at most `unlocked` (never an unreached level, and never an empty list: with `3-2` just cleared, `unlocked` is at least 13 and `3-2` is the only eligible id, so every date offers `3-2`; at `unlocked` = 30 all 12 ids are eligible); its seed is the date; the first clear of the day adds 40 coins once; a second clear the same day adds 0; the next date offers a level again; a daily log line has `mode` = `daily`.

---

## 14. Art list and UI list

### 14.1 For `game-artist`

Style: the existing sheet (`docs/art/style-sheet.md`): flat vector, thick navy `#2B2D42` outline, round, two tones, big eyes. The visitor shark and the arrow are **not pool pieces** and must not look like one: no bubble. **Name and readability:** the visitor is called the **"hungry shark"** everywhere in text a person reads (UI text, docs, art file names, start-card explainer), never just "Shark", because the size-9 piece is the **Shark** creature (id `shark` in `data/balance.json`) and the two appear together in `6-5` (Make 9). The visitor's tunables, cues and log columns keep the `shark_` prefix of this file (the creature id is exactly `shark`, so no id clashes); the short column heading "Shark" in the tables of 3.3 and 3.4 means the hungry shark visit. The visitor must not be confused with the size-9 piece: it is a **flat navy silhouette** in the water that is never inside a bubble and never in the Shark creature's colours, and its open-mouth bite frame is larger and plainer than the size-9 art. `art-check`: shown side by side at 1080 px wide, a tester tells them apart at once.

| # | Asset | Notes |
| --- | --- | --- |
| 1 | **Visitor shark** | A silhouette for the glide (a soft navy at 35% opacity, side view, no face) and a cute round open-mouth pose for the bite (the existing shark's colours, **no teeth**, a big "O"), plus a burp bubble. Built from the existing shark art where possible; separate mouth layer. Not inside a bubble. |
| 2 | **Shark marker** | A ring with a small fin icon, in a colour that is not white, not the limit line's red and not the timer's warning colour; reads without colour by the fin icon. |
| 3 | **Current arrow** | One chevron SVG tiled by the engine into 1 to 3 chevrons, left and right (a flip is allowed); translucent white with a navy edge. |
| 4 | **Current streaks** | A small elongated bubble sprite for the stream particles (reuse the bubble if it reads). |
| 5 | **Rule icons** (5) | Tide (a wave over a line), Current (an arrow), Tilt (a tilted phone), Timer (a ring with a hand), Shark (a fin). One-colour navy, the M1 icon rule, also used on chips and tier panels. |
| 6 | **Goal icons** (3) | Score (a target flag), Survive (a bubble stack), Drops (a falling drop). One-colour navy. Make uses the creature's own picture. |
| 7 | **Star** | Filled gold, empty outline, and the two bonus variants (a power-up with a cross; a wave) in filled and empty forms. 48 px and 96 px. |
| 8 | **Level node** | The four states: locked, open, cleared, finale ring; 136 px. |
| 9 | **Tier panel headers** (6) | A small illustrated header per tier (shallows, sandbar, tide pool, open water, kelp, the deep) in the existing palette; may be one panel with six tints and an icon each. |
| 10 | **Win banner and tier ribbon** | "Level clear" and "Climb complete" ribbons; a star burst behind them. Text is rendered by the UI, not in the art. |
| 11 | **Menu Levels icon** | A small path with a flag, one-colour navy. |
| 12 | **Gift ribbon** | A small ribbon for the assist Pop in the fan and a sparkle for the gift ring around Next. |
| 13 | **Tier trophies** | **Not in M3** (12.2). |

### 14.2 For `ui-designer`

| # | Item | Notes |
| --- | --- | --- |
| 1 | **Level map screen** | Tier panels, nodes, scroll to the current level, header with star total, Today card (hidden until built), Back. `scenes/ui/levels/` (new). |
| 2 | **Level node and tier panel components** | Four node states; panel with rule icons. |
| 3 | **Level start card** | Goal row, rules row with chips, stars row, one-line explainer, Start, Back. |
| 4 | **Goal pill (with the drops count)** | One HUD element of 7.4, inside `hud.tscn` (Board 2026-12-06: the separate drops chip is removed). |
| 5 | **Current arrow overlay and shark marker** | Drawn in the game layer, no touch capture. |
| 6 | **Level win and fail overlays** | Stars, coin and tier rows, the button columns (win: four buttons; fail: four buttons; Home on both, Board 2026-12-06). |
| 7 | **Pause variant for level mode** | The button set of 7.8. |
| 8 | **Menu Levels button** | 7.1, the star total and the daily dot. |
| 9 | **Settings** | The variant selector hidden in release; the two new developer buttons. |

**Existing components to reuse:** `PrimaryButton` (Start, Next level, Try again), `SecondaryButton` (the Levels button, Back, Try again on a win, Levels, Shop), `ModalPanel` (the start card, the overlays), `SectionHeader` (the map header), `CreaturePreview` (the Make goal and the book rows), `ScoreDisplay` (the star total; the drops number sits in the goal pill), `CoinPill` and the count-up of M2 9.1 (the coin rows), `PowerUpSlot` (the assist Pop), the `HudPanel` and Best pill language (the goal pill), `UiMotion` for press scale and entry, the tokens in `scripts/ui/ui_tokens.gd`.

---

## 15. How this stays in the data

Level content lives in `data/levels.json` and the new keys in `data/balance.json` (section 10); both are edited by `game-designer`. Code reads them through `scripts/common/balance.gd` and a new levels loader, and keeps no literal. A balance pass after the playtest (task M3-13) changes only the data.

---

## 16. Task split proposal

In order. "After" is a dependency (a Paperclip blocker relation). **Parallel** tasks do not share files. `scripts/game/game.gd` and `scenes/ui/ui/ui.tscn` are hotspots: tasks that touch them go **one after the other**.

| # | Task | Owner | After | Rough write set |
| --- | --- | --- | --- | --- |
| M3-01 | This design | `game-designer` | none | `docs/design/m3-design.md` |
| M3-02 | Add the keys of section 10 to `data/balance.json`, write `data/levels.json` (30 levels of 3.4 and the `daily` list), and the data-check test list of 3.5 as a specification | `game-designer` | M3-01 approved | `data/balance.json`, `data/levels.json` |
| M3-03 | Wording-only update of `docs/vision.md` (pillar 3 and the M3 row), `docs/design/m1-design.md` (4.1 closed, Settings) and `docs/design/m2-design.md` (the overrides at the top) | `game-designer` | M3-01 approved. **Parallel** with M3-02 | `docs/vision.md`, `docs/design/m1-design.md`, `docs/design/m2-design.md` |
| M3-04 | M3 audio spec for the five new cues and the reuse rules of 8.2 | `game-designer` | M3-01 approved. **Parallel**. **Time-critical** (decision 19) | `docs/audio/m3-audio-spec.md` (new) |
| M3-05 | Art: the list of 14.1 and a style-sheet section | `game-artist` | M3-01 approved. **Parallel** | `art_src/**`, `assets/levels/**`, `assets/ui/art/**`, `docs/art/style-sheet.md` |
| M3-06 | Level core, no scene: the levels loader and data checks (3.5), the seeded queue, the goal tracker, the stars and the rewards (2.6), the drop budget and the end window (2.3), the save v2 (9) | `gameplay-programmer` | M3-02 | `scripts/common/level_book.gd` (new), `scripts/common/progress_store.gd`, `scripts/game/level_runner.gd` (new), `scripts/game/piece_queue.gd`, `tests/test_levels.gd`, `tests/test_progress_store.gd` |
| M3-07 | Level mode in the game: start a level, goal and budget wiring, win and fail flow, the per-level overrides (tide, tilt, timer, mix), the level clock, the endless game untouched, the assist | `gameplay-programmer` | M3-06 | `scripts/game/game.gd`, `scripts/main/main.gd`, `scripts/game/tide.gd`, `scripts/game/drop_timer.gd`, `tests/test_level_mode.gd` |
| M3-08 | **Stage A UI:** menu Levels button, level map, node and panel components, start card, the Pause variant | `ui-designer` | M3-06, M3-05 | `scenes/ui/levels/*` (new), `scenes/ui/main_menu/*`, `scenes/ui/pause/*`, `scripts/ui/levels/*`, `scripts/ui/ui_tokens.gd`, `scenes/ui/ui/ui.tscn` |
| M3-09 | Level HUD (goal pill with the drops count; the separate chip was dropped, Board 2026-12-06) and the win and fail overlays | `ui-designer` | M3-07, M3-08 (shared `ui.tscn` and tokens) | `scenes/ui/hud/hud.tscn`, `scenes/ui/level_result/*` (new), `scripts/ui/hud/*`, `scripts/ui/level_result/*` |
| M3-10 | Wire it together, stage A: coins and stars at the win, the log columns of 11.1, the Settings change of 6.3 and the debug buttons, the rule explainers, the audio cue names | `gameplay-programmer` | M3-07, M3-09 | `scripts/game/game.gd`, `scripts/common/playtest_log.gd`, `scripts/ui/settings/*`, `scripts/common/settings_store.gd`, `scripts/game/sound_stub.gd`, `tests/*` |
| M3-11 | **Stage B:** the Ocean Current: field, schedule, arrow overlay hook, loss grace, tilt sum | `gameplay-programmer` | M3-10 | `scripts/game/current_field.gd` (new), `scripts/game/event_scheduler.gd` (new), `scripts/game/piece.gd`, `scripts/game/loss_tracker.gd`, `scripts/game/game.gd`, `tests/test_current.gd` |
| M3-12 | Arrow overlay, stream particles and the shark marker components | `ui-designer` | M3-11, M3-05 | `scenes/ui/hud/*`, `scripts/ui/hud/*`, `scripts/game/effects.gd` |
| M3-13 | **Stage C:** the hungry shark and gift pieces: target query, visit, bite, denied, queue gifts | `gameplay-programmer` | M3-11 | `scripts/game/shark_event.gd` (new), `scripts/game/event_scheduler.gd`, `scripts/game/piece_queue.gd`, `scripts/game/game.gd`, `tests/test_shark.gd` |
| M3-14 | Audio files into the build | `gameplay-programmer` | the Board's files, M3-10 | `assets/audio/**`, `scripts/game/sound_stub.gd` |
| M3-15 | QA pass on section 13 (stages A to C) and the level playtest (11.2) | `qa` | M3-10, M3-12, M3-13 | `docs/qa/**` |
| M3-16 | Balance pass on `data/levels.json` and `data/balance.json` from the playtest | `game-designer` | M3-15 | `data/levels.json`, `data/balance.json` |
| M3-17 | **Stage D (optional):** the daily challenge | `gameplay-programmer`, then `ui-designer` for the card | M3-16 | `scripts/common/daily.gd` (new), `scripts/ui/levels/*`, `tests/test_daily.gd` |

Why this order: the **level core (M3-06)** has no scene and runs beside the art and the audio spec; `game.gd` is touched by M3-07, M3-10, M3-11 and M3-13 so those go in a line; `ui.tscn` and the tokens are touched by M3-08 and M3-09 so those go in a line. Stage A ends at M3-10 and is **playable and testable without the Current or the shark**; stage B and C add the new mechanics; the balance pass M3-16 comes after the first playtest.

---

## 17. Decisions for the Board, and open questions

**Board to confirm** (each has a proposal written into this file; change it and only the cited place changes):
1. **6 tiers × 5 levels = 30 levels (2.1, 3.4).** Alternative: ship tiers 1 to 3 first. Recommended: 30, staged by tier (stage A to C).
2. **Stars: three independent badges, never gating (2.4).** Clear, No power-ups, Calm water. Alternative: no stars. Recommended: stars, because they are the replay reason without lives.
3. **A fixed seed per level, the same pieces every attempt (2.7).** Alternative: random each attempt. Recommended: seeded; the endless game stays random.
4. **A drop budget on every level and a fail "out of drops" (2.3).** Recommended: yes; it bounds length and gives a no-timer level its pressure.
5. **Coins: first clear, first star and first tier only; replays and fails pay nothing; the M2 formula is not used in levels (2.6).** Recommended: yes (no farm).
6. **The assist: a free Pop after 3 failed attempts in a row (2.5).** Alternative: none. Recommended: yes, mild, no lives.
7. **Food chain as an event, not a permanent rule (5.1).** Recommended: event.
8. **Events shipped: hungry shark, current gust (as the Current rule) and gift pieces; plankton bloom and slack water later (5.3).**
9. **The shark target rule (5.2):** nearest to the entry wall, sizes 1 to 4 only, specials and size 5+ immune, 3.0 s warning, denied if the target is gone, cute gulp with no violence.
10. **The Current never pushes a falling piece, and the loss timer is frozen during a gust and 1.5 s after (4.2).** Recommended: yes; it keeps "a tap lands where it is tapped" and "never kills a game unfairly".
11. **Drop timer in tiers 5 and 6, 8.0 s down to 5.0 s, floor 5.0 (3.3).** The M1 playtest range allows 4 to 8 s; 4.5 or lower only after the playtest.
12. **Menu (7.1): Levels as a wide secondary button at 56%, in the band that M2 reserved for the chest; Play stays the primary button at 70%.** Alternative: make Levels the primary button. Recommended: Play stays primary (the endless game must stay).
13. **The Settings variant switch (6.3): removed from release builds, kept in debug builds for the endless game. "Tilt control: Motion / Buttons" is removed in every build (Board 2026-12-06, 4.6).**
14. **Director: pillar 3 reading.** The endless game becomes the plain game (variant None), so "the water moves, the player answers" is carried by the levels. `docs/vision.md` pillar 3 and the M3 roadmap row need a wording update (task M3-03). If the Board wants the endless game to keep a twist, the Settings change of 6.3 and AC-19 change.
15. **Daily challenge: ship in M3 as the last task (12.1), cut first if the schedule slips.** Recommended: yes; it is small once levels exist.
16. **My Aquarium: after M3 (12.2).** M3 reserves the save section and the six trophy ids. **(M4, Board 2026-12-07: decided and built in M4, m4-design 2.)**
17. **Leaderboard: after M3 (12.3)**, blocked on the Play Games plugin and an Android export preset, both needing Board approval (`AGENTS.md` rule 3). **(M4, Board 2026-12-07: decided in M4, m4-design 5 and decision D14; the plugin and the export change still need Board approval by name, D15 and D16.)**
18. **Rewarded ads and revive (12.4): undecided.** Two level hooks are listed (revive on a pile fail, +5 drops on out of drops); nothing is drawn. **(M4, Board 2026-12-07: decided in M4, m4-design 6; both hooks become placements, decisions D7 to D11.)**
19. **Audio generation (8.2).** The ElevenLabs plan named in the M2 design ends 2026-12-09. The five M3 prompts are in 8.2; the Board is asked to pass them before then, or to name another source.

**Open questions**
1. **A blue-whale-clear goal.** Not shipped: 253 drops of mass at least (2.3). Revisit only if the Board accepts a 9 minute level, or after a rule that makes mass cheaper.
2. **Tilt as a tier-5 tool.** (Board 2026-12-06: Tilt is phone motion only and a player who cannot tilt accepts harder tiers 5 and 6, 4.6.) The M1 playtest result for Tilt ("In control" mean, tilt seconds per minute) was not in the read set. If Tilt failed there, tier 5 keeps the Current and the timer and drops the Tilt rule, and Tilt stays out of tier 6; the level table changes only in the `tilt` column.
3. **Telegraph colours.** The marker and arrow colours are for `game-artist` and `ui-designer` within the three exclusions of 5.4.
4. **Spawn mix and score goals** are set from estimates (2.96 score per mass unit). The first playtest sets them (11.2).
5. **Level time** assumes 2.1 s a drop (the M2 typical game). A faster or slower playtest shifts every level's length; `drops_max` follows.
6. **The daily clock.** The device date can be changed (12.1). Accepted until the daily has a reward worth the effort.
7. **Assist and ★ No power-ups.** The assist Pop is not a purchase; counting it as a use is a choice (2.4). Watch whether testers feel it penalises help.
8. **Skip.** A player stuck on a level has the endless game for coins and the assist, but no skip. If the playtest shows stuck players leaving at one level, add a rule in a later round, not a lives or energy system.
