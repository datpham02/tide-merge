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
| `mock_aquarium_1080x1920.png` | My Aquarium laid out to `docs/design/phase2-revamp/phase2-design.md` 2.1 / 2.2 (1080 x 1920, no insets): ribbon in its 560 x 120 box, coin pill without "+", the tank 952 x 1076 on Blue Lagoon (bottom-anchored, top-cropped, clipped to the radius 48 glass) with the light, the 11 residents on the six rows of 3.2 (no bubble), kelp, treasure chest (selected: gold outline and the landing mark), coral castle, starfish and the glow jelly lamp, the two front corners in their 260 x 420 boxes, the frame; six tabs 136 x 136 (Shells and rocks selected, gold plate); the card strip with the four states of 4.3 (Owned with the in-tank mark and the count chip, Place, Buyable with the real coin, Can't afford on the hatched plate); Back |
| `mock_book_list_1080x1920.png` | Ocean Book list (5.1) at 9 / 11: the header with the bar, seven seen cards, two new (seal), two locked (grey card, navy silhouette, lock, "???"); the group chips tinted in the group colour (approved) |
| `mock_book_list_full_1080x1920.png` | the list at 11 / 11: gold header with the crown and the shine's eight sparkles |
| `mock_book_page_giant_1080x1920.png` | the Whale page (5.2): the gold-to-violet stage 760 x 700 with the creature at the 5.2 radius, the size chip, the fact on the speech-bubble note, three stat tiles (Reward with the check and the real coin), arrows and Back |
| `mock_book_page_locked_1080x1920.png` | the Blue whale page locked: navy silhouette and lock on the stage, "???", the hint on the note, "---" on the data tiles, the reward dimmed without the check |
| `*_vs_before.png` | each mock at half size beside its `docs/design/phase2-revamp/before_*.png` |
| `parts_sheet.png` | every export at its size (shrunk to the cell where larger) with its name and size |
| `backdrops_sheet.png` | the four backdrops in the frame with the light and the front corners at the two extreme tank heights of 2.2: 896 (the top 904 px cropped) and 1796 (the whole file) |
| `panels_stretch_sheet.png` | every nine-patch at 300 / 600 / 900 wide |
| `preflight.txt` | the check report of the run (sizes, backdrop crop rows and corners, fade borders, weight, font) |

Round 1 (the Board's render of the `3c21104` sources) is the previous commit of these files on this branch; round 2
overwrites them. Until the Board's round 2 render lands, the files here are round 1 and every round 2 claim is
`UNVERIFIED`.
