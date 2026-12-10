# Tide Merge skin checklist (QA, first draft)

Task: SOU-206 (M6-09). Source: `docs/design/m6-design.md` section 4 (the rules) and 4.8 (the checklist), AC-22 to AC-24. Owner of this document: `qa` (this draft is written by `gameplay-programmer` with the tool, for `qa` to take over in M6-12).

A skin is **not merged** until its Task shows the table of section 3 filled, with the screenshot evidence committed in `art_src/review/<TASK-KEY>/` and cited by path. "Tool" rows are filled from the output of `tools/check_skin.gd`; "Eye" rows are filled from screenshots at the stated sizes.

## 1. Run the tool

From the repository root, after `godot --headless --path . --import`:

```
godot --headless --path . --script res://tools/check_skin.gd
```

The tool reads `data/skins.json` and checks **every** item in it (Classic included), plus the standard pool scene and the 8 tier scenes of the pool redo. It prints one block per skin and one line per check:

```
== cs_candy_shore
  S1   PASS  silhouette XOR to Classic: 11 of 11 pass; worst ...
```

- **PASS**: the check holds for everything it covers (for a creature set: all 11 creatures).
- **FAIL**: it does not; the lines under it name each creature or part that fails and the measured value. The tool exits with code 1.
- **SKIP**: the skin's art is not in the build yet (for example a merge effect whose texture folder does not exist). A SKIP is **never** a pass: the row stays open until the art lands and the tool is run again.

The first lines of the report are the **calibration on Classic**: where a threshold is "calibrated by M6-09" (C5 chain colour difference, P3 creature-to-water difference), the tool measures Classic's own minimum and, if it is below the number in `data/balance.json`, uses 0.8 x Classic's minimum. For the P2 water floor it uses the darkest play-area colour of the redo's own scenes (standard and 8 tiers) when that is darker than the file (m6-design 4.4 P2: "if one does not [pass], the number is wrong and M6-09 corrects it"). Each one prints `CALIBRATED: data/balance.json <key> should read <value>`. Such a line is a request to `game-designer` to update the file (the tool never edits data).

### Calibration measured on 2026-12-09 (SOU-206)

| Key | File | Classic measures | Tool uses |
| --- | --- | --- | --- |
| `skin_adjacent_delta_e_min` | 20 | adjacent minimum 16.3 (whale to blue whale) | 13.0 |
| `skin_pair_delta_e_min` | 12 | all-pairs minimum 16.3 | 12 (holds) |
| `skin_water_creature_delta_e_min` | 12 | 10.5 (blue whale on tier 4 Open Water, y 1150) | 8.4 |
| `skin_water_floor_color` | `#1257B3` (lum 0.102) | tier 6 The Deep (lum 0.075, x 200 to 799, y 1100 to 1149) and tier 8 Abyss Gate (lum 0.067, y 950 to 1149) are darker inside the play area, from their own far layer | `#164695` (lum 0.067) |
| `skin_water_lum_max` | 0.85 | brightest 0.848 (tier 2 Sandbar) | 0.85 (holds) |

The floor calibration is the one to look at: it lets a theme be as dark as Abyss Gate's darkest play-area pixel. The alternative is to keep `#1257B3` and shrink `skin_water_play_area` (Abyss Gate's dark tints start at y 950). That is a design decision for `game-designer`.

### Findings on the shipped skins

The first run (SOU-206) found two failures, both fixed in the art by SOU-208:

