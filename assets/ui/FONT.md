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
- **Font: Fredoka** (`assets/ui/fonts/Fredoka-Variable.ttf`), supplied by the
  Board 2026-12-03. Licence: SIL Open Font License 1.1, copied in
  `assets/ui/fonts/OFL.txt` (Copyright 2016 The Fredoka Project Authors). The
  theme uses it at weight 500 for body text and 700 for titles, buttons and
  numbers. To change the font, swap the one `FontFile` ext_resource in
  `theme.tres`.
- Icons: `assets/icons/*.svg` are copies of `art_src/icons/*.svg` (game-artist,
  SOU-109), imported by Godot at 128 px. Do not redraw them.
- Decor art (`assets/ui/art/*.svg`: trophy, crown, star, gamepad, code, info)
  and the in-code decor in `scripts/ui/ui_decor.gd` (clouds, waves, rays, fish,
  coral, seaweed, starfish, leaves, stars) are original, hand-authored by the UI
  Designer in the same `#2B2D42` outline language. No generated or traced art.
