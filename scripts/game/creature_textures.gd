class_name CreatureTextures
extends RefCounted
## Loads and caches the five exported layers of each creature from
## `assets/creatures/<id>_<layer>.png` (written by `tools/export_creatures.gd`).
## A missing file yields null without an error, so the game stays playable
## with the flat placeholder circle until the PNGs are exported.
##
## Creature sets (m6-design.md 4.2, 7.2, task M6-07; SOU-258): a loader made for
## a set (`for_set`, or `new(set_id, folder)`) takes a creature's `base`,
## `eyes_open` and `eyes_closed` layers from the set's folder
## (`<folder>/<id>_<layer>.png`) as one group: a set is its own drawing, so
## its base only ever shows with its own eyes. When any of the three files is
## missing, all three are Classic's, with no error (C9), so a set's base is
## never drawn under Classic's eyes and a set whose art is not in the build
## yet draws Classic. The bubble layers are always Classic's. Each texture is
## loaded once and cached (AC-32). The specials are never skinned (I5).

const DIRECTORY: String = "res://assets/creatures/"
const LAYER_BUBBLE_BACK: String = "bubble_back"
const LAYER_BASE: String = "base"
const LAYER_BUBBLE_FRONT: String = "bubble_front"
const LAYER_EYES_OPEN: String = "eyes_open"
const LAYER_EYES_CLOSED: String = "eyes_closed"
const LAYERS: Array[String] = [
	LAYER_BUBBLE_BACK, LAYER_BASE, LAYER_BUBBLE_FRONT, LAYER_EYES_OPEN, LAYER_EYES_CLOSED,
]
## The layers a set draws itself, always together (SOU-258).
const SET_LAYERS: Array[String] = [LAYER_BASE, LAYER_EYES_OPEN, LAYER_EYES_CLOSED]
## Source canvas and the bubble (= collider) radius on it, style sheet 2a.
const CANVAS_SIZE: float = 512.0
const BUBBLE_RADIUS: float = 200.0
## The special pieces (m2-design.md section 5, style sheet section 19): one
## texture each, the source SVG copied unchanged to `assets/specials/<id>.svg`
## and imported by Godot. Same canvas (512) and collider circle (r 200) as a
## creature, so `scale_for_radius` puts the disc's outline on the collider.
const SPECIALS_DIRECTORY: String = "res://assets/specials/"

## The creature set these textures draw; "" is Classic.
var set_id: String = ""
## The set's folder of `base` layers, "" for Classic.
var _set_folder: String = ""
var _cache: Dictionary = {}


func _init(skin_set_id: String = "", set_folder: String = "") -> void:
	if skin_set_id.is_empty() or set_folder.is_empty():
		return
	set_id = skin_set_id
	_set_folder = set_folder if set_folder.ends_with("/") else set_folder + "/"


## The textures of a creature set by id (`cs_candy_shore`). The default set,
## an unknown id or one that is not a creature set give Classic.
static func for_set(skin_set_id: String, catalog: SkinCatalog = null) -> CreatureTextures:
	if catalog == null:
		catalog = SkinCatalog.load_default()
	if not catalog.has(skin_set_id) or catalog.is_default(skin_set_id) \
			or catalog.category_of(skin_set_id) != SkinCatalog.CATEGORY_CREATURE_SET:
		return CreatureTextures.new()
	return CreatureTextures.new(skin_set_id, catalog.art_path(skin_set_id))


static func path_for(creature_id: String, layer: String) -> String:
	return "%s%s_%s.png" % [DIRECTORY, creature_id, layer]


## Where this loader's set keeps a creature's `layer` (one of SET_LAYERS); the
## Classic path for Classic or for a layer a set never draws (the bubbles).
func layer_path(creature_id: String, layer: String) -> String:
	if _set_folder.is_empty() or not SET_LAYERS.has(layer):
		return path_for(creature_id, layer)
	return "%s%s_%s.png" % [_set_folder, creature_id, layer]


## Where this loader's set keeps a creature's `base` layer.
func base_path(creature_id: String) -> String:
	return layer_path(creature_id, LAYER_BASE)


## True when `creature_id` is drawn from the set's own files (its base and both
## eye layers), false when it is Classic's (Classic itself, or the fallback).
func uses_set_file(creature_id: String) -> bool:
	return not _set_group(creature_id).is_empty()


func is_classic() -> bool:
	return _set_folder.is_empty()


func get_layer(creature_id: String, layer: String) -> Texture2D:
	if SET_LAYERS.has(layer):
		var group: Dictionary = _set_group(creature_id)
		if not group.is_empty():
			return group[layer]
	return _classic(creature_id, layer)


## The set's base, eyes_open and eyes_closed of `creature_id` (layer ->
## Texture2D), loaded once; empty for Classic or when any of the three files is
## missing (then all three are Classic's).
func _set_group(creature_id: String) -> Dictionary:
	if _set_folder.is_empty():
		return {}
	var key: String = set_id + "/" + creature_id
	if not _cache.has(key):
		var group: Dictionary = {}
		for layer: String in SET_LAYERS:
			var texture: Texture2D = _load(layer_path(creature_id, layer))
			if texture == null:
				group = {}
				break
			group[layer] = texture
		_cache[key] = group
	return _cache[key]


static func special_path(special_id: String) -> String:
	return "%s%s.svg" % [SPECIALS_DIRECTORY, special_id]


## The texture of a special piece by id ("buoy", "pearl", "jellyfish"), or
## null when the file is missing (the visual then draws a flat placeholder).
func get_special(special_id: String) -> Texture2D:
	var key: String = "special/" + special_id
	if _cache.has(key):
		return _cache[key]
	var texture: Texture2D = null
	var path: String = special_path(special_id)
	if ResourceLoader.exists(path):
		texture = load(path) as Texture2D
	_cache[key] = texture
	return texture


func has_all_layers(creature_id: String) -> bool:
	for layer: String in LAYERS:
		if get_layer(creature_id, layer) == null:
			return false
	return true


## Sprite scale that puts the bubble's outer edge at `radius_px`.
static func scale_for_radius(radius_px: float) -> float:
	return radius_px / BUBBLE_RADIUS


func _classic(creature_id: String, layer: String) -> Texture2D:
	var key: String = creature_id + "/" + layer
	if _cache.has(key):
		return _cache[key]
	var texture: Texture2D = _load(path_for(creature_id, layer))
	_cache[key] = texture
	return texture


## An imported texture by `res://` path; a plain PNG elsewhere (`user://`, the
## tests' sets). Null, with no error, when the file is not there.
static func _load(path: String) -> Texture2D:
	if path.begins_with("res://"):
		return load(path) as Texture2D if ResourceLoader.exists(path) else null
	if not FileAccess.file_exists(path):
		return null
	var image: Image = Image.load_from_file(path)
	return ImageTexture.create_from_image(image) if image != null else null
