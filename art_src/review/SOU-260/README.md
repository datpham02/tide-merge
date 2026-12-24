# SOU-260 review material

- `cpu_preview/`: **not engine renders.** CPU composites made headless from the shipped files: each scene's
  picture (resized to 1000 x 1500 as the game draws it), the soft rays at the scene's alpha, one swimmer (whale)
  at the scene's tint and alpha, and the near plants at their real placement, scale, flip and tint. No pieces,
  no limit line, no HUD. `icons.png`: the three 160 px power-up icons on a navy plate.
- `check_skin_report.txt`: the full `tools/check_skin.gd` report on the shipped files (9 known S13 FAIL rows on
  the painted scenes, reported for the Board's decision, not loosened).
- `export_report.txt`: `tools/export_pool_ai.gd` (sizes, WebP quality, error against the source, plant and icon
  boxes).

The engine renders the Task asks for (all 11 scenes with a full pile and the limit line, the standard scene at
1080 x 2640 and 1440 x 1920, The Deep and Abyss Gate with each creature set, the 4-frame motion strip, the tray,
the Shop and the Skins screens, and `perf.txt` with draw calls, texture memory, frame time and the scene switch
time) come from `tools/render_pool_review.gd`, which needs a window. This run could not start a windowed Godot.
The Board Operator runs, from the repository root:

    godot --path . --audio-driver Dummy --script res://tools/render_pool_review.gd -- art_src/review/SOU-260

It writes 28 PNG files and `perf.txt` into this folder (a headless dry run of the same tool completes, 28 of 28,
0 errors). Since the Board Operator's review of 4c6d2e0: `empty_sheet.png` (the 11 scenes with no piece, to judge
the plants), `tray_open.png` with the fan really open (the tray is switched on for the shot; the tool reports an
error if the fan does not open), and `shop.png` / `skins_*.png` taken 1 s after the screen opens (after its
fade-in).

`cpu_preview/` shows the plants and icons of 4c6d2e0 (Pop not yet mirrored); the new ones are only in the engine
renders.
