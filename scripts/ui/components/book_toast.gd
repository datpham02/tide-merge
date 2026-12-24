class_name BookToast
extends PanelContainer
## The content of the in-game Ocean Book toast (m2-design.md 4.4, 8.2): the new
## creature's small picture, the "NEW" seal and word with its name, and "+N" with
## a coin icon. It fills the HUD's toast slot (370 x 106) and ignores touches;
## `HudScreen.show_book_toast` hands it to the slot, which does the timing.

const NEW_ICON: Texture2D = preload("res://assets/ui/icons/powerups/tag_new.svg")
const COIN_ICON: Texture2D = preload("res://assets/ui/icons/m2/coin_small.svg")
## The width of the slot; the name gets what the picture and the coins leave.
const SLOT_WIDTH: float = 370.0

## The float-up in the middle of the screen (Board 2026-12-06): seconds and pixels
## at 1080 x 1920.
const FADE_IN_S: float = 0.15
const HOLD_S: float = 0.35
const RISE_S: float = 0.7
const RISE_PX: float = 200.0

## Phase 4 10.1 (SOU-264, Board 2026-12-24): on appearance SPARKLES painted stars
## (`ResultKit.SPARKLE_STAR_ART`, alternating GOLD and white) leave the creature picture's
## edge (SPARKLE_START px from its centre) at SPARKLE_ANGLES_DEG and travel SPARKLE_REACH
## px further in SPARKLE_S, twinkling (box SPARKLE_BOX_MIN to _MAX, SPARKLE_TWINKLES
## swings), at full alpha for the first SPARKLE_HOLD of the time, then fading. They are
## drawn in the toast over its plate and behind its row (the picture, "NEW", the name and
## the coins draw over them) and freed at the end, or with the toast.
const SPARKLES: int = 6
const SPARKLE_START: float = UiTokens.BOOK_TOAST_PICTURE * 0.5
const SPARKLE_REACH: float = 90.0
const SPARKLE_S: float = 0.6
const SPARKLE_HOLD: float = 0.6
const SPARKLE_BOX_MIN: float = 28.0
const SPARKLE_BOX_MAX: float = 40.0
const SPARKLE_TWINKLES: float = 1.5
const SPARKLE_TAG: StringName = &"toast_sparkles"
## The six angles (degrees; Godot's: 0 is right, -90 up). None goes right along the row,
## so none crosses "NEW", the seal, the name or the coins (Board 2026-12-24, second
## review: the star at 0 degrees flew between "NEW" and the name).
const SPARKLE_ANGLES_DEG: Array[float] = [-60.0, -100.0, -140.0, 140.0, 100.0, 60.0]

var creature_size: int = 0

var _picture: BookPicture = null
var _row: HBoxContainer = null
var _new_label: Label = null
var _name_label: Label = null
var _coin_label: Label = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", _plate())
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	_row = row
	_picture = BookPicture.new()
	_picture.name = "Picture"
	_picture.custom_minimum_size = Vector2.ONE * float(UiTokens.BOOK_TOAST_PICTURE)
	_picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_picture)
	var middle: VBoxContainer = VBoxContainer.new()
	middle.name = "Middle"
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	middle.add_theme_constant_override("separation", 0)
	row.add_child(middle)
	var new_row: HBoxContainer = HBoxContainer.new()
	new_row.name = "NewRow"
	new_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	new_row.add_theme_constant_override("separation", 6)
	middle.add_child(new_row)
	var seal: TextureRect = TextureRect.new()
	seal.name = "Seal"
	seal.texture = NEW_ICON
	seal.custom_minimum_size = Vector2.ONE * 32.0
	seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	new_row.add_child(seal)
	_new_label = _label("NewLabel", UiTokens.BOOK_TOAST_NEW_FONT, UiTokens.PURPLE_DARK, &"SectionLabel")
	_new_label.text = "NEW"
	new_row.add_child(_new_label)
	_name_label = _label("NameLabel", UiTokens.BOOK_TOAST_NAME_FONT, UiTokens.NAVY, &"")
	_name_label.clip_text = true
	middle.add_child(_name_label)
	var coins: VBoxContainer = VBoxContainer.new()
	coins.name = "Coins"
	coins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coins.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coins.custom_minimum_size = Vector2(float(UiTokens.BOOK_TOAST_COIN_W), 0.0)
	coins.add_theme_constant_override("separation", 0)
	row.add_child(coins)
	var coin: TextureRect = TextureRect.new()
	coin.name = "CoinIcon"
	coin.texture = COIN_ICON
	coin.custom_minimum_size = Vector2.ONE * float(UiTokens.BOOK_TOAST_COIN_ICON)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coins.add_child(coin)
	_coin_label = _label("CoinLabel", UiTokens.BOOK_TOAST_COIN_FONT, UiTokens.NAVY, &"SectionLabel")
	_coin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coins.add_child(_coin_label)


func _plate() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = UiTokens.CREAM
	style.border_color = UiTokens.NAVY
	style.set_border_width_all(UiTokens.BORDER_THIN)
	style.set_corner_radius_all(UiTokens.RADIUS_S)
	style.content_margin_left = float(UiTokens.BOOK_TOAST_PAD)
	style.content_margin_right = float(UiTokens.BOOK_TOAST_PAD)
	style.content_margin_top = float(UiTokens.BOOK_TOAST_PAD) - 4.0
	style.content_margin_bottom = float(UiTokens.BOOK_TOAST_PAD) - 4.0
	return style


