extends SceneTree
## SOU-196 (app icon redesign) task-local review renderer. Artwork production script (game-artist, kind 3), the
## same method as res://art_src/icons/powerup_button/tools/render_review.gd: deterministic (no random numbers, no
## network), reads only the candidate SVGs in res://art_src/app_icon_v2/ and the current icon layers in
## res://assets/app_icon/, and writes PNGs only into res://art_src/app_icon_v2/. Never loaded by the game
## (art_src/ has a .gdignore).
##
## Run from the repository root:
##   godot --headless --path . --script res://art_src/app_icon_v2/tools/render_review.gd
##
## Writes:
##   art_src/app_icon_v2/<candidate>/store_512.png   the Play Store icon (store_512.svg rendered at 512 x 512)
##   art_src/app_icon_v2/review/review_sheet.png     the review sheet (3120 wide), bands top to bottom:
##   Band 1  one block per candidate (A spout, B merge, C pile), two rows each: light home-screen wallpaper,
##           then dark. Each row has three groups, left to right: circle, squircle, rounded-square mask; each
##           group shows the launcher icon at 512, 192, 96 and 48 px.
##   Band 2  home-screen rows (light wallpaper, then dark): in each mask group a row at 96 px and below it a row
##           at 48 px, icons left to right: placeholder P1 (red, white die), the CURRENT icon (SOU-109 whale),
##           A, B, C, placeholder P2 (purple, cyan gem). The placeholders stand for two common game icons; they
##           are neutral drawings, no real brand.
##   Band 3  Android 13+ themed icons from the monochrome layers (light theme, then dark): in each mask group
##           A, B, C at 96 px and below at 48 px.
## A launcher icon of s px shows the inner 72 of the 108 dp layers: both layers are rendered at 1.5 s, the
## foreground is laid over the background, the centre s x s is kept, then the mask is applied (anti-aliased, the
## mask itself is rendered as SVG). Exit code 1 on any error.

const SRC: String = "res://art_src/app_icon_v2/"
const OUT: String = "res://art_src/app_icon_v2/review/review_sheet.png"
const CANDIDATES: Array[String] = ["a_spout", "b_merge", "c_pile"]
const CURRENT_BG: String = "res://assets/app_icon/app_icon_background.svg"
const CURRENT_FG: String = "res://assets/app_icon/app_icon_foreground.svg"
const SIZES: Array[int] = [512, 192, 96, 48]
const MASKS: Array[String] = ["circle", "squircle", "rounded"]

const NAVY: Color = Color("#2B2D42")
const LIGHT_TOP: Color = Color("#F4F6FA")
const LIGHT_BOTTOM: Color = Color("#DCE4EE")
const DARK_TOP: Color = Color("#1B1E28")
const DARK_BOTTOM: Color = Color("#2C3244")
## Themed-icon colours (a neutral tonal pair, as the launcher picks from the wallpaper).
const THEME_LIGHT_BG: Color = Color("#DCE3F5")
const THEME_LIGHT_GLYPH: Color = Color("#243A6B")
const THEME_DARK_BG: Color = Color("#243A6B")
const THEME_DARK_GLYPH: Color = Color("#DCE3F5")

const MARGIN: int = 48
const GAP: int = 32
## One mask group: 512 + 192 + 96 + 48 and three gaps.
const GROUP_W: int = 944
const W: int = MARGIN + 3 * GROUP_W + 4 * MARGIN + MARGIN
const ROW_H: int = 512 + 2 * MARGIN
const STRIP_H: int = MARGIN + 96 + GAP + 48 + MARGIN

var _errors: int = 0


