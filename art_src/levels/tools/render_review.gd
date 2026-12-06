extends SceneTree
## SOU-156 (M3-05) task-local review renderer. Artwork production script (game-artist, kind 3):
## deterministic, no network, reads only SVG/PNG files of this repository and writes only two PNG files
## into res://art_src/levels/review/. Never loaded by the game.
##
## Run from the repository root (needs Board approval for game-artist; the permission layer refused it
## in SOU-156):
##   godot --headless --path . --script res://art_src/levels/tools/render_review.gd
##
## Writes:
##   art_src/levels/review/review_sheet.png        every item of m3-design 14.1 (1 to 12), at display size
##   art_src/levels/review/art_check_pair_1080.png the hungry shark (glide and bite) next to the size-9 Shark,
##                                                 1080 px wide, at game scale

const OUT_DIR: String = "res://art_src/levels/review/"
const SRC: String = "res://art_src/levels/"
const CREATURES: String = "res://assets/creatures/"

const CREAM: Color = Color("#FFF3D6")
const SAND: Color = Color("#FBEFD5")
const WATER_TOP: Color = Color("#7EE0DB")
const WATER_BOTTOM: Color = Color("#2E9FA8")
const DEEP: Color = Color("#0E4FA6")
const DIM: Color = Color("#1B2A4A")
const MARKER: String = "#D03FF0"
const MARKER_CANDIDATES: Array[String] = ["#D03FF0", "#8B5CF6", "#B8F23A"]

const ICONS: Array[String] = [
	"icons/rule_tide.svg", "icons/rule_current.svg", "icons/rule_tilt.svg", "icons/rule_timer.svg",
	"icons/rule_shark.svg", "icons/goal_score.svg", "icons/goal_survive.svg", "icons/goal_drops.svg",
	"icons/menu_levels.svg", "gift/gift_ribbon.svg", "gift/gift_sparkle.svg",
]
const STARS: Array[String] = [
	"stars/star_clear_filled.svg", "stars/star_clear_empty.svg",
	"stars/star_no_powerups_filled.svg", "stars/star_no_powerups_empty.svg",
	"stars/star_calm_water_filled.svg", "stars/star_calm_water_empty.svg",
]
const NODES: Array[String] = [
	"nodes/level_node_locked.svg", "nodes/level_node_open.svg", "nodes/level_node_cleared.svg",
]
const TIERS: Array[String] = [
	"tiers/tier_header_1_shallows.svg", "tiers/tier_header_2_sandbar.svg",
	"tiers/tier_header_3_tide_pools.svg", "tiers/tier_header_4_open_water.svg",
	"tiers/tier_header_5_kelp_reef.svg", "tiers/tier_header_6_the_deep.svg",
]


func _init() -> void:
	var ok: bool = _review_sheet() and _art_check_pair()
	quit(0 if ok else 1)


# ---------------------------------------------------------------------------------------------- sheet

