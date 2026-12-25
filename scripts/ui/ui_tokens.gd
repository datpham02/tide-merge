class_name UiTokens
extends RefCounted
## Design tokens of the M1 UI (SOU-111, "premium casual cartoon" redesign).
## Every colour, size, radius and spacing the screens use is named here, and
## `assets/ui/theme.tres` repeats the same values (a test keeps them in step).
## No screen or component hard-codes a colour or a size. Pixels are at the
## 1080 px base width (about 2.6 px per dp on a phone).

# --- Colours -----------------------------------------------------------------
const OCEAN_CYAN: Color = Color("#6FE3EF")
const OCEAN_BLUE: Color = Color("#2AA6E0")
const DEEP_OCEAN: Color = Color("#0E4FA6")
const DEEP_OCEAN_DARK: Color = Color("#0A2E70")
const SKY: Color = Color("#8EDBFF")
const SKY_LIGHT: Color = Color("#D6F4FF")
const CREAM: Color = Color("#FFF3D6")
const CREAM_SHADE: Color = Color("#F1DDB0")
const GOLD: Color = Color("#FFC531")
const GOLD_LIGHT: Color = Color("#FFE27A")
const GOLD_DARK: Color = Color("#D98A0C")
const PURPLE: Color = Color("#7C4FD9")
const PURPLE_DARK: Color = Color("#5731AE")
const NAVY: Color = Color("#2B2D42")
const SCORE_OUTLINE: Color = Color("#17306E")
const SOFT_GREEN: Color = Color("#4CCB5A")
const SOFT_GREEN_DARK: Color = Color("#2E9E3C")
## Light enough that the navy icon glyphs keep a contrast above 4.5:1.
const BLUE_BUTTON: Color = Color("#7BCBF7")
const BLUE_BUTTON_DARK: Color = Color("#3C90DB")
const WOOD: Color = Color("#B9753A")
const WOOD_DARK: Color = Color("#8B531F")
const WOOD_LIGHT: Color = Color("#D9974F")
const SAND: Color = Color("#F3D690")
const SAND_DARK: Color = Color("#D9B26A")
const CORAL_PINK: Color = Color("#FF7A8A")
const CORAL_PURPLE: Color = Color("#A66BE0")
const SEAWEED: Color = Color("#2FA86B")
const STARFISH: Color = Color("#FF9A4D")
const WHITE: Color = Color("#FFFFFF")
## Switch track when off.
const GREY_OFF: Color = Color("#B9BDC9")
## Dim behind a modal: dark ocean blue at about 50 %.
const DIM: Color = Color(0.03, 0.14, 0.34, 0.5)
## Soft shadow under panels and buttons.
const SHADOW: Color = Color(0.168627, 0.176471, 0.258824, 0.35)

# --- Type scale (four sizes) ----------------------------------------------------
## SOU-269 (Board, 2026-12-24): the font is Baloo 2 (assets/ui/FONT.md), which looks
## smaller than Fredoka at one size. Every text size below with room in its plate is
## about 1.08x its Fredoka size (even sizes stay even); minimums and the sizes of tight
## plates (badges, chips, tags, card state lines, 48 px lines, the Board floors of the
## Shop card) keep their Fredoka value. Sizes quoted in the comments are the spec's.
const FONT_DISPLAY: int = 242
const FONT_TITLE: int = 90
const FONT_BODY: int = 62
const FONT_CAPTION: int = 46
## Button labels (chunky Baloo 2, ExtraBold): secondary and primary. The theme repeats
## these; change them here and there, never per button.
const FONT_BUTTON: int = 90
const FONT_BUTTON_PRIMARY: int = 104

# --- Lines, corners, shadow ----------------------------------------------------------
const BORDER: int = 6
const BORDER_THIN: int = 4
const OUTLINE_TEXT: int = 14
const OUTLINE_SCORE: int = 36
const RADIUS_S: int = 32
const RADIUS_M: int = 44
const RADIUS_L: int = 60
const RADIUS_PILL: int = 999
const SHADOW_OFFSET_Y: int = 8
## StyleBoxFlat shadow_size for panels. A large size (it was 28) grows the shadow's corner
## radius and shows as a second outline round each rounded corner; 1 keeps the shadow a
## clean copy of the panel shape, offset down by SHADOW_OFFSET_Y, fully under the border.
const SHADOW_SOFT_SIZE: int = 1
const SHADOW_OFFSET_Y_PRESSED: int = 2

# --- Spacing scale ----------------------------------------------------------------
const SPACE_1: int = 8
const SPACE_2: int = 16
const SPACE_3: int = 24
const SPACE_4: int = 32
const SPACE_5: int = 48

# --- Sizes ------------------------------------------------------------------------
## Smallest touch target: 48 dp at 2.75 px per dp.
const TOUCH_MIN: int = 132
const BUTTON_HEIGHT: int = 144
const BUTTON_HEIGHT_PRIMARY: int = 184
const ICON_BUTTON: int = 136
const TILT_BUTTON: int = 176
const ICON_S: int = 56
const ICON_M: int = 72
const ICON_L: int = 96
## Phase 4 banner (phase4-screens.md 1.1): a 720 x 160 picture over the panel's top
## edge, overlapping it by 80 (the drawn 700 x 170 sign and its 86 overlap are retired).
const BANNER_BOX: Vector2 = Vector2(720.0, 160.0)
const BANNER_OVERLAP: int = 80
const TOGGLE_TRACK: Vector2 = Vector2(144.0, 80.0)
## Pause button and Best pill share this height; the Next porthole is a circle.
const HUD_ROW: int = 136
const PORTHOLE: int = 208
## Menu rows (Pause buttons, Settings rows) share one height and one gap.
const ROW_HEIGHT: int = 140
const SECTION_GAP: int = 20

# --- Drop timer ring (SOU-118; drawn by SOU-119; spec in docs/art/style-sheet.md §17) -------
## Remaining time: gold, the HUD's "go" colour. Always drawn with a navy outline.
const RING_NORMAL: Color = Color("#FFC531")
## Last 1.5 s: deep orange (SOU-126), not red: red is the limit line. Never the only cue: the ring also pulses and gets wider.
const RING_WARNING: Color = Color("#FF7A00")
## Empty part of the ring: navy at 30 %, so it shows on light sky and on deep water.
const RING_TRACK: Color = Color(0.168627, 0.176471, 0.258824, 0.3)
## Outline on both sides of the track and of the sweep.
const RING_OUTLINE_COLOR: Color = Color("#2B2D42")
const RING_OUTLINE: int = 3
## Ring width and the gap between bubble rim and ring, at the smallest dropped
## piece (plankton) and at the largest (puffer); linear in the radius between.
const RING_WIDTH_MIN: int = 10
const RING_WIDTH_MAX: int = 16
const RING_GAP_MIN: int = 8
const RING_GAP_MAX: int = 12
## Warning pulse: the width grows by this fraction at the peak, once per period (s).
const RING_PULSE_GROW: float = 0.25
const RING_PULSE_PERIOD: float = 0.5
## Colour change into the warning (s).
const RING_WARNING_FADE: float = 0.1

