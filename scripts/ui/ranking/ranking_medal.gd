class_name RankingMedal
extends Control
## The medal of ranks 1 to 3 (phase3-design.md 7.3, 7.4): the `medal_1` / `medal_2` /
## `medal_3` picture (gold on red, silver on blue, bronze on green) with the numeral drawn
## over its disc in navy (`RANK_MEDAL_FONT` at 96 px, scaled with the medal's side) with a
## white outline, so the medal is never the only cue. Both are nodes (a TextureRect and a
## Label): nothing is drawn by code. The numeral is placed again after its font size
## changed. It ignores the mouse.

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
var _numeral: Label = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2.ONE * float(UiTokens.RANK_MEDAL)
	_art = TextureRect.new()
	_art.name = "Art"
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_art)
	_numeral = Label.new()
	_numeral.name = "Numeral"
	_numeral.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_numeral.theme_type_variation = &"TitleLabel"
	_numeral.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_numeral.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_numeral.add_theme_color_override("font_color", UiTokens.NAVY)
	_numeral.add_theme_color_override("font_outline_color", UiTokens.WHITE)
	_numeral.add_theme_constant_override("outline_size", RankingTokens.MEDAL_NUMERAL_OUTLINE)
	_numeral.add_theme_constant_override("shadow_offset_x", 0)
	_numeral.add_theme_constant_override("shadow_offset_y", 0)
	add_child(_numeral)
	resized.connect(_place)
	_show()


## A size set before the medal entered the tree sent no `resized`: place it now.
func _ready() -> void:
	_place()


## The picture of `for_rank`, null outside 1 to 3.
static func texture_for(for_rank: int) -> Texture2D:
	if for_rank < 1 or for_rank > ART.size():
		return null
	return ART[for_rank - 1]


func _show() -> void:
	if _art == null:
		return
	_art.texture = texture_for(rank)
	_numeral.text = str(rank)
	_place()


## The picture fills the medal; the numeral, at a font size scaled with the side, is
## centred on the painted disc.
func _place() -> void:
	if _art == null:
		return
	_art.position = Vector2.ZERO
	_art.size = size
	var side: float = minf(size.x, size.y)
	if side <= 0.0:
		side = float(UiTokens.RANK_MEDAL)
	var font_size: int = maxi(int(roundf(float(UiTokens.RANK_MEDAL_FONT) * side / float(UiTokens.RANK_MEDAL))), 1)
	_numeral.add_theme_font_size_override("font_size", font_size)
	_numeral.reset_size()
	var words: Vector2 = _numeral.get_combined_minimum_size()
	_numeral.size = words
	var disc: Vector2 = size * RankingTokens.MEDAL_DISC_CENTRE
	_numeral.position = disc - words * 0.5


## The number drawn on the medal.
func number_text() -> String:
	return _numeral.text


func numeral() -> Label:
	return _numeral


func art() -> TextureRect:
	return _art
