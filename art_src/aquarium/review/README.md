# SOU-175 review evidence: M4 art (My Aquarium, ads, leaderboard)

Author: `game-artist`. Hand-authored SVG only: no image model, no external reference, nothing traced.
Spec: `docs/art/style-sheet.md` section 22. Design: `docs/design/m4-design.md` section 13.1, items 1 to 10
(item 11, the trophy row picture, reuses the trophy PNGs: no extra art).

## Files

| Item (13.1) | Source | Export (made by `art_src/aquarium/tools/export_m4.gd`) |
|---|---|---|
| 1 Decor (15) | `art_src/aquarium/decor/{pebbles,seagrass,starfish,kelp,spiral_shell,bubble_stream,fan_coral,brain_coral,mossy_rock,anchor,glow_jelly,giant_clam,treasure_chest,sea_arch,coral_castle}.svg`, `bubble_stream_bubble.svg` | `assets/aquarium/decor/<id>.png` (512); plus `bubble_stream_vent.png`, `bubble_stream_bubble.png` (64), `glow_jelly_glow.png` |
| 2 Backdrops (4) | `art_src/aquarium/backdrops/{blue_lagoon,sunset_reef,deep_blue,kelp_forest}.svg` | `assets/aquarium/backdrops/<id>.png` (952 x 1130) |
| 3 Trophies (6) | `art_src/aquarium/trophies/trophy_{1..6}.svg` | `assets/aquarium/trophies/trophy_<n>.png` (512) |
| 4 Tank frame | `art_src/aquarium/frame/tank_frame.svg` | `assets/aquarium/frame/tank_frame.png` (952 x 1130, 9-patch margins 64) |
| 5 Tab icons (6) | `art_src/icons/m4/tab_{plants,coral,shells,fun,backdrops,trophies}.svg` | `assets/ui/art/m4/tab_*.png` (128) |
| 6 Menu icon | `art_src/icons/m4/menu_aquarium.svg` | `assets/ui/art/m4/menu_aquarium.png` (128) |
| 7 Card parts | `art_src/icons/m4/place_badge.svg`, `in_tank_dot.svg`, `put_away.svg`; locked trophy = engine tint, no art | `assets/ui/art/m4/` (128; dot 48) |
| 8 Ad icon, Watch button | `art_src/icons/m4/ad_watch.svg`, `watch_button_plate.svg` | `assets/ui/art/m4/` (128; plate 256 x 136, 9-patch 56 / 40) |
| 9 Revive, +5 drops, chest | `art_src/icons/m4/revive.svg`, `plus5_drops.svg`, `chest.svg` | `assets/ui/art/m4/` (128) |
| 10 Leaderboard | `art_src/icons/m4/leaderboard_cup.svg`, `leaderboard_button.svg` | `assets/ui/art/m4/` (128; button 136) |

## Review images

| File | Shows |
|---|---|
| `review_sheet.png` | A: all 15 decor items and the 6 trophies at tank scale on sand under lagoon water (glow on); B: every item and trophy on a 232 x 280 card, plus two locked trophy cards (navy tint); C: the four backdrops with the frame at 0.35; D: the one-colour icons at 128 and 48 on cream, the colour glyphs on cream and on deep blue, the in-tank dot; E: the Watch button stretched to 600 x 136 with the ad icon and the Revive / chest glyphs on deep and on cream, the 136 px leaderboard button, the menu Aquarium icon on a 220 x 140 plate; F: the L1 candidates (chosen A beside rejected B) at 128 and 48 |
| `mock_tank_1080.png` | the tank at the 1080 x 1920 base (x 64..1016, y 170..1300, cropped to 1080 x 1400): Blue Lagoon, the frame, 5 items (kelp, coral castle, starfish, brain coral on the sand, the glow jelly lamp in the water with its glow) plus the ship's wheel trophy, and 3 residents from `assets/creatures/` (clownfish s4, turtle s6, dolphin s8) at 0.6 of pool size on their lanes and start x of m4-design 2.3 |

| `mock_tank_deep_blue_1080.png` | (round 1) the same tank on Deep Blue |
| `deep_blue_check_c15c9a0.png` | (round 1 evidence, before the fix) the Deep Blue backdrop export of c15c9a0 with the floor items and the wheel trophy composed at tank scale with `art-ops.py resize` / `compose` (952 x 1130 tank coordinates; kelp placed at x 0 instead of -83, so its left half differs from the mock). Shows the old dark ridge swallowing the navy outlines under y ~985 |

The permission layer refuses `godot --headless --path . --script res://art_src/aquarium/tools/export_m4.gd` for `game-artist` (as `render_review.gd` in SOU-156). The Board runs it, then `godot --headless --path . --import` (writes the `.import` sidecars of the new PNGs). The script is deterministic and writes only into `assets/aquarium/`, `assets/ui/art/m4/` and this folder. First render: Board, 2026-12-07 (48 PNG, 0 errors), committed in c15c9a0.

