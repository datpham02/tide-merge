class_name RankingChoiceButton
extends Button
## A window chip (304 x 136) or a board tab (468 x 136) of the Ranking screen
## (phase3-design.md 7.5): the selected one on the raised gold `tab_plate_on`, the others
## on the light blue `tab_plate`; the label is navy with no outline on both (Board, SOU-237:
## white on the light blue plate was hard to read; navy keeps at least 4.5 : 1 on both
## faces). The state is told by the plate (gold and raised, or blue). The label sits on
## the plate's face (centre y 60 on blue, 56 on gold). The theme's focus ring and the
## 0.95 press scale (`UiMotion.wire_buttons`) stay; a press keeps the state's plate.

const PLATE: Texture2D = preload("res://assets/ui/art/phase2/tab_plate.png")
const PLATE_ON: Texture2D = preload("res://assets/ui/art/phase2/tab_plate_on.png")
const FONT_STATES: Array[String] = ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]
const PLATE_STATES: Array[String] = ["normal", "hover", "pressed", "hover_pressed", "disabled"]

var _selected: bool = false
var _plate_off: StyleBoxTexture = null
var _plate_on: StyleBoxTexture = null


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	clip_text = false
	_plate_off = _style(PLATE, RankingTokens.CHOICE_TEXT_Y)
	_plate_on = _style(PLATE_ON, RankingTokens.CHOICE_TEXT_Y_ON)
	add_theme_color_override("font_outline_color", UiTokens.NAVY)
	_apply()


## `words` on a button `width` x 136 at `font_size`.
func setup(words: String, width: float, font_size: int) -> void:
	text = words
	custom_minimum_size = Vector2(width, RankingTokens.CONTROL_HEIGHT)
	add_theme_font_size_override("font_size", font_size)


func set_selected(on: bool) -> void:
	if on == _selected:
		return
	_selected = on
	_apply()


func is_selected() -> bool:
	return _selected


## The plate's picture: `tab_plate_on` when selected, else `tab_plate`.
func plate_texture() -> Texture2D:
	return PLATE_ON if _selected else PLATE


## The label's colour in this state (navy on both plates).
func label_colour() -> Color:
	return get_theme_color("font_color")


## The label's outline in this state (none on either plate).
func label_outline() -> int:
	return get_theme_constant("outline_size")


func _apply() -> void:
	var plate: StyleBoxTexture = _plate_on if _selected else _plate_off
	for state: String in PLATE_STATES:
		add_theme_stylebox_override(state, plate)
	var colour: Color = RankingTokens.CHOICE_TEXT_ON if _selected else RankingTokens.CHOICE_TEXT_OFF
	for state: String in FONT_STATES:
		add_theme_color_override(state, colour)
	add_theme_constant_override("outline_size", 0)


## A nine-patch plate whose content area is centred on `text_y` of the 136 px button.
func _style(art: Texture2D, text_y: float) -> StyleBoxTexture:
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = art
	style.texture_margin_left = RankingTokens.CHOICE_MARGINS.x
	style.texture_margin_top = RankingTokens.CHOICE_MARGINS.y
	style.texture_margin_right = RankingTokens.CHOICE_MARGINS.z
	style.texture_margin_bottom = RankingTokens.CHOICE_MARGINS.w
	style.content_margin_left = RankingTokens.CHOICE_SIDE
	style.content_margin_right = RankingTokens.CHOICE_SIDE
	style.content_margin_top = 0.0
	style.content_margin_bottom = maxf(RankingTokens.CONTROL_HEIGHT - text_y * 2.0, 0.0)
	return style
