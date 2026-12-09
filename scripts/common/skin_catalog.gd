class_name SkinCatalog
extends RefCounted
## The skin catalogue of `data/skins.json` (m6-design.md 9.2, task M6-07): the
## items in file order, the categories (the chips of the Skins screen) and the
## numbers of its `checks` block. It only reads and answers; the rules (own,
## buy, equip, earn) are in `Skins`, the saved state in `ProgressStore`.
##
## The data checks of 9.2 (M6-AC-25 to AC-27) are here too: `data_errors()`
## checks the file alone, `art_errors()` checks the art folders that are in the
## build. A folder that is not in the build at all is listed by
## `missing_art()` instead: its skin has no card (6.3) and the game draws
## Classic in its place (C9), so a build without the art of one skin stays
## valid. A folder that exists must be complete: a set folder holds all 11
## `base` PNGs or the check fails (all 11 or nothing, C9).
##
## Every price and list comes from the file; nothing here repeats a value.

const PATH: String = "res://data/skins.json"

const CATEGORY_CREATURE_SET: String = "creature_set"
const CATEGORY_POOL_THEME: String = "pool_theme"
const CATEGORY_MERGE_EFFECT: String = "merge_effect"

const SOLD_DEFAULT: String = "default"
const SOLD_COINS: String = "coins"
const SOLD_EARNED: String = "earned"
## Reserved for a real-money option the Board has not decided (11): refused.
const SOLD_MONEY: String = "money"

## The earn rules this build can evaluate (5.3). Wave 2 adds `stars`, `tier`.
const RULE_BOOK_COMPLETE: String = "book_complete"
const RULE_EVENTS_CLEARED: String = "events_cleared"
const KNOWN_RULES: Array[String] = [RULE_BOOK_COMPLETE, RULE_EVENTS_CLEARED]

## The save key of the equipped skin of a category: "eq_" + its prefix
## without the underscore ("eq_cs", 8.1).
const EQUIP_KEY_PREFIX: String = "eq_"
## A set folder holds `<creature_id>` + this for each creature (4.2).
const BASE_SUFFIX: String = "_base.png"
const RES_PREFIX: String = "res://"
const SIDECAR_SUFFIXES: Array[String] = [".import", ".uid", ".remap"]

static var _default: SkinCatalog = null

var path: String = PATH
var version: int = 0
var _loaded: bool = false
var _items: Dictionary = {}
var _order: Array[String] = []
## Ids that appear more than once in the file (a data error; the first wins).
var _duplicates: Array[String] = []
var _categories: Array[Dictionary] = []
var _checks: Dictionary = {}


## The shipped catalogue, read once per run.
static func load_default() -> SkinCatalog:
	if _default == null:
		_default = SkinCatalog.load_from(PATH)
	return _default


## Reads `file_path`. A missing or unreadable file gives an empty catalogue
## (`is_loaded()` false) with an error in the log.
static func load_from(file_path: String) -> SkinCatalog:
	var catalog: SkinCatalog = SkinCatalog.new()
	catalog.path = file_path
	if not FileAccess.file_exists(file_path):
		push_error("SkinCatalog: no skin catalogue at %s" % file_path)
		return catalog
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(file_path))
	if not parsed is Dictionary:
		push_error("SkinCatalog: cannot read the skin catalogue %s" % file_path)
		return catalog
	catalog._ingest(parsed)
	return catalog


func is_loaded() -> bool:
	return _loaded


# --- Items -----------------------------------------------------------------------

## Every item id in file order (the card order within a chip, 3.3).
func ids() -> Array[String]:
	return _order.duplicate()


func has(skin_id: String) -> bool:
	return _items.has(skin_id)


## A copy of the item's row, {} for an unknown id.
func item(skin_id: String) -> Dictionary:
	return (_items.get(skin_id, {}) as Dictionary).duplicate(true)


func category_of(skin_id: String) -> String:
	return str(_row(skin_id).get("category", ""))


func name_of(skin_id: String) -> String:
	return str(_row(skin_id).get("name", ""))


func sold_for(skin_id: String) -> String:
	return str(_row(skin_id).get("sold_for", ""))


func is_default(skin_id: String) -> bool:
	return sold_for(skin_id) == SOLD_DEFAULT


func is_coin(skin_id: String) -> bool:
	return sold_for(skin_id) == SOLD_COINS


func is_earned(skin_id: String) -> bool:
	return sold_for(skin_id) == SOLD_EARNED


## The coin price; 0 for anything that is not sold for coins.
func price(skin_id: String) -> int:
	if not is_coin(skin_id):
		return 0
	return _int(_row(skin_id).get("price", 0))


