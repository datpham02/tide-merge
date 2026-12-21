class_name LevelStars
extends HBoxContainer
## The three star slots of a level (m3-design.md 2.4, 7.2, 7.3): Clear, No power-ups
## and Calm water. A slot shows `star_gold` when the level's stars mask has the bit and
## `star_socket` when not; the No power-ups and Calm water slots carry their condition
## glyph at the socket's lower right, so a slot reads without colour. Display only: it
## takes no touch. The map puts it under a cleared node (44 px sockets, glyphs 18), the
## start card shows it large (96, glyphs 40; 80 and 32 in the two-line chips case) with a
## caption under each.
##
## Phase 4 (phase4-screens.md 7.2, 7.4; SOU-249): the art of Level clear (`star_socket`,
## `star_gold`, `star_glyph_*`), the twelve `star_*_{48,96}.svg` files retired. Board
## (SOU-249): the captions never touch: each slot is a column (`column` px wide, 0 for the
## socket's own width) and the captions are centred in their columns.

const SOCKET_ART: Texture2D = preload("res://assets/ui/art/phase4/star_socket.png")
const GOLD_ART: Texture2D = preload("res://assets/ui/art/phase4/star_gold.png")
## The condition glyph of each slot (Clear has none).
const GLYPHS: Array[Texture2D] = [
	null,
	preload("res://assets/ui/art/phase4/star_glyph_no_powerups.png"),
	preload("res://assets/ui/art/phase4/star_glyph_calm.png"),
]
## The bit of each slot in `ProgressStore.stars_mask`.
const BITS: Array[int] = [ProgressStore.STAR_CLEAR, ProgressStore.STAR_NO_POWER_UPS, ProgressStore.STAR_CALM_WATER]
const CAPTIONS: Array[String] = ["Clear", "No power-ups", "Calm water"]

var slot_px: int = UiTokens.LEVEL_NODE_STAR
var glyph_px: int = UiTokens.LEVEL_NODE_STAR_GLYPH
var column_px: float = 0.0

var _icons: Array[TextureRect] = []
var _glyphs: Array[TextureRect] = []
var _captions: Array[Label] = []
var _slots: Array[Control] = []
var _mask: int = 0


## `slot_size` is the socket's side; `with_captions` adds the short word under each slot
## (the start card) in columns of `column` px.
func _init(slot_size: int = UiTokens.LEVEL_NODE_STAR, with_captions: bool = false, column: float = 0.0, glyph_size: int = UiTokens.LEVEL_NODE_STAR_GLYPH) -> void:
	slot_px = slot_size
	glyph_px = glyph_size
	column_px = column
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 0)
	for index: int in range(BITS.size()):
		var slot: VBoxContainer = VBoxContainer.new()
		slot.name = "Slot%d" % (index + 1)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_theme_constant_override("separation", 0)
		slot.custom_minimum_size.x = column
		add_child(slot)
		_slots.append(slot)
		var icon: TextureRect = TextureRect.new()
		icon.name = "Icon"
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		_icons.append(icon)
		var glyph: TextureRect = null
		if GLYPHS[index] != null:
			glyph = TextureRect.new()
			glyph.name = "Glyph"
			glyph.texture = GLYPHS[index]
			glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon.add_child(glyph)
		_glyphs.append(glyph)
		if with_captions:
			var caption: Label = Label.new()
			caption.name = "Caption"
			caption.text = CAPTIONS[index]
			caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
			caption.add_theme_font_size_override("font_size", UiTokens.LEVEL_CARD_STAR_CAPTION)
			caption.add_theme_color_override("font_color", UiTokens.NAVY)
			caption.add_theme_constant_override("outline_size", 0)
			caption.add_theme_constant_override("shadow_offset_y", 0)
			caption.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.0))
			slot.add_child(caption)
			_captions.append(caption)
	set_slot_size(slot_size, glyph_size)
	show_mask(0)


## Resizes the sockets (the start card's two-line case uses 80 with glyphs 32).
func set_slot_size(slot_size: int, glyph_size: int) -> void:
	slot_px = slot_size
	glyph_px = glyph_size
	# The captions sit 8 under the 96 sockets, 4 under the 80 ones (7.4: 732 to 736).
	for slot: Control in _slots:
		slot.add_theme_constant_override("separation", 8 if slot_size > UiTokens.LEVEL_CARD_STAR_SMALL else 4)
	for index: int in range(_icons.size()):
		var side: float = float(slot_size)
		_icons[index].custom_minimum_size = Vector2.ONE * side
		_icons[index].size = Vector2.ONE * side
		var glyph: TextureRect = _glyphs[index]
		if glyph != null:
			var g: float = float(glyph_size)
			var centre: float = side * UiTokens.STAR_GLYPH_CENTRE
			glyph.position = Vector2.ONE * (centre - g * 0.5)
			glyph.size = Vector2.ONE * g


## Fills the slots whose bit is in `mask`.
func show_mask(mask: int) -> void:
	_mask = mask
	for index: int in range(BITS.size()):
		_icons[index].texture = GOLD_ART if (mask & BITS[index]) != 0 else SOCKET_ART


func mask() -> int:
	return _mask


## True when slot 0 to 2 shows its filled star.
func is_filled(slot: int) -> bool:
	return slot >= 0 and slot < BITS.size() and (_mask & BITS[slot]) != 0


func slot_icon(slot: int) -> TextureRect:
	return _icons[slot]


## The condition glyph of slot 0 to 2 (null for Clear).
func slot_glyph(slot: int) -> TextureRect:
	return _glyphs[slot]


func captions() -> Array[Label]:
	return _captions


func slots() -> Array[Control]:
	return _slots
