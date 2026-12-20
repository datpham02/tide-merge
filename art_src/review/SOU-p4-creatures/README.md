# SOU-239 review evidence: creature redraw pilot (whale, clownfish)

`art_src/creatures_v8/tools/render_review.gd` writes every file in this folder from the repository's own art:
the v8 candidates (`art_src/creatures_v8/*.svg`, rasterised in memory with the layer isolation of
`tools/export_creatures.gd`), today's exported creatures (`assets/creatures/`), today's skin PNGs
(`assets/skins/`), the skin overlays (`art_src/skins/`, applied to the v8 files with the recolour rule of
`tools/export_skins.gd`), the pool art, the Home and Phase 2 UI art, `data/skins.json` and two crops of the
Board's creature reference (`docs/design/phase4-revamp/creatures_reference.png`, for `fit_90.png` and
`reference_512.png`). Nothing in `assets/` changes. The
permission layer does not let `game-artist` run `godot --script`, so **the Board renders** (muted):

```
godot --headless --path . --script res://art_src/creatures_v8/tools/render_review.gd
```

In every pair **today is on the left, v8 on the right**. There is no font in this tool, so the sheets carry no
labels; this table is the legend.

| File | Shows |
| --- | --- |
| `sizes.png` | rows: whale with bubble, whale without, clownfish with bubble, clownfish without. Columns: today \| v8 at a bubble diameter of 360 px (the whale's in-game size is 370), 90 px and 48 px, then the 90 px and the 48 px pairs blown up 4 x with nearest-neighbour (the real pixels). On the Classic water gradient |
| `pool_pt_classic.png`, `pool_pt_twilight_reef.png`, `pool_pt_emerald_cove.png` | two 1080 x 1920 screens side by side: the style sheet 8 size ladder pile (all 11 at game size, resting, bubbles touching) in the theme's pool with its frame and limit line; left all today, right today's nine plus the v8 whale and clownfish |
| `screen_home.png` | Home (the SOU-227 mock layout, labels omitted) today \| v8; the whale with its closed-eye smile, shark, puffer, crab and octopus unchanged |
| `screen_book.png` | the Ocean Book page stage with the whale at the 5.2 picture radius, and below it the list cards of the clownfish and the whale (the picture in the card window), today \| v8 |
| `screen_aquarium.png` | My Aquarium's tank (Blue Lagoon, the light, the 11 residents on their lanes, front corners, frame; no decor) today \| v8 |
| `recolour.png` | rows: whale Candy Shore, whale Neon Reef, clownfish Candy Shore, clownfish Neon Reef. Columns: Classic today \| v8 at 360; the set today (`assets/skins` PNG) \| v8 (the v8 SVG through the export_skins rule, overlay included) at 360, 90 and 48. The overlays are still the v7-geometry ones (see `art_src/creatures_v8/README.md`) |
| `silhouette.png` | per species: today's alpha mask, v8's, their XOR (grey = both, red = only one), the filled 64 px silhouettes (the S9 test) 4 x |
| `fit_90.png` | (Board, round 2) left to right: the reference's whale (round 5: a crop of `creatures_reference.png` mirrored to face right, scaled so its whale is about a 90 px piece; rounds 2-4 used the Home concept), the v8 whale and clownfish, then today's plankton, shrimp, crab, puffer, turtle, octopus, dolphin, shark and blue whale, all at a 90 px bubble. Row 1 on the Classic water, row 2 on paper, row 3 the water row blown up 2 x nearest |
| `reference_512.png` | (Board, round 5) per species on paper, left to right: the reference crop scaled so its creature is as large as the drawing at the 512 canvas (1.326 / 1.309 px per reference pixel), the same crop mirrored (the drawing faces right, the reference left), the v8 with the eyes open, the v8 with the eyes closed, both without the bubble. The check the Board asked for: each redraw beside the picture it was drawn from at the same size |
| `outline_512.png` | (Board, round 3) per species, on paper, at 512 px: the line work alone with the eyes open, the same with the eyes closed, then the full v8 render. The line work is every element tagged `data-line` in the SVG (the navy ink silhouette, the outline (navy 8 since round 6), the tapered inner lines, the band edges, the eye ink discs, the spout's blue outline) with the colour fills painted paper, so the band between the outer and the inner contour shows as the variable-width line and the single closed contour can be checked |
| `preflight.txt` | the numbers: layer sizes, C2 reach (0 px beyond r 190, base, eye layers and recolours; round 6: an `info` line with the farthest pixel's position, the farthest opaque pixel and the reach of each base group on its own), bounding boxes and areas, the outline ring navy share (S3 measure; round 6: the ring is 2..4 px inside the edge, measured for v8 on `body` + `details`, v8 >= today - 0.03; the old 2..6 share on the whole base is printed as `info`), the declared base colour (unchanged for the clownfish; for the whale reported, the Board changed its palette in round 4), per set the recipe anchor check and the recolour's C1 against the v8 Classic (the recolour keeps the v8 silhouette); round 3: exactly one outer contour element per file, one closed subpath, it is the recolour anchor (round 6: navy 8, with an `info` line that `tools/export_skins.gd` still keys on 16), and the ink silhouette shares its path; round 4: an `info` line per whale overlay whose `data-classic-base` is no longer a colour of the v8 file (recoloured with the v8 declared base; the overlay attribute changes in the skin Task). Reported but not checked since the Board's round-2 decision: C1 xor today -> v8, the 64 px filled xor (S9), the skin xor against today's skin |

Status: round 7 sources (the whale's tail, body and flipper; the clownfish accepted in round 6 and unchanged)
committed before the Board's render; the twelve images and `preflight.txt` are written by the Board's run (older
PNGs in a workspace are overwritten). Rounds 4 to 7 are the extra rounds the Board asked for after the budget of
three.
