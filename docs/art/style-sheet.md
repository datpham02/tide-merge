# Tide Merge — Style Sheet (v6, with the v7 premium character standard in §16)

**v7 pilot (SOU-115, Board decision 2026-12-03, PROPOSED):** the creatures move to a premium kawaii cartoon look. §16 is the new character standard (outline, eyes, mouth and blush, gradients, highlight and shade, detail limits, personality of all 11). It **replaces the "three flat tones, no gradients" rule for creatures** (§1 and §6 below carry a pointer). The plankton was redrawn first (SOU-115, locked by the Board 2026-12-03); **v7 round 2 (SOU-116, in review): the other ten creatures are redrawn to §16** (per-species notes in §16.11, new line-quality exceptions (d), (e), (f) in §16.2a item 7). All 11 creature files are now v7; the v6 geometry is in git history.

Status: the style (v4.1) is **approved** by the Board (2026-12-03, SOU-108, PR #3) and is the render standard. v5 (SOU-109) adds the eight remaining creatures, the M1 UI icons and the Android app icon under the same rules; v5.1 applies the Board's rule change of 2026-12-03 for long-bodied species (§2). v5.2 is the director's small round on v5.1 (clownfish eyes, puffer placement in the mock). **v6 is the bubble round (Board decision 2026-12-03, "Yes, bubbles"): every creature sits in a visible bubble = its collider, with everything inside it (§2a); the v5.1 overhang, reach and long-body rules are replaced.** The v5.x and v6 additions are in review (`director`, then Board).

Source of truth for the look of every creature, the pool and the HUD. Swatches: `art_src/style/palette.svg`. Creatures: `art_src/creatures/` (all 11). Icons: `art_src/icons/`. Mocks and sheets: `art_src/mockups/`.

## 1. Direction (Board decisions 2026-12-03)

Flat vector, cute, **chubby real shapes** (direction A), **polished** (v2 feedback). Every creature is drawn in its own species body shape, squashed into a chibi proportion so it nearly fills a circle, with **one dark outline**, **three tones** (base, highlight, shadow; a lighter belly where the species has one), **big identical eyes** with two catch-lights, and a thin mouth line. No gradients on creatures, no texture. **(v7, SOU-115: replaced for creatures by §16: smooth gradients, one soft highlight and a light ambient shade; no texture. The v6 creature files other than the plankton still follow this paragraph until their redraw.)**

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
| plankton (v7, SOU-115; v6 was 218 → 185.3, top 84 %) | 220.2 (leaves, round 4; tail 219.1) → 187.2 | 4.8 | body top 156.6 (78 %), sides 153.3 (77 %) |
| shrimp (v7 round 3, SOU-116; v6 was 218) | 219.8 (fan lobe B tip; lobe C 219, antenna 214.6) → 186.8 | 5.2 | body outline 174 at the left (87 %), top 182.1 |
| crab (v7; v6 220) | 216 (leg tips; claws 215.7) → 183.6 | 8.4 | sides 170.0 (85 %) |
| clownfish (v7 round 2; v6 212) | 212 (lower tail tip) → 180.2 | 11.8 | long axis: nose 153.0 + tail 180.2 = 333 = 83 % of the diameter |
| puffer (v7; v6 214) | 212 (spike tips; tail fin 203.2) → 180.2 | 11.8 | ball 156.4 (78 %), spike tips 180.2 |
| turtle (v7 round 2; v6 216) | 216.3 (front flipper ends; nose 210, stub tail 204) → 183.9 | 8.1 | long axis: nose 178.5 + stub tail 173.4 = 352 = 88 % |
| octopus (v7; v6 211) | 214.8 (outer and inner arm tips) → 182.6 | 9.4 | head sides 157.3 (79 %), arm tips 182.6 (91 %) |
| dolphin (v7 round 2; v6 219) | 216.8 (upper fluke tip; lower 215.7) → 184.3 | 7.7 | long axis: beak tip 170.4 + fluke 184.3 = 355 = 89 % |
| shark (v7 round 2; v6 215) | 216 (upper tail tip) → 183.6 | 8.4 | long axis: nose 168.3 + tail 183.6 = 352 = 88 % |
| whale (v7 round 3; v6 218) | 218.8 (upper fluke tip; lower 218, spout drop 217.3, flipper tip 216.6) → 186.0 | 6.0 | nose 170.0 (85 %), bottom 168.3 (84 %), lower-right diagonal 170.4 |
| blue whale (v7 round 2; v6 218) | 213.2 (lower fluke tip; upper 211.7, spout 207.9) → 181.2 | 10.8 | long axis: nose 169.2 + fluke 181.2 = 350 = 88 % |

**Known deviation from the Board's "about 85–90 %" fill for round species:** plankton, puffer and octopus (and, narrowly, the shrimp) have bodies at 77–83 % of the radius, because the one scale is set by their features (the plankton's leaves, tail fin, tentacle tips at 211–218 creature units). A per-species scale of 0.88–0.89 for puffer, octopus and clownfish would raise their bodies by 3–4 points at the price of an outline 4 % thicker and eyes 4 % larger than the rest of the family; not done, the Board decides after the render (§14).

## 3. Species shapes (what makes each one itself)

The body is the species' real shape, chibi-fied: head and body merged into one chubby mass, limbs short and thick, no thin parts under 8 units. One or two signature features per species, never more.

| # | Species | Body mass | Signature features | Status |
|---|---|---|---|---|
| 1 | plankton | round blob with a soft taper toward the tail (v7: 344 × 332, round crown; v6 was a teardrop 344 × 354) | a thin curly tail below (behind; leaves the bottom slightly right of centre, bends right and curls up into a small hook, tapered, round tip, filleted join into the body, outline 8, §16.10), a little two-leaf sprout on the crown (in front; two smooth almond leaves, round ends, planted on the crown line, outward at 40° from vertical; round 4 replaces the round-2/3 curled sprigs; v6 had a wavy tail and two stroke hairs). Identity line: **round blob with a leaf sprout and a curly tail** | **v7 pilot** (SOU-115) |
| 2 | shrimp | fat curled "C" opening to the right: head cap at the top, back down the left, tail cap at the bottom (v7: one closed path of four exact circular arcs, outer r 172, head cap r 80, tail cap r 50, inner r 40 shifted down-right so the body is 162 thick at the head and 102 at the tail) | three-lobe fan tail at the tail cap (v7 round 3: one closed path, three straight radial lobes 22 wide on the cap angles 10 / 50 / 90°, the middle one longest, r 11 tips, exact fillets r 14 into the cap, two notch arcs r 14; the round-2 scalloped fan read as two feet), two antennae swept back over the head (12-cu strokes), two soft segment bands on the back | **v7 round 3 (SOU-116)** |
| 3 | crab | wide flat oval, 384 × 264, touching the collider on both sides | two big pincer claws on top (v7: each four tangent arcs, finger tips r 8, concave notch r 24, opening outward), three short curved legs per side (v7: cubic strokes 38/14, tips curling outward) | **v7 (SOU-116)** |
| 4 | clownfish | plump ellipse 320 × 232 (the approved 272 × 232 stretched along the axis until the nose reaches 90 %) | big rounded dorsal fin (behind; v7: tangent landings on the back and a wide round crown), rounded two-lobe tail (behind; v7 round 2: one closed path, exact fillets r 14 into the body, r 8 tips, an open notch arc r 14 whose painted edge is 12 cu clear of the body), leaf-shaped pectoral fin in front (v7 round 2: a solid almond leaf 64 × 28 at the lower-left belly edge, gradient + inner shade, outline 12, 42 cu below the eyes and 100 from the mouth); two white bands with 10-unit dark edges (colour only, clipped; v7: bowed, wider at mid-height) | **v7 round 2 (SOU-116)** |
| 5 | puffer | ball, circle r 176 | ring of 10 short spikes (every 30°, 90° gap at the tail, behind; v7: convex cubic edges with an exact r 6 round tip, outline 12), small tail fin (behind; v7: soft fan with r 8 round tips and a concave trailing edge), round open mouth with a tongue (v7, §16.4 b) | **v7 (SOU-116)** |
| 6 | turtle | round shell seen from above as the main mass (circle r 172 centred (246,256); v7 round 2 moved it 16 right) with a round head in front of it on the right (v7 round 2: ellipse 168 × 134 at (374,256), own outline, 70 % of the round-1 head that covered half the shell; the eyes on it at scale 0.65; nose reach 210) | four flippers at the diagonals and a stub tail (behind, ellipses, outline 12; occluded parts); five round shell plates in highlight tone (colour only, one pattern mark) | **v7 round 2 (SOU-116)** |
| 7 | octopus | head wider than tall, ellipse 344 × 260 | six thick tentacles hanging and spreading below (behind, v7: cubic strokes, outline stroke 46 under base stroke 22, drawn one by one from the outer pair inwards so each lies in front of its neighbour with its own outline; every tip turns up a little) | **v7 (SOU-116)** |
| 8 | dolphin | slim arched body: one arch from the tail stalk up to a crest over the head, rounded head front, gently convex belly, slim stalk (one smooth cubic path; v7: the chin node made collinear) | long narrow beak (behind the head, emerging from the unbroken head outline; v7: convex edges and an exact r 7 round tip; the mouth line runs inside it), falcate dorsal fin (behind; v7: sweeps back toward the tail, exact fillet arcs r 14 at both landings, r 8 round tip, scooped trailing edge), fluke (behind; v7 round 2: one closed lunate path, exact fillets r 14 into the back and the belly, r 8 tips, scooped inner edges meeting in a notch arc r 14 under the stalk tip), pectoral fin hanging below the belly (behind, ellipse, only the lower half emerges: occlusion); lighter belly. Eyes at scale 0.85 (round 2) | **v7 round 2 (SOU-116)** |
| 9 | shark | wide oval with a rounded-point nose (v7 round 2: the right half is two symmetric cubics, vertical collinear handles of 34 cu at the nose, curvature radius 26 on the fill path, the top and bottom nodes horizontal; snout and belly are one continuous curve each) | tall dorsal fin (behind; v7: exact fillet arcs r 14 at both landings, convex leading edge, r 8 round tip, scooped trailing edge), crescent tail with a bigger upper lobe (behind; v7 round 2: one closed path, exact fillets r 14, r 8 tips, the inner edge one concave arc r 135.5 under the body's round rear), pectoral (behind, ellipse, lower end emerging below the lower-left outline: occlusion); lighter belly, row of three white teeth under the mouth line (colour only; v7: quadratic arches, no corner at the point) | **v7 round 2 (SOU-116)** |
| 10 | whale | big round blob filling the collider (nose, bottom and diagonals), flat crown for the spout, tapering to the tail root at the left (v7: every node collinear; v7 round 2: the lower right is one near-circular quarter arc, rx 186 / ry 184, 7 nodes) | wide two-lobe fluke behind (v7 round 3: one closed path, lobes 24 wide with r 12 tips, 108 cu between the tip centres, standing 34–40 cu beyond the body's left edge, body colour base to light, exact fillets r 14, notch arc r 14 under the body's left edge; the round-2 nubs almost disappeared), leaf-shaped flipper at the lower-left body edge (v7 round 2: solid almond leaf 86 × 34 in front, gradient + inner shade, outline 12, far from the mouth), wide smile, two spout drops r 12 (outline 10); lighter belly with two groove bands | **v7 round 3 (SOU-116)** |
| 11 | blue whale | long, slim, flat-headed: flat top line from the front corner back to mid-body, rounded square front, long back sloping to a slim tail stalk (head 140 tall, stalk 50; unchanged, the flat top is §16.2a exception (e)) | wide fluke (behind; v7 round 2: one closed lunate path, exact fillets r 14, r 8 tips, notch arc r 14 under the stalk tip), small rounded dorsal fin far back (behind; v7 round 2: leans back, tangent landings, crown r 12, path 24 to 51 wide), two-drop spout r 12 over the flat head, long mouth line; lighter belly with one groove band (v7: the second groove is dropped, no room under the mouth). Eyes at scale 0.85 (round 2) | **v7 round 2 (SOU-116)** |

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

Only the **position** of the eye pair changes per species: it sits on the head mass, both eyes on the front face, inside the head's outline and clear of any claw or fin by at least 2 units. **Nothing runs under an eye:** no segment band, groove, gloss or shadow shape comes within 2 units of an eye ring, and no band crosses the gloss. Eye positions of the test creatures: shrimp (190, 150) / (282, 150); crab (214, 240) / (306, 240); whale (286, 210) / (378, 210). v5.1: plankton (210, 220) / (302, 220) (v7: (199, 244) / (313, 244) with the §16.3 eye); clownfish (274, 246) / (366, 246) (v5.2: moved down 10 so the right ring clears the upper-right outline); puffer (214, 226) / (306, 226); turtle (316, 254) / (408, 254) on the head; octopus (210, 222) / (302, 222); dolphin (238, 234) / (330, 234) under the crest; shark (272, 236) / (364, 236); blue whale (270, 252) / (362, 252) under the flat top. Each file header gives the clearance of the eye rings to the body outline and to the nearest fin, band or gloss (all ≥ 2 units; the smallest are the clownfish upper-right outline at 5.4, the blue whale top and the turtle head outline at 4, the dolphin's sloping back at 4.5).

## 6. Three tones: highlight, shadow, belly

**v7 (SOU-115): for creatures this section is replaced by §16.5 and §16.6 (gradient body, soft highlight, ambient shade). It is kept as the record of the v6 creatures that are not yet redrawn, and the tone values (highlight +45 %, shadow × 0.8) stay the inputs of the §16 gradient stops.**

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

