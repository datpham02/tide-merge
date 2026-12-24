class_name RankingScreen
extends UiScreen
## The in-game Ranking screen (docs/design/phase3-revamp/phase3-design.md part 7 and 8;
## m4-design.md 5.8; AC-61 to AC-76). Over Home's deep water (`DeepBackdrop`), top to
## bottom: the title ribbon "Ranking" and, in a debug build, the "Test data" chip; the
## caption line (what the board is; "Not up to date" on a stale list); the `panel_cream`
## panel (the podium and the rows, the skeleton or a state's scene; the one thing that
## scrolls); the pinned own row slot (or Try again); the window chips (Best score only);
## the board tabs; Back. Signed out: only the panel, Sign in and Back.
##
## Layout (7.1, 7.2): everything is placed from S_top = T + 24 and S_bot = H - B - 56 in a
## 952 px column centred on cx; the stack from the own slot down hangs from S_bot and every
## extra pixel of height goes to the panel. Sizes are `RankingTokens`.
##
## The podium (7.3) heads the list when it has at least 3 rows: ranks 1 to 3 stand on it
## and the list starts at rank 4. It rises in once per opening; later lists fade in.
##
## It draws the `RankingModel` of the `LeaderboardSync` it is given and forwards taps; it
## never calls the service. It opens over the menu (no game, no clock, no log line, no
## save) and `UiRoot` returns to the menu on `back_pressed`.

signal back_pressed

const TITLE: String = "Ranking"
const TEST_CHIP: String = "Test data"
const CAPTIONS: Dictionary = {"best": "Best endless score", "stars": "Stars from all levels"}
const STALE: String = "Not up to date"
const TAB_LABELS: Dictionary = {"best": "Best score", "stars": "Total stars"}
const CHIP_LABELS: Dictionary = {"all": "All time", "week": "This week", "day": "Today"}
const TEXT_EMPTY: String = "No scores yet"
const TEXT_EMPTY_SUB: String = "Be the first!"
const TEXT_SIGNED_OUT: String = "Sign in with Google Play Games to see the ranking."
const TEXT_SIGNED_OUT_SUB: String = "Signing in is optional."
const TEXT_OFFLINE: String = "No connection"
const TEXT_ERROR: String = "Can't load the ranking"
const SIGN_IN: String = "Sign in"
const SIGNING_IN: String = "Signing in…"
const TRY_AGAIN: String = "Try again"
const BACK: String = "Back"
## The creature of each state (existing creature art: base and open eyes, no bubble).
const STATE_CREATURES: Dictionary = {
	"empty": "octopus",
	"signed_out": "turtle",
	"offline": "crab",
	"error": "puffer",
}
## Classic's creature art (CreatureTextures.path_for); the picture is drawn in the equipped set (SOU-258).
const CREATURE_ART: String = "res://assets/creatures/%s_%s.png"
const RIBBON_ART: Texture2D = preload("res://assets/ui/art/phase2/title_ribbon.png")
const PANEL_ART: Texture2D = preload("res://assets/ui/art/phase2/panel_cream.png")
const BACK_ART: Texture2D = preload("res://assets/ui/art/phase2/button_back.png")
const BACK_PRESSED_ART: Texture2D = preload("res://assets/ui/art/phase2/button_back_pressed.png")
const PLAY_ART: Texture2D = preload("res://assets/ui/art/home/home_play.png")
const PLAY_PRESSED_ART: Texture2D = preload("res://assets/ui/art/home/home_play_pressed.png")
const SCENE_ART: Texture2D = preload("res://assets/ui/art/phase3/state_scene.png")

## Shows the "Test data" chip (a debug build); tests set it.
var debug_build: bool = OS.is_debug_build()
## Reduce Motion (no row stagger, no podium rise, a still skeleton and creature); read from
## the system on open unless `follow_system_motion` is false (tests).
var reduce_motion: bool = false
var follow_system_motion: bool = true

@onready var _backdrop: DeepBackdrop = %Backdrop

var _sync: LeaderboardSync = null
var _model: RankingModel = null
## The creature art of the state picture: the equipped set's (read on first use); a test may set it.
var picture_textures: CreatureTextures = null
var _layout: Control = null
var _ribbon: TextureRect = null
var _title: Label = null
var _test_chip: BookChip = null
var _caption_line: Control = null
var _caption: Label = null
var _stale: Label = null
var _panel: PanelContainer = null
var _body: Control = null
var _list: ScrollContainer = null
var _drag: DragScroll = null
var _content: VBoxContainer = null
var _podium: RankingPodium = null
var _rows_box: VBoxContainer = null
var _skeleton: VBoxContainer = null
var _state_box: Control = null
var _scene: TextureRect = null
var _picture: Control = null
var _picture_base: TextureRect = null
var _picture_eyes: TextureRect = null
var _texts: VBoxContainer = null
var _message: Label = null
var _sub: Label = null
var _own_slot: Control = null
var _own_row: RankingRow = null
var _own_skeleton: RankingRow = null
var _try_again: HomeArtButton = null
var _chips_row: HBoxContainer = null
var _chips: Dictionary = {}
var _tabs_row: HBoxContainer = null
var _tabs: Dictionary = {}
var _sign_in: AquariumDoneButton = null
var _back: HomeArtButton = null
var _toast_layer: Control = null
var _toast: MessageToast = null
var _toast_tween: Tween = null
var _rows: Array[RankingRow] = []
var _rows_signature: String = ""
var _fade_tween: Tween = null
var _pulse_tween: Tween = null
var _last_message: String = ""
## The podium rose in since this opening (8: once per opening).
var _podium_played: bool = false
var _picture_rest_y: float = 0.0
var _bob_time: float = 0.0


