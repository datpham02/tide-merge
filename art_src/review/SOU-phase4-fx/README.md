# Review evidence: Phase 4 Track B effect textures (SOU-243)

Written by `art_src/fx/tools/export_fx4.gd` (see `art_src/fx/README.md`). Until the Board has run the exporter this
folder holds only this file: `game-artist` cannot run `godot --script`, so every PNG here is produced by the
Board's render and committed on the task branch afterwards.

Expected files after the pilot render (run 1: `fx_bubble`, `fx_burst_ring`):

- `fx4_bubble_sizes_top.png`, `fx4_bubble_sizes_floor.png`: rows A and candidate B; the texture at 1:1 and 2x on
  grey, then on Classic, Twilight Reef and Emerald Cove water (the palest row under the surface, the darkest near
  the floor): today's procedural bubble at 12 / 25 / 38 px (alpha 0.8), the new one at 18 / 25 / 38 px, then the
  small uses at 12 (sink), 16 (trail), 20 (foam), 36 (whale foam)
- `fx4_ring_sizes.png`: rows A and B; on the three waters the ring at a plankton merge at 1.8 / 2.4 / 3.0 r (alpha
  0.7 / 0.35 / 0.1) and at a clownfish merge at 1.8 / 3.0 r
- `fx4_merge_still_t0.png`, `fx4_merge_still_t015.png`: illustrative stills of the Classic merge splash at t = 0
  and t = 0.15 s (the piece, the burst ring under the 12 bubbles at the part 2 numbers) for a plankton, a clownfish
  and a blue whale merge on the three waters. **Not the engine's strip:** the 6-frame strips of B11 come from
  `tools/render_fx_strip.gd` once `gameplay-programmer` adds the new texture, the ring and the `--effect=whale`
  mode (part 14)
- `fx4_candidates.png`: A and B of each texture at 1:1 and at the read size on the three waters
- `fx4_before_after.png`: today's bubble beside `fx_bubble`, and both on the Classic water at their game sizes
- `preflight.txt`, the check report (exit code 1 on any failure)
