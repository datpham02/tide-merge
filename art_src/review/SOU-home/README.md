# SOU-227 review evidence: Home revamp art (Phase 1)

`art_src/home/tools/export_home.gd` writes every image in this folder from the exported runtime PNGs. The
permission layer does not let `game-artist` run `godot --script`, so **the Board renders them**:

```
godot --headless --path . --script res://art_src/home/tools/export_home.gd
godot --headless --path . --import
```

| File | Shows |
| --- | --- |
| `home_mock_1080x1920.png` | the full Home at 1080 x 1920, built from the exported files and the game's creature PNGs: shark, puffer, crab, octopus, whale; clownfish in the avatar window. Mock labels use Fredoka paths |
| `home_mock_1080x2400.png` | the same at 1080 x 2400, with a 120 px top inset and a 60 px bottom inset |
| `home_mock_vs_concept.png` | half scale: the Board's concept, the 1920 mock and the 2400 mock side by side |
| `icons_sheet.png` | every icon on the ocean-blue target background, at its display size and at half size; the five nav icons on their tiles |
| `icons_nav_half.png` | the nav row at half size (a small-phone check) |
| `panels_stretch_sheet.png` | every panel and pressed state, nine-patch stretched to 600, 800 and 960 px |
| `preflight.txt` | the exporter's check report: sizes, bytes, mipmaps, font checks, total weight, errors |

In the mocks the rays are added (additive). Every other layer is alpha-blended. Creatures have no bubble on Home.

Status: written before the first render. The images, and the visual critique round that follows them, come after
the Board's render.
