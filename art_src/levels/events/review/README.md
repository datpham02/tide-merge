# SOU-187 review evidence (M5 art: trophies 7 and 8, Plankton bloom, Slack water)

Style sheet §23. Lane L1 (new assets in the approved §20, §21 and §22 families).

## Files

| Source | Export | Size | What it is |
| --- | --- | --- | --- |
| `art_src/aquarium/trophies/trophy_7.svg` | `assets/aquarium/trophies/trophy_7.png` (**not yet rendered**, see below) | 512 | Storm bell, scale 1.25 |
| `art_src/aquarium/trophies/trophy_8.svg` | `assets/aquarium/trophies/trophy_8.png` (**not yet rendered**) | 512 | Abyss pearl gate, scale 1.3, the largest |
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

## Rendering (Board action needed)

`game-artist` has no SVG rasteriser that the permission layer allows (the same as SOU-156 and SOU-175). The two trophy PNGs and the two review PNGs are made by the task-local `art_src/levels/events/tools/export_m5.gd` (Godot `Image.load_svg_from_string`, deterministic, the `export_m4.gd` method). Please run, from the repository root:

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
- UNVERIFIED — the look at target size (48–72 px chips, trophies at tank scale, glow over the pool): not rendered, no allowed rasteriser.
- UNVERIFIED — the dark-shape test of trophies 7 and 8 against 1–6: needs `review_sheet.png`.
- UNVERIFIED — the trophy PNGs: not yet written; the catalogue entries for 7 and 8 (`data/aquarium.json`, M5-02, `game-designer`) are not in this Task.
