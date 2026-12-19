class_name RankingMedal
extends Control
## The medal of ranks 1 to 3 (phase3-design.md 7.3, 7.4): the `medal_1` / `medal_2` /
## `medal_3` picture (gold on red, silver on blue, bronze on green), as drawn. No numeral is
## drawn on it (Board, SOU-237: a numeral over the painted star looked cluttered): the
## medal's colour, its ribbon and the podium place tell the rank, and in a list row the
## row's rank column shows the number beside the medal (the text screen readers get). The
## picture is a node (a TextureRect): nothing is drawn by code. It ignores the mouse.

const ART: Array[Texture2D] = [
	preload("res://assets/ui/art/phase3/medal_1.png"),
	preload("res://assets/ui/art/phase3/medal_2.png"),
	preload("res://assets/ui/art/phase3/medal_3.png"),
]

var rank: int = 1:
	set(new_rank):
		rank = new_rank
		_show()

var _art: TextureRect = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2.ONE * float(UiTokens.RANK_MEDAL)
	_art = TextureRect.new()
	_art.name = "Art"
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_art)
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_show()


## The picture of `for_rank`, null outside 1 to 3.
static func texture_for(for_rank: int) -> Texture2D:
	if for_rank < 1 or for_rank > ART.size():
		return null
	return ART[for_rank - 1]


func _show() -> void:
	if _art == null:
		return
	_art.texture = texture_for(rank)
	# Drawn without a numeral: a screen reader still reads the rank.
	accessibility_name = "Rank %d" % rank


func art() -> TextureRect:
	return _art