func _label(label_name: String, font_size: int, colour: Color, variation: StringName) -> Label:
	var label: Label = Label.new()
	label.name = label_name
	if variation != &"":
		label.theme_type_variation = variation
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


## In the tree the theme's font is known, so the name is fitted again with it.
func _ready() -> void:
	_fit_name()


## Fills the toast: the creature `size`, its name and the unlock `coins`.
func setup(number: int, balance: Balance, textures: CreatureTextures, coins: int) -> void:
	creature_size = number
	_picture.show_creature(number, balance, textures, UiTokens.BOOK_TOAST_RADIUS_PX, false)
	_name_label.text = BookEntries.creature_name(number)
	_coin_label.text = "+%d" % coins
	_fit_name()


## The name stays on one line in what the picture and the coins leave of the slot.
func _fit_name() -> void:
	var font: Font = _name_label.get_theme_font("font")
	var room: float = SLOT_WIDTH - 2.0 * float(UiTokens.BOOK_TOAST_PAD) - float(UiTokens.BOOK_TOAST_PICTURE) \
			- float(UiTokens.BOOK_TOAST_COIN_W) - 2.0 * 8.0 - 8.0
	var fitted: int = UiTokens.BOOK_TOAST_NAME_FONT
	while fitted > UiTokens.BOOK_TOAST_NAME_FONT_MIN and font.get_string_size(_name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > room:
		fitted -= 2
	_name_label.add_theme_font_size_override("font_size", fitted)


## Places the toast at the centre of `layer` (a full-rect, touch-ignoring Control)
## and plays it: 0.15 s fade in, a short hold, then it floats up RISE_PX (scaled
## to the layer's height, 200 px at 1920) while fading out, about 1.2 s in all.
## `reduce_motion`: no rise, a plain fade in the centre, no sparkles. The fade-in is
## the plate's (`self_modulate`) and the row's, so the sparkles between the two are at
## full alpha from their first frame; the fade-out is the whole toast's. Returns the
## tween; the caller frees the toast when it ends.
func play(layer: Control, reduce_motion: bool = false) -> Tween:
	layer.add_child(self)
	var toast_size: Vector2 = get_combined_minimum_size().max(Vector2(SLOT_WIDTH, 106.0))
	size = toast_size
	# A layer just added has no size yet: the screen is the reference then.
	var area: Vector2 = layer.size if layer.size.x > 1.0 and layer.size.y > 1.0 else layer.get_viewport_rect().size
	var scale_y: float = maxf(area.y, 1.0) / 1920.0
	position = ((area - toast_size) * 0.5).floor()
	if not reduce_motion:
		_sparkle()
	self_modulate.a = 0.0
	_row.modulate.a = 0.0
	var start_y: float = position.y
	var tween: Tween = create_tween()
	tween.tween_property(self, "self_modulate:a", 1.0, FADE_IN_S)
	tween.parallel().tween_property(_row, "modulate:a", 1.0, FADE_IN_S)
	tween.tween_interval(HOLD_S)
	if reduce_motion:
		tween.tween_property(self, "modulate:a", 0.0, RISE_S)
	else:
		tween.tween_property(self, "position:y", start_y - RISE_PX * scale_y, RISE_S).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		tween.parallel().tween_property(self, "modulate:a", 0.0, RISE_S).set_ease(Tween.EASE_IN)
	return tween


## The picture's centre in the toast: the plate's left padding plus half the picture,
## and the toast's middle (the picture is centred in its row).
func picture_centre() -> Vector2:
	return Vector2(float(UiTokens.BOOK_TOAST_PAD) + float(UiTokens.BOOK_TOAST_PICTURE) * 0.5, size.y * 0.5)


## 10.1: the 6 sparkles, a child of the toast drawn before its row: over the plate, behind
## the picture and the texts. They follow the picture's centre (the row lays it out after
## this frame) and go with the toast.
func _sparkle() -> void:
	var angles: Array[float] = sparkle_angles()
	var tints: Array[Color] = [UiTokens.GOLD, Color.WHITE]
	var spray: Control = ResultKit.sparkle_spray(self, picture_centre(), angles, SPARKLE_REACH, SPARKLE_S,
			SPARKLE_BOX_MIN, SPARKLE_BOX_MAX, tints, SPARKLE_TWINKLES, SPARKLE_TAG, _picture, SPARKLE_HOLD, SPARKLE_START)
	move_child(spray, 0)


## The sparkles' angles (radians), from SPARKLE_ANGLES_DEG.
static func sparkle_angles() -> Array[float]:
	var out: Array[float] = []
	for value: float in SPARKLE_ANGLES_DEG:
		out.append(deg_to_rad(value))
	return out


## The toast's shown alpha: the plate's fade-in times the whole toast's fade-out.
func shown_alpha() -> float:
	return self_modulate.a * modulate.a


## The row (the picture, "NEW", the name and the coins), drawn over the sparkles.
func row() -> HBoxContainer:
	return _row


func name_text() -> String:
	return _name_label.text


func new_text() -> String:
	return _new_label.text


func coins_text() -> String:
	return _coin_label.text


func picture() -> BookPicture:
	return _picture