## Round 1 (director review of c15c9a0)

| # | Issue | Change |
|---|---|---|
| 1 | The glow jelly lamp reads as a fourth resident: nothing says "lamp" | `decor/glow_jelly.svg`: a brass cap (GOLD, GOLD_DARK underside, navy 8) on the bell crown with a neck and a hanging ring above it. Face, cyan bell, 14 % width (the cap is narrower than the bell, so the painted width stays 168 units) and glow unchanged. Painted top moves from y 156 to y 103 |
| 2 | The bubble stream is unreadable on the cream card: white bubbles with no outline | Review sheet only: water items (`bubble_stream`, `glow_jelly`) get a water disc (r 96, `#A6EDE6` to `#4DB7BC`) behind them on the card. The bubbles' water language is unchanged. **Need for the M4 UI Task (aquarium card, M4-A3):** on a decor card, draw a 192 px water disc (vertical gradient `#A6EDE6` top to `#4DB7BC` bottom, no outline) centred behind the picture when the item's kind is `water` (bubble stream, glow jelly lamp); floor items keep the plain card |
| 3 | Deep Blue was not checked with items | Composite check (`deep_blue_check_c15c9a0.png`): castle, starfish, coral and trophy keep their silhouettes by their light fills, but the navy outlines vanish in the dark far ridge (`#0A2E70` 30 %, about `#0C4190`, 1.5 : 1) and the dark kelp strand merges with it. `backdrops/deep_blue.svg`: the ridge is now a light haze `#7CC8F0` 35 % (about `#3479C0`, 3.0 : 1 against navy, computed); the outline is not thinned. `export_m4.gd` now also writes `mock_tank_deep_blue_1080.png` |
| 4 | Watch plate looks flat grey on navy | Checked, not changed: the Watch rows sit on the cream `ModalPanel` card (`scenes/ui/game_over/game_over.tscn`, level fail overlay), where the plate reads as glass with its gold edge (review sheet band E, lower row). The deep band in the sheet is a stress test, not a real panel; the M4 UI Task must not put the plate on navy without a new check |

Fixes 1 and 3 change SVG sources and fix 2 and 3 change `export_m4.gd`, so the PNG exports of `glow_jelly`, `deep_blue`, the review sheet and both mock tanks needed the Board's re-render (the two commands above); done on 318d889 (49 PNG, 0 errors) and committed after it.

## Candidates and why (L1)

| Choice | Chosen | Rejected and why |
|---|---|---|
| Menu icon | A: a rectangular tank with a fish cut out of the water | B `candidates/menu_aquarium_b_bowl.svg`: a round bowl is a disc at 48 px, like the coin, the NEW seal and every round button; the screen is a tank, not a bowl |
| Leaderboard icon | A: a cup on a three-step podium | B `candidates/leaderboard_cup_b_plain.svg`: the plain cup is the M1 `trophy.svg` and the trophies' own sign; only the podium says "ranking" |
| Revive icon | A: a cyan bubble with a white up arrow ("float back up") | B `candidates/revive_b_heart.svg`: a heart is "extra life" language (the game has no lives), its coral is the Pop burst colour, nothing in it is water |
| Trophies tab | a star on a plinth | (considered, not drawn) a cup: would collide with the leaderboard cup |
| Decor scale | one scale for every item (480 units = 38 %) | (considered) every item filling its canvas: the cards would look even, but the engine would need a per-item scale and outline weights would vary from 3 to 15 px in the tank |

## Self-check (game-artist; not an approval)

- Every file is hand-written SVG text, `#2B2D42` outline, round caps and joins, token colours (style sheet 22.7); no `filter`, `pattern`, `image`, `use`, text or font. Masks only in the one-colour icons and in two plate shadows.
- Widths against m4-design 2.4 are measured from the geometry (each file's header; table in style sheet 22.2): all within 1 percentage point of the design.
- No Google or Play Games mark anywhere; the leaderboard icon is our own cup.
- Seen in the c15c9a0 render: every file rendered (48 PNG, 0 errors reported by the Board); the one-colour icons' cut-outs read at 48 px (review sheet band D, small row).
- Round 1 re-render (Board, head 318d889, 49 PNG, 0 errors), seen: the lamp's brass cap and ring make it read as a hung object next to the three residents in both mock tanks; the bubble stream and the lamp read on their water discs on the cards; on Deep Blue the castle, kelp (both strands), starfish, brain coral and the wheel trophy keep their navy outlines against the lighter haze band, and the residents keep their bubble rims.
- UNVERIFIED: ThorVG warnings (the Board's run reported 0 errors; warnings were not reported).
