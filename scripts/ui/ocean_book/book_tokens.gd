class_name BookTokens
extends RefCounted
## Sizes, art and motion of the Ocean Book (docs/design/phase2-revamp/phase2-design.md 5
## and 6, SOU-232). Base px after `canvas_items` / `expand`. Where the art README
## (`art_src/phase2/README.md`) gives a nine-patch margin or a card geometry, the README's
## number is the file's and wins over the spec (Director decisions on SOU-230); the
## Board's notes on the mock win over the spec too (page sizes, chips, the 70 % creature).

const ART: String = "res://assets/ui/art/phase2/"

# --- Layout: S_top = T + EDGE_TOP, S_bot = H - B - EDGE_BOTTOM (1) ----------------------
const EDGE_TOP: int = 24
const EDGE_BOTTOM: int = 56
const CONTENT_WIDTH: float = 952.0

# --- Title ribbon (5.1, 5.2) ------------------------------------------------------------
## The ribbon keeps its aspect inside this box, centred, top = S_top.
const RIBBON_BOX: Vector2 = Vector2(640.0, 130.0)
const RIBBON_FILE: Vector2 = Vector2(728.0, 180.0)
## The text's centre line on the arch, file y (README: y = 97 - 22 (1 - u^2) at u = 0).
const RIBBON_TEXT_Y: float = 75.0
## The stars' inner tips in file x: the words go between them with TITLE_STAR_GAP each
## side (the Board's rule on the Aquarium's ribbon, SOU-231).
const RIBBON_STAR_LEFT_END: float = 140.0
const RIBBON_STAR_RIGHT_START: float = 588.0
const TITLE_STAR_GAP: float = 14.0
const TITLE_FONT: int = 46
const TITLE_FONT_MIN: int = 28
const TITLE_OUTLINE: int = 6

# --- 5.1 List ---------------------------------------------------------------------------
const HEADER_TOP: float = 146.0
const HEADER_SIZE: Vector2 = Vector2(952.0, 120.0)
## book_header / book_header_gold: nine-patch 60 / 48 / 60 / 60 (README).
const HEADER_MARGINS: Vector4 = Vector4(60.0, 48.0, 60.0, 60.0)
## The cream area's centre line (README: cream y 14..94).
const HEADER_ROW_Y: float = 54.0
const COUNT_X: float = 32.0
const COUNT_FONT: int = 52
const CROWN: float = 40.0
const CROWN_GAP: float = 12.0
const BAR_SIZE: Vector2 = Vector2(520.0, 36.0)
## The bar's right edge from the header's left.
const BAR_RIGHT: float = 920.0
const TRACK_MARGINS: Vector4 = Vector4(20.0, 18.0, 20.0, 18.0)
const FILL_MARGINS: Vector4 = Vector4(16.0, 14.0, 16.0, 14.0)
const GRID_TOP: float = 290.0
const GRID_MAX_HEIGHT: float = 1280.0
## The grid ends at least this far above S_bot (Back 136 + 24).
const GRID_BOTTOM_FROM_SBOT: float = 160.0
const BACK_HEIGHT: float = 136.0
const COLUMNS: int = 3
const CARD: float = 296.0
const GAP: int = 32