func _initialize() -> void:
	# Store icons.
	for name: String in CANDIDATES:
		var store: Image = _svg_sized(_text(SRC + name + "/store_512.svg"), 512)
		_save(store, SRC + name + "/store_512.png")

	# Layer pairs: [background, foreground] SVG text.
	var layers: Array = []
	for name: String in CANDIDATES:
		layers.append([_text(SRC + name + "/background.svg"), _text(SRC + name + "/foreground.svg")])
	var current: Array = [_text(CURRENT_BG), _text(CURRENT_FG)]
	var p1: Array = [_placeholder_die(), _empty_layer()]
	var p2: Array = [_placeholder_gem(), _empty_layer()]
	var monos: Array[String] = []
	for name: String in CANDIDATES:
		monos.append(_text(SRC + name + "/monochrome.svg"))

	var h: int = 3 * 2 * ROW_H + 3 * 4 + 4 + 2 * STRIP_H + 4 + 2 * STRIP_H
	var canvas: Image = Image.create(W, h, false, Image.FORMAT_RGBA8)
	canvas.fill(LIGHT_TOP)
	var y: int = 0

	# Band 1: every candidate, every mask, every size, light then dark.
	for c: int in CANDIDATES.size():
		var row_icons: Array = []  # [mask][size] -> Image
		for m: int in MASKS.size():
			var by_size: Array[Image] = []
			for s: int in SIZES:
				by_size.append(_launcher(layers[c], s, MASKS[m]))
			row_icons.append(by_size)
		for dark: bool in [false, true]:
			_wallpaper(canvas, Rect2i(0, y, W, ROW_H), dark)
			for m: int in MASKS.size():
				var x: int = _group_x(m)
				for i: int in SIZES.size():
					var img: Image = row_icons[m][i]
					_put(canvas, img, Vector2i(x, y + ROW_H / 2 - img.get_height() / 2))
					x += SIZES[i] + GAP
			y += ROW_H
		y = _rule(canvas, y)

	# Band 2: home-screen rows with the placeholders and the current icon.
	y = _rule(canvas, y)
	var strip: Array = [p1, current, layers[0], layers[1], layers[2], p2]
	for dark: bool in [false, true]:
		_wallpaper(canvas, Rect2i(0, y, W, STRIP_H), dark)
		for m: int in MASKS.size():
			_strip_row(canvas, strip, MASKS[m], _group_x(m), y + MARGIN, 96, 48)
			_strip_row(canvas, strip, MASKS[m], _group_x(m), y + MARGIN + 96 + GAP, 48, 24)
		y += STRIP_H

	# Band 3: themed (monochrome) icons.
	y = _rule(canvas, y)
	for dark: bool in [false, true]:
		_wallpaper(canvas, Rect2i(0, y, W, STRIP_H), dark)
		var bg: Color = THEME_DARK_BG if dark else THEME_LIGHT_BG
		var glyph: Color = THEME_DARK_GLYPH if dark else THEME_LIGHT_GLYPH
		for m: int in MASKS.size():
			for row: int in 2:
				var s: int = 96 if row == 0 else 48
				var gap: int = 48 if row == 0 else 24
				var total: int = monos.size() * s + (monos.size() - 1) * gap
				var x: int = _group_x(m) + (GROUP_W - total) / 2
				var top: int = y + MARGIN + (0 if row == 0 else 96 + GAP)
				for text: String in monos:
					_put(canvas, _themed(text, s, MASKS[m], bg, glyph), Vector2i(x, top))
					x += s + gap
		y += STRIP_H

	canvas.crop(W, y)
	_save(canvas, OUT)
	print("render_review: %s, %d error(s)" % [OUT, _errors])
	quit(1 if _errors > 0 else 0)


# ----------------------------------------------------------------------------------------------- icons

## The launcher icon at `size` px: both 108 dp layers at 1.5 x size, foreground over background, the centre
## size x size kept (the 72 dp the launcher shows), then the mask.
func _launcher(pair: Array, size: int, mask: String) -> Image:
	var layer: int = size * 3 / 2
	var img: Image = _svg_sized(pair[0], layer)
	var fg: Image = _svg_sized(pair[1], layer)
	img.blend_rect(fg, Rect2i(Vector2i.ZERO, fg.get_size()), Vector2i.ZERO)
	var off: int = (layer - size) / 2
	var icon: Image = img.get_region(Rect2i(off, off, size, size))
	_apply_mask(icon, _mask(mask, size))
	return icon


## A themed icon: the monochrome layer's alpha in the glyph colour on the tonal background, masked.
func _themed(mono: String, size: int, mask: String, bg: Color, glyph: Color) -> Image:
	var layer: int = size * 3 / 2
	var g: Image = _svg_sized(mono, layer)
	var off: int = (layer - size) / 2
	var glyph_img: Image = g.get_region(Rect2i(off, off, size, size))
	_set_rgb(glyph_img, glyph)
	var icon: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	icon.fill(bg)
	icon.blend_rect(glyph_img, Rect2i(0, 0, size, size), Vector2i.ZERO)
	_apply_mask(icon, _mask(mask, size))
	return icon


func _strip_row(canvas: Image, strip: Array, mask: String, gx: int, top: int, size: int, gap: int) -> void:
	var total: int = strip.size() * size + (strip.size() - 1) * gap
	var x: int = gx + (GROUP_W - total) / 2
	for pair: Array in strip:
		_put(canvas, _launcher(pair, size, mask), Vector2i(x, top))
		x += size + gap


## The mask as an anti-aliased white shape on a 100-unit viewBox, rendered at size x size.
func _mask(kind: String, size: int) -> Image:
	var shape: String
	match kind:
		"circle":
			shape = '<circle cx="50" cy="50" r="50"/>'
		"squircle":
			shape = '<path d="M 50 0 C 92 0, 100 8, 100 50 C 100 92, 92 100, 50 100 C 8 100, 0 92, 0 50 C 0 8, 8 0, 50 0 Z"/>'
		_:
			shape = '<rect width="100" height="100" rx="22" ry="22"/>'
	var text: String = ('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 100 100">' % [size, size]
		+ '<g fill="#FFFFFF">' + shape + '</g></svg>')
	return _svg(text, 1.0, size)


