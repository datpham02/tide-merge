extends TestCase
## SOU-269 local probe: before / after pairs and a text check summary from the two renders.

const DIR: String = "res://.godot/sou269/"
const OUT: String = "res://art_src/review/SOU-269/"
const SHOTS: Array[String] = [
	"menu", "hud_endless", "hud_endless_fan", "hud_level", "game_over", "level_win", "level_fail",
	"start_card", "levels", "events", "shop", "book_list", "book_page", "aquarium", "skins", "ranking",
	"settings", "pause", "captions_combo", "captions_whale",
]
const SIZES: Array[String] = ["1080x1920", "1080x2400", "1440x1920"]
const RECT: String = "\\((-?\\d+),(-?\\d+) (\\d+)x(\\d+)\\)"


static func _screen_of(path: String) -> String:
	var parts: PackedStringArray = path.split("/", false)
	return "/".join(parts.slice(0, mini(3, parts.size())))


func _parse(phase: String) -> Dictionary:
	var by_shot: Dictionary = {}
	var re: RegEx = RegEx.create_from_string("^(?<shot>\\S+) \\| (?<path>\\S+) \\| '(?<text>.*)' size (?<size>\\d+) lines (?<lines>\\d+) \\| box " + RECT + " ink " + RECT + " \\| cap_centre-box_centre (?<dy>-?[\\d.]+)(?<na> \\(n/a\\))? \\| plate (?<plate>-|" + RECT + ")")
	for file: String in ["report_ui.txt", "report_hud.txt", "report_ui_rerun.txt"]:
		if not FileAccess.file_exists(DIR + phase + "/" + file):
			continue
		# A shot measured again in a later file (a rerun) replaces the earlier lines.
		var fresh: Dictionary = {}
		var text: String = FileAccess.get_file_as_string(DIR + phase + "/" + file)
		for line: String in text.split("\n", false):
			var m: RegExMatch = re.search(line)
			if m == null:
				continue
			var s: PackedStringArray = m.strings
			var entry: Dictionary = {
				"path": m.get_string("path"), "text": m.get_string("text"), "size": int(m.get_string("size")),
				"ink": Rect2(float(s[10]), float(s[11]), float(s[12]), float(s[13])),
				"dy": float(m.get_string("dy")), "centred": m.get_string("na") == "",
				"plate": Rect2(float(s[17]), float(s[18]), float(s[19]), float(s[20])) if m.get_string("plate") != "-" else Rect2(),
			}
			var shot: String = m.get_string("shot")
			if not fresh.has(shot):
				fresh[shot] = true
				by_shot[shot] = []
			(by_shot[shot] as Array).append(entry)
	return by_shot


func _check(entries: Array) -> Dictionary:
	# The top screen draws last: keep its texts only.
	var top: String = _screen_of(str((entries[-1] as Dictionary)["path"]))
	var mine: Array = entries.filter(func(e: Dictionary) -> bool: return _screen_of(str(e["path"])) == top)
	var flags: PackedStringArray = []
	var max_dy: float = 0.0
	var sum_dy: float = 0.0
	var n_dy: int = 0
	for i: int in mine.size():
		var e: Dictionary = mine[i]
		var ink: Rect2 = e["ink"]
		var plate: Rect2 = e["plate"]
		if plate.size.x > 0.0 and (ink.position.x < plate.position.x or ink.end.x > plate.end.x):
			flags.append("'%s' leaves its plate sideways" % e["text"])
		if e["centred"]:
			var em: float = float(e["dy"]) / float(e["size"])
			sum_dy += em
			n_dy += 1
			if absf(em) > absf(max_dy):
				max_dy = em
		for j: int in range(i + 1, mine.size()):
			var o: Dictionary = mine[j]
			var common: Rect2 = ink.intersection(o["ink"])
			if common.get_area() > 4.0:
				flags.append("'%s' overlaps '%s'" % [e["text"], o["text"]])
	return {"top": top, "count": mine.size(), "flags": flags, "max_dy": max_dy, "mean_dy": sum_dy / maxf(1.0, float(n_dy))}


func _pair(shot: String, size: String) -> void:
	var before: Image = Image.load_from_file(ProjectSettings.globalize_path(DIR + "before/%s_%s.png" % [shot, size]))
	var after: Image = Image.load_from_file(ProjectSettings.globalize_path(DIR + "after/%s_%s.png" % [shot, size]))
	if before == null or after == null:
		return
	# The HUD and the captions fill a band of the screen: show that band at full size.
	var band: Vector2i = Vector2i.ZERO
	if shot.begins_with("hud"):
		band = Vector2i(0, 640)
	elif shot == "captions_combo":
		band = Vector2i(560, 1100)
	elif shot == "captions_whale":
		band = Vector2i(960, 1240)
	if band != Vector2i.ZERO:
		before = before.get_region(Rect2i(0, band.x, before.get_width(), band.y - band.x))
		after = after.get_region(Rect2i(0, band.x, after.get_width(), band.y - band.x))
		var gap_band: int = 12
		var out_band: Image = Image.create(before.get_width() * 2 + gap_band, before.get_height(), false, Image.FORMAT_RGB8)
		out_band.fill(Color.WHITE)
		before.convert(Image.FORMAT_RGB8)
		after.convert(Image.FORMAT_RGB8)
		out_band.blit_rect(before, Rect2i(Vector2i.ZERO, before.get_size()), Vector2i.ZERO)
		out_band.blit_rect(after, Rect2i(Vector2i.ZERO, after.get_size()), Vector2i(before.get_width() + gap_band, 0))
		out_band.save_jpg(ProjectSettings.globalize_path(OUT + "%s_%s.jpg" % [shot, size]), 0.86)
		return
	var w: int = before.get_width() / 2
	var h: int = before.get_height() / 2
	before.resize(w, h, Image.INTERPOLATE_LANCZOS)
	after.resize(w, h, Image.INTERPOLATE_LANCZOS)
	var gap: int = 12
	var out: Image = Image.create(w * 2 + gap, h, false, Image.FORMAT_RGB8)
	out.fill(Color.WHITE)
	before.convert(Image.FORMAT_RGB8)
	after.convert(Image.FORMAT_RGB8)
	out.blit_rect(before, Rect2i(0, 0, w, h), Vector2i.ZERO)
	out.blit_rect(after, Rect2i(0, 0, w, h), Vector2i(w + gap, 0))
	out.save_jpg(ProjectSettings.globalize_path(OUT + "%s_%s.jpg" % [shot, size]), 0.86)


func test_probe_summary() -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var before: Dictionary = _parse("before")
	var after: Dictionary = _parse("after")
	var lines: PackedStringArray = []
	for shot: String in SHOTS:
		for size: String in SIZES:
			var key: String = "%s_%s" % [shot, size]
			_pair(shot, size)
			for phase: String in ["before", "after"]:
				var data: Dictionary = before if phase == "before" else after
				if not data.has(key):
					lines.append("%s %s: no text measured" % [key, phase])
					continue
				var c: Dictionary = _check(data[key])
				lines.append("%s %-6s texts %2d | cap centre vs box centre: mean %+.3f em, worst %+.3f em | %s" % [
					key, phase, c["count"], c["mean_dy"], c["max_dy"], "; ".join(c["flags"]) if not (c["flags"] as PackedStringArray).is_empty() else "no flag"])
	var f: FileAccess = FileAccess.open(ProjectSettings.globalize_path(OUT + "text_checks.txt"), FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	return true
