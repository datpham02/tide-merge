class_name RankingScreen
extends UiScreen
## The in-game Ranking screen (m4-design.md 5.8; AC-61 to AC-76). Top to bottom:
## the header (the title and, in a debug build, the gold "Test data" chip), the
## caption line (what the board is; "Not up to date" on a stale list), the list
## panel (the rows, the skeleton or a state's message; the one thing that
## scrolls), the pinned own row slot (or Try again), the window chips (Best
## score only), the board tabs and Back. Signed out: only the panel, Sign in and
## Back. On a taller screen the extra height goes to the panel; everything from
## the own row down stays anchored to the bottom.
##
## It draws the `RankingModel` of the `LeaderboardSync` it is given and forwards
## taps; it never calls the service. It opens over the menu (no game, no clock,
## no log line, no save) and `UiRoot` returns to the menu on `back_pressed`.
## The whole layout is built here from `UiTokens` (no colour, size or font
## literal, AC-73).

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
## The creature of each state picture (existing creature art, no new art).
const STATE_CREATURES: Dictionary = {
	"empty": "octopus",
	"signed_out": "turtle",
	"offline": "crab",
	"error": "puffer",
}
const CREATURE_ART: String = "res://assets/creatures/%s_%s.png"
const SECONDARY_SCENE: PackedScene = preload("res://scenes/ui/components/secondary_button.tscn")
const PRIMARY_SCENE: PackedScene = preload("res://scenes/ui/components/primary_button.tscn")

## Shows the "Test data" chip (a debug build); tests set it.
var debug_build: bool = OS.is_debug_build()
## Reduce Motion (no row stagger, a still skeleton); read from the system on open
## unless `follow_system_motion` is false (tests).
var reduce_motion: bool = false
var follow_system_motion: bool = true

var _sync: LeaderboardSync = null
var _model: RankingModel = null
var _title: Label = null
var _test_chip: PanelContainer = null
var _caption: Label = null
var _stale: Label = null
var _panel: PanelContainer = null
var _list: ScrollContainer = null
var _drag: DragScroll = null
var _rows_box: VBoxContainer = null
var _skeleton: VBoxContainer = null
var _state_box: VBoxContainer = null
var _picture: Control = null
var _picture_base: TextureRect = null
var _picture_eyes: TextureRect = null
var _message: Label = null
var _sub: Label = null
var _own_slot: Control = null
var _own_row: RankingRow = null
var _own_skeleton: RankingRow = null
var _try_again: Button = null
var _chips_row: HBoxContainer = null
var _chips: Dictionary = {}
var _tabs_row: HBoxContainer = null
var _tabs: Dictionary = {}
var _sign_in: Button = null
var _back: Button = null
var _toast_layer: Control = null
var _rows: Array[RankingRow] = []
var _rows_signature: String = ""
var _fade_tween: Tween = null
var _pulse_tween: Tween = null
var _last_message: String = ""


func _ready() -> void:
	edge_top = 0
	edge_bottom = UiTokens.RANK_BOTTOM_GAP
	_safe.add_theme_constant_override("margin_left", UiTokens.RANK_SIDE_MARGIN)
	_safe.add_theme_constant_override("margin_right", UiTokens.RANK_SIDE_MARGIN)
	set_insets(0.0, 0.0)
	_build()
	set_process(false)


# --- Building ---------------------------------------------------------------------------

