# Tide Merge: M4 design (My Aquarium, rewarded ads with Revive, Google Play Games leaderboard)

Status: draft for `director` review, then Board approval. Task SOU-173 (2026-12-07). Follows the Board decision of 2026-12-07 ("finish the game first, then test": these three features are built before the phone test) and `docs/vision.md`. Owner: `game-designer`.

**Amendment 2026-12-09 (Task SOU-195, Board decision "ranking first").** The game gets its own **in-game ranking screen**: section **5.8** (with 5.7, the list of what it changes), the acceptance criteria M4-AC-61 to M4-AC-78 (section 12), the rows M4-R1 to M4-R5 (section 14) and the decisions D21 to D24 (section 15). **D14 is amended**: the cup button now opens our screen, and the sign-in starts from a button on that screen. Until the Board approves the amendment, the text of 5.2 to 5.4 and AC-47 to AC-53 below stays as it was approved, with a marker where 5.8 replaces it. Real-money purchases (a Shop) are **not** part of this round (Board 2026-12-09).

**What this file is.** The one design reference for the three M4 features: **My Aquarium** (cosmetic decor bought with coins), **rewarded ads with Revive** (and the other rewarded placements) and the **Google Play Games leaderboard**. The programmer, UI, art and audio Tasks are written from it (section 14). The numbers are starting values and are expected to change after the phone test, like the M1 to M3 numbers. This Task is design only: no code, no art, no data change.

**What it overrides.** No earlier file is edited by this Task. Where this file differs from them, **this file wins** for the items below, and the earlier files are brought in line by a wording-only Task (section 14, M4-03):
- `docs/design/m1-design.md` section 9, "Rewarded-ad placement map": replaced by section 6 here. Revive is kept; Extra moves / Skip tokens, the Free power-up and Double coins are **cut** (6.2); the Daily chest is kept with new numbers (6.7); a new placement, **+5 drops**, is added (6.6). The global cap `ads_per_day_max` = 10 and the "no button when no ad" rule are kept.
- `docs/design/m2-design.md`: section 1 ("Not in: ads of any kind") and AC-51 ("no ad button ... anywhere in the build") are replaced by the ad rules here; the main menu row (8.1, AC-48) goes from three buttons to four (3.2); Game Over (8.6) gets its Revive row as 6.4 says.
- `docs/design/m3-design.md` 12.2 (My Aquarium), 12.3 (Leaderboard) and 12.4 (ad hooks): replaced by sections 2, 5 and 6. The reserved `[aquarium]` section and the ids `trophy_1` to `trophy_6` are used as 2.5 says. The level fail overlay (7.6) gets the two ad rows of 6.5 and 6.6.
- `docs/vision.md`: the roadmap gets an M4 row (wording task M4-03). **The pillars do not change, but one line outside them does, if D13 is approved:** Target player says "Age range: all ages" and D13 declares 13 and older (6.9, with the store-review risk named there). M4-03 edits that line only on that approval.
- `AGENTS.md` product rule 2 says the ad interface is "added in M2, with AdMob". It was not built in M2. It is built in M4 (tasks M4-B1 and M4-B2). The wording of that line is a Board edit (decision D20); this Task does not touch the file.

**Rules for this round (Board decisions already taken, kept).**
- **Rewarded ads only, through AdMob** (Board 2026-12-03). No interstitial, no banner, nothing that appears by itself, no ad at launch or at game over. The player taps a button that names the ad and the reward.
- **No in-app purchases.** Nothing in M4 sells anything for money.
- **No energy, no lives, no gacha.** The aquarium has nothing random: every item has a fixed, visible price.
- **Coins are earned by playing** (`docs/vision.md`). The one new coin source that is not play is the daily chest (6.7), a fixed 40 coins once a day, sized and checked in section 7.
- **One thumb, portrait.** Every control is a tap, or a drag with one finger, and sits in the lower half or at a read-only place.
- **Leaderboard only**: no chat, no friends list, no multiplayer.
- **`AGENTS.md` product rule 3:** no ad SDK, plugin or Android export change is added without a Task that names it and **Board approval**. Section 14 names them; section 15 lists the approvals.

**Pillar check.** The four pillars are unchanged. One line of `docs/vision.md` outside the pillars, the Target player age range, would change if decision D13 (13 and older) is approved (see the overrides above and 6.9).
1. *One thumb, instantly readable.* The aquarium is one screen with a card strip at the thumb and a tank you tap or drag in. Ad buttons say "Watch" and the reward. Pillar 1 holds.
2. *Merges feel like a splash.* Not touched in play. Placing a decor item and a revive have their own pop and sound (4.1, 6.4).
3. *The water moves, the player answers.* Not touched. The aquarium has no effect on any game rule (AC-20).
4. *Respect the session.* This is the pillar the ads test. Every ad is behind a button; no ad is ever shown without a tap; declining costs nothing; a button is never shown when it leads to nothing; an arm delay and gaps stop a stray tap from starting an ad (6.3). A player who never watches an ad loses no feature, no coin and no progress that a watcher keeps, except the revive and the +5 drops (a second chance), the 40 coins of one chest a day, and nothing else. The one popup that is not ours is the consent form where the law requires it (6.9, decision D12); the leaderboard sign-in is never asked for unless the player taps the leaderboard button (5.3).

---

## 1. Scope of this round

In: My Aquarium (2), its menu entry (3), its screen (4), its save (8), rewarded ads (6), the Play Games leaderboard (5), save data (8), tunables (9), log (10), acceptance criteria (12), art and audio lists (13), task split (14), Board decisions and outside steps (15).

Not in: real-money purchases, interstitial or banner ads, a free (no-ad) daily gift, Skip tokens, double coins, a cheat check for leaderboard scores, a friends list or friends-only ranking, chat, profiles or avatars on the ranking screen (5.8.9), a Shop with real-money purchases (Board 2026-12-09: not now), cloud save, achievements, seasonal decor sets (the catalogue is data, so a later set is a data and art Task), and the daily challenge (M3-17, built in parallel; it shares only the `[daily]` save section, which M4 does not touch).

---

## 2. My Aquarium

### 2.1 What it is

A tank on its own screen where the player keeps decor bought with coins, plus the six tier trophies earned in the climb, and where the creatures of the Ocean Book swim. **Cosmetic only**: it changes no rule, no score, no coin income and no difficulty (AC-20). It is not a game: no timer, no physics, no log line, no goal. Nothing in it is random.

It gives the coins a second use beside the power-ups (M2 section 3) and the climb a visible reward beyond coins (the trophies). It is finite: the first set costs 2,800 coins in all (2.4), so it is a goal with an end, and a later set is data (`data/aquarium.json`) plus art.

### 2.2 The tank, and what is in it

| Layer (back to front) | What | Placed by the player? |
| --- | --- | --- |
| 1. **Backdrop** | The water picture. One is active. The default, **Blue Lagoon**, is free; three more are bought (2.4). | Chosen, not placed |
| 2. **Residents** | One swimming creature for each Ocean Book entry that is unlocked (2.3). | No, automatic |
| 3. **Water decor** (kind `water`) | Items that hang or drift anywhere in the water: Bubble stream, Glow jelly lamp. | Yes, x and y |
| 4. **Floor decor** (kind `floor`) | Items that stand on the sand band at the bottom: plants, coral, rocks, shells, the big pieces. Drawn in order of their y, then of the order they were placed. | Yes, x only (y snaps to the sand) |
| 5. **Trophies** (kind `floor`) | The six tier trophies. Same rules as floor decor, but they do **not** count toward the placed limit. | Yes, x only |

Residents swim behind the floor decor, so a tall plant can hide a small fish for a moment. That is accepted: it is a picture.

**Trophies on the back row (SOU-267, Board 2026-12-24: "sửa mấy cái cúp trong bể cá cho đỡ chật đi", make the trophies in the tank less crowded).** The eight catalogue widths added up to 104 % of the tank on the floor decor's line, so trophies always overlapped. Now the trophies are drawn **behind** the floor decor (layers 4 and 5 swap: water decor, trophies, floor decor), smaller (`aquarium_trophy_scale` = 0.62 of the decor scale: picture, shadow, outline, hit area, clamp width and landing mark; the cards do not change) and on one back row at y `aquarium_trophy_y` = 893 (thousandths of the tank height); floor decor stays at 950. The sand in front is free for the player's decor. A tap where items overlap picks the one in front. Trophies and floor decor do not count against each other when a free x is searched.

**Limits.** At most `aquarium_max_placed` = **16** purchased items (water and floor together) are placed at once. Trophies (6) and the backdrop are not counted. A player can own more than they place (the rest is in storage). Overlap is allowed.

### 2.3 Creatures from the Ocean Book: yes, as free residents

- Every **unlocked** entry of the Ocean Book (M2 section 4) adds **one resident**: a creature swimming in the tank in its normal art, in its bubble, at `aquarium_resident_scale` = 0.6 of its pool size. A new install has none; every unlock adds one from the next time the aquarium opens (it does not appear mid-game: the aquarium is not open then). 11 residents at most. A locked entry shows nothing: no silhouette in the tank (the book has the silhouettes).
- **Why free and automatic.** The book already pays coins for the first unlock (328 in all); the tank is where the player sees the result. Making the residents a purchase would tax the same achievement twice, and a player who has made a blue whale would not be able to show it. No coins, no placing, nothing to manage.
- *(The lane, speed, start, direction, scale and the bubble of the residents: replaced by `phase2-revamp/phase2-design.md` 3, Board 2026-12-17.)*
- **Motion** (a tween, no physics, no random numbers, so it is identical on every device and testable): each resident has a lane and a direction fixed by its size *s* (1 to 11).
  - Lane (the centre line of its swim, as a share of the water height measured from the top of the water): `lane_top` + (*s* − 1) × (`lane_bottom` − `lane_top`) / 10, with `aquarium_lane_top` = 12 and `aquarium_lane_bottom` = 78. A plankton swims high, a blue whale low.
  - Speed: `aquarium_swim_speed` = 5 (percent of the tank width per second), times `aquarium_swim_big_factor` = 0.6 for sizes 9 to 11.
  - Direction at the start of the screen: right for odd sizes, left for even sizes. Start x: (*s* × 9) mod 100 percent of the tank width. At the side walls the resident turns round over 0.4 s (its eyes look the way it is going, the M3 eye-shift rule), with no flip of the art.
  - Bob: `aquarium_bob_amplitude` = 2 (percent of the water height) with period `aquarium_bob_period_s` = 4.
  - Draw order: larger sizes behind smaller ones.
- **Tap a resident** (nothing selected): it squashes (`land_squash`, 0.15 s) and blows 4 bubbles, cue `ui_tap` at pitch 1.0 + *s* × 0.04. It selects nothing and moves nothing.
- **Reduce Motion:** residents stand still at their start x with no bob; the blink stays; a tap still squashes.

### 2.4 The catalogue (a first set of 18 purchasable items, six trophies)

Prices are starting values in `data/aquarium.json` (9). "Max" is how many copies of an item can be owned; the price is per copy. Sizes are the item's width as a share of the tank width, for art and layout.

| # | id | Name | Kind | Group (tab) | Price | Max | Width |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | `pebbles` | Pebbles | floor | Shells and rocks | 25 | 3 | 8 % |
| 2 | `seagrass` | Seagrass | floor | Plants | 30 | 3 | 10 % |
| 3 | `starfish` | Starfish | floor | Shells and rocks | 35 | 3 | 9 % |
| 4 | `kelp` | Kelp | floor | Plants | 40 | 3 | 12 % |
| 5 | `spiral_shell` | Spiral shell | floor | Shells and rocks | 40 | 3 | 9 % |
| 6 | `bubble_stream` | Bubble stream | water | Fun | 50 | 3 | 8 % |
| 7 | `fan_coral` | Fan coral | floor | Coral | 60 | 1 | 16 % |
| 8 | `brain_coral` | Brain coral | floor | Coral | 80 | 1 | 15 % |
| 9 | `mossy_rock` | Mossy rock | floor | Shells and rocks | 90 | 1 | 20 % |
| 10 | `anchor` | Anchor | floor | Fun | 120 | 1 | 14 % |
| 11 | `glow_jelly` | Glow jelly lamp | water | Fun | 120 | 1 | 14 % |
| 12 | `giant_clam` | Giant clam | floor | Shells and rocks | 150 | 1 | 22 % |
| 13 | `treasure_chest` | Treasure chest | floor | Fun | 220 | 1 | 20 % |
| 14 | `sea_arch` | Sea arch | floor | Shells and rocks | 300 | 1 | 34 % |
| 15 | `coral_castle` | Coral castle | floor | Coral | 450 | 1 | 38 % |
| B1 | `sunset_reef` | Sunset Reef (backdrop) | backdrop | Backdrops | 150 | 1 | n/a |
| B2 | `deep_blue` | Deep Blue (backdrop) | backdrop | Backdrops | 150 | 1 | n/a |
| B3 | `kelp_forest` | Kelp Forest (backdrop) | backdrop | Backdrops | 250 | 1 | n/a |
| B0 | `blue_lagoon` | Blue Lagoon (default backdrop) | backdrop | Backdrops | free, always owned | 1 | n/a |

That is **15 decor items** and **3 paid backdrops** (18 purchasable). The maxima allow 27 decor copies in all, and the placed limit is 16, so a full set is a choice of what to show, not a sum to complete.

**The six tier trophies** (free, earned, 2.5; kind floor; each stands on a small gold plinth so a trophy never looks like decor):

| id | Earned by clearing | Trophy |
| --- | --- | --- |
| `trophy_1` | Tier 1, Shallows | Golden starfish |
| `trophy_2` | Tier 2, Sandbar | Sandbar lighthouse |
| `trophy_3` | Tier 3, Tide Pools | Pearl fountain |
| `trophy_4` | Tier 4, Open Water | Ship's wheel |
| `trophy_5` | Tier 5, Kelp Reef | Kelp crown |
| `trophy_6` | Tier 6, The Deep | Deep lantern (the largest) |

**What the catalogue costs.** Decor with its maxima: Pebbles 75, Seagrass 90, Starfish 105, Kelp 120, Spiral shell 120, Bubble stream 150, Fan coral 60, Brain coral 80, Mossy rock 90, Anchor 120, Glow jelly 120, Giant clam 150, Treasure chest 220, Sea arch 300, Coral castle 450 = **2,250**. Backdrops 150 + 150 + 250 = **550**. Whole catalogue **2,800 coins**. Section 7 checks it against the coin income. Data check (AC-7): the sum of price × max over the file equals this number, so a price change is seen in the test, not hidden.

### 2.5 Trophies

- **Rule.** Clearing all five levels of a tier for the first time grants that tier's trophy, in the same write that sets the tier's bit in `[climb] tiers_paid` (M3 9.2). **A trophy is owned if and only if its tier's bit is set** (`trophy_n` is bit *n* − 1). Nothing else is saved for ownership, so the two can never disagree, and a player who cleared tiers before M4 gets the trophies the first time the aquarium opens.
- **Auto-placed.** The first time the aquarium opens with a trophy that was never placed (`[aquarium] trophy_seen` bit not set), it is placed on the sand at a free x and the bit is set. The player may put it away and place it again at any time, free; it never counts toward the 16.
- **Seen on the win overlay.** The level win overlay of the clear that finishes a tier gets a **Trophy row** next to the existing tier row of M3 7.5: the trophy's small picture and the word "Trophy". It plays the existing cues (`level_clear` at pitch 1.15 then `book_unlock`, M3 8.1); no new cue.
- **Dot on the menu button** (3.2) until the aquarium has been opened once after the trophy was earned.
- **Home places (SOU-267, Board 2026-12-24).** Auto-place and Place from the card put a trophy at its own x on the back row (`home_x` in `data/aquarium.json`: trophy_1 70, 2 930, 3 178, 4 822, 5 296, 6 706, 7 420, 8 566; the eight do not overlap at 0.62). When another trophy covers it, the freest x of the row. The player may still drag a trophy sideways; it stays on the row. **Old saves:** a trophy saved before the row gets the row's y on load; one whose picture then overlaps another trophy moves to its home place (or the freest x) once, in tier order. A trophy put away stays put away; no placement is lost or added; a trophy already on the row is never moved again.
- Stars give no trophy. Replays give nothing. "Clear level progress" (M3 9.3, debug) removes the trophies with `[climb]`; `[aquarium]` placements of a trophy that is no longer owned are dropped silently on load.

### 2.6 Rules of buying, placing and moving

| Action | Rule |
| --- | --- |
| **Buy** | One tap on a card, **no confirm** (as the Shop, M2 3.6). The coins are subtracted and saved at once; the copy is owned, **placed in the tank and selected** in one step (4.2). No refunds and no selling back, as in the Shop. |
| **Buy refused** | Not enough coins: the card is greyed, the price in the "short" colour, a tap shakes the card and changes nothing. All `max` copies owned: the card shows a check in place of the price and a tap does nothing. Tank full (16 placed) for a floor or water item: the tank shakes, the message toast "Tank is full" shows, nothing is spent. |
| **Place from storage** | A card whose item has an owned copy that is not placed puts that copy in the tank, free, and selects it. If a copy is in storage the tap places it; only when none is in storage does the tap buy. To buy a second copy the player places the first. |
| **Move** | Touch-down on a placed item selects it; **dragging moves it** and the item follows the finger, drawn 60 px above the touch point and 1.08 times larger while held so the thumb never hides it. With an item selected, **a tap on empty tank also slides it there** (0.2 s). Floor items keep y on the sand and are clamped so the item stays inside the tank; water items are clamped inside the water. The new place is saved when the finger lifts. |
| **Put away** | The Put away button (4.1) removes the selected item from the tank. It stays owned, nothing is refunded, nothing is spent. It can be placed again free. |
| **Backdrop** | Tapping an owned backdrop card makes it the active one at once (a 0.3 s cross-fade). Tapping an unowned one buys it (one tap, same rules) and activates it. Exactly one is active. |
| **Overlap** | Allowed. When two items overlap, a touch selects the one drawn in front. |
| **Second finger** | Ignored while one finger holds an item (M1 section 4 rule: one finger counts). |

### 2.7 What it deliberately does not do

No effect on any game number, no score, no leaderboard entry, no ad, no timer, no daily bonus, no "visit friends", no sharing, no gift. A tank is never judged: there is no "beautiful tank" score.

---

## 3. Where the aquarium is reached

### 3.1 Screen flow

```
Main menu --Aquarium (row)--> Aquarium --Back--> Main menu
level win overlay (tier clear) shows the Trophy row (not a button)
```

