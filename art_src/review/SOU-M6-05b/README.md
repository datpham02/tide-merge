# SOU-204 (M6-05b) review evidence: pool themes Twilight Reef and Emerald Cove

The art is in `art_src/pool_bg/themes/` (see its `README.md`). The exports are in `assets/pool_bg/themes/<theme_id>/`.

**Not rendered yet.** The permission layer refuses `godot --script` for `game-artist`, and no other allowed tool can rasterise SVG. So the Board runs, from the repository root:

```
godot --headless --path . --script res://art_src/pool_bg/themes/tools/render_themes.gd
```

It writes these files into this folder:

| File | What it shows |
|---|---|
| `mock_pt_twilight_reef_1920.png`, `_2400.png`, `_2640.png` | Twilight Reef at 1080 × 1920, 2400 and 2640 (the pool keeps its size, and its floor sits 60 px above the bottom). Behind it is the `data/skins.json` preview pile: shark, blue whale, turtle, clownfish, crab, puffer and shrimp (Classic), plus Buoy, Pearl and Jellyfish. It also shows the limit line at height 115 and the tide indicator. The shared near plants, sand, rays, caustics and swimmers use the theme's tint row and placement. The frame is drawn on top |
| `mock_pt_emerald_cove_1920.png`, `_2400.png`, `_2640.png` | the same for Emerald Cove |
| `review_sheet.png` (1620 wide) | **Row 1:** standard (Classic), Twilight A, Emerald A at 0.5. **Row 2:** Twilight far candidate B, Emerald far candidate B, tier 5 Kelp Reef (for the Emerald comparison) at 0.5. **Row 3:** Twilight water, far and mid, then Emerald water, far and mid, at 0.27 on grey. **Row 4:** the 64 px ladders for the standard, Twilight and Emerald waters. Each scene has 3 sets (Classic, Candy Shore, Neon Reef) × 2 rows; each row is two bands, top tone \| 40 % tone, then y 1150 tone \| floor tone. These are the P3 sample points, and the ladders serve S8 for the themes |
| `preflight.txt` | the measured P2 (play-area luminance min and max, hue range), P3 (the minimum ΔE at each of the four sample points and the closest creature), P4 (warm pixels in the tide band), P5 (navy, far opacities, near and swimmer counts), P6 (mid and far heights) and P9 (sizes). The standard scene is listed first as INFO only, for comparison |

## Checklist m6-design 4.8 for each pool theme (author's state; not an approval)

| # | Check | Twilight Reef | Emerald Cove |
|---|---|---|---|
| S11 | Pile test at 1920, 2400 and 2640 | mocks written by the renderer; **UNVERIFIED** until rendered and seen | same |
| S12 | Human test (five testers, five seconds) | after integration, on the phone (M6-12) | same |
| S13 | P2 and P3 | by hand: pass (minimum ΔE ≈ 13.5; play-area minimum luminance ≈ 0.160); `preflight.txt` measures them | by hand: pass (minimum ΔE ≈ 14.7; minimum luminance ≈ 0.31) |
| S14 | Overlays visible (P7) at the lowest and highest tide | the mock shows the limit line and the tide indicator at height 115. The current, shark, bloom, slack, timer and meter need the engine (M6-08 / M6-12) | same |
| S15 | P4 and P5 | no navy, far 0.22 / 0.32, 2 swimmers at 0.18, 5 near plants outside x 260–740; the P4 scan is in the preflight | no navy, far 0.18 / 0.24 / 0.32, 2 swimmers at 0.16, 6 near plants outside the band |
| S16 | mid and far look nothing like a special and stay within the §25.1 heights; frame, shared art and order unchanged | yes by construction; heights in the SVG headers and the preflight | same |
| S21 | Size | 10.3 KB (≤ 150) | 8.6 KB |

**UNVERIFIED until the Board renders:**
- the look at target size;
- how the pieces read on each theme, especially the whale and the octopus on Twilight's periwinkle middle and the Candy turtle on Emerald's teal;
- whether the shared jellyfish swimmer, tinted violet at 0.18 on Twilight, stays clearly apart from the Jellyfish special (it has no outline and no bubble, but the director should look at it);
- every number in `preflight.txt`.
