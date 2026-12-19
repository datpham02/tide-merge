# Creatures v8: Phase 4 redraw candidates (SOU-239, pilot)

Candidates for the Phase 4 track A creature redraw (`docs/design/phase4-revamp/README.md`). **Not loaded by
the game**: `assets/creatures/` still holds the v7 export from `art_src/creatures/`. When the Board approves the
direction, a follow-up Task moves the approved files into `art_src/creatures/`, re-exports with
`tools/export_creatures.gd`, re-authors and re-exports the skin sets (`art_src/skins/`, `tools/export_skins.gd`)
and runs `tools/check_skin.gd`.

| File | Species | Status |
| --- | --- | --- |
| `whale.svg` | whale (size 10) | pilot candidate, round 2 ("bold, like the concept") |
| `clownfish.svg` | clownfish (size 4) | pilot candidate, round 2 |
| `tools/render_review.gd` | the task-local review renderer and preflight (writes `art_src/review/SOU-p4-creatures/`) | |

## Round 2: the Board's direction (2026-12-19, "Vẽ đậm như concept")

Round 1 kept every v7 path and only raised the shading; the Board's render showed that a player would not see
the difference. Round 2 redraws both creatures to the concept's characters (`docs/design/home-revamp/concept.webp`,
its whale, shark and puffer), described in words, nothing copied:

1. **Chibi proportions**: the body is one chubby mass about as wide as it is high (whale 368 x 368 cu, clownfish
   ellipse 344 x 304 cu), with a clear **pale belly** over the lower third and small rounded fins and tail (the
   whale's two-lobe fluke and leaf flipper, the clownfish's dorsal crown, two-lobe tail and pectoral leaf).
2. **Much stronger volume**: a light-top-to-deep-bottom body gradient, a radial dome light from the upper left,
   a lower-right core shadow, the ambient shade at 65 %, a **broad rim light** (64 cu stroke clipped to the body:
   24 cu = 20 final visible on the shadow side, nothing on the lit side) and one **big soft gloss** plus a dot.
3. **Bigger, warmer expression**: eyes r 54 (whale) / r 50 (clownfish) with ring 10, iris r 38 / r 35, two
   catch-lights, lid shade and lid shine; large blush at 80-85 %; a wide clear smile with a lip shadow. The whale's
   `eyes_closed` layer is the concept's closed-eye happy smile (the Home resting face and the blink).
4. **Outline**: the same navy family (body 16, parts 12, rings and band edges 10); the interior marks are light
   tones, not navy, so the shape reads as one mass at 48 px.

**Rules relaxed by the Board for the redraw**: C1 (silhouette within 0.12 of today's) no longer applies; the
renderer reports the xor and the S9 number without failing on them. Still enforced: every pixel of every layer
inside r 190 final (the preflight's C2 check on base, eyes and the recolours), the collider r 200 untouched, the
layer names and canvas, the species' main colours (the declared base is still the middle stop of
`<species>_body_grad`), no runtime change.

**Skin sets**: the recolour anchors of `tools/export_skins.gd` (`<species>_body_clip`, the `<species>_ao` element
in the body group, the navy 16 body outline last in the body group, the face gradient ids) are kept, so the Candy
Shore and Neon Reef overlays still compose and the HSV recolour still applies (`recolour.png`). The overlays
themselves are authored on the v7 geometry: the Neon Reef edge curve is the v7 body edge (whale) and the v7
ellipse arc (clownfish), so it now runs inside the new edge, and some Candy Shore dots land on new features
(the clownfish dot at (296,350) is on the new mouth). `tools/export_skins.gd` needs no change; the overlay files
in `art_src/skins/cs_*/` need re-authoring on the new paths in the later skin Task.

Each file's header lists the exact geometry, reaches and clearances.

**Style sheet note.** `docs/art/style-sheet.md` 16.1 and 16.6 forbid rim-light bands and gloss (the v7 rule).
The Phase 4 brief and the Board's round-2 decision ask for both. These files follow the Board; the style sheet is
amended (a v8 section) in a follow-up documentation Task once the Board approves the direction.

## Provenance

Original, hand-authored SVG text by `game-artist`, no image model, no traced reference. The Board's Home concept
(`docs/design/home-revamp/concept.webp`) is the target described in words (round mass, pale belly, small rounded
fins, dome light, broad rim light, big soft gloss, large glossy eyes, rosy cheeks, wide smile, closed-eye smile);
no shape is copied from it. The renderer crops the concept's whale into `fit_90.png` for comparison only.

## Rendering (the Board runs it; `game-artist` cannot run `godot --script`)

```
godot --headless --path . --script res://art_src/creatures_v8/tools/render_review.gd
```

Deterministic; reads only the repository; writes only `art_src/review/SOU-p4-creatures/` (the sheets and
`preflight.txt`). Exit code 1 on any failed check or error. The sheets are listed in that folder's `README.md`.
