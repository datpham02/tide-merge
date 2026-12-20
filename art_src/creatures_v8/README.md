# Creatures v8: Phase 4 redraw candidates (SOU-239, pilot)

Candidates for the Phase 4 track A creature redraw (`docs/design/phase4-revamp/README.md`). **Not loaded by
the game**: `assets/creatures/` still holds the v7 export from `art_src/creatures/`. When the Board approves the
direction, a follow-up Task moves the approved files into `art_src/creatures/`, re-exports with
`tools/export_creatures.gd`, re-authors and re-exports the skin sets (`art_src/skins/`, `tools/export_skins.gd`)
and runs `tools/check_skin.gd`.

| File | Species | Status |
| --- | --- | --- |
| `whale.svg` | whale (size 10) | pilot candidate, round 7 (redrawn from the Board's reference in round 5; round 6 the Board's six points; round 7 the tail, the body and the flipper) |
| `clownfish.svg` | clownfish (size 4) | pilot candidate, round 6, **accepted by the Board as it is** (not changed in round 7) |
| `tools/render_review.gd` | the task-local review renderer and preflight (writes `art_src/review/SOU-p4-creatures/`) | |

## Round 7: the whale's tail (Board review of round 6, 2026-12-20, "sửa đuôi cá voi")

Round 6 passed every check and the Board accepted the clownfish. The whale's tail was still a long straight stalk
pointing left with a small notch, the body a long wedge, the flipper a thin blade. Round 7 redraws the whale's
contour from the reference (the mirrored crop of `reference_512.png`, cropped and enlarged 3 x with `art-ops.py`
for study; 2.55 study px per cu); everything else is round 6.

1. **Tail as in the reference.** The underside rises from the belly bottom (322,422) into a short, thick tail stock
   (stock bottom (156,314)) that curves up-left and ends in a two-lobed fluke: a wide V (136 degrees between the
   lobes) of two rounded lobes opening up-left, the upper lobe pointing up (tip (130,164), 98 cu above the armpit
   and roughly level with the head top at 150-164), the lower lobe pointing left (tip (46,254), at the bubble's
   mid-height). The notch (106,226) and the armpit (166,262) are the contour's two rounded corners, as in the
   reference; the stock is about 55 cu thick where the lobes begin (the reference's 39-60). Still one closed cubic
   path (14 segments), ink + inset colour + the navy 8 anchor.
2. **Rounder, fuller body.** A plump egg 272 cu tall (round 6: 248) and x 166..468 wide without the fluke (round 6's
   wedge ran to x 42): snout (468,250) at the upper right, lower right (430,380), belly bottom (322,422), the
   upper-left edge sweeping from the hump (300,150) down to the armpit. With the raised tail the whale fills the
   circle on the right, the bottom and the upper-left; the lower-left quarter holds the flipper and the stock.
3. **Flipper.** A rounded paddle hanging from the belly down-left, as the reference: ink paddle from its root on the
   belly (x 284..306) to a rounded tip (apex (180,432)), about 40 cu across; colour paddle inset 7 (the ring check
   samples 2..4 px inside the edge); the pale lens along its upper edge; the fold shade under the root.
4. **Kept from round 6.** The spout (unchanged; the hump top is still (300,150) under its stem), the eye construction
   (centre moved with the taller head to (330,262): 143 cu behind the snout, 112 below the top, the reference's
   143 / 110), the blush, the smile, the white ribbed belly (its line now ends on the stock bottom at (186,352)),
   the outline weights (inset 4 on top and the head, 5-6 on the fluke, 7 under the belly, on the navy 8 anchor),
   the colours, the closed-eye arc, the recolour anchors, the skin recolours and the renderer (no whale geometry is
   hard-coded in it, so it is unchanged).
5. **Reach, checked along the curves.** The largest is the snout-to-lower-right curve: 215.2 + 4 = 219.2 cu = 186.3
   final (t 0.5 215.1, t 0.75 214.9); snout 212.1 + 4 = 216.1 = 183.7; lower lobe tip 210 + 4 = 214 = 181.9 (the
   curves beside it 203.5 and 206); flipper apex 191.7 (no stroke); spout top 182.4 + 2 = 156.7. Collider untouched.

## Round 6: the Board's six points on round 5 (Board review 2026-12-20)

The Board's render of round 5 (be4ac37) failed four checks (the whale 1 px beyond r 190 on the base and both
skins, the clownfish outline ring 0.963) and asked for six changes, still only on these two:

1. **Whale spout.** One filled path in `details_back`: a short stem from the hump that splits into two plump water
   lobes curling outward, light blue (`#E2F3FD` to `#A9DAF9`), white highlight lenses in each lobe and a dot on the
   stem, a 4 cu outline in the body's bottom blue `#3789D8` (not navy), as the reference. 88 x 75 cu plus the
   stroke (about 7 x 6 px at 48 px).
2. **Outline weight, half of round 5.** The body outline is now `stroke="#2B2D42" stroke-width="8"` (4 cu outside
   the contour, 4 inside) and the colour contour's inset is 4 on top and the head, 6 on the fins and the fluke, 7
   under the belly, so the visible line is 8 cu = 6.8 px on top, 10 cu = 8.5 px on the fins, 11 cu = 9.4 px under
   the body (the Board's "6 to 8 px, a little more under the body"). Round 5 was 16 cu = 13.6 px everywhere: the
   16 stroke covered 8 cu inside the contour, so the inset never showed. Fin shapes with their own outline
   (whale flipper; clownfish pectoral, pelvic, anal) carry 6-7 cu of navy on their outer edge.
   **What changes in `tools/export_skins.gd`:** its `OUTLINE_KEY` (line 67, the literal `stroke-width="16"` on
   which `skin_over_shade` is inserted) must become the v8 key `stroke-width="8"` in the skin Task. The review
   renderer composes the skins with the v8 key and prints an `info` line saying so; `recolour.png` shows the
   result.
3. **Clownfish bands.** Pure white `#FFFFFF` to `#E9ECF2`, drawn **after** the form shading (round 5 painted the
   dome, core and ambient rects over them, which is why they looked cream), each edged on both sides by a navy
   stroke 4 cu (3.4 px) with round caps that runs into the outline at the back and the belly, as the reference.
4. **Clownfish fins and tail.** The dorsal fin and the tail (part of the contour) get the 10 cu navy edge; the
   pectoral is a rounded fan (ink fan under a colour fan inset 6-7) with three light ribs; the pelvic is a larger
   rounded lobe hanging 30 cu under the belly; the anal fin sits behind the underside. All ribs are light
   (`#FFE2B8`, tapered lenses) instead of the round-5 dark rays, and the tail and the dorsal carry a pale edge light
   (strongest at the trailing edge / the top).
5. **Larger inside the bubble.** Whale: body 248 cu tall (round 5: 234) with a rounder head, the mass lifted 16 cu
   so the spout has room; contour x 42..468. Clownfish: round 5's contour stretched 1.026 in x and 1.124 in y
   (body 230 cu tall without the fins; round 5: 205), snout and tail set to the limit, tail lobes pulled back in.
   Reach, **checked along the curves this time**: round 5's failure came from the whale's snout-to-chin curve,
   which bulged to 189.6 final between nodes that were at 186 (the render measured 190.0; the nodes alone were what
   the round-5 header checked). Round 6 by hand: whale 187.8 (the snout-to-chin curve, lower-right diagonal),
   186.6 (lower lobe tip), 185.5 (snout); clownfish 187.5 (snout), 186.7 (the tail's trailing curve). Both long
   axes are inside the Board's 186-190. The renderer now prints where the farthest pixel is, the farthest opaque
   pixel, and the reach of each group of the base on its own.
6. **Outline-ring check.** The ring moves from 2..6 px inside the edge to **2..4 px**: today's line is 13.6 px, so
   the old ring (which needs 7 px of navy, with anti-aliasing) fitted it; the v8 line is 6.8 px on top, which the
   old ring could never pass. 2..4 sits inside the thinnest v8 line with 2 px to spare. The threshold stays v8 >=
   today - 0.03 (today measured with the same ring). The v8 ring is measured on `body` + `details` only, because
   the whale's spout (`details_back`) has a blue outline by this round's direction and would count as "not navy";
   the old 2..6 share on the whole base is still printed as `info`.

Kept from round 5: the profile view, the one eye, the white ribbed belly, the shapes (the Board: "keep"); layer
names and canvas, bubble and collider byte for byte, the declared bases (#4FA8EE whale, #FF9F1C clownfish), the
anchors (`<species>_body_clip`, the `<species>_ao` element in the body group, ONE navy body outline last in the
body group, the face gradient ids), the one closed outer contour per species with the ink + inset method.

## Round 5: redrawn from the Board's reference (Board decision 2026-12-20)

After four hand-drawn rounds the Board made a reference with an image generator,
`docs/design/phase4-revamp/creatures_reference.png` (README part 4: a reference only; the game art stays
hand-authored SVG). Round 5 redraws the whale (bottom middle of that picture) and the clownfish (top right) from
it: silhouette, face, eye construction, colours, gradients, rim light, gloss and the continuous navy outline, as
close as the game rules allow. Each file's header gives the pixel-to-unit mapping (1.56 / 1.54 cu per reference
pixel), the nodes, the reaches and the clearances.

What the reference gives, and what the files take:

1. **Side view, one eye.** Both creatures are drawn in profile with one eye: a navy ring, a large dark iris with
   a blue bottom set toward the front, a white crescent at the lower front, a big catch-light upper-left and a
   small one lower-right. The eye is drawn a little larger than the reference's (whale ink r 30 cu against about
   25, clownfish r 26 against about 21) so it still reads at 48 px. `eyes_closed` is a happy closed-eye arc at the
   same centre.
2. **Shapes.** Whale: a big round head, a short body tapering to a small two-lobed fluke, a small spout, a leaf
   flipper that hangs below the belly, a white belly from the lip line to the tail stock with four grooves, a flat
   rosy cheek behind-below the eye, a small upturned mouth between the eye and the snout. Clownfish: an oval body
   longer than tall, a tall rounded dorsal fin, a fan tail, small pectoral, pelvic and anal fins, all with darker
   ray lines; three white bands (head, body, tail base) bowed toward the snout, each edged navy; a lighter cream
   front.
3. **Colour and light.** Whale `#7BC9F7` top, `#4FA8EE` base, `#3789D8` bottom (the declared base is now the
   reference's mid blue), belly white to `#D5E0EE`; clownfish `#FFB84D` top, `#FF9F1C` base (the species colour,
   kept), `#E07818` bottom. A thin lighter rim along the lit top edge (the reference's light edge along the back,
   so the rim stroke's gradient is now strongest at the top and gone below 55 %), one pale gloss plus a dot on
   the upper front of the head, a soft dome light, a lower-back core shadow, the ambient shade.
4. **Line.** One closed outer contour per creature (ink fill + inset colour fill + the navy 16 anchor stroke, as
   rounds 3-4), with corners only where the reference has them (the fin bases, the whale's fluke armpit); the
   fins that overlap the body (whale flipper; clownfish pectoral, pelvic, anal) are separate outlined shapes in
   front or behind, as the reference draws them; their outer edges carry 8+ cu of navy for the outline-ring
   check. The lip / belly line of the whale meets the outline at the lip as in the reference.

**Game rules that win over the reference** (the Board's two, plus the standing ones): facing **right** (style
sheet: creatures face +x; the reference faces left, so every point is mirrored and `reference_512.png` shows the
crop both as is and mirrored); everything inside r 190 final with the tail as drawn (whale 186.0, clownfish 184.7;
no curl was needed, the spout stays small); collider r 200 untouched; the five layer names, the eight groups and
the canvas; the recolour anchors.

**Skin sets.** The Candy Shore and Neon Reef whale overlays' `data-classic-base` must become the new base
(`#4FA8EE`) and both species' overlays must be re-authored on the new geometry in the skin Task. The renderer's
fallback recolours with the v8 declared base and notes it. (Round 6 adds one change to `tools/export_skins.gd`
itself: the outline key, see above.)

## Round 4: identity, colour, line weight (Board review of round 3, 2026-12-19)

The Board's render of round 3 showed the one continuous contour working (kept) but the creatures weaker: the
whale still purple, a drop with a fish tail; the clownfish's bands thin lines (a goldfish); the line weight
nearly uniform; the outline-ring check failed (the two spout drops' white discs left a 5 cu navy ring). Round 4,
same method (one closed cubic contour, ink fill + inset colour fill + the navy 16 anchor stroke, tapered inner
lenses):

1. **Whale.** New contour: a broad round head on the right, the blowhole hump at the top-left with a saddle
   before the head dome, the back and the belly sweeping into a short tail stock that lifts up-left and ends in
   a two-lobed rounded fluke (a heart: one lobe up, one left, a rounded notch, the stock entering at the heart's
   point), with a smooth armpit between the stock and the body. The concept's colours: body gradient `#8AD4F8`
   top, **`#55B1EB` base** (the new declared middle stop), `#3D9BE0` bottom; a white belly from the chin along
   the underside into the stock, with a tapered belly line and two grooves; pink cheeks; the closed-eye smile on
   `eyes_closed`. The spout drops get an 8 cu navy ring (6.8 px, above the 6 px the ring check samples).
2. **Clownfish.** The body a little longer than tall (315 x 274 cu without the crown and the tail), a low rounded
   dorsal crown, a tail with two rounded lobes. **Two bold white bands** that wrap the body, each edged by a
   tapered navy line on both sides: the head band (42 cu) behind the eyes and the stock band (32 cu). The tail
   lobes, the crown and the pectoral carry a thicker navy edge at their tips (inset 11, the pectoral an ink leaf
   under the colour leaf) with the orange-to-white edge light inside. A third band does not fit between the head
   band and the eyes at this chibi head size (the eyes take the right two thirds of the body).
3. **Line weight.** Inset 4-5 on top (12-13 cu visible), 12 under the belly (20 cu, 1.6 x), 11 on the fluke's and
   the tail lobes' outer curves (19), 2-3 at the armpit, the stock joins and the notch (10-11).

**Recolour after the whale palette change.** The Candy Shore and Neon Reef whale overlays carry
`data-classic-base="#6577D8"`, which is no longer a colour of `whale.svg`. `tools/export_skins.gd` itself needs no
change (its rule is unchanged); the overlay attribute must become the new base in the skin Task. The review
renderer runs the same rule with the v8 declared base as a fallback and prints an `info` line saying so, so
`recolour.png` still shows the recipe on the new paths; the declared-base check is a note for the whale
(`PALETTE_CHANGED`) and still a check for the clownfish.

## Round 3: one continuous line (Board feedback 2026-12-19, "nét vẽ liền")

Round 2 built each creature from primitives (body ellipse, fin ellipses, a fluke path), each with its own
outline, so the joins read as cuts. Round 3 keeps the round-2 direction (chibi mass, pale belly, big eyes,
strong volume) and changes the drawing method:

1. **One closed outer contour.** The silhouette is a single closed cubic path with collinear handles at every
   node: the whale's blowhole hump, tail stem, two fluke lobes and the clownfish's dorsal crown, stem and tail
   lobes all grow out of the body on that path. Nothing is stacked on the body; no outline crosses into it.
2. **Variable line weight, inside the recolour anchor.** The outer contour is filled navy (the ink), a second,
   *inner* contour inset by 0-13 cu is filled with the body gradient (the colour), and the navy 16 stroke on the
   outer contour stays the last element of the body group (the `tools/export_skins.gd` anchor). The visible
   line is 8 cu (the stroke's inner half) plus the inset: 9 where the stem meets the body, 12-13 on top, up to
   21 under the belly and on the outer curves of the lobes; the silhouette edge is the contour + 8.
3. **Tapered inner lines.** Belly edge, grooves, band edges, the dorsal fold, the fin lines, the mouth and the
   closed-eye arcs are filled lenses (two curves closing a shape that is 0 wide at both ends), and they stop
   short of the ink. Eye rings are an ink disc with the sclera set 3 cu lower (10 cu on top, 4 under). No
   uniform-width stroke remains inside either shape.
4. **Shading on the form.** One body gradient over the whole inner contour, dome light, core shadow, the
   ambient shade, a rim stroke along the inner contour (24 cu visible on the shadow side, 0 on the lit side),
   a soft fold shade at the tail stem and under the flipper / pectoral, one gloss plus a dot; the clownfish's
   tail and crown carry a soft orange-to-white edge light.
5. **Closer to the concept.** Whale: a lighter top (the gradient's light stop and the dome are lighter; the hue
   stays the species' blue, because a hue change is a palette decision), a white belly with a tapered belly line
   and two grooves, pink cheeks, the closed-eye happy smile on `eyes_closed`. Clownfish: orange, two clean white
   bands edged by tapered navy lines, rounded crown and tail with the pale edge.

The renderer's new sheet `outline_512.png` shows the line work alone (only the elements tagged `data-line`,
with the colour fills painted paper), and the preflight checks that each file has exactly one outer contour
element, that it is one closed subpath, that it is the recolour anchor, and that the ink silhouette uses the
same path.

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

Original, hand-authored SVG text by `game-artist`. Rounds 5-6: drawn from the Board's reference
`docs/design/phase4-revamp/creatures_reference.png` (made with an image generator; Board decision 2026-12-20,
README part 4, which relaxes the style sheet's "no image model" rule for references only): the picture was
cropped and enlarged with `art-ops.py crop` / `resize` for study, its landmarks measured and mirrored into
creature units (the mapping is in each file's header), and the shapes authored as cubic paths; nothing is traced
or embedded. Rounds 1-4 used the Board's Home concept (`docs/design/home-revamp/concept.webp`) described in words.
The renderer crops the reference's whale and clownfish into `fit_90.png` and `reference_512.png` for comparison
only.

## Rendering (the Board runs it; `game-artist` cannot run `godot --script`)

```
godot --headless --path . --script res://art_src/creatures_v8/tools/render_review.gd
```

Deterministic; reads only the repository; writes only `art_src/review/SOU-p4-creatures/` (the sheets and
`preflight.txt`). Exit code 1 on any failed check or error. The sheets are listed in that folder's `README.md`.