# --- 5.1 Cards (Director decision 1: the art's window and plate row) ----------------------
## The round window of book_card_*: centre (148, 118), radius 94.
const WINDOW_CENTRE: Vector2 = Vector2(148.0, 118.0)
const WINDOW_RADIUS: float = 94.0
## The picture radius by group (Small, Medium, Big, Giant): 80 / 88 / 92 / 94.
const PICTURE_RADII: Array[float] = [80.0, 88.0, 92.0, 94.0]
## The name plate row of the card art (x 28..268, y 220..264).
const PLATE_ROW: Rect2 = Rect2(28.0, 220.0, 240.0, 44.0)
const NAME_FONT: int = 42
const NAME_FONT_MIN: int = 30
## The name keeps this much to each end of the plate.
const NAME_PAD: float = 16.0
## The card body's inner edge (body x 8..288 rx 40, navy outline 6).
const CARD_BODY: Rect2 = Rect2(11.0, 11.0, 274.0, 258.0)
const CARD_BODY_RADIUS: float = 37.0
## The group chip (Board: tinted in the group's colour, white outlined text, fully inside
## the card, no deeper into the window's rim than the round 1 mock): as wide as its word
## plus CHIP_PAD each side, at CHIP_POS. The spec's 112 x 36 at (12, 12) crossed the
## card's rounded corner and reached 24 px into the window with "Medium"; 32 tall at
## (23, 13), at most 100 wide, keeps the 24 px word inside the body's corner and the
## window depth at the round 1 mock's 14 px.
const CHIP_POS: Vector2 = Vector2(23.0, 13.0)
const CHIP_HEIGHT: float = 32.0
const CHIP_PAD: float = 8.0
const CHIP_MIN_WIDTH: float = 64.0
const CHIP_MAX_WIDTH: float = 100.0
const CHIP_FONT: int = 24
## Board 2026-12-17 (round 2): the titles' bold weight with a navy outline of about
## 4 px; the word, its outline included, at least 6 px from each end of the chip.
## At 24 px bold with that outline "Medium" is 92 px wide and the chip at most 100, so
## a word that does not keep the margins shrinks to CHIP_FONT_MIN (the round-1 mock
## drew these words at 20 px).
const CHIP_OUTLINE: int = 4
const CHIP_WORD_MARGIN: float = 6.0
const CHIP_FONT_MIN: int = 22
## book_chip: 120 x 48, nine-patch 24 / 20 / 24 / 26 (README). It is drawn at the file's
## height and scaled to the chip's (36 / 48), so the caps keep their shape.
const CHIP_FILE: Vector2 = Vector2(120.0, 48.0)
const CHIP_MARGINS: Vector4 = Vector4(24.0, 20.0, 24.0, 26.0)
## Group colours (README, approved by the Board 2026-12-17) and the locked chip's.
const GROUP_COLOURS: Array[Color] = [Color("#4FD3E6"), Color("#FF7A8A"), Color("#A66BE0"), Color("#FFC531")]
const LOCKED_CHIP_COLOUR: Color = Color("#8E9BB3")
## The round 1 mock's chip reached this deep into the window disc (its outline
## included); the chip may not go deeper (Board).
const CHIP_RIM_DEPTH_MAX: float = 14.0
const SEAL: float = 64.0
const SEAL_INSET: float = 6.0
## state_lock (it carries its own light plate) at the window's lower right.
const LOCK: float = 48.0
const LOCK_CENTRE: Vector2 = Vector2(208.0, 178.0)
const CARD_PRESSED_BRIGHTNESS: float = 0.92

