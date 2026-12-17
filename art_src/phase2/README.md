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
- the four tank backdrops (952 x 1800) are opaque at the top centre and along the two crop rows (y 724 and 904: the
  top edge of a 1076 and an 896 tank, `phase2-design.md` 2.2 / 2.3), and both top corner pixels are transparent (the
  rx 48 clip). Round 1's flat-top-rows rule is retired: the spec anchors the file to the tank's bottom and crops it
  at the top instead of extending a colour upward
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
| `tank_frame2.png` | 480 x 480 | the glass bezel over backdrop, residents and decor, stretched to the tank rect 952 x (896..1796); bezel 13 px + outlines, window inset 16, lip 8 px below; the backdrop's rx 48 corners are covered by the bezel. The spec (part 8) says "margins 64": this file's margins are the ones here, 96 / 96 / 96 / 104 (its corner radius is larger than 64) | no | 96 / 96 / 96 / 104 |
| `tank_back_blue_lagoon.png`, `tank_back_sunset_reef.png`, `tank_back_deep_blue.png`, `tank_back_kelp_forest.png` | 952 x 1800 | the four backdrops of `data/aquarium.json` (`phase2-design.md` 2.3): a 952 x 1800 box **anchored to the tank's bottom and cropped at the top** on a shorter tank, never stretched; clipped rx 48; **sand = the bottom 147 px** (`AQUA_SAND_PX` unchanged) from y 1653, crest y 1638..1662. The lower 1130 rows are the approved round 1 picture; above them lies calm deeper water with the surface light at the very top, so the top edge is quiet wherever the crop falls (y 724..904 for 1076..896 tall tanks) | no | – |
| `tank_light.png` | 476 x 360 | soft rays in a 952 x 600 box at the tank's top (2.3 layer 2), over the backdrop and under the residents; white-with-alpha only, so `CanvasItemMaterial` ADD or a normal mix are both safe; fades out by y 500 of 600 | no | – |
| `tank_front_left.png`, `tank_front_right.png` | 260 x 420 | low foreground plants and stones in the 260 x 420 boxes of 2.3 layer 4, bottom-left and bottom-right corners of the glass, 16 px in from the inner edge; in front of the fish, behind every placed item, under the frame; they fade to 0 before every border | no | – |

### Tabs

| File | Size | Use | Mipmaps | Nine-patch |
| --- | --- | --- | --- | --- |
| `tab_plate.png` | 160 x 168 | an unselected tab, a 136 x 136 nine-patch chip (4.1); icon centre (80, 78) of the file at 80 px (at 136 x 136: centre y 60) | no | 44 / 44 / 44 / 60 |
| `tab_plate_on.png` | 160 x 168 | the selected tab: the **whole plate gold** (round 2), raised 4 px, cream inner ring, gold halo; **move the icon up 4 px** (centre y 56 at 136 x 136) | no | 44 / 44 / 44 / 60 |
| `tab_plants`, `tab_coral`, `tab_shells`, `tab_fun`, `tab_backdrops`, `tab_trophies` | 160 x 160 | full-colour tab icons, drawn 80 (`AQUA_TAB_ICON`; 68 on an unselected tab, 4.1). Round 2: each drawing fills the file (about 4..156), scaled 1.18 to 1.38 about its centre | yes | – |

### Decor cards

| File | Size | Use | Mipmaps | Nine-patch |
| --- | --- | --- | --- | --- |
| `card_plate.png`, `card_plate_selected.png`, `card_plate_locked.png` | 232 x 280 | the card (`AQUA_CARD`): cream area x 15..217, y 15..255. Layout per `phase2-design.md` 4.3: picture box 176 x 148 at top 14 (x 28..204, y 14..162), name row y 170 (40 tall), state line y 218 (48 tall: icon 44 + text 40), the count chip (`book_chip` 72 x 36) at the picture box's lower right, the in-tank mark (`state_in_tank` 36) at its upper right 14 in. `_selected` has the gold ring (the active backdrop); `_locked` is grey **and hatched** (round 2) for Can't afford and Locked trophy | no | 40 / 40 / 40 / 48 |
| `state_owned`, `state_place`, `state_in_tank`, `state_lock` | 96 x 96 | the state line icons (44), the in-tank mark (36), the Book's lock and the Reward check (36) | yes | – |
| `select_mark.png` | 320 x 120 | the landing mark (4.2): stretched to 1.4 x the item's width by 0.25 x that (at least 120 x 30), alpha 0.7, on the sand under the selected item | no | – |

