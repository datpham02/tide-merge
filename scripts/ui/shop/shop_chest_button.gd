class_name ShopChestButton
extends WatchButton
## The Watch button of the Shop's daily chest strip (Board on SOU-238; phase3-design.md
## 6.3; m4-design.md 6.3 and 6.7). Only its look differs from `WatchButton`; every rule
## (the arm delay, no button without an ad, dimmed while an ad runs, the caps) is the
## parent's and does not change. The Watch buttons of Game Over and the level screens
## keep the parent's look.
##
## - **One clear gold button** in Home's style, sitting straight on the strip's cream
##   plate (no second plate): Home's `home_play` nine-patch with its own lower lip,
##   the play icon, "+40" and the coin, navy, centred on the gold face. The parent's
##   glass plate, ad icon and words are not drawn (every stylebox is empty and its own
##   text colours are transparent); `text` stays "Watch: +40 coins" for focus, tests
##   and screen readers.
## - **During the arm delay** the whole button, plate and words alike, is at
##   `ShopTokens.WATCH_UNARMED_ALPHA` (0.6): it keeps its shape and colours and the
##   words stay navy on gold. When it arms it brightens (the parent's tween) and a short
##   shine crosses the gold face (not under Reduce Motion).
## - Armed but not usable (an ad running, the ad gone) it is dimmed at the parent's
##   `DIM_ALPHA`, as before.

const PLAY_ART: Texture2D = preload("res://assets/ui/art/home/home_play.png")
const PLAY_PRESSED_ART: Texture2D = preload("res://assets/ui/art/home/home_play_pressed.png")
const PLAY_ICON: Texture2D = preload("res://assets/icons/play.svg")
const COIN_ICON: Texture2D = preload("res://assets/ui/icons/m2/coin_small.svg")
const STYLE_NAMES: Array[String] = ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]
const OWN_TEXT_COLOURS: Array[String] = [
	"font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color",
	"font_focus_color", "font_disabled_color", "font_outline_color",
]

## The shine runs only when this is false (the Shop sets it from Reduce Motion).
var reduce_motion: bool = true

var _plate: NinePatchRect = null
var _row: HBoxContainer = null
var _play_art: TextureRect = null
var _amount: Label = null
var _coin_art: TextureRect = null
var _shine: TextureRect = null
var _shine_tween: Tween = null
var _shone: bool = false
var _held: bool = false


func _ready() -> void:
	_build()
	super()
	# After the parent's `_apply_placement` (which narrows the glass plate): no plate of
	# its own but the gold one, no icon, no words of its own.
	var empty: StyleBoxEmpty = StyleBoxEmpty.new()
	for style_name: String in STYLE_NAMES:
		add_theme_stylebox_override(style_name, empty)
	for colour: String in OWN_TEXT_COLOURS:
		add_theme_color_override(colour, Color(0.0, 0.0, 0.0, 0.0))
	icon = null
	_amount.text = amount_text(_balance)
	button_down.connect(_show_held.bind(true))
	button_up.connect(_show_held.bind(false))
	resized.connect(_place)
	_show_plate()
	_place()


## The labels' font comes from the theme once in the tree: place them again then.
func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and _amount != null:
		_place()


func _build() -> void:
	_plate = NinePatchRect.new()
	_plate.name = "Plate"
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The shine is a child of the plate and drawn only where the gold is.
	_plate.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	add_child(_plate)
	_shine = TextureRect.new()
	_shine.name = "Shine"
	_shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shine.texture = _shine_texture()
	_shine.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shine.stretch_mode = TextureRect.STRETCH_SCALE
	_shine.visible = false
	_plate.add_child(_shine)
	_row = HBoxContainer.new()
	_row.name = "Row"
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", ShopTokens.WATCH_ICON_GAP)
	add_child(_row)
	_play_art = _icon("PlayIcon", PLAY_ICON, ShopTokens.WATCH_PLAY_ICON)
	_row.add_child(_play_art)
	_amount = Label.new()
	_amount.name = "Amount"
	_amount.theme_type_variation = &"SectionLabel"
	_amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_amount.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_amount.add_theme_font_size_override("font_size", ShopTokens.WATCH_AMOUNT_FONT)
	_amount.add_theme_color_override("font_color", UiTokens.NAVY)
	_row.add_child(_amount)
	_coin_art = _icon("CoinIcon", COIN_ICON, ShopTokens.WATCH_COIN_ICON)
	_row.add_child(_coin_art)


func _icon(icon_name: String, texture: Texture2D, side: float) -> TextureRect:
	var art: TextureRect = TextureRect.new()
	art.name = icon_name
	art.texture = texture
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = Vector2.ONE * side
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return art