# ------------------------------------------------------------------------------------------ placeholders

## Two neutral stand-ins for common game icons (full-bleed 432 layers; no brand, no character).
func _placeholder_die() -> String:
	return ('<svg xmlns="http://www.w3.org/2000/svg" width="432" height="432" viewBox="0 0 432 432">'
		+ '<rect width="432" height="432" fill="#E8505B"/>'
		+ '<rect x="136" y="136" width="160" height="160" rx="32" fill="#FFFFFF" stroke="#3A3A3A" stroke-width="8"/>'
		+ '<g fill="#3A3A3A"><circle cx="176" cy="176" r="15"/><circle cx="216" cy="216" r="15"/>'
		+ '<circle cx="256" cy="256" r="15"/></g></svg>')


func _placeholder_gem() -> String:
	return ('<svg xmlns="http://www.w3.org/2000/svg" width="432" height="432" viewBox="0 0 432 432">'
		+ '<rect width="432" height="432" fill="#6C4BD8"/>'
		+ '<path d="M 216 116 L 306 186 L 216 316 L 126 186 Z" fill="#4FD1E8" stroke="#20204A" stroke-width="8" stroke-linejoin="round"/>'
		+ '<path d="M 126 186 L 306 186 M 216 116 L 216 316" fill="none" stroke="#20204A" stroke-width="5"/></svg>')


func _empty_layer() -> String:
	return '<svg xmlns="http://www.w3.org/2000/svg" width="432" height="432" viewBox="0 0 432 432"></svg>'


# ----------------------------------------------------------------------------------------------- helpers

func _group_x(m: int) -> int:
	return MARGIN + m * (GROUP_W + 2 * MARGIN)


func _wallpaper(canvas: Image, rect: Rect2i, dark: bool) -> void:
	var top: Color = DARK_TOP if dark else LIGHT_TOP
	var bottom: Color = DARK_BOTTOM if dark else LIGHT_BOTTOM
	for row: int in rect.size.y:
		var t: float = float(row) / float(maxi(rect.size.y - 1, 1))
		canvas.fill_rect(Rect2i(rect.position.x, rect.position.y + row, rect.size.x, 1), top.lerp(bottom, t))


func _rule(canvas: Image, y: int) -> int:
	canvas.fill_rect(Rect2i(0, y, W, 4), NAVY)
	return y + 4


func _text(path: String) -> String:
	var t: String = FileAccess.get_file_as_string(path)
	if t.is_empty():
		push_error("render_review: cannot read %s" % path)
		_errors += 1
	return t


## Renders an SVG whose root is 432 x 432 or 512 x 512 at exactly size x size, by rewriting the root size
## (the viewBox keeps the drawing), so no rounding of a scale factor can change the pixel size.
func _svg_sized(text: String, size: int) -> Image:
	var sized: String = text.replace('width="432" height="432"', 'width="%d" height="%d"' % [size, size])
	sized = sized.replace('width="512" height="512"', 'width="%d" height="%d"' % [size, size])
	return _svg(sized, 1.0, size)


func _svg(text: String, scale: float, size: int) -> Image:
	var img: Image = Image.new()
	var err: Error = img.load_svg_from_string(text, scale)
	if err != OK:
		push_error("render_review: svg failed (%s)" % error_string(err))
		_errors += 1
		img = Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	if img.get_width() != size or img.get_height() != size:
		img.resize(size, size, Image.INTERPOLATE_LANCZOS)
	return img


## Multiplies the image's alpha by the mask's alpha (both RGBA8, same size).
func _apply_mask(img: Image, mask: Image) -> void:
	var data: PackedByteArray = img.get_data()
	var m: PackedByteArray = mask.get_data()
	var n: int = img.get_width() * img.get_height()
	for i: int in n:
		var a: int = i * 4 + 3
		data[a] = (data[a] * m[a]) / 255
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)


## RGB set to `col`, alpha kept.
func _set_rgb(img: Image, col: Color) -> void:
	var data: PackedByteArray = img.get_data()
	var r: int = col.r8
	var g: int = col.g8
	var b: int = col.b8
	var n: int = img.get_width() * img.get_height()
	for i: int in n:
		data[i * 4] = r
		data[i * 4 + 1] = g
		data[i * 4 + 2] = b
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)


func _put(canvas: Image, img: Image, at: Vector2i) -> void:
	canvas.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at)


func _save(img: Image, path: String) -> void:
	var abs_path: String = ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	var err: Error = img.save_png(abs_path)
	if err != OK:
		push_error("render_review: cannot write %s (%s)" % [path, error_string(err)])
		_errors += 1
