# Review evidence: Phase 4 Track B effect textures (SOU-243)

Written by `art_src/fx/tools/export_fx4.gd` (see `art_src/fx/README.md`). `game-artist` cannot run
`godot --script`, so every PNG here is produced by the Board's render and committed on the task branch afterwards.
The pilot render (run 1) was done by the Board on 2026-12-20: 0 failed checks, no findings.

`before/` holds the eight SOU-221 skin texture sources, copied unchanged, so the before/after sheet can be
re-rendered after the redraw.

Run 2 adds (after the Board's second render):

- `fx4_droplet_mote_sizes.png`: rows `fx_droplet` A, candidate B streak, `fx_mote`; 1:1 and 2x on grey; on the
  three waters (mid-depth) the droplet at 24 / 32 / 40 px beside `fx_bubble` at 25; the mote row over the bloom
  wash, today's two circles (r 3.5 / 5 / 7) beside `fx_mote` at 4 r tinted `MOTE_COLOUR`
- `fx4_skins_before_after.png`: each of the eight skin textures, SOU-221 beside the redraw, at 1:1 and at the
  effect's read size in every tint on the three waters (top, the palest), then the redraw at the item's largest size
- `fx4_skins_family.png`: the eight new skin textures beside each other on the three waters, at the read sizes in
  the first tint and at 64 px in the second
- `fx4_candidates.png` gains the droplet row; `preflight.txt` gains the droplet, the mote and the skin checks

Files of the pilot render (run 1: `fx_bubble`, `fx_burst_ring`):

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
