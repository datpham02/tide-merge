class_name BookRowView
extends HBoxContainer
## The "NEW IN BOOK" row of Game Over and the level results (phase4-screens.md 2.1
## item 7, 3.1 item 5c, 3.2 item 3): "NEW IN BOOK" 32, the pictures of the entries the
## game or attempt unlocked (at most five, body boxes of 64 with no bubble), "+n" 32 from
## the sixth, and the "+N" coins paid for them 32 in `GOLD_DARK`, 12 apart, centred as
## one group. Hidden until `show_unlocks` gets at least one entry; the screen keeps its
## slot either way. The coins were paid at the unlock, so this only draws.

## The row shows this many entry pictures, then "+n".
const MAX_PICTURES: int = 5
const CAPTION: String = "NEW IN BOOK"
const FONT: int = 34
const GAP: int = 12

var _caption: Label = null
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
	add_theme_constant_override("separation", GAP)
	_caption = ResultKit.make_label("Caption", CAPTION, FONT)
	_caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(_caption)
	_pictures = HBoxContainer.new()
	_pictures.name = "Pictures"
	_pictures.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pictures.add_theme_constant_override("separation", GAP)
	add_child(_pictures)
	_more = ResultKit.make_label("More", "", FONT)
	_more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_more.visible = false
	add_child(_more)
	_coins = ResultKit.make_label("Coins", "", FONT, UiTokens.GOLD_DARK)
	_coins.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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
		var picture: ResultCreature = ResultCreature.new()
		picture.name = "Picture%d" % index
		picture.body_side = UiTokens.RESULT_BOOK_BODY
		picture.custom_minimum_size = Vector2.ONE * UiTokens.RESULT_BOOK_BODY
		_pictures.add_child(picture)
		picture.show_creature(sizes[index], balance, textures)
	var extra: int = sizes.size() - MAX_PICTURES
	_more.visible = extra > 0
	_more.text = "+%d" % extra if extra > 0 else ""
	_coins.text = "+%s" % UiFormat.score(book_coins)
	queue_sort()


func picture_count() -> int:
	return _pictures.get_child_count() if _pictures != null else 0


## The pictures drawn now (tests).
func pictures() -> Array[ResultCreature]:
	var list: Array[ResultCreature] = []
	if _pictures != null:
		for child: Node in _pictures.get_children():
			if child is ResultCreature:
				list.append(child as ResultCreature)
	return list


func more_text() -> String:
	return _more.text if _more != null and _more.visible else ""


func coins_text() -> String:
	return _coins.text if _coins != null else ""
