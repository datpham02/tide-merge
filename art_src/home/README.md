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
| `home_backdrop_far.png` | 720 x 1320 | far water, drawn ×1.5–2 with "keep aspect covered", centred; soft, no outline | no | – |
| `home_rays.png` | 720 x 900 | light rays, drawn ×2 (1440 x 1800), top-anchored, centred; **additive** (`CanvasItemMaterial` blend ADD) or normal mix, both safe | no | – |
| `home_reef_left.png` | 320 x 1500 | left edge, bottom-anchored (canvas bottom = screen bottom), behind the seabed | no | – |
| `home_reef_right.png` | 320 x 1500 | right edge, the same | no | – |
| `home_seabed.png` | 1440 x 460 | bottom-anchored, centred (x 180..1260 shows on 1080) | no | – |
| `home_logo.png` | 900 x 760 | logo, drawn about 0.78 (702 x 593) at 1080 x 1920; larger where room allows | yes | – |
| `splash_front.png` | 640 x 220 | in front of the centre creature; its low middle wave (canvas y 118..140) crosses the creature's belly | yes | – |
| `home_play.png` / `_pressed` | 440 x 264 | Play, drawn 960 x 264 | no | 150 / 118 / 150 / 124 |
| `home_panel_best.png` | 400 x 176 | Best Score, drawn about 590 x 176 | no | 90 / 70 / 90 / 86 |
| `home_panel_levels.png` / `_pressed` | 360 x 140 | Levels bar, drawn about 830 x 140 | no | 72 / 56 / 72 / 74 |
| `home_nav_tile.png` / `_pressed` | 200 x 216 | nav tile, drawn about 184 x 216; icon area x 36..164, y 18..130; plate x 20..180, y 134..182 | no | 48 / 48 / 48 / 92 |
| `home_profile_card.png` | 480 x 150 | profile card; avatar window centre (74, 75), creature inside r 44; name x 152..440, y 32..78; XP trough x 152..440, y 82..112 | no | 176 / 40 / 64 / 72 |
| `home_coin_pill.png` | 360 x 112 | coin pill; number x 112..290; `icon_plus` centred near (306, 56) | no | 110 / 40 / 56 / 40 |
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

### Values for the UI (not drawn in the art)

- **XP bar fill:** a gold rounded bar inside the trough, x 156..436, y 86..108, rx 11, gradient `#FFF3A0` → `#FFC531` → `#F0A010`.
- **Text on panels:** navy `#2B2D42` on cream. On the blue glass (profile, coin), text is white with a navy outline 4–6.

## Reused and repainted

- Branch corals use the stroke build of `art_src/pool_bg/near/coral_branch.svg`: navy under colour, highlights on the upper-left of each limb.
- Rocks use the rounded boulder of `art_src/aquarium/decor/mossy_rock.svg`.
- Seaweed uses the ribbon leaf of `art_src/pool_bg/near/seaweed_tall.svg`.
- The starfish uses the five-arm, round-tip build of `art_src/aquarium/decor/starfish.svg`.
- The coin keeps the game's own scallop-shell coin of `art_src/icons/coin.svg`.

All of these are repainted with gradients, rim light, soft shade and gloss.

## Lane and candidates

L1 with **one candidate per item**: the Board's concept already fixes layout, silhouettes and colours. The `director`
may ask for alternatives on any item after the render.

## Provenance

Original. Every file is hand-authored SVG text, made by `game-artist` for SOU-227. The logo lettering comes from the
game's own OFL font as described above.
