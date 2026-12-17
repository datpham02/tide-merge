# UI revamp Phase 2 art: My Aquarium and Ocean Book (SOU-230)

Author: `game-artist`. Direction: the approved Home (SOU-227, `art_src/home/`, `assets/ui/art/home/`,
`art_src/review/SOU-home/home_mock_1080x1920.png`) and the brief `docs/design/phase2-revamp/README.md`. Every file here
is hand-authored SVG text. No image model was used, nothing was traced, and nothing was copied from another game. No
creature and no number is painted into any file; no `<text>`, `<image>` or font anywhere. The one open choice of the
brief (`tab_fun`: anchor or chest) is the **anchor**, because the chest glyph already exists as the reward chest of the
game-over flow (`assets/ui/art/m4/chest.png`).

## Pipeline

| Step | Command (repository root) | Who |
| --- | --- | --- |
| Export, check, review sheets | `godot --headless --path . --script res://art_src/phase2/tools/export_phase2.gd` | Board (the permission layer does not let `game-artist` run `--script`) |
| Import the new PNGs | `godot --headless --path . --import` | Board or `game-artist` |

`tools/export_phase2.gd` is a task-local artwork production script (kind 3), started from `art_src/home/tools/export_home.gd`.
It is deterministic and writes only into `assets/ui/art/phase2/` and `art_src/review/SOU-phase2/`. It also writes
`art_src/review/SOU-phase2/preflight.txt`, the check report:

- no `<text>`, `<tspan>`, `<textPath>`, `<image>`, `<foreignObject>` or `font-family` in any SVG
- each PNG has its expected size; no side is above 2048
- the four tank backdrops are opaque at the top centre, their top 20 rows are one flat colour (the engine extends that
  colour upward on a taller tank), and their corner pixel is transparent (the rx 48 clip)
- every other file has a transparent top-left pixel
- **fade test:** every file that is meant to fade is fully transparent along the borders it fades on
  (`tank_light` left, right and bottom; `tank_front_left`, `tank_front_right`, `select_mark` and `sparkle` on all four)
