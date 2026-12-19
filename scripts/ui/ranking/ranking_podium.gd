class_name RankingPodium
extends Control
## The podium of ranks 1 to 3 (phase3-design.md 7.3, 8; the Board's note on SOU-237: the art
## as drawn). The head of the list, scrolling with the rows: a block as wide as the panel's
## inner width, three columns of 288, 20 apart, in the order 2nd, 1st, 3rd, bottom-aligned.
## A column is the step picture (`podium_1` / `2` / `3`, 304 wide in the file, fitted to 288
## by its aspect), the name on the step's name plate (36 navy, one line ending with an
## ellipsis), the value on the step's value band (40 shrinking in steps of 2 to 30, white
## with a navy outline, the star icon on Total stars) and the medal above the step (112 on
## the 1st, 96 on the others, no numeral on it: Board, SOU-237). Names only: no avatar, no picture of a
## player. The player's column (rank 1 to 3) carries the `rank_own` mark over the step's two
## plates, the same mark as the pinned own row; the name stays the service's display name.
##
## Every part is a node with its texture or text; nothing is drawn by code. The entry
## (`play_entry`) raises the columns and pops the medals once; `stop_motion` ends it at its
## final state. A tap on a column does nothing (it ignores the mouse).

const STEPS: Array[Texture2D] = [
	preload("res://assets/ui/art/phase3/podium_1.png"),
	preload("res://assets/ui/art/phase3/podium_2.png"),
	preload("res://assets/ui/art/phase3/podium_3.png"),
]
const OWN_ART: Texture2D = preload("res://assets/ui/art/phase3/rank_own.png")
const STAR_ICON: Texture2D = preload("res://assets/ui/art/star.svg")

## By rank - 1.
var _columns: Array[Control] = []
var _steps: Array[TextureRect] = []
var _marks: Array[NinePatchRect] = []
var _names: Array[Label] = []
var _value_boxes: Array[HBoxContainer] = []
var _values: Array[Label] = []
var _stars: Array[TextureRect] = []
var _medals: Array[RankingMedal] = []
var _players: Array[bool] = [false, false, false]
var _entry: Tween = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(RankingTokens.PODIUM_WIDTH, RankingTokens.podium_height())
	for rank: int in range(1, STEPS.size() + 1):
		_build_column(rank)
	resized.connect(_place)


func _build_column(rank: int) -> void:
	var column: Control = Control.new()
	column.name = "Column%d" % rank
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var step: TextureRect = TextureRect.new()
	step.name = "Step"
	step.texture = STEPS[rank - 1]
	step.mouse_filter = Control.MOUSE_FILTER_IGNORE
	step.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	step.stretch_mode = TextureRect.STRETCH_SCALE
	column.add_child(step)
	var mark: NinePatchRect = NinePatchRect.new()
	mark.name = "OwnMark"
	mark.texture = OWN_ART
	mark.patch_margin_left = int(RankingTokens.ROW_MARGINS.x)
	mark.patch_margin_top = int(RankingTokens.ROW_MARGINS.y)
	mark.patch_margin_right = int(RankingTokens.ROW_MARGINS.z)
	mark.patch_margin_bottom = int(RankingTokens.ROW_MARGINS.w)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.visible = false
	column.add_child(mark)
	var name_label: Label = Label.new()
	name_label.name = "Name"
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.add_theme_font_size_override("font_size", RankingTokens.PODIUM_NAME_FONT)
	name_label.add_theme_color_override("font_color", UiTokens.NAVY)
	column.add_child(name_label)
	var value_box: HBoxContainer = HBoxContainer.new()
	value_box.name = "Value"
	value_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	value_box.alignment = BoxContainer.ALIGNMENT_CENTER
	value_box.add_theme_constant_override("separation", RankingTokens.PODIUM_STAR_GAP)
	column.add_child(value_box)
	var value_label: Label = Label.new()
	value_label.name = "ValueLabel"
	value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	value_label.theme_type_variation = &"TitleLabel"
	value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	value_label.add_theme_color_override("font_color", UiTokens.WHITE)
	value_label.add_theme_color_override("font_outline_color", UiTokens.NAVY)
	value_label.add_theme_constant_override("outline_size", RankingTokens.PODIUM_VALUE_OUTLINE)
	value_label.add_theme_constant_override("shadow_offset_x", 0)
	value_label.add_theme_constant_override("shadow_offset_y", 0)
	value_box.add_child(value_label)
	var star: TextureRect = TextureRect.new()
	star.name = "Star"
	star.texture = STAR_ICON
	star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star.custom_minimum_size = Vector2.ONE * RankingTokens.PODIUM_STAR
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	star.visible = false
	value_box.add_child(star)
	var medal: RankingMedal = RankingMedal.new()
	medal.name = "Medal"
	medal.rank = rank
	column.add_child(medal)
	_columns.append(column)
	_steps.append(step)
	_marks.append(mark)
	_names.append(name_label)
	_value_boxes.append(value_box)
	_values.append(value_label)
	_stars.append(star)
	_medals.append(medal)


