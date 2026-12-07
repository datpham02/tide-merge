class_name MessageToast
extends PanelContainer
## The one-line message toast of m4-design.md 4.4 ("Tank is full", "Not signed in",
## "No connection"): the same place and motion as the Ocean Book toast (centre of
## the screen, floats up about 200 px while it fades, about 1.2 s; Reduce Motion: a
## plain fade), on a plate with one short line of at most 24 characters. It ignores
## touches. The book toast is not changed; this reuses its timing constants.

var _label: Label = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = UiTokens.CREAM
	style.border_color = UiTokens.NAVY
	style.set_border_width_all(UiTokens.BORDER_THIN)
	style.set_corner_radius_all(UiTokens.RADIUS_S)
	style.content_margin_left = 32.0
	style.content_margin_right = 32.0
	style.content_margin_top = 14.0
	style.content_margin_bottom = 14.0
	style.shadow_color = UiTokens.SHADOW
	style.shadow_offset = Vector2(0.0, float(UiTokens.SHADOW_OFFSET_Y))
	style.shadow_size = 4
	add_theme_stylebox_override("panel", style)
	_label = Label.new()
	_label.name = "Message"
	_label.theme_type_variation = &"SectionLabel"
	_label.add_theme_font_size_override("font_size", UiTokens.AQUA_TOAST_FONT)
	_label.add_theme_color_override("font_color", UiTokens.NAVY)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)


## Sets the line (cut to 24 characters).
func setup(message: String) -> void:
	_label.text = message.left(UiTokens.AQUA_TOAST_MAX_CHARS)


func message() -> String:
	return _label.text


## Places the toast at the centre of `layer` (a full-rect, touch-ignoring Control)
## and plays it like the book toast: 0.15 s in, a short hold, then it rises
## RISE_PX (scaled to the layer's height, 200 px at 1920) while fading out.
## `reduce_motion`: no rise, a plain fade. Returns the tween; the caller frees
## the toast when it ends.
func play(layer: Control, reduce_motion: bool = false) -> Tween:
	layer.add_child(self)
	var toast_size: Vector2 = get_combined_minimum_size()
	size = toast_size
	var area: Vector2 = layer.size if layer.size.x > 1.0 and layer.size.y > 1.0 else layer.get_viewport_rect().size
	var scale_y: float = maxf(area.y, 1.0) / 1920.0
	position = ((area - toast_size) * 0.5).floor()
	modulate.a = 0.0
	var start_y: float = position.y
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, BookToast.FADE_IN_S)
	tween.tween_interval(BookToast.HOLD_S)
	if reduce_motion:
		tween.tween_property(self, "modulate:a", 0.0, BookToast.RISE_S)
	else:
		tween.tween_property(self, "position:y", start_y - BookToast.RISE_PX * scale_y, BookToast.RISE_S).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		tween.parallel().tween_property(self, "modulate:a", 0.0, BookToast.RISE_S).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)
	return tween
