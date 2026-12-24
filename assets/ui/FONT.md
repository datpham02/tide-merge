# UI font, theme and design system

- `theme.tres` is the one Theme for every M1 screen. Its values repeat the
  named tokens in `scripts/ui/ui_tokens.gd` (colours, the four-size type scale,
  border, radii, shadow, spacing, button and icon sizes);
  `tests/test_ui_components.gd` fails when they drift apart. Type variations:
  `PrimaryButton`, `SecondaryButton`, `IconButton`, `SegmentButton`,
  `ToggleRow`, `TiltButton`, `HudPanel`, `BadgePanel`, and the labels
  `TitleLabel`, `HeroLabel`, `SectionLabel`, `CaptionLabel`, `LightLabel`.
- Reusable components are in `scenes/ui/components/`: PrimaryButton,
  SecondaryButton, IconButton, ToggleSwitch, SegmentedControl, ModalPanel (with
  the TitleBanner slot), SectionHeader, ScoreDisplay and CreaturePreview.
- **Font: Baloo 2** (`assets/ui/fonts/Baloo2-Variable.ttf`, weights 400 to 800),
  chosen by the Board on 2026-12-24 (SOU-269) from a sheet of four fonts and
  supplied by the Board Operator (Google Fonts). Licence: SIL Open Font License
  1.1, copied in `assets/ui/fonts/OFL-Baloo2.txt`. Weights: **800** for titles,
  buttons and numbers, **700** for body text and captions.
- The two weights are two `FontVariation` resources, and every text of the game
  uses one of them: `assets/ui/fonts/baloo2_bold.tres` (800: the theme's
  `Button`, `TitleLabel`, `HeroLabel`, `SectionLabel`, and the pool's score pops
  and captions through `Effects.CAPTION_FONT_PATH`) and
  `assets/ui/fonts/baloo2_body.tres` (700: the theme's default font). To change
  the font, change these two files.
- **The one line correction** lives in those two resources, so no screen adds
  its own offset. Measured on the font (units per em): line box 1.602 em
  (ascent 1.078, descent 0.524; Fredoka's was 1.210), cap height 0.617 em,
  digits 0.639 em with their overshoot (Fredoka 0.70), x-height 0.49 em.
  - `baseline_offset = 0.0125` (a share of the line height, so it holds at every
    size) moves the glyphs 0.020 em down: the centre of the capitals and digits
    sits within 0.01 em of the centre of the box a Label or a Button centres
    its line in (it sat 0.028 em above it), and lowercase stays close.
  - `spacing_top = spacing_bottom = -10` trims 10 px from both ends of the line
    box: a shorter box with the same centre, so the centring holds at every size.
  - Do not nest a `FontVariation` on top of these (the FREE badge used to): a
    variation of a variation keeps neither the weight nor the correction.
    Duplicate the resource and change the copy instead.
- **Sizes.** Baloo 2 looks smaller than Fredoka at one size (its capitals are
  0.617 em against 0.691). The size tokens with room in their plate are about
  1.08x their Fredoka value (even sizes stay even for the fitting loops); the
  minimums, and the sizes of tight plates (badges, chips, tags, card state and
  condition lines, 48 px lines, the Shop card's Board floors, the Game Over
  score), keep their Fredoka value. See the note over the type scale in
  `ui_tokens.gd`.
- **Free area, not the whole plate.** A fit measures against the part of the
  plate a word may use: banner titles keep 12 px to the wood board's nail bars
  or the ribbon's outline (`TitleBanner.text_room`), screen titles 12 px to the
  ribbon's stars, card names 10 px inside the card's cream area (182 wide).
  `tests/test_font_free_area.gd` measures the drawn ink against these.
- **Fredoka** (`Fredoka-Variable.ttf`, its licence `OFL.txt`, Copyright 2016
  The Fredoka Project Authors) is no longer loaded by the game. It stays in this
  folder only because the art export tools under `art_src/` (home, phase 2, 3, 4)
  still load it to draw their mock-ups; remove both files when those tools move
  to Baloo 2 (a follow-up for the tools' owner).
- Icons: `assets/icons/*.svg` are copies of `art_src/icons/*.svg` (game-artist,
  SOU-109), imported by Godot at 128 px. Do not redraw them.
- Decor art (`assets/ui/art/*.svg`: trophy, crown, star, gamepad, code, info)
  and the in-code decor in `scripts/ui/ui_decor.gd` (clouds, waves, rays, fish,
  coral, seaweed, starfish, leaves, stars) are original, hand-authored by the UI
  Designer in the same `#2B2D42` outline language. No generated or traced art.
