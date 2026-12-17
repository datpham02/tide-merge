# UI Revamp: Phase 0 audit and Phase 1 (Home) brief

Board request of 2026-12-17. `concept.webp` is the Board's visual reference for
the Home screen: a direction, not a pixel target. `before_1080x1920.png` is Home
on main `4709186`. Phase 2 (Aquarium, Ocean Book) and Phase 3 (Skins, Shop,
Ranking) do not start until the Board approves Phase 1.

## 1. Current UI architecture

- Godot 4.6.3, GDScript, Control nodes. Base 1080x1920, `canvas_items` /
  `expand`, portrait.
- `scripts/main/main.gd` owns the app flow. `scripts/ui/ui/ui.gd` (`UiRoot`)
  owns every screen, passes data in and re-emits the menu's signals while the
  menu accepts input.
- Every screen extends `UiScreen` (`open()`, `close()`, `set_insets()` for the
  notch and the gesture bar).
- Home is `scenes/ui/main_menu/main_menu.tscn` with
  `scripts/ui/main_menu/main_menu.gd` (570 lines). It holds no game logic: it
  emits `*_pressed` signals and the owner pushes data in with setters.
- Sizes and colours are in `scripts/ui/ui_tokens.gd`; motion is in
  `scripts/ui/ui_motion.gd`; the theme is `assets/ui/theme.tres`.

## 2. What can be reused

| Need | Already there |
| --- | --- |
| Press feedback | `UiMotion.wire_buttons` (scale on press), UI tap sound in `UiRoot` |
| Play idle breathing | `MainMenuScreen._resume_breathing` |
| Entry animation | `play_entry()`, five groups |
| Coin balance | `CoinPill` (`show_balance`, `count_to`); `UiRoot` already calls `set_coins` and `count_coins_to` on the menu, which are no-ops today |
| Best score, star total | `set_best_score`, `set_star_total` |
| New dots | `set_book_new`, `set_aquarium_new`, `set_skins_new`, `set_daily_dot` |
| Creatures in the equipped set | `PieceVisual` with `SkinTextures.equipped()` in `MenuOceanLife` |
| Corals, rocks, seaweed | `art_src/aquarium/decor/*.svg`, `art_src/pool_bg/near/*.svg` |

## 3. Where the concept and the game differ, and what Phase 1 does

| Concept | The game today | Phase 1 |
| --- | --- | --- |
| Player name, pencil | No player name, nothing to edit | Show "Player"; no pencil, because it would do nothing |
| Level 12, XP 340 / 500 | No player level and no XP | Use real climb data: the badge is the highest unlocked climb level (`store.unlocked`), the bar is the stars earned in that level's tier out of 3 x `levels_per_tier` ("7 / 15"). No new save key |
| Avatar | None | The clownfish of the equipped creature set |
| Coins on Home | Removed by the Board on 2026-12-06 | Back, by this request. Live balance, formatted by `CoinPill` |
| Green "+" | No coin purchase exists | Opens the Shop through the existing `shop_pressed` |
| No Ranking button | Round button right of the best score | Kept, same signal and same visibility rule, drawn in the new style |
| Play above Levels | Levels above Play | Play above Levels |
| "!" badges | Gold dots | Red "!" badges, driven by the same setters |
| Jellyfish | Octopus | Keep the octopus (existing creature) |

**Changed by the Board on 2026-12-17:** no profile card (the first three rows above are void). The
Ranking button moves to its place, top left. See `home-design.md` part 0.

## 4. Risks

1. Tests fix the old layout (Play at 70 %, Levels above Play, no coin pill, focus
   order, entry steps, row height). They change together with the design rule
   they check; a test is never deleted only to pass.
2. The menu ignores input during its entry; the new "+" must follow the same lock.
3. Large textures cost memory on phones. Backgrounds are layered, not one
   full-screen bitmap per aspect ratio.
4. `OceanBackground` is also used behind the game. Home gets its own backdrop;
   the game's stays as it is.
5. Equipped creature sets change the art on Home, so no creature is painted into
   the background or the logo.

## 5. Files expected to change

- `scenes/ui/main_menu/main_menu.tscn`, `scripts/ui/main_menu/*`
- `scripts/ui/ui/ui.gd` (push profile data, connect "+"), `scripts/ui/ui_tokens.gd`
- `assets/ui/art/home/**`, `art_src/home/**` (new)
- `tests/test_menu_flow.gd`, `tests/test_menu_row_safe_area.gd`,
  `tests/test_shop_and_menu_m2.gd`, and other tests that read the menu's layout

Not touched: save data, gameplay, other screens, `project.godot`.

## 6. Screen sizes to pass

1080x1920 (9:16), 1080x2400 (20:9), 1080x2640 (22:9), 1440x1920 (3:4 tablet),
each also with a 120 px top and 60 px bottom inset on the tall sizes.
