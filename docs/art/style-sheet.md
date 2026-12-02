# Tide Merge — Style Sheet (v2, proposed)

Status: **proposed** (SOU-108, v2 after the Board sent v1 back on 2026-12-03). Reviewer: `director`, then Board approval of the style. Until approved, nothing here is a render standard.

Source of truth for the look of every creature, the pool and the HUD. Swatches: `art_src/style/palette.svg`. Test creatures: `art_src/creatures/`. Mocks and sheets: `art_src/mockups/`.

## 1. Direction (Board decisions 2026-12-03)

Flat vector, cute, **chubby real shapes** (direction A). Every creature is drawn in its own species body shape, squashed into a chibi proportion so it nearly fills a circle, with **one dark outline**, **two tones** (base colour + one highlight shape), **big identical eyes** and a thin mouth line. No gradients on creatures, no extra shading, no texture.

Two tests every creature must pass:

1. **Species test:** at 64 px on the water background it is recognisable as its species, not as a coloured blob.
2. **Silhouette test:** filled solid black it is still recognisable and different from every other species (`art_src/mockups/silhouettes.svg`).

Everything is hand-authored SVG. No image model is used for any Tide Merge asset.

## 2. Source canvas, collider and overhang rule

| Rule | Value |
|---|---|
| Source canvas | 512 × 512 user units per creature, `viewBox="0 0 512 512"` |
| **Collider** | one circle per creature, centre (256, 256), radius **192** (diameter 400), on the hidden layer `collider`. This is the physics body; it is never drawn in game |
| Body fill | the drawn body (outline included) fills **most of the collider**: target ≥ 60 % of the circle's area, and touches or nearly touches the circle on at least two opposite sides, so stacking looks right |
| **Overhang** | fins, claws, tails, antennae, spikes and spout may stick out at most **15 % of the radius** (29 units): nothing drawn, outline included, beyond radius **221** from the centre. Each creature file records its measured maximum in its header comment |
| Facing | right (+x). The engine may flip horizontally |
| Pivot | (256, 256) = collider centre, for physics and squash/stretch tweens |

Measured maxima of the test creatures: shrimp 219 (fan tail), crab 217 (claw tips), whale 218 (fluke lobes, spout drops).

## 3. Species shapes (what makes each one itself)

The body is the species' real shape, chibi-fied: head and body merged into one chubby mass, limbs short and thick, no thin parts under 10 units. One or two signature features per species, never more.

| # | Species | Body mass | Signature features | Status |
|---|---|---|---|---|
| 1 | plankton | fat teardrop | wavy tail, two hair tips | proposal (silhouette sheet) |
| 2 | shrimp | fat curled "C", head top-right, tail bottom-right | fan tail, two long antennae swept back over the body, three segment lines | **production** |
| 3 | crab | wide flat oval, 380 × 260 | two big pincer claws on top (wedge notch), three short legs per side | **production** |
| 4 | clownfish | plump fish oval | forked tail, rounded dorsal fin, two white bands with dark edges (colour only) | proposal |
| 5 | puffer | ball | ring of 10 spikes (gap at the tail), small tail fin, pout | proposal |
| 6 | turtle | round shell seen from above | head to the right, four flippers at the diagonals, stub tail; shell plates in highlight tone (colour only) | proposal |
| 7 | octopus | round head on top | six thick tentacles curling down and out | proposal |
| 8 | dolphin | sleek oval | long beak, curved dorsal fin, flukes | proposal |
| 9 | shark | oval with pointed nose | tall triangular dorsal fin, pectoral fin, crescent tail; tooth row (colour only) | proposal |
| 10 | whale | big round-headed blob tapering to the tail | fluke behind, flipper, wide smile, three spout drops | **production** |
| 11 | blue whale | longer, flatter blob | small dorsal fin far back, bigger fluke, four-drop spout; belly groove lines (colour only) | proposal |

