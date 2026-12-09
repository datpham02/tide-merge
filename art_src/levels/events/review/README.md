# SOU-187 review evidence (M5 art: trophies 7 and 8, Plankton bloom, Slack water)

Style sheet §23. Lane L1 (new assets in the approved §20, §21 and §22 families).

## Files

| Source | Export | Size | What it is |
| --- | --- | --- | --- |
| `art_src/aquarium/trophies/trophy_7.svg` | `assets/aquarium/trophies/trophy_7.png` | 512 (alpha 153..359 × 206..488) | Storm bell, scale 1.25 |
| `art_src/aquarium/trophies/trophy_8.svg` | `assets/aquarium/trophies/trophy_8.png` | 512 (alpha 149..363 × 126..488) | Abyss pearl gate, scale 1.3, the largest |
| `art_src/levels/events/bloom_glow.svg` | `assets/levels/events/bloom_glow.svg` | 64 × 512, stretched | gold-green wash, 25 % cap baked in |
| `art_src/levels/events/bloom_mote.svg` | `assets/levels/events/bloom_mote.svg` | 32 (drawn 10–24) | glowing mote |
| `art_src/levels/events/golden_pop.svg` | `assets/levels/events/golden_pop.svg` | 256 | merge pop in a bloom |
| `art_src/levels/events/slack_surface.svg` | `assets/levels/events/slack_surface.svg` | 128 × 32, tiled in x | flat-surface cue |
| `art_src/levels/events/chip_bloom.svg` | `assets/ui/art/m5/chip_bloom.svg` | 128 (shown ≤ 72) | Bloom chip glyph |
| `art_src/levels/events/chip_slack.svg` | `assets/ui/art/m5/chip_slack.svg` | 128 (shown ≤ 72) | Slack chip glyph |
| `art_src/levels/events/rule_bloom.svg` | `assets/ui/art/m5/rule_bloom.svg` | 128 | one-colour rule icon |
| `art_src/levels/events/rule_slack.svg` | `assets/ui/art/m5/rule_slack.svg` | 128 | one-colour rule icon |
| `art_src/levels/events/score_x2_badge.svg` | `assets/ui/art/m5/score_x2_badge.svg` | 96 × 56 | gold plate for "×2" (text by the UI) |
| `art_src/levels/events/tide_pause_mark.svg` | `assets/ui/art/m5/tide_pause_mark.svg` | 48 | pause mark on the tide indicator |

The SVG exports are byte-identical copies of their sources (the M3 method, style sheet §21); `godot --headless --path . --import` imported all ten with no error or warning.

## Candidates (L1)

| Asset | Chosen A | Rejected B | Why B fails |
| --- | --- | --- | --- |
| Trophy 7 | bell hanging in a gold yoke, clapper below | `art_src/aquarium/trophies/candidates/trophy_7_b_standing_bell.svg`: the bell standing on the plinth | without the hang and the clapper it is a dome on a base (cloche or cup), close to trophy 2's dome in the dark-shape test |
| Trophy 8 | two pillars and an arch round a dark doorway, a floating pearl | `.../candidates/trophy_8_b_ring_gate.svg`: one gold ring on a stand | a ring on a stand is trophy 4's silhouette (wheel on a post) and near trophy 6's orb; the design asks for two pillars |
| Bloom chip | sparkle with a small companion sparkle | `art_src/levels/events/candidates/chip_bloom_b_glow_dot.svg`: green disc with rays | sun / burst language of the Pop power-up and the win burst; a green disc can be read as the plankton piece |
| Slack chip | water slab with a dead-flat top | `.../candidates/chip_slack_b_three_lines.svg`: three flat lines | the "menu" / "=" sign; the three lines merge at 48 px |

## Rendering (run by the Board, 2026-12-09)

`game-artist` has no SVG rasteriser that the permission layer allows (the same as SOU-156 and SOU-175). The two trophy PNGs and the two review PNGs are made by the task-local `art_src/levels/events/tools/export_m5.gd` (Godot `Image.load_svg_from_string`, deterministic, the `export_m4.gd` method). The Board ran these on this branch on 2026-12-09 (4 PNGs written, 0 errors). Run them again after any source change:

```
godot --headless --path . --script res://art_src/levels/events/tools/export_m5.gd
godot --headless --path . --import
```

