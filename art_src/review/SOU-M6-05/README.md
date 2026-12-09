# SOU-205 (M6-05) review evidence: merge effects, Skins icons, card parts

The art and its standard are in `art_src/skins_fx/` (see its `README.md`). The exports go to:
- `assets/skins/fx/<fx_id>/` (particle PNGs, written by the exporter);
- `assets/ui/art/m6/` (SVG icons, committed with their `.import` sidecars).

**Not rendered yet.** `godot --script` is not in the allowed commands for `game-artist`, and no other allowed tool can rasterise SVG. So the Board runs, from the repository root:

```
godot --headless --path . --script res://art_src/skins_fx/tools/export_fx.gd
godot --headless --path . --import
```

The first command writes these files into this folder, and the 8 particle PNGs into `assets/skins/fx/`:

| File | What it shows |
|---|---|
| `fx_splash.png` (2400 × 2000) | **Rows:** Classic, Sparkle Burst, Confetti Pop, Pearl Shimmer, Tide Ribbons. **Columns 1 to 4:** a crab + crab merge (the clownfish, collider radius 93 px) at 1:1 on the standard water, at t = 0, 0.15, 0.3 and 0.45 s. **Columns 5 and 6:** a shark + shark merge (the whale, radius 243 px) at t = 0.15 and 0.3 s, scaled 0.4. The motion is a copy of `bubble_ring()` in `scripts/game/effects.gd` (12 particles, 0.6 s, speed 18). A skin alternates its two textures and its tints by index |
| `fx_candidates.png` | the same frames for the four rejected B textures, each in its effect's tints |
| `fx_textures.png` | one row per effect. Textures A1, A2 and B at 2× nearest on grey, then each A texture in each tint at 64 px, then at the game sizes 25 px (clownfish merge) and 38 px (whale merge), on the water |
| `icons_sheet.png` | **Rows** (chips, menu icon, equipped check): each at 128, 96, 64, 48 and 32 on cream, on a 104 px chip, and its B candidate at 96 and 48. **Below them:** the menu row of five (168 × 140 plates, icons at 80, no labels) on the sky colour; the three chips; three skin cards (Equipped: ring and check; New: `tag_new`; Earned locked: navy silhouette and lock); every new icon at 48 and 32 in greyscale |
| `preflight.txt` | per texture: size, painted box, maximum alpha, white or grey only, on-screen footprint and coverage against Classic (E2), KB per effect. The E4 tint distances. Per icon: canvas, painted box inside the live area, the colours used, and whether the `assets/ui/art/m6/` copy is identical |

## Checklist m6-design 4.8 for the four merge effects (author's state; not an approval)

| # | Check | State |
|---|---|---|
| S17 | Counts, area, lifetime, speed equal Classic's (E1, E2); first frame on the same frame (E5) | **Art side:** each texture's footprint is below the Classic bubble's at the same scale. By construction, measured in `preflight.txt`. **Counts, lifetime, speed and timing:** the engine test of M6-08; the art adds no number |
| S18 | Tints avoid `#FF5C5C` and the bloom wash; no number, no "×2", no flash (E4) | There is no text, number or glow in any file. The tint distances are in `preflight.txt`. There is one risk to watch: Sparkle `#FFC933` is close to the golden pop gold (see the art README, §2) |
| S19 | Reduce Motion shows Classic's fade (E6) | engine (M6-08); no art |
| S21 | Size on disk | the 8 effect SVG sources total 12.4 KB (1.3 to 1.7 KB each, measured with `wc -c`); PNG KB per effect in `preflight.txt` (budget 200 KB) |

Icons and card parts follow style sheet §11, §20.1 and §22.5. The SVG copies in `assets/ui/art/m6/` imported with no error or warning (`godot --headless --path . --import`, run by `game-artist` on 2026-12-09).

## UNVERIFIED until the Board renders

- every number in `preflight.txt`, and that every file parses in ThorVG. That covers the group `opacity`, the `mask` cut-outs, the gradient on the `ribbon_s` stroke and the objectBoundingBox radial gradient of `pearl_pair`;
- the look at target size:
  - whether the thin sparkles (about 3 px strokes at a clownfish merge) read on the light top water;
  - whether the round-2 ribbons (stroke 12, about 4.7 px at a clownfish merge) read past the first frame on the blue and deep pools. At stroke 8 they did not (`director` review, 2026-12-09);
  - whether Pearl Shimmer's pale tints show against the top water at all;
- whether Sparkle Burst reads apart from the bloom golden pop (it needs the engine with a bloom; M6-08 / M6-12);
- the icons at 48 px and on the real Skins screen (M6-10);
- that the reasons for rejecting each B candidate hold at target size.