func _review_sheet() -> bool:
	var w: int = 1600
	var h: int = 3000
	var canvas: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	canvas.fill(SAND)
	var y: int = 0

	# Band A: game layer on pool water (items 1 to 4), 440 tall.
	_gradient(canvas, Rect2i(0, y, w, 440), WATER_TOP, WATER_BOTTOM)
	var bite_text: String = _text(SRC + "shark/hungry_shark_bite.svg")
	_put(canvas, _svg_file(SRC + "shark/hungry_shark_glide.svg", 360.0 / 512.0), Vector2i(20, y + 30))
	_put(canvas, _svg_text(bite_text, 360.0 / 512.0), Vector2i(400, y + 20))
	var closed_text: String = bite_text.replace("<g id=\"mouth_open\">", "<g id=\"mouth_open\" style=\"display:none\">")
	closed_text = closed_text.replace("<g id=\"mouth_closed\" style=\"display:none\">", "<g id=\"mouth_closed\">")
	_put(canvas, _svg_text(closed_text, 240.0 / 512.0), Vector2i(780, y + 20))
	var burp: String = SRC + "shark/hungry_shark_burp_bubble.svg"
	_put(canvas, _svg_file(burp, 1.0), Vector2i(20, y + 240))
	_put(canvas, _svg_file(burp, 0.45), Vector2i(100, y + 260))
	_put(canvas, _svg_file(burp, 0.2), Vector2i(140, y + 270))
	# Marker: chosen colour at full size, then on a plankton and a clownfish at game scale.
	var marker_text: String = _text(SRC + "shark/hungry_shark_marker.svg")
	_put(canvas, _svg_text(marker_text, 1.0), Vector2i(1040, y + 10))
	_piece(canvas, "plankton", 48, Vector2i(1360, y + 90))
	_put_centered(canvas, _svg_text(marker_text, (24.0 + 10.0) / 108.0), Vector2i(1360, y + 90))
	_piece(canvas, "clownfish", 108, Vector2i(1360, y + 290))
	_put_centered(canvas, _svg_text(marker_text, (54.0 + 10.0) / 108.0), Vector2i(1360, y + 290))
	# Marker colour candidates (L1): chosen, violet, lime, each on a shrimp at game scale.
	var cx: int = 220
	for c: String in MARKER_CANDIDATES:
		_piece(canvas, "shrimp", 64, Vector2i(cx, y + 370))
		_put_centered(canvas, _svg_text(marker_text.replace(MARKER, c), (32.0 + 10.0) / 108.0), Vector2i(cx, y + 370))
		cx += 110
	# Current: 1, 2 and 3 chevrons (step 96) and the flipped single, plus streaks.
	var chev: Image = _svg_file(SRC + "current/current_chevron.svg", 1.0)
	for i: int in 3:
		_put(canvas, chev, Vector2i(560 + i * 96, y + 290))
	var flipped: Image = chev.duplicate() as Image
	flipped.flip_x()
	_put(canvas, flipped, Vector2i(900, y + 290))
	var streak: String = SRC + "current/current_streak.svg"
	_put(canvas, _svg_file(streak, 1.0), Vector2i(560, y + 250))
	_put(canvas, _svg_file(streak, 0.6), Vector2i(680, y + 258))
	y += 440

	# Band B: one-colour icons and gift glyphs at 128 and 48 on cream (items 5, 6, 11, 12).
	canvas.fill_rect(Rect2i(0, y, w, 260), CREAM)
	var x: int = 20
	for p: String in ICONS:
		_put(canvas, _svg_file(SRC + p, 1.0), Vector2i(x, y + 16))
		_put(canvas, _svg_file(SRC + p, 48.0 / 128.0), Vector2i(x + 40, y + 180))
		x += 142
	y += 260

	# Band C: stars at 96 and 48 (item 7), on cream and on the deep panel colour.
	canvas.fill_rect(Rect2i(0, y, w / 2, 220), CREAM)
	canvas.fill_rect(Rect2i(w / 2, y, w / 2, 220), DEEP)
	x = 20
	for p: String in STARS:
		_put(canvas, _svg_file(SRC + p, 96.0 / 128.0), Vector2i(x, y + 12))
		_put(canvas, _svg_file(SRC + p, 48.0 / 128.0), Vector2i(x + 24, y + 140))
		x += 128
	x = w / 2 + 20
	for p: String in STARS:
		_put(canvas, _svg_file(SRC + p, 96.0 / 128.0), Vector2i(x, y + 12))
		x += 120
	y += 220

	# Band D: level nodes at 136 with the finale ring on an open node, and three 48 px stars under one.
	canvas.fill_rect(Rect2i(0, y, w, 300), CREAM)
	x = 40
	for p: String in NODES:
		_put(canvas, _svg_file(SRC + p, 1.0), Vector2i(x, y + 40))
		x += 200
	_put(canvas, _svg_file(SRC + "nodes/level_node_open.svg", 1.0), Vector2i(x + 20, y + 40))
	_put(canvas, _svg_file(SRC + "nodes/level_node_finale_ring.svg", 1.0), Vector2i(x, y + 18))
	var sx: int = 440
	for p: String in ["stars/star_clear_filled.svg", "stars/star_no_powerups_filled.svg", "stars/star_calm_water_empty.svg"]:
		_put(canvas, _svg_file(SRC + p, 48.0 / 128.0), Vector2i(sx, y + 190))
		sx += 52
	y += 300

	# Band E: the six tier headers at 952 x 160 (item 9).
	canvas.fill_rect(Rect2i(0, y, w, 6 * 176 + 16), CREAM)
	for i: int in TIERS.size():
		_put(canvas, _svg_file(SRC + TIERS[i], 1.0), Vector2i(20, y + 16 + i * 176))
	y += 6 * 176 + 16

	# Band F: win ribbons over the star burst on the dimmed pool (item 10).
	canvas.fill_rect(Rect2i(0, y, w, 520), DIM)
	var burst: Image = _svg_file(SRC + "result/star_burst.svg", 0.75)
	_put(canvas, burst, Vector2i(400 - 240, y + 20))
	_put(canvas, _svg_file(SRC + "result/ribbon_level_clear.svg", 1.0), Vector2i(40, y + 160))
	_put(canvas, burst, Vector2i(1200 - 240, y + 20))
	_put(canvas, _svg_file(SRC + "result/ribbon_climb_complete.svg", 1.0), Vector2i(840, y + 160))
	y += 520

	canvas.crop(w, y)
	return _save(canvas, "review_sheet.png")


