# App icon v2: round 3, one icon (SOU-196)

Board, 2026-12-09: redesign the Android launcher icon of "Splash Merge: Ocean Animals". The current icon is the M1
whale on water (SOU-109, `art_src/icons/app_icon_*.svg`, used through the copies in `assets/app_icon/`). Switching
the export preset to the new icon is a follow-up Task. This Task does not touch `export_presets.cfg` or
`assets/app_icon/`.

**History.**
- **Round 1** (`a_spout`, `b_merge`, `c_pile`, built from the creatures; commit `21b98fc`): the Board sent it back
  and asked for marks without creatures.
- **Round 2** (`a_bubble`, `b_splash`, `c_merge`, no creatures; commit `3395eda`): the Board first picked A, then
  sent the task back ("round 2 not right"). The Board gave a reference image for one icon.
- **Round 3** (this folder, `whale_bubble/`): **one icon** following the Board's reference and notes. Rounds 1 and 2
  stay in git history only.

## The icon: `whale_bubble/`

The **blue whale** (our size-11 production creature) sits in a big glossy bubble as the hero, centred and large. A
water spout of three teardrop spikes, in the main-menu logo's splash language, rises from its head into the upper
half of the bubble. Two small bubbles overlap the hero's lower rim: our **clownfish** (lower left) and our
**turtle** (lower right). Behind them is bright water with slanted light rays, a soft glow and tiny bubbles.

The Board's changes to the reference are applied: **no text** on the icon (the title belongs to the store art), and
**no coral, sand, rocks or background fish silhouettes**. The reference was direction only. The game-artist could
not open it, because it is outside the Task Workspace, so the icon follows the Board's written description and
nothing was copied from it.

| Read at 48 px | Value structure |
|---|---|
| One big light disc in a navy rim, with a blue whale face and two eyes, a cyan spout on top, and an orange dot and a green dot at its lower corners | A light bubble interior (white to `SKY_LIGHT`) with an azure whale and navy outlines, on mid-to-deep blue water |

## Files

| File | Size | What it is |
|---|---|---|
| `whale_bubble/background.svg` | 432 x 432 | Adaptive icon background layer (108 dp), full bleed, opaque: water, rays, glow, tiny bubbles |
| `whale_bubble/foreground.svg` | 432 x 432 | Adaptive icon foreground layer, transparent: the hero bubble, the whale and its spout, and the two small bubbles. Everything that matters lies inside the safe zone (circle r 132 around (216,216), 264 x 264 = 66 dp); the farthest points are the small bubbles' rims at 130.9 and the hero's top at 128 |
| `whale_bubble/monochrome.svg` | 432 x 432 | Monochrome layer for Android 13+ themed icons: white on transparent. The hero ring is broken around the two small discs. Inside it are the whale silhouette, with the eyes cut out as holes, and the spout. Separate parts keep gaps of 8 px or more |
| `whale_bubble/store_512.svg` | 512 x 512 | Google Play store icon, **no text**: the two layers drawn together in the layers' coordinates, framed on the centre 80 dp (viewBox `56 56 320 320`, scale 1.6) |
| `whale_bubble/store_512.png` | 512 x 512 | The PNG to upload to Play. The renderer below writes it (**not in this commit**: the Board runs it) |

Each SVG's header comment gives its geometry: placements, the distance of every extreme point from the centre, and
the clearances. `store_512.svg` contains the defs and content of the two layers unchanged, so if a layer changes,
rebuild it from the two layers.

The exports in `assets/app_icon_v2/whale_bubble/` are byte copies of the four SVGs. Their `.import` sidecars were
written by `godot --headless --path . --import`. The follow-up Task wires `foreground.svg`, `background.svg` and
`monochrome.svg` to the export preset keys `launcher_icons/adaptive_foreground_432x432`,
`adaptive_background_432x432` and `adaptive_monochrome_432x432` (see `docs/build/android.md`, "App icon"). For
`main_192x192` (the legacy icon) it can use `store_512.svg`, which the exporter scales.