- total runtime weight is at most 4 MB
- the font licence file exists; the weight axis took effect (the review labels are set from the game's own OFL font)

The exit code is 1 on any failure. The script writes a `.import` sidecar only for a PNG that has none yet.

## Runtime files (`assets/ui/art/phase2/`)

Sizes are display pixels at the 1080 base width. "Nine-patch L / T / R / B" are the margins; "–" is a fixed-size picture.

### Tank

| File | Size | Use | Mipmaps | Nine-patch L / T / R / B |
| --- | --- | --- | --- | --- |
| `tank_frame2.png` | 480 x 480 | the glass bezel over backdrop, residents and decor, stretched to 952 x (1090..1800); bezel 13 px + outlines, window inset 16, lip 8 px below; the backdrop's rx 48 corners are covered by the bezel | no | 96 / 96 / 96 / 104 |
| `tank_back_blue_lagoon.png`, `tank_back_sunset_reef.png`, `tank_back_deep_blue.png`, `tank_back_kelp_forest.png` | 952 x 1130 | the four backdrops of `data/aquarium.json`, drop-in for `assets/aquarium/backdrops/<id>.png` (same canvas, clipped rx 48, **sand from y 983 = the bottom 13 %**, crest y 968..992; `UiTokens.AQUA_BACKDROP_SIZE` and `AQUA_SAND_PX` unchanged). The top 24 rows are one flat colour, so `TankBackdrop`'s upward extension joins without a seam | no | – |
| `tank_light.png` | 476 x 360 | soft rays, drawn x2 (952 x 720) anchored to the tank's top, over the backdrop and under the residents; white-with-alpha only, so `CanvasItemMaterial` ADD or a normal mix are both safe; fades out by y 600 of 720 | no | – |
| `tank_front_left.png`, `tank_front_right.png` | 180 x 260 | low foreground plants and stones, bottom-left and bottom-right corners of the tank, drawn over residents and decor, under the frame; they fade to 0 before every border | no | – |

### Tabs

| File | Size | Use | Mipmaps | Nine-patch |
| --- | --- | --- | --- | --- |
| `tab_plate.png` | 160 x 168 | an unselected tab, drawn 136 x 143 (`AQUA_TAB`); icon centre (80, 78) of the file at 80 px | no | 44 / 44 / 44 / 60 |
| `tab_plate_on.png` | 160 x 168 | the selected tab: raised 4 px, gold rim and halo, brighter; **move the icon up 4 px** | no | 44 / 44 / 44 / 60 |
| `tab_plants`, `tab_coral`, `tab_shells`, `tab_fun`, `tab_backdrops`, `tab_trophies` | 160 x 160 | full-colour tab icons, drawn 80 (`AQUA_TAB_ICON`) | yes | – |

### Decor cards

| File | Size | Use | Mipmaps | Nine-patch |
| --- | --- | --- | --- | --- |
| `card_plate.png`, `card_plate_selected.png`, `card_plate_locked.png` | 232 x 280 | the card (`AQUA_CARD`): cream area x 15..217, y 15..255; picture 168 centred on (116, 108); name row centre y 206; price or count row centre y 236; state badge 48 centred on (196, 36) | no | 40 / 40 / 40 / 48 |
| `state_owned`, `state_place`, `state_in_tank`, `state_lock` | 96 x 96 | card state badges, drawn 48 (`AQUA_CARD_BADGE`); `state_lock` is also the Book's lock (44) | yes | – |
| `select_mark.png` | 320 x 120 | the gold ellipse under the selected decor item, on the sand, scaled to about 1.3 x the item's width and centred on its foot | no | – |

### Ocean Book

| File | Size | Use | Mipmaps | Nine-patch |
| --- | --- | --- | --- | --- |
| `book_card_small` (aqua), `_medium` (coral pink), `_big` (violet), `_giant` (gold), `_locked` (muted blue) | 296 x 296 | the list card (`BOOK_CARD`): round window centre (148, 118) r 94 (`BOOK_CARD_RADIUS_PX`); name plate x 28..268, y 220..264 (text row centre y 242); chip top-left at (18, 16) | no | – |
| `book_chip.png` | 120 x 48 | the group name pill, **white, tinted in code** (modulate): small `#4FD3E6`, medium `#FF7A8A`, big `#A66BE0`, giant `#FFC531`; text row centre y 22 | no | 24 / 20 / 24 / 26 |
| `book_header.png`, `book_header_gold.png` | 400 x 120 | the progress pill (drawn about 640 x 120); gold at 11 / 11; cream area y 14..94 (centre 54) | no | 60 / 48 / 60 / 60 |
| `book_bar_track.png` | 200 x 40 | the bar's trough, inner area x 6..194, y 8..32 | no | 20 / 18 / 20 / 18 |
| `book_bar_fill.png` | 200 x 40 | the gold fill, drawn at the same origin as the track at width 12 + 388 x n / 11 (at 400 wide); minimum 32 | no | 16 / 14 / 16 / 14 |
| `book_stage_small`, `_medium`, `_big`, `_giant` | 900 x 560 | the page picture of the group; the creature (`BOOK_PAGE_PICTURE`) goes in the calm middle, centre (450, 250) | no | – |
| `book_note.png` | 400 x 160 | the fact / hint panel; text area x 24..376, y 20..134 | no | 48 / 40 / 48 / 52 |
| `book_stat_tile.png` | 200 x 120 | one fact tile (first reached, made n times, reward): caption row centre y 36, value row centre y 74 | no | 40 / 36 / 40 / 44 |
| `seal_new.png` | 128 x 128 | the NEW seal on a card never opened, drawn 64 (`BOOK_SEAL`); "NEW" is paths | yes | – |
| `sparkle.png` | 64 x 64 | the milestone particle (scaled, rotated and faded by the UI) | yes | – |

### Shared

| File | Size | Use | Mipmaps | Nine-patch |
| --- | --- | --- | --- | --- |
| `title_ribbon.png` | 728 x 180 | the purple ribbon of the Home logo without text; the title goes on the arch, centre line y = 97 - 22 (1 - u^2), u = (x - 364) / 300 (file units); drawn 500..600 wide | yes | – |
| `panel_cream.png` | 400 x 400 | the large cream panel (Book list, Book page); cream inset 19 | no | 60 / 60 / 60 / 72 |
| `button_back.png`, `button_back_pressed.png` | 360 x 140 | Home's cream button (the Levels bar build); label row centre y 64 (pressed: 72) | no | 72 / 56 / 72 / 74 |
| `button_arrow.png`, `button_arrow_pressed.png` | 160 x 168 | Home's blue button with a navy chevron pointing right; `flip_h` for "previous"; drawn 136 x 143 (`BOOK_ARROW`) | no | – |

Pressed states share the canvas and margins of the normal state; the body sits 8 px lower and the UI moves the content
down by the same amount. Mipmaps only help with `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS`; that is the `gameplay-programmer`'s
import and filter setting.

## Rules kept from Home

- UI and items: navy `#2B2D42` outline, gradient, rim light, gloss clipped inside the shape, a lower lip on every surface.
- Scenery (backdrops, stages, front corners): painted, no navy outline; a thin darker edge of each piece's own hue, rim
  light from above, soft shade below; the back layer bluer, softer and edgeless; corals and seaweed drawn before the
  rock they grow from; no straight cut edge (stems end in round tips, haze fades to 0, the front rocks fade to 0 at the
  file's bottom); water shapes (the `tab_backdrops` crests) are round lobes.
- Backdrop top band: the flat colour and the engine's extension are the reason every ray, glow and vignette starts at
  alpha 0 below y 24.

## Review sheets (`art_src/review/SOU-phase2/`)

Made by the exporter: `mock_aquarium_1080x1920.png` (11 residents spread, 5 decor, the chest selected, Shells tab
selected, four card states), `mock_book_list_1080x1920.png` (9 / 11: seen, two new with the seal, two locked),
`mock_book_list_full_1080x1920.png` (11 / 11, gold header), `mock_book_page_giant_1080x1920.png` (Whale),
`mock_book_page_locked_1080x1920.png` (Blue whale locked), each with a `*_vs_before.png` beside its `before_*.png`;
`parts_sheet.png` (every export), `backdrops_sheet.png` (the four backdrops in the frame with the light and the front
corners), `panels_stretch_sheet.png` (every nine-patch at 300 / 600 / 900), `preflight.txt`. The mocks are laid out by
the exporter; the exact spec (the parallel SOU Task) wins later.

## Lane and candidates

L1 with **one candidate per item**: the brief and the approved Home fix layout, silhouettes and colours. The `director`
may ask for alternatives on any item after the render.

## Provenance

Original. Every file is hand-authored SVG text, made by `game-artist` for SOU-230. `button_back*` and `title_ribbon`
reuse geometry of the SOU-227 Home files (the Levels bar and the logo ribbon); the branch corals, seaweed ribbons,
boulders and the starfish reuse the Home reef and seabed builds.
