# Tide Merge: M6 design (skins: creature sets, pool themes, merge effects, and the coin shop for them)

Status: draft for `director` review, then Board approval. Task SOU-198 (2026-12-09). Follows the Board request of 2026-12-09 ("add skins to sell: skins for the creatures, skins for the pool, and other things that can be skinned") and `docs/vision.md`. Owner: `game-designer`.

**Revision, SOU-220 (2026-12-12, Board feedback on the phone).** Merge effects are redesigned: each paid or earned effect has its own motion profile (`fx` block in `data/skins.json`) and is recognisable at a glance; Classic is unchanged. Rewritten: 2.2 row 3, 2.3, 4.5 (E1 to E8, the motion kinds, the four profiles), 4.8 S17, 7.1 (Merge effect row: a 2x close-up with an automatic replay), 9.1, 9.2, 12.1, 13.1 item 4, AC-21 and AC-21b. The code, the art re-crop and the check tool follow in their own Tasks.

**What this file is.** The one design reference for **cosmetics**: what can be skinned, the rules that keep play readable, how a player gets, previews and equips a skin, the coin prices checked against the coin income, the save, the first content plan, the art and UI lists, acceptance criteria, a task split and the decisions for the Board. The programmer, UI and art Tasks are written from it (section 14). Numbers are starting values and are expected to change after the phone test, like M1 to M5. This Task is design only: no code, no art, no data change.

**Real money is not in this round.** The Board said "ranking first, shop later". Everything in sections 1 to 14 is **for coins**, earned by playing, and works with no real money anywhere. Section 11 is a separate, clearly marked section: how the same skins **would** be sold for money **if** the Board decides, and the outside steps that would need. **Nothing in section 11 is built, scheduled or required until the Board decides** (decision D11).

**What it overrides.** No earlier file is edited by this Task. Where this file differs from them, **this file wins** for the items below, and the earlier files are brought in line by a wording-only Task (M6-03, section 14):
- `docs/design/m4-design.md` 3.2 and AC-1 (the menu row of four): becomes a row of **five** (3.2 here), Skins being the new button. The Aquarium keeps its place and size rules otherwise.
- `docs/design/m2-design.md` 4.2 and 8.4 (the Ocean Book picture "in full art"): the picture is the creature **in the equipped creature set** (7.3 here). The locked silhouette is unchanged.
- `docs/vision.md`: the roadmap gets an M6 row, and the "What the game is not" line about cosmetics is widened from "My Aquarium decoration" to "cosmetics (aquarium decor and skins)" (M6-03). **Pillar 4 and the "In-app purchases: none in v1" row are not touched by this round** (they would be by section 11).

**Rules for this round (Board decisions already taken, kept).**
- **Cosmetic only.** A skin changes how things look. It changes no rule, no score, no physics, no coin income, no difficulty, no drop, no creature size (AC-20 of M4 applies to skins: a seeded level played with the same taps gives the same result in every skin, M6-AC-30).
- **No gacha, no random item, no energy, no lives** (`docs/vision.md`). Every skin has a fixed, visible price or a visible way to earn it. Nothing is random.
- **Coins are earned by playing.** M6 adds **no coin source**; it only adds a second place to spend coins (the first is the aquarium, M4). The daily chest and the ad rules are unchanged (M4 6). **No skin is given for an ad** (decision D10).
- **Rewarded ads only; no purchase of anything for money** (`docs/vision.md`, `AGENTS.md` product rules).
- **One thumb, portrait.** Every control is a tap or a swipe of one finger and sits in the lower half or at a read-only place.
- **No copy of a commercial game.** Set names, themes and looks are our own (Candy Shore, Neon Reef, Twilight Reef, Emerald Cove): no borrowed names, no mascot, no recognisable existing look. The audience is 13 and older, not child-directed (M4 D13): no violence and no weapon cue in any skin, which is also why a "Pirate" set is not in the first plan (3.3).

**Pillar check.** The four pillars are unchanged.
1. *One thumb, instantly readable.* This is the pillar skins can break, so section 4 exists: a skin must keep the size order, the species, the specials, the limit line and the telegraphs readable, and **every skin passes a written checklist with a tool before it ships** (4.8). The Skins screen is one screen with a preview panel, a card strip and one primary button at the thumb. Pillar 1 holds.
2. *Merges feel like a splash.* A merge effect skin changes the **look and the motion** of the splash (its own particle shape, size, count, lifetime and movement, so that each effect is told apart at a glance on a phone, 4.5), inside hard limits: still a short splash around the merge, never longer than 1.2 s, never a flash, never over the score or the HUD, never the sound, never the blue whale's celebration. Pillar 2 holds: a merge is still a splash, and a skin makes it the player's own.
3. *The water moves, the player answers.* Not touched: the tide, the current, the shark, bloom and slack are drawn above every theme and are never skinned (4.4).
4. *Respect the session.* Skins are reached only from the menu, never during a game and never from Game Over, with no pop-up, no "new skin!" interruption, no timer and no limited-time offer. The only prompt is a quiet gold dot on a menu button for a skin the player earned (3.3). Nothing is sold for money in this round.

---

## 1. Scope of this round

In: what can be skinned and what ships first (2), the entry and the screen (3), the readability rules and the test checklist (4), how a skin is got, previewed, bought and equipped (5 to 6), where the equipped skin shows (7), save data (8), tunables and data (9), log (10), the real-money option kept apart (11), feel and sound (12), acceptance criteria (13), the art list and UI list (13.1, 13.2), the task split (14), Board decisions and outside steps (15), open questions (16), and the coin economy check (Appendix A).

Not in: real-money purchases (section 11 only), a skin for an ad, trading or gifting, a random or "mystery" skin, per-creature mixing of two sets, single-creature skins (2.4), seasonal or timed skins, skin-specific sounds or music, an in-game "try it for one game", sharing, ratings, and any change to the pillars. **Not built in the first release but designed here as later waves:** the drop trail, the power-up button skin, the menu theme and the earned "tier looks" (2.3, 14).

---

## 2. What can be skinned

### 2.1 The rule of what a skin may touch

A skin changes **art and colour only**, in places where the art does not carry a rule. The test is one sentence: *if a player must read it to play, it is not skinned, or it is skinned inside strict limits (section 4).* Three things are **never** skinned, in any skin, at any price:

1. **The physics and the sizes.** The bubble (the collider, drawn as a ring, style sheet 2a), the radius and the size chain of `data/balance.json` are fixed. A skin cannot make a creature look bigger or smaller than its size.
2. **The specials and their marks.** Buoy, Pearl and Jellyfish (M2 5) look the same in every skin, so a player can always find the tool in the pile. The same holds for the gift marks, the sparkle ring around Next and every armed-target ring.
3. **The rule signals.** The limit line and its warning pulse, the tide indicator, the current chevrons and streaks, the hungry shark and its marker, the bloom glow and chip, the slack calm, the drop timer ring, the wave meter ring, the goal pill, the blue whale celebration and the wave sweep. A theme or effect is drawn **under** these and never changes them.

### 2.2 The categories

| # | Category | What it changes | Where it shows | Art kind | Ships |
| --- | --- | --- | --- | --- | --- |
| 1 | **Creature set** (`cs_`) | The body art of **all 11 creatures as one themed set** (4.2). The eyes, the bubble and the outline colour are shared. | Every place a creature is drawn: pool, Next, Game Over, goals, Ocean Book, aquarium residents, menu creatures (7) | 11 PNGs per set (the `base` layer) | **Wave 1** |
| 2 | **Pool theme** (`pt_`) | A **scene** of the living pool (style sheet §25): its own **water**, **far** and **mid** layers, plus a tint row for the shared light, sand and swimmers, a swimmer set and the placement of the near plants (4.4). **The glass frame is not themed.** | The endless game; the preview (7.1) | **Three SVGs** (`water.svg`, `far.svg`, `mid.svg`) and a data row; the sand, near plants, swimmers, rays and caustics are the redo's shared art | **Wave 1** |
| 3 | **Merge effect** (`fx_`) | The look and motion of the merge splash: its own particle shape, size, count, lifetime and movement, and up to 3 tints (4.5) | Every merge in a game and the preview | One or two particle textures, a motion profile (`fx` block) and up to 3 tints | **Wave 1** |
| 4 | **Drop trail** (`tr_`) | A short trail behind a falling piece | A game | A particle texture and a tint | Wave 2 |
| 5 | **Power-up button** (`pb_`) | The plate colour and the icon of the round button under Next (SOU-192 icon B, the shell basket) | A game | One icon and a plate tint | Wave 2 |
| 6 | **Menu theme** (`mt_`) | The background and the logo frame of the main menu | The main menu only | One backdrop panel | Wave 2 |

### 2.3 What ships first, and why

**Wave 1 = creature sets, pool themes, merge effects**, in that order of value. **Recommended.**

- **Creature sets** are what the player sees every second and the strongest reason to buy. Their art is a **recolour and one pattern on the existing creature drawings** (same paths, new gradient stops, one clipped pattern; 4.2), so every silhouette is identical by construction, the readability risk is the lowest of any skin, and the art cost is far below a redraw.
- **Pool themes** are the second most seen thing. The pool redo ([SOU-193](/SOU/issues/SOU-193), style sheet §25, on branch `SOU-193-tide-merge-living-pool-background-art`, not yet merged) replaces the code-drawn pool with **image layers**: each scene has its own `water.svg`, `far.svg` and `mid.svg`, and all scenes share `sand`, `near/*`, `swimmers/*`, `sun_rays` and `caustics`, tinted per scene with `modulate` (§25.6). **A pool theme is a scene in that model**: three new SVGs and one tint row, reusing the shared art, so a theme costs three small vector files and no code beyond the redo's own scene loader. **They depend on SOU-193 being approved and on its wiring follow-up Task being merged** (the Task that replaces the code-drawn water, rays, fish and floor in `scripts/game/pool_view.gd` with the §25 layers; D5, task M6-08).
- **Merge effects** are cheap (a few particle shapes, a motion profile and tints), safe (4.5 keeps them short, small, cosmetic and under a readability limit), and give the first affordable skin (150 coins). Each one must be **recognisable at a glance** (SOU-220, 4.5 E7); an effect that looks like Classic's dots is not worth 150 coins.
- **Wave 2** (a Board go-ahead after the phone test): the **drop trail** (new particle code and the most obstructive of the six, so it waits), the **power-up button** (small and seen in a corner, so low value for its Task), the **menu theme** (seen at launch only) and the **earned tier looks** (pool themes earned by clearing a tier, 5.3). The tier looks are **very cheap**: they reuse the 8 tier scenes of the redo as they are (their SVGs, tint rows, swimmer sets and near placements, §25.3 to §25.6), so they need no new art, only data rows and the earn rule. They stay in wave 2 because the Board wants the wave-1 phone test first, not because of cost.

### 2.4 What is deliberately not skinned or not offered

- **Single-creature skins** (one fish alone): **not offered** (decision D2). A mixed pile (one creature in Candy, ten in Classic) breaks the first readability rule of section 4: two pieces of the same size must look the same and two pieces of different sizes must not. One set for all 11, always.
- **Mixing sets** (pick a set per creature): not offered, same reason. It would also need eleven pickers on one thumb-reach screen.
- **Accessories** (hats, glasses, crowns) and a **Pirate** set: not in wave 1. They change the silhouette, which is the thing the species and silhouette tests protect (style sheet 1), and a pirate theme tends toward weapon cues the 13+ audience rule avoids. They are possible later under the silhouette limit of 4.2 (C1) and are not designed here.
- **The creature eyes, the bubble and the creature outline colour** are shared by all sets (4.2): the blink, the eye shift in tilt and the "what you see is the collider" rule are untouched.
- **The Shop, Pause, Game Over, Settings and Levels screens, the HUD, the coin pill and the fan slot icons (Pop, Shrink, Wave)** are never skinned; they are functional UI.
- **Sounds and music**: not skinned.

---

## 3. Where skins are reached

### 3.1 Screen flow

```
Main menu --Skins (row, fifth button)--> Skins --Back--> Main menu
Ocean Book, aquarium and the game show the equipped skin (no button)
```

Skins opens **only from the menu**: not from Pause, Game Over, the map or the Shop. Same reason as the aquarium (M4 3.1): a skin is a place to relax in, not a step of a run, and the Game Over screen is full (revive row, Play again, Home, Shop). The Shop (power-ups, daily chest) is unchanged.

**Why not a tab in the Shop (decision D6).** The Shop screen is full at 1920 (header, chest strip, three 270 px cards, Back; M2 8.3, M4 6.7) and has no room for a tab strip or a Skins row in thumb reach. A Skins screen needs a preview panel as large as the aquarium's tank. A screen of its own, built from the Aquarium's components, is the smaller change. The alternative of a "Skins" button inside the Shop would add a second entry and no room for it.

### 3.2 The menu row grows from four to five buttons

*(Row place, size, label size and the gold dot: replaced by `home-revamp/home-design.md` 2.1, 6.1, 6.4 and 6.5, Board 2026-12-17.)*

M4 3.2 has four 220 × 140 px buttons (Shop, Book, Aquarium, Settings, gaps 24 px). Five buttons in the same row, so nothing else moves:

- Order: **Shop, Book, Aquarium, Skins, Settings**. Each **168 × 140 px**, gaps 28 px (5 × 168 + 4 × 28 = 952 content width). Icon above a short label. Touch minimum stays 136 px tall (and 168 px wide is above 48 dp). The label is "Skins". The fallback label of the Aquarium is "Tank" (already allowed, M4 3.2); if "Settings" does not fit at the label size, `ui-designer` may use the label size one step smaller on all five, never a different row.
- A **gold dot** on the Skins button while an **earned** skin (5.3) has been unlocked and the Skins screen has not been opened since (`[skins] seen_*`, 8.1). **Only an earned skin gives a dot.** A skin becoming affordable gives none (no pressure to spend; pillar 4).
- Focus order of the whole menu: Levels, Play, Shop, Book, Aquarium, Skins, Settings. Play stays the default focus. The row still enters as one element, so the entry step count, the 0.49 s total and the input locks of M3 7.1 do not change. The menu runs nothing: opening Skins starts no game and no clock.
- **Alternative (decision D6):** keep four buttons and open Skins from the Aquarium screen's bottom bar. Rejected as the recommendation because it hides the one feature the Board wants to sell behind another screen. The cost of the five-button row is a re-check of M4 AC-1 (M6-AC-1).

### 3.3 The Skins screen