# --- Main menu (SOU-122; spec in docs/art/style-sheet.md §18) ---------------------------------
## The level start card's Start button is as tall as the old menu Play (the Home Play
## of the revamp is HOME_PLAY, below; the start card is not Home and keeps 220).
const MENU_PLAY_HEIGHT: int = 220
## Space under the last button, above the gesture bar.
const MENU_BOTTOM_GAP: int = 56
## Rising bubbles and bobbing creatures on the menu (kept few: it is a phone).
const MENU_BUBBLES: int = 14
## Home revamp 7: each creature bobs at most this far (was 14).
const MENU_BOB_PX: float = 10.0

# --- Home revamp (SOU-228; docs/design/home-revamp/home-design.md, part 0 wins) ---------------
## The red "!" badge (6.1, 6.5); white "!" on it has a contrast of 5.0.
const BADGE_RED: Color = Color("#D62839")
## S_top = T + HOME_EDGE_TOP (1); S_bot = H - B - MENU_BOTTOM_GAP.
const HOME_EDGE_TOP: int = 24
## The top bar row: the Ranking button left, the coin pill right, in a 1000 px column (2.4).
const HOME_TOP_BAR: int = 120
const HOME_COLUMN: int = 1000
## Part 0.2: the Ranking button's art, 120 x 120 at the left of the top bar. Its touch
## area is the project's 48 dp minimum (TOUCH_MIN, 132): the same top left corner,
## reaching 12 px further right and down over empty water.
const HOME_RANKING: int = 120
const HOME_RANKING_HIT: int = TOUCH_MIN
## Coin pill (5): 400 x 96 plate, the number in x 100..300 of it, 52 px shrinking to 36.
const HOME_COIN_PILL: Vector2 = Vector2(400.0, 96.0)
const HOME_COIN_NUMBER_LEFT: int = 100
const HOME_COIN_NUMBER_RIGHT: int = 300
const HOME_COIN_FONT: int = 56
const HOME_COIN_FONT_MIN: int = 36
## The "+" (2.1 item 2a): a hit area at the pill's right end from S_top down, the 84 px
## icon centred at x 350 of the pill. 132 (TOUCH_MIN, the 48 dp rule every button keeps)
## rather than the spec's 120, which it contains.
const HOME_PLUS_HIT: int = TOUCH_MIN
const HOME_PLUS_ICON: int = 84
const HOME_PLUS_ICON_X: int = 350
## Logo block (2.1 item 3, 2.2): the 720 x 520 box, the gap above it and its share
## of the tall screens' extra height, and how far each part gives way on short ones.
const HOME_LOGO_BOX: Vector2 = Vector2(720.0, 520.0)
const HOME_G_TOP: int = 40
const HOME_G_TOP_MIN: int = 12
const HOME_G_TOP_MAX: int = 160
const HOME_G_TOP_SHARE: float = 0.3
const HOME_ZONE: int = 300
const HOME_ZONE_MIN: int = 210
const HOME_LOGO_SCALE_MIN: float = 0.85
## The bottom stack (2.1): Best, Play, Levels and the row hang from S_bot, 828 px in all.
const HOME_STACK: int = 828
const HOME_BEST: Vector2 = Vector2(600.0, 160.0)
## Part 0.3: the Best panel grows to at most this width before its number shrinks.
const HOME_BEST_MAX_WIDTH: int = 880
const HOME_PLAY: Vector2 = Vector2(880.0, 240.0)
const HOME_LEVELS: Vector2 = Vector2(880.0, 152.0)
const HOME_GAP_BEST_PLAY: int = 32
const HOME_GAP_PLAY_LEVELS: int = 32
const HOME_GAP_LEVELS_ROW: int = 36
## Type (6.1).
const HOME_BEST_CAPTION_FONT: int = 38
const HOME_BEST_FONT: int = 82
const HOME_BEST_FONT_MIN: int = 44
const HOME_PLAY_FONT: int = 120
const HOME_PLAY_ICON: int = 96
const HOME_LEVELS_FONT: int = 70
const HOME_LEVELS_ICON: int = 100
const HOME_CHEVRON: int = 56
const HOME_TILE_ICON: int = 80
## Best panel parts (6.2): the crown, the laurels and their inset from the panel edge;
## the art's cream area puts the caption row's centre at y 40 and the number's at y 94.
const HOME_CROWN: int = 40
const HOME_LAUREL: Vector2 = Vector2(64.0, 96.0)
const HOME_LAUREL_INSET: int = 28
const HOME_BEST_CAPTION_Y: int = 40
const HOME_BEST_NUMBER_Y: int = 94
## Pressed looks (6.3, 6.4): brightness and how far the art's body sinks.
const HOME_PRESSED_PLAY: float = 0.88
const HOME_PRESSED: float = 0.9
const HOME_SINK_PLAY: int = 12
const HOME_SINK: int = 8
## Red "!" badge (6.5): 48 px, its centre 12 px inside the owner's top right corner.
const HOME_BADGE: int = 48
const HOME_BADGE_INSET: int = 12
## Creatures (3, part 0.4 and 0.5): the whale's box, how far its bottom tucks behind the
## Best panel, the least gap to the logo, the smallest scale; the 12 px every box grows
## by for the keep-out.
const HOME_WHALE_BOX: Vector2 = Vector2(340.0, 290.0)
const HOME_WHALE_TUCK: int = 40
const HOME_WHALE_TOP_GAP: int = 16
const HOME_WHALE_SCALE_MIN: float = 0.75
const HOME_CREATURE_MARGIN: int = 12
## Part 0.6 (tall screens): the largest logo and whale, the most empty water in the centre
## column between the ribbon and the whale's top, and the room kept between two grown
## creature boxes stacked on one side (and between the upper ones and the logo).
const HOME_LOGO_SCALE_MAX: float = 1.25
const HOME_WHALE_SCALE_MAX: float = 1.3
const HOME_WATER_MAX: int = 200
const HOME_TALL_GAP: int = 8
## Decoration (2.5): splash box and gap above the Best panel, seabed and reef heights.
const HOME_SPLASH: Vector2 = Vector2(420.0, 80.0)
const HOME_SPLASH_GAP: int = 8
const HOME_SEABED_MAX: int = 220
const HOME_REEF_MAX: int = 1100
## Motion (7).
const HOME_LOGO_FLOAT_PX: float = 8.0
const HOME_LOGO_FLOAT_S: float = 4.0
const HOME_TILT: float = 0.04
const HOME_TILT_RATE: float = 1.3
const HOME_RAYS_DRIFT_PX: float = 24.0
const HOME_RAYS_DRIFT_S: float = 9.0
const HOME_RAYS_ALPHA_MIN: float = 0.55
const HOME_RAYS_ALPHA_MAX: float = 0.8
const HOME_RAYS_ALPHA_S: float = 6.0
const HOME_BADGE_PULSE_PEAK: float = 1.1
const HOME_BADGE_PULSE_S: float = 2.0