`art_src/mockups/silhouettes.svg`: all 11 species as solid `#2B2D42` shapes at one display size, each inside its collider ring (dashed, r 200) and, since v6, the creature limit (dotted, r 190; it replaces the v5.1 overhang limit r 221). **v7 (SOU-116): rebuilt verbatim from the v7 creature files** (plankton round 4 and the ten of SOU-116); the closest pairs stay separated: whale / blue whale (domed blob, leaf flipper, three drops vs long flat-topped body, tiny fin, wide fluke, four drops), dolphin / shark (slim arch, long beak, back-swept fin vs full oval, pointed nose, tall upright fin, crescent tail), puffer / plankton (spiked ball vs blob with sprout and curly tail), turtle / octopus (shell, four flippers, big head vs wide head, six curling arms), shrimp / clownfish (curled C with fan and antennae vs plump oval with dorsal and forked tail). The v6 text below is kept as history. **The sheet stays creature-only, with no bubble: the silhouette test applies to the creature** (Board, 2026-12-03). v6: the shapes are drawn at the production scale 0.85 (each group scale 0.306 = 0.36 × 0.85; the rings are drawn in shape units 235.3 and 223.5 so they keep the v5.1 on-screen size), and every shape is unchanged from v5.1. v5.1: all 11 are the production shapes, copied verbatim from `art_src/creatures/`. Plankton, clownfish, octopus, dolphin and blue whale were rebuilt from the SOU-108 approved proposals and keep their proportions (teardrop taller than wide; plump ellipse; head wider than tall with spread tentacles; slim arch with a long narrow beak; long slim flat-headed body); they differ from the proposals only where the production rules required it (nose/tail reach ≥ 90 % along the long axis, head height sized for the standard eye pair, overhang ≤ 221, the dolphin's beak and the shark's pectoral behind the body). Closest pairs and what separates them as black shapes: **whale / blue whale** (domed blob with a leaf flipper vs long slim body with a flat top line, front corner, tail stalk, wide fluke, far-back fin); **dolphin / shark** (slim arch with long beak, curved fin and slim stalk vs full oval with pointed nose, triangular fin and crescent tail); **puffer / plankton** (spiked ball with a tail fin vs smooth teardrop with a wavy tail and two hairs); **turtle / octopus** (shell with four diagonal flippers and a head bump vs wide head with six tentacles below).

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
- ~~The whale's upper-left outline node (128,128) has a small tangent break like the one fixed at the lower right in v5 (handles (170,106) and (110,150) differ by 23°); it was not in SOU-109's scope and is left for a later L0 fix if the director wants it.~~ Fixed in SOU-116 (v7 whale: every node collinear).
- **v7 round 3 (SOU-116, after the director's round-1 review and the Board's render), for the Board's render:** (a) every tail, fluke and fan is now one closed path with exact fillet arcs r 14 where its outer edges leave the body, r 8 tip arcs and a concave notch arc of r 14 or more; exception (d) is narrowed to real occlusion (§16.2a). Where the body's own tip or round rear sits in the fork (dolphin, blue whale, whale, shark), the notch arc lies under the body's painted edge so no sliver of fill shows; opening the fork would mean shortening the approved body stalks (one more round if the Board wants it). The clownfish fork is open (12 cu clear). (b) The shrimp's eyes are scaled 0.90 (its head cap is 160 cu); the dolphin and blue whale are at 0.85 (Board: the 0.90 rings ran past the slim heads); the turtle's at 0.65 on its 70 % head (the head holds at most 0.69 and the mouth needs the room). (c) The blue whale's mouth is now 26.5 cu below the rings (rule 25 met). (d) The dolphin's dorsal fin sweeps back toward the tail (v6 leaned forward). (e) The ten species' PNGs are exported by the Board (`tools/export_creatures.gd`); the round-1 export is committed with round 2's SVGs only after the Board re-exports; `plankton_*` stay as exported in SOU-115. (f) `art_src/review/SOU-116/all-11-v7.svg` shows all 11 from the exported PNGs at 300 / 120 / 90 / 48 px. (g) The whale's and blue whale's spouts are two drops r 12 (the smaller drops were under the readability limit).
- Tapered line ends (brief: "tapered where they end") are not possible with SVG strokes; antennae may be redrawn as filled tapered paths if the Board wants it after seeing the render.
- **v7 pilot (SOU-115), for the Board's render:** (a) the plankton PNGs are exported by the Board (`tools/export_creatures.gd`); until then the committed PNGs are still the v6 art. The round-1 to round-3 exports in the worktree are superseded by round 4 and are not committed; the Board re-exports the round-4 plankton. (b) The SVG uses linear and radial gradients with `stop-opacity`, `clipPath` and nested `translate` groups; the export tool's rasteriser (Godot's SVG loader) has not been run on them by `game-artist` (UNVERIFIED for `game-artist`). **Closed by the director's review of the Board's export (round 1, 2026-12-03): Godot's SVG loader renders linear and radial gradients, `stop-opacity`, `clipPath` and nested `translate` groups correctly.** (c) The plankton body is 78 % of the bubble radius (leaves 94 %, tail 93 % of the bubble radius): the sprout and the curl need room, the known fill deviation of §2a stays. (d) The 90 px smallest-size check is made from the Board's render, not by `game-artist`.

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
- v7 pilot (2026-12-03, SOU-115, PROPOSED): **premium character standard** (§16) after the Board found the creatures "somewhat rough, basic and inconsistent". Plankton redrawn to it (gradient body, soft highlight, ambient shade, big glossy eyes, blush, round open mouth, curled leaf tail, two leaf hair tips); bubble layers, layer ids and order, the 0.85 scale and the collider unchanged. Reference images supplied by the Board (`art_src/review/SOU-115/board-creature-ref-a.png`, `-b.png`) were used for rendering quality only, nothing traced or copied. No image model. The other ten creatures are not touched and follow in a separate Task after the Board approves the pilot in game.
- v7 pilot round 2 (2026-12-03, SOU-115, director review round 1): (1) the eye is enlarged to the big-iris construction (white inner r 40, iris r 30 = 75 % of the white, catch-lights r 9 and r 5, lid shine rx 19 ry 11; §16.2 exception 4, §16.3, §16.10); (2) the leaf hair tips, which read as cat ears, are redrawn as two slim curled sprigs (§16.10, §3); (3) the blush on green bodies is `#FFA3BC` at 85 % (§16.4) because `#FF7E9D` mixed to a muddy salmon-brown; (4) the Board's decision "keep dolphin, blue whale" is written into §16.9 rows 8 and 11 and the ref-b swordfish and tuna-like fish are explicitly not used. The mouth moved 7 cu down to keep 25 cu from the larger eye ring.
- v7 pilot round 3 (2026-12-03, SOU-115, director review round 2 and the Board's render of round 2): (1) the plankton tail, still a straight-sided wedge with a pointed end, is redrawn as a soft jelly drop with a curl, a round end and a filleted join (§16.10); (2) the Board's line-quality rule is written into the standard as §16.2a (no straight segments in organic outlines, tip radius at least 6 cu on the fill path, fillets of about 8–12 cu, no V-notches, round joins and caps, a self-check per appendage path, exceptions listed); the §16.2 readability exception 1 and the shark's "130° nose corner" in §3 row 9 are changed to match; (3) the hair sprig tips, which were cusps only rounded by the stroke join, now have real round ends (radius 6.28 on the fill path), with the sprigs' length, curl, width and silhouette kept; the sprig reach is now 222.5 cu = 189.1 final (2.9 inside the rim, was 3.5).
- v7 pilot round 4 (2026-12-03, SOU-115, Board feedback on round 3, "this is what a tail looks like"): (1) the jelly-drop tail, which read as a blob and not as a tail, is replaced by a thin tapered curly tail that curls into a small hook (outline 8, 230° of turn, filleted join; §16.10, new §16.2 weight row and exception 5); (2) the two curled sprigs are replaced by a two-leaf sprout, two small almond leaves with round ends drawn in front of the crown (§16.10, §16.2a exception (c)); (3) §3 row 1 and the §16.9 plankton line read "round blob with a leaf sprout and a curly tail"; (4) reach is now leaves 220.2 cu = 187.2 final (4.8 inside the rim), tail 219.1 = 186.2. Body, eyes, blush, mouth, gradients, bubble layers and the §16.2a line-quality rules are unchanged. The 3/4 turn the Board named does not fit under the body at the standard weight; §16.10 gives the reason and the options.

- v7 round 2 (2026-12-03, SOU-116, PROPOSED): **the other ten creatures redrawn to §16** in two batches (A: shrimp, crab, clownfish, puffer, turtle; B: octopus, dolphin, shark, whale, blue whale): gradient bodies with shade and one soft highlight, the §16.3 eye on every species (scale 0.90 on shrimp, dolphin, blue whale), §16.4 mouths and blush per the §16.9 table, outline 16 / 12 / 10; organic outlines rebuilt as smooth cubics and exact circular arcs (shrimp four-arc C, crab arc-built pincers, puffer round-tipped spikes and soft tail fin, dolphin round-tipped beak and filleted falcate fin, shark rounded nose and filleted fin, turtle bigger head, octopus curling arms, whale collinear nodes); new §16.2a exceptions (d) behind-the-body convex parts and stroke-built limbs, (e) the blue whale's flat top, (f) puffer spikes; §3 rows 2–11, §2a reach table, §14 and the new §16.11 per-species notes; `silhouettes.svg` rebuilt from the v7 files. Bubble layers, ids, order, scale and collider unchanged; plankton untouched.
- v7 round 3 (2026-12-04, SOU-116, director review round 1 and the Board's render of round 2, PROPOSED): (1) tails, flukes and the shrimp fan rebuilt as **one closed path each** (exact fillet arcs r 14 at the outer edges, r 8 tip arcs, concave notch arcs r 14 or more; the lunate flukes and the shark tail have scooped inner edges); §16.2a exception (d) narrowed to real occlusion; (2) dolphin and blue whale eyes at 0.85, set inside the heads with 7.7 to 11.6 cu to spare (Board); (3) whale: lower right one exact quarter circle, pectoral a solid leaf at the lower-left edge with a gradient and inner shade (outline 12), spout two drops r 12 (Board, director 4-5); (4) clownfish pectoral a solid leaf at the belly edge, lower and further back (Board); (5) turtle head 70 % (168 × 134), shell 16 cu forward, eyes 0.65 on the head (Board); (6) shark body right half rebuilt as two symmetric cubics with a rounded nose r 26, top node collinear (Board, director 2); (7) blue whale dorsal fin widened to a rounded fin leaning back (crown r 12, painted 12 or more), spout two drops r 12 (director 3); shark self-check corrected; §3, §2a, §14 and §16.11 updated; `silhouettes.svg` rebuilt. Director round 2: approved; the Board's render accepted nine species.
- v7 round 4 (2026-12-04, SOU-116, Board "one more small pass", PROPOSED): only two files change: (1) the shrimp fan is three clear radial lobes 22 wide (r 11 tips, the middle lobe longest, notch arcs r 14, fillets r 14), reach 219.8; (2) the whale fluke is a wide two-lobe fluke (lobes 24 wide, r 12 tips, 108 cu between the tip centres, 34–40 cu beyond the body, body colour base to light), reach 218.8. Director text fixes: §16.7 item 3 lists the approved eye scales 0.90 / 0.85 / 0.65; the whale's lower right is described as a near-circular quarter arc (rx 186, ry 184), not an exact circle. The round-2 PNGs of the nine accepted species are committed; shrimp and whale PNGs follow the Board's re-export.

## 16. v7 premium character standard (SOU-115, pilot; PROPOSED until the Board approves the plankton in the running game)

Board direction (2026-12-03): a premium kawaii 2D cartoon look, like professionally illustrated characters in a polished casual mobile game: soft, rounded, organic shapes, expressive eyes, a consistent dark navy outline and soft volume shading. The Board's two AI-made concept images (`art_src/review/SOU-115/board-creature-ref-a.png` and `-b.png`) are **rendering-quality references only**; no design in them is traced or copied. What is taken from them: rounder and softer bodies; big glossy eyes (large dark iris, two highlights, a soft lower-lid shine); soft blush; smooth gradient body shading, light top-left and deeper bottom-right, one soft highlight and a gentle ambient shade; a clean dark-navy outline of even weight; small personality cues in the expression. Everything is still hand-made vector SVG, no image model.

### 16.1 What stays and what changes

| Stays (unchanged) | Changes (replaces) |
|---|---|
| Bubble = collider: circle r 200 on the 512 canvas, everything of the creature inside the rim (limit r 190 final, §2a); bubble look and layers as approved | "Three flat tones, no gradients" (§1, §6): creatures use **smooth linear and radial gradients** for volume, one soft highlight and a light ambient shade (§16.5, §16.6) |
| Eight layers in this order: `bubble_back`, `details_back`, `body`, `details`, `bubble_front`, `eyes_open`, `eyes_closed`, hidden `collider`; the five exported PNG names; 512 canvas; scale 0.85 on the five creature layers; pivot (256, 256); facing right | Eye construction (§16.3, replaces §5 for creatures), mouth and blush (§16.4), outline weights for small parts and inner lines (§16.2) |
| Species shapes and what makes each one itself (§3), the silhouette test (§10), palette base colours (§7), size ratios (§8), blink by layer swap (§9, §12) | Avoid: plastic-like hard gloss and heavy reflections. No opaque white highlight shape, no specular streak, no rim-light band, no cast shadow outside the body |

**Units.** All figures below are **creature units (cu)**, the source coordinates of a creature file; the layers are drawn at scale 0.85, so final = 0.85 × cu on the 512 canvas. At the smallest in-game size (about 90 px across, bubble included, i.e. 0.225 px per final unit) **1 cu is 0.19 px**: the 16 cu outline is about 3.1 px, 12 cu about 2.3 px, 10 cu about 1.9 px.

### 16.2 Outline and line weights

Colour `#2B2D42` on every outline and line, `stroke-linejoin="round"`, `stroke-linecap="round"` (line quality rules in §16.2a), the stroke centred on the path, the outline stroke drawn **last** in its group with `fill="none"` (no fill can cross it). The outline never carries a gradient or opacity.

| Element | Weight (cu) | Final | Notes |
|---|---|---|---|
| Main outline: body mass and big parts (head, shell, big claws, flipper) | **16** | 13.6 (3.4 % of the 400-unit collider) | unchanged from v6; 4 % rule of §4 stays |
| Small parts with their own closed outline: leaves, sprigs, tails, fins and flukes narrower than about 60 cu, spikes, antennae | **12** | 10.2 | one weight step below the body so small parts stay open; a small part is its own closed shape behind the body (`details_back`) or in front with its own outline, as in §4 |
| Thin curling parts (the plankton's tail, round 4) | **8** | 6.8 | half of the main weight: the v6 rule "thin limbs carry half outline weight" (§4). The path is at least 17 cu wide so the fill stays at least 9 cu (path width minus the 8 stroke). Used only where a 12 outline leaves no room for a readable curl |
| Eye ring | **10** | 8.5 | drawn last in each eye |
| Inner detail lines (mouth line, grooves, soft bands that are drawn as lines) | **10** | 8.5 | |
| Closed-eye arcs | **12** | 10.2 | same weight as small parts so a blink does not look weaker than the open eye |

### 16.2a Line quality (Board rule, 2026-12-03; applies to all 11 species)

The Board found the first plankton "stiff, like straight lines joined together". These rules replace any straight run or cusp in the creature artwork.

1. **No straight segments in organic outlines.** Every body, fin, tail, tuft, claw and tentacle outline is made of smooth cubic Béziers with **collinear handles at every node** (tangent-continuous). Straight lines are allowed only where the species really has one, and even then the ends are rounded.
2. **No sharp apexes.** The minimum **tip radius is about 6 cu, measured on the fill path**, not produced by the stroke join. (The `round` join makes a cusp look round only by luck of the 12-wide stroke; the path itself must have the round end.) A tail, fin or leaf that needs more softness uses a larger tip radius (the plankton's leaf ends: 6.75; its curly tail ends in a round cap of radius 7 on the fill path; the round-3 jelly drop used 16 to 23).
3. **Fillets, never V-notches.** A part joins the body with a concave fillet of about **8–12 cu painted** (the stroke eats 6 of the path radius, so draw the path arc at 14 for an 8 painted edge), starting where the part's outer edge leaves the body outline tangentially. Draw the fillet as exact circular arcs (handle length 4/3·tan(θ/4)·R) so the numbers are checkable.
4. **Convex below the join.** Below the fillet both sides of a tail or fin are convex; no near-straight run longer than about **12 cu**.
5. `stroke-linejoin` and `stroke-linecap` are `round` everywhere.
6. **Self-check before hand-off:** list each appendage path with its node count and, per node, "collinear: yes" or the documented exception, plus the tip radius and the fillet radius. See the plankton table in §16.10.
7. **Allowed exceptions, all of them (three):** (a) the **closing edge `Z` and the root segments hidden under the body** (nothing of them is visible in the render; their stroke stays inside the body outline), and their end nodes, which are corners; (b) **the shark's tooth edges** (rounded ends still apply); (c) **leaves drawn in front of the body** (the plankton's sprout, round 4): each leaf is a complete closed shape with its own outline sitting on the crown line, so the small notch where a leaf outline meets the body outline is covered by the two outlines and is not filleted. A part behind the body would need a fillet of path radius 14 and a stem before it leaves the outline, about 30 cu, and the crown has only about 39 cu to the creature limit. A species with more room draws such a part behind the body with a fillet, as the plankton's tail does. **Added by SOU-116 (PROPOSED; (d) narrowed by the director's round-1 review):** (d) **occlusion only: one object in front of another.** A complete closed smooth shape (ellipse or arc-built path) that is a separate object partly hidden by the body, or a limb hanging under it: turtle flippers and stub tail under the shell, crab legs, octopus arms, the dolphin's and shark's pectoral fins under the belly, the turtle's head in front of the shell. Its root lies at least 6 cu inside the body outline and its outline meets the body outline where it emerges; the painted corner is the concave meeting of two round-joined outlines (16 + 12), not a cusp; **stroke-built limbs** (crab legs, octopus arms: outline stroke under a base stroke, round caps) are the same case. **Not covered: tails, flukes and fans.** They grow out of the body and are drawn as **one closed path** each: lobe tips with a radius of at least 6 cu on the fill path (the ten use r 8 arcs); each fork notch an exact concave arc of path r 14 or more (8 or more painted); where each outer edge leaves the body, an exact fillet arc r 14 or a tangent landing; hidden roots at least 6 cu inside the outline. The inner edges of a lunate fluke or crescent tail may be scooped (concave) all the way into the notch (dolphin, blue whale, whale, shark); the clownfish tail and the shrimp fan use convex lobes. Where the body's own tip sits in the fork, the notch arc lies under the body's painted edge so that no sliver of fill under 9 cu shows. Fins that leave the body along its top (clownfish dorsal, blue whale dorsal) use a **tangent landing** (the landing node sits on the outline and its visible handle lies along the body tangent); the dolphin and shark dorsal fins use **exact fillet arcs r 14** (painted 8) at both landings. (e) **the blue whale's flat top line** (a straight cubic segment, handles on the line): the species truly has it (s3 row 11); both ends are rounded by cubics. (f) **puffer spikes**: convex cubic edges with an exact r 6 tip arc (named by the Board). Per-species lists in §16.11.

Hidden parts of a path stay hidden with their stroke too: a part's root and closing edge run at least 6 cu inside the body outline's outer edge, or the stroke leaves a dark ledge under the outline (the plankton tail's root nodes sit 20 cu inside).

**Readability limit (still part of §16.2; its exceptions are cited as "§16.2 exception N").** No line, shape width or gap under **8 units on the 512 canvas = 9.4 cu (use 9 cu as the working figure; the 8 final units are the rule)**. That covers outline gaps between two parts, the white of the eye, the space between blush, mouth and eye ring, stripes, plates and grooves. A feature that cannot meet it is dropped, not drawn thinner. Exceptions, all of them small and listed here so they are not argued per species: (1) a tail, fin, sprig or leaf **tip** may taper toward its end over its last quarter or so, but it ends in a round tip of at least 6 cu radius on the fill path (§16.2a); the width of the fill falls below the stroke there, so the end paints as an outline-coloured round tip; (2) **inside the iris** the two catch-lights may be 6 cu from each other and from the iris edge (the eye is the one place where the face needs it; the standard eye keeps 9.4 and 11); (3) soft gradient fades (blush, highlight, lid shine, shade) have no hard edge and are not counted; (4) **the white of the eye around the iris** may be as thin as **8.6 cu (7.3 final)** at its thinnest (the standard eye: white inner r 40, iris r 30 at (+1, +1)); this is what makes the iris large and dark, the main premium-eye cue, and it applies to the eye only; (5) **the thin curly tail** (the plankton, round 4) tapers over its whole length, as the Board asked for a thin tapered tail: path width 24 cu at the body, 14 at the tip, so the fill is 16 cu wide at the body, 9 cu where the curl rises on the right side and 6 cu over the last tip arc (the 8-weight outline of §16.2 is what makes this readable).

### 16.3 Eye construction (identical on all 11 species; replaces §5 for creatures)

Geometry relative to the eye centre, in cu. Each eye is drawn in its own `translate(cx cy)` group so the same numbers are reused. Open-eye parts in this draw order:

| # | Part | Geometry and paint |
|---|---|---|
| 1 | Eye white (sclera) | circle r 45 (the ring's centre line), fill vertical linear gradient `#FFFFFF` (top) to `#DCEBFF` (bottom) |
| 2 | Iris | circle **r 30** at **(+1, +1)**, fill vertical linear gradient `#2B2D42` from 0 to 55 %, then to `#414C94` at 100 %. The iris diameter is **at least 75 %** of the white's inner diameter (60 of 80). The iris offset looks slightly right and down (the creature faces right). The white that remains around the iris is 40 − 30 − 1.4 = **8.6 cu (7.3 final)** at the thinnest: the eye exception 4 of §16.2 |
| 3 | Lid shine (lower-lid shine) | ellipse rx 19, ry 11, centre at the iris bottom (+1, +29), clipped to the iris circle (centre (+1, +1), r 30); radial gradient `#9FB4FF` at 70 % in the centre fading to 0 at the edge. Soft, never a hard crescent |
| 4 | Catch-light A (big) | circle **r 9**, `#FFFFFF`, at **(−6, −6)**: the light comes from the upper left. 11.1 cu from the iris edge |
| 5 | Catch-light B (small) | circle **r 5**, `#FFFFFF`, at **(+12, +9)**, opposite A across the iris centre. 11.4 cu from the iris edge, 9.4 cu from A |
| 6 | Eye ring | circle r 45, `fill="none"`, stroke `#2B2D42` width 10 (so the white's inner radius is 40 and the outer radius 50: **100 across, 85 final**) |

Placement, per species: both eyes on the head's front face, **centres 114 cu apart** on a round blob (plankton at (199, 244) and (313, 244); the gap between the two rings is 14 cu, the pair is 62 % of the body width); the rings stay at least 2 cu inside the head outline and clear of any fin, claw, band or highlight core by at least 2 cu, and nothing runs under an eye (v6 rule kept). **Slim heads** (dolphin, blue whale) may scale the **whole** eye by 0.90 (ring 90 across) when the head is lower than about 150 cu; both eyes get the same scale, geometry otherwise identical, and the file header records it. The turtle keeps the eyes on its head.

**Eyes closed** (the blink): one arc per eye, `M cx−36 cy+8 q 36 −32 72 0`, stroke `#2B2D42` 12, round caps, no fill. Same eye centres as the open eyes. Blush and mouth live in `details`, so they stay while the eyes blink.

### 16.4 Mouth and blush

- **Mouth.** One mouth per creature, centred under the eyes, at least 25 cu from an eye ring and never touching a fin, claw or tooth row except the shark's. Three allowed forms: (a) **line**: 10 cu stroke, round caps, 24–40 cu wide, a gentle curve; (b) **open round**: an ellipse filled `#2B2D42`, at least 22 × 26 cu, with a tongue `#FF8FA3` ellipse clipped to the mouth shape, filling the lower third (the plankton and the puffer); (c) **wide smile** on big species: a line of up to 64 cu with the corners turned up. No teeth except the shark's three white triangles.
- **Blush.** Two soft ellipses, rx 26, ry 15, centred **47 cu outward from each eye centre and 62 cu below it**, radial gradient from the centre opacity (75 % by default, 85 % on green bodies, see the colour rule) to 0 at the edge. Colour `#FF7E9D`; on warm bodies (shrimp, crab, clownfish, puffer) use `#E8456F` so it still shows; on the cool blues (whale, blue whale, dolphin) use `#FF9DB5`. **On green bodies (plankton, turtle) use `#FFA3BC` at 85 % centre opacity**: `#FF7E9D` at 75 % mixes with green to about (230, 152, 143) and goes browner as it fades (a muddy salmon), while the lighter, cooler `#FFA3BC` stays pink. Because that colour needs the 85 %, the 50–85 % range below applies to the other bodies; the turtle's personality cue (§16.9) is carried by the mouth and the iris instead. The blush stays at least 2 cu from the eye ring, the mouth and the outline (plankton, with the 100 cu eye: 8.9 to the ring, 67 to the mouth, 22 to the outline). Every species has blush; its strength is a personality cue (§16.9) and is changed only through the centre opacity (50–85 %).

### 16.5 Colour and gradient (stop values for all 11 species)

Inputs are the §7 palette, so no species changes colour. Derived tones: **light** = base mixed 30 % toward white; **deep** = the §7 shadow (base × 0.8); **ao** = base × 0.7 (the ambient-shade colour). The §7 highlight (+45 %) is kept for belly and pattern shapes.

**Body gradient.** `linearGradient` in object-bounding-box units from (0.18, 0.08) to (0.82, 0.95), stops: **0 = light, 0.42 = base, 1 = deep**. Base stays the dominant colour (the identity colour and the 3:1 contrast rule of §7 are measured on base). Big parts in front of the body (flipper, claw, head) use the same gradient on their own box. **Parts behind the body** (tail, fluke, back fins, spikes at the back) use a vertical gradient `deep` at the root to `base` at the tip, which reads as the body's shade falling on them. **Belly or pale areas** use a vertical gradient from the §7 highlight (+45 %, top) to light (bottom) and have no outline.

| # | Species | light (+30 % white) | base | deep (× 0.8) | ao (× 0.7) |
|---|---|---|---|---|---|
| 1 | plankton | `#B9ED93` | `#9BE564` | `#7CB750` | `#6DA046` |
| 2 | shrimp | `#FFAD9D` | `#FF8A73` | `#CC6E5C` | `#B36151` |
| 3 | crab | `#F58775` | `#F0533A` | `#C0422E` | `#A83A29` |
| 4 | clownfish | `#FFBC60` | `#FF9F1C` | `#CC7F16` | `#B36F14` |
| 5 | puffer | `#FFE079` | `#FFD23F` | `#CCA832` | `#B3932C` |
| 6 | turtle | `#82CF98` | `#4CBB6C` | `#3D9656` | `#35834C` |
| 7 | octopus | `#B98EED` | `#9B5DE5` | `#7C4AB7` | `#6D41A0` |
| 8 | dolphin | `#AAD6F5` | `#86C5F0` | `#6B9EC0` | `#5E8AA8` |
| 9 | shark | `#B0B8C7` | `#8E9AAF` | `#717B8C` | `#636C7B` |
| 10 | whale | `#93A0E4` | `#6577D8` | `#515FAD` | `#475397` |
| 11 | blue whale | `#62ACED` | `#1E88E5` | `#186DB7` | `#155FA0` |

(Computed by hand from the §7 values, rounded to the nearest channel value, ± 1. Pupil, outline and eye gradients are the same on every species.)

### 16.6 Highlight and ambient shade

- **One soft highlight per creature.** An ellipse in the body's upper-left, **centre at 30 % across and 24 % down the body's bounding box**, **rx = 16 % of the body width, ry = 9 % of the body height**, rotated −35° (or turned to follow the surface where the body curves differently), clipped to the body (so it never crosses the outline). Fill: a radial gradient of `#FFFFFF`, **80 % at the centre, 40 % at 55 % of the radius, 0 at the edge**. No hard edge, no second highlight, no streak. Where the upper-left is occupied by a feature (crab claws, the turtle's plates), the highlight moves to the nearest free spot on the body at the same size and angle. The visible core (to 55 % of the radius) stays at least 2 cu from any eye ring.
- **Ambient shade (soft ambient occlusion).** A rectangle the size of the body's bounding box, clipped to the body, filled with a radial gradient of the species **ao** colour, centre (0.35, 0.30) and radius 0.87 of the box (object-bounding-box units), stops **0 at 0 %, 0 at 50 %, 55 % opacity at 100 %**. It is clear near the light and deepens toward the lower-right edge. It is the only shadow: no cast shadow, no drop shadow, because everything lies inside the bubble. Order inside `body`: gradient fill, shade, highlight, outline last.
- **No plastic gloss.** The bubble's own gloss arc (§2a) is the only crisp shine on a piece; creatures have none. The eye's catch-lights are the only opaque white shapes inside a creature (plus the species' own white marks: clownfish bands, shark teeth, whale spout).

### 16.7 Detail limits (so every creature reads at 90 px and at 48 px)

1. Per creature: the body mass, at most **two signature features** (§3), the face (eyes, mouth, blush) and at most **three interior marks** (belly, bands, plates, grooves). More is dropped.
2. Every mark, band, groove and gap is **at least 9 cu** wide (the 8-unit rule of §16.2); spacing between marks is at least 9 cu too. Pattern marks are tone shapes without an outline, or lines of 10 cu.
3. Face sizes are fixed by §16.3 and §16.4; the eye is never shrunk below the standard to make room (move or drop the other detail), except the scales the Board approved for a head that cannot hold the standard pair: 0.90 (shrimp head cap), 0.85 (dolphin and blue whale slim heads, Board 2026-12-04), 0.65 (the turtle's head, 168 × 134, Board 2026-12-04). Both eyes of a species get the same scale and the file header records it.
4. Size tests, from the Board's render: at **90 px** the species is recognisable from silhouette and colour, the eyes read as two big dark eyes with a light, and the outline is even; at **48 px** the silhouette and the colour still identify it. The 64 px species test of §1 stays.
5. Gradients stay inside the species colour family: the light and deep ends are only the §16.5 tones. No hue shifts, no extra colours (the eye, blush and tongue colours are the only additions).

### 16.8 Source-file rules (so the export and the engine keep working)

- Layer groups, ids, order and the five PNG layers as in §9 and §12. The export tool finds each group by the literal text `<g id="name"`, so the ids are written exactly so, and `eyes_closed` and `collider` keep `style="display:none"`.
- Gradients, clip paths and soft shapes live in `<defs>` with ids prefixed by the species (`plankton_body_grad`, `plankton_ao`, ...). Allowed: `linearGradient`, `radialGradient` (object-bounding-box units), `stop-opacity`, `clipPath`, group transforms, `translate` groups. **Not allowed:** filters, blur, masks, patterns, embedded images, `use` for creature parts, text. Reason: the export is Godot's SVG loader; each of these has not been checked there.
- The header comment of each file lists: the layers, the measured maximum reach (outline and round caps included, in cu and final, with the gap to the rim inner edge r 192; at least 2 final units), the eye scale and positions, the blush and mouth form, and the provenance (original, hand-authored, no image model).

### 16.9 Personality notes (one line per species; all 11 drawn: plankton SOU-115, the other ten SOU-116, see §16.11)

| # | Species | Personality | Face cue (mouth form, blush strength) |
|---|---|---|---|
| 1 | plankton | curious, wide-eyed, a little startled by everything; a little seed with a **leaf sprout** on its head and a **curly tail** | small open round mouth with a tongue; blush `#FFA3BC` at 85 % (green-body colour, §16.4). **Pilot, drawn** |
| 2 | shrimp | cheerful and eager, always up for it | small happy line mouth turned up at both ends; blush 70 % |
| 3 | crab | plucky and proud, a little show-off | wide cheeky grin (line, corners up); blush 60 % (deep tone); claws raised |
| 4 | clownfish | playful and cheeky | small smile with one corner higher than the other; blush 70 % |
| 5 | puffer | easily surprised, round with feeling | the round open mouth (as the plankton, smaller) in the highlight tone; blush 85 % |
| 6 | turtle | calm and gentle, takes its time | soft closed smile; calm look from the smile (the iris keeps the standard offset); blush `#FFA3BC` at 85 % (green-body colour, §16.4) |
| 7 | octopus | clever and dreamy | small smile; blush 80 %; the tentacle tips curl up a little |
| 8 | dolphin | friendly and bright | smile line running along the beak; blush 55 %; clear catch-lights. **Keeps its long beak (approved silhouette)** |
| 9 | shark | confident and friendly, never menacing | wide smile with the three white teeth; blush 50 %; the eyes keep the big round catch-lights so it stays cute |
| 10 | whale | the warm, gentle giant | broad calm smile (wide form); blush 65 % |
| 11 | blue whale | serene and wise, the end of the chain | long gentle mouth line; blush 45 %; calm look from the mouth line (the iris keeps the standard offset). **Keeps its long slim flat-headed body (approved silhouette)** |

Board decision 2026-12-03 ("Keep dolphin, blue whale"): the species chain stays as it is, size 8 is the dolphin and size 11 is the blue whale. The swordfish and the tuna-like fish that appear in those slots in the Board's reference `board-creature-ref-b.png` are **not used**; that image is a rendering-quality reference only. With the large iris the white around it is already at its 8.6 cu minimum (§16.2 exception 4), so no species moves the iris offset: every creature keeps (+1, +1) and the gaze is carried by the mouth and the lids.

### 16.10 The plankton as the worked example (v7 pilot, `art_src/creatures/plankton.svg`)

Body 344 × 332 cu (x 84–428, y 80–412), round crown with a soft taper toward the tail; a thin curly tail as one closed shape behind the body (outline 8) and a two-leaf sprout in front of the crown (two closed leaves, outline 12); body gradient, shade and highlight as §16.5 and §16.6 with the plankton row of the table; eyes at (199, 244) and (313, 244) with the §16.3 big-iris eye (ring 100 cu across, iris 60 cu); blush `#FFA3BC` 85 % at (152, 306) and (360, 306); mouth at (256, 316), 22 × 26.

**The sprout (round 4, two leaves; it replaces the round-2 and round-3 curled sprigs).** The Board asked for "a little two-leaf sprout, like a seedling": two small rounded almond leaves on a very short stem, with the same outline and a body-colour or slightly brighter green. Rules the next species follow when they carry a leaf or sprout:
- **Two closed leaves, mirrored about x = 256**, each one closed shape of 4 cubic nodes (base B, widest point M1, tip T, other side M2), drawn **in front of the body in `details`**, planted on the crown line. Base ends at (250, 88) and (262, 88); they touch, so the two outlines fuse into the very short stem.
- **Shape.** Length 54 along the axis, axis **40° from vertical**, outward; widest point 27 from the base, half width 13.5 (path width 27, **15 cu of visible fill**). Both ends are quarter ellipses with semi axes 27 and 13.5, so both ends have a radius of 13.5² / 27 = **6.75 on the fill path** (rule: at least 6). Local geometry (x along the axis, y across): B (0, 0), M1 (27, 13.5), T (54, 0), M2 (27, −13.5); handles 0.5523 × the semi axis along the tangent, collinear at every node. A rounded almond, not a pointed leaf and not an ear.
- **Paint.** Gradient `plankton_leaf_grad`: base `#9BE564` at the base to light `#B9ED93` at the tip (both from the species ramp), outline 12, round joins.
- **Left leaf:** `M 250 88 C 255.71 83.21, 252.57 70.06, 242.99 58.64 C 233.4 47.22, 220.99 41.84, 215.29 46.64 C 209.58 51.43, 212.72 64.57, 222.3 75.99 C 231.89 87.42, 244.29 92.79, 250 88 Z`. **Right leaf:** the mirror about x = 256 (`M 262 88 C 256.29 83.21, 259.43 70.06, 269.01 58.64 …`).
- **Why in front.** A leaf behind the body leaves the outline through a fillet (path radius 14) and a stem, about 30 cu, before it can open; the crown has only 39.5 cu to the creature limit (r 223.5 − 184), so no leaf of readable size fits. In front, the leaf's lower part lies on the head (inside the silhouette, free of the reach limit) and only about 33 cu of it rises above the outline. This is the §16.2a exception (c).

**The tail (thin curl, round 4; it replaces the round-3 jelly drop).** The Board: "this is what a tail looks like", pointing at the reference plankton: a thin tapered tail that leaves the bottom slightly off-centre, curves to one side and curls into a small hook, like a tadpole's or a pig's tail; wider at the body, tapering to a rounded tip, roughly the width of one eye. One closed path, 15 nodes, outline 8, in `plankton.svg` (`details_back`). The recipe the next species reuse for a tail:
- **Centre line.** A tapering spiral made of circular arcs, tangent-continuous (heading in degrees, y down, the curl turns counter-clockwise on screen): start (267.4, 397.7) heading 115°; arc R 100 to (258, 440) at 90° (down); arc R 20 to (278, 460) at 0° (right, the bottom of the bend); arc R 18 to (296, 442) at −90° (up, the right side); arc R 15 to (294.6, 435.7) at −115° (the tip turns inward); then a round cap. Total turn **230°**.
- **Taper.** Path half width 12, 11, 10, 8.5, 7 at those five points (path width 24 at the body, 14 at the tip); the fill is 16 cu wide at the body, 9 at the right side and 6 at the tip (§16.2 exception 5). Edges are offset arcs of radius R ± half width, handles of length 4/3 · tan(Δ/4) · R_edge along the centre-line tangent, collinear at every visible node. The tip is a half circle of radius 7 on the fill path (two quarter arcs, handle 3.87).
- **Fillets to the body** (path radius 13, painted 9, by §16.2a item 3): on the left the edge leaves the body outline tangentially (heading 10.7°) at S0L (236.59, 414.22) and turns 85.3° into the stem at E_L (247.11, 428.35); on the right the stem edge turns 65.3° at E_R (271.35, 422.4) into the outline and ends at S0R (281.12, 412.36), heading −13.2°. The painted fillet edge is flush with the body's painted outer edge at both ends.
- **Hidden root.** Two connector curves run up inside the body from S0L and S0R to the corner nodes (212, 394) and (300, 394), 20 cu inside the outline (the hidden strokes stay inside the body's painted edge, checked at the quarter points: 2 to 6 cu to spare); the closing edge `Z` between them is the only straight segment and lies under the body (exception (a)).
- **Size and room.** The curl is 65 cu wide and 55 cu tall painted (x 243 to 308.5, y 419 to 474), inside the 55-cu slot between the body's outer edge (y 420 at the axis) and the creature limit. Gaps, painted: between the stem and the rising side 10.5, tip to stem 10.2, tip to the body outline 10.4 (rule: at least 9).
- **Why 8 and 230°, not 12 and 3/4 turn.** The Board asked for about 3/4 to a full turn. At the standard small-part weight 12 a band is 25 to 33 cu painted, and a curl needs a band, a 9-cu gap and a second band inside a 55-cu slot, so a closed 3/4 turn does not fit under the body without the tip touching the outline. At the half weight 8 (the "thin limbs" rule) and 230° the hook fits with gaps of 10 cu, and it is still a curl, not a J: the tip points back toward the body. If the Board wants more turn, the cost is a thinner outline (6) or a tip tucked behind the body outline. Gradient `plankton_tail_grad` (deep at the root, base at the tip).

**Self-check table (§16.2a item 6), hand-computed from the control points:**

| Path | Nodes | Per node | Tip radius (fill path) | Fillet radius |
|---|---|---|---|---|
| Tail | 15: root L (212, 394), S0L (236.59, 414.22), E_L (247.11, 428.35), R1 (247, 440), R2 (278, 470), R3 (304.5, 442), R4 (300.93, 432.7), cap T (291.63, 429.32), L4 (288.25, 438.62), L3 (287.5, 442), L2 (278, 450), L1 (269, 440), E_R (271.35, 422.4), S0R (281.12, 412.36), root R (300, 394) | root L and root R: hidden corners with the `Z` edge, exception (a). All thirteen others: collinear, yes. Headings: S0L 10.7°, E_L 96°, R1 90°, R2 0°, R3 −90°, R4 −115°, T 155° (cap), L4 65°, L3 90°, L2 180°, L1 −90°, E_R −78.5°, S0R −13.2° (incoming and outgoing handle vectors checked by arithmetic at each) | 7 (the cap, on the fill path); the inner edge of the last arc has path radius 7.25 (painted 3.25, the tightest concave radius of the curl) | 13 path, 9 painted (left and right) |
| Leaf L | 4: B (250, 88), M1 (242.99, 58.64), T (215.29, 46.64), M2 (222.3, 75.99) | collinear, yes (headings: B −40°, M1 −130° (the axis), T 140°, M2 50°; handles along them) | 6.75 at T, 6.75 at B | none (leaf in front of the body, exception (c)) |
| Leaf R | 4: the mirror about x = 256 | as Leaf L | 6.75 | none, exception (c) |

**Clearances (cu, from the ring's outer edge r 50):** to the body outline's inner edge 57 at the sides; to the highlight core (to 55 % of its radius) 17; to the blush 8.9; to the mouth 29.6 (rule: at least 25). Thinnest white 8.6 (exception 4).

**Measured maximum reach** (hand-sampled to 0.1, not measured by a tool): leaves 220.2 cu (upper edge of the tip arc at distance 214.2 plus the 6-cu half stroke) = 187.2 final, **4.8 inside the rim inner edge** (rule: at least 2; round 3 was 2.9); tail 219.1 (bottom of the bend, path point (278, 470) at distance 215.1, plus the 4-cu half stroke; painted bottom y 474) = 186.2 final, 5.8 inside; body outline 184.2; sides 180.3.

**At 90 px** (0.19 px per cu): outline 3.1 px, eye ring 19.1 px across, iris 11.5 px, mouth 4 × 5 px, each leaf about 11 px long and 7 px wide painted, the sprout about 19.6 px wide and 6 px above the outline, the tail about 12 × 10 px with a fill 1.7 px wide at the thinnest of the curl and gaps of 2 px. The Board confirms these in the render; `game-artist` has no rasteriser.

### 16.11 The other ten (SOU-116, v7 round 3, PROPOSED until the Board approves the render)

Every file follows the plankton pattern: `<defs>` with species-prefixed ids (`<species>_body_clip`, `_body_grad`, `_ao`, `_highlight`, `_blush`, `_sclera`, `_iris`, `_lid_shine`, `_iris_clip`); body group = gradient fill, then shade rect and highlight (and belly, bands, grooves, plates) clipped to the body, outline last; eyes in `translate(cx cy)` groups (scaled 0.90 where noted, closed-eye arcs in the same scaled groups); blush and mouth in `details`. Bubble groups, layer ids and order, the 0.85 scale and the collider are byte-for-byte the v6 ones. Where the v6 geometry is kept, it is named; the full line-quality self-check (nodes, collinearity, tip and fillet radii) is in each file header (§16.2a item 6). Reach and fill figures: §2a table.

| # | Species | Eyes (scale; centres) | Mouth · blush | Highlight | Line-quality notes and listed exceptions | Deviations recorded |
|---|---|---|---|---|---|---|
| 2 | shrimp | **0.90**; (181.4,174) / (284,174) | happy line `M 210 250 q 14 12 28 0` · `#E8456F` 70 % at (140,230) / (322,230), clipped | (171,165) rx 43 ry 31 rot −35 | body = four exact arcs with common tangent points; fan = one closed path (round 3): three radial lobes 22 wide, r 11 tips, middle lobe longest, fillets r 14 into the tail cap, two notch arcs r 14; antennae 12-cu quadratic strokes | eye scale 0.90 on a 160-cu head cap (accepted by the director) |
| 3 | crab | 1.0; (199,262) / (313,262) | wide grin `M 224 346 q 32 22 64 0` · `#E8456F` 60 % at (152,324) / (360,324) | 12 o'clock band (256,172) rx 61 ry 24 (upper-left is under the claw) | claws = four tangent arcs (tips r 8, notch r 24.1); legs stroke-built (d) | none |
| 4 | clownfish | 1.0; (250,252) / (364,252) (v6: (274,246) / (366,246)) | cheeky `M 350 330 q 14 10 28 -4` · `#E8456F` 70 % at (203,314) / (396,308), clipped | (226,186) rx 36 ry 20 rot −35, between band A and the eye | dorsal: tangent landings, round crown; tail = one closed path (round 2): fillets r 14, r 8 tips, open notch arc r 14; pectoral = solid leaf in front at the belly edge (c), end radii 6.1; band edges 10-cu curves | highlight smaller than 16 % / 9 % (fits between the band and the ring) |
| 5 | puffer | 1.0; (199,236) / (313,236) | open round 22 × 26 at (256,324) with tongue · `#E8456F` 85 % at (152,298) / (360,298) | (176,152) rx 56 ry 32 rot −35 | spikes (f); tail fin r 8 tips, concave trailing edge | the v6 highlight-tone pout is replaced by the §16.4 b open mouth (§16.9 said both; the open mouth carries "easily surprised") |
| 6 | turtle | **0.65**; (337,240) / (411.1,240) on the head | soft smile `M 356 298 q 18 12 36 0` · `#FFA3BC` 85 % at (304,282) / (444,282), clipped to the head | shell (166,150) rx 55 ry 31 rot −35 | flippers, stub tail (d, occlusion); head is a closed shape in front of the shell | round 2: head 168 × 134 at (374,256) (70 % of round 1), shell at (246,256) (16 right); eye scale 0.65 (the head holds at most 0.69 and the mouth needs the room); plates 5 (one pattern mark) |
| 7 | octopus | 1.0; (199,222) / (313,222) | small smile `M 242 304 q 14 10 28 0` · `#FF7E9D` 80 % at (152,284) / (360,284) | (187,146) rx 55 ry 23 rot −35 | arms stroke-built with curled tips (d) | arm fill is a flat stroke (a gradient stroke is unverified in the export tool) |
| 8 | dolphin | **0.85**; (229,247) / (326,247) | smile along the beak `M 392 282 q 16 8 32 2` · `#FF9DB5` 55 % at (189,299.7) / (366,299.7), clipped | (160,254) rx 36 ry 14 rot −30 on the flank | beak r 7 tip; dorsal fin exact fillets r 14 + r 8 tip, sweeps back (v6 leaned forward); fluke = one closed lunate path (round 2): fillets r 14 at the back and the belly, r 8 tips, scooped inner edges, notch arc r 14 under the stalk tip; pectoral (d, occlusion) | round 2: eyes 0.85 (the Board found the 0.90 rings ran past the back); the ring sits 11.6 cu inside the back and 9.5 inside the front; highlight off the 30 % / 24 % spot; fin direction changed to a true falcate sweep |
| 9 | shark | 1.0; (254,248) / (368,248) | wide smile `M 326 322 q 36 22 72 -4` with three white quadratic teeth · `#FF7E9D` 50 % at (207,310) / (416,300), clipped | (184,199) rx 60 ry 27 rot −35 | nose: vertical collinear handles 34, radius 26 (round 2); top and bottom nodes horizontal; dorsal fin exact fillets r 14 + r 8 tip (front landing recomputed on the new back); tail = one closed crescent path (round 2): fillets r 14, r 8 tips, inner edge one concave arc r 135.5; pectoral (d, occlusion); teeth (b) | round 2: right half rebuilt as two symmetric cubics (the Board found the snout and belly stiff); eyes 12 left and 4 down for the rounder upper right |
| 10 | whale | 1.0; (268,224) / (382,224) (v6: (286,210) / (378,210)) | broad smile `M 300 304 q 56 34 112 -4` · `#FF9DB5` 65 % at (221,286) / (420,290), clipped | (195,183) rx 58 ry 31 rot −35 | body 7 nodes, all collinear, lower right a near-circular quarter arc rx 186 / ry 184 (round 2); fluke = one closed path (round 3): wide two-lobe fluke, lobes 24 wide, r 12 tips, 108 between the tip centres, body colour base to light, fillets r 14, notch arc r 14 under the left edge; flipper = solid almond leaf in front at the lower-left edge (c), end radii 6.7, gradient + inner shade, outline 12; spout two circles r 12 | none |
| 11 | blue whale | **0.85**; (268,251) / (364.9,251) | long line `M 244 320 q 42 8 84 -3` · `#FF9DB5` 45 % at (224,300) / (404.9,303.7), clipped | (187,230) rx 50 ry 13 rot −12 along the back | flat top (e); dorsal fin tangent landings, leaning back, crown r 12, path 24 to 51 wide (round 2); fluke = one closed lunate path (round 2): fillets r 14, r 8 tips, notch arc r 14 under the stalk tip; spout two circles r 12 | round 2: eyes 0.85, ring tops 4.5 cu under the flat top; mouth now 26.5 cu below the rings (rule 25 met); one groove instead of two |

Open for the Board's render (also in §14): the forks of the dolphin, blue whale, whale and shark lie under the body's own tail tip or round rear (the notch arc is drawn but hidden); an open fork needs a shorter body stalk, one more round if wanted.

## 17. HUD Pause button and drop timer ring (SOU-118, PROPOSED until `director` and the Board approve the render)

Code and tokens: `scripts/ui/ui_tokens.gd`. Pixels are at the 1080 px base width. The ring is only specified here; `gameplay-programmer` draws it in SOU-119. The timer rules (5 s, 1.5 s warning, swap on expiry) are `game-designer`'s, in `docs/design/m1-design.md` section 4 (SOU-117); this section is the look only.

### 17.1 Pause button (top left of the HUD)

| Part | Value |
|---|---|
| Size and place | unchanged: 136 × 136 px (`UiTokens.ICON_BUTTON`, above the 132 px touch minimum), first in the top bar, same row height as the Best pill |
| Plate | gold `#FFC531` (`GOLD`), the same warm yellow as the Best star, so it stands out from the sky, the clouds and the blue water instead of blending in as the old blue plate did |
| Outline | navy `#2B2D42`, 6 px (`BORDER`), the same line as every gloss button; it keeps the plate readable on the white cloud and on dark water |
| Corner | radius 44 (`RADIUS_M`), the same corner as the Best pill |
| Depth | an 8 px offset shadow in `GOLD_DARK` `#D98A0C` (the lip) plus the gloss pill from `UiGlossButton` (white 40 %, top). The edge colour is set on the instance (`edge_color`) |
| Pressed | fill `#F0A821`, shadow offset 2 px (the plate sinks 6 px), no lip; the 0.95 press scale from `UiMotion` still applies |
| Glyph | `assets/ui/art/pause_button.svg`: two chunky navy bars (24 + 6 stroke wide, 72 tall, 16 apart, corner radius 8 plus the round-joined stroke), each with a small white highlight pill (50 %) at the top left. Shown at 96 px (theme `icon_max_width`) |
| Contrast | navy glyph on gold: about 8:1; navy outline on sky or on deep water: above 3:1 |

Other icon buttons (Settings, Close, Restart) are untouched. The gold plate is applied to this one button through instance overrides in `scenes/ui/hud/hud.tscn`; the shared `IconButton` scene, `UiGlossButton` and the theme are unchanged. `assets/icons/pause.svg` stays for other uses.

### 17.2 Drop timer ring

**What it is.** A ring around the waiting piece's bubble that shows the time left to drop. It is a UI overlay: it does not change the collider, the bubble art or the piece.

**Geometry.** Let `r` be the bubble radius in px (`radius_units × pixels_per_unit`, about 10 px per unit at 1080 wide) and `t = clamp((radius_units − 4.5) / (11.5 − 4.5), 0, 1)` (plankton 0, puffer 1; the puffer is the largest piece that drops).

| Value | Formula | Plankton (r 45) | Puffer (r 115) |
|---|---|---|---|
| Ring width `w` | `lerp(RING_WIDTH_MIN, RING_WIDTH_MAX, t)` | 10 px | 16 px |
| Gap, bubble rim to ring inner edge `g` | `lerp(RING_GAP_MIN, RING_GAP_MAX, t)` | 8 px | 12 px |
| Centre-line radius `R` | `r + g + w / 2` | 58 px | 135 px |
| Outer radius with outline | `R + w / 2 + RING_OUTLINE` | 66 px | 146 px |

Pieces between the two interpolate on their radius. The ring is centred on the piece centre and follows it while the player drags. It is drawn above the piece and below the score and the HUD panels.

**Colours (tokens).**

| Part | Token | Value |
|---|---|---|
| Time left (normal) | `RING_NORMAL` | `#FFC531` |
| Warning | `RING_WARNING` | `#FF7A00` deep orange (SOU-126, was coral `#FF4D5E`). Red already means "the pile is too high" (limit line `#FF5C5C`); the orange is 0.38 from it and 0.35 from `RING_NORMAL` gold in RGB distance. Pure orange with no blue stays warm and saturated on the light sky and on deep water, and sits well away from the Pause and Best gold `#FFC531`. |
| Empty track | `RING_TRACK` | navy `#2B2D42` at 30 % |
| Outline | `RING_OUTLINE_COLOR`, `RING_OUTLINE` | navy, 3 px on each side of the sweep |

**Draw order (three draws with `draw_arc`, 96 points on the full circle, anti-aliased).**
1. Track: the full circle at radius `R`, width `w + 2 × RING_OUTLINE`, colour `RING_TRACK`.
2. Sweep outline: the remaining arc, same radius, width `w + 2 × RING_OUTLINE`, colour `RING_OUTLINE_COLOR`, round end caps (a filled circle of radius `(w + 2 × RING_OUTLINE) / 2` at each arc end).
3. Sweep fill: the remaining arc, same radius, width `w`, colour `RING_NORMAL` or `RING_WARNING`, round end caps (a filled circle of radius `w / 2` at each end).

**Countdown shape.** `f = time_left / total_time` (1 at the start, 0 at the end). The ring starts as a full circle. The consumed part grows clockwise from the top, so the arc left runs from the angle `−90° + 360° × (1 − f)` clockwise round to the top again (Godot: `draw_arc(centre, R, -PI / 2 + TAU * (1.0 - f), -PI / 2 + TAU, 96, …)`). At half time the right half is gone and the left half remains. Motion is linear in time (no easing). Below `f = 0.02` draw only the track.

**Warning (last 1.5 s; the threshold comes from the design file, not from the UI).**
- The fill colour cross-fades from `RING_NORMAL` to `RING_WARNING` over `RING_WARNING_FADE` (0.1 s) and stays orange.
- The ring pulses once per `RING_PULSE_PERIOD` (0.5 s, three pulses in 1.5 s): width goes from `w` to `w × (1 + RING_PULSE_GROW)` (a quarter wider) and back on a smooth sine. The **inner edge stays fixed** (gap `g` constant), so `R` grows by half the added width; track and outline grow with it. A pulse never changes the arc length.
- Colour is not the only cue: the pulse and the extra width carry the warning, so it works for colour-blind players.
- Reduced motion (the setting, if the project has one): no pulse; keep the colour change and draw the ring at `w × 1.12` for the whole warning.
- Sound and haptics for the warning belong to the design file, not here.

**On expiry (look only).** The ring flashes `WHITE` for 0.1 s and the piece swaps; the new piece starts a new full ring on the same frame. The ring is hidden while a piece falls and while the cooldown shows no piece; in Pause it freezes in place (no pulse advance); it is hidden in the Game Over sink.

**Size check.** The plankton ring is 132 px across, the puffer ring 292 px. The held piece has 12 units (about 120 px) of free space above it; the puffer ring takes 31 px of that.

**Review evidence.** `art_src/review/SOU-118/ring_mockup.svg` (full, half and warning for plankton on sky and for puffer on deep water; the warning cells show the pulse peak); `before_hud_540x960.png` and `after_hud_540x960.png` (Pause button in the running HUD).

### 17.3 HUD score and Best pill (SOU-131, Board decision 2026-12-05, final layout)

The HUD shows numbers in the short form (`UiFormat.score_compact`, design section 10), at most 6 characters, so the score never has to shrink. Sizes at the 1080 px base width; the code is in `scenes/ui/hud/hud.tscn` and `scripts/ui/hud/hud.gd`.

| Part | Value |
|---|---|
| Top bar | Pause 136, Best pill 270 × 136, Next porthole 208 (its NEXT tag ends at about y 224); 16 px between them; unchanged apart from the wider pill (Pause + gap + Best = x 24 to 446) |
| Score place | **Top-left corner, directly under the Pause button and the Best pill** (`ScoreHolder` / `ScoreLabel`), left-aligned at the Pause button's left edge (x 24), its top (at the bump peak) 6 px under the Best pill's bottom (y 144). Room: 388 px (x 24 to 412), which stays 4 px left of the drop timer ring's left edge (x 416 at 1080 px wide). The label ignores touches. At 1080 × 1920 its lower part lies over the top of the pool area (above the ring's top at its left and clear of it), which is allowed. The hud band stays 12 units, the pool is as before |
| Score style | The same display style as before: white fill, navy outline `#17306E` (16 px at this size), soft shadow, no panel behind it. To keep it apart from the Best pill it has a 6 px gap under the pill, no pill background and is about 3 times the pill value's height; the pill keeps its gold-edged panel |
| Score font | **fixed, never per value**: the largest size, at most 110 px (118 in Baloo 2, SOU-269), at which the widest short form (`888,8K`, `999,9K`) at the 1.15× bump peak fits the 388 px room. At 1080 wide that is about 96 px (103 in Baloo 2, whose digits are 0.64 em tall against Fredoka's 0.70). It never changes at run time |
| Best pill | 270 px wide (was 190), 136 px tall, `BEST` caption over the value at the body size (58 px); the widest value (`999,9K`, about 190 px) fits with at least 24 px padding each side |
| Ring clearance | the score at its bump peak does not touch the waiting clownfish's ring at its warning peak (ring rectangle) at 1080 × 1920, 2400 and 2640 (pool scale 10 at all three). A puffer shows no ring |
| Full numbers | Game Over and the menu keep the full number (`UiFormat.score`) at the large hero size |

## 18. Main menu and Home buttons (SOU-122, PROPOSED until `director` and the Board approve the render)

Code: `scenes/ui/main_menu/`, `scripts/ui/main_menu/`; tokens in `scripts/ui/ui_tokens.gd` ("Main menu" block). Pixels are at the 1080 px base width. Flow and edge cases are `game-designer`'s (`docs/design/m1-design.md` section 10); this section is the look only.

### 18.1 Main menu

| Part | Value |
|---|---|
| Name on the logo | the store name: **SPLASH MERGE** with the ribbon **Ocean Animals** ("Splash Merge: Ocean Animals"). The project name Tide Merge does not appear on screen |
| Backdrop | the game's `OceanBackground` (sky, clouds, wavy waterline, deep water with light rays, sand), so the menu is the same world as the game and it covers the pool |
| Logo art | `assets/ui/art/logo_splash.svg` (1000 × 560, hand-authored): five water spikes (a splash crown), droplets, two sparkle stars and a deep-blue wave base, all in the one navy `#2B2D42` outline. Godot's SVG import has no text, so the two words are Fredoka Labels over it (the M1 logo; the font is Baloo 2 since SOU-269): **SPLASH** white 190 px, **MERGE** gold 210 px, both bold with a 30 px navy outline (the `TitleLabel` look, larger). Shown at 940 × 526 so it fits the 952 px content width |
| Ribbon | the purple `TitleBanner` ribbon of Game Over, 900 × 170, with its three twinkling gold stars; text "Ocean Animals" |
| Life | three creatures in their bubbles (turtle, whale, octopus; the whale centred and larger) bob 14 px with a slow tilt, and 14 bubbles rise. Cheap: about 14 circles and three sprites, and it only runs while the menu is on screen |
| Best badge | the HUD Best pill (`HudPanel`, gold star, "BEST SCORE" caption), 440 × 150, with the number in 84 px bold navy |
| Play | `PrimaryButton`, full width, 220 px high (`MENU_PLAY_HEIGHT`), play glyph. Its centre is at 70% of the screen height (`MENU_PLAY_CENTER`, anchored), so its bottom is far above the 8% + safe-area limit |
| Settings | `SecondaryButton`, 140 px high, gear glyph and the word. Its centre is 12% of the height under Play's (`MENU_SETTINGS_DROP`, anchor 0.82); the gap to the screen bottom is about 14% of the height |
| Reserved band | An empty `ChestBand` spacer (`MENU_CHEST_BAND` 180 px plus a 32 px gap) sits between the Best badge and Play for the M2 daily chest; nothing is drawn in it. Play and Settings are anchored, so adding the chest does not move them. On a screen shorter than about 1900 px the band gives way before the logo, ribbon or Best badge are pushed |
| Touch targets | Play 952 × 220, Settings 952 × 140; both above the 132 px minimum |
| Signals | `play_pressed`, `settings_pressed`; `set_best_score(int)` |

The menu is a `UiScreen` (opened with `open()`), so it takes the safe-area insets from `UiRoot` like the other screens and its content pops in the same way. Settings is above it in the draw order, so it opens over the menu.

### 18.2 Home button

| Where | Look |
|---|---|
| Pause | a fourth `SecondaryButton` "Home" with the home glyph, last in the stack (after Recalibrate when that shows) |
| Game Over | a square `IconButton` (196 × 196, the height of Play again) with the home glyph, to the left of Play again, so the panel does not grow. Icon-only, with the tooltip "Home". "Play again" stays the one gold primary button |
| Glyph | `assets/ui/art/home.svg`: a chunky house, navy `#2B2D42` fill with a 6 px round-joined stroke and a small white highlight pill at the top left, the same language as the Pause glyph; the door is a cut-out |
| Signal | `home_pressed` on both screens; `UiRoot` re-emits it as `home_pressed` |

**Review evidence.** Committed in `art_src/review/SOU-122/`: `menu_1080x1920.png`, `menu_1080x2400.png`, `menu_1080x1800.png`, `pause_home_1080x1800.png`, `game_over_home_1080x1800.png` (540-px-wide frames, 0.5x scale; 432 px wide for 1080x2400).

## 19. Special pieces (SOU-134, PROPOSED until `director` and the Board approve the render)

The three special pieces of `docs/design/m1-design.md` section 9: **Buoy** (radius 6), **Pearl** (radius 5) and **Jellyfish** (radius 8). Sources: `art_src/specials/buoy.svg`, `pearl.svg` and `jellyfish.svg`. Each file's header has the full geometry, reach and self-check. Hand-authored SVG, no image model, nothing traced (§13).

### 19.1 Family rule: only chain creatures wear a bubble

The bubble (§2a) means "a creature of the chain: it merges with its twin". **No special piece has a bubble.** Each one is its own opaque disc with the family's navy outline, and that disc fills its collider: the outline's outer edge is r 200, the collider. Pieces that touch a special piece therefore touch its painted edge, as bubbles touch each other (§8). This keeps the Buoy rule of the design ("opaque with a dark outline", "no bubble") and extends it to the other two:

| Piece | Bubble? | Reason |
|---|---|---|
| Buoy | no (fixed by the design, s9) | an object; it clips onto a bubble from the outside |
| Pearl | **no** (proposed) | an object, not a creature: no bubble and no face. Inside a bubble it would read as a 12th creature waiting for its twin, and the Pearl never merges with another Pearl |
| Jellyfish | **no** (proposed) | it is alive, so it gets a face, gradient volume and the family's outline. But it is not in the chain and never merges, and a bubble would promise a merge. Without a bubble its bell is the disc, so pieces resting on the shelf touch the jelly itself, not a shell around it |

### 19.2 One-line rules (what keeps each one distinct)

- **Buoy:** the only piece with red and white **stripes**: matte, banded, with a steel ring on top. No face, no shine.
- **Pearl:** the only piece that **shines**: one pale nacre colour, a soft luster and a sparkle. No face, no pattern.
- **Jellyfish:** the only **pink, frilled, sleeping** piece: a dome with a scalloped hem, four curled tentacles and closed, drooping eyes.

Against the creatures, all three lack the white bubble rim, the gloss arc and the big open eyes, and each has its own colour family. Against each other, the Buoy is a bold dark-light-dark pattern, the Pearl is one light value, and the Jellyfish is a mid pink with a broken lower outline (see `art_src/review/SOU-134/specials-silhouettes.svg`, row 2). Known limit: the **Buoy and the Pearl share the circle silhouette**, because both fill their colliders. They are told apart by paint (pattern and value), not by outline. A protruding ring or sparkle would break the "touch at r 200" rule.

### 19.3 Construction (shared)

| Rule | Value |
|---|---|
| Canvas, collider, pivot | 512 × 512, collider circle (256, 256) r 200 = the outline's outer edge, pivot (256, 256); the engine scales a piece of radius R like a creature of radius R (scale = 2 R px / 400) |
| Units | **final canvas units**: no 0.85 scale, because there is no bubble to sit inside. Weights are the creatures' final weights: main outline **13.6** (= 16 cu), small-part and limb outline **6.8** per side, eye lids **10.2** (= 12 cu), inner lines **8.5** (= 10 cu) |
| Disc | Buoy and Pearl: circle r 193.2, stroke 13.6. Jellyfish: the bell follows the same circle over the top 260° and closes with a scalloped hem; below it the tentacles' lower runs lie on the collider (§19.6) |
| Volume | the v7 recipe of §16.5 and §16.6: gradient fill or paint, the ambient shade (radial (0.35, 0.30), r 0.87, 0 to 50 %, then up to 30–55 % at the edge), and at most one soft highlight. The Buoy has no highlight (matte) |
| Line quality | §16.2a: no straight visible segment, no cusp, round joins and caps, tip radius ≥ 6 on the fill path, fillets or rounded troughs, never V-notches |
| Readability | every gap and visible band ≥ 8 final units (§16.2) |
| Not allowed | filters, masks, patterns, images, `use`, text (§16.8) |

### 19.4 Buoy

| Item | Value |
|---|---|
| Paint | red `#EC3B4C` (3.4:1 against the outline; hue 354°, cooler than the crab `#F0533A`, so a Buoy clipped on a crab stays apart) and white `#F7F9FB`. Three bands: red top cap, white middle, red bottom. The edges sag 22 units at the middle (y 194 and 338 at the axis), so the ball reads as a sphere seen a little from above. No line between the bands |
| Shade | navy `#2B2D42`, ambient shade only, up to 30 % at the lower right. No highlight, no gloss arc, never see-through (s9) |
| Ring | steel `#D5DCE4` eye on the top pole: bar circle (256, 116) r 24, navy 26 under steel 12.4, hole 22 across; mount plate ellipse rx 30 ry 11 over its foot. 9.4 inside the disc outline. It is a separate layer for the clip |
| Layers | `body`, `ring`, hidden `collider` |
| Motion | none in the art. It bobs rigidly as one sprite and does not wobble (s9) |

### 19.5 Pearl

| Item | Value |
|---|---|
| Paint | nacre radial `#FFFFFF` → `#FDF5FA` → base `#F4DDEC` → deep `#D9C3E5` (blush pink to lavender; base 10.6:1 against the outline); ambient shade `#A88FC4` up to 50 %; aqua reflected light `#A6EDE3` 60 % at the lower right; one soft luster highlight, white 95 %, upper left |
| Sparkle | a four-point star (vertical tips 56, horizontal 38, round tips r 7, concave sides), white with a 6.8 outline, at the upper right, 8.8 inside the outline |
| Layers | `body`, `shine` (the sparkle, so the engine can twinkle it), hidden `collider` |
| Not | a bubble: the Pearl is opaque and outlined, and its highlight is a soft spot, not the bubble's crisp rim arc |

### 19.6 Jellyfish

| Item | Value |
|---|---|
| Bell | arc r 193.2 from (108, 380.2) over the top to (404, 380.2), i.e. down to 50° from straight down on each side; hem: 5 convex lobes (y 396) and 4 rounded troughs (y 382), 29.6 apart, horizontal handles 13.2, curvature radius 18.7 on the path (troughs painted 11.9); the first and last hem segments leave the arc along its tangent |
| Paint (jelly ramp, by the §16.5 recipe) | light `#F7AED9`, base `#F38BC8`, deep `#C26FA0`, ao `#AA618C`; base 6.0:1 against the outline; a lighter inner dome `#FCE0F0`, 85 % at the top to 15 % at the bottom, with no outline (the jelly look); one soft highlight at the §16.6 spot |
| Tentacles | four stroke-built limbs behind the bell (navy 29.6 under deep 16, round caps), out of the four troughs. Each is a cubic that lands tangentially on the circle r 185 and then an exact arc of it that curls the tip inward (inner pair 11° → 6°, outer pair 38° → 26° from straight down), so their painted outer edge is 199.8: the collider |
| Contact rule (director, round 1) | the Jellyfish freezes on its first contact, which is almost always on its lower half. At every contact point on the collider, every 5° from straight down to the bell corner (50°), the nearest painted part is at most **12** final units away; the source has at most 10.3 (between the inner tips, and at 20°), i.e. 3.9 px in play. Table in the `jellyfish.svg` header; contact (e) in `specials-lineup.svg` |
| Face | sleeping: two drooping lid curves (`q 27 22 54 0`, 10.2) 97 apart, small content smile (8.5), blush `#E0408A` 70 %. No open eyes and no blink: it parks where it lands |
| Layers | `details_back` (tentacles), `body`, `details` (blush, mouth), `eyes_sleepy`, hidden `dissolve` (eight outlined jelly drops for the 12 s dissolve), hidden `collider` |
| Not | an octopus: it has a pink round dome with a frilled hem, not a wide purple head; four thin tentacles with curled tips that hang from under the hem, not six thick arms; sleeping eyes; and no bubble |

### 19.7 Palette additions

| Use | Hex |
|---|---|
| Buoy red / white | `#EC3B4C` / `#F7F9FB` |
| Buoy ring steel | `#D5DCE4` |
| Pearl nacre | `#FFFFFF`, `#FDF5FA`, `#F4DDEC`, `#D9C3E5`; shade `#A88FC4`; reflected `#A6EDE3` |
| Jellyfish | `#F7AED9`, `#F38BC8`, `#C26FA0`, ao `#AA618C`, inner dome `#FCE0F0`, blush `#E0408A` |

### 19.8 Export (for the integration Task; nothing is exported in SOU-134)

512 × 512 PNG per layer with a transparent background, the same pivot and the `collider` hidden. Buoy: `buoy_base.png` (`body`) and `buoy_ring.png` (`ring`), or one PNG with both if the engine does not need the ring apart. Pearl: `pearl_base.png`, `pearl_shine.png`. Jellyfish: `jellyfish_base.png` (`details_back` + `body` + `details` + `eyes_sleepy`), `jellyfish_dissolve.png`. `tools/export_creatures.gd` reads `art_src/creatures/` only; extending it or adding a specials exporter belongs to `gameplay-programmer`.

**Review evidence** (`art_src/review/SOU-134/`, rendered by the Board): `specials-sizes.svg` (90 px and 48 px on sky and on deep water, next to plankton and crab), `specials-lineup.svg` (line-up at game scale with plankton, shrimp, crab, clownfish and puffer; the Buoy clipped on a crab's bubble at the top and at 45°; a shrimp on the Jellyfish shelf; the Pearl touching a clownfish; (e) the Jellyfish frozen on a crab at 0° and at 40°), `specials-silhouettes.svg` (solid, two-value, and the creature sheet). It also answers the §14 open item "Special pieces: no palette entry yet".

## 20. M2 icons and effects (SOU-136, PROPOSED until `director` and the Board approve the render)

Items 4 to 10 of `docs/design/m2-design.md` §14.1. Sources: `art_src/icons/` and `art_src/fx/`; each file's header has its full geometry and clearances. Hand-authored SVG, no image model, nothing traced (§13). Nothing is exported in SOU-136: the PNG export and the import settings belong to the UI and integration Tasks (M2-09 to M2-12).

### 20.1 Two icon families

| Family | Files | Rule |
|---|---|---|
| **One-colour navy** (the §11 rule) | `menu_shop`, `menu_book`, `lock`, `check`, and the variants `powerup_pop_mono`, `powerup_shrink_mono`, `powerup_wave_mono` | `#2B2D42` only, full opacity; filled shapes carry a round-joined stroke of their own colour; inner details are **transparent cut-outs made with an SVG `mask`** (the `music_off` method), never a second colour. They sit on a light plate (SecondaryButton, IconButton, card), never straight on deep water |
| **Colour glyph** (the Pause-glyph language of §17.1, `assets/ui/art/pause_button.svg`) | `coin`, `coin_small`, `powerup_pop`, `powerup_shrink`, `powerup_wave`, `tag_new` | flat fills from the UI tokens, **navy outline 6** (at 128) with round joins, at most one white highlight (an arc or a pill, 50–95 %) at the upper left. No gradient, no texture, no text |

### 20.2 Construction (shared)

| Rule | Value |
|---|---|
| Canvas | 128 × 128, `viewBox="0 0 128 128"`, transparent; live area the central 96 × 96 (§11). Exception: `coin_small.svg` is 48 × 48 (live area 43, margin 2.5) |
| Weights at 128 | outlines 6; navy glyph strokes 8–16 (check 16, lock shackle 12, chevrons 8, dashed ring 6, bag handle 9); cut-out lines 5–7. At 48 px a 6-unit line is 2.25 px |
| Smallest gap | every gap between two separate parts and every cut-out is ≥ 5 units at 128 (≥ 1.9 px at 48); listed per file. A notch that carries the silhouette needs **≥ 6 clear** between the two outlines (≥ 2.25 px at 48): the Wave tube mouth is 6.45 clear at the lip tip and 7.05 at the lip end (round 2; round 1 had about 2.5 and closed at 48). `menu_book`'s spine and page cuts are one joined L-shaped cut, so no thin navy bridge is left between them. Highlights and relief painted inside one filled shape are exempt (they never merge into the silhouette): the coin shell sits 2.1 inside the rim groove, the coin's rim highlight fills its rim band with 1.25 to spare, the Wave foam is 4.8 from the tube outline |
| Line quality | round caps and joins everywhere, no cusp (§16.2a for the organic shapes: the wave's lip meets its round tip tangentially) |
| Allowed SVG | paths, circles, rects, linear gradient (the band only), `mask` (one-colour icons only, as §11 and §14 already allow for `music_off` / `haptics_off`). No filter, pattern, image, `use`, text or font |

### 20.3 The assets

| Asset | File | What it is | Why it reads |
|---|---|---|---|
| Coin | `coin.svg` (128), `coin_small.svg` (48) | gold disc `#FFC531`, rim groove `#D98A0C`, a **scallop shell in relief** (`#D98A0C` with gold ribs), white rim highlight at 10 o'clock. **No number, no currency sign** | the shell is the coin's own motif; a wave relief was rejected because the wave belongs to the Wave power-up (`art_src/review/SOU-136/candidates.svg`). The small file drops the ribs, has a three-lobe shell and a heavier outline for 24–64 px (coin pill, Buy button, toast "+N") |
| Pop | `powerup_pop.svg` | a light bubble `#D6F4FF` with a white gloss, and a **coral `#FF7A8A` 8-point burst** breaking out behind it at the upper right | silhouette: a round blob with one spiky corner |
| Shrink | `powerup_shrink.svg` | the **old size** as a dashed navy circle (four 30° arcs), the **new size** as a small purple `#A66BE0` disc, and **four navy chevrons** on the diagonals pointing in | silhouette: symmetric dot-in-a-frame; nothing else in the set is symmetric with a hole |
| Wave now | `powerup_wave.svg` | one blue `#2AA6E0` water mass whose crest **curls over to the left** into a tube with a hanging lip, white foam along the crest, a foam dot and a soft swell line | silhouette: flat-bottomed, asymmetric, with a notch (the tube mouth, opening down-left between the lip tip and the face, ≥ 6.45 clear between outlines, 2.4 px at 48) |
| Mono variants | `powerup_*_mono.svg` | the same outlines in navy; Pop's bubble becomes a ring (stroke 10) with a 6-unit masked gap to the burst, Wave's foam and swell are cut out, Shrink's disc is solid | for the Shop cards if the UI wants them (m2-design §14.1 item 5) |
| Shop | `menu_shop.svg` | a shopping bag with a round handle, a cuff line and a **coin ring** cut out of its front | the bag is the usual shop sign; the shell (also allowed by the design) was rejected because the coin already uses it |
| Ocean Book | `menu_book.svg` | a closed book: spine band and page strip split off by one L-shaped cut, two **waves** cut out of the cover | same weight and corner as `settings.svg` (the third button of the row) |
| NEW tag | `tag_new.svg` | a gold ten-scallop seal with a white four-point sparkle. **No letters**: the word "NEW" is set by the UI (translatable), as §11 does for `new_best` | at 24–40 px the seal alone is the "new" gold dot of m2-design §4.1 and §4.4 (Book button, list card) |
| Lock | `lock.svg` | padlock: body 60 × 48 rx 12, shackle stroke 12, keyhole cut out | locked Ocean Book card and page |
| Check | `check.svg` | one stroke 16, round | the Shop's "full" Buy state, the earned book reward |
| Wave sweep band | `art_src/fx/wave_sweep_band.svg` | 128 × 128 tile, **tiled vertically**: white from 0 % at the trailing (left) edge to 45 % at the front, a wavy foam front (white 90 %, width 10, two waves per tile), a soft inner foam line and four small bubbles. No outline | the front curve has vertical tangents at y 0 and 128, so tiles join with no seam; the engine sets the on-screen width and moves it left to right in 0.8 s (m2-design §6.2) |

**Telling the power-ups apart without colour** (task rule; `art_src/review/SOU-136/mono-test.svg` row B): Pop = round blob with one spiky corner, Shrink = symmetric dot in a dashed frame with four chevrons, Wave = flat-bottomed curl with a notch. They differ in symmetry (none / four-fold / none), in outline (spiky / broken / smooth hook) and in where the mass sits (lower left / centre / bottom). The coin is a plain disc and the NEW seal a scalloped disc, so neither is mistaken for a power-up.

### 20.4 Palette additions (all from `scripts/ui/ui_tokens.gd`)

| Use | Hex | Token |
|---|---|---|
| Coin face, NEW seal | `#FFC531` | `GOLD` |
| Coin relief and rim groove | `#D98A0C` | `GOLD_DARK` |
| Pop bubble | `#D6F4FF` | `SKY_LIGHT` |
| Pop burst | `#FF7A8A` | `CORAL_PINK` |
| Shrink disc | `#A66BE0` | `CORAL_PURPLE` |
| Wave body | `#2AA6E0` | `OCEAN_BLUE` |
| Highlights, foam, sparkle | `#FFFFFF` at 60–95 % | `WHITE` |
| Outline and one-colour glyphs | `#2B2D42` | `NAVY` |

### 20.5 Ocean Book frame (item 7): reuse, no new file

`art_src/ui/book_frame.svg` is **not made**. The page and the list card are built from pieces already in the theme, which keeps the book in the same family as Settings, Pause and Game Over:

| Part of the frame | Reused piece |
|---|---|
| Rounded page panel | `ModalPanel`'s card (`card` stylebox in `assets/ui/theme.tres`: cream `#FFF3D6`, navy border 6, corner 60, soft shadow) |
| Ribbon for the creature's name | `TitleBanner` in its purple ribbon kind (as on Game Over and the menu's "Ocean Animals"); the name is its title |
| Star for "n / 11" | `assets/ui/art/star.svg` (gold star, navy outline), the same star as the Best pill |
| List card (296 × 296) | the same card stylebox at `RADIUS_M` 44; the `tag_new` seal in its top-right corner when the entry is new; `lock.svg` over the silhouette when locked; `check.svg` beside the reward once earned |

If `ui-designer` finds the existing ribbon cannot carry a long name ("Blue whale") at the card size, that is a follow-up Task for a ribbon variant, not new art here.

### 20.6 Locked silhouette (item 8): no new art, no flat export needed

Checked against the sources: every `<species>_base.png` is exported from the `details_back`, `body` and `details` layers only (§12). Those layers do contain partly transparent paint: gradients with partial `stop-opacity` in `body` and `details` (for example `blue_whale_ao`, `blue_whale_highlight` and `blue_whale_blush` in `blue_whale.svg`). Every one of them is clipped by the creature's `<species>_body_clip` and painted over the **opaque body fill**, so it changes colour only, never alpha; the only partial `opacity` that reaches the edge of the alpha is in `bubble_back` and `bubble_front`, which are not part of the base PNG, and the eyes are separate PNGs. So the alpha of `<species>_base.png` is exactly the creature silhouette drawn in `art_src/mockups/silhouettes.svg` (built from the same paths, §10), and all 11 pass the silhouette test there. Inside the bubble nothing touches the creature (rim at r ≥ 192, creature ≤ 190, §2a), so the bubble rim and gloss never merge with the dark shape.

Advice for `ui-designer` (M2-11): use a **shader that sets RGB to navy and keeps alpha** (`COLOR.rgb = navy; COLOR.a = texture alpha`). Plain `modulate` multiplies: white parts become navy, but the coloured parts and the outline become darker than navy (the outline almost black), so the shape is dark but not flat. Either reads; the shader gives the exact flat `#2B2D42` that m2-design §4.2 asks for. Draw no eyes on a locked page. **No species needs a flat export.** UNVERIFIED for `game-artist`: the in-game look of the tint (needs the M2-11 screen).

### 20.7 Export notes (for the UI and integration Tasks)

- Icons: PNG at the display size or at 128 (the engine scales, as §11), transparent; `coin_small.svg` at 48 or its display size. The one-colour icons use `mask`: the importer must render it (Godot's SVG loader, ThorVG, does per §11; UNVERIFIED for these files until imported).
- The wave band: import with **repeat enabled** (vertical tiling) and filter on; it is drawn additively or alpha-blended over the pool, above the pieces, below the HUD (`gameplay-programmer` decides).
- The mono variants are optional for the UI; nothing requires them.

**Review evidence** (`art_src/review/SOU-136/`, to be rendered by the Board; `game-artist` has no SVG rasteriser): `icons-sizes.svg` (all 13 icon files at 128 and 48 px on the panel colour and on deep water), `glass-plate.svg` (the three power-ups on the tray plates over deep water and over pieces, at full size and at 0.32), `mono-test.svg` (greyscale, solid silhouettes at 48 and 32 px, the one-colour files next to `settings` and `close`, a menu-row stand-in), `wave-sweep.svg` (the band tiled six times over the pool with pieces, over deep water with the seams marked, and the tile alone), `candidates.svg` (the L1 candidates and why the rejected ones fail), `README.md`.

## 21. M3 level art (SOU-156, PROPOSED until `director` and the Board approve the render)

Items 1 to 12 of `docs/design/m3-design.md` §14.1 (item 13, tier trophies, is not in M3). Sources: `art_src/levels/` (`shark/`, `current/`, `icons/`, `stars/`, `nodes/`, `tiers/`, `result/`, `gift/`); each file's header has its geometry and clearances. Exports: `assets/levels/` (game layer) and `assets/ui/art/levels/` (UI), SVG at the display size with Godot `.import` sidecars. Hand-authored SVG, no image model, no reference copied or traced (§13).

### 21.1 Families (reused rules)

| Family | Files | Rule |
|---|---|---|
| One-colour navy (§11, §20.1) | `rule_tide`, `rule_current`, `rule_tilt`, `rule_timer`, `rule_shark`, `goal_score`, `goal_survive`, `goal_drops`, `menu_levels` | 128 canvas, live area 96, `#2B2D42` only, strokes 8–14, round caps and joins, cut-outs by `mask`; gaps ≥ 5 at 128. Used on chips, tier panels, the goal pill and the menu button, always on a light plate |
| Colour glyph (§20.1) | stars, `gift_ribbon`, `gift_sparkle`, level nodes, ribbons | flat token fills, navy outline 6 (stars 9, the UI star's weight), at most one white highlight at the upper left, no gradient, no text |
| Water language (§2a, §7) | `hungry_shark_burp_bubble`, `current_streak`, `current_chevron` | white fills and rims at set opacities, no outline (chevron: white with a 6-unit navy edge, group at 80 %) |

### 21.2 The hungry shark rule

The visitor is the **"hungry shark"** in every text a person reads and in every file name (`hungry_shark_*`); the size-9 piece stays the **Shark** creature. It must never be mistaken for the creature:

| | Shark creature (size 9) | Hungry shark (visitor) |
|---|---|---|
| Container | inside its bubble | **never in a bubble** |
| Glide | — | a long slim torpedo (body ≈ 4.5 : 1), swept-back fin, long crescent tail; one flat shape, navy `#2B2D42` at **35 %**, **no face** |
| Bite | — | **front view**, a round navy ball (`#454A6B`, shade `#383C58`) with a cream `#FFF3D6` belly, friendly eyes, blush and a big "O" mouth (inside `#1E1F30`, tongue `#FF7A8A`); **no teeth**, no blood, no remains |
| Colour | grey `#8E9AAF` | navy family only, never the creature's grey |
| Size on screen | collider 310 px | glide 360 × 169 px, bite 360 × 360 px (larger and plainer) |

The design text §14.1 item 1 says "the existing shark's colours" for the bite while its lead and the Task say "never in the Shark creature's colours"; this section follows the Task (navy family). Layers of `hungry_shark_bite.svg`: `fins_back`, `body`, `face`, `mouth_open`, `mouth_closed` (hidden, the shrug of a denied visit); exported as `_body`, `_mouth_open`, `_mouth_closed` on one 512 canvas at 360 px so they overlay; pivot (256, 290) in the source. The glide faces right; the engine flips it for an entry from the right wall. Art check: `art_src/levels/review/art_check_pair.svg` (and `.png` when rendered).

### 21.3 Marker colour

**Hungry magenta `#D03FF0`** (hue 289°), a ring (centre line r 108 on a 256 canvas, magenta 14 between 6-unit navy edges) with a cream badge carrying the navy fin of `rule_shark` at the upper right. It is not white (the armed power-up ring), not the limit line red `#FF5C5C`, not the timer warning orange `#FF7A00` and not the timer gold `#FFC531`; 3.6 : 1 against the navy edge; far in hue from every target (sizes 1–4: green, salmon, red, orange) and from the water. Without colour the **fin badge** says "hungry shark". Rejected: violet `#8B5CF6` (next to the octopus `#9B5DE5` and the Shrink purple, low value on deep water), lime `#B8F23A` (melts into the plankton, the most common target). Engine scale = (piece radius px + 10) / 108.

### 21.4 Sizes and exports

| # (14.1) | Export | Size px |
|---|---|---|
| 1 | `assets/levels/hungry_shark_glide.png` (SOU-262: painted, full colour, faces right; from `art_src/levels_ai/shark_glide.webp`) | drawn 360 wide; file 540 × 252 (1.5 ×) |
| 1 | `assets/levels/hungry_shark_bite_open.png`, `_bite_closed.png` (SOU-262: painted, one crop and scale, canvas centred on the mouth; from `shark_bite_open.webp`, `shark_bite_closed.webp`) | drawing drawn 360 wide; file 568 × 654 (1.5 ×) |
| 1 | burps: `assets/fx/fx_bubble.png` (the old `hungry_shark_burp_bubble.svg` is retired) | spawned at 12–28, one at 44 |
| 2 | `assets/levels/hungry_shark_marker.svg` | 256 (scaled per piece) |
| 3 | `assets/levels/current_chevron.png` (SOU-262: painted with the deep-blue rim; points right; tile ×1–3 at a 96 step; flip for left). The old `current_chevron.svg` stays only for `art_src/levels/events/tools/export_m5.gd` | drawn 128 (drawing 110 high); file 192 (1.5 ×) |
| 4 | `assets/levels/current_streak.png` (SOU-262: painted with the deep-blue rim, head right) | drawn 96 × 32 (drawing 84 long); file 144 × 48 (1.5 ×) |

SOU-262 (Board, 2026-12-24: *"Mà tôi nghĩ nên thêm 1 hiệu ứng cắn của cá mập nhỉ ? Có màu , bơi phía sau sinh vật"*): the hungry shark is now the Board-approved painted shark in full colour, swimming behind the pieces, with its own bite effect (`docs/design/phase4-revamp/phase4-effects.md` 8.1). This supersedes the navy-family and "no face, 35 %" rows of 21.2 for the glide and the bite; the visitor is still never in a bubble and still named "hungry shark". The painted sources and their exporter (`tools/export_events_ai.gd`) are the source of these files; the SVG sources under `art_src/levels/shark/` and `current/` no longer feed the game. Rim of the current's art: the art × 0.7 + 80 of 255 over its alpha grown 4.5 px and blurred 1.2 px (drawn size) in RGB (8, 78, 150) at 0.9 (chevron) and 0.75 (streak). The opaque drawing of the two bite pictures together is 360 × 357 px (drawn) around the mouth; the engine keeps it whole inside the tank by moving the mouth in at a wall, the floor or the surface (Board Operator review, 2026-12-24; 8.1 Bound), so the art needs no margin of its own.
| 5, 6, 11 | `assets/ui/art/levels/rule_*.svg`, `goal_*.svg`, `menu_levels.svg` | 128 |
| 7 | `assets/ui/art/levels/star_{clear,no_powerups,calm_water}_{filled,empty}_{48,96}.svg` | 48 and 96 |
| 8 | `assets/ui/art/levels/level_node_{locked,open,cleared}.svg`; `level_node_finale_ring.svg` (overlay, offset (−20, −22) from the node) | 136; ring 176 |
| 9 | `assets/ui/art/levels/tier_header_{1_shallows … 6_the_deep}.svg` | 952 × 160 |
| 10 | `assets/ui/art/levels/ribbon_level_clear.svg`, `ribbon_climb_complete.svg`, `star_burst.svg` | 720 × 200; 640 |
| 12 | `assets/ui/art/levels/gift_ribbon.svg`, `gift_sparkle.svg` | 128 |

Stars: the "Clear" star is the plain UI star; the two bonus stars add a cream badge at the lower right (a Pop bubble with a slash; a calm wave). Empty = navy 18 % with the same outline, badge glyph in navy. Nodes: navy lip under the disc, band gold (open), blue (cleared) or grey with the M2 lock (locked); the UI draws the number and the three 48 px stars under a cleared node. Tier headers: one plate (rx 40, navy 6), a tint, a wavy floor band, three bubbles and one prop at the right; the UI sets the name over x 40–640 (navy text on tiers 1–5, white with the navy text outline on tier 6). Ribbons and burst carry no text.

### 21.5 Palette used (all from §7, §20.4 and `scripts/ui/ui_tokens.gd`, except the four new values marked new)

| Use | Hex |
|---|---|
| Outline, one-colour icons, glide silhouette (35 %) | `#2B2D42` |
| Hungry shark body / shade (new) | `#454A6B` / `#383C58` |
| Hungry shark mouth inside (new) | `#1E1F30` |
| Hungry shark belly, badges, empty-star badge, node faces | `#FFF3D6` (CREAM) |
| Tongue, gift ribbon | `#FF7A8A` (CORAL_PINK); gift knot shade `#D9586A` (new) |
| Blush | `#FF7E9D` at 50 % (the creature blush) |
| Marker (new) | `#D03FF0` |
| Stars, open node, studs, ribbon "Level clear" | `#FFC531` (GOLD), tails `#D98A0C` (GOLD_DARK), burst `#FFE27A` (GOLD_LIGHT) |
| Climb complete ribbon, finale ring | `#7C4FD9` (PURPLE), tails `#5731AE` (PURPLE_DARK) |
| Cleared node | `#7BCBF7` (BLUE_BUTTON), face `#D6F4FF` (SKY_LIGHT) |
| Locked node | `#B9BDC9` (GREY_OFF), face `#D5D8E2` (BUY_GREY) |
| Calm water wave | `#2AA6E0` (OCEAN_BLUE) |
| Tier tints | `#8EDBFF` SKY, `#F3D690` SAND, `#6FE3EF` OCEAN_CYAN, `#2AA6E0` OCEAN_BLUE, `#2FA86B` SEAWEED, `#0E4FA6` DEEP_OCEAN; floors `#F3D690`, `#2AA6E0`, `#B9BDC9`, `#0E4FA6`, `#D9B26A` SAND_DARK, `#0A2E70` DEEP_OCEAN_DARK; props `#FF9A4D` STARFISH, `#4CCB5A` / `#2E9E3C` SOFT_GREEN(_DARK) |
| Water-language whites | `#FFFFFF` at 20–95 % |

### 21.6 Review evidence

`art_src/levels/review/`: `review_sheet.svg` (every item at display size, on water, cream, deep and the dim; the L1 candidates in the last band), `art_check_pair.svg` (the hungry shark beside the size-9 Shark at 1080 px wide), `README.md`. The PNG versions (`review_sheet.png`, `art_check_pair_1080.png`) are produced by the task-local `art_src/levels/tools/render_review.gd` (Godot `Image.load_svg_from_string`, deterministic); running it needs Board approval for `game-artist` (refused by the permission layer in SOU-156). UNVERIFIED until rendered: how each glyph looks at 48 px, and the `mask` cut-outs in Godot (the import of every export ran without an error).

## 22. M4 art: My Aquarium, ads, leaderboard (SOU-175, PROPOSED until `director` and the Board approve the render)

Items 1 to 10 of `docs/design/m4-design.md` §13.1 (item 11, the trophy row picture, reuses the trophy PNGs). Sources: `art_src/aquarium/` (`decor/`, `backdrops/`, `trophies/`, `frame/`) and `art_src/icons/m4/`; each file's header has its geometry and measured extent. Exports: PNG into `assets/aquarium/` and `assets/ui/art/m4/`, made by the task-local `art_src/aquarium/tools/export_m4.gd`. Hand-authored SVG, no image model, no reference copied or traced (§13).

### 22.1 Family rule: decor is an object, a trophy is gold on a plinth

| Kind | Rule |
|---|---|
| **Decor** (15 items) | Opaque, navy outline, **no bubble, no face** (the §19.1 rule for objects). Only the Glow jelly lamp has a face (§13.1), and it is told apart from the Jellyfish special (§19.6) by colour (cyan, not pink), mood (awake and smiling, not sleeping), shape (short strings with light beads, not four long curled tentacles), the gold bulb in its bell, and a **brass cap with a hanging ring** on the bell's crown (round 1: without it the lamp read as a fourth resident in the tank) |
| **Trophies** (6) | Gold all over (`GOLD`, `GOLD_DARK`, `GOLD_LIGHT`, a few cream, cyan or green accents) and every one stands on **the same gold plinth** (§22.4). No decor item is gold all over and none has a plinth, so a trophy is never read as decor |
| **Backdrops** (4) | Quiet water: no outline, small value steps, distant shapes as flat tints at 18–40 %. Every item and resident carries more contrast than anything in a backdrop |
| **Residents** | the creatures' own PNGs, in their bubbles (m4-design 2.3); no new art |

### 22.2 Decor canvas and scale

| Rule | Value |
|---|---|
| Canvas | 512 × 512, transparent, one PNG per item (the §12 size) |
| **One scale for every item** | 480 canvas units = 38 % of the tank width (the Coral castle, the widest item, fills 480). The tank (952 px at 1080 wide) is 1263 units wide; the engine draws every decor PNG at **width = tank width × 0.4053** (512 × 0.38 / 480). The widths of m4-design 2.4 are therefore built into the art, and the outline is the same on every item in the tank |
| Floor items | base line **y 488** (lowest painted edge), pivot (256, 488); the engine puts the pivot on the sand (y inside the bottom 13 %) |
| Water items | pivot = canvas centre (256, 256) |
| Weights | outline **8** units (≈ 6 px in a 952 px tank, about a resident's outline at scale 0.6); inner lines 5–6; stroke-built limbs W + 16 under W (§4) |
| Tones | two per part: base and shade. Shade = the base shifted up 6–12 units and clipped over a shade fill (a shade rim along the lower edge), or a shade band on the right (light from the upper left); at most one white highlight (45–70 %) at the upper left. No gradients on decor (the lamp's glow layer is the one exception) |
| Card | the UI fits each PNG's opaque area (`Image.get_used_rect`) into the 180 px picture of the 232 × 280 card; small items are drawn from the same 512 file. **Water items** (bubble stream, glow jelly lamp) sit on a 192 px water disc (`#A6EDE6` → `#4DB7BC`, no outline) on the card, because their white bubbles and glow vanish on cream (round 1) |

Measured widths (canvas units → % of the tank; design 2.4 in brackets): pebbles 107 → 8.5 (8), seagrass 132 → 10.5 (10), starfish 112 → 8.9 (9), kelp 160 → 12.7 (12), spiral shell 122 → 9.7 (9), bubble stream 108 → 8.6 (8), fan coral 200 → 15.8 (16), brain coral 188 → 14.9 (15), mossy rock 258 → 20.4 (20), anchor 188 → 14.9 (14), glow jelly 168 → 13.3 (14), giant clam 278 → 22.0 (22), treasure chest 252 → 20.0 (20), sea arch 432 → 34.2 (34), coral castle 480 → 38.0 (38). Trophies: 1 to 4 158 → 12.5 (the plinth), kelp crown 176 → 13.9 (scale 1.1), deep lantern 180 → 14.3 (scale 1.2, and the tallest, 355 units).

### 22.3 Backdrops

952 × 1130 at 1:1 (the tank at the 1080 × 1920 base), clipped to the tank's rounded rect (rx 48), the **sand band painted in the bottom 13 %** (from y 983; its wavy crest reaches y 968–992). On a taller screen the engine anchors the backdrop to the bottom and extends the top colour (or scales it; `ui-designer` decides).

| Backdrop | Water (top → bottom) | Far shapes | Sand |
|---|---|---|---|
| Blue Lagoon (default) | `#A6EDE6` → `#7EE0DB` → `#4DB7BC` (the pool water family) | three rays white 12 %, two shimmer lines, a reef ridge and two seagrass clumps `#2E9FA8` 25–30 % | `SAND` `#F3D690`, ripples `SAND_DARK` 45–50 % |
| Sunset Reef | `#FFD9B0` → `#F6A99A` → `#9F7FC4` | a low sun glow white 22 %, two rays, a coral fan and a branch coral `#7E5BB0` 28 % | `#F6DDA8`, ripples `#E2B47A` |
| Deep Blue | `#3FB0E4` → `#1E78C8` → `#0E4FA6` (stops at `DEEP_OCEAN`) | two rays white 9 %, marine-snow specks white 30 %, a light haze band `#7CC8F0` 35 % behind the floor items (round 1; was a dark ridge `#0A2E70` 30 %) | cool `#D8C9A0`, ripples `#A9A07E` |
| Kelp Forest | `#B4EBC9` → `#6CC6A4` → `#2C8E86` | far kelp `#1F7F86` 18 %, two near stems at the walls 30 %; the middle (x 300–650) kept clear | `SAND`, ripples `SAND_DARK` |

Known risk: on Deep Blue the darkest water is 1.7 : 1 against the navy outline, so items there read by their light fills and the residents by their white bubble rims. Round 1: a composite check showed the floor outlines vanishing in the old dark ridge, so the band behind the floor items is now a light haze (about `#3479C0`, 3.0 : 1, computed); the outline is never thinned. `mock_tank_deep_blue_1080.png` checks it: in the round 1 render every floor item and the trophy keep their outline against the band.

### 22.4 Trophies

| Part | Value |
|---|---|
| Plinth (shared) | `M 196 440 H 316 … L 331 478 … H 186 … L 188 446 Z` (x 181–331, y 440–484): `GOLD`, a `GOLD_LIGHT` top lip, a `GOLD_DARK` foot band, a `CREAM` name-plate ellipse (no text), navy 8 |
| 1 Shallows: Golden starfish | a five-arm gold star (R 62) on a stem |
| 2 Sandbar: Sandbar lighthouse | gold tower with two `GOLD_DARK` bands, a glowing `GOLD_LIGHT` lamp room, a dome |
| 3 Tide Pools: Pearl fountain | gold basin of `SKY_LIGHT` water, a pearl (the §19.7 nacre) with two water arcs |
| 4 Open Water: Ship's wheel | eight spokes, rim, knobs, hub, on a post |
| 5 Kelp Reef: Kelp crown | five kelp-leaf points on a band with green gems; whole trophy at scale **1.1** |
| 6 The Deep: Deep lantern | gold cage with cyan glass and a glowing orb; whole trophy at scale **1.2** (the largest) |

Locked trophy card: no art; the engine sets RGB to navy and keeps alpha (the §20.6 shader).

### 22.5 UI icons

| Family | Files | Rule |
|---|---|---|
| One-colour navy (§11, §20.1, §21.1) | `tab_plants`, `tab_coral`, `tab_shells`, `tab_fun`, `tab_backdrops`, `tab_trophies`, `menu_aquarium`, `put_away`, `ad_watch`, `leaderboard_cup` | 128, live area 96, `#2B2D42` only, strokes 8–12, cut-outs by `mask`, gaps ≥ 5 |
| Colour glyph (§20.1) | `place_badge` (green disc, white arrow onto a line), `in_tank_dot` (48, cyan dot), `revive` (cyan bubble, white up arrow), `plus5_drops` (blue drop, gold plus badge; the UI sets "+5"), `chest` (the decor chest, simplified) | token fills, navy outline 6, one white highlight at the upper left, no text |
| Plates | `watch_button_plate` (256 × 136, 9-patch margins 56 / 40), `leaderboard_button` (136, the cup at 0.72) | glass = `CREAM` at 70 %; the Watch plate's outline is navy 4 / gold 6 / navy 4, never the primary gold fill (m4-design 6.3); shadow navy 35 % at offset 8, masked out under the glass |

What tells them apart: Trophies tab = a star on a plinth, leaderboard = a cup on a podium (never the same sign); Revive's bubble is cyan with an arrow, the Pop power-up's is `SKY_LIGHT` with a coral burst; the in-tank dot is cyan, the menu's "new" dots are gold. **No Google or Play Games logo, mark or colour in any file** (m4-design 13.1).

### 22.6 Layers the engine uses

| File | Layers (top-level groups) | Exports |
|---|---|---|
| `bubble_stream.svg` | `vent`, `bubbles` | `bubble_stream.png` (both, for the card), `bubble_stream_vent.png`; the engine rises copies of `bubble_stream_bubble.png` (64) from the nozzle top (canvas (256, 276)) |
| `glow_jelly.svg` | `glow` (radial `GOLD_LIGHT` 55 % → 0, r 170), `lamp` | `glow_jelly.png` (the lamp), `glow_jelly_glow.png` (drawn behind the lamp; the engine pulses its alpha) |
| `tank_frame.svg` | one | drawn over the backdrop, residents and decor; 9-patch margins 64 |

### 22.7 Palette used (all from §7, §19.7, §20.4, §21.5 and `scripts/ui/ui_tokens.gd`, except the values marked new)

| Use | Hex |
|---|---|
| Outline, one-colour icons | `#2B2D42` |
| Plants | `SOFT_GREEN` `#4CCB5A` / `#2E9E3C`, `SEAWEED` `#2FA86B`, weeds `#1F7F86` |
| Corals | `CORAL_PINK` `#FF7A8A` / `#D9586A`, `CORAL_PURPLE` `#A66BE0` / `#8556B3` (new, × 0.8) |
| Stones | `#B9BDC9` / `#9AA0B4`, `#8E9AAF` / `#717B8C`, `CREAM_SHADE` `#F1DDB0` / `SAND_DARK` `#D9B26A`, arch `SAND_DARK` / `#AE8E55` (new) |
| Shells | spiral `#FFBFB2` / `#FF8A73`, band `#E8705C` (new); clam `CREAM` / `CREAM_SHADE`, mantle `OCEAN_BLUE` `#2AA6E0` |
| Starfish | `STARFISH` `#FF9A4D` / `#CC7B3E` (new, × 0.8), dots `#FFCA82` |
| Metal, wood | steel `#D5DCE4` / `#9AA0B4`; `WOOD` `#B9753A`, `WOOD_DARK` `#8B531F`; rope `CREAM_SHADE` |
| Glow jelly | `OCEAN_CYAN` `#6FE3EF` / `#59B6BF` (new), `GOLD_LIGHT` bulb and glow, `SKY_LIGHT` strings, blush `#FF7E9D` 50 %, cap and ring `GOLD` / `GOLD_DARK` / `GOLD_LIGHT` |
| Openings | `DEEP_OCEAN_DARK` `#0A2E70` |
| Trophies and plinth | `GOLD` `#FFC531`, `GOLD_DARK` `#D98A0C`, `GOLD_LIGHT` `#FFE27A`, `CREAM` |
| Backdrops | §22.3 (all new, used only there) |
| Frame | glass rim `#EAF6F8`, white 20–55 % |
| Drop | `OCEAN_BLUE` / `#2288B8` (new) |

### 22.8 Review evidence

`art_src/aquarium/review/`: `review_sheet.png` (every item at tank scale and on a card, the backdrops with the frame, every icon at 128 and 48, the Watch button and the leaderboard button, the L1 candidates), `mock_tank_1080.png` (the tank at 1080 px wide: Blue Lagoon, 5 items and a trophy, 3 residents), `mock_tank_deep_blue_1080.png` (the same on Deep Blue, round 1), `README.md` (files, candidates and why, self-check), `candidates/` (the rejected B options). Both PNGs and every export are made by `art_src/aquarium/tools/export_m4.gd` (Godot `Image.load_svg_from_string`, deterministic); the permission layer refused it for `game-artist` in SOU-175, so the Board runs it. UNVERIFIED until rendered: that every file parses in ThorVG, the look at card size and in the tank, Deep Blue readability, the mask cut-outs at 48 px.

## 23. M5 art: trophies 7 and 8, Plankton bloom, Slack water (SOU-187, PROPOSED until `director` and the Board approve the render)

Items 1 to 6 of `docs/design/m5-design.md` §12.1, plus the slack flat-surface tile. Items 7 to 10 (Events tab icon, band panel headers, event map node, tier headers 7 and 8) are not in SOU-187 and need their own Task. Hand-authored SVG, no image model, nothing copied or traced (§13); each file's header has its geometry and clearances. Review evidence and the A/B candidates: `art_src/levels/events/review/README.md`.

### 23.1 Trophies 7 and 8 (the §22.1 and §22.4 rules, unchanged)

| Trophy | Look | Scale | Painted (units) |
|---|---|---|---|
| 7 Storm Shelf: Storm bell | a ship's bell hanging from a gold yoke (two posts, a crossbar, a finial), clapper under the lip, a cyan wave band across the waist (navy 10 under `OCEAN_CYAN` 5) | **1.25** | 204 × 281 |
| 8 Abyss Gate: Abyss pearl gate | two gold pillars and a round arch with `GOLD_LIGHT` imposts and keystone (cyan gem), the doorway `DEEP_OCEAN_DARK` `#0A2E70` with a white radial glow and three motes, the §19.7 nacre pearl floating in it, a `GOLD_DARK` sill | **1.3** (the largest: widest, tallest, most area) | 214 × 361 |

Same plinth path, gold family, navy 8 scaled, one white highlight. The scale steps are now 1.0 (1–4), 1.1, 1.2, 1.25, 1.3. Trophy 8's pearl is told from trophy 3's by its setting: it floats in a dark doorway, not on a cup over a basin. Exports `assets/aquarium/trophies/trophy_7.png`, `trophy_8.png` (512, the catalogue's art path), made by `art_src/levels/events/tools/export_m5.gd`, which the Board runs.

### 23.2 Bloom and Slack

| Asset | Family | Rule |
|---|---|---|
| `chip_bloom` | colour glyph (§20.1) | four-point sparkle with a small companion sparkle, **`BLOOM_GREEN` `#C9F25C`** (new), a `GOLD_LIGHT` core, navy 6 |
| `chip_slack` | colour glyph | a water slab with a **dead-flat** `SKY_LIGHT` surface band over `OCEAN_BLUE`, one `#2288B8` depth line, navy 6. No hump anywhere (`rule_tide` has three, the Wave power-up curls) |
| `rule_bloom`, `rule_slack` | one-colour navy (§11) | the same two shapes in navy; the slack slab has a masked flat surface cut and a flat "calm" line above it |
| `score_x2_badge` | colour glyph | a gold pill plate, `GOLD_DARK` lip, navy 5; **the UI sets "×2"** (no text in art) |
| `tide_pause_mark` | colour glyph, 48 | cream disc, navy 4, two navy bars 5 apart; never a button |
| `bloom_glow` | water language (§21.1) | vertical gradient only (stretch to the water rect); `#C9F25C` 25 % at the floor → `#E4FA8C` 14 % → 0 at the surface. **The 25 % cap is baked in:** the engine animates alpha 0 → 1 and never above |
| `bloom_mote` | water language | 32 px radial glow, white core → `#C9F25C` → 0; no rim, so it is never a bubble |
| `golden_pop` | effect | open ring and eight separate rays, `GOLD` / `GOLD_LIGHT` on a `GOLD_DARK` edge (gold alone is weak on the light pool water); no navy, no text |
| `slack_surface` | water language | 128 × 32 tile, repeat in x: a straight white 85 % line and a white 22 % → 0 sheen. Not the limit line: never red, never at its height |

Chip colour rule (m5-design §5.3): neither chip uses white, limit red `#FF5C5C`, timer gold `#FFC531`, warning orange `#FF7A00` or marker magenta `#D03FF0`; both read without colour by shape (a tall star vs. a wide flat slab). No VFX wears a bubble and none is a pool piece.

### 23.3 Exports and engine notes

- Game layer: `assets/levels/events/{bloom_glow,bloom_mote,golden_pop,slack_surface}.svg`. UI: `assets/ui/art/m5/{chip_bloom,chip_slack,rule_bloom,rule_slack,score_x2_badge,tide_pause_mark}.svg`. Byte copies of the sources, imported without error.
- Draw order (for `ui-designer` / `gameplay-programmer`): glow and motes over the water and pieces, **under** every telegraph, the timer ring, the goal pill and Next; `slack_surface` with texture repeat on.
- Reduce Motion: chips and the badge stay; glow becomes a still fade; motes and the pop are cut (m5-design §3.4, §8.2).

### 23.4 Palette additions

| Use | Hex |
|---|---|
| Bloom chip, glow floor, mote edge (new) | `#C9F25C` `BLOOM_GREEN` |
| Glow middle, mote ring (new) | `#E4FA8C` `BLOOM_LIGHT` |
| Abyss doorway | `#0A2E70` (`DEEP_OCEAN_DARK`) |
| Everything else | existing tokens (§20.4, §21.5, §22.7) |

UNVERIFIED until the Board renders `export_m5.gd`: the look at target size, the dark-shape test of 7 and 8 among 1–6, the glow over a marker and a gust arrow (`art_src/levels/events/review/bloom_slack_water_1080.png`).

## 24. Power-up button icon (SOU-191, PROPOSED: the Board picks one of three)

The round power-up button under Next (m2-design §6.4 and §8.2) currently draws a four-point gold sparkle in code. It reads as a star (rating or favourite). Three candidates replace it. They are colour glyphs (§20.1) and follow the §20.2 rules. Sources and the full geometry are in `art_src/icons/powerup_button/` (see its `README.md`). The exports are byte copies in `assets/icons/powerup_button/`.

| Candidate | Look | Two tones |
|---|---|---|
| A `powerup_button_a_pouch` | a drawstring pouch, a gold cord, a frilled top and one small sparkle; no handle, so it is not the Shop bag | `WOOD_LIGHT` / `WOOD`, cord `GOLD`, sparkle `GOLD_LIGHT` |
| B `powerup_button_b_shell` | an open clam holding three orbs in the Pop, Shrink and Wave colours | `SAND` / `SAND_DARK`; orbs `CORAL_PINK`, `CORAL_PURPLE`, `OCEAN_BLUE` |
| C `powerup_button_c_wand` | a gold bubble wand with two bubbles drifting up-left | `GOLD` / `GOLD_DARK`, film and bubbles `SKY_LIGHT` |

- **Icon disc:** the button draws the icon at **104 px** (`SLOT_ICON`) and centres it. Everything painted stays inside a circle of **r 48 canvas units** (39 px), 8 px inside the 12 px meter ring, as the old sparkle did. It never reaches the "owns any" dot (top right) or the gift dot (top left).
- **Kept apart from:** the star and sparkle, Pop, Shrink, Wave, the Shop bag, the coin scallop, the daily chest, the NEW seal, the gift ribbon and the Pearl. The README lists each candidate's remaining risk.
- **Engine note for the follow-up Task:** load the chosen SVG as a texture drawn centred at 104 × 104 in place of `_draw_sparkle`. Dimming and the grey tint already apply to the whole body. No palette additions; every colour is an existing token.

UNVERIFIED until the Board runs `art_src/icons/powerup_button/tools/render_review.gd`: the look at 132 px and at 48 px on the sky, and the dark-shape test (`art_src/icons/powerup_button/review_sheet.png`).

## 25. Living pool background (SOU-193, PROPOSED until `director` and the Board approve the render)

Board decision 2026-12-09: the pool background has to feel alive. It gets four elements: light (rays and caustics), far swimmers, swaying floor plants in near and far layers, and one scene per climb tier. The endless game keeps the standard scene. This section covers the **art**. A follow-up Task animates the layers and wires them in place of the code-drawn water, rays, fish and floor in `scripts/game/pool_view.gd`. Sources are in `art_src/pool_bg/`, and `art_src/pool_bg/README.md` lists every file. Exports are byte copies in `assets/pool_bg/` with Godot `.import` sidecars, the same as §21 and §23. All art is hand-authored SVG, with no image model and nothing copied or traced (§13). Each file's header gives its geometry, colours and pivot.

### 25.1 Family rule: the background never competes with a piece

| Rule | Value |
|---|---|
| **Outline** | **No navy `#2B2D42` anywhere in the background.** Only pieces and UI carry it. Near pieces have a thin edge (4–5) in a darker shade of their own colour. Far and mid layers have no edge |
| **Far** | flat tints at 15–45 % opacity, no outline, no detail; nothing above y 900 (pool-local) except at the walls |
| **Mid** | the §22.7 decor tokens mixed 40–45 % toward the water at the floor, static, at most 216 px above the floor at the walls and 90 px in the middle (x 330–680) |
| **Near** | full tokens, two tones, only in the side bands (x 0–260 and 740–1000), each plant its own sprite |
| **Busy and bright** | only near the floor and the walls: glows, caustics, near plants. The play area (x 200–800, y 0–1150) holds only the water gradient, the rays, specks and the swimmers |
| **Readability floor** | no tier's water is darker than the standard pool floor `#1257B3` (2.0 : 1 to the navy outline) in the play area. The Deep, Storm Shelf and Abyss Gate are dark at the **walls** (vignettes) and on the floor, never behind the pile |
| **Not a piece** | no swimmer, plant or glow has a bubble, a face or a navy outline. Swimmers are flat and tinted toward the water |

### 25.2 Layers and draw order (back to front)

Pool-local coordinates: the water rect is 1000 × 1500 at the 1080 × 1920 base. x 0 is `left_x` 40, y 0 is `wall_top_y` 360, y 1500 is `floor_y` 1860, and the floor corners have r 36. The engine clips the layers to the water body, extends the top row when the surface tilts, and scales everything with `pixels_per_unit`.

| # | Layer | File(s) | Canvas, place | Per scene |
|---|---|---|---|---|
| 1 | water | `<scene>/water.svg` | 1000 × 1500, opaque, at (0, 0) | yes |
| 2 | far | `<scene>/far.svg` | 1000 × 1500, transparent, at (0, 0) | yes |
| 3 | swimmers | `swimmers/*.svg` | own canvas, pivot = centre; the engine moves them across slowly, ≤ 2 on screen | tint (25.6) |
| 4 | rays | `light/sun_rays.svg` | 1024 × 1536, tiles in x; slow slide in x and alpha pulse | tint (25.6) |
| 5 | mid | `<scene>/mid.svg` | 1000 × 1500, transparent, base lines at y 1470 | yes |
| 6 | sand | `shared/sand.svg` | 1000 × 72, bottom-left on (0, 1500); the body is the bottom 56 px (`SAND_HEIGHT`) | tint (25.6) |
| 7 | caustics | `light/caustics.svg` | 512 tile, tiles in x and y; on the sand and the water below y 1180, faded in over 140 px; two copies scrolling apart | tint (25.6) |
| 8 | near | `near/*.svg` | own canvas, **pivot = bottom centre**, base at y 1468; sway about the pivot | placement (25.4) |
| — | *pieces, effects, HUD* | | | |
| 9 | frame | `shared/frame.svg` | 1088 × 1564, top-left at (−44, −12); the glass exactly as `pool_view.gd` draws it | never tinted |

`<scene>` is `standard/` or `tiers/<n>_<name>/` (`1_shallows`, `2_sandbar`, `3_tide_pools`, `4_open_water`, `5_kelp_reef`, `6_the_deep`, `7_storm_shelf`, `8_abyss_gate`). Rays, caustics and swimmers are **white sources** (swimmers use one second tone, `#D5DFE8`). The engine sets their colour and alpha with `modulate`.

### 25.3 Scenes

| Scene | Water (top → 40 % → floor) | Far | Mid | Light |
|---|---|---|---|---|
| Standard (endless) | `#8BEAF5` → `#2DB4E6` → `#1257B3` (today's in-game stops) | reef ridge with two spires at the walls, haze, far fan and stalks `#0B4E97` 20–30 % (candidate A) | rocks, coral mounds, branch coral, mid seaweed | sun glow 12 %, rays full |
| 1 Shallows | `#BFF3FA` → `#6FD6F0` → `#2E9BD6` | pale sand dunes `SAND` 18–26 %, far grass | sand mound, starfish, pale rock, shell | brightest: glow 18 %, rays and caustics strongest |
| 2 Sandbar | `#CDF3EA` → `#82D8D4` → `#3FA6C0` | three flat sandbars `#F6DDA8` 24–36 %, three old pilings | sand ridge with ripples, half-buried driftwood, shells | warm |
| 3 Tide Pools | `#A9EEF0` → `#4FC6D8` → `#2389B0` | flat-topped rock shelf with two far pools | rocks with rock pools and small anemones | clear |
| 4 Open Water | `#8FDDF8` → `#2AA6E0` → `#1660B8` | two shelves falling away to a deep gap, marine snow | sparse: one low rock per wall | the whale swims here |
| 5 Kelp Reef | `#B4EBC9` → `#57C3A6` → `#1F7F86` | far kelp stalks at both walls (middle kept clear), reef ridge | rocks with short kelp | green-gold, rays 0.6 |
| 6 The Deep | `#3A8FD0` → `#1B6BC0` → `#1257B3`, wall vignette `#0A2E70` 30 % | dark ridges, cyan glow points, marine snow | dark rocks, glowing pods, tube worms | dim: rays 0.3 cyan, glows |
| 7 Storm Shelf | `#8FBFCC` → `#4D8EAA` → `#2A5F86`, overcast `#2B3F55` 18 % at the top | broken shelf, churn streaks white 8 %, churned silt | tilted slabs, grass leaning right, debris | rays 0.15 grey, caustics faint |
| 8 Abyss Gate | `#4C80CC` → `#2C62BA` → `#1A55B0`, wall vignette `#0A1E50` 35 % | trench, a far stone gate (echoes trophy 8) with a violet-cyan doorway glow, bioluminescent motes | dark rocks, cyan strands, violet pods | no rays; light from glows |

Measured against the navy outline (WCAG luminance, by hand): the darkest floor stop is 2.0 : 1 (standard, The Deep, Storm Shelf), 1.95 : 1 (Abyss Gate), 2.4–4.4 : 1 elsewhere, and the darkest top is 3.4 : 1 (Abyss Gate). Pieces read by their fills and their white bubble rims, as at the bottom of today's pool.

### 25.4 Near pieces (sway sprites) and placement

| Piece | Canvas | Look |
|---|---|---|
| `seaweed_tall` | 120 × 340 | two blades `SEAWEED` / `SOFT_GREEN_DARK`, edge `#1F7A4C`, light vein |
| `seaweed_short` | 100 × 200 | three blades `SOFT_GREEN`, edge `SOFT_GREEN_DARK` |
| `kelp_ribbon` | 140 × 460 | wavy stalk, seven almond leaves, two float bulbs, `KELP` family (new, 25.7) |
| `grass_tuft` | 120 × 110 | five tapered blades |
| `coral_fan` | 180 × 180 | `CORAL_PINK` fan with lattice; slow lean only |
| `coral_branch` | 140 × 170 | `CORAL_PURPLE` stroke-built branches (§4 W + 10 under W); tiny lean |
| `glow_anemone` | 140 × 130 | cyan body and tentacles with `SKY_LIGHT` beads and its own halo; alpha pulse; never tinted |
| `tube_sponge` | 120 × 160 | three `STARFISH` tubes; static |

The pivot of every piece is the bottom centre of its canvas. The engine sinks the base into the sand and draws pieces at 0.45–0.85 scale, with a sway of ±4–8°, 2.5–4 s per cycle and phases offset. The placement of each scene (x of the pivot, scale, flip) is in `_scenes()` of `art_src/pool_bg/tools/render_review.gd` and in the README. For example, the standard scene uses seaweed_tall 36 / 0.62, coral_fan 100 / 0.5, seaweed_short 152 / 0.7, grass_tuft 250 / 0.6, then grass_tuft 740 / 0.5 flipped, seaweed_short 836 / 0.6 flipped, coral_branch 900 / 0.55 and seaweed_tall 964 / 0.7 flipped. No near piece stands in x 260–740.

### 25.5 Swimmers

`fish_school` (4 fish, 220 × 120), `turtle` (side view, 160 × 110), `jellyfish` (90 × 150), `ray` (manta from above, 240 × 120) and `whale` (420 × 140). All face right, are white with one second tone `#D5DFE8`, flat, and have no eye, mouth, bubble or outline. They are told apart from the pieces by view (side view turtle against the top-view Turtle piece; a slim far whale against the chubby Whale and Blue whale) and by tint (always toward the water, at 14–28 % alpha).

### 25.6 Engine tints per scene (`modulate`; white = none)

| Scene | Near | Sand | Swimmers (colour, alpha) | Rays (colour, alpha) | Caustics (colour, alpha) |
|---|---|---|---|---|---|
| Standard | white | white | `#0B3D7E`, 0.16 | white, 1.0 | white, 0.35 |
| 1 Shallows | white | white | `#1A6FA8`, 0.16 | white, 1.0 | white, 0.45 |
| 2 Sandbar | white | white | `#2A7F94`, 0.16 | `#FFF6E0`, 0.9 | white, 0.45 |
| 3 Tide Pools | white | `#E8F0F0` | `#1F5F80`, 0.16 | white, 0.8 | white, 0.4 |
| 4 Open Water | white | `#E0ECF4` | `#0B4E97`, 0.2 | white, 0.8 | white, 0.3 |
| 5 Kelp Reef | white | `#E0F0D8` | `#1F5F50`, 0.18 | `#F2FFE0`, 0.6 | `#F2FFE0`, 0.3 |
| 6 The Deep | `#8FB0D8` (not the anemone) | `#8FA8CC` | `#6FE3EF`, 0.22 | `#9FD8FF`, 0.3 | `#6FE3EF`, 0.12 |
| 7 Storm Shelf | `#B8C8CC` | `#B0BCC0` | `#1E3F5C`, 0.2 | `#D8E4EA`, 0.15 | white, 0.1 |
| 8 Abyss Gate | `#7F90C8` (not the anemone) | `#7F8EC0` | `#8FD8FF`, 0.24 | none | `#B48CFF`, 0.1 |

Swimmer sets: the standard scene uses all five. Tier 1 uses fish and turtle, 2 fish and ray, 3 fish and jellyfish, 4 whale, ray and fish, 5 fish and turtle, 6 jellyfish and whale, 7 fish and ray, 8 two jellyfish and the whale. **Reduce Motion:** the layers stay, the sway, drift and scroll stop, and the rays and caustics hold still at the alpha above.

### 25.7 Palette additions

| Use | Hex |
|---|---|
| Kelp (new) | `KELP` `#8DB43A`, `KELP_SHADE` `#6E8C2C`, `KELP_DARK` `#5E7A24`, `KELP_LIGHT` `#B5D26A` |
| Abyss glow (new) | `ABYSS_VIOLET` `#B48CFF`, pod core `#E6D8FF` |
| Swimmer second tone (new) | `#D5DFE8` |
| Tier water stops, mid-layer mixes, vignettes (new, used only here) | 25.3 and each file header |
| Everything else | existing tokens (§7, §20.4, §21.5, §22.7) |

### 25.8 Review evidence

`art_src/pool_bg/tools/render_review.gd` (task-local, deterministic) renders `art_src/pool_bg/review/review_sheet.png`. The sheet holds the 9 scenes at 1080 × 1920 behind eight real pieces (blue whale, dolphin, puffer, clownfish, turtle, shark, shrimp, crab), the standard scene with candidate B, the layer breakdown, the near pieces and swimmers at 1:1, and the caustics tile 2 × 2. The script also writes `scene_<id>_1080.png` for each scene. The permission layer refuses `godot --script` for `game-artist`, so the Board runs it.

**UNVERIFIED until it is rendered:**
- the look at target size;
- piece readability over every scene, especially the blue whale on The Deep and Abyss Gate, the shark on Storm Shelf and the turtle on Kelp Reef;
- the caustics and ray seams.

The Godot import of all 44 exports ran with no error or warning.

## 26. App icon v2 (SOU-196, PROPOSED: round 4, the Board's own icon art; Board approval pending)

Board decision 2026-12-09: the launcher icon is redesigned. The §11 whale icon (SOU-109) stays in the game until the Board approves the new one; a follow-up Task then switches the export preset. Sources, the build steps and the review method are in `art_src/app_icon_v2/` (see its `README.md`). The exports are byte copies in `assets/app_icon_v2/board_final/`, with `.import` sidecars.

**Round 4 icon `board_final`** (Board, "Send back SOU-196", 2026-12-09): the Board supplied the final art, `board_final/board_icon_final.png` (1254 × 1254, full bleed, sha256 `aa9845bf…`), to be used **as the icon, not redrawn**. It shows a smiling blue whale in a big glossy bubble with a white spout, and smaller bubbles holding a clownfish, a jellyfish and a turtle. Behind them are bright water with light rays, fish silhouettes, coral, seaweed, a starfish and sand. It is **Board-supplied art**: the game-artist did not make it and records no provenance for it beyond "Board-supplied". The game-artist's work is to fit it to the launcher formats:
- **Adaptive background** `background_432.png`: the image scaled to 360 × 360 (Lanczos) and placed at (−9, 18), so the whole whale (mouth, spout, fluke, belly and fin) lies inside the safe circle r 132. The whale needs a 0.287 scale for that, so the image does not cover the 432 layer. The margins are filled from the image's own colours: its edge rows and columns are stretched outward and fade into an 8 × 8 average of the image, and a 2 px feather hides the seam. Inside the visible 72 dp window the fill shows only along the right edge (x 351 to 360), as a continuation of the water colour there. The streaks lie in the margin outside that window.
- **Adaptive foreground** `foreground.svg`: empty and transparent (the Board's brief).
- **Monochrome** `monochrome.svg`: hand-authored. It is a simple whale silhouette with a two-lobed spout, at the same place, size and pose as the whale in the background, with the eye and the open mouth cut out as holes.
- **Store** `store_512.png` and **legacy** `legacy_192.png`: the whole image scaled down (Lanczos), full bleed.

The Board's art replaces the earlier rules for this icon where they differ: it is a bitmap, not hand-authored SVG; it does not use our production creatures or navy-only outlines; and it keeps the coral, sand and fish that round 3 left out. The rules below stay the default for any icon the game-artist draws.

**Direction record.**
- **Round 1** (`a_spout` whale spout splash, `b_merge` clownfish-to-puffer merge burst, `c_pile` creature pile; commit `21b98fc`): `director` approved the direction and content. **Rejected by the Board, 2026-12-09** ("Send back both"): "another icon, more distinctive; it does not have to be built from the game's creatures". Round 1 is kept in git history only.
- **Round 2** (`a_bubble` ocean bubble with a curling wave, `b_splash` splash crown, `c_merge` two bubbles merging; no creatures; commit `3395eda`): the game-artist recommended C. **The Board picked A** ("Pick A", 2026-12-09), then **sent the task back** ("Send back SOU-196", 2026-12-09: "round 2 not right"), with a reference image and the brief for round 3. Round 2 is kept in git history only.
- **Round 3:** one icon, `whale_bubble`, built to the Board's written brief: the blue whale in a big glossy bubble with a spout, at most two small creature bubbles, bright water with rays and tiny bubbles, our production creatures, no text, and none of the reference's coral, sand, rocks or fish silhouettes. The reference image (`game-studio-workspace/handoff/tide-merge-icon-ref/board_icon_ref.png`) lies outside the Task Workspace, and the game-artist could not open it. Nothing was copied from it. The game-artist's choices where the brief leaves room: the **blue whale** creature (size 11, azure) rather than the size-10 whale, because the brief names it; the **clownfish and turtle** for the small bubbles (there is no jellyfish creature file); the spout inside the hero bubble, which uses the room above the blue whale's slim body. The optional 1024 × 500 feature graphic was not made. **Sent back by the Board, 2026-12-09** ("Send back SOU-196": "the current icon is too ugly"; the icon need not use the game's creatures). Round 3 is kept in git history only (`3d9eee6`).
- **Round 4:** the Board's own art `board_final`, fitted as above. Decided by: **pending**. The Board approves or sends back, and the decision is recorded here.

**Rules for every app icon** (they apply to the chosen one and to later variants):
- **Layers.** Adaptive background (full bleed, opaque) and foreground (transparent) at 432 × 432 (108 dp). Everything that matters lies inside the safe circle r 132 around (216, 216) (264 × 264, 66 dp). Decoration stays inside r 144, the area any launcher mask shows. Each foreground header lists the distance of every extreme point from the centre.
- **Monochrome** (Android 13+ themed icons): white on transparent, same canvas and safe zone. It is a solid glyph of the foreground: the outlines are included (as white strokes, or by growing the shape by half the outline), the one key detail is cut out with an even-odd hole (eyes, mouths, the eye of a curl, a sparkle), and separate parts keep gaps of 8 px or more. No gradients, no opacity.
- **Store icon** (changed in round 2, for the Board to confirm with the pick): 512 × 512, full bleed: the two adaptive layers drawn together in their 432 coordinates, framed on the centre 80 dp (viewBox `56 56 320 320`, scale 1.6). The mark is then as large as on the phone, with 4 dp of extra room on each side for Play's corner rounding. Round 1 scaled the whole 108 dp, which left the mark at about 60 % of the icon. The PNG for Play is rendered from it.
- **Icon bubbles:** the §2a look at icon weight: a white gloss arc at 10 o'clock (13 to 14 px at 432) with a dot, a soft reflection and a light interior. Unlike the in-game bubble, an icon bubble has a navy rim (12 px on the hero bubble, 6 on small ones), so that it holds its shape at 48 px on any wallpaper. **Creatures**, when an icon uses them, are the production v7 files copied verbatim as `<symbol>`s; an icon never redraws a creature.
- **No text.** Navy `#2B2D42` is the only outline colour, and the colours are UI tokens and §16.5 rows. No filters, masks or embedded images (Godot's SVG loader exports them).

**Review evidence.** `art_src/app_icon_v2/tools/render_review.gd` (task-local, deterministic) renders `art_src/app_icon_v2/review/review_sheet.png`. Since round 4 it reads the bitmap background (`board_final/background_432.png`, exactly 432 × 432) and no longer writes the store PNG, which comes from the Board's image. The sheet shows the icon at 512, 192, 96 and 48 px, in circle, squircle and rounded-square masks, on light and dark wallpapers, then on a home-screen row with two neutral placeholder game icons and the current icon, then as a themed icon. Every layer is rasterised at 432 px or a whole multiple of it (the round-2 fix for the "cut off on one side" previews), composed and masked at that resolution, and only then scaled down. The permission layer refuses `godot --script` for `game-artist`, so the Board runs it.

**Round-4 evidence** made by the game-artist with `art-ops.py`: `art_src/app_icon_v2/review/board_final_safe_zone.png` (the 432 background, darkened outside the safe circle r 132) and `board_final_preview_light.png` / `board_final_preview_dark.png` (store 512 shown at 200, the circle-masked launcher icon at 192, 96 and 48 px, and the legacy 192). **UNVERIFIED until the Board renders the sheet:** the squircle and rounded-square masks, and the monochrome glyph, which no allowed command can rasterise.

## 27. Skins: creature sets (SOU-202, M6-04; PROPOSED until `director` and the Board approve the render)

The art standard for creature skin sets. The rules are `docs/design/m6-design.md` 4.1, 4.2 and 4.8; this section says how the art meets them. Pool themes and merge effects have their own sections (M6-05, M6-05b).

### 27.1 What a set is (D2, D3)

- **One set covers all 11 creatures** and is a **recolour plus at most one overlay** on the production drawings. It uses the same paths, so the silhouette, the size, the reach and the outline are the Classic ones by construction (C1 to C3). No redraw, no accessory, no new shape outside the body.
- **Only the `base` layer is skinned.** `bubble_back`, `bubble_front`, `eyes_open` and `eyes_closed` stay Classic's. The face does not change: the blush, the tongue and the eye colours are kept, so every set keeps each species' expression.
- **Never recoloured:** the outline `#2B2D42` (colour and width), white (catch-lights, clownfish bands, shark teeth, spouts), the tongue `#FF8FA3`, and every colour of the `*_blush`, `*_sclera`, `*_iris` and `*_lid_shine` gradients.
- **The recolour.** The set names a target **skin base** for each creature. Every other colour of the drawing (the §16.5 light, deep and ao tones, the belly, the plates, the grooves, the legs, the tail gradients) gets the same HSV change that takes the Classic base to the skin base: the hue is added and the saturation and value are scaled. So the ramp of §16.5 keeps its structure (light top-left, base dominant, deep bottom-right, the same ambient shade) and only changes its colour.
- **Base-colour limits (C4, C5, C7).** Hue within ±25° of Classic. Relative luminance within ±0.15. At least 3:1 against the outline, so no dark skin exists. The shark stays grey (saturation 0.35 or less). Neighbouring sizes keep a CIE76 ΔE of at least 20, or 0.8 × Classic's own minimum: Classic's whale and blue whale are only 16.4 apart. The greyscale order of neighbours must stay readable: aim for an L\* step of 8 or more. No near-white base.
- **The overlay** is one of:
  - **a pattern (C6):** marks at least 10 final units across, in a lighter tone of the base (ΔE 30 or less), never a straight band. It is drawn **under the ambient shade**, inside the body clip, so the creature's light falls on it;
  - **a light edge:** a highlight shape, not a pattern. It is a band 6 to 10 final units wide just inside the outline on the lower right, drawn over the shade and under the outline.
  
  Either kind keeps 2 final units clear of every eye ring (C8) and keeps off the mouth, the blush and the signature features.

### 27.2 Files and the export step

- **Overlay sources:** `art_src/skins/<set_id>/<species>.svg`, one for each of the 11, hand-authored, in creature units (cu). The root `<svg>` carries:
  - `data-species`;
  - `data-classic-base`, the §7 base;
  - `data-skin-base`;
  - `data-tint-mix`: how far the overlay tint is mixed toward white.

  The body holds optional `<defs>` and either `<g id="skin_under_shade">` (a pattern) or `<g id="skin_over_shade">` (an edge). Overlay colours use only the token `#FF00F1` (replaced by the tint) or white. The header comment gives the base values and the placement checks.
- **Exporter:** `tools/export_skins.gd`, the skin variant of `tools/export_creatures.gd`. It recolours the Classic SVG and inserts the overlay: the pattern before the body's `*_ao` element, the edge before the body outline. It then renders `details_back + body + details` to `assets/skins/<set_id>/<species>_base.png` (512 × 512, pivot (256, 256), facing right), preflights C1, C2, C4 to C7 and C9, and exits 1 on any failure. Run from the repository root, then import:
  `godot --headless --path . --script res://tools/export_skins.gd -- --review art_src/review/<TASK-KEY>`
  `godot --headless --path . --import`
- **Review sheets** (written by the same command into the review folder):
  - `ladder_game_size.png`: Classic and each set at game size, plus a greyscale copy;
  - `ladder_small.png`: 64 px and 48 px collider ladders on the top and bottom water tones, with candidate B (no hue shift);
  - `closeup_192.png`: every creature at a 192 px sprite;
  - `pile_1080x1920.png`: a mock pool of mixed sizes with Buoy, Pearl and Jellyfish;
  - `preflight.txt`: the numbers.
- The Classic sources are never edited for a skin. If a Classic drawing changes, re-running the exporter updates every set.

### 27.3 The two wave-1 sets

**Candy Shore** (`cs_candy_shore`): pastel. Saturation is about 0.6 to 0.7 of Classic's, lightened within the luminance limit, with hues turned toward warm pink (shrimp, octopus) and mint (plankton, turtle, dolphin). Pattern: round **sprinkle dots** (r 9 and r 11 cu; 15.3 and 18.7 final units across), the base mixed 50 % toward white, placed by hand at 4 to 10 per creature.

| # | Species | Classic base | Candy base | Neon base |
|---|---|---|---|---|
| 1 | plankton | `#9BE564` | `#A0F59D` | `#A0F224` |
| 2 | shrimp | `#FF8A73` | `#FFA8BB` | `#FF708D` |
| 3 | crab | `#F0533A` | `#F2886D` | `#FF4326` |
| 4 | clownfish | `#FF9F1C` | `#FFBC70` | `#FF9900` |
| 5 | puffer | `#FFD23F` | `#FFE97A` | `#FFE01A` |
| 6 | turtle | `#4CBB6C` | `#7ACCAA` | `#21D94F` |
| 7 | octopus | `#9B5DE5` | `#B980D6` | `#BE3DFF` |
| 8 | dolphin | `#86C5F0` | `#A1DAE6` | `#40CFFF` |
| 9 | shark | `#8E9AAF` | `#AFB1CC` | `#969BD6` |
| 10 | whale | `#6577D8` | `#8189CC` | `#776BFF` |
| 11 | blue whale | `#1E88E5` | `#56ACD8` | `#1AA0FF` |

**Neon Reef** (`cs_neon_reef`): saturated (value raised to full where Classic had less, saturation raised as far as the luminance and contrast limits allow), with hues turned toward lime (plankton, puffer), violet (octopus, whale, shark) and electric blue (dolphin, blue whale). Overlay: the **light edge**, a 34 cu stroke of the creature's own lower-right outline segment (copied from the Classic path; split by de Casteljau where the eyes sit low), clipped to the body. The clip keeps 17 cu and the outline covers 8, so the band is 9 cu (7.65 final units). It uses a box gradient that fades it in and out (opacity 0 / 0.9 / 0.9 / 0) and the base mixed 60 % toward white.

Choices inside the rules (D15):
- The Candy crab stays coral, not pink, so it stays apart from the pink shrimp.
- The Candy whale is the darkest of its set, as in Classic.
- The Neon shrimp is the one base below Classic luminance (−0.06): a saturated pink cannot keep it.
- In Neon, the whale is pushed toward violet and the blue whale toward cyan, so Classic's closest pair is far apart.
- The Neon octopus is the most saturated violet that keeps 3:1 to the outline.

All base values were hand-computed. The exporter recomputes them, and `preflight.txt` holds the measured numbers.

### 27.4 Checklist for every new set (m6-design 4.8)

| Check | How it is met here |
|---|---|
| S1, S9 silhouette | same paths; the exporter reports the alpha XOR against Classic (expected 0) |
| S2 reach and eyes | same paths (reach as Classic); overlay placement hand-checked against the eye rings in each header (C8) |
| S3 outline | never recoloured; overlays sit under the outline |
| S4 hue, luminance, grey, 3:1 | exporter preflight |
| S5 chain ΔE | exporter preflight, with Classic's own calibration |
| S6 pattern | one pattern, tint ΔE by the exporter; mark size and no band by construction |
| S7 not a special | no red-and-white banding, no near-white base (exporter), no translucency (alpha as Classic) |
| S8, S10, S11 | review sheets (`ladder_small`, `ladder_game_size`, `pile_1080x1920`); the 2400 and 2640 screens need the engine (M6-07) |
| S12 human test | after integration, on the phone |

### 27.5 Review evidence

Evidence lives in `art_src/review/SOU-202/`. The permission layer refuses `godot --script` for `game-artist`, so the Board runs the exporter. **UNVERIFIED until it is rendered:**
- the PNGs;
- the preflight numbers;
- the look at target size;
- the pattern and edge rendering in Godot's SVG loader. The production creatures already use nested clips; a gradient on a stroke is new in these files.