func wave(skin_id: String) -> int:
	return _int(_row(skin_id).get("wave", 0))


## The earn rule of an earned item ("book_complete", "events_cleared"), "" otherwise.
func earn_rule(skin_id: String) -> String:
	var earn: Variant = _row(skin_id).get("earn", null)
	return str((earn as Dictionary).get("rule", "")) if earn is Dictionary else ""


## The `count` parameter of an earned item's rule, 0 when it has none.
func earn_count(skin_id: String) -> int:
	var earn: Variant = _row(skin_id).get("earn", null)
	return _int((earn as Dictionary).get("count", 0)) if earn is Dictionary else 0


func unlock_text(skin_id: String) -> String:
	return str(_row(skin_id).get("unlock_text", ""))


## The effect tints (hex strings) of a merge effect, empty for anything else.
func tints(skin_id: String) -> PackedStringArray:
	var result: PackedStringArray = []
	var value: Variant = _row(skin_id).get("tints", [])
	if value is Array:
		for tint: Variant in value:
			result.append(str(tint))
	return result


## The art folder (or file) as a loadable path: `res://` + the data's `art`;
## a path that already names a scheme (a test's `user://`) is kept. "" when the
## item has no art (Classic effect).
func art_path(skin_id: String) -> String:
	var art: String = str(_row(skin_id).get("art", ""))
	if art.is_empty() or art.contains("://"):
		return art
	return RES_PREFIX + art


## The coin-priced ids, in file order (one `own_<id>` key each, 8.1).
func coin_ids() -> Array[String]:
	return _ids_where(SOLD_COINS)


## The earned ids, in file order (one `seen_<id>` key each, 8.1).
func earned_ids() -> Array[String]:
	return _ids_where(SOLD_EARNED)


# --- Categories ------------------------------------------------------------------

## The category ids in chip order (3.3).
func category_ids() -> Array[String]:
	var result: Array[String] = []
	for category: Dictionary in _categories:
		result.append(str(category.get("id", "")))
	return result


func has_category(category: String) -> bool:
	return category_ids().has(category)


## The id prefix of a category ("cs_"), "" for an unknown one.
func prefix_of(category: String) -> String:
	for row: Dictionary in _categories:
		if str(row.get("id", "")) == category:
			return str(row.get("prefix", ""))
	return ""


## The `[skins]` key of a category's equipped skin ("eq_cs"), "" for an unknown one.
func equip_key(category: String) -> String:
	var prefix: String = prefix_of(category)
	if prefix.is_empty():
		return ""
	return EQUIP_KEY_PREFIX + prefix.trim_suffix("_")


## The one `default` item of a category (its Classic), "" when there is none.
func default_of(category: String) -> String:
	for skin_id: String in _order:
		if category_of(skin_id) == category and is_default(skin_id):
			return skin_id
	return ""


## The items of a category in file order, the default first in the shipped data.
func ids_in(category: String) -> Array[String]:
	var result: Array[String] = []
	for skin_id: String in _order:
		if category_of(skin_id) == category:
			result.append(skin_id)
	return result


# --- The checks block ------------------------------------------------------------

## A value of the file's `checks` block (the numbers the data checks compare
## against), or `fallback`.
func check(key: String, fallback: Variant = null) -> Variant:
	return _checks.get(key, fallback)


## The 11 creature ids of a set, in size order (`checks.creature_ids`).
func creature_ids() -> Array[String]:
	return _strings(check("creature_ids", []))


## Where a set keeps a creature's `base` layer.
func creature_base_path(set_id: String, creature_id: String) -> String:
	var folder: String = art_path(set_id)
	if folder.is_empty():
		return ""
	if not folder.ends_with("/"):
		folder += "/"
	return folder + creature_id + BASE_SUFFIX


## The creature `base` files a set lacks (the 11 of `creature_ids`).
func set_missing_files(set_id: String) -> Array[String]:
	var missing: Array[String] = []
	for creature_id: String in creature_ids():
		var file_path: String = creature_base_path(set_id, creature_id)
		if file_path.is_empty() or not _file_in_build(file_path):
			missing.append(file_path if not file_path.is_empty() else creature_id)
	return missing


## True when the item's art is in the build: a set with all 11 files, a theme
## or effect whose folder exists, or an item with no art (the Classic effect).
## A skin whose art is not in the build has no card (6.3).
func has_art(skin_id: String) -> bool:
	if not has(skin_id):
		return false
	if category_of(skin_id) == CATEGORY_CREATURE_SET:
		return set_missing_files(skin_id).is_empty()
	var folder: String = art_path(skin_id)
	return folder.is_empty() or _dir_exists(folder)