func _ready() -> void:
	edge_top = RankingTokens.EDGE_TOP
	edge_bottom = RankingTokens.EDGE_BOTTOM
	_safe.add_theme_constant_override("margin_left", 0)
	_safe.add_theme_constant_override("margin_right", 0)
	set_insets(0.0, 0.0)
	_build()
	set_process(false)


# --- Building ---------------------------------------------------------------------------

func _build() -> void:
	_layout = Control.new()
	_layout.name = "Layout"
	_layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe.add_child(_layout)
	_build_header()
	_build_panel()
	_build_own_slot()
	_chips_row = _button_row("Chips", RankingTokens.CHIP_GAP)
	for window: String in LeaderboardService.WINDOWS:
		var chip: RankingChoiceButton = _choice_button("Chip_%s" % window, String(CHIP_LABELS[window]), RankingTokens.CHIP_WIDTH, RankingTokens.CHIP_FONT)
		chip.pressed.connect(_on_chip_pressed.bind(window))
		_chips_row.add_child(chip)
		_chips[window] = chip
	_tabs_row = _button_row("Tabs", RankingTokens.TAB_GAP)
	for board: String in LeaderboardService.BOARDS:
		var tab: RankingChoiceButton = _choice_button("Tab_%s" % board, String(TAB_LABELS[board]), RankingTokens.TAB_WIDTH, RankingTokens.TAB_FONT)
		tab.pressed.connect(_on_tab_pressed.bind(board))
		_tabs_row.add_child(tab)
		_tabs[board] = tab
	_sign_in = AquariumDoneButton.new()
	_sign_in.name = "SignInButton"
	_sign_in.text = SIGN_IN
	_sign_in.normal_art = PLAY_ART
	_sign_in.pressed_art = PLAY_PRESSED_ART
	_sign_in.art_margins = RankingTokens.SIGN_IN_MARGINS
	_sign_in.content_margins = RankingTokens.SIGN_IN_CONTENT
	_sign_in.pressed_brightness = RankingTokens.SIGN_IN_PRESSED_BRIGHTNESS
	_sign_in.sink_px = RankingTokens.SIGN_IN_SINK
	_sign_in.gold_focus = false
	_sign_in.focus_mode = Control.FOCUS_ALL
	_sign_in.custom_minimum_size = Vector2(0.0, RankingTokens.SIGN_IN_HEIGHT)
	_sign_in.add_theme_font_size_override("font_size", RankingTokens.SIGN_IN_FONT)
	_sign_in.pressed.connect(_on_sign_in_pressed)
	_layout.add_child(_sign_in)
	_back = _art_button("BackButton", BACK)
	_back.pressed.connect(func() -> void: back_pressed.emit())
	_layout.add_child(_back)
	_toast_layer = Control.new()
	_toast_layer.name = "ToastLayer"
	_toast_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_layer)
	_toast_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layout.resized.connect(_apply_layout)


func _build_header() -> void:
	_ribbon = TextureRect.new()
	_ribbon.name = "Title"
	_ribbon.texture = RIBBON_ART
	_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ribbon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ribbon.stretch_mode = TextureRect.STRETCH_SCALE
	_layout.add_child(_ribbon)
	_title = Label.new()
	_title.name = "TitleText"
	_title.text = TITLE
	_title.theme_type_variation = &"TitleLabel"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_theme_constant_override("shadow_offset_y", 0)
	_ribbon.add_child(_title)
	_test_chip = BookChip.new()
	_test_chip.name = "TestChip"
	_test_chip.use_title_weight()
	_layout.add_child(_test_chip)
	_caption_line = Control.new()
	_caption_line.name = "CaptionLine"
	_caption_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layout.add_child(_caption_line)
	_caption = _caption_label("Caption", HORIZONTAL_ALIGNMENT_LEFT)
	_caption_line.add_child(_caption)
	_stale = _caption_label("Stale", HORIZONTAL_ALIGNMENT_RIGHT)
	_stale.text = STALE
	_caption_line.add_child(_stale)


