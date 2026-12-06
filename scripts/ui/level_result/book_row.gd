class_name BookRowView
extends HBoxContainer
## The "NEW IN BOOK" row of the level overlays (m3-design.md 7.5, 7.6; the same
## look as the Game Over row of M2 8.6): the pictures of the entries the attempt
## unlocked (at most five, then "+n") and the "+N" coins paid for them. Hidden
## until `show_unlocks` gets at least one entry. The coins were paid at the
## unlock, so this only draws.

## The row shows this many entry pictures, then "+n".
const MAX_PICTURES: int = 5
const PICTURE_RADIUS_PX: float = 30.0

var _pictures: HBoxContainer = null
var _more: Label = null
var _coins: Label = null


func _ready() -> void:
	_build()
	visible = false


func _build() -> void:
	if _pictures != null:
		return
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 12)
	var caption: Label = Label.new()
	caption.theme_type_variation = &"CaptionLabel"
	caption.text = "NEW IN BOOK"
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caption)
	_pictures = HBoxContainer.new()
	_pictures.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pictures.add_theme_constant_override("separation", 4)
	add_child(_pictures)
	_more = Label.new()
	_more.theme_type_variation = &"CaptionLabel"
	_more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_more.visible = false
	add_child(_more)
	_coins = Label.new()
	_coins.theme_type_variation = &"CaptionLabel"
	_coins.add_theme_color_override("font_color", UiTokens.GOLD_DARK)
	_coins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_coins)


## Shows the pictures of `sizes` (creature sizes) and the "+N" for `book_coins`;
## an empty list hides the row.
func show_unlocks(sizes: Array[int], book_coins: int, balance: Balance, textures: CreatureTextures) -> void:
	_build()
	for child: Node in _pictures.get_children():
		_pictures.remove_child(child)
		child.queue_free()
	visible = not sizes.is_empty()
	if sizes.is_empty():
		return
	for index: int in range(mini(sizes.size(), MAX_PICTURES)):
		var picture: CreaturePreview = CreaturePreview.new()
		picture.custom_minimum_size = Vector2.ONE * (PICTURE_RADIUS_PX * 2.0 + 8.0)
		_pictures.add_child(picture)
		picture.show_creature(sizes[index], balance, textures, PICTURE_RADIUS_PX)
	var extra: int = sizes.size() - MAX_PICTURES
	_more.visible = extra > 0
	_more.text = "+%d" % extra if extra > 0 else ""
	_coins.text = "+%s" % UiFormat.score(book_coins)


func picture_count() -> int:
	return _pictures.get_child_count() if _pictures != null else 0


func more_text() -> String:
	return _more.text if _more != null and _more.visible else ""


func coins_text() -> String:
	return _coins.text if _coins != null else ""
