# Home screen revamp: layout and behaviour spec (Phase 1)

Task SOU-226 (Board request 2026-12-17). Builds on `README.md` (audit); its section 3 decides where the concept and the game differ and is **not** reopened here. Visual reference: `concept.webp` (a direction, not a pixel target). Before: `before_1080x1920.png`.

Board's words, binding: preserve the game's identity; **do not modify core gameplay mechanics**; **Play is the most prominent interactive element**; **nothing overlaps** except decoration behind UI. Home only: Aquarium, Ocean Book, Skins, Shop, Ranking and every other screen stay as they are (Phases 2 and 3).

Art file names are the ones of the art Task (`assets/ui/art/home/`). Sizes in this document are **boxes the art is fitted into** (keep aspect, centred); the box here wins over the file's own pixel size. Part 11 lists what depends on the art.

## 0. Board changes after the first mock (2026-12-17): these win over every part below

Board's words: "bỏ thẻ đi, chuyển nút Ranking lên đó" (remove the card, move the Ranking button there).

1. **No profile card.** Part 4, the avatar, the level badge, the bar, the text "Player" and every rule, value or acceptance criterion about them are void. No profile data is read or pushed.
2. **The Ranking button takes its place**: 120 x 120, left = cx - 500, top = S_top (the top bar row; the coin pill stays on the right). Same signal, same visibility rule (`set_leaderboard_visible`), same focus rule (click only), art `ranking_button`. It enters with the top bar group. When it is hidden its place stays empty.
3. **The Best panel stands alone**: centred, 600 wide, growing to at most 880 before its number shrinks. `MENU_LEADERBOARD_GAP` and the "right edge = cx + 480" rule no longer apply.
4. **Creatures are larger**, close to the concept. Body boxes (the creature is fitted inside, aspect kept): shark 220 x 200, crab 170 x 150, puffer 190 x 190, octopus 190 x 190. Centres, the whale and the keep-out rules of part 3 stay.

Board changes after the build's renders (2026-12-17, SOU-228), also winning over every part below:

5. **Whale (changes part 3).** Body box **340 x 290** x whale scale. Its bottom tucks **40 px behind** the Best panel: bottom = Best.top + 40 (the panel is drawn over it, so the panel's text stays clear). The scale rule is kept for the new box: whale scale = min(1, (zone + 40 - 16) / 290), never below 0.75 (the top stays 16 px under the logo block; 0.807 at 1920 with insets). `splash_front` (2.5 item 5) is its 420 x 80 box x whale scale, bottom = Best.top - 8, so its waterline crosses the whale's lower body below the mouth. Crab and octopus keep their centres of part 3 (whale centre - 10 and - 30), but their grown boxes stay at least 4 px above the Best panel (the keep-out wins).
6. **Tall screens (changes 2.2).** When M holds the tall layout, the logo grows up to **1.25** and the whale up to **1.3**, and shark and puffer move from beside the logo to the upper part of the creature zone, left and right: shark centred on cx - 400 above the crab, puffer on cx + 400 above the octopus, each grown box 8 px above the grown box under it. The zone is then exactly what this needs (the highest grown box 8 px under the logo block): 515.5 px. Tall layout when M >= 40 + 520 + 515.5 = 1075.5; whale 1.3; s_logo = min(1.25, 1 + (M - 1075.5) / 520); `g_top` takes the rest (no 160 cap). Rule: at 2400 and 2640, with and without insets, the empty water in the centre column between the ribbon and the whale's top is at most 200 px (178.5 with these numbers), and no creature meets another, the words (the central 520 x s_logo px of the logo block) or a control. Below M = 1075.5 (1920 and the tablet) 2.2 applies unchanged.

   | Screen | T / B | M | g_top | Logo top to bottom (s_logo) | Zone | Whale scale |
   | --- | --- | --- | --- | --- | --- | --- |
   | 1080 x 2400 | 0 / 0 | 1372 | 206.5 | 350.5 to 1000.5 (1.25) | 515.5 | 1.3 |
   | same | 120 / 60 | 1192 | 40 | 304 to 940.5 (1.224) | 515.5 | 1.3 |
   | 1080 x 2640 | 0 / 0 | 1612 | 446.5 | 590.5 to 1240.5 (1.25) | 515.5 | 1.3 |
   | same | 120 / 60 | 1432 | 266.5 | 530.5 to 1180.5 (1.25) | 515.5 | 1.3 |

   These rows replace the 2400 and 2640 rows of 2.3 for g_top, zone, logo and whale; Play, Levels, the row and Best do not move.
7. **H27, texture budget (decided).** The 32 MB limit counts the textures only Home uses. The creature set is shared with the game and does not count.

## 1. Symbols

Every number is in base px, the viewport size after `canvas_items` / `expand` (1080 wide on phones, 1440 x 1920 on the tablet).

| Symbol | Meaning |
| --- | --- |
| W, H | viewport width, height: 1080x1920, 1080x2400, 1080x2640, 1440x1920 |
| cx | W / 2 |
| T, B | safe-area insets, top and bottom (0, or 120 and 60 in the checks) |
| S_top | T + 24 (`edge_top` 24, was 16) |
| S_bot | H - B - 56 (`edge_bottom` 56, unchanged) |
| Best.top | S_bot - 828 |
| M | Best.top - (S_top + 120): the free height between the top bar and the Best panel |

## 2. Layout

### 2.1 Elements, top to bottom

| # | Element | Size | Place |
| --- | --- | --- | --- |
| 1 | Profile card | 520 x 120 | left = cx - 500, top = S_top |
| 2 | Coin pill | 400 x 96 | right = cx + 500, centred on y = S_top + 60 |
| 2a | "+" hit area | 120 x 120 | right edge = pill right edge, y = S_top to S_top + 120 (it reaches 12 px above and below the pill, over empty water) |
| 3 | Logo block (splash, SPLASH, MERGE, ribbon "Ocean Animals") | 720 x 520 x s_logo | centred on cx, top = S_top + 120 + g_top |
| 4 | Creature zone (`%Fill`) | W x zone | from the logo block's bottom to Best.top |
| 5 | Best panel | 600 x 160, grows to at most 656 | centred on cx, y = Best.top to Best.top + 160 |
| 6 | Ranking button | 136 x 136 | right edge = cx + 480, centred on the Best panel's centre line |
| 7 | **Play** | **880 x 240** | centred on cx, top = S_bot - 636 |
| 8 | Levels | 880 x 152 | centred on cx, top = S_bot - 364 |
| 9 | Row of five | 5 tiles of 168 x 176, 28 px apart = 952 | centred on cx, top = S_bot - 176 |

Fixed gaps in the bottom stack: Best to Play **32**, Play to Levels **32**, Levels to row **36**, row to S_bot **0** (S_bot already holds the 56 px). The stack (Best top to row bottom) is **828 px** tall and hangs from S_bot, so Play, Levels and the row keep the same distance from the gesture bar on every screen: that is where the thumb is.

Ranking button: the same rectangle rule as today (m4-design.md 5.4: 136 px, right edge 60 px from the screen edge at 1080), now measured from cx: right edge = cx + 480 (x 1020 at 1080). Hidden under the same rule as today (`set_leaderboard_visible`); the Best panel stays centred when it is hidden.

Best panel width: 600, and it grows (never past 656) until the number fits; then the number font shrinks in steps of 2 to 44. With the button shown the panel's right edge stays at least 16 px left of it (cx + 328 = 16 px short of cx + 344). `MENU_LEADERBOARD_GAP` 16 stays.

### 2.2 The middle band: what grows on tall screens, what gives way on the short one

The logo block and the creature zone share M. Full size: top gap `g_top` 40 + logo 520 + zone 300 = **860**.

- **M >= 860 (tall screens): the extra X = M - 860 goes 30 % to `g_top` (at most +120, so `g_top` is at most 160) and the rest to the creature zone.** Nothing else grows: the logo keeps its size, the stack keeps its gaps. The extra sea shows reef, rays and the creatures' lanes.
- **M < 860 (short screens): give way in this order.** (a) `g_top` shrinks from 40 to 12 (28 px at most). (b) The zone shrinks from 300 to 210 (90 px at most); the whale scales down with it. (c) The logo block scales down from 1.0 to 0.85 (78 px at most; s_logo = (520 - c) / 520). The top bar and the bottom stack never change size or gap.
- Supported minimum: M = 664, that is H >= 1692 + T + B. The shortest size of the brief (1920 with T 120, B 60) needs 1872.

### 2.3 Computed values (the checks use these, +/- 2 px)

| Screen (W x H) | T / B | Play top to bottom | Play centre (% of H) | Levels | Row | Best | M | g_top | Zone | Logo top to bottom | Whale scale |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1080 x 1920 and 1440 x 1920 | 0 / 0 | 1228 to 1468 | 1348 (70.2) | 1500 to 1652 | 1688 to 1864 | 1036 to 1196 | 892 | 50 | 322 | 194 to 714 | 1.00 |
| same | 120 / 60 | 1168 to 1408 | 1288 (67.1) | 1440 to 1592 | 1628 to 1804 | 976 to 1136 | 712 | 12 | 210 | 276 to 766 (s 0.942) | 0.77 |
| 1080 x 2400 | 0 / 0 | 1708 to 1948 | 1828 (76.2) | 1980 to 2132 | 2168 to 2344 | 1516 to 1676 | 1372 | 160 | 692 | 304 to 824 | 1.00 |
| same | 120 / 60 | 1648 to 1888 | 1768 (73.7) | 1920 to 2072 | 2108 to 2284 | 1456 to 1616 | 1192 | 140 | 532 | 404 to 924 | 1.00 |
| 1080 x 2640 | 0 / 0 | 1948 to 2188 | 2068 (78.3) | 2220 to 2372 | 2408 to 2584 | 1756 to 1916 | 1612 | 160 | 932 | 304 to 824 | 1.00 |
| same | 120 / 60 | 1888 to 2128 | 2008 (76.1) | 2160 to 2312 | 2348 to 2524 | 1696 to 1856 | 1432 | 160 | 752 | 424 to 944 | 1.00 |

Top bar: y = S_top to S_top + 120 (24 to 144 without the inset, 144 to 264 with it). All x ranges are the ones of the 1080 screen shifted by cx - 540 (+180 on the tablet).

### 2.4 Width cap (tablet 1440 x 1920)

Content never grows with the screen: the top bar is a 1000 px column (cx - 500 to cx + 500), everything else is at most 952 px (Play and Levels 880, row 952, Best panel at most 656). On 1440 the column sits in the middle; the 180 px left and right of the 1080 layout show only decoration (backdrop, reefs, rays, seabed). Creature lanes (part 3) are offsets from cx, so they match the 1080 screen.

### 2.5 Layers, back to front

1. `home_backdrop_far`: opaque base, covers the whole viewport (covers, never stretches).
2. `home_rays`: full-screen, with alpha (counts against the budget).
3. `home_reef_left`, `home_reef_right`: anchored to the screen edges, bottom at Levels' top, at most 1100 px tall, top never above the logo block's top, each at most 30 % of the viewport area. Behind everything that is not decoration.
4. The creatures (part 3) and the bubbles (a full-screen layer with alpha; counts against the budget).
5. `splash_front`: 420 x 80 box centred on cx, bottom = Best.top - 8. In front of the whale's lower part, behind all UI.
6. `home_seabed`: full width, at most 220 px tall, anchored to the screen bottom, under the gesture bar too, behind the row.
7. The UI: logo block, top bar, Best panel, Ranking button, Play, Levels, row, badges.

**Decoration budget.** (a) At most **2** layers above the base that cover 40 % or more of the viewport area and use alpha: the rays and the bubbles. (b) Static art (backdrop, rays, reefs, seabed, splash) is `TextureRect` or `Sprite2D`; none has a `_draw()` or calls `queue_redraw()`, and none is repainted per frame. Only the bubble layer redraws per frame. (c) The sum of `width x height x 4` over every Home texture is at most 32 MB, and no texture is longer than 2048 px on its long side. (d) `OceanBackground` is not used on Home (the game keeps it unchanged).

### 2.6 Nothing overlaps

No two of these rectangles intersect, at every size of 2.3 and every combination of the Ranking button shown or hidden, a 9-digit best and a 7-digit balance: profile card, coin pill together with the "+" hit area, logo block, Best panel, Ranking button, Play, Levels, each of the five tiles. Badges (6.5) lie inside the gap beside their button, never over another element. Allowed overlaps: the parts of one widget (the level badge on the avatar, the laurels in the Best panel) and decoration behind any UI. The creatures (part 3) are decoration: they may overlap the logo block outside its central 520 px (cx - 260 to cx + 260), never the words or the ribbon text, and never any other element of this list. Tapping anywhere that is not a control (the creature zone included) does nothing.

## 3. Creatures

Five creatures, the equipped set, drawn by `PieceVisual` with the textures of `SkinTextures.equipped()`, read in `refresh_skin()` as today. Sizes are the chain numbers of m1-design.md 3.

| Creature | Chain size | Side | Body box (w x h) | Centre |
| --- | --- | --- | --- | --- |
| Shark | 9 | left | 210 x 130 | x = cx - 400, y = logo.top + 0.42 x logo height |
| Crab | 3 | left | 150 x 110 | x = cx - 350, y = whale centre y - 10 |
| Puffer | 5 | right | 170 x 170 | x = cx + 400, y = logo.top + 0.38 x logo height |
| Octopus | 7 | right | 170 x 170 | x = cx + 375, y = whale centre y - 30 |
| Whale | 10 | centre | 340 x 220 x whale scale | x = cx, bottom = Best.top - 24 |

- Whale scale = min(1, (zone - 24 - 16) / 220) and never below 0.75 (zone at least 210 gives 0.77). The whale's top stays at least 16 px under the logo block's bottom.
- **No bubble circle.** The art already has the layers: hide `BubbleBack` and `BubbleFront` on all five, keep `Base` and the eyes. The radius passed to `set_radius` is scaled so the visible body matches the box above; the programmer fixes that factor by screenshot (H11).
- **Keep-out.** Each creature's box, grown by 12 px (room for the 10 px bob and the tilt), must not meet: any control or badge rectangle, the profile card, the coin pill, the central **520 px of the logo block** (cx - 260 to cx + 260, full block height: the words and the ribbon text), another creature, the Best panel, the Ranking button, the screen edge. The rest of the logo block (outside its central 520 px) is not protected: the creatures are decoration behind it (2.6) and the shark and the puffer sit inside the 720 px block at every size. With the lanes above the margins are at least 15 px at 1080; the smallest is the octopus's grown box (cx + 278 to cx + 472) to the keep-out edge cx + 260, 18 px, at 1080 x 1920 with insets, where its grown top (Best.top - 236) lies 26 px above the logo block's bottom (Best.top - 210) and outside the central 520 px.
- The creatures sit behind all UI (they are in the `Life` layer under `%Safe` and the buttons), above the reefs. They take no input.
- They follow the equipped creature set exactly as today: `UiRoot.show_menu` calls `refresh_skin()` on every opening; a change of the set while Home is hidden shows on the next opening.

## 4. Profile card (display only)

520 x 120, opaque plate `home_profile_card`. Contents: avatar disc of 104 px at card.left + 8 (vertically centred), level badge `badge_level` 56 x 56 over the avatar's lower right (inside the card), name label at card.left + 128, top + 14, bar at card.left + 128 to card.right - 24, top + 66, 40 px tall.

| Part | Rule |
| --- | --- |
| Avatar | the **clownfish of the equipped creature set** (`Base` and eyes of chain size 4, no bubble), redrawn in `refresh_skin()` |
| Name | the text "Player", 44 px. No pencil, no edit, no save key |
| Level (badge) | `ProgressStore.unlocked`, clamped to 1 .. `level_count()`: the highest unlocked climb level, as a number (1 .. 40 with the M5 data) |
| Bar | the stars earned in the **tier of that level**, out of 3 x `levels_per_tier`. Tier = (level - 1) / `levels_per_tier` + 1, level ids `"tier-n"`; stars = the set bits of `stars_mask(id)` over the tier's levels (`STAR_CLEAR`, `STAR_NO_POWER_UPS`, `STAR_CALM_WATER`). Text "n / 15" (30 px), fill = n / 15 |
| New player | `unlocked` 1, no stars: badge "1", bar "0 / 15", empty fill |
| Finished climb | `unlocked` 40: badge "40", bar = tier 8: "15 / 15" if every star there is earned, else the real count. No "MAX", no extra text |
| Never | no new save key, no XP, no player name input, no tap action, not in the focus chain, `mouse_filter` ignore |

All numbers come from the balance data (`level_tiers`, `levels_per_tier`) and `level_count()`; no literal 15 or 40. Refreshed on every opening and after every screen that can change progress closes (same moments as `_refresh_star_total`).

## 5. Coins

- The pill (400 x 96, opaque plate `home_coin_pill`) holds the coin icon (64 px), the balance and the "+" (`icon_plus`, a green disc of 84 px at the right end of the pill). Number: `UiFormat.score(balance)` ("2 450"), 52 px, shrinking in steps of 2 to 36 so that "9 999 999" (today's cap is 99 999, the pill is built for 9 999 999) stays inside the pill. It is `CoinPill` (`show_balance`, `count_to`) with the new size, not a second component. The pill shows the live balance, never a stale one.
- **After an abandoned game** (Home with the fade): the pill shows the balance from before the game while the menu fades in, and when the entry starts it counts up to the new balance over `COIN_RETURN_COUNT_S` = **0.6 s** (the call `count_coins_to` that `UiRoot` already makes; it ends exactly on the new balance). On launch it shows the saved balance at once, no count.
- **After any screen opened from Home closes** (Shop, Aquarium, Skins, Levels, Ocean Book, Ranking, Settings) the pill shows the current balance at once, no count. A purchase in the Shop counts only inside the Shop.
- **"+"** emits the existing `shop_pressed`; `UiRoot` answers only while `menu_accepts_input()`. So it obeys the menu lock like Shop, Levels and Play: pressed during the cross-fade, the entry, or while another screen is open, it does nothing and is not queued. It opens the Shop with origin MENU; Back returns to Home. Its hit area is the 120 x 120 of 2.1, `focus_mode` click only (not in the focus chain, like the Ranking button: the Shop is in the row).
- The rest of the pill (icon, number) is display only and ignores touches.

## 6. Best Score, Play, Levels, row of five

### 6.1 Type and colour

Font: Baloo 2 ExtraBold (the theme; SOU-269, Board 2026-12-24, was Fredoka bold). All text sizes are base px. Navy = `NAVY` #2B2D42. The sizes below are the Fredoka spec; the tokens (`scripts/ui/ui_tokens.gd`) carry about 1.08x of them for Baloo 2, which looks smaller at one size (Play 120, Levels 70, the Best number 82, BEST SCORE 38, the coin number 56, the star total 48, the row labels from 36; minimums unchanged).

| Text | Size | Colour on plate | Contrast (>= 4.5 required) | Longest content to hold |
| --- | --- | --- | --- | --- |
| Profile name | 44, outline 6 navy | white on `DEEP_OCEAN_DARK` #0A2E70 plate | 12.8 | "Player" |
| Level numeral | 40 (shrinks to 28 for 3 digits) | navy on the gold star | 8.5 | "40" |
| Bar text | 30, outline 5 navy | white (outline carries it over gold and track) | outline | "15 / 15" |
| Coin number | 52 (min 36) | white on #0A2E70 | 12.8 | "9 999 999" |
| BEST SCORE caption | 36 | navy on `CREAM` #FFF3D6 | 12.2 | "BEST SCORE" |
| Best number | 76 (min 44) | navy on cream | 12.2 | "999 999 999" (`UiFormat.score`, never the short form) |
| **Play** | **112**, play icon 96 | navy on `GOLD` #FFC531 | 8.5 | "Play" |
| Levels label | 64 | navy on cream | 12.2 | "Levels" |
| Levels star total | 44 | navy on `CREAM_SHADE` #F1DDB0 pill | 10.1 | "120 / 120" (`n / 3 x level_count()`) |
| Row label | 32, one size for all five, shrinking in steps of 2 to 26 until "Settings" fits | navy on the tile's cream label plate | 12.2 | "Settings" |
| Badge "!" | art | white on `BADGE_RED` #D62839 (new token) | 5.0 | "!" |

No text on Home is smaller than 26. Row labels are the short ones: "Shop", "Book", "Tank", "Skins", "Settings" ("Ocean Book" and "Aquarium" never fit 168 px; the fitting code for them goes).

### 6.2 Best Score

Panel `home_panel_best` 600 x 160 (2.1), display only (no states). Top row: `icon_crown` 40 px and "BEST SCORE" (36). Under it the number (76). `laurel` 64 x 96 on each side (the right one mirrored), 28 px from the panel's edge. Shows 0 when the best is 0, the full number, from storage on every opening (m1-design.md 10). The panel enters with the Ranking button as one group.

### 6.3 Play

880 x 240, `home_play`, the only gold control, the biggest by area (211 200 px2 against 133 760 for Levels and 29 568 for a tile).

| State | Look |
| --- | --- |
| Normal | gold art, label navy 112, soft shadow 8 px down, idle breathing (part 7) |
| Pressed | scale 0.95 in 0.06 s (`UiMotion.PRESS_SCALE`, `PRESS_TIME`), art darkened to 88 % brightness, shadow 2 px; breathing stops while it is down and resumes when it is up |
| Focus | the theme focus outline (6 px white ring), shown whenever Play has focus; Play is the default focus as today |
| Locked | during the entry and the transitions the press is ignored, as today (`menu_accepts_input()`) |

### 6.4 Levels and the row of five

| Control | Size | Content | Pressed | Focus |
| --- | --- | --- | --- | --- |
| Levels | 880 x 152, `home_panel_levels` | icon (the existing Levels art, 100 px) left, label "Levels" (64), the star pill (star 52 + "n / 120", 44) right, `icon_chevron` 56 px at the right end | scale 0.95 in 0.06 s, 90 % brightness | gold 6 px ring with a 3 px navy outer line |
| Tile (x5) | 168 x 176, `home_nav_tile` | icon 80 px (`icon_shop`, `icon_book`, `icon_tank`, `icon_skins`, `icon_settings`) above a label on a cream plate | the same | the same |

Order in the row: Shop, Book, Tank, Skins, Settings. Signals unchanged (`shop_pressed`, `book_pressed`, `aquarium_pressed`, `skins_pressed`, `settings_pressed`, `levels_pressed`). The Levels total keeps `set_star_total` and its "n / 120" rule (m5-design.md 7.2, 7.4: not changed).

### 6.5 Red "!" badges

`badge_alert` 48 x 48, centre 12 px inside the owning button's top right corner (so it reaches 12 px outside the right and top edges, inside the 28 px / 32 px gaps), touch-ignoring, a gentle pulse (part 7). Driven by the **same setters with the same conditions as today's gold dots**; only the look changes.

| Badge on | Setter | Condition (unchanged) |
| --- | --- | --- |
| Levels | `set_daily_dot` | `store.has_new_events()` or `Daily.dot_visible(book, store, today)`: an open Events tab not yet opened, or today's daily challenge not cleared |
| Book | `set_book_new` | `ProgressStore.has_unseen()`: an unlocked entry not opened |
| Tank | `set_aquarium_new` | `Aquarium.has_unseen_trophy()`: an earned trophy not yet seen |
| Skins | `set_skins_new` | `Skins.has_unseen_earned()`: an earned skin not yet seen; a skin becoming affordable never lights it |
| Shop, Settings, Play | none | m4-design.md 6.7 says the Shop gets a gold dot while the daily chest is drawn; today's code has none, and Phase 1 does not add one |

## 7. Motion

Periods and amplitudes are tokens in `UiMotion` / `UiTokens`, not in the data file.

| Motion | Rule |
| --- | --- |
| **Entry** | Five steps, as today: **0.25 s each, 0.06 s apart, 0.49 s in all**, each group rises 24 px into place while fading from 0 to 1, ease-out cubic. Groups in order: (1) top bar and logo block; (2) creatures and Best panel with the Ranking button; (3) **Play**; (4) Levels; (5) the row. The creatures only fade (they move on their own, they do not rise). Locks unchanged: launch 0.49 s, Home 0.2 s + 0.49 s = 0.69 s. The "+", the Ranking button and every other control ignore input until the entry ends |
| Play idle | scale 1.00 to 1.04 and back, 1.6 s a loop, sine in-out (unchanged); starts when the entry ends; stops while pressed, when the menu closes |
| Play pressed | 6.3 |
| Logo float | the logo block's art (not the node the entry moves) moves +/- 8 px vertically, 4.0 s a loop, sine in-out; starts when the entry ends |
| Creature bob | each creature +/- 10 px (was 14), period in s: shark 3.4, crab 2.6, puffer 2.9, octopus 3.1, whale 3.8, phase 1.0 x index; tilt +/- 0.04 rad at 1.3 rad/s. Computed in `_process`, no tweens |
| Bubbles | at most **14** circles, radius 8 to 26, speed 40 to 110 px/s, side sway +/- 16 px, fixed seed 122, alpha as today (the one layer that redraws per frame) |
| Rays | `home_rays` drifts +/- 24 px sideways, 9 s a loop, and its alpha moves between 0.55 and 0.80 over 6 s; two looping tweens on one node, no redraw |
| Badges | scale 1.00 to 1.10 and back, 2.0 s, one tween each, only while visible |
| Coin count | 0.6 s up after an abandoned game (part 5) |
| Menu to game, Home to menu | the 0.2 s cross-fade, unchanged |

**While Home is hidden** (`close()`, `visible` false, the game running, or not in the tree): the entry tween, the Play breath, the logo float, the rays, the badge pulses and the coin count are killed or paused; `MenuOceanLife` and the menu's `_process` are off; no timer, no sound, no redraw. They start again when Home opens (the ambient ones on the entry's end; when Home is only uncovered after Settings, Shop and the like, nothing is replayed). Home runs no game logic, as before.

**Reduce Motion:** today's menu does not read it and Phase 1 keeps that (headless runs report it on, so a test that depended on it would never see the motion). A later Task may add it to all screens; it is not decided here.

## 8. Focus order and input

- Focus order, top to bottom, wrapping: **Play, Levels, Shop, Book, Tank, Skins, Settings**. Play is the default focus (it was Levels, Play, ... because Levels was above Play).
- Not in the chain, focus on click only: the "+" and the Ranking button. The profile card, badges and decoration have no focus.
- Android Back on Home, the lock, the signals and what Home runs are unchanged (m1-design.md 10).

## 9. Old rules replaced

A one-line pointer to this part sits at each of these rules in m1 to m4 and m6 (m5 does not change).

| Document | Section | Old value | New value |
| --- | --- | --- | --- |
| m1-design.md | 10 Main menu, "What it shows" and "Button order" | logo in the upper third; Best; reserved empty slot; Play centre about 70 % of H; Settings below Play (centre 12 % of H lower); order Play, Settings | the stack of 2.1; Play centre 67 to 78 % of H (bottom-anchored); no reserved slot; order of part 8 |
| m1-design.md | 10 Main menu, Play: size and place | at least 2/3 of the width, at least 200 px tall, at least 8 % of H above the bottom edge plus inset | 880 x 240; its bottom is at least 452 px (23 % of 1920) above the bottom edge |
| m1-design.md | 10 "What is behind it" | the same ocean background as the game | Home's own backdrop (2.5); the game keeps `OceanBackground`; the rest of the rule (no pool, no pieces, no physics, a tap on the background does nothing) stays |
| m1-design.md | 11 Menu entry | title, best score, Play, Settings (since m3: five steps) | five groups of part 7; the 0.25 s, 0.06 s, 24 px and 0.49 s values do not change |
| m2-design.md | 2.4 Where the balance is shown: Main menu | **No** (Board 2026-12-06) | **Yes**: the pill of part 5, live, with the "+" (Board 2026-12-17) |
| m2-design.md | 8.1 Main menu | "No coin balance on the menu"; Levels centre 56 %; Play 220 px at 70 %; row centre 82 %; reserved chest band; focus Play, Shop, Book, Settings | 2.1 to 2.3; the pill is back; no chest band; focus of part 8 |
| m3-design.md | 7.1 Main menu | Levels above Play, 952 x 170 to 190, centre 56 %, at least 48 px above Play, "small" star total, entry Best then Levels then Play, focus Levels first | Levels **below** Play, 880 x 152, 32 px under Play, star total 44 px in a pill, entry Best, Play, Levels, focus Play first |
| m4-design.md | 3.2 Menu row | centre 82 % of H, 140 px tall, gold dot on the Aquarium button | the row hangs from S_bot, 176 px tall, label "Tank" only, red "!" badge (6.5) |
| m4-design.md | 5.4 Leaderboard button | 136 px, right edge at 1020 of 1080, beside a 440-wide Best panel | same 136 px and same centre rule; right edge = cx + 480; Best panel 600 to 656 wide; the new art `ranking_button` |
| m6-design.md | 3.2 Row of five | 168 x 140, gap 28, centre 82 % of H, labels one step smaller if needed, gold dot on Skins | 168 x 176, gap 28, row hangs from S_bot, label 32 shrinking to 26, red "!" badge |
| m2, m3, m4, m6 | the "gold dot" on Book, Levels, Aquarium, Skins | gold dot, 40 px | red "!" badge, 48 px, the same conditions (6.5) |
| style-sheet.md | 18.1 Main menu (art owner updates it; not in this Task) | the old logo, Best badge, Play and Settings values | superseded by this document |

### Code values and tests that change with them

Tokens in `ui_tokens.gd`: retired `MENU_PLAY_CENTER` (0.70), `MENU_SETTINGS_DROP`, `MENU_CHEST_BAND`, `MENU_CHEST_GAP`, `MENU_SETTINGS_HEIGHT`, `LEVELS_BUTTON_CENTER` (0.56), `LEVELS_BEST_GAP`, `LOGO_WIDTH` and `LOGO_HEIGHT` for the menu, `COIN_PILL_MAX` for the menu; changed `MENU_PLAY_HEIGHT` 220 to 240, `MENU_ROW5_BUTTON` 168 x 140 to 168 x 176, `LEVELS_BUTTON_HEIGHT` 180 to 152, `MENU_ROW_FONT` 40 to 34 (the shared fitting starts two below it, at 32, and stops at `MENU_ROW_FONT_MIN` 26), `MENU_BOB_PX` 14 to 10, `NEW_DOT` 40 to 48 (badge); new `BADGE_RED` and the numbers of 2.1. `UiMotion` is not changed (four-group constants `MENU_ELEMENT_COUNT`, `MENU_ENTRY_TOTAL_S` 0.43 stay; the menu's own total stays 0.49). Grep `tests/` for each token and for "0.56", "0.70", "0.82", "48" (the old Levels gap) before the edit.

| Test file | Lines (on main `9ffbdae`) | Old assertion | New assertion |
| --- | --- | --- | --- |
| `test_shop_and_menu_m2.gd` | 100, 101 | the menu has no `CoinPill`, no `coin_pill()` / `coin_text()` | exactly one `CoinPill` on the menu; `coin_pill()` and `coin_text()` exist |
| same | 124, 125 | tile at least 136 tall, about 168 wide | at least 176 tall (H4: at least 120), about 168 wide (unchanged) |
| same | 129, 130 | row centre at 82 % of H +/- 2 | row top = S_bot - 176 (2.1) |
| same | 131 | Play centre at 70 % +/- 3 | Play top = S_bot - 636 (2.1); centre 67 to 78 % of H by 2.3 (the test accepts 67 to 79 as its tolerance) |
| same | 134 | Play at least 200 tall and 2/3 wide | unchanged value still true (880 x 240); keep |
| same | 149 to 184 (`test_menu_buttons_are_the_four_in_focus_order...`) | `buttons()` names; 8 visible buttons; `focus_order()[0]` is "Levels"; `%ChestBand` stays empty | 9 visible buttons (adds the "+"); `focus_order()` is Play, Levels, Shop, Book, Tank, Skins, Settings; no `%ChestBand` (the node and the check go) |
| same | 238 to 247 (`test_the_menu_shows_no_coin_balance...`) | no coin pill at launch or after a game | the pill shows the balance at launch; after a game it counts to the new one (H15); the test is rewritten, not deleted |
| `test_menu_row_safe_area.gd` | 18, 94 to 96, 91 to 92 | insets (0,0), (100,50), (160,96); tile 136 to 148 tall; at 2400 and 2640 only | add (120,60); add 1080 x 1920 and 1440 x 1920; tile 176; keep the 56 px gap above the gesture bar and the 168 width |
| `test_menu_flow.gd` | 202 (`%Fill`) | a tap in `%Fill` starts nothing | unchanged: keep the unique name `%Fill` for the creature zone |
| `test_skins_screen.gd` | 151 | entry is five steps, 0.49 s | unchanged |
| `test_leaderboard_ui.gd` and others that read `leaderboard_rect()`, `best_badge_rect()`, `%BestLabel`, `Safe/Layout/BestCenter`, `%Ribbon` | grep | rectangles at 1080 | keep the names or move the tests with them; the Ranking rectangle is the same at 1080 and uses cx on the tablet |

A test is never deleted only to pass; each changes with the rule it checks.

## 10. Acceptance criteria

"Sizes" means the 8 combinations of 2.3 (the four sizes, each with T/B 0/0 and 120/60; the tablet rows equal the 1080 x 1920 rows). Rectangles are `get_global_rect()` after the entry and the layout have settled.

**Layout**
- **H1** At every size the rectangles of 2.1 and 2.3 hold (+/- 2 px): Play, Levels, row, Best, top bar, logo block, zone, `g_top`.
- **H2** No two element rectangles of 2.6 intersect, at every size, with the Ranking button shown and hidden, a best of 999 999 999 and a balance of 9 999 999.
- **H3** Top bar top >= T + 24; every row tile's bottom <= H - B - 56 + 0.5; every element lies inside the viewport.
- **H4** Every control is at least 120 px in both directions: Play, Levels, the five tiles, the "+" hit area, the Ranking button. No other control's rectangle meets the "+" hit area.
- **H5** At 1440 x 1920 every element lies in [cx - 500, cx + 500], Play and Levels are 880 wide, the row is 952 wide, and every rectangle equals the 1080 x 1920 one shifted by 180 px.
- **H6** Best to Play 32, Play to Levels 32, Levels to row 36 (+/- 1), Play above Levels, at every size. Gaps and sizes of the bottom stack are identical at all sizes.
- **H7** Tall and short rule (2.2): `g_top`, zone and logo scale match the table of 2.3 at 1080 x 1920 with T/B 120/60 (logo scale 0.942, whale scale >= 0.75) and at 2400 and 2640 (`g_top` <= 160).
- **H8** Play is the control with the largest area, the only gold one, and the tallest (Play 211 200 px2, Levels 133 760, a tile 29 568).

**Creatures**
- **H9** Five creatures of chain sizes 9, 3 (left), 5, 7 (right) and 10 (centre) are visible; their grown boxes (3) do not meet any element of 2.6 other than the logo block, nor the central 520 px of the logo block (cx - 260 to cx + 260, full block height), each other or the screen edge, at every size, at 12 points in time over one bob period. Meeting the logo block outside its central 520 px is allowed (2.6).
- **H10** Equipping the other creature set and reopening Home changes the textures of all five creatures and of the avatar to that set's.
- **H11** `BubbleBack` and `BubbleFront` are hidden on the five creatures and the avatar; `Base` is visible. A screenshot shows each body at its box size +/- 15 %.

**Profile card and coins**
- **H12** Profile card: new player shows level "1" and "0 / 15"; `unlocked` 17 with 7 stars set in tier 4 and 5 stars in tier 3 shows "17" and "7 / 15"; `unlocked` 40 with 15 stars in tier 8 shows "40" and "15 / 15" with a full bar; `unlocked` 99 clamps to 40.
- **H13** The card has no pencil or edit control, no save key was added, `mouse_filter` is ignore, it is not in the focus chain. 15 and 40 come from the balance (changing `levels_per_tier` in a test copy changes the text).
- **H14** The pill text is `UiFormat.score(n)` for 0, 1 240, 99 999 and 9 999 999; the number rectangle lies inside the pill; its font is at least 36.
- **H15** After a game abandoned with Home with +N coins: the pill shows the old balance during the cross-fade, `is_counting()` is true during the entry, it ends on the new balance after 0.6 s (+/- one frame).
- **H16** "+" after the entry opens the Shop (`shop_open()`); pressed during the cross-fade, the entry, or under another screen it opens nothing and is not queued. Back from the Shop returns to Home with the pill at the new balance.
- **H17** After a purchase in the Aquarium or the Skins screen and Back, the pill shows the current balance.

**Best, Play, Levels, row**
- **H18** The Best panel shows `UiFormat.score(best)` for 0, 581 and 999 999 999; the number lies inside the panel; the panel is at most 656 wide and centred on cx +/- 1; with the Ranking button shown its gap to the panel is at least 16; the number font is at least 44.
- **H19** Ranking button: 136 px, right edge cx + 480, centred on the panel, same signal and same visibility rule as today, focus on click only, not in the focus chain.
- **H20** Text sizes equal the table of 6.1 and none is under 26; the five row labels share one font size; "Settings" fits its tile's label room; "Levels" and "120 / 120" fit inside the Levels button without touching each other or the chevron.
- **H21** Every text and plate colour pair of 6.1 computes to a contrast of at least 4.5 : 1 from the token values (a test over `UiTokens`).
- **H22** Pressed: Play, Levels and each tile scale to 0.95 within 0.06 s on `button_down`; Play stops breathing while down. Focus: each of the seven buttons has a non-empty focus style in the theme.
- **H23** Badges: Levels, Book, Tank and Skins each show a badge exactly when their setter gets true and the condition of 6.5 holds; there is none on Shop and Settings; each is 48 x 48, ignores touches, reaches no more than 12 px outside its button and meets no other element.

**Motion and cost**
- **H24** The entry has five groups in the order of part 7, totals 0.49 s, and Home responds 0.69 s after Home was pressed and 0.49 s after launch; the "+" and the Ranking button are locked until then.
- **H25** The constants of part 7 are the ones in code: breath 1.00 to 1.04 in 1.6 s; logo float 8 px and 4.0 s; creature bob at most 10 px and tilt at most 0.04 rad over 5 s of frames; at most 14 bubbles; rays 24 px and alpha 0.55 to 0.80.
- **H26** After `close()` no looping tween of Home is valid (`is_breathing()` false, float, rays and badge pulses stopped) and `MenuOceanLife` and the menu are not processing; after `open()` the ambient motion runs again. Returning from Settings plays no entry.
- **H27** Budget (2.5): at most 2 non-base layers cover 40 % or more of the viewport with alpha; no static layer has a script with `_draw`; the sum of `w x h x 4` over the textures only Home uses is at most 32 MB (the creature set is shared with the game and does not count; part 0.7); no texture is above 2048 px; Home has no `OceanBackground` node.

**Flow and scope**
- **H28** Focus order is Play, Levels, Shop, Book, Tank, Skins, Settings, wrapping both ways; Play has the focus on opening; the "+" and the Ranking button are not in the chain.
- **H29** Nothing of a game runs on Home (m1-design.md 10 tests stay green: no piece, no timer, no tide, no log line); a tap in the creature zone does nothing.
- **H30** The change touches no gameplay, no save format, no `project.godot` and no other screen: `git diff` shows none of `scripts/game/**`, `scripts/common/**` save code, `data/**`; the existing suite passes with only the test changes of part 9.
- **H31** Screenshots at 1080 x 1920, 1080 x 2400, 1080 x 2640, 1440 x 1920 (each with and without insets), plus one with the other creature set, all four badges on, a best of 999 999 999 and a balance of 9 999 999, are attached to the PR.

## 11. Depends on the art Task, and not verified

- Boxes are 720 x 520 (logo block), 520 x 120, 400 x 96, 600 x 160, 880 x 240, 880 x 152, 168 x 176, 48 x 48, 136 x 136, 420 x 80. If an exported file has another aspect it is fitted into its box; only a different box needs a change here. If the ribbon text is not in `home_logo`, the ribbon is the `TitleBanner` node (kind 1, 640 x 130) inside the bottom of the logo block's box.
- The no-bubble body-size factor of 3 can only be fixed on the real art.
- `splash_front` is placed by its box; whether it covers too much of the whale depends on the art.
- The 32 MB texture budget and the 40 % layer rule are this document's numbers, not measured on any file yet.
- Nothing here was run: no build, no test, no screenshot. The values come from the code of main `9ffbdae` and the m1 to m6 documents.