## Shows ranks 1 to 3 from the first three `rows` (`load_scores` rows); `stars` adds the
## star icon after the value.
func show_rows(rows: Array[Dictionary], stars: bool) -> void:
	for index: int in range(_columns.size()):
		var row: Dictionary = rows[index] if index < rows.size() else {}
		_players[index] = bool(row.get("is_player", false))
		_marks[index].visible = _players[index]
		_names[index].text = RankingModel.display_name(row) if not row.is_empty() else ""
		_values[index].text = RankingModel.format_value(int(row.get("value", 0)), not row.is_empty())
		_stars[index].visible = stars and not row.is_empty()
	_place()


## The columns, bottom-aligned on the block's floor, and each column's parts.
func _place() -> void:
	var height: float = maxf(size.y, RankingTokens.podium_height())
	var factor: float = RankingTokens.podium_factor()
	for slot: int in range(RankingTokens.PODIUM_ORDER.size()):
		var rank: int = RankingTokens.PODIUM_ORDER[slot]
		var index: int = rank - 1
		var column: Control = _columns[index]
		column.size = Vector2(RankingTokens.PODIUM_COLUMN, height)
		column.position = Vector2(float(slot) * (RankingTokens.PODIUM_COLUMN + RankingTokens.PODIUM_GAP), 0.0)
		column.pivot_offset = column.size * 0.5
		var step_h: float = RankingTokens.podium_step_height(rank)
		var step_top: float = height - step_h
		_steps[index].position = Vector2(0.0, step_top)
		_steps[index].size = Vector2(RankingTokens.PODIUM_COLUMN, step_h)
		var name_plate: Rect2 = _scaled(RankingTokens.PODIUM_NAME_PLATE, factor, step_top)
		var band: Rect2 = _scaled(RankingTokens.PODIUM_VALUE_BAND, factor, step_top)
		var pad: float = RankingTokens.PODIUM_OWN_PAD * factor
		_marks[index].position = Vector2(name_plate.position.x - pad, name_plate.position.y - pad)
		_marks[index].size = Vector2(name_plate.size.x + pad * 2.0, band.end.y - name_plate.position.y + pad * 2.0)
		var text_pad: float = RankingTokens.PODIUM_TEXT_PAD
		_names[index].position = Vector2(name_plate.position.x + text_pad, name_plate.position.y)
		_names[index].size = Vector2(name_plate.size.x - text_pad * 2.0, name_plate.size.y)
		_fit_value(index, band.size.x - text_pad * 2.0)
		var box: Vector2 = _value_boxes[index].get_combined_minimum_size()
		_value_boxes[index].size = box
		_value_boxes[index].position = Vector2(band.get_center().x - box.x * 0.5, band.get_center().y - box.y * 0.5)
		var side: float = RankingTokens.PODIUM_MEDALS[index]
		var medal: RankingMedal = _medals[index]
		medal.custom_minimum_size = Vector2(side, side)
		medal.size = Vector2(side, side)
		medal.pivot_offset = medal.size * 0.5
		var centre_y: float = step_top - RankingTokens.PODIUM_MEDAL_ABOVE * factor
		medal.position = Vector2((RankingTokens.PODIUM_COLUMN - side) * 0.5, centre_y - side * 0.5)


func _scaled(rect: Rect2, factor: float, top: float) -> Rect2:
	return Rect2(rect.position.x * factor, top + rect.position.y * factor, rect.size.x * factor, rect.size.y * factor)


