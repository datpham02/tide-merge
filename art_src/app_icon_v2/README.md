# App icon v2: three candidates (SOU-196)

Board, 2026-12-09: redesign the Android launcher icon of "Splash Merge: Ocean Animals". The current icon is the M1
whale on water (SOU-109, `art_src/icons/app_icon_*.svg`, used through the copies in `assets/app_icon/`). This folder
holds three new candidates. **The Board picks one.** Switching the export preset to the chosen icon is a follow-up
Task. This Task does not touch `export_presets.cfg` or `assets/app_icon/`.

| | Folder | Idea | Value structure and silhouette | Risk |
|---|---|---|---|---|
| A | `a_spout/` | **Spout splash.** The whale, large, rises out of the sea. Its own spout has become a three-spike splash fountain in the main-menu logo's language (teardrop water spikes, droplets, one gold sparkle). | A mid-tone whale between a light sky and a dark sea. One big face; a dome with a crown. | The closest to the current icon (same creature), so it is the smallest change for players. The cyan spikes sit on a light sky and rely on their navy outline. |
| B | `b_merge/` | **Merge burst.** The merge moment, true to the chain: two clownfish (size 4) in their bubbles meet at a gold sparkle under the puffer (size 5) they become, in a big bubble with four gold burst rays. | Warm creatures on a dark, glowing deep-ocean background. A big circle over two small ones. | It tells the game's verb (merge) most directly and pops most on a busy home screen. The two clownfish are 13 px at 48 px: they read as orange-and-white fish, not as faces. |
| C | `c_pile/` | **The pile.** The play field in miniature: the whale, the crab and the plankton in their bubbles rest on the sand, tangent like settled pieces. | Three hues (blue, red, green) in light bubbles on bright mid-blue water over a sand floor. A pyramid of circles. | It looks the most like the game screen. It is the busiest at 48 px (three faces of 22, 17 and 13 px), and the plankton's green sits close in value to the cyan water. |

## Files (per candidate)

| File | Size | What it is |
|---|---|---|
| `background.svg` | 432 x 432 | Adaptive icon background layer (108 dp), full bleed, opaque |
| `foreground.svg` | 432 x 432 | Adaptive icon foreground layer, transparent. Everything that matters lies inside the safe zone (circle r 132 around (216,216), 264 x 264 = 66 dp). Decoration stays inside the r 144 area that any mask shows |
| `monochrome.svg` | 432 x 432 | Monochrome layer for Android 13+ themed icons: white on transparent, a simplified glyph of the foreground with the eyes cut out, the same safe zone, gaps of 8 px or more between parts |
| `store_512.svg` | 512 x 512 | Google Play store icon: the background and foreground drawn together at 512 / 432, full bleed (Play rounds the corners itself) |
| `store_512.png` | 512 x 512 | The PNG to upload to Play. Written by the renderer below (**not in this commit**: the Board runs it) |

Each SVG's header comment gives its geometry: placements, scales, the distance of every extreme point from the
centre, and the clearances.

The exports in `assets/app_icon_v2/<candidate>/` are byte copies of the four SVGs, with the `.import` sidecars
that `godot --headless --path . --import` wrote (no error, no warning). The follow-up Task wires the chosen
candidate's `foreground.svg`, `background.svg` and `monochrome.svg` to the export preset keys
`launcher_icons/adaptive_foreground_432x432`, `adaptive_background_432x432` and `adaptive_monochrome_432x432`
(see `docs/build/android.md`, "App icon"). For `main_192x192` (the legacy icon) it can use `store_512.svg`,
which the exporter scales.

## How the candidates are built

- **The creatures are the game's own production art.** Each one is a verbatim copy of its v7 file in
  `art_src/creatures/` (the layers `details_back`, `body`, `details` and `eyes_open`), placed as a `<symbol>` and
  drawn with `<use>`, the same pattern as the SOU-109 icon. Nothing is redrawn, so the icon matches the game.
  The only change is that the group ids are dropped, so that two creatures in one file do not repeat an id.
- **Bubbles (B, C)** follow the style-sheet s2a look: a white back fill (15 to 18 %), a white rim, a gloss arc at
  10 o'clock and a dot. The rim is thicker for the icon (4 to 5 px on the 432 layer, 85 %), so that it still shows
  at 48 px. There is no dark rim: the creatures keep the only dark outline.
- **Splash (A)** reuses the logo's language (`assets/ui/art/logo_splash.svg`): teardrop spikes with round tips,
  `#6FE3EF` to `#2AA6E0`, a navy outline, a white highlight stroke, round droplets and a gold four-point sparkle.
- **Colours:** UI tokens (`scripts/ui/ui_tokens.gd`) and the creatures' s16.5 rows; no new colour. Navy `#2B2D42`
  is the only outline colour. No text in any file.
- **Monochrome:** a white glyph with even-odd holes (eyes, the puffer's mouth, the whale's smile). The colour
  layer's outlines are included as white strokes, so the silhouette matches the painted one.

## Review sheet

`review/review_sheet.png` and the three `store_512.png` files are written by `tools/render_review.gd`. Run it from
the repository root:

```
godot --headless --path . --script res://art_src/app_icon_v2/tools/render_review.gd
```

**`game-artist` cannot run this command** (it is not in the role's allowed commands). The Board runs it and
commits the PNGs, or attaches them to SOU-196. The script exits with code 1 on any error.

The sheet has no text (Godot's image API has no font drawing). Read it like this:

1. **Band 1: each candidate in every mask and size.** One block per candidate: A, B, C, top to bottom. Each block
   has two rows, the light home-screen wallpaper and then the dark one. Each row has three groups, left to right:
   **circle, squircle, rounded square**. In each group the icon is shown at **512, 192, 96 and 48 px**.
2. **Band 2: on a home screen, for scale.** Light wallpaper, then dark. In each mask group there is a row at 96 px
   and, under it, a row at 48 px. Left to right: **P1** (placeholder: red, white die), **CURRENT** (the SOU-109
   whale), **A, B, C**, **P2** (placeholder: purple, cyan gem). P1 and P2 stand in for two common game icons.
   They are neutral drawings, not any real brand.
3. **Band 3: themed icons (Android 13+).** The monochrome layers tinted by a neutral tonal pair: light theme, then
   dark. In each mask group: A, B, C at 96 px, and under them at 48 px.

A launcher icon of s px shows the inner 72 dp of the 108 dp layers. The renderer therefore renders both layers at
1.5 s, lays the foreground over the background, keeps the centre s x s and applies the mask. The mask is rendered
as SVG, so its edge is anti-aliased. The masks: circle; squircle (four cubics, corner handles at 8 % of the side);
rounded square (corner radius 22 %).

## Provenance

The 12 SVGs, this README and the renderer are original, hand-authored text by game-artist for SOU-196. No image
model was used, nothing was traced, and no outside reference was used. The creature paths are the game's own
production art (`art_src/creatures/`, SOU-115 / SOU-116). The splash language is the game's own logo (SOU-122).
The placeholders in the renderer are generic shapes (a die, a gem) on flat colours.
