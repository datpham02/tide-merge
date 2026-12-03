# Tide Merge — Style Sheet (v4, proposed)

Status: **proposed** (SOU-108, v4 after the director's v3 review on 2026-12-03). Reviewer: `director`, then Board approval of the style. Until approved, nothing here is a render standard.

Source of truth for the look of every creature, the pool and the HUD. Swatches: `art_src/style/palette.svg`. Test creatures: `art_src/creatures/`. Mocks and sheets: `art_src/mockups/`.

## 1. Direction (Board decisions 2026-12-03)

Flat vector, cute, **chubby real shapes** (direction A), **polished** (v2 feedback). Every creature is drawn in its own species body shape, squashed into a chibi proportion so it nearly fills a circle, with **one dark outline**, **three tones** (base, highlight, shadow; a lighter belly where the species has one), **big identical eyes** with two catch-lights, and a thin mouth line. No gradients on creatures, no texture.

Three tests every creature must pass:

1. **Species test:** at 64 px on the water background it is recognisable as its species, not as a coloured blob.
2. **Silhouette test:** filled solid black it is still recognisable and different from every other species (`art_src/mockups/silhouettes.svg`).
3. **Clean-construction test:** at 400 % zoom no stroke or shape crosses another one by accident (§4).

Everything is hand-authored SVG. No image model is used for any Tide Merge asset.

## 2. Source canvas, collider and overhang rule

| Rule | Value |
|---|---|
| Source canvas | 512 × 512 user units per creature, `viewBox="0 0 512 512"` |
| **Collider** | one circle per creature, centre (256, 256), radius **200** (diameter 400), on the hidden layer `collider`. The collider radius is the **outer edge of the body outline**: a body that touches the collider has its outline stroke centred at radius 192. This is the physics body; it is never drawn in game |
| Body fill | the drawn body (outline included) fills **most of the collider**: target ≥ 60 % of the circle's area. **In every direction that has no feature, the drawn silhouette reaches at least 90 % of the collider radius (180 units)**, so resting pieces look like they touch. Feature directions (tail root, spout crown, the crab's shell top under the claws) may be lower |
| **Overhang** | fins, claws, tails, antennae, spikes and spout may stick out at most **10.5 % of the radius** (21 units): nothing drawn, outline and round caps included, beyond radius **221** from the centre (inside the 10–15 % the Board allowed). Each creature file records its measured maximum in its header comment |
| Facing | right (+x). The engine may flip horizontally |
| Pivot | (256, 256) = collider centre, for physics and squash/stretch tweens |

Measured maxima of the test creatures: shrimp 218 (short antenna tip; fan tail 215), crab 220 (leg tips; claws 217), whale 218 (spout drops, fluke lobes). Reach in the resting directions: whale nose 200, bottom 198, four diagonals ≥ 189; crab sides 200, leg tips 194 at the bottom (shell top 140 under the claws, the known exception at 84 px); shrimp body outline 195 all round the C, caps 195 at top and bottom.

## 3. Species shapes (what makes each one itself)

The body is the species' real shape, chibi-fied: head and body merged into one chubby mass, limbs short and thick, no thin parts under 8 units. One or two signature features per species, never more.

| # | Species | Body mass | Signature features | Status |
|---|---|---|---|---|
| 1 | plankton | fat teardrop | wavy tail, two hair tips | proposal (silhouette sheet) |
| 2 | shrimp | fat curled "C" opening to the right: head cap at the top, back down the left, tail cap at the bottom | three-lobe fan tail at the tail cap, two antennae swept back over the head, two soft segment bands on the back | **production** |
| 3 | crab | wide flat oval, 384 × 264, touching the collider on both sides | two big pincer claws on top (wedge notch opening outward), three short legs per side reaching the collider at the bottom | **production** |
| 4 | clownfish | round plump body | big rounded dorsal fin, rounded forked tail, round pectoral; two white bands with dark edges (colour only) | proposal |
| 5 | puffer | ball | ring of 10 spikes (gap at the tail), small tail fin, pout | proposal |
| 6 | turtle | round shell seen from above | head to the right, four flippers at the diagonals, stub tail; shell plates in highlight tone (colour only) | proposal |
| 7 | octopus | round head on top | six thick tentacles curling down and out | proposal |
| 8 | dolphin | slim arched body | long narrow beak, falcate (curved-back) dorsal fin, flukes; lighter belly | proposal |
| 9 | shark | oval with pointed nose | tall triangular dorsal fin, pectoral fin, crescent tail; lighter belly, tooth row (colour only) | proposal |
| 10 | whale | big round blob filling the collider (nose, bottom and diagonals), flat crown for the spout, tapering to the tail root at the left | fluke behind, leaf-shaped flipper on the lower-left, wide smile, three spout drops; lighter belly with two groove bands | **production** |
| 11 | blue whale | long, slim, flat-headed body | tiny dorsal fin far back, wide fluke, four-drop spout; lighter belly with groove bands (colour only) | proposal |