# --- 5.2 Page (Board notes on the mock win over the spec) ---------------------------------
const PANEL_WIDTH: float = 1000.0
const PANEL_TOP: float = 146.0
## The panel ends at least this far above S_bot (nav row 136 + 24).
const PANEL_BOTTOM_FROM_SBOT: float = 160.0
## panel_cream: nine-patch 60 / 60 / 60 / 72 (README).
const PANEL_MARGINS: Vector4 = Vector4(60.0, 60.0, 60.0, 72.0)
## The page's column, top to bottom: pad, stage, gap, size chip, gap, note, gap, tiles,
## pad. At the spec's minimum (P = 1050) and at the Board's maximum (stage 780, tiles
## 190, gaps 36, 40 px margins); in between every part grows in step.
const PAD_MIN: float = 24.0
const PAD_MAX: float = 40.0
const STAGE_HEIGHT_MIN: float = 560.0
const STAGE_HEIGHT_MAX: float = 780.0
const STAGE_WIDTH_MAX: float = 880.0
const GAP_CHIP_MIN: float = 16.0
const GAP_NOTE_MIN: float = 16.0
const GAP_TILES_MIN: float = 24.0
const GAP_MAX: float = 36.0
const TILE_HEIGHT_MIN: float = 150.0
const TILE_HEIGHT_MAX: float = 190.0
## Room left over the maximum column up to this is split above and below inside the
## panel (1920 tall: 140 px); more than this and the panel ends 40 px under the tiles
## and is centred between the ribbon and the nav row (2400, 2640).
const REST_FILL_MAX: float = 200.0
## book_stage_*: a fixed 760 x 700 picture, fitted by aspect, never stretched.
const STAGE_FILE: Vector2 = Vector2(760.0, 700.0)
## Board: the creature fills at most 70 % of the stage's height; the picture radius is
## at most 312 (spec 5.2) and the body at most 90 % of the stage's width.
const CREATURE_HEIGHT_SHARE: float = 0.70
const CREATURE_WIDTH_SHARE: float = 0.90
const PAGE_RADIUS_MAX: float = 312.0
const SIZE_CHIP: Vector2 = Vector2(320.0, 56.0)
const SIZE_CHIP_FONT: int = 36
const NOTE_SIZE: Vector2 = Vector2(952.0, 180.0)
## The note's text area (README: x 48..904, y 44..156).
const NOTE_TEXT: Rect2 = Rect2(48.0, 44.0, 856.0, 112.0)
const FACT_FONT: int = 42
const FACT_FONT_MIN: int = 34
const FACT_MAX_LINES: int = 2
const TILE_WIDTH: float = 296.0
const TILE_GAP: float = 32.0
## book_stat_tile: nine-patch 40 / 36 / 40 / 44 (README).
const TILE_MARGINS: Vector4 = Vector4(40.0, 36.0, 40.0, 44.0)
## Caption and value centre lines as shares of the tile's height (README: y 46 and 100
## of 150).
const TILE_CAPTION_Y: float = 46.0 / 150.0
const TILE_VALUE_Y: float = 100.0 / 150.0
const TILE_CAPTION_FONT: int = 30
const TILE_VALUE_FONT: int = 40
const TILE_FONT_MIN: int = 26
const TILE_TEXT_PAD: float = 20.0
const REWARD_COIN: float = 40.0
const REWARD_CHECK: float = 36.0
const REWARD_GAP: int = 8
const LOCKED_REWARD_ALPHA: float = 0.85
const NO_VALUE: String = "---"
const ARROW: float = 136.0
## Back is 608 wide and centred between the two arrows at the row's ends (the spec's
## 136 + 24 + 608 + 24 + 136 is 928, not 952: the gaps are 36, as in the mock).
const PAGE_BACK_WIDTH: float = 608.0
## button_arrow: 160 x 168, fitted by aspect into the 136 x 136 box.
const ARROW_FILE: Vector2 = Vector2(160.0, 168.0)
const ARROW_DISABLED_ALPHA: float = 0.4
## button_back: nine-patch 72 / 56 / 72 / 74; label row centre y 62 at 136 (README).
const BUTTON_MARGINS: Vector4 = Vector4(72.0, 56.0, 72.0, 74.0)
const BUTTON_CONTENT: Vector4 = Vector4(40.0, 0.0, 40.0, 12.0)
const BACK_FONT: int = 64

# --- 6 Motion -----------------------------------------------------------------------------
const SPARKLE: float = 48.0
const MAX_PARTICLES: int = 16
## Page sparkle (milestone 1): 12 sprites from the stage's centre, 220 px in 0.7 s.
const PAGE_SPARKLES: int = 12
const PAGE_SPARKLE_SCALE_MIN: float = 0.6
const PAGE_SPARKLE_SCALE_MAX: float = 1.0
const PAGE_SPARKLE_TRAVEL: float = 220.0
const PAGE_SPARKLE_S: float = 0.7
## Gold shine (milestone 2): a white band sweeps the gold header, 8 sparkles twinkle.
const SHINE_BAND: float = 200.0
## Board 2026-12-17 (round 2): the band is slanted, soft at both edges (transparent,
## white at SHINE_ALPHA, transparent) and masked by the gold plate's alpha. It is this
## many header heights tall (so its slanted ends never show inside the pill) and starts
## and ends this far outside the header.
const SHINE_ALPHA: float = 0.35
const SHINE_SLANT_DEG: float = 20.0
const SHINE_BAND_HEIGHT: float = 1.8
const SHINE_TRAVEL_EXTRA: float = 40.0
const SHINE_S: float = 0.8
const SHINE_SPARKLES: int = 8
const SHINE_SPARKLE_S: float = 1.0
const SHINE_STAGGER_S: float = 0.06
const SHINE_X0: float = 60.0
const SHINE_DX: float = 120.0
const SHINE_Y: Array[float] = [30.0, 90.0]
const SHINE_TOTAL_S: float = 1.5
## Page change: the content slides 40 px from the side the page comes from and fades in.
const SLIDE_PX: float = 40.0
const SLIDE_S: float = 0.16
