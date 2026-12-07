extends SceneTree
## SOU-175 (M4 art) task-local export and review renderer. Artwork production script (game-artist, kind 3):
## deterministic (no random numbers, no network), reads only SVG files under res://art_src/aquarium/ and
## res://art_src/icons/m4/ plus three creature PNGs of res://assets/creatures/, and writes PNG files only into
## the Task's write set. Never loaded by the game (art_src/ has a .gdignore).
##
## Run from the repository root, then import so the PNGs get their .import sidecars:
##   godot --headless --path . --script res://art_src/aquarium/tools/export_m4.gd
##   godot --headless --path . --import
##
## Writes:
##   assets/aquarium/decor/*.png       15 decor items (+ bubble_stream_vent, bubble_stream_bubble, glow_jelly_glow)
##   assets/aquarium/trophies/*.png    trophy_1 .. trophy_6
##   assets/aquarium/backdrops/*.png   blue_lagoon, sunset_reef, deep_blue, kelp_forest (952 x 1130)
##   assets/aquarium/frame/tank_frame.png
##   assets/ui/art/m4/*.png            tab, menu, card-part, ad, revive, +5 drops, chest and cup icons
##   art_src/aquarium/review/review_sheet.png     every item (style sheet 22.8)
##   art_src/aquarium/review/mock_tank_1080.png   the tank at 1080 px wide: Blue Lagoon, 5 items, 3 residents
##   art_src/aquarium/review/mock_tank_deep_blue_1080.png   the same tank on Deep Blue (round 1)
## Exit code 1 on any error.

const SRC: String = "res://art_src/aquarium/"
const ICON_SRC: String = "res://art_src/icons/m4/"
const OUT_AQ: String = "res://assets/aquarium/"
const OUT_UI: String = "res://assets/ui/art/m4/"
const OUT_REVIEW: String = "res://art_src/aquarium/review/"
const CREATURES: String = "res://assets/creatures/"

const DECOR: Array[String] = [
	"pebbles", "seagrass", "starfish", "kelp", "spiral_shell", "bubble_stream", "fan_coral", "brain_coral",
	"mossy_rock", "anchor", "glow_jelly", "giant_clam", "treasure_chest", "sea_arch", "coral_castle",
]
const WATER_DECOR: Array[String] = ["bubble_stream", "glow_jelly"]
const TROPHIES: Array[String] = ["trophy_1", "trophy_2", "trophy_3", "trophy_4", "trophy_5", "trophy_6"]
const BACKDROPS: Array[String] = ["blue_lagoon", "sunset_reef", "deep_blue", "kelp_forest"]
const MONO_ICONS: Array[String] = [
	"tab_plants", "tab_coral", "tab_shells", "tab_fun", "tab_backdrops", "tab_trophies",
	"menu_aquarium", "put_away", "ad_watch", "leaderboard_cup",
]
const COLOUR_ICONS: Array[String] = ["place_badge", "revive", "plus5_drops", "chest"]
const OTHER_UI: Array[String] = ["in_tank_dot", "watch_button_plate", "leaderboard_button"]
const CANDIDATES: Array[String] = ["menu_aquarium_b_bowl", "leaderboard_cup_b_plain", "revive_b_heart"]

## Decor scale (style sheet 22.2): 480 canvas units = 38 % of the tank width.
const TANK_W: float = 952.0
const UNIT_PX: float = TANK_W * 0.38 / 480.0
const FLOOR_PIVOT: Vector2 = Vector2(256.0, 488.0)
const WATER_PIVOT: Vector2 = Vector2(256.0, 256.0)
const SAND_TOP: float = 983.0

const SCREEN: Color = Color("#FBEFD5")
const CREAM: Color = Color("#FFF3D6")
const CARD: Color = Color("#FFF8EA")
const NAVY: Color = Color("#2B2D42")
const DEEP: Color = Color("#0E4FA6")
const WATER_TOP: Color = Color("#A6EDE6")
const WATER_BOTTOM: Color = Color("#4DB7BC")
const SAND: Color = Color("#F3D690")

var _errors: int = 0
var _written: int = 0


func _initialize() -> void:
	for dir: String in [OUT_AQ + "decor", OUT_AQ + "trophies", OUT_AQ + "backdrops", OUT_AQ + "frame", OUT_UI.trim_suffix("/")]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	_export_all()
	_review_sheet()
	_mock_tank("blue_lagoon", "mock_tank_1080.png")
	_mock_tank("deep_blue", "mock_tank_deep_blue_1080.png")
	print("export_m4: %d PNG written, %d error(s)" % [_written, _errors])
	quit(1 if _errors > 0 else 0)