*(The rectangles, the glass panel, the chips and the bar's look: replaced by `phase3-revamp/phase3-design.md` 2 to 5, Board 2026-12-19; the stack order, one tab per category with content, the first tab on opening, Android Back and the toast stay.)*

All pixel numbers are for the 1080 × 1920 base and are **limits for `ui-designer`**, who fixes exact sizes within them. Every screen is checked at 1080 × 1920, 1080 × 2400 and 1080 × 2640 with the safe-area insets; the extra height of a taller screen goes to the preview panel; the chips, the strip and the bar stay anchored to the bottom. **The layout is the Aquarium screen's (M4 4.1), so the components are reused.**

1. **Header** (y 0 to 150): the title "Skins" and the coin pill (the M2 component) at the top right.
2. **The preview panel** (x 64 to 1016, about y 170 to 1300, a rounded glass panel, the Aquarium tank's frame): shows the selected card, not the equipped one (7.1). It ignores everything but one tap (the replay of 7.1).
3. **Category chips** (about y 1320 to 1416): round chips of at least 96 px, icon only, **one for each category that has content**: in wave 1, **Creatures, Pools, Effects** (three chips). The first is selected on opening; the selected chip is remembered while the screen is open.
4. **Card strip** (about y 1430 to 1710): one row of cards, each about 232 × 280 px with 24 px gaps, scrolling sideways by a swipe (the swipe is the only scroll, as in the aquarium). A card shows the skin's small picture, its name (one line) and its **state** (6.1). The default ("Classic") is the first card of every chip.
5. **Bottom bar** (about y 1730 to 1866, 136 px tall): **Back** (secondary, left) and **one action button** (right, primary size, gold) whose label depends on the selected card (6.2): "Equip", "Equipped" (disabled), "Buy" with the coin icon and the price, or a locked state with the reason.

Cards, chips and the bar are in the lower 30% of the screen (y 1344 and below at 1920), except the chips just above that line (about 69% to 74% of the height, still in the lower third), as in M4 4.1. The preview panel is where nothing but a replay tap lands.

**Android Back:** Skins returns to the menu. One press, one step.

The message toast of M4 4.4 is reused for the one message this screen has, "Not enough coins" (at most 24 characters), shown instead of a shake when the player taps a disabled Buy (6.2).

---

## 4. Readability rules (a must)

These rules are **hard**: a skin that fails one does not ship. They are written so a tool or a QA tester can check each one. The numbers are starting values in `data/balance.json`, group `skins` (9.1). Where a threshold depends on how the Classic art measures, task M6-09 measures Classic first and records the final number in the file (stated per rule).

### 4.1 The invariants (what must always be true on screen)

| # | Invariant | Why |
| --- | --- | --- |
| I1 | **Same size, same look.** Two pieces of the same size always look the same (one set is equipped for all pieces). | The merge rule is "two of a kind". |
| I2 | **Different size, different look.** No two sizes look alike at game size: the bubble size already differs by about 1.3 × per step, and the colours of two neighbouring sizes differ by a measurable amount (C5). | The chain is read by size first and colour second. |
| I3 | **The size order is the bubble.** Every piece has the same bubble ring, drawn at its collider radius. A skin never changes a bubble or a radius. | What you see is what collides. |
| I4 | **The species is recognisable** at 64 px, and the silhouette filled black is the Classic silhouette. | Style sheet section 1, the species and silhouette tests. |
| I5 | **A special is always findable.** Buoy, Pearl and Jellyfish are drawn unchanged, with their own outline, over any skin. No creature skin or theme looks like one (C7, P6). | Players use specials as tools. |
| I6 | **A thing with the thick navy outline is a thing you can act on or that acts on you.** The navy outline `#2B2D42` is used only on pieces, specials, UI controls, and the tank wall. A background never carries it above the sand band (P5). | It keeps the pile readable against the water. |
| I7 | **The rule signals are on top.** Limit line, tide, current, shark, bloom, slack, timer ring: never under, never recoloured (2.1). | They are the water that moves (pillar 3). |
| I8 | **Reduce Motion is honoured** by every skin as by Classic (12.1). | Accessibility rule of M3. |

### 4.2 Creature sets

A set has **11 base layers**, one per creature (`assets/skins/<set_id>/<creature_id>_base.png`, same 512 × 512 canvas, same pivot (256, 256), facing right). **The five layers of a creature stay five**: `bubble_back`, `bubble_front`, `eyes_open`, `eyes_closed` are **shared** with Classic and never skinned; only `base` (body, fins, tail, details) is replaced. So the blink, the eye shift in tilt, the bubble wobble and the squash tweens work unchanged, and **the eyes always sit on top and never run under art** (style sheet 5).

| # | Rule | Value (starting) | How it is checked |
| --- | --- | --- | --- |
| C1 | **Silhouette.** The skin's `base` alpha mask differs from Classic's by at most `skin_silhouette_xor_max` = **0.12** of Classic's mask area (symmetric difference). Wave 1 sets are recolours of the same paths, so the difference is 0 by construction. | 0.12 | Tool (4.8) |
| C2 | **Reach.** Nothing of the skin lies beyond **r 190** of the 512 canvas (style sheet 2a, the creature limit inside the bubble rim). | 190 | Tool |
| C3 | **Outline.** Colour `#2B2D42`, the same width on every creature (13.6 final units, 3.4 % of the collider diameter, style sheet 2a), round joins and caps, one outline per shape. The outline colour is never changed, glowed or doubled. | | Tool (colour on the outer edge) and eye check |
| C4 | **Colour family.** The skin's base colour of each creature keeps its **hue within ±`skin_hue_shift_max` = 25°** of Classic's (hue of HSV), and its **relative luminance within ±`skin_lum_shift_max` = 0.15** of Classic's. A grey creature (Classic saturation under 0.25: the shark) keeps saturation at or under `skin_grey_sat_max` = 0.35. The base keeps **at least 3:1 contrast against the outline** (the existing rule of style sheet 7). **Consequence: no dark or black skin exists in M6** (the navy outline would vanish into it); a "night" look is made with saturation and a light edge, not with a dark body. | 25°, 0.15, 0.35, 3:1 | Tool |
| C5 | **Chain order by colour.** For every pair of **adjacent sizes** the CIE76 colour difference (ΔE) between the two base colours is at least `skin_adjacent_delta_e_min` = **20**, and for **every pair of the 11** at least `skin_pair_delta_e_min` = **12**. M6-09 measures Classic first; if Classic's own minimum is below these numbers the thresholds become 0.8 × Classic's minimum and are written into the file. A skin is never allowed to be **less** distinguishable than 0.8 × Classic. | 20, 12 | Tool |
| C6 | **Pattern.** At most **one pattern** per creature, inside the body outline, whose colour is within ΔE `skin_pattern_delta_e_max` = **30** of the base (it reads as texture, not as a second colour), with marks at least `skin_pattern_mark_min_units` = **10 units** across (smaller marks turn to noise at 64 px) and **never a straight band across the body** (bands are the Buoy's and the clownfish's marks). | 30, 10 | Tool and eye check |
| C7 | **Never a special.** No creature base looks like a special: no **red-and-white banding** (Buoy), no **near-white uniform sphere** (relative luminance 0.85 or more with saturation under 0.10 over more than half the body: Pearl), no **translucent body** (every pixel of the body has alpha 1: Jellyfish) and no dome with hanging tentacles. | | Tool and eye check |
| C8 | **Nothing under the eyes.** No pattern mark, highlight or shade comes within 2 final units of an eye ring (the existing rule of style sheet 5). | 2 units | Tool |
| C9 | **Complete.** A set is **all 11 or nothing** (data check, M6-AC-25). A missing file in a set falls back to the Classic file with no error (`CreatureTextures`), so the game never breaks, and the data check fails the build for the missing file. | | Data check |
| C10 | **Accessories (later waves only).** A part that is not the body (a hat) counts into C1's 0.12 and may not cross C8 or C2. | | Tool |

**The two wave-1 sets (art direction, the `game-artist` fixes the look inside the rules).**
- **Candy Shore.** Pastel: saturation reduced to about 55 to 70 % of Classic's, luminance raised by at most 0.15 (still C4), hue shifted by at most 25° toward warm pink and mint where the species allows, with **one pattern of round "sprinkle" dots** in a lighter tone (C6). Soft, sweet, bright.
- **Neon Reef.** Saturated: saturation raised to near full, luminance unchanged or up by at most 0.15, hues shifted by at most 25° toward electric blue, violet and lime, with a **light edge** (a bright highlight band 6 to 10 units wide just inside the outline on the lower right, a highlight shape and not a pattern) giving the glow. Never darker than C4 allows.

### 4.3 What a set's creatures must not look like (checked by eye, listed for QA)

- A creature that reads as a **different species** (a crab that looks like a puffer) or **another size** (a blob that looks like the next creature up): fails I2/I4.
- Two neighbours whose bodies, with the bubble and outline removed, look identical in greyscale: fails the greyscale item of 4.8 (the size ladder in greyscale: sizes still order by bubble size, and the checklist item records the pairs that are close).

### 4.4 Pool themes

A pool theme is a **scene** of the living pool (style sheet §25) for **the endless pool**. **Classic is the standard scene** (§25.3).

**Painted scenes (SOU-260, Board 2026-12-24).** Every scene, the standard one, the 8 tier scenes and each theme, is **one opaque painted picture**, `scene.webp` in the scene's folder, drawn over the whole water body (1000 × 1500 pool-local, cut at the Tilt surface). It replaces the old `water`, `far`, `mid` and `sand` layers: its own light rays, corals, rocks and sand are painted. Back to front the layers are now: picture, swimmers, rays, caustics, near, pieces, frame. The moving rays and caustics stay only as a soft shimmer over the painted light (low alphas: rays at most 0.3, caustics at most 0.22, no doubled beams), and the near layer keeps the five painted plants (`seaweed_tall`, `seaweed_short`, `kelp_ribbon`, `grass_tuft`, `glow_anemone`), placed at the walls clear of the painted corals and rocks; `coral_fan`, `coral_branch` and `tube_sponge` are no longer placed (their art was removed). A theme owns the three things below and nothing else:

| Part | Layer | What the theme sets | Art |
| --- | --- | --- | --- |
| **Picture** | 1 | One opaque painting, 2 : 3 (the source is 1024 × 1536), lossy WebP | Its own `scene.webp` |
| **Tint row** | swimmers, rays, caustics, near | The `modulate` colour of the **near** plants, and the colour and alpha of the **swimmers**, the **rays** and the **caustics** (the data row keeps a `sand` colour, which is no longer drawn) | Data only |
| **Choices** | swimmers, near | A **swimmer set** (a subset of the 5 swimmers, at most 2 on screen) and the **near placement** (which of the 5 painted plants, at which x, scale and flip, none in x 260 to 740) | Data only |

**The theme reuses** the 5 painted `near/*.png` plants, the 5 `swimmers/*`, `sun_rays.svg` and `caustics.svg`: it tints and arranges them and never redraws them. **The frame is not themed.** `shared/frame.svg` (layer 9) is drawn above the pieces exactly as in Classic and is never tinted (§25.2 row 9); the walls, the floor line and the tank outline are Classic's. (A themed frame would be a separate decision; none is proposed.)

| # | Rule | Value (starting) | How it is checked |
| --- | --- | --- | --- |
| P1 | **Layout is fixed.** The playfield numbers (`pool_width`, margins, `limit_line_height`, wall height) and the position of the walls, the floor and the water surface are Classic's. A theme changes colours and decoration, never geometry. **What you see is what collides.** | | Tool and eye check |
| P2 | **Water readability floor (the §25.1 rule).** In the **play area** (pool-local x 200 to 800, y 0 to 1150, `skin_water_play_area`), the water as drawn (the scene's painted picture since SOU-260, with no swimmer, ray, piece or effect) is **nowhere darker than `#164695`** (`skin_water_floor_color`, relative luminance 0.067, about **1.5 : 1** to the navy outline; calibrated by M6-09 on Classic, was `#1257B3`, the floor stop of the standard scene). **Darker is allowed only at the walls (vignettes) and below y 1150**, never behind the pile, as The Deep, Storm Shelf and Abyss Gate do. Two further limits: **hue 135° to 270°** where saturation is 0.12 or more (`skin_water_hue_min` / `skin_water_hue_max`: green-teal through blue to violet; 135° so that Kelp Reef's top stop `#B4EBC9`, about 143°, passes), and **relative luminance at most 0.85** (`skin_water_lum_max`; Classic's top is 0.71 and the Shallows' top 0.82). **Classic's own scene and all 8 tier scenes must pass the tool** (AC-22). **SOU-260:** the floor is no longer calibrated on the redo's scenes (the painted The Deep and Abyss Gate would lower it for every scene). **The Deep (`t6_the_deep`) and Abyss Gate (`t8_abyss_gate`) are named Board exceptions** (darker than the floor, seen and approved 2026-12-24): their floor is reported, not failed, with every creature's ΔE against their water and the pile pictures of `art_src/review/SOU-260/` as the proof of readability. Every other scene keeps `#164695`. The painted scenes that fail a kept P2 or P3 limit are reported with their values and pictures (SOU-260 hand-off), not loosened, until the Board rules. | see column | Tool (samples a grid over the play area) |
| P3 | **Pieces do not melt into the water.** At the top, the 40 % row, y 1150 and the floor row of the water (the picture's row average over the play area since SOU-260), the base colour of each of the 11 creatures, **in Classic and in each owned set, checked in all of them**, differs from the water by CIE76 ΔE at least `skin_water_creature_delta_e_min` (8.4 in the file). SOU-260: not calibrated down on the painted scenes; a creature under it fails. Named AI-set exceptions (`skin_ai_water_creature_exceptions`, SOU-258) are re-measured on each new picture; both were removed by SOU-260 (Candy shark on Twilight Reef 14.7, Neon plankton on Emerald Cove 19.1). | 8.4 | Tool |
| P4 | **The limit line is untouched.** `#FF5C5C`, dashed, its warning pulse, drawn above everything. Water hue stays at least 60° from red (P2 gives 135° and more). The theme draws **no red, orange or pink shape of more than 12 px** within the band where the limit line can be (the whole water between the lowest and the highest tide, and any level line). The scan runs on the theme **as composed** (its picture plus the tinted shared plants as placed); a pink near plant such as `coral_fan` stands within about 200 px of the floor and so is outside the band, and the tool checks that by position. | 12 px | Tool (colour scan of the band) and screenshot |
| P5 | **Backgrounds are quiet (the §25.1 and §25.2 bands).** **No navy `#2B2D42`** in the picture's play area (I6; sampled on the P2 grid). (SOU-260: the far-layer rule, flat tints at 15 to 45 % opacity, `skin_far_opacity_min` / `_max`, no longer applies: there is no far layer.) **At most 2 swimmers on screen** (`skin_swimmers_on_screen_max`), each tinted toward the water at **0.14 to 0.28 alpha** (`skin_swimmer_alpha_min` / `skin_swimmer_alpha_max`; §25.6 uses 0.16 to 0.24). The tint row never sets a ray or caustic alpha above the standard scene's own (rays 1.0, caustics 0.45, §25.6). **At most 8 near plants** (the standard scene's count), only in the side bands (x 0 to 260 and 740 to 1000, none in x 260 to 740, `skin_near_clear_x`). The play area holds only the water gradient, rays, specks and swimmers: no glow, caustic or plant, which are busy and bright only near the floor and the walls. A theme has **no moving thing the standard scene does not have** (the layers sway, drift and scroll as §25.6 says, nothing more). | 2; 15 to 45 %; 0.14 to 0.28; 8 | Tool (counts, tint row) and eye check |
| P6 | **Floor decoration is behind the pieces and low.** The theme's `mid.svg` stays within §25.1 (at most 216 px above the floor at the walls, 90 px in the middle x 330 to 680, base lines at y 1470, static) and its near plants stay in the side bands. Nothing it draws **looks like a special** (no round red-and-white ring, no white sphere, no dome with hanging tentacles). The shared near plants are the redo's art and are checked once there; a theme's own `mid.svg` and `far.svg` are checked here. | | Eye check |
| P7 | **Overlays stay visible on it.** At least these are checked by screenshot on every theme: the limit line at the lowest and the highest tide, the tide indicator, a Current chevron row, the shark marker, the **bloom glow** (it must still read as a gold-green wash at 25 %), the **slack calm** (the pale wash and the flat surface), the timer ring and the wave meter ring. | | Screenshot (4.8) |
| P8 | **Endless only (decision D5).** The equipped theme is used in the **endless game** and in the preview. **The Climb levels, the Event Maps and the Daily challenge keep their tier scene** (the redo's 8 tier scenes, SOU-193, §25.3). A tier scene is a level's identity and its hazards are tuned and checked against it. **No cheap alternative exists:** the frame is not themed (4.4), so no part of a theme is separable from the scene, and a whole theme in levels would replace the tier scene and double the checks. Not proposed. | | AC |
| P9 | **Size (SOU-260).** A scene is **one picture**, `scene.webp` (opaque, 2 : 3, lossy WebP without visible banding), of at most **350 KB**, and the 11 scene pictures (standard, 8 tiers, 2 themes) at most **3 MB in all** (the keys keep their names: `skin_theme_svg_kb_max` = 350 per picture, `skin_theme_total_kb_max` = 3000 for the 11), plus a data row of under 1 KB. Shipped: 827 KB in all, the largest 118 KB. **Only the shown scene's picture is in memory:** the picture of the scene before is released when the scene changes. | 350 KB / 3 MB | Data check and tool |
| P10 | **The frame, the shared art and the draw order are fixed.** A theme cannot tint or replace `frame.svg`, `sand.svg`, a near plant, a swimmer, `sun_rays.svg` or `caustics.svg`, and cannot change the layer order of §25.2. It may only tint (the row of 4.4) and choose (swimmers, placement). A tint is a `modulate`, so it can darken or colour a white source and never add a shape. | | Data check and eye check |

The two wave-1 themes (painted pictures approved by the Board on 2026-12-24, SOU-260):
- **Twilight Reef**: violet water with pink-violet painted light and painted corals at both walls. Tint row: near `#D0C4F0` (the plants take the violet light), swimmers `#4A3A8A` at 0.16, rays `#E6D8FF` at 0.25, caustics 0.18. Swimmers: jellyfish and ray. Near plants: a tall `seaweed_tall` and a `grass_tuft` at the left wall in front of the rock, a low `seaweed_short` clear of the small coral, and a `seaweed_tall`, `grass_tuft` and `seaweed_short` at the right, never over a coral's middle.
- **Emerald Cove**: green-teal water with golden painted light and mossy pale rocks at the walls. Tint row: near white, swimmers `#1F8A78` at 0.16, rays `#FFF6E0` at 0.25, caustics 0.2. Swimmers: fish and turtle. Near plants: two `seaweed_tall` of different heights at the left wall, one `kelp_ribbon` with a `seaweed_tall` at the right, in front of the rocks, and a `grass_tuft` on each side. It still **looks different from the tier-5 Kelp Reef scene** (bluer-green, rocks instead of a kelp forest).

Neither is dark (P2 floor holds); their P2 hue and luminance results are in the SOU-260 check report.

**Painted-scene exceptions (Board decision 2026-12-24, SOU-260, "Giữ ảnh nền").** The 11 painted pictures stay as approved. The shared limits do not change: P2 floor `#164695`, luminance at most 0.85, hue 135 to 270, P3 at least 8.4; a scene painted later must meet them. The scenes that break one have a row in `skin_painted_water_exceptions` (`data/balance.json`, group `skins`) with only the limits they break, each at its measured value rounded outward (two decimals, hue to whole degrees): `standard` (luminance 0.89; P3 Classic whale 6.41, and, by the Board Operator's reading of the same decision on 2026-12-24, Classic dolphin 8.27 and Neon Reef clownfish 6.90, which the whale had hidden in the report), `t1_shallows` (0.94), `t2_sandbar` (0.94, hue from 133), `t3_tide_pools` (0.87), `t4_open_water` (0.91), `t5_kelp_reef` (0.95, hue from 58; P3 Classic turtle 5.43), `t7_storm_shelf` (floor luminance 0.05), `pt_twilight_reef` (hue up to 337 since SOU-270, was 327), `pt_emerald_cove` (0.98, hue from 53 since SOU-270, was 54). The Deep and Abyss Gate keep their P2 floor exception. `tools/check_skin.gd` holds a scene with a row to its own values (past them it fails), every other scene to the shared limits, and prints every exception it uses.

### 4.5 Merge effects

*(Phase 4 Track B, Board 2026-12-19: Classic's bubble texture and box floor and the redraw of the four effects' textures are in `phase4-revamp/phase4-effects.md` parts 2 and 3; **E1's list of non-skinned bursts is amended by its part 1.6** (the whale's pop, Shrink's ring, the golden pop and the sink take their own numbers, still never skinned); every other rule, number and profile here stays.)*

*(SOU-264, Board 2026-12-24, Phase 4 B5: the four effects take painted textures, and the Board's approval of the old-against-new film covers the tints and fades it was made with, because the blue waves vanished in blue water. Changed: Pearl Shimmer's and Tide Ribbons' `tints`, every motion's `fade_start` (0.7) and `shimmer_alpha_min` (0.85); see "Tints and fades" under the wave-1 table. Classic's peak area for E2 is now measured on `fx_bubble.png`, the texture the game draws. Counts, lifetimes, sizes, speeds and motions are unchanged.)*

A merge effect changes the **look and the motion** of the splash a merge makes (`scripts/game/effects.gd`, `_ring`): the particle shape, size, count, lifetime and movement, and up to three tints. It changes **no game number**: no score, no physics, no sound, no shake, no rule.

**Rule change (SOU-220, Board 2026-12-12).** The first version of this section tied every effect to Classic's numbers (12 particles, 0.6 s, speed 18) and capped each particle at Classic's 208 px² of drawn area. Measured by the Board on the phone, every effect then showed as 2 to 4 px dots that could not be told apart, in the preview and in play ("what is a skin for if every one looks basic"). **Classic stays exactly as it is** (it keeps the `balance.json` numbers `merge_particles` = 12, `merge_particle_lifetime` = 0.6 s, `merge_particle_speed` = 18, and every non-skinned burst keeps using them). **Each paid or earned effect has its own motion profile** (below), recognisable on a phone at a glance, inside the readability limits of E2.

**The motion profile.** Each effect row of `data/skins.json` (except Classic, which has none) has an `fx` block:

| Field | Meaning |
| --- | --- |
| `count` | Particles per merge (an integer, 1 to `skin_fx_count_max`). The same for every merge size (as Classic's 12 is). |
| `lifetime_s` | Seconds from the first frame until the last particle is gone (at most `skin_fx_lifetime_max_s`). |
| `size_px` | `[min, max]`: the displayed side of a particle's texture box, in pixels at 1080 px screen width (it scales with the screen like all UI; `skin_fx_size_min_px` to `skin_fx_size_max_px`). The sizes of the `count` particles are spread **evenly and deterministically** between min and max (particle `i` takes `min + (max - min) * frac(i * 0.618034)`; no random number, so a test and a screenshot repeat). |
| `speed` | In pool units per second (1 unit = `pixels_per_unit`, 10 px at 1080 px width), as `merge_particle_speed` is. What it drives depends on `motion` (table below). |
| `motion` | One of the four kinds below (the only values the data check accepts). |
| `tints` | Stays on the item row (not inside `fx`): 1 to 3 hex colours, particle `i` takes tint `i % tints`. Textures: particle `i` takes texture `i % textures`. |

**The motion kinds.** A particle always **starts on Classic's ring** (the merge piece's own radius around the merge point, particle `i` at angle `i / count` of a full turn, so a ring of `count`) and is on screen **in the first frame** (E5). The per-kind constants are in `balance.json` (`skin_fx_motion_params`, 9.1). `t` is time as a share of `lifetime_s`; every particle also scales its size by the merge-size factor of E3.

| `motion` | Path | Look | `speed` means | Alpha |
| --- | --- | --- | --- | --- |
| `burst_twinkle` | Straight out from the merge point along its angle (ease out, as Classic's), a small rise of 40 % of the travel, as Classic's | Each star **pulses**: its scale runs between `twinkle_scale_min` and `twinkle_scale_max` of its size, `twinkle_cycles` times, while it fades | Total outward travel per second of lifetime (travel = `speed` × `lifetime_s`) | 1 until `fade_start`, then to 0 |
| `pop_fall` | Launched upward within `launch_spread_deg` either side of straight up (angle spread by index), then **falls under gravity** with its highest point at `apex_t` of the lifetime (so gravity = launch vertical speed / (`apex_t` × `lifetime_s`)) | Spins `spin_turns` full turns (direction alternates by index) | Launch speed | 1 until `fade_start`, then to 0 |
| `rise_float` | **Straight up**, slowly and at a constant speed, with a **side sway** (a sine of `sway_units` amplitude, `sway_cycles` cycles) | Bubble-like pearls; a **shimmer highlight**: the alpha swings between `shimmer_alpha_min` and 1 of its value, `shimmer_cycles` times | Rise speed | The shimmer, then to 0 from `fade_start` |
| `orbit_swirl` | **Swirls around the merge point**: it turns `orbit_turns` full turns around it while its radius grows from the ring to the ring + `speed` × `lifetime_s` | Each ribbon is **rotated to face along its path** | Outward radial speed | 1 until `fade_start`, then to 0 |

| # | Rule | Value | How it is checked |
| --- | --- | --- | --- |
| E1 | **Classic keeps Classic's numbers; an effect has its own.** Classic's count, lifetime and speed are `merge_particles` (12), `merge_particle_lifetime` (0.6 s) and `merge_particle_speed` (18) of `balance.json`, and they stay. An effect does **not** read them: it takes `count`, `lifetime_s`, `size_px` and `speed` from its own `fx` block. The ring the particles start on (the piece's radius) is Classic's. A non-skinned burst (the jellyfish dissolve, the blue whale clear, the wave sweep, the Pop power-up, the revive pop, the bloom golden pop, the drop-swap ring) stays Classic's whatever effect is equipped (E4). | | Test and data check |
| E2 | **The splash stays a splash (readability limits).** All are hard limits, a data and tool check (S17): at most `skin_fx_count_max` = **20** particles; a lifetime of at most `skin_fx_lifetime_max_s` = **1.2 s**; a particle of at most `skin_fx_size_max_px` = **64 px** (and at least `skin_fx_size_min_px` = **24 px**, the floor of "recognisable"); **the effect's total drawn area at its peak is at most `skin_fx_peak_area_x` = 6 times Classic's peak** (Classic's peak = `merge_particles` × its measured particle area: since SOU-264 the area of `fx_bubble.png`, the texture the game draws, in Classic's 32 px box at white 1.0, 227.7 px², so 2,732 px² and a limit of 16,394 px²; it was the retired procedural bubble's 208.2 px² at alpha 0.8, 2,498 px² and 14,989 px² as measured (this table said 2,496 and 14,976 from the rounded 208); the area of an effect is the alpha-weighted pixels of each particle's texture at its own displayed size and at the largest scale its motion reaches, summed over all `count` particles; the tool measures it); **no particle is ever further than the piece's radius + `skin_fx_reach_max_px` = 300 px from the merge point** (so a splash never fills the pool; the reach is measured along the motion path, see "Reach" below the wave-1 table, not as `speed` × `lifetime_s`); a texture is at most 128 × 128 px (SOU-221: drawn at 28 to 64 px, so always minified) with alpha at most 0.9 (`skin_particle_texture_max_px`, `skin_particle_alpha_max`). Never: a flash, a full-screen or full-pool effect, a light bloom, a screen-shake change, a number or a "×2" (E4). | 20 / 1.2 s / 24 to 64 px / 6× / 300 px | Tool (S17) and eye check |
| E3 | **Bigger merges are bigger events.** The splash grows with the merge: particle size is the `size_px` value times a **merge-size factor** that rises with the merged piece's radius (`skin_fx_size_small_merge_x` = 0.75 for a piece of radius 42 px or less, up to 1.0 for a piece of radius 120 px or more, linear in between: the two ends of Classic's own `clamp(radius / 120, 0.35, 1.2)` scale), and the ring, the shake and the chord at `big_merge_min_size` = 8 are Classic's. A smaller merge is never drawn bigger than a larger one. The limits of E2 are measured at factor 1.0. | 0.75 to 1.0 | Test and eye check |
| E4 | **Signals are not stolen.** Tints never use the limit-line red `#FF5C5C` or the bloom gold-green wash, and the effect never draws a "×2" mark or a number. The **score pop is not skinned**. The **blue whale celebration, the wave sweep, the revive pop, the bloom pop and the Pop power-up effect are not merge splashes and are never skinned** (they signal a rule). | | Test |
| E5 | **Timing.** The first frame is on the same frame as Classic's, so the feedback is no later: every particle exists on that frame, on the ring, at an alpha of at least 0.5 of its texture's, never faded in. | | Test |
| E6 | **Reduce Motion.** An effect skin shows what Classic shows under Reduce Motion (a plain short fade: `merge_burst`), whatever skin is equipped. The profile is not used at all. | | Test |
| E7 | **Recognisable at a glance (new, SOU-220).** Each effect has its **own particle shape, size range, count, lifetime and motion**, and the shipped effects differ from each other and from Classic in all of these: **no two effects share a `motion`**, no effect uses Classic's `motion` (an even ring with a rise and a shrink) and no two effects have both the same `count` and the same `lifetime_s`; every effect's smallest particle (`size_px` min, at merge-size factor 1.0) is at least `skin_fx_size_min_px` (24 px, about twice the 14 px of Classic's bubble at a clownfish merge); each effect's textures are cropped so that **the visible shape fills at least 85 % of the longer side of the texture** (so `size_px` is what the player sees, not an empty box, see 13.1). A new effect that fails this is not a skin worth 150 coins. | | Data check (motions and counts), eye check on the phone (the Board's own test: the four effects and Classic named correctly from a still of the first 0.3 s, five of five testers) |
| E8 | **Layering.** The particles are drawn **above the water and every piece, and below the HUD, the score pop, the limit line's band and every telegraph** (so an effect can never hide a rule signal for longer than its lifetime). They never receive input. | | Eye check |

**Wave-1 effects (starting values, tuned after the phone test, task M6-13).** They are the rows of `data/skins.json`; the *look* is the art's, the *motion* is this table's:

| Effect | `motion` | `count` | `size_px` | `lifetime_s` | `speed` | What the player sees |
| --- | --- | --- | --- | --- | --- | --- |
| **Sparkle Burst** (bought, 150) | `burst_twinkle` | 14 | 36 to 48 | 0.9 | 20 | Warm gold and white **stars** burst outward and each pulses bigger and smaller while it fades |
| **Confetti Pop** (bought, 150) | `pop_fall` | 18 | 28 to 36 | 1.1 | 44 | Square **confetti** and spiral streamers pop up, then falls under gravity, spinning |
| **Pearl Shimmer** (earned, 5.3) | `rise_float` | 10 | 30 to 44 | 1.2 | 10 | White and pink **pearls** float up slowly like bubbles, swaying a little, glinting |
| **Tide Ribbons** (earned, 5.3) | `orbit_swirl` | 6 | 48 to 64 | 1.0 | 14 | Few, large foam-white and sea-green **waves and ribbons** swirl once around the merge point and out, facing along their path |

**Tints and fades (SOU-264, the Board's film of 2026-12-24).** The textures are neutral grey (white to dark grey, the painted shading and outline), so a tint is a multiply that colours the light areas and keeps the outline dark.

| Effect | `tints` (`data/skins.json`) | `fade_start` (`skin_fx_motion_params`) | Other |
| --- | --- | --- | --- |
| Sparkle Burst | `#FFC933`, `#FFFFFF`, `#FFE9A8` (unchanged) | 0.7 (was 0.4) | |
| Confetti Pop | `#4FC3F7`, `#B388FF`, `#FFD166` (unchanged) | 0.7 (unchanged) | |
| Pearl Shimmer | `#FFFFFF`, `#FFB3D4` (were `#F4F7FF`, `#FFD6E8`) | 0.7 (unchanged) | `shimmer_alpha_min` 0.85 (was 0.6): the glint stays a glint, the pearl never half vanishes |
| Tide Ribbons | `#F2FEFF`, `#8CF7D6` (were `#4DA6E8`, `#7FE3C8`: blue waves vanished in blue water) | 0.7 (was 0.6) | |

With `fade_start` 0.7 every effect holds its full alpha for 70 % of its lifetime and fades over the last 30 %, so the painted shapes are seen; the lifetimes do not change, so nothing stays longer.

For comparison, Classic is 12 small bubbles, 0.6 s, no motion beyond an outward ease and a shrink, at 18 to 38 px of drawn box (`fx_bubble.png` at `max(18, 32 × clamp(r / 120, 0.35, 1.2))` px, drawn white 1.0, the texture's own alpha at most 0.9; Phase 4 part 2).

**Expected drawn area at peak** (a design estimate, the tool in M6-09 measures it; it assumes the re-cropped textures of E7 with a fill of about 0.35 for the star, 0.7 for confetti and pearls, 0.3 for the ribbons, the mean particle size and the largest twinkle scale): Sparkle Burst about 12,400 px², Confetti Pop about 12,900, Pearl Shimmer about 8,100 and Tide Ribbons about 5,600, against the limit of 14,976. **If the tool measures an effect above the limit, lower its `size_px` maximum or its `count` first** (the Board's rule is the limit, not these four numbers).

**Reach (how S17 measures it; decided in the SOU-220 review).** The reach of an effect is **the largest distance from the merge point, minus the piece's radius, that a particle reaches along its motion path during `lifetime_s`** (in px at 1080 px width, at the largest merge-size factor 1.0 and the worst angle), and it must be at most `skin_fx_reach_max_px` (300). This is what E2 limits. It is measured **from the merge point, not from where the particle started**: a ribbon that turns a full circle is back near its start but far from it half way round, and only its distance from the merge point says how much of the pool it covers. It is also **not** `speed` × `lifetime_s`: for `pop_fall` that product (44 × 1.1 × 10 = 484 px) is the length of the launch line, which gravity bends back long before the end. The tool computes it per kind from the formulas (`P` = 10 px per unit; `L` = `lifetime_s`), or samples the path at 60 steps and takes the maximum of |position − merge point| − radius. The two methods are not identical: the formulas are exact for `burst_twinkle` and `orbit_swirl` and are **safe upper bounds** for `pop_fall` and `rise_float` (the distance from the launch point is at least the distance from the merge point minus the radius), so a sampled value is **at most** the formula value, and the tool may use either:

| `motion` | Reach |
| --- | --- |
| `burst_twinkle` | The end of the travel, straight up (the worst angle, because the 40 % rise adds to it): 1.4 × `speed` × `L` × `P` |
| `pop_fall` | (upper bound) The largest distance from the launch point over the flight at the widest launch angle (`launch_spread_deg`), with the vertical launch speed `v·cos(spread)`, gravity = that speed / (`apex_t` × `L`) and the horizontal speed `v·sin(spread)`, where `v` = `speed` × `P` |
| `rise_float` | (upper bound) `speed` × `L` × `P` straight up, plus `sway_units` × `P` sideways |
| `orbit_swirl` | The radial growth only (a particle circles but never leaves its radius): `speed` × `L` × `P` |

Expected values for the four starting profiles (they pass with room): Sparkle Burst 1.4 × 20 × 0.9 × 10 = **252 px**; Confetti Pop about **265 px** (at 30° to the side: launch 440 px/s, apex at 0.44 s, the end point about 242 px to the side and about 105 px below the start); Pearl Shimmer 10 × 1.2 × 10 + 6 = **126 px**; Tide Ribbons 14 × 1.0 × 10 = **140 px**. These are the formula values; a sampled path gives the same for Sparkle Burst and Tide Ribbons and the same or less for Confetti Pop and Pearl Shimmer. The piece's radius is already taken off, so each value is compared with 300 as it stands.

### 4.6 Drop trail, power-up button, menu theme (wave 2, rules fixed now so the art is briefed once)

- **Drop trail.** At most 8 particles live at once, alpha at most 0.5, lifetime at most 0.3 s, only while a piece is falling (from the drop to its first contact), **no more than the piece's own radius wide**, drawn **behind** every piece, never over the limit line's band at the top of the pile after the piece lands, no trail on a special, and no trail at all under Reduce Motion. A trail may never hide the next target spot: nothing is drawn below the falling piece.
- **Power-up button.** *(The Classic plate and fan icons: `phase4-revamp/phase4-screens.md` 4.2 items 8 and 9, Board 2026-12-19; the never-skinned rule stays.)* Still one round 132 px button in its place; the wave-meter ring (12 px, gold, filling clockwise), the gold dot, the 40 % dim and the fan slots (**Pop, Shrink, Wave icons are never skinned**) are unchanged. The skin supplies a plate tint (plate opacity at most 70 %, M2 8.2) and the button icon. The icon keeps the **same silhouette class** as the SOU-192 icon (a container shape, not a star or a plus) and is **drawn from the same viewbox and weight** so a player still reads "power-ups".
- **Menu theme.** One backdrop and a logo frame colour on the main menu. The title, the best score, Levels, Play and the five-button row keep their places, sizes, labels and contrast (text at least 4.5:1 against what is behind it); the menu creatures use the equipped creature set.

### 4.7 What an equipped skin does to the screens that are not the game

The Shop, Pause, Game Over, Settings, the Levels screen, the Ocean Book frame and the aquarium tank frame are unchanged. Only the **creature art inside them** follows the equipped creature set (7.2). The coin pill, the buttons and every text are never skinned.

### 4.8 The checklist for every new skin (a must, QA and a tool)

A skin is **not merged** until its Task shows this table filled, with the screenshot evidence in `art_src/review/<TASK-KEY>/`. "Tool" is the headless check of task M6-09 (`tools/check_skin.gd`); "Eye" is a screenshot at the stated size.

| # | Check | Applies to | Method | Pass |
| --- | --- | --- | --- | --- |
| S1 | Silhouette XOR to Classic at most 0.12 for each of the 11 | Creature set | Tool | all 11 pass |
| S2 | Reach inside r 190; nothing under an eye (2 units) | Creature set | Tool | all 11 pass |
| S3 | Outline colour and width unchanged | Creature set | Tool + eye at 400 % | pass |
| S4 | Hue ±25°, luminance ±0.15, grey stays grey, 3:1 to the outline | Creature set | Tool | all 11 pass |
| S5 | Adjacent-size ΔE at least 20 and all-pairs ΔE at least 12 (or 0.8 × Classic) | Creature set | Tool | pass |
| S6 | Pattern: one, ΔE ≤ 30, marks ≥ 10 units, no straight band | Creature set | Tool + eye | pass |
| S7 | Not a special: no red-and-white banding, no white sphere, no translucent body | Creature set | Tool + eye | pass |
| S8 | **Species test at 64 px** on the water of Classic and of every owned theme: each of the 11 is named correctly | Creature set | Eye (the 64 px ladder) | 11 of 11 |
| S9 | **Silhouette test**: the 11 filled black equal Classic's silhouettes | Creature set | Tool | pass |
| S10 | **Size ladder** at game size: all 11 in one row pair, in order, bubbles touching as in the mock; a **greyscale copy** of the ladder: the size order is still plain | Creature set | Eye | pass |
| S11 | **Pile test**: the mock pile of seven resting pieces plus Buoy, Pearl and Jellyfish, in this skin, at 1080 × 1920, 2400 and 2640: every piece and every special is findable | Creature set, pool theme | Eye | pass |
| S12 | **Human test**: five testers see the pile for five seconds; each names the largest piece and the Buoy | Creature set (first set only) and each theme | Eye | 5 of 5 (the vision's own bar) |
| S13 | Water rules P2 (play-area floor `#164695`, calibrated by M6-09 on Classic (was `#1257B3`), hue, luminance) and P3 on the theme's top, 40 % stop, y 1150 and floor stop | Pool theme | Tool | pass |
| S14 | Limit line, tide indicator, current, shark marker, bloom, slack, timer ring and meter ring visible on the theme (P7) at the lowest and highest tide | Pool theme | Eye | pass |
| S15 | No red / orange / pink shape over 12 px in the limit-line band (P4); no navy in the three SVGs, far at 15 to 45 %, at most 2 swimmers at 0.14 to 0.28, at most 8 near plants outside x 260 to 740 (P5) | Pool theme | Tool + eye | pass |
| S16 | The theme's `mid.svg` and `far.svg` do not look like a special and stay within the §25.1 heights (P6); the frame, shared art and layer order are unchanged (P10) | Pool theme | Eye + data check | pass |
| S17 | The `fx` motion profile is within the limits: count at most 20, lifetime at most 1.2 s, particle size 24 to 64 px, peak drawn area at most 6 times Classic's, reach (the farthest point of its motion path, 4.5 "Reach") at most 300 px, a known `motion` (E1, E2); distinct from the other effects and Classic (E7); first frame on the same frame as Classic's (E5) | Merge effect | Tool + Test | pass |
| S18 | Tints avoid `#FF5C5C` and the bloom wash; no number, no "×2", no flash (E4) | Merge effect | Test + eye | pass |
| S19 | Reduce Motion shows Classic's fade (E6) | Merge effect, trail | Test | pass |
| S20 | Equipped in a seeded level: the same result as Classic (M6-AC-30) | All | Test | pass |
| S21 | Size on disk within the budget of 13.1 | All | Data check | pass |

**AI creature sets (SOU-258).** Candy Shore (`cs_candy_shore`) and Neon Reef (`cs_neon_reef`), and any set listed in `art_src/skins_ai/eyes.json`, are their own drawings with their own eyes, not recolours of Classic. S4 and S6 are not applied to them (reported SKIP). **Board decision 2026-12-24, after seeing the sets in the running game: "Giữ ảnh, chỉnh quy tắc"** (keep the 22 images, change the rules). The rules below change for the AI sets only; **Classic and any recolour set keep every rule and value of the table.** The art is never edited or re-exported to pass a check. The values are new keys of `data/balance.json`, group `skins`:

- **S3** (`skin_ai_ring_dark_tolerance`, 0.50): the edge ring (2 to 6 px inside the silhouette edge) must be **dark**, not navy: its share of pixels with L* ≤ 30 is at least Classic's share for the same creature minus 0.50. The value is the worst measured gap on the shipped sets (Candy Shore puffer: 0.517 against Classic's 0.971, gap 0.453), rounded up to the next 0.05. The inner navy lines are not compared.
- **S5** (`skin_ai_adjacent_delta_e_min`, 6.0): the 11 shipped images are compared with each other (mean CIE Lab of each base's interior). Adjacent sizes differ by at least ΔE 6.0 (measured minimum 6.4, Neon Reef clownfish–puffer). The all-pairs rule is unchanged. The tool always prints the three closest pairs of each set and the dolphin–blue whale pair.
- **S7** (`skin_ai_translucent_edge_px`, 3): translucent pixels within 3 px of the silhouette edge are the resize's antialiasing and are ignored. Any pixel deeper inside that is not fully opaque still fails (Jellyfish). Board exception 2026-12-25 (SOU-270, `skin_ai_translucent_px_exceptions`): only the one outline pixel of the Neon Reef crab at (150, 281) (alpha 245) and of the octopus at (150, 352) (alpha 247).
- **S9** (`skin_ai_silhouette_64_max`, 0.05): the filled 64 px silhouette may differ from Classic's by at most 0.05 (measured maximum 0.045). Board exception 2026-12-25 (SOU-270, `skin_ai_silhouette_64_exceptions`): the Neon Reef shrimp only, at its measured 0.0571 (57 of 999 cells).
- **S13** (`skin_ai_water_creature_exceptions`): the creature–water minimum stays 8.4. Two named exceptions, each with its measured value as the floor: Candy Shore shark on `pt_twilight_reef` (6.4) and Neon Reef plankton on `pt_emerald_cove` (7.4). Both themes get new pictures in SOU-260, which measures them again and removes the exceptions if it can.

**Brighter Neon Reef and lighter theme waters (SOU-270, 2026-12-25).** The 11 Neon Reef creatures and the `pt_twilight_reef` and `pt_emerald_cove` waters are the brighter SOU-268 art; the shrimp, dolphin and whale have the new SOU-271 colours (Board: "Đổi màu 3 con", then "Duyệt, đưa vào game"), so they read on the standard water and the shrimp no longer looks like Candy Shore's. Neon Reef is no longer a dark set: the closed-eye lash is navy `#2B2D42` like Classic on 10 creatures (3.5:1 to 12.4:1); only the blue whale keeps the light `#EAF6FF` (6.3:1; navy 1.97:1 on its deep blue). Its eye fill ignores skin darker than value 0.45, as Classic and Candy Shore (0.12 was for the dark bodies). The dolphin's skin is itself near-white, so its eye data names `white_sat` 0.03 (`art_src/skins_ai/eyes.json`): only near-pure white counts as an eye highlight there. The shared limits did not change; the Board's exceptions of 2026-12-25 are the S7 pixels and the S9 shrimp above and the two widened hue rows of the painted-scene exceptions.

---

## 5. How a player gets skins

### 5.1 The three ways, and what each is

| `sold_for` | Meaning | Example |
| --- | --- | --- |
| `default` | Free, owned from the first launch, the "Classic" of each category | Classic set, Classic pool, Classic splash |
| `coins` | Bought with coins at a fixed visible price (5.2) | Candy Shore, Twilight Reef, Sparkle Burst |
| `earned` | Unlocked by a visible achievement, never for sale (5.3) | Pearl Shimmer, Tide Ribbons |

`sold_for` also has a reserved value `money` that **no M6 data may use** (a data check fails the build if it does, M6-AC-27) so nothing can be sold for money by accident before the Board decides (11).

### 5.2 Coin prices (wave 1)

| id | Name | Category | Price |
| --- | --- | --- | --- |
| `cs_classic` | Classic | Creature set | free (default) |
| `cs_candy_shore` | Candy Shore | Creature set | **800** |
| `cs_neon_reef` | Neon Reef | Creature set | **800** |
| `pt_classic` | Classic | Pool theme | free (default) |
| `pt_twilight_reef` | Twilight Reef | Pool theme | **400** |
| `pt_emerald_cove` | Emerald Cove | Pool theme | **400** |
| `fx_classic` | Classic | Merge effect | free (default) |
| `fx_sparkle_burst` | Sparkle Burst | Merge effect | **150** |
| `fx_confetti_pop` | Confetti Pop | Merge effect | **150** |
| `fx_pearl_shimmer` | Pearl Shimmer | Merge effect | earned (5.3) |
| `fx_tide_ribbons` | Tide Ribbons | Merge effect | earned (5.3) |

**The price scale (one rule): a creature set is 800, a pool theme 400, a merge effect 150, a drop trail 120, a power-up button 120, a menu theme 300.** The order follows what the player sees: the creatures all game (800), the pool all game but only in the endless mode (400), a splash for a moment (150). A later set or theme is a data and art Task, priced by the same scale. The wave-1 coin total is **1,600 + 800 + 300 = 2,700 coins** (data check, M6-AC-26), about the size of the aquarium catalogue (2,800); Appendix A checks both against the income.

### 5.3 Earned skins (achievements, tiers, events)

An earned skin is **owned if and only if its condition holds**, derived from saves the game already keeps, so it can never disagree with them (the rule M4 2.5 uses for trophies). Nothing about ownership of an earned skin is saved; only the "seen" dot is.

| Skin | Condition | Source of truth |
| --- | --- | --- |
| `fx_pearl_shimmer` | **Ocean Book complete**: all 11 entries unlocked (the player has made a blue whale) | the Ocean Book flags (`m2-design.md` 10.1) |
| `fx_tide_ribbons` | **All 12 Event Maps cleared** | `[events] c_E_01` to `c_E_12` (`m5-design.md` 7.1) |
| *Wave 2:* `cs_golden_tide` (a gold-edged creature set) | **All 120 climb stars** | the `[levels]` star masks |
| *Wave 2:* `pt_tier_1` to `pt_tier_8` (tier looks) | **Clear all five levels of a tier** (the trophy bit, `tiers_paid`) | `[climb] tiers_paid` |

- **Earned skins cannot be bought** with coins and (11) cannot be bought with money. That is the point: a mark of play that no spending gives.
- The **unlock moment** is silent in a game (no toast during play, pillar 4). The Skins button on the menu gets the **gold dot** (3.2); on the Skins screen the new card has a small "new" mark until it is selected once (`seen_*`).
- The locked card shows the **condition in one line of at most 24 characters** ("Finish the Ocean Book", "Clear all 12 Event Maps") and, where it is a count, a small progress ("7 / 11", "5 / 12") (6.1).
- "Clear level progress" (M3 9.3, debug) can make an earned skin unowned again; if it was equipped it falls back to the default of its category on the next load (8.2). "Reset progress" removes everything.
- **Tier looks (wave 2)** reuse the per-tier pool scenes of the redo as earned pool themes for the endless game. They need no new art (their SVGs, tint rows, swimmer sets and near placements are the redo's, §25.3 to §25.6) but need SOU-193 approved and its wiring follow-up merged (2.3), so they are wave 2 (decision D1). Each tier look must pass the same tool as a bought theme (P2: Kelp Reef passes with the 135° hue limit, and the dark tiers are dark only at the walls and the floor).

### 5.4 No skin for an ad, no skin from the chest

No skin is given, discounted or unlocked by a rewarded ad (decision D10). It would be a new ad placement, a new AdMob unit and a new Board approval (`AGENTS.md` rule 3), and "watch ads to unlock" turns the ad interface into a skin farm. The daily chest (40 coins) is the only ad-linked coin and is unchanged.

---

## 6. Buying, previewing and equipping

### 6.1 Card states

*(The Look column: replaced by `phase3-revamp/phase3-design.md` 4.1 and 5, Board 2026-12-19; the states, what a tap does and "a tap on a card never buys" stay.)*

| State | Look | A tap does |
| --- | --- | --- |
| **Equipped** | Gold ring on the card, a small check | Selects it (the preview shows it); the action button reads "Equipped" (disabled) |
| **Owned** (not equipped) | Normal | Selects it; the action button reads "Equip" |
| **For sale, can afford** | The coin icon and the price | Selects it (preview only); the action button reads "Buy ◉ price" |
| **For sale, can't afford** | Greyed, price in the "short" colour | Selects it (preview works); the action button is greyed and reads the price in the "short" colour |
| **Earned, locked** | The silhouette (the picture tinted `#2B2D42`, as the book), a lock, the one-line condition and the progress | Selects it (a preview of a locked earned skin **is allowed**, so the player sees the prize); the action button is disabled and reads the condition |
| **New** (earned, unseen) | A small gold "new" mark | As Owned; the mark clears when selected |

**A tap on a card never buys.** Buying is always the action button.

### 6.2 Preview, buy, equip (exact)

1. **Preview.** A tap on a card selects it and the preview panel shows it at once (7.1). The equipped skin is not changed. Leaving the screen with something selected but not equipped changes nothing.
2. **Buy** (`sold_for` coins, not owned, enough coins): the action button reads "Buy ◉ 800". One tap on it: the coins are subtracted and saved in **one write** with `own_<id>` and the equip (8.2), the card shows Equipped, the preview plays the pop (12), the coin pill counts down in 0.3 s. **No confirm dialog**: the preview-then-button is the two-step. **The skin is equipped on purchase** (the player has just looked at it).
3. **Can't afford:** the button is greyed with the price in the short colour. A tap on it shows the toast "Not enough coins" and shakes the coin pill; nothing is spent.
4. **Equip** (owned, not equipped): one tap on "Equip": `eq_<category>` is set and saved at once, the card shows Equipped.
5. **Unequip.** There is no unequip button: **equipping the Classic card is the unequip** of that category. The default is always owned.
6. **No refunds, no selling back, no trade**, as in the Shop and the aquarium.
7. **One equipped skin per category** (one set, one theme, one effect, later one trail, one button, one menu theme). The four categories are independent: any set can be used with any theme and any effect, and the checklist (4.8) covers each alone, and "set × theme" is checked by P3.
8. **When it takes effect.** The equipped ids are read when a game or level starts, and when the menu, the Book and the aquarium open. A skin **never changes during a game** (the Skins screen is menu-only, 3.1).
9. **Max coins:** the balance is clamped 0 to 99,999 (M2 2.1), no change.

### 6.3 Who can see what is locked

The player always sees every skin that exists in the shipped data (no hidden catalogue). A skin whose art is missing from the build has no card (M4 AC-7's rule). Nothing is "coming soon": no card for a skin that is not in the build.

---

## 7. Where the equipped skin shows

### 7.1 The preview panel

*(The creature grid's bubbles and 128 px size, and the panel's plate: replaced by `phase3-revamp/phase3-design.md` 3, Board 2026-12-19; the fixed positions, the 4-4-3 grid, the 1.6x tap, the pool tableau and the close-up rules stay.)*

The panel is **not physics** (no engine run, no random number): it draws a fixed picture from a list of positions in `data/skins.json` (`preview`, from `art_src/mockups/game-screen.svg`), so it is identical on every device and testable.

| Category | The preview shows |
| --- | --- |
| **Creature set** | The **creature grid** (Board change, SOU-212, replacing the true-relative-size ladder): all 11 creatures of the selected set at the **same size** (a bubble of 128 px at 1080 px panel width, smaller only when the panel is too short for three rows), in a **4-4-3 grid** in size order, plankton to blue whale, bubbles included, so the small ones read as well as the big ones. A tap on a creature squashes it (`land_squash`) and **enlarges it to 1.6x** inside its cell; a second tap, or a tap on another creature, sets it back. The player sees the whole chain in the skin before buying. The grid is fixed by the code (4, 4, 3), so `data/skins.json` holds no `rows` list for it. |
| **Pool theme** | The pool with the selected theme's scene drawn (its water, far, mid, swimmers, rays, sand, caustics and near plants, under Classic's frame) at the panel's width, with the **limit line**, the tide indicator, **seven resting pieces** (equipped set) and **one Buoy, one Pearl and one Jellyfish**. So readability is visible before purchase. |
| **Merge effect** | A **close-up** of the merge: the same pool (equipped theme) with two resting crabs, **zoomed to `skin_preview_zoom` = 2x on the merge point** (the window is half the frame's width and height, centred on the clownfish's position in `data/skins.json`, and shifted to stay inside the frame; the splash is clipped to the panel), so the particles are as big on screen as they are in play on a phone. The pair **merges into a clownfish with the selected effect automatically**, and the pieces are reset and the merge **replays every `skin_preview_replay_reset_s` (1.2 s) for as long as the Effects tab is open** (selecting another card restarts the replay of that card at once). **A tap anywhere in the panel replays it at once** (a tap during a replay restarts it). Under Reduce Motion the fade of E6 plays and the replay is not repeated automatically (it plays on selecting a card and on a tap). The replay stops when the tab is closed or the Skins screen is left. |

### 7.2 Where the creature set applies

**Everywhere a creature is drawn,** by one route (`CreatureTextures`, which takes the equipped set id): the pool pieces, the Next porthole, the waiting piece, the Game Over "largest creature", the goal pills ("Make a Turtle"), the level start card, the Ocean Book (7.3), the aquarium residents and the menu creatures, the Skins preview. **Not** the fan slots, the shark event art, the specials, or any other piece of UI art. The creature silhouettes on locked Book cards are Classic's (identical by C1).

An AI creature set (SOU-258, 4.8) draws its own base **and its own eyes** everywhere above: `CreatureTextures` loads a set's base, open eyes and closed eyes as one group, and if any of the three is missing it uses Classic's base and eyes together, never a set's base with Classic's eyes. The silhouettes of an AI set may differ from Classic's within the AI-set S9 value of 4.8 (Board decision 2026-12-24); the collider is Classic's in every set.

### 7.3 What the Ocean Book shows

- Each **unlocked page** shows the creature **in the equipped creature set** (the picture and the list card), so the book is the player's own collection as they chose to see it.
- **Locked pages** show the silhouette tinted `#2B2D42` exactly as now (the silhouette is Classic's by C1).
- The book's numbers, rewards and facts do not change. **Completing the book earns Pearl Shimmer** (5.3): on the page header "11 / 11" nothing else is added; the player finds the skin by the gold dot on the menu button. The Book never shows a skin price.
- **Optional, wave 2 (not wave 1):** a small row of "looks" chips under the fact on an unlocked page, one per owned set, that previews that set on this page's picture only (it equips nothing). Not specified further.

### 7.4 The aquarium

The residents (M4 2.3) swim in the **equipped creature set**. Decor, backdrops and trophies are unchanged. A pool theme does not affect the tank (the backdrop is the aquarium's own choice).

---

## 8. Save data

### 8.1 `progress.cfg`, version 5

`user://progress.cfg` (M2 10.1, M3 9.1, M4 8.1, M5 7.1) gets `version=5`. A version 1 to 4 file loads as it is: everything kept, the new section defaults, the next write saves version 5. Unknown keys are kept. The write, the `.bak`, the clamping and the "bad file" rules are unchanged.

```ini
[meta]
version=5

[skins]
own_cs_candy_shore=false   ; one own_<id> per coin-priced skin in data/skins.json
own_cs_neon_reef=false
own_pt_twilight_reef=false
own_pt_emerald_cove=false
own_fx_sparkle_burst=false
own_fx_confetti_pop=false
eq_cs="cs_classic"         ; the equipped skin of each category (default = the category's "default" skin)
eq_pt="pt_classic"
eq_fx="fx_classic"
seen_fx_pearl_shimmer=false   ; one seen_<id> per EARNED skin: has the "new" mark been cleared (3.2, 5.3)
seen_fx_tide_ribbons=false
```

### 8.2 Rules

- **Earned skins are not stored as owned** (5.3): ownership is derived from the Ocean Book flags, the `[events]` and `[levels]` keys and `[climb] tiers_paid`. Only `seen_*` is stored.
- **Coin skins** are stored as `own_<id>`. A key for an unknown id is kept (a later build may know it) but ignored. A default skin needs no key.
- **Clamping on load.** `eq_<category>` that names an unknown id, a skin of another category, or a skin that is **not owned** (a coin skin with `own_` false, an earned skin whose condition no longer holds) is **replaced by the default of that category, silently**. Booleans are clamped.
- **Writes** (each one synchronous save): a purchase (coins, `own_<id>` and `eq_<category>` in **one** write), an equip, opening the Skins screen after an earned skin was unlocked (`seen_*`).
- **Reset.** "Reset best score" touches none of this. The developer "Reset progress" deletes the file and its `.bak` (the skins with it). New developer buttons (debug builds only, with the others of M2 10.3, M3 9.3, M4 8.1): **Own all skins** (sets every `own_`; it does not touch earned conditions), **Unlock all earned skins** (sets the saves' conditions as "Unlock all levels" does, only for skins), **Reset skins** (`[skins]` only).
- *Note (SOU-272, Board 2026-12-25): "Reset best score" is removed from Settings in every build: no row, no confirm, no "Best score reset." line, no request. The best score is still saved and shown and only a game raises it. Text in this document that still names the button is superseded.*
- Nothing in this file is sent anywhere. The save is on the device only (no account, no cloud save; M4 6.11).

---

## 9. Tunables and data

### 9.1 `data/balance.json`, group `skins` (added by task M6-02; this Task does not touch the data)

| Key | Start | Reason |
| --- | --- | --- |
| `skin_silhouette_xor_max` | 0.12 | 4.2 C1 |
| `skin_reach_max` | 190 | 4.2 C2 (canvas units) |
| `skin_hue_shift_max` | 25 | 4.2 C4 (degrees) |
| `skin_lum_shift_max` | 0.15 | 4.2 C4 |
| `skin_grey_sat_max` | 0.35 | 4.2 C4 |
| `skin_outline_contrast_min` | 3.0 | 4.2 C4 (style sheet 7) |
| `skin_adjacent_delta_e_min` / `skin_pair_delta_e_min` | 13.0 / 12 | 4.2 C5, calibrated by M6-09 on Classic (adjacent was 20 at the start; pair kept at 12) |
| `skin_pattern_delta_e_max` / `skin_pattern_mark_min_units` | 30 / 10 | 4.2 C6 |
| `skin_eye_clearance_units` | 2 | 4.2 C8 |
| `skin_water_floor_color` | `#164695` | 4.4 P2 (the §25.1 readability floor, about 1.5 : 1 to the navy outline), calibrated by M6-09 on Classic (was `#1257B3` at the start) |
| `skin_water_play_area` | x 200 to 800, y 0 to 1150 (pool-local) | 4.4 P2 (§25.1) |
| `skin_water_hue_min` / `skin_water_hue_max` | 135 / 270 | 4.4 P2 (135 admits Kelp Reef's top, about 143) |
| `skin_water_lum_max` | 0.85 | 4.4 P2 (Classic's top 0.71, Shallows 0.82), calibrated by M6-09 |
| `skin_water_creature_delta_e_min` | 8.4 | 4.4 P3, calibrated by M6-09 on Classic (was 12 at the start) |
| `skin_limit_band_warm_px_max` | 12 | 4.4 P4 |
| `skin_far_opacity_min` / `skin_far_opacity_max` | 0.15 / 0.45 | 4.4 P5 (§25.1) |
| `skin_swimmers_on_screen_max` | 2 | 4.4 P5 (§25.2) |
| `skin_swimmer_alpha_min` / `skin_swimmer_alpha_max` | 0.14 / 0.28 | 4.4 P5 (§25.5, §25.6) |
| `skin_near_count_max` / `skin_near_clear_x` | 8 / 260 to 740 | 4.4 P5 (§25.4) |
| `skin_theme_svg_kb_max` / `skin_theme_total_kb_max` | 60 / 150 | 4.4 P9, calibrated by M6-09 |
| `skin_particle_texture_max_px` / `skin_particle_alpha_max` | 128 / 0.9 | 4.5 E2 (a texture file, not the displayed size) |
| `skin_fx_count_max` | 20 | 4.5 E2 (SOU-220; replaces "the count equals Classic's") |
| `skin_fx_lifetime_max_s` | 1.2 | 4.5 E2 (replaces "the lifetime equals Classic's 0.6 s") |
| `skin_fx_size_min_px` / `skin_fx_size_max_px` | 24 / 64 | 4.5 E2, E7 (displayed particle size at 1080 px width; replaces the cap at Classic's 208 px² per particle) |
| `skin_fx_peak_area_x` | 6 | 4.5 E2 (the peak drawn area of an effect, at most this many times Classic's peak of `merge_particles` × 208 px²) |
| `skin_fx_reach_max_px` | 300 | 4.5 E2 (the farthest point of a particle's motion path beyond the piece's radius, measured as in 4.5 "Reach") |
| `skin_fx_size_small_merge_x` | 0.75 | 4.5 E3 (the particle size factor of the smallest merge; 1.0 from a piece radius of 120 px) |
| `skin_fx_motion_params` | an object per `motion` kind (the four kinds of 4.5) | 4.5 motion kinds: `twinkle_scale_min` / `twinkle_scale_max` / `twinkle_cycles`, `launch_spread_deg` / `apex_t` / `spin_turns`, `sway_units` / `sway_cycles` / `shimmer_alpha_min` / `shimmer_cycles`, `orbit_turns`, and `fade_start` for each |
| `skin_preview_zoom` | 2.0 | 7.1 (the Merge effect preview is a close-up of the merge, zoomed this much) |
| `skin_preview_replay_reset_s` | 1.2 | 7.1 (the replay period of the Effects preview; it equals the longest allowed lifetime, so a replay starts as the last particle ends). **Decided in the SOU-220 review: it becomes 2.0 in the code Task (this key and `tests/test_skins_screen.gd` together), so the 1.2 s Pearl Shimmer has a visible gap before the replay; 1.2 stays here until then so the suite matches the data.** Text above that says "(1.2 s)" follows the key. |

**UI constants not in the data** (feel only, as M4 does): the preview pop (0.25 s), the equip ring animation (0.15 s), the coin pill count-down (0.3 s, as M4 11.1).

### 9.2 `data/skins.json` (a new file, written by task M6-02)

A list of items with: `id`, `category` (`creature_set`, `pool_theme`, `merge_effect`; later `drop_trail`, `power_button`, `menu_theme`), `name`, `sold_for` (`default`, `coins`, `earned`; `money` is **reserved and refused by the data check**), `price` (coins; 0 for default and earned), `earn` (for `earned`: a rule id and a parameter, for example `{"rule":"book_complete"}`, `{"rule":"events_cleared","count":12}`, later `{"rule":"stars","count":120}`, `{"rule":"tier","tier":3}`), `wave` (1 or 2), `art` (a folder for a set; a path for an effect texture; for a pool theme the scene folder holding its three SVGs, `assets/pool_bg/themes/<id>/`), `scene` (for a pool theme, the §25.6 row and the choices of 4.4: `tint` = `{near, sand, swimmers: [colour, alpha], rays: [colour, alpha], caustics: [colour, alpha]}` with hex colours and alphas 0 to 1, `swimmers` = a list of swimmer ids from `fish_school`, `turtle`, `jellyfish`, `ray`, `whale`, and `near` = a list of `{piece, x, scale, flip}` over the 8 near plants; a tier look copies the redo's row for its tier as it is), `tints` (for an effect: up to 3 hex strings), `fx` (for an effect other than Classic: the motion profile of 4.5, `{count, lifetime_s, size_px: [min, max], speed, motion}`, with `motion` one of `burst_twinkle`, `pop_fall`, `rise_float`, `orbit_swirl`; Classic has no `fx` block and keeps the `balance.json` numbers), `unlock_text` (the one-line condition, at most 24 characters), and, per category, the `preview` list. The 11 items of 5.2 are its first content. Prices live here; every rule threshold lives in `balance.json`.

**Data checks (a test, M6-AC-25 to M6-AC-27):** every effect other than Classic has an `fx` block with `count` 1 to `skin_fx_count_max`, `lifetime_s` above 0 and at most `skin_fx_lifetime_max_s`, `size_px` = `[min, max]` with `skin_fx_size_min_px` <= min <= max <= `skin_fx_size_max_px`, `speed` above 0 and a `motion` that is one of the four kinds, a reach within `skin_fx_reach_max_px`, where the reach is the largest distance from the merge point, minus the piece's radius, that a particle reaches along its motion path during `lifetime_s`, per kind as defined under "Reach" in 4.5 (not `speed` x `lifetime_s`; the shipped Confetti Pop is about 265 px and passes), no two effects with the same `motion` and none with both the same `count` and `lifetime_s` (E7); ids are unique; each category has exactly one `default`; every coin item has a price of 1 or more; every earned item names a known rule; the coin prices sum to **2,700** in wave 1; no item has `sold_for` `money`; every set folder holds all 11 `base` PNGs; every theme folder holds exactly `water.svg`, `far.svg` and `mid.svg`, each within P9; every `scene.tint` colour is a valid hex and every alpha is in 0 to 1 (swimmer alpha within P5); every `scene.swimmers` id is a known swimmer and there are at least 1; every `scene.near` piece is one of the 8 plants, there are at most 8 and no `x` lies in 260 to 740; `unlock_text` is at most 24 characters.

---

## 10. Playtest log additions

Append these columns **after the existing ones** (older files have fewer; M5 10.1 has 43 columns): `skin_set`, `skin_pool`, `skin_fx` (the equipped ids at the start of the game or attempt). **Nothing else is logged**, no analytics SDK. The Board reads them after the phone test to tie a "can't tell the sizes apart" remark to a skin. The Skins screen is on the menu, so it adds no line.

---

## 11. The real-money option (separate; nothing here is built or required)

**Status: not decided.** The Board said "ranking first, shop later". `docs/vision.md` says no in-app purchases in v1 and, in pillar 4, that the game "never sells anything". Real money needs outside steps the Board owns (11.5). **This section only shows how the same skins could be sold, so the Board can decide with the facts.** If the Board does not decide, sections 1 to 10 and 12 to 14 are the whole of M6 and nothing in this section is done.

**Facts about Google Play and the law below are from the designer's knowledge and were not re-checked online in this Task. They are not legal advice. The Tasks R-02 to R-05 and a lawyer must check each against the current official documents before anything ships, and report any difference to the Board** (the same discipline as `m4-design.md` 6.9).

### 11.1 What would change in the Board's own rules

- `docs/vision.md` product-rule table, "In-app purchases | None in v1": needs a Board edit (to "skins only, see M6").
- Pillar 4 ("never sells anything") would be reworded by the Board to something like "never sells anything **during play**: the shop is a place the player opens". A pillar change goes through `director` and the Board (the role's authority limits). **This is the one pillar-level change, and it is the Board's, not part of M6's coin round.**
- `AGENTS.md` rule 3 already requires a Task naming each SDK or plugin and Board approval: the Google Play Billing plugin is one.
- The privacy policy, the Data safety form and the store listing change (11.5).

### 11.2 What would be sold (and what never)

**Only cosmetic skins, only by direct purchase at a fixed price shown before the tap.** Never: coin packs, power-ups, "remove ads" (there are no unrequested ads to remove), a random or "mystery" box, a gacha, a loot box, a "season pass", a streak or login reward, a countdown or limited-time offer, anything that changes play. The reasons: coins buy power-ups, so selling coins is selling play help; and a timer or a daily pressure breaks pillar 4.

- **Separate premium content, not the same skins.** Real-money skins are **new sets, themes and effects that are not for sale for coins** (an "exclusive"), and **coin skins are never sold for money**. So a player who never pays loses nothing they could have had, and a player who pays does not skip a grind (there is none: every skin is cosmetic). This also keeps the coin economy of Appendix A unchanged. *Alternative the Board may pick:* sell the coin skins for money too (a "skip the wait"). Not recommended: it makes the coin price a wall that money removes.
- **A bundle** (a matching set, theme and effect) at a discount of about 30 % against buying the three separately. A bundle shows what is in it.
- **Earned skins are never sold** (5.3).

### 11.3 Price tiers

Four tiers, in US dollars as the anchor; Google Play converts to local prices and the Board sets or adjusts the local price per country in the Play Console (the game **never hard-codes a price**: the button shows the price the store returns):

| Tier | Item | Anchor price |
| --- | --- | --- |
| 1 | A premium merge effect (or later a trail or button) | USD 0.99 |
| 2 | A premium pool theme | USD 1.99 |
| 3 | A premium creature set | USD 2.99 |
| 4 | A bundle (set + theme + effect) | USD 4.99 |

**The highest price is USD 4.99.** The reasons: a casual game for 13+ players on Android in this market, an impulse price, no whale pricing, and "no unfair pressure" (pillar 4). These are the designer's proposals, to be checked against the market by the Board.

### 11.4 How it would work in the game (if built)

- **One screen.** The Skins screen (3.3) gets a fourth chip, **Premium**, only when the build has billing; nothing else changes. A premium card shows the **store's price** and a "Buy" button; a tap on a card still only previews (6.1). The action button opens **Google's own purchase sheet** (the confirmation and the payment are Google's). No card number, no account, no price field is ever in our code.
- **Ownership.** One-time **non-consumable** products, one product id per premium skin or bundle (kept in `data/skins.json` as `product_id`, with `sold_for` = `money`). The game never grants a purchase until the store says it is **completed** (a **pending** purchase grants nothing until it completes). The purchase is **acknowledged** within the time the store requires (the designer's understanding: three days, after which the store refunds it; R-03 verifies). The save keeps `own_<id>` as a cache; the store is the truth.
- **Restore purchases.** At every start (after the store connects) the game **queries the owned purchases** and re-grants every one in the save, so a reinstall or a new phone restores the skins with no action. Settings gets a **Restore purchases** button (shown only in a build with billing) that does the same on demand. **A restore never charges** and never needs a sign-in beyond the store's.
- **Refunds.** If the store reports a purchase as refunded or revoked, the skin stops being owned at the next start; if it was equipped it falls back to the default of its category (8.2's rule); nothing else is punished.
- **No server validation** (cosmetics only; a rooted phone could fake an unlock; accepted as the leaderboard cheat is, M4 D18). A server would be a cost, a privacy surface and a lawyer question.
- **No purchase flow reads like an ad.** No pop-up, no "special offer", no banner on the menu; the only prompt remains the gold dot for an **earned** skin. A premium skin never gives a dot.
- **Interface.** A `PurchaseService` behind one interface, with three implementations chosen by a factory, exactly as `AdService` and `LeaderboardService` are: a **debug stub** (debug builds only, settable to Success, Cancelled, Pending, Error, Refunded), a **Play Billing adapter** (release Android with the plugin, after Board approval) and **`PurchaseServiceNone`** (every other build: never available, the Premium chip is not drawn). A release build never contains the stub's fake purchases. Gameplay and UI never call the billing library.
- **Audience.** The audience is 13 and older (M4 D13). The rules for 13 to 17 year olds buying (parental consent, regional limits) are a **lawyer's** check (11.5).

### 11.5 Outside steps, only the Board can do (a prerequisite of each R-task, blocked until done)

| # | Step | Needed by |
| --- | --- | --- |
| X1 | **The Board's decision to sell** (D11) and the vision / pillar 4 edit (11.1) | all R-tasks |
| X2 | **A lawyer's opinion in Vietnam** on selling in-app items to players (the Board named a **game licence, G1**, as a required step; which licence class applies to a single-player game with a leaderboard and in-app sales, any registration or notification of the sale, tax and invoice duties, and what a 13 to 17 year old may buy); and on the privacy policy wording | R-01 to R-04, release |
| X3 | **A payment provider.** On Android the in-game payment is **Google Play Billing**, with the Board's Play Console **payments (merchant) profile**, tax information and bank account; the **designer's understanding** is that Google is the seller of record to the player in most markets and pays out to the Board, which the lawyer verifies | R-03, R-04 |
| X4 | **The Google Play Console app and products**: one in-app product per premium skin and bundle (product id, name, description, price per country), a license-tester list, an internal testing track | R-03, R-05 |
| X5 | **The Google Play Billing plugin for Godot 4.6.3**, named by the Task R-03 (a community plugin; its Godot version support and licence are checked there; **Board approval of the plugin by name**, `AGENTS.md` rule 3) | R-03 |
| X6 | **Android export**: the Billing library and its manifest entries are added by the plugin and the Gradle custom build already planned for the ad plugin (M4-X1); no further Android change is expected, but R-03 reports it | R-03 |
| X7 | **Policy and store pages**: the privacy policy (purchase data, restore), the Play **Data safety** form (purchase history), the store listing's **"offers in-app purchases"** label and price range, a refund and support contact | R-05, release |
| X8 | **Test accounts** and the Board's phone for a real purchase test with a test card | R-05 |

### 11.6 If the Board decides: the R-tasks (written but not scheduled)

| # | Task | Owner | After |
| --- | --- | --- | --- |
| R-01 | Wording and policy update (vision, pillar 4, `AGENTS.md`), `data/skins.json` gets `product_id` and the Premium catalogue (art list written separately) | `game-designer` | X1, X2, M6 wave 1 merged |
| R-02 | `PurchaseService` core: interface, stub, none, factory, ownership and restore logic, tests | `gameplay-programmer` | R-01 |
| R-03 | Play Billing adapter: names the plugin, Board approval, purchase, pending, acknowledge, query, refund; reports every fact of 11.4 it checked | `gameplay-programmer` | R-02, X3 to X6 |
| R-04 | Premium chip, Restore purchases in Settings, the price button | `ui-designer` | R-02 |
| R-05 | Real-device QA with test purchases, privacy and store forms | `qa` and the Board | R-03, R-04, X7, X8 |

---

## 12. Feel and sound

### 12.1 Feedback

*(The Select a card and Equip rows' looks: replaced by `phase3-revamp/phase3-design.md` 8 (the card pop, the seal pop), Board 2026-12-19; every sound and the other rows stay.)*

| Event | Feedback |
| --- | --- |
| **Select a card** | The preview changes with a 0.15 s cross-fade and a small pop; no sound beyond `ui_tap` |
| **Buy** | The card pops (0.25 s), the coin pill counts down in 0.3 s, `coin` at pitch 1.25 (the Shop's purchase), `decor_place` for the pop; no haptic |
| **Equip** | The gold ring moves to the card; `ui_tap` |
| **Replay on the merge-effect preview** | The pair merges with the effect, on its own every `skin_preview_replay_reset_s` and at once on a tap; `merge` (the existing merge cue) plays on a tap and on the first merge after selecting a card, **not on the automatic replays** (a sound every 1.2 s would be a nuisance); no new sound |
| **Locked earned card tapped** | It is selected and previewed like any card (6.1); nothing else |
| **Disabled action button of a locked earned card tapped** | A 0.15 s shake of the action button; nothing else |
| **Under Reduce Motion** | The pop and the cross-fade are plain fades; the preview shows Classic's fade (E6) once on selecting a card and on a tap, with no automatic replay |

### 12.2 Audio

**No new audio file.** Reused: `ui_tap`, `coin`, `decor_place`, `merge`. **No audio Task** in M6 and so no ElevenLabs deadline. Skins have no sounds of their own (2.4).

### 12.3 Haptics

None.

---

## 13. Acceptance criteria (QA)

Numbered M6-AC-n. "Dev" means the developer section of Settings (Own all skins, Unlock all earned skins, Reset skins, Grant 500 coins, Reset progress, Clear level progress) and the data files. Values are read from the data files: a change in the file changes the behaviour with no code change.

**Entry and screen**
- AC-1. The menu shows the row **Shop, Book, Aquarium, Skins, Settings**, each 168 × 140 px (at least 136 px tall, at least 48 dp wide), gaps 28 px, centre at about 82 % of the height; the focus order is Levels, Play, Shop, Book, Aquarium, Skins, Settings; nothing is under the gesture bar or the notch at 1080 × 1920, 2400 and 2640; the entry total (0.49 s) and the locks are unchanged. The Skins button has a gold dot only while an earned skin is unlocked and unseen.
- AC-2. Skins opens over the menu with no game, no clock, no log line; Back (button or Android) returns to the menu. It is not reachable from Pause, Game Over, the map or the Shop.
- AC-3. At 1080 × 1920, 2400 and 2640 the header, the preview panel, the chips, the card strip and the bottom bar are all on screen with no overlap; the chips, cards and bar sit in the lower third (the bar and cards in the lower 30 %); every control is at least 96 px (chips) or 136 px (buttons) and 48 dp.
- AC-4. Every interaction is one finger (tap, one swipe on the strip). The chips show only the categories with content (three in wave 1).

**Cards, preview, buy, equip**
- AC-5. A new install owns exactly the three defaults, with `eq_cs`, `eq_pt`, `eq_fx` set to them; the game looks as before M6.
- AC-6. A tap on any card only selects it and updates the preview; it never spends coins or changes the equipped skin. Leaving the screen with a skin selected but not equipped changes nothing.
- AC-7. The preview of a creature set shows all 11 creatures of that set on two rows at relative sizes; of a pool theme shows the pool with the limit line, the tide indicator, seven pieces and one Buoy, Pearl and Jellyfish; of a merge effect shows two crabs that merge into a clownfish with the effect on a tap and reset after 1.2 s. The preview uses no physics and no random number: two runs show the same picture.
- AC-8. With 800 coins, selecting Candy Shore and tapping "Buy ◉ 800" makes the balance 0, sets `own_cs_candy_shore`, equips it, plays `coin` at pitch 1.25, and the file shows the balance, the own flag and `eq_cs` in one write before the next frame. No confirm appears.
- AC-9. With 799 coins the action button is greyed with the price in the short colour; a tap shows "Not enough coins", shakes the coin pill and spends nothing; the preview still works.
- AC-10. Equipping an owned skin sets `eq_<category>` at once and saves it. Equipping Classic is the unequip. There is no refund and no sell-back button anywhere.
- AC-11. An earned skin with its condition not met shows the silhouette, a lock, the condition in at most 24 characters and the progress ("7 / 11"), may be previewed, and cannot be equipped or bought. Meeting the condition (Dev) makes it Owned with the "new" mark and the menu dot.
- AC-12. Pearl Shimmer is owned if and only if all 11 Ocean Book entries are unlocked; Tide Ribbons if and only if all 12 `c_E_nn` are true. Neither is ever for sale (no price, no Buy). Clearing level progress (Dev) un-owns Tide Ribbons and, if it was equipped, `eq_fx` falls back to `fx_classic` on the next load.
- AC-13. A skin is never changed during a game; the equipped ids are read at game and level start and when the menu, the Book and the aquarium open.

**Save, economy, isolation**
- AC-14. A version 1 to 4 `progress.cfg` loads with everything kept and the defaults equipped; the next write saves `version=5`. Owned skins and the equipped ids survive an app restart. A bad `eq_` (unknown, another category, not owned) is replaced by the default silently; a corrupt file loads the `.bak`.
- AC-15. "Reset best score" changes nothing in `[skins]`; Dev "Reset progress" clears it with the rest; Dev "Own all skins" sets every `own_`.
- AC-16. The coin pill on Skins shows the balance and counts down on a purchase in 0.3 s; the balance never goes below 0 or above 99,999.
- AC-17. The coin formula, the prices of power-ups and the aquarium, the drop weights and every number in play are unchanged by M6 (a test compares `Balance` values before and after the new keys, and the economy table of Appendix A by data).

**Where the skin shows**
- AC-18. With `cs_candy_shore` equipped, the pool pieces, Next, the waiting piece, the Game Over "largest creature", the goal pills, the Ocean Book (unlocked pages and list cards), the aquarium residents and the menu creatures all draw the Candy Shore base layers; the bubbles and the eyes are Classic's. A locked Book page still shows the Classic silhouette tinted `#2B2D42`. The fan slots, the specials, the shark event art and the Skins UI icons are unchanged.
- AC-19. Buoy, Pearl and Jellyfish are pixel-identical in every skin (a screenshot diff of the specials with Classic and with each set and theme equipped).
- AC-20. A theme equipped in the endless game shows **its own water, far and mid layers**, its swimmer set (at most 2 on screen) and near placement, and its tint row on the shared near plants, sand, swimmers, rays and caustics (the layers of §25.2); **the frame, the walls, the floor and the surface are Classic's, and the frame is never tinted**; the limit line, the tide indicator and the timer ring are unchanged. The play area (x 200 to 800, y 0 to 1150) is nowhere darker than `#164695` (P2; calibrated by M6-09 on Classic, was `#1257B3`). Under Reduce Motion the layers stay and the sway, drift and scroll stop (§25.6). **In a Climb level, an Event Map and the Daily challenge the tier scene is shown, not the theme.**
- AC-21. A merge effect equipped changes the look **and the motion** of the merge splash and nothing else (SOU-220). The splash draws exactly `fx.count` particles of the effect's textures and tints, sized `fx.size_px` (times the merge-size factor of E3, 0.75 to 1.0), moving by the `fx.motion` kind with `fx.speed`, and gone after `fx.lifetime_s`; each of the four wave-1 effects has a different `motion`, `count` and size range (E7). Every particle is on screen in the first frame, on the same frame Classic's splash would start (E5); never further than the piece's radius + 300 px from the merge point; never over the HUD (E8). **Classic is unchanged**: 12 bubbles, 0.6 s, speed 18, from `balance.json`. The score pop, the shake, the chord, the blue whale celebration, the wave sweep, the revive pop, the bloom pop, the drop-swap ring and the Pop effect are unchanged. Under Reduce Motion the Classic fade shows whatever effect is equipped.
- AC-21b. The Effects preview (7.1) is a **close-up zoomed 2x** (`skin_preview_zoom`) on the merge point; it merges the crabs by itself and replays every `skin_preview_replay_reset_s` (1.2 s) while the Effects tab is open and Reduce Motion is off; a tap replays it at once; it stops when the tab is closed; selecting another card shows that card's effect. In the close-up on a phone, the four effects and Classic are told apart from a still of the first 0.3 s.

**Readability (the rules of section 4)**
- AC-22. The skin check tool (`tools/check_skin.gd`) passes on **Classic itself** (the Classic creature art and the standard scene, so thresholds are calibrated, M6-09), on **all 8 tier scenes of the redo** (so the P2 readability floor is shown to be the redo's own rule: its darkest allowed water is the calibrated floor `#164695`, calibrated by M6-09 on Classic, was the standard floor stop `#1257B3`) and on every shipped set and theme: checks S1 to S7, S9, S13, S15, S17 to S19.
- AC-23. The shipped data holds a filled checklist (4.8) for each skin in `art_src/review/<TASK-KEY>/` with the screenshots of S8, S10, S11 and S14 at 1080 × 1920, 2400 and 2640, and the human test S12 recorded as five of five.
- AC-24. In every wave-1 set, no two neighbouring creatures have a base-colour ΔE under the threshold of C5, and the greyscale ladder keeps the size order plain.

**Data checks**
- AC-25. Every set folder holds the 11 `base` PNGs; a set with a missing file fails the build; a missing file at run time falls back to Classic's with no error.
- AC-26. The coin prices of the data file sum to **2,700** (1,600 + 800 + 300); changing a price changes the card and the charge with no code change.
- AC-27. No item has `sold_for` `money`; ids are unique; each category has exactly one `default`; every earned item names a known rule; `unlock_text` is at most 24 characters.

**No effect on play, no ads, no money**
- AC-28. The Skins screen, its cards and its preview show no ad button, no real-money price and no text beyond names, prices, one condition line and "Not enough coins".
- AC-29. No skin is unlocked, discounted or given by an ad or by the daily chest; no code path calls an ad function from the Skins screen (the AC-27 grep of M4 finds nothing new).
- AC-30. **No effect on play.** The same seeded level, played with the same taps, gives the same result (score, merges, drops, loss) with Classic and with every set, theme and effect equipped; the colliders, radii and the size chain are the same (a test compares them and a scripted run).
- AC-31. Debug-only: the playtest log gets `skin_set`, `skin_pool`, `skin_fx` after the existing columns; older files with fewer columns are read without error.

**Performance and size**
- AC-32. Equipping a set loads at most its 11 `base` textures once and caches them; starting a game with a non-Classic set adds no frame over 50 ms on the Board's phone (needs device); the wave-1 skins add at most **9 MB** to the Android package (13.1: 3 MB per set, 150 KB per theme, 0.2 MB per effect; the sum of the wave-1 budgets is 6 + 0.3 + 0.8 = 7.1 MB). Equipping a theme loads its three SVG layers in place of the standard scene's three, so texture memory in a game is no more than Classic's; starting a game with a theme adds no frame over 50 ms (needs device).

---

### 13.1 Art list (for `game-artist`)

Style: the existing sheet (`docs/art/style-sheet.md`): flat vector with the v7 premium look (§16), thick navy `#2B2D42` outline, round, big eyes. **A skin set is built from the existing creature SVGs** (`art_src/creatures/*.svg`): the **same body, fin and detail paths, a new fill palette and at most one clipped pattern**, exported through a skin variant of the exporter into `assets/skins/<set_id>/<creature_id>_base.png` (512 × 512, the `base` layer only; the bubble and eye layers are Classic's, unchanged). A skin is judged by the checklist of 4.8, not by taste alone.

| # | Asset | Notes |
| --- | --- | --- |
| 1 | **Creature set Candy Shore**: 11 `base` PNGs | 4.2, the pastel set. At most 3 MB. |
| 2 | **Creature set Neon Reef**: 11 `base` PNGs | 4.2, the saturated set with the light edge. At most 3 MB. |
| 3 | **Pool theme scenes**: Twilight Reef, Emerald Cove | **Three SVGs each** (`water.svg`, `far.svg`, `mid.svg`, §25.2 canvas 1000 × 1500, in the redo's style and header format, at most 60 KB each and 150 KB per theme, P9), the proposed tint row, swimmer set and near placement (4.4) as data for `game-designer` to enter, and a mock screenshot of each at the three screen sizes behind a mock pile. Per 4.4 P2 to P10 and style sheet §25.1. They reuse the shared sand, near plants, swimmers, rays and caustics; no frame art. Exports go to `assets/pool_bg/themes/<theme_id>/` (the redo's layout, §25) |
| 4 | **Merge effect textures**: Sparkle Burst, Confetti Pop, Pearl Shimmer, Tide Ribbons | One or two particle textures each, at most 64 × 64 px, and up to 3 tints; at most 0.2 MB each. **Revision (SOU-220, E7): re-export each texture cropped so that the visible shape fills at least 85 % of the longer side of its 64 px canvas** (the first batch kept a wide transparent margin, so the shape was about half the box; with the old Classic area cap that made the splash read as dots). The drawn area is no longer capped per particle: the effect's total at its peak is capped by S17 (E2), so a bigger, bolder shape is allowed |
| 5 | **Category chip icons** (3: Creatures, Pools, Effects) and the **Skins menu icon** | One-colour navy icon rule of M1; the menu icon is a small hanger or a shell with a star (the artist chooses; no brand mark) |
| 6 | **Card parts** | "new" mark, lock and equipped ring: the lock and the tinted silhouette are no new art (as the book and M4 4.3); a ring and a check |
| 7 | **Skins preview mock** | A review page in `art_src/review/` with the 64 px species ladder, the greyscale ladder and the pile mock (checks S8, S10, S11) for each set |
| 8 | **Style-sheet section "Skins"** | The rules of 4.2 as the art standard, the file layout, the export step, the per-skin checklist |
| 9 | *Wave 2, not now:* Golden Tide set, drop trail textures, power-up button icons (2), menu theme backdrops (2). **No art for the tier looks:** they reuse the redo's 8 tier scenes (data rows only) | Briefed in 4.6 and 5.3 |

### 13.2 UI list (for `ui-designer`)

| # | Item | Notes |
| --- | --- | --- |
| 1 | **Skins screen** (`scenes/ui/skins/`) | Header with the coin pill, the preview panel, the chips, the card strip, the bottom bar with Back and the action button (3.3, 6) |
| 2 | **Preview component** | The three previews of 7.1 (ladder, pool tableau, effect replay), no physics, a fixed position list |
| 3 | **Skin card component** | The states of 6.1; reuse the aquarium's card (`m4-design.md` 4.3) |
| 4 | **Action button** | Equip / Equipped / Buy ◉ price / can't afford (greyed, 6.2) / locked (earned, disabled), one component, five states |
| 5 | **Menu row of five** and the **Skins button** | 168 × 140 px, the dot (3.2) |
| 6 | **Ocean Book, aquarium, goal pills, menu creatures** | Take the equipped set through `CreatureTextures` (7.2); no layout change |
| 7 | **Settings (debug)** | The three developer buttons of 8.2 |

**Existing components to reuse:** `SecondaryButton`, `PrimaryButton`, `IconButton`, `ModalPanel`, `SectionHeader`, the coin pill, the Aquarium's tab chips, card strip and bottom bar, `CreaturePreview`, the message toast (M4 4.4), `UiMotion` and the theme tokens.

---

## 14. Task split proposal

In order. "After" is a dependency (a Paperclip blocker relation). **Parallel** tasks do not share files. **Hotspots:** `scripts/common/progress_store.gd`, `scripts/game/creature_textures.gd`, `scripts/game/piece_visual.gd`, `scripts/game/pool_view.gd`, `scripts/game/effects.gd`, `scripts/game/game.gd`, `scenes/ui/ui/ui.tscn`, `scripts/ui/ui_tokens.gd`, `scenes/ui/main_menu/*`, `scripts/ui/settings/*`, `scripts/common/playtest_log.gd`. Tasks that touch the same hotspot go one after the other. **Each feature lands whole and is released together** (Board rule 2026-12-06): the screen, the art and the logic of wave 1 are scheduled together.

| # | Task | Owner | After | Rough write set |
| --- | --- | --- | --- | --- |
| M6-01 | This design | `game-designer` | none | `docs/design/m6-design.md` |
| M6-02 | **Data:** the `skins` group in `data/balance.json` (9.1) and `data/skins.json` (the 11 items, theme scene rows, tints, previews) with the data checks (AC-25 to AC-27) as a specification | `game-designer` | M6-01 approved | `data/balance.json`, `data/skins.json` (new) |
| M6-03 | Wording-only update: `docs/vision.md` (M6 row, the cosmetics line), `m2-design.md` (Book picture), `m4-design.md` (menu row of five) | `game-designer` | M6-01 approved. **Parallel** with M6-02 | `docs/vision.md`, `docs/design/m2-design.md`, `m4-design.md` |
| M6-04 | **Art: the two creature sets** (13.1 items 1, 2, 7 for sets, 8) and the skin variant of the exporter | `game-artist` | M6-01 approved. **Parallel** | `art_src/skins/**`, `assets/skins/**`, `tools/export_skins.gd` (new), `docs/art/style-sheet.md`, `art_src/review/**` |
| M6-05 | **Art: merge effect textures, chip and menu icons, card parts** (13.1 items 4 to 6, 7 for effects) | `game-artist` | M6-01 approved. **Parallel** | `assets/skins/fx/**`, `assets/ui/art/**`, `art_src/**`, `art_src/review/**` |
| M6-05b | **Art: the two pool theme scenes** (3 SVGs each, with mock screenshots; 13.1 items 3, 7 for themes) in the redo's style and layout | `game-artist` | M6-01 approved and **SOU-193 approved** (the style sheet §25 is its rule, and the shared art it reuses is its art). **Parallel** with M6-04 | `art_src/pool_bg/themes/**`, `assets/pool_bg/themes/**`, `art_src/review/**` |
| M6-06 | **Progress store v5:** `[skins]`, the clamps, the migration, the API (own, equip, earned derivation), tests. Pure script, no scene | `gameplay-programmer` | M6-02 | `scripts/common/progress_store.gd`, `tests/test_progress_store.gd` |
| M6-07 | **Skin core, no scene:** `SkinCatalog` (the data loader and the data checks), `Skins` (own, buy, equip, earn rules of 5.3), `CreatureTextures` takes the set id with the Classic fallback, the playtest log columns, tests (AC-5, AC-10 to AC-17, AC-25 to AC-27, AC-30, AC-31) | `gameplay-programmer` | M6-06 | `scripts/common/skins.gd` (new), `scripts/common/skin_catalog.gd` (new), `scripts/game/creature_textures.gd`, `scripts/common/playtest_log.gd`, `tests/test_skins.gd` (new) |
| M6-08 | **Pool themes and merge effects in the game:** the scene choice for the endless game (a theme's three SVGs and tint row passed to the redo's scene loader in place of the standard scene, 4.4), the effect texture and tints (4.5), endless only (P8), the Reduce Motion rule, tests (AC-13, AC-20, AC-21). **Depends on SOU-193 approved and merged and on its wiring follow-up Task (the one that replaces the code-drawn layers in `scripts/game/pool_view.gd` with the §25 layers) merged (decision D5)** | `gameplay-programmer` | M6-07, M6-05b, **SOU-193 and its wiring follow-up merged** | `scripts/game/pool_view.gd`, `scripts/game/effects.gd`, `tests/test_skin_pool_fx.gd` (new) |
| M6-09 | **Skin check tool** `tools/check_skin.gd` for checks S1 to S7, S9, S13, S15, S17 to S19, calibrated on Classic (AC-22), and the QA checklist document | `gameplay-programmer` for the tool; `qa` for the checklist | M6-02. **Parallel** with M6-04 | `tools/check_skin.gd` (new), `tests/test_check_skin.gd` (new), `docs/qa/skin-checklist.md` (new) |
| M6-10 | **Skins screen and the menu row of five:** the screen, preview component, cards, action button, the toast reuse, the dot, the Book / aquarium / goal pills / menu creatures taking the equipped set (7.2) | `ui-designer` | M6-07, M6-04, M6-05, M6-05b, M6-08 (the preview draws a theme and an effect); shared `ui.tscn`, tokens, menu | `scenes/ui/skins/*` (new), `scripts/ui/skins/*`, `scenes/ui/main_menu/*`, `scenes/ui/ocean_book/*`, `scenes/ui/aquarium/*`, `scripts/ui/ui_tokens.gd`, `scenes/ui/ui/ui.tscn` |
| M6-11 | **Settings developer buttons** of 8.2 | `ui-designer` | M6-10 (shared `settings`) | `scenes/ui/settings/*`, `scripts/ui/settings/*` |
| M6-12 | **QA pass** on section 13 and the checklist of 4.8 for every shipped skin, with `docs/qa/m6-acceptance.md`; the human test S12 | `qa` | M6-09, M6-10, M6-11 | `docs/qa/**` |
| M6-13 | Balance pass on `data/skins.json` and `data/balance.json` from the phone test | `game-designer` | M6-12 | `data/skins.json`, `data/balance.json` |
| **Wave 2** | | | | **Only after the Board's go-ahead from the phone test** |
| M6-W1 | Art and data: drop trail textures, power-up button icons, menu theme backdrops, **Golden Tide** set (art); **tier-look data rows** (data only: the 8 tier scenes of the redo as they are, with their §25.6 rows, swimmer sets and placements) | `game-artist`, `game-designer` | M6-13 | `art_src/**`, `assets/**`, `data/skins.json` |
| M6-W2 | Code and UI: drop trail, power-up button skin, menu theme, the earned rules `stars` and `tier`, the chips | `gameplay-programmer`, `ui-designer` | M6-W1 and **M6-08 (so SOU-193 and its wiring follow-up are merged)** for the tier looks | `scripts/game/*`, `scenes/ui/*`, `scripts/ui/*` |

**Section 11's R-tasks are not in this table and not scheduled** (11.6).

Why this order: the **data (M6-02)** and the **store (M6-06)** go first because everything reads them. **The art runs beside the code** (M6-04, M6-05) because a set is a recolour of art that exists. **The check tool (M6-09) is early** so that the art is measured as it is made, not after. **The pool and effect Task (M6-08) is the one with an outside dependency**: if the pool redo has not merged, the rest of wave 1 can still ship with the Pools and Effects chips hidden (the chips show only categories with content, so a build with only creature sets is valid), and the pool and effect code follows. `ui.tscn`, the tokens, the menu and Settings are touched only by M6-10 and M6-11, one after the other. `game.gd` is not touched by M6.

---

## 15. Decisions for the Board, and the outside steps

### 15.1 Decisions

Each has a proposal written into this file; change it and only the cited place changes. "Needed by" names the Task that cannot start or ship without it.

| # | Decision | Recommendation | Needed by |
| --- | --- | --- | --- |
| D1 | **What ships first (2.3):** wave 1 = creature sets, pool themes, merge effects; wave 2 = drop trail, power-up button, menu theme, Golden Tide set, earned tier looks, only after the phone test | Approve | M6-02, M6-04, M6-05 |
| D2 | **One set for all 11; no single-creature skins, no mixing, no accessories in wave 1 (2.4).** A mixed pile breaks "same size, same look" | Approve | M6-04, M6-07 |
| D3 | **A wave-1 set is a recolour and one pattern on the existing creature drawings (4.2),** so the silhouette is identical by construction; a Pirate set is not in the first plan | Approve | M6-04 |
| D4 | **The readability rules and the checklist of section 4 are hard:** a skin that fails one does not ship; no dark skin because of the navy outline (C4); the invariants I1 to I8 | Approve | M6-04, M6-05, M6-09, M6-12 |
| D5 | **Pool themes are scenes of the living pool (4.4), and apply to the endless game only; levels, events and the daily keep the tier scene (P8).** The dependency (answered by `director`'s review of this file): a theme is three SVGs plus a tint row on the redo's layer model (style sheet §25, [SOU-193](/SOU/issues/SOU-193), still PROPOSED), so **M6-05b needs SOU-193 approved, and M6-08 needs SOU-193 and its wiring follow-up Task (the one that replaces the code-drawn layers in `pool_view.gd`) merged.** The frame is not themed; there is no frame-only alternative | Approve; `producer` to link the wiring follow-up Task as a blocker of M6-08 once it exists | M6-05b, M6-08 |
| D6 | **A screen of its own, opened from a fifth menu button (168 × 140 px, 3.2).** Not a Shop tab (the Shop is full at 1920). Alternative: open it from the Aquarium's bottom bar | Approve | M6-10 |
| D7 | **Tap a card to preview, a separate action button to buy or equip; the equip comes with the purchase; no confirm, no refund (6.2).** A one-tap buy like the aquarium's would risk an 800-coin mistake | Approve | M6-10 |
| D8 | **Coin prices: set 800, theme 400, effect 150; wave 1 totals 2,700 (5.2).** Checked in Appendix A | Approve; reviewed after the phone test | M6-02 |
| D9 | **Earned skins (5.3):** Pearl Shimmer (Ocean Book complete), Tide Ribbons (all 12 Event Maps); later Golden Tide (120 stars) and the tier looks. Earned skins are never sold, for coins or money | Approve | M6-02, M6-07 |
| D10 | **No skin is given, discounted or unlocked by an ad or the chest (5.4)** | Approve | M6-07 |
| D11 | **The real-money option (11) stays undecided and unbuilt.** If the Board wants it: premium-only content, four price tiers (USD 0.99, 1.99, 2.99, 4.99), no coin packs, no remove-ads, no timers, restore purchases, no gacha; it needs the pillar 4 edit of 11.1 and the outside steps X1 to X8 | **Do not decide now.** Decide after the coin round is tested. If decided, approve 11 as written | R-01 to R-05 |
| D12 | **The Ocean Book and the aquarium residents show the equipped creature set (7.3, 7.4)** | Approve | M6-10 |
| D13 | **The blue whale celebration, the wave sweep, the revive pop, the bloom pop and the Pop effect are never skinned (4.5 E4)** | Approve | M6-08 |
| D14 | **Save version 5; earned skins derived, not stored (8)** | Approve | M6-06 |
| D15 | **The set and theme names are the designer's proposals** (Candy Shore, Neon Reef, Twilight Reef, Emerald Cove, Sparkle Burst, Confetti Pop, Pearl Shimmer, Tide Ribbons); `game-artist` may refine the look inside the rules, and the Board the names | Approve | M6-02, M6-04 |

### 15.2 Outside steps only the Board can do

**For the coin round (sections 1 to 14): none.** No SDK, no plugin, no Android change, no store change, no account. M6 uses only what is in the repository.

**For the real-money option:** X1 to X8 in 11.5, a prerequisite of each R-task. **Nothing in them is needed for M6 wave 1.**

---

## Appendix A. Economy check (the coin income against the coin catalogue)

It is the M4 7.3 method with M5's numbers. M6 adds no coin source; it adds a second sink.

### A.1 Income that exists after M5 (nothing is added by M6)

| Source | Coins | How often |
| --- | --- | --- |
| Typical endless game (about 3.5 min) | 38 | each game |
| Short endless game | 7 | each game |
| Great endless game | 167 | rare |
| Ocean Book | 328 in all | once |
| The climb, 40 levels (M5 2.6) | 2,800 in all | once, over weeks |
| Event Maps (M5 6.5) | 720 in all | once |
| Daily challenge | 40 | once a day, after level 3-2 |
| Daily chest (ad) | 40 | once a day |

One-time money: Ocean Book 328 + climb 2,800 + events 720 = **3,848**. Ads add at most about 75 a day (M4 7.2, unchanged: M6 gives no ad a skin reward).

**Spending that exists:** power-ups (585 to refill all nine), the aquarium (**2,800**), and now the skins (**2,700** in wave 1). Together the two catalogues are **5,500**.

### A.2 Time to afford, no ads, all income to this one goal

| Player | Coins a day | Effect (150) | Theme (400) | Set (800) | Wave 1 (2,700) | Wave 1 and the aquarium (5,500) |
| --- | --- | --- | --- | --- | --- | --- |
| Casual: 2 typical games and the daily challenge | 116 | 1.3 days | 3.4 days | 6.9 days | 23 days | 47 days |
| Regular: 4 typical games and the daily challenge | 192 | 0.8 day | 2.1 days | 4.2 days | 14 days | 29 days |
| Short games only (7 a game, 4 games, no daily) | 28 | 5.4 days | 14 days | 29 days | 96 days | 196 days |

In typical games (38 coins): an effect is **4 games**, a theme **11**, a set **22** (about 77 minutes of play).

With 40 % of income going to power-ups (the share M4 7.3 assumed): wave 1 alone takes the casual player about **39 days** and the regular player about **23 days**.

### A.3 Reading it

- **The first skin comes early.** The first game pays about 38 coins and the first Ocean Book unlocks about 73 more, so an effect (150) is reached in game 2 to 4. A player is never asked to wait a week for anything.
- **A set is a goal of days, not weeks,** for a player who plays: 4 days at 192 a day, and the climb and event money (3,848 once, 70 % of the two catalogues together) makes it sooner for a player who is progressing. A player who plays only short games reaches nothing big for weeks, as in the aquarium, and loses nothing else.
- **Both catalogues together** are 29 days of the regular player's whole income and 47 of the casual's. That is the intended long-run goal for the finisher, a place for climb coins once the power-ups are stocked (the cap is 3 of each, 9 held). It is never needed to play.
- **Does it starve the power-ups or the aquarium?** The skins are finite and optional; the Shop's prices did not change; a player who spends on skins buys fewer power-ups, which is their choice. Pop at 90 coins is still 2.4 typical games. The aquarium and the skins compete for the same coins; the Board's review after the phone test (below) watches the split.
- **No coin loop and no farm.** M6 adds no coin source. The ad ceiling (about 75 a day) is unchanged and no skin is for an ad (5.4). The daily chest alone could pay a set in 20 days (800 / 40), a ceiling, not an expectation.
- **Earned skins cost no coins** and need real progress: the whole Ocean Book (which needs a blue whale) and all 12 event maps.
- **Review after the phone test (M6-13).** If testers buy a skin in their first session beyond one, raise the effect price; if the whole wave 1 is finished by the regular player in under two weeks, raise the sets, or (better) add a set, which is a data and art Task. Neither changes a rule.

---

## 16. Open questions

1. **The pool redo's state (D5).** The themes follow the redo as written in style sheet §25 on the SOU-193 branch (not merged, PROPOSED). If the Board changes the layer model at SOU-193's review (different layers, a different tint table, a different frame rule), 4.4, P5, P9, the `scene` schema of 9.2 and the art list 13.1 item 3 change with it, and these are the only places. The key of the wiring follow-up Task is not known to this design (D5).
2. **Themes in levels.** Endless-only is the safe choice (P8). The frame is not themed, so there is no cheaper partial step: a theme in levels would replace the tier scene. Decide on the phone test whether testers ask for it; if so it is a new decision with the tier scenes' own hazards checked against each theme.
3. **A try-in-game.** Preview inside the Skins screen is the whole try. A "play one game with it" is a new ad placement or a free trial; not designed (5.4).
4. **A colour-blind pass.** C5 and the greyscale ladder (S10) cover the main risk; a real colour-vision-deficiency simulation of the ladder is a later checklist item if a tester reports a confusion.
5. **A fourth wave-1 category.** If the Board wants the power-up button in wave 1 (it is cheap), the rules are already in 4.6; it adds a chip, an icon and a hotspot Task on the HUD.
6. **Set count.** Two sets and two themes may be too few for a store listing screenshot set. More sets are data plus art and do not change any rule; the readability tool makes each cheap to check.
7. **Pillar 4 and the word "sells".** Coins buying skins already stays inside pillar 4 (it is not money). The sentence only becomes a problem with section 11.
8. **The Book looks row (7.3, optional).** Whether the Ocean Book should preview other sets on a page; left out of wave 1.
9. **Seasonal or limited sets** are a time pressure and are refused here; if the Board wants one, it must be earned, never timed.
