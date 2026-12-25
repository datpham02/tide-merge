# Phase 4, Track C: the game screens, layout and behaviour spec

Task SOU-240 (Board request 2026-12-19, "mục tiêu là cải thiện toàn bộ UI"). Builds on `README.md`: its section 1 is the scope, its section 2 is binding and **not** reopened here. The look is Phases 1 to 3: `../home-revamp/home-design.md`, `../phase2-revamp/phase2-design.md`, `../phase3-revamp/phase3-design.md` and the art in `assets/ui/art/home/`, `phase2/`, `phase3/`. Before: `before_10_settings.png` to `before_20_level_fail.png` in this folder.

Art file names are the ones of the Phase 4 art Task (`assets/ui/art/phase4/`, part 11). Sizes are **boxes the art is fitted into** (aspect kept, centred) unless the row says nine-patch; the box here wins over the file's pixel size. Part 14 lists what was not verified.

Kept exactly as they are (README 2.1): every gameplay rule, score, coin, level, event, timing, save moment and sound cue; the texts of every screen (m1 10, m2 8.2 and 8.6, m3 7.2 to 7.9, m4 6.3 to 6.6, m5 6.3 and 8.1); Android Back and the one-step rule; the focus orders; `UiFormat.score` on Game Over and the results, `score_compact` on the HUD; the revive, +5 drops and arm-delay rules; the goal pill's contents and fixed width; the fan geometry and the arm-then-tap rules; the Settings keys and what each control writes; the developer tools of debug builds. Nothing here reads or writes a new save key or a new data value.

**Pilot (README 2.5, 3):** **Game Over (part 2) is built first** and shown to the Board before any other screen of this document is built. Part 13 gives the Tasks and their order.

## 1. Symbols and common rules

Base px, after `canvas_items` / `expand` (1080 wide on phones, 1440 x 1920 on the tablet). The same symbols as `home-design.md` 1 and `phase3-design.md` 1.

| Symbol | Meaning |
| --- | --- |
| W, H, cx | viewport width, height, W / 2; sizes 1080x1920, 1080x2400, 1080x2640, 1440x1920 |
| T, B | safe-area insets top and bottom (0 / 0, or 120 / 60 in the checks) |
| S_top | T + 24 |
| S_bot | H - B - 56 |
| "Sizes" | the 8 combinations: four sizes, each with T/B 0/0 and 120/60 (the tablet rows equal the 1080 x 1920 rows, shifted by cx - 540 = +180) |
| p | a modal panel's top edge (the panels of parts 2, 3, 6 and 8.4 hang from S_bot and have a fixed height, so p = S_bot - height) |

**Two kinds of screen.**

- **Modals over the frozen pool** (Game Over, Level clear, Not this time, Pause, the level start card): the pool and the HUD stay under `DIM` (the token, unchanged); the panel is `panel_cream` (Phase 2 nine-patch, margins 60), **952 wide, left = cx - 476**, with a fixed height, its bottom on S_bot (Pause: S_bot - 96). Content inset 48 on each side (inner 856, left = cx - 428). A banner (1.1) sits over the panel's top edge. Nothing in a modal grows with the screen; the dimmed pool above shows more on a taller phone, as today.
- **Full screens** (Settings, Levels): Home's water behind them (`DeepBackdrop`: `home_backdrop_far` cover, `home_rays` drifting as on Home, `home_seabed` under the gesture bar); no `OceanBackground`, no sky, no clouds. The title is the Phase 2 ribbon `title_ribbon` with the screen's name (52 white, outline 6 navy) in a 560 x 120 box, left = cx - 500, top = S_top, the art left-aligned in the box. The content is a 1000 px column centred on cx (`home-design.md` 2.4). Back is `button_back` 952 x 136 at top = S_bot - 136.

### 1.1 Banners

A banner is a **720 x 160** box centred on cx, top = p - 80, so it overlaps the panel by 80 px (today's `TitleBanner` 700 x 170 and `BANNER_OVERLAP` 86 are retired). Three plates, the text drawn by code over them in 72 white with a 6 px navy outline, shrinking in steps of 2 to 52 to fit 560 px on one line: `banner_blue` (Game Over, the level start card), `banner_gold` (Level clear, Climb complete, Daily clear, Event clear), `banner_wood` (Not this time, Paused). Each is a picture (a ribbon's tails cannot survive a nine-patch stretch); the text box is the middle 560 x 96 of the banner, centred. Game Over keeps its three gold stars above the ribbon as **part of the `banner_blue` art** (no twinkle; part 9).

### 1.2 Buttons in a modal

