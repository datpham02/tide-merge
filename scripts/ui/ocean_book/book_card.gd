class_name BookCard
extends Button
## One creature on the Ocean Book list (phase2-design.md 5.1; m2-design.md 4.1): a
## 296 x 296 card on its group's plate (`book_card_small` for sizes 1 to 4, `_medium` 5
## to 7, `_big` 8 and 9, `_giant` 10 and 11; `book_card_locked` while locked, whatever
## the group). Inside: the group chip at the top left (tinted in the group's colour,
## shown locked or not, so colour is never the only cue), the creature in its bubble in
## the card's round window (radius 80 / 88 / 92 / 94 by group, Director decision 1), the
## name on the plate row. Unlocked and not yet opened: the `seal_new` seal at the top
## right. Locked: the flat navy silhouette, "???" and `state_lock` at the window's lower
## right. A tap (`pressed`) opens the page; the screen decides. The group is derived from
## the number (`BookEntries.group_of`), never saved.

const PLATES: Array[Texture2D] = [
	preload("res://assets/ui/art/phase2/book_card_small.png"),
	preload("res://assets/ui/art/phase2/book_card_medium.png"),
	preload("res://assets/ui/art/phase2/book_card_big.png"),
	preload("res://assets/ui/art/phase2/book_card_giant.png"),
]
const PLATE_LOCKED: Texture2D = preload("res://assets/ui/art/phase2/book_card_locked.png")
const LOCK_ICON: Texture2D = preload("res://assets/ui/art/phase2/state_lock.png")
const NEW_ICON: Texture2D = preload("res://assets/ui/art/phase2/seal_new.png")

var creature_size: int = 0

var _plate: Texture2D = PLATE_LOCKED
var _chip: BookChip = null
var _picture: BookPicture = null
var _name: Label = null
var _seal: TextureRect = null
var _lock: TextureRect = null
var _unlocked: bool = false


func _init() -> void:
	custom_minimum_size = Vector2.ONE * BookTokens.CARD
	focus_mode = Control.FOCUS_ALL
	# A swipe that starts on a card scrolls the list (SOU-219): the press and the drag
	# go on to the list, and `DragScroll` drops the press when a swipe starts.
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_text = true
	text = ""
	_set_plate(PLATE_LOCKED)
	add_theme_stylebox_override("focus", _focus_style())
	var radius: float = BookTokens.WINDOW_RADIUS
	_picture = BookPicture.new()
	_picture.name = "Picture"
	_picture.position = BookTokens.WINDOW_CENTRE - Vector2.ONE * radius
	_picture.size = Vector2.ONE * radius * 2.0
	add_child(_picture)
	_name = Label.new()
	_name.name = "Name"
	_name.theme_type_variation = &"CaptionLabel"
	_name.add_theme_color_override("font_color", UiTokens.NAVY)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_name)
	_chip = BookChip.new()
	_chip.name = "GroupChip"
	_chip.position = BookTokens.CHIP_POS
	_chip.use_title_weight()
	add_child(_chip)
	_lock = _icon("Lock", LOCK_ICON, BookTokens.LOCK)
	_lock.position = BookTokens.LOCK_CENTRE - Vector2.ONE * BookTokens.LOCK * 0.5
	_seal = _icon("NewSeal", NEW_ICON, BookTokens.SEAL)
	_seal.position = Vector2(BookTokens.CARD - BookTokens.SEAL_INSET - BookTokens.SEAL, BookTokens.SEAL_INSET)
	_seal.visible = false
	_lock.visible = false


func _icon(icon_name: String, texture: Texture2D, side: float) -> TextureRect:
	var icon: TextureRect = TextureRect.new()
	icon.name = icon_name
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size = Vector2.ONE * side
	add_child(icon)
	return icon


## The plate of the card: every style of the button draws it (a fixed 296 x 296
## picture); the pressed one a little darker.
func _set_plate(texture: Texture2D) -> void:
	_plate = texture
	for style_name: String in ["normal", "hover", "disabled"]:
		add_theme_stylebox_override(style_name, _plate_style(texture, 1.0))
	for style_name: String in ["pressed", "hover_pressed"]:
		add_theme_stylebox_override(style_name, _plate_style(texture, BookTokens.CARD_PRESSED_BRIGHTNESS))


