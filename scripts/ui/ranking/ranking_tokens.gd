class_name RankingTokens
extends RefCounted
## Sizes, art and motion of the Ranking screen (docs/design/phase3-revamp/phase3-design.md
## part 7 and 8, SOU-237). Base px after `canvas_items` / `expand`. The header is the Skins
## and Shop screens' (the same ribbon, S_top = T + 24, S_bot = H - B - 56, the 952 px column
## centred on cx). The nine-patch margins and the painted places (the podium's two plates,
## the medal's disc, the state scene's creature) are the art README's
## (`art_src/phase3/README.md`, `art_src/phase2/README.md`), which win over the spec's round
## numbers (Director decision 2 on SOU-230). The Board's notes on SOU-237 win over the spec:
## the podium steps are the art as drawn, fitted to the 288 px columns by their aspect, with
## the name and the value on the step's own plates and the medal above.
##
## This file is the one place of the screen's literals; the screen, the row, the podium,
## the medal and the choice button read them from here or from `UiTokens`.

# --- 7.1 Layout: S_top = T + EDGE_TOP, S_bot = H - B - EDGE_BOTTOM --------------------------
const EDGE_TOP: int = SkinsTokens.EDGE_TOP
const EDGE_BOTTOM: int = SkinsTokens.EDGE_BOTTOM
const CONTENT_WIDTH: float = 952.0
const TITLE_BOX: Vector2 = SkinsTokens.TITLE_BOX
const TITLE_LEFT_FROM_CX: float = SkinsTokens.TITLE_LEFT_FROM_CX
## The debug "Test data" chip: `book_chip` 200 x 56, right = cx + 500, centred on S_top + 60,
## text 30 navy (shrinking in steps of 2 to 24 to keep the chip's end margins).
const TEST_CHIP_SIZE: Vector2 = Vector2(200.0, 56.0)
const TEST_CHIP_RIGHT_FROM_CX: float = 500.0
const TEST_CHIP_CENTRE_Y: float = 60.0
const TEST_CHIP_FONT: int = 32
const TEST_CHIP_FONT_MIN: int = 24
## The caption line: 952 x 48 at S_top + 132; 40 white, outline 5 navy, on the water.
const CAPTION_TOP: float = 132.0
const CAPTION_HEIGHT: float = 48.0
const CAPTION_FONT: int = 40
const CAPTION_OUTLINE: int = 5
## The panel: S_top + 196 to S_bot - 640 (Best score with chips).
const PANEL_TOP: float = 196.0
const PANEL_BOTTOM_FROM_SBOT: float = 640.0
## panel_cream: nine-patch 60 / 60 / 60 / 72 (Phase 2 art README); content inset 24.
const PANEL_MARGINS: Vector4 = SkinsTokens.CREAM_MARGINS
const PANEL_INSET: float = 24.0
## The own slot (952 x 136), the chips and the tabs (136 tall) and Back (952 x 136), from S_bot.
const OWN_TOP_FROM_SBOT: float = 616.0
const CHIPS_TOP_FROM_SBOT: float = 456.0
const TABS_TOP_FROM_SBOT: float = 296.0
const CONTROL_HEIGHT: float = 136.0
const CHIP_WIDTH: float = 304.0
const CHIP_GAP: int = 20
const TAB_WIDTH: float = 468.0
const TAB_GAP: int = 16
## Total stars draws no chips: the panel's bottom and the own slot move down this much.
const STARS_SHIFT: float = 160.0
## Signed out: Sign in (home_play, 952 x 184) at S_bot - 344; the panel is the Empty /
## Offline / Error panel (S_bot - 640) so the state scene fills it (Board, SOU-237: was down
## to S_bot - 368, which left cream bands above and below the scene).
const SIGN_IN_TOP_FROM_SBOT: float = 344.0
const SIGN_IN_HEIGHT: float = 184.0

# --- 7.1, 7.5 Controls ---------------------------------------------------------------------------
## button_back (Back, Try again): the Phase 2 margins, label 56.
const BACK_MARGINS: Vector4 = SkinsTokens.BACK_MARGINS
const BACK_CONTENT: Vector4 = SkinsTokens.BACK_CONTENT
const BACK_FONT: int = 60
## home_play (Sign in): the Done button's plate, label 64; "Signing in…" at 0.7 alpha.
const SIGN_IN_MARGINS: Vector4 = AquariumTokens.DONE_MARGINS
const SIGN_IN_CONTENT: Vector4 = Vector4(24.0, 0.0, 24.0, 16.0)
const SIGN_IN_FONT: int = 70
const SIGN_IN_PENDING_ALPHA: float = 0.7
const SIGN_IN_PRESSED_BRIGHTNESS: float = SkinsTokens.PRESSED_BRIGHTNESS
const SIGN_IN_SINK: int = 12
## Chips and tabs: `tab_plate` / `tab_plate_on`, nine-patch 44 / 44 / 44 / 60 (Phase 2 art
## README). The label's centre line is the plate's face: y 60 on the blue plate, y 56 on the
## raised gold one (the tab icons' rule). Chips 44, tabs 52; navy with no outline on both
## plates (Board, SOU-237: was white with a 5 px navy outline on blue, hard to read).
const CHOICE_MARGINS: Vector4 = AquariumTokens.TAB_MARGINS
const CHOICE_TEXT_Y: float = AquariumTokens.TAB_ICON_Y
const CHOICE_TEXT_Y_ON: float = AquariumTokens.TAB_ICON_Y_ON
const CHOICE_SIDE: float = 16.0
const CHIP_FONT: int = 44
const TAB_FONT: int = 52
const CHOICE_TEXT_ON: Color = UiTokens.NAVY
const CHOICE_TEXT_OFF: Color = UiTokens.NAVY
## The least contrast of a chip or tab label against its plate's face (WCAG AA body text).
const CHOICE_MIN_CONTRAST: float = 4.5

