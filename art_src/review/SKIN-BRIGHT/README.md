# SOU-270: brighter Neon Reef and lighter theme waters, review pictures

All PNG files here except `s7_*` and `s9_*` are real engine renders (Godot 4.6.3, Forward Plus,
windowed, off-screen viewport) made with `tools/render_skin_evidence.gd`:

    godot --path . --audio-driver Dummy --script res://tools/render_skin_evidence.gd -- <out_dir>

The tool runs on in-memory stand-ins for the settings and the progress and writes only PNG files.
"before" = the branch with the old Neon layers and the old waters put back (git `HEAD` files,
imported again); "after" = this branch. Classic and Candy Shore files are the same in both.

## 1. Blink sheet (all 11 Neon Reef creatures, large)

- `blink_cs_neon_reef_after.png`, `blink_cs_neon_reef_before.png`: each creature in its bubble at
  radius 120 px (the game's `PieceVisual`), eyes open on the left, closed on the right.
- `sheets/blink_cs_neon_reef.png`, `sheets/eyefill_cs_neon_reef.png`, `sheets/preflight.txt`: the
  export tool's own sheets and its full check log (`tools/export_creatures_ai.gd`).

Lash colour per creature (WCAG contrast to the skin under the eye, at least 3:1):
navy `#2B2D42` on plankton 10.5, shrimp 3.5, crab 3.6, clownfish 5.2, puffer 12.2, turtle 10.1,
octopus 5.1, dolphin 11.1, shark 6.4, whale 9.2; the light `#EAF6FF` on the blue whale 6.3
(navy is 1.97 on its deep blue `#013EF9`).

## 2. Full pool at 1080 x 1920, before and after

`pool_1080x1920_<set>_<water>_{before,after}.png`: the same frozen pile (the Skins preview
tableau with Buoy, Pearl and Jellyfish) with the full HUD:

- `cs_neon_reef_pt_twilight_reef`, `cs_candy_shore_pt_emerald_cove`,
  `cs_classic_pt_twilight_reef`, `cs_classic_pt_emerald_cove` (asked by the Task)
- `cs_neon_reef_pt_classic` (the standard water)

`pool_1080x1920_<set>_pt_classic_dolphin_whale.png` (round 2, after only): the dolphin and the whale
near the top, at 40 % of the depth and on the floor of the standard water, for all three sets.

`ladder64_<set>_<water>_after.png`: the 11 creatures at 64 px over the water, near the top and at
40 % depth (S8), for the three sets on both new waters and Neon Reef on the standard water.

## 3. Skins and Home

- `skins_1080x1920_cs_neon_reef.png`: Skins, creature sets, Neon Reef selected (Classic equipped).
- `home_1080x1920_cs_neon_reef.png`: Home with Neon Reef equipped.

## Round 2 (Board 2026-12-25: "Đổi màu 3 con", then "Duyệt, đưa vào game")

The Neon Reef shrimp, dolphin and whale have the new SOU-271 colours. Every "after" picture and the
sheets were rendered again; "before" stays the state before SOU-270.

Board decisions on the round 1 findings:

| | Check | Decision | Now |
| --- | --- | --- | --- |
| A | S7 crab (150, 281) alpha 245, octopus (150, 352) alpha 247 | exception for exactly these two pixels | `skin_ai_translucent_px_exceptions`; pictures `s7_crab_150_281_x16.png`, `s7_octopus_150_352_x16.png` |
| B | S9 shrimp | exception at the new measured value | new shrimp 0.0571 (57 of 999 cells, under the 0.07 stop) in `skin_ai_silhouette_64_exceptions`; picture `s9_shrimp_64px_xor.png` (grey both, red Neon only, blue Classic only) |
| C | S13 P2 hue of the new waters | widen the two existing rows to the measured values | `pt_twilight_reef` hue_max 327 -> 337 (measured 336.00x, rounded outward); `pt_emerald_cove` hue_min 54 -> 53 (measured 53.08) |
| D | Neon dolphin and whale on the standard water | new colours, no exception | pass on every pool scene; `pool_1080x1920_cs_neon_reef_pt_classic_dolphin_whale.png` |
| E | Neon shrimp close to Candy Shore's | new colour, no exception | `test_creatures_ai` passes (mean colour dE at least 6) |

The new dolphin's skin is near-white (saturation 0.043 and up next to the eye; its eye highlights 0.000
to 0.004), so its eye data names `white_sat` 0.03: without it the eye fill found 4 skin samples and the
closed eye read as highlight. With it: 199 of 216 samples, nothing of the open eye left.
