# App icon v2: round 4, the Board's own icon art (SOU-196)

Board, 2026-12-09: redesign the Android launcher icon of "Splash Merge: Ocean Animals". The current icon is the M1
whale on water (SOU-109, `art_src/icons/app_icon_*.svg`, used through the copies in `assets/app_icon/`). Switching
the export preset to the new icon is a follow-up Task. This Task does not touch `export_presets.cfg` or
`assets/app_icon/`.

**History.**
- **Round 1** (`a_spout`, `b_merge`, `c_pile`, built from the creatures; commit `21b98fc`): the Board sent it back
  and asked for marks without creatures.
- **Round 2** (`a_bubble`, `b_splash`, `c_merge`, no creatures; commit `3395eda`): the Board first picked A, then
  sent the task back ("round 2 not right").
- **Round 3** (`whale_bubble`, one hand-authored icon to the Board's written brief; commit `3d9eee6`): the Board
  sent it back ("the current icon is too ugly").
- **Round 4** (this folder, `board_final/`): **the Board supplied the final art** and asked for it to be used as the
  icon, not redrawn. Rounds 1 to 3 stay in git history only.

## Source: Board-supplied art

`board_final/board_icon_final.png` is **Board-supplied art**, 1254 x 1254, square, full bleed. Its sha256 is
`aa9845bff492355a8e59ae6e2c60c10c5d9da68f5f0f12e7f43225cf7944cbcf`. The Board copied it into the Task Workspace
from `game-studio-workspace/handoff/tide-merge-icon-ref/` on 2026-12-09. **The game-artist did not make it** and
records no provenance for it beyond "Board-supplied". Its origin and licence are the Board's to record. It shows a
smiling blue whale in a big glossy bubble with a white spout, with smaller bubbles holding a clownfish, a jellyfish
and a turtle. Behind them are bright water with light rays, fish silhouettes, coral, seaweed, a starfish and sand.

## Files

| File | Size | What it is |
|---|---|---|
| `board_final/board_icon_final.png` | 1254 x 1254 | The Board's source art, unchanged |
| `board_final/background_432.png` | 432 x 432 | Adaptive icon background layer (108 dp), opaque: the Board's image fitted so the whole whale lies inside the safe circle (see below) |
| `board_final/foreground.svg` | 432 x 432 | Adaptive icon foreground layer: empty and transparent, as the Board asked |
| `board_final/monochrome.svg` | 432 x 432 | Monochrome layer for Android 13+ themed icons: white on transparent, hand-authored. A simple whale silhouette with a two-lobed spout, at the same place, size and pose as the whale in the background. The eye and the open mouth are cut out as even-odd holes. The header lists the geometry |
| `board_final/store_512.png` | 512 x 512 | Google Play store icon: the whole image scaled down (Lanczos), full bleed |
| `board_final/legacy_192.png` | 192 x 192 | Legacy launcher icon (`main_192x192`): the whole image scaled down (Lanczos), full bleed |

The exports in `assets/app_icon_v2/board_final/` are byte copies of the five layer and icon files. Their `.import`
sidecars were written by `godot --headless --path . --import`. The follow-up Task wires `foreground.svg`,
`background_432.png` and `monochrome.svg` to the export preset keys `launcher_icons/adaptive_foreground_432x432`,
`adaptive_background_432x432` and `adaptive_monochrome_432x432`, and `legacy_192.png` to `main_192x192` (see
`docs/build/android.md`, "App icon").

## How the 432 background is made

All steps use `art-ops.py`, run from the repository root. The intermediate files are working files and are not
committed.

1. **Scale.** The whale's farthest points in the source (mouth front, fluke tip, spout top, belly, fin) lie within
   about 452 px of a centre at (785, 690). For them to fit in r 132, the scale must be 0.287. So:
   `resize --size 360 360` (Lanczos).
2. **Place.** The whale's centre lands at (216, 216) when the 360 image is at (-9, 18). The image is cropped by 9 px
   on the left (`crop --box 9 0 351 360`) and placed at (0, 18). It covers x 0 to 351 and y 18 to 378.
3. **Fill the margins from the image's own colours.** The whale's fluke is only 19 source px from the image's right
   edge, so no placement that keeps the whale in the safe circle can cover the right side of the visible window.
   - The outermost 2 px column and rows are stretched outward (`crop`, then `resize --fit stretch`).
   - That band fades (a 12 px feathered `mask`) into an 8 x 8 average of the result, scaled back to 432.
   - The image goes on top through a 2 px feathered mask, so the seam does not show.
4. **Result.** Inside the visible 72 dp window (x and y 72 to 360), the fill shows only along the right edge, at
   x 351 to 360, as a continuation of the water colour at the image's edge. The streaks and the blurred field lie in
   the margin outside the window. Launchers show that margin only in motion effects.

**What the masks keep.** The whale and its bubble fill the launcher icon. The clownfish, jellyfish and turtle bubbles
lie at the image's corners, so the launcher masks cut them off; they show in full only on the store and legacy
icons.

## Review sheet

`tools/render_review.gd` writes `review/review_sheet.png`. Since round 4 it reads the bitmap background
(`board_final/background_432.png`, which must be exactly 432 x 432) with the empty foreground and `monochrome.svg`.
It no longer writes a store PNG. Run it from the repository root:

```
godot --headless --path . --script res://art_src/app_icon_v2/tools/render_review.gd
```

**`game-artist` cannot run this command**, because it is not in the role's allowed commands. The Board runs it. The
script exits with code 1 on any error.

The sheet has no text, because Godot's image API cannot draw fonts. Read it like this:

1. **Band 1: the icon in every mask and size.** There are two rows, the light home-screen wallpaper and then the
   dark one. Each row has three groups, left to right: **circle, squircle, rounded square**. In each group the icon
   is shown at **512, 192, 96 and 48 px**.
2. **Band 2: on a home screen, for scale.** Light wallpaper, then dark. Each mask group has a row at 96 px with a
   row at 48 px under it. Left to right: **P1**, **CURRENT** (the SOU-109 whale), **NEW** (`board_final`) and
   **P2**. P1 (red, white die) and P2 (purple, cyan gem) are placeholders that stand in for two common game icons.
   They are neutral drawings, not any real brand.
3. **Band 3: themed icons (Android 13+).** The monochrome layer is tinted with a neutral tonal pair: light theme,
   then dark. Each mask group shows it at 96 px, with the 48 px version underneath.

**How an icon is made.** A launcher shows the centre 72 dp of the 108 dp layers. The renderer rasterises every SVG
layer at 432 px or a whole multiple of it, never smaller, and scales the bitmap background up to the same size. It
then lays the foreground over the background, keeps the centre two thirds, and applies the mask at that resolution.
Only then does it scale the icon down to 192, 96 or 48 px (Lanczos).

**Game-artist evidence (round 4)**, made with `art-ops.py`:
- `review/board_final_safe_zone.png`: the 432 background, darkened outside the safe circle r 132.
- `review/board_final_preview_light.png` and `review/board_final_preview_dark.png`, left to right:
  - the store icon, shown at 200;
  - the circle-masked launcher icon at 192, 96 and 48 px;
  - the legacy 192 below.

## Provenance

- `board_icon_final.png`: Board-supplied (see above).
- `background_432.png`, `store_512.png` and `legacy_192.png`: derived from it by game-artist with `art-ops.py`
  (`resize`, `crop`, `mask`, `compose`, as listed above). No image model was used, and nothing was added to the
  picture.
- `monochrome.svg`, `foreground.svg`, this README and the renderer are original, hand-authored text by game-artist
  for SOU-196 (2026-12-09).
- The placeholders in the renderer are generic shapes (a die and a gem) on flat colours.
