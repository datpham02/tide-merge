# Home revamp art (SOU-227, Phase 1)

Author: `game-artist`. Reference: the Board's `docs/design/home-revamp/concept.webp` (2026-12-17), which sets the
direction, not the pixels. Every file here is hand-authored SVG text. No image model was used, nothing was traced,
and nothing was copied from another game. No creature is painted into any file, and no panel has a number or label.

## Pipeline

| Step | Command (repository root) | Who |
| --- | --- | --- |
| Export, check, review sheets | `godot --headless --path . --script res://art_src/home/tools/export_home.gd` | Board (the permission layer does not let `game-artist` run `--script`) |
| Import the new PNGs | `godot --headless --path . --import` | Board or `game-artist` |

`tools/export_home.gd` is a task-local artwork production script (kind 3). It is deterministic and writes only into
`art_src/home/generated/`, `assets/ui/art/home/` and `art_src/review/SOU-home/`. It also writes
`art_src/review/SOU-home/preflight.txt`, the check report:

- no `<text>`, `<tspan>`, `<textPath>`, `<image>`, `<foreignObject>` or `font-family` in any SVG, and no marker left unreplaced
- each PNG has its expected size; no side is above 2048
- the far backdrop is opaque; every other layer has a transparent top-left pixel
- total runtime weight is at most 4 MB
- the font licence file exists; the weight axis took effect

The exit code is 1 on any failure. The script writes a `.import` sidecar only for a PNG that has none yet, so the
per-asset mipmap choice below is in place before the first import.

## Logo lettering

Sources: `home_logo_template.svg` (splash crown, gold crown, ribbon and stars, plus three markers) and
`tools/export_home.gd`. The script reads the glyph outlines of the game's own font,
`assets/ui/fonts/Fredoka-Variable.ttf`, through Godot's TextServer at weight 700. The licence is the SIL Open Font
License, `assets/ui/fonts/OFL.txt`, present in the repository. The script turns the outlines into SVG paths and
reshapes them:

- an arched baseline (SPLASH 14 px, MERGE 18 px)
- alternate letter tilt ±2.5°
- the middle letters up to 5 % larger
- tight outline spacing, so the navy outlines fuse between the letters

It then builds each word in layers: drop shadow, navy outline 13 (with the bevel copy), bevel side (blue under
SPLASH, amber under MERGE), gradient face, a top gloss and a per-letter highlight. The result,
`generated/home_logo.svg`, contains paths only. The OFL allows this: the logo is artwork made with the font. No font
software is modified or shipped in it.

## Runtime files (`assets/ui/art/home/`)

Sizes are display pixels at the 1080 base width.

| File | Size | Use | Mipmaps | Nine-patch L / T / R / B |
| --- | --- | --- | --- | --- |
| `home_backdrop_far.png` | 720 x 1320 | far water, drawn ×1.5–2 with "keep aspect covered", centred; soft, no outline; darker at the sides | no | – |
| `home_rays.png` | 720 x 900 | light rays, drawn ×2 (1440 x 1800), top-anchored, centred; they fade out by a third of the height; **additive** (`CanvasItemMaterial` blend ADD) or normal mix, both safe | no | – |
| `home_reef_left.png` | 320 x 1100 | left edge, bottom at the Levels button's top (spec 2.5); its bottom 180 px fade into water blue, so the cut does not show | no | – |
| `home_reef_right.png` | 320 x 1100 | right edge, the same | no | – |
| `home_seabed.png` | 1440 x 220 | full width, bottom-anchored, centred (x 180..1260 shows on 1080); the sand strip under the row and the two bottom corners carry the decoration, the centre is calm | no | – |
| `home_logo.png` | 900 x 760 | logo block; the spec's 720 x 520 box fits it as 616 x 520; the ribbon text is inside the file | yes | – |
| `splash_front.png` | 640 x 160 | in front of the centre creature; the spec's 420 x 80 box fits it as 320 x 80; low in the middle (crest y 118), high at the sides, the fill fades to 0 at the bottom (no hard line; it tucks behind the Best panel) | yes | – |
| `home_play.png` / `_pressed` | 440 x 240 | Play, drawn 880 x 240 (spec 2.1) | no | 150 / 100 / 150 / 110 |
| `home_panel_best.png` | 400 x 160 | Best Score, drawn 600 x 160, grows to 656 (spec 2.1) | no | 90 / 60 / 90 / 70 |
| `home_panel_levels.png` / `_pressed` | 360 x 140 | Levels bar, drawn about 830 x 140 | no | 72 / 56 / 72 / 74 |
| `home_nav_tile.png` / `_pressed` | 200 x 216 | nav tile, drawn about 184 x 216; icon area x 36..164, y 18..130; plate x 20..180, y 134..182 | no | 48 / 48 / 48 / 92 |
| `home_profile_card.png` | 520 x 120 | profile card (spec 2.1 / 4); avatar window centre (60, 60), creature disc 104 inside r 40; name row x 128..496, centre y 36; XP trough x 128..496, y 66..106 | no | 140 / 40 / 60 / 50 |
| `home_coin_pill.png` | 400 x 96 | coin pill (spec 2.1 / 5); coin centre (48, 48); number x 100..300; `icon_plus` (84) centred at (350, 48) | no | 100 / 36 / 56 / 36 |
| `icon_shop`, `icon_book`, `icon_tank`, `icon_skins`, `icon_settings` | 160 x 160 | nav icons, drawn 112–120 | yes | – |
| `icon_crown.png` | 112 x 112 | Best Score caption mark, drawn 46–56 | yes | – |
| `icon_plus.png` | 112 x 112 | green "+", drawn about 84 | yes | – |
| `icon_chevron.png` | 112 x 112 | Levels "go" mark, drawn about 52 | yes | – |
| `badge_alert.png` | 112 x 112 | red "!" badge on Book / Skins (and wherever a gold dot was), drawn 52–60 | yes | – |
| `badge_level.png` | 128 x 128 | gold star plate on the avatar ring; the UI sets the number, centred (64, 70) | yes | – |
| `laurel.png` | 112 x 160 | left laurel; mirror it (`flip_h`) for the right; drawn about 70 x 100 | yes | – |
| `ranking_button.png` | 180 x 180 | round Ranking button, nav tile style, drawn 120–132 | yes | – |

