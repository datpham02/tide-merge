# Pool themes — art (SOU-204, M6-05b)

Two **pool themes** for the endless game: **Twilight Reef** (`pt_twilight_reef`) and **Emerald Cove** (`pt_emerald_cove`). Each is a scene of the living pool (style sheet §25) and follows the rules of `docs/design/m6-design.md` §4.4 (P1–P10) and the art list in §13.1 item 3. Every file is hand-authored SVG text, with no image model, and nothing is copied or traced. Each SVG header gives the file's geometry, colours, hand-computed readability numbers and provenance. Author: `game-artist`.

## Files

| Folder | Files | Notes |
|---|---|---|
| `pt_twilight_reef/` | `water.svg`, `far.svg`, `mid.svg` | 1000 × 1500 pool-local; exported as byte copies to `assets/pool_bg/themes/pt_twilight_reef/` with `.import` sidecars |
| `pt_emerald_cove/` | `water.svg`, `far.svg`, `mid.svg` | exported the same way to `assets/pool_bg/themes/pt_emerald_cove/` |
| `candidates/` | `twilight_far_b_spire_field.svg`, `emerald_far_b_grass_crests.svg` | L1 far-layer candidates B, **not exported** |
| `tools/` | `render_themes.gd` | task-local review renderer and preflight (the Board runs it) |

| Theme | water | far | mid | Total (P9: ≤ 60 KB each, ≤ 150 KB in all) |
|---|---|---|---|---|
| Twilight Reef | 2.7 KB | 3.1 KB | 4.5 KB | 10.3 KB |
| Emerald Cove | 2.7 KB | 2.1 KB | 3.8 KB | 8.6 KB |

The theme owns these three layers only. It reuses the shared `sand`, `near/*`, `swimmers/*`, `sun_rays` and `caustics` (tinted per the row below) and never redraws them. **The frame is not themed.** No rule signal, special or never-skinned effect (m6-design §2.1, §4.5 E4: the blue whale celebration, the wave sweep, the revive pop, the bloom pop, the Pop effect, the score pop) is drawn or changed by a theme. The layers are background only and sit under all of them.

## The two scenes

| | Twilight Reef | Emerald Cove |
|---|---|---|
| Water (top → 40 % → floor) | `#C0C0F8` → `#7D84FE` → `#3C50BE`, lavender to periwinkle to twilight blue (HSV hue 240 → 231); wall vignette `#2A2A80` 28 % → 0 at x 200 / 800; lavender glow `#F4ECFF` 14 % | `#BEF4E8` → `#63C3BB` → `#3C948C`, pale sea-glass to green-teal (hue 167 → 175); wall vignette `#0E5E58` 18 % → 0 at x 200 / 800; warm glow `#FFF6E0` 10 % |
| Far (flat tints) | twilight indigo `#30288A`: pillar-coral spires in two clusters at the walls only (22 %), a low far ridge (22 %), a nearer ridge with two far branch corals at the walls (32 %) | deep cove teal `#0E5E58`: three dune lines (18 / 24 / 32 %) whose banks climb the walls (to y 900 left, 970 right) and fall to a low, empty middle |
| Mid (tokens mixed ~40 % toward the water) | warm coral: two brain-coral mounds (`CORAL_PINK` → `#B26CA4`, meander grooves), a dusty-orange polyp mound (`STARFISH` → `#B27F81`), a purple branch coral, two rocks, two low lumps in the middle | pale sandy banks (`CREAM_SHADE` → `#ABC3A5`, ripples `#9DA97B`) at both walls with sea-green weeds (`SEAWEED` → `#37A37C`, `#2E8B8C`), one low sand lump and two short blades in the middle |
| Mood | dusk on a coral reef: cool violet water, warm coral underfoot | a sheltered, sunny sand cove: pale green-blue water, soft sand banks |

**Emerald Cove compared with tier 5 Kelp Reef** (the brief says it must look different): Emerald's water is paler and bluer-green (top hue 167 against 143, floor L\* 56 against 48.5). Its far layer is dune banks, with no kelp stalks and no reef ridge. Its mid layer is sand and short weeds, with no rocks and no kelp. Its near plants are grass and seaweed (data), with no `kelp_ribbon`. The review sheet shows the two side by side (row 2).

## Data for `game-designer` (the tint row, swimmers and near placement)

The rows in `data/skins.json` (SOU-201) are the design's proposals. **I keep them unchanged.** They fit the art: Twilight's lavender rays and caustics (`#E6D8FF`) match the water glow, and Emerald's golden rays (`#FFF6E0`) match its glow.

