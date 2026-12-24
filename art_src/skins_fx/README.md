# M6 merge effects, Skins icons and card parts (SOU-205, M6-05; effect textures redrawn in SOU-221; PROPOSED until `director` and the Board approve the render)

This file covers items 4 to 6 of `docs/design/m6-design.md` §13.1, plus item 7 for effects. The rules are m6-design §4.5 (E1 to E6), §2.1, §3.2, §3.3 and §6.1. For the effect textures, SOU-221 (Board feedback) adds a rule: particles are drawn at **28 to 64 px**. `game-designer` is writing that rule into m6-design the same day.

Everything here is hand-authored SVG. No image model was used and nothing was traced or copied (style sheet §13). Each file's header comment gives its geometry, its clearances and the reason for its shape.

This README is the art standard for these assets. The style sheet (`docs/art/style-sheet.md`) is outside this Task's write set. A follow-up Task can move this text into it as §28 "Skins: merge effects, icons, card parts".

## 1. Files

| Item | Source (`art_src/skins_fx/`) | Export | Notes |
|---|---|---|---|
| Sparkle Burst (`fx_sparkle_burst`, 150 coins) | `ai/sparkle_star.webp`, `ai/sparkle_twinkle.webp` (SOU-264, section 9) | `assets/skins/fx/fx_sparkle_burst/*.png` | painted chubby five-point star; four-point twinkle with a round core |
| Confetti Pop (`fx_confetti_pop`, 150 coins) | `ai/confetti_square.webp`, `ai/confetti_squiggle.webp` | `assets/skins/fx/fx_confetti_pop/*.png` | painted paper square with a curled corner; spiral streamer |
| Pearl Shimmer (`fx_pearl_shimmer`, earned) | `ai/pearl_bead.webp`, `ai/pearl_pair.webp` | `assets/skins/fx/fx_pearl_shimmer/*.png` | painted glossy pearl; a big and a small pearl |
| Tide Ribbons (`fx_tide_ribbons`, earned) | `ai/ribbon_curl.webp`, `ai/ribbon_wave.webp` | `assets/skins/fx/fx_tide_ribbons/*.png` | painted breaking wave with foam; S-shaped ribbon |
| Creatures chip | `icons/chip_creatures.svg` | `assets/ui/art/m6/chip_creatures.svg` | a fish in its bubble |
| Pools chip | `icons/chip_pools.svg` | `assets/ui/art/m6/chip_pools.svg` | open water: surface line, seabed, coral, weed; no frame |
| Effects chip | `icons/chip_effects.svg` | `assets/ui/art/m6/chip_effects.svg` | splash crown: four drops over a puddle |
| Skins menu icon | `icons/menu_skins.svg` | `assets/ui/art/m6/menu_skins.svg` | hanger with a small sparkle |
| Equipped check | `icons/card_equipped_check.svg` | `assets/ui/art/m6/card_equipped_check.svg` | gold disc, navy check (colour glyph) |
| Equipped ring | `icons/card_equipped_ring.svg` | `assets/ui/art/m6/card_equipped_ring.svg` | 232 × 280 navy-gold-navy ring, nine-patch margins 48 |
| Exporter | `tools/export_fx.gd` (SOU-264: the painted sources; section 9) | report `art_src/review/SOU-264/export.txt` | deterministic; repeats the Board's film exactly |

**SOU-264 (2026-12-24):** the SVG effect sources (`fx_*/*.svg`) and the B candidates (`candidates/*.svg`) are deleted:
the painted textures replace them and nothing reads them any more. Sections 2 and 5 to 8 below are the record of the SVG
rounds (SOU-205 to SOU-243); the files they name are in the git history.

SOU-221 renamed two textures:
- `confetti_disc` became `confetti_squiggle`, because a round dot reads as a bubble at game size.
- `ribbon_s` became `ribbon_wave`, because a thin S reads as a dash.

The exporter deletes the old PNGs and their `.import` files, so each effect folder holds exactly its two PNGs. The SOU-209 sources are kept in `art_src/review/SOU-M6-fx2/before/` for the before/after sheet.

**No new art (m6-design 13.1 item 6):**
- **Lock:** `assets/ui/icons/m2/lock.svg`, on the round lock plate that `DecorCard` already draws.
- **Locked silhouette:** the creature base with its RGB set to navy and its alpha kept (style sheet §20.6).
- **"new" mark:** the M2 `tag_new` seal (style sheet §20.3; on the Book list card it is already the gold "new" dot).

