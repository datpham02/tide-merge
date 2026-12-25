class_name AquariumTokens
extends RefCounted
## Sizes, art and motion of My Aquarium (docs/design/phase2-revamp/phase2-design.md,
## SOU-231). Base px after `canvas_items` / `expand`. Where the art README
## (`art_src/phase2/README.md`) gives a nine-patch margin, the README's number is
## the file's and wins over the spec (Director decision 2 on SOU-230); the Board's
## notes on the mock win over the spec too (the front plants' box).

# --- 2.1 Layout: S_top = T + EDGE_TOP, S_bot = H - B - EDGE_BOTTOM ------------------------
const EDGE_TOP: int = 24
const EDGE_BOTTOM: int = 56
## Every element is centred on cx; the content is 952 wide at every size.
const CONTENT_WIDTH: float = 952.0
const TITLE_BOX: Vector2 = Vector2(560.0, 120.0)
## The ribbon's left edge and the coin pill's right edge, from cx.
const TITLE_LEFT_FROM_CX: float = 500.0
const PILL_RIGHT_FROM_CX: float = 500.0
const PILL_SIZE: Vector2 = Vector2(400.0, 96.0)
const PILL_CENTRE_Y: float = 60.0
## Tank top below S_top; the tank ends this far above S_bot.
const TANK_TOP: float = 144.0
const TANK_BOTTOM_FROM_SBOT: float = 620.0
## The bottom stack (tabs top to bar bottom) hangs from S_bot.
const STACK_HEIGHT: float = 596.0
const TABS_TOP_FROM_SBOT: float = 596.0
const TAB: float = 136.0
const TAB_GAP: float = 20.0
const STRIP_TOP_FROM_SBOT: float = 440.0
const STRIP_HEIGHT: float = 280.0
const BAR_HEIGHT: float = 136.0
const BAR_HALF: float = 464.0
const BAR_GAP: float = 24.0
const CARD: Vector2 = Vector2(232.0, 280.0)
const CARD_GAP: int = 24

# --- 2.3 Tank layers ---------------------------------------------------------------------
## The glass's inner radius: nothing of the backdrop shows outside it.
const TANK_RADIUS: int = 48
## A backdrop file: anchored to the tank's bottom, cropped at the top, never stretched.
const BACKDROP_SIZE: Vector2 = Vector2(952.0, 1800.0)
const LIGHT_BOX: Vector2 = Vector2(952.0, 600.0)
const LIGHT_DRIFT_PX: float = 16.0
const LIGHT_DRIFT_S: float = 7.0
const LIGHT_ALPHA_MIN: float = 0.5
const LIGHT_ALPHA_MAX: float = 0.8
const LIGHT_ALPHA_S: float = 5.0
## Board note on the mock: the front plants at about 200 x 323 (the spec's 260 x 420
## was too large), in the bottom corners, 16 px in from the glass.
const FRONT_BOX: Vector2 = Vector2(200.0, 323.0)
const FRONT_INSET: float = 16.0
## tank_frame2: nine-patch 96 / 96 / 96 / 104 (README; the spec's 64 is replaced).
const FRAME_MARGINS: Vector4 = Vector4(96.0, 96.0, 96.0, 104.0)

# --- 3 Residents -------------------------------------------------------------------------
## The tank is as wide as the pool: a pool radius in units is this share of the width.
const POOL_UNITS: float = 100.0
## A resident's hit circle is the body's larger half side, at least this (3.4).
const RESIDENT_HIT_MIN: float = 48.0

# --- 4.1 Tabs ----------------------------------------------------------------------------
## tab_plate / tab_plate_on: nine-patch 44 / 44 / 44 / 60 (README).
const TAB_MARGINS: Vector4 = Vector4(44.0, 44.0, 44.0, 60.0)
const TAB_ICON: float = 80.0
const TAB_ICON_OFF_SCALE: float = 0.85
## Icon centre from the chip's top: 60 on the blue plate, 56 on the raised gold one.
const TAB_ICON_Y: float = 60.0
const TAB_ICON_Y_ON: float = 56.0

# --- 4.2 Selection -----------------------------------------------------------------------
## Board on SOU-231: the mark was hardly visible at 1.4 x and 0.7. select_mark's ring
## covers about 3/4 of its file's width, so at 1.9 x the ring reaches about 0.21 x the
## item's width past each side, drawn at full alpha.
const MARK_WIDTH_FACTOR: float = 1.9
const MARK_HEIGHT_FACTOR: float = 0.25
const MARK_MIN: Vector2 = Vector2(120.0, 30.0)
const MARK_ALPHA: float = 1.0
## A water item's mark lies on the sand line this far below the sand top.
const MARK_SAND_OFFSET: float = 12.0
const MARK_PULSE_PEAK: float = 1.15
const MARK_PULSE_S: float = 0.2
const HELD_SHADOW_DROP: float = 24.0
const HELD_SHADOW_ALPHA: float = 0.5