func _plate_style(texture: Texture2D, brightness: float) -> StyleBoxTexture:
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = texture
	style.modulate_color = Color(brightness, brightness, brightness, 1.0)
	return style


## The gold ring of the keyboard or d-pad focus (unchanged).
func _focus_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	style.draw_center = false
	style.border_color = UiTokens.GOLD
	style.set_border_width_all(UiTokens.BORDER + 4)
	style.set_corner_radius_all(UiTokens.RADIUS_M)
	style.anti_aliasing = true
	return style


## Shows entry `number`: its group's plate (the locked plate while locked), the group
## chip, the picture (a silhouette while locked) at the group's radius, its name or
## "???", the "new" seal while it is unlocked and not yet opened, the lock while locked.
func show_entry(number: int, unlocked: bool, is_new: bool, balance: Balance, textures: CreatureTextures) -> void:
	creature_size = number
	_unlocked = unlocked
	var group: int = BookEntries.group_of(number)
	_set_plate(PLATES[group] if unlocked and group >= 0 else PLATE_LOCKED)
	_picture.show_creature(number, balance, textures, picture_radius(number), not unlocked)
	_name.text = BookEntries.shown_name(number, unlocked)
	_fit_name()
	_show_chip(number, unlocked)
	_seal.visible = unlocked and is_new
	_lock.visible = not unlocked
	tooltip_text = ""


## The picture radius of entry `number` (its group's, Director decision 1).
static func picture_radius(number: int) -> float:
	var group: int = BookEntries.group_of(number)
	return BookTokens.PICTURE_RADII[group] if group >= 0 else BookTokens.WINDOW_RADIUS


## The group chip: the group's name, white in the titles' bold weight with a navy
## outline, on the chip tinted in the group's colour (muted while locked). As wide as
## the word plus CHIP_PAD each side, at most CHIP_MAX_WIDTH.
func _show_chip(number: int, unlocked: bool) -> void:
	var word: String = BookEntries.group_name(number)
	var group: int = BookEntries.group_of(number)
	var tint: Color = BookTokens.GROUP_COLOURS[group] if unlocked and group >= 0 else BookTokens.LOCKED_CHIP_COLOUR
	var width: float = clampf(_chip.word_width(word, BookTokens.CHIP_FONT, BookTokens.CHIP_OUTLINE) + BookTokens.CHIP_PAD * 2.0,
			BookTokens.CHIP_MIN_WIDTH, BookTokens.CHIP_MAX_WIDTH)
	_chip.show_word(word, Vector2(width, BookTokens.CHIP_HEIGHT), tint, UiTokens.WHITE, BookTokens.CHIP_OUTLINE,
			BookTokens.CHIP_FONT, BookTokens.CHIP_FONT_MIN)
	_chip.position = BookTokens.CHIP_POS


## The chip's bold font comes from the theme: once the card has it (or it changed), the
## chip is sized and its word placed again.
func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and creature_size > 0 and _chip != null:
		_show_chip(creature_size, _unlocked)


## Only the seal changes (the page was opened).
func set_new(is_new: bool) -> void:
	_seal.visible = _unlocked and is_new


## The name fits one line of the plate row: the font shrinks for a long one; the label
## is placed again (centred on the row) after its size changed.
func _fit_name() -> void:
	var row: Rect2 = BookTokens.PLATE_ROW
	var font: Font = _name.get_theme_font("font")
	var room: float = row.size.x - BookTokens.NAME_PAD * 2.0
	var fitted: int = BookTokens.NAME_FONT
	while fitted > BookTokens.NAME_FONT_MIN and font.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > room:
		fitted -= 2
	_name.add_theme_font_size_override("font_size", fitted)
	_name.reset_size()
	var words: Vector2 = _name.get_combined_minimum_size()
	_name.size = Vector2(row.size.x, words.y)
	_name.position = Vector2(row.position.x, row.get_center().y - words.y * 0.5)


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


## The plate drawn now (one of `PLATES`, or `PLATE_LOCKED`).
func plate() -> Texture2D:
	return _plate


func chip() -> BookChip:
	return _chip


func chip_text() -> String:
	return _chip.word()


func name_label() -> Label:
	return _name


func lock_icon() -> TextureRect:
	return _lock
