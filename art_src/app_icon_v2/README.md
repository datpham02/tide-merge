# App icon v2: three candidates, round 2 (SOU-196)

Board, 2026-12-09: redesign the Android launcher icon of "Splash Merge: Ocean Animals". The current icon is the M1
whale on water (SOU-109, `art_src/icons/app_icon_*.svg`, used through the copies in `assets/app_icon/`). **The Board
picks one.** Switching the export preset to the chosen icon is a follow-up Task. This Task does not touch
`export_presets.cfg` or `assets/app_icon/`.

**Round 1** (`a_spout`, `b_merge` and `c_pile`, built from the creatures; commit `21b98fc`) was sent back by the
Board: "another icon, more distinctive; it does not have to be built from the game's creatures". Round 2 replaces it
with three marks that use no creature drawings. Round 1 stays in git history only.

| | Folder | Idea | Value structure and silhouette | Risk |
|---|---|---|---|---|
| A | `a_bubble/` | **Ocean bubble.** A big glossy bubble holds a light sky over deep water. The water rolls up into a curling wave, and a white foam line spirals into the eye of the curl. | A light disc in a navy rim on a dark deep-ocean field. One round silhouette. | The calmest of the three. The swirl is a 12 px line on the 432 layer (about 1.3 px at 48 px), so at 48 px it reads as "a bubble with a wave" rather than as a spiral. |
| B | `b_splash/` | **Splash.** A water drop falls into a small pool and throws up a crown of five spray spikes, in the main-menu logo's language (cyan-to-blue teardrop spikes, round droplets), with a white sparkle. | Cool blue water with navy outlines on a warm, sunny gold field with soft rays. A drop over a crown. | The most colourful and the most distinct on a home screen. The spikes are 15 to 20 px wide on the 432 layer (about 3 px at 48 px), so at 48 px the crown may read as a blue cup more than as five spikes. |
| C | `c_merge/` | **Merge.** A minimal mark: two equal bubbles fused into one by a smooth neck, with one gold sparkle on the joint. It has a single gloss and a single reflection, as one bubble would have. | One light cyan shape with a navy rim on a coral-pink-to-purple field. A wide, round "peanut". | The simplest and the strongest at 48 px. As an abstract mark it says less about "ocean" than A or B; the coral field and the bubble gloss carry the theme. |

## Files (per candidate)

| File | Size | What it is |
|---|---|---|
| `background.svg` | 432 x 432 | Adaptive icon background layer (108 dp), full bleed, opaque |
| `foreground.svg` | 432 x 432 | Adaptive icon foreground layer, transparent. Everything that matters lies inside the safe zone (circle r 132 around (216,216), 264 x 264 = 66 dp). Decoration stays inside the r 144 area that any mask shows |
| `monochrome.svg` | 432 x 432 | Monochrome layer for Android 13+ themed icons: white on transparent, a solid glyph of the foreground with its outlines included and the key detail cut out (A: the eye of the curl; C: the sparkle). Same safe zone; separate parts keep gaps of 8 px or more |
| `store_512.svg` | 512 x 512 | Google Play store icon: the background and foreground drawn together in the layers' coordinates, framed on the centre 80 dp (viewBox `56 56 320 320`, scale 1.6). The mark is as large as on the phone, and there are 4 dp of extra room on each side for Play's corner rounding |
| `store_512.png` | 512 x 512 | The PNG to upload to Play. Written by the renderer below (**not in this commit**: the Board runs it) |

Each SVG's header comment gives its geometry: placements, the distance of every extreme point from the centre, and
the clearances. The farthest points of the foregrounds are A 124, B 127 and C 128, all inside r 132.

The exports in `assets/app_icon_v2/<candidate>/` are byte copies of the four SVGs, with the `.import` sidecars
that `godot --headless --path . --import` wrote (no error, no warning). The follow-up Task wires the chosen
candidate's `foreground.svg`, `background.svg` and `monochrome.svg` to the export preset keys
`launcher_icons/adaptive_foreground_432x432`, `adaptive_background_432x432` and `adaptive_monochrome_432x432`
(see `docs/build/android.md`, "App icon"). For `main_192x192` (the legacy icon) it can use `store_512.svg`,
which the exporter scales.

## How the candidates are built

- **No creatures.** The three marks are drawn from the game's other identity: the bubble (style sheet section 2a),
  the logo's splash (`assets/ui/art/logo_splash.svg`) and the merge.
- **Bubbles (A, C)** follow the section 2a look, at icon weight: a white gloss arc at 10 o'clock (13 to 14 px on the
  432 layer) with a dot, and a softer reflection at 4 to 5 o'clock. Unlike the in-game bubble, the icon bubble has a
  navy rim, because it is the whole mark and must hold its shape at 48 px.
- **Splash (B)** reuses the logo's language: teardrop spikes with round joins, `#6FE3EF` to `#2AA6E0`, a navy
  outline, white highlight strokes and round droplets. The sparkle is white rather than gold, because the field is gold.
- **Colours:** UI tokens only (`scripts/ui/ui_tokens.gd`): A `DEEP_OCEAN`/`DEEP_OCEAN_DARK`, `SKY`/`SKY_LIGHT`,
  `OCEAN_BLUE`, `OCEAN_CYAN`; B `GOLD_LIGHT`/`GOLD`, `OCEAN_CYAN`, `OCEAN_BLUE`, `DEEP_OCEAN`; C `CORAL_PINK`/
  `CORAL_PURPLE`, `SKY_LIGHT`, `SKY`, `OCEAN_CYAN`, `GOLD`. Navy `#2B2D42` is the only outline colour. No text,
  filters, masks or embedded images in any file.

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

**How an icon is made, and the round-2 fix.** A launcher shows the centre 72 dp of the 108 dp layers. In round 1 the
renderer asked the SVG rasteriser for the layers at 1.5 times the icon size: 288, 144 and 72 px for the 192, 96 and
48 px icons. Below the files' own 432 px, the background layers came out only partly drawn, and that is the
"cut off on one side" the Board saw. The 512 px row, rasterised at 768 px, was clean. The renderer now rasterises
every layer at 432 px or a whole multiple of it, never smaller. It lays the foreground over the background at that
resolution, keeps the centre two thirds, and applies the mask, which is also rasterised at that resolution. Only then
does it scale the icon down to 192, 96 or 48 px (Lanczos). If an SVG comes back at an unexpected size, the renderer
counts it as an error instead of silently resizing it.

The masks: circle; squircle (four cubics, corner handles at 8 % of the side); rounded square (corner radius 22 %).

## Provenance

The 12 SVGs, this README and the renderer are original, hand-authored text by game-artist for SOU-196 (round 2,
2026-12-09). No image model was used, nothing was traced, and no outside reference was used. The splash language is
the game's own logo (SOU-122); the bubble look is the game's own (style sheet section 2a). The placeholders in the
renderer are generic shapes (a die, a gem) on flat colours.