# --- 4.3 Cards ---------------------------------------------------------------------------
## card_plate*: nine-patch 40 / 40 / 40 / 48 (README).
const CARD_MARGINS: Vector4 = Vector4(40.0, 40.0, 40.0, 48.0)
## The cream area of the plate (README: x 15..217, y 15..255).
const CARD_CREAM: Rect2 = Rect2(15.0, 15.0, 202.0, 240.0)
const CARD_PICTURE: Rect2 = Rect2(28.0, 14.0, 176.0, 148.0)
const CARD_NAME_Y: float = 170.0
const CARD_NAME_HEIGHT: float = 40.0
const CARD_NAME_FONT: int = 36
const CARD_NAME_FONT_MIN: int = 24
## SOU-269 (Board on PR #159): the name keeps 10 px to each side of the cream area, so
## it shrinks to fit 202 - 2 x 10 = 182.
const CARD_NAME_ROOM: float = 182.0
## SOU-273 (Board self-test: "Sandbar lighthouse" was cut at both ends, even at 24): every
## card of a tab draws its name the same way. A tab whose names all fit one line at
## CARD_NAME_ONE_LINE_MIN or more uses the largest such size (steps of 2 from
## CARD_NAME_FONT); otherwise its names take up to two lines at CARD_NAME_TWO_LINE_FONT
## (down to CARD_NAME_FONT_MIN if a word needs it), in a block CARD_NAME_TWO_LINE_HEIGHT
## tall that ends where the state line starts, and its picture box is CARD_PICTURE_SHORT.
const CARD_NAME_ONE_LINE_MIN: int = 28
const CARD_NAME_TWO_LINE_FONT: int = 28
const CARD_NAME_TWO_LINE_SPACING: int = -8
const CARD_NAME_TWO_LINE_HEIGHT: float = 72.0
const CARD_NAME_TWO_LINE_Y: float = 136.0
const CARD_PICTURE_SHORT: Rect2 = Rect2(28.0, 14.0, 176.0, 118.0)
## The state line is 48 tall, centred at y 232: midway between the name row's bottom
## (210) and the cream area's bottom (255). The spec's y 218 put the line's bottom at
## 266, past the plate's cream area (README: y 15..255); the Board wants the group
## inside the cream area.
const CARD_STATE_Y: float = 208.0
const CARD_STATE_HEIGHT: float = 48.0
const CARD_STATE_ICON: float = 44.0
const CARD_STATE_GAP: int = 8
const CARD_STATE_FONT: int = 40
const CARD_PRICE_FONT: int = 48
const CARD_STATE_FONT_MIN: int = 24
## Board note: the state line keeps at least this much to the cream area's edge.
const CARD_STATE_PAD: float = 14.0
## The count chip (book_chip, nine-patch 24 / 20 / 24 / 26, tinted cream).
const CHIP_SIZE: Vector2 = Vector2(72.0, 36.0)
const CHIP_MARGINS: Vector4 = Vector4(24.0, 20.0, 24.0, 26.0)
const CHIP_FONT: int = 26
const CHIP_FONT_MIN: int = 18
## The in-tank mark sits in the card's top right corner, beside the picture box (Board).
const IN_TANK: float = 36.0
const IN_TANK_INSET: float = 6.0
## Can't afford: the picture is dimmed to this.
const CANT_AFFORD_PICTURE: float = 0.78
const BACKDROP_PICTURE_RADIUS: int = 12

# --- 4.4 Bar -----------------------------------------------------------------------------
## button_back*: nine-patch 72 / 56 / 72 / 74 (README); label row centre y 62 at 136.
const BUTTON_MARGINS: Vector4 = Vector4(72.0, 56.0, 72.0, 74.0)
const BUTTON_CONTENT: Vector4 = Vector4(40.0, 0.0, 40.0, 12.0)
const BACK_FONT: int = 70
const PUT_AWAY_FONT: int = 60
const PUT_AWAY_ICON: int = 64
const DONE_FONT: int = 70
## home_play (Done): nine-patch 150 / 100 / 150 / 110 on a 240 tall file, drawn at the
## bar's 136 by scaling the whole plate (its caps are taller than the bar).
const DONE_MARGINS: Vector4 = Vector4(150.0, 100.0, 150.0, 110.0)
const DONE_FILE_HEIGHT: float = 240.0

# --- Title and coin pill -----------------------------------------------------------------
## Board on SOU-231: the words stay between the ribbon's two stars with at least 14 px
## each side, at about 46 px (52 covered the stars).
const TITLE_FONT: int = 50
const TITLE_FONT_MIN: int = 32
const TITLE_OUTLINE: int = 6
## title_ribbon: the text's centre line on the arch is file y 75 at the middle
## (README: y = 97 - 22 (1 - u^2)).
const RIBBON_FILE: Vector2 = Vector2(728.0, 180.0)
const RIBBON_TEXT_Y: float = 75.0
## The stars' inner tips in file x (title_ribbon.svg: stars at x 110 and 618, 22 point
## radius, 7 px navy rim, turned 8 degrees): the words go between them.
const RIBBON_STAR_LEFT_END: float = 140.0
const RIBBON_STAR_RIGHT_START: float = 588.0
const TITLE_STAR_GAP: float = 14.0
## The coin pill without "+": the number is centred between the coin (x 100 of the
## plate) and the right end (x 376: the plate's rim).
const PILL_NUMBER_LEFT: float = 100.0
const PILL_NUMBER_RIGHT: float = 376.0