func _build() -> void:
	var layout: VBoxContainer = VBoxContainer.new()
	layout.name = "Layout"
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_theme_constant_override("separation", 0)
	_safe.add_child(layout)
	_build_header(layout)
	var main: VBoxContainer = VBoxContainer.new()
	main.name = "Main"
	main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", UiTokens.RANK_STACK_GAP)
	layout.add_child(main)
	_build_panel(main)
	_build_own_slot(main)
	_chips_row = _button_row(main, "Chips", UiTokens.RANK_CHIP_GAP)
	for window: String in LeaderboardService.WINDOWS:
		var chip: Button = _choice_button("Chip_%s" % window, String(CHIP_LABELS[window]), UiTokens.RANK_CHIP_WIDTH, UiTokens.RANK_CHIP_FONT)
		chip.pressed.connect(_on_chip_pressed.bind(window))
		_chips_row.add_child(chip)
		_chips[window] = chip
	_tabs_row = _button_row(main, "Tabs", UiTokens.RANK_TAB_GAP)
	for board: String in LeaderboardService.BOARDS:
		var tab: Button = _choice_button("Tab_%s" % board, String(TAB_LABELS[board]), UiTokens.RANK_TAB_WIDTH, UiTokens.RANK_TAB_FONT)
		tab.pressed.connect(_on_tab_pressed.bind(board))
		_tabs_row.add_child(tab)
		_tabs[board] = tab
	_sign_in = PRIMARY_SCENE.instantiate() as Button
	_sign_in.name = "SignInButton"
	_sign_in.text = SIGN_IN
	_sign_in.custom_minimum_size = Vector2(0.0, float(UiTokens.RANK_SIGN_IN_HEIGHT))
	_sign_in.focus_mode = Control.FOCUS_ALL
	_sign_in.pressed.connect(_on_sign_in_pressed)
	main.add_child(_sign_in)
	_back = SECONDARY_SCENE.instantiate() as Button
	_back.name = "BackButton"
	_back.text = BACK
	_back.custom_minimum_size = Vector2(0.0, float(UiTokens.RANK_CONTROL_HEIGHT))
	_back.focus_mode = Control.FOCUS_ALL
	_back.pressed.connect(func() -> void: back_pressed.emit())
	main.add_child(_back)
	_toast_layer = Control.new()
	_toast_layer.name = "ToastLayer"
	_toast_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_layer)
	_toast_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_header(layout: VBoxContainer) -> void:
	var header: HBoxContainer = HBoxContainer.new()
	header.name = "Header"
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.custom_minimum_size = Vector2(0.0, float(UiTokens.RANK_HEADER_HEIGHT))
	header.add_theme_constant_override("separation", UiTokens.SPACE_2)
	layout.add_child(header)
	_title = Label.new()
	_title.name = "Title"
	_title.text = TITLE
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", UiTokens.FONT_TITLE)
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.size_flags_vertical = Control.SIZE_FILL
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_title)
	_test_chip = PanelContainer.new()
	_test_chip.name = "TestChip"
	_test_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_test_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var chip_style: StyleBoxFlat = StyleBoxFlat.new()
	chip_style.bg_color = UiTokens.GOLD
	chip_style.border_color = UiTokens.NAVY
	chip_style.set_border_width_all(UiTokens.BORDER_THIN)
	chip_style.set_corner_radius_all(UiTokens.RADIUS_PILL)
	chip_style.content_margin_left = float(UiTokens.RANK_TEST_CHIP_PAD_X)
	chip_style.content_margin_right = float(UiTokens.RANK_TEST_CHIP_PAD_X)
	chip_style.content_margin_top = float(UiTokens.RANK_TEST_CHIP_PAD_Y)
	chip_style.content_margin_bottom = float(UiTokens.RANK_TEST_CHIP_PAD_Y)
	_test_chip.add_theme_stylebox_override("panel", chip_style)
	var chip_label: Label = Label.new()
	chip_label.name = "Text"
	chip_label.text = TEST_CHIP
	chip_label.add_theme_font_size_override("font_size", UiTokens.FONT_CAPTION)
	chip_label.add_theme_color_override("font_color", UiTokens.NAVY)
	chip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_test_chip.add_child(chip_label)
	header.add_child(_test_chip)
	var caption_line: HBoxContainer = HBoxContainer.new()
	caption_line.name = "CaptionLine"
	caption_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption_line.custom_minimum_size = Vector2(0.0, float(UiTokens.RANK_CAPTION_HEIGHT))
	layout.add_child(caption_line)
	_caption = _caption_label("Caption", HORIZONTAL_ALIGNMENT_LEFT)
	_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption_line.add_child(_caption)
	_stale = _caption_label("Stale", HORIZONTAL_ALIGNMENT_RIGHT)
	_stale.text = STALE
	caption_line.add_child(_stale)
	var gap: Control = Control.new()
	gap.name = "CaptionGap"
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size = Vector2(0.0, float(UiTokens.RANK_CAPTION_GAP))
	layout.add_child(gap)


