class_name SkinsTokens
extends RefCounted
## Sizes, art and motion of the Skins screen (docs/design/phase3-revamp/phase3-design.md
## parts 2 to 5 and 8, SOU-235). Base px after `canvas_items` / `expand`. The screen
## stacks like My Aquarium (2.1: "the rectangles are the Aquarium's"), so the shared
## rows read `AquariumTokens`; the Phase 2 nine-patch margins are the art README's,
## which win over the spec's round numbers (Director decision 2 on SOU-230), and the
## Phase 3 files' sizes are `art_src/phase3/README.md`'s. The Board's notes on SOU-235
## win over the spec: the creature stage is filled (3.1).

# --- 2.1 Layout: S_top = T + EDGE_TOP, S_bot = H - B - EDGE_BOTTOM ------------------------
const EDGE_TOP: int = AquariumTokens.EDGE_TOP
const EDGE_BOTTOM: int = AquariumTokens.EDGE_BOTTOM
const CONTENT_WIDTH: float = AquariumTokens.CONTENT_WIDTH
const TITLE_BOX: Vector2 = AquariumTokens.TITLE_BOX
const TITLE_LEFT_FROM_CX: float = AquariumTokens.TITLE_LEFT_FROM_CX
const PILL_RIGHT_FROM_CX: float = AquariumTokens.PILL_RIGHT_FROM_CX
const PILL_SIZE: Vector2 = AquariumTokens.PILL_SIZE
const PILL_CENTRE_Y: float = AquariumTokens.PILL_CENTRE_Y
## The stage: S_top + 144 to S_bot - 620 (2.1 row 3).
const STAGE_TOP: float = 144.0
const STAGE_BOTTOM_FROM_SBOT: float = 620.0
## The bottom stack (tabs top to bar bottom) hangs from S_bot: 596 px.
const STACK_HEIGHT: float = 596.0
const TABS_TOP_FROM_SBOT: float = 596.0
const TAB: float = 136.0
const TAB_GAP: float = 20.0
const TAB_COUNT_MAX: int = 3
const STRIP_TOP_FROM_SBOT: float = 440.0
const STRIP_HEIGHT: float = 280.0
const BAR_HEIGHT: float = 136.0
## 2.4: Back 300 x 136 on the left, the action 628 x 136 on the right, 24 apart.
const BACK_WIDTH: float = 300.0
const ACTION_WIDTH: float = 628.0
const BAR_GAP: float = 24.0
const CARD: Vector2 = Vector2(232.0, 280.0)
const CARD_GAP: int = 24

# --- 2.3 Tabs (the Aquarium's tab plates and icon rule) ------------------------------------
const TAB_MARGINS: Vector4 = AquariumTokens.TAB_MARGINS
const TAB_ICON: float = 80.0
const TAB_ICON_OFF_SCALE: float = 0.85
const TAB_ICON_Y: float = AquariumTokens.TAB_ICON_Y
const TAB_ICON_Y_ON: float = AquariumTokens.TAB_ICON_Y_ON

# --- 2.4 Back --------------------------------------------------------------------------------
const BACK_MARGINS: Vector4 = AquariumTokens.BUTTON_MARGINS
const BACK_CONTENT: Vector4 = AquariumTokens.BUTTON_CONTENT
const BACK_FONT: int = 60

# --- 3 The stage -----------------------------------------------------------------------------
## The clip of the stage: the inner radius of `tank_frame2`.
const STAGE_RADIUS: int = AquariumTokens.TANK_RADIUS
## tank_frame2: nine-patch 96 / 96 / 96 / 104 (art README; the spec's 64 is replaced).
const FRAME_MARGINS: Vector4 = AquariumTokens.FRAME_MARGINS
## The stage pictures are 952 x 1000 files (art README; the spec planned 952 x 1800).
## They are drawn bottom-anchored, aspect kept, covering the whole stage: at least the
## stage's width, at least its height, centred across and cropped at the top and sides.
const STAGE_ART_SIZE: Vector2 = Vector2(952.0, 1000.0)
const LIGHT_BOX: Vector2 = AquariumTokens.LIGHT_BOX
const LIGHT_DRIFT_PX: float = AquariumTokens.LIGHT_DRIFT_PX
const LIGHT_DRIFT_S: float = AquariumTokens.LIGHT_DRIFT_S
const LIGHT_ALPHA_MIN: float = AquariumTokens.LIGHT_ALPHA_MIN
const LIGHT_ALPHA_MAX: float = AquariumTokens.LIGHT_ALPHA_MAX
const LIGHT_ALPHA_S: float = AquariumTokens.LIGHT_ALPHA_S

