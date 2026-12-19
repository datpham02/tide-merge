class_name ShopTokens
extends RefCounted
## Sizes, art and motion of the Shop (docs/design/phase3-revamp/phase3-design.md part 6
## and 8, SOU-236). Base px after `canvas_items` / `expand`. The header is the Skins
## screen's (the same ribbon, pill and S_top / S_bot); the nine-patch margins and the
## painted places (the icon well, the chest) are the art README's
## (`art_src/phase3/README.md`, the SVG notes), which win over the spec's round numbers
## (Director decision 2 on SOU-230). The Board's notes on SOU-236 win over the spec:
## the name, effect and owned line have floors of 52, 36 and 30 px.

# --- 6.1 Layout: S_top = T + EDGE_TOP, S_bot = H - B - EDGE_BOTTOM ------------------------
const EDGE_TOP: int = SkinsTokens.EDGE_TOP
const EDGE_BOTTOM: int = SkinsTokens.EDGE_BOTTOM
const CONTENT_WIDTH: float = SkinsTokens.CONTENT_WIDTH
const TITLE_BOX: Vector2 = SkinsTokens.TITLE_BOX
const TITLE_LEFT_FROM_CX: float = SkinsTokens.TITLE_LEFT_FROM_CX
const PILL_RIGHT_FROM_CX: float = SkinsTokens.PILL_RIGHT_FROM_CX
const PILL_SIZE: Vector2 = SkinsTokens.PILL_SIZE
const PILL_CENTRE_Y: float = SkinsTokens.PILL_CENTRE_Y
## The stack (strip slot top to Back bottom) hangs from S_bot: 1282 px.
const STACK_HEIGHT: float = 1282.0
const STRIP_TOP_FROM_SBOT: float = 1282.0
const STRIP_SIZE: Vector2 = Vector2(952.0, 150.0)
## Card tops from S_bot: 1108, 784, 460 (300 tall, 24 apart).
const CARD_TOPS_FROM_SBOT: Array[float] = [1108.0, 784.0, 460.0]
const CARD_SIZE: Vector2 = Vector2(952.0, 300.0)
const CARD_GAP: float = 24.0
const BACK_SIZE: Vector2 = Vector2(952.0, 136.0)
const BACK_FONT: int = SkinsTokens.BACK_FONT
const BACK_MARGINS: Vector4 = SkinsTokens.BACK_MARGINS
const BACK_CONTENT: Vector4 = SkinsTokens.BACK_CONTENT

# --- 6.3 The chest strip -------------------------------------------------------------------
## chest_strip: a 600 x 200 file, nine-patch 264 / 60 / 60 / 70 (art README). Its caps are
## taller than the 150 px slot, so the whole plate is drawn at the file's height and
## scaled to 150 (the chest painted in the left cap keeps its shape).
const STRIP_FILE_HEIGHT: float = 200.0
const STRIP_MARGINS: Vector4 = Vector4(264.0, 60.0, 60.0, 70.0)
## The chest painted in the left cap: x 36..216, y 28..176 of the file.
const STRIP_CHEST: Rect2 = Rect2(36.0, 28.0, 180.0, 148.0)
## The cream text plate starts at file x 236; the title keeps 16 px inside it.
const STRIP_CREAM_LEFT: float = 236.0
const STRIP_TEXT_PAD: float = 16.0
const STRIP_TITLE_FONT: int = 44
const STRIP_TITLE_FONT_MIN: int = 36
## The Watch button: 520 x 136, right at 952 - 8, centred vertically.
const WATCH_SIZE: Vector2 = Vector2(520.0, 136.0)
const WATCH_RIGHT_INSET: float = 8.0
const WATCH_FONT: int = 44
## The title keeps this much air to the Watch button.
const STRIP_TITLE_GAP: float = 12.0
## Board on SOU-238: the Watch button is one gold `home_play` button on the strip's cream
## plate (no plate of its own under it): the play icon, "+40" and the coin, navy, centred
## on the gold face (y 5..116 of the 136 px button, the lip below).
const WATCH_FACE_CENTRE_Y: float = 60.0
const WATCH_AMOUNT_FONT: int = 56
const WATCH_PLAY_ICON: float = 64.0
const WATCH_COIN_ICON: float = 56.0
const WATCH_ICON_GAP: int = 12
## During the arm delay the whole button is at this alpha (shape and colours kept); when
## it arms a shine crosses the gold face: a band 120 file px wide, tilted, in 0.45 s.
const WATCH_UNARMED_ALPHA: float = 0.6
const WATCH_SHINE_S: float = 0.45
const WATCH_SHINE_WIDTH: float = 120.0
const WATCH_SHINE_TILT: float = 0.35
const WATCH_SHINE_ALPHA: float = 0.55