func _caption_label(label_name: String, align: HorizontalAlignment) -> Label:
	var label: Label = Label.new()
	label.name = label_name
	label.theme_type_variation = &"LightLabel"
	label.add_theme_font_size_override("font_size", UiTokens.FONT_CAPTION)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_FILL
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _build_panel(main: VBoxContainer) -> void:
	_panel = PanelContainer.new()
	_panel.name = "ListPanel"
	_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = UiTokens.CREAM
	style.border_color = UiTokens.NAVY
	style.set_border_width_all(UiTokens.BORDER)
	style.set_corner_radius_all(UiTokens.RADIUS_L)
	style.shadow_color = UiTokens.SHADOW
	style.shadow_offset = Vector2(0.0, float(UiTokens.SHADOW_OFFSET_Y))
	style.shadow_size = UiTokens.SHADOW_SOFT_SIZE
	var pad: float = float(UiTokens.RANK_PANEL_PAD + UiTokens.BORDER)
	style.content_margin_left = pad
	style.content_margin_right = pad
	style.content_margin_top = pad
	style.content_margin_bottom = pad
	_panel.add_theme_stylebox_override("panel", style)
	main.add_child(_panel)
	var body: Control = Control.new()
	body.name = "Body"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.clip_contents = true
	_panel.add_child(body)
	_list = ScrollContainer.new()
	_list.name = "List"
	_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_list.focus_mode = Control.FOCUS_ALL
	_list.gui_input.connect(_on_list_input)
	body.add_child(_list)
	# A finger drag follows 1:1 and glides once per drawn frame (SOU-218).
	_drag = DragScroll.attach(_list)
	_list.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rows_box = VBoxContainer.new()
	_rows_box.name = "Rows"
	_rows_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_box.add_theme_constant_override("separation", 0)
	_list.add_child(_rows_box)
	_skeleton = VBoxContainer.new()
	_skeleton.name = "Skeleton"
	_skeleton.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skeleton.add_theme_constant_override("separation", 0)
	body.add_child(_skeleton)
	_skeleton.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for index: int in range(UiTokens.RANK_SKELETON_ROWS):
		var bar: RankingRow = RankingRow.new()
		bar.name = "Skeleton%d" % index
		_skeleton.add_child(bar)
		bar.show_skeleton()
	_state_box = VBoxContainer.new()
	_state_box.name = "State"
	_state_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_state_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_state_box.add_theme_constant_override("separation", UiTokens.RANK_STATE_GAP)
	body.add_child(_state_box)
	_state_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture = Control.new()
	_picture.name = "Picture"
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.custom_minimum_size = Vector2.ONE * float(UiTokens.RANK_STATE_PICTURE)
	_picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_state_box.add_child(_picture)
	_picture_base = _picture_layer("Base")
	_picture_eyes = _picture_layer("Eyes")
	_message = Label.new()
	_message.name = "Message"
	_message.add_theme_font_size_override("font_size", UiTokens.FONT_BODY)
	_message.add_theme_color_override("font_color", UiTokens.NAVY)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_state_box.add_child(_message)
	_sub = Label.new()
	_sub.name = "Sub"
	_sub.theme_type_variation = &"CaptionLabel"
	_sub.add_theme_font_size_override("font_size", UiTokens.FONT_CAPTION)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_state_box.add_child(_sub)


func _picture_layer(layer_name: String) -> TextureRect:
	var layer: TextureRect = TextureRect.new()
	layer.name = layer_name
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return layer


func _build_own_slot(main: VBoxContainer) -> void:
	_own_slot = Control.new()
	_own_slot.name = "OwnSlot"
	_own_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_own_slot.custom_minimum_size = Vector2(0.0, float(UiTokens.RANK_CONTROL_HEIGHT))
	main.add_child(_own_slot)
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
	_try_again = SECONDARY_SCENE.instantiate() as Button
	_try_again.name = "TryAgainButton"
	_try_again.text = TRY_AGAIN
	_try_again.focus_mode = Control.FOCUS_ALL
	_try_again.pressed.connect(_on_try_again_pressed)
	_own_slot.add_child(_try_again)
	_try_again.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _button_row(main: VBoxContainer, row_name: String, gap: int) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = row_name
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", gap)
	main.add_child(row)
	return row


