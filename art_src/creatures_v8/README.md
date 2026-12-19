# Creatures v8: Phase 4 redraw candidates (SOU-239, pilot)

Candidates for the Phase 4 track A creature redraw (`docs/design/phase4-revamp/README.md`). **Not loaded by
the game**: `assets/creatures/` still holds the v7 export from `art_src/creatures/`. When the Board approves the
direction, a follow-up Task moves the approved files into `art_src/creatures/`, re-exports with
`tools/export_creatures.gd`, re-exports the skin sets with `tools/export_skins.gd` and runs `tools/check_skin.gd`.

| File | Species | Status |
| --- | --- | --- |
| `whale.svg` | whale (size 10) | pilot candidate, round 1 |
| `clownfish.svg` | clownfish (size 4) | pilot candidate, round 1 |
| `tools/render_review.gd` | the task-local review renderer and preflight (writes `art_src/review/SOU-p4-creatures/`) | |

## What v8 keeps and what it raises

Kept from v7, byte for byte: the 512 canvas, the bubble and collider groups, the eight layer ids and their order,
the 0.85 scale on the five creature layers, every path (body, fins, tail, flipper, bands, spout), the eye centres
and the ring size, the closed-eye arcs, the outline weights and the #7 palette. So the silhouette is v7's (C1 xor
about 0, measured by the renderer) and nothing lies beyond r 190.

Raised (the Board's brief: volume, a rim light on the shadow side, a gloss spot, richer eyes and expression,
cleaner shapes, nothing that blurs at 48 px), the same construction on both files so the other nine can follow it:

1. **Volume**: the v7 3-stop body gradient (base in the middle, still the declared colour) + a radial dome light
   from the upper left + a lower-right core shadow + the ambient shade (`<species>_ao`, 60 % at the edge).
2. **Rim light**: the body path stroked 44 cu wide in the species light tone, clipped to the body, with a gradient
   that is 0 on the lit side and 55-80 % on the lower right; 14 cu (11.9 final) show inside the 16 outline.
3. **Gloss**: one steep radial ellipse plus one tiny dot, clipped to the body; the v7 soft highlight stays under
   them at 55 %. Small parts (flipper, pectoral) get one small gloss.
4. **Belly and marks** lighter (whale belly near-white with three grooves; clownfish bands white-to-cool gradient,
   drawn under the shading so they turn with the body).
5. **Expression**: a wider, deeper smile with a soft lip shadow; blush at 78 %, larger.
6. **Eyes**: the s16.3 geometry plus an upper-lid shade clipped to the sclera, a warmer iris bottom, a bigger lid
   shine and a third tiny catch-light.
7. **Parts behind the body**: 3-stop gradients (deep at the root, base, light at the tip); the clownfish dorsal fin
   has a light rim along its crown.

Each file's header lists the exact numbers, clearances and the self-check. The skin recolour rule of
`tools/export_skins.gd` anchors on `<species>_body_clip`, the `<species>_ao` element inside the body group and the
body outline (`stroke="#2B2D42" stroke-width="16"`, last in the body group); all three are kept, and the renderer's
`recolour.png` shows Candy Shore and Neon Reef from the v8 files.

**Style sheet note.** `docs/art/style-sheet.md` 16.1 and 16.6 forbid rim-light bands and gloss (the v7 rule).
The Phase 4 brief asks for both. These files follow the brief; the style sheet is amended (a v8 section) in a
follow-up documentation Task once the Board approves the direction.

## Provenance

Original, hand-authored SVG text by `game-artist`, no image model, no traced reference. The Board's Home concept
(`docs/design/home-revamp/concept.webp`) is the rendering-quality target only: traits taken in words (dome light,
rim light, gloss spot, near-white belly, strong blush, wide smile); no shape is copied from it.

## Rendering (the Board runs it; `game-artist` cannot run `godot --script`)

```
godot --headless --path . --script res://art_src/creatures_v8/tools/render_review.gd
```

Deterministic; reads only the repository; writes only `art_src/review/SOU-p4-creatures/` (the sheets and
`preflight.txt`). Exit code 1 on any failed check or error. The sheets are listed in that folder's `README.md`.
