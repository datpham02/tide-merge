# UI revamp Phase 4 art: the game screens (SOU-242)

Author: `game-artist`. Direction: the approved Home (SOU-227), My Aquarium and Ocean Book (SOU-230..232), Skins, Shop
and Ranking (SOU-234) in `art_src/home/`, `art_src/phase2/`, `art_src/phase3/` and their runtime PNGs, the brief
`docs/design/phase4-revamp/README.md` with its eleven `before_*.png`, and the spec `phase4-screens.md` (part 11 is
the file list, parts 2 to 7 the boxes). Every file here is hand-authored SVG text. No image model was used, nothing
was traced, and nothing was copied from another game. No creature, no number and no label is painted into any file;
no `<text>`, `<image>` or font anywhere (the "NEXT", "FREE", "x n" and every title are set by the UI).

## Pipeline

| Step | Command (repository root) | Who |
| --- | --- | --- |
| Export, check, review sheets | `godot --headless --path . --script res://art_src/phase4/tools/export_phase4.gd` | Board (the permission layer does not let `game-artist` run `--script`) |
| Import the new PNGs | `godot --headless --path . --import` | Board or `game-artist` |

`tools/export_phase4.gd` is a task-local artwork production script (kind 3), started from
`art_src/phase3/tools/export_phase3.gd`. It is deterministic and writes only into `assets/ui/art/phase4/` and
`art_src/review/SOU-phase4-screens/`. It also writes `art_src/review/SOU-phase4-screens/preflight.txt`, the check
report:

- no `<text>`, `<tspan>`, `<textPath>`, `<image>`, `<foreignObject>` or `font-family` in any SVG
- each PNG has its expected size; no side is above 2048
- every file has a transparent top-left pixel (every Phase 4 file is a rounded, round or ribbon shape)
- **new:** the five glass plates over the water (`hud_pill`, `hud_chip`, `tray_button`, `tray_slot`, `hud_toast`)
  have no pixel above alpha 0.70 in their middle region (the stretch cell of a nine-patch, the central half of a
  picture): `phase4-screens.md` 4.2, part 9, C13
