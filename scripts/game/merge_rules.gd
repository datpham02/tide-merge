class_name MergeRules
extends RefCounted
## Merge rules (m1-design.md section 3), independent of physics nodes so the
## tests can drive them. Pieces are identified by an int id (the game uses
## `get_instance_id()`); a piece consumed by a merge stays consumed until the
## game removes it, so the second contact of the same frame is ignored.

var _balance: Balance
var _consumed: Dictionary = {}


func _init(balance: Balance) -> void:
	_balance = balance


## Same size merges; the top of the chain never meets itself.
func can_merge(size_a: int, size_b: int) -> bool:
	return size_a == size_b and size_a >= 1 and size_a < _balance.max_size()


## Size of the piece a merge creates.
func result_size(size: int) -> int:
	return size + 1


## Score awarded for creating `size`.
func score_for(size: int) -> int:
	return _balance.score_for(size)


## Whether creating `size` clears the pool (the blue whale).
func is_clear_size(size: int) -> bool:
	return size == _balance.max_size()


## Claims both pieces for one merge. Returns false (and claims nothing) when
## the sizes differ, or when either piece is already part of a merge.
func try_merge(id_a: int, size_a: int, id_b: int, size_b: int) -> bool:
	if id_a == id_b or not can_merge(size_a, size_b):
		return false
	if _consumed.has(id_a) or _consumed.has(id_b):
		return false
	_consumed[id_a] = true
	_consumed[id_b] = true
	return true


## A Pearl (m2-design.md 5.3) merges with a creature of size 1 to 10: the
## result is the creature's next size. Never with a special (size below 1),
## never with the blue whale (nothing is above it).
func can_pearl_merge(creature_size: int) -> bool:
	return creature_size >= 1 and creature_size < _balance.max_size()


## Claims a Pearl and the creature it touches for one Pearl merge. Returns
## false (and claims nothing) when the creature cannot take a Pearl, or when
## either piece is already part of a merge in this step: a normal merge
## claimed first wins and the Pearl keeps waiting (5.3 rule 5).
func try_pearl_merge(pearl_id: int, creature_id: int, creature_size: int) -> bool:
	if pearl_id == creature_id or not can_pearl_merge(creature_size):
		return false
	if _consumed.has(pearl_id) or _consumed.has(creature_id):
		return false
	_consumed[pearl_id] = true
	_consumed[creature_id] = true
	return true


func is_consumed(id: int) -> bool:
	return _consumed.has(id)


## Forgets a consumed piece once the game removed it.
func release(id: int) -> void:
	_consumed.erase(id)


func clear() -> void:
	_consumed.clear()


## Where the new piece appears and how it moves.
static func midpoint(position_a: Vector2, position_b: Vector2) -> Vector2:
	return (position_a + position_b) * 0.5


static func average_velocity(velocity_a: Vector2, velocity_b: Vector2) -> Vector2:
	return (velocity_a + velocity_b) * 0.5