### Ocean Book

| File | Size | Use | Mipmaps | Nine-patch |
| --- | --- | --- | --- | --- |
| `book_card_small` (aqua), `_medium` (coral pink), `_big` (violet), `_giant` (gold), `_locked` (muted blue) | 296 x 296 | the list card (`BOOK_CARD`): round window centre (148, 118) r 94; name plate x 28..268, y 220..264 (text row centre y 242); the group chip 112 x 36 at (12, 12). **Deviation from `phase2-design.md` 5.1 to flag:** the spec puts the picture in y 24..240 with radius 80 / 90 / 100 / 108 by group and the name in the bottom 56 px; this card's window holds r 94 at most and its name plate is y 220..264, so the mock uses the window centre, radii 80 / 88 / 92 / 94 and the plate row | no | – |
| `book_chip.png` | 120 x 48 | the chip, **white, tinted in code** (modulate). Group chips on the list (112 x 36): tinted in the group colour, small `#4FD3E6`, medium `#FF7A8A`, big `#A66BE0`, giant `#FFC531`, white text 24 with a navy outline 3 (**approved by the Board 2026-12-17**, it wins over the spec's cream chip); the count chip on decor cards (72 x 36) and the size chip on the page (320 x 56): tinted cream `#FFF3D6`, navy text | no | 24 / 20 / 24 / 26 |
| `book_header.png`, `book_header_gold.png` | 400 x 120 | the progress header, 952 x 120 (5.1): "n / 11" 52 px at x + 32, the bar 520 x 36 right-aligned (right at x + 920); gold at 11 / 11 with the crown; cream area y 14..94 (centre 54) | no | 60 / 48 / 60 / 60 |
| `book_bar_track.png` | 200 x 40 | the bar's trough (520 x 36), inner area x 6..194, y 8..32 at 200 x 40 | no | 20 / 18 / 20 / 18 |
| `book_bar_fill.png` | 200 x 40 | the gold fill, drawn at the track's box and **clipped** to n / 11 of its width (5.1) | no | 16 / 14 / 16 / 14 |
| `book_stage_small`, `_medium`, `_big`, `_giant` | 760 x 700 | the page picture of the group (5.2: 760 x 700 at every size of the brief); the creature sits at the centre (380, 350) at the 5.2 radius; a **fixed picture**, its corners hold scenery, so at 560 (under the supported minimum) it is fitted by aspect rather than stretched as the part 8 nine-patch; `_giant` keeps the gold light above and turns to warm violet water below (round 2) | no | – |
| `book_note.png` | 952 x 180 | the fact / hint note, a **fixed picture** with its tail at the top centre (5.2); text area x 48..904, y 44..156 (row centre y 100) | no | – |
| `book_stat_tile.png` | 200 x 120 | one stat tile, 296 x 150 (5.2): caption 30 px at y 46, value 40 px at y 100 of 150 | no | 40 / 36 / 40 / 44 |
| `seal_new.png` | 128 x 128 | the NEW seal on a card never opened, drawn 64 (`BOOK_SEAL`); "NEW" is paths | yes | – |
| `sparkle.png` | 64 x 64 | the milestone particle (scaled, rotated and faded by the UI) | yes | – |

### Shared

| File | Size | Use | Mipmaps | Nine-patch |
| --- | --- | --- | --- | --- |
| `title_ribbon.png` | 728 x 180 | the purple ribbon of the Home logo without text, fitted by aspect into a 560 x 120 box (Aquarium, left-aligned) or 640 x 130 (Book); the title goes on the arch, centre line y = 97 - 22 (1 - u^2), u = (x - 364) / 300 (file units; the band is y 30..120 at the middle) | yes | – |
| `panel_cream.png` | 400 x 400 | the large cream panel (the Book page, 1000 x P); cream inset 19 | no | 60 / 60 / 60 / 72 |
| `button_back.png`, `button_back_pressed.png` | 360 x 140 | Home's cream button (the Levels bar build): Back 952 x 136, Put away 464 x 136, Back on the page 608 x 136; label row centre y 64 of 140 (62 at 136 tall; pressed: +8) | no | 72 / 56 / 72 / 74 |
| `button_arrow.png`, `button_arrow_pressed.png` | 160 x 168 | Home's blue button with a navy chevron pointing right, fitted into the 136 x 136 box (129 x 136); `flip_h` for "previous" | no | – |

Pressed states share the canvas and margins of the normal state; the body sits 8 px lower and the UI moves the content
down by the same amount. Mipmaps only help with `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS`; that is the `gameplay-programmer`'s
import and filter setting.

## Rules kept from Home

- UI and items: navy `#2B2D42` outline, gradient, rim light, gloss clipped inside the shape, a lower lip on every surface.
- Scenery (backdrops, stages, front corners): painted, no navy outline; a thin darker edge of each piece's own hue, rim
  light from above, soft shade below; the back layer bluer, softer and edgeless; corals and seaweed drawn before the
  rock they grow from; no straight cut edge (stems end in round tips, haze fades to 0, the front rocks fade to 0 at the
  file's bottom); water shapes (the `tab_backdrops` crests) are round lobes.
- Backdrops: the file is bottom-anchored and top-cropped (`phase2-design.md` 2.3), so the upper water is calm (one
  gradient, surface light only at the very top, soft rays that fade by y 900) and nothing busy sits where a crop
  edge can fall.

## Round 2 (Board review of the round 1 render, 2026-12-17)

Kept the style of everything. Changed: the backdrops to the 952 x 1800 box (the lower 1130 rows kept, calm water
above with the light at the top); the front corners exported at 260 x 420; the stages at 760 x 700 with the Giant
stage under water (violet below the gold light); the note as a 952 x 180 speech-bubble picture with its tail at the
top centre; the locked card hatched; the selected tab plate all gold; the tab icons filling their files; the mocks
re-laid to `docs/design/phase2-revamp/phase2-design.md` (ribbon and plate texts centred on the cap height, the
real `coin_small` icon, no "+" on the coin pill, the tank clipped to the glass, the in-tank mark and the count chip
of 4.3, the group chips tinted as approved).

**Where the spec and the files differ** (the build Task's call; listed in the handoff):
- `tank_frame2` margins are 96 / 96 / 96 / 104, not 64 (part 8); the box is the same.
- Book card internals (above): window centre (148, 118) r 94 and the name plate row y 242, instead of the spec's
  y 24..240 picture box, radii up to 108 and the bottom-56 name row.
- The stages and the note are fixed pictures, not nine-patches (part 8 lists margins 80 for the stages).
- The mocks place the residents on the rows of 3.2 with the body box centred on the lane (the direction flips the
  art; which way the Classic art faces is the build's check).

## Review sheets (`art_src/review/SOU-phase2/`)

Made by the exporter: `mock_aquarium_1080x1920.png` (the 2.1 layout at 1080 x 1920: 11 residents on the 3.2 rows,
4 decor and the lamp, the chest selected with the outline and the landing mark, Shells tab selected, the four card
states of 4.3), `mock_book_list_1080x1920.png` (9 / 11: seen, two new with the seal, two locked),
`mock_book_list_full_1080x1920.png` (11 / 11, gold header, crown and the shine's sparkles),
`mock_book_page_giant_1080x1920.png` (Whale), `mock_book_page_locked_1080x1920.png` (Blue whale locked), each with a
`*_vs_before.png` beside its `before_*.png`; `parts_sheet.png` (every export), `backdrops_sheet.png` (the four
backdrops in the frame with the light and the front corners at 896 and 1796 tall), `panels_stretch_sheet.png` (every
nine-patch at 300 / 600 / 900), `preflight.txt`. The round 1 render (commit `3c21104` sources) is kept in git history
on this branch for the before / after comparison.

## Lane and candidates

L1 with **one candidate per item**: the brief and the approved Home fix layout, silhouettes and colours. The `director`
may ask for alternatives on any item after the render.

## Provenance

Original. Every file is hand-authored SVG text, made by `game-artist` for SOU-230. `button_back*` and `title_ribbon`
reuse geometry of the SOU-227 Home files (the Levels bar and the logo ribbon); the branch corals, seaweed ribbons,
boulders and the starfish reuse the Home reef and seabed builds.