## The value-shrink rule of 7.3: 40 down to 30 in steps of 2 until the value, its outline
## and the star fit `room`; the label is sized again after its font changed.
func _fit_value(index: int, room: float) -> void:
	var label: Label = _values[index]
	var font: Font = label.get_theme_font("font")
	var extra: float = float(RankingTokens.PODIUM_VALUE_OUTLINE) * 2.0
	if _stars[index].visible:
		extra += RankingTokens.PODIUM_STAR + float(RankingTokens.PODIUM_STAR_GAP)
	var font_size: int = RankingTokens.PODIUM_VALUE_FONT
	while font_size > RankingTokens.PODIUM_VALUE_FONT_MIN and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x + extra > room:
		font_size -= 2
	label.add_theme_font_size_override("font_size", font_size)
	label.reset_size()
	_value_boxes[index].reset_size()


# --- Motion (8: the podium entry) ----------------------------------------------------------

## The entry: from 3rd to 1st, 0.08 s apart, each column rises 40 px into place while fading
## 0 to 1 (ease-out, 0.2 s); its medal scales 0 to 1.1 to 1.0 over 0.25 s as it lands.
func play_entry() -> void:
	stop_motion()
	_place()
	_entry = create_tween().set_parallel(true)
	for order: int in range(RankingTokens.PODIUM_ENTRY_ORDER.size()):
		var index: int = RankingTokens.PODIUM_ENTRY_ORDER[order] - 1
		var column: Control = _columns[index]
		var medal: RankingMedal = _medals[index]
		var final_y: float = column.position.y
		var delay: float = RankingTokens.PODIUM_STAGGER_S * float(order)
		column.position.y = final_y + RankingTokens.PODIUM_RISE
		column.modulate.a = 0.0
		medal.scale = Vector2.ZERO
		_entry.tween_property(column, "position:y", final_y, RankingTokens.PODIUM_RISE_S).set_delay(delay).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		_entry.tween_property(column, "modulate:a", 1.0, RankingTokens.PODIUM_RISE_S).set_delay(delay).set_ease(Tween.EASE_OUT)
		var landed: float = delay + RankingTokens.PODIUM_RISE_S
		var half: float = RankingTokens.PODIUM_MEDAL_S * 0.5
		_entry.tween_property(medal, "scale", Vector2.ONE * RankingTokens.PODIUM_MEDAL_PEAK, half).set_delay(landed).set_ease(Tween.EASE_OUT)
		_entry.tween_property(medal, "scale", Vector2.ONE, half).set_delay(landed + half).set_ease(Tween.EASE_IN_OUT)


## Ends the entry at its final state (columns in place and drawn, medals at 1).
func stop_motion() -> void:
	if _entry != null and _entry.is_valid():
		_entry.kill()
	_entry = null
	for index: int in range(_columns.size()):
		_columns[index].modulate.a = 1.0
		_medals[index].scale = Vector2.ONE
	_place()


func is_animating() -> bool:
	return _entry != null and _entry.is_valid() and _entry.is_running()


func entry_tween() -> Tween:
	return _entry


# --- For tests -----------------------------------------------------------------------------------

## The column of `rank` (1 to 3).
func column(rank: int) -> Control:
	return _columns[rank - 1]


## The columns left to right (2nd, 1st, 3rd).
func columns_in_order() -> Array[Control]:
	var out: Array[Control] = []
	for rank: int in RankingTokens.PODIUM_ORDER:
		out.append(_columns[rank - 1])
	return out


func step(rank: int) -> TextureRect:
	return _steps[rank - 1]


func medal(rank: int) -> RankingMedal:
	return _medals[rank - 1]


func name_label(rank: int) -> Label:
	return _names[rank - 1]


func value_label(rank: int) -> Label:
	return _values[rank - 1]


func star(rank: int) -> TextureRect:
	return _stars[rank - 1]


func own_mark(rank: int) -> NinePatchRect:
	return _marks[rank - 1]


## True when the column of `rank` is the player's (it carries the `rank_own` mark).
func is_player(rank: int) -> bool:
	return _players[rank - 1]


## True when the column of `rank` shows the player's mark (as a row's `outlined()`).
func outlined(rank: int) -> bool:
	return _marks[rank - 1].visible
