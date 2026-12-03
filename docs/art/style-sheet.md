# Tide Merge — Style Sheet (v6)

Status: the style (v4.1) is **approved** by the Board (2026-12-03, SOU-108, PR #3) and is the render standard. v5 (SOU-109) adds the eight remaining creatures, the M1 UI icons and the Android app icon under the same rules; v5.1 applies the Board's rule change of 2026-12-03 for long-bodied species (§2). v5.2 is the director's small round on v5.1 (clownfish eyes, puffer placement in the mock). **v6 is the bubble round (Board decision 2026-12-03, "Yes, bubbles"): every creature sits in a visible bubble = its collider, with everything inside it (§2a); the v5.1 overhang, reach and long-body rules are replaced.** The v5.x and v6 additions are in review (`director`, then Board).

Source of truth for the look of every creature, the pool and the HUD. Swatches: `art_src/style/palette.svg`. Creatures: `art_src/creatures/` (all 11). Icons: `art_src/icons/`. Mocks and sheets: `art_src/mockups/`.

## 1. Direction (Board decisions 2026-12-03)

Flat vector, cute, **chubby real shapes** (direction A), **polished** (v2 feedback). Every creature is drawn in its own species body shape, squashed into a chibi proportion so it nearly fills a circle, with **one dark outline**, **three tones** (base, highlight, shadow; a lighter belly where the species has one), **big identical eyes** with two catch-lights, and a thin mouth line. No gradients on creatures, no texture.

Three tests every creature must pass:

1. **Species test:** at 64 px on the water background it is recognisable as its species, not as a coloured blob.
2. **Silhouette test:** filled solid black it is still recognisable and different from every other species (`art_src/mockups/silhouettes.svg`).
3. **Clean-construction test:** at 400 % zoom no stroke or shape crosses another one by accident (§4).

Everything is hand-authored SVG. No image model is used for any Tide Merge asset.

## 2. Source canvas, collider and overhang rule

**v6 (Board decision 2026-12-03): the collider is drawn as a bubble and everything of a creature lies inside it (§2a). The rows "Body fill, round-bodied", "Body fill, long-bodied" and "Overhang" below are the v5.1 rules and are replaced by §2a (struck through); the canvas, collider, facing and pivot rows stand. All figures in this section and in the creature files' v5.1 headers are in creature units (the source coordinates, before the 0.85 scale); final = 0.85 ×. §2a gives the final figures.**

| Rule | Value |
|---|---|
| Source canvas | 512 × 512 user units per creature, `viewBox="0 0 512 512"` |
| **Collider** | one circle per creature, centre (256, 256), radius **200** (diameter 400), on the hidden layer `collider`. The collider radius is the **outer edge of the body outline**: a body that touches the collider has its outline stroke centred at radius 192. This is the physics body; it is never drawn in game |
| ~~Body fill, round-bodied species~~ (v5.1, replaced by §2a) (plankton, puffer, crab, whale, octopus head) | the drawn body (outline included) fills **most of the collider**: target ≥ 60 % of the circle's area. **In every direction that has no feature, the drawn silhouette reaches at least 90 % of the collider radius (180 units)**, so resting pieces look like they touch. Feature directions (tail root, spout crown, the crab's shell top under the claws) may be lower |
| ~~Body fill, long-bodied species~~ (v5.1 rule of the Board, 2026-12-03, replaced by §2a) (dolphin, shark, blue whale, clownfish, turtle) | Board decision 2026-12-03 ("rule 2"), written in verbatim: (1) physics stays **one circle collider r 200 per creature**; nothing changes for the programmers. (2) The "≥ 90 % of the radius in directions without a feature" rule applies **only to round-bodied species**: plankton, puffer, crab, whale, octopus head. (3) Long-bodied species follow these rules instead: their body spans the collider along its **long axis**: nose or head and tail reach at least 90 % of the radius; their body height may be as low as about 55–70 % of the radius (blue whale the slimmest); the empty space above and below them inside the collider is accepted and wanted. Species recognition matters more than a tight fit. (4) In the mock, long species touch their neighbours **by collider**. Visible gaps above and below a long body are fine |
| ~~Overhang~~ (v5.1, replaced by §2a: nothing beyond r 190) | fins, claws, tails, antennae, spikes and spout may stick out at most **10.5 % of the radius** (21 units): nothing drawn, outline and round caps included, beyond radius **221** from the centre (inside the 10–15 % the Board allowed). Each creature file records its measured maximum in its header comment |
| Facing | right (+x). The engine may flip horizontally |
| Pivot | (256, 256) = collider centre, for physics and squash/stretch tweens |

Measured maxima of the test creatures: shrimp 218 (short antenna tip; fan tail 215), crab 220 (leg tips; claws 217), whale 218 (spout drops, fluke lobes). Reach in the resting directions: whale nose 200, bottom 198, four diagonals ≥ 189; crab sides 200, leg tips 194 at the bottom (shell top 140 under the claws, the known exception at 84 px); shrimp body outline 195 all round the C, caps 195 at top and bottom.

