# Living pool background — art (SOU-193)

The rules are in style sheet §25 (`docs/art/style-sheet.md`). Every SVG header has the file's geometry, colours, pivot and provenance. Everything is hand-authored SVG, with no image model and nothing copied or traced. Author: `game-artist`.

## Files (44 exported; byte copies in `assets/pool_bg/<same path>` with `.import` sidecars)

| Folder | Files | Notes |
|---|---|---|
| `standard/` | `water.svg`, `far.svg`, `mid.svg` | the endless game's scene; far = candidate A |
| `tiers/<n>_<name>/` × 8 | `water.svg`, `far.svg`, `mid.svg` | `1_shallows`, `2_sandbar`, `3_tide_pools`, `4_open_water`, `5_kelp_reef`, `6_the_deep`, `7_storm_shelf`, `8_abyss_gate` |
| `shared/` | `sand.svg` (1000 × 72), `frame.svg` (1088 × 1564) | used by every scene; the sand is tinted per tier, the frame never |
| `near/` | `seaweed_tall`, `seaweed_short`, `kelp_ribbon`, `grass_tuft`, `coral_fan`, `coral_branch`, `glow_anemone`, `tube_sponge` | sway sprites, pivot = bottom centre |
| `light/` | `sun_rays.svg` (1024 × 1536, tiles in x), `caustics.svg` (512, tiles in x and y) | white, tinted by the engine |
| `swimmers/` | `fish_school`, `turtle`, `jellyfish`, `ray`, `whale` | white with one second tone; tinted toward the water |
| `candidates/` | `standard_far_b_dunes.svg` | L1 candidate B, **not exported** |
| `tools/` | `render_review.gd` | the review renderer (the Board runs it) |
| `review/` | `review_sheet.png`, `scene_*_1080.png` | written by the renderer |

Draw order, placement, per-scene tints and swimmer sets are in style sheet §25.2–§25.6. The exact near-piece placements of every scene (pivot x, scale, flip) are in `_scenes()` in `tools/render_review.gd`. The integration Task can copy them.

## Render the review sheet (Board)

```
godot --headless --path . --script res://art_src/pool_bg/tools/render_review.gd
```

This writes `review/review_sheet.png` (1620 × 5100) and ten `review/scene_*_1080.png` files.

Sheet layout:
- Rows 1–3: the 9 scenes at 0.5, in this order: standard, Shallows, Sandbar / Tide Pools, Open Water, Kelp Reef / The Deep, Storm Shelf, Abyss Gate.
- Row 4: the standard scene with candidate B, then the layer breakdown in 8 panels: water, far, swimmers, rays, mid, sand + caustics, near, frame.
- Row 5: the near pieces and the swimmers at 1:1, the caustics tile 2 × 2, and the rays on the water.

Each scene is drawn behind eight real pieces from `assets/creatures/`: blue whale, dolphin, puffer and clownfish on the floor, turtle and shark in mid-water, a shrimp, and the held crab.

## L1 candidates (standard far layer)

| | Look | Verdict |
|---|---|---|
| **A** `standard/far.svg` | a reef ridge with two rounded spires at the walls, a haze band, and a nearer ridge with a far fan and stalks | **chosen**. It has a vertical shape at the edges, where pieces cover it least, and a low middle |
| B `candidates/standard_far_b_dunes.svg` | three long dune lines and a small far arch | rejected. With no vertical shape the floor reads flat, which weakens the "alive" brief. The only focal point, the arch, sits at the right, where the pile is tallest, so it gets hidden |

I chose A from the geometry alone because I could not render. The rendered sheet shows A and B side by side so the reviewer can overrule.

## Self-check (author; not an approval)

| Check | Result |
|---|---|
| Standard scene layered (water, far, mid, near pieces, sand, frame) | yes; near pieces are separate sprites with the pivot at the base |
| Light textures | `sun_rays` (3 rays, tiles in x: ray 3 wraps at x − 1024); `caustics` (wrap edges redrawn at −512 in x, y and both) |
| Swimmers | 5: fish school of 4, turtle, jellyfish, manta, far whale; no bubble, face or outline |
| 8 tiers × water, far, mid | yes; near pieces are reused, plus `kelp_ribbon` and `glow_anemone` for Kelp Reef, The Deep and Abyss Gate |
| No navy outline in the background | yes; `#2B2D42` appears only in `frame.svg` (the glass outline, as today) |
| Readability floor | darkest floor stop ≥ 1.95 : 1 to navy (Abyss Gate), every other ≥ 2.0 : 1 (by hand, WCAG luminance) |
| Exports parse | `godot --headless --path . --import`: 44 SVGs imported, no error or warning |
| Hand-authored, no model, nothing traced | yes |
| Look at target size, piece readability, tile seams | **UNVERIFIED**: there is no SVG rasteriser for `game-artist` (`art-ops` cannot read SVG, and `godot --script` is refused). The Board renders it |