# --- 7.4 Rows and the own row ----------------------------------------------------------------
## rank_row, rank_row_alt, rank_own: 400 x 112 files, nine-patch 48 / 40 / 48 / 52 (README).
const ROW_MARGINS: Vector4 = Vector4(48.0, 40.0, 48.0, 52.0)
## Ranks 1 to 3 in a row without a podium: no numeral on the medal (Board, SOU-237); the
## rank number stands in the rank column this far left of the medal.
const MEDAL_NUMBER_GAP: int = 8

# --- 7.3 The podium (Board note: the art as drawn) -----------------------------------------------
## The block is the inner width; columns of 288, 20 apart, in the order 2nd, 1st, 3rd.
const PODIUM_WIDTH: float = 904.0
const PODIUM_COLUMN: float = 288.0
const PODIUM_GAP: float = 20.0
const PODIUM_ORDER: Array[int] = [2, 1, 3]
## The podium is drawn only when the list has at least this many rows.
const PODIUM_MIN_ROWS: int = 3
## podium_1 / 2 / 3: 304 wide, 300 / 250 / 220 tall (README), fitted to 288 by their aspect.
const PODIUM_FILE_WIDTH: float = 304.0
const PODIUM_FILE_HEIGHTS: Array[float] = [300.0, 250.0, 220.0]
## The step's name plate and value band in file px (README: x 24..280, y 70..126 and
## x 44..260, y 146..200), the same on the three steps.
const PODIUM_NAME_PLATE: Rect2 = Rect2(24.0, 70.0, 256.0, 56.0)
const PODIUM_VALUE_BAND: Rect2 = Rect2(44.0, 146.0, 216.0, 54.0)
## The text keeps this much (drawn px) to each end of its plate.
const PODIUM_TEXT_PAD: float = 10.0
## The medal: 112 on the 1st, 96 on the 2nd and 3rd; its centre this far above the step's
## top in file px (README: "centre 52 above the step's top").
const PODIUM_MEDALS: Array[float] = [112.0, 96.0, 96.0]
const PODIUM_MEDAL_ABOVE: float = 52.0
## Air above the tallest column's medal.
const PODIUM_AIR: float = 16.0
## Name 36 navy, one line ending with an ellipsis. Value 40 shrinking in steps of 2 to 30,
## white with a 4 px navy outline on the step's dark band (README).
const PODIUM_NAME_FONT: int = 36
const PODIUM_VALUE_FONT: int = 40
const PODIUM_VALUE_FONT_MIN: int = 30
const PODIUM_VALUE_OUTLINE: int = 4
const PODIUM_STAR: float = 40.0
const PODIUM_STAR_GAP: int = 6
## The player on the podium: `rank_own` over the step's two plates, this much (file px)
## round them, the name and the value on it.
const PODIUM_OWN_PAD: float = 8.0

# --- 7.6 States ------------------------------------------------------------------------------------
## state_scene: a 952 x 1000 framed scene (README), fitted by its aspect into the panel's
## inner area and centred; the creature at (476, 340) of the scene in a 260 body box (scaled
## with the scene, never above 260); the message 24 below the creature, the second line 12
## below the message, both inside the scene's width less 100 file px each side.
const STATE_SCENE_FILE: Vector2 = Vector2(952.0, 1000.0)
const STATE_CREATURE_AT: Vector2 = Vector2(476.0, 340.0)
const STATE_CREATURE_BOX: float = 260.0
const STATE_TEXT_GAP: float = 24.0
const STATE_SUB_GAP: float = 12.0
const STATE_TEXT_SIDE: float = 100.0
## The message's size: Fredoka's body size (SOU-269). At the raised UiTokens.FONT_BODY the
## longest message ("Sign in with Google Play Games to see the ranking.") took a third line
## and pushed the second line onto the sand.
const STATE_MESSAGE_FONT: int = 58
const STATE_BOB_PX: float = 6.0
const STATE_BOB_S: float = 3.0

# --- 8 Motion --------------------------------------------------------------------------------------
## Podium entry: the columns rise 40 px and fade in, ease-out, 0.2 s each, 3rd, 2nd, 1st,
## 0.08 s apart; each medal scales 0 to 1.1 to 1.0 over 0.25 s as its column lands.
const PODIUM_RISE: float = 40.0
const PODIUM_RISE_S: float = 0.2
const PODIUM_STAGGER_S: float = 0.08
const PODIUM_ENTRY_ORDER: Array[int] = [3, 2, 1]
const PODIUM_MEDAL_PEAK: float = 1.1
const PODIUM_MEDAL_S: float = 0.25


## The drawn size factor of the podium steps (288 / 304).
static func podium_factor() -> float:
	return PODIUM_COLUMN / PODIUM_FILE_WIDTH


## The drawn height of the step of `rank` (1 to 3).
static func podium_step_height(rank: int) -> float:
	return PODIUM_FILE_HEIGHTS[rank - 1] * podium_factor()


## The podium block's height: the air, the 1st's medal above its step, the 1st's step.
static func podium_height() -> float:
	var above: float = PODIUM_MEDAL_ABOVE * podium_factor() + PODIUM_MEDALS[0] * 0.5
	return ceilf(PODIUM_AIR + above + podium_step_height(1))