# --- Data checks (9.2, M6-AC-25 to AC-27) ----------------------------------------

## Every way the file breaks the 9.2 rules, one line each; empty when it passes.
## `balance` gives the thresholds of the `skins` group and the Event Map count.
func data_errors(balance: Balance) -> PackedStringArray:
	var errors: PackedStringArray = []
	if not _loaded:
		errors.append("the catalogue %s is not loaded" % path)
		return errors
	for skin_id: String in _duplicates:
		errors.append("%s: the id is not unique" % skin_id)
	var sold_values: Array[String] = _strings(check("sold_for_values", []))
	var reserved: Array[String] = _strings(check("sold_for_reserved", []))
	var rules: Array[String] = _strings(check("earn_rules", []))
	var max_chars: int = _int(check("unlock_text_max_chars", 0))
	var event_count: int = 0
	if balance.has("event_per_band") and balance.has("event_hazard_cap"):
		event_count = balance.get_int("event_per_band") * balance.get_int_array("event_hazard_cap").size()
	var coin_total: int = 0
	for skin_id: String in _order:
		var category: String = category_of(skin_id)
		var sold: String = sold_for(skin_id)
		if not has_category(category):
			errors.append("%s: unknown category '%s'" % [skin_id, category])
		elif not skin_id.begins_with(prefix_of(category)):
			errors.append("%s: the id does not start with %s" % [skin_id, prefix_of(category)])
		if sold == SOLD_MONEY or reserved.has(sold):
			errors.append("%s: sold_for '%s' is reserved" % [skin_id, sold])
		elif not sold_values.has(sold):
			errors.append("%s: unknown sold_for '%s'" % [skin_id, sold])
		var raw_price: int = _int(_row(skin_id).get("price", -1))
		if sold == SOLD_COINS:
			if raw_price < 1:
				errors.append("%s: a coin item needs a price of 1 or more" % skin_id)
			if wave(skin_id) == 1:
				coin_total += raw_price
		elif raw_price != 0:
			errors.append("%s: a %s item has price 0" % [skin_id, sold])
		if sold == SOLD_EARNED:
			var rule: String = earn_rule(skin_id)
			if not rules.has(rule) or not KNOWN_RULES.has(rule):
				errors.append("%s: unknown earn rule '%s'" % [skin_id, rule])
			elif rule == RULE_EVENTS_CLEARED and (earn_count(skin_id) < 1 or earn_count(skin_id) > event_count):
				errors.append("%s: events_cleared needs a count of 1 to %d" % [skin_id, event_count])
			var text: String = unlock_text(skin_id)
			if text.is_empty() or text.length() > max_chars:
				errors.append("%s: unlock_text must have 1 to %d characters" % [skin_id, max_chars])
		if category == CATEGORY_POOL_THEME:
			errors.append_array(_scene_errors(skin_id, balance))
		if category == CATEGORY_MERGE_EFFECT and not is_default(skin_id):
			errors.append_array(_tint_errors(skin_id))
	for category: String in category_ids():
		var defaults: int = 0
		for skin_id: String in ids_in(category):
			if is_default(skin_id):
				defaults += 1
		if defaults != _int(check("defaults_per_category", 1)):
			errors.append("%s: %d default items, expected %d" % [category, defaults, _int(check("defaults_per_category", 1))])
	if coin_total != _int(check("wave1_coin_total", -1)):
		errors.append("the wave-1 coin prices sum to %d, expected %d" % [coin_total, _int(check("wave1_coin_total", -1))])
	return errors


## The art checks of 9.2 on every folder that is in the build: a set folder
## holds all 11 `base` PNGs; a theme folder holds exactly the three SVGs
## within the P9 sizes; an effect folder holds 1 or 2 PNGs of at most
## `skin_particle_texture_max_px`. A folder that does not exist is not checked
## here (see `missing_art()`).
func art_errors(balance: Balance) -> PackedStringArray:
	var errors: PackedStringArray = []
	for skin_id: String in _order:
		var folder: String = art_path(skin_id)
		if folder.is_empty() or not _dir_exists(folder):
			continue
		match category_of(skin_id):
			CATEGORY_CREATURE_SET:
				for file_path: String in set_missing_files(skin_id):
					errors.append("%s: missing %s (a set is all 11 or nothing)" % [skin_id, file_path])
			CATEGORY_POOL_THEME:
				errors.append_array(_theme_file_errors(skin_id, folder, balance))
			CATEGORY_MERGE_EFFECT:
				errors.append_array(_effect_file_errors(skin_id, folder, balance))
	return errors