# ------------------------------------------------------------------------------------------- exports

func _export_all() -> void:
	for id: String in DECOR:
		var text: String = _text(SRC + "decor/" + id + ".svg")
		if id == "bubble_stream":
			_save(_svg(text, 1.0), OUT_AQ + "decor/bubble_stream.png")
			_save(_svg(_hide(text, ["bubbles"]), 1.0), OUT_AQ + "decor/bubble_stream_vent.png")
		elif id == "glow_jelly":
			_save(_svg(_hide(text, ["glow"]), 1.0), OUT_AQ + "decor/glow_jelly.png")
			_save(_svg(_hide(text, ["lamp"]), 1.0), OUT_AQ + "decor/glow_jelly_glow.png")
		else:
			_save(_svg(text, 1.0), OUT_AQ + "decor/" + id + ".png")
	_save(_svg_file(SRC + "decor/bubble_stream_bubble.svg", 1.0), OUT_AQ + "decor/bubble_stream_bubble.png")
	for id: String in TROPHIES:
		_save(_svg_file(SRC + "trophies/" + id + ".svg", 1.0), OUT_AQ + "trophies/" + id + ".png")
	for id: String in BACKDROPS:
		_save(_svg_file(SRC + "backdrops/" + id + ".svg", 1.0), OUT_AQ + "backdrops/" + id + ".png")
	_save(_svg_file(SRC + "frame/tank_frame.svg", 1.0), OUT_AQ + "frame/tank_frame.png")
	for id: String in MONO_ICONS + COLOUR_ICONS + OTHER_UI:
		_save(_svg_file(ICON_SRC + id + ".svg", 1.0), OUT_UI + id + ".png")


# -------------------------------------------------------------------------------------- review sheet

