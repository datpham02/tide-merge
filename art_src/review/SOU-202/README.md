# SOU-202 (M6-04) review: creature sets Candy Shore and Neon Reef

The sources are `art_src/skins/cs_candy_shore/*.svg` and `art_src/skins/cs_neon_reef/*.svg` (hand-authored overlays and base colours). The exporter is `tools/export_skins.gd`, and the rules are in style sheet section 27.

## How to produce the evidence (the Board runs this: `godot --script` is refused for game-artist)

From the repository root, on the task branch:

```
godot --headless --path . --script res://tools/export_skins.gd -- --review art_src/review/SOU-202
godot --headless --path . --import
```

The first command writes `assets/skins/cs_candy_shore/<species>_base.png` and `assets/skins/cs_neon_reef/<species>_base.png` (22 files, 512 x 512) and these files in this folder:

| File | What it shows | Checks |
|---|---|---|
| `preflight.txt` | per creature: base colour, hue / S / V / luminance change, contrast to the outline, pattern tint dE, silhouette XOR against Classic, pixels beyond r 190; per set: the chain dE for A (as authored) and B (no hue shift) | S1, S2 (reach), S4, S5, S6 (tint), S7 (near-white), S9, C9 |
| `ladder_game_size.png` | rows Classic, Candy Shore, Neon Reef at game size (10 px per pool unit, the 1080 x 1920 PoolLayout), resting on one line with bubbles touching, on the water gradient; below them the same three rows in greyscale | S10, set beside Classic |
| `ladder_small.png` | collider 64 px (left half) and 48 px (right half); rows Classic, Candy A, Candy B, Neon A, Neon B; upper block on the water top tone `#7EE0DB`, lower block on the bottom tone `#2E9FA8` | S8 (small size), candidates |
| `closeup_192.png` | each creature as a 192 px sprite; columns Classic, Candy A, Candy B, Neon A, Neon B | detail, S3 by eye, S6 by eye |
| `pile_1080x1920.png` | three 1080 x 1920 panels (Classic, Candy, Neon): a mock pool with seven resting pieces of mixed sizes (blue whale, shark, turtle, puffer, clownfish, crab, shrimp), Buoy, Pearl and Jellyfish, and the held plankton, with the limit line and walls | S11 at 1920 (the 2400 and 2640 screens need the engine) |

The exit code is 1 if any preflight check fails or any file cannot be rendered.

## Checklist (m6-design 4.8), creature sets

| # | Check | Candy Shore | Neon Reef |
|---|---|---|---|
| S1 | Silhouette XOR at most 0.12 | by construction (same paths); tool value UNVERIFIED | same |
| S2 | Reach inside r 190; nothing under an eye | reach by construction; dots hand-placed clear of the eye rings (each header) | edge segments hand-placed clear of the eye rings (each header) |
| S3 | Outline colour and width unchanged | never recoloured; overlays under the outline | same |
| S4 | Hue ±25°, luminance ±0.15, grey stays grey, 3:1 | hand-computed pass; tool UNVERIFIED | hand-computed pass; tool UNVERIFIED |
| S5 | Adjacent dE ≥ 20, pairs ≥ 12 (or 0.8 × Classic) | hand-computed adjacent minimum about 23 (dolphin/shark), all above 20; tool UNVERIFIED | hand-computed adjacent minimum about 36 (shark/dolphin), all above 20; tool UNVERIFIED |
| S6 | One pattern, dE ≤ 30, marks ≥ 10 units, no band | dots of 15.3 / 18.7 final units, scattered; tint dE UNVERIFIED | no pattern (light edge only) |
| S7 | Not a special | no banding, no near-white base, opaque body | same |
| S8 | Species test at 64 px | UNVERIFIED until `ladder_small.png` is rendered | same |
| S9 | Silhouettes equal Classic | by construction | same |
| S10 | Size ladder and greyscale ladder | UNVERIFIED until `ladder_game_size.png` is rendered | same |
| S11 | Pile test at 1920, 2400, 2640 | 1920 mock UNVERIFIED until rendered; 2400 / 2640 need the engine (M6-07) | same |
| S12 | Human test 5 of 5 | after integration (first set only) | not required (first set only) |
| S21 | Size within 3 MB per set | 11 PNGs of 512 x 512; expected well under 3 MB; UNVERIFIED | same |