## The items whose art folder is not in the build yet (no card, Classic drawn).
func missing_art() -> Array[String]:
	var missing: Array[String] = []
	for skin_id: String in _order:
		var folder: String = art_path(skin_id)
		if not folder.is_empty() and not _dir_exists(folder):
			missing.append(skin_id)
	return missing


func _scene_errors(skin_id: String, balance: Balance) -> PackedStringArray:
	var errors: PackedStringArray = []
	var scene: Variant = _row(skin_id).get("scene", null)
	if scene == null:
		if not is_default(skin_id):
			errors.append("%s: only the Classic theme draws the standard scene" % skin_id)
		return errors
	if not scene is Dictionary:
		errors.append("%s: scene is not an object" % skin_id)
		return errors
	var tint: Variant = (scene as Dictionary).get("tint", null)
	if not tint is Dictionary:
		errors.append("%s: scene.tint is missing" % skin_id)
	else:
		for part: String in ["near", "sand"]:
			if not _is_hex((tint as Dictionary).get(part, null)):
				errors.append("%s: scene.tint.%s is not a hex colour" % [skin_id, part])
		var alpha_max: Dictionary = {
			"swimmers": balance.get_float("skin_swimmer_alpha_max"),
			"rays": 1.0,
			"caustics": 0.45,
		}
		for part: String in alpha_max:
			var pair: Variant = (tint as Dictionary).get(part, null)
			if not pair is Array or (pair as Array).size() != 2 or not _is_hex(pair[0]) or not (pair[1] is float or pair[1] is int):
				errors.append("%s: scene.tint.%s is not [colour, alpha]" % [skin_id, part])
				continue
			var alpha: float = float(pair[1])
			var low: float = balance.get_float("skin_swimmer_alpha_min") if part == "swimmers" else 0.0
			if alpha < low or alpha > float(alpha_max[part]):
				errors.append("%s: scene.tint.%s alpha %.2f outside %.2f to %.2f" % [skin_id, part, alpha, low, float(alpha_max[part])])
	var swimmers: Array[String] = _strings((scene as Dictionary).get("swimmers", []))
	var known_swimmers: Array[String] = _strings(check("swimmer_ids", []))
	if swimmers.is_empty() or swimmers.size() > balance.get_int("skin_swimmers_on_screen_max"):
		errors.append("%s: %d swimmer kinds, expected 1 to %d" % [skin_id, swimmers.size(), balance.get_int("skin_swimmers_on_screen_max")])
	for swimmer: String in swimmers:
		if not known_swimmers.has(swimmer):
			errors.append("%s: unknown swimmer '%s'" % [skin_id, swimmer])
	var near: Variant = (scene as Dictionary).get("near", [])
	var known_near: Array[String] = _strings(check("near_ids", []))
	var clear: PackedInt32Array = balance.get_int_array("skin_near_clear_x")
	if not near is Array or (near as Array).size() > balance.get_int("skin_near_count_max"):
		errors.append("%s: at most %d near plants" % [skin_id, balance.get_int("skin_near_count_max")])
	elif clear.size() == 2:
		for entry: Variant in near:
			var plant: Dictionary = entry if entry is Dictionary else {}
			if not known_near.has(str(plant.get("piece", ""))):
				errors.append("%s: unknown near plant '%s'" % [skin_id, str(plant.get("piece", ""))])
			var x: float = float(plant.get("x", -1.0))
			if x >= clear[0] and x <= clear[1]:
				errors.append("%s: near plant at x %d is in the clear band %d to %d" % [skin_id, int(x), clear[0], clear[1]])
	return errors


func _tint_errors(skin_id: String) -> PackedStringArray:
	var errors: PackedStringArray = []
	var values: Variant = _row(skin_id).get("tints", [])
	if not values is Array or (values as Array).is_empty() or (values as Array).size() > 3:
		errors.append("%s: an effect has 1 to 3 tints" % skin_id)
		return errors
	for tint: Variant in values:
		if not _is_hex(tint):
			errors.append("%s: tint '%s' is not a hex colour" % [skin_id, str(tint)])
		elif Color.html(str(tint)).to_html(false) == Color.html("#FF5C5C").to_html(false):
			errors.append("%s: tint %s is the limit-line red (E4)" % [skin_id, str(tint)])
	return errors