- **Neon Reef dolphin, S2 (C8):** 16 px of the light edge lay within 2 units of the eye ring (Classic's `dolphin_eyes_open.png`). After SOU-208: 0 px, S2 passes.
- **Candy Shore blue whale, S13 (P3):** dE 7.3 to the standard water at the 40 % stop (`#2DB4E6`), under the calibrated 8.4. After SOU-208: dE 9.9, S13 passes.

With SOU-208 on `main` the tool reports 45 PASS, 0 FAIL, 8 SKIP. The SKIPs are the four merge effects' S17 and S18: their textures are not exported to `assets/skins/fx/` yet.

For QA (not a fail; tier scenes are not themes): on the tier scenes Candy Shore comes as close as dE 6.9 (blue whale on Shallows at y 1150), 7.9 (turtle on Kelp Reef) and 8.1 (dolphin on Open Water). A set is shown on the tier scenes in Climb levels (7.2), so S8 and S11 should look at those.

The same checks run in the test suite (`tests/test_check_skin.gd`, `test_shipped_skins_pass`), so a skin that breaks a tool check also turns the build red.

## 2. What the tool measures, and what it does not

| # | Tool measures | Still needs an eye |
| --- | --- | --- |
How the tool finds a pattern: every base colour comes from the art (Classic: the middle stop of the body gradient in `art_src/creatures/<id>.svg`; a set: `data-skin-base` in `art_src/skins/<set>/<id>.svg`). The tool re-renders Classic's drawing recoloured to the set's base with no overlay, the way the exporter does, and the **overlay** (pattern or light edge) is exactly where the shipped PNG differs from that render.

| # | Tool measures | Still needs an eye |
| --- | --- | --- |
| S1 | Alpha mask of each `base` layer against Classic's: symmetric difference over Classic's area at most `skin_silhouette_xor_max`. A missing file fails (C9). | - |
| S2 | Nothing visible beyond r `skin_reach_max` of the pivot; no overlay pixel within `skin_eye_clearance_units` of Classic's open-eye layer (the eye ring). | - |
| S3 | The outline navy pixels are where Classic's are (colour and width), and the ring just inside the silhouette edge is as navy as Classic's (no glow, no double outline, no recoloured outline). | The outline at 400 % on two creatures (join and cap shapes). |
| S4 | The declared base against Classic's: hue, luminance, grey creature saturation, contrast to the outline; and the PNG is that recolour (at least half the body is not overlay). | - |
| S5 | CIE76 dE of base colours: adjacent sizes and all pairs, against the calibrated minimums. | - |
| S6 | Pattern marks (overlay parts more than 10 px from any outline; nearer ones are the light edge): one tint, dE to the body under it, mark size (marks clipped by an outline, the outside or another shape are exempt), no straight band, no speckle. | The pattern reads as texture at 64 px; it is not a second colour. |
| S7 | No red-and-white banding, no near-white body, no pixel inside the body less opaque than Classic's. | No dome with hanging tentacles (Jellyfish shape). |
| S9 | The filled silhouette at 64 px equals Classic's. | - |
| S13 | Water + far + mid of the scene sampled every 10 px over the play area: not darker than the calibrated floor, hue and luminance limits; every creature of every set differs from the water (top, 40 %, y 1150, floor) by the calibrated minimum. On the 8 tier scenes P3 binds Classic only; the sets' minimum is printed for QA. | - |
| S15 | Warm shapes in the limit-line band (the theme as composed with its tinted sand and near plants), no navy in the three SVGs, each far tint's opacity, swimmer count and alpha, ray and caustic alpha, near plant count and placement. | The limit line on the theme at both tide extremes (that is S14). |
| S17 | An effect item has no field that could change a number; 1 or 2 textures of at most `skin_particle_texture_max_px`; drawn area no more than Classic's bubble. | First frame on the same frame as Classic (runtime test of M6-08). |
| S18 | 1 to 3 valid tints, none close to the limit-line red or the bloom wash; no texture pixel above `skin_particle_alpha_max`. | No number, no "x2", no flash in the texture. |
| S19 | No field that could change Reduce Motion. | With Reduce Motion on, the merge shows Classic's fade (runtime test of M6-08). |

The tool's own measurement settings (how a pixel is classed: navy within dE 10, overlay beyond dE 6 of the recolour, and so on) are constants at the top of `tools/check_skin.gd`, each with its reason. They are not design tunables.

## 3. The checklist (copy into the skin's Task and fill)

Skin: `<id>` · Category: `<creature_set | pool_theme | merge_effect>` · Task: `<KEY>` · Build: `<commit>` · Tool run: paste the skin's block of the report.

| # | Check | Applies to | Method | Result | Evidence |
| --- | --- | --- | --- | --- | --- |
| S1 | Silhouette XOR to Classic at most 0.12 for each of the 11 | Creature set | Tool | | report line |
| S2 | Reach inside r 190; nothing under an eye (2 units) | Creature set | Tool | | report line |
| S3 | Outline colour and width unchanged | Creature set | Tool + eye at 400 % | | report line; `art_src/review/<KEY>/closeup_*.png` |
| S4 | Hue ±25°, luminance ±0.15, grey stays grey, 3:1 to the outline | Creature set | Tool | | report line |
| S5 | Adjacent-size dE at least 20 and all-pairs dE at least 12 (or 0.8 x Classic) | Creature set | Tool | | report line |
| S6 | Pattern: one, dE ≤ 30, marks ≥ 10 units, no straight band | Creature set | Tool + eye | | report line; 64 px ladder |
| S7 | Not a special: no red-and-white banding, no white sphere, no translucent body | Creature set | Tool + eye | | report line; pile screenshot |
| S8 | Species test at 64 px on the water of Classic and of every owned theme: each of the 11 named correctly | Creature set | Eye (the 64 px ladder) | __ of 11 | `art_src/review/<KEY>/ladder_small*.png` |
| S9 | Silhouette test: the 11 filled black equal Classic's | Creature set | Tool | | report line |
| S10 | Size ladder at game size, in order, bubbles touching; greyscale copy keeps the size order plain (list close pairs) | Creature set | Eye | | `ladder_game_size*.png` |
| S11 | Pile test: seven pieces plus Buoy, Pearl, Jellyfish at 1080 x 1920, 2400 and 2640: every piece and special findable | Creature set, pool theme | Eye | | three `pile_*.png` |
| S12 | Human test: five testers, five seconds, each names the largest piece and the Buoy | First set and each theme | Eye | __ of 5 | tester notes |
| S13 | Water P2 (play-area floor `#1257B3`, hue, luminance) and P3 (top, 40 %, y 1150, floor) | Pool theme | Tool | | report line |
| S14 | Limit line, tide indicator, current, shark marker, bloom, slack, timer ring and meter ring visible at the lowest and the highest tide | Pool theme | Eye | | screenshots per overlay and tide |
| S15 | No warm shape over 12 px in the limit-line band; no navy in the SVGs; far 15 to 45 %; at most 2 swimmers at 0.14 to 0.28; at most 8 near plants outside x 260 to 740 | Pool theme | Tool + eye | | report line |
| S16 | `mid.svg` and `far.svg` do not look like a special and stay within the §25.1 heights; frame, shared art and layer order unchanged | Pool theme | Eye + data check | | screenshot; data test |
| S17 | Counts, area, lifetime, speed equal Classic's; first frame on the same frame | Merge effect | Test (tool + M6-08) | | report line; test name |
| S18 | Tints avoid `#FF5C5C` and the bloom wash; no number, no "x2", no flash | Merge effect | Test + eye | | report line; effect capture |
| S19 | Reduce Motion shows Classic's fade | Merge effect, trail | Test (tool + M6-08) | | report line; test name |
| S20 | Equipped in a seeded level: the same result as Classic (M6-AC-30) | All | Test | | test name |
| S21 | Size on disk within the budget of 13.1 | All | Data check | | test name |

Result: PASS, FAIL or UNVERIFIED (with the reason). A row the tool reports SKIP is UNVERIFIED.

## 3.1 State of the wave-1 skins (QA, SOU-215, 2026-12-10)

Owner of this document is now `qa`. The filled tables for every wave-1 skin are in `docs/qa/m6-acceptance.md` section 4. Summary on `main` at 776c15e: the tool rows (S1 to S7, S9, S13, S15, S17 to S19) are PASS for all 3 sets, 2 themes and 4 effects plus Classic (`check_skin: 53 PASS, 0 FAIL, 0 SKIP`); S21 is PASS. Eye rows S8, S10, S11, S14, S16 are UNVERIFIED (missing evidence: no theme screenshots, no greyscale ladder, pile only at 1080 x 1920; defects D1 to D3); S12 is pending the Board phone test; S20 is partial (colliders only, defect D5).

Reading note: the tool now reads the water floor from `data/balance.json` (`#164695`), so "P2 floor `#1257B3`" in the 4.8 text means that value (defect D6).

## 4. Screenshot sizes

Eye checks are made at 1080 x 1920, 1080 x 2400 and 1080 x 2640 (S11, S14), at 64 px collider (S8) and at 400 % (S3). Every screenshot is committed under `art_src/review/<KEY>/` and cited by path; a check whose screenshot cannot be produced is UNVERIFIED, never passed.
