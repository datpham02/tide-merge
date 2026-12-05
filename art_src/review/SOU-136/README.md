# SOU-136 review evidence: M2 icons and effects

Author: `game-artist`. Hand-authored SVG only: no image model, no external reference, nothing traced.
Spec: `docs/art/style-sheet.md` section 20. Design: `docs/design/m2-design.md` section 14.1 items 4 to 10.

## Files made

| Item (14.1) | Source | Canvas |
|---|---|---|
| 4 Coin | `art_src/icons/coin.svg`, `art_src/icons/coin_small.svg` | 128, 48 |
| 5 Power-ups | `art_src/icons/powerup_pop.svg`, `powerup_shrink.svg`, `powerup_wave.svg` + `*_mono.svg` | 128 |
| 6 Menu icons | `art_src/icons/menu_shop.svg`, `menu_book.svg` (the gear is the existing `settings.svg`) | 128 |
| 7 Book frame | none: reuse `ModalPanel` card + `TitleBanner` purple ribbon + `assets/ui/art/star.svg` (section 20.5) | - |
| 8 Locked silhouette | none: flat navy tint of `<species>_base.png`; no flat export needed (section 20.6) | - |
| 9 NEW tag, lock, check | `art_src/icons/tag_new.svg`, `lock.svg`, `check.svg` | 128 |
| 10 Wave sweep band | `art_src/fx/wave_sweep_band.svg` (tiles vertically) | 128 x 128 tile |

## What to render (the Board; `game-artist` has no SVG rasteriser)

Open the sheets in this folder in a browser from the repository checkout. They place the sources with `<image>`
(and the committed creature PNGs from `assets/creatures/` where pieces are shown). Nothing needs exporting first.

| Sheet | Shows (Task step 4) |
|---|---|
| `icons-sizes.svg` | every icon file at 128 px and 48 px, on the light panel colour `#FFF3D6` and on deep water `#0E4FA6`-`#0A2E70`; the navy icons also on a light plate over deep water |
| `glass-plate.svg` | Pop, Shrink, Wave on the tray's glass plate (TiltButton look: cream 70 %, navy 70 % border), 150 px slots with 112 px icons, over deep water and over pieces at the pool bottom; the same tray at 0.32 (48 px plates) |
| `mono-test.svg` | A: colour icons in greyscale; B: solid silhouettes at 48 and 32 px (shape alone); C: the one-colour files beside the M1 `settings` and `close`; D: a menu-row stand-in |
| `wave-sweep.svg` | the band tiled six times over the pool with pieces, over deep water with the tile seams marked, and one tile at 1x and 2x |
| `candidates.svg` | L1 candidates: two per shape-critical glyph, at 128, 48 and as a 48 px silhouette, chosen vs rejected |

## Candidates and why (L1)

| Glyph | Chosen | Rejected and why |
|---|---|---|
| Coin motif | shell relief | wave relief: the wave is the Wave power-up's motif, and at 48 px a thin relief line becomes a squiggle |
| Pop | bubble with a burst star behind it | broken ring with three rays: at 48 px the gap closes and the silhouette is a plain disc, the coin's silhouette |
| Shrink | dashed ring, four diagonal chevrons, small disc | full ring with four arrows on the axes: arrows meet the ring and the disc, a crosshair ("aim") |
| Wave | one curling mass | two stacked wavy lines: reads as "water level" or "=", repeats the book cover, thin parts get lost on the glass plate |
| Shop | bag with a coin ring | scallop shell: repeats the coin's relief, no "buy" meaning |

The 48 px statements are **predicted from the geometry**; the Board's render confirms or refutes them.

## Self-check (hand-computed from the coordinates; a check I cannot run is UNVERIFIED)

| Check | Result |
|---|---|
| Every listed asset exists | yes: 13 icon files + 1 effect file (table above); `book_frame.svg` deliberately not made (reuse, section 20.5) |
| Canvas and live area | all icons 128 x 128 with the glyph inside 16..112 (coin_small 48 x 48, margin 2.5); reach listed in each header (widest: Shrink ring 17..111, check 22..106) |
| Coin: no number, no currency sign, no text | yes |
| One-colour icons | `#2B2D42` only, full opacity; details are mask cut-outs |
| Colour glyphs | token colours only (section 20.4), navy outline 6, one highlight each |
| Smallest gaps (rule: 5 at 128; 6 for a silhouette notch) | Wave tube mouth 6.45 clear between the lip-tip outline and the face outline, 7.05 at the lip end (round 2, face `C 42 104 44 74 52 74`; round 1 was about 2.5, director fix 1; hand-sampled, not measured by a tool); book spine and page cuts joined into one L-shaped cut (round 2, director fix 2: round 1 left a 1-unit bridge); Shrink chevron to dashed arc 6.0, chevron tip to disc 6.0; Pop mono star to ring 6 (mask); details inside one filled shape are exempt and listed: Wave foam to tube outline 4.8, coin shell to rim groove 2.1, coin rim highlight 1.25 each side of its band; book waves 9 apart, 6.5 from the spine; bag cuff to coin ring 7; keyhole 15 to 16 of navy around it |
| Line quality | round caps and joins; the Wave lip's edges meet its round tip tangentially; no cusp |
| Power-ups apart by shape alone at 48 px | designed for it (symmetry, outline type, mass position differ; section 20.3); **UNVERIFIED until the Board renders `mono-test.svg` row B** |
| Readability at 48 px on panel and deep water | **UNVERIFIED** until the Board renders `icons-sizes.svg` and `glass-plate.svg` |
| Band tiles without a seam | front curve has vertical tangents at y 0 and 128 and equal x (110); foam strokes have butt caps; bubbles do not cross the edges; **UNVERIFIED** visually until `wave-sweep.svg` is rendered |
| SVG files open and render correctly | **UNVERIFIED**: `python -I ~/game-studio-workspace/tools/art-ops.py info art_src/icons/coin.svg` returns "cannot identify image file"; no other SVG tool is allowed for `game-artist`; `art_src/` has a `.gdignore`, so the Godot import does not read these files. Checked by hand: no `--` inside comments, no stray `&` |
| Disallowed SVG features in sources | no filter, pattern, image, `use`, text or font in the 13 sources; `mask` only in the one-colour files (as `music_off`). The review sheets use `image`, `use`, `text` and filters; they are not exported |
| Locked silhouette (item 8) | the partial `stop-opacity` gradients in `body` and `details` (shade, highlight, blush) are all clipped by `<species>_body_clip` over the opaque body fill, so they change colour, not alpha; only the bubble layers carry partial opacity at an edge, and they are not in the base PNG. So the base PNG alpha is the silhouette (section 20.6, reworded in round 2, director fix 3); no flat export needed; in-game tint UNVERIFIED (M2-11) |
| No PNG in `assets/`, no game code | none written |
| Write set | only `art_src/icons/` (the 13 listed names), `art_src/fx/wave_sweep_band.svg`, `docs/art/style-sheet.md` (new section 20 only) and this folder; checked with `git status --short` before the commit |
| Originality | own shapes from the rules above; coin, bag, book, lock, check, seal and wave curl are generic UI signs, no game's icon was looked at or copied |
