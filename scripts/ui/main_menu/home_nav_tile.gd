class_name HomeNavTile
extends HomeArtButton
## One tile of the Home row of five (home-design.md 6.4): the `home_nav_tile` plate at
## 168 x 176, an 80 px icon above a short label on the plate's cream strip. The label
## is a child so it sits exactly on the strip; the button's own `text` keeps the same
## word (screen readers, tests, `buttons()`) and is not drawn.

const NORMAL: Texture2D = preload("res://assets/ui/art/home/home_nav_tile.png")
const PRESSED: Texture2D = preload("res://assets/ui/art/home/home_nav_tile_pressed.png")
## art_src/home/README.md: the 200 x 216 file, nine-patch 48 / 48 / 48 / 92, the cream
## strip at x 20..180, y 134..182 and the icon area from y 18.
const FILE_SIZE: Vector2 = Vector2(200.0, 216.0)
const MARGINS: Vector4 = Vector4(48.0, 48.0, 48.0, 92.0)
const STRIP: Rect2 = Rect2(20.0, 134.0, 160.0, 48.0)
const ICON_TOP: float = 12.0
## Air kept between the label and each end of the strip ("Settings" never touches them).
const LABEL_PAD: float = 8.0

@export var tile_icon: Texture2D

var _icon_rect: TextureRect = null
var _label: Label = null


func _ready() -> void:
	normal_art = NORMAL
	pressed_art = PRESSED
	art_margins = MARGINS
	sink_px = UiTokens.HOME_SINK
	super()
	clip_text = true
	custom_minimum_size = UiTokens.MENU_ROW5_BUTTON
	hide_own_text()
	_icon_rect = TextureRect.new()
	_icon_rect.name = "Icon"
	_icon_rect.texture = tile_icon
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon_rect)
	_label = Label.new()
	_label.name = "Label"
	_label.text = text
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.theme_type_variation = &"SectionLabel"
	_label.add_theme_color_override("font_color", UiTokens.NAVY)
	_label.add_theme_constant_override("outline_size", 0)
	add_child(_label)
	# Badges stay above the label.
	move_child(_label, 0)
	move_child(_icon_rect, 0)
	sink_with_plate(_icon_rect)
	sink_with_plate(_label)
	resized.connect(_place)
	# A new font size reaches the label's minimum size a moment later (deferred): place
	# it again then, or the size the larger font forced would stay.
	_label.minimum_size_changed.connect(_place)
	_place()


## The label shown on the strip (the same word as `text`).
func label() -> Label:
	return _label


func icon_rect() -> TextureRect:
	return _icon_rect


## The cream strip in the tile's coordinates at its current size.
func strip_rect() -> Rect2:
	var stretch_x: float = (size.x - MARGINS.x - MARGINS.z) / (FILE_SIZE.x - MARGINS.x - MARGINS.z)
	var left: float = STRIP.position.x
	var right: float = size.x - (FILE_SIZE.x - STRIP.end.x)
	if stretch_x <= 0.0:
		right = left
	var bottom_band: float = size.y - MARGINS.w
	var top: float = bottom_band + (STRIP.position.y - (FILE_SIZE.y - MARGINS.w))
	return Rect2(left, top, right - left, STRIP.size.y)


## Width the label may use: the strip less LABEL_PAD at each end.
func label_room() -> float:
	return strip_rect().size.x - 2.0 * LABEL_PAD


## Width of `word` at `font_size` in the label's font.
func label_width(font_size: int) -> float:
	var font: Font = _label.get_theme_font("font")
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x


## One size for the whole row (6.1): the button and its label take it. The label is
## placed again (now and when its minimum size follows the font): its size was set
## while it still had the theme's larger font, and a Control never gets smaller than its
## minimum size.
func set_label_size(font_size: int) -> void:
	add_theme_font_size_override("font_size", font_size)
	_label.add_theme_font_size_override("font_size", font_size)
	_place()


func _place() -> void:
	var side: float = float(UiTokens.HOME_TILE_ICON)
	var shift: float = float(sink_px) if _sunk else 0.0
	_icon_rect.position = Vector2((size.x - side) * 0.5, ICON_TOP + shift)
	_icon_rect.size = Vector2(side, side)
	var strip: Rect2 = strip_rect()
	# Reset first so a size the old font forced is dropped; if the text were still wider
	# than the strip its minimum size would win, and the label stays centred on the strip.
	_label.size = Vector2.ZERO
	_label.size = strip.size
	_label.position = strip.get_center() - _label.size * 0.5 + Vector2(0.0, shift)