func _review_sheet() -> void:
	var w: int = 1600
	var canvas: Image = Image.create(w, 5200, false, Image.FORMAT_RGBA8)
	canvas.fill(SCREEN)
	var y: int = 0

	# Band A: decor and trophies at tank scale (the size they have in a 952 px tank), standing on sand under
	# the Blue Lagoon water, wrapped onto as many shelves as needed; the two water items float (glow on).
	var shelf: Array[Image] = []
	for id: String in DECOR:
		if not WATER_DECOR.has(id):
			shelf.append(_trim(_svg_file(SRC + "decor/" + id + ".svg", UNIT_PX)))
	shelf.append(_trim(_svg_file(SRC + "decor/glow_jelly.svg", UNIT_PX)))
	shelf.append(_trim(_svg_file(SRC + "decor/bubble_stream.svg", UNIT_PX)))
	for id: String in TROPHIES:
		shelf.append(_trim(_svg_file(SRC + "trophies/" + id + ".svg", UNIT_PX)))
	var band_h: int = 440
	var x: int = w
	for img: Image in shelf:
		if x + img.get_width() > w - 16:
			if x != w:
				y += band_h
			_gradient(canvas, Rect2i(0, y, w, band_h), WATER_TOP, WATER_BOTTOM)
			canvas.fill_rect(Rect2i(0, y + 360, w, band_h - 360), SAND)
			x = 16
		_put(canvas, img, Vector2i(x, y + 390 - img.get_height()))
		x += img.get_width() + 16
	y += band_h

	# Band B: every decor item and trophy on a card (232 x 280, picture fitted in 180), plus the
	# locked-trophy treatment (RGB set to navy, alpha kept, m4-design 13.1 item 7).
	var cards: Array[String] = []
	for id: String in DECOR:
		cards.append("decor/" + id)
	for id: String in TROPHIES:
		cards.append("trophies/" + id)
	var col: int = 0
	var row_y: int = y + 20
	canvas.fill_rect(Rect2i(0, y, w, 4 * 300 + 40), CREAM)
	for i: int in cards.size() + 2:
		var cx: int = 20 + col * 260
		canvas.fill_rect(Rect2i(cx, row_y, 232, 280), NAVY)
		canvas.fill_rect(Rect2i(cx + 6, row_y + 6, 220, 268), CARD)
		var pic: Image
		# Water items (white bubbles, a glow) get a water disc behind them on the card, so they read on the
		# cream card (round 1, director fix 2; the UI needs the same, see review/README.md).
		if i < cards.size() and WATER_DECOR.has(cards[i].trim_prefix("decor/")):
			_disc(canvas, Vector2i(cx + 116, row_y + 110), 96, WATER_TOP, WATER_BOTTOM)
		if i < cards.size():
			pic = _fit(_text(SRC + cards[i] + ".svg"), 180)
		else:
			pic = _navy(_fit(_text(SRC + "trophies/" + TROPHIES[3 + i - cards.size()] + ".svg"), 180))
		_put(canvas, pic, Vector2i(cx + 116 - pic.get_width() / 2, row_y + 110 - pic.get_height() / 2))
		col += 1
		if col == 6:
			col = 0
			row_y += 300
	y += 4 * 300 + 40

	# Band C: the four backdrops at 0.35 with the frame over them.
	canvas.fill_rect(Rect2i(0, y, w, 440), SCREEN)
	x = 40
	var frame_small: Image = _svg_file(SRC + "frame/tank_frame.svg", 0.35)
	for id: String in BACKDROPS:
		_put(canvas, _svg_file(SRC + "backdrops/" + id + ".svg", 0.35), Vector2i(x, y + 20))
		_put(canvas, frame_small, Vector2i(x, y + 20))
		x += 380
	y += 440

	# Band D: UI icons. One-colour at 128 and 48 on cream; colour glyphs at 128 and 48 on cream and on deep.
	canvas.fill_rect(Rect2i(0, y, w, 240), CREAM)
	x = 16
	for id: String in MONO_ICONS:
		_put(canvas, _svg_file(ICON_SRC + id + ".svg", 1.0), Vector2i(x, y + 10))
		_put(canvas, _svg_file(ICON_SRC + id + ".svg", 48.0 / 128.0), Vector2i(x + 40, y + 160))
		x += 156
	y += 240
	canvas.fill_rect(Rect2i(0, y, w / 2, 240), CREAM)
	canvas.fill_rect(Rect2i(w / 2, y, w / 2, 240), DEEP)
	x = 16
	for id: String in COLOUR_ICONS:
		_put(canvas, _svg_file(ICON_SRC + id + ".svg", 1.0), Vector2i(x, y + 10))
		_put(canvas, _svg_file(ICON_SRC + id + ".svg", 48.0 / 128.0), Vector2i(x + 40, y + 160))
		_put(canvas, _svg_file(ICON_SRC + id + ".svg", 1.0), Vector2i(w / 2 + x, y + 10))
		x += 190
	_put(canvas, _svg_file(ICON_SRC + "in_tank_dot.svg", 1.0), Vector2i(x, y + 50))
	y += 240

	# Band E: the Watch button (plate stretched to 600 x 136 as a 9-patch, ad icon at 72, reward glyph at 72)
	# on deep water and on cream; the leaderboard button at 136; the menu Aquarium icon on a 220 x 140 plate.
	canvas.fill_rect(Rect2i(0, y, w, 380), DEEP)
	canvas.fill_rect(Rect2i(0, y + 190, w, 190), CREAM)
	var plate: Image = _nine(_svg_file(ICON_SRC + "watch_button_plate.svg", 1.0), 600, 136, 56, 40)
	for k: int in 2:
		var py: int = y + 26 + k * 190
		_put(canvas, plate, Vector2i(40, py))
		_put(canvas, _svg_file(ICON_SRC + "ad_watch.svg", 72.0 / 128.0), Vector2i(90, py + 24))
		_put(canvas, _svg_file(ICON_SRC + ("revive.svg" if k == 0 else "chest.svg"), 72.0 / 128.0), Vector2i(500, py + 24))
		_put(canvas, _svg_file(ICON_SRC + "leaderboard_button.svg", 1.0), Vector2i(700, py))
	var menu_plate: Image = Image.create(220, 140, false, Image.FORMAT_RGBA8)
	menu_plate.fill(NAVY)
	menu_plate.fill_rect(Rect2i(6, 6, 208, 128), CREAM)
	_put(canvas, menu_plate, Vector2i(900, y + 220))
	_put(canvas, _svg_file(ICON_SRC + "menu_aquarium.svg", 96.0 / 128.0), Vector2i(962, y + 226))
	y += 380

	# Band F: the L1 candidates (rejected B next to chosen A) at 128 and 48.
	canvas.fill_rect(Rect2i(0, y, w, 240), CREAM)
	var pairs: Array[Array] = [
		["menu_aquarium", "menu_aquarium_b_bowl"],
		["leaderboard_cup", "leaderboard_cup_b_plain"],
		["revive", "revive_b_heart"],
	]
	x = 40
	for pair: Array in pairs:
		_put(canvas, _svg_file(ICON_SRC + str(pair[0]) + ".svg", 1.0), Vector2i(x, y + 16))
		_put(canvas, _svg_file(SRC + "review/candidates/" + str(pair[1]) + ".svg", 1.0), Vector2i(x + 150, y + 16))
		_put(canvas, _svg_file(ICON_SRC + str(pair[0]) + ".svg", 48.0 / 128.0), Vector2i(x + 40, y + 170))
		_put(canvas, _svg_file(SRC + "review/candidates/" + str(pair[1]) + ".svg", 48.0 / 128.0), Vector2i(x + 190, y + 170))
		x += 520
	y += 240

	canvas.crop(w, y)
	_save(canvas, OUT_REVIEW + "review_sheet.png")


