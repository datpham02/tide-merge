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
navy `#2B2D42` on plankton 10.5, shrimp 3.8, crab 3.6, clownfish 5.2, puffer 12.2, turtle 10.1,
octopus 5.1, dolphin 6.9, shark 6.4, whale 10.3; the light `#EAF6FF` on the blue whale 6.3
(navy is 1.97 on its deep blue `#013EF9`).

## 2. Full pool at 1080 x 1920, before and after

`pool_1080x1920_<set>_<water>_{before,after}.png`: the same frozen pile (the Skins preview
tableau with Buoy, Pearl and Jellyfish) with the full HUD:

- `cs_neon_reef_pt_twilight_reef`, `cs_candy_shore_pt_emerald_cove`,
  `cs_classic_pt_twilight_reef`, `cs_classic_pt_emerald_cove` (asked by the Task)
- `cs_neon_reef_pt_classic` (the standard water, for finding D below)

`ladder64_<set>_<water>_after.png`: the 11 creatures at 64 px over the water, near the top and at
40 % depth (S8), for the three sets on both new waters and Neon Reef on the standard water.

## 3. Skins and Home

- `skins_1080x1920_cs_neon_reef.png`: Skins, creature sets, Neon Reef selected (Classic equipped).
- `home_1080x1920_cs_neon_reef.png`: Home with Neon Reef equipped.

## Checks that still fail (no number loosened, no art edited): Board decision needed

| | Check | Value | Limit | Picture |
| --- | --- | --- | --- | --- |
| A | S7 crab | 1 px of alpha 245 at (150, 281), depth just over 3 px, at the tip of the outline notch between claw and body | every px deeper than 3 px opaque | `s7_crab_150_281_x16.png` |
| A | S7 octopus | 1 px of alpha 247 at (150, 352), same kind | same | `s7_octopus_150_352_x16.png` |
| B | S9 shrimp | 64 px filled silhouette differs from Classic by 0.0561 (56 of 999 cells; the old Neon shrimp: 0.0450) | 0.05 | `s9_shrimp_64px_xor.png` (grey both, red Neon only, blue Classic only) |
| C | S13 P2 hue, `pt_twilight_reef` | hue 251 to 336, 7 samples above its exception 327 | row `pt_twilight_reef` of `skin_painted_water_exceptions` | `pool_1080x1920_*_pt_twilight_reef_after.png` |
| C | S13 P2 hue, `pt_emerald_cove` | hue 53.08 to 171, 2 samples below its exception 54 | row `pt_emerald_cove` | `pool_1080x1920_*_pt_emerald_cove_after.png` |
| D | S13 P3 on the standard water | Neon Reef dolphin dE 1.67 (at 40 % depth), Neon Reef whale dE 5.78 (top) | 8.4 | `ladder64_cs_neon_reef_pt_classic_after.png` |
| E | `test_creatures_ai` set difference | Neon Reef shrimp vs Candy Shore shrimp mean colour dE 2.6 | 6 | `blink_cs_neon_reef_after.png` vs Candy Shore |

A and B come from the new sources, not from the eye data: they are unchanged after the eyes were
measured again, and the S7 pixels are in the base layer outside every eye ellipse. C, D and E are
new with this art. The creature-water contrast (P3) passes on both new waters for all three sets:
`pt_twilight_reef` minimum dE 14.88 (Neon Reef shark), `pt_emerald_cove` 14.47 (Candy Shore turtle).