## 2. Merge effect textures (E1 to E6, SOU-221 size rule)

**Why the redraw (SOU-221, Board, 2026-12-12).** Under the S17 area cap (SOU-209), each texture was drawn in Classic's 32 px box at half scale. A star, a confetti piece, a pearl and a ribbon all came out at about 14 px on screen and read as the same dot. The Board's verdict: the skins must look different, or they are pointless. The rule is now that particles are drawn at 28 to 64 px. The textures are redrawn for that size: bigger canvas, full-box shapes and a darker edge.

| Rule | Value |
|---|---|
| Canvas | **128 × 128** (a power of two), transparent. Drawn at 28 to 64 px, so it is always minified (at most 0.5 ×), never magnified |
| Read size | each effect must read as its object at: Sparkle Burst 36 px ("star"), Confetti Pop 28 px ("confetti"), Pearl Shimmer 30 px ("pearl", not a bubble), Tide Ribbons 48 px ("wave ribbon") |
| Colour | **white and greys only.** The engine multiplies the texture by a tint of `data/skins.json` (`modulate`). White takes the tint exactly, and a grey takes a darker tone of it: the star tips (the warm rim under the gold tint), the back of the paper, the pearl shading, the ribbon band under its white foam. No baked colour, so the tints stay data. No red `#FF5C5C` |
| Edge | a **darker edge** `#6B6B6B`, drawn under the fill so **4 units** show outside it. That is about 1 px at 28 px displayed and 2 px at 64 px. It keeps a pale tinted particle readable on pale water (Emerald Cove's top, Classic's surface). It is grey, not navy: navy stays the outline of things you act on (I6) |
| Alpha | each file wraps its opaque children in **one group `opacity` 0.88**, so the painted alpha is never above 0.9 and overlapping parts never stack (E2, `skin_particle_alpha_max`). Not 0.9 itself, which rasterises to 8-bit 230 = 0.902, over the cap |
| Fill the box | the painted box's long side is at least 70 % of the canvas, with a transparent margin of at least 2 px (bilinear filtering never clips the edge) |
| Light | from the upper left: highlights at the top left (the pearl's specular, the paper front), darker tones at the far side |
| Never | a number or "×2" (E4); a flash, a glow or a bloom halo (E2); a round gold bubble (the bloom golden pop); an even eight-spike burst (the Pop power-up); a straight band or a wave band without a curl (the Current, the wave sweep) |
| Size on disk | at most 0.2 MB per effect (13.1 item 4); checked by the exporter |

**The five-point star.** SOU-205 kept five-point stars out because they are the level and Best star. The Board asked for them in SOU-221. What keeps them apart:
- the reward star is gold with the navy outline and is drawn large and still on the HUD and the map;
- this particle is a small white-to-grey shape with a grey edge that leaves the merge and fades.

If `director` finds them confusable in play, the fix is to replace `sparkle_twinkle` with a second four-point star.

**What the exporter checks now** (the S17 area check of SOU-209 is retired, as the Task asked):
- for each texture: the canvas is 128 and a power of two; alpha is at most the cap; white and greys only; a margin of at least 2 px; the box fills at least 70 %;
- the darker edge: at least 85 % of the outline pixels have a grey value of at most 0.55;
- every review size and read size is within 28 to 64 px;
- the size on disk, the tints (E4) and the icons' byte copies.

The drawn area at 64 px against Classic's bubble is reported as INFO for `game-designer`. Whether E2's "total drawn area at most Classic's" survives the new rule is their call.

**Dependency (merge order).** `data/balance.json` still has `skin_particle_texture_max_px` = 64. Until `game-designer` raises it to 128:
- `scripts/game/effects.gd` skips these textures (the game shows Classic);
- `SkinCatalog.art_errors()` and `tools/check_skin.gd` report them.

So these PNGs merge only after that data change and the engine work (drawing at 28 to 64 px, the new motion). The exporter prints this as a NOTE.

**Engine notes** (`gameplay-programmer` owns the integration; nothing here changes code):
- **Textures and tints.** Particle `i` takes texture `i % textures` and tint `i % tints`, as now. The textures are listed in file-name order (see §1).
- **Scale.** Draw the 128 px texture at `display_px / 128`; the review sheets use 28, 36, 48 and 64 px.
- **Alpha.** The mocks use a modulate alpha of 1.0, because the texture already carries the cap (0.88 painted, cap 0.9).
- **Orientation.** All shapes are drawn upright with the light from the upper left. A fixed rotation per index (no random number) suits the confetti and the ribbons. Keep the stars and pearls within ±20° so their highlights stay at the top left.
- **Reduce Motion.** Classic's fade, whatever skin is equipped (E6).
- **Not skinned** (E4, D13): the swap burst (`swap_burst`), the sink bubble, the golden pop, the score pop, the wave sweep and the Pop power-up effect keep the Classic bubble.

**Tints (data, `game-designer`).** The exporter checks every tint against the limit red `#FF5C5C` and the bloom wash `#C9F25C` / `#E4FA8C` (E4). Risk to watch: Sparkle Burst's `#FFC933` is close to the bloom golden pop's `#FFD35C`. The golden pop is a ring of **round** bubbles with the gold "×2" score pop, and the sparkles are stars. If they are confusable in play, the data fix is a paler first tint (for example `#FFE9A8`).

**History.** SOU-205 drew the first 64 px set. SOU-205 round 2 gave the ribbons stroke 12. SOU-209 shrank five textures under S17. Their sources are in `art_src/review/SOU-M6-fx2/before/`, and the git history has the notes.

## 3. Icons (m6-design 3.2, 3.3; style sheet §11, §20.1, §22.5)

| Rule | Value |
|---|---|
| Family | one-colour navy `#2B2D42` (chips, menu icon); colour glyph (equipped check) |
| Canvas | 128 × 128, live area the central 96 × 96 (x and y 16 to 112) |
| Weights | strokes 7 to 10 (wave 8, coral and weed 7, hanger 10, bubble ring 8); fill outlines 4 to 6 round-joined |
| Gaps | every gap and cut-out at least 5 units (listed in each header) |
| Allowed SVG | paths, circles, ellipses, rects, `mask` (one-colour icons only). No filter, pattern, image, `use` or text |

What tells them apart:
- **Chips:** Creatures is a round frame around a solid fish. Pools is open water (a horizontal surface line over a seabed with two plants). Effects is separate drops over a flat puddle. As silhouettes that is a ring, a two-band landscape and a fan of dots over a bar.
- **The menu row:** Shop (bag), Book (closed book), Aquarium (closed tank with a fish), **Skins (hanger)** and Settings (gear). The hanger is the only open wire shape in the row.
- **The chips against existing signs:** the fish chip has a bubble and no tank (the Aquarium has a tank). The pools chip has no frame (the Backdrops tab is a framed picture). The splash has no burst and no bubble (the Pop power-up has both).

## 4. Card parts (m6-design 6.1)

- **Equipped** = the ring and the check together. The check alone carries the state without colour (shape test).
  - **Check:** 128 canvas, shown at 48 to 56 px in the card's top-right corner. It is a GOLD disc with a navy outline 6 and a navy check 14, plus one white gloss arc.
  - **Ring:** a nine-patch over the 232 × 280 card, margins 48. If `ui-designer` would rather reuse the aquarium's gold stylebox border (Backdrop active, m4-design 4.3), the ring file is optional.
- **New** = `tag_new` in the same corner. It is a scalloped seal with a white sparkle, so it is told from the check by its outline and its glyph. A card is never Equipped and New at once (6.1).
- **Earned, locked** = navy silhouette, the round lock plate, the condition (the UI's text). No new art.

## 5. Candidates (lane L1) and why B loses

Effects (SOU-221; the review render is `fx2_candidates.png`):

| Effect | A (chosen) | B (rejected, `candidates/`) | Why B fails |
|---|---|---|---|
| Sparkle Burst | four-point and five-point stars, arms 26 wide | `fx2_sparkle_b_flare`: a thin four-point flare | arms about 2 px wide at 36 px: it reads as a plus or a cross, not a star |
| Confetti Pop | folded slip and zigzag streamer | `fx2_confetti_b_dot`: a folded round sequin | a disc at 28 px is a dot, which is exactly the Board's complaint and the bubble's silhouette |
| Pearl Shimmer | one big glossy pearl; big and small pair | `fx2_pearl_b_strand`: three small pearls on an arc | each pearl is about 8 px at 30 px displayed: three dots |
| Tide Ribbons | curl and breaking crest, with foam | `fx2_ribbon_b_swell`: an open wavy band with foam | without a curl it is the wave sweep's band and close to the Current's streaks |

Icons (SOU-205, unchanged):

| Asset | A (chosen) | B (rejected, `candidates/`) | Why B fails |
|---|---|---|---|
| Creatures chip | fish in bubble | `chip_creatures_b_ladder`: three growing discs | round blobs read as bubbles, the Effects chip's subject |
| Pools chip | open seabed scene | `chip_pools_b_tank`: the U pool with water | the same sign as the Aquarium's tank at 48 px; a theme is the scene, not the container |
| Effects chip | splash crown | `chip_effects_b_ring`: eight dots round a disc | it reads as a loading spinner and has the Shrink power-up's symmetric frame |
| Skins menu | hanger | `menu_skins_b_shell`: a scallop shell with a star | the shell is the coin's motif, so it reads as coins or the Shop |

The SOU-205 effect candidates (`sparkle_b_star5`, `confetti_b_strip`, `pearl_b_ring`, `ribbon_b_wave`, all 64 px) stay in `candidates/` as the record of that round. The exporter no longer renders them.

The reasons above are reasoned from construction. The renders are for `director` to confirm them at target size.

## 6. Export

From the repository root (the Board runs it; `godot --script` is not an allowed command for `game-artist`):

```
godot --headless --path . --script res://art_src/skins_fx/tools/export_fx.gd
godot --headless --path . --import
```

The first command:
- writes the 8 PNGs (128 × 128) into `assets/skins/fx/<fx_id>/` and deletes the stale `confetti_disc.png` and `ribbon_s.png` with their `.import` files;
- writes into `art_src/review/SOU-M6-fx2/`:
  - **`fx2_sizes_top.png` and `fx2_sizes_floor.png` (the review sheet).** There is one row per texture. Each row shows the texture at 1:1, then a panel for Classic, Twilight Reef and Emerald Cove water. Each panel has Classic's bubble at 25 and 38 px, then the texture at 28, 36, 48 and 64 px in its tints. The "top" sheet uses the water just under the surface (the palest), the "floor" sheet the water near the floor (the darkest).
  - `fx2_ring.png`: an illustrative still of 12 particles round a clownfish, at each effect's read size, on the three waters. It is not the engine's motion.
  - `fx2_before_after.png`: the old textures at their old game size next to the new ones at the read size and at 64 px.
  - `fx2_candidates.png`: A and B at the read size on the three waters.
  - `preflight.txt`: the measured numbers.
- exits 1 on any failed check.

The second command creates the PNGs' `.import` sidecars.

The icons need no export: `assets/ui/art/m6/*.svg` are byte copies of `art_src/skins_fx/icons/*.svg`, which the exporter verifies, imported as SVG as in M5 (§23.3).

## 7. Provenance

All files are original, written as SVG text by `game-artist`:
- the icons, the card parts and the first effect textures in SOU-205 (2026-12-09);
- five textures edited by hand in SOU-209 (2026-12-10);
- all eight effect textures and the four `fx2_*` candidates redrawn in SOU-221 (2026-12-12).

The same rules apply to all of them:
- no image model;
- no input image;
- no external library or font;
- nothing traced.

The PNGs are renders of these files by Godot's own SVG loader (`Image.load_svg_from_string`, scale 1.0). The tool is `art_src/skins_fx/tools/export_fx.gd`, with no arguments.

## 8. Phase 4 redraw of the eight effect textures (SOU-243)

`docs/design/phase4-revamp/phase4-effects.md` part 3 asks for the eight textures in the Phase 2 and 3 rendering (a
soft inner shade, a rim light, a highlight), on the same 128 canvas, filling at least 85 % of the longer side,
white and light grey only, same file names and folders. The profiles and tints do not change.

**Kept (identity, from SOU-221):** every silhouette and its points (the four-point and the chubby five-point star,
the folded slip and the five-kink streamer, the bead and the pair, the curl and the breaking crest with their
foam), the counts (five points, two pearls, five kinks), the `#6B6B6B` edge 4 units outside the fill, one group
opacity 0.88, light from the upper left.

**Changed:**
- **Stars:** lighter tips (`#C6C6C6` and `#C8C8C8`); the facets away from the light shaded `#9C9C9C` at 0.28, the facets
  toward it lit white at 0.55; a radial white core; a white rim light just inside the lower-right edges.
- **Confetti:** the slip is scaled 1.1 (its box was about 80 %). It has a front gradient `#F3F3F3` to `#E0E0E0`, a back
  gradient `#A9A9A9` under the fold to `#C6C6C6`, a rim light on the back's lower edge and a lit corner on the front.
  The streamer is scaled 1.17. At 1.05 the Board's render (f5c93bb) measured its box at 78 % with a 14 px margin
  (the -20 degree turn shortens it); 1.17 gives about 87 %. Its front segments are `#E4E4E4` with an offset white lit side; its
  back segments are `#C0C0C0` with a `#D8D8D8` rim light.
- **Pearls:** the bead grows from r 50 to 52 (it was 84 %). The pearls are lighter (darkest `#B4B4B4`, was `#A6A6A6`)
  with a soft rim-light band, and each bead has **one** highlight with a soft halo. SOU-221's second dot is removed
  (part 13: one highlight per bead).
- **Ribbons:** the curl is scaled 1.1 (it was about 80 %). The band is `#B0B0B0` with a lit centre stripe `#D6D6D6`.
  The foam (the lighter edge) gets a `#E6E6E6` lower-right crescent, and one white highlight runs along the lit side
  of the band.

**Peak area (S17):** the stars, the pair and the wave keep their SOU-221 footprints. The bead grows 7.5 %. The
slip grows 21 %, the streamer 37 % and the curl 21 %. The Board's render of run 2 passed S17 for confetti at
4593 px2 of 14989 (with the streamer at 1.05). Their profiles had the most headroom (confetti 18 x 28 to
36 px, ribbons 6 x 48 to 64 px). `tools/check_skin.gd` is the authority. If one is over, its fill is reduced first,
then the data (m6 4.5).

**Export:** `art_src/fx/tools/export_fx4.gd` (SOU-243) renders these eight sources to `assets/skins/fx/<id>/` and
writes the review sheets to `art_src/review/SOU-phase4-fx/`. `tools/export_fx.gd` (section 6) still renders the same
sources the same way, but its sheets are SOU-221's.

**Provenance:** original, hand-authored SVG text by `game-artist` (SOU-243, 2026-12-21), redrawn from this role's
SOU-221 sources. No image model, no input image, nothing traced.

## 9. The painted textures (SOU-264, Phase 4 B5)

**Board, 2026-12-24**, on the 8 images and the old-against-new film: "Duyet, dua vao game" (approved, put it in the
game). The film drew the new textures with the tints and fades of `docs/design/m6-design.md` 4.5 (SOU-264), so those are
approved with them.

**Sources:** `ai/<texture>.webp`, one per texture (1254 x 1254): grey art on a flat magenta background, put in the
repository by the Board Operator as PNG and stored here as **lossless** WebP (the exporter's `--convert` wrote them and
checked them pixel for pixel against the PNGs; the PNGs are not committed). The folder name is the Board Operator's.

**Export:** `tools/export_fx.gd` repeats the film's two steps exactly (the Board Operator's cut-out and tone curve, kept
outside the repository as `art_src/review/SOU-264/ref/b5key.gd.txt` and `fx.gd.txt`):
1. unmix the magenta (alpha from how far green falls under red and blue against the background; grey from green);
2. centre the shape's box (alpha over 100/255, grown 2 px) in a square, Lanczos to 124 px, placed 2 px in from each
   side of the 128 x 128 canvas;
3. alpha x 0.9;
4. the tone curve: grey under 0.62 times 0.45 (a deeper outline), 0.62 to 0.82 rising from 0.28 to 1.0 (cleaner light
   areas), above 0.82 unchanged. Neutral grey only (r = g = b), so the tints colour them.

```
godot --headless --path . --script res://art_src/skins_fx/tools/export_fx.gd -- [--convert]
godot --headless --path . --import
```

It writes the 8 PNGs to `assets/skins/fx/<id>/` (same names and folders as before), turns mipmaps on in their `.import`
sidecars (the particles draw a 128 px texture at 28 to 64 px) and writes `art_src/review/SOU-264/export.txt`. It exits 1
on a failed check: 128 x 128, alpha at most 0.9, the shape at least 85 % of the longer side, neutral grey.

**Measured (export.txt):** all 8 are 128 x 128, alpha max 0.898, the shape 124 px on its longer side (97 %), neutral
grey, and **identical** to the film's textures (`ref/thu_128/`, 0 pixels differ).

**Note:** `art_src/fx/tools/export_fx4.gd` (SOU-243, outside this Task) still lists the deleted SVGs in its run 2 and
would now stop with a read error there; it must not be run for the skin textures again (they come from this tool).
The icon byte-copy check of the old exporter is gone with it; the icons themselves are unchanged.