Measured maxima of the eight v5.1 creatures (each file's header lists the full set): plankton 218 (hair tips; tail cap 216), clownfish 212 (lower tail lobe; upper 207, dorsal 160), puffer 214 (tail fin tips; spikes 212), turtle 216 (nose; flipper tips 211), octopus 211 (middle tentacle caps; inner 210, outer 206), dolphin 217 (lower fluke lobe; upper 207, beak tip 205, pectoral 154), shark 215 (upper tail tip; dorsal 212, lower tail 212, pectoral 211), blue whale 218 (lower fluke lobe; upper 217, spout 191).

Per-species figures under the v5.1 rule (creature units, before the v6 scale of 0.85; outline outer edge, % of r 200; computed by hand from the geometry, no rasteriser is allowed for `game-artist`; the PNG previews are rendered by the Board). They are kept as the record of each shape; the figures that count in v6 are in §2a:

| Species | Kind | Long-axis reach (nose · tail) | Body height | Notes |
|---|---|---|---|---|
| plankton | round | – | – | top 198 (99 %), sides 180 (90 %), upper diagonals 195; lower diagonals 162 and bottom 172 are the teardrop's taper toward the tail (feature side), tail to 216 |
| shrimp | round (curled C) | – | – | body outline 195 all round the C (unchanged, v4.1) |
| crab | round | – | – | sides 200, leg tips 194 at the bottom, shell top 140 under the claws (unchanged, v4.1) |
| clownfish | long | nose 180 (90 %) · tail root 156, tail lobes 212 | 232 (116 %) | plump ellipse 320 × 232; top 118 (59 %) with the dorsal to 160, bottom 130 (65 %) |
| puffer | round | – | – | ball r 176: 184 all round (92 %), spikes 212, tail fin 214 (unchanged) |
| turtle | long | head 216 (nose, feature) · stub tail 164 with the rear flippers 211 | shell 172 r → 180 top and bottom (90 %) | unchanged: the top-view turtle already spans the collider along x and fills it at the top and bottom |
| octopus | round (head) | – | – | head 344 × 260: top 182 (91 %), sides 185 (92 %); tentacle tips 206–211 give the lower reach (bottom 208) |
| dolphin | long | beak tip 205 (feature; head front at the beak root 138) · tail stalk 188 (94 %), flukes 217 | 142 at the head (71 %), 107 mid-body (54 %), 42 at the stalk | crest 100 (50 %), belly 85 (43 %): accepted empty space |
| shark | long | nose 198 (99 %) · tail root 192 (96 %), tail lobes 215 | 296 (148 %) | the fullest long species: bottom 176, upper diagonals 158–162 (snout wedge and dorsal base), dorsal 212, pectoral 211 at the lower left |
| whale | round | – | – | nose 200, bottom 198, four diagonals ≥ 189, top 92 under the spout (unchanged, v4.1) |
| blue whale | long | nose 199 (99.5 %) · tail stalk 181 (90.5 %), flukes 218 | 140 at the head (70 %), 50 at the stalk | the slimmest: top 70 (35 %), bottom 88 (44 %): accepted empty space |

## 2a. Bubble = collider (v6, Board decision 2026-12-03, "Yes, bubbles")

**Why.** Physics uses one circle per creature, so the long species (blue whale, dolphin, shark) leave empty space inside their circle, and neighbours looked as if they floated (crab, clownfish and shrimp hanging in the water, the blue whale's tail over the shark). The cause was that the collider is invisible, not the drawing. The collider is now drawn as a bubble: bubbles that touch read as touching, and nothing hangs. Physics and the M1 design are unchanged: one circle per creature, same radii (§8).

| Rule | Value |
|---|---|
| **Bubble = collider** | a circle centred at (256, 256). Its **outer edge is radius 200**, the collider |
| **Everything inside** | the whole creature, fins, tails, claws, antennae, spikes and spout included, stays inside the rim's inner edge (r 192) with **at least 2 units** to spare (creature limit **r 190**). This **replaces** the overhang rule (221), the "≥ 90 % reach" rule and the long-body rule of v5.1. Spikes, flippers and claws can no longer cross a neighbour, because both lie inside their own bubbles |
| **How it is built** | one uniform scale for all 11 creatures: the five creature layers (`details_back`, `body`, `details`, `eyes_open`, `eyes_closed`) carry `transform="matrix(0.85 0 0 0.85 38.4 38.4)"` = scale 0.85 about the centre (256, 256). The source coordinates stay as in v5.x (creature units); each file's header gives its max reach and the final value. The largest reach of any creature is 220 (crab), 187.0 final, 5.0 inside the rim. `bubble_back`, `bubble_front` and `collider` are not scaled |
| **Why one scale** | a single factor keeps outline weight, eye size and clearances identical across the family. Final values: outline 16 → **13.6** units (3.4 % of the collider diameter; the §4 rule "4 %" now reads "16 units in creature space, 13.6 in the bubble"), eye ring r 36 → 30.6, eye pair 92 → 78.2 apart, half-weight lines 8 → 6.8. Every clearance in §5 and §6 scales with it (the smallest recorded, the dolphin's left eye ring to the sloping back at 2.6, is 2.2, still ≥ 2) |
| **Fill** | long species span about 83–91 % of the bubble diameter along the long axis; round species touch 77–85 % of the radius with their bodies and 90–94 % with their features (table below). Long bodies stay slim; the empty space above and below them is now inside the bubble and reads correctly |
| **Look** (quiet, it never competes with the creature) | **fill** `bubble_back`: white 12 % opacity, circle r 194, behind the creature. **Rim** `bubble_front`: a ring of r 196 and width 8 (so r 192–200), white 60 % opacity, **no dark outline** (the creature keeps the only dark outline). **Gloss:** one short curved arc on the rim at 10 o'clock (r 196, from (110.3, 124.9) to (69.6, 195.4), width 8, white 95 %, round caps) plus one tiny dot (r 4 at (135.3, 101.6)); both lie inside the rim band r 192–200, so they never touch the creature (it stops at r 190 at most). **Clearance:** the nearest eye ring of any creature is at least 61 units from the gloss (the shrimp's left ring to the arc end), so the gloss never comes within 2 units of an eye ring and nothing crosses a face |
| **Layers** | two new top-level groups, in this draw order: `bubble_back` (first), then the creature layers, `bubble_front` (over the creature, before `eyes_open` / `eyes_closed` so the eyes stay crisp), then the eyes; `collider` stays hidden. Full list in §9 |
| **Export** | the bubble is exported as its own PNGs, `<species>_bubble_back.png` and `<species>_bubble_front.png`, so the engine can wobble it on impact (§12) |
| **Mock** | `game-screen.svg` and `size-ladder.svg` show every piece with its bubble. Bubbles touch each other, the walls and the floor exactly (centre distance = r1 + r2, within 1 px) and **nothing overlaps anywhere** (§8) |
| **Silhouette sheet** | stays creature-only, with no bubble; the silhouette test applies to the creature (§10) |
| **Icons and app icon** | unchanged (the app icon keeps the whale without a bubble; the Board may ask for a bubble version after the render, §14) |

Per-species figures (creature units × 0.85 = final; rim inner edge r 192; computed by hand, ± 1; the PNG previews are rendered by the Board):

| Species | Max reach: creature → final | Gap to the rim (192 − final) | Fill (final) |
|---|---|---|---|
| plankton | 218 (hair tips) → 185.3 | 6.7 | top 168.3 (84 %), sides 153.0 (77 %) |
| shrimp | 218 (antenna tip) → 185.3 | 6.7 | body outline 165.8 (83 %) |
| crab | 220 (leg tips) → 187.0 | 5.0 | sides 170.0 (85 %) |
| clownfish | 212 (lower tail lobe) → 180.2 | 11.8 | long axis: nose 153.0 + tail 180.2 = 333 = 83 % of the diameter |
| puffer | 214 (tail fin tips) → 181.9 | 10.1 | ball 156.4 (78 %), spike tips 180.2 |
| turtle | 216 (nose) → 183.6 | 8.4 | long axis: nose 183.6 + rear flippers 179.4 = 363 = 91 % |
| octopus | 211 (middle tentacle tips) → 179.4 | 12.6 | head sides 157.3 (79 %), tentacle tips 179.4 (90 %) |
| dolphin | 219 (lower fluke lobe, as the v5.1 review measured it; the v5.1 header says 217) → 186.2 | 5.8 | long axis: beak tip 174.3 + flukes 186.2 = 360 = 90 % |
| shark | 215 (upper tail tip) → 182.8 | 9.2 | long axis: nose 168.3 + tail lobes 182.8 = 351 = 88 % |
| whale | 218 (spout drops, fluke) → 185.3 | 6.7 | nose 170.0 (85 %), bottom 168.3 (84 %) |
| blue whale | 218 (lower fluke lobe) → 185.3 | 6.7 | long axis: nose 169.2 + flukes 185.3 = 355 = 89 % |

**Known deviation from the Board's "about 85–90 %" fill for round species:** plankton, puffer and octopus (and, narrowly, the shrimp) have bodies at 77–83 % of the radius, because the one scale is set by their features (hair tips, tail fin, tentacle tips at 211–218 creature units). A per-species scale of 0.88–0.89 for puffer, octopus and clownfish would raise their bodies by 3–4 points at the price of an outline 4 % thicker and eyes 4 % larger than the rest of the family; not done, the Board decides after the render (§14).

## 3. Species shapes (what makes each one itself)

The body is the species' real shape, chibi-fied: head and body merged into one chubby mass, limbs short and thick, no thin parts under 8 units. One or two signature features per species, never more.

| # | Species | Body mass | Signature features | Status |
|---|---|---|---|---|
| 1 | plankton | teardrop taller than wide (344 × 354, round crown, tapering toward the tail) | short wavy tail below (behind), two hair tips above (behind, half weight) | **production** |
| 2 | shrimp | fat curled "C" opening to the right: head cap at the top, back down the left, tail cap at the bottom | three-lobe fan tail at the tail cap, two antennae swept back over the head, two soft segment bands on the back | **production** |
| 3 | crab | wide flat oval, 384 × 264, touching the collider on both sides | two big pincer claws on top (wedge notch opening outward), three short legs per side reaching the collider at the bottom | **production** |
| 4 | clownfish | plump ellipse 320 × 232 (the approved 272 × 232 stretched along the axis until the nose reaches 90 %) | big rounded dorsal fin (behind), rounded two-lobe tail (behind, merged), leaf-shaped pectoral fin in front (own closed outline, as the whale's flipper, clear of the mouth); two white bands with 8-unit dark edges (colour only, clipped) | **production** |
| 5 | puffer | ball, circle r 176 | ring of 10 short spikes (every 30°, 90° gap at the tail, behind, half weight), small tail fin (behind), round pout in the highlight tone instead of a mouth line | **production** |
| 6 | turtle | round shell seen from above (circle r 172, centred 20 left) with a big round head in front of it on the right (own outline; the eyes sit on the head) | four flippers at the diagonals and a stub tail (behind); shell plates in highlight tone (colour only; the 10 o'clock plate is the gloss) | **production** |
| 7 | octopus | head wider than tall, ellipse 344 × 260 | six thick tentacles hanging and spreading below (behind, outline stroke 44 under base stroke 28, drawn one by one from the outer pair inwards so each lies in front of its neighbour with its own outline, ≥ 5 units apart where visible) | **production** |
| 8 | dolphin | slim arched body: one arch from the tail stalk up to a crest over the head, rounded head front, gently convex belly, slim stalk (one smooth cubic path) | long narrow beak (behind the head, emerging from the unbroken head outline; the mouth line runs inside it), falcate dorsal fin (behind), flukes (behind, merged), pectoral fin hanging below the belly (behind, only the tip emerges); lighter belly | **production** |
| 9 | shark | wide oval with a pointed nose (130° corner, the only corner on any body) | tall triangular dorsal fin (behind), crescent tail with a bigger upper lobe (behind), triangular pectoral (behind, tip emerging below the lower-left outline); lighter belly, row of three white teeth under the mouth line (colour only) | **production** |
| 10 | whale | big round blob filling the collider (nose, bottom and diagonals), flat crown for the spout, tapering to the tail root at the left | fluke behind, leaf-shaped flipper on the lower-left, wide smile, three spout drops; lighter belly with two groove bands | **production** |
| 11 | blue whale | long, slim, flat-headed: flat top line from the front corner back to mid-body, rounded square front, long back sloping to a slim tail stalk (head 140 tall, stalk 50) | wide fluke (behind, merged), tiny dorsal fin far back (behind), four-drop spout over the flat head, long mouth line; lighter belly with two groove bands (colour only) | **production** |

v6: all shapes are unchanged and drawn at scale 0.85 inside their bubble (§2a); the empty space above and below a long body is inside the bubble. Long-bodied species (dolphin, shark, blue whale, clownfish, turtle) followed the Board's v5.1 rule in §2 (replaced by §2a, shapes unchanged): they span the collider along their long axis (nose or head and tail ≥ 90 % of the radius), may be as low as about 55–70 % of the radius in height (blue whale the slimmest), and the empty space above and below them inside the collider is accepted and wanted; species recognition matters more than a tight fit. The whale / blue whale pair is separated by mass and outline character (domed round blob with a leaf flipper vs long slim body with a flat top line, front corner, sloping back and tail stalk with a wide fluke), the spout (three vs four drops), the grooves and the colour. The dolphin / shark pair is separated by the arched back + long beak + curved fin + slim stalk (dolphin) against the full oval + pointed nose + triangular fin + teeth (shark), and by colour (sky blue vs grey).

## 4. Outline and line rules (clean construction)

- Colour `#2B2D42` on everything (bodies, details, eyes, fins, UI panels, glass rim). The one exception is the creature bubble (§2a): its rim is white 60 % with no dark outline.
- **Main outline = 4 % of collider diameter**: 16 units on the 400-unit collider (v6: 16 units in creature space, drawn at scale 0.85 = 13.6 units, 3.4 % of the collider diameter, the same on every creature). The PNG is scaled uniformly in the engine, so the outline scales with the creature: ≈ 2.6 px on the 64 px shrimp, ≈ 15 px on the 370 px whale. The relative weight is what keeps the family consistent; never a constant pixel width.
- **Inner detail lines = 8 units** (half the outline): mouth, grooves, spout-drop outlines. **Thin limbs carry half outline weight**: antennae are 12-unit outline strokes; legs are an outline stroke 36 under a base stroke 20 (8 units of outline per side). This is deliberate, not an error.
- **Segment and groove marks are soft shade bands** (shadow or base tone, 8–14 units wide, round caps), never hard black lines.
- `stroke-linejoin="round"`, `stroke-linecap="round"` everywhere. The highlight, belly and shadow shapes have **no** outline.
- **No accidental crossings.** A fin, claw, fluke or tail is its own closed shape attached at the body edge, drawn either behind the body (`details_back`) or clearly on top with its own outline. Never a loose ellipse over the face; the mouth never touches a fin. Check every join at 400 % zoom.
- **Merged shapes:** when several parts form one silhouette (fan tail lobes, fluke lobes), draw them twice in one group: first all parts in outline colour with the outline stroke, then all parts in base colour without stroke. The result has one outer outline and no internal lines.
- **Fill order inside `body`:** fills first (shadow, base, belly, highlight), the outline stroke last with `fill="none"`, so no fill can cross the outline. Where a fill must stay inside a non-elliptical body, clip it with a `clipPath` of the body path (whale). A chubby part drawn as a thick stroke (shrimp body) is two strokes: outline colour at width W + 32, then base colour at width W.

## 5. Eye rule (identical geometry, species-specific position)

v6: the eyes are part of the creature layers and are drawn at scale 0.85 with them (ring r 30.6, 78.2 apart, outline 13.6 final); the table gives the creature-space geometry, and every clearance below is 0.85 × its creature-space value in the final canvas.

| Part | Geometry (source units) |
|---|---|
| Sclera | two circles r 36, **92 units apart**, fill `#FFFFFF`, outline 16 |
| Pupil | r 20, fill `#2B2D42`, offset (+6, +4) from the sclera centre (looking slightly right/down) |
| Catch-light 1 | r 8, fill `#FFFFFF`, offset (−8, −8) from the pupil centre |
| Catch-light 2 | r 4, fill `#FFFFFF`, offset (+7, +7) from the pupil centre |
| Eyes closed | two arcs `q 32 -26 64 0` starting 32 units left of each sclera centre and 6 units below it, stroke 16, round caps |
| Mouth | one 8-unit line below the eyes; default `q 12 10 24 0` (small) or `q 16 14 32 0`; a wide smile on big species, a small round pout where it fits the species. It never touches a fin or claw |

Only the **position** of the eye pair changes per species: it sits on the head mass, both eyes on the front face, inside the head's outline and clear of any claw or fin by at least 2 units. **Nothing runs under an eye:** no segment band, groove, gloss or shadow shape comes within 2 units of an eye ring, and no band crosses the gloss. Eye positions of the test creatures: shrimp (190, 150) / (282, 150); crab (214, 240) / (306, 240); whale (286, 210) / (378, 210). v5.1: plankton (210, 220) / (302, 220); clownfish (274, 246) / (366, 246) (v5.2: moved down 10 so the right ring clears the upper-right outline); puffer (214, 226) / (306, 226); turtle (316, 254) / (408, 254) on the head; octopus (210, 222) / (302, 222); dolphin (238, 234) / (330, 234) under the crest; shark (272, 236) / (364, 236); blue whale (270, 252) / (362, 252) under the flat top. Each file header gives the clearance of the eye rings to the body outline and to the nearest fin, band or gloss (all ≥ 2 units; the smallest are the clownfish upper-right outline at 5.4, the blue whale top and the turtle head outline at 4, the dolphin's sloping back at 4.5).

## 6. Three tones: highlight, shadow, belly

- **Highlight** = base mixed **45 % toward white**. Exactly one gloss shape per creature on the upper-left of the body mass (10 o'clock), about 25–30 % of the body width, fully inside the outline: an ellipse (whale), a short arc that follows a curved body (shrimp), or, where 10 o'clock is occupied by a feature (crab claws), a flat band at 12 o'clock between the features.
- **Shadow** = base darkened **20 %** (each channel × 0.8). One band along the bottom edge of the body, inside the outline, tapering to nothing at the sides: a shifted base fill over a shadow fill (crab), a clipped ellipse (whale), or an arc stroke near the lower outer edge (shrimp). Soft segment bands reuse the shadow tone.
- **Belly** (whale, dolphin, shark, clownfish, blue whale) = the highlight tone as a large clipped shape over the lower front of the body, below the mouth. Groove bands on the belly are base-tone 8-unit lines.
- Small accents may reuse the highlight tone (puffer pout, turtle plates) or white (spout, clownfish bands, shark teeth); they may not introduce a further colour. **Cheek blush** (optional): a shadow-tone ellipse at 30 % opacity under each eye; not used on any creature.
- v5 notes: where 10 o'clock is between two colour bands (clownfish) the gloss is sized to fit between the band edges (32 × 18), smaller than the 25–30 % guideline; on the slim dolphin and blue whale the gloss sits on the sloping back and is sized to stay inside it and clear of the eyes (48 × 20 and 72 × 28); on the turtle the 10 o'clock shell plate *is* the gloss (same tone, no second gloss); the puffer's pout is a highlight-tone ellipse with an 8-unit outline; the shark's teeth are three white triangles attached under the mouth line and above the belly shape; the octopus has no gloss on the tentacles; on the blue whale the belly is a thin band along the lower front and the mouth line runs across it.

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
| Bubbles (pool decoration) | `#FFFFFF` at 35 % opacity |
| Creature bubble fill (§2a) | `#FFFFFF` at 12 % opacity |
| Creature bubble rim and gloss (§2a) | `#FFFFFF` at 60 % (rim) and 95 % (gloss arc and dot), no outline |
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

Engine scale = collider diameter / 400, because the source collider is r 200 (diameter 400 units) on the 512 canvas; the physics radius in pixels is the collider px / 2 (whale 185, crab 42, shrimp 32). The sprite is placed with width = height = 512 × engine scale around the pivot. v6 (bubble round): in both mocks every piece shows its bubble, the bubbles touch each other, the walls and the floor exactly (centre distance = r1 + r2, within 1 px, hand-computed) and **nothing overlaps anywhere**, because every part of a creature lies inside its bubble (§2a). Pool inner area: x 70–1010, floor y 1820.

- **`art_src/mockups/size-ladder.svg` (v6)** shows all 11 creatures as one settled pile at these sizes (collider centre, radius in px): blue whale (290, 1600) r 220 on the floor and the left wall; whale (693.5, 1635) r 185 on the floor (405.0 from the blue whale); clownfish (893.4, 1766) r 54 on the floor (239.0 from the whale); shark (547.9, 1327.8) r 155 on blue whale and whale (375.0 and 340.0); dolphin (882, 1385.1) r 128 on the right wall and the whale (313.0); octopus (764.5, 1184) r 105 on shark and dolphin (260.0 and 232.9); turtle (155, 1326.5) r 85 on the left wall and the blue whale (305.0); puffer (325.3, 1314.2) r 68 on blue whale and shark (288.0 and 223.0; 17.7 px from the turtle, no contact); crab (246, 1237.9) r 42 on turtle and puffer (127.0 and 110.0); shrimp (629.7, 1159.6) r 32 on shark and octopus (187.0 and 137.0); plankton (883.6, 1233.1) r 24 on dolphin and octopus (152.0 and 128.8). Every other pair is further apart than the sum of its radii.
- **`art_src/mockups/game-screen.svg` (v6)** shows seven creatures resting in the pool: shark (225, 1665) r 155 on the floor and the left wall; blue whale (594.3, 1600) r 220 on the floor (375.0 from the shark); turtle (867.8, 1735) r 85 on the floor (305.0 from the blue whale); clownfish (342.5, 1492.1) r 54 on shark and blue whale (209.0 and 274.0); crab (112, 1503.6) r 42 on the left wall and the shark (197.0); puffer (942, 1601.2) r 68 on the right wall and the turtle (153.0; not in contact with the blue whale, 347.7 against 288.0); shrimp (405.3, 1433.4) r 32 on blue whale and clownfish (252.0 and 86.0); the plankton is the held piece (540, 560) and the octopus the Next preview. The v5.2 rotation of the puffer is gone: spikes stay inside the puffer's bubble and can no longer reach the turtle's flipper. It includes the blue whale and the shark, long species next to small ones (crab and clownfish on the shark), and two small pieces resting on a large one (clownfish and shrimp on the blue whale).

The empty bubble space above and below a long body (shark, blue whale, dolphin, clownfish) is inside the bubble and reads as intended. The pool holds two blue whales side by side (2 × 440 < 940).

## 9. SVG layer naming

Each creature SVG contains these top-level groups, in this draw order (v6: eight groups; the five creature groups `details_back`, `body`, `details`, `eyes_open`, `eyes_closed` carry the scale-0.85 transform of §2a, the three bubble and collider groups do not):

| Group id | Required | Content |
|---|---|---|
| `bubble_back` | yes (v6) | the bubble fill: circle r 194, white 12 %, drawn first (§2a) |
| `details_back` | optional | parts drawn **behind** the body: tails, legs, flukes, spikes (merged shapes, §4) |
| `body` | yes | the body mass: shadow, base, belly, highlight fills, then the outline stroke last; a `clipPath` in `<defs>` where needed |
| `details` | yes | parts drawn **in front** with their own outline: claws, fins, antennae, mouth, spout |
| `bubble_front` | yes (v6) | rim ring r 196 / width 8 (white 60 %) and the 10 o'clock gloss arc and dot (white 95 %), drawn over the creature and **before the eyes** so the eyes stay crisp; it never touches a face (§2a) |
| `eyes_open` | yes | the standard open eyes (§5) |
| `eyes_closed` | yes | the standard closed eyes, `style="display:none"` in the source so a browser shows the open state |
| `collider` | yes, hidden | the collider circle (§2), magenta dashed, `style="display:none"`; `gameplay-programmer` reads centre and radius from it, it is never exported |

Blinking is done in the engine by swapping the eye layer; nothing else is animated in the art. Squash and stretch are tweens on the whole sprite around the pivot (256, 256).

## 10. Silhouette sheet

`art_src/mockups/silhouettes.svg`: all 11 species as solid `#2B2D42` shapes at one display size, each inside its collider ring (dashed, r 200) and, since v6, the creature limit (dotted, r 190; it replaces the v5.1 overhang limit r 221). **The sheet stays creature-only, with no bubble: the silhouette test applies to the creature** (Board, 2026-12-03). v6: the shapes are drawn at the production scale 0.85 (each group scale 0.306 = 0.36 × 0.85; the rings are drawn in shape units 235.3 and 223.5 so they keep the v5.1 on-screen size), and every shape is unchanged from v5.1. v5.1: all 11 are the production shapes, copied verbatim from `art_src/creatures/`. Plankton, clownfish, octopus, dolphin and blue whale were rebuilt from the SOU-108 approved proposals and keep their proportions (teardrop taller than wide; plump ellipse; head wider than tall with spread tentacles; slim arch with a long narrow beak; long slim flat-headed body); they differ from the proposals only where the production rules required it (nose/tail reach ≥ 90 % along the long axis, head height sized for the standard eye pair, overhang ≤ 221, the dolphin's beak and the shark's pectoral behind the body). Closest pairs and what separates them as black shapes: **whale / blue whale** (domed blob with a leaf flipper vs long slim body with a flat top line, front corner, tail stalk, wide fluke, far-back fin); **dolphin / shark** (slim arch with long beak, curved fin and slim stalk vs full oval with pointed nose, triangular fin and crescent tail); **puffer / plankton** (spiked ball with a tail fin vs smooth teardrop with a wavy tail and two hairs); **turtle / octopus** (shell with four diagonal flippers and a head bump vs wide head with six tentacles below).

## 11. UI icons and app icon (v5)

**UI icons** (`art_src/icons/<name>.svg`, M1 set): `pause`, `play`, `restart`, `settings`, `close`, `tilt_left`, `tilt_right`, `recalibrate`, `sound_on`, `sound_off`, `music_on`, `music_off`, `haptics_on`, `haptics_off`, `new_best`.

| Rule | Value |
|---|---|
| Canvas | 128 × 128 user units, `viewBox="0 0 128 128"`, transparent background; exported at 128 px (= 48 dp at ~2.67×; the engine scales) |
| Live area | the central 96 × 96 (16-unit safe margin on each side); only the outer vibration arcs of `haptics_*` and the `restart` arrowhead reach 9–12 units from the edge |
| Colour | one colour, the outline colour `#2B2D42`, full opacity; no second colour, no gradient. Button plates, tints and the translucency of the tilt buttons are set by the engine, not drawn |
| Weight | strokes 12–16 units (≈ 4.5–6 dp at 48 dp), round caps and joins; filled shapes get a round-joined stroke of their own colour so every corner is rounded |
| Off states | `sound_off` = the speaker with a small cross where the arcs were; `music_off` and `haptics_off` = the on-glyph behind a diagonal slash (stroke 14, top-left to bottom-right) with a 6-unit transparent gap on each side of the slash cut by an SVG `mask`, so the slash never merges with the glyph. `gameplay-programmer` confirms the importer renders `mask` (ThorVG does); otherwise the gap can be dropped |
| No text | `new_best` is a star rosette with two ribbon tails; the wording is set by the UI next to it |
| Naming | `snake_case`, the state suffix `_on` / `_off`, the direction suffix `_left` / `_right` |

**App icon** (Android): `app_icon_foreground.svg` and `app_icon_background.svg` are the adaptive layers at 432 × 432 (108 dp); the subject is the whale (`art_src/creatures/whale.svg`, eyes open) scaled by 0.6 and centred, so its farthest drawn point (218 source units) is 131 px from the centre, inside the 66 % safe zone (r 142.6) with 11 px to spare. The background is the water gradient (`#7EE0DB` → `#2E9FA8`) with a surface band and three bubbles at 35 % white. `app_icon_legacy.svg` is 512 × 512: the same background clipped to a rounded square (rx 96) and the whale scaled by 0.72. `app_icon_foreground_alt_shrimp.svg` is the alternative subject offered to the Board (same scale and safe zone); `art_src/mockups/app-icon-sheet.svg` shows both subjects under circle, rounded-square and squircle masks and as the legacy icon. No text in any icon file.

## 12. Export rule

- One source SVG per creature in `art_src/creatures/<species>.svg`.
- PNG export at **512 × 512 px for every size** (the largest size needs 512; one texture size keeps one import setting), transparent background, exported from the SVG, `collider` and `eyes_closed` hidden as in the source.
- Five PNGs per creature (v6) so the engine can swap eyes and wobble the bubble: `<species>_base.png` (`details_back` + `body` + `details`, exported with the 0.85 transform of §2a), `<species>_eyes_open.png`, `<species>_eyes_closed.png`, `<species>_bubble_back.png` (`bubble_back`) and `<species>_bubble_front.png` (`bubble_front`). All five share the 512 canvas and the pivot, so they overlay exactly. Draw order in the engine: bubble_back, base, bubble_front, eyes. `gameplay-programmer` owns the layering and the wobble tween; the bubble layers have no outline to keep consistent, so they may be scaled independently of the creature.
- Mock screens export at 1080 × 1920 px.
- The engine scales the sprite by §8; `gameplay-programmer` owns the import settings.
- This round the Board renders the previews (no SVG rasteriser is allowed for `game-artist`); the rasteriser for production export is still to be chosen and must render strokes, path arcs, `transform`, `clipPath` and `display:none`.

## 13. Originality check (2026-12-03; extended for v5)

Method: the creatures were designed from §1–§6 before any search. Afterwards I searched the web (three queries: "sea creature merge game drop puzzle", "drop and merge sea animals watermelon-style", "suika-like ocean merge game whale shark octopus") and compared store descriptions and names of the drop-and-merge sea games found. I did not open or trace any of their artwork; the comparison is on described art, chain and concept (limitation below). The v2 and v3 redraws used the same rules, no references. v5: the eight new creatures and the app icon were drawn from this sheet and the approved silhouette sheet only; afterwards two more searches ("sea creature drop merge game app icon whale shrimp merge ocean animals", "ocean animals merge puzzle game clownfish puffer turtle octopus dolphin shark blue whale chain") were run and the store listings compared (rows marked v5 below).

| Game found (store listing) | Concept | How Tide Merge differs |
|---|---|---|
| Whales are Mammals! (iOS) | watermelon-style drop of sea creatures up to a whale | ours: glass tide-pool frame on sand, chibi species shapes built on a circle collider with a fixed outline/eye/three-tone system; 11-step chain from plankton to blue whale with special pieces (bubble, pearl, jellyfish) |
| OceanMergeBlast (iOS) | launcher/gravity underwater merge, tadpole to whale, device-tilt gravity | ours is a straight one-thumb drop, no tilt; different chain and art rule |
| Squishy Fish Merge (iOS) | physics drop, ends in a giant pufferfish | ours: the puffer is mid-chain (size 5), the top is the blue whale |
| Fish Game – Fish Merge / Melon Fish Game / Merge Rot Fish Drop (iOS) | watermelon-clone drops with fish chains | ours is not a fish-only chain; mixed sea life with one construction system |
| Fish Merge – Under Water (CrazyGames) | tank drop, merge same fish | same genre convention only |
| Ocean Pop: Calypso Collision (web) | physics merge of underwater creatures up to whale shark | different top creature, frame and palette rule |
| Sea Merge (iOS/Android/Windows) | match-and-merge aquarium builder, not a drop game | different genre; shares only the "sea" theme |
| v5: OceanMergeBlast (iOS), listing re-read | 10-species launcher chain described as clownfish → crab → pufferfish → … → whale, with boosts | three of our species names coincide (clownfish, crab, puffer; both lists are just common sea animals), but our chain is 11 steps from plankton to blue whale with shrimp, turtle, octopus, dolphin, shark and whale in between, our pieces are chibi bodies on a circle collider with the fixed eye/outline/three-tone system, and ours is a straight drop, not a launcher |
| v5: Whales are Mammals! (iOS) | drop chain ending in a whale; two whales merge for a bonus and disappear | ours ends in the blue whale (size 11) after a separate whale (size 10); the top merge is a celebration clear, and the pieces are built on our construction system |
| v5: Melon Fish Game, Merge Bubble Blast Whale Games, Ocean Drop, Fishy Shooter (iOS) | watermelon-style fish chains ending in a whale; a bubble-shooter variant; a drop game with PvP | genre convention only; no creature, pose or frame shared |
| v5: Merge Seatopia, Submarine Quest (iOS) | item-merge builders with a sea theme | different genre |
| v5: app icons of the games above (as described in the listings: a whale or fish on water) | a sea creature on a blue background is the common convention for this theme | our icon is our own whale (the exact production sprite, chibi body on the 512 canvas with the three-drop spout and leaf flipper) on our water gradient with the glass-pool bubbles; no text, no character from another game. The Board may pick the shrimp instead (`app_icon_foreground_alt_shrimp.svg`), which no listing found uses as a subject |

Shared with all of them: the genre convention (drop, two equal pieces merge, a size chain of sea animals, a fill line). That convention is free to use. Not shared: no creature, pose, palette, frame or UI was copied or traced; every shape in `art_src/` is drawn from the rules above. The specific identity of Tide Merge is the **tide-pool glass frame on sand**, the **chibi-species-on-a-circle-collider construction** and the **single outline colour across creatures and UI** (now including the monochrome icon set).

Limitation: compared by store descriptions and titles, not by opening screenshots or icon images. Reviewer may spot-check the store pages above.

## 14. Open items

- **PNG export tool** for production: not chosen; the Board renders this round's previews. Candidates: `resvg` CLI or Inkscape, to be registered in the dependency registry with an exact allow rule for `game-artist`. It must also render `mask` (two icons) besides strokes, arcs, `transform`, `clipPath` and `display:none`.
- UI font and HUD language: placeholder sans-serif in the mocks; a `ui-designer` task.
- Special pieces (bubble, pearl, jellyfish): no palette entry yet; add when designed. The special piece "bubble" (floats up) now clashes in name and look with the creature bubble of §2a; `game-designer` renames and restyles it later (Board, 2026-12-03), so it is not drawn here. A "food chain" mechanic (the shark eats a small neighbour, the small piece's bubble pops) is only an idea, not in M1; the bubble layers (§12) suit it.
- **Bubble round (v6), for the Board's render:** (a) fill of round species: plankton, puffer, octopus and (narrowly) the shrimp reach 77–83 % of the radius with their bodies against the asked 85–90 % (§2a); a per-species scale of 0.88–0.89 would raise puffer, octopus and clownfish by 3–4 points at the price of a 4 % thicker outline and larger eyes; the Board decides after the render. (b) App icon: the whale stays without a bubble (`app_icon_foreground.svg`); a bubble version can be made if it reads better at launcher size (Board picks). (c) The creature files' v5.1 header lines (layers list "six layers", overhang "nothing beyond radius 221") are kept as history; the new v6 comment above each `bubble_back` group is the current rule. (d) The mocks wrap each creature in a nested `<use>` of a `<symbol>`; the Board's render and the importer must handle nested symbols (UNVERIFIED, see the hand-off).
- App icon subject: whale (recommended) or shrimp; the Board picks (SOU-109). If the shrimp is chosen, `app_icon_foreground_alt_shrimp.svg` becomes `app_icon_foreground.svg` and `app_icon_legacy.svg` is redrawn with the shrimp (same scale).
- Tilt buttons in Buttons mode are not in the game mock (Motion mode shown); the `tilt_left` / `tilt_right` glyphs exist and the engine places them at the bottom corners with its own translucent plate.
- The whale's upper-left outline node (128,128) has a small tangent break like the one fixed at the lower right in v5 (handles (170,106) and (110,150) differ by 23°); it was not in SOU-109's scope and is left for a later L0 fix if the director wants it.
- Tapered line ends (brief: "tapered where they end") are not possible with SVG strokes; antennae may be redrawn as filled tapered paths if the Board wants it after seeing the render.

## 15. Provenance and version history

All files under `art_src/` in this version: original, hand-authored SVG text by `game-artist` (SOU-108 for shrimp, crab, whale, palette; SOU-109 for the other eight creatures, the icons, the app icon and the v5 mocks), no external image, no image model, no font embedded. Palette and geometry computed in this sheet; every creature header records its measured reach and overhang maxima.

- v1 (2026-12-03): circle bodies with one feature each; sent back by the Board ("hard to tell the sea creatures apart"); director review: whale base contrast 1.6:1.
- v2 (2026-12-03): chubby real shapes on a circle collider, hidden `collider` layer, overhang rule, silhouette sheet, test creatures shrimp / crab / whale, whale and dolphin colours changed, 3:1 contrast rule added. Board: still rough, shapes overlap; director: crab highlight hidden, shrimp antenna over the limit.
- v3 (2026-12-03): three tones (shadow + belly), clean-construction rules, merged shapes, half-weight inner lines, soft segment bands, second catch-light, whale flipper as a leaf fin away from the mouth, shrimp curl opened to a real C, crab highlight and eyes repositioned, silhouettes of clownfish / dolphin / whale / blue whale separated. Director: whale too small for its collider, collider radius defined two ways, shrimp band and gloss under an eye.
- v4 (2026-12-03): one collider radius everywhere (r 200 = outer edge of the outline; overhang limit 221 = 10.5 %); whale body grown to reach the collider (nose 200, bottom 198, diagonals ≥ 189) with the spout crown kept low; crab oval 384 × 264 and longer legs so it touches the collider at the sides and the floor; shrimp down to two segment bands and a shorter gloss arc, both clear of the eyes; whale gloss moved 3 units clear of the eye; mock pieces rest on the floor side by side; the "≥ 90 % in feature-free directions" and "nothing under an eye" rules written down. Director v4: the crab stood 41 px from the whale (the hand-off had used the horizontal component as the centre distance); fixed by moving crab and shrimp so the whale–crab centre distance is 227.0 and the numbers in the mock header and §8 describe the file.
- v4.1 (2026-12-03): approved and merged by the Board (SOU-108, PR #3).
- v5 (2026-12-03, SOU-109): the eight remaining creatures (plankton, clownfish, puffer, turtle, octopus, dolphin, shark, blue whale) as production files under the v4.1 rules, with the turtle's eyes on a big head in front of the shell, the dolphin and blue whale drawn fatter than their proposal silhouettes to meet the fill rule, and recorded reach exceptions in §2; whale lower-right kink smoothed (collinear handles at (386,386), nothing else changed); silhouette sheet and size ladder rebuilt from the real files; game mock rebuilt with the pause button and Next panel icons and seven tangent creatures; 15 monochrome UI icons and the Android adaptive + legacy app icon (whale, shrimp alternative); §11 icon rules, §13 originality rows for the new creatures and the icon. Board: the fill rule had turned the long species into round blobs (the v1 problem); director: request changes.
- v5.1 (2026-12-03, SOU-109): Board rule change written into §2 (one collider r 200 stays; ≥ 90 % reach only for round-bodied species; long-bodied species span the collider along the long axis with nose/tail ≥ 90 %, height about 55–70 % of r, empty space above and below accepted; mock pieces touch by collider). Blue whale, dolphin, clownfish, plankton and octopus rebuilt from the SOU-108 approved silhouettes (blue whale long and slim with a flat head, 140 tall at the head; dolphin slim arch with a 70-unit beak behind the head; clownfish 320 × 232; plankton teardrop; octopus head 344 × 260 with spread tentacles); dolphin and shark pectoral fins moved behind the body with the root inside the fill so no stroke crosses the body outline; clownfish pectoral replaced by a leaf fin like the whale's flipper, clear of the mouth; silhouette sheet, size ladder and game mock rebuilt (puffer flipped so its nose faces the blue whale); per-species reach and height figures in §2.
- v5.2 (2026-12-03, SOU-109): director round on v5.1: clownfish eye pair moved down 10 units (right ring was 0.3 inside the upper-right outline, now 5.4 clear; header figures, `eyes_closed` arcs, §5 and the two mock symbols updated); game mock: the puffer now rests on the right wall and the turtle (not flipped, turned 6°) instead of against the blue whale's flat front, where its lower spike tip touched the outline (0.6 unit); the header and §8 now give the real spike figures. Director v5.2: the new puffer spot put a spike tip into the turtle's front flipper (about 3.4 px of overlap); superseded by the bubble round.
- v6 (2026-12-03, SOU-109): **bubble round**, Board decision "Yes, bubbles". The collider is drawn as a bubble (outer edge r 200, rim 8 wide, white 60 %, fill white 12 %, gloss arc and dot at 10 o'clock) and everything of a creature lies inside it: all 11 creature files carry two new groups `bubble_back` and `bubble_front` and a uniform scale 0.85 on the five creature layers (max reach 220 → 187.0, at least 5 units inside the rim inner edge r 192); new §2a (rules, look, layers, per-species figures, the known deviation of three round species below the 85–90 % fill); §2 overhang, ≥ 90 % reach and long-body rules marked replaced; §4, §5, §7, §9 (eight groups), §10 (creature-only silhouettes at scale 0.85) and §12 (bubble PNGs) updated; `size-ladder.svg` is now one tangent pile of all 11 bubbles and `game-screen.svg` a tangent pile of seven (every contact within 1 px, nothing overlaps, puffer rotation removed); the two non-blocking director notes taken (this history order; the §8 label). The director's v5.2 puffer / turtle item is superseded because spikes and flippers can no longer cross.