The aquarium opens only from the menu. It is not reachable from Pause, Game Over or the map (the Shop is, because it is part of a game's end; the tank is a place to relax, not a step of a run).

### 3.2 The menu row grows from three to four buttons

*(Row place, size and the gold dot: replaced by `home-revamp/home-design.md` 2.1, 6.4 and 6.5, Board 2026-12-17.)*

M2 8.1 has one row of three secondary buttons (Shop, Ocean Book, Settings), each 296 × 140 px (952 content width, 32 px gaps), centre at 82% of the height. Four buttons in the same row, so nothing else moves:

- Order: **Shop, Book, Aquarium, Settings**. Each **220 × 140 px**, gaps 24 px (4 × 220 + 3 × 24 = 952). Icon above a short label. Touch minimum stays 136 px tall. The label of the third button is "Aquarium"; if it does not fit at the label size it is "Tank" (allowed, like "Book").
- A **gold dot** (the Book button's dot language) on the Aquarium button while a trophy has been earned and not yet seen (2.5).
- Focus order of the whole menu: Levels, Play, Shop, Book, Aquarium, Settings. Play stays the default focus. The entry animation still treats the row as one element, so the step count, the 0.49 s total and the input locks of M3 7.1 do not change. The menu still runs nothing: opening the aquarium starts no game and no clock.
- The leaderboard button of 5.4 sits beside the best score, not in this row.
- **(M6: the row grows from four to five buttons, in the order Shop, Book, Aquarium, Skins, Settings, each 168 × 140 px with 28 px gaps (5 × 168 + 4 × 28 = 952), still centred at 82% and at least 136 px tall. The Aquarium keeps its place and its rules; Skins is the new fourth button and carries its own gold dot for an earned skin. The focus order is Levels, Play, Shop, Book, Aquarium, Skins, Settings. m6-design.md 3.2. The 220 × 140 px and 24 px values above are the M4 values.)**

---

## 4. The aquarium screen

All pixel numbers are for the 1080 × 1920 base and are **limits for `ui-designer`**, who fixes exact sizes within them. Every screen is checked at 1080 × 1920, 1080 × 2400 and 1080 × 2640 with the safe-area insets; on a taller screen the extra height goes to the tank, and the tabs, the strip and the bottom bar stay anchored to the bottom.

### 4.1 Layout, top to bottom

*(The rectangles of 4.1, the selection look of 4.2 and the card looks of 4.3: replaced by `phase2-revamp/phase2-design.md` 2 and 4, Board 2026-12-17; the rules of a tap, the bar and Android Back stay.)*

1. **Header** (y 0 to 150): the title "My Aquarium" and the coin pill (the M2 component) at the top right. The pill shows the balance, so a purchase is seen to cost.
2. **The tank** (x 64 to 1016, about y 170 to 1300 at 1920, a rounded glass panel): the backdrop, the sand band (the bottom 13%), residents, decor. Everything in 2.2 is drawn here. This is where the finger works.
3. **Tabs** (about y 1320 to 1416): six round chips of at least 96 px, icon only: **Plants, Coral, Shells and rocks, Fun, Backdrops, Trophies**. The first is selected on opening; the selected tab is remembered while the screen is open.
4. **Card strip** (about y 1430 to 1710): one row of cards, each about 232 × 280 px with 24 px gaps, scrolling sideways by a swipe (the swipe is the only scroll; there is no arrow). A card shows the item picture, its name (one line), and **the price or a state**: the coin icon and price; "owned n / max" as a small count (`2/3`); a check when `max` is reached; the item's "in tank" dot when one is placed. A **locked trophy** card shows the silhouette, a lock and the tier name ("Tier 3"), so the player sees what earns it. Cards sit in the lower half, in thumb reach.
5. **Bottom bar** (about y 1730 to 1866, 136 px tall): normally **Back** (secondary, wide). When an item is selected the bar shows **Put away** (secondary, left) and **Done** (primary, right) instead; Android Back and Done both deselect first.

The tank may overlap nothing of the strip. When a floor item sits at the tank's bottom edge, its lowest part is the sand band, so it never hides a card. The cards, Done, Put away and Back are in the lower 30% of the screen (y 1344 and below at 1920); the tabs sit just above that line (about 69% to 74% of the height, still in the lower third); the tank is where a tap or a drag lands.

### 4.2 Selection

- A selected item has a gold outline and a soft shadow; nothing else changes on it. There is at most one selected item.
- Selecting happens by: touch-down on a placed item, buying (the new copy), placing from storage. Deselecting by: Done, Android Back, switching to a backdrop card, leaving the screen.
- With an item selected and a tap on a card: the card acts as usual (place / buy), and the **new copy becomes the selected item**.
- A tap on empty tank with **nothing selected** does nothing.

### 4.3 States of a card

| State | Look | A tap does |
| --- | --- | --- |
| Buyable | Price in normal colour | Buys, places, selects (2.6) |
| Can't afford | Greyed, price in the short colour | Card shakes 0.15 s, nothing else |
| In storage (an owned copy is not placed) | Normal, a small "place" badge instead of the price | Places it free |
| All copies owned | Check mark | Nothing |
| Tank full | Price normal, tank shakes on a tap | Message toast "Tank is full", nothing spent |
| Backdrop active | Gold ring | Nothing |
| Locked trophy | Silhouette, lock, tier name | Card shakes 0.15 s |
| Owned trophy | Normal, placed dot when in the tank | Places or takes it (free) |

### 4.4 The message toast

M2's Ocean Book toast is a picture plus words. M4 needs three one-line messages ("Tank is full", and the two of 5.5). They use **the same place and motion as the book toast** (centre of the screen, floats up about 200 px while it fades, about 1.2 s; Reduce Motion: a plain fade), a plate with **one short line of at most 24 characters**, ignoring touches. It is a UI component (`ui-designer`); the book toast is not changed.

*Built note (SOU-266, Board 2026-12-24):* the toast can be given a **band** to play in instead of the centre. In a band it starts centred, keeps 16 px to every edge of the band for its whole life (the shadow included) and rises at most 40 px, only as far as the band allows; times, look and fade are unchanged, and under Reduce Motion it does not move. Only the signed-out Ranking screen gives a band (5.8.8); without one (Aquarium, menu, Skins, the other Ranking states) it keeps the centre and the 200 px.

### 4.5 Android Back

| Screen | Back does |
| --- | --- |
| Aquarium, an item selected | Deselects (one step). The next Back leaves. |
| Aquarium | Returns to the menu |

The menu's input lock (M1 section 10) applies to the Aquarium button as to the other row buttons. The aquarium is not a game: no log line.

---

## 5. Leaderboard (Google Play Games)

### 5.1 The two boards

| Board | Ranks | Value submitted | Order |
| --- | --- | --- | --- |
| **Best score** | The **endless** best score, the only score that is comparable across players (M3 12.3) | The best score, an integer, as saved in `best_score.cfg` | Larger is better |
| **Total stars** | The climb's own number | The number of stars earned in all levels, 0 to 90 (the "★ n / 90" on the menu Levels button) | Larger is better |

A level's score, the daily challenge and the Aquarium are never ranked. Nothing else is submitted.

### 5.2 When a score is submitted

A submission only happens when the player has opted in (5.3) and the value is **higher than the last value that was accepted** (`[leaderboard] submitted_best`, `submitted_stars`) and at least `lb_min_submit_score` = 1. **[Amended 2026-12-09, 5.8.4 and D22: for the Best score board, with `lb_submit_every_game` = 1, every final endless score of at least 1 is submitted, not only a record, so that the This week and Today windows have data. The "higher than the last accepted" test then applies to the Total stars board, to the retry after a failure and to the sign-in submission.]**

| Board | Submitted at | Not at |
| --- | --- | --- |
| Best score | The moments the best score is saved (M1 section 10), with one change for the revive: at Game Over **at once if no Revive row is drawn**; if a Revive row is drawn, **when the player leaves the Game Over screen** (Play again, Home, Back) or the app goes to the background. An abandoned game (Restart, Home from Pause) submits at that moment | Every merge or drop. A game rescued by a revive submits at its **final** end only |
| Total stars | The level win write (M3 9.2), when the star total rose; the stars of a replay that earns nothing submit nothing | A failed attempt |
| Both | **At sign-in** (the first successful opt-in, 5.3): the current best and the current star total, if above 0 | |

- **Reset best score** lowers the local best and **never lowers the board**: later scores are submitted only when above `submitted_best`.
- *Note (SOU-272, Board 2026-12-25): "Reset best score" is removed from Settings in every build: no row, no confirm, no "Best score reset." line, no request. The best score is still saved and shown and only a game raises it. Text in this document that still names the button is superseded.*
- A submission is asynchronous and never blocks a screen. A second submission within `lb_submit_cooldown_s` = 5 of the last one waits for the cooldown (a Game Over followed at once by a level win does not hammer the service).
- **Failed, offline or signed out.** Nothing is queued in a list: the unsubmitted state is simply "local value above `submitted_*`". It is retried when the app starts (after sign-in is ready), when the menu opens, and at the next score event. No timer, no retry loop, no error message. On a success the callback writes `submitted_*` (one save).
- **Debug builds never submit** (the stub of 5.6), so test scores can never reach the real board. This is an acceptance item (AC-55).

### 5.3 Sign-in: optional, never blocking, and only on a tap

- **The game never asks the player to sign in.** There is no sign-in prompt at launch, at game over, in a level or in Settings. The only way into sign-in is **the player's tap on the leaderboard button** (5.4). **[Amended 2026-12-09, D14: the only way into sign-in is the player's tap on the Sign in button of the Ranking screen (5.8.8), which the player reaches by tapping the leaderboard button. Opening the screen starts nothing.]**
- **Lazy start (recommended, decision D14, amended).** The Play Games plugin is not initialised (and so cannot sign in on its own or show the platform's sign-in banner) until `[leaderboard] opted_in` is true. The first tap on the leaderboard button initialises it and starts the sign-in; on success `opted_in` = true is saved, the two submissions "at sign-in" of 5.2 are made, and the system leaderboard window opens. From then on the plugin starts at launch (silently) and scores are submitted as 5.2 says. **[Amended: "the first tap on the leaderboard button" reads "the first tap on the Sign in button of the Ranking screen", and "the system leaderboard window opens" reads "the Ranking screen loads its list". The rest is unchanged.]**
- **Declined or failed** sign-in: `opted_in` stays false, nothing is saved, the message toast "Not signed in" shows (4.4), and no nag follows: the button stays as it was and the player may tap again at any time.
- **The switch.** Settings has a **Leaderboard** switch (default on). Off: no plugin start, no submissions, the leaderboard button hidden. `opted_in` is not cleared (turning it on again signs in without a prompt if the device is still signed in).
- **Why lazy and not "sign in at launch".** Play Games v2 tries a silent sign-in when its client starts and the platform may show a small "playing as ..." banner. That is a popup the player did not ask for (pillar 4, "nothing pops up by itself"). Lazy start costs nothing: the local best is the truth, and the first sign-in submits it. **Task M4-C3 must report, in its hand-off, whether the plugin signs in or shows anything before the first tap when it is not initialised, and whether it does when initialised;** if the plugin cannot be kept silent before the first tap, decision D14 goes back to the Board with that fact (the alternative is "accept the platform banner").
- Sign-out: Play Games v2 has no sign-out call; a player manages the account in the Play Games app. The switch above is the in-game control.

### 5.4 What the player sees

*(The button's art and the Best panel it sits beside: replaced by `home-revamp/home-design.md` 2.1 and 6.2, Board 2026-12-17; the button's rule, signal and visibility stay.)*

- **The leaderboard button** on the main menu: a round **136 px** button with a cup icon, **to the right of the best score**, vertically centred on it, at the content margin (x 884 to 1020 at 1080 wide). The best score stays centred under the logo and the widest full number (9 digits, `UiFormat.score`) must not meet the button: `ui-designer` checks it (AC-48). It is shown only when `LeaderboardService.is_available()` is true (5.6): a release Android build with the Play Games plugin, or a **debug** build with the stub. It is hidden in every other build (a desktop release build has `LeaderboardServiceNone`) and when the switch is off. It enters with the best score (one element), so the entry step count and the locks do not change.
- **[Amended 2026-12-09, 5.8: the three taps below are replaced by one. A tap on the leaderboard button opens the game's own Ranking screen (5.8), in every state: signed in, signed out, offline. The system window is no longer opened by the button. What the screen does in each state is in 5.8.6; the sign-in is 5.8.8.]**
- **Tap, signed in:** the **system leaderboard window** of Google Play Games opens (it lists both boards). Our game draws no ranking screen, so no art and no layout for one. The window is the platform's: its Back returns to the menu. *(Replaced by 5.8.)*
- **Tap, not signed in (or never opted in):** the sign-in of 5.3. On success the system window opens. *(Replaced by 5.8.8.)*
- **Tap, offline:** the message toast "No connection" and nothing else. (Sign-in and the window need the network.) *(Replaced by 5.8.6.)*
- **Signed out, declined or offline players see nothing else**: no badge on the button, no number, no banner, no error in Game Over, no change of any screen. The game is complete without it. *(Kept: the Ranking screen is reached only by the player's tap on the button.)*
- The menu **Levels** button keeps showing "★ n / 90" as in M3 7.1; nothing about rank.

### 5.5 Message strings

"Not signed in" (sign-in declined or failed), "No connection" (offline), "Tank is full" (4.4). English only, at most 24 characters, no other text for these cases. The Ranking screen's own texts are in 5.8.11.

### 5.6 The leaderboard service interface

`scripts/common/leaderboard_service.gd` (new, by task M4-C2). Gameplay and UI never call a Play Games method directly (the same rule as ads, `AGENTS.md` rule 2, applied here by this design).

```
class_name LeaderboardService
signal sign_in_finished(success: bool)
signal submit_finished(board: String, value: int, success: bool)
func is_available() -> bool            # this build can show a leaderboard
func start() -> void                   # initialise the plugin (only when opted in, or on the first tap)
func sign_in() -> void                 # asks the platform; emits sign_in_finished
func is_signed_in() -> bool
func submit(board: String, value: int) -> void     # board is "best" or "stars"
func show_leaderboards() -> void       # opens the system window
```

- Three implementations, chosen by a factory exactly as `AdService` is (6.1):
  - **`LeaderboardServiceStub`**: **debug builds only** (desktop, and Android without the plugin). `is_available()` is true so the button can be tested; it never touches a network; the developer section can set it to Signed in, Signed out, Offline or Error; it records submissions in memory for tests.
  - **`LeaderboardServicePlayGames`**: release Android builds with the plugin (added by M4-C3 after Board approval).
  - **`LeaderboardServiceNone`**: every other build, that is, **any non-debug build without the plugin** (a desktop release build, an Android release build whose plugin is missing). `is_available()` is always false, every other call does nothing, no signal is ever emitted.
  A release build never contains or uses the stub's "signed in" fake (the same rule as AC-26 for ads).
- **[Amended 2026-12-09, 5.8.7]** The interface gains one call, `load_scores(board, window, max_rows)`, and one signal, `scores_loaded`, that return the top rows and the player's own rank. `show_leaderboards()` stays in the interface but **no screen calls it any more**.
- The board ids and the app id are in `data/play_games_config.json` (public identifiers, not secrets; values come from the Board's Play Console step P5, section 15).
- A listener (`scripts/common/leaderboard_sync.gd`) subscribes to `GameEvents` (best score saved, level won) so **no change to `game.gd` is needed**.

### 5.7 What the 2026-12-09 amendment changes in 5.1 to 5.6

| Where | Was (approved 2026-12-07) | Now (this amendment, D21 to D24) |
| --- | --- | --- |
| 5.4 tap, signed in | The Play Games system window opens | The game's **Ranking screen** opens (5.8) |
| 5.4 tap, not signed in | The sign-in starts at once | The Ranking screen opens in its signed-out state; the sign-in starts from its **Sign in** button (5.8.8) |
| 5.4 tap, offline | The toast "No connection" | The Ranking screen opens and says so itself (5.8.6); the tap shows no toast |
| 5.3 lazy start (D14) | The first tap on the cup starts the plugin | The first tap on **Sign in** starts it; opening the screen starts nothing |
| 5.2 Best score board | Only a score above the last accepted one is sent | Every final endless score of at least 1 is sent (D22), so the weekly and daily windows have data |
| 5.6 interface | Submit, sign-in, open the window | Adds `load_scores` and `scores_loaded` (5.8.7); no screen calls `show_leaderboards()` |
| 1 "Not in" | In-game ranking screens | Removed from "Not in" |

**Kept as approved:** the two boards (5.1), the submission moments and the 5 s cooldown (5.2), `opted_in`, the Settings switch, `is_available()` and the hidden button, "Not signed in" and "No connection" (5.5), the three implementations and the factory (5.6), no cheat check (D18), no friends list, no chat. The leaderboard remains the only network use of the game besides the ads.

### 5.8 In-game ranking screen (Board 2026-12-09)

#### 5.8.1 Goal, and the pillar check

The player taps the cup and sees **where they stand**: the best players of the game, and their own place, for the Best score and Total stars boards, for all time, this week and today. The data is Google Play Games Services leaderboards (5.1); the game has no server and stores no ranking. The screen is built and tested first with the leaderboard stub (5.6), and shows real data when the adapter (M4-C3) lands, with no change of the screen.

Pillars (unchanged): **1 one thumb, readable**: two rows of big tabs and Back at the thumb, one swipe for the list, one number per row. **4 respect the session**: the screen opens only by the player's tap, never shows itself, shows no badge or rank on the menu, asks nobody to sign in, and a player who never opens it loses nothing. Pillars 2 and 3 are not touched: the screen is not in a game.

#### 5.8.2 Where it is, and how it opens

```
Main menu --cup button (5.4)--> Ranking --Back--> Main menu
```

- It opens over the menu, like the aquarium (3.1): no game, no clock, no log line, no save. It is **not** reachable from Pause, Game Over, the level screens, the aquarium or the shop (a ranking is looked at on purpose, not as a step of a run).
- The cup button is drawn exactly as 5.4 says (`LeaderboardService.is_available()` and the Settings switch). So in a release build without Play Games (`LeaderboardServiceNone`) and with the switch off there is no button and **no way into the screen**: nothing is shown that cannot work.
- The menu's input lock (M1 section 10) applies to the cup as to the other buttons. The screen opens on **Best score** and **All time** every time (the choice is not saved).

#### 5.8.3 Layout, top to bottom

*(The rectangles and the plates: replaced by `phase3-revamp/phase3-design.md` 7.1 and 7.2, Board 2026-12-19; the stack order, the Total stars and Signed out rules and every size limit stay.)*

All pixel numbers are for the 1080 × 1920 base and are **limits for `ui-designer`**, who fixes exact sizes within them. The screen is checked at 1080 × 1920, 1080 × 2400 and 1080 × 2640 with the safe-area insets. **On a taller screen the extra height goes to the list**; everything from the own row down stays anchored to the bottom, as 4.1 does for the aquarium.

1. **Header** (y 0 to 150, below the top inset): the title "Ranking" (`FONT_TITLE`, the title banner or the `SectionHeader`). In a **debug** build a small gold chip "Test data" sits at its right, so fake rows are never mistaken for real ones.
2. **Caption line** (y 150 to 210, `FONT_CAPTION`): left, what the board is ("Best endless score" or "Stars from all levels"); right, "Not up to date" only when an old list is shown (5.8.7). Read-only.
3. **List panel** (x 64 to 1016, y 220 to about 1224, a cream `ModalPanel`-style plate with the navy border): the rows, or the message of a state. It is the one thing that scrolls.
4. **Own row slot** (952 × 136, y about 1248 to 1384): the player's own row, pinned and never scrolled away. In an error or offline state the slot holds **Try again** (secondary button) instead.
5. **Window chips** (952 wide, y about 1408 to 1544): three chips **All time | This week | Today**, each 304 × 136 with 20 px gaps. Shown only on the Best score tab (5.8.4).
6. **Board tabs** (952 wide, y about 1568 to 1704): two tabs **Best score | Total stars**, each 468 × 136 with a 16 px gap. The selected tab, and the selected chip, is a filled gold plate; the other is a glass button (the Levels screen tabs of M5 6.3).
7. **Back** (secondary, 952 × 136, y about 1728 to 1864, 56 px above the bottom edge, as the bottom bar of 4.1).

Stack spacing is 24 px. Chips, tabs and Back are in the lower 30% of the screen (y 1344 and below at 1920). **Total stars tab:** the chip row is not drawn and the list panel and the own row slot move down by 160 px; the tabs and Back do not move. **Signed-out state:** chips, tabs and the own row slot are not drawn and a **Sign in** primary button (184 px tall, 952 wide) sits directly above Back; the panel fills the space above it. Every control is at least 136 px tall and 48 dp. Nothing outside the list needs a swipe, a long press or two fingers.

#### 5.8.4 Boards and windows

- **Two tabs:** **Best score** (the endless best, 5.1) and **Total stars** (the climb's number, 5.1).
- **Three windows** on the Best score tab: **All time**, **This week**, **Today** (decision D22; with `rank_windows_enabled` = 0 the chip row is never drawn and only All time exists). The Play Games leaderboards have these three spans built in; no extra leaderboard is created in the Play Console. Where the week and the day start is the platform's rule; the screen does not state a reset time.
- **Total stars is All time only.** A weekly "total stars" would rank only the players who earned a star this week, by their total, which is not what a player expects from "This week". A "stars earned this week" board needs a different number to submit and is **not** designed.
- **The submission rule that makes the windows work (D22).** Play Games ranks a window by the scores submitted inside it. The approved rule of 5.2 sends only a score above the player's best, so a player who plays every day but does not beat their record would never appear on This week or Today. With `lb_submit_every_game` = 1 the Best score board gets **every final endless score of at least `lb_min_submit_score`** at the moments 5.2 already lists (Game Over, leaving the end screen, an abandoned game, the background). The all-time board keeps the player's best by itself, so a lower score cannot lower it. Everything else in 5.2 is unchanged (opt-in, revive rule, cooldown, "Reset best score never lowers the board", debug never submits, a failed send is not queued: the daily and weekly entry of a failed send is lost, the all-time best is still retried because the local best is above `submitted_best`). With `lb_submit_every_game` = 0 the old rule applies and the Today and This week chips should be switched off (`rank_windows_enabled` = 0).

#### 5.8.5 The rows and the player's own row

*(The medal discs in the rows, the even-row tint and the own row's plate: replaced by `phase3-revamp/phase3-design.md` 7.3 and 7.4 (the podium, `rank_row`, `rank_own`), Board 2026-12-19; the formats, columns, "You", the dash and the name rules stay.)*

- **Rows.** The top **`rank_top_rows` = 20** of the public (all players) collection, in rank order, 120 px tall each. Columns: **rank** (170 px, right aligned, `UiFormat.score`, so "1 234"), **name** (the rest of the width, one line, ends with an ellipsis if too long), **value** (260 px, right aligned; the score as `UiFormat.score`, stars as the number and the small star icon). Even rows are tinted with `CREAM_SHADE` so a row reads across the width. Rank 1 to 3 show a **medal disc** (gold, silver, bronze) in the rank column with the number on it (the number is always there, so the medal is not the only cue). A value that does not fit its column shrinks its font down to `FONT_CAPTION` (the rule of the menu's best badge, AC-48); it is never clipped. A rank above 999 999 reads "1M+".
- **A row is not a button.** A tap on a row does nothing: no profile, no player menu, no friend request, no share.
- **The own row** (the slot of 5.8.3, 952 × 136, a gold-outlined `GOLD_LIGHT` plate): rank (same format), the word **"You"** where a name would be, the player's value. It is shown for every state that has data, scrolled or not. When the player is inside the 20 rows, that row in the list gets the same gold outline too (the pinned row still shows). The player's name is not shown anywhere (they know it; one less piece of personal data on screen).
- **The player has no score there** (never played the endless mode, no stars, nothing submitted today): rank "–", value "–", the word "You". Nothing else, no hint text in the row.
- **Names.** Only the Play Games **display name** the service returns for a row. A missing or empty name is shown as **"Player"**. No avatar is downloaded or drawn (5.8.9).

#### 5.8.6 States

*(The "creature picture" of the List panel column: replaced by `phase3-revamp/phase3-design.md` 7.6 (a scene with the state's creature), Board 2026-12-19; the states, their texts, controls and rules stay.)*

Every state has a defined picture. The list panel shows the state; the tabs, chips and Back stay where they are unless the table says so. Texts are in 5.8.11.

| State | When | List panel | Own row slot | Controls |
| --- | --- | --- | --- | --- |
| **Loading** | A request is on its way and there is no usable cached list | 8 skeleton rows (grey bars in the row layout); a soft pulse (Reduce Motion: still). No spinner, no text | Skeleton of the own row | Tabs, chips, Back work; a change of tab or chip starts a new request and the old answer is dropped |
| **List** | The service answered with rows | The rows (5.8.5), fade in 0.15 s | The own row | Swipe the list; tabs, chips, Back |
| **Empty** | The service answered, no rows (nobody scored in this window) | A creature picture (an existing one, no new art), "No scores yet", "Be the first!" | The own row ("–") | Tabs, chips, Back |
| **Signed out** | The service is not signed in: the player never opted in, or declined, or the device account is signed out | A creature picture, "Sign in with Google Play Games to see the ranking.", and the caption "Signing in is optional." Nothing is loaded and nothing is started | Not drawn | **Sign in** (primary, above Back), Back. Tabs and chips are not drawn |
| **Offline** | The device has no connection (`has_connection()` false) or the service answered `offline`, and no cached list exists | A creature picture, "No connection" | **Try again** | Try again, tabs, chips, Back |
| **Error** | The service answered `error`, or no answer within `rank_load_timeout_s` = 8, and no cached list exists | A creature picture, "Can't load the ranking" | **Try again** | Try again, tabs, chips, Back |
| **Not up to date** | A request failed or timed out but an older list of the same board and window exists in the cache | The old list, as shown before, with "Not up to date" in the caption line | The old own row | As List, and a tap on the same tab or chip tries again |

Rules:
- **Order of the checks on open:** the switch off or the service not available: the screen cannot be opened (5.8.2). Opted in and the silent sign-in of the start has not answered yet: **Loading** until it answers (no answer within `rank_load_timeout_s`: Signed out), so a player is never told they are signed out in the first seconds after launch. Not signed in: **Signed out**. Signed in but `has_connection()` false: **Offline**, with no request sent. Otherwise **Loading**, then List, Empty, Error or Offline by the answer.
- **Signed out and offline together** show **Signed out**; the tap on Sign in then says "No connection" (5.8.8).
- **Try again** repeats the request of the current board and window. It is dimmed for the 8 s of its own request, so a stray tap cannot start two.
- **No state shows a message that blames the player,** no error code, no "retry in n seconds", no popup, no sound.

#### 5.8.7 Data: what is loaded and when

**What one request returns.** For one board and one window: the **top rows** (`rank_top_rows` = 20, public collection, rank order) and **the player's own entry** (their rank and value in that window, or none). Play Games Services offers both (top scores of a leaderboard and a time span, and the signed-in player's own score and rank for it); the "scores around the player" call exists too but is **not used** (an "around me" view is an open question, section 16). One page of 20 is below the plugin's per-page limit, so one request, no paging, no "load more".

**The interface** (an extension of 5.6, `LeaderboardService`):

```
const WINDOW_ALL: String = "all"; WINDOW_WEEK: String = "week"; WINDOW_DAY: String = "day"
const STATUS_OK, STATUS_OFFLINE, STATUS_SIGNED_OUT, STATUS_ERROR: String
signal scores_loaded(request_id: int, board: String, window: String, result: Dictionary)
func load_scores(board: String, window: String, max_rows: int) -> int   # returns a request id (1 or more)
# result = {
#   "status": STATUS_*,
#   "rows":   [ {"rank": int, "name": String, "value": int, "is_player": bool}, ... ],   # at most max_rows, in rank order
#   "player": {} (no entry)  or  {"rank": int, "value": int}
# }
```

- The answer always comes **one frame or more later** through `scores_loaded` (deferred, like the platform's callbacks); `load_scores` never answers in the same call. `LeaderboardServiceNone` does nothing and never emits (the screen cannot be opened with it). A player who has no entry in the window is `player = {}`, which is **not** an error.
- A **`RankingModel`** (a plain script in `scripts/common`, no scene) owns the state machine of 5.8.6, the cache, the request ids and the timeout. The screen only draws the model's state and forwards taps. This keeps the whole screen logic testable with the stub, without a scene.
- **Request ids.** Only the answer to the **latest** request of the screen counts. An older answer (the player changed the tab meanwhile) is **not drawn** but is still stored in the cache.
- **When a request is made.** (1) The screen opens and the player is signed in and online: Best score, All time. (2) A tab or a chip is selected and the cache has no usable entry for it. (3) The **Try again** button, or a tap on the selected tab or chip while Not up to date. (4) The sign-in of 5.8.8 succeeds. **Never** on a timer, never while the screen is closed, never during a game, never twice for the same selection while one is pending. There is no pull to refresh and no refresh button.
- **The cache.** In memory only, one entry per (board, window): the result and the time it was loaded. An entry younger than **`rank_cache_s` = 120 s** is shown at once and **no request is made**. An older entry is not shown as fresh: the screen shows Loading and requests again; if that request fails the old entry is shown as **Not up to date** (5.8.6). The cache is **cleared** for a board when a submission to it is accepted (so the player sees their new score on the next open), for all boards when the sign-in succeeds, and when the Settings switch is turned off. It is **never saved**: the save file does not change (section 8).
- **Timeout.** No answer within `rank_load_timeout_s` = 8 s counts as `STATUS_ERROR`. A late answer is dropped.

**What the stub returns (the testing source, debug builds only).** It answers one frame after the call, from fixed fake data, so a test or a tester always sees the same list. The numbers are a **test specification**: `gameplay-programmer` may change them as long as the properties in the second column hold.

| Item | Rule | What it lets a tester check |
| --- | --- | --- |
| Rows | 20 rows, names "Tester 01" to "Tester 20"; the row of rank 7 has an **empty name**, the row of rank 9 a **40-character name** | The "Player" fallback and the ellipsis |
| Best score, All time | rank 1 = **999 999 999**, then 60 000 minus 2 900 per rank (rank 2 = 60 000, rank 20 = 4 900) | The widest value fits its column; the order |
| Best score, This week and Today | The All time values times 0.5 and times 0.2, rounded to tens; so the lists differ | Switching a chip changes the list |
| Total stars, All time | 90 minus 1 per rank (rank 1 = 90, rank 20 = 71) | The stars format |
| The player | Their value is what the stub last **accepted** for the board (a game played in the same session counts; with nothing accepted the player has **no entry**). Value at or above the 20th row: they are inserted at their rank and the last row drops out, `is_player` true. Below it: the own entry only, with a rank of 21 + (the 20th row's value minus the value) / 10 for a score, or 21 + that difference for stars, at most 480 | The own row inside the list, outside it, and "–" |
| Modes | The four of 5.6 (Signed in, Signed out, Offline, Error) and **two new**: **Empty** (status ok, no rows, no player) and **Slow** (the normal answer after 3 s, so Loading can be looked at) | Every state of 5.8.6 |
| Test hooks | The stub records every `load_scores` call (board, window) in `loads` | Cache and request-count tests |

The stub's "Test leaderboard" panel (SOU-181) is **retired** when the screen merges (task M4-R5): the screen replaces it as the way to see the values.

**What happens in a release build without Play Games.** The service is `LeaderboardServiceNone` and `is_available()` is false: the cup button is not drawn, so the screen cannot be opened, there is no ranking request and no stub data. If the adapter exists but the device has no (or an outdated) Google Play services, the adapter reports `is_available()` false too (M4-C3, AC-77), so the cup is hidden rather than a screen that cannot work. If the plugin fails **after** the screen was opened, the player sees the Error state and Try again: never a dead end, never a crash, never an empty frame.

#### 5.8.8 Sign-in on the screen

- **Only the Sign in button starts a sign-in.** The button exists only in the Signed-out state. It is a primary button, so it is easy to see and easy to leave alone: Back is directly below it and the game needs nothing from it.
- **What the tap does.** Offline (`has_connection()` false): the toast "No connection", nothing starts. Otherwise the button is dimmed and reads "Signing in…" while the service starts (if it was not started) and asks the platform to sign in; the platform may show its own sign-in sheet, which the player asked for.
- **Success:** `opted_in` = true is saved (one save), the two "at sign-in" submissions of 5.2 are sent at once, the cache is cleared, and the screen goes to **Loading** and then to List for Best score, All time. **The system window is not opened.**
- **Failure or decline:** the toast "Not signed in" (4.4 toast, same place and motion), `opted_in` stays false, nothing is saved, the button is enabled again, the screen stays on Signed out. No nag follows.
- **Back during a pending sign-in** leaves the screen at once. If the sign-in later succeeds, the opt-in is saved and the submissions are sent as above and **nothing opens or shows**; if it fails, nothing shows.
- **Opted in but not signed in** (the device account was signed out): the screen is Signed out too and the same button asks again. **Signed in by the silent start at launch:** the screen goes straight to Loading.
- **The Settings switch** and "no sign-out call" are as in 5.3. The switch off hides the cup, so the screen cannot be opened.
- *Built note (SOU-266, Board 2026-12-24):* on the Signed-out screen the centre of the screen is the state's message ("Sign in with Google Play Games to see the ranking."), so the toasts "Not signed in" and "No connection" play in the **empty band between the panel's bottom and Sign in's top** (from the layout rectangles of 7.1, so at every size and inset), as in 4.4's band note. A second message while one is on screen replaces it; two never stack.

#### 5.8.9 Privacy and safety

- **What is shown about other players:** the **Play Games display name** the service returns, the rank and the value. Nothing else. **No avatar or picture is requested** (no image download), no profile, no player id, no country, no level, no "last played".
- **What our game adds:** nothing. It sends no name, never reads or stores a name: **names are not saved to any file, not logged and not kept after the screen closes** (the cache holds them in memory only, and is dropped with the process).
- **No chat, no messages, no friend request, no invite, no share, no report button, no link to a profile or a web page** (the platform has its own tools for those; the game does not duplicate them). The collection is **public (all players)** only; the friends-only (social) list is not used.
- **Optional, and only on a tap:** the screen is reached only by the player's tap, the sign-in is a button on it, and a signed-out player sees no names at all (the Signed-out state loads nothing).
- **The 13+ audience (D13).** The game declares 13 and older. Other players' display names are text written by strangers; Play Games moderates names itself, and our screen adds no text input and no free text of its own. **The designer has not verified** whether Google Play's user-generated-content policy asks for more when an app shows other players' Play Games names (for example a way to report a name). The Board checks this before the release (step P11, decision D23). **If D13 is not approved** (children under 13 in the audience, 6.9) the Families policy applies and this screen, with the whole leaderboard, is **not designed for that release**: it would be hidden until re-checked.
- **The privacy policy** (6.11) gets one more sentence (the 6.11 bullet): the game shows the display names and scores of other Play Games players, loaded from Google when the player opens the ranking.
- **Cheating** is as D18: a forged score on a rooted phone can be on the list; the Play Console can remove an entry.

#### 5.8.10 Look and feel

*(Style and Medals: replaced by `phase3-revamp/phase3-design.md` 7 and 10, Board 2026-12-19; the token rule, the motion, sound, one-thumb and focus rules stay.)*

- **Style.** The game's own: the cream panel with the navy border (`CREAM`, `NAVY`, `BORDER`, `RADIUS_L`), the soft shadow, Baloo 2 type (SOU-269; was Fredoka) with the tokens `FONT_TITLE`, `FONT_BODY` (names, ranks, values, button labels) and `FONT_CAPTION` (caption line, a shrunk value). Gold (`GOLD`, `GOLD_LIGHT`) marks the player and the selected tab or chip. **No colour, size or font is written into the screen** except through `UiTokens` (the rule of the tokens file; AC-73). Reuse `SecondaryButton`, `PrimaryButton`, `ModalPanel`, `SegmentedControl`-style tabs, the message toast of 4.4 and `UiMotion` buttons.
- **Medals.** Rank 1 to 3: a round disc with a thick navy outline, `GOLD`, a light grey and `WOOD_LIGHT`, the number in navy. Three small art pieces (13.1 item 12); everything else is built from the tokens.
- **Motion.** Rows fade in over 0.15 s, the first 8 staggered by 0.03 s; the skeleton pulses softly (alpha 0.4 to 0.7 over 1.2 s). **Reduce Motion:** no stagger and a still skeleton; the fade stays (a plain fade is allowed by every Reduce Motion rule in this file).
- **Sound and haptics.** The tabs, chips, Back, Sign in and Try again use the existing button cue (`ui_tap`) as every button. Loading and the list make no sound and no haptic. No new audio file.
- **One thumb.** The list scrolls with one finger vertically; every other control is a tap in the lower third. Landscape does not exist (portrait only). Keyboard and gamepad: focus starts on the selected board tab; left and right move over tabs and chips; up and down scroll the list when it has focus; the focus order is Sign in or Try again (when drawn), chips, tabs, Back.
- **The text sizes are not a promise of fit:** `ui-designer` checks a long name, a nine-digit value and a six-digit rank at the three screen sizes (AC-64).

#### 5.8.11 Texts (English only)

| Place | Text |
| --- | --- |
| Title | Ranking |
| Board tabs | Best score, Total stars |
| Window chips | All time, This week, Today |
| Caption (Best score, Total stars) | Best endless score, Stars from all levels |
| Own row name | You |
| A row with no name | Player |
| An entry with no score | – (a dash) in rank and value |
| Empty | No scores yet / Be the first! |
| Signed out | Sign in with Google Play Games to see the ranking. / Signing in is optional. |
| Sign in button | Sign in (pending: Signing in…) |
| Offline | No connection |
| Error | Can't load the ranking |
| Try again button | Try again |
| Stale caption | Not up to date |
| Debug chip | Test data |
| Toasts | Not signed in, No connection (5.5) |
| Back | Back |

#### 5.8.12 Android Back and focus

| Where | Back does |
| --- | --- |
| Ranking screen, any state | Returns to the menu (one step). A pending request or sign-in is not cancelled (an answer is cached, 5.8.7; a sign-in's result is saved, 5.8.8) but shows nothing on the menu |
| The menu | As before |

The menu regains its focus on the cup button. The screen writes no log line and no save.

#### 5.8.13 Where the rest of the amendment is

Acceptance criteria: **M4-AC-61 to M4-AC-78** (section 12). Tunables: the keys of section 9 (`rank_top_rows`, `rank_cache_s`, `rank_load_timeout_s`, `rank_windows_enabled`, `lb_submit_every_game`). Art and UI items: 13.1 item 12 and 13.2 items 13 and 14. Tasks: **M4-R1 to M4-R5** and the amended M4-C3, M4-Q1, M4-Q2 (section 14). Decisions: **D14 amended, D21 to D24**, and step **P11** (section 15). Open questions 9 and 10 (section 16).

---

## 6. Rewarded ads

### 6.1 Rules for every placement (kept from M1 section 9, tightened)

1. An ad plays only after the player taps a button that shows the **ad icon, the word "Watch" and the reward** ("Watch: Revive", "Watch: +5 drops", "Watch: +40 coins"). **Nothing plays by itself**, not at launch, not at game over, not on a screen opening, not after a timeout. The single place in the code that starts an ad is the handler of that tap (AC-27).
2. **Declining costs nothing** and blocks nothing: not tapping, leaving the screen, or closing the ad before its end (no reward, no cap used).
3. **No ad loaded, or offline: the button is not drawn** (6.10). The game never shows a button that leads to nothing, an "ad not ready" message, a spinner or a "connect to the internet" nag.
4. **Caps** are counted per game, per attempt and per calendar day on the device, and are used up **when the reward is granted**, not when the ad starts (an ad closed early, or failing, uses nothing). A reached cap hides the button.
5. **A global cap `ads_per_day_max` = 10** rewarded ads a day across all placements. The sum of the per-placement daily caps (5 + 5 + 1 = 11) is deliberately above it, so on a very busy day the global cap decides and the last button is hidden.
6. **One interface.** All ad calls go through `AdService` (6.8). Gameplay code never calls an SDK. The day counters live in the save (8) and are read by `AdOffers` (6.8).
7. **Caps reset at local midnight** by comparing the saved day with the device's local date. If the saved day is in the future (the clock was set back), the counters reset too. A player can change the device clock to reset the caps; accepted, the rewards are small (decision D11).

### 6.2 The placement map after M4

| Placement id | Reward | Where the button is | Per game / attempt | Per day | Decision |
| --- | --- | --- | --- | --- | --- |
| `revive` | Remove the pieces over the line and the 5 smallest others; resume (6.4, 6.5) | Endless Game Over: its own row above Play again. Level fail overlay, cause "Pile too high": its own row above Try again | 1 per game, 1 per attempt | **5**, shared by endless and levels | **Kept** (M1 9) |
| `extra_drops` | +5 drops (6.6) | Level fail overlay, cause "Out of drops": its own row above Try again | 1 per attempt | **5** | **New** (M3 12.4 hook) |
| `chest` | **40 coins** (6.7) | A strip at the top of the **Shop** | n/a | **1** | **Kept, changed** (M1 9: 100 coins and a power-up) |
| Extra moves / Skip tokens | | | | | **Cut** |
| Free power-up | | | | | **Cut** |
| Double coins | | | | | **Cut** |

**Cut, with reasons (decision D8).**
- **Extra moves / Skip tokens.** A Skip swaps the waiting piece for the next one. M2 (3.1) cut it as a free re-roll the Board had refused in M1 (open question 20: waiting must never make the game easier), and it works against the drop budget of M3. In levels, the +5 drops is the honest "extra moves".
- **Free power-up.** A second way to get power-ups for no coins weakens the Shop (M2 section 2.6 prices them against income) and doubles the ad entry points. The chest and the revive cover the player who wants help.
- **Double coins.** It multiplies the main coin source: a typical game pays 38, so doubling it five times a day adds 190 coins, which is more than the 116 coins a casual player earns in a whole day of play (7.3). It makes ads the best coin source, which is "ads as a coin farm". If the Board wants it back, the alternative is in 7.4 (a daily cap of bonus coins).

### 6.3 The look of an ad button, and keeping a stray tap away

*(The plate and size: replaced by `phase4-revamp/phase4-screens.md` 1.2 (`watch_plate` 856 x 136), Board 2026-12-19; the gap, arm delay and late-show rules stay.)*

- A **glass button in the gold outline** with the ad icon (a small film-frame with a play triangle), the word "Watch" and the reward in one line. It is **never larger than the secondary buttons** (at least 136 px tall, not the primary size) and never the colour of the primary gold button, so Play again and Try again stay the headline.
- **Gap.** At least **48 px** between an ad row and the primary button below it, at every screen size (the rule M3 uses for Levels and Play).
- **Arm delay.** The button is drawn **dimmed and not tappable** for `ad_button_arm_delay_s` = 0.8 s after its screen is fully shown, then lights up. Reason: at the moment of a loss the player is tapping fast to drop pieces; the first taps after the overlay appears must not start an ad. The delay is counted from the end of the overlay's entry animation.
- **Late show.** A button whose ad becomes available after the screen opened is drawn only if that happens within `ad_late_show_s` = 3.0 s of the screen being fully shown; after that it stays hidden for the life of the screen, so a button never appears under a thumb that is already resting there. A button that was drawn and whose ad then disappears (expired) is dimmed and disabled, never removed under the finger.
- The rows around it (Play again, Home, Shop; Try again, Levels, Home, Shop) **keep their place** whether or not the ad row is drawn (M2 8.6, M3 7.6). The ad row's space is simply empty when the row is not drawn.

### 6.4 Revive in the endless game

**When it is offered.** On the endless **Game Over** screen, only when the game was lost to the loss rule (M1 section 5, the only way the endless game ends), the caps allow it (1 per game, 5 per day for `revive`, 10 for all) and an ad is loaded. It is in its own row above Play again; the button reads "Watch: Revive".

**What it does (exact).**
1. The player taps, the ad plays. While the ad runs the game and the screen are frozen and the audio buses are muted (6.8).
2. **If the reward is granted:** the Game Over screen closes (0.2 s) and the pieces **float back up** (`revive_unsink_s` = 0.4) to where they were. The pool is exactly the pool at the moment of the loss.
3. Then the pieces to remove pop one after another, `revive_pop_stagger_s` = 0.05 apart, with the Pop effect (shrink 0.08 s, bubble ring, `drop_swap` once and the `revive` cue): **every piece whose top is over the limit line** (the line at that moment, so the tide's position counts) **plus the `revive_extra_pieces` = 5 smallest remaining creatures** (smallest size first; equal sizes: the one lowest in the pool first; if fewer than 5 remain, all of them; specials are removed only if they are over the line). No score, no coins, no book count, no merge, no combo.
4. `revive_resume_delay_s` = 0.8 after the first pop, **play resumes**: the **loss timer is reset to 0**, the drop cooldown is reset (the waiting piece appears), the wave meter, the held power-ups, the Next piece and the best score are as they were, the combo is cleared. Haptic `haptic_revive_ms` = 60 at the first pop.
5. **If the ad is closed before the reward or fails:** nothing changes; the Game Over screen is still there with the button still there (no cap used, no second arm delay).
6. **A killed app during the ad** loses the game as any killed game (M1: no saved game) and uses no cap.

**Coins, score and the best score after a revive (so nothing is paid twice).**
- At the first Game Over the coins of the game were added (M2 2.3) and the best score saved. **The game is not logged yet when a Revive row is drawn** (the log rule below). If the game is revived, the game **continues as one game**: its final Game Over pays the formula of M2 2.1 on the **final** score and the final largest creature **minus the coins already paid for this game**, never below 0. The Game Over screen then counts up **that difference** ("+8"), which is what the balance really rose by, with the new total under it. The first Game Over's count-up is not shown again.
- The best score is the larger of the two moments, as always. The leaderboard submission is made at the **final** end (5.2).
- **The log rule (one rule, used in 5.2, 6.5, 6.6, 10, AC-35 and AC-60).** A game or attempt gets **exactly one** playtest log line, written once and never rewritten. If **no** Revive row (or, in a level, no Revive or +5 drops row) is drawn on the end screen, the line is written at that end, as before. If such a row **is** drawn, the line is written **when the player leaves the end screen** (Play again, Home, Back, Try again, Map). If the player instead takes the reward and play resumes, nothing is written at that moment: the same rule applies again at the game's **final** end, and that one line has `revives` = 1 (and `extra_drops` = 1 for a +5 drops). A game with a Revive row where the player does nothing and the app is killed has **no line** (accepted: the log is a test aid, and the best score and coins are saved at the first Game Over as always). Going to the background does **not** write the line (the player may come back and tap the row); only the leaderboard submission of 5.2 is made on going to the background, because it only ever rises.

**Limits (the numbers).** `revive_per_game` = 1, `revive_per_day` = 5 (endless and levels together), `revive_extra_pieces` = 5, `revive_unsink_s` = 0.4, `revive_pop_stagger_s` = 0.05, `revive_resume_delay_s` = 0.8, `haptic_revive_ms` = 60.

**Why this much and no more.** The removal makes the pile legal and gives a little room (6 or more pieces gone), so a player gets about 30 to 60 more seconds, not a new game: the effect is a **second chance, not a score boost**. Added coins from the extra minute are about 5 to 10 (7.2), so it cannot be farmed.

### 6.5 Revive in levels

- **When.** On the level **fail overlay**, only for the cause **"Pile too high"**, at most once per attempt, within the daily caps. Its own row above **Try again**, "Watch: Revive".
- **Effect.** The same as 6.4 steps 2 to 4 (the overlay closes, pieces float back, the over-the-line pieces and the 5 smallest pop, the loss timer resets). The level continues: the goal progress, the score, the seed stream (the next piece is the next in the same order), the drops used and the drops left are as they were. **Active events are cancelled and the scheduler starts its interval again after `event_gap_s`** (the rule the blue whale uses, M3 4.5); a gust or a shark visit that was pending is not carried over. If the loss happened during the end window (M3 2.3), the end window starts again at its full `level_end_window_s` = 3.0.
- **No coins from a revive.** Levels pay first-time rewards only (M3 2.6): a clear after a revive pays what any first clear pays, nothing more.
- **Stars (decision D10).** A revived attempt cannot earn **★ No power-ups** (a revive is help, like the free assist Pop of M3 2.5, which already counts). **★ Calm water** is not earned either (the warning started before the fail). The ★ Clear is earned if the level is won. Neither star condition's text on the start card changes; the overlay shows the unearned slots as it already does.
- **The fail counter** (`f_<id>`, M3 9.2, for the assist) goes up **once per attempt**, at the first fail as M3 says. A revived attempt that fails again adds nothing. A revived attempt that wins clears it (M3 rule).
- If the Revive ad is closed early or fails: the fail overlay is unchanged.
- **Log.** The attempt is logged by the one rule of 6.4: when the fail overlay draws a Revive or +5 drops row, its line is written when the player leaves the overlay (Try again, Map), or at the final end of the revived attempt.

### 6.6 +5 drops on "Out of drops"

- **When.** On the level fail overlay, cause **"Out of drops"**, at most once per attempt, within the daily caps (`extra_drops_per_day` = 5). Its own row above Try again, "Watch: +5 drops". Offered however far the goal is; the overlay already shows the progress ("Score 410 / 460") so the choice is informed.
- **Effect.** The overlay fades out (0.3 s) and the level goes on with the pool exactly as it was: `drops_max` is raised by `extra_drops_amount` = 5 for this attempt, the goal pill's drops number shows 5 (amber and pulsing, as at 5 left, M3 2.3), the next waiting piece appears (the next piece of the seeded stream), and when the five drops are used the end window of M3 2.3 runs again. A Survive level cannot fail this way, so it never offers it.
- It counts as help for **★ No power-ups** (D10) and does not touch ★ Calm water. An attempt may use one revive **and** one +5 drops.
- Closed early or failed: the overlay is unchanged.

### 6.7 Daily chest

*(The strip's place "under the header": replaced by `phase3-revamp/phase3-design.md` 6.1 and 6.3 (its slot directly above the cards), Board 2026-12-19; the reward, the draw rule and the cards never moving stay.)*

- **What.** A strip at the top of the **Shop** screen (952 × 150 px, under the header, the three power-up cards below it; the Shop opens from the menu and from the Game Over and level fail overlays, so the chest is reachable at the "I have coins" moment). The strip shows a chest picture, "Daily chest" and the button "Watch: +40 coins".
- **Reward.** **`chest_coins` = 40**, once per local day (`chest_per_day` = 1). One fixed number, no power-up, no randomness. The coins count up like any coin gain (M2 9.1); the balance is saved in the same write that records the day as claimed (8).
- **No free version.** The M1 plan had a smaller no-ad chest ("30 free coins", open question 8). It is **not** built: a free daily gift is a login reward, which the Board's rule for M2 and M3 (12.1: "no login reward") refuses. A player who never watches an ad gets no daily coins and loses nothing else.
- **The strip is drawn only when** the chest is unclaimed today, an ad is loaded and the global cap is not reached. Once claimed it is not drawn at all (no "come back tomorrow" text, no countdown). The three cards keep their place (the strip is above them in a band that is empty otherwise; `ui-designer` fixes the spacing at the three screen sizes).
- A **gold dot** on the menu's Shop button while the strip would be drawn. It needs the ad to be loaded, so a player without a connection sees no dot.
- 40 equals `daily_clear_coins` (the daily challenge) so the two daily rewards are the same size.

### 6.8 The ad-service interface

`scripts/common/ad_service.gd` is rewritten (the M1 stub has only `is_ad_available()`, which stays as an alias for "any placement"). Gameplay and UI never call an SDK.

```
class_name AdService
signal availability_changed(placement: String)
signal reward_earned(placement: String)
signal ad_closed(placement: String, rewarded: bool)
signal ad_failed(placement: String, reason: String)
func start() -> void                              # after consent (6.9)
func is_ad_available(placement: String = "") -> bool   # a rewarded ad is loaded; "" = any
func show_rewarded(placement: String) -> void     # only from a button handler
func privacy_options_required() -> bool           # the UMP "Privacy options" entry is needed (6.9)
func show_privacy_options() -> void
```

- **`AdOffers`** (new, `scripts/common/ad_offers.gd`) is the one place the UI asks "may I draw this button?" and "start it": `can_offer(placement, context)` is true only when the service has an ad loaded **and** the caps of 6.1 allow it **and** the context rules hold (cause of the fail, once per game or attempt). `watch(placement)` calls `show_rewarded`. On `reward_earned` it writes the counters (8) and returns the reward to the caller; the screens never touch the SDK or the counters directly.
- **Placements** are the strings `revive`, `extra_drops`, `chest`. The service maps each to an ad unit id from `data/ad_config.json` (public ids, values from the Board's step P2).
- **Three implementations, chosen by one factory:**
  - **`AdServiceAdMob`**: release builds on Android where the plugin is present (added by M4-B2, after Board approval). Real unit ids. In **debug** Android builds with the plugin present, Google's **test** unit ids are used, never the real ones.
  - **`AdServiceDebugStub`**: **debug builds only** (desktop and Android without the plugin). The developer section of Settings sets its mode: *Available* (shows a full-screen "Test ad" panel with a 3 s countdown and a Close button; the reward is granted at the end), *Unavailable* (the default of the stub is Unavailable so a plain debug run shows no button), *Closed early* (closing before the end: no reward), *Error*.
  - **`AdServiceNone`**: any other build (desktop release, a release without the plugin): never available.
  A release build **never** contains or uses the debug stub's fake ads (AC-26).
- **Audio during an ad.** The music and SFX buses are muted from the moment `show_rewarded` is called and restored when `ad_closed` or `ad_failed` arrives (the SDK also takes audio focus). A level's clock, the tide and all timers are already frozen on the overlays; nothing else runs.
- **Waiting for the SDK.** If, after the tap, the SDK has not opened the ad within `ad_show_timeout_s` = 8, the attempt is treated as failed (the button is re-enabled, nothing is used, no message).
- **Preloading.** The adapter loads the next ad when the service starts and again after each ad closes or a load fails, with the backoff `ad_reload_backoff_s` = [15, 30, 60] s (then 60 s). It never shows anything. Loading uses the network in the background; it is the one network use of the game besides the leaderboard.

**Built (M4-B2 part 1, SOU-265, 2026-12-24), test mode only.** `AdServiceAdMob` (`scripts/common/ad_service_admob.gd`) over the Poing Studios AdMob plugin v5.1.0 (Board: "Được, tải và gắn", D16), reduced and with its automatic download removed (`addons/admob/LOCAL_CHANGES.md`). Differences from the text above, all within it:
- The factory: a **debug** Android build with the plugin's singletons (`PoingGodotAdMob`, `PoingGodotAdMobRewardedAd`) gets `AdServiceAdMob` with Google's public test unit ids; a **release** build gets it only when all three real ids are in `data/ad_config.json` (none are, so a release has `AdServiceNone`); desktop debug keeps `AdServiceDebugStub`. The plugin's own editor mock is removed and never used.
- On Android debug builds the developer section of Settings has a switch **Google test ads** (default) / **Simulated** (the stub), and one line with the service in use and each placement's state.
- Nothing calls `start()` yet (it waits for consent, 6.9, part 2), so the first `AdService.shared()` starts the service: the Settings screen is built at boot and asks for it, so the ads preload at launch.
- After an ad **closes or fails to show**, the next one loads at once; the backoff applies to failed loads. A loaded ad older than one hour (Google's limit) is thrown away and loaded again. Each ad object is destroyed after use; late or repeated SDK callbacks are ignored, so nothing is paid twice.
- Debug builds log every step with the prefix `[ads]`.

### 6.9 Consent (UMP / GDPR) and child-directed settings

**Facts below are written from the designer's knowledge of the Google AdMob and User Messaging Platform (UMP) SDKs and were not re-checked online in this Task (the web search was not available). Task M4-B2 must check each against the current official documentation before it ships and report any difference to the Board.**

- **Consent flow.** At every app start, before the first ad request, the adapter asks the UMP SDK for the consent information. **If and only if UMP says a form is required** (players in the EEA, the UK and other regions where the law requires it, and US states with their own rules, as configured by the Board in AdMob), the UMP form is shown **once, before the menu appears**, and its result is stored by the SDK. Elsewhere nothing is shown. No ad is requested until consent for ads can be obtained (`canRequestAds`). A player who refuses still plays the whole game; the ad buttons are simply not drawn (6.10). This is the one place the game shows a dialog that is not a response to a tap, and the law, not the design, requires it (decision D12). The alternative, showing the form only when the player first taps a Watch button, is impossible because no ad could then be loaded in advance and so no button would ever be drawn for those players.
- **Privacy options.** When UMP reports that a privacy options entry is required, Settings shows a **Privacy options** button that reopens the form (so the player can change the choice). Otherwise the button is not drawn.
- **Child-directed and age settings (decision D13).** Recommended: the Play Console target audience is **13 and older (teens and adults)**, not children. Then: `tag_for_child_directed_treatment` = unspecified/false; `tag_for_under_age_of_consent` = false; **`max_ad_content_rating` = G** (the strictest rating that still fills, the right setting for a game with cute sea creatures); no personalised-ads override beyond what UMP and the player choose. The game must also send no personal data of its own (it has none: no account, no analytics SDK).
  **This changes the vision.** `docs/vision.md` (Target player) says "Age range: all ages". A 13+ declaration is narrower than that line, so D13 is also a decision to edit it (task M4-03 changes that line to "13 and older; the content is cute sea creatures with no violence, text or chat", only if D13 is approved). If the Board does not approve D13, the line stays and the release becomes the child-directed one below.
  **The risk that stays.** Declaring 13+ does not by itself settle how Google Play judges the app. Play can still decide that cute sea-creature art is **"appealing to children"** whatever audience is declared, and then asks for the Families-policy checks (a child-directed ad configuration, certified ad SDKs, the Families questionnaire, possible rejection of the listing or an update). The designer cannot rule this out. It is a store review outcome, only known at the first submission (P9). The plan is: declare 13+, and if Play pushes back, go to the Board with the reviewer's message before any change of art or audience.
  If the Board wants children under 13 in the target audience, the Families policy applies: the app is treated as child-directed, only **Google-certified ad SDKs** with child-directed treatment may be used, personalised ads are off, and Play Games sign-in and the other features must be re-checked against that policy. The designer expects the revenue to fall and the review to be stricter. That is a different release with its own Task and is not designed here.
- **Where the settings live.** `data/ad_config.json` (the three unit ids, the test unit ids, `max_ad_content_rating`, the two tags). The AdMob app id goes where the plugin needs it (the Android manifest, by M4-B2); it is a public identifier, not a secret.

**Built in part (M4-B2 part 1, SOU-265, 2026-12-24).** `data/ad_config.json` exists: `placements.<id>.test_unit_id` = Google's rewarded test unit `ca-app-pub-3940256099942544/5224354917` for all three, `placements.<id>.unit_id` empty, `max_ad_content_rating` "G", `tag_for_child_directed_treatment` false, `tag_for_under_age_of_consent` false (D13). The adapter sets this request configuration once the SDK reports it is initialised and before the first ad request. The app id is Google's sample app id `ca-app-pub-3940256099942544~3347511713` in `project.godot` (`admob/general/android/app_id`), which the plugin writes into the manifest. **Not built yet** (part 2): the UMP consent flow and the Privacy options entry (`privacy_options_required()` stays false), the real unit ids and the real app id, and the check of the facts above against Google's current documentation.

### 6.10 What happens with no ad, no connection, a refused consent

| Situation | What the player sees |
| --- | --- |
| No ad loaded (not yet loaded, no fill) | The button is **not drawn** (or, within `ad_late_show_s`, drawn when it loads, 6.3). Nothing else changes. |
| Offline | The same: nothing is loaded, so no button. No message. |
| Consent refused or not obtainable | The same. |
| Daily or per-game cap reached | The same. |
| Debug stub set to *Unavailable* | The same. |
| The player closes the ad early | Back on the same screen, the button still there, no reward, nothing used. |
| The ad errors after the tap | Back on the same screen, nothing used, no message. |
| The reward is granted, then the app is killed before it is applied | The counter was written at the grant; a revive or +5 drops is lost with the game (no saved game); the chest coins are in the same write as the claim (never lost). |

### 6.11 Privacy policy: what it must say

The Board publishes the policy (decision P7); the designer supplies the facts, **not legal advice**, and a lawyer or the Board checks the wording.

- **The game itself:** no account, no analytics, no personal data collected by us. The save (coins, progress, aquarium, settings) is on the device only.
- **Advertising (AdMob):** the game shows rewarded ads through Google AdMob. Google may use the advertising ID, IP address and device and app information to serve and measure ads, and personalised ads depend on the player's consent where the law requires it. A link to how to change the choice (the in-game Privacy options button, and the device's ad settings).
- **Google Play Games (only after the player signs in):** the player's Play Games profile (player id, display name), the submitted scores and their rank are processed by Google; data is deleted from the Play Games settings; nothing is shared with others except the leaderboard entries. **[Added 2026-12-09, 5.8.9]** The game's ranking screen shows the display names, ranks and scores of other Play Games players, loaded from Google when the signed-in player opens it; the game does not save or send those names anywhere, and shows no pictures or profiles.
- **Children:** the audience statement chosen in D13.
- **Contact:** an address the Board chooses. **Where:** a public page; its URL is used in the Play Console, the store listing and the Settings button "Privacy policy" (opens the system browser; hidden while `data/ad_config.json` has no URL).
- The Play Console **Data safety** form must match (advertising ID, the data shared with Google AdMob, optional account data for Play Games); the app also declares that it **contains ads**.

---

## 7. Economy check

### 7.1 Income, from M2 2.2, M2 2.6 and M3 2.6

| Source | Coins | How often |
| --- | --- | --- |
| Typical endless game (about 3.5 min) | 38 | each game |
| Short endless game | 7 | each game |
| Great endless game | 167 | rare |
| Ocean Book | 328 in all | once |
| The climb (clears, stars, tiers) | 1,685 in all | once, over weeks |
| Daily challenge (M3 12.1) | 40 | once a day, after level 3-2 |
| **Daily chest (new)** | **40** | once a day, with an ad |

Spending that exists: power-ups (Pop 90, Shrink 60, Wave 45, held at most 3 each, a refill cost of 585 for all nine) and now the aquarium (2,800 for everything).

### 7.2 What ads can add per day (the cap on the farm)

| Ad | Coins | At most per day |
| --- | --- | --- |
| Chest | 40 | 1 → **40** |
| Revive (endless): the extra 30 to 60 seconds of play add about 5 to 10 coins by the M2 formula | about 7 | 5 → about **35** (the extra minute of a game, upper bound) |
| Revive and +5 drops in levels | 0 (first-time rewards only) | 0 |
| **Ceiling from ads** | | **about 75 coins a day, about two typical games** |

For comparison, a regular player of 4 typical games plus the daily challenge earns 4 × 38 + 40 = 192 a day. The ads can lift that by up to 40% only if the player watches the maximum on every one of the 10 allowed ads, and the figure is a ceiling, not an expectation. No ad reward is larger than 40 coins. **No coin loop:** the revive costs the player nothing in coins and earns 5 to 10; the chest is capped at one a day.

### 7.3 The aquarium against income

| Player | Coins a day (no ads) | Cheap items (25 to 60) | Mid items (80 to 150) | Landmarks (220 to 450) | The whole catalogue (2,800) |
| --- | --- | --- | --- | --- | --- |
| Casual: 2 typical games and the daily challenge | 116 | in the first 1 to 2 games | about 1 day | 2 to 4 days | 24 days of **all** income; about 40 days when 40% goes to power-ups |
| Regular: 4 typical games and the daily challenge | 192 | in the first 1 to 2 games | under a day | about 1 to 2 days | 15 days of all income; about 25 days with power-ups |
| Short games only (7 coins a game, 4 games, no climb) | 28 | 1 to 2 days | 3 to 5 days | 8 to 16 days | not within 3 months |

One-time money before the player even buys: the Ocean Book (up to 328) and the climb (1,685) add **2,013**, which is **72% of the whole catalogue**. So the aquarium is a long-run goal for the player who finishes the climb, the place their climb coins go once the power-ups are stocked (the cap is 3 of each), and it is never needed to play. The first purchase (a 25 to 40 coin item) is reachable in the first one or two games because the Ocean Book pays 2 + 3 + 5 + 8 + 12 coins for the first five creatures.

- **Does it starve the power-ups?** Power-ups are consumed and have a cap of 9 held (585 coins); the aquarium is finite. A player who spends on the tank buys fewer power-ups; that is their choice, and the Shop's prices did not change. Pop at 90 coins is still 2.4 typical games.
- **Landmark prices.** Coral castle 450 = 5 Pops: the most expensive single piece is the goal of a week of play, not a day.
- **Review after the phone test.** If the Board's playtest shows items bought in the first session beyond 3, raise the cheap tier; if the aquarium is finished in under 3 weeks by the regular player, raise the landmarks or add a set (a data Task).

### 7.4 Alternative the Board may pick instead of cutting Double coins

If Double coins is wanted (D8): cap it by **coins, not by count**: the bonus is the game's coins, at most `double_coins_max_bonus` = 40, once a game, at most 2 a day, on the Game Over screen after the count-up. The ceiling from ads becomes about 75 + 80 = 155 a day, which is about 80% of a regular player's play income of 192. Ads would then be a second job, so the recommendation stays: **cut it**.

---

## 8. Save data

### 8.1 `progress.cfg`, version 3

`user://progress.cfg` (M2 10.1, M3 9.1) gets `version=3`. A version 1 or 2 file loads as it is: everything kept, the new sections default, the next write saves version 3. Unknown keys are kept. The write, the `.bak`, the clamping and the "bad file" rules of M2 10.1 apply unchanged.

```ini
[meta]
version=3

[aquarium]
backdrop="blue_lagoon"
own_pebbles=0         ; 0 to max_owned of the item, one key per purchasable id in data/aquarium.json
own_seagrass=0
; ... one own_<id> for every decor item
backdrop_sunset_reef=false   ; owned backdrops (blue_lagoon is always owned)
backdrop_deep_blue=false
backdrop_kelp_forest=false
placed_count=0        ; 0 to aquarium_max_placed + 6
p_1="kelp,320,1000"   ; "<id>,<x>,<y>", x and y in thousandths of the tank width and height; y is ignored for floor items
; ... p_2 ... p_n; the order is the draw order among equals
trophy_seen=0         ; bit mask 0 to 63: trophy n (bit n-1) has been auto-placed once, 2.5
tab=0                 ; last tab, not required

[ads]
day="2026-12-07"      ; the local date the counters below belong to
total=0               ; rewarded ads granted on that day, 0 to ads_per_day_max
revive=0              ; granted on that day
extra_drops=0
chest=0               ; 0 or 1
lifetime=0            ; all rewarded ads ever granted, for the log and stats

[leaderboard]
opted_in=false
submitted_best=0      ; the last best score the service accepted
submitted_stars=0     ; the last star total the service accepted
```

- **Trophies** are not stored as owned; they are derived from `[climb] tiers_paid` (2.5). A trophy placed in the tank is in `p_n` like any item, with its id (`trophy_1` to `trophy_6`).
- `settings.cfg` gets one key, `leaderboard_enabled=true` (the Settings switch of 5.3). It is **not** in `progress.cfg` so "Reset progress" does not touch it.
- **Counts are clamped** on load: `own_<id>` to 0 to the item's max, `total` to 0 to `ads_per_day_max`, `chest` to 0 or 1, `submitted_*` to 0 to 2,147,483,647. A `p_n` with an unknown id, an id not owned (and not a trophy that is owned), or a bad format is **dropped silently**; positions are clamped inside the tank; more than `aquarium_max_placed` purchased items keep the first 16.
- **Writes** (each one synchronous save as before): a purchase (coins and `own_<id>` and the placement in one write), a placement, a put away, the end of a drag, a backdrop change, the aquarium closing, a granted ad reward (the counters, and for the chest the coins in the same write), an accepted leaderboard submission, the opt-in.
- **Reset.** "Reset best score" touches none of this. The developer "Reset progress" deletes the file and its `.bak` (everything above, including the ad counters and `opted_in`). New developer buttons (debug builds only, with the others of M2 10.3 and M3 9.3): **Own all decor**, **Grant all trophies** (sets `tiers_paid` to 63), **Ad mode** (the stub of 6.8), **Reset ad counters** (`[ads]`), **Leaderboard mode** (the stub of 5.6).
- **The ranking screen (5.8) adds no save data.** Its cache (5.8.7) is in memory only; the selected board and window are not saved; no name is saved. Viewing the ranking never writes `progress.cfg` or `settings.cfg` (AC-76); only a successful sign-in writes `opted_in`, as before.
- Nothing in this file is sent anywhere.

---

## 9. Tunables

New keys in `data/balance.json` (groups `aquarium`, `ads`, `leaderboard`, plus one key in `haptics`) and one new file, `data/aquarium.json`, added by task M4-02 (this Task does not touch the data). Prices and the catalogue are in the new file; everything else is in `balance.json`. Lengths in percent of the tank, times in seconds.

| Group | Key | Start | Reason |
| --- | --- | --- | --- |
| `aquarium` | `aquarium_max_placed` | 16 | 2.2 |
| `aquarium` | `aquarium_resident_scale` | 0.6 | 2.3: the blue whale is about a third of the tank wide |
| `aquarium` | `aquarium_swim_speed` | 5 | 2.3 |
| `aquarium` | `aquarium_swim_big_factor` | 0.6 | 2.3: sizes 9 to 11 swim slower |
| `aquarium` | `aquarium_lane_top` / `aquarium_lane_bottom` | 12 / 78 | 2.3 |
| `aquarium` | `aquarium_bob_amplitude` / `aquarium_bob_period_s` | 2 / 4 | 2.3 |
| `ads` | `ads_per_day_max` | 10 | M1 9; the global cap |
| `ads` | `revive_per_game` | 1 | 6.4 |
| `ads` | `revive_per_day` | 5 | 6.2 |
| `ads` | `revive_extra_pieces` | 5 | M1 9; 6.4 |
| `ads` | `revive_unsink_s` / `revive_pop_stagger_s` / `revive_resume_delay_s` | 0.4 / 0.05 / 0.8 | 6.4 |
| `ads` | `extra_drops_amount` | 5 | 6.6 |
| `ads` | `extra_drops_per_attempt` / `extra_drops_per_day` | 1 / 5 | 6.2 |
| `ads` | `chest_coins` / `chest_per_day` | 40 / 1 | 6.7; 7.2 |
| `ads` | `ad_button_arm_delay_s` | 0.8 | 6.3 |
| `ads` | `ad_late_show_s` | 3.0 | 6.3 |
| `ads` | `ad_show_timeout_s` | 8 | 6.8 |
| `ads` | `ad_reload_backoff_s` | [15, 30, 60] | 6.8 |
| `leaderboard` | `lb_min_submit_score` | 1 | 5.2 |
| `leaderboard` | `lb_submit_cooldown_s` | 5 | 5.2 |
| `leaderboard` | `lb_submit_every_game` | 1 | 5.8.4, D22: 1 = every final endless score is submitted (the windows need it); 0 = the 5.2 rule (records only) |
| `leaderboard` | `rank_windows_enabled` | 1 | 5.8.4, D22: 1 = the This week and Today chips on the Best score tab; 0 = All time only |
| `leaderboard` | `rank_top_rows` | 20 | 5.8.5: rows loaded and shown, one request, within the plugin's page |
| `leaderboard` | `rank_cache_s` | 120 | 5.8.7: a list younger than this is shown with no request |
| `leaderboard` | `rank_load_timeout_s` | 8 | 5.8.7: no answer by then is an error |
| `haptics` | `haptic_revive_ms` | 60 | Between the powerup (30) and the whale (120) |

The five `leaderboard` keys added by the 2026-12-09 amendment (`lb_submit_every_game`, `rank_windows_enabled`, `rank_top_rows`, `rank_cache_s`, `rank_load_timeout_s`) are added to `data/balance.json` by task M4-R2 (section 14), not by this Task.

`data/aquarium.json` holds, for each item: `id`, `name`, `kind` (`floor`, `water`, `backdrop`), `group` (the tab), `price`, `max_owned`, `width` (percent of the tank) and `art` (a path). The 15 decor items, the 3 paid backdrops, the default backdrop and the 6 trophies (price 0, `trophy` true, `tier` 1 to 6) of 2.4 are its first content. **UI constants that are not in the data** (feel only, as M3 does): the drag lift (60 px) and scale (1.08), the slide (0.2 s), the pop (0.25 s), the put-away shrink (0.15 s), the backdrop cross-fade (0.3 s), the toast timing (4.4).

---

## 10. Playtest log additions

**When a line is written (one rule, defined in 6.4):** exactly one line per game or attempt, never rewritten. With no Revive or +5 drops row on the end screen it is written at the end. With such a row it is written when the player leaves the end screen, or, if a reward was taken, at the final end of the revived game. Backgrounding writes nothing.

Append these columns **after the existing ones** (older files simply have fewer): `revives` (revives used in the game, 0 or 1; for a level line 0 or 1), `extra_drops` (0 or 1, level lines only), `ad_offers` (times an ad button was drawn in the run of this game or attempt), `ad_taps` (taps on an ad button), `ad_rewards` (rewards granted). The aquarium and the leaderboard are on the menu, not in a game, so they add no columns and no lines. Nothing else is logged, and there is no analytics SDK. The Board reads `ad_offers` against `ad_taps` after the phone test to learn whether the buttons are seen and chosen.

---

## 11. Feel and sound

### 11.1 Feedback

*(Phase 4 Track B, Board 2026-12-19: the look of the revive's return and its pops is respecified in `phase4-revamp/phase4-effects.md` part 9; every number, cue and timing here stays.)*

| Event | Feedback |
| --- | --- |
| **Place or buy** | The item pops in at its place (scale 0 to 1.15 to 1 over 0.25 s) with 6 bubbles; cue `decor_place`. On a buy: the coin pill counts down in 0.3 s and `coin` plays at pitch 1.25 (the Shop's purchase), no haptic. |
| **Pick up** | The item lifts (1.08 times, a soft shadow) as it is touched. No sound. |
| **Drop a dragged item** | A squash (`land_squash`) at its new place; cue `decor_place` at pitch 0.9. |
| **Put away** | The item shrinks over 0.15 s with a small bubble ring; cue `drop_swap` at pitch 1.1. |
| **Backdrop change** | A 0.3 s cross-fade; cue `ui_tap`. |
| **Trophy on the win overlay** | The Trophy row slides in with the tier row; the existing cues of M3 8.1. |
| **Tap a resident** | Squash and 4 bubbles; `ui_tap` at pitch 1.0 + size × 0.04. |
| **Revive** | The pieces float back up (0.4 s); the pieces to remove pop one by one, 0.05 s apart, with the Pop effect; cue `revive` at the first pop; haptic 60 ms; play resumes 0.8 s after. |
| **+5 drops** | The overlay fades out (0.3 s); the drops number grows to 5 with the amber pulse; cue `ui_tap` at pitch 1.4. |
| **Chest** | The coin count-up of M2 9.1 (`coin` steps), the chest picture bounces once. |
| **Ad button unlocks** (after the arm delay) | The button brightens over 0.15 s. No sound. |
| **Leaderboard** | The cup opens the Ranking screen (5.8); its buttons use the existing button cue `ui_tap`; rows fade in; loading and the list are silent; the toasts of 4.4 are silent. No haptic. |

Under Reduce Motion: no pop scale (a plain fade), residents still, no bobbing, the revive's float-back is a plain 0.2 s fade.

### 11.2 Audio

**Reused, no new file:** `ui_tap` (backdrop, resident tap, +5 drops), `drop_swap` (put away, Pop effect in the revive), `coin` (purchase at pitch 1.25, chest count-up), `book_unlock` and `level_clear` (the trophy, M3 8.1).

**New, two cues**, in an M4 audio spec (task M4-04). Format, buses, loudness and voice rules follow `docs/audio/m1-audio-spec.md` to `m3-audio-spec.md`; each plays on `SFX`.

| Cue | When | Length | Peak | Voices | ElevenLabs prompt |
| --- | --- | --- | --- | --- | --- |
| `decor_place` | A decor item is placed, bought or dropped after a drag (pitch 0.9 when dropped) | 0.4 s max | −8 dBFS | 2 | `One soft bubbly plop with a tiny glassy sparkle, like setting a toy down in water. Cute and very short, no echo, no music.` |
| `revive` | The first piece pops after a revive | 1.0 s max | −5 dBFS | 1 | `A bright rising bubbly whoomp, a happy second-chance lift with a fizzy sparkle at the top. Playful and airy, no crash, no music.` |

Must clearly differ from: `decor_place` from `drop` and `ui_tap` (softer, wetter, with a sparkle); `revive` from `wave_sweep` (one rising lift, not a left-to-right fizz) and from `book_unlock` and `level_clear` (not a jingle, no notes). **Fallback if the Board cannot generate them in time** (the ElevenLabs plan named in M2 and M3 ends 2026-12-09, decision D17): `decor_place` plays `drop_swap` at pitch 1.1 and `revive` plays `wave_sweep` at pitch 0.9; the cue names and call sites stay, so the files can be swapped later with no code change. Muting during an ad (6.8) and the Music and Sound switches follow M1.

### 11.3 Haptics

`haptic_revive_ms` = 60 at the first pop of a revive. Nothing for the aquarium, the chest, the ad buttons or the leaderboard. Haptics follow the Settings switch.

---

## 12. Acceptance criteria (QA)

Numbered M4-AC-n. "Dev" means the developer section of Settings (Own all decor, Grant 500 coins, Grant all trophies, Ad mode, Reset ad counters, Leaderboard mode, Reset progress) and the data files. Values are read from the data files: a change in the file changes the behaviour with no code change.

**My Aquarium: entry and screen**
- AC-1. The menu shows the row **Shop, Book, Aquarium, Settings**, each 220 × 140 px (at least 136 px tall), gaps 24 px, centre at about 82% of the height; the focus order is Levels, Play, Shop, Book, Aquarium, Settings; nothing is under the gesture bar or the notch at 1080 × 1920, 2400 and 2640; the entry total (0.49 s) and the locks are unchanged. The Aquarium button has a gold dot while an earned trophy is unseen. **(M6: the row is Shop, Book, Aquarium, Skins, Settings, each 168 × 140 px with 28 px gaps, and the focus order is Levels, Play, Shop, Book, Aquarium, Skins, Settings, as M6-AC-1, which replaces this item's sizes, gaps and order; the Aquarium button and its dot, the 82% centre, the 136 px height, the safe areas and the unchanged entry total and locks hold as written.)**
- AC-2. Aquarium opens over the menu with no game, no clock and no log line. Back (button or Android) returns to the menu; with an item selected, the first Back deselects it. The aquarium is not reachable from Pause, Game Over or the map.
- AC-3. At 1080 × 1920, 2400 and 2640 the tank, the six tabs, the card strip and the bottom bar are all on screen with no overlap; the cards and the bar are in the lower 30%; every control is at least 96 px (tabs) or 136 px (buttons) and 48 dp.
- AC-4. Every interaction is one finger: taps, one swipe on the strip and one drag in the tank; a second finger during a drag is ignored.

**Residents**
- AC-5. A new install shows no resident. Each unlocked Ocean Book entry adds exactly one resident the next time the aquarium opens (Dev: unlock an entry through play); with 11 entries there are 11. A locked entry shows nothing in the tank.
- AC-6. Residents swim by the rule of 2.3: lane, speed (sizes 9 to 11 at 0.6 times), start x and direction depend only on the size, so two runs show the same picture; they turn at the walls over 0.4 s without flipping; the bob is 2% over 4 s; larger sizes are drawn behind smaller; they are behind the floor decor. Reduce Motion: still, no bob. A tap on a resident squashes it with 4 bubbles and `ui_tap` at pitch 1.0 + size × 0.04 and selects nothing.

**Catalogue, buying, placing, moving**
- AC-7. The data file holds the 15 decor items and 3 paid backdrops of 2.4 with their prices; the sum of price × max over the file is **2,800** (decor 2,250 + backdrops 550) (data check test); changing a price changes the card and the charge with no code change; adding an entry with art shows a new card.
- AC-8. With 100 coins, one tap on the Seagrass card (30) makes the balance 70, owned 1/3, places a seagrass in the tank, selects it, plays `decor_place` and `coin` at pitch 1.25, and the file shows the new balance, `own_seagrass=1` and the placement before the next frame. No confirm appears.
- AC-9. With 29 coins the Seagrass card is greyed with its price in the short colour; a tap shakes the card and changes nothing. With 3 of 3 copies owned the card shows a check and a tap does nothing.
- AC-10. With one Seagrass owned and not placed, a tap on its card places it free (balance unchanged) instead of buying; with all owned copies placed, the next tap buys.
- AC-11. With 16 purchased items placed, a tap on any buyable or in-storage floor or water card shakes the tank, shows "Tank is full" and spends and places nothing. Backdrops and trophies are not counted: with 16 placed and the six trophies placed, a backdrop can still be bought.
- AC-12. Dragging a placed item moves it: it is drawn 60 px above the touch point at 1.08 times while held; floor items keep y on the sand and stay inside the tank; water items stay inside the water; the place is saved when the finger lifts. With an item selected, a tap on empty tank slides it there in 0.2 s; with nothing selected, a tap on empty tank does nothing.
- AC-13. Put away removes the selected item from the tank, keeps it owned, refunds nothing and spends nothing; it can be placed again free. Done, Android Back and switching to a backdrop card deselect. The bar shows Put away and Done only while an item is selected.
- AC-14. Backdrops: Blue Lagoon is free and owned from the start; an owned backdrop becomes active at once with a 0.3 s cross-fade; an unowned one is bought with one tap (150, 150, 250) and activated; exactly one is active.
- AC-15. Overlapping items are allowed; a touch on the overlap selects the one drawn in front.

**Trophies**
- AC-16. Clearing the fifth level of a tier for the first time grants that tier's trophy in the same write that sets the `tiers_paid` bit; the trophy is owned if and only if its bit is set; the win overlay shows the Trophy row with the tier row; no new cue plays. Replays and stars grant none.
- AC-17. The first time the aquarium opens with an unseen earned trophy it is placed on the sand at a free x and `trophy_seen` is set; it can be put away and placed again free; it never counts toward the 16; the menu dot clears after that open. A save from before M4 with tiers already cleared shows those trophies on the first open.
- AC-18. A trophy card for an unearned trophy shows the silhouette, a lock and the tier name, and shakes on a tap. A placement of a trophy that is not owned (after "Clear level progress") is dropped silently on load.

**Aquarium: save, economy, isolation**
- AC-19. A version 1 or 2 `progress.cfg` loads with everything kept and the aquarium empty, with the backdrop Blue Lagoon, and the next write saves `version=3`. Owned items, placements, the backdrop and `trophy_seen` survive an app restart. A `p_n` with an unknown id, an unowned item or a bad format is dropped with no error; positions are clamped; counts are clamped; a corrupt file loads the `.bak`.
- AC-20. **No effect on play.** The same seeded level, played with the same taps, gives the same result with an empty aquarium and with every item owned and placed. The coin formula, prices of power-ups, drop weights and every number in play are unchanged by the aquarium (a test compares `Balance` values and a scripted run).
- AC-21. "Reset best score" changes nothing in the aquarium. Dev "Reset progress" clears it with the rest.
- AC-22. The coin pill on the aquarium screen shows the balance and counts down on a purchase in 0.3 s; the balance never goes below 0 or above 99,999.
- AC-23. `decor_place` plays on a place, a buy and (at pitch 0.9) the end of a drag; `drop_swap` at pitch 1.1 on a put away; Sound off silences all of them. With the two new files missing, the fallback of 11.2 plays and the build still runs.

**Rewarded ads: rules and interface**
- AC-24. `AdService` has the interface of 6.8; `is_ad_available()` with no argument still works; `AdOffers.can_offer` is true only when an ad is loaded, the caps allow it and the context holds.
- AC-25. Per placement: no ad loaded, offline, consent refused, a reached per-game or per-day cap, the global cap of 10 reached, or the stub on *Unavailable* each hide the button; **no message, spinner or empty frame** appears; the screens around it keep their layout.
- AC-26. A **release** build has no debug stub in use: with no plugin the service is `AdServiceNone` and no button is ever drawn; a debug build with the stub on *Available* shows the buttons; in a debug build with the plugin the Google test unit ids are used and a release build reads only the real ids.
- AC-27. **Nothing auto-plays.** A test searches `scripts/` and finds `show_rewarded(` only in `AdOffers.watch` and the adapters, and `AdOffers.watch` only in button handlers. With the stub on *Available*, 20 endless games, 10 level attempts, a launch, Pause, Settings and the Shop produce no ad until a Watch button is tapped.
- AC-28. A Watch button is dimmed and not tappable for 0.8 s after its screen is fully shown (taps in that time start nothing), is never larger than a secondary button, has at least 48 px to the primary button, and reads the ad icon, "Watch" and the reward. A button whose ad arrives more than 3.0 s after the screen opened is not drawn on that screen; one that was drawn and whose ad expires is dimmed and disabled, not removed.
- AC-29. Closing an ad early, an error, or a timeout (8 s without the ad opening) grants nothing, uses no cap, shows no message and leaves the button. The counters are written when the reward is granted, in one save, and not before.
- AC-30. Caps: `[ads]` counters reset when the saved day differs from the device's local date (including a date in the future); `total` never exceeds 10; after the 10th reward every ad button is hidden until the next day.
- AC-31. During an ad the music and SFX buses are muted and restored when it closes or fails; the game and the clock are frozen; Android Back during an ad is the ad's.

**Revive**
- AC-32. Endless Game Over by the loss rule, ad loaded, caps free: the row "Watch: Revive" is above Play again with at least 48 px between them; Play again, Home and Shop keep their places with or without it. It is not offered when the cap of 1 per game or 5 per day is reached.
- AC-33. A granted revive: the Game Over screen closes, the pieces float back in 0.4 s, then every piece whose top is over the line (the tide's line at that moment) and the 5 smallest remaining creatures pop 0.05 s apart (fewer if fewer remain; specials only if over the line), with no score, no coins, no book count and no combo; `revive` plays at the first pop and the 60 ms haptic fires; 0.8 s after the first pop play resumes with the loss timer at 0, the cooldown reset, the wave meter, Next, held power-ups and the best score unchanged.
- AC-34. Coins: a game ended at score 1,200, largest 7 (38 coins), revived, and ended again at score 1,600, largest 7 (48 coins), pays 38 at the first end and **10** at the second (the Game Over screen counts "+10"); the balance rose by 48 in all. A revived game that ends with the same score pays 0 the second time. The second Game Over has a Revive row only if the caps allow (1 per game: not again).
- AC-35. A revived game has **exactly one** playtest log line, written at its final end, with `revives` = 1; no line is written at the first Game Over when a Revive row was drawn (the rule of 6.4). A game whose Revive row is drawn and left (Play again, Home) has one line with `revives` = 0, written when it was left. The best score is saved at the first Game Over; the leaderboard submission is made from the final end (5.2).
- AC-36. Level fail "Pile too high": a "Watch: Revive" row above Try again (once per attempt, 5 a day shared with endless). A granted revive continues the level: goal progress, score, drops used and left, the seed stream are unchanged, active events are cancelled and restart after `event_gap_s`, the end window (if running) restarts at 3.0 s. No coins are paid for the revive; a later win pays only the first-time rewards.
- AC-37. A level won after a revive earns ★ Clear but neither ★ No power-ups nor ★ Calm water; `f_<id>` went up once at the first fail, not again at a second fail, and is cleared by the win. A revived attempt that fails again shows no second Revive row.
- AC-38. The revive's ad closed early leaves the Game Over (or fail) screen as it was, with the button and no cap used.

**+5 drops**
- AC-39. Level fail "Out of drops": a "Watch: +5 drops" row above Try again, once per attempt, 5 a day; a level failed by "Pile too high" shows the Revive row and not this one; a Survive level never shows it.
- AC-40. A granted +5 drops: the overlay fades out in 0.3 s; the pool is as it was; the drops number is 5 (amber, pulsing); the next waiting piece is the next of the seeded stream; after the fifth drop the 3.0 s end window runs again; the attempt loses ★ No power-ups and keeps its ★ Calm water chance. An attempt may use one revive and one +5 drops.

**Daily chest**
- AC-41. The Shop shows the chest strip (952 × 150, above the three cards) only when the chest is unclaimed today, an ad is loaded and the global cap is not reached; the three cards keep their place and the strip fits at the three screen sizes. A tap (after the arm delay) plays the ad; a granted reward adds **40** coins in the same write that marks the day claimed, with the count-up of M2 9.1; the strip is then not drawn until the next local day. No text or countdown replaces it.
- AC-42. The menu's Shop button has a gold dot exactly while the strip would be drawn (so never offline or with no ad). There is no free chest and no daily coin gift for a player who does not watch.

**Consent and privacy**
- AC-43. Where UMP reports a form is required, it is shown once before the menu; elsewhere nothing is shown. No ad is requested before consent allows it. With consent refused the game is fully playable and no ad button is drawn.
- AC-44. Settings shows **Privacy options** only when UMP says it is required and **Privacy policy** only when `data/ad_config.json` has a URL; both open from Settings and return to it.
- AC-45. The configuration of 6.9 is in force: `max_ad_content_rating` G, the child-directed and under-age tags false (or the audience the Board chose in D13); a debug review with the SDK's test device shows the test ads only.
- AC-46. The privacy policy page exists at a public URL and states the facts of 6.11; the Play Console Data safety form and the "contains ads" declaration match it (a Board check, P7 and P8).

**Leaderboard**
- AC-47. With no sign-in the game plays fully; no screen, Game Over, level or menu shows a prompt, badge, number or error about the leaderboard; the plugin is not initialised before the first tap **on the Sign in button of the Ranking screen** while `opted_in` is false, even after the Ranking screen has been opened (the stub records that `start()` was not called). *[Amended 2026-12-09, D14.]*
- AC-48. The leaderboard button is a 136 px round button right of the best score on the menu, shown only when `LeaderboardService.is_available()` is true (release with Play Games, or a debug build with the stub), so it is hidden in a desktop release build and when the Settings switch is off; with a 9-digit best score the number does not meet it; the menu entry steps and locks are unchanged.
- AC-49. *[Replaced 2026-12-09 by AC-61 and AC-69.]* A tap on the cup opens the Ranking screen in every state and starts no sign-in; the sign-in is the button of AC-69.
- AC-50. *[Replaced 2026-12-09 by AC-61 and AC-68.]* A tap on the cup opens the screen when signed in, signed out and offline; the cup tap itself shows no toast and does not open the system window; offline is the Offline state of 5.8.6.
- AC-51. Submissions (opted in only): the best score at Game Over (at once when no Revive row is drawn, otherwise when the player leaves the screen; after a revive, only at the final end), an abandoned game, and the app going to the background; the star total at a level win write when it rose. Only a value of at least 1 is sent; **the star total is sent only when above `submitted_stars`, and the best score only when above `submitted_best` if `lb_submit_every_game` = 0 (with 1, every final endless score, AC-72)**. A merge or a drop sends nothing. A level score, a daily challenge and the aquarium send nothing. *[Amended 2026-12-09, D22.]*
- AC-52. "Reset best score" never lowers the board: with `lb_submit_every_game` = 0 a new best below `submitted_best` after a reset sends nothing; with 1 it is sent, and the all-time board keeps the best ever submitted (checked on a device, AC-78). *[Amended 2026-12-09, D22.]*
- AC-53. A failed submission, offline or signed-out state sends nothing now and shows nothing; the best (above `submitted_best`) and the star total (above `submitted_stars`) are sent at the next app start, menu open or score event; `submitted_*` is written only on a success callback. A second submission within 5 s waits. A failed per-game score that is not a new best is **not** retried (5.8.4). *[Amended 2026-12-09, D22.]*
- AC-54. The Settings **Leaderboard** switch off: no plugin start, no submission, no button. On again: the button returns; with `opted_in` true no prompt is shown.
- AC-55. A **debug** build never submits to the real service (the stub only), and the stub's modes (Signed in, Signed out, Offline, Error) each produce the behaviour above.
- AC-56. The hand-off of M4-C3 states whether the plugin signs in or shows anything before the first tap (now: the first tap on the Sign in button of the Ranking screen), initialised or not (5.3); the Board has the answer before approving D14. *[Wording amended 2026-12-09.]*

**Build, export and no gameplay leakage**
- AC-57. After M4-X1: the release preset adds only the permissions and plugin entries the Board approved (INTERNET, ACCESS_NETWORK_STATE and the advertising ID permission, plus what the two plugins require); `docs/build/android.md` lists the new expected permissions and replaces the M1 "no INTERNET, no ads/gms entry" check with the new expected list; the debug APK builds and starts in portrait.
- AC-58. The smoke check and the headless tests pass with the plugins absent (desktop): every call goes through the interfaces, and a missing plugin gives `AdServiceNone` and `LeaderboardServiceNone` (so no ad button and a hidden leaderboard button) in a non-debug build, and the debug stubs (`AdServiceDebugStub`, `LeaderboardServiceStub`) only in a debug build; a test builds the factory result for each of the three cases (release with plugin, release without, debug without) and checks `is_available()`.
- AC-59. The endless game and the levels play exactly as in M3 when no ad is loaded and no one is signed in: the M3 acceptance checks still pass.
- AC-60. The playtest log lines have the five new columns of section 10 after the old ones; no line is ever rewritten. Per game or attempt there is exactly one line, written by the rule of 6.4 and section 10: at the end when no Revive or +5 drops row was drawn, when the end screen is left when one was drawn and not taken, and at the final end after a revive or +5 drops (a level attempt that is revived and then fails again with a row drawn follows the same rule). A test covers the four cases (no row; row left; revive taken then final end; +5 drops taken then win) and checks the line count is 1 each time.

**Ranking screen (amendment 2026-12-09, section 5.8).** "Stub" means the leaderboard stub with its modes (5.8.7). Values are read from the data files (`rank_*`, `lb_*`).
- AC-61. **Entry.** The cup button is drawn exactly as AC-48 says. In every stub mode (Signed in, Signed out, Offline, Error, Empty, Slow) a tap opens the Ranking screen over the menu, with no game, no clock, no log line, no save write, no system window and no sign-in prompt. The screen is not reachable from Pause, Game Over, the level screens, the aquarium or the shop. Back (button or Android) returns to the menu with the focus on the cup. The menu's input lock applies to the cup.
- AC-62. **Layout.** At 1080 × 1920, 2400 and 2640 with the safe-area insets: the title, the caption line, the list panel, the own row slot, the three chips, the two tabs and Back are all on screen with no overlap and no clipping; chips are 304 × 136, tabs 468 × 136 and Back 952 × 136 (heights at least 136 px and 48 dp); chips, tabs and Back are in the lower 30%; on the taller screens the extra height is in the list panel and nothing below it moves. On the Total stars tab the chip row is absent and the list and the own row slot sit 160 px lower. In the Signed-out state the chips, tabs and own row slot are absent and the Sign in button (184 px tall) is directly above Back.
- AC-63. **Boards and windows.** The screen opens on Best score and All time every time. Selecting a tab or a chip changes the selection at once (the selected one is a gold plate) and the list follows (AC-67, AC-70); the choice is not saved. With `rank_windows_enabled` = 0 the chip row is never drawn. The Total stars tab has no windows.
- AC-64. **Rows.** With the stub (Signed in) the list shows at most `rank_top_rows` rows in rank order, each with a rank, one line of name and a value; ranks 1 to 3 show a medal disc with the number; a 40-character name ends with an ellipsis; the name of rank 7 (empty) reads "Player"; the 9-digit value of rank 1 and a 6-digit rank are fully visible at the three screen sizes (the value font may shrink, it is never clipped); a rank above 999 999 reads "1M+". The list scrolls only by a one-finger vertical swipe and every row can be reached. A tap on a row does nothing.
- AC-65. **Own row.** The own row is in its slot below the list, does not scroll away, reads "You", and shows the player's rank and value from the answer. When the player is within the rows, that list row also has the gold outline; the pinned row is still drawn. With no entry (`player` empty) it shows "–" in rank and value. The player's name is not drawn anywhere.
- AC-66. **Names and privacy.** Only the display name of the answer is drawn for other players; no image or avatar is requested or drawn; no row, button or link opens a profile, chat, friend request, share or web page. A search of `scripts/` finds no call that saves or logs a name; `progress.cfg`, `settings.cfg` and the playtest log hold no player name after the screen has been used.
- AC-67. **Loading.** Opening the screen and selecting an uncached tab or chip show the 8 skeleton rows (and the skeleton of the own row) within one frame, with no spinner and no text; a still skeleton under Reduce Motion. The answer replaces it. A second selection while a request is pending shows its own state and the first answer is **not** drawn (it is cached). A request with no answer after `rank_load_timeout_s` becomes the Error state, and a later answer is dropped (Slow mode with a timeout of 2 s in a test).
- AC-68. **States.** Each stub mode gives the state of 5.8.6 with the texts of 5.8.11 and exactly the controls of its row: Signed in → List; Signed out → Signed out (message, "Signing in is optional.", Sign in, Back; no tabs, no chips, no request, `start()` not called); Offline → Offline with Try again and no request sent; Error → Error with Try again; Empty → Empty with "No scores yet" and "Be the first!" and the own row "–"; Slow → Loading for 3 s and then List. Signed out and offline together show Signed out. No state shows a code, a count-down, a popup or a sound.
- AC-69. **Sign in.** The Sign in button is the only way into a sign-in. With `opted_in` false, opening the screen and switching nothing makes **0** calls to `start()`, `sign_in()` and `load_scores`. Tap: offline shows the toast "No connection" and starts nothing; otherwise the button is dimmed ("Signing in…"), the service starts and signs in. Success: `opted_in` is saved in one write, the best score and the star total (each if above 0) are submitted at once, the cache is cleared, the screen goes to Loading and then to the list of Best score, All time, and **the system window does not open** (`show_leaderboards()` is never called). Failure or decline: the toast "Not signed in", nothing saved, the button enabled again. Back while pending leaves the screen; a later success still saves the opt-in and submits, and opens or shows nothing.
- AC-70. **Requests and cache.** A request is made only on: the open (signed in, online), a selection with no usable cache entry, Try again (or the selected tab or chip while Not up to date), and a successful sign-in. Opening the screen again within `rank_cache_s` for the same selection makes **0** `load_scores` calls and shows the list at once; after `rank_cache_s` it makes 1. An accepted submission to a board clears that board's cache. No request is made on a timer, with the screen closed or during a game. One request carries `rank_top_rows` rows, no paging. (The stub's `loads` list is the evidence.)
- AC-71. **Stale list.** After a list was shown, a failed or timed-out reload of the same board and window shows the **old list** with "Not up to date" in the caption line and the old own row; with no earlier list it shows Offline or Error. Try again is dimmed while its request is pending.
- AC-72. **Submission rule (D22).** With `lb_submit_every_game` = 1 and the player opted in, a final endless score of at least 1 is submitted at the moments of 5.2 even when it is below the best (the stub's `submissions` list shows 3 games of 500, 900 and 700 as 3 submissions, and a game of 0 as none); with 0 only a score above `submitted_best` is submitted (AC-51). The star total is submitted only when it rose. A failed submission is not queued. The revive rule, the 5 s cooldown, "Reset best score" and the debug-never-submits rule are unchanged.
- AC-73. **Look.** No colour, size or font is a literal in the Ranking scripts or scene: a test searches them (the check of the token test) and finds only `UiTokens` and theme use; the panel is the cream panel with the navy border; the selected tab or chip is the gold plate; the own row is the gold-outlined plate. Under Reduce Motion there is no row stagger and no skeleton pulse. No new audio file; the buttons use `ui_tap`.
- AC-74. **Stub data, debug only.** With the stub the lists are the fixed data of 5.8.7 (the same on every run), the player's row follows what the stub accepted (a game of 1,200 appears in the list or beside it with a rank, and with nothing accepted the player has no entry), and the debug chip "Test data" is drawn in a debug build. A release build never creates the stub, never draws the chip and never shows stub rows (the factory test of AC-58 covers the three cases).
- AC-75. **Interface.** `load_scores` exists on the base class, the stub and `LeaderboardServiceNone`, answers through `scores_loaded` at least one frame later and never in the same call, and `None` never emits. No script under `scenes/` or `scripts/ui/` calls a Play Games method, and none calls `show_leaderboards()` (a search test).
- AC-76. **No effect on play or on the save.** Opening, using and leaving the Ranking screen in any state changes no byte of `progress.cfg` and `settings.cfg` (apart from `opted_in` on a successful sign-in) and writes no log line; the screen makes no request during a game; the same seeded game gives the same result with and without a visit to the screen.
- AC-77. **Adapter availability (M4-C3, needs device).** On a device with no Google Play services, or an outdated version, the Play Games adapter's `is_available()` is false and the cup is hidden; with the services present it is true. The hand-off says how the adapter detects it.
- AC-78. **Real service (M4-Q2, needs device).** With the Board's test accounts and the two real leaderboards: the Ranking screen lists real rows for Best score (All time, This week, Today) and Total stars (All time); the own row's rank and value match the Play Games window; a new score submitted at Game Over shows after the next open (cache cleared); a lower score submitted after a higher one does not lower the all-time value; the display names shown are the Play Games names; a player with no entry in a window shows "–"; the hand-off states how the plugin returns the rank, the name when hidden, and where the week and day start.

---

## 13. Art list and UI list

### 13.1 For `game-artist`

Style: the existing sheet (`docs/art/style-sheet.md`): flat vector, thick navy `#2B2D42` outline, round, two tones, big eyes where a face exists. **Decor is not a creature and must not look like one** (opaque, outline, no bubble, no face except the glow jelly, like the specials rule of M2 14.1). **Trophies** stand on a small gold plinth so they cannot be mistaken for decor. One transparent PNG per item (512 px canvas, the item's width follows 2.4), exported by the existing tool.

| # | Asset | Notes |
| --- | --- | --- |
| 1 | **15 decor items** of 2.4 | pebbles, seagrass, starfish, kelp, spiral shell, bubble stream (a pipe or vent with a few bubbles, the engine animates the rise), fan coral, brain coral, mossy rock, anchor, glow jelly lamp (a face, a soft glow the engine pulses), giant clam, treasure chest (open, no pirate), sea arch, coral castle |
| 2 | **4 backdrops** | Blue Lagoon (default), Sunset Reef, Deep Blue, Kelp Forest; one tall panel each, about 952 × 1130 px at 1:1, with the sand band painted in the bottom 13% (or a separate sand strip the engine places). Quiet: they must not fight the items or the residents |
| 3 | **6 trophies** | golden starfish, lighthouse, pearl fountain, ship's wheel, kelp crown (largest of the five small ones), deep lantern (largest), each on the gold plinth |
| 4 | **Tank frame** | A rounded glass panel with a rim and a soft inner glow, the sand band edge, drawn as a 9-patch or from the existing panel |
| 5 | **Tab icons** (6) | Plants, Coral, Shells and rocks, Fun, Backdrops, Trophies; one-colour navy icon rule of M1 |
| 6 | **Menu icon** | Aquarium (a small tank with a fish), one-colour navy |
| 7 | **Card parts** | locked-trophy treatment is **no new art** (the engine tints the PNG to `#2B2D42`, as the book), a "place" badge, the "in tank" dot, put away icon |
| 8 | **Ad icon and button style** | The film-frame play icon; the glass gold-outline Watch button look (with the existing glass plate) |
| 9 | **Revive icon, +5 drops icon, chest icon** | Revive: a bubble with an up arrow; +5 drops: the drop icon with a plus; chest: the treasure chest in small, for the Shop strip |
| 10 | **Leaderboard icon** | A cup on a small podium, one-colour navy, 136 px round button |
| 11 | **Trophy row picture** | Uses the trophy PNGs at small size; no extra art |
| 12 | **Ranking medals** (amendment 2026-12-09, 5.8.10) | Three round discs, gold, silver, bronze, thick navy outline, an empty centre where the engine draws the number; about 96 px. The small star next to a Total stars value is the existing star icon (no new art). The state pictures (Empty, Signed out, Offline, Error) reuse existing creature PNGs; no new art |

Do not use Google or Play Games logos or marks in the game's art; only our own cup icon (the platform's window carries its own branding).

### 13.2 For `ui-designer`

| # | Item | Notes |
| --- | --- | --- |
| 1 | **Aquarium screen** (`scenes/ui/aquarium/`) | Header with the coin pill, the tank, the six tabs, the card strip, the bottom bar with the two states (4.1) |
| 2 | **Tank component** | Backdrop, residents, decor layers, selection outline, drag, tap-to-slide; clamping rules of 2.6; the layers of 2.2 |
| 3 | **Decor card component** | The states of 4.3; reused for backdrops and trophies |
| 4 | **Message toast** | One-line version of the book toast (4.4) |
| 5 | **Menu row of four** and the **Aquarium button** | 220 × 140 px, the dot (3.2) |
| 6 | **Leaderboard button** on the menu | 136 px, right of the best score (5.4) |
| 7 | **Watch button component** | Glass, gold outline, arm delay, late-show rule (6.3); used on Game Over, the level fail overlay and the Shop strip |
| 8 | **Game Over and level fail rows** | The Revive row above Play again, the Revive and +5 drops rows above Try again; spacing of 48 px; the places of the other buttons unchanged |
| 9 | **Shop chest strip** | 952 × 150 px above the cards (6.7) and the Shop button's dot on the menu |
| 10 | **Win overlay Trophy row** | Beside the tier row (2.5) |
| 11 | **Settings** | Leaderboard switch, Privacy policy and Privacy options buttons (conditional), developer buttons of 8.1 (debug only) |
| 12 | **Test ad panel** | The full-screen "Test ad" of the debug stub (3 s countdown, Close), debug builds only |
| 13 | **Ranking screen** (`scenes/ui/ranking/`, amendment 2026-12-09, 5.8) | Header with the debug "Test data" chip, caption line, list panel, own row slot, window chips, board tabs, Back; the Sign in primary button in the Signed-out state; Try again in the slot; the toast of 4.4; the menu cup wired to open it; the test leaderboard panel (SOU-181) removed; the stub's two new modes (Empty, Slow) in the developer "Leaderboard mode" control of Settings |
| 14 | **Ranking row, own row and skeleton components** | The row (rank or medal, name, value), the gold-outlined own row, the skeleton row; the value-shrink rule (5.8.5); built from `UiTokens` only |

**Existing components to reuse:** `SecondaryButton` (row, Back, Put away, Watch), `PrimaryButton` (Done), `IconButton`, `ModalPanel`, `SectionHeader`, the coin pill, the Shop card, `CreaturePreview` (residents and book pictures), the book toast's motion, `UiMotion` and the theme tokens.

---

## 14. Task split proposal

In order. "After" is a dependency (a Paperclip blocker relation). **Parallel** tasks do not share files. **Each feature lands whole:** its logic, screen, art and sound are separate Tasks that are scheduled together and **released together** (Board rule 2026-12-06); the three feature tracks (A aquarium, B ads, C leaderboard) can run in parallel, and the shared files are given to one Task each so they never collide. Hotspots (`scripts/game/game.gd`, `scenes/ui/ui/ui.tscn`, `scripts/ui/ui_tokens.gd`, `scenes/ui/main_menu/*`, `scripts/ui/settings/*`, `scripts/common/progress_store.gd`, `scripts/game/sound_stub.gd`) each go to Tasks that run one after the other.

| # | Task | Owner | After | Rough write set |
| --- | --- | --- | --- | --- |
| M4-01 | This design | `game-designer` | none | `docs/design/m4-design.md` |
| M4-02 | Add the keys of section 9 to `data/balance.json` and write `data/aquarium.json` (the 15 items, 4 backdrops, 6 trophies) and the data-check list (AC-7) as a specification | `game-designer` | M4-01 approved | `data/balance.json`, `data/aquarium.json` (new) |
| M4-03 | Wording-only update: `docs/vision.md` (M4 row, and the Target player line "Age range: all ages" changed to "13 and older" **only if D13 is approved**), `docs/design/m1-design.md` (section 9 placement map), `m2-design.md` (the overrides at the top, AC-48 and AC-51), `m3-design.md` (12.2 to 12.4, 7.6) | `game-designer` | M4-01 approved. **Parallel** with M4-02 | `docs/vision.md`, `docs/design/m1-design.md`, `m2-design.md`, `m3-design.md` |
| M4-04 | M4 audio spec: the two cues, the fallback, the reuse rules | `game-designer` | M4-01 approved. **Parallel**. **Time-critical** (D17) | `docs/audio/m4-audio-spec.md` (new) |
| M4-05 | **Progress store v3 for all three features** (section 8): `[aquarium]`, `[ads]`, `[leaderboard]`, the clamps, the migration, the API the three tracks call, tests. Pure script, no scene | `gameplay-programmer` | M4-02 | `scripts/common/progress_store.gd`, `tests/test_progress_store.gd` |
| **Track A: My Aquarium** | | | | |
| M4-A1 | Art of 13.1 items 1 to 7 and 11, and a style-sheet section | `game-artist` | M4-01 approved. **Parallel** | `art_src/aquarium/**`, `assets/aquarium/**`, `assets/ui/art/**`, `docs/art/style-sheet.md` |
| M4-A2 | Aquarium core, no scene: the catalogue loader, buy, place, move, put away, backdrop, the limits of 2.2 and 2.6, the trophy rule of 2.5, the resident layout of 2.3, tests (AC-5 to AC-20) | `gameplay-programmer` | M4-05 | `scripts/common/aquarium.gd` (new), `tests/test_aquarium.gd` (new) |
| M4-A3 | Aquarium screen and the menu row of four: the screen, tank, cards, message toast, the trophy row on the win overlay | `ui-designer` | M4-A2, M4-A1 | `scenes/ui/aquarium/*` (new), `scripts/ui/aquarium/*`, `scenes/ui/main_menu/*`, `scenes/ui/level_result/*`, `scripts/ui/ui_tokens.gd`, `scenes/ui/ui/ui.tscn` |
| **Track B: rewarded ads** | | | | |
| M4-B0 | Art of 13.1 items 8 and 9 | `game-artist` | M4-01 approved. **Parallel** | `art_src/**`, `assets/ui/art/**` |
| M4-B1 | **Ad core, no SDK:** the `AdService` interface, `AdServiceDebugStub`, `AdServiceNone`, the factory, `AdOffers` and the caps (6.1), the counters through the store, tests (AC-24 to AC-30) | `gameplay-programmer` | M4-05 | `scripts/common/ad_service.gd`, `scripts/common/ad_offers.gd` (new), `scripts/common/ad_service_stub.gd` (new), `tests/test_ads.gd` (new) |
| M4-B2 | **AdMob adapter (release) and consent (UMP).** Names the AdMob plugin (a Godot 4 community plugin, for example `poing-studios/godot-admob-android`, to be confirmed for Godot 4.6.3) and needs **Board approval and prerequisites P1, P2, P8 and X1** | `gameplay-programmer` | M4-B1, M4-X1, Board approval | `scripts/common/ad_service_admob.gd` (new), `addons/<admob plugin>/**`, `data/ad_config.json` (new) |
| M4-B3 | **Revive and +5 drops in the game:** the revive operation (float back, removal, resume), the endless coin delta, the level hooks, events cancelled, `f_<id>` once, the stars rule, log columns, tests (AC-32 to AC-40, AC-60) | `gameplay-programmer` | M4-B1. Also after any running Task on `game.gd` | `scripts/game/game.gd`, `scripts/game/level_runner.gd`, `scripts/game/revive.gd` (new), `scripts/common/playtest_log.gd`, `scripts/common/economy.gd`, `tests/test_revive.gd` (new) |
| M4-B4 | **Ad screens:** the Watch button component, the Game Over and fail overlay rows, the Shop chest strip and the menu dot, the Settings rows (Privacy), the test ad panel | `ui-designer` | M4-B3, M4-B0, M4-A3 (shared `ui.tscn`, tokens, menu) | `scenes/ui/components/watch_button.tscn` (new), `scenes/ui/game_over/*`, `scenes/ui/level_result/*`, `scenes/ui/shop/*`, `scenes/ui/main_menu/*`, `scenes/ui/settings/*`, `scripts/ui/*`, `scripts/ui/ui_tokens.gd`, `scenes/ui/ui/ui.tscn` |
| **Track C: leaderboard** | | | | |
| M4-C1 | Art of 13.1 item 10 (the cup icon) | `game-artist` | M4-01 approved. **Parallel** (may be done with M4-B0 as one Task) | `art_src/icons/**`, `assets/ui/art/**` |
| M4-C2 | **Leaderboard core, no SDK:** the `LeaderboardService` interface and its factory (5.6), `LeaderboardServiceStub` (debug only), `LeaderboardServiceNone` (never available), the sync listener on `GameEvents`, the submission rules of 5.2, tests (AC-47, AC-51 to AC-55, AC-58) | `gameplay-programmer` | M4-05. **Parallel** with M4-B1 and M4-A2 (no shared file) | `scripts/common/leaderboard_service.gd` (new), `scripts/common/leaderboard_service_stub.gd` (new), `scripts/common/leaderboard_service_none.gd` (new), `scripts/common/leaderboard_sync.gd` (new), `tests/test_leaderboard.gd` (new) |
| M4-C3 | **Play Games adapter.** Names the Play Games plugin (for example `godot-sdk-integrations/godot-play-game-services`, to be confirmed for Godot 4.6.3), needs **Board approval and prerequisites P3, P4, P5 and X1**, and reports whether it signs in before the first tap (AC-56). **Amendment 2026-12-09:** also implements `load_scores` (top rows and the player's own entry, for the three time spans, public collection), makes `is_available()` false without Google Play services (AC-77), and reports in its hand-off how the plugin returns the rank, a hidden name and the week and day boundaries (AC-78) | `gameplay-programmer` | M4-C2, **M4-R3**, M4-X1, Board approval | `scripts/common/leaderboard_service_play_games.gd` (new), `addons/<play games plugin>/**`, `data/play_games_config.json` (new) |
| M4-C4 | **Leaderboard UI:** the menu button, the Settings switch, the toasts | `ui-designer` | M4-C2, M4-C1, M4-B4 (shared menu, settings, `ui.tscn`) | `scenes/ui/main_menu/*`, `scenes/ui/settings/*`, `scripts/ui/*`, `scenes/ui/ui/ui.tscn` |
| **Track C, amendment 2026-12-09: the Ranking screen** (5.8; needs the Board's approval of D21 to D24; M4-C2 and M4-C4 are already merged, so these start from the stub) | | | | |
| M4-R1 | This amendment (5.7, 5.8, AC-61 to AC-78, these rows, D14 amended, D21 to D24, P11) | `game-designer` | none (SOU-195) | `docs/design/m4-design.md` |
| M4-R2 | Add the five `leaderboard` keys of section 9 to `data/balance.json` (`lb_submit_every_game`, `rank_windows_enabled`, `rank_top_rows`, `rank_cache_s`, `rank_load_timeout_s`) | `game-designer` | M4-R1 approved | `data/balance.json` |
| M4-R3 | **Ranking core, no scene, no SDK:** `load_scores`, the window and status constants and `scores_loaded` on the interface, the stub's fixed data and its two new modes (Empty, Slow) and its `loads` record, `LeaderboardServiceNone`, the `RankingModel` (states, cache, request ids, timeout), the `LeaderboardSync` changes (the cup tap no longer signs in or opens the window; a sign-in entry for the screen's button; the every-game submission rule of D22; the cache cleared on an accepted submission), tests (AC-47, AC-51 to AC-53, AC-64 to AC-72, AC-74, AC-75) | `gameplay-programmer` | M4-R2 | `scripts/common/leaderboard_service.gd`, `scripts/common/leaderboard_service_stub.gd`, `scripts/common/leaderboard_service_none.gd`, `scripts/common/leaderboard_sync.gd`, `scripts/common/ranking_model.gd` (new), `tests/test_leaderboard.gd`, `tests/test_ranking.gd` (new) |
| M4-R4 | Art of 13.1 item 12: the three medal discs | `game-artist` | M4-R1 approved. **Parallel** (may be done with another small art Task) | `art_src/icons/**`, `assets/ui/art/**` |
| M4-R5 | **Ranking screen:** the screen, rows, tabs, chips, every state, the own row slot, the skeleton, the Sign in and Try again buttons, the cup wired to open it, the "Test data" chip, the two new modes in the Settings developer control, the test leaderboard panel removed, tests (AC-61 to AC-63, AC-73, AC-76) | `ui-designer` | M4-R3, M4-R4, and any Task running on the hotspots below | `scenes/ui/ranking/*` (new), `scripts/ui/ranking/*` (new), `scenes/ui/leaderboard/*` and `scripts/ui/leaderboard/*` (removed), `scripts/ui/ui/ui.gd`, `scenes/ui/ui/ui.tscn`, `scripts/ui/main_menu/*`, `scripts/ui/settings/*`, `scripts/ui/ui_tokens.gd`, `tests/test_ranking_ui.gd` (new), `tests/test_leaderboard_ui.gd` |
| **Shared** | | | | |
| M4-X1 | **Android release export preparation.** Names the Android Gradle custom build template, a release export preset, the permissions INTERNET, ACCESS_NETWORK_STATE and the advertising ID, and a release keystore **reference only** (the keystore stays with the Board); needs **Board approval and P6** | `gameplay-programmer` | M4-01 approved, Board approval. **Parallel** with the cores | `android/**`, `export_presets.cfg`, `docs/build/android.md` |
| M4-S1 | Cue wiring: `decor_place`, `revive`, the mute during an ad, the fallbacks, and the files when they exist | `gameplay-programmer` | M4-A3, M4-B4, the Board's files (or the fallback) | `scripts/game/sound_stub.gd`, `scripts/common/audio_director.gd`, `assets/audio/**` |
| M4-Q1 | QA pass on section 12 (stub builds; real-SDK checks marked **needs device**), with `docs/qa/m4-acceptance.md`. Includes AC-61 to AC-76 for the Ranking screen | `qa` | M4-A3, M4-B4, M4-C4, **M4-R5**, M4-S1 | `docs/qa/**` |
| M4-Q2 | Real-SDK QA on the Board's phone: AdMob test ads and consent, Play Games sign-in and boards with the Board's test accounts. Includes AC-77 and AC-78 for the Ranking screen | `qa` with the Board's phone | M4-B2, M4-C3, M4-Q1, P1 to P8 | `docs/qa/**` |
| M4-16 | Balance pass on `data/aquarium.json` and `data/balance.json` after the phone test | `game-designer` | M4-Q2 | `data/balance.json`, `data/aquarium.json` |

Why this order: the **store (M4-05)** is a single file for three features and goes first so the tracks never write it. Each track's **core has no scene and no SDK** and runs beside the art and the audio spec, and is fully testable with the stubs, so the cores, the art and X1's paperwork all start at once. The ad and leaderboard **adapters** need the Board's outside steps and approval and sit last in their tracks; until then the game runs and tests with the stubs and `AdServiceNone`. `ui.tscn`, the tokens, the menu and Settings are touched by M4-A3, M4-B4 and M4-C4, so those go one after the other. `game.gd` is touched only by M4-B3. A feature is "done" when its logic, screen, art and cues are all merged; the Board test of 2026-12 waits for all three tracks and M4-Q2.

---

## 15. Decisions for the Board, and the outside steps

### 15.1 Decisions

Each has a proposal written into this file; change it and only the cited place changes. "Needed by" names the Task that cannot start or ship without it.

| # | Decision | Recommendation | Needed by |
| --- | --- | --- | --- |
| D1 | **Aquarium scope and catalogue (2.4):** 15 decor items, 3 paid backdrops, 6 trophies, prices 25 to 450, whole catalogue 2,800 coins | Approve; the prices are starting values, reviewed after the phone test (7.3) | M4-02, M4-A1 |
| D2 | **Menu row of four (3.2):** Aquarium joins the row, 220 × 140 px each, "Tank" as the fallback label | Approve (the alternative moves Settings to a corner, which breaks the thumb-reach rule) | M4-A3 |
| D3 | **Ocean Book creatures swim in the tank as free residents (2.3)** | Approve | M4-A2 |
| D4 | **Trophies are derived from `tiers_paid`, so players who cleared tiers before M4 get them (2.5)** | Approve | M4-A2 |
| D5 | **Place by tap or drag, one-tap buy, buy places it, no confirm, no refund (2.6)** | Approve | M4-A3 |
| D6 | **Placed limit of 16 purchased items (2.2)** | Approve | M4-A2 |
| D7 | **Ad placements kept: Revive (endless and levels), +5 drops, a daily chest of 40 coins (6.2)** | Approve | M4-B1 |
| D8 | **Cut: Extra moves / Skip tokens, Free power-up, Double coins (6.2).** Alternative for Double coins: 7.4 | Approve the cut | M4-B1 |
| D9 | **The revive effect and numbers (6.4):** over-the-line pieces plus the 5 smallest, loss timer reset, 1 per game, 5 a day shared with levels, the coins paid as a difference | Approve | M4-B3 |
| D10 | **An ad help counts like the assist: a revived or +5-drops attempt cannot earn ★ No power-ups (6.5, 6.6)** | Approve; the alternative is to let the stars ignore the ad | M4-B3 |
| D11 | **Caps and the clock (6.1):** 10 a day overall, caps reset by the device date, a changed clock accepted | Approve | M4-B1 |
| D12 | **The consent form shown once before the menu where UMP requires it (6.9)** | Approve; it is the law's popup, not an ad | M4-B2 |
| D13 | **The audience: 13 and older, not child-directed, `max_ad_content_rating` G (6.9).** **It changes `docs/vision.md`**, whose Target player line says "Age range: all ages"; approving D13 also approves that edit (M4-03). **Risk:** Google Play may still judge the cute sea-creature art as "appealing to children" whatever is declared and then require the Families-policy checks (6.9). The alternative (children under 13) is a different release | Approve the 13+ audience and the vision edit, knowing the store-review risk | M4-B2, M4-03, store listing |
| D14 | **Leaderboard: lazy start, sign-in only after a tap, two boards (5.1, 5.3). *Amended 2026-12-09:* the sign-in starts from the Sign in button of the Ranking screen (5.8.8), not from the cup tap; opening the screen starts nothing.** The earlier wording (the cup tap starts the sign-in) is replaced | Approve as amended (it is stricter: one more deliberate tap before anything starts); M4-C3 reports whether the plugin can stay silent, and the Board decides again only if it cannot | M4-C2, M4-C3, M4-R3 |
| D15 | **Android export change (M4-X1):** the Gradle custom build template, a release preset, INTERNET, ACCESS_NETWORK_STATE and advertising ID permissions. Today the preset has `permissions/internet` off and M1's APK check expects none | Approve; it is the one change both SDKs need and the first Android change since M1 | M4-X1 |
| D16 | **The two plugins (AdMob and Play Games), named in M4-B2 and M4-C3,** each approved by name after the Task confirms Godot 4.6.3 support and the licence. The designer did not verify either online (the web search was not available) | Approve per Task, after the Task's report | M4-B2, M4-C3 |
| D17 | **Audio generation:** two prompts in 11.2; the ElevenLabs plan named in M2 and M3 ends 2026-12-09. If the Board cannot generate them in time, the reuse fallback ships and the files come later | Pass the two prompts before 2026-12-09 or accept the fallback | M4-04, M4-S1 |
| D18 | **No cheat check for leaderboard scores.** A client-submitted score can be forged on a rooted phone. Accepted for a casual board; the Play Console can remove an entry | Approve | M4-C3 |
| D19 | **The daily chest has no free version (6.7)** | Approve (a free gift is a login reward, refused in M3 12.1) | M4-B1 |
| D20 | **`AGENTS.md` rule 2 wording:** it says the interface was "added in M2"; it is built in M4. A Board edit | Edit to "added in M4" when M4-B1 merges | M4-B1 |
| D21 | **The game's own Ranking screen replaces the Play Games window as the cup button's target (5.8).** Public (all players) list only, no friends list, no chat, no profiles; the system window is not opened by the game any more. Built with the stub first, real data when M4-C3 lands | Approve; the screen is the Board's 2026-12-09 request, and the stub lets it be built and tested now | M4-R3, M4-R5 |
| D22 | **Time windows and the submission rule (5.8.4).** Best score gets **All time, This week and Today**; Total stars is All time only. **This changes 5.2:** every final endless score of at least 1 is submitted (not only a record), so the windows have data; the all-time board keeps the best by itself. Cost: about one small request per game, inside the 5 s cooldown. Alternative: All time only, nothing in 5.2 changes (`rank_windows_enabled` = 0, `lb_submit_every_game` = 0) | Approve the windows and the rule (a casual player who cannot beat a record would otherwise never see their name on Today). The two flags make the alternative a data change | M4-R2, M4-R3 |
| D23 | **Other players' Play Games display names are shown (5.8.9),** with no avatars or profiles, and "Player" for an empty name. They are text written by strangers, on a 13+ release (D13). The designer has **not verified** whether the Google Play user-generated-content policy asks for more for names shown from Play Games (for example a report option); P11 asks the Board to check | Approve with P11 done before the release. If Google asks for more, a later Task adds it; the alternative (hide every other name and show ranks only) removes most of the value of a ranking | M4-R5, release |
| D24 | **Size and freshness (5.8.5, 5.8.7):** the top 20 rows and the own row in one request; a list is reused for 2 minutes; no refresh button and no timer; the own entry is shown pinned below the list | Approve; the numbers are in `data/balance.json` (`rank_top_rows`, `rank_cache_s`) and are changed after the phone test | M4-R2 |

### 15.2 Outside steps only the Board can do

Each is a prerequisite of a named Task: the Task is `blocked` (type `dependency`, owner Board) until the step is done.

| # | Step | Needed by |
| --- | --- | --- |
| P1 | **AdMob account** (with a payment profile) and the app registered in AdMob for the package `com.soucean.tidemerge`; the **AdMob app id** | M4-B2, M4-Q2 |
| P2 | **Three rewarded ad units** (Revive, Extra drops, Chest) and their unit ids; the ids go to the Task as text (they are public identifiers; not secrets) | M4-B2, M4-Q2 |
| P3 | **Google Play Console developer account and the app created** there for `com.soucean.tidemerge` (the store name is "Splash Merge: Ocean Animals") | M4-C3, M4-Q2, release |
| P4 | **Play Games Services configured** in the Play Console: the game, its **two leaderboards** (Best score, Total stars: numeric, larger is better), the OAuth credential with the **SHA-1** of the debug key and of the release or app-signing key, and the **tester accounts** | M4-C3, M4-Q2 |
| P5 | **The ids**: the Play Games application id and the two leaderboard ids, given to the Task as text | M4-C3 |
| P6 | **The release keystore** (kept by the Board, never in the repository) and enrolment in Play App Signing; its SHA-1 for P4 | M4-X1, release |
| P7 | **The privacy policy page** at a public URL (6.11), and the URL | M4-B2 (the Settings link), release |
| P8 | **The AdMob consent messages** (GDPR and US states) created in AdMob "Privacy and messaging", and the **test device** ids for the phone test | M4-B2, M4-Q2 |
| P9 | **The store listing**: text, screenshots, icon, feature graphic, the content rating questionnaire, the target audience (D13), the "contains ads" declaration, the Data safety form (6.11). Needed for any Play testing track | release, M4-Q2 if a track is used |
| P10 | **The Board's phone** with the debug or internal-test build, signed in to a test Play Games account, for M4-Q2 | M4-Q2 |
| P11 | **Check Google Play's user-generated-content rules** (and the Play Games Services terms) for an app that shows other players' Play Games display names on its own screen (D23), and tell the designer if a report option, a block option or a wording in the policy is needed. The designer did not verify it | release, M4-R5 sign-off |

---

## 16. Open questions

1. **First-day coins for the Aquarium.** The first game pays about 38 coins plus the first Ocean Book unlocks, enough for a cheap item. If testers buy a pebble and stop, raise the cheap prices a little or add a free starter item; decide on the phone test.
2. **Revive scope in levels.** A revive on a level with a tight drop budget may only delay the fail. If testers do not feel the revive helps on levels, test a revive that also grants +2 drops; not designed.
3. **Residents: one per entry.** If testers want more life in the tank (a second whale), that is a later set or a setting, not designed.
4. **A resident-sized "feed" tap** (a coin-free toy interaction) was left out to keep the screen calm and the tank cosmetic.
5. **The consent form timing (D12).** If a form shown before the menu feels like an interruption for EEA testers, the Board may prefer to hide the ad buttons until the player opens Privacy options in Settings (a different, quieter design with fewer ad views).
6. **Revive coin delta text.** Showing "+10" for the second Game Over of a revived game is exact, but a tester may expect the whole game's coins. Watch the phone test.
7. **Leaderboard visibility.** The button appears for every Android player from the first launch, before they have a score worth sharing. If testers find a button for something they have not used distracting, show it only after the first completed endless game.
8. **Ad frequency.** With three placements, a player sees an ad button on most Game Over screens. The arm delay and the per-day caps are the guard; if the phone test shows players closing ads early, lower `revive_per_day` first.
9. **An "around me" view (amendment 2026-12-09).** A player at rank 3,400 sees the top 20 and their own row, but not who is just above or below. The Play Games service can return the scores around the player; a view of "five above, five below" would be a third list on the same screen. Not designed; decide after the phone test, if testers ask where they stand against close rivals.
10. **Ranking screen: first-run emptiness.** With few players, This week and Today will often be Empty. If the Board's testers find the screen dead for a small player base, hide the two chips until All time has at least 20 rows (not designed; a data check in the model).
