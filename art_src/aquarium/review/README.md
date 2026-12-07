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

**Not yet made.** The permission layer refused `godot --headless --path . --script res://art_src/aquarium/tools/export_m4.gd` for `game-artist` (as `render_review.gd` in SOU-156). The Board runs it, then `godot --headless --path . --import` (writes the `.import` sidecars of the new PNGs). The script is deterministic and writes only into `assets/aquarium/`, `assets/ui/art/m4/` and this folder.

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
- UNVERIFIED (needs the render): that ThorVG parses every file without a warning, the look at card size and in the mock tank, the Deep Blue readability (style sheet 22.3), and the mask cut-outs at 48 px.