- total runtime weight is at most 4 MB
- the font licence file exists; the weight axis took effect (the review labels are set from the game's own OFL font)

The exit code is 1 on any failure. The script writes a `.import` sidecar only for a PNG that has none yet. The mocks
reuse the Phase 1 / 2 / 3 runtime PNGs (ribbon, cream panel, Back, Play, tab plates, chip, stat tile, lock, state
scene, shop icons, pips, crown, settings and shop icons, alert badge) and the kept icons read-only.

## Runtime files (`assets/ui/art/phase4/`)

Sizes are the file's pixels; the **box** is the spec's display box (`phase4-screens.md` part 11), into which a
picture is fitted by aspect. "Nine-patch L / T / R / B" are the margins; "–" is a fixed-size picture. Where a file's
own margins differ from the spec's single number (a pill too short for the number twice), the row says so; the box is
the same.

### The pilot: banners, Game Over and the results (parts 1.1, 1.2, 2, 3)

| File | Size | Box | Use | Mipmaps | Nine-patch L / T / R / B |
| --- | --- | --- | --- | --- | --- |
| `banner_blue.png` | 720 x 160 | 720 x 160 | Game Over and the level start card. The band y 42..120 (34 / 124 at the middle), the title box is the middle 560 x 96 (centre y 80). **The three gold stars of Game Over are in this art** (middle star at (360, 32), side stars at (288, 36) and (432, 36)); the start card shows them too | no | – |
| `banner_gold.png` | 720 x 160 | 720 x 160 | Level clear, Climb complete, Daily clear, Event clear. The burst (glow, five rays, sparkles) is in the art, behind the band | no | – |
| `banner_wood.png` | 720 x 160 | 720 x 160 | Not this time, Paused: a wooden board with leaf sprigs | no | – |
| `new_best_pill.png` | 200 x 72 | 440 x 72 | the gold pill behind `badge_new_best` 56 + "New best!" 48; text row centre y 33 | no | 36 / 30 / 36 / 36 (spec: 36; 30 on top keeps a 6 px stretch row) |
| `badge_new_best.png` | 112 x 112 | 56 | the blue disc with a gold star inside the pill | yes | – |
| `watch_plate.png` | 280 x 136 | 856 x 136 | the ad rows: glass with a gold ring, never a primary's gold; label row centre y 63 | no | 56 / 56 / 56 / 64 |
| `watch_icon.png` | 144 x 144 | 72 | the film frame with a play triangle at the ad row's left | yes | – |
| `icon_restart`, `icon_play`, `icon_home`, `icon_levels`, `icon_recalibrate`, `icon_events` | 144 x 144 | 72 / 56 / 48 | navy glyphs on none, each filling its file | yes | – |
| `star_socket.png`, `star_gold.png` | 112 x 112 | 112 / 96 / 44 | an empty / earned star; centre (56, 58), reach 54 | yes | – |
| `star_glyph_no_powerups.png`, `star_glyph_calm.png` | 88 x 88 | 44 / 40 / 18 | the condition marks: a white disc with the navy "no" sign / wave; the UI puts them at the socket's lower right (mock: centre at socket + (90, 90) of 112) | yes | – |

### The HUD and the power-up tray (part 4)

| File | Size | Box | Use | Mipmaps | Nine-patch |
| --- | --- | --- | --- | --- | --- |
| `hud_pause.png`, `hud_pause_pressed.png` | 136 x 136 | 136 | the gold Pause plate with two navy bars (pressed: body 8 lower) | yes | – |
| `hud_pill.png` | 200 x 120 | 270 x 136, 392 x 144, 400 x 96, the hint pill | cream with a gold edge, **68 % in the middle**; the lip is masked to the strip under the body so the two never stack | no | 40 / 40 / 40 / 40 |
| `hud_porthole.png` | 208 x 208 | 208 | the Next ring; the middle is glass (white 8 %), the creature goes inside at r 52..64 | no | – |
| `hud_next_tag.png` | 136 x 56 | 136 x 56 | the cream tag under the porthole; text row centre y 25 | no | 24 / 24 / 24 / 30 |
| `tray_button.png` | 132 x 132 | 132 | the glass disc under the shell icon 104; **58 % + a 25 % gloss** in the middle | yes | – |
| `tray_slot.png` | 132 x 132 | 132 | a fan slot's glass plate, **60 %** in the middle | yes | – |
| `tray_slot_armed.png` | 148 x 148 | 148 | the gold ring behind an armed slot (the slot lifts 12) | yes | – |
| `tray_badge.png` | 60 x 44 | 60 x 44 | the navy count pill ("x n" 38 white); text row centre y 22 | no | 20 / 20 / 20 / 20 |
| `tray_badge_free.png` | 60 x 32 | 60 x 32 | the gold FREE pill ("FREE" 32 navy); text row centre y 16 | no | 20 / 12 / 20 / 12 (spec: 20; 12 fits the 32 px height) |
| `hud_chip.png` | 160 x 96 | 152 x 96, 200 x 96 | the Bloom / Slack chip plate, cream **68 %** | no | 40 / 40 / 40 / 44 |
| `hud_chip_amber.png` | 160 x 96 | the drops chip's rect | the amber drops chip (gold, 92 %; it sits over the sky inside the goal pill) | no | 40 / 40 / 40 / 44 |
| `hud_toast.png` | 200 x 106 | 370 x 106 | the Book toast, cream **68 %** with a purple edge | no | 40 / 40 / 40 / 46 |

### Settings (part 6)

| File | Size | Box | Use | Mipmaps | Nine-patch |
| --- | --- | --- | --- | --- | --- |
| `settings_section.png` | 240 x 240 | 856 x n | the soft cream-shade section plate (the Developer section uses the Phase 2 `card_plate_locked`) | no | 48 / 48 / 48 / 54 |
| `settings_row.png` | 360 x 136 | 808 / 396 x 136 | a toggle row (the Phase 2 Back build at 136); label row centre y 64 | no | 40 / 40 / 40 / 48 |
| `switch_track_off.png`, `switch_track_on.png` | 144 x 80 | 144 x 80 | the grey / green track | no | – |
| `switch_knob.png` | 68 x 68 | 68 | the white knob: centre x 38 (off) and 102 (on) of the track, 64 apart | yes | – |
| `icon_audio`, `icon_controls`, `icon_privacy`, `icon_developer` | 112 x 112 | 56 | full-colour section icons | yes | – |

### Levels and the start card (part 7)

| File | Size | Box | Use | Mipmaps | Nine-patch |
| --- | --- | --- | --- | --- | --- |
| `today_card.png` | 300 x 150 | 952 x 150 | the daily card, cream with a gold edge | no | 48 / 48 / 48 / 56 |
| `tier_panel.png` | 300 x 300 | 952 x 596 / 292 / 296 | the sky-light tier and band panel with a navy edge | no | 48 / 48 / 48 / 58 |
| `tier_band_light.png`, `tier_band_dark.png` | 300 x 148 | 916 x 148 | the header band of tiers 1 to 5 (name navy) / 6 to 8 (name white, outline 6) | no | 48 / 48 / 48 / 56 |
| `tier_emblem_1` .. `tier_emblem_8` | 120 x 120 | 120 | one painted round scene per tier name: Shallows, Sandbar, Tide Pools, Open Water, Kelp Reef, The Deep, Storm Shelf, Abyss Gate (scenery rules: no navy outline, own-hue edge, rim light above, soft shade below, no straight cut edge) | yes | – |
| `rule_plate.png` | 112 x 112 | 56 | the cream disc under a rule icon 44 | yes | – |
| `lock_band.png` | 240 x 96 | 916 x 96 | the hatched grey band of a locked tier | no | 40 / 40 / 40 / 44 |
| `node_locked`, `node_open`, `node_cleared` | 136 x 136 | 136 | grey hatched / gold / blue nodes; number centre (68, 66) | yes | – |
| `node_finale_ring.png` | 176 x 176 | 176 | the purple ring with gold studs behind node 5 | yes | – |
| `map_dot.png`, `map_dot_on.png` | 20 x 20 | 20 | the cream / gold path dots | yes | – |
| `rule_chip.png`, `rule_chip_calm.png` | 200 x 96 | n x 96 | the cream hazard chip / the sky-light calm chip; text row centre y 44 | no | 40 / 40 / 40 / 44 |

## Rules kept from Home and Phases 2 and 3

- UI parts: navy `#2B2D42` outline, gradient, rim light, gloss clipped inside the shape, a lower lip on every surface;
  the light blue rim `#E6F8FF -> #ADE0FB -> #7CC6F2` with the cream `#FFFDF6 -> #FFF4DA -> #F6E2B8`; gold = the Play
  ramp `#FFF3A0 -> #FFC531 -> #E08E0C` with the lip `#C77A08 -> #9A5A06`.
- Scenery (the emblems): painted, no navy outline; a thin darker edge of each piece's own hue, rim light from above,
  soft shade below; no straight cut edge; highlights clipped inside their shape.
- Icons fill their file; nothing extends past the plate it belongs to; text rows are centred in their plates.
- Translucent plates: the lip is drawn only where it shows (an SVG mask cuts the body's area out of it), so the
  body's 68 % never stacks on the lip's 68 %.

## Where the spec and the files differ (the build Task's call; listed in the handoff)

- `new_best_pill` margins are 36 / 30 / 36 / 36 and `tray_badge_free` 20 / 12 / 20 / 12 (part 11 says 36 and 20): the
  pill heights (72 and 32) cannot hold the number twice.
- `hud_porthole` keeps the middle of the glass at white 8 % so the creature and the water show; nothing is drawn
  where the creature sits (r 64).
- The frozen pool and the HUD under the modals in the mocks are the **Phase 4** HUD art, not today's (the spec keeps
  today's HUD under the dim until Task 2 of part 13 lands); the pool itself is a mock painting (water, walls, sand,
  the limit line, the style-sheet pile), not the engine's `pool_bg` layers.
- The Settings mock shows the release build (no Developer section); the debug section's `card_plate_locked` is a
  Phase 2 file and is not re-exported.
- The Levels tabs follow the spec (7.1 item 5): the unselected tab is the blue `tab_plate` with white words and a
  navy outline 5. The Task's lesson "unselected plates keep readable (navy) words" is applied to every cream plate.

## Notes from the Board's render (2026-12-20) for the build Tasks, not for these files

- Unselected tab words must be navy (the Events tab in `mock_levels_climb` shows white on light blue): the build
  sets the label colour; the mocks are left as rendered.
- The start card's three star captions at 30 px with sockets 128 apart touch each other ("Clear", "No power-ups",
  "Calm water" in `mock_level_start_card`): the build spaces or shrinks them; the mocks are left as rendered.