# --- 6.4 A card (952 x 300) ------------------------------------------------------------------
## shop_card: a 480 x 240 file, nine-patch 200 / 44 / 44 / 52 (art README). Drawn at the
## file's height and scaled to 300, so the round icon well in the left cap stays round.
const CARD_FILE_HEIGHT: float = 240.0
const CARD_MARGINS: Vector4 = Vector4(200.0, 44.0, 44.0, 52.0)
## The icon well: centre (108, 118), outer radius 80 in the file.
const WELL_CENTRE: Vector2 = Vector2(108.0, 118.0)
const WELL_RADIUS: float = 80.0
## The cream area: y 15..215 of the file.
const CARD_CREAM_TOP: float = 15.0
const CARD_CREAM_BOTTOM: float = 215.0
const ICON: float = 160.0
## The text column starts 16 px right of the well and ends 16 px left of the Buy button.
const TEXT_GAP: float = 16.0
const NAME_FONT: int = 56
## Board on SOU-236: the name at least 52.
const NAME_FONT_MIN: int = 52
## Board on SOU-236: the effect at least 36. It is never shrunk below; a line wider than
## the column wraps to a second line instead (the spec's shrink to 28 is replaced).
const EFFECT_FONT: int = 36
const EFFECT_LINES: int = 2
## Board on SOU-236: the owned line at least 30.
const OWNED_FONT: int = 30
const COUNT_FONT: int = 40
const PIP: float = 28.0
const PIP_GAP: float = 8.0
## Between "Owned", the count and the pips.
const OWNED_GAP: float = 12.0
## Between the name and the effect, and the effect and the owned line.
const NAME_GAP: float = 4.0
const EFFECT_GAP: float = 12.0

# --- 6.5 The Buy button (260 x 136) -----------------------------------------------------------
const BUY_SIZE: Vector2 = UiTokens.SHOP_BUY
## Right 32 in the card, centred vertically.
const BUY_RIGHT_INSET: float = 32.0
const CAPTION_FONT: int = 32
const PRICE_FONT: int = 48
const FULL_COUNT_FONT: int = 36
const BUY_ICON: float = 44.0
const BUY_ICON_GAP: int = 8
## The caption's and the row's centre lines inside the 136 px plate: inside every face
## (the gold plate's face is y 5..116 at 136 tall; the cream and hatched faces end about
## y 101, the bottom caps' rim and lip below).
const CAPTION_CENTRE_Y: float = 32.0
const ROW_CENTRE_Y: float = 80.0
const PLAY_MARGINS: Vector4 = SkinsTokens.PLAY_MARGINS
const PLAY_FILE_HEIGHT: float = SkinsTokens.PLAY_FILE_HEIGHT
const CREAM_MARGINS: Vector4 = SkinsTokens.CREAM_MARGINS
const HATCHED_MARGINS: Vector4 = SkinsTokens.CARD_MARGINS
const PRESSED_BRIGHTNESS: float = SkinsTokens.PRESSED_BRIGHTNESS

# --- 8 Motion ----------------------------------------------------------------------------------
const BOUNCE_PEAK: float = UiTokens.SHOP_BOUNCE_PEAK
const BOUNCE_S: float = UiTokens.SHOP_BOUNCE_S
## The pip that turns on: 0 to 1.2 to 1.0 in 0.2 s.
const PIP_POP_PEAK: float = 1.2
const PIP_POP_S: float = 0.2