It writes `assets/aquarium/trophies/trophy_7.png`, `trophy_8.png`, and in this folder `review_sheet.png` (trophies 1–8 at tank scale, 7 and 8 on cards with their locked look and the B candidates, the dark-shape test of all eight, every icon at 128 / 96 / 64 / 48 on cream and on deep water, the chip A/B pairs, the badge and the pop) and `bloom_slack_water_1080.png` (the pool at 1080 wide: left half with the bloom glow at its cap, 24 motes, the golden pop and the Bloom chip, over a hungry-shark marker and two gust chevrons; right half with the slack flat surface and the Slack chip).

## Self-check (not an approval)

- Trophies: shared plinth path unchanged; GOLD / GOLD_DARK / GOLD_LIGHT + one accent each (cyan wave band; dark abyss with a cyan keystone gem); navy 8 scaled; one white highlight each; base y 488, pivot (256, 488); 8 is the largest (214 × 361 units, 7 is 204 × 281, 6 is 180 × 355). PASS by geometry.
- Icons: 128 canvas, live area kept (painted 15–113); navy outline 6 on the colour glyphs, navy only on the rule icons, mask cut-out only in `rule_slack`; gaps ≥ 5 at 128 (sparkles 14.6, slack calm line 13). PASS by geometry.
- Chip colours: Bloom `#C9F25C`, Slack `#2AA6E0` / `#D6F4FF`: none white, `#FF5C5C`, `#FFC531`, `#FF7A00`, `#D03FF0`. PASS.
- Glow ≤ 25 %: the file's strongest stop is 25 % (at the floor). PASS by construction.
- No text, no Google or Play mark, no bubble on any VFX. PASS.
- Write set: only files under the six write-set paths. PASS (`git status --short`).
## Critique round 1 (1 of 2; on the Board's render)

Opened `review_sheet.png` and `bloom_slack_water_1080.png`, plus two enlarged crops made with `art-ops.py crop` in `round1/`: `chips_crop.png` (Bloom and Slack at 64 and 48 px, colour and one-colour, on cream and on deep water `#0E4FA0`) and `glow_marker_crop.png` (the glow at its cap over the shark marker and the golden pop).

- Trophy PNGs: PASS. Both 512 × 512 RGBA, base on y 488 like trophy 6 (alpha bottom 488). 8 is the largest (214 × 362 px), 7 is 206 × 282, 6 is 190 × 356.
- Dark-shape test of 7 and 8 among 1–6 (sheet row 3): PASS. 7 is the only open frame (yoke with a bell in it); 8 is the only full-width arch slab with a keystone nub. Neither one matches the star, lighthouse, bowl, wheel, crown or lantern. The rejected B shapes would have collided, as the cards show: the standing bell with trophy 2's dome, the ring gate with trophy 4.
- Trophies at tank scale (sheet row 1): PASS. Same plinth, same gold, and the height steps up to 8. 7 is shorter than 6 (the lantern is tall and thin), but 7 is the wider, heavier trophy and 8 is clearly the largest.
- Chips at 48 px on cream: PASS. The sparkle and the flat slab read by shape. The Bloom companion sparkle is about 8 px but still separate from the main one.
- Chips at 48 px on deep water: PASS with a note. The navy outline disappears into `#0E4FA0`, but the green sparkle still reads, and the slab reads by its `#D6F4FF` top band. In the HUD the chips sit on the cream chip plate (as in the water render), so this is the worst case, not the shipped case.
- One-colour rule icons at 48: PASS on cream. On deep water they are navy on navy-blue, the same as every earlier rule icon; they are meant for cream cards and panels.
- Glow at its 25 % cap over the shark marker: PASS. The ring moves from `#D03FF0` to about `#C958D0` and stays clearly magenta against the green wash. The fin badge and the navy outline are unchanged. The gust chevrons stay white with a navy rim and read fully. The golden pop reads warm against green.
- Motes: PASS. They have no rim (not bubbles) and are never brighter than the chevrons. One mote overlaps the marker ring in the render. Mote placement is runtime work (`gameplay-programmer`); I suggest keeping motes out of a marker's ring radius.
- Slack surface: PASS. The flat white line at the top, against the normal wave, reads as "no tide". It is not red.

No item failed, so nothing was changed or re-exported in round 1.

Not in this Task: the catalogue entries for trophies 7 and 8 (`data/aquarium.json`, M5-02, `game-designer`).
