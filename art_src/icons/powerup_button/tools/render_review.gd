extends SceneTree
## SOU-191 (power-up button icon) task-local review renderer. Artwork production script (game-artist, kind 3), the
## same method as res://art_src/levels/events/tools/export_m5.gd: deterministic (no random numbers, no network),
## reads only the three candidate SVGs in res://art_src/icons/powerup_button/, the three power-up icons and the
## gift ribbon of res://assets/ui/, and res://art_src/icons/menu_shop.svg and m4/chest.svg (for the dark-shape
## row), and writes one PNG into the Task's write set. Never loaded by the game (art_src/ has a .gdignore).
##
## Run from the repository root:
##   godot --headless --path . --script res://art_src/icons/powerup_button/tools/render_review.gd
##
## Writes art_src/icons/powerup_button/review_sheet.png (1400 wide). In every band the columns are, left to right:
## CURRENT (the four-point sparkle drawn by power_up_button.gd, rebuilt here as SVG), A pouch, B shell, C wand.
##   Band 1  the 132 px button at its real place: the game's sky from screen y 200 to 420 at 1080 x 1920
##           (SKY -> SKY_LIGHT, the darker band above the horizon, the water from y 362), with the gold
##           "owns any" dot and the meter ring at 8 of 20.
##   Band 2  the same scene scaled by 48 / 132 (button 48 px, icon 38 px; screen y 200 to 475).
##   Band 3  the button states at 132 on a flat sky colour, one row per column above (current, A, B, C), four
##           states left to right: dimmed 40 % (owns none, meter 3/20); owns any, meter 12/20; meter full (gold
##           ring, the glow at its middle); fan open (gold edge) with the gift dot.
##   Band 4  the open fan: the button with the candidate and the Pop, Shrink and Wave slots at their m2-design 8.2
##           places (205 left; 150 left, 140 down; 185 down), one panel per column.
##   Band 5  the dark-shape test on cream: every icon in flat navy (RGB navy, alpha kept) at 104 px, then 38 px
##           (its size on a 48 px button): current, A, B, C, Pop, Shrink, Wave, Shop, daily chest.
## Exit code 1 on any error.

const SRC: String = "res://art_src/icons/powerup_button/"
const OUT: String = "res://art_src/icons/powerup_button/review_sheet.png"
const CANDIDATES: Array[String] = [
	"powerup_button_a_pouch.svg", "powerup_button_b_shell.svg", "powerup_button_c_wand.svg",
]
const POP: String = "res://assets/ui/icons/powerups/powerup_pop.svg"
const SHRINK: String = "res://assets/ui/icons/powerups/powerup_shrink.svg"
const WAVE: String = "res://assets/ui/icons/powerups/powerup_wave.svg"
const RIBBON: String = "res://assets/ui/art/levels/gift_ribbon.svg"
const SHOP: String = "res://art_src/icons/menu_shop.svg"
const CHEST: String = "res://art_src/icons/m4/chest.svg"

## UiTokens values (scripts/ui/ui_tokens.gd), repeated so the script needs no project class.
const SKY: Color = Color("#8EDBFF")
const SKY_LIGHT: Color = Color("#D6F4FF")
const OCEAN_BLUE: Color = Color("#2AA6E0")
const DEEP_OCEAN: Color = Color("#0E4FA6")
const CREAM: Color = Color("#FFF3D6")
const NAVY: Color = Color("#2B2D42")
const BUTTON: float = 132.0
## The icon side on the 132 px button (UiTokens.SLOT_ICON): 128 canvas units -> 104 px.
const ICON: float = 104.0
## Screen rows at 1080 x 1920 (ocean_background.gd): horizon = pool wall top, separation band 90 above it.
const HORIZON: float = 360.0
const BAND: float = 90.0

const W: int = 1400
const COLUMN: int = 350

var _errors: int = 0


func _initialize() -> void:
	var icons: Array[String] = [_sparkle_svg()]
	for name: String in CANDIDATES:
		icons.append(_text(SRC + name))
	var canvas: Image = Image.create(W, 2200, false, Image.FORMAT_RGBA8)
	canvas.fill(CREAM)
	var y: int = 0
	y = _band_place(canvas, y, icons, 1.0, 200.0, 220)
	y = _rule(canvas, y)
	y = _band_place(canvas, y, icons, 48.0 / BUTTON, 200.0, 100)
	y = _rule(canvas, y)
	y = _band_states(canvas, y, icons)
	y = _rule(canvas, y)
	y = _band_fan(canvas, y, icons)
	y = _rule(canvas, y)
	y = _band_shapes(canvas, y, icons)
	canvas.crop(W, y)
	var err: Error = canvas.save_png(ProjectSettings.globalize_path(OUT))
	if err != OK:
		push_error("render_review: cannot write %s (%s)" % [OUT, error_string(err)])
		_errors += 1
	print("render_review: %s, %d error(s)" % [OUT, _errors])
	quit(1 if _errors > 0 else 0)


# ------------------------------------------------------------------------------------------------ bands