# ---------------------------------------------------------------------------------- art-check pair

func _art_check_pair() -> bool:
	var w: int = 1080
	var h: int = 860
	var canvas: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	_gradient(canvas, Rect2i(0, 0, w, h), WATER_TOP, WATER_BOTTOM)
	# Left: the size-9 Shark creature at game scale (collider 310 px, sprite 512 x 0.775 = 397 px).
	_piece(canvas, "shark", 310, Vector2i(250, 470))
	# Right: the hungry shark glide (360 x 169, 35 % navy) and the bite pose (360 x 360).
	_put(canvas, _svg_file(SRC + "shark/hungry_shark_glide.svg", 360.0 / 512.0), Vector2i(620, 120))
	_put(canvas, _svg_file(SRC + "shark/hungry_shark_bite.svg", 360.0 / 512.0), Vector2i(620, 400))
	return _save(canvas, "art_check_pair_1080.png")


# --------------------------------------------------------------------------------------- helpers

## Draws a chain creature as the engine does (bubble_back, base, bubble_front, eyes_open), centred,
## at the given collider diameter in px (sprite size = 512 x collider / 400, style sheet 8).
func _piece(canvas: Image, species: String, collider_px: int, centre: Vector2i) -> void:
	var size: int = int(round(512.0 * float(collider_px) / 400.0))
	for layer: String in ["bubble_back", "base", "bubble_front", "eyes_open"]:
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(CREATURES + species + "_" + layer + ".png"))
		img.convert(Image.FORMAT_RGBA8)
		img.resize(size, size, Image.INTERPOLATE_LANCZOS)
		_put_centered(canvas, img, centre)


func _gradient(canvas: Image, rect: Rect2i, top: Color, bottom: Color) -> void:
	for row: int in rect.size.y:
		var t: float = float(row) / float(max(1, rect.size.y - 1))
		canvas.fill_rect(Rect2i(rect.position.x, rect.position.y + row, rect.size.x, 1), top.lerp(bottom, t))


func _put(canvas: Image, img: Image, at: Vector2i) -> void:
	canvas.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at)


func _put_centered(canvas: Image, img: Image, centre: Vector2i) -> void:
	_put(canvas, img, centre - img.get_size() / 2)


func _text(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _svg_file(path: String, scale: float) -> Image:
	return _svg_text(_text(path), scale)


func _svg_text(text: String, scale: float) -> Image:
	var img: Image = Image.new()
	var err: Error = img.load_svg_from_string(text, scale)
	if err != OK:
		push_error("svg load failed")
	img.convert(Image.FORMAT_RGBA8)
	return img


func _save(img: Image, file_name: String) -> bool:
	var err: Error = img.save_png(ProjectSettings.globalize_path(OUT_DIR + file_name))
	return err == OK