Species that are long (dolphin, shark, blue whale) are drawn shorter and fatter than life so they fill the circle; their recognisability comes from the fins, nose and tail, not from length.

## 4. Outline rule

- Colour `#2B2D42` on everything (bodies, details, eyes, fins, UI panels, glass rim).
- **Main outline = 4 % of collider diameter**: 16 units on the 400-unit collider. The PNG is scaled uniformly in the engine, so the outline scales with the creature: ≈ 2.6 px on the 64 px shrimp, ≈ 15 px on the 370 px whale. The relative weight is what keeps the family consistent; never a constant pixel width.
- **Inner detail lines = 10 units** (segment lines, mouth, grooves). **Thin limbs** (antennae, legs) are 16-unit outline strokes, or an outline stroke under a base stroke (legs: 36 under 20).
- A chubby body part drawn as a thick stroke (shrimp body) is two strokes: outline colour at width W + 32, then base colour at width W.
- `stroke-linejoin="round"`, `stroke-linecap="round"` everywhere. The highlight shape has **no** outline.

## 5. Eye rule (identical geometry, species-specific position)

| Part | Geometry (source units) |
|---|---|
| Sclera | two circles r 36, **92 units apart**, fill `#FFFFFF`, outline 16 |
| Pupil | r 20, fill `#2B2D42`, offset (+6, +4) from the sclera centre (looking slightly right/down) |
| Catch-light | r 8, fill `#FFFFFF`, offset (−8, −8) from the pupil centre |
| Eyes closed | two arcs `q 32 -26 64 0` starting 32 units left of each sclera centre and 6 units below it, stroke 16, round caps |
| Mouth | one 10-unit line below the eyes; default `q 12 10 24 0` (small) or `q 16 14 32 0`; a wide smile on big species, a small round pout where it fits the species |

Only the **position** of the eye pair changes per species: it sits on the head mass, both eyes on the front face. Size, spacing, pupil and catch-light never change. Eye positions of the test creatures: shrimp (246, 152) / (338, 152); crab (214, 204) / (306, 204); whale (286, 210) / (378, 210).

## 6. Highlight rule (the second tone)