**Not made:** the optional 1024 x 500 feature graphic. The Board asked for it "with the title logo in the
reference's layout", and the game-artist could not open the reference. It can follow once the reference is placed
in the worktree.

## How it is built

- **Creatures:** verbatim `<symbol>` copies of the production v7 files `art_src/creatures/blue_whale.svg`,
  `clownfish.svg` and `turtle.svg`. Each copy takes the layers `details_back`, `body`, `details` and `eyes_open`;
  the in-game bubble, closed eyes and collider are left out. The icon never redraws a creature. There is no
  jellyfish creature file (the jellyfish is a special piece), so the two small bubbles hold the clownfish and the
  turtle.
- **Bubbles:** the style sheet section 2a look at icon weight. Each has a white gloss arc at 10 o'clock with a dot
  (the hero), a soft reflection, and a light interior. Unlike the in-game bubble, the icon bubbles have a **navy
  rim** (12 px on the hero, 6 on the small ones), so that they hold their shape at 48 px on any wallpaper.
- **Spout:** the logo's teardrop spikes with round joins, `#6FE3EF` to `#2AA6E0`, a navy outline, white highlight
  strokes and two round droplets. The whale's own two spout drops stay in front as spray.
- **Colours:** UI tokens only (`scripts/ui/ui_tokens.gd`): `SKY`, `SKY_LIGHT`, `OCEAN_CYAN`, `OCEAN_BLUE`,
  `DEEP_OCEAN`, plus the creatures' own section 16.5 rows. Navy `#2B2D42` is the only outline colour. There is no
  text and there are no filters, masks or embedded images in any file.

## Review sheet

`tools/render_review.gd` writes `review/review_sheet.png` and `whale_bubble/store_512.png`. Run it from the
repository root:

```
godot --headless --path . --script res://art_src/app_icon_v2/tools/render_review.gd
```

**`game-artist` cannot run this command**, because it is not in the role's allowed commands. The Board runs it and
then commits the PNGs or attaches them to SOU-196. The script exits with code 1 on any error.

The sheet has no text, because Godot's image API cannot draw fonts. Read it like this:

1. **Band 1: the icon in every mask and size.** There are two rows, the light home-screen wallpaper and then the
   dark one. Each row has three groups, left to right: **circle, squircle, rounded square**. In each group the icon
   is shown at **512, 192, 96 and 48 px**.
2. **Band 2: on a home screen, for scale.** Light wallpaper, then dark. Each mask group has a row at 96 px with a
   row at 48 px under it. Left to right: **P1**, **CURRENT** (the SOU-109 whale), **NEW** (`whale_bubble`) and
   **P2**. P1 (red, white die) and P2 (purple, cyan gem) are placeholders that stand in for two common game icons.
   They are neutral drawings, not any real brand.
3. **Band 3: themed icons (Android 13+).** The monochrome layer is tinted with a neutral tonal pair: light theme,
   then dark. Each mask group shows it at 96 px, with the 48 px version underneath.

**How an icon is made.** A launcher shows the centre 72 dp of the 108 dp layers. The renderer rasterises every layer
at 432 px or a whole multiple of it, never smaller. Round 1 asked for smaller sizes, and its background layers came
out only partly drawn. The renderer then lays the foreground over the background at that resolution, keeps the
centre two thirds, and applies the mask, which is rasterised at the same resolution. Only then does it scale the
icon down to 192, 96 or 48 px (Lanczos). If an SVG comes back at an unexpected size, the renderer counts it as an
error instead of resizing it silently. The Board ran it on the round-2 commit with 0 errors.

The masks are a circle, a squircle (four cubics, corner handles at 8 % of the side) and a rounded square (corner
radius 22 %).

## Provenance

The four SVGs, this README and the renderer are original, hand-authored text by game-artist for SOU-196 (round 3,
2026-12-09). No image model was used and nothing was traced. The Board's reference image was used as written
direction only; its pixels were not opened or copied. The creatures are the game's own production art. The splash
language comes from the game's own logo (SOU-122), and the bubble look is the game's own (style sheet section 2a).
The placeholders in the renderer are generic shapes (a die and a gem) on flat colours.
