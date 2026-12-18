# Review evidence: UI revamp Phase 3 art (SOU-234)

Written by `art_src/phase3/tools/export_phase3.gd` (see `art_src/phase3/README.md`). Until the Board has run the
exporter this folder holds only this file: `game-artist` cannot run `godot --script`, so every PNG here is produced
by the Board's render and committed on the task branch afterwards.

Expected files after the render:

- `mock_skins_creatures_1080x1920.png`, `mock_skins_effects_locked_1080x1920.png`, `mock_shop_1080x1920.png`,
  `mock_ranking_list_1080x1920.png`, `mock_ranking_empty_1080x1920.png`, `mock_ranking_signed_out_1080x1920.png`
- the same six as `*_vs_before.png`, each beside its `docs/design/phase3-revamp/before_*.png`
- `parts_sheet.png`, `marks_sheet.png`, `panels_stretch_sheet.png`
- `preflight.txt`, the check report (exit code 1 on any failure)
