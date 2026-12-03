extends SceneTree
## Creature export tool (SOU-110). Rasterises each `art_src/creatures/<species>.svg`
## into the five 512x512 PNG layers the game draws (style sheet section 12):
##   <species>_bubble_back.png   = group `bubble_back`
##   <species>_base.png          = groups `details_back` + `body` + `details`
##   <species>_bubble_front.png  = group `bubble_front`
##   <species>_eyes_open.png     = group `eyes_open`
##   <species>_eyes_closed.png   = group `eyes_closed`
## The hidden `collider` group is never exported. Every layer shares the 512
## canvas and the pivot (256, 256), so the engine overlays them exactly.
##
## Run from the repository root, then re-import so the `.import` sidecars pick
## up the new pixels:
##   godot --headless --path . --script res://tools/export_creatures.gd
##   godot --headless --path . --import
## The tool is re-runnable: it overwrites the PNGs and leaves the committed
## `.import` files (mipmaps on, no compression) alone. Exit code 1 on any error.

const SOURCE_DIR: String = "res://art_src/creatures/"
const OUTPUT_DIR: String = "res://assets/creatures/"
const CANVAS_SIZE: int = 512

## Every top-level layer group of a creature file, in draw order.
const LAYER_GROUPS: Array[String] = [
	"bubble_back", "details_back", "body", "details",
	"bubble_front", "eyes_open", "eyes_closed", "collider",
]

## Output suffix -> the groups that stay visible in that export.
const EXPORTS: Dictionary = {
	"bubble_back": ["bubble_back"],
	"base": ["details_back", "body", "details"],
	"bubble_front": ["bubble_front"],
	"eyes_open": ["eyes_open"],
	"eyes_closed": ["eyes_closed"],
}

const HIDDEN_STYLE: String = ' style="display:none"'

var _errors: int = 0
var _written: int = 0


func _initialize() -> void:
	var species_files: PackedStringArray = _list_svgs()
	if species_files.is_empty():
		push_error("export_creatures: no SVG found in %s" % SOURCE_DIR)
		_errors += 1
	var make_err: Error = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	if make_err != OK:
		push_error("export_creatures: cannot create %s (%s)" % [OUTPUT_DIR, error_string(make_err)])
		_errors += 1
	for file_name: String in species_files:
		_export_species(file_name.get_basename(), SOURCE_DIR + file_name)
	print("export_creatures: %d PNG written, %d error(s)" % [_written, _errors])
	quit(1 if _errors > 0 else 0)


func _list_svgs() -> PackedStringArray:
	var result: PackedStringArray = []
	var dir: DirAccess = DirAccess.open(SOURCE_DIR)
	if dir == null:
		return result
	for file_name: String in dir.get_files():
		if file_name.get_extension() == "svg":
			result.append(file_name)
	result.sort()
	return result


func _export_species(species: String, source_path: String) -> void:
	var svg_text: String = FileAccess.get_file_as_string(source_path)
	if svg_text.is_empty():
		push_error("export_creatures: cannot read %s" % source_path)
		_errors += 1
		return
	for group_id: String in LAYER_GROUPS:
		if not svg_text.contains('<g id="%s"' % group_id):
			push_error("export_creatures: %s has no group `%s`" % [source_path, group_id])
			_errors += 1
			return
	for suffix: String in EXPORTS.keys():
		var visible: Array = EXPORTS[suffix]
		var layer_svg: String = _isolate_groups(svg_text, visible)
		var image: Image = Image.new()
		var load_err: Error = image.load_svg_from_string(layer_svg, 1.0)
		if load_err != OK:
			push_error("export_creatures: %s layer %s failed to rasterise (%s)" % [species, suffix, error_string(load_err)])
			_errors += 1
			continue
		if image.get_width() != CANVAS_SIZE or image.get_height() != CANVAS_SIZE:
			push_error("export_creatures: %s layer %s is %dx%d, expected %dx%d" % [
				species, suffix, image.get_width(), image.get_height(), CANVAS_SIZE, CANVAS_SIZE])
			_errors += 1
			continue
		if image.is_invisible():
			push_error("export_creatures: %s layer %s rendered fully transparent" % [species, suffix])
			_errors += 1
			continue
		var out_path: String = "%s%s_%s.png" % [OUTPUT_DIR, species, suffix]
		var save_err: Error = image.save_png(out_path)
		if save_err != OK:
			push_error("export_creatures: cannot write %s (%s)" % [out_path, error_string(save_err)])
			_errors += 1
			continue
		_written += 1


## Returns the SVG with every top-level layer group hidden except `visible`.
## A group is toggled by rewriting the `style="display:none"` attribute of its
## opening tag; `<defs>` (clip paths) and everything else stay untouched.
func _isolate_groups(svg_text: String, visible: Array) -> String:
	var result: String = svg_text
	for group_id: String in LAYER_GROUPS:
		var open_tag_start: int = result.find('<g id="%s"' % group_id)
		if open_tag_start < 0:
			continue
		var open_tag_end: int = result.find(">", open_tag_start)
		var open_tag: String = result.substr(open_tag_start, open_tag_end - open_tag_start + 1)
		var new_tag: String = open_tag.replace(HIDDEN_STYLE, "")
		if not visible.has(group_id):
			new_tag = new_tag.insert(new_tag.length() - 1, HIDDEN_STYLE)
		result = result.substr(0, open_tag_start) + new_tag + result.substr(open_tag_end + 1)
	return result