- Exactly **one** highlight shape per creature, on the upper-left of the body mass (10 o'clock), about 25–30 % of the body width, fully inside the outline: an ellipse (crab, whale) or a short arc that follows a curved body (shrimp).
- Highlight colour = base mixed **45 % toward white** (§7). No outline, no transparency.
- Small accents in `details` may reuse the highlight tone (puffer pout, turtle plates) or white (whale spout, clownfish bands); they may not introduce a third colour.

## 7. Palette

Species: one base and its highlight tone. Rule added in v2 (director review): **every species base colour has at least 3:1 contrast against the outline `#2B2D42`**, so the thick outline stays visible on every creature. Current minimum: whale 3.3:1, blue whale 3.6:1.

| # | Species | Base | Highlight |
|---|---|---|---|
| 1 | plankton | `#9BE564` | `#C8F1AA` |
| 2 | shrimp | `#FF8A73` | `#FFBFB2` |
| 3 | crab | `#F0533A` | `#F7A093` |
| 4 | clownfish | `#FF9F1C` | `#FFCA82` |
| 5 | puffer | `#FFD23F` | `#FFE695` |
| 6 | turtle | `#4CBB6C` | `#9DDAAE` |
| 7 | octopus | `#9B5DE5` | `#C8A6F1` |
| 8 | dolphin | `#86C5F0` | `#BCDFF7` |
| 9 | shark | `#8E9AAF` | `#C1C7D3` |
| 10 | whale | `#6577D8` | `#AAB4EA` |
| 11 | blue whale | `#1E88E5` | `#83BEF1` |

v2 changes: whale `#2F4A8A` → `#6577D8` (periwinkle indigo; v1 had only 1.6:1 against the outline), dolphin `#7CA5E6` → `#86C5F0` (lighter sky blue, to stay apart from the new whale). The four cool colours differ by hue and value: dolphin light sky, blue whale saturated azure, whale indigo, shark grey. Octopus purple (`#9B5DE5`) is 40° further toward magenta than the whale and the two shapes differ completely.

Neutrals, water and UI:

| Use | Hex |
|---|---|
| Outline, pupil, UI text | `#2B2D42` |
| Eye white, catch-light, spout, clownfish bands | `#FFFFFF` |
| Water gradient top | `#7EE0DB` |
| Water gradient bottom | `#2E9FA8` |
| Weeds | `#1F7F86` |
| Glass rim | `#EAF6F8` (+ outline) |
| Bubbles | `#FFFFFF` at 35 % opacity |
| Screen background (sand) | `#FBEFD5` |
| UI panel | `#FFF8EA` (+ outline) |
| UI accent | `#FFB84D` |
| Limit line | `#FF5C5C`, dashed |

## 8. Size ratios (11 sizes)

On-screen diameter of the **collider** at 1080 px screen width (pool inner width 940 px). Growth ≈ 1.3× per step.

| # | Species | Collider px | Ratio to largest | Engine scale of the 512 PNG |
|---|---|---|---|---|
| 1 | plankton | 48 | 0.109 | 0.120 |
| 2 | shrimp | 64 | 0.145 | 0.160 |
| 3 | crab | 84 | 0.191 | 0.210 |
| 4 | clownfish | 108 | 0.245 | 0.270 |
| 5 | puffer | 136 | 0.309 | 0.340 |
| 6 | turtle | 170 | 0.386 | 0.425 |
| 7 | octopus | 210 | 0.477 | 0.525 |
| 8 | dolphin | 256 | 0.582 | 0.640 |
| 9 | shark | 310 | 0.705 | 0.775 |
| 10 | whale | 370 | 0.841 | 0.925 |
| 11 | blue whale | 440 | 1.000 | 1.100 |

Engine scale = collider diameter / 400. `art_src/mockups/size-ladder.svg` shows all 11 collider circles at these sizes inside the portrait pool; `game-screen.svg` shows shrimp, crab and whale at play size and a 440 px ghost for the largest. The pool holds two blue whales side by side (2 × 440 < 940).

## 9. SVG layer naming

Each creature SVG contains these top-level groups, in this draw order:

| Group id | Required | Content |
|---|---|---|
| `details_back` | optional | parts drawn **behind** the body: tails, legs, spikes, flukes |
| `body` | yes | the body mass and the one highlight shape |
| `details` | yes | parts drawn **in front**: claws, fins, antennae, mouth, accents |
| `eyes_open` | yes | the standard open eyes (§5) |
| `eyes_closed` | yes | the standard closed eyes, `style="display:none"` in the source so a browser shows the open state |
| `collider` | yes, hidden | the collider circle (§2), magenta dashed, `style="display:none"`; `gameplay-programmer` reads centre and radius from it, it is never exported |

Blinking is done in the engine by swapping the eye layer; nothing else is animated in the art. Squash and stretch are tweens on the whole sprite around the pivot (256, 256).

## 10. Silhouette sheet

`art_src/mockups/silhouettes.svg`: all 11 species as solid `#2B2D42` shapes at one display size, each inside its collider ring (dashed, r 192) and overhang limit (dotted, r 221). Shrimp, crab and whale are the production shapes; the other eight are rough proposals in the same 512 source space for the follow-up creature task and may change there. Reading check: no two silhouettes share both body mass and signature feature; the closest pairs and what separates them: whale / blue whale (round vs long-flat, dorsal fin), clownfish / dolphin / shark (dorsal shape: rounded / curved / tall triangle; nose: round / beak / point; tail: fork / flukes / crescent), puffer / turtle (spikes vs flippers and head).

## 11. Export rule

- One source SVG per creature in `art_src/creatures/<species>.svg`.
- PNG export at **512 × 512 px for every size** (the largest size needs 512; one texture size keeps one import setting), transparent background, exported from the SVG, `collider` and `eyes_closed` hidden as in the source.
- Three PNGs per creature so the engine can swap eyes: `<species>_base.png` (`details_back` + `body` + `details`), `<species>_eyes_open.png`, `<species>_eyes_closed.png`. All three share the 512 canvas and the pivot, so they overlay exactly.
- Mock screens export at 1080 × 1920 px.
- The engine scales the sprite by §8; `gameplay-programmer` owns the import settings.
- This round the Board renders the previews (no SVG rasteriser is allowed for `game-artist`); the rasteriser for production export is still to be chosen and must render strokes, path arcs, `transform` and `display:none`.

## 12. Originality check (2026-12-03, unchanged for v2)

Method: the creatures were designed from §1–§6 before any search. Afterwards I searched the web (three queries: "sea creature merge game drop puzzle", "drop and merge sea animals watermelon-style", "suika-like ocean merge game whale shark octopus") and compared store descriptions and names of the drop-and-merge sea games found. I did not open or trace any of their artwork; the comparison is on described art, chain and concept (limitation below). The v2 redraw used the same rules, no references.

| Game found (store listing) | Concept | How Tide Merge differs |
|---|---|---|
| Whales are Mammals! (iOS) | watermelon-style drop of sea creatures up to a whale | ours: glass tide-pool frame on sand, chibi species shapes built on a circle collider with a fixed outline/eye/highlight system; 11-step chain from plankton to blue whale with special pieces (bubble, pearl, jellyfish) |
| OceanMergeBlast (iOS) | launcher/gravity underwater merge, tadpole to whale, device-tilt gravity | ours is a straight one-thumb drop, no tilt; different chain and art rule |
| Squishy Fish Merge (iOS) | physics drop, ends in a giant pufferfish | ours: the puffer is mid-chain (size 5), the top is the blue whale |
| Fish Game – Fish Merge / Melon Fish Game / Merge Rot Fish Drop (iOS) | watermelon-clone drops with fish chains | ours is not a fish-only chain; mixed sea life with one construction system |
| Fish Merge – Under Water (CrazyGames) | tank drop, merge same fish | same genre convention only |
| Ocean Pop: Calypso Collision (web) | physics merge of underwater creatures up to whale shark | different top creature, frame and palette rule |
| Sea Merge (iOS/Android/Windows) | match-and-merge aquarium builder, not a drop game | different genre; shares only the "sea" theme |

Shared with all of them: the genre convention (drop, two equal pieces merge, a size chain of sea animals, a fill line). That convention is free to use. Not shared: no creature, pose, palette, frame or UI was copied or traced; every shape in `art_src/` is drawn from the rules above. The specific identity of Tide Merge is the **tide-pool glass frame on sand**, the **chibi-species-on-a-circle-collider construction** and the **single outline colour across creatures and UI**.

Limitation: compared by store descriptions and titles, not by opening screenshots. Reviewer may spot-check the store pages above.

## 13. Open items

- **PNG export tool** for production: not chosen; the Board renders this round's previews. Candidates: `resvg` CLI or Inkscape, to be registered in the dependency registry with an exact allow rule for `game-artist`.
- UI font and HUD language: placeholder sans-serif in the mocks; a `ui-designer` task.
- Special pieces (bubble, pearl, jellyfish): no palette entry yet; add when designed.
- The eight proposal silhouettes are finalised in the follow-up creature task after the Board approves this style.

## 14. Provenance and version history

All files under `art_src/` in this version: original, hand-authored SVG text by `game-artist` (SOU-108), no external image, no image model, no font embedded. Palette and geometry computed in this sheet.

- v1 (2026-12-03): circle bodies with one feature each; sent back by the Board ("hard to tell the sea creatures apart"); director review: whale base contrast 1.6:1.
- v2 (2026-12-03): chubby real shapes on a circle collider, hidden `collider` layer, overhang rule, silhouette sheet, test creatures shrimp / crab / whale, whale and dolphin colours changed, 3:1 contrast rule added.