## 7.1 row 3: 40 white with a 5 px navy outline, on the water.
func _caption_label(label_name: String, align: HorizontalAlignment) -> Label:
	var label: Label = Label.new()
	label.name = label_name
	label.theme_type_variation = &"TitleLabel"
	label.add_theme_font_size_override("font_size", RankingTokens.CAPTION_FONT)
	label.add_theme_color_override("font_color", UiTokens.WHITE)
	label.add_theme_color_override("font_outline_color", UiTokens.NAVY)
	label.add_theme_constant_override("outline_size", RankingTokens.CAPTION_OUTLINE)
	label.add_theme_constant_override("shadow_offset_y", 0)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return label


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.name = "ListPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = PANEL_ART
	style.texture_margin_left = RankingTokens.PANEL_MARGINS.x
	style.texture_margin_top = RankingTokens.PANEL_MARGINS.y
	style.texture_margin_right = RankingTokens.PANEL_MARGINS.z
	style.texture_margin_bottom = RankingTokens.PANEL_MARGINS.w
	style.content_margin_left = RankingTokens.PANEL_INSET
	style.content_margin_right = RankingTokens.PANEL_INSET
	style.content_margin_top = RankingTokens.PANEL_INSET
	style.content_margin_bottom = RankingTokens.PANEL_INSET
	_panel.add_theme_stylebox_override("panel", style)
	_layout.add_child(_panel)
	_body = Control.new()
	_body.name = "Body"
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.clip_contents = true
	_panel.add_child(_body)
	_list = ScrollContainer.new()
	_list.name = "List"
	_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_list.focus_mode = Control.FOCUS_ALL
	_list.gui_input.connect(_on_list_input)
	_body.add_child(_list)
	# A finger drag follows 1:1 and glides once per drawn frame (SOU-218).
	_drag = DragScroll.attach(_list)
	_list.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The list's content: the podium (the head of the list, 7.3) above the rows.
	_content = VBoxContainer.new()
	_content.name = "Content"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 0)
	_list.add_child(_content)
	_podium = RankingPodium.new()
	_podium.name = "Podium"
	_podium.visible = false
	_content.add_child(_podium)
	_rows_box = VBoxContainer.new()
	_rows_box.name = "Rows"
	_rows_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows_box.add_theme_constant_override("separation", 0)
	_content.add_child(_rows_box)
	_skeleton = VBoxContainer.new()
	_skeleton.name = "Skeleton"
	_skeleton.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skeleton.add_theme_constant_override("separation", 0)
	_body.add_child(_skeleton)
	_skeleton.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for index: int in range(UiTokens.RANK_SKELETON_ROWS):
		var bar: RankingRow = RankingRow.new()
		bar.name = "Skeleton%d" % index
		_skeleton.add_child(bar)
		bar.show_skeleton()
	_build_state()
	_body.resized.connect(_place_state)


## 7.6: the state scene, the creature on it and the two lines of text, placed by
## `_place_state`.
func _build_state() -> void:
	_state_box = Control.new()
	_state_box.name = "State"
	_state_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(_state_box)
	_state_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scene = TextureRect.new()
	_scene.name = "Scene"
	_scene.texture = SCENE_ART
	_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scene.stretch_mode = TextureRect.STRETCH_SCALE
	_state_box.add_child(_scene)
	_picture = Control.new()
	_picture.name = "Picture"
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_state_box.add_child(_picture)
	_picture_base = _picture_layer("Base")
	_picture_eyes = _picture_layer("Eyes")
	# A box of the text width: it gives the wrapping labels their width before their height.
	_texts = VBoxContainer.new()
	_texts.name = "Texts"
	_texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texts.add_theme_constant_override("separation", int(RankingTokens.STATE_SUB_GAP))
	_state_box.add_child(_texts)
	_message = Label.new()
	_message.name = "Message"
	_message.add_theme_font_size_override("font_size", RankingTokens.STATE_MESSAGE_FONT)
	_message.add_theme_color_override("font_color", UiTokens.NAVY)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texts.add_child(_message)
	_sub = Label.new()
	_sub.name = "Sub"
	_sub.theme_type_variation = &"CaptionLabel"
	_sub.add_theme_font_size_override("font_size", UiTokens.FONT_CAPTION)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texts.add_child(_sub)


func _picture_layer(layer_name: String) -> TextureRect:
	var layer: TextureRect = TextureRect.new()
	layer.name = layer_name
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return layer


func _build_own_slot() -> void:
	_own_slot = Control.new()
	_own_slot.name = "OwnSlot"
	_own_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layout.add_child(_own_slot)
	_own_row = RankingRow.new()
	_own_row.name = "OwnRow"
	_own_slot.add_child(_own_row)
	_own_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_own_row.show_own({}, false)
	_own_skeleton = RankingRow.new()
	_own_skeleton.name = "OwnSkeleton"
	_own_slot.add_child(_own_skeleton)
	_own_skeleton.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_own_skeleton.show_skeleton(true)
	_try_again = _art_button("TryAgainButton", TRY_AGAIN)
	_try_again.pressed.connect(_on_try_again_pressed)
	_own_slot.add_child(_try_again)
	_try_again.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## A `button_back` plate button (Back, Try again), label 56.
func _art_button(button_name: String, words: String) -> HomeArtButton:
	var button: HomeArtButton = HomeArtButton.new()
	button.name = button_name
	button.text = words
	button.normal_art = BACK_ART
	button.pressed_art = BACK_PRESSED_ART
	button.art_margins = RankingTokens.BACK_MARGINS
	button.content_margins = RankingTokens.BACK_CONTENT
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(0.0, RankingTokens.CONTROL_HEIGHT)
	button.add_theme_font_size_override("font_size", RankingTokens.BACK_FONT)
	return button


