# M6 merge effects, Skins icons and card parts (SOU-205, M6-05; PROPOSED until `director` and the Board approve the render)

This file covers items 4 to 6 of `docs/design/m6-design.md` §13.1, plus item 7 for effects. The rules are m6-design §4.5 (E1 to E6), §2.1, §3.2, §3.3 and §6.1.

Everything here is hand-authored SVG. No image model was used and nothing was traced or copied (style sheet §13). Each file's header comment gives its geometry, its clearances and the reason for its shape.

This README is the art standard for these assets. The style sheet (`docs/art/style-sheet.md`) is outside this Task's write set. A follow-up Task can move this text into it as §28 "Skins: merge effects, icons, card parts".

## 1. Files

| Item | Source (`art_src/skins_fx/`) | Export | Notes |
|---|---|---|---|
| Sparkle Burst (`fx_sparkle_burst`, 150 coins) | `fx_sparkle_burst/sparkle_star.svg`, `sparkle_twinkle.svg` | `assets/skins/fx/fx_sparkle_burst/*.png` | tall four-point sparkle; smaller twinkle with unequal arms |
| Confetti Pop (`fx_confetti_pop`, 150 coins) | `fx_confetti_pop/confetti_disc.svg`, `confetti_square.svg` | `assets/skins/fx/fx_confetti_pop/*.png` | slanted paper dot; tumbling paper square with a fold |
| Pearl Shimmer (`fx_pearl_shimmer`, earned) | `fx_pearl_shimmer/pearl_bead.svg`, `pearl_pair.svg` | `assets/skins/fx/fx_pearl_shimmer/*.png` | shaded bead (light inside, nacre rim); two beads of a strand |
| Tide Ribbons (`fx_tide_ribbons`, earned) | `fx_tide_ribbons/ribbon_s.svg`, `ribbon_curl.svg` | `assets/skins/fx/fx_tide_ribbons/*.png` | S ribbon with one twist; inward curl showing its back on the outer turn. Stroke 12 on both (round 2, see below) |
| Creatures chip | `icons/chip_creatures.svg` | `assets/ui/art/m6/chip_creatures.svg` | a fish in its bubble |
| Pools chip | `icons/chip_pools.svg` | `assets/ui/art/m6/chip_pools.svg` | open water: surface line, seabed, coral, weed; no frame |
| Effects chip | `icons/chip_effects.svg` | `assets/ui/art/m6/chip_effects.svg` | splash crown: four drops over a puddle |
| Skins menu icon | `icons/menu_skins.svg` | `assets/ui/art/m6/menu_skins.svg` | hanger with a small sparkle |
| Equipped check | `icons/card_equipped_check.svg` | `assets/ui/art/m6/card_equipped_check.svg` | gold disc, navy check (colour glyph) |
| Equipped ring | `icons/card_equipped_ring.svg` | `assets/ui/art/m6/card_equipped_ring.svg` | 232 × 280 navy-gold-navy ring, nine-patch margins 48 |
| B candidates | `candidates/*.svg` | none | rejected; see §5 |
| Exporter and review renderer | `tools/export_fx.gd` | review folder | task-local, deterministic (kind 3) |

**No new art (m6-design 13.1 item 6):**
- **Lock:** `assets/ui/icons/m2/lock.svg`, on the round lock plate that `DecorCard` already draws.
- **Locked silhouette:** the creature base with its RGB set to navy and its alpha kept (style sheet §20.6).
- **"new" mark:** the M2 `tag_new` seal (style sheet §20.3; on the Book list card it is already the gold "new" dot).

## 2. Merge effect textures (E1 to E6)

