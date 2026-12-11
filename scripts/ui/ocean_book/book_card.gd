class_name BookCard
extends Button
## One creature on the Ocean Book list (m2-design.md 4.1, 8.4): a 296 x 296 card
## with the creature in its bubble and its name under it. Unlocked: the full art
## and the name, plus the "new" seal in the top right corner while the entry has
## not been opened. Locked: the flat navy silhouette in the bubble, "???" and a
## lock on a light plate. A tap (`pressed`) opens the page; the screen decides.

const LOCK_ICON: Texture2D = preload("res://assets/ui/icons/m2/lock.svg")
const NEW_ICON: Texture2D = preload("res://assets/ui/icons/powerups/tag_new.svg")

var creature_size: int = 0

var _picture: BookPicture = null
var _name: Label = null
var _seal: TextureRect = null
var _lock: PanelContainer = null
var _unlocked: bool = false


func _init() -> void:
	custom_minimum_size = Vector2.ONE * float(UiTokens.BOOK_CARD)
	focus_mode = Control.FOCUS_ALL
	# A swipe that starts on a card scrolls the list (SOU-219): the press and the drag
	# go on to the list, and `DragScroll` drops the press when a swipe starts.
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_text = true
	text = ""
	_set_styles()
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "Column"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	column.add_theme_constant_override("separation", 0)
	add_child(column)
	_picture = BookPicture.new()
	_picture.name = "Picture"
	_picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_picture.custom_minimum_size = Vector2(0.0, UiTokens.BOOK_CARD_RADIUS_PX * 2.0 + 8.0)
	column.add_child(_picture)
	_name = Label.new()
	_name.name = "Name"
	_name.theme_type_variation = &"CaptionLabel"
	_name.add_theme_color_override("font_color", UiTokens.NAVY)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name.custom_minimum_size = Vector2(0.0, 64.0)
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_name)
	_lock = _make_lock_plate()
	add_child(_lock)
	_seal = TextureRect.new()
	_seal.name = "NewSeal"
	_seal.texture = NEW_ICON
	_seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seal.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_seal.offset_left = -float(UiTokens.BOOK_SEAL) - 6.0
	_seal.offset_right = -6.0
	_seal.offset_top = 6.0
	_seal.offset_bottom = float(UiTokens.BOOK_SEAL) + 6.0
	add_child(_seal)
	_seal.visible = false
	_lock.visible = false


## A light round plate with the navy padlock on it, at the bubble's lower right.
func _make_lock_plate() -> PanelContainer:
	var plate: PanelContainer = PanelContainer.new()
	plate.name = "LockPlate"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = UiTokens.SKY_LIGHT
	style.set_corner_radius_all(UiTokens.RADIUS_PILL)
	style.set_border_width_all(UiTokens.BORDER_THIN)
	style.border_color = UiTokens.NAVY
	plate.add_theme_stylebox_override("panel", style)
	plate.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	var plate_size: float = float(UiTokens.BOOK_LOCK_PLATE)
	plate.offset_left = -plate_size - 20.0
	plate.offset_right = -20.0
	plate.offset_top = UiTokens.BOOK_CARD_RADIUS_PX * 2.0 - plate_size + 14.0
	plate.offset_bottom = plate.offset_top + plate_size
	var icon: TextureRect = TextureRect.new()
	icon.name = "Lock"
	icon.texture = LOCK_ICON
	icon.custom_minimum_size = Vector2.ONE * float(UiTokens.BOOK_LOCK_ICON)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(icon)
	return plate


## Cream card, navy border, the same corners as the other cards; a gold border
## shows the keyboard or d-pad focus.
func _set_styles() -> void:
	add_theme_stylebox_override("normal", _style(UiTokens.CREAM, UiTokens.NAVY))
	add_theme_stylebox_override("hover", _style(UiTokens.CREAM, UiTokens.NAVY))
	add_theme_stylebox_override("pressed", _style(UiTokens.CREAM_SHADE, UiTokens.NAVY))
	add_theme_stylebox_override("focus", _focus_style())
	add_theme_stylebox_override("disabled", _style(UiTokens.CREAM, UiTokens.NAVY))


func _style(fill: Color, border: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(UiTokens.BORDER)
	style.set_corner_radius_all(UiTokens.RADIUS_M)
	style.shadow_color = UiTokens.SHADOW
	style.shadow_offset = Vector2(0.0, float(UiTokens.SHADOW_OFFSET_Y))
	style.shadow_size = 4
	return style


func _focus_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	style.border_color = UiTokens.GOLD
	style.set_border_width_all(UiTokens.BORDER + 4)
	style.set_corner_radius_all(UiTokens.RADIUS_M)
	return style


## Shows entry `size`: the picture (a silhouette while locked), its name or "???",
## the "new" seal while it is unlocked and not yet opened, the lock while locked.
func show_entry(number: int, unlocked: bool, is_new: bool, balance: Balance, textures: CreatureTextures) -> void:
	creature_size = number
	_unlocked = unlocked
	_picture.show_creature(number, balance, textures, UiTokens.BOOK_CARD_RADIUS_PX, not unlocked)
	_name.text = BookEntries.shown_name(number, unlocked)
	_fit_name()
	_seal.visible = unlocked and is_new
	_lock.visible = not unlocked
	tooltip_text = ""


## Only the dot changes (the page was opened).
func set_new(is_new: bool) -> void:
	_seal.visible = _unlocked and is_new


## The name fits one line of the card: the font shrinks for a long one.
func _fit_name() -> void:
	var font: Font = _name.get_theme_font("font")
	var room: float = float(UiTokens.BOOK_CARD) - 28.0
	var fitted: int = UiTokens.BOOK_CARD_NAME_FONT
	while fitted > UiTokens.BOOK_CARD_NAME_FONT_MIN and font.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > room:
		fitted -= 2
	_name.add_theme_font_size_override("font_size", fitted)


func is_unlocked() -> bool:
	return _unlocked


func name_text() -> String:
	return _name.text


func new_visible() -> bool:
	return _seal.visible


func lock_visible() -> bool:
	return _lock.visible


func picture() -> BookPicture:
	return _picture


func seal_rect() -> Rect2:
	return _seal.get_global_rect()


func lock_rect() -> Rect2:
	return _lock.get_global_rect()
