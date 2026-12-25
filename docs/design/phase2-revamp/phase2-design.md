# Phase 2 revamp: My Aquarium and Ocean Book, layout and behaviour spec

Task SOU-229 (Board request 2026-12-17). Builds on `README.md`: its section 1 is the Board's list, its section 4 is decided and **not** reopened here. The look is Home's: `../home-revamp/concept.webp` and `art_src/review/SOU-home/home_mock_1080x1920.png`. Before: `before_aquarium.png`, `before_book_list.png`, `before_book_page.png`.

Art file names are the ones of the art Task (`assets/ui/art/phase2/`, part 8). Sizes are **boxes the art is fitted into** (aspect kept, centred) unless the row says nine-patch; the box here wins over the file's pixel size. Part 9 lists what was not verified.

Kept exactly as they are (README 5): buying, placing, moving, putting away, the one-tap rules of m4 2.6, Android Back, focus order, every sound cue, every save moment, the 16-item limit, the fact and hint texts, swipe and arrows, `DragScroll` on the strip and the list.

## 1. Symbols

Base px, after `canvas_items` / `expand` (1080 wide on phones, 1440 x 1920 on the tablet). The same symbols as `home-design.md` 1.

| Symbol | Meaning |
| --- | --- |
| W, H, cx | viewport width, height, W / 2; sizes 1080x1920, 1080x2400, 1080x2640, 1440x1920 |
| T, B | safe-area insets top and bottom (0 / 0, or 120 / 60 in the checks) |
| S_top | T + 24 |
| S_bot | H - B - 56 |
| "Sizes" | the 8 combinations: four sizes, each with T/B 0/0 and 120/60 (the tablet rows equal the 1080 x 1920 rows, shifted by cx - 540 = +180) |

## 2. My Aquarium: layout

### 2.1 Elements, top to bottom