Pressed states share the canvas and the margins of the normal state. Their body sits lower: Play 12 px, Levels 8 px,
nav tile 8 px. The UI moves the content down by the same amount. Nine-patch panels stretch **horizontally**; keep the
native height. Mipmaps only help if the node's texture filter uses them (`TEXTURE_FILTER_LINEAR_WITH_MIPMAPS`); that
is the `gameplay-programmer`'s import and filter setting, flagged in the hand-off.

### Spec boxes (`docs/design/home-revamp/home-design.md` 2.1, merged after the panels were drawn)

Board decision (round 4): the spec box wins. Play (440 x 240), the profile card (520 x 120), the coin pill
(400 x 96) and the Best panel (400 x 160) are exported at the spec heights, lower lip included, with nine-patch
margins that fit (the table above). Levels 880 x 152 (file 140, stretches by 12 in the plain middle band) and the
nav tile 168 x 176 (file 200 x 216) are fine as they are.

### Reef edge rule (round 4)

Nothing in `home_reef_left` / `home_reef_right` touches the file's inner column or bottom row: the back haze is
radial blobs that fade to 0 inside the canvas, the lowest rock fades to alpha 0 toward the bottom, and corals and
seaweed are drawn before the rock they grow from so no flat foot shows. The exporter fails if the inner column
(x 319 on the left reef, x 0 on the right) or the bottom row has any non-transparent pixel.

### Scenery rule (round 3)

Navy `#2B2D42` outlines belong to the UI, the logo, the creatures and `splash_front` only. Scenery (rocks, corals,
seaweed, shells, the starfish, the sand) is painted: gradient fills, a thin darker edge of each piece's own hue,
rim light from above, a soft shade below, several tones per piece; the back layer is bluer, softer and has no edge.

### Values for the UI (not drawn in the art)

- **XP bar fill:** a gold rounded bar inside the trough, x 156..436, y 86..108, rx 11, gradient `#FFF3A0` → `#FFC531` → `#F0A010`.
- **Text on panels:** navy `#2B2D42` on cream. On the blue glass (profile, coin), text is white with a navy outline 4–6.

## Reused and repainted

- Branch corals use the stroke build of `art_src/pool_bg/near/coral_branch.svg`: navy under colour, highlights on the upper-left of each limb.
- Rocks use the rounded boulder of `art_src/aquarium/decor/mossy_rock.svg`.
- Seaweed uses the ribbon leaf of `art_src/pool_bg/near/seaweed_tall.svg`.
- The starfish uses the five-arm, round-tip build of `art_src/aquarium/decor/starfish.svg`.
- The coin keeps the game's own scallop-shell coin of `art_src/icons/coin.svg`.

All of these are repainted with gradients, rim light, soft shade and gloss (scenery without navy, see above).

## Review sheets (`art_src/review/SOU-home/`)

The Home mocks are laid out by the exporter from the spec: S_top, S_bot, the 828 px bottom stack, the middle band
rule (g_top, zone, logo scale), the creature lanes of part 3, the text sizes of 6.1 (row labels shrink from 32 in
steps of 2 until "Settings" fits), the 48 px badges of 6.5. The whale shows its closed-eye smile. The sheets are
`home_mock_1080x1920.png` (no insets), `home_mock_1080x2400.png` (insets 120 / 60), `home_mock_vs_concept.png`,
`icons_sheet.png` (display size and half size, the five nav icons on 168 x 176 tiles at 80 px), `icons_nav_half.png`
and `panels_stretch_sheet.png` (600 / 800 / 960).

## Lane and candidates

L1 with **one candidate per item**: the Board's concept already fixes layout, silhouettes and colours. The `director`
may ask for alternatives on any item after the render.

## Provenance

Original. Every file is hand-authored SVG text, made by `game-artist` for SOU-227. The logo lettering comes from the
game's own OFL font as described above.