func _theme_file_errors(skin_id: String, folder: String, balance: Balance) -> PackedStringArray:
	var errors: PackedStringArray = []
	var expected: Array[String] = _strings(check("theme_files", []))
	var files: Array[String] = _files_in(folder)
	var total_kb: float = 0.0
	for file_name: String in files:
		if not expected.has(file_name):
			errors.append("%s: unexpected file %s in %s" % [skin_id, file_name, folder])
	for file_name: String in expected:
		if not files.has(file_name):
			errors.append("%s: missing %s%s" % [skin_id, _slash(folder), file_name])
			continue
		var kb: float = float(FileAccess.get_file_as_bytes(_slash(folder) + file_name).size()) / 1024.0
		total_kb += kb
		if kb > balance.get_float("skin_theme_svg_kb_max"):
			errors.append("%s: %s is %.1f KB, over %d KB (P9)" % [skin_id, file_name, kb, balance.get_int("skin_theme_svg_kb_max")])
	if total_kb > balance.get_float("skin_theme_total_kb_max"):
		errors.append("%s: the three SVGs are %.1f KB, over %d KB (P9)" % [skin_id, total_kb, balance.get_int("skin_theme_total_kb_max")])
	return errors


func _effect_file_errors(skin_id: String, folder: String, balance: Balance) -> PackedStringArray:
	var errors: PackedStringArray = []
	var pngs: Array[String] = []
	for file_name: String in _files_in(folder):
		if file_name.get_extension().to_lower() == "png":
			pngs.append(file_name)
	if pngs.is_empty() or pngs.size() > 2:
		errors.append("%s: an effect folder holds 1 or 2 PNGs, found %d" % [skin_id, pngs.size()])
	var max_px: int = balance.get_int("skin_particle_texture_max_px")
	for file_name: String in pngs:
		var size: Vector2i = _image_size(_slash(folder) + file_name)
		if size.x > max_px or size.y > max_px:
			errors.append("%s: %s is %d x %d, over %d px (E2)" % [skin_id, file_name, size.x, size.y, max_px])
	return errors


# --- Helpers ---------------------------------------------------------------------

func _ingest(root: Dictionary) -> void:
	_loaded = true
	version = _int(root.get("version", 0))
	var checks: Variant = root.get("checks", {})
	_checks = checks if checks is Dictionary else {}
	var categories: Variant = root.get("categories", [])
	if categories is Array:
		for row: Variant in categories:
			if row is Dictionary:
				_categories.append(row)
	var items: Variant = root.get("items", [])
	if not items is Array:
		return
	for entry: Variant in items:
		if not entry is Dictionary:
			continue
		var skin_id: String = str((entry as Dictionary).get("id", ""))
		if skin_id.is_empty():
			continue
		if _items.has(skin_id):
			_duplicates.append(skin_id)
			continue
		_items[skin_id] = entry
		_order.append(skin_id)


func _row(skin_id: String) -> Dictionary:
	return _items.get(skin_id, {})


func _ids_where(sold: String) -> Array[String]:
	var result: Array[String] = []
	for skin_id: String in _order:
		if sold_for(skin_id) == sold:
			result.append(skin_id)
	return result


static func _file_in_build(file_path: String) -> bool:
	return ResourceLoader.exists(file_path) or FileAccess.file_exists(file_path)


static func _dir_exists(folder: String) -> bool:
	return DirAccess.dir_exists_absolute(folder)


## The file names of a folder, without the Godot sidecars.
static func _files_in(folder: String) -> Array[String]:
	var result: Array[String] = []
	for file_name: String in DirAccess.get_files_at(folder):
		var sidecar: bool = false
		for suffix: String in SIDECAR_SUFFIXES:
			if file_name.ends_with(suffix):
				sidecar = true
		if not sidecar:
			result.append(file_name)
	return result


static func _image_size(file_path: String) -> Vector2i:
	if file_path.begins_with(RES_PREFIX) and ResourceLoader.exists(file_path):
		var texture: Texture2D = load(file_path) as Texture2D
		if texture != null:
			return Vector2i(texture.get_width(), texture.get_height())
	var image: Image = Image.load_from_file(file_path)
	return image.get_size() if image != null else Vector2i.ZERO


static func _slash(folder: String) -> String:
	return folder if folder.ends_with("/") else folder + "/"


static func _is_hex(value: Variant) -> bool:
	return value is String and (value as String).begins_with("#") and Color.html_is_valid(value)


static func _strings(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for entry: Variant in value:
			result.append(str(entry))
	return result


static func _int(value: Variant) -> int:
	if value is int:
		return value
	if value is float:
		return int(value)
	return 0