| Rule | Value |
|---|---|
| Canvas | 64 × 64, transparent (`skin_particle_texture_max_px` = 64) |
| Colour | **white and greys only.** The engine multiplies the texture by a tint of `data/skins.json` (`modulate`): white takes the tint exactly, and a grey takes a darker tone of it (the tips, the fold, the twist, the nacre rim). No baked colour, so the tints stay data |
| Alpha | each file wraps opaque children in **one group `opacity`** (0.88, or 0.85 for the pearls), so the painted alpha is never above 0.9 and overlapping parts never stack (E2, `skin_particle_alpha_max`). Never 0.9 itself: it rasterises to 8-bit alpha 230 = 0.902, over the cap (Board preflight run, 2026-12-09); 0.88 is 224 = 0.878 |
| Size on screen | Classic draws its 32 px bubble at `clamp(r / 120, 0.35, 1.2)`. A skin texture is 64 px, so the engine draws it at **half that scale**: the same 32 px box (25 px at a clownfish merge, 38 px at a whale merge). Each shape's footprint stays below the Classic bubble's at the same scale (E2, measured in `preflight.txt`) |
| Drawn area (S17) | the sum of a texture's alpha, fitted into Classic's 32 px box (÷ 4 for a 64 px texture), is **at most 90 % of Classic's bubble** (208 px², so about 187 px²). `tools/check_skin.gd` S17 fails above 100 % (m6-design 4.8). The exporter fails a texture above 90 %, so there is a margin. At 64 px that is about 750 alpha-weighted px: for example a solid disc of radius 16 at opacity 0.85, or a stroke-12 line about 53 long with round caps at 0.88 (SOU-209) |
| Outline | none: navy is only on things you act on (I6) |
| Never | a number, "×2", a flash, a glow or bloom halo (E2, E4); a round gold bubble (the bloom golden pop); an even eight-spike burst (the Pop power-up); a five-point star (the level and Best star); a straight line or chevron (the Current); a wave band (the wave sweep) |
| Size on disk | at most 0.2 MB per effect (13.1 item 4); checked by the exporter |
| Line weight | line-shaped textures (the ribbons) use stroke 12, about 4.7 px at a clownfish merge. At stroke 8 (3 px) they faded out after the first frame on the blue and deep pools (`director` review, round 2) |

**Tide Ribbons, round 2 (`director` review, 2026-12-09).** In the first render both ribbons almost disappeared after the first frame on the blue pool and the whale's deep pool, at 55 % and 93 % of Classic's coverage. The fix is geometry only; the shape language, the group opacity 0.88 and the tints are unchanged:
- **`ribbon_s`:** stroke 8 -> 12, and the S scaled 1.15 about the centre: `M 11 53 C 41 55, 23 9, 53 11`. Its tightest bend has a centre-line radius of about 13, so the 12-wide stroke never folds over itself.
- **`ribbon_curl`:** stroke 8 -> 12, including the `#CFCFCF` back segment. The curl is redrawn with arcs round (30, 32) so the inner turn stays open at stroke 12: an outer turn of radius 18.5 over 230°, then an inner half-turn of radius 8.5 ending just below the centre. Every clear gap between stroke edges is at least 5 (the header lists all three). The old curl could not keep a gap of 5 at stroke 12, because its loop was only about 34 across.
- **Expected coverage**, estimated from the stroke length and to be confirmed by the Board's re-run: `ribbon_s` about 95 % of Classic, `ribbon_curl` about 140 %. Footprints about 32 % and 48 %, under the E2 limit of 100 %.

**S17 fix (SOU-209, 2026-12-10).** `tools/check_skin.gd` S17 (m6-design 4.8) caps a texture's drawn area at Classic's 208 px². The Board's run measured Confetti Pop at 275 (`confetti_square`), Pearl Shimmer at 322 (`pearl_bead`; `pearl_pair` was 217, also over) and Tide Ribbons at 289 (`ribbon_curl`; `ribbon_s` was about 200, under the cap by only 4 %). Only the geometry changed. The colours, greys, group opacities, gradients, tints and shape language stay as they were. Each changed texture now aims at about 80 % of Classic:

| Texture | Change | Drawn area, px² (share of Classic) |
|---|---|---|
| `confetti_square` | quadrilateral scaled 0.76 about its centre (31.5, 31); stroke 4 (the round corners) and the fold kept | 275 → about 170 (82 %) |
| `confetti_disc` | unchanged | about 179 (86 %) |
| `pearl_bead` | radius 22 → 16, gradient scaled with it | 322 → about 171 (82 %) |
| `pearl_pair` | radii 15 and 10 → 13 and 9; centres moved together, so the gap stays 5 | 217 → about 167 (80 %) |
| `ribbon_s` | the S scaled 0.8 about the centre; **stroke 12 kept** | about 200 → 166 (80 %) |
| `ribbon_curl` | outer turn cut from 230° to its last 90° (the quarter carrying the back side) and its radius 18.5 → 17; **stroke 12, inner turn and every gap of 5 kept** | 289 → about 166 (80 %) |
| `sparkle_star`, `sparkle_twinkle` | unchanged | about 134 and less (passes) |

The areas above are estimated from the geometry (area × group opacity ÷ 4). The SOU-205 numbers the Board measured agree with this method to within 1 px². The exporter's `preflight.txt` (`art_src/review/SOU-M6-fix2/`) gives the measured numbers.

The ribbons keep stroke 12 because round 2 showed that line weight, not length, keeps them visible as the particle shrinks to 0.4. The curl now needs no outer turn over its inner end: its end sits exactly at the outer turn's centre, so every outer point is 17 away (clear gap 5).

