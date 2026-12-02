# Tide Merge — Style Sheet (v1, proposed)

Status: **proposed** (SOU-108). Reviewer: `director`, then Board approval of the style. Until approved, nothing here is a render standard.

Source of truth for the look of every creature, the pool and the HUD. Swatches: `art_src/style/palette.svg`. Test creatures: `art_src/creatures/`. Mocks: `art_src/mockups/`.

## 1. Direction (Board decision 2026-12-03, made concrete here)

Flat vector, cute. Every creature is a **circle body** (the physics body) with **one silhouette feature** attached, **one dark outline**, **two tones** (base colour + one highlight shape), **big identical eyes**, a thin mouth line. Nothing else: no gradients on creatures, no extra shading, no texture. Species identity comes from colour and the one feature only, so a creature is recognisable at 64 px and at a glance.

Everything is hand-authored SVG. No image model is used for any Tide Merge asset.

## 2. Source canvas and geometry

| Rule | Value |
|---|---|
| Source canvas | 512 × 512 user units per creature, `viewBox="0 0 512 512"` |
| Body | circle, centre (256, 256), radius 192, outline 16 → outer diameter **400** |
| Physics circle | the body circle (diameter 400 in source), never the details |
| Details extent | may reach at most **48 units** beyond the body edge (≈ 12 % of diameter) on any side, so the whole creature stays inside 512 |
| Facing | right (+x). The engine may flip horizontally; nothing in a creature is text or asymmetric in a way that breaks when flipped |
| Pivot | (256, 256) = body centre, for both physics and squash/stretch tweens |

## 3. Outline rule

- Colour `#2B2D42` on everything (bodies, details, eyes, fins, UI panels, glass rim).
- **Main outline = 4 % of body diameter**: 16 units on the 400-unit body. Because the PNG is scaled uniformly in the engine, the outline scales with the creature: ≈ 2.6 px on the 64 px shrimp, ≈ 15 px on the 370 px whale. The relative weight is what keeps the family consistent; do not use a constant pixel width.
- **Inner detail lines = 10 units** (62.5 % of the outline): segment lines, mouth, small accents.
- `stroke-linejoin="round"`, `stroke-linecap="round"` everywhere.
- The highlight shape has **no** outline.

## 4. Eye rule (identical on every creature)

| Part | Geometry (source units) |
|---|---|
| Sclera | two circles r 36, centres (214, 220) and (306, 220), fill `#FFFFFF`, outline 16 |
| Pupil | r 20, fill `#2B2D42`, offset (+6, +4) from the sclera centre (looking slightly right/down) |
| Catch-light | r 8, fill `#FFFFFF`, offset (−8, −8) from the pupil centre |
| Eyes closed | two arcs `q 32 -26 64 0` starting at (182, 226) and (274, 226), stroke 16, round caps (happy shut eyes) |
| Mouth | one 10-unit line at y ≈ 296–300; default `M 240 296 q 20 16 40 0`; a species may use a wider smile or a small round pout instead |

Pupil ≥ 50 % of the sclera and the two eyes always on the front face: this is what reads as "cute" at small sizes. Species never change the eye size, spacing or position; expression (later) comes from swapping the eye layer, not from redrawing.

## 5. Highlight rule (the second tone)

- Exactly **one** highlight shape per creature: an ellipse rx 58, ry 34 at (180, 164), rotated −45°, i.e. at 10 o'clock, about 30 % of the body diameter wide, fully inside the outline.
- Highlight colour = base colour mixed **45 % toward white** (values in §6). No outline, no transparency.
- Small accents in the `details` layer may reuse the highlight tone (puffer pout) or white (whale spout); they may not introduce a third colour.

## 6. Palette

Species: one base and its highlight tone. All 11 sizes have a colour now so later tasks only draw.

| # | Species | Base | Highlight | Silhouette feature (one per species) |
|---|---|---|---|---|
| 1 | plankton | `#9BE564` | `#C8F1AA` | tiny tail flagellum + three dot spots |
| 2 | shrimp | `#FF8A73` | `#FFBFB2` | curled fan tail (behind) + two antennae + segment lines |
| 3 | crab | `#F0533A` | `#F7A093` | two claws (front) |
| 4 | clownfish | `#FF9F1C` | `#FFCA82` | two white bands with dark edges + tail fin |
| 5 | puffer | `#FFD23F` | `#FFE695` | ring of 12 spikes (behind) + pout |
| 6 | turtle | `#4CBB6C` | `#9DDAAE` | shell plate on the back half + two flippers |
| 7 | octopus | `#9B5DE5` | `#C8A6F1` | four short tentacle bumps along the bottom |
| 8 | dolphin | `#7CA5E6` | `#B7CDF1` | dorsal fin on top + beak smile |
| 9 | shark | `#8E9AAF` | `#C1C7D3` | tall dorsal fin + tail + one tooth row |
| 10 | whale | `#2F4A8A` | `#8C9BBE` | big tail fluke (behind) + spout drops |
| 11 | blue whale | `#1E88E5` | `#83BEF1` | tail fluke + belly groove lines + spout (bigger) |

Hue spacing: warm colours for the small sizes (green → coral → red → orange → yellow), cool colours for the big ones (green → purple → blues → grey → navy → azure). The four cool blues are separated by value as well as hue: dolphin light, blue whale saturated mid, whale dark, shark grey. Whale vs blue whale is confirmed in the size ladder mock.

Neutrals, water and UI:

