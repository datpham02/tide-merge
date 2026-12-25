# Phase 3 revamp: Skins, Shop and Ranking, layout and behaviour spec

Task SOU-233 (Board request 2026-12-17, Phase 3 started 2026-12-19). Builds on `README.md`: its section 1 is the Board's list, its section 4 is decided and **not** reopened here. The look is Home's and Phase 2's: `../home-revamp/home-design.md`, `../phase2-revamp/phase2-design.md`, the renders in `art_src/review/SOU-home-build/` and `art_src/review/SOU-phase2/` (the Task names them SOU-231 and SOU-232 after their Tasks; those are the folders on main). Before: `before_skins_creatures.png`, `before_skins_pools.png`, `before_skins_effects.png`, `before_shop.png`, `before_ranking_list.png`, `before_ranking_signed_out.png`.

Art file names are the ones of the art Task (`assets/ui/art/phase3/`, part 8). Sizes are **boxes the art is fitted into** (aspect kept, centred) unless the row says nine-patch; the box here wins over the file's pixel size. Part 10 lists what was not verified.

Kept exactly as they are (README 4.1): prices, the 0 to 99,999 coin clamp, the inventory cap, buying with one tap and no confirm, equip, the earned skins and their conditions, the daily chest and its rules, sign-in, the submission rule, the states of m4 5.8.6, every text of m4 5.8.11, m6 3.3 and m2 8.3, Android Back, the focus orders, every sound cue, every save moment, `DragScroll` on the strip and the list, the "Test data" chip in debug builds. Nothing here reads or writes a new save key or a new data value.

## 1. Symbols

Base px, after `canvas_items` / `expand` (1080 wide on phones, 1440 x 1920 on the tablet). The same symbols as `home-design.md` 1 and `phase2-design.md` 1.

| Symbol | Meaning |
| --- | --- |
| W, H, cx | viewport width, height, W / 2; sizes 1080x1920, 1080x2400, 1080x2640, 1440x1920 |
| T, B | safe-area insets top and bottom (0 / 0, or 120 / 60 in the checks) |
| S_top | T + 24 |
| S_bot | H - B - 56 |
| "Sizes" | the 8 combinations: four sizes, each with T/B 0/0 and 120/60 (the tablet rows equal the 1080 x 1920 rows, shifted by cx - 540 = +180) |

**Common to the three screens.** Each draws Home's water behind it (`DeepBackdrop`: `home_backdrop_far` cover, `home_rays` drifting as on Home, `home_seabed` at the bottom under the gesture bar); no `OceanBackground`, no sky, no clouds. The title is the Phase 2 ribbon `title_ribbon` with the screen's name (52 white, outline 6 navy) in a 560 x 120 box, left = cx - 500, top = S_top, the art left-aligned in the box. Nothing grows with the width (`home-design.md` 2.4): the content is a 1000 px column centred on cx. Every control is at least 136 px tall. Pressed: 0.95 in 0.06 s (`UiMotion.PRESS_SCALE`, `PRESS_TIME`). Focus rings: the theme's, unchanged.

## 2. Skins: layout

### 2.1 Elements, top to bottom

The Aquarium's stack (`phase2-design.md` 2.1), so the rectangles are the Aquarium's: the stage is where the tank is, the three tabs where the six are, the strip and the bar unchanged.