| # | Element | Size | Place |
| --- | --- | --- | --- |
| 1 | Title ribbon `title_ribbon`, text "My Aquarium" | 560 x 120 box (the art keeps its aspect inside it, left-aligned) | left = cx - 500, top = S_top |
| 2 | Coin pill (Home's `home_coin_pill` plate, the `CoinPill` behaviour: `show_balance`, `count_to` 0.3 s on a purchase; **no "+"**) | 400 x 96 | right = cx + 500, centred on y = S_top + 60 |
| 3 | **Tank** | 952 x (H - T - B - 844) | left = cx - 476, top = S_top + 144, bottom = S_bot - 620 |
| 4 | Tabs: 6 of 136 x 136, 20 apart = 916 | 916 x 136 | centred on cx, top = S_bot - 596 |
| 5 | Card strip: cards 232 x 280, 24 apart, scrolling sideways | 952 x 280 | left = cx - 476, top = S_bot - 440 |
| 6 | Bottom bar: Back 952 x 136; or Put away (left) and Done (right), 464 x 136 each, 24 apart | 952 x 136 | left = cx - 476, top = S_bot - 136 |

Fixed gaps: top bar to tank 24, tank to tabs 24, tabs to strip 20, strip to bar 24, bar to S_bot 0. The bottom stack (tabs top to bar bottom, **596 px**) hangs from S_bot as on Home; every extra pixel of height goes to the tank, which is the largest element at every size. The tank is clipped to a rounded rectangle of radius 48 (the inner radius of the frame), so no backdrop shows outside the glass.

### 2.2 Computed values (the checks use these, +/- 2 px)

| Screen | T / B | Top bar | Tank top to bottom (height, water) | Tabs | Strip | Bar |
| --- | --- | --- | --- | --- | --- | --- |
| 1080 x 1920 and 1440 x 1920 | 0 / 0 | 24 to 144 | 168 to 1244 (1076, 929) | 1268 to 1404 | 1424 to 1704 | 1728 to 1864 |
| same | 120 / 60 | 144 to 264 | 288 to 1184 (896, 749) | 1208 to 1344 | 1364 to 1644 | 1668 to 1804 |
| 1080 x 2400 | 0 / 0 | 24 to 144 | 168 to 1724 (1556, 1409) | 1748 to 1884 | 1904 to 2184 | 2208 to 2344 |
| same | 120 / 60 | 144 to 264 | 288 to 1664 (1376, 1229) | 1688 to 1824 | 1844 to 2124 | 2148 to 2284 |
| 1080 x 2640 | 0 / 0 | 24 to 144 | 168 to 1964 (1796, 1649) | 1988 to 2124 | 2144 to 2424 | 2448 to 2584 |
| same | 120 / 60 | 144 to 264 | 288 to 1904 (1616, 1469) | 1928 to 2064 | 2084 to 2364 | 2388 to 2524 |

"Water" is the tank height minus the 147 px sand band (2.3). x ranges are the 1080 ones shifted by cx - 540 on the tablet; nothing grows with the width (`home-design.md` 2.4).

### 2.3 Tank depth, back to front

| Layer | What | Rule |
| --- | --- | --- |
| 1 | `tank_back_<id>` (blue_lagoon, sunset_reef, deep_blue, kelp_forest) | 952 x 1800 box anchored to the tank's **bottom**, cropped at the top on a shorter tank (never stretched). Its bottom 147 px is the sand band (`AQUA_SAND_PX`, unchanged). Cross-fade 0.3 s on a change, as today |
| 2 | `tank_light` | 952 x 600 box at the tank's top, alpha; the only moving decoration (part 6) |
| 3 | Residents | part 3; behind everything the player can place or touch |
| 4 | `tank_front_left`, `tank_front_right` | 260 x 420 boxes, bottom corners of the glass, 16 px in from the inner edge; alpha; `mouse_filter` ignore. In front of the fish (a fish passes behind the plants), **behind every placed item** |
| 5 | Items: water decor, floor decor, trophies in `draw_order()` as today; the landing mark (4.2) just under the selected item; the held item on top | the only touchable layer |
| 6 | Effects (bubbles, pop) | as today |
| 7 | `tank_frame2` | nine-patch (margins 64) over the whole tank rect; replaces `assets/aquarium/frame/tank_frame.png` |

Nothing in front of layer 5 covers a placed item: the frame's transparent middle, the effects and nothing else. The front plants may overlap decor only from behind. Touches: layer 5 and the residents (tap only), as today; layers 1, 2, 4, 7 ignore the mouse.

## 3. Residents: lane, start, direction, speed, scale

Eleven swimmers at most, one per unlocked Ocean Book entry, no bubble (`BubbleBack` and `BubbleFront` hidden as on Home, `Base` and the eyes kept), in the equipped set (m6 7.4). Every set is a recolour of Classic with the same alpha mask (m6 4.2 C1), so the body boxes below hold for every set. No random number; a function of the size and `data/balance.json` only.

### 3.1 The body box

The **visible body** of a creature is the opaque rectangle of its `base` texture (`MenuOceanLife.opaque_rect`, as Home uses it), scaled by `radius_px / 200`. Resident radius: `radius_px = radius_units(size) x 952 / 100 x aquarium_resident_scales[size - 1]`. The lane holds the **body's centre**, not the texture's centre (the view is offset as Home's `_place` does). Measured on the Classic art (canvas 512, bubble diameter 400; +/- 5 % by eye, the test reads the real rectangles):

| Size | Creature | Group, scale | Body / bubble (w, h) | Body box px (w x h) | Row |
| --- | --- | --- | --- | --- | --- |
| 1 | Plankton | Small 0.75 | 0.76, 0.91 | 49 x 59 | R1 |
| 2 | Shrimp | Small 0.75 | 0.64, 0.90 | 53 x 75 | R2 |
| 3 | Crab | Small 0.75 | 0.85, 0.74 | 90 x 78 | R1 |
| 4 | Clownfish | Small 0.75 | 0.83, 0.66 | 110 x 88 | R2 |
| 5 | Puffer | Medium 0.60 | 0.86, 0.86 | 113 x 113 | R3 |
| 6 | Turtle | Medium 0.60 | 0.89, 0.76 | 140 x 120 | R3 |
| 7 | Octopus | Medium 0.60 | 0.81, 0.84 | 150 x 155 | R4 |
| 8 | Dolphin | Big 0.52 | 0.91, 0.66 | 169 x 123 | R4 |
| 9 | Shark | Big 0.52 | 0.86, 0.88 | 183 x 187 | R5 |
| 10 | Whale | Giant 0.46 | 0.89, 0.89 | 189 x 189 | R5 |
| 11 | Blue whale | Giant 0.46 | 0.91, 0.48 | 219 x 116 | R6 |

Eleven bodies at one scale of 0.6 do not fit the shortest water (749 px): the giants' body heights alone (shark 216, whale 218, blue whale 134 at 0.6) with the medium ones sum past the height once the overlap rule of 3.3 is applied, so the scale is per group: Small 0.75 (the plankton grows from 39 to 49 px wide), Medium 0.60, Big 0.52, Giant 0.46. The bubble diameters stay non-decreasing with the size (64, 83, 106, 133, 131, 158, 185, 186, 213, 213, 241 px; the two equal pairs differ by under 2 px), so the ladder still reads.

### 3.2 The table (index = size - 1 in `data/balance.json`)

| Key | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `aquarium_resident_scales` | 0.75 | 0.75 | 0.75 | 0.75 | 0.6 | 0.6 | 0.6 | 0.52 | 0.52 | 0.46 | 0.46 |
| `aquarium_lanes` (body centre, share of the water height from its top) | 0.100 | 0.207 | 0.100 | 0.207 | 0.345 | 0.345 | 0.500 | 0.500 | 0.695 | 0.695 | 0.880 |
| `aquarium_start_x` (body centre, % of the tank width) | 20 | 45 | 70 | 90 | 15 | 62 | 40 | 85 | 20 | 62 | 41 |
| `aquarium_directions` (+1 right, -1 left) | 1 | -1 | 1 | -1 | 1 | 1 | -1 | -1 | 1 | 1 | -1 |
| `aquarium_swim_speeds` (% of the tank width per s) | 6 | 5.5 | 6 | 5.5 | 5 | 5 | 4.5 | 4.5 | 4 | 4 | 3 |

Blue whale `start_x` 41 (Board on SOU-231, 2026-12-17; was 87): at 87 the biggest prize of the game opened behind the orange front coral with its face covered. It must open clear of both front plants (2.3, 200 x 323 in the corners: their art covers tank x 23 to 215 and 740 to 931 of 952) and of the R5 bodies above it (Rule A). Measured on the real bodies, the only start that does both is 41 % (body x 286 to 494, between the shark's 281 and the whale's 497); the Board's "about 48" overlaps the whale at opening (x 353 to 561).

Six **rows**: R1 {1, 3}, R2 {2, 4}, R3 {5, 6}, R4 {7, 8}, R5 {9, 10}, R6 {11}. Every creature of a row shares its lane, its direction and its speed. Rows alternate direction. Bob: `aquarium_bob_amplitude` 2 (% of the water height) and `aquarium_bob_period_s` 4, phase size / 11, unchanged. `aquarium_wall_margin` = 1 (% of the tank width).

**Turn points are per row**, not per creature: low_r = (the widest body of the row) / 2 + `aquarium_wall_margin`, high_r = 100 % - low_r, in % of the tank width. A creature swims from its start toward its direction, turns at low_r / high_r over `TURN_S` 0.4 s with the eye shift, as today. The unfolded swim is `resident_state` as today with the row's span: two creatures of one row keep a constant distance on the unfolded line and meet only when the line folds (once per wall), head-on at twice the row's speed. With the Classic bodies: low_r = R1 5.7 %, R2 6.8 %, R3 8.4 %, R4 9.9 %, R5 10.9 %, R6 12.5 % (computed from the opaque rectangles at run time, never typed in).

### 3.3 Why it meets the Board's rules (the numbers)

Water heights per size: 2.2. Body heights above. Bob: 2 % of the water = 15 px at 749, 19 at 929, 33 at 1649; two sizes k apart in the chain bob out of phase by at most 2 x sin(k x pi / 11) x amplitude.

**Rule A: at opening no two bodies overlap** (all 11 unlocked, t = 0, worst water 749; the x positions do not depend on the height, the y gaps only grow with it). Body x ranges at t = 0 (px): plankton 166 to 215, crab 621 to 711; shrimp 402 to 455, clownfish 802 to 912; puffer 86 to 200, turtle 520 to 660; octopus 306 to 456, dolphin 725 to 894; shark 99 to 282, whale 496 to 685; blue whale 286 to 494 (start 41 %, measured on the real body, 208 wide). Creatures of one row never share x; creatures of adjacent rows have disjoint x ranges (the nearest: octopus 306 to shark 282, gap 24; with the real bodies shark 281 to blue whale 286, gap 5, and blue whale 494 to whale 497, gap 3); rows two apart have disjoint y ranges, bob included (R1 bottom 129 < R3 top 183; R2 216 < R4 282; R3 337 < R5 407; R4 467 < R6 579). So no intersection at t = 0, at every size. Reduce Motion shows exactly this picture.

**Rule B: no pair over 35 % of the smaller body for longer than 4 s.** Two kinds of pair:

- *Same row.* Same speed, same direction, same turn points: the pair's distance changes only when one has turned, and then they close at twice the row speed and cross completely once (overlap 100 % for an instant). The time over 35 % is (w_large + 0.3 x w_small) / (2 x speed): R1 (90 + 15) / 114.2 = **0.9 s**; R2 (110 + 16) / 104.7 = **1.2 s**; R3 (140 + 34) / 95.2 = **1.8 s**; R4 (169 + 45) / 85.7 = **2.5 s**; R5 (189 + 55) / 76.2 = **3.2 s** (3.5 s with bodies 10 % wider than measured). Each crossing happens twice per period (periods 29 to 50 s), so at most 8 crossings in 120 s per pair.
- *Adjacent rows.* Their speeds differ, so their x can drift slowly; the rule is met by the **y gap**: the vertical overlap of any two bodies of adjacent rows is at most 35 % of the smaller's height at every bob phase, so the area overlap can never pass 35 % whatever x does. Needed centre distances at 749 (the worst pair of each row pair, bob included) against the table's: R1/R2 75.5 needed, **80.1** given; R2/R3 98.5, **103.4**; R3/R4 110.6, **116.1**; R4/R5 140.4, **146.1**; R5/R6 127.1, **138.5**. Rows two apart never meet in y (Rule A).

**Rule C: whale and blue whale never over 35 %.** R5 and R6: whale 189 tall, blue whale 116; centre distance 138.5 at 749; vertical overlap = (189 + 116) / 2 - 138.5 + 8.5 (their bob is 1 step out of phase) = 22.5 px = 19 % of the blue whale: always under 35 %. At every taller water the gap is larger.

**Rule D: the fish fill the water.** Rows at 10 % and 88 % of the water height, so the gaps to the water's top and to the sand are **shares of the water height**, not fixed pixels: they grow with the water. Top gap (crab, 78 tall, bob down): 0.100 x H - 39 - 0.02 x H = 0.08 x H - 39, that is 21 px = 2.8 % at 749, 35 px = 3.8 % at 929, 93 px = 5.6 % at 1649. Sand gap (blue whale, 116 tall, bob up): 0.12 x H - 58 - 0.02 x H = 0.10 x H - 58, that is 17 px = 2.3 % at 749, 35 px = 3.8 % at 929, 107 px = 6.5 % at 1649. Both stay within 7 % of the water height at every size of 2.2 (P12). Every row sweeps from low_r to high_r: the small fish come within 5.7 % of each wall, the blue whale within 12.5 % (its own half width).

Longest run over 35 % in a 120 s, 0.1 s simulation, expected per size: 3.2 s (R5, size combos with water 749 and 929 alike, x does not depend on the height); whale/blue whale maximum 19 % at 749, less above. The margins of Rule B's row gaps are 4.6 to 11.4 px against bodies measured by eye to +/- 5 %; the test of part 7 (P9) runs the real rectangles. If a margin fails there, the fix is the giant scale (0.44) or the lane of that row, not the rule.

### 3.4 Draw order, taps, Reduce Motion

Larger sizes behind smaller (unchanged). A tap on a resident squashes it and blows `AQUA_BUBBLES_TAP` bubbles, cue `ui_tap` at 1.0 + size x 0.04 (unchanged); the hit circle is the body box's larger half side, at least 48 px. Reduce Motion: each stands at its start with no bob (unchanged).

## 4. Selection, drag, cards

### 4.1 Tabs

Six `tab_plate` nine-patch chips (136 x 136, margins 40) with the icon (80 px: `tab_plants`, `tab_coral`, `tab_shells`, `tab_fun`, `tab_backdrops`, `tab_trophies`) centred. The selected tab shows `tab_plate_on` (gold) and its icon at 1.0; the others show `tab_plate` (blue) with the icon at 0.85 scale: the state is told by the plate and the icon size, not by colour alone. Pressed 0.95 in 0.06 s. Focus: the theme's ring. Tooltip, memory of the tab and the first tab on opening: unchanged.

### 4.2 Selection, mark and drag

| State | Look |
| --- | --- |
| Selected | **one** gold outline on the item itself (today's `Outline`, 6 px); nothing else gains a ring. Residents have no ring at all (part 3). The landing mark `select_mark` (box 1.4 x the item's width by 0.25 x that, at least 120 x 30) lies on the sand under the item: a floor item or trophy at its base point; a water item straight below it on the sand line (y = sand top + 12), so the x it will keep is seen. Alpha 0.7, under the item in the Items layer, `mouse_filter` ignore |
| Held (drag) | as today 1.08 scale and 60 px above the finger, plus: the item is moved to the **front** of the Items layer while held, its shadow drops to 24 px at 0.5 alpha, the mark follows its x. On the drop: `draw_order()` is rebuilt, squash as today, the mark pulses 1.0 to 1.15 to 1.0 in 0.2 s (Reduce Motion: no pulse) |
| Slide (tap on empty water) | 0.2 s as today; the mark slides with it |
| Deselect | outline and mark gone; the same triggers as today (Done, Back, backdrop card, leaving) |

### 4.3 Cards (232 x 280)

Plate `card_plate` nine-patch (margins 48); `card_plate_selected` (gold ring) for the active backdrop; `card_plate_locked` (grey, hatched) for Can't afford and Locked trophy. Hierarchy, top to bottom:

1. **Picture** box 176 x 148, top 14, centred; the water disc behind water items stays. Backdrop pictures fill the box (cover, clipped, 12 px radius).
2. **Name** 34 px (min 24, one line) at y 170, 40 tall. *(2026-12-25, SOU-273: every card of a tab draws its names the same way. If all of a tab's names fit one line at 28 or more, they share the largest such size. Otherwise, as for Trophies ("Sandbar lighthouse" was cut at both ends) and Fun, they take up to two lines at 28 in a 72 px block ending at the state line, and that tab's picture box is 176 x 118.)*
3. **State line** at y 218, 48 tall, centred: icon 44 + text 40 px.

Overlays: the **count** "n/max" in a `book_chip` (nine-patch, 72 x 36, text 26 navy) at the picture box's bottom right (its right at card right - 14, bottom at y 162), only on decor with max > 1; the **in-tank** mark `state_in_tank` 36 x 36 at the picture box's top right (14 px in) while a copy is placed (replaces `in_tank_dot`); `seal_new` is not used here.

| State (m4 4.3) | Plate | State line | Told apart by |
| --- | --- | --- | --- |
| Buyable | `card_plate` | coin icon + price, navy | the coin |
| Can't afford | `card_plate_locked`, picture at 0.78 | coin + price in `COIN_SHORT` | the hatched plate |
| In storage / Trophy in storage | `card_plate` | `state_place` + "Place" | the place icon |
| All copies owned | `card_plate` | `state_owned` + "Owned" | the check |
| Tank full | as Buyable or In storage (the tank shakes on a tap) | unchanged | |
| Backdrop active | `card_plate_selected` | `state_in_tank` + "In use" | the gold ring and the icon |
| Backdrop owned | `card_plate` | `state_owned` + "Owned" | the check |
| Locked trophy | `card_plate_locked`, navy silhouette | `state_lock` + tier name; name "Tier n" | the lock and the silhouette |
| Trophy placed | `card_plate` | `state_in_tank` + "Placed" | the icon |

Pressed: 0.95 in 0.06 s; shake on a refused tap, 0.15 s, unchanged. Text sizes: name 34, price 44, count 26, state text 40; navy on cream (contrast 12.2), `COIN_SHORT` on cream (7.1).

### 4.4 Bottom bar

`HomeArtButton`-style nine-patch buttons (margins 60): Back on `button_back` / `button_back_pressed` (952 x 136, label 64); Put away on `button_back` (464 x 136, icon `put_away` 64 + "Put away" 56); Done on Home's `home_play` nine-patch (gold, 464 x 136, "Done" 64, the one gold control of the screen). Same signals, visibility rule, focus and Android Back as today.

## 5. Ocean Book

Both screens draw Home's water behind them: `home_backdrop_far` (cover), `home_rays` (drifting as on Home), `home_seabed` at the bottom (under the gesture bar, behind the bar); no `OceanBackground`, no reefs, no bubbles.

### 5.1 List

| # | Element | Size | Place |
| --- | --- | --- | --- |
| 1 | Title ribbon `title_ribbon` "Ocean Book" | 640 x 130 | centred, top = S_top |
| 2 | Header `book_header` (or `book_header_gold` at 11 / 11) | 952 x 120 | left = cx - 476, top = S_top + 146 |
| 3 | Grid: 3 columns of 296 x 296, gaps 32 (unchanged), scroll area | 952 x min(1280, S_bot - 160 - grid top) | left = cx - 476, top = S_top + 290 |
| 4 | Back `button_back` | 952 x 136 | left = cx - 476, top = S_bot - 136 |

Header: "n / 11" 52 px navy at x + 32, vertically centred; progress bar `book_bar_track` 520 x 36 right-aligned (right at x + 920), `book_bar_fill` the same box clipped to n / 11 of its width (0 at n = 0). **11 / 11:** `book_header_gold`, `icon_crown` 40 px before the number, the bar full, the shine of part 6. The number is the only data; no other text.

Grid room = H - T - B - 530: 1390 at 1920 (fits, 1280 tall), 1210 at 1920 with insets (scrolls 70 px; the `DragScroll` as today), 1870 at 2400, 2110 at 2640. The grid is top-aligned under the header; the spare water above the bar stays empty.

Cards 296 x 296: plate by group, `book_card_small` (sizes 1 to 4), `book_card_medium` (5 to 7), `book_card_big` (8, 9), `book_card_giant` (10, 11); locked: `book_card_locked` whatever the group. Inside: the group **chip** `book_chip` 112 x 36 at (12, 12) with the group's name 24 px navy ("Small", "Medium", "Big", "Giant"), shown locked or not (the colour is never the only cue); the picture (`BookPicture`, bubble kept as m2 4.2) centred in the box y 24 to 240, radius by group: Small 80, Medium 90, Big 100, Giant 108 (today 94 for all); the name 42 px (min 30) in the bottom 56 px; `seal_new` 64 x 64 at the top right (6 px in) while unlocked and not seen; locked: silhouette, "???", `state_lock` on the light plate at the picture's lower right as today.

| Card state | Plate | Picture | Name | Marks |
| --- | --- | --- | --- | --- |
| Locked | `book_card_locked` | silhouette | "???" | chip, lock |
| New (unlocked, not seen) | group plate | art | name | chip, `seal_new` |
| Seen | group plate | art | name | chip |

Pressed 0.95 in 0.06 s; focus ring unchanged; a tap opens the page (unchanged).

### 5.2 Page

| # | Element | Size | Place |
| --- | --- | --- | --- |
| 1 | Title ribbon `title_ribbon` with the creature's name ("???" locked) | 640 x 130 | centred, top = S_top |
| 2 | Panel `panel_cream` nine-patch (margins 60) | 1000 x P | centred, top = S_top + 146 |
| 3 | Stage `book_stage_<group>` | 760 x stage_h | centred, top = panel top + 24 |
| 4 | Size chip `book_chip` "Size n of 11" 36 px | 320 x 56 | centred, top = stage bottom + 16 |
| 5 | Note `book_note` (a speech-like note with its tail at the top centre; a fixed picture, not stretched) holding the fact, or the hint when locked, 42 px shrinking to 34, 2 lines at most, centred, 48 px side padding | 952 x 180 | centred, top = chip bottom + 16 |
| 6 | Three stat tiles `book_stat_tile` (nine-patch, margins 40), 296 x 150, 32 apart | 952 x 150 | left = cx - 476, top = note bottom + 24 |
| 7 | Nav row: `button_arrow` (mirrored for Prev) 136 x 136 left, Back `button_back` between (24 gaps, 608 wide), `button_arrow` right | 952 x 136 | left = cx - 476, top = S_bot - 136 |

P = S_bot - 160 - (S_top + 146) = H - T - B - 386, at least 1050 (the content at stage_h = 560). Extra E = P - 1050: stage_h = 560 + 0.6 x E, at most 700; the picture radius = 250 x stage_h / 560 (at most 312); the rest of E is panel room under the tiles. At 1920: P 1534 and 1354 (insets), stage 700 and 700 (E 484 and 304: 0.6 x 304 = 182 > 140, capped) ; at 2400: capped; at 2640: capped. So the stage is 700 tall at every size of the brief; 560 only when P = 1050 (H = 1436 + T + B, under the supported minimum).

Stat tiles, caption 30 px navy above the value 40 px navy, centred: **"First reached"** / "5 Dec 2026" (`date_text`); **"Made"** / "23 times" (`UiFormat.score(n)` + "time" / "times"); **"Reward"** / coin icon 40 + "+35" with `state_owned` 36 px before the coin when unlocked. Locked page: the stage shows the silhouette (unchanged), the note shows the hint (`BookEntries.hint`, unchanged text), First reached and Made show "---", Reward "+35" without the check at 0.85 alpha. Arrows, Back, swipe (`BOOK_SWIPE_MIN_PX` 120), the dimmed end arrows, `mark_seen`, the save on close: unchanged.

Text sizes and contrasts: ribbon title 52 white on the ribbon's purple (outline 6 navy); header number 52 navy on cream (12.2) or on gold (8.5); card name 42; chip 24 and 36 navy on the chip's cream (12.2); fact 42 to 34 navy on the note's cream; tile caption 30, value 40 navy on cream. Nothing under 24.

## 6. Motion

Tokens in `UiTokens` / `UiMotion`, not in the data file. At most 16 particles in any effect.

| Motion | Rule |
| --- | --- |
| **Page sparkle** (milestone 1) | when `show_page` marks the entry seen (`mark_seen` returned true: the first opening of that page, ever), 12 `sparkle` sprites (48 px box, scale 0.6 to 1.0) leave the stage's centre at 12 evenly spaced angles, travel 220 px in 0.7 s ease-out while fading 1 to 0; freed at the end. Input is never blocked; a swipe or an arrow during it changes the page and kills it |
| **Gold shine** (milestone 2) | when the list shows with 11 / 11, once per opening of the book (not again after a page): a white band 200 px wide at 0.35 alpha sweeps `book_header_gold` left to right over 0.8 s (clipped to the header), and 8 `sparkle` sprites appear at fixed points along the header (x = 60 + 120 x i, y alternating 30 and 90), scale 0 to 1 to 0 over 1.0 s, staggered 0.06 s. Everything is gone after 1.5 s; the header stays gold |
| Page change | the stage, chip, note and tiles slide 40 px from the side the page comes from (next: from the right) and fade 0 to 1 over 0.16 s, ease-out; a change during a change restarts it |
| Card press | 0.95 in 0.06 s (`PRESS_SCALE`, `PRESS_TIME`), both screens |
| Tank light | `tank_light` drifts +/- 16 px sideways over 7 s and its alpha moves 0.5 to 0.8 over 5 s, two looping tweens, no redraw |
| Rays | as Home (24 px, 9 s; alpha 0.55 to 0.80, 6 s) |
| Landing mark pulse | 4.2 |
| Pop, put away, slide, backdrop fade, shake, toast, coin count | unchanged (`AQUA_POP_S` 0.25, `AQUA_PUT_AWAY_S` 0.15, `AQUA_SLIDE_S` 0.2, `AQUA_BACKDROP_FADE_S` 0.3, 0.15 s shake, 0.3 s count) |

**While a screen is hidden** (`close()`, `visible` false, not in the tree): the sparkles, the shine, the page slide, the tank light, the rays and the mark pulse are killed; the tank's `_process` and the residents' blink are off (today's `is_visible_in_tree` guard); no timer, no sound, no redraw. The ambient ones start again on `open()`; the milestones replay only under their own rules above. Reduce Motion: no sparkle, no shine, no slide (a cut), no pulse; the light and the rays stand still; the residents stand still (3.4).

## 7. Old rules replaced

A one-line pointer to this part sits at each of these rules.

| Document | Section | Old value | New value |
| --- | --- | --- | --- |
| m4-design.md | 2.3 Creatures, motion | lane 12 to 78 % by size, speed 5 x 0.6 for 9 to 11, start (s x 9) mod 100, direction by parity, scale 0.6, in its bubble | part 3: six rows, the table of 3.2, scale per group, no bubble, per-row turn points |
| m4-design.md | 4.1 Layout | header y 0 to 150, tank about 170 to 1300, tabs 1320 to 1416, strip 1430 to 1710, bar 1730 to 1866 | 2.1 and 2.2: the stack hangs from S_bot, the tank fills the rest |
| m4-design.md | 4.2 Selection | gold outline and shadow | 4.2: outline plus the landing mark, the held item in front |
| m4-design.md | 4.3 States of a card | look column | 4.3: plates, icons and texts |
| m2-design.md | 4.1 List | header "n / 11" with a small star, 11 equal cards | 5.1: progress bar, group plates and chips, the gold 11 / 11 |
| m2-design.md | 4.2 What a page shows | a centred text column | 5.2: stage, chip, note, three tiles; the same data |
| m2-design.md | 8.4 Ocean Book | the list and page layout | 5.1, 5.2 |
| README.md 4.6 | residents in the bubble | bubble | hidden (part 3) |

### Code values and tests that change with them

`data/balance.json`, group `aquarium`: **new** `aquarium_resident_scales`, `aquarium_lanes`, `aquarium_start_x`, `aquarium_directions`, `aquarium_swim_speeds` (11 values each) and `aquarium_wall_margin` (in the file now); **retired** `aquarium_resident_scale`, `aquarium_swim_speed`, `aquarium_swim_big_factor`, `aquarium_lane_top`, `aquarium_lane_bottom` (still in the file under `_comment_retired` because the code on main reads them; the build Task deletes them when it switches the code, so main never has a run with a missing key); kept `aquarium_max_placed`, `aquarium_bob_amplitude`, `aquarium_bob_period_s`. `Aquarium.resident_layout(size)` returns the table's values and the row's turn points; `resident_state` keeps its contract with the row span in place of `half_width`.

| Test file | Lines (main `68ff81b`) | Old assertion | New assertion |
| --- | --- | --- | --- |
| `test_aquarium.gd` | 349 to 365 | lanes 0.12, 0.45, 0.78; speed 5 and 3; start (s x 9) mod 100; direction by parity | the values of 3.2 for sizes 1, 6, 11; two runs, one picture (kept) |
| same | 368 to 388 | size 1 starts at 9 %, reaches 94 % after 17 s at 5 %/s | size 1 starts at 20 %, goes right at 6 %/s, turns at high_1 = 94.3 %; stays inside the row span; Reduce Motion still (kept) |
| `test_aquarium_ui.gd` | 151 to 182 | tank at x 64, 952 wide, >= 560 tall; order; strip >= 70 % of H; tabs >= 96 | the rectangles of 2.2 (+/- 2) at the 8 sizes (adds 1440 x 1920 and the insets); the rest kept |
| same | 202 to 204 | the tank grows by > 500 px from 1920 to 2640 | 720 (2.2) |
| same | 531 to 533 | the blue whale is 0.25 to 0.45 of the tank wide (bubble) | its body is 219 px wide (+/- 10 %) and its bubble layers are hidden |
| same | 546 to 561 | size 4 on its lane (bubble centre) | the body centre at 0.207 of the water (+/- 0.03) |
| `test_ocean_book.gd` | 245 to 282 | cards 296, gaps 32, three columns (kept); the grid fits without scrolling at the three sizes | kept without insets; with insets at 1920 it scrolls (5.1); adds the header bar and chips |
| same | 371 to 399 | picture 540 to 580 tall | stage 700 tall at the sizes of the brief; picture radius 312 (5.2) |
| same | 190 to 225 | new seal, lock, silhouette | kept; the plate per group and the chip text added |

A test is never deleted only to pass; each changes with the rule it checks.

## 8. Art table (`assets/ui/art/phase2/`)

| File | Goes where | Box | Kind |
| --- | --- | --- | --- |
| `tank_frame2` | tank frame, layer 7 | the tank rect (952 x 896 to 1796) | nine-patch, margins 64, transparent middle |
| `tank_back_blue_lagoon`, `tank_back_sunset_reef`, `tank_back_deep_blue`, `tank_back_kelp_forest` | layer 1, the four backdrops of `data/aquarium.json` (the catalogue's `art` paths point here) | 952 x 1800, bottom 147 px sand, top corners radius 48 | picture, bottom-anchored, top-cropped |
| `tank_front_left`, `tank_front_right` | layer 4 | 260 x 420 each, bottom corners | picture with alpha |
| `tank_light` | layer 2 | 952 x 600 at the tank's top | picture with alpha |
| `tab_plate`, `tab_plate_on` | tab chips | 136 x 136 | nine-patch, margins 40 |
| `tab_plants`, `tab_coral`, `tab_shells`, `tab_fun`, `tab_backdrops`, `tab_trophies` | tab icons (replace `assets/ui/art/m4/tab_*`) | 80 x 80 | picture |
| `card_plate`, `card_plate_selected`, `card_plate_locked` | cards | 232 x 280 | nine-patch, margins 48 |
| `state_owned`, `state_place`, `state_in_tank`, `state_lock` | card state line icons (44); in-tank mark (36); the Book's lock and the Reward check (36) | 44 x 44 | picture |
| `select_mark` | landing mark | 1.4 x item width by 0.25 x that, min 120 x 30 | picture with alpha, stretched to the box |
| `book_card_small`, `book_card_medium`, `book_card_big`, `book_card_giant`, `book_card_locked` | Book cards | 296 x 296 | nine-patch, margins 48 |
| `book_chip` | group chip (112 x 36), count chip on decor cards (72 x 36), size chip on the page (320 x 56) | as listed | nine-patch, margins 16, cream |
| `book_header`, `book_header_gold` | list header | 952 x 120 | nine-patch, margins 48 |
| `book_bar_track`, `book_bar_fill` | the progress bar | 520 x 36 | picture; the fill clipped by width |
| `book_stage_small`, `book_stage_medium`, `book_stage_big`, `book_stage_giant` | page stage | 760 x 560 to 700 | nine-patch, margins 80 |
| `book_note` | the fact / hint | 952 x 180 | picture (fixed) |
| `book_stat_tile` | the three tiles | 296 x 150 | nine-patch, margins 40 |
| `seal_new` | new entry | 64 x 64 | picture |
| `sparkle` | the two milestones | 48 x 48 | picture with alpha |
| `title_ribbon` | both screens' title | 640 x 130 (Book), 560 x 120 box (Aquarium, aspect kept) | picture |
| `panel_cream` | the page panel | 1000 x P | nine-patch, margins 60 |
| `button_back`, `button_back_pressed` | Back (952 x 136; 608 x 136 on the page), Put away (464 x 136) | as listed | nine-patch, margins 60 |
| `button_arrow`, `button_arrow_pressed` | Next; Prev mirrored | 136 x 136 | picture |
| Reused from `assets/ui/art/home/`: `home_backdrop_far`, `home_rays`, `home_seabed`, `home_coin_pill`, `home_play` (Done), `icon_crown` | part 5, 2.1, 4.4, 5.1 | as on Home | |

Budget (README 5): the sum of the phase's files at most 4 MB on disk; no texture over 2048 px on a side; the four backdrops are 952 x 1800 each (6.9 MB of texture memory each at RGBA, 27 MB for four; only the active one and a fading one are loaded at a time, the others are not resident).

## 9. Acceptance criteria

"Sizes" is 1 above. Rectangles are `get_global_rect()` after the layout settled (0.4 s after opening). The simulation of P9 to P12 is a test over `Aquarium.resident_state` and the real body rectangles (no scene), 1200 steps of 0.1 s, for the six water heights of 2.2, for Classic and each shipped set.

**Aquarium layout**
- **P1** At every size the rectangles of 2.1 and 2.2 hold (+/- 2 px): top bar, tank, tabs, strip, bar; the tank is the largest element by area; the stack is 596 tall and ends at S_bot.
- **P2** No two of these intersect at any size: title ribbon, coin pill, tank, each tab, the strip, Back, Put away, Done. Every control is at least 132 px in both directions; the cards are 232 x 280.
- **P3** Tank layers in the order of 2.3; `tank_front_*` are behind the Items layer; layers 1, 2, 4, 7 ignore the mouse; a tap on a front plant over empty water does nothing, a tap on it over a placed item selects the item.
- **P4** The backdrop art is anchored to the tank's bottom and never stretched (at 1796 the full 1800 shows; at 896 the top 904 px are cropped); the sand top is 147 px above the tank's bottom at every size; the four catalogue backdrops load from `assets/ui/art/phase2/tank_back_<id>`; no backdrop pixel shows outside the radius 48 glass.
- **P5** At 1440 x 1920 every rectangle equals the 1080 x 1920 one shifted by 180 px.

**Residents**
- **P6** Every resident's `BubbleBack` and `BubbleFront` are hidden, `Base` visible; the body box of size 11 is 219 x 116 (+/- 10 %); the sizes' bubble diameters are non-decreasing.
- **P7** `resident_layout(size)` returns the table of 3.2 for every size, from the balance file (changing a value in a test copy changes the result); two runs give the same layout.
- **P8** Each row's turn points are the widest body of the row / 2 + 1 %; a creature never leaves [low_r, high_r] in 120 s; its body stays inside the tank by at least the margin.
- **P9** With all 11 unlocked, at t = 0 and under Reduce Motion, no two body boxes intersect, at every water height.
- **P10** Over 120 s at 0.1 s steps, no pair's overlap exceeds 35 % of the smaller body for longer than 4.0 s (longest run expected 3.2 s, sizes 9 and 10).
- **P11** The whale and the blue whale never overlap by more than 35 % (expected at most 19 %).
- **P12** Over 120 s the union of body boxes reaches within 6 % of the tank width of each side wall, the top row's body top within 7 % of the water height of the water's top and the bottom row's body bottom within 7 % of the water height of the sand, at every water height of 2.2 (expected worst cases: 5.6 % top and 6.5 % bottom at 1649; 2.8 % and 2.3 % at 749).
- **P13** Larger sizes are drawn behind smaller; the tap, squash, bubbles and cue rules of 3.4 hold.

**Selection and cards**
- **P14** Selecting shows exactly one outline node visible in the tank and one landing mark; the mark lies under the item on the sand (floor) or on the sand line below it (water); nothing else in the tank has an outline.
- **P15** While held, the item is the last child of the Items layer; after the drop the draw order is `draw_order()`; the mark pulsed (scale returned to 1 within 0.2 s); under Reduce Motion no pulse.
- **P16** Each row of the 4.3 table shows its plate, icon and text; the count chip shows "n/max" only on decor with max > 1 and lies inside the picture box's lower right; `state_in_tank` shows while a copy is placed; Can't afford and Locked trophy both use `card_plate_locked` and differ by the lock and the silhouette.
- **P17** The selected tab is the only one with `tab_plate_on` and the only icon at scale 1.0; the first tab on opening; the tab remembered while open and saved on close as today.
- **P18** Done is the only gold control; Back, Put away and Done keep their signals and the bar rule (Back alone, or Put away and Done).

**Ocean Book**
- **P19** List rectangles of 5.1 at every size (+/- 2); the grid scrolls only at 1920 with insets (scroll room 1210 < 1280) and the eleventh card is reachable; the header shows "n / 11" and a fill of n / 11 of the track width for n = 0, 3, 11.
- **P20** At 11 / 11 the header is `book_header_gold` with the crown; below 11 it is `book_header` without one.
- **P21** Each card's plate is its group's (1 to 4 small, 5 to 7 medium, 8 and 9 big, 10 and 11 giant), its chip text is the group's name, and a locked card uses `book_card_locked` with the chip, "???", the silhouette and the lock; picture radius 80 / 90 / 100 / 108 by group; the seal only while unlocked and not seen.
- **P22** Page rectangles of 5.2 at every size (+/- 2): stage 700 tall, chip, note, tiles, nav row; the ribbon shows the name or "???"; the tiles show the date, the count and the reward with the check only when unlocked; "---" on both data tiles when locked; the fact fits two lines at 34 or more.
- **P23** Arrows, swipe, Back steps, `mark_seen` on `show_page`, the save on close, the end arrows dimmed: the existing tests stay green unchanged.

**Motion**
- **P24** Opening an unseen page spawns 12 sparkles, gone within 0.8 s; opening it again spawns none; at most 16 particle nodes exist at any moment on either screen.
- **P25** Showing the list at 11 / 11 plays the shine once per opening (8 sparkles, all gone by 1.5 s); returning from a page does not replay it; below 11 it never plays.
- **P26** A page change moves the content 40 px and ends within 0.16 s; a card press scales to 0.95 within 0.06 s.
- **P27** After `close()` no looping tween of either screen is valid (light, rays, shine, sparkles), the tank does not process, and the residents do not blink; after `open()` the ambient motion runs. Reduce Motion: none of the part 6 effects run, the residents stand still.

**Scope**
- **P28** `git diff` of the build touches no `scripts/game/**`, no save code, no `project.godot`, no screen outside the Aquarium and the Ocean Book (and, in data: the balance keys of part 7, and `data/aquarium.json`, the four backdrop `art` values only); the whole suite passes with only the test changes of part 7.
- **P29** The sum of the phase's art files on disk is at most 4 MB; no texture over 2048 px.
- **P30** Screenshots at the 8 sizes of both screens (list with 3 / 11 and 11 / 11, an unlocked and a locked page, the tank with all 11 residents, the tank with an item selected and one held) are attached to the PR.

## 10. Not verified

- Nothing here was run: no build, no screenshot, no simulation. The designer's permission profile cannot run the test runner, so the body boxes of 3.1 were measured by eye on the Classic PNGs (+/- 5 %) and the numbers of 3.3 are arithmetic on them. A probe test that reads the real rectangles and runs the 120 s simulation (`tests/test_zz_probe_residents.gd`, attached to the Task, not committed) carries the table of 3.2, the scales of 3.1 and the per-row turn points of 3.2, with the lane on the body centre in x and y. **The probe has not been run.** No number in 3.3 comes from it; every number there is hand arithmetic on bodies measured by eye. The gate for the resident rules is P9 to P12 in the build Task, run on the real rectangles; the probe is only a starting point for that test.
- Boxes of part 8 are this document's; a file of another aspect is fitted. `book_note` is a fixed 952 x 180 picture because its tail cannot survive a nine-patch stretch.
- The 4 MB budget and the texture memory of the backdrops are not measured on any file.
- The stage height rule of 5.2 gives 700 at every size of the brief; 560 is reached only under the supported minimum height.