# ----------------------------------------------------------------------------------------- mock tank

## The aquarium screen's tank at 1080 x 1920 base (m4-design 4.1): tank x 64..1016, y 170..1300, cropped to
## 1080 x 1400. The given backdrop, 5 items, 3 residents at aquarium_resident_scale 0.6 on their lanes (2.3).
func _mock_tank(backdrop: String, out_name: String) -> void:
	var canvas: Image = Image.create(1080, 1400, false, Image.FORMAT_RGBA8)
	canvas.fill(SCREEN)
	var origin: Vector2i = Vector2i(64, 170)
	_put(canvas, _svg_file(SRC + "backdrops/" + backdrop + ".svg", 1.0), origin)
	# Water decor glow first (behind everything but the backdrop).
	var jelly_text: String = _text(SRC + "decor/glow_jelly.svg")
	_place(canvas, _svg(_hide(jelly_text, ["lamp"]), UNIT_PX), origin, Vector2(800.0, 260.0), WATER_PIVOT)
	# Residents (layer 2), larger behind smaller: dolphin s8, turtle s6, clownfish s4.
	var water_h: float = SAND_TOP
	for entry: Array in [["dolphin", 8, 256], ["turtle", 6, 170], ["clownfish", 4, 108]]:
		var s: int = int(entry[1])
		var lane: float = (12.0 + float(s - 1) * (78.0 - 12.0) / 10.0) / 100.0 * water_h
		var sx: float = float((s * 9) % 100) / 100.0 * TANK_W
		_resident(canvas, str(entry[0]), float(int(entry[2])) * 0.6, origin + Vector2i(int(sx), int(lane)))
	# Water decor (layer 3).
	_place(canvas, _svg(_hide(jelly_text, ["glow"]), UNIT_PX), origin, Vector2(800.0, 260.0), WATER_PIVOT)
	# Floor decor (layer 4) on the sand at y 1050, then one trophy (layer 5).
	var floor_y: float = 1050.0
	for item: Array in [["decor/kelp", 110.0], ["decor/coral_castle", 380.0], ["decor/starfish", 600.0], ["decor/brain_coral", 790.0]]:
		_place(canvas, _svg_file(SRC + str(item[0]) + ".svg", UNIT_PX), origin, Vector2(float(item[1]), floor_y), FLOOR_PIVOT)
	_place(canvas, _svg_file(SRC + "trophies/trophy_4.svg", UNIT_PX), origin, Vector2(690.0, floor_y + 30.0), FLOOR_PIVOT)
	_put(canvas, _svg_file(SRC + "frame/tank_frame.svg", 1.0), origin)
	_save(canvas, OUT_REVIEW + out_name)


## Draws a 512-canvas decor image so that its pivot lands on `at` (tank coordinates).
func _place(canvas: Image, img: Image, origin: Vector2i, at: Vector2, pivot: Vector2) -> void:
	var offset: Vector2 = at - pivot * UNIT_PX
	_put(canvas, img, origin + Vector2i(int(round(offset.x)), int(round(offset.y))))


## Draws a creature as the engine does (bubble_back, base, bubble_front, eyes_open), centred, at the given
## collider diameter in px (sprite = 512 x collider / 400, style sheet 8).
func _resident(canvas: Image, species: String, collider_px: float, centre: Vector2i) -> void:
	var size: int = int(round(512.0 * collider_px / 400.0))
	for layer: String in ["bubble_back", "base", "bubble_front", "eyes_open"]:
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(CREATURES + species + "_" + layer + ".png"))
		if img == null:
			push_error("export_m4: cannot read creature %s %s" % [species, layer])
			_errors += 1
			return
		img.convert(Image.FORMAT_RGBA8)
		img.resize(size, size, Image.INTERPOLATE_LANCZOS)
		_put(canvas, img, centre - img.get_size() / 2)