**Engine notes for M6-08** (`gameplay-programmer` owns the integration; nothing here changes code):
- **Textures and tints.** In `bubble_ring()`, particle `i` takes texture `i % textures` and tint `i % tints`. Everything else is unchanged: the count, lifetime, speed, travel, ease, fade and shrink stay Classic's (E1, E3, E5). The mock in `fx_splash.png` does exactly this.
- **Alpha.** The modulate alpha the mock uses is 1.0, because the texture already carries the cap (0.88 painted, cap 0.9). If the engine keeps Classic's 0.8, the skins get dimmer than in the mock (peak 0.70).
- **Orientation.** The mock draws the textures unrotated, as Classic is today. A fixed rotation per index (no random number) would make the confetti and the ribbons livelier. That is the engine's choice and not required.
- **Reduce Motion.** Classic's fade, whatever skin is equipped (E6).
- **Not skinned** (E4, D13): the swap burst (`swap_burst`), the sink bubble, the golden pop, the score pop, the wave sweep and the Pop power-up effect keep the Classic bubble.

**Tints (data, `game-designer`).** The exporter checks every tint against the limit red `#FF5C5C` and the bloom wash `#C9F25C` / `#E4FA8C` (E4).

Risk to watch: Sparkle Burst's `#FFC933` is close to the bloom golden pop's `#FFD35C`. Two things keep them apart:
- the golden pop is an extra ring of **round** bubbles, while the sparkles are thin four-point stars;
- the golden pop comes with the gold "×2" score pop.

If `director` or `game-designer` finds them confusable in play, the data fix is to give Sparkle Burst a paler first tint (for example `#FFE9A8`, already its third). That is a data edit, not an art change.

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

| Asset | A (chosen) | B (rejected, `candidates/`) | Why B fails |
|---|---|---|---|
| Sparkle Burst | four-point sparkle and twinkle | `sparkle_b_star5`: a five-point star | five-point stars are the game's reward sign (level stars, Best pill) |
| Confetti Pop | disc and square | `confetti_b_strip`: a curled strip | that is the Tide Ribbons language; two effects would differ by tint only |
| Pearl Shimmer | shaded bead and pair | `pearl_b_ring`: a soap-bubble ring | it is the Classic bubble; the earned skin would look like no skin |
| Tide Ribbons | S and curl | `ribbon_b_wave`: a straight wavy band | it reads as the Current's streak and the surface line |
| Creatures chip | fish in bubble | `chip_creatures_b_ladder`: three growing discs | round blobs read as bubbles, the Effects chip's subject |
| Pools chip | open seabed scene | `chip_pools_b_tank`: the U pool with water | the same sign as the Aquarium's tank at 48 px; a theme is the scene, not the container |
| Effects chip | splash crown | `chip_effects_b_ring`: eight dots round a disc | it reads as a loading spinner and has the Shrink power-up's symmetric frame |
| Skins menu | hanger | `menu_skins_b_shell`: a scallop shell with a star | the shell is the coin's motif, so it reads as coins or the Shop |

The reasons above are reasoned from construction. The renders (`fx_candidates.png` and the B column of `icons_sheet.png`) are for `director` to confirm them at target size.

## 6. Export

From the repository root (the Board runs it; `godot --script` is not an allowed command for `game-artist`):

```
godot --headless --path . --script res://art_src/skins_fx/tools/export_fx.gd
godot --headless --path . --import
```

The first command:
- writes the 8 PNGs into `assets/skins/fx/<fx_id>/`;
- writes the review sheets and `preflight.txt` into `art_src/review/SOU-M6-fix2/` (`SOU-M6-05/` before SOU-209), including `before_after.png` and `fx_splash_before.png`, which render the SOU-205 sources kept in `art_src/review/SOU-M6-fix2/before/`;
- exits 1 on any failed check.

The second command creates the PNGs' `.import` sidecars.

The icons need no export: `assets/ui/art/m6/*.svg` are byte copies of `art_src/skins_fx/icons/*.svg`, which the exporter verifies, imported as SVG as in M5 (§23.3).

## 7. Provenance

All files are original, written as SVG text by `game-artist` in SOU-205 on 2026-12-09. Five textures were edited by hand in SOU-209 on 2026-12-10 (S17 geometry only, see §2). The same rules apply to both:
- no image model;
- no input image;
- no external library or font;
- nothing traced.

The PNGs are renders of these files by Godot's own SVG loader (`Image.load_svg_from_string`, scale 1.0). The tool is `art_src/skins_fx/tools/export_fx.gd`, with no arguments.