## The button at its real screen place (x 886..1018, y 236..368 at 1920), the whole scene scaled by `k`: the
## band shows the sky from screen y `top`, one canvas row = 1 / k screen rows.
func _band_place(canvas: Image, y: int, icons: Array[String], k: float, top: float, h: int) -> int:
	_sky(canvas, Rect2i(0, y, W, h), top, k)
	for i: int in icons.size():
		var button: Image = _button(icons[i], k, 8, true, false, false, false)
		var cx: int = i * COLUMN + COLUMN / 2
		var cy: int = y + int(round((236.0 + BUTTON * 0.5 - top) * k))
		_put_centred(canvas, button, Vector2i(cx, cy))
	return y + h


func _band_states(canvas: Image, y: int, icons: Array[String]) -> int:
	var row_h: int = 170
	var flat: Color = SKY.lerp(SKY_LIGHT, 0.75)
	canvas.fill_rect(Rect2i(0, y, W, row_h * icons.size()), flat)
	for r: int in icons.size():
		var states: Array[Image] = [
			_button(icons[r], 1.0, 3, false, false, false, false),
			_button(icons[r], 1.0, 12, true, false, false, false),
			_button(icons[r], 1.0, 20, true, false, false, false),
			_button(icons[r], 1.0, 5, true, true, true, false),
		]
		for c: int in states.size():
			_put_centred(canvas, states[c], Vector2i(c * COLUMN + COLUMN / 2, y + r * row_h + row_h / 2))
	return y + row_h * icons.size()


func _band_fan(canvas: Image, y: int, icons: Array[String]) -> int:
	var h: int = 380
	# The button centre (screen y 302) is 90 px below the band top, so the band shows screen y 212..592: the sky
	# to the horizon (y 360), then the water the fan opens over.
	var button_y: float = 90.0
	_sky(canvas, Rect2i(0, y, W, h), 236.0 + BUTTON * 0.5 - button_y, 1.0)
	var slot_icons: Array[String] = [_text(POP), _text(SHRINK), _text(WAVE)]
	var offsets: Array[Vector2i] = [Vector2i(-205, 0), Vector2i(-150, 140), Vector2i(0, 185)]
	for i: int in icons.size():
		var centre: Vector2i = Vector2i(i * COLUMN + 290, y + int(button_y))
		_put_centred(canvas, _button(icons[i], 1.0, 8, true, true, false, false), centre)
		for s: int in 3:
			_put_centred(canvas, _button(slot_icons[s], 1.0, 0, false, false, false, true), centre + offsets[s])
	return y + h


func _band_shapes(canvas: Image, y: int, icons: Array[String]) -> int:
	var h: int = 190
	canvas.fill_rect(Rect2i(0, y, W, h), CREAM)
	var all: Array[String] = []
	for text: String in icons:
		all.append(text)
	for path: String in [POP, SHRINK, WAVE, SHOP, CHEST]:
		all.append(_text(path))
	var x: int = 14
	for text: String in all:
		var big: Image = _navy(_svg(text, ICON / 128.0))
		_put(canvas, big, Vector2i(x, y + 12))
		var small: Image = _navy(_svg(text, ICON * (48.0 / BUTTON) / 128.0))
		_put(canvas, small, Vector2i(x + 52 - small.get_width() / 2, y + 130))
		x += 154
	return y + h


func _rule(canvas: Image, y: int) -> int:
	canvas.fill_rect(Rect2i(0, y, W, 4), NAVY)
	return y + 4


# ------------------------------------------------------------------------------------------- the button

## The button as power_up_button.gd draws it, at scale `k` (1.0 = 132 px), with the icon at 104 px * k.
## `steps` of 20 on the meter ring; `full` is steps == 20. `slot` draws a fan slot instead (plate only, no ring).
func _button(icon: String, k: float, steps: int, owns: bool, open: bool, gift: bool, slot: bool) -> Image:
	var plate: Image = _svg(_plate_svg(steps, owns, open, gift, slot), k)
	var icon_img: Image = _svg(icon, ICON * k / 128.0)
	_put_centred(plate, icon_img, Vector2i(plate.get_width() / 2, plate.get_height() / 2))
	if gift:
		# The ribbon sits on the gift dot (GIFT_DOT_RADIUS 22: side 42 px), at the top left.
		var side: float = 42.0 * k
		var ribbon: Image = _svg(_text(RIBBON), side / 128.0)
		var pad: float = 4.0 * k
		var c: Vector2 = Vector2(pad + (66.0 - 47.52) * k, pad + (66.0 - 47.52) * k)
		_put_centred(plate, ribbon, Vector2i(int(round(c.x)), int(round(c.y))))
	var dimmed: bool = not owns and steps < 20 and not slot
	if dimmed:
		_scale_alpha(plate, 0.4)
	return plate