# --- Power-up tray (M2-09, SOU-143; m2-design.md 8.2) --------------------------------------
## Board decision 2026-12-05: one round power-up button (the touch minimum) under
## the Next porthole fans three slots out downward and to the left of it, into
## the water above the limit line. Each slot is at least 132 px.
const POWER_BUTTON: int = 132
const SLOT_SIZE: int = 132
## The fan: each slot's centre from the button's centre (px, y down), in the order
## Pop, Shrink, Wave: Pop is level with the button on its left, Shrink down-left,
## Wave straight below. Pop stays right of the widest drop timer ring (x 661 at
## 1080 px wide) and Wave ends above the highest the limit line reaches in the
## Tide variant (y 560 at 1920 px tall: the button's centre is at y 302).
const FAN_OFFSETS: Array[Vector2] = [Vector2(-205.0, 0.0), Vector2(-150.0, 140.0), Vector2(0.0, 185.0)]
const FAN_OPEN_S: float = 0.15
## An armed slot lifts this far (px) and gets a gold outline.
const SLOT_LIFT: int = 12
const SLOT_LIFT_S: float = 0.1
## Glass plate opacity (at most 70 %) and the dim of a slot with none left (40 %).
const SLOT_PLATE_ALPHA: float = 0.7
const SLOT_DIM_ALPHA: float = 0.4
## A greyed tray (Pause, the celebration, a sweep for the Wave slot).
const SLOT_GREY: Color = Color(0.72, 0.72, 0.78, 0.6)
## Icon drawn at this size in the plate (the art's live area is 75 % of it).
const SLOT_ICON: int = 104
## The power-up button's meter ring: width, steps, glow pulses per second.
const SLOT_RING_WIDTH: int = 12
const SLOT_RING_STEPS: int = 20
const SLOT_GLOW_HZ: float = 2.0
## White ring on a valid target: gap to the piece, width and pulse period (s).
const TARGET_RING_GAP: float = 8.0
const TARGET_RING_WIDTH: float = 6.0
const TARGET_RING_PULSE_S: float = 0.8
## Hint pill and toast slot: the box between the Best pill and the Next porthole.
## (The scene places it: 370 px wide, 106 px tall, 24 px under the screen top.)
const HINT_FONT_MIN: int = 30
const TOAST_RISE_PX: float = 24.0
const TOAST_IN_S: float = 0.25
const TOAST_HOLD_S: float = 1.6
const TOAST_OUT_S: float = 0.2

# --- Coins, menu row and Shop (M2-10, SOU-146; m2-design.md 8.1, 8.3, 8.6) --------------------
## Coin pill (menu, Shop): display only, at most 300 x 96 px.
const COIN_PILL_MAX: Vector2 = Vector2(300.0, 96.0)
const COIN_PILL_ICON: int = 64
const COIN_PILL_FONT: int = 60
## The pill's balance moves to a new value in these seconds: a purchase (9.1) and the
## return to the menu from an abandoned game (2.4).
const COIN_PURCHASE_COUNT_S: float = 0.3
const COIN_RETURN_COUNT_S: float = 0.6
## Menu row (8.1): three buttons of 296 x 140, 32 px apart (952 px in all), the icon
## above a short label. The label is smaller than FONT_BUTTON so "Settings" fits.
const MENU_ROW_BUTTON: Vector2 = Vector2(296.0, 140.0)
const MENU_ROW_GAP: int = 32
## Home revamp 9: 34, so the shared fitting starts two below it, at 32 (was 40).
const MENU_ROW_FONT: int = 36
const MENU_ROW_ICON: int = 64
## The Home "!" badge on Book, Levels, Tank and Skins (Home revamp 6.5; was a 40 px gold dot).
const NEW_DOT: int = HOME_BADGE
## Shop (8.3): card height, icon, Buy button, bounce of the card on a purchase.
const SHOP_CARD_HEIGHT: int = 270
const SHOP_ICON: int = 150
const SHOP_BUY: Vector2 = Vector2(260.0, 136.0)
const SHOP_BUY_FONT: int = 64
const SHOP_BUY_ICON: int = 56
const SHOP_BOUNCE_PEAK: float = 1.06
const SHOP_BOUNCE_S: float = 0.15
const SHOP_SHAKE_PX: float = 12.0
const SHOP_SHAKE_S: float = 0.15
## Buy button when it cannot buy: a grey plate (a tap shakes it), and the price in the
## "short" colour, dark enough to read on the grey (contrast above 4.5:1).
const BUY_GREY: Color = Color("#D5D8E2")
const BUY_GREY_DARK: Color = Color("#9AA0B4")
const COIN_SHORT: Color = Color("#B3122E")
## The coin icon's bounce on each count-up step (Game Over and the level results).
const COIN_ICON_BOUNCE: float = 1.15
const COIN_ICON_BOUNCE_S: float = 0.1

# --- Ocean Book (M2-11, SOU-147; m2-design.md 4, 8.4; style sheet 20.5, 20.6) ----------------
## List (8.4): a 3-column grid of 296 x 296 cards, 32 px apart (3 + 3 + 3 + 2).
const BOOK_COLUMNS: int = 3
const BOOK_CARD: int = 296
const BOOK_GAP: int = 32
## Radius of the bubble on a card (its diameter leaves room for the name under it).
const BOOK_CARD_RADIUS_PX: float = 94.0
const BOOK_CARD_NAME_FONT: int = 42
const BOOK_CARD_NAME_FONT_MIN: int = 30
## "New" seal and lock plate on a card; the lock sits on a light plate (the lock
## glyph is navy, like the silhouette, so it never sits straight on it).
const BOOK_SEAL: int = 64
const BOOK_LOCK_PLATE: int = 68
const BOOK_LOCK_ICON: int = 44
## Page (8.4): the picture box (about 560 px) and the bubble radius inside it.
const BOOK_PAGE_PICTURE: int = 560
const BOOK_PAGE_RADIUS_PX: float = 250.0
const BOOK_PAGE_ICON: int = 48
## Arrows left and right: at least 136 px, as every thumb target of the screen.
const BOOK_ARROW: int = 136
## A horizontal drag of at least this many px (1080 base) changes the page.
const BOOK_SWIPE_MIN_PX: float = 120.0
## The fact is at most two lines: it starts at FONT_BODY and shrinks to FONT_CAPTION.
const BOOK_FACT_MAX_LINES: int = 2
## Toast (4.4): the slot is 370 x 106; the picture, the "NEW" line with the name, the "+N".
const BOOK_TOAST_PAD: int = 10
const BOOK_TOAST_PICTURE: int = 76
const BOOK_TOAST_RADIUS_PX: float = 34.0
const BOOK_TOAST_NAME_FONT: int = 40
const BOOK_TOAST_NAME_FONT_MIN: int = 26
const BOOK_TOAST_NEW_FONT: int = 30
const BOOK_TOAST_COIN_ICON: int = 36
const BOOK_TOAST_COIN_FONT: int = 32
const BOOK_TOAST_COIN_W: int = 78

