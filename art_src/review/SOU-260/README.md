# SOU-260 review material

- **Engine renders** (the PNG files and `perf.txt` in this folder): made by the Board Operator on 69d9574 with
  `tools/render_pool_review.gd` (28 of 28, no error):

      godot --path . --audio-driver Dummy --script res://tools/render_pool_review.gd -- art_src/review/SOU-260

  - `scene_<id>_1080x1920.png`: the 11 scenes in play with a full pile and the limit line; `contact_sheet.png`
  - `empty_sheet.png`: the 11 scenes with no piece (to judge the plants)
  - `standard_1080x2640.png`, `standard_1440x1920.png`
  - `pile_t6_the_deep_<set>.png`, `pile_t8_abyss_gate_<set>.png`: Classic, Candy Shore, Neon Reef
  - `motion_strip_standard.png`: 4 frames 2 s apart (sway, light, a swimmer)
  - `tray_closed.png`, `tray_open.png` (the fan open), `shop.png` (after its fade-in), `skins_<theme>.png`
  - `perf.txt`: draw calls, texture and video memory, frame time and scene switch, standard scene, full pile,
    on the Board Operator's machine
  The commits after 69d9574 change only the S13 exception rows of `data/balance.json`, the check and its tests,
  which change no picture.
- `check_skin_report.txt`: the full `tools/check_skin.gd` report on the shipped files, 0 FAIL, with every
  painted-scene exception it used (Board decision 2026-12-24, `skin_painted_water_exceptions`).
- `export_report.txt`: `tools/export_pool_ai.gd` (sizes, WebP quality, error against the source, plant and icon
  boxes).
- `cpu_preview/`: **not engine renders**, and older: CPU composites of 4c6d2e0 (its plants and the unmirrored
  Pop). The engine renders above replace them for review.