## The plate, edge, meter ring and dots, in SVG, 140 x 140 (4 px of room on each side for the glow).
func _plate_svg(steps: int, owns: bool, open: bool, gift: bool, slot: bool) -> String:
	var c: float = 70.0
	var outer: float = 66.0
	var bw: float = 8.0 if open else 6.0
	var s: String = '<svg xmlns="http://www.w3.org/2000/svg" width="140" height="140" viewBox="0 0 140 140">'
	s += '<circle cx="70" cy="70" r="66" fill="#FFF3D6" fill-opacity="0.7"/>'
	var edge: String = "#FFC531" if open else "#2B2D42"
	var edge_a: float = 1.0 if open else 0.7
	s += '<circle cx="70" cy="70" r="%.2f" fill="none" stroke="%s" stroke-opacity="%.2f" stroke-width="%.1f"/>' % [outer - bw * 0.5, edge, edge_a, bw]
	if not slot:
		var rr: float = outer - bw - 6.0
		s += '<circle cx="70" cy="70" r="%.2f" fill="none" stroke="#2B2D42" stroke-opacity="0.3" stroke-width="12"/>' % rr
		if steps >= 20:
			s += '<circle cx="70" cy="70" r="%.2f" fill="none" stroke="#FFE27A" stroke-opacity="0.47" stroke-width="23"/>' % rr
			s += '<circle cx="70" cy="70" r="%.2f" fill="none" stroke="#FFC531" stroke-width="12"/>' % rr
		elif steps > 0:
			var a: float = -PI * 0.5 + TAU * float(steps) / 20.0
			var large: int = 1 if steps > 10 else 0
			s += '<path d="M 70 %.2f A %.2f %.2f 0 %d 1 %.2f %.2f" fill="none" stroke="#2AA6E0" stroke-width="12"/>' % [
				c - rr, rr, rr, large, c + cos(a) * rr, c + sin(a) * rr]
		if owns:
			s += '<circle cx="%.2f" cy="%.2f" r="18" fill="#2B2D42"/><circle cx="%.2f" cy="%.2f" r="15" fill="#FFC531"/>' % [
				c + 47.52, c - 47.52, c + 47.52, c - 47.52]
		if gift:
			s += '<circle cx="%.2f" cy="%.2f" r="26" fill="#2B2D42"/><circle cx="%.2f" cy="%.2f" r="22" fill="#FFE27A"/>' % [
				c - 47.52, c - 47.52, c - 47.52, c - 47.52]
	s += "</svg>"
	return s


## The current icon (power_up_button.gd _draw_sparkle: radius 40 px, inner 0.38, GOLD, navy 5 px) as a 128-unit
## SVG drawn at 104 px like the candidates: 40 px = 49.23 units, 5 px = 6.15 units.
func _sparkle_svg() -> String:
	var r: float = 40.0 * 128.0 / ICON
	var pts: String = ""
	for index: int in 8:
		var angle: float = -PI * 0.5 + float(index) * PI * 0.25
		var length: float = r if index % 2 == 0 else r * 0.38
		pts += "%.2f,%.2f " % [64.0 + cos(angle) * length, 64.0 + sin(angle) * length]
	return ('<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">'
		+ '<polygon points="%s" fill="#FFC531" stroke="#2B2D42" stroke-width="6.15" stroke-linejoin="round"/></svg>' % pts)


# ---------------------------------------------------------------------------------------------- helpers

## Sky rows (ocean_background.gd) from screen y `top`; one canvas row = 1 / `scale` screen rows.
func _sky(canvas: Image, rect: Rect2i, top: float, scale: float) -> void:
	for row: int in rect.size.y:
		var sy: float = top + float(row) / scale
		var col: Color
		if sy < HORIZON + 2.0:
			col = SKY.lerp(SKY_LIGHT, clampf(sy / (HORIZON + 2.0), 0.0, 1.0))
			if sy > HORIZON - BAND:
				var a: float = 0.34 * (sy - (HORIZON - BAND)) / BAND
				col = col.lerp(DEEP_OCEAN, a)
		else:
			col = OCEAN_BLUE.lerp(DEEP_OCEAN, clampf((sy - HORIZON) / 700.0, 0.0, 1.0))
		canvas.fill_rect(Rect2i(rect.position.x, rect.position.y + row, rect.size.x, 1), col)


func _text(path: String) -> String:
	var t: String = FileAccess.get_file_as_string(path)
	if t.is_empty():
		push_error("render_review: cannot read %s" % path)
		_errors += 1
	return t


func _svg(text: String, scale: float) -> Image:
	var img: Image = Image.new()
	var err: Error = img.load_svg_from_string(text, scale)
	if err != OK:
		push_error("render_review: svg failed (%s)" % error_string(err))
		_errors += 1
		img = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	return img


## RGB set to navy, alpha kept (style sheet 20.6).
func _navy(img: Image) -> Image:
	for py: int in img.get_height():
		for px: int in img.get_width():
			var c: Color = img.get_pixel(px, py)
			img.set_pixel(px, py, Color(NAVY.r, NAVY.g, NAVY.b, c.a))
	return img


func _scale_alpha(img: Image, k: float) -> void:
	for py: int in img.get_height():
		for px: int in img.get_width():
			var c: Color = img.get_pixel(px, py)
			c.a *= k
			img.set_pixel(px, py, c)


func _put(canvas: Image, img: Image, at: Vector2i) -> void:
	canvas.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at)


func _put_centred(canvas: Image, img: Image, centre: Vector2i) -> void:
	_put(canvas, img, centre - img.get_size() / 2)