# --- Levels (M3-08, SOU-161; m3-design.md 7.1 to 7.3, 7.8; style sheet 21) ----------------------
## Home Levels button (Home revamp 2.1, 6.4: 880 x 152, 32 px under Play; was 952 x 180
## at 56 % of the height).
const LEVELS_BUTTON_HEIGHT: int = 152
const LEVELS_BUTTON_ICON: int = 96
const LEVELS_TOTAL_FONT: int = 48
const LEVELS_TOTAL_STAR: int = 52
## Map (7.2): the panel is the content width, 952 px; nodes are round 136 px buttons
## 32 px apart; the star slots under a cleared node are 44 px (the 48 px art, scaled).
const LEVEL_PANEL_WIDTH: int = 952
const LEVEL_PANEL_GAP: int = 28
const LEVEL_HEADER_HEIGHT: int = 160
const LEVEL_NODE: int = 136
const LEVEL_NODE_GAP: int = 32
const LEVEL_NODE_FONT: int = 74
const LEVEL_FINALE_RING: int = 176
const LEVEL_FINALE_OFFSET: Vector2 = Vector2(-20.0, -22.0)
const LEVEL_NODE_STAR: int = 44
const LEVEL_NODE_STARS_TOP: int = 14
const LEVEL_NAME_FONT: int = 64
const LEVEL_RULE_PLATE: int = 56
const LEVEL_RULE_ICON: int = 44
const LEVEL_LOCKED_BAND: int = 96
const LEVEL_BACK_HEIGHT: int = 140
const LEVEL_MAP_HEADER_FONT: int = 90
## A locked node shakes for this long (7.2), and a node that is next to play pulses.
const LEVEL_SHAKE_S: float = 0.15
const LEVEL_SHAKE_PX: float = 12.0
const LEVEL_PULSE_PEAK: float = 1.07
const LEVEL_PULSE_S: float = 0.9
## The list opens with the first open level centred at this fraction of the list height (7.2).
const LEVEL_SCROLL_FOCUS: float = 0.75
## Start card (7.3): goal and drops cells, chips at least 96 px tall, star slots of 96 px.
const LEVEL_CARD_GOAL_ICON: int = 112
const LEVEL_CARD_GOAL_FONT: int = 104
const LEVEL_CHIP_HEIGHT: int = 96
const LEVEL_CHIP_ICON: int = 64
const LEVEL_CHIP_FONT: int = 44
const LEVEL_CARD_STAR: int = 96
const LEVEL_CARD_STAR_CAPTION: int = 32
const LEVEL_EXPLAINER_FONT: int = 46
## Pause in level mode: the Levels button reuses the secondary row height.
const LEVEL_PAUSE_ICON: int = 64

# --- My Aquarium (M4-A3, SOU-179; m4-design.md 2.6, 3.2, 4, 11.1; style sheet 22) ---------------
## Menu row of four (3.2): 4 x 220 + 3 x 24 = 952 px, 140 px tall.
const MENU_ROW4_BUTTON: Vector2 = Vector2(220.0, 140.0)
const MENU_ROW4_GAP: int = 24
## Tabs (4.1): six round chips, at least the touch minimum.
const AQUA_TAB: int = 136
const AQUA_TAB_GAP: int = 20
const AQUA_TAB_ICON: int = 80
## Card strip (4.1): 232 x 280 cards, 24 px apart; the picture box inside a card.
const AQUA_CARD: Vector2 = Vector2(232.0, 280.0)
const AQUA_CARD_GAP: int = 24
const AQUA_CARD_PICTURE: int = 168
const AQUA_CARD_NAME_FONT: int = 36
const AQUA_CARD_NAME_FONT_MIN: int = 24
const AQUA_CARD_PRICE_FONT: int = 48
const AQUA_CARD_COUNT_FONT: int = 32
const AQUA_CARD_BADGE: int = 48
## The water disc under a water item's picture on its card (style sheet 22.2).
const AQUA_WATER_DISC: Color = Color("#7EE0DB")
## Bottom bar (4.1): Back, or Put away and Done.
const AQUA_BAR_HEIGHT: int = 140
## The tank: every decor PNG is drawn at tank width x 0.4053 (style sheet 22.2); the
## backdrop art is 952 x 1130 with a 147 px sand band at its foot (22.3).
const AQUA_DECOR_SCALE: float = 0.4053
const AQUA_BACKDROP_SIZE: Vector2 = Vector2(952.0, 1130.0)
const AQUA_SAND_PX: float = 147.0
const AQUA_RADIUS: int = 48
## Feel (11.1): the held item rides 60 px above the finger at 1.08 times, the slide
## to a tapped spot, the pop-in, the put-away shrink, the backdrop cross-fade.
const AQUA_DRAG_LIFT: float = 60.0
const AQUA_DRAG_SCALE: float = 1.08
const AQUA_DRAG_START_PX: float = 14.0
const AQUA_SLIDE_S: float = 0.2
const AQUA_POP_S: float = 0.25
const AQUA_POP_PEAK: float = 1.15
const AQUA_PUT_AWAY_S: float = 0.15
const AQUA_BACKDROP_FADE_S: float = 0.3
const AQUA_BUBBLES_PLACE: int = 6
const AQUA_BUBBLES_TAP: int = 4
## The message toast's text (one line, at most 24 characters, 4.4).
const AQUA_TOAST_FONT: int = 56
const AQUA_TOAST_MAX_CHARS: int = 24
## The strip starts to scroll only after the finger moved this far (px), so a tap's
## jitter never cancels a card's press.
const AQUA_SWIPE_DEADZONE: int = 40

# --- M4 leaderboard (m4-design.md 5.4, 13.2 items 6 and 11; SOU-181) ---------------

## The Home Ranking button is HOME_RANKING (Home revamp part 0.2: top left of the top bar;
## the 136 px button right of the best score and its 60 px and 16 px rules are retired).

# --- Ranking screen (M4-R5, SOU-199; m4-design.md 5.8.3, 5.8.5, 5.8.10) -----------------------
## The column of the screen: 64 px each side (952 px at 1080 wide); Back ends this far
## above the bottom edge (as the aquarium's bottom bar).
const RANK_SIDE_MARGIN: int = 64
const RANK_BOTTOM_GAP: int = 56
## Header (y 0 to 150), caption line (150 to 210) and the gap to the list panel (220).
const RANK_HEADER_HEIGHT: int = 150
const RANK_CAPTION_HEIGHT: int = 60
const RANK_CAPTION_GAP: int = 10
## The stack below the panel: own row slot, chips, tabs and Back, 24 px apart.
const RANK_STACK_GAP: int = 24
## Every control of the stack (own row, chips, tabs, Back) is this tall.
const RANK_CONTROL_HEIGHT: int = 136
## Window chips: three of 304 px, 20 px apart. Board tabs: two of 468 px, 16 px apart.
const RANK_CHIP_WIDTH: int = 304
const RANK_CHIP_GAP: int = 20
const RANK_TAB_WIDTH: int = 468
const RANK_TAB_GAP: int = 16
## Labels of the tabs and chips (smaller than FONT_BUTTON so "This week" fits 304 px).
const RANK_TAB_FONT: int = 60
const RANK_CHIP_FONT: int = 50
## The Sign in primary button of the Signed-out state.
const RANK_SIGN_IN_HEIGHT: int = 184
## The list panel: inner padding round the rows.
const RANK_PANEL_PAD: int = 16
## A row: 120 px tall; rank 170 px, value 260 px (both right aligned), the name between.
const RANK_ROW_HEIGHT: int = 120
const RANK_RANK_COLUMN: int = 170
const RANK_VALUE_COLUMN: int = 260
const RANK_COLUMN_GAP: int = 24
const RANK_ROW_PAD: int = 24
const RANK_ROW_RADIUS: int = 24
## The star icon after a Total stars value.
const RANK_STAR_ICON: int = 48
## Medal discs of ranks 1 to 3 (placeholders until the M4-R4 art): gold, a light grey,
## bronze (WOOD_LIGHT), a thick navy outline and the number in navy.
const RANK_MEDAL: int = 96
const RANK_MEDAL_SILVER: Color = Color("#DADDE5")
const RANK_MEDAL_FONT: int = 48
## The player's row: a gold-outlined GOLD_LIGHT plate (pinned slot and list row).
const RANK_PLAYER_BORDER: Color = Color("#D98A0C")
## Skeleton (Loading): 8 grey bars rows pulsing softly, alpha 0.4 to 0.7 over 1.2 s;
## still under Reduce Motion.
const RANK_SKELETON_ROWS: int = 8
const RANK_SKELETON_BAR: int = 40
const RANK_SKELETON_ALPHA_MIN: float = 0.4
const RANK_SKELETON_ALPHA_MAX: float = 0.7
const RANK_SKELETON_ALPHA_STILL: float = 0.55
const RANK_SKELETON_PULSE_S: float = 1.2
## Rows fade in over 0.15 s, the first 8 staggered by 0.03 s (no stagger with Reduce Motion).
const RANK_FADE_S: float = 0.15
const RANK_STAGGER_S: float = 0.03
const RANK_STAGGER_ROWS: int = 8
## The creature picture of the Empty, Signed-out, Offline and Error states.
const RANK_STATE_PICTURE: int = 260
const RANK_STATE_GAP: int = 24
## The debug "Test data" chip in the header.
const RANK_TEST_CHIP_PAD_X: int = 20
const RANK_TEST_CHIP_PAD_Y: int = 6

