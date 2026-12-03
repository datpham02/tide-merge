# UI font and theme

- `theme.tres` is the one Theme for every M1 screen. Colours come from
  `docs/art/style-sheet.md` section 7: text and outline `#2B2D42`, panel
  `#FFF8EA`, accent `#FFB84D`. Type variations: `PrimaryButton`, `IconButton`,
  `TiltButton`, `HudPanel`, `BadgePanel`, `LightLabel`.
- **Font: the Godot engine default** (no font file is added to the project, so
  no third-party licence is needed). The engine's built-in default font is
  Open Sans, SIL Open Font License 1.1, bundled with Godot (see the engine's
  `COPYRIGHT.txt`). A rounded open-licence font can replace it later by setting
  `default_font` in `theme.tres`; record its licence here when that happens.
- Icons: `assets/icons/*.svg` are copies of `art_src/icons/*.svg` (game-artist,
  SOU-109), imported by Godot at 128 px. Do not redraw them.
