# SOU-116 review evidence: v7 redraw of the other ten creatures

Author: `game-artist`. Hand-authored SVG only; no image model, nothing traced.

## References used (rendering quality only)

The Board's two concept images are on `main` under `art_src/review/SOU-115/`:
`board-creature-ref-a.png` and `board-creature-ref-b.png` (not copied here; same commit as the
SOU-115 merge, PR #8). Taken from them: soft rounded masses, even dark-navy outline, big glossy eyes,
soft blush, gradient volume. No design copied; the swordfish and tuna in ref-b are not used
(Board decision: dolphin and blue whale stay).

## What to render (the Board; `game-artist` has no rasteriser)

```text
godot --headless --path . --script res://tools/export_creatures.gd
godot --headless --path . --import
```

Then open `all-11-v7.svg` in this folder: it places the exported PNG layers of all 11 species
(`assets/creatures/<species>_{bubble_back,base,bubble_front,eyes_open}.png`, in the engine draw order)
at 400 px, 180 px (open and closed eyes), 90 px (smallest in-game size, bubble included) and 48 px.
Before the export it shows the v6 PNGs that are still committed, which makes it a before sheet too.

## Self-check (hand-computed, from the control points; a check I cannot run is UNVERIFIED)

| Check | Result |
|---|---|
| Layers, ids, order, 0.85 scale, bubble groups, collider | unchanged in all 10 files (copied from the v6/plankton files); `plankton.svg` and `plankton_*` untouched |
| Max reach, cu (final = x 0.85; rim inner edge 192) | round 2: shrimp 215 (182.8), crab 216 (183.6), clownfish 212 (180.2), puffer 212 (180.2), turtle 216.3 (183.9), octopus 214.8 (182.6), dolphin 216.8 (184.3), shark 216 (183.6), whale 217.3 (184.7), blue whale 213.2 (181.2): all at least 7.3 inside the rim |
| Eye construction | s16.3 geometry in every file; scale 0.90 on shrimp (head cap 160 cu), 0.85 on dolphin and blue whale (slim heads, Board round 1), 0.65 on the turtle's 70 % head; standard on the other six |
| Eye-ring clearance to the outline's inner edge (round 2) | dolphin 11.6 (back) / 9.5 (front); blue whale 4.5 (flat top) / 30 (front); turtle 4.1 / 4.0 (sides) / 15.7 (top); shark 8.2 (upper right) / 13 (nose); rule: at least 2 |
| Outline weights | body 16, small parts 12 (whale flipper now 12), inner lines 10, eye rings 10, closed-eye arcs 12 |
| Gradients | s16.5 stops per species, ao and highlight per s16.6, belly gradients on dolphin, shark, whale, blue whale, clownfish; leaf flippers (whale, clownfish) base-to-light gradient plus the ao shade |
| Line quality (s16.2a) | per-file self-check tables in the headers; round 2: every tail, fluke and fan is one closed path (fillets r 14 or tangent landings, tip arcs r 8, notch arcs r 14 or more); exception (d) narrowed to occlusion; (e) blue whale flat top; (f) puffer spikes; (b) shark teeth; (c) leaves in front (whale and clownfish flippers) |
| Round-2 fixes (Board 1-5, director 1-6) | dolphin and blue whale eyes 0.85 inside the heads; whale lower right one quarter circle, solid leaf flipper far from the mouth, two r 12 drops, flipper outline 12; clownfish pectoral a solid leaf at the belly edge; turtle head 70 % with the shell forward; shark snout and belly as continuous curves with a rounded nose, top node collinear; blue whale fin widened (crown r 12), two r 12 drops; shark self-check corrected; style sheet (d) narrowed |
| Round 3 (Board "one more small pass") | shrimp fan: three radial lobes 22 wide, r 11 tips, middle longest, reach 219.8 (186.8 final, 5.2 inside the rim); whale fluke: two lobes 24 wide, r 12 tips, 108 between the tip centres, body colour, reach 218.8 (186.0 final, 6.0 inside); nothing else touched; the round-2 PNGs of the nine accepted species are committed, shrimp and whale PNGs come from the Board's re-export |
| Before / after | the Board's round-1 export is in the worktree (uncommitted `assets/creatures/*_base.png`, opened with Read); the round-2 PNGs come from the Board's re-export; `all-11-v7.svg` shows whatever is exported |
| SVG opens without errors | UNVERIFIED: no SVG tool is allowed for `game-artist`; the Board's export run is the check (the export tool exits 1 on a rasterise error) |
| 90 px / 48 px readability | UNVERIFIED until the Board renders |
| Write set | `git status --short` after the commits: only write-set files |
