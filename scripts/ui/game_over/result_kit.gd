class_name ResultKit
extends RefCounted
## Builders and placement shared by Game Over and the level results
## (phase4-screens.md 1.2, 2, 3; SOU-245). Every element of those modals sits at a
## fixed box measured from the panel's top-left corner (the tables give x from cx and
## y from p; the panel's left is cx - 476), so a box here is a Rect2 in the panel.
## Static art is a TextureRect node; labels are placed again whenever their font size
## changes (a Label is never left at a stale height).

const PLAY_ART: Texture2D = preload("res://assets/ui/art/home/home_play.png")
const PLAY_PRESSED_ART: Texture2D = preload("res://assets/ui/art/home/home_play_pressed.png")
const BACK_ART: Texture2D = preload("res://assets/ui/art/phase2/button_back.png")
const BACK_PRESSED_ART: Texture2D = preload("res://assets/ui/art/phase2/button_back_pressed.png")
const PANEL_ART: Texture2D = preload("res://assets/ui/art/phase2/panel_cream.png")
const SPARKLE_ART: Texture2D = preload("res://assets/ui/art/phase2/sparkle.png")

## The panel fits what it shows (Board, SOU-245 render review, 2026-12-20): the button
## column keeps its place above the panel's bottom (S_bot), the content stacks from the
## top with the rows that are not shown taken out, and the panel's top comes down so the
## content ends this far above the first button; the banner follows the top.
const CONTENT_TO_BUTTONS: float = 32.0
## When the content ends with an ad row, it stays 48 above the first button (1.2).
const AD_TO_BUTTONS: float = 48.0


## The panel (anchored to the bottom, growing up) is `height` tall; its bottom stays.
static func set_panel_height(panel: Control, height: float) -> void:
	panel.offset_top = -height


## `text` with each digit replaced by the widest digit of `font` at `font_size`: no number
## with as many digits is wider (a count-up passes through all of them).
static func widest_digits(text: String, font: Font, font_size: int) -> String:
	var widest: String = "0"
	var widest_px: float = -1.0
	for digit: String in "0123456789":
		var width: float = font.get_string_size(digit, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		if width > widest_px:
			widest_px = width
			widest = digit
	var out: String = ""
	for character: String in text:
		out += widest if character >= "0" and character <= "9" else character
	return out


## The box of a table row: `x_from_cx` is the left edge measured from cx (the panel's
## centre), `y` the top measured from p.
static func box(x_from_cx: float, y: float, width: float, height: float) -> Rect2:
	return Rect2(UiTokens.MODAL_PANEL_WIDTH * 0.5 + x_from_cx, y, width, height)


## A full-width row of the inner column (856 at cx - 428).
static func row(y: float, height: float, width: float = UiTokens.MODAL_INNER) -> Rect2:
	return box(-width * 0.5, y, width, height)


static func place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


## A label in `rect`: its width is the box's, its height the box's or its line's when
## that is taller, centred on the box either way.
static func place_label(label: Label, rect: Rect2) -> void:
	label.size = Vector2(rect.size.x, 0.0)
	var height: float = maxf(rect.size.y, label.get_combined_minimum_size().y)
	label.size = Vector2(rect.size.x, height)
	label.position = Vector2(rect.position.x, rect.get_center().y - height * 0.5)


static func make_label(node_name: String, text: String, font_size: int, colour: Color = UiTokens.NAVY) -> Label:
	var label: Label = Label.new()
	label.name = node_name
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_constant_override("shadow_offset_y", 0)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.0))
	return label


static func make_icon(node_name: String, texture: Texture2D, side: float) -> TextureRect:
	var icon: TextureRect = TextureRect.new()
	icon.name = node_name
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.custom_minimum_size = Vector2.ONE * side
	icon.size = Vector2.ONE * side
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return icon


## An HBox that centres its children as one group in its rect (items 4, 6b, 7 ...).
static func make_group(node_name: String, gap: int) -> HBoxContainer:
	var group: HBoxContainer = HBoxContainer.new()
	group.name = node_name
	group.alignment = BoxContainer.ALIGNMENT_CENTER
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_theme_constant_override("separation", gap)
	return group