Species that are long (dolphin, shark, blue whale) are drawn shorter and fatter than life so they fill the circle; their recognisability comes from the fins, nose and tail, not from length. The whale / blue whale pair is separated by body mass (round blob vs long slim flat-headed body), not by colour alone.

## 4. Outline and line rules (clean construction)

- Colour `#2B2D42` on everything (bodies, details, eyes, fins, UI panels, glass rim).
- **Main outline = 4 % of collider diameter**: 16 units on the 400-unit collider. The PNG is scaled uniformly in the engine, so the outline scales with the creature: ≈ 2.6 px on the 64 px shrimp, ≈ 15 px on the 370 px whale. The relative weight is what keeps the family consistent; never a constant pixel width.
- **Inner detail lines = 8 units** (half the outline): mouth, grooves, spout-drop outlines. **Thin limbs carry half outline weight**: antennae are 12-unit outline strokes; legs are an outline stroke 36 under a base stroke 20 (8 units of outline per side). This is deliberate, not an error.
- **Segment and groove marks are soft shade bands** (shadow or base tone, 8–14 units wide, round caps), never hard black lines.
- `stroke-linejoin="round"`, `stroke-linecap="round"` everywhere. The highlight, belly and shadow shapes have **no** outline.
- **No accidental crossings.** A fin, claw, fluke or tail is its own closed shape attached at the body edge, drawn either behind the body (`details_back`) or clearly on top with its own outline. Never a loose ellipse over the face; the mouth never touches a fin. Check every join at 400 % zoom.
- **Merged shapes:** when several parts form one silhouette (fan tail lobes, fluke lobes), draw them twice in one group: first all parts in outline colour with the outline stroke, then all parts in base colour without stroke. The result has one outer outline and no internal lines.
- **Fill order inside `body`:** fills first (shadow, base, belly, highlight), the outline stroke last with `fill="none"`, so no fill can cross the outline. Where a fill must stay inside a non-elliptical body, clip it with a `clipPath` of the body path (whale). A chubby part drawn as a thick stroke (shrimp body) is two strokes: outline colour at width W + 32, then base colour at width W.

## 5. Eye rule (identical geometry, species-specific position)

| Part | Geometry (source units) |
|---|---|
| Sclera | two circles r 36, **92 units apart**, fill `#FFFFFF`, outline 16 |
| Pupil | r 20, fill `#2B2D42`, offset (+6, +4) from the sclera centre (looking slightly right/down) |
| Catch-light 1 | r 8, fill `#FFFFFF`, offset (−8, −8) from the pupil centre |
| Catch-light 2 | r 4, fill `#FFFFFF`, offset (+7, +7) from the pupil centre |
| Eyes closed | two arcs `q 32 -26 64 0` starting 32 units left of each sclera centre and 6 units below it, stroke 16, round caps |
| Mouth | one 8-unit line below the eyes; default `q 12 10 24 0` (small) or `q 16 14 32 0`; a wide smile on big species, a small round pout where it fits the species. It never touches a fin or claw |

Only the **position** of the eye pair changes per species: it sits on the head mass, both eyes on the front face, inside the head's outline and clear of any claw or fin by at least 2 units. **Nothing runs under an eye:** no segment band, groove, gloss or shadow shape comes within 2 units of an eye ring, and no band crosses the gloss. Eye positions of the test creatures: shrimp (190, 150) / (282, 150); crab (214, 240) / (306, 240); whale (286, 210) / (378, 210).

## 6. Three tones: highlight, shadow, belly

