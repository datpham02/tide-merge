class_name LevelStars
extends HBoxContainer
## The three star slots of a level (m3-design.md 2.4, 7.2, 7.3): Clear, No power-ups
## and Calm water. A slot shows its filled star when the level's stars mask has the
## bit and its empty outline when not; the second and third art carry the crossed
## power-up and the wave, so a slot reads without colour. Display only: it takes no
## touch. The map puts it under a cleared node (44 px slots), the start card shows it
## large (96 px slots, with a short caption under each).

const STAR_FILLED: Array[Texture2D] = [
	preload("res://assets/ui/art/levels/star_clear_filled_48.svg"),
	preload("res://assets/ui/art/levels/star_no_powerups_filled_48.svg"),
	preload("res://assets/ui/art/levels/star_calm_water_filled_48.svg"),
]
const STAR_EMPTY: Array[Texture2D] = [
	preload("res://assets/ui/art/levels/star_clear_empty_48.svg"),
	preload("res://assets/ui/art/levels/star_no_powerups_empty_48.svg"),
	preload("res://assets/ui/art/levels/star_calm_water_empty_48.svg"),
]
const STAR_FILLED_LARGE: Array[Texture2D] = [
	preload("res://assets/ui/art/levels/star_clear_filled_96.svg"),
	preload("res://assets/ui/art/levels/star_no_powerups_filled_96.svg"),
	preload("res://assets/ui/art/levels/star_calm_water_filled_96.svg"),
]
const STAR_EMPTY_LARGE: Array[Texture2D] = [
	preload("res://assets/ui/art/levels/star_clear_empty_96.svg"),
	preload("res://assets/ui/art/levels/star_no_powerups_empty_96.svg"),
	preload("res://assets/ui/art/levels/star_calm_water_empty_96.svg"),
]
## The bit of each slot in `ProgressStore.stars_mask`.
const BITS: Array[int] = [ProgressStore.STAR_CLEAR, ProgressStore.STAR_NO_POWER_UPS, ProgressStore.STAR_CALM_WATER]
const CAPTIONS: Array[String] = ["Clear", "No power-ups", "Calm water"]

var slot_px: int = UiTokens.LEVEL_NODE_STAR

var _icons: Array[TextureRect] = []
var _captions: Array[Label] = []
var _mask: int = 0


## `slot_size` above 48 uses the 96 px art. `with_captions` adds the short word
## under each slot (the start card).
func _init(slot_size: int = UiTokens.LEVEL_NODE_STAR, with_captions: bool = false) -> void:
	slot_px = slot_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 0 if not with_captions else UiTokens.SPACE_4)
	for index: int in range(BITS.size()):
		var slot: VBoxContainer = VBoxContainer.new()
		slot.name = "Slot%d" % (index + 1)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_theme_constant_override("separation", 0)
		add_child(slot)
		var icon: TextureRect = TextureRect.new()
		icon.name = "Icon"
		icon.custom_minimum_size = Vector2.ONE * float(slot_size)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		_icons.append(icon)
		if with_captions:
			var caption: Label = Label.new()
			caption.name = "Caption"
			caption.text = CAPTIONS[index]
			caption.theme_type_variation = &"CaptionLabel"
			caption.add_theme_font_size_override("font_size", UiTokens.LEVEL_CARD_STAR_CAPTION)
			caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(caption)
			_captions.append(caption)
	show_mask(0)


## Fills the slots whose bit is in `mask`.
func show_mask(mask: int) -> void:
	_mask = mask
	var large: bool = slot_px > 48
	for index: int in range(BITS.size()):
		var filled: bool = (mask & BITS[index]) != 0
		var set_now: Array[Texture2D] = (STAR_FILLED_LARGE if large else STAR_FILLED) if filled else (STAR_EMPTY_LARGE if large else STAR_EMPTY)
		_icons[index].texture = set_now[index]


func mask() -> int:
	return _mask


## True when slot 0 to 2 shows its filled star.
func is_filled(slot: int) -> bool:
	return slot >= 0 and slot < BITS.size() and (_mask & BITS[slot]) != 0


func slot_icon(slot: int) -> TextureRect:
	return _icons[slot]
