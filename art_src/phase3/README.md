# UI revamp Phase 3 art: Skins, Shop and Ranking (SOU-234)

Author: `game-artist`. Direction: the approved Home (SOU-227), My Aquarium and Ocean Book (SOU-230..232) in
`art_src/home/`, `art_src/phase2/`, `assets/ui/art/home/`, `assets/ui/art/phase2/`, their renders in
`art_src/review/SOU-home/`, `SOU-phase2/`, `SOU-231/`, `SOU-232/`, and the brief `docs/design/phase3-revamp/README.md`
with its six `before_*.png`. Every file here is hand-authored SVG text. No image model was used, nothing was traced,
and nothing was copied from another game. No creature, no player picture, no number and no label is painted into any
file ("NEW" on `badge_new` is paths); no `<text>`, `<image>` or font anywhere.

## Pipeline

| Step | Command (repository root) | Who |
| --- | --- | --- |
| Export, check, review sheets | `godot --headless --path . --script res://art_src/phase3/tools/export_phase3.gd` | Board (the permission layer does not let `game-artist` run `--script`) |
| Import the new PNGs | `godot --headless --path . --import` | Board or `game-artist` |

`tools/export_phase3.gd` is a task-local artwork production script (kind 3), started from
`art_src/phase2/tools/export_phase2.gd`. It is deterministic and writes only into `assets/ui/art/phase3/` and
`art_src/review/SOU-phase3/`. It also writes `art_src/review/SOU-phase3/preflight.txt`, the check report:

- no `<text>`, `<tspan>`, `<textPath>`, `<image>`, `<foreignObject>` or `font-family` in any SVG
- each PNG has its expected size; no side is above 2048
- every file has a transparent top-left pixel (every Phase 3 file is a rounded or round shape)
- the three stages and the state scene are opaque at the centre and 60 px inside each corner
- total runtime weight is at most 4 MB
- the font licence file exists; the weight axis took effect (the review labels are set from the game's own OFL font)

The exit code is 1 on any failure. The script writes a `.import` sidecar only for a PNG that has none yet. The mocks
reuse the Phase 1 / 2 runtime PNGs (ribbon, cream panel, card plates, tab plates, Back, chip, lock, Play) read-only.

## Runtime files (`assets/ui/art/phase3/`)

Sizes are display pixels at the 1080 base width. "Nine-patch L / T / R / B" are the margins; "–" is a fixed-size
picture. The exact Phase 3 spec is written in parallel and wins where it differs; the layout values below are the
ones the mocks use.

### Skins

| File | Size | Use | Mipmaps | Nine-patch L / T / R / B |
| --- | --- | --- | --- | --- |
| `stage_creatures.png` | 952 x 1000 | the preview behind the Creatures tab: a bright reef nook. Calm middle x 150..800, y 60..760 (water, light, haze only); the set's eleven creatures go there (mock: three rows at stage y 300 / 520 / 740, columns 190 apart, radius x 952 / 100 x 0.5 clamped 44..92, each in its bubble); decoration at the edges and the sand from y 850. A fixed picture, fitted by aspect on a shorter box | no | – |
| `stage_pools.png` | 952 x 1000 | the preview behind the Pools tab: a framed window. Cream mat, light blue bezel, the GLASS x 72..880, y 72..928 (radius 40) is where the UI draws the theme's own backdrop and sample pile (the Classic water painted inside is the fallback) | no | – |
| `stage_effects.png` | 952 x 1000 | the preview behind the Effects tab: a soft spotlight on deep violet water; the light cone lands on the sand at (476, 850), where the sample merge fires; calm middle x 150..800, y 60..780 | no | – |
| `tab_creatures`, `tab_pools`, `tab_effects` | 160 x 160 | full-colour tab icons on the Phase 2 `tab_plate` / `tab_plate_on`, drawn 80 (selected, centre y 56 of 136) and 68 (centre y 60); each fills its file | yes | – |
| `badge_equipped.png` | 96 x 96 | the gold scalloped check at the card's upper right, 48 px (centre 14 + 24 in from the top and right) | yes | – |
| `badge_owned.png` | 96 x 96 | the green check (the Aquarium's Owned mark), same place and size | yes | – |
| `badge_new.png` | 144 x 72 | the coral "NEW" pill at the card's upper left, 96 x 48 (6 in) | yes | – |

The cards stay the Phase 2 `card_plate` / `card_plate_selected` / `card_plate_locked` (232 x 280). Mock layout:
picture 148 box at (116, 88), name 32 px at y 190, the state line at y 242 (Equipped in gold text with the badge,
Owned with the badge, coin + price, the locked condition's progress). A selected locked card keeps the grey hatched
plate and gets the one 6 px gold outline. The action row: Back 296 x 136 and the action 632 x 136 (gold `home_play`
for Buy; cream `button_back` with the badge for Equipped, with the lock for a locked condition).

### Shop

| File | Size | Use | Mipmaps | Nine-patch |
| --- | --- | --- | --- | --- |
| `shop_card.png` | 480 x 240 | one power-up card, drawn 952 x 240; the icon well (centre (108, 116), r 78) is in the left cap; cream area x 15..465 (right edge moves with the width), y 15..215; text column from x 212 (name 44 at y 72, line 30 at y 124, "Owned" + pips at y 172); the button 260 x 112 right-aligned 20 in from the cream edge, centred on y 118 | no | 200 / 44 / 44 / 52 |
| `shop_icon_pop`, `shop_icon_shrink`, `shop_icon_wave` | 160 x 160 | the three power-ups in the new style, silhouettes kept from the in-game glyphs (`art_src/icons/powerup_*.svg`), drawn 120 in the well | yes | – |
| `pip_on.png`, `pip_off.png` | 48 x 48 | the owned count as pips: max pips, n on; drawn 28, 36 apart, after "Owned" | yes | – |
| `chest_strip.png` | 600 x 200 | the daily chest row, drawn 952 x 200; the chest is in the left cap (x 36..216); the cream text plate x 236..(width - 16), y 36..160: title row centre y 72, state row y 124 | no | 264 / 60 / 60 / 70 |

Button states on the card (decision 2 of the brief, shown before a tap): affordable = gold `home_play` with coin +
price; too expensive = cream `button_back` with the price in the short-coins red `#B3122E`; full = cream with "Full".

### Ranking

| File | Size | Use | Mipmaps | Nine-patch |
| --- | --- | --- | --- | --- |
| `podium_1.png` | 304 x 300 | the gold middle step | no | – |
| `podium_2.png` | 304 x 250 | the silver left step | no | – |
| `podium_3.png` | 304 x 220 | the bronze right step | no | – |
| `medal_1`, `medal_2`, `medal_3` | 144 x 144 | gold / red ribbon, silver / blue, bronze / green; 112 over the podium (centre 52 above the step's top), 72 in a list row | yes | – |
| `rank_row.png`, `rank_row_alt.png` | 400 x 112 | odd / even rows, drawn 952 x 112, 8 apart; centre line y 54 (cream y 12..96); medal or place centred at x + 76, name from x + 136, value right-aligned at x + 912 | no | 48 / 40 / 48 / 52 |
| `rank_own.png` | 400 x 112 | the player's row, gold and the brightest, pinned under the list and on the player's rank in the list; centre line y 52 (body y 6..98) | no | 48 / 40 / 48 / 52 |
| `state_scene.png` | 952 x 1000 | behind the empty, signed-out, offline and error states; the creature at about (476, 340) of the scene, two text lines at scene y 580 / 642; pale calm middle so navy text reads | no | – |

Podium: the three steps share the width 304 and the plate / band offsets from their tops, so the UI aligns their
bottoms on one floor line (2, 1, 3 from the left, 20 apart, from x 64): name plate x 24..280, y 70..126 of the step
(row centre y 98, navy), value band x 44..260, y 146..200 (row centre y 173, white text with a navy outline 4). With
fewer than three rows the medals stay in the rows (decision 3).

## Rules kept from Home and Phase 2

- UI parts: navy `#2B2D42` outline, gradient, rim light, gloss clipped inside the shape, a lower lip on every surface;
  the light blue rim `#E6F8FF -> #ADE0FB -> #7CC6F2` with the cream `#FFFDF6 -> #FFF4DA -> #F6E2B8`; gold = the Play
  ramp `#FFF3A0 -> #FFC531 -> #E08E0C` with the lip `#C77A08 -> #9A5A06`.
- Scenery (stages, state scene): painted, no navy outline; a thin darker edge of each piece's own hue, rim light from
  above, soft shade below; the back layer bluer, softer and edgeless; corals and seaweed drawn before the rock they
  grow from; no straight cut edge (stems end in round tips, haze fades to 0); highlights clipped inside their shape.
- Icons fill their file; nothing extends past the plate it belongs to; text rows are centred in their plates.

## Review sheets (`art_src/review/SOU-phase3/`)

Made by the exporter: `mock_skins_creatures_1080x1920.png` (Creatures tab: Classic equipped, Candy Shore for sale,
Neon Reef for sale with NEW), `mock_skins_effects_locked_1080x1920.png` (Effects tab: the locked earned Pearl
Shimmer selected, 7 / 11), `mock_shop_1080x1920.png` (60 coins: Pop too expensive, Shrink full, Wave affordable, the
chest strip), `mock_ranking_list_1080x1920.png` (podium 2-1-3 with medals, ranks 4..8 with the player on 7 in gold,
the pinned own row), `mock_ranking_empty_1080x1920.png`, `mock_ranking_signed_out_1080x1920.png`, each with a
`*_vs_before.png` beside its `before_*.png`; `parts_sheet.png` (every export), `marks_sheet.png` (tabs, medals,
badges, pips and shop icons at display size on their plates), `panels_stretch_sheet.png` (every nine-patch at
400 / 700 / 952), `preflight.txt`.

## Lane and candidates

L1 with **one candidate per item**: the brief, the approved Home / Aquarium / Book parts and the before pictures fix
layout, silhouettes and colours. The `director` may ask for alternatives on any item after the render.

## Provenance

Original. Every file is hand-authored SVG text, made by `game-artist` for SOU-234. The cream / rim / lip builds reuse
the geometry of `art_src/phase2/card_plate.svg`, `button_back.svg` and `tab_plate_on.svg`; the stages reuse the
`book_stage_*` build and the Home reef pieces (seaweed ribbons, branch corals, boulders, starfish); the badges reuse
the `badge_alert` / `state_owned` build; `badge_new` reuses the `seal_new` letter paths; the shop icons keep the
silhouettes of `art_src/icons/powerup_pop.svg`, `powerup_shrink.svg` and `powerup_wave.svg` (SOU-136).
