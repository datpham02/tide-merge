class_name MessageToast
extends PanelContainer
## The one-line message toast of m4-design.md 4.4 ("Tank is full", "Not signed in",
## "No connection"): the same place and motion as the Ocean Book toast (centre of
## the screen, floats up about 200 px while it fades, about 1.2 s; Reduce Motion: a
## plain fade), on a plate with one short line of at most 24 characters. It ignores
## touches. The book toast is not changed; this reuses its timing constants.
##
## SOU-266: `play` may be given a band (a Rect2 in the layer's coordinates). The toast then
## plays inside it instead of the centre: centred in the band, BAND_GAP from each of its
## edges for its whole life with the shadow included, rising at most BAND_RISE_PX and only
## as far as the band leaves room. Without a band nothing changes.

## The least room between the drawn toast (shadow included) and each edge of a band.
const BAND_GAP: float = 16.0
## The rise inside a band (a small rise; less when the band has no room for it).
const BAND_RISE_PX: float = 40.0

var _label: Label = null
var _style: StyleBoxFlat = null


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
	_style = style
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


## How far the drawn toast reaches past its own rectangle on each side (the shadow):
## x left, y above, z right, w below, never negative.
func shadow_reach() -> Vector4:
	var grow: float = float(_style.shadow_size)
	var offset: Vector2 = _style.shadow_offset
	return Vector4(maxf(grow - offset.x, 0.0), maxf(grow - offset.y, 0.0), maxf(grow + offset.x, 0.0), maxf(grow + offset.y, 0.0))


## The drawn toast, the shadow included, in canvas coordinates.
func drawn_global_rect() -> Rect2:
	var reach: Vector4 = shadow_reach()
	return get_global_rect().grow_individual(reach.x, reach.y, reach.z, reach.w)


## Places the toast at the centre of `layer` (a full-rect, touch-ignoring Control)
## and plays it like the book toast: 0.15 s in, a short hold, then it rises
## RISE_PX (scaled to the layer's height, 200 px at 1920) while fading out.
## `band` (SOU-266, in the layer's coordinates; empty: none): the toast starts centred in
## the band instead and rises at most BAND_RISE_PX, keeping BAND_GAP to every edge of the
## band, the shadow included. `reduce_motion`: no rise, a plain fade. Returns the tween;
## the toast frees itself when it ends.
func play(layer: Control, reduce_motion: bool = false, band: Rect2 = Rect2()) -> Tween:
	layer.add_child(self)
	var toast_size: Vector2 = get_combined_minimum_size()
	size = toast_size
	var area: Vector2 = layer.size if layer.size.x > 1.0 and layer.size.y > 1.0 else layer.get_viewport_rect().size
	var scale_y: float = maxf(area.y, 1.0) / 1920.0
	var rise: float = BookToast.RISE_PX * scale_y
	if band.has_area():
		var reach: Vector4 = shadow_reach()
		var inner: Rect2 = band.grow(-BAND_GAP)
		var drawn: Vector2 = toast_size + Vector2(reach.x + reach.z, reach.y + reach.w)
		# The drawn toast centred in the band, back to the toast's own rectangle; rounded
		# towards the centre so the gaps stay at least BAND_GAP.
		var drawn_at: Vector2 = inner.position + (inner.size - drawn) * 0.5
		position = Vector2(ceilf(drawn_at.x + reach.x), ceilf(drawn_at.y + reach.y))
		var room: float = position.y - reach.y - inner.position.y
		rise = clampf(floorf(room), 0.0, BAND_RISE_PX)
	else:
		position = ((area - toast_size) * 0.5).floor()
	modulate.a = 0.0
	var start_y: float = position.y
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, BookToast.FADE_IN_S)
	tween.tween_interval(BookToast.HOLD_S)
	if reduce_motion:
		tween.tween_property(self, "modulate:a", 0.0, BookToast.RISE_S)
	else:
		tween.tween_property(self, "position:y", start_y - rise, BookToast.RISE_S).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		tween.parallel().tween_property(self, "modulate:a", 0.0, BookToast.RISE_S).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)
	return tween
