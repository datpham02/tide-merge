class_name RankingRow
extends PanelContainer
## One row of the Ranking screen (phase3-design.md 7.4; m4-design.md 5.8.5): the rank (for
## ranks 1 to 3 when there is no podium, the number beside the medal picture, which carries
## no numeral: Board, SOU-237), one line of
## name ending with an ellipsis, and the value (a score, or stars with the star icon),
## both numbers right aligned. Three looks, each on its nine-patch plate:
## - a list row, 904 x 120: `rank_row` on odd ranks, `rank_row_alt` on even ranks, and
##   `rank_own` (the bright gold plate) on the player's own row;
## - the pinned own row, 952 x 136, on `rank_own`, reading "You": the same mark as the
##   player's list row;
## - a skeleton row (Loading): `rank_row` with grey bars, at the pulse alpha.
## A value or a rank that does not fit its column shrinks its font down to `FONT_CAPTION`;
## past that the column grows into the name, so a number is never clipped. A row is not a
## button: it ignores taps (the list scrolls through it). Every colour and size is a token.

enum Look { LIST, OWN, SKELETON }

const STAR_ICON: Texture2D = preload("res://assets/ui/art/star.svg")
const ROW_ART: Texture2D = preload("res://assets/ui/art/phase3/rank_row.png")
const ROW_ALT_ART: Texture2D = preload("res://assets/ui/art/phase3/rank_row_alt.png")
const OWN_ART: Texture2D = preload("res://assets/ui/art/phase3/rank_own.png")
const YOU: String = "You"

var look: Look = Look.LIST
var rank: int = 0
var value: int = 0
var has_entry: bool = true
var is_player: bool = false

var _rank_cell: Control = null
var _rank_label: Label = null
var _medal: RankingMedal = null
var _name_label: Label = null
var _value_box: HBoxContainer = null
var _value_label: Label = null
var _star: TextureRect = null
var _plate_art: Texture2D = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Columns"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UiTokens.RANK_COLUMN_GAP)
	add_child(row)
	_rank_cell = Control.new()
	_rank_cell.name = "Rank"
	_rank_cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rank_cell.custom_minimum_size = Vector2(float(UiTokens.RANK_RANK_COLUMN), 0.0)
	row.add_child(_rank_cell)
	_rank_label = _label("RankLabel", HORIZONTAL_ALIGNMENT_RIGHT)
	_rank_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rank_cell.add_child(_rank_label)
	_medal = RankingMedal.new()
	_medal.name = "Medal"
	_rank_cell.add_child(_medal)
	_name_label = _label("NameLabel", HORIZONTAL_ALIGNMENT_LEFT)
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_label.clip_text = true
	_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(_name_label)
	_value_box = HBoxContainer.new()
	_value_box.name = "Value"
	_value_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_value_box.alignment = BoxContainer.ALIGNMENT_END
	_value_box.custom_minimum_size = Vector2(float(UiTokens.RANK_VALUE_COLUMN), 0.0)
	_value_box.add_theme_constant_override("separation", UiTokens.SPACE_1)
	row.add_child(_value_box)
	_value_label = _label("ValueLabel", HORIZONTAL_ALIGNMENT_RIGHT)
	_value_box.add_child(_value_label)
	_star = TextureRect.new()
	_star.name = "Star"
	_star.texture = STAR_ICON
	_star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_star.custom_minimum_size = Vector2.ONE * float(UiTokens.RANK_STAR_ICON)
	_star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_star.visible = false
	_value_box.add_child(_star)
	# The cell, not the row: the row's `resized` fires before the HBox sizes the
	# cell, so its height is still 0 there and the medal would sit half a disc high.
	_rank_cell.resized.connect(_layout_rank_cell)


func _label(label_name: String, align: HorizontalAlignment) -> Label:
	var label: Label = Label.new()
	label.name = label_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_FILL
	label.add_theme_font_size_override("font_size", UiTokens.FONT_BODY)
	label.add_theme_color_override("font_color", UiTokens.NAVY)
	return label


## A list row from a `load_scores` row.
func show_row(row: Dictionary, stars: bool) -> void:
	look = Look.LIST
	is_player = bool(row.get("is_player", false))
	_fill(int(row.get("rank", 0)), RankingModel.display_name(row), int(row.get("value", 0)), true, stars)


## The pinned own row: "You", the rank and the value, or "–" with no entry.
func show_own(entry: Dictionary, stars: bool) -> void:
	look = Look.OWN
	is_player = true
	var known: bool = not entry.is_empty()
	_fill(int(entry.get("rank", 0)) if known else 0, YOU, int(entry.get("value", 0)) if known else 0, known, stars)


## A skeleton row (Loading): grey bars on `rank_row` where the rank, name and value go.
func show_skeleton(own: bool = false) -> void:
	look = Look.SKELETON
	is_player = false
	rank = 0
	has_entry = false
	_rank_label.text = ""
	_name_label.text = ""
	_value_label.text = ""
	_star.visible = false
	_medal.visible = false
	custom_minimum_size = Vector2(0.0, float(UiTokens.RANK_CONTROL_HEIGHT if own else UiTokens.RANK_ROW_HEIGHT))
	_set_plate(ROW_ART)
	queue_redraw()


