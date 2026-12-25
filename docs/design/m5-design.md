# Tide Merge: M5 design (climb tiers 7 and 8, Plankton bloom, Slack water, Event Maps)

Status: draft for `director` review, then Board approval. Task SOU-182 (2026-12-08). Follows the Board decisions of 2026-12-08 (1C: both new climb maps and a separate Events track; 2X+Y: recombine the existing events and ship the two events deferred in `docs/design/m3-design.md` 5.3, E4 Plankton bloom and E5 Slack water), `docs/vision.md`, `docs/design/m3-design.md` and `docs/design/m4-design.md`. Owner: `game-designer`.

**What this file is.** The one design reference for M5: **eight climb tiers** (tiers 7 and 8 added, 40 levels), the two **new in-game events** (E4 Plankton bloom, E5 Slack water) and a third play track, **Event Maps** (12 fixed maps). The data, programmer, UI, art, audio and QA Tasks are written from it (section 13). Every number is a **starting value**, expected to change after the playtest like the M1 to M4 numbers. Numbers marked "estimate" come from the arithmetic of `m3-design.md` 2.3 and 3.3; **no M3 or M4 playtest data was in the read set of this Task**, so nothing here is a measurement. This Task is design only: no `data/` file, no code and no art is changed.

**Two names that look alike.** *Events* (no hyphen) are the in-game events of `m3-design.md` 5.3: E1 hungry shark, E2 current gust, E3 gift piece, E4 Plankton bloom, E5 Slack water. *Event Maps* are the 12 maps with ids `E-01` to `E-12` (a hyphen and two digits). A map is built from events; it is not an event.

**What it overrides.** No earlier file is edited by this Task. Where this file differs from them, **this file wins** for the items below; a wording-only Task brings the old files in line (section 13, M5-03).
- `m3-design.md` 2.1 and 3.2 to 3.4 (6 tiers, 30 levels, "tier 6 at the top"): the climb has **8 tiers and 40 levels**; levels `1-1` to `6-5` are **unchanged** (section 2).
- `m3-design.md` 3.5 (data checks): check 1 (ids `1-1` to `8-5`) and check 4 (`tier_hazard_cap` has 8 entries) change; checks 2 and 7 to 11 are kept; new checks 12 to 17 are in 9.4. The 30 levels still pass every old check.
- `m3-design.md` 5.3: **E4 and E5 ship** in M5 (the "No, later" cells). 5.4 gets the two scheduler additions of section 5. Nothing else in 5.4 changes.
- `m3-design.md` 7.2 (level map: "tier 6 at the top", the header "★ n / 90"), 7.5 ("Climb complete" and "Next level absent" on `6-5`), 9.1 (`unlocked` 1 to 30), 12.1 (daily: level index 1 to 30): the numbers follow `level_count()` = 40. Tier 6's finale `6-5` is no longer the end of the climb: `8-5` is (7.4).
- `m4-design.md` 2.4 and 2.5 (six trophies), 5.1 ("total stars, 0 to 90"), 8.1 (`trophy_seen` 0 to 63, `placed_count` up to `aquarium_max_placed` + 6): **eight trophies, total stars 0 to 120, masks 0 to 255, `placed_count` up to + 8** (section 7).
- `docs/vision.md`: the roadmap gets an M5 row (done in this Task).

**Rules for this round (Board, 2026-12-08, and the product rules that still bind).**
- **Both** new climb maps **and** a separate Events track (decision 1C). The daily challenge stays; Events is a **third** track, not a replacement for it.
- **Leaderboard "Total stars" stays the climb star total only**: `3 × level_count()` = **120**. Event Maps add no climb stars and no leaderboard value.
- **First-clear coins only** on Event Maps (6.5). No stars, no trophy, no ranking, no streak.
- **No other new mechanic.** E4 and E5 are the two events named in `m3-design.md` 5.3. Event Maps reuse the existing rules and events; they add no rule of their own.
- Out of scope: padding tiers 1 to 6, Play Console and AdMob work, endless-game changes, seasonal or server rotation of Event Maps. The M4 rewarded-ad rules apply unchanged to Event Maps (6.6).
- **No energy, no lives, no gacha, no ad that interrupts** (`docs/vision.md`, `AGENTS.md` product rules). A failed map costs nothing and is retried at once.
- **No copied references.** Every rule, level and name below is original.

**Pillar check.** The four pillars are unchanged.
1. *One thumb, instantly readable.* Both new events are telegraphed 2.0 s ahead with a shape that does not depend on colour or sound (a chip with a sparkle and "×2"; a chip with a flat-water icon and a flat surface). The Events tab sits at the thumb, above Back. The rules of a level are on its start card, with a one-line explainer the first time each rule appears.
2. *Merges feel like a splash.* Bloom makes the merge the louder moment: a golden pop and a doubled score number. Nothing weakens a merge.
3. *The water moves, the player answers.* Tiers 7 and 8 recombine the movers of M3 (tide, current, shark, timer) and add one answer to **time** the merges (bloom) and one **breather** the player can plan around (slack water). Nothing is random: every level and map has a fixed seed and every event runs on a fixed, telegraphed schedule.
4. *Respect the session.* A level or map lasts 1.7 to 3.9 minutes by its drop budget (2.4, 6.4); a failed one restarts in one tap; there is no wait, no energy and no pop-up; the Events tab is a choice, never pushed.

---

## 1. Scope of this round

In: climb tiers 7 and 8 (2), E4 Plankton bloom (3), E5 Slack water (4), the shared scheduler rules (5), Event Maps (6), save, trophies and stars (7), screens, feel and sound (8), tunables, data layout and data checks (9), log and playtest (10), acceptance criteria (11), art and UI lists (12), task split (13), Board decisions and open questions (14).

Not in: a new creature, power-up or special piece; a new goal type (no whale goal, `m3-design.md` 2.2); changes to tiers 1 to 6; a trophy or stars for Event Maps; Event Map rotation, seasons or a server; endless-game events; the Play Console and AdMob steps of M4.

**Recommended build order** (so the producer can cut by stage; tasks in section 13):
- **Stage A, data and loader:** the 10 climb levels, the 12 maps and the keys; the loader reads them; the checks run.
- **Stage B, the events E4 and E5 in the level machinery.**
- **Stage C, the climb to 40 levels:** save, trophies, stars, migration. Playable end to end with the plain climb.
- **Stage D, Event Maps:** the track, its save, its screen.
- **Cut order if the schedule slips:** Event Maps UI polish first, then the Events track itself (tiers 7 and 8 and E4/E5 still ship), then slack water (bloom alone still gives tier 7).

---

## 2. Climb tiers 7 and 8

### 2.1 Shape of the climb

