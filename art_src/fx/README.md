# Phase 4 Track B effect textures (SOU-243; `docs/design/phase4-revamp/phase4-effects.md` part 13)

Author: `game-artist`. Every file here is hand-authored SVG text. No image model was used, nothing was traced, and
nothing was copied from another game. No `<text>`, `<image>` or font anywhere. The spec's own numbers (part 13, the
colour tokens of part 1.2, the limits of part 1.1) fix the construction; the Phase 2 and 3 rendering (light from the
upper left, one specular highlight, a soft rim light on the far side, a soft inner shade, no navy outline on a
particle, I6) fixes the look. `wave_sweep_band.svg` is the SOU-M6 sweep band and is not part of this Task.

## Status

| Run | Textures | State |
| --- | --- | --- |
| 1 (pilot, parts 2 and 6) | `fx_bubble`, `fx_burst_ring` | rendered by the Board 2026-12-20 (0 failed checks, `assets/fx/` 17.5 KB); A reads on all three waters, no findings; A used |
| 2 (after the pilot render) | `fx_droplet`, `fx_mote`; the 8 skin textures of `art_src/skins_fx/` redrawn (part 3) | sources committed; **PNGs and review sheets pending the Board's second render** |

Out of this Task's write set (part 13 lists them; they need a follow-up Task): the shark redraws
`assets/levels/hungry_shark_*.svg` and the current's `current_chevron.svg`, `current_streak.svg`.

## Pipeline

| Step | Command (repository root) | Who |
| --- | --- | --- |
| Export, check, review sheets | `godot --headless --path . --script res://art_src/fx/tools/export_fx4.gd` | Board (the permission layer does not let `game-artist` run `--script`) |
| Import the new PNGs | `godot --headless --path . --import` | Board or `game-artist` |
| Skin checks (S17 to S19, B4) | `godot --headless --path . --script res://tools/check_skin.gd` | Board |

`tools/export_fx4.gd` is a task-local artwork production script (kind 3), started from
`art_src/skins_fx/tools/export_fx.gd` (SOU-221). It is deterministic, reads only this repository and writes only
into `assets/fx/` and `art_src/review/SOU-phase4-fx/`. It writes a `.import` sidecar only for a PNG that has none
yet (filter on, mipmaps off, as the Phase 2 art; the import command fills in the uid). Its checks, per texture:
the canvas is the expected size and at most 128 (and at most `skin_particle_texture_max_px`); no pixel above
alpha 0.9 (`skin_particle_alpha_max`); a transparent margin of at least 1 px; the painted box's long side at least
85 % of the canvas (90 % for the bubble, its own spec); no pixel near the limit red, the bloom wash, the bloom gold
or the navy outline (B6); `assets/fx/` at most 1 MB. Exit code 1 on any failure. The B candidates are rendered to
the sheets only, never to `assets/`.

## Runtime files (`assets/fx/`)