| | Twilight Reef (as in skins.json) | Emerald Cove (as in skins.json) |
|---|---|---|
| near / sand | white / `#F0E0E8` | white / white |
| swimmers | `#3A2A7A`, 0.18 | `#0F5F5A`, 0.16 |
| rays | `#E6D8FF`, 0.9 | `#FFF6E0`, 0.9 |
| caustics | `#E6D8FF`, 0.35 | white, 0.4 |
| swimmer set | jellyfish, ray | fish_school, turtle |
| near (piece x scale flip) | coral_fan 90 0.8 –, coral_branch 200 0.7 F, seaweed_short 225 0.6 –, coral_fan 830 0.65 F, coral_branch 940 0.75 – | grass_tuft 70 0.8 –, seaweed_tall 170 0.6 –, seaweed_short 215 0.6 F, grass_tuft 820 0.75 F, seaweed_tall 900 0.65 F, seaweed_short 960 0.7 – |

**One addition for the integration (M6-08).** `PoolBackground` keeps each swimmer as `[name, y, scale]`, and `skins.json` has no field for y and scale. The proposed values are below. They are the same values the review renderer uses (`THEME_SWIMMERS`). The integration Task can keep them in its scene row, or `game-designer` can add them to the schema.

| Theme | Swimmer `[name, y, scale]` |
|---|---|
| Twilight Reef | `["jellyfish", 640, 0.9]`, `["ray", 900, 0.7]` |
| Emerald Cove | `["fish_school", 560, 0.8]`, `["turtle", 880, 0.8]` |

## L1 candidates (far layer)

| Theme | | Look | Verdict |
|---|---|---|---|
| Twilight | **A** `pt_twilight_reef/far.svg` | spires only at the walls, low quiet middle | **chosen** |
| Twilight | B `candidates/twilight_far_b_spire_field.svg` | two wall spires, eight short spires and a table coral along the floor | rejected: many small vertical edges right behind the bottom of the pile (x 300–700), where the biggest pieces rest; §25.1 asks for busy only at the walls |
| Emerald | **A** `pt_emerald_cove/far.svg` | dune banks climbing the walls, smooth empty middle | **chosen** |
| Emerald | B `candidates/emerald_far_b_grass_crests.svg` | even dunes and a row of far grass tufts on the middle crest | rejected: with no wall banks the floor reads flat (the SOU-193 dunes problem); the fine grass strokes turn into noise at game size and pull toward Kelp Reef's tall far plants |

I chose from the geometry, because I could not render. The rendered sheet shows A and B side by side (rows 1 and 2), so the reviewer can overrule.

## Render the review evidence (Board)

```
godot --headless --path . --script res://art_src/pool_bg/themes/tools/render_themes.gd
```

The command writes into `art_src/review/SOU-M6-05b/`: six `mock_<theme>_<1920|2400|2640>.png`, `review_sheet.png` and `preflight.txt`. The layout is in `art_src/review/SOU-M6-05b/README.md`. The script exits 1 if a file cannot be read or written, or if a counted check fails. The images are written first.

## Self-check (author; not an approval)

| Check | Result |
|---|---|
| Three SVGs per theme, 1000 × 1500, SOU-193 header format | yes |
| P1 geometry | the canvas and the layer slots are the standard scene's; no wall, floor or surface art |
| P2 play-area floor `#1257B3` (lum 0.10), hue 135–270, lum ≤ 0.85 | by hand: Twilight darkest point y 1150 ≈ lum 0.160, hue 230–245, top lum 0.557; Emerald darkest y 1150 ≈ lum 0.31, hue 167–175, brightest ≈ 0.83. Vignettes stop at x 200 and 800. **The preflight measures these** |
| P3 ΔE ≥ 12 to the 33 bases at top, 40 %, y 1150, floor | by hand: Twilight minimum ≈ 13.5 (y 1150 against the Classic whale); Emerald minimum ≈ 14.7 (40 % against the Candy turtle). **The preflight measures these** |
| P4 no red / orange / pink over 12 px in the tide band | the three SVGs hold no warm colour above y 1290. The only pink is the shared `coral_fan` near plant at the floor. The preflight scans the composed scene |
| P5 no navy, far 15–45 %, ≤ 2 swimmers at 0.14–0.28, ≤ 8 near plants outside x 260–740 | no `#2B2D42` in any file; far opacities Twilight 0.22 / 0.32, Emerald 0.18 / 0.24 / 0.32; swimmers 0.18 / 0.16; near 5 / 6, all outside the band |
| P6 mid heights and "not a special" | mid tops: Twilight walls about y 1290, middle 1422; Emerald walls 1287 (weed tips), middle 1418 (limits 1284 / 1410). Mounds sit flat on the floor: no ring, no white sphere, no hanging parts |
| P9 size | 10.3 KB and 8.6 KB per theme |
| P10 shared art, frame, order | untouched (only new files in the write set) |
| Exports parse | `godot --headless --path . --import`: the 6 theme SVGs imported, no error or warning; `godot --headless --path . --quit` exits with no error or warning |
| Hand-authored, no model, nothing traced | yes |
| Look at target size, piece readability, the mock screenshots, the measured numbers | **UNVERIFIED**: no SVG rasteriser is available to `game-artist` (`art-ops` cannot read SVG, and `godot --script` is refused). The Board renders them |