- **8 tiers of 5 levels = 40 levels.** A level has an id `T-N`: `1-1` to `8-5`. `level_tiers` = 8, `levels_per_tier` = 5.
- **Linear and never star-gated**, as `m3-design.md` 2.1. Level `7-1` opens when `6-5` is cleared; `8-1` when `7-5` is cleared. The 5th level of a tier is its **finale**. The climb ends at `8-5`.
- **Names of the new tiers** (map, start card): **7 Storm Shelf**, **8 Abyss Gate** (the Board's suggested names, kept).
- **Stars:** three per level as in M3 (Clear, No power-ups, Calm water). The climb total is **40 × 3 = 120**.
- **Seeds:** `seed` = 1000 × tier + 10 × number (`7-1` is 7010, `8-5` is 8050). Unique, and below the Event Map seeds (6.4).

### 2.2 The two new tiers

| Tier | Name | New in this tier | Hazards in its levels | Goals | Mix | Timer |
| --- | --- | --- | --- | --- | --- | --- |
| 7 | Storm Shelf | **E4 Plankton bloom** (in the three Score levels) and new recombinations | Tide, Current, shark, timer in pairs (cap 3, only the finale reaches 3) | Make 9, Score, Survive | heavy, crowded | 7-3: 7.0 s |
| 8 | Abyss Gate | **E5 Slack water** (in four levels); bloom and slack together in the finale | Tide, Current, shark, timer (cap 4, only the finale reaches 4) | Make 8 to 9, Score, Survive | crowded | 6.0 s down to 5.0 s |

**One new thing per tier.** Tier 7 teaches the bloom; tier 8 the slack. Tilt is on in every level of tiers 5 to 8. **Bloom is authored only in Score levels** (it only changes the score; data check 12), and **Slack only in levels with a tide, a current or a shark** (it has nothing to calm otherwise; data check 13). The level that teaches an event is the first one with it in its tier and the easiest of the tier on goal ratio (`7-1`, `8-1`).

Tier 7 is not "tier 6 plus bloom": its levels use **one or two hazards** (the finale three), where tier 6 used three and four, so the new event is learned in a lighter pool. Tier 8 returns to the tier 6 weight and adds the breather.

### 2.3 The numbers that rise

| Tier | Timer s | Current strength (g) and interval s | Tide (low to high, period s) | Tide peak speed (units per s) | Shark interval s | Mix (mean mass) | Budget slack on Make goals | Bloom (first / interval s) | Slack (first / interval s) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 7 | 7.0 (one level) | 1 (0.10 g) at 20; 2 (0.18 g) at 16 | gentle 107 to 123, 60; standard 100 to 130, 45 | 0.84; 2.09 | 28 | heavy (4.98), crowded (5.40) | 2.0 (one level) | 15 / 30 to 24 / 33 | none |
| 8 | 6.0, 5.5, 5.0 | 2 (0.18 g) at 16 and 18; 3 (0.28 g) at 12 and 14 | standard, fast (100 to 130, 36) | 2.09; 2.62 | 25, 28 | crowded (5.40) | 2.2 to 2.7 | 20 / 36 and 24 / 40 | 24 / 45 to 38 / 48 |

All current strengths stay below the Tilt maximum 0.35 g (`m3-design.md` 3.3). The timer never goes under the floor 5.0 s. Spawn mixes, tide presets and strengths are the existing ones in `data/balance.json`; **no new mix is added**.

### 2.4 The 10 levels

Columns as `m3-design.md` 3.4: Drops is `drops_max`; Current is "strength / interval s" (pattern right, left, ... , first gust at 12 s of level time); Shark is the hungry shark's interval (first visit at 20 s); a dash is none. **Bloom** and **Slack** are "first / interval" in seconds of level time: `first_s` is the moment the **effect** starts, its glow starts 2.0 s earlier (3.1, 4.1). Tilt is on in every level. Gifts are "piece@n". Tide: G gentle, S standard, F fast.

| Id | Goal | Drops | Mix | Tide | Current | Shark | Timer | Gifts | Bloom | Slack |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 7-1 | Score 1245 | 70 | heavy | – | 1 / 20 | – | – | – | 15 / 30 | – |
| 7-2 | Make 9 (Shark) | 104 | heavy | G | – | 28 | – | Pearl@50 | – | – |
| 7-3 | Score 1745 | 90 | crowded | S | – | – | 7.0 | – | 20 / 32 | – |
| 7-4 | Survive 80 | 80 | crowded | – | 2 / 16 | 28 | – | Buoy@35 | – | – |
| 7-5 | Score 2080 | 100 | crowded | S | 2 / 16 | 28 | – | Pearl@45, Buoy@70 | 24 / 33 | – |
| 8-1 | Make 8 (Dolphin) | 64 | crowded | S | 2 / 18 | – | – | – | – | 24 / 45 |
| 8-2 | Score 1910 | 96 | crowded | – | – | 25 | 6.0 | – | 20 / 36 | – |
| 8-3 | Make 9 (Shark) | 104 | crowded | F | 2 / 16 | – | – | Pearl@50 | – | 26 / 48 |
| 8-4 | Survive 90 | 90 | crowded | – | 3 / 14 | 28 | 5.5 | Buoy@40 | – | 28 / 42 |
| 8-5 | Score 2225 | 110 | crowded | F | 3 / 12 | 25 | 5.0 | Pearl@45, Buoy@80 | 24 / 40 | 38 / 48 |

The Shark in the Goal column of `7-2` and `8-3` is the size-9 creature; the Shark column is the hungry shark visit (`m3-design.md` 3.4).

**Read it as.**
- **Hazards per level** (tide, current, shark, timer): 7-1: 1, 7-2: 2, 7-3: 2, 7-4: 2, 7-5: 3 (finale); 8-1: 2, 8-2: 2, 8-3: 2, 8-4: 3, 8-5: 4 (finale). Bloom and slack are **not hazards** (3.1, 4.1); tilt and gifts are not counted either (`m3-design.md` 3.1).
- **Time per level** (drops × 2.1 s, estimate): 7-1 2.5 min, 7-2 3.6, 7-3 3.2, 7-4 2.8, 7-5 3.5; 8-1 2.2, 8-2 3.4, 8-3 3.6, 8-4 3.2, 8-5 3.9. All inside 0.5 to 4.2 minutes (`m3-design.md` 2.3).
- **Make slack** (drops over perfect drops at the level's own mix: Make 9 needs 52 drops at heavy and 48 at crowded; Make 8 needs 24 at crowded): 7-2 104 / 52 = 2.00; 8-1 64 / 24 = 2.67; 8-3 104 / 48 = 2.17. Every one is at least the data floor 1.8 (`m3-design.md` 3.5 check 2: 94, 44 and 87 drops).
- **Score goals set with the bloom credit** (2.5). Ratio = score / (2.96 × mean mass × drops × m), where m is the bloom multiplier of 2.5: 7-1 0.95 (m 1.272), 7-3 1.00 (1.212), 7-5 1.06 (1.229), 8-2 1.04 (1.198), 8-5 1.08 (1.173). A ratio of 1.0 is a typical player's yield with no loss and no bloom skill; the data cap is 1.149 (`m3-design.md` 3.5 check 2). `7-1` is the easiest Score level of tier 7 and teaches the bloom with one gentle current.
- **Tier 7 variety:** three Score levels (the only ones where bloom has a use), one Make, one Survive; every pair of levels uses a different hazard mix. **Tier 8 variety:** two Make, two Score or Survive with timers, one finale.
- **Gifts:** every index is at least 4 and at most `drops_max` (check 9); a Buoy's float height 132 stays above the highest tide 130.

### 2.5 Authoring rules for Score levels with bloom

The M3 floor on Score goals assumed no bonus (`m3-design.md` 2.3). Bloom adds one, so the checks and the targets credit it.

- **Level time estimate** T = `drops_max` × `level_est_s_per_drop` (2.1).
- **Bloom windows that fit**: n = floor((T − `first_s` − `bloom_duration_s`) / `interval_s`) + 1 (0 when T is under `first_s` + 10).
- **Coverage** = min(1, n × `bloom_duration_s` / T). **Multiplier** m = 1 + `level_bloom_credit` (0.8) × coverage. A level with no bloom has m = 1, so every old level passes unchanged.
- **Every grid slot is counted.** A bloom glow is never skipped by a slack (5.2: a slack blocks only hazards), so a bloom and a slack may overlap and every credited window can fire. A bloom slot that a hazard's telegraph defers (at most `event_defer_max_s` = 6.0 s) is still counted, since deferral only shifts it; a slot skipped after 6.0 s would remove it, so the credit is an upper bound in that rare case.
- **Credit 0.8, not 1.0:** if merges were spread evenly the bonus would be the full coverage; a player who times a big merge into a bloom does better, a player who is busy with a hazard does worse; 0.8 is a cautious middle until the playtest (open question 1).
- **Data check:** `score` ≤ `level_max_score_per_unit` (3.4) × mean mass × `drops_max` × m. **Target:** `score` = ratio × 2.96 × mean mass × `drops_max` × m, with the ratios of 2.4.
- Worked example, `7-5`: T = 210 s, n = floor((210 − 24 − 10) / 33) + 1 = 6, coverage = 60 / 210 = 0.286, m = 1.229; check cap 3.4 × 5.40 × 100 × 1.229 = 2,256; target 1.06 × 2.96 × 5.40 × 100 × 1.229 = 2,082, written 2,080.

### 2.6 Coins for the new tiers

Same rules as `m3-design.md` 2.6: **first-time rewards only**, replays and fails pay nothing, the M2 formula is not used in levels.

| Event | Coins | Starting values (tiers 1 to 6 unchanged) |
| --- | --- | --- |
| First clear of a level | `level_clear_coins[tier]` | 15, 20, 25, 30, 40, 50, **55, 60** |
| Each bonus star earned for the first time | `level_star_coins[tier]` each | 5, 5, 8, 8, 10, 12, **13, 14** |
| First time all 5 levels of a tier are cleared | `tier_clear_coins[tier]` | 25, 30, 40, 50, 60, 100, **120, 150** |

- **Sizing.** Tier 7 pays 5 × 55 = 275 for clears, 10 × 13 = 130 for stars, 120 for the tier = **525**. Tier 8 pays 300 + 140 + 150 = **590**. The whole climb pays 1,685 + 525 + 590 = **2,800 coins** (it was 1,685). A clear takes 2.2 to 3.9 minutes and pays 55 or 60 coins, about 15 to 27 coins a minute, above the endless rate (about 11, `m4-design.md` 7.1) because it is paid once. The M4 aquarium costs 2,800 in all (`m4-design.md` 2.4): a player who finishes the climb can afford the whole tank. **That match is a coincidence of two round numbers, not a target**; the aquarium prices are reviewed after the phone test (`m4-design.md` 7.3) and the climb pays once.
- **Trophies 7 and 8** are free with the tier clear (7.3).

---

## 3. E4 Plankton bloom

### 3.1 What it is

For 10 seconds the water glows with plankton and **every merge scores double**. It is a **boon**, not a hazard: it never hurts, never moves a piece and never counts toward the hazard cap. It is telegraphed by a glow 2.0 s before. It is authored only in levels with a **Score** goal (data check 12).

### 3.2 Exact rules

| Rule | Value |
| --- | --- |
| Level data | `bloom`: `{ "first_s": N, "interval_s": N }` (null or absent: none). `first_s` is the level time at which the **effect starts**. |
| Grid | Effect k (k = 0, 1, ...) starts at `first_s` + k × `interval_s` of **level time** (`m3-design.md` 4.3). Its glow telegraph starts `bloom_warn_s` = 2.0 s earlier. |
| Telegraph | A soft gold-green glow rises from the floor and tints the water (at most 25% opacity, so a shark marker or an arrow stays readable), a few glowing motes drift up, the **Bloom chip** appears with a 2.0 s ring, cue `bloom_warn`. |
| Effect | Lasts `bloom_duration_s` = 10.0 s. While it runs, each **merge** scores `bloom_score_mult` = 2 times its normal merge points. |
| What doubles | The **merge points**: the score of the creature that the merge creates (the `score` column of the creature table, as `m1-design.md` 3), for every merge, including a merge made by a Pearl and each link of a chain. |
| What does not double | The wave sweep points, the blue whale clear bonus and its per-piece points, anything that is not a merge, coins, Ocean Book, the wave meter (a merge still adds its combo level to the meter as before). |
| Which merges count | A merge counts as a bloom merge if the frame it resolves in **starts** with the effect running (`start` ≤ t < `end`, from the state of the previous events step). A merge in the frame the effect starts is not doubled; one in the frame it ends is. This keeps the order of a frame of `m3-design.md` 5.4 (taps, goal check, loss check, then events). |
| Score pop | A bloom merge shows its doubled number with a small gold "×2" mark and a golden pop (8.1). The HUD score and the goal pill count the doubled points, so a Score goal is reached sooner. |
| End | The last `bloom_end_warn_s` = 1.0 s the chip blinks at 2 Hz and the glow dims. The multiplier holds to the end of the 10.0 s. |
| Level clock | The effect runs on the **level clock**: it is frozen in Pause, in Settings opened from Pause, in the background, in every celebration and sink (`m3-design.md` 4.3). |

### 3.3 Fairness

- **Always telegraphed.** No effect starts without its 2.0 s glow, even after a pause: the remaining glow freezes with the clock.
- **Not in the opening.** No glow starts until the first 3 pieces have been dropped, and none before `bloom_first_delay_s` = 15 s of effect time (data check 12).
- **Never a penalty.** Bloom never removes anything and never blocks an action. A level with a bloom is never harder than the same level without it.
- **It is never cancelled.** The blue whale celebration, a Revive and a pause do not cancel a glow or an effect: the level clock stops, so the window waits and goes on. (Hazard events are cancelled by the whale celebration; a boon is not, 5.3.)
- **After the last drop.** A bloom already in progress goes on through the end window (`m3-design.md` 2.3); a **new** glow does not start in the end window (the scheduler's `may_start` is false there, 5.2).
- **One telegraph at a time.** The glow holds the scheduler for its 2.0 s (5.1). The **effect** does not: a gust or a shark visit may start while a bloom runs, and that is the design (a doubled merge during a gust is a decision).
- **Readable without sound or colour.** The chip carries the sparkle and "×2"; the doubled "×2" mark is on the score pop; cue and tint help and are not needed.

### 3.4 Interaction

| With | What happens |
| --- | --- |
| **Score goal** | Doubled points reach the goal sooner. Authored levels credit it (2.5). |
| **Make and Survive goals** | No effect on the goal. Bloom is not authored there (check 12). |
| **Power-ups** | Pop, Shrink and Wave now work as usual. A Pop gives no points, so nothing doubles. The free wave of a full meter pays its normal wave points. |
| **Specials** | A Pearl merge is a merge: it doubles. A Buoy lift is not a merge. |
| **Blue whale** | The clear bonus is not doubled. The merge that creates the whale is (a size 10 or 11 merge). |
| **Stars** | None changes. Bloom is not a power-up and does not affect Calm water. |
| **Coins and Ocean Book** | Nothing. |
| **Reduce Motion** | The chip, the score "×2" mark and a plain fade of a still glow stay. The pulsing, the rising motes and the golden pop are cut (8.1). |

---

## 4. E5 Slack water

### 4.1 What it is

For 10 seconds the sea goes **slack**: the **tide holds** where it is and the surface goes flat, and **no new gust or shark visit starts**. It is a **breather**, a boon, not a hazard (it never counts toward the hazard cap). It is telegraphed by a flat-water cue 2.0 s before. It is authored only in levels that have a tide, a current or a shark (data check 13).

### 4.2 Exact rules

| Rule | Value |
| --- | --- |
| Level data | `slack`: `{ "first_s": N, "interval_s": N }` (null or absent: none). `first_s` is the level time at which the **effect starts**. |
| Grid | Effect k starts at `first_s` + k × `interval_s`. Its flat-water telegraph starts `slack_warn_s` = 2.0 s earlier. |
| Telegraph | The surface line calms to flat over the 2.0 s, the **Slack chip** (a flat-wave icon) appears with a 2.0 s ring, in a Tide level the tide indicator shows a pause mark, cue `slack_warn`. The tide still moves during the telegraph. |
| Effect | Lasts `slack_duration_s` = 10.0 s. **The tide clock is frozen:** the limit line holds the height it had at the start of the effect (no jump, no easing). **No telegraph of any other hazard event (gust, shark visit) starts** during the whole slack, glow plus effect (12.0 s). A bloom glow may start in it (both are boons, 5.2). |
| After | The tide resumes from the held phase, with no jump. The hazard events resume on their grid from the first slot due after the slack ends, after the normal `event_gap_s` = 1.0 s. |
| What it does not pause | Physics, the loss timer and the loss rule, **the drop timer** (a Timer level stays a Timer level), power-ups, the drop budget and the end window, bloom, merges and the wave meter. Slack calms the **water**, not the player's clock. |
| The grid slots inside a slack | A gust or visit whose grid time falls inside the 12.0 s is **skipped**, never deferred to the end of the slack, so a slack is never followed by a pent-up gust or visit (5.2). |
| End | The last `slack_end_warn_s` = 1.0 s the chip blinks at 2 Hz and the surface starts to ripple again. The tide resumes at the end of the 10.0 s. |
| Level clock | On the level clock, as 3.2. |

### 4.3 Fairness

- **Always telegraphed**, 2.0 s, frozen with the clock.
- **Not in the opening**, and none before `slack_first_delay_s` = 20 s. At least `slack_interval_min_s` = 40 s between two (data check 13): a slack never fills more than 30% of a level.
- **Never a penalty.** Holding the tide can only keep the line where it was; it never lifts it. The worst case is a slack that starts at high tide: the line stays at the height the player was already playing at.
- **Never cancelled** (the same rule as the bloom, 3.3).
- **A gust or visit in progress is never cut.** The slack waits for the scheduler to be free (5.1). A gust's 1.5 s loss grace (`m3-design.md` 4.2) can overlap the first part of a slack; it still ends on time.
- **Readable without sound or colour.** The flat-wave icon and the flat surface carry it.

### 4.4 Interaction

| With | What happens |
| --- | --- |
| **Tide** | The tide clock freezes for the 10.0 s and goes on from the same phase. The tide indicator shows the pause. |
| **Current and shark** | Nothing new starts for 12.0 s; slots inside are skipped (4.2). An event already running is finished first. |
| **Drop timer** | Keeps running (4.2). The timer chip and ring are unchanged. |
| **Bloom** | May overlap a slack, glow and effect alike: both are boons, so a bloom glow may start during a slack and a bloom effect and a slack together are allowed and are not a bug. A slack blocks only hazards (5.2). The authored times of `8-5`, `E-09` and `E-12` overlap on purpose in places. |
| **Gifts, specials, power-ups, stars, coins, book** | Nothing. |
| **Reduce Motion** | The flat surface is a plain fade to flat; the chip stays; no ripple on the way out. |

---

## 5. The scheduler and fairness (adds to `m3-design.md` 5.4)

### 5.1 What each event holds

`m3-design.md` 5.4 stays as it is (one telegraph at a time, the gap, the deferral, the opening, the frame order). The two new events enter the same scheduler, `EventScheduler`, through the same `add(kind, first_s, interval_s, length_s)`; the table says what each one **holds** (the `length_s` it asks for).

| Event | Kind | Holds the scheduler for | Why |
| --- | --- | --- | --- |
| Current gust | `gust` | 4.0 s (2.0 s arrow + 2.0 s gust) | M3, unchanged |
| Hungry shark | `visit` | 3.95 s (3.0 warning + 0.35 bite or arrival + 0.6 leave) | M3, unchanged |
| **Plankton bloom** | `bloom` | **2.0 s (the glow only)** | The effect is a boon and must be able to overlap a hazard; only the telegraph needs the player's full attention |
| **Slack water** | `slack` | **12.0 s (glow + effect)** | The slack **is** the quiet: it holds the scheduler **against hazards** (gust, visit) for its whole length; a bloom glow may still start in it (5.2) |

### 5.2 The two additions

1. **Hazard slots inside a slack are skipped, not deferred.** While a `slack` is the active kind, every grid slot of the **hazard** kinds (`gust`, `visit`) whose time falls inside the slack (telegraph start to end) is dropped and counted in `skipped` for that kind. **A `bloom` slot is not affected:** its glow may start during a slack (it holds the scheduler for its own 2.0 s inside the slack's hold, and no hazard could start then anyway), so every bloom window of a level fires. This replaces the "delay then skip after `event_defer_max_s`" rule for that case only. The reason: the Board's text, "the tide and the current pause", must not turn into a gust that arrives the moment the pause ends.
2. **Boons are never cancelled by the whale celebration or a revive.** `cancel_active` (M3 5.4, `m4-design.md` 6.5) ends only `gust` and `visit`. A `bloom` or `slack` already holding the scheduler, or running as an effect, waits on the frozen level clock and goes on. After the last drop (the end window) `may_start` is false for **every** kind, as today: no new glow or flat-water cue starts, an effect in progress continues.

Everything else is `m3-design.md` 5.4: the k-th slot keeps its grid time even if an earlier one was late; at most `event_defer_max_s` = 6.0 s of deferral, then skipped; never shown late and never doubled; no event moves a falling piece, the waiting piece or Next; a tap lands where it is tapped in every level; telegraph shapes are not colours.

### 5.3 Telegraph shapes (adds to `m3-design.md` 5.4)

- **Bloom chip:** a sparkle icon and "×2". **Slack chip:** a flat wave icon. Each is a chip with a 2.0 s ring that fills during the telegraph and drains over the 10.0 s effect. Neither chip is white (the armed-power-up ring), neither is the limit line's red, neither is the timer's warning colour, neither is the shark marker's colour. Both read without colour by their icon.
- Both chips may be on screen together (a bloom and a slack overlap). They never catch a touch.
- The bloom glow and the slack flat surface are **overlays on the water**; they never hide the arrow, the shark marker, the timer ring, the goal pill or Next (limits for `ui-designer`, 8.1).

### 5.4 Duty cycle (new data check 14)

To keep a level readable, the share of level time the scheduler is held by **hazards and glows** is limited: the sum over the level's gust, visit and bloom events of (held seconds / interval) must not exceed `event_duty_max` = 0.55. Slack is not counted (its quiet reduces the load). Existing levels: the worst is `6-5` at 0.49. New levels: `8-5` 0.54 (4 / 12 + 3.95 / 25 + 2 / 40), `7-5` 0.45, `E-12` 0.48.

---

## 6. Event Maps

### 6.1 What they are

**12 fixed maps**, ids `E-01` to `E-12`, each a level like a climb level (a goal, a drop budget, a seed, rules and events) that the player plays from a new **Events tab** on the Levels screen. They exist to give the player more to play with the events they know: each map is a recombination of the old events (shark, current gust, gift pieces) with the two new ones (bloom, slack), and a map has a **name** that says what it is about. They have **no stars, no trophy and no leaderboard value**. The reward is **coins, once, for the first clear** (6.5).

They use only the rules and events that already exist. They add no mechanic.

### 6.2 When they open

- The Events tab opens when **`3-5` has been cleared**: the condition is the saved `[climb] unlocked` being above the level index of `event_unlock_level` ("3-5", index 15), that is `unlocked` ≥ 16. This holds for every save that cleared `3-5` and also for the debug **Unlock all levels** (so QA can reach the maps).
- **All 12 maps open at once.** There is no order and no wall: a player who finds a map too hard plays another. A **difficulty mark** (one, two or three dots) tells the band (6.4). Nothing in the Events track gates the climb or the other way round.
- Until `3-5` is cleared the tab is visible but **locked** (a lock icon; a tap shakes it for 0.15 s and shows the line "Clear 3-5 to open" under the tab strip; *2026-12-25, SOU-274: the line is the game's message toast, floating up over the list and fading by itself; the list keeps its size*). It is visible so the player knows the track exists (pillar 1); nothing else is shown for it.

### 6.3 The Levels screen: tabs

*(The tabs' plates and the "new" dot's look: replaced by `phase4-revamp/phase4-screens.md` 7.1, Board 2026-12-19; the places, sizes and rules stay.)*

The Levels screen of `m3-design.md` 7.2 gets two tabs, **Climb | Events**.

- **Place.** A tab strip of two buttons, each 468 px wide and at least 136 px tall (952 px together), at the **bottom, directly above Back**, so it is in thumb reach. Back stays the last, always-visible button, at least 136 px tall. The tab strip and Back never scroll away. The active tab is a filled gold plate; the inactive one a glass button.
- **Climb tab:** exactly the M3 map with 8 tier panels (tier 1 at the bottom, **tier 8 at the top**), the star total in the header **"★ n / 120"**, the Today card of the daily challenge. About 3 tier panels are visible at once; the list opens scrolled so the first uncleared level is centred in the lower half.
- **Events tab:** three **band panels** in the same panel component, band 1 at the bottom and band 3 at the top. Each panel is 952 px wide: the band name, its difficulty dots, and **four map nodes in one row** (136 px round buttons, 32 px gaps; a node shows its number "01" to "12"). A node has **two states only: open and cleared** (a check; no star slots). The header shows **"n / 12"** with a flag icon (maps cleared). There is no Today card on this tab. On opening, the list scrolls so the first uncleared map is centred in the lower half.
- **Remembering the tab:** the Levels screen opens on **Climb**. After a map is played, **Levels** (win and fail overlays, Pause) returns to the **Events** tab it came from; after a climb level it returns to Climb. The choice is not saved between sessions.
- **The "new" dot.** A gold dot sits on the Events tab, and on the menu **Levels** button, from the moment the tab unlocks until the player has opened the tab once (`[events] seen`, 7.2). It is a second reason for the dot that the daily challenge already uses (`m3-design.md` 12.1); it adds no element.
- **The 3-5 win overlay** gets one extra row, **"Events open"** (the Events icon and the two words), when that clear is the one that unlocks the tab. It uses the existing cues; no new cue.
- **Map start card.** The M3 start card (`m3-design.md` 7.3) with these differences: the header reads "Event · Bloom Party" and "Map 1"; the **stars row is absent** (replaced by one line "First clear +40" in a calm chip, or "Cleared" when done); everything else is the same (goal row, drops, one chip per rule including the new Bloom and Slack chips, the one-line first-time explainer, Start, Back).
- **Win overlay for a map:** ribbon "Event clear" (no stars); the coin row ("+40", counting up as M2, or a grey "+0" on a replay); an Ocean Book row when the attempt unlocked entries; buttons **Next map** (primary, absent on `E-12`), **Try again**, **Levels** (returns to the Events tab), **Home**. The celebration length, the sounds and the Home rule are the level's (`m3-design.md` 7.5).
- **Fail overlay for a map:** the level fail overlay unchanged (`m3-design.md` 7.6, with the M4 ad rows): ribbon "Not this time", the cause line, goal progress, **Try again** (primary), **Levels**, **Home**, **Shop**.
- **Pause, Android Back, Settings:** as a level (`m3-design.md` 7.7 to 7.9). Android Back on a win or fail overlay goes to the Levels screen on the Events tab; Back on the Events tab returns to the menu.
- **Assist and retry:** the same as a level (`m3-design.md` 2.5): Try again restarts at once with the same seed; after 3 failed attempts in a row the next one starts with one free Pop (`f_<id>` is kept for events too, 7.2).

### 6.4 The 12 maps

Columns as 2.4, plus the **name**. **Band** n = ceil(map number / 4): band 1 **Lagoon** (one dot), band 2 **Swell** (two dots), band 3 **Riptide** (three dots). `seed` = **9000 + 10 × number** (`E-01` is 9010, `E-12` is 9120). Tilt is on exactly when the map has a Current (T), off otherwise (–). Bloom and slack are "first / interval" in seconds of level time.

| Id | Name | Goal | Drops | Mix | Tide | Current | Shark | Timer | Gifts | Bloom | Slack | Tilt |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| E-01 | Bloom Party | Score 665 | 50 | base | – | – | – | – | – | 15 / 30 | – | – |
| E-02 | Hungry Visit | Make 7 (Octopus) | 48 | base | – | – | 30 | – | Pearl@20 | – | – | – |
| E-03 | Gust and Glow | Score 820 | 56 | lively | – | 1 / 20 | – | – | – | 18 / 34 | – | T |
| E-04 | Quiet Lagoon | Make 8 (Dolphin) | 80 | lively | G | – | 30 | – | – | – | 22 / 45 | – |
| E-05 | Gift Parade | Survive 70 | 70 | heavy | – | 2 / 18 | 25 | – | Buoy@25, Pearl@50 | – | – | T |
| E-06 | Glow Current | Score 1430 | 80 | heavy | – | 2 / 16 | 30 | – | – | 20 / 30 | – | T |
| E-07 | Slack Tide | Make 9 (Shark) | 108 | heavy | F | 2 / 18 | – | – | – | – | 26 / 45 | T |
| E-08 | Timed Bloom | Score 1585 | 80 | crowded | – | – | 28 | 6.5 | – | 18 / 32 | – | – |
| E-09 | Double Boon | Score 2085 | 100 | crowded | S | 2 / 14 | – | – | – | 20 / 30 | 30 / 45 | T |
| E-10 | Shark Slack | Make 9 (Shark) | 100 | crowded | – | 3 / 16 | 25 | 6.0 | – | – | 24 / 42 | T |
| E-11 | Everything Glows | Score 1950 | 96 | crowded | F | – | 25 | 6.0 | Pearl@40 | 22 / 36 | – | – |
| E-12 | Event Horizon | Score 2250 | 110 | crowded | S | 3 / 14 | 28 | 5.5 | Pearl@40, Buoy@75 | 22 / 38 | 36 / 50 | T |

**Read it as.**
- **Hazards per map** (tide, current, shark, timer): E-01 0, E-02 1, E-03 1, E-04 2; E-05 2, E-06 2, E-07 2, E-08 2; E-09 2, E-10 3, E-11 3, E-12 4. The cap per band, `event_hazard_cap` = [2, 3, 4], is **2 in band 1, 3 in band 2, 4 in band 3** (data check 15). Bloom and slack are not hazards.
- **Which events each map is about:** E-01 bloom; E-02 shark and gift; E-03 gust and bloom; E-04 shark, tide and slack; E-05 gust, shark, gifts; E-06 gust, shark, bloom; E-07 gust, tide, slack; E-08 shark, timer, bloom; E-09 gust, tide, bloom and slack; E-10 gust, shark, timer, slack; E-11 shark, tide, timer, bloom, gift; E-12 everything.
- **Time per map** (estimate): E-01 1.8 min, E-02 1.7, E-03 2.0, E-04 2.8, E-05 2.5, E-06 2.8, E-07 3.8, E-08 2.8, E-09 3.5, E-10 3.5, E-11 3.4, E-12 3.9.
- **Make slack:** E-02 48 / 16 = 3.00, E-04 80 / 29 = 2.76, E-07 108 / 52 = 2.08, E-10 100 / 48 = 2.08 (floors: 29, 53, 94, 87 drops).
- **Score goals with the credit of 2.5**, ratio and multiplier m: E-01 0.90 (1.229), E-03 0.92 (1.204), E-06 0.98 (1.238), E-08 1.00 (1.238), E-09 1.03 (1.267), E-11 1.06 (1.198), E-12 1.06 (1.208). Bands 1 to 3 are meant to be about the difficulty of tiers 3 to 4, 6 to 7 and 7 to 8 (11.2 sets the targets).
- **Why no player is ambushed.** A map's start card lists every rule and carries the one-line explainer the first time a rule appears (`rules_seen`, 7.2), including for a player who has not reached that tier of the climb. The difficulty dots and the order tell the band; the first uncleared map is where the list opens.

### 6.5 Rewards

| Event | Coins | Starting values |
| --- | --- | --- |
| First clear of a map | `event_clear_coins[number − 1]` | **40** for `E-01` to `E-04`, **60** for `E-05` to `E-08`, **80** for `E-09` to `E-12` |

- **Total 720 coins**, once. Replays pay nothing, a failed attempt pays nothing, the M2 coin formula is not used (as `m3-design.md` 2.6). **No bonus for clearing all 12**, no star coins, no trophy: this is the whole reward.
- **No farm.** Coins are paid in the same write that sets the cleared flag (7.2); a flag that is already set pays 0.
- **Sizing.** A map takes 1.7 to 3.9 minutes and pays 40 to 80 coins once, about 20 coins a minute at first clear, in line with the climb clears (2.6). The player who clears every map and the whole climb has earned 2,800 + 720 = 3,520 coins from levels, plus the Ocean Book (328) and the daily challenge (40 a day).
- The leaderboard is **never** fed by a map: no coins, clear or score from `E-nn` is submitted (7.4).

### 6.6 What Event Maps share with the rest of the game

| With | What happens |
| --- | --- |
| **Climb stars, trophies, tiers** | Nothing. No star, no trophy, no `tiers_paid` bit, no change to `unlocked`. |
| **Daily challenge** | The daily list is unchanged (decision 12); a map is never today's challenge. |
| **Rewarded ads (M4)** | The level fail rows apply to maps with the same rules and caps (**Revive** on "Pile too high", **+5 drops** on "Out of drops", `m4-design.md` 6.5 and 6.6). The first clear after an ad help pays the first-time coins and nothing more. |
| **Endless game, best score** | Untouched. A map attempt never changes the endless best (`m3-design.md` 2.6). |
| **Power-ups, shop, Ocean Book** | As in levels: every power-up works; a creature that enters the pool for the first time unlocks its entry (and pays its coins). |
| **Seeds** | One seed per map, the same pieces every attempt (`m3-design.md` 2.7). |
| **Playtest log** | One line per attempt with `mode` = `event` (10.1). |

---

## 7. Save data, trophies and stars

### 7.1 `progress.cfg`, version 4

`user://progress.cfg` (M2 10.1, M3 9.1, M4 8.1) gets `version=4`. A version 1, 2 or 3 file loads as it is: everything kept, the new sections and keys default, the next write saves version 4. Unknown keys are kept. The write, the `.bak`, the clamping and the "bad file" rules are unchanged.

```ini
[meta]
version=4

[levels]
c_7_1=0            ; stars mask 0 to 7, as every other level
t_7_1=0
f_7_1=0
; ... the same three keys for every level id 7_1 to 8_5 (40 levels in all)

[climb]
unlocked=1         ; 1 to 40 (level_count), the index of the highest open level
tiers_paid=0       ; bit mask 0 to 255: bit n-1 is tier n, so 7 is bit 6 and 8 is bit 7

[rules_seen]
bloom=false        ; new
slack=false        ; new

[events]
seen=false         ; the Events tab has been opened since it unlocked (the "new" dot)
c_E_01=false       ; cleared; one key per map E_01 to E_12
t_E_01=0           ; attempts started (0 to 9999)
f_E_01=0           ; failed attempts in a row, for the assist (0 to 9999)
```

### 7.2 Rules and writes

- **`level_count()` = 40 drives every number.** `unlocked` is clamped to 1 to `level_count()`; the star total is `3 × level_count()` = **120** and the stars shown on the menu and the map are "n / 120"; `tiers_paid` and `trophy_seen` are clamped to 0 to 255 (`(1 << level_tiers) − 1`).
- **Migration of an existing save.** A player who finished the M3 climb has `c_6_5` set and `unlocked` = 30 (the old cap). On load, `unlocked` becomes **max(`unlocked`, index of the highest level with a Clear bit + 1)**, limited to `level_count()`. So `7-1` is open for every player who cleared `6-5` and nothing else changes: stars, coins and trophies are kept. The same rule keeps any future extension safe.
- **Events cleared and attempts** live only in `[events]`; a bad id key is dropped silently. The Events tab needs **no saved unlock flag**: it is derived from `unlocked` (6.2). `seen` clears the "new" dot.
- **Writes:**
  - **Map start:** `t_E_nn` + 1 and the `rules_seen` flags of the rules on the start card (one write).
  - **Map clear:** `c_E_nn` = true, `f_E_nn` = 0 and the first-clear coins in **one write**, at the start of the win celebration. The coins are paid only if the flag was false before.
  - **Map fail:** `f_E_nn` + 1 at the start of the sink. **Quit** changes nothing (as levels).
  - **Opening the Events tab** the first time: `seen` = true.
  - The climb writes are unchanged (`m3-design.md` 9.2), now with 8 tiers and 40 levels.
- **Reset.** "Reset best score" touches none of it. The developer "Reset progress" deletes the file and its `.bak`. "**Clear level progress**" resets `[levels]`, `[climb]`, `[daily]`, `[rules_seen]` and **`[events]`** (the Events tab is locked again, since `unlocked` is 1). "**Unlock all levels**" sets `unlocked` = 40 and nothing else (it also opens the Events tab; it clears no map). "**Grant all trophies**" sets `tiers_paid` to 255.
- *Note (SOU-272, Board 2026-12-25): "Reset best score" is removed from Settings in every build: no row, no confirm, no "Best score reset." line, no request. The best score is still saved and shown and only a game raises it. Text in this document that still names the button is superseded.*

### 7.3 Trophies 7 and 8

The M4 rule is unchanged: a tier's trophy is **owned if and only if its `tiers_paid` bit is set**; clearing all five levels of a tier for the first time sets the bit, and so grants the trophy, in the same write as the tier coins (`m4-design.md` 2.5).

| id | Earned by clearing | Trophy |
| --- | --- | --- |
| `trophy_7` | Tier 7, Storm Shelf (bit 6) | **Storm bell** (a ship's bell on a small gold plinth) |
| `trophy_8` | Tier 8, Abyss Gate (bit 7) | **Abyss pearl gate** (a pair of pillars with a glowing pearl; the largest trophy) |

- The names are the designer's proposals; `game-artist` may refine the look (12.1).
- `data/aquarium.json` gets the two entries (kind floor, like `trophy_1` to `trophy_6`; a trophy never counts toward the 16 placed items). `[aquarium] trophy_seen` is a mask 0 to **255**, `placed_count` is clamped to 0 to `aquarium_max_placed` + **8**.
- Players who cleared tier 7 or 8 get the trophy the first time the aquarium opens (auto-placed, `m4-design.md` 2.5). The Trophy row on the win overlay (`m3-design.md` 7.5, M4) shows the new trophies' pictures.
- **Event Maps give no trophy.** Decision 7.

### 7.4 Stars and the leaderboard

- **Climb stars max 120.** Event Maps add none. The **Total stars** board of M4 (`m4-design.md` 5.1) ranks the climb star total, now 0 to 120; nothing else is submitted. A player who had 90 of 90 stars shows 90 of 120 after the update and gains stars by playing tiers 7 and 8.
- **No numeric bound is assumed in the code.** `submitted_stars` is clamped to 0 to 2,147,483,647 (`m4-design.md` 8.1). If the Board created the Play Console board with a maximum of 90, it must be raised to at least 120 (outside step O1, 14).
- **Hard-coded `/ 90` and `30` go.** The later Tasks must remove every literal that assumes 30 levels, 90 stars or 6 tiers and derive them from `level_count()`, `level_tiers` and the balance keys. The current places (from the repository at the time of writing; the Tasks re-grep):
  - Code and scenes: `scenes/ui/main_menu/main_menu.tscn` (the placeholder text "0 / 90"), `scripts/ui/levels/level_map.gd` (the placeholder `"0 / 90"`), the comments in `scripts/ui/main_menu/main_menu.gd` and `scripts/ui/ui/ui.gd`. `scripts/main/main.gd`, `scripts/ui/ui/ui.gd`, `scripts/ui/levels/level_map.gd` (the `3 * level_count()` total), `scripts/common/progress_store.gd` and `scripts/game/level_runner.gd` already use `level_count()`; check that the `tiers_paid` and `trophy_seen` clamps use `level_tiers` and not 63.
  - Tests that assert the old values and must change: `tests/test_levels.gd` (30 levels), `tests/test_progress_store.gd` (30 levels, `tiers_paid` 63 "clamped to six tiers", `trophy_seen` 63 "six bits"), `tests/test_level_map_ui.gd` ("5 / 90", "3 / 90", "6 / 90" and the `%d / 90` format), `tests/test_acceptance_m3.gd` (`mini(index + 1, 30)`), `tests/test_aquarium.gd` and `tests/test_aquarium_ui.gd` (`tiers_paid = 63` as "every trophy": it must be 255). Tests that only use 90 or 30 as a plain number (a timer, a frame count, a score) are not affected.
- **The "Climb complete" ribbon** (`m3-design.md` 7.5) now shows on `8-5`, the last level, because the code asks `level_index >= level_count()`. `6-5` shows the ordinary "Level clear" ribbon and a **Next level** button. A player who saw "Climb complete" at `6-5` before M5 sees `7-1` open on the map (migration above); the map opens scrolled to it.

---

## 8. Screens, feel and sound

### 8.1 Visual additions

*(Phase 4 Track B, Board 2026-12-19: the look of the bloom glow, the motes, the golden pop and the slack surface is respecified in `phase4-revamp/phase4-effects.md` part 8; the limits, colours, cues and timings here stay.)*

All limits are for `ui-designer` and `game-artist`, who fix exact sizes within them; every screen is checked at 1080 × 1920, 1080 × 2400 and 1080 × 2640 with the safe-area insets (`m3-design.md` 7).

| Element | Place and limits |
| --- | --- |
| **Bloom glow** | A gold-green wash rising from the floor over the whole water, at most **25% opacity** (it never hides an arrow, a shark marker, the timer ring, the goal pill or Next), with at most `bloom_mote_max` = 24 glowing motes drifting up. Fades in over the 2.0 s telegraph, holds for the 10.0 s, fades over the last 1.0 s. It catches no touch. |
| **Slack surface** | During the telegraph the water's surface line calms to a straight line over 2.0 s and stays flat for the 10.0 s; the surface ripple returns over the last 1.0 s. Not a limit line: the limit line is separate and holds its height. |
| **Bloom chip and Slack chip** *(place and plate fixed: `phase4-revamp/phase4-screens.md` 4.2 item 11, Board 2026-12-19)* | One chip each, at most **96 px tall**, a fixed width, an icon (sparkle with "×2"; flat wave) and a 2.0 s ring that fills in the telegraph and drains in the effect; both blink at 2 Hz in the last 1.0 s. They sit **outside the telegraph band** (y 380 to 550 at 1920, the arrow band of `m3-design.md` 7.4) and clear of the goal pill, the timer ring, the power-up button and fan, the hint pill, the score and Pause. `ui-designer` fixes the place (it must hold with both chips and a timer ring on screen). They catch no touch. |
| **Doubled score pop** | The merge's score number shows doubled with a small gold "×2" mark and a golden pop; at most one extra particle burst per merge. |
| **Tide indicator in slack** | In a Tide level the indicator shows a pause mark for the 10.0 s. |
| **Events tab and map nodes** | 6.3. |
| **Rule chips on the start card** | The two new chips, **Bloom** (sparkle) and **Slack** (flat wave), in the rules row. They are calm chips, not hazard chips. A level with no rule still shows "No rules". |
| **First-time lines** | At most one line, the newest rule (`m3-design.md` 7.3): "Bloom! Merges score double while it glows." and "Slack water: the tide holds, nothing new starts." Once per rule (`rules_seen`). |

### 8.2 Feedback table

| Event | Feedback | Tunables |
| --- | --- | --- |
| **Bloom glow (telegraph)** | The glow fades in, the chip appears with its ring, cue `bloom_warn`; no haptic. | `bloom_warn_s` |
| **Bloom merge** | The merge's normal splash and sound plus a golden pop, the doubled number with "×2", cue `bloom_merge` (at most one per 0.1 s). | `bloom_score_mult` |
| **Bloom end** | The chip blinks for the last 1.0 s and the glow fades; no sound, no haptic. | `bloom_end_warn_s` |
| **Slack (telegraph)** | The surface calms, the chip appears, cue `slack_warn`; no haptic. | `slack_warn_s` |
| **Slack end** | The chip blinks for the last 1.0 s, the ripple returns; no sound. | `slack_end_warn_s` |
| **Reduce Motion** | Chips and the "×2" mark stay; glow, motes, golden pop, calm and ripple become plain fades or stills (3.4, 4.4). | |
| **Everything else** | Unchanged (`m3-design.md` 8.1). | |

### 8.3 Audio cues

**Reused, no new file:** every cue of `m3-design.md` 8.2 and `m4-design.md` 11.2.

**New, three cues** in an M5 audio spec (task M5-04), each on `SFX`, following `docs/audio/m1-audio-spec.md`, `m2-audio-spec.md` and `m3-audio-spec.md` (format, buses, loudness, voice rules). Prompts are given so the Board can generate them in one session. **The ElevenLabs plan named in M2 to M4 ends 2026-12-09; this design is dated 2026-12-08.** If the Board cannot pass the prompts in time the **reuse fallback** ships and the files come later (decision 13).

| Cue | When | Length | Peak | Voices | ElevenLabs prompt | Fallback (reuse) |
| --- | --- | --- | --- | --- | --- | --- |
| `bloom_warn` | The bloom glow appears | 0.9 s max | −10 dBFS | 1 | `A soft glittering rising shimmer, tiny glassy sparkles swelling gently like glowing plankton waking up. Cute and calm, no music, no splash.` | `book_unlock` at pitch 1.2, volume −4 dB |
| `bloom_merge` | A merge during the bloom, layered on the merge cue | 0.35 s max | −12 dBFS | 1 | `One tiny bright glassy sparkle ping, a single twinkle with a very short tail. Cute, no echo, no music.` | `coin` at pitch 1.5, volume −6 dB |
| `slack_warn` | The slack cue appears | 1.2 s max | −12 dBFS | 1 | `A slow soft downward whoosh settling into stillness, the sea going calm and quiet. Gentle, airy, no splash, no music.` | `tide_turn` at pitch 0.9, volume −3 dB |

Must clearly differ from: `bloom_warn` from `book_unlock` and `level_clear` (a shimmer, not a chime or a fanfare); `bloom_merge` from `coin` and `merge` (a twinkle that rides above the merge, not a coin or a pop); `slack_warn` from `current_warn`, `current_gust` and `tide_turn` (settling and still, not a push and not a slow rise). `bloom_merge` plays only while a bloom runs and never more than once per 0.1 s. None plays on the menu or the map. Sound off mutes all three; the chips and the surface still show.

### 8.4 Haptics

None new. Nothing for a boon's warning or effect; the existing merge haptics are unchanged (`m3-design.md` 8.3).

---

## 9. Tunables, data layout and data checks

### 9.1 `data/balance.json` (added or changed by task M5-02; this Task does not touch the data)

| Group | Key | Start | Reason |
| --- | --- | --- | --- |
| `levels` | `level_tiers` / `levels_per_tier` | **8** / 5 | 2.1. |
| `levels` | `level_clear_coins` | [15, 20, 25, 30, 40, 50, **55, 60**] | 2.6. |
| `levels` | `level_star_coins` | [5, 5, 8, 8, 10, 12, **13, 14**] | 2.6. |
| `levels` | `tier_clear_coins` | [25, 30, 40, 50, 60, 100, **120, 150**] | 2.6. |
| `levels` | `tier_hazard_cap` | [0, 1, 1, 2, 3, 4, **3, 4**] | 2.2, check 4. |
| `levels` | `level_est_s_per_drop` | 2.1 | 2.5: the M2 typical game. |
| `levels` | `level_bloom_credit` | 0.8 | 2.5. |
| `levels` | `event_duty_max` | 0.55 | 5.4, check 14. |
| `bloom` | `bloom_warn_s` / `bloom_duration_s` | 2.0 / 10.0 | 3.2. |
| `bloom` | `bloom_score_mult` | 2 | 3.2. |
| `bloom` | `bloom_end_warn_s` | 1.0 | 3.2. |
| `bloom` | `bloom_first_delay_s` / `bloom_interval_min_s` | 15 / 25 | 3.3, check 12 (the effect is on at most 40% of the time). |
| `slack` | `slack_warn_s` / `slack_duration_s` | 2.0 / 10.0 | 4.2. |
| `slack` | `slack_end_warn_s` | 1.0 | 4.2. |
| `slack` | `slack_first_delay_s` / `slack_interval_min_s` | 20 / 40 | 4.3, check 13 (the slack is on at most 30% of the time). |
| `events` | `event_unlock_level` | "3-5" | 6.2. |
| `events` | `event_clear_coins` | [40, 40, 40, 40, 60, 60, 60, 60, 80, 80, 80, 80] | 6.5. |
| `events` | `event_hazard_cap` | [2, 3, 4] | 6.4, check 15 (per band). |
| `events` | `event_per_band` | 4 | 6.4: band = ceil(number / 4). |
| `events` | `event_seed_base` | 9000 | 6.4: seed = base + 10 × number. |
| `feel` | `bloom_mote_max` | 24 | 8.1: a particle cap for 60 fps. |

The scheduler's `event_gap_s` (1.0) and `event_defer_max_s` (6.0) are unchanged.

### 9.2 `data/levels.json` layout (version 2, written by task M5-02)

The file keeps its layout; `version` goes to 2. **The rows `1-1` to `6-5` are not edited**: the loader treats a missing `bloom` or `slack` as null.

```json
{
  "version": 2,
  "tiers": [ ... , { "tier": 7, "name": "Storm Shelf" }, { "tier": 8, "name": "Abyss Gate" } ],
  "levels": [ ... , 
    { "id": "7-1", "tier": 7, "number": 1, "seed": 7010,
      "goal": { "type": "score", "score": 1245 },
      "drops_max": 70, "mix": "heavy",
      "tide": null, "tilt": true,
      "current": { "strength": 1, "interval_s": 20, "first_s": 12, "pattern": [1, -1] },
      "shark": null, "drop_timer_s": 0, "gifts": [],
      "bloom": { "first_s": 15, "interval_s": 30 }, "slack": null, "specials": true }
  ],
  "event_bands": [ { "band": 1, "name": "Lagoon" }, { "band": 2, "name": "Swell" }, { "band": 3, "name": "Riptide" } ],
  "events": [
    { "id": "E-01", "number": 1, "band": 1, "name": "Bloom Party", "seed": 9010,
      "goal": { "type": "score", "score": 665 },
      "drops_max": 50, "mix": "base",
      "tide": null, "tilt": false, "current": null, "shark": null, "drop_timer_s": 0, "gifts": [],
      "bloom": { "first_s": 15, "interval_s": 30 }, "slack": null, "specials": true }
  ],
  "daily": [ "unchanged: the 12 ids of M3" ]
}
```

- A map row has the fields of a level row plus `band` and `name`; it has no `tier`. The loader keeps the `levels` list (40) and the `events` list (12) apart, so `level_count()` stays 40.
- The 10 climb rows are transcribed from 2.4, the 12 maps from 6.4.

### 9.3 The daily list

**Unchanged** (decision 12). The `daily` list keeps its 12 ids from `3-2` to `6-5`; the eligibility rule uses `level_count()` = 40 and the stored `unlocked`, so a daily never names a level the player has not reached. Adding ids from tiers 7 and 8 is a data change and a Board decision (14).

### 9.4 Data checks (a test, run on `data/levels.json`; adds to `m3-design.md` 3.5)

A row that breaks one is rejected; the test names the id. Checks 1 to 11 of M3 keep their meaning with these changes: check 1 is ids `1-1` to `8-5` (five per tier, `seed` unique across levels **and** maps); check 2 has the bloom multiplier (2.5); check 4 uses the 8-entry `tier_hazard_cap`; the other checks apply to map rows as to level rows (a map is checked as a level of its band's cap, check 15).

| # | Check |
| --- | --- |
| 12 | **Bloom.** `bloom` is allowed only on a level or map whose goal is `score`. `first_s` ≥ `bloom_first_delay_s` (15), `interval_s` ≥ `bloom_interval_min_s` (25). |
| 13 | **Slack.** `slack` is allowed only on a row with at least one of tide, current, shark. `first_s` ≥ `slack_first_delay_s` (20), `interval_s` ≥ `slack_interval_min_s` (40). |
| 14 | **Duty.** Over gust (4.0 s), visit (3.95 s) and bloom glow (2.0 s): sum of held seconds / `interval_s` ≤ `event_duty_max` (0.55). Slack is not counted. |
| 15 | **Maps.** Ids `E-01` to `E-12` in order, 12 maps, 4 per band; `band` = ceil(`number` / 4); `seed` = `event_seed_base` + 10 × `number`; hazards per map ≤ `event_hazard_cap[band − 1]`; `tilt` true if and only if the map has a current; every map has a `name`. |
| 16 | **Coins.** `event_clear_coins` has 12 entries; `level_clear_coins`, `level_star_coins`, `tier_clear_coins` and `tier_hazard_cap` have `level_tiers` (8) entries. |
| 17 | **Count.** `level_count()` = `level_tiers` × `levels_per_tier` = 40; the `events` list is not counted in it. |

---

## 10. Log and playtest

### 10.1 Log

Append these columns **after the existing ones** (those of M1 to M4; older files simply have fewer; a file is never rewritten): `blooms` (bloom effects that started in the run), `bloom_merges` (merges that scored double), `bloom_bonus` (the extra points the doubling added), `slacks` (slack effects that started), `events_skipped` (grid slots skipped, all kinds). The `mode` column gets a new value **`event`**, with `level_id` = `E-01` to `E-12` and `stars` = 0. The `rules` column gets the words `bloom` and `slack`. `ended` keeps its values (`clear`, `loss`, `out_of_drops`, `quit`). One line per attempt, written when the attempt ends, as `m4-design.md` 10.

### 10.2 The playtest

6 to 10 testers who play casual mobile games and have cleared tier 6 (or the Board's phone with **Unlock all levels**), 30 minutes on the climb from `7-1` and 20 minutes on the Events tab from `E-01`.

| Measure | Target | If it misses |
| --- | --- | --- |
| First-try clear rate, tier 7 and tier 8 | T7 35% · T8 30% (tier 6 was 35%, `m3-design.md` 11.2) | Under by more than 10 points: raise `drops_max` by 10% (Make) or lower `score` by 10% (Score). Over by 20: tighten the same way. |
| First-try clear rate, Event Map bands | Band 1 70% · band 2 45% · band 3 30% | As above, per map. |
| Bloom merge share against coverage | Share of merges that happen in a bloom divided by the coverage of 2.5 between **1.0 and 1.6** | Below 1.0: players do not use the bloom (the glow is not read, or hazards take all attention): lengthen `bloom_duration_s` to 12 or shorten `interval_s`. Above 1.6: players hold merges for the bloom; lower the Score goals by 5%. |
| Slack followed by a loss within 8 s | At most 10% | Above: the breather ends into a bad pool; check the tide phase at the slack end, then lengthen the interval by 6 s. |
| Slack understood | The facilitator notes whether testers see the flat surface as "the sea is calm" and use the pause to place pieces | If not, add a one-line hint to `8-1` only. |
| Attempts to clear (median) | 1 to 4 on every level and map | Above 4: a wall; ease it first, then the tier. |
| Level or map duration (median) | 1.7 to 3.9 minutes | Outside: change `drops_max`. |
| Share of players who open the Events tab within one session of unlocking it | 60% or more | Below: the dot is not seen; move the dot to the menu button only or add the "Events open" row to the 4-1 start card. |
| Event Map first clears per tester | 3 or more of the 12 in 20 minutes | Fewer: band 1 is too hard; lower its goals. |

---

## 11. Acceptance criteria (QA)

Numbered M5-AC-n. Values are read from the data files (a change in the file changes the behaviour with no code change). "Dev" means the developer section.

**Climb, tiers 7 and 8**
- M5-AC-1. The climb has **40 levels in 8 tiers of 5** (`1-1` to `8-5`); `level_tiers` is 8; `7-1` opens when `6-5` is cleared and `8-1` when `7-5` is cleared; the tier names are "Storm Shelf" and "Abyss Gate"; the rows `1-1` to `6-5` are byte-for-byte unchanged in `data/levels.json`.
- M5-AC-2. Each of the 10 new levels has exactly the goal, drops, mix, tide, current, shark, timer, gifts, bloom and slack of its row in 2.4, and the seed 1000 × tier + 10 × number; tilt is on in every level of tiers 5 to 8.
- M5-AC-3. The data checks (1 to 17) pass on the shipped file; a test row that breaks each of checks 2 (Score over the bloom-credited cap), 4 (hazards over the tier cap), 12 to 17 fails with its id named.
- M5-AC-4. The hazard counts of 2.4 hold: `7-5` has 3, `8-5` has 4, no other level of tiers 7 and 8 reaches its cap; bloom and slack are not counted as hazards.
- M5-AC-5. The climb star total is **120** (`3 × level_count()`); the menu Levels button and the map header read "★ n / 120"; no screen shows "90".
- M5-AC-6. The first clear of `7-1` pays 55 coins; a first ★ No power-ups adds 13 and a first ★ Calm water adds 13; the 5th clear of tier 7 adds 120 once; the same values for tier 8 are 60, 14, 14 and 150; replays and fails pay 0; the whole climb pays 2,800 coins in all.
- M5-AC-7. Clearing the 5th level of tier 7 grants `trophy_7` and of tier 8 grants `trophy_8`, in the same write that sets bit 6 or bit 7 of `tiers_paid`; the Trophy row of the win overlay shows them; the aquarium shows them auto-placed the first time it opens; "Grant all trophies" sets `tiers_paid` to 255 and shows eight trophies.
- M5-AC-8. **Win overlay of `6-5`** shows the ribbon "Level clear" and a **Next level** button (no "Climb complete"); the overlay of `8-5` shows "Climb complete" and no Next level; the other three buttons stay on both.
- M5-AC-9. Each level of tiers 7 and 8 can be completed once by tilting the phone (motion only; a manual QA run on a phone, noted in the report).

**Save and migration**
- M5-AC-10. A version 3 `progress.cfg` with `c_6_5` set and `unlocked` = 30 loads with `unlocked` = 31, all stars, coins, trophies and `tiers_paid` kept; a version 1 or 2 file loads as before; the next write is version 4; a corrupt or empty file loads the `.bak` or the first-launch state without a crash; out-of-range values are clamped (`unlocked` to 1 to 40, `tiers_paid` and `trophy_seen` to 0 to 255, counts to 0 to 9999).
- M5-AC-11. `unlocked` is never above 40; a debug "Unlock all levels" sets it to 40 and no stars and no coins.
- M5-AC-12. "Clear level progress" resets `[levels]`, `[climb]`, `[daily]`, `[rules_seen]` and `[events]`; "Reset best score" touches none of them; "Reset progress" deletes the file and its `.bak`.
- M5-AC-13. The Play Games **Total stars** submission is the climb star total (0 to 120); it never includes a map clear; a clear of a map submits nothing.

**E4 Plankton bloom**
- M5-AC-14. In `7-1` the first bloom glow starts at 13 s of level time (effect at 15 s) and not before the 3 opening pieces have been dropped; the glow shows the chip and the 2.0 s ring and plays `bloom_warn`; the effect lasts 10.0 s of level time; effects start every 30 s.
- M5-AC-15. A merge that resolves while the effect runs scores **double** its normal merge points: a merge of two shrimp creates a crab (normal 3 points) and scores 6 with the "×2" mark shown; the HUD score and the goal pill count the doubled points; a merge in the frame the effect starts is not doubled and one in the frame it ends is.
- M5-AC-16. **Not doubled:** the wave sweep points, the whale clear bonus and per-piece points, coins, the wave meter amount, the Ocean Book count; a Pop gives no points.
- M5-AC-17. A merge made by a Pearl is doubled; a Buoy's lift scores nothing and nothing doubles.
- M5-AC-18. Pause freezes the glow's remaining time and the effect's; Resume continues; the effect never runs longer or shorter than 10.0 s of level time; the blue whale celebration, a Revive and the win celebration do not cancel a glow or an effect.
- M5-AC-19. After the last drop a bloom already running goes on through the 3.0 s end window and a new glow does not start; a Score goal met by doubled points in the window wins.
- M5-AC-20. A bloom glow and a shark marker (or a gust arrow) are never confused: the glow is at most 25% opacity, the chip is outside y 380 to 550 at 1920, and no hazard telegraph is hidden by it (visual check at the three sizes).
- M5-AC-21. In a Make or Survive level a `bloom` entry fails the data check 12.
- M5-AC-22. With **Reduce Motion** on the chip and the "×2" mark show; the pulse, the motes and the golden pop are off; with **Sound** off the chip and the glow still show; at most 24 motes live and the game holds 60 fps with 80 pieces during a bloom.

**E5 Slack water**
- M5-AC-23. In `8-1` the first slack telegraph starts at 22 s of level time (effect at 24 s); the surface calms over 2.0 s, the Slack chip shows, `slack_warn` plays; the effect lasts 10.0 s; effects start every 45 s.
- M5-AC-24. During the 10.0 s the tide line holds the height it had at the effect start (no change in the limit line height over the whole window, tolerance 0.01 unit); after it the tide resumes from the same phase with no jump; in a level with no tide the slack changes nothing but the quiet.
- M5-AC-25. During the 12.0 s (glow plus effect) **no gust arrow and no shark marker starts**; a gust or visit **in progress** when the slack is due finishes first and the slack starts after the scheduler is free plus 1.0 s; a gust or visit slot inside the slack is **skipped** (counted in `events_skipped`) and not shown after it. A **bloom glow due inside the slack does start** on time (it is not skipped or deferred).
- M5-AC-26. During a slack the drop timer, the loss timer and rule, power-ups, merges, the wave meter and the drop budget run as usual; a Timer level shows its ring and auto-drops during the slack.
- M5-AC-27. Pause freezes the slack's glow and effect; the blue whale celebration and a Revive do not cancel it.
- M5-AC-28. A bloom and a slack may overlap, glow or effect: in `8-5` the bloom glow due at 182 s (inside the slack hold 180 to 192 s) and the one due at 142 s (inside 132 to 144 s) both start on time; both chips show, both rules apply, nothing breaks, and `events_skipped` does not count a bloom slot.
- M5-AC-29. A `slack` entry on a row with no tide, no current and no shark fails check 13; an interval under 40 s fails check 13.
- M5-AC-30. With Reduce Motion on the surface fades to flat and back with no ripple and the chip shows; with Sound off the surface and chip still show.

**Scheduler**
- M5-AC-31. The scheduler holds 2.0 s for a bloom, 12.0 s for a slack, 4.0 s for a gust and 3.95 s for a visit; a hazard due while a bloom glow shows is delayed until the glow ends plus 1.0 s (at most 6.0 s, otherwise skipped); no frame shows an arrow, a marker and a glow chip together as the same telegraph.
- M5-AC-32. Replays of one level with one seed show the same event schedule (the same slots, the same skips) on every run with the same pauses.
- M5-AC-33. The existing gust and shark behaviour of `m3-design.md` (AC-25 to AC-44) is unchanged in the 30 old levels; no old level changes in any recorded value.

**Event Maps and the Events tab**
- M5-AC-34. The Events tab is visible and **locked** before `3-5` is cleared (a lock; a tap shakes it for 0.15 s and shows "Clear 3-5 to open"); after `3-5` is cleared, or after the debug "Unlock all levels", it opens; no flag is saved for the unlock.
- M5-AC-35. The Levels screen shows a tab strip **Climb | Events** of two buttons each 468 px wide and at least 136 px tall, at the bottom above Back; Back stays below and visible; the tab strip and Back never scroll; the screen opens on Climb; Levels from a map returns to the Events tab and from a climb level to Climb.
- M5-AC-36. The Events tab shows three band panels (band 1 at the bottom) with the band name, one to three dots and four 136 px nodes each, in the order `E-01` to `E-12`; a node is open or cleared (a check), with **no star slots**; the header shows "n / 12" with maps cleared; the list opens scrolled to the first uncleared map; all 12 maps are open at once.
- M5-AC-37. A **"new" dot** shows on the Events tab and the menu Levels button from the moment the tab unlocks until the tab is opened once (`seen`); it does not show again; the daily dot behaves as before.
- M5-AC-38. The win overlay of `3-5` shows an "Events open" row when that clear unlocks the tab, and not on a replay.
- M5-AC-39. Each of the 12 maps has exactly the goal, drops, mix, tide, current, shark, timer, gifts, bloom, slack and name of its row in 6.4 and the seed 9000 + 10 × number; tilt is on in exactly the maps with a current.
- M5-AC-40. The map start card shows "Event · name" and "Map n", the goal, the drops, one chip per rule (including Bloom and Slack), the one-line first-time explainer, **no stars row**, the line "First clear +N" (or "Cleared"), Start and Back.
- M5-AC-41. The **first clear** of `E-01` pays 40 coins and sets `c_E_01`; `E-05` pays 60; `E-12` pays 80; a replay pays 0; a failed attempt pays 0; there is no bonus for clearing all 12; the coins and the flag are in the saved file at the start of the win celebration (a kill during the overlay changes nothing).
- M5-AC-42. A map clear adds **no climb star**, no trophy, no `tiers_paid` bit, no change to `unlocked`, no leaderboard submission and no change to the endless best score.
- M5-AC-43. The win overlay of a map shows the ribbon "Event clear", no star slots, the coin row, an Ocean Book row when entries unlocked, and the buttons **Next map** (absent on `E-12`), **Try again**, **Levels**, **Home**; Home goes to the menu with nothing else paid or logged; the fail overlay is the level's (Try again, Levels, Home, Shop) with the M4 ad rows when allowed.
- M5-AC-44. **Try again** restarts a map at once with the same seed; the attempt counter rises; after 3 failed attempts in a row the next attempt starts with one free Pop; the counter clears on a clear and is not raised by a quit.
- M5-AC-45. Android Back: the Events tab returns to the menu; a map's win or fail overlay goes to the Levels screen on the Events tab; Pause resumes; as `m3-design.md` 7.7.
- M5-AC-46. The Revive and +5 drops rows appear on a map's fail overlay under the M4 caps and rules, and a clear after an ad help pays the first-time coins only.
- M5-AC-47. Every map passes the data checks (including 12 to 15); a Score map's `score` is not above the bloom-credited cap; a map with a bloom has a Score goal.
- M5-AC-48. The daily challenge is unchanged: the Today card shows on the Climb tab only; the daily list has the 12 ids of M3; a map is never chosen as the day's level.

**Screens and layout**
- M5-AC-49. The Climb tab shows 8 tier panels (tier 8 at the top); locked tiers 7 and 8 show their name and a lock until `6-5` or `7-5` is cleared; the map's header, nodes and start card are as `m3-design.md` 7.2 and 7.3; the rule chips of a level show Bloom and Slack where it has them.
- M5-AC-50. The Bloom and Slack chips are at most 96 px tall, fixed width, not white, not the limit line's red, not the timer's warning colour and not the shark marker's colour, never catch a touch, and clear the goal pill, the timer ring, the power-up button and fan, the hint pill, the score and Pause at 1080 × 1920, 2400 and 2640.
- M5-AC-51. The one-line first-time explainers for Bloom and Slack show once per install (cleared by "Reset progress" and "Clear level progress"); at most one line shows on a start card.

**Log and audio**
- M5-AC-52. A map attempt appends one line with `mode` = `event`, `level_id` = `E-nn`, `stars` = 0; every line has the five new columns of 10.1 after the old ones; the `rules` column lists `bloom` and `slack` where present; an old log's lines are not rewritten.
- M5-AC-53. The cues `bloom_warn`, `bloom_merge` and `slack_warn` exist (or their fallbacks of 8.3 are mapped), obey Sound off, and play no game cue on the menu or the map; `bloom_merge` plays at most once per 0.1 s and only while a bloom runs.

**No regression**
- M5-AC-54. The endless game is unchanged: no bloom, no slack, no goal pill, no seed, the M2 coin formula and Game Over; none of the acceptance criteria of M2, M3 and M4 changes except the numbers named in section 7.4 (30 to 40 levels, 90 to 120 stars, 63 to 255 masks, six to eight trophies).
- M5-AC-55. No ad, ad button or ad SDK call exists on the Events tab, the map start card or the Event win overlay; the M4 rows appear only on the fail overlay as in `m4-design.md` 6.

---

## 12. Art list and UI list

### 12.1 For `game-artist`

Style: `docs/art/style-sheet.md` (flat vector, thick navy outline, round, two tones, big eyes).

| # | Asset | Notes |
| --- | --- | --- |
| 1 | **Trophies 7 and 8** | Storm bell and Abyss pearl gate (7.3), each on the small gold plinth of the other trophies; `trophy_8` the largest of the eight. |
| 2 | **Bloom glow and motes** | A soft gold-green wash for the water (at most 25% opacity in use), a glowing mote sprite. |
| 3 | **Bloom chip and Slack chip** | A sparkle with "×2"; a flat wave line. Not white, not the limit line's red, not the timer's colour, not the shark marker's colour. The text is rendered by the UI. |
| 4 | **Bloom and Slack rule icons** | One-colour navy icons for the start-card chips and the map panels (sparkle; flat wave). |
| 5 | **Score "×2" mark and golden pop** | A small gold badge for the score number and a golden pop for the merge. |
| 6 | **Tide pause mark** | A small pause mark for the tide indicator. |
| 7 | **Events tab icon and Events open icon** | One icon (a flag on a wave, or a star burst; distinct from the Levels path icon). |
| 8 | **Band panel headers** (3) | Lagoon, Swell, Riptide; may be one panel with three tints and an icon each. |
| 9 | **Event map node** | Open and cleared (a check); 136 px; no star slots. |
| 10 | **Tier panel headers 7 and 8** | Storm Shelf and Abyss Gate in the existing palette. |

### 12.2 For `ui-designer`

| # | Item | Notes |
| --- | --- | --- |
| 1 | **Levels screen with tabs** | The tab strip above Back, the Climb tab with 8 panels and "★ n / 120", the Events tab with 3 band panels, the header "n / 12", the lock state of the tab, the "new" dot. `scenes/ui/levels/*`, `scripts/ui/levels/*`. |
| 2 | **Event map start card** | The M3 start card with no stars row and the "First clear +N" line. |
| 3 | **Event win overlay** | Ribbon "Event clear", the coin row, the buttons Next map, Try again, Levels, Home. Also the "Events open" row on the `3-5` win overlay and the Trophy row pictures for 7 and 8. |
| 4 | **Bloom chip, Slack chip, glow overlay, flat surface, tide pause mark** | In the game layer; limits of 8.1. |
| 5 | **Start-card chips** | Bloom and Slack. |
| 6 | **Menu dot** | A second reason for the existing Levels dot. |

**Existing components to reuse:** `TierPanel` and `LevelNode` (the band panels and map nodes), `ModalPanel`, `PrimaryButton`, `SecondaryButton`, `CoinPill` and the count-up, `UiMotion`, the tokens in `scripts/ui/ui_tokens.gd`.

---

## 13. Task split proposal

In order. "After" is a dependency (a Paperclip blocker relation). **Parallel** tasks do not share files. **Hotspots:** `scripts/game/game.gd`, `scripts/common/progress_store.gd`, `scripts/common/level_book.gd`, `scripts/game/level_runner.gd`, `scripts/ui/levels/*`, `scenes/ui/ui/ui.tscn`, `scripts/ui/ui_tokens.gd`, `scenes/ui/main_menu/*`, `scripts/common/playtest_log.gd`, `scripts/game/sound_stub.gd`, `data/levels.json`. Tasks that touch the same hotspot go one after the other.

| # | Task | Owner | After | Rough write set |
| --- | --- | --- | --- | --- |
| M5-01 | This design and the vision row | `game-designer` | none | `docs/design/m5-design.md`, `docs/vision.md` |
| M5-02 | **Data:** add tiers 7 and 8 (10 levels) and the `events` list (12 maps) and `event_bands` to `data/levels.json` (version 2, old rows untouched); the M5 keys of 9.1 to `data/balance.json`; `trophy_7` and `trophy_8` to `data/aquarium.json`; the data-check list 12 to 17 as a specification | `game-designer` | M5-01 approved | `data/levels.json`, `data/balance.json`, `data/aquarium.json` |
| M5-03 | Wording-only update: `m3-design.md` (5.3 E4/E5 shipped, the pointer to M5 in 2.1 and 3.4), `m4-design.md` (trophies, 90, 63, `placed_count`) | `game-designer` | M5-01 approved. **Parallel** with M5-02 | `docs/design/m3-design.md`, `docs/design/m4-design.md` |
| M5-04 | M5 audio spec for the three cues and the fallbacks. **Time-critical** (decision 13) | `game-designer` | M5-01 approved. **Parallel** | `docs/audio/m5-audio-spec.md` (new) |
| M5-05 | Art of 12.1 and a style-sheet section | `game-artist` | M5-01 approved. **Parallel** | `art_src/**`, `assets/**`, `docs/art/style-sheet.md` |
| M5-06 | **Loader and checks:** read tiers 7 and 8, the `events` list and `bloom` and `slack`; checks 1, 2, 4 and 12 to 17; the bloom credit; the seed rule; tests | `gameplay-programmer` | M5-02 | `scripts/common/level_book.gd`, `scripts/common/balance.gd` (only if a key type needs it), `tests/test_levels.gd` |
| M5-07 | **E4 and E5 core:** `bloom` and `slack` in `EventScheduler` (the holds of 5.1, the skip rule and the never-cancelled rule of 5.2), the bloom effect (merge points ×2 at the merge-score call, frame-start state), the tide-clock freeze, the level-clock use, the log counters, tests (AC-14 to AC-33) | `gameplay-programmer` | M5-06 | `scripts/game/event_scheduler.gd`, `scripts/game/bloom_event.gd` (new), `scripts/game/slack_event.gd` (new), `scripts/game/tide.gd`, `scripts/game/score_keeper.gd`, `scripts/game/game.gd`, `tests/test_bloom.gd` (new), `tests/test_slack.gd` (new) |
| M5-08 | **Climb to 40 levels:** the `progress_store` save v4 (masks 255, `unlocked` 40 and the migration of 7.2), `level_tiers` everywhere, trophies 7 and 8 in the aquarium rule, the removal of every `90` and `30` literal of 7.4 and the tests that assert them | `gameplay-programmer` | M5-06. Also after any running Task on the same hotspots | `scripts/common/progress_store.gd`, `scripts/game/level_runner.gd`, `scripts/common/aquarium.gd`, `scripts/common/economy.gd`, `scripts/ui/levels/level_map.gd`, `scenes/ui/main_menu/main_menu.tscn`, `tests/test_levels.gd`, `tests/test_progress_store.gd`, `tests/test_level_map_ui.gd`, `tests/test_acceptance_m3.gd`, `tests/test_aquarium.gd`, `tests/test_aquarium_ui.gd` |
| M5-09 | **Events track core:** `[events]` save and API, event mode in the level runner (start, win, fail, quit), the first-clear coin write, the assist, the unlock rule from `unlocked`, `mode` = `event` and the new log columns, tests (AC-34 to AC-48 logic) | `gameplay-programmer` | M5-07, M5-08 (shared `game.gd`, `progress_store.gd`, `level_runner.gd`) | `scripts/common/progress_store.gd`, `scripts/game/level_runner.gd`, `scripts/game/game.gd`, `scripts/common/playtest_log.gd`, `scripts/common/level_book.gd`, `tests/test_events_track.gd` (new) |
| M5-10 | **Events UI:** the Levels screen tab strip, the Events tab with band panels, the map start card, the Event win overlay, the "Events open" row, the menu dot | `ui-designer` | M5-09, M5-05 | `scenes/ui/levels/*`, `scripts/ui/levels/*`, `scenes/ui/level_result/*`, `scripts/ui/level_result/*`, `scenes/ui/main_menu/*`, `scripts/ui/ui_tokens.gd`, `scenes/ui/ui/ui.tscn` |
| M5-11 | **Telegraph UI:** the bloom and slack chips, the glow overlay, the flat surface, the "×2" pop, the tide pause mark, the start-card chips and first-time lines | `ui-designer` | M5-07, M5-05, M5-10 (shared `ui.tscn` and tokens) | `scenes/ui/hud/*`, `scripts/ui/hud/*`, `scripts/game/pool_view.gd`, `scripts/game/effects.gd`, `scenes/ui/levels/*`, `scripts/ui/ui_tokens.gd` |
| M5-12 | Cue wiring and the audio files (or the fallbacks) | `gameplay-programmer` | M5-07, the Board's files or the fallback | `scripts/game/sound_stub.gd`, `scripts/common/audio_director.gd`, `assets/audio/**` |
| M5-13 | **QA pass** on section 11 and the playtest of 10.2, with `docs/qa/m5-acceptance.md` | `qa` | M5-08, M5-09, M5-11, M5-12 | `docs/qa/**` |
| M5-14 | Balance pass on `data/levels.json` and `data/balance.json` from the playtest | `game-designer` | M5-13 | `data/levels.json`, `data/balance.json` |

Why this order: the **data (M5-02)** and the **loader (M5-06)** come first because everything reads them. `game.gd` is touched by M5-07 and M5-09 and `progress_store.gd` by M5-08 and M5-09, so those go in a line; M5-07 and M5-08 share no file and run in parallel. The UI Tasks (M5-10, M5-11) share `ui.tscn` and the tokens and also go in a line. Art and audio run beside everything. Stage C (the climb to 40 levels) ends at M5-08 and is playable without Event Maps; the Events track (M5-09, M5-10) comes after, so it can be cut without losing tiers 7 and 8.

---

## 14. Decisions for the Board, and open questions

### 14.1 Decisions

Each has a proposal written into this file; change it and only the cited place changes. The **Board defaults** of the Task (tiers 7 and 8, 40 levels, 120 stars, trophies 7 and 8, 12 maps `E-01` to `E-12`, Events unlock at `3-5`, coins only, no stars) are followed without exception. The rows below are the designer's choices **inside** those defaults.

| # | Decision | Recommendation | Needed by |
| --- | --- | --- | --- |
| 1 | **Tier names and shape (2.1):** 7 Storm Shelf, 8 Abyss Gate; 5 levels each; hazard caps 3 and 4, only the finale reaching the cap | Approve | M5-02 |
| 2 | **Bloom (3):** doubles **merge points only** for 10.0 s, glow 2.0 s ahead, a boon; authored only in Score levels; the Score goals are set with a **0.8 credit** (2.5) | Approve | M5-02, M5-07 |
| 3 | **Slack (4):** holds the **tide** and starts **no new gust or visit** for 10.0 s (12.0 s with the glow); the **drop timer keeps running**; slots inside are **skipped, not deferred** (5.2) | Approve | M5-02, M5-07 |
| 4 | **Both boons are never cancelled** by the whale celebration or a Revive (5.2) | Approve; it is simpler and never punishes | M5-07 |
| 5 | **Event Maps (6):** 12 maps in three bands of four, all open at once after `3-5`; a difficulty mark of 1 to 3 dots; no order | Approve (the alternative is linear unlock, which adds state and a wall) | M5-02, M5-09, M5-10 |
| 6 | **The map set (6.4):** names, goals and numbers as listed | Approve; the numbers are starting values | M5-02 |
| 7 | **Rewards (6.5):** first-clear coins only, 40 / 60 / 80 by band, 720 in all; no stars, no trophy, no all-clear bonus | Approve | M5-02, M5-09 |
| 8 | **Climb coins for tiers 7 and 8 (2.6):** 55 and 60 for a clear, 13 and 14 for a star, 120 and 150 for a tier; the climb totals 2,800 | Approve; the alternative is a flatter 50 / 50 | M5-02 |
| 9 | **Events tab (6.3):** at the bottom above Back, visible but locked before `3-5`, a "new" dot, an "Events open" row on the `3-5` win | Approve | M5-10 |
| 10 | **Trophies 7 and 8 (7.3):** Storm bell and Abyss pearl gate, derived from `tiers_paid` bits 6 and 7 like the first six | Approve | M5-05, M5-02 |
| 11 | **Save version 4 and the migration (7.1, 7.2):** `unlocked` is raised to the highest cleared level + 1 on load, so players who finished the old climb see `7-1` open | Approve | M5-08 |
| 12 | **The daily list is unchanged (9.3).** Alternative: add four ids from tiers 7 and 8 (for example `7-3`, `7-5`, `8-3`, `8-5`), a data change that moves the daily rotation only for players past `6-5` | Approve unchanged | M5-02 |
| 13 | **Audio (8.3):** three new cues with prompts; the ElevenLabs plan ends 2026-12-09; the reuse fallbacks ship if the files are not ready | Pass the prompts today or accept the fallbacks | M5-04, M5-12 |

### 14.2 Outside step (only the Board can do)

| # | Step | Needed by |
| --- | --- | --- |
| O1 | If the Play Console **Total stars** board was created with a maximum score of 90, raise it to at least 120 before the M5 build is tested with Play Games. If it has no maximum, nothing to do | M5-13 and release |

### 14.3 Open questions

1. **The bloom credit.** 0.8 is a cautious guess (2.5). If testers time big merges into the bloom (the share of 10.2 above 1.6), the Score goals of tiers 7 and 8 and the maps will be too easy; lower them or the credit.
2. **Bloom is only worth something in Score levels.** That is why it is not authored in Make or Survive levels (check 12). If testers find Score levels too frequent in tiers 7 and 8 (five of ten), the answer is a data change, not a new rule.
3. **Slack and the drop timer.** The timer keeps running in a slack (4.2). If testers read slack as "everything pauses" and are surprised by an auto-drop, either the timer pauses too (a one-line rule and a data check) or the chip says so; decide on the phone test.
4. **Events before the player has met the rules.** All 12 maps open at `3-5`, and maps use the current, timer, bloom and slack that tiers 4 to 8 teach. The start card and the explainer carry it (6.4); watch whether players who have not met the Current hit a wall in band 2 and 3. The answer would be a per-map unlock (linear), a data and UI change.
5. **The `unlocked` rule for the Events tab** (6.2) treats the debug unlock as unlocking the tab; that is intended for QA and cannot happen for a player.
6. **Tier 8 finale weight.** `8-5` combines four hazards, a bloom and a slack at a duty of 0.54 (5.4). If its first-try clear rate is under 20% in the playtest, the first lever is a longer `interval_s` of its current, then its score.
7. **No new telegraph-position proof.** The place of the two chips (8.1) is a limit, not a layout; `ui-designer` proves it with a screenshot at three sizes with a timer ring and both chips on screen.