func _button_row(row_name: String, gap: int) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = row_name
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", gap)
	_layout.add_child(row)
	return row


## A tab or a chip (7.5): `tab_plate_on` when selected, `tab_plate` otherwise; a navy label
## on both.
func _choice_button(button_name: String, words: String, width: float, font_size: int) -> RankingChoiceButton:
	var button: RankingChoiceButton = RankingChoiceButton.new()
	button.name = button_name
	button.setup(words, width, font_size)
	return button


# --- Layout (7.1, 7.2) -------------------------------------------------------------------------

## The rectangles of 7.1 in the layout's coordinates (y 0 is S_top, the layout's height is
## S_bot - S_top) for a layout of `width` x `height`, on Best score with chips unless
## `stars` (no chips: the panel's bottom and the own slot 160 lower) or `signed_out` (Sign
## in above Back; the panel the same as on Empty, Offline and Error, S_bot - 640, so the
## state scene fills it: Board, SOU-237). By name: title, test_chip, caption, panel, own,
## chips, tabs, sign_in, back.
static func layout_rects(width: float, height: float, stars: bool = false, signed_out: bool = false) -> Dictionary:
	var cx: float = width * 0.5
	var left: float = cx - RankingTokens.CONTENT_WIDTH * 0.5
	var column: float = RankingTokens.CONTENT_WIDTH
	var control: float = RankingTokens.CONTROL_HEIGHT
	var chip: Vector2 = RankingTokens.TEST_CHIP_SIZE
	var shift: float = RankingTokens.STARS_SHIFT if stars and not signed_out else 0.0
	var panel_bottom: float = height - RankingTokens.PANEL_BOTTOM_FROM_SBOT + shift
	return {
		"title": Rect2(cx - RankingTokens.TITLE_LEFT_FROM_CX, 0.0, RankingTokens.TITLE_BOX.x, RankingTokens.TITLE_BOX.y),
		"test_chip": Rect2(cx + RankingTokens.TEST_CHIP_RIGHT_FROM_CX - chip.x, RankingTokens.TEST_CHIP_CENTRE_Y - chip.y * 0.5, chip.x, chip.y),
		"caption": Rect2(left, RankingTokens.CAPTION_TOP, column, RankingTokens.CAPTION_HEIGHT),
		"panel": Rect2(left, RankingTokens.PANEL_TOP, column, panel_bottom - RankingTokens.PANEL_TOP),
		"own": Rect2(left, height - RankingTokens.OWN_TOP_FROM_SBOT + shift, column, control),
		"chips": Rect2(left, height - RankingTokens.CHIPS_TOP_FROM_SBOT, column, control),
		"tabs": Rect2(left, height - RankingTokens.TABS_TOP_FROM_SBOT, column, control),
		"sign_in": Rect2(left, height - RankingTokens.SIGN_IN_TOP_FROM_SBOT, column, RankingTokens.SIGN_IN_HEIGHT),
		"back": Rect2(left, height - control, column, control),
	}


func _apply_layout() -> void:
	if _layout == null or _layout.size.x < 1.0:
		return
	var stars: bool = _model != null and not _model.shows_windows()
	var signed_out: bool = _model != null and _model.state == RankingModel.STATE_SIGNED_OUT
	var rects: Dictionary = layout_rects(_layout.size.x, _layout.size.y, stars, signed_out)
	_place_title(rects["title"] as Rect2)
	var chip: Rect2 = rects["test_chip"] as Rect2
	_test_chip.show_word(TEST_CHIP, chip.size, UiTokens.CREAM, UiTokens.NAVY, 0, RankingTokens.TEST_CHIP_FONT, RankingTokens.TEST_CHIP_FONT_MIN)
	_test_chip.position = chip.position
	_put(_caption_line, rects["caption"] as Rect2)
	_put(_panel, rects["panel"] as Rect2)
	_put(_own_slot, rects["own"] as Rect2)
	_put(_chips_row, rects["chips"] as Rect2)
	_put(_tabs_row, rects["tabs"] as Rect2)
	_put(_sign_in, rects["sign_in"] as Rect2)
	_put(_back, rects["back"] as Rect2)