| Use | Hex |
|---|---|
| Outline, pupil, UI text | `#2B2D42` |
| Eye white, catch-light, spout | `#FFFFFF` |
| Water gradient top | `#7EE0DB` |
| Water gradient bottom | `#2E9FA8` |
| Weeds | `#1F7F86` |
| Glass rim | `#EAF6F8` (+ outline) |
| Bubbles | `#FFFFFF` at 35 % opacity |
| Screen background (sand) | `#FBEFD5` |
| UI panel | `#FFF8EA` (+ outline) |
| UI accent | `#FFB84D` |
| Limit line | `#FF5C5C`, dashed |

No creature base colour is close to the water teal: the nearest (turtle green, dolphin blue) differ in hue by > 40° and in value.

## 7. Size ratios (11 sizes)

On-screen diameter of the physics circle at 1080 px screen width (pool inner width 940 px). Growth ≈ 1.3× per step.

| # | Species | Diameter px | Ratio to largest | Engine scale of the 512 PNG |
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

Engine scale = diameter / 400 (the body is 400 of the 512 source units). `art_src/mockups/size-ladder.svg` shows all 11 at these sizes inside the portrait pool; `game-screen.svg` shows shrimp, puffer and whale at play size and a 440 px ghost for the largest. The pool holds two blue whales side by side (2 × 440 < 940).

## 8. SVG layer naming

Each creature SVG contains these top-level groups, in this draw order:

| Group id | Required | Content |
|---|---|---|
| `details_back` | optional | parts drawn **behind** the body: tails, spikes, fins that stick out |
| `body` | yes | the body circle and the one highlight ellipse |
| `details` | yes | parts drawn **in front**: fins, claws, mouth, accents |
| `eyes_open` | yes | the standard open eyes (§4) |
| `eyes_closed` | yes | the standard closed eyes, with `style="display:none"` in the source so a browser shows the open state |

Blinking is done in the engine by swapping the eye layer; nothing else is animated in the art. Squash and stretch are tweens on the whole sprite around the pivot (256, 256).

## 9. Export rule

- One source SVG per creature in `art_src/creatures/<species>.svg`.
- PNG export at **512 × 512 px for every size** (the largest size needs 512; using the same texture size for all keeps one import setting), transparent background, no anti-alias halo (export from the SVG, never from a flattened image).
- Three PNGs per creature so the engine can swap eyes: `<species>_base.png` (`details_back` + `body` + `details`), `<species>_eyes_open.png`, `<species>_eyes_closed.png`. All three share the 512 canvas and the pivot, so they overlay exactly.
- Mock screens export at 1080 × 1920 px.
- The engine scales the sprite by the value in §7; `gameplay-programmer` owns the import settings.
- Rasteriser: not yet chosen (see §11). It must render SVG strokes, `transform` on ellipses/paths and `display:none`.

## 10. Originality check (2026-12-03)

Method: the three creatures were designed from §1–§5 before any search. Afterwards I searched the web (three queries: "sea creature merge game drop puzzle", "drop and merge sea animals watermelon-style", "suika-like ocean merge game whale shark octopus") and compared store descriptions and names of the drop-and-merge sea games found. I did not open or trace any of their artwork; the comparison is on described art, chain and concept, so visual similarity is confirmed only at the level of description (listed as a limitation below).

| Game found (store listing) | Concept | How Tide Merge differs |
|---|---|---|
| Whales are Mammals! (iOS) | watermelon-style drop of sea creatures up to a whale | ours: glass tide-pool frame, circle-body creatures with one feature each, two-tone flat vector with a single dark outline; 11-step chain from plankton to blue whale with special pieces (bubble, pearl, jellyfish) |
| OceanMergeBlast (iOS) | launcher/gravity underwater merge, tadpole to whale, device-tilt gravity | ours is a straight one-thumb drop, no tilt; different chain and art rule |
| Squishy Fish Merge (iOS) | physics drop, ends in a giant pufferfish | ours: the puffer is mid-chain (size 5), the top is the blue whale; strict circle bodies |
| Fish Game – Fish Merge / Melon Fish Game / Merge Rot Fish Drop (iOS) | watermelon-clone drops with fish chains | ours is not a fish-only chain; mixed sea life with a fixed outline/eye/highlight system |
| Fish Merge – Under Water (CrazyGames) | tank drop, merge same fish | same genre convention only |
| Ocean Pop: Calypso Collision (web) | physics merge of underwater creatures up to whale shark | different top creature, frame and palette rule |
| Sea Merge (iOS/Android/Windows) | match-and-merge aquarium builder, not a drop game | different genre; shares only the "sea" theme |

Shared with all of them: the genre convention (drop, two equal pieces merge, a size chain of sea animals, a fill line). That convention is free to use. Not shared: no creature, pose, palette, frame or UI was copied or traced; every shape in `art_src/` is drawn from the rules above. The specific identity of Tide Merge is the **tide-pool glass frame on sand**, the **circle-plus-one-feature construction** and the **single outline colour across creatures and UI**.

Limitation: I compared by store descriptions and titles, not by opening screenshots. Reviewer may spot-check the store pages above.

## 11. Open items

- **PNG export tool.** No SVG rasteriser is on the allowed command list for `game-artist` on this machine (no Inkscape, rsvg-convert or ImageMagick on PATH; `art-ops.py` reads PNG only). PNGs are not in this PR. Ask to the Board in SOU-108: approve one deterministic rasteriser command (proposal: `resvg` CLI, or Inkscape `--export-type=png`), registered in the dependency registry, so the three creatures and the two mocks can be exported and previewed.
- UI font and HUD language: placeholder sans-serif in the mocks; a `ui-designer` task.
- Special pieces (bubble, pearl, jellyfish) have no palette entry yet; add when designed.

## 12. Provenance

All files under `art_src/` in this version: original, hand-authored SVG text by `game-artist` (SOU-108), no external image, no image model, no font embedded. Palette and geometry computed in this sheet.