- **Highlight** = base mixed **45 % toward white**. Exactly one gloss shape per creature on the upper-left of the body mass (10 o'clock), about 25–30 % of the body width, fully inside the outline: an ellipse (whale), a short arc that follows a curved body (shrimp), or, where 10 o'clock is occupied by a feature (crab claws), a flat band at 12 o'clock between the features.
- **Shadow** = base darkened **20 %** (each channel × 0.8). One band along the bottom edge of the body, inside the outline, tapering to nothing at the sides: a shifted base fill over a shadow fill (crab), a clipped ellipse (whale), or an arc stroke near the lower outer edge (shrimp). Soft segment bands reuse the shadow tone.
- **Belly** (whale, dolphin, shark, clownfish, blue whale) = the highlight tone as a large clipped shape over the lower front of the body, below the mouth. Groove bands on the belly are base-tone 8-unit lines.
- Small accents may reuse the highlight tone (puffer pout, turtle plates) or white (spout, clownfish bands); they may not introduce a further colour. **Cheek blush** (optional): a shadow-tone ellipse at 30 % opacity under each eye; not used on the test creatures.

## 7. Palette

Species: base, highlight (45 % toward white) and shadow (× 0.8). Rule (director review v1): **every species base colour has at least 3:1 contrast against the outline `#2B2D42`**. Current minimum: whale 3.3:1, blue whale 3.6:1.

| # | Species | Base | Highlight | Shadow |
|---|---|---|---|---|
| 1 | plankton | `#9BE564` | `#C8F1AA` | `#7CB750` |
| 2 | shrimp | `#FF8A73` | `#FFBFB2` | `#CC6E5C` |
| 3 | crab | `#F0533A` | `#F7A093` | `#C0422E` |
| 4 | clownfish | `#FF9F1C` | `#FFCA82` | `#CC7F16` |
| 5 | puffer | `#FFD23F` | `#FFE695` | `#CCA832` |
| 6 | turtle | `#4CBB6C` | `#9DDAAE` | `#3D9656` |
| 7 | octopus | `#9B5DE5` | `#C8A6F1` | `#7C4AB7` |
| 8 | dolphin | `#86C5F0` | `#BCDFF7` | `#6B9EC0` |
| 9 | shark | `#8E9AAF` | `#C1C7D3` | `#717B8C` |
| 10 | whale | `#6577D8` | `#AAB4EA` | `#515FAD` |
| 11 | blue whale | `#1E88E5` | `#83BEF1` | `#186DB7` |

The four cool colours differ by hue and value: dolphin light sky, blue whale saturated azure, whale indigo, shark grey. Octopus purple (`#9B5DE5`) is 40° further toward magenta than the whale and the two shapes differ completely.

Neutrals, water and UI:

| Use | Hex |
|---|---|
| Outline, pupil, UI text | `#2B2D42` |
| Eye white, catch-lights, spout, clownfish bands | `#FFFFFF` |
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

Engine scale = collider diameter / 400, because the source collider is r 200 (diameter 400 units) on the 512 canvas; the physics radius in pixels is the collider px / 2 (whale 185, crab 42, shrimp 32). `art_src/mockups/size-ladder.svg` shows all 11 collider circles at these sizes inside the portrait pool; `game-screen.svg` shows shrimp, crab and whale resting on the floor with their colliders touching: whale (300, 1635) r 185, crab (476.3, 1778) r 42 at centre distance 227.0 = 185 + 42, shrimp (550.3, 1788) r 32 at 74.7 from the crab. Drawn outlines are within 2 px of the floor; the crab's claw notch faces the whale, so the nearest drawn gap between them is about 4–5 px at the notch vertices (a feature direction under §2), and the crab–shrimp drawn gap is about 2 px. Plus a 440 px ghost for the largest. In the mock, as in play, pieces touch but never overlap. The pool holds two blue whales side by side (2 × 440 < 940).

## 9. SVG layer naming

Each creature SVG contains these top-level groups, in this draw order:

| Group id | Required | Content |
|---|---|---|
| `details_back` | optional | parts drawn **behind** the body: tails, legs, flukes, spikes (merged shapes, §4) |
| `body` | yes | the body mass: shadow, base, belly, highlight fills, then the outline stroke last; a `clipPath` in `<defs>` where needed |
| `details` | yes | parts drawn **in front** with their own outline: claws, fins, antennae, mouth, spout |
| `eyes_open` | yes | the standard open eyes (§5) |
| `eyes_closed` | yes | the standard closed eyes, `style="display:none"` in the source so a browser shows the open state |
| `collider` | yes, hidden | the collider circle (§2), magenta dashed, `style="display:none"`; `gameplay-programmer` reads centre and radius from it, it is never exported |

Blinking is done in the engine by swapping the eye layer; nothing else is animated in the art. Squash and stretch are tweens on the whole sprite around the pivot (256, 256).

## 10. Silhouette sheet

`art_src/mockups/silhouettes.svg`: all 11 species as solid `#2B2D42` shapes at one display size, each inside its collider ring (dashed, r 200) and overhang limit (dotted, r 221). Shrimp, crab and whale are the production shapes; the other eight are rough proposals in the same 512 source space for the follow-up creature task and may change there. v3 separates the four that looked alike: **clownfish** round body with big rounded fins and a rounded fork tail; **dolphin** slim arched body with a long narrow beak and a falcate dorsal; **whale** round blob; **blue whale** long, slim, flat-headed body with a tiny dorsal fin far back. Remaining closest pair: puffer / turtle (spikes vs flippers and head), clearly different.

## 11. Export rule

- One source SVG per creature in `art_src/creatures/<species>.svg`.
- PNG export at **512 × 512 px for every size** (the largest size needs 512; one texture size keeps one import setting), transparent background, exported from the SVG, `collider` and `eyes_closed` hidden as in the source.
- Three PNGs per creature so the engine can swap eyes: `<species>_base.png` (`details_back` + `body` + `details`), `<species>_eyes_open.png`, `<species>_eyes_closed.png`. All three share the 512 canvas and the pivot, so they overlay exactly.
- Mock screens export at 1080 × 1920 px.
- The engine scales the sprite by §8; `gameplay-programmer` owns the import settings.
- This round the Board renders the previews (no SVG rasteriser is allowed for `game-artist`); the rasteriser for production export is still to be chosen and must render strokes, path arcs, `transform`, `clipPath` and `display:none`.

## 12. Originality check (2026-12-03, unchanged for v3)

Method: the creatures were designed from §1–§6 before any search. Afterwards I searched the web (three queries: "sea creature merge game drop puzzle", "drop and merge sea animals watermelon-style", "suika-like ocean merge game whale shark octopus") and compared store descriptions and names of the drop-and-merge sea games found. I did not open or trace any of their artwork; the comparison is on described art, chain and concept (limitation below). The v2 and v3 redraws used the same rules, no references.

| Game found (store listing) | Concept | How Tide Merge differs |
|---|---|---|
| Whales are Mammals! (iOS) | watermelon-style drop of sea creatures up to a whale | ours: glass tide-pool frame on sand, chibi species shapes built on a circle collider with a fixed outline/eye/three-tone system; 11-step chain from plankton to blue whale with special pieces (bubble, pearl, jellyfish) |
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
- Tapered line ends (brief: "tapered where they end") are not possible with SVG strokes; the follow-up task may redraw antennae as filled tapered paths if the Board wants it after seeing the render.

## 14. Provenance and version history

All files under `art_src/` in this version: original, hand-authored SVG text by `game-artist` (SOU-108), no external image, no image model, no font embedded. Palette and geometry computed in this sheet.

- v1 (2026-12-03): circle bodies with one feature each; sent back by the Board ("hard to tell the sea creatures apart"); director review: whale base contrast 1.6:1.
- v2 (2026-12-03): chubby real shapes on a circle collider, hidden `collider` layer, overhang rule, silhouette sheet, test creatures shrimp / crab / whale, whale and dolphin colours changed, 3:1 contrast rule added. Board: still rough, shapes overlap; director: crab highlight hidden, shrimp antenna over the limit.
- v3 (2026-12-03): three tones (shadow + belly), clean-construction rules, merged shapes, half-weight inner lines, soft segment bands, second catch-light, whale flipper as a leaf fin away from the mouth, shrimp curl opened to a real C, crab highlight and eyes repositioned, silhouettes of clownfish / dolphin / whale / blue whale separated. Director: whale too small for its collider, collider radius defined two ways, shrimp band and gloss under an eye.
- v4 (2026-12-03): one collider radius everywhere (r 200 = outer edge of the outline; overhang limit 221 = 10.5 %); whale body grown to reach the collider (nose 200, bottom 198, diagonals ≥ 189) with the spout crown kept low; crab oval 384 × 264 and longer legs so it touches the collider at the sides and the floor; shrimp down to two segment bands and a shorter gloss arc, both clear of the eyes; whale gloss moved 3 units clear of the eye; mock pieces rest on the floor side by side; the "≥ 90 % in feature-free directions" and "nothing under an eye" rules written down. Director v4: the crab stood 41 px from the whale (the hand-off had used the horizontal component as the centre distance); fixed by moving crab and shrimp so the whale–crab centre distance is 227.0 and the numbers in the mock header and §8 describe the file.