| # | Element | Size | Place |
| --- | --- | --- | --- |
| 1 | Title ribbon `title_ribbon`, text "Skins" | 560 x 120 box | left = cx - 500, top = S_top |
| 2 | Coin pill (Home's `home_coin_pill` plate, `CoinPill` behaviour: `show_balance`, `count_to` 0.3 s on a purchase, the shake on a refused tap; **no "+"**) | 400 x 96 | right = cx + 500, centred on y = S_top + 60 |
| 3 | **Stage** (part 3) | 952 x (H - T - B - 844) | left = cx - 476, top = S_top + 144, bottom = S_bot - 620 |
| 4 | Tabs: 3 of 136 x 136, 20 apart = 448 | 448 x 136 | centred on cx (left = cx - 224), top = S_bot - 596 |
| 5 | Card strip: cards 232 x 280, 24 apart, scrolling sideways | 952 x 280 | left = cx - 476, top = S_bot - 440 |
| 6 | Bottom bar: Back 300 x 136 (left), the action button 628 x 136 (right), 24 apart | 952 x 136 | left = cx - 476, top = S_bot - 136 |

Fixed gaps: top bar to stage 24, stage to tabs 24, tabs to strip 20, strip to bar 24, bar to S_bot 0. The bottom stack (tabs top to bar bottom, **596 px**) hangs from S_bot; every extra pixel of height goes to the stage, the largest element at every size. The stage is clipped to a rounded rectangle of radius 48 (the inner radius of `tank_frame2`).

### 2.2 Computed values (the checks use these, +/- 2 px)

| Screen | T / B | Top bar | Stage top to bottom (height) | Tabs | Strip | Bar |
| --- | --- | --- | --- | --- | --- | --- |
| 1080 x 1920 and 1440 x 1920 | 0 / 0 | 24 to 144 | 168 to 1244 (1076) | 1268 to 1404 | 1424 to 1704 | 1728 to 1864 |
| same | 120 / 60 | 144 to 264 | 288 to 1184 (896) | 1208 to 1344 | 1364 to 1644 | 1668 to 1804 |
| 1080 x 2400 | 0 / 0 | 24 to 144 | 168 to 1724 (1556) | 1748 to 1884 | 1904 to 2184 | 2208 to 2344 |
| same | 120 / 60 | 144 to 264 | 288 to 1664 (1376) | 1688 to 1824 | 1844 to 2124 | 2148 to 2284 |
| 1080 x 2640 | 0 / 0 | 24 to 144 | 168 to 1964 (1796) | 1988 to 2124 | 2144 to 2424 | 2448 to 2584 |
| same | 120 / 60 | 144 to 264 | 288 to 1904 (1616) | 1928 to 2064 | 2084 to 2364 | 2388 to 2524 |

x ranges are the 1080 ones shifted by cx - 540 on the tablet. The shortest stage is 896 (1920 with insets); today's `SKIN_PREVIEW_MIN_HEIGHT` 520 is retired by this table.

### 2.3 Tabs

Three `tab_plate` nine-patch chips (136 x 136, margins 40) with the icon (80 px, full colour: `tab_creatures`, `tab_pools`, `tab_effects`, replacing the single-colour `assets/ui/art/m6/chip_*.svg`) centred. The selected tab shows `tab_plate_on` (gold) and its icon at 1.0; the others `tab_plate` (blue) with the icon at 0.85 scale: the state is told by the plate and the icon size, not by colour alone. Icon only; the name ("Creatures", "Pools", "Effects") stays the tooltip and the accessible label. The first tab on opening, the tab remembered while the screen is open, one tab per category with content: unchanged (m6 3.3).

### 2.4 Bottom bar

`HomeArtButton`-style nine-patch buttons (margins 60): **Back** on `button_back` / `button_back_pressed`, 300 x 136, label "Back" 56. **The action button** (part 5) 628 x 136 fills the rest. Same signals, same `step_back`, same focus as today.

## 3. The stage

The stage replaces the flat cyan plate: a scene in the category's look behind the preview, the Phase 2 tank frame around it. It stays `SkinPreview`: not physics, no random number, the positions of `data/skins.json` `preview` unchanged, one tap and nothing else (m6 7.1). Depth, back to front:

| Layer | What | Rule |
| --- | --- | --- |
| 1 | `stage_creatures`, `stage_pools` or `stage_effects` (by the selected tab) | 952 x 1800 box anchored to the stage's **bottom**, cropped at the top on a shorter stage, never stretched (the rule of `tank_back_*`). Swapped with the tab, no fade |
| 2 | `tank_light` (Creatures only) | 952 x 600 box at the stage's top, alpha; drifts as in `phase2-design.md` 6 |
| 3 | The preview content (3.1 to 3.3) | the only layer that takes the tap |
| 4 | `tank_frame2` | nine-patch (margins 64) over the whole stage rect, transparent middle; `mouse_filter` ignore |

### 3.1 Creatures (the set, larger and livelier)

The **4-4-3 grid in size order** of m6 7.1 (the Board's SOU-212 rule: every creature at one size, plankton to blue whale) is kept; what changes is the creature itself and the room it gets.

- **No bubble.** `BubbleBack` and `BubbleFront` hidden, `Base` and the eyes kept (as Home and the Aquarium). The **body box** is 136 x 136 (the opaque rectangle of `base`, `MenuOceanLife.opaque_rect`, fitted inside; today the body is about 100 px inside a 128 px bubble). The radius passed to `set_radius` is scaled so the body fills the box, as Home's creatures.
- **Cells.** Four columns of 222 (952 - 2 x 32 padding, over 4); row height = clamp((stage height - 64) / 3, 222, 300): 277 on the 896 stage, 300 on every other stage of 2.2. The block of three rows is centred vertically in the stage; a row of 4 starts at x 32, the row of 3 at x 143 (centred); a creature sits at its cell's centre. The 1.6x enlarge on a tap (`GRID_ENLARGE`, kept) reaches 218 px, inside a 222 cell, so an enlarged creature never leaves its cell or the stage.
- **Livelier.** Each creature bobs +/- 6 px vertically, period 2.6 + 0.12 x (size - 1) s, phase size x 0.5 rad, in `_process` (no tween); blinking on (`blink_enabled` true, the `PieceVisual` blink). The tap squashes (`play_squash`), enlarges and emits `creature_tapped` as today. Reduce Motion: no bob, no blink, the enlarge is a cut (today's rule).
- Draw order: smaller sizes in front of larger ones when boxes touch (they do not at these cells; the rule is for the enlarged one, which goes to the front as today, `z_index` 1).

### 3.2 Pools

The pool tableau of m6 7.1 unchanged: the theme's scene under Classic's glass frame, the limit line, the tide indicator, seven resting pieces in the equipped set, one Buoy, one Pearl and one Jellyfish, drawn at the stage's width (k = 952 / 1080) and anchored to the stage's bottom as today (`FRAME_BOTTOM` 1858 x k = 1638 px above the stage's bottom is the pool's top). `stage_pools` shows where the tableau does not reach: the band above the pool on the 1796 stage (158 px) and nowhere else; it is still drawn at every size so a theme's transparent water never shows the backdrop.

### 3.3 Effects

The close-up of m6 7.1 unchanged in its rules (zoom `skin_preview_zoom`, the window centred on the merge point and shifted to stay inside the frame, the automatic replay every `skin_preview_replay_reset_s`, a tap replays, the `merge` cue rule of m6 12.1, Reduce Motion plays once), drawn inside a **lens**: a rounded window (radius 40, a 6 px `NAVY` outline drawn from the tokens) 952 wide and min(stage height, 1100) tall, centred vertically in the stage. On the 896 and 1076 stages the lens is the whole stage; on the taller ones `stage_effects` shows above and below it (138 to 348 px each side). The close-up is clipped to the lens. The lens, not the stage, is the close-up's window for the clamp rule.

### 3.4 Touches and cost

The stage is `MOUSE_FILTER_STOP` and handles one tap (3.1 creature, 3.3 replay; nothing on Pools), as today; layers 1, 2 and 4 ignore the mouse. Changing the tab frees the content (`_clear`), as today; `release` on close. The stage art (one 952 x 1800 picture at a time) and `tank_light` are the only new textures resident; the tab's other two stage pictures are not loaded until selected.

## 4. Cards (232 x 280)

Plate nine-patches of Phase 2 (margins 48): `card_plate` (cream), `card_plate_selected` (the gold ring plate), `card_plate_locked` (grey, hatched). Hierarchy, top to bottom, the Aquarium's (`phase2-design.md` 4.3):

1. **Picture** box 176 x 148, top 14, centred. Creature set: the whale (size 10, `SET_CARD_SIZE`) **without its bubble**, body box fitted to 176 x 148; pool: the rounded crop of the theme's water and mid layers filling the box (12 px radius); effect: the ring of 7 particles in the theme tints on a `DEEP_OCEAN` disc of radius 66, as today.
2. **Name** 34 px (min 24, one line) at y 170, 40 tall.
3. **State line** at y 218, 48 tall, centred: icon 44 + gap 8 + text 40 px (the locked card shows the condition here instead, 4.1). **Fit rule:** the card's inner width is 208 (232 - 2 x 12; the plate's 48 nine-patch margin is art, not a content inset). The icon stays 44; the text starts at 40 and shrinks in steps of 2 to a floor of 28 until icon + gap + text fit inside 208 on one line (text at most 156 px); the text is never clipped or wrapped. "Equipped" at 40 is about 175 px and settles at 34 (about 149 px); "Owned" and every price up to 5 digits fit at 40.

Overlays: the **seal** 64 x 64 at the top right (6 px in) for Equipped; **`badge_new`** (a corner ribbon, box 96 x 40) at the top left (8 px in) for New; the **progress chip** `book_chip` 112 x 36 at (12, 12), text 24 navy ("7 / 11") on a locked earned card; the **lock** `state_lock` 44 on the Book's light plate (68) at the picture's lower right (card right - 86, y 98) on a locked card.

### 4.1 States

| State (m6 6.1) | Plate | Picture | Seal / corner | State line | Told apart by |
| --- | --- | --- | --- | --- | --- |
| Equipped | `card_plate` | full | `badge_equipped` seal, top right | `badge_equipped` 44 + "Equipped" | the seal and the check |
| Owned (not equipped) | `card_plate` | full | none | `badge_owned` 44 + "Owned" | the owned mark, no seal |
| For sale, can afford | `card_plate` | full | none | coin 44 + price, navy | the coin |
| For sale, can't afford | `card_plate_locked` | at 0.78 alpha | none | coin 44 + price in `COIN_SHORT` | the hatched plate |
| Earned, locked | `card_plate_locked` | navy silhouette | lock on the light plate; progress chip top left | the condition, 26 px, two lines at most, centred (y 212, 60 tall, ending at 272 inside the card's 280 and below the name's 210; `unlock_text`, at most 24 characters, unchanged) | the lock, the silhouette, the chip |
| New (earned, owned, unseen) | as Owned | full | `badge_new`, top left | `badge_owned` 44 + "Owned" | the corner ribbon |

**Note, 2026-12-25 (SOU-275, Board after the self-test of `053dcd2`):** no text or icon of a card touches the rim. The plate's inner face (measured on the art) is x 15 to 217, y 15 to 253, corners rounded 24; everything drawn keeps 8 px inside it and 8 px below the name's ink. So the picture box is 176 x 132 (y 14 to 146; effect disc radius 60), the name row y 150 to 190, the state line y 196 to 244, the locked condition y 189 to 245 (26 px, two lines, drawn about 192 to 244), the lock plate at y 80. Every card of a tab draws its state text at one size: the largest at which every state word of the tab fits (28 today, set by "Equipped"). `tests/test_skin_card_text_clear.gd` measures the drawn glyphs and icons of every skin in every state. The y values in this part and in 4.1 above are replaced by these.

**Selected** (the card the stage shows, exactly one): `card_plate_selected` replaces `card_plate`; on `card_plate_locked` (Can't afford, Locked) the plate stays and a 6 px `GOLD_DARK` outline (today's selected style, radius `RADIUS_M`) is drawn over it, so the selection is seen on every state. The selected card is also told by the stage and the action button, never by the plate alone. New and Equipped never meet: selecting clears the New mark (m6 6.1) and equipping needs a selection, so a card never carries both corners.

Today's `modulate` grey on Can't afford, the `card_equipped_ring.svg` and `card_equipped_check.svg` are retired. Pressed 0.95 in 0.06 s; the shake on a refused action, 0.15 s, unchanged. Text sizes: name 34, price 40, condition 26, chip 24, state text 40 (shrinking to no less than 28 under the fit rule of part 4); navy on cream (12.2), `COIN_SHORT` on cream (7.1), navy on the hatched grey (at least 7).

## 5. The action button (Home's button styles)

One `SkinActionButton`, 628 x 136, five states, in Home's and Phase 2's nine-patches (margins 60; `card_plate_locked` margins 48). It holds no rule; the screen reads the press and asks `Skins.press_action`, as today. Icon 56 at the left of the label, label 56 shrinking in steps of 2 to 26 to stay on one line.

| State | Plate | Icon + label | Pressable |
| --- | --- | --- | --- |
| Equip | `home_play` / `home_play_pressed` (gold) | "Equip" | yes |
| Buy | `home_play` / `home_play_pressed` (gold) | coin + "Buy 1 600" (`UiFormat.score`) | yes |
| Equipped | `panel_cream` (a cream plate, no pressed art) | `badge_equipped` + "Equipped" | no (`disabled`), drawn at full alpha: a done state, not a greyed one |
| Can't afford | `card_plate_locked` (hatched grey) | coin + the price in `COIN_SHORT` | yes: the toast "Not enough coins" and the pill shake, nothing spent (m6 6.2 step 3) |
| Locked | `card_plate_locked` | `state_lock` + the condition (at most 24 characters) | no (`disabled`) |

Equip and Buy are the only gold controls of the screen (Home's rule: one gold action). `is_gold()`, `is_cant_afford()`, `price_colour()` keep their meaning. The press scale and the `silent_tap` meta are unchanged.

## 6. Shop

### 6.1 Elements, top to bottom

The thumb stack hangs from S_bot; the daily chest strip sits directly above it in its own slot, so the three cards never move whether the strip is drawn or not (the rule of m4 6.7). The spare water between the header and the stack is the backdrop (far, rays), as the Book's spare water above its bar. **No close button** (README 4.2); Back and Android Back stay.

| # | Element | Size | Place |
| --- | --- | --- | --- |
| 1 | Title ribbon `title_ribbon`, text "Shop" | 560 x 120 box | left = cx - 500, top = S_top |
| 2 | Coin pill (`home_coin_pill`, `CoinPill`: `show_balance` on open, `count_to` 0.3 s on a purchase, the chest count-up with the `coin` steps as today) | 400 x 96 | right = cx + 500, centred on y = S_top + 60 |
| 3 | Chest strip slot (6.3), the strip drawn only when it would be today | 952 x 150 | left = cx - 476, top = S_bot - 1282 |
| 4 | Card 1 Pop, card 2 Shrink, card 3 Wave now (6.2), 24 apart | 952 x 300 each | left = cx - 476, tops S_bot - 1108, S_bot - 784, S_bot - 460 |
| 5 | Back `button_back` | 952 x 136 | left = cx - 476, top = S_bot - 136 |

Fixed gaps: strip to card 1 24, card to card 24, card 3 to Back 24, Back to S_bot 0. Stack (strip top to Back bottom) **1282 px**.

### 6.2 Computed values (+/- 2 px)

| Screen | T / B | Top bar | Strip slot | Card 1 | Card 2 | Card 3 | Back |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1080 x 1920 and 1440 x 1920 | 0 / 0 | 24 to 144 | 582 to 732 | 756 to 1056 | 1080 to 1380 | 1404 to 1704 | 1728 to 1864 |
| same | 120 / 60 | 144 to 264 | 522 to 672 | 696 to 996 | 1020 to 1320 | 1344 to 1644 | 1668 to 1804 |
| 1080 x 2400 | 0 / 0 | 24 to 144 | 1062 to 1212 | 1236 to 1536 | 1560 to 1860 | 1884 to 2184 | 2208 to 2344 |
| same | 120 / 60 | 144 to 264 | 1002 to 1152 | 1176 to 1476 | 1500 to 1800 | 1824 to 2124 | 2148 to 2284 |
| 1080 x 2640 | 0 / 0 | 24 to 144 | 1302 to 1452 | 1476 to 1776 | 1800 to 2100 | 2124 to 2424 | 2448 to 2584 |
| same | 120 / 60 | 144 to 264 | 1242 to 1392 | 1416 to 1716 | 1740 to 2040 | 2064 to 2364 | 2388 to 2524 |

The water between the top bar and the strip slot is 258 px at the shortest size and grows with the screen. Every Buy button's centre is below 0.30 H at every size (the highest on screen is card 1's at 1080 x 1920 with insets: 696 + 150 = 846 of 1920, 44 %; m2 8.3's thumb rule holds with room).

### 6.3 The chest strip

`chest_strip` nine-patch (margins 48) 952 x 150. Inside: the chest `assets/ui/art/m4/chest.png` in a 112 x 112 box at left 20 (vertically centred), "Daily chest" 44 navy from x 152, the `WatchButton` 520 x 136 right-aligned (right at 952 - 8), its text "Watch: +40 coins" and every rule of m4 6.7 unchanged (drawn only while the chest is unclaimed today, an ad is loaded and the cap is not reached; the claim count-up, the chest bounce, the fade-out). The slot stays empty when the strip is not drawn.

### 6.4 A card (952 x 300)

Plate `shop_card` nine-patch (margins 48). Hierarchy, in reading order: **the item, then what it does, then what you have, then the price**.

| Part | Box | Place | Text |
| --- | --- | --- | --- |
| Icon `shop_icon_pop` / `shop_icon_shrink` / `shop_icon_wave` | 160 x 160 | left 32, centred vertically (y 70 to 230) | |
| Name | 420 x 64 | x 216, y 40 | "Pop", "Shrink", "Wave now", 56 navy |
| Effect | 420 x 44 | x 216, y 108 | the one-line effect text, 36 navy shrinking in steps of 2 to 28 until it fits one line (never wrapped) |
| Owned line | 420 x 48 | x 216, y 172 | "Owned" 30 navy, then the count "n / cap" 40 navy (`owned_text()`), then the **pips**: cap of them, `pip_on` for the first n and `pip_off` for the rest, 28 x 28, 8 apart, vertically centred on the count |
| Buy button (6.5) | 260 x 136 | right 32 (x 660 to 920), centred vertically (y 82 to 218) | |

cap = `Economy.max_held()` (`powerup_max_held`, 3 today), never a literal. The text column is x 216 to 636, 24 px short of the Buy button. The card is not a button; only Buy takes a tap.

### 6.5 The Buy button: three states told before a tap

`BuyButton`, 260 x 136. The caption (32 px, top of the plate) names the state; the row under it (icon 44 + number 48, centred) holds the price or the check. `text` stays the price (`UiFormat.score`) so `BuyButton.text` reads "90" as today; the caption is its own label.

| State (`Economy.BuyResult`, m2 3.6) | Plate | Caption | Row | A tap |
| --- | --- | --- | --- | --- |
| OK | `home_play` / `home_play_pressed` (gold) | "Buy" navy | coin 44 + price 48 navy | buys (one tap, no confirm, unchanged) |
| NOT_ENOUGH_COINS | `card_plate_locked` (hatched grey) | "Can't afford" `COIN_SHORT` | coin 44 + price 48 in `COIN_SHORT` | the 0.15 s shake, `buy_refused`, nothing changes (unchanged) |
| INVENTORY_FULL | `panel_cream` (cream plate) | "Full" navy | `state_owned` 44 + "n / cap" 36 navy (so the row still says why) | the shake, `buy_refused`, nothing changes (unchanged) |

`can_buy()` true only for OK. The gold Buy buttons are the only gold controls of the Shop. The states are shown on opening and after every purchase, before any tap (the Shop's `_refresh_cards` as today).

### 6.6 Bottom and flow

Back `button_back` 952 x 136, label 56. `back_pressed` from Back and Android Back only (the close button's `pressed` wiring goes with the button; `close_button()` is removed). Opened from Home's Shop tile, Home's "+", Game Over and Level fail: unchanged; the Shop's own backdrop covers the screen beneath, as today.

Text sizes and contrasts: ribbon 52 white (outline); name 56, effect 36 to 28, "Owned" 30, count 40, price 48, caption 32: navy on cream (12.2), navy on gold (8.5), `COIN_SHORT` on the hatched grey (at least 4.6: the hatch is lighter than `BUY_GREY`, the art Task checks the pair). Nothing under 28.

## 7. Ranking

### 7.1 Elements, top to bottom

The stack of m4 5.8.3, measured from S_top and S_bot. Without insets it is today's layout to the pixel (panel top 220, own row top H - 672); with insets it moves with them instead of being clipped. Side column 952 (left = cx - 476).

| # | Element | Size | Place |
| --- | --- | --- | --- |
| 1 | Title ribbon `title_ribbon`, text "Ranking" | 560 x 120 box | left = cx - 500, top = S_top |
| 2 | Debug chip "Test data" (debug builds only): `book_chip` nine-patch, text 30 navy | 200 x 56 | right = cx + 500, centred on y = S_top + 60 |
| 3 | Caption line: left the board's caption, right "Not up to date" when stale; 40 white, outline 5 navy, on the water | 952 x 48 | left = cx - 476, top = S_top + 132 |
| 4 | **Panel** `panel_cream` nine-patch (margins 60), content inset 24 on every side (inner 904 wide, left = cx - 452) | 952 x (H - T - B - 916) | left = cx - 476, top = S_top + 196, bottom = S_bot - 640 |
| 5 | Own row slot: the pinned own row `rank_own`, or Try again (`button_back`, "Try again" 56) in Offline and Error | 952 x 136 | top = S_bot - 616 |
| 6 | Window chips: All time, This week, Today, 304 x 136 each, 20 apart | 952 x 136 | top = S_bot - 456 |
| 7 | Board tabs: Best score, Total stars, 468 x 136 each, 16 apart | 952 x 136 | top = S_bot - 296 |
| 8 | Back `button_back` | 952 x 136 | top = S_bot - 136 |

Gaps 24 between 4, 5, 6, 7, 8. **Total stars** (no chips): the panel's bottom and the own slot move down 160; tabs and Back do not move (unchanged). **Signed out:** 5, 6, 7 are not drawn; **Sign in** (`home_play` gold, 952 x 184, "Sign in" 64, "Signing in…" at 0.7 alpha while pending) sits at top = S_bot - 344, 24 above Back; the panel's bottom is S_bot - 368. **The skeleton** (Loading) is unchanged in shape; its rows draw on `rank_row` at the pulse alpha.

### 7.2 Computed values (+/- 2 px; Best score with chips)

| Screen | T / B | Ribbon | Caption | Panel top to bottom (height) | Own slot | Chips | Tabs | Back |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1080 x 1920 and 1440 x 1920 | 0 / 0 | 24 to 144 | 156 to 204 | 220 to 1224 (1004) | 1248 to 1384 | 1408 to 1544 | 1568 to 1704 | 1728 to 1864 |
| same | 120 / 60 | 144 to 264 | 276 to 324 | 340 to 1164 (824) | 1188 to 1324 | 1348 to 1484 | 1508 to 1644 | 1668 to 1804 |
| 1080 x 2400 | 0 / 0 | 24 to 144 | 156 to 204 | 220 to 1704 (1484) | 1728 to 1864 | 1888 to 2024 | 2048 to 2184 | 2208 to 2344 |
| same | 120 / 60 | 144 to 264 | 276 to 324 | 340 to 1644 (1304) | 1668 to 1804 | 1828 to 1964 | 1988 to 2124 | 2148 to 2284 |
| 1080 x 2640 | 0 / 0 | 24 to 144 | 156 to 204 | 220 to 1944 (1724) | 1968 to 2104 | 2128 to 2264 | 2288 to 2424 | 2448 to 2584 |
| same | 120 / 60 | 144 to 264 | 276 to 324 | 340 to 1884 (1544) | 1908 to 2044 | 2068 to 2204 | 2228 to 2364 | 2388 to 2524 |

The extra height goes to the panel: +480 at 2400, +720 at 2640 (today's rule). Signed out: Sign in 1520 to 1704 at 1920 without insets (1460 to 1644 with).

### 7.3 The podium (README 4.3)

Drawn **only when the list has at least 3 rows**; with 1 or 2 rows the medals stay in the rows (7.4) and there is no podium. It is the head of the list: the first child of the rows box, so it scrolls with the rows and is fully visible at scroll 0. Ranks 1 to 3 are on the podium and **not** repeated in the list; the list starts at rank 4 (17 rows with `rank_top_rows` 20).

Block 904 x 352 (16 px air above the tallest column, the three columns bottom-aligned on y 352). Three columns of 288, 20 apart, in the order **2nd, 1st, 3rd** (left to right). A column, bottom to top:

| Part | 1st | 2nd | 3rd |
| --- | --- | --- | --- |
| Step `podium_1` / `podium_2` / `podium_3` (picture, fixed box) | 288 x 120 | 288 x 90 | 288 x 70 |
| Value (the score as `UiFormat.score`, or the stars with the 40 px star icon), 40 shrinking in steps of 2 to 30 to fit 272, centred, 8 above the step | 48 tall | 48 | 48 |
| Name (the service's display name, "Player" when empty, one line ending with an ellipsis in 272), 36 navy, centred | 44 tall | 44 | 44 |
| Medal `medal_1` / `medal_2` / `medal_3` with the numeral drawn over it in navy (`RANK_MEDAL_FONT`, so the medal is never the only cue), 4 above the name | 112 x 112 | 96 x 96 | 96 x 96 |

Column heights: 1st 336, 2nd 290, 3rd 270; the 1st stands highest, as a podium does. **Names only**: no avatar, no picture of a player, no row of a profile (README 4.3, m4 5.8.9). **The player on the podium** (`is_player` on rank 1 to 3): a `rank_own` plate (nine-patch, 288 x 100) is drawn behind the column's name and value, the same mark as the pinned own row and the player's list row (7.4); the name stays the service's display name ("You" is only on the pinned row) and the pinned row shows the same rank and value, so the two agree. A tap on a column does nothing (a row is not a button, m4 5.8.5).

### 7.4 Rows and the own row

List rows 904 x 120 (`RANK_ROW_HEIGHT`), plates `rank_row` (odd index) and `rank_row_alt` (even index) nine-patches, margins 24, replacing the flat `CREAM` / `CREAM_SHADE` tints. Columns, formats, the ellipsis, the value-shrink rule, "1M+", the dash: unchanged (m4 5.8.5). With no podium (fewer than 3 rows) ranks 1 to 3 show the medal (`medal_n` 96 x 96 with the numeral) in the rank column, centred on the row, as today.

**The own row** is the brightest element of the screen: the pinned slot (952 x 136) on `rank_own` (nine-patch, margins 32: the bright gold plate with the `GOLD_DARK` outline baked in), "You", the rank and the value as today; the player's row in the list (rank 4 to 20) on the same `rank_own` plate at 904 x 120. So the pinned row and the list row carry **the same mark** (README 4.4); `outlined()` is true for both. No other row, chip, tab or button is gold except the Sign in button, which never shows together with the own row.

### 7.5 Chips and tabs (the new tab style)

Chips (304 x 136) and tabs (468 x 136) on `tab_plate` / `tab_plate_on` (nine-patch, margins 40): the selected one on `tab_plate_on` (gold) with its label 44 (chips) or 52 (tabs) **navy**; the others on `tab_plate` (blue) with the label **white, outline 5 navy**. The state is told by the plate and the label colour together; the selected one is also the one the caption names. `is_selected()` on the button replaces the `PrimaryButton` / `SecondaryButton` variation switch. Taps, the stale retry on the selected one, focus order and neighbours: unchanged.

### 7.6 States (m4 5.8.6, each with its own creature and a soft scene)

Inside the panel, replacing the creature on the empty plate: `state_scene` (a soft sandy seabed with light, alpha edges) in a 760 x 400 box centred in the panel's inner width; the state's creature (base and open eyes, as today, **no bubble**) in a 260 x 260 body box centred on the scene's x and on its 52 % height, bobbing +/- 6 px over 3 s (still under Reduce Motion); the message (`FONT_BODY` navy, wrapping, centred) 24 below the scene; the second line (`FONT_CAPTION`) 12 below it when there is one. The stack is centred vertically in the panel. Creatures per state unchanged (`STATE_CREATURES`): Empty octopus, Signed out turtle, Offline crab, Error puffer. Texts unchanged (m4 5.8.11). Controls per state unchanged: Try again (`button_back`, in the own slot) for Offline and Error; Sign in (`home_play`) for Signed out; Loading keeps the skeleton and no scene.

## 8. Motion

Tokens in `UiTokens` / `UiMotion`, not in the data file. At most 16 particles in any effect. Reduce Motion: no pop, no rise, no sparkle, no stagger, no bob; a plain fade where a fade is listed.

| Motion | Rule |
| --- | --- |
| **Card select** (Skins) | the newly selected card scales 1.0 to 1.06 to 1.0 in 0.15 s (`SHOP_BOUNCE_PEAK`, `SHOP_BOUNCE_S`); the stage content cross-fades 0.15 s (m6 12.1, unchanged) |
| **Equip pop** | `badge_equipped` on the newly equipped card scales 0 to 1.15 to 1.0 in 0.25 s (`SKIN_POP_S`); the previous card's seal fades out in 0.15 s; the action button swaps to Equipped at once |
| **Purchase pop** (Skins) | the stage pops (`UiMotion.pop`, 1.08 in 0.25 s, unchanged), the card plays the equip pop, 8 `sparkle` sprites (48 px box, scale 0.6 to 1.0) leave the card's centre at 8 evenly spaced angles over 140 px in 0.5 s while fading, freed at the end; the pill counts 0.3 s; `coin` at 1.25, unchanged |
| **Purchase pop** (Shop) | the card bounces 1.06 in 0.15 s (unchanged); the pip that turns on scales 0 to 1.2 to 1.0 in 0.2 s; the Buy button swaps to its new state at once; the pill counts 0.3 s |
| **Podium entry** | once per opening of the screen, the first time a list with a podium is shown: the columns rise 40 px into place while fading 0 to 1, ease-out, 0.2 s each, in the order 3rd, 2nd, 1st, 0.08 s apart; each medal scales 0 to 1.1 to 1.0 over 0.25 s as its column lands; 0.6 s in all. A later list (another chip or tab, a retry) shows the podium with the row fade only |
| **List fade** | rows fade 0.15 s, the first 8 staggered 0.03 s (unchanged; the podium counts as the first) |
| **State scene bob** | +/- 6 px over 3 s, sine, `_process` |
| **Stage creatures** | 3.1; `tank_light` drifts as Phase 2 (+/- 16 px over 7 s, alpha 0.5 to 0.8 over 5 s) |
| Rays | as Home (24 px, 9 s; alpha 0.55 to 0.80, 6 s), all three screens |
| Pressed, shake, toast, coin count, chest bounce, skeleton pulse, replay | unchanged (`PRESS_SCALE` 0.95 / 0.06 s, 12 px / 0.15 s, 0.3 s, `COIN_ICON_BOUNCE`, 0.4 to 0.7 over 1.2 s, `skin_preview_replay_reset_s`) |

**While a screen is hidden** (`close()`, `visible` false, not in the tree): every tween above is killed, the stage's `_process` (bob) and blink are off, the state scene's bob is off, the effect replay is freed (`release`, today), the rays stand; no timer, no sound, no redraw. The ambient ones (rays, `tank_light`, bobs) start again on `open()`; the podium entry replays only under its own rule (once per opening).

## 9. Old rules replaced

A one-line pointer to this part sits at each of these rules.

| Document | Section | Old value | New value |
| --- | --- | --- | --- |
| m6-design.md | 3.3 The Skins screen | header y 0 to 150, a glass panel about y 170 to 1300, round chips, Back secondary and a gold action | 2.1 and 2.2: ribbon and pill, the stage, `tab_plate` tabs, `button_back` and the Home-style action; the texts and the one-step Back stay |
| m6-design.md | 6.1 Card states, look column | gold ring and small check; Normal; greyed; silhouette and lock; small "new" mark | 4.1: plates, seals, state lines |
| m6-design.md | 7.1 Creature set | bubbles of 128 px in the 4-4-3 grid | 3.1: no bubble, body box 136, cells of 222 x 222 to 300, bob and blink; the grid and the 1.6x tap stay |
| m6-design.md | 12.1 Select a card, Equip | cross-fade and a small pop; the gold ring moves | part 8: the card pop, the seal pop |
| m2-design.md | 3.6 States of the Buy button | greyed with the price in the short colour; full is a check in place of the price | 6.5: the caption "Buy", "Can't afford", "Full" before a tap, plus the row; the behaviour of a tap unchanged |
| m2-design.md | 8.3 Shop | header "Shop" and the pill; cards about 952 x 270 with "Owned 2/3"; Back | 6.1 to 6.6: ribbon, cards 952 x 300 with the pips, no close button |
| m4-design.md | 5.8.3 Layout | header, caption and panel at fixed y; `ModalPanel`-style plate; gold plate / glass tabs | 7.1 and 7.2: the same stack from S_top and S_bot, `panel_cream`, `tab_plate` chips and tabs |
| m4-design.md | 5.8.5 Rows and the own row | medal disc in the rank column; even rows `CREAM_SHADE`; own row a gold-outlined `GOLD_LIGHT` plate | 7.3 and 7.4: the podium for ranks 1 to 3 when at least 3 rows, `rank_row` / `rank_row_alt`, `rank_own` on both own rows |
| m4-design.md | 5.8.6 States | "a creature picture" on the panel | 7.6: `state_scene` with the creature, the same texts and controls |
| m4-design.md | 5.8.10 Look and feel: Style, Medals | `CREAM`/`NAVY` flat plates, `PrimaryButton`/`SecondaryButton`; token-drawn medal discs | 7.1 to 7.5: the Phase 2 and 3 art; `medal_1` to `medal_3` with the numeral drawn over |
| m4-design.md | 6.7 Daily chest, the strip's place | "under the header" | 6.1: in its slot directly above the cards, which still never move |

### Code values and tests that change with them

Tokens in `ui_tokens.gd`: retired `SKIN_PREVIEW_MIN_HEIGHT` (520, replaced by the table 2.2), `SKIN_PREVIEW_RADIUS` (the frame's 48 is a clip, not a drawn plate), `SKIN_CHIP_GAP` 28 to 20, `SKIN_ACTION_MIN_WIDTH` 300 to 628, `SKIN_CARD_PICTURE` 140 to the 176 x 148 box; `SHOP_CARD_HEIGHT` 270 to 300, `SHOP_ICON` 150 to 160; new: the stage lens height 1100, the grid body box 136, the cell bounds 222 and 300, the pip 28 and gap 8, the podium boxes of 7.3, `RANK_STATE_SCENE` 760 x 400. Kept: `SKIN_CARD` 232 x 280, `SKIN_CARD_GAP` 24, `SKIN_CHIP` 136, `SKIN_CHIP_ICON` 80, `SHOP_BUY` 260 x 136, `RANK_*` sizes (120, 136, 170, 260, 304, 468, 184, 96), the motion tokens. `RankingScreen` and `RankingRow` keep the no-literal rule (test at 545): the new boxes are tokens, the art is `preload` paths.

| Test file | Lines (main `a091cc2`) | Old assertion | New assertion |
| --- | --- | --- | --- |
| `test_skins_screen.gd` | 229 to 257 | stacked without overlap at three sizes; preview at least 520; chips at >= 0.64 H, strip and bar at >= 0.70 H; bar above H - 32 | the rectangles of 2.2 (+/- 2) at the 8 sizes (adds 1440 x 1920 and the insets); the bar ends at S_bot; the 0.64 and 0.70 rules go (with insets the tabs start at 0.63 H), the rest kept |
| same | 260 to 268 | the preview grows by > 400 then > 200 | the stage grows by exactly 480 and 720 (2.2) |
| same | 299, 344 | `ring_visible()` and `check_visible()` on the equipped card | `seal_visible()` (`badge_equipped`) and the state line's icon; `ring_visible()` goes |
| same | 360 to 364 | the Can't-afford card `is_greyed()` (modulate) | its plate is `card_plate_locked` and its picture is at 0.78 alpha; `COIN_SHORT` on both kept |
| same | 410 to 413, 433 to 435 | lock, silhouette, condition, progress; the New mark | kept; the progress reads from the `book_chip`, the New mark is `badge_new` |
| same | 442 to 470 | bubble diameter 128, equal radii, the 4-4-3 grid, enlarged stays in the panel | body box 136 x 136 (+/- 10 %), `BubbleBack` / `BubbleFront` hidden, the grid of 3.1 (cells 222, row height 277 or 300), enlarged stays in its cell |
| same | 284 | chips icon only with a tooltip | kept |
| `test_shop_and_menu_m2.gd` | 284, 344, 390 | `owned_text()` "Owned 1/3" | "1 / 3" (the caption "Owned" is its own label); plus `pips_on()` 1, 2, 3 |
| same | 296 to 330 | cards >= 270 at three sizes; close button 132 and clear of the pill; `Panel/Banner` below the top row | the rectangles of 6.2 (+/- 2) at the 8 sizes; no close button (`close_button()` goes); the ribbon at S_top; Buy centre below 0.30 H kept |
| same | 388, 389 | Full: `text` "" and the check icon | Full: caption "Full", `state_owned` icon, `can_buy()` false, a tap refused (kept); the price `text` of OK and NOT_ENOUGH_COINS kept ("60") |
| same | 427 to 429 | the close button is Back | removed; Back and Android Back kept (423 to 434) |
| `test_ranking_ui.gd` | 219 to 290 | panel at y 220, own row at H - 672, chips 304 x 136, tabs 468 x 136, Back 952 x 136 at H - 56, Sign in 184 directly above Back; Total stars +160; +480 / +720 to the panel | the same values from S_top and S_bot at the 8 sizes (7.2); everything else kept |
| same | 295 to 343 | 20 rows, `has_medal()` on the first 3, even rows `CREAM_SHADE` | with the stub's 20 rows: a podium (`podium()` with 3 columns in the order 2, 1, 3, names and values) and 17 rows from rank 4; `rank_row` / `rank_row_alt` alternate; with a stub answer of 2 rows: no podium and medals in the rows |
| same | 348 to 371 | each medal centred on its row inside the list at scroll 0 | each medal centred on its podium column, the podium inside the list at scroll 0 |
| same | 374 to 403 | own row `GOLD_LIGHT`; the player's list row outlined (rank 6 is `rows[5]`) | own row on `rank_own`; the player's row (rank 6 is `rows[2]` under the podium) on `rank_own`, `outlined()` true on both; the pinned row's rank and value kept |
| same | 414 to 459 | the state texts and controls | kept; adds: the `state_scene` visible and the state's creature for Empty, Signed out, Offline, Error; none in Loading and List |
| same | 565 to 573 | the panel's `StyleBoxFlat` `CREAM` / `NAVY`; `PrimaryButton` on the selected tab and chip | the panel draws `panel_cream`; `is_selected()` true on exactly the selected tab and chip, their plate `tab_plate_on` |
| same | 529 to 542 | the Test data chip right of the title | kept (right = cx + 500) |
| `test_leaderboard_ui.gd` | all | the cup, the toasts, the switch | unchanged |

A test is never deleted only to pass; each changes with the rule it checks.

## 10. Art table (`assets/ui/art/phase3/`)

| File | Goes where | Box | Kind |
| --- | --- | --- | --- |
| `stage_creatures` | Skins stage, Creatures tab, layer 1 | 952 x 1800, bottom-anchored, top-cropped; open water with a reef floor and light, no creature drawn in | picture |
| `stage_pools` | Skins stage, Pools tab, layer 1 | 952 x 1800, same rule; deep water, shows above the pool's rim on the tallest stage | picture |
| `stage_effects` | Skins stage, Effects tab, layer 1 | 952 x 1800, same rule; dark deep water, shows above and below the lens | picture |
| `tab_creatures`, `tab_pools`, `tab_effects` | tab icons (replace `assets/ui/art/m6/chip_*.svg`); on `tab_plate` / `tab_plate_on` | 80 x 80 | picture, full colour |
| `badge_equipped` | the seal of the equipped card (64); the state line (44); the action button (56) | 64 x 64 | picture |
| `badge_owned` | the state line of an owned card | 44 x 44 | picture |
| `badge_new` | the corner of a new card | 96 x 40 | picture (a corner ribbon with the word "New") |
| `shop_card` | the three Shop cards | 952 x 300 | nine-patch, margins 48 |
| `shop_icon_pop`, `shop_icon_shrink`, `shop_icon_wave` | the card icons (replace `assets/ui/icons/powerups/powerup_*.svg` on the cards only; the HUD keeps its icons) | 160 x 160 | picture |
| `pip_on`, `pip_off` | the owned pips | 28 x 28 | picture |
| `chest_strip` | the daily chest strip plate | 952 x 150 | nine-patch, margins 48 |
| `podium_1`, `podium_2`, `podium_3` | the podium steps | 288 x 120, 288 x 90, 288 x 70 | picture (fixed boxes) |
| `medal_1`, `medal_2`, `medal_3` | the podium medals (112 for 1st, 96 for 2nd and 3rd); the rank column with no podium (96) | 96 x 96 | picture; the numeral is drawn over by code |
| `rank_row`, `rank_row_alt` | the list rows | 904 x 120 | nine-patch, margins 24 |
| `rank_own` | the pinned own row (952 x 136), the player's list row (904 x 120), the player's podium mark (288 x 100) | as listed | nine-patch, margins 32 |
| `state_scene` | the four state pictures | 760 x 400 | picture with alpha |
| Reused from `assets/ui/art/phase2/`: `title_ribbon`, `tank_frame2`, `tank_light`, `tab_plate`, `tab_plate_on`, `card_plate`, `card_plate_selected`, `card_plate_locked`, `book_chip`, `state_lock`, `state_owned`, `panel_cream`, `button_back`, `button_back_pressed`, `sparkle` | parts 2 to 7 | as in Phase 2 | |
| Reused from `assets/ui/art/home/`: `home_backdrop_far`, `home_rays`, `home_seabed`, `home_coin_pill`, `home_play`, `home_play_pressed` | part 1, 2.1, 5, 6.5, 7.1 | as on Home | |
| Kept from before: `assets/ui/art/m4/chest.png` (the chest, 112), `assets/ui/icons/m2/coin_small.svg` (the coin, 44 and 56), `assets/ui/art/star.svg` (the star, 40 and 48), the creature PNGs of `assets/creatures/` and `assets/skins/` | 6.3, 4, 5, 6.5, 7.3, 7.6 | | |

Budget (README 5): the sum of the phase's files at most 4 MB on disk; no texture over 2048 px on a side; the three stages are 952 x 1800 (6.9 MB of texture memory each at RGBA), one resident at a time.

## 11. Acceptance criteria

"Sizes" is 1 above. Rectangles are `get_global_rect()` after the layout settled (0.4 s after opening). The stub of m4 5.8.7 is the data source of the Ranking checks.

**Skins layout and stage**
- **R1** At every size the rectangles of 2.1 and 2.2 hold (+/- 2 px): top bar, stage, tabs, strip, bar; the stage is the largest element by area; the stack is 596 tall and ends at S_bot; the stage grows by 480 at 2400 and 720 at 2640.
- **R2** No two of these intersect at any size: ribbon, coin pill, stage, each tab, the strip, Back, the action button. Inside a card, the picture (14 to 162), the name (170 to 210) and the state line (218 to 266) or the locked condition (212 to 272) do not overlap. Every control is at least 136 px in both directions; the cards are 232 x 280; the tabs 136 x 136.
- **R3** The stage shows `stage_<tab>` for the selected tab, bottom-anchored and never stretched (at 1796 the top 4 px are cropped; at 896 the top 904), clipped to radius 48, under `tank_frame2`; `tank_light` is present on Creatures only; layers 1, 2 and 4 ignore the mouse; a tap on the stage reaches the content.
- **R4** Creatures: all 11 of the selected set, `BubbleBack` and `BubbleFront` hidden, each body box 136 x 136 (+/- 10 %), at the cell centres of 3.1 (row height 277 on the 896 stage, 300 on the others, the block centred); a tap squashes and enlarges to 1.6 inside its cell; a second tap sets it back; the bob is at most 6 px over 5 s of frames; under Reduce Motion no creature moves or blinks.
- **R5** Pools: the tableau, the seven pieces and three specials of `data/skins.json` at k = 952 / 1080, anchored to the stage's bottom; `stage_pools` lies behind it. Effects: the lens is 952 x min(stage, 1100), centred, with the 6 px navy outline; the close-up's window, zoom, automatic replay, tap replay and cue rules of m6 7.1 and 12.1 pass unchanged (the existing tests of `test_skins_screen.gd` 495 to 663 stay green with the lens as the window).
- **R6** Equipping the other creature set changes the textures of the stage's creatures and the pool's pieces, as today; the equipped set is what Home and the Book read (test 694 kept).

**Skins tabs, cards, action**
- **R7** The selected tab is the only one with `tab_plate_on` and the only icon at scale 1.0; the icons are `tab_creatures`, `tab_pools`, `tab_effects`; the first tab on opening; tooltips and categories with content as today.
- **R8** Each row of 4.1 shows its plate, seal or corner, and state line: Equipped has `badge_equipped` at the top right and in the state line; Owned has `badge_owned` and no seal; For sale the coin and the price in navy; Can't afford `card_plate_locked`, the picture at 0.78 alpha, the price in `COIN_SHORT`; Earned locked `card_plate_locked`, the silhouette, the lock, the `book_chip` with "n / m" and the condition of at most 24 characters at y 212, 60 tall, below the name; New has `badge_new` at the top left until selected once. No card shows two of: `badge_equipped`, `badge_new`, the lock.
- **R9** Exactly one card shows the selected look at a time: `card_plate_selected`, or the gold outline on a `card_plate_locked` card; it is the card the stage shows; a tap on a card selects only (buys and equips nothing; test 306 kept).
- **R10** The action button's state table of part 5 holds: Equip and Buy on `home_play` and pressable; Equipped on `panel_cream` with `badge_equipped`, `disabled`; Can't afford on `card_plate_locked`, pressable, the price in `COIN_SHORT`, a tap shows "Not enough coins" and shakes the pill and spends nothing; Locked on `card_plate_locked` with `state_lock`, `disabled`, the condition. `is_gold()` is true only for Equip and Buy. Buy spends the price in one write, equips and counts the pill 0.3 s (tests 329 to 374 kept with the plate read-outs).
- **R11** Text sizes equal part 4 and 5 and none on the Skins screen is under 24 (the chip's 24 is the smallest); the state line fits the fit rule of part 4: icon 44 kept, text 40 shrinking in steps of 2 to no less than 28 so that icon + 8 + text is inside the 208 inner width on one line, never clipped or wrapped ("Equipped" renders at 34); `COIN_SHORT` on cream and on the hatched plate is at least 4.5 : 1 from the token values.

**Shop**
- **R12** At every size the rectangles of 6.1 and 6.2 hold (+/- 2 px): top bar, strip slot, three cards, Back; the cards are 952 x 300; the stack is 1282 tall and ends at S_bot; Back is the lowest control.
- **R13** No two of these intersect: ribbon, coin pill, the strip (when drawn), each card, Back; inside a card the icon, the name, the effect, the owned line and the Buy button do not intersect; the Buy button is 260 x 136 and lies inside its card; there is no close button (`close_button()` does not exist; no `IconButton` on the screen).
- **R14** Each card shows its icon (`shop_icon_*`), name, effect text (unchanged texts, one line at 28 or more), the owned line "Owned" + "n / cap" + cap pips with n on, for n = 0, 1, 2, 3 and cap read from `powerup_max_held` (changing it in a test copy changes the pip count).
- **R15** The Buy button shows its state **before any tap**: OK on `home_play` with "Buy" and the price; NOT_ENOUGH_COINS on `card_plate_locked` with "Can't afford" and the price in `COIN_SHORT`; INVENTORY_FULL on `panel_cream` with "Full", `state_owned` and "n / cap". `text` is the price for OK and NOT_ENOUGH_COINS. A tap on each does what it does today (buy; shake and `buy_refused`; shake and `buy_refused`), with the same coins and counts after (tests 332 to 401 kept).
- **R16** The strip is drawn exactly when today's rule draws it, in its slot of 6.1, with the chest, "Daily chest" and the Watch button 520 x 136; when it is not drawn the cards are at the same rectangles; the claim count-up, bounce and fade are unchanged.
- **R17** Back and Android Back return to the opener (Home, Game Over, Level fail) with the balance kept; opened from Home's "+" and tile as today; the Shop's backdrop covers the screen beneath.

**Ranking**
- **R18** At every size the rectangles of 7.1 and 7.2 hold (+/- 2 px) on Best score with chips; Total stars moves the panel's bottom and the own slot down 160 and nothing else; Signed out draws no own slot, chips or tabs, Sign in 952 x 184 at S_bot - 344 and the panel's bottom at S_bot - 368; the panel height grows by 480 and 720.
- **R19** The ribbon reads "Ranking"; the Test data chip (`book_chip`, 200 x 56, right = cx + 500) shows in a debug build only and lies right of the ribbon; the caption line shows the board's caption and "Not up to date" only when stale (texts unchanged).
- **R20** With the stub's 20 rows the list shows a podium block 904 x 352 at scroll 0 with three columns in the order 2nd, 1st, 3rd (x 0 to 288, 308 to 596, 616 to 904 of the inner width), steps 120 / 90 / 70, medals 112 / 96 / 96 with the numerals "1", "2", "3", the names and values of ranks 1 to 3, and 17 rows from rank 4 under it; the podium scrolls with the rows and the last row is reachable. With a stub answer of 2 rows there is no podium and ranks 1 and 2 show their medal in the row. With 3 rows: a podium and an empty list.
- **R21** No column of the podium holds a texture other than its step, its medal and the `rank_own` mark; no avatar or image URL is requested (the service interface is unchanged).
- **R22** Rows alternate `rank_row` and `rank_row_alt`; the pinned own row and the player's list row (and the player's podium column when rank 1 to 3) all show `rank_own` and `outlined()`; no other row shows it; the pinned row's rank and value equal the player's (rank 6 after a 50 000 submission, "–" with no entry; tests 374 to 403 kept with the new indices).
- **R23** Exactly one chip and one tab have `is_selected()` and `tab_plate_on`; the others `tab_plate`; the selection, the stale retry and the focus chain pass today's tests (611 to 642 kept).
- **R24** Each of Empty, Signed out, Offline and Error shows `state_scene`, its own creature (octopus, turtle, crab, puffer; `BubbleBack` and `BubbleFront` not drawn) and its texts; Loading shows the skeleton and no scene; List shows neither; Try again (`button_back`) in the own slot for Offline and Error; Sign in (`home_play`) for Signed out (tests 414 to 459 kept).
- **R25** The row and value formats, the ellipsis, the shrink to `FONT_CAPTION`, "1M+", the six-digit rank, the dash: unchanged (tests 295 to 343 kept on the 17 rows and the own row).
- **R26** `RankingScreen`, `RankingRow`, the podium and the medal scripts have no colour, font-size or size literal (test 545 kept); every new box is a `UiTokens` token.

**Motion**
- **R27** Selecting a card scales it to 1.06 and back within 0.15 s; equipping pops the seal on the new card (scale returns to 1 within 0.25 s) and fades the old one; buying on Skins spawns 8 sparkles gone within 0.6 s and at most 16 particle nodes exist at any moment; buying on the Shop pops the new pip within 0.2 s.
- **R28** The podium entry plays once per opening: the columns' alpha goes 0 to 1 and their position moves 40 px, 3rd first, 1st last, all settled within 0.7 s; selecting another chip and back shows the podium with no rise; reopening the screen plays it again.
- **R29** After `close()` no looping tween of any of the three screens is valid (rays, light, bobs, sparkles, podium, pulse, fade); the stage's `_process` is off; after `open()` the ambient motion runs. Under Reduce Motion none of the part 8 pops, rises or sparkles run and the bobs stand still.

**Scope and delivery**
- **R30** `git diff` of the build touches no `scripts/game/**`, no save code, no `project.godot`, no `data/**` (no price, cap, key or preview position changes), no screen outside Skins, Shop and Ranking, and no `LeaderboardService` method; the whole suite passes with only the test changes of part 9.
- **R31** The sum of the phase's art files on disk is at most 4 MB; no texture over 2048 px; the old files `assets/ui/art/m6/chip_*.svg`, `card_equipped_ring.svg`, `card_equipped_check.svg` and `assets/icons/close.svg`'s use on the Shop are removed from the three screens (the files may stay if another screen uses them).
- **R32** Screenshots at the 8 sizes of the three screens (Skins: each tab with Classic selected, a Can't-afford card, a locked earned card, a New card; Shop: the strip drawn and not, a Full and a Can't-afford button; Ranking: the list with the player at rank 6, the player at rank 2, Signed out, Empty, Offline, Loading) are attached to the PR.

## 12. Not verified

- Nothing here was run: no build, no screenshot, no test. The rectangles are arithmetic on the symbols of part 1 and the tokens of main `a091cc2`; the Ranking table matches m4 5.8.3's "about" values at T/B 0/0 because that stack was 24-spaced already.
- Boxes of part 10 are this document's; a file of another aspect is fitted. Whether `tank_frame2`'s inner radius (48) matches the stage clip to the pixel is a build check (Phase 2's P4 holds the same for the tank).
- The body box 136 of 3.1 keeps the 1.6x enlarge inside a 222 cell by 4 px; if the measured body of a set runs wider than its `base` opaque rectangle suggests (the eyes layer), the build may lower the box to 130, not the cell or the 1.6.
- The contrast of `COIN_SHORT` on `card_plate_locked`'s hatch and of white-with-outline on `tab_plate` depend on the Phase 2 art; the designer computed neither on the files.
- The 4 MB budget is not measured on any file.
- The Shop's spare water above the stack is 258 px at the shortest size and up to 1158 px at 2640 without insets; it is decoration (backdrop and rays) on purpose, as the Book's spare water, and was not judged on a render.
