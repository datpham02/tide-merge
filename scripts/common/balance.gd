class_name Balance
extends RefCounted
## Loader for the designer-owned tunables file `data/balance.json`
## (m1-design.md section 12). Gameplay code reads every number through this
## class and keeps no literal of its own. Sections of the file are flattened
## into one key space, so `get_float("tilt_deadzone_deg")` works whatever
## section the designer files it under. Creature rows are reached by size.

const DEFAULT_PATH: String = "res://data/balance.json"
const CREATURES_KEY: String = "creatures"

## All scalar tunables, flattened.
var values: Dictionary = {}
## Creature rows in size order (index 0 = size 1).
var creatures: Array[Dictionary] = []
## The path the values came from (empty when nothing loaded).
var source_path: String = ""


## Loads the default file. Errors are pushed, never thrown; the result is
## empty on failure so callers can check `is_loaded()`.
static func load_default() -> Balance:
	return load_from(DEFAULT_PATH)


static func load_from(path: String) -> Balance:
	var balance: Balance = Balance.new()
	if not FileAccess.file_exists(path):
		push_error("Balance: %s does not exist" % path)
		return balance
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("Balance: cannot read %s" % path)
		return balance
	var json: JSON = JSON.new()
	if json.parse(text) != OK:
		push_error("Balance: %s line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return balance
	var root: Variant = json.data
	if root is not Dictionary:
		push_error("Balance: %s is not a JSON object" % path)
		return balance
	balance._ingest(root as Dictionary)
	balance.source_path = path
	return balance


func is_loaded() -> bool:
	return not values.is_empty() and not creatures.is_empty()


func has(key: String) -> bool:
	return values.has(key)


func get_float(key: String) -> float:
	var value: Variant = _value(key)
	if value is float or value is int:
		return float(value)
	push_error("Balance: `%s` is not a number" % key)
	return 0.0


func get_int(key: String) -> int:
	var value: Variant = _value(key)
	if value is float or value is int:
		return int(value)
	push_error("Balance: `%s` is not a number" % key)
	return 0


func get_bool(key: String) -> bool:
	var value: Variant = _value(key)
	if value is bool:
		return value
	push_error("Balance: `%s` is not a bool" % key)
	return false


func get_string(key: String) -> String:
	var value: Variant = _value(key)
	if value is String:
		return value
	push_error("Balance: `%s` is not a string" % key)
	return ""


## Returns a numeric list as floats (an empty array when missing).
func get_float_array(key: String) -> PackedFloat64Array:
	var result: PackedFloat64Array = []
	var value: Variant = _value(key)
	if value is not Array:
		push_error("Balance: `%s` is not an array" % key)
		return result
	for item: Variant in (value as Array):
		result.append(float(item))
	return result


func get_int_array(key: String) -> PackedInt32Array:
	var result: PackedInt32Array = []
	for item: float in get_float_array(key):
		result.append(int(item))
	return result


## Number of sizes in the chain (11 in the M1 design).
func max_size() -> int:
	return creatures.size()


## Sizes that can be dropped, in order.
func droppable_sizes() -> PackedInt32Array:
	var result: PackedInt32Array = []
	for row: Dictionary in creatures:
		if row.get("can_drop", false):
			result.append(int(row["size"]))
	return result


func creature_id(size: int) -> String:
	return str(_creature(size).get("id", ""))


func creature_name(size: int) -> String:
	return str(_creature(size).get("name", ""))


func radius_units(size: int) -> float:
	return float(_creature(size).get("radius", 0.0))


func score_for(size: int) -> int:
	return int(_creature(size).get("score", 0))


func drop_weight(size: int) -> float:
	return float(_creature(size).get("drop_weight", 0.0))


func can_drop(size: int) -> bool:
	return bool(_creature(size).get("can_drop", false))


func _creature(size: int) -> Dictionary:
	if size < 1 or size > creatures.size():
		push_error("Balance: no creature of size %d" % size)
		return {}
	return creatures[size - 1]


func _value(key: String) -> Variant:
	if not values.has(key):
		push_error("Balance: missing tunable `%s`" % key)
		return null
	return values[key]


func _ingest(root: Dictionary) -> void:
	for section_key: Variant in root.keys():
		var section: Variant = root[section_key]
		if str(section_key) == CREATURES_KEY:
			_ingest_creatures(section)
		elif section is Dictionary:
			for key: Variant in (section as Dictionary).keys():
				values[str(key)] = section[key]
		else:
			values[str(section_key)] = section


func _ingest_creatures(section: Variant) -> void:
	if section is not Array:
		push_error("Balance: `%s` must be an array" % CREATURES_KEY)
		return
	var rows: Array[Dictionary] = []
	for item: Variant in (section as Array):
		if item is Dictionary:
			rows.append(item as Dictionary)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["size"]) < int(b["size"]))
	for index: int in rows.size():
		if int(rows[index]["size"]) != index + 1:
			push_error("Balance: creature sizes must run 1..n without gaps")
			return
	creatures = rows