func _fill(new_rank: int, words: String, new_value: int, known: bool, stars: bool) -> void:
	rank = new_rank
	value = new_value
	has_entry = known
	var own: bool = look == Look.OWN
	var medal: bool = known and rank >= 1 and rank <= 3
	_medal.visible = medal
	_medal.rank = rank
	# The medal carries no numeral (Board, SOU-237): the number stands beside it, left of it.
	var beside: float = float(UiTokens.RANK_MEDAL + RankingTokens.MEDAL_NUMBER_GAP) if medal else 0.0
	_rank_label.offset_right = -beside
	_rank_label.text = RankingModel.format_rank(rank if known else 0)
	_name_label.text = words
	_value_label.text = RankingModel.format_value(value, known)
	_star.visible = stars and known
	custom_minimum_size = Vector2(0.0, float(UiTokens.RANK_CONTROL_HEIGHT if own else UiTokens.RANK_ROW_HEIGHT))
	if outlined():
		_set_plate(OWN_ART)
	elif rank % 2 == 0:
		_set_plate(ROW_ALT_ART)
	else:
		_set_plate(ROW_ART)
	_fit(_rank_label, float(UiTokens.RANK_RANK_COLUMN) - beside, _rank_cell, beside)
	var star_room: float = float(UiTokens.RANK_STAR_ICON + UiTokens.SPACE_1) if _star.visible else 0.0
	_fit(_value_label, float(UiTokens.RANK_VALUE_COLUMN) - star_room, _value_box, star_room)
	_layout_rank_cell()


## The value-shrink rule (5.8.5): FONT_BODY down to FONT_CAPTION until the text
## fits `room`; past that the column grows (never clipped).
func _fit(label: Label, room: float, column: Control, extra: float = 0.0) -> void:
	var font: Font = label.get_theme_font("font")
	var font_size: int = UiTokens.FONT_BODY
	while font_size > UiTokens.FONT_CAPTION and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
		font_size -= 2
	font_size = maxi(font_size, UiTokens.FONT_CAPTION)
	label.add_theme_font_size_override("font_size", font_size)
	var needed: float = ceilf(font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	var base: float = room + extra
	column.custom_minimum_size.x = maxf(base, needed + extra)


## The medal (96 px) at the right of the rank column, centred on the row.
func _layout_rank_cell() -> void:
	if _medal == null or _rank_cell == null:
		return
	var side: float = float(UiTokens.RANK_MEDAL)
	var cell: Vector2 = _rank_cell.size
	_medal.size = Vector2(side, side)
	_medal.position = Vector2(cell.x - side, (cell.y - side) * 0.5)


## The row's plate: the nine-patch `art` stretched over the row, the content inset by the
## row padding at the sides.
func _set_plate(art: Texture2D) -> void:
	if art == _plate_art:
		return
	_plate_art = art
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = art
	style.texture_margin_left = RankingTokens.ROW_MARGINS.x
	style.texture_margin_top = RankingTokens.ROW_MARGINS.y
	style.texture_margin_right = RankingTokens.ROW_MARGINS.z
	style.texture_margin_bottom = RankingTokens.ROW_MARGINS.w
	style.content_margin_left = float(UiTokens.RANK_ROW_PAD)
	style.content_margin_right = float(UiTokens.RANK_ROW_PAD)
	# Not the texture's margins (a StyleBoxTexture's default): the row stays 120 / 136 tall.
	style.content_margin_top = 0.0
	style.content_margin_bottom = 0.0
	add_theme_stylebox_override("panel", style)


## Skeleton bars, drawn over the plate once (the pulse moves the screen's alpha, not this).
func _draw() -> void:
	if look != Look.SKELETON:
		return
	var bar: float = float(UiTokens.RANK_SKELETON_BAR)
	var y: float = (size.y - bar) * 0.5
	var pad: float = float(UiTokens.RANK_ROW_PAD)
	var gap: float = float(UiTokens.RANK_COLUMN_GAP)
	var rank_w: float = float(UiTokens.RANK_RANK_COLUMN)
	var value_w: float = float(UiTokens.RANK_VALUE_COLUMN)
	var name_x: float = pad + rank_w + gap
	var name_w: float = maxf(size.x - name_x - gap - value_w - pad, 0.0)
	var radius: int = UiTokens.RANK_SKELETON_BAR / 2
	for rect: Rect2 in [Rect2(pad + rank_w * 0.4, y, rank_w * 0.6, bar), Rect2(name_x, y, name_w * 0.7, bar), Rect2(size.x - pad - value_w * 0.8, y, value_w * 0.8, bar)]:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = UiTokens.GREY_OFF
		style.set_corner_radius_all(radius)
		draw_style_box(style, rect)


func rank_text() -> String:
	return _rank_label.text


func name_text() -> String:
	return _name_label.text


func value_text() -> String:
	return _value_label.text


func has_medal() -> bool:
	return _medal.visible


func medal() -> RankingMedal:
	return _medal


func name_label() -> Label:
	return _name_label


func value_label() -> Label:
	return _value_label


func rank_label() -> Label:
	return _rank_label


func star_visible() -> bool:
	return _star.visible


## The plate's picture: `rank_row`, `rank_row_alt` or `rank_own`.
func plate_texture() -> Texture2D:
	return _plate_art


## True when the player's mark is drawn (the pinned own row, or the player's list row):
## both on `rank_own`.
func outlined() -> bool:
	return look == Look.OWN or (look == Look.LIST and is_player)
