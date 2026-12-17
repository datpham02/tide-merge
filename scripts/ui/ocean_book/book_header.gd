class_name BookHeader
extends Panel
## The progress header of the Ocean Book list (phase2-design.md 5.1, 6): `book_header`
## (a 952 x 120 nine-patch), "n / 11" 52 px navy at x 32, the progress bar on the right
## (`book_bar_track` 520 x 36, right at x 920, and `book_bar_fill` in the same box,
## clipped to n / 11 of its width; nothing at 0). At 11 / 11 it is `book_header_gold`
## with `icon_crown` 40 px before the number and the bar full, and `play_shine` sweeps a
## white band over it and twinkles 8 sparkles (milestone 2, once per opening of the book:
## the screen decides). The number is the only data. Every part is a node with its
## texture; nothing draws per frame. It ignores the mouse.

const PLATE: Texture2D = preload("res://assets/ui/art/phase2/book_header.png")
const PLATE_GOLD: Texture2D = preload("res://assets/ui/art/phase2/book_header_gold.png")
const TRACK: Texture2D = preload("res://assets/ui/art/phase2/book_bar_track.png")
const FILL: Texture2D = preload("res://assets/ui/art/phase2/book_bar_fill.png")
const CROWN: Texture2D = preload("res://assets/ui/art/home/icon_crown.png")
const SPARKLE: Texture2D = preload("res://assets/ui/art/phase2/sparkle.png")

var _complete: bool = false
var _count: Label = null
var _crown: TextureRect = null
var _track: Panel = null
var _fill_clip: Control = null
var _fill: Panel = null
var _shine_clip: Panel = null
var _band: TextureRect = null
var _sparkles: Array[TextureRect] = []
var _shine: Tween = null
var _share: float = 0.0


func _init() -> void:
	name = "Header"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = BookTokens.HEADER_SIZE
	_set_plate(PLATE)
	_crown = TextureRect.new()
	_crown.name = "Crown"
	_crown.texture = CROWN
	_crown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_crown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_crown.size = Vector2.ONE * BookTokens.CROWN
	add_child(_crown)
	_count = Label.new()
	_count.name = "Count"
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count.add_theme_color_override("font_color", UiTokens.NAVY)
	_count.add_theme_constant_override("outline_size", 0)
	_count.add_theme_constant_override("shadow_offset_y", 0)
	_count.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.0))
	_count.add_theme_font_size_override("font_size", BookTokens.COUNT_FONT)
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_count)
	var bar: Rect2 = bar_rect()
	_track = _nine_patch("Track", TRACK, BookTokens.TRACK_MARGINS)
	_track.position = bar.position
	_track.size = bar.size
	add_child(_track)
	_fill_clip = Control.new()
	_fill_clip.name = "FillClip"
	_fill_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill_clip.clip_contents = true
	_fill_clip.position = bar.position
	_fill_clip.size = Vector2(0.0, bar.size.y)
	add_child(_fill_clip)
	_fill = _nine_patch("Fill", FILL, BookTokens.FILL_MARGINS)
	_fill.size = bar.size
	_fill_clip.add_child(_fill)
	# The band's mask (Board 2026-12-17, round 2): the gold plate drawn again in the
	# header's box as a clip-only parent, so the band shows only where the pill is
	# opaque (never at the rounded ends or above and below them). The mask itself is
	# not drawn.
	_shine_clip = _nine_patch("Shine", PLATE_GOLD, BookTokens.HEADER_MARGINS)
	_shine_clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	_shine_clip.size = BookTokens.HEADER_SIZE
	add_child(_shine_clip)
	_band = TextureRect.new()
	_band.name = "Band"
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.texture = _band_texture()
	_band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_band.stretch_mode = TextureRect.STRETCH_SCALE
	_band.size = Vector2(BookTokens.SHINE_BAND, BookTokens.HEADER_SIZE.y * BookTokens.SHINE_BAND_HEIGHT)
	_band.pivot_offset = _band.size * 0.5
	_band.rotation_degrees = BookTokens.SHINE_SLANT_DEG
	_band.visible = false
	_shine_clip.add_child(_band)


## The band's soft edges across its width: transparent, white at SHINE_ALPHA in the
## middle, transparent.
static func _band_texture() -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, BookTokens.SHINE_ALPHA), Color(1.0, 1.0, 1.0, 0.0)])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 4
	texture.fill_from = Vector2(0.0, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


func _nine_patch(node_name: String, texture: Texture2D, margins: Vector4) -> Panel:
	var panel: Panel = Panel.new()
	panel.name = node_name
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _style(texture, margins))
	return panel


func _style(texture: Texture2D, margins: Vector4) -> StyleBoxTexture:
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = texture
	style.texture_margin_left = margins.x
	style.texture_margin_top = margins.y
	style.texture_margin_right = margins.z
	style.texture_margin_bottom = margins.w
	return style


func _set_plate(texture: Texture2D) -> void:
	add_theme_stylebox_override("panel", _style(texture, BookTokens.HEADER_MARGINS))
	set_meta("plate", texture)


