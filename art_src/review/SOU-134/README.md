# SOU-134 review evidence: special pieces (Buoy, Pearl, Jellyfish)

Author: `game-artist`. Hand-authored SVG only: no image model, no external reference, nothing traced.
Spec: `docs/art/style-sheet.md` section 19. Sources: `art_src/specials/{buoy,pearl,jellyfish}.svg`.

## What to render (the Board; `game-artist` has no SVG rasteriser)

Open the three sheets in this folder in a browser from the repository checkout (they place the specials
from their source SVGs and the creatures from the committed `assets/creatures/*.png` layers, as the SOU-116
sheet did). Nothing needs exporting first.

| Sheet | Shows |
|---|---|
| `specials-sizes.svg` | each special at 90 px and 48 px (collider diameter), on the light sky (`#8EDBFF`-`#D6F4FF`) and on deep water (`#0E4FA6`-`#0A2E70`), next to plankton and crab at the same sizes |
| `specials-lineup.svg` | top: line-up at game scale (9.4 px per pool unit) with plankton, shrimp, crab, clownfish, puffer, then Buoy, Pearl, Jellyfish on one floor line; bottom: the Buoy clipped on a crab's bubble (on top and at 45 deg), a shrimp resting on the Jellyfish, the Pearl touching a clownfish; every pair tangent |
| `specials-silhouettes.svg` | the three as solid silhouettes in their collider rings, as two-value shapes, and the approved creature silhouette sheet for comparison |

The source SVGs can also be opened directly (512 x 512) to see each piece large.

## Proposal in one paragraph

Only chain creatures wear a bubble. All three specials are opaque, navy-outlined discs that fill their
own collider (outline outer edge r 200). Buoy as the design fixes it: red `#EC3B4C` / white bands, matte,
steel ring on top. Pearl (object): no bubble and no face, a pale nacre ball with a soft luster and a white
sparkle, "the only piece that shines". Jellyfish (alive, but an obstacle): no bubble, because a bubble
promises a merge; a pink dome bell with a scalloped hem, four short tentacles and sleeping eyes, "the only
pink, frilled, sleeping piece".

## Self-check (hand-computed from the control points; a check I cannot run is UNVERIFIED)

| Check | Result |
|---|---|
| Collider convention | 512 canvas, collider (256,256) r 200 hidden in `collider`, pivot (256,256), in all three files |
| Disc = collider | Buoy and Pearl: outline circle r 193.2, stroke 13.6, so the outer edge is r 200. Jellyfish: bell arc r 193.2 over 238 deg, hem lobes 179.9, tentacle tips 187.4 / 193.0. Nothing beyond r 200 |
| Buoy fixed look (design s9) | opaque, navy outline, two paint colours in horizontal bands, ring on top, no bubble, no gloss arc, no highlight, no see-through part |
| Outline weights | 13.6 main (= 16 cu x 0.85), 6.8 per side on the ring, the sparkle and the tentacles, 10.2 lids, 8.5 mouth |
| Contrast to the outline (rule 3:1) | Buoy red 3.4:1, Pearl base 10.6:1, Jellyfish base 6.0:1 |
| Line quality (s16.2a) | no visible straight segment or cusp; sparkle tips r 7 on the fill path; hem troughs painted r 14.3; listed in each header |
| Smallest gaps (rule 8 final) | Buoy ring to outline 9.4; sparkle to outline 8.8; lids to mouth 23.6; tentacle gaps 23 or more |
| Layers | Buoy `body`, `ring`, `collider`; Pearl `body`, `shine`, `collider`; Jellyfish `details_back`, `body`, `details`, `eyes_sleepy`, `dissolve` (hidden), `collider` |
| No disallowed SVG features (s16.8) | no filter, mask, pattern, image, `use` or text in the three sources (the review sheets use `image` and `text`; they are not exported) |
| SVG opens and renders correctly | UNVERIFIED: no SVG tool or rasteriser is allowed for `game-artist`; the Board's render is the check |
| Readability at 90 px and 48 px on sky and deep water | UNVERIFIED until the Board renders `specials-sizes.svg` |
| Known limit | Buoy and Pearl share the circle silhouette (both fill their colliders); they are told apart by paint (pattern and value), see `specials-silhouettes.svg` row 2 |
| Write set | only `art_src/specials/*.svg`, `docs/art/style-sheet.md` (new section 19 only) and this folder; checked with `git status --short` before the commit |