# --- Skins (M6-10, SOU-210; m6-design.md 3.2, 3.3, 6, 7.1) --------------------------
## Menu row of five (3.2): 5 x 168 + 4 x 28 = 952 px, 176 px tall (Home revamp 2.1; was
## 140). The labels share one size, shrunk (never below the minimum) until "Settings" fits.
const MENU_ROW5_BUTTON: Vector2 = Vector2(168.0, 176.0)
const MENU_ROW5_GAP: int = 28
const MENU_ROW_FONT_MIN: int = 26
## Category chips (3.3): round, icon only, at least 96 px (the touch minimum is 136).
const SKIN_CHIP: int = 136
const SKIN_CHIP_ICON: int = 80
const SKIN_CHIP_GAP: int = 28
## Card strip (3.3): the aquarium's 232 x 280 card, 24 px apart; the picture box in it.
const SKIN_CARD: Vector2 = Vector2(232.0, 280.0)
const SKIN_CARD_GAP: int = 24
const SKIN_CARD_PICTURE: int = 140
const SKIN_CARD_NAME_FONT: int = 36
const SKIN_CARD_NAME_FONT_MIN: int = 24
const SKIN_CARD_STATE_FONT: int = 40
const SKIN_CARD_CONDITION_FONT: int = 26
const SKIN_CARD_BADGE: int = 44
## Bottom bar (3.3): 136 px tall; Back (secondary) left, the action button right.
const SKIN_BAR_HEIGHT: int = 136
const SKIN_ACTION_MIN_WIDTH: int = 300
const SKIN_ACTION_FONT: int = 56
const SKIN_ACTION_ICON: int = 56
## The preview panel (3.3, 7.1): a rounded glass panel, x 64 to 1016.
const SKIN_PREVIEW_RADIUS: int = 48
const SKIN_PREVIEW_MIN_HEIGHT: int = 520
## The pool and effect previews draw the 1080 x 1920 frame of art_src/mockups/game-screen.svg
## scaled to the panel; the pool occupies this part of the frame (walls and floor).
const SKIN_FRAME_SIZE: Vector2 = Vector2(1080.0, 1920.0)
const SKIN_FRAME_WALL_LEFT: float = 70.0
const SKIN_FRAME_WALL_RIGHT: float = 1010.0
const SKIN_FRAME_FLOOR: float = 1820.0
## The "new" mark on an earned card that has not been selected yet (6.1).
const SKIN_NEW_MARK_FONT: int = 30
## The panel's tap response and the pop after a purchase (12.1).
const SKIN_POP_PEAK: float = 1.08
const SKIN_POP_S: float = 0.25

# --- Phase 4: the game screens' modals (phase4-screens.md 1, 2, 3; SOU-245) ------------------
## A modal panel: `panel_cream` (nine-patch 60 / 60 / 60 / 72), 952 wide at cx - 476, a fixed
## height, its bottom on S_bot = H - B - MODAL_SBOT_GAP; content inset 48 (inner 856).
const MODAL_PANEL_WIDTH: float = 952.0
const MODAL_INNER: float = 856.0
const MODAL_INSET: float = 48.0
const MODAL_SBOT_GAP: int = 56
const MODAL_BUTTON_GAP: float = 16.0
const MODAL_BOTTOM_PAD: float = 48.0
const MODAL_PANEL_MARGINS: Vector4 = Vector4(60.0, 60.0, 60.0, 72.0)
## The panel heights of parts 2, 3.1, 3.2, 5 (with Recalibrate) and 7.4.
const GAME_OVER_PANEL_HEIGHT: float = 1560.0
const LEVEL_CLEAR_PANEL_HEIGHT: float = 1360.0
const LEVEL_FAIL_PANEL_HEIGHT: float = 1280.0
const PAUSE_PANEL_HEIGHT: float = 792.0
const PAUSE_PANEL_HEIGHT_TILT: float = 944.0
const START_CARD_PANEL_HEIGHT: float = 1212.0
const PAUSE_LIFT: float = 96.0
## Banner text (1.1): 78 white with a 6 px navy outline (72 in Fredoka), centred in the
## middle 560 x 96 of the banner and shrinking by 2 to 52 until the words, outline
## included, keep BANNER_FREE_GAP to the free area of the art (SOU-269, Board on PR #159):
## measured on the 720 x 160 files, `banner_wood` is free between its two nail bars
## (x 142..577, 436 wide) and `banner_blue` / `banner_gold` inside the ribbon's outline
## (x 99..620, 522 wide).
const BANNER_FONT: int = 78
const BANNER_FONT_MIN: int = 52
const BANNER_FONT_STEP: int = 2
const BANNER_OUTLINE: int = 6
const BANNER_TEXT_BOX: Vector2 = Vector2(560.0, 96.0)
const BANNER_FREE_WOOD: float = 436.0
const BANNER_FREE_RIBBON: float = 522.0
const BANNER_FREE_GAP: float = 12.0
## Modal buttons (1.2): the gold primary 856 x 184 (label 84, icon 72), the cream
## secondary 856 x 136 (label 64, icon 56). The plates keep the Home / Phase 2 margins.
const MODAL_PRIMARY_FONT: int = 90
const MODAL_PRIMARY_ICON: int = 72
const MODAL_SECONDARY_FONT: int = 70
const MODAL_SECONDARY_ICON: int = 56
const MODAL_BUTTON_ICON_GAP: int = 20
const PLAY_PLATE_MARGINS: Vector4 = Vector4(150.0, 100.0, 150.0, 110.0)
const PLAY_PLATE_CONTENT: Vector4 = Vector4(40.0, 0.0, 40.0, 24.0)
const BACK_PLATE_MARGINS: Vector4 = Vector4(72.0, 56.0, 72.0, 74.0)
const BACK_PLATE_CONTENT: Vector4 = Vector4(40.0, 0.0, 40.0, 12.0)
## Ad rows (1.2): `watch_plate` (nine-patch 56 / 56 / 56 / 64), the ad icon 72 at the left,
## the label 56 navy, the reward picture 88 at the right.
const WATCH_PLATE_MARGINS: Vector4 = Vector4(56.0, 56.0, 56.0, 64.0)
const WATCH_ICON: int = 72
const WATCH_FONT: int = 60
const WATCH_REWARD: int = 88
## Game Over (2.1): the score 176 shrinking to 58 to fit 640; "+N" 96 on the results.
const GAME_OVER_SCORE_FONT: int = 176
const GAME_OVER_SCORE_FONT_MIN: int = 58
const GAME_OVER_SCORE_BOX: Vector2 = Vector2(640.0, 180.0)
const RESULT_COIN_FONT: int = 104
## The divider of 2.1 item 5 and 3.1 item 2: 760 x 4 navy at 18 %.
const RESULT_DIVIDER: Vector2 = Vector2(760.0, 4.0)
const RESULT_DIVIDER_COLOR: Color = Color(0.168627, 0.176471, 0.258824, 0.18)
## The creature body boxes: the largest creature 136, the Book row pictures 64.
const RESULT_CREATURE_BODY: float = 136.0
const RESULT_BOOK_BODY: float = 64.0
## Celebrations (2.4, 3.4): `sparkle` (Phase 2) in a 48 box, at most 16 alive.
const SPARKLE_BOX: float = 48.0
const SPARKLE_MAX_LIVE: int = 16
const GAME_OVER_SPARKLES: int = 12
const GAME_OVER_SPARKLE_REACH: float = 220.0
const GAME_OVER_SPARKLE_S: float = 0.7
const STAR_SPARKLES: int = 6
const STAR_SPARKLE_REACH: float = 90.0
const STAR_SPARKLE_S: float = 0.4