func _put(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


## The ribbon as on the Skins and Shop screens: aspect kept in its 560 x 120 box,
## left-aligned; the title between the two stars with 14 px to each, 46 shrinking in steps
## of 2, placed again after its font size changed.
func _place_title(box: Rect2) -> void:
	var file: Vector2 = AquariumTokens.RIBBON_FILE
	var factor: float = minf(box.size.x / file.x, box.size.y / file.y)
	var drawn: Vector2 = file * factor
	_ribbon.position = Vector2(box.position.x, box.position.y + (box.size.y - drawn.y) * 0.5)
	_ribbon.size = drawn
	var left: float = AquariumTokens.RIBBON_STAR_LEFT_END * factor + AquariumTokens.TITLE_STAR_GAP
	var right: float = AquariumTokens.RIBBON_STAR_RIGHT_START * factor - AquariumTokens.TITLE_STAR_GAP
	var outline: float = float(AquariumTokens.TITLE_OUTLINE)
	var band: float = right - left - outline
	var font: Font = _title.get_theme_font("font")
	var font_size: int = AquariumTokens.TITLE_FONT
	while font_size > AquariumTokens.TITLE_FONT_MIN and font.get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x > band:
		font_size -= 2
	_title.add_theme_font_size_override("font_size", font_size)
	_title.add_theme_constant_override("outline_size", AquariumTokens.TITLE_OUTLINE)
	_title.reset_size()
	var words: Vector2 = _title.get_combined_minimum_size()
	var width: float = font.get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x + outline
	_title.size = Vector2(maxf(width, words.x), words.y)
	_title.position = Vector2((left + right - _title.size.x) * 0.5, AquariumTokens.RIBBON_TEXT_Y * factor - words.y * 0.5)


## 7.6: the scene fitted by its aspect into the panel's inner area and centred; the creature
## on the scene's creature spot; the message 24 below the creature and the second line 12
## below the message, inside the scene's text width. Placed again after the texts changed.
func _place_state() -> void:
	if _body == null or _body.size.x < 1.0:
		return
	var area: Vector2 = _body.size
	var file: Vector2 = RankingTokens.STATE_SCENE_FILE
	var factor: float = minf(area.x / file.x, area.y / file.y)
	var drawn: Vector2 = file * factor
	var origin: Vector2 = (area - drawn) * 0.5
	_scene.position = origin
	_scene.size = drawn
	var box: float = minf(RankingTokens.STATE_CREATURE_BOX * factor, RankingTokens.STATE_CREATURE_BOX)
	var spot: Vector2 = origin + RankingTokens.STATE_CREATURE_AT * factor
	_picture.size = Vector2(box, box)
	_picture_rest_y = spot.y - box * 0.5
	_picture.position = Vector2(spot.x - box * 0.5, _picture_rest_y + _bob_offset())
	var side: float = RankingTokens.STATE_TEXT_SIDE * factor
	var text_width: float = drawn.x - side * 2.0
	var top: float = _picture_rest_y + box + RankingTokens.STATE_TEXT_GAP
	_texts.custom_minimum_size = Vector2(text_width, 0.0)
	_texts.position = Vector2(origin.x + side, top)
	_texts.size = Vector2(text_width, 0.0)


## S_top and S_bot in this screen's coordinates.
func s_top() -> float:
	return _layout.position.y + (_safe as Control).position.y


func s_bot() -> float:
	return s_top() + _layout.size.y


# --- Open, close, input ---------------------------------------------------------------------

## Binds the screen to the sync whose model it draws and whose Sign in it uses.
func setup(sync: LeaderboardSync) -> void:
	if _sync == sync:
		return
	if _sync != null:
		if _sync.sign_in_state_changed.is_connected(_refresh):
			_sync.sign_in_state_changed.disconnect(_refresh)
		if _sync.ranking.changed.is_connected(_on_model_changed):
			_sync.ranking.changed.disconnect(_on_model_changed)
	_sync = sync
	_model = sync.ranking if sync != null else null
	if _sync != null:
		_sync.sign_in_state_changed.connect(_refresh)
		_model.changed.connect(_on_model_changed)


func model() -> RankingModel:
	return _model


## Opens on Best score, All time (5.8.2). Starts nothing (the sync decides).
func open() -> void:
	if _sync == null:
		return
	if follow_system_motion:
		reduce_motion = CurrentView.system_reduce_motion()
	_rows_signature = ""
	_podium_played = false
	_bob_time = 0.0
	super.open()
	_backdrop.set_reduce_motion(reduce_motion)
	set_process(true)
	_sync.open_ranking()
	_refresh()
	_focus_start.call_deferred()


## Leaves the screen: a pending request or sign-in goes on and shows nothing. Every tween
## of the screen ends; the rays and the creature stand.
func close() -> void:
	if visible and _sync != null:
		_sync.close_ranking()
	_stop_pulse()
	_kill_fade()
	if _drag != null:
		_drag.stop()
	set_process(false)
	super.close()
	if _backdrop != null:
		_backdrop.stop_motion()


func _process(delta: float) -> void:
	if not visible:
		return
	if _model != null:
		_model.poll()
	if _state_box.visible and not reduce_motion:
		_bob_time += delta
		_picture.position.y = _picture_rest_y + _bob_offset()


## The state creature's bob: +/- 6 px over 3 s, sine; none under Reduce Motion.
func _bob_offset() -> float:
	if reduce_motion:
		return 0.0
	return sin(TAU * _bob_time / RankingTokens.STATE_BOB_S) * RankingTokens.STATE_BOB_PX


## Up and down scroll the list while it has the focus.
func _on_list_input(event: InputEvent) -> void:
	var step: int = UiTokens.RANK_ROW_HEIGHT
	if event.is_action_pressed("ui_down") and _list.scroll_vertical < _max_scroll():
		_list.scroll_vertical += step
		_list.accept_event()
	elif event.is_action_pressed("ui_up") and _list.scroll_vertical > 0:
		_list.scroll_vertical -= step
		_list.accept_event()


func _max_scroll() -> int:
	return maxi(int(_content.size.y - _list.size.y), 0)


func _on_tab_pressed(board: String) -> void:
	if _model != null:
		_model.select_board(board)
		_refresh()


func _on_chip_pressed(window: String) -> void:
	if _model != null:
		_model.select_window(window)
		_refresh()


func _on_try_again_pressed() -> void:
	if _model != null:
		_model.try_again()
		_refresh()


func _on_sign_in_pressed() -> void:
	if _sync != null:
		_sync.sign_in_from_screen()
		_refresh()


func _on_model_changed() -> void:
	if visible:
		_refresh()


## The one-line message toast (4.4) over the screen: "No connection", "Not signed in".
## SOU-266: with Sign in drawn it plays in the band between the panel and Sign in (so it
## covers neither the state's texts nor the button); a new message replaces the one still
## on screen.
func show_message(text: String) -> void:
	_last_message = text
	if is_instance_valid(_toast):
		if _toast.get_parent() != null:
			_toast.get_parent().remove_child(_toast)
		_toast.queue_free()
	_toast = MessageToast.new()
	_toast.setup(text)
	_toast_tween = _toast.play(_toast_layer, reduce_motion, toast_band())


## The empty band between the panel's bottom and Sign in's top, in the toast layer's
## coordinates, from `layout_rects`; empty when Sign in is not drawn (the toast then plays
## at the centre, as before).
func toast_band() -> Rect2:
	if _layout == null or _layout.size.x < 1.0 or _sign_in == null or not _sign_in.visible:
		return Rect2()
	var rects: Dictionary = layout_rects(_layout.size.x, _layout.size.y, false, true)
	var panel: Rect2 = rects["panel"] as Rect2
	var sign_in: Rect2 = rects["sign_in"] as Rect2
	var band: Rect2 = Rect2(panel.position.x, panel.end.y, panel.size.x, sign_in.position.y - panel.end.y)
	if not band.has_area():
		return Rect2()
	return _toast_layer.get_global_transform().affine_inverse() * _layout.get_global_transform() * band


## The toast on screen (null when none) and its tween.
func toast() -> MessageToast:
	return _toast if is_instance_valid(_toast) and not _toast.is_queued_for_deletion() else null


func toast_tween() -> Tween:
	return _toast_tween


func last_message() -> String:
	return _last_message


# --- Drawing the model ------------------------------------------------------------------------

func _refresh() -> void:
	if _model == null or _title == null:
		return
	var state: String = _model.state
	var signed_out: bool = state == RankingModel.STATE_SIGNED_OUT
	var stars: bool = _model.board == LeaderboardService.BOARD_STARS
	_test_chip.visible = debug_build
	_caption.text = String(CAPTIONS.get(_model.board, ""))
	_stale.visible = _model.stale and state == RankingModel.STATE_LIST
	_tabs_row.visible = not signed_out
	_chips_row.visible = not signed_out and _model.shows_windows()
	for board: String in _tabs:
		(_tabs[board] as RankingChoiceButton).set_selected(board == _model.board)
	for window: String in _chips:
		(_chips[window] as RankingChoiceButton).set_selected(window == _model.window)
	_own_slot.visible = not signed_out
	_sign_in.visible = signed_out
	var pending: bool = _sync != null and _sync.sign_in_pending()
	_sign_in.text = SIGNING_IN if pending else SIGN_IN
	_sign_in.disabled = pending
	_sign_in.modulate.a = RankingTokens.SIGN_IN_PENDING_ALPHA if pending else 1.0
	# The panel: the podium and rows, the skeleton or a state's scene.
	var loading: bool = state == RankingModel.STATE_LOADING
	var listing: bool = state == RankingModel.STATE_LIST
	_list.visible = listing
	_skeleton.visible = loading
	_state_box.visible = not listing and not loading
	_own_row.visible = listing or state == RankingModel.STATE_EMPTY
	_own_skeleton.visible = loading
	var failed: bool = state == RankingModel.STATE_OFFLINE or state == RankingModel.STATE_ERROR
	_try_again.visible = failed
	_try_again.disabled = _model.retry_pending()
	if _own_row.visible:
		_own_row.show_own(_model.player, stars)
	if listing:
		_show_rows(stars)
	else:
		_rows_signature = ""
		_clear_rows()
	if not listing and not loading:
		_show_state(state)
	if loading:
		_start_pulse()
	else:
		_stop_pulse()
	_apply_layout()
	_wire_focus()


func _show_state(state: String) -> void:
	var creature: String = String(STATE_CREATURES.get(state, "octopus"))
	# m6-design 7.2 (SOU-258): the picture is in the equipped creature set, its base with its own eyes.
	if picture_textures == null:
		picture_textures = SkinTextures.equipped()
	_picture_base.texture = picture_textures.get_layer(creature, CreatureTextures.LAYER_BASE)
	_picture_eyes.texture = picture_textures.get_layer(creature, CreatureTextures.LAYER_EYES_OPEN)
	var words: String = ""
	var sub: String = ""
	match state:
		RankingModel.STATE_EMPTY:
			words = TEXT_EMPTY
			sub = TEXT_EMPTY_SUB
		RankingModel.STATE_SIGNED_OUT:
			words = TEXT_SIGNED_OUT
			sub = TEXT_SIGNED_OUT_SUB
		RankingModel.STATE_OFFLINE:
			words = TEXT_OFFLINE
		RankingModel.STATE_ERROR:
			words = TEXT_ERROR
	_message.text = words
	_sub.text = sub
	_sub.visible = not sub.is_empty()
	_place_state()


## 7.3, 7.4: with at least 3 rows, ranks 1 to 3 on the podium and the list from rank 4;
## with fewer, every row in the list (ranks 1 and 2 with their medal) and no podium.
func _show_rows(stars: bool) -> void:
	var signature: String = "%s|%s|%s" % [_model.board, _model.window, str(_model.rows)]
	if signature == _rows_signature:
		return
	_rows_signature = signature
	_clear_rows()
	var all_rows: Array[Dictionary] = _model.rows
	var podium_on: bool = all_rows.size() >= RankingTokens.PODIUM_MIN_ROWS
	_podium.visible = podium_on
	var first: int = 0
	if podium_on:
		_podium.show_rows(all_rows.slice(0, RankingTokens.PODIUM_MIN_ROWS), stars)
		first = RankingTokens.PODIUM_MIN_ROWS
	for index: int in range(first, all_rows.size()):
		var view: RankingRow = RankingRow.new()
		view.name = "Row%d" % (_rows.size() + 1)
		_rows_box.add_child(view)
		view.show_row(all_rows[index], stars)
		_rows.append(view)
	_drag.stop()
	_list.scroll_vertical = 0
	_fade_in_rows()


func _clear_rows() -> void:
	_kill_fade()
	for view: RankingRow in _rows:
		_rows_box.remove_child(view)
		view.queue_free()
	_rows.clear()
	if _podium != null:
		_podium.visible = false


## Rows fade in over 0.15 s, the first 8 staggered by 0.03 s, the podium counting as the
## first; Reduce Motion: no stagger (the plain fade stays). The first list with a podium of
## an opening raises the podium instead of fading it (8: once per opening), unless Reduce
## Motion is on.
func _fade_in_rows() -> void:
	_kill_fade()
	var heads: Array[CanvasItem] = []
	if _podium.visible:
		heads.append(_podium)
	for view: RankingRow in _rows:
		heads.append(view)
	if heads.is_empty():
		return
	var rise: bool = _podium.visible and not _podium_played and not reduce_motion
	if _podium.visible:
		_podium_played = true
	if rise:
		_podium.modulate.a = 1.0
		_podium.play_entry()
	if heads.size() == 1 and rise:
		return
	_fade_tween = create_tween().set_parallel(true)
	for index: int in range(heads.size()):
		var item: CanvasItem = heads[index]
		var delay: float = 0.0
		if not reduce_motion and index < UiTokens.RANK_STAGGER_ROWS:
			delay = UiTokens.RANK_STAGGER_S * float(index)
		elif not reduce_motion:
			delay = UiTokens.RANK_STAGGER_S * float(UiTokens.RANK_STAGGER_ROWS)
		if item == _podium and rise:
			continue
		item.modulate.a = 0.0
		_fade_tween.tween_property(item, "modulate:a", 1.0, UiTokens.RANK_FADE_S).set_delay(delay)


func _kill_fade() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null
	for view: RankingRow in _rows:
		view.modulate.a = 1.0
	if _podium != null:
		_podium.stop_motion()
		_podium.modulate.a = 1.0


## The skeleton pulses softly (alpha 0.4 to 0.7 over 1.2 s); still under Reduce Motion.
func _start_pulse() -> void:
	if reduce_motion:
		_stop_pulse()
		_set_skeleton_alpha(UiTokens.RANK_SKELETON_ALPHA_STILL)
		return
	if _pulse_tween != null and _pulse_tween.is_valid():
		return
	_set_skeleton_alpha(UiTokens.RANK_SKELETON_ALPHA_MIN)
	var half: float = UiTokens.RANK_SKELETON_PULSE_S * 0.5
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_method(_set_skeleton_alpha, UiTokens.RANK_SKELETON_ALPHA_MIN, UiTokens.RANK_SKELETON_ALPHA_MAX, half).set_trans(Tween.TRANS_SINE)
	_pulse_tween.tween_method(_set_skeleton_alpha, UiTokens.RANK_SKELETON_ALPHA_MAX, UiTokens.RANK_SKELETON_ALPHA_MIN, half).set_trans(Tween.TRANS_SINE)


func _stop_pulse() -> void:
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	_pulse_tween = null


func _set_skeleton_alpha(alpha: float) -> void:
	_skeleton.modulate.a = alpha
	_own_skeleton.modulate.a = alpha


func pulsing() -> bool:
	return _pulse_tween != null and _pulse_tween.is_valid()


# --- Focus (5.8.10) ------------------------------------------------------------------------------

## Focus starts on the selected board tab (Sign in when signed out).
func _focus_start() -> void:
	if not visible:
		return
	if _sign_in.visible:
		_sign_in.grab_focus()
	elif _model != null and _tabs.has(_model.board):
		(_tabs[_model.board] as Button).grab_focus()


## The order Sign in or Try again (when drawn), chips, tabs, Back; left and right
## move over the tabs and the chips; up from the first row reaches the list.
func _wire_focus() -> void:
	var rows: Array[Array] = []
	if _sign_in.visible:
		rows.append([_sign_in])
	if _own_slot.visible and _try_again.visible:
		rows.append([_try_again])
	if _chips_row.visible:
		rows.append(_chips.values())
	if _tabs_row.visible:
		rows.append(_tabs.values())
	rows.append([_back])
	var chain: Array[Control] = []
	for row: Array in rows:
		for control: Control in row:
			chain.append(control)
	for index: int in range(chain.size()):
		var control: Control = chain[index]
		control.focus_next = control.get_path_to(chain[(index + 1) % chain.size()])
		control.focus_previous = control.get_path_to(chain[(index - 1 + chain.size()) % chain.size()])
	for row_index: int in range(rows.size()):
		var row: Array = rows[row_index]
		for column: int in range(row.size()):
			var control: Control = row[column]
			control.focus_neighbor_left = control.get_path_to(row[column - 1]) if column > 0 else NodePath("")
			control.focus_neighbor_right = control.get_path_to(row[column + 1]) if column < row.size() - 1 else NodePath("")
			var above: Control = (rows[row_index - 1][0] as Control) if row_index > 0 else (_list if _list.visible else null)
			var below: Control = (rows[row_index + 1][0] as Control) if row_index < rows.size() - 1 else null
			control.focus_neighbor_top = control.get_path_to(above) if above != null else NodePath("")
			control.focus_neighbor_bottom = control.get_path_to(below) if below != null else NodePath("")
	if not rows.is_empty():
		_list.focus_neighbor_bottom = _list.get_path_to(rows[0][0] as Control)


# --- For tests and the flow owner ---------------------------------------------------------------

func state() -> String:
	return _model.state if _model != null else ""


func tab_button(board: String) -> RankingChoiceButton:
	return _tabs.get(board) as RankingChoiceButton


func chip_button(window: String) -> RankingChoiceButton:
	return _chips.get(window) as RankingChoiceButton


func back_button() -> Button:
	return _back


func sign_in_button() -> Button:
	return _sign_in


func try_again_button() -> Button:
	return _try_again


## The list rows (under the podium: from rank 4).
func list_rows() -> Array[RankingRow]:
	return _rows


## The podium (drawn only with at least 3 rows).
func podium() -> RankingPodium:
	return _podium


func podium_visible() -> bool:
	return _podium.visible and _podium.is_visible_in_tree()


func own_row() -> RankingRow:
	return _own_row


func own_skeleton() -> RankingRow:
	return _own_skeleton


func own_slot() -> Control:
	return _own_slot


func list_panel() -> PanelContainer:
	return _panel


func list() -> ScrollContainer:
	return _list


func list_drag() -> DragScroll:
	return _drag


func skeleton() -> VBoxContainer:
	return _skeleton


func chips_row() -> HBoxContainer:
	return _chips_row


func tabs_row() -> HBoxContainer:
	return _tabs_row


func title_ribbon() -> TextureRect:
	return _ribbon


func title_label() -> Label:
	return _title


func caption_text() -> String:
	return _caption.text


func caption_label() -> Label:
	return _caption


func caption_line() -> Control:
	return _caption_line


func stale_label() -> Label:
	return _stale


func test_chip() -> BookChip:
	return _test_chip


func state_box() -> Control:
	return _state_box


## The state's scene (`state_scene`) and the creature's base and eyes layers.
func state_scene() -> TextureRect:
	return _scene


func state_picture() -> Control:
	return _picture


func state_creature_texture() -> Texture2D:
	return _picture_base.texture


func state_message() -> String:
	return _message.text


func state_message_label() -> Label:
	return _message


func state_sub_label() -> Label:
	return _sub


func state_sub() -> String:
	return _sub.text if _sub.visible else ""


func toast_layer() -> Control:
	return _toast_layer


func backdrop() -> DeepBackdrop:
	return _backdrop


## Every looping tween of the screen (the rays, the skeleton pulse), for the hidden checks;
## the podium entry and the row fade are one-shot and listed by `motion_tweens`.
func looping_tweens() -> Array[Tween]:
	var tweens: Array[Tween] = _backdrop.looping_tweens()
	if _pulse_tween != null:
		tweens.append(_pulse_tween)
	return tweens


## Every tween of the screen (looping and one-shot).
func motion_tweens() -> Array[Tween]:
	var tweens: Array[Tween] = looping_tweens()
	for tween: Tween in [_fade_tween, _podium.entry_tween()]:
		if tween != null:
			tweens.append(tween)
	return tweens