| File | Canvas | Drawn at (px at 1080 width) | Construction (the header of each SVG has the full geometry) |
| --- | --- | --- | --- |
| `fx_bubble.png` | 64 x 64 | 10 to 38: `max(18, 32 x clamp(r / 120, 0.35, 1.2))` at a Classic ring (18 plankton or shrimp, 25 clownfish, 38 blue whale); 12 to 20 sink; 10 to 16 trail; 16 to 28 and 20 to 36 foam | a round bubble of outer r 29 (diameter 58, 90.6 % of the canvas): a crisp 3 px `FX_WHITE` rim (r 26 to 29), a soft inner fill 0.12 at the centre to 0.28 at the rim (20 % on average), a `FX_FOAM` rim light on the lower right (arc r 24, 15 to 75 degrees, 2.5 px over a 4.5 px bleed at 0.45), a 10 px white highlight at 10 o'clock and a small dot nearer the rim. Group opacity 0.88. Drawn with modulate white 1.0 |
| `fx_burst_ring.png` | 128 x 128 | sprite side = ring diameter x 1.28; the ring 1.8 r to 3.0 r of the new piece (81 to 135 px at a plankton, 495 to 825 at a blue whale) | a 6 px `FX_WHITE` ring whose centre line is r 50 (**diameter 100 px on the canvas**), a `FX_FOAM` outer glow from r 53 fading to 0 at r 63 (10 px; the spec's 12 would need a 130 px canvas), a thin inner feather from r 44 to 47. Group opacity 0.88. Drawn at alpha 0.7 to 0 under the bubbles |

| `fx_droplet.png` | 64 x 64 | 24 to 40 (part 8.1: 6 per shark bite) | a teardrop, point up: bulb circle (32, 40) r 20, tip (32, 4), slightly full sides to the tangent points; painted y 2.5 to 61.5 (92 %). Body `FX_FOAM` at 0.6 on average with a soft inner shade (#D4F8F6 at 0.5 near the tip, `FX_FOAM` 0.6, #7EE0DB at 0.72 at the bottom), a crisp 3 px `FX_WHITE` rim (fx_bubble's family), a white rim light inside the lower right, one highlight on the bulb's upper left with a short streak up the neck. Group opacity 0.88 |
| `fx_mote.png` | 32 x 32 | about 14 to 28 (4 x BloomView's core radius 3.5 to 7 px), tinted `MOTE_COLOUR` | a soft radial glow, white: 0.88 to 0.22 of the radius (the core), 0.5 at 0.4, 0.22 at 0.62, 0.07 at 0.82, 0 at the edge (r 15, 94 % of the canvas). No colour of its own: the tint is the view's |

`fx_bubble` and `fx_burst_ring` carry only `FX_WHITE #FFFFFF` and `FX_FOAM #A8F0EE` (part 1.2); `fx_droplet` adds
the whale wave's `#7EE0DB` (part 6, `BODY_BOTTOM`) as the deeper tone of the same water; `fx_mote` is white only.

## Skin effect textures (part 3, run 2; sources in `art_src/skins_fx/`)

The eight textures are redrawn in the Phase 2 and 3 rendering on their 128 canvas, white and light greys only.
What each keeps (identity, from SOU-221) and what changes is in the header of each SVG and in
`art_src/skins_fx/README.md` 8. The SOU-221 sources are kept in `art_src/review/SOU-phase4-fx/before/`.
`export_fx4.gd` renders them to `assets/skins/fx/<id>/` (the SOU-221 `.import` sidecars are kept) and checks:
128 x 128, alpha at most 0.9, margin at least 2, box at least 85 %, white and greys only, no forbidden colour, each
folder at most 0.2 MB. The peak drawn area (S17) is `tools/check_skin.gd`'s check, with the data unchanged.

## Lane (run 2)

- `fx_droplet`: L1, A and B (`candidates/fx4_droplet_b_streak.svg`, a long thin streak drop, 1 : 2.6). B is
  expected to lose: at 24 px its bulb is about 8 px and it reads as a dash, close to the Current's streaks (8.4);
  A's round bulb reads as a drop at every size and shares fx_bubble's rim.
- `fx_mote`: one candidate. A radial glow is fixed by the spec ("a soft radial glow, white core to 0 at the
  edge"); the only free numbers are the stops, judged on the sheet against today's two circles.
- The eight skin textures: a redraw of approved assets (identity kept: silhouettes, counts, the grey edge, the
  group opacity). One candidate each, judged before/after at the read sizes in every tint.

## Lane and candidates (L1)

The spec fixes each texture's construction, so each has one A drawn to it and one B that differs in construction,
to answer one question at the target size. The reasons below are reasoned from construction; the render
(`art_src/review/SOU-phase4-fx/fx4_candidates.png`) is for `director` to confirm them.

| Texture | A (chosen) | B (`candidates/`) | The question | Why B is expected to lose |
| --- | --- | --- | --- | --- |
| `fx_bubble` | 3 px rim, 20 % shaded fill, rim light, 10 px highlight | `fx4_bubble_b_heavy`: 4 px rim, flat 0.30 fill, no rim light, 14 px highlight | does the 3 px rim (0.84 px at 18) still read as a bubble at the 18 px floor? | at 25 and 38 px the heavy rim and the flat fill are the old disc with an edge; at 18 the two read alike |
| `fx_burst_ring` | one 6 px ring with a soft halo | `fx4_ring_b_double`: a 4 px ring with a 2 px `FX_FOAM` ring inside and a shorter glow | is "two bubbles burst" better read as two rings? | at a plankton merge the two rings are 6 px apart and fuse; at a blue whale (6 x magnified) they become two hard lines, a target |

If the render shows A's rim lost at 18 px, the fix is A with the rim at 3.5 px (not B).

## Provenance

Original. Every file is hand-authored SVG text, made by `game-artist` for SOU-243 (2026-12-20 and 21, the eight
skin redraws starting from the SOU-221 sources by the same role): no image model, no
input image, no external library or font, nothing traced. The PNGs are renders of these files by Godot's own SVG
loader (`Image.load_svg_from_string`, scale 1.0) through `tools/export_fx4.gd`, with no arguments.
