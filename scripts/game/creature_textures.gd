class_name CreatureTextures
extends RefCounted
## Loads and caches the five exported layers of each creature from
## `assets/creatures/<id>_<layer>.png` (written by `tools/export_creatures.gd`).
## A missing file yields null without an error, so the game stays playable
## with the flat placeholder circle until the PNGs are exported.

const DIRECTORY: String = "res://assets/creatures/"
const LAYER_BUBBLE_BACK: String = "bubble_back"
const LAYER_BASE: String = "base"
const LAYER_BUBBLE_FRONT: String = "bubble_front"
const LAYER_EYES_OPEN: String = "eyes_open"
const LAYER_EYES_CLOSED: String = "eyes_closed"
const LAYERS: Array[String] = [
	LAYER_BUBBLE_BACK, LAYER_BASE, LAYER_BUBBLE_FRONT, LAYER_EYES_OPEN, LAYER_EYES_CLOSED,
]
## Source canvas and the bubble (= collider) radius on it, style sheet 2a.
const CANVAS_SIZE: float = 512.0
const BUBBLE_RADIUS: float = 200.0

var _cache: Dictionary = {}


static func path_for(creature_id: String, layer: String) -> String:
	return "%s%s_%s.png" % [DIRECTORY, creature_id, layer]


func get_layer(creature_id: String, layer: String) -> Texture2D:
	var key: String = creature_id + "/" + layer
	if _cache.has(key):
		return _cache[key]
	var texture: Texture2D = null
	var path: String = path_for(creature_id, layer)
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
