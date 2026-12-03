# Tide Merge — Style Sheet (v5)

Status: the style (v4.1) is **approved** by the Board (2026-12-03, SOU-108, PR #3) and is the render standard. v5 (SOU-109) adds the eight remaining creatures, the M1 UI icons and the Android app icon under the same rules; the v5 additions are in review (`director`, then Board).

Source of truth for the look of every creature, the pool and the HUD. Swatches: `art_src/style/palette.svg`. Creatures: `art_src/creatures/` (all 11). Icons: `art_src/icons/`. Mocks and sheets: `art_src/mockups/`.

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

Measured maxima of the eight v5 creatures (each file's header lists the full set): plankton 218 (tail cap; hair 217), clownfish 213 (lower tail lobe; dorsal 204), puffer 214 (tail fin tips; spikes 212), turtle 216 (nose; flipper tips 211), octopus 217 (middle tentacle caps), dolphin 218 (beak tip; flukes 217), shark 215 (upper tail tip; dorsal 212), blue whale 218 (upper fluke lobe, spout). Reach in the feature-free directions is ≥ 180 everywhere except these **recorded exceptions** (all in directions where a feature sits next to the gap): clownfish lower-left 178 (tail root); dolphin bottom 170 (the pectoral fin reaches 190 there), lower-right 177-180, upper-right 176, upper-left ~160; shark upper diagonals 158-162 (snout wedge and dorsal base) and lower-right 174; blue whale top 164 (as the whale) with the spout above, upper-left diagonal 182 only with the dorsal fin. All distances computed by hand from the geometry (no rasteriser is allowed for `game-artist`); the PNG previews are rendered by the Board.

## 3. Species shapes (what makes each one itself)

The body is the species' real shape, chibi-fied: head and body merged into one chubby mass, limbs short and thick, no thin parts under 8 units. One or two signature features per species, never more.

| # | Species | Body mass | Signature features | Status |
|---|---|---|---|---|
| 1 | plankton | round teardrop mass (circle r 178) | short wavy tail below (behind), two hair tips above (behind, half weight) | **production** |
| 2 | shrimp | fat curled "C" opening to the right: head cap at the top, back down the left, tail cap at the bottom | three-lobe fan tail at the tail cap, two antennae swept back over the head, two soft segment bands on the back | **production** |
| 3 | crab | wide flat oval, 384 × 264, touching the collider on both sides | two big pincer claws on top (wedge notch opening outward), three short legs per side reaching the collider at the bottom | **production** |
| 4 | clownfish | round plump ellipse 360 × 336, nose on the collider | big rounded dorsal fin (behind), rounded two-lobe tail (behind, merged), round pectoral (in front); two white bands with 8-unit dark edges (colour only, clipped) | **production** |
| 5 | puffer | ball, circle r 176 | ring of 10 short spikes (every 30°, 90° gap at the tail, behind, half weight), small tail fin (behind), round pout in the highlight tone instead of a mouth line | **production** |
| 6 | turtle | round shell seen from above (circle r 172, centred 20 left) with a big round head in front of it on the right (own outline; the eyes sit on the head) | four flippers at the diagonals and a stub tail (behind); shell plates in highlight tone (colour only; the 10 o'clock plate is the gloss) | **production** |
| 7 | octopus | round head on top, ellipse 356 × 300 | six thick tentacles curling down and out (behind, outline stroke 52 under base stroke 36, drawn one by one from the outer pair inwards so each lies in front of its neighbour with its own outline) | **production** |
| 8 | dolphin | arched bean: high back, flatter belly, slim tail stalk (one smooth cubic path) | long narrow beak (in front, the mouth line runs inside it), falcate dorsal fin (behind), flukes (behind, merged), pectoral fin hanging below (in front); lighter belly | **production** |
| 9 | shark | wide oval with a pointed nose (130° corner, the only corner on any body) | tall triangular dorsal fin (behind), crescent tail with a bigger upper lobe (behind), triangular pectoral (in front); lighter belly, row of three white teeth under the mouth line (colour only) | **production** |
| 10 | whale | big round blob filling the collider (nose, bottom and diagonals), flat crown for the spout, tapering to the tail root at the left | fluke behind, leaf-shaped flipper on the lower-left, wide smile, three spout drops; lighter belly with two groove bands | **production** |
| 11 | blue whale | flat-headed loaf: flat top line from the head corner back to mid-body, square-ish rounded front, long back sloping to a slim tail stalk, full belly (354 × 330) | wide fluke (behind, merged), small dorsal fin far back (behind), four-drop spout, long mouth line; lighter belly with two groove bands (colour only) | **production** |

Species that are long (dolphin, shark, blue whale) are drawn shorter and fatter than life so they fill the circle; their recognisability comes from the fins, nose and tail, not from length. The whale / blue whale pair is separated by the outline character (domed round blob with a leaf flipper vs flat top line, front corner, sloping back and tail stalk with a wide fluke), the spout (three vs four drops), the grooves and the colour; the v3 proposal silhouette of the blue whale was far slimmer, but a slim body cannot reach the collider at the top and bottom, so pieces resting on it would float (SOU-109 decision, recorded in the file header). The dolphin / shark pair is separated by the arched back + beak + curved fin (dolphin) against the pointed nose + triangular fin + teeth (shark), and by colour (sky blue vs grey).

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

Only the **position** of the eye pair changes per species: it sits on the head mass, both eyes on the front face, inside the head's outline and clear of any claw or fin by at least 2 units. **Nothing runs under an eye:** no segment band, groove, gloss or shadow shape comes within 2 units of an eye ring, and no band crosses the gloss. Eye positions of the test creatures: shrimp (190, 150) / (282, 150); crab (214, 240) / (306, 240); whale (286, 210) / (378, 210). v5: plankton (210, 220) / (302, 220); clownfish (294, 220) / (386, 220); puffer (214, 226) / (306, 226); turtle (316, 254) / (408, 254) on the head; octopus (210, 236) / (302, 236); dolphin (252, 224) / (344, 224); shark (272, 236) / (364, 236); blue whale (288, 236) / (380, 236). Each file header gives the clearance of the eye rings to the body outline and to the nearest fin, band or gloss (all ≥ 2 units; the smallest are the dolphin beak at 2.9 and the turtle head outline at 4).

## 6. Three tones: highlight, shadow, belly

- **Highlight** = base mixed **45 % toward white**. Exactly one gloss shape per creature on the upper-left of the body mass (10 o'clock), about 25–30 % of the body width, fully inside the outline: an ellipse (whale), a short arc that follows a curved body (shrimp), or, where 10 o'clock is occupied by a feature (crab claws), a flat band at 12 o'clock between the features.
- **Shadow** = base darkened **20 %** (each channel × 0.8). One band along the bottom edge of the body, inside the outline, tapering to nothing at the sides: a shifted base fill over a shadow fill (crab), a clipped ellipse (whale), or an arc stroke near the lower outer edge (shrimp). Soft segment bands reuse the shadow tone.
- **Belly** (whale, dolphin, shark, clownfish, blue whale) = the highlight tone as a large clipped shape over the lower front of the body, below the mouth. Groove bands on the belly are base-tone 8-unit lines.
- Small accents may reuse the highlight tone (puffer pout, turtle plates) or white (spout, clownfish bands, shark teeth); they may not introduce a further colour. **Cheek blush** (optional): a shadow-tone ellipse at 30 % opacity under each eye; not used on any creature.
- v5 notes: where 10 o'clock is between two colour bands (clownfish) the gloss is sized to fit between the band edges (48 × 28), smaller than the 25–30 % guideline; on the turtle the 10 o'clock shell plate *is* the gloss (same tone, no second gloss); the puffer's pout is a highlight-tone ellipse with an 8-unit outline; the shark's teeth are three white triangles attached under the mouth line and above the belly shape; the octopus has no gloss on the tentacles.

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

Engine scale = collider diameter / 400, because the source collider is r 200 (diameter 400 units) on the 512 canvas; the physics radius in pixels is the collider px / 2 (whale 185, crab 42, shrimp 32). The sprite is placed with width = height = 512 × engine scale around the pivot. `art_src/mockups/size-ladder.svg` (v5) shows all 11 creatures at these sizes inside the portrait pool; `game-screen.svg` (v5) shows seven creatures resting in the pool with every collider tangent to its neighbours, the wall or the floor: shark (237, 1665) r 155, blue whale (606.3, 1600) r 220 (centre distance 375.0), turtle (879.8, 1735) r 85 (305.0 from the blue whale), clownfish (354.4, 1492.2) r 54 on shark and blue whale, crab (112, 1512.7) r 42 on the wall and the shark, puffer (893.8, 1582.6) r 68 on blue whale and turtle, shrimp (417.2, 1433.5) r 32 on blue whale and clownfish; the plankton is the held piece and the octopus the Next preview. The drawn gaps at the contacts (from the reach figures of §2) are 5–9 px where both bodies are full and 20–27 px where a tail stalk or a sloping back meets a neighbour; nothing overlaps. Each contact direction was checked against both pieces' overhanging parts: the octopus is kept out of the pile because its tentacle tips (8 % overhang) would cross any neighbour that reaches 92 % or more in the contact direction, and the puffer's spikes (6 %) only fit next to the blue whale's nose and the turtle's shell. In the mock, as in play, pieces touch but never overlap. The pool holds two blue whales side by side (2 × 440 < 940).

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

`art_src/mockups/silhouettes.svg`: all 11 species as solid `#2B2D42` shapes at one display size, each inside its collider ring (dashed, r 200) and overhang limit (dotted, r 221). v5: all 11 are the production shapes, copied verbatim from `art_src/creatures/`. Closest pairs and what separates them as black shapes: **whale / blue whale** (domed blob with a leaf flipper vs flat top line, front corner, tail stalk, wide fluke, far-back fin); **dolphin / shark** (arched back with beak and curved fin vs pointed nose with triangular fin and crescent tail); **puffer / plankton** (spiked ball with a tail fin vs smooth round mass with a wavy tail and two hairs); **turtle / octopus** (shell with four diagonal flippers and a head bump vs head with six tentacles below).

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
- Three PNGs per creature so the engine can swap eyes: `<species>_base.png` (`details_back` + `body` + `details`), `<species>_eyes_open.png`, `<species>_eyes_closed.png`. All three share the 512 canvas and the pivot, so they overlay exactly.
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
- Special pieces (bubble, pearl, jellyfish): no palette entry yet; add when designed.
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
- v5 (2026-12-03, SOU-109): the eight remaining creatures (plankton, clownfish, puffer, turtle, octopus, dolphin, shark, blue whale) as production files under the v4.1 rules, with the turtle's eyes on a big head in front of the shell, the dolphin and blue whale drawn fatter than their proposal silhouettes to meet the fill rule (identity kept by beak/curved fin and flat top/stalk/wide fluke), and recorded reach exceptions in §2; whale lower-right kink smoothed (collinear handles at (386,386), nothing else changed); silhouette sheet and size ladder rebuilt from the real files; game mock rebuilt with the pause button and Next panel icons and seven tangent creatures; 15 monochrome UI icons and the Android adaptive + legacy app icon (whale, shrimp alternative); §11 icon rules, §13 originality rows for the new creatures and the icon.
