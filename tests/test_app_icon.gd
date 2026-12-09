extends TestCase
## The app icon (SOU-200): both Android presets and the project icon point at
## the Board's icon (SOU-196) in assets/app_icon_v2/board_final/, every path
## exists and loads, and the monochrome layer is set. See docs/build/android.md,
## "App icon".

const PRESETS_PATH: String = "res://export_presets.cfg"
const ICON_DIR: String = "res://assets/app_icon_v2/board_final/"
const ANDROID_PRESETS: Array[String] = ["Android", "Android Release"]

## Preset key -> [expected file, expected square size in px].
const LAUNCHER_ICONS: Dictionary = {
	"launcher_icons/main_192x192": ["legacy_192.png", 192],
	"launcher_icons/adaptive_foreground_432x432": ["foreground.svg", 432],
	"launcher_icons/adaptive_background_432x432": ["background_432.png", 432],
	"launcher_icons/adaptive_monochrome_432x432": ["monochrome.svg", 432],
}
const PROJECT_ICON: String = "store_512.png"
const PROJECT_ICON_SIZE: int = 512


## Options section of every Android preset, by preset name.
func _android_options() -> Dictionary:
	var cfg := ConfigFile.new()
	var err: Error = cfg.load(PRESETS_PATH)
	assert_eq(err, OK, "export_presets.cfg parses")
	var found: Dictionary = {}
	for section: String in cfg.get_sections():
		if not section.begins_with("preset.") or section.ends_with(".options"):
			continue
		if str(cfg.get_value(section, "platform", "")) != "Android":
			continue
		var name: String = str(cfg.get_value(section, "name", ""))
		var options: String = section + ".options"
		var values: Dictionary = {}
		if cfg.has_section(options):
			for key: String in cfg.get_section_keys(options):
				values[key] = cfg.get_value(options, key)
		found[name] = values
	return found


## The file at `path` exists, loads as a texture through the import and as a
## raw image (the exporter reads the file itself), and is `size` px square.
func _check_icon(path: String, size: int, label: String) -> void:
	assert_true(FileAccess.file_exists(path), "%s: %s exists" % [label, path])
	assert_true(ResourceLoader.exists(path), "%s: %s is imported" % [label, path])
	var texture: Texture2D = load(path) as Texture2D
	assert_not_null(texture, "%s: %s loads as a texture" % [label, path])
	if texture != null:
		assert_eq(Vector2i(texture.get_width(), texture.get_height()), Vector2i(size, size), "%s: texture size" % label)
	var image: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
	assert_not_null(image, "%s: %s loads as an image" % [label, path])
	if image != null:
		assert_true(not image.is_empty(), "%s: image has pixels" % label)
		assert_eq(image.get_size(), Vector2i(size, size), "%s: image size" % label)


func test_both_android_presets_exist() -> bool:
	var presets: Dictionary = _android_options()
	for name: String in ANDROID_PRESETS:
		assert_true(presets.has(name), "Android preset '%s' exists" % name)
	assert_eq(presets.size(), ANDROID_PRESETS.size(), "number of Android presets")
	return true


func test_launcher_icons_point_at_board_final() -> bool:
	var presets: Dictionary = _android_options()
	for name: String in presets:
		var options: Dictionary = presets[name]
		for key: String in LAUNCHER_ICONS:
			var expected: String = ICON_DIR + str(LAUNCHER_ICONS[key][0])
			assert_eq(str(options.get(key, "")), expected, "%s %s" % [name, key])
	return true


func test_every_launcher_icon_exists_and_loads() -> bool:
	var presets: Dictionary = _android_options()
	assert_true(not presets.is_empty(), "at least one Android preset")
	for name: String in presets:
		var options: Dictionary = presets[name]
		for key: String in LAUNCHER_ICONS:
			var path: String = str(options.get(key, ""))
			assert_true(not path.is_empty(), "%s %s is set" % [name, key])
			if not path.is_empty():
				_check_icon(path, int(LAUNCHER_ICONS[key][1]), "%s %s" % [name, key])
	return true


func test_monochrome_layer_is_set() -> bool:
	var presets: Dictionary = _android_options()
	for name: String in presets:
		var path: String = str(presets[name].get("launcher_icons/adaptive_monochrome_432x432", ""))
		assert_true(not path.is_empty(), "%s: monochrome layer is set" % name)
		assert_true(FileAccess.file_exists(path), "%s: monochrome file exists" % name)
	return true


func test_project_icon_exists_and_loads() -> bool:
	var path: String = str(ProjectSettings.get_setting("application/config/icon", ""))
	assert_eq(path, ICON_DIR + PROJECT_ICON, "application/config/icon")
	if not path.is_empty():
		_check_icon(path, PROJECT_ICON_SIZE, "project icon")
	return true