# --- Phase 4: the HUD and the power-up tray (phase4-screens.md 4; SOU-247) ----------------
## The rectangles are today's (4.1); only the plates change. Art in `assets/ui/art/phase4/`,
## margins from `art_src/phase4/README.md`.
const HUD_PAUSE: float = 136.0
## The Best pill: `star` 44 + "BEST" 36 over the value 52. Today's real rectangle is
## 270 x 144 (4.1: the same rectangles; the goal pill that replaces it is 144 tall too and
## the score hangs 6 px under either), not the 136 of 4.2's table.
const HUD_BEST_PILL: Vector2 = Vector2(270.0, 144.0)
const HUD_BEST_CAPTION_FONT: int = 38
const HUD_BEST_VALUE_FONT: int = 56
## The goal pill keeps one width for every goal and drops count (m3 7.4).
const HUD_GOAL_PILL: Vector2 = Vector2(392.0, 144.0)
## `hud_pill`: nine-patch 40 all round; `hud_chip` / `hud_chip_amber` 40 / 40 / 40 / 44;
## `hud_toast` 40 / 40 / 40 / 46; `hud_next_tag` 24 / 24 / 24 / 30.
const HUD_PILL_MARGINS: Vector4 = Vector4(40.0, 40.0, 40.0, 40.0)
const HUD_CHIP_MARGINS: Vector4 = Vector4(40.0, 40.0, 40.0, 44.0)
## The amber drops part is 80 tall inside the goal pill: the top margin gives up 4 px so
## the two caps (36 + 44) fit it without overlapping.
const HUD_CHIP_AMBER_MARGINS: Vector4 = Vector4(40.0, 36.0, 40.0, 44.0)
const HUD_TOAST_MARGINS: Vector4 = Vector4(40.0, 40.0, 40.0, 46.0)
const HUD_NEXT_TAG: Vector2 = Vector2(136.0, 56.0)
const HUD_NEXT_TAG_MARGINS: Vector4 = Vector4(24.0, 24.0, 24.0, 30.0)
const HUD_PORTHOLE: float = 208.0
## The event chips sit at T + 278 (they move with the top inset).
const HUD_CHIP_Y: float = 278.0
## The hint pill's text fits the slot's real width minus this (24 a side).
const HUD_HINT_PAD: float = 48.0
## Board (SOU-245 review): a number and an icon beside it are at least 16 px apart.
const HUD_NUMBER_ICON_GAP: int = 16
## The fan: `tray_slot_armed` 148 behind an armed slot; the badges `tray_badge` 60 x 44
## (nine-patch 20) and `tray_badge_free` (20 / 12 / 20 / 12). Board (SOU-247 render
## review 2): FREE is a gift tag in the x2 badge's family: as tall as the x2 badge, the
## word at 25 (57 % of 44) with 2 px letter spacing, at least 12 px at its right end, and
## the bow on its left end, a third of the bow's ink over the pill, 6 px clear of the word.
const TRAY_ARMED_RING: float = 148.0
const TRAY_BADGE: Vector2 = Vector2(60.0, 44.0)
const TRAY_BADGE_FREE: Vector2 = Vector2(60.0, 44.0)
const TRAY_BADGE_MARGINS: Vector4 = Vector4(20.0, 20.0, 20.0, 20.0)
const TRAY_BADGE_FREE_MARGINS: Vector4 = Vector4(20.0, 12.0, 20.0, 12.0)
const TRAY_BADGE_FONT: int = 38
const TRAY_BADGE_FREE_FONT: int = 25
const TRAY_FREE_SPACING: int = 2
const TRAY_FREE_PAD: float = 12.0
const TRAY_FREE_BOW_GAP: float = 6.0
## The assist slot's gold ring (the armed ring art) while it waits unarmed.
const TRAY_ASSIST_RING_ALPHA: float = 0.6