## The bar's box in the header's coordinates.
static func bar_rect() -> Rect2:
	var bar: Vector2 = BookTokens.BAR_SIZE
	return Rect2(BookTokens.BAR_RIGHT - bar.x, BookTokens.HEADER_ROW_Y - bar.y * 0.5, bar.x, bar.y)


## Shows `unlocked` of `total`: the number, the fill, the gold plate and the crown at the
## end. The labels are placed again after their text changed.
func show_progress(unlocked: int, total: int) -> void:
	_complete = total > 0 and unlocked >= total
	_set_plate(PLATE_GOLD if _complete else PLATE)
	_crown.visible = _complete
	_count.text = "%d / %d" % [unlocked, total]
	_share = clampf(float(unlocked) / float(maxi(total, 1)), 0.0, 1.0)
	_fill_clip.size = Vector2(BookTokens.BAR_SIZE.x * _share, BookTokens.BAR_SIZE.y)
	_fill_clip.visible = unlocked > 0
	_place_count()


func _place_count() -> void:
	var x: float = BookTokens.COUNT_X
	_crown.position = Vector2(x, BookTokens.HEADER_ROW_Y - BookTokens.CROWN * 0.5)
	if _complete:
		x += BookTokens.CROWN + BookTokens.CROWN_GAP
	_count.reset_size()
	var words: Vector2 = _count.get_combined_minimum_size()
	_count.size = words
	_count.position = Vector2(x, BookTokens.HEADER_ROW_Y - words.y * 0.5)


# --- Gold shine (6, milestone 2) ------------------------------------------------------------

## The slanted band sweeps the header left to right in 0.8 s (masked by the pill's
## alpha) and 8 sparkles at x = 60 + 120 i, y 30 / 90, grow from 0 to 1 and back over
## 1.0 s, 0.06 s apart. All gone after 1.5 s; the header stays gold.
func play_shine() -> void:
	stop_shine()
	_band.visible = true
	_band.position = Vector2(band_start_x(), (BookTokens.HEADER_SIZE.y - _band.size.y) * 0.5)
	_shine = create_tween().set_parallel(true)
	_shine.tween_property(_band, "position:x", band_end_x(), BookTokens.SHINE_S)
	_shine.tween_callback(_band.hide).set_delay(BookTokens.SHINE_S)
	var half: float = BookTokens.SHINE_SPARKLE_S * 0.5
	for index: int in range(BookTokens.SHINE_SPARKLES):
		var sparkle: TextureRect = TextureRect.new()
		sparkle.name = "ShineSparkle%d" % index
		sparkle.texture = SPARKLE
		sparkle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sparkle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sparkle.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sparkle.size = Vector2.ONE * BookTokens.SPARKLE
		sparkle.pivot_offset = sparkle.size * 0.5
		var centre: Vector2 = Vector2(BookTokens.SHINE_X0 + BookTokens.SHINE_DX * float(index), BookTokens.SHINE_Y[index % 2])
		sparkle.position = centre - sparkle.size * 0.5
		sparkle.scale = Vector2.ZERO
		sparkle.set_meta("particle", true)
		add_child(sparkle)
		_sparkles.append(sparkle)
		var delay: float = BookTokens.SHINE_STAGGER_S * float(index)
		_shine.tween_property(sparkle, "scale", Vector2.ONE, half).set_delay(delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_shine.tween_property(sparkle, "scale", Vector2.ZERO, half).set_delay(delay + half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_shine.tween_callback(stop_shine).set_delay(BookTokens.SHINE_TOTAL_S)


## Ends the shine at once: the band hidden, the sparkles freed.
func stop_shine() -> void:
	if _shine != null and _shine.is_valid():
		_shine.kill()
	_shine = null
	_band.visible = false
	for sparkle: TextureRect in _sparkles:
		if is_instance_valid(sparkle):
			remove_child(sparkle)
			sparkle.queue_free()
	_sparkles.clear()


func is_shining() -> bool:
	return _shine != null and _shine.is_valid()


func shine_tween() -> Tween:
	return _shine


## The shine's sparkles alive now.
func sparkles() -> Array[TextureRect]:
	return _sparkles


## The band's x where the sweep starts and ends: wholly left, then wholly right of the
## header, its slant included.
static func band_start_x() -> float:
	return -BookTokens.SHINE_BAND - BookTokens.SHINE_TRAVEL_EXTRA


static func band_end_x() -> float:
	return BookTokens.HEADER_SIZE.x + BookTokens.SHINE_TRAVEL_EXTRA


func band() -> TextureRect:
	return _band


## The band's mask: a clip-only copy of the gold plate in the header's box.
func shine_mask() -> Panel:
	return _shine_clip


# --- Read-outs ------------------------------------------------------------------------------

func is_gold() -> bool:
	return _complete


## The plate drawn now (`book_header` or `book_header_gold`).
func plate() -> Texture2D:
	return get_meta("plate") as Texture2D


func count_text() -> String:
	return _count.text


func count_label() -> Label:
	return _count


func crown() -> TextureRect:
	return _crown


func track() -> Control:
	return _track


## The visible part of the fill (its width is n / total of the track's).
func fill_clip() -> Control:
	return _fill_clip
