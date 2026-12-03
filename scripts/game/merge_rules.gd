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