# --- Phase 4: Pause and Settings (phase4-screens.md 5, 6; SOU-248) -----------------------------
## Pause (5): the buttons' tops from p; the panel is PAUSE_PANEL_HEIGHT (or _TILT with
## Recalibrate tilt), its bottom PAUSE_LIFT above S_bot.
const PAUSE_RESUME_Y: float = 104.0
const PAUSE_RESTART_Y: float = 304.0
const PAUSE_SETTINGS_Y: float = 456.0
const PAUSE_RECALIBRATE_Y: float = 608.0
const PAUSE_LAST_Y: float = 608.0
const PAUSE_LAST_Y_TILT: float = 760.0
## Settings (6.1): a full screen. The title ribbon's box from S_top; the panel from S_top +
## SETTINGS_PANEL_TOP to S_bot - SETTINGS_PANEL_BOTTOM_GAP; Back 952 x 136 on S_bot.
const SETTINGS_TITLE_BOX: Vector2 = Vector2(560.0, 120.0)
const SETTINGS_TITLE_LEFT_FROM_CX: float = 500.0
const SETTINGS_PANEL_WIDTH: float = 952.0
const SETTINGS_PANEL_TOP: float = 144.0
const SETTINGS_PANEL_BOTTOM_GAP: float = 160.0
const SETTINGS_PANEL_INSET: float = 48.0
const SETTINGS_BACK: Vector2 = Vector2(952.0, 136.0)
const SETTINGS_BACK_FONT: int = 60
## Sections (6.2): `settings_section` (nine-patch 48 / 48 / 48 / 54) or, for the Developer
## section, `card_plate_locked` (40 / 40 / 40 / 48); 24 apart, a 24 px inset, rows 16 apart.
const SETTINGS_SECTION_MARGINS: Vector4 = Vector4(48.0, 48.0, 48.0, 54.0)
const SETTINGS_DEV_MARGINS: Vector4 = Vector4(40.0, 40.0, 40.0, 48.0)
const SETTINGS_SECTION_GAP: int = 24
const SETTINGS_SECTION_INSET: float = 24.0
const SETTINGS_ROW_GAP: int = 16
const SETTINGS_HEADER_HEIGHT: float = 64.0
const SETTINGS_HEADER_ICON: int = 56
const SETTINGS_HEADER_FONT: int = 52
const SETTINGS_HEADER_GAP: int = 16
## Rows (6.2): 136 tall, 808 full or 396 two-up; icon 56 + label 44 shrinking by 2 to 30.
const SETTINGS_ROW_HEIGHT: float = 136.0
const SETTINGS_ROW_ICON: int = 56
const SETTINGS_ROW_FONT: int = 48
const SETTINGS_ROW_FONT_MIN: int = 30
const SETTINGS_ROW_FONT_STEP: int = 2
const SETTINGS_ROW_ICON_GAP: int = 16
## `settings_row` (nine-patch 40 / 40 / 40 / 48); its label row's centre is y 64 of 136.
const SETTINGS_ROW_MARGINS: Vector4 = Vector4(40.0, 40.0, 40.0, 48.0)
const SETTINGS_ROW_TEXT_Y: float = 64.0
const SETTINGS_ROW_INSET: float = 24.0
## Board (SOU-245 review): labels never touch the next thing; the switch keeps this gap.
const SETTINGS_LABEL_GAP: float = 16.0
## The confirm swap: the line 40 navy, then Cancel and the action at 396 x 136, their words
## at the row label size (SETTINGS_ROW_FONT; Board, SOU-248 render review).
const SETTINGS_CONFIRM_FONT: int = 44
## Captions: 36 navy at 85 %, wrapping.
const SETTINGS_CAPTION_FONT: int = 38
const SETTINGS_CAPTION_ALPHA: float = 0.85
## The switch (6.2): `switch_track_off` / `_on` 144 x 80 with `switch_knob` 68; the knob's
## centre is x 38 (off) or 102 (on) of the track, 64 apart, and slides in SWITCH_SLIDE_S.
const SWITCH_TRACK: Vector2 = Vector2(144.0, 80.0)
const SWITCH_KNOB: float = 68.0
const SWITCH_KNOB_OFF_X: float = 38.0
const SWITCH_KNOB_TRAVEL: float = 64.0
const SWITCH_SLIDE_S: float = 0.12
## Segmented choices (6.2): `tab_plate` / `tab_plate_on` (Phase 2, nine-patch 44 / 44 / 44 / 60)
## chips of equal width, 12 apart, 136 tall; the label 40 navy on both (Board: never white on
## light blue), its line centred on y 60 of both plates. Measured on the 136 px chip, the
## blue face is y 11 to 113 (centre 62) and the raised gold face y 7 to 109 (centre 58, its
## top a pale highlight): 60 is within 2 px of both and keeps the row's words on one line
## (Board, SOU-248 render review: at 56 the selected word read higher).
const SEGMENT_HEIGHT: float = 136.0
const SEGMENT_GAP: int = 12
const SEGMENT_FONT: int = 40
const SEGMENT_MARGINS: Vector4 = Vector4(44.0, 44.0, 44.0, 60.0)
const SEGMENT_TEXT_Y: float = 60.0
const SEGMENT_SIDE: float = 16.0