## A soft white band, clear at both sides.
static func _shine_texture() -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, ShopTokens.WATCH_SHINE_ALPHA), Color(1.0, 1.0, 1.0, 0.0)])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 64
	texture.height = 4
	return texture


## "+40": the chest's coins from the data.
static func amount_text(tunables: Balance) -> String:
	return "+%d" % tunables.get_int("chest_coins")


# --- The parent's life cycle, then the look ---------------------------------------------------

func begin() -> void:
	_stop_shine()
	_shone = false
	_held = false
	super()
	_show_state()


func end() -> void:
	super()
	_stop_shine()
	_held = false
	_show_plate()


func _process(delta: float) -> void:
	super(delta)
	_show_state()


## The parent dims the whole button at `DIM_ALPHA` while it is not armed; here it is
## at `WATCH_UNARMED_ALPHA` instead. On the frame it arms the parent's brighten tween
## starts from there, and the shine runs once.
func _show_state() -> void:
	if not is_drawn():
		return
	if not is_armed():
		modulate.a = ShopTokens.WATCH_UNARMED_ALPHA
	elif not _shone:
		_shone = true
		if not reduce_motion:
			_start_shine()


func _start_shine() -> void:
	_stop_shine()
	var height: float = ShopTokens.PLAY_FILE_HEIGHT
	var band: float = ShopTokens.WATCH_SHINE_WIDTH
	_shine.size = Vector2(band, height * 1.6)
	_shine.pivot_offset = _shine.size * 0.5
	_shine.rotation = ShopTokens.WATCH_SHINE_TILT
	_shine.position = Vector2(-band * 2.0, -height * 0.3)
	_shine.visible = true
	_shine_tween = create_tween()
	_shine_tween.tween_property(_shine, "position:x", _plate.size.x + band, ShopTokens.WATCH_SHINE_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_shine_tween.tween_callback(func() -> void: _shine.visible = false)


func _stop_shine() -> void:
	if _shine_tween != null and _shine_tween.is_valid():
		_shine_tween.kill()
	_shine_tween = null
	if _shine != null:
		_shine.visible = false


func _show_held(on: bool) -> void:
	_held = on and not disabled
	_show_plate()


func _show_plate() -> void:
	if _plate == null:
		return
	_plate.texture = PLAY_PRESSED_ART if _held else PLAY_ART
	var margins: Vector4 = ShopTokens.PLAY_MARGINS
	_plate.patch_margin_left = int(margins.x)
	_plate.patch_margin_top = int(margins.y)
	_plate.patch_margin_right = int(margins.z)
	_plate.patch_margin_bottom = int(margins.w)
	var brightness: float = ShopTokens.PRESSED_BRIGHTNESS if _held else 1.0
	_plate.self_modulate = Color(brightness, brightness, brightness, 1.0)


## The gold plate fills the button (its caps are taller than 136, so it is drawn at the
## file's height and scaled, as the Buy button's); the row is centred on the gold face,
## above the lip.
func _place() -> void:
	if _plate == null:
		return
	var height: float = size.y if size.y > 0.0 else ShopTokens.WATCH_SIZE.y
	var width: float = size.x if size.x > 0.0 else ShopTokens.WATCH_SIZE.x
	var factor: float = height / ShopTokens.PLAY_FILE_HEIGHT
	_plate.scale = Vector2.ONE * factor
	_plate.position = Vector2.ZERO
	_plate.size = Vector2(width / factor, ShopTokens.PLAY_FILE_HEIGHT)
	_amount.reset_size()
	_row.reset_size()
	var row_size: Vector2 = _row.get_combined_minimum_size()
	_row.size = row_size
	var centre_y: float = ShopTokens.WATCH_FACE_CENTRE_Y * height / ShopTokens.WATCH_SIZE.y
	_row.position = Vector2((width - row_size.x) * 0.5, centre_y - row_size.y * 0.5)


# --- Queries (tests, QA) -------------------------------------------------------

## The gold plate (the only plate the button draws).
func plate() -> NinePatchRect:
	return _plate


func amount_label() -> Label:
	return _amount


func play_icon() -> TextureRect:
	return _play_art


func coin_icon() -> TextureRect:
	return _coin_art


func row() -> HBoxContainer:
	return _row


func is_shining() -> bool:
	return _shine_tween != null and _shine_tween.is_valid()


## The shine's tween (null when none runs), for the hidden-screen checks.
func shine_tween() -> Tween:
	return _shine_tween if is_shining() else null
