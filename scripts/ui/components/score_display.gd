class_name ScoreDisplay
extends Label
## A big chunky score: white fill, deep blue outline, soft shadow (theme
## variation HeroLabel). It bumps to 1.15 and back when the value changes, can
## count up to a value (Game Over), and shrinks its font to fit a width limit
## so a long number never runs into the HUD buttons.

## Widest the number may be in px (0 = no limit).
@export var max_text_width: float = 0.0

## True for the HUD: the number is shown in the short form (`UiFormat.score_compact`).
@export var compact: bool = false
## A fixed font size in px (0 = the theme's size, shrunk to `max_text_width`).
## The HUD sets it once for its slot; it never changes with the value.
@export var fixed_font_size: int = 0

var _target: int = 0
var _count_tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fit()


func _text_for(value: int) -> String:
	return UiFormat.score_compact(value) if compact else UiFormat.score(value)


## Sets the fixed font size and applies it.
func set_fixed_font_size(value: int) -> void:
	fixed_font_size = value
	_fit()


## Shows `value` straight away (bumps when it changed and the display is on screen).
func show_score(value: int) -> void:
	_stop_count()
	var changed: bool = value != _target or text != _text_for(value)
	_target = value
	text = _text_for(value)
	_fit()
	if changed and is_visible_in_tree():
		UiMotion.bump(self)


## Counts from 0 up to `value` over `duration` seconds. `final_text` is the
## target at once, even while the count runs.
func count_to(value: int, duration: float) -> void:
	_stop_count()
	_target = value
	if duration <= 0.0 or value <= 0 or not is_inside_tree():
		text = _text_for(value)
		_fit()
		return
	text = _text_for(0)
	_count_tween = create_tween()
	_count_tween.tween_method(_show_count, 0.0, float(value), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_count_tween.tween_callback(_finish_count)


## Width of the drawn number at the current font size (px), outline included.
func visual_width() -> float:
	var font: Font = get_theme_font("font")
	var font_size: int = get_theme_font_size("font_size")
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x + float(get_theme_constant("outline_size"))


## Sets the widest the number may be and refits the font.
func set_max_width(value: float) -> void:
	max_text_width = value
	_fit()


func final_text() -> String:
	return _text_for(_target)


func _show_count(value: float) -> void:
	text = _text_for(int(round(value)))
	_fit()


func _finish_count() -> void:
	text = _text_for(_target)
	_fit()
	UiMotion.bump(self)


func _stop_count() -> void:
	if _count_tween != null and _count_tween.is_valid():
		_count_tween.kill()
	_count_tween = null


func _fit() -> void:
	remove_theme_font_size_override("font_size")
	if fixed_font_size > 0:
		add_theme_font_size_override("font_size", fixed_font_size)
		return
	if max_text_width <= 0.0:
		return
	var font: Font = get_theme_font("font")
	var base_size: int = get_theme_font_size("font_size")
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, base_size).x
	if width > max_text_width:
		add_theme_font_size_override("font_size", maxi(int(float(base_size) * max_text_width / width), UiTokens.FONT_BODY))