# --- Phase 4: Levels and the start card (phase4-screens.md 7; SOU-249) ------------------------
## The screen (7.1): a full screen like Settings (S_top = T + 24, S_bot = H - B - 56). The top
## bar is LEVELS_TOP_BAR tall: the ribbon's 560 x 120 box at cx - 500 and the total pill
## 400 x 96 ending at cx + 500, centred on S_top + 60. The list (or the Today card) starts
## LEVELS_LIST_TOP under S_top; the Today card is 952 x 150 and the list starts 24 under it.
const LEVELS_TOP_BAR: float = 120.0
const LEVELS_LIST_TOP: float = 144.0
const LEVELS_TODAY_HEIGHT: float = 150.0
const LEVELS_TODAY_GAP: float = 24.0
const LEVELS_PILL: Vector2 = Vector2(400.0, 96.0)
const LEVELS_PILL_ICON: int = 48
const LEVELS_PILL_FONT: int = 48
## The `hud_pill` face sits above a lip: the group is centred on this y of the 96 px pill.
const LEVELS_PILL_TEXT_Y: float = 45.0
## The list ends LEVELS_LIST_BOTTOM above S_bot; the tabs' top is LEVELS_TABS_TOP above
## S_bot; Back is 136 on S_bot (gaps of 24 between them).
const LEVELS_LIST_BOTTOM: float = 320.0
const LEVELS_TABS_TOP: float = 296.0
const LEVELS_TAB: Vector2 = Vector2(468.0, 136.0)
const LEVELS_TAB_GAP: float = 16.0
const LEVELS_TAB_FONT: int = 56
const LEVELS_TAB_LOCK: int = 44
const LEVELS_TAB_LOCK_GAP: int = 16
## The "new" badge (`badge_alert` 48) stays inside the tab's rectangle (part 10, test_events_ui)
## over the plate's top right corner: its centre this far in from the tab's corner.
const LEVELS_TAB_BADGE_INSET: float = 28.0
## "Clear 3-5 to open": 38 navy on its own `hud_pill` plate (96 tall like the total pill,
## the words centred on LEVELS_PILL_TEXT_Y, LEVELS_LOCK_LINE_PAD from each end), centred
## 16 above the tabs; while it shows the list ends 16 above the plate, so no node is ever
## under it or touches it (SOU-273: it was white on the pale panel, over the nodes).
const LEVELS_LOCK_LINE_FONT: int = 38
const LEVELS_LOCK_LINE_GAP: float = 16.0
const LEVELS_LOCK_LINE_PAD: float = 56.0
## The list cross-fades when the tab changes (part 8).
const LEVELS_TAB_FADE_S: float = 0.15
## The tier panel (7.2): `tier_panel` (nine-patch 48 / 48 / 48 / 58), 650 open, 292 locked.
## (Board, SOU-249 render: 596 let node 5's finale ring reach the star row above it.)
const TIER_PANEL_MARGINS: Vector4 = Vector4(48.0, 48.0, 48.0, 58.0)
const TIER_PANEL_OPEN: float = 650.0
const TIER_PANEL_LOCKED: float = 292.0
const TIER_PANEL_INSET: float = 12.0
## The header band `tier_band_light` / `tier_band_dark` (nine-patch 48 / 48 / 48 / 56), 916 x
## 148, its face 140 tall above the lip. Name 56 at x 40 (shrinking by 2 to 44 to keep 16 px
## from the emblem); the emblem 120 at the right, 16 in.
const TIER_BAND: Vector2 = Vector2(916.0, 148.0)
const TIER_BAND_MARGINS: Vector4 = Vector4(48.0, 48.0, 48.0, 56.0)
const TIER_BAND_FACE: float = 140.0
const TIER_NAME_X: float = 40.0
const TIER_NAME_FONT: int = 56
const TIER_NAME_FONT_MIN: int = 44
const TIER_NAME_OUTLINE: int = 6
const TIER_EMBLEM: float = 120.0
const TIER_EMBLEM_RIGHT: float = 16.0
## The rule discs (`rule_plate` 56 with the m3 icon 44), 16 apart, their top at y 80 of the
## band; the name above them is centred on 8 to 76, so the two lines share the face evenly.
const TIER_RULE_PLATE: float = 56.0
const TIER_RULE_ICON: float = 44.0
const TIER_RULE_GAP: int = 16
const TIER_RULE_Y: float = 80.0
const TIER_NAME_BOX: Vector2 = Vector2(8.0, 76.0)
## The nodes: rows of 3 and 2 starting 12 under the band, 240 apart. Board (SOU-249): the
## finale ring (176 with its dots, at the pulse's peak) keeps TIER_RING_CLEAR from the star row
## above it: row 1's sockets end at 366, the ring's top at the peak is 28 above node 5 (412).
## Row 2's sockets sit 34 under their nodes so they keep 16 px from the ring's bottom too.
const TIER_ROWS_TOP: float = 172.0
const TIER_ROW_STEP: float = 240.0
const TIER_RING_CLEAR: float = 16.0
const TIER_ROW_2_STARS_TOP: int = 34
## The Events coins' numbers ("01" to "12"): one size for all, the widest at most
## EVENT_NUMBER_SHARE of the coin's cream face (LEVEL_NODE_FACE across in the 136 art).
const LEVEL_NODE_FACE: float = 86.0
const EVENT_NUMBER_SHARE: float = 0.58
const EVENT_NUMBER_FONT_MIN: int = 28
## A locked tier: `lock_band` (nine-patch 40 / 40 / 40 / 44) 916 x 96 centred under the band,
## `state_lock` 44 + "Locked" 40 navy on its face (88 tall).
const TIER_LOCK_BAND_MARGINS: Vector4 = Vector4(40.0, 40.0, 40.0, 44.0)
const TIER_LOCK_ICON: int = 44
const TIER_LOCK_FONT: int = 44
const TIER_LOCK_FACE: float = 88.0
## The node's number centre in the node art (README: (68, 66)).
const LEVEL_NODE_NUMBER_Y: float = 66.0
## The star sockets (`star_socket` / `star_gold`) with the condition glyph centred at 90 / 112
## of the socket (as on Level clear): map 44 (glyph 18), card 96 (glyph 40), two-line card 80
## (glyph 32).
const STAR_GLYPH_CENTRE: float = 90.0 / 112.0
const LEVEL_NODE_STAR_GLYPH: int = 18
const LEVEL_CARD_STAR_GLYPH: int = 40
const LEVEL_CARD_STAR_SMALL: int = 80
const LEVEL_CARD_STAR_SMALL_GLYPH: int = 32
## Board (SOU-249): the card's star captions never touch. Each socket and caption is centred in
## a column of 242 (the Level clear row's columns), so "No power-ups" and "Calm water" at 30
## keep more than 60 px between them.
const LEVEL_CARD_STAR_COLUMN: float = 242.0
## The Events band panel (7.3): `tier_panel` with a 24 inset, 296 tall: the header 72 (the name
## 56 navy, `pip_on` 28 dots 8 apart), 40, the row of four nodes 136.
const BAND_PANEL_INSET: int = 24
const BAND_HEADER: float = 72.0
const BAND_HEADER_GAP: int = 40
const BAND_PIP: int = 28
const BAND_PIP_GAP: int = 8
## The Today card (7.1 item 3): `today_card` (nine-patch 48 / 48 / 48 / 56), 952 x 150, its
## face 142 tall. Line 1 ("Today" 44 GOLD_DARK, the status 36) centred on y 44, line 2 (goal,
## drops, rule discs 48 with icons 36, 36 px text) on y 104; Play / Replay 248 x 120 at the
## right, 24 in, centred on the face.
const TODAY_FACE: float = 142.0
const TODAY_PAD: float = 32.0
const TODAY_LINE_1_Y: float = 44.0
const TODAY_LINE_2_Y: float = 104.0
const TODAY_TITLE_FONT: int = 48
const TODAY_INFO_FONT: int = 38
const TODAY_INFO_ICON: int = 48
const TODAY_RULE_DISC: int = 48
const TODAY_RULE_ICON: int = 36
const TODAY_RULE_GAP: int = 6
const TODAY_GROUP_GAP: int = 24
const TODAY_BUTTON: Vector2 = Vector2(248.0, 120.0)
const TODAY_BUTTON_RIGHT: float = 24.0
const TODAY_BUTTON_FONT: int = 52
const TODAY_BUTTON_ICON: int = 44
## The plates' file heights: their caps are taller than the 120 px Today buttons, so the
## whole plate is drawn at its file height and scaled down (as Aquarium's Done).
const BACK_PLATE_FILE_HEIGHT: float = 140.0
const PLAY_PLATE_FILE_HEIGHT: float = 240.0
## The start card (7.4), y from p: the tier line 856 x 48 at 104 (40); the tiles 400 x 200 at
## 168, 56 apart (`book_stat_tile` 40 / 36 / 40 / 44): the icon 112 or the creature's body 136
## with the number 88 (16 apart) centred on y 78, the word 36 centred on y 164; the chips from
## 384 (96 tall, 16 apart, two lines at most: 40 px words, 32 when 40 would need a third line);
## the explainer 856 x 96 at 496 (two lines at most), or 856 x 40 at 604 after two chip lines;
## the sockets 96 at 608 (captions 30 under them), or 80 at 652 (captions 736 to 768);
## Start 856 x 220 at 792; Back 856 x 136 at 1028.
const CARD_TIER_Y: float = 104.0
const CARD_TIER_HEIGHT: float = 48.0
const CARD_TIER_FONT: int = 40
const CARD_TILE: Vector2 = Vector2(400.0, 200.0)
const CARD_TILE_Y: float = 168.0
const CARD_TILE_GAP: float = 56.0
const CARD_TILE_MARGINS: Vector4 = Vector4(40.0, 36.0, 40.0, 44.0)
const CARD_TILE_GROUP_Y: float = 78.0
const CARD_TILE_WORD_Y: float = 164.0
const CARD_TILE_WORD_FONT: int = 38
const CARD_GOAL_ICON: float = 112.0
const CARD_GOAL_BODY: float = 136.0
const CARD_GOAL_FONT: int = 96
const CARD_NUMBER_ICON_GAP: int = 16
const CARD_CHIPS_Y: float = 384.0
const CARD_CHIP_HEIGHT: float = 96.0
const CARD_CHIP_GAP: int = 16
const CARD_CHIP_MARGINS: Vector4 = Vector4(40.0, 40.0, 40.0, 44.0)
const CARD_CHIP_TEXT_Y: float = 44.0
const CARD_CHIP_SIDE: float = 28.0
const CARD_CHIP_ICON: int = 56
const CARD_CHIP_ICON_GAP: int = 12
const CARD_CHIP_FONT: int = 44
const CARD_CHIP_FONT_SMALL: int = 34
## The compact chip (only when 40 px words would take a third line): icon 48, 8 to the words,
## 20 px sides (the words keep 16 px inside the plate).
const CARD_CHIP_ICON_SMALL: int = 48
const CARD_CHIP_ICON_GAP_SMALL: int = 8
const CARD_CHIP_SIDE_SMALL: float = 20.0
const CARD_EXPLAINER_Y: float = 496.0
const CARD_EXPLAINER_HEIGHT: float = 96.0
const CARD_EXPLAINER_Y_TWO_LINES: float = 604.0
const CARD_EXPLAINER_HEIGHT_TWO_LINES: float = 40.0
const CARD_EXPLAINER_FONT: int = 44
const CARD_EXPLAINER_FONT_MIN: int = 30
const CARD_STARS_Y: float = 608.0
const CARD_STARS_Y_TWO_LINES: float = 652.0
const CARD_STARS_BOTTOM: float = 768.0
const CARD_CAPTION_HEIGHT: float = 32.0
const CARD_START_Y: float = 792.0
const CARD_BACK_Y: float = 1028.0
