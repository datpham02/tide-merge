# SOU-269 review: Fredoka (left) and Baloo 2 (right)

Every `<screen>_<width>x<height>.jpg` is one picture: **before (Fredoka, `main`) on the left,
after (Baloo 2, this branch) on the right**, each at half size. The HUD and the captions
show the band of the screen they use, at full size.

Screens: `menu`, `hud_endless`, `hud_endless_fan` (power-up badges), `hud_level`, `game_over`,
`level_win`, `level_fail`, `start_card` (5-4), `levels`, `events`, `shop`, `book_list`,
`book_page`, `aquarium`, `skins`, `ranking`, `settings`, `pause`, `captions_combo` (combo 3,
combo 12, the sweep's WAVE total), `captions_whale` (BLUE WHALE!). Sizes: 1080x1920,
1080x2400, 1440x1920.

**These are CPU composites, not engine renders.** A windowed Godot run needs approval this
environment does not give, so a true in-engine capture is UNVERIFIED. `tools/ui_composite.gd`
draws the live Control tree of each screen (opened headless, after its pop): plates
(StyleBoxTexture / StyleBoxFlat), TextureRects, NinePatchRects, TextureButtons, ColorRects and
Sprite2Ds from their real art at their real global rectangles, and every Label and Button text
laid out by the TextServer with the control's own font, size, colours and outline, each glyph
copied from the engine's own FreeType glyph atlas. Left out: whatever a control draws in its
own `_draw` (the pool, rings, switches, gloss, the event chips' text, the goal bar), so those
parts look empty in both columns. The same save (coins 12 480, Climb cleared to 6-1, seven
Book entries) is used for both.

`text_checks.txt`: for every picture, before and after, the texts of the top screen with
- where the centre of the capitals sits against the centre of the box the text is centred in
  (em of the text's size; minus is higher): with Fredoka the capitals sat low (screen means
  +0.012 to +0.027 em, worst +0.042), with Baloo 2 and the font's correction they sit within
  0.021 em, a touch high (screen means -0.002 to -0.015 em), which leaves lowercase words
  optically centred;
- flags for a text whose ink leaves its plate sideways or overlaps another text's ink:
  none, before or after, at any of the three sizes.

The end of `text_checks.txt` lists the **free-area gaps** (QA / Board on PR #159): every
banner title, the screen titles on `title_ribbon`, and every Skins and Aquarium card name,
measured against the free area of the plate (between the wood board's nail bars, inside
the ribbon's outline, between the stars, inside the card's cream area), from
`tests/test_font_free_area.gd`. `level_fail` and `skins` were rendered again after that fix
("Not this time" 66, Candy Shore 32); the Aquarium picture's first tab did not change.

To run it again (`_only` in the render probe picks the screens of a partial run): copy `tools/*.gd` into `tests/`, let `tests/run_tests.gd` pick only
`test_zz_probe*` for the run, set `PHASE` in the render probe to "before" (on `main`) or
"after", and run the headless test command. Put the runner back afterwards.