## A tab or a chip: the selected one is a filled gold plate, the others a glass
## button (the Levels screen tabs, m5 6.3).
func _choice_button(button_name: String, words: String, width: int, font_size: int) -> Button:
	var button: Button = Button.new()
	button.name = button_name
	button.text = words
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(float(width), float(UiTokens.RANK_CONTROL_HEIGHT))
	button.theme_type_variation = &"SecondaryButton"
	button.add_theme_font_size_override("font_size", font_size)
	button.clip_text = false
	return button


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
	super.open()
	set_process(true)
	_sync.open_ranking()
	_refresh()
	_focus_start.call_deferred()


## Leaves the screen: a pending request or sign-in goes on and shows nothing.
func close() -> void:
	if visible and _sync != null:
		_sync.close_ranking()
	_stop_pulse()
	_kill_fade()
	if _drag != null:
		_drag.stop()
	set_process(false)
	super.close()


func _process(_delta: float) -> void:
	if _model != null and visible:
		_model.poll()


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
	return maxi(int(_rows_box.size.y - _list.size.y), 0)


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
func show_message(text: String) -> void:
	_last_message = text
	var toast: MessageToast = MessageToast.new()
	toast.setup(text)
	toast.play(_toast_layer, reduce_motion)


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
		_style_choice(_tabs[board] as Button, board == _model.board)
	for window: String in _chips:
		_style_choice(_chips[window] as Button, window == _model.window)
	_own_slot.visible = not signed_out
	_sign_in.visible = signed_out
	var pending: bool = _sync != null and _sync.sign_in_pending()
	_sign_in.text = SIGNING_IN if pending else SIGN_IN
	_sign_in.disabled = pending
	# The panel: rows, skeleton or a message.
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
	_wire_focus()


func _style_choice(button: Button, selected: bool) -> void:
	button.theme_type_variation = &"PrimaryButton" if selected else &"SecondaryButton"


func _show_state(state: String) -> void:
	var creature: String = String(STATE_CREATURES.get(state, "octopus"))
	_picture_base.texture = load(CREATURE_ART % [creature, "base"]) as Texture2D
	_picture_eyes.texture = load(CREATURE_ART % [creature, "eyes_open"]) as Texture2D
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


func _show_rows(stars: bool) -> void:
	var signature: String = "%s|%s|%s" % [_model.board, _model.window, str(_model.rows)]
	if signature == _rows_signature:
		return
	_rows_signature = signature
	_clear_rows()
	for row: Dictionary in _model.rows:
		var view: RankingRow = RankingRow.new()
		view.name = "Row%d" % (_rows.size() + 1)
		_rows_box.add_child(view)
		view.show_row(row, stars)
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


## Rows fade in over 0.15 s, the first 8 staggered by 0.03 s; Reduce Motion: no
## stagger (the plain fade stays, 5.8.10).
func _fade_in_rows() -> void:
	_kill_fade()
	if _rows.is_empty():
		return
	_fade_tween = create_tween().set_parallel(true)
	for index: int in range(_rows.size()):
		var view: RankingRow = _rows[index]
		view.modulate.a = 0.0
		var delay: float = 0.0
		if not reduce_motion and index < UiTokens.RANK_STAGGER_ROWS:
			delay = UiTokens.RANK_STAGGER_S * float(index)
		elif not reduce_motion:
			delay = UiTokens.RANK_STAGGER_S * float(UiTokens.RANK_STAGGER_ROWS)
		_fade_tween.tween_property(view, "modulate:a", 1.0, UiTokens.RANK_FADE_S).set_delay(delay)


func _kill_fade() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null
	for view: RankingRow in _rows:
		view.modulate.a = 1.0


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


func tab_button(board: String) -> Button:
	return _tabs.get(board) as Button


func chip_button(window: String) -> Button:
	return _chips.get(window) as Button


func back_button() -> Button:
	return _back


func sign_in_button() -> Button:
	return _sign_in


func try_again_button() -> Button:
	return _try_again


func list_rows() -> Array[RankingRow]:
	return _rows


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


func title_label() -> Label:
	return _title


func caption_text() -> String:
	return _caption.text


func caption_label() -> Label:
	return _caption


func stale_label() -> Label:
	return _stale


func test_chip() -> Control:
	return _test_chip


func state_box() -> VBoxContainer:
	return _state_box


func state_message() -> String:
	return _message.text


func state_sub() -> String:
	return _sub.text if _sub.visible else ""


func toast_layer() -> Control:
	return _toast_layer