## A group's children are placed again (a label inside changed its text or size).
static func refresh_group(group: Container, rect: Rect2) -> void:
	group.size = Vector2(rect.size.x, 0.0)
	var height: float = maxf(rect.size.y, group.get_combined_minimum_size().y)
	group.size = Vector2(rect.size.x, height)
	group.position = Vector2(rect.position.x, rect.get_center().y - height * 0.5)
	group.queue_sort()


## The largest font from `largest` down to `smallest` in `step`s at which `text` fits
## `width` px on one line.
static func fit_font(label: Label, text: String, largest: int, smallest: int, width: float, step: int = 2) -> int:
	var font: Font = label.get_theme_font("font")
	var fitted: int = largest
	while fitted > smallest and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > width:
		fitted -= step
	return maxi(fitted, smallest)


## The cream panel `panel_cream` (nine-patch 60 / 60 / 60 / 72).
static func make_panel_art(node_name: String) -> NinePatchRect:
	var art: NinePatchRect = NinePatchRect.new()
	art.name = node_name
	art.texture = PANEL_ART
	art.patch_margin_left = int(UiTokens.MODAL_PANEL_MARGINS.x)
	art.patch_margin_top = int(UiTokens.MODAL_PANEL_MARGINS.y)
	art.patch_margin_right = int(UiTokens.MODAL_PANEL_MARGINS.z)
	art.patch_margin_bottom = int(UiTokens.MODAL_PANEL_MARGINS.w)
	return art


## The gold primary of a modal (1.2): `home_play`, 856 x 184, label 84, icon 72, one
## centred group. Configured before it enters the tree (`HomeArtButton` reads it then).
static func make_primary(node_name: String, text: String, icon: Texture2D) -> HomeArtButton:
	var button: HomeArtButton = _art_button(node_name, text, icon, UiTokens.MODAL_PRIMARY_FONT, UiTokens.MODAL_PRIMARY_ICON)
	button.normal_art = PLAY_ART
	button.pressed_art = PLAY_PRESSED_ART
	button.art_margins = UiTokens.PLAY_PLATE_MARGINS
	button.content_margins = UiTokens.PLAY_PLATE_CONTENT
	button.pressed_brightness = UiTokens.HOME_PRESSED_PLAY
	button.sink_px = UiTokens.HOME_SINK
	button.custom_minimum_size = Vector2(0.0, UiTokens.BUTTON_HEIGHT_PRIMARY)
	button.set_meta("plate", "home_play")
	return button


## A cream secondary of a modal (1.2): `button_back`, 856 x 136, label 64, icon 56.
static func make_secondary(node_name: String, text: String, icon: Texture2D) -> HomeArtButton:
	var button: HomeArtButton = _art_button(node_name, text, icon, UiTokens.MODAL_SECONDARY_FONT, UiTokens.MODAL_SECONDARY_ICON)
	button.normal_art = BACK_ART
	button.pressed_art = BACK_PRESSED_ART
	button.art_margins = UiTokens.BACK_PLATE_MARGINS
	button.content_margins = UiTokens.BACK_PLATE_CONTENT
	button.pressed_brightness = UiTokens.HOME_PRESSED
	button.sink_px = UiTokens.HOME_SINK
	button.custom_minimum_size = Vector2(0.0, UiTokens.ICON_BUTTON)
	button.set_meta("plate", "button_back")
	return button


static func _art_button(node_name: String, text: String, icon: Texture2D, font_size: int, icon_side: int) -> HomeArtButton:
	var button: HomeArtButton = HomeArtButton.new()
	button.name = node_name
	button.text = text
	button.icon = icon
	button.expand_icon = true
	button.gold_focus = false
	button.centred_group = true
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_constant_override("icon_max_width", icon_side)
	button.add_theme_constant_override("h_separation", UiTokens.MODAL_BUTTON_ICON_GAP)
	button.add_theme_color_override("font_color", UiTokens.NAVY)
	button.add_theme_constant_override("outline_size", 0)
	return button


## The plate a modal button is drawn on: "home_play" (gold) or "button_back" (cream).
static func plate_of(button: Button) -> String:
	return str(button.get_meta("plate", ""))


## The divider (2.1 item 5, 3.1 item 2): a 4 px navy line at 18 %.
static func make_divider(node_name: String) -> ColorRect:
	var line: ColorRect = ColorRect.new()
	line.name = node_name
	line.color = UiTokens.RESULT_DIVIDER_COLOR
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line