- The path dots of a tier run through the star sockets of a cleared node on the segment 3 to 4 (code placement
  along node centres, phase4-screens.md 7.2); the build decides the dot rule there.

## Review sheets (`art_src/review/SOU-phase4-screens/`)

Made by the exporter: `mock_game_over_new_best_1080x1920.png` (48 210, New best, Revive offered, 7 Book entries),
`mock_game_over_plain_1080x1920.png` (1 284, not a new best, no Revive, no Book row), `mock_level_clear_1080x1920.png`
(three stars, Tier clear + Trophy, Events open), `mock_not_this_time_1080x1920.png` (the pile, Revive),
`mock_hud_endless_1080x1920.png` (the HUD over the pool with a Book toast), `mock_tray_armed_1080x1920.png` (level
mode, the goal pill with the amber drops chip, both event chips, the fan open with Pop armed, the Assist slot),
`mock_pause_1080x1920.png`, `mock_settings_1080x1920.png`, `mock_levels_climb_1080x1920.png` (tier 8 open with
cleared, next and locked nodes, tier 7 cleared, tier 6 locked), `mock_levels_events_1080x1920.png`,
`mock_level_start_card_1080x1920.png` (Level 5, Make Turtle), each with a `*_vs_before.png` beside its
`before_*.png`; `parts_sheet.png` (every export), `marks_sheet.png` (icons, stars, HUD parts, switches, nodes and
emblems at display size on their plates or over water), `panels_stretch_sheet.png` (every nine-patch at
400 / 700 / 952), `preflight.txt`.

## Lane and candidates

L1 with **one candidate per item**: the spec, the approved Phase 1 to 3 parts and the before pictures fix layout,
silhouettes and colours. The `director` may ask for alternatives on any item after the render.

## Provenance

Original. Every file is hand-authored SVG text, made by `game-artist` for SOU-242. The banners reuse the geometry of
`art_src/phase2/title_ribbon.svg` (tails, folds, band, stars); the cream / rim / lip builds reuse
`art_src/phase2/panel_cream.svg`, `button_back.svg`, `book_chip.svg` and `tab_plate_on.svg`; the gold builds reuse
`art_src/home/home_play.svg`; the badges reuse `art_src/home/badge_alert.svg` and `art_src/phase3/badge_equipped.svg`;
the modal icons keep the glyphs of `assets/icons/restart.svg`, `play.svg` and `recalibrate.svg` (SOU-109); the nodes,
the finale ring and the condition glyphs keep the SOU-156 geometry; the locked hatch is the Phase 2 one.