Primary: `home_play` / `home_play_pressed` (gold nine-patch, margins 60), **856 x 184**, label 84 navy, icon 72 left of the label as one centred group (`HomeArtButton` with `centred_group`). Secondary: `button_back` / `button_back_pressed` (cream nine-patch, margins 60), **856 x 136**, label 64 navy, icon 56. One gold control per modal (the Phases' rule); every other button is cream. Pressed 0.95 in 0.06 s (`UiMotion.PRESS_SCALE`, `PRESS_TIME`) and the art's sink (`HOME_SINK` 8). Focus rings: the theme's, unchanged. Buttons in one column are 16 apart; the column ends 48 above the panel's bottom.

**Ad rows** (Revive, +5 drops; m4 6.3): the `WatchButton` keeps its rules (drawn only when `AdOffers.can_offer`, the 0.8 s arm delay at 0.45 alpha, the 3.0 s late-show window, the expired look, the labels) on a new plate `watch_plate` (nine-patch, margins 56: a glass plate with a gold outline, never the gold of a primary), 856 x 136, the ad icon `watch_icon` 72 at the left, the label 56 navy, the reward picture (`m4/revive.png`, `plus5_drops.png`, unchanged) 88 at the right. Its slot (136 tall) is always reserved 48 above the primary button, so the buttons below never move (m2 8.6, m3 7.6).

### 1.3 Texts and contrast

Baloo 2 ExtraBold (the theme; SOU-269, was Fredoka bold; the sizes in this document are the Fredoka spec, and the tokens carry about 1.08x of those whose plate has room: the banner 78 shrinking to 52, the modal buttons 90 and 70, the ad rows 60, the result coins 104; the HUD's "NEXT", the badges, the chips, the tier line and the Game Over score keep theirs). Navy `NAVY` on cream (12.2), navy on gold (8.5), white with the 6 px navy outline on the banners and on `tab_plate` (carried by the outline), `COIN_SHORT` on cream (7.1). No text in this document is under 28 except the HUD's "NEXT" at 42 and the slot badges at 38, which are today's. Every control is at least 132 px in both directions.

## 2. Game Over (the pilot)

### 2.1 Layout

Panel `panel_cream` **952 x 1560**, bottom = S_bot, p = S_bot - 1560. Banner `banner_blue`, text "Game Over", top = p - 80. The HUD under the dim is today's (greyed as today). The compact mode of today (`COMPACT_BELOW_PX` 2200: smaller coin font, no captions) is retired: one layout at every size.

| # | Element | Box (x from cx, y from p) | Text |
| --- | --- | --- | --- |
| 1 | Caption "SCORE" | 856 x 36 at y 104 | 32 navy, centred |
| 2 | Score hero: `star` (`assets/ui/art/star.svg`, kept) 64 left and right, the number between | number box 640 x 180 at y 144, stars 64 x 64 centred on y 234 at x cx - 376 and cx + 312 | `UiFormat.score`, **176** `SCORE_OUTLINE` navy-blue (today's colour), shrinking proportionally to a floor of 58 to fit 640 (a 9-digit best fits at 128) |
| 3 | New best pill `new_best_pill` (nine-patch, margins 36) with `badge_new_best` 56 + "New best!" 48 navy | 440 x 72 at y 332, centred | slot always reserved; the pill is drawn only when `is_new_best` |
| 4 | Best line: `icon_crown` (Home, 48) + "Best 1 284" | 856 x 48 at y 420 | 44 navy, centred as one group, gap 12 |
| 5 | Divider: a 4 px line in navy at 18 % (token-drawn, as today) | 760 x 4 at y 484 | |
| 6a | **Largest creature cell** (left): `state_scene` (Phase 3) fitted into a 400 x 176 box, the creature's **body box 136 x 136** (no bubble: `BubbleBack` and `BubbleFront` hidden, as Home and Phases 2 and 3) centred on the scene's x and on 52 % of its height; the name under it | cell x cx - 428 to cx - 28 (400), y 504 to 736: scene 504 to 680, name 688 to 732 | name 40 navy, centred; the cell is hidden when `largest_size` is not 1 to `max_size` (today's rule) |
| 6b | **Coins cell** (right): `coin` (`assets/ui/icons/m2/coin.svg`, kept) 72 + "+64"; under it `coin_small` 36 + the total | cell x cx + 28 to cx + 428, y 504 to 736: coin row 540 to 636, total 652 to 692 | "+N" **96** `GOLD_DARK` (`#D98A0C`; today's `#D88A0C` is replaced by the token), total 36 navy; both centred in the cell |
| 7 | Ocean Book row: "NEW IN BOOK" 32, up to 5 creature pictures of 64 (body boxes, no bubble), "+n" 32, "+N" 32 `GOLD_DARK`, gap 12, centred | 856 x 64 at y 752 | drawn only when the game unlocked entries (today's rule, `BOOK_ROW_MAX` 5); the slot stays reserved |
| 8 | Revive slot (1.2) | 856 x 136 at y 840 | "Watch: Revive" |
| 9 | **Play again** (primary, `icon_restart` 72) | 856 x 184 at y 1024 | "Play again" 84 |
| 10 | Home (secondary, `icon_home` 56) | 856 x 136 at y 1224 | "Home" 64 |
| 11 | Shop (secondary, `icon_shop` from Home, 56) | 856 x 136 at y 1376 | "Shop" 64 |

Fixed gaps: book row (ends 816) to revive slot 24, revive slot to Play again 48, Play again to Home 16, Home to Shop 16, Shop to the panel's bottom 48. The cells of 6a and 6b are 56 apart. Every text and picture of 1 to 7 is `mouse_filter` ignore; a tap on the card or the dim skips the count-up, as today.

### 2.2 Computed values (+/- 2 px)

| Screen | T / B | S_bot | Banner | Panel (p to bottom) | Revive slot | Play again | Home | Shop |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1080 x 1920 and 1440 x 1920 | 0 / 0 | 1864 | 224 to 384 | 304 to 1864 | 1144 to 1280 | 1328 to 1512 | 1528 to 1664 | 1680 to 1816 |
| same | 120 / 60 | 1804 | 164 to 324 | 244 to 1804 | 1084 to 1220 | 1268 to 1452 | 1468 to 1604 | 1620 to 1756 |
| 1080 x 2400 | 0 / 0 | 2344 | 704 to 864 | 784 to 2344 | 1624 to 1760 | 1808 to 1992 | 2008 to 2144 | 2160 to 2296 |
| same | 120 / 60 | 2284 | 644 to 804 | 724 to 2284 | 1564 to 1700 | 1748 to 1932 | 1948 to 2084 | 2100 to 2236 |
| 1080 x 2640 | 0 / 0 | 2584 | 944 to 1104 | 1024 to 2584 | 1864 to 2000 | 2048 to 2232 | 2248 to 2384 | 2400 to 2536 |
| same | 120 / 60 | 2524 | 884 to 1044 | 964 to 2524 | 1804 to 1940 | 1988 to 2172 | 2188 to 2324 | 2340 to 2476 |

At 1920 without insets Play again, Home and Shop land within 8 px of today's rectangles (1328 to 1512, 1528 to 1668, 1684 to 1824). The banner's top is at least 164 px below the screen top at every size, so its stars never leave the screen (today's test on the ribbon's 61 px star reach becomes a check that the banner box lies inside the viewport).

### 2.3 States

| State | Look |
| --- | --- |
| New best | the pill of 2.1 item 3 drawn; the Best line shows the new value |
| Not new best | the pill's slot empty; nothing moves |
| Revive offered | the `WatchButton` in its slot, dimmed 0.45 for the arm delay, then full; expired: visible, dimmed, disabled (m4 6.3, unchanged) |
| Revive not offered | the slot empty; items 9 to 11 at the same rectangles |
| Coins | "+N" counts from 0 over `coin_countup_s(N)` with the `coin` steps and the icon bounce `COIN_ICON_BOUNCE`, as today; the total shows `total - earned` then `total`; `set_total` after the Shop updates without a replay |
| Book row | drawn with 1 to 5 pictures, "+n" from the sixth; absent when nothing unlocked |
| No largest creature | cell 6a hidden; cell 6b stays in place |

### 2.4 Motion

Panel open: `UiMotion.pop` on `%Safe` (0.92 to 1, 0.24 s), unchanged. Score: `count_to` 0.8 s then the 1.15 bump, unchanged. **Celebration**: today's 12-star `play_burst` is replaced by 12 `sparkle` sprites (Phase 2, 48 px box) leaving the banner's centre at 12 evenly spaced angles over 220 px in 0.7 s while fading, once per opening, freed at the end (the Book's page sparkle rule); the ribbon's star twinkle is retired (the stars are art). Reduce Motion (`CurrentView.system_reduce_motion()`, read by the screen on `open()`): no sparkles, no bump, the count-up is a cut to the end value. Revive granted: the 0.2 s fade and close, unchanged.

## 3. Level results

### 3.1 Level clear (also Climb complete, Daily clear, Event clear)

Panel `panel_cream` **952 x 1360**, bottom = S_bot. Banner `banner_gold`, text "Level clear" / "Climb complete" / "Daily clear" / "Event clear" (today's texts and conditions). The `star_burst.svg` behind the ribbon and the two `ribbon_*.svg` files are retired; the burst is part of the `banner_gold` art.

| # | Element | Box (y from p) | Text |
| --- | --- | --- | --- |
| 1 | **Stars row**: three sockets 112 x 112, 130 apart (columns of 242, as today), each on `star_socket` (empty) or `star_gold` (earned), the condition glyph `star_glyph_no_powerups` / `star_glyph_calm` 44 at the socket's lower right (the Clear socket has no glyph); caption under each | icons y 104 to 216, captions 224 to 264 | captions "Clear", "No power-ups", "Calm water" 34 navy |
| 2 | Divider (as 2.1 item 5) | 760 x 4 at y 280 | |
| 3 | Coin row: `coin` 72 + "+45" (or the word "Daily" / "Cleared" 64 before it, today's rule) | 856 x 96 at y 296 | "+N" 96 `GOLD_DARK`; a replay's "+0" in `REPLAY_GREY` (`#6B6D80`, unchanged) |
| 4 | Total line: `coin_small` 36 + the total | 856 x 40 at y 396 | 36 navy; hidden when `total < 0` |
| 5 | Rows slot, three lines, each centred: (a) `star` 40 + "Tier clear" + "+40" and, when a trophy comes with it, the trophy picture 64 + "Trophy"; (b) `icon_levels` 40 + "Events open"; (c) the Ocean Book row of 2.1 item 7 | (a) y 452 to 492, (b) 508 to 548, (c) 564 to 628 | 32 navy, the coins in `GOLD_DARK` |
| 6 | **Next level** (primary, `icon_play` 72) | 856 x 184 at y 672 | "Next level" 84 |
| 7 | Try again (secondary, `icon_restart` 56) | 856 x 136 at y 872 | "Try again" 64 |
| 8 | Levels (secondary, `icon_levels` 56) | 856 x 136 at y 1024 | "Levels" 64 |
| 9 | Home (secondary, `icon_home` 56) | 856 x 136 at y 1176 | "Home" 64 |

Stars, divider and the "Daily" / "Cleared" word follow today's rules per kind (no stars and no divider on a daily or event win; no Next on Climb complete, a daily or an event). When Next is absent its slot stays empty and 7 to 9 do not move. Lines of item 5 that do not apply stay empty.

### 3.2 Not this time

Panel `panel_cream` **952 x 1280**, bottom = S_bot. Banner `banner_wood`, text "Not this time".

| # | Element | Box (y from p) | Text |
| --- | --- | --- | --- |
| 1 | Cause line | 856 x 56 at y 104 | "The pile got too high." / "Out of drops." 52 navy, centred |
| 2 | Progress chip `book_chip` (Phase 2 nine-patch, margins 16) with the progress text | 760 x 96 at y 176, centred | "Score 410 / 460" / "Turtle: not yet" / "Drops 41 / 60" 48 navy (today's `progress_line`) |
| 3 | Ocean Book row (2.1 item 7) | 856 x 64 at y 296 | |
| 4 | Ad slot: "Watch: Revive" (pile) or "Watch: +5 drops" (out of drops), 1.2 | 856 x 136 at y 408 | |
| 5 | **Try again** (primary, `icon_restart` 72) | 856 x 184 at y 592 | "Try again" 84 |
| 6 | Levels | 856 x 136 at y 792 | "Levels" 64 |
| 7 | Home | 856 x 136 at y 944 | "Home" 64 |
| 8 | Shop | 856 x 136 at y 1096 | "Shop" 64 |

No coin row (m3 7.6). Try again is the same size and x as Game Over's Play again (today's test). Granted ad: the 0.2 s (Revive) or 0.3 s (+5 drops) fade and close, unchanged.

### 3.3 Computed values (+/- 2 px)

| Screen | T / B | Clear: panel | Clear: Next / Try again / Levels / Home | Fail: panel | Fail: ad slot / Try again / Levels / Home / Shop |
| --- | --- | --- | --- | --- | --- |
| 1080 x 1920 and 1440 x 1920 | 0 / 0 | 504 to 1864 | 1176 / 1376 / 1528 / 1680 | 584 to 1864 | 992 / 1176 / 1376 / 1528 / 1680 |
| same | 120 / 60 | 444 to 1804 | 1116 / 1316 / 1468 / 1620 | 524 to 1804 | 932 / 1116 / 1316 / 1468 / 1620 |
| 1080 x 2400 | 0 / 0 | 984 to 2344 | 1656 / 1856 / 2008 / 2160 | 1064 to 2344 | 1472 / 1656 / 1856 / 2008 / 2160 |
| same | 120 / 60 | 924 to 2284 | 1596 / 1796 / 1948 / 2100 | 1004 to 2284 | 1412 / 1596 / 1796 / 1948 / 2100 |
| 1080 x 2640 | 0 / 0 | 1224 to 2584 | 1896 / 2096 / 2248 / 2400 | 1304 to 2584 | 1712 / 1896 / 2096 / 2248 / 2400 |
| same | 120 / 60 | 1164 to 2524 | 1836 / 2036 / 2188 / 2340 | 1244 to 2524 | 1652 / 1836 / 2036 / 2188 / 2340 |

The numbers are each button's top; heights 184 (primary) and 136. Banners at p - 80. Every button's top is below 0.5 H at every size (the highest: Clear's Next at 1176 of 1920, 61 %).

### 3.4 Motion (Level clear)

Stars: `STAR_FIRST_S` 0.25, `STAR_APART_S` 0.3, `STAR_POP_FROM` 1.5 to 1.0 in `STAR_POP_S` 0.22 with `coin` at 1.0 / 1.25 / 1.5, then `COIN_AFTER_STARS_S` 0.2 and the count-up: unchanged. New: when a star lands, 6 `sparkle` sprites leave its centre over 90 px in 0.4 s (at most 16 particles live). `skip()` as today. Reduce Motion: the stars are drawn filled at once, no sparkles, the count-up is a cut.

## 4. The in-game HUD

### 4.1 The rule: the same footprint as today

The HUD keeps **today's rectangles** (the Board's layout of 2026-12-05 and m2 8.2): the top bar at y T + 8, the score under Pause and the pill, the power-up button under the Next porthole, the fan into the water above the limit line. Only the plates, icons and pictures change. At 1080 x 1920 without insets the pool's wall top is y 360 and the highest tide line y 560; the only HUD parts below 360 are, as today, the bottom 8 px of the power-up button and of the Pop and Assist slots, the Shrink and Wave slots of the open fan (to y 553), the bottom 14 px of the event chips and the Book toast at the screen's centre. Nothing new is added below y 360. The rule signals of m6 4.1 I7 (limit line, tide, current, shark, bloom, slack, timer ring) are drawn by the game under the HUD layer as today and no HUD plate is placed over the waiting piece or its ring beyond today's (4.6).

### 4.2 Elements (x at 1080; y with the top inset T; the tablet shifts x by cx - 540 for the Next side only, as today's `HBox` does: Pause and the pills keep x 24 and 176, the spacer grows)

| # | Element | Art | Box | Place |
| --- | --- | --- | --- | --- |
| 1 | Pause button | `hud_pause` / `hud_pause_pressed` (picture: a gold rounded plate with two navy bars, Home's Play look) | 136 x 136 | (24, T + 8) |
| 2 | Best pill (endless) | `hud_pill` (nine-patch, margins 40, cream with a gold edge) holding `star` 44 + "BEST" 36 over the value 52 (`score_compact`) | 270 x 136 | (176, T + 8) |
| 2b | Goal pill (level mode) | `hud_pill` holding today's goal box, divider and drops chip (contents, fixed width and the amber rule unchanged, m3 7.4) | 392 x 144 | (176, T + 8); replaces 2 |
| 3 | Score | no plate; `HeroLabel` white with the `SCORE_OUTLINE` outline, fixed font, room 388 (x 24 to 412), 6 px under the pill: unchanged (style sheet 17.3) | | |
| 4 | Hint pill and toast slot | `hud_pill` (nine-patch) when shown; text 42 shrinking to 30 to fit the slot's **real** width minus 48 | x from the pill's right + 16 to 832; 106 tall | y T + 24 (endless: 462 to 832, 370 wide; level mode: 584 to 832, 248 wide) |
| 5 | Next porthole | `hud_porthole` (picture: the glass ring with its glint; the creature is drawn by code inside, radius `clamp(radius_units x 8, 52, 64)` as today, no bubble layer change) | 208 x 208 | (848, T + 8) |
| 6 | NEXT tag | `hud_next_tag` (nine-patch, margins 24) with "NEXT" 42 navy | 136 x 56 | centred on x 952, top T + 168 |
| 7 | Gift ring | code-drawn as today (gold 8 px at r 112) | | the porthole |
| 8 | Power-up button | `tray_button` (picture: a glass disc at most 70 % opaque) under the icon `assets/icons/powerup_button/powerup_button_b_shell.svg` 104 (kept: m6 4.6); the meter ring, the owned dot and the gift dot drawn by code as today | 132 x 132 | centre (952, T + 302) |
| 9 | Fan slots Pop, Shrink, Wave, Assist | `tray_slot` (picture, 132, a glass plate at most 70 %), icons `shop_icon_pop` / `shop_icon_shrink` / `shop_icon_wave` (Phase 3) fitted into 104; badge `tray_badge` (nine-patch, margins 20, navy pill) 60 x 44 with "x n" 38 white at the top right 4 px in; Assist: `gift_ribbon` 96 (kept) and `tray_badge_free` (gold pill) 60 x 32 with "FREE" 32 navy | 132 x 132 | centres at the button's centre + `FAN_OFFSETS` (-205, 0), (-150, 140), (0, 185); Assist (-345, 0): unchanged |
| 10 | Armed slot | `tray_slot_armed` (picture 148 x 148, a gold ring) behind the slot, the slot lifted `SLOT_LIFT` 12 in `SLOT_LIFT_S` 0.1 | 148 x 148 | centred on the slot |
| 11 | Event chips Bloom, Slack | `hud_chip` (nine-patch, margins 40, cream) with the ring (code) and the glyph `chip_bloom` / `chip_slack` (m5 art, kept) | 152 x 96 and 200 x 96 | (24, T + 278) and (186, T + 278); Slack alone at (24, T + 278). They move with T (today they do not: a notch would put them over the score) |
| 12 | Book toast | `hud_toast` (nine-patch, margins 40, cream with a purple edge) with the creature 76, "NEW" 30 `PURPLE_DARK`, the name 40 (min 26), `coin_small` 36 + "+N" 32 | 370 x 106 | centred on the screen; rises 200 x H / 1920 while fading, as today |
| 13 | Target rings, fan scrim, drop timer ring | code-drawn, unchanged | | |

The power-up button and the slots keep every rule of m2 3.3 and 8.2 (one tap arms, the cancel rules, the 8 s timeout, the scrim, Back closes the fan first). `SLOT_PLATE_ALPHA` 0.7 is the ceiling of the plate art's opacity (a check reads the file's alpha, part 12 C13).

### 4.3 States

| State | Look |
| --- | --- |
| Pause, celebration (tray off) | the button and the slots tinted `SLOT_GREY`, the fan closed: unchanged |
| A sweep | only the Wave slot greyed: unchanged |
| Slot with none left | the slot's body at `SLOT_DIM_ALPHA` 0.4, badge "x 0": unchanged |
| Nothing owned, meter not full | the button at 0.4: unchanged |
| Meter full | the gold ring and the halo at `SLOT_GLOW_HZ`: unchanged |
| Armed | 4.2 item 10 and the hint pill: unchanged rule |
| Goal made (Make goal) | the creature lit and the check badge: unchanged |
| Drops amber | the drops chip's plate `hud_chip_amber` (nine-patch, gold) replaces the code-tinted style; the pulse unchanged |
| Reduce Motion | the drops pulse, the meter halo pulse and the wobble, the gift sparkles, the chip blink and the toast rise are off (today only the gift sparkles, the chip blink and the assist pulse honour it) |

## 5. Pause

Panel `panel_cream` 952 wide, height **792** (944 with Recalibrate tilt), **bottom = S_bot - 96** (the column's last button is Home or Levels, the one that leaves the game; it stays 96 px further from the gesture bar than the results' buttons, as today). Banner `banner_wood`, text "Paused", top = p - 80.

| # | Element | Box (y from p) | Text |
| --- | --- | --- | --- |
| 1 | **Resume** (primary, `icon_play` 72) | 856 x 184 at y 104 | "Resume" 84 |
| 2 | Restart (secondary, `icon_restart` 56) | 856 x 136 at y 304 | "Restart" 64 |
| 3 | Settings (secondary, Home's `icon_settings` 56) | 856 x 136 at y 456 | "Settings" 64 |
| 4 | Recalibrate tilt (secondary, `icon_recalibrate` 56; Tilt variant only, today's rule) | 856 x 136 at y 608 | "Recalibrate tilt" 64 |
| 5 | Home (endless) or Levels (level mode) (secondary, `icon_home` / `icon_levels` 56) | 856 x 136 at y 608 (760 with Recalibrate) | "Home" / "Levels" 64 |

Computed, without Recalibrate: p = 976 / 916 (1920), 1456 / 1396 (2400), 1696 / 1636 (2640); Home at p + 608 to p + 744 (1584 to 1720 at 1920 without insets; today 1592 to 1732). The HUD under the dim is greyed as today. `buttons()` and `home_button()` keep their contract; Home is never in `buttons()` (today's test).

## 6. Settings

### 6.1 Elements, top to bottom

A full screen (1). The Dim and the floating card are replaced by the Phase 3 stack.

| # | Element | Size | Place |
| --- | --- | --- | --- |
| 1 | Title ribbon `title_ribbon`, text "Settings" | 560 x 120 box | left = cx - 500, top = S_top |
| 2 | **Panel** `panel_cream` (nine-patch, margins 60), content inset 48 (inner 856, left = cx - 428); inside it the scroll area (`DragScroll`, dead zone 40, as today) | 952 x (H - T - B - 384) | left = cx - 476, top = S_top + 144, bottom = S_bot - 160 |
| 3 | Back `button_back` | 952 x 136 | left = cx - 476, top = S_bot - 136 |

The Back button's close icon goes (Phases 2 and 3 Back has the word only). Panel heights: 1536 / 1356 (1920), 2016 / 1836 (2400), 2256 / 2076 (2640). The release content (6.2) is 1204 tall with the status line (Audio 264 + Controls 568 + Privacy 264 + two gaps of 24 + the status line 60) and never scrolls: the shortest panel's inner height is 1356 - 96 = 1260 (1080 x 1920 with insets); the debug content scrolls.

### 6.2 Sections and rows

Sections are `settings_section` plates (nine-patch, margins 48, a soft cream-shade plate) 856 wide, 24 apart, with a 24 px inset; the Developer section uses `card_plate_locked` (Phase 2, hatched grey) so it reads as a tool, not a setting. Section header: icon 56 (`icon_audio`, `icon_controls`, `icon_privacy`, `icon_developer`) + name 48 `DEEP_OCEAN`, 64 tall. Rows are 16 apart.

| Row | Plate | Size | Content |
| --- | --- | --- | --- |
| Toggle row (Sound, Music two-up; Haptics, Leaderboard full) | `settings_row` (nine-patch, margins 40, cream) | 396 x 136 two-up (16 apart) or 808 x 136 | icon 56 (today's `sound_on` / `sound_off`, `music_*`, `haptics_*`, `leaderboard_cup`) + label 44 navy at the left; the **switch** at the right, 24 in |
| Switch | `switch_track_off` / `switch_track_on` (pictures) with `switch_knob` (picture) | 144 x 80, knob 68 | the knob slides 64 px in 0.12 s (`SWITCH_SLIDE_S`, a token; today's literal); on = green track and the knob right; the icon swaps as today, so the state is told by position, colour and icon |
| Action row (Reset best score full; Privacy policy and Privacy options two-up; every developer button) | `button_back` | 808 x 136 or 396 x 136 two-up (16 apart) | icon 56 + label 44 shrinking in steps of 2 to 30 to fit one line ("Clear level progress" and "Privacy options" at 396) |
| Confirm box (Reset best, Reset progress, Clear level progress) | the row swaps to: a line 40 navy, then Cancel (`button_back` 396 x 136) and the action (`home_play` 396 x 136, 64 navy) | 808 x 196 | today's texts and swap logic |
| Segmented choice (variant; test ad mode; test leaderboard mode) | `tab_plate` / `tab_plate_on` (Phase 2) chips of equal width, 12 apart, 136 tall; selected: gold with the label 40 navy; others: blue with the label 40 white, outline 5 | 808 x 136 (two rows for the six leaderboard modes) | `SegmentedControl` keeps `select`, `selection_changed` and its ids; the trough goes |
| Caption | none | 808 wide | 36 navy at 85 %, wrapping (the variant, ad and leaderboard explainers; the status line at the end of the Developer section) |

Release build: Audio, Controls (Haptics, Leaderboard when available, Reset best score), Privacy (when a URL or the consent option exists). **The whole Developer section, including Export log and Physics debug, is hidden in release builds** (m1 10 "removed or hidden before M2 release", m3 6.3); today its header and that row still show in release, which this document treats as a defect the build fixes. The status line ("Best score reset." and the developer messages) stays inside the section that owns it; in release it sits under Reset best score in the Controls section.

Release stack height: Audio 24 + 64 + 16 + 136 + 24 = 264; Controls 24 + 64 + 16 + 136 x 3 + 16 x 2 + 24 = 568 (with Leaderboard); Privacy 24 + 64 + 16 + 136 + 24 = 264 (the two buttons two-up on one row; when only one of the two exists it is full width, 808, same height); sections 264 + 568 + 264 + two gaps of 24 = 1144; plus the status line under Reset best score (16 + 44 = 60) the total is **1204**, against the shortest panel's inner height of 1260 (1356 - 96 at 1080 x 1920 with insets), so the release content never scrolls. Settings opened from Pause returns to Pause and from Home to Home, unchanged; it keeps `open()` / `close()`; the HUD's alpha 0 while it is open stays.

*Note (SOU-272, Board 2026-12-25): "Reset best score" is removed in every build, with its confirm and its "Best score reset." line; the Confirm box row above now covers only Reset progress and Clear level progress, and C23 keeps only those. Controls is Haptics, then Leaderboard when available: 24 + 64 + 16 + 136 x 2 + 16 + 24 = 416, or 264 with Haptics alone, the same 24 inset on every side. The release stack is 264 + 416 + 264 + two gaps of 24 = 992 at most (no status line in a release build), so it still never scrolls and the title, panel and Back stay one centred group.*

## 7. Levels

### 7.1 Elements, top to bottom

| # | Element | Size | Place |
| --- | --- | --- | --- |
| 1 | Title ribbon `title_ribbon`, "Levels" (Climb) or "Events" | 560 x 120 box | left = cx - 500, top = S_top |
| 2 | Total pill `hud_pill` (nine-patch) with `star` 48 + "0 / 120" (Climb) or `icon_events` 48 + "0 / 12" (Events), 44 navy | 400 x 96 | right = cx + 500, centred on y = S_top + 60 |
| 3 | Today card (Climb, when the daily is open): `today_card` (nine-patch, margins 48, cream with a gold edge), pinned under the top bar, today's contents (title "Today" 44 `GOLD_DARK`, status 36, goal and drops 36, chips, Play `home_play` or Replay `button_back` 248 x 120). *(2026-12-25, SOU-273: the rule discs form one group, 6 apart, so every daily level ends at least 16 before Play; 6-4's "5.5 s" was under Play.)* | 952 x 150 | left = cx - 476, top = S_top + 144; the list starts 24 under it |
| 4 | **List** (the tier panels or the band panels), `DragScroll` as today | 952 x (S_bot - 320 - list top) | left = cx - 476, top = S_top + 144 (S_top + 318 with the Today card), bottom = S_bot - 320 |
| 5 | Tabs Climb, Events: `tab_plate` / `tab_plate_on`, 468 x 136 each, 16 apart; selected gold with the label 52 navy, the other blue with the label 52 white outline 5 (Phase 3 7.5); locked Events: `state_lock` 44 before the label | 952 x 136 | top = S_bot - 296 |
| 6 | Back `button_back` | 952 x 136 | top = S_bot - 136 |

Gaps: top bar to list 24, list to tabs 24, tabs to Back 24. The "new" dot on Events becomes Home's `badge_alert` 48, its centre 12 px inside the tab's top right corner (`home-design.md` 6.5), same condition (`has_new_events`). The lock line "Clear 3-5 to open" (36 white, outline 5) is drawn on the water 16 above the tabs when a locked Events is tapped, as today. *(2026-12-25, SOU-273: the text was white on the pale panel and over the nodes. It is now 38 navy on its own `hud_pill` plate (96 tall), centred 16 above the tabs, and while it shows the list ends 16 above the plate.)* *(2026-12-25, SOU-274, Board: no plate that takes room. The line is the `MessageToast` of the other screens (cream, navy rim, 56 navy), centred in the list's band 16 from its edges, so clear of the Today card, the tabs and Back; it fades in, rises up to 40 px while it fades out (about 1.2 s; a plain fade under Reduce Motion) and ignores touches. The list never changes size or scroll for it; a new tap replaces it, and a tab change or leaving the screen removes it.)* List heights: 1376 / 1196 (1920), 1856 / 1676 (2400), 2096 / 1916 (2640); minus 174 with the Today card.

### 7.2 Tier panel (952 wide)

`tier_panel` nine-patch (margins 48, sky-light with a navy edge), 12 inset. Inside, top to bottom: the **header band** 916 x 148: `tier_band_light` (tiers 1 to 5) or `tier_band_dark` (6 to 8) nine-patch (margins 48) with the tier's **emblem** `tier_emblem_1` to `tier_emblem_8` (pictures, 120 x 120) at the right 16 in, the name 56 at x 40 (navy on light, white outline 6 on dark), the rule icons row at (40, 88): `rule_plate` 56 discs (picture) with the m3 rule icons 44 (`assets/ui/art/levels/rule_*.svg`, kept), 16 apart. Then the **nodes**: rows of 3 and 2, nodes 136, 32 apart, star sockets 44 under a cleared node 14 below it (cell 136 x 194), 12 between rows; the **path**: `map_dot` (picture 20 x 20, cream with a navy edge) placed by code every 36 px along the three segments node 1 to 2 to 3, 3 to 4, 4 to 5 (centre to centre, behind the nodes); dots between two cleared nodes are `map_dot_on` (gold). Panel heights: open 596, locked 292, as today; locked: the band, then `lock_band` (nine-patch, margins 40) 96 tall with `state_lock` 44 + "Locked" 40.

Nodes: `node_locked`, `node_open`, `node_cleared` (pictures 136 x 136), the number 68 navy (hidden on locked, as today); `node_finale_ring` 176 behind node 5 at `LEVEL_FINALE_OFFSET`; the next node pulses 1.07 over 0.9 s (unchanged). Star sockets: `star_socket` / `star_gold` at 44 with the glyphs at 18 (the 3.1 art, scaled; the twelve `star_*_48.svg` and `_96.svg` files are retired).

### 7.3 Band panel (Events)

`tier_panel` with a 24 inset; header: the band name 56 navy at the left, the difficulty dots `pip_on` (Phase 3, 28) at the right, band number of them; one row of four nodes `node_open` / `node_cleared` with "01" to "12" 68 navy; no stars, no finale ring, no path. Three panels, band 3 on top, as today.

### 7.4 The level start card

A modal (1) over the map. Panel `panel_cream` **952 x 1212** (Back ends at 1164, plus C2's 48 px bottom pad), bottom = S_bot. Banner `banner_blue`, "Level 5" / "Map 1".

| # | Element | Box (y from p) | Text |
| --- | --- | --- | --- |
| 1 | Tier line | 856 x 48 at y 104 | "Tier 1 · Shallows" / "Event · Bloom Party" 40 navy, centred |
| 2 | Two tiles `book_stat_tile` (Phase 2 nine-patch, margins 40), 400 x 200, 56 apart: **goal** (left: the creature's body box 136 for Make, or `goal_score` / `goal_survive` 112 + the number 88; the word under it, "Make Turtle" / "Score" / "Survive" 36) and **drops** (`goal_drops` 112 + the number 88, "Drops" 36) | y 168 to 368 | |
| 3 | Rule chips: `rule_chip` (hazards, cream) / `rule_chip_calm` (No rules, Bloom, Slack, First clear, Cleared; sky-light) nine-patches (margins 40), 96 tall, icon 56 + words 40 navy, 16 apart, wrapping to a second line when they do not fit 856 (`HFlowContainer`, as today) | y 384 to 480 (one line) | today's texts |
| 4 | Explainer (the first-time line, at most one) | 856 x 96 at y 496 | 40 navy, two lines at most, centred; the slot stays when empty |
| 5 | Stars: three `star_socket` / `star_gold` 96 with glyphs 40, 32 apart, captions 30 under them (a level); or the First clear / Cleared chip (a map) | y 608 to 768 | |
| 6 | **Start** (primary, `icon_play` 72) | 856 x 220 at y 792 | "Start" 84 (220, `MENU_PLAY_HEIGHT`, kept) |
| 7 | Back (secondary) | 856 x 136 at y 1028 | "Back" 64 |

p = 652 / 592 (1920), 1132 / 1072 (2400), 1372 / 1312 (2640).

**Two-line chips case** (a tier 6 to 8 level with five rules and a boon): the chips take 96 + 16 + 96, y 384 to 592. Start (6) and Back (7) do not move; items 4 and 5 do:

| # | Element | Box (y from p) | Text |
| --- | --- | --- | --- |
| 4 | Explainer | 856 x 40 at y 604 to 644 | one line, 40 navy, centred; the slot stays when empty |
| 5 | Stars | sockets 80 with glyphs 32, 32 apart, y 652 to 732; captions 30 at y 736 to 768 | or the First clear / Cleared chip (a map), 80 tall at y 652 |

Nothing else changes; no two elements intersect in either case (C2).

## 8. Motion (all screens)

Tokens in `UiTokens` / `UiMotion`, not in the data file. At most 16 particles in any effect. Reduce Motion (read on `open()`): no sparkle, no pop, no bump, no rise, no pulse; a plain fade or a cut where listed.

| Motion | Rule |
| --- | --- |
| Modal open | `UiMotion.pop` on `%Safe`: 0.92 to 1 and alpha 0 to 1 in 0.24 s (`POP_TIME`; the comment in `ui_motion.gd` says 0.15 and is corrected), unchanged |
| Game Over celebration | 2.4: 12 sparkles from the banner, 0.7 s, once per opening |
| Star land (Level clear) | 3.4: 6 sparkles per star, 0.4 s |
| Score, coins | unchanged (0.8 s count, 1.15 bump; `coin_countup_s`, 8 steps, the icon bounce) |
| Switch slide | 0.12 s linear (`SWITCH_SLIDE_S`) |
| Tab select (Levels) | the plate swaps at once; the list cross-fades 0.15 s |
| Node pulse, locked shake | 1.07 / 0.9 s; 12 px / 0.15 s on the node's face (unchanged). The locked Events tab's shake moves the tab's **face** (an inner Control), not its position (today's tween of `position:x` to absolute values is a defect the build fixes) |
| Rays | as Home (24 px, 9 s; alpha 0.55 to 0.80, 6 s), Settings and Levels |
| HUD | 4.3; the fan 0.15 s, the lift 0.1 s, the toast as today |
| Pressed | 0.95 in 0.06 s everywhere |

**While a screen is hidden** (`close()`, `visible` false, not in the tree): every tween above is killed, the rays stand, the sparkles are freed; no timer, no sound, no redraw. The ambient ones start again on `open()`.

## 9. Pool coverage and readability (README 2.2)

- At 1080 x 1920 without insets the union of HUD rectangles below y 360 equals today's: the button's and the Pop and Assist slots' bottom 8 px, the Shrink and Wave slots (fan open), the chips' bottom 14 px (x 24 to 386), the Book toast. The top bar, the score and the hint pill end above y 300.
- Every HUD control's bottom is above the highest tide line (y 560 at 1920, 1040 at 2400, 1280 at 2640; 545 on the tablet) when T = 0; with a top inset the HUD moves down with it, as today's `%Safe` does (not changed here; part 14).
- The limit line, the tide indicator, the current band, the shark marker, the bloom glow, the slack surface and the timer ring are game-layer draws under the HUD `CanvasLayer` and no HUD plate of part 4 is wider or taller than today's at its place, so nothing new covers them. The hint pill's bottom stays at T + 130, 9 px above the clownfish ring's top.
- No plate on the HUD is more than 70 % opaque over the water (`hud_pill`, `hud_chip`, `tray_*`); `hud_pause` and the pills over the sky may be opaque.

## 10. Old rules replaced

A one-line pointer to this part sits at each of these rules.

| Document | Section | Old value | New value |
| --- | --- | --- | --- |
| m1-design.md | 10 Game (HUD) | gold Pause plate 136, Best pill, Next preview at the top right; the score's place | 4.2: the same rectangles on the Phase 4 art; the score's place and font rule stay |
| m1-design.md | 10 Pause | overlay, Resume largest, Home last, no larger than Restart | part 5: `panel_cream` 952 x 792 at S_bot - 96, `banner_wood`, 184 / 136 buttons; the order and the Home rule stay |
| m1-design.md | 10 Game Over | final score, best with "New best", largest creature, Play again, Home | part 2: the 1560 panel, two cells, the pill slot; the data and the buttons stay |
| m1-design.md | 10 Settings | Sound, Music, Haptics, Reset best (confirm); developer section in debug | part 6: the full screen with ribbon, sections, switches, `tab_plate` choices; the controls and keys stay |
| m2-design.md | 8.2 Game screen | the glass power-up button and fan slots' look; the hint pill "plate" | 4.2 items 8 to 10: `tray_button`, `tray_slot`, Phase 3 icons at 104, `tray_badge`; every place and rule stays |
| m2-design.md | 8.6 Game Over | coin row under the largest creature, book row, Play again / Home / Shop | 2.1: the coins beside the creature (two cells), the book row under both; the order of the buttons stays |
| m3-design.md | 7.2 Level map | header "Levels" and the star total; panels "about 520 px"; 136 nodes; a locked tier shows a lock | 7.1 to 7.3: ribbon and `hud_pill`, `tier_panel` 596 / 292, emblems, the path dots, `lock_band`; the states and the scroll rule stay |
| m3-design.md | 7.3 Level start card | `ModalPanel` about 952 wide; header; goal row; rules chips; stars row; Start as large as Play | 7.4: `panel_cream` 952 x 1212, `banner_blue`, two `book_stat_tile` tiles, `rule_chip`, Start 856 x 220 |
| m3-design.md | 7.4 The level HUD | goal pill "about 270 px" | 4.2 item 2b: 392 x 144 on `hud_pill` (today's real width); contents unchanged |
| m3-design.md | 7.5 Level win overlay | ribbon "Level clear", stars, coin row, tier row, book row, buttons | 3.1: `banner_gold`, `star_socket` / `star_gold`, the rows slot, the 1360 panel |
| m3-design.md | 7.6 Level fail overlay | ribbon "Not this time", cause, progress, buttons; ad rows above Try again | 3.2: `banner_wood`, `book_chip` progress, the 1280 panel; the ad slot rule stays |
| m3-design.md | 7.8 Pause in level mode | Levels last | part 5: the same, 136 tall at p + 608 |
| m3-design.md | 7.9 Settings | release and debug sets | 6.2: the Developer section (all of it) hidden in release |
| m4-design.md | 6.3 The look of an ad button | a glass button in a gold outline, never larger than a secondary | 1.2: `watch_plate` 856 x 136; the arm delay, late show and gap rules stay |
| m5-design.md | 6.3 Levels tabs | active tab a filled gold plate, inactive a glass button; a gold dot on Events | 7.1 item 5: `tab_plate_on` / `tab_plate`, `badge_alert` |
| m5-design.md | 8.1 Bloom chip and Slack chip | "ui-designer fixes the place" | 4.2 item 11: `hud_chip` at (24, T + 278), 152 and 200 wide |
| m6-design.md | 4.6 Power-up button | the SOU-192 icon and the fan icons never skinned | kept; the Classic fan icons are the Phase 3 Shop icons at 104 and the plate is `tray_slot`; still never skinned |

### Code values and tests that change with them

Tokens in `ui_tokens.gd`: retired `BANNER_HEIGHT` 170 and `BANNER_OVERLAP` 86 (banner box 720 x 160, overlap 80: new `BANNER_BOX` and `BANNER_OVERLAP` 80), `HOME_BUTTON` 196, `OVER_COIN_FONT` 120, `OVER_COIN_ICON` 96, `OVER_TOTAL_ICON` 40, `OVER_BOOK_ICON` 72 (unused today; replaced by the boxes of 2.1: 96, 72, 36, 64), `ROW_HEIGHT` 140 and `SECTION_GAP` 20 (unused; rows are 136, sections 24 apart), `LEVEL_BACK_HEIGHT` 140 (Back is 136), `LEVEL_HEADER_HEIGHT` 160 (the band is 148 inside the 12 inset, unchanged in effect), `LEVEL_NAME_FONT` 60 to 56, `LEVEL_MAP_HEADER_FONT` 84 (the ribbon's 52), `LEVEL_CHIP_ICON` 64 to 56, `LEVEL_CARD_GOAL_FONT` 96 to 88, `LEVEL_EXPLAINER_FONT` 42 to 40, `LEVEL_CARD_STAR_CAPTION` 30 kept, `LEVEL_LOCKED_BAND` 96 kept, `MENU_PLAY_HEIGHT` 220 kept (the Start button), `BUTTON_HEIGHT_PRIMARY` 184 kept (now used), `BUTTON_HEIGHT` 144 retired (secondaries are 136, `ICON_BUTTON`). New: `MODAL_PANEL_WIDTH` 952, `MODAL_INNER` 856, `MODAL_BUTTON_GAP` 16, `MODAL_BOTTOM_PAD` 48, the panel heights 1560 / 1360 / 1280 / 792 / 944 / 1212, `PAUSE_LIFT` 96, `GAME_OVER_SCORE_FONT` 176, `RESULT_COIN_FONT` 96, `SWITCH_SLIDE_S` 0.12, `SWITCH_TRACK` 144 x 80 (replaces `TOGGLE_TRACK`), `SWITCH_KNOB` 68, `HUD_GOAL_PILL` 392 x 144, `HUD_CHIP_Y` 278, `MAP_DOT` 20 and `MAP_DOT_STEP` 36, `TIER_EMBLEM` 120, `BANNER_FONT` 72 and `BANNER_FONT_MIN` 52. Retired code: `GameOverScreen` compact mode (`COMPACT_BELOW_PX`, `_set_compact`), `TitleBanner`'s drawn plank and ribbon (`_draw`, `play_burst`, the twinkle), `SegmentedControl`'s trough, `ToggleSwitch`'s `_draw` of the track and knob (they become `TextureRect`s), `LevelWinScreen`'s `Ribbon` / `Burst` / `RibbonArt` nodes, the `tier_header_*.svg` clamp at tier 6, the twelve `star_*_{48,96}.svg` loads, `assets/icons/close.svg` on Settings' Back.

| Test file | Lines (main `efff6a7`) | Old assertion | New assertion |
| --- | --- | --- | --- |
| `test_shop_and_menu_m2.gd` | 477 to 505 | Play again, Home, Shop stacked, gaps <= 40, Home and Shop >= 136, Shop >= 32 above the bottom, at 3 sizes | the rectangles of 2.2 (+/- 2) at the 8 sizes (adds 1440 x 1920 and the insets); gaps exactly 16; Shop's bottom = S_bot - 48 |
| same | 508 to 529 | CoinBox under CreatureBox, BookRow under CoinBox | the two cells of 2.1 side by side (6a left of 6b, same y), the book row under both and above the revive slot |
| same | 532 to 592 | the count-up values, steps, skip | kept |
| `test_acceptance_touch.gd` | 321 to 339 | Home below Play again, gap <= 40, Home smaller than Play again, >= 32 from the bottom | kept with gap 16 and bottom S_bot - 48; the 1440 size added |
| same | 438 to 445 | last Pause button "Home", Home area <= Restart, Resume taller | kept |
| `test_ads_ui.gd` | 222 to 263 | Revive drawn, gap to Play again >= 48, Revive h <= Home h, the three buttons' rects identical with and without the row | kept; gap exactly 48; Revive on `watch_plate` 856 x 136 |
| same | 300 to 368 | the ribbon's star reach 61 above the banner inside the safe top at the tallest content | the banner box (720 x 160 at p - 80) inside the viewport at the 8 sizes; the tallest content fits because the panel is fixed (no content-driven growth) |
| same | 373 to 417 | fail ad row texts, gap >= 48, buttons in the lower half | kept (3.3) |
| `test_ui_screens.gd` | 152 to 170 | Game Over texts, badge, creature name | kept; adds: the pill slot empty when not a new best, `BubbleBack` / `BubbleFront` hidden on the creature |
| same | 109 to 149 | Pause `buttons()` texts and order, Settings round trip | kept |
| `test_menu_flow.gd` | 293 to 335, 391 to 417 | Pause Home last and not in `buttons()`; Game Over Home below Play again | kept |
| `test_level_map_ui.gd` | 489 to 521 | Pause in level mode: Levels last, each >= 136 | kept; Levels at p + 608 (or p + 760) |
| `test_level_hud.gd` | 342 to 395 | win texts, stars, "+N", tier row, Climb complete at 8-5 | kept; the ribbon text read from the banner's label |
| same | 398 to 433 | star fill timing 0.2 to 0.45 s apart, pitches | kept; adds: sparkles per star <= 6, none under Reduce Motion |
| same | 463 to 491 | win buttons in the lower half at 3 sizes, Next >= 184, RibbonArt above star 0 | the rectangles of 3.3 (+/- 2) at the 8 sizes; the banner above the stars row |
| same | 503 to 570 | fail texts, no `%CoinBox`, Try again = Play again size and x | kept; the progress text inside the `book_chip` |
| `test_level_flow_ui.gd` | 168 to 405 | flows | kept |
| `test_ui_components.gd` | 63 to 73 | `ToggleSwitch` text "Sound: Off" / "Sound: On" | kept (the state text rule is a property; Settings sets `show_state_text` false as today) |
| same | 82 to 111 | `SegmentedControl` select, signals | kept; adds: the selected chip's plate is `tab_plate_on` |
| same | 121 to 142 | theme values incl. `SegmentButton` pressed fill GOLD | the theme rows kept; the segment row reads the plate instead |
| same | 149 to 154 | `ModalPanel` banner title "Paused" | the banner's label text (the `TitleBanner` becomes a `TextureRect` with a Label) |
| `test_ui_settings.gd` | 60 to 72, 97 to 107 | toggle text and icon, variant chips, confirm swap | kept |
| `test_leaderboard_ui.gd` | 270 to 280 | Leaderboard row height >= 96, index after Haptics | 136 tall, after Haptics |
| same | 323 to 329 | the switch rect inside `%Scroll` at 3 sizes | at the 8 sizes, the panel at the rectangles of 6.1 |
| `test_ads_ui.gd` | 517 to 524 | release: ad mode and Reset ad counters hidden | kept; adds: no `DevCard`, no Export log, no Physics debug in a release build |
| `test_touch_scroll.gd` | 437 to 456 | Settings `DragScroll`, dead zone 40, overflow > 240 | `DragScroll` and dead zone kept; the overflow check runs on a debug build's content (the release content does not scroll, 6.1) |
| `test_level_map_ui.gd` | 178 to 229 | 8 panels 952 wide, tier 8 on top, nodes 136 x 136, rows of 3 and 2, gap 32 | kept; adds: the emblem per tier, the path dots behind the nodes, `map_dot_on` only between cleared nodes |
| same | 276 to 287 | node 2-3 centred at 0.5 to 0.95 of the scroll height; Back >= 136, top > 0.7 H | kept; Back at S_bot - 136 (3 sizes to 8) |
| same | 383 to 396 | card at 3 sizes: 952 wide, Start >= 220 in the lower half, chips >= 96, words 16 inside | the rectangles of 7.4 (+/- 2) at the 8 sizes; the rest kept |
| `test_events_ui.gd` | 108 to 133 | tabs 468 wide, >= 136; Climb `PrimaryButton`, Events `SecondaryButton` | widths kept; `is_selected()` and `tab_plate_on` on the active tab; `NewDot` becomes `badge_alert` 48 inside the tab's rect (283 to 292 kept with the new size) |
| `test_daily.gd` | 470 to 509 | the Today card pinned under the header, 952 wide, 150 to 180 tall | kept at S_top + 144, 150 tall |
| `test_hud_ring_clearance.gd`, `test_cleanup_m1.gd`, `test_power_up_tray.gd`, `test_level_hud.gd` 122 to 204, `test_bloom_event.gd` 814 to 903, `test_gift_and_assist_ui.gd`, `test_ocean_book.gd` 598 to 687 | all | the HUD rectangles, clearances, states, texts | **kept unchanged**: 4.1 keeps every rectangle. Adds: `test_power_up_tray.gd` 260 to 262 reads the slot icons as `shop_icon_*`; a check that the goal pill is 392 x 144 and the hint slot uses its real width (4.2 item 4); the chips at T + 278 with an inset (a new case) |
| `test_ui_polish.gd` | 29 to 39 | `TierPanel` `StyleBoxFlat` border 6, radius 44 | the panel draws `tier_panel` (a `StyleBoxTexture`); the row is rewritten to read the texture |

A test is never deleted only to pass; each changes with the rule it checks.

## 11. Art table (`assets/ui/art/phase4/`)

**New** (the art Task draws these; boxes as above):

| File | Goes where | Box | Kind |
| --- | --- | --- | --- |
| `banner_blue`, `banner_gold`, `banner_wood` | 1.1 (Game Over and the start card; Level clear; Not this time and Paused) | 720 x 160 | picture; `banner_blue` carries the three gold stars above it, `banner_gold` the burst |
| `new_best_pill` | Game Over 2.1 item 3 | 440 x 72 | nine-patch, margins 36, gold |
| `badge_new_best` | inside the pill | 56 x 56 | picture |
| `watch_plate` | the ad rows (1.2) | 856 x 136 | nine-patch, margins 56, glass with a gold outline |
| `watch_icon` | the ad rows | 72 x 72 | picture (film frame with a play triangle) |
| `icon_restart`, `icon_play`, `icon_home`, `icon_levels`, `icon_recalibrate`, `icon_events` | modal buttons (72 primary, 56 secondary), the Events pill (48) | 72 x 72 | picture, navy glyphs on none |
| `star_socket`, `star_gold` | results 3.1 (112), the start card (96), the map (44) | 112 x 112 | picture |
| `star_glyph_no_powerups`, `star_glyph_calm` | the sockets' lower right (44 / 40 / 18) | 44 x 44 | picture |
| `hud_pause`, `hud_pause_pressed` | 4.2 item 1 | 136 x 136 | picture |
| `hud_pill` | Best pill 270 x 136, goal pill 392 x 144, hint pill, the Levels total pill 400 x 96 | as listed | nine-patch, margins 40, cream with a gold edge, at most 70 % opaque |
| `hud_porthole` | 4.2 item 5 | 208 x 208 | picture with alpha (the glass is transparent in the middle) |
| `hud_next_tag` | 4.2 item 6 | 136 x 56 | nine-patch, margins 24 |
| `tray_button` | 4.2 item 8 | 132 x 132 | picture, at most 70 % opaque |
| `tray_slot`, `tray_slot_armed` | 4.2 items 9, 10 | 132 x 132, 148 x 148 | picture, the slot at most 70 % opaque; the armed ring gold |
| `tray_badge`, `tray_badge_free` | the count and FREE badges | 60 x 44, 60 x 32 | nine-patch, margins 20 |
| `hud_chip`, `hud_chip_amber` | the event chips; the drops chip when amber | 152 x 96 / 200 x 96; the drops chip's rect | nine-patch, margins 40 |
| `hud_toast` | the Book toast | 370 x 106 | nine-patch, margins 40, cream with a purple edge |
| `settings_section`, `settings_row` | 6.2 | 856 x n, 808 / 396 x 136 | nine-patch, margins 48 / 40 |
| `switch_track_off`, `switch_track_on`, `switch_knob` | 6.2 | 144 x 80, 68 x 68 | picture |
| `icon_audio`, `icon_controls`, `icon_privacy`, `icon_developer` | section headers | 56 x 56 | picture |
| `today_card` | 7.1 item 3 | 952 x 150 | nine-patch, margins 48 |
| `tier_panel` | 7.2, 7.3 | 952 x 596 / 292 / about 300 | nine-patch, margins 48 |
| `tier_band_light`, `tier_band_dark` | the header band | 916 x 148 | nine-patch, margins 48 |
| `tier_emblem_1` to `tier_emblem_8` | the band's right end | 120 x 120 | picture (one scene per tier name) |
| `rule_plate` | the rule icon discs | 56 x 56 | picture |
| `lock_band` | a locked tier | 916 x 96 | nine-patch, margins 40 |
| `node_locked`, `node_open`, `node_cleared` | the nodes | 136 x 136 | picture |
| `node_finale_ring` | node 5 | 176 x 176 | picture |
| `map_dot`, `map_dot_on` | the path | 20 x 20 | picture |
| `rule_chip`, `rule_chip_calm` | 7.4 item 3 | n x 96 | nine-patch, margins 40 |

**Reused** from `assets/ui/art/phase2/`: `panel_cream`, `button_back`, `button_back_pressed`, `title_ribbon`, `tab_plate`, `tab_plate_on`, `book_chip`, `book_stat_tile`, `card_plate_locked`, `state_lock`, `sparkle`. From `phase3/`: `state_scene`, `shop_icon_pop`, `shop_icon_shrink`, `shop_icon_wave`, `pip_on`. From `home/`: `home_backdrop_far`, `home_rays`, `home_seabed`, `home_play`, `home_play_pressed`, `icon_crown`, `icon_settings`, `icon_shop`, `badge_alert`. Kept from before: `star.svg`, `coin.svg`, `coin_small.svg`, the m3 `rule_*.svg` and `goal_*.svg`, `gift_ribbon.svg`, `powerup_button_b_shell.svg`, the m5 `chip_bloom.svg` / `chip_slack.svg`, the m4 `revive.png` / `plus5_drops.png` / `leaderboard_cup.png`, the sound / music / haptics icons, the creature PNGs. Retired from these screens: `pause_button.svg`, `crown.svg` (Home's `icon_crown` replaces it), `home.svg` (Reset best score keeps `assets/ui/art/trophy.svg` as its glyph), the `levels/tier_header_*.svg`, `level_node_*.svg`, `star_*_{48,96}.svg`, `ribbon_*.svg`, `star_burst.svg`, `menu_levels.svg`, `m4/watch_button_plate.png`, `m4/ad_watch.png`, `icons/{play,restart,settings,recalibrate,new_best,close}.svg`, `icons/m2/menu_shop.svg` (the files may stay if another screen uses them).

Budget (README 2.4): the sum of the phase's files at most 4 MB on disk; no texture over 2048 px; the HUD's resident textures (pause, pill, porthole, tag, tray button, slot, armed ring, badges, two chips, toast) sum to under 1.5 MB of texture memory at RGBA.

## 12. Acceptance criteria

"Sizes" is 1 above. Rectangles are `get_global_rect()` after the layout settled (0.4 s after opening). The checks of parts 2 to 7 run on the screens alone (as today's tests do) with the stubs of m4 (ads, leaderboard).

**Common**
- **C1** Every modal panel is 952 wide at left = cx - 476 and at the height of its part, bottom on S_bot (Pause: S_bot - 96), at every size; its banner is a 720 x 160 box centred on cx with top = p - 80 and lies inside the viewport.
- **C2** In every modal exactly one button is on `home_play` (gold), 856 x 184 (Start: 856 x 220); every other button is on `button_back`, 856 x 136; buttons are 16 apart and the last one ends 48 above the panel's bottom; no two elements of a part's table intersect.
- **C3** At 1440 x 1920 every rectangle of parts 2, 3, 5, 6, 7 equals the 1080 x 1920 one shifted by 180 px.
- **C4** Text sizes equal the tables; none under 28 except "NEXT" (42) and the badges (38 / 32), and every text fits its box on one line or the lines stated (the banner text shrinks to no less than 52; the Settings labels to no less than 30).

**Game Over**
- **C5** The rectangles of 2.1 and 2.2 hold (+/- 2) at every size; the three buttons' rectangles are identical with and without the Revive row; the revive-to-Play-again gap is 48.
- **C6** `game_over(48210, 48210, 9, true)`: the score "48 210", "Best 48 210", the New best pill drawn, the creature cell with the shark's body (`BubbleBack` / `BubbleFront` hidden), the name "Shark"; `(100, 500, 2, false)`: the pill's slot empty, "Shrimp"; a 9-digit score fits the 640 box at a font of at least 58.
- **C7** The coin count-up, steps, pitches, skip and the total before and after (`test_shop_and_menu_m2.gd` 532 to 592) pass unchanged; the book row shows min(n, 5) pictures and "+n" from the sixth; both cells are hidden or shown by today's rules.
- **C8** The celebration spawns 12 sparkles, all gone by 0.8 s, at most 16 particle nodes at any moment; under Reduce Motion none, and the score shows its end value within one frame.
- **C9** Revive: drawn only when `AdOffers.can_offer`; dimmed to 0.45 and disabled for the arm delay; the late-show window; expired look; a grant fades the screen in 0.2 s (`test_ads_ui.gd` 146 to 292 kept).

**Level results**
- **C10** Level clear: the rectangles of 3.1 and 3.3 hold at every size; Next absent on Climb complete, a daily and an event with the three others unmoved; the stars row and divider absent on a daily and an event; the banner reads the four texts by kind; the rows slot shows Tier clear (with Trophy when due), Events open (first 3-5 clear only) and the book row in their lines and nothing else.
- **C11** Not this time: the rectangles of 3.2 and 3.3; the cause and progress texts of today inside the `book_chip`; the ad slot shows "Watch: Revive" for the pile and "Watch: +5 drops" for out of drops, 48 above Try again; Try again equals Game Over's Play again in size and x; no coin row.
- **C12** Star fills 0.3 s apart at pitches 1.0 / 1.25 / 1.5, each with at most 6 sparkles; `skip()` fills all; under Reduce Motion the stars are filled at once with no sparkle and the count-up is a cut.

**HUD and tray**
- **C13** Every rectangle of 4.2 equals today's within 1 px at 1080 x 1920, 2400 and 2640 without insets (Pause 24..160 x 8..144; Best pill from 176, 270 x 136; porthole 848..1056 x 8..216; tag centred on 952 ending at 224; button 886..1018 x 236..368; the slots at `FAN_OFFSETS`; hint pill 462..832 x 24..130; chips 24..176 and 186..386 x 278..374); every existing HUD test of part 10's last-but-one row passes unchanged; the plate files `hud_pill`, `hud_chip`, `tray_button`, `tray_slot`, `hud_toast` have no pixel above alpha 0.7 in their middle region.
- **C14** With T = 120 the top bar, score, hint pill, tray and chips move down by 120 and nothing else changes; the chips do not meet the score, the goal pill or the tray at any size.
- **C15** The slot icons are `shop_icon_pop`, `shop_icon_shrink`, `shop_icon_wave` in 104 boxes; the button's icon file is unchanged; the badge reads "x n" white on `tray_badge`; the armed slot shows `tray_slot_armed` and the 12 px lift; the greyed, dimmed, full-meter and assist states pass today's tests.
- **C16** The goal pill is 392 x 144 at (176, T + 8) for every goal and drops 0 to 120 (its width constant); the hint pill's text fits its real width in both modes; the drops chip shows `hud_chip_amber` exactly when today's rule says amber.
- **C17** Below the pool's wall top (y 360 at 1920, T = 0) the only HUD rectangles are the ones of 4.1; every HUD control's bottom is above the highest tide line at T = 0 at the three phone sizes.

**Pause**
- **C18** The rectangles of part 5 at every size for endless, level mode, and with Recalibrate; `buttons()` texts and order as today; Home (or Levels) is the last and lowest, not in `buttons()`; Settings closes Pause and Back reopens it.

**Settings**
- **C19** The rectangles of 6.1 at every size; `DeepBackdrop` present, no `Dim`, no `OceanBackground`; the release content fits the panel without scrolling; the debug content scrolls with `DragScroll` (dead zone 40) and the lowest control is reachable.
- **C20** Every row of 6.2 shows its plate; each switch is 144 x 80 with the knob at the left when off and the right when on, the track `switch_track_off` / `_on`, the icon swapped; the slide ends within 0.12 s; `set_value` jumps with no signal (`test_ui_components.gd` 63 to 73 kept).
- **C21** The segmented choices show exactly one chip on `tab_plate_on`; `select` is silent and a tap emits `selection_changed` once; the variant, ad mode and leaderboard mode write what they write today.
- **C22** In a release build no node of the Developer section exists (no Export log, no Physics debug, no variant, progress, level, skin, ad or leaderboard tools); in a debug build all of them do, in today's order; every status text of today appears in its section after its action.
- **C23** Settings from Pause returns to Pause and from Home to Home with no entry replay; Reset best score's confirm swap and the "Best score reset." line work from both.

**Levels**
- **C24** The rectangles of 7.1 at every size, with and without the Today card; the list is the largest element; tabs 468 x 136 with `tab_plate_on` on the selected one; Back at S_bot - 136.
- **C25** Eight `tier_panel`s, tier 8 on top, 952 wide; each shows its emblem `tier_emblem_n`, its name, its rule discs (tier 1 none, tier 3 tide, tiers 6 to 8 five); a locked tier shows `lock_band` and no node; an open tier shows 5 nodes 136 x 136 in rows of 3 and 2, 32 apart, and the path dots behind them with `map_dot_on` only between two cleared nodes.
- **C26** Node states, the single pulsing next node, the finale ring, the star sockets' visibility and fill, the locked shake (on the face, no signal), the scroll focus and `DragScroll` pass today's tests; the Events tab's shake moves its face and its global rect is unchanged after 0.15 s.
- **C27** Events: three band panels with the name, band-number `pip_on` dots and four nodes "01" to "12"; the `badge_alert` on the tab while `has_new_events`; "Clear 3-5 to open" on a locked tap; the tab memory and payouts unchanged.
- **C28** The start card's rectangles of 7.4 at every size for 1-1 (No rules), 5-4 (five chips, two lines) and E-01 (map); in the two-line case the chips end at 592, the explainer is 856 x 40 at 604 to 644, the star sockets are 80 (glyphs 32) at 652 to 732 with captions at 736 to 768, and Start and Back keep their one-line rectangles; the goal tile shows the creature's body (no bubble) or the icon and number; the drops tile; the explainer rules; Start 856 x 220; Back; `show_level` refuses a locked level as today.

**Motion and scope**
- **C29** After `close()` no looping tween of any screen is valid (rays, sparkles, pulses, switch slides); after `open()` the ambient motion runs; under Reduce Motion none of the part 8 pops, sparkles or rises run.
- **C30** `git diff` of each build Task touches no `scripts/game/**`, no save code, no `project.godot`, no `data/**`, and no screen outside its group; the whole suite passes with only the test changes of part 10.
- **C31** The phase's art is at most 4 MB on disk, no texture over 2048 px; the retired files are no longer loaded by these screens.
- **C32** Screenshots at the 8 sizes are attached to each Task's PR: Game Over (new best with Revive; no new best without; 9-digit score; 7 book entries), Level clear (3 new stars with tier and trophy; replay; Climb complete; Event clear), Not this time (both causes with and without the ad row), the HUD (endless; a level with the goal pill, both chips and the timer ring; the fan open with a slot armed; the assist slot), Pause (endless; level mode with Recalibrate), Settings (release; debug scrolled to the bottom; a confirm open), Levels (Climb at unlocked 8; Climb with the Today card; Events with the dot; the start card for 1-1, 5-4 and E-01).

## 13. Build Tasks and order

Each Task is one screen group, one PR, one art hand-off (the art Task draws part 11 in the same groups so a group never waits for the whole set). Track C's code runs after Phase 3's code Tasks (README 3).

| # | Task | Screens | Art of part 11 | Order |
| --- | --- | --- | --- | --- |
| 1 | **Game Over and level results (pilot)** | parts 2, 3, 1.1, 1.2 | banners, `new_best_pill`, `badge_new_best`, `watch_plate`, `watch_icon`, the modal icons, `star_socket`, `star_gold`, the two glyphs | **first**; the Board sees Game Over before 2 to 4 start |
| 2 | HUD and power-up tray | part 4 | `hud_*`, `tray_*` | after 1's approval; independent of 3 and 4 |
| 3 | Pause and Settings | parts 5, 6 | `settings_*`, `switch_*`, the four section icons | after 1's approval; may run in parallel with 2 |
| 4 | Levels and the start card | part 7 | `today_card`, `tier_*`, `rule_plate`, `lock_band`, `node_*`, `map_dot*`, `rule_chip*` | after 1's approval; may run in parallel with 2 and 3 (it reuses 1's banners, sockets and icons, so it merges after 1) |

Tasks 2, 3 and 4 touch disjoint files (`scripts/ui/hud/**` and `scripts/ui/components/power_up_*`; `scripts/ui/pause/**`, `scripts/ui/settings/**`, `components/toggle_switch`, `components/segmented_control`; `scripts/ui/levels/**`) and may be reviewed in any order. Shared files (`ui_tokens.gd`, `ui_motion.gd`, `components/modal_panel`, `components/title_banner`, `components/watch_button`) belong to Task 1; later Tasks add tokens only.

## 14. Not verified

- Nothing here was run: no build, no screenshot, no test. The rectangles are arithmetic on the symbols of part 1 and the audits of main `efff6a7`; the HUD rectangles are today's, read from `hud.tscn` and the tray tokens.
- The HUD's inset behaviour is today's: with a top inset the fan's Wave slot can cross the highest tide line (ends T + 553). This document keeps it (README 2.1, no gameplay or layout rule change) and flags it for a later Task.
- The event chips today ignore the top inset (absolute pixels); 4.2 moves them with T so a notch never puts them over the score. With T = 120 at 1920 they then reach 134 px into the pool's top left, above the limit line and the highest tide. Judged acceptable by the m2 8.2 reasoning (the pile is never up there); not seen on a device.
- The Assist slot's centre (607, T + 302) sits over the waiting piece at the drop point (540, 260) today; unchanged here, flagged.
- Boxes of part 11 are this document's; a file of another aspect is fitted. The 70 % opacity of the glass plates and the 4 MB budget are not measured on any file.
- The release-build Developer section (6.2) and the Events tab shake (part 8) are called defects on reading the code; neither was reproduced in a run.
- The two-line chips case of 7.4 (five rules and a boon: tiers 6 to 8) was not laid out on a render; if six chips at 40 px words exceed two lines of 856, the words shrink to 32 before a third line is allowed.
