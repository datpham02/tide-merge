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
| Max reach, cu (final = x 0.85; rim inner edge 192) | shrimp 220.6 (187.5), crab 216 (183.6), clownfish 212 (180.2), puffer 212 (180.2), turtle 220 (187.0), octopus 214.8 (182.6), dolphin 217 (184.5), shark 214.6 (182.4), whale 218.3 (185.6), blue whale 216 (183.6): all at least 4.5 inside the rim |
| Eye construction | s16.3 geometry in every file; scale 0.90 on shrimp (head cap 160 cu), dolphin and blue whale (slim heads); standard on the other seven |
| Outline weights | body 16, small parts 12, inner lines 10, eye rings 10, closed-eye arcs 12 |
| Gradients | s16.5 stops per species, ao and highlight per s16.6, belly gradients on dolphin, shark, whale, blue whale, clownfish |
| Line quality (s16.2a) | per-file self-check tables in the headers; exceptions listed per species and in the style sheet (d) and (e) |
| SVG opens without errors | UNVERIFIED: no SVG tool is allowed for `game-artist`; the Board's export run is the check (the export tool exits 1 on a rasterise error) |
| 90 px / 48 px readability | UNVERIFIED until the Board renders |
| Write set | `git status --short` after the commits: only write-set files |
