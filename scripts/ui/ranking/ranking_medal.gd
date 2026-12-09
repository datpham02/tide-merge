class_name RankingMedal
extends Control
## The medal disc of ranks 1 to 3 (m4-design.md 5.8.5, 5.8.10): a round disc in
## gold, a light grey or bronze with a thick navy outline and the number in navy
## on it, so the medal is never the only cue. A placeholder drawn from the tokens
## until the medal art of M4-R4 (13.1 item 12) replaces it.

var rank: int = 1:
	set(new_rank):
		rank = new_rank
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2.ONE * float(UiTokens.RANK_MEDAL)


## The disc colour of `for_rank` (1 gold, 2 light grey, 3 bronze).
static func colour_for(for_rank: int) -> Color:
	match for_rank:
		1:
			return UiTokens.GOLD
		2:
			return UiTokens.RANK_MEDAL_SILVER
		_:
			return UiTokens.WOOD_LIGHT


func _draw() -> void:
	var centre: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5 - float(UiTokens.BORDER) * 0.5
	draw_circle(centre, radius, colour_for(rank), true, -1.0, true)
	draw_arc(centre, radius, 0.0, TAU, 48, UiTokens.NAVY, float(UiTokens.BORDER), true)
	var font: Font = get_theme_font("font", "Label")
	var text: String = str(rank)
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, UiTokens.RANK_MEDAL_FONT)
	var baseline: float = centre.y + (font.get_ascent(UiTokens.RANK_MEDAL_FONT) - font.get_descent(UiTokens.RANK_MEDAL_FONT)) * 0.5
	draw_string(font, Vector2(centre.x - text_size.x * 0.5, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTokens.RANK_MEDAL_FONT, UiTokens.NAVY)


## The number drawn on the disc.
func number_text() -> String:
	return str(rank)