# --- 3.1 The creature set ---------------------------------------------------------------------
## Every creature's visible body is fitted into a square of this part of its cell's
## shorter side, no bubble (Board on SOU-235: "about 70 % of its grid cell", about 155 px
## at 1080 x 1920; the spec's 136 is replaced).
const GRID_BODY_FILL: float = 0.7
## A tapped creature grows this much and stays inside its cell with its bob: 0.7 x 1.35
## = 0.95 of the cell (the spec's 1.6 no longer fits once the body fills 70 %).
const GRID_ENLARGE: float = 1.35
const GRID_PAD: float = 32.0
const GRID_COLUMNS: int = 4
## The 4-4-3 grid spans the water above the sand (Board on SOU-235): rows of (sand top
## - 2 x pad) / 3. The sand of `stage_creatures` starts at y 850 of its 1000 px file
## (art_src/phase3/README.md), drawn bottom-anchored like the picture.
const STAGE_SAND_Y: float = 850.0
const BOB_PX: float = 6.0
const BOB_PERIOD_S: float = 2.6
const BOB_PERIOD_PER_SIZE_S: float = 0.12
const BOB_PHASE_PER_SIZE: float = 0.5

# --- 3.3 The effect lens ---------------------------------------------------------------------
const LENS_MAX_HEIGHT: float = 1100.0
const LENS_RADIUS: int = 40
const LENS_OUTLINE: int = 6

