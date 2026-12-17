class_name AquariumDoneButton
extends HomeArtButton
## Done (phase2-design.md 4.4): Home's gold `home_play` plate, the one gold control of
## the screen, at 464 x 136. The file is 240 tall and its nine-patch caps (100 + 110)
## are taller than the bar, so the whole plate is drawn at the file's height and
## scaled down to the button's (136 / 240): a NinePatchRect behind the label, swapped
## for the pressed file while held. The label and the press scale are the button's.

var _gold: NinePatchRect = null


func _ready() -> void:
	super()
	var empty: StyleBoxEmpty = StyleBoxEmpty.new()
	empty.content_margin_left = content_margins.x
	empty.content_margin_right = content_margins.z
	empty.content_margin_top = content_margins.y
	empty.content_margin_bottom = content_margins.w
	var sunk: StyleBoxEmpty = empty.duplicate() as StyleBoxEmpty
	var sink: float = float(sink_px) * AquariumTokens.BAR_HEIGHT / AquariumTokens.DONE_FILE_HEIGHT
	sunk.content_margin_top = content_margins.y + sink
	sunk.content_margin_bottom = maxf(0.0, content_margins.w - sink)
	for state: String in ["normal", "hover", "disabled"]:
		add_theme_stylebox_override(state, empty)
	for state: String in ["pressed", "hover_pressed"]:
		add_theme_stylebox_override(state, sunk)
	_gold = NinePatchRect.new()
	_gold.name = "Plate"
	_gold.texture = normal_art
	_gold.patch_margin_left = int(art_margins.x)
	_gold.patch_margin_top = int(art_margins.y)
	_gold.patch_margin_right = int(art_margins.z)
	_gold.patch_margin_bottom = int(art_margins.w)
	_gold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Drawn before the button's own label.
	_gold.show_behind_parent = true
	add_child(_gold)
	move_child(_gold, 0)
	button_down.connect(_show_pressed.bind(true))
	button_up.connect(_show_pressed.bind(false))
	resized.connect(_place_gold)
	_place_gold()


func _gold_scale() -> float:
	var height: float = size.y if size.y > 0.0 else AquariumTokens.BAR_HEIGHT
	return height / AquariumTokens.DONE_FILE_HEIGHT


func _place_gold() -> void:
	var factor: float = _gold_scale()
	_gold.scale = Vector2.ONE * factor
	_gold.position = Vector2.ZERO
	_gold.size = Vector2(size.x / factor, AquariumTokens.DONE_FILE_HEIGHT)


func _show_pressed(on: bool) -> void:
	_gold.texture = (pressed_art if pressed_art != null else normal_art) if on else normal_art
	var brightness: float = pressed_brightness if on else 1.0
	_gold.modulate = Color(brightness, brightness, brightness, 1.0)


## The plate node (its texture is `home_play` at rest).
func plate() -> NinePatchRect:
	return _gold
