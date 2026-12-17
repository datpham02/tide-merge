# SOU-230 review evidence: Phase 2 art (My Aquarium, Ocean Book)

Author: `game-artist`. Sources: `art_src/phase2/`; exports: `assets/ui/art/phase2/`; both are described in
`art_src/phase2/README.md`. Every PNG in this folder is written by `art_src/phase2/tools/export_phase2.gd`, which the
Board runs (the permission layer refuses `godot --script` for `game-artist`):

```text
godot --headless --path . --script res://art_src/phase2/tools/export_phase2.gd
godot --headless --path . --import
```

| File | Shows |
| --- | --- |
| `mock_aquarium_1080x1920.png` | My Aquarium: title ribbon, coin pill, the tank 952 x 1090 on Blue Lagoon with the light, 11 residents spread over four rows (no bubble), kelp, treasure chest (selected, `select_mark` under it), coral castle, starfish and the glow jelly lamp, the two front corners, the frame; six tabs (Shells and rocks selected); four cards (in tank, owned, place, selected); Back |
| `mock_book_list_1080x1920.png` | Ocean Book list at 9 / 11: seven seen cards, two new (seal and sparkle), two locked (grey card, navy silhouette, lock, "???") |
| `mock_book_list_full_1080x1920.png` | the list at 11 / 11: gold header with sparkles |
| `mock_book_page_giant_1080x1920.png` | the Whale page: gold stage, chip, size line, the fact on the note, three stat tiles, arrows and Back |
| `mock_book_page_locked_1080x1920.png` | the Blue whale page locked: navy silhouette and lock on the stage, "???", the hint on the note |
| `*_vs_before.png` | each mock at half size beside its `docs/design/phase2-revamp/before_*.png` |
| `parts_sheet.png` | every export at its size (shrunk to the cell where larger) with its name and size |
| `backdrops_sheet.png` | the four backdrops in the frame with the light and the front corners, each its own mood |
| `panels_stretch_sheet.png` | every nine-patch at 300 / 600 / 900 wide |
| `preflight.txt` | the check report of the run (sizes, flat top rows, fade borders, weight, font) |

Before the Board's render this folder holds only this file: the mocks and the preflight are `UNVERIFIED` until then.