# --- 4 Cards (232 x 280) ---------------------------------------------------------------------
## card_plate*: nine-patch 40 / 40 / 40 / 48 (Phase 2 art README).
const CARD_MARGINS: Vector4 = AquariumTokens.CARD_MARGINS
## SOU-275 (Board 2026-12-25: no text on the rim): the picture box is 132 tall (was 148)
## and the rows under it moved up, so the state line and the locked condition end 8 px
## or more above the plate's inner face's bottom edge (CARD_FACE, y 253).
const CARD_PICTURE: Rect2 = Rect2(28.0, 14.0, 176.0, 132.0)
const CARD_PICTURE_RADIUS: int = 12
## The inner width of 4: 232 - 2 x 12.
const CARD_INSET: float = 12.0
const CARD_INNER_WIDTH: float = 208.0
## The name row: y 150 to 190 (centre 170), clear of the picture's 146.
const CARD_NAME_Y: float = 150.0
const CARD_NAME_HEIGHT: float = 40.0
const CARD_NAME_FONT: int = 36
const CARD_NAME_FONT_MIN: int = 24
## SOU-269 (Board on PR #159): the name keeps 10 px to each side of the plate's cream
## area (x 15..217), so it shrinks to fit 182, not the 208 inner width.
const CARD_NAME_ROOM: float = AquariumTokens.CARD_NAME_ROOM
## SOU-275: the state line's row is y 196 to 244 (centre 220; was 218 to 266, over the
## rim): the 44 px icon is drawn at y 198 to 242. Every card of a tab draws its state
## text at one size (`SkinCard.tab_state_font_size`).
const CARD_STATE_Y: float = 196.0
const CARD_STATE_HEIGHT: float = 48.0
const CARD_STATE_ICON: float = 44.0
const CARD_STATE_GAP: int = 8
const CARD_STATE_FONT: int = 40
const CARD_STATE_FONT_MIN: int = 24
## The plate's cream area is x 15 to 217 (Phase 2 art README); the state line and the
## condition keep 12 px to each side of it (Board on SOU-235), so they fit x 27 to 205.
const CARD_CREAM_LEFT: float = 15.0
const CARD_CREAM_RIGHT: float = 217.0
const CARD_TEXT_CLEAR: float = 12.0
const CARD_TEXT_LEFT: float = CARD_CREAM_LEFT + CARD_TEXT_CLEAR
const CARD_TEXT_ROOM: float = CARD_CREAM_RIGHT - CARD_CREAM_LEFT - 2.0 * CARD_TEXT_CLEAR
## SOU-275: the plate's inner face as drawn (measured on all three card plates): inside
## the edge line, x 15 to 217 and y 15 to 253, its corners rounded by 24. Under it lie the
## edge line and the dark rim (y 254 to 274). Every text and icon of a card keeps
## CARD_RIM_GAP inside it (Board 2026-12-25).
const CARD_FACE: Rect2 = Rect2(15.0, 15.0, 202.0, 238.0)
const CARD_FACE_RADIUS: float = 24.0
const CARD_RIM_GAP: float = 8.0
## SOU-275: the locked condition's row is y 189 to 245 (centre 217; was 212 to 272, its
## second line on the rim). Its two lines draw about 192 to 244 at 26 px.
const CARD_CONDITION_Y: float = 189.0
const CARD_CONDITION_HEIGHT: float = 56.0
const CARD_CONDITION_FONT: int = 26
## The condition shrinks in steps of 2 to this until its two lines fit the 60 px row
## (Board on SOU-235).
const CARD_CONDITION_FONT_MIN: int = 22
const CARD_CONDITION_LINES: int = 2
const SEAL: float = 64.0
const SEAL_INSET: float = 6.0
const NEW_BOX: Vector2 = Vector2(96.0, 40.0)
const NEW_INSET: float = 8.0
const CHIP_SIZE: Vector2 = Vector2(112.0, 36.0)
const CHIP_POSITION: Vector2 = Vector2(12.0, 12.0)
const CHIP_MARGINS: Vector4 = AquariumTokens.CHIP_MARGINS
const CHIP_FONT: int = 24
const LOCK_PLATE: float = 68.0
const LOCK_ICON: float = 44.0
## The lock plate's left edge from the card's right edge, and its top (SOU-275: 80, so
## the plate ends at 148, at the shorter picture's lower right and above the name; was 98).
const LOCK_FROM_RIGHT: float = 86.0
const LOCK_Y: float = 80.0
const CANT_AFFORD_PICTURE: float = AquariumTokens.CANT_AFFORD_PICTURE
## The selection outline on a `card_plate_locked` card.
const SELECT_OUTLINE: int = 6
## The whale on a creature-set card.
const SET_CARD_SIZE: int = 10
## SOU-275: 60 (was 66), so the disc keeps 6 px of the 132 px picture box above and below.
const EFFECT_DISC_RADIUS: float = 60.0
const EFFECT_DOTS: int = 7
const EFFECT_DOT: float = 40.0
## The ring's radius in parts of the disc's radius (the dots stay on the disc).
const EFFECT_RING: float = 0.62

# --- 5 The action button -----------------------------------------------------------------------
const ACTION_ICON: float = 56.0
const ACTION_FONT: int = 60
const ACTION_FONT_MIN: int = 26
const ACTION_ICON_GAP: int = 16
const ACTION_CONTENT_SIDE: float = 32.0
## home_play: nine-patch 150 / 100 / 150 / 110 on a 240 tall file, drawn at 136 by
## scaling the whole plate (its caps are taller than the button), as Done.
const PLAY_MARGINS: Vector4 = AquariumTokens.DONE_MARGINS
const PLAY_FILE_HEIGHT: float = AquariumTokens.DONE_FILE_HEIGHT
## panel_cream: nine-patch 60 / 60 / 60 / 72 (Phase 2 art README).
const CREAM_MARGINS: Vector4 = Vector4(60.0, 60.0, 60.0, 72.0)
const PRESSED_BRIGHTNESS: float = 0.88

# --- 8 Motion --------------------------------------------------------------------------------
const SELECT_PEAK: float = UiTokens.SHOP_BOUNCE_PEAK
const SELECT_S: float = UiTokens.SHOP_BOUNCE_S
const SEAL_POP_PEAK: float = 1.15
const SEAL_POP_S: float = UiTokens.SKIN_POP_S
const SEAL_FADE_S: float = 0.15
const SPARKLES: int = 8
const SPARKLE_BOX: float = 48.0
const SPARKLE_FROM: float = 0.6
const SPARKLE_TRAVEL: float = 140.0
const SPARKLE_S: float = 0.5
const CONTENT_FADE_S: float = 0.15