# ------------------------------------------------------------------------------------------- helpers

func _text(path: String) -> String:
	var t: String = FileAccess.get_file_as_string(path)
	if t.is_empty():
		push_error("export_m4: cannot read %s" % path)
		_errors += 1
	return t


func _svg_file(path: String, scale: float) -> Image:
	return _svg(_text(path), scale)


func _svg(text: String, scale: float) -> Image:
	var img: Image = Image.new()
	var err: Error = img.load_svg_from_string(text, scale)
	if err != OK:
		push_error("export_m4: svg failed (%s)" % error_string(err))
		_errors += 1
		img = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	return img


## Hides the top-level groups `<g id="...">` named in `ids` (the creature exporter's method).
func _hide(text: String, ids: Array) -> String:
	var result: String = text
	for id: Variant in ids:
		var tag: String = '<g id="%s"' % str(id)
		if not result.contains(tag):
			push_error("export_m4: no group %s" % str(id))
			_errors += 1
			continue
		result = result.replace(tag, tag + ' style="display:none"')
	return result


func _trim(img: Image) -> Image:
	var r: Rect2i = img.get_used_rect()
	if r.size.x == 0:
		return img
	return img.get_region(r)


## Renders an SVG so that its painted area fits a box of `box` px, trimmed.
func _fit(text: String, box: int) -> Image:
	var full: Image = _trim(_svg(text, 1.0))
	var k: float = float(box) / float(max(full.get_width(), full.get_height()))
	return _trim(_svg(text, k))


## The locked-card look: RGB set to navy, alpha kept (style sheet 20.6 advice, m4-design 13.1 item 7).
func _navy(img: Image) -> Image:
	for py: int in img.get_height():
		for px: int in img.get_width():
			var c: Color = img.get_pixel(px, py)
			img.set_pixel(px, py, Color(NAVY.r, NAVY.g, NAVY.b, c.a))
	return img


## Stretches a 9-patch image to w x h with the given horizontal and vertical margins.
func _nine(src: Image, w: int, h: int, mx: int, my: int) -> Image:
	var out: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var sw: int = src.get_width()
	var sh: int = src.get_height()
	var xs: Array[Array] = [[0, mx, 0, mx], [mx, sw - 2 * mx, mx, w - 2 * mx], [sw - mx, mx, w - mx, mx]]
	var ys: Array[Array] = [[0, my, 0, my], [my, sh - 2 * my, my, h - 2 * my], [sh - my, my, h - my, my]]
	for cx: Array in xs:
		for cy: Array in ys:
			var part: Image = src.get_region(Rect2i(int(cx[0]), int(cy[0]), int(cx[1]), int(cy[1])))
			part.resize(int(cx[3]), int(cy[3]), Image.INTERPOLATE_BILINEAR)
			out.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(int(cx[2]), int(cy[2])))
	return out


func _gradient(canvas: Image, rect: Rect2i, top: Color, bottom: Color) -> void:
	for row: int in rect.size.y:
		var t: float = float(row) / float(max(1, rect.size.y - 1))
		canvas.fill_rect(Rect2i(rect.position.x, rect.position.y + row, rect.size.x, 1), top.lerp(bottom, t))


## A filled disc with a vertical gradient (top to bottom), row by row, no anti-aliasing at the edge beyond
## whole pixels; deterministic. Used as the water disc behind water items on a card.
func _disc(canvas: Image, centre: Vector2i, r: int, top: Color, bottom: Color) -> void:
	for dy: int in range(-r, r + 1):
		var half: int = int(floor(sqrt(float(r * r - dy * dy))))
		var t: float = float(dy + r) / float(2 * r)
		canvas.fill_rect(Rect2i(centre.x - half, centre.y + dy, 2 * half + 1, 1), top.lerp(bottom, t))


func _put(canvas: Image, img: Image, at: Vector2i) -> void:
	canvas.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at)


func _save(img: Image, res_path: String) -> void:
	var err: Error = img.save_png(ProjectSettings.globalize_path(res_path))
	if err != OK:
		push_error("export_m4: cannot write %s (%s)" % [res_path, error_string(err)])
		_errors += 1
		return
	_written += 1
